extends SceneTree
## The UI track's owed windowed shots, through the real launcher (title -> New Journey -> valley):
##   - a walk of the valley's screens at 1280x720, 1920x1080, 2560x1080 and 3840x2160 (HUD, pause, three hub
##     pages, codex, notice board, atlas). A size the monitor cannot hold is shown in a
##     window of the same aspect that fits and saved scaled up to the target; the log line says which
##   - Realm Tools with the locale button in English and pseudo (the live stand-in for the language pill)
##   - the realm travel signpost, the season almanac open, the pause menu in the real dungeon (entered through
##     the scene, nothing forced on the menu), and the developer worldline key with and without `--dev-shortcuts`
##   godot --path game --script res://tools/visual_audit/ui_owed_shots.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> [--dev-shortcuts] [walk=0]
## Saves and prefs go to the folders given, never the player's own. Nothing is staged: every shot is the scene
## a new journey gives, with a window opened by the call its key makes.

const WALK_RES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(3840, 2160)]
const WALK_HUB: Array[String] = ["journal", "market", "crafting"]

var _out := "user://ui_owed"
var _res := Vector2i(1920, 1080)
var _walk := true
var _lv: Node
var _report: Array = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a == "walk=0":
			_walk = false
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _note(what: String, ok: bool, how: String) -> void:
	_report.append({"what": what, "ok": ok, "how": how})
	print("ui_owed_shots: [%s] %s - %s" % ["ok" if ok else "FAIL", what, how])


## The window takes the target size when the monitor can hold it; otherwise the largest size of the same aspect
## that fits. The project stretches canvas_items / keep_height, so the layout is the target's either way.
func _set_res(res: Vector2i) -> void:
	_res = res
	var screen := DisplayServer.screen_get_size()
	var win := res
	if res.x > screen.x or res.y > screen.y:
		var k := minf(float(screen.x) / float(res.x), float(screen.y) / float(res.y))
		win = Vector2i(int(floor(res.x * k)), int(floor(res.y * k)))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(win)
	await _frames(10)


func _save(shot: String) -> void:
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	await _frames(10)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var native := img.get_size()
	if native != _res:
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	var path := "%s/%s_%dx%d.png" % [_out, shot, _res.x, _res.y]
	var err := img.save_png(path)
	print("ui_owed_shots: %s %s (rendered %dx%d, draw_calls=%d)" % ["saved" if err == OK else "FAILED", path, native.x, native.y,
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])


func _find(pred: Callable, n: Node = null) -> Node:
	if n == null:
		n = root
	if pred.call(n):
		return n
	for c in n.get_children():
		var r := _find(pred, c)
		if r != null:
			return r
	return null


func _close_all() -> void:
	var pm: Variant = _lv.get("pause_menu")
	if pm != null and bool(pm.get("visible")):
		pm.call("close", false)
	var orch: Variant = _lv.get("hud_orchestrator")
	if orch != null:
		orch.call("close_screens")
	for m: String in ["action_close_codex", "action_close_notice_board", "action_close_atlas", "action_close_activity_station"]:
		if _lv.has_method(m):
			_lv.call(m)
	var hud: Variant = _lv.get("hud")
	if hud != null and bool(hud.call("is_any_overlay_open")):
		hud.call("close_all_overlays")
	await _frames(6)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("ui_owed_shots: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	await _set_res(Vector2i(1920, 1080))
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await _seconds(4.0)
	var menu := _find(func(n: Node) -> bool: return n.has_method("launch_new_world") and n.has_method("show_screen"))
	if menu == null:
		_note("launcher shows the title", false, "no MainMenu")
		_finish()
		return
	# The language toggle: the live game has no separate language pill; the menu's locale button sits in Realm
	# Tools. Shot open, in English and in the +35% pseudo locale (the title's own words grow with it).
	menu.call("set_realm_tools_open", true)
	await _seconds(0.5)
	await _save("l01_realm_tools_en")
	var lr: Dictionary = menu.call("toggle_locale")
	await _seconds(0.5)
	var audit: Dictionary = menu.call("audit_l10n_layout")
	_note("locale toggle to pseudo", bool(lr.get("ok", false)), "toggle_locale -> %s; audit_l10n_layout -> %s" % [str(lr).left(120), str(audit).left(300)])
	await _save("l02_realm_tools_pseudo")
	menu.call("toggle_locale")
	menu.call("set_realm_tools_open", false)
	await _seconds(0.3)
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	menu.call("launch_new_world")
	await _seconds(9.0)
	_lv = _find(func(n: Node) -> bool: return n.has_method("action_open_realm_hub") and n.has_method("action_quick_save"))
	if _lv == null:
		_note("title -> new journey -> valley", false, "no valley")
		_finish()
		return
	(_lv.get("player_ctrl") as Object).set("input_enabled", false)
	var dev := OS.get_cmdline_user_args().has("--dev-shortcuts")
	var tag := "dev" if dev else "nodev"

	if _walk:
		for res: Vector2i in WALK_RES:
			await _set_res(res)
			await _close_all()
			await _save("w01_hud")
			(_lv.get("pause_menu") as Object).call("open")
			await _seconds(0.5)
			await _save("w02_pause")
			await _close_all()
			for scr: String in WALK_HUB:
				_lv.call("action_open_realm_hub", StringName(scr))
				await _seconds(0.5)
				await _save("w03_hub_" + scr)
			await _close_all()
			for part: Array in [["w04_codex", "action_open_codex"], ["w05_notice_board", "action_open_notice_board"], ["w06_atlas", "action_open_atlas"]]:
				_lv.call(String(part[1]))
				await _seconds(0.6)
				await _save(String(part[0]))
				await _close_all()
		await _set_res(Vector2i(1920, 1080))

	# The realm travel signpost, opened as its key opens it.
	await _close_all()
	var sp: Variant = launcher.call("get_realm_travel_signpost")
	if sp != null:
		var r: Dictionary = sp.call("open_overlay")
		await _seconds(0.6)
		var lay: Dictionary = sp.call("validate_layout")
		_note("signpost opens", bool(sp.call("is_overlay_open")), "open_overlay -> %s; validate_layout -> %s" % [str(r).left(160), str(lay).left(300)])
		await _save("s01_signpost")
		sp.call("close_overlay")
		await _frames(6)
	else:
		_note("signpost opens", false, "launcher has no signpost in this scene")

	# The season almanac, opened.
	var orch: Variant = _lv.get("hud_orchestrator")
	var cal: Variant = orch.get("calendar_season_hud") if orch != null else null
	if cal != null:
		cal.call("set_almanac_expanded", true)
		await _seconds(0.5)
		await _save("s02_almanac")
		cal.call("set_almanac_expanded", false)
		_note("almanac opens", true, "calendar_season_hud.set_almanac_expanded(true)")
	else:
		_note("almanac opens", false, "no calendar_season_hud")

	# The worldline key: the player's Worldline page (WS4 `open_worldline`, F8) for everyone; with --dev-shortcuts in a
	# debug build the same key opens the developer divergence viewer instead.
	var ev := InputEventAction.new()
	ev.action = &"debug_worldline" if dev else &"open_worldline"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _seconds(0.8)
	var hud: Variant = _lv.get("hud")
	var wl_open := bool(hud.call("is_any_overlay_open"))
	_note("worldline key (%s)" % tag, wl_open, "action %s exists=%s, a window opened=%s" % [String(ev.action), str(InputMap.has_action(ev.action)), str(wl_open)])
	await _save("s03_worldline_" + tag)
	await _close_all()

	# Pause in the real dungeon: the scene takes the player in, then the pause key's call opens the menu.
	_lv.call("action_toggle_dungeon")
	await _seconds(3.0)
	var pm: Variant = _lv.get("pause_menu")
	pm.call("open")
	await _seconds(0.6)
	_note("pause in the dungeon is the dark arch", bool(pm.get("dark_place")), "scene _in_dungeon=%s, pause_menu.dark_place=%s (set by open(), not by the tool)" % [str(_lv.get("_in_dungeon")), str(pm.get("dark_place"))])
	await _save("s04_dungeon_pause")
	await _close_all()
	await _save("s05_dungeon_hud")
	_lv.call("action_toggle_dungeon")
	await _seconds(1.0)
	_finish()


func _finish() -> void:
	var f := FileAccess.open("%s/ui_owed_%s.json" % [_out, "dev" if OS.get_cmdline_user_args().has("--dev-shortcuts") else "nodev"], FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()
	quit(0)
