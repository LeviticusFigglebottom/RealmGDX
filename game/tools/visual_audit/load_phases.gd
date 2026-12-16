extends SceneTree
## Scene-load phases of the living valley, headless or windowed:
##   godot [--headless] --path game --script res://tools/visual_audit/load_phases.gd
## Prints the resource load, the instantiate + _ready, the world's build stages and the overworld's stats. Run
## with REALM_NO_FIELD_CACHE=1 for a cold load (no field or building cache read or written).

func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var packed := load("res://scenes/valley/living_valley.tscn") as PackedScene
	var t1 := Time.get_ticks_msec()
	var lv := packed.instantiate()
	var t2 := Time.get_ticks_msec()
	root.add_child(lv)
	for _i in 4:
		await process_frame
	var t3 := Time.get_ticks_msec()
	print("load_phases: resource_load_ms=%d instantiate_ms=%d ready_and_4_frames_ms=%d total_ms=%d" % [t1 - t0, t2 - t1, t3 - t2, t3 - t0])
	var w: Variant = lv.get("world")
	if w != null:
		print("load_phases: world_stages ", JSON.stringify(w.get("build_timings")))
		var ow: Variant = w.get("overworld")
		if ow != null:
			var st: Dictionary = (ow as Object).get("stats")
			var keep := {}
			for k: String in st:
				if k.ends_with("_ms") or k.begins_with("t_") or k == "slow_prefabs":
					keep[k] = st[k]
			print("load_phases: overworld ", JSON.stringify(keep))
		var lb: Variant = w.get("landscape")
		if lb != null:
			var f: Variant = (lb as Object).get("voxel_field")
			if f != null:
				print("load_phases: field build_ms=%s steps=%s" % [str(f.get("build_ms")), JSON.stringify(f.get("build_steps"))])
	if lv.has_method("get_load_timings"):
		print("load_phases: lv ", JSON.stringify(lv.call("get_load_timings")))
	lv.queue_free()
	for _i in 3:
		await process_frame
	quit()
