extends SceneTree
## P4 ui lane frames (docs/prod/ui/README.md): every menu and HUD state of the real game, windowed, through the
## real launcher (title -> New Journey -> the valley -> the Sunken Flagon's door -> the inn at dusk).
##   godot --path game --script res://tools/visual_audit/prod_ui_frames.gd -- out=<dir> [res=2000x840,1920x1080]
##         [sets=title,valley,inn]
## Shots are `<set>_<shot>_<W>x<H>.png`. Each resolution is a real window of that size (the project stretches
## canvas_items / keep_height, so the canvas is 900 units tall and its width follows the aspect).
## `report.json` in the out dir lists every shot and the HUD layout audit (HudLayout.audit_canvas) per HUD state:
## the number of overlapping pairs between regions that are showing, which must be 0.
## Saves and prefs go to a temporary folder, never the player's own. Nothing is staged: each window is opened by
## the call its key makes; the onboarding card is the scene's own (only the automated-run suppression is lifted,
## which a player never has).

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const HudLayoutT := preload("res://ui/kit/hud_layout.gd")
const InnEveningT := preload("res://scenes/inn/inn_evening.gd")

const DEFAULT_RES: Array[Vector2i] = [Vector2i(2000, 840), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1600, 900)]

var _out := "user://prod_ui_frames"
var _res_list: Array[Vector2i] = []
var _sets: PackedStringArray = ["title", "valley", "inn"]
var _res := Vector2i(1920, 1080)
var _report: Array = []
var _launcher: Node = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("res="):
			for part: String in a.substr(4).split(",", false):
				var wh := part.split("x")
				if wh.size() == 2:
					_res_list.append(Vector2i(int(wh[0]), int(wh[1])))
		elif a.begins_with("sets="):
			_sets = a.substr(5).split(",", false)
	if _res_list.is_empty():
		_res_list = DEFAULT_RES.duplicate()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _set_res(res: Vector2i) -> void:
	_res = res
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(res)
	await _frames(12)


func _save(set_name: String, shot: String, audit: bool = false) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var native := img.get_size()
	var path := "%s/%s_%s_%dx%d.png" % [_out, set_name, shot, _res.x, _res.y]
	var err := img.save_png(path)
	var row := {"shot": "%s_%s" % [set_name, shot], "res": "%dx%d" % [_res.x, _res.y], "file": path, "saved": err == OK,
		"rendered": "%dx%d" % [native.x, native.y]}
	if audit:
		var au: Dictionary = HudLayoutT.audit_canvas(root)
		row["audit"] = au
		print("prod_ui_frames: audit %s %s -> overlaps=%d regions=%s" % [row.shot, row.res, int(au.get("overlaps", -1)),
			str(au.get("showing", []))])
		for o: Variant in au.get("pairs", []):
			print("    overlap: ", o)
		var strip := _find(func(n: Node) -> bool: return n is CaptionStrip and (n as CanvasItem).is_visible_in_tree())
		if strip != null:
			var recs: Variant = strip.get("_active_captions")
			print("    captions: ", (strip as CaptionStrip).active_caption_texts(), " recs=", str(recs).left(600))
	_report.append(row)
	print("prod_ui_frames: %s %s" % ["saved" if err == OK else "FAILED", path])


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


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(4)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("prod_ui_frames: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var tmp := OS.get_user_data_dir().path_join("prod_ui_frames_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	await _set_res(_res_list[0])
	_launcher = DoorTest.make_launcher(self, tmp, "frames")
	await _seconds(2.0)
	var menu: Node = _launcher.get("menu_node")
	if menu == null:
		_finish("no title menu")
		return
	if "title" in _sets:
		await _title_set(menu)
	if not ("valley" in _sets or "inn" in _sets):
		_finish("")
		return
	menu.call("show_screen", "title")
	var j: Dictionary = DoorTest.wizard_journey(_launcher, "old_empire", 11, 0, "market_craft")
	await _seconds(6.0)
	var v: Node = _launcher.get("active_world")
	if v == null or not v.has_method("action_open_realm_hub"):
		_finish("New Journey failed: %s" % String(j.get("error", "")))
		return
	if "valley" in _sets:
		await _valley_set(v)
	if "inn" in _sets:
		await _inn_set(v)
	_finish("")


func _title_set(menu: Node) -> void:
	for res: Vector2i in _res_list:
		await _set_res(res)
		menu.call("show_screen", "title")
		await _seconds(0.8)
		await _save("title", "01_title")
		menu.call("show_screen", "load_game")
		await _seconds(0.5)
		await _save("title", "02_load")
		menu.call("show_screen", "settings")
		await _seconds(0.4)
		for tab: String in ["display", "audio", "controls", "accessibility", "gameplay"]:
			menu.call("select_settings_tab", tab)
			await _seconds(0.3)
			await _save("title", "03_settings_" + tab)
		menu.call("show_screen", "credits")
		await _seconds(0.4)
		await _save("title", "04_credits")
		menu.call("start_new_game_flow", 1)
		await _seconds(0.6)
		await _save("title", "05_new_journey")
		menu.call("show_screen", "title")
		await _seconds(0.3)


func _close_valley(v: Node) -> void:
	var pm: Variant = v.get("pause_menu")
	if pm != null and bool(pm.get("visible")):
		pm.call("close", false)
	var orch: Variant = v.get("hud_orchestrator")
	if orch != null:
		orch.call("close_screens")
	for m: String in ["action_close_codex", "action_close_notice_board", "action_close_atlas", "action_close_activity_station"]:
		if v.has_method(m):
			v.call(m)
	var hud: Variant = v.get("hud")
	if hud != null and bool(hud.call("is_any_overlay_open")):
		hud.call("close_all_overlays")
	await _frames(6)


func _valley_set(v: Node) -> void:
	(v.get("player_ctrl") as Object).set("input_enabled", false)
	var orch: Variant = v.get("hud_orchestrator")
	for res: Vector2i in _res_list:
		await _set_res(res)
		await _close_valley(v)
		await _seconds(0.5)
		await _save("valley", "01_hud", true)
		if orch != null and orch.get("onboarding_overlay") != null:
			var ov: Object = orch.get("onboarding_overlay")
			ov.call("set_suppressed_reason", &"automated_test", false)
			ov.call("set_suppressed_reason", &"live_clean_start", false)
		await _press(&"toggle_help")
		await _seconds(0.4)
		await _save("valley", "02_help_open", true)
		await _press(&"toggle_help")
		var pm: Object = v.get("pause_menu")
		pm.call("open")
		await _seconds(0.5)
		await _save("valley", "03_pause")
		if pm.has_method("settings_window") and pm.call("settings_window") != null:
			var sw: Object = pm.call("settings_window")
			if sw.has_method("open"):
				sw.call("open")
			for tab: String in ["display", "controls"]:
				if sw.has_method("select_tab"):
					sw.call("select_tab", tab)
				await _seconds(0.3)
				await _save("valley", "04_settings_" + tab)
		await _close_valley(v)
		for scr: String in ["journal", "inventory", "map", "character"]:
			v.call("action_open_realm_hub", StringName(scr))
			await _seconds(0.5)
			await _save("valley", "05_hub_" + scr)
		await _close_valley(v)
		# WS3 S09 talk panel: takes the layout's dialogue region; help, prompt and onboarding stand aside.
		if v.has_method("overhaul_probe_open") and bool(v.call("overhaul_probe_open", "talk")):
			await _seconds(0.6)
			await _save("valley", "06_talk", true)
			_audit_talk(v)
			v.call("overhaul_probe_close", "talk")
			await _seconds(0.3)
		else:
			print("PROD_UI talk: could not open")
		# P3 combat feel in the HUD: a locked target with its poise, and the hero's stamina running low.
		var vh: Object = v.get("hud")
		if vh != null:
			vh.call("set_lock_target", true, "Bandit Cleaver", 0.62, 0.28, "Locked")
			var pa: Object = v.get("player_actor")
			var st0 := float(pa.get("vitals").get("stamina")) if pa != null else 0.0
			if pa != null:
				pa.get("vitals").set("stamina", float(pa.get("vitals").get("max_stamina")) * 0.08)
			await _seconds(0.45)
			await _save("valley", "07_combat_poise_low_stamina", true)
			vh.call("set_lock_target", true, "Bandit Cleaver", 0.55, 0.0, "Reeling - strike!")
			await _seconds(0.3)
			await _save("valley", "08_combat_reeling", true)
			vh.call("set_lock_target", false)
			vh.call("clear_combat_target")
			if pa != null:
				pa.get("vitals").set("stamina", st0)


func _audit_talk(v: Node) -> void:
	var canvas: Vector2 = (load("res://ui/kit/ui_metrics.gd") as GDScript).call("canvas_size", v.get_viewport())
	var reg: Rect2 = HudLayoutT.region(HudLayoutT.DIALOGUE, canvas)
	var hits: Array = []
	for n in v.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and c.has_meta(&"hud_region"):
			var rid := StringName(c.get_meta(&"hud_region"))
			if rid in [HudLayoutT.HELP, HudLayoutT.ONBOARDING, HudLayoutT.PROMPT, HudLayoutT.FEEDBACK, HudLayoutT.STORY_CARD]:
				hits.append(String(rid))
	print("PROD_UI talk audit: region=%s visible_conflicts=%s" % [str(reg), str(hits)])


func _inn_set(v: Node) -> void:
	var lv := v as LivingValley
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(18.0, true)
	var e := FlagonDoor.of(lv).entry()
	lv.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	var od: Vector3 = e["out_dir"]
	lv.player_actor.face_yaw = atan2(-od.x, -od.z)
	await _frames(10)
	lv.action_context_interact()
	var t0 := Time.get_ticks_msec()
	while _launcher.get("active_scene_id") != "inn" and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	var sc: Node = _launcher.get("active_world")
	if sc == null or _launcher.get("active_scene_id") != "inn":
		_report.append({"shot": "inn", "error": "the Flagon's door did not open"})
		return
	await _frames(20)
	t0 = Time.get_ticks_msec()
	while not sc.mview.stream.complete() and Time.get_ticks_msec() - t0 < 60000:
		await _frames(5)
	var wh: Object = sc.get("world_hud")
	var ov: Object = wh.get("onboarding_overlay") if wh != null else null
	if ov != null:
		ov.call("set_suppressed_reason", &"automated_test", false)
		ov.call("reset_slot", int(sc.get("local_slot")))
	# The player steps in and looks down the room, as the owner did.
	var b = sc.bubble
	b.source_of(0).send(&"move", {"dir": Vector3(0.0, 0.0, 1.0)})
	await _seconds(1.2)
	b.source_of(0).send(&"move", {"dir": Vector3.ZERO})
	await _seconds(4.0)
	var hud: Object = sc.get("hud")
	for res: Vector2i in _res_list:
		await _set_res(res)
		await _seconds(0.4)
		# The owner's screenshot: dusk in the inn, the onboarding card open and the F1 help open.
		if hud.has_method("set_help_visible"):
			hud.call("set_help_visible", true)
		elif hud.get("_help") != null:
			(hud.get("_help") as Control).visible = true
			hud.call("_layout")
		await _save("inn", "01_owner_view_help_card", true)
		if hud.has_method("set_help_visible"):
			hud.call("set_help_visible", false)
		elif hud.get("_help") != null:
			(hud.get("_help") as Control).visible = false
		await _save("inn", "02_hud", true)
		var menu: Object = sc.get("menu")
		if menu != null:
			menu.call("open")
			await _seconds(0.5)
			await _save("inn", "04_pause")
			menu.call("close")
			await _frames(6)
	# The interact prompts last: the hero is moved to each station (a refused spot leaves a line in the log).
	for res: Vector2i in _res_list:
		await _set_res(res)
		var ha: Object = sc.get("hearth_activities")
		if ha != null:
			for st: Dictionary in ha.call("list_stations"):
				if String(st.get("id", "")) in ["inn_bounty_post", "taproom_hearth", "knucklebones_table"]:
					await _face_station(sc, st)
					await _save("inn", "03_prompt_" + String(st.get("id", "")), true)


func _face_station(sc: Node, st: Dictionary) -> void:
	var pc: Object = sc.get("pc")
	var pos: Vector3 = st.get("world_pos", Vector3.ZERO)
	if pos == Vector3.ZERO:
		return
	var actor: CharacterBody3D = pc.get("actor")
	var spawn: Vector3 = sc.call("vpos", InnEveningT.SPAWN_V)
	var base := atan2(spawn.x - pos.x, spawn.z - pos.z)
	# Eight spots round the station, the room side first; the first one the hero can stand on and that gives
	# the station's prompt wins (a spot inside the bar or a wall is refused by the safety net).
	for k in 8:
		var ang := base + (float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)) * TAU / 8.0
		var from := pos + Vector3(sin(ang), 0.0, cos(ang)) * 1.45
		from.y = pos.y + 0.08
		actor.global_position = from
		actor.velocity = Vector3.ZERO
		actor.reset_physics_interpolation()
		sc.bubble.teleported(actor)
		var eye: Vector3 = actor.global_position + Vector3(0.0, 1.55, 0.0)
		var to: Vector3 = pos + Vector3(0.0, 1.05, 0.0) - eye
		pc.set("cam_yaw", atan2(-to.x, -to.z))
		pc.set("cam_pitch", atan2(to.y, Vector2(to.x, to.z).length()))
		await _frames(6)
		var held := Vector2(actor.global_position.x - from.x, actor.global_position.z - from.z).length() < 0.3
		var it: Dictionary = sc.call("interaction")
		if held and String(it.get("station_id", "")) == String(st.get("id", "")):
			break
	await _seconds(0.8)
	print("prod_ui_frames: facing %s -> interaction %s" % [String(st.get("id", "")), str(sc.call("interaction")).left(200)])


func _finish(err: String) -> void:
	if err != "":
		push_error("prod_ui_frames: " + err)
		_report.append({"error": err})
	var f := FileAccess.open("%s/report.json" % _out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_report, "  "))
		f.close()
	print("prod_ui_frames: %d rows in %s" % [_report.size(), _out])
	quit(0 if err == "" else 1)
