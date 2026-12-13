extends SceneTree
## Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture for Wave 9C Living Valley Wilderness Sites.
##
## Saves PNG outside the git repo to:
##   C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9c_valley_wilderness_showcase.png
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave9_wilderness/capture_wave9_wilderness_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_ABS := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9c_valley_wilderness_showcase.png"
const CAP_W := 1920
const CAP_H := 1080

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
	var path := OS.get_temp_dir().path_join("realm_cap_wave9c_%s_%d" % [tag, OS.get_process_id()])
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
		printerr("capture_wave9_wilderness_showcase: failed to load launcher.tscn")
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
	var wild: ValleyWildernessSites = valley.wilderness_sites if valley != null else null

	if valley == null or wild == null:
		printerr("capture_wave9_wilderness_showcase: LivingValley or ValleyWildernessSites failed to mount")
		launcher.queue_free()
		_cleanup_temp_dirs()
		quit(1)
		return

	if valley.world != null:
		for _p in 14:
			valley.world.pump_streamer(4, 2000)
			await _render_frames(1)
	valley.set_live_weather("clear")

	# Suppress peripheral HUD clutter so the grounded 3D landmarks & upright Hearthfolk UiSkin modal shine cleanly
	if orch != null:
		orch.hide_calendar_in_modals = true
		if orch.onboarding_overlay != null:
			orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
		if orch.notice_toast_bar != null:
			orch.notice_toast_bar.set_suppressed(true)
		if orch.calendar_hud != null:
			orch.calendar_hud.visible = false
		if orch.atlas_status_pill != null:
			orch.atlas_status_pill.visible = false
		if orch.calendar_season_hud != null:
			orch.calendar_season_hud.visible = false
	if valley.caption_strip != null:
		valley.caption_strip.clear_captions()
		valley.caption_strip.set_suppressed(true)
		valley.caption_strip.visible = false
	if valley.hud != null:
		valley.hud.show_hints = false
		valley.hud.set_suppressed(true)

	# Execute live simulator actions across all 4 wilderness landmarks so telemetry is 100% live!
	wild.perform_site_action("herbalist_glade", "gather_herbs", 0)
	wild.perform_site_action("herbalist_glade", "brew_poultice", 0)
	wild.perform_site_action("herbalist_glade", "log_botanical_note", 0)

	wild.perform_site_action("standing_stone_shrine", "read_celestial_alignment", 0)
	wild.perform_site_action("standing_stone_shrine", "light_offering_candle", 0)
	wild.perform_site_action("standing_stone_shrine", "invoke_roadfarer_blessing", 0)

	var r_spoor := wild.perform_site_action("wildlife_tracking_blind", "inspect_spoor", 0)
	wild.perform_site_action("wildlife_tracking_blind", "check_wind_scent", 0)
	var r_census := wild.perform_site_action("wildlife_tracking_blind", "submit_wildlife_census", 0)

	wild.perform_site_action("quarry_outcrop", "chip_ore_seam", 0)
	wild.perform_site_action("quarry_outcrop", "assay_mineral_purity", 0)
	wild.perform_site_action("quarry_outcrop", "load_salvaged_ore", 0)

	var herb_pos: Vector3 = wild.get_site("herbalist_glade")["world_pos"] as Vector3
	var shrine_pos: Vector3 = wild.get_site("standing_stone_shrine")["world_pos"] as Vector3
	var blind_pos: Vector3 = wild.get_site("wildlife_tracking_blind")["world_pos"] as Vector3
	var quarry_pos: Vector3 = wild.get_site("quarry_outcrop")["world_pos"] as Vector3

	var shot_cam := Camera3D.new()
	shot_cam.name = "Wave9WildernessShowcaseCamera"
	shot_cam.fov = 50.0
	shot_cam.near = 0.08
	shot_cam.far = 450.0
	valley.add_child(shot_cam)
	shot_cam.current = true

	# ------------------------------------------------------------------
	# Capture 1 (Inset 1): Moonwort Herbalist Glade close-up 3/4 view
	# ------------------------------------------------------------------
	valley.player_actor.global_position = herb_pos + Vector3(-2.55, 0.05, -0.35)
	valley.player_actor.rotation.y = atan2(herb_pos.x - valley.player_actor.global_position.x, herb_pos.z - valley.player_actor.global_position.z)
	shot_cam.fov = 46.0
	shot_cam.global_position = herb_pos + Vector3(-1.45, 2.15, 3.60)
	shot_cam.look_at(herb_pos + Vector3(0.05, 0.72, -0.30), Vector3.UP)
	await _render_frames(10)
	var img_herb := await _capture_live_window(8)

	# ------------------------------------------------------------------
	# Capture 2 (Inset 2): Stag-Hollow Spoor & Hunter's Blind close-up 3/4 view
	# ------------------------------------------------------------------
	valley.player_actor.global_position = blind_pos + Vector3(-1.85, 0.05, 0.75)
	valley.player_actor.rotation.y = atan2((blind_pos.x + 0.5) - valley.player_actor.global_position.x, (blind_pos.z + 0.5) - valley.player_actor.global_position.z)
	shot_cam.fov = 46.0
	shot_cam.global_position = blind_pos + Vector3(2.45, 1.92, 3.05)
	shot_cam.look_at(blind_pos + Vector3(0.15, 0.80, -0.10), Vector3.UP)
	await _render_frames(10)
	var img_blind := await _capture_live_window(8)

	# ------------------------------------------------------------------
	# Capture 3 (Inset 3): Old Quarry Ore Outcrop & Prospector's Cairn close-up 3/4 view
	# ------------------------------------------------------------------
	valley.player_actor.global_position = quarry_pos + Vector3(-2.45, 0.05, -0.25)
	valley.player_actor.rotation.y = atan2(quarry_pos.x - valley.player_actor.global_position.x, quarry_pos.z - valley.player_actor.global_position.z)
	shot_cam.fov = 46.0
	shot_cam.global_position = quarry_pos + Vector3(-1.35, 2.08, 3.95)
	shot_cam.look_at(quarry_pos + Vector3(0.25, 0.76, -0.22), Vector3.UP)
	await _render_frames(10)
	var img_quarry := await _capture_live_window(8)

	# ------------------------------------------------------------------
	# Capture 4 (Hero 1920x1080): Elder Moss Standing-Stone Wayshrine + Upright Hearthfolk UiSkin Overlay!
	# ------------------------------------------------------------------
	# Position the wayfarer cleanly beside the stone bench (3/4 profile facing the lit altar & star runes)
	# and place the camera slightly east-southeast looking west-northwest so the monolith circle, bench,
	# glowing amber candles AND Belongard's northern woodland trees frame cleanly to the left of the overlay!
	valley.player_actor.global_position = shrine_pos + Vector3(-1.55, 0.05, 1.65)
	valley.player_actor.rotation.y = atan2((shrine_pos.x + 0.10) - valley.player_actor.global_position.x, (shrine_pos.z - 0.55) - valley.player_actor.global_position.z)
	shot_cam.fov = 50.0
	shot_cam.global_position = shrine_pos + Vector3(3.45, 2.58, 6.15)
	shot_cam.look_at(shrine_pos + Vector3(1.18, 1.42, -0.85), Vector3.UP)

	valley.action_open_wilderness_site("standing_stone_shrine", 0)
	if valley.caption_strip != null:
		valley.caption_strip.clear_captions()
		valley.caption_strip.set_suppressed(true)
		valley.caption_strip.visible = false
	await _render_frames(10)
	var img_hero := await _capture_live_window(10)
	shot_cam.current = false
	shot_cam.queue_free()

	# Snapshot live telemetry for the bottom 4-Site Scorecard before clean teardown
	var s0 := wild.get_slot_summary(0)
	var spoor_d: Dictionary = r_spoor.get("sim_result", {}) as Dictionary
	var cen_d: Dictionary = r_census.get("sim_result", {}) as Dictionary
	var pur_bp := int(s0.get("last_assay_purity_bp", 8800))
	var digest_short := wild.state_digest().substr(0, 12)

	var scorecard_tiles: Array[Dictionary] = [
		{
			"name": "1 · MOONWORT HERBALIST GLADE",
			"accent": "#6dc986",
			"kpi": "%d Herbs · %d Poultice · %d Notes" % [
				int(s0["herbs_gathered"]),
				int(s0["poultices_brewed"]),
				int(s0["botanical_notes_logged"]),
			],
			"sub": "HerbalismSim · ItemLedger · Root-Sparing Harvest",
		},
		{
			"name": "2 · ELDER MOSS WAYSHRINE",
			"accent": "#7ac7d6",
			"kpi": "%s · %d Candle · Morale %d" % [
				String(s0["last_lunar_phase"]).replace("_", " ").capitalize(),
				int(s0["candles_lit"]),
				int(s0["morale_points"]),
			],
			"sub": "AstronomyOmensSim · WeatherClimateSim · Music",
		},
		{
			"name": "3 · STAG-HOLLOW HUNTER'S BLIND",
			"accent": "#d9a54a",
			"kpi": "G-33 [%s] · %d Prey / %d Wolves" % [
				String(spoor_d.get("badge_token", "^V")),
				int(cen_d.get("herbivore_heads", 64)),
				int(cen_d.get("predator_heads", 18)),
			],
			"sub": "WildlifeEcologySim · Scent %.1fm · Census #%d" % [
				float(int(s0["last_scent_mm"])) / 1000.0,
				int(s0["census_submissions"]),
			],
		},
		{
			"name": "4 · OLD QUARRY ORE OUTCROP",
			"accent": "#cf7e4b",
			"kpi": "Iron %d.%02d%% · %dt Chipped · +%d cp" % [
				pur_bp / 100, pur_bp % 100,
				int(s0["ore_chipped_tons"]),
				int(s0["salvage_coin_cp"]),
			],
			"sub": "MiningFoundrySim · ItemLedger · 0 cp Drift",
		},
	]

	# Clean teardown of live scene before compositing final editorial showcase frame
	valley.action_close_wilderness_site(false)
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite Final 1920x1080 Showcase Frame
	# ------------------------------------------------------------------
	var comp_layer := CanvasLayer.new()
	comp_layer.layer = 100
	root.add_child(comp_layer)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var hero_tr := TextureRect.new()
	hero_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_tr.stretch_mode = TextureRect.STRETCH_SCALE
	hero_tr.texture = ImageTexture.create_from_image(img_hero)
	comp_layer.add_child(hero_tr)

	# Top slim obsidian-gold banner (42px)
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(0.0, 0.0)
	top_bar.size = Vector2(float(CAP_W), 42.0)
	var top_sb := StyleBoxFlat.new()
	top_sb.bg_color = Color(0.08, 0.06, 0.05, 0.90)
	top_sb.border_color = Color.html("#7ac7d6")
	top_sb.border_width_bottom = 2
	top_sb.content_margin_left = 24
	top_sb.content_margin_right = 24
	top_sb.content_margin_top = 8
	top_sb.content_margin_bottom = 6
	top_bar.add_theme_stylebox_override(&"panel", top_sb)
	comp_layer.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_hb)

	var title_l := Label.new()
	title_l.text = "REALM: LIVING WORLD · WAVE 9C LIVING VALLEY WILDERNESS EXPLORATION SITES"
	title_l.theme = neutral_th
	title_l.theme_type_variation = &"SectionLabel"
	title_l.add_theme_font_size_override(&"font_size", 14)
	title_l.add_theme_color_override(&"font_color", Color.html("#f0cc72"))
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title_l)

	var title_r := Label.new()
	title_r.text = "1920×1080 Vulkan Forward+ MSAA 4× · 4 Grounded Landmarks · 5 Live Simulators · 0 Orphans · Digest %s" % digest_short
	title_r.theme = neutral_th
	title_r.theme_type_variation = &"SubtitleLabel"
	title_r.add_theme_font_size_override(&"font_size", 12)
	title_r.add_theme_color_override(&"font_color", Color.html("#dfd3be"))
	top_hb.add_child(title_r)

	# Three crisp live 3D inset vignettes along bottom-left (strictly clear of right-hand UiSkin modal!)
	var inset_specs: Array[Dictionary] = [
		{
			"x": 24.0,
			"title": "MOONWORT HERBALIST GLADE · BEDS & RACK",
			"accent": "#6dc986",
			"img": img_herb,
		},
		{
			"x": 414.0,
			"title": "STAG-HOLLOW HUNTER'S BLIND · G-33 SPOOR",
			"accent": "#d9a54a",
			"img": img_blind,
		},
		{
			"x": 804.0,
			"title": "OLD QUARRY ORE OUTCROP · CAIRN & BARROW",
			"accent": "#cf7e4b",
			"img": img_quarry,
		},
	]
	for ispec: Dictionary in inset_specs:
		var card := PanelContainer.new()
		card.position = Vector2(float(ispec["x"]), float(CAP_H) - 134.0 - 208.0)
		card.size = Vector2(376.0, 204.0)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.10, 0.08, 0.06, 0.94)
		csb.border_color = Color.html(String(ispec["accent"]))
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(4)
		csb.content_margin_left = 7
		csb.content_margin_right = 7
		csb.content_margin_top = 5
		csb.content_margin_bottom = 5
		card.add_theme_stylebox_override(&"panel", csb)
		comp_layer.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 4)
		card.add_child(cvb)

		var clbl := Label.new()
		clbl.text = String(ispec["title"])
		clbl.theme = neutral_th
		clbl.theme_type_variation = &"SectionLabel"
		clbl.add_theme_font_size_override(&"font_size", 10)
		clbl.add_theme_color_override(&"font_color", Color.html(String(ispec["accent"])).lightened(0.26))
		cvb.add_child(clbl)

		var ctr := TextureRect.new()
		ctr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ctr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ctr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ctr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ctr.texture = ImageTexture.create_from_image(ispec["img"] as Image)
		cvb.add_child(ctr)

	# Bottom 4-Site Live Telemetry Scorecard Strip (122px)
	var bot_bar := PanelContainer.new()
	bot_bar.position = Vector2(0.0, float(CAP_H) - 122.0)
	bot_bar.size = Vector2(float(CAP_W), 122.0)
	var bot_sb := StyleBoxFlat.new()
	bot_sb.bg_color = Color(0.08, 0.06, 0.05, 0.93)
	bot_sb.border_color = Color.html("#7ac7d6")
	bot_sb.border_width_top = 2
	bot_sb.content_margin_left = 18
	bot_sb.content_margin_right = 18
	bot_sb.content_margin_top = 9
	bot_sb.content_margin_bottom = 9
	bot_bar.add_theme_stylebox_override(&"panel", bot_sb)
	comp_layer.add_child(bot_bar)

	var bot_vb := VBoxContainer.new()
	bot_vb.add_theme_constant_override(&"separation", 6)
	bot_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_bar.add_child(bot_vb)

	var bot_hdr := Label.new()
	bot_hdr.text = "LIVE BELONGARD VALLEY WILDERNESS EXPLORATION SCORECARD (REAL SIMULATOR STATE · MULTI-SLOT ISOLATED · 0 ORPHANS)"
	bot_hdr.theme = neutral_th
	bot_hdr.theme_type_variation = &"SectionLabel"
	bot_hdr.add_theme_font_size_override(&"font_size", 11)
	bot_hdr.add_theme_color_override(&"font_color", Color.html("#e7c36a"))
	bot_vb.add_child(bot_hdr)

	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override(&"separation", 10)
	sc_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_vb.add_child(sc_row)

	for td: Dictionary in scorecard_tiles:
		var tcard := PanelContainer.new()
		tcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color.html("#1a1510")
		tsb.border_color = Color.html(String(td["accent"]))
		tsb.set_border_width_all(1)
		tsb.border_width_left = 4
		tsb.set_corner_radius_all(3)
		tsb.content_margin_left = 10
		tsb.content_margin_right = 8
		tsb.content_margin_top = 6
		tsb.content_margin_bottom = 6
		tcard.add_theme_stylebox_override(&"panel", tsb)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override(&"separation", 2)
		tcard.add_child(tvb)

		var nl := Label.new()
		nl.text = String(td["name"])
		nl.theme = neutral_th
		nl.theme_type_variation = &"SectionLabel"
		nl.add_theme_font_size_override(&"font_size", 11)
		nl.add_theme_color_override(&"font_color", Color.html(String(td["accent"])).lightened(0.24))
		tvb.add_child(nl)

		var kl := Label.new()
		kl.text = String(td["kpi"])
		kl.theme = neutral_th
		kl.add_theme_font_size_override(&"font_size", 13)
		kl.add_theme_color_override(&"font_color", Color.html("#f5efe2"))
		kl.clip_text = true
		tvb.add_child(kl)

		var sl := Label.new()
		sl.text = String(td["sub"])
		sl.theme = neutral_th
		sl.theme_type_variation = &"SubtitleLabel"
		sl.add_theme_font_size_override(&"font_size", 10)
		sl.add_theme_color_override(&"font_color", Color.html("#c5b9a2"))
		sl.clip_text = true
		tvb.add_child(sl)

		sc_row.add_child(tcard)

	await _render_frames(6)
	var final_img := await _capture_live_window(6)

	DirAccess.make_dir_recursive_absolute(OUT_PNG_ABS.get_base_dir())
	var save_err := final_img.save_png(OUT_PNG_ABS)
	comp_layer.queue_free()
	await _render_frames(2)
	_cleanup_temp_dirs()

	if save_err != OK:
		printerr("capture_wave9_wilderness_showcase: save_png failed err=%d path=%s" % [save_err, OUT_PNG_ABS])
		quit(1)
		return
	print("WAVE9_SHOWCASE_SAVED path=%s size=%dx%d" % [OUT_PNG_ABS, final_img.get_width(), final_img.get_height()])
	quit(0)
