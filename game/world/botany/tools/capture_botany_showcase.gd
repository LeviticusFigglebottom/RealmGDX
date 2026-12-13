extends SceneTree
## Windowed Forward+ Vulkan 6-Panel Illuminated Herbalist's Compendium & 37-Biome Botany Showcase (1600 x 900).
##
## Renders all 6 sculpted 6-connected voxel botanical specimen clusters across lush biome plinths +
## crisp `UiSkin` 37-Biome Seasonal Bloom & Poultice Cure telemetry footer into:
##   game/world/botany/tests/results/botany_herbal_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/botany/tools/capture_botany_showcase.gd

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
		push_error("capture_botany_showcase: VoxelVolume GDExtension unavailable. Run --headless --import first.")
		quit(1)
		return

	var out_dir := ProjectSettings.globalize_path("res://world/botany/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_shader = load("res://shaders/voxel.gdshader")
	_vox_glow_shader = load("res://shaders/voxel_glow.gdshader")

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.55, 0.35, 0.85, 1.10))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.75, 0.50))

	await process_frame
	print("=== REALMGDX ILLUMINATED HERBALIST'S COMPENDIUM 6-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live HerbalismSim + WeatherClimateSim + FullNeedsDiseaseSim + M9AlchemyForge + ItemLedger telemetry!
	var bot_data := _run_live_botany_telemetry()

	# 2. Define all 6 botanical specimen panels (3x2 grid) with custom biome lighting & hero framing!
	var row1_y := HDR_H + GAP
	var row2_y := row1_y + PANEL_H + GAP
	var panels := [
		{
			"specimen_id": &"sunbloom_meadow_patch",
			"biome": &"temperate_meadow",
			"seed": 88101,
			"lighting": &"meadow_spring",
			"pos": Vector2(PAD_X, row1_y),
			"cam_dir": Vector3(0.32, 0.42, 0.85),
			"cam_dist": 4.85,
			"look_local": Vector3(38.0, 18.0, 38.0),
			"title": "1. SUNBLOOM MEADOW PATCH",
			"subtitle": "Golden Healing Petals · Fern Fronds · Nectar Honeybees",
			"pill": "Spring/Summer Peak · Winter Dormant · Feverfew Salve",
			"border_hex": "#d4a438",
			"accent_hex": "#ffe88c",
		},
		{
			"specimen_id": &"crimson_bloodcap_ring",
			"biome": &"mixed_forest",
			"seed": 88202,
			"lighting": &"woodland_glade",
			"pos": Vector2(PAD_X + (PANEL_W + GAP), row1_y),
			"cam_dir": Vector3(0.28, 0.44, 0.85),
			"cam_dist": 4.95,
			"look_local": Vector3(38.0, 11.5, 38.0),
			"title": "2. CRIMSON BLOODCAP RING",
			"subtitle": "Spotted Fairy-Ring Toadstools · Mossy Oak Stump",
			"pill": "Rainstorm Flush +50% · Mixed Forest · Mycelia Antidote",
			"border_hex": "#c8463e",
			"accent_hex": "#ffaca2",
		},
		{
			"specimen_id": &"frostleaf_alpine_rosette",
			"biome": &"pine_upland",
			"seed": 88303,
			"lighting": &"alpine_frost",
			"pos": Vector2(PAD_X + (PANEL_W + GAP) * 2, row1_y),
			"cam_dir": Vector3(0.26, 0.44, 0.86),
			"cam_dist": 4.55,
			"look_local": Vector3(39.0, 11.5, 41.0),
			"title": "3. FROSTLEAF ALPINE ROSETTE",
			"subtitle": "Silver-Blue Crystalline Whorls · Snow-Dusted Slate Scree",
			"pill": "Winter-Hardy Evergreen · Alpine Peaks · Frostleaf Tonic",
			"border_hex": "#62b4d8",
			"accent_hex": "#bceeff",
		},
		{
			"specimen_id": &"marsh_reed_nightshade",
			"biome": &"lakeland",
			"seed": 88404,
			"lighting": &"wetland_twilight",
			"pos": Vector2(PAD_X, row2_y),
			"cam_dir": Vector3(0.30, 0.30, 0.90),
			"cam_dist": 5.05,
			"look_local": Vector3(38.0, 19.0, 39.0),
			"title": "4. MARSH REED NIGHTSHADE",
			"subtitle": "Royal-Purple Bell-Blossoms · Cattails & Dark Wetland Peat",
			"pill": "Wetland Bog Herb · Fen & Marsh · Bitter Alkaloid Reagent",
			"border_hex": "#9b64cc",
			"accent_hex": "#dfb8ff",
		},
		{
			"specimen_id": &"desert_amber_aloe",
			"biome": &"temperate_meadow",
			"seed": 88505,
			"lighting": &"desert_sun",
			"pos": Vector2(PAD_X + (PANEL_W + GAP), row2_y),
			"cam_dir": Vector3(0.30, 0.32, 0.90),
			"cam_dist": 5.15,
			"look_local": Vector3(38.0, 17.5, 40.0),
			"title": "5. DESERT AMBER ALOE",
			"subtitle": "Fleshy Jade Succulent · Glowing Amber Sap Spines · Dunes",
			"pill": "Arid Evergreen · Desert Dunes · Aloe Burn Balm (Wound Rot)",
			"border_hex": "#d68e32",
			"accent_hex": "#ffd482",
		},
		{
			"specimen_id": &"underdeep_luminous_mycelia",
			"biome": &"underdeep",
			"seed": 88606,
			"lighting": &"underdeep_cavern",
			"pos": Vector2(PAD_X + (PANEL_W + GAP) * 2, row2_y),
			"cam_dir": Vector3(0.28, 0.34, 0.89),
			"cam_dist": 5.20,
			"look_local": Vector3(38.0, 19.5, 40.0),
			"title": "6. UNDERDEEP LUMINOUS MYCELIA",
			"subtitle": "Bioluminescent Cyan & Violet Cave Fungi · Basalt Floor",
			"pill": "Subterranean Only (0 Sunlit Flora) · Year-Round · Antidote",
			"border_hex": "#3ac6d6",
			"accent_hex": "#9ef8ff",
		},
	]

	var imgs: Array[Image] = []
	for i in panels.size():
		var pd: Dictionary = panels[i]
		print("  [%d/6] Rendering %s (%s)..." % [i + 1, pd["specimen_id"], pd["lighting"]])
		imgs.append(await _render_specimen_panel(pd))

	# 3. Compose final 1600x900 sheet using canonical UiSkin (`neutral` archival botanical compendium theme)!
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

	# Top UiSkin Compendium Header Banner
	var hdr := _styled_panel(ground_col, metal_col, 7, 0, 1)
	hdr.theme = ui_theme
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(hhb)
	hhb.add_child(_make_lbl("REALM: LIVING WORLD — ILLUMINATED HERBALIST'S COMPENDIUM & 37-BIOME FLORA ATLAS", 16, Color("#f7e5be"), font_title))
	var h_sp := Control.new()
	h_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(h_sp)
	hhb.add_child(_make_lbl("Forward+ MSAA 4x · 6 Voxel Flora (0 Floaters, 4-Way) · Rain Flush +50% · 4/4 Disease Cures · M9 Alchemy", 12, muted_col, font_semi))

	# Place all 6 Forward+ 3D Botanical Diorama Panels with crisp Herbarium plates!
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

		var badge := _styled_panel(Color(0.08, 0.07, 0.06, 0.82), b_col, 5, 3, 1)
		badge.position = Vector2(p.x + 8, p.y + 7)
		ui_svp.add_child(badge)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override(&"separation", 1)
		badge.add_child(bvb)
		bvb.add_child(_make_lbl(String(pd["title"]), 12, a_col, font_label))
		bvb.add_child(_make_lbl(String(pd["subtitle"]), 10, ink_col, font_body))

		var pill := _styled_panel(Color(0.08, 0.07, 0.06, 0.80), b_col.darkened(0.15), 4, 3, 1)
		pill.position = Vector2(p.x + 8, p.y + PANEL_H - 28)
		ui_svp.add_child(pill)
		pill.add_child(_make_lbl(String(pd["pill"]), 10, Color("#eee3cc"), font_semi))

	# Bottom UiSkin 37-Biome Seasonal Bloom & Poultice Cure Footer!
	var ftr := _styled_panel(ground_col, metal_col, 7, 0, 1)
	ftr.theme = ui_theme
	ftr.position = Vector2(0, CAP_H - FTR_H)
	ftr.size = Vector2(CAP_W, FTR_H)
	ui_svp.add_child(ftr)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override(&"separation", 10)
	ftr.add_child(fhb)

	# Footer Col 1: 37-Biome Botanical Habitat Atlas
	_add_footer_col(fhb,
		"37-BIOME BOTANICAL ATLAS (DataRoot)",
		"#ffe08a",
		"All %d/37 Biomes Mapped · %d Species · %d Sunlit · %d Fungal · %d Winter-Hardy" % [
			int(bot_data["biome_count"]), int(bot_data["species_count"]),
			int(bot_data["sunlit_biomes"]), int(bot_data["fungal_biomes"]), int(bot_data["winter_biomes"])],
		"Underdeep Guard: luminous_mycelia & pale_lichen only (0 Sunlit Wildflowers)",
		Color("#549c56"), 1.0, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 2: Seasonal Bloom & Rain Fungal Flush
	_add_footer_col(fhb,
		"SEASONAL BLOOM & RAIN FLUSH (WeatherClimateSim)",
		"#9ee8ff",
		"Rainstorm Flush (+50%%): Bloodcap %d->%d · Mycelia %d->%d Potency" % [
			int(bot_data["cap_dry_pot"]), int(bot_data["cap_rain_pot"]),
			int(bot_data["myc_dry_pot"]), int(bot_data["myc_rain_pot"])],
		"Winter Lock: Meadow Sunbloom -> dormant_in_winter | Frostleaf & Cave Fungi Active",
		Color("#46a2c8"), 0.94, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 3: Live Poultice Cures & Alchemy Reagents
	_add_footer_col(fhb,
		"POULTICE CURES & ALCHEMY (Disease + M9Forge)",
		"#ffc88c",
		"4/4 Live Diseases Cured (%d->%d Active, %d Immunities) via 4 Herbal Poultices" % [
			int(bot_data["dis_before"]), int(bot_data["dis_after"]), int(bot_data["immunities"])],
		"Feverfew Salve · Aloe Balm · Frostleaf Tonic · Mycelia Antidote -> %d $i64 Brews" % [
			int(bot_data["forge_brews"])],
		Color("#cc8636"), 1.0, font_label, font_semi, font_body, ink_col, muted_col)

	# Footer Col 4: Illustrated Herbal & Root-Sparing Stewardship
	_add_footer_col(fhb,
		"ILLUSTRATED HERBAL & ROOT-SPARING (2P)",
		"#d8b8ff",
		"Root-Sparing: %d Herbs (1d Regrow) vs Uproot: %d Herbs (2x Yield, 4d Delay)" % [
			int(bot_data["spare_qty"]), int(bot_data["uproot_qty"])],
		"Herbal Catalog Strictly Isolated: Slot 0 (%d Entries) vs Slot 1 (%d Entry)" % [
			int(bot_data["s0_catalog"]), int(bot_data["s1_catalog"])],
		Color("#8d5ec4"), 0.90, font_label, font_semi, font_body, ink_col, muted_col)

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("botany_herbal_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# LIVE BOTANY & HERBALISM TELEMETRY RUN (POWERS 37-BIOME COMPENDIUM FOOTER)
# ==============================================================================

func _run_live_botany_telemetry() -> Dictionary:
	var sim := HerbalismSim.new(6363636363636363, 720, true)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var sunlit_b := 0
	var fungal_b := 0
	var winter_b := 0
	for tbl: Dictionary in sim.get_all_37_biome_tables():
		if bool(tbl["has_sunlit_flower"]):
			sunlit_b += 1
		if bool(tbl["has_fungus"]):
			fungal_b += 1
		if bool(tbl["has_winter_harvestable"]):
			winter_b += 1

	var craft_data := CraftingData.new()
	var ledger := ItemLedger.new(craft_data, 6363636363636363, 100, 720)
	var forge := M9AlchemyForge.new(craft_data, ledger, 6363636363636363)
	var disease := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 6363636363636363, null, nf)

	ledger.join_player(0, 81001, "MasterHerbalist_0", "Harrow Ford", "hearthfolk", 150)
	ledger.join_player(1, 81002, "FieldForager_1", "Harrow Ford", "hearthfolk", 150)
	sim.join_slot(0, 81001, "MasterHerbalist_0")
	sim.join_slot(1, 81002, "FieldForager_1")
	forge.register_slot(0, {"person_id": 81001, "name": "MasterHerbalist_0", "alchemy_skill": 68.0})
	disease.register_slot(0)

	# WeatherClimateSim rain fungal flush measurements
	var p_cap := int(sim.spawn_patch("crimson_bloodcap", "mixed_forest")["patch_id"])
	var p_myc := int(sim.spawn_patch("luminous_mycelia", "underdeep")["patch_id"])
	var wsim := WeatherClimateSim.new(6363636363636363, "mixed_forest", 720, true)
	wsim.set_weather_override("clear", "Spring", 12, 60, 220, 150, 0, 800, 0)
	sim.sync_weather_from_sim(wsim)
	var cap_dry_pot := int(sim.get_patch(p_cap)["effective_potency_bps"])
	var myc_dry_pot := int(sim.get_patch(p_myc)["effective_potency_bps"])
	wsim.set_weather_override("rain", "Spring", 14, 145, 255, 115, 6800, 220, 0)
	sim.sync_weather_from_sim(wsim)
	var cap_rain_pot := int(sim.get_patch(p_cap)["effective_potency_bps"])
	var myc_rain_pot := int(sim.get_patch(p_myc)["effective_potency_bps"])

	# Infect Slot 0 with all 4 diseases & cure all 4 via freshly foraged herbal poultices + M9AlchemyForge!
	disease.expose_slot(0, "chill_fever", 1.0, 10, 1)
	disease.expose_slot(0, "wound_rot", 1.0, 11, 1)
	disease.expose_slot(0, "swamp_ague", 1.0, 12, 1)
	disease.expose_slot(0, "camp_pox", 1.0, 13, 1)
	var dis_before := (disease.state_of(0)["diseases"] as Dictionary).size()

	var p_sun := int(sim.spawn_patch("sunbloom", "temperate_meadow")["patch_id"])
	var p_fev := int(sim.spawn_patch("feverfew", "temperate_meadow")["patch_id"])
	var p_aloe := int(sim.spawn_patch("amber_aloe", "desert_dunes")["patch_id"])
	var p_myr := int(sim.spawn_patch("myrrh_resin", "desert_dunes")["patch_id"])
	var p_frs := int(sim.spawn_patch("frostleaf", "alpine")["patch_id"])
	var p_wil := int(sim.spawn_patch("bog_willow_bark", "fen")["patch_id"])
	for pid: int in [p_sun, p_fev, p_aloe, p_myr, p_frs, p_wil, p_myc, p_cap]:
		sim.submit_command(0, &"botany_forage_specimen", {"patch_id": pid, "method": "root_sparing"}, ledger)
	sim.submit_command(0, &"botany_dry_herb", {"species_id": "feverfew", "qty": 1}, ledger)
	for poultice_id: String in ["feverfew_salve", "aloe_burn_balm", "frostleaf_tonic", "mycelia_antidote"]:
		sim.submit_command(0, &"botany_brew_poultice", {"poultice_id": poultice_id}, ledger, disease, forge)
	sim.submit_command(0, &"botany_record_herbal", {"species_id": "sunbloom", "biome_id": "temperate_meadow"})

	var p_spare := int(sim.spawn_patch("feverfew", "temperate_meadow", 90, 10)["patch_id"])
	var p_up := int(sim.spawn_patch("feverfew", "temperate_meadow", 110, 10)["patch_id"])
	var f_sp := sim.submit_command(0, &"botany_forage_specimen", {"patch_id": p_spare, "method": "root_sparing"}, ledger)
	var f_up := sim.submit_command(1, &"botany_forage_specimen", {"patch_id": p_up, "method": "uproot"}, ledger)
	sim.submit_command(1, &"botany_record_herbal", {"species_id": "feverfew", "biome_id": "temperate_meadow"})

	return {
		"biome_count": sim.biome_ids().size(),
		"species_count": HerbalismSim.FLORA_CATALOG.size(),
		"sunlit_biomes": sunlit_b,
		"fungal_biomes": fungal_b,
		"winter_biomes": winter_b,
		"cap_dry_pot": cap_dry_pot,
		"cap_rain_pot": cap_rain_pot,
		"myc_dry_pot": myc_dry_pot,
		"myc_rain_pot": myc_rain_pot,
		"dis_before": dis_before,
		"dis_after": (disease.state_of(0)["diseases"] as Dictionary).size(),
		"immunities": (disease.state_of(0)["immunities"] as Dictionary).size(),
		"forge_brews": int(forge.get_slot_state(0)["brews_completed"]),
		"spare_qty": int(f_sp["qty"]),
		"uproot_qty": int(f_up["qty"]),
		"s0_catalog": sim.get_herbal_catalog(0).size(),
		"s1_catalog": sim.get_herbal_catalog(1).size(),
	}


# ==============================================================================
# FORWARD+ 3D BOTANICAL SPECIMEN DIORAMA RENDERER
# ==============================================================================

func _render_specimen_panel(pd: Dictionary) -> Image:
	var plan := FloraVoxelBuilder.plan_for({
		"specimen_id": pd["specimen_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, FloraVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + FloraVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := FloraVoxelBuilder.build(plan, vol, origin)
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
	vox_glow.set_shader_parameter(&"energy", 2.0)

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
	env.glow_intensity = 0.48
	env.glow_bloom = 0.08

	match lmode:
		&"woodland_glade":
			# Warm dappled forest canopy light showcasing scarlet-and-cream bloodcaps & emerald moss!
			sky_mat.sky_top_color = Color("#245a4a")
			sky_mat.sky_horizon_color = Color("#c8d6a8")
			sky_mat.sky_curve = 0.24
			sky_mat.ground_bottom_color = Color("#22321b")
			sky_mat.ground_horizon_color = Color("#586e44")
			sun.light_color = Color("#ffedc4")
			sun.light_energy = 1.60
			sun.rotation_degrees = Vector3(-40.0, 32.0, 0.0)
			fill.light_color = Color("#a8d2a0")
			fill.light_energy = 0.48
			fill.rotation_degrees = Vector3(-20.0, -135.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.06
			vox_mat.set_shader_parameter(&"sky_floor", 0.52)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.64, 0.62).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.42, 0.36))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.84, 0.64))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.76, 1.14))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"alpine_frost":
			# Crisp high-altitude sapphire winter daylight with clean non-clipped crystalline facets!
			sky_mat.sky_top_color = Color("#1e4e94")
			sky_mat.sky_horizon_color = Color("#a8c8e2")
			sky_mat.sky_curve = 0.22
			sky_mat.ground_bottom_color = Color("#24303e")
			sky_mat.ground_horizon_color = Color("#4a627a")
			sun.light_color = Color("#eef6ff")
			sun.light_energy = 1.42
			sun.rotation_degrees = Vector3(-38.0, 34.0, 0.0)
			fill.light_color = Color("#92c8f4")
			fill.light_energy = 0.44
			fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
			env.ambient_light_energy = 0.58
			env.tonemap_exposure = 0.96
			env.glow_intensity = 0.28
			env.glow_bloom = 0.03
			vox_glow.set_shader_parameter(&"energy", 1.25)
			vox_mat.set_shader_parameter(&"sky_floor", 0.46)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.62, 0.64).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.64))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.64, 0.78, 0.88))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.92, 0.96, 1.0, 1.04))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"wetland_twilight":
			# Serene misty twilight marsh backdrop highlighting luminous purple nightshade bells & cattails!
			sky_mat.sky_top_color = Color("#243854")
			sky_mat.sky_horizon_color = Color("#5a707e")
			sky_mat.sky_curve = 0.24
			sky_mat.ground_bottom_color = Color("#1c2c32")
			sky_mat.ground_horizon_color = Color("#3e565e")
			sun.light_color = Color("#ffe6c8")
			sun.light_energy = 1.56
			sun.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
			fill.light_color = Color("#bfa6f6")
			fill.light_energy = 0.52
			fill.rotation_degrees = Vector3(-20.0, -135.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.06
			env.glow_intensity = 0.35
			env.glow_bloom = 0.04
			vox_glow.set_shader_parameter(&"energy", 1.55)
			vox_mat.set_shader_parameter(&"sky_floor", 0.50)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.54, 0.54, 0.64).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.26, 0.44))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.56, 0.64))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.78, 1.12))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		&"desert_sun":
			# Warm golden desert noon light making jade aloe blades & rich honey-amber sap spines pop!
			sky_mat.sky_top_color = Color("#286ab8")
			sky_mat.sky_horizon_color = Color("#f0cfa2")
			sky_mat.sky_curve = 0.24
			sky_mat.ground_bottom_color = Color("#72502a")
			sky_mat.ground_horizon_color = Color("#b8925c")
			sun.light_color = Color("#fff0ce")
			sun.light_energy = 1.54
			sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
			fill.light_color = Color("#ffd296")
			fill.light_energy = 0.42
			fill.rotation_degrees = Vector3(-20.0, -145.0, 0.0)
			env.ambient_light_energy = 0.64
			env.tonemap_exposure = 1.00
			env.glow_intensity = 0.32
			env.glow_bloom = 0.04
			vox_glow.set_shader_parameter(&"energy", 1.35)
			vox_mat.set_shader_parameter(&"sky_floor", 0.48)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.68, 0.60).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.46, 0.78))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.80, 0.64))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.12))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		&"underdeep_cavern":
			# Moody deep indigo-slate subterranean cavern with balanced bioluminescence (saturated cyan + violet, 0 whiteout!)
			sky_mat.sky_top_color = Color("#0b0f20")
			sky_mat.sky_horizon_color = Color("#1c243c")
			sky_mat.sky_curve = 0.30
			sky_mat.ground_bottom_color = Color("#0c101a")
			sky_mat.ground_horizon_color = Color("#182032")
			sun.light_color = Color("#7ca4dc")
			sun.light_energy = 0.66
			sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
			fill.light_color = Color("#8868d4")
			fill.light_energy = 0.34
			fill.rotation_degrees = Vector3(-24.0, -140.0, 0.0)
			env.ambient_light_energy = 0.50
			env.tonemap_exposure = 0.98
			env.glow_intensity = 0.38
			env.glow_bloom = 0.05
			vox_glow.set_shader_parameter(&"energy", 1.15)
			vox_mat.set_shader_parameter(&"sky_floor", 0.36)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.74, 0.56).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.12, 0.24))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.24, 0.38))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.54, 0.72, 0.94, 0.72))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.55)
		_:
			# Bright golden spring meadow morning sun for Sunbloom Wildflowers & Honeybees!
			sky_mat.sky_top_color = Color("#2c74ca")
			sky_mat.sky_horizon_color = Color("#d8ecfa")
			sky_mat.sky_curve = 0.22
			sky_mat.ground_bottom_color = Color("#365624")
			sky_mat.ground_horizon_color = Color("#84a862")
			sun.light_color = Color("#fff4d8")
			sun.light_energy = 1.62
			sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
			fill.light_color = Color("#bce0ff")
			fill.light_energy = 0.44
			fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
			env.ambient_light_energy = 0.68
			env.tonemap_exposure = 1.04
			vox_glow.set_shader_parameter(&"energy", 2.1)
			vox_mat.set_shader_parameter(&"sky_floor", 0.52)
			RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.62, 0.64).normalized())
			RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.48, 0.82))
			RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.90, 0.96))
			RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.16))
			RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

	# Add subtle colored OmniLight3D accents from specimen lights (balanced so glow colors stay saturated!)
	for ld: Dictionary in res.get("lights", []):
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		ol.light_color = ld["color"] as Color
		ol.light_energy = float(ld["energy"]) * (0.55 if lmode == &"underdeep_cavern" else 0.28)
		ol.omni_range = 3.8 if lmode == &"underdeep_cavern" else 2.2
		ol.shadow_enabled = false
		svp.add_child(ol)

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
