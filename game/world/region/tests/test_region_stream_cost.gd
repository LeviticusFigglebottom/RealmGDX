extends SceneTree
## What streaming the paged valley costs the main thread and video memory (docs/slice/b1/STREAMING.md), headless,
## with visuals on:
##   the pager's main-thread time in every frame (RegionPager.frame_us: all of its _process) during the cold load at
##     the crossroads and a ride east to west along the highroad's line at 33 m/s: worst and 99th percentile, and the
##     worst single step by name;
##   the vertex, index and instance buffers of the live scene (tools/perf/vram_count.gd) by category: with no block
##     live, at the crossroads, and the worst seen on the ride; the region's share against its budget.
## godot --headless --path game --script res://world/region/tests/test_region_stream_cost.gd [-- speed=33] [own=0: the steps share one clock with the looking round, as before]

const VC := preload("res://tools/perf/vram_count.gd")
const BUDGET_GB := 0.8                   # buffers the region may add over Belorgard alone, at the most on a ride (STREAMING.md)
const FRAME_MS := 5.0                    # the pager's frame budget (1 ms), one step's overrun (under 2 ms 99 times in 100)
                                         # and the scheduler on this shared 4-core box, 99th percentile (runs: 3.0 to 5.7 ms
                                         # at load averages 4 to 6; STREAMING.md)
const WORST_MS := 35.0                   # the worst frame headless on this shared box (the PC's budget: no frame over 100 ms
                                         # in all; the pager's own part of it is this)
const STEP_SAMPLES := 200                # a kind of step rarer than this has no meaningful 99th percentile (it is its worst)

var fails := 0
var passes := 0


class ErrCount extends Logger:
	var n := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		n += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[mini(int(float(s.size()) * q), s.size() - 1)]


static func _table(r: Dictionary) -> String:
	var parts: Array[String] = []
	for c: String in VC.CATS:
		if int(r["by_cat"][c]) > 0:
			parts.append("%s %s" % [c, VC.mb(int(r["by_cat"][c]))])
	return "total %s (region %s, Belorgard %s): %s" % [VC.mb(int(r["total"])), VC.mb(int(r["region"])), VC.mb(int(r["by_cat"]["belorgard"])), ", ".join(parts)]


func _run() -> void:
	var speed := 33.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("speed="):
			speed = maxf(a.get_slice("=", 1).to_float(), 1.0)
	var counter := ErrCount.new()
	OS.add_logger(counter)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	if rg == null:
		_ok(false, "region opened")
		quit(1)
		return
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var t0 := Time.get_ticks_msec()
	while (not rg.far_ready() or not rg.far_sites_ready()) and Time.get_ticks_msec() - t0 < 300000:
		await process_frame
	for _k in 5:
		await process_frame
	var m0 := VC.measure(vw, rg)
	print("     no block live: " + _table(m0))
	# ---- the cold load at the crossroads
	var frames := PackedFloat32Array()
	rg.stats["commit_us_max"] = 0
	rg.steps_own_share = not "own=0" in OS.get_cmdline_user_args()
	at[0] = Vector3(0.0, 5.0, 0.0)
	t0 = Time.get_ticks_msec()
	var settled := -1
	while Time.get_ticks_msec() - t0 < 300000:
		await process_frame
		frames.append(rg.frame_us / 1000.0)
		if settled < 0 and _settled(rg, at[0]) and rg._commit.is_empty() and rg._misc_steps.is_empty():
			settled = frames.size()
		if settled >= 0 and frames.size() > settled + 30:
			break
	var load_worst := _pct(frames, 1.0)
	var load_p99 := _pct(frames, 0.99)
	print("     cold load at the crossroads: %d blocks live in %d ms over %d frames; the pager's main-thread time a frame: worst %.2f ms, 99th percentile %.2f ms, median %.2f ms; worst step %d us (%s); over budget: %s" % [
		int(rg.stats["blocks_live"]), Time.get_ticks_msec() - t0, frames.size(), load_worst, load_p99, _pct(frames, 0.5), int(rg.stats["commit_us_max"]), rg.stats["step_max"], str(rg.stats.get("over", {}))])
	var m1 := VC.measure(vw, rg)
	var per_block := float(m1["region"] - m0["region"]) / maxf(float(rg.stats["blocks_live"]), 1.0)
	print("     at the crossroads: " + _table(m1))
	var vs: Dictionary = m1["verts"]
	var per_v: Array[String] = []
	for c: String in vs:
		if int(vs[c]) > 0:
			per_v.append("%s %d vertices (%.1f bytes each, indices included)" % [c, int(vs[c]), float(m1["by_cat"][c]) / float(vs[c])])
	print("     mesh vertices there: " + ", ".join(per_v))
	print("     a live block adds %s on average here" % VC.mb(int(per_block)))
	var step_load := int(rg.stats["commit_us_max"])
	var step_load_name := str(rg.stats["step_max"])
	# ---- east to west
	var ext := rg.design.playable()
	var a := Vector3(ext.end.x - 12.0, 5.0, 0.0)
	var b := Vector3(ext.position.x + 12.0, 5.0, 40.0)
	at[0] = a
	t0 = Time.get_ticks_msec()
	while not _settled(rg, a) and Time.get_ticks_msec() - t0 < 300000:
		await process_frame
	rg.stats["commit_us_max"] = 0
	var ride := PackedFloat32Array()
	var worst := m1
	var worst_at := Vector3.ZERO
	var last_m := 0
	t0 = Time.get_ticks_msec()
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	while true:
		var gone := float(Time.get_ticks_msec() - t0) / 1000.0 * speed
		if gone >= length:
			break
		at[0] = a + dir * gone
		await process_frame
		ride.append(rg.frame_us / 1000.0)
		if Time.get_ticks_msec() - last_m > 1500:
			last_m = Time.get_ticks_msec()
			var m := VC.measure(vw, rg)
			if int(m["region"]) > int(worst["region"]):
				worst = m
				worst_at = at[0]
	print("     ride east to west (%.0f m at %.0f m/s, %d frames): the pager's main-thread time a frame: worst %.2f ms, 99th percentile %.2f ms, median %.2f ms; worst step %d us (%s); over budget: %s" % [
		length, speed, ride.size(), _pct(ride, 1.0), _pct(ride, 0.99), _pct(ride, 0.5), int(rg.stats["commit_us_max"]), rg.stats["step_max"], str(rg.stats.get("over", {}))])
	print("     the most the region held on the ride, at (%.0f, %.0f): %s" % [worst_at.x, worst_at.z, _table(worst)])
	# The site prefabs' own meshes stay on the card while the world lives, drawn or not (the tree walk sees them only
	# under a live site): count them all here once.
	var kit_bytes := 0
	for pf: Dictionary in rg.sites_kit._prefabs.values():
		if pf.get("mesh") != null:
			kit_bytes += VC.mesh_bytes(pf["mesh"])
	print("     site prefabs held by the pager (all of them, drawn or not): %s" % VC.mb(kit_bytes))
	var surf_bytes := 0
	for key: String in rg.sites_kit._surfs:
		for sf: Array in rg.sites_kit._surfs[key]:
			if sf[0] is Dictionary:
				var raw: Dictionary = (sf[0] as Dictionary)["raw"]
				surf_bytes += (raw["vertex_data"] as PackedByteArray).size() + (raw.get("attribute_data", PackedByteArray()) as PackedByteArray).size() + (raw.get("index_data", PackedByteArray()) as PackedByteArray).size()
			else:
				var sa: Array = sf[0]           # as kept in memory: normals 12 bytes, colours 16
				surf_bytes += int(RegionPager.arrays_bytes(sa)) + (sa[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() * 8
				if sa[Mesh.ARRAY_COLOR] != null:
					surf_bytes += (sa[Mesh.ARRAY_COLOR] as PackedColorArray).size() * 12
	print("     the prefabs' surfaces kept in system memory for merging and stand-ins: %s (%d prefabs); Godot's static memory in all %s" % [VC.mb(surf_bytes), rg.sites_kit._surfs.size(), VC.mb(OS.get_static_memory_usage())])
	var bb: Dictionary = worst["by_block"]
	var big := 0
	for k: String in bb:
		big = maxi(big, int(bb[k]))
	print("     %d blocks live there; the largest block %s" % [bb.size(), VC.mb(big)])
	_ok(load_p99 <= FRAME_MS and _pct(ride, 0.99) <= FRAME_MS, "the pager's main-thread time a frame, 99th percentile: %.2f ms at the cold load, %.2f ms on the ride (budget %.1f ms)" % [load_p99, _pct(ride, 0.99), FRAME_MS])
	var slow := 0
	for fm in ride:
		slow += 1 if fm > 8.0 else 0
	for fm2 in frames:
		slow += 1 if fm2 > 8.0 else 0
	print("     frames over 8 ms: %d of %d (load average %s: the box is shared, and a thread put aside by the scheduler shows here as a slow frame of whatever step it was in)" % [slow, ride.size() + frames.size(), _loadavg()])
	_ok(load_worst <= WORST_MS and _pct(ride, 1.0) <= WORST_MS, "the pager's worst main-thread time in one frame: %.2f ms at the cold load, %.2f ms on the ride (budget %.0f ms headless)" % [load_worst, _pct(ride, 1.0), WORST_MS])
	# Each step's 99th percentile (the worst single ones on this shared 4-core box include the scheduler's).
	var lines: Array[String] = []
	var worst_p99 := 0
	var worst_p99_name := ""
	var per: Dictionary = rg.stats.get("steps", {})
	for nm: String in per:
		var rec: Array = per[nm]
		var hist: PackedInt32Array = rec[3]
		var need := int(ceil(float(rec[0]) * 0.99))
		var acc := 0
		var p99 := 0
		for k in hist.size():
			acc += hist[k]
			if acc >= need:
				p99 = (k + 1) * 250
				break
		if p99 > worst_p99 and int(rec[0]) >= STEP_SAMPLES:
			worst_p99 = p99
			worst_p99_name = nm
		lines.append("%s %d steps, 99 %% under %d us, worst %d us, mean %d us" % [nm, int(rec[0]), p99, int(rec[1]), int(rec[2]) / maxi(int(rec[0]), 1)])
	lines.sort()
	print("     frames with steps to do %d, in %d of them the looking round had used the budget up before the first (steps_own_share %s)" % [rg.stats.get("starved", [0, 0])[0], rg.stats.get("starved", [0, 0])[1], rg.steps_own_share])
	print("     steps, the whole run: " + "; ".join(lines))
	_ok(worst_p99 <= 2000, "every kind of step (seen %d times or more) stays under about 2 ms headless 99 times in 100 (the slowest: %s under %d us); the single worst steps %d us %s at the load, %d us %s on the ride" % [STEP_SAMPLES, worst_p99_name, worst_p99, step_load, step_load_name, int(rg.stats["commit_us_max"]), rg.stats["step_max"]])
	# Per part, a live site draws its prefabs' shared meshes (counted whole in kit_bytes); merged, each site's own.
	var region_most := int(worst["region"]) - (0 if rg.merge_sites else int(worst["by_cat"]["sites"])) + kit_bytes
	_ok(float(region_most) <= BUDGET_GB * 1073741824.0, "the region's buffers stay within %.1f GB over Belorgard's: at most %s on the ride, its site prefabs counted whole (Belorgard's own %s)" % [BUDGET_GB, VC.mb(region_most), VC.mb(int(worst["by_cat"]["belorgard"]))])
	at[0] = Vector3(1.0e6, 5, 0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and rg._all_blocks.any(func(bk: RegionPager.Block) -> bool: return bk.state != RegionPager.IDLE):
		await process_frame
	vw.queue_free()
	await process_frame
	await process_frame
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("REGION STREAM COST: %s (%d checks)" % ["PASS" if fails == 0 else "%d FAILED" % fails, passes + fails])
	quit(0 if fails == 0 else 1)


static func _loadavg() -> String:
	var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
	if f == null:
		return "unknown"
	var l := f.get_line()
	return "%s %s %s" % [l.get_slice(" ", 0), l.get_slice(" ", 1), l.get_slice(" ", 2)]


func _settled(rg: RegionPager, p: Vector3) -> bool:
	for bk in rg._all_blocks:
		if RegionGrid.rect_distance(bk.rect, p.x, p.z) < rg.load_m and bk.state != RegionPager.LIVE:
			return false
	return true
