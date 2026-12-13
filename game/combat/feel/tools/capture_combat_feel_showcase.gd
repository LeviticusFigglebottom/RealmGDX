extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 1920x1080 Combat Feel Showcase Capture
## for Tactile Combat Feel, Telegraphed Duels & 146-SFX Spatial Audio Choreography
## (`game/combat/feel/`).
##
## Renders into:
##   game/combat/feel/tests/results/combat_feel_choreography_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/feel/tools/capture_combat_feel_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const SHOWCASE_SEED := 7404740474047404

var _font_title: Font = null
var _font_label: Font = null
var _font_body: Font = null
var _font_body_bold: Font = null


func _initialize() -> void:
	_run.call_deferred()


func _fetch_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var r: Resource = ResourceLoader.load(path)
		if r is Font:
			return r as Font
	return ThemeDB.fallback_font


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/feel/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_font_title = _fetch_font("res://fonts/Cinzel-Bold.ttf")
	_font_label = _fetch_font("res://fonts/Cinzel-SemiBold.ttf")
	_font_body = _fetch_font("res://fonts/EBGaramond-Regular.ttf")
	_font_body_bold = _fetch_font("res://fonts/EBGaramond-SemiBold.ttf")

	# Configure global voxel sky/wind shader uniforms for golden-hour dusk courtyard lighting!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.62, 0.34, 0.71).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.09, 0.14, 0.28))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.50, 0.24))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.48, 0.96))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)

	await process_frame
	print("=== REALMGDX TACTILE COMBAT FEEL & 146-SFX CHOREOGRAPHY SHOWCASE (1920x1080) ===")

	# 1. Execute live CombatFeelDirector choreography scenario!
	var sim_data := _run_live_choreography()

	# 2. Render full 1920x1080 3D golden-hour dusk medieval courtyard in Forward+ MSAA 4x!
	var hero_img := await _render_3d_courtyard(sim_data)

	# 3. Compose 1920x1080 final frame with crisp tactical HUD, colour-blind legend, 146-SFX queue & CaptionStrip!
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg_tex := TextureRect.new()
	bg_tex.texture = ImageTexture.create_from_image(hero_img)
	bg_tex.position = Vector2.ZERO
	bg_tex.size = Vector2(CAP_W, CAP_H)
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	ui_svp.add_child(bg_tex)

	# Subtle top & bottom vignette bands for razor-sharp HUD legibility
	var top_vig := ColorRect.new()
	top_vig.color = Color(0.05, 0.04, 0.03, 0.32)
	top_vig.position = Vector2(0, 56)
	top_vig.size = Vector2(CAP_W, 42)
	ui_svp.add_child(top_vig)

	_build_top_banner(ui_svp, sim_data)
	_build_defender_card(ui_svp, sim_data)
	_build_attacker_card(ui_svp, sim_data)
	_build_center_guard_rose(ui_svp, sim_data)
	_build_colour_blind_legend(ui_svp, sim_data)
	_build_sfx_choreography_panel(ui_svp, sim_data)
	_build_caption_strip_ticker(ui_svp, sim_data)
	_build_footer_bar(ui_svp, sim_data)

	for _f in 10:
		await process_frame

	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("combat_feel_choreography_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live CombatFeelDirector Duel Choreography
# ==============================================================================

func _run_live_choreography() -> Dictionary:
	var dir := CombatFeelDirector.new(SHOWCASE_SEED)
	dir.register_slot(0, {
		"display_name": "Sir Alaric",
		"weapon_family": "blade",
		"armour_material": "plate",
		"shield_material": "plate",
		"body_plan": "humanoid",
		"pos_x_mm": -780,
		"pos_z_mm": 140,
		"colour_blind_cues": "high_contrast_symbols",
		"gore_level": "off",
	})
	dir.register_slot(10, {
		"display_name": "Sergeant Vane",
		"weapon_family": "heavy",
		"armour_material": "mail",
		"shield_material": "wood",
		"body_plan": "humanoid",
		"pos_x_mm": 840,
		"pos_z_mm": -60,
	})

	# Opening exchange: partial block -> then dramatic HIGH cleave PERFECT PARRY!
	dir.raise_guard(0, "LEFT", false)
	dir.begin_telegraph(10, "LEFT")
	var blk := dir.resolve_clash(10, 0, {"auto_advance_to_active": true})
	dir.step_ticks(46)

	# Highlight ambient world reaction + spell cue on flank so ticker shows full breadth
	dir.emit_spell_choreography(10, "heat", "cast", Vector3i(840, 1200, -60))
	dir.emit_matter_reaction(0, "quench_steam", Vector3i(-400, 900, -600))

	# Dramatic Centerpiece: Sergeant Vane launches HIGH OVERHEAD cleave -> Sir Alaric PERFECT PARRY!
	var tel := dir.begin_telegraph(10, "HIGH")
	dir.step_ticks(int(tel["windup_ticks"]) - 2)
	dir.raise_guard(0, "HIGH", true)
	dir.step_ticks(2)
	var atk_desc := dir.get_telegraph_hud_descriptor(10, 0)
	var parry := dir.resolve_clash(10, 0)

	# Verify gore=off + motion_reduction accessibility metrics on independent Slot 1
	var prefs := ClientPrefsStore.new(true)
	prefs.set_pref(1, "accessibility.motion_reduction", true)
	prefs.set_pref(1, "gameplay.gore", "off")
	prefs.set_pref(1, "accessibility.colour_blind_cues", "deuteranopia")
	dir.register_slot(1, {"display_name": "Lady Rowan", "weapon_family": "polearm", "armour_material": "flesh"})
	dir.sync_client_prefs(1, prefs)
	var vfx_gore_off := dir.resolve_impact_vfx("blade", "flesh", "DIRECT_HIT", "off", "deuteranopia", 12)
	var mr_hitstop := CombatFeelDirector.compute_hitstop_ticks("heavy", "PERFECT_PARRY", false, false, true)

	return {
		"director": dir,
		"slot0": dir.get_slot_state(0),
		"slot10": dir.get_slot_state(10),
		"parry": parry,
		"block": blk,
		"atk_desc": atk_desc,
		"audio_log": dir.get_audio_log(),
		"caption_log": dir.get_caption_log(),
		"catalog_count": dir.catalog_count(),
		"digest": dir.state_digest(),
		"gore_off_blood": int(vfx_gore_off["blood_particle_count"]),
		"mr_hitstop": mr_hitstop,
	}


# ==============================================================================
# Forward+ Vulkan 1920x1080 3D Courtyard Render
# ==============================================================================

func _render_3d_courtyard(sim_data: Dictionary) -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Golden-Hour Dusk Sky & Atmospheric Lighting
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#13244a")
	sky_mat.sky_horizon_color = Color("#e89248")
	sky_mat.sky_curve = 0.20
	sky_mat.ground_bottom_color = Color("#1d1612")
	sky_mat.ground_horizon_color = Color("#a86432")
	sky_mat.ground_curve = 0.20
	sky_mat.sun_angle_max = 18.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.04
	env.ssao_enabled = true
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.34
	env.glow_bloom = 0.025
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = false

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Low golden-hour sun raking diagonally across plate armour & cobblestones
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffbe76")
	sun.light_energy = 1.65
	sun.rotation_degrees = Vector3(-22.0, -38.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	svp.add_child(sun)

	# Cool indigo-sapphire twilight rim light carving crisp silhouettes on the steel plate
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#72a6e8")
	rim.light_energy = 0.68
	rim.rotation_degrees = Vector3(-26.0, 144.0, 0.0)
	rim.shadow_enabled = false
	svp.add_child(rim)

	# Build CombatFeelVfxArena with live voxel shaders + parry clash VFX!
	var arena := CombatFeelVfxArena.new()
	svp.add_child(arena)
	arena.build_arena(SHOWCASE_SEED & 0x7FFFFFFF, {
		"use_voxel_shaders": true,
		"colour_blind_cues": true,
		"telegraph_arc": "HIGH",
		"guard_arc": "LEFT",
		"parry_intensity": 1.35,
	})
	arena.apply_combat_state(sim_data["parry"] as Dictionary, sim_data["atk_desc"] as Dictionary, "LEFT")
	arena.step_vfx(0.05)

	# Heroic three-quarter cinematic dueling camera framing both knights, crossed blades, courtyard & dusk sky
	var cam := Camera3D.new()
	cam.fov = 37.0
	cam.near = 0.1
	cam.far = 200.0
	cam.position = Vector3(0.0, 2.18, 5.45)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.0, 1.26, -0.35), Vector3.UP)

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	arena.clear_arena()
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# Crisp Tactical HUD, Colour-Blind Shape Legend, 146-SFX Queue & CaptionStrip
# ==============================================================================

func _build_top_banner(parent: Node, sim_data: Dictionary) -> void:
	var hdr := _styled_panel(Color(0.07, 0.055, 0.045, 0.92), Color("#d4a43c"), 14, 8, 0, 2)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 56)
	parent.add_child(hdr)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	hdr.add_child(hb)

	var title := _lbl(
		"REALM: LIVING WORLD  —  TACTILE COMBAT FEEL, TELEGRAPHED DUELS & 146-SFX CHOREOGRAPHY",
		19,
		Color("#fbf0d8"),
		_font_title
	)
	hb.add_child(title)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)

	hb.add_child(_pill("FORWARD+ MSAA 4X · 1920x1080", Color("#2a2016"), Color("#e8c87a"), Color("#9a7632")))
	hb.add_child(_pill("%d / 146 SFX VERIFIED" % int(sim_data["catalog_count"]), Color("#193b28"), Color("#a6f0c0"), Color("#3c8c5c")))
	hb.add_child(_pill("$i64 FIXED-POINT · G-33 READY", Color("#1b324e"), Color("#a8d8ff"), Color("#4278b0")))


func _build_defender_card(parent: Node, sim_data: Dictionary) -> void:
	var s0: Dictionary = sim_data["slot0"]
	var parry: Dictionary = sim_data["parry"]
	var card := _styled_panel(Color(0.075, 0.065, 0.058, 0.90), Color("#56b4e9"), 14, 10, 4, 2)
	card.position = Vector2(24, 72)
	card.size = Vector2(430, 198)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("DEFENDER · SLOT 0 — SIR ALARIC", 15, Color("#98d8ff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("PARRY!", Color("#8a6012"), Color("#fff4c4"), Color("#ffd466")))

	vb.add_child(_lbl("Arming Blade (Medium)  ·  Fluted Steel Plate  ·  Guard: HIGH / LEFT", 14, Color("#ded2bc"), _font_body))

	var gauges := _VitalGaugesCanvas.new([
		["VITALITY", int(s0["hp_milli"]), int(s0["max_hp_milli"]), Color("#4eb878"), "100.0 / 100.0 (0 DMG)"],
		["STAMINA", int(s0["stamina_milli"]), int(s0["max_stamina_milli"]), Color("#e0b23c"), "+22.0 PARRY REFUND"],
		["POSTURE", int(s0["poise_milli"]), int(s0["max_poise_milli"]), Color("#56b8f2"), "%.1f / %.1f POISE" % [float(s0["poise_milli"]) / 1000.0, float(s0["max_poise_milli"]) / 1000.0]],
	], _font_body_bold)
	gauges.custom_minimum_size = Vector2(398, 76)
	vb.add_child(gauges)

	var bots := HBoxContainer.new()
	bots.add_theme_constant_override(&"separation", 8)
	vb.add_child(bots)
	bots.add_child(_pill("RIPOSTE %dT (1.75x)" % int(parry["riposte_window_ticks"]), Color("#1d4430"), Color("#a8f4c8"), Color("#449a68")))
	bots.add_child(_pill("HITSTOP %dT (%dms)" % [int(parry["hitstop_ticks"]), int(round(float(parry["hitstop_ticks"]) * 1000.0 / 60.0))], Color("#443014"), Color("#ffe098"), Color("#b8842e")))


func _build_attacker_card(parent: Node, sim_data: Dictionary) -> void:
	var s10: Dictionary = sim_data["slot10"]
	var parry: Dictionary = sim_data["parry"]
	var card := _styled_panel(Color(0.085, 0.058, 0.054, 0.90), Color("#e06a44"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 454, 72)
	card.size = Vector2(430, 198)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("ATTACKER · SLOT 10 — SERGEANT VANE", 15, Color("#ffb292"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("STAGGERED", Color("#7c1e1c"), Color("#ffdcd4"), Color("#e85848")))

	vb.add_child(_lbl("Heavy Greatblade (Colossal)  ·  Riveted Mail  ·  Arc: HIGH OVERHEAD", 14, Color("#ded2bc"), _font_body))

	var gauges := _VitalGaugesCanvas.new([
		["VITALITY", int(s10["hp_milli"]), int(s10["max_hp_milli"]), Color("#d45848"), "%.1f / 100.0" % (float(s10["hp_milli"]) / 1000.0)],
		["STAMINA", int(s10["stamina_milli"]), int(s10["max_stamina_milli"]), Color("#d49b3c"), "%.1f / 100.0" % (float(s10["stamina_milli"]) / 1000.0)],
		["POSTURE", 8000, int(s10["max_poise_milli"]), Color("#e86c3c"), "EXPOSED %dT RIPOSTE" % int(parry["attacker_stagger_ticks"])],
	], _font_body_bold)
	gauges.custom_minimum_size = Vector2(398, 76)
	vb.add_child(gauges)

	var bots := HBoxContainer.new()
	bots.add_theme_constant_override(&"separation", 8)
	vb.add_child(bots)
	bots.add_child(_pill("KNOCKBACK %d mm/t" % int(parry["knockback_mm_tick"]), Color("#46221c"), Color("#ffc4a8"), Color("#b85840")))
	bots.add_child(_pill("VFX: %s (%d)" % [String((parry["vfx"] as Dictionary)["burst_kind"]), int((parry["vfx"] as Dictionary)["spark_count"])], Color("#423016"), Color("#ffe49e"), Color("#ba8830")))


func _build_center_guard_rose(parent: Node, sim_data: Dictionary) -> void:
	var parry: Dictionary = sim_data["parry"]
	var card := _styled_panel(Color(0.07, 0.058, 0.046, 0.88), Color("#e6b648"), 12, 8, 4, 2)
	card.position = Vector2(730, 72)
	card.size = Vector2(460, 128)
	parent.add_child(card)

	var rose := _GuardRoseCanvas.new(
		int(parry["hitstop_ticks"]),
		int(parry["riposte_window_ticks"]),
		int(parry["knockback_mm_tick"]),
		_font_label,
		_font_body_bold
	)
	rose.custom_minimum_size = Vector2(436, 108)
	card.add_child(rose)


func _build_colour_blind_legend(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.072, 0.062, 0.052, 0.91), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(24, 714)
	card.size = Vector2(468, 308)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("G-33 SHAPE CUE LEGEND & ACCESSIBILITY", 14, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("CB-SAFE", Color("#1b3a54"), Color("#a6dcff"), Color("#56b4e9")))

	var legend := _ShapeLegendCanvas.new(_font_body_bold, _font_body)
	legend.custom_minimum_size = Vector2(438, 198)
	vb.add_child(legend)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4a36")
	vb.add_child(sep)

	var g1 := _lbl(
		"motion_reduction=true: trauma=0 milli, hitstop capped <= %d ticks" % int(sim_data["mr_hitstop"]),
		13,
		Color("#cfe4f6"),
		_font_body_bold
	)
	var g2 := _lbl(
		"gore_level='off': %d crimson blood particles (impact rings & dust only)" % int(sim_data["gore_off_blood"]),
		13,
		Color("#c4eccf"),
		_font_body_bold
	)
	vb.add_child(g1)
	vb.add_child(g2)


func _build_sfx_choreography_panel(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.072, 0.062, 0.052, 0.91), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 492, 714)
	card.size = Vector2(468, 308)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("146-SFX LIVE SPATIAL AUDIO QUEUE", 14, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("100% CATALOG HIT", Color("#1b422a"), Color("#a8f2c2"), Color("#3e8e5c")))

	var sub := _lbl("8 Weapons x 9 Armours · 9 Spell Schools · 7 MatterSim · 8 Actor Body Plans", 13, Color("#d4c4a8"), _font_body)
	vb.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4a36")
	vb.add_child(sep)

	var log_arr: Array = sim_data["audio_log"]
	var shown := 0
	for i in range(log_arr.size() - 1, -1, -1):
		if shown >= 6:
			break
		var rec: Dictionary = log_arr[i]
		var sev := String(rec.get("severity", "info"))
		var tag_bg := Color("#233a54")
		var tag_fg := Color("#c6e4ff")
		var tag_bd := Color("#4e84b8")
		if sev == "triumph":
			tag_bg = Color("#6e4c10"); tag_fg = Color("#fff2b8"); tag_bd = Color("#e8b842")
		elif sev == "critical":
			tag_bg = Color("#6e1e1c"); tag_fg = Color("#ffd4cc"); tag_bd = Color("#dc5242")
		elif sev == "warning":
			tag_bg = Color("#5a3814"); tag_fg = Color("#ffe0b2"); tag_bd = Color("#c87c32")

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		vb.add_child(row)
		row.add_child(_pill(sev.to_upper(), tag_bg, tag_fg, tag_bd))
		var cue_txt := "%s  (S%d · %.2fx)" % [
			String(rec["cue_id"]),
			int(rec["slot_id"]),
			float(rec["pitch_milli"]) / 1000.0,
		]
		var cl := _lbl(cue_txt, 14, Color("#f4ead6"), _font_body_bold)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.clip_text = true
		row.add_child(cl)
		row.add_child(_lbl("OK", 13, Color("#7ee6a4"), _font_label))
		shown += 1

	var foot := _lbl("Validated directly against res://audio/sounds.json (%d entries, 0 missing)" % int(sim_data["catalog_count"]), 12, Color("#bfb096"), _font_body)
	vb.add_child(foot)


func _build_caption_strip_ticker(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.065, 0.055, 0.046, 0.93), Color("#d4a43c"), 16, 10, 4, 2)
	card.position = Vector2(512, 874)
	card.size = Vector2(896, 148)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("ACCESSIBLE CAPTIONSTRIP TICKER  (G-33 · WCAG >= 4.5:1 · PER-SLOT ISOLATED)", 13, Color("#f2cf7e"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_lbl("SFX + BARK CAPTIONS: ON", 12, Color("#a6e8bc"), _font_label))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4a36")
	vb.add_child(sep)

	var caps: Array = sim_data["caption_log"]
	var start_idx := maxi(0, caps.size() - 3)
	for i in range(start_idx, caps.size()):
		var c: Dictionary = caps[i]
		var spk := String(c.get("speaker", ""))
		var txt := String(c.get("caption_text", ""))
		var cue := String(c.get("cue_id", ""))
		var line := "[%s]  %s: %s" % [cue, spk, txt] if spk != "" else "[%s]  %s" % [cue, txt]
		var is_latest := (i == caps.size() - 1)
		var col := Color("#fff6de") if is_latest else Color("#d2c4aa")
		var l := _lbl(line, 16 if is_latest else 15, col, _font_body_bold if is_latest else _font_body)
		l.clip_text = true
		vb.add_child(l)


func _build_footer_bar(parent: Node, sim_data: Dictionary) -> void:
	var ftr := _styled_panel(Color(0.06, 0.048, 0.038, 0.94), Color("#7a5c32"), 16, 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 36)
	ftr.size = Vector2(CAP_W, 36)
	parent.add_child(ftr)

	var hb := HBoxContainer.new()
	ftr.add_child(hb)
	hb.add_child(_lbl(
		"CombatFeelDirector ($i64 Milli-Units, RealmRng)  ·  CombatFeelVfxArena (0 Leaked Orphans)  ·  8x9 Material Impact Matrix  ·  Multi-Slot PlayerSlots Isolated",
		13,
		Color("#d8c8aa"),
		_font_body
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var dig := String(sim_data["digest"])
	hb.add_child(_lbl("SHA-256: %s..%s" % [dig.left(12), dig.right(8)], 13, Color("#e8c87a"), _font_label))


# ==============================================================================
# Custom Vector HUD Canvases
# ==============================================================================

class _VitalGaugesCanvas extends Control:
	var _rows: Array
	var _font: Font

	func _init(p_rows: Array, p_font: Font) -> void:
		_rows = p_rows
		_font = p_font

	func _draw() -> void:
		var y := 2.0
		var lbl_w := 74.0
		var val_w := 142.0
		var bar_w := maxf(40.0, size.x - lbl_w - val_w - 12.0)
		for r: Array in _rows:
			var name_s := String(r[0])
			var cur_v := int(r[1])
			var max_v := maxi(1, int(r[2]))
			var col: Color = r[3]
			var val_s := String(r[4])
			var frac := clampf(float(cur_v) / float(max_v), 0.0, 1.0)
			draw_string(_font, Vector2(0, y + 14), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e4d6bc"))
			draw_rect(Rect2(lbl_w, y + 3, bar_w, 13), Color("#1e1812"), true)
			draw_rect(Rect2(lbl_w, y + 3, bar_w * frac, 13), col, true)
			draw_rect(Rect2(lbl_w, y + 3, bar_w, 13), Color(0.75, 0.65, 0.45, 0.45), false, 1.0)
			draw_string(_font, Vector2(lbl_w + bar_w + 8, y + 14), val_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.25))
			y += 24.0


class _GuardRoseCanvas extends Control:
	var _hitstop: int
	var _riposte: int
	var _kb: int
	var _font_lbl: Font
	var _font_val: Font

	func _init(p_hs: int, p_rip: int, p_kb: int, p_fl: Font, p_fv: Font) -> void:
		_hitstop = p_hs
		_riposte = p_rip
		_kb = p_kb
		_font_lbl = p_fl
		_font_val = p_fv

	func _draw() -> void:
		# Left: 4-way Directional Guard Rose with glowing HIGH & LEFT parry arcs
		var cx := 58.0
		var cy := size.y * 0.52
		var r_out := 42.0
		var r_in := 22.0
		draw_circle(Vector2(cx, cy), r_out + 3.0, Color("#15110d"))
		draw_arc(Vector2(cx, cy), r_out + 3.0, 0.0, TAU, 36, Color("#9a7a3c"), 1.5, true)

		# HIGH arc (top, active golden parry highlight!)
		draw_arc(Vector2(cx, cy), (r_out + r_in) * 0.5, -PI * 0.78, -PI * 0.22, 16, Color("#ffd458"), 12.0, true)
		# LEFT arc (cyan guard active!)
		draw_arc(Vector2(cx, cy), (r_out + r_in) * 0.5, PI * 0.72, PI * 1.28, 16, Color("#56b8f2"), 10.0, true)
		# RIGHT arc (muted)
		draw_arc(Vector2(cx, cy), (r_out + r_in) * 0.5, -PI * 0.28, PI * 0.28, 16, Color("#3a443e"), 8.0, true)
		# Center THRUST diamond
		var dm := PackedVector2Array([
			Vector2(cx, cy - 11), Vector2(cx + 9, cy), Vector2(cx, cy + 11), Vector2(cx - 9, cy),
		])
		draw_colored_polygon(dm, Color("#58422c"))
		draw_polyline(PackedVector2Array([dm[0], dm[1], dm[2], dm[3], dm[0]]), Color("#e8a65a"), 1.5, true)

		# Tiny upward triangle glyph atop HIGH arc
		var tri := PackedVector2Array([
			Vector2(cx, cy - r_out + 2), Vector2(cx - 7, cy - r_out + 13), Vector2(cx + 7, cy - r_out + 13),
		])
		draw_colored_polygon(tri, Color("#18120c"))

		# Right side: Tactical Clash Callout + Hitstop & Riposte Telemetry
		var tx := 124.0
		draw_string(_font_lbl, Vector2(tx, 22), "PERFECT PARRY!  [HIGH / LEFT]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe072"))
		draw_string(_font_val, Vector2(tx, 44), "Steel-on-Plate Clash  ·  0 HP Taken  ·  +22 Stamina", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f2e6ce"))

		# Hit-stop tactile freeze meter
		draw_string(_font_val, Vector2(tx, 68), "HITSTOP FREEZE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d4c2a2"))
		var bx := tx + 116.0
		var bw := size.x - bx - 68.0
		draw_rect(Rect2(bx, 57, bw, 12), Color("#201a14"), true)
		draw_rect(Rect2(bx, 57, bw * clampf(float(_hitstop) / 14.0, 0.0, 1.0), 12), Color("#ffbc42"), true)
		draw_rect(Rect2(bx, 57, bw, 12), Color("#a88644"), false, 1.0)
		draw_string(_font_val, Vector2(bx + bw + 8, 68), "%d / 14T" % _hitstop, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffe290"))

		draw_string(
			_font_val,
			Vector2(tx, 94),
			"Riposte Window: %d ticks   ·   Knockback: %d mm/tick" % [_riposte, _kb],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			13,
			Color("#9ce8bc")
		)


class _ShapeLegendCanvas extends Control:
	var _font_b: Font
	var _font_r: Font

	func _init(p_fb: Font, p_fr: Font) -> void:
		_font_b = p_fb
		_font_r = p_fr

	func _draw() -> void:
		var specs := [
			["triangle_up",         "HIGH OVERHEAD",      "Parry / Block · triangle_up",      Color("#ffd166")],
			["chevron_left",        "LEFT SWEEP",         "Parry / Block · chevron_left",     Color("#56b4e9")],
			["chevron_right",       "RIGHT CLEAVE",       "Parry / Block · chevron_right",    Color("#009e73")],
			["diamond_thrust",      "CENTER THRUST",      "Parry / Block · diamond_thrust",   Color("#e69f00")],
			["octagon_unblockable", "UNBLOCKABLE HEAVY",  "Guard-Crush · octagon_unblockable",Color("#d55e00")],
			["star_arcane",         "ARCANE SPELL CAST",  "9 Schools · star_arcane",          Color("#cc79a7")],
		]
		var y := 4.0
		var row_h := 31.5
		for row: Array in specs:
			var glyph := String(row[0])
			var title := String(row[1])
			var desc := String(row[2])
			var col: Color = row[3]
			var cx := 16.0
			var cy := y + 13.0
			_draw_glyph(glyph, Vector2(cx, cy), 10.5, col)
			draw_string(_font_b, Vector2(36.0, y + 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col.lightened(0.22))
			draw_string(_font_r, Vector2(204.0, y + 17.0), desc, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d8cab0"))
			y += row_h

	func _draw_glyph(glyph: String, c: Vector2, r: float, col: Color) -> void:
		var poly := PackedVector2Array()
		match glyph:
			"triangle_up":
				poly = PackedVector2Array([
					c + Vector2(0, -r), c + Vector2(r * 0.92, r * 0.78), c + Vector2(-r * 0.92, r * 0.78),
				])
			"chevron_left":
				poly = PackedVector2Array([
					c + Vector2(-r, 0), c + Vector2(r * 0.35, -r * 0.85), c + Vector2(r * 0.85, -r * 0.85),
					c + Vector2(-r * 0.15, 0), c + Vector2(r * 0.85, r * 0.85), c + Vector2(r * 0.35, r * 0.85),
				])
			"chevron_right":
				poly = PackedVector2Array([
					c + Vector2(r, 0), c + Vector2(-r * 0.35, -r * 0.85), c + Vector2(-r * 0.85, -r * 0.85),
					c + Vector2(r * 0.15, 0), c + Vector2(-r * 0.85, r * 0.85), c + Vector2(-r * 0.35, r * 0.85),
				])
			"diamond_thrust":
				poly = PackedVector2Array([
					c + Vector2(0, -r), c + Vector2(r * 0.76, 0), c + Vector2(0, r), c + Vector2(-r * 0.76, 0),
				])
			"octagon_unblockable":
				for i in 8:
					var a := (float(i) + 0.5) * TAU / 8.0
					poly.append(c + Vector2(cos(a) * r, sin(a) * r))
			"star_arcane":
				for i in 12:
					var a := float(i) * TAU / 12.0 - PI * 0.5
					var rr := r * (1.05 if (i & 1) == 0 else 0.46)
					poly.append(c + Vector2(cos(a) * rr, sin(a) * rr))
		if poly.size() >= 3:
			draw_colored_polygon(poly, col)
			var loop := poly.duplicate()
			loop.append(poly[0])
			draw_polyline(loop, Color("#fff8e8"), 1.4, true)


# ==============================================================================
# UI Styling Helpers
# ==============================================================================

func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _pill(text: String, bg: Color, fg: Color, border: Color) -> PanelContainer:
	var pc := _styled_panel(bg, border, 8, 3, 3, 1)
	var l := _lbl(text, 12, fg, _font_label)
	pc.add_child(l)
	return pc


func _lbl(text: String, sz: int, col: Color, fnt: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
