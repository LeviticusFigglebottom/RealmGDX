extends SceneTree
## P5 creator evidence, through the real launcher (title -> New Journey -> Who You Are -> Begin), windowed:
##   p<n>_<page>_<WxH>.png       every creator page at 1920x1080 and 2000x840
##   <tag>_valley_tp / _fp       the made character in the valley, third person (camera turned to the face) and first
##   <tag>_inn_tp / _fp          the same character after F7 to the Sunken Flagon
##   three characters, each through its own journey: a_*, b_*, c_* (the README's side-by-side is composed from them)
##   godot --path game --script res://people/creator/tools/capture_creator_game.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
## Nothing is staged: the creator is the menu's own, every body is the one the scenes spawn.

const PAGE_RES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2000, 840)]

const CHARACTERS := [
	{"tag": "a", "name": "Maud Fenwick", "preset": "wayfarer", "look": {"hair.colour": "ginger"},
		"path": ["raised.market_town", "youth.poacher", "became.hunter", "drive.debt"], "discipline": "bow"},
	{"tag": "b", "name": "Osric Hale", "preset": "elder", "look": {},
		"path": ["raised.cloister", "youth.scribe", "became.hedge_witch", "drive.vow"], "discipline": "staff"},
	{"tag": "c", "name": "Brannoc Vey", "preset": "drover", "look": {"skin": "fair", "beard.style": "forked"},
		"path": ["raised.farmstead", "youth.drover", "became.sellsword", "drive.rival"], "discipline": "blade"},
]

var _out := "user://creator_game"
var _res := Vector2i(1920, 1080)
var _launcher: RealmLauncher
var _log: Array[String] = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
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
	await _frames(10)


func _save(shot: String) -> void:
	Input.warp_mouse(Vector2(4, 4))          # no hover tooltip in the shot
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var native := img.get_size()
	if native != _res:
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	var path := "%s/%s_%dx%d.png" % [_out, shot, _res.x, _res.y]
	var err := img.save_png(path)
	var line := "capture_creator_game: %s %s (rendered %dx%d, draw_calls=%d, fps=%d)" % ["saved" if err == OK else "FAILED", path,
		native.x, native.y, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(Engine.get_frames_per_second())]
	_log.append(line)
	print(line)


func _make(menu: MainMenu, ch: Dictionary, pages: bool) -> void:
	menu.start_new_game_flow(1)
	await _seconds(1.0)
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await _seconds(0.6)
	(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
	await _seconds(0.8)
	var cc: CharacterCreator = menu._creator_view
	cc.apply_preset(String(ch.preset))
	for k: String in (ch.look as Dictionary):
		cc.set_look(k, ch.look[k])
	if pages:
		for res: Vector2i in PAGE_RES:
			await _set_res(res)
			cc.set_page("look")
			cc.preview.set_yaw(0.35)
			cc.preview.set_framing(&"face")
			await _seconds(0.6)
			await _save("p1_look_face")
			cc.preview.set_framing(&"body")
			cc.preview.set_yaw(0.55)
			await _seconds(0.4)
			await _save("p1_look_body")
	var stages := CreatorRules.stage_ids()
	cc.set_page("lifepath")
	for i in stages.size():
		cc.choose_option(stages[i], String(ch.path[i]), false)
	if pages:
		for res: Vector2i in PAGE_RES:
			await _set_res(res)
			cc.set_page("lifepath")
			cc.set_stage(1)
			await _seconds(0.6)
			await _save("p2_lifepath_youth")
			cc.set_stage(3)
			await _seconds(0.4)
			await _save("p2_lifepath_drive")
	cc.choose_discipline(String(ch.discipline))
	if pages:
		for res: Vector2i in PAGE_RES:
			await _set_res(res)
			cc.set_page("discipline")
			await _seconds(0.6)
			await _save("p3_discipline")
	cc.set_page("summary")
	cc.preview.set_framing(&"body")
	cc.preview.set_yaw(0.45)
	cc.set_character_name(String(ch.name))
	if pages:
		for res: Vector2i in PAGE_RES:
			await _set_res(res)
			cc.set_page("summary")
			await _seconds(0.6)
			await _save("p4_summary")
	await _set_res(Vector2i(1920, 1080))
	cc.set_page("summary")
	(cc.find_child("CreatorNextButton", true, false) as Button).pressed.emit()
	await _seconds(12.0)


## Third person with the camera swung round to the face, close; then first person.
func _shoot_player(pc: PlayerController, actor: RigActor, tag: String, yaws: Array = [0.0]) -> void:
	if pc == null or actor == null:
		_log.append("capture_creator_game: no player for %s" % tag)
		return
	pc.input_enabled = false
	pc.set_view(&"tp")
	for i in yaws.size():
		pc.tp_distance = 3.0
		pc.tp_target_distance = 3.0
		pc.cam_yaw = actor.face_yaw + float(yaws[i])
		pc.cam_pitch = -0.18
		await _seconds(1.2)
		await _save(tag + "_tp" + ("" if i == 0 else str(i)))
	pc.set_view(&"fp")
	await _seconds(1.0)
	await _save(tag + "_fp")
	pc.set_view(&"tp")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_creator_game: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	root.add_child(_launcher)
	await _seconds(4.0)
	for ci in CHARACTERS.size():
		var ch: Dictionary = CHARACTERS[ci]
		var menu: MainMenu = _launcher.menu_node
		await _make(menu, ch, ci == 0)
		var lv := _launcher.active_world as LivingValley
		if lv == null:
			_log.append("capture_creator_game: %s no valley" % ch.tag)
			continue
		MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
		await _shoot_player(lv.player_ctrl, lv.player_actor, "%s_valley" % ch.tag)
		if ci == 0:
			_launcher.realm_travel_signpost.travel_requested.emit(0, "inn", {"slot": 0, "theme_id": _launcher.active_theme_id, "source": "capture"})
			await _seconds(10.0)
			var inn := _launcher.active_world
			var pc: PlayerController = inn.get("pc") if inn != null else null
			var actor: RigActor = pc.actor if pc != null else null
			var ihud: Variant = inn.get("hud") if inn != null else null
			if ihud != null and ihud.get("_help") != null and bool((ihud.get("_help") as CanvasItem).visible):
				ihud.call("toggle_help")
			await _shoot_player(pc, actor, "a_inn", [0.0, 0.7, -0.7, PI])
		_launcher.return_to_menu()
		await _seconds(3.0)
	var f := FileAccess.open(_out.path_join("capture_log.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_log) + "\n")
	quit(0)
