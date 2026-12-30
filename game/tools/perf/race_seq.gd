extends SceneTree
## Scratch: the lead's sequence with the drawing on: a new journey, 8 s, save, closed, opened again, 8 s, closed; three seeds. RACE lines tell.
func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()
func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await process_frame
func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("race")
	DirAccess.make_dir_recursive_absolute(tmp)
	for seed: int in [1, 7, 42]:
		var file := tmp.path_join("s%d.rlmsav" % seed)
		for again: bool in [false, true]:
			var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
			lv.apply_session_config({"seed": seed} if not again else {"seed": seed, "save_path": lv.get_meta(&"sp", file)})
			lv.autosave_root = tmp
			lv.prefs_dir = tmp
			lv.enable_autosave = false
			lv.quick_save_base = file
			root.add_child(lv)
			await _wait(25.0)
			print("SEQ seed ", seed, " again ", again, " visuals ", lv.world.build_visuals_enabled)
			if not again:
				print("SEQ saved ", lv.action_quick_save(), " ", lv.quick_save_path())
				if lv.quick_save_path() != file and FileAccess.file_exists(lv.quick_save_path()):
					DirAccess.copy_absolute(lv.quick_save_path(), file)
			lv.queue_free()
			for _i in 10:
				await process_frame
	print("SEQ done")
	quit(0)
