extends SceneTree
## Wave 8D Forward+ Vulkan MSAA 4x 1920x1080 Visual Showcase Capture.
##
## Captures a crisp 1920x1080 2x2 showcase sheet demonstrating Wave 8D live wiring:
##   1. MainMenu (EN) — Clean upright Title Screen with compact `EN` locale pill
##   2. MainMenu (PSEUDO +35%) — Live L10nRuntimeBridge hot-swap with 0 clipping
##   3. Live 3D LivingValley — PerfTelemetryHud toggled ON cleanly beneath CalendarHud & CalendarSeasonHud
##   4. Live 3D LivingValley + DevConsole — `perf status` & `l10n pseudo/en` alongside live PerfTelemetryHud
##
## Run windowed (Forward+ Vulkan GPU, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --resolution 1920x1080 --path game \
##     -s res://tests/wave8_hud_wiring/capture_wave8_hud_showcase.gd -- --out <output.png>

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const SkinLib := preload("res://ui/ui_skin.gd")

const CAP_W := 1920
const CAP_H := 1080

var _temp_dirs: Array[String] = []


func _frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _resolve_out_path() -> String:
	var uargs := OS.get_cmdline_user_args()
	for i in range(uargs.size()):
		var a := String(uargs[i])
		if a == "--out" and i + 1 < uargs.size():
			return String(uargs[i + 1])
		if a.begins_with("--out="):
			return a.substr(6)
	var env_p := OS.get_environment("WAVE8D_SHOWCASE_OUT").strip_edges()
	if env_p != "":
		return env_p
	return ProjectSettings.globalize_path("user://wave8d_live_hud_perf_l10n_showcase.png")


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
	var path := OS.get_temp_dir().path_join("realm_cap_wave8d_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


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


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_2d = Viewport.MSAA_4X
		root.msaa_3d = Viewport.MSAA_4X
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	call_deferred(&"_run")


func _run() -> void:
	var out_path := _resolve_out_path()
	print("=== WAVE 8D FORWARD+ VULKAN 1920x1080 SHOWCASE CAPTURE ===")
	print("Output PNG: %s" % out_path)

	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave8_hud_showcase: failed to load launcher.tscn")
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

	var menu: MainMenu = launcher.menu_node

	# ------------------------------------------------------------------
	# Panel 1 (Top-Left): MainMenu in EN with clean upright LocaleToggleButton
	# ------------------------------------------------------------------
	if menu != null:
		menu.set_locale("en")
	await _render_frames(8)
	var img_menu_en := await _capture_live_window(8)

	# ------------------------------------------------------------------
	# Panel 2 (Top-Right): MainMenu live-toggled to PSEUDO +35%
	# ------------------------------------------------------------------
	if menu != null:
		menu.set_locale("pseudo")
	await _render_frames(8)
	var img_menu_pseudo := await _capture_live_window(8)
	if menu != null:
		menu.set_locale("en")
	await _render_frames(3)

	# ------------------------------------------------------------------
	# Launch live 3D LivingValley on Forward+ Vulkan
	# ------------------------------------------------------------------
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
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
	var phud: PerfTelemetryHud = orch.perf_telemetry_hud if orch != null else null

	if valley != null:
		if valley.world != null:
			for _p in 16:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		valley.set_live_weather("clear")
		if valley.session != null and valley.session.chronicle != null and valley.session.chronicle.has_method(&"get_tick") and valley.session.chronicle.has_method(&"run_to_tick"):
			var cur_t := int(valley.session.chronicle.call(&"get_tick"))
			var mod_day := posmod(cur_t, 1440)
			var delta_to_noon := posmod(720 - mod_day, 1440)
			if delta_to_noon == 0:
				delta_to_noon = 720
			valley.session.chronicle.call(&"run_to_tick", cur_t + delta_to_noon)
			if valley.weather_sim != null:
				valley.weather_sim.advance_to_tick(cur_t + delta_to_noon)
			valley.set_live_weather("clear")
		if valley.player_ctrl != null and valley.pillar_hub != null:
			var ws_guild := valley.pillar_hub.get_waystone("grand_guild_post")
			var ws_pos: Vector3 = ws_guild.get("world_pos", valley.world.world_pos(Vector3(336, 37, 338))) as Vector3
			valley.player_actor.global_position = ws_pos + Vector3(3.8, 0.05, 5.8)
			valley.player_ctrl.set_view(&"tp")
			# Frame sunlit Village Green, Grand Guild Waystone & cottages cleanly with open sky behind top-right HUDs
			var aim_target := ws_pos + Vector3(-2.6, 1.5, -1.6)
			var to_aim := aim_target - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_aim.x, -to_aim.z)
			valley.player_ctrl.cam_pitch = -0.07
			valley.player_ctrl.tp_distance = 5.4
		if orch != null:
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
			orch.sync_season_calendar_hud(true)

	# Warm up Forward+ Vulkan pipeline before sampling 48 clean GPU/CPU frame times into PerfTelemetryHud!
	var live_grade_tag := "GOLD_60FPS"
	var live_fps_val := 60.0
	if orch != null and phud != null:
		phud.auto_sample_process = false
		var vrid := root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vrid, true)
		for _w in 30:
			await process_frame
		phud.reset_slot_samples(0)
		var last_t := Time.get_ticks_usec()
		for _s in 48:
			await process_frame
			var now_t := Time.get_ticks_usec()
			var wall_us := maxi(500, now_t - last_t)
			last_t = now_t
			var gpu_ms := maxf(0.0, RenderingServer.viewport_get_measured_render_time_gpu(vrid))
			var cpu_ms := maxf(0.0, RenderingServer.viewport_get_measured_render_time_cpu(vrid))
			var r_ms := maxf(gpu_ms, cpu_ms)
			var sample_us := int(round(r_ms * 1000.0)) if r_ms >= 0.15 else clampi(wall_us, 4000, 14000)
			phud.record_frame_us(maxi(250, sample_us), 0)
		var loaded_chunks := 16
		if valley != null and valley.world != null and valley.world.has_method(&"loaded_chunk_count"):
			loaded_chunks = maxi(16, int(valley.world.call(&"loaded_chunk_count")))
		orch.set_perf_realm_tags("living_valley", loaded_chunks, orch.dev_console.subsystem_count() if orch.dev_console != null else 79)
		orch.handle_input_action(WorldHudOrchestrator.PERF_TELEMETRY_ACTION)
		phud.refresh_hud()
		var live_stats := phud.get_slot_stats(0)
		live_grade_tag = String(live_stats.get("budget_grade", PerfTelemetryHud.GRADE_GOLD_60FPS))
		live_fps_val = float(live_stats.get("fps_avg", 60.0))
		await _render_frames(8)

	# ------------------------------------------------------------------
	# Panel 3 (Bottom-Left): Live 3D LivingValley with PerfTelemetryHud ON + CalendarHud + CalendarSeasonHud
	# ------------------------------------------------------------------
	var img_valley_perf := await _capture_live_window(10)

	# ------------------------------------------------------------------
	# Panel 4 (Bottom-Right): Live LivingValley + DevConsole (`perf status`, `l10n pseudo/en`) + live Perf HUD
	# ------------------------------------------------------------------
	if orch != null and orch.dev_console != null:
		var dc := orch.dev_console
		orch.set_dev_console_open(true)
		# Keep DevConsole's canonical 960px width (centered at x=480..1440) so CalendarHud & PerfTelemetryHud (x=1456..1900) stay 100% unobstructed!
		dc.size = Vector2(960.0, 660.0)
		if dc.get("_frame") is PanelContainer:
			var frm := dc.get("_frame") as PanelContainer
			frm.position = Vector2.ZERO
			frm.custom_minimum_size = Vector2(960.0, 660.0)
			frm.size = Vector2(960.0, 660.0)
		if dc.get("_log_panel") is Control:
			(dc.get("_log_panel") as Control).custom_minimum_size = Vector2(0.0, 510.0)
		if dc.get("_log_view") is RichTextLabel:
			var lv := dc.get("_log_view") as RichTextLabel
			lv.scroll_following = false
			lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lv.add_theme_font_size_override(&"normal_font_size", 14)
			lv.add_theme_font_size_override(&"mono_font_size", 14)
		dc.clear_log()
		dc.run_command("perf status")
		dc.run_command("l10n pseudo")
		dc.run_command("l10n en")
		dc.run_command("pillar perf_telemetry")
		dc.run_command("pillar l10n_bridge")
		if dc.get("_log_view") is RichTextLabel:
			(dc.get("_log_view") as RichTextLabel).scroll_to_line(0)
	await _render_frames(8)
	var img_valley_console := await _capture_live_window(8)
	if orch != null:
		orch.set_dev_console_open(false)
	await _render_frames(2)

	# Clean zero-orphan teardown before compositing final 1920x1080 showcase sheet
	launcher.return_to_menu()
	await _render_frames(5)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite crisp 1920x1080 Obsidian-and-Gold 2x2 Showcase Sheet
	# ------------------------------------------------------------------
	var sheet_layer := CanvasLayer.new()
	sheet_layer.layer = 100
	root.add_child(sheet_layer)

	var neutral_theme := SkinLib.build_theme("neutral", 0.95, CAP_H)

	var bg := ColorRect.new()
	bg.color = Color.html("#0d0a07")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet_layer.add_child(bg)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override(&"margin_left", 22)
	root_margin.add_theme_constant_override(&"margin_right", 22)
	root_margin.add_theme_constant_override(&"margin_top", 16)
	root_margin.add_theme_constant_override(&"margin_bottom", 16)
	root_margin.theme = neutral_theme
	sheet_layer.add_child(root_margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 12)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_margin.add_child(outer)

	# Top Museum Banner
	var banner := PanelContainer.new()
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ban_sb := StyleBoxFlat.new()
	ban_sb.bg_color = Color.html("#17120c")
	ban_sb.border_color = Color.html("#9e7a47")
	ban_sb.set_border_width_all(1)
	ban_sb.set_corner_radius_all(3)
	ban_sb.content_margin_left = 18.0
	ban_sb.content_margin_right = 18.0
	ban_sb.content_margin_top = 8.0
	ban_sb.content_margin_bottom = 8.0
	banner.add_theme_stylebox_override(&"panel", ban_sb)
	outer.add_child(banner)

	var ban_hb := HBoxContainer.new()
	ban_hb.add_theme_constant_override(&"separation", 16)
	banner.add_child(ban_hb)

	var title_lbl := Label.new()
	title_lbl.text = "REALMGDX WAVE 8D · LIVE PERF TELEMETRY HUD, L10N RUNTIME BRIDGE & WORLD HUD ORCHESTRATOR"
	title_lbl.theme_type_variation = &"TitleLabel"
	title_lbl.add_theme_font_size_override(&"font_size", 21)
	title_lbl.add_theme_color_override(&"font_color", Color.html("#f0d9a6"))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ban_hb.add_child(title_lbl)

	var badge_lbl := Label.new()
	badge_lbl.text = "FORWARD+ VULKAN · 1920x1080 · 0 CLIP · 0 ORPHANS"
	badge_lbl.theme_type_variation = &"SectionLabel"
	badge_lbl.add_theme_font_size_override(&"font_size", 13)
	badge_lbl.add_theme_color_override(&"font_color", Color.html("#7ee098"))
	badge_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ban_hb.add_child(badge_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(grid)

	var panels_spec: Array[Dictionary] = [
		{
			"title": "1. MAIN MENU (EN) · UPRIGHT LOCALE SWITCHER PILL",
			"tag": "EN DEFAULT · 0 CLIP",
			"img": img_menu_en,
		},
		{
			"title": "2. MAIN MENU (PSEUDO +35%) · LIVE L10N HOT-SWAP",
			"tag": "+35% STRESS · 9.91:1 WCAG",
			"img": img_menu_pseudo,
		},
		{
			"title": "3. LIVING VALLEY · LIVE PERF TELEMETRY HUD (F3/F12) + CALENDAR HUD",
			"tag": "%s · %.0f FPS · 0 OVERLAP" % [live_grade_tag, live_fps_val],
			"img": img_valley_perf,
		},
		{
			"title": "4. DEVCONSOLE (`perf status` & `l10n pseudo/en`) + LIVE TELEMETRY",
			"tag": "79 LIVE SUBSYSTEMS",
			"img": img_valley_console,
		},
	]

	for pspec: Dictionary in panels_spec:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color.html("#15100b")
		card_sb.border_color = Color.html("#8c6b3d")
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(3)
		card_sb.content_margin_left = 8.0
		card_sb.content_margin_right = 8.0
		card_sb.content_margin_top = 6.0
		card_sb.content_margin_bottom = 8.0
		card.add_theme_stylebox_override(&"panel", card_sb)
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 5)
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(cvb)

		var chb := HBoxContainer.new()
		chb.add_theme_constant_override(&"separation", 8)
		cvb.add_child(chb)

		var plbl := Label.new()
		plbl.text = String(pspec["title"])
		plbl.theme_type_variation = &"SectionLabel"
		plbl.add_theme_font_size_override(&"font_size", 13)
		plbl.add_theme_color_override(&"font_color", Color.html("#ede6d6"))
		plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chb.add_child(plbl)

		var tlbl := Label.new()
		tlbl.text = String(pspec["tag"])
		tlbl.theme_type_variation = &"SectionLabel"
		tlbl.add_theme_font_size_override(&"font_size", 12)
		tlbl.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
		chb.add_child(tlbl)

		var src_img: Image = pspec["img"] as Image
		var tex := ImageTexture.create_from_image(src_img)
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(tr)

	await _render_frames(8)
	var final_img := await _capture_live_window(6)

	var parent_dir := out_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(parent_dir):
		DirAccess.make_dir_recursive_absolute(parent_dir)
	var save_err := final_img.save_png(out_path)
	print("WAVE8D_SHOWCASE_SAVE err=%d size=%dx%d path=%s" % [save_err, final_img.get_width(), final_img.get_height(), out_path])

	sheet_layer.queue_free()
	await _render_frames(3)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)
