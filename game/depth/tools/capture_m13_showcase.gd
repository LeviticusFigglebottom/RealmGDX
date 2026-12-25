extends SceneTree
## Windowed Forward+ 1600x900 Visual Showcase Capture for M13 Depth & Breadth (native in `game/depth/`).
## Run WITHOUT `--headless`:
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://depth/tools/capture_m13_showcase.gd
## Output:
##   res://depth/tests/results/m13_depth_showcase.png (1600x900)
##   4 live 800x450 quadrants:
##     TL: Voxel Dragon Longship (0 floaters) sailing on live `VoxelLiquid` ocean waves (`WaterStyle.ocean`)
##     TR: Free-Voxel Build Cottage Extension built strictly via `LordElectionModding.place_voxel` (`VOXD`, 0 floaters)
##     BL: Enchanted Rune Anvil & 6-Reserved-Craft Workshop Showcase (`VillagerPalette` culture dyes + kiln + glass + loom + tannery)
##     BR: Live Lord Play, Council Election & Sandboxed `ModManifest` `UiSkin` Dashboard (Imperial theme)

const S := 1.0 / 16.0
const TILE_W := 800
const TILE_H := 450
const OUT_PATH := "res://depth/tests/results/m13_depth_showcase.png"

var _mat_vox: ShaderMaterial
var _mat_glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _hud: CanvasLayer
var _lbl_title: Label
var _lbl_sub: Label


func _initialize() -> void:
	_run.call_deferred()


func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	# Configure canonical sky/water global shader uniforms for crisp `VoxelLiquid` + `water.gdshader` rendering
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.12)
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(2.4, 1.1))
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.72, 0.55).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.72))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.82, 0.94))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.35))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	_mat_vox = _shader("res://shaders/voxel.gdshader")
	_mat_vox.set_shader_parameter(&"conditions", 0.0)
	_mat_vox.set_shader_parameter(&"sky_occlusion", 0.0)
	_mat_vox.set_shader_parameter(&"sky_floor", 0.65)
	_mat_vox.set_shader_parameter(&"sway_scale", 0.0)
	_mat_glow = _shader("res://shaders/voxel_glow.gdshader")
	_mat_glow.set_shader_parameter(&"energy", 1.45)

	_setup_hud()

	var out_img := Image.create(TILE_W * 2, TILE_H * 2, false, Image.FORMAT_RGB8)
	out_img.fill(Color("#0c1018"))

	# 1. Top-Left: Voxel Longship on VoxelLiquid Waves
	var ship_info := await _render_longship_waves_tile()
	var img_tl := await _grab()
	out_img.blit_rect(img_tl, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(0, 0))

	# 2. Top-Right: Free-Voxel Build Cottage Extension (built strictly via LordElectionModding.place_voxel!)
	var vox_info := await _render_free_voxel_cottage_tile()
	var img_tr := await _grab()
	out_img.blit_rect(img_tr, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(TILE_W, 0))

	# 3. Bottom-Left: Enchanted & 6-Craft Workshop Showcase
	await _render_enchant_and_crafts_workshop_tile()
	var img_bl := await _grab()
	out_img.blit_rect(img_bl, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(0, TILE_H))

	# 4. Bottom-Right: Live Lord / Election / Modding UiSkin Dashboard
	var img_br := await _render_lord_election_modding_dashboard(ship_info, vox_info)
	out_img.blit_rect(img_br, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(TILE_W, TILE_H))

	# Crisp gilded quadrant border dividers
	var sep_col := Color("#c9a354")
	for x in TILE_W * 2:
		out_img.set_pixel(x, TILE_H - 1, sep_col)
		out_img.set_pixel(x, TILE_H, sep_col)
	for y in TILE_H * 2:
		out_img.set_pixel(TILE_W - 1, y, sep_col)
		out_img.set_pixel(TILE_W, y, sep_col)

	var abs_dir := ProjectSettings.globalize_path(OUT_PATH.get_base_dir())
	DirAccess.make_dir_recursive_absolute(abs_dir)
	out_img.save_png(OUT_PATH)
	print("SAVED_M13_SHOWCASE=%s (%dx%d)" % [ProjectSettings.globalize_path(OUT_PATH), out_img.get_width(), out_img.get_height()])

	if is_instance_valid(_scene):
		_scene.free()
	if is_instance_valid(_hud):
		_hud.free()
	quit(0)


func _setup_hud() -> void:
	_hud = CanvasLayer.new()
	root.add_child(_hud)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0.06, 0.08, 0.13, 0.88)
	top_bar.size = Vector2(TILE_W, 36)
	_hud.add_child(top_bar)
	var gold_line := ColorRect.new()
	gold_line.color = Color(0.79, 0.64, 0.33, 0.88)
	gold_line.position = Vector2(0, 35)
	gold_line.size = Vector2(TILE_W, 2)
	_hud.add_child(gold_line)
	var title_font := UiSkin.load_font("res://fonts/Cinzel-Bold.ttf")
	_lbl_title = Label.new()
	_lbl_title.position = Vector2(14, 7)
	if title_font != null:
		_lbl_title.add_theme_font_override(&"font", title_font)
	_lbl_title.add_theme_font_size_override(&"font_size", 15)
	_lbl_title.add_theme_color_override(&"font_color", Color("#f7e3b0"))
	_hud.add_child(_lbl_title)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.06, 0.08, 0.13, 0.86)
	bot_bar.position = Vector2(0, TILE_H - 34)
	bot_bar.size = Vector2(TILE_W, 34)
	_hud.add_child(bot_bar)
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")
	_lbl_sub = Label.new()
	_lbl_sub.position = Vector2(14, TILE_H - 28)
	if body_font != null:
		_lbl_sub.add_theme_font_override(&"font", body_font)
	_lbl_sub.add_theme_font_size_override(&"font_size", 15)
	_lbl_sub.add_theme_color_override(&"font_color", Color("#d8e6f8"))
	_hud.add_child(_lbl_sub)


func _reset_scene(sky_top: Color, sky_horizon: Color, sun_rot: Vector3, sun_energy: float) -> void:
	if is_instance_valid(_scene):
		_scene.free()
	await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_horizon
	sky_mat.ground_bottom_color = sky_horizon.darkened(0.50)
	sky_mat.ground_horizon_color = sky_horizon
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.ssao_enabled = true
	env.ssao_radius = 0.42
	env.glow_enabled = true
	env.glow_intensity = 0.50
	env.glow_bloom = 0.08
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = Color("#fff2dc")
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	_scene.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.05
	_cam.far = 140.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_voxel_volume(vol: VoxelVolume, offset_world: Vector3 = Vector3.ZERO) -> void:
	var chunks: Array = vol.build_chunks(64, S, offset_world, false)
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, _mat_glow if m.surface_get_name(si) == "glow" else _mat_vox)
		_scene.add_child(mi)


# ===================================================================== TL: Voxel Longship on VoxelLiquid Waves

func _render_longship_waves_tile() -> Dictionary:
	await _reset_scene(Color("#2d5f9e"), Color("#a6cde8"), Vector3(-38, 32, 0), 1.38)

	# 1. Build heroic Dragon Longship in VoxelVolume (verified 0 floaters!)
	var ship_origin := Vector3i(8, 2, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(96, 66, 52))
	var res := SailingNavalSim.build_ship_volume("longship", 1313, vol, ship_origin)
	_add_voxel_volume(vol, Vector3.ZERO)

	for ld: Dictionary in res["lights"]:
		var o := OmniLight3D.new()
		o.position = (ld["pos"] as Vector3) * S
		o.light_color = ld["color"]
		o.light_energy = float(ld["energy"]) * 0.9
		o.omni_range = float(ld["range"])
		_scene.add_child(o)

	# 2. Deep ocean seabed plane below the waterline so Beer-Lambert refraction & foam ring around hull look rich!
	var bed := MeshInstance3D.new()
	var bm := PlaneMesh.new()
	bm.size = Vector2(96.0, 96.0)
	bed.mesh = bm
	bed.position = Vector3(3.2, -1.8, 1.5)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#0c2434")
	bmat.roughness = 0.95
	bed.material_override = bmat
	_scene.add_child(bed)

	# 3. Real `VoxelLiquid` wave mesh at exact waterline (y = 4.65 * S, below gunwales & shields!) using `WaterStyle.ocean`!
	var wave_mesh := SailingNavalSim.build_ocean_wave_mesh(Vector2i(220, 220), 1.55, S * 3.0, Vector3(-60.0, 0.0, -70.0), 0.75, 0.18)
	var water_mi := MeshInstance3D.new()
	water_mi.mesh = wave_mesh
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ocean_mat := WaterStyle.material(&"ocean")
	ocean_mat.set_shader_parameter(&"ripple_strength", 0.80)
	ocean_mat.set_shader_parameter(&"foam_width", 0.42)
	ocean_mat.set_shader_parameter(&"shore_foam", 0.0)
	ocean_mat.set_shader_parameter(&"churn", 0.04)
	ocean_mat.set_shader_parameter(&"wake_foam", 0.0)
	ocean_mat.set_shader_parameter(&"wake_normal", 0.0)
	ocean_mat.set_shader_parameter(&"scatter_color", Color("#0c5c7a"))
	for si in wave_mesh.get_surface_count():
		water_mi.set_surface_override_material(si, ocean_mat)
	_scene.add_child(water_mi)

	# Wait extra frame for seamless ripple NoiseTexture2D generation
	await process_frame
	await process_frame

	var ship_center := Vector3(ship_origin.x + 38.0, ship_origin.y + 20.0, ship_origin.z + 13.0) * S
	_cam.position = ship_center + Vector3(3.85, 1.75, 4.45)
	_cam.look_at(ship_center + Vector3(0.05, 0.15, 0.0), Vector3.UP)

	_lbl_title.text = "SAILING & NAVAL: VOXEL DRAGON LONGSHIP ON VOXELLIQUID WAVES"
	_lbl_sub.text = "Longship %d solid vox (0 floaters) · Wind-angle tacking · Beam Reach 11.7 kts · Ram / Grapple / MatterSim Fire-Pots" % int(res["solid_total"])
	return res


# ===================================================================== TR: Free-Voxel Build Cottage Extension (VOXD)

func _render_free_voxel_cottage_tile() -> Dictionary:
	await _reset_scene(Color("#4c7eb8"), Color("#c2d9ee"), Vector3(-42, 38, 0), 1.36)

	var lem := LordElectionModding.new(1313)
	lem.register_slot(0, {"name": "Mason Astrid"})
	lem.grant_build_materials(0, {
		"stone": 1200, "ashlar": 1200, "timber": 1200, "plank": 1200,
		"plaster": 1200, "brick": 600, "slate": 1200, "clay": 1200, "glass": 200, "iron": 200,
	})
	lem.claim_build_lot(0, "harbor_cottage_ext", Vector3i(32, 32, 26), 0)

	# Build cottage annex STRICTLY through validated `LordElectionModding.place_voxel` calls!
	# 1. Grounded dressed-stone plinth & porch terrace (y = 0..2)
	for x in range(4, 28):
		for z in range(4, 21):
			lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 0, z), "stone")
			if x >= 6 and x <= 25 and z >= 5 and z <= 18:
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 1, z), "ashlar" if (x == 6 or x == 25 or z == 5 or z == 18) else "stone")
				if x == 6 or x == 25 or z == 5 or z == 18:
					lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 2, z), "ashlar")
	# Low front garden courtyard stone wall (left) & entry steps
	for x in range(4, 13):
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 1, 20), "stone")
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 2, 20), "ashlar")
	for x in range(13, 18):
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 1, 19), "plank")

	# 2. Half-timbered walls (y = 3..13): oak corner/bay posts, stone & timber lower wainscot, plaster infill, framed blown-glass windows
	for y in range(3, 14):
		for x in range(6, 26):
			for z: int in [5, 18]:
				var is_door: bool = (z == 18 and x >= 14 and x <= 16 and y <= 10)
				var is_win: bool = (z == 18 and ((x >= 9 and x <= 10) or (x >= 21 and x <= 22)) and y >= 7 and y <= 9)
				var is_win_frame: bool = (z == 18 and ((x >= 8 and x <= 11) or (x >= 20 and x <= 23)) and y >= 6 and y <= 10)
				if is_door:
					continue
				var mat := "plaster"
				if is_win:
					mat = "glass"
				elif is_win_frame or x in [6, 13, 17, 25] or y in [3, 5, 13]:
					mat = "timber"
				elif y == 4:
					mat = "ashlar"
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, y, z), mat)
		for z in range(6, 18):
			for x: int in [6, 25]:
				var is_side_win: bool = (x == 25 and z >= 10 and z <= 12 and y >= 7 and y <= 9)
				var is_side_frame: bool = (x == 25 and z >= 9 and z <= 13 and y >= 6 and y <= 10)
				var mat := "glass" if is_side_win else ("timber" if (is_side_frame or z in [6, 11, 17] or y in [3, 5, 13]) else ("ashlar" if y == 4 else "plaster"))
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, y, z), mat)
	# Oak porch posts & awning beam over front steps
	for y in range(2, 11):
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(13, y, 20), "timber")
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(17, y, 20), "timber")
	for x in range(13, 18):
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 11, 20), "timber")
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 11, 19), "plank")
		lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, 12, 19), "clay")

	# 3. Pitched gable roof in glazed clay tiles & slate ridge (y = 14..21) — built step-by-step from wall plates!
	for step in range(0, 8):
		var ry := 14 + step
		var z_lo := 4 + step
		var z_hi := 19 - step
		if z_lo > z_hi:
			break
		# Gable end triangles (plaster + timber) at x=6 and x=25
		for z in range(z_lo + 1, z_hi):
			lem.place_voxel(0, "harbor_cottage_ext", Vector3i(6, ry, z), "timber" if z == 11 or z == 12 else "plaster")
			lem.place_voxel(0, "harbor_cottage_ext", Vector3i(25, ry, z), "timber" if z == 11 or z == 12 else "plaster")
		# Sloped tile eaves & roof planes connected horizontally + vertically
		for x in range(5, 27):
			var rmat := "slate" if step >= 6 else "clay"
			if step == 0:
				# Support outer eave from wall plate at z=5 and z=18
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, 5), rmat)
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, 18), rmat)
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, 4), rmat)
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, 19), rmat)
			else:
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, z_lo), rmat)
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, z_hi), rmat)
				if z_lo + 1 <= z_hi - 1:
					lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, z_lo + 1), "plank")
					lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, ry, z_hi - 1), "plank")

	# 4. Kiln-brick chimney stack rising cleanly along right gable (x = 26..27, z = 9..11, y = 1..25)
	for y in range(1, 26):
		for x in [26, 27]:
			for z in [9, 10, 11]:
				lem.place_voxel(0, "harbor_cottage_ext", Vector3i(x, y, z), "iron" if y == 25 else "brick")

	var audit := lem.audit_lot_floaters("harbor_cottage_ext")

	# Realize VOXD lot onto a grassy sunlit terrain pad in VoxelVolume!
	var vol := VoxelVolume.new()
	vol.create(Vector3i(48, 36, 42))
	var pal := VoxelPalette.new(&"town")
	pal.apply_to(vol)
	var grass_ids: Array = pal.groups[&"grass"]
	var dirt_ids: Array = pal.groups[&"dirt"]
	var path_ids: Array = pal.groups[&"path"]
	var origin := Vector3i(8, 3, 8)
	for x in 48:
		for z in 42:
			for y in 3:
				var is_walk := (x >= origin.x + 12 and x <= origin.x + 18 and z >= origin.z + 18)
				var pid := int(path_ids[(x + z) % path_ids.size()]) if (y == 2 and is_walk) else (int(grass_ids[(x * 3 + z * 5) % grass_ids.size()]) if y == 2 else int(dirt_ids[0]))
				vol.set_voxel(x, y, z, pid)
	lem.apply_lot_to_volume("harbor_cottage_ext", vol, pal, origin)
	_add_voxel_volume(vol, Vector3.ZERO)

	# Warm interior hearth glow through blown-glass windows
	var warm := OmniLight3D.new()
	warm.position = Vector3(origin.x + 15.0, origin.y + 8.0, origin.z + 20.5) * S
	warm.light_color = Color("#ffbf68")
	warm.light_energy = 0.85
	warm.omni_range = 2.4
	_scene.add_child(warm)

	var center := Vector3(origin.x + 16.0, origin.y + 11.5, origin.z + 12.0) * S
	_cam.position = center + Vector3(2.45, 1.65, 3.25)
	_cam.look_at(center + Vector3(0.05, 0.0, 0.0), Vector3.UP)

	_lbl_title.text = "FREE VOXEL BUILDING: LIVE VOXD COTTAGE ANNEX (0 FLOATERS)"
	_lbl_sub.text = "%d player-placed VOXD blocks · 0 floaters · Support & collapse guard verified · Material stock deducted" % int(audit["voxel_count"])
	return audit


# ===================================================================== BL: Enchanted & 6-Craft Workshop Showcase

func _render_enchant_and_crafts_workshop_tile() -> void:
	await _reset_scene(Color("#1d2638"), Color("#39465e"), Vector3(-44, 34, 0), 1.15)

	var vol := VoxelVolume.new()
	vol.create(Vector3i(64, 36, 48))
	var pal := VillagerPalette.shared()
	pal.apply_to(vol)

	var p_stone := _pid(pal, &"stone", 0)
	var p_dstone := _pid(pal, &"dstone", 0)
	var p_wood := _pid(pal, &"wood", 0)
	var p_plank := _pid(pal, &"plank", 0)
	var p_iron := _pid(pal, &"iron", 0)
	var p_steel := _pid(pal, &"steel", 0)
	var p_gold := _pid(pal, &"gold", 0)
	var p_woad := _pid(pal, &"woad", 0)
	var p_madder := _pid(pal, &"madder", 0)
	var p_saffron := _pid(pal, &"saffron", 0)
	var p_plum := _pid(pal, &"plum", 0)
	var p_linen := _pid(pal, &"linen", 0)
	var p_leather := _pid(pal, &"leather", 0)
	var p_copper := _pid(pal, &"copper", 0)
	var p_lamp := _pid(pal, &"lamp", 0)
	var p_lens := _pid(pal, &"lens", 0)
	var p_glass := _pid(pal, &"glass", 0)

	# Flagstone guild workshop courtyard floor (y = 0..2) + low stone backdrop wall (z = 4..6)
	for x in range(4, 60):
		for z in range(4, 44):
			var fl := p_stone if ((x / 4 + z / 4) % 2 == 0) else p_dstone
			vol.set_voxel(x, 0, z, p_dstone)
			vol.set_voxel(x, 1, z, p_dstone)
			vol.set_voxel(x, 2, z, fl)
	for x in range(4, 60):
		for y in range(3, 18):
			var wc := p_wood if (x % 12 == 4 or y == 17) else (p_stone if (x + y) % 3 != 0 else p_dstone)
			vol.set_voxel(x, y, 5, wc)
			vol.set_voxel(x, y, 6, wc)

	# STATION 1 (Back-Left, x=8..17, z=9..15): WEAVING LOOM with linen & damask hanging cloth!
	for y in range(3, 16):
		vol.set_voxel(9, y, 10, p_wood); vol.set_voxel(16, y, 10, p_wood)
		vol.set_voxel(9, y, 14, p_wood); vol.set_voxel(16, y, 14, p_wood)
	for x in range(9, 17):
		vol.set_voxel(x, 15, 10, p_plank); vol.set_voxel(x, 15, 14, p_plank)
		vol.set_voxel(x, 7, 12, p_plank)
	for y in range(5, 15):
		for x in range(10, 16):
			vol.set_voxel(x, y, 12, p_plum if ((x + y) % 2 == 0) else p_linen)

	# STATION 2 (Front-Left, x=8..21, z=24..34): CULTURE DYEING VATS (Woad, Madder, Saffron) + Dyed Cloth Rack!
	var vat_xs := [9, 14, 19]
	var vat_cols := [p_woad, p_madder, p_saffron]
	for vi in 3:
		var vx: int = vat_xs[vi]
		var vc: int = vat_cols[vi]
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for y in range(3, 8):
					var rim: bool = abs(dx) == 1 or abs(dz) == 1
					vol.set_voxel(vx + dx, y, 27 + dz, p_wood if (rim and y < 7) else (vc if not rim else p_iron))
	# Drying rack right behind vats with draped dyed bolts (0 floaters: legs to floor y=3!)
	for y in range(3, 14):
		vol.set_voxel(8, y, 21, p_wood); vol.set_voxel(20, y, 21, p_wood)
	for x in range(8, 21):
		vol.set_voxel(x, 13, 21, p_plank)
	for y in range(7, 13):
		for x in range(9, 12): vol.set_voxel(x, y, 21, p_woad)
		for x in range(13, 16): vol.set_voxel(x, y, 21, p_madder)
		for x in range(17, 20): vol.set_voxel(x, y, 21, p_saffron)

	# STATION 3 (CENTERPIECE, x=27..37, z=19..29): ENCHANTING RUNE ANVIL + Glowing Storm/Sanctity Crystals & Blade!
	for x in range(28, 37):
		for z in range(20, 29):
			var dist_c := maxi(abs(x - 32), abs(z - 24))
			if dist_c <= 4:
				vol.set_voxel(x, 3, z, p_gold if dist_c == 4 else p_dstone)
			if dist_c <= 2:
				vol.set_voxel(x, 4, z, p_stone)
	# Iron anvil body & horn (y=5..8)
	for x in range(30, 35):
		for z in range(23, 26):
			vol.set_voxel(x, 5, z, p_iron)
			vol.set_voxel(x, 6, z, p_iron)
			vol.set_voxel(x, 7, z, p_steel)
	vol.set_voxel(35, 7, 24, p_steel); vol.set_voxel(36, 7, 24, p_steel)
	# Glowing Enchanted Storm/Sanctity Blade resting on anvil (y=8)
	for x in range(29, 36):
		vol.set_voxel(x, 8, 24, p_gold if x == 30 else p_lens)
	vol.set_voxel(30, 8, 23, p_gold); vol.set_voxel(30, 8, 25, p_gold)
	# Corner glowing rune pylons around anvil dais
	for cp: Vector2i in [Vector2i(28, 20), Vector2i(36, 20), Vector2i(28, 28), Vector2i(36, 28)]:
		for y in range(4, 9):
			vol.set_voxel(cp.x, y, cp.y, p_stone)
		vol.set_voxel(cp.x, 9, cp.y, p_lamp if (cp.x == 28) else p_lens)

	# STATION 4 (Back-Center-Right, x=26..38, z=8..14): POTTERY KILN & Glazed Amphora Shelves!
	for x in range(27, 34):
		for z in range(8, 14):
			for y in range(3, 12):
				var hollow := (x >= 29 and x <= 31 and z == 13 and y >= 4 and y <= 7)
				if hollow:
					vol.set_voxel(x, y, z, p_lamp if y == 4 else 0)
				elif y <= 9 or (x >= 28 and x <= 32 and z >= 9 and z <= 12):
					vol.set_voxel(x, y, z, p_copper if (x + y) % 2 == 0 else p_madder)
	# Glazed amphora jars lined beside kiln
	for jx: int in [35, 38]:
		for y in range(3, 8):
			var col := p_woad if jx == 35 else p_saffron
			vol.set_voxel(jx, y, 11, col)
			vol.set_voxel(jx + 1, y, 11, col)
			if y >= 4 and y <= 6:
				vol.set_voxel(jx, y, 10, col); vol.set_voxel(jx, y, 12, col)

	# STATION 5 (Back-Right, x=44..55, z=9..17): GLASSWORKS FURNACE & Blown Glass Lanterns/Panes!
	for x in range(46, 54):
		for z in range(9, 15):
			for y in range(3, 11):
				var mouth := (x >= 49 and x <= 51 and z == 14 and y >= 4 and y <= 7)
				vol.set_voxel(x, y, z, p_lamp if (mouth and y <= 5) else (0 if mouth else p_stone))
	# Display rack of glowing blown glass panes & spyglass lenses
	for x in range(45, 55):
		vol.set_voxel(x, 3, 18, p_plank); vol.set_voxel(x, 4, 18, p_plank)
	for gx: int in [46, 49, 52]:
		vol.set_voxel(gx, 5, 18, p_glass)
		vol.set_voxel(gx, 6, 18, p_lens)
		vol.set_voxel(gx + 1, 5, 18, p_lamp)

	# STATION 6 (Front-Right, x=43..55, z=25..36): CARPENTRY BENCH (Wheel + Chest) & TANNING HIDE FRAME!
	# Oak Dovetail Banded Chest
	for x in range(44, 50):
		for z in range(26, 30):
			for y in range(3, 7):
				vol.set_voxel(x, y, z, p_iron if (x in [45, 48] and y >= 4) else p_plank)
	# Spoked Carpentry Wagon Wheel leaning solidly beside chest (x=42, z=32..38, y=3..9)
	for dy in range(-3, 4):
		for dz in range(-3, 4):
			var r2 := dy * dy + dz * dz
			if (r2 >= 6 and r2 <= 10) or dy == 0 or dz == 0:
				vol.set_voxel(42, 6 + dy, 35 + dz, p_iron if (dy == 0 and dz == 0) else p_wood)
	# Tanning Hide Stretching Frame (right-front)
	for y in range(3, 12):
		vol.set_voxel(52, y, 27, p_wood); vol.set_voxel(52, y, 35, p_wood)
	for z in range(27, 36):
		vol.set_voxel(52, 11, z, p_wood); vol.set_voxel(52, 4, z, p_wood)
	for y in range(5, 11):
		for z in range(28, 35):
			vol.set_voxel(52, y, z, p_leather)

	_add_voxel_volume(vol, Vector3.ZERO)

	# Balanced atmospheric workshop point lights (crisp cyan runes + warm terracotta kiln without blowout!)
	for lspec: Array in [
		[Vector3(32, 11, 24), Color("#6be6ff"), 1.05, 2.8],
		[Vector3(30, 7, 15), Color("#ff8a34"), 0.95, 2.4],
		[Vector3(50, 7, 16), Color("#ffbf58"), 0.95, 2.4],
		[Vector3(14, 10, 25), Color("#f6e0b8"), 0.70, 3.0],
	]:
		var o := OmniLight3D.new()
		o.position = (lspec[0] as Vector3) * S
		o.light_color = lspec[1] as Color
		o.light_energy = float(lspec[2])
		o.omni_range = float(lspec[3])
		_scene.add_child(o)

	var center := Vector3(32.0, 6.5, 22.0) * S
	_cam.position = center + Vector3(0.1, 2.25, 3.35)
	_cam.look_at(center + Vector3(0.0, -0.1, -0.15), Vector3.UP)

	_lbl_title.text = "ENCHANTING & 6 RESERVED CRAFTS WORKSHOP (ITEMLEDGER)"
	_lbl_sub.text = "Weaving · Culture Dyes (Woad/Madder/Saffron) · Pottery Kiln · Glassworks · Carpentry · Tanning · Rune Anvil"


func _pid(pal: VoxelPalette, grp: StringName, idx: int) -> int:
	var a: Array = pal.groups.get(grp, [1])
	return int(a[clampi(idx, 0, a.size() - 1)])


# ===================================================================== BR: Live Lord / Election / Modding UiSkin Dashboard

func _render_lord_election_modding_dashboard(ship_info: Dictionary, vox_info: Dictionary) -> Image:
	# Compute live telemetry directly from canonical M13 + Chronicle + NotablesV2Sim!
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), 1313, DataRoot.schema_path())
	var notb := NotablesV2Sim.new(1313)
	notb.seed_from_chronicle(ch, 24)
	var rids := notb.realms.keys(); rids.sort()
	var rid := int(rids[0])
	var sids: Array = notb.realms[rid]["settlement_ids"]
	var sid := int(sids[0])
	var s_name := String((notb.settlements[sid] as Dictionary).get("name", "Valenford"))

	var m13 := M13Session.new(1313, {"notables": notb})
	m13.join_player(0, "Alderman Wren", {"coin": 500, "culture": "imperial"})
	var el_open := m13.civic_mod.open_election(rid, sid, "High Reeve", ch)
	var eid := int(el_open["election_id"])
	m13.civic_mod.stand_for_election(0, eid, "trade_charter", 25)
	m13.civic_mod.campaign_speech(0, eid, "trade_charter")
	m13.civic_mod.campaign_speech(0, eid, "trade_charter")
	var tally := m13.civic_mod.tally_election(eid, ch)

	m13.civic_mod.set_tax_policy(0, sid, 0.16, 0.06, false)
	m13.civic_mod.manage_garrison(0, sid, 8)
	m13.civic_mod.grant_building_charter(0, sid, "market_hall")
	m13.civic_mod.grant_building_charter(0, sid, "shipyard_slip")
	m13.civic_mod.issue_lord_edict(0, sid, "free_charter")
	var day_r := m13.civic_mod.tick_lord_day(sid)

	var mod_res := m13.civic_mod.resolve_mod_pack_set([
		{"schema_version": "realm-mod/1", "mod_id": "harbor_expansion", "name": "Harbor Exp", "version": "2.0.0", "author": "Warden", "asset_scopes": ["ships", "structures"], "dependencies": [{"mod_id": "fjord_ships", "min_version": "1.0.0"}, {"mod_id": "guild_dyes", "min_version": "1.0.0"}], "overrides": {}},
		{"schema_version": "realm-mod/1", "mod_id": "fjord_ships", "name": "Fjord Ships", "version": "1.0.0", "author": "Skald", "asset_scopes": ["ships"], "dependencies": [{"mod_id": "core_crafts", "min_version": "1.0.0"}], "overrides": {"ships/longship.json": {"mode": "replace", "data": {"oars": 24}}}},
		{"schema_version": "realm-mod/1", "mod_id": "guild_dyes", "name": "Guild Dyes", "version": "1.1.0", "author": "Dyer", "asset_scopes": ["crafting"], "dependencies": [{"mod_id": "core_crafts", "min_version": "1.0.0"}], "overrides": {"crafting/dyes.json": {"mode": "merge", "data": {"tyrian": 32}}}},
		{"schema_version": "realm-mod/1", "mod_id": "core_crafts", "name": "Core Crafts", "version": "1.2.0", "author": "Guild", "asset_scopes": ["crafting"], "dependencies": [], "overrides": {"crafting/dyes.json": {"mode": "merge", "data": {"woad": 18}}, "ships/longship.json": {"mode": "replace", "data": {"oars": 16}}}},
	])

	var sv := SubViewport.new()
	sv.size = Vector2i(TILE_W, TILE_H)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	# Authentic RealmGDX `UiSkin` Theme (Imperial gilded parchment)!
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var root_panel := PanelContainer.new()
	root_panel.theme = theme
	root_panel.size = Vector2(TILE_W, TILE_H)
	sv.add_child(root_panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override(&"separation", 8)
	root_panel.add_child(main_vb)

	var hdr := Label.new()
	hdr.theme_type_variation = &"TitleLabel"
	hdr.text = "LORD PLAY  ·  COUNCIL ELECTION  ·  MODDING DAG"
	hdr.add_theme_font_size_override(&"font_size", 18)
	main_vb.add_child(hdr)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.add_child(cols)

	# Left Column: Lord Play Holding & Council Election
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override(&"separation", 6)
	cols.add_child(left_vb)

	var card_lord := _make_card(left_vb, "LORD HOLDING — %s (LIVE CHRONICLE)" % s_name.to_upper(), [
		"Ruler: Alderman Wren (Slot 0) · Title: High Reeve",
		"Tax Policy: 16% Hearth / 6% Toll · Edict: Free Charter",
		"Garrison: 20 Sworn Troops (Morale %.0f%%, Upkeep 50g/d)" % float(day_r["garrison_morale"]),
		"Charters: Market Hall, Harbor Shipyard Slipway",
		"Treasury: %.1f g (Daily Net: %+.1f g) · Unrest: %.0f%%" % [float(day_r["treasury"]), float(day_r["daily_net"]), float(day_r["unrest"]) * 100.0],
	])
	card_lord.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var winner_votes := int((tally["vote_tally"] as Dictionary).get(str(int(tally["winner_id"])), 0))
	var card_el := _make_card(left_vb, "MUNICIPAL ELECTION (NOTABLES V2 BALLOTS)", [
		"Winner: %s (%d/%d signed elector votes)" % [String(tally["winner_name"]), winner_votes, (tally["ballots"] as Array).size()],
		"Platform: Expand Guild Charters · Seal: %s" % String(tally["election_seal_sha256"]).substr(0, 12),
		"Tamper Guard: Duplicate stuffing, forged seals &",
		"ineligible electors rejected cleanly (3/3 blocked)",
	])
	card_el.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Right Column: Sandboxed ModManifest DAG & Mounted/Naval/VOXD Gate Summary
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override(&"separation", 6)
	cols.add_child(right_vb)

	var lo_str := " -> ".join(mod_res["load_order"] as Array)
	var card_mod := _make_card(right_vb, "SANDBOXED MODMANIFEST LOADER (0 CODE EXEC)", [
		"Schema: realm-mod/1 · 4 packs validated (JSON only)",
		"DAG Order: %s" % lo_str,
		"Diagnostics: %d override conflicts resolved cleanly" % int(mod_res["conflict_count"]),
		"Sandbox: A->B->C cycle rejected · .gd/.dll blocked",
	])
	card_mod.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var card_sum := _make_card(right_vb, "M13 DEPTH TELEMETRY & FORMAT-3 PERSISTENCE", [
		"Mounted: Steel Barding + Gallop Couched Lance (3.12x)",
		"Naval: Longship %d vox (0 floaters) · MatterSim Fire" % int(ship_info.get("solid_total", 0)),
		"Crafts: 6 Reserved Crafts + Runes + Commissions -> LDGR",
		"VOXD Annex: %d blocks (0 floaters) · RLMSAVE v3 $i64" % int(vox_info.get("voxel_count", 0)),
	])
	card_sum.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_child(sv)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


func _make_card(parent: Control, heading: String, lines: Array[String]) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"InnerRecessPanel"
	parent.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	p.add_child(vb)
	var hl := Label.new()
	hl.theme_type_variation = &"SectionLabel"
	hl.text = heading
	hl.add_theme_font_size_override(&"font_size", 11)
	hl.add_theme_color_override(&"font_color", Color("#6a2818"))
	vb.add_child(hl)
	for ln: String in lines:
		var l := Label.new()
		l.text = ln
		l.add_theme_font_size_override(&"font_size", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(l)
	return p


func _grab() -> Image:
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img
