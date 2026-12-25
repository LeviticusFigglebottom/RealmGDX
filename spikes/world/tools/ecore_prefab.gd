extends SceneTree
## M1 V8 + V11 prototypes (docs/M1_TRACK_V.md 2.7).
##   godot --headless --path spikes/world --script res://tools/ecore_prefab.gd -- <out.json> [reps]
## V11: one CottageBuilder house timed on the main thread under thread modes: default, hard-pinned to E-cores
##      (the worst case Windows can pick), EcoQoS opt-out + P-core CPU set (RealmThreads.prefer_performance).
## V8:  the same house built on a WorkerThreadPool task while the main thread keeps ticking (main-thread stall),
##      byte-compared with the main-thread build, then stored in a prefab cache keyed by builder inputs and loaded
##      back (cache hit cost).

const PC := preload("res://tools/perf_common.gd")
var reps := 8
var R := {}
var pal: VoxelPalette


func _house() -> VoxelVolume:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(SliceBuilder.NX, SliceBuilder.NY, SliceBuilder.NZ))
	pal.apply_to(vol)
	CottageBuilder.new(vol, pal, SliceBuilder.HOUSE, 41).build()
	return vol


func _time_builds(tag: String) -> void:
	var us := []
	for i in reps:
		var t := Time.get_ticks_usec()
		_house()
		us.append(Time.get_ticks_usec() - t)
	R[tag] = PC.stats(us)
	print(tag, " ", R[tag])


var _worker_us := []
var _worker_vol: VoxelVolume
func _worker_build(prefer: bool) -> void:
	if prefer:
		RealmThreads.prefer_performance(true, true)
	var t := Time.get_ticks_usec()
	_worker_vol = _house()
	_worker_us.append(Time.get_ticks_usec() - t)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "res://results/ecore_prefab.json"
	reps = int(args[1]) if args.size() > 1 else 8
	pal = VoxelPalette.new()
	R.cpu = RealmThreads.cpu_info()
	_house()   # warm up (script compile, palette caches)
	# ---- V11
	_time_builds("main_default")
	R.pin_e_ok = RealmThreads.pin_efficiency_cores()
	_time_builds("main_pinned_e_cores")
	RealmThreads.reset_thread()
	R.prefer_ok = RealmThreads.prefer_performance(true, true)
	_time_builds("main_prefer_performance")
	RealmThreads.reset_thread()
	# ---- V8: worker builds, main-thread tick while waiting
	for prefer in [false, true]:
		_worker_us.clear()
		var stalls := []
		var ticks := 0
		for i in reps:
			var id := WorkerThreadPool.add_task(_worker_build.bind(prefer), true, "cottage")
			while not WorkerThreadPool.is_task_completed(id):
				var t := Time.get_ticks_usec()
				while Time.get_ticks_usec() - t < 1000:   # a 1 ms busy main-thread "frame" of other work
					pass
				stalls.append(Time.get_ticks_usec() - t - 1000)   # overrun = time the main thread lost
				ticks += 1
			WorkerThreadPool.wait_for_task_completion(id)
		var tag := "worker_prefer" if prefer else "worker_default"
		R[tag] = PC.stats(_worker_us)
		R[tag + "_main_tick_overrun"] = PC.stats(stalls)
		R[tag + "_main_ticks"] = ticks
		print(tag, " ", R[tag])
	# determinism: the worker build equals the main-thread build byte for byte
	var main_bytes := _house().get_data()
	R.worker_equals_main = _worker_vol.get_data() == main_bytes
	R.build_hash = str(hash(main_bytes))
	# ---- V8: prefab cache (key = builder, version, inputs); store once, load on hit
	var key := "cottage_v1_%s_%d" % [str(SliceBuilder.HOUSE).sha256_text().substr(0, 16), 41]
	var path := "user://prefab_%s.bin" % key
	var t := Time.get_ticks_usec()
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(main_bytes.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	R.prefab_store_ms = (Time.get_ticks_usec() - t) / 1000.0
	var hit := []
	var ok := true
	for i in reps:
		t = Time.get_ticks_usec()
		var raw := FileAccess.get_file_as_bytes(path).decompress(main_bytes.size(), FileAccess.COMPRESSION_ZSTD)
		var vol := VoxelVolume.new()
		vol.create(Vector3i(SliceBuilder.NX, SliceBuilder.NY, SliceBuilder.NZ))
		vol.set_data(raw)
		hit.append(Time.get_ticks_usec() - t)
		ok = ok and vol.get_data() == main_bytes
	R.prefab_hit = PC.stats(hit)
	R.prefab_hit_equal = ok
	R.prefab_bytes = FileAccess.get_file_as_bytes(path).size()
	PC.save_json(out, R)
	print(JSON.stringify(R))
	quit()
