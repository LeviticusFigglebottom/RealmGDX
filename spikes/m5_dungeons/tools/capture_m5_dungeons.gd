extends SceneTree
## Windowed Forward+ M5 Mission-Graph Dungeon Captures.
## Run (windowed, NOT --headless):
##   godot --path spikes/m5_dungeons --fixed-fps 30 --script res://tools/capture_m5_dungeons.gd
##
## Outputs:
##   1. spikes/m5_dungeons/results/dungeon_12_sheet.png       (1920 x 1260, 4x3 M5 Exit 12-Dungeon Contact Sheet)
##   2. spikes/m5_dungeons/results/dungeon_eras_mechanics.png (1920 x 1080, 3x2 Hero Templates + 2-Layer Era Contrast + Mechanics)

const S := 1.0 / 16.0
const SHEET12_TILE_W := 480
const SHEET12_TILE_H := 420
const SHOW_TILE_W := 640
const SHOW_TILE_H := 540

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _water_mat: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _hud_top_bg: ColorRect
var _hud_bot_bg: ColorRect
var _hud_top_lbl: Label
var _hud_badge_bg: ColorRect
var _hud_badge_lbl: Label
var _hud_bot_lbl: Label


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 810))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_set_water_shader_globals()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.52)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 2.5)
	_water_mat = WaterStyle.material(&"reliquary")

	_build_hud()

	# =====================================================================
	# 1. Capture 12-Dungeon Contact Sheet (4 x 3 grid = 1920 x 1260)
	# =====================================================================
	print("Rendering M5 12-Dungeon Contact Sheet...")
	var sheet12 := Image.create(SHEET12_TILE_W * 4, SHEET12_TILE_H * 3, false, Image.FORMAT_RGB8)
	sheet12.fill(Color(0.05, 0.06, 0.09))

	var cached_built := {}
	for i in MissionGraph.MATRIX_12.size():
		var cfg: Dictionary = MissionGraph.MATRIX_12[i]
		var sd: int = int(cfg.seed)
		var plan := MissionGraph.generate(sd, cfg.builder_era, cfg.occupant_era, cfg.hero_template, &"low")
		var built := MissionDungeonBuilder.build(plan, null, Vector3i.ZERO)
		var lr := MissionLint.lint(built)
		if sd == 5001 or sd == 5002:
			cached_built[sd] = built

		var n_loops := 0
		for e: Dictionary in plan.mission_edges:
			if bool(e.is_loop):
				n_loops += 1
		var n_locks := 0
		for d: Dictionary in plan.doors:
			if bool(d.locked):
				n_locks += 1

		var cut_vol := _make_cutaway_volume(built, 64)
		await _setup_scene(true)
		_add_volume(cut_vol)
		_add_doors(built)
		_add_water_pools(built)
		_add_dungeon_lights(built, true)
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = 278.0 * S
		_cam.position = Vector3(160.0, 148.0, 200.0) * S
		_cam.look_at(Vector3(160.0, 26.0, 160.0) * S, Vector3.UP)

		var b_short := _short_era(cfg.builder_era)
		var o_short := _short_era(cfg.occupant_era)
		var h_short := "SANCTUM" if cfg.hero_template == &"sunken_sanctum" else "ROTUNDA"
		_set_hud(
			"Seed %d | %s -> %s | %s" % [sd, b_short, o_short, h_short],
			"PASS" if bool(lr.ok) else "FAIL",
			Color(0.14, 0.56, 0.28, 0.96) if bool(lr.ok) else Color(0.68, 0.16, 0.16, 0.96),
			"Rooms:%d  Loops:%d  Locks:%d  Traps:%d  Ladders:%d  Floaters:%d" % [
				(plan.rooms as Dictionary).size(), n_loops, n_locks, plan.traps.size(), plan.ladder_links.size(), int(lr.floating_voxels)
			]
		)
		var tile := await _grab(SHEET12_TILE_W, SHEET12_TILE_H)
		var col := i % 4
		var row := i / 4
		sheet12.blit_rect(tile, Rect2i(0, 0, SHEET12_TILE_W, SHEET12_TILE_H), Vector2i(col * SHEET12_TILE_W, row * SHEET12_TILE_H))

	_draw_grid_borders(sheet12, SHEET12_TILE_W, SHEET12_TILE_H, 4, 3)
	var out12 := "res://results/dungeon_12_sheet.png"
	sheet12.save_png(out12)
	print("SAVED ", ProjectSettings.globalize_path(out12))

	# =====================================================================
	# 2. Capture Hero Templates + 2-Layer Era Contrast + Mechanics Showcase (3 x 2 = 1920 x 1080)
	# =====================================================================
	print("Rendering M5 Hero Templates, 2-Layer Era Contrast & Mechanics Showcase...")
	DisplayServer.window_set_size(Vector2i(SHOW_TILE_W * 2, SHOW_TILE_H * 2))
	_layout_hud(SHOW_TILE_W * 2, SHOW_TILE_H * 2)
	await process_frame
	await process_frame

	var showcase := Image.create(SHOW_TILE_W * 3, SHOW_TILE_H * 2, false, Image.FORMAT_RGB8)
	showcase.fill(Color(0.05, 0.06, 0.09))

	var b5001: Dictionary = cached_built[5001]  # imperial_vault -> goblin_warren | sunken_sanctum
	var b5002: Dictionary = cached_built[5002]  # imperial_vault -> cult_sanctum  | vault_rotunda
	var p5001_cult := MissionGraph.generate(5001, &"imperial_vault", &"cult_sanctum", &"sunken_sanctum", &"low")
	var b5001_cult := MissionDungeonBuilder.build(p5001_cult, null, Vector3i.ZERO)
	var ov_5001 := MissionDungeonBuilder.measure_shell_overlap(b5001, b5001_cult)

	# Panel [0,0]: Hero Template 1 — SUNKEN SANCTUM (interior perspective + VoxelRig explorer off-axis framing dais & basins)
	(b5001.volume as VoxelVolume).bake_sky()
	await _setup_scene(false)
	_add_volume(b5001.volume)
	_add_doors(b5001)
	_add_water_pools(b5001)
	_add_dungeon_lights(b5001, false, &"hero_vault")
	var hr5001: Dictionary = b5001.rooms[&"hero_vault"]
	var exp_5001 := _offset_hero_explorer(b5001, hr5001, 1)
	_add_explorer_figure(b5001, exp_5001, _room_center(hr5001))
	_aim_sunken_sanctum_camera(b5001)
	_set_hud(
		"HERO TEMPLATE 1: SUNKEN SANCTUM (Seed 5001)",
		"HERO",
		Color(0.16, 0.45, 0.62, 0.96),
		"Vaulted Ashlar | Flooded VoxelLiquid Basins | Stepped Dais & Warm/Cool Contrast"
	)
	var p00 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p00, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(0, 0))

	# Panel [1,0]: Hero Template 2 — VAULT ROTUNDA (interior perspective framing dais, chandelier, strongboxes, mezzanine + ladder!)
	(b5002.volume as VoxelVolume).bake_sky()
	await _setup_scene(false)
	_add_volume(b5002.volume)
	_add_doors(b5002)
	_add_dungeon_lights(b5002, false, &"hero_vault")
	var hr5002: Dictionary = b5002.rooms[&"hero_vault"]
	var exp_5002 := _offset_hero_explorer(b5002, hr5002, -1)
	_add_explorer_figure(b5002, exp_5002, _room_center(hr5002))
	_aim_vault_rotunda_camera(b5002)
	_set_hud(
		"HERO TEMPLATE 2: VAULT ROTUNDA (Seed 5002)",
		"HERO",
		Color(0.62, 0.44, 0.14, 0.96),
		"Colonnade Pillars | Iron Strongboxes | Chained Chandelier | Upper Mezzanine + Ladder"
	)
	var p10 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p10, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(SHOW_TILE_W, 0))

	# Panel [2,0]: Mechanics Closeup 1 — Physical Voxel Ladder + Hanging Rope Shaft (direct unobstructed interior view!)
	var ld0: Dictionary = b5002.ladder_links[0]
	(b5002.volume as VoxelVolume).bake_sky()
	await _setup_scene(false)
	_add_volume(b5002.volume)
	_add_doors(b5002)
	_add_ladder_shaft_lights(ld0)
	_aim_ladder_shaft_camera(b5002, ld0)
	_set_hud(
		"VERTICALITY: VOXEL LADDER + HANGING ROPE SHAFT",
		"MECH",
		Color(0.22, 0.50, 0.34, 0.96),
		"Grounded Timber Rails/Rungs + Iron Piton & Coiled Rope | H1 >= 32 Clear Landings"
	)
	var p20 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p20, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(SHOW_TILE_W * 2, 0))

	# Panel [0,1]: 2-Layer Era Contrast A — SAME Builder Shell (Seed 5001 imperial_vault) + GOBLIN WARREN
	var contrast_rid := &"key_chamber" if (b5001.rooms as Dictionary).has(&"key_chamber") else (&"trap_corridor" if (b5001.rooms as Dictionary).has(&"trap_corridor") else &"anteroom")
	var cr_a: Dictionary = b5001.rooms[contrast_rid]
	var cut_5001a := _make_cutaway_volume(b5001, int(cr_a.floor_y) + 31)
	await _setup_scene(true)
	_add_volume(cut_5001a)
	_add_doors(b5001)
	_add_dungeon_lights(b5001, true)
	_aim_room_closeup_camera(cr_a)
	_set_hud(
		"2-LAYER ERA A: IMPERIAL VAULT -> GOBLIN WARREN",
		"ERA A",
		Color(0.72, 0.38, 0.14, 0.96),
		"Same Builder Ashlar Shell (%.1f%% Match) | Campfire, Crates, Key Pedestal & Tripwire" % ov_5001.shell_match_pct
	)
	var p01 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p01, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(0, SHOW_TILE_H))

	# Panel [1,1]: 2-Layer Era Contrast B — SAME Builder Shell (Seed 5001 imperial_vault) + CULT SANCTUM
	var cr_b: Dictionary = b5001_cult.rooms[contrast_rid]
	var cut_5001b := _make_cutaway_volume(b5001_cult, int(cr_b.floor_y) + 31)
	await _setup_scene(true)
	_add_volume(cut_5001b)
	_add_doors(b5001_cult)
	_add_dungeon_lights(b5001_cult, true)
	_aim_room_closeup_camera(cr_b)
	_set_hud(
		"2-LAYER ERA B: IMPERIAL VAULT -> CULT SANCTUM",
		"ERA B",
		Color(0.54, 0.18, 0.42, 0.96),
		"Same Shell + %d Occupant Diffs | Crimson Banner, Iron Cage, Lectern & Scorch Plate" % ov_5001.interior_diffs
	)
	var p11 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p11, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(SHOW_TILE_W, SHOW_TILE_H))

	# Panel [2,1]: Mechanics Closeup 2 — Dual-Switch Puzzle Room + Brass Conduit + Locked/Puzzle Gate!
	var puz_rid: StringName = b5002.puzzles[0].room
	var pr_r: Dictionary = b5002.rooms[puz_rid]
	var cut_puz := _make_cutaway_volume(b5002, int(pr_r.floor_y) + 28)
	await _setup_scene(true)
	_add_volume(cut_puz)
	_add_doors(b5002)
	_add_dungeon_lights(b5002, true)
	_aim_puzzle_and_gate_camera(b5002, pr_r)
	_set_hud(
		"PUZZLES & LOCKS: DUAL SWITCHES + RUNE GATE",
		"MECH",
		Color(0.20, 0.44, 0.62, 0.96),
		"Wall Lever + Weighted Plate + Brass Conduit | Linked Iron Portcullis & Rune Pylons"
	)
	var p21 := await _grab(SHOW_TILE_W, SHOW_TILE_H)
	showcase.blit_rect(p21, Rect2i(0, 0, SHOW_TILE_W, SHOW_TILE_H), Vector2i(SHOW_TILE_W * 2, SHOW_TILE_H))

	_draw_grid_borders(showcase, SHOW_TILE_W, SHOW_TILE_H, 3, 2)
	var out_show := "res://results/dungeon_eras_mechanics.png"
	showcase.save_png(out_show)
	print("SAVED ", ProjectSettings.globalize_path(out_show))
	quit(0)


static func _short_era(era: StringName) -> String:
	match era:
		&"imperial_vault": return "IMPERIAL"
		&"clan_crypt": return "CRYPT"
		&"forgefolk_mine": return "FORGEMINE"
		&"hearthfolk_cellar": return "CELLAR"
		&"goblin_warren": return "GOBLIN"
		&"spider_nest": return "SPIDER"
		&"cult_sanctum": return "CULT"
		&"bandit_hold": return "BANDIT"
		&"flooded_ruin": return "FLOODED"
	return String(era).to_upper()


static func _room_center(r: Dictionary) -> Vector3:
	return Vector3(
		(float(r.lo.x) + float(r.hi.x)) * 0.5,
		float(r.floor_y),
		(float(r.lo.z) + float(r.hi.z)) * 0.5
	)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	root.add_child(hud)

	_hud_top_bg = ColorRect.new()
	_hud_top_bg.color = Color(0.05, 0.06, 0.10, 0.90)
	hud.add_child(_hud_top_bg)

	_hud_top_lbl = Label.new()
	_hud_top_lbl.add_theme_color_override(&"font_color", Color(0.97, 0.93, 0.80))
	hud.add_child(_hud_top_lbl)

	_hud_badge_bg = ColorRect.new()
	_hud_badge_bg.color = Color(0.14, 0.56, 0.28, 0.96)
	hud.add_child(_hud_badge_bg)

	_hud_badge_lbl = Label.new()
	_hud_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_badge_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.99, 0.96))
	hud.add_child(_hud_badge_lbl)

	_hud_bot_bg = ColorRect.new()
	_hud_bot_bg.color = Color(0.05, 0.06, 0.10, 0.90)
	hud.add_child(_hud_bot_bg)

	_hud_bot_lbl = Label.new()
	_hud_bot_lbl.add_theme_color_override(&"font_color", Color(0.82, 0.88, 0.95))
	hud.add_child(_hud_bot_lbl)

	_layout_hud(960, 810)


func _layout_hud(win_w: int, win_h: int) -> void:
	var top_h := 54
	var bot_h := 46
	_hud_top_bg.position = Vector2(0, 0)
	_hud_top_bg.size = Vector2(win_w, top_h)
	_hud_top_lbl.position = Vector2(16, 11)
	_hud_top_lbl.add_theme_font_size_override(&"font_size", 24)

	var badge_w := 112
	_hud_badge_bg.position = Vector2(win_w - badge_w - 14, 9)
	_hud_badge_bg.size = Vector2(badge_w, 36)
	_hud_badge_lbl.position = _hud_badge_bg.position
	_hud_badge_lbl.size = _hud_badge_bg.size
	_hud_badge_lbl.add_theme_font_size_override(&"font_size", 22)

	_hud_bot_bg.position = Vector2(0, win_h - bot_h)
	_hud_bot_bg.size = Vector2(win_w, bot_h)
	_hud_bot_lbl.position = Vector2(16, win_h - bot_h + 10)
	_hud_bot_lbl.add_theme_font_size_override(&"font_size", 21)


func _set_hud(top_txt: String, badge_txt: String, badge_col: Color, bot_txt: String) -> void:
	_hud_top_lbl.text = top_txt
	_hud_badge_lbl.text = badge_txt
	_hud_badge_bg.color = badge_col
	_hud_bot_lbl.text = bot_txt


func _make_cutaway_volume(built: Dictionary, cut_y: int) -> VoxelVolume:
	var vol: VoxelVolume = built.volume
	var cut_vol := VoxelVolume.new()
	var sz := vol.get_size()
	cut_vol.create(sz)
	(built.pal as VoxelPalette).apply_to(cut_vol)
	cut_vol.set_data(vol.get_data())
	if cut_y < sz.y:
		cut_vol.fill_box(Vector3i(0, cut_y, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	cut_vol.bake_sky()
	return cut_vol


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
	env.background_color = Color("#0c111b") if is_cutaway else Color("#05070d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5d7194") if is_cutaway else Color("#2a3b58")
	env.ambient_light_energy = 0.78 if is_cutaway else 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.22
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.glow_mix = 0.12
	if not is_cutaway:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.007
		env.volumetric_fog_albedo = Color("#243044")
		env.volumetric_fog_emission = Color("#05080f")
		env.volumetric_fog_emission_energy = 0.30
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 32, 0) if is_cutaway else Vector3(-55, 25, 0)
	sun.light_color = Color("#dce6ff") if is_cutaway else Color("#b8ccff")
	sun.light_energy = 1.12 if is_cutaway else 0.18
	sun.shadow_enabled = is_cutaway
	_scene.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 66.0
	_cam.near = 0.05
	_cam.far = 220.0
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
	var mesh := MissionDungeonBuilder.build_water_mesh(built, S)
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for si in mesh.get_surface_count():
			mi.set_surface_override_material(si, _water_mat)
		_scene.add_child(mi)


func _add_dungeon_lights(built: Dictionary, is_cutaway: bool, focus_room := &"") -> void:
	var anchors: Dictionary = built.anchors
	var add_omni := func(vpos: Vector3, col: Color, energy: float, rng: float) -> void:
		var l := OmniLight3D.new()
		l.position = vpos * S
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng
		l.omni_attenuation = 1.3
		_scene.add_child(l)

	if is_cutaway:
		var o_era: StringName = built.plan.occupant_era
		for rid: StringName in built.rooms:
			var r: Dictionary = built.rooms[rid]
			var cx: float = (float(r.lo.x) + float(r.hi.x)) * 0.5
			var cz: float = (float(r.lo.z) + float(r.hi.z)) * 0.5
			var col := Color("#ffa85a")
			if rid == &"hero_vault":
				col = Color("#7ce8d0") if built.plan.hero_template == &"sunken_sanctum" else Color("#ffbe62")
			elif o_era == &"spider_nest" or o_era == &"flooded_ruin":
				col = Color("#6be6cc")
			elif o_era == &"cult_sanctum":
				col = Color("#d890ff")
			add_omni.call(Vector3(cx, float(r.floor_y) + 26.0, cz), col, 1.9 if rid == &"hero_vault" else 1.25, 8.5)
		for p: Vector3 in anchors.get("braziers", []):
			add_omni.call(p + Vector3(0, 4, 0), Color("#ff7626"), 3.4, 6.0)
	else:
		var hr: Dictionary = built.rooms[focus_room if focus_room != &"" else &"hero_vault"]
		var hlo: Vector3i = hr.lo
		var hhi: Vector3i = hr.hi
		var hfy: int = int(hr.floor_y)
		var hcx: float = (float(hlo.x) + float(hhi.x)) * 0.5
		var hcz: float = (float(hlo.z) + float(hhi.z)) * 0.5
		for p: Vector3 in anchors.get("braziers", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p + Vector3(0, 5, 0), Color("#ff8030"), 4.2, 10.0)
		for p: Vector3 in anchors.get("lamps", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#ffc874"), 2.4, 9.5)
		for p: Vector3 in anchors.get("cold", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#7ee8d0"), 2.6, 9.5)
		for p: Vector3 in anchors.get("torches", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#ff9442"), 1.8, 6.5)
		for p: Vector3 in anchors.get("candles", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p + Vector3(0, 2, 0), Color("#ffbe5c"), 1.2, 4.5)
		for p: Vector3 in anchors.get("fungus", []):
			if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
				add_omni.call(p, Color("#3ce8cc"), 1.4, 4.5)
		# Soft warm accent above hero room center so colonnades & mezzanine read with crisp relief.
		add_omni.call(Vector3(hcx, hfy + 42.0, hcz), Color("#ffd290") if built.plan.hero_template == &"vault_rotunda" else Color("#98d8f0"), 2.1, 13.0)
		if anchors.get("shaft", Vector3i.ZERO) != Vector3i.ZERO and built.plan.hero_template == &"sunken_sanctum":
			var spot := SpotLight3D.new()
			spot.position = Vector3(hcx - 8, hhi.y + 10, hcz - 6) * S
			spot.light_color = Color("#d8ecff")
			spot.light_energy = 5.0
			spot.spot_range = 16.0
			spot.spot_angle = 28.0
			spot.spot_angle_attenuation = 0.7
			spot.shadow_enabled = true
			_scene.add_child(spot)
			spot.look_at(Vector3(hcx, hfy, hcz) * S, Vector3.UP)


func _add_explorer_figure(_built: Dictionary, pos_vox: Vector3i, look_target_vox: Vector3) -> void:
	var rig := VoxelRig.new()
	var look := NpcLook.generate(1002, VoxelPalette.new(&"people"))
	var desc := RigParts.villager(look)
	rig.position = Vector3(pos_vox.x + 0.5, pos_vox.y, pos_vox.z + 0.5) * S
	var dx := look_target_vox.x - float(pos_vox.x)
	var dz := look_target_vox.z - float(pos_vox.z)
	rig.rotation.y = atan2(dx, dz)
	_scene.add_child(rig)
	rig.build(desc, _mat, _glow)


func _offset_hero_explorer(built: Dictionary, hr: Dictionary, side_sign: int) -> Vector3i:
	var hp: Vector3i = built.hero_room_pos
	var along_x: bool = int(hr.hero_axis) == 0
	var vol: VoxelVolume = built.volume
	var cand := hp + (Vector3i(0, 0, side_sign * 7) if along_x else Vector3i(side_sign * 7, 0, 0))
	if vol.get_voxel(cand.x, cand.y - 1, cand.z) != 0 and vol.get_voxel(cand.x, cand.y, cand.z) == 0:
		return cand
	return hp


func _add_ladder_shaft_lights(ld: Dictionary) -> void:
	var rail: Vector3i = ld.rail_pos
	var f3 := Vector3(ld.facing)
	var add_omni := func(vpos: Vector3, col: Color, energy: float, rng: float) -> void:
		var l := OmniLight3D.new()
		l.position = vpos * S
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng
		l.omni_attenuation = 1.2
		_scene.add_child(l)
	add_omni.call(Vector3(rail.x, float(ld.y_hi) + 12.0, rail.z) + f3 * 10.0, Color("#ffc478"), 3.8, 9.0)
	add_omni.call(Vector3(rail.x, float(ld.y_lo) + 16.0, rail.z) + f3 * 18.0, Color("#9ad4ff"), 2.0, 8.0)


func _aim_sunken_sanctum_camera(built: Dictionary) -> void:
	var hr: Dictionary = built.rooms[&"hero_vault"]
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var fy: int = int(hr.floor_y)
	var cx: float = (float(lo.x) + float(hi.x)) * 0.5
	var cz: float = (float(lo.z) + float(hi.z)) * 0.5
	var along_x: bool = int(hr.hero_axis) == 0
	var vol: VoxelVolume = built.volume
	# Elevated 3/4 nave view framing BOTH flooded turquoise basins, stepped dais, brimming open gold chest, pillars & explorer!
	var cands: Array = (
		[Vector3(cx - 56.0, fy + 40.0, cz - 14.0), Vector3(cx + 56.0, fy + 40.0, cz + 14.0)]
		if along_x else
		[Vector3(cx - 14.0, fy + 40.0, cz - 56.0), Vector3(cx + 14.0, fy + 40.0, cz + 56.0)]
	)
	var eye := _pick_clear_cam(vol, cands)
	_cam.fov = 68.0
	_cam.position = eye * S
	_cam.look_at(Vector3(cx + 4.0, fy + 6.0, cz + 2.0) * S, Vector3.UP)


func _aim_vault_rotunda_camera(built: Dictionary) -> void:
	var hr: Dictionary = built.rooms[&"hero_vault"]
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var fy: int = int(hr.floor_y)
	var cx: float = (float(lo.x) + float(hi.x)) * 0.5
	var cz: float = (float(lo.z) + float(hi.z)) * 0.5
	var along_x: bool = int(hr.hero_axis) == 0
	var m_end: int = int(hr.get("mezz_end", 1))
	var vol: VoxelVolume = built.volume
	# Clear inside the colonnade framing central golden chest, braziers, chandelier, iron strongboxes, explorer, AND upper mezzanine + ladder!
	var cands: Array = []
	var target: Vector3
	if along_x:
		var cam_x := cx - float(m_end) * 44.0
		cands = [Vector3(cam_x, fy + 38.0, cz + 12.0), Vector3(cam_x, fy + 36.0, cz - 12.0)]
		target = Vector3(cx + float(m_end) * 20.0, fy + 18.0, cz - 2.0)
	else:
		var cam_z := cz - float(m_end) * 44.0
		cands = [Vector3(cx + 12.0, fy + 38.0, cam_z), Vector3(cx - 12.0, fy + 36.0, cam_z)]
		target = Vector3(cx - 2.0, fy + 18.0, cz + float(m_end) * 20.0)
	var eye := _pick_clear_cam(vol, cands)
	_cam.fov = 70.0
	_cam.position = eye * S
	_cam.look_at(target * S, Vector3.UP)


func _aim_ladder_shaft_camera(built: Dictionary, ld: Dictionary) -> void:
	# Unobstructed interior camera standing in the open lower room/corridor directly facing the sheer ledge,
	# full grounded timber ladder (rails + rungs), AND the iron piton + hanging rope + coiled floor rope!
	var rail: Vector3i = ld.rail_pos
	var facing: Vector3i = ld.facing
	var side := Vector3(absf(float(facing.z)), 0.0, absf(float(facing.x)))
	var f3 := Vector3(facing)
	var vol: VoxelVolume = built.volume
	var y_mid: float = (float(ld.y_lo) + float(ld.y_hi)) * 0.5 + 3.0
	var cands: Array = [
		Vector3(rail.x, float(ld.y_lo) + 22.0, rail.z) + f3 * 22.0 + side * 5.0,
		Vector3(rail.x, float(ld.y_lo) + 20.0, rail.z) + f3 * 18.0 + side * 3.0,
		Vector3(rail.x, float(ld.y_lo) + 18.0, rail.z) + f3 * 14.0,
	]
	var eye := _pick_clear_cam(vol, cands)
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = 66.0
	_cam.position = eye * S
	_cam.look_at((Vector3(rail.x, y_mid, rail.z) + side * 2.5) * S, Vector3.UP)


func _aim_room_closeup_camera(r: Dictionary) -> void:
	var cx: float = (float(r.lo.x) + float(r.hi.x)) * 0.5
	var cz: float = (float(r.lo.z) + float(r.hi.z)) * 0.5
	var fy: float = float(r.floor_y)
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = 60.0
	_cam.position = Vector3(cx + 42.0, fy + 64.0, cz + 46.0) * S
	_cam.look_at(Vector3(cx - 2.0, fy + 2.0, cz - 2.0) * S, Vector3.UP)


func _aim_puzzle_and_gate_camera(built: Dictionary, pr: Dictionary) -> void:
	var cx: float = (float(pr.lo.x) + float(pr.hi.x)) * 0.5
	var cz: float = (float(pr.lo.z) + float(pr.hi.z)) * 0.5
	var fy: float = float(pr.floor_y)
	var target := Vector3(cx, fy + 4.0, cz)
	for dr: Dictionary in built.doors:
		if dr.id == &"puzzle_gate_1":
			var db: Vector3i = dr.base
			target = Vector3((cx * 0.65 + float(db.x) * 0.35), fy + 6.0, (cz * 0.65 + float(db.z) * 0.35))
			break
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = 60.0
	_cam.position = Vector3(target.x + 44.0, fy + 68.0, target.z + 48.0) * S
	_cam.look_at(target * S, Vector3.UP)


static func _pick_clear_cam(vol: VoxelVolume, cands: Array) -> Vector3:
	for c: Vector3 in cands:
		if vol.get_voxel(int(c.x), int(c.y), int(c.z)) == 0:
			return c
	return cands[0]


func _grab(w: int, h: int) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


func _draw_grid_borders(img: Image, tw: int, th: int, cols: int, rows: int) -> void:
	var line_col := Color(0.28, 0.34, 0.44)
	var w := img.get_width()
	var h := img.get_height()
	for c in range(1, cols):
		var x := c * tw
		for y in h:
			img.set_pixel(x, y, line_col)
			if x > 0:
				img.set_pixel(x - 1, y, line_col)
	for r in range(1, rows):
		var y := r * th
		for x in w:
			img.set_pixel(x, y, line_col)
			if y > 0:
				img.set_pixel(x, y - 1, line_col)
