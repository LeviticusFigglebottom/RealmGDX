extends SceneTree
## Cloud T config gate: New Journey's `camera.default` ("View you begin with") is the view the walked valley opens in.
##
## Through the real launcher and MainMenu wizard (headless), the way a player begins a journey:
##   CAM01  the menu offers the row, and it starts at the view an untouched journey really opens in (over the shoulder)
##   CAM02  a journey that leaves the row alone hands the valley no camera.default (the slot's Settings view is kept)
##   CAM03  ... and the valley opens over the shoulder (LivingValley.current_camera_label, PlayerController.view)
##   CAM04  a journey whose row the player set to first person hands it to the valley ...
##   CAM05  ... and the valley opens through the player's own eyes, and the slot's Settings > Camera View says so
##   CAM06  a player whose Settings say first person, starting a journey that leaves the row alone, keeps first person
##          (JourneyKnobs.apply_player_prefs writes nothing; the planted fault below shows the check can fail)
##   CAM07  planted fault: an override under a misspelt key changes nothing (the check above is not vacuous)
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_camera.gd   (exit = failures)

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const JK := preload("res://core/journey_knobs.gd")

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _make_launcher(tag: String) -> RealmLauncher:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _free_launcher(launcher: RealmLauncher) -> void:
	if launcher == null or not is_instance_valid(launcher):
		return
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)


## One New Journey through the wizard; `rows` are the World Rules rows the player sets. Returns what the valley opened.
func _journey(tag: String, rows: Dictionary) -> Dictionary:
	var launcher := _make_launcher(tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	var out := {"offered": menu.schema_config.is_offered("camera.default"),
		"row_starts_at": String(menu.schema_config.get_value("camera.default"))}
	for k: String in rows:
		var r: Dictionary = menu.schema_config.set_knob(k, rows[k])
		if not bool(r.get("ok", false)):
			out["error"] = "set_knob %s: %s" % [k, String(r.get("error", ""))]
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		out["error"] = "watch world: " + String(booted.get("error", ""))
		await _free_launcher(launcher)
		return out
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[0] as Dictionary)["id"]) if not roster.is_empty() else 0
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bgs: Array = gen.get("backgrounds", []) as Array
	if not bgs.is_empty():
		menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
	var cfg := menu.launch_new_world()
	await _frames(4)
	var valley := launcher.active_world as LivingValley
	out["ok"] = bool(cfg.get("ok", false)) and valley != null
	out["handed"] = (cfg.get("overrides", {}) as Dictionary).get("camera.default", "<none>") if cfg.get("overrides") is Dictionary else "<none>"
	if valley != null:
		out["label"] = valley.current_camera_label()
		out["view"] = String(valley.player_ctrl.view) if valley.player_ctrl != null else ""
		out["pref"] = String(valley.prefs_store.get_pref(valley.local_slot, "camera.perspective")) if valley.prefs_store != null else ""
	await _free_launcher(launcher)
	return out


## The slot's view after a journey's overrides meet a player whose Settings already hold `settings_view`.
func _view_after(settings_view: String, ov: Dictionary) -> Dictionary:
	var store := ClientPrefsStore.new(true)
	if settings_view != "":
		store.set_pref(0, "camera.perspective", settings_view)
	var wrote := JK.apply_player_prefs(store, 0, ov)
	return {"wrote": wrote, "view": String(store.get_pref(0, "camera.perspective"))}


func _run() -> void:
	print("REALMGDX -- CONFIG LIVE: camera.default (New Journey -> the valley's starting view)")
	_tmp_root = OS.get_user_data_dir().path_join("config_live_camera_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)

	var a: Dictionary = await _journey("untouched", {})
	print("  untouched: ", a)
	var b: Dictionary = await _journey("first_person", {"camera.default": "first_person"})
	print("  first_person: ", b)

	_gate("CAM01", bool(a.get("offered", false)) and String(a.get("row_starts_at", "")) == "third_person",
		"New Journey offers 'View you begin with', starting at over the shoulder", str([a.get("offered"), a.get("row_starts_at")]))
	_gate("CAM02", bool(a.get("ok", false)) and str(a.get("handed")) == "<none>",
		"an untouched row hands the valley no camera.default", str([a.get("ok"), a.get("error", ""), a.get("handed")]))
	_gate("CAM03", String(a.get("view", "")) == "tp" and String(a.get("label", "")) == "3rd Person",
		"... and the valley opens over the shoulder", str([a.get("view"), a.get("label")]))
	_gate("CAM04", bool(b.get("ok", false)) and str(b.get("handed")) == "first_person",
		"a row set to first person is handed to the valley", str([b.get("ok"), b.get("error", ""), b.get("handed")]))
	_gate("CAM05", String(b.get("view", "")) == "fp" and String(b.get("label", "")) == "1st Person" and String(b.get("pref", "")) == "first_person",
		"... and the valley opens through the player's own eyes, and Settings > Camera View says so",
		str([b.get("view"), b.get("label"), b.get("pref")]))

	var kept := _view_after("first_person", {})
	var set_tp := _view_after("first_person", {"camera.default": "third_person"})
	_gate("CAM06", kept.wrote.is_empty() and String(kept.view) == "first_person" and String(set_tp.view) == "third_person",
		"Settings' own view stands when the row is left alone; a set row replaces it", str([kept, set_tp]))
	var fault := _view_after("", {"camera.defaults": "first_person"})
	_gate("CAM07", fault.wrote.is_empty() and String(fault.view) == "third_person",
		"planted fault: an override under a misspelt key changes nothing", str(fault))

	_rm_tree(_tmp_root)
	print("CONFIG_LIVE_CAMERA_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
