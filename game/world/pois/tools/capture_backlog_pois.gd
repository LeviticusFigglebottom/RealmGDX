extends SceneTree
## Windowed Forward+ Vulkan 5-Panel Showcase Capture for the 5 Backlog Biome POIs (1600 x 900).
## Renders all 5 planned backlog POIs cleanly framed and labeled into:
##   game/world/pois/tests/results/backlog_pois_sheet.png
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/pois/tools/capture_backlog_pois.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900

const TOP_W := 522
const TOP_H := 402
const BOT_W := 787
const BOT_H := 412

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/pois/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 1.8)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.52, 1.15, 1.6))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.2, 0.8))

	await process_frame
	print("=== REALMGDX BACKLOG 5 BIOME POIS FORWARD+ SHOWCASE CAPTURE (1600x900) ===")

	var panels := [
		{
			"poi_id": &"woodcutters_camp",
			"biome": &"mixed_forest",
			"seed": 77101,
			"gore": &"low",
			"clamp_mode": &"smouldering",
			"dune_bury_depth": 0.5,
			"hour_of_day": 10.0,
			"lighting": &"forest_morning",
			"size": Vector2i(TOP_W, TOP_H),
			"pos": Vector2(9, 46),
			"cam_dir": Vector3(0.52, 0.30, 0.88),
			"cam_zoom": 2.18,
			"look_offset": Vector3(0.0, -0.55, 0.20),
			"label": "1. Woodcutter's Camp",
			"tag": "Mixed Forest · Saw-Pit, Lean-To, Log Ricks & Stumps",
		},
		{
			"poi_id": &"charcoal_burners_clearing",
			"biome": &"mixed_forest",
			"seed": 77202,
			"gore": &"low",
			"clamp_mode": &"flaring",
			"dune_bury_depth": 0.5,
			"hour_of_day": 15.0,
			"lighting": &"forest_warm",
			"size": Vector2i(TOP_W, TOP_H),
			"pos": Vector2(539, 46),
			"cam_dir": Vector3(0.60, 0.25, 0.86),
			"cam_zoom": 2.34,
			"look_offset": Vector3(0.35, -0.55, 0.25),
			"label": "2. Charcoal Burner's Clearing",
			"tag": "Mixed Forest · Turf Hut, Domed Clamps & MatterSim Flare",
		},
		{
			"poi_id": &"hunting_lodge",
			"biome": &"mixed_forest",
			"seed": 77303,
			"gore": &"low",
			"clamp_mode": &"smouldering",
			"dune_bury_depth": 0.5,
			"hour_of_day": 16.0,
			"lighting": &"forest_moody",
			"size": Vector2i(TOP_W, TOP_H),
			"pos": Vector2(1069, 46),
			"cam_dir": Vector3(0.38, 0.22, 0.94),
			"cam_zoom": 2.42,
			"look_offset": Vector3(0.10, -0.60, 0.40),
			"label": "3. Hunting Lodge",
			"tag": "Mixed Forest (Dark) · Antler Gables, Kennel & Gate Gibbet",
		},
		{
			"poi_id": &"sand_swallowed_caravan",
			"biome": &"desert_dunes",
			"seed": 77404,
			"gore": &"low",
			"clamp_mode": &"smouldering",
			"dune_bury_depth": 0.50,
			"hour_of_day": 14.0,
			"lighting": &"desert_noon",
			"size": Vector2i(BOT_W, BOT_H),
			"pos": Vector2(9, 456),
			"cam_dir": Vector3(0.04, 0.34, 0.94),
			"cam_zoom": 1.48,
			"look_offset": Vector3(0.0, -0.45, 0.10),
			"label": "4. Sand-Swallowed Caravan",
			"tag": "Desert Dunes (Dark) · Half-Buried Wagons (bury=0.50) · Migrating Dunes & Chronicle Salvage",
		},
		{
			"poi_id": &"mirage_shrine",
			"biome": &"desert_dunes",
			"seed": 77505,
			"gore": &"off",
			"clamp_mode": &"smouldering",
			"dune_bury_depth": 0.5,
			"hour_of_day": 18.5,
			"lighting": &"golden_dusk",
			"size": Vector2i(BOT_W, BOT_H),
			"pos": Vector2(804, 456),
			"cam_dir": Vector3(0.46, 0.17, 0.88),
			"cam_zoom": 2.16,
			"look_offset": Vector3(0.0, 0.05, 0.0),
			"label": "5. Mirage Shrine (Golden Dusk 18:30)",
			"tag": "Desert Dunes (Whimsy) · Solid Dawn/Dusk Only · Bronze Bell & Water-Bowl Heirloom",
		},
	]

	var imgs: Array[Image] = []
	for i in panels.size():
		var pd: Dictionary = panels[i]
		print("  [%d/5] Rendering %s (%s, lighting=%s)..." % [i + 1, pd["poi_id"], pd["biome"], pd["lighting"]])
		var img := await _render_poi_panel(pd)
		imgs.append(img)

	# Compose final 1600x900 sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121216")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _panel(Color("#1f1913"), Color("#c4964c"), 7, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 40)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — 5 BACKLOG BIOME POIS SHOWCASE (MIXED FOREST & DESERT DUNES)", 16, Color("#fce7bc")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · 0 Floaters · Live MatterSim, Chronicle & ItemLedger", 12, Color("#d4c5a5")))

	for i in panels.size():
		var pd: Dictionary = panels[i]
		var sz: Vector2i = pd["size"]
		var p: Vector2 = pd["pos"]
		var is_dusk: bool = pd["lighting"] == &"golden_dusk"

		var frame := ColorRect.new()
		frame.color = Color("#d29b4e") if is_dusk else Color("#4f4332")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(sz.x + 2, sz.y + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(sz.x, sz.y)
		ui_svp.add_child(tr)

		# Crisp bottom-left label badge
		var cap := _panel(Color(0.07, 0.07, 0.09, 0.86), Color("#d29b4e") if is_dusk else Color("#a2814b"), 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + sz.y - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fff3d4")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#c2d0dc")))

	# Bottom Footer Strip
	var ftr := _panel(Color("#191714"), Color("#5c4a32"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("Backlog POIs (docs/BACKLOG.md L38-44 · data/biomes/_pois.json): woodcutters_camp · charcoal_burners_clearing (MatterSim smoulder/flare) · hunting_lodge (gore isolated) · sand_swallowed_caravan (migrating_dunes + Chronicle) · mirage_shrine (06:00-07:00 & 18:00-19:00 solid + water_bowl heirloom)", 10, Color("#c2b6a0")))

	for _f in 8:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("backlog_pois_sheet.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _render_poi_panel(pd: Dictionary) -> Image:
	var plan := BacklogPoisBuilder.plan_for({
		"poi_id": pd["poi_id"],
		"seed": int(pd["seed"]),
		"gore": pd["gore"],
		"clamp_mode": pd["clamp_mode"],
		"dune_bury_depth": float(pd["dune_bury_depth"]),
		"hour_of_day": float(pd["hour_of_day"]),
		"facing": Vector3i(0, 0, 1),
	}, {"biome": pd["biome"]})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(12, 16, 12)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 24, lot.y + 24, lot.z + 24))
	var res := BacklogPoisBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground solid bounding box so every POI silhouette fills its panel nicely!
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
	svp.size = pd["size"]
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
	var omni_scale := 0.95

	if lmode == &"golden_dusk":
		# Rich golden-hour dusk sky (deep indigo zenith -> burnt amber horizon) with crisp unclipped detail!
		sky_mat.sky_top_color = Color("#16234e")
		sky_mat.sky_horizon_color = Color("#e87e3c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#3a2216")
		sky_mat.ground_horizon_color = Color("#b86430")
		sky_mat.sun_angle_max = 12.0
		sun.light_color = Color("#ffa652")
		sun.light_energy = 1.25
		sun.rotation_degrees = Vector3(-16.0, 48.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.35
		env.glow_bloom = 0.05
		omni_scale = 0.32
		_vox_glow.set_shader_parameter(&"energy", 1.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.70, 0.28, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.20, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.52, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.68, 0.34, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"desert_noon":
		# Sculpted warm afternoon desert sun carving crisp shadows across sand dunes & buried wagons!
		sky_mat.sky_top_color = Color("#2d66b0")
		sky_mat.sky_horizon_color = Color("#e4c392")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#987242")
		sky_mat.ground_horizon_color = Color("#cfa76e")
		sun.light_color = Color("#ffe7bd")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-26.0, 42.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.25
		env.glow_bloom = 0.02
		omni_scale = 0.60
		_vox_glow.set_shader_parameter(&"energy", 1.6)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.62, 0.45, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.76, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 1.05))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"forest_moody":
		# Crisp late-afternoon pine-forest light for Hunting Lodge (antlers + kennel + gate gibbet)
		sky_mat.sky_top_color = Color("#264a72")
		sky_mat.sky_horizon_color = Color("#a8c0cf")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2a3a20")
		sky_mat.ground_horizon_color = Color("#5a7452")
		sun.light_color = Color("#ffe8c2")
		sun.light_energy = 1.55
		sun.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.45
		env.glow_bloom = 0.05
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.8)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.60, 0.65).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.36, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.76, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 1.12))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"forest_warm":
		# Warm dappled late-day clearing light emphasizing flaring charcoal clamp glow!
		sky_mat.sky_top_color = Color("#2e5d96")
		sky_mat.sky_horizon_color = Color("#cbdbe2")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#304022")
		sky_mat.ground_horizon_color = Color("#6c8258")
		sun.light_color = Color("#ffebd0")
		sun.light_energy = 1.52
		sun.rotation_degrees = Vector3(-36.0, 42.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.65
		env.glow_bloom = 0.08
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 2.0)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.50, 0.62, 0.60).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.42, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.82, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 1.12))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Crisp morning forest sunlight for Woodcutter's Camp
		sky_mat.sky_top_color = Color("#3470b8")
		sky_mat.sky_horizon_color = Color("#c8e2f4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#364c24")
		sky_mat.ground_horizon_color = Color("#7ca068")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-40.0, 34.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.45
		env.glow_bloom = 0.04
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.8)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.70, 0.55).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.46, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.70, 0.82, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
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

	var light_cnt := 0
	for ld: Dictionary in res["lights"]:
		if light_cnt >= 6:
			break
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8828")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		elif lkind == &"SHRINE":
			ol.light_color = Color("#48d8f0")
			ol.light_energy = float(ld.get("energy", 1.2)) * omni_scale
		else:
			ol.light_color = Color("#ffbc64")
			ol.light_energy = float(ld.get("energy", 1.2)) * omni_scale
		ol.omni_range = float(ld.get("range", 6.5))
		svp.add_child(ol)
		light_cnt += 1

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


func _panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
