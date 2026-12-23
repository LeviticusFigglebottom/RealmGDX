extends SceneTree
## What a finished house costs to read back from the disk cache, on a worker (VoxelCraftJob.pf_read), against growing it:
##   godot --headless --path game --script res://world/region/tools/pf_read_bench.gd -- [n=20]
## Reads the n largest craftpf_ files of this machine's cache, three times each; lines begin with "M".

const Job := preload("res://world/grammar/voxel_craft_job.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 20
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = a.trim_prefix("n=").to_int()
	var files: Array = []
	var sum := 0
	for f: String in DirAccess.get_files_at(Job.CACHE_DIR):
		if f.begins_with(Job.PF_PREFIX):
			var size := FileAccess.get_file_as_bytes(Job.CACHE_DIR + "/" + f).size()
			files.append([size, Job.CACHE_DIR + "/" + f])
			sum += size
	files.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	print("M finished houses on disk: %d, %.1f MB" % [files.size(), sum / 1048576.0])
	var got := {"ms": [], "mb": 0.0}
	var some: Array = files.slice(0, n)
	var id := WorkerThreadPool.add_task(func() -> void:
		for i in 3:
			for f2: Array in some:
				var t := Time.get_ticks_usec()
				var pf: Dictionary = Job.pf_read(f2[1])
				(got["ms"] as Array).append(float(Time.get_ticks_usec() - t) / 1000.0)
				if i == 0:
					for sf: Array in pf.get("surfaces", []):
						for v: Variant in (sf[0] as Array):
							if typeof(v) >= TYPE_PACKED_BYTE_ARRAY:
								got["mb"] = float(got["mb"]) + float(var_to_bytes(v).size()) / 1048576.0)
	while not WorkerThreadPool.is_task_completed(id):
		await process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	var ms: Array = got["ms"]
	ms.sort()
	if ms.is_empty():
		print("M nothing to read: start a journey once first")
	else:
		print("M the %d largest: %.1f MB in memory; a read on a worker median %.1f ms, one in ten over %.1f, worst %.1f" % [some.size(), got["mb"], ms[ms.size() / 2], ms[ms.size() * 9 / 10], ms[-1]])
	quit()
