extends SceneTree
## Cloud W: the open country's towns are as far apart as its roads are long, and the road post's hours are the hours of that ground (RoadWays).
##   RW1  by hand: the shorter of two ways, a road that ends in a field joins nothing, no road at all counts as a winding path
##   RW2  three countries as they are planned: every two towns, both ways the same, never under the straight line, by the roads
##   RW3  the hours follow the ground, the horse, the gait and the length of the day; a ride of hours in the saddle is not one hour at the post (FC's took ten on the old horse; since hers trots 6.4 m/s the post says 8)
##   RW4  planted: a road shorter than the line between its ends is caught; without its roads a country is all winding paths
##   godot --headless --path game --script res://world/region/tests/test_road_ways.gd
const Planner := preload("res://world/region/region_planner.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, detail := "") -> void:
	_bad += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


static func _h(id: String, sid: int, at: Vector2) -> Dictionary:
	return {"id": id, "settlement_id": sid, "pos": at}


static func _r(a: String, b: String, m: float) -> Dictionary:
	return {"from": a, "to": b, "length_m": m}


## What is wrong with the ways of `plan`: a list of words.
static func faults(plan: Dictionary, ways: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for a: Dictionary in plan["hamlets"]:
		for b: Dictionary in plan["hamlets"]:
			var x := int(a["settlement_id"])
			var y := int(b["settlement_id"])
			if x == y or x == 0 or y == 0:
				continue
			var m := float((ways.get(x, {}) as Dictionary).get(y, -1.0))
			var line := (a["pos"] as Vector2).distance_to(b["pos"])
			if absf(m - float((ways.get(y, {}) as Dictionary).get(x, -2.0))) > 0.5:
				out.append("%s to %s is not as far as back" % [a["id"], b["id"]])
			if m < line - 0.5 or m > line * 4.0:
				out.append("%s to %s: %.0f m, %.0f in a straight line" % [a["id"], b["id"], m, line])
	return out


func _run() -> void:
	var hand := {"hamlets": [_h("hub", 1, Vector2.ZERO), _h("a", 2, Vector2(300, 0)), _h("b", 3, Vector2(0, 100))],
		"roads": [_r("hub", "j", 200.0), _r("j", "a", 200.0), _r("hub", "a", 700.0), _r("hub", "", 10.0), _r("", "b", 10.0)]}
	var w := RoadWays.between(hand, 1.4)
	_ok(is_equal_approx(w[1][2], 400.0) and is_equal_approx(w[1][3], 140.0) and is_equal_approx(w[2][1], 400.0), "RW1 the shortest way; a lane into a field joins nothing", str(w))
	for s: int in [1, 2, 3]:
		var plan: Dictionary = Planner.plan(Inputs.build(s, Inputs.demo_settlements()))
		var ways := RoadWays.between(plan)
		var bad := faults(plan, ways)
		var far: Array = (ways.values()[0] as Dictionary).values() if not ways.is_empty() else []
		var by_road := (plan["hamlets"] as Array).size() > 1 and ways.size() == (plan["hamlets"] as Array).size()
		_ok(by_road and bad.is_empty(), "RW2 country %d: %d towns, each as far as its road" % [s, ways.size()], "%s; from home %s m" % [", ".join(bad), str(far)])
		if s == 1:
			var cut := plan.duplicate()
			cut["roads"] = []
			var wild := RoadWays.between(cut)
			var x: int = wild.keys()[0]
			var paths := true
			for y: int in wild[x]:
				paths = paths and not is_equal_approx(float(wild[x][y]), float(ways[x][y]))
			var short := ways.duplicate(true)
			short[x][(short[x] as Dictionary).keys()[0]] = 10.0
			_ok(paths and not faults(plan, short).is_empty(), "RW4 planted: a way shorter than the straight line is caught; with no roads every way is a winding path")
	var ride := RoadWays.hours(3840.0, true, 1.0, 30.0)
	_ok(ride >= 6.0 and ride <= 10.0, "RW3 3840 m, some hours in one's own saddle, are no single hour at the post", "%.1f h" % ride)
	_ok(RoadWays.hours(3840.0, false, 1.0, 30.0) > ride and RoadWays.hours(1920.0, true, 1.0, 30.0) < ride and RoadWays.hours(3840.0, true, 1.0, 60.0) < ride
		and RoadWays.hours(3840.0, true, 1.2, 30.0) < ride and RoadWays.hours(1.0, true, 1.0, 30.0) == 0.5, "RW3 longer on foot; shorter for half the way, on a longer day, at a better gait")
	print("ROAD WAYS: %d failed" % _bad)
	quit(1 if _bad > 0 else 0)
