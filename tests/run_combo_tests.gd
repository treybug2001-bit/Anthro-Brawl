extends SceneTree
## The combos everybody can rely on. A change to a move that loses one of them shows up here.
## Each part plays one fighter against one other: "-- flak halvard". Without that, all thirty-six pairs in turn.

const Finder := preload("res://tests/combo_finder.gd")

## Opener, percent, what follows for certain whichever way the target steers, and what follows if they do not steer against it.
const ROUTES := {
	"flak": [
		["uthrow", 30, "dair fair nair shine", "bair uair usmash"],
		["dthrow", 60, "fsmash jab nair shine usmash", "bair dair dsmash dtilt fair ftilt grab utilt"],
		["dair", 60, "dair dsmash dtilt fair fsmash ftilt grab jab nair shine usmash utilt", ""],
		["nair", 30, "dash_attack fsmash shine usmash", "grab jab"],
		["utilt", 30, "", "dair fair nair shine usmash"],
		["dtilt", 60, "", "bair dair fair nair shine uair"],
		["jab", 90, "shine", "dsmash dtilt fair ftilt grab jab nair usmash utilt"],
		["bair", 60, "", "fsmash sspecial usmash"],
		["sspecial", 120, "", "bair dair fair nair shine"],
		["dash_attack", 90, "", "dair fair nair shine usmash"],
		["dash_attack", 120, "", "dair fair nair shine uair"],
	],
	"halvard": [
		["jab", 60, "dsmash dtilt jab sspecial uspecial utilt", "dair dash_attack fair fsmash ftilt grab nair uair usmash"],
		["dtilt", 30, "dsmash dtilt nair sspecial uspecial utilt", "fair fsmash ftilt grab jab uair usmash"],
		["nair", 60, "dair dsmash dtilt fair fsmash ftilt jab nair sspecial usmash uspecial utilt", "grab uair"],
		["uthrow", 60, "dair fair nair sspecial uair uspecial", "bair"],
		["dthrow", 30, "dsmash dtilt fair fsmash ftilt jab nair sspecial usmash uspecial utilt", "dair dash_attack grab uair"],
		["fair", 30, "fsmash sspecial usmash uspecial", "dair dash_attack dsmash dtilt fair ftilt grab jab nair nspecial_cut uair utilt"],
		["utilt", 60, "uspecial", "bair dair dash_attack fair nair nspecial_cut sspecial uair usmash"],
		["uair", 30, "", "bair dair fair nair sspecial uair uspecial"],
		["bair", 30, "", "sspecial uspecial"],
		["ftilt", 60, "", "fair fsmash jab nair sspecial uair usmash uspecial utilt"],
		["dash_attack", 90, "", "dair fair nair nspecial_cut sspecial uair usmash uspecial"],
		["fthrow", 0, "dash_attack sspecial usmash uspecial", "dsmash fair fsmash ftilt grab jab nair utilt"],
		["bair", 0, "grab sspecial uspecial", "bair dsmash dtilt fsmash ftilt jab utilt"],
		["dair", 30, "dash_attack fsmash sspecial uspecial", "dair dsmash dtilt grab usmash"],
	],
	"talon": [
		["uthrow", 60, "dair fair nair uair", "bair grab"],
		["dthrow", 30, "ftilt jab nair utilt", "dsmash dspecial dtilt fsmash grab uair usmash"],
		["dair", 60, "grab nair", "dsmash dtilt ftilt jab uair usmash utilt"],
		["utilt", 60, "grab", "bair dair fair nair uair"],
		["dtilt", 60, "", "bair dair fair grab nair uair usmash"],
		["jab", 60, "", "dash_attack dsmash dtilt ftilt grab jab nair uair usmash utilt"],
		["jab", 90, "", "ftilt grab jab utilt"],
		["sspecial", 90, "", "bair grab nair uair"],
		["nair", 30, "jab", "utilt"],
		["fair", 0, "dash_attack grab", ""],
		["uair", 30, "nair", "bair grab uair"],
		["uair", 60, "", "grab uair"],
		["fthrow", 90, "", "dash_attack"],
		["ftilt", 30, "", "ftilt grab jab nair utilt"],
		["ftilt", 60, "", "dash_attack grab nair"],
		["bair", 60, "", "dash_attack grab"],
	],
	"yuzu": [
		["sspecial", 60, "dsmash dtilt fair fsmash ftilt jab nair sspecial usmash utilt", ""],
		["dthrow", 30, "fsmash ftilt jab utilt", "dash_attack dsmash fair grab nair sspecial usmash"],
		["uthrow", 60, "nair", "bair fair sspecial uair usmash"],
		["ftilt", 90, "", "bair dair fair nair sspecial uair"],
		["dtilt", 90, "", "bair dash_attack fair nair sspecial uair"],
		["utilt", 60, "", "bair nair sspecial uair usmash utilt"],
		["nair", 30, "dash_attack grab sspecial", "dsmash dtilt fsmash ftilt jab utilt"],
		["fair", 30, "dash_attack fsmash grab sspecial", "dsmash dtilt fair ftilt jab nair usmash utilt"],
		["jab", 90, "", "dsmash dtilt fair ftilt grab jab nair utilt"],
		["dair", 60, "", "bair dair dash_attack fair nair sspecial uair"],
		["fair", 60, "", "dash_attack fair fsmash sspecial usmash"],
		["uair", 30, "", "uair"],
		["fthrow", 60, "", "dash_attack fair grab nair sspecial"],
		["dash_attack", 60, "", "fair nair sspecial"],
		["ftilt", 60, "", "bair dash_attack fair nair sspecial uair"],
	],
	"bruno": [
		["dair", 0, "dtilt ftilt grab jab utilt", ""],
		["dair", 60, "usmash", "bair dair dsmash dtilt fair fsmash ftilt jab nair uair utilt"],
		["cuthrow", 0, "utilt", "nair usmash"],
		["cuthrow", 30, "nair", "uair utilt"],
		["cuthrow", 60, "uair", "fair"],
		["cdthrow", 30, "", "dtilt ftilt grab jab utilt"],
		["cdthrow", 60, "", "dash_attack dtilt ftilt grab jab usmash utilt"],
		["cfthrow", 0, "", "dash_attack"],
		["uthrow", 0, "nair", "uair utilt"],
		["uthrow", 30, "uair", "fair"],
		["dthrow", 30, "", "dtilt ftilt grab jab usmash utilt"],
		["nair", 30, "dash_attack grab", "usmash"],
		["fair", 60, "", "dtilt ftilt grab jab nair usmash utilt"],
		["jab", 60, "", "dash_attack dtilt ftilt grab jab usmash utilt"],
		["dtilt", 30, "", "dtilt jab utilt"],
		["dtilt", 90, "", "dash_attack nair usmash utilt"],
		["uair", 60, "", "fair nair uair"],
		["utilt", 60, "", "uair"],
	],
	"trotter": [
		["nair", 0, "dtilt ftilt jab uspecial", "dsmash grab utilt"],
		["nair", 30, "dash_attack grab sspecial", "dspecial fsmash jab usmash uspecial"],
		["dair", 0, "dtilt ftilt jab uspecial utilt", ""],
		["dair", 60, "uspecial", "dsmash dtilt ftilt grab jab nair uair usmash utilt"],
		["dair", 90, "dspecial sspecial usmash uspecial", "bair dair fair fsmash nair uair utilt"],
		["fair", 30, "", "dair dspecial fair nair sspecial uair uspecial"],
		["bair", 0, "dash_attack grab sspecial usmash", "dspecial uspecial"],
		["uair", 30, "", "uair uspecial"],
		["utilt", 60, "", "bair dair dspecial fair nair uair uspecial"],
		["dtilt", 30, "", "dtilt ftilt jab uspecial utilt"],
		["dtilt", 90, "", "nair uspecial utilt"],
		["dash_attack", 30, "ftilt jab", "dsmash uspecial utilt"],
		["dash_attack", 90, "", "dspecial nair uair uspecial"],
		["uthrow", 0, "bair dspecial nair uair usmash uspecial utilt", "sspecial"],
		["uthrow", 30, "bair dspecial nair sspecial uair usmash uspecial utilt", ""],
		["uthrow", 60, "bair dspecial nair uair uspecial", "dair sspecial"],
		["uthrow", 90, "bair dair dspecial fair nair uair uspecial", "sspecial"],
		["dthrow", 0, "dtilt ftilt grab jab uspecial", "dsmash dspecial nair uair usmash utilt"],
		["dthrow", 30, "ftilt jab usmash uspecial", "bair dash_attack dsmash dspecial dtilt grab nair sspecial uair utilt"],
		["dthrow", 60, "dspecial sspecial usmash uspecial", "bair dash_attack dsmash dtilt fsmash ftilt grab jab nair uair utilt"],
		["dthrow", 90, "dspecial sspecial usmash uspecial", "bair dash_attack dsmash dtilt fsmash ftilt grab jab nair uair utilt"],
	],
}

## What does not reach somebody, though it does all the others: {who is hit: {fighter: {"opener percent": what}}}.
## Bruno is the heaviest and tallest, and Dr. Trotter is by far the smallest, heavy and falls slowly, so both are out of reach sooner.
const NOT_ON := {
	"bruno": {
		"flak": {"jab 90": "fair"},
		"halvard": {"nair 60": "dair", "dair 30": "dair", "bair 0": "bair dsmash dtilt"},
		"talon": {"jab 60": "dsmash"},
		"yuzu": {"utilt 60": "sspecial", "nair 30": "dsmash dtilt ftilt utilt"},
	},
	"trotter": {
		"flak": {"bair 60": "fsmash", "uthrow 30": "usmash", "dair 60": "fair", "nair 30": "dash_attack", "dash_attack 120": "dair fair nair shine"},
		"halvard": {"dash_attack 90": "nspecial_cut usmash", "utilt 60": "dash_attack usmash", "uthrow 60": "nair", "ftilt 60": "jab", "dair 30": "dair", "fthrow 0": "dsmash", "nair 60": "dair", "dtilt 30": "dsmash nair"},
		"talon": {"sspecial 90": "bair nair", "fthrow 90": "dash_attack", "utilt 60": "dair fair", "ftilt 60": "dash_attack", "dtilt 60": "dair usmash", "dair 60": "dtilt", "uair 30": "grab", "ftilt 30": "grab"},
		"yuzu": {"ftilt 90": "bair dair nair", "dtilt 90": "dash_attack", "utilt 60": "sspecial", "uthrow 60": "usmash", "ftilt 60": "dash_attack", "fthrow 60": "grab", "fair 60": "fsmash", "dash_attack 60": "sspecial", "dair 60": "dash_attack", "uair 30": "uair", "fair 30": "dash_attack grab", "dthrow 30": "fsmash grab jab"},
		"bruno": {"uair 60": "nair", "dair 60": "dair dtilt", "uthrow 30": "uair fair", "dthrow 30": "usmash", "cuthrow 30": "nair utilt", "cuthrow 0": "utilt", "uthrow 0": "nair utilt"},
		"trotter": {"dair 90": "fsmash", "utilt 60": "bair", "nair 30": "sspecial"},
	},
}

var passed := 0
var failed := 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for who in ROUTES:
		for foe in ROUTES:
			if a.size() < 2 or a[0] == who and a[1] == foe:
				_pair(who, foe)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func check(what: String, ok: bool, got = "") -> void:
	if ok:
		passed += 1
		print("  ok    ", what)
	else:
		failed += 1
		print("  FAIL  ", what, "   got: ", got)


func _pair(who: String, foe: String) -> void:
	var finder = Finder.new(who, foe)
	for r in ROUTES[who]:
		var found: Dictionary = finder.from(r[0], r[1])
		var lost := []
		var spared: PackedStringArray = NOT_ON.get(foe, {}).get(who, {}).get("%s %d" % [r[0], r[1]], "").split(" ", false)
		for id in r[2].split(" ", false):
			if found.get(id, []) != [true, true, true] and not id in spared:
				lost.append(id)
		for id in r[3].split(" ", false):
			if not found.has(id) and not id in spared:
				lost.append(id)
		check("%s on %s at %d%%: %s still leads into all it should" % [who, foe, r[1], r[0]], lost.is_empty(), {"lost": lost, "found": found.keys()})
