extends SceneTree
## QA AUDIT_9: the guided road's last lesson says "Take up a staff (Q) and cast at a straw man (G)". Where the world's law fears
## magic, that cast is a crime: Ser Aldric, who has just ordered it, cries for the watch, and the sergeant arrests the newcomer on
## the crag (Dark Age, seed 2, played by keys). The training yard excuses a missing licence only (MagicLaw.on_cast).
## By the rules alone, no world is made: the law as each preset sets it, and the staff's own bolt of flame.
##   YS1  in no world a newcomer can choose is the lesson's spell a crime in the yard      RED on 0e1889845: dark_age
##   YS2  the control: where magic is feared the same spell in the street is a crime
##   YS3  the control: The Old Empire asks for a licence at most
## Run: godot --headless --path game --script res://tests/qa/pt10/test_q10_yard_spell.gd
const Knobs := preload("res://core/journey_knobs.gd")
const WORLDS := ["old_empire", "dark_age", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic"]
var fails := 0


## What MagicLaw.on_cast makes of it: "" lawful or practice, else the crime. `yard`: inside the training yard.
static func crime_of(preset: String, culture: String, yard: bool) -> String:
	var reg := MagicLaw.regime_for(String(Knobs.preset_rules(preset).get(MagicLaw.KNOB, "culture")), culture, "heat")
	var c := MagicLaw.verdict(reg, {"substance": "heat", "form": "bolt"}, false)
	return "" if yard and c == "unlicensed" else c


func _initialize() -> void:
	var bad: Array = []
	var laws := {}
	for w: String in WORLDS:
		var c := crime_of(w, "hearthfolk", true)
		laws[w] = [String(Knobs.preset_rules(w).get(MagicLaw.KNOB, "culture")), c]
		if c != "":
			bad.append(w)
	_ok("YS1", bad.is_empty(), "the yard's spell lesson is no crime in any world", "a crime in %s; the law and the crime by world %s" % [str(bad), str(laws)])
	_ok("YS2", crime_of("dark_age", "hearthfolk", false) == "forbidden", "feared magic in the street is a crime (the control)", crime_of("dark_age", "hearthfolk", false))
	_ok("YS3", crime_of("old_empire", "hearthfolk", false) != "forbidden", "The Old Empire forbids it nowhere (the control)", crime_of("old_empire", "hearthfolk", false))
	print("Q10 YARD SPELL: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, d: String) -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, d])
