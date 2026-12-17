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
	fac.close()
	quit()
