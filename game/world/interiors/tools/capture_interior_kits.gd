extends SceneTree
## Windowed Forward+ Vulkan Cutaway Isometric Diorama Sheet for Procedural Interior Furnishing Kits
## & Personality-Driven Clutter (`game/world/interiors/`).
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/interiors/tools/capture_interior_kits.gd
##
## Output:
##   game/world/interiors/tests/results/interior_kits_sheet.png (exact 1600x900, 3x2 grid of 6 cozy
##   cutaway isometric interiors showcasing Poor/Modest/Wealthy tiers, 5 biomes, all 16 FurnitureOps,
##   and personality-driven clutter props with warm hearth/lantern lighting).

const VOX := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HEADER_H := 44
const PAD_X := 7
const PAD_Y := 8
const COLS := 3
const ROWS := 2
const TILE_W := 524   # 3 * 524 + 4 * 7 = 1600
const TILE_H := 416   # 44 + 2 * 416 + 3 * 8 = 900
const RENDER_W := 1048
const RENDER_H := 832

const SHOWCASE: Array[Dictionary] = [
	{
		archetype = &"cottage_living",
		biome = &"temperate_meadow",
		wealth = &"poor",
		traits = {},
		seed = 1011,
		title = "1. Cottage Living · Poor",
		tag = "meadow · hearth, straw cot & hutch",
		accent = Color("#c89852"),
		bg = Color(0.11, 0.10, 0.09),
	},
	{
		archetype = &"tavern_common",
		biome = &"mixed_forest",
		wealth = &"modest",
		traits = {Kind = 80},
		seed = 2022,
		title = "2. Tavern Common · Modest",
		tag = "forest · Kind +80 · bar, kegs, feast",
		accent = Color("#d88642"),
		bg = Color(0.10, 0.09, 0.08),
	},
	{
		archetype = &"smithy_workshop",
		biome = &"pine_upland",
		wealth = &"modest",
		traits = {Bold = 85},
		seed = 3033,
		title = "3. Smithy Workshop · Modest",
		tag = "pine_upland · Bold +85 · forge & arms",
		accent = Color("#e06a32"),
		bg = Color(0.09, 0.10, 0.12),
	},
	{
		archetype = &"scholar_study",
		biome = &"lakeland",
		wealth = &"wealthy",
		traits = {Ambitious = 85},
		seed = 4044,
		title = "4. Scholar Study · Wealthy",
		tag = "lakeland · Ambitious +85 · alembic",
		accent = Color("#58b6b8"),
		bg = Color(0.08, 0.10, 0.11),
	},
	{
		archetype = &"chapel_nave",
		biome = &"deepwood",
		wealth = &"wealthy",
		traits = {Pious = 85},
		seed = 5055,
		title = "5. Chapel Nave · Wealthy",
		tag = "deepwood · Pious +85 · stained glass",
		accent = Color("#7ab872"),
		bg = Color(0.08, 0.10, 0.09),
	},
	{
		archetype = &"noble_solar",
		biome = &"temperate_meadow",
		wealth = &"wealthy",
		traits = {Greedy = 85, Bold = 85},
		seed = 6066,
		title = "6. Noble Solar · Wealthy",
		tag = "meadow · Greedy+Bold · canopy, gold",
		accent = Color("#e2b84a"),
		bg = Color(0.11, 0.09, 0.09),
	},
]

var _out_dir := ""
var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("VoxelVolume GDExtension not loaded; run --headless --import first.")
		quit(1)
		return

	_out_dir = ProjectSettings.globalize_path("res://world/interiors/tests/results")
	DirAccess.make_dir_recursive_absolute(_out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_mat.set_shader_parameter(&"sway_scale", 0.0)

	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 1.85)

	_set_shader_globals()
	await process_frame
	print("=== INTERIOR FURNISHING KITS CUTAWAY DIORAMA CAPTURE (1600x900) ===")

	var tile_textures: Array[ImageTexture] = []
	for i in SHOWCASE.size():
		var item: Dictionary = SHOWCASE[i]
		print("  [%d/6] Rendering %-28s (%s / %s) ..." % [i + 1, String(item.title), String(item.biome), String(item.wealth)])
		var img := await _render_diorama_tile(item)
		img.resize(TILE_W, TILE_H, Image.INTERPOLATE_LANCZOS)
		tile_textures.append(ImageTexture.create_from_image(img))

	await _compose_and_save_sheet(tile_textures)
	print("INTERIOR FURNISHING KITS DIORAMA SHEET: DONE")
	quit(0)


func _set_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"cloud_offset", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.25, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.78, 0.46).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.24, 0.34, 0.50))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.62, 0.56))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 1.05))


func _render_diorama_tile(cfg: Dictionary) -> Image:
	var plan := InteriorKitAssembler.plan_room({
		archetype = cfg.archetype,
		biome = cfg.biome,
		wealth = cfg.wealth,
		facing = Vector3i(0, 0, 1),
		seed = int(cfg.seed),
		traits = cfg.traits,
		cutaway = true,
	})
	var res := InteriorKitAssembler.build_room(plan)
	var vol: VoxelVolume = res.volume
	var o: Vector3i = res.lot_origin
	var lot: Vector3i = res.lot_size

	var svp := SubViewport.new()
	svp.size = Vector2i(RENDER_W, RENDER_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var scene := Node3D.new()
	svp.add_child(scene)

	var env_node := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = cfg.bg as Color
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.89, 0.80)
	e.ambient_light_energy = 0.40
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.03
	e.glow_enabled = true
	e.glow_intensity = 0.22
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 1.35
	env_node.environment = e
	scene.add_child(env_node)

	# Crisp isometric key light angled from South-East/above so N & W walls + furniture catch sculpted relief
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color(0.96, 0.92, 0.86)
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	sun.shadow_bias = 0.03
	scene.add_child(sun)

	# Soft cool rim fill from opposite side so shadowed corners stay legible and warm-vs-cool contrast pops
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-34, -125, 0)
	fill.light_color = Color(0.68, 0.78, 0.94)
	fill.light_energy = 0.24
	fill.shadow_enabled = false
	scene.add_child(fill)

	# Bake sky occlusion & build chunk meshes
	vol.bake_sky()
	var step := 64
	for z in range(o.z, o.z + lot.z, step):
		for x in range(o.x, o.x + lot.x, step):
			var m := vol.build_mesh(
				Vector2i(x, z),
				Vector2i(mini(x + step, o.x + lot.x), mini(z + step, o.z + lot.z)),
				VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			scene.add_child(mi)

	# Warm hearth, forge, candelabra & sconce OmniLight3D pools directly from room telemetry!
	var lights: Array = res.lights
	for li in mini(lights.size(), 10):
		var ld: Dictionary = lights[li]
		var l := OmniLight3D.new()
		l.position = (ld.pos as Vector3) * VOX
		match StringName(ld.get("kind", &"LAMP")):
			&"FIRE":
				l.light_color = Color(1.0, 0.50, 0.18)
				l.light_energy = float(ld.get("energy", 2.0)) * 0.88
				l.omni_range = float(ld.get("range", 6.5)) * 1.10
			&"COLD":
				l.light_color = Color(0.62, 0.94, 0.88)
				l.light_energy = float(ld.get("energy", 1.4)) * 0.82
				l.omni_range = float(ld.get("range", 5.5))
			_:
				l.light_color = Color(1.0, 0.78, 0.44)
				l.light_energy = float(ld.get("energy", 1.2)) * 0.65
				l.omni_range = float(ld.get("range", 5.0)) * 1.05
		l.omni_attenuation = 1.18
		l.shadow_enabled = li < 2
		scene.add_child(l)

	# Soft overhead warm interior bounce light centered in room so cozy textures gleam
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(o.x + lot.x * 0.48, o.y + 28.0, o.z + lot.z * 0.46) * VOX
	bounce.light_color = Color(1.0, 0.86, 0.68)
	bounce.light_energy = 0.42
	bounce.omni_range = 7.5
	bounce.omni_attenuation = 1.05
	scene.add_child(bounce)

	# Isometric cutaway camera looking from South-East (+X, +Y, +Z) cleanly into the room!
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.05
	cam.far = 200.0
	scene.add_child(cam)
	cam.make_current()

	var center := Vector3(float(o.x) + float(lot.x) * 0.49, float(o.y) + 12.5, float(o.z) + float(lot.z) * 0.48)
	var iso_dir := Vector3(0.76, 0.72, 0.80).normalized()
	var dist := 152.0
	cam.position = (center + iso_dir * dist) * VOX
	cam.look_at((center + Vector3(-1.0, -3.2, 0.8)) * VOX, Vector3.UP)

	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


func _compose_and_save_sheet(tile_textures: Array[ImageTexture]) -> void:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100e")
	bg.size = Vector2(CAP_W, CAP_H)
	svp.add_child(bg)

	var title_font := UiSkin.load_font("res://fonts/Cinzel-Bold.ttf")
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")

	# Header bar
	var hdr := ColorRect.new()
	hdr.color = Color("#1a1612")
	hdr.position = Vector2.ZERO
	hdr.size = Vector2(CAP_W, HEADER_H)
	bg.add_child(hdr)

	var hdr_rule := ColorRect.new()
	hdr_rule.color = Color("#d8a84a")
	hdr_rule.position = Vector2(0, HEADER_H - 2)
	hdr_rule.size = Vector2(CAP_W, 2)
	hdr.add_child(hdr_rule)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "PROCEDURAL ROOM-SLOT INTERIORS & PERSONALITY CLUTTER"
	hdr_lbl.position = Vector2(14, 8)
	hdr_lbl.size = Vector2(920, 30)
	if title_font != null:
		hdr_lbl.add_theme_font_override(&"font", title_font)
	hdr_lbl.add_theme_font_size_override(&"font_size", 20)
	hdr_lbl.add_theme_color_override(&"font_color", Color("#f6edd8"))
	hdr.add_child(hdr_lbl)

	var hdr_sub := Label.new()
	hdr_sub.text = "16 FurnitureOps · 8 Archetypes · 6 Biomes · 3 Wealth Tiers · 6 Traits · 0 Floaters · RigActor Walkable"
	hdr_sub.position = Vector2(720, 12)
	hdr_sub.size = Vector2(CAP_W - 736, 26)
	hdr_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if body_font != null:
		hdr_sub.add_theme_font_override(&"font", body_font)
	hdr_sub.add_theme_font_size_override(&"font_size", 14)
	hdr_sub.add_theme_color_override(&"font_color", Color("#e5c274"))
	hdr.add_child(hdr_sub)

	# 3x2 grid of cutaway diorama panels with crisp framed caption strips
	for i in mini(tile_textures.size(), COLS * ROWS):
		var col := i % COLS
		var row := i / COLS
		var tx := PAD_X + col * (TILE_W + PAD_X)
		var ty := HEADER_H + PAD_Y + row * (TILE_H + PAD_Y)

		var frame := ColorRect.new()
		frame.color = Color("#2e261e")
		frame.position = Vector2(tx - 1, ty - 1)
		frame.size = Vector2(TILE_W + 2, TILE_H + 2)
		bg.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = tile_textures[i]
		tr.position = Vector2(tx, ty)
		tr.size = Vector2(TILE_W, TILE_H)
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		bg.add_child(tr)

		var item: Dictionary = SHOWCASE[i]
		var badge_col: Color = item.accent

		var strip_h := 36
		var strip := ColorRect.new()
		strip.color = Color(0.07, 0.06, 0.055, 0.90)
		strip.position = Vector2(tx, ty + TILE_H - strip_h)
		strip.size = Vector2(TILE_W, strip_h)
		bg.add_child(strip)

		var bar := ColorRect.new()
		bar.color = badge_col
		bar.position = Vector2(0, 0)
		bar.size = Vector2(5, strip_h)
		strip.add_child(bar)

		var top_line := ColorRect.new()
		top_line.color = badge_col.darkened(0.35)
		top_line.position = Vector2(0, 0)
		top_line.size = Vector2(TILE_W, 1)
		strip.add_child(top_line)

		var t_lbl := Label.new()
		t_lbl.text = String(item.title)
		t_lbl.position = Vector2(11, 0)
		t_lbl.size = Vector2(228, strip_h)
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if title_font != null:
			t_lbl.add_theme_font_override(&"font", title_font)
		t_lbl.add_theme_font_size_override(&"font_size", 13)
		t_lbl.add_theme_color_override(&"font_color", Color("#faf2df"))
		strip.add_child(t_lbl)

		var b_lbl := Label.new()
		b_lbl.text = String(item.tag)
		b_lbl.position = Vector2(218, 0)
		b_lbl.size = Vector2(TILE_W - 228, strip_h)
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b_lbl.clip_text = true
		if body_font != null:
			b_lbl.add_theme_font_override(&"font", body_font)
		b_lbl.add_theme_font_size_override(&"font_size", 12)
		b_lbl.add_theme_color_override(&"font_color", badge_col.lightened(0.32))
		strip.add_child(b_lbl)

	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet_img := svp.get_texture().get_image()
	sheet_img.convert(Image.FORMAT_RGB8)
	var out_path := _out_dir.path_join("interior_kits_sheet.png")
	sheet_img.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet_img.get_width(), sheet_img.get_height()])
	svp.queue_free()
	await process_frame
