extends SceneTree
## Belorgard's stone bridge by the mill, as a rider takes it: bank to bank on the middle of its road, felt on the collision itself by
## the measure of test_ways_ridden (no lip above 0.10 m, no slope a cart cannot climb, nothing in a horse's way), the country off.
## The horse stuck at its west end, (-84, 9), in the ride of 2026-12-22.
##   godot --headless --path game --script res://world/region/tests/test_hub_bridge_ridden.gd

const Ways := preload("res://world/region/tests/test_ways_ridden.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	await physics_frame
	await physics_frame
	var space := vw.get_world_3d().direct_space_state
	var pts := PackedVector2Array()
	var x := -104.0
	while x <= -30.0:                                   # the road's middle, asked of the landscape
		var best := INF
		var at := Vector2(x, 6.0)
		for i in 160:
			var z := -12.0 + float(i) * 0.25
			var q: float = vw.landscape._query_road_info(x, z).x
			if q < best - 0.01:
				best = q
				at = Vector2(x, z)
		pts.append(at)
		x += 2.0
	var bad := _ride(vw, space, pts)
	for b: String in bad:
		print("         " + b)
	_ok(bad.is_empty(), "the bridge by the mill is ridden over: %d places a cart would stop at" % bad.size())
	# planted: a sill across the deck
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.5, 0.14, 7.0)
	cs.shape = bx
	body.add_child(cs)
	vw.add_child(body)
	body.global_position = Vector3(-66.0, Ways.ground(space, Vector2(-66.0, 6.0), vw.ground_y_at(-66.0, 6.0)) + 0.07, 6.0)
	await physics_frame
	await physics_frame
	_ok(_ride(vw, space, pts).size() > bad.size(), "a sill 0.14 m high across the deck is felt")
	print("       %d ms" % (Time.get_ticks_msec() - t0))
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _ride(vw: ValleyWorld, space: PhysicsDirectSpaceState3D, pts: PackedVector2Array) -> Array[String]:
	var out: Array[String] = []
	var L := SettlementPlanner.poly_len(pts)
	for tr: float in Ways.TRACKS:
		var hs := PackedFloat64Array()
		var k := 0.0
		while k <= L:
			var pa: Array = SettlementPlanner.poly_at(pts, k)
			var along: Vector2 = pa[1]
			var p: Vector2 = pa[0] + Vector2(-along.y, along.x) * tr
			hs.append(Ways.ground(space, p, vw.ground_y_at(p.x, p.y)))
			if tr == 0.0 and hs.size() % 5 == 1:
				var bar: String = Ways.bulk(space, p, along, hs[-1])
				if bar != "":
					out.append("%s in the way at (%.1f, %.1f)" % [bar, p.x, p.y])
			k += Ways.STEP_M
		for f: Array in Ways.judge(hs):
			var fp: Vector2 = SettlementPlanner.poly_at(pts, float(f[0]))[0]
			var i := int(round(float(f[0]) / Ways.STEP_M))
			out.append("%s at (%.1f, %.1f), track %+.1f: %.2f to %.2f m" % [f[1], fp.x, fp.y, tr, hs[maxi(i - 1, 0)], hs[i]])
	return out
