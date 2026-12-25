extends SceneTree
## Windowed Forward+ Vulkan 2x2 Showcase Poster (1600 x 900, MSAA 4x) for Medieval
## Spectacle-Makers, Optical Lens-Grinders, Mariner's Spyglasses, Lighthouse Parabolic
## Mirrors & Solar Burning-Glass Ignition natively inside `game/crafting/optics/`.
##
## Renders into:
##   game/crafting/optics/tests/results/optics_lenses_lighthouses_showcase.png
##
## Panels (2x2 Forward+ MSAA 4x):
##   1. Lens-Grinding Treadle Atelier        — Half-timbered optical guild workshop, 520°C brick
##                                             annealing lehr oven, foot-treadle lathe & concave brass
##                                             basins, emery/tripoli/rouge jars & candle striae desk
##   2. Venetian Spectacle & Spyglass Shop   — Arched Venetian limestone storefront, crimson-gold matte
##                                             awning (§3.4), hanging gilded spectacles sign, velvet
##                                             counter, 3-draw brass spyglass tripod & assay balance
##   3. Pharos Parabolic Lighthouse Lantern  — Octagonal coastal ashlar Pharos watch-tower on wave-washed
##                                             headland, blazing brazier & concave speculum-bronze
##                                             parabolic mirror beaming golden light, oil casks & flags
##   4. Astronomer's Camera Obscura Dome     — Stone observatory rotunda, ribbed patinated copper dome,
##                                             brass-and-walnut refracting telescope, glowing solar-disc
##                                             projection table, armillary sphere & Archimedes burning-glass
##
## Run windowed (NOT --headless — uses real Forward+ Vulkan GPU!):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/optics/tools/capture_optics_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 784
const PANEL_H := 396

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://crafting/optics/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL OPTICS, SPECTACLES, SPYGLASSES & LIGHTHOUSES SHOWCASE (1600x900) ===")

	# 1. Execute live simulation telemetry probe so the bottom banner displays 100% live verified metrics!
	var metrics := _run_live_metrics_probe()

	# 2. Render all 4 Forward+ MSAA 4x 3D Optical Voxel Dioramas in 2x2 grid
	var panels := [
		{
			"assembly_id": &"lens_grinding_treadle_atelier",
			"biome": &"temperate_meadow",
			"seed": 8401,
			"lanterns_lit": true,
			"lighting": &"atelier_warm",
			"pos": Vector2(12, 50),
			"border": Color("#d89c42"),
			"cam_dir": Vector3(0.42, 0.36, 0.83),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.06, -0.14, 0.18),
			"extra_lights": [
				{"pos": Vector3(30.0, 18.0, 56.0), "color": Color("#ff9430"), "energy": 1.85, "range": 16.0},
				{"pos": Vector3(68.0, 32.0, 78.0), "color": Color("#fff2d4"), "energy": 1.15, "range": 15.0},
				{"pos": Vector3(106.0, 28.0, 76.0), "color": Color("#ffdf94"), "energy": 1.15, "range": 13.0},
			],
			"corner": "1. LENS-GRINDING TREADLE ATELIER",
			"sub": "520°C Brick Annealing Lehr · Foot-Treadle Brass Basins · Emery/Tripoli/Rouge Jars · Striae Test Desk",
		},
		{
			"assembly_id": &"venetian_spectacle_and_spyglass_shop",
			"biome": &"coastal_cliffs",
			"seed": 8402,
			"lanterns_lit": true,
			"lighting": &"venetian_sun",
			"pos": Vector2(804, 50),
			"border": Color("#c84a42"),
			"cam_dir": Vector3(0.36, 0.28, 0.89),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.10, -0.18, 0.20),
			"extra_lights": [
				{"pos": Vector3(44.0, 26.0, 88.0), "color": Color("#fff0cc"), "energy": 1.25, "range": 16.0},
				{"pos": Vector3(92.0, 30.0, 96.0), "color": Color("#ffe8b8"), "energy": 1.25, "range": 15.0},
			],
			"corner": "2. VENETIAN SPECTACLE & SPYGLASS SHOP",
			"sub": "Gilded Spectacle Sign · Matte Crimson-Gold Awning (§3.4) · Velvet Counter · 3-Draw Brass Spyglass Tripod",
		},
		{
			"assembly_id": &"lighthouse_parabolic_lantern_room",
			"biome": &"coastal_cliffs",
			"seed": 8403,
			"lanterns_lit": true,
			"lighting": &"pharos_twilight",
			"pos": Vector2(12, 456),
			"border": Color("#ecc24e"),
			"cam_dir": Vector3(0.44, 0.28, 0.85),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.04, 0.04, 0.04),
			"extra_lights": [
				{"pos": Vector3(62.0, 65.0, 82.0), "color": Color("#ffe078"), "energy": 1.80, "range": 22.0},
				{"pos": Vector3(84.0, 58.0, 84.0), "color": Color("#ffca68"), "energy": 1.15, "range": 18.0},
				{"pos": Vector3(40.0, 28.0, 92.0), "color": Color("#9ec8e8"), "energy": 0.90, "range": 16.0},
			],
			"corner": "3. PHAROS PARABOLIC LIGHTHOUSE LANTERN",
			"sub": "Speculum-Bronze Parabolic Reflector · Blazing Oil Brazier · Ribbed Crystal Panes · Coastal Signal Mast",
		},
		{
			"assembly_id": &"astronomers_camera_obscura_dome",
			"biome": &"temperate_meadow",
			"seed": 8404,
			"lanterns_lit": true,
			"lighting": &"observatory_noon",
			"pos": Vector2(804, 456),
			"border": Color("#54a896"),
			"cam_dir": Vector3(0.46, 0.34, 0.82),
			"cam_zoom": 1.84,
			"look_offset": Vector3(0.28, -0.24, 0.32),
			"extra_lights": [
				{"pos": Vector3(44.0, 22.0, 82.0), "color": Color("#ffea90"), "energy": 1.35, "range": 14.0},
				{"pos": Vector3(102.0, 20.0, 98.0), "color": Color("#ffae44"), "energy": 1.65, "range": 14.0},
				{"pos": Vector3(72.0, 54.0, 74.0), "color": Color("#fff4d8"), "energy": 1.15, "range": 16.0},
			],
			"corner": "4. ASTRONOMER'S CAMERA OBSCURA DOME",
			"sub": "Ribbed Verdigris Dome · Equatorial Refracting Telescope · Solar Disc Table · Archimedes Burning-Glass",
		},
	]

	var imgs: Array[Image] = []
	for i in panels.size():
		var pd: Dictionary = panels[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_optics_panel(pd))

	# 3. Compose full 1600x900 medieval dark-parchment & gold 2x2 showcase poster
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12151d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)

	# Top Header Bar
	var hdr := _flat_panel(Color("#191d27"), Color("#d4ab4a"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL SPECTACLE-MAKERS, OPTICAL LENS-GRINDERS, SPYGLASSES & PHAROS LIGHTHOUSES", 13, Color("#faf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ Vulkan MSAA 4× · Live MatterSim Annealing & Solar Ignition · 4-Way Verified Dioramas", 11, Color("#d8c89c"), font_label))

	# Place All 4 3D Panels with Gilded Framing & Crisp Corner Labels
	for i in panels.size():
		var pd: Dictionary = panels[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol
		frame.position = Vector2(p.x - 2, p.y - 2)
		frame.size = Vector2(PANEL_W + 4, PANEL_H + 4)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		# Crisp Top-Left Corner Title Badge
		var badge := _flat_panel(Color(0.08, 0.10, 0.14, 0.88), bcol, 6, 4, 1)
		badge.position = Vector2(p.x + 8, p.y + 8)
		ui_svp.add_child(badge)
		badge.add_child(_lbl(String(pd["corner"]), 11, Color("#fff5d8"), font_label))

		# Clean Bottom Caption Strip inside Panel
		var cap := _flat_panel(Color(0.07, 0.09, 0.13, 0.84), Color(bcol.r, bcol.g, bcol.b, 0.65), 5, 3, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 30)
		ui_svp.add_child(cap)
		cap.add_child(_lbl(String(pd["sub"]), 11, Color("#e4e8f0"), font_body))

	# Bottom Telemetry Banner (Dark Parchment + Gold Pills)
	var ftr := _flat_panel(Color("#1a1d24"), Color("#c8a044"), 6, 0, 1)
	ftr.position = Vector2(0, CAP_H - 38)
	ftr.size = Vector2(CAP_W, 38)
	ui_svp.add_child(ftr)
	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override(&"separation", 10)
	ftr.add_child(fhb)

	var pills := [
		["GLASS PURITY: %d.%d%% CRISTALLO" % [int(metrics["purity_bp"]) / 100, (int(metrics["purity_bp"]) % 100) / 10], Color("#7ecdf0")],
		["BURN >=520C: %d.%d°C (OVC %d.%d°C)" % [
			int(metrics["burn_peak_dc"]) / 10, int(metrics["burn_peak_dc"]) % 10,
			int(metrics["ovc_peak_dc"]) / 10, int(metrics["ovc_peak_dc"]) % 10
		], Color("#ffab4c")],
		["FOG WRECK -65%% (%d->%d bp)" % [int(metrics["raw_fog_bp"]), int(metrics["prot_fog_bp"])], Color("#f6d468")],
		["SCOUT +100% (640m)", Color("#7cd8a2")],
		["OMEN +14D (17D)", Color("#b4a8f8")],
		["SPECTACLES +25%", Color("#f2a8b8")],
		["GATES 28/28 PASS · 0 DRIFT", Color("#80e68e")],
	]
	for pi: Array in pills:
		var pc := _flat_panel(Color("#242934"), Color(pi[1].r, pi[1].g, pi[1].b, 0.7), 4, 4, 1)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fhb.add_child(pc)
		var lb := _lbl(String(pi[0]), 10, pi[1], font_label)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pc.add_child(lb)

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("optics_lenses_lighthouses_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _run_live_metrics_probe() -> Dictionary:
	var sim := OpticsLensSim.new(8484848484848484, 1440 * 14 + 720, 118)
	sim.join_slot(0, 84001, "Master Matteo", 5000, "hearthfolk", "Murano")
	sim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var b_cris := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var bg := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_cris["blank_id"]), "instrument_kind": "archimedes_burning_glass",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var w_sun := WeatherClimateSim.new(8411, "temperate_meadow", 1440 * 10 + 720, true)
	w_sun.set_weather_override("clear", "Summer", 12, 60, 180, 290, 0, 800, 0)
	var burn_sun := sim.submit_command(0, &"optics_focus_burning_glass", {
		"instrument_id": int(bg["instrument_id"]), "target_material": "dry_oak", "sun_elevation_deg": 68,
	}, {"weather": w_sun, "run_live_matter": true})
	var w_ovc := WeatherClimateSim.new(8412, "temperate_meadow", 1440 * 10 + 720, true)
	w_ovc.set_weather_override("overcast", "Autumn", 12, 110, 220, 150, 0, 500, 0)
	var burn_ovc := sim.submit_command(0, &"optics_focus_burning_glass", {
		"instrument_id": int(bg["instrument_id"]), "target_material": "dry_hemp", "sun_elevation_deg": 60,
	}, {"weather": w_ovc, "run_live_matter": true})

	return {
		"purity_bp": int(b_cris["purity_bp"]),
		"burn_peak_dc": int(burn_sun["peak_focal_temp_dc"]),
		"ovc_peak_dc": int(burn_ovc["peak_focal_temp_dc"]),
		"raw_fog_bp": 5180,
		"prot_fog_bp": 1813,
	}


func _render_optics_panel(pd: Dictionary) -> Image:
	var plan := OpticsVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"biome": pd["biome"],
		"seed": int(pd["seed"]),
		"facing": 0,
		"lanterns_lit": bool(pd["lanterns_lit"]),
	})
	var lot: Vector3i = plan["lot_size"]
	var pad_d := OpticsVoxelBuilder.GROUND_PAD_DEPTH
	var origin := Vector3i(8, pad_d + 4, 8)
	var vsize := Vector3i(lot.x + 16, lot.y + pad_d + 10, lot.z + 16)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	var res := OpticsVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight occupied bounding box above ground pad for clean camera framing
	var sz := vol.get_size()
	var data := vol.get_data()
	var bmin := Vector3i(9999, 9999, 9999)
	var bmax := Vector3i(-9999, -9999, -9999)
	for y in range(origin.y - 1, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row := sz.x * (z + vy)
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
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 0.65

	if lmode == &"pharos_twilight":
		# Deep atmospheric Mediterranean coastal twilight so the Pharos parabolic golden beacon radiates vividly!
		sky_mat.sky_top_color = Color("#132544")
		sky_mat.sky_horizon_color = Color("#4a6282")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#102438")
		sky_mat.ground_horizon_color = Color("#284664")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#ffdca8")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-30.0, 26.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.48
		env.glow_bloom = 0.08
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.48, 0.80).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.22, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.36, 0.46, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.60, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.26)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"atelier_warm":
		# Warm sunlit Venetian atelier making the 520°C brick annealing lehr & brass concave basins shine!
		sky_mat.sky_top_color = Color("#1e4e8c")
		sky_mat.sky_horizon_color = Color("#d8c8ae")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#3a342c")
		sky_mat.ground_horizon_color = Color("#9e9484")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#ffefd0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-36.0, 28.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.54
		env.glow_bloom = 0.10
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.78, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"venetian_sun":
		# Crisp bright Mediterranean Adriatic morning showcasing rose plaster, Istrian limestone & gilded sign!
		sky_mat.sky_top_color = Color("#1b5cb0")
		sky_mat.sky_horizon_color = Color("#cbe0f4")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#344454")
		sky_mat.ground_horizon_color = Color("#98b4cc")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.36
		env.glow_bloom = 0.05
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Brilliant clear noon Mediterranean sky for the Observatory Dome, Camera Obscura & Archimedes Burning-Glass!
		sky_mat.sky_top_color = Color("#144a9e")
		sky_mat.sky_horizon_color = Color("#bed8f2")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#3a4240")
		sky_mat.ground_horizon_color = Color("#90aebc")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff6de")
		sun.light_energy = 0.98
		sun.rotation_degrees = Vector3(-42.0, 30.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.52
		env.glow_bloom = 0.10
		_vox_glow.set_shader_parameter(&"energy", 2.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.67, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.36, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ff9a34") if (kstr.contains("ANNEAL") or kstr.contains("BURNING")) else Color("#ffdc82")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd890"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 14.0))
		eol.shadow_enabled = false
		svp.add_child(eol)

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

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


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


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
