extends SceneTree
## QA AUDIT_9: the guided road's last lesson says "Take up a staff (Q) and cast at a straw man (G)". Where the world's law fears
## magic, that cast is a crime: Ser Aldric, who has just ordered it, cries for the watch, and the sergeant arrests the newcomer on
## the crag (Dark Age, seed 2, played by keys). The training yard excuses a missing licence only (MagicLaw.on_cast).
## By the rules alone, no world is made: the law as each preset sets it, and the staff's own bolt of flame.
##   YS1  in no world a newcomer can choose is the lesson's spell a crime in the yard      RED on 0e1889845: dark_age
##        (cloud PR: the lesson asked for is the one the yard gives in that world, OrientationLine.needs; and the control,
##        a teacher who does not know the law, is red for dark_age as it was)
##   YS2  the control: where magic is feared the same spell in the street is a crime
##   YS3  the control: The Old Empire asks for a licence at most
## Run: godot --headless --path game --script res://tests/qa/pt10/test_q10_yard_spell.gd
const Knobs := preload("res://core/journey_knobs.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const WORLDS := ["old_empire", "dark_age", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic"]
var fails := 0


## What MagicLaw.on_cast makes of it: "" lawful or practice, else the crime. `yard`: inside the training yard.
static func crime_of(preset: String, culture: String, yard: bool) -> String:
	var reg := MagicLaw.regime_for(String(Knobs.preset_rules(preset).get(MagicLaw.KNOB, "culture")), culture, "heat")
	var c := MagicLaw.verdict(reg, {"substance": "heat", "form": "bolt"}, false)
	return "" if yard and c == "unlicensed" else c


## A town of `culture` in the world `preset`, as the law and the yard ask it.
class Town extends RefCounted:
	var config_overrides := {}
	var culture := ""
	func settlement_culture() -> String:
		return culture


## The spells the yard orders of a newcomer there, whatever hand he came with.
static func spells_ordered(preset: String, culture: String) -> int:
	var t := Town.new()
	t.config_overrides = Knobs.preset_rules(preset)
	t.culture = culture
	var n := 0
	for f: String in LineT.FLAVOURS:
		var l := LineT.new()
		l.session = t
		l.offer(0, f)
		l.begin(0)
		n += int(l.needs(0, "yard").get("spell", 0))
	return n


static func bad_worlds() -> Array:
	return WORLDS.filter(func(w: String) -> bool: return crime_of(w, "hearthfolk", true) != "" and spells_ordered(w, "hearthfolk") > 0)


func _initialize() -> void:
	var bad := bad_worlds()
	var laws := {}
	for w: String in WORLDS:
		var c := crime_of(w, "hearthfolk", true)
		laws[w] = [String(Knobs.preset_rules(w).get(MagicLaw.KNOB, "culture")), c, spells_ordered(w, "hearthfolk")]
	_ok("YS1", bad.is_empty(), "the yard's spell lesson is no crime in any world", "a crime in %s; the law, the crime and the spells ordered by world %s" % [str(bad), str(laws)])
	LineT.planted_blind_teacher = true
	_ok("YS4", bad_worlds() == ["dark_age"], "planted: the teacher who does not know the law orders the crime in Dark Age (the control)", str(bad_worlds()))
	LineT.planted_blind_teacher = false
	_ok("YS2", crime_of("dark_age", "hearthfolk", false) == "forbidden", "feared magic in the street is a crime (the control)", crime_of("dark_age", "hearthfolk", false))
	_ok("YS3", crime_of("old_empire", "hearthfolk", false) != "forbidden", "The Old Empire forbids it nowhere (the control)", crime_of("old_empire", "hearthfolk", false))
	print("Q10 YARD SPELL: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, d: String) -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, d])
