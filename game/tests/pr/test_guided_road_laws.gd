extends SceneTree
## Does any step of the guided road order something the realm punishes? (Dark Age: the yard's last lesson was a spell, the spell a
## crime, and the newcomer was arrested on the crag.) Every world a newcomer can choose x every people a town can have x every hand
## he can come with, against the laws the walked valley answers with: magic (MagicLaw), the curfew's hours (realm_laws.json), the
## crimes of the watch's sheet (DeedJudge). By the rules alone, no world is made.
##   GL1  every counter of every step has its row in ACTS: a new step has to say here what it makes him do
##   GL2  no spell is ordered where that spell is forbidden; where it is not, the lesson is the spell
##   GL3  no step's act is a crime of the sheet, but what the sheet itself excuses (the outlaws of the crag: self-defence)
##   GL4  what a step can only do at an hour (the first evening, the yard's lessons) lies outside the curfew
##   GL5  no errand of the notice board, the townsfolk or their work asks for a kind of thing the law punishes
##   GL6  planted: a blind teacher is found by GL2, a step that asks for a deer by GL3, a lesson at midnight by GL4
## Prints the table (docs/cloud/pr/ROAD_LAWS.md).
## Run: godot --headless --path game --script res://tests/pr/test_guided_road_laws.gd
const LineT := preload("res://quests/orientation/orientation_line.gd")
const Judge := preload("res://people/deed_judge.gd")
const Knobs := preload("res://core/journey_knobs.gd")
const JourneyStart := preload("res://scenes/valley/journey_start.gd")
const E := preload("res://people/people_enums.gd")
const BOLT := {"substance": "heat", "form": "bolt"}

## counter -> what he does for it: {deed (a kind of the watch's sheet, "" for none), sub, excused, cast, hours [from, to]}
var ACTS := {
	"at_flagon": {"deed": "", "hours": [JourneyStart.START_HOUR, 22]}, "welcomed": {"deed": "", "hours": [JourneyStart.START_HOUR, 22]},
	"rested": {"deed": "", "hours": [18, 22]}, "morning": {"deed": ""},
	"bought": {"deed": ""}, "board_read": {"deed": ""},
	"guard": {"deed": "", "yard": true}, "parry": {"deed": "", "yard": true}, "light": {"deed": "", "yard": true}, "heavy": {"deed": "", "yard": true},
	"bow": {"deed": "", "yard": true}, "throw": {"deed": "", "yard": true}, "spell": {"deed": "", "yard": true, "cast": BOLT},
	"crag_clear": {"deed": "Kill", "sub": "bandit", "excused": E.DF_SELF_DEFENCE},      # ValleyDeeds.bandit_slain files it so
	"horse": {"deed": ""}, "barrow_reached": {"deed": ""},
	# the steps of the first line (WilkinLine.STEPS)
	"flagon": {"deed": "", "hours": [JourneyStart.START_HOUR, 22]}, "ask": {"deed": "", "hours": [JourneyStart.START_HOUR, 22]},
	"aldric": {"deed": "", "yard": true}, "crag": {"deed": "Kill", "sub": "bandit", "excused": E.DF_SELF_DEFENCE}, "wagon": {"deed": ""},
	"barrow": {"deed": ""}, "clear": {"deed": ""}, "home": {"deed": ""},
}

var fails := 0


class Town extends RefCounted:
	var config_overrides := {}
	var culture := ""
	func settlement_culture() -> String:
		return culture


func _ok(id: String, ok: bool, what: String, d: Variant = "") -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(d).left(900)])


func _names(dir: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(ProjectSettings.globalize_path("res://").path_join("../data").path_join(dir)):
		if f.ends_with(".json") and not f.begins_with("_"):
			out.append(f.get_basename())
	out.sort()
	return out


## [[world, people, hand, counter]] of the orders to cast where casting is forbidden, and [] of the spells left out for nothing.
func _casts(rows: Dictionary) -> Array:
	var bad: Array = []
	var idle: Array = []
	for w: String in _names("config/presets"):
		for c: String in _names("cultures"):
			var t := Town.new()
			t.config_overrides = Knobs.preset_rules(w)
			t.culture = c
			var reg := MagicLaw.regime_in(t, "heat")
			var banned := MagicLaw.verdict(reg, BOLT, false) == "forbidden"
			for f: String in LineT.FLAVOURS:
				var l := LineT.new()
				l.session = t
				l.offer(0, f)
				l.begin(0)
				for sid: String in LineT.step_ids():
					var needs := l.needs(0, sid)
					for k: String in needs:
						if banned and (ACTS.get(k, {}) as Dictionary).has("cast"):
							bad.append([w, c, f, k])
					if not banned and sid == "yard" and not needs.has("spell"):
						idle.append([w, c, f])
				rows[w] = rows.get(w, {})
				(rows[w] as Dictionary)[reg] = ((rows[w] as Dictionary).get(reg, []) as Array)
				if f == "blade":
					((rows[w] as Dictionary)[reg] as Array).append([c, "throw" if l.needs(0, "yard").has("throw") else "spell"])
	return [bad, idle]


static func _crimes(acts: Dictionary) -> Array:
	return acts.keys().filter(func(k: String) -> bool:
		var a: Dictionary = acts[k]
		return String(a["deed"]) != "" and Judge.is_crime(StringName(String(a["deed"])), StringName(String(a.get("sub", "")))) and int(a.get("excused", 0)) == 0)


## The counters whose hours run into the curfew's, `from` to `until`.
static func _late(acts: Dictionary, from: int, until: int, yard: Array) -> Array:
	return acts.keys().filter(func(k: String) -> bool:
		var h: Array = acts[k].get("hours", yard if bool(acts[k].get("yard", false)) else [])
		return not h.is_empty() and (int(h[1]) > from or int(h[0]) < until))


func _initialize() -> void:
	var missing: Array = WilkinLine.STEPS.filter(func(k: String) -> bool: return not ACTS.has(k))
	for sid: String in LineT.step_ids():
		for f: String in LineT.FLAVOURS:
			for k: String in LineT.requirements(sid, f):
				if not ACTS.has(k) and not missing.has(k):
					missing.append(k)
	_ok("GL1", missing.is_empty(), "every counter of the road says what it makes him do", missing)
	var rows := {}
	var cast := _casts(rows)
	_ok("GL2", (cast[0] as Array).is_empty() and (cast[1] as Array).is_empty(), "no spell ordered where it is forbidden, none left out where it is not",
		{"ordered": (cast[0] as Array).slice(0, 4), "left out": (cast[1] as Array).slice(0, 4)})
	_ok("GL3", _crimes(ACTS).is_empty(), "no step is a crime of the watch's sheet", _crimes(ACTS))
	var law: Dictionary = {}
	for r: Dictionary in (DataRoot.load_json("politics/realm_laws.json") as Dictionary)["laws"]:
		if String(r["id"]) == "curfew":
			law = r["n"]
	var yard := _span("ser_aldric", "drilling_recruits")
	_ok("GL4", yard.size() == 2 and _late(ACTS, int(law["from_hour"]), int(law["until_hour"]), yard).is_empty(),
		"the evening and the yard's hours lie outside the curfew", {"curfew": [law["from_hour"], law["until_hour"]], "yard": yard})
	var kinds := {}
	for rel: String in ["quests/errands.json"]:
		var d: Variant = DataRoot.load_json(rel)
		for e: Variant in ((d as Dictionary).get("errands", (d as Dictionary).get("rows", [])) as Array):
			var g: Dictionary = (e as Dictionary).get("goal", {})
			kinds[String(g.get("kind", "bring"))] = int(kinds.get(String(g.get("kind", "bring")), 0)) + 1
	var odd := kinds.keys().filter(func(k: String) -> bool: return not (k in ["bring", "word", "look", "clear"]))
	_ok("GL5", odd.is_empty() and not kinds.is_empty(), "errands ask for goods, a word, a look or an emptied den", kinds)
	LineT.planted_blind_teacher = true
	var blind: Array = _casts({})[0]
	LineT.planted_blind_teacher = false
	var deer := ACTS.duplicate(true)
	deer["deer"] = {"deed": "Poach"}
	var night := ACTS.duplicate(true)
	night["vigil"] = {"deed": "", "hours": [23, 24]}
	var worlds := {}
	for b: Array in blind:
		worlds[b[0]] = int(worlds.get(b[0], 0)) + 1
	_ok("GL6", worlds.has("dark_age") and _crimes(deer) == ["deer"] and _late(night, int(law["from_hour"]), int(law["until_hour"]), yard) == ["vigil"],
		"planted: each of the three is found", [worlds, _crimes(deer), _late(night, int(law["from_hour"]), int(law["until_hour"]), yard)])
	for w: String in rows:
		for reg: String in rows[w]:
			var by := {}
			for r: Array in rows[w][reg]:
				by[r[1]] = (by.get(r[1], []) as Array) + [r[0]]
			for les: String in by:
				print("LAW | %s | %s | %s | %s |" % [w, reg, les, ", ".join(PackedStringArray(by[les]))])
	print("GUIDED ROAD LAWS: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)


## [from, to] hours of a resident's activity by his schedule.
@warning_ignore("integer_division")
static func _span(key: String, activity: String) -> Array:
	var table := ResidentScheduleTable.new(1, false)
	var on := range(48).filter(func(i: int) -> bool: return String(table.at(key, i * 30).get("activity", "")) == activity)
	return [int(on[0]) / 2, (int(on[-1]) + 2) / 2] if not on.is_empty() else []
