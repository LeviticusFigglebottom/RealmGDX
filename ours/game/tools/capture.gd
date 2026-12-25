extends SceneTree
## Off-screen capture: loads a scene, waits, saves a PNG and quits.
## Run: godot --path game --script res://tools/capture.gd -- <scene> <out.png> [seconds] [scene args: view, tod=H ...]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else str(ProjectSettings.get_setting("application/run/main_scene"))
	var out_path: String = args[1] if args.size() > 1 else "user://capture.png"
	var wait := float(args[2]) if args.size() > 2 else 2.0
	# Tool windows never take focus or input, so they can't steal keys/mouse from a game being played.
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)   # test runs stay silent; only the user's game window makes sound
	var scene: Node = load(scene_path).instantiate()
	root.add_child(scene)
	_deafen(scene)
	for a in args:  # switch=<view>: change view halfway through the wait (tests view transitions)
		if a.begins_with("switch="):
			await create_timer(wait * 0.5).timeout
			scene.set_view(StringName(a.substr(7)))
			wait *= 0.5
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(out_path)
	print("CAPTURE ", out_path, " err=", err, " fps=", Engine.get_frames_per_second())
	quit()


func _deafen(n: Node) -> void:
	n.set_process_input(false)
	n.set_process_unhandled_input(false)
	n.set_process_unhandled_key_input(false)
	for c in n.get_children():
		_deafen(c)
