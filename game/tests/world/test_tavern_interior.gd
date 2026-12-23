extends SceneTree
## Headless check of the walkable Sunken Flagon (VoxelCraft._tavern_hall) on the real collision:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/world/test_tavern_interior.gd
## 1. every inn seat of data/ai/belorgard_places.json is over a bench board (0.35 to 0.65 m above the taproom floor)
##    and every inn anchor has standing room for the hero's capsule (0.28 m by 1.625 m);
## 2. the hero walks in: standing room at the threshold, in the doorway, inside, and along the aisle to the bar;
## 2b. the door contract for the interior transition (ValleyLandscapeBuilder.tavern_entry, at_tavern_door,
##    in_tavern): door on the hall's own door hook, stand points outside and inside with room for the hero, a clear
##    straight walk between them, out_dir and yaw_out pointing out of the door;
## 3. the stair: standing room up its ramp, and the loft floor holds a standing hero under the roof;
## 4. the hearth, the bar and the lanterns are lights the hall carries;
## 5. a closed inn: from four places in the taproom and one in the loft no sight line above the level finds the sky.
##    `-- scan` runs the same look over the cottages and the other built kinds and prints what it finds.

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
	# 2b. the door contract WS2 enters the Sunken Flagon by (ValleyLandscapeBuilder.tavern_entry)
	var te: Dictionary = vw.landscape.tavern_entry
	_ok(not te.is_empty() and String(te.get("interior", "")) == "sunken_flagon" and String(te.get("site_id", "")) == "tavern",
		"tavern_entry names the interior (%s) and the site (%s)" % [String(te.get("interior", "")), String(te.get("site_id", ""))])
	if not te.is_empty():
		var door: Vector3 = te["door"]
		var out_p: Vector3 = te["outside"]
		var in_p: Vector3 = te["inside"]
		var od: Vector3 = te["out_dir"]
		_ok(absf(float(te["floor_y"]) - floor_y) < 0.01 and absf(door.y - floor_y) < 0.01, "door and floor at the taproom floor (%.3f)" % float(te["floor_y"]))
		var hook_door := Vector2.INF
		for hk: Dictionary in (_hall(int(site["seed"]))["hooks"] as Array):
			if String(hk.get("kind", "")) == "tavern_door":
				var hp: Vector3 = hk["pos"]
				hook_door = c + Vector2(hp.x, hp.z)
		_ok(Vector2(door.x, door.z).distance_to(hook_door) < 0.3, "door %s matches the hall's own door hook %s" % [str(door), str(hook_door)])
		var rec_door := Vector3.INF
		for d: Dictionary in vw.landscape.doors:
			if String(d["name"]) == String(te["name"]):
				rec_door = d["pos"]
		_ok(Vector2(rec_door.x, rec_door.z).distance_to(Vector2(door.x, door.z)) < 0.5, "the doors list's %s is the same doorway" % String(te["name"]))
		_ok(od.is_normalized() and absf(od.y) < 1e-6 and Vector2(out_p.x - door.x, out_p.z - door.z).dot(Vector2(od.x, od.z)) > 1.0,
			"out_dir %s points out to the forecourt" % str(od))
		var fwd := Basis(Vector3.UP, float(te["yaw_out"])) * Vector3.FORWARD
		_ok(fwd.distance_to(od) < 1e-4, "yaw_out turns a node's forward out of the door")
		var gy_out := _ray_y(vw, out_p.x, out_p.z, out_p.y + 1.5)
		_ok(absf(gy_out - out_p.y) < 0.2 and _fits(vw, out_p.x, gy_out, out_p.z), "outside point on the forecourt (%.2f, ground %.2f), the hero stands" % [out_p.y, gy_out])
		_ok(_fits(vw, in_p.x, in_p.y, in_p.z), "inside point on the taproom floor, the hero stands")
		# The straight line from outside to inside is open all the way (the doorway is not blocked by its leaf).
		var clear_line := true
		for k4 in 9:
			var q := out_p.lerp(in_p, float(k4) / 8.0)
			var gq := _ray_y(vw, q.x, q.z, maxf(out_p.y, in_p.y) + 1.5)
			if not _fits(vw, q.x, gq, q.z):
				clear_line = false
		_ok(clear_line, "a hero walks straight from outside to inside through the doorway")
		_ok(vw.landscape.at_tavern_door(door) and vw.landscape.at_tavern_door(in_p) and vw.landscape.at_tavern_door(out_p),
			"at_tavern_door: true on the threshold and both stand points")
		_ok(not vw.landscape.at_tavern_door(out_p + od * 2.5) and not vw.landscape.at_tavern_door(door + Vector3(od.z, 0.0, -od.x) * 2.0),
			"at_tavern_door: false 2.5 m out on the forecourt and 2 m along the wall")
		_ok(vw.landscape.in_tavern(in_p) and vw.landscape.in_tavern(Vector3(c.x, floor_y, c.y)) and not vw.landscape.in_tavern(out_p),
			"in_tavern: the taproom is in, the forecourt is out")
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
	var pf: Dictionary = _hall(int(site["seed"]))
	_ok((pf["lights"] as Array).size() >= 5, "the hall carries %d lights (hearth, bar, three lanterns, loft)" % (pf["lights"] as Array).size())
	# 5. no sky from within (a strip of it stood over the stair, between the wall and the floor above)
	var vol: VoxelVolume = pf["vol"]
	var hgy := int(pf["gy"])
	var out_at := 0
	for eye: Vector3 in [Vector3(0.0, 1.6, 0.5), Vector3(-3.0, 1.6, -2.0), Vector3(-4.0, 1.6, 3.5), Vector3(2.0, 1.6, 2.5), Vector3(1.0, 5.4, 0.0)]:
		var where: Array[Vector2i] = []
		out_at += sky_lines(vol, hgy, eye, AABB(Vector3(-0.8, 0.0, 4.1), Vector3(1.6, 2.6, 0.9)), where)
		if not where.is_empty():
			print("  out from %s at [degrees round, up] %s" % [eye, where.slice(0, 40)])
	_ok(out_at == 0, "no sky is seen from inside the closed hall (%d sight lines out)" % out_at)
	if OS.get_cmdline_user_args().has("scan"):
		_scan()
	_ok((pf["top"] as Vector3).is_finite(), "its chimney smokes from %s" % str(pf["top"]))
	_finish(vw)


const VoxelCraftT := preload("res://world/grammar/voxel_craft.gd")
var _hall_pf: Dictionary = {}


func _hall(sd: int) -> Dictionary:
	if _hall_pf.is_empty():
		_hall_pf = VoxelCraftT.new().build_prop("tavern_hall", sd)
	return _hall_pf


## Sight lines from `eye` (metres from the site's centre, above its floor), 3 to 60 degrees up, that leave the volume and meet nothing.
## `door`: the doorway (metres from the site's centre), shut for this. `where` gathers [degrees round, degrees up] of each.
static func sky_lines(vol: VoxelVolume, gy: int, eye: Vector3, door := AABB(), where: Array[Vector2i] = []) -> int:
	var sz := vol.get_size()
	var shut := AABB(door.position * 16.0 + Vector3(float(sz.x / 2), float(gy), float(sz.z / 2)), door.size * 16.0)
	var from := Vector3(float(sz.x / 2) + eye.x * 16.0, float(gy) + eye.y * 16.0, float(sz.z / 2) + eye.z * 16.0)
	var n := 0
	for a in 240:
		for e in range(3, 61, 2):
			var up := deg_to_rad(float(e))
			var yaw := TAU * float(a) / 240.0
			var d := Vector3(cos(yaw) * cos(up), sin(up), sin(yaw) * cos(up)) * 0.5
			var p := from
			while true:
				p += d
				var c := Vector3i(p.floor())
				if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
					n += 1
					where.append(Vector2i(a * 3 / 2, e))
					break
				if shut.has_point(p):
					break
				if vol.get_voxel(c.x, c.y, c.z) != 0:
					break
	return n


func _scan() -> void:
	var craft := VoxelCraftT.new()
	var kinds: Array[StringName] = [&"cottage", &"cottage", &"cottage", &"cottage", &"cottage", &"cottage"]
	kinds.append_array(M4StructureBuilder.ALL_TYPES)
	kinds.append_array(M5StructureBuilder.ALL_TYPES)
	for i in kinds.size():
		var sd := 21 + i if i < 6 else 7
		var g := craft.grow_structure(String(kinds[i]), sd)
		var gv: VoxelVolume = g.get("vol")
		if gv == null:
			print("SCAN %s %d: no volume" % [kinds[i], sd])
			continue
		var meta: Dictionary = g["meta"]
		var at: Array[Vector2i] = []
		var n := sky_lines(gv, int(meta.get("gy", 0)), Vector3(0.0, 1.6, 0.0), AABB(), at)
		print("SCAN %s %d: %d lines out %s %s" % [kinds[i], sd, n, at.slice(0, 400) if i < 6 else [], meta.keys()])


func _finish(vw: Node) -> void:
	print("TAVERN_INTERIOR_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	vw.queue_free()
	for _i in 3:
		await process_frame
	quit(0 if _failed == 0 else 1)
