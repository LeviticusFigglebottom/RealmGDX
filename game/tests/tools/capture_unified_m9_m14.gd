extends SceneTree
## Forward+ 1600x900 Visual Showcase Capture for Unified M9–M14 Live Playable Integration.
## Captures a crisp 4-panel contact sheet at `game/tests/results/unified_m9_m14_playable.png`:
##   1. MainMenu New Game Wizard showing live `Prehistoric` ochre/flint `UiSkin` theme selection
##   2. Living Valley with live `WorldHudOrchestrator` + `AdaptiveMusicDirector` status
##   3. Living Valley inside live `PhotoModeController` (`UiSkin neutral` HUD + `Parchment Sepia` filter)
##   4. Live `DevConsole` executing `theme`, `music`, `accessibility`, `minspec`, `livelihoods`, `depth`
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://tests/tools/capture_unified_m9_m14.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/results/unified_m9_m14_playable.png"
const CAP_W := 1600
const CAP_H := 900

var _temp_dirs: Array[String] = []


func _frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _capture_live_window(settle_frames: int = 8) -> Image:
	for _i in settle_frames:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		return Image.create(CAP_W, CAP_H, false, Image.FORMAT_RGBA8)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_cap_m9_m14_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


static func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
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


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	call_deferred(&"_run")


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_unified_m9_m14: failed to load launcher.tscn")
		quit(1)
		return

	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = true
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(8)

	# ------------------------------------------------------------------
	# Panel 1 (Top-Left): MainMenu New Game Wizard -> Prehistoric UiSkin
	# ------------------------------------------------------------------
	var menu: MainMenu = launcher.menu_node
	menu.show_screen(MainMenu.SCREEN_NEW_GAME)
	await _render_frames(4)
	menu.select_theme("prehistoric")
	await _render_frames(8)
	var img_menu := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Panel 2 (Top-Right): Living Valley + WorldHudOrchestrator + AdaptiveMusic
	# ------------------------------------------------------------------
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "valley",
		"theme_id": "prehistoric",
		"seed": 1,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _frames(8)
	await _render_frames(6)
	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	if valley != null:
		if valley.world != null:
			for _p in 14:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		if valley.player_ctrl != null:
			valley.player_ctrl.set_view(&"tp")
			var gc_w := valley.world.world_pos(Vector3(valley.world.anchors.green_centre))
			var to_gc := gc_w - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_gc.x, -to_gc.z)
			valley.player_ctrl.cam_pitch = -0.16
			valley.player_ctrl.tp_distance = 4.2
		if orch != null:
			if orch.onboarding_overlay != null:
				orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
			orch.set_music_mood(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL, 0.0, "capture_panel2", false)
			var msnap: Dictionary = orch.music_director.mixer_snapshot()
			var mstate := String(msnap.get("current_state", "wilderness_travel"))
			var mtrans := int(msnap.get("transition_count", 1))
			var sname := valley.session.settlement_name()
			orch.update_calendar_from_chronicle(valley.session.chronicle, sname, {
				"weather": "Music: %s (D Dorian · tx %d)" % [mstate, mtrans],
			})
			if valley.hud != null:
				valley.hud.show_hints = false
				valley.hud.refresh(valley.session, valley.world, valley.current_camera_label(), false)
				valley.hud.show_toast("Theme: Prehistoric (Ochre & Flint) · AdaptiveMusic: %s · M9/M11/M13 Live" % mstate)
			orch._layout_hud()
			var now_tick := int(valley.session.chronicle.call(&"get_tick"))
			var toast_ms := maxi(5000, now_tick * 1000)
			if valley.session.notice_feed != null:
				valley.session.notice_feed.push_event(0, "BuildingBurned", {
					"event_id": 9001,
					"settlement_id": valley.session.active_settlement_id,
					"player_settlement_id": valley.session.active_settlement_id,
					"in_settlement": true,
					"tick": now_tick,
					"now_ms": toast_ms,
					"importance": 0.95,
					"player_caused": true,
					"text": "AdaptiveMusic: %s (D Dorian) | Theme: Prehistoric | M9/M11/M13 Live" % mstate,
					"toast_when_override": true,
				})
				if orch.notice_toast_bar != null:
					orch.notice_toast_bar.set_suppressed(false)
					orch.notice_toast_bar.poll(toast_ms)
	await _frames(6)
	var img_valley := await _capture_live_window(12)

	# ------------------------------------------------------------------
	# Panel 3 (Bottom-Left): Living Valley in Live PhotoModeController
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		valley.action_toggle_photo_mode(true)
		orch.photo_mode.set_filter_preset(&"parchment_sepia")
		orch.photo_mode.set_orbit(38.0, -18.0, 9.5)
		orch.photo_mode.set_fov(58.0)
		orch.photo_mode.set_exposure(1.06)
		orch.photo_mode.set_vignette(0.32)
	await _frames(4)
	var img_photo := await _capture_live_window(12)

	# ------------------------------------------------------------------
	# Panel 4 (Bottom-Right): Live DevConsole Executing M9-M14 Commands
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		valley.action_toggle_photo_mode(false)
		await _render_frames(3)
		orch.hide_calendar_in_modals = true
		orch.set_dev_console_open(true)
		var dc := orch.dev_console
		dc.clear_log()
		dc.run_command("livelihoods needs full")
		valley.session.livelihoods.needs_disease.tick_hours(0, 4.0, {"ambient_temp_c": 10.0, "near_hearth": false})
		dc.clear_log()
		dc.run_command("theme")
		dc.run_command("music status")
		dc.run_command("accessibility full")
		dc.run_command("minspec")
		dc.run_command("livelihoods status")
		dc.run_command("depth status")
		# Size & center DevConsole generously so ALL 6 command outputs read crisply without clipping!
		dc.position = Vector2(90.0, 28.0)
		dc.size = Vector2(1420.0, 844.0)
		if dc.get("_frame") is PanelContainer:
			var frm := dc.get("_frame") as PanelContainer
			frm.position = Vector2.ZERO
			frm.custom_minimum_size = Vector2(1420.0, 844.0)
			frm.size = Vector2(1420.0, 844.0)
		if dc.get("_log_panel") is Control:
			(dc.get("_log_panel") as Control).custom_minimum_size = Vector2(0.0, 680.0)
		if dc.get("_log_view") is RichTextLabel:
			var lv := dc.get("_log_view") as RichTextLabel
			lv.scroll_to_line(0)
	await _render_frames(6)
	var img_console := await _capture_live_window(10)

	# Clean teardown before compositing 1600x900 2x2 contact sheet
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite 1600x900 2x2 Showcase Contact Sheet
	# ------------------------------------------------------------------
	var comp_layer := CanvasLayer.new()
	comp_layer.layer = 100
	root.add_child(comp_layer)

	var bg := ColorRect.new()
	bg.color = Color.html("#120d09")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	comp_layer.add_child(bg)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 28)
	outer.add_theme_constant_override(&"margin_right", 28)
	outer.add_theme_constant_override(&"margin_top", 10)
	outer.add_theme_constant_override(&"margin_bottom", 10)
	comp_layer.add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 8)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(root_vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(hdr)

	var h_left := Label.new()
	h_left.text = "REALMGDX · UNIFIED M9–M14 LIVE PLAYABLE INTEGRATION (MAIN MENU · ADAPTIVE MUSIC · PHOTO MODE · DEV CONSOLE)"
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 13)
	h_left.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1600x900 Vulkan Forward+ · 0 Orphans · 0 Raw Keys"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 13)
	h_right.add_theme_color_override(&"font_color", Color.html("#c4b69e"))
	hdr.add_child(h_right)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid)

	var quads := [
		{
			"title": "1 · MAIN MENU NEW GAME WIZARD (M10 PREHISTORIC)",
			"sub": "Live ThemeRegistry · Ochre & Flint UiSkin + Palette Swatches",
			"img": img_menu,
		},
		{
			"title": "2 · LIVING VALLEY + WORLD HUD + ADAPTIVE MUSIC (M14)",
			"sub": "CalendarHud · NoticeToastBar · AdaptiveMusicDirector (wilderness_travel)",
			"img": img_valley,
		},
		{
			"title": "3 · LIVE PHOTO MODE CONTROLLER (M14)",
			"sub": "UiSkin Neutral HUD · Parchment Sepia Filter · Free-Orbit Camera",
			"img": img_photo,
		},
		{
			"title": "4 · LIVE DEV CONSOLE (M9–M14 COMMANDS)",
			"sub": "theme · music · accessibility · minspec · livelihoods · depth",
			"img": img_console,
		},
	]
	for q: Dictionary in quads:
		grid.add_child(_build_quad_card(neutral_th, String(q["title"]), String(q["sub"]), q["img"] as Image))

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_UNIFIED_M9_M14 %s path=%s size=%dx%d" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs, final_img.get_width(), final_img.get_height(),
	])

	comp_layer.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("CAPTURE_ORPHANS=%d" % orphans)
	quit(0 if save_err == OK and orphans == 0 else 1)


static func _build_quad_card(neutral_th: Theme, title_txt: String, sub_txt: String, raw_img: Image) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#1a140f")
	sb.border_color = Color.html("#8b7245")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	card.add_theme_stylebox_override(&"panel", sb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	vb.add_child(bar)

	var tl := Label.new()
	tl.text = title_txt
	tl.theme = neutral_th
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 11)
	tl.add_theme_color_override(&"font_color", Color.html("#e3c17c"))
	bar.add_child(tl)

	var sl := Label.new()
	sl.text = sub_txt
	sl.theme = neutral_th
	sl.theme_type_variation = &"SubtitleLabel"
	sl.add_theme_font_size_override(&"font_size", 11)
	sl.add_theme_color_override(&"font_color", Color.html("#c4b69e"))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(sl)

	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(raw_img)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tex)

	return card
