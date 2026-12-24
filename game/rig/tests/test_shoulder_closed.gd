extends SceneTree
## No air between an arm and the trunk it grows from, on the DRAWN skin (the owner, 23 December: "gaps in the arm > torso").
## test_shoulder_attach and test_arm_clear measure joints and were green on that very picture. Here the skin's triangles are put
## where the renderer puts them, and looked at from eight sides and from above and below: from the chest beside the shoulder to a
## hand's breadth down the arm, along its middle and along both its flanks, every look must meet the figure.
## Every way of holding things, in the stance, the walk, the guard, each part of each blow, the draw and the cast, aimed up,
## level and down; in cloth, mail and plate, slight and stout, both sexes.
##   godot --headless --path game --script res://rig/tests/test_shoulder_closed.gd [-- who=shirt,plate kit=recurve_bow plant=1 verbose=1]
## `plant=1`: the arm as it was, one stiff piece hung on its own bone. Must fail.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const KITS := ["arming_sword+heater_shield", "arming_sword", "rondel_dagger", "flanged_mace", "battle_axe", "bastard_longsword", "great_dane_axe", "ash_spear", "halberd", "recurve_bow", "crossbow", "spell_staff", "", "+kite_shield"]
const WHO := ["shirt", "traveller", "woman", "heavy", "small", "plate", "mage", "gown"]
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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("who="):
			only = arg.trim_prefix("who=")
		elif arg.begins_with("kit="):
			kits = arg.trim_prefix("kit=").split(",")
		_plant = _plant or arg == "plant=1"
		_loud = _loud or arg == "verbose=1"
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	VoxelRig.use_bones = false
	for who: String in only.split(","):
		for kit: String in kits:
			await _one(who, kit)
	print("SHOULDER CLOSED: %d looks at a shoulder, %d with air in them%s" % [_n, _bad, " (planted)" if _plant else ""])
	for k: String in _worst:
		print("  worst, ", k, ": ", _worst[k])
	quit(1 if _bad > 0 else 0)


func _one(who: String, kit: String) -> void:
	var w: Dictionary = (Sheet.PEOPLE[who] as Dictionary).duplicate()
	w.arch = kit.get_slice("+", 0)
	w.shield = kit.get_slice("+", 1) if kit.contains("+") else ""
	var a := Sheet.dressed(root, w)
	await process_frame
	await process_frame
	var name := "%s, %s" % [who, kit if kit != "" else "bare hands"]
	if a.rig.figure == null:
		_bad += 1
		print("  [FAIL] %s: he is not drawn as a figure" % name)
		return
	var skin := _skin_of(a.rig)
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


func _go(a: RigActor, ticks: int) -> void:
	for i in ticks:
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))


## Of the drawn skin what belongs to the trunk and the upper arms: corners, bones, weights, triangles.
func _skin_of(rig: VoxelRig) -> Dictionary:
	var v := PackedVector3Array()
	var on := PackedInt32Array()
	var wt := PackedFloat32Array()
	var tri := PackedInt32Array()
	var ours := {1: true, 3: true, 6: true, FigureOps.bone_index(&"cloak_low"): true, 4: true, 7: true}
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


func _look(a: RigActor, skin: Dictionary, who: String, what: String) -> void:
	a.rig.sync_skin(0.0)
	var put: Dictionary = a.rig._put
	var v: PackedVector3Array = skin.v
	var on: PackedInt32Array = skin.on
	var wt: PackedFloat32Array = skin.w
	var at := PackedVector3Array()
	at.resize(v.size())
	for i in v.size():
		if _plant or wt[i * 4] >= 0.999:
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
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(faces)
	var trunk: Transform3D = put[1]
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
		_n += 1
		var key: String = "%s arm" % ["right", "left"][side]
		if worst > float((_worst.get(who + ", " + key, [0.0]) as Array)[0]):
			_worst[who + ", " + key] = [snappedf(worst, 0.001), what, where]
		if worst > AIR:
			_bad += 1
			if _loud:
				print("  [FAIL] %s, %s, %s: %.1f cm of air, %s" % [who, what, key, worst * 100.0, where])
