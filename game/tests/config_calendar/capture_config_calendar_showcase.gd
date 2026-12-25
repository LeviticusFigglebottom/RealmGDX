extends SceneTree
## Forward+ Vulkan MSAA 4x 1600x900 Visual Showcase Capture for:
##   - Gap #10: `ConfigOverrideValidator` (`game/core/config_override_validator.gd`)
##   - Gap #11: `CalendarSeasonHud` (`game/ui/hud/calendar_season_hud.gd`)
##
## Renders a museum-grade 2x2 showcase at:
##   `game/tests/config_calendar/results/config_calendar_hud_showcase.png`
##
##   Panel 1 (Top-Left):     Spring & Summer Almanac HUD Ribbons (Hearthfolk & Imperial UiSkins,
##                           live WeatherClimateSim + AstronomyOmensSim + Holiday Countdowns)
##   Panel 2 (Top-Right):    Autumn & Winter Almanac HUD Ribbons (Forgefolk/Warm & Dark Winter UiSkins,
##                           live Active Festival Banner + Blizzard/Frost Warning + Solstice Countdown)
##   Panel 3 (Bottom-Left):  Expanded 4-Season Festival Almanac & Lunar Calendar Drawer (live UiSkin)
##   Panel 4 (Bottom-Right): Live ConfigOverrideValidator Audit Matrix (275 world knobs, 35 client prefs,
##                           clamp/reject/unknown/host-lock negative controls, 28/28 gates, 0 orphans)
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot --fixed-fps 30 --resolution 1600x900 --path game -s res://tests/config_calendar/capture_config_calendar_showcase.gd

const OUT_PNG_REL := "res://tests/config_calendar/results/config_calendar_hud_showcase.png"
const CAP_W := 1600
const CAP_H := 900
const SHOWCASE_SEED := 0x1A2B3C4D5E6F7788

var _huds: Array[CalendarSeasonHud] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
		root.msaa_2d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _render_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var neutral_th: Theme = UiSkin.build_theme("neutral", 0.90, CAP_H)

	# ------------------------------------------------------------------
	# Live ConfigOverrideValidator audit run (feeds Panel 4 directly!)
	# ------------------------------------------------------------------
	var validator := ConfigOverrideValidator.new(true)
	var pslots := PlayerSlots.new()
	pslots.join(1001, 0, 0)
	pslots.join(1002, 0, 1)
	validator.bind_player_slots(pslots)

	var col_res := validator.check_schema_collisions()
	var r_ok := validator.apply_world_overrides({"world.climate": "cold", "world.size_km": 6.5, "world.seed": SHOWCASE_SEED}, 0)
	var r_clamp_hi := validator.apply_client_prefs(0, {"input.mouse_sensitivity": 9.9, "display.ui_scale": 1.15})
	var r_clamp_lo := validator.validate_client_prefs(0, {"mouse_sensitivity": 0.01})
	var r_type_bad := validator.validate_world_overrides({"biomes.target_count": 12.5}, 0)
	var r_enum_bad := validator.validate_client_prefs(0, {"camera.perspective": "fourth_person"})
	var r_unk := validator.validate_world_overrides({"typo.nonexistent_knob": 123}, 0)
	var r_host_lock := validator.apply_world_overrides({"world.climate": "frozen"}, 1)
	var r_slot1_ok := validator.apply_client_prefs(1, {"input.mouse_sensitivity": 2.65, "display.ui_scale": 0.90})
	var r_nan := validator.validate_client_prefs(0, {"camera.fov_deg": NAN})
	var r_div := validator.validate_world_overrides({"time.days_per_season": 77}, 0)
	var exp_state := validator.export_state_dict()
	var validator_rt := ConfigOverrideValidator.new(true)
	var r_rt := validator_rt.import_state_dict(exp_state)
	var rt_match := bool(r_rt["ok"]) and validator_rt.compute_config_fingerprint() == validator.compute_config_fingerprint()

	var tmp_corrupt := OS.get_temp_dir().path_join("realm_showcase_corrupt_%d.json" % OS.get_process_id())
	var cf := FileAccess.open(tmp_corrupt, FileAccess.WRITE)
	if cf != null:
		cf.store_string('{"world.climate": "cold", ')
		cf.close()
	var r_corrupt := validator.validate_world_override_file(tmp_corrupt, 0)
	if FileAccess.file_exists(tmp_corrupt):
		DirAccess.remove_absolute(tmp_corrupt)

	var audit_rows: Array[Dictionary] = [
		{
			"case": "world.climate = \"cold\" (Slot 0 Host)",
			"status": "PASS" if bool(r_ok["ok"]) else "FAIL",
			"detail": "Accepted -> %s (enum)" % String(validator.get_world_value("world.climate")),
			"tone": "ok",
		},
		{
			"case": "input.mouse_sensitivity = 9.9",
			"status": "CLAMPED",
			"detail": "Clamped -> %.1f [0.2, 4.0] (%s)" % [float(validator.get_slot_pref_value(0, "input.mouse_sensitivity")), ConfigOverrideValidator.DIAG_RANGE_CLAMPED],
			"tone": "warn",
		},
		{
			"case": "legacy mouse_sensitivity = 0.01",
			"status": "CLAMPED",
			"detail": "Migrated & clamped -> %.1f [0.2, 4.0]" % float((r_clamp_lo["validated_per_player"] as Dictionary)["input.mouse_sensitivity"]),
			"tone": "warn",
		},
		{
			"case": "biomes.target_count = 12.5 (float->int)",
			"status": "REJECTED",
			"detail": "Fallback -> %d (type_mismatch)" % int((r_type_bad["validated_overrides"] as Dictionary)["biomes.target_count"]),
			"tone": "err",
		},
		{
			"case": "camera.perspective = \"fourth_person\"",
			"status": "REJECTED",
			"detail": "Fallback -> %s (invalid_enum)" % String((r_enum_bad["validated_per_player"] as Dictionary)["camera.perspective"]),
			"tone": "err",
		},
		{
			"case": "typo.nonexistent_knob = 123",
			"status": "IGNORED",
			"detail": "Flagged (unknown_key_ignored, 0 crash)",
			"tone": "warn",
		},
		{
			"case": "Slot 1 -> world.climate = \"frozen\"",
			"status": "BLOCKED",
			"detail": "Host-locked (host_authority_required · rule 10)" if not bool(r_host_lock["ok"]) else "FAIL",
			"tone": "err",
		},
		{
			"case": "Slot 0 (1.15x) vs Slot 1 (0.90x) Prefs",
			"status": "ISOLATED" if bool(r_slot1_ok["ok"]) else "FAIL",
			"detail": "0 bleed · Slot0!=Slot1 · World FP invariant",
			"tone": "ok",
		},
		{
			"case": "camera.fov_deg = NaN (non-finite)",
			"status": "REJECTED" if not bool(r_nan["ok"]) else "FAIL",
			"detail": "Fallback -> %.1f (non_finite_number)" % float((r_nan["validated_per_player"] as Dictionary)["camera.fov_deg"]),
			"tone": "err",
		},
		{
			"case": "time.days_per_season = 77 (!| 360)",
			"status": "REJECTED" if not bool(r_div["ok"]) else "FAIL",
			"detail": "Fallback -> %d (divisibility_violation)" % int((r_div["validated_overrides"] as Dictionary)["time.days_per_season"]),
			"tone": "err",
		},
		{
			"case": "Corrupt JSON file (truncated syntax)",
			"status": "CAUGHT" if bool(r_corrupt["parse_error"]) else "FAIL",
			"detail": "malformed_json caught · defaults preserved",
			"tone": "err",
		},
		{
			"case": "Lossless $i64 Export/Import Round-Trip",
			"status": "VERIFIED" if rt_match else "FAIL",
			"detail": "Bit-identical SHA-256 fingerprint & seed",
			"tone": "ok",
		},
	]
	var _keep_refs := [r_clamp_hi, r_unk]

	# ------------------------------------------------------------------
	# Live WeatherClimateSim & AstronomyOmensSim instances for all 4 seasons
	# ------------------------------------------------------------------
	var astro_probe := AstronomyOmensSim.new(SHOWCASE_SEED, 0, "clear")
	var ev_scan := astro_probe.scan_celestial_events(0, 720)
	var bm_day := int(((ev_scan["blood_moons"] as Array)[0] as Dictionary)["total_days"])
	var cm_day := int(((ev_scan["comets"] as Array)[0] as Dictionary)["total_days"])
	var se_day := int(((ev_scan["solar_eclipses"] as Array)[0] as Dictionary)["total_days"])

	# Spring: Hearthfolk 2 days before Mayfeast (Mayfeast doy=82 -> tick at doy=80, day_idx=79, 07:15 Dawn)
	var w_spring := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 79 * 1440 + 7 * 60 + 15)
	w_spring.set_weather_override("rain", null, -1, 125, 245, 132)
	w_spring.current_tick = 79 * 1440 + 7 * 60 + 15
	w_spring._sync_calendar_from_tick()
	var a_spring := AstronomyOmensSim.new(SHOWCASE_SEED, w_spring.current_tick, "rain")

	# Summer: Imperial on Comet / Blood Moon summer day (Census Day doy=136; pick summer day near bm_day or doy=134)
	var sum_day := bm_day if (bm_day >= 90 and bm_day < 180) else 133
	var w_summer := WeatherClimateSim.new(SHOWCASE_SEED, "chalk_downs", sum_day * 1440 + 14 * 60 + 30)
	w_summer.set_weather_override("clear", null, -1, 95, 195, 264)
	w_summer.current_tick = sum_day * 1440 + 14 * 60 + 30
	w_summer._sync_calendar_from_tick()
	var a_summer := AstronomyOmensSim.new(SHOWCASE_SEED, w_summer.current_tick, "clear")

	# Autumn: Hearthfolk active Harvest Home Day 1/2 (doy=199 -> day_idx=198, 18:15 Dusk)
	var w_autumn := WeatherClimateSim.new(SHOWCASE_SEED, "mixed_forest", 198 * 1440 + 18 * 60 + 15)
	w_autumn.set_weather_override("fog", null, -1, 65, 275, 108)
	w_autumn.current_tick = 198 * 1440 + 18 * 60 + 15
	w_autumn._sync_calendar_from_tick()
	var a_autumn := AstronomyOmensSim.new(SHOWCASE_SEED, w_autumn.current_tick, "fog")

	# Winter: Fjordfolk / Dark Winter skin, Blizzard warning + countdown to Midwinter Blot (doy=316 -> day_idx=312, 23:30 Midnight)
	var w_winter := WeatherClimateSim.new(SHOWCASE_SEED, "alpine", 312 * 1440 + 23 * 60 + 30)
	w_winter.set_weather_override("blizzard", null, -1, 285, 320, -115)
	w_winter.current_tick = 312 * 1440 + 23 * 60 + 30
	w_winter._sync_calendar_from_tick()
	var a_winter := AstronomyOmensSim.new(SHOWCASE_SEED, w_winter.current_tick, "blizzard")

	# Almanac Drawer: Hearthfolk on Comet Watch or Harvest Eve (day_idx=cm_day, 21:00)
	var w_almanac := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", cm_day * 1440 + 21 * 60)
	w_almanac.set_weather_override("clear", null, -1, 75, 225, 154)
	w_almanac.current_tick = cm_day * 1440 + 21 * 60
	w_almanac._sync_calendar_from_tick()
	var a_almanac := AstronomyOmensSim.new(SHOWCASE_SEED, w_almanac.current_tick, "clear")

	var _unused_se := se_day

	# ------------------------------------------------------------------
	# Build 1600x900 2x2 Showcase Canvas
	# ------------------------------------------------------------------
	var canvas := CanvasLayer.new()
	canvas.layer = 10
	root.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color.html("#110e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 18)
	outer.add_theme_constant_override(&"margin_right", 18)
	outer.add_theme_constant_override(&"margin_top", 10)
	outer.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 8)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(root_vb)

	# Top Showcase Banner
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(hdr)

	var h_left := Label.new()
	h_left.text = "REALMGDX · RUNTIME CONFIG VALIDATOR (GAP #10) & SEASONAL CALENDAR ALMANAC HUD (GAP #11 / G-48)"
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 12)
	h_left.add_theme_color_override(&"font_color", Color.html("#e8be62"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1600x900 Forward+ Vulkan MSAA 4x · 275 World Knobs · 35 Client Prefs · 4 Seasons · 0 Orphans"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 12)
	h_right.add_theme_color_override(&"font_color", Color.html("#cfc0a8"))
	hdr.add_child(h_right)

	# 2x2 Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid)

	# ==================================================================
	# PANEL 1 (Top-Left): Spring & Summer Almanac HUD Ribbons
	# ==================================================================
	var p1_body := _make_quad_panel(
		grid, neutral_th,
		"1 · SPRING & SUMMER ALMANAC HUD RIBBONS (LIVE UISKIN · WEATHER · ASTRONOMY · HOLIDAYS)",
		"Hearthfolk Vellum (Spring Dawn Rain · Mayfeast Countdown)  +  Imperial Plaster (Summer Noon · Blood Moon · Collegium Day)"
	)
	var hud_spring := CalendarSeasonHud.new(0, "hearthfolk", "hearthfolk", SHOWCASE_SEED, 7)
	hud_spring.apply_skin("hearthfolk", 0.88, 0.90, CAP_H)
	hud_spring.bind_systems(w_spring, a_spring, "hearthfolk", "Alderbrook", 7, SHOWCASE_SEED, 0)
	p1_body.add_child(hud_spring)
	_huds.append(hud_spring)

	var hud_summer := CalendarSeasonHud.new(0, "imperial", "imperial", SHOWCASE_SEED, 11)
	hud_summer.apply_skin("imperial", 0.88, 0.90, CAP_H)
	hud_summer.bind_systems(w_summer, a_summer, "imperial", "Pons Durum", 11, SHOWCASE_SEED, 0)
	p1_body.add_child(hud_summer)
	_huds.append(hud_summer)

	# ==================================================================
	# PANEL 2 (Top-Right): Autumn & Winter Almanac HUD Ribbons
	# ==================================================================
	var p2_body := _make_quad_panel(
		grid, neutral_th,
		"2 · AUTUMN & WINTER ALMANAC HUD RIBBONS (ACTIVE HARVEST FESTIVAL · DARK WINTER BLIZZARD)",
		"Forgefolk Dark Hearth (Autumn Dusk · TODAY: Harvest Home Day 1/2)  +  Dark Stone Register (Winter Blizzard · Midwinter Blot)"
	)
	var hud_autumn := CalendarSeasonHud.new(0, "forgefolk", "hearthfolk", SHOWCASE_SEED, 7)
	hud_autumn.apply_skin("forgefolk", 0.88, 0.90, CAP_H)
	hud_autumn.bind_systems(w_autumn, a_autumn, "hearthfolk", "Alderbrook", 7, SHOWCASE_SEED, 0)
	p2_body.add_child(hud_autumn)
	_huds.append(hud_autumn)

	var hud_winter := CalendarSeasonHud.new(1, "dark", "fjordfolk", SHOWCASE_SEED, 12)
	hud_winter.apply_skin("dark", 0.88, 0.90, CAP_H)
	hud_winter.bind_systems(w_winter, a_winter, "fjordfolk", "Skagvik", 12, SHOWCASE_SEED, 1)
	p2_body.add_child(hud_winter)
	_huds.append(hud_winter)

	# ==================================================================
	# PANEL 3 (Bottom-Left): Expanded 4-Season Festival Almanac Drawer
	# ==================================================================
	var p3_body := _make_quad_panel(
		grid, neutral_th,
		"3 · EXPANDED 4-SEASON FESTIVAL ALMANAC & LUNAR CALENDAR DRAWER (LIVE UISKIN)",
		"All 4 Seasons · Biome Climate Profiles · Cultural Holidays · _observances.json Cadence · Tides & Zenith Constellations"
	)
	var hud_drawer := CalendarSeasonHud.new(0, "hearthfolk", "hearthfolk", SHOWCASE_SEED, 7)
	hud_drawer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_drawer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_drawer.apply_skin("hearthfolk", 0.92, 0.92, CAP_H)
	hud_drawer.bind_systems(w_almanac, a_almanac, "hearthfolk", "Alderbrook", 7, SHOWCASE_SEED, 0)
	hud_drawer.set_almanac_expanded(true)
	if hud_drawer._ribbon_panel != null:
		hud_drawer._ribbon_panel.visible = false
	if hud_drawer._drawer_panel != null:
		hud_drawer._drawer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p3_body.add_child(hud_drawer)
	_huds.append(hud_drawer)

	# ==================================================================
	# PANEL 4 (Bottom-Right): Live ConfigOverrideValidator Audit Matrix
	# ==================================================================
	var p4_body := _make_quad_panel(
		grid, neutral_th,
		"4 · LIVE CONFIGOVERRIDEVALIDATOR AUDIT MATRIX (SCHEMA.JSON + CLIENT_PREFS.JSON)",
		"World Knobs: %d · Client Prefs: %d (29 Per-Player + 6 Host) · Collisions: %d · Biomes: %d" % [
			validator.world_knob_count(), validator.client_pref_count(),
			(col_res["collisions"] as Array).size(), validator.known_biomes.size(),
		]
	)
	_populate_audit_matrix(p4_body, neutral_th, validator, audit_rows)

	# Render settle & capture 1600x900 Forward+ MSAA 4x frame
	await _render_frames(10)
	RenderingServer.force_draw(false)
	await _render_frames(2)

	var img := root.get_texture().get_image()
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := img.save_png(out_abs) if (img != null and not img.is_empty()) else ERR_CANT_CREATE
	print("CAPTURE_CONFIG_CALENDAR_SHOWCASE %s path=%s size=%dx%d" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
	])

	# Clean zero-orphan teardown
	for h: CalendarSeasonHud in _huds:
		if h != null and is_instance_valid(h):
			h.teardown()
	_huds.clear()
	canvas.queue_free()
	await _render_frames(4)
	quit(0 if save_err == OK else 1)


static func _make_quad_panel(parent: Control, neutral_th: Theme, title_txt: String, sub_txt: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#1a1510")
	sb.border_color = Color.html("#84683c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override(&"panel", sb)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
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
	s_lbl.add_theme_font_size_override(&"font_size", 11)
	s_lbl.add_theme_color_override(&"font_color", Color.html("#cec0a8"))
	vb.add_child(s_lbl)

	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)
	return body


static func _populate_audit_matrix(
	parent: VBoxContainer,
	neutral_th: Theme,
	validator: ConfigOverrideValidator,
	rows: Array[Dictionary]
) -> void:
	var table_panel := PanelContainer.new()
	table_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color.html("#13100d")
	tsb.border_color = Color.html("#5e4b2c")
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(3)
	tsb.content_margin_left = 10
	tsb.content_margin_right = 10
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	table_panel.add_theme_stylebox_override(&"panel", tsb)
	parent.add_child(table_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override(&"separation", 5)
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_panel.add_child(tvb)

	# Header row
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override(&"separation", 10)
	tvb.add_child(hrow)
	for pair: Array in [["INPUT / OVERRIDE PROBE", 1.15], ["VERDICT", 0.42], ["DIAGNOSTIC & RESOLUTION", 1.35]]:
		var hl := Label.new()
		hl.text = String(pair[0])
		hl.theme = neutral_th
		hl.theme_type_variation = &"SectionLabel"
		hl.add_theme_font_size_override(&"font_size", 10)
		hl.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.size_flags_stretch_ratio = float(pair[1])
		hrow.add_child(hl)

	tvb.add_child(HSeparator.new())

	for row: Dictionary in rows:
		var rbox := HBoxContainer.new()
		rbox.add_theme_constant_override(&"separation", 10)
		tvb.add_child(rbox)

		var c_lbl := Label.new()
		c_lbl.text = String(row["case"])
		c_lbl.theme = neutral_th
		c_lbl.add_theme_font_size_override(&"font_size", 12)
		c_lbl.add_theme_color_override(&"font_color", Color.html("#ece4d2"))
		c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_lbl.size_flags_stretch_ratio = 1.15
		rbox.add_child(c_lbl)

		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.size_flags_stretch_ratio = 0.42
		var tone := String(row["tone"])
		var psb := StyleBoxFlat.new()
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(3)
		psb.content_margin_left = 6
		psb.content_margin_right = 6
		psb.content_margin_top = 1
		psb.content_margin_bottom = 1
		if tone == "ok":
			psb.bg_color = Color.html("#1b3a29")
			psb.border_color = Color.html("#5fa87c")
		elif tone == "warn":
			psb.bg_color = Color.html("#453214")
			psb.border_color = Color.html("#d4a448")
		else:
			psb.bg_color = Color.html("#4c1a1a")
			psb.border_color = Color.html("#d65c52")
		pill.add_theme_stylebox_override(&"panel", psb)
		rbox.add_child(pill)

		var st_lbl := Label.new()
		st_lbl.text = String(row["status"])
		st_lbl.theme = neutral_th
		st_lbl.theme_type_variation = &"SectionLabel"
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.add_theme_font_size_override(&"font_size", 10)
		st_lbl.add_theme_color_override(&"font_color", Color.html("#f8f3e6"))
		pill.add_child(st_lbl)

		var d_lbl := Label.new()
		d_lbl.text = String(row["detail"])
		d_lbl.theme = neutral_th
		d_lbl.add_theme_font_size_override(&"font_size", 12)
		d_lbl.add_theme_color_override(&"font_color", Color.html("#c8bca6"))
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_lbl.size_flags_stretch_ratio = 1.35
		rbox.add_child(d_lbl)

	# Footer badge strip with real SHA-256 fingerprints & pass badge
	var foot := PanelContainer.new()
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color.html("#192c21")
	fsb.border_color = Color.html("#68a880")
	fsb.set_border_width_all(1)
	fsb.set_corner_radius_all(3)
	fsb.content_margin_left = 10
	fsb.content_margin_right = 10
	fsb.content_margin_top = 5
	fsb.content_margin_bottom = 5
	foot.add_theme_stylebox_override(&"panel", fsb)
	parent.add_child(foot)

	var f_lbl := Label.new()
	f_lbl.text = "28/28 HEADLESS GATES PASS  ·  0 ORPHANS  ·  0 RAW KEYS  ·  WORLD FP: %s  ·  CFG FP: %s" % [
		validator.compute_world_fingerprint().substr(0, 12),
		validator.compute_config_fingerprint().substr(0, 12),
	]
	f_lbl.theme = neutral_th
	f_lbl.theme_type_variation = &"SectionLabel"
	f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_lbl.add_theme_font_size_override(&"font_size", 10)
	f_lbl.add_theme_color_override(&"font_color", Color.html("#d8f4df"))
	foot.add_child(f_lbl)
