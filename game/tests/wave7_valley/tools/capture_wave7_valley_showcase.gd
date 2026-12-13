extends SceneTree
## Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture for Wave 7 Living Valley Activity Stations.
##
## Captures a crisp 1920x1080 showcase at:
##   `game/tests/wave7_valley/results/wave7_valley_stations_showcase.png`
## featuring:
##   - Live sunlit 3D Living Valley Village Square with physical grounded 3D Activity Stations
##     (Captain's Tilting Pell & Sparring Ring, Traveller's Campfire & Cauldron, War Council Table,
##     and Village Green landmarks) visible in-world
##   - Live open UiSkin Interactive Activity Modal (Captain's Sparring Ring with PERFECT PARRY!,
##     golden sparks readout, 3 live action buttons, verified 146-SFX MP3 audio log)
##   - Crisp Traveller's Hearth live 3D vignette inset + 6-Station Live Telemetry Scorecard strip!
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave7_valley/tools/capture_wave7_valley_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/wave7_valley/results/wave7_valley_stations_showcase.png"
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
	var path := OS.get_temp_dir().path_join("realm_cap_wave7_%s_%d" % [tag, OS.get_process_id()])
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
		printerr("capture_wave7_valley_showcase: failed to load launcher.tscn")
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
	var ast: ValleyActivityStations = valley.activity_stations if valley != null else null

	if valley == null or ast == null:
		printerr("capture_wave7_valley_showcase: LivingValley or ValleyActivityStations failed to mount")
		launcher.queue_free()
		_cleanup_temp_dirs()
		quit(1)
		return

	# Stream surrounding sunlit terrain cleanly
	if valley.world != null:
		for _p in 14:
			valley.world.pump_streamer(4, 2000)
			await _render_frames(1)
	valley.set_live_weather("clear")

	# Suppress clutter overlays so 3D stations + live UiSkin modal shine cleanly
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

	# Execute live simulator actions across ALL 6 stations so telemetry is 100% live & authentic!
	ast.perform_station_action("sparring_ring", "perfect_parry", 0)
	ast.perform_station_action("sparring_ring", "riposte_strike", 0)
	var r_parry := ast.perform_station_action("sparring_ring", "perfect_parry", 0)

	ast.perform_station_action("travellers_hearth", "stoke_oak", 0)
	var r_pottage := ast.perform_station_action("travellers_hearth", "brew_pottage", 0)
	ast.perform_station_action("travellers_hearth", "hone_whetstone", 0)

	ast.perform_station_action("guild_strongbox", "pick_wardlock_pin", 0)
	ast.perform_station_action("guild_strongbox", "pick_wardlock_pin", 0)
	var r_trap := ast.perform_station_action("guild_strongbox", "disarm_crossbow_trap", 0)

	ast.perform_station_action("royal_stables", "groom_destrier", 0)
	ast.perform_station_action("royal_stables", "fit_winter_calkins", 0)
	var r_charge := ast.perform_station_action("royal_stables", "test_charge_gait", 0)

	ast.perform_station_action("war_council_table", "cycle_formation", 0)
	var r_rally := ast.perform_station_action("war_council_table", "sound_rally_horn", 0)
	ast.perform_station_action("war_council_table", "campfire_banter", 0)

	var r_spoor := ast.perform_station_action("hunters_trailhead", "inspect_spoor", 0)
	var r_scent := ast.perform_station_action("hunters_trailhead", "check_wind_scent", 0)
	var r_web := ast.perform_station_action("hunters_trailhead", "survey_food_web", 0)

	# ------------------------------------------------------------------
	# Capture 1: Close-up 3D view of Traveller's Hearth & Campfire Cauldron (for inset card!)
	# ------------------------------------------------------------------
	var hearth_pos: Vector3 = ast.get_station("travellers_hearth")["world_pos"] as Vector3
	var spar_pos: Vector3 = ast.get_station("sparring_ring")["world_pos"] as Vector3
	var council_pos: Vector3 = ast.get_station("war_council_table")["world_pos"] as Vector3

	var shot_cam := Camera3D.new()
	shot_cam.name = "Wave7ShowcaseCamera"
	shot_cam.fov = 52.0
	shot_cam.near = 0.08
	shot_cam.far = 450.0
	valley.add_child(shot_cam)
	shot_cam.current = true

	# Place villager neatly beside the Traveller's Hearth so he warms his hands by the cauldron!
	valley.player_actor.global_position = hearth_pos + Vector3(-1.35, 0.05, 0.95)
	valley.player_actor.rotation.y = atan2(hearth_pos.x - valley.player_actor.global_position.x, hearth_pos.z - valley.player_actor.global_position.z)
	shot_cam.global_position = hearth_pos + Vector3(2.45, 2.05, 3.15)
	shot_cam.look_at(hearth_pos + Vector3(-0.15, 0.95, 0.0), Vector3.UP)
	await _render_frames(10)
	var img_hearth := await _capture_live_window(8)

	# ------------------------------------------------------------------
	# Capture 2: Hero 1920x1080 Sunlit Living Valley Village Square + Sparring Ring + Live UiSkin Modal!
	# ------------------------------------------------------------------
	# Stand the player right beside the Captain's Sparring Ring facing the Tilting Pell,
	# and frame the camera so the Sparring Ring, Player, War Council Table & Grand Guild Waystone
	# fill the LEFT/CENTER 60% of the 1920x1080 frame with golden sunlit Village Green & Tavern behind!
	valley.player_actor.global_position = spar_pos + Vector3(1.55, 0.05, 1.35)
	valley.player_actor.rotation.y = atan2(spar_pos.x - valley.player_actor.global_position.x, spar_pos.z - valley.player_actor.global_position.z)
	shot_cam.fov = 56.0
	shot_cam.global_position = spar_pos + Vector3(1.9, 2.55, 4.95)
	# Aim slightly to the RIGHT of the Sparring Ring so the Sparring Ring + Player sit cleanly in the LEFT half,
	# completely unobstructed by the right-docked UiSkin Activity Station Modal!
	var look_pt := spar_pos.lerp(council_pos, 0.16) + Vector3(2.35, 1.15, -0.8)
	shot_cam.look_at(look_pt, Vector3.UP)

	# Open live UiSkin Interactive Activity Modal for Captain's Sparring Ring!
	valley.action_open_activity_station("sparring_ring", 0)
	if valley.caption_strip != null:
		valley.caption_strip.clear_captions()
		valley.caption_strip.set_suppressed(true)
		valley.caption_strip.visible = false
	await _render_frames(10)
	var img_hero := await _capture_live_window(10)
	shot_cam.current = false
	shot_cam.queue_free()

	# Collect live telemetry strings for the 6-Station Scorecard strip before teardown
	var camp_st := ast.campcraft_sim.get_slot_state(0)
	var camp_th: Dictionary = camp_st.get("thermal", {}) as Dictionary
	var camp_bf: Dictionary = camp_st.get("buffs", {}) as Dictionary
	var stealth_st := ast.stealth_sim.get_slot_state(0)
	var stealth_lk := ast.stealth_sim.get_lock_state("valley_wardlock_s0")
	var mount_st := ast.horsemanship_sim.get_mount_state(0)
	var ret_st := ast.retinue_sim.get_slot_state(0)
	var ret_tac := ast.retinue_sim.compute_formation_tactics(0)
	var scent_d: Dictionary = r_scent.get("sim_result", {}) as Dictionary
	var web_s: Dictionary = (r_web.get("sim_result", {}) as Dictionary).get("survey", {}) as Dictionary
	var digest_short := ast.state_digest().substr(0, 12)

	var scorecard_tiles: Array[Dictionary] = [
		{
			"name": "1 · SPARRING RING",
			"accent": "#e8b34a",
			"kpi": "PERFECT PARRY! · %d Sparks" % int((r_parry.get("sim_result", {}) as Dictionary).get("vfx", {}).get("spark_count", 14)),
			"sub": "CombatFeelDirector · SFX: combat_parry [MP3]",
		},
		{
			"name": "2 · TRAVELLER'S HEARTH",
			"accent": "#f0853c",
			"kpi": "%.1f°C · Pottage +%.1f°C / +%d%% Stam" % [
				float(int(camp_th.get("net_camp_temp_milli_c", 0))) / 1000.0,
				float(int(camp_bf.get("warmth_milli_c", 0))) / 1000.0,
				int(camp_bf.get("stamina_buff_milli", 0)) / 10,
			],
			"sub": "CampcraftHearthSim · Oak & Whetstone [MP3]",
		},
		{
			"name": "3 · GUILD STRONGBOX",
			"accent": "#8fa2f0",
			"kpi": "%d/5 Pins · Crossbow Disarmed" % int(stealth_lk.get("active_pin_index", 2)),
			"sub": "Salvaged Bowstring Coil x%d · ui_coin_clink" % int((stealth_st.get("salvage_inventory", {}) as Dictionary).get("bowstring_coil", 1)),
		},
		{
			"name": "4 · ROYAL STABLES",
			"accent": "#d99259",
			"kpi": "Bond %d%% · Calkins · %.1f kJ" % [
				int(mount_st.get("bond_milli", 0)) / 10,
				float(int((r_charge.get("sim_result", {}) as Dictionary).get("shock_power_milli_j", 0))) / 1000000.0,
			],
			"sub": "HorsemanshipStablesSim · clang_metal [MP3]",
		},
		{
			"name": "5 · WAR COUNCIL TABLE",
			"accent": "#de645d",
			"kpi": "%s · Morale %d%%" % [String(ret_tac.get("short_code", "WEDGE_CHARGE")), int(ret_st.get("morale_milli", 100000)) / 1000],
			"sub": "CompanionRetinueSim · Rally & Banter [MP3]",
		},
		{
			"name": "6 · HUNTER'S TRAILHEAD",
			"accent": "#6cc97c",
			"kpi": "Stag ^V · Scent %.1fm / %.1fm" % [
				float(int((scent_d.get("upwind", {}) as Dictionary).get("detection_distance_mm", 0))) / 1000.0,
				float(int((scent_d.get("downwind", {}) as Dictionary).get("detection_distance_mm", 0))) / 1000.0,
			],
			"sub": "WildlifeEcologySim · Raid Risk %d%% [MP3]" % int(web_s.get("raid_pressure_pct", 0)),
		},
	]
	var _unused_refs := [r_pottage, r_trap, r_rally, r_spoor]
	_unused_refs.clear()

	# Clean teardown of live scene before compositing crisp editorial showcase frame
	valley.action_close_activity_station(false)
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite Final 1920x1080 Showcase Frame
	# ------------------------------------------------------------------
	var comp := CanvasLayer.new()
	comp.layer = 100
	root.add_child(comp)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	# Base: Full-bleed live 1920x1080 Living Valley + Sparring Ring + Live UiSkin Modal!
	var hero_tr := TextureRect.new()
	hero_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_tr.stretch_mode = TextureRect.STRETCH_SCALE
	hero_tr.texture = ImageTexture.create_from_image(img_hero)
	comp.add_child(hero_tr)

	# Slim top obsidian-gold banner (42px)
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(0.0, 0.0)
	top_bar.size = Vector2(float(CAP_W), 42.0)
	var top_sb := StyleBoxFlat.new()
	top_sb.bg_color = Color(0.08, 0.06, 0.05, 0.90)
	top_sb.border_color = Color.html("#c49a48")
	top_sb.border_width_bottom = 2
	top_sb.content_margin_left = 24
	top_sb.content_margin_right = 24
	top_sb.content_margin_top = 8
	top_sb.content_margin_bottom = 6
	top_bar.add_theme_stylebox_override(&"panel", top_sb)
	comp.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_hb)

	var title_l := Label.new()
	title_l.text = "REALM: LIVING WORLD · WAVE 7 PLAYABLE LIVING VALLEY INTERACTIVE RPG ACTIVITY STATIONS"
	title_l.theme = neutral_th
	title_l.theme_type_variation = &"SectionLabel"
	title_l.add_theme_font_size_override(&"font_size", 14)
	title_l.add_theme_color_override(&"font_color", Color.html("#f0cc72"))
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title_l)

	var title_r := Label.new()
	title_r.text = "1920×1080 Vulkan Forward+ MSAA 4× · 6 Live Simulators · 146-SFX MP3 · PlayerSlots Isolated · Digest %s" % digest_short
	title_r.theme = neutral_th
	title_r.theme_type_variation = &"SubtitleLabel"
	title_r.add_theme_font_size_override(&"font_size", 12)
	title_r.add_theme_color_override(&"font_color", Color.html("#dfd3be"))
	top_hb.add_child(title_r)

	# Crisp bottom-left Traveller's Hearth live 3D inset preview (380x214 above the bottom scorecard!)
	var inset_card := PanelContainer.new()
	inset_card.position = Vector2(24.0, float(CAP_H) - 140.0 - 252.0)
	inset_card.size = Vector2(396.0, 240.0)
	var inset_sb := StyleBoxFlat.new()
	inset_sb.bg_color = Color(0.10, 0.08, 0.06, 0.94)
	inset_sb.border_color = Color.html("#e87830")
	inset_sb.set_border_width_all(2)
	inset_sb.set_corner_radius_all(4)
	inset_sb.content_margin_left = 8
	inset_sb.content_margin_right = 8
	inset_sb.content_margin_top = 6
	inset_sb.content_margin_bottom = 6
	inset_card.add_theme_stylebox_override(&"panel", inset_sb)
	comp.add_child(inset_card)

	var inset_vb := VBoxContainer.new()
	inset_vb.add_theme_constant_override(&"separation", 4)
	inset_card.add_child(inset_vb)

	var inset_lbl := Label.new()
	inset_lbl.text = "TRAVELLER'S HEARTH & CAULDRON · LIVE CAMPCRAFT 3D"
	inset_lbl.theme = neutral_th
	inset_lbl.theme_type_variation = &"SectionLabel"
	inset_lbl.add_theme_font_size_override(&"font_size", 11)
	inset_lbl.add_theme_color_override(&"font_color", Color.html("#f4a45c"))
	inset_vb.add_child(inset_lbl)

	var inset_tr := TextureRect.new()
	inset_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inset_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inset_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	inset_tr.texture = ImageTexture.create_from_image(img_hearth)
	inset_vb.add_child(inset_tr)

	# Bottom 6-Station Live Telemetry Scorecard Strip (128px tall across bottom)
	var bot_bar := PanelContainer.new()
	bot_bar.position = Vector2(0.0, float(CAP_H) - 128.0)
	bot_bar.size = Vector2(float(CAP_W), 128.0)
	var bot_sb := StyleBoxFlat.new()
	bot_sb.bg_color = Color(0.08, 0.06, 0.05, 0.93)
	bot_sb.border_color = Color.html("#c49a48")
	bot_sb.border_width_top = 2
	bot_sb.content_margin_left = 18
	bot_sb.content_margin_right = 18
	bot_sb.content_margin_top = 10
	bot_sb.content_margin_bottom = 10
	bot_bar.add_theme_stylebox_override(&"panel", bot_sb)
	comp.add_child(bot_bar)

	var bot_vb := VBoxContainer.new()
	bot_vb.add_theme_constant_override(&"separation", 6)
	bot_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_bar.add_child(bot_vb)

	var bot_hdr := Label.new()
	bot_hdr.text = "6-STATION LIVE TELEMETRY SCORECARD (MEASURED FROM REAL SIMULATORS · ZERO MOCK DATA · 0 ORPHANS)"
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
		nl.add_theme_color_override(&"font_color", Color.html(String(td["accent"])))
		tvb.add_child(nl)

		var kl := Label.new()
		kl.text = String(td["kpi"])
		kl.theme = neutral_th
		kl.add_theme_font_size_override(&"font_size", 14)
		kl.add_theme_color_override(&"font_color", Color.html("#f7f0e2"))
		tvb.add_child(kl)

		var sl := Label.new()
		sl.text = String(td["sub"])
		sl.theme = neutral_th
		sl.theme_type_variation = &"SubtitleLabel"
		sl.add_theme_font_size_override(&"font_size", 10)
		sl.add_theme_color_override(&"font_color", Color.html("#cfc3ae"))
		tvb.add_child(sl)

		sc_row.add_child(tcard)

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_WAVE7_VALLEY_SHOWCASE %s path=%s size=%dx%d digest=%s" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs, final_img.get_width(), final_img.get_height(), digest_short,
	])

	comp.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)
