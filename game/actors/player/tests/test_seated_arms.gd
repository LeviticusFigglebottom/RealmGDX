extends "res://actors/player/tests/test_take_seat.gd"
## The hands of somebody who sits (SeatedArms). The pose "sit" held both arms out in the air past the knees, like a sleepwalker's.
##   SA1  before a table: both hands lie on its edge, within 1.2 cm to 7 cm over the board, neither hand nor forearm goes through it, and they lie
##        beside the dish and before the mug that TableSets puts there
##   SA2  without one: both hands lie on the thighs, not in them, with a sword at the hip and without
##   SA3  on the way down and up no hand goes faster than a man's hand does (4 m/s) or through the board
##   SA4  the people's other hand too as they drink and talk (ResidentPoses)
##   SA6  a hand on the table is a hand laid down: palm and finger pads on the wood (4 mm in it to 9 mm over it), the fingers level and
##        ahead, the wrist bent no more than WRIST degrees                                 (planted: the half closed hand it was)
##   SA7  a bench is 22 to 25 cm from its board (InnRoom): at NEAR, in tunic and in a long skirt, his hands lie on the board as in SA1 and
##        SA6, and nothing that is drawn of trunk, legs and clothes is in the board, sitting or on the way down and up      (planted: 4 cm)
##   SA5  planted: the arms as they were, and SA1 and SA2 are red
##   godot --headless --path game --script res://actors/player/tests/test_seated_arms.gd

const V := 1.0 / 16.0
const TOP_Y := 0.875
const EDGE_Z := 0.406
const WRIST := 40.0
const NEAR := [0.22, 0.235, 0.25]
const BOARD := 0.08                        # m thick

var _edge_z := EDGE_Z


func _seat_room(table: bool) -> Vector3:
	_at += 20.0
	_box(Vector3(_at - 6, -1, -6), Vector3(_at + 6, 0, 6))
	_box(Vector3(_at - 1.2, 0, -0.156), Vector3(_at + 1.2, 0.5, 0.156))
	if table:
		_box(Vector3(_at - 1.2, 0, _edge_z), Vector3(_at + 1.2, TOP_Y, 1.2))
	return Vector3(_at, 0.0625, 0)


func _sit(table: bool, sword := true, gown := false) -> RigActor:
	var at := _seat_room(table)
	var a := _man(at + Vector3(0, -0.04, -0.75)) if not gown else _gowned(at + Vector3(0, -0.04, -0.75))
	if not sword:
		a.rig.hold(&"weapon_r", null)
		a.weapon = null
	await _wait(a, 0.2)
	a.take_seat(at, 0.0, 0.0)
	await _wait(a, 4.6)
	var cam := Camera3D.new()              # somebody looks at him, or his rig lets the near body go again
	a.add_child(cam)
	cam.position = Vector3(0.0, 1.4, 2.0)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:          # (his near body, made in the background)
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	await _wait(a, 0.2)
	return a


## [the fist's middle, the knuckles' line, the elbow] of a side.
func _hand(rig: VoxelRig, s: String) -> Array[Vector3]:
	var h := rig.bones[StringName("hand_" + s)] as Node3D
	var down := -h.global_basis.orthonormalized().y
	return [h.global_position + down * 1.5 * V, h.global_position + down * 2.4 * V, h.global_position, (rig.bones[StringName("lower_arm_" + s)] as Node3D).global_position]


func _by_table(a: RigActor, at: Vector3) -> PackedStringArray:
	var bad := PackedStringArray()
	for s: String in ["r", "l"]:
		var h := _hand(a.rig, s)
		var over := h[0].y - TOP_Y
		if h[0].z - at.z < _edge_z or over < 0.012 or over > 0.07:
			bad.append("%s: %.3f m past the edge, %.3f over the board" % [s, h[0].z - at.z - _edge_z, over])
		var arm := _drawn(a.rig, s)
		var deep := 0.0
		for p in arm:
			if p.z > at.z + _edge_z:
				deep = maxf(deep, minf(TOP_Y - p.y, p.z - at.z - _edge_z))
		if arm.size() < 50 or deep > 0.004:
			bad.append("%s: the forearm or the hand %.4f m in the board (%d drawn corners)" % [s, deep, arm.size()])
	return bad


func _gowned(at: Vector3) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	for n in 60:
		var desc := NpcAssembler.build_rig_desc({"role": ["priest", "healer", "merchant", "scholar"][n % 4], "sex": "mf"[n / 4 % 2], "person_seed": n, "lineage_seed": 5})
		if String(FigureSpec.from_desc(desc, FigureOps.new()).get("garb", "")) in ["dress", "robe"]:
			var a := RigWorld.spawn_actor(_root3, at, 0.0, mat, mat, desc, &"blade", _ids)
			a.standalone = false
			a.slot = _ids - 7400
			return a
	return null


## How deep trunk, legs and clothes, as they are drawn, are in the board (m), and where from his place.
func _belly(a: RigActor, at: Vector3) -> Array:
	var arms := {}
	for b: StringName in [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l", &"hand_r", &"hand_l", &"head"]:
		arms[FigureOps.bone_index(b)] = true
		var shown: StringName = a.rig._shown.get(b, b)
		if FigureOps.bone_index(shown) != 1:             # (a name nobody knows is the trunk's)
			arms[FigureOps.bone_index(shown)] = true
	a.rig.sync_skin(DT)
	var put := {}
	var deep := 0.0
	var where := Vector3.ZERO
	for sk in a.rig.skins:
		var arr := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var wt: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := on.size() / maxi(v.size(), 1)
		for i in v.size():
			if arms.has(on[i * per]):
				continue
			var p := Vector3.ZERO
			for q in per:
				if wt[i * per + q] > 0.0:
					var c := on[i * per + q]
					if not put.has(c):
						put[c] = a.rig.global_transform * _bone(a.rig, c)
					p += (put[c] as Transform3D) * v[i] * wt[i * per + q]
			var d := minf(p.z - at.z - _edge_z, minf(TOP_Y - p.y, p.y - (TOP_Y - BOARD)))
			if d > deep:
				deep = d
				where = p - at
	return [deep, where.snappedf(0.001)]


## [as he sits, at the worst on the way down and up] of _belly(), for a board so near, and what is wrong with his hands there.
func _near_board(near: float, gown: bool) -> Array:
	_edge_z = near
	var a := await _sit(true, true, gown)
	var at := a.bench.at
	var hands := _by_table(a, at)
	hands.append_array(_lies(a.rig))
	var sits := _belly(a, at)
	var worst := [0.0, Vector3.ZERO]
	a.leave_seat()
	for i in 90:
		a.tick(DT)
		if i % 6 == 0 and a.bench != null and a.bench.k > 0.02:
			var b := _belly(a, at)
			worst = b if b[0] > worst[0] else worst
		await physics_frame
	a.take_seat(at, 0.0, 0.0)
	for i in 280:
		a.tick(DT)
		if i % 6 == 0 and a.bench != null and a.bench.k > 0.02 and a.bench.k < 1.0:
			var b := _belly(a, at)
			worst = b if b[0] > worst[0] else worst
		await physics_frame
	_edge_z = EDGE_Z
	a.queue_free()
	return [sits, worst, hands]


## Where a bone of his skin is, in the rig's space. (Nobody draws him here: without VoxelRig.by_hand and a sync every bone lies at
## his feet, and what is measured by them is in no board, whatever he does.) A skirt hangs on its panels.
func _bone(rig: VoxelRig, c: int) -> Transform3D:
	var first := FigureOps.bone_index(&"panel_0a")
	if rig._cloth != null and c >= first and c < first + 16:
		return rig.drawn_bone(0) * (rig._cloth.call(&"panels")[c - first] as Transform3D)
	return rig._put.get(c, rig.drawn_bone(c))


## The corners of his forearm, sleeve and all, and of the hand he shows, as they are drawn (world).
func _drawn(rig: VoxelRig, s: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	rig.sync_skin()
	var ours := [FigureOps.bone_index(StringName("lower_arm_" + s)), FigureOps.bone_index(rig._shown.get(StringName("hand_" + s), &""))]
	for sk in rig.skins:
		var arr := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var per := on.size() / maxi(v.size(), 1)
		for i in v.size():
			if ours.has(on[i * per]):
				out.append(rig.global_transform * _bone(rig, on[i * per]) * v[i])
	return out


## A hand's middle or its knuckles within the board (0.875 m, 8 cm thick), or within 2 cm of it from beneath.
## Only while the seat has him: before and after it he puts his sword away and takes it out, as he does beside any table.
func _in_board(a: RigActor, at: Vector3) -> int:
	if a.bench == null or a.bench.k <= 0.02:
		return 0
	for s: String in ["r", "l"]:
		for p: Vector3 in _hand(a.rig, s).slice(0, 3):
			if p.z - at.z > _edge_z and p.y < TOP_Y and p.y > TOP_Y - 0.10:
				print("    %s in the board at %s, k %.2f, phase %d" % [s, (p - at).snappedf(0.001), a.bench.k, a.bench.phase])
				return 1
	return 0


## [the lowest of the hand as drawn over the board, the lowest of its last finger joints, m; how far its fingers rise, the wrist's bend, degrees]
func _laid(rig: VoxelRig, s: String, shape := &"flat") -> Array[float]:
	var h := rig.bones[StringName("hand_" + s)] as Node3D
	var mesh := HandMesh.build(shape, s == "r", 1.0, &"skin")
	var low := INF
	var tips := INF
	for v in mesh.verts:
		if v.y < -0.03:                                              # (the wrist's stub is in the sleeve, before the edge)
			var y := (h.global_transform * v).y - TOP_Y
			low = minf(low, y)
			if v.y < -0.15:
				tips = minf(tips, y)
	var on := -h.global_basis.orthonormalized().y
	var fore := -(rig.bones[StringName("lower_arm_" + s)] as Node3D).global_basis.orthonormalized().y
	return [low, tips, rad_to_deg(asin(on.y)), rad_to_deg(on.angle_to(fore))]


func _lies(rig: VoxelRig, shape := &"flat") -> PackedStringArray:
	var bad := PackedStringArray()
	for s: String in ["r", "l"]:
		var q := _laid(rig, s, shape)
		print("    %s: lowest %.1f mm over the board, the finger tips %.1f; the fingers rise %.0f degrees, the wrist bends %.0f" % [s, q[0] * 1e3, q[1] * 1e3, q[2], q[3]])
		if q[0] < -0.004 or q[1] > 0.009 or absf(q[2]) > 8.0 or q[3] > WRIST:
			bad.append("%s: %.1f mm over the board, the finger tips %.1f, they rise %.0f degrees, the wrist bends %.0f" % [s, q[0] * 1e3, q[1] * 1e3, q[2], q[3]])
	return bad


func _on_thighs(rig: VoxelRig) -> PackedStringArray:
	var bad := PackedStringArray()
	for s: String in ["r", "l"]:
		var h := _hand(rig, s)
		var hip := (rig.bones[StringName("upper_leg_" + s)] as Node3D).global_position
		var knee := (rig.bones[StringName("lower_leg_" + s)] as Node3D).global_position
		var on := Geometry3D.get_closest_point_to_segment(h[0], hip, knee)
		var off := h[0] - on
		if off.length() < 1.7 * V or off.length() > 3.0 * V or off.y < 1.3 * V:
			bad.append("%s: %.2f voxels from the thigh's middle, %.2f over it" % [s, off.length() / V, off.y / V])
	return bad


func _run() -> void:
	print("test_seated_arms")
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	_root3 = Node3D.new()
	root.add_child(_root3)
	var a := await _sit(true)
	var at := a.bench.at
	var bad := _by_table(a, at)
	_ok("SA1", bad.is_empty() and a.on_seat(), "hands on the table's edge: %s" % [bad])
	var laid := _lies(a.rig)
	_ok("SA6", laid.is_empty() and a.rig._shown.get(&"hand_r") == &"hand_r_flat" and a.rig._shown.get(&"hand_l") == &"hand_l_flat", "both hands lie flat on it %s, drawn as %s, %s" % [laid, a.rig._shown.get(&"hand_r"), a.rig._shown.get(&"hand_l")])
	_ok("SA6", _lies(a.rig, &"bow").size() == 2, "planted, the half closed hand")
	var flat := func(p: Vector2) -> float: return TOP_Y if p.y >= _edge_z else 0.0
	var plan := TableSets.plan([{"key": "x", "pos": Vector3.ZERO, "yaw": 0.0}], flat, 12.5, "hearthfolk", 2, 4)
	var hit := PackedStringArray()
	for t: Dictionary in plan:
		if t["key"] == "x":
			for s: String in ["r", "l"]:
				for p: Vector3 in _hand(a.rig, s).slice(0, 2):
					var off := Vector2(p.x - at.x - t["pos"].x, p.z - at.z - t["pos"].z).length() - TableSets.half_of(t["model"])
					if off < 0.03:
						hit.append("%s %s %.3f" % [s, t["model"], off])
	_ok("SA1", hit.is_empty() and plan.size() >= 2, "beside what stands there (%s): %s" % [plan.map(func(t: Dictionary) -> String: return t["model"]), hit])
	# SA3
	var most := 0.0
	var through := 0
	a.leave_seat()
	for i in 90:
		var was := [_hand(a.rig, "r")[0], _hand(a.rig, "l")[0]]
		a.tick(DT)
		through += _in_board(a, at)
		most = maxf(most, maxf(was[0].distance_to(_hand(a.rig, "r")[0]), was[1].distance_to(_hand(a.rig, "l")[0])))
		await physics_frame
	var b := _man(_seat_room(true) + Vector3(0, -0.04, -0.75))
	await _wait(b, 0.2)
	b.take_seat(Vector3(_at, 0.0625, 0), 0.0, 0.0)
	var down := 0.0
	for i in 280:
		var was := [_hand(b.rig, "r")[0], _hand(b.rig, "l")[0]]
		b.tick(DT)
		through += _in_board(b, Vector3(_at, 0.0625, 0))
		if b.bench != null and b.bench.k > 0.02:       # (before it he puts his sword away, as anywhere)
			down = maxf(down, maxf(was[0].distance_to(_hand(b.rig, "r")[0]), was[1].distance_to(_hand(b.rig, "l")[0])))
		await physics_frame
	_ok("SA3", most * 60.0 < 4.0 and down * 60.0 < 4.0 and through == 0, "a hand goes %.1f m/s at most as he sits down, %.1f as he gets up; %d ticks with a hand in the board" % [down * 60.0, most * 60.0, through])
	for sword: bool in [true, false]:
		var c := await _sit(false, sword)
		var off := _on_thighs(c.rig)
		_ok("SA2", off.is_empty(), "hands on the thighs, %s: %s" % ["a sword at his hip" if sword else "nothing at his hip", off])
		if not sword:
			var plain := RigAnimator.new(c.anim.style)
			plain.sit = &"sit"
			for i in 90:
				plain.evaluate(DT)
			c.rig.set_pose(plain.evaluate(DT))
			var both := _on_thighs(c.rig)
			_ok("SA4", both.is_empty(), "who only sits has both hands on the thighs: %s" % [both])
			for kind: StringName in [&"sit_drink", &"sit_talk"]:
				c.rig.set_pose(ResidentPoses.apply(c.anim.evaluate(0.0).duplicate(), kind, 3.5))
				var left := _on_thighs(c.rig)
				_ok("SA4", not Array(left).any(func(x: String) -> bool: return x.begins_with("l")), "%s: the left hand on the thigh: %s" % [kind, left])
	for near: float in NEAR:
		for gown: bool in [false, true]:
			var n := await _near_board(near, gown)
			_ok("SA7", n[0][0] <= 0.004 and n[1][0] <= 0.004 and (n[2] as PackedStringArray).is_empty(), "%.1f cm from the board, %s: in it by %.1f mm sitting %s, %.1f on the way down and up %s; hands %s" % [near * 100.0, "in a long skirt" if gown else "in a tunic", n[0][0] * 1e3, n[0][1], n[1][0] * 1e3, n[1][1], n[2]])
	var lap := await _near_board(0.04, false)
	_ok("SA7", lap[0][0] > 0.004, "planted, 4 cm: in it by %.1f mm %s" % [lap[0][0] * 1e3, lap[0][1]])
	SeatedArms.planted = true
	var d := await _sit(true)
	var e := await _sit(false)
	_ok("SA5", not _by_table(d, d.bench.at).is_empty() and not _on_thighs(e.rig).is_empty(), "planted: %s; %s" % [_by_table(d, d.bench.at), _on_thighs(e.rig)])
	SeatedArms.planted = false
	print("SEATED ARMS: %d checks, %d failed" % [_n, _fails])
	quit(int(_fails > 0))
