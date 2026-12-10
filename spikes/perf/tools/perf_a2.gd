extends SceneTree
## M0 perf spike (a2): build_chunks thread scaling / where the time goes. Loads res://cache/region.bin
## (written by perf_a) and times build_chunks(64), with and without collision, alternating, recording the
## process's user and kernel CPU seconds per call (read via PowerShell outside the timed region).
## Optional: run under a CPU affinity mask ($env:PERF_AFFINITY in run_spike.ps1).
##   godot --headless --path spikes/perf --script res://tools/perf_a2.gd -- <out.json> [reps=5]

const PC := preload("res://tools/perf_common.gd")
const S := 1.0 / 16.0


func _cpu() -> Vector2:
	var out := []
	var cmd := "$p = Get-Process -Id %d; '{0} {1}' -f $p.UserProcessorTime.TotalSeconds, $p.PrivilegedProcessorTime.TotalSeconds" % OS.get_process_id()
	OS.execute("powershell", ["-NoProfile", "-Command", cmd], out)
	var p := str(out[0]).strip_edges().replace(",", ".").split(" ")
	return Vector2(float(p[0]), float(p[1]))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0]
	var reps: int = int(args[1]) if args.size() > 1 else 5
	var R := {reps = reps}
	var vol := VoxelVolume.new()
	vol.create(Vector3i(RegionBuilder.RX, RegionBuilder.RY, RegionBuilder.RZ))
	VoxelPalette.new().apply_to(vol)
	vol.set_data(FileAccess.get_file_as_bytes("res://cache/region.bin"))
	OS.delay_msec(1500)   # let an affinity mask land before timing
	var us := {false: [], true: []}
	var rows := []
	for rep in reps:
		for coll in [false, true]:
			var c0 := _cpu()
			var t := Time.get_ticks_usec()
			var arr := vol.build_chunks(64, S, Vector3.ZERO, coll)
			var dt := Time.get_ticks_usec() - t
			arr.clear()
			var c1 := _cpu()
			us[coll].append(dt)
			rows.append({collision = coll, wall_ms = dt / 1000.0, user_cpu_s = snappedf(c1.x - c0.x, 0.01), kernel_cpu_s = snappedf(c1.y - c0.y, 0.01)})
	R.build_chunks64_collision_false = PC.stats(us[false])
	R.build_chunks64_collision_true = PC.stats(us[true])
	R.per_call = rows
	# Single-thread reference in the same process: the same work column by column via build_mesh + build_collision.
	var c0 := _cpu()
	var t := Time.get_ticks_usec()
	for cz in 11:
		for cx in 12:
			var a := Vector2i(cx * 64, cz * 64)
			vol.build_mesh(a, a + Vector2i(64, 64), S, Vector3.ZERO)
	var tm := Time.get_ticks_usec() - t
	var c1 := _cpu()
	t = Time.get_ticks_usec()
	for cz in 11:
		for cx in 12:
			var a := Vector2i(cx * 64, cz * 64)
			vol.build_collision(a, a + Vector2i(64, 64), S, Vector3.ZERO)
	var tc := Time.get_ticks_usec() - t
	var c2 := _cpu()
	R.serial_mesh = {wall_ms = tm / 1000.0, user_cpu_s = snappedf(c1.x - c0.x, 0.01), kernel_cpu_s = snappedf(c1.y - c0.y, 0.01)}
	R.serial_collision = {wall_ms = tc / 1000.0, user_cpu_s = snappedf(c2.x - c1.x, 0.01), kernel_cpu_s = snappedf(c2.y - c1.y, 0.01)}
	R.mem_end = PC.proc_mem()
	PC.save_json(out_path, R)
	print("PERF_A2 done -> ", out_path)
	quit()
