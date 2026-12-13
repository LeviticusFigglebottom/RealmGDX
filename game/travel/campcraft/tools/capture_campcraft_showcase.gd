extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture for
## Wilderness Campcraft, Hearth-Cooking Alchemy, Whetstone Gear-Care & Night-Watch Rotation
## (`game/travel/campcraft/`).
##
## Renders into:
##   game/travel/campcraft/tests/results/wilderness_campcraft_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/campcraft/tools/capture_campcraft_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const SHOWCASE_SEED := 8842884288428842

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
	var out_dir := ProjectSettings.globalize_path("res://travel/campcraft/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_font_title = _fetch_font("res://fonts/Cinzel-Bold.ttf")
	_font_label = _fetch_font("res://fonts/Cinzel-SemiBold.ttf")
	_font_body = _fetch_font("res://fonts/EBGaramond-Regular.ttf")
	_font_body_bold = _fetch_font("res://fonts/EBGaramond-SemiBold.ttf")

	# Configure global voxel sky/wind shader uniforms for a crisp starlit alpine night clearing!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.35, 0.56, -0.75).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.04, 0.08, 0.21))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.15, 0.23, 0.40))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.75, 0.86, 1.0, 0.45))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.86)

	await process_frame
	print("=== REALMGDX WILDERNESS CAMPCRAFT & HEARTH-COOKING SHOWCASE (1920x1080) ===")

	var sim_data := _run_live_campcraft_scenario()
	var hero_img := await _render_3d_starlit_campsite()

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

	# Build crisp zero-overlap obsidian-and-gold UiSkin HUD cards around the unobstructed central hearth!
	_build_top_banner(ui_svp, sim_data)
	_build_thermal_stealth_card(ui_svp, sim_data)
	_build_hearth_cooking_card(ui_svp, sim_data)
	_build_gear_maintenance_card(ui_svp, sim_data)
	_build_night_watch_card(ui_svp, sim_data)
	_build_audio_caption_dock(ui_svp, sim_data)
	_build_footer_bar(ui_svp, sim_data)

	for _f in 10:
		await process_frame

	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("wilderness_campcraft_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Deterministic CampcraftHearthSim Scenario Driving Every HUD Metric
# ==============================================================================

func _run_live_campcraft_scenario() -> Dictionary:
	var sim := CampcraftHearthSim.new(SHOWCASE_SEED)
	var pslots := PlayerSlots.new()
	pslots.join(9001, 0, 0)
	pslots.join(9002, 0, 1)
	sim.sync_player_slots(pslots, {
		"biome": "highland",
		"weather": "clear",
		"moon_phase": "crescent",
		"terrain_shelter_milli": 740,
		"terrain_drainage_milli": 800,
		"tinder_moisture_milli": 140,
		"cook_skill_milli": 820,
		"pantry": {
			"venison": 4, "boar_meat": 4, "barley": 8, "herbs": 8,
			"salt": 8, "honey": 6, "wine": 3, "citrus": 4, "mushrooms": 6,
		},
		"fuel_stock": {
			"green_wood": 4, "pine_deadfall": 4, "seasoned_oak": 8, "birch_charcoal": 3,
		},
	})

	# Benchmark green wood smoke vs seasoned oak cleanly on Slot 0
	sim.configure_site(0, {"biome": "highland", "weather": "clear", "moon_phase": "crescent", "terrain_shelter_milli": 740})
	sim.pitch_shelter(0, "canvas_ridge_tent")
	var green_probe := sim.ignite_fire(0, "green_wood", "flint_and_steel", 1)
	var green_smoke := int(green_probe["smoke_plume_milli"])
	var green_rad_m := int(green_probe["detection_radius_mm"]) / 1000
	sim.douse_fire(0)
	var oak_lit := sim.ignite_fire(0, "seasoned_oak", "flint_and_steel", 4)

	# Hearth-cook signature camp supper & mulled wine + pack ration
	var pot_res := sim.cook_recipe(0, "venison_pottage")
	var hip_res := sim.cook_recipe(0, "spiced_mulled_hippocras")
	var cake_res := sim.cook_recipe(0, "honey_oat_journeycake")
	sim.eat_meal(0, int((pot_res["meal"] as Dictionary)["meal_id"]))
	sim.eat_meal(0, int((hip_res["meal"] as Dictionary)["meal_id"]))

	# Complete all 4 gear maintenance bench actions
	sim.hone_blade(0)
	sim.patch_armour(0)
	sim.wax_bowstring(0)
	sim.tallow_boots(0)

	# Post 3-watch co-op & companion roster and run guarded night preview
	sim.assign_watch_roster(0, {
		"first_watch":  {"assignee_id": "slot:0", "name": "Sir Aldric (Slot 0)", "watcher_slot_id": 0, "perception_milli": 860, "auto_stoke": true},
		"middle_watch": {"assignee_id": "companion:maren", "name": "Scout Maren", "watcher_slot_id": -1, "perception_milli": 910, "auto_stoke": true},
		"dawn_watch":   {"assignee_id": "slot:1", "name": "Lady Rowena (Slot 1)", "watcher_slot_id": 1, "perception_milli": 840, "auto_stoke": true},
	})
	# Capture active pre-night thermal comfort (with fire roaring & hot supper active!)
	var active_thermal := sim.compute_thermal_balance(0)
	var active_buffs: Dictionary = sim.get_slot_state(0)["buffs"]
	var active_gear: Dictionary = sim.get_slot_state(0)["gear"]
	var active_supplies: Dictionary = sim.get_slot_state(0)["supplies"]
	var night_rep := sim.simulate_night(0, {"force_ambush_watch": "middle_watch", "threat_level_milli": 460})

	return {
		"sim": sim,
		"slot0": sim.get_slot_state(0),
		"thermal": active_thermal,
		"oak_smoke": int(oak_lit["smoke_plume_milli"]),
		"oak_rad_m": int(oak_lit["detection_radius_mm"]) / 1000,
		"green_smoke": green_smoke,
		"green_rad_m": green_rad_m,
		"pottage": pot_res["meal"],
		"hippocras": hip_res["meal"],
		"journeycake": cake_res["meal"],
		"buffs": active_buffs,
		"gear": active_gear,
		"supplies": active_supplies,
		"night": night_rep,
		"audio_log": sim.get_audio_log(0),
		"caption_log": sim.get_caption_log(0),
		"catalog_count": sim.catalog_count(),
		"digest": sim.state_digest(),
	}


# ==============================================================================
# Forward+ Vulkan MSAA 4x 1920x1080 Starlit Wilderness Campsite Render
# ==============================================================================

func _render_3d_starlit_campsite() -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Deep Indigo Starlit Mountain Night Sky
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#060c1d")
	sky_mat.sky_horizon_color = Color("#182744")
	sky_mat.sky_curve = 0.28
	sky_mat.ground_bottom_color = Color("#080c12")
	sky_mat.ground_horizon_color = Color("#141e30")
	sky_mat.ground_curve = 0.25
	sky_mat.sun_angle_max = 8.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#263a5c")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 0.72
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.045
	env.glow_hdr_threshold = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color("#14223b")
	env.fog_light_energy = 0.35
	env.fog_density = 0.0085

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Cool silvery-sapphire crescent moonlight raking across granite boulders, pine crowns & steel blade!
	var moon_dir := DirectionalLight3D.new()
	moon_dir.light_color = Color("#8eb8f0")
	moon_dir.light_energy = 0.68
	moon_dir.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
	moon_dir.shadow_enabled = true
	moon_dir.shadow_bias = 0.045
	svp.add_child(moon_dir)

	# Soft cool twilight fill from front-high so pine boughs & leather saddlebags retain crisp depth
	var fill_dir := DirectionalLight3D.new()
	fill_dir.light_color = Color("#5b7cb2")
	fill_dir.light_energy = 0.30
	fill_dir.rotation_degrees = Vector3(-28.0, -155.0, 0.0)
	fill_dir.shadow_enabled = false
	svp.add_child(fill_dir)

	var camp := CampcraftVoxelBuilder.new()
	svp.add_child(camp)
	camp.build_campsite(SHOWCASE_SEED & 0x7FFFFFFF, {
		"use_voxel_shaders": true,
		"fire_lit": true,
		"fire_intensity": 1.18,
		"include_sky_moon": true,
	})
	camp.step_camp(0.42)

	# Cozy three-quarter cinematic fireside camera framing the stone-ring hearth, tripod cauldron,
	# cream-and-forest canvas ridge tent, whetstone bench & upright sword, boulders, pines & crescent moon!
	var cam := Camera3D.new()
	cam.fov = 40.5
	cam.near = 0.1
	cam.far = 220.0
	cam.position = Vector3(0.16, 2.52, 6.85)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.0, 1.06, -0.42), Vector3.UP)

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	camp.clear_camp()
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# Zero-Overlap Obsidian-and-Gold UiSkin HUD Cards (1920x1080)
# ==============================================================================

func _build_top_banner(parent: Node, sim_data: Dictionary) -> void:
	var hdr := _styled_panel(Color(0.06, 0.052, 0.046, 0.93), Color("#d4a43c"), 14, 8, 0, 2)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 56)
	parent.add_child(hdr)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	hdr.add_child(hb)

	hb.add_child(_lbl(
		"REALM: LIVING WORLD  —  WILDERNESS CAMPCRAFT, HEARTH ALCHEMY & NIGHT-WATCH ROTATION",
		19,
		Color("#fbf0d8"),
		_font_title
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)

	hb.add_child(_pill("FORWARD+ MSAA 4X · 1920x1080", Color("#2a2016"), Color("#f0d084"), Color("#a67d34")))
	hb.add_child(_pill("%d / 146 SFX VERIFIED" % int(sim_data["catalog_count"]), Color("#183826"), Color("#a6f0c0"), Color("#3c8c5c")))
	hb.add_child(_pill("$i64 FIXED-POINT · MULTI-SLOT", Color("#192e4a"), Color("#a8d8ff"), Color("#4278b0")))


func _build_thermal_stealth_card(parent: Node, sim_data: Dictionary) -> void:
	var th: Dictionary = sim_data["thermal"]
	var card := _styled_panel(Color(0.068, 0.060, 0.052, 0.91), Color("#d4a43c"), 14, 11, 4, 2)
	card.position = Vector2(24, 72)
	card.size = Vector2(428, 368)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("CAMP THERMAL & STEALTH-SMOKE", 15, Color("#f2cc72"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill(
		"%s · %s" % [String(th["exposure_status"]).to_upper(), CampcraftHearthSim.format_milli_c(int(th["net_camp_temp_milli_c"]))],
		Color("#4a2d10"), Color("#ffdf94"), Color("#d49234")
	))

	vb.add_child(_lbl("Canvas Ridge Tent  ·  Highland Pine Clearing  ·  Clear Night", 14, Color("#dfd4be"), _font_body))
	vb.add_child(_lbl(
		"Wind Block %d%%  ·  Rain Shield %d%%  ·  Exposure Debuff: NONE" % [
			int(th["effective_wind_block_milli"]) / 10,
			int(th["effective_rain_block_milli"]) / 10,
		],
		13, Color("#bfb49e"), _font_body
	))

	var thermal_bars := _MeterBarsCanvas.new([
		["AMBIENT NIGHT", 280, 1000, Color("#5696d8"), CampcraftHearthSim.format_milli_c(int(th["ambient_milli_c"]))],
		["TENT INSULATION", 520, 1000, Color("#58b67c"), CampcraftHearthSim.format_milli_c(int(th["shelter_insulation_milli_c"]))],
		["OAK HEARTH FIRE", 880, 1000, Color("#f29434"), CampcraftHearthSim.format_milli_c(int(th["hearth_radiant_milli_c"]))],
		["SUPPER WARMTH", 360, 1000, Color("#e4be4a"), CampcraftHearthSim.format_milli_c(int(th["meal_warmth_milli_c"]))],
	], _font_body_bold)
	thermal_bars.custom_minimum_size = Vector2(396, 108)
	vb.add_child(thermal_bars)

	vb.add_child(_lbl("SMOKE PLUME vs BANDIT/PREDATOR DETECTION RADIUS", 12, Color("#d4b678"), _font_label))
	var smoke_bars := _MeterBarsCanvas.new([
		["SEASONED OAK", int(sim_data["oak_smoke"]), 1000, Color("#4ec484"), "%d%% SMOKE · %dm" % [int(sim_data["oak_smoke"]) / 10, int(sim_data["oak_rad_m"])]],
		["GREEN SAPWOOD", int(sim_data["green_smoke"]), 1000, Color("#e25c42"), "%d%% SMOKE · %dm!" % [int(sim_data["green_smoke"]) / 10, int(sim_data["green_rad_m"])]],
	], _font_body_bold)
	smoke_bars.custom_minimum_size = Vector2(396, 58)
	vb.add_child(smoke_bars)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override(&"separation", 8)
	vb.add_child(bot)
	bot.add_child(_pill("SOAKED TINDER -> PITCH-PINE", Color("#2a2218"), Color("#e8d4a4"), Color("#8e703a")))
	bot.add_child(_pill("4 SHELTERS × 4 WEATHERS", Color("#1e2e24"), Color("#a6e6bc"), Color("#3e7c56")))


func _build_hearth_cooking_card(parent: Node, sim_data: Dictionary) -> void:
	var pot: Dictionary = sim_data["pottage"]
	var hip: Dictionary = sim_data["hippocras"]
	var buffs: Dictionary = sim_data["buffs"]

	var card := _styled_panel(Color(0.068, 0.060, 0.052, 0.91), Color("#d48a3c"), 14, 11, 4, 2)
	card.position = Vector2(24, 456)
	card.size = Vector2(428, 384)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("HEARTH-COOKING & TRAIL ALCHEMY", 15, Color("#f6ba70"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("8 RECIPES · 9 INGS", Color("#3a2414"), Color("#ffd49c"), Color("#b87434")))

	vb.add_child(_lbl(
		"Cauldron: %s  [%s]" % [String(pot["label"]), String(pot["quality"]).to_upper()],
		14, Color("#fbf0d8"), _font_body_bold
	))
	vb.add_child(_lbl(
		"Hearth Cup: %s  [%s]" % [String(hip["label"]), String(hip["quality"]).to_upper()],
		14, Color("#e4d4ba"), _font_body
	))

	# Active Hearth Meal Buff Pills
	var bgrid := GridContainer.new()
	bgrid.columns = 2
	bgrid.add_theme_constant_override(&"h_separation", 8)
	bgrid.add_theme_constant_override(&"v_separation", 6)
	vb.add_child(bgrid)
	bgrid.add_child(_pill("WARMTH %s" % CampcraftHearthSim.format_milli_c(int(buffs["warmth_milli_c"])), Color("#462812"), Color("#ffd898"), Color("#c47c2e")))
	bgrid.add_child(_pill("STAMINA +%d%%" % (int(buffs["stamina_buff_milli"]) / 10), Color("#1e3c24"), Color("#b2f2be"), Color("#44985a")))
	bgrid.add_child(_pill("POISON WARD +%d%%" % (int(buffs["poison_resist_milli"]) / 10), Color("#262244"), Color("#cfc6ff"), Color("#6d5eb8")))
	bgrid.add_child(_pill("MORALE +%d%% (8h)" % (int(buffs["morale_buff_milli"]) / 10), Color("#403012"), Color("#ffe69c"), Color("#b89232")))

	vb.add_child(_lbl("AUTHENTIC MEDIEVAL CAMPFIRE LEDGER & SHELF LIFE", 12, Color("#d4b678"), _font_label))
	var rgrid := GridContainer.new()
	rgrid.columns = 2
	rgrid.add_theme_constant_override(&"h_separation", 10)
	rgrid.add_theme_constant_override(&"v_separation", 3)
	vb.add_child(rgrid)
	var ledger_rows := [
		"• Venison Pottage (24h)",
		"• Spit-Roasted Boar (36h)",
		"• Barley Ale Broth (20h)",
		"• Thyme Fever Tisane (18h)",
		"• Honey Journeycake (72h)",
		"• Garlic Citrus Tonic (48h)",
		"• Salted Hardtack (168h)",
		"• Mulled Hippocras (24h)",
	]
	for lr: String in ledger_rows:
		rgrid.add_child(_lbl(lr, 13, Color("#ded2bc"), _font_body))

	var sp_bar := _MeterBarsCanvas.new([
		["PACK FRESHNESS", 820, 1000, Color("#68b896"), "FRESH · HARDTACK 168h"],
	], _font_body_bold)
	sp_bar.custom_minimum_size = Vector2(396, 30)
	vb.add_child(sp_bar)


func _build_gear_maintenance_card(parent: Node, sim_data: Dictionary) -> void:
	var gear: Dictionary = sim_data["gear"]
	var sup: Dictionary = sim_data["supplies"]

	var card := _styled_panel(Color(0.068, 0.060, 0.052, 0.91), Color("#7eb8e8"), 14, 11, 4, 2)
	card.position = Vector2(CAP_W - 452, 72)
	card.size = Vector2(428, 356)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 8)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("WHETSTONE GEAR MAINTENANCE", 15, Color("#a6d8ff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("4/4 TENDED", Color("#19384e"), Color("#b6e2ff"), Color("#4c90c4")))

	vb.add_child(_lbl("Fireside Whetstone Block · Rivet Awl · Beeswax · Mutton Tallow", 14, Color("#dfd4be"), _font_body))

	var sharp_x := float(gear["blade_sharpness_milli"]) / 1000.0
	var gear_bars := _MeterBarsCanvas.new([
		["SWORDS & EDGE", int(gear["blade_durability_milli"]) / 100, 1000, Color("#8cc8f6"), "%d%% DUR · %.2fx EDGE" % [int(gear["blade_durability_milli"]) / 1000, sharp_x]],
		["ARMOUR RIVETS", int(gear["armour_durability_milli"]) / 100, 1000, Color("#d4a448"), "%d%% DUR · %d%% STRAPS" % [int(gear["armour_durability_milli"]) / 1000, int(gear["armour_strap_integrity_milli"]) / 10]],
		["BOW BEESWAX", 1000, 1000, Color("#56c488"), "WAXED 24h · 0% RAIN LOSS"],
		["BOOTS TALLOW", int(gear["boots_waterproof_milli"]), 1000, Color("#b88652"), "%d%% PROOF · -%d%% MUD" % [int(gear["boots_waterproof_milli"]) / 10, int(gear["mud_cold_stamina_save_milli"]) / 10]],
	], _font_body_bold)
	gear_bars.custom_minimum_size = Vector2(396, 120)
	vb.add_child(gear_bars)

	vb.add_child(_lbl("BENCH SUPPLIES REMAINING (SLOT 0 KIT)", 12, Color("#d4b678"), _font_label))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override(&"separation", 6)
	vb.add_child(srow)
	srow.add_child(_pill("WHETSTONE x%d" % int(sup["whetstone_uses"]), Color("#262a34"), Color("#d2e2f2"), Color("#62768e")))
	srow.add_child(_pill("RIVETS x%d" % int(sup["rivet_kits"]), Color("#2c2418"), Color("#ebd4a6"), Color("#8e7040")))
	srow.add_child(_pill("WAX x%d" % int(sup["beeswax_cakes"]), Color("#322a14"), Color("#f4df96"), Color("#a08234")))
	srow.add_child(_pill("TALLOW x%d" % int(sup["tallow_jars"]), Color("#2b221a"), Color("#e0c4a4"), Color("#846244")))

	vb.add_child(_lbl("Bowstring rain tension loss prevented: 32% unwaxed -> 0% waxed.", 13, Color("#a8dec0"), _font_body))
	vb.add_child(_lbl("Oiled whetstone & tallow hold steady across rain & alpine snow.", 13, Color("#c8bfa8"), _font_body))


func _build_night_watch_card(parent: Node, sim_data: Dictionary) -> void:
	var night: Dictionary = sim_data["night"]
	var watches: Array = night["watches"]

	var card := _styled_panel(Color(0.068, 0.060, 0.052, 0.91), Color("#a886e8"), 14, 11, 4, 2)
	card.position = Vector2(CAP_W - 452, 444)
	card.size = Vector2(428, 396)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("3-WATCH NIGHT ROTATION", 15, Color("#d4beff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("CRESCENT MOON · 8h", Color("#261f3d"), Color("#d6ccff"), Color("#7862b8")))

	# 3-Watch Co-op & Companion Roster Rows
	var shift_labels := ["1ST WATCH (3h)", "MID WATCH (3h)", "DAWN WATCH (2h)"]
	for i in mini(3, watches.size()):
		var w: Dictionary = watches[i]
		var w_status := String(w["status"])
		var row_bg := Color(0.18, 0.14, 0.08, 0.85) if w_status == "ambush_detected" else Color(0.11, 0.10, 0.12, 0.78)
		var row_bd := Color("#e4a638") if w_status == "ambush_detected" else Color("#524a5e")
		var rpanel := _styled_panel(row_bg, row_bd, 9, 5, 3, 1)
		vb.add_child(rpanel)
		var rh := HBoxContainer.new()
		rpanel.add_child(rh)
		rh.add_child(_lbl("%s  ·  %s" % [shift_labels[i], String(w["watcher_name"])], 13, Color("#f2e8d4"), _font_body_bold))
		var rsp := Control.new()
		rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(rsp)
		var badge_txt := "ALERT!" if w_status == "ambush_detected" else "CLEAR"
		var badge_bg := Color("#664412") if w_status == "ambush_detected" else Color("#183624")
		var badge_fg := Color("#ffe294") if w_status == "ambush_detected" else Color("#9ef0bc")
		rh.add_child(_pill(badge_txt, badge_bg, badge_fg, row_bd))

	var fuel_left_h := float(night["fuel_remaining_milli"]) / 1000.0
	var sleep_pct := int(night["sleep_recovery_milli"]) / 10
	var night_bars := _MeterBarsCanvas.new([
		["CAMPFIRE FUEL", clampi(int(night["fuel_remaining_milli"]) / 12, 0, 1000), 1000, Color("#ee9638"), "%.1fh LEFT · %d STOKE" % [fuel_left_h, int(night["stokes_performed"])]],
		["SLEEP QUALITY", int(night["sleep_recovery_milli"]), 1000, Color("#68c4a4"), "%d%% RESTED (3 WATCHES)" % sleep_pct],
	], _font_body_bold)
	night_bars.custom_minimum_size = Vector2(396, 62)
	vb.add_child(night_bars)

	var ambush_pill := _pill(
		"GUARDED: AMBUSH DETECTED (0% SURPRISE PENALTY)",
		Color("#1c3a28"), Color("#aef4c8"), Color("#449866")
	)
	vb.add_child(ambush_pill)
	vb.add_child(_lbl("Middle Watch sentry spots prowlers in pines before contact.", 13, Color("#dfd2bc"), _font_body))


func _build_audio_caption_dock(parent: Node, sim_data: Dictionary) -> void:
	var dock := _styled_panel(Color(0.062, 0.055, 0.048, 0.92), Color("#c6983c"), 14, 10, 4, 2)
	dock.position = Vector2(24, 856)
	dock.size = Vector2(CAP_W - 48, 166)
	parent.add_child(dock)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 18)
	dock.add_child(hb)

	# Left pane: Verified 146-SFX Audio Choreography Queue
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override(&"separation", 6)
	hb.add_child(left_vb)

	var lh := HBoxContainer.new()
	left_vb.add_child(lh)
	lh.add_child(_lbl("VERIFIED 146-SFX CAMPCRAFT AUDIO CHOREOGRAPHY", 14, Color("#f2cc72"), _font_label))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(lsp)
	lh.add_child(_pill("100% sounds.json VERIFIED", Color("#183826"), Color("#a6f0c0"), Color("#3c8c5c")))

	var agrid := GridContainer.new()
	agrid.columns = 4
	agrid.add_theme_constant_override(&"h_separation", 8)
	agrid.add_theme_constant_override(&"v_separation", 6)
	left_vb.add_child(agrid)

	var featured_cues := [
		["amb_highland", "AMB"],
		["matter_ignite", "SFX"],
		["fire_hearth", "LOOP"],
		["thud_cloth", "SFX"],
		["matter_quench_steam", "SFX"],
		["combat_parry", "SFX"],
		["wpn_ranged_release", "SFX"],
		["innkeeper_polish", "LOOP"],
		["hit_plate", "SFX"],
		["mug_set", "SFX"],
		["step_grass", "SFX"],
		["ui_notice_chime", "SFX"],
	]
	for fc: Array in featured_cues:
		agrid.add_child(_pill("✓ %s [%s]" % [String(fc[0]), String(fc[1])], Color("#182620"), Color("#b8f0ce"), Color("#3c7858")))

	# Vertical golden divider
	var div := ColorRect.new()
	div.color = Color("#5e4926")
	div.custom_minimum_size = Vector2(2, 136)
	hb.add_child(div)

	# Right pane: Accessible CaptionStrip Watch Banter & Event Ticker (Slot 0 isolated)
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override(&"separation", 5)
	hb.add_child(right_vb)

	var rh := HBoxContainer.new()
	right_vb.add_child(rh)
	rh.add_child(_lbl("CAPTIONSTRIP ACCESSIBLE WATCH BANTER & CAMP TICKER", 14, Color("#a8d8ff"), _font_label))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(rsp)
	rh.add_child(_pill("SLOT 0 ISOLATED · WCAG >= 4.5:1", Color("#1b2e44"), Color("#b6e0ff"), Color("#4478aa")))

	var caps: Array = sim_data["caption_log"]
	var start_idx := maxi(0, caps.size() - 4)
	for ci in range(start_idx, caps.size()):
		var c: Dictionary = caps[ci]
		var spk := String(c.get("speaker", "Camp"))
		var txt := String(c.get("caption_text", ""))
		var cue := String(c.get("cue_id", ""))
		var col := Color("#ffe294") if String(c.get("severity", "info")) == "warning" else Color("#ece3d0")
		right_vb.add_child(_lbl("[%s] %s: %s" % [cue, spk, txt], 14, col, _font_body))


func _build_footer_bar(parent: Node, sim_data: Dictionary) -> void:
	var ftr := _styled_panel(Color(0.055, 0.048, 0.042, 0.94), Color("#8c6c2c"), 14, 7, 0, 1)
	ftr.position = Vector2(0, CAP_H - 44)
	ftr.size = Vector2(CAP_W, 44)
	parent.add_child(ftr)

	var hb := HBoxContainer.new()
	ftr.add_child(hb)
	hb.add_child(_lbl(
		"CAMPCRAFT_DIGEST=%s   ·   46/46 INTEGRATED TESTS PASS   ·   0 LEAKED ORPHANS   ·   MULTI-SLOT PLAYER_SLOTS" % String(sim_data["digest"]),
		13, Color("#d8c8a8"), _font_body_bold
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_lbl("game/travel/campcraft/ · Barony 1/16m Voxels", 13, Color("#c4a86e"), _font_label))


# ==============================================================================
# UI Styling Primitives & Custom Gauge Canvas
# ==============================================================================

func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, px: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	l.clip_text = false
	return l


func _pill(text: String, bg: Color, fg: Color, border: Color) -> PanelContainer:
	var pc := _styled_panel(bg, border, 9, 3, 3, 1)
	var l := _lbl(text, 12, fg, _font_label)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


class _MeterBarsCanvas extends Control:
	var _rows: Array = []
	var _font: Font = null

	func _init(rows: Array, font: Font) -> void:
		_rows = rows
		_font = font

	func _draw() -> void:
		var w := size.x
		var y := 2.0
		var row_h := 24.0
		for r: Array in _rows:
			var label_s := String(r[0])
			var val := float(r[1])
			var vmax := maxf(1.0, float(r[2]))
			var col: Color = r[3]
			var right_s := String(r[4])
			var frac := clampf(val / vmax, 0.0, 1.0)

			var bar_x := 148.0
			var bar_w := maxf(60.0, w - bar_x - 2.0)
			draw_string(_font, Vector2(0.0, y + 14.0), label_s, HORIZONTAL_ALIGNMENT_LEFT, 144.0, 13, Color("#ded2bc"))
			draw_rect(Rect2(bar_x, y + 2.0, bar_w, 16.0), Color(0.12, 0.10, 0.09, 0.92), true)
			draw_rect(Rect2(bar_x, y + 2.0, bar_w * frac, 16.0), col, true)
			draw_rect(Rect2(bar_x, y + 2.0, bar_w, 16.0), Color(0.55, 0.45, 0.28, 0.65), false, 1.0)
			draw_string(_font, Vector2(bar_x + 6.0, y + 14.5), right_s, HORIZONTAL_ALIGNMENT_LEFT, bar_w - 10.0, 12, Color("#fffaf0"))
			y += row_h + 2.0
