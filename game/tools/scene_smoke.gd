extends SceneTree
## Loads each scene headless, runs a few frames, quits: catches runtime errors after refactors.
## Run: godot --headless --path game --script res://tools/scene_smoke.gd -- res://scenes/slice/slice.tscn ...
func _initialize() -> void:
	for p: String in OS.get_cmdline_user_args():
		var t := Time.get_ticks_msec()
		var s: Node = load(p).instantiate()
		root.add_child(s)
		for i in 5:
			await process_frame
		print("SMOKE ", p, " ok in ", Time.get_ticks_msec() - t, " ms")
		s.queue_free()
		await process_frame
	quit()
