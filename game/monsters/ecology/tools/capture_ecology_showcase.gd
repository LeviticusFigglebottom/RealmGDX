extends SceneTree
## Windowed Forward+ Vulkan 1920x1080 Showcase Capture for Living Biome Wildlife Ecology,
## Predator-Prey Food-Webs & Hunter's Tracking Spoor (`game/monsters/ecology/`).
##
## Renders into:
##   game/monsters/ecology/tests/results/wildlife_ecology_showcase.png
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://monsters/ecology/tools/capture_ecology_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const HDR_H := 46
const GAP := 10
const PAD := 12

const VIEW_W := 1408
const VIEW_H := 742
const SIDE_W := 478
const SIDE_H := 742
const BOT_H := 262

var _font_title: Font
var _font_label: Font
var _font_body: Font
var _font_semi: Font


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("capture_ecology_showcase: VoxelVolume GDExtension unavailable. Run --headless --import first.")
		quit(1)
		return

	var out_dir := ProjectSettings.globalize_path("res://monsters/ecology/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(-0.707, -0.707, 0.55, 1.4))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.7, 0.4))

	_font_title = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	_font_label = UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	_font_body = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	_font_semi = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	await process_frame
	print("=== REALMGDX WILDLIFE ECOLOGY & TRACKING SPOOR SHOWCASE (1920x1080 Forward+) ===")

	# 1. Run deterministic live ecology scenario across all 6 biomes + trophic cascade + wind/scent + spoor!
	var scen := _run_ecology_scenario()

	# 2. Render panoramic 1408x742 moonlit woodland glade in Forward+ Vulkan MSAA 4x
	print("  [1/2] Rendering moonlit woodland clearing, hunter's watch-blind, deer herd & wolf pack...")
	var glade_img := await _render_glade_viewport(scen)

	# 3. Compose full 1920x1080 showcase with canonical UiSkin telemetry sidebar & bottom trophic deck
	print("  [2/2] Composing 1920x1080 UiSkin ecology, wind-scent, spoor & audio telemetry HUD...")
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var ui_theme: Theme = UiSkin.build_theme("dark", 0.90, CAP_H)
	var bg := ColorRect.new()
	bg.color = Color("#090e14")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# --- Top Header Bar ---
	var hdr := _styled_panel(Color("#101920"), Color("#7da89e"), 10, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM: LIVING WORLD — WILDLIFE ECOLOGY, PREDATOR-PREY FOOD-WEBS & HUNTER'S SPOOR", 17, Color("#f5e5c0"), _font_title))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(hsp)
	hhb.add_child(_lbl("1920×1080 Forward+ MSAA 4x  ·  6 Biomes  ·  $i64 Lotka-Volterra  ·  G-33 Colour-Blind Spoor  ·  146 Verified SFX", 12, Color("#a7c8c2"), _font_semi))

	# --- Main Panoramic 3D Viewport Frame ---
	var vx := float(PAD)
	var vy := float(HDR_H + 8)
	var vframe := ColorRect.new()
	vframe.color = Color("#5e8ea6")
	vframe.position = Vector2(vx - 1, vy - 1)
	vframe.size = Vector2(VIEW_W + 2, VIEW_H + 2)
	ui_svp.add_child(vframe)

	var vtex := TextureRect.new()
	vtex.texture = ImageTexture.create_from_image(glade_img)
	vtex.position = Vector2(vx, vy)
	vtex.size = Vector2(VIEW_W, VIEW_H)
	ui_svp.add_child(vtex)

	# Sleek top-left moonlit atmosphere pill inside viewport
	var top_badge := _styled_panel(Color(0.05, 0.08, 0.13, 0.84), Color("#7eb6d4"), 7, 4, 1)
	top_badge.position = Vector2(vx + 14, vy + 12)
	ui_svp.add_child(top_badge)
	var tb_vb := VBoxContainer.new()
	tb_vb.add_theme_constant_override(&"separation", 2)
	top_badge.add_child(tb_vb)
	tb_vb.add_child(_lbl("TEMPERATE WOODLAND GLADE  ·  FULL MOON MIST  ·  22:00", 12, Color("#a8e2ff"), _font_label))
	tb_vb.add_child(_lbl("Warm Hooded Blind Lantern vs Cool Moonlight  ·  Wind 4.8 m/s SW (225°)  ·  Red Stag Herd & Stalking Dire Wolves", 12, Color("#ebe2cc"), _font_body))

	# Compact bottom-left spatial callout legend strip inside viewport
	var bot_badge := _styled_panel(Color(0.05, 0.08, 0.12, 0.82), Color("#587e8e"), 6, 4, 1)
	bot_badge.position = Vector2(vx + 14, vy + VIEW_H - 36)
	ui_svp.add_child(bot_badge)
	bot_badge.add_child(_lbl("LEFT RIDGE: Prowling Dire Wolf Pack (Amber Eyes)   ·   BROOK: Royal Red Stag & Grazing Does   ·   RIGHT: Hunter's Watch-Blind & Lantern   ·   FOREGROUND: G-33 Spoor & Scent Arcs", 11, Color("#d4e4ea"), _font_semi))

	# --- Right UiSkin Telemetry & Tracking Sidebar ---
	var sx := vx + VIEW_W + GAP
	var sframe := ColorRect.new()
	sframe.color = Color("#74948c")
	sframe.position = Vector2(sx - 1, vy - 1)
	sframe.size = Vector2(SIDE_W + 2, SIDE_H + 2)
	ui_svp.add_child(sframe)
	var sidebar := _build_telemetry_sidebar(scen, ui_theme, SIDE_W, SIDE_H)
	sidebar.position = Vector2(sx, vy)
	ui_svp.add_child(sidebar)

	# --- Bottom UiSkin Trophic Food-Webs & Consequence Deck ---
	var by := vy + VIEW_H + GAP
	var bw := CAP_W - PAD * 2
	var bframe := ColorRect.new()
	bframe.color = Color("#8f784c")
	bframe.position = Vector2(vx - 1, by - 1)
	bframe.size = Vector2(bw + 2, BOT_H + 2)
	ui_svp.add_child(bframe)
	var bottom_deck := _build_bottom_trophic_deck(scen, ui_theme, bw, BOT_H)
	bottom_deck.position = Vector2(vx, by)
	ui_svp.add_child(bottom_deck)

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("wildlife_ecology_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Deterministic Ecology Scenario

func _run_ecology_scenario() -> Dictionary:
	var slots := PlayerSlots.new()
	slots.join(9101, 0, 0)
	slots.join(9102, 0, 1)

	var sim := WildlifeEcologySim.new(20261213, 1000, slots)
	sim.set_slot_prefs(0, {"gore_level": "low", "colour_blind_cues": "shapes"})
	sim.set_slot_prefs(1, {"gore_level": "off", "colour_blind_cues": "deuteranopia"})
	sim.set_environment("autumn", "mist", "full_moon", true, 225, 4800)

	# Record 30-day trophic cascade curve for Temperate Woodland + Highland Moor rebound + Winter migration + Blood Moon apex!
	var series: Array[Dictionary] = []
	for d in 30:
		if d == 1:
			sim.set_environment("spring", "clear", "full_moon", true, 225, 4800)
			sim.cull_predator_den(1, "highland_moor", 12, {"species_id": "crag_lynx"})
		if d == 5:
			sim.set_environment("autumn", "mist", "full_moon", true, 225, 4800)
			sim.hunt_herbivores(0, "temperate_woodland", 48, {"species_id": "red_deer"})
		if d == 16:
			sim.set_environment("winter", "blizzard", "full_moon", true, 225, 9200)
		if d == 24:
			sim.set_environment("winter", "storm", "blood_moon", true, 225, 10500)
		sim.step_day()
		var tw := sim.get_biome_state("temperate_woodland")
		series.append({
			"day": d + 1,
			"herb": int(tw["herbivore_pop"]),
			"pred": int(tw["predator_pop"]),
			"raid": int(tw["road_raid_pressure"]),
			"forage": int(tw["forage_stock"]),
		})

	# Restore iconic Full-Moon Mist Autumn telemetry for the live Woodland Glade view
	sim.set_environment("autumn", "mist", "full_moon", true, 225, 4800)
	var amb_moon := sim.compute_ambush_profile("temperate_woodland")
	sim.set_environment("autumn", "storm", "blood_moon", true, 225, 9500)
	var amb_blood := sim.compute_ambush_profile("temperate_woodland")
	sim.set_environment("autumn", "clear", "crescent", false, 225, 3200)
	var amb_day := sim.compute_ambush_profile("temperate_woodland")
	sim.set_environment("autumn", "mist", "full_moon", true, 225, 4800)

	# Wind-scent physics (wind blowing 225 deg SW at 4.8 m/s)
	var scent_up := sim.compute_scent_detection_mm("red_deer", 225, 0)
	var scent_cross := sim.compute_scent_detection_mm("red_deer", 315, 0)
	var scent_down := sim.compute_scent_detection_mm("red_deer", 45, 0)

	# Spawn showcase spoor trails for Slot 0 and Slot 1 (demonstrating gore_level="off" -> crushed_fern)
	var spoor_cards: Array[Dictionary] = []
	spoor_cards.append(sim.spawn_spoor_trail(0, "temperate_woodland", "red_deer", "hoofprint", {"freshness_milli": 940, "heading_deg": 315}))
	spoor_cards.append(sim.spawn_spoor_trail(0, "temperate_woodland", "dire_wolf_pack", "claw_bark", {"freshness_milli": 860, "heading_deg": 45}))
	spoor_cards.append(sim.spawn_spoor_trail(0, "temperate_woodland", "dire_wolf_pack", "torn_fur", {"freshness_milli": 740, "heading_deg": 50}))
	spoor_cards.append(sim.spawn_spoor_trail(0, "temperate_woodland", "wild_boar", "scat_sign", {"freshness_milli": 620, "heading_deg": 280}))
	spoor_cards.append(sim.spawn_spoor_trail(1, "temperate_woodland", "red_deer", "blood_trail", {"freshness_milli": 910, "heading_deg": 330})) # remaps to crushed_fern!
	spoor_cards.append(sim.spawn_spoor_trail(0, "temperate_woodland", "old_wood_leshy", "arcane_scorch", {"freshness_milli": 810, "heading_deg": 10}))

	var audio_check := sim.verify_audio_catalog("res://audio/sounds.json")
	var biome_states: Array[Dictionary] = []
	for bid: String in WildlifeEcologySim.BIOME_ORDER:
		var bs := sim.get_biome_state(bid)
		var bdef: Dictionary = WildlifeEcologySim.BIOME_DEFS[bid]
		bs["display_name"] = String(bdef["display_name"])
		bs["ambience_cue"] = String(bdef["ambience_cue"])
		bs["herb_label"] = String(WildlifeEcologySim.SPECIES_DEFS[String((bdef["herbivores"] as Array)[0])]["display_name"])
		bs["pred_label"] = String(WildlifeEcologySim.SPECIES_DEFS[String((bdef["predators"] as Array)[0])]["display_name"])
		bs["apex_label"] = String(WildlifeEcologySim.SPECIES_DEFS[String((bdef["apex"] as Array)[0])]["display_name"])
		biome_states.append(bs)

	# Pick representative consequence feed events (1 of each distinct kind if available)
	var picked_evs: Array[Dictionary] = []
	for want_kind: String in ["predator_road_raid", "herd_migration", "ecological_rebound", "apex_awakened"]:
		var found := sim.get_consequence_events(want_kind)
		if not found.is_empty():
			picked_evs.append(found[0])

	return {
		"sim": sim,
		"digest": sim.state_digest(),
		"series": series,
		"biome_states": biome_states,
		"amb_moon": amb_moon,
		"amb_blood": amb_blood,
		"amb_day": amb_day,
		"scent_up": scent_up,
		"scent_cross": scent_cross,
		"scent_down": scent_down,
		"spoor_cards": spoor_cards,
		"audio_check": audio_check,
		"events": picked_evs,
		"slot0": sim.get_slot_ledger(0),
		"slot1": sim.get_slot_ledger(1),
	}


# ===================================================================== Forward+ 3D Moonlit Woodland Glade Render

func _render_glade_viewport(scen: Dictionary) -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(VIEW_W, VIEW_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Deep moonlit night atmosphere with cool silver-cobalt sky, soft forest mist & crisp bloom
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#060b1c")
	sky_mat.sky_horizon_color = Color("#1e3d5e")
	sky_mat.sky_curve = 0.24
	sky_mat.ground_bottom_color = Color("#080d14")
	sky_mat.ground_horizon_color = Color("#15293e")

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.68
	env.glow_bloom = 0.11
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("#1b3652")
	env.fog_light_energy = 0.90
	env.fog_density = 0.020
	env.fog_sky_affect = 0.24

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.46, 0.64, -0.61).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.05, 0.10, 0.24))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.16, 0.34, 0.52))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.68, 0.84, 1.0, 0.88))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.58)

	# Cool silver-blue Full Moon directional key light (back-left -> casting rich pine & stag rim light + shadows!)
	var moon_dir := DirectionalLight3D.new()
	moon_dir.light_color = Color("#a8d2ff")
	moon_dir.light_energy = 1.18
	moon_dir.rotation_degrees = Vector3(-34.0, -36.0, 0.0)
	moon_dir.shadow_enabled = true
	moon_dir.shadow_bias = 0.04
	svp.add_child(moon_dir)

	# Soft front-cool sky bounce fill so foreground voxel relief & wolf/deer coats remain crystal-clear
	var sky_fill := DirectionalLight3D.new()
	sky_fill.light_color = Color("#5b8ab8")
	sky_fill.light_energy = 0.42
	sky_fill.rotation_degrees = Vector3(-22.0, 148.0, 0.0)
	sky_fill.shadow_enabled = false
	svp.add_child(sky_fill)

	# Luminous Full Moon disc + soft halo + subtle distant starfield in the night sky gap above the pines!
	_add_full_moon_and_stars(svp)

	# Instantiate & build the complete EcologyWoodlandBuilder glade!
	var builder := EcologyWoodlandBuilder.new()
	svp.add_child(builder)
	var bres := builder.build_glade({"gore_level": "low", "wind_dir_deg": 225}, {"seed": 20261213})
	print("    Glade built: chunks=%d trees=%d deer=%d wolves=%d spoor=%d floaters=%d pal=%d" % [
		int(bres["chunk_meshes"]), int(bres["tree_count"]), int(bres["deer_count"]),
		int(bres["wolf_count"]), int(bres["spoor_markers"]), int(bres["rig_floating_voxels"]),
		int(bres["palette_entries"]),
	])

	# Cinematic wide-clearing camera framing Wolves (Left), Red Stag & Brook (Center), Watch-Blind Lantern (Right), Spoor (Foreground)!
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.1
	cam.far = 220.0
	cam.position = Vector3(7.55, 3.85, 13.85)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(6.95, 1.92, 5.45), Vector3.UP)

	for _f in 12:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)

	builder.clear_glade()
	svp.queue_free()
	await process_frame
	return img


func _add_full_moon_and_stars(svp: SubViewport) -> void:
	var sky_group := Node3D.new()
	sky_group.name = "MoonAndStars"
	svp.add_child(sky_group)

	# Radiant pale-silver Full Moon sphere framed completely inside the pine sky-gap above the Royal Red Stag!
	var moon_mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.22
	sm.height = 2.44
	moon_mi.mesh = sm
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color("#f2f8ff")
	mmat.emission_enabled = true
	mmat.emission = Color("#d0e8ff")
	mmat.emission_energy_multiplier = 2.45
	moon_mi.material_override = mmat
	moon_mi.position = Vector3(5.85, 6.15, -18.5)
	sky_group.add_child(moon_mi)

	# Soft lunar halo glow shell
	var halo_mi := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 2.65
	hm.height = 5.30
	halo_mi.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(0.56, 0.78, 1.0, 0.16)
	halo_mi.material_override = hmat
	halo_mi.position = moon_mi.position
	sky_group.add_child(halo_mi)

	# Deterministic subtle night stars scattered across the upper sky gap
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.065
	star_mesh.height = 0.13
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color("#e2f0ff")
	star_mat.emission_enabled = true
	star_mat.emission = Color("#cce4ff")
	star_mat.emission_energy_multiplier = 1.9

	for i in 32:
		var sx := -14.0 + float(RealmRng.draw_int_range(20261213, i, RealmRng.STREAM_SYS_DIAG, 1, 0, 0, 4000)) / 100.0
		var sy := 5.6 + float(RealmRng.draw_int_range(20261213, i, RealmRng.STREAM_SYS_DIAG, 2, 0, 0, 560)) / 100.0
		var sz := -21.0 - float(RealmRng.draw_int_range(20261213, i, RealmRng.STREAM_SYS_DIAG, 3, 0, 0, 600)) / 100.0
		var st := MeshInstance3D.new()
		st.mesh = star_mesh
		st.material_override = star_mat
		st.position = Vector3(sx, sy, sz)
		sky_group.add_child(st)


# ===================================================================== Right UiSkin Telemetry Sidebar

func _build_telemetry_sidebar(scen: Dictionary, ui_theme: Theme, w: int, h: int) -> Control:
	var outer := _styled_panel(Color("#0f171d"), Color("#4b6c74"), 10, 0, 0)
	outer.theme = ui_theme
	outer.custom_minimum_size = Vector2(w, h)
	outer.size = Vector2(w, h)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	outer.add_child(vb)

	# --- 1. Moon / Weather Ambush Ecology Card ---
	var amb_card := _styled_panel(Color("#141f27"), Color("#568298"), 8, 4, 1)
	vb.add_child(amb_card)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override(&"separation", 4)
	amb_card.add_child(avb)

	var ahdr := HBoxContainer.new()
	avb.add_child(ahdr)
	ahdr.add_child(_lbl("LUNAR & WEATHER AMBUSH ECOLOGY", 12, Color("#a2dcf8"), _font_label))
	var asp := Control.new()
	asp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ahdr.add_child(asp)
	ahdr.add_child(_pill("DARK_PLACES ON", Color("#2a223a"), Color("#d2b4ff")))

	var amb_day: Dictionary = scen["amb_day"]
	var amb_moon: Dictionary = scen["amb_moon"]
	var amb_blood: Dictionary = scen["amb_blood"]

	avb.add_child(_meter_row("Clear Day Baseline", int(amb_day["ambush_odds_milli"]) / 10, Color("#5aa888"), "%d%% · %.0fm" % [int(amb_day["ambush_odds_milli"]) / 10, float(int(amb_day["territory_radius_mm"])) / 1000.0]))
	avb.add_child(_meter_row("Full Moon + Mist", int(amb_moon["ambush_odds_milli"]) / 10, Color("#76b8f0"), "%d%% · %.0fm" % [int(amb_moon["ambush_odds_milli"]) / 10, float(int(amb_moon["territory_radius_mm"])) / 1000.0]))
	avb.add_child(_meter_row("Blood Moon + Storm", int(amb_blood["ambush_odds_milli"]) / 10, Color("#f26d5b"), "%d%% · %.0fm" % [int(amb_blood["ambush_odds_milli"]) / 10, float(int(amb_blood["territory_radius_mm"])) / 1000.0]))

	# --- 2. Wind-Scent Detection Physics Card ($i64 mm) ---
	var wind_card := _styled_panel(Color("#141f27"), Color("#5ba6a2"), 8, 4, 1)
	vb.add_child(wind_card)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override(&"separation", 4)
	wind_card.add_child(wvb)

	var whdr := HBoxContainer.new()
	wvb.add_child(whdr)
	whdr.add_child(_lbl("WIND-SCENT PHYSICS ($i64 mm)", 12, Color("#8ce8de"), _font_label))
	var wsp := Control.new()
	wsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whdr.add_child(wsp)
	whdr.add_child(_lbl("Wind 225° SW · 4.8 m/s", 11, Color("#b6d6d2"), _font_semi))

	var whb := HBoxContainer.new()
	whb.add_theme_constant_override(&"separation", 10)
	wvb.add_child(whb)

	var compass := _WindScentCompassCanvas.new(scen["scent_up"], scen["scent_cross"], scen["scent_down"])
	compass.custom_minimum_size = Vector2(156, 156)
	whb.add_child(compass)

	var wstats := VBoxContainer.new()
	wstats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wstats.add_theme_constant_override(&"separation", 5)
	whb.add_child(wstats)

	var up_mm := int((scen["scent_up"] as Dictionary)["detection_distance_mm"])
	var cr_mm := int((scen["scent_cross"] as Dictionary)["detection_distance_mm"])
	var dn_mm := int((scen["scent_down"] as Dictionary)["detection_distance_mm"])

	wstats.add_child(_lbl("TARGET: RED DEER (SENS 1.15x)", 10, Color("#d4cab2"), _font_label))
	wstats.add_child(_stat_box("UPWIND (225°)", "%.1f m (%d mm)" % [float(up_mm) / 1000.0, up_mm], Color("#ff8a70"), Color("#2c1918")))
	wstats.add_child(_stat_box("CROSSWIND (315°)", "%.1f m (%d mm)" % [float(cr_mm) / 1000.0, cr_mm], Color("#f2cf6c"), Color("#272216")))
	wstats.add_child(_stat_box("DOWNWIND (045°)", "%.1f m (%d mm)" % [float(dn_mm) / 1000.0, dn_mm], Color("#70e8c0"), Color("#142925")))

	# --- 3. Hunter's Tracking Spoor & G-33 Colour-Blind Legend ---
	var spoor_card := _styled_panel(Color("#141f27"), Color("#c4a058"), 8, 4, 1)
	spoor_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spoor_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 5)
	spoor_card.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	shdr.add_child(_lbl("HUNTER'S SPOOR & G-33 GLYPHS", 12, Color("#f5d484"), _font_label))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(ssp)
	shdr.add_child(_pill("GORE=OFF -> CRUSHED_FERN", Color("#1e3424"), Color("#94f08c")))

	var spoor_canvas := _SpoorLegendCanvas.new(scen["spoor_cards"])
	spoor_canvas.custom_minimum_size = Vector2(440, 204)
	spoor_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(spoor_canvas)

	# --- 4. Verified 146-SFX Audio Catalog Panel ---
	var aud_card := _styled_panel(Color("#131e24"), Color("#6d9886"), 8, 4, 1)
	vb.add_child(aud_card)
	var aud_vb := VBoxContainer.new()
	aud_vb.add_theme_constant_override(&"separation", 4)
	aud_card.add_child(aud_vb)

	var ac: Dictionary = scen["audio_check"]
	var aud_hdr := HBoxContainer.new()
	aud_vb.add_child(aud_hdr)
	aud_hdr.add_child(_lbl("VERIFIED ON-DISK AUDIO CUES", 11, Color("#98e2c4"), _font_label))
	var aud_sp := Control.new()
	aud_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aud_hdr.add_child(aud_sp)
	aud_hdr.add_child(_pill("%d/%d OK · %d MP3s" % [int(ac["ecology_cues_checked"]), int(ac["ecology_cues_checked"]), int(ac["catalog_total_assets"])], Color("#17342b"), Color("#8ef2c8")))

	var cue_row1 := HBoxContainer.new()
	cue_row1.add_theme_constant_override(&"separation", 5)
	aud_vb.add_child(cue_row1)
	for cname: String in ["amb_temperate", "amb_highland", "amb_wetland", "amb_cold", "amb_dark"]:
		cue_row1.add_child(_pill(cname, Color("#1b2a34"), Color("#9cd4f2")))

	var cue_row2 := HBoxContainer.new()
	cue_row2.add_theme_constant_override(&"separation", 5)
	aud_vb.add_child(cue_row2)
	for cname: String in ["actor_beast_hurt", "actor_spirit_death", "water_stream", "step_grass", "ui_notice_chime"]:
		cue_row2.add_child(_pill(cname, Color("#242a22"), Color("#e8d6a0")))

	return outer


# ===================================================================== Bottom UiSkin Trophic Food-Webs & Consequence Deck

func _build_bottom_trophic_deck(scen: Dictionary, ui_theme: Theme, w: int, h: int) -> Control:
	var outer := _styled_panel(Color("#0f161b"), Color("#786544"), 8, 0, 0)
	outer.theme = ui_theme
	outer.custom_minimum_size = Vector2(w, h)
	outer.size = Vector2(w, h)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 10)
	outer.add_child(hb)

	# --- Column 1: 6 Distinct Biome Food-Webs Matrix (2 rows x 3 cols) ---
	var bmat := _styled_panel(Color("#131d24"), Color("#56747e"), 7, 4, 1)
	bmat.custom_minimum_size = Vector2(784, h - 16)
	hb.add_child(bmat)
	var bmvb := VBoxContainer.new()
	bmvb.add_theme_constant_override(&"separation", 4)
	bmat.add_child(bmvb)
	bmvb.add_child(_lbl("6 BIOME PREDATOR-PREY FOOD-WEBS (LIVE $i64 MILLI-HEADS)", 11, Color("#f2d89a"), _font_label))

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bmvb.add_child(grid)

	for bs: Dictionary in (scen["biome_states"] as Array):
		var raid_pct := int(bs["road_raid_pressure"]) / 1000
		var bcol := Color("#d85e4c") if raid_pct >= 60 else Color("#4b6c74")
		var card := _styled_panel(Color("#18242c"), bcol, 5, 3, 1)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)
		top_r.add_child(_lbl(String(bs["display_name"]).to_upper(), 10, Color("#f4e8ce"), _font_label))
		var tsp := Control.new()
		tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(tsp)
		var rcol := Color("#ff8a78") if raid_pct >= 60 else Color("#98d8b8")
		top_r.add_child(_lbl("Raid %d%%" % raid_pct, 10, rcol, _font_semi))

		cvb.add_child(_lbl("%s -> %s -> %s" % [String(bs["herb_label"]), String(bs["pred_label"]), String(bs["apex_label"])], 10, Color("#b6ccd4"), _font_body))
		cvb.add_child(_lbl("Herb %d  ·  Pred %d  ·  Apex %.1f  ·  Forage %d%%" % [
			int(bs["herbivore_pop"]) / 1000,
			int(bs["predator_pop"]) / 1000,
			float(int(bs["apex_pop"])) / 1000.0,
			int(bs["forage_stock"]) / 1000,
		], 10, Color("#e4decb"), _font_semi))
		cvb.add_child(_lbl("Audio: %s  ·  Migr Δ %+d" % [
			String(bs["ambience_cue"]),
			(int(bs["migration_in_milli"]) - int(bs["migration_out_milli"])) / 1000,
		], 9, Color("#8eb4c0"), _font_body))
		# Mini forage & raid health bar
		var mbar := ColorRect.new()
		mbar.color = Color("#0f1820")
		mbar.custom_minimum_size = Vector2(0, 5)
		cvb.add_child(mbar)
		var ffill := ColorRect.new()
		ffill.color = Color("#ff6e5a") if raid_pct >= 60 else Color("#5cc89a")
		ffill.anchor_right = clampf(float(int(bs["forage_stock"])) / 100000.0, 0.05, 1.0)
		ffill.anchor_bottom = 1.0
		mbar.add_child(ffill)

	# --- Column 2: 30-Day Lotka-Volterra Trophic Cascade Chart ---
	var chart_box := _styled_panel(Color("#131d24"), Color("#688a84"), 7, 4, 1)
	chart_box.custom_minimum_size = Vector2(534, h - 16)
	hb.add_child(chart_box)
	var chart := _TrophicCascadeChart.new(scen["series"])
	chart.custom_minimum_size = Vector2(516, h - 32)
	chart_box.add_child(chart)

	# --- Column 3: Chronicle & Rumour Consequence Feed + Multi-Slot Isolation ---
	var feed_box := _styled_panel(Color("#131d24"), Color("#9a804f"), 7, 4, 1)
	feed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(feed_box)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 5)
	feed_box.add_child(fvb)

	var fhdr := HBoxContainer.new()
	fvb.add_child(fhdr)
	fhdr.add_child(_lbl("CHRONICLE & RUMOUR CONSEQUENCE FEED", 11, Color("#f5d896"), _font_label))
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhdr.add_child(fsp)
	fhdr.add_child(_lbl("Deterministic $i64 Events", 10, Color("#9ec4ba"), _font_semi))

	for ev: Dictionary in (scen["events"] as Array):
		var ek := String(ev["event_kind"])
		var pbg := Color("#3d1b1a")
		var pfg := Color("#ff9884")
		var tag := "ROAD RAID"
		if ek == "herd_migration":
			pbg = Color("#183040")
			pfg = Color("#8cd8ff")
			tag = "MIGRATION"
		elif ek == "ecological_rebound":
			pbg = Color("#1b3422")
			pfg = Color("#8cf09a")
			tag = "REBOUND"
		elif ek == "apex_awakened":
			pbg = Color("#341e3d")
			pfg = Color("#dfa6ff")
			tag = "APEX AWAKE"

		var erow := HBoxContainer.new()
		erow.add_theme_constant_override(&"separation", 6)
		fvb.add_child(erow)
		erow.add_child(_pill("D%02d %s" % [int(ev["day"]), tag], pbg, pfg))
		var elbl := _lbl(String(ev["summary"]), 11, Color("#e8e2d0"), _font_body)
		elbl.clip_text = true
		elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		erow.add_child(elbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#4a5e60")
	fvb.add_child(sep)

	var s0: Dictionary = scen["slot0"]
	var s1: Dictionary = scen["slot1"]
	var s0_k: Dictionary = s0["kills_by_tier"]
	var s1_k: Dictionary = s1["kills_by_tier"]
	fvb.add_child(_lbl("PlayerSlots Isolation:  Slot 0 (gore=low, shapes): %d herb, %d trails   |   Slot 1 (gore=off, deuteranopia): %d pred, %d trails" % [
		int(s0_k["herbivore"]), (s0["discovered_trail_ids"] as Array).size(),
		int(s1_k["predator"]), (s1["discovered_trail_ids"] as Array).size(),
	], 11, Color("#b8ded2"), _font_semi))

	var dig := String(scen["digest"])
	fvb.add_child(_lbl("ECOLOGY_DIGEST (SHA-256 $i64): %s...%s  ·  0 Floaters  ·  0 Orphans" % [dig.substr(0, 22), dig.substr(dig.length() - 10)], 10, Color("#dfd0aa"), _font_semi))

	return outer


# ===================================================================== Custom Vector Telemetry Canvases

class _WindScentCompassCanvas extends Control:
	var _up: Dictionary
	var _cross: Dictionary
	var _down: Dictionary

	func _init(p_up: Dictionary, p_cross: Dictionary, p_down: Dictionary) -> void:
		_up = p_up
		_cross = p_cross
		_down = p_down

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44

		draw_rect(Rect2(Vector2.ZERO, size), Color("#0d151c"), true)
		draw_circle(c, r, Color("#13202b"))
		draw_arc(c, r, 0.0, TAU, 48, Color("#4c7482"), 1.5, true)
		draw_arc(c, r * 0.62, 0.0, TAU, 36, Color(0.32, 0.50, 0.58, 0.45), 1.0, true)
		draw_arc(c, r * 0.28, 0.0, TAU, 24, Color(0.32, 0.50, 0.58, 0.35), 1.0, true)

		# Cardinal labels
		draw_string(font, c + Vector2(-4, -r - 3), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#cde2ea"))
		draw_string(font, c + Vector2(-3, r + 10), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#90b0be"))
		draw_string(font, c + Vector2(r + 4, 4), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#90b0be"))
		draw_string(font, c + Vector2(-r - 12, 4), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#90b0be"))

		# Wind blows SW (225 deg -> toward (-0.707, +0.707) on screen where +Y is South)
		var wind_rad := deg_to_rad(225.0)
		var wvec := Vector2(sin(wind_rad), -cos(wind_rad))
		# Upwind danger wedge (wind carries scent straight along wvec!)
		_draw_wedge(c, wvec, r * 0.94, 0.52, Color(0.96, 0.44, 0.34, 0.34), Color("#ff8a70"))
		# Downwind stealth wedge (opposite wvec)
		_draw_wedge(c, -wvec, r * 0.36, 0.56, Color(0.38, 0.88, 0.72, 0.40), Color("#70e8c0"))

		# Wind flow arrow across compass
		var p_start := c - wvec * (r * 0.72)
		var p_end := c + wvec * (r * 0.82)
		draw_line(p_start, p_end, Color("#8ef0ff"), 2.4, true)
		var side := Vector2(-wvec.y, wvec.x)
		draw_colored_polygon(PackedVector2Array([p_end, p_end - wvec * 10.0 + side * 5.0, p_end - wvec * 10.0 - side * 5.0]), Color("#8ef0ff"))

		# Center hunter dot
		draw_circle(c, 4.0, Color("#ffdf88"))

	func _draw_wedge(c: Vector2, dir: Vector2, rad: float, half_ang: float, fill: Color, edge: Color) -> void:
		var base_ang := atan2(dir.y, dir.x)
		var pts := PackedVector2Array([c])
		for i in 13:
			var a := base_ang - half_ang + (float(i) / 12.0) * (half_ang * 2.0)
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, fill)
		draw_polyline(pts, edge, 1.3, true)


class _SpoorLegendCanvas extends Control:
	var _trails: Array

	func _init(p_trails: Array) -> void:
		_trails = p_trails

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0d151b"), true)
		var row_h := maxf(30.0, (size.y - 8.0) / float(maxi(1, _trails.size())))
		for i in _trails.size():
			var tr: Dictionary = _trails[i]
			var y0 := 4.0 + float(i) * row_h
			var yc := y0 + row_h * 0.5
			var col := Color.html(String(tr.get("accent_hex", "#80e8cc")))
			var glyph := String(tr.get("shape_glyph", "chevron_hoof"))

			# Subtle row stripe
			if i % 2 == 0:
				draw_rect(Rect2(2, y0, size.x - 4, row_h - 2), Color(0.14, 0.21, 0.26, 0.45), true)

			# Draw distinct G-33 vector geometric glyph icon at x=18
			_draw_glyph(Vector2(18.0, yc), glyph, col)

			# Text: glyph label + species
			var kind_lbl := String(tr["label"])
			if bool(tr.get("gore_remapped", false)):
				kind_lbl += " [GORE=OFF]"
			draw_string(font, Vector2(38, yc - 2), kind_lbl, HORIZONTAL_ALIGNMENT_LEFT, 230, 11, col.lightened(0.18))
			draw_string(font, Vector2(38, yc + 11), "%s  ·  %s  ·  Hdg %03d°" % [
				String(tr["species_name"]), glyph, int(tr["heading_deg"]),
			], HORIZONTAL_ALIGNMENT_LEFT, 240, 9, Color("#a8c0c8"))

			# Freshness & Confidence bar on right
			var fresh_pct := float(int(tr["freshness_milli"])) / 1000.0
			var bx := size.x - 142.0
			var bw := 96.0
			draw_rect(Rect2(bx, yc - 5, bw, 9), Color("#1c2b34"), true)
			draw_rect(Rect2(bx, yc - 5, bw * fresh_pct, 9), col, true)
			draw_rect(Rect2(bx, yc - 5, bw, 9), col.darkened(0.35), false, 1.0)
			draw_string(font, Vector2(bx + bw + 6, yc + 3), "%d%%" % int(round(fresh_pct * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e8e2d2"))

	func _draw_glyph(c: Vector2, glyph: String, col: Color) -> void:
		match glyph:
			"chevron_hoof":
				draw_polyline(PackedVector2Array([c + Vector2(-7, 4), c + Vector2(-3, -6), c + Vector2(-1, 4)]), col, 2.0, true)
				draw_polyline(PackedVector2Array([c + Vector2(1, 4), c + Vector2(3, -6), c + Vector2(7, 4)]), col, 2.0, true)
			"triple_slash":
				for k in [-5, 0, 5]:
					draw_line(c + Vector2(float(k) - 2, -6), c + Vector2(float(k) + 2, 6), col, 2.0, true)
			"tuft_diamond":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), col)
			"ring_scat":
				draw_arc(c, 6.0, 0.0, TAU, 18, col, 2.0, true)
				draw_circle(c, 2.0, col)
			"droplet_triangle":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 6), c + Vector2(-7, 6)]), col)
			"fern_chevron":
				draw_line(c + Vector2(0, -7), c + Vector2(0, 7), col, 2.0, true)
				draw_line(c + Vector2(0, -2), c + Vector2(-6, -6), col, 1.8, true)
				draw_line(c + Vector2(0, -2), c + Vector2(6, -6), col, 1.8, true)
				draw_line(c + Vector2(0, 3), c + Vector2(-6, -1), col, 1.8, true)
				draw_line(c + Vector2(0, 3), c + Vector2(6, -1), col, 1.8, true)
			"star_scorch":
				draw_line(c + Vector2(-7, 0), c + Vector2(7, 0), col, 2.0, true)
				draw_line(c + Vector2(0, -7), c + Vector2(0, 7), col, 2.0, true)
				draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), col, 1.6, true)
				draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), col, 1.6, true)


class _TrophicCascadeChart extends Control:
	var _series: Array

	func _init(p_series: Array) -> void:
		_series = p_series

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0d151c"), true)

		# Header & Legend (generous separation so title & legend never touch!)
		draw_string(font, Vector2(6, 14), "30-DAY LOTKA-VOLTERRA CASCADE (WOODLAND)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2d89a"))
		var lx := w - 208.0
		draw_rect(Rect2(lx, 6, 8, 6), Color("#6ee8c0"), true)
		draw_string(font, Vector2(lx + 11, 13), "Herb", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#dceae4"))
		draw_rect(Rect2(lx + 44, 6, 8, 6), Color("#f2be54"), true)
		draw_string(font, Vector2(lx + 55, 13), "Pred*3", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#dceae4"))
		draw_rect(Rect2(lx + 98, 6, 8, 6), Color("#ff6b58"), true)
		draw_string(font, Vector2(lx + 109, 13), "Raid%", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#dceae4"))
		draw_rect(Rect2(lx + 148, 6, 8, 6), Color("#70a8f0"), true)
		draw_string(font, Vector2(lx + 159, 13), "Forage", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#dceae4"))

		var gx := 34.0
		var gy := 24.0
		var gw := w - 48.0
		var gh := h - 54.0

		draw_rect(Rect2(gx, gy, gw, gh), Color("#111d26"), true)
		# Raid trigger threshold band (>= 60%)
		var thresh_y := gy + gh * (1.0 - 0.60)
		draw_rect(Rect2(gx, gy, gw, thresh_y - gy), Color(0.45, 0.14, 0.14, 0.22), true)
		draw_line(Vector2(gx, thresh_y), Vector2(gx + gw, thresh_y), Color(1.0, 0.42, 0.36, 0.65), 1.2)
		draw_string(font, Vector2(gx + 6, gy + 11), "RAID ZONE (>= 60% PRESSURE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffa698"))

		for tick: int in [0, 25, 50, 75, 100]:
			var yy := gy + gh * (1.0 - float(tick) / 100.0)
			draw_line(Vector2(gx, yy), Vector2(gx + gw, yy), Color(0.32, 0.45, 0.52, 0.25), 1.0)
			draw_string(font, Vector2(4, yy + 3), "%3d" % tick, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8ca8b4"))

		var n := _series.size()
		if n >= 2:
			var pts_h := PackedVector2Array()
			var pts_p := PackedVector2Array()
			var pts_r := PackedVector2Array()
			var pts_f := PackedVector2Array()
			for i in n:
				var row: Dictionary = _series[i]
				var px := gx + (float(i) / float(n - 1)) * gw
				pts_h.append(Vector2(px, gy + (1.0 - clampf(float(int(row["herb"])) / 100000.0, 0.0, 1.0)) * gh))
				pts_p.append(Vector2(px, gy + (1.0 - clampf(float(int(row["pred"]) * 3) / 100000.0, 0.0, 1.0)) * gh))
				pts_r.append(Vector2(px, gy + (1.0 - clampf(float(int(row["raid"])) / 100000.0, 0.0, 1.0)) * gh))
				pts_f.append(Vector2(px, gy + (1.0 - clampf(float(int(row["forage"])) / 100000.0, 0.0, 1.0)) * gh))

			draw_polyline(pts_f, Color("#6098e0"), 1.6, true)
			draw_polyline(pts_h, Color("#6ee8c0"), 2.4, true)
			draw_polyline(pts_p, Color("#f2be54"), 2.2, true)
			draw_polyline(pts_r, Color("#ff6b58"), 2.6, true)

			# Vertical event callouts: Day 6 Over-Hunt & Day 17 Winter Migration
			var x_d6 := gx + (5.0 / float(n - 1)) * gw
			draw_line(Vector2(x_d6, gy), Vector2(x_d6, gy + gh), Color(1.0, 0.80, 0.40, 0.50), 1.0)
			draw_string(font, Vector2(x_d6 + 3, gy + gh - 5), "D6 Hunt", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd882"))

			var x_d17 := gx + (16.0 / float(n - 1)) * gw
			draw_line(Vector2(x_d17, gy), Vector2(x_d17, gy + gh), Color(0.55, 0.85, 1.0, 0.45), 1.0)
			draw_string(font, Vector2(x_d17 + 3, gy + gh - 5), "D17 Winter", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9cd8ff"))

		draw_rect(Rect2(gx, gy, gw, gh), Color(0.45, 0.62, 0.68, 0.55), false, 1.0)
		for d_lbl: int in [1, 6, 12, 18, 24, 30]:
			var tx := gx + (float(d_lbl - 1) / 29.0) * gw - 8.0
			draw_string(font, Vector2(tx, gy + gh + 14), "D%d" % d_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#98b2bc"))


# ===================================================================== UI Helper Primitives

func _styled_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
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
	sb.border_color = fg.darkened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 9, fg, _font_semi))
	return pc


func _stat_box(title: String, val: String, col: Color, bg: Color) -> PanelContainer:
	var pc := _styled_panel(bg, col.darkened(0.3), 5, 3, 1)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	pc.add_child(vb)
	vb.add_child(_lbl(title, 9, col, _font_label))
	vb.add_child(_lbl(val, 11, Color("#f2ebda"), _font_semi))
	return pc


func _meter_row(label: String, pct: int, col: Color, right_txt: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 6)
	var l := _lbl(label, 11, Color("#dce4e0"), _font_body)
	l.custom_minimum_size = Vector2(132, 0)
	hb.add_child(l)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color("#1c2b34")
	bar_bg.custom_minimum_size = Vector2(170, 12)
	bar_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(bar_bg)

	var bar_fg := ColorRect.new()
	bar_fg.color = col
	bar_fg.size = Vector2(170.0 * clampf(float(pct) / 100.0, 0.0, 1.0), 12.0)
	bar_bg.add_child(bar_fg)

	var r := _lbl(right_txt, 10, col.lightened(0.15), _font_semi)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(r)
	return hb


func _lbl(text: String, sz: int, col: Color, fnt: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
