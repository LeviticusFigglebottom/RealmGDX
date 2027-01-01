extends SceneTree
## Run inside a checkout of 66d7fd8655: two journeys of that build, saved by its own quick save: one's own hero begun as the
## menu offers it, and a noble's life. Args: -- --out=<dir>
const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	var j: Dictionary = await LJ.begin(self, "gen0101", "old_empire", 11)
	print("GEN own ", j.get("ok"), " ", j.get("error", ""))
	await _save(j["v"], out.path_join("preview-2027-01-01_own.rlmsav"))
	await LJ.finish(self, j)
	var tmp := OS.get_user_data_dir().path_join("gen0101b")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "gen0101b")
	for _i in 3:
		await process_frame
	var menu := la.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.start_watch_world(5)
	var ch: Object = menu.watch_mode.ch
	for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
		menu.spawn_picker.generate_backgrounds(ch, int(row["id"]), 0)
		for p: Dictionary in menu.spawn_picker.takeover_candidates(ch, int(row["id"]), 0):
			if String(p["role"]) == "noble" and la.active_world == null:
				menu.choose_takeover(int(p["id"]))
				menu.launch_new_world()
				for _i in 8:
					await process_frame
	print("GEN noble ", la.active_world != null)
	await _save(la.active_world as LivingValley, out.path_join("preview-2027-01-01_noble.rlmsav"))
	quit(0)

func _save(v: LivingValley, path: String) -> void:
	await create_timer(4.0).timeout
	v.enable_autosave = false
	ValleyLawLife.pass_minutes(v, 90)
	await create_timer(2.0).timeout
	v.quick_save_base = path
	var r := v.action_quick_save(true)
	print("GEN ", path.get_file(), " ", r.get("ok"), " ", r.get("error", ""), " ", v.session.journey.keys())
	var f := FileAccess.open(path + ".gz", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(v.quick_save_path()).compress(FileAccess.COMPRESSION_GZIP))
	f.close()
