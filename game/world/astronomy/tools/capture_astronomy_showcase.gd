extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Celestial Observatory Showcase Capture (1600 x 900)
## for Procedural Astronomy, Constellations, Moon Phases, Coastal Tides & Chronicle Prophecy Omens
## (`game/world/astronomy/`).
##
## Renders into:
##   game/world/astronomy/tests/results/astronomy_omens_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/astronomy/tools/capture_astronomy_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7373737373737373

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/astronomy/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.22, 0.12, 0.45, 0.8))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.4, 0.3))

	await process_frame
	print("=== REALMGDX PROCEDURAL ASTRONOMY & PROPHECY OMENS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live AstronomyOmensSim + StealthSim + ReligionMythsSim + BossEncounterSim + NoticeFeed scenario!
	var astro_data := _run_live_astronomy_showcase()

	# 2. Render 3 Forward+ 3D Astronomical Voxel Diorama panels (heroic low-3/4 framing, full silhouette clearance!)
	var panels_3d := [
		{
			"diorama_id": &"stone_observatory_rotunda",
			"seed": 4201,
			"lighting": &"twilight_observatory",
			"border": Color("#62a8d8"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.45, 0.21, 0.87),
			"cam_zoom": 2.28,
			"look_offset": Vector3(-0.06, -0.04, 0.28),
			"stars": true,
			"blood_moon_disc": false,
			"label": "1. Stone Observatory Rotunda — Open-Slit Copper Dome & Brass Telescope",
			"tag": "Octagonal Ashlar Tower · Patinated Verdigris Dome · Brass Transit Scope · Star Globe & Lantern Desk",
		},
		{
			"diorama_id": &"brass_armillary_sphere",
			"seed": 4238,
			"lighting": &"celestial_dusk_marble",
			"border": Color("#e0b854"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.36, 0.19, 0.91),
			"cam_zoom": 2.20,
			"look_offset": Vector3(0.0, -0.06, 0.0),
			"stars": true,
			"blood_moon_disc": false,
			"label": "2. Brass Armillary Sphere — Carved Marble Zodiac Plinth & Horizon Compass",
			"tag": "Concentric Gilded Ecliptic & Meridian Rings · Lapis Zodiac Frieze · 8-Point Brass Compass Terrace",
		},
		{
			"diorama_id": &"blood_moon_omen_altar",
			"seed": 4312,
			"lighting": &"crimson_blood_moon",
			"border": Color("#e04a52"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.28, 0.14, 0.95),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.0, 0.18, 0.05),
			"stars": true,
			"blood_moon_disc": true,
			"label": "3. Blood Moon Omen Altar — Crimson-Bathed Cliffside Watch-Cairn",
			"tag": "Dark Slate Promontory · Iron Astrolabe Tripod · Crescent Scrying Basin · Blazing Warning Beacon",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing live UiSkin Illuminated Star Chart, 28-Day Lunar/Tide Wave & Prophecy Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#090d14")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#0f1724"), Color("#c8a24e"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — PROCEDURAL ASTRONOMY, CONSTELLATIONS, MOON PHASES, TIDES & PROPHECY OMENS", 15, Color("#f5e8c6")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · 8 DataRoot Constellations · 28-Day Ephemeris · UiSkin Astrolabe", 11, Color("#9ec4dc")))

	# Place 3D Panels 1, 2, 3 (with crisp starfield & Blood Moon sky overlays where appropriate!)
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.15)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.04, 0.06, 0.10, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#f7eed8")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#bdd4e4")))

	# Place Panel 4 (Bottom-Right): Live UiSkin Illuminated Star Chart, Astrolabe, 28-Day Tide/Moon & Prophecy Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d8b058")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_star_chart_panel(astro_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0e1520"), Color("#4f6b82"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Observatory Dioramas (4-Way, 0 Floaters, 153/255 Palette) · 8 Cultural Constellations (DataRoot) · Spring/Neap Tides · StealthSim Moonlight · Blood Moon Surge + NoticeFeed · Format-3 $i64", 10, Color("#b8ccdc")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("astronomy_omens_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live AstronomyOmensSim Showcase Run

func _run_live_astronomy_showcase() -> Dictionary:
	var sim := AstronomyOmensSim.new(SHOWCASE_SEED, 20 * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.register_slot(0, "Aldric Starwatcher", "hearthfolk")
	sim.register_slot(1, "Freya Ice-Keel", "fjordfolk")

	# Chart constellations for slot 0 & slot 1
	sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_hearth"})
	sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_stag"})
	sim.submit_command(0, &"astro_chart_constellation", {"constellation_id": "the_anvil"})
	sim.submit_command(1, &"astro_chart_constellation", {"constellation_id": "the_longship"})
	sim.submit_command(0, &"astro_predict_eclipse", {"horizon_days": 720})
	sim.submit_command(0, &"astro_read_tide_table", {"days_ahead": 28})

	# Compute 28-day Lunar Illumination + Coastal Spring/Neap Tide waveform
	var wave_days: Array[Dictionary] = []
	for d in range(0, 29):
		var illum := AstronomyOmensSim.illumination_bps_for_day(d)
		var td := sim.compute_tide_at_tick(d * AstronomyOmensSim.TICKS_PER_DAY)
		wave_days.append({
			"day": d,
			"illum_bp": illum,
			"phase": AstronomyOmensSim.phase_name_for_lunar_day(d),
			"high_mm": int(td["daily_high_mm"]),
			"low_mm": int(td["daily_low_mm"]),
			"regime": String(td["tide_regime"]),
		})

	# Multi-year scan for prophecy ledger
	var scan := sim.scan_celestial_events(0, 720)
	var bm0: Dictionary = scan["blood_moons"][0]
	var se0: Dictionary = scan["solar_eclipses"][0]
	var cm0: Dictionary = scan["comets"][0]

	# Live couplings at Blood Moon & New/Full Moon stealth comparison
	var bm_tick := int(bm0["total_days"]) * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR
	var se_tick := int(se0["total_days"]) * AstronomyOmensSim.TICKS_PER_DAY + 12 * AstronomyOmensSim.TICKS_PER_HOUR
	var cm_tick := int(cm0["total_days"]) * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR

	sim.emit_omen_notices(101, [0, 1], bm_tick)
	sim.emit_omen_notices(101, [0, 1], se_tick)
	sim.emit_omen_notices(101, [0, 1], cm_tick)

	var stealth := StealthSim.new(42, 0.25, 0.14)
	var st_new := sim.apply_to_stealth_sim(stealth, 0 * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")
	var full_d := 14
	while bool(sim.evaluate_celestial_events_for_day(full_d)["is_blood_moon"]):
		full_d += 28
	var st_full := sim.apply_to_stealth_sim(stealth, full_d * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR, "clear")

	var rel_sim := ReligionMythsSim.new(SHOWCASE_SEED, nf)
	rel_sim.found_faith("Order of the Watchful Star", "imperial", {"asceticism": 10, "charity": 25, "zeal": 30, "iconoclasm": -10, "afterlife": 40})
	var rel_bm := sim.apply_to_religion_sim(rel_sim, bm_tick)

	var boss_sim := BossEncounterSim.new(SHOWCASE_SEED, bm_tick, 100)
	boss_sim.generate_chronicle_bosses(null)
	var boss_bm := sim.apply_to_boss_sim(boss_sim, bm_tick)
	var wight_mult := 16500
	for bs: Dictionary in (boss_bm["boss_surges"] as Array):
		if String(bs["archetype"]) == "barrow_wight":
			wight_mult = int(bs["threat_mult_bps"])

	return {
		"constellations": sim.list_constellations(),
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"wave_days": wave_days,
		"scan": scan,
		"bm0": bm0,
		"se0": se0,
		"cm0": cm0,
		"omen_log": sim.omen_log.duplicate(true),
		"stealth_new_bp": int(st_new["nocturnal_light_bps"]),
		"stealth_full_bp": int(st_full["nocturnal_light_bps"]),
		"shadow_bonus_bp": int(st_new["stealth_shadow_bonus_bps"]),
		"zeal_delta": int(rel_bm["zeal_delta"]),
		"wight_mult_bp": wight_mult,
		"notice_count": nf.get_toasts(0).size(),
	}


# ===================================================================== Panel 4: Live UiSkin Illuminated Star Chart & Brass Astrolabe

func _build_uiskin_star_chart_panel(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("dark", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#ece4cf"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#9eb4c4"))
	var ground: Color = Color("#0c1320")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = ground
	sb.border_color = Color("#b89242")
	sb.set_border_width_all(1)
	sb.content_margin_left = 11
	sb.content_margin_right = 11
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Title Bar
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ILLUMINATED STAR CHART, BRASS ASTROLABE & PROPHECY LEDGER"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 12)
	tl.add_theme_color_override(&"font_color", Color("#f6e09e"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	var s0_cnt := ((data["slot0"] as Dictionary)["charted_constellations"] as Array).size()
	var s1_cnt := ((data["slot1"] as Dictionary)["charted_constellations"] as Array).size()
	title_hb.add_child(_pill("UiSkin: Celestial Dark", Color("#1b2a42"), Color("#9ed8ff")))
	title_hb.add_child(_pill("2P Atlas S0:%d/8 · S1:%d/8" % [s0_cnt, s1_cnt], Color("#3a2f16"), Color("#ffe086")))

	# 2. Top Area: Full Illuminated Brass Astrolabe & 8-Constellation Star Chart (height ~206 px)
	var sky_frame := _flat_panel(Color("#070c18"), Color("#a6843c"), 3, 4, 1)
	sky_frame.custom_minimum_size = Vector2(w - 24, 206)
	root_vb.add_child(sky_frame)
	var chart_canvas := _IlluminatedStarChartCanvas.new(
		data["constellations"],
		(data["slot0"] as Dictionary)["charted_constellations"],
		(data["slot1"] as Dictionary)["charted_constellations"],
		ink, muted
	)
	chart_canvas.custom_minimum_size = Vector2(w - 32, 198)
	chart_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sky_frame.add_child(chart_canvas)

	# 3. Bottom Split: Left = 28-Day Moon Phase & Coastal Spring/Neap Tide Waveform, Right = Prophecy & Omen Ledger
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Left: 28-Day Lunar & Tide Waveform Canvas
	var wave_frame := _flat_panel(Color("#09111c"), Color("#4f8ea8"), 3, 4, 1)
	wave_frame.custom_minimum_size = Vector2(382, 152)
	bot_hb.add_child(wave_frame)
	var wave_canvas := _LunarTideWaveCanvas.new(data["wave_days"], ink, muted)
	wave_canvas.custom_minimum_size = Vector2(374, 144)
	wave_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wave_frame.add_child(wave_canvas)

	# Right: Blood Moon / Solar Eclipse / Comet Prophecy & Coupling Ledger
	var led_frame := _flat_panel(Color("#120e16"), Color("#b84852"), 6, 4, 1)
	led_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	led_frame.custom_minimum_size = Vector2(368, 152)
	bot_hb.add_child(led_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 3)
	led_frame.add_child(lvb)

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("PROPHECY & OMEN LEDGER (2-YR EPHEMERIS)", 10, Color("#ffb8a4")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("NoticeFeed: %d" % int(data["notice_count"]), 10, Color("#ffe496")))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#5e323c")
	lvb.add_child(rule)

	var bm0: Dictionary = data["bm0"]
	var se0: Dictionary = data["se0"]
	var cm0: Dictionary = data["cm0"]
	var scan: Dictionary = data["scan"]

	_add_omen_row(lvb, "BLOOD MOON", Color("#641620"), Color("#ff9898"),
		"Yr %d %s (D%d) · %d/2yr · Undead +%d%%" % [
			int(bm0["year"]), String(bm0["date_display"]), int(bm0["total_days"]),
			(scan["blood_moons"] as Array).size(), (int(data["wight_mult_bp"]) - 10000) / 100], ink)
	_add_omen_row(lvb, "SOLAR ECLIPSE", Color("#4c3214"), Color("#ffd882"),
		"Yr %d %s (D%d) · %d/2yr · Noon 14%% Light" % [
			int(se0["year"]), String(se0["date_display"]), int(se0["total_days"]),
			(scan["solar_eclipses"] as Array).size()], ink)
	_add_omen_row(lvb, "COMET PASSAGE", Color("#1c385c"), Color("#94ecff"),
		"%s · Yr %d %s (5 nights)" % [
			String(cm0["comet_name"]), int(cm0["year"]), String(cm0["date_display"])], ink)

	# Systemic Coupling Summary Strip
	var coup_rule := ColorRect.new()
	coup_rule.custom_minimum_size = Vector2(0, 1)
	coup_rule.color = Color("#4a3642")
	lvb.add_child(coup_rule)

	var chb1 := HBoxContainer.new()
	chb1.add_theme_constant_override(&"separation", 5)
	lvb.add_child(chb1)
	chb1.add_child(_pill("STEALTH", Color("#173640"), Color("#8cf4dc")))
	chb1.add_child(_lbl("New %d%% (+%d%% shadow) vs Full %d%%" % [
		int(data["stealth_new_bp"]) / 100, int(data["shadow_bonus_bp"]) / 100, int(data["stealth_full_bp"]) / 100], 10, Color("#d4f0ec")))

	var chb2 := HBoxContainer.new()
	chb2.add_theme_constant_override(&"separation", 5)
	lvb.add_child(chb2)
	chb2.add_child(_pill("FAITH ZEAL", Color("#4e2234"), Color("#ffc2d6")))
	chb2.add_child(_lbl("Blood Moon +%d Zeal · Lair 1.65x · Boss 1.85x" % int(data["zeal_delta"]), 10, Color("#f6d8d0")))

	var chb3 := HBoxContainer.new()
	chb3.add_theme_constant_override(&"separation", 5)
	lvb.add_child(chb3)
	chb3.add_child(_pill("COASTAL TIDE", Color("#14364a"), Color("#90e2ff")))
	chb3.add_child(_lbl("Spring -0.1m Caves / +3.1m Bar · Neap Sealed", 10, Color("#cceafc")))

	return outer


func _add_omen_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 10, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _IlluminatedStarChartCanvas extends Control:
	var _constellations: Array
	var _s0_charted: Array
	var _s1_charted: Array
	var _ink: Color
	var _muted: Color

	func _init(p_consts: Array, p_s0: Array, p_s1: Array, p_ink: Color, p_muted: Color) -> void:
		_constellations = p_consts
		_s0_charted = p_s0
		_s1_charted = p_s1
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y

		# Deep midnight-sapphire sky gradient backdrop
		draw_rect(Rect2(0, 0, w, h), Color("#070d1c"), true)
		var ctr := Vector2(w * 0.5, h * 0.5)
		draw_circle(ctr, minf(w, h) * 0.62, Color(0.08, 0.14, 0.28, 0.40))
		draw_circle(ctr, minf(w, h) * 0.42, Color(0.10, 0.18, 0.34, 0.30))

		# Deterministic background faint star dust via RealmRng (ZERO raw RNG!)
		for si in 140:
			var sx := RealmRng.draw_f01(SHOWCASE_SEED, si, RealmRng.STREAM_WG_CALENDAR, 11, 0) * w
			var sy := RealmRng.draw_f01(SHOWCASE_SEED, si, RealmRng.STREAM_WG_CALENDAR, 12, 0) * h
			var br := 0.25 + RealmRng.draw_f01(SHOWCASE_SEED, si, RealmRng.STREAM_WG_CALENDAR, 13, 0) * 0.45
			draw_circle(Vector2(sx, sy), 1.0 if (si % 5 != 0) else 1.5, Color(0.75, 0.86, 1.0, br))

		# Brass Astrolabe Celestial Grid: concentric horizon/tropic rings, meridian & ecliptic curve
		var brass_faint := Color(0.76, 0.62, 0.30, 0.28)
		var brass_rim := Color(0.86, 0.70, 0.34, 0.78)
		var rx := w * 0.475
		var ry := h * 0.465
		_draw_ellipse_ring(ctr, rx, ry, brass_rim, 1.8, 72)
		_draw_ellipse_ring(ctr, rx * 0.96, ry * 0.94, brass_faint, 1.0, 64)
		_draw_ellipse_ring(ctr, rx * 0.65, ry * 0.65, brass_faint, 1.0, 56)
		_draw_ellipse_ring(ctr, rx * 0.32, ry * 0.32, brass_faint, 1.0, 48)

		# Degree ticks around outer brass astrolabe bezel
		for ti in 36:
			var ang := float(ti) * (TAU / 36.0)
			var p0 := ctr + Vector2(cos(ang) * rx * 0.96, sin(ang) * ry * 0.94)
			var p1 := ctr + Vector2(cos(ang) * rx, sin(ang) * ry)
			draw_line(p0, p1, brass_rim if (ti % 3 == 0) else brass_faint, 1.4 if (ti % 3 == 0) else 0.9, true)

		# Crosshair celestial meridians + golden ecliptic wave
		draw_line(Vector2(ctr.x - rx, ctr.y), Vector2(ctr.x + rx, ctr.y), brass_faint, 1.0, true)
		draw_line(Vector2(ctr.x, ctr.y - ry), Vector2(ctr.x, ctr.y + ry), brass_faint, 1.0, true)
		var ecl_pts := PackedVector2Array()
		for ei in 49:
			var t := float(ei) / 48.0
			var ex := lerpf(ctr.x - rx * 0.92, ctr.x + rx * 0.92, t)
			var ey := ctr.y - sin((t - 0.5) * TAU) * (ry * 0.42)
			ecl_pts.append(Vector2(ex, ey))
		draw_polyline(ecl_pts, Color(0.95, 0.72, 0.30, 0.36), 1.4, true)

		# Cardinal brass markers
		draw_string(font, Vector2(ctr.x - 4, 11), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f5d47a"))
		draw_string(font, Vector2(ctr.x - 4, h - 3), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f5d47a"))
		draw_string(font, Vector2(6, ctr.y + 3), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f5d47a"))
		draw_string(font, Vector2(w - 14, ctr.y + 3), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f5d47a"))

		# Plot ALL 8 Cultural Constellations with luminous golden starlines, glowing stars & crisp labels!
		var pad_x := 26.0
		var pad_y := 16.0
		var plot_w := w - pad_x * 2.0
		var plot_h := h - pad_y * 2.0 - 4.0

		for c_v in _constellations:
			var c: Dictionary = c_v
			var cid := String(c["id"])
			var stars: Array = c["stars"]
			var edges: Array = c["edges"]
			var is_s0 := cid in _s0_charted
			var is_s1 := cid in _s1_charted

			var pts: Array[Vector2] = []
			var min_x := 99999.0
			var max_x := -99999.0
			var max_y := -99999.0
			for sv in stars:
				var sd: Dictionary = sv
				var px := pad_x + (float(int(sd["x_bp"])) / 10000.0) * plot_w
				var py := pad_y + (float(int(sd["y_bp"])) / 10000.0) * plot_h
				pts.append(Vector2(px, py))
				min_x = minf(min_x, px)
				max_x = maxf(max_x, px)
				max_y = maxf(max_y, py)

			# Golden starlines (glowing halo + crisp gold filament; azure-gold tint if charted!)
			var line_col := Color("#ffd966") if not is_s1 else Color("#7ce8ff")
			var glow_col := Color(1.0, 0.82, 0.34, 0.28) if not is_s1 else Color(0.42, 0.88, 1.0, 0.30)
			if is_s0:
				line_col = Color("#ffe888")
				glow_col = Color(1.0, 0.88, 0.42, 0.40)

			for ev in edges:
				var e: Array = ev
				var a := pts[int(e[0])]
				var b := pts[int(e[1])]
				draw_line(a, b, glow_col, 3.6, true)
				draw_line(a, b, line_col, 1.35, true)

			# Multi-magnitude stars (outer halo + golden ring + crisp white core)
			for si in stars.size():
				var sd: Dictionary = stars[si]
				var mag := int(sd["mag_centi"])
				var rad := 3.4 if mag <= 115 else (2.5 if mag <= 175 else 1.8)
				var pt := pts[si]
				draw_circle(pt, rad * 2.1, Color(1.0, 0.86, 0.45, 0.22))
				draw_circle(pt, rad, Color("#ffdf82") if mag <= 150 else Color("#d8ecff"))
				draw_circle(pt, rad * 0.5, Color("#ffffff"))

			# Clean centered constellation label + zenith season tag below constellation (zero overlap!)
			var lbl_x := clampf((min_x + max_x) * 0.5 - 42.0, 22.0, w - 132.0)
			var lbl_y := clampf(max_y + 11.0, 24.0, h - 8.0)
			var season_tag := String(c["zenith_season"]).substr(0, 3).to_upper()
			var chart_mark := " [S0]" if is_s0 else (" [S1]" if is_s1 else "")
			var title_s := "%s (%s)%s" % [String(c["name"]), season_tag, chart_mark]
			var lbl_col := Color("#ffe690") if is_s0 else (Color("#8eeeff") if is_s1 else Color("#e6dcc0"))
			draw_string(font, Vector2(lbl_x, lbl_y), title_s, HORIZONTAL_ALIGNMENT_LEFT, 134, 8, lbl_col)

		# Legend pill bottom-left inside star chart
		draw_string(font, Vector2(18, 12), "8 CULTURAL CONSTELLATIONS · GOLDEN STARLINES", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e4c878"))
		draw_string(font, Vector2(w - 178, 12), "[S0] Hearthfolk · [S1] Fjordfolk", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9ed4e8"))

	func _draw_ellipse_ring(ctr: Vector2, rx: float, ry: float, col: Color, width: float, segs: int) -> void:
		var pts := PackedVector2Array()
		for i in range(segs + 1):
			var a := (float(i) / float(segs)) * TAU
			pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry))
		draw_polyline(pts, col, width, true)


class _LunarTideWaveCanvas extends Control:
	var _days: Array
	var _ink: Color
	var _muted: Color

	func _init(p_days: Array, p_ink: Color, p_muted: Color) -> void:
		_days = p_days
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#08101a"), true)

		# Title + Legend
		draw_string(font, Vector2(6, 11), "28-DAY LUNAR & SPRING/NEAP TIDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#98dcf4"))
		draw_rect(Rect2(w - 134, 4, 8, 5), Color("#f6d66e"), true)
		draw_string(font, Vector2(w - 123, 10), "Moon%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_rect(Rect2(w - 82, 4, 8, 5), Color("#46c8e0"), true)
		draw_string(font, Vector2(w - 71, 10), "Tide Range", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)

		# Draw 5 crisp miniature Moon Phase Discs at days 0, 7, 14, 21, 28 (exact clipped semicircles!)
		var gx0 := 28.0
		var gw := w - 38.0
		var moon_y := 25.0
		var moon_r := 6.5
		var moon_labels := [[0, "New"], [7, "Q1"], [14, "Full"], [21, "Q3"], [28, "New"]]
		for ml: Array in moon_labels:
			var d_i := int(ml[0])
			var mx := gx0 + (float(d_i) / 28.0) * gw
			var mc := Vector2(mx, moon_y)
			draw_circle(mc, moon_r, Color("#151f32"))
			if d_i == 14:
				draw_circle(mc, moon_r - 0.3, Color("#fae89c"))
			elif d_i == 7:
				var semi_r := PackedVector2Array()
				for k in 17:
					var a := -PI * 0.5 + (float(k) / 16.0) * PI
					semi_r.append(mc + Vector2(cos(a), sin(a)) * (moon_r - 0.3))
				draw_colored_polygon(semi_r, Color("#ebd992"))
			elif d_i == 21:
				var semi_l := PackedVector2Array()
				for k in 17:
					var a := PI * 0.5 + (float(k) / 16.0) * PI
					semi_l.append(mc + Vector2(cos(a), sin(a)) * (moon_r - 0.3))
				draw_colored_polygon(semi_l, Color("#ebd992"))
			draw_arc(mc, moon_r, 0.0, TAU, 24, Color("#c8b67a"), 1.0, true)

		var gy0 := 38.0
		var gh := 84.0

		# Shaded Spring Tide zones around New (0..4, 24..28) & Full (10..18)
		draw_rect(Rect2(gx0, gy0, gw * (3.5 / 28.0), gh), Color(0.14, 0.42, 0.56, 0.22), true)
		draw_rect(Rect2(gx0 + gw * (10.5 / 28.0), gy0, gw * (7.0 / 28.0), gh), Color(0.14, 0.42, 0.56, 0.22), true)
		draw_rect(Rect2(gx0 + gw * (24.5 / 28.0), gy0, gw * (3.5 / 28.0), gh), Color(0.14, 0.42, 0.56, 0.22), true)
		draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.36, 0.54, 0.66, 0.55), false, 1.0)

		# Y-axis labels (3.2m down to -0.2m)
		for yp: Array in [["3.1m", 0.05], ["1.5m", 0.50], ["0.0m", 0.94]]:
			var yy := gy0 + gh * float(yp[1])
			draw_line(Vector2(gx0, yy), Vector2(gx0 + gw, yy), Color(0.35, 0.50, 0.60, 0.25), 1.0)
			draw_string(font, Vector2(2, yy + 3), String(yp[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Tide High/Low Envelope + Lunar Illumination Curve
		var hi_pts := PackedVector2Array()
		var lo_pts := PackedVector2Array()
		var moon_pts := PackedVector2Array()
		for i in _days.size():
			var row: Dictionary = _days[i]
			var px := gx0 + (float(i) / 28.0) * gw
			var hi_n := clampf((float(int(row["high_mm"])) + 200.0) / 3500.0, 0.0, 1.0)
			var lo_n := clampf((float(int(row["low_mm"])) + 200.0) / 3500.0, 0.0, 1.0)
			var mn_n := float(int(row["illum_bp"])) / 10000.0
			hi_pts.append(Vector2(px, gy0 + (1.0 - hi_n) * gh))
			lo_pts.append(Vector2(px, gy0 + (1.0 - lo_n) * gh))
			moon_pts.append(Vector2(px, gy0 + (1.0 - mn_n) * gh))

		# Fill translucent cyan tidal envelope between hi and lo
		for i in range(_days.size() - 1):
			var quad := PackedVector2Array([hi_pts[i], hi_pts[i + 1], lo_pts[i + 1], lo_pts[i]])
			draw_colored_polygon(quad, Color(0.24, 0.72, 0.86, 0.24))

		draw_polyline(hi_pts, Color("#4ad4ee"), 1.8, true)
		draw_polyline(lo_pts, Color("#2c98b8"), 1.6, true)
		draw_polyline(moon_pts, Color("#f8d66c"), 2.2, true)

		# Bottom X axis labels
		for xl: Array in [[0, "D0 Spring"], [7, "D7 Neap"], [14, "D14 Spring"], [21, "D21 Neap"], [28, "D28"]]:
			var di := int(xl[0])
			var tx := clampf(gx0 + (float(di) / 28.0) * gw - 16.0, gx0 - 2.0, w - 26.0)
			draw_string(font, Vector2(tx, gy0 + gh + 12.0), String(xl[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Astronomical Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var plan := ObservatoryVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, ObservatoryVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + ObservatoryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := ObservatoryVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for commanding hero framing
	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y, origin.y + lot.y):
		var yb := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row := sx * (z + yb)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					bmin.x = mini(bmin.x, x)
					bmin.y = mini(bmin.y, y)
					bmin.z = mini(bmin.z, z)
					bmax.x = maxi(bmax.x, x)
					bmax.y = maxi(bmax.y, y)
					bmax.z = maxi(bmax.z, z)
	if bmin.x > bmax.x:
		bmin = origin
		bmax = origin + lot

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var lmode: StringName = pd["lighting"]
	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"twilight_observatory":
		# Deep indigo starlit twilight + seamless twilight horizon catching verdigris copper dome & brass telescope!
		sky_mat.sky_top_color = Color("#050a1c")
		sky_mat.sky_horizon_color = Color("#1b3252")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#09111e")
		sky_mat.ground_horizon_color = Color("#1b3252")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffdfb6")
		sun.light_energy = 1.04
		sun.rotation_degrees = Vector3(-28.0, 38.0, 0.0)
		fill.light_color = Color("#6ba2dc")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.48
		env.glow_bloom = 0.06
		omni_scale = 1.10
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.54, 0.47, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.05, 0.10, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.20, 0.34, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.44)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	elif lmode == &"celestial_dusk_marble":
		# Luminous twilight sapphire sky + seamless horizon making gilded brass rings & white marble gleams sing!
		sky_mat.sky_top_color = Color("#081124")
		sky_mat.sky_horizon_color = Color("#2a3d5c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#0e1624")
		sky_mat.ground_horizon_color = Color("#2a3d5c")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe4b8")
		sun.light_energy = 1.04
		sun.rotation_degrees = Vector3(-32.0, -34.0, 0.0)
		fill.light_color = Color("#7db4e8")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-16.0, 142.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.46
		env.glow_bloom = 0.05
		omni_scale = 1.10
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.48, 0.53, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.14, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.30, 0.40, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.30)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	else:
		# Dramatic Blood Moon Crimson Eclipse Night — deep blood-indigo zenith seamlessly fading into crimson horizon!
		sky_mat.sky_top_color = Color("#12050b")
		sky_mat.sky_horizon_color = Color("#54111c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#12050a")
		sky_mat.ground_horizon_color = Color("#54111c")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ff5c5c")
		sun.light_energy = 1.02
		sun.rotation_degrees = Vector3(-26.0, 32.0, 0.0)
		fill.light_color = Color("#b83244")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-16.0, -145.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 1.12
		env.glow_intensity = 0.62
		env.glow_bloom = 0.09
		omni_scale = 1.32
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.44, 0.77).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.04, 0.08))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.56, 0.12, 0.18))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.34, 0.34, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.48)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.30)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"BLOOD":
			ol.light_color = Color("#ff383c")
			ol.light_energy = float(ld.get("energy", 2.6)) * omni_scale
		elif lkind == &"STAR":
			ol.light_color = Color("#72e4ff")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#ffcf7a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.1
	cam.far = 300.0
	var cdir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var czoom: float = float(pd["cam_zoom"])
	var loff: Vector3 = pd["look_offset"]
	cam.position = ctr + loff + cdir * (radius * czoom)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(ctr + loff, Vector3.UP)

	# Add crisp 3D twilight starfield points in the far sky behind the diorama (pure RealmRng!)
	if bool(pd.get("stars", false)):
		_add_3d_sky_stars(svp, cam, ctr + loff, int(pd["seed"]), bool(pd.get("blood_moon_disc", false)))

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


## Places distant emissive stars (and an optional towering crimson Blood Moon orb) cleanly in the background sky!
func _add_3d_sky_stars(svp: SubViewport, cam: Camera3D, target: Vector3, p_seed: int, add_blood_moon: bool) -> void:
	var fwd := (target - cam.position).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	var sky_dist := 115.0

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.16
	star_mesh.height = 0.32
	star_mesh.radial_segments = 6
	star_mesh.rings = 4
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color("#fff4d8")
	star_mat.emission_enabled = true
	star_mat.emission = Color("#ffeeb8")
	star_mat.emission_energy_multiplier = 2.4

	for i in 55:
		var u_f := (RealmRng.draw_f01(p_seed, i, RealmRng.STREAM_WG_CALENDAR, 41, 0) - 0.5) * 115.0
		var v_f := 4.0 + RealmRng.draw_f01(p_seed, i, RealmRng.STREAM_WG_CALENDAR, 42, 0) * 34.0
		var sc := 0.55 + RealmRng.draw_f01(p_seed, i, RealmRng.STREAM_WG_CALENDAR, 43, 0) * 1.1
		var mi := MeshInstance3D.new()
		mi.mesh = star_mesh
		mi.material_override = star_mat
		mi.position = cam.position + fwd * sky_dist + right * u_f + up * v_f
		mi.scale = Vector3(sc, sc, sc)
		svp.add_child(mi)

	if add_blood_moon:
		# Dramatic Glowing Crimson Blood Moon hovering cleanly in the upper-right eclipse sky!
		var moon_pos := cam.position + fwd * (sky_dist - 8.0) + right * 29.0 + up * 21.5
		var moon_mesh := SphereMesh.new()
		moon_mesh.radius = 5.4
		moon_mesh.height = 10.8
		moon_mesh.radial_segments = 24
		moon_mesh.rings = 16
		var moon_mat := StandardMaterial3D.new()
		moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		moon_mat.albedo_color = Color("#cc1824")
		moon_mat.emission_enabled = true
		moon_mat.emission = Color("#f22a34")
		moon_mat.emission_energy_multiplier = 1.85
		var moon_mi := MeshInstance3D.new()
		moon_mi.mesh = moon_mesh
		moon_mi.material_override = moon_mat
		moon_mi.position = moon_pos
		svp.add_child(moon_mi)

		# Crimson outer eclipse corona halo
		var halo_mesh := SphereMesh.new()
		halo_mesh.radius = 7.2
		halo_mesh.height = 14.4
		var halo_mat := StandardMaterial3D.new()
		halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_mat.albedo_color = Color(0.95, 0.14, 0.20, 0.24)
		var halo_mi := MeshInstance3D.new()
		halo_mi.mesh = halo_mesh
		halo_mi.material_override = halo_mat
		halo_mi.position = moon_pos + fwd * 1.4
		svp.add_child(halo_mi)


func _flat_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 8, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
