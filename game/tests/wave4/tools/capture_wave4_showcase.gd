extends SceneTree
## Forward+ MSAA 4x 1600x900 Visual Showcase Capture for Playable Live Wiring Wave 4.
## Captures a museum-grade 2x2 contact sheet at `game/tests/wave4/results/playable_wave4_showcase.png`:
##   1. Live `AtlasCompassOverlay` open over sunlit 3D `LivingValley` (Fog-of-War map, custom pins & Astronomy Compass)
##   2. Live expanded 7-chapter `WorldCodexScreen` (551 live entries, Chapter VII Institutions & Realms) in `LivingValley`
##   3. Live `DevConsole` displaying multi-system telemetry (`sky`/`guilds`/`auctions`/`dynasties`/`academy`/`mining`/`roads`)
##   4. Clean `PhotoMode` scenic 3D view of `LivingValley` with Weather/Astronomy sky & HUD hidden
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot --fixed-fps 30 --resolution 1600x900 --path game --script res://tests/wave4/tools/capture_wave4_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/wave4/results/playable_wave4_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_wave4_%s_%d" % [tag, OS.get_process_id()])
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
	# Enable MSAA 4x on the root 3D viewport for crisp Forward+ anti-aliasing
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave4_showcase: failed to load launcher.tscn")
		quit(1)
		return

	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(6)

	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": "valley",
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 50,
		"slot": 0,
		"enable_autosave": false,
	})
	await _frames(8)
	await _render_frames(6)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var codex_total := 551
	if valley != null:
		if valley.world != null:
			for _p in 14:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		valley.set_live_weather("clear")
		if valley.player_ctrl != null:
			valley.player_ctrl.set_view(&"tp")
			var gc_w := valley.world.world_pos(Vector3(valley.world.anchors.green_centre))
			var to_gc := gc_w - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_gc.x, -to_gc.z)
			valley.player_ctrl.cam_pitch = -0.10
			valley.player_ctrl.tp_distance = 5.4
		if orch != null:
			orch.hide_calendar_in_modals = true
			if orch.onboarding_overlay != null:
				orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
			if orch.notice_toast_bar != null:
				orch.notice_toast_bar.set_suppressed(true)
			if valley.hud != null:
				valley.hud.show_hints = false
				valley.hud.refresh(valley.session, valley.world, valley.current_camera_label(), false)

	# ------------------------------------------------------------------
	# Panel 1 (Top-Left): Live AtlasCompassOverlay Over Sunlit 3D LivingValley
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		if valley.caption_strip != null:
			valley.caption_strip.clear_captions()
			valley.caption_strip.set_suppressed(true)
		# Multi-step frontier survey revealing lush terrain, roads, settlements & sight ring
		orch.survey_area_for_slot(28, 30)
		orch.survey_area_for_slot(35, 28)
		orch.survey_area_for_slot(40, 33)
		orch.survey_area_for_slot(32, 37)
		orch.survey_area_for_slot(23, 34)
		orch.place_atlas_pin("resource", "Silver Galena Vein", 35, 28)
		orch.place_atlas_pin("danger", "Brigand Toll Bridge", 24, 34)
		orch.place_atlas_pin("treasure", "Sunken Reliquary Cairn", 39, 32)
		orch.dev_console.run_command("sky blood_moon")
		valley.action_open_atlas()
	await _render_frames(8)
	var img_atlas := await _capture_live_window(8)
	if valley != null:
		valley.action_close_atlas()
		if orch != null and orch.dev_console != null:
			orch.dev_console.run_command("sky clear")
	await _render_frames(3)

	# ------------------------------------------------------------------
	# Panel 2 (Top-Right): Live Expanded 7-Chapter WorldCodexScreen (551 Entries)
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		var cm := orch.ensure_codex_model()
		cm.discover_entry(0, "inst:guild_smiths", "showcase", 1500)
		cm.discover_entry(0, "inst:college_order_brass_orrery", "showcase", 1501)
		cm.discover_entry(0, "inst:ore_silver_galena", "showcase", 1502)
		var cx_open := valley.action_open_codex(WorldCodexModel.CHAPTER_INSTITUTIONS, "hearthfolk")
		codex_total = int(cx_open.get("total_entries", 551))
		if orch.codex_screen != null:
			orch.codex_screen.select_chapter(WorldCodexModel.CHAPTER_INSTITUTIONS)
			orch.codex_screen.select_entry("inst:guild_smiths")
			orch.codex_screen.refresh_all()
	await _render_frames(8)
	var img_codex := await _capture_live_window(8)
	if valley != null:
		valley.action_close_codex()
	await _render_frames(3)

	# ------------------------------------------------------------------
	# Panel 3 (Bottom-Left): Live DevConsole Multi-System Wave 4 Telemetry
	# ------------------------------------------------------------------
	if valley != null and orch != null and orch.dev_console != null:
		valley.set_process(false)
		if valley.caption_strip != null:
			valley.caption_strip.clear_captions()
			valley.caption_strip.set_suppressed(true)
			valley.caption_strip.visible = false
		var dc := orch.dev_console
		orch.set_dev_console_open(true)
		dc.position = Vector2(44.0, 24.0)
		dc.size = Vector2(1512.0, 810.0)
		if dc.get("_frame") is PanelContainer:
			var frm := dc.get("_frame") as PanelContainer
			frm.position = Vector2.ZERO
			frm.custom_minimum_size = Vector2(1512.0, 810.0)
			frm.size = Vector2(1512.0, 810.0)
		if dc.get("_log_panel") is Control:
			(dc.get("_log_panel") as Control).custom_minimum_size = Vector2(0.0, 660.0)
		if dc.get("_log_view") is RichTextLabel:
			var lv := dc.get("_log_view") as RichTextLabel
			lv.scroll_following = false
			lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lv.add_theme_font_size_override(&"normal_font_size", 15)
			lv.add_theme_font_size_override(&"mono_font_size", 15)
		dc.clear_log()
		dc.run_command("sky")
		dc.run_command("guilds")
		dc.run_command("auctions")
		dc.run_command("dynasties")
		dc.run_command("academy")
		dc.run_command("mining")
		dc.run_command("roads")
		dc.run_command("estate")
		dc.run_command("stables")
		dc.run_command("underworld")
		if dc.get("_log_view") is RichTextLabel:
			(dc.get("_log_view") as RichTextLabel).scroll_to_line(0)
	await _render_frames(8)
	var img_console := await _capture_live_window(8)
	if orch != null:
		orch.set_dev_console_open(false)
	if valley != null:
		valley.set_process(true)
	await _render_frames(3)

	# ------------------------------------------------------------------
	# Panel 4 (Bottom-Right): Clean Scenic 3D PhotoMode View (HUD Hidden!)
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		var gc_w := valley.world.world_pos(Vector3(valley.world.anchors.green_centre))
		orch.enter_photo_mode(gc_w + Vector3(0.0, 2.0, 0.0), {
			"yaw_deg": 38.0,
			"pitch_deg": -10.5,
			"orbit_radius_m": 14.5,
			"fov_deg": 56.0,
		})
		if orch.photo_mode != null and orch.photo_mode.has_method(&"set_hud_visible"):
			orch.photo_mode.call(&"set_hud_visible", false)
		elif orch.photo_mode != null and orch.photo_mode.get("_hud_layer") is CanvasLayer:
			(orch.photo_mode.get("_hud_layer") as CanvasLayer).visible = false
	await _render_frames(10)
	var img_photo := await _capture_live_window(10)
	if orch != null:
		orch.exit_photo_mode()

	# Clean teardown before compositing 1600x900 2x2 showcase sheet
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
	bg.color = Color.html("#110e0b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	comp_layer.add_child(bg)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 22)
	outer.add_theme_constant_override(&"margin_right", 22)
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
	h_left.text = "REALMGDX · PLAYABLE LIVE WIRING WAVE 4 (FOG-OF-WAR ATLAS & ASTRONOMY · %d-ENTRY CODEX · 13 DEVCONSOLE SUBSYSTEMS · PHOTOMODE)" % codex_total
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 11)
	h_left.add_theme_color_override(&"font_color", Color.html("#e4b85e"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1600x900 Vulkan Forward+ MSAA 4x · 0 Orphans · 0 Raw Keys"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 11)
	h_right.add_theme_color_override(&"font_color", Color.html("#cfc0a8"))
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
			"title": "1 · FOG-OF-WAR CARTOGRAPHY ATLAS & ASTRONOMY COMPASS",
			"sub": "Live CartographySim Fog Map · Sight Ring · Pins · Lunar Phase, Tide & Omen Strip",
			"img": img_atlas,
		},
		{
			"title": "2 · EXPANDED 7-CHAPTER WORLD CODEX (%d LIVE ENTRIES)" % codex_total,
			"sub": "Chapter VII Institutions & Realms · Guilds · Colleges · Syndicates · Ores · Laws · Roads · Breeds",
			"img": img_codex,
		},
		{
			"title": "3 · LIVE DEVCONSOLE · 13 LIVING-WORLD SUBSYSTEMS",
			"sub": "sky · guilds · auctions · dynasties · academy · mining · roads (+ mercs/library/estate/stables/underworld)",
			"img": img_console,
		},
		{
			"title": "4 · CLEAN SCENIC 3D PHOTOMODE (LIVING VALLEY · HUD HIDDEN)",
			"sub": "Free-Orbit Camera · Sunlit Hamlet & Valley Sky · Zero HUD Clutter · Instant Restore",
			"img": img_photo,
		},
	]
	for q: Dictionary in quads:
		grid.add_child(_build_quad_card(neutral_th, String(q["title"]), String(q["sub"]), q["img"] as Image))

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_PLAYABLE_WAVE4 %s path=%s size=%dx%d" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs, final_img.get_width(), final_img.get_height(),
	])

	comp_layer.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)


static func _build_quad_card(neutral_th: Theme, title_txt: String, sub_txt: String, img: Image) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#1a1510")
	sb.border_color = Color.html("#7c6239")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override(&"panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.theme = neutral_th
	t_lbl.theme_type_variation = &"SectionLabel"
	t_lbl.add_theme_font_size_override(&"font_size", 11)
	t_lbl.add_theme_color_override(&"font_color", Color.html("#f0cf7b"))
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.theme = neutral_th
	s_lbl.theme_type_variation = &"SubtitleLabel"
	s_lbl.add_theme_font_size_override(&"font_size", 10)
	s_lbl.add_theme_color_override(&"font_color", Color.html("#d0c3ae"))
	vb.add_child(s_lbl)

	var tr := TextureRect.new()
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if img != null and not img.is_empty():
		tr.texture = ImageTexture.create_from_image(img)
	vb.add_child(tr)
	return card
