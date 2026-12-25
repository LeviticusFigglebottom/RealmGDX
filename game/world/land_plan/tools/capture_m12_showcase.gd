extends SceneTree
## M12 LandPlan, Staged Construction, Signage, Monster-Tribe Architecture & Mobile Settlements Showcase
## Renders a Vulkan Forward+ 1600x900 2x2 showcase PNG:
##   Top-Left:     LandPlan Hedgerow Farm, Orchard, Sheep Pasture & Crossroads Signage
##   Top-Right:    Staged Construction (3-Storey Timber Scaffold + Crane vs Finished 3-Storey House)
##   Bottom-Left:  Monster-Tribe Architecture (Goblin Palisade Warren & Troll Cairn Bridge Den)
##   Bottom-Right: Migrating Steppe Riders Yurt & Covered-Wagon Camp (Laager + Tether Rail + Kurgan)
##
## Run (windowed Forward+, NOT --headless):
##   godot --path game --fixed-fps 30 --script res://world/land_plan/tools/capture_m12_showcase.gd
## Output:
##   game/world/land_plan/tests/results/m12_landplan_showcase.png (1600x900)

const VOX := 1.0 / 16.0
const OUT_W := 1600
const OUT_H := 900
const BANNER_H := 52
const PAD := 8
const TILE_W := 788
const TILE_H := 412
const PLAN_SEED := 1212
const WORLD_SEED := 1

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _hud: CanvasLayer
var _title_lbl: Label
var _sub_lbl: Label
var _accent: ColorRect


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sway_scale", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.44)

	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 1.65)

	_setup_tile_hud()
	_run.call_deferred()


func _setup_tile_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	root.add_child(_hud)
	var bar := ColorRect.new()
	bar.color = Color(0.08, 0.07, 0.06, 0.88)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -62
	bar.offset_bottom = 0
	_hud.add_child(bar)
	_accent = ColorRect.new()
	_accent.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_accent.offset_bottom = 3
	bar.add_child(_accent)
	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_lbl.offset_left = 14
	_title_lbl.offset_top = 7
	_title_lbl.offset_right = -14
	_title_lbl.offset_bottom = 34
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	bar.add_child(_title_lbl)
	_sub_lbl = Label.new()
	_sub_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_sub_lbl.offset_left = 14
	_sub_lbl.offset_top = 34
	_sub_lbl.offset_right = -14
	_sub_lbl.offset_bottom = 58
	_sub_lbl.add_theme_font_size_override("font_size", 12)
	_sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.79, 0.70))
	bar.add_child(_sub_lbl)


func _run() -> void:
	await process_frame
	print("Rendering M12 LandPlan 2x2 Visual Showcase (1600x900) ...")

	# Pull live Chronicle settlement name for authentic signage caption
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	var setts: Array = ch.get_settlements()
	var sid0: int = int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 1

	var tiles: Array[Image] = []

	# --------------------------------------------------------- Tile 0 (Top-Left): LandPlan + Crossroads Signage
	var vol0 := VoxelVolume.new()
	vol0.create(Vector3i(216, 92, 148))
	var lp_plan := LandPlan.plan_from_chronicle(ch, sid0, {"biome": &"temperate_meadow", "seed": PLAN_SEED})
	var lp_res := LandPlan.build(lp_plan, vol0, Vector3i(8, 14, 10))
	# Place Crossroads Fingerpost & Tavern Heraldic Signboard cleanly separated on adjacent verge lots!
	var fp_plan := SettlementSignage.bind_from_chronicle(ch, sid0, &"crossroads_fingerpost", {"biome": &"temperate_meadow", "seed": PLAN_SEED})
	var fp_res := SettlementSignage.build(fp_plan, vol0, Vector3i(162, 14, 82))
	var tv_plan := SettlementSignage.bind_from_chronicle(ch, sid0, &"tavern_heraldic_signboard", {"biome": &"temperate_meadow", "seed": PLAN_SEED})
	var tv_res := SettlementSignage.build(tv_plan, vol0, Vector3i(152, 14, 14))
	_fill_meadow_apron(vol0, lp_res["palette"], 14, 216, 148)
	await _reset_scene(Color(0.58, 0.74, 0.88), Color(1.0, 0.95, 0.84), Vector3(-40, 32, 0))
	var lights0: Array = []
	lights0.append_array(tv_res.get("lights", []))
	_add_volume_mesh(vol0, lights0)
	_caption(
		"LANDPLAN · Hedgerow Farm, Orchard, Sheep Pasture & Signage",
		"Arable wheat/crops · orchard · dry-stone wall & stile · bridged ditch · '%s' & '%s'" % [
			String(fp_res["display_title"]), String(tv_res["display_title"])],
		Color.html("#6aa84f")
	)
	tiles.append(await _capture(Vector3(100, 114, 246), Vector3(106, 20, 74)))

	# --------------------------------------------------------- Tile 1 (Top-Right): Staged Construction (Scaffold vs Finished 3-Storey)
	var vol1 := VoxelVolume.new()
	vol1.create(Vector3i(272, 198, 140))
	var sc2_plan := StagedConstruction.plan_for({"biome": &"temperate_meadow", "storeys": 3, "stage": StagedConstruction.STAGE_TIMBER_FRAME_SCAFFOLD, "seed": PLAN_SEED})
	var sc2_res := StagedConstruction.build(sc2_plan, vol1, Vector3i(8, 14, 12))
	var sc4_plan := StagedConstruction.plan_for({"biome": &"temperate_meadow", "storeys": 3, "stage": StagedConstruction.STAGE_COMPLETE, "seed": PLAN_SEED})
	var sc4_res := StagedConstruction.build(sc4_plan, vol1, Vector3i(140, 14, 12))
	_fill_meadow_apron(vol1, sc2_res["palette"], 14, 272, 140)
	await _reset_scene(Color(0.60, 0.74, 0.86), Color(1.0, 0.94, 0.82), Vector3(-36, 36, 0))
	var lights1: Array = []
	lights1.append_array(sc4_res.get("lights", []))
	_add_volume_mesh(vol1, lights1)
	_caption(
		"STAGED CONSTRUCTION · 3-Storey Timber Scaffold & Crane vs Complete",
		"Stage 2 frame, external scaffolding, ladders & crane  |  Stage 4 complete 3-storey (stairs y=6/46/86)",
		Color.html("#d4923a")
	)
	tiles.append(await _capture(Vector3(166, 168, 396), Vector3(136, 78, 66)))

	# --------------------------------------------------------- Tile 2 (Bottom-Left): Monster-Tribe Architecture (Goblin Warren + Troll Cairn)
	var vol2 := VoxelVolume.new()
	vol2.create(Vector3i(286, 132, 144))
	var gob_plan := MonsterArchitecture.plan_for({"type": &"goblin_palisade_warren", "biome": &"deepwood", "seed": PLAN_SEED})
	var gob_res := MonsterArchitecture.build(gob_plan, vol2, Vector3i(8, 14, 10))
	var trl_plan := MonsterArchitecture.plan_for({"type": &"troll_cairn_bridge_den", "biome": &"pine_upland", "seed": PLAN_SEED})
	var trl_res := MonsterArchitecture.build(trl_plan, vol2, Vector3i(142, 14, 10))
	_fill_meadow_apron(vol2, gob_res["palette"], 14, 286, 144)
	await _reset_scene(Color(0.30, 0.36, 0.44), Color(0.96, 0.84, 0.70), Vector3(-34, 28, 0), 0.56)
	var lights2: Array = []
	lights2.append_array(gob_res.get("lights", []))
	lights2.append_array(trl_res.get("lights", []))
	_add_volume_mesh(vol2, lights2)
	_caption(
		"MONSTER-TRIBE ARCHITECTURE · Goblin Palisade Warren & Troll Cairn Den",
		"Mismatched stakes, bone-fetish gate, lookout & mud dens  |  Megalith boulders, mossy lintel & trophy pile",
		Color.html("#b54834")
	)
	tiles.append(await _capture(Vector3(162, 128, 286), Vector3(143, 30, 68)))

	# --------------------------------------------------------- Tile 3 (Bottom-Right): Migrating Steppe Riders Yurt & Wagon Camp
	var vol3 := VoxelVolume.new()
	vol3.create(Vector3i(164, 100, 156))
	var ms_plan := MobileSettlement.plan_for({"seed": PLAN_SEED, "season": MobileSettlement.SEASON_SPRING})
	var ms_res := MobileSettlement.build(ms_plan, vol3, Vector3i(10, 14, 10))
	_fill_steppe_apron(vol3, ms_res["palette"], 14, 164, 156)
	await _reset_scene(Color(0.76, 0.74, 0.64), Color(1.0, 0.90, 0.72), Vector3(-34, 34, 0), 0.64)
	_add_volume_mesh(vol3, ms_res.get("lights", []))
	_caption(
		"MOBILE SETTLEMENT · Migrating Steppe Riders Yurt & Covered-Wagon Ring",
		"Khan's Great Yurt & felt bands · 4 laager wagons · tether rail · permanent kurgan · Spring->Winter route",
		Color.html("#c8762c")
	)
	tiles.append(await _capture(Vector3(146, 114, 256), Vector3(80, 16, 74)))

	# Compose exact 1600x900 2x2 showcase sheet
	var sheet := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color.html("#141210"))

	var banner_img := await _render_banner(OUT_W, BANNER_H)
	sheet.blit_rect(banner_img, Rect2i(0, 0, OUT_W, BANNER_H), Vector2i(0, 0))

	for i in 4:
		var img: Image = tiles[i].duplicate() as Image
		if img.get_width() != TILE_W or img.get_height() != TILE_H:
			img.resize(TILE_W, TILE_H, Image.INTERPOLATE_LANCZOS)
		var col := i % 2
		var row := i / 2
		var dx := PAD + col * (TILE_W + PAD)
		var dy := BANNER_H + PAD + row * (TILE_H + PAD)
		sheet.blit_rect(img, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(dx, dy))

	var out_dir := ProjectSettings.globalize_path("res://world/land_plan/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("m12_landplan_showcase.png")
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)


func _fill_meadow_apron(vol: VoxelVolume, pal: VoxelPalette, ground_air_y: int, sx: int, sz: int) -> void:
	var g_top: StringName = &"grass" if pal.groups.has(&"grass") else &"dirt"
	var g_sub: StringName = &"dirt" if pal.groups.has(&"dirt") else &"stone"
	for z in range(sz):
		for x in range(sx):
			if vol.get_voxel(x, ground_air_y - 1, z) == 0:
				vol.set_voxel(x, ground_air_y - 1, z, pal.pick(g_top, x, ground_air_y - 1, z))
				for y in range(2, ground_air_y - 1):
					if vol.get_voxel(x, y, z) == 0:
						vol.set_voxel(x, y, z, pal.pick(g_sub, x, y, z))


func _fill_steppe_apron(vol: VoxelVolume, pal: VoxelPalette, ground_air_y: int, sx: int, sz: int) -> void:
	var g_top: StringName = &"steppegrass" if pal.groups.has(&"steppegrass") else &"grass"
	var g_sub: StringName = &"chernozem" if pal.groups.has(&"chernozem") else &"dirt"
	for z in range(sz):
		for x in range(sx):
			if vol.get_voxel(x, ground_air_y - 1, z) == 0:
				vol.set_voxel(x, ground_air_y - 1, z, pal.pick(g_top, x, ground_air_y - 1, z))
				for y in range(2, ground_air_y - 1):
					if vol.get_voxel(x, y, z) == 0:
						vol.set_voxel(x, y, z, pal.pick(g_sub, x, y, z))


func _reset_scene(sky: Color, sun_col: Color, sun_rot: Vector3, amb_energy: float = 0.64) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.91, 0.85)
	e.ambient_light_energy = amb_energy
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	we.environment = e
	_scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_col
	sun.light_energy = 1.36
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	_scene.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.near = 0.05
	_cam.far = 360.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume_mesh(vol: VoxelVolume, lights: Array) -> void:
	var sz := vol.get_size()
	vol.bake_sky()
	var step := 64
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, sz.x), mini(z + step, sz.z)), VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)
	for i in mini(lights.size(), 10):
		var ld: Dictionary = lights[i]
		var l := OmniLight3D.new()
		l.position = (ld["pos"] as Vector3) * VOX
		l.light_color = ld.get("color", Color(1.0, 0.72, 0.36))
		l.light_energy = float(ld.get("energy", 1.4)) * 1.15
		l.omni_range = float(ld.get("range", 6.0))
		l.omni_attenuation = 1.15
		_scene.add_child(l)


func _caption(title: String, sub: String, accent: Color) -> void:
	_title_lbl.text = title
	_sub_lbl.text = sub
	_accent.color = accent


func _capture(eye_vox: Vector3, target_vox: Vector3) -> Image:
	_cam.position = eye_vox * VOX
	_cam.look_at(target_vox * VOX, Vector3.UP)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _render_banner(w: int, h: int) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.html("#1b1713")
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	var rule := ColorRect.new()
	rule.color = Color.html("#c88a36")
	rule.position = Vector2(0, h - 3)
	rule.size = Vector2(w, 3)
	sv.add_child(rule)
	var title_font := UiSkin.load_font("res://fonts/Cinzel-Bold.ttf")
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")

	var lbl := Label.new()
	lbl.text = "M12 LANDPLAN · STAGED CONSTRUCTION · SIGNAGE · MONSTER ARCHITECTURE · MOBILE SETTLEMENTS"
	lbl.position = Vector2(16, 12)
	lbl.size = Vector2(1140, 32)
	if title_font != null:
		lbl.add_theme_font_override("font", title_font)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color.html("#f4ead6"))
	sv.add_child(lbl)

	var sub := Label.new()
	sub.text = "Seed %d · 0 Floaters · 0 Overflow · 3-Storey Walkable · Format-3 $i64" % PLAN_SEED
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.position = Vector2(960, 15)
	sub.size = Vector2(w - 976, 28)
	if body_font != null:
		sub.add_theme_font_override("font", body_font)
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color.html("#d8c4a0"))
	sv.add_child(sub)

	root.add_child(sv)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img
