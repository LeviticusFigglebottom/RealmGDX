extends SceneTree
## The settlements of countries as New Journey lays them (JourneyCountry: the place's own facts and theme), by both their rules: the dressing's
## (SettlementDress.audit: a name board, no bare plot, a rail at the inn) and the places' own (SettlementAudit.faults: a well, its stalls, nothing in a way).
## The suites beside this one lay a small plan that no journey gets; on that one all was well while four plots of a real hamlet stood bare.
##   JC1 no fault in any place   JC2 planted: a square's thing in the street, a plot stripped, a well taken away, a board taken away: each is told
## SEEDS=5,6 asks others; REV=4 another number of the country.
##
## Run: godot --headless --path game --script res://world/settlement/tests/test_journey_countries.gd

const JC := preload("res://world/settlement/tools/journey_country.gd")

## Known and open, by seed and country: told, not judged. One that is no longer there is a fault as well: take it off this list.
## (Seed 5: the town's square is a wedge of 18 by 26 m between two roads, full with four stalls; the plan of the town must give it more room.)
## (Seeds 9 and 11: houses in a closed row without a hand of free ground, a wall's corner, a way in that bends off its road: 5 left of 23.)
const OPEN := {
	"5:3": ["settlement_hamlet_3 hamlet_3 square: 4 stalls, 6 are the least for a town"],
	"9:3": ["settlement_hamlet_2: the inn settlement_hamlet_2_b6 has no hitching rail", "settlement_hamlet_2: the plot of settlement_hamlet_2_b65 is bare (0 pieces)",
		"settlement_hamlet_2 way hamlet_2: no paving 15 m inside the gate at (-580, -240)"],
	"11:3": ["settlement_hamlet_1: the plot of settlement_hamlet_1_b29 is bare (0 pieces)", "settlement_hamlet_1 wall hamlet_1: two pieces overlap at (298, -576)"],
}

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if good else "FAIL", id, what])
	_bad += int(not good)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var seeds: Array = Array(OS.get_environment("SEEDS").split(",", false)).map(func(x: String) -> int: return int(x)) if OS.get_environment("SEEDS") != "" else [1, 2, 5, 6]
	var rev := int(OS.get_environment("REV")) if OS.get_environment("REV") != "" else RegionSwitch.NEW_JOURNEYS
	var d: RegionDesign
	for sd: int in seeds:
		d = JC.lay(sd, "old_empire", rev)
		var told: Array = _faults(d)
		for o: String in OPEN.get("%d:%d" % [sd, rev], []):
			_ok("JC1", told.has(o), "OPEN, seed %d: %s" % [sd, o])
			told.erase(o)
		_ok("JC1", told.is_empty() and d.settlement_recs.size() >= 3, "seed %d, country %d: %d places, %d faults %s" % [sd, rev, d.settlement_recs.size(), told.size(), told.slice(0, 12)])
	_planted(d)
	print("JOURNEY_COUNTRIES: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))


func _faults(d: RegionDesign) -> Array:
	var out: Array = Array(SettlementDress.audit(d))
	for rec: Dictionary in d.settlement_recs:
		for f: Variant in SettlementAudit.faults(d, rec):
			out.append("%s %s" % [rec["id"], f])
	return out


func _planted(d: RegionDesign) -> void:
	var rec: Dictionary = d.settlement_recs[0]
	for r: Dictionary in d.settlement_recs:
		if (r["centre_pieces"] as Array).size() > (rec["centre_pieces"] as Array).size():
			rec = r
	var whole: Array = rec["centre_pieces"]
	var line := PackedVector2Array()
	for s: Dictionary in rec["streets"]:
		if float(s["half_width"]) >= 1.0 and (line.is_empty() or SettlementPlanner.poly_len(s["points"]) > SettlementPlanner.poly_len(line)):
			line = s["points"]
	rec["centre_pieces"] = whole.duplicate(true)
	((rec["centre_pieces"] as Array)[0] as Dictionary)["pos"] = line[line.size() / 2]
	_ok("JC2", _faults(d).any(func(f: Variant) -> bool: return str(f).contains("stands in a way")), "planted: a thing of the square in the street")
	rec["centre_pieces"] = whole.filter(func(p: Dictionary) -> bool: return not MarketPlace.WELLS.has(String(p["type"])))
	_ok("JC2", _faults(d).any(func(f: Variant) -> bool: return str(f).contains("no well")), "planted: a well taken away")
	rec["centre_pieces"] = whole
	var home := ""
	for st: Dictionary in d.sites:
		if st.has("dress"):
			for p: Dictionary in st["dress"]["props"]:
				if home == "" and String(p["of"]).contains("_b") and String(p["type"]) != "name_post":
					home = String(p["of"])
	for st: Dictionary in d.sites:
		if st.has("dress"):
			st["dress"]["props"] = (st["dress"]["props"] as Array).filter(func(p: Dictionary) -> bool: return String(p["of"]) != home and String(p["type"]) != "name_post")
	var now := _faults(d)
	_ok("JC2", now.any(func(f: Variant) -> bool: return str(f).contains("is bare") or str(f).contains("hitching rail")), "planted: the plot of %s stripped" % home)
	_ok("JC2", now.any(func(f: Variant) -> bool: return str(f).contains("name board")), "planted: no name board")
