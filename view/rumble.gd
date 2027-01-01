extends Node
## Lets the controllers shake. Like the sounds it only listens: to the events of each frame, and to what the fighters
## have started doing. How much is in data/rumble.json.
##
## Only the controller a player has touched last shakes, never one that just lies there, and never for a computer player.

const GameData := preload("res://sim/game_data.gd")
const DeviceInput := preload("res://view/device_input.gd")
## A motor gets its orders again after so many ticks. Each order ends by itself soon after, should the game ever stand still.
const REMIND_TICKS := 8
const ORDER_SECONDS := 0.3
const STEPS := 20.0

var main
var how: Dictionary
## Tells a motor what to do: (device, weak, strong, seconds). Tests put another one here. Without a screen nothing shakes.
var send: Callable = func(device: int, weak: float, strong: float, seconds: float):
	if DisplayServer.get_name() == "headless":
		return
	if weak > 0.0 or strong > 0.0:
		Input.start_joy_vibration(device, weak, strong, seconds)
	else:
		Input.stop_joy_vibration(device)

## {device: [{kind, strong, weak, frames, age}]}
var _pulses := {}
## What each motor was told last: {device: [weak, strong, ticks ago]}
var _told := {}
## What each fighter was doing on the last frame.
var _seen := {}
## The window is not in front.
var _away := false


func _ready() -> void:
	how = GameData.load_json("res://data/rumble.json")


func _exit_tree() -> void:
	stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
		stop()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


## Everything stands still at once.
func stop() -> void:
	_pulses.clear()
	for device in _told:
		send.call(device, 0.0, 0.0, 0.0)
	_told.clear()


## One simulation frame is on screen.
func tick() -> void:
	for e in main.world.events:
		_feel_event(e)
	for f in main.world.fighters:
		_feel_state(f)


func _feel_event(e: Dictionary) -> void:
	match e.type:
		"hit":
			if e.doomed and main.is_decisive(e.victim):
				_feel(e.victim, "last_hit")
				_feel(e.attacker, "last_hit")
			else:
				_feel(e.victim, "hit_taken", e.damage)
				_feel(e.attacker, "hit_given", e.damage)
		"shield":
			_feel(e.victim, "blocked", e.damage)
		"counter":
			_feel(e.fighter, "counter")
		"rage":
			for f in main.world.fighters:
				_feel(f.index, "quake")
		"quake", "roar":
			# Everybody who stands on the same floor.
			for f in main.world.fighters:
				if f.index == e.fighter or f.grounded and absf(f.y - e.y) < 2.0 and absf(f.x - e.x) < 60.0:
					_feel(f.index, "quake")
		"wound":
			_feel(e.fighter, "wound", 6.0 if e.full else 0.0)
		"armor":
			_feel(e.victim, "blocked", e.damage)
		"clash":
			if not e.get("small", false):
				for i in e.fighters:
					_feel(i, "clash")
		"target":
			_feel(e.fighter, "target")
		"ko":
			_feel(e.victim, "ko")
			# Between two it is always good news for the other one.
			var by: int = 1 - e.victim if main.world.fighters.size() == 2 else e.by
			if by >= 0 and not (main.in_teams() and main.world.versus.are_mates(by, e.victim)):
				_feel(by, "ko_given")


func _feel_state(f) -> void:
	if _seen.get(f.index, -1) != f.state_count:
		_seen[f.index] = f.state_count
		if how.states.has(f.state):
			_feel(f.index, how.states[f.state])
	if f.charge > 0 and f.hitlag == 0:
		_feel(f.index, "charge", f.charge)


## The controller in the hands of this player, or DeviceInput.NOBODY.
func hand_of(player: int) -> int:
	if main.cpus.size() > player and main.cpus[player] or player > 0 and not main.world.training.is_empty():
		return DeviceInput.NOBODY
	if main.lesson and (player > 0 or main.lesson.phase == "show"):
		return DeviceInput.NOBODY
	var source: int = main.devices.in_use(player)
	return source if source >= 0 else DeviceInput.NOBODY


func _feel(player: int, kind: String, more := 0.0) -> void:
	var device := hand_of(player)
	if device != DeviceInput.NOBODY and not _away:
		_start(device, kind, more)


func _start(device: int, kind: String, more := 0.0) -> void:
	if main.data.settings.rumble <= 0:
		return
	var k: Dictionary = how.kinds[kind]
	if not _pulses.has(device):
		_pulses[device] = []
	_pulses[device].append({"kind": kind, "strong": k.strong[0] + k.strong[1] * more, "weak": k.weak[0] + k.weak[1] * more, "frames": k.frames[0] + k.frames[1] * more, "age": 0})


## A taste of the strength that has just been chosen.
func sample(device: int) -> void:
	if device >= 0:
		_pulses.erase(device)
		_start(device, "sample")


## Runs on real time, also while a hit is shown in slow motion.
func _physics_process(_delta: float) -> void:
	var quiet: bool = main.paused or main.menus.is_open() and not main.online.is_playing()
	for device in _pulses.keys():
		var left: Array = _pulses[device].filter(func(p): return p.age < p.frames and (not quiet or p.kind == "sample"))
		if left.is_empty():
			_pulses.erase(device)
		else:
			_pulses[device] = left
	for device in _told.keys():
		if not _pulses.has(device):
			_told.erase(device)
			send.call(device, 0.0, 0.0, 0.0)
	for device in _pulses:
		var weak := 0.0
		var strong := 0.0
		for p in _pulses[device]:
			# Full at first, and then it dies down. The strongest one counts, they do not add up.
			var share := clampf((1.0 - float(p.age) / p.frames) / how.fade, 0.0, 1.0)
			weak = maxf(weak, p.weak * share)
			strong = maxf(strong, p.strong * share)
			p.age += 1
		_tell(device, weak, strong)


func _tell(device: int, weak: float, strong: float) -> void:
	var rate: float = main.data.settings.rumble / 10.0
	weak = ceilf(minf(weak, 1.0) * rate * STEPS) / STEPS
	strong = ceilf(minf(strong, 1.0) * rate * STEPS) / STEPS
	var before: Array = _told.get(device, [-1.0, -1.0, 0])
	if weak == before[0] and strong == before[1] and before[2] < REMIND_TICKS:
		before[2] += 1
		return
	_told[device] = [weak, strong, 0]
	send.call(device, weak, strong, ORDER_SECONDS)
