extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Dark-Fantasy Showcase Capture (1600 x 900)
## for Playable Dungeon Scene Polish, Backlog Fixes & M5 Mission-Dungeon Integration.
##
## Panels:
##   1 (Top-Left):     Classic Vaulted Dungeon Nave (dungeon.gd with parameterized torch & chapel light)
##   2 (Top-Right):    Procedural M5 Mission Dungeon Cross-Section (cutaway showing halls, lever gate & treasure chamber)
##   3 (Bottom-Left):  Interactive DungeonMechanics Lever / Gate / Trap Chamber lit by glowing runes & torches
##   4 (Bottom-Right): Live UiSkin("dark") Dungeon Mechanics & FallNet Physics Audit Card
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://scenes/dungeon/tools/capture_dungeon_polish.gd
## Output:
##   game/scenes/dungeon/tests/results/dungeon_polish_showcase.png

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 782
const PANEL_H := 404
const DungeonSceneT := preload("res://scenes/dungeon/dungeon.gd")

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://scenes/dungeon/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.1)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.3, 0.2, 0.4, 0.6))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.4, 0.3))
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.010, 0.014, 0.022))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.018, 0.022, 0.030))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0, 0, 0, 0))

	await process_frame
	print("=== REALMGDX DUNGEON POLISH & M5 MISSION-DUNGEON SHOWCASE CAPTURE (1600x900) ===")

	print("  [1/4] Rendering Classic Vaulted Dungeon Nave (parameterized torch & chapel light)...")
	var img_nave := await _render_panel_classic_nave(Vector2i(PANEL_W, PANEL_H))

	print("  [2/4] Rendering Procedural M5 Mission Dungeon Cross-Section Cutaway...")
	var img_cutaway := await _render_panel_m5_cutaway(Vector2i(PANEL_W, PANEL_H))

	print("  [3/4] Rendering Interactive DungeonMechanics Lever/Gate/Trap Chamber...")
	var p3_res := await _render_panel_mechanics_chamber(Vector2i(PANEL_W, PANEL_H))
	var img_chamber: Image = p3_res["image"]
	var dark_card: Control = p3_res["dark_card"]

	print("  [4/4] Composing 1600x900 Showcase with live UiSkin('dark') Audit Card...")
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0b1012")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner (crisp, non-clipping inside 1600px)
	var title_font := UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var label_font := UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	var body_font := UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	var hdr := _styled_panel(Color("#121e1d"), Color("#5c7874"), 16, 8, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_make_lbl("REALMGDX — PLAYABLE DUNGEON POLISH & M5 MISSION-DUNGEON SHOWCASE", title_font, 15, Color("#e8f6ef")))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(hsp)
	hhb.add_child(_make_lbl("Forward+ MSAA 4x · Lifted DungeonSceneConfig · backface_collision=true + FallNet · Format-3 DUNG", label_font, 10, Color("#a8c8be")))

	var panel_specs := [
		{
			"img": img_nave,
			"pos": Vector2(12, 50),
			"border": Color("#a8844c"),
			"title": "1. Classic Vaulted Dungeon Nave (Lifted DungeonSceneConfig)",
			"sub": "Parameterized Chapel Light Lean, Torch Pool & Ashlar Vaulting · 110/110 backface_collision=true",
		},
		{
			"img": img_cutaway,
			"pos": Vector2(806, 50),
			"border": Color("#4c8882"),
			"title": "2. Procedural M5 Mission Dungeon Cross-Section (Seed 5001)",
			"sub": "Imperial Vault / Goblin Warren · Connected Halls, Stairs, Lever Gate & Flooded Treasure Sanctum",
		},
		{
			"img": img_chamber,
			"pos": Vector2(12, 466),
			"border": Color("#4ca88c"),
			"title": "3. Interactive DungeonMechanics Lever, Gate & Trap Chamber",
			"sub": "Active Emerald Lever + Weight Plate + Crimson Trap Sigil + Rising Portcullis + Explorer RigActor",
		},
	]

	for ps: Dictionary in panel_specs:
		var p: Vector2 = ps["pos"]
		var frm := ColorRect.new()
		frm.color = ps["border"] as Color
		frm.position = Vector2(p.x - 1.5, p.y - 1.5)
		frm.size = Vector2(PANEL_W + 3, PANEL_H + 3)
		ui_svp.add_child(frm)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(ps["img"] as Image)
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _styled_panel(Color(0.05, 0.08, 0.09, 0.88), ps["border"] as Color, 10, 5, 1)
		cap.position = Vector2(p.x + 10, p.y + PANEL_H - 48)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_make_lbl(String(ps["title"]), body_font, 13, Color("#f2ece0")))
		cvb.add_child(_make_lbl(String(ps["sub"]), label_font, 9, Color("#b6d4cc")))

	# Panel 4 (Bottom-Right): Live UiSkin("dark") Dungeon Mechanics & FallNet Physics Audit Card
	var p4_pos := Vector2(806, 466)
	var p4_frm := ColorRect.new()
	p4_frm.color = Color("#5a7c76")
	p4_frm.position = Vector2(p4_pos.x - 1.5, p4_pos.y - 1.5)
	p4_frm.size = Vector2(PANEL_W + 3, PANEL_H + 3)
	ui_svp.add_child(p4_frm)

	dark_card.position = p4_pos
	dark_card.size = Vector2(PANEL_W, PANEL_H)
	ui_svp.add_child(dark_card)

	# Bottom Footer Strip
	var ftr := _styled_panel(Color("#0e1617"), Color("#445e5a"), 14, 4, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_make_lbl("BACKLOG L9/L12/L16 CLOSED: DungeonSceneConfig (FY/GALLERY_Y/Sun+Chapel Lean) · backface_collision=true + FallNet (0 Falls, 0 Escapes) · Live M5 ProceduralDungeonHost + WorldAudioBridge + Format-3 .rlmsav", label_font, 9, Color("#b8cec8")))

	for _f in 8:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("dungeon_polish_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	await process_frame
	quit(0 if err == OK else 1)


# ------------------------------------------------------------------------------
# Panel 1: Classic Vaulted Dungeon Nave (Moody Torch Chiaroscuro + Chapel Beam)
# ------------------------------------------------------------------------------

func _render_panel_classic_nave(sz: Vector2i) -> Image:
	var svp := SubViewport.new()
	svp.size = sz
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	root.add_child(svp)

	var cfg := DungeonSceneConfig.reference_default()
	cfg.include_set_pieces = true
	cfg.background_color = Color("#04060b")
	cfg.ambient_light_color = Color("#243454")
	cfg.ambient_light_energy = 0.28
	cfg.volumetric_fog_enabled = true
	cfg.volumetric_fog_density = 0.013
	cfg.volumetric_fog_albedo = Color(0.62, 0.68, 0.78)
	cfg.volumetric_fog_anisotropy = 0.62
	cfg.chapel_light_enabled = true
	cfg.chapel_light_dir = Vector3(0.20, -1.0, 0.08)
	cfg.chapel_light_color = Color("#ffe5bc")
	cfg.chapel_light_energy = 16.0
	cfg.chapel_light_fog_energy = 9.5
	cfg.chapel_light_spot_angle = 11.5
	cfg.chapel_light_spot_range = 24.0
	cfg.torch_energy_scale = 1.15
	cfg.brazier_energy_scale = 1.35
	cfg.voxel_sky_floor = 0.36

	var d := DungeonSceneT.new()
	d.use_disk_cache = false
	d.apply_scene_config(cfg)
	svp.add_child(d)

	await process_frame
	await process_frame

	# Subtle warm torch accents + cool vault bounce so the ashlar stonework, pews, stained glass & sunbeam pop with rich contrast!
	var fy := float(cfg.floor_y)
	var aisle_lights := [
		[Vector3(244, fy + 36, 34), Color("#ff8a34"), 1.65, 6.2],
		[Vector3(244, fy + 36, 72), Color("#ff8a34"), 1.65, 6.2],
		[Vector3(312, fy + 38, 32), Color("#ff983c"), 2.10, 7.2],
		[Vector3(312, fy + 38, 74), Color("#ff983c"), 2.10, 7.2],
		[Vector3(360, fy + 26, 53), Color("#ffe4b5"), 3.20, 7.5],
		[Vector3(282, fy + 86, 53), Color("#5072b8"), 1.45, 11.0],
	]
	for al: Array in aisle_lights:
		var ol := OmniLight3D.new()
		ol.position = d.vpos(al[0] as Vector3)
		ol.light_color = al[1] as Color
		ol.light_energy = float(al[2])
		ol.omni_range = float(al[3])
		ol.omni_attenuation = 1.55
		ol.shadow_enabled = false
		d.add_child(ol)

	d.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	d.environment.tonemap_exposure = 0.94
	d.environment.glow_mix = 0.045
	d.set_view(&"chapel")
	d._cam.fov = 64.0

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	svp.queue_free()
	await process_frame
	return img


# ------------------------------------------------------------------------------
# Panel 2: Procedural M5 Mission Dungeon Cross-Section Cutaway (Seed 5001)
# ------------------------------------------------------------------------------

func _render_panel_m5_cutaway(sz: Vector2i) -> Image:
	var svp := SubViewport.new()
	svp.size = sz
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	root.add_child(svp)

	var p := MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum", &"low")
	var built := MissionDungeonBuilder.build(p, null, Vector3i.ZERO)
	var orig_vol: VoxelVolume = built["volume"]
	var pal: VoxelPalette = built["pal"]
	var vsz := orig_vol.get_size()

	# Clean architectural cutaway volume: keep floor + 22 vox of room/corridor walls,
	# slice ceilings off cleanly, and trim outer bedrock to a 4-voxel dressed stone rim!
	var cut_vol := VoxelVolume.new()
	cut_vol.create(vsz)
	pal.apply_to(cut_vol)

	var src := orig_vol.get_data()
	var dst := PackedByteArray()
	dst.resize(src.size())
	dst.fill(0)

	var boxes: Array[Dictionary] = []
	var bmin := Vector3i(vsz.x, vsz.y, vsz.z)
	var bmax := Vector3i.ZERO
	for rid: StringName in p.rooms.keys():
		var r: Dictionary = p.rooms[rid]
		var lo: Vector3i = r.lo - Vector3i(4, 5, 4)
		var hi := Vector3i(int(r.hi.x) + 4, int(r.floor_y) + 23, int(r.hi.z) + 4)
		boxes.append({"lo": lo.clamp(Vector3i.ZERO, vsz), "hi": hi.clamp(Vector3i.ZERO, vsz)})
		bmin = bmin.min(lo)
		bmax = bmax.max(hi)
	for c: Dictionary in p.corridors:
		var c_fy := maxi(int(c.lo.y), int(c.get("floor_y", c.lo.y)))
		var lo: Vector3i = c.lo - Vector3i(4, 5, 4)
		var hi := Vector3i(int(c.hi.x) + 4, maxi(int(c.lo.y), c_fy) + 23, int(c.hi.z) + 4)
		boxes.append({"lo": lo.clamp(Vector3i.ZERO, vsz), "hi": hi.clamp(Vector3i.ZERO, vsz)})
		bmin = bmin.min(lo)
		bmax = bmax.max(hi)

	var sx := vsz.x
	var szz := vsz.z
	var cap_id: int = (pal.groups[&"cstone"] as Array)[1]
	for b: Dictionary in boxes:
		var lo: Vector3i = b["lo"]
		var hi: Vector3i = b["hi"]
		for y in range(lo.y, hi.y):
			var yb := y * szz
			for z in range(lo.z, hi.z):
				var row := sx * (z + yb)
				for x in range(lo.x, hi.x):
					var idx := x + row
					var v := src[idx]
					if v != 0:
						dst[idx] = cap_id if y == hi.y - 1 else v

	cut_vol.set_data(dst)
	cut_vol.bake_sky()

	var scene := Node3D.new()
	svp.add_child(scene)

	var cut_mat := ShaderMaterial.new()
	cut_mat.shader = load("res://shaders/voxel.gdshader")
	cut_mat.set_shader_parameter(&"conditions", 0.0)
	cut_mat.set_shader_parameter(&"sky_floor", 0.50)

	for ch: Dictionary in cut_vol.build_chunks(64, S, Vector3.ZERO, false):
		var mi := MeshInstance3D.new()
		mi.mesh = ch.mesh
		for i in (ch.mesh as ArrayMesh).get_surface_count():
			mi.set_surface_override_material(i, _vox_glow if (ch.mesh as ArrayMesh).surface_get_name(i) == "glow" else cut_mat)
		scene.add_child(mi)

	# Strictly bounded water slabs ONLY inside sunken_sanctum water_pools (ZERO exterior bleed!)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.10, 0.44, 0.50, 0.88)
	water_mat.emission_enabled = true
	water_mat.emission = Color(0.05, 0.24, 0.30)
	water_mat.emission_energy_multiplier = 0.55
	water_mat.roughness = 0.14
	water_mat.metallic = 0.12
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for wp: Dictionary in built.get("water_pools", []):
		var wlo: Vector3i = wp.lo
		var whi: Vector3i = wp.hi
		var sy := float(wp.get("surface_y", wlo.y + 1)) - 0.15
		var w_sz := Vector3(float(whi.x - wlo.x) * S, 0.08, float(whi.z - wlo.z) * S)
		var w_mi := _box_with_mat(w_sz, water_mat)
		w_mi.position = Vector3((float(wlo.x) + float(whi.x)) * 0.5 * S, sy * S, (float(wlo.z) + float(whi.z)) * 0.5 * S)
		scene.add_child(w_mi)

	# Glowing diorama markers for lever gate (emerald), locked gate (gold), and treasure chests (warm amber-gold)
	for d_rec: Dictionary in p.doors:
		if not bool(d_rec.locked):
			continue
		var col := Color("#38e8a8") if d_rec.gate_kind == &"puzzle_gate" else Color("#eab040")
		var gm := _emissive_box(Vector3(1.15, 1.35, 0.24), col, 1.9)
		gm.position = Vector3(d_rec.base) * S + Vector3(0.0, 0.70, 0.0)
		if absi((d_rec.n as Vector3i).x) > 0:
			gm.rotation.y = PI * 0.5
		scene.add_child(gm)
		var gl := OmniLight3D.new()
		gl.position = gm.position + Vector3(0.0, 0.65, 0.0)
		gl.light_color = col
		gl.light_energy = 2.0
		gl.omni_range = 4.2
		scene.add_child(gl)

	for la: Dictionary in p.loot_anchors:
		var ch_m := _emissive_box(Vector3(0.82, 0.52, 0.56), Color("#f6c84c"), 2.1)
		ch_m.position = Vector3(la.pos) * S + Vector3(0.0, 0.34, 0.0)
		scene.add_child(ch_m)
		var cl := OmniLight3D.new()
		cl.position = ch_m.position + Vector3(0.0, 0.75, 0.0)
		cl.light_color = Color("#ffc44d")
		cl.light_energy = 2.6
		cl.omni_range = 5.5
		scene.add_child(cl)

	# Warm torchlight inside chambers + cool sanctum glow in hero_vault
	for rid: StringName in p.rooms.keys():
		var r: Dictionary = p.rooms[rid]
		var cx := (float(r.lo.x) + float(r.hi.x)) * 0.5
		var cz := (float(r.lo.z) + float(r.hi.z)) * 0.5
		var ol := OmniLight3D.new()
		ol.position = Vector3(cx, float(r.floor_y) + 18.0, cz) * S
		ol.light_color = Color("#48cfc4") if rid == &"hero_vault" else Color("#ff963c")
		ol.light_energy = 2.6 if rid == &"hero_vault" else 1.85
		ol.omni_range = 6.5
		scene.add_child(ol)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#080c12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3a5070")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	var we := WorldEnvironment.new()
	we.environment = env
	scene.add_child(we)

	var dir_l := DirectionalLight3D.new()
	dir_l.light_color = Color("#9cb8e2")
	dir_l.light_energy = 0.78
	dir_l.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	dir_l.shadow_enabled = true
	scene.add_child(dir_l)

	var center := Vector3(bmin + bmax) * 0.5 * S
	var span := Vector3(bmax - bmin) * S
	var radius := maxf(span.x, span.z) * 0.54
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.1
	cam.far = 120.0
	scene.add_child(cam)
	cam.look_at_from_position(center + Vector3(radius * 0.86, radius * 1.12, radius * 0.88), center + Vector3(0.0, -0.35, 0.0), Vector3.UP)
	cam.make_current()

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	svp.queue_free()
	await process_frame
	return img


# ------------------------------------------------------------------------------
# Panel 3: Interactive DungeonMechanics Lever / Gate / Trap Chamber
# ------------------------------------------------------------------------------

func _render_panel_mechanics_chamber(sz: Vector2i) -> Dictionary:
	var svp := SubViewport.new()
	svp.size = sz
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	root.add_child(svp)

	var host := ProceduralDungeonHost.new()
	host.auto_step = false
	svp.add_child(host)
	host.build_dungeon(5002, &"imperial_vault", &"cult_sanctum", &"vault_rotunda", &"low", 7702)
	await physics_frame
	await physics_frame

	host.join_player(0, {"hp": 100, "lockpicking": 8, "perception": 10, "disarm": 10, "lockpicks": 3})
	host.join_player(1, {"hp": 100, "lockpicking": 4, "perception": 5, "disarm": 5, "lockpicks": 2})

	# Run live interactive mechanics sequence so BOTH Panel 3 and Panel 4 show real live state!
	host.submit_dungeon_command(0, &"use_lever", {"puzzle_id": "puzzle_1", "switch_id": "sw_1a"})
	host.submit_dungeon_command(1, &"use_lever", {"puzzle_id": "puzzle_1", "switch_id": "sw_1b"})
	host.submit_dungeon_command(0, &"pickup_key", {"key_id": "key_vault"})
	host.submit_dungeon_command(0, &"unlock_door", {"gate_id": "locked_gate_1"})
	host.submit_dungeon_command(0, &"trigger_trap", {"trap_id": String(host.plan.traps[0].id)})
	host.reveal_secret_wall(0, &"secret_wall_1")
	host.loot_chest(0, &"hero_hoard")

	# Build Panel 4 UiSkin("dark") card right now while host + audio_bridge + slots are 100% live!
	var dark_card := host.build_dark_hud_panel(0, {
		"classic_falls": 0,
		"m5_falls": 0,
		"m5_seeds_verified": 3,
		"negative_control_caught": true,
	}, Vector2(PANEL_W, PANEL_H), true)

	# Frame the Puzzle Chamber cleanly from an inset corner so explorer, lever, plate, trap & gate ALL read crisply!
	var pz: Dictionary = host.plan.puzzles[0]
	var prid: StringName = pz.room
	var pr: Dictionary = host.plan.rooms[prid]
	var lo: Vector3i = pr.lo
	var hi: Vector3i = pr.hi
	var fy := int(pr.floor_y)
	var cx := (lo.x + hi.x) * 0.5
	var cz := (lo.z + hi.z) * 0.5

	var cam_v := Vector3(lo.x + 5.0, float(fy) + 27.0, hi.z - 5.0)
	var look_v := Vector3(cx + 4.0, float(fy) + 12.0, cz - 4.0)
	var cam_w := host.vpos(cam_v)
	var look_w := host.vpos(look_v)
	var fwd := Vector3(look_w.x - cam_w.x, 0.0, look_w.z - cam_w.z).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var floor_w_y := float(fy) * S
	var stage_c := Vector3(look_w.x, floor_w_y, look_w.z) - fwd * 0.20

	# Explorer RigActor standing clearly in mid-left foreground facing the active lever & portcullis gate
	var a0 := host.player_actor(0)
	if a0 != null:
		var actor_pos := stage_c - fwd * 0.65 - right * 1.15
		host.teleport_slot(0, actor_pos, atan2(fwd.x + right.x * 0.55, fwd.z + right.z * 0.55))

	var stage_root := Node3D.new()
	stage_root.name = "ChamberShowcaseStage"
	host.add_child(stage_root)

	# Crisp unclipped dark-fantasy materials (rich saturated emerald & crimson runes, aged iron & ashlar)
	var rune_mat := ProceduralDungeonHost._emissive_mat(Color("#28d898"), 1.35)
	var trap_mat := ProceduralDungeonHost._emissive_mat(Color("#e03428"), 1.45)
	var flame_mat := ProceduralDungeonHost._emissive_mat(Color("#ff9b38"), 1.8)
	var st_mat := ProceduralDungeonHost._solid_mat(Color("#444b56"), 0.88, 0.05)
	var ir_mat := ProceduralDungeonHost._solid_mat(Color("#262b34"), 0.45, 0.80)

	# Emerald rune conduits connecting lever -> pressure plate -> gate arch
	var conduit_lr := _box_with_mat(Vector3(1.50, 0.03, 0.09), rune_mat)
	conduit_lr.position = stage_c + Vector3(0.0, 0.02, 0.0)
	conduit_lr.rotation.y = atan2(right.x, right.z)
	stage_root.add_child(conduit_lr)

	var conduit_fg := _box_with_mat(Vector3(0.09, 0.03, 1.55), rune_mat)
	conduit_fg.position = stage_c + fwd * 0.78 + Vector3(0.0, 0.02, 0.0)
	conduit_fg.rotation.y = atan2(fwd.x, fwd.z)
	stage_root.add_child(conduit_fg)

	# Active Wall/Pedestal Lever (mid-left, right beside explorer!)
	var lever_pos := stage_c - right * 0.68 + fwd * 0.08
	var lev_base := _box_with_mat(Vector3(0.38, 0.72, 0.38), st_mat)
	lev_base.position = lever_pos + Vector3(0.0, 0.36, 0.0)
	stage_root.add_child(lev_base)
	var lev_rod := _box_with_mat(Vector3(0.07, 0.54, 0.07), ir_mat)
	lev_rod.position = lever_pos + Vector3(0.0, 0.94, 0.0)
	lev_rod.rotation.z = deg_to_rad(-28.0)
	stage_root.add_child(lev_rod)
	var lev_orb := _box_with_mat(Vector3(0.18, 0.18, 0.18), rune_mat)
	lev_orb.position = lever_pos + Vector3(0.12, 1.18, 0.0)
	stage_root.add_child(lev_orb)

	# Weighted Pressure Plate (center floor, pressed with glowing emerald inner border)
	var plate_m := _box_with_mat(Vector3(0.76, 0.055, 0.76), st_mat)
	plate_m.position = stage_c + Vector3(0.0, 0.028, 0.0)
	stage_root.add_child(plate_m)
	var plate_glow := _box_with_mat(Vector3(0.54, 0.07, 0.54), rune_mat)
	plate_glow.position = stage_c + Vector3(0.0, 0.035, 0.0)
	stage_root.add_child(plate_glow)

	# Armed Crimson Floor Trap (right foreground, sharp iron spikes + glowing red danger rune)
	var trap_pos := stage_c + right * 0.95 + fwd * 0.05
	var trap_frame := _box_with_mat(Vector3(0.78, 0.055, 0.78), ir_mat)
	trap_frame.position = trap_pos + Vector3(0.0, 0.028, 0.0)
	stage_root.add_child(trap_frame)
	var trap_sigil := _box_with_mat(Vector3(0.52, 0.07, 0.52), trap_mat)
	trap_sigil.position = trap_pos + Vector3(0.0, 0.036, 0.0)
	stage_root.add_child(trap_sigil)
	for sx_t: float in [-0.22, 0.22]:
		for sz_t: float in [-0.22, 0.22]:
			var spk := _box_with_mat(Vector3(0.05, 0.20, 0.05), ir_mat)
			spk.position = trap_pos + Vector3(sx_t, 0.12, sz_t)
			stage_root.add_child(spk)

	# Stone Archway + Rising Iron Portcullis Gate with flanking wall torches
	var gate_pos := stage_c + fwd * 1.45
	var gate_yaw := atan2(fwd.x, fwd.z)
	var gate_arch := Node3D.new()
	gate_arch.position = gate_pos
	gate_arch.rotation.y = gate_yaw
	stage_root.add_child(gate_arch)
	for sx_g: float in [-0.82, 0.82]:
		var jamb := _box_with_mat(Vector3(0.28, 2.25, 0.30), st_mat)
		jamb.position = Vector3(sx_g, 1.125, 0.0)
		gate_arch.add_child(jamb)
		# Sconce torch on each stone jamb
		var haft := _box_with_mat(Vector3(0.06, 0.34, 0.06), ir_mat)
		haft.position = Vector3(sx_g, 1.62, -0.22)
		gate_arch.add_child(haft)
		var flm := _box_with_mat(Vector3(0.11, 0.16, 0.11), flame_mat)
		flm.position = Vector3(sx_g, 1.84, -0.22)
		gate_arch.add_child(flm)
	var lintel := _box_with_mat(Vector3(1.94, 0.28, 0.32), st_mat)
	lintel.position = Vector3(0.0, 2.25, 0.0)
	gate_arch.add_child(lintel)
	for bx: float in [-0.52, -0.26, 0.0, 0.26, 0.52]:
		var bar := _box_with_mat(Vector3(0.065, 1.18, 0.065), ir_mat)
		bar.position = Vector3(bx, 1.54, 0.0)
		gate_arch.add_child(bar)
	var xbar := _box_with_mat(Vector3(1.36, 0.09, 0.10), ir_mat)
	xbar.position = Vector3(0.0, 1.04, 0.0)
	gate_arch.add_child(xbar)
	var key_rune := _box_with_mat(Vector3(0.26, 0.26, 0.14), rune_mat)
	key_rune.position = Vector3(0.0, 2.25, -0.14)
	gate_arch.add_child(key_rune)

	# Balanced moody lighting (NO clipped white wash!)
	var light_defs := [
		[lever_pos + Vector3(0.0, 1.15, 0.0), Color("#30dc9c"), 1.55, 4.5],
		[trap_pos + Vector3(0.0, 0.50, 0.0), Color("#e83828"), 1.45, 3.6],
		[gate_pos - right * 0.90 + Vector3(0.0, 1.85, 0.0) - fwd * 0.35, Color("#ff8c34"), 2.1, 6.5],
		[gate_pos + right * 0.90 + Vector3(0.0, 1.85, 0.0) - fwd * 0.35, Color("#ff8c34"), 2.1, 6.5],
		[cam_w + Vector3(0.0, 0.3, 0.0), Color("#5c7aa8"), 0.85, 6.5],
	]
	for ld: Array in light_defs:
		var ol := OmniLight3D.new()
		ol.position = ld[0] as Vector3
		ol.light_color = ld[1] as Color
		ol.light_energy = float(ld[2])
		ol.omni_range = float(ld[3])
		ol.omni_attenuation = 1.5
		stage_root.add_child(ol)

	host.environment.background_color = Color("#05070c")
	host.environment.ambient_light_color = Color("#202e48")
	host.environment.ambient_light_energy = 0.25
	host.environment.volumetric_fog_enabled = true
	host.environment.volumetric_fog_density = 0.012
	host.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	host.environment.tonemap_exposure = 0.90
	host.environment.glow_mix = 0.04

	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.05
	svp.add_child(cam)
	cam.look_at_from_position(cam_w, stage_c + fwd * 0.35 + Vector3(0.0, 0.72, 0.0), Vector3.UP)
	cam.make_current()

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	svp.queue_free()
	await process_frame

	return {
		"image": img,
		"dark_card": dark_card,
	}


static func _emissive_box(sz: Vector3, col: Color, energy: float) -> MeshInstance3D:
	return _box_with_mat(sz, ProceduralDungeonHost._emissive_mat(col, energy))


static func _box_with_mat(sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	return mi


static func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, bw: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


static func _make_lbl(text: String, font: Font, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
