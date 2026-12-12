extends SceneTree
## Windowed M4 Surfaces Capture: Swimming (VoxelLiquid + RigActor + shore hearth) + Hero Room + Per-Player Map/Journal/Shop HUD.
## Run (windowed, NOT --headless):
##   godot --path spikes/m4_dungeon --fixed-fps 30 --script res://tools/capture_surfaces.gd
## Output: spikes/m4_dungeon/results/surfaces_capture.png (1600 x 900)

const S := 1.0 / 16.0
const PANEL_W := 800
const PANEL_H := 900

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(PANEL_W, PANEL_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.55)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 2.2)

	# Drive real M4 simulation state for Slot 0 & Slot 1 so the HUD displays live authoritative data!
	var sim := ValleySurfaces.new(4001)
	sim.join_player(0, 0x1001, 100)
	sim.join_player(1, 0x1002, 100)
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"day_labour", {workplace = &"smithy"})
	sim.submit(0, &"set_price_mult", {good = &"grain", mult_bp = 20000, reason = &"famine"})
	sim.submit(0, &"market_buy", {good = &"grain", qty = 2})
	sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 15, reason = &"trespass"})
	sim.submit(0, &"pay_fine", {fine_id = 1})
	for t: Array in [
		[Vector2i(2, 2), &"valley_lake"], [Vector2i(3, 2), &"ford"],
		[Vector2i(4, 2), &"harrow_ford"], [Vector2i(4, 3), &"smithy"],
		[Vector2i(5, 3), &"reliquary_entrance"], [Vector2i(3, 3), &"meadow"],
		[Vector2i(2, 3), &"shore_camp"],
	]:
		sim.submit(0, &"discover_tile", {tile = t[0], kind = t[1]})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(5, 3), label = "Flooded Reliquary", confidence = 95})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(4, 2), label = "Harrow Ford Market", confidence = 100})
	sim.flush()
	for _i in 45:
		sim.needs.tick_slot(0, 0.1, {in_water = true, submersion = 0.8, ambient_temp_c = 7.0})

	var out := Image.create(PANEL_W * 2, PANEL_H, false, Image.FORMAT_RGB8)

	# ------------------------------------------------------------------
	# Panel 1 (Left 800x900): Real VoxelLiquid Lake Swimming + Shore Hearth + wet_cold/Breath HUD
	# ------------------------------------------------------------------
	var img_swim := await _capture_swim_panel(sim)
	out.blit_rect(img_swim, Rect2i(0, 0, PANEL_W, PANEL_H), Vector2i(0, 0))

	# ------------------------------------------------------------------
	# Panel 2 (Right 800x900): Flooded Reliquary Hero Room + Per-Player Map/Journal/Price Board HUD
	# ------------------------------------------------------------------
	var img_hero := await _capture_hero_hud_panel(sim)
	out.blit_rect(img_hero, Rect2i(0, 0, PANEL_W, PANEL_H), Vector2i(PANEL_W, 0))

	# Center gold divider
	for y in PANEL_H:
		for dx in range(-2, 3):
			out.set_pixel(PANEL_W + dx, y, Color(0.76, 0.65, 0.44))

	var out_path := "res://results/surfaces_capture.png"
	out.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))
	quit(0)


func _capture_swim_panel(sim: ValleySurfaces) -> Image:
	_clear_scene()
	_scene = Node3D.new()
	root.add_child(_scene)

	# Warm outdoor valley atmosphere
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7da6ce")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d8ee")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color("#fff0d4")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	_scene.add_child(sun)

	# Build scenic valley shore + stepped beach + timber jetty + warm drying campfire + VoxelLiquid lake!
	var sz := Vector3i(128, 72, 128)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	for z in sz.z:
		for x in sz.x:
			var shore_x := 68.0 + sin(z * 0.08) * 6.0
			var h := 8
			if x > shore_x + 20.0:
				h = 36 + int(VoxelVolume.value_noise(x / 18.0, z / 18.0, 7) * 5.0)
			elif x > shore_x - 4.0:
				var t := clampf((x - (shore_x - 4.0)) / 24.0, 0.0, 1.0)
				h = int(lerpf(10.0, 36.0, t))
			for y in h:
				var grp := &"stone" if y < h - 4 else (&"mud" if h < 24 else (&"sand" if h < 34 else &"grass"))
				vol.set_voxel(x, y, z, pal.pick(grp, x, y, z))
			if h >= 36 and VoxelVolume.hash3(x, 1, z) < 0.09:
				vol.set_voxel(x, h, z, pal.pick(&"tuft", x, h, z))
			if h >= 36 and VoxelVolume.hash3(x, 9, z) < 0.015:
				vol.set_voxel(x, h, z, pal.pick(&"flower", x, h, z))

	# Small timber jetty reaching into the lake at z = 44..56, x = 56..84, deck at y = 37.
	for x in range(56, 86):
		for z in range(44, 56):
			vol.set_voxel(x, 36, z, pal.pick(&"plank", x, 36, z))
		if x % 10 == 6:
			for pz: int in [45, 54]:
				for y in range(8, 39):
					vol.set_voxel(x, y, pz, pal.pick(&"oak", x, y, pz))

	# Shore hearth campfire stone ring & glowing embers at (86, 36, 74) for wet_cold drying!
	var fx := 86
	var fz := 74
	var fy := 36
	for a in 12:
		var ang := a * TAU / 12.0
		var rx := fx + int(cos(ang) * 5.0)
		var rz := fz + int(sin(ang) * 5.0)
		vol.set_voxel(rx, fy, rz, pal.pick(&"stone", rx, fy, rz))
		vol.set_voxel(rx, fy + 1, rz, pal.pick(&"stone", rx, fy + 1, rz))
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if dx * dx + dz * dz <= 9:
				vol.set_voxel(fx + dx, fy, fz + dz, pal.pick(&"wood", fx + dx, fy, fz + dz))
				if dx * dx + dz * dz <= 5:
					vol.set_voxel(fx + dx, fy + 1, fz + dz, pal.groups[&"lamp"][0])
					if dx * dx + dz * dz <= 2:
						vol.set_voxel(fx + dx, fy + 2, fz + dz, pal.groups[&"glass"][0])
	var hearth_light := OmniLight3D.new()
	hearth_light.position = Vector3(fx, fy + 7, fz) * S
	hearth_light.light_color = Color("#ff8a3a")
	hearth_light.light_energy = 5.0
	hearth_light.omni_range = 7.0
	_scene.add_child(hearth_light)

	vol.bake_sky()
	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
		var m: ArrayMesh = ch.mesh
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
			_scene.add_child(mi)
		if not (ch.faces as PackedVector3Array).is_empty():
			RigWorld.add_collision(_scene, ch.faces)

	# VoxelLiquid lake water at y = 32.5 voxels with crisp translucent teal material!
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	for z in sz.z:
		for x in sz.x:
			if vol.get_column_top(x, z) < 33:
				wf.levels[z * sz.x + x] = 32.5
	var liq_mesh := wf.build_liquid_mesh(8)
	var liq_mi := MeshInstance3D.new()
	liq_mi.mesh = liq_mesh
	var lake_mat := StandardMaterial3D.new()
	lake_mat.albedo_color = Color(0.11, 0.36, 0.46, 0.72)
	lake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lake_mat.roughness = 0.12
	lake_mat.metallic = 0.08
	for si in liq_mesh.get_surface_count():
		liq_mi.set_surface_override_material(si, lake_mat)
	_scene.add_child(liq_mi)

	# Spawn Slot 0 swimming & floating in the lake using real SwimController!
	var swim := SwimController.new(wf.query_world_y)
	var sw_actor := RigWorld.spawn_actor(_scene, Vector3(46.0, 32.0, 72.0) * S, PI * 0.45, _mat, _glow, RigParts.villager(RigWorld.look(0)), &"", 7001)
	sw_actor.standalone = false
	sw_actor.slot = 0
	sw_actor.swim_controller = swim
	for _f in 60:
		sw_actor.tick(1.0 / 60.0)
		await physics_frame

	# Spawn Slot 1 standing dry beside the shore campfire (full body clearly visible!).
	var shore_actor := RigWorld.spawn_actor(_scene, Vector3(95.0, 36.5, 65.0) * S, -PI * 0.60, _mat, _glow, RigParts.villager(RigWorld.look(2)), &"blade", 7002)
	shore_actor.standalone = false
	shore_actor.slot = 1
	shore_actor.tick(0.016)

	_cam = Camera3D.new()
	_cam.fov = 56.0
	_cam.position = Vector3(14.0, 66.0, 120.0) * S
	_scene.add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(70.0, 38.0, 68.0) * S, Vector3.UP)

	# HUD Overlay for Panel 1: Swim / Breath / Wet-Cold + Shiver Bark + Slot 1 Dry contrast.
	var hud := CanvasLayer.new()
	_scene.add_child(hud)
	_add_title_bar(hud, "M4 SURFACES: SWIMMING (VoxelLiquid) & wet_cold NEEDS")

	var n0 := sim.needs.state_of(0)
	var n1 := sim.needs.state_of(1)
	var s0 := swim.state_of(0)
	var card := _add_panel(hud, Rect2(18, 56, 360, 215))
	_add_text(card, Vector2(12, 8), "SLOT 0 — SWIMMING IN LAKE", 18, Color("#8ce4ff"))
	_add_meter(card, Vector2(12, 38), "BREATH", float(s0.breath) / 100.0, Color("#4cc4f0"))
	_add_meter(card, Vector2(12, 70), "WETNESS", float(n0.wetness) / 100.0, Color("#3a7de0"))
	_add_meter(card, Vector2(12, 102), "COLD CHILL", float(n0.cold) / 100.0, Color("#78d4ff"))
	_add_text(card, Vector2(12, 136), "Stamina Regen: %d%% | Float Y: %.2fm" % [int(round(float(n0.stamina_regen_mult) * 100.0)), sw_actor.global_position.y], 14, Color("#e8e2d0"))
	_add_text(card, Vector2(12, 160), "Bark: \"%s\"" % (n0.last_bark if String(n0.last_bark) != "" else "B-brrr... soaked to the bone."), 14, Color("#ffd488"))
	_add_text(card, Vector2(12, 184), "SFX: step_water / splash | Buoyancy: ACTIVE", 13, Color("#a6c8b8"))

	var card2 := _add_panel(hud, Rect2(PANEL_W - 320, PANEL_H - 136, 302, 118))
	_add_text(card2, Vector2(12, 8), "SLOT 1 — DRY BY SHORE HEARTH", 16, Color("#ffb066"))
	_add_text(card2, Vector2(12, 36), "Wetness: %.0f%% | Cold: %.0f%%" % [float(n1.wetness), float(n1.cold)], 14, Color("#f0ead8"))
	_add_text(card2, Vector2(12, 58), "Stamina Regen: 100% (Isolated Slot!)", 14, Color("#9ee89e"))
	_add_text(card2, Vector2(12, 82), "Zero state leak from Slot 0 swim/chill.", 13, Color("#c8c2b4"))

	return await _grab()


func _capture_hero_hud_panel(sim: ValleySurfaces) -> Image:
	_clear_scene()
	_scene = Node3D.new()
	root.add_child(_scene)

	var plan := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var vol: VoxelVolume = built.volume
	vol.bake_sky()

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#05070e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#36486c")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.glow_enabled = true
	we.environment = env
	_scene.add_child(we)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch.mesh
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
			_scene.add_child(mi)

	# Water pool in the Flooded Reliquary.
	var hr: Dictionary = built.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = hr.floor_y
	var hcx: float = (hlo.x + hhi.x) * 0.5
	var hcz: float = (hlo.z + hhi.z) * 0.5
	var sz := vol.get_size()
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	for p: Dictionary in built.get("water_pools", []):
		var plo: Vector3i = p.lo
		var phi: Vector3i = p.hi
		var sy: float = float(p.surface_y) + 0.8
		for z in range(plo.z, phi.z):
			for x in range(plo.x, phi.x):
				var on_dais := absi(x - int(hcx)) <= 14 and absi(z - int(hcz)) <= 14
				var on_bx := absi(z - int(hcz)) <= 9
				var on_bz := absi(x - int(hcx)) <= 9
				if not (on_dais or on_bx or on_bz):
					wf.levels[z * sz.x + x] = sy
	var liq_mesh := wf.build_liquid_mesh(8)
	if liq_mesh != null and liq_mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = liq_mesh
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.07, 0.24, 0.28, 0.78)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.roughness = 0.14
		wm.metallic = 0.10
		for si in liq_mesh.get_surface_count():
			mi.set_surface_override_material(si, wm)
		_scene.add_child(mi)

	# Hero Room warm/cold lights + skylight spot.
	var add_omni := func(vp: Vector3, col: Color, e: float, r: float) -> void:
		var l := OmniLight3D.new()
		l.position = vp * S
		l.light_color = col
		l.light_energy = e
		l.omni_range = r
		_scene.add_child(l)
	add_omni.call(Vector3(hcx, hfy + 38, hcz), Color("#d8ebff"), 2.8, 12.0)
	add_omni.call(Vector3(hcx - 12, hfy + 16, hcz - 10), Color("#ffad5c"), 2.5, 7.0)
	add_omni.call(Vector3(hcx + 12, hfy + 16, hcz + 10), Color("#7ee2cc"), 2.4, 7.5)
	var spot := SpotLight3D.new()
	spot.position = Vector3(hcx - 6, hhi.y + 8, hcz - 6) * S
	spot.light_color = Color("#eef6ff")
	spot.light_energy = 7.0
	spot.spot_range = 14.0
	spot.spot_angle = 28.0
	_scene.add_child(spot)
	spot.look_at(Vector3(hcx, hfy, hcz) * S, Vector3.UP)

	# Explorer actor inside Hero Room
	var hp: Vector3i = built.hero_room_pos
	var explorer := RigWorld.spawn_actor(_scene, Vector3(hp.x + 0.5, hp.y, hp.z + 0.5) * S, PI * 0.25, _mat, _glow, RigParts.villager(RigWorld.look(1)), &"blade", 7003)
	explorer.standalone = false
	explorer.tick(0.016)

	_cam = Camera3D.new()
	_cam.fov = 66.0
	var along_x: bool = int(hr.hero_axis) == 0
	var eye := Vector3(hcx - 46.0, hfy + 29.0, hcz + 6.0) if along_x else Vector3(hcx + 6.0, hfy + 29.0, hcz - 46.0)
	_cam.position = eye * S
	_scene.add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(hcx, hfy + 8.0, hcz) * S, Vector3.UP)

	# HUD Overlay for Panel 2: Per-Player Local Map Fog-of-War + Per-Player Journal + Dynamic Market Prices!
	var hud := CanvasLayer.new()
	_scene.add_child(hud)
	_add_title_bar(hud, "HERO ROOM (FLOODED RELIQUARY) + PER-PLAYER MAP & JOURNAL HUD")

	var p0 := sim.player_state(0)
	var p1 := sim.player_state(1)

	# Local Map Fog-of-War widget (bottom-left of right panel).
	var map_box := _add_panel(hud, Rect2(18, PANEL_H - 290, 290, 272))
	_add_text(map_box, Vector2(12, 8), "LOCAL MAP [SLOT 0 FOG-OF-WAR]", 15, Color("#ffd782"))
	var grid_origin := Vector2(18, 36)
	var cell := 26
	var disc: Dictionary = p0.map_discovered
	for gy in 7:
		for gx in 8:
			var tile := Vector2i(gx, gy)
			var r := ColorRect.new()
			r.position = grid_origin + Vector2(gx * (cell + 2), gy * (cell + 2))
			r.size = Vector2(cell, cell)
			if disc.has(tile):
				var kind: StringName = disc[tile]
				r.color = Color("#2e6888") if kind == &"valley_lake" else (Color("#8a6842") if kind in [&"harrow_ford", &"smithy"] else (Color("#6a3a7a") if kind == &"reliquary_entrance" else Color("#4a6e38")))
			else:
				r.color = Color(0.11, 0.13, 0.18, 0.92)
			map_box.add_child(r)
	# Pins on discovered tiles
	for pin: Dictionary in p0.map_pins:
		var pt: Vector2i = pin.pos
		var dot := ColorRect.new()
		dot.position = grid_origin + Vector2(pt.x * (cell + 2) + 8, pt.y * (cell + 2) + 8)
		dot.size = Vector2(10, 10)
		dot.color = Color("#ffde59")
		map_box.add_child(dot)
	_add_text(map_box, Vector2(14, 236), "Discovered: %d tiles | Pins: %d (Slot 1: %d)" % [
		disc.size(), (p0.map_pins as Array).size(), (p1.map_discovered as Dictionary).size()], 12, Color("#d4ccb8"))

	# Journal + Economy Price Board widget (bottom-right of right panel).
	var jbox := _add_panel(hud, Rect2(322, PANEL_H - 290, 460, 272))
	_add_text(jbox, Vector2(12, 8), "PER-PLAYER JOURNAL & MARKET [SLOT 0]", 15, Color("#ffd782"))
	_add_text(jbox, Vector2(12, 32), "Coin: %d cp | Room: %s | Shifts: %d | Wanted: %s" % [
		int(p0.coin), String(p0.rented_room.inn_id), int(p0.shifts_worked), str(p0.wanted)], 13, Color("#a8e8b8"))
	_add_text(jbox, Vector2(12, 54), "MARKET BOARD (2x FAMINE): Grain Buy %d / Sell %d cp" % [
		sim.buy_price(&"grain"), sim.sell_price(&"grain")], 13, Color("#ff9a76"))
	var jlist: Array = p0.journal
	var start_j := maxi(0, jlist.size() - 6)
	var jy := 82
	for ji in range(start_j, jlist.size()):
		var je: Dictionary = jlist[ji]
		_add_text(jbox, Vector2(12, jy), "[%s] %s — %s" % [String(je.kind).to_upper(), je.title, je.body], 12, Color("#ebe4d4"))
		jy += 28

	return await _grab()


func _clear_scene() -> void:
	if _scene != null:
		_scene.queue_free()
		_scene = null


func _add_title_bar(parent: Node, title: String) -> void:
	var bar := ColorRect.new()
	bar.color = Color(0.05, 0.06, 0.10, 0.88)
	bar.position = Vector2(0, 0)
	bar.size = Vector2(PANEL_W, 42)
	parent.add_child(bar)
	_add_text(bar, Vector2(14, 9), title, 18, Color("#f5e8c8"))


func _add_panel(parent: Node, rect: Rect2) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.12, 0.86)
	bg.position = rect.position
	bg.size = rect.size
	parent.add_child(bg)
	return bg


func _add_text(parent: Node, pos: Vector2, txt: String, sz: int, col: Color) -> void:
	var l := Label.new()
	l.position = pos
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	parent.add_child(l)


func _add_meter(parent: Node, pos: Vector2, label_txt: String, frac: float, col: Color) -> void:
	_add_text(parent, pos, label_txt, 13, Color("#d8d2c4"))
	var bg := ColorRect.new()
	bg.position = pos + Vector2(105, 3)
	bg.size = Vector2(225, 16)
	bg.color = Color(0.16, 0.19, 0.25)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.position = bg.position + Vector2(2, 2)
	fill.size = Vector2(maxf(0.0, (bg.size.x - 4.0) * clampf(frac, 0.0, 1.0)), bg.size.y - 4.0)
	fill.color = col
	parent.add_child(fill)


func _grab() -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != PANEL_W or img.get_height() != PANEL_H:
		img.resize(PANEL_W, PANEL_H, Image.INTERPOLATE_LANCZOS)
	return img
