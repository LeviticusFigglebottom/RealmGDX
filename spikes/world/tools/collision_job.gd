extends SceneTree
## M2 task (3): village collision off the main thread.
##   godot --headless --fixed-fps 30 --path spikes/world --script res://tools/collision_job.gd -- <out.json> [legacy_only]
## The RIG case: build_collision over 288 x 256 columns x 256 high in 18 chunks of 64 x 64 (docs/RIG.md: 2.7-3.0 s on
## the main thread with the M1 DLL), here on the cached region around the village. Measures:
##  A. main thread, per chunk VoxelVolume.build_collision + ConcavePolygonShape3D.set_faces (the M1 way);
##  B. VoxelCollisionJob: start() (snapshot, main thread), then the main thread keeps ticking 1 ms frames until the
##     job is done; reports the longest main-thread stall, the job wall time, and take_results + shape creation;
##  C. the same with make_shapes (shapes created on the workers).
## Every chunk's faces from B are compared with A (byte-identical expected); a non-empty chunk of A missing from the
## job's results counts as a mismatch.

const FROM := Vector2i(40, 20)
const SIZE := Vector2i(288, 256)
const CHUNK := 64

var R := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "res://results/collision_job.json"
	var legacy_only := args.size() > 1 and args[1] == "legacy_only"
	var vol := VoxelVolume.new()
	vol.create(Vector3i(RegionBuilder.RX, RegionBuilder.RY, RegionBuilder.RZ))
	vol.set_data(FileAccess.get_file_as_bytes("res://cache/region.bin"))
	VoxelPalette.new().apply_to(vol)
	var to := FROM + SIZE
	var s := 1.0 / 16.0
	R.columns = str(SIZE)
	R.height = vol.get_size().y
	# A. main thread, the M1 way
	var ref := {}
	var tA := Time.get_ticks_usec()
	var faces_us := 0
	var shape_us := 0
	var tris := 0
	for cz in range(FROM.y, to.y, CHUNK):
		for cx in range(FROM.x, to.x, CHUNK):
			var t := Time.get_ticks_usec()
			var f := vol.build_collision(Vector2i(cx, cz), Vector2i(mini(cx + CHUNK, to.x), mini(cz + CHUNK, to.y)), s, Vector3.ZERO)
			faces_us += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			if f.size() > 0:
				var sh := ConcavePolygonShape3D.new()
				sh.set_faces(f)
			shape_us += Time.get_ticks_usec() - t
			ref[Vector2i(cx, cz)] = f
			tris += f.size() / 3
	R.A_main_thread = {total_ms = (Time.get_ticks_usec() - tA) / 1000.0, build_collision_ms = faces_us / 1000.0,
		set_faces_ms = shape_us / 1000.0, chunks = ref.size(), triangles = tris}
	if legacy_only or not ClassDB.class_exists("VoxelCollisionJob"):
		_save(out)
		return
	for mk in [false, true]:
		var job: Object = ClassDB.instantiate("VoxelCollisionJob")
		var t0 := Time.get_ticks_usec()
		job.start(vol, FROM, to, CHUNK, s, Vector3.ZERO, false, mk, 4)
		var start_us := Time.get_ticks_usec() - t0
		var frames := 0
		var worst := 0
		while not job.is_done():   # the main thread keeps working in ~1 ms slices
			var f0 := Time.get_ticks_usec()
			var x := 0.0
			while Time.get_ticks_usec() - f0 < 1000:
				x += 1.0
			worst = maxi(worst, Time.get_ticks_usec() - f0)
			frames += 1
		var t1 := Time.get_ticks_usec()
		var res: Array = job.take_results()
		var take_us := Time.get_ticks_usec() - t1
		t1 = Time.get_ticks_usec()
		var bad := 0
		var n := 0
		var seen := {}
		for d: Dictionary in res:
			n += 1
			seen[d.origin] = true
			if ref.get(d.origin, PackedVector3Array()) != d.faces:
				bad += 1
			if not mk:
				var sh := ConcavePolygonShape3D.new()
				sh.set_faces(d.faces)
			elif not (d.shape is ConcavePolygonShape3D) or (d.shape as ConcavePolygonShape3D).get_faces().size() != d.faces.size():
				bad += 1
		var shapes_us := Time.get_ticks_usec() - t1 if not mk else 0
		var tm: Dictionary = job.get_timing()
		var nonempty := 0
		var missing := 0
		for k in ref:
			nonempty += 1 if ref[k].size() > 0 else 0
			if ref[k].size() > 0 and not seen.has(k):
				missing += 1   # a non-empty chunk the job never returned is a failure, not just a count gap
		bad += missing
		R["B_job" if not mk else "C_job_make_shapes"] = {
			start_snapshot_ms = start_us / 1000.0, job_wall_ms = tm.wall_usec / 1000.0, worker_sum_ms = tm.work_usec / 1000.0,
			main_frames_while_running = frames, worst_main_slice_ms = worst / 1000.0, take_results_ms = take_us / 1000.0,
			main_set_faces_ms = shapes_us / 1000.0, chunks = n, chunks_expected = nonempty, missing = missing, mismatches = bad,
			main_thread_total_ms = (start_us + take_us + shapes_us) / 1000.0}
	_save(out)


func _save(out: String) -> void:
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(R, "  "))
	f.close()
	print(JSON.stringify(R))
	quit()
