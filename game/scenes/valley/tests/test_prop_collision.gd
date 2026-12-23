extends SceneTree
## polish-r4 (PC lead, added scope): the valley's grounded props are solid. On the real Living Valley scene, headless:
##   SHAPE  each of the 16 grounded props (the props lane's 8 placed props + cloud W craft's kitchen and bench and its raided cart, and the 5 waystone
##          stones) is solid on the world layer. A solid prop has exactly ONE box matching its voxel bounds (the merged
##          mesh's box) within one voxel on every face. A prop with an open interior (ValleyGroundedProps.COMPOUND_PROPS:
##          the drill ring, the road watch's checkpoint) has one box per post or rail segment: every box inside its voxel
##          bounds, every standing voxel (above its one-voxel ground layer) inside a box, and the ring's middle clear;
##   WALK   the player, walking at a waystone (move_forward held), stops at it and never enters its box; with the
##          box switched off (control), the same walk carries the player into it. RING: the player walks through the
##          drill ring's opening into its middle, and walking on at a post of the ring is stopped by it (control: with
##          the ring's boxes off, the same walk leaves the ring);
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
	_check_cells()
	_gate_shape(props)
	var boxes := _boxes(props)
	await _gate_walk(sc, st)
	await _gate_ring(sc, gp)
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
	_ok("SHAPE", "16 grounded props to check (10 placed, the raided cart, 5 waystone stones)", props.size() == 16, "found %d" % props.size())
	for p: Array in props:
		var rec: Dictionary = p[2]
		var model := String(p[1])
		var body: Variant = rec.get("body", null)
		var shapes: Array[CollisionShape3D] = []
		if body is StaticBody3D:
			for c in (body as StaticBody3D).get_children():
				if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
					shapes.append(c as CollisionShape3D)
		var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(model))
		var want := me.get_aabb() if me != null else AABB()
		var layer_ok := body is StaticBody3D and ((body as StaticBody3D).collision_layer & 1) != 0
		var placed_ok := body is StaticBody3D and ((body as StaticBody3D).global_position as Vector3).is_equal_approx(rec["pos"])
		if not (model in ValleyGroundedProps.COMPOUND_PROPS):
			var err := INF
			if shapes.size() == 1:
				var box := shapes[0].shape as BoxShape3D
				var got := AABB(shapes[0].position - box.size * 0.5, box.size)
				err = maxf(_max_abs(got.position - want.position), _max_abs(got.end - want.end))
			_ok("SHAPE", "%s: one box on the world layer, at the prop, matching its voxel bounds %s" % [String(p[0]), str(want.size)],
				shapes.size() == 1 and layer_ok and placed_ok and err <= VOX + 0.001,
				"shapes=%d worst face off by %.3f m" % [shapes.size(), err])
			continue
		# Compound: one box per post or rail segment.
		var inside := true
		var local_boxes: Array[AABB] = []
		for cs: CollisionShape3D in shapes:
			var bx := cs.shape as BoxShape3D
			var a := AABB(cs.position - bx.size * 0.5, bx.size)
			local_boxes.append(a)
			if not want.grow(VOX + 0.001).encloses(a):
				inside = false
		var standing := 0
		var uncovered := 0
		for part: Dictionary in ValleyGroundedProps.parts_of(model):
			var m := AiVoxelModels.model(String(part["model"]))
			var o: Array = m.get("origin", [0, 0, 0])
			var pxf: Transform3D = part["xf"]
			for v_v: Variant in AiVoxelModels.cells_of(String(part["model"])):
				var v: Array = v_v
				var c := pxf * (Vector3(float(v[0]) - float(o[0]) + 0.5, float(v[1]) - float(o[1]) + 0.5, float(v[2]) - float(o[2]) + 0.5) * VOX)
				if c.y < VOX:
					continue
				standing += 1
				var hit := false
				for a2: AABB in local_boxes:
					if a2.grow(0.001).has_point(c):
						hit = true
						break
				if not hit:
					uncovered += 1
		var middle_clear := true
		if model == "sparring_ring":
			for a3: AABB in local_boxes:
				if a3.grow(0.3).has_point(Vector3(0.0, 0.5, 0.0)):
					middle_clear = false
		_ok("SHAPE", "%s: %d boxes (one per post or rail segment) on the world layer, inside its voxel bounds, covering all %d standing voxels%s" % [
			String(p[0]), shapes.size(), standing, ", its middle clear" if model == "sparring_ring" else ""],
			shapes.size() > 1 and layer_ok and placed_ok and inside and uncovered == 0 and middle_clear,
			"inside=%s uncovered=%d middle_clear=%s" % [str(inside), uncovered, str(middle_clear)])


## Every model has cells for whoever builds collision from them, however it ships ("voxels" or "runs").
func _check_cells() -> void:
	var none: Array = []
	var big := 0
	for m: String in (AiVoxelModels.doc()["models"] as Dictionary):
		if AiVoxelModels.model(m).has("runs"):
			big += 1
		if AiVoxelModels.cells_of(m).is_empty():
			none.append(m)
	_ok("CELLS", "every voxel model gives its cells, the %d that ship as runs too" % big, none.is_empty(), str(none))
	_ok("CELLS", "the stable has its collision boxes", ValleyMounts.stable_boxes().size() > 20, "%d boxes" % ValleyMounts.stable_boxes().size())


static func _max_abs(v: Vector3) -> float:
	return maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))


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


func _gate_ring(sc: LivingValley, gp: ValleyGroundedProps) -> void:
	var rec: Dictionary = gp.placed.get("sparring_ring", {})
	if rec.is_empty():
		_ok("RING", "the drill ring stands", false)
		return
	var body := rec["body"] as StaticBody3D
	var bxf := body.global_transform
	var centre := Vector3(rec["pos"])
	var front := (bxf.basis * Vector3(0, 0, 1)).normalized()      # the opening faces the ring's own +z
	var start := centre + front * 3.2
	start.y = sc.world.ground_y_at(start.x, start.z) + 0.05
	sc.world.teleport_player(sc.player_actor, start)
	sc.player_actor.global_position = start
	await _physics(10)
	# Walk in through the opening until the middle is reached (or 4 s pass).
	var pc := sc.player_ctrl
	var d := centre - start
	pc.cam_pitch = -0.09
	pc.cam_yaw = atan2(-d.x, -d.z)
	pc.update_camera(0.016)
	Input.action_press(&"move_forward")
	var best := INF
	for _f in 240:
		await physics_frame
		var here := sc.player_actor.global_position
		best = minf(best, Vector2(here.x - centre.x, here.z - centre.z).length())
		if best < 0.3:
			break
	Input.action_release(&"move_forward")
	await _physics(4)
	_ok("RING", "the player walks in through the ring's opening to its middle (closest %.2f m)" % best, best < 0.45)
	# From the middle, walk at the post nearest the ring's left (-x): it stops the player.
	var post: CollisionShape3D = null
	var best_dot := -INF
	var left := (bxf.basis * Vector3(-1, 0, 0)).normalized()
	for c in body.get_children():
		var cs := c as CollisionShape3D
		var off := cs.global_position - centre
		off.y = 0.0
		if off.length() < 1.4:
			continue
		var dd := off.normalized().dot(left)
		if dd > best_dot:
			best_dot = dd
			post = cs
	if post == null:
		_ok("RING", "the ring has posts", false)
		return
	var mid := centre
	mid.y = sc.world.ground_y_at(mid.x, mid.z) + 0.05
	var target := post.global_position
	var half := (post.shape as BoxShape3D).size * 0.5
	var end_on := await _walk_at(sc, target, mid)
	var d_on := _flat_dist(end_on, post.global_transform, half)
	var r_on := Vector2(end_on.x - centre.x, end_on.z - centre.z).length()
	_ok("RING", "walking from the middle at a post of the ring, the player is stopped by it (%.2f m from its box, %.2f m from the middle)" % [d_on, r_on],
		d_on > -0.01 and d_on < 0.6 and r_on < 2.1)
	# Control: with the ring's boxes off (the post's neighbours, the rope runs either side of it, would stop the
	# player too), the same walk leaves the ring.
	for c2 in body.get_children():
		(c2 as CollisionShape3D).disabled = true
	await _physics(2)
	var end_off := await _walk_at(sc, target, mid)
	var r_off := Vector2(end_off.x - centre.x, end_off.z - centre.z).length()
	_ok("RING", "control: with the ring's boxes off, the same walk leaves the ring (%.2f m from the middle)" % r_off, r_off > 2.2)
	for c3 in body.get_children():
		(c3 as CollisionShape3D).disabled = false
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
		sc.player_actor.face_yaw = atan2(-out.x, -out.z)    # looking at it: the interact key uses what the player looks at (InteractPick)
		sc.player_actor.rotation.y = sc.player_actor.face_yaw
		sc.player_ctrl.cam_yaw = sc.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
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
			"craft":   # cloud W craft: the crafting card
				is_open = ValleyCraftStations.of(sc).open_station == mech and ValleyCraftStations.of(sc).is_open()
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
		ValleyCraftStations.of(sc).close()
		await _frames(1)
	_ok("REACH", "every mechanic on a grounded prop still opens (%d of them)" % recs.size(), opened == recs.size(), "%d/%d" % [opened, recs.size()])
