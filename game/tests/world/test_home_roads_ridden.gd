extends SceneTree
## Belorgard's own roads as a hoof meets them (the lead's rule, worldgen's test_ways_ridden does the same for the open country): rays go
## down on the collision every ten centimetres along each road's middle and 0.7 m to each side.
##   HR1  nothing on the way stands up more than LIP_M, on any road, the stone bridge and both its ends among them
##   HR2  a horse's trunk (1.6 x 1.5 x 1.1 m) passes along the middle of every road without a touch
##   HR3  planted: a step of half a metre in a run of heights is named
##   godot --headless --path game --script res://tests/world/test_home_roads_ridden.gd

const LIP_M := 0.10
const STEP_M := 0.1

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


static func _ground(space: PhysicsDirectSpaceState3D, p: Vector2, y: float) -> float:
	for off: Vector2 in [Vector2.ZERO, Vector2(0.02, 0.013), Vector2(-0.02, -0.013)]:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x + off.x, y + 2.4, p.y + off.y), Vector3(p.x + off.x, y - 4.0, p.y + off.y), 1))
		if not r.is_empty():
			return (r["position"] as Vector3).y
	return INF


static func _lips(hs: Array, pts: Array) -> Array:
	var out: Array = []
	for i in range(1, hs.size()):
		if (pts[i] as Vector2).distance_to(pts[i - 1]) > STEP_M * 1.5 and hs.size() > 8:
			continue                              # a side track jumps where the line it is laid beside turns
		if is_finite(hs[i]) and is_finite(hs[i - 1]) and absf(float(hs[i]) - float(hs[i - 1])) > LIP_M:
			if out.is_empty() or (out[-1][0] as Vector2).distance_to(pts[i]) > 2.0:
				out.append([pts[i], snappedf(absf(float(hs[i]) - float(hs[i - 1])), 0.01)])
	return out


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": 1})
	for _i in 4:
		await physics_frame
	var ls: ValleyLandscapeBuilder = vw.landscape
	var space := vw.get_world_3d().direct_space_state
	var all: Array = []
	var looked := 0.0
	var bars: Array = []
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.5, 1.1)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	for id: String in ls.road_splines:
		var poly: PackedVector2Array = ls.road_splines[id]
		for t: float in [0.0, 0.7, -0.7]:
			var hs: Array = []
			var at: Array = []
			var y := vw.ground_y_at(poly[0].x, poly[0].y)
			for k in poly.size() - 1:
				var d := poly[k + 1] - poly[k]
				var n := maxi(1, int(round(d.length() / STEP_M)))
				var u := d.normalized()
				for i in n:
					var p := poly[k] + d * (float(i) / float(n)) + Vector2(-u.y, u.x) * t
					# The square is a place to go about in, round its well and stalls; a road's last steps end at what it leads to.
					if maxf(absf(p.x), absf(p.y)) > 250.0 or VoxelTerrainField.square_weight(p.x, p.y) > 0.0 or p.distance_to(poly[poly.size() - 1]) < 5.0:
						hs.append(INF)
						at.append(p)
						continue
					var g := _ground(space, p, y)
					hs.append(g)
					at.append(p)
					if is_finite(g):
						y = g
					looked += STEP_M
					if t == 0.0 and i % 4 == 0 and is_finite(g):
						q.transform = Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x)), Vector3(p.x, g + 0.6 + 0.75, p.y))
						if not space.intersect_shape(q, 1).is_empty():
							if bars.is_empty() or (bars[-1][0] as Vector2).distance_to(p) > 3.0:
								bars.append([p.snappedf(0.1), String((space.intersect_shape(q, 1)[0]["collider"] as Node).get_path()).right(60)])
			for l: Array in _lips(hs, at):
				all.append([id, t, (l[0] as Vector2).snappedf(0.1), l[1]])
	for l: Array in all.slice(0, 24):
		print("     ", l)
	_ok("HR1", all.is_empty() and looked > 1000.0, "%d lips over %.2f m along %.0f m of tracks" % [all.size(), LIP_M, looked])
	_ok("HR2", bars.is_empty(), "a horse's trunk touches nothing along any road's middle (%d places: %s)" % [bars.size(), str(bars.slice(0, 12))])
	_ok("HR3", _lips([1.0, 1.0, 1.5, 1.5], [Vector2.ZERO, Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)]).size() == 1, "planted: a step of half a metre is named")
	print("HOME ROADS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
