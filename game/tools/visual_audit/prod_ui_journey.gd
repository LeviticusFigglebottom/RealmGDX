extends SceneTree
## Lane ui round two (docs/prod/ui/README.md): the first hour as a new player sees it, windowed, through the real
## launcher. Title -> New Journey (every wizard step) -> Who You Are (every creator page) -> Begin -> the valley
## (first frame with the orientation card, F1 help, the hub pages, the green, the smithy, the staff's spell bar) ->
## Ser Aldric's yard (the prompt, then the first spar with the target locked).
##   godot --path game --script res://tools/visual_audit/prod_ui_journey.gd -- out=<dir> [res=1920x1080,2560x1080,1600x900]
## Shots are `<nn>_<shot>_<W>x<H>.png`; every HUD shot also prints the HudLayout audit. Saves and prefs go to a
## temporary folder. Nothing is staged: each window is opened by the call its key makes.

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const HudLayoutT := preload("res://ui/kit/hud_layout.gd")

const DEFAULT_RES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1600, 900)]
const HERO := {"name": "Maud Fenwick", "preset": "wayfarer",
	"path": ["raised.market_town", "youth.poacher", "became.hunter", "drive.debt"], "discipline": "blade"}

var _out := "user://prod_ui_journey"
var _res_list: Array[Vector2i] = []
var _res := Vector2i(1920, 1080)
var _launcher: Node = null
var _log: Array[String] = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("res="):
			for part: String in a.substr(4).split(",", false):
				var wh := part.split("x")
				if wh.size() == 2:
					_res_list.append(Vector2i(int(wh[0]), int(wh[1])))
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
	var screen := DisplayServer.screen_get_size()
	var win := res
	if res.x > screen.x or res.y > screen.y:
		var k := minf(float(screen.x) / float(res.x), float(screen.y) / float(res.y))
		win = Vector2i(int(floor(res.x * k)), int(floor(res.y * k)))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(win)
	await _frames(12)


func _save(shot: String, audit: bool = false) -> void:
	Input.warp_mouse(Vector2(4, 4))
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var native := img.get_size()
	if native != _res:
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	var path := "%s/%s_%dx%d.png" % [_out, shot, _res.x, _res.y]
	var err := img.save_png(path)
	var line := "prod_ui_journey: %s %s (rendered %dx%d)" % ["saved" if err == OK else "FAILED", path, native.x, native.y]
	if audit:
		var au: Dictionary = HudLayoutT.audit_canvas(root)
		line += " audit overlaps=%d outside=%d showing=%s" % [int(au.overlaps), int(au.outside), str(au.showing)]
		for o: Variant in au.get("pairs", []):
			line += "\n    overlap: " + str(o)
		for o2: Variant in au.get("strays", []):
			line += "\n    stray: " + str(o2)
	_log.append(line)
	print(line)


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
		push_error("prod_ui_journey: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var tmp := OS.get_user_data_dir().path_join("prod_ui_journey_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	await _set_res(_res_list[0])
	_launcher = DoorTest.make_launcher(self, tmp, "journey")
	await _seconds(2.0)
	var menu: MainMenu = _launcher.get("menu_node") as MainMenu
	if menu == null:
		_finish("no title menu")
		return
	# 1. Title and the New Journey wizard, every step, every size
	for res: Vector2i in _res_list:
		await _set_res(res)
		menu.show_screen("title")
		await _seconds(0.8)
		await _save("01_title")
		menu.start_new_game_flow(1)
		await _seconds(1.0)
		for st: int in [MainMenu.STEP_REALM, MainMenu.STEP_RULES, MainMenu.STEP_HISTORY, MainMenu.STEP_ORIGIN]:
			menu.set_wizard_step(st)
			await _seconds(0.8 if st != MainMenu.STEP_HISTORY else 2.5)
			await _save("02_wizard_step%d" % st)
	# 2. Who You Are: the creator's pages
	await _set_res(_res_list[0])
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await _seconds(0.8)
	var nb := menu.find_child("WizardNextButton", true, false) as Button
	if nb == null:
		_finish("no WizardNextButton")
		return
	nb.pressed.emit()
	await _seconds(1.0)
	var cc: CharacterCreator = menu._creator_view
	if cc == null:
		_finish("the creator did not open")
		return
	cc.apply_preset(String(HERO.preset))
	var stages := CreatorRules.stage_ids()
	cc.set_page("lifepath")
	for i in stages.size():
		cc.choose_option(stages[i], String(HERO.path[i]), false)
	cc.choose_discipline(String(HERO.discipline))
	cc.set_character_name(String(HERO.name))
	for res: Vector2i in _res_list:
		await _set_res(res)
		for pg: String in ["look", "lifepath", "discipline", "summary"]:
			cc.set_page(pg)
			await _seconds(0.6)
			await _save("03_creator_" + pg)
	await _set_res(_res_list[0])
	cc.set_page("summary")
	(cc.find_child("CreatorNextButton", true, false) as Button).pressed.emit()
	var t0 := Time.get_ticks_msec()
	while (_launcher.get("active_world") == null or not (_launcher.get("active_world") as Node).has_method("action_open_realm_hub")) \
			and Time.get_ticks_msec() - t0 < 90000:
		await _frames(5)
	var v := _launcher.get("active_world") as LivingValley
	if v == null:
		_finish("Begin did not reach the valley")
		return
	await _seconds(6.0)
	await _valley(v)
	_finish("")


func _close_valley(v: LivingValley) -> void:
	if v.pause_menu != null and v.pause_menu.visible:
		v.pause_menu.call("close", false)
	if v.hud_orchestrator != null:
		v.hud_orchestrator.call("close_screens")
	for m: String in ["action_close_codex", "action_close_notice_board", "action_close_atlas", "action_close_activity_station"]:
		if v.has_method(m):
			v.call(m)
	if v.hud != null and v.hud.is_any_overlay_open():
		v.hud.close_all_overlays()
	await _frames(6)


func _place(v: LivingValley, pos: Vector3, look_at: Vector3) -> void:
	var a := v.player_actor
	a.global_position = pos + Vector3(0.0, 0.1, 0.0)
	a.velocity = Vector3.ZERO
	var d := look_at - pos
	var yaw := atan2(-d.x, -d.z)
	a.face_yaw = yaw
	if v.player_ctrl != null:
		v.player_ctrl.set("cam_yaw", yaw)
		v.player_ctrl.set("cam_pitch", -0.12)
	await _seconds(1.2)


func _valley(v: LivingValley) -> void:
	v.player_ctrl.input_enabled = false
	var w := v.world
	var green: Vector3 = w.world_pos(Vector3(w.anchors.green_centre))
	var aldric: Dictionary = (v.combat_encounters.get("_targets_by_id") as Dictionary).get("duelist_ser_aldric", {}) if v.combat_encounters != null else {}
	for res: Vector2i in _res_list:
		await _set_res(res)
		await _seconds(0.6)
		await _save("10_valley_first", true)          # the orientation card as the journey starts
		await _press(&"toggle_help")
		await _seconds(0.4)
		await _save("11_valley_help", true)
		await _press(&"toggle_help")
		for scr: String in ["character", "journal", "inventory", "crafting", "chronicle", "council"]:
			v.action_open_realm_hub(StringName(scr))
			await _seconds(0.6)
			await _save("12_hub_" + scr)
		await _close_valley(v)
		# The green, looking south as the lead's capture 07 did: no smithy prompt mid-square.
		await _place(v, green + Vector3(0.0, 0.0, 1.0), green + Vector3(0.0, 0.0, 30.0))
		await _save("13_green_south", true)
		# The smithy's front: its work is offered there.
		await _place(v, w.smithy_pos + (green - w.smithy_pos).normalized() * 5.5, w.smithy_pos)
		await _save("14_smithy_front", true)
		# The staff in hand: the spell bar in its slot above the weapons.
		for sl in [4, 3, 2, 1]:
			v.action_select_weapon_slot(sl)
			await _frames(4)
			if String(v.weapon_loadout.get_active_loadout().get("archetype", "")) == "spell_staff":
				break
		if String(v.weapon_loadout.get_active_loadout().get("archetype", "")) != "spell_staff":
			# A blade-and-shield hero carries no staff: lend one in slot 4 for the shot (logged).
			v.action_equip_weapon_in_slot(4, "spell_staff", "masterwork_gilt")
			v.action_select_weapon_slot(4)
			_log.append("15_staff_spell_bar: no staff in the hero's loadout; one was put in slot 4 for the shot")
		await _seconds(1.0)
		await _save("15_staff_spell_bar", true)
		v.action_select_weapon_slot(1)
		await _seconds(0.5)
		# Ser Aldric's yard: the prompt, then the spar with him locked.
		if not aldric.is_empty():
			await _to_aldric(v, green)
			await _save("16_yard_prompt", true)
	if not aldric.is_empty():
		await _to_aldric(v, green)
		v.action_context_interact()
		await _seconds(0.3)
		_log.append("17_first_spar: spar_active=%s" % str(v.combat_encounters.get_target_status("duelist_ser_aldric").get("spar_active", false)))
		if v.player_ctrl != null:
			v.player_ctrl.press_lock_on()
		for res: Vector2i in _res_list:
			await _set_res(res)
			v.action_perform_melee_swing(false)
			await _seconds(0.5)
			await _save("17_first_spar", true)
			v.hud.refuse_stamina()
			await _seconds(0.12)
			await _save("18_stamina_refused", true)


## Ser Aldric drills in the yard from late morning (a journey starts at dusk, when he is at home asleep): the spar
## shots are taken at noon, at his live position.
func _to_aldric(v: LivingValley, green: Vector3) -> void:
	if v.ai_director != null and is_instance_valid(v.ai_director):
		v.ai_director.set_hour(12.0)
		v.ai_director.tick(0.1)
	await _frames(4)
	var ap: Vector3 = v.combat_encounters.get_target_status("duelist_ser_aldric").get("pos", Vector3.ZERO) as Vector3
	var off := Vector3(green.x - ap.x, 0.0, green.z - ap.z)
	var from := ap + (off.normalized() * 1.8 if off.length() > 0.1 else Vector3(0.0, 0.0, 1.8))
	await _place(v, from, ap)


func _finish(err: String) -> void:
	if err != "":
		push_error("prod_ui_journey: " + err)
		_log.append("ERROR " + err)
	var f := FileAccess.open("%s/journey_log.txt" % _out, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_log))
		f.close()
	print("prod_ui_journey: done (%s)" % ("ok" if err == "" else err))
	quit(0 if err == "" else 1)
