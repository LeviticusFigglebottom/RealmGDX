extends SceneTree
## Cloud WE: the meetings on the road that the weather makes, as rules (docs/cloud/we/between.md); no valley.
##   WM1  every row can be staged: a look, a prompt, three to five choices, a way to walk on, and no word in braces that nobody fills
##   WM2  the sky decides which: none in fair weather, the tree in rain, another tree in thunder, the cart in mud, the bell in fog
##   WM3  few: each once in a day, two in a day at most, all of them again the next day
##   WM4  a name stays: somebody helped or wronged comes again once from the next day on, never one who only shared a tree; settled it is done
##   WM5  the record goes through a save as it was; a broken one opens empty; a save without it opens
##   WM6  whoever can be bound says later what it was
##   WM8  their quiet stretch is shorter than the road's own, and there is one
##   WM9  a kind that comes again has another scene
##   WM7  without a hook the road's own draw never brings one (fast travel, older journeys)
## Each with a planted fault.
## godot --headless --path game --script res://tests/we/test_we_way_meets_unit.gd

const D := preload("res://world/wild/wild_encounter_director.gd")
const FILLED := ["name", "road", "news", "money", "place", "deed", "count", "count_word"]
var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "  [%s]" % str(detail) if str(detail) != "" else ""])


## What is wrong with the rows of `d`, in words.
func _wrong(d: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in d["kinds"]:
		var r: Dictionary = d["kinds"][k]
		if not (d["looks"] as Dictionary).has(k):
			out.append(k + ": nobody to see")
		var cs: Array = r["choices"]
		if cs.size() < 3 or cs.size() > 5:
			out.append("%s: %d choices" % [k, cs.size()])
		if String(cs[-1]["id"]) != "avoid":
			out.append(k + ": no way to walk on")
		var known := FILLED + (r["amounts"] as Dictionary).keys()
		var re := RegEx.create_from_string("\\{([a-z_]+)\\}")
		for m: RegExMatch in re.search_all(JSON.stringify([r["texts"], cs])):
			if not known.has(m.get_string(1)):
				out.append("%s: {%s}" % [k, m.get_string(1)])
		for c: Dictionary in cs:
			for eff: Dictionary in [c, c.get("win", {}), c.get("lose", {})]:
				var how := String(eff.get("bond", ""))
				if how in [RoadWeather.HELPED, RoadWeather.WRONGED] and String((d["deeds"].get(k, {}) as Dictionary).get(how, "")) == "":
					out.append("%s: %s and nothing to say of it later" % [k, how])
			if String(c["outcome"] if c.has("outcome") else (c["win"] as Dictionary).get("outcome", "")) == "":
				out.append("%s %s: no end" % [k, c["id"]])
	return out


func _e(id: int, kind: String) -> Dictionary:
	return {"id": id, "kind": kind, "vars": {"name": "Runa Cobb", "who": "a carter", "road": "the long road"}}


func _run() -> void:
	var d := RoadWeather.doc()
	var wrong := _wrong(d)
	_gate("WM1", wrong.is_empty() and (d["kinds"] as Dictionary).size() == 8, "every row can be staged and says only what is filled in", str(wrong))
	var bad := d.duplicate(true)
	bad["kinds"]["sky_cart"]["texts"]["body"] = "{nobody} stands here."
	(bad["looks"] as Dictionary).erase("sky_fog")
	(bad["deeds"]["sky_oak"] as Dictionary).erase("helped")
	_gate("WM1 planted", _wrong(bad).size() == 3, "a word nobody fills, a row nobody is seen in, a deed nobody can tell of", str(_wrong(bad)))

	var r := RoadWeather.fitting({"rain": true})
	_gate("WM2", RoadWeather.fitting({}).is_empty() and RoadWeather.fitting({"fair": true}).is_empty() and r == ["sky_oak"] and RoadWeather.fitting({"storm": true}) == ["sky_storm_oak"]
		and RoadWeather.fitting({"mud": true}) == ["sky_cart"] and RoadWeather.fitting({"fog": true}) == ["sky_fog"], "the sky decides which", str(r))
	_gate("WM2 planted", RoadWeather.fitting({"again": true}).size() == 2, "a sky called 'again' would bring the two who come of themselves")

	var st := {}
	RoadWeather.placed(st, "sky_oak", 7)
	var one := RoadWeather.may_come(st, "sky_oak", 7) == false and RoadWeather.may_come(st, "sky_cart", 7)
	RoadWeather.placed(st, "sky_cart", 7)
	_gate("WM3", one and not RoadWeather.may_come(st, "sky_fog", 7) and RoadWeather.may_come(st, "sky_fog", 8) and not RoadWeather.may_come(st, "sky_oak", 8)
		and not RoadWeather.may_come(st, "sky_oak", 11) and RoadWeather.may_come(st, "sky_oak", 12), "each once and two in a day; another the next day, the same one after five days")
	var spoken := {}
	for n in 3:
		spoken[WildEncounters.scene_of(d["kinds"]["sky_oak"]["texts"], {"id": 9, "vars": {"scene": n}})] = true
	_gate("WM9", spoken.size() == 3 and RoadWeather.times(st, "sky_oak") == 1 and WildEncounters.scene_of({"body": "one"}, {"id": 4, "vars": {}}) == "one", "each time another scene, and a kind with one keeps it")
	st["way"]["met"] = []
	st["way"]["came"] = {}
	_gate("WM3 planted", RoadWeather.may_come(st, "sky_oak", 7), "a record that forgets the day lets the same one come again")

	st = {}
	RoadWeather.bind(st, _e(3, "sky_oak"), "shared", 10)
	var none := RoadWeather.again(st, 12).is_empty()
	RoadWeather.bind(st, _e(4, "sky_cart"), "wronged", 10)
	var b := RoadWeather.again(st, 11)
	var early := RoadWeather.again(st, 10).is_empty()
	var late := RoadWeather.again(st, 40).is_empty()
	b["last"] = 11
	var twice := RoadWeather.again(st, 11).is_empty() and not RoadWeather.again(st, 12).is_empty()
	var words := RoadWeather.deed_words(b)
	RoadWeather.settle(st, 4)
	_gate("WM4", none and int(b.get("id", 0)) == 4 and early and late and twice and RoadWeather.again(st, 12).is_empty(), "who was wronged comes again, not the same day, not for ever, not twice a day; settled it is done")
	st["way"]["bonds"][1]["how"] = "wronged"
	_gate("WM4 planted", not RoadWeather.again(st, 12).is_empty(), "a debt nobody strikes out comes again")
	_gate("WM6", words.contains("the long road") and not words.contains("{"), "they say what it was", words)

	var log := WildEncounterLog.new()
	log.slot(0)["way"] = st["way"]
	RoadWeather.placed(log.slot(0), "sky_fog", 12)
	var packed: Variant = JSON.parse_string(JSON.stringify(log.to_dict(0)))
	var back := WildEncounterLog.new()
	var ok := bool(back.from_dict(0, packed)["ok"])
	var same := RealmRng.canonical_json(back.slot(0)["way"]) == RealmRng.canonical_json(log.slot(0)["way"])
	_gate("WM5", ok and same, "the record goes through a save as it was", RealmRng.canonical_json(back.slot(0)["way"]).left(160))
	(packed as Dictionary)["way"] = {"day": "x", "met": ["nobody", 3], "bonds": [{"id": 1}, 7]}
	var broken := WildEncounterLog.new()
	broken.from_dict(0, packed)
	(packed as Dictionary).erase("way")
	var old := WildEncounterLog.new()
	_gate("WM5b", (broken.slot(0)["way"]["bonds"] as Array).is_empty() and (broken.slot(0)["way"]["met"] as Array).is_empty() and bool(old.from_dict(0, packed)["ok"])
		and RoadWeather.may_come(old.slot(0), "sky_fog", 12) and RoadWeather.again(old.slot(0), 12).is_empty(), "a broken record opens empty, an older save opens without one")
	var lost: Dictionary = log.to_dict(0)
	lost.erase("way")
	var forgot := WildEncounterLog.new()
	forgot.from_dict(0, lost)
	_gate("WM5 planted", not RoadWeather.may_come(back.slot(0), "sky_fog", 12) and RoadWeather.may_come(forgot.slot(0), "sky_fog", 12), "a save that leaves it out brings the same one twice in a day")

	var full := D.doc()
	var facts := {"on_road": 1.0, "storm": 1.0, "fog": 1.0, "season_winter": 1.0, "night": 1.0}
	var w := D.weights(full, facts)
	var ours: Array = w.keys().filter(func(k: String) -> bool: return RoadWeather.is_own(k))
	_gate("WM7", ours.size() == 8 and ours.all(func(k: String) -> bool: return float(w[k]) == 0.0), "without a hook none of them is ever drawn", str(ours.size()))
	var hooked := D.weights(full, facts, [{"kind": "sky_fog", "weight": RoadWeather.num("weight")}])
	_gate("WM7b", float(hooked["sky_fog"]) == 3.0, "with one it is", str(hooked["sky_fog"]))
	var view := {"walked_m": 100.0, "last_m": 0.0, "now_min": 1.0e5, "last_min": 0.0, "play_s": 100.0, "last_play_s": 0.0, "hold_until_s": 500.0, "checks": 1, "eager": INF}
	var plain := String(D.due(full, view, 1.0, 5, 0)["reason"])
	RoadWeather.shorten(view, D.quiet_bounds(full, 1.0))
	var short_q := String(D.due(full, view, 1.0, 5, 0)["reason"])
	var soon := view.duplicate()
	soon["play_s"] = 60.0
	_gate("WM8", plain == "quiet" and short_q != "quiet" and String(D.due(full, soon, 1.0, 5, 0)["reason"]) == "quiet", "their quiet stretch is shorter than the road's, and there is one", [plain, short_q])
	var owed := {"evening": WildEvening.begin()}
	var passed := {"evening": {"due": true, "from_min": 5, "wait": 0, "kind": "evening_ember", "echo": ""}}
	_gate("WM10", WildEvening.is_waited_for(owed, [], 0.0, 720.0) and not WildEvening.is_waited_for(passed, ["evening_ember"], 9.0, 720.0) and WildEvening.is_waited_for(passed, [], 9.0, 720.0) and not WildEvening.is_waited_for(passed, [], 800.0, 720.0) and not WildEvening.is_waited_for({"evening": {}}, [], 0.0, 720.0) and not WildEvening.is_waited_for({}, [], 0.0, 720.0),
		"while the world's own first meeting is owed the weather's wait for it, and no longer")
	# the fire by the road: its flame must stand out of the logs that lean together over it
	var logs := 0.0
	for th: Array in RoadWeather.doc()["looks"]["sky_fire"]["things"]:
		if String(th[0]) == "watch_fire":
			logs = float(AiVoxelModels.doc()["models"]["watch_fire"]["size"][1]) / 16.0 * float(th[4])
	var tip := func(size: float, lift: float) -> float:
		var top := 0.0
		for i in 60:                                  # the highest cube of a second of the flame
			for c in 12:
				top = maxf(top, float((VoxelFlame.pose(i / 60.0, c / 12.0, c % 3, 0.0)[0] as Vector3).y))
		return lift + top * size / 16.0
	_gate("WM11", logs > 0.5 and float(tip.call(ValleyWayMeets.FLAME, ValleyWayMeets.FLAME_LIFT_M)) > logs + 0.15, "the flame stands out of its logs", "logs %.2f m, flame %.2f m" % [logs, tip.call(ValleyWayMeets.FLAME, ValleyWayMeets.FLAME_LIFT_M)])
	_gate("WM11 planted", float(tip.call(0.8, 0.05)) < logs, "the fire as it was burned unseen among them", "%.2f m" % tip.call(0.8, 0.05))
	print("WAY MEETS UNIT: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
