extends SceneTree
## Windowed capture of the title screen and every window it opens (title with and without a save, New Journey
## steps, Advanced tabs, Load, Settings, Credits, Co-op, Realm Tools) so each can be looked at.
##   godot --path game --script res://scenes/menu/tools/capture_title_screens.gd -- out=<dir> [res=1920x1080,2560x1080]
## Saves and prefs go to a scratch folder under `out`, never the player's own.

var _out := "user://title_screens"
var _res := Vector2i(1920, 1080)


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _set_res(res: Vector2i) -> void:
	_res = res
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(res)
	await _frames(10)


func _save(shot: String) -> void:
	await _frames(12)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [_out, shot, _res.x, _res.y]
	var err := img.save_png(path)
	print("capture_title_screens: %s %s (%s)" % ["saved" if err == OK else "FAILED", path, str(img.get_size())])


func _write_save(dir: String, file: String, label: String, tick: int, kind: int, serial: int) -> void:
	var env := SaveGame.build_envelope({
		"world_seed": 11 + serial, "tick": tick, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "capture", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": serial, "save_kind": kind,
		"label": label, "world_id": "world-capture",
	}, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
	])
	SaveGame.atomic_write(dir.path_join(file), env["bytes"], false)


func _run() -> void:
	var res_list: Array[Vector2i] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("res="):
			for s in a.substr(4).split(",", false):
				var p := s.split("x")
				res_list.append(Vector2i(int(p[0]), int(p[1])))
	if res_list.is_empty():
		res_list = [Vector2i(1920, 1080)]
	if DisplayServer.get_name() == "headless":
		push_error("capture_title_screens: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var scratch := _out.path_join("_scratch")
	var saves := scratch.path_join("saves")
	DirAccess.make_dir_recursive_absolute(saves)
	for f in DirAccess.get_files_at(saves):
		DirAccess.remove_absolute(saves.path_join(f))

	await _set_res(res_list[0])
	var menu: Control = (load("res://scenes/menu/main_menu.gd") as GDScript).new()
	menu.name = "MainMenu"
	menu.set("prefs_dir", scratch)
	menu.set("saves_root", saves)
	menu.set("auto_quit_on_exit", false)
	root.add_child(menu)
	await create_timer(2.5).timeout
	var bd: Control = menu.find_child("TitleBackdrop", true, false)
	print("capture_title_screens: backdrop live=%s status=%s camera=%s" % [str(bd.get("live")), str(bd.get("status")), str(bd.get("camera_report"))])

	for res: Vector2i in res_list:
		await _set_res(res)
		menu.call(&"show_screen", "title")
		await _save("t01_title_no_save")
		if res == res_list[0]:
			var f0 := Time.get_ticks_usec()
			await _frames(120)
			print("capture_title_screens: title frame_ms=%.2f draw_calls=%d" % [float(Time.get_ticks_usec() - f0) / 120000.0,
				int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
		menu.call(&"start_new_game_flow", 1)
		await _save("t02_journey_realm")
		menu.call(&"set_wizard_step", 4)
		await _save("t03_journey_origin")
		menu.call(&"set_wizard_step", 2)
		await _save("t04_advanced_rules")
		menu.call(&"set_wizard_step", 3)
		await _save("t05_advanced_history")
		menu.call(&"set_wizard_step", 1)
		menu.call(&"show_screen", "load_game")
		await _save("t06_load_empty")
		_write_save(saves, "auto.0.rlmsav", "Autumn at Valenford", 518400 * 3, SaveGame.SAVE_KIND_AUTO, 1)
		_write_save(saves, "manual.rlmsav", "Siege of Highgate", 518400 * 8, SaveGame.SAVE_KIND_MANUAL, 2)
		var bad := FileAccess.open(saves.path_join("corrupt.rlmsav"), FileAccess.WRITE)
		bad.store_string("not a save")
		bad.close()
		menu.call(&"refresh_save_discovery")
		await _save("t07_load_cards")
		menu.call(&"show_screen", "title")
		await _save("t08_title_with_save")
		menu.call(&"show_screen", "settings")
		var sw: Variant = menu.call(&"settings_window")
		for tab: String in ["display", "audio", "controls", "accessibility", "gameplay"]:
			if sw != null:
				sw.call(&"select_tab", tab)
			await _save("t09_settings_" + tab)
		menu.call(&"show_screen", "credits")
		await _save("t10_credits")
		menu.call(&"show_screen", "coop")
		await _save("t11_coop")
		menu.call(&"show_screen", "title")
		menu.call(&"set_realm_tools_open", true)
		await _save("t12_realm_tools")
		menu.call(&"set_realm_tools_open", false)
		menu.call(&"set_locale", "pseudo")
		await _save("t13_title_pseudo")
		menu.call(&"set_locale", "en")
		for f in DirAccess.get_files_at(saves):
			DirAccess.remove_absolute(saves.path_join(f))
		menu.call(&"refresh_save_discovery")
	menu.queue_free()
	await _frames(6)
	quit(0)
