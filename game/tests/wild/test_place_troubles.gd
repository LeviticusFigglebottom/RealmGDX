extends SceneTree
## Cloud Y (G128), the rules of a trouble found on coming into a town (docs/cloud/y/ENTERING.md), without a world:
##   PT1  the data: every crisis the towns' matters are about has a row; kinds the director knows; barks that fit a caption
##   PT2  a crisis the town has, and its people can put to him, is chosen; a calm town gives none (planted: a crisis nobody there
##        speaks of is not chosen)
##   PT3  the director opens one Situation of an allowed kind in a town it did not know; the same again gives the one that stands
##   PT4  cap, cooldown and "off" are the director's own (planted: with the cap lifted it does open)
##   PT5  left to itself for 60 days the director opens nothing in a town known by entry (planted: without the mark it does)
##   PT6  the director's snapshot keeps the town, the mark and the Situation
##   PT7  in and out of the edge: one entering, not many
##   PT9  a trouble still open here is not the director's clock's to settle (planted: without the log's word it is)
##   PT8  the slot's record comes back from its save; a spoilt one is refused; the oldest goes past the cap; slots are apart
## Run: godot --headless --path game --script res://tests/wild/test_place_troubles.gd

const DD := preload("res://quests/density_director.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _here(d: Object, sid: int) -> Array:
	return (d.beat_engine.get_quests_by_state("active") as Array).filter(func(q: Dictionary) -> bool: return int(q["settlement_id"]) == sid)


func _run() -> void:
	var rows: Array = PlaceTroubles.doc()["troubles"]
	var bad: Array[String] = []
	var have := {}
	var d0 := DD.new(null, 5)
	for t: Dictionary in rows:
		have[String(t["crisis"])] = true
		for k: Variant in (t["kinds"] as Array):
			if not (String(k) in d0.catalog.CORE_12_SITUATION_KINDS):
				bad.append("no kind " + String(k))
		for b: Variant in (t["bark"] as Array):
			if String(b).length() > 28:
				bad.append("too long: " + String(b))
		for l: Variant in (t["say"] as Array):
			if not String(l).contains("{teller}") or not String(l).contains("{shop}"):
				bad.append("nobody named: " + String(l).left(30))
	for m: Dictionary in (TownMatter.doc()["matters"] as Array):
		for c: Variant in ((m.get("needs", {}) as Dictionary).get("crises_any", []) as Array):
			if not have.has(String(c)):
				bad.append("no row for " + String(c))
	_gate("PT1", bad.is_empty() and rows.size() == 6, "six crises, their kinds and their words", str(bad))

	var c1 := PlaceTroubles.choose(["war", "famine"], ["famine", "siege"])
	_gate("PT2", String(c1.get("crisis", "")) == "famine" and PlaceTroubles.choose([], ["famine"]).is_empty() and PlaceTroubles.choose(["war"], []).is_empty(),
		"the crisis the town's people can put to him; none in a calm town", String(c1.get("crisis", "-")))
	_gate("PT2p", PlaceTroubles.choose(["war"], ["famine"]).is_empty(), "planted: a war, where the talk is of hunger, is not opened as either")

	var row := {"id": 77001, "name": "Farhold", "tier": 2, "famine": true, "unrest": 0.1}
	var tr := PlaceTroubles.choose(["famine"], ["famine"])
	var g1 := PlaceTroubles.open_one(d0, row, tr)
	var g2 := PlaceTroubles.open_one(d0, row, tr)
	_gate("PT3", bool(g1["ok"]) and g1["why"] == "opened" and _here(d0, 77001).size() == 1 and String(_here(d0, 77001)[0]["situation_kind"]) == "shortage"
		and g2["why"] == "stood open" and g2["quest"] == g1["quest"], "one Situation, a shortage, in Farhold; asked again, the same one", "%s %s" % [str(g1), str(g2)])

	var why: Array[String] = []
	var d1 := DD.new(null, 6)
	d1.director_strength = 0.0
	why.append(String(PlaceTroubles.open_one(d1, row, tr)["why"]))
	var d2 := DD.new(null, 6)
	d2.know_settlement(row)
	for k: String in ["shortage", "debt"]:
		d2._last_kind_spawn_day[k] = d2.current_tick / DD.TICKS_PER_DAY
	why.append(String(PlaceTroubles.open_one(d2, row, tr)["why"]))
	var d3 := DD.new(null, 6)
	d3.valley_concurrent_cap = 1
	d3.try_spawn_situation("feud", 1001)
	why.append(String(PlaceTroubles.open_one(d3, row, tr)["why"]))
	_gate("PT4", str(why) == str(["off", "kind_cooldown", "valley_concurrent_cap"]) and _here(d1, 77001).is_empty() and _here(d2, 77001).is_empty() and _here(d3, 77001).is_empty(),
		"off, in its cooldown, over the cap: nothing opened", str(why))
	d3.valley_concurrent_cap = 6
	_gate("PT4p", bool(PlaceTroubles.open_one(d3, row, tr)["ok"]), "planted: the cap lifted, it opens")

	var counts: Array[int] = []
	for marked: bool in [true, false]:
		var d4 := DD.new(null, 9)
		d4.know_settlement(row)
		(d4._settlements[77001] as Dictionary)["by_entry"] = marked
		var n := 0
		for _i in 60:
			d4.step_day()
		for h: Dictionary in d4._recent_kind_history:
			n += int(int(h["settlement_id"]) == 77001)
		counts.append(n)
	_gate("PT5", counts[0] == 0, "sixty days by itself: the director invents no trouble there")
	_gate("PT5p", counts[1] > 0, "planted: without the mark it does", "%d" % counts[1])

	# PT9: the Situation a player is about is not settled behind his back by the director's days.
	var stands: Array[bool] = []
	for held: bool in [true, false]:
		var d9 := DD.new(null, 9)
		d9.know_settlement(row)
		var g9 := PlaceTroubles.open_one(d9, row, tr)
		var lg9 := EnteringLog.new()
		lg9.put(0, 77001, {"day": 1, "crisis": "famine", "quest": String(g9["quest"]), "matter": "m", "n": 0, "heard": true, "took": true, "open": true}, 4)
		if held:
			d9.keeper = lg9.holds
		for _i in 60:
			d9.step_day()
		stands.append(String(d9.beat_engine.get_quest(String(g9["quest"])).get("state", "")) == "active")
	_gate("PT9", stands[0] and not stands[1], "sixty days on, the trouble he took up still stands (planted: without the log's word the director's clock settles it)", str(stands))

	var d5 := DD.new(null, 5)
	var back: Dictionary = d5.from_dict(d0.to_save_dict())
	_gate("PT6", bool(back["ok"]) and bool((d5._settlements[77001] as Dictionary).get("by_entry", false)) and _here(d5, 77001).size() == 1
		and String(_here(d5, 77001)[0]["quest_id"]) == String(g1["quest"]), "saved and loaded, the town and its Situation are known", str(back.get("error", "")))

	var ins := false
	var enters := 0
	for m in 400:
		var now := PlaceTroubles.is_inside(ins, 60.0 + 20.0 * sin(float(m) * 0.7), 50.0)
		enters += int(now and not ins)
		ins = now
	_gate("PT7", enters == 1 and not PlaceTroubles.is_inside(true, 96.0, 50.0) and not PlaceTroubles.is_inside(false, 65.0, 50.0), "walking to and fro on the edge he comes in once", str(enters))

	var lg := EnteringLog.new()
	for i in 5:
		lg.put(0, 100 + i, {"day": 10 + i, "crisis": "war", "quest": "q%d" % i, "matter": "m", "n": i, "heard": i > 2, "took": false, "open": i == 4}, 4)
	var lg2 := EnteringLog.new()
	var rr := lg2.from_dict(0, JSON.parse_string(JSON.stringify(lg.to_dict(0))))
	_gate("PT8", bool(rr["ok"]) and str(lg2.towns(0)) == str(lg.towns(0)) and lg2.towns(0).size() == 4 and not lg2.towns(0).has("100") and lg2.open_at(0) == 104 and lg2.open_at(1) == 0,
		"kept, bounded, by slot", str(lg2.towns(0)))
	_gate("PT8p", not bool(lg2.from_dict(0, {"schema_version": 9, "towns": {}})["ok"]) and not bool(lg2.from_dict(0, {"schema_version": 1, "towns": 3})["ok"]), "planted: a spoilt one is refused")
	print("PLACE TROUBLES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
