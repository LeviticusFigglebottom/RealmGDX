extends RefCounted
## Shared helpers for the M0 perf spikes (headless). Times are microseconds from Time.get_ticks_usec().


static func stats(us: Array) -> Dictionary:
	## Summary of a list of microsecond samples, reported in milliseconds.
	if us.is_empty():
		return {n = 0}
	var a := us.duplicate()
	a.sort()
	var n := a.size()
	var tot := 0.0
	for v in a:
		tot += float(v)
	return {
		n = n,
		min_ms = snappedf(a[0] / 1000.0, 0.001),
		median_ms = snappedf(_q(a, 0.5) / 1000.0, 0.001),
		p95_ms = snappedf(_q(a, 0.95) / 1000.0, 0.001),
		max_ms = snappedf(a[n - 1] / 1000.0, 0.001),
		mean_ms = snappedf(tot / n / 1000.0, 0.001),
		total_ms = snappedf(tot / 1000.0, 0.001),
	}


static func _q(sorted: Array, q: float) -> float:
	# Nearest-rank percentile (p95 of 5 samples = the max).
	var k := clampi(int(ceil(q * sorted.size())) - 1, 0, sorted.size() - 1)
	return float(sorted[k])


static func proc_mem() -> Dictionary:
	## Process working set and private bytes (MiB), read from outside via PowerShell: the extension's
	## voxel storage is std::vector (CRT heap), which OS.get_static_memory_usage() does not see.
	var out := []
	var cmd := "$p = Get-Process -Id %d; '{0} {1}' -f $p.WorkingSet64, $p.PrivateMemorySize64" % OS.get_process_id()
	OS.execute("powershell", ["-NoProfile", "-Command", cmd], out)
	var parts := str(out[0]).strip_edges().split(" ") if out.size() > 0 else PackedStringArray()
	if parts.size() < 2:
		return {}
	return {working_set_mib = snappedf(int(parts[0]) / 1048576.0, 0.1), private_mib = snappedf(int(parts[1]) / 1048576.0, 0.1),
		godot_static_mib = snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)}


static func save_json(path: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "  ", false))
	f.close()
