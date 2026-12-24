extends SceneTree
## Nothing grows in the road before a gate. The ground before a gate is given to the town, so the field knows no road there
## (RegionDesign.give_ground); what keeps plants off (RegionPager._off_the_way) has to know it from RegionPager.ways_in_towns.
## At every gate of every town of test_ways_ridden's seven sets, from the gate out along its road until the field's road
## begins again: every half metre, across the road's whole width, is known as a way by one of the two. Planted: only the
## seven metres straight before a gate, as it was when a pine stood in a road.
##
## Run: godot --headless --path game --script res://world/region/tests/test_gate_roads_clear.gd

const D := preload("res://world/region/region_design.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const Ridden := preload("res://world/region/tests/test_ways_ridden.gd")
const OUT_M := 40.0

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


## Places in the roads before the gates that no rule knows as a way, and how many were asked.
func _unknown(d: RegionDesign, ways: Array) -> Array:
	var bad: Array[String] = []
	var asked := 0
	for rec: Dictionary in d.settlement_recs:
		for w: Dictionary in rec.get("walls", []):
			if not bool(w["gate"]):
				continue
			var gate: Vector2 = w["pos"]
			for rd: Dictionary in d.plan["roads"]:
				var pts: PackedVector2Array = rd["points"]
				if SettlementPlanner.poly_dist(gate, pts) > 2.0:
					continue
				var hw := float(rd["half_width"])
				for i in range(1, pts.size()):
					var dir := (pts[i] - pts[i - 1]).normalized()
					for k in ceili(pts[i].distance_to(pts[i - 1]) / 0.5):
						var m := pts[i - 1] + dir * 0.5 * k
						if m.distance_to(gate) > OUT_M or (m - gate).dot(w["dir"]) < 0.0:      # outside the gate
							continue
						for s: float in [-0.9, -0.5, 0.0, 0.5, 0.9]:
							var p := m + Vector2(-dir.y, dir.x) * hw * s
							asked += 1
							var edge := RegionSites._road_at(d, p.x, p.y).x
							for wy: Array in ways:
								if edge > 0.0 and (wy[0] as Rect2).has_point(p):
									edge = minf(edge, SettlementPlanner.poly_dist(p, wy[1]) - float(wy[2]))
							if edge > 0.05:
								bad.append("%s, %s at %s, %.0f m from the gate: %.1f m beside any way" % [rec["id"], rd["id"], p, p.distance_to(gate), edge])
	return [bad, asked]


func _run() -> void:
	var planted := 0
	var gates := 0
	for spec: Array in Ridden.SETS:
		var sv := int(spec[0])
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sv)
		SettlementPlanner.tool_facts = spec.slice(1).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
		var d := RegionDesign.new()
		d.setup(bel, sv, D.make_plan(sv, [], 0, {}), true)
		SettlementPlanner.tool_facts = []
		for rec: Dictionary in d.settlement_recs:
			gates += (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w["gate"])).size()
		var t0 := Time.get_ticks_usec()
		var ways := RegionPager.ways_in_towns(d)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var got := _unknown(d, ways)
		for b: String in (got[0] as Array).slice(0, 6):
			print("       ", b)
		_ok((got[0] as Array).is_empty(), "set %s: %d places in the roads before the gates, %d no way to the plants (%.0f ms)" % [spec, got[1], (got[0] as Array).size(), ms])
		planted += (_unknown(d, RegionPager.ways_in_towns(d, false))[0] as Array).size()
	_ok(gates > 20, "%d gates were asked" % gates)
	_ok(planted > 0, "planted: only the seven metres before a gate kept clear, %d places are found" % planted)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
