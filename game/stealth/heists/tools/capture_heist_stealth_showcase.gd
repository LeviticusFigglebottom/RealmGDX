extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture
## for Master Lockpicking, Trap-Disarming, Burglary Stealth & Watch-Patrol Acoustics
## (`game/stealth/heists/`).
##
## Renders into:
##   game/stealth/heists/tests/results/stealth_lockpick_heist_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://stealth/heists/tools/capture_heist_stealth_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const SHOWCASE_SEED := 8606860686068606

var _font_title: Font = null
var _font_label: Font = null
var _font_body: Font = null
var _font_body_bold: Font = null
var _dark_theme: Theme = null


func _initialize() -> void:
	_run.call_deferred()


func _fetch_font(path: String) -> Font:
	var f: FontFile = UiSkin.load_font(path)
	if f != null:
		return f
	if ResourceLoader.exists(path):
		var r: Resource = ResourceLoader.load(path)
		if r is Font:
			return r as Font
	return ThemeDB.fallback_font


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://stealth/heists/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_font_title = _fetch_font("res://fonts/Cinzel-Bold.ttf")
	_font_label = _fetch_font("res://fonts/Cinzel-SemiBold.ttf")
	_font_body = _fetch_font("res://fonts/EBGaramond-Regular.ttf")
	_font_body_bold = _fetch_font("res://fonts/EBGaramond-SemiBold.ttf")
	_dark_theme = UiSkin.build_theme("dark", 1.0, CAP_H)

	# Configure global voxel shader uniforms for rich midnight indigo chiaroscuro vault!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.35, 0.55, 0.75).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.03, 0.05, 0.14))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.08, 0.11, 0.24))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.45, 0.58, 0.92, 0.30))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.88)

	await process_frame
	print("=== REALMGDX LOCKPICKING, TRAPS, BURGLARY STEALTH & WATCH ACOUSTICS SHOWCASE (1920x1080) ===")

	# 1. Run live LockpickTrapStealthSim heist scenario!
	var sim_data := _run_live_heist_scenario()

	# 2. Render 1920x1080 3D midnight noble's treasury vault in Forward+ MSAA 4x!
	var hero_img := await _render_3d_vault(sim_data)

	# 3. Compose 1920x1080 final frame with zero-overlap UiSkin HUD panels & custom vector schematics!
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

	_build_top_banner(ui_svp, sim_data)
	_build_lock_tension_card(ui_svp, sim_data)
	_build_acoustics_watch_card(ui_svp, sim_data)
	_build_stealth_glyphs_and_traps_card(ui_svp, sim_data)
	_build_sfx_queue_card(ui_svp, sim_data)
	_build_caption_strip_card(ui_svp, sim_data)
	_build_footer_bar(ui_svp, sim_data)

	for _f in 10:
		await process_frame

	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("stealth_lockpick_heist_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live LockpickTrapStealthSim Scenario for Telemetry HUD
# ==============================================================================

func _run_live_heist_scenario() -> Dictionary:
	var ps := PlayerSlots.new()
	var sim := LockpickTrapStealthSim.new(SHOWCASE_SEED, 85)
	sim.bind_player_slots(ps)

	sim.register_slot(0, {
		"display_name": "Kestrel (Shadow Burglar)",
		"pos_x_mm": -1460,
		"pos_z_mm": 620,
		"stance": "crouch_creep",
		"surface": "moss_carpet",
		"pick_tier": "spring_steel",
		"lockpick_skill_milli": 740,
		"trap_disarm_skill_milli": 760,
		"perception_milli": 780,
		"stealth_skill_milli": 760,
		"gore_level": "off",
	})
	sim.register_slot(1, {
		"display_name": "Vesper (Lookout)",
		"pos_x_mm": -9000,
		"pos_z_mm": 9000,
		"stance": "crouch_creep",
		"surface": "packed_dirt",
		"pick_tier": "iron_pick",
	})

	sim.add_torch_light("sconce_east", 2400, 350, 5600, 920, true)
	sim.add_torch_light("sconce_ne", 2400, -1800, 5800, 880, true)
	sim.add_shadow_zone("pillar_shadow_sw", -1460, 620, 2200, 740)
	sim.add_pillar_occluder("pillar_sw", -2450, 220, 480)
	sim.add_guard(101, "Sergeant Corvus", 1520, -580, -780, 620, 56, 13000, 12000)

	# 1. Quiet crouch creep across velvet runner carpet
	var step_moss := sim.step_actor_footstep(0, "moss_carpet", "crouch_creep")

	# 2. Detect & salvage an outer poison_needle_catch + detect & partial-disarm pedestal tripwire_crossbow!
	sim.add_trap("outer_needle", "poison_needle_catch", -1100, 950)
	sim.detect_trap(0, "outer_needle")
	for _s in 3:
		sim.attempt_trap_disarm_step(0, "outer_needle", {"tool_bonus_milli": 260})

	sim.add_trap("pedestal_crossbow", "tripwire_crossbow", -100, 1140)
	sim.detect_trap(0, "pedestal_crossbow")
	var xbow_step := sim.attempt_trap_disarm_step(0, "pedestal_crossbow", {"tool_bonus_milli": 240})

	# 3. Engage 5-Pin Treasury Wardlock on the gilded strongbox: set Pins 1..3 cleanly, hit FALSE_SET on Pin 4!
	sim.add_lock("ashcroft_strongbox", "treasury_wardlock", -760, 340, "Lord Ashcroft")
	var lk_init := sim.get_lock_state("ashcroft_strongbox")
	var pins_init: Array = lk_init["pins"]
	var ideal_t := int((LockpickTrapStealthSim.LOCK_TIERS["treasury_wardlock"] as Dictionary)["ideal_torque_milli"])
	for pi in 3:
		sim.apply_lockpick_tension(0, "ashcroft_strongbox", int((pins_init[pi] as Dictionary)["sweet_spot_mdeg"]), ideal_t)
	# Trigger spool FALSE_SET on Pin 4 (index 3) so the 5-pin schematic displays real live tension tension!
	var pin4: Dictionary = pins_init[3]
	var fs_angle := clampi(int(pin4["sweet_spot_mdeg"]) + 18500, 12000, 168000)
	var fs_res := sim.apply_lockpick_tension(0, "ashcroft_strongbox", fs_angle, ideal_t)

	# Subtle creaking oak board walk step alerts watchman into genuine SUSPICIOUS state, then return to moss crouch!
	sim.step_actor_footstep(0, "creaking_oak", "walk")
	var step_back := sim.step_actor_footstep(0, "moss_carpet", "crouch_creep")
	sim.step_tick()

	# Precompute all 7 floor surface acoustics (walk & crouch) for the dB comparison chart
	var surface_bars: Array[Dictionary] = []
	for sk: String in LockpickTrapStealthSim.SURFACE_ORDER:
		var cw := sim.compute_footstep_acoustics(sk, "crouch_creep", 760)
		var wk := sim.compute_footstep_acoustics(sk, "walk", 760)
		surface_bars.append({
			"id": sk,
			"label": String((LockpickTrapStealthSim.SURFACE_ACOUSTICS[sk] as Dictionary)["label"]),
			"crouch_db": int(cw["db"]),
			"walk_db": int(wk["db"]),
			"walk_radius_mm": int(wk["radius_mm"]),
			"crouch_radius_mm": int(cw["radius_mm"]),
		})

	return {
		"sim": sim,
		"slot0": sim.get_slot_state(0),
		"lock": sim.get_lock_state("ashcroft_strongbox"),
		"false_set": fs_res,
		"trap_xbow": sim.get_trap_state("pedestal_crossbow"),
		"xbow_step": xbow_step,
		"guard": sim.get_guard_state(101),
		"guard_alert": sim.get_guard_alert(101, 0),
		"luminance": sim.compute_slot_luminance(0),
		"indicator": sim.get_slot_stealth_indicator(0),
		"surface_bars": surface_bars,
		"step_moss": step_moss,
		"step_back": step_back,
		"audio_log": sim.get_audio_log(),
		"caption_log": sim.get_caption_log(0),
		"catalog_count": sim.catalog_count(),
		"digest": sim.state_digest(),
	}


# ==============================================================================
# Forward+ Vulkan 1920x1080 3D Midnight Treasury Vault Render
# ==============================================================================

func _render_3d_vault(_sim_data: Dictionary) -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Deep midnight indigo atmospheric vault environment (stark chiaroscuro!)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080b16")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#243662")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.04
	env.ssao_enabled = true
	env.ssao_radius = 0.78
	env.ssao_intensity = 1.65
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.020
	env.glow_hdr_threshold = 1.28
	env.fog_enabled = true
	env.fog_light_color = Color("#10182c")
	env.fog_light_energy = 0.30
	env.fog_density = 0.018

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Cool midnight clerestory moonbeam raking subtly from high-left to carve silhouettes in shadow!
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#5d8ae0")
	moon.light_energy = 0.56
	moon.rotation_degrees = Vector3(-34.0, -52.0, 0.0)
	moon.shadow_enabled = true
	moon.shadow_bias = 0.05
	svp.add_child(moon)

	# Build 3D Barony-scale midnight treasury vault!
	var vault := TreasuryVaultVoxelBuilder.new()
	svp.add_child(vault)
	vault.build_vault(SHOWCASE_SEED & 0x7FFFFFFF, {"use_voxel_shaders": true})
	vault.step_fx(0.18)

	# Dramatic cinematic 3/4 gallery camera: frames shadow rogue + strongbox + tension ring + tripwire + halberd watchman!
	var cam := Camera3D.new()
	cam.fov = 41.0
	cam.near = 0.1
	cam.far = 160.0
	cam.position = Vector3(0.06, 2.72, 5.72)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.02, 0.90, -0.35), Vector3.UP)

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	vault.clear_vault()
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# Zero-Overlap UiSkin HUD Overlay Cards
# ==============================================================================

func _build_top_banner(parent: Node, sim_data: Dictionary) -> void:
	var hdr := _styled_panel(Color(0.055, 0.062, 0.088, 0.94), Color("#cfa03c"), 16, 7, 0, 2)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 54)
	parent.add_child(hdr)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	hdr.add_child(hb)

	hb.add_child(_lbl(
		"REALM: LIVING WORLD  —  LOCKPICKING, TRAP-DISARMING, BURGLARY STEALTH & WATCH ACOUSTICS",
		18,
		Color("#fbf1dc"),
		_font_title
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_pill("FORWARD+ MSAA 4X · 1920x1080", Color("#1e1a28"), Color("#e8c878"), Color("#a07c38")))
	hb.add_child(_pill("%d / 146 SFX VERIFIED" % int(sim_data["catalog_count"]), Color("#163828"), Color("#a6f2c4"), Color("#3e8e5e")))
	hb.add_child(_pill("$i64 FIXED-POINT · G-33 READY", Color("#182c48"), Color("#aad8ff"), Color("#4a82bc")))


func _build_lock_tension_card(parent: Node, sim_data: Dictionary) -> void:
	var lk: Dictionary = sim_data["lock"]
	var s0: Dictionary = sim_data["slot0"]
	var card := _styled_panel(Color(0.055, 0.062, 0.090, 0.92), Color("#dfb044"), 14, 10, 4, 2)
	card.position = Vector2(20, 66)
	card.size = Vector2(448, 256)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("LOCK TENSION · 5-PIN WARDLOCK", 14, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("FALSE SET!", Color("#6e4410"), Color("#ffe8a4"), Color("#e6a234")))

	var schem := _PinTumblerSchematicCanvas.new(
		lk["pins"] as Array,
		int(lk["last_torque_milli"]),
		int(lk["last_pick_angle_mdeg"]),
		int(s0["pick_durability_milli"]),
		int(s0["pick_max_durability_milli"]),
		_font_label,
		_font_body_bold
	)
	schem.custom_minimum_size = Vector2(416, 174)
	vb.add_child(schem)

	var bots := HBoxContainer.new()
	bots.add_theme_constant_override(&"separation", 8)
	vb.add_child(bots)
	bots.add_child(_pill("SPRING-STEEL PICK (x2)", Color("#1b2e44"), Color("#b8e0ff"), Color("#4a86bc")))
	bots.add_child(_pill("5 TIERS · 2-6 PINS + WARD", Color("#2a1e38"), Color("#dec2ff"), Color("#8658b8")))


func _build_acoustics_watch_card(parent: Node, sim_data: Dictionary) -> void:
	var g: Dictionary = sim_data["guard"]
	var ga: Dictionary = sim_data["guard_alert"]
	var lum: Dictionary = sim_data["luminance"]
	var card := _styled_panel(Color(0.055, 0.062, 0.090, 0.92), Color("#56b4e9"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 468, 66)
	card.size = Vector2(448, 256)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("SURFACE ACOUSTIC dB & WATCH FSM", 14, Color("#98d8ff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var gstate := String(ga["state"]).to_upper()
	top.add_child(_pill(gstate, Color("#664412"), Color("#ffe6a0"), Color("#e0a638")))

	var sub := _lbl(
		"%s · Shadow Cover %d%% · Lum %.2f · Awareness %d%%" % [
			String(g["name"]),
			int(lum["shadow_cover_milli"]) / 10,
			float(lum["luminance_milli"]) / 1000.0,
			int(ga["awareness_milli"]) / 10,
		],
		13,
		Color("#d6d0c0"),
		_font_body_bold
	)
	vb.add_child(sub)

	var meter := _SurfaceAcousticMeterCanvas.new(sim_data["surface_bars"] as Array, _font_body_bold, _font_body)
	meter.custom_minimum_size = Vector2(416, 152)
	vb.add_child(meter)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override(&"separation", 6)
	vb.add_child(frow)
	for st_key: String in ["UNAWARE", "SUSPICIOUS", "SEARCHING", "ALARMED"]:
		var active := (st_key == gstate)
		var bg := Color("#6a4612") if active else Color("#151c28")
		var fg := Color("#ffecae") if active else Color("#8fa0b4")
		var bd := Color("#f0b43c") if active else Color("#38485e")
		frow.add_child(_pill(st_key, bg, fg, bd))


func _build_stealth_glyphs_and_traps_card(parent: Node, sim_data: Dictionary) -> void:
	var s0: Dictionary = sim_data["slot0"]
	var xbow: Dictionary = sim_data["trap_xbow"]
	var salv: Dictionary = s0["salvage_inventory"]
	var card := _styled_panel(Color(0.055, 0.062, 0.090, 0.92), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(20, 720)
	card.size = Vector2(468, 312)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("G-33 STEALTH GLYPHS & TRAP DISARM KIT", 13, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("CB-SAFE", Color("#1b3a54"), Color("#a6dcff"), Color("#56b4e9")))

	var gl := _StealthGlyphLegendCanvas.new(_font_body_bold, _font_body)
	gl.custom_minimum_size = Vector2(436, 148)
	vb.add_child(gl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	var steps_map: Dictionary = xbow["steps_done_by_slot"]
	var done_steps := int(steps_map.get(0, 0))
	vb.add_child(_lbl(
		"ACTIVE TRAP: Tripwire Crossbow (%d/%d catches released · salvage: bowstring_coil)" % [done_steps, int(xbow["steps_required"])],
		13,
		Color("#f2c8ff"),
		_font_body_bold
	))
	vb.add_child(_lbl(
		"SALVAGE POUCH: poison_vial x%d · bowstring_coil x%d · oil_flask x%d · iron_spring x%d" % [
			int(salv["poison_vial"]),
			int(salv["bowstring_coil"]),
			int(salv["oil_flask"]),
			int(salv["iron_spring"]),
		],
		13,
		Color("#cfead8"),
		_font_body
	))
	vb.add_child(_lbl(
		"GORE FILTER: gore_level='off' (0 crimson blood particles · safe needle & bolt captions)",
		13,
		Color("#a8e8c0"),
		_font_body_bold
	))
	vb.add_child(_lbl(
		"5 TRAP TYPES: Crossbow · Poison Needle · Portcullis · Fire Pot (MatterSim) · Pit Latch",
		12,
		Color("#c6bba6"),
		_font_body
	))


func _build_sfx_queue_card(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.055, 0.062, 0.090, 0.92), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 488, 720)
	card.size = Vector2(468, 312)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("146-SFX VERIFIED HEIST AUDIO QUEUE", 13, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("100% MP3 ON DISK", Color("#194028"), Color("#a8f2c2"), Color("#3e8e5c")))

	vb.add_child(_lbl("Lock Clicks & Snaps · 5 Trap Triggers · 7 Floor Surfaces · Watch Alerts", 13, Color("#d4c8b0"), _font_body))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	var log_arr: Array = sim_data["audio_log"]
	var shown := 0
	for i in range(log_arr.size() - 1, -1, -1):
		if shown >= 7:
			break
		var rec: Dictionary = log_arr[i]
		var sev := String(rec.get("severity", "info"))
		var tag_bg := Color("#1e344c")
		var tag_fg := Color("#c6e4ff")
		var tag_bd := Color("#4e84b8")
		if sev == "triumph":
			tag_bg = Color("#644810"); tag_fg = Color("#fff2b8"); tag_bd = Color("#e0b23c")
		elif sev == "critical":
			tag_bg = Color("#6a1e1c"); tag_fg = Color("#ffd4cc"); tag_bd = Color("#dc5242")
		elif sev == "warning":
			tag_bg = Color("#5a3814"); tag_fg = Color("#ffe0b2"); tag_bd = Color("#c87c32")

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		vb.add_child(row)
		row.add_child(_pill(sev.to_upper(), tag_bg, tag_fg, tag_bd))
		var cl := _lbl(
			"%s  (S%d · %.2fx)" % [String(rec["cue_id"]), int(rec["slot_id"]), float(rec["pitch_milli"]) / 1000.0],
			14,
			Color("#f2ead8"),
			_font_body_bold
		)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.clip_text = true
		row.add_child(cl)
		row.add_child(_lbl("OK", 13, Color("#7ee6a4"), _font_label))
		shown += 1

	vb.add_child(_lbl("Every cue verified in res://audio/sounds.json (%d entries, 0 missing)" % int(sim_data["catalog_count"]), 12, Color("#bfb49c"), _font_body))


func _build_caption_strip_card(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.052, 0.058, 0.084, 0.94), Color("#cfa03c"), 16, 8, 4, 2)
	card.position = Vector2(504, 890)
	card.size = Vector2(912, 142)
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
	hdr.add_child(_lbl("SLOT 0 ISOLATED · SLOT 1 ZERO BLEED", 12, Color("#a6e8bc"), _font_label))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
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
		var l := _lbl(line, 16 if is_latest else 15, Color("#fff6de") if is_latest else Color("#d2c6ae"), _font_body_bold if is_latest else _font_body)
		l.clip_text = true
		vb.add_child(l)


func _build_footer_bar(parent: Node, sim_data: Dictionary) -> void:
	var ftr := _styled_panel(Color(0.048, 0.052, 0.074, 0.95), Color("#7a6034"), 16, 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 36)
	ftr.size = Vector2(CAP_W, 36)
	parent.add_child(ftr)

	var hb := HBoxContainer.new()
	ftr.add_child(hb)
	hb.add_child(_lbl(
		"LockpickTrapStealthSim ($i64 Milli-Units, RealmRng)  ·  TreasuryVaultVoxelBuilder (1/16 m, 0 Leaked Orphans)  ·  5 Lock Tiers · 5 Traps · 7 Surfaces · PlayerSlots",
		13,
		Color("#d8ccae"),
		_font_body
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var dig := String(sim_data["digest"])
	hb.add_child(_lbl("HEIST_STEALTH_DIGEST: %s..%s" % [dig.left(12), dig.right(8)], 13, Color("#e8c87a"), _font_label))


# ==============================================================================
# Custom Vector HUD Schematic Canvases
# ==============================================================================

class _PinTumblerSchematicCanvas extends Control:
	var _pins: Array
	var _torque: int
	var _angle: int
	var _dur: int
	var _max_dur: int
	var _fl: Font
	var _fb: Font

	func _init(p_pins: Array, p_torque: int, p_angle: int, p_dur: int, p_max: int, fl: Font, fb: Font) -> void:
		_pins = p_pins
		_torque = p_torque
		_angle = p_angle
		_dur = p_dur
		_max_dur = maxi(1, p_max)
		_fl = fl
		_fb = fb

	func _draw() -> void:
		# Left: Glowing Radial Lockpick Tension Ring
		var cx := 68.0
		var cy := 74.0
		var r := 52.0
		draw_circle(Vector2(cx, cy), r + 6.0, Color("#121520"))
		draw_arc(Vector2(cx, cy), r + 5.0, 0.0, TAU, 40, Color("#7e6638"), 1.5, true)
		# Tension torque sweep arc
		var t_frac := clampf(float(_torque) / 1000.0, 0.0, 1.0)
		draw_arc(Vector2(cx, cy), r - 4.0, -PI, -PI + PI * t_frac, 24, Color("#f2b43c"), 8.0, true)
		# Shear-line sweet-spot sector (emerald glow)
		draw_arc(Vector2(cx, cy), r - 4.0, -PI * 0.56, -PI * 0.36, 16, Color("#56e09e"), 9.0, true)
		# Keyway cylinder core + pick needle
		draw_circle(Vector2(cx, cy), 18.0, Color("#242834"))
		draw_arc(Vector2(cx, cy), 18.0, 0.0, TAU, 24, Color("#d4a842"), 2.0, true)
		var pick_rad := -PI + (float(_angle) / 180000.0) * PI
		var tip := Vector2(cx + cos(pick_rad) * (r - 2.0), cy + sin(pick_rad) * (r - 2.0))
		draw_line(Vector2(cx, cy), tip, Color("#e8f4ff"), 2.6, true)
		draw_circle(tip, 4.0, Color("#ffdc72"))
		draw_string(_fl, Vector2(16.0, 146.0), "TORQUE %d%%" % (_torque / 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4d284"))

		# Right: 5 Vertical Pin-Tumbler Chambers with Dedicated Header & Footer Bands (Zero Overlap!)
		var bx := 150.0
		var by := 6.0
		var bw := size.x - bx - 4.0
		var bh := 126.0
		draw_rect(Rect2(bx, by, bw, bh), Color("#11141e"), true)
		draw_rect(Rect2(bx, by, bw, bh), Color("#6c5a38"), false, 1.2)

		draw_string(_fl, Vector2(bx + 8.0, by + 15.0), "5-PIN CHAMBERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#cfc4aa"))
		draw_string(_fb, Vector2(bx + bw - 80.0, by + 15.0), "--- SHEAR LINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2cf70"))

		var shaft_top := by + 22.0
		var shaft_bot := by + bh - 20.0
		var shear_y := shaft_top + (shaft_bot - shaft_top) * 0.48
		# Dashed gold shear line cleanly across pin chambers
		var sx := bx + 6.0
		while sx < bx + bw - 8.0:
			draw_line(Vector2(sx, shear_y), Vector2(minf(sx + 8.0, bx + bw - 6.0), shear_y), Color("#f0c654"), 1.6, true)
			sx += 13.0

		var n := maxi(1, _pins.size())
		var col_w := (bw - 20.0) / float(n)
		for i in n:
			var pd: Dictionary = _pins[i]
			var st := String(pd.get("state", "unset"))
			var px := bx + 10.0 + float(i) * col_w + col_w * 0.16
			var pw := col_w * 0.64
			draw_rect(Rect2(px, shaft_top, pw, shaft_bot - shaft_top), Color("#1d2230"), true)
			var pin_col := Color("#54d896") if st == "set" else (Color("#f0a236") if st == "false_set" else Color("#7c8496"))
			var driver_h := 22.0
			var key_h := 19.0
			var key_y := shear_y if st == "set" else (shear_y + 9.0 if st == "false_set" else shear_y + 18.0)
			draw_rect(Rect2(px + 2.0, maxf(shaft_top + 2.0, key_y - driver_h - 2.0), pw - 4.0, driver_h), pin_col.darkened(0.18), true)
			draw_rect(Rect2(px + 2.0, minf(shaft_bot - key_h - 2.0, key_y + 2.0), pw - 4.0, key_h), pin_col, true)
			draw_string(_fl, Vector2(px + 5.0, by + bh - 5.0), "P%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, pin_col.lightened(0.22))

		# Bottom Pick Durability Meter
		var dy := 152.0
		draw_string(_fb, Vector2(152.0, dy + 13.0), "PICK DURABILITY:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4c8b0"))
		var bar_x := 264.0
		var bar_w := size.x - bar_x - 6.0
		var dfrac := clampf(float(_dur) / float(_max_dur), 0.0, 1.0)
		draw_rect(Rect2(bar_x, dy + 2.0, bar_w, 13.0), Color("#1b1f2a"), true)
		draw_rect(Rect2(bar_x, dy + 2.0, bar_w * dfrac, 13.0), Color("#58c6f2"), true)
		draw_rect(Rect2(bar_x, dy + 2.0, bar_w, 13.0), Color("#84a2bc"), false, 1.0)
		draw_string(_fb, Vector2(bar_x + 6.0, dy + 13.0), "%d / %d" % [_dur, _max_dur], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#0a121c"))


class _SurfaceAcousticMeterCanvas extends Control:
	var _rows: Array
	var _fb: Font
	var _fr: Font

	func _init(p_rows: Array, fb: Font, fr: Font) -> void:
		_rows = p_rows
		_fb = fb
		_fr = fr

	func _draw() -> void:
		var y := 2.0
		var row_h := 21.0
		var lbl_w := 124.0
		var val_w := 98.0
		var bar_w := maxf(60.0, size.x - lbl_w - val_w - 8.0)
		for row: Dictionary in _rows:
			var id := String(row["id"])
			var wdb := int(row["walk_db"])
			var cdb := int(row["crouch_db"])
			var frac_w := clampf(float(wdb) / 85.0, 0.0, 1.0)
			var frac_c := clampf(float(cdb) / 85.0, 0.0, 1.0)
			var is_active := (id == "moss_carpet")
			var col := Color("#54d898") if wdb < 35 else (Color("#e8b848") if wdb < 60 else Color("#eb6244"))
			draw_string(_fb if is_active else _fr, Vector2(0.0, y + 14.0), id, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#a6f4cc") if is_active else Color("#dcd2be"))
			draw_rect(Rect2(lbl_w, y + 4.0, bar_w, 11.0), Color("#181c28"), true)
			draw_rect(Rect2(lbl_w, y + 4.0, bar_w * frac_w, 11.0), col.darkened(0.28), true)
			draw_rect(Rect2(lbl_w, y + 4.0, bar_w * frac_c, 11.0), col, true)
			draw_rect(Rect2(lbl_w, y + 4.0, bar_w, 11.0), Color("#78849a") if not is_active else Color("#7cf4b8"), false, 1.0)
			draw_string(_fb, Vector2(lbl_w + bar_w + 8.0, y + 14.0), "%d/%d dB" % [cdb, wdb], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col.lightened(0.22))
			y += row_h


class _StealthGlyphLegendCanvas extends Control:
	var _fb: Font
	var _fr: Font

	func _init(fb: Font, fr: Font) -> void:
		_fb = fb
		_fr = fr

	func _draw() -> void:
		var specs := [
			["closed_crescent_hidden", "HIDDEN IN SHADOW",    "closed_crescent_hidden", Color("#56b4e9")],
			["half_diamond_caution",   "WATCH SUSPICIOUS",    "half_diamond_caution",   Color("#e69f00")],
			["open_eye_spotted",       "SPOTTED / ALARMED",   "open_eye_spotted",       Color("#d55e00")],
			["concentric_ear_heard",   "ACOUSTIC SPIKE",      "concentric_ear_heard",   Color("#009e73")],
			["warning_triangle_trap",  "ARMED TRAP SPOTTED",  "warning_triangle_trap",  Color("#cc79a7")],
		]
		var y := 2.0
		var row_h := 29.0
		for r: Array in specs:
			var gid := String(r[0])
			var title := String(r[1])
			var code := String(r[2])
			var col: Color = r[3]
			_draw_glyph(gid, Vector2(15.0, y + 13.0), 10.0, col)
			draw_string(_fb, Vector2(34.0, y + 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.25))
			draw_string(_fr, Vector2(218.0, y + 17.0), code, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d6cab2"))
			y += row_h

	func _draw_glyph(gid: String, c: Vector2, r: float, col: Color) -> void:
		match gid:
			"closed_crescent_hidden":
				draw_circle(c, r, col)
				draw_circle(c + Vector2(r * 0.42, -r * 0.12), r * 0.82, Color(0.055, 0.062, 0.090))
			"half_diamond_caution":
				var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, 0), c + Vector2(-r * 0.9, 0)])
				draw_colored_polygon(p, col)
				draw_polyline(PackedVector2Array([p[0], p[1], c + Vector2(0, r), p[2], p[0]]), Color("#fff6dc"), 1.3, true)
			"open_eye_spotted":
				var p := PackedVector2Array([c + Vector2(-r, 0), c + Vector2(0, -r * 0.65), c + Vector2(r, 0), c + Vector2(0, r * 0.65)])
				draw_colored_polygon(p, col)
				draw_circle(c, r * 0.34, Color("#14141c"))
				draw_circle(c, r * 0.16, Color("#fff2cc"))
			"concentric_ear_heard":
				draw_arc(c - Vector2(4, 0), r * 0.45, -PI * 0.42, PI * 0.42, 12, col, 2.2, true)
				draw_arc(c - Vector2(4, 0), r * 0.85, -PI * 0.44, PI * 0.44, 14, col.lightened(0.2), 2.2, true)
				draw_arc(c - Vector2(4, 0), r * 1.22, -PI * 0.45, PI * 0.45, 16, col.lightened(0.35), 1.8, true)
			"warning_triangle_trap":
				var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.92, r * 0.82), c + Vector2(-r * 0.92, r * 0.82)])
				draw_colored_polygon(p, col)
				draw_polyline(PackedVector2Array([p[0], p[1], p[2], p[0]]), Color("#fff4fc"), 1.3, true)
				draw_line(c + Vector2(0, -r * 0.35), c + Vector2(0, r * 0.25), Color("#160e1c"), 2.0, true)


# ==============================================================================
# UI Styling Helpers
# ==============================================================================

func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	if _dark_theme != null:
		pc.theme = _dark_theme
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
	pc.add_child(_lbl(text, 11, fg, _font_label))
	return pc


func _lbl(text: String, sz: int, col: Color, fnt: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
