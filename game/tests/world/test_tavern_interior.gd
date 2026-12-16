extends SceneTree
## Headless check of the walkable Sunken Flagon (VoxelCraft._tavern_hall) on the real collision:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/world/test_tavern_interior.gd
## 1. every inn seat of data/ai/belorgard_places.json is over a bench board (0.35 to 0.65 m above the taproom floor)
##    and every inn anchor has standing room for the hero's capsule (0.28 m by 1.625 m);
## 2. the hero walks in: standing room at the threshold, in the doorway, inside, and along the aisle to the bar;
## 3. the stair: standing room up its ramp, and the loft floor holds a standing hero under the roof;
## 4. the hearth, the bar and the lanterns are lights the hall carries.

const CAP_R := 0.28
const CAP_H := 1.625

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


func _ray_y(vw: ValleyWorld, x: float, z: float, from_y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, from_y - 20.0, z), 1)
	var hit := vw.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -1000.0


func _fits(vw: ValleyWorld, x: float, y: float, z: float) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = CAP_R
	cap.height = CAP_H
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.collision_mask = 1
	sq.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + CAP_H * 0.5 + 0.06, z))
	return vw.get_world_3d().direct_space_state.intersect_shape(sq, 1).is_empty()


func _run() -> void:
	print("TAVERN INTERIOR -- the Sunken Flagon on the real collision")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	var vw := ValleyWorld.new()
	vw.name = "TavernWorld"
	root.add_child(vw)
	vw.build_valley(sess, 0, {build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = true, build_nav = false})
	for _i in 4:
		await physics_frame
	var site: Dictionary = {}
	for st: Dictionary in vw.landscape.site_plan.sites:
		if String(st["id"]) == "tavern":
			site = st
	_ok(String(site.get("type", "")) == "tavern_hall", "the tavern site is the walkable hall (%s)" % String(site.get("type", "none")))
	if site.is_empty():
		_finish(vw)
		return
	var c: Vector2 = site["pos"]
	var floor_y := vw.landscape.voxel_field.height_at(c.x, c.y) + 1.0 / 16.0
	var at := func(lx: float, lz: float) -> Vector2:
		return c + Vector2(lx, lz)
	var probe_floor := _ray_y(vw, c.x - 1.0, c.y + 2.6, floor_y + 2.5)
	_ok(absf(probe_floor - floor_y) < 0.05, "taproom floor at %.2f (expected %.2f)" % [probe_floor, floor_y])
	# 1. seats and anchors
	var places := BelorgardPlaces.new()
	places.setup(vw)
	var n_seats := 0
	for sid: String in places.seats:
		var s: Dictionary = places.seats[sid]
		if not (String(s["zone"]) in ["inn_tables", "inn_bar"]):
			continue
		n_seats += 1
		var sp: Vector2 = s["pos"]
		var top := _ray_y(vw, sp.x, sp.y, floor_y + 1.0)
		var above := top - floor_y
		_ok(above > 0.35 and above < 0.65, "seat %s (%.2f, %.2f) on a bench board %.2f m above the floor" % [sid, sp.x, sp.y, above])
	_ok(n_seats == 12, "12 inn seats (%d)" % n_seats)
	for zk: String in ["inn_tables", "inn_bar"]:
		var anchors: Dictionary = (places.zones[zk] as Dictionary)["anchors"]
		for ak: String in anchors:
			for k in (anchors[ak] as Array).size():
				var ap: Vector2 = anchors[ak][k]
				var gy := _ray_y(vw, ap.x, ap.y, floor_y + 1.8)
				_ok(_fits(vw, ap.x, gy, ap.y), "%s anchor %s[%d] (%.2f, %.2f) has standing room" % [zk, ak, k, ap.x, ap.y])
	# 2. the walk in
	for wp: Vector2 in [Vector2(0.0, 5.6), Vector2(0.0, 4.5), Vector2(0.0, 3.4), Vector2(0.0, 2.6), Vector2(-1.0, 0.2), Vector2(1.9, 0.4), Vector2(2.5, -1.5), Vector2(4.1, -2.6), Vector2(4.15, -0.5)]:
		var p: Vector2 = at.call(wp.x, wp.y)
		var gy2 := _ray_y(vw, p.x, p.y, floor_y + 1.8)
		_ok(_fits(vw, p.x, gy2, p.y), "walk-in point local (%.1f, %.1f): floor %.2f, the hero stands" % [wp.x, wp.y, gy2])
	# 3. the stair and the loft
	for k2 in 6:
		var lz := 3.0 - float(k2) * 1.0
		var sp2: Vector2 = at.call(-5.3, lz)
		var want := ((54.5 - lz * 16.0) * 0.6667) / 16.0
		var gy3 := _ray_y(vw, sp2.x, sp2.y, floor_y + want + 1.0)
		# On the 34 degree ramp the capsule's foot sphere touches it uphill of the centre: stand it 0.15 m higher.
		_ok(absf(gy3 - floor_y - want) < 0.3 and _fits(vw, sp2.x, gy3 + 0.15, sp2.y), "stair at local z %.1f: ramp %.2f m up (expected %.2f), the hero stands" % [lz, gy3 - floor_y, want])
	var loft: Vector2 = at.call(0.0, 1.0)
	var gy4 := _ray_y(vw, loft.x, loft.y, floor_y + 6.5)
	_ok(absf(gy4 - floor_y - 3.69) < 0.1, "loft floor %.2f m over the taproom" % (gy4 - floor_y))
	_ok(_fits(vw, loft.x, gy4, loft.y), "a hero stands in the loft under the roof")
	# 4. lights
	var craft := VoxelCraftT.new()
	var pf: Dictionary = craft.build_prop("tavern_hall", int(site["seed"]))
	_ok((pf["lights"] as Array).size() >= 5, "the hall carries %d lights (hearth, bar, three lanterns, loft)" % (pf["lights"] as Array).size())
	_ok((pf["top"] as Vector3).is_finite(), "its chimney smokes from %s" % str(pf["top"]))
	_finish(vw)


const VoxelCraftT := preload("res://world/grammar/voxel_craft.gd")


func _finish(vw: Node) -> void:
	print("TAVERN_INTERIOR_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	vw.queue_free()
	for _i in 3:
		await process_frame
	quit(0 if _failed == 0 else 1)
