extends SceneTree
## A village's worth of people through CrowdRigFactory, the way the valley builds them: one build a frame on the main
## thread, descriptions (and sculpted bodies) on the worker.
##   [REALM_FIGURES=1] godot --headless --path game --script res://rig/figure/tools/bench_figures.gd -- [n=50]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 50
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.get_slice("=", 1))
	var fac := CrowdRigFactory.new()
	var roles := [&"commoner", &"farmer", &"smith", &"merchant", &"guard", &"priest", &"bard", &"miner"]
	var t0 := Time.get_ticks_usec()
	for i in n:
		fac.request(i, {person_seed = 7919 + i * 31, role = roles[i % roles.size()], age_band = &"adult" if i % 6 else &"elder"}, {culture = &"hearthfolk"})
	var got := 0
	var worst := 0
	var slow: Array = []
	var total := 0
	var verts := 0
	var sculpted := 0
	while got < n:
		fac.begin_frame()
		for i in n:
			if not fac.is_requested(i):
				continue
			var t := Time.get_ticks_usec()
			var r := fac.take(i, RigBake.material(), null)
			if r.is_empty():
				continue
			var us := Time.get_ticks_usec() - t
			slow.append([us, got])
			worst = maxi(worst, us)
			total += us
			got += 1
			var rig: CrowdRig = r.rig
			root.add_child(rig)
			sculpted += 1 if rig.figure != null else 0
			for sk in rig.skins:
				verts += (sk.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			break
		await process_frame
	print("BENCH %d people (%d sculpted): ready after %.2f s; worker %.1f ms each; main thread %.2f ms each, worst %.2f ms; %d vertices each" % [n, sculpted,
		(Time.get_ticks_usec() - t0) / 1e6, fac.worker_us / 1000.0 / n, total / 1000.0 / n, worst / 1000.0, verts / n])
	slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("BENCH slowest on the main thread, [us, the how manieth to be ready]: %s" % [slow.slice(0, 5)])
	fac.close()
	if OS.get_cmdline_user_args().has("quick"):
		quit()
		return
	_levels(roles)
	await _living()
	quit()


## What a near person costs the main thread each frame: the pose alone, and what lives on top of it (face, hair, skirts).
func _living() -> void:
	VoxelRig.by_hand = true
	var rigs: Array[CrowdRig] = []
	for i in 12:
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 31 + i * 77, role = &"commoner", sex = &"m" if i % 2 == 0 else &"f"}))
		rd["figure_model"] = FigureModel.make(rd, true)
		var rig := CrowdRig.from_desc(rd, null, null)
		root.add_child(rig)
		rig.set_process(false)
		rigs.append(rig)
	await process_frame
	for full: bool in [false, true]:
		for r in rigs:
			r._use_full(full)
			r.set_mood(&"pleased")
			r.talk(60.0)
		var us := {"pose": 0, "live": 0}
		for f in 200:
			for r in rigs:
				var t := Time.get_ticks_usec()
				r.set_pose({&"torso": Vector3(sin(f * 0.1) * 0.1, 0, 0), &"head": Vector3(0, sin(f * 0.07) * 0.3, 0), &"upper_leg_r": Vector3(sin(f * 0.2) * 0.4, 0, 0), &"upper_leg_l": Vector3(-sin(f * 0.2) * 0.4, 0, 0)})
				us.pose += Time.get_ticks_usec() - t
				t = Time.get_ticks_usec()
				if full:
					r._face_step()
				r.sync_skin(1.0 / 60.0)
				us.live += Time.get_ticks_usec() - t
			await process_frame
		print("LIVING %s: pose %.1f us, skin%s %.1f us a person a frame" % ["near" if full else "far", us.pose / 2400.0, " with face, hair and skirts" if full else "", us.live / 2400.0])


## What one body costs at each distance: triangles and vertices at 1/64, 1/32 and 1/16 m, and its bones.
func _levels(roles: Array) -> void:
	var tri := [0, 0, 0]
	var ver := [0, 0, 0]
	for i in roles.size():
		var m := FigureModel.new()
		if not m.sculpt.plan(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 7919 + i * 31, role = roles[i], sex = &"m" if i % 2 == 0 else &"f", age_band = &"adult"}))):
			return
		var all := FigureModel._dressed(PackedInt32Array(range(RigParts.BONES.size())))
		for l in 3:
			var arr: Array = m._grids().call(&"bake", all, 1 << l, PackedInt32Array(), true)
			tri[l] += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			ver[l] += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		m.release()
	for l in 3:
		print("LEVEL 1/%d m: %d triangles, %d vertices each (mean of %d)" % [64 >> l, tri[l] / roles.size(), ver[l] / roles.size(), roles.size()])
	print("BONES %d body + %d faces and hands; one mesh, one material, one draw" % [RigParts.BONES.size(), FigureOps.EXTRA.size()])
