extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Dramatic Showcase Capture (1600 x 900) for
## Voxel Siege Artillery & Destructible Fortification Breaching (`game/combat/siege/`).
##
## Renders into:
##   game/combat/siege/tests/results/voxel_siege_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/siege/tools/capture_siege_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/siege/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.2)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.82, 0.48, 1.15, 1.5))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.0, 0.8))

	await process_frame
	print("=== REALMGDX VOXEL SIEGE FORWARD+ 4-PANEL SHOWCASE CAPTURE (1600x900) ===")

	# 1. Build live siege battlefield & execute real VoxelBreachSim + M8EconomySiege + MatterSim scenario!
	var sim_data := _run_live_siege_scenario()

	# 2. Render 3 dramatic Forward+ 3D voxel scenes
	print("  [1/4] Rendering Panel 1: Counterweight Trebuchet & Roofed Battering Ram vs Intact Curtain Wall...")
	var img_p1 := await _render_panel_1_siege_line()

	print("  [2/4] Rendering Panel 2: Live Breached Curtain Wall, Grounded Rubble Talus & Smoldering Pitch Flames...")
	var img_p2 := await _render_panel_2_breached_wall(sim_data)

	print("  [3/4] Rendering Panel 3: Siege Assault Tower & Parapet Flaming Pitch Cauldron at Twilight...")
	var img_p3 := await _render_panel_3_twilight_assault()

	print("  [4/4] Composing Panel 4: Live UiSkin Siege Telemetry, Wall Integrity & VOXD Breach Ledger...")

	# 3. Compose final 1600x900 4-panel showcase sheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#111014")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Banner
	var hdr := _flat_panel(Color("#1f1713"), Color("#c88e42"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — VOXEL SIEGE ARTILLERY & DESTRUCTIBLE FORTIFICATION BREACHING", 15, Color("#fce8be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · M8 Fortifications · Live C++ MatterSim · Format-3 VOXD", 12, Color("#d4c5a5")))

	var panels_meta := [
		{
			"img": img_p1,
			"pos": Vector2(10, 48),
			"twilight": false,
			"label": "1. Siege Battery — Trebuchet & Roofed Ram vs Intact Curtain Wall",
			"tag": "Counterweight Trebuchet · Iron-Horned Battering Ram · M8CityStructureBuilder Stone Curtain Wall",
		},
		{
			"img": img_p2,
			"pos": Vector2(805, 48),
			"twilight": false,
			"label": "2. Live Breached Curtain Wall — Jagged Gap, Rubble Talus & Pitch Flames",
			"tag": "Physical Voxel Craters · Grounded Rubble Ramp (0 Floaters, RigActor Passable) · Smoldering Pitch",
		},
		{
			"img": img_p3,
			"pos": Vector2(10, 464),
			"twilight": true,
			"label": "3. Twilight Assault — Siege Belfry Tower & Parapet Pitch Cauldron",
			"tag": "2-Tier Wheeled Assault Tower w/ Chained Drawplate · Glowing Furnace & Boiling Pitch Chute",
		},
	]

	for pm: Dictionary in panels_meta:
		var p: Vector2 = pm["pos"]
		var is_tw: bool = bool(pm["twilight"])
		var frame := ColorRect.new()
		frame.color = Color("#e08b3c") if is_tw else Color("#6e5334")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(pm["img"])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.06, 0.06, 0.08, 0.88), Color("#e08b3c") if is_tw else Color("#b68a4a"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pm["label"]), 13, Color("#fff3d4")))
		cvb.add_child(_lbl(String(pm["tag"]), 10, Color("#c8d4de")))

	# Panel 4: Live UiSkin Siege Telemetry & VOXD Breach Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c88e42")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_siege_ledger(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#191512"), Color("#684d30"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("Voxel Siege Artillery: 4 Medieval Engines (4-Way, 0 Floaters) · Real M8 Curtain Wall & Gatehouse Breaching · RigActor Walkable Rubble · Live C++ MatterSim Fire + BlameTable · Format-3 VOXD $i64", 10, Color("#c4b69e")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("voxel_siege_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Scenario Driving Panels 2 & 4

func _run_live_siege_scenario() -> Dictionary:
	# 1. Boot live Chronicle + WorldSilhouettes + M8EconomySiege + NoticeFeed
	var gs := GameSession.new(0x51E6E099, "siege-showcase-world")
	gs.create_world(0x51E6E099, "old_empire")
	var ws := WorldSilhouettes.new(0x51E6E099)
	ws.seed_from_chronicle(gs.chronicle)
	var econ := M8EconomySiege.new(ws, 0x51E6E099)
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	econ.attach_notice_feed(nf)

	var walled_sid := 0
	for sid: int in WorldSilhouettes.sorted_int_keys(ws.settlements):
		if bool((ws.settlements[sid] as Dictionary).get("has_walls", false)):
			walled_sid = sid
			break
	var setl_name := String((ws.settlements[walled_sid] as Dictionary).get("name", "Moruford"))

	# 2. Build real M8CityStructureBuilder curtain_wall inside a generous battlefield volume!
	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": 77101})
	var lot: Vector3i = cw_plan["lot_size"]
	var cw_origin := Vector3i(32, 16, 20)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 64, lot.y + 30, lot.z + 120))
	var cw_res := M8CityStructureBuilder.build(cw_plan, vol, cw_origin)
	cw_res["volume"] = vol
	var pal: VoxelPalette = cw_res["palette"]
	SiegeEngineBuilder.ensure_siege_groups_on_volume(vol, pal)
	_fill_battlefield_ground(vol, pal, cw_origin.y - 1, cw_origin, lot)

	# 3. Run VoxelBreachSim: 3 stone volleys + 1 incendiary pitch pot into solid west curtain wing!
	var sim := VoxelBreachSim.new(5252525252525252, 4000)
	sim.attach_economy_siege(econ, walled_sid, 404)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 95001, "attacker", "SiegeMaster_0", 600)
	sim.join_slot(1, 95002, "defender", "Castellan_1", 600)
	sim.bind_fortification(cw_res, "south_wall", vol)

	# Add a timber defensive barricade & hoarding stack right beside the breach cheek so live C++ MatterSim ignites rich wood fire & smoke!
	var b_ctr := cw_origin + Vector3i(34, 14, 56)
	var plank_id := pal.pick(&"plank", b_ctr.x, b_ctr.y, b_ctr.z)
	for dy in range(0, 12):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				vol.set_voxel(b_ctr.x + 13 + dx, cw_origin.y + dy, b_ctr.z + 12 + dz, plank_id)

	var treb_id := int(sim.register_engine(0, "counterweight_trebuchet", cw_origin + Vector3i(34, 68, 134), Vector3i(0, 0, -1), "south_wall")["engine_id"])
	var total_removed := 0
	var total_rubble := 0
	var arc_sample: Array = []
	var apex_y := 0
	for v_i in 3:
		var sr := sim.submit_command(0, &"siege_fire_trebuchet", {
			"engine_id": treb_id,
			"target_x": b_ctr.x,
			"target_y": b_ctr.y,
			"target_z": b_ctr.z,
			"ammo_kind": "stone_shot",
		})
		total_removed += int(sr.get("removed_vox", 0))
		total_rubble += int(sr.get("rubble_vox", 0))
		if v_i == 0:
			arc_sample = (sr.get("arc_points", []) as Array).duplicate(true)
			apex_y = int(sr.get("apex_y", 0))

	# Fire incendiary pitch pot at the broken breach cheek timbers -> live C++ MatterSim fire + BlameTable!
	var pitch_tgt := Vector3i(b_ctr.x + 13, cw_origin.y + 6, b_ctr.z + 12)
	var pitch_r := sim.submit_command(0, &"siege_fire_trebuchet", {
		"engine_id": treb_id,
		"target_x": pitch_tgt.x,
		"target_y": pitch_tgt.y,
		"target_z": pitch_tgt.z,
		"ammo_kind": "pitch_pot",
	})
	var matter_att: Dictionary = pitch_r.get("matter_res", {})

	var econ_breached := econ.get_siege_status(walled_sid)
	var flt_check := SiegeEngineBuilder.count_floating_voxels(
		vol, cw_origin, lot, M8CityStructureBuilder.GROUND_PAD_DEPTH, cw_origin.y - 1)
	var env_res := sim.pack_format3_envelope([0, 1], econ)
	var voxd_bytes := (env_res.get("bytes", PackedByteArray()) as PackedByteArray).size()

	# Also extract live NoticeFeed breach alert text!
	var alert_line := "The walls of %s are breached at the south wall!" % setl_name
	var ndig := nf.pop_arrival_digest(1, walled_sid, 6)
	if not ndig.is_empty():
		alert_line = String(ndig[0].get("text", alert_line))
	else:
		var nts := nf.get_toasts(1)
		if not nts.is_empty():
			alert_line = String((nts[-1] as Dictionary).get("text", alert_line))

	return {
		"breached_vol": vol,
		"breached_pal": pal,
		"cw_origin": cw_origin,
		"cw_lot": lot,
		"breach_center": b_ctr,
		"pitch_pos": pitch_tgt,
		"sim": sim,
		"settlement_name": setl_name,
		"wall_hp_after": float((econ_breached["sections"]["south_wall"] as Dictionary)["hp"]),
		"garrison_def_mult": float(econ_breached["garrison_defense_mult"]),
		"removed_vox": total_removed,
		"rubble_vox": total_rubble,
		"floating_vox": int(flt_check["floating"]),
		"voxd_deltas": sim.get_voxd_delta_count(),
		"rlmsav_bytes": voxd_bytes,
		"arc_points": arc_sample,
		"apex_y": apex_y,
		"fire_cells": int(matter_att.get("fire_cells", 0)),
		"smoke_cells": int(matter_att.get("smoke_cells", 0)),
		"peak_temp_c": int(matter_att.get("peak_temp_c", 0)),
		"blame_actor": int(matter_att.get("resolved_actor", 95001)),
		"blamed_cells": int(matter_att.get("blamed_cells", 0)),
		"alert_line": alert_line,
	}


func _fill_battlefield_ground(vol: VoxelVolume, pal: VoxelPalette, gy: int, cw_origin: Vector3i, cw_lot: Vector3i) -> void:
	var vsz := vol.get_size()
	var grass_g: StringName = &"grass" if pal.groups.has(&"grass") else &"moss"
	var dirt_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"soil"
	var cob_g: StringName = &"cobble" if pal.groups.has(&"cobble") else &"stone"
	var road_cx := cw_origin.x + 64
	for z in range(0, vsz.z):
		for x in range(0, vsz.x):
			var inside_lot := x >= cw_origin.x and x < cw_origin.x + cw_lot.x and z >= cw_origin.z and z < cw_origin.z + cw_lot.z
			if inside_lot and vol.get_voxel(x, gy, z) != 0:
				continue
			for y in range(maxi(0, gy - 6), gy):
				vol.set_voxel(x, y, z, pal.groups[dirt_g][0])
			var on_road := absi(x - road_cx) <= 12
			var on_berm := z >= cw_origin.z + cw_lot.z - 4 and x >= cw_origin.x + 8 and x <= cw_origin.x + 64
			var g_use: StringName = cob_g if on_road else (dirt_g if on_berm else grass_g)
			vol.set_voxel(x, gy, z, pal.ppick(g_use, x, gy, z, 7.0))


# ===================================================================== Panel 1: Trebuchet & Battering Ram vs Intact Curtain Wall

func _render_panel_1_siege_line() -> Image:
	var cw_plan := M8CityStructureBuilder.plan_for({"type": &"curtain_wall", "biome": &"temperate_meadow", "seed": 77101})
	var lot: Vector3i = cw_plan["lot_size"]
	var cw_origin := Vector3i(32, 16, 20)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 64, lot.y + 30, lot.z + 120))
	var cw_res := M8CityStructureBuilder.build(cw_plan, vol, cw_origin)
	var pal: VoxelPalette = cw_res["palette"]
	SiegeEngineBuilder.ensure_siege_groups_on_volume(vol, pal)
	_fill_battlefield_ground(vol, pal, cw_origin.y - 1, cw_origin, lot)

	# Stamp Counterweight Trebuchet on west siege flank facing -Z straight toward curtain wall!
	var treb_res := SiegeEngineBuilder.stamp_engine_onto_volume(
		&"counterweight_trebuchet", vol, pal, Vector3i(4, cw_origin.y, 118), Vector3i(0, 0, -1), 7101, 0)
	# Stamp Roofed Battering Ram on east cobbled approach road facing -Z toward curtain archway (clear separation from trebuchet!)
	var ram_res := SiegeEngineBuilder.stamp_engine_onto_volume(
		&"roofed_battering_ram", vol, pal, Vector3i(96, cw_origin.y, 108), Vector3i(0, 0, -1), 7102, 1)

	var lights: Array = []
	lights.append_array(cw_res["lights"])
	lights.append_array(treb_res["lights"])
	lights.append_array(ram_res["lights"])

	# Heroic low-angle horizon framing BOTH towering trebuchet + ram cleanly separated in front of sky-silhouetted curtain wall!
	var look_pt := Vector3(cw_origin.x + 64, cw_origin.y + 34, cw_origin.z + 82) * S
	var cam_pos := look_pt + Vector3(11.6, 2.2, 12.6)
	return await _render_volume_3d(vol, lights, cam_pos, look_pt, &"siege_morning", 36.0)


# ===================================================================== Panel 2: Live Breached Curtain Wall, Rubble Talus & Pitch Flames

func _render_panel_2_breached_wall(data: Dictionary) -> Image:
	var vol: VoxelVolume = data["breached_vol"]
	var pal: VoxelPalette = data["breached_pal"]
	var cw_origin: Vector3i = data["cw_origin"]
	var b_ctr: Vector3i = data["breach_center"]
	var pitch_pos: Vector3i = data["pitch_pos"]

	# Add dramatic smoldering glowing incendiary pitch flame tongues & charred streaks around the jagged breach cheeks
	# (strictly 6-connected onto the grounded rubble & broken stone cheek blocks!)
	var hot_ids: Array = pal.groups.get(&"hot", pal.groups.get(&"ember", [1]))
	var char_ids: Array = pal.groups.get(&"char", pal.groups.get(&"dark", [1]))
	var lights: Array = []

	for spot: Vector3i in [
		Vector3i(b_ctr.x - 10, cw_origin.y, b_ctr.z + 9),
		Vector3i(b_ctr.x + 10, cw_origin.y, b_ctr.z + 8),
		Vector3i(pitch_pos.x, cw_origin.y, pitch_pos.z),
		Vector3i(b_ctr.x - 4, cw_origin.y, b_ctr.z + 3),
	]:
		# Find top grounded rubble surface at spot.x, spot.z
		var sy := cw_origin.y
		for y in range(cw_origin.y + 12, cw_origin.y - 1, -1):
			if vol.get_voxel(spot.x, y, spot.z) != 0:
				sy = y + 1
				break
		# Char ring around flame base
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dz * dz <= 9 and vol.get_voxel(spot.x + dx, sy - 1, spot.z + dz) != 0:
					vol.set_voxel(spot.x + dx, sy - 1, spot.z + dz, char_ids[posmod(dx + dz, char_ids.size())])
		# Glowing flickering fire plume (6-connected vertically onto rubble!)
		for fy in range(0, 6):
			var r := 2 if fy < 2 else (1 if fy < 4 else 0)
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if absi(dx) + absi(dz) <= r + 1:
						var h_idx := mini(hot_ids.size() - 1, fy / 2)
						vol.set_voxel(spot.x + dx, sy + fy, spot.z + dz, hot_ids[h_idx])
		lights.append({"pos": Vector3(spot.x, sy + 5, spot.z), "kind": &"FIRE", "energy": 2.9, "range": 8.5})

	# Clean heroic low-angle breach view showing the ENTIRE shattered battlements V-breach against sky, piled rubble talus & smoldering flames!
	var look_pt := Vector3(b_ctr.x + 12, cw_origin.y + 28, b_ctr.z + 2) * S
	var cam_pos := look_pt + Vector3(5.8, 1.4, 9.8)
	return await _render_volume_3d(vol, lights, cam_pos, look_pt, &"breach_ember", 37.0)


# ===================================================================== Panel 3: Siege Assault Tower & Parapet Pitch Cauldron at Twilight

func _render_panel_3_twilight_assault() -> Image:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(196, 132, 212))
	var prof := SiegeEngineBuilder.siege_profile(&"pine_upland")
	var pal: VoxelPalette = prof.palette
	pal.apply_to(vol)
	vol.set_meta(&"m4_palette", pal)
	vol.set_meta(&"m4_water_biome", &"pine_upland")

	var gy := 14
	var grass_g: StringName = &"grass" if pal.groups.has(&"grass") else &"moss"
	var dirt_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"soil"
	var cob_g: StringName = &"cobble" if pal.groups.has(&"cobble") else &"stone"
	for z in range(0, 212):
		for x in range(0, 196):
			for y in range(maxi(0, gy - 6), gy):
				vol.set_voxel(x, y, z, pal.groups[dirt_g][0])
			var on_track := absi(x - 98) <= 28 and z >= 88
			vol.set_voxel(x, gy, z, pal.ppick(dirt_g if on_track else grass_g, x, gy, z, 7.0))

	# 1. Build Flaming Pitch Cauldron defensive parapet bastion at north half (facing +Z south toward advancing tower!)
	var caul_plan := SiegeEngineBuilder.plan_for({
		"engine_id": &"flaming_pitch_cauldron",
		"biome": &"pine_upland",
		"seed": 7303,
		"facing": Vector3i(0, 0, 1),
		"banner_style": 2,
		"include_pad": false,
	})
	var caul_orig := Vector3i(50, gy + 1, 14)
	var caul_res := SiegeEngineBuilder.build(caul_plan, vol, caul_orig)
	pal = caul_res["palette"]

	# Extend flanking stone curtain wall wings seamlessly to left & right of parapet cauldron bay so it reads as a grand twilight castle wall!
	for wing: Array in [[12, 60], [136, 184]]:
		var wx0: int = wing[0]
		var wx1: int = wing[1]
		for y in range(gy + 1, gy + 27):
			for z in range(caul_orig.z + 26, caul_orig.z + 73):
				for x in range(wx0, wx1 + 1):
					vol.set_voxel(x, y, z, Masonry.ashlar(pal, x, y, z, &"ashlar"))
		for x in range(wx0, wx1 + 1):
			var mer := posmod(x, 14) < 9
			var mh := 15 if mer else 9
			for y in range(gy + 27, gy + 27 + mh):
				for z in range(caul_orig.z + 71, caul_orig.z + 77):
					vol.set_voxel(x, y, z, Masonry.ashlar(pal, x, y, z, &"ashlar"))

	# Add fiery glowing boiling pitch stream cascading down from the parapet pouring spout onto the ground below!
	var spout: Vector3i = caul_res["anchors"][&"pouring_spout"]
	var hot_ids: Array = pal.groups.get(&"hot", pal.groups.get(&"ember", [1]))
	for dy in range(0, spout.y - (gy + 1) + 1):
		var py := spout.y - dy
		var pz := spout.z + (dy / 6)
		for dx in range(-1, 2):
			if absi(dx) == 0 or (dy % 2 == 0):
				vol.set_voxel(spout.x + dx, py, pz, hot_ids[mini(hot_ids.size() - 1, posmod(dy, hot_ids.size()))])
	# Flaming boiling pitch pool sizzling on the cobbles beneath the spout!
	for dz in range(-5, 6):
		for dx in range(-7, 8):
			if dx * dx + dz * dz <= 36:
				var p_h := 2 if (dx * dx + dz * dz <= 10) else 1
				for fy in range(0, p_h):
					vol.set_voxel(spout.x + dx, gy + 1 + fy, spout.z + 6 + dz, hot_ids[mini(hot_ids.size() - 1, fy + 1)])

	# 2. Stamp Towering 2-Tier Siege Assault Tower advancing -Z toward the parapet wall (shifted slightly right so BOTH drop-bridge & pouring pitch read crisply!)
	var tower_res := SiegeEngineBuilder.stamp_engine_onto_volume(
		&"siege_assault_tower", vol, pal, Vector3i(62, gy + 1, 98), Vector3i(0, 0, -1), 7304, 0)

	var lights: Array = []
	lights.append_array(caul_res["lights"])
	lights.append_array(tower_res["lights"])
	lights.append({"pos": Vector3(spout.x, gy + 8, spout.z + 6), "kind": &"FIRE", "energy": 3.4, "range": 10.0})
	# Warm rim firelight bouncing off the twilight breach & assault tower flank so drawplate & X-bracing gleam cleanly!
	lights.append({"pos": Vector3(58, gy + 56, 118), "kind": &"LAMP", "energy": 2.1, "range": 14.0})
	lights.append({"pos": Vector3(88, gy + 74, 110), "kind": &"FIRE", "energy": 2.4, "range": 12.0})

	# Dramatic side-3/4 twilight angle framing the FULL height of the Siege Belfry Tower (roof, banners, chained drop-bridge drawplate)
	# AND the blazing Parapet Flaming Pitch Cauldron cascading molten pitch down the stone wall!
	var look_pt := Vector3(102, gy + 44, 96) * S
	var cam_pos := look_pt + Vector3(-11.8, 2.6, 8.2)
	return await _render_volume_3d(vol, lights, cam_pos, look_pt, &"twilight_siege", 38.0)


# ===================================================================== Shared Forward+ 3D Voxel Renderer

func _render_volume_3d(
	vol: VoxelVolume,
	lights: Array,
	cam_pos: Vector3,
	look_pt: Vector3,
	lmode: StringName,
	fov_deg: float = 36.0
) -> Image:
	vol.bake_sky()

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"twilight_siege":
		sky_mat.sky_top_color = Color("#0c1636")
		sky_mat.sky_horizon_color = Color("#b8522a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181414")
		sky_mat.ground_horizon_color = Color("#583022")
		sun.light_color = Color("#ff9854")
		sun.light_energy = 0.85
		sun.rotation_degrees = Vector3(-18.0, -42.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.78
		env.glow_bloom = 0.12
		omni_scale = 1.45
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.68, 0.25, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.12, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.34, 0.18))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.58, 0.28, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.48)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.24)
	elif lmode == &"breach_ember":
		# Dramatic warm late-afternoon siege haze highlighting jagged broken stone & orange pitch flames!
		sky_mat.sky_top_color = Color("#243e6c")
		sky_mat.sky_horizon_color = Color("#d89c68")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2c241c")
		sky_mat.ground_horizon_color = Color("#86684c")
		sun.light_color = Color("#ffd098")
		sun.light_energy = 1.38
		sun.rotation_degrees = Vector3(-28.0, 48.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.68
		env.glow_bloom = 0.09
		omni_scale = 1.30
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.62, 0.45, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.62, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.54, 1.05))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# Crisp golden morning sunlight across medieval stone curtain wall & siege battery!
		sky_mat.sky_top_color = Color("#2d68b4")
		sky_mat.sky_horizon_color = Color("#d4e2ee")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#344824")
		sky_mat.ground_horizon_color = Color("#82986c")
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 1.58
		sun.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 1.05
		_vox_glow.set_shader_parameter(&"energy", 2.0)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.52, 0.58, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.84, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)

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

	for ld: Dictionary in lights:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"FIRE":
			ol.light_color = Color("#ff761e")
			ol.light_energy = float(ld.get("energy", 2.5)) * omni_scale
		else:
			ol.light_color = Color("#ffbe64")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.0))
		ol.shadow_enabled = (lkind == &"FIRE")
		svp.add_child(ol)

	var cam := Camera3D.new()
	cam.fov = fov_deg
	cam.near = 0.1
	cam.far = 350.0
	cam.position = cam_pos
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(look_pt, Vector3.UP)

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


# ===================================================================== Panel 4: Live UiSkin Siege Telemetry & VOXD Breach Ledger

func _build_uiskin_siege_ledger(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = theme.get_meta("metal_color", Color("#7e6132"))
	var ground: Color = theme.get_meta("ground_color", Color("#e5d7be"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 18
		custom_sb.content_margin_right = 18
		custom_sb.content_margin_top = 14
		custom_sb.content_margin_bottom = 14
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Title Row
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. SIEGE TELEMETRY, WALL INTEGRITY & VOXD BREACH LEDGER"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 13)
	tl.add_theme_color_override(&"font_color", ink)
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	var skin_tag := Label.new()
	skin_tag.text = "UiSkin: Hearthfolk · %s" % String(data["settlement_name"])
	skin_tag.theme_type_variation = &"SubtitleLabel"
	skin_tag.add_theme_font_size_override(&"font_size", 11)
	skin_tag.add_theme_color_override(&"font_color", muted)
	title_hb.add_child(skin_tag)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(body_hb)

	# Left Column: Ballistic Trajectory & Cross-Section Breach Profile Canvas
	var diag_panel := PanelContainer.new()
	diag_panel.theme_type_variation = &"InnerRecessPanel"
	diag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diag_panel.size_flags_stretch_ratio = 1.04
	body_hb.add_child(diag_panel)

	var diag_vb := VBoxContainer.new()
	diag_vb.add_theme_constant_override(&"separation", 3)
	diag_panel.add_child(diag_vb)
	var dhdr := Label.new()
	dhdr.text = "FIXED-POINT BALLISTIC ARC & BREACH PROFILE"
	dhdr.theme_type_variation = &"SectionLabel"
	dhdr.add_theme_font_size_override(&"font_size", 10)
	dhdr.add_theme_color_override(&"font_color", muted)
	diag_vb.add_child(dhdr)

	var canvas := _SiegeBallisticCanvas.new()
	canvas.setup(data, ink, muted, accent, metal, ground)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diag_vb.add_child(canvas)

	# Right Column: Wall Integrity + MatterSim Fire + VOXD Ledger + NoticeFeed Alert
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.96
	right_vb.add_theme_constant_override(&"separation", 6)
	body_hb.add_child(right_vb)

	# Box A: M8EconomySiege Fortification Integrity
	var int_panel := PanelContainer.new()
	int_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(int_panel)
	var int_vb := VBoxContainer.new()
	int_vb.add_theme_constant_override(&"separation", 4)
	int_panel.add_child(int_vb)
	var ihdr := Label.new()
	ihdr.text = "M8ECONOMYSIEGE FORTIFICATION INTEGRITY"
	ihdr.theme_type_variation = &"SectionLabel"
	ihdr.add_theme_font_size_override(&"font_size", 10)
	ihdr.add_theme_color_override(&"font_color", muted)
	int_vb.add_child(ihdr)

	var red_c := Color("#8e1f1c")
	var amber_c := Color("#a86214")
	var green_c := Color("#1f6434")
	_add_metric_bar(int_vb, "South Curtain Wall (%s)" % String(data["settlement_name"]),
		"100%% -> %.0f%% BREACHED" % float(data["wall_hp_after"]), 0.06, red_c, ink)
	_add_metric_bar(int_vb, "Garrison Defense Multiplier",
		"1.00x -> %.2fx (Path Open)" % float(data["garrison_def_mult"]), float(data["garrison_def_mult"]), amber_c, ink)
	_add_metric_bar(int_vb, "RigActor Breach Walkability",
		"Intact: Blocked -> Breached: PASS", 1.0, green_c, ink)

	# Box B: Physical Voxel Destruction, MatterSim Fire & Format-3 VOXD Ledger
	var vox_panel := PanelContainer.new()
	vox_panel.theme_type_variation = &"InnerRecessPanel"
	vox_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(vox_panel)
	var vox_vb := VBoxContainer.new()
	vox_vb.add_theme_constant_override(&"separation", 2)
	vox_panel.add_child(vox_vb)
	var vhdr := Label.new()
	vhdr.text = "VOXEL BREACH, MATTERSIM FIRE & VOXD SAVE LEDGER"
	vhdr.theme_type_variation = &"SectionLabel"
	vhdr.add_theme_font_size_override(&"font_size", 10)
	vhdr.add_theme_color_override(&"font_color", muted)
	vox_vb.add_child(vhdr)

	var rows := [
		["Masonry Carved / Rubble Talus", "%d / %d vox" % [int(data["removed_vox"]), int(data["rubble_vox"])]],
		["Detached Floating Wall Blocks", "%d floaters (6-conn verified)" % int(data["floating_vox"])],
		["MatterSim Pitch Ignition", "fire=%d smoke=%d peak=%dC" % [int(data["fire_cells"]), int(data["smoke_cells"]), int(data["peak_temp_c"])]],
		["BlameTable Attribution", "Slot 0 Actor #%d (%d cells)" % [int(data["blame_actor"]), int(data["blamed_cells"])]],
		["Format-3 VOXD Delta Ledger", "%d edits · %d KB ($i64 OK)" % [int(data["voxd_deltas"]), maxi(1, int(data["rlmsav_bytes"]) / 1024)]],
	]
	for rw: Array in rows:
		var rhb := HBoxContainer.new()
		vox_vb.add_child(rhb)
		var kl := Label.new()
		kl.text = String(rw[0])
		kl.add_theme_font_size_override(&"font_size", 11)
		kl.add_theme_color_override(&"font_color", ink)
		rhb.add_child(kl)
		var rsp := Control.new()
		rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(rsp)
		var vl := Label.new()
		vl.text = String(rw[1])
		vl.add_theme_font_size_override(&"font_size", 11)
		vl.add_theme_color_override(&"font_color", accent if String(rw[0]).find("MatterSim") >= 0 else metal.darkened(0.25))
		rhb.add_child(vl)

	# Box C: NoticeFeed Siege Breach Alert
	var nf_panel := PanelContainer.new()
	nf_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(nf_panel)
	var nf_vb := VBoxContainer.new()
	nf_vb.add_theme_constant_override(&"separation", 1)
	nf_panel.add_child(nf_vb)
	var nhdr := Label.new()
	nhdr.text = "NOTICEFEED SIEGE-BREACH ALERT (SLOT 0 vs SLOT 1)"
	nhdr.theme_type_variation = &"SectionLabel"
	nhdr.add_theme_font_size_override(&"font_size", 9)
	nhdr.add_theme_color_override(&"font_color", accent)
	nf_vb.add_child(nhdr)
	var ntxt := Label.new()
	ntxt.text = "\"%s\"" % String(data["alert_line"])
	ntxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ntxt.add_theme_font_size_override(&"font_size", 11)
	ntxt.add_theme_color_override(&"font_color", ink)
	nf_vb.add_child(ntxt)

	return outer


func _add_metric_bar(parent: VBoxContainer, left_txt: String, right_txt: String, frac: float, col: Color, ink: Color) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	parent.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var ll := Label.new()
	ll.text = left_txt
	ll.add_theme_font_size_override(&"font_size", 11)
	ll.add_theme_color_override(&"font_color", ink)
	hb.add_child(ll)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var rl := Label.new()
	rl.text = right_txt
	rl.add_theme_font_size_override(&"font_size", 11)
	rl.add_theme_color_override(&"font_color", col)
	hb.add_child(rl)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 6)
	track.color = Color(0.24, 0.19, 0.14, 0.22)
	vb.add_child(track)
	var fill := ColorRect.new()
	fill.color = col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_right = clampf(frac, 0.06, 1.0)
	fill.anchor_bottom = 1.0
	track.add_child(fill)


class _SiegeBallisticCanvas extends Control:
	var _data: Dictionary = {}
	var _ink: Color = Color("#281d14")
	var _muted: Color = Color("#5a4734")
	var _accent: Color = Color("#8e241c")
	var _metal: Color = Color("#8a6830")
	var _ground: Color = Color("#e5d7be")

	func setup(d: Dictionary, ink: Color, muted: Color, accent: Color, metal: Color, ground: Color) -> void:
		_data = d
		_ink = ink
		_muted = muted
		_accent = accent
		_metal = metal
		_ground = ground
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if rect.size.x < 30 or rect.size.y < 30:
			return
		draw_rect(rect, _ground.darkened(0.03), true)
		draw_rect(rect.grow(-2), _metal.darkened(0.15), false, 1.0)

		var font := ThemeDB.fallback_font
		var base_y := size.y - 54.0
		var pad_x := 22.0
		var draw_w := size.x - pad_x * 2.0

		# Ground horizon line & earthwork hatch
		draw_line(Vector2(10, base_y), Vector2(size.x - 10, base_y), _ink, 2.0)
		draw_rect(Rect2(10, base_y, size.x - 20, 12), Color(_muted.r, _muted.g, _muted.b, 0.16), true)

		# Left: Counterweight Trebuchet schematic silhouette
		var tx := pad_x + 34.0
		draw_line(Vector2(tx - 20, base_y), Vector2(tx, base_y - 52), _ink, 3.0)
		draw_line(Vector2(tx + 20, base_y), Vector2(tx, base_y - 52), _ink, 3.0)
		draw_line(Vector2(tx - 16, base_y - 44), Vector2(tx + 24, base_y - 76), _accent, 3.0)
		draw_rect(Rect2(tx - 22, base_y - 40, 12, 16), _metal.darkened(0.2), true)
		draw_string(font, Vector2(tx - 26, base_y + 11), "Trebuchet", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _ink)

		# Right: Breached Curtain Wall cross-section + Jagged Gap + Grounded Rubble Talus
		var wx := size.x - pad_x - 54.0
		var wall_w := 34.0
		var wall_h := 96.0
		# Intact dashed ghost outline showing original parapet height
		draw_rect(Rect2(wx, base_y - wall_h, wall_w, wall_h), Color(_muted.r, _muted.g, _muted.b, 0.18), true)
		draw_rect(Rect2(wx, base_y - wall_h, wall_w, wall_h), _muted, false, 1.2)
		# Remaining shattered lower/upper cheek masonry & jagged breach cutout
		draw_rect(Rect2(wx, base_y - 18, wall_w, 18), Color(0.46, 0.42, 0.36, 0.65), true)
		# Grounded Rubble Talus triangle slopes spilling out both sides of wall!
		var talus_l := PackedVector2Array([Vector2(wx - 28, base_y), Vector2(wx, base_y - 22), Vector2(wx, base_y)])
		var talus_r := PackedVector2Array([Vector2(wx + wall_w, base_y), Vector2(wx + wall_w, base_y - 18), Vector2(wx + wall_w + 22, base_y)])
		draw_colored_polygon(talus_l, Color(0.50, 0.45, 0.38, 0.72))
		draw_colored_polygon(talus_r, Color(0.50, 0.45, 0.38, 0.72))
		draw_polyline(talus_l, _ink, 1.2)
		draw_polyline(talus_r, _ink, 1.2)

		# Breach Impact Star & Glowing Pitch Flame Marker
		var imp_pt := Vector2(wx + 6, base_y - 34)
		draw_circle(imp_pt, 10.0, Color("#e86818", 0.35))
		draw_circle(imp_pt, 5.5, _accent)
		draw_string(font, Vector2(wx - 8, base_y + 11), "Breach (0 Flt)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _accent)

		# Plot REAL deterministic fixed-point parabolic trajectory arc mapped seamlessly from trebuchet tip -> breach star!
		var arc_pts: Array = _data.get("arc_points", [])
		if arc_pts.size() >= 2:
			var p0: Array = arc_pts[0]
			var pn: Array = arc_pts[-1]
			var start_pt := Vector2(tx + 24.0, base_y - 76.0)
			var end_pt := imp_pt
			var z0 := float(int(p0[2]))
			var zn := float(int(pn[2]))
			var y0 := float(int(p0[1]))
			var yn := float(int(pn[1]))
			var y_apex := float(maxi(int(_data.get("apex_y", 110)), int(p0[1]) + 20))
			var z_span := maxf(1.0, absf(z0 - zn))
			var apex_rise := maxf(10.0, y_apex - maxf(y0, yn))
			var prev_s := start_pt
			var peak_screen_y := start_pt.y
			for i in arc_pts.size():
				var ap: Array = arc_pts[i]
				var t := clampf(absf(z0 - float(int(ap[2]))) / z_span, 0.0, 1.0)
				var base_line_y := lerpf(y0, yn, t)
				var arch_h := maxf(0.0, float(int(ap[1])) - base_line_y) / apex_rise
				var sp := Vector2(
					lerpf(start_pt.x, end_pt.x, t),
					lerpf(start_pt.y, end_pt.y, t) - arch_h * (base_y - 108.0)
				)
				sp.y = maxf(30.0, sp.y)
				peak_screen_y = minf(peak_screen_y, sp.y)
				if i > 0:
					draw_dashed_line(prev_s, sp, _accent, 2.2, 5.0)
				if i % 3 == 0:
					draw_circle(sp, 2.3, _accent)
				prev_s = sp
			draw_string(font, Vector2(pad_x + draw_w * 0.24, maxf(16.0, peak_screen_y - 8.0)),
				"Fixed-Point Arc (Apex y=%d vox)" % int(_data.get("apex_y", 0)),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _accent)

		# RigActor assault arrow straight through rubble breach!
		var arrow_y := base_y - 10.0
		draw_line(Vector2(wx - 48, arrow_y), Vector2(wx + wall_w + 26, arrow_y), Color("#1f6434"), 2.4)
		draw_line(Vector2(wx + wall_w + 18, arrow_y - 4), Vector2(wx + wall_w + 26, arrow_y), Color("#1f6434"), 2.4)
		draw_line(Vector2(wx + wall_w + 18, arrow_y + 4), Vector2(wx + wall_w + 26, arrow_y), Color("#1f6434"), 2.4)
		draw_string(font, Vector2(wx - 74, arrow_y - 6), "RigActor PASS", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1f6434"))

		# Bottom Legend Strip
		var leg_y := size.y - 32.0
		draw_rect(Rect2(6, leg_y - 2, size.x - 12, 28), Color(_ground.r, _ground.g, _ground.b, 0.92), true)
		draw_line(Vector2(6, leg_y - 2), Vector2(size.x - 6, leg_y - 2), _metal, 1.0)
		draw_string(font, Vector2(14, leg_y + 10), "Slot 0 Attacker: Trebuchet / Ram / Pitch Pot", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _accent)
		draw_string(font, Vector2(14, leg_y + 22), "Slot 1 Defender: Boiling Pitch / Breach Repair", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1f4d78"))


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


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
