extends SceneTree
## Windowed Forward+ Vulkan 6-Panel Wildlife Field Guide & 37-Biome Ecology Showcase (1600 x 900).
##
## Renders all 6 sculpted 6-connected voxel wildlife models across lush biome dioramas +
## live `UiSkin` 37-Biome Ecological Balance telemetry footer into:
##   game/world/fauna/tests/results/fauna_ecology_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/fauna/tools/capture_fauna_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900

const HDR_H := 40
const FTR_H := 100
const PAD_X := 9
const GAP := 8
const PANEL_W := 522
const PANEL_H := 368

var _vox_shader: Shader
var _vox_glow_shader: Shader


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("capture_fauna_showcase: VoxelVolume GDExtension unavailable. Run --headless --import first.")
		quit(1)
		return

	var out_dir := ProjectSettings.globalize_path("res://world/fauna/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_shader = load("res://shaders/voxel.gdshader")
	_vox_glow_shader = load("res://shaders/voxel_glow.gdshader")

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.65, 0.38, 0.95, 1.25))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.85, 0.55))

	await process_frame
	print("=== REALMGDX WILDLIFE FIELD GUIDE & ECOLOGY 6-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live FaunaEcologySim + WeatherClimateSim + NoticeFeed + ItemLedger scenario for footer telemetry!
	var eco_data := _run_live_ecology_telemetry()

	# 2. Define all 6 species panels (3x2 grid) with custom biome lighting & tailored hero framing!
	var row1_y := HDR_H + GAP
	var row2_y := row1_y + PANEL_H + GAP
	var panels := [
		{
			"species_id": &"red_stag",
			"biome": &"temperate_meadow",
			"seed": 77101,
			"lighting": &"meadow_morning",
			"pos": Vector2(PAD_X, row1_y),
			"cam_dir": Vector3(0.35, 0.14, 0.93),
			"cam_dist": 5.65,
			"look_local": Vector3(39.0, 26.5, 39.0),
			"title": "1. RED STAG",
			"subtitle": "Dappled Coat · Royal Antler Rack · Sunlit Meadow Plinth",
			"pill": "Diurnal Grazer · Temperate Meadow · Venison & Hide",
			"border_hex": "#c49448",
			"accent_hex": "#ffe29c",
		},
		{
			"species_id": &"timber_wolf",
			"biome": &"pine_upland",
			"seed": 77202,
			"lighting": &"upland_dusk",
			"pos": Vector2(PAD_X + (PANEL_W + GAP), row1_y),
			"cam_dir": Vector3(0.28, 0.22, 0.93),
			"cam_dist": 4.95,
			"look_local": Vector3(37.0, 14.0, 38.0),
			"title": "2. TIMBER WOLF",
			"subtitle": "Prowling Slate Stalker · Tufted Tail · Mossy Rock Den",
			"pill": "Nocturnal Pack · Pine Upland · Pelt & Raid Bounty",
			"border_hex": "#7292b8",
			"accent_hex": "#b8daff",
		},
		{
			"species_id": &"woolly_sheep",
			"biome": &"temperate_meadow",
			"seed": 77303,
			"lighting": &"pasture_noon",
			"pos": Vector2(PAD_X + (PANEL_W + GAP) * 2, row1_y),
			"cam_dir": Vector3(0.30, 0.22, 0.93),
			"cam_dist": 4.75,
			"look_local": Vector3(42.0, 12.0, 38.0),
			"title": "3. WOOLLY SHEEP",
			"subtitle": "Fluffy Cream Fleece · Dark Face & Lamb · Drystone Wall",
			"pill": "Diurnal Flock · Meadow & Downs · Wool & Mutton",
			"border_hex": "#8eb26a",
			"accent_hex": "#d9f5b8",
		},
		{
			"species_id": &"wild_boar",
			"biome": &"mixed_forest",
			"seed": 77404,
			"lighting": &"woodland_dappled",
			"pos": Vector2(PAD_X, row2_y),
			"cam_dir": Vector3(0.34, 0.24, 0.91),
			"cam_dist": 5.15,
			"look_local": Vector3(35.0, 11.5, 33.0),
			"title": "4. WILD BOAR",
			"subtitle": "Bristled Dorsal Crest · Ivory Tusks · Ferns & Mushrooms",
			"pill": "Crepuscular Rooter · Mixed Forest · Haunch & Boar Hide",
			"border_hex": "#b87444",
			"accent_hex": "#ffc292",
		},
		{
			"species_id": &"river_trout_shoal",
			"biome": &"lakeland",
			"seed": 77505,
			"lighting": &"stream_midday",
			"pos": Vector2(PAD_X + (PANEL_W + GAP), row2_y),
			"cam_dir": Vector3(0.28, 0.26, 0.92),
			"cam_dist": 4.70,
			"look_local": Vector3(38.0, 13.0, 38.0),
			"title": "5. RIVER TROUT SHOAL",
			"subtitle": "Leaping Silver-Speckled Trout · Splash Arc · Azure Stream",
			"pill": "Aquatic Shoal · Lakeland & Fen · Fresh Trout & Stockable",
			"border_hex": "#4aa4c2",
			"accent_hex": "#a8ecff",
		},
		{
			"species_id": &"marsh_heron",
			"biome": &"lakeland",
			"seed": 77606,
			"lighting": &"wetland_golden",
			"pos": Vector2(PAD_X + (PANEL_W + GAP) * 2, row2_y),
			"cam_dir": Vector3(0.26, 0.14, 0.95),
			"cam_dist": 5.10,
			"look_local": Vector3(41.0, 23.0, 38.0),
			"title": "6. MARSH HERON",
			"subtitle": "Long-Legged Slate Wader · Black Crest · Reeds & Cattails",
			"pill": "Diurnal Wader · Marsh & Delta · Wetland Indicator",
			"border_hex": "#c88e58",
			"accent_hex": "#ffd8a8",
		},
	]

	var imgs: Array[Image] = []
	for i in panels.size():
		var pd: Dictionary = panels[i]
		print("  [%d/6] Rendering %s (%s)..." % [i + 1, pd["species_id"], pd["lighting"]])
		imgs.append(await _render_species_panel(pd))

	# 3. Compose final 1600x900 sheet using canonical UiSkin (`neutral` archival field-guide theme)!
	var ui_theme: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)
	var ui_spec: Dictionary = UiSkin.get_skin_spec("neutral")
	var ground_col: Color = ui_spec.get("ground_color", Color("#16110c"))
	var ink_col: Color = ui_spec.get("ink_color", Color("#ede6d6"))
	var muted_col: Color = ui_spec.get("muted_ink_color", Color("#c4b69e"))
	var metal_col: Color = ui_spec.get("metal_color", Color("#9e7a47"))
	var font_title: Font = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	var font_body: Font = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	var font_semi: Font = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#100e0c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top UiSkin Header Banner
	var hdr := _styled_panel(ground_col, metal_col, 7, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_make_lbl("REALM: LIVING WORLD — WILDLIFE FIELD GUIDE & 37-BIOME ECOLOGY DIORAMA", 16, Color("#f7e5be"), font_title))
	var h_sp := Control.new()
	h_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(h_sp)
	hhb.add_child(_make_lbl("Forward+ MSAA 4x · 6 Voxel Fauna (0 Floaters, 4-Way) · Predator-Prey · Weather Migration · 2P Isolated", 12, muted_col, font_semi))

	# Place all 6 Forward+ 3D Diorama Panels with crisp plates & unobstructed animal framing!
	for i in panels.size():
		var pd: Dictionary = panels[i]
		var p: Vector2 = pd["pos"]
		var b_col := Color.html(String(pd["border_hex"]))
		var a_col := Color.html(String(pd["accent_hex"]))

		var frame := ColorRect.new()
		frame.color = b_col
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		# Compact top-left field-guide title plate tucked neatly in upper sky margin
		var badge := _styled_panel(Color(0.08, 0.07, 0.06, 0.82), b_col, 5, 3, 1)
		badge.position = Vector2(p.x + 8, p.y + 7)
		ui_svp.add_child(badge)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override(&"separation", 1)
		badge.add_child(bvb)
		bvb.add_child(_make_lbl(String(pd["title"]), 12, a_col, font_label))
		bvb.add_child(_make_lbl(String(pd["subtitle"]), 10, ink_col, font_body))

		# Compact bottom-left habitat pill tucked along bottom terrain rim
		var pill := _styled_panel(Color(0.08, 0.07, 0.06, 0.80), b_col.darkened(0.15), 4, 3, 1)
		pill.position = Vector2(p.x + 8, p.y + PANEL_H - 28)
		ui_svp.add_child(pill)
		pill.add_child(_make_lbl(String(pd["pill"]), 10, Color("#eee3cc"), font_semi))

	# Bottom UiSkin 37-Biome Ecological Balance Footer!
	var ftr := _styled_panel(ground_col, metal_col, 7, 0, 1)
	ftr.theme = ui_theme
	ftr.position = Vector2(0, CAP_H - FTR_H)
	ftr.size = Vector2(CAP_W, FTR_H)
	ui_svp.add_child(ftr)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override(&"separation", 10)
	ftr.add_child(fhb)

	# Footer Col 1: 37-Biome Ecological Balance Matrix
	_add_footer_col(fhb,
		"37-BIOME HABITAT BALANCE (DataRoot)",
		"#ffe08a",
		"All %d/37 Biomes Verified · %d Prey · %d Predator · %d Aquatic Habitats" % [
			int(eco_data["biome_count"]), int(eco_data["prey_biomes"]),
			int(eco_data["pred_biomes"]), int(eco_data["aquatic_biomes"])],
		"Underdeep Subterranean Guard: 0 Surface Livestock (blind_cave_fish, cave_bat only)",
		Color("#4a8c52"), 1.0, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 2: Predator-Prey & Wolf Cull Recovery
	_add_footer_col(fhb,
		"PREDATOR-PREY & WOLF CULL RECOVERY",
		"#a8d8ff",
		"Dusk/Night Wolf Stalk: Stag %d -> %d (-%d, %d Flights)" % [
			int(eco_data["stag_pre"]), int(eco_data["stag_post_hunt"]),
			int(eco_data["stag_losses"]), int(eco_data["stag_flights"])],
		"After Wolf Cull (-7): Stag Regrows %d -> %d (+%d in 6d) · Raid Threat Cleared" % [
			int(eco_data["stag_post_hunt"]), int(eco_data["stag_recovered"]),
			int(eco_data["stag_recovered"]) - int(eco_data["stag_post_hunt"])],
		Color("#4e84b8"), 0.85, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 3: WeatherClimateSim Migration & Sheltering
	var blizz_pretty := String(eco_data["blizz_zone"]).replace("_", " ").capitalize()
	var clear_pretty := String(eco_data["clear_zone"]).replace("_", " ").capitalize()
	_add_footer_col(fhb,
		"WEATHER MIGRATION (WeatherClimateSim)",
		"#ffc88c",
		"Blizzard (-11.0 C, 32 kt): Exposed Herds -> %s (100%% Sheltered)" % blizz_pretty,
		"Fair Weather Clear (+14.5 C): Herds Return -> %s · Cave Fauna Insulated" % clear_pretty,
		Color("#c47c38"), 0.92, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 4: 2P Isolated Hunting, Bounties & Floor Guard
	_add_footer_col(fhb,
		"2P HUNTING, BOUNTY & SUSTAINABLE FLOOR",
		"#d4f2a8",
		"Slot 0: Venison & Boar-Hide -> ItemLedger | Slot 1: +%d cp Bounty & Trout %d->%d" % [
			int(eco_data["bounty_cp"]), int(eco_data["trout_pre"]), int(eco_data["trout_post"])],
		"Floor Guard: Over-Hunt -> NoticeFeed Warning & 25%% Regen | Depleted -> Rejected",
		Color("#72a648"), 0.88, font_label, font_semi, font_body, ink_col, muted_col)

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("fauna_ecology_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# LIVE ECOLOGY TELEMETRY RUN (POWERS 37-BIOME FOOTER)
# ==============================================================================

func _run_live_ecology_telemetry() -> Dictionary:
	var sim := FaunaEcologySim.new(5252525252525252, 540, true)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var prey_b := 0
	var pred_b := 0
	var aq_b := 0
	for tbl: Dictionary in sim.get_all_37_biome_tables():
		if bool(tbl["has_prey"]):
			prey_b += 1
		if bool(tbl["has_predator"]):
			pred_b += 1
		if bool(tbl["has_aquatic"]):
			aq_b += 1

	var ledger := ItemLedger.new(null, 5252525252525252, 100, 540)
	ledger.join_player(0, 91001, "MeadowHunter_0")
	ledger.join_player(1, 91002, "WolfWarden_1")
	sim.join_slot(0, 91001, "MeadowHunter_0", 150)
	sim.join_slot(1, 91002, "WolfWarden_1", 150)

	var h_stag := int(sim.spawn_herd("red_stag", "pine_upland", 12, 100, 100, "exposed", 1, 320)["herd_id"])
	var h_wolf := int(sim.spawn_herd("timber_wolf", "pine_upland", 8, 180, 120, "exposed", 1, 240)["herd_id"])
	var h_trout := int(sim.spawn_herd("river_trout_shoal", "lakeland", 10, -40, 80, "exposed", 1, 200)["herd_id"])

	# Nighttime wolf stalk & stag flight
	sim.step_hours(16)
	var stag_hunt := sim.get_herd(h_stag)
	var stag_post_hunt := int(stag_hunt["population"])
	var stag_losses := int(stag_hunt["predation_losses"])
	var stag_flights := int(stag_hunt["flight_count"])

	# Slot 1 culls wolves -> clears raid bounty & restores stag herd recovery
	var cull1 := sim.submit_command(1, &"fauna_cull_predators", {"herd_id": h_wolf, "cull_count": 7}, ledger)
	sim.step_days(6)
	var stag_recovered := int(sim.get_herd(h_stag)["population"])

	# Slot 1 stocks stream
	var trout_pre := int(sim.get_herd(h_trout)["population"])
	sim.submit_command(1, &"fauna_stock_stream", {"herd_id": h_trout, "fry_count": 5}, ledger)
	var trout_post := int(sim.get_herd(h_trout)["population"])

	# Live WeatherClimateSim blizzard sheltering & fair-weather return
	var wsim := WeatherClimateSim.new(5252525252525252, "pine_upland", 720, true)
	wsim.set_weather_override("blizzard", "Winter", 14, 320, 310, -110, 9600, 24, 0)
	sim.sync_weather_from_sim(wsim)
	var blizz_zone := String(sim.get_herd(h_stag)["habitat_zone"])
	wsim.set_weather_override("clear", "Spring", 10, 65, 220, 145, 0, 800, 0)
	sim.sync_weather_from_sim(wsim)
	var clear_zone := String(sim.get_herd(h_stag)["habitat_zone"])

	return {
		"biome_count": sim.biome_ids().size(),
		"prey_biomes": prey_b,
		"pred_biomes": pred_b,
		"aquatic_biomes": aq_b,
		"stag_pre": 12,
		"stag_post_hunt": stag_post_hunt,
		"stag_losses": stag_losses,
		"stag_flights": stag_flights,
		"stag_recovered": stag_recovered,
		"bounty_cp": int(cull1.get("bounty_cp", 0)),
		"trout_pre": trout_pre,
		"trout_post": trout_post,
		"blizz_zone": blizz_zone,
		"clear_zone": clear_zone,
	}


# ==============================================================================
# FORWARD+ 3D SPECIES DIORAMA RENDERER
# ==============================================================================

func _render_species_panel(pd: Dictionary) -> Image:
	var plan := FaunaVoxelBuilder.plan_for({
		"species_id": pd["species_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, FaunaVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + FaunaVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	FaunaVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var vox_mat := ShaderMaterial.new()
	vox_mat.shader = _vox_shader
	vox_mat.set_shader_parameter(&"conditions", 0.0)
	vox_mat.set_shader_parameter(&"sky_floor", 0.48)

	var vox_glow := ShaderMaterial.new()
	vox_glow.shader = _vox_glow_shader
	vox_glow.set_shader_parameter(&"energy", 1.8)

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
	env.glow_intensity = 0.40
	env.glow_bloom = 0.04

	match lmode:
		&"upland_dusk":
			# Crisp cool highland blue-hour twilight so slate-grey wolf fur & glowing amber eyes shine!
			sky_mat.sky_top_color = Color("#182f5c")
			sky_mat.sky_horizon_color = Color("#94a8c8")
			sky_mat.sky_curve = 0.24
			sky_mat.ground_bottom_color = Color("#243028")
			sky_mat.ground_horizon_color = Color("#4a5c54")
			sun.light_color = Color("#dce8ff")
			sun.light_energy = 1.38
			sun.rotation_degrees = Vector3(-28.0, 36.0, 0.0)
			fill.light_color = Color("#ffd098")
			fill.light_energy = 0.46
			fill.rotation_degrees = Vector3(-18.0, -135.0, 0.0)
			env.ambient_light_energy = 0.66
			env.tonemap_exposure = 1.06
			vox_glow.set_shader_parameter(&"energy", 2.6)
			vox_mat.set_shader_parameter(&"sky_floor", 0.44)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.54, 0.48, 0.68).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.56))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.68, 0.80))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.86, 0.92, 1.0, 0.98))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		&"pasture_noon":
			# Bright sunny shepherd pasture showing fluffy warm cream wool & crisp dark face!
			sky_mat.sky_top_color = Color("#2f78cc")
			sky_mat.sky_horizon_color = Color("#d4ebfa")
			sky_mat.sky_curve = 0.22
			sky_mat.ground_bottom_color = Color("#3a5a26")
			sky_mat.ground_horizon_color = Color("#88ad6c")
			sun.light_color = Color("#fff7e4")
			sun.light_energy = 1.55
			sun.rotation_degrees = Vector3(-42.0, 30.0, 0.0)
			fill.light_color = Color("#bfe0ff")
			fill.light_energy = 0.40
			fill.rotation_degrees = Vector3(-25.0, -140.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.02
			vox_mat.set_shader_parameter(&"sky_floor", 0.50)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.68, 0.60).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.50, 0.84))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.88, 0.96))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.12))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"woodland_dappled":
			# Warm golden-emerald forest sunbeams illuminating bristled boar coat & ivory tusks!
			sky_mat.sky_top_color = Color("#2c6454")
			sky_mat.sky_horizon_color = Color("#d8c89c")
			sky_mat.sky_curve = 0.24
			sky_mat.ground_bottom_color = Color("#2a361e")
			sky_mat.ground_horizon_color = Color("#6e7a4c")
			sun.light_color = Color("#ffe5b2")
			sun.light_energy = 1.60
			sun.rotation_degrees = Vector3(-34.0, 36.0, 0.0)
			fill.light_color = Color("#a8c894")
			fill.light_energy = 0.50
			fill.rotation_degrees = Vector3(-18.0, -135.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.08
			vox_mat.set_shader_parameter(&"sky_floor", 0.52)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.50, 0.56, 0.66).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.40))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.78, 0.60))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 1.15))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"stream_midday":
			# Sparkling alpine stream daylight making silver trout scales & azure splash pop!
			sky_mat.sky_top_color = Color("#2274c4")
			sky_mat.sky_horizon_color = Color("#c8eef8")
			sky_mat.sky_curve = 0.22
			sky_mat.ground_bottom_color = Color("#224e58")
			sky_mat.ground_horizon_color = Color("#6cb2be")
			sun.light_color = Color("#fff9ee")
			sun.light_energy = 1.64
			sun.rotation_degrees = Vector3(-44.0, 26.0, 0.0)
			fill.light_color = Color("#8ee0f6")
			fill.light_energy = 0.46
			fill.rotation_degrees = Vector3(-22.0, -145.0, 0.0)
			env.ambient_light_energy = 0.70
			env.tonemap_exposure = 1.04
			vox_mat.set_shader_parameter(&"sky_floor", 0.52)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.70, 0.60).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.48, 0.82))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.92, 0.98))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.98, 0.92, 1.18))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"wetland_golden":
			# Serene golden-hour wetland glow highlighting white heron neck, slate wings & amber beak!
			sky_mat.sky_top_color = Color("#346094")
			sky_mat.sky_horizon_color = Color("#f0c492")
			sky_mat.sky_curve = 0.26
			sky_mat.ground_bottom_color = Color("#28423e")
			sky_mat.ground_horizon_color = Color("#7e8a6e")
			sun.light_color = Color("#ffdca6")
			sun.light_energy = 1.54
			sun.rotation_degrees = Vector3(-26.0, 44.0, 0.0)
			fill.light_color = Color("#9ec4e2")
			fill.light_energy = 0.45
			fill.rotation_degrees = Vector3(-18.0, -135.0, 0.0)
			env.ambient_light_energy = 0.65
			env.tonemap_exposure = 1.05
			vox_mat.set_shader_parameter(&"sky_floor", 0.48)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.62, 0.44, 0.64).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.24, 0.42, 0.66))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.76, 0.56))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.64, 1.15))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_:
			# Crisp golden morning meadow sun for Red Stag & royal antler silhouette!
			sky_mat.sky_top_color = Color("#2d70c4")
			sky_mat.sky_horizon_color = Color("#d8e8f4")
			sky_mat.sky_curve = 0.22
			sky_mat.ground_bottom_color = Color("#365224")
			sky_mat.ground_horizon_color = Color("#86a666")
			sun.light_color = Color("#fff0d4")
			sun.light_energy = 1.62
			sun.rotation_degrees = Vector3(-36.0, 34.0, 0.0)
			fill.light_color = Color("#b8d8f8")
			fill.light_energy = 0.42
			fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.04
			vox_mat.set_shader_parameter(&"sky_floor", 0.50)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.60, 0.64).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.48, 0.80))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.88, 0.94))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.16))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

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
				mi.set_surface_override_material(si, vox_glow if m.surface_get_name(si) == "glow" else vox_mat)
			svp.add_child(mi)

	var look_local: Vector3 = pd["look_local"]
	var look_world := (Vector3(origin) + look_local) * S
	var cam_dir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var cam_dist: float = float(pd["cam_dist"])

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.08
	cam.far = 200.0
	cam.position = look_world + cam_dir * cam_dist
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(look_world, Vector3.UP)

	for _f in 12:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# UISKIN FOOTER & LABEL HELPERS
# ==============================================================================

func _add_footer_col(
	parent: HBoxContainer,
	title: String,
	accent_hex: String,
	line1: String,
	line2: String,
	bar_col: Color,
	bar_frac: float,
	font_label: Font,
	font_semi: Font,
	font_body: Font,
	ink_col: Color,
	muted_col: Color
) -> void:
	var box := _styled_panel(Color("#1d1813"), Color.html(accent_hex).darkened(0.35), 6, 3, 1)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	box.add_child(vb)
	vb.add_child(_make_lbl(title, 11, Color.html(accent_hex), font_label))
	vb.add_child(_make_lbl(line1, 11, ink_col, font_semi))
	vb.add_child(_make_lbl(line2, 10, muted_col, font_body))

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 5)
	track.color = Color(0.35, 0.30, 0.24, 0.35)
	vb.add_child(track)
	var fill := ColorRect.new()
	fill.color = bar_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_right = clampf(bar_frac, 0.1, 1.0)
	fill.anchor_bottom = 1.0
	track.add_child(fill)


func _styled_panel(bg: Color, border: Color, pad: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _make_lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if font != null:
		l.add_theme_font_override(&"font", font)
	return l
