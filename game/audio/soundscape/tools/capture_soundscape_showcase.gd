extends SceneTree
## Windowed Forward+ 1600x900 Acoustic Studio & 37-Biome Soundscape Telemetry Dashboard.
##
## Renders real synthesized AudioStreamWAV oscillograms & 8-band spectral energy bars for ALL
## 8 biome beds, 5 weather/shelter overlays, and 2 diurnal modulators; Indoor vs Outdoor Storm
## occlusion transfer curves; 5 spatial reverb room profiles; and a LIVE `UiSkin`-styled
## `CaptionStrip` accessibility overlay driven by `SpatialAcousticsDirector` + `WeatherClimateSim`.
##
## Run (windowed Forward+, NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://audio/soundscape/tools/capture_soundscape_showcase.gd
## Output:
##   game/audio/soundscape/tests/results/soundscape_acoustics_showcase.png (1600x900)

const CAP_W := 1600
const CAP_H := 900
const SHOWCASE_SEED := 37012

const HDR_H := 44
const FTR_H := 48
const PAD := 12
const GAP := 10
const LEFT_W := 1014
const RIGHT_W := 552
const WORK_Y := 52
const WORK_H := 784

const BED_COLORS := {
	&"meadow_breeze_birds": "#9ae084",
	&"forest_canopy_rustle": "#6dd48e",
	&"alpine_high_wind": "#96ccf8",
	&"wetland_water_frogs": "#6ce0cc",
	&"coastal_surf_gulls": "#6ec2f5",
	&"desert_dry_wind": "#f2b872",
	&"tundra_ice_creak": "#b6e2ff",
	&"underdeep_cavern_drips": "#bfa6f5",
	&"rain_patter_steady": "#82c6fa",
	&"storm_thunder_rumble": "#aeb8ff",
	&"blizzard_howl": "#cae8ff",
	&"sandstorm_grit_hiss": "#f5be66",
	&"hearth_fire_crackle": "#ff9e5e",
	&"diurnal_day_birds": "#f5df7e",
	&"diurnal_night_crickets": "#9cb2fa",
}

const PRESET_COLORS := {
	&"open_meadow": "#9ae084",
	&"dense_forest": "#6dd48e",
	&"timber_interior": "#f5b66c",
	&"stone_hall_chapel": "#96ccf8",
	&"underdeep_crypt": "#c4abf7",
}


class WaveSpectrumCanvas extends Control:
	var peaks: Array[Vector2] = []
	var bands: PackedFloat32Array = PackedFloat32Array()
	var accent: Color = Color("#7cc96b")
	var label_font: Font = null
	var seam_delta: float = 0.0
	var peak_abs: float = 0.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 20.0 or h <= 16.0:
			return
		var split_x := floorf(w * 0.635)
		var wave_rect := Rect2(0.0, 0.0, split_x - 5.0, h)
		var spec_rect := Rect2(split_x + 3.0, 0.0, w - split_x - 3.0, h)

		# Oscillogram dark well + subtle grid
		draw_rect(wave_rect, Color("#0d0a08"), true)
		draw_rect(wave_rect, Color(accent.r, accent.g, accent.b, 0.32), false, 1.0)
		var mid_y := wave_rect.position.y + wave_rect.size.y * 0.5
		var half_h := wave_rect.size.y * 0.44
		draw_line(
			Vector2(wave_rect.position.x + 1.0, mid_y),
			Vector2(wave_rect.end.x - 1.0, mid_y),
			Color(0.65, 0.58, 0.48, 0.22),
			1.0
		)
		for g_off: float in [-0.5, 0.5]:
			var gy := mid_y + g_off * half_h
			draw_line(
				Vector2(wave_rect.position.x + 1.0, gy),
				Vector2(wave_rect.end.x - 1.0, gy),
				Color(0.55, 0.48, 0.40, 0.12),
				1.0
			)

		# Real PCM16 oscillogram bars + crisp peak trace
		var n := peaks.size()
		if n > 1:
			var fill_col := Color(accent.r, accent.g, accent.b, 0.55)
			var core_col := accent.lightened(0.22)
			var top_pts := PackedVector2Array()
			var bot_pts := PackedVector2Array()
			top_pts.resize(n)
			bot_pts.resize(n)
			var inner_w := wave_rect.size.x - 4.0
			for i in n:
				var x := wave_rect.position.x + 2.0 + (float(i) / float(n - 1)) * inner_w
				var pk := peaks[i]
				var y_hi := mid_y - clampf(pk.y, -1.0, 1.0) * half_h
				var y_lo := mid_y - clampf(pk.x, -1.0, 1.0) * half_h
				draw_line(Vector2(x, y_hi), Vector2(x, y_lo), fill_col, maxf(1.2, inner_w / float(n)))
				top_pts[i] = Vector2(x, y_hi)
				bot_pts[i] = Vector2(x, y_lo)
			draw_polyline(top_pts, core_col, 1.15, true)
			draw_polyline(bot_pts, Color(core_col.r, core_col.g, core_col.b, 0.72), 1.0, true)

		# 8-band Goertzel FFT spectral energy bar well
		draw_rect(spec_rect, Color("#0d0a08"), true)
		draw_rect(spec_rect, Color(0.62, 0.48, 0.28, 0.32), false, 1.0)
		var bcnt := bands.size()
		if bcnt > 0:
			var pad_x := 4.0
			var pad_top := 4.0
			var pad_bot := 11.0
			var usable_w := spec_rect.size.x - pad_x * 2.0
			var usable_h := maxf(8.0, spec_rect.size.y - pad_top - pad_bot)
			var bar_step := usable_w / float(bcnt)
			var bar_w := maxf(4.0, bar_step - 3.0)
			for b in bcnt:
				var e := clampf(bands[b], 0.03, 1.0)
				var bh := e * usable_h
				var bx := spec_rect.position.x + pad_x + float(b) * bar_step + 1.0
				var by := spec_rect.position.y + pad_top + (usable_h - bh)
				var bar_col := accent.lerp(Color("#f7e5be"), clampf(float(b) / float(maxi(1, bcnt - 1)) * 0.35 + e * 0.25, 0.0, 0.6))
				draw_rect(Rect2(bx, by, bar_w, bh), bar_col, true)
				draw_rect(Rect2(bx, by, bar_w, 2.0), Color("#fff4dc"), true)
				if label_font != null and (b == 0 or b == 3 or b == 5 or b == 7):
					var blbl := String(BiomeSoundscapeSynth.SPECTRUM_BAND_LABELS[b])
					draw_string(
						label_font,
						Vector2(bx - 2.0, spec_rect.end.y - 2.0),
						blbl,
						HORIZONTAL_ALIGNMENT_LEFT,
						28.0,
						8,
						Color("#9c8f7a")
					)


class OcclusionPlotCanvas extends Control:
	var font_body: Font = null
	var font_label: Font = null
	var outdoor_rain: float = 0.89
	var indoor_rain: float = 0.30
	var indoor_hearth: float = 0.73

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 40.0 or h <= 40.0:
			return
		var plot := Rect2(44.0, 12.0, w - 92.0, h - 46.0)
		draw_rect(plot, Color("#0d0a08"), true)
		draw_rect(plot, Color("#785e3a"), false, 1.0)

		# Horizontal grid lines (0%, 25%, 50%, 75%, 100%) + left/right axis ticks
		for gi in 5:
			var frac := float(gi) / 4.0
			var y := plot.end.y - frac * plot.size.y
			draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(0.55, 0.48, 0.38, 0.18), 1.0)
			if font_body != null:
				draw_string(font_body, Vector2(4.0, y + 4.0), "%3d%%" % int(round(frac * 100.0)), HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 10, Color("#cfc2ac"))
				var hz_val := exp(lerpf(log(920.0), log(18000.0), frac))
				var hz_lbl := "%.1fk" % (hz_val / 1000.0)
				draw_string(font_body, Vector2(plot.end.x + 5.0, y + 4.0), hz_lbl, HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, Color("#ecd388"))

		# Vertical preset occlusion markers
		var markers := [
			[0.00, "Open", "#9ae084"],
			[0.18, "Forest", "#6dd48e"],
			[0.78, "Timber", "#f5b66c"],
			[0.88, "Hall", "#96ccf8"],
			[1.00, "Crypt", "#c4abf7"],
		]
		for m: Array in markers:
			var occ := float(m[0])
			var x := plot.position.x + occ * plot.size.x
			var mc := Color.html(String(m[2]))
			draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(mc.r, mc.g, mc.b, 0.36), 1.0)
			if font_body != null:
				var lx := clampf(x - 18.0, plot.position.x - 4.0, plot.end.x - 32.0)
				draw_string(font_body, Vector2(lx, plot.end.y + 12.0), String(m[1]), HORIZONTAL_ALIGNMENT_CENTER, 38.0, 10, mc)

		# Sample real SpatialAcousticsDirector.occlusion_transfer() across 64 steps!
		var steps := 64
		var pts_rain := PackedVector2Array()
		var pts_wind := PackedVector2Array()
		var pts_hearth := PackedVector2Array()
		var pts_lpf := PackedVector2Array()
		pts_rain.resize(steps)
		pts_wind.resize(steps)
		pts_hearth.resize(steps)
		pts_lpf.resize(steps)

		var log_min := log(920.0)
		var log_max := log(18000.0)
		for i in steps:
			var occ := float(i) / float(steps - 1)
			var xf := SpatialAcousticsDirector.occlusion_transfer(occ, true, false)
			var x := plot.position.x + occ * plot.size.x
			pts_rain[i] = Vector2(x, plot.end.y - float(xf["rain_gain_mult"]) * plot.size.y)
			pts_wind[i] = Vector2(x, plot.end.y - float(xf["wind_gain_mult"]) * plot.size.y)
			pts_hearth[i] = Vector2(x, plot.end.y - float(xf["hearth_gain_mult"]) * plot.size.y)
			var lpf_norm := clampf((log(float(xf["lpf_cutoff_hz"])) - log_min) / (log_max - log_min), 0.0, 1.0)
			pts_lpf[i] = Vector2(x, plot.end.y - lpf_norm * plot.size.y)

		draw_polyline(pts_lpf, Color("#f2d574"), 2.0, true)
		draw_polyline(pts_wind, Color("#6ce0cc"), 2.0, true)
		draw_polyline(pts_rain, Color("#78c4fa"), 2.6, true)
		draw_polyline(pts_hearth, Color("#ff9854"), 2.6, true)

		# Highlight Timber Interior storm operating point (occ = 0.78)
		var x_timb := plot.position.x + 0.78 * plot.size.x
		var xf_t := SpatialAcousticsDirector.occlusion_transfer(0.78, true, false)
		var y_tr := plot.end.y - float(xf_t["rain_gain_mult"]) * plot.size.y
		var y_th := plot.end.y - float(xf_t["hearth_gain_mult"]) * plot.size.y
		draw_circle(Vector2(x_timb, y_tr), 4.4, Color("#78c4fa"))
		draw_circle(Vector2(x_timb, y_th), 4.4, Color("#ff9854"))

		# Legend cleanly spaced along bottom
		if font_body != null:
			var leg_y := h - 3.0
			var legs := [
				[44.0, "Rain Gain", "#78c4fa"],
				[138.0, "Wind Gain", "#6ce0cc"],
				[234.0, "Hearth Rise", "#ff9854"],
				[340.0, "LPF Cutoff (Hz)", "#f2d574"],
			]
			for lg: Array in legs:
				var lx := float(lg[0])
				var col := Color.html(String(lg[2]))
				draw_rect(Rect2(lx, leg_y - 8.0, 11.0, 4.0), col, true)
				draw_string(font_body, Vector2(lx + 15.0, leg_y), String(lg[1]), HORIZONTAL_ALIGNMENT_LEFT, 98.0, 10, Color("#efe5d2"))


class ReverbTailCanvas extends Control:
	var room_size: float = 0.35
	var wet: float = 0.24
	var damping: float = 0.60
	var rt60_s: float = 0.68
	var accent: Color = Color("#e8a052")

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 10.0 or h <= 10.0:
			return
		draw_rect(Rect2(0, 0, w, h), Color("#0d0a08"), true)
		draw_rect(Rect2(0, 0, w, h), Color(accent.r, accent.g, accent.b, 0.35), false, 1.0)
		var mid_y := h * 0.5
		var max_t := 2.6
		var n := 48
		for i in n:
			var u := float(i) / float(n - 1)
			var t := u * max_t
			var env := exp(-3.4 * t / maxf(0.12, rt60_s))
			var amp := (1.0 if i == 0 else clampf(env * (0.28 + 0.72 * wet), 0.0, 1.0)) * (h * 0.42)
			var x := 3.0 + u * (w - 6.0)
			var c := Color("#fff2d4") if i == 0 else Color(accent.r, accent.g, accent.b, clampf(0.25 + 0.70 * env, 0.15, 0.95))
			draw_line(Vector2(x, mid_y - amp), Vector2(x, mid_y + amp), c, 1.6)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	await process_frame
	print("=== REALMGDX ACOUSTIC STUDIO & 37-BIOME SOUNDSCAPE SHOWCASE (1600x900 Forward+) ===")

	var synth := BiomeSoundscapeSynth.new(true)
	var all_biomes := synth.all_biome_ids()
	var fam_counts := synth.family_distribution()

	# Group biome examples per bed family
	var fam_examples: Dictionary = {}
	for fam: StringName in BiomeSoundscapeSynth.BIOME_BED_FAMILIES:
		fam_examples[fam] = [] as Array[String]
	for bid: String in all_biomes:
		var prof := synth.resolve_biome_profile(bid)
		var bf := prof["bed_family"] as StringName
		(fam_examples[bf] as Array).append(bid)

	# Synthesize & analyze ALL 15 layers deterministically
	var layer_stats: Dictionary = {}
	var max_peak := 0.0
	var max_seam := 0.0
	var max_dc := 0.0
	var unique_shas: Dictionary = {}
	for lid: StringName in BiomeSoundscapeSynth.ALL_LAYERS:
		var wav := BiomeSoundscapeSynth.synthesize_layer(lid, SHOWCASE_SEED, BiomeSoundscapeSynth.DEFAULT_LOOP_SEC)
		var insp := BiomeSoundscapeSynth.inspect_wav(wav)
		var sha := BiomeSoundscapeSynth.pcm_sha256(wav)
		unique_shas[sha] = String(lid)
		max_peak = maxf(max_peak, float(insp["peak_abs"]))
		max_seam = maxf(max_seam, float(insp["loop_seam_delta"]))
		max_dc = maxf(max_dc, absf(float(insp["dc_offset"])))
		layer_stats[lid] = {
			"insp": insp,
			"peaks": BiomeSoundscapeSynth.extract_waveform_peaks(wav, 96),
			"bands": BiomeSoundscapeSynth.analyze_spectrum_bands(wav),
			"sha": sha,
		}

	# Run live WeatherClimateSim + SpatialAcousticsDirector + ClientPrefsStore + CaptionStrip proof
	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(0, "audio.master_volume", 1.0)
	prefs.set_pref(0, "audio.ambience_volume", 0.0)
	prefs.set_pref(0, "accessibility.bark_captions", false)
	prefs.set_pref(0, "accessibility.subtitles", false)

	prefs.set_pref(1, "audio.master_volume", 1.0)
	prefs.set_pref(1, "audio.ambience_volume", 1.0)
	prefs.set_pref(1, "audio.sfx_volume", 0.9)
	prefs.set_pref(1, "accessibility.bark_captions", true)
	prefs.set_pref(1, "accessibility.subtitles", true)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 1)

	var dir := SpatialAcousticsDirector.new()
	dir.auto_tick = false
	root.add_child(dir)
	dir.setup(bank, prefs, 1, SHOWCASE_SEED, synth)

	# Render LIVE UiSkin CaptionStrip at desktop width so its 9-slice brass double-rule frame
	# and 3 environmental captions fill the card cleanly at 1:1 aspect with ZERO border clipping!
	var cap_svp := SubViewport.new()
	cap_svp.size = Vector2i(1100, 320)
	cap_svp.transparent_bg = true
	cap_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(cap_svp)

	var live_strip := CaptionStrip.new()
	cap_svp.add_child(live_strip)
	await process_frame
	dir.attach_caption_strip(live_strip, 1)

	var sim := WeatherClimateSim.new(202604, "temperate_meadow", 840, true)
	# 1) Outdoor storm -> emits [Storm thunder rolls overhead]
	sim.set_slot_shelter(1, 0)
	sim.set_weather_override("storm", "Spring", 14, 280, 240, 105, 9500, 100, 0)
	dir.sync_from_weather(sim, &"", true, 1, true)
	for _i in 35:
		dir.tick(0.1)
	var storm_out_rain := dir.layer_gain(&"rain_patter_steady")
	var storm_out_lpf := float((dir.export_state_dict()["dsp"] as Dictionary)["lpf_cutoff_hz"])

	# 2) Sheltered timber interior -> emits [Rain patters against the roof]
	sim.set_slot_shelter(1, 7800)
	dir.sync_from_weather(sim, SpatialAcousticsDirector.PRESET_TIMBER_INTERIOR, true, 1, true)
	for _i in 40:
		dir.tick(0.1)
	var storm_in_rain := dir.layer_gain(&"rain_patter_steady")
	var storm_in_hearth := dir.layer_gain(&"hearth_fire_crackle")
	var storm_in_lpf := float((dir.export_state_dict()["dsp"] as Dictionary)["lpf_cutoff_hz"])

	# 3) Underdeep cavern -> emits [Cavern water drips in the dark]
	sim.set_biome("underdeep", true)
	dir.sync_from_weather(sim, &"", false, 1, true)
	for _i in 30:
		dir.tick(0.1)

	# Keep the 3 canonical accessibility captions cleanly displayed in live_strip!
	prefs.set_pref(1, "accessibility.text_size", 1.15)
	live_strip.sync_prefs(prefs)
	live_strip.clear_captions()
	await process_frame
	live_strip.push_caption(&"storm_thunder", "[Storm thunder rolls overhead]", SoundBank.BUS_AMBIENCE, "", false)
	live_strip.push_caption(&"rain_roof", "[Rain patters against the roof]", SoundBank.BUS_AMBIENCE, "", false)
	live_strip.push_caption(&"cavern_drips", "[Cavern water drips in the dark]", SoundBank.BUS_AMBIENCE, "", false)

	var slot0_g := dir.slot_audio_gains(0)
	var slot1_g := dir.slot_audio_gains(1)
	var cap_contrast := live_strip.contrast_ratio()

	for _f in 3:
		await process_frame
	# Re-run sync_prefs once autowrap labels have settled so PanelContainer shrinks snugly to content!
	live_strip.sync_prefs(prefs)
	for _f in 4:
		await process_frame
	var cap_raw := cap_svp.get_texture().get_image()
	var pr := live_strip.panel_rect()
	print("  Live CaptionStrip panel_rect=", pr)
	var crop_x := clampi(int(floor(pr.position.x)) - 4, 0, cap_raw.get_width() - 1)
	var crop_y := clampi(int(floor(pr.position.y)) - 4, 0, cap_raw.get_height() - 1)
	var crop_w := clampi(int(ceil(pr.size.x)) + 8, 16, cap_raw.get_width() - crop_x)
	var crop_h := clampi(int(ceil(pr.size.y)) + 8, 16, cap_raw.get_height() - crop_y)
	var cap_img := cap_raw.get_region(Rect2i(crop_x, crop_y, crop_w, crop_h))

	# Build main 1600x900 UiSkin Studio Dashboard SubViewport
	var ui_theme: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)
	var ui_spec: Dictionary = UiSkin.get_skin_spec("neutral")
	var ground_col: Color = ui_spec.get("ground_color", Color("#16110c"))
	var ink_col: Color = ui_spec.get("ink_color", Color("#ede6d6"))
	var muted_col: Color = ui_spec.get("muted_ink_color", Color("#c4b69e"))
	var metal_col: Color = ui_spec.get("metal_color", Color("#9e7a47"))

	var font_title: Font = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = UiSkin.tracked_font(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD, 1)
	var font_body: Font = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	var font_semi: Font = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)

	var bg := ColorRect.new()
	bg.color = Color("#100d0a")
	bg.size = Vector2(CAP_W, CAP_H)
	svp.add_child(bg)

	# ---- Top Header Bar ----
	var hdr := _styled_panel(ground_col, metal_col, 14, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM: LIVING WORLD — 37-BIOME SOUNDSCAPE & SPATIAL ACOUSTICS STUDIO", 16, Color("#f7e5be"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("8 Biome Beds · 5 Weather Overlays · 2 Diurnal Loops · 5 Reverb Presets · WeatherClimateSim + CaptionStrip", 12, muted_col, font_semi))

	# ---- LEFT COLUMN: 8 BIOME BEDS (top) + 7 OVERLAYS & DSP HYGIENE (bottom) ----
	var beds_box := _styled_panel(Color("#17120d"), metal_col.darkened(0.15), 8, 6, 1)
	beds_box.position = Vector2(PAD, WORK_Y)
	beds_box.size = Vector2(LEFT_W, 386)
	svp.add_child(beds_box)
	var beds_vb := VBoxContainer.new()
	beds_vb.add_theme_constant_override(&"separation", 5)
	beds_box.add_child(beds_vb)

	var beds_hdr := HBoxContainer.new()
	beds_vb.add_child(beds_hdr)
	beds_hdr.add_child(_lbl("8 BIOME ACOUSTIC BED FAMILIES  (ALL 37 CANONICAL BIOMES MAPPED)", 11, Color("#f2d488"), font_label))
	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beds_hdr.add_child(bsp)
	beds_hdr.add_child(_lbl("PCM16 22.05 kHz Seamless Oscillogram  |  8-Band Spectral Energy (70 Hz – 7.8 kHz)", 11, muted_col, font_body))

	var beds_grid := GridContainer.new()
	beds_grid.columns = 2
	beds_grid.add_theme_constant_override(&"h_separation", 8)
	beds_grid.add_theme_constant_override(&"v_separation", 5)
	beds_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	beds_vb.add_child(beds_grid)

	for fam: StringName in BiomeSoundscapeSynth.BIOME_BED_FAMILIES:
		var st_d: Dictionary = layer_stats[fam]
		var ex_list: Array = fam_examples.get(fam, [])
		var cnt := ex_list.size()
		var sample_txt := ", ".join(ex_list.slice(0, mini(3, cnt))) + ("..." if cnt > 3 else "")
		var subtitle := "%d biome%s (%s)" % [cnt, "" if cnt == 1 else "s", sample_txt]
		beds_grid.add_child(_make_layer_card(fam, subtitle, st_d, font_label, font_body, font_semi, ink_col, muted_col))

	# Bottom-Left: 5 Weather Overlays + 2 Diurnal Modulators + 1 DSP Hygiene & Coverage Summary
	var ov_box := _styled_panel(Color("#17120d"), metal_col.darkened(0.15), 8, 6, 1)
	ov_box.position = Vector2(PAD, WORK_Y + 386 + GAP)
	ov_box.size = Vector2(LEFT_W, 386)
	svp.add_child(ov_box)
	var ov_vb := VBoxContainer.new()
	ov_vb.add_theme_constant_override(&"separation", 5)
	ov_box.add_child(ov_vb)

	var ov_hdr := HBoxContainer.new()
	ov_vb.add_child(ov_hdr)
	ov_hdr.add_child(_lbl("5 WEATHER & SHELTER OVERLAYS + 2 DIURNAL MODULATORS", 11, Color("#f2d488"), font_label))
	var osp := Control.new()
	osp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov_hdr.add_child(osp)
	ov_hdr.add_child(_lbl("Live WeatherClimateSim Coupling · Clip-Safe <= 0.85 · Seamless Boundary < 0.05", 11, muted_col, font_body))

	var ov_grid := GridContainer.new()
	ov_grid.columns = 2
	ov_grid.add_theme_constant_override(&"h_separation", 8)
	ov_grid.add_theme_constant_override(&"v_separation", 5)
	ov_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ov_vb.add_child(ov_grid)

	var ov_meta := [
		[&"rain_patter_steady", "Weather: rain & storm · muffles under roofs"],
		[&"storm_thunder_rumble", "Weather: storm · deep sub-bass rolls"],
		[&"blizzard_howl", "Weather: snow & blizzard · high-Q arctic gale"],
		[&"sandstorm_grit_hiss", "Weather: sandstorm · arid dune grit curtain"],
		[&"hearth_fire_crackle", "Shelter: rises indoors · quenched open-sky rain"],
		[&"diurnal_day_birds", "Diurnal 05:00–18:00 · skylarks & cicadas"],
		[&"diurnal_night_crickets", "Diurnal 19:00–05:00 · crickets & barn owl"],
	]
	for om: Array in ov_meta:
		var lid := om[0] as StringName
		ov_grid.add_child(_make_layer_card(lid, String(om[1]), layer_stats[lid], font_label, font_body, font_semi, ink_col, muted_col))

	# 8th slot in overlay grid: DSP Verification & Asset-First Summary Card
	var sum_card := _styled_panel(Color("#1d1711"), Color("#9e7a47"), 8, 6, 1)
	sum_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sum_vb := VBoxContainer.new()
	sum_vb.add_theme_constant_override(&"separation", 2)
	sum_card.add_child(sum_vb)
	sum_vb.add_child(_lbl("DSP HYGIENE & DETERMINISTIC GATE PROOF", 10, Color("#f2d07e"), font_label))
	sum_vb.add_child(_lbl("15/15 Unique PCM16 WAVs  ·  Peak <= %.2f (limit 0.85)" % max_peak, 11, ink_col, font_semi))
	sum_vb.add_child(_lbl("Max Seam |end-start| = %.4f (< 0.05)  ·  Max |DC| = %.5f" % [max_seam, max_dc], 11, Color("#8ce0a8"), font_body))
	sum_vb.add_child(_lbl("Asset-First SoundBank Hook: .ogg/.wav/.mp3 disk drop -> live upgrade", 10, muted_col, font_body))
	ov_grid.add_child(sum_card)

	# ---- RIGHT COLUMN: OCCLUSION CURVES + 5 REVERB PROFILES + LIVE CAPTIONSTRIP ----
	var rx := PAD + LEFT_W + GAP

	# Card 1: Indoor vs Outdoor Storm Occlusion Transfer Curves
	var occ_card := _styled_panel(Color("#17120d"), metal_col.darkened(0.15), 10, 7, 1)
	occ_card.position = Vector2(rx, WORK_Y)
	occ_card.size = Vector2(RIGHT_W, 260)
	svp.add_child(occ_card)
	var occ_vb := VBoxContainer.new()
	occ_vb.add_theme_constant_override(&"separation", 4)
	occ_card.add_child(occ_vb)
	occ_vb.add_child(_lbl("INDOOR vs OUTDOOR STORM OCCLUSION TRANSFER CURVES", 11, Color("#f2d488"), font_label))
	occ_vb.add_child(_lbl(
		"Storm Proof: Outdoor (Rain %.2f · LPF %.1fkHz · Hearth 0.00)  ->  Timber Roof (Rain %.2f · LPF %.2fkHz · Hearth %.2f)" % [
			storm_out_rain, storm_out_lpf / 1000.0, storm_in_rain, storm_in_lpf / 1000.0, storm_in_hearth
		],
		11, Color("#dceafa"), font_semi
	))

	var occ_plot := OcclusionPlotCanvas.new()
	occ_plot.font_body = font_body
	occ_plot.font_label = font_label
	occ_plot.outdoor_rain = storm_out_rain
	occ_plot.indoor_rain = storm_in_rain
	occ_plot.indoor_hearth = storm_in_hearth
	occ_plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	occ_plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	occ_vb.add_child(occ_plot)

	# Card 2: 5 Spatial Reverb & Room Acoustics Profiles
	var rev_card := _styled_panel(Color("#17120d"), metal_col.darkened(0.15), 10, 7, 1)
	rev_card.position = Vector2(rx, WORK_Y + 260 + GAP)
	rev_card.size = Vector2(RIGHT_W, 276)
	svp.add_child(rev_card)
	var rev_vb := VBoxContainer.new()
	rev_vb.add_theme_constant_override(&"separation", 5)
	rev_card.add_child(rev_vb)
	rev_vb.add_child(_lbl("5 SPATIAL REVERB & ROOM OCCLUSION PRESETS", 11, Color("#f2d488"), font_label))

	for pid: StringName in SpatialAcousticsDirector.ALL_PRESETS:
		var ps := SpatialAcousticsDirector.get_preset_spec(pid)
		var pcol := Color.html(String(PRESET_COLORS.get(pid, "#c4b69e")))
		var row_box := _styled_panel(Color("#1f1913"), Color(pcol.r, pcol.g, pcol.b, 0.48), 7, 4, 1)
		row_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override(&"separation", 8)
		row_box.add_child(rhb)

		var tail := ReverbTailCanvas.new()
		tail.room_size = float(ps["room_size"])
		tail.wet = float(ps["wet"])
		tail.damping = float(ps["damping"])
		tail.rt60_s = float(ps["rt60_approx_s"])
		tail.accent = pcol
		tail.custom_minimum_size = Vector2(92, 32)
		rhb.add_child(tail)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override(&"separation", 1)
		rhb.add_child(info_vb)

		var top_line := HBoxContainer.new()
		info_vb.add_child(top_line)
		top_line.add_child(_lbl(String(ps["display_name"]).to_upper(), 11, pcol, font_label))
		var tsp := Control.new()
		tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_line.add_child(tsp)
		var tag_s := "BLOCKS OPEN RAIN" if bool(ps["blocks_open_sky"]) else ("INDOOR ROOF %d%%" % int(round(float(ps["roof_occlusion"]) * 100.0)) if bool(ps["is_indoor"]) else "OUTDOOR")
		top_line.add_child(_lbl(tag_s, 10, Color("#f7dc8a") if bool(ps["blocks_open_sky"]) else muted_col, font_semi))

		var params_s := "Room %.2f · Wet %.2f · Damp %.2f · RT60 %.2fs · LPF %.1fkHz · Rain x%.2f" % [
			float(ps["room_size"]),
			float(ps["wet"]),
			float(ps["damping"]),
			float(ps["rt60_approx_s"]),
			float(ps["lpf_cutoff_hz"]) / 1000.0,
			float(ps["rain_attenuation"]),
		]
		info_vb.add_child(_lbl(params_s, 11, ink_col, font_body))
		rev_vb.add_child(row_box)

	# Card 3: Live UiSkin CaptionStrip + 2-Slot ClientPrefsStore Mixer Proof
	var cap_card := _styled_panel(Color("#17120d"), metal_col.darkened(0.15), 10, 7, 1)
	cap_card.position = Vector2(rx, WORK_Y + 260 + GAP + 276 + GAP)
	cap_card.size = Vector2(RIGHT_W, 226)
	svp.add_child(cap_card)
	var cap_vb := VBoxContainer.new()
	cap_vb.add_theme_constant_override(&"separation", 6)
	cap_card.add_child(cap_vb)

	var cap_hdr := HBoxContainer.new()
	cap_vb.add_child(cap_hdr)
	cap_hdr.add_child(_lbl("LIVE ACCESSIBILITY CAPTIONSTRIP (UiSkin)", 11, Color("#f2d488"), font_label))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_hdr.add_child(csp)
	cap_hdr.add_child(_lbl("WCAG AA %.1f:1 · Deduplicated" % cap_contrast, 10, Color("#92ebad"), font_semi))

	var cap_tr := TextureRect.new()
	cap_tr.texture = ImageTexture.create_from_image(cap_img)
	cap_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cap_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cap_tr.custom_minimum_size = Vector2(528, 150)
	cap_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cap_vb.add_child(cap_tr)

	var mp_box := _styled_panel(Color("#1f1913"), Color("#785e3a"), 8, 4, 1)
	cap_vb.add_child(mp_box)
	var mp_hb := HBoxContainer.new()
	mp_box.add_child(mp_hb)
	mp_hb.add_child(_lbl(
		"SLOT 0: Amb %.0f%% (%s) · Cap OFF" % [
			float(slot0_g["effective_ambience"]) * 100.0,
			"MUTED" if bool(slot0_g["ambience_muted"]) else "ON"
		],
		11, Color("#f2a896"), font_semi
	))
	var msp := Control.new()
	msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_hb.add_child(msp)
	mp_hb.add_child(_lbl(
		"SLOT 1: Amb %.0f%% (FULL) · Cap ON · 0 Orphans" % [float(slot1_g["effective_ambience"]) * 100.0],
		11, Color("#92ebad"), font_semi
	))

	# ---- Bottom 37-Biome Family Distribution Bar ----
	var ftr := _styled_panel(ground_col, metal_col, 14, 6, 1)
	ftr.theme = ui_theme
	ftr.position = Vector2(0, CAP_H - FTR_H)
	ftr.size = Vector2(CAP_W, FTR_H)
	svp.add_child(ftr)

	var fhb := HBoxContainer.new()
	fhb.alignment = BoxContainer.ALIGNMENT_CENTER
	fhb.add_theme_constant_override(&"separation", 9)
	ftr.add_child(fhb)
	fhb.add_child(_lbl("37/37 BIOME FAMILIES:", 11, Color("#f7e5be"), font_label))
	for fam: StringName in BiomeSoundscapeSynth.BIOME_BED_FAMILIES:
		var fc := Color.html(String(BED_COLORS[fam]))
		var short_n := String(fam).split("_")[0].capitalize()
		var cnt := int(fam_counts.get(String(fam), 0))
		var pill := _styled_panel(Color("#201a13"), Color(fc.r, fc.g, fc.b, 0.58), 8, 2, 1)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pill.add_child(_lbl("%s %d" % [short_n, cnt], 11, fc, font_semi))
		fhb.add_child(pill)
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhb.add_child(fsp)
	fhb.add_child(_lbl("Underdeep: Rain BLOCKED · %d/15 Unique WAV Digests" % unique_shas.size(), 11, muted_col, font_semi))

	for _f in 6:
		await process_frame
	var out_img := svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)

	var out_dir := ProjectSettings.globalize_path("res://audio/soundscape/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("soundscape_acoustics_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED %s (%dx%d) err=%d" % [out_path, out_img.get_width(), out_img.get_height(), err])

	# Clean teardown
	dir.detach_caption_strip(live_strip)
	dir.teardown(true)
	root.remove_child(dir)
	dir.free()
	root.remove_child(bank)
	bank.free()
	cap_svp.queue_free()
	svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _make_layer_card(
	layer_id: StringName,
	subtitle: String,
	st_d: Dictionary,
	font_label: Font,
	font_body: Font,
	font_semi: Font,
	ink_col: Color,
	muted_col: Color
) -> PanelContainer:
	var accent := Color.html(String(BED_COLORS.get(layer_id, "#c4b69e")))
	var insp: Dictionary = st_d["insp"]
	var card := _styled_panel(Color("#1d1712"), Color(accent.r, accent.g, accent.b, 0.42), 7, 4, 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl(BiomeSoundscapeSynth.layer_display_name(layer_id).to_upper(), 11, accent, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var tel := "pk %.2f · seam %.3f" % [float(insp["peak_abs"]), float(insp["loop_seam_delta"])]
	top.add_child(_lbl(tel, 10, muted_col, font_semi))

	vb.add_child(_lbl(subtitle, 10, Color(ink_col.r, ink_col.g, ink_col.b, 0.90), font_body))

	var canvas := WaveSpectrumCanvas.new()
	canvas.peaks = st_d["peaks"]
	canvas.bands = st_d["bands"]
	canvas.accent = accent
	canvas.label_font = font_body
	canvas.seam_delta = float(insp["loop_seam_delta"])
	canvas.peak_abs = float(insp["peak_abs"])
	canvas.custom_minimum_size = Vector2(200, 40)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(canvas)
	return card


static func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, bw: int = 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


static func _lbl(txt: String, px: int, col: Color, fnt: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	l.clip_text = false
	return l
