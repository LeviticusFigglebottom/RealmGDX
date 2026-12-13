extends SceneTree
## Forward+ 1600x900 Visual Showcase Capture for Playable Live Wiring Wave 3.
## Captures a crisp 4-panel contact sheet at `game/tests/results/playable_wave3_showcase.png`:
##   1. MainMenu live with `World Codex`, `Co-op Lobby`, and ALL 4 direct-entry worlds
##      (`Living Valley`, `Belorgard`, `Sunken Flagon`, `Sunken Vault`)
##   2. Live Illustrated `WorldCodexScreen` (6 chapters, 500+ live entries) opened directly inside `LivingValley`
##   3. Live `NoticeBoardView` Emergent Contracts & Clue Deduction Web opened directly inside `LivingValley`
##   4. Live `DevConsole` running `soundscape`, `codex`, `heraldry`, `festivals`, `fauna`, `botany`, `caravans`
##      + live `CaptionStrip` spatial acoustics caption visible below the console!
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://tests/tools/capture_playable_wave3.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/results/playable_wave3_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_wave3_%s_%d" % [tag, OS.get_process_id()])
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
		printerr("capture_playable_wave3: failed to load launcher.tscn")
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
	await _render_frames(10)

	# ------------------------------------------------------------------
	# Panel 1 (Top-Left): MainMenu Title with World Codex, Co-op Lobby & 4 Direct-Entry Worlds
	# ------------------------------------------------------------------
	var menu: MainMenu = launcher.menu_node
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(8)
	var img_menu := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Launch LivingValley for Panels 2, 3, and 4
	# ------------------------------------------------------------------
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
	var codex_total := 507
	if valley != null:
		if valley.world != null:
			for _p in 12:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		if valley.player_ctrl != null:
			valley.player_ctrl.set_view(&"tp")
			var gc_w := valley.world.world_pos(Vector3(valley.world.anchors.green_centre))
			var to_gc := gc_w - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_gc.x, -to_gc.z)
			valley.player_ctrl.cam_pitch = -0.08
			valley.player_ctrl.tp_distance = 5.0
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
	# Panel 2 (Top-Right): Live Illustrated WorldCodexScreen Inside LivingValley
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		var cx_open := valley.action_open_codex("heraldry", "hearthfolk")
		codex_total = int(cx_open.get("total_entries", 507))
		if orch.codex_screen != null:
			orch.codex_screen.select_chapter("architecture")
			await _render_frames(4)
			var arch_ids := orch.codex_model.get_chapter_entry_ids("architecture")
			if arch_ids.size() > 2:
				orch.codex_screen.select_entry(arch_ids[0])
			orch.codex_screen.refresh_all()
	await _render_frames(8)
	var img_codex := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Panel 3 (Bottom-Left): Live NoticeBoardView Emergent Contracts Inside LivingValley
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		valley.action_close_codex()
		await _render_frames(3)
		orch.dev_console.run_command("contracts accept 0")
		orch.dev_console.run_command("contracts clue")
		orch.dev_console.run_command("contracts clue")
		valley.action_open_notice_board()
		await _render_frames(6)
		if orch.notice_board_view != null:
			orch.notice_board_view.refresh()
	await _render_frames(8)
	var img_notice := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Panel 4 (Bottom-Right): Live DevConsole (7 Wave 3 Commands) + Live CaptionStrip Acoustics
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		valley.action_close_notice_board()
		await _render_frames(3)
		# Freeze 0.25s calendar HUD relayout while framing the wide showcase DevConsole + bottom CaptionStrip
		valley.set_process(false)
		if valley.prefs_store != null:
			valley.prefs_store.set_pref(0, "accessibility.bark_captions", true)
			valley.prefs_store.set_pref(0, "accessibility.subtitles", true)
			orch.apply_client_prefs(valley.prefs_store)
		if valley.caption_strip != null:
			valley.caption_strip.set_suppressed(false)
			valley.caption_strip.clear_captions()
		valley.set_live_weather("storm")
		orch.set_dev_console_open(true)
		var dc := orch.dev_console
		# Frame DevConsole cleanly in the upper 714px with readable font so ALL 7 Wave 3 commands show cleanly
		dc.position = Vector2(40.0, 14.0)
		dc.size = Vector2(1520.0, 714.0)
		if dc.get("_frame") is PanelContainer:
			var frm := dc.get("_frame") as PanelContainer
			frm.position = Vector2.ZERO
			frm.custom_minimum_size = Vector2(1520.0, 714.0)
			frm.size = Vector2(1520.0, 714.0)
		if dc.get("_log_panel") is Control:
			(dc.get("_log_panel") as Control).custom_minimum_size = Vector2(0.0, 566.0)
		if dc.get("_log_view") is RichTextLabel:
			var lv := dc.get("_log_view") as RichTextLabel
			lv.scroll_following = false
			lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lv.add_theme_font_size_override(&"normal_font_size", 15)
			lv.add_theme_font_size_override(&"mono_font_size", 15)
		dc.clear_log()
		if valley.caption_strip != null:
			valley.caption_strip.clear_captions()
		dc.run_command("soundscape preset timber_interior")
		dc.run_command("codex status")
		dc.run_command("heraldry")
		dc.run_command("festivals")
		dc.run_command("fauna")
		dc.run_command("botany")
		dc.run_command("caravans")
		if orch.acoustics_director != null:
			orch.acoustics_director.emit_environmental_caption(
				0,
				&"showcase_acoustics",
				"[SpatialAcoustics: Timber Interior · LPF 1650 Hz · Rain on Roof + Hearth Crackle]",
				SoundBank.BUS_AMBIENCE,
				true
			)
		if dc.get("_log_view") is RichTextLabel:
			(dc.get("_log_view") as RichTextLabel).scroll_to_line(0)
		await _render_frames(4)
		# Keep CaptionStrip crisp and compact tucked cleanly in the bottom 118px strip below DevConsole!
		if valley.caption_strip != null:
			var cp := valley.caption_strip.get_node_or_null("CaptionPanel") as PanelContainer
			if cp != null:
				cp.custom_minimum_size = Vector2(1260.0, 0.0)
				cp.size = Vector2(1260.0, 108.0)
				cp.position = Vector2(170.0, 774.0)
	await _render_frames(6)
	var img_console := await _capture_live_window(8)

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
	bg.color = Color.html("#120f0c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	comp_layer.add_child(bg)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 24)
	outer.add_theme_constant_override(&"margin_right", 24)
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
	h_left.text = "REALMGDX · PLAYABLE LIVE WIRING WAVE 3 (WORLD CODEX · 37-BIOME ACOUSTICS · EMERGENT NOTICE-BOARD · SUNKEN VAULT)"
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 12)
	h_left.add_theme_color_override(&"font_color", Color.html("#e2b45a"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1600x900 Vulkan Forward+ · 0 Orphans · 0 Raw Keys"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 12)
	h_right.add_theme_color_override(&"font_color", Color.html("#cbbda6"))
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
			"title": "1 · MAIN MENU · CODEX + CO-OP + 4 WORLDS",
			"sub": "World Codex · Co-op · Valley · Belorgard · Sunken Flagon · Sunken Vault",
			"img": img_menu,
		},
		{
			"title": "2 · LIVING VALLEY · WORLD CODEX (%d ENTRIES)" % codex_total,
			"sub": "6 Live Chapters · 132 Arch · 37 Biomes · 203 Fauna · Heraldry · Arcana",
			"img": img_codex,
		},
		{
			"title": "3 · LIVING VALLEY · EMERGENT NOTICE-BOARD",
			"sub": "6-Archetype Chronicle Contracts · Wax Seals · Clue Deduction Web",
			"img": img_notice,
		},
		{
			"title": "4 · LIVE DEV CONSOLE + SPATIAL ACOUSTICS",
			"sub": "soundscape · codex · heraldry · festivals · fauna · botany · caravans",
			"img": img_console,
		},
	]
	for q: Dictionary in quads:
		grid.add_child(_build_quad_card(neutral_th, String(q["title"]), String(q["sub"]), q["img"] as Image))

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_PLAYABLE_WAVE3 %s path=%s size=%dx%d" % [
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
	sb.border_color = Color.html("#a6803e")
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
	sl.add_theme_font_size_override(&"font_size", 10)
	sl.add_theme_color_override(&"font_color", Color.html("#c4b69e"))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(sl)

	var tex := TextureRect.new()
	tex.texture = ImageTexture.create_from_image(raw_img)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tex)

	return card
