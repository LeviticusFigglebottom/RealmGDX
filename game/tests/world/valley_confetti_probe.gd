extends SceneTree
## Ground-confetti dump for the voxel valley (tools/overhaul_checks/ground_confetti.py reads it).
##   godot --headless --path game --script res://tests/world/valley_confetti_probe.gd -- out=<dir> [x0=96 z0=-40 size=64]
##   ... windows=all   writes valley_highroad, valley_square, valley_deepwood and valley_falls (valley_confetti_dump.gd)
## Writes <out>/terrain/valley.rvxd in the rvxd/1 layout of tests/overhaul_checks/terrain_dump_probe.gd: the real
## terrain heights (0.25 m cells, written per 1/16 m column) and every undergrowth and ground-cover voxel of the
## window at 1/16 m, exactly where VoxelOverworld instances them. The whole basin does not fit one volume
## (8192 x 8192 columns), so this is a 64 m window; the default is the east highroad slice. Trees, buildings and
## vignette props are large connected pieces the check never counts and are not stamped.



func _initialize() -> void:
	var out := "user://overhaul_checks"
	var x0 := 96.0
	var z0 := -40.0
	var size_m := 64.0
	var target := "valley"
	var all_windows := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("x0="):
			x0 = float(a.substr(3))
		elif a.begins_with("z0="):
			z0 = float(a.substr(3))
		elif a.begins_with("size="):
			size_m = float(a.substr(5))
		elif a.begins_with("target="):
			target = a.substr(7)
		elif a == "windows=all":
			all_windows = true
	var D: GDScript = load("res://tests/world/valley_confetti_dump.gd")
	var world: Dictionary = D.call("build_world", root)
	var jobs: Array = [[target, x0, z0]]
	if all_windows:
		jobs.clear()
		for wn: String in D.get("WINDOWS"):
			var wv: Vector2 = D.get("WINDOWS")[wn]
			jobs.append(["valley_" + wn, wv.x, wv.y])
	DirAccess.make_dir_recursive_absolute(out.path_join("terrain"))
	for job: Array in jobs:
		var res: Dictionary = D.call("dump", world, float(job[1]), float(job[2]), size_m, String(job[0]))
		var f := FileAccess.open(out.path_join("terrain/%s.rvxd" % String(job[0])), FileAccess.WRITE)
		f.store_buffer((res["body"] as PackedByteArray).compress(FileAccess.COMPRESSION_GZIP))
		f.close()
		var bare: Dictionary = res["bare"]
		print("valley_confetti_probe: %s window (%.0f, %.0f) %.0f m, %s, %d instances stamped, whole-basin bumps=%d, 50 m cells=%d bare=%d least=%d %s" % [job[0], float(job[1]), float(job[2]), size_m, str(res["dims"]), int(res["stamped"]), int(res["bumps"]), int(bare["cells"]), int(bare["bare"]), int(bare["least"]), str(bare["bare_list"])])
	(world["overworld"] as Node).free()
	quit()
