extends SceneTree
## Step 4f Unified Game Launcher & DialoguePanel Raw-Key Cleanup Verification Suite.
##
## Verifies:
##   1. `launcher.tscn -- --check-boot` (both in-process & real subprocess) boots cleanly with
##      DataRoot, Chronicle, realm_voxel, InputBinder (every action of the data), ClientPrefsStore (every pref of the data),
##      and live MainMenu — 0 warnings, 0 errors, 0 leaks.
##   2. `MainMenu` -> `start_world({"scene": "inn"})` -> live `InnEvening` -> `return_to_menu()`
##      -> `MainMenu` with refreshed `.rlmsav` discovery and 0 orphan nodes / 0 leaks.
##   3. `MainMenu` -> `start_world({"scene": "hamlet"})` -> live `HamletDemo` + route resolver &
##      graceful fallback validation (`living_valley` -> `hamlet` -> `inn`), CLI flags, and save load,
##      followed by clean `return_to_menu()` with 0 orphan nodes / 0 leaks.
##   4. `DialoguePanel` responds cleanly to default and remapped `InputMap` actions
##      (`dialogue_choice_1`, `menu_back`, `dialogue_close`) with 0 raw `KEY_*` / `MOUSE_BUTTON_*`
##      matches in `game/dialogue/ui/dialogue_panel.gd` and `game/scenes/launcher.gd`.
##   5. Static hygiene across owned scripts: 0 player singletons, 0 raw RNG, 0 var_to_bytes.
##
## Run headless (run TWICE to confirm determinism & zero leaks):
##   Godot --headless --fixed-fps 60 --path game --script res://scenes/tests/test_launcher.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const DialoguePanelT := preload("res://dialogue/ui/dialogue_panel.gd")

var _passed := 0
var _failed := 0
var _tmp_dirs: Array[String] = []
var _digest: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, label: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	var suffix := (" " + str(detail)) if str(detail) != "" else ""
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, suffix])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_launcher_step4f_" + tag)
	_remove_dir_recursive(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp_dirs.append(base)
	return base


static func _remove_dir_recursive(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_remove_dir_recursive(d)
	_tmp_dirs.clear()


func _write_valid_save(dir_path: String, filename: String, label: String, serial: int, scene_name: String = "inn") -> String:
	var wdir := dir_path.path_join("world_launcher_test")
	DirAccess.make_dir_recursive_absolute(wdir)
	var save_p := wdir.path_join(filename)
	var knob_bytes := PackedByteArray([1, 0, 0, 0])
	var pslt_bytes := SaveGame.pslt_payload([0])
	var env := SaveGame.build_envelope({
		"world_seed": 42 + serial,
		"tick": 518400 * (serial + 1),
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step4f-test",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 1,
		"save_serial": serial,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": label,
		"world_id": "world-launcher-" + scene_name,
	}, [
		SaveGame.make_chunk("KNOB", knob_bytes),
		SaveGame.make_chunk("PSLT", pslt_bytes),
	])
	SaveGame.atomic_write(save_p, env["bytes"], false)
	return save_p


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== STEP 4F UNIFIED LAUNCHER & DIALOGUE INPUTMAP SUITE ===")

	await _test_check_boot_subprocess_and_inproc()
	await _test_route_resolution_and_cli_parsing()
	await _test_menu_to_inn_and_return_to_menu()
	await _test_menu_to_hamlet_and_save_routing()
	await _test_dialogue_panel_inputmap_and_remaps()
	_test_static_hygiene_and_raw_key_scan()

	_cleanup_temps()
	await _render_frames(2)

	var final_orphans := _orphan_count()
	_ok(final_orphans == 0, "Zero orphan nodes remaining at suite exit", "orphans=%d" % final_orphans)

	var digest_hex := RealmRng.hash_variant(_digest)
	print("LAUNCHER SUITE %s %d/%d" % ["PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed])
	print("DETERMINISM_DIGEST=%s" % digest_hex)
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------
# 1. launcher.tscn -- --check-boot (subprocess + in-process)
# ------------------------------------------------------------------------------

func _test_check_boot_subprocess_and_inproc() -> void:
	print("== 1. launcher.tscn -- --check-boot (subprocess + in-process diagnostics)")
	var game_dir := ProjectSettings.globalize_path("res://").simplify_path()
	var sub_out: Array = []
	var rc := OS.execute(
		OS.get_executable_path(),
		["--headless", "--path", game_dir, LAUNCHER_SCENE, "--", "--check-boot"],
		sub_out,
		true
	)
	var combined := "\n".join(sub_out)
	var has_pass_banner := combined.find("REALM_LAUNCHER_BOOT_CHECK PASS") != -1
	var has_err := combined.find("ERROR:") != -1 or combined.find("SCRIPT ERROR:") != -1
	var has_leak := combined.find("orphan") != -1 or combined.find("Leaked") != -1 or combined.find("ObjectDB instances leaked") != -1
	_ok(rc == 0 and has_pass_banner and not has_err and not has_leak,
		"Subprocess launcher.tscn -- --check-boot exits 0 with PASS banner and 0 errors/leaks",
		"rc=%d banner=%s err=%s leak=%s" % [rc, has_pass_banner, has_err, has_leak])

	# In-process check-boot with isolated temp prefs/saves dirs
	var tmp_saves := _make_temp_dir("boot_saves")
	var tmp_prefs := _make_temp_dir("boot_prefs")
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	_ok(packed != null, "launcher.tscn loads cleanly as PackedScene")
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(1)

	var report := launcher.run_boot_check()
	_ok(bool(report.get("ok", false))
		and bool(report.get("data_ok", false))
		and bool(report.get("chronicle_ok", false))
		and bool(report.get("realm_voxel_ok", false))
		and bool(report.get("input_binder_ok", false))
		and int(report.get("input_action_count", 0)) == RealmLauncher.actions_in_data() and RealmLauncher.actions_in_data() > 0
		and int(report.get("input_map_registered", 0)) == RealmLauncher.actions_in_data()
		and bool(report.get("client_prefs_ok", false))
		and int(report.get("client_prefs_count", 0)) > 0 and int(report.get("client_prefs_count", 0)) == int(RealmLauncher.prefs_in_data()["all"])
		and bool(report.get("main_menu_ok", false)),
		"In-process check-boot verifies DataRoot, Chronicle, realm_voxel, InputBinder (every action of the data), ClientPrefsStore (every pref of the data), MainMenu",
		"input=%s/%s prefs=%s menu=%s" % [
			str(report.get("input_map_registered", 0)),
			str(report.get("input_action_count", 0)),
			str(report.get("client_prefs_count", 0)),
			str(report.get("main_menu_ok", false)),
		])

	_digest["check_boot"] = {
		"ok": bool(report.get("ok", false)),
		"input_actions": int(report.get("input_action_count", 0)),
		"client_prefs": int(report.get("client_prefs_count", 0)),
		"chronicle_ok": bool(report.get("chronicle_ok", false)),
		"realm_voxel_ok": bool(report.get("realm_voxel_ok", false)),
	}

	launcher.queue_free()
	await _render_frames(3)
	_ok(_orphan_count() == 0, "Check-boot launcher teardown leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ------------------------------------------------------------------------------
# 2. Scene Route Resolution, Graceful Fallbacks & CLI Override Parsing
# ------------------------------------------------------------------------------

func _test_route_resolution_and_cli_parsing() -> void:
	print("== 2. Scene route resolution, graceful fallbacks & CLI parsing")
	var r_inn := RealmLauncher.resolve_world_route("inn")
	_ok(bool(r_inn["ok"]) and String(r_inn["scene"]) == "inn" and String(r_inn["path"]) == RealmLauncher.PATH_INN and not bool(r_inn["fallback"]),
		"Route 'inn' resolves directly to res://scenes/inn/inn_evening.tscn", r_inn)

	var r_hamlet := RealmLauncher.resolve_world_route("hamlet")
	_ok(bool(r_hamlet["ok"]) and String(r_hamlet["scene"]) == "hamlet" and String(r_hamlet["path"]) == RealmLauncher.PATH_HAMLET and not bool(r_hamlet["fallback"]),
		"Route 'hamlet' resolves directly to res://scenes/hamlet/hamlet_demo.tscn", r_hamlet)

	# When living_valley is present, 'living_valley' / default resolves directly to it
	var r_valley_present := RealmLauncher.resolve_world_route("living_valley", RealmLauncher.SCENE_VALLEY, {
		"valley": true, "hamlet": true, "inn": true,
	})
	_ok(bool(r_valley_present["ok"]) and String(r_valley_present["scene"]) == "valley"
		and String(r_valley_present["path"]) == RealmLauncher.PATH_VALLEY and not bool(r_valley_present["fallback"]),
		"Route 'living_valley' resolves to res://scenes/valley/living_valley.tscn when present", r_valley_present)

	# When living_valley is absent, falls back gracefully to hamlet, then inn
	var r_valley_fb_hamlet := RealmLauncher.resolve_world_route("living_valley", RealmLauncher.SCENE_VALLEY, {
		"valley": false, "hamlet": true, "inn": true,
	})
	_ok(bool(r_valley_fb_hamlet["ok"]) and String(r_valley_fb_hamlet["scene"]) == "hamlet" and bool(r_valley_fb_hamlet["fallback"]),
		"Absent living_valley gracefully falls back to hamlet", r_valley_fb_hamlet)

	var r_valley_fb_inn := RealmLauncher.resolve_world_route("valley", RealmLauncher.SCENE_VALLEY, {
		"valley": false, "hamlet": false, "inn": true,
	})
	_ok(bool(r_valley_fb_inn["ok"]) and String(r_valley_fb_inn["scene"]) == "inn" and bool(r_valley_fb_inn["fallback"]),
		"Absent valley+hamlet gracefully falls back to inn", r_valley_fb_inn)

	var cli_a := RealmLauncher.parse_cli_args(PackedStringArray(["--scene", "inn", "--slot", "2", "--check-boot"]))
	_ok(String(cli_a["scene"]) == "inn" and int(cli_a["slot"]) == 2 and bool(cli_a["check_boot"]),
		"CLI parser handles '--scene inn --slot 2 --check-boot'", cli_a)

	var cli_b := RealmLauncher.parse_cli_args(PackedStringArray(["--scene=valley", "--continue", "--load", "user://saves/test.rlmsav"]))
	_ok(String(cli_b["scene"]) == "valley" and bool(cli_b["continue_latest"]) and String(cli_b["load_path"]) == "user://saves/test.rlmsav",
		"CLI parser handles '--scene=valley --continue --load <path>'", cli_b)

	_digest["routing"] = {
		"inn": String(r_inn["path"]),
		"hamlet": String(r_hamlet["path"]),
		"valley_present": String(r_valley_present["path"]),
		"valley_fb_hamlet": String(r_valley_fb_hamlet["scene"]),
		"valley_fb_inn": String(r_valley_fb_inn["scene"]),
	}


# ------------------------------------------------------------------------------
# 3. MainMenu -> start_world({"scene": "inn"}) -> live InnEvening -> return_to_menu()
# ------------------------------------------------------------------------------

func _test_menu_to_inn_and_return_to_menu() -> void:
	print("== 3. MainMenu -> start_world({scene: inn}) -> live InnEvening -> return_to_menu() (0 orphans)")
	var tmp_saves := _make_temp_dir("inn_saves")
	var tmp_prefs := _make_temp_dir("inn_prefs")
	_write_valid_save(tmp_saves, "initial.rlmsav", "Before Inn", 1, "inn")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	_ok(launcher.menu_node != null and launcher.menu_node.visible and launcher.active_scene_id == "menu"
		and launcher.menu_node.discovered_saves.size() == 1,
		"Launcher boots into live MainMenu with initial .rlmsav discovered",
		"saves=%d" % (launcher.menu_node.discovered_saves.size() if launcher.menu_node != null else -1))

	var started_scenes: Array[String] = []
	var returned_scenes: Array[String] = []
	launcher.world_started.connect(func(sid: String, _w: Node, _cfg: Dictionary) -> void: started_scenes.append(sid))
	launcher.returned_to_menu.connect(func(prev: String) -> void: returned_scenes.append(prev))

	# Trigger transition via MainMenu's start_world signal!
	launcher.menu_node.start_world.emit({"scene": "inn", "slot": 0})
	await _frames(8)
	await _render_frames(2)

	var inn_node: Node = launcher.active_world
	var inn_menu_btn: Node = inn_node.menu.find_child("MainMenuButton", true, false) if (inn_node != null and inn_node.get("menu") != null) else null
	_ok(inn_node != null and is_instance_valid(inn_node)
		and launcher.active_scene_id == "inn"
		and started_scenes == ["inn"]
		and not launcher.menu_node.visible
		and inn_node.get("bubble") != null
		and inn_node.get("pc") != null
		and inn_node.get("panel") != null
		and inn_menu_btn != null,
		"MainMenu.start_world({scene: inn}) launches live InnEvening with Return-to-Menu PauseMenu button",
		"scene=%s menu_vis=%s btn=%s" % [launcher.active_scene_id, str(launcher.menu_node.visible), str(inn_menu_btn != null)])

	# Simulate opening PauseMenu (paused=true) and writing a new save while in world
	if inn_node != null and inn_node.get("menu") != null:
		inn_node.get("menu").call(&"open")
		await _render_frames(1)
	_write_valid_save(tmp_saves, "after_inn.rlmsav", "Evening Saved", 2, "inn")

	# Return to MainMenu -> must unpause, free InnEvening cleanly (0 orphans!), and refresh save list!
	var ret_res := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)

	var orphans_after_return := _orphan_count()
	_ok(bool(ret_res.get("ok", false))
		and not paused
		and launcher.active_world == null
		and launcher.active_scene_id == "menu"
		and returned_scenes == ["inn"]
		and launcher.menu_node.visible
		and launcher.menu_node.current_screen == MainMenu.SCREEN_TITLE
		and launcher.menu_node.discovered_saves.size() == 2
		and String(launcher.menu_node.latest_valid_save.get("label", "")) == "Evening Saved"
		and orphans_after_return == 0,
		"return_to_menu() cleanly tears down InnEvening (0 orphans), unpauses, and refreshes MainMenu saves",
		"saves=%d latest='%s' paused=%s orphans=%d" % [
			launcher.menu_node.discovered_saves.size(),
			String(launcher.menu_node.latest_valid_save.get("label", "")),
			str(paused),
			orphans_after_return,
		])

	_digest["inn_roundtrip"] = {
		"started": started_scenes,
		"returned": returned_scenes,
		"saves_after_return": launcher.menu_node.discovered_saves.size(),
		"latest_label": String(launcher.menu_node.latest_valid_save.get("label", "")),
		"orphans_after_return": orphans_after_return,
	}

	launcher.queue_free()
	await _render_frames(3)
	_ok(_orphan_count() == 0, "Launcher teardown after Inn roundtrip leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ------------------------------------------------------------------------------
# 4. MainMenu -> start_world({"scene": "hamlet"}) & Save Load / --continue Routing
# ------------------------------------------------------------------------------

func _test_menu_to_hamlet_and_save_routing() -> void:
	print("== 4. MainMenu -> start_world({scene: hamlet}) & --continue / --load routing")
	var tmp_saves := _make_temp_dir("hamlet_saves")
	var tmp_prefs := _make_temp_dir("hamlet_prefs")
	var valid_save := _write_valid_save(tmp_saves, "belorgard.rlmsav", "Belorgard Dawn", 5, "hamlet")
	var corrupt_save := tmp_saves.path_join("corrupt.rlmsav")
	var fa := FileAccess.open(corrupt_save, FileAccess.WRITE)
	fa.store_string("CORRUPT_HEADER_BYTES")
	fa.close()

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	# Corrupt save load must fail cleanly without leaving MainMenu
	var bad_load := launcher.load_world_from_save(corrupt_save)
	_ok(not bool(bad_load.get("ok", false)) and launcher.active_world == null and launcher.active_scene_id == "menu",
		"Corrupt .rlmsav load is cleanly refused while keeping MainMenu active", bad_load.get("code", ""))

	# MainMenu -> start_world({"scene": "hamlet"}) -> live HamletDemo
	launcher.menu_node.start_world.emit({
		"scene": "hamlet",
		"slot": 0,
		"seed": 1,
		"preset": "old_empire",
		"build_visual_meshes": false,
	})
	await _frames(4)
	await _render_frames(2)

	var hamlet_node: Node = launcher.active_world
	var hamlet_settlement_name := String(hamlet_node.get("settlement_name")) if hamlet_node != null else ""
	var hamlet_pop := (hamlet_node.get("npc_actors") as Array).size() if (hamlet_node != null and hamlet_node.get("npc_actors") is Array) else 0
	_ok(hamlet_node != null and is_instance_valid(hamlet_node)
		and launcher.active_scene_id == "hamlet"
		and hamlet_node.get("world") != null
		and hamlet_node.get("player_actor") != null
		and hamlet_node.get("player_ctrl") != null
		and hamlet_pop > 0,
		"MainMenu.start_world({scene: hamlet}) launches live HamletDemo with Chronicle residents & PlayerController",
		"settlement=%s pop=%d" % [hamlet_settlement_name, hamlet_pop])

	# Return to menu from HamletDemo -> 0 orphans!
	var ret_h := launcher.return_to_menu()
	await _render_frames(4)
	await _frames(2)
	var orphans_hamlet := _orphan_count()
	_ok(bool(ret_h.get("ok", false)) and launcher.active_world == null and launcher.active_scene_id == "menu" and orphans_hamlet == 0,
		"return_to_menu() cleanly tears down HamletDemo with 0 orphan nodes", "orphans=%d" % orphans_hamlet)

	# Valid save load routes cleanly via MainMenu.load_world signal & load_world_from_save()
	var load_events: Array[Dictionary] = []
	launcher.world_load_requested.connect(func(p: String, h: Dictionary, r: Dictionary) -> void:
		load_events.append({"path": p, "label": String(h.get("label", "")), "scene": String(r.get("scene", ""))}))
	launcher.default_world_scene = RealmLauncher.SCENE_INN
	var cont_res := launcher.menu_node.trigger_continue()
	await _frames(4)
	await _render_frames(2)
	_ok(bool(cont_res.get("ok", false))
		and load_events.size() == 1
		and String(load_events[0]["path"]) == valid_save
		and String(load_events[0]["label"]) == "Belorgard Dawn"
		and launcher.active_scene_id == "inn"
		and String(launcher.active_session_config.get("mode", "")) == "load_game",
		"MainMenu.trigger_continue() emits load_world and routes validated .rlmsav into world scene",
		load_events[0] if not load_events.is_empty() else {})

	launcher.return_to_menu()
	await _render_frames(4)

	_digest["hamlet_and_load"] = {
		"hamlet_settlement": hamlet_settlement_name,
		"hamlet_pop": hamlet_pop,
		"hamlet_orphans": orphans_hamlet,
		"loaded_label": String(load_events[0]["label"]) if not load_events.is_empty() else "",
	}

	launcher.queue_free()
	await _render_frames(3)
	_ok(_orphan_count() == 0, "Launcher teardown after Hamlet + SaveLoad leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ------------------------------------------------------------------------------
# 5. DialoguePanel InputMap Routing & Live Remap Verification
# ------------------------------------------------------------------------------

func _make_key_event(token: String, keycode_only: bool = false, physical_only: bool = false) -> InputEventKey:
	var base := InputBinder.key_token_to_event(token) as InputEventKey
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.echo = false
	if keycode_only:
		ev.keycode = base.keycode
		ev.physical_keycode = KEY_NONE
	elif physical_only:
		ev.keycode = KEY_NONE
		ev.physical_keycode = base.physical_keycode
	else:
		ev.keycode = base.keycode
		ev.physical_keycode = base.physical_keycode
	return ev


func _test_dialogue_panel_inputmap_and_remaps() -> void:
	print("== 5. DialoguePanel InputMap dispatch & remapped actions (dialogue_choice_1, menu_back)")
	var ib := InputBinder.new(true)
	ib.register_defaults_to_input_map()

	var panel: DialoguePanel = DialoguePanelT.new()
	panel.player_id = 77
	panel.bind_input(ib, 0)
	root.add_child(panel)
	await _render_frames(1)

	var picked: Array = []
	panel.choice_selected.connect(func(n: int, ch: String) -> void: picked.append([n, ch]))

	var sample_resp := {
		"npc": 42,
		"player": 77,
		"speaker": "Marta Quillfeather",
		"speaker_culture": "hearthfolk",
		"lines": [{"who": 42, "text": "What news from the road?", "kind": "greet"}],
		"menu": [
			{"id": "topic:rumours", "label": "Rumours?"},
			{"id": "topic:prices", "label": "Prices?"},
			{"id": "farewell", "label": "Farewell"},
		],
	}
	panel.show_response(sample_resp)
	await _render_frames(1)

	# 5a. Default InputMap bindings (including keycode-only synthetic event like test_ui_reskin.gd)
	panel._unhandled_input(_make_key_event("KEY_1", true, false))
	panel._unhandled_input(_make_key_event("KEY_2", false, true))
	panel._unhandled_input(_make_key_event("KEY_TAB", false, false))
	_ok(picked.size() == 3
		and picked[0] == [42, "topic:rumours"]
		and picked[1] == [42, "topic:prices"]
		and picked[2] == [42, "farewell"],
		"DialoguePanel handles default InputMap dialogue_choice_1..2 & dialogue_close (Tab)", picked)

	# 5b. Remap dialogue_choice_1 -> KEY_Z and menu_back -> KEY_BACKSPACE directly in InputMap!
	picked.clear()
	InputMap.action_erase_events(&"dialogue_choice_1")
	InputMap.action_add_event(&"dialogue_choice_1", InputBinder.key_token_to_event("KEY_Z"))
	InputMap.action_erase_events(&"menu_back")
	InputMap.action_add_event(&"menu_back", InputBinder.key_token_to_event("KEY_BACKSPACE"))
	InputMap.action_erase_events(&"dialogue_close")
	InputMap.action_erase_events(&"pause")

	# Old KEY_1 & KEY_ESCAPE must NOT fire now that InputMap actions were remapped!
	panel._unhandled_input(_make_key_event("KEY_1", false, false))
	panel._unhandled_input(_make_key_event("KEY_ESCAPE", false, false))
	_ok(picked.is_empty(), "Old unmapped KEY_1 / KEY_ESCAPE no longer fire after InputMap remap", picked)

	# Remapped KEY_Z -> dialogue_choice_1 and KEY_BACKSPACE -> menu_back MUST fire!
	panel._unhandled_input(_make_key_event("KEY_Z", false, false))
	panel._unhandled_input(_make_key_event("KEY_BACKSPACE", false, false))
	_ok(picked.size() == 2
		and picked[0] == [42, "topic:rumours"]
		and picked[1] == [42, "farewell"],
		"DialoguePanel responds cleanly to remapped InputMap dialogue_choice_1 (Z) and menu_back (Backspace)", picked)

	# When menu is empty, remapped menu_back closes the panel directly!
	panel.show_response({
		"npc": 42,
		"player": 77,
		"speaker": "Marta Quillfeather",
		"speaker_culture": "hearthfolk",
		"lines": [{"who": 42, "text": "Safe travels.", "kind": "farewell"}],
		"menu": [],
	})
	panel._unhandled_input(_make_key_event("KEY_BACKSPACE", false, false))
	_ok(not panel.visible and panel.npc == 0, "Remapped menu_back closes DialoguePanel when menu is empty")

	# Restore canonical defaults to InputMap
	ib.register_defaults_to_input_map()

	_digest["dialogue_remap"] = {
		"remapped_picks": picked,
		"closed_on_empty_menu": not panel.visible,
	}

	panel.queue_free()
	await _render_frames(2)
	_ok(_orphan_count() == 0, "DialoguePanel teardown leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ------------------------------------------------------------------------------
# 6. Static Hygiene: 0 Raw KEY_*/MOUSE_BUTTON_*, 0 Player Singletons, 0 Raw RNG
# ------------------------------------------------------------------------------

static func _strip_comments_and_strings(src: String) -> String:
	var out := ""
	var n := src.length()
	var i := 0
	while i < n:
		var ch := src.substr(i, 1)
		if ch == "#":
			while i < n and src.substr(i, 1) != "\n":
				i += 1
			continue
		if ch == "\"" or ch == "'":
			var q := ch
			out += " "
			i += 1
			while i < n:
				var c2 := src.substr(i, 1)
				if c2 == "\n":
					out += "\n"
					i += 1
					break
				if c2 == "\\" and i + 1 < n:
					i += 2
					continue
				i += 1
				if c2 == q:
					break
			continue
		out += ch
		i += 1
	return out


func _test_static_hygiene_and_raw_key_scan() -> void:
	print("== 6. Static hygiene: 0 raw KEY_*/MOUSE_BUTTON_*, 0 player singletons, 0 raw RNG")
	var re_raw_key := RegEx.new()
	re_raw_key.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var re_rng := RegEx.new()
	re_rng.compile(r"\b(randf|randi|randf_range|randi_range|randomize)\s*\(")
	var re_ser := RegEx.new()
	re_ser.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")
	var singleton_patterns: Array[String] = [
		r"static var (the_)?player ",
		r"static var (local_)?(player|controller)s?\s*[:=]",
		r"static var player_\w+",
		r"/root/(Player|player)",
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r"PlayerController\.(instance|current|singleton)",
		r'Engine\.(register|get)_singleton\(&?"Player',
	]
	var singleton_regs: Array[RegEx] = []
	for pat: String in singleton_patterns:
		var rx := RegEx.new()
		rx.compile(pat)
		singleton_regs.append(rx)

	var owned_prod: Array[String] = [
		"res://dialogue/ui/dialogue_panel.gd",
		"res://scenes/launcher.gd",
	]
	var raw_hits := 0
	var rng_hits := 0
	var ser_hits := 0
	var singleton_hits := 0

	for res_p: String in owned_prod:
		var abs_p := ProjectSettings.globalize_path(res_p)
		_ok(FileAccess.file_exists(abs_p), "Owned production file exists: %s" % res_p)
		var stripped := _strip_comments_and_strings(FileAccess.get_file_as_string(abs_p))
		for line: String in stripped.split("\n"):
			if re_raw_key.search(line) != null:
				raw_hits += 1
			if re_rng.search(line) != null:
				rng_hits += 1
			if re_ser.search(line) != null:
				ser_hits += 1
			for rx: RegEx in singleton_regs:
				if rx.search(line) != null:
					singleton_hits += 1

	_ok(raw_hits == 0, "0 raw KEY_* / MOUSE_BUTTON_* matches in dialogue_panel.gd & launcher.gd", "hits=%d" % raw_hits)
	_ok(singleton_hits == 0, "0 player singleton patterns in dialogue_panel.gd & launcher.gd", "hits=%d" % singleton_hits)
	_ok(rng_hits == 0, "0 raw RNG calls in dialogue_panel.gd & launcher.gd", "hits=%d" % rng_hits)
	_ok(ser_hits == 0, "0 var_to_bytes / store_var calls in dialogue_panel.gd & launcher.gd", "hits=%d" % ser_hits)

	_digest["hygiene"] = {
		"raw_hits": raw_hits,
		"singleton_hits": singleton_hits,
		"rng_hits": rng_hits,
		"ser_hits": ser_hits,
	}
