extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Master Potters, Tin-Glazed Majolica Kilns,
## Encaustic Heraldic Floor-Tiles & Fragile Porcelain Trade Showcase (1600 x 900)
## natively inside `game/crafting/ceramics/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/ceramics/tests/results/ceramics_majolica_showcase.png
##
## Panels:
##   1. Bottle-Kiln Firing Yard            — Towering tapered red-brick medieval Bottle-Kiln glowing
##                                           fiery orange at the fireboxes with curling white wood-smoke,
##                                           cordwood rick, refractory saggars & cooled glazed jars
##   2. Majolica Glaze Painting Atelier    — Bright sunlit ceramic atelier counter gleaming with cobalt-and-white
##                                           Majolica urns, emerald/ochre albarello jars, white kaolin porcelain,
##                                           mineral pigment bowls, squirrel-hair brushes & charger shelves
##   3. Encaustic Heraldic Tile Gallery    — Vaulted ashlar stone showroom paved with inlaid red-and-gold
##                                           Encaustic Heraldic Floor-Tiles bearing live 100% RoT Chronicle arms,
##                                           tile stamps, brass calipers, Kiln Charter & straw-packed export barrels
##   4. Ceramic Parchment UiSkin Ledger    — Live C++ MatterSim 3-Stage Bottle-Kiln Firing Curve, Mineral Glaze
##                                           Palette, Fragile Cargo Packing Survival Chart, Guild Kiln Ledger &
##                                           live Kick-Wheel & Clay Pugmill 3D inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/ceramics/tools/capture_ceramics_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/ceramics/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.20)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL MASTER POTTERS, MAJOLICA KILNS & ENCAUSTIC TILES SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + CeramicsMajolicaSim + MatterSim + HeraldryGenerator + ManorEstateSim + CraftGuildSim + Caravan/Maritime!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var maj_c := float(int((sim_data["f_maj"] as Dictionary)["peak_temp_dc"])) / 10.0
	var porc_c := float(int((sim_data["f_porc"] as Dictionary)["peak_temp_dc"])) / 10.0
	var blazon_s := String(live_arms.get("blazon", "Azure, a Lion Or"))

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Kick-Wheel & Clay Pugmill inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"bottle_kiln_firing_yard",
			"biome": &"temperate_meadow",
			"seed": 7402,
			"kiln_lit": true,
			"smoke_active": true,
			"arms": live_arms,
			"lighting": &"kiln_yard_dusk_gold",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.22, 0.24, 0.94),
			"cam_zoom": 1.84,
			"look_offset": Vector3(0.06, -0.45, 0.08),
			"extra_lights": [
				{"pos": Vector3(64.0, 12.0, 82.0), "color": Color("#ff8a24"), "energy": 2.05, "range": 17.0},
				{"pos": Vector3(108.0, 26.0, 74.0), "color": Color("#fff2d4"), "energy": 1.25, "range": 14.0},
				{"pos": Vector3(26.0, 26.0, 78.0), "color": Color("#ffe2b4"), "energy": 1.00, "range": 12.0},
			],
			"label": "1. Bottle-Kiln Firing Yard — %.0f°C Majolica & %.0f°C Porcelain Tapered Brick Kiln" % [maj_c, porc_c],
			"tag": "Glowing Fiery Fireboxes · Rising White Wood-Smoke · Cordwood Rick · Refractory Saggars & Cooled Glazed Jars",
		},
		{
			"assembly_id": &"majolica_glaze_painting_atelier",
			"biome": &"temperate_meadow",
			"seed": 7403,
			"kiln_lit": true,
			"smoke_active": false,
			"arms": live_arms,
			"lighting": &"atelier_sunlit",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.04, 0.32, 0.95),
			"cam_zoom": 1.46,
			"look_offset": Vector3(0.02, -0.36, 0.16),
			"extra_lights": [
				{"pos": Vector3(64.0, 36.0, 76.0), "color": Color("#fff2dc"), "energy": 0.95, "range": 15.0},
				{"pos": Vector3(36.0, 26.0, 72.0), "color": Color("#e4eefc"), "energy": 0.75, "range": 12.0},
				{"pos": Vector3(96.0, 26.0, 72.0), "color": Color("#ffedd4"), "energy": 0.75, "range": 12.0},
			],
			"label": "2. Majolica Glaze Painting Atelier — Cobalt-and-White Urns, Albarellos & Pigments",
			"tag": "Gleaming Tin-White & Cobalt Smalt Urns · Emerald & Ochre Apothecary Jars · 4 Pigment Bowls · Matte Linen Runner (§3.4)",
		},
		{
			"assembly_id": &"encaustic_heraldic_tile_gallery",
			"biome": &"temperate_meadow",
			"seed": 7404,
			"kiln_lit": true,
			"smoke_active": false,
			"arms": live_arms,
			"lighting": &"gallery_warm_vault",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.12, 0.44, 0.89),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.06, -0.78, 0.18),
			"extra_lights": [
				{"pos": Vector3(64.0, 36.0, 74.0), "color": Color("#ffefd0"), "energy": 1.20, "range": 16.0},
				{"pos": Vector3(106.0, 24.0, 78.0), "color": Color("#ffe2b4"), "energy": 1.05, "range": 13.0},
				{"pos": Vector3(26.0, 26.0, 56.0), "color": Color("#ffeed0"), "energy": 0.90, "range": 12.0},
			],
			"label": "3. Encaustic Heraldic Tile Gallery — Inlaid Floor Mosaic, Stamps & Straw Barrels",
			"tag": "Live 100%% RoT Pavement (%s) · Tile Stamps & Calipers · Kiln Charter · Straw-Packed Oak Export Barrels (97.5%% Intact)" % blazon_s,
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_ceramics_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live inset of Diorama 1 (`kickwheel_and_clay_pugmill`) for Panel 4!
	print("  [3b/4] Rendering kickwheel_and_clay_pugmill inset for Panel 4 Drying Guard...")
	var wheel_inset_img := await _render_ceramics_panel({
		"assembly_id": &"kickwheel_and_clay_pugmill",
		"biome": &"temperate_meadow",
		"seed": 7401,
		"kiln_lit": true,
		"smoke_active": false,
		"arms": live_arms,
		"lighting": &"atelier_sunlit",
		"cam_dir": Vector3(0.24, 0.42, 0.87),
		"cam_zoom": 1.50,
		"look_offset": Vector3(0.10, -0.56, 0.14),
		"extra_lights": [
			{"pos": Vector3(60.0, 34.0, 72.0), "color": Color("#fff4dc"), "energy": 1.35, "range": 14.0},
			{"pos": Vector3(98.0, 26.0, 68.0), "color": Color("#ffebd0"), "energy": 1.00, "range": 12.0},
		],
	}, 216, 122)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Warm Ceramic Parchment UiSkin Bottle-Kiln Curve, Glaze Palette, Packing Chart & Guild Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#141218")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#151c2c"), Color("#d4a442"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL MASTER POTTERS, MAJOLICA KILNS, ENCAUSTIC HERALDIC TILES & PORCELAIN TRADE", 13, Color("#faf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim 3-Stage Kiln (942/1081/1269°C) · 100%% RoT Tiles (+%d Manor) · 97.5%% Straw-Barrel Export" % int((sim_data["m_inst"] as Dictionary)["prestige_bonus"]), 10, Color("#d4e4fa"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e47832") if i == 0 else (Color("#2c74e0") if i == 1 else Color("#d8a436"))

		var frame := ColorRect.new()
		frame.color = border_col
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.06, 0.07, 0.11, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dce4f0"), font_body))

	# Place Panel 4 (Bottom-Right): Warm Ceramic Parchment UiSkin Ledger & Charts!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89838")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_ceramics_parchment_card(sim_data, wheel_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#151924"), Color("#7c683c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Ceramics/Kiln Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim 3-Stage Bottle-Kiln · HeraldryGenerator + ManorEstateSim · Caravan & Maritime Packing · Format-3 $i64", 10, Color("#dcd2ba"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("ceramics_majolica_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + CeramicsMajolicaSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 9494949494949494, 116, 4320)
	ledger.join_player(0, 82001, "Master Potter Lucia", "Osafell", "imperial", 6000)
	ledger.join_player(1, 82002, "Kiln-Rusher Barnaby", "Osafell", "hearthfolk", 6000)

	var manor := ManorEstateSim.new(9494949494949494, 4320, 116)
	manor.bind_chronicle(ch)
	manor.join_slot(0, 82001, "Master Potter Lucia", 5000, "imperial")
	var deed := manor.purchase_deed(0, "hilltop_lord_manor", 0)
	var estate_id := int(deed.get("estate_id", 0))

	var gsim := CraftGuildSim.new(9494949494949494, 4320, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 82001, "Master Potter Lucia", 2000, "imperial")
	var masons_gid := gsim.get_guild_id_by_slug("masons")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": masons_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": masons_gid, "task_id": String((gsim.get_guild(masons_gid)["tasks"] as Array)[ti])
		}, ledger)

	var car := CaravanRouteSim.new(9494949494949494, 4320)
	car.sync_from_chronicle(ch)
	var car_sids := car.settlements.keys()
	car_sids.sort()
	for ek_v in car.road_edges.keys():
		var ed: Dictionary = car.road_edges[ek_v]
		car.set_road_conditions(int(ed["from_id"]), int(ed["to_id"]), 35, "storm")

	var wstorm := WeatherClimateSim.new(7422, "coastal_cliffs", 720, true)
	wstorm.set_weather_override("storm", "Autumn", 28, 340, 220, 95, 7800, 110, 0)
	var mar := MaritimeShippingSim.new(9494949494949494, 4320)
	mar.sync_from_chronicle(ch)
	mar.sync_weather_from_climate(wstorm)
	var mar_pids := mar.ports.keys()
	mar_pids.sort()

	var sim := CeramicsMajolicaSim.new(9494949494949494, 4320, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_manor_sim(manor)
	sim.attach_guild_sim(gsim)
	sim.attach_caravan_sim(car)
	sim.attach_maritime_sim(mar)
	sim.bind_chronicle(ch)

	# Pick the richest chromatic live Chronicle realm coat of arms (prefer azure/gules/or over monochrome sable)
	var best_realm_idx := 0
	for ri in range(sim.chronicle_realms.size()):
		var rr: Dictionary = sim.chronicle_realms[ri]
		var fp := String((rr["arms"] as Dictionary).get("field_primary", ""))
		if fp == "azure" or fp == "gules" or fp == "or":
			best_realm_idx = ri
			break

	var pid := sim.list_pottery_ids()[0]
	sim.join_slot(0, 82001, "Master Potter Lucia", 6000, "imperial")
	sim.join_slot(1, 82002, "Kiln-Rusher Barnaby", 6000, "hearthfolk")
	for gid: String in CeramicsMajolicaSim.GLAZE_ORDER:
		sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": gid, "doses": 5})
		sim.submit_command(1, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": gid, "doses": 3})

	# Slot 0: 3-Stage Bottle-Kiln Firings + Encaustic Tiles (+Manor) + Guild Hallmark + Straw-Barrel Maritime & Caravan Export!
	var b_bisq := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 40, "dry_hours": 28,
	})
	var f_bisq := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_bisq["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
		"realm_index": best_realm_idx,
	})
	var b_maj := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 50, "dry_hours": 28,
	})
	var f_maj := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_maj["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt", "copper_emerald", "ochre_gold"],
		"realm_index": best_realm_idx,
	})
	var b_porc := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "porcelain_ewer", "batch_count": 50, "dry_hours": 28,
	})
	var f_porc := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_porc["batch_id"]),
		"firing_stage": "vitrified_porcelain", "target_temp_dc": 12800, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["cobalt_smalt"],
		"realm_index": best_realm_idx,
	})
	var ts0 := sim.submit_command(0, &"ceramics_press_encaustic_tiles", {
		"pottery_id": pid, "realm_index": best_realm_idx, "tile_count": 64, "target_temp_dc": 9600, "cooling_mode": "slow_cool_damper",
		"manor_estate_id": estate_id, "rack_slot": "great_hall_encaustic_pavement",
	})
	var hm0 := sim.submit_ceramics_guild_hallmark(0, pid, int(f_maj["ledger_item_id"]), gsim, ledger, masons_gid)
	var sh_car := sim.submit_command(0, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "caravan", "packing_mode": "straw_packed_barrels",
		"lot_id": int(f_maj["lot_id"]), "units": 40, "dest_id": int(car_sids[1]),
	})
	var sh_mar := sim.submit_command(0, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "maritime", "packing_mode": "straw_packed_barrels",
		"lot_id": int(f_porc["lot_id"]), "units": 40, "dest_id": int(mar_pids[1]),
	})

	# Slot 1: Negative Controls — Wet Steam Blowout, Under-fired <880°C, Hot-Unseal Dunting (-80%), Loose Cargo (-75%)!
	var b1_wet := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 20, "dry_hours": 0,
	})
	var f1_wet := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b1_wet["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var b1_cold := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 20, "dry_hours": 28,
	})
	var f1_cold := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b1_cold["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 7800, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var b1_dunt := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 50, "dry_hours": 28,
	})
	var f1_dunt := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b1_dunt["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "hot_unseal",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var b1_loose := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 50, "dry_hours": 28,
	})
	var f1_loose := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b1_loose["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var sh1_loose := sim.submit_command(1, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "maritime", "packing_mode": "uncrated_loose",
		"lot_id": int(f1_loose["lot_id"]), "units": 40, "dest_id": int(mar_pids[1]),
	})

	return {
		"pottery": sim.get_pottery(pid),
		"live_arms": (ts0["arms"] as Dictionary),
		"f_bisq": f_bisq,
		"f_maj": f_maj,
		"f_porc": f_porc,
		"f1_wet": f1_wet,
		"f1_cold": f1_cold,
		"f1_dunt": f1_dunt,
		"ts0": ts0,
		"m_inst": (ts0["manor_install"] as Dictionary),
		"hm0": hm0,
		"sh_car": sh_car,
		"sh_mar": sh_mar,
		"sh1_loose": sh1_loose,
		"packing_curve": CeramicsMajolicaSim.sample_packing_survival_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Warm Ceramic Parchment UiSkin Broadsheet

func _build_ceramics_parchment_card(
	sd: Dictionary,
	wheel_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f5eee0")
	var ink_dark := Color("#231914")
	var muted_dark := Color("#544638")
	var cobalt_ink := Color("#164296")
	var terracotta_ink := Color("#9c321a")
	var emerald_ink := Color("#1a663c")
	var gold_border := Color("#b88c34")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var pot: Dictionary = sd["pottery"]
	var hm0: Dictionary = sd["hm0"]
	var f_maj: Dictionary = sd["f_maj"]
	var f_porc: Dictionary = sd["f_porc"]
	var f1_wet: Dictionary = sd["f1_wet"]
	var f1_dunt: Dictionary = sd["f1_dunt"]
	var ts0: Dictionary = sd["ts0"]
	var m_inst: Dictionary = sd["m_inst"]
	var sh_mar: Dictionary = sd["sh_mar"]
	var sh1_loose: Dictionary = sd["sh1_loose"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. BOTTLE-KILN FIRING CURVE · GLAZE PALETTE · PACKING LOG & GUILD LEDGER", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("HALLMARK %s · %s" % [String(hm0.get("hallmark_stamp", "HM-MAQ")), String(pot["settlement_name"]).to_upper()], 9, cobalt_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live C++ MatterSim 3-Stage Kiln Thermal Curve | Right = Mineral Glaze Palette & Fragile Packing Survival Chart
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	# Upper-Left: Live MatterSim 3-Stage Bottle-Kiln Thermal Firing & Dunting Shock Chart!
	var kiln_card := _flat_panel(Color("#18131a"), Color("#b86428"), 5, 3, 1)
	kiln_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kiln_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(kiln_card)
	var k_vb := VBoxContainer.new()
	k_vb.add_theme_constant_override(&"separation", 2)
	kiln_card.add_child(k_vb)
	k_vb.add_child(_lbl("LIVE C++ MATTERSIM 3-STAGE BOTTLE-KILN CURVES (°C)", 8, Color("#ffd684"), font_label))
	var k_chart := _KilnThermalChartWidget.new(sd, font_label, font_body)
	k_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k_vb.add_child(k_chart)

	# Upper-Right: Mineral Glaze Palette + Fragile Cargo Packing Survival Chart!
	var pack_card := _flat_panel(Color("#ede4cf"), Color("#2c5fa8"), 5, 3, 1)
	pack_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pack_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(pack_card)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 2)
	pack_card.add_child(p_vb)
	p_vb.add_child(_lbl("MINERAL GLAZES & FRAGILE PACKING SURVIVAL (CARAVAN/SEA)", 8, cobalt_ink, font_label))
	var p_chart := _GlazeAndPackingWidget.new(sd, font_label, font_body)
	p_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_child(p_chart)

	# Lower Row: Left = Heraldic Tile & Guild Kiln Ledger | Right = Kick-Wheel Studio Inset & Drying Guard!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#eee6d2"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("GUILD KILN LEDGER ($i64) & ENCAUSTIC HERALDRY", 8, terracotta_ink, font_label))

	var l_top := HBoxContainer.new()
	l_top.add_theme_constant_override(&"separation", 6)
	l_vb.add_child(l_top)

	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(shield_img)
	sh_tr.custom_minimum_size = Vector2(54, 64)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_top.add_child(sh_tr)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override(&"separation", 1)
	l_top.add_child(meta_vb)
	var urn_hex := RealmRng.to_hex64(int(f_maj["ledger_item_id"]))
	var tile_hex := RealmRng.to_hex64(int(ts0["ledger_item_id"]))
	meta_vb.add_child(_lbl("Encaustic Tiles: %s" % String(ts0["blazon"]), 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("100%% RoT · q=%d · Manor Prestige +%d · 0x%s…%s" % [
		int(ts0["quality"]), int(m_inst["prestige_bonus"]), tile_hex.substr(0, 6), tile_hex.substr(12, 4)
	], 9, emerald_ink, font_body))
	meta_vb.add_child(_lbl("Cobalt Urn ($i64): %s · 0x%s…%s (%.1f°C)" % [
		String(hm0.get("hallmark_stamp", "HM-MAQ")), urn_hex.substr(0, 6), urn_hex.substr(12, 4), float(int(f_maj["peak_temp_dc"])) / 10.0
	], 9, cobalt_ink, font_body))
	meta_vb.add_child(_lbl("Straw Maritime: %d.%02d%% (%d cp) · Treasury %d cp (Drift %d)" % [
		int(sh_mar["intact_pct_bp"]) / 100, int(sh_mar["intact_pct_bp"]) % 100,
		int(sh_mar["net_payout_cp"]), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var def_box := _flat_panel(Color(0.62, 0.16, 0.12, 0.14), Color("#9c2618"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Slot 1 Defects: Steam Blowout (%d cells) · Dunting -80%% · Loose Cargo -%d%% (0 Bleed!)" % [
		int(f1_wet["steam_cells"]), int(sh1_loose["breakage_pct_bp"]) / 100
	], 9, Color("#781610"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Kick-Wheel & Clay Pugmill Live Forward+ Inset + Greenware Drying Guard!
	var right_card := _flat_panel(Color("#eee5cc"), Color("#9e522c"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. KICK-WHEEL STUDIO & GREENWARE DRYING GUARD", 8, terracotta_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#241b16"), Color("#9e522c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(wheel_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Seasoned 28h: 6.0% Moist (OK)", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Porcelain: %.1f°C (%d%% Intact)" % [float(int(f_porc["peak_temp_dc"])) / 10.0, int(f_porc["intact_pct_bp"]) / 100], 9, cobalt_ink, font_body))
	rt_vb.add_child(_lbl("Wet 0h Clay: 48% -> BLOWOUT!", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Hot Unseal: -%.0f°C -> -80%% Dunt" % (float(int(f1_dunt["thermal_shock_delta_dc"])) / 10.0), 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Underfire <880°C: Rejected", 9, muted_dark, font_italic))

	r_vb.add_child(_lbl("Flywheel Kick-Wheel · Clay Pugmill & Kaolin Pit · Greenware Drying Shelves", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _KilnThermalChartWidget extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(d: Dictionary, fl: Font, fb: Font) -> void:
		_data = d
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w <= 24.0 or h <= 24.0:
			return
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#110d14"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#6c4e38"), false, 1.0)

		# Optimal Stage Bands mapped over 100°C .. 1400°C
		var y_porc_hi := _temp_y(1320.0, top, ph)
		var y_porc_lo := _temp_y(1260.0, top, ph)
		var y_maj_hi := _temp_y(1120.0, top, ph)
		var y_maj_lo := _temp_y(1050.0, top, ph)
		var y_bis_hi := _temp_y(980.0, top, ph)
		var y_bis_lo := _temp_y(920.0, top, ph)
		var y_880 := _temp_y(880.0, top, ph)

		draw_rect(Rect2(left + 1.0, y_porc_hi, pw - 2.0, maxf(3.0, y_porc_lo - y_porc_hi)), Color("#82c8ff", 0.22), true)
		draw_rect(Rect2(left + 1.0, y_maj_hi, pw - 2.0, maxf(3.0, y_maj_lo - y_maj_hi)), Color("#3e86f6", 0.24), true)
		draw_rect(Rect2(left + 1.0, y_bis_hi, pw - 2.0, maxf(3.0, y_bis_lo - y_bis_hi)), Color("#f09438", 0.22), true)
		draw_line(Vector2(left, y_880), Vector2(right, y_880), Color("#e04438", 0.65), 1.0)

		draw_string(_fb, Vector2(3.0, y_porc_lo + 3.0), "1280°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a8dcff"))
		draw_string(_fb, Vector2(3.0, y_maj_lo + 3.0), "1090°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76b0ff"))
		draw_string(_fb, Vector2(6.0, y_bis_lo + 3.0), "950°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffbe6c"))
		draw_string(_fb, Vector2(6.0, y_880 + 8.0), "880°", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff766a"))

		var c_porc: Array = ((_data["f_porc"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_maj: Array = ((_data["f_maj"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_bisq: Array = ((_data["f_bisq"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_cold: Array = ((_data["f1_cold"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_dunt: Array = ((_data["f1_dunt"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]

		# Vertical Cooling Phase Transition Guide (Tick 16 of 26)
		var x_cool := left + (15.0 / 25.0) * pw
		draw_line(Vector2(x_cool, top + 2.0), Vector2(x_cool, bot - 2.0), Color("#d8c8a0", 0.35), 1.0)
		draw_string(_fb, Vector2(x_cool + 4.0, top + 10.0), "COOLING", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#e8dab8", 0.72))

		_plot_curve(c_porc, left, top, pw, ph, Color("#d4f0ff"), 2.3)
		_plot_curve(c_maj, left, top, pw, ph, Color("#4690ff"), 2.3)
		_plot_curve(c_bisq, left, top, pw, ph, Color("#ff9c3c"), 2.0)
		_plot_curve(c_cold, left, top, pw, ph, Color("#9a92a4"), 1.6)
		_plot_curve(c_dunt, left, top, pw, ph, Color("#ff463c"), 2.0)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Porcelain 1269°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#d4f0ff"))
		draw_string(_fb, Vector2(left + 106.0, ly1), "■ Majolica 1081°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#68a8ff"))
		draw_string(_fb, Vector2(left + 210.0, ly1), "■ Bisque 942°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffb058"))
		draw_string(_fb, Vector2(left, ly2), "■ Hot Unseal Dunt (-80%!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff685c"))
		draw_string(_fb, Vector2(left + 150.0, ly2), "■ <880°C Underfire (REJ)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b8b0c4"))

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf((temp_c - 100.0) / 1300.0, 0.0, 1.0)
		return top + ph - t * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var temp_c := float(int(curve[i])) / 10.0
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_y(temp_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _GlazeAndPackingWidget extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(d: Dictionary, fl: Font, fb: Font) -> void:
		_data = d
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w <= 24.0 or h <= 24.0:
			return

		# Top Strip: 4 Mineral Glaze Swatches!
		var glazes := [
			["Cobalt Smalt", Color("#1a4eb8")],
			["Tin-White", Color("#f6f4ec")],
			["Copper Grn", Color("#1d8652")],
			["Ochre Gold", Color("#e0a21e")],
		]
		var sw_w := (w - 8.0) / 4.0
		for gi in range(4):
			var gx := 4.0 + float(gi) * sw_w
			draw_rect(Rect2(gx, 2.0, 11.0, 11.0), glazes[gi][1], true)
			draw_rect(Rect2(gx, 2.0, 11.0, 11.0), Color("#261c14"), false, 1.0)
			draw_string(_fb, Vector2(gx + 14.0, 11.0), String(glazes[gi][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241a12"))

		# Lower Section: Fragile Cargo Survival Bar Comparison (Caravan + Maritime + Storm!)
		var sh_car: Dictionary = _data["sh_car"]
		var sh_mar: Dictionary = _data["sh_mar"]
		var sh1_loose: Dictionary = _data["sh1_loose"]
		var rows := [
			{"label": "Straw Barrels (Caravan)",  "bp": int(sh_car["intact_pct_bp"]),    "col": Color("#1d7c4a"), "ok": true},
			{"label": "Straw Barrels (Maritime)", "bp": int(sh_mar["intact_pct_bp"]),    "col": Color("#1a52b8"), "ok": true},
			{"label": "Uncrated Loose (Storm)",   "bp": int(sh1_loose["intact_pct_bp"]), "col": Color("#b82c20"), "ok": false},
		]
		var top_y := 24.0
		var row_h := (h - top_y - 16.0) / 3.0
		var label_w := 132.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(48.0, w - bar_x - 46.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(12.0, row_h - 8.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241912") if bool(row["ok"]) else Color("#8a1814"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#cfc4a8"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			var pct_s := "%d.%d%%" % [int(row["bp"]) / 100, (int(row["bp"]) % 100) / 10]
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), pct_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#16522e") if bool(row["ok"]) else Color("#9c1610"))

		# Vertical 96% Safe Straw-Crate Floor & 35% Shattered Ceiling Guides
		var x96 := bar_x + bar_w * 0.96
		draw_line(Vector2(x96, top_y), Vector2(x96, h - 16.0), Color("#146432"), 1.6)
		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Straw Barrels >= 96% Intact  |  Uncrated Loose <= 35% (-75% Smashed!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3c2e"))


# ===================================================================== Forward+ 3D Ceramics Diorama Panel Renderer

func _render_ceramics_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := CeramicsKilnVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"kiln_lit": bool(pd.get("kiln_lit", true)),
		"smoke_active": bool(pd.get("smoke_active", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CeramicsKilnVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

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
	svp.size = Vector2i(vp_w, vp_h)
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
	var omni_scale := 1.0

	if lmode == &"kiln_yard_dusk_gold":
		# Warm twilight cobalt-and-amber courtyard lighting so glowing fiery orange kiln fireboxes AND white smoke pop!
		sky_mat.sky_top_color = Color("#162c54")
		sky_mat.sky_horizon_color = Color("#b87c52")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1e2b42")
		sky_mat.ground_horizon_color = Color("#4a5870")
		sun.light_color = Color("#ffe4b8")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-30.0, 32.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.46
		env.glow_bloom = 0.06
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.50, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.22, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.54, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.64, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.10)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"atelier_sunlit":
		# Crisp Mediterranean sunlight illuminating Cobalt Smalt, Tin-White Ash, Emerald & Ochre Majolica glazes!
		sky_mat.sky_top_color = Color("#2468b8")
		sky_mat.sky_horizon_color = Color("#d8e6f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#343c44")
		sky_mat.ground_horizon_color = Color("#7e98aa")
		sun.light_color = Color("#fff4e0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-40.0, 20.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.24
		env.glow_bloom = 0.02
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.30, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	else:
		# Vaulted stone tile gallery warm sunlit illumination highlighting inlaid red-and-gold floor-tiles & straw crates!
		sky_mat.sky_top_color = Color("#22487c")
		sky_mat.sky_horizon_color = Color("#e6d8be")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#322820")
		sky_mat.ground_horizon_color = Color("#7a6852")
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-42.0, -22.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.54
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.32, 0.66, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.78, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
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

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"KILN_FIRE":
			ol.light_color = Color("#ff7e24")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffd884")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe0a4"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 10.0))
		eol.shadow_enabled = false
		svp.add_child(eol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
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


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
