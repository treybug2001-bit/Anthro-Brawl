extends RefCounted
## Plays one match on two to four computers at once. Each runs the whole simulation and sends the others nothing but
## inputs. Nobody waits for them: until they arrive, another player is taken to hold what he held last. When that turns
## out wrong, the game goes back to that frame, puts in what he really did, and plays up to now again, all within one
## frame.
##
## The host is player 0 and sits in the middle: everybody tells him, and he passes on to each what the others do. So the
## way from one guest to another is as long as both their ways to the host.
##
## An input counts a few frames after it was made ("delay"), on all sides alike, so most arrive in time and nothing has
## to be played again. Nobody gets further ahead than most_rollback_frames, and whoever runs ahead now and then sits a
## frame out, so that all see each other equally late.
##
## Now and then the others compare fingerprints with the host. Should they ever differ, he sends a picture of his game.

const Pad := preload("res://sim/pad.gd")
const Keeper := preload("res://sim/keeper.gd")

const BYTES := 5
const NEVER := 1 << 40
## Inputs of one player sent at once, at most, with two in the match and with more: it has to fit into one packet. And
## how many frames of them are kept.
const MOST_SENT := 120
const MOST_SENT_EACH := 60
const KEPT := 400
## The first part of a packet, before what is known of each player.
const HEAD := 17

var world
var how: Dictionary
## Which fighter this side plays, and how many play.
var me := 0
var count := 2
## Tells the packets of this match from those of the last one.
var number := 0
var delay := 2
## send(to which player, bytes)
var send: Callable
## Called after every frame, also those played again: (frame, again)
var after := Callable()
## Called before frames are played again: (first of them)
var before := Callable()
## Called once for every frame, in order, as soon as nothing can change it any more: (frame, pads of all, fingerprint, or
## 0 if none was taken there)
var certain := Callable()
## How long news take to each player and back, for those we talk to.
var pings: Array = []

## For every player the last frame for which his inputs are known, without a gap. For ourselves, what is given.
var known_of: Array = []
## The last frame for which everybody's are.
var known: int:
	get:
		var least := NEVER
		for i in count:
			if i != me:
				least = mini(least, known_of[i])
		return least
## Counts how often the game was mended. Fingerprints from before do not count any more.
var epoch := 0
## The games differ, seen by the host. He should send mend_message().
var is_split := false
## Frames we have now waited for somebody without a break.
var stood := 0

## For the readout and the tests.
var rollbacks := 0
var deepest := 0
var played_again := 0
var sat_out := 0
var stalled := 0

var _keeper
## For each player {frame: input as one number}
var _inputs: Array = []
## For each player {frame: what he was taken to do}
var _guessed: Array = []
## Those we talk to: {player: {"has": the last frame of every player he has confirmed, "frame", "heard_at", "lead",
## "their_lead", "prints"}}
var _talks := {}
## Players who have left for good.
var _gone: Array = []
var _wrong_from := NEVER
var _pictures := {}
var _prints := {}
var _ticks := 0
var _skipped_at := -999
## The last frame that certain() has been told.
var _settled := 0


func _init(w, settings: Dictionary, player: int, match_number: int, frames_of_delay: int, sender: Callable) -> void:
	world = w
	how = settings
	me = player
	count = w.fighters.size()
	number = match_number & 255
	delay = frames_of_delay
	send = sender
	_keeper = Keeper.new(w)
	_pictures[w.frame] = _keeper.save()
	_settled = w.frame
	for i in count:
		_inputs.append({})
		_guessed.append({})
		known_of.append(w.frame)
		pings.append(0.0)
	for i in range(1, count) if me == 0 else [0]:
		_talks[i] = {"has": known_of.duplicate(), "frame": w.frame, "heard_at": 0, "lead": 0.0, "their_lead": 0.0, "prints": {}}
	_give(w.frame + delay, pack(Pad.new()))


# --- Inputs as numbers and bytes ---

static func pack(p) -> int:
	return (p.sx + 128) | (p.sy + 128) << 8 | (p.cx + 128) << 16 | (p.cy + 128) << 24 | (p.buttons & 255) << 32


## A stick goes no further than a stick can go, whatever was sent.
static func unpack(v: int):
	var p = Pad.new()
	p.sx = clampi((v & 255) - 128, -80, 80)
	p.sy = clampi((v >> 8 & 255) - 128, -80, 80)
	p.cx = clampi((v >> 16 & 255) - 128, -80, 80)
	p.cy = clampi((v >> 24 & 255) - 128, -80, 80)
	p.buttons = v >> 32 & 255
	if p.sx * p.sx + p.sy * p.sy > 82 * 82:
		p.sx = 0
		p.sy = 0
	return p


## Our input up to this frame, without leaving a gap.
func _give(until: int, v: int) -> void:
	for f in range(known_of[me] + 1, until + 1):
		_inputs[me][f] = v
	known_of[me] = maxi(known_of[me], until)


## What another player really did on the next frame that is not known yet.
func _learn(player: int, v: int) -> void:
	var f: int = known_of[player] + 1
	_inputs[player][f] = v
	known_of[player] = f
	if f <= world.frame and _guessed[player].get(f, -1) != v:
		_wrong_from = mini(_wrong_from, f)
	_guessed[player].erase(f)


# --- Every tick ---

## One sixtieth of a second has passed. read() gives our pad, and is only asked if a frame is played. True if one was.
func tick(read: Callable) -> bool:
	_ticks += 1
	_speak_for_the_gone()
	_catch_up()
	_settle()
	_compare()
	if is_waiting():
		stalled += 1
		stood += 1
		tell()
		return false
	stood = 0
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


## As far ahead as allowed. It goes on once the missing inputs come in.
func is_waiting() -> bool:
	return world.frame - known >= int(how.most_rollback_frames)


## Those whose inputs are missing the most.
func late_ones() -> Array:
	var least := known
	return range(count).filter(func(i): return i != me and known_of[i] == least)


## What this player did on this frame, as far as is known. Until then he holds what he held last.
func _done_by(i: int, frame: int) -> int:
	var v: int = _inputs[i].get(mini(frame, known_of[i]), 0)
	return v if v != 0 else pack(Pad.new())


func _settle() -> void:
	while certain.is_valid() and _settled < mini(known, world.frame):
		_settled += 1
		certain.call(_settled, range(count).map(func(i): return unpack(_done_by(i, _settled))), _prints.get(_settled, 0))


func _play(frame: int, again: bool) -> void:
	var pads := []
	for i in count:
		var v := _done_by(i, frame)
		if frame > known_of[i]:
			_guessed[i][frame] = v
		pads.append(unpack(v))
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
	for i in count:
		_guessed[i].erase(old)
		_inputs[i].erase(old - KEPT)


# --- Somebody leaves ---

## The host has lost this player. From the first frame nobody knows of, his fighter is out of the match. The others
## learn of it like of anything else he did.
func drop(player: int) -> void:
	if not player in _gone:
		_gone.append(player)
		_talks.erase(player)


func _speak_for_the_gone() -> void:
	if _gone.is_empty():
		return
	var p = Pad.new()
	p.buttons = Pad.GONE
	var v := pack(p)
	for i in _gone:
		while known_of[i] < world.frame + 1 + delay:
			_learn(i, v)


# --- Running side by side ---

## How far we are ahead of the others by our own count, against how far they think they are. The host goes by the one
## who is furthest behind, and the others by him: in the end all run together.
func _is_ahead() -> bool:
	var most := -99.0
	for player in _talks:
		var t: Dictionary = _talks[player]
		if t.heard_at > 0:
			var now_there: float = t.frame + pings[player] * 0.03 + (_ticks - t.heard_at)
			t.lead = lerpf(t.lead, world.frame - now_there, 0.1)
			most = maxf(most, (t.lead - t.their_lead) * 0.5)
	if most < how.skip_from_lead or _ticks - _skipped_at < int(how.skip_every_frames):
		return false
	_skipped_at = _ticks
	for t in _talks.values():
		t.lead -= 1.0
	return true


# --- To the others and back ---

## Has everybody got all there is to know from us?
func is_all_told() -> bool:
	for player in _talks:
		for i in _told_to(player):
			if _talks[player].has[i] < known_of[i]:
				return false
	return true


## Whose inputs this one gets from us: from the host those of everybody else, from the others only their own.
func _told_to(player: int) -> Array:
	return range(count).filter(func(i): return i != player) if me == 0 else [me]


## Every packet has all inputs the other one has not confirmed yet, so a lost one does no harm.
func tell() -> void:
	for player in _talks:
		send.call(player, _packet_for(player))


func _packet_for(player: int) -> PackedByteArray:
	var t: Dictionary = _talks[player]
	var most := MOST_SENT if count == 2 else MOST_SENT_EACH
	var b := PackedByteArray()
	b.resize(HEAD + count * 4)
	b.encode_u8(0, number)
	b.encode_u8(1, count)
	b.encode_u32(2, world.frame)
	b.encode_s16(6, clampi(roundi(t.lead * 16.0), -30000, 30000))
	b.encode_u8(8, epoch & 255)
	var sure: int = mini(known, world.frame) / int(how.hash_every_frames) * int(how.hash_every_frames)
	b.encode_u32(9, sure if _prints.has(sure) and _wrong_from > sure else 0)
	b.encode_u32(13, _prints.get(sure, 0))
	for i in count:
		b.encode_u32(HEAD + i * 4, known_of[i])
	for i in _told_to(player):
		var from: int = t.has[i] + 1
		var many := clampi(known_of[i] - t.has[i], 0, most)
		var at := b.size()
		b.resize(at + 6 + many * BYTES)
		b.encode_u8(at, i)
		b.encode_u32(at + 1, from)
		b.encode_u8(at + 5, many)
		for k in many:
			var v: int = _inputs[i][from + k]
			b.encode_u32(at + 6 + k * BYTES, v & 0xFFFFFFFF)
			b.encode_u8(at + 10 + k * BYTES, v >> 32)
	return b


## Something from this player has arrived. Nobody can speak for somebody else, but the host.
func hear(player: int, b: PackedByteArray) -> void:
	if not _talks.has(player) or b.size() < HEAD + count * 4 or b.decode_u8(0) != number or b.decode_u8(1) != count:
		return
	# First of all it has to make sense to the last byte.
	var parts := []
	var at := HEAD + count * 4
	while at < b.size():
		if at + 6 > b.size() or at + 6 + b.decode_u8(at + 5) * BYTES > b.size():
			return
		var whose := b.decode_u8(at)
		if whose >= count or whose == me or me == 0 and whose != player:
			return
		parts.append([whose, b.decode_u32(at + 1), b.decode_u8(at + 5), at + 6])
		at += 6 + b.decode_u8(at + 5) * BYTES
	var t: Dictionary = _talks[player]
	for i in count:
		t.has[i] = clampi(b.decode_u32(HEAD + i * 4), t.has[i], maxi(known_of[i], t.has[i]))
	var frame := b.decode_u32(2)
	if frame > t.frame and frame < known_of[player] + 100000:
		t.frame = frame
		t.heard_at = _ticks
		t.their_lead = b.decode_s16(6) / 16.0
	if b.decode_u8(8) == epoch & 255 and b.decode_u32(9) > 0:
		t.prints[b.decode_u32(9)] = b.decode_u32(13)
	for p in parts:
		for k in p[2]:
			if p[1] + k == known_of[p[0]] + 1 and p[1] + k <= world.frame + MOST_SENT * 2:
				_learn(p[0], b.decode_u32(p[3] + k * BYTES) | b.decode_u8(p[3] + 4 + k * BYTES) << 32)


# --- When the games differ ---

func _compare() -> void:
	for t in _talks.values():
		for f in t.prints.keys():
			if f > mini(known, world.frame):
				continue
			if _prints.has(f) and _prints[f] != t.prints[f]:
				is_split = true
			t.prints.erase(f)
	for f in _prints.keys():
		if f < world.frame - 600:
			_prints.erase(f)


## The host's game at the last frame that is certain, for the others to go on from.
func mend_message() -> Dictionary:
	is_split = false
	epoch += 1
	for t in _talks.values():
		t.prints.clear()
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
	_prints.clear()
	for t in _talks.values():
		t.prints.clear()
	_pictures = {at: _keeper.save()}
	for i in count:
		_guessed[i].clear()
		if i != me:
			known_of[i] = maxi(known_of[i], at)
	_give(at + delay, _inputs[me].get(known_of[me], pack(Pad.new())))
	for f in range(at + 1, now + 1):
		_play(f, true)
