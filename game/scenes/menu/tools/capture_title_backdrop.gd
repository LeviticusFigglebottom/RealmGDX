extends SceneTree
## Windowed capture of the title backdrop alone (the live Belorgard green) at three points of its drift.
##   godot --path game --script res://scenes/menu/tools/capture_title_backdrop.gd -- out=<dir> [res=1920x1080]
## Prints the camera placement report and the frame time, so a bad pose or a slow frame is visible in the log.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := "user://title_backdrop"
	var res := Vector2i(1920, 1080)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("res="):
			var p := a.substr(4).split("x")
			res = Vector2i(int(p[0]), int(p[1]))
	if DisplayServer.get_name() == "headless":
		push_error("capture_title_backdrop: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(res)
	var t0 := Time.get_ticks_msec()
	var b: Control = (load("res://scenes/menu/title_backdrop.gd") as GDScript).new()
	b.name = "TitleBackdrop"
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(b)
	print("capture_title_backdrop: live=%s build_ms=%d status=%s" % [str(b.get("live")), Time.get_ticks_msec() - t0, str(b.get("status"))])
	print("capture_title_backdrop: camera=%s" % str(b.get("camera_report")))
	for i in 30:
		await process_frame
	for shot: Array in [["mid", 0.0], ["left", -11.5], ["right", 11.5]]:
		b.set("_anim_t", float(shot[1]) if float(shot[1]) >= 0.0 else 46.0 + float(shot[1]))
		for i in 6:
			await process_frame
		var f0 := Time.get_ticks_usec()
		for i in 60:
			await process_frame
		var ms := float(Time.get_ticks_usec() - f0) / 60000.0
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := "%s/backdrop_%s_%dx%d.png" % [out, String(shot[0]), res.x, res.y]
		var err := img.save_png(path)
		print("capture_title_backdrop: %s %s frame_ms=%.2f draw_calls=%d prims=%d" % ["saved" if err == OK else "FAILED", path, ms,
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))])
	b.call(&"teardown")
	b.queue_free()
	await process_frame
	quit(0)
