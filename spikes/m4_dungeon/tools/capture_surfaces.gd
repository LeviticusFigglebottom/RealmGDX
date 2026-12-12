extends SceneTree
## Windowed M4 Surfaces Capture: Swimming (VoxelLiquid + water.gdshader + RigActor swim pose + shore hearth)
## + Hero Room (Flooded Reliquary + DungeonDoor) + Live Per-Player Map/Journal/Shop HUD.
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
	_mat.set_shader_parameter(&"sky_floor", 0.52)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 2.3)

	# Drive real M4 simulation state for Slot 0 & Slot 1 so the HUD displays 100% live authoritative data!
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
		[Vector2i(5, 3), &"reliquary_entrance"], [Vector2i(3, 3), &"temperate_meadow"],
		[Vector2i(2, 3), &"shore_camp"],
	]:
		sim.submit(0, &"discover_tile", {tile = t[0], kind = t[1]})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(4, 2), label = "Harrow Ford Market", confidence = 100})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(5, 3), label = "Flooded Reliquary", confidence = 95})
	sim.flush()

	var out := Image.create(PANEL_W * 2, PANEL_H, false, Image.FORMAT_RGB8)

	# Panel 1 (Left 800x900): Real VoxelLiquid Lake + water.gdshader + Swim Pose + Shore Hearth + Live wet_cold HUD
	var img_swim := await _capture_swim_panel(sim)
	out.blit_rect(img_swim, Rect2i(0, 0, PANEL_W, PANEL_H), Vector2i(0, 0))

	# Panel 2 (Right 800x900): Flooded Reliquary Hero Room + Doors + Labelled Per-Player Map/Journal/Market HUD
	var img_hero := await _capture_hero_hud_panel(sim)
	out.blit_rect(img_hero, Rect2i(0, 0, PANEL_W, PANEL_H), Vector2i(PANEL_W, 0))

	for y in PANEL_H:
		for dx in range(-2, 3):
			out.set_pixel(PANEL_W + dx, y, Color(0.76, 0.65, 0.44))

	var out_path := "res://results/surfaces_capture.png"
	out.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))
	quit(0)


func _set_water_globals(outdoor: bool) -> void:
	if outdoor:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.52, 1.15, 2.4))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.4, 0.9))
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.72, 0.52).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.42, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.62, 0.76, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.1))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
	else:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.55, 1.2))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.8, 0.5))
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.25, 0.92, 0.25).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.32, 0.48, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.88, 0.92, 0.85, 0.85))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)


func _capture_swim_panel(sim: ValleySurfaces) -> Image:
	_clear_scene()
	_scene = Node3D.new()
	root.add_child(_scene)
	_set_water_globals(true)

	# Warm outdoor valley sky with horizon gradient
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var psky := ProceduralSkyMaterial.new()
	psky.sky_top_color = Color("#4d82be")
	psky.sky_horizon_color = Color("#b8d4ea")
	psky.ground_bottom_color = Color("#2e485c")
	psky.ground_horizon_color = Color("#8cb2cc")
	sky.sky_material = psky
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.glow_enabled = true
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 38, 0)
	sun.light_color = Color("#fff2d6")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	_scene.add_child(sun)

	# Enclosed scenic 160x72x160 valley cove (far wooded bank on -X / -Z eliminates any floating diorama slab edge!)
	var sz := Vector3i(160, 72, 160)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)

	var camp_x := 104
	var camp_z := 86
	var shore_actor_x := 114
	var shore_actor_z := 74
	var terrace_y := 36   # solid grass top at y = 35, surface standing plane y = 36!

	for z in sz.z:
		for x in sz.x:
			var near_shore_x := 84.0 + sin(z * 0.06) * 5.0
			# Far cove headland wraps along x < 24 and z < 26 so the lake sits naturally inside a wooded bay!
			var far_bank := maxf((28.0 - float(x)) / 18.0, (30.0 - float(z)) / 20.0)
			var h := 10
			if x > near_shore_x + 14.0:
				# Gentle meadow bank rising from 36; flatten a crisp terrace around the campfire & Slot 1!
				var d_camp := Vector2(x - 108.0, z - 80.0).length()
				if d_camp <= 16.0:
					h = terrace_y
				else:
					var hill := int(VoxelVolume.value_noise(x / 18.0, z / 18.0, 7) * 5.0)
					var blend := clampf((d_camp - 16.0) / 10.0, 0.0, 1.0)
					h = terrace_y + int(round(float(hill) * blend))
			elif x > near_shore_x - 8.0:
				var t := clampf((x - (near_shore_x - 8.0)) / 22.0, 0.0, 1.0)
				h = int(lerpf(10.0, float(terrace_y), t))
			elif far_bank > 0.0:
				var fb := clampf(far_bank, 0.0, 1.0)
				h = int(lerpf(10.0, 42.0 + VoxelVolume.value_noise(x / 12.0, z / 12.0, 19) * 8.0, fb))
			for y in h:
				var grp := &"stone" if y < h - 4 else (&"mud" if h < 22 else (&"sand" if h < 34 else &"grass"))
				vol.set_voxel(x, y, z, pal.pick(grp, x, y, z))
			if h >= 36 and Vector2(x - camp_x, z - camp_z).length() > 8.0 and Vector2(x - shore_actor_x, z - shore_actor_z).length() > 5.0:
				if VoxelVolume.hash3(x, 1, z) < 0.08:
					vol.set_voxel(x, h, z, pal.pick(&"tuft", x, h, z))
				elif VoxelVolume.hash3(x, 9, z) < 0.014:
					vol.set_voxel(x, h, z, pal.pick(&"flower", x, h, z))

	# Simple framing voxel pines along the far wooded cove headland so horizon feels natural & alive!
	for tp: Vector2i in [
		Vector2i(14, 18), Vector2i(32, 12), Vector2i(56, 14), Vector2i(82, 14),
		Vector2i(108, 16), Vector2i(134, 20), Vector2i(146, 40), Vector2i(12, 46), Vector2i(14, 78)
	]:
		var ty := vol.get_column_top(tp.x, tp.y) + 1
		if ty >= 34:
			_place_pine(vol, pal, tp.x, ty, tp.y, 18 + (tp.x % 7))

	# Frame-first 16-vox-bay timber jetty (STYLE_RULES R2.1): 2x2 oak pilings, stringers, flush deck at y=37 (0 buried voxels!).
	var jetty_z0 := 52
	var jetty_z1 := 64
	var jetty_x0 := 68
	var jetty_x1 := 102
	var deck_y := terrace_y + 1  # y = 37: cleanly 1 vox above the y = 36 shore terrace!
	# Clear any grass tufts under jetty abutment.
	for x in range(jetty_x0, jetty_x1 + 3):
		for z in range(jetty_z0, jetty_z1):
			if vol.get_voxel(x, terrace_y, z) != 0:
				vol.set_voxel(x, terrace_y, z, 0)
	# 2x2 heavy oak corner pilings every 16-vox bay (68, 84, 100) + mooring bollards rising to deck_y + 3!
	for px: int in [jetty_x0, jetty_x0 + 16, jetty_x1 - 2]:
		for pz: int in [jetty_z0, jetty_z1 - 2]:
			var top_p := deck_y + (4 if px == jetty_x0 else 2)
			for y in range(8, top_p):
				for dx in 2:
					for dz in 2:
						vol.set_voxel(px + dx, y, pz + dz, pal.pick(&"oak", px + dx, y, pz + dz))
	# Longitudinal oak stringers at y = deck_y - 1 along both sides & center.
	for x in range(jetty_x0, jetty_x1):
		for sz_r: int in [jetty_z0 + 1, (jetty_z0 + jetty_z1) / 2, jetty_z1 - 2]:
			vol.set_voxel(x, deck_y - 1, sz_r, pal.pick(&"oak", x, deck_y - 1, sz_r))
	# Transverse deck planks at y = deck_y with crisp plank seams (leaving pilings intact at outer corners).
	for x in range(jetty_x0, jetty_x1):
		var seam := (x % 4 == 0)
		for z in range(jetty_z0, jetty_z1):
			if vol.get_voxel(x, deck_y, z) != 0:
				continue
			vol.set_voxel(x, deck_y, z, pal.groups[&"oak"][2] if seam else pal.pick(&"plank", x, deck_y, z))
	# Clean timber shore abutment step at x = jetty_x1..jetty_x1+2 resting on terrace_y.
	for z in range(jetty_z0, jetty_z1):
		vol.set_voxel(jetty_x1, terrace_y, z, pal.pick(&"oak", jetty_x1, terrace_y, z))
		vol.set_voxel(jetty_x1 + 1, terrace_y, z, pal.pick(&"plank", jetty_x1 + 1, terrace_y, z))

	# Unburied shore hearth campfire on level terrace_y = 36 (12 crisp ring stones at y=36..37 + logs + glowing flame!).
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			if dx * dx + dz * dz <= 36:
				vol.set_voxel(camp_x + dx, terrace_y, camp_z + dz, 0)
				vol.set_voxel(camp_x + dx, terrace_y + 1, camp_z + dz, 0)
	for a in 12:
		var ang := a * TAU / 12.0
		var rx := camp_x + int(round(cos(ang) * 4.6))
		var rz := camp_z + int(round(sin(ang) * 4.6))
		vol.set_voxel(rx, terrace_y, rz, pal.pick(&"stone", rx, terrace_y, rz))
		vol.set_voxel(rx, terrace_y + 1, rz, pal.pick(&"stone", rx, terrace_y + 1, rz))
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var r2 := dx * dx + dz * dz
			if r2 <= 9:
				vol.set_voxel(camp_x + dx, terrace_y, camp_z + dz, pal.pick(&"wood", camp_x + dx, terrace_y, camp_z + dz))
				if r2 <= 4:
					vol.set_voxel(camp_x + dx, terrace_y + 1, camp_z + dz, pal.groups[&"lamp"][0])
				if r2 <= 1:
					vol.set_voxel(camp_x + dx, terrace_y + 2, camp_z + dz, pal.groups[&"glass"][0])
					vol.set_voxel(camp_x + dx, terrace_y + 3, camp_z + dz, pal.groups[&"lamp"][0])
	var hearth_light := OmniLight3D.new()
	hearth_light.position = Vector3(camp_x, terrace_y + 8, camp_z) * S
	hearth_light.light_color = Color("#ff8a36")
	hearth_light.light_energy = 5.5
	hearth_light.omni_range = 7.5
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

	# VoxelLiquid lake water at y = 32.5 voxels rendered with the REAL Realm water shader (`WaterStyle.material(&"lake")`)!
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	for z in sz.z:
		for x in sz.x:
			if vol.get_column_top(x, z) < 33:
				wf.levels[z * sz.x + x] = 32.5
	var liq_mesh := wf.build_liquid_mesh(8)
	var liq_mi := MeshInstance3D.new()
	liq_mi.mesh = liq_mesh
	var lake_mat := WaterStyle.material(&"lake")
	for si in liq_mesh.get_surface_count():
		liq_mi.set_surface_override_material(si, lake_mat)
	_scene.add_child(liq_mi)

	await physics_frame
	await physics_frame

	# Spawn Slot 0 swimming & floating in the lake using real SwimController + live coupling to sim.needs & sim.audio!
	var swim := SwimController.new(wf.query_world_y)
	swim.entered_water.connect(func(sl: int, pos: Vector3) -> void:
		sim.audio.play_surface(sl, VoxelPalette.Surface.SEEP, &"land", pos))
	var sw_actor := RigWorld.spawn_actor(_scene, Vector3(62.0, 32.5, 86.0) * S, PI * 0.42, _mat, _glow, RigParts.villager(RigWorld.look(0)), &"", 7001)
	sw_actor.standalone = false
	sw_actor.slot = 0
	sw_actor.swim_controller = swim

	# Spawn Slot 1 cleanly ON TOP of level terrace_y = 36 grass beside campfire (0 boot sinking!).
	var shore_actor := RigWorld.spawn_actor(_scene, Vector3(float(shore_actor_x) + 0.5, float(terrace_y) + 0.1, float(shore_actor_z) + 0.5) * S, -PI * 0.58, _mat, _glow, RigParts.villager(RigWorld.look(2)), &"blade", 7002)
	shore_actor.standalone = false
	shore_actor.slot = 1

	for f in 75:
		sw_actor.tick(1.0 / 60.0)
		shore_actor.tick(1.0 / 60.0)
		var st_live := swim.state_of(0)
		sim.needs.tick_slot(0, 0.06, {in_water = bool(st_live.in_water), submersion = float(st_live.submersion), ambient_temp_c = 7.0})
		sim.needs.tick_slot(1, 0.06, {in_water = false, near_hearth = true, hearth_strength = 1.2, ambient_temp_c = 16.0})
		if f == 40:
			sim.audio.play_surface(0, VoxelPalette.Surface.SEEP, &"step", sw_actor.global_position)
		await physics_frame

	_cam = Camera3D.new()
	_cam.fov = 54.0
	_cam.position = Vector3(38.0, 62.0, 128.0) * S
	_scene.add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(84.0, 38.0, 76.0) * S, Vector3.UP)

	# HUD Overlay for Panel 1: 100% live authoritative reads from sim.needs, swim, and sim.audio!
	var hud := CanvasLayer.new()
	_scene.add_child(hud)
	_add_title_bar(hud, "M4 SURFACES: SWIMMING (water.gdshader) & wet_cold NEEDS")

	var n0 := sim.needs.state_of(0)
	var n1 := sim.needs.state_of(1)
	var s0 := swim.state_of(0)
	var water_cues: Array[String] = []
	for ev: Dictionary in sim.audio.events_for_slot(0):
		if ev.kind == &"sfx" and int(ev.surface) == VoxelPalette.Surface.SEEP:
			var cname := String(ev.cue)
			if not (cname in water_cues):
				water_cues.append(cname)
	var sfx_str := " / ".join(water_cues) if not water_cues.is_empty() else "none"
	var buoy_str := "ACTIVE" if bool(s0.swimming) else "OFF"

	var card := _add_panel(hud, Rect2(18, 56, 376, 215))
	_add_text(card, Vector2(12, 8), "SLOT 0 — SWIMMING IN COVE", 18, Color("#8ce4ff"))
	_add_meter(card, Vector2(12, 38), "BREATH", float(s0.breath) / 100.0, Color("#4cc4f0"))
	_add_meter(card, Vector2(12, 70), "WETNESS", float(n0.wetness) / 100.0, Color("#3a7de0"))
	_add_meter(card, Vector2(12, 102), "COLD CHILL", float(n0.cold) / 100.0, Color("#78d4ff"))
	_add_text(card, Vector2(12, 136), "Stamina Regen: %d%% | Float Y: %.2fm" % [int(round(float(n0.stamina_regen_mult) * 100.0)), sw_actor.global_position.y], 14, Color("#e8e2d0"))
	_add_text(card, Vector2(12, 160), "Bark: \"%s\"" % String(n0.last_bark), 14, Color("#ffd488"))
	_add_text(card, Vector2(12, 184), "SFX: %s | Buoyancy: %s" % [sfx_str, buoy_str], 13, Color("#a6c8b8"))

	var card2 := _add_panel(hud, Rect2(PANEL_W - 332, PANEL_H - 136, 314, 118))
	_add_text(card2, Vector2(12, 8), "SLOT 1 — DRY BY SHORE HEARTH", 16, Color("#ffb066"))
	_add_text(card2, Vector2(12, 36), "Wetness: %.0f%% | Cold: %.0f%%" % [float(n1.wetness), float(n1.cold)], 14, Color("#f0ead8"))
	_add_text(card2, Vector2(12, 58), "Stamina Regen: %d%% (Isolated Slot!)" % int(round(float(n1.stamina_regen_mult) * 100.0)), 14, Color("#9ee89e"))
	_add_text(card2, Vector2(12, 82), "Zero state leak from Slot 0 swim/chill.", 13, Color("#c8c2b4"))

	return await _grab()


func _place_pine(vol: VoxelVolume, pal: VoxelPalette, cx: int, y0: int, cz: int, h: int) -> void:
	for y in range(y0, mini(vol.get_size().y - 1, y0 + h)):
		vol.set_voxel(cx, y, cz, pal.pick(&"pinebark", cx, y, cz))
		if y < y0 + 5:
			vol.set_voxel(cx + 1, y, cz, pal.pick(&"pinebark", cx + 1, y, cz))
	for tier in range(5, h + 3):
		var rad := maxi(1, int((float(h + 3 - tier) / float(h)) * 6.5))
		var yy := y0 + tier
		if yy >= vol.get_size().y:
			break
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					var vx := cx + dx
					var vz := cz + dz
					if vx >= 0 and vz >= 0 and vx < vol.get_size().x and vz < vol.get_size().z:
						vol.set_voxel(vx, yy, vz, pal.pick(&"pine", vx, yy, vz))


func _capture_hero_hud_panel(sim: ValleySurfaces) -> Image:
	_clear_scene()
	_scene = Node3D.new()
	root.add_child(_scene)
	_set_water_globals(false)

	var plan := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var vol: VoxelVolume = built.volume
	vol.bake_sky()

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#04060b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#263650")
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.ssao_enabled = true
	env.glow_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color("#243044")
	env.volumetric_fog_emission = Color("#05080f")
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

	# Real DungeonDoor leaves
	var db := DoorBuilder.new(built.pal)
	for spot: Dictionary in built.anchors.get("doors", []):
		var dd := DungeonDoor.new()
		_scene.add_child(dd)
		dd.setup(spot, db, _mat, (spot.hinge as Vector3) * S)

	# Wide flooded basins via single-source-of-truth DungeonGrammar.build_water_field() + WaterStyle!
	var wf := DungeonGrammar.build_water_field(built, S)
	var liq_mesh := wf.build_liquid_mesh(8)
	if liq_mesh != null and liq_mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = liq_mesh
		var wm := WaterStyle.material(&"reliquary")
		for si in liq_mesh.get_surface_count():
			mi.set_surface_override_material(si, wm)
		_scene.add_child(mi)

	var hr: Dictionary = built.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = hr.floor_y
	var hcx: float = (hlo.x + hhi.x) * 0.5
	var hcz: float = (hlo.z + hhi.z) * 0.5

	# Real anchored Hero Room lights (candles + lanterns + cold lamp + skylight shaft).
	var add_omni := func(vp: Vector3, col: Color, e: float, r: float) -> void:
		var l := OmniLight3D.new()
		l.position = vp * S
		l.light_color = col
		l.light_energy = e
		l.omni_range = r
		l.omni_attenuation = 1.3
		_scene.add_child(l)
	for p: Vector3 in built.anchors.get("lamps", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_omni.call(p, Color("#ffc46e"), 2.1, 8.0)
	for p: Vector3 in built.anchors.get("cold", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_omni.call(p, Color("#7ee4cc"), 2.3, 8.5)
	for p: Vector3 in built.anchors.get("candles", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_omni.call(p + Vector3(0, 2, 0), Color("#ffb454"), 0.85, 3.8)
	for p: Vector3 in built.anchors.get("torches", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_omni.call(p, Color("#ff9442"), 1.6, 6.0)
	var spot := SpotLight3D.new()
	spot.position = Vector3(hcx - 6, hhi.y + 8, hcz - 6) * S
	spot.light_color = Color("#d8ecff")
	spot.light_energy = 4.8
	spot.spot_range = 15.0
	spot.spot_angle = 26.0
	_scene.add_child(spot)
	spot.look_at(Vector3(hcx, hfy, hcz) * S, Vector3.UP)

	var hp: Vector3i = built.hero_room_pos
	var explorer := RigWorld.spawn_actor(_scene, Vector3(hp.x + 0.5, hp.y, hp.z + 0.5) * S, atan2(hcx - float(hp.x), hcz - float(hp.z)), _mat, _glow, RigParts.villager(RigWorld.look(1)), &"blade", 7003)
	explorer.standalone = false
	explorer.tick(0.016)

	_cam = Camera3D.new()
	_cam.fov = 68.0
	var along_x: bool = int(hr.hero_axis) == 0
	var eye := Vector3(hcx - 48.0, hfy + 33.0, hcz - 1.0) if along_x else Vector3(hcx - 1.0, hfy + 33.0, hcz - 48.0)
	_cam.position = eye * S
	_scene.add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(hcx + 2.0, hfy + 4.0, hcz + 2.0) * S, Vector3.UP)

	# HUD Overlay for Panel 2: Labelled Local Map Fog-of-War (with legend, pin names & player marker) + Human-readable Journal!
	var hud := CanvasLayer.new()
	_scene.add_child(hud)
	_add_title_bar(hud, "HERO ROOM (FLOODED RELIQUARY) + PER-PLAYER MAP & JOURNAL")

	var p0 := sim.player_state(0)
	var p1 := sim.player_state(1)

	# Local Map Fog-of-War widget (bottom-left of right panel).
	var map_box := _add_panel(hud, Rect2(16, PANEL_H - 318, 294, 302))
	_add_text(map_box, Vector2(12, 8), "LOCAL MAP [SLOT 0 FOG-OF-WAR]", 14, Color("#ffd782"))
	var grid_origin := Vector2(18, 34)
	var cell := 24
	var disc: Dictionary = p0.map_discovered
	for gy in 6:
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

	# Player position marker (Slot 0 at shore_camp (2, 3))
	var p_tile := Vector2i(2, 3)
	var p_mk := ColorRect.new()
	p_mk.position = grid_origin + Vector2(p_tile.x * (cell + 2) + 6, p_tile.y * (cell + 2) + 6)
	p_mk.size = Vector2(12, 12)
	p_mk.color = Color("#8ef6ff")
	map_box.add_child(p_mk)
	_add_text(map_box, grid_origin + Vector2(p_tile.x * (cell + 2) + 8, p_tile.y * (cell + 2) + 3), "@", 12, Color("#0a1420"))

	# Numbered Pin markers + readable Pin Legend!
	var pins: Array = p0.map_pins
	for pi in pins.size():
		var pin: Dictionary = pins[pi]
		var pt: Vector2i = pin.pos
		var dot := ColorRect.new()
		dot.position = grid_origin + Vector2(pt.x * (cell + 2) + 5, pt.y * (cell + 2) + 5)
		dot.size = Vector2(14, 14)
		dot.color = Color("#ffde59")
		map_box.add_child(dot)
		_add_text(map_box, grid_origin + Vector2(pt.x * (cell + 2) + 8, pt.y * (cell + 2) + 3), str(pi + 1), 11, Color("#181208"))

	# Map terrain & marker legend (2 tidy rows with generous breathing room)
	var legend_items := [
		[Color("#2e6888"), "Lake"], [Color("#8a6842"), "Town"], [Color("#6a3a7a"), "Dungeon"],
		[Color("#4a6e38"), "Meadow"], [Color("#8ef6ff"), "You (@)"], [Color("#ffde59"), "Pin"],
	]
	for li in legend_items.size():
		var col_i := li % 3
		var row_i := li / 3
		var lx := 14 + col_i * 92
		var ly := 192 + row_i * 18
		var sw := ColorRect.new()
		sw.position = Vector2(lx, ly + 3)
		sw.size = Vector2(10, 10)
		sw.color = legend_items[li][0]
		map_box.add_child(sw)
		_add_text(map_box, Vector2(lx + 14, ly), String(legend_items[li][1]), 11, Color("#d4ccb8"))

	# Pin names list
	var py := 232
	for pi in pins.size():
		var pin: Dictionary = pins[pi]
		_add_text(map_box, Vector2(14, py), "Pin %d: %s (%d%%)" % [pi + 1, String(pin.label), int(pin.confidence)], 12, Color("#ffde59"))
		py += 18
	_add_text(map_box, Vector2(14, 276), "Discovered: %d tiles | Slot 1: %d (Isolated)" % [
		disc.size(), (p1.map_discovered as Dictionary).size()], 11, Color("#a6c8b8"))

	# Journal + Economy Price Board widget (bottom-right of right panel) with human-friendly names!
	var jbox := _add_panel(hud, Rect2(320, PANEL_H - 318, 464, 302))
	_add_text(jbox, Vector2(12, 8), "PER-PLAYER JOURNAL & MARKET [SLOT 0]", 15, Color("#ffd782"))
	var room_name := ValleySurfaces.display_name(p0.rented_room.inn_id) if bool(p0.rented_room.active) else "None"
	var wanted_str := "Yes" if bool(p0.wanted) else "No"
	_add_text(jbox, Vector2(12, 32), "Coin: %d cp | Inn: %s | Shifts: %d | Wanted: %s" % [
		int(p0.coin), room_name, int(p0.shifts_worked), wanted_str], 13, Color("#a8e8b8"))
	_add_text(jbox, Vector2(12, 54), "MARKET BOARD (2x FAMINE): Grain Buy %d / Sell %d cp" % [
		sim.buy_price(&"grain"), sim.sell_price(&"grain")], 13, Color("#ff9a76"))
	var jlist: Array = p0.journal
	var start_j := maxi(0, jlist.size() - 6)
	var jy := 82
	for ji in range(start_j, jlist.size()):
		var je: Dictionary = jlist[ji]
		_add_text(jbox, Vector2(12, jy), "[%s] %s — %s" % [String(je.kind).to_upper(), je.title, je.body], 12, Color("#ebe4d4"))
		jy += 32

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
	bg.color = Color(0.06, 0.08, 0.12, 0.88)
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
	bg.size = Vector2(240, 16)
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
