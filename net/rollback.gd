extends RefCounted
## Plays one match on two computers at once. Each runs the whole simulation and sends the other one nothing but inputs.
## Nobody waits for them: until they arrive, the other player is taken to hold what he held last. When that turns out
## wrong, the game goes back to that frame, puts in what he really did, and plays up to now again, all within one frame.
##
## An input counts a few frames after it was made ("delay"), on both sides alike, so most arrive in time and nothing has
## to be played again. Nobody gets further ahead than most_rollback_frames, and whoever runs ahead now and then sits a
## frame out, so that both see each other equally late.
##
## Now and then the two compare fingerprints. Should they ever differ, the host sends a picture of his game.

const Pad := preload("res://sim/pad.gd")
const Keeper := preload("res://sim/keeper.gd")

const BYTES := 5
const NEVER := 1 << 40
## Inputs sent at once, at most, and how many frames of them are kept.
const MOST_SENT := 120
const KEPT := 400

var world
var how: Dictionary
## Which fighter this side plays.
var me := 0
## Tells the packets of this match from those of the last one.
var number := 0
var delay := 2
## send(bytes)
var send: Callable
## Called after every frame, also those played again: (frame, again)
var after := Callable()
## Called before frames are played again: (first of them)
var before := Callable()
var ping_ms := 0.0

## The last frame for which the other one's inputs are known, without a gap.
var known := 0
## The last frame of ours that he has.
var theirs_known := 0
## Counts how often the game was mended. Fingerprints from before do not count any more.
var epoch := 0
## The two games differ, seen by the host. He should send mend_message().
var is_split := false

## For the readout and the tests.
var rollbacks := 0
var deepest := 0
var played_again := 0
var sat_out := 0
var stalled := 0

var _keeper
## For each player {frame: input as one number}
var _inputs := [{}, {}]
var _mine_until := 0
var _guessed := {}
var _wrong_from := NEVER
var _pictures := {}
var _prints := {}
var _their_prints := {}
var _their_frame := 0
var _heard_at := 0
var _lead := 0.0
var _their_lead := 0.0
var _ticks := 0
var _skipped_at := -999
var _last_print := 0


func _init(w, settings: Dictionary, player: int, match_number: int, frames_of_delay: int, sender: Callable) -> void:
	world = w
	how = settings
	me = player
	number = match_number & 255
	delay = frames_of_delay
	send = sender
	_keeper = Keeper.new(w)
	_pictures[w.frame] = _keeper.save()
	known = w.frame
	theirs_known = w.frame
	_their_frame = w.frame
	_mine_until = w.frame
	_give(w.frame + delay, pack(Pad.new()))


# --- Inputs as numbers and bytes ---

static func pack(p) -> int:
	return (p.sx + 128) | (p.sy + 128) << 8 | (p.cx + 128) << 16 | (p.cy + 128) << 24 | (p.buttons & 127) << 32


## A stick goes no further than a stick can go, whatever was sent.
static func unpack(v: int):
	var p = Pad.new()
	p.sx = clampi((v & 255) - 128, -80, 80)
	p.sy = clampi((v >> 8 & 255) - 128, -80, 80)
	p.cx = clampi((v >> 16 & 255) - 128, -80, 80)
	p.cy = clampi((v >> 24 & 255) - 128, -80, 80)
	p.buttons = v >> 32 & 127
	if p.sx * p.sx + p.sy * p.sy > 82 * 82:
		p.sx = 0
		p.sy = 0
	return p


## Our input up to this frame, without leaving a gap.
func _give(until: int, v: int) -> void:
	for f in range(_mine_until + 1, until + 1):
		_inputs[me][f] = v
	_mine_until = maxi(_mine_until, until)


# --- Every tick ---

## One sixtieth of a second has passed. read() gives our pad, and is only asked if a frame is played. True if one was.
func tick(read: Callable) -> bool:
	_ticks += 1
	_catch_up()
	_compare()
	if is_waiting():
		stalled += 1
		tell()
		return false
	if _is_ahead():
		sat_out += 1
		tell()
		return false
	var next: int = world.frame + 1
	_give(next + delay, pack(read.call()))
	_play(next, false)
	_forget()
	tell()
	return true


## As far ahead as allowed. It goes on once the other one's inputs come in.
func is_waiting() -> bool:
	return world.frame - known >= int(how.most_rollback_frames)


func _play(frame: int, again: bool) -> void:
	var them := 1 - me
	var v: int = _inputs[them].get(mini(frame, known), 0) if frame > known else _inputs[them].get(frame, 0)
	if v == 0:
		v = pack(Pad.new())
	if frame > known:
		_guessed[frame] = v
	var pads := [null, null]
	pads[me] = unpack(_inputs[me][frame])
	pads[them] = unpack(v)
	world.step(pads)
	_pictures[frame] = _keeper.save()
	if frame % int(how.hash_every_frames) == 0:
		_prints[frame] = world.state_hash()
	if after.is_valid():
		after.call(frame, again)


## Goes back to the first wrong guess and plays everything since then again.
func _catch_up() -> void:
	if _wrong_from == NEVER:
		return
	var from := _wrong_from
	_wrong_from = NEVER
	var now: int = world.frame
	if from > now or not _pictures.has(from - 1):
		return
	rollbacks += 1
	deepest = maxi(deepest, now - from + 1)
	_go_back(from - 1, now)


func _go_back(to: int, now: int) -> void:
	if before.is_valid():
		before.call(to + 1)
	_keeper.restore(_pictures[to])
	for f in range(to + 1, now + 1):
		played_again += 1
		_play(f, true)


func _forget() -> void:
	var old: int = mini(known, world.frame) - 2
	for f in _pictures.keys():
		if f >= old:
			break
		_pictures.erase(f)
	_guessed.erase(old)
	for side in _inputs:
		side.erase(old - KEPT)


# --- Running side by side ---

## How far we are ahead of the other one by our own count, against how far he thinks he is.
func _is_ahead() -> bool:
	if _heard_at == 0:
		return false
	var now_there := _their_frame + ping_ms * 0.03 + (_ticks - _heard_at)
	_lead = lerpf(_lead, world.frame - now_there, 0.1)
	if (_lead - _their_lead) * 0.5 < how.skip_from_lead or _ticks - _skipped_at < int(how.skip_every_frames):
		return false
	_skipped_at = _ticks
	_lead -= 1.0
	return true


# --- To the other side and back ---

func last_given() -> int:
	return _mine_until



## Every packet has all inputs the other one has not confirmed yet, so a lost one does no harm.
func tell() -> void:
	var from := theirs_known + 1
	var count := clampi(_mine_until - theirs_known, 0, MOST_SENT)
	var b := PackedByteArray()
	b.resize(26 + count * BYTES)
	b.encode_u8(0, number)
	b.encode_u32(1, known)
	b.encode_u32(5, mini(world.frame, _mine_until))
	b.encode_s16(9, clampi(roundi(_lead * 16.0), -30000, 30000))
	b.encode_u8(11, epoch & 255)
	var sure: int = mini(known, world.frame) / int(how.hash_every_frames) * int(how.hash_every_frames)
	b.encode_u32(12, sure if _prints.has(sure) and _wrong_from > sure else 0)
	b.encode_u32(16, _prints.get(sure, 0))
	b.encode_u32(20, from)
	b.encode_u16(24, count)
	for i in count:
		var v: int = _inputs[me][from + i]
		b.encode_u32(26 + i * BYTES, v & 0xFFFFFFFF)
		b.encode_u8(30 + i * BYTES, v >> 32)
	send.call(b)


func hear(b: PackedByteArray) -> void:
	if b.size() < 26 or b.decode_u8(0) != number:
		return
	var count := b.decode_u16(24)
	if b.size() != 26 + count * BYTES:
		return
	theirs_known = clampi(b.decode_u32(1), theirs_known, _mine_until)
	var frame := b.decode_u32(5)
	if frame > _their_frame and frame < known + 100000:
		_their_frame = frame
		_heard_at = _ticks
		_their_lead = b.decode_s16(9) / 16.0
	if b.decode_u8(11) == epoch & 255 and b.decode_u32(12) > 0:
		_their_prints[b.decode_u32(12)] = b.decode_u32(16)
	var from := b.decode_u32(20)
	for i in count:
		var f := from + i
		if f != known + 1 or f > world.frame + MOST_SENT * 2:
			continue
		var v := b.decode_u32(26 + i * BYTES) | b.decode_u8(30 + i * BYTES) << 32
		_inputs[1 - me][f] = v
		known = f
		if f <= world.frame and _guessed.get(f, -1) != v:
			_wrong_from = mini(_wrong_from, f)
		_guessed.erase(f)


# --- When the two games differ ---

func _compare() -> void:
	for f in _their_prints.keys():
		if f > mini(known, world.frame):
			continue
		if _prints.has(f) and _prints[f] != _their_prints[f]:
			is_split = true
		_their_prints.erase(f)
	for f in _prints.keys():
		if f < world.frame - 600:
			_prints.erase(f)


## The host's game at the last frame that is certain, for the other one to go on from.
func mend_message() -> Dictionary:
	is_split = false
	epoch += 1
	_their_prints.clear()
	_catch_up()
	var at := mini(known, world.frame)
	return {"t": "mend", "match": number, "epoch": epoch, "frame": at, "picture": _pictures[at]}


## Takes over the host's game, and plays on from there to where we were.
func mend(message: Dictionary) -> void:
	var at: int = message.frame
	var now: int = maxi(world.frame, at)
	if before.is_valid():
		before.call(at + 1)
	_keeper.restore(message.picture)
	epoch = message.epoch
	is_split = false
	_wrong_from = NEVER
	_guessed.clear()
	_prints.clear()
	_their_prints.clear()
	_pictures = {at: _keeper.save()}
	known = maxi(known, at)
	_give(at + delay, _inputs[me].get(_mine_until, pack(Pad.new())))
	for f in range(at + 1, now + 1):
		_play(f, true)
