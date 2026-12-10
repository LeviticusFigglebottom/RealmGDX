extends SceneTree
## A/B harness (debug by ablation): one scene, one camera; each render feature is switched off on
## its own, settled, measured (GPU ms) and captured, then restored.
## Run: godot --path game --script res://tools/ablate.gd -- <out_dir> [view] [tod=H]
## Writes <out_dir>/ablate_all.png and ablate_no_<feature>.png, and prints a timing table.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://"
	var scene: Node = load("res://scenes/slice/slice.tscn").instantiate()
	root.unfocusable = true
	root.add_child(scene)
	_deafen(scene)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await create_timer(6.0).timeout
	var features: RenderFeatures = scene.atmosphere.features
	var base := await _measure(rid)
	await _shot(out.path_join("ablate_all.png"))
	var rows := PackedStringArray(["%-16s %7.2f ms" % ["all on", base]])
	for f in features.names():
		features.set_enabled(f, false)
		await create_timer(2.0).timeout
		var ms := await _measure(rid)
		await _shot(out.path_join("ablate_no_%s.png" % f))
		rows.append("%-16s %7.2f ms   (feature costs %+.2f)" % ["no " + f, ms, base - ms])
		features.set_enabled(f, true)
	print("ABLATE\n" + "\n".join(rows))
	quit()


func _measure(rid: RID) -> float:
	var total := 0.0
	for i in 60:
		await process_frame
		total += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return total / 60.0


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var cam := root.get_camera_3d()
	print("SHOT %s cam=%s fwd=%s" % [path.get_file(), cam.global_position, -cam.global_basis.z])
	root.get_texture().get_image().save_png(path)


func _deafen(n: Node) -> void:
	n.set_process_input(false)
	n.set_process_unhandled_input(false)
	n.set_process_unhandled_key_input(false)
	for c in n.get_children():
		_deafen(c)
