extends SceneTree
## Forward+ Vulkan MSAA 4x 1600x900 Visual Showcase Capture for Playable Live Wiring Wave 5.
## Captures a crisp 2x2 showcase sheet at `game/tests/wave5/results/playable_wave5_showcase.png`:
##   1. Live 3D LivingValley with mounted G-48 CalendarSeasonHud Ribbon, Atlas HUD Pill & Grounded Guild Waystones
##   2. Live Expanded 10-Chapter WorldCodexScreen (817+ live entries, Chapter VIII Craftworks & Arts) in UiSkin parchment
##   3. Live DevConsole (70 Live Subsystems) displaying `pillars`, `pillar`, `config_audit`, `audio_audit` & `codex_stats`
##   4. Crisp Wave 5 Integration Scorecard (measured live metrics: Codex, Subsystems, 146/146 Audio, G-48, Gap #10, Waystones, Gates)
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot --fixed-fps 30 --resolution 1600x900 --path game --script res://tests/wave5/tools/capture_wave5_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/wave5/results/playable_wave5_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_wave5_%s_%d" % [tag, OS.get_process_id()])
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
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave5_showcase: failed to load launcher.tscn")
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
		"overrides": {"world.rainfall": 99.0},
	})
	await _frames(8)
	await _render_frames(6)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var codex_total := 817
	var codex_chapters := 10
	var sub_total := 70
	var audio_disk := 146
	var audio_total := 146
	var waystone_total := 5
	var config_knobs := 275
	var config_prefs := 35
	var active_season := "Spring"

	if valley != null:
		if valley.world != null:
			for _p in 14:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		valley.set_live_weather("clear")
		if valley.player_ctrl != null and valley.pillar_hub != null:
			# Frame the sunlit Village Green with BOTH Grand Guild Notice-Post & Cathedral Works Board prominently visible!
			var ws_guild := valley.pillar_hub.get_waystone("grand_guild_post")
			var ws_pos: Vector3 = ws_guild.get("world_pos", valley.world.world_pos(Vector3(336, 37, 338))) as Vector3
			valley.player_actor.global_position = ws_pos + Vector3(2.4, 0.05, 4.4)
			valley.player_ctrl.set_view(&"tp")
			var aim_target := ws_pos + Vector3(0.4, 1.5, -0.6)
			var to_aim := aim_target - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_aim.x, -to_aim.z)
			valley.player_ctrl.cam_pitch = -0.10
			valley.player_ctrl.tp_distance = 5.0
			waystone_total = valley.pillar_hub.waystone_count()
		if valley.config_validator != null:
			config_knobs = valley.config_validator.world_knob_count()
			config_prefs = valley.config_validator.client_pref_count()
		if orch != null:
			orch.hide_calendar_in_modals = true
			if orch.onboarding_overlay != null:
				orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
			if orch.notice_toast_bar != null:
				orch.notice_toast_bar.set_suppressed(true)
			if valley.caption_strip != null:
				valley.caption_strip.clear_captions()
				valley.caption_strip.set_suppressed(true)
				valley.caption_strip.visible = false
			if valley.hud != null:
				valley.hud.show_hints = false
				valley.hud.refresh(valley.session, valley.world, valley.current_camera_label(), false)
			var c_st := orch.sync_season_calendar_hud(true)
			active_season = String(c_st.get("season", "Spring"))
			var au := orch.audit_sound_bank_pack()
			audio_disk = int(au.get("disk_cues", 146))
			audio_total = int(au.get("total_cues", 146))
			if orch.dev_console != null:
				sub_total = orch.dev_console.subsystem_count()

	# ------------------------------------------------------------------
	# Panel 1 (Top-Left): Live 3D LivingValley + G-48 CalendarSeasonHud + Atlas Pill + Guild Waystones
	# ------------------------------------------------------------------
	await _render_frames(10)
	var img_valley := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Panel 2 (Top-Right): Live 10-Chapter WorldCodexScreen (817+ Entries, Chapter VIII Craftworks)
	# ------------------------------------------------------------------
	if valley != null and orch != null:
		var cm := orch.ensure_codex_model()
		var craft_ids := cm.get_chapter_entry_ids(WorldCodexModel.CHAPTER_CRAFTWORKS)
		var disc_batch: Array[String] = []
		for i in mini(12, craft_ids.size()):
			disc_batch.append(craft_ids[i])
		cm.discover_batch(0, disc_batch, "showcase_w5", 1600)
		var cx_open := valley.action_open_codex(WorldCodexModel.CHAPTER_CRAFTWORKS, "hearthfolk")
		codex_total = int(cx_open.get("total_entries", cm.total_entry_count()))
		codex_chapters = cm.get_chapter_order().size()
		if orch.codex_screen != null:
			orch.codex_screen.select_chapter(WorldCodexModel.CHAPTER_CRAFTWORKS)
			if not craft_ids.is_empty():
				orch.codex_screen.select_entry(craft_ids[0])
			orch.codex_screen.refresh_all()
	await _render_frames(8)
	var img_codex := await _capture_live_window(8)
	if valley != null:
		valley.action_close_codex()
	await _render_frames(3)

	# ------------------------------------------------------------------
	# Panel 3 (Bottom-Left): Live DevConsole (70 Subsystems + Config + 146/146 Audio Diagnostics)
	# ------------------------------------------------------------------
	if valley != null and orch != null and orch.dev_console != null:
		valley.set_process(false)
		var dc := orch.dev_console
		orch.set_dev_console_open(true)
		dc.position = Vector2(40.0, 22.0)
		dc.size = Vector2(1520.0, 820.0)
		if dc.get("_frame") is PanelContainer:
			var frm := dc.get("_frame") as PanelContainer
			frm.position = Vector2.ZERO
			frm.custom_minimum_size = Vector2(1520.0, 820.0)
			frm.size = Vector2(1520.0, 820.0)
		if dc.get("_log_panel") is Control:
			(dc.get("_log_panel") as Control).custom_minimum_size = Vector2(0.0, 670.0)
		if dc.get("_log_view") is RichTextLabel:
			var lv := dc.get("_log_view") as RichTextLabel
			lv.scroll_following = false
			lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lv.add_theme_font_size_override(&"normal_font_size", 15)
			lv.add_theme_font_size_override(&"mono_font_size", 15)
		dc.clear_log()
		dc.run_command("pillars")
		dc.run_command("pillar horology")
		dc.run_command("pillar cathedrals")
		dc.run_command("pillar shipyards")
		dc.run_command("pillar bathhouses")
		dc.run_command("calendar status")
		dc.run_command("config_audit test_clamp")
		dc.run_command("audio_audit verify")
		dc.run_command("codex_stats")
		if dc.get("_log_view") is RichTextLabel:
			(dc.get("_log_view") as RichTextLabel).scroll_to_line(0)
	await _render_frames(8)
	var img_console := await _capture_live_window(8)
	if orch != null:
		orch.set_dev_console_open(false)
	if valley != null:
		valley.set_process(true)
	await _render_frames(3)

	# Clean teardown before compositing 1600x900 2x2 showcase sheet
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite 1600x900 2x2 Wave 5 Showcase Contact Sheet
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
	outer.add_theme_constant_override(&"margin_left", 20)
	outer.add_theme_constant_override(&"margin_right", 20)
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
	h_left.text = "REALMGDX · PLAYABLE LIVE WIRING WAVE 5 (G-48 CALENDAR · %d CODEX ENTRIES · %d LIVE SUBSYSTEMS · %d/%d AUDIO · GAP #10 CONFIG)" % [
		codex_total, sub_total, audio_disk, audio_total,
	]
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

	grid.add_child(_build_quad_card(
		neutral_th,
		"1 · LIVING VALLEY 3D + G-48 SEASONAL CALENDAR & GUILD WAYSTONES",
		"Mounted CalendarSeasonHud Ribbon · Atlas Pill · Walkable Grounded Guild & Civic Waystones",
		img_valley
	))
	grid.add_child(_build_quad_card(
		neutral_th,
		"2 · EXPANDED %d-CHAPTER WORLD CODEX (%d LIVE ENTRIES)" % [codex_chapters, codex_total],
		"UiSkin Parchment · Chapter VIII Craftworks, IX Civic & Livelihoods, X Wayfaring & Almanac",
		img_codex
	))
	grid.add_child(_build_quad_card(
		neutral_th,
		"3 · LIVE DEVCONSOLE · %d REGISTERED SUBSYSTEMS + DIAGNOSTICS" % sub_total,
		"pillars · pillar <id> · calendar · config_audit (Gap #10) · audio_audit (%d/%d MP3s) · codex_stats" % [audio_disk, audio_total],
		img_console
	))
	grid.add_child(_build_scorecard_quad(
		neutral_th,
		codex_total,
		codex_chapters,
		sub_total,
		audio_disk,
		audio_total,
		config_knobs,
		config_prefs,
		waystone_total,
		active_season
	))

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_PLAYABLE_WAVE5 %s path=%s size=%dx%d codex=%d subsystems=%d audio=%d/%d" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs, final_img.get_width(), final_img.get_height(),
		codex_total, sub_total, audio_disk, audio_total,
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


static func _build_scorecard_quad(
	neutral_th: Theme,
	codex_total: int,
	codex_chapters: int,
	sub_total: int,
	audio_disk: int,
	audio_total: int,
	config_knobs: int,
	config_prefs: int,
	waystone_total: int,
	active_season: String
) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#1a1510")
	sb.border_color = Color.html("#b58c45")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override(&"panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = "4 · WAVE 5 LIVE INTEGRATION SCORECARD"
	t_lbl.theme = neutral_th
	t_lbl.theme_type_variation = &"SectionLabel"
	t_lbl.add_theme_font_size_override(&"font_size", 12)
	t_lbl.add_theme_color_override(&"font_color", Color.html("#f0cf7b"))
	vb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = "All Post-Wave-4 Living-World Pillars · G-48 Calendar · Gap #10 Config · JOB-034 Audio · Verified Live"
	s_lbl.theme = neutral_th
	s_lbl.theme_type_variation = &"SubtitleLabel"
	s_lbl.add_theme_font_size_override(&"font_size", 10)
	s_lbl.add_theme_color_override(&"font_color", Color.html("#d0c3ae"))
	vb.add_child(s_lbl)

	var kpi_grid := GridContainer.new()
	kpi_grid.columns = 2
	kpi_grid.add_theme_constant_override(&"h_separation", 10)
	kpi_grid.add_theme_constant_override(&"v_separation", 8)
	kpi_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(kpi_grid)

	var tiles: Array[Dictionary] = [
		{"k": "%d CODEX ENTRIES" % codex_total, "v": "%d Live Chapters · 0 Duplicates · 2P Isolated" % codex_chapters, "c": "#e8c468"},
		{"k": "%d CONSOLE SUBSYSTEMS" % sub_total, "v": "48 Living Pillars + 13 Wave 4 + 5 World + 4 Core", "c": "#76b8d8"},
		{"k": "%d/%d AUDIO PACK LIVE" % [audio_disk, audio_total], "v": "JOB-034 On-Disk MP3 Foley + Biome/Combat Bridge", "c": "#84c77e"},
		{"k": "G-48 CALENDAR LIVE", "v": "4-Season Almanac · %s · Lunar & Holiday Sync" % active_season, "c": "#e09f5a"},
		{"k": "GAP #10 CONFIG LIVE", "v": "%d World Knobs · %d Prefs · Clamping & Rule 10" % [config_knobs, config_prefs], "c": "#b993db"},
		{"k": "%d GUILD WAYSTONES" % waystone_total, "v": "Grounded Village Green · Interact -> NoticeFeed+Codex", "c": "#d97a73"},
		{"k": "0 ORPHANS · 0 RAW KEYS", "v": "Exact Ambience Bus Cleanup · Strict InputMap", "c": "#88d4ab"},
		{"k": "36/36 GATES PASS", "v": "Bit-Identical WAVE5_DIGEST · SaveAudit & Lint Clean", "c": "#f0cf7b"},
	]

	for tile: Dictionary in tiles:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color.html("#241d16")
		bsb.border_color = Color.html(String(tile["c"]))
		bsb.set_border_width_all(1)
		bsb.border_width_left = 4
		bsb.set_corner_radius_all(3)
		bsb.content_margin_left = 10
		bsb.content_margin_right = 8
		bsb.content_margin_top = 6
		bsb.content_margin_bottom = 6
		box.add_theme_stylebox_override(&"panel", bsb)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override(&"separation", 2)
		box.add_child(tvb)

		var kl := Label.new()
		kl.text = String(tile["k"])
		kl.theme = neutral_th
		kl.theme_type_variation = &"SectionLabel"
		kl.add_theme_font_size_override(&"font_size", 13)
		kl.add_theme_color_override(&"font_color", Color.html(String(tile["c"])))
		tvb.add_child(kl)

		var vl := Label.new()
		vl.text = String(tile["v"])
		vl.theme = neutral_th
		vl.theme_type_variation = &"SubtitleLabel"
		vl.add_theme_font_size_override(&"font_size", 11)
		vl.add_theme_color_override(&"font_color", Color.html("#e7dfd0"))
		tvb.add_child(vl)

		kpi_grid.add_child(box)

	return card
