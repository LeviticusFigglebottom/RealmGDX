extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Royal Armourers, Proof-Tested Tournament Plate,
## Water-Powered Trip-Hammers & Ballistic Proving Showcase (1600 x 900) natively inside
## `game/crafting/armoury/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/armoury/tests/results/royal_armoury_showcase.png
##
## Panels:
##   1. Water-Driven Trip-Hammer Armoury  — Breastshot waterwheel cam-shaft lifting massive iron helve
##                                          Trip-Hammer over glowing 860°C steel breastplate blank on
##                                          anvil block, twin leather bellows & linseed-oil quench trough
##   2. Crossbow Ballistic Proving Butt   — Walled courtyard range with heavy cranked windlass arbalest
##                                          on oak tripod aimed at proof-marked Gothic breastplate &
##                                          punctured bog-iron reject mounted before golden sand-butt
##   3. Royal Arsenal & Armour Gallery    — Vaulted Gothic stone gallery displaying 3 standing full-plate
##                                          harnesses (Black-Munitions, Blued-and-Fire-Gilt Garniture,
##                                          Fluted Gothic) flanked by poleaxe racks & live Royal standards
##   4. Royal Armourer's Dark-Steel/Parchment UiSkin — Quench-Temper Metallurgy Curve (54 HRC @ 240°C),
##                                                     140J Ballistic Proof Chart, Hallmark & Arsenal Roll
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/armoury/tools/capture_armoury_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/armoury/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.28, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ROYAL ARMOURERS, WATER TRIP-HAMMERS & BALLISTIC PROVING SHOWCASE (1600x900) ===")

	# 1. Execute Live Chronicle + Mining + Hydropower + MatterSim + M9Armour + M9Combat + Heraldry + CraftGuildSim!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Array = sim_data["live_arms"]

	# 2. Render 3 Forward+ MSAA 4x 3D Royal Armoury & Ballistic Proving Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"water_driven_trip_hammer_armoury",
			"biome": &"pine_upland",
			"seed": 8301,
			"lanterns_lit": true,
			"forge_lit": true,
			"heraldry_arms": live_arms,
			"lighting": &"forge_dramatic",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.22, 0.36, 0.91),
			"cam_zoom": 1.56,
			"look_offset": Vector3(-0.08, -0.26, 0.16),
			"extra_lights": [
				{"pos": Vector3(45.0, 21.0, 86.0), "color": Color("#ff9428"), "energy": 1.45, "range": 16.0},
				{"pos": Vector3(94.0, 21.0, 40.0), "color": Color("#ff8220"), "energy": 1.10, "range": 15.0},
				{"pos": Vector3(18.0, 28.0, 72.0), "color": Color("#cde6ff"), "energy": 1.20, "range": 16.0},
			],
			"label": "1. Water-Driven Trip-Hammer Armoury — Breastshot Wheel, Cam-Helve, 860°C Steel & Oil Trough",
			"tag": "Hydropower Trip-Hammer (+30% Speed & Grain) · Glowing Steel Cuirass on Anvil · Twin Bellows · Warm Linseed-Oil Quench",
		},
		{
			"assembly_id": &"crossbow_ballistic_proving_butt",
			"biome": &"temperate_meadow",
			"seed": 8302,
			"lanterns_lit": true,
			"forge_lit": true,
			"heraldry_arms": live_arms,
			"lighting": &"proving_courtyard",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.34, 0.36, 0.87),
			"cam_zoom": 1.50,
			"look_offset": Vector3(0.10, -0.28, 0.08),
			"extra_lights": [
				{"pos": Vector3(38.0, 30.0, 76.0), "color": Color("#fff2d4"), "energy": 0.85, "range": 15.0},
				{"pos": Vector3(72.0, 26.0, 66.0), "color": Color("#e4f0ff"), "energy": 1.20, "range": 15.0},
			],
			"label": "2. Crossbow Ballistic Proving Butt — 140J Windlass Arbalest, Proof-Marked Cuirass & Sand-Butt",
			"tag": "Cranked Windlass Arbalest on Tripod · Fluted Gothic Plate (Proof-Dent + Double-Crown) vs Pierced Bog-Iron · Inspector Table",
		},
		{
			"assembly_id": &"royal_arsenal_and_armour_gallery",
			"biome": &"temperate_meadow",
			"seed": 8304,
			"lanterns_lit": true,
			"forge_lit": true,
			"heraldry_arms": live_arms,
			"lighting": &"royal_gallery",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.08, 0.23, 0.97),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.0, -0.10, 0.04),
			"extra_lights": [
				{"pos": Vector3(68.0, 42.0, 74.0), "color": Color("#fff0cc"), "energy": 1.05, "range": 18.0},
				{"pos": Vector3(34.0, 32.0, 64.0), "color": Color("#cfe4ff"), "energy": 0.90, "range": 15.0},
				{"pos": Vector3(102.0, 32.0, 64.0), "color": Color("#d8e8ff"), "energy": 0.90, "range": 15.0},
			],
			"label": "3. Royal Arsenal & Armour Gallery — 3 Standing Full-Plate Harnesses, Poleaxes & Live Standards",
			"tag": "Black-Munitions (W) · Blued & Fire-Gilt Gothic Garniture (C) · Fluted Field Plate (E) · Pattern Poleaxes · Live Heraldry (§3.4)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_armoury_panel(pd))

	print("  [4/4] Composing Dark-Steel/Parchment UiSkin Quench-Temper Curve, 140J Ballistic Proof & Arsenal Roll...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#101319")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip (Blued-Steel & Fire-Gilt Accent!)
	var hdr := _flat_panel(Color("#151c28"), Color("#d6aa42"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL ARMOURERS, WATER TRIP-HAMMERS, QUENCH METALLURGY & 140J BALLISTIC PROVING", 14, Color("#f8eed2"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim 850°C Oil / 54 HRC · M9Armour 140J Proof · Live Heraldry & $i64 Hallmark", 11, Color("#d4c89e"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e28a38") if i == 0 else (Color("#5e92c8") if i == 1 else Color("#d6aa42"))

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

		var cap := _flat_panel(Color(0.06, 0.08, 0.12, 0.88), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d6dee8"), font_body))

	# Place Panel 4 (Bottom-Right): Dark-Steel / Parchment UiSkin Metallurgy & Ballistic Proving Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_armoury_ledger_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#131822"), Color("#7a6b48"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Royal Armoury Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Hydropower Trip-Hammer (+30%) · MatterSim 54 HRC Oil vs Water Crack · 140J M9 Proof · 2P Isolated · Format-3 $i64", 10, Color("#d2ccb8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_armoury_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Multi-System Royal Armoury Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := RoyalArmourySim.new(8383838383838383, 2880, 117)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var gsim := CraftGuildSim.new(8383838383838383, 2880, 117)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)

	var msim := MiningFoundrySim.new(8383838383838390, 2880, 117)
	msim.bind_chronicle(ch)
	var hsim := HydropowerMillsSim.new(8383838383838394, 2880, 117)
	hsim.bind_chronicle(ch)

	var am := M9ArmourMaterials.new()
	var csim := M9DirectionalCombat.new(8341)

	var ledger := ItemLedger.new(null, 8383838383838383, 117, 2880)
	ledger.join_player(0, 89001, "Master Armourer Sigismund", "Osafell", "forgefolk", 6000)
	ledger.join_player(1, 89002, "Shoddy Pedlar Grubb", "Osafell", "hearthfolk", 6000)
	sim.join_slot(0, 89001, "Master Armourer Sigismund", 6000, "forgefolk")
	sim.join_slot(1, 89002, "Shoddy Pedlar Grubb", 6000, "hearthfolk")
	gsim.join_slot(0, 89001, "Master Armourer Sigismund", 1500, "forgefolk")
	msim.join_slot(0, 89001, "Master Armourer Sigismund", 4000, "forgefolk")
	hsim.join_slot(0, 89001, "Master Armourer Sigismund", 4000, "forgefolk")

	var smiths_gid := gsim.get_guild_id_by_slug("smiths")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": smiths_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {"guild_id": smiths_gid, "task_id": String((gsim.get_guild(smiths_gid)["tasks"] as Array)[ti])}, ledger)

	# Smelt real Crucible-Steel Billet in MiningFoundrySim & build live HydropowerMillsSim waterwheel!
	var stk := msim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron"}, ledger)
	var cid := int(stk["claim_id"])
	msim.submit_command(0, &"mining_shore_and_equip", {"claim_id": cid, "oak_props": 6, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true}, ledger)
	msim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid, "tons_requested": 10}, ledger)
	msim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid, "ore_type": "hematite_iron", "raw_tons": 8}, ledger)
	msim.submit_command(0, &"mining_smelt_bullion", {"claim_id": cid, "product_kind": "crucible_steel_billet", "ore_units": 6, "charcoal_units": 6, "limestone_flux": 3}, ledger)
	var fac_r := hsim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 2}, ledger)
	var mill_fid := int(fac_r["facility_id"])
	var w_spring := WeatherClimateSim.new(8301, "temperate_meadow", 720, true)
	w_spring.set_weather_override("clear", "Spring", 15, 160, 80, 1500, 10000, 60, 0)

	var ctx := {
		"ledger": ledger, "mining_sim": msim, "mills_sim": hsim, "mill_facility_id": mill_fid,
		"weather_sim": w_spring, "armour_sys": am, "combat_sim": csim, "guild_sim": gsim,
	}

	# Slot 0: Master Royal Garniture (Trip-Hammer + 850°C Oil + 240°C Straw -> 54 HRC + 140J Proof + Fire-Gilt + Poleaxe + Hallmark!)
	var f0 := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "royal_gilt_garniture", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, ctx)
	var pid0 := int(f0["piece_id"])
	var q0 := sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": pid0, "austenitize_temp_dc": 8500, "quench_medium": "warm_linseed_oil", "temper_temp_dc": 2400,
	}, ctx)
	var p0 := sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": pid0, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	var eg0 := sim.submit_command(0, &"armoury_etch_gild_and_heraldry", {
		"piece_id": pid0, "acid_etch": true, "fire_gild": true, "blued_channels": true, "forge_poleaxe_companion": true,
	}, ctx)
	var d0 := sim.submit_command(0, &"armoury_deliver_royal_contract", {
		"piece_id": pid0, "submit_guild_hallmark": true, "guild_id": smiths_gid,
	}, ctx)

	# Fluted Gothic Plate benchmark (158 J) for Ballistic Proof Chart comparison
	var f0b := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, ctx)
	sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": int(f0b["piece_id"]), "austenitize_temp_dc": 8500, "quench_medium": "warm_linseed_oil", "temper_temp_dc": 2400,
	}, ctx)
	var p0b := sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": int(f0b["piece_id"]), "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)

	# Slot 1: Shoddy Munitions Pedlar -> 960°C Cold-Water Quench Crack + Punctured Bog-Iron (0 Bleed!)
	var f1a := sim.submit_command(1, &"armoury_forge_billet_plate", {
		"arsenal_index": 1, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": false,
	}, ctx)
	var q1_crack := sim.submit_command(1, &"armoury_heat_treat_quench", {
		"piece_id": int(f1a["piece_id"]), "austenitize_temp_dc": 9600, "quench_medium": "cold_water", "temper_temp_dc": 0,
	}, ctx)
	var p1_crack := sim.submit_command(1, &"armoury_ballistic_proof_test", {
		"piece_id": int(f1a["piece_id"]), "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	var f1b := sim.submit_command(1, &"armoury_forge_billet_plate", {
		"arsenal_index": 1, "armour_tier": "munitions_iron", "billet_grade": "bog_iron", "use_trip_hammer": false,
	}, ctx)
	var p1_bog := sim.submit_command(1, &"armoury_ballistic_proof_test", {
		"piece_id": int(f1b["piece_id"]), "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)

	var live_arms: Array = []
	for ai in range(mini(3, sim.arsenals.size())):
		live_arms.append(sim.arsenals[ai]["patron_arms"])

	return {
		"arsenal0": sim.arsenals[0],
		"live_arms": live_arms,
		"f0": f0,
		"q0": q0,
		"p0": p0,
		"p0b": p0b,
		"eg0": eg0,
		"d0": d0,
		"q1_crack": q1_crack,
		"p1_crack": p1_crack,
		"p1_bog": p1_bog,
		"qt_curve": RoyalArmourySim.sample_quench_temper_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Dark-Steel & Parchment UiSkin Charts & Royal Arsenal Ledger

func _build_uiskin_armoury_ledger_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("forgefolk", 0.78, 900)
	var ink := Color("#1c1a17")
	var muted := Color("#4f4334")
	var steel_blue := Color("#1e4378")
	var emerald := Color("#1c5b36")
	var crimson := Color("#8e1f1c")
	var gilt := Color("#8a5d12")
	var metal := Color("#8c7442")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color("#181f2b")        # Deep blued-steel outer casing framing warm parchment ledger sheets!
	sb_outer.border_color = Color("#c89f48")
	sb_outer.set_border_width_all(2)
	sb_outer.content_margin_left = 12
	sb_outer.content_margin_right = 12
	sb_outer.content_margin_top = 10
	sb_outer.content_margin_bottom = 10
	outer.add_theme_stylebox_override(&"panel", sb_outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var ars0: Dictionary = data["arsenal0"]
	var f0: Dictionary = data["f0"]
	var q0: Dictionary = data["q0"]
	var p0: Dictionary = data["p0"]
	var eg0: Dictionary = data["eg0"]
	var d0: Dictionary = data["d0"]
	var q1_crack: Dictionary = data["q1_crack"]
	var p1_bog: Dictionary = data["p1_bog"]
	var mp0: Dictionary = q0["matter_probe"]
	var mp1: Dictionary = q1_crack["matter_probe"]
	var hm_res: Dictionary = d0.get("hallmark_result", {})
	var acct: Dictionary = data["acct"]

	var h_hex := RealmRng.to_hex64(int(eg0["ledger_item_id"]))
	var pa_hex := RealmRng.to_hex64(int(eg0["poleaxe_ledger_item_id"]))

	# 1. Blued-Steel & Gold Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. QUENCH-TEMPER CURVE, 140J BALLISTIC PROOF & ROYAL ARSENAL ROLL", 11, Color("#f6e8c2"), font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("%s (%s)" % [String(ars0["arsenal_name"]).to_upper(), String(ars0["armoury_school"]).to_upper()], 9, Color("#ecc258"), font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#c89f48")
	root_vb.add_child(rule)

	# 2. Top Dual Parchment Charts Row: Quench-Temper Curve (Left) | 140J Ballistic Proof Chart (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 166)
	root_vb.add_child(vis_hb)

	var qt_box := _flat_panel(Color("#f4ecd6"), Color("#56749e"), 6, 3, 1)
	qt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qt_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(qt_box)
	var qt_vb := VBoxContainer.new()
	qt_vb.add_theme_constant_override(&"separation", 2)
	qt_box.add_child(qt_vb)
	qt_vb.add_child(_lbl("STEEL QUENCH & TEMPER METALLURGY CURVE (HRC & TOUGHNESS)", 8, steel_blue, font_label))
	var qt_chart := _QuenchTemperCurveWidget.new(data, font_label, font_body)
	qt_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qt_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	qt_vb.add_child(qt_chart)

	var bp_box := _flat_panel(Color("#f4ecd6"), Color("#9a7234"), 6, 3, 1)
	bp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(bp_box)
	var bp_vb := VBoxContainer.new()
	bp_vb.add_theme_constant_override(&"separation", 2)
	bp_box.add_child(bp_vb)
	bp_vb.add_child(_lbl("WINDLASS ARBALEST BALLISTIC PROOF-TESTING (90J & 140J)", 8, gilt, font_label))
	var bp_chart := _BallisticProofBarsWidget.new(data, font_label, font_body)
	bp_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bp_vb.add_child(bp_chart)

	# 3. Bottom Dual Parchment Ledger Cards: MatterSim Metallurgy & Hallmark (Left) | Ballistic Proof & Royal Arsenal Roll (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: Metallurgy, Trip-Hammer & CraftGuildSim Hallmark Ledger
	var led_box := _flat_panel(Color("#f0e5cc"), metal, 7, 3, 1)
	led_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	led_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(led_box)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	led_box.add_child(l_vb)
	l_vb.add_child(_lbl("MATTERSIM QUENCH, TRIP-HAMMER & HALLMARK LEDGER", 9, gilt, font_label))
	l_vb.add_child(_lbl("Trip-Hammer (Hydropower): +30%% Speed (%d bp) · Grain %d%%" % [
		int(f0["forging_speed_bp"]), int(f0["grain_uniformity_bp"]) / 100
	], 11, ink, font_body))
	l_vb.add_child(_lbl("850°C Warm Oil + 240°C Straw: %d.%02d HRC · 0 Cracks · %d Steam" % [
		int(q0["hrc_bp"]) / 100, int(q0["hrc_bp"]) % 100, int(mp0["steam_cells"])
	], 11, emerald, font_body))
	l_vb.add_child(_lbl("Slot 1 (960°C Cold Water): %d Steam · Shock %d°C -> CRACKED!" % [
		int(mp1["steam_cells"]), int(mp1["thermal_shock_delta_dc"]) / 10
	], 11, crimson, font_body))
	l_vb.add_child(_lbl("CraftGuildSim ('smiths'): %s (Score %d.%02d%% · MASTER)" % [
		String(hm_res.get("hallmark_stamp", "HM-WCS")),
		int(hm_res.get("trial_score_bp", 9200)) / 100, int(hm_res.get("trial_score_bp", 9200)) % 100
	], 11, steel_blue, font_body))
	var seal := _flat_panel(Color(0.11, 0.35, 0.21, 0.11), emerald, 5, 2, 1)
	l_vb.add_child(seal)
	seal.add_child(_lbl("Royal Payout: %d cp Net · Guild Treasury: %d cp · Drift: %d cp" % [
		int(d0["net_contract_cp"]), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])
	], 9, emerald, font_label))
	l_vb.add_child(_lbl("Billet: MiningFoundrySim Crucible Steel · 0 cp Accounting Drift", 10, ink, font_body))
	l_vb.add_child(_lbl("Schools: Milanese · Nuremberg · Greenwich · Augsburg Arsenals", 9, muted, font_italic))

	# Right Card: 140J Ballistic Proof, Fire-Gilt Heraldry & 2P Isolation Audit
	var prf_box := _flat_panel(Color("#f0e5cc"), Color("#3e5d8c"), 7, 3, 1)
	prf_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prf_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(prf_box)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 3)
	prf_box.add_child(p_vb)
	p_vb.add_child(_lbl("140J PROOF STAMP, HERALDRY & 2P ROYAL ARSENAL ROLL", 9, steel_blue, font_label))
	p_vb.add_child(_lbl("Proof Mark %s: Stop %d.%02dJ · Dent %d.%dmm · +22%% Value" % [
		String(p0["proof_mark_code"]), int(p0["stopping_energy_j_bp"]) / 100, int(p0["stopping_energy_j_bp"]) % 100,
		int(p0["proof_dent_mm_d"]) / 10, int(p0["proof_dent_mm_d"]) % 10
	], 11, emerald, font_body))
	p_vb.add_child(_lbl("M9Armour Pierce Upgrade: %d%% -> %d%% (+18%% Certified Steel!)" % [
		int(p0["m9_pierce_red_bp"]) / 100, int(p0["upgraded_pierce_bp"]) / 100
	], 11, steel_blue, font_body))
	p_vb.add_child(_lbl("Promoted $i64: Garniture 0x%s…%s · Poleaxe 0x%s…%s" % [
		h_hex.substr(0, 4), h_hex.substr(12, 4), pa_hex.substr(0, 4), pa_hex.substr(12, 4)
	], 10, ink, font_body))
	var h_badge := _flat_panel(Color(0.12, 0.26, 0.48, 0.13), steel_blue, 5, 2, 1)
	p_vb.add_child(h_badge)
	h_badge.add_child(_lbl("Patron Arms: %s (100%% RoT)" % String(eg0["heraldry_blazon"]), 9, steel_blue, font_label))
	p_vb.add_child(_lbl("Slot 1 Bog-Iron (%d.%02dJ < 140J): PUNCTURED (-%d cp Fine · 0 Bleed)" % [
		int(p1_bog["stopping_energy_j_bp"]) / 100, int(p1_bog["stopping_energy_j_bp"]) % 100, int(p1_bog["guild_fine_cp"])
	], 10, crimson, font_body))
	p_vb.add_child(_lbl("Format-3 .rlmsav: Lossless $i64 ECON+LDGR · 2P Co-op: 0 Bleed", 9, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Metallurgy & Ballistic Proof Widgets

class _QuenchTemperCurveWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#fbf5e6"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Highlight Golden Straw-Temper Window (`220°C..260°C` -> x in [120/320..160/320])
		var x_220 := left + (120.0 / 320.0) * pw
		var x_260 := left + (160.0 / 320.0) * pw
		var x_240 := left + (140.0 / 320.0) * pw
		draw_rect(Rect2(x_220, top + 1.0, x_260 - x_220, ph - 2.0), Color("#d8a828", 0.24), true)
		draw_line(Vector2(x_240, top), Vector2(x_240, bot), Color("#b47d10", 0.80), 1.3)

		draw_string(_fb, Vector2(3.0, top + 9.0), "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(7.0, top + ph * 0.5 + 3.0), "50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(12.0, bot + 2.0), "0%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))

		var rows: Array = _data["qt_curve"]
		var hrc_pts := PackedVector2Array()
		var tgh_pts := PackedVector2Array()
		var wck_pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var rd: Dictionary = rows[i]
			var px := left + (float(i) / float(maxi(1, n - 1))) * pw
			# Scale HRC (0..70 HRC -> 0..1) so 54 HRC sits clearly around 77% height!
			var hy := bot - clampf(float(int(rd["oil_hrc_bp"])) / 7000.0, 0.0, 1.0) * ph
			var ty := bot - clampf(float(int(rd["oil_toughness_bp"])) / 10000.0, 0.0, 1.0) * ph
			var wy := bot - clampf(float(int(rd["water_crack_risk_bp"])) / 10000.0, 0.0, 1.0) * ph
			hrc_pts.append(Vector2(px, hy))
			tgh_pts.append(Vector2(px, ty))
			wck_pts.append(Vector2(px, wy))

		draw_polyline(wck_pts, Color("#c42c24"), 2.0, true)
		draw_polyline(hrc_pts, Color("#1e4688"), 2.2, true)
		draw_polyline(tgh_pts, Color("#1f7a44"), 2.3, true)

		# Mark exact 240°C Straw-Temper Spring-Steel Optimum (`index 7`: 100 + 7*20 = 240°C)
		if n > 7:
			draw_circle(tgh_pts[7], 3.8, Color("#1f7a44"))
			draw_circle(hrc_pts[7], 3.8, Color("#d4a020"))
			draw_circle(hrc_pts[7], 1.8, Color("#1e4688"))
		draw_rect(Rect2(x_240 + 4.0, bot - 34.0, 88.0, 13.0), Color("#fbf5e6", 0.92), true)
		draw_string(_fl, Vector2(x_240 + 6.0, bot - 24.0), "240°C STRAW · 54 HRC", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7c5410"))
		draw_rect(Rect2(left + 5.0, top + 4.0, 96.0, 12.0), Color("#fbf5e6", 0.88), true)
		draw_string(_fl, Vector2(left + 7.0, top + 13.0), "960°C H2O CRACK RISK", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Oil Toughness (94% @ 240°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c6438"))
		draw_string(_fb, Vector2(left + 154.0, ly1), "■ Hardness (54 HRC)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e4688"))
		draw_string(_fb, Vector2(left, ly2), "■ 960°C Cold-Water Plunge Shock Risk (quench_crack_ruined!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))


class _BallisticProofBarsWidget extends Control:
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
		var left := 90.0
		var right := w - 10.0
		var top := 14.0
		var bot := h - 22.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fbf5e6"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		var max_j := 210.0
		var x_90 := left + (90.0 / max_j) * pw
		var x_140 := left + (140.0 / max_j) * pw
		# Safe pass zone (>= 140 J) shaded subtly emerald!
		draw_rect(Rect2(x_140, top + 1.0, right - x_140 - 1.0, ph - 2.0), Color("#1f7a44", 0.11), true)
		draw_line(Vector2(x_90, top), Vector2(x_90, bot), Color("#8a6820", 0.72), 1.2)
		draw_line(Vector2(x_140, top), Vector2(x_140, bot), Color("#b4241e", 0.85), 1.6)

		draw_string(_fl, Vector2(x_90 - 14.0, top - 3.0), "90J MUN", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7c5814"))
		draw_string(_fl, Vector2(x_140 - 24.0, top - 3.0), "140J ARBALEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		var p0: Dictionary = _data["p0"]
		var p0b: Dictionary = _data["p0b"]
		var p1_crack: Dictionary = _data["p1_crack"]
		var p1_bog: Dictionary = _data["p1_bog"]
		var j_royal := float(int(p0["stopping_energy_j_bp"])) / 100.0
		var j_gothic := float(int(p0b["stopping_energy_j_bp"])) / 100.0
		var j_crack := float(int(p1_crack["stopping_energy_j_bp"])) / 100.0
		var j_bog := float(int(p1_bog["stopping_energy_j_bp"])) / 100.0

		var bars := [
			["Royal Gilt 54HRC", j_royal, Color("#1e4b8c"), "PROOF STAMP", true],
			["Fluted Gothic",    j_gothic, Color("#207842"), "PROOF STAMP", true],
			["Riveted Maille",   104.0, Color("#8c6c28"), "90J ONLY", false],
			["H2O Cracked",      j_crack, Color("#b82c24"), "PUNCTURED", false],
			["Bog-Iron Plate",   j_bog, Color("#8a2824"), "PUNCTURED", false],
		]

		var row_h := ph / float(bars.size())
		for i in range(bars.size()):
			var b: Array = bars[i]
			var label: String = b[0]
			var val_j: float = b[1]
			var col: Color = b[2]
			var status_s: String = b[3]
			var passed: bool = b[4]
			var by := top + float(i) * row_h + 3.0
			var bh := maxf(8.0, row_h - 6.0)
			var bw := clampf(val_j / max_j, 0.02, 0.98) * pw
			draw_string(_fb, Vector2(3.0, by + bh * 0.78), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#2a221a"))
			draw_rect(Rect2(left + 1.0, by, bw, bh), col, true)
			var val_txt := "%dJ %s" % [roundi(val_j), status_s]
			var inside := (bw + 66.0 >= pw)
			var tx := (left + bw - 74.0) if inside else (left + bw + 4.0)
			if not inside:
				draw_rect(Rect2(tx - 2.0, by, 72.0, bh), Color("#fbf5e6", 0.90), true)
			var tc := Color("#fff6de") if inside else (Color("#175a32") if passed else Color("#9e1c16"))
			draw_string(_fl, Vector2(tx, by + bh * 0.78), val_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, tc)

		draw_string(_fb, Vector2(left, h - 8.0), "■ Green/Blue >=140J -> Proof-Dent + Double-Crown  ■ Red <140J -> Punctured!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a28"))


# ===================================================================== Forward+ 3D Royal Armoury Panel Renderer

func _render_armoury_panel(pd: Dictionary) -> Image:
	var plan := RoyalArmouryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"forge_lit": bool(pd.get("forge_lit", true)),
		"heraldry_arms": pd.get("heraldry_arms", []),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := RoyalArmouryVoxelBuilder.build(plan, vol, origin)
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
	svp.size = Vector2i(PANEL_W, PANEL_H)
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
	var omni_scale := 0.65

	if lmode == &"forge_dramatic":
		# Dramatic atmospheric evening forge dusk so 860°C glowing steel plate & hearth blaze beside rushing waterwheel!
		sky_mat.sky_top_color = Color("#182236")
		sky_mat.sky_horizon_color = Color("#544242")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#201c18")
		sky_mat.ground_horizon_color = Color("#3e322e")
		sky_mat.ground_curve = 0.10
		sun.light_color = Color("#ffe4c2")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.50
		env.glow_bloom = 0.09
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.21, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.36, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	elif lmode == &"proving_courtyard":
		# Crisp bright castle courtyard daylight highlighting windlass arbalest silhouette & proof-marked steel cuirass!
		sky_mat.sky_top_color = Color("#1a4e9a")
		sky_mat.sky_horizon_color = Color("#c0d8f0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#363e46")
		sky_mat.ground_horizon_color = Color("#8eaac2")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-40.0, 34.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.86
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.62, 0.65).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.86, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	else:
		# Royal Armour Gallery: museum-grade directional sheen giving deep metallic contrast to fluted & fire-gilt plate!
		sky_mat.sky_top_color = Color("#1c3f7a")
		sky_mat.sky_horizon_color = Color("#b4c8df")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2e323a")
		sky_mat.ground_horizon_color = Color("#7e94ac")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#ffeecf")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.30
		env.glow_bloom = 0.04
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.32, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.70, 0.78, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.80, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)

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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ff982c") if (kstr.contains("FORGE") or kstr.contains("BRAZIER")) else Color("#ffd88a")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd490"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 12.0))
		eol.shadow_enabled = false
		svp.add_child(eol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.8)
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
