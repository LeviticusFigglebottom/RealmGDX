extends SceneTree
## Windowed 6-seed M4 Dungeon Contact Sheet Capture (Cutaway + Hero Room paired views).
## Run (windowed, NOT --headless):
##   godot --path spikes/m4_dungeon --fixed-fps 30 --script res://tools/capture_dungeon_sheet.gd
## Output: spikes/m4_dungeon/results/dungeon_sheet.png (1920 x 1080)

const S := 1.0 / 16.0
const EYE := 21.5
const TILE_W := 480
const TILE_H := 360
const SEEDS := [
	{seed = 4001, biome = &"lakeland",         theme = &"reliquary"},
	{seed = 4002, biome = &"mixed_forest",     theme = &"crypt"},
	{seed = 4003, biome = &"pine_upland",      theme = &"strongroom"},
	{seed = 4004, biome = &"deepwood",         theme = &"reliquary"},
	{seed = 4005, biome = &"temperate_meadow", theme = &"crypt"},
	{seed = 4006, biome = &"underdeep",        theme = &"strongroom"},
]

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _water_mat: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _hud_label: Label


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(TILE_W * 2, TILE_H * 2))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_set_water_shader_globals()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.50)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 2.4)
	_water_mat = WaterStyle.material(&"reliquary")

	var hud := CanvasLayer.new()
	root.add_child(hud)
	var bar := ColorRect.new()
	bar.color = Color(0.04, 0.05, 0.08, 0.86)
	bar.position = Vector2(0, 0)
	bar.size = Vector2(TILE_W * 2, 42)
	hud.add_child(bar)
	_hud_label = Label.new()
	_hud_label.position = Vector2(14, 7)
	_hud_label.add_theme_font_size_override(&"font_size", 21)
	_hud_label.add_theme_color_override(&"font_color", Color(0.96, 0.91, 0.78))
	hud.add_child(_hud_label)

	var sheet := Image.create(TILE_W * 4, TILE_H * 3, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.05, 0.06, 0.09))

	for i in SEEDS.size():
		var cfg: Dictionary = SEEDS[i]
		var plan := DungeonGrammar.generate(int(cfg.seed), cfg.biome, cfg.theme)
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		var vol: VoxelVolume = built.volume
		var row := i / 2
		var pair_col := i % 2
		var x_cut := pair_col * 2 * TILE_W
		var x_hero := (pair_col * 2 + 1) * TILE_W
		var y_dst := row * TILE_H

		# 1. Hero Room interior perspective view (before slicing the roof!).
		vol.bake_sky()
		await _setup_scene(false)
		_add_volume(vol)
		_add_doors(built)
		_add_water_pools(built)
		_add_dungeon_lights(built, false)
		_add_scale_figure(built)
		_aim_hero_camera(built)
		_hud_label.text = "Seed %d | %s | HERO: %s" % [int(cfg.seed), String(cfg.biome), String(cfg.theme).to_upper()]
		var img_hero := await _grab(TILE_W, TILE_H)
		sheet.blit_rect(img_hero, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(x_hero, y_dst))

		# 2. Top-down cutaway overview (slice roof off above upper-tier mid-wall so all rooms/stairs/loops/doors read!).
		var cut_vol := VoxelVolume.new()
		var sz := vol.get_size()
		cut_vol.create(sz)
		(built.pal as VoxelPalette).apply_to(cut_vol)
		cut_vol.set_data(vol.get_data())
		var cut_y := 64
		cut_vol.fill_box(Vector3i(0, cut_y, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
		cut_vol.bake_sky()
		await _setup_scene(true)
		_add_volume(cut_vol)
		_add_doors(built)
		_add_water_pools(built)
		_add_dungeon_lights(built, true)
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = 268.0 * S
		_cam.position = Vector3(160.0, 140.0, 194.0) * S
		_cam.look_at(Vector3(160.0, 28.0, 160.0) * S, Vector3.UP)
		_hud_label.text = "Seed %d CUTAWAY (%s) | %d rooms, %d stairs, %d doors" % [
			int(cfg.seed), String(cfg.biome), (built.rooms as Dictionary).size(),
			(built.stair_links as Array).size(), (built.doors as Array).size()]
		var img_cut := await _grab(TILE_W, TILE_H)
		sheet.blit_rect(img_cut, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(x_cut, y_dst))

	_draw_grid_borders(sheet, TILE_W, TILE_H)
	var out_path := "res://results/dungeon_sheet.png"
	sheet.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))
	quit(0)


func _set_water_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.55, 1.2))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.8, 0.5))
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.25, 0.92, 0.25).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.48))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.32, 0.48, 0.56))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.88, 0.92, 0.85, 0.85))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)


func _setup_scene(is_cutaway: bool) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c101a") if is_cutaway else Color("#04060b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5b6d8f") if is_cutaway else Color("#25344d")
	env.ambient_light_energy = 0.72 if is_cutaway else 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.4
	env.glow_enabled = true
	env.glow_mix = 0.10
	if not is_cutaway:
		# STYLE_RULES L3: subtle atmospheric depth in Hero Rooms so warm/cold pools & skylight shafts pop!
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.008
		env.volumetric_fog_albedo = Color("#243044")
		env.volumetric_fog_emission = Color("#05080f")
		env.volumetric_fog_emission_energy = 0.35
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 32, 0) if is_cutaway else Vector3(-55, 25, 0)
	sun.light_color = Color("#dce6ff") if is_cutaway else Color("#b8ccff")
	sun.light_energy = 1.10 if is_cutaway else 0.14
	sun.shadow_enabled = is_cutaway
	_scene.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.near = 0.05
	_cam.far = 200.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume(vol: VoxelVolume) -> void:
	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
		_scene.add_child(mi)


func _add_doors(built: Dictionary) -> void:
	var door_spots: Array = built.anchors.get("doors", [])
	if door_spots.is_empty():
		return
	var db := DoorBuilder.new(built.pal)
	for spot: Dictionary in door_spots:
		var dd := DungeonDoor.new()
		_scene.add_child(dd)
		dd.setup(spot, db, _mat, (spot.hinge as Vector3) * S)


func _add_water_pools(built: Dictionary) -> void:
	var pools: Array = built.get("water_pools", [])
	if pools.is_empty():
		return
	var wf := DungeonGrammar.build_water_field(built, S)
	var mesh := wf.build_liquid_mesh(8)
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for si in mesh.get_surface_count():
			mi.set_surface_override_material(si, _water_mat)
		_scene.add_child(mi)


func _add_dungeon_lights(built: Dictionary, is_cutaway: bool) -> void:
	var anchors: Dictionary = built.anchors
	var hr: Dictionary = built.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = hr.floor_y
	var hcx: float = (hlo.x + hhi.x) * 0.5
	var hcz: float = (hlo.z + hhi.z) * 0.5

	var add_omni := func(vpos: Vector3, col: Color, energy: float, rng: float) -> void:
		var l := OmniLight3D.new()
		l.position = vpos * S
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng
		l.omni_attenuation = 1.35
		_scene.add_child(l)

	if is_cutaway:
		for rid: StringName in built.rooms:
			var r: Dictionary = built.rooms[rid]
			var cx: float = (float(r.lo.x) + float(r.hi.x)) * 0.5
			var cz: float = (float(r.lo.z) + float(r.hi.z)) * 0.5
			var col := Color("#9ae0cc") if (rid == &"hero_room" and built.plan.theme_kind != &"strongroom") else Color("#ffa85a")
			add_omni.call(Vector3(cx, r.floor_y + 24, cz), col, 1.9 if rid == &"hero_room" else 1.25, 8.0)
		# Highlight real warm braziers in cutaways (so Crypt's warm squatter campfire reads unmistakably!)
		for p: Vector3 in anchors.get("braziers", []):
			add_omni.call(p + Vector3(0, 4, 0), Color("#ff7626"), 3.8, 6.5)
	else:
		# Real anchored dungeon lighting ONLY — rich dark-vs-warm contrast (STYLE_RULES C2 / L1)!
		for p: Vector3 in anchors.get("braziers", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p + Vector3(0, 5, 0), Color("#ff7e2e"), 3.8, 9.0)
		for p: Vector3 in anchors.get("lamps", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#ffc26a"), 2.1, 8.0)
		for p: Vector3 in anchors.get("cold", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#7ee4cc"), 2.3, 8.5)
		for p: Vector3 in anchors.get("torches", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#ff9442"), 1.6, 6.0)
		for p: Vector3 in anchors.get("candles", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p + Vector3(0, 2, 0), Color("#ffb454"), 0.85, 3.8)
		for p: Vector3 in anchors.get("fungus", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#3ce8cc"), 1.25, 4.2)
		if anchors.get("shaft", Vector3i.ZERO) != Vector3i.ZERO:
			var spot := SpotLight3D.new()
			spot.position = Vector3(hcx - 8, hhi.y + 10, hcz - 6) * S
			spot.light_color = Color("#d8ecff")
			spot.light_energy = 4.6
			spot.spot_range = 15.0
			spot.spot_angle = 26.0
			spot.spot_angle_attenuation = 0.7
			spot.shadow_enabled = true
			_scene.add_child(spot)
			spot.look_at(Vector3(hcx, hfy, hcz) * S, Vector3.UP)


func _add_scale_figure(built: Dictionary) -> void:
	var hp: Vector3i = built.hero_room_pos
	var hr: Dictionary = built.rooms[&"hero_room"]
	var hcx: float = (float(hr.lo.x) + float(hr.hi.x)) * 0.5
	var hcz: float = (float(hr.lo.z) + float(hr.hi.z)) * 0.5
	var vpos := Vector3(hp.x + 0.5, hp.y, hp.z + 0.5) * S
	var look_dx := hcx - float(hp.x)
	var look_dz := hcz - float(hp.z)
	if built.plan.theme_kind == &"crypt":
		var along_x: bool = int(hr.hero_axis) == 0
		var oss_end: int = int(hr.get("ossuary_end", 1))
		look_dx = float(oss_end) if along_x else 0.0
		look_dz = 0.0 if along_x else float(oss_end)
	var a := RigWorld.spawn_actor(_scene, vpos, atan2(look_dx, look_dz), _mat, _glow, RigParts.villager(RigWorld.look(1)), &"blade", 9001)
	a.standalone = false
	a.tick(0.016)


func _aim_hero_camera(built: Dictionary) -> void:
	var hr: Dictionary = built.rooms[&"hero_room"]
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var fy: int = hr.floor_y
	var cx: float = (lo.x + hi.x) * 0.5
	var cz: float = (lo.z + hi.z) * 0.5
	var along_x: bool = int(hr.hero_axis) == 0
	var theme: StringName = built.plan.theme_kind
	var vol: VoxelVolume = built.volume

	var candidates: Array[Vector3] = []
	var target := Vector3(cx, fy + 12.0, cz)
	if theme == &"reliquary":
		# Elevated center-nave view framing BOTH wide flooded teal basins, central causeway, open gold chest & flank explorer!
		if along_x:
			candidates = [Vector3(cx - 46.0, fy + 33.0, cz - 1.0), Vector3(cx - 42.0, fy + 30.0, cz - 1.0)]
			target = Vector3(cx + 2.0, fy + 5.0, cz + 2.0)
		else:
			candidates = [Vector3(cx - 1.0, fy + 33.0, cz - 46.0), Vector3(cx - 1.0, fy + 30.0, cz - 42.0)]
			target = Vector3(cx + 2.0, fy + 5.0, cz + 2.0)
	elif theme == &"crypt":
		# Aim toward the 100%-intact ossuary end wall, framing warm squatter's campfire + sarcophagi + skull wall!
		var oss_end: int = int(hr.get("ossuary_end", 1))
		var camp: Vector3i = hr.get("squatter_camp", Vector3i(int(cx), fy, int(cz)))
		if along_x:
			var side_z: float = -10.0 if float(camp.z) > cz else 10.0
			var cam_x: float = cx - float(oss_end) * 48.0
			candidates = [Vector3(cam_x, fy + 30.0, cz + side_z), Vector3(cam_x, fy + 30.0, cz - side_z)]
			target = Vector3(cx + float(oss_end) * 44.0, fy + 13.0, cz - side_z * 0.35)
		else:
			var side_x: float = -10.0 if float(camp.x) > cx else 10.0
			var cam_z: float = cz - float(oss_end) * 48.0
			candidates = [Vector3(cx + side_x, fy + 30.0, cam_z), Vector3(cx - side_x, fy + 30.0, cam_z)]
			target = Vector3(cx - side_x * 0.35, fy + 13.0, cz + float(oss_end) * 44.0)
	else:  # strongroom
		# Elevated diagonal on the (+X / +Z) side looking directly into the open gold chest + explorer beside dais!
		if along_x:
			candidates = [Vector3(cx + 42.0, fy + 28.0, cz + 15.0), Vector3(cx + 38.0, fy + 26.0, cz - 15.0)]
			target = Vector3(cx - 2.0, fy + 11.0, cz - 2.0)
		else:
			candidates = [Vector3(cx + 15.0, fy + 28.0, cz + 42.0), Vector3(cx - 15.0, fy + 26.0, cz + 38.0)]
			target = Vector3(cx - 2.0, fy + 11.0, cz - 2.0)

	var eye := candidates[0]
	for c: Vector3 in candidates:
		if vol.get_voxel(int(c.x), int(c.y), int(c.z)) == 0:
			eye = c
			break
	_cam.position = eye * S
	_cam.look_at(target * S, Vector3.UP)


func _grab(w: int, h: int) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


func _draw_grid_borders(img: Image, tw: int, th: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var subtle := Color(0.18, 0.22, 0.30)
	var strong := Color(0.75, 0.65, 0.45)
	for x in w:
		for ry: int in [th, th * 2]:
			for dy in range(-1, 2):
				img.set_pixel(x, clampi(ry + dy, 0, h - 1), strong)
	for y in h:
		for rx: int in [tw, tw * 2, tw * 3]:
			var col := strong if rx == tw * 2 else subtle
			for dx in range(-1, 2):
				img.set_pixel(clampi(rx + dx, 0, w - 1), y, col)
