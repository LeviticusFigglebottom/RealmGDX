extends SceneTree
## polish-r4 (PC lead, added scope): the valley's grounded props are solid. On the real Living Valley scene, headless:
##   SHAPE  each of the 14 grounded props (the props lane's 8 placed props and its raided cart, and the 5 waystone
##          stones) has exactly ONE collision shape, a box on the world layer, matching its voxel bounds (the merged
##          mesh's box) within one voxel on every face;
##   WALK   the player, walking at a waystone (move_forward held), stops at it and never enters its box; with the
##          box switched off (control), the same walk carries the player into it;
##   REACH  every mechanic still opens from 1.5 m out beyond its use point, and that spot is clear of every prop box
##          by more than the player's capsule radius.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_prop_collision.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const VOX := 1.0 / 16.0

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_prop_collision_" + tag)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _run() -> void:
	print("== polish-r4: grounded props are solid ==")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = _temp_dir("saves")
	sc.prefs_dir = _temp_dir("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(3)
	var gp := ValleyGroundedProps.of(sc)
	var st := ValleyWaystoneStones.find(sc)
	# The raided cart: a wreck left by a plundered caravan (as test_grounded_props does it).
	var econ := ValleyEconomyBinding.of(sc)
	var live := econ.caravans.parties()
	if not live.is_empty():
		econ.caravans.raid(sc.local_slot, int(live[0]["traffic_id"]), {"power": 1.0e6})
		gp.sync_caravans()
	var props: Array = []      # [label, prop model name, rec]
	for k: String in gp.placed:
		props.append([k, k, gp.placed[k]])
	for t: int in gp.wrecks:
		props.append(["raided cart %d" % t, "cart_raided", gp.wrecks[t]])
	if st != null:
		for k2: String in st.placed:
			props.append([k2, k2, st.placed[k2]])
	_gate_shape(props)
	var boxes := _boxes(props)
	await _gate_walk(sc, st)
	await _gate_reach(sc, gp, st, boxes)
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	AiVoxelModels.clear_cache()
	_ok("ORPHANS", "no orphan nodes after the valley is freed",
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ SHAPE

func _gate_shape(props: Array) -> void:
	_ok("SHAPE", "14 grounded props to check (8 placed, the raided cart, 5 waystone stones)", props.size() == 14, "found %d" % props.size())
	for p: Array in props:
		var rec: Dictionary = p[2]
		var body: Variant = rec.get("body", null)
		var shapes := 0
		var box: BoxShape3D = null
		var cs: CollisionShape3D = null
		if body is StaticBody3D:
			for c in (body as StaticBody3D).get_children():
				if c is CollisionShape3D:
					shapes += 1
					cs = c as CollisionShape3D
					box = cs.shape as BoxShape3D
		var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(String(p[1])))
		var want := me.get_aabb() if me != null else AABB()
		var err := INF
		if box != null:
			var got := AABB(cs.position - box.size * 0.5, box.size)
			err = maxf((got.position - want.position).abs()[(got.position - want.position).abs().max_axis_index()],
				(got.end - want.end).abs()[(got.end - want.end).abs().max_axis_index()])
		var layer_ok := body is StaticBody3D and ((body as StaticBody3D).collision_layer & 1) != 0
		var placed_ok := body is StaticBody3D and ((body as StaticBody3D).global_position as Vector3).is_equal_approx(rec["pos"])
		_ok("SHAPE", "%s: one box on the world layer, at the prop, matching its voxel bounds %s" % [String(p[0]), str(want.size)],
			shapes == 1 and box != null and layer_ok and placed_ok and err <= VOX + 0.001,
			"shapes=%d worst face off by %.3f m" % [shapes, err])


func _boxes(props: Array) -> Array:
	var out: Array = []     # [label, Transform3D (box centre frame), half extents]
	for p: Array in props:
		var body: Variant = (p[2] as Dictionary).get("body", null)
		if body is StaticBody3D:
			for c in (body as StaticBody3D).get_children():
				if c is CollisionShape3D:
					out.append([String(p[0]), (c as CollisionShape3D).global_transform, ((c as CollisionShape3D).shape as BoxShape3D).size * 0.5])
	return out


## Distance on the ground plane from `pt` to a box (negative inside), using the box's own frame.
static func _flat_dist(pt: Vector3, xf: Transform3D, half: Vector3) -> float:
	var l := xf.affine_inverse() * pt
	var dx := absf(l.x) - half.x
	var dz := absf(l.z) - half.z
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ------------------------------------------------------------------ WALK

func _walk_at(sc: LivingValley, target: Vector3, start: Vector3) -> Vector3:
	sc.world.teleport_player(sc.player_actor, start)
	sc.player_actor.global_position = start
	await _physics(10)
	var pc := sc.player_ctrl
	var d := target - start
	pc.cam_pitch = -0.09
	pc.cam_yaw = atan2(-d.x, -d.z)      # camera forward = (-sin yaw, 0, -cos yaw)
	pc.update_camera(0.016)
	Input.action_press(&"move_forward")
	await _physics(150)
	Input.action_release(&"move_forward")
	await _physics(4)
	return sc.player_actor.global_position


func _gate_walk(sc: LivingValley, st: ValleyWaystoneStones) -> void:
	if st == null or not st.placed.has("waystone_guild"):
		_ok("WALK", "the guild waystone stands", false)
		return
	var rec: Dictionary = st.placed["waystone_guild"]
	var pos: Vector3 = rec["pos"]
	var use: Vector3 = rec["use"]
	var out := Vector3(use.x - pos.x, 0.0, use.z - pos.z).normalized()
	var start := pos + out * 3.0
	start.y = sc.world.ground_y_at(start.x, start.z) + 0.05
	var cs := (rec["body"] as StaticBody3D).get_child(0) as CollisionShape3D
	var half := (cs.shape as BoxShape3D).size * 0.5
	var end_on := await _walk_at(sc, pos, start)
	var d_on := _flat_dist(end_on, cs.global_transform, half)
	var moved := Vector2(end_on.x - start.x, end_on.z - start.z).length()
	_ok("WALK", "walking at the guild waystone for 2.5 s, the player stops at it (closed in %.2f m, %.2f m from its box)" % [moved, d_on],
		moved > 1.5 and d_on > 0.05, "end=%s" % str(end_on))
	cs.disabled = true
	await _physics(2)
	var end_off := await _walk_at(sc, pos, start)
	var d_off := _flat_dist(end_off, cs.global_transform, half)
	var passed_through := d_off < 0.0 or Vector2(end_off.x - start.x, end_off.z - start.z).length() > Vector2(pos.x - start.x, pos.z - start.z).length() + 0.5
	_ok("WALK", "control: with the box switched off the same walk goes into or through the stone", passed_through,
		"%.2f m from the box, end=%s" % [d_off, str(end_off)])
	cs.disabled = false
	await _physics(2)


# ------------------------------------------------------------------ REACH

func _gate_reach(sc: LivingValley, gp: ValleyGroundedProps, st: ValleyWaystoneStones, boxes: Array) -> void:
	var recs: Array = []
	for k: String in gp.placed:
		recs.append(gp.placed[k])
	if st != null:
		for k2: String in st.placed:
			recs.append(st.placed[k2])
	var econ := ValleyEconomyBinding.of(sc)
	var opened := 0
	for rec: Dictionary in recs:
		var use: Vector3 = rec["use"]
		var fp: Rect2 = rec["footprint"]
		var mid := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		var out := Vector3(use.x - mid.x, 0.0, use.z - mid.z)
		out = out.normalized() if out.length() > 0.05 else Vector3(sin(float(rec["yaw"])), 0.0, cos(float(rec["yaw"])))
		var stand := use + out * 1.5
		stand.y = sc.world.ground_y_at(stand.x, stand.z)
		var clear := INF
		for b: Array in boxes:
			clear = minf(clear, _flat_dist(stand, b[1], b[2]))
		sc.world.teleport_player(sc.player_actor, stand)
		sc.player_actor.global_position = stand
		await _frames(1)
		sc.last_waystone_receipt.clear()
		sc.action_context_interact()
		await _frames(1)
		var mech := String(rec["mech"])
		var is_open := false
		match String(rec["kind"]):
			"station":
				is_open = sc.activity_stations.is_modal_open()
			"site":
				is_open = sc.is_wilderness_site_open()
			"encounter":
				is_open = sc.is_road_encounter_open()
			"waystone":
				is_open = String(sc.last_waystone_receipt.get("waystone_id", "")) == mech
		var rh := econ.nearest_rehost(stand)
		var good := is_open and String(rh.get("id", "")) == mech and clear > RigActor.RADIUS
		if good:
			opened += 1
		_ok("REACH", "%s opens from 1.5 m beyond its use point, a spot %.2f m clear of every prop box" % [mech, clear], good,
			"open=%s nearest=%s" % [str(is_open), String(rh.get("id", ""))])
		sc.action_close_activity_station(false)
		sc.action_close_wilderness_site(false)
		sc.action_close_road_encounter(false)
		sc.pillar_hub.close_card()
		sc.action_close_codex()
		await _frames(1)
	_ok("REACH", "every mechanic on a grounded prop still opens (%d of them)" % recs.size(), opened == recs.size(), "%d/%d" % [opened, recs.size()])
