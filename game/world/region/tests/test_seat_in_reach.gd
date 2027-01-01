extends SceneTree
## From country number 5 on a journey has a place in reach from which a realm is ruled (RegionPlanner._choose_seat).
##   SR1  which: his own realm's capital first, then the nearest foreign one that is a town at least, then any that near; where none
##        lies so near his own realm's greatest place has a governor. Planted: rows without the words, a capital too far away
##   SR2  journeys as the menu begins them (three worlds, two seeds): each country has the one place, under its own true name, and its
##        seat stands there: a hall, a guard and a store in one ring; a governor's court is the small one
##   SR3  number 4 plans from rows without those words, and says of no place who rules it
##   godot --headless --path game --script res://world/region/tests/test_seat_in_reach.gd [-- presets=old_empire,dark_age] [seeds=1,2]

const Planner := preload("res://world/region/region_planner.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


## [id, x, tier, seat, own] -> what is chosen, "" for nothing.
static func _chosen(rows: Array) -> String:
	var p: RefCounted = Planner.new()
	p.rules = {"far": {"town_tier": 2, "seat": {"reach_k": 1.6}}}
	p.settlements = ([[1, 0, 1, false, true]] + rows).map(func(r: Array) -> Dictionary:
		return {"id": r[0], "x": r[1], "z": 0, "tier": r[2], "population": 100, "seat": r[3], "own": r[4]})
	p.focus_id = 1
	var got: Dictionary = p._choose_seat(p._by_distance(p._focus()))
	return "" if got.is_empty() else "%s %d" % [got["as"], int(got["rec"]["id"])]


func _which() -> void:
	var asked := [
		["his own before a nearer foreign one", [[2, 10, 3, true, false], [3, 15, 2, true, true]], "realm 3"],
		["a foreign town before a nearer foreign village", [[2, 10, 0, true, false], [3, 15, 2, true, false], [4, 20, 3, false, true]], "realm 3"],
		["a village that rules itself, where there is no other", [[2, 10, 0, true, false], [3, 15, 2, false, true], [4, 20, 3, false, false]], "realm 2"],
		["his own realm's town has a governor where the capital is far away", [[2, 10, 0, false, true], [3, 15, 2, false, true], [4, 20, 3, false, false], [5, 90, 4, true, true]], "governor 3"],
		["the greatest near place has one where home is all there is of his realm", [[2, 10, 2, false, false], [3, 15, 3, false, false], [5, 90, 4, true, false]], "governor 3"],
	]
	var bad: Array = []
	for a: Array in asked:
		var got := _chosen(a[1])
		if got != String(a[2]):
			bad.append("%s: %s, not %s" % [a[0], got, a[2]])
	_ok("SR1", bad.is_empty(), "%d countries on paper have their seat where it should be" % asked.size(), str(bad) if not bad.is_empty() else "")
	var plain: Array = (asked[0][1] as Array).map(func(r: Array) -> Array: return [r[0], r[1], r[2], false, false])
	_ok("SR1", _chosen(plain) == "governor 2", "(fault) rows that say nothing of rulers have no capital in them", _chosen(plain))


func _run() -> void:
	_which()
	var presets := "old_empire,frontier_colonies,dark_age"
	var seeds := "1,2"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("presets="):
			presets = a.trim_prefix("presets=")
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=")
	var bad: Array = []
	var n := 0
	for preset: String in presets.split(",", false):
		for sv: String in seeds.split(",", false):
			var tag := "%s %s" % [preset, sv]
			var d: RegionDesign = JourneyCountry.lay(int(sv), preset, RegionSwitch.TOWNED)
			var of := d.settlement_recs.filter(func(r: Dictionary) -> bool: return r.has("ruled_by") and not r.has("of"))
			n += 1
			if of.size() != 1:
				bad.append("%s: %d places a realm is ruled from" % [tag, of.size()])
				continue
			var rec: Dictionary = of[0]
			var seat := {}
			for c: Dictionary in rec.get("compounds", []):
				if String(c["id"]) == SeatPlan.ID:
					seat = c
			print("     %s: %s, %s of the %s, %.0f m off, ruled by a %s; seat %s; misses %s" % [tag, rec["name"], rec.get("tier", "hamlet"), rec["culture"], (rec["pos"] as Vector2).length(), rec["ruled_by"],
				(seat["rect"] as Rect2).size if not seat.is_empty() else "none", rec["misses"]])
			if seat.is_empty():
				bad.append("%s: no seat stands in %s" % [tag, rec["name"]])
				continue
			var ids: Array = (rec["buildings"] as Array).map(func(b: Dictionary) -> String: return String(b["id"]))
			for who: String in ["rule", "guard", "store"]:
				if not ids.has(String((seat["serves"] as Dictionary).get(who, ""))):
					bad.append("%s: nobody's house is the %s's" % [tag, who])
			if String(rec["ruled_by"]) == "governor" and maxf((seat["rect"] as Rect2).size.x, (seat["rect"] as Rect2).size.y) > 45.0:
				bad.append("%s: a governor in a king's castle" % tag)
	_ok("SR2", bad.is_empty() and n > 0, "%d journeys have a place in reach from which a realm is ruled, and its seat stands" % n, str(bad) if not bad.is_empty() else "")
	var four: RegionDesign = JourneyCountry.lay(1, "old_empire", RegionSwitch.QUARTERED)
	var told: Array = Inputs.reduce_settlements([{"id": 1, "seat": true, "own": false}])
	_ok("SR3", four.settlement_recs.all(func(r: Dictionary) -> bool: return not r.has("ruled_by")) and told[0].has("seat") and not told[0].has("own") and not Inputs.reduce_settlements([{"id": 1}])[0].has("seat"),
		"number 4 says of none of its %d places who rules it" % four.settlement_recs.size())
	print("SUMMARY test_seat_in_reach: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
