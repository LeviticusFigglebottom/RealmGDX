extends SceneTree
## Scene-load phases of the living valley, headless or windowed:
##   godot [--headless] --path game --script res://tools/visual_audit/load_phases.gd [-- boot=0]
## Prints the resource load, the instantiate + _ready, the world's build stages and the overworld's stats. Run
## with REALM_NO_FIELD_CACHE=1 for a cold load (no field or building cache read or written).
## boot=1 (default) first loads the launcher scene, as the game does before the title shows, so resource_load_ms is
## what loading the valley adds after the title (the scripts the launcher already compiled are not counted twice);
## boot_compile_ms is that launcher load. boot=0 measures the valley load from an empty script cache.

func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var boot := true
	for a in OS.get_cmdline_user_args():
		if a == "boot=0":
			boot = false
	if boot:
		var tb := Time.get_ticks_msec()
		var _launcher_scene = load("res://scenes/launcher.tscn")
		print("load_phases: boot_compile_ms=%d (launcher scene, before the title)" % (Time.get_ticks_msec() - tb))
	LoadTrace.reset()
	var t0 := Time.get_ticks_msec()
	var packed := load("res://scenes/valley/living_valley.tscn") as PackedScene
	var t1 := Time.get_ticks_msec()
	var lv := packed.instantiate()
	var t2 := Time.get_ticks_msec()
	root.add_child(lv)
	var t_ready := Time.get_ticks_msec()
	var frames: Array[int] = []
	for _i in 4:
		var tf := Time.get_ticks_msec()
		await process_frame
		frames.append(Time.get_ticks_msec() - tf)
	var t3 := Time.get_ticks_msec()
	print("load_phases: add_child_ready_ms=%d first_4_frames_ms=%s" % [t_ready - t2, str(frames)])
	print("load_phases: resource_load_ms=%d instantiate_ms=%d ready_and_4_frames_ms=%d total_ms=%d" % [t1 - t0, t2 - t1, t3 - t2, t3 - t0])
	var w: Variant = lv.get("world")
	if w != null:
		print("load_phases: world_stages ", JSON.stringify(w.get("build_timings")))
		var ow: Variant = w.get("overworld")
		if ow != null:
			var st: Dictionary = (ow as Object).get("stats")
			var keep := {}
			for k: String in st:
				if k.ends_with("_ms") or k.begins_with("t_") or k.begins_with("terrain_") or k == "ring_verts" or k == "slow_prefabs" or k == "craft_cache":
					keep[k] = st[k]
			print("load_phases: overworld ", JSON.stringify(keep))
		var lb: Variant = w.get("landscape")
		if lb != null:
			var f: Variant = (lb as Object).get("voxel_field")
			if f != null:
				print("load_phases: field build_ms=%s steps=%s" % [str(f.get("build_ms")), JSON.stringify(f.get("build_steps"))])
	if lv.has_method("get_load_timings"):
		print("load_phases: lv ", JSON.stringify(lv.call("get_load_timings")))
	print("load_phases: trace ", JSON.stringify(LoadTrace.snapshot()))
	lv.queue_free()
	for _i in 3:
		await process_frame
	quit()
