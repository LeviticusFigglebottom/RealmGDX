extends "res://rig/tests/test_cloak_falls.gd"
## Measuring only: the cloak of the man he starts as, sword and shield, with the scabbard and without; the hem's jumps and the skin through it.
var _cv: Array = []
var _cv_of: Object = null


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	for arms: Array in [["none", "", ""], ["sword drawn, shield", "arming_sword", "heater_shield"], ["sword drawn, no scabbard", "arming_sword", "heater_shield"], ["put away", "arming_sword", "heater_shield"]]:
		var w: Dictionary = (Sheet.PEOPLE["owner"] as Dictionary).duplicate()
		w.merge({"arch": arms[1], "shield": arms[2], "worn": ["cloak"], "dress": "man_at_arms"}, true)
		var a := Sheet.dressed(root, w)
		a.anim.ready = false
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
			await process_frame
			if a.rig.figure != null:
				a.rig._use_full(true)
		a.rig.set_process(false)
		if not a.rig._skeleton.is_valid():
			a.rig._skeleton = root.get_world_3d().space
		if arms[0] == "sword drawn, no scabbard":
			ArmsWorn.hang(a.rig, [])
		if arms[0] == "put away":
			a.rig.stowed = true
			a.anim.stowed = true
		for h: StringName in VoxelRig.HUNG:
			var on := a.rig.sockets.get(h) as Node3D
			if on != null and on.get_child_count() > 0:
				print("  %s: %s carries %d" % [arms[0], h, on.get_child_count()])
		for pace: float in [1.5, 2.8, 5.0]:
			_measure(a, arms[0], pace)
		a.queue_free()
	quit()


func _measure(a: RigActor, who: String, pace: float) -> void:
	var speed := 0.0
	var was := NAN
	var most := 0.0
	var over := 0
	var thr := [0.0, 0, 0]
	var told := 0
	var hist: Array = []
	for f in 420:
		speed = move_toward(speed, pace if f >= 60 and f < 330 else 0.0, GAIN * DT)
		a.anim.speed = speed
		a.anim.local_vel = Vector3(0.0, 0.0, speed)
		a.position.z += speed * DT
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = 0.0
		a.rig.sync_skin(DT)
		var hem := a.rig._cloak_off.x
		if f > 60:
			var j := absf(hem - was)
			most = maxf(most, j)
			over += int(j > HEM_FRAME)
			if j > HEM_FRAME and told < 4:
				told += 1
				print("    frame %d: %.0f -> %.0f mm wanted %.0f; under it: %s" % [f, was * 1000, hem * 1000, a.rig._cloak_want.x * 1000, _hung(a.rig)])
			if f % 6 == 0:
				var t := through(a.rig)
				thr[1] += 1
				thr[2] += int(t[0] > 1.0)
				if t[0] > thr[0]:
					thr[0] = t[0]
					hist = [f, t[1], t[2], hem * 1000]
		was = hem
	print("%s, %.1f m/s: hem %.0f mm in a frame at most, %d over 45; skin through it %.1f cm at most, in %d of %d looks; worst (frame, place, bone, hem mm) %s" % [who, pace, most * 1000, over, thr[0], thr[2], thr[1], hist])


func _hung(rig: VoxelRig) -> Array:
	var out := []
	var trunk := rig.drawn_bone(1)
	var from := trunk.affine_inverse() * rig.global_transform.affine_inverse()
	for h: StringName in VoxelRig.HUNG:
		var on := rig.sockets.get(h) as Node3D
		if on == null:
			continue
		for it: Node3D in on.get_children():
			var box := ArmsWorn.box_of(it)
			for i in 8:
				out.append(((from * it.global_transform * box.get_endpoint(i)) * 16.0).snapped(Vector3.ONE * 0.1))
	return out


func through(rig: VoxelRig) -> Array:
	if _cv_of != rig.figure:
		_cv_of = rig.figure
		_cv = [[], []]
		for sk in rig.skins:
			var ar := sk.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			for i in v.size():
				var cloth := 0.0
				var legs := 0.0
				var top := [0.0, -1]
				for q in 4:
					if bo[i * 4 + q] == VoxelRig.CLOAK_LOW:
						cloth += we[i * 4 + q]
					elif bo[i * 4 + q] in [0, 9, 10, 11, 12, 13, 14]:
						legs += we[i * 4 + q]
						if we[i * 4 + q] > float(top[0]):
							top = [we[i * 4 + q], bo[i * 4 + q]]
				if cloth > 0.0 or legs > 0.6:
					(_cv[0 if cloth > 0.0 else 1] as Array).append([v[i], bo.slice(i * 4, i * 4 + 4), we.slice(i * 4, i * 4 + 4), top[1]])
		print("    skin: %d corners of the cloak, %d of hips and legs" % [_cv[0].size(), _cv[1].size()])
	var inv := rig.drawn_bone(1).affine_inverse()
	var xf := {}
	for i in FigureOps.bone_count():
		xf[i] = inv * rig.drawn_bone(i)
	# (the cloak's own bone is only handed to the renderer: worked out again as _cloak_hangs does, from what is asked of it)
	xf[VoxelRig.CLOAK_LOW] = inv * _cloak_bone(rig)
	var back := {}
	for c: Array in _cv[0]:
		var at := _cm_skinned(c, xf)
		var k := Vector2i(floori(at.x / 0.03), floori(at.y / 0.03))
		back[k] = minf(float(back.get(k, INF)), at.z)
	var worst := [0.0, Vector3.ZERO, -1]
	for c: Array in _cv[1]:
		var at := _cm_skinned(c, xf)
		var k := Vector2i(floori(at.x / 0.03), floori(at.y / 0.03))
		if back.has(k) and (float(back[k]) - at.z) * 100.0 > float(worst[0]):
			worst = [(float(back[k]) - at.z) * 100.0, (at * 16.0).snapped(Vector3.ONE * 0.1), c[3]]
	return worst


func _cloak_bone(rig: VoxelRig) -> Transform3D:
	return rig.get(&"_cloak_now") as Transform3D


func _cm_skinned(c: Array, xf: Dictionary) -> Vector3:
	var at := Vector3.ZERO
	for q in 4:
		if c[2][q] > 0.0:
			at += (xf.get(c[1][q], Transform3D.IDENTITY) as Transform3D) * (c[0] as Vector3) * c[2][q]
	return at
