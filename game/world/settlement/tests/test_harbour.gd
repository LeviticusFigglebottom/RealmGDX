extends SceneTree
## A harbour town (SettlementHarbour, HarbourShips): for four peoples on four countries the quay lies on the shore, the town's
## streets reach it, its boats and its ship float clear of what is built, and she sails off and comes home by the clock.
##   godot --headless --path game --script res://world/settlement/tests/test_harbour.gd

const D := preload("res://world/region/region_design.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const CASES := [[1, "town/market_town:hearthfolk"], [2, "town/port:fjordfolk"], [3, "city/port:imperial"], [7, "village/port:fenfolk"], [11, "hamlet/hamlet:hearthfolk"]]

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for ask: Array in CASES:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(ask[0])
		SettlementPlanner.tool_facts = [Lab.facts_of(String(ask[1]))]
		var d := RegionDesign.new()
		d.setup(bel, ask[0], D.make_plan(ask[0], [], 0, {}), true)
		var said := "%s, seed %d" % [ask[1], ask[0]]
		var recs := d.settlement_recs.filter(func(r0: Dictionary) -> bool: return not (r0.get("harbour", {}) as Dictionary).is_empty())
		_ok(recs.size() == 1, "%s: one harbour (%d)" % [said, recs.size()])
		for rec: Dictionary in recs:
			_harbour(d, rec, said)
	SettlementPlanner.tool_facts = []
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _harbour(d: RegionDesign, rec: Dictionary, said: String) -> void:
	var h: Dictionary = rec["harbour"]
	var line: PackedVector2Array = h["line"]
	var worst := 0.0
	for p in line:
		worst = maxf(worst, absf(d._query_river_info(p.x, p.y).x + 3.0))
	_ok(worst < 1.6, "%s: the quay follows the shore (%d pieces, at most %.1f m off)" % [said, line.size() - 1, worst])
	# ---- the streets come down to it
	var streets: Array = rec["streets"]
	var quay: Array = streets.filter(func(s: Dictionary) -> bool: return s.has("quay"))
	var meets := false
	for s: Dictionary in streets:
		if not s.has("quay") and not quay.is_empty():
			var pts: PackedVector2Array = s["points"]
			for e: Vector2 in [pts[0], pts[pts.size() - 1]]:
				meets = meets or SettlementPlanner.poly_dist(e, quay[0]["points"]) < 4.5
	_ok(quay.size() == 1 and meets, "%s: a street of the town comes out on the quay" % said)
	var there := {}
	for b: Dictionary in rec["buildings"]:
		if SettlementPlanner.poly_dist(b["pos"], quay[0]["points"] if not quay.is_empty() else line) < 14.0:
			there[String(b["type"])] = true
	print("       on the quay: %s" % [there.keys()])
	_ok(not there.is_empty(), "%s: houses front it" % said)
	# ---- what floats there floats, and lies in nothing
	var berths: Array = (h["berths"] as Array).duplicate()
	if h.has("ship"):
		berths.append({"boat": h["ship"]["boat"], "pos": h["ship"]["pos"], "dir": -(h["ship"]["out"] as Vector2)})
	var aground := 0
	var struck := 0
	for i in berths.size():
		var b2: Dictionary = berths[i]
		var hull: Dictionary = HarbourProps.BOATS[String(b2["boat"])]
		var p2: Vector2 = b2["pos"]
		if d.water_at(p2.x, p2.y) - d.sample_height(p2.x, p2.y) < float(hull["d"]):
			aground += 1
		for j in range(i + 1, berths.size()):
			struck += 1 if _hulls_meet(b2, berths[j]) else 0
		for jt: Dictionary in h["jetties"]:
			var o: Vector2 = jt["dir"]
			var rel := p2 - (jt["root"] as Vector2)
			if rel.dot(o) > -2.0 and rel.dot(o) < 8.0 * float(jt["runs"]) + 5.0 and absf(rel.dot(Vector2(-o.y, o.x))) < 1.2 + float(hull["b"]):
				struck += 1
	_ok(berths.size() > 1 and aground == 0 and struck == 0, "%s: %d boats, none aground (%d), none in another or a jetty (%d)" % [said, berths.size(), aground, struck])
	var twice := berths + [{"boat": berths[0]["boat"], "pos": (berths[0]["pos"] as Vector2) + Vector2(0.5, 0.0), "dir": berths[0]["dir"]}] if not berths.is_empty() else []
	_ok(not twice.is_empty() and _hulls_meet(twice[0], twice[twice.size() - 1]), "%s: planted, two boats in one berth are caught" % said)
	# ---- her voyage
	if String(rec.get("tier", "")) in ["town", "city", "village"]:
		_ok(h.has("ship"), "%s: a ship is at home here" % said)
	var tr := HarbourShips.track_of(d, rec)
	if tr.is_empty():
		return
	var shallow := 0
	var pts2: PackedVector2Array = tr["pts"]
	for p3 in pts2:
		if d.water_at(p3.x, p3.y) - d.sample_height(p3.x, p3.y) < 0.5:
			shallow += 1
	_ok(shallow == 0, "%s: her way has water under it (%d of %d points shallow, %.0f m, %s)" % [said, shallow, pts2.size(), float(tr["length"]), "out of the country" if tr["leaves"] else "to the far end"])
	var was := HarbourShips.state(tr, 0.0, 20.0)
	var jumps := 0
	var tied := 0
	var away := 0
	var sailing := 0
	for k in 1440 * 12:                       # a day, a twelfth of a minute at a time (a quarter of a second)
		var st := HarbourShips.state(tr, float(k) / 12.0, 20.0)
		if st.is_empty():
			away += 1
			if not was.is_empty() and (was["pos"] as Vector2).distance_to(pts2[pts2.size() - 1]) > 3.0:
				jumps += 1
		else:
			tied += 1 if st["berth"] else 0
			sailing += 1 if st["sail"] else 0
			if not was.is_empty() and ((st["pos"] as Vector2).distance_to(was["pos"]) > 1.2 or (st["dir"] as Vector2).dot(was["dir"]) < 0.7) and not (was["pos"] as Vector2).distance_to(pts2[pts2.size() - 1]) < 1.5:
				jumps += 1
		was = st
	_ok(jumps == 0, "%s: she never jumps nor spins (%d)" % [said, jumps])
	_ok(tied > 1440 * 4 and sailing > 200 and (away > 0 or not bool(tr["leaves"])), "%s: of a day she is tied up %d minutes, under sail %d, away %d" % [said, tied / 12, sailing / 12, away / 12])


## Whether two hulls overlap, each a row of circles along its keel.
func _hulls_meet(a: Dictionary, b: Dictionary) -> bool:
	var ha: Dictionary = HarbourProps.BOATS[String(a["boat"])]
	var hb: Dictionary = HarbourProps.BOATS[String(b["boat"])]
	for i in range(-4, 5):
		var p := (a["pos"] as Vector2) + (a["dir"] as Vector2) * float(ha["l"]) * float(i) / 10.0
		for j in range(-4, 5):
			if p.distance_to((b["pos"] as Vector2) + (b["dir"] as Vector2) * float(hb["l"]) * float(j) / 10.0) < float(ha["b"]) + float(hb["b"]):
				return true
	return false
