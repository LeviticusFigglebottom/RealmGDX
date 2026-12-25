extends SceneTree
## Cloud U, the country's roads (RoadRoutes, pure): a net of five roads, three towns, a crossroads and a gate.
##   RT1  the shortest way over the crossroads, each road with its own direction
##   RT2  between two towns of the country a party stands as far along its way as it is in the Chronicle
##   RT3  to and from a place outside it goes by the gate on that side, at its true distance; past the gate it is not here
##   RT4  it walks over the crossroads: at every minute it is on exactly one road, and it moves on without a gap
##   RT5  by night it camps where it is
## Each with a planted fault that must be caught.
## Run: godot --headless --path game --script res://tests/roadlife/test_road_routes.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("RESULT road_routes %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _road(a: Vector2, b: Vector2) -> Dictionary:
	return {"pts": PackedVector2Array([a, (a + b) * 0.5, b]), "len": a.distance_to(b)}


## A (0,0) - j (600,0) - B (600,800); A - B by a longer way over C; the gate lies east of j.
static func _net() -> Dictionary:
	var at := {"hub": Vector2.ZERO, "junction_1": Vector2(600, 0), "hamlet_1": Vector2(600, 800), "hamlet_2": Vector2(-900, 800), "edge_1": Vector2(1400, 0)}
	var roads := {}
	var rows: Array = []
	for e: Array in [["r1", "hub", "junction_1"], ["r2", "hamlet_1", "junction_1"], ["r3", "hub", "hamlet_2"], ["r4", "hamlet_2", "hamlet_1"], ["r5", "junction_1", "edge_1"]]:
		roads[e[0]] = _road(at[e[1]], at[e[2]])
		rows.append({"id": e[0], "from": e[1], "to": e[2]})
	var nodes: Array = at.keys().map(func(n: String) -> Dictionary: return {"id": n})
	return RoadRoutes.graph(roads, {"nodes": nodes, "roads": rows, "hamlets": [{"id": "hub", "node": "hub", "settlement_id": 1}, {"id": "hamlet_1", "node": "hamlet_1", "settlement_id": 2},
		{"id": "hamlet_2", "node": "hamlet_2", "settlement_id": 3}]})


func _run() -> void:
	var g := _net()
	var vox := {1: Vector2.ZERO, 2: Vector2(40000, 0), 3: Vector2(-9000, 9000), 9: Vector2(90000, 1000), 8: Vector2(-90000, 0)}
	var w := RoadRoutes.way(g, "hub", "hamlet_1")
	_gate("RT1", w.size() == 2 and w[0].road == "r1" and bool(w[0].fwd) and w[1].road == "r2" and not bool(w[1].fwd) and RoadRoutes.length(w) == 1400.0, "the shortest way over the crossroads", str(w))
	var cut := g.duplicate(true)
	(cut.ways["junction_1"] as Array).clear()
	_gate("RT1p", RoadRoutes.way(cut, "hub", "hamlet_1").size() != 0 and RoadRoutes.length(RoadRoutes.way(cut, "hub", "hamlet_1")) > 1400.0, "planted: the crossroads shut, the long way round is taken")

	var rt := RoadRoutes.route(g, {"origin": 1, "destination": 2, "x": 10000, "z": 0}, vox)
	_gate("RT2", not rt.is_empty() and is_equal_approx(float(rt.m), 350.0), "a quarter of its road behind it in the Chronicle, a quarter here", str(rt.get("m")))
	_gate("RT2p", RoadRoutes.route(g, {"origin": 2, "destination": 1, "x": 10000, "z": 0}, vox).m == 1050.0, "planted: the same place on the way back is not the same metre")

	var ot := RoadRoutes.route(g, {"home": 1, "goal": 9, "x": 16 * 700, "z": 0}, vox)
	var back := RoadRoutes.route(g, {"home": 9, "goal": 1, "x": 16 * 700, "z": 0}, vox)
	_gate("RT3", not ot.is_empty() and String(ot.way[-1].road) == "r5" and float(ot.m) == 700.0 and float(back.m) == 700.0 and String(back.way[0].road) == "r5", "to and from the east by the east gate, 700 m from the town", "%s %s" % [str(ot), str(back)])
	_gate("RT3p", RoadRoutes.route(g, {"home": 1, "goal": 9, "x": 16 * 1500, "z": 0}, vox).is_empty() and RoadRoutes.route(g, {"home": 1, "goal": 8, "x": -1600, "z": 0}, vox).is_empty() \
		and RoadRoutes.route(g, {"home": 9, "goal": 8, "x": 0, "z": 0}, vox).is_empty(), "planted: past the gate, to a side without a gate, or only passing: not on these roads")

	var d := RoadLifeMix.doc()
	var names := {0: "?", 1: "Aford", 2: "Beton"}
	var t0 := 3.0 * 1440.0 + 9.0 * 60.0
	var rec := RoadParties.chronicle_rec(d, {"kind": "caravan", "id": 77, "origin": 1, "destination": 2, "x": 10000, "z": 0}, t0, names)
	var on := RoadRoutes.on_roads(RoadRoutes.route(g, {"origin": 1, "destination": 2, "x": 10000, "z": 0}, vox), rec)
	var walk := _walk(d, on, t0, 0.25)
	_gate("RT4", int(walk.gaps) == 0 and int(walk.twice) == 0 and float(walk.leap) < 2.0 * RoadLifeMix.m_per_game_min(1.0) * 0.25 + 0.01 and String(walk.end) == "r2", "over the crossroads without a gap, on one road at a time, to the end of its way", str(walk))
	var short := on.duplicate(true)
	for r: Dictionary in short:
		r.erase("whole")
	_gate("RT4p", int(_walk(d, short, t0, 0.25).gaps) > 0, "planted: ending at each road's margin, it is lost at the crossroads")

	var tn := 3.0 * 1440.0 + 23.5 * 60.0
	var nrec: Array = on.map(func(r: Dictionary) -> Dictionary: return r.merged({"t_at": tn}, true))
	var s0 := _on(d, nrec, tn)
	var s1 := _on(d, nrec, tn + 60.0)
	_gate("RT5", s0.size() == 1 and s1.size() == 1 and String(s1[0].state) == "camp" and absf(float(s1[0].s) - float(s0[0].s)) < 0.01, "by night it camps where it is", str([s0.map(func(p: Dictionary) -> float: return p.s), s1.map(func(p: Dictionary) -> float: return p.s)]))


## The party on the net's roads at T.
static func _on(d: Dictionary, recs: Array, T: float) -> Array:
	var out: Array = []
	for r: Dictionary in recs:
		var road := {"id": r.road, "key": 1, "klass": "lane", "len": {"r1": 600.0, "r2": 800.0}[r.road], "tags": ["*"]}
		road["s0"] = 4.0
		road["s1"] = float(road.len) - 4.0
		out.append_array(RoadParties.parties_on(d, road, {"seed": 1, "T": T, "knob": 0.0, "facts": {}, "chronicle": [r]}))
	return out


static func _walk(d: Dictionary, recs: Array, t0: float, dt: float) -> Dictionary:
	var out := {"gaps": 0, "twice": 0, "leap": 0.0, "end": "", "m": 0.0}
	var last := -1.0
	var T := t0
	var v := RoadLifeMix.m_per_game_min(1.0)
	while T < t0 + 1040.0 / v:
		var here := _on(d, recs, T)
		if here.is_empty():
			out.gaps += 1
		else:
			if here.size() > 1:
				out.twice += 1
			var p: Dictionary = here[0]
			var m := float(p.s) if p.road == "r1" else 1400.0 - float(p.s)
			if last >= 0.0:
				out.leap = maxf(out.leap, absf(m - last))
			last = m
			out.end = p.road
		T += dt
	out.m = last
	return out
