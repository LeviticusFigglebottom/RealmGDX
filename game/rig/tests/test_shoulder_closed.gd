extends SceneTree
## No air between an arm and the trunk it grows from, on the DRAWN skin (the owner, 23 December: "gaps in the arm > torso").
## test_shoulder_attach and test_arm_clear measure joints and were green on that very picture. Here the skin's triangles are put
## where the renderer puts them, and looked at from eight sides and from above and below: from the chest beside the shoulder to a
## hand's breadth down the arm, along its middle and along both its flanks, every look must meet the figure.
## Every way of holding things, in the stance, the walk, the guard, each part of each blow, the draw and the cast, aimed up,
## level and down; in cloth, mail and plate, slight and stout, both sexes, the hero, his followers and his foes.
## The other joints as well, from the elbow to the ankle: from the one limb into the next there is no air either, and no limb's end
## stands out past its joint like a pipe (plate had such elbows).
## And the strap a slung shield hangs by lies on what he wears, all the way round (it stood off the shoulder with one edge).
##   godot --headless --path game --script res://rig/tests/test_shoulder_closed.gd [-- all=1 who=shirt,plate kit=recurve_bow plant=1 verbose=1]
## Everybody comes up with four ways of holding things and every one of these with two people or more; `all=1`: everybody with all.
## `plant=1`: the arm as it was, one stiff piece hung on its own bone, and the strap a finger's length off. Must fail.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const KITS := ["arming_sword+heater_shield", "arming_sword", "rondel_dagger", "flanged_mace", "battle_axe", "bastard_longsword", "great_dane_axe", "ash_spear", "halberd", "recurve_bow", "crossbow", "spell_staff", "", "+kite_shield"]
const WHO := ["shirt", "traveller", "woman", "heavy", "small", "plate", "mage", "gown", "guard", "bandit", "owner"]
const OTHERS := {"guard": {role = "guard", look = {}}, "bandit": {role = "bandit", look = {"sex": "m", "gear_kit": "bandit"}}}
const STRAP_OFF := 0.02           # m the strap may bridge a hollow of him; at its edges on the shoulder it has none to bridge
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]
const LOOKS := 8
const RINGS: Array[float] = [0.05, 0.08, 0.11, 0.14]      # m down the arm: so far it must be joined on without a hole
const FLANK := 0.6                # of the arm's half width at rest, to both sides of its middle: it may not be wrung thin either
const AIR := 0.012                # m of nothing in a row that no eye makes out (a pixel at three metres is 3 mm)

var _n := 0
var _bad := 0
var _plant := false
var _loud := false
var _parts := {}                  # who and kit -> what of the skin is near the shoulders
var _worst := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ",".join(WHO)
	var kits := PackedStringArray(KITS)
	var all := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("who="):
			only = arg.trim_prefix("who=")
		elif arg.begins_with("kit="):
			kits = arg.trim_prefix("kit=").split(",")
			all = true
		all = all or arg == "all=1"
		_plant = _plant or arg == "plant=1"
		_loud = _loud or arg == "verbose=1"
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	VoxelRig.use_bones = false
	var people := only.split(",")
	for w in people.size():
		for k in kits.size():
			if all or posmod(k - w * 3, 4) == 0:
				await _one(people[w], kits[k])
		await _any_way(people[w])
		await _strap(people[w])
	print("SHOULDER CLOSED: %d looks at a joint or a strap, %d with a fault%s" % [_n, _bad, " (planted)" if _plant else ""])
	for k: String in _worst:
		print("  worst, ", k, ": ", _worst[k])
	quit(1 if _bad > 0 else 0)


func _one(who: String, kit: String) -> void:
	var a := await _person(who, kit)
	var name := "%s, %s" % [who, kit if kit != "" else "bare hands"]
	if a.rig.figure == null:
		_bad += 1
		print("  [FAIL] %s: he is not drawn as a figure" % name)
		return
	var skin := _skin_of(a.rig)
	skin.limbs = _limbs_of(a.rig)
	_round_ends(name, skin.limbs)
	a.anim.ready = false
	_go(a, 60)
	_look(a, skin, name, "at ease")
	a.anim.speed = 1.5
	a.anim.local_vel = Vector3(0, 0, 1.5)
	for i in 4:
		_go(a, 11)
		_look(a, skin, name, "walking %d" % i)
	a.anim.speed = 0.0
	a.anim.local_vel = Vector3.ZERO
	a.anim.ready = true
	_go(a, 60)
	_look(a, skin, name, "ready")
	a.fsm.set_block(true)
	_go(a, 40)
	_look(a, skin, name, "guard")
	a.fsm.set_block(false)
	_go(a, 40)
	var aims := [0.0]
	if a.weapon != null and (a.weapon.has_method(&"set_draw_amount") or kit in ["crossbow", "spell_staff"]):
		aims = [0.0, 40.0, -30.0]
	for aim: float in aims:
		a.anim.aim_pitch = deg_to_rad(aim)
		if a.weapon != null and a.weapon.has_method(&"set_draw_amount"):
			for i in 45:
				a.anim.bow_draw_weight = minf(i / 30.0, 1.0)
				a.weapon.call(&"set_draw_amount", minf(i / 30.0, 1.0))
				_go(a, 1)
				if i % 11 == 10:
					_look(a, skin, name, "drawn %.1f aim %d" % [minf(i / 30.0, 1.0), int(aim)])
			a.anim.bow_draw_weight = 0.0
			a.weapon.call(&"set_draw_amount", 0.0)
			_go(a, 20)
		for dir in DIRS:
			for heavy: bool in [false, true]:
				a.fsm.begin_attack(dir, heavy, heavy)
				var was := -1
				var since := 0
				for i in 140:
					_go(a, 1)
					var st: int = a.fsm.state
					since = since + 1 if st == was else 0
					if a.fsm.is_attack() and since % 7 == 3:
						_look(a, skin, name, "%s%s %s aim %d tick %d" % ["heavy " if heavy else "", dir, ActionFSM.State.keys()[st].to_lower(), int(aim), i])
					if heavy and i == 60:
						a.fsm.release_attack()
					if was != -1 and not a.fsm.is_attack():
						break
					was = st
				_go(a, 25)
	a.queue_free()
	await process_frame


func _person(who: String, kit: String) -> RigActor:
	var w: Dictionary = (Sheet.PEOPLE[who if Sheet.PEOPLE.has(who) else "healer"] as Dictionary).duplicate()
	w.merge(OTHERS.get(who, {}), true)
	w.arch = kit.get_slice("+", 0)
	w.shield = kit.get_slice("+", 1) if kit.contains("+") else ""
	var a := Sheet.dressed(root, w)
	# Others than the hero are made in the background, and by the clock: counted in frames, a busy machine had the coarse body
	# measured, the one drawn far away (its elbows are open by up to 3.8 cm).
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and (a.rig.figure == null or not a.rig._full):
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	if not a.rig._full:
		_bad += 1
		print("  [FAIL] %s, %s: his near body has not come in a minute" % [who, kit])
	return a


## The arms put by hand wherever an arm goes, both at once: from hanging to straight up over the head, across the chest, out to
## the side and behind, turned about themselves, the shoulder drawn forward or up as far as a reach does it. So no new pose or
## weapon opens what the poses above happen not to show.
func _any_way(who: String) -> void:
	var a := await _person(who, "")
	if a.rig.figure == null:
		return
	_go(a, 60)
	a.rig.sync_skin(0.0)
	var skin := _skin_of(a.rig)
	skin.limbs = _limbs_of(a.rig)
	var n := 0
	for up: float in [-80.0, -40.0, 0.0, 40.0, 75.0]:
		for round_: float in [-30.0, 0.0, 45.0, 90.0, 130.0]:          # from the front: across the chest, ahead, out, to the back
			var push: Vector3 = [Vector3.ZERO, Vector3(0, 0.01, 0.07), Vector3(-0.03, 0.05, 0.03)][n % 3]
			for side in 2:
				var out := -1.0 if side == 0 else 1.0
				var y := deg_to_rad(up)
				var x := deg_to_rad(round_)
				var way := Vector3(out * sin(x) * cos(y), sin(y), cos(x) * cos(y))
				var b: StringName = [&"upper_arm_r", &"upper_arm_l"][side]
				var bone := a.rig.bones[b] as Node3D
				bone.basis = Basis(Quaternion(Vector3.DOWN, way)) * Basis(Vector3.UP, n * 1.3)
				bone.position = (a.rig.rest[b] as Vector3) + push * Vector3(-out, 1, 1)
				# and every joint after it bent, as far as each bends
				var sd: String = ["_r", "_l"][side]
				var bend := float(posmod(n * 2 + side, 5)) / 4.0
				(a.rig.bones[StringName("lower_arm" + sd)] as Node3D).basis = Basis(Vector3.RIGHT, deg_to_rad(-135.0 * bend))
				(a.rig.bones[StringName("hand" + sd)] as Node3D).basis = Basis(Vector3.RIGHT, deg_to_rad(70.0 * bend - 35.0)) * Basis(Vector3.BACK, deg_to_rad(20.0 - 40.0 * bend))
				(a.rig.bones[StringName("upper_leg" + sd)] as Node3D).basis = Basis(Vector3.RIGHT, deg_to_rad(20.0 - 100.0 * bend)) * Basis(Vector3.BACK, deg_to_rad(out * 18.0 * bend))
				(a.rig.bones[StringName("lower_leg" + sd)] as Node3D).basis = Basis(Vector3.RIGHT, deg_to_rad(115.0 * bend))
				(a.rig.bones[StringName("foot" + sd)] as Node3D).basis = Basis(Vector3.RIGHT, deg_to_rad(40.0 * bend - 25.0))
			_look(a, skin, "%s, arms put by hand" % who, "up %d, round %d" % [int(up), int(round_)])
			n += 1
	a.queue_free()
	await process_frame


## He has slung his shield: from every bit of the strap straight in there is cloth close under it, and none over it.
func _strap(who: String) -> void:
	var a := await _person(who, "arming_sword+kite_shield")
	if a.rig.figure == null:
		return
	a.anim.ready = false
	a.rig.stowed = true
	a.anim.stowed = true
	var s: MeshInstance3D = null
	for i in 600:
		_go(a, 1)
		await process_frame
		s = (a.rig.bones[&"torso"] as Node3D).get_node_or_null("SlingStrap") as MeshInstance3D
		if s != null and a.rig._strap_job == null and i > 90:
			break
	_n += 1
	if s == null or not s.visible or s.mesh == null or s.mesh.get_surface_count() == 0:
		_bad += 1
		print("  [FAIL] %s: his slung shield hangs by no strap" % who)
		a.queue_free()
		return
	a.rig.sync_skin(0.0)
	var skin := _skin_of(a.rig, false)
	var body := TriangleMesh.new()
	var skin_at := _drawn(a, skin)
	body.create_from_faces(skin_at)
	var at: Transform3D = a.rig._put[1]
	var f := s.mesh.get_faces()
	var heart := Vector3.ZERO
	for v in f:
		heart += at * v / f.size()
	var worst := 0.0
	var where := Vector3.ZERO
	var over := 0
	var deep := 0.0
	var bits := 0
	for i in range(0, f.size(), 3):
		var c := at * ((f[i] + f[i + 1] + f[i + 2]) / 3.0)
		var n := (at.basis * (f[i + 1] - f[i]).cross(f[i + 2] - f[i])).normalized()
		if n.dot(c - heart) < 0.0:
			n = -n
		if n.dot((c - heart).normalized()) < 0.7:
			continue                                      # an edge or an end of it, not its face
		c += n * (0.06 if _plant else 0.0)
		bits += 1
		var lid := body.intersect_segment(c + n * 0.03, c + n * 0.002)
		if not lid.is_empty():
			over += 1
			deep = maxf(deep, ((lid.position as Vector3) - c).length())
			if _loud:
				print("    under: ", at.affine_inverse() * c, " ", snappedf(((lid.position as Vector3) - c).length(), 0.0001))
		# how near the cloth is: straight in and slanting in all round (over an edge of the cloth, straight in is past it)
		var off := 0.2
		var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		for k in 17:
			var way := -n if k == 0 else (-n + side.rotated(n, TAU * k / 8.0) * (0.6 if k > 8 else 1.6)).normalized()
			var hit := body.intersect_segment(c, c + way * off)
			if not hit.is_empty():
				off = (c - (hit.position as Vector3)).length()
		if off > STRAP_OFF:             # against a cut edge of the cloth the looks run along it and past: then the nearest of him counts
			for q in range(0, skin_at.size(), 3):
				for u in 5:
					for w in 5 - u:
						off = minf(off, c.distance_to(skin_at[q] + (skin_at[q + 1] - skin_at[q]) * u * 0.25 + (skin_at[q + 2] - skin_at[q]) * w * 0.25))
		if off > worst:
			worst = off
			where = at.affine_inverse() * c
	_worst[who + ", strap"] = [snappedf(worst, 0.001), "%d bits, %d under the cloth, %.1f mm" % [bits, over, deep * 1000.0], where]
	if worst > STRAP_OFF + 0.0125 or over > 0:
		_bad += 1
		print("  [FAIL] %s, strap: %.1f cm off him at %s, %d of %d bits under the cloth" % [who, worst * 100.0, where, over, bits])
	a.queue_free()
	await process_frame


func _go(a: RigActor, ticks: int) -> void:
	for i in ticks:
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))


## The joints: [the bone before, the bone after, its name]; the bones of the trousers' and the skirts' cloth go with the hips.
const JOINTS := [[3, 4, "right elbow"], [6, 7, "left elbow"], [4, 5, "right wrist"], [7, 8, "left wrist"], [0, 9, "right hip"], [0, 12, "left hip"], [9, 10, "right knee"], [12, 13, "left knee"], [10, 11, "right ankle"], [13, 14, "left ankle"]]
const WRIST := 0.02                # m, half a wrist (HandMesh._wrist)
const BY := 0.04                   # m before and after a joint: from there to there the limb is looked at


## The whole drawn skin below the neck, and at each joint the middle and the breadth of the limb before and after it.
func _limbs_of(rig: VoxelRig) -> Dictionary:
	var all := {}
	for i in FigureOps.bone_count():
		if i != 2 and (i < 15 or i >= 27):
			all[i] = true
	var hands := {}
	for side in 2:
		for shape: StringName in HandMesh.SHAPES:
			var i := FigureOps.bone_index(StringName("hand%s_%s" % [["_r", "_l"][side], shape]))
			all[i] = true
			hands[i] = 5 if side == 0 else 8
	# only what is about a joint: the rest of him is not looked at
	var ends := {}
	for j: Array in JOINTS:
		for k in 2:
			if not ends.has(j[k]):
				ends[j[k]] = [Vector3.ZERO]
		(ends[j[0]] as Array).append(rig.rest[RigParts.BONES[j[1]]])
	var skin := _skin_of(rig, true, all, func(b: int, p: Vector3) -> bool:
		for e: Vector3 in ends.get(hands.get(b, b), [Vector3.ZERO]):
			if p.distance_to(e) < (0.2 if b < 2 else 0.13):
				return true
		return b >= 15 and p.y > -0.12)
	var v: PackedVector3Array = skin.v
	var on: PackedInt32Array = skin.on
	var of := {}
	for i in v.size():
		var b := on[i * 4]
		b = hands.get(b, b)
		if not of.has(b):
			of[b] = []
		(of[b] as Array).append(v[i])
	var joints: Array = []
	for j: Array in JOINTS:
		var at: Vector3 = rig.rest[RigParts.BONES[j[1]]]
		var before := _ring(of.get(j[0], []), at.y + BY)
		var after := _ring(of.get(j[1], []), -BY if String(j[2]).ends_with("ankle") == false else -0.02)
		if j[0] == 0:
			before = [Vector3(at.x * 0.6, at.y + 0.02, at.z), 0.04, 0.0]      # out of the pelvis
		if String(j[2]).ends_with("wrist"):
			# a hand is drawn in another shape from pose to pose, and there is daylight between thumb and palm: of it only the wrist
			before = [] if before.is_empty() else [before[0], minf(float(before[1]), WRIST), before[2]]
			after = [] if after.is_empty() else [Vector3(0, -0.025, 0), 0.0, 0.0]
		joints.append([j, at, before, after])
	skin.joints = joints
	skin.of = of
	return skin


## The middle of a limb at a height of it, half its lesser breadth there, and half its depth.
func _ring(v: Array, y: float) -> Array:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for p: Vector3 in v:
		if absf(p.y - y) < 0.012:
			lo = lo.min(p)
			hi = hi.max(p)
	if lo.x == INF:
		return []
	var w := (hi - lo) * 0.5
	return [(lo + hi) * 0.5, minf(w.x, w.z), w.z]


## Elbows and knees bend in a round end: what a limb has past its joint is no further from it, seen along the hinge, than the
## limb is deep.
func _round_ends(who: String, limbs: Dictionary) -> void:
	for j: Array in limbs.joints:
		var name: String = j[0][2]
		if (j[2] as Array).is_empty() or (j[3] as Array).is_empty():
			_bad += 1                      # a test that finds no limb must not say that all is well
			print("  [FAIL] %s: no limb found at the %s" % [who, name])
		if not (name.ends_with("elbow") or name.ends_with("knee")) or (j[2] as Array).is_empty() or (j[3] as Array).is_empty():
			continue
		_n += 1
		var thick := maxf(float(j[2][2]), float(j[3][2]))
		thick = sqrt(thick * thick + BY * BY)          # of a ball, seen so far from its middle
		var past := 0.0
		for p: Vector3 in limbs.of[j[0][1]]:
			if p.y > 0.0:
				past = maxf(past, Vector2(p.y, p.z).length() + (0.04 if _plant else 0.0))
		for p: Vector3 in limbs.of[j[0][0]]:
			if p.y < (j[1] as Vector3).y:
				past = maxf(past, Vector2(p.y - (j[1] as Vector3).y, p.z - (j[1] as Vector3).z).length())
		if past > float(_worst.get("past a " + name.get_slice(" ", 1), [0.0])[0]):
			_worst["past a " + name.get_slice(" ", 1)] = [snappedf(past, 0.001), who, "the limb is %.3f thick" % thick]
		if past > thick + 0.012:
			_bad += 1
			print("  [FAIL] %s, %s: a limb's end stands %.1f cm out past the joint, and is %.1f cm thick" % [who, name, past * 100.0, thick * 100.0])


## From limb to limb through each joint there is no air, from the eight sides, along the middle and both flanks.
func _look_joints(a: RigActor, limbs: Dictionary, who: String, what: String) -> void:
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(_drawn(a, limbs))
	var put: Dictionary = a.rig._put
	for j: Array in limbs.joints:
		if (j[2] as Array).is_empty() or (j[3] as Array).is_empty():
			continue                                  # no such limb (a lost hand)
		var one: Transform3D = put[j[0][0]]
		var two: Transform3D = put[j[0][1]]
		var heart := two.origin
		var way := PackedVector3Array([one * (j[2][0] as Vector3), heart, two * (j[3][0] as Vector3)])
		var b := minf(float(j[2][1]), WRIST if String(j[0][2]).ends_with("wrist") else float(j[3][1])) * FLANK
		var found := _air(mesh, way, PackedFloat32Array([float(j[2][1]) * FLANK, b, float(j[3][1]) * FLANK]))
		_judge(who, String(j[0][2]), what, found)


## Of the drawn skin what belongs to the trunk and the upper arms: corners, bones, weights, triangles.
func _skin_of(rig: VoxelRig, arms := true, these := {}, near := Callable()) -> Dictionary:
	var v := PackedVector3Array()
	var on := PackedInt32Array()
	var wt := PackedFloat32Array()
	var tri := PackedInt32Array()
	var ours := {1: true, 3: true, 6: true, FigureOps.bone_index(&"cloak_low"): true, FigureOps.bone_index(&"cloak_mid"): true, FigureOps.bone_index(&"cloak_hem"): true, 4: true, 7: true}
	if not arms:                       # what a strap lies on: his other arm hangs over it
		for i: int in [3, 4, 7]:
			ours.erase(i)
	if not these.is_empty():
		ours = these
	for sk in rig.skins:
		var a := sk.mesh.surface_get_arrays(0)
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ab: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var aw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var base := v.size()
		var used := {}
		for t in range(0, idx.size(), 3):
			if not ours.has(ab[idx[t] * 4]):
				continue
			if near.is_valid() and not near.call(ab[idx[t] * 4], av[idx[t]]):
				continue
			for k in 3:
				var i := idx[t + k]
				if not used.has(i):
					used[i] = base + used.size()
					v.append(av[i])
					for q in 4:
						on.append(ab[i * 4 + q])
						wt.append(aw[i * 4 + q])
				tri.append(used[i])
	var rings: Array = [[], []]
	for side in 2:
		for down: float in RINGS:
			var ring := PackedInt32Array()
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for i in v.size():
				if on[i * 4] == [3, 6][side] and absf(v[i].y + down) < 0.012:
					ring.append(i)
					lo = lo.min(v[i])
					hi = hi.max(v[i])
			if not ring.is_empty():
				(rings[side] as Array).append([ring, minf(hi.x - lo.x, hi.z - lo.z) * 0.5])
	return {v = v, on = on, w = wt, tri = tri, rings = rings}


var _at := PackedVector3Array()


## The skin's triangles where they are drawn now, in the rig's space.
func _drawn(a: RigActor, skin: Dictionary) -> PackedVector3Array:
	var put: Dictionary = (a.rig._put as Dictionary).duplicate()
	if _plant:
		for i: int in [3, 6]:
			put[i] = a.rig.drawn_bone(i)
		if skin.has("joints"):
			for i: int in [4, 7, 10, 13]:
				put[i] = (put[i] as Transform3D).translated_local(Vector3(0, -0.09, 0))
	var v: PackedVector3Array = skin.v
	var on: PackedInt32Array = skin.on
	var wt: PackedFloat32Array = skin.w
	var at := PackedVector3Array()
	at.resize(v.size())
	for i in v.size():
		if wt[i * 4] >= 0.999:
			at[i] = (put.get(on[i * 4], Transform3D.IDENTITY) as Transform3D) * v[i]
			continue
		var p := Vector3.ZERO
		for q in 4:
			if wt[i * 4 + q] > 0.0:
				p += (put.get(on[i * 4 + q], Transform3D.IDENTITY) as Transform3D) * v[i] * wt[i * 4 + q]
		at[i] = p
	var faces := PackedVector3Array()
	var tri: PackedInt32Array = skin.tri
	faces.resize(tri.size())
	for i in tri.size():
		faces[i] = at[tri[i]]
	_at = at
	return faces


func _look(a: RigActor, skin: Dictionary, who: String, what: String) -> void:
	a.rig.sync_skin(0.0)
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(_drawn(a, skin))
	var at := _at
	var trunk: Transform3D = a.rig._put[1]
	for side in 2:
		var rest: Vector3 = a.rig.rest[[&"upper_arm_r", &"upper_arm_l"][side]]
		# from the chest beside the shoulder through the middle of the arm's skin, a ring of it after the other
		var way := PackedVector3Array([trunk * (rest * Vector3(0.62, 1.0, 1.0) + Vector3(0, -0.06, 0))])
		var wide := PackedFloat32Array([0.0])
		for ring: Array in skin.rings[side]:
			var mid := Vector3.ZERO
			for i: int in ring[0]:
				mid += at[i] / (ring[0] as PackedInt32Array).size()
			way.append(mid)
			wide.append(float(ring[1]) * FLANK)
		_judge(who, "%s arm" % ["right", "left"][side], what, _air(mesh, way, wide))
	_looks += 1
	if skin.has("limbs") and (_looks % 4 == 0 or who.ends_with("by hand")):
		_look_joints(a, skin.limbs, who, what)


var _looks := 0


## The longest stretch along `way` with nothing of him behind or before it: [m, where]. `wide`: half the breadth looked at.
func _air(mesh: TriangleMesh, way: PackedVector3Array, wide: PackedFloat32Array) -> Array:
	var worst := 0.0
	var where := ""
	for look in LOOKS + 2:
		var dir := Vector3(sin(TAU * look / LOOKS), 0.0, cos(TAU * look / LOOKS)) if look < LOOKS else Vector3(0.3, 1.0 if look == LOOKS else -1.0, 0.2).normalized()
		for flank: float in [-1.0, 0.0, 1.0]:
			var run := 0.0
			for part in way.size() - 1:
				var line := way[part + 1] - way[part]
				var seen := line - dir * line.dot(dir)
				if seen.length() < 0.4 * line.length():
					run = 0.0
					continue                      # he looks down the arm
				var across := dir.cross(seen).normalized()
				var steps := ceili(seen.length() / 0.004)
				for i in steps:
					var f := float(i) / steps
					var p := way[part].lerp(way[part + 1], f) + across * flank * lerpf(wide[part], wide[part + 1], f)
					if mesh.intersect_segment(p - dir * 1.5, p + dir * 1.5).is_empty():
						run += seen.length() / steps
						if run > worst:
							worst = run
							where = "look %d, flank %.0f, part %d" % [look, flank, part]
					else:
						run = 0.0
	return [worst, where]


func _judge(who: String, key: String, what: String, found: Array) -> void:
	var worst: float = found[0]
	_n += 1
	if worst > float((_worst.get(who + ", " + key, [0.0]) as Array)[0]):
		_worst[who + ", " + key] = [snappedf(worst, 0.001), what, found[1]]
	if worst > AIR:
		_bad += 1
		if _loud:
			print("  [FAIL] %s, %s, %s: %.1f cm of air, %s" % [who, what, key, worst * 100.0, found[1]])
