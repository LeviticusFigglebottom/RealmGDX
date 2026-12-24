extends SceneTree
## Lane DG: carts and a road dug through (RoadBreaks, RoadTraffic), without a world: a straight road on a flat field, a
## ditch told to HandBars as ValleyEarth tells it. Every rule is asked again with a fault planted.
## Run: godot --headless --path game --script res://ai/tests/test_road_breaks.gd

class Field extends RefCounted:
	var pits: Array[Rect2] = []
	var wet := Rect2()

	func natural_y_at(_x: float, _z: float) -> float:
		return 0.0

	func ground_y_at(x: float, z: float) -> float:
		for r in pits:
			if r.has_point(Vector2(x, z)):
				return -1.5
		return 0.0

	func is_walkable(p: Vector3) -> bool:
		return not wet.has_point(Vector2(p.x, p.z))

const ROAD := "north_quarry_road"
const DT := 0.05

var _passed := 0
var _failed := 0
var field := Field.new()
var tr: RoadTraffic = null
var clock: ValleyClock = null
var seen := true


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_passed += 1
		print("  [PASS] %s; fault caught%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s (holds %s, with the fault %s) %s" % [label, good, bad, detail])


## Digs `r` out of the field and tells the walkers of its lips, as ValleyEarth does.
func _dig(r: Rect2, dug := true) -> void:
	if dug:
		field.pits.append(r)
	else:
		field.pits.erase(r)
	var cols := {}
	for z in range(floori(r.position.y * 4.0) - 1, ceili(r.end.y * 4.0) + 1):
		for x in range(floori(r.position.x * 4.0) - 1, ceili(r.end.x * 4.0) + 1):
			var c := Vector2(x + 0.5, z + 0.5) * 0.25
			var y := field.ground_y_at(c.x, c.y)
			var lip := false
			for d: Vector2 in [Vector2(0.25, 0), Vector2(-0.25, 0), Vector2(0, 0.25), Vector2(0, -0.25)]:
				lip = lip or absf(field.ground_y_at(c.x + d.x, c.y + d.y) - y) > 0.7
			cols[Vector2i(x, z)] = lip
	HandBars.set_edges(cols)


func _cart() -> RoadTraffic.Group:
	for g: RoadTraffic.Group in tr.groups:
		if g.is_cart:
			g.moving_rank = -1.0
			return g
	return null


## The road runs along +x from the origin; the cart is set `s` metres along it going out.
func _set_at(g: RoadTraffic.Group, s: float, dir := 1.0) -> void:
	for _k in 4:
		tr._place(g, 0.0, [])
		var r: Dictionary = tr.roads[ROAD]
		var span := float(r["s1"]) - float(r["s0"])
		var u := (g.s - float(r["s0"])) if g.s_dir > 0.0 else span * 2.0 - (g.s - float(r["s0"]))
		var want := (s - float(r["s0"])) if dir > 0.0 else span * 2.0 - (s - float(r["s0"]))
		g.s_offset += u - want
	g.held = 0.0
	g.turned = 0
	g.turning = false
	g.lat = NAN
	tr._place(g, 0.0, [])


## Whether any part of the team or the cart behind it is over ground that is gone.
func _over_a_pit(g: RoadTraffic.Group) -> bool:
	var f := Vector2(sin(g.yaw), cos(g.yaw))
	var side := Vector2(f.y, -f.x)
	var at := Vector2(g.pos.x, g.pos.z)
	for back: float in [-0.9, 0.0, 1.0, 2.1, 3.2]:
		for u: float in [-0.8, 0.0, 0.8]:
			var q := at - f * back + side * u
			if field.ground_y_at(q.x, q.y) < -0.5:
				return true
	return false


## Runs the traffic `secs`: {over (frames with a wheel over the pit), far (the furthest along it came), far_off (how far beside the road)}.
func _ride(g: RoadTraffic.Group, secs: float) -> Dictionary:
	var out := {"over": 0, "far": -INF, "near": INF, "beside": 0.0, "jump": 0.0}
	var was := g.pos
	for _i in int(secs / DT):
		g.drawn = seen                         # in somebody's sight: it goes, it is not set down
		tr.tick(DT, [])
		out["over"] = int(out["over"]) + int(_over_a_pit(g))
		out["far"] = maxf(float(out["far"]), g.s)
		out["near"] = minf(float(out["near"]), g.s)
		out["beside"] = maxf(float(out["beside"]), absf(g.pos.z))
		out["jump"] = maxf(float(out["jump"]), Vector2(g.pos.x - was.x, g.pos.z - was.z).length())
		was = g.pos
	return out


## The planted fault of "not flung": the same cart with nobody to see it is set where it belongs at once.
func _flung(g: RoadTraffic.Group, ditch: Rect2) -> float:
	_dig(ditch, false)
	_set_at(g, 95.0)
	_ride(g, 1.0)
	var feet := Rect2(g.s + 1.5, -20.0, 1.5, 40.0)
	_dig(feet)
	seen = false
	var j := float(_ride(g, 3.0)["jump"])
	seen = true
	_dig(feet, false)
	_dig(ditch)
	_set_at(g, 150.0)
	_ride(g, 1.0)
	return j


func _run() -> void:
	print("== test_road_breaks ==")
	HandBars.clear()
	clock = ValleyClock.new()
	clock.set_minute(11 * 60)
	var gate := AmbientBarkGate.new()
	tr = RoadTraffic.new()
	root.add_child(tr)
	tr.setup(field, clock, gate, {"visuals": false, "road_splines": {ROAD: PackedVector2Array([Vector2(0, 0), Vector2(120, 0), Vector2(240, 0)])}})
	var g := _cart()
	_ok("a cart drives the road", g != null and tr.roads.has(ROAD), g == null)
	if g == null:
		quit(1)
		return
	_set_at(g, 80.0)
	var free := _ride(g, 40.0)
	_ok("with nothing dug it goes on", float(free["far"]) > 110.0 and tr.breaks.by_road.is_empty(), float(free["beside"]) > 1.0, str(free))

	# a ditch over the road and no further: round it
	var ditch := Rect2(119.0, -3.0, 1.5, 6.0)
	_dig(ditch)
	_set_at(g, 95.0)
	var round_ := _ride(g, 60.0)
	RoadBreaks.off = true
	_set_at(g, 95.0)
	var straight := _ride(g, 60.0)
	RoadBreaks.off = false
	_ok("a short ditch is gone round, no wheel over it", int(round_["over"]) == 0 and float(round_["far"]) > 135.0 and float(round_["beside"]) > 3.0, int(straight["over"]) == 0, "%s; as it was %s" % [str(round_), str(straight)])
	var lane_z := absf(g.pos.z)
	_ok("and it is not flung there", float(round_["jump"]) < 0.25, _flung(g, ditch) < 0.25, "%.2f m a step" % float(round_["jump"]))
	_ok("it takes its lane again after it", lane_z < 0.7, float(round_["beside"]) < 0.7, "%.2f" % lane_z)
	_set_at(g, 145.0, -1.0)
	var home := _ride(g, 60.0)
	_ok("and so on the way home", int(home["over"]) == 0 and float(home["near"]) < 100.0 and float(home["beside"]) > 3.0, float(straight["beside"]) > 3.0, str(home))

	# a ditch from river to river: it stands off, says so, turns back
	_dig(ditch, false)
	var long := Rect2(119.0, -20.0, 1.5, 40.0)
	_dig(long)
	_set_at(g, 95.0)
	var wait := _ride(g, 35.0)
	var stood := g.held > 0.0 and g.slow < 0.05
	var gap := 119.0 - g.s
	_ok("a long one it stands before, well off it", int(wait["over"]) == 0 and stood and gap > 5.0 and gap < 8.0, float(wait["far"]) > 118.0, "%.1f m off after 35 s" % gap)
	var held: Array = tr.roster().filter(func(r: Dictionary) -> bool: return bool(r["held"]))
	tr.tick_barks(g.pos + Vector3(-3, 0, 0), Vector3(1, 0, 0))
	_ok("the carter says why, once", g.told and held.size() == 1, RoadBreaks.words(0) == "", str(gate.log))
	var back := _ride(g, 60.0)
	_ok("then turns back, and is never over it", g.turned == 1 and g.s < 100.0 and g.s_dir < 0.0 and int(back["over"]) == 0 and float(back["jump"]) < 0.25, float(wait["far"]) < 100.0, "s %.0f, %s" % [g.s, str(back)])

	# dug before its feet
	_dig(long, false)
	_set_at(g, 95.0)
	_ride(g, 2.0)
	var near := Rect2(g.s + 1.5, -20.0, 1.5, 40.0)
	_dig(near)
	var shy := _ride(g, 12.0)
	_ok("a hole dug at its feet does not have it: it backs away", int(shy["over"]) == 0 and near.position.x - g.s > 5.0 and float(shy["jump"]) < 0.25, near.position.x - g.s < 2.0, "%.1f m off, %s" % [near.position.x - g.s, str(shy)])
	_dig(near, false)
	var on := _ride(g, 30.0)
	_ok("filled in, it goes on", float(on["far"]) > near.end.x + 5.0, float(shy["far"]) > near.end.x, str(on))

	# over water there is no way round
	_dig(ditch)
	field.wet = Rect2(100.0, 2.0, 60.0, 20.0)
	HandBars.version += 1
	_ride(g, 1.0)
	var s1 := float(((tr.breaks.by_road[ROAD] as Array)[0] as Dictionary)["side"])
	field.wet = Rect2(100.0, -30.0, 60.0, 60.0)
	HandBars.version += 1
	_ride(g, 1.0)
	var s2 := float(((tr.breaks.by_road[ROAD] as Array)[0] as Dictionary)["side"])
	_ok("the way round keeps to dry ground, and there is none in the water", s1 < 0.0 and is_nan(s2), is_nan(s1), "%.1f and %.1f" % [s1, s2])
	print("  (info) reading the roads took %d us" % tr.breaks.last_us)
	_ok("reading the roads takes no time to speak of", tr.breaks.last_us < 20000, tr.breaks.last_us <= 0, "%d us" % tr.breaks.last_us)
	HandBars.clear()
	tr.queue_free()
	await process_frame
	print("TEST_ROAD_BREAKS: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
