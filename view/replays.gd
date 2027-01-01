extends RefCounted
## Keeps every match that is played here, against friends next to you, the computer or friends far away. While it runs it
## is written down (sim/recording.gd), and at its end it goes into a file of a few thousand bytes. view/playback.gd shows it again.
##
## Online everybody keeps his own copy. Only frames for which all presses have arrived are written down, so all copies
## have the same match in them, whatever each one saw for a moment before it was mended.

const GameData := preload("res://sim/game_data.gd")
const Recording := preload("res://sim/recording.gd")
const Colors := preload("res://view/colors.gd")
const Style := preload("res://view/style.gd")
const Course := preload("res://sim/course.gd")

const ENDING := ".replay"
const HABITS := ["tap_jump", "input_buffer_frames"]

var main
## Numbers from data/replays.json.
var how: Dictionary
## Where they are. "" keeps nothing: so it is when a script runs the game, as tests do, to leave the player's own alone.
var folder := "user://replays"
## Deleted ones go into the recycle bin.
var use_bin := true
## The match that is being written down, or null.
var tape = null
## The file of the last match, or "" if it was not kept.
var last := ""

## The options as they were on the last frame.
var _habits := {}
var _was_called := false


func _init(owner_) -> void:
	main = owner_
	how = GameData.load_json("res://data/replays.json")


# --- Writing down ---

## The match that has just been set up is one to keep. Online, me is our side.
func begin(me := -1) -> void:
	last = ""
	tape = Recording.new()
	var w = main.world
	_habits = _habits_now()
	_was_called = false
	var ids: Array = w.fighters.map(func(f): return f.character.id)
	tape.begin(ids.size())
	tape.head = {"version": main.online.game_version(), "print": GameData.print_of(main.data.stage.id, Recording.everybody(ids, w.versus.rules)), "when": int(Time.get_unix_time_from_system()), "stage": main.data.stage.id,
		"rules": w.versus.rules.duplicate(), "fighters": ids, "colors": main.colors.duplicate(), "names": main.player_names.duplicate(), "teams": w.versus.team.duplicate() if w.versus.in_teams() else [],
		"habits": w.fighters.map(func(f): return _habits.merged(f.habits, true)), "numbers": _tried_out(), "me": me,
		"check_every": int(main.online.how.hash_every_frames if me >= 0 else how.check_every_frames), "frames": 0, "kos": [], "played": 0, "winner": -1, "kept": false}


func _habits_now() -> Dictionary:
	var out := {}
	for key in HABITS:
		out[key] = main.data.settings[key]
	return out


## Shared numbers that are not as in the files. The value editor of the training can change them for as long as the game runs.
func _tried_out() -> Dictionary:
	var usual := GameData.flatten(GameData.load_json("res://data/common.json"))
	var out := {}
	for key in usual:
		if main.data.common[key] != usual[key]:
			out[key] = main.data.common[key]
	return out


## At this computer: everybody's presses for the frame that comes next.
func before_step(pads: Array) -> void:
	if tape == null:
		return
	var next: int = main.world.frame + 1
	var habits := _habits_now()
	if habits != _habits:
		_habits = habits
		tape.changes.append([next, "habits", habits])
	if main.world.versus.called and not _was_called:
		_was_called = true
		tape.changes.append([next, "called"])
	tape.add(pads)


## ...and the frame has been played.
func after_step() -> void:
	if tape == null:
		return
	var frame: int = main.world.frame
	if frame % int(tape.head.check_every) == 0:
		tape.add_check(frame, main.world.state_hash())
	note(main.world.events, frame)


## Online: a frame that nothing can change any more, from net/rollback.gd. print_ is its fingerprint, or 0.
func hear(frame: int, pads: Array, print_: int) -> void:
	if tape and frame == tape.frames + 1:
		tape.add(pads)
		if frame % int(tape.head.check_every) == 0:
			tape.add_check(frame, print_)


## Knockouts, for the marks on the line.
func note(events: Array, frame: int) -> void:
	if tape:
		for e in events:
			if e.type == "ko":
				tape.head.kos.append([frame, e.victim])


## Something went wrong with it.
func give_up() -> void:
	tape = null


## The match is over, or somebody has had enough of it. One that was broken off is only kept if there is something to see.
func end(is_finished: bool) -> void:
	if tape == null:
		return
	var it = tape
	tape = null
	var v = main.world.versus
	if folder == "" or it.frames == 0 or not is_finished and (v.played < how.least_seconds * 60 or is_course(it.head)):
		return
	it.head.merge({"frames": it.frames, "played": v.played, "winner": v.winner if is_finished else -1}, true)
	last = _save(it)
	_tidy()


func _save(it) -> String:
	var when := local_time(it.head.when)
	var side: String = " P%d" % (it.head.me + 1) if it.head.me >= 0 else ""
	var name: String = "%04d-%02d-%02d %02d.%02d.%02d %s%s" % [when.year, when.month, when.day, when.hour, when.minute, when.second, "-".join(it.head.fighters.map(func(id): return id.capitalize())), side]
	var path := folder.path_join(name + ENDING)
	var again := 1
	while FileAccess.file_exists(path):
		again += 1
		path = folder.path_join("%s (%d)%s" % [name, again, ENDING])
	return path if _write(path, it.to_bytes()) else ""


## Written next to it first, so that nothing is ever lost halfway.
static func _write(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var done := f.store_buffer(bytes)
	f.close()
	return done and DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".new"), ProjectSettings.globalize_path(path)) == OK


## The oldest ones make room, but for those that somebody wanted to keep.
func _tidy() -> void:
	if _files().size() <= mini(int(how.keep_last), int(how.keep_last_courses)):
		return
	var loose := all().filter(func(t): return not t.head.get("kept", false))
	# A course is done again and again. Those do not push out the matches.
	var short := func(t): return not t.head.is_empty() and is_course(t.head)
	for t in loose.filter(func(q): return not short.call(q)).slice(int(how.keep_last)) + loose.filter(short).slice(int(how.keep_last_courses)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(t.path))


# --- What there is ---

func _files() -> Array:
	return Array(DirAccess.get_files_at(folder)).filter(func(f): return f.ends_with(ENDING)) if folder != "" and DirAccess.dir_exists_absolute(folder) else []


## Every replay, the newest first: [{path, head, trouble}]. trouble says why it cannot be shown, or is "".
func all() -> Array:
	var out := []
	var known := {}
	for file in _files():
		var path := folder.path_join(file)
		var head := _head_of(path)
		out.append({"path": path, "head": head, "trouble": _trouble_with(head, known), "file": file})
	out.sort_custom(func(p, q): return p.head.get("when", 0) > q.head.get("when", 0) if p.head.get("when", 0) != q.head.get("when", 0) else p.file > q.file)
	return out


static func _head_of(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var size := Recording.head_size(f.get_buffer(8))
	return Recording.read_head(f.get_buffer(size)) if size > 0 else {}


## The presses only make the same match with the same numbers.
func _trouble_with(head: Dictionary, known := {}) -> String:
	if head.is_empty():
		return "This file cannot be read"
	var newer := "Made with version %s, which has other fighters or stages" % head.version
	var all := Recording.everybody(head.fighters, head.rules)
	if not head.stage in main.data.settings.stages + main.data.settings.courses or not all.all(func(id): return id in main.data.settings.roster + main.data.settings.bosses):
		return newer
	return "" if head.print == GameData.print_of(head.stage, all, known) else newer


## Ready to be shown, or null.
func read(path: String):
	var it = Recording.from_bytes(FileAccess.get_file_as_bytes(path))
	if it == null or _trouble_with(it.head) != "":
		return null
	for i in it.head.fighters.size():
		it.head.colors[i] = Colors.clean(it.head.fighters[i], it.head.colors[i])
	return it


## Marks it to stay, or not.
func keep(path: String, on: bool) -> bool:
	var bytes := FileAccess.get_file_as_bytes(path)
	var head := _head_of(path)
	return not head.is_empty() and _write(path, Recording.with_head(bytes, head.merged({"kept": on}, true)))


## Into the recycle bin, where there is one.
func erase(path: String) -> void:
	var real := ProjectSettings.globalize_path(path)
	if not use_bin or OS.move_to_trash(real) != OK:
		DirAccess.remove_absolute(real)
	if path == last:
		last = ""


func show_folder() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	OS.shell_open(ProjectSettings.globalize_path(folder))


# --- In words ---

static func local_time(when: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(when + int(Time.get_time_zone_from_system().bias) * 60)


## "Dec 25, 15:54"
static func when_text(when: int) -> String:
	var t := local_time(when)
	return "%s %d, %02d:%02d" % [["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][t.month - 1], t.day, t.hour, t.minute]


## One against a line of opponents?
static func is_survival(head: Dictionary) -> bool:
	return head.rules.get("each", []).any(func(o): return o.has("line"))


## Somebody alone with ten targets?
static func is_course(head: Dictionary) -> bool:
	return head.rules.get("targets", false)


## "3:41", from frames.
static func length_text(frames: int) -> String:
	return "%d:%02d" % [frames / 3600, frames / 60 % 60]


static func result_text(head: Dictionary) -> String:
	if is_course(head):
		return "All targets in " + Course.time_text(head.played)
	if is_survival(head):
		return "Survival, %d beaten" % head.kos.filter(func(k): return k[1] != 0).size()
	if head.winner < 0:
		return "Broken off"
	if head.rules.get("teams", false):
		if head.me >= 0:
			return "Your team won" if head.teams[head.me] == head.teams[head.winner] else "The other team won"
		return Style.TEAM_NAMES[mini(head.teams[head.winner], 1)] + " won"
	var who: String = head.names[head.winner]
	return {"YOU": "You won", "FRIEND": "Your friend won"}.get(who, who + " won")
