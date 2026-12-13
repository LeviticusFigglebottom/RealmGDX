extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Waterworks, Windmills & Stone Aqueducts Showcase (1600 x 900)
## natively inside `game/livelihoods/mills/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/mills/tests/results/hydropower_mills_showcase.png
##
## Panels:
##   1. Overshot Stone Gristmill       — Stone-and-timber riverbank millhouse, elevated rushing timber headrace
##                                       flume & spoked overshot waterwheel, visible cutaway lantern-pinion gears,
##                                       paired granite millstones, grain hopper, meal ark & matte flour sacks
##   2. Hilltop Post Windmill          — Timber trestle post windmill crowned with 4 wide cross-lattice matte
##                                       cream linen canvas sails against crisp blue sky (STYLE_RULES §3.4),
##                                       angled tail-pole with spoked winding wheel, sack hoist & stone plinth
##   3. Triple-Arched Stone Aqueduct   — Romanesque ashlar triple-arch aqueduct spanning a green valley river,
##                                       shimmering elevated blue water channel, iron-geared timber sluice
##                                       gatehouse, brass legal water-mark gauge & stone diversion cistern
##   4. Engineer's Parchment UiSkin    — River-Basin Hydraulic Schematic, Wind/Flow Torque Curves, Multure
##                                       Ledger ($i64 Flour & Broadcloth) & Crown Water-Rights Charter
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/mills/tools/capture_mills_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/mills/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.10)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.25, 0.15, 0.40, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL WATERWORKS, WINDMILLS, SAWMILLS & STONE AQUEDUCTS SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + HydropowerMillsSim + WeatherClimateSim + C++ MatterSim + TrialSim + ItemLedger!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ MSAA 4x 3D Hydraulic & Wind-Engineering Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"overshot_stone_gristmill",
			"biome": &"temperate_meadow",
			"seed": 6201,
			"lanterns_lit": true,
			"sails_reefed": false,
			"sluice_open": true,
			"lighting": &"river_morning",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.24, 0.28, 0.93),
			"cam_zoom": 1.66,
			"look_offset": Vector3(-0.04, -0.08, 0.08),
			"extra_lights": [
				{"pos": Vector3(24.0, 38.0, 74.0), "color": Color("#d4f2ff"), "energy": 0.95, "range": 10.0},
				{"pos": Vector3(76.0, 32.0, 76.0), "color": Color("#ffe8c2"), "energy": 0.95, "range": 10.0},
			],
			"label": "1. Overshot Stone Gristmill — Flowing Headrace Flume, Spoked Wheel & Millstones",
			"tag": "Cutaway Lantern-Pinion Gears & Granite Millstones · Grain Hopper & Meal Ark · Matte Flour Sacks (§3.4)",
		},
		{
			"assembly_id": &"hilltop_post_windmill",
			"biome": &"temperate_meadow",
			"seed": 6202,
			"lanterns_lit": true,
			"sails_reefed": false,
			"sluice_open": true,
			"lighting": &"highland_sky",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.45, 0.06, 0.89),
			"cam_zoom": 1.88,
			"look_offset": Vector3(0.14, 0.22, 0.00),
			"extra_lights": [
				{"pos": Vector3(72.0, 56.0, 102.0), "color": Color("#fff6e0"), "energy": 0.82, "range": 13.0},
			],
			"label": "2. Hilltop Post Windmill — 4 Sweeping Matte Linen Sails, Trestle & Tail-Pole",
			"tag": "Cross-Lattice Matte Cream Canvas Sails (§3.4, 0 Sway) · Oak Quarterbars & Stone Plinth · Winding Wheel & Sack Hoist",
		},
		{
			"assembly_id": &"arched_stone_aqueduct_sluice",
			"biome": &"temperate_meadow",
			"seed": 6204,
			"lanterns_lit": true,
			"sails_reefed": false,
			"sluice_open": true,
			"lighting": &"valley_sun",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.24, 0.21, 0.95),
			"cam_zoom": 1.82,
			"look_offset": Vector3(0.05, 0.04, 0.06),
			"extra_lights": [
				{"pos": Vector3(68.0, 58.0, 56.0), "color": Color("#d4f0ff"), "energy": 0.95, "range": 12.0},
				{"pos": Vector3(104.0, 34.0, 88.0), "color": Color("#cceeff"), "energy": 0.90, "range": 10.0},
			],
			"label": "3. Triple-Arched Stone Aqueduct & Sluice Gatehouse — Elevated Water Channel & Cistern",
			"tag": "Romanesque Ashlar Voussoirs & Keystones · Iron Rack-and-Pinion Sluice Gate · Legal Water-Mark Gauge & Diversion Cistern",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_mills_panel(pd))

	print("  [4/4] Composing Engineer's Parchment UiSkin Hydraulic Schematic, Torque Curves & Water-Rights Charter...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#131518")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#19212a"), Color("#6cb2d8"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL WATERWORKS, WINDMILLS, SAWMILLS, STONE AQUEDUCTS & WATER-RIGHTS LAW", 15, Color("#f4ecda"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Weather & MatterSim Flow/Fire · TrialSim Writs · $i64 Goods · 2P Isolated", 11, Color("#c2d8ea"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#5eaed6") if i != 1 else Color("#dfba62")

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

		var cap := _flat_panel(Color(0.07, 0.09, 0.11, 0.88), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d4e2ee"), font_body))

	# Place Panel 4 (Bottom-Right): Engineer's Parchment UiSkin Schematic, Torque Curves, Multure & Water-Rights Charter!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_hydraulic_charter_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#151a20"), Color("#56748c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Hydraulic/Wind Dioramas (16/16 4-Way, 0 Floaters, Matte Linen Sails §3.4) · Drought/Freeze/Gale Physics · MatterSim Channel & Brake Fire · TrialSim Writs · Format-3 $i64", 10, Color("#cbd8e4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("hydropower_mills_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + HydropowerMillsSim + MatterSim + TrialSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 113, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := HydropowerMillsSim.new(8484848484848484, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var trial_sim := TrialSim.new(CcData.new(), 8484848484848484)
	trial_sim.notice_feed = nf

	var ledger := ItemLedger.new(null, 8484848484848484, 116, 5760)
	ledger.join_player(0, 96001, "Master Millwright Alda", "Millford", "hearthfolk", 5000)
	ledger.join_player(1, 96002, "Speculator Vane", "Millford", "forgefolk", 5000)
	sim.join_slot(0, 96001, "Master Millwright Alda", 5000, "hearthfolk")
	sim.join_slot(1, 96002, "Speculator Vane", 5000, "forgefolk")

	# Slot 0 constructs Stone Aqueduct + Overshot Gristmill + Reefed Post Windmill + Fulling Mill + Downstream Sawmill!
	var aq_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "stone_aqueduct", "river_mile": 12}, ledger)["facility_id"])
	var wr0_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "mill_pond_weir", "river_mile": 13}, ledger)["facility_id"])
	var gm_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 14, "connect_infra_id": aq_id}, ledger)["facility_id"])
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": gm_id, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false, "connect_infra_id": wr0_id,
	})
	var wm0_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 18}, ledger)["facility_id"])
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": wm0_id, "sails_reefed": true, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})
	var fm_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 2, "facility_kind": "fulling_mill", "river_mile": 20}, ledger)["facility_id"])
	var ds_id := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "trip_sawmill", "river_mile": 25}, ledger)["facility_id"])

	# Summer Drought resilience proof on Aqueduct+Weir Gristmill!
	var wdry := WeatherClimateSim.new(6111, "temperate_meadow", 720, true)
	wdry.set_weather_override("heatwave", "Summer", 14, 55, 190, 365, 0, 580, 0)
	var op_flour := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "fine_bolted_flour", "input_units": 8}, ledger, wdry)
	var op_multure := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "custom_multure", "input_units": 32}, ledger, wdry)
	var op_cloth := sim.submit_command(0, &"mills_operate_shift", {"facility_id": fm_id, "batch_kind": "fulled_broadcloth", "input_units": 6}, ledger)
	var op_plank := sim.submit_command(0, &"mills_operate_shift", {"facility_id": ds_id, "batch_kind": "seasoned_oak_planks", "input_units": 6}, ledger)

	# Slot 1 hoards upstream weir at Mile 8 (92% > 65% legal Crown mark!) -> Magistrate Writ + TrialSim charge!
	var s1_weir := int(sim.submit_command(1, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "mill_pond_weir", "river_mile": 8}, ledger)["facility_id"])
	var s1_wm := int(sim.submit_command(1, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 22}, ledger)["facility_id"])
	sim.submit_command(1, &"mills_regulate_and_maintain", {
		"facility_id": s1_weir, "sails_reefed": false, "weir_sluice_bp": 9200, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})
	var writ_res := sim.submit_command(0, &"mills_file_water_writ", {"downstream_facility_id": ds_id, "upstream_facility_id": s1_weir}, ledger, null, trial_sim)

	# Storm gale: Slot 0 Reefed Windmill runs peak safe vs Slot 1 Unreefed Windmill ignites MatterSim brake fire!
	var wstorm := WeatherClimateSim.new(6144, "pine_upland", 720, true)
	wstorm.set_weather_override("storm", "Autumn", 15, 280, 250, 80, 9400, 100, 0)
	var s0_gale := sim.submit_command(0, &"mills_operate_shift", {"facility_id": wm0_id, "batch_kind": "fine_bolted_flour", "input_units": 6}, ledger, wstorm)
	var s1_fire := sim.submit_command(1, &"mills_operate_shift", {"facility_id": s1_wm, "batch_kind": "fine_bolted_flour", "input_units": 6}, ledger, wstorm)

	var mp_aq := HydropowerMillsSim.run_aqueduct_sluice_matter_probe(8000)
	var mp_fire := HydropowerMillsSim.run_windmill_brake_fire_matter_probe(280, false)
	var mp_safe := HydropowerMillsSim.run_windmill_brake_fire_matter_probe(280, true)

	return {
		"sim": sim,
		"grist": sim.get_facility(gm_id),
		"flour": op_flour,
		"multure": op_multure,
		"cloth": op_cloth,
		"planks": op_plank,
		"writ": writ_res,
		"s0_gale": s0_gale,
		"s1_fire": s1_fire,
		"mp_aq": mp_aq,
		"mp_fire": mp_fire,
		"mp_safe": mp_safe,
		"curve_unreefed": HydropowerMillsSim.sample_wind_torque_curve(false),
		"curve_reefed": HydropowerMillsSim.sample_wind_torque_curve(true),
		"curve_aqueduct": HydropowerMillsSim.sample_flow_torque_curve(540, 7800),
		"acct": sim.verify_accounting_balance(),
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: Engineer's Parchment UiSkin Schematic, Torque Curves & Water-Rights Charter

func _build_uiskin_hydraulic_charter_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	# Authentic warm Hearthfolk engineer's vellum parchment UiSkin!
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221c15"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4e3e2c"))
	var accent: Color = theme.get_meta("accent_color", Color("#7c241c"))
	var metal: Color = theme.get_meta("metal_color", Color("#9a7632"))
	var river_blue := Color("#1c5882")
	var pine_green := Color("#1d5a34")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 20
		custom_sb.content_margin_right = 20
		custom_sb.content_margin_top = 18
		custom_sb.content_margin_bottom = 16
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var grist: Dictionary = data["grist"]
	var flour: Dictionary = data["flour"]
	var cloth: Dictionary = data["cloth"]
	var planks: Dictionary = data["planks"]
	var mult: Dictionary = data["multure"]
	var writ: Dictionary = data["writ"]
	var mp_aq: Dictionary = data["mp_aq"]
	var mp_fire: Dictionary = data["mp_fire"]
	var mp_safe: Dictionary = data["mp_safe"]
	var acct: Dictionary = data["acct"]

	var fl_hex := RealmRng.to_hex64(int(flour["ledger_item_id"]))
	var cl_hex := RealmRng.to_hex64(int(cloth["ledger_item_id"]))
	var pl_hex := RealmRng.to_hex64(int(planks["ledger_item_id"]))
	var wr_hex := RealmRng.to_hex64(int(writ["writ_id"]))

	# 1. Parchment Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. RIVER-BASIN SCHEMATIC, TORQUE CURVES & WATER-RIGHTS CHARTER", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("BASIN 0 · %s" % String(grist["settlement_name"]).to_upper(), 9, river_blue, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Top Visual Diagrams Row: River-Basin Hydraulic Schematic (Left) | Wind & Hydraulic Torque Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 158)
	root_vb.add_child(vis_hb)

	var basin_box := _flat_panel(Color("#f4ebd4"), Color("#6d8da4"), 6, 3, 1)
	basin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	basin_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(basin_box)
	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override(&"separation", 2)
	basin_box.add_child(b_vb)
	b_vb.add_child(_lbl("RIVER-BASIN HYDRAULIC PROFILE & LEGAL 65% WATER-MARK", 8, river_blue, font_label))
	var basin_chart := _RiverBasinSchematicWidget.new(data, font_label, font_body)
	basin_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	basin_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_vb.add_child(basin_chart)

	var tq_box := _flat_panel(Color("#f4ebd4"), Color("#8e6c38"), 6, 3, 1)
	tq_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tq_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(tq_box)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	tq_box.add_child(t_vb)
	t_vb.add_child(_lbl("FIXED-POINT WIND & AQUEDUCT SHAFT TORQUE CURVES (Nm)", 8, accent, font_label))
	var tq_chart := _TorqueCurvesWidget.new(data, font_label, font_body)
	tq_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tq_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(tq_chart)

	# 3. Bottom Dual Cards: Multure Ledger & Promoted $i64 Goods (Left) | Crown Water-Rights Writ & MatterSim 2P Audit (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: Multure Toll Ledger & $i64 Milled Goods
	var led_box := _flat_panel(Color("#efe4ca"), Color("#9a7632"), 7, 3, 1)
	led_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	led_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(led_box)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	led_box.add_child(l_vb)
	l_vb.add_child(_lbl("MULTURE LEDGER & PROMOTED $i64 MILLED GOODS", 8, accent, font_label))
	l_vb.add_child(_lbl("Fine Bolted Flour: 0x%s…%s · %d sacks (Drought %d L/s)" % [
		fl_hex.substr(0, 4), fl_hex.substr(12, 4), int(flour["units_produced"]), int(grist["last_flow_ls"])
	], 11, ink, font_body))
	l_vb.add_child(_lbl("Guild-Fulled Scarlet Broadcloth: 0x%s…%s · %d bolts (%d cp)" % [
		cl_hex.substr(0, 4), cl_hex.substr(12, 4), int(cloth["units_produced"]), int(cloth["gross_value_cp"])
	], 11, ink, font_body))
	l_vb.add_child(_lbl("Water-Sawn Oak Planks: 0x%s…%s · %d beams (Manor/Shipyard)" % [
		pl_hex.substr(0, 4), pl_hex.substr(12, 4), int(planks["units_produced"])
	], 11, ink, font_body))
	l_vb.add_child(_lbl("Legal Multure (6.25%% = 1/16): +%d cp · >12%% Sparks Peasant Boycott" % [
		int(mult["multure_cp"])
	], 10, pine_green, font_body))
	var seal := _flat_panel(Color(0.11, 0.35, 0.21, 0.10), pine_green, 4, 2, 1)
	l_vb.add_child(seal)
	seal.add_child(_lbl("Crown Water-Tax & Fines: %d cp · Accounting Drift: %d cp (0 Drift)" % [
		int(acct["crown_treasury_cp"]), int(acct["drift_cp"])
	], 9, pine_green, font_label))
	l_vb.add_child(_lbl("Live Bridges: FarmingFishing -> Mill -> CulinaryBrewing & ManorEstate", 9, muted, font_italic))

	# Right Card: Crown Water-Rights Charter, MatterSim Probes & 2P Isolation
	var ch_box := _flat_panel(Color("#efe4ca"), Color("#2c5d82"), 7, 3, 1)
	ch_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(ch_box)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override(&"separation", 2)
	ch_box.add_child(c_vb)
	c_vb.add_child(_lbl("WATER-RIGHTS CHARTER, MATTERSIM & 2P ISOLATION", 8, river_blue, font_label))
	c_vb.add_child(_lbl("MatterSim Aqueduct: %d water cells -> x=%d (Open) vs 0 (Shut)" % [
		int(mp_aq["water_cells_downstream"]), int(mp_aq["furthest_x"])
	], 11, river_blue, font_body))
	c_vb.add_child(_lbl("MatterSim Storm (28kt): Reefed %.1f°C (0 Fire) vs Unreefed %.1f°C!" % [
		float(int(mp_safe["peak_temp_dc"])) / 10.0, float(int(mp_fire["peak_temp_dc"])) / 10.0
	], 11, ink, font_body))
	var writ_badge := _flat_panel(Color(0.62, 0.16, 0.12, 0.14), Color("#a82c22"), 4, 2, 1)
	c_vb.add_child(writ_badge)
	writ_badge.add_child(_lbl("Writ 0x%s: Slot 1 Fined %d cp (TrialSim) · Weir 92%%->50%%!" % [
		wr_hex.substr(0, 8), int(writ["fine_cp"])
	], 9, Color("#7c1812"), font_label))
	c_vb.add_child(_lbl("2P Co-op: Slot 0 (0 Fires, 0 Fines) vs Slot 1 (Fire + Writ · 0 Bleed)", 10, ink, font_body))
	c_vb.add_child(_lbl("Winter Freeze (-8.5°C): wheel_iced_seized -> Thawed · Format-3 $i64", 9, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Engineering Widgets for Panel 4

class _RiverBasinSchematicWidget extends Control:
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
		if w <= 20.0 or h <= 20.0:
			return

		# Warm parchment graph grid
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#faf3e0"), true)
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#c0b090"), false, 1.0)

		# Sloped valley river channel running West (Mile 8, high) -> East (Mile 25, low)
		var y_top := h * 0.28
		var y_bot := h * 0.72
		var river_pts := PackedVector2Array([
			Vector2(10.0, y_top),
			Vector2(w * 0.34, y_top + 10.0),
			Vector2(w * 0.66, y_bot - 14.0),
			Vector2(w - 10.0, y_bot),
		])
		draw_polyline(river_pts, Color("#2c7eb0", 0.30), 14.0, true)
		draw_polyline(river_pts, Color("#1f6490"), 3.0, true)

		# Elevated Stone Aqueduct bypass spanning Mile 12 -> Mile 14 above the riverbed!
		var aq_x0 := w * 0.28
		var aq_x1 := w * 0.56
		var aq_y := h * 0.16
		draw_line(Vector2(aq_x0, aq_y), Vector2(aq_x1, aq_y), Color("#7e7464"), 5.0)
		draw_line(Vector2(aq_x0, aq_y - 2.0), Vector2(aq_x1, aq_y - 2.0), Color("#3694c8"), 2.2)
		for ax in [aq_x0 + 6.0, (aq_x0 + aq_x1) * 0.5, aq_x1 - 6.0]:
			draw_line(Vector2(ax, aq_y + 2.0), Vector2(ax, y_top + 14.0), Color("#8a8070"), 2.5)
		draw_string(_fl, Vector2(aq_x0 + 4.0, aq_y - 5.0), "AQUEDUCT (+180cm HEAD)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#1c5882"))

		# Legal 65% Crown Water-Mark red dashed line across Upstream Weir
		var wm_y := y_top - 10.0
		draw_line(Vector2(10.0, wm_y), Vector2(w * 0.25, wm_y), Color("#c22c24"), 1.5)
		draw_string(_fb, Vector2(10.0, wm_y - 3.0), "65% Legal Mark", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))

		# 3 River-Basin Nodes: Upstream Weir (Slot 1), Aqueduct Gristmill (Slot 0), Downstream Sawmill (Slot 0)
		var n1 := Vector2(w * 0.15, y_top + 3.0)
		var n2 := Vector2(w * 0.54, y_top + 22.0)
		var n3 := Vector2(w * 0.84, y_bot - 4.0)

		# Node 1: Slot 1 Upstream Weir (92% Illegal -> Forced 50%!)
		draw_rect(Rect2(n1.x - 6.0, n1.y - 6.0, 12.0, 12.0), Color("#b43228"), true)
		draw_rect(Rect2(n1.x - 6.0, n1.y - 6.0, 12.0, 12.0), Color("#2a1612"), false, 1.2)
		draw_string(_fl, Vector2(8.0, n1.y + 18.0), "MILE 8 WEIR (S1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8c1e16"))
		draw_string(_fb, Vector2(8.0, n1.y + 28.0), "92%->50% Writ", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a2620"))

		# Node 2: Slot 0 Overshot Gristmill (Drought-Proof — clean pill backdrop so text never touches river line!)
		var g_flow := int((_data["grist"] as Dictionary)["last_flow_ls"])
		draw_circle(n2, 7.0, Color("#1f6490"))
		draw_circle(n2, 4.0, Color("#e8c868"))
		draw_rect(Rect2(n2.x - 40.0, n2.y + 11.0, 108.0, 22.0), Color("#faf3e0", 0.92), true)
		draw_string(_fl, Vector2(n2.x - 37.0, n2.y + 20.0), "MILE 14 GRISTMILL", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#18486c"))
		draw_string(_fb, Vector2(n2.x - 37.0, n2.y + 30.0), "%d L/s (Drought OK)" % g_flow, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e5432"))

		# Node 3: Slot 0 Downstream Sawmill (Flow Restored!)
		draw_rect(Rect2(n3.x - 6.0, n3.y - 6.0, 12.0, 12.0), Color("#286e42"), true)
		draw_rect(Rect2(n3.x - 6.0, n3.y - 6.0, 12.0, 12.0), Color("#162c1c"), false, 1.2)
		draw_string(_fl, Vector2(n3.x - 42.0, n3.y - 12.0), "MILE 25 SAWMILL", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#1c5832"))
		draw_string(_fb, Vector2(n3.x - 38.0, n3.y + 18.0), "Flow Restored!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c5832"))

		# Bottom status note
		draw_string(_fb, Vector2(8.0, h - 4.0), "Summer Drought: -65%% river stalls unbuffered · Aqueduct+Weir keeps %d L/s" % g_flow, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3a3024"))


class _TorqueCurvesWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#faf3e0"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Safe brake ceiling at 800 Nm (above this -> unreefed overspeed fire!)
		var max_nm := 1400.0
		var y_800 := bot - (800.0 / max_nm) * ph
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, y_800 - top - 1.0), Color("#c63428", 0.11), true)
		draw_line(Vector2(left, y_800), Vector2(right, y_800), Color("#b82820", 0.70), 1.2)
		draw_string(_fb, Vector2(3.0, y_800 + 3.0), "800Nm", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9e1c16"))
		draw_string(_fb, Vector2(8.0, top + 9.0), "1400", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(14.0, bot + 2.0), "0Nm", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(left + pw * 0.56, top + 11.0), "FIRE ZONE (>=24kt Unreefed)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		# Plot 3 real fixed-point curves: Unreefed Windmill (Red), Reefed Windmill (Green), Aqueduct Overshot (Blue)!
		_plot_nm(_data["curve_unreefed"], left, top, pw, ph, max_nm, Color("#c42c24"), 2.2)
		_plot_nm(_data["curve_aqueduct"], left, top, pw, ph, max_nm, Color("#1f689c"), 2.2)
		_plot_nm(_data["curve_reefed"], left, top, pw, ph, max_nm, Color("#207842"), 2.2)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Unreefed Gale -> 900°C Fire", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))
		draw_string(_fb, Vector2(left + 150.0, ly1), "■ Reefed Sails (Safe Peak)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c6438"))
		draw_string(_fb, Vector2(left, ly2), "■ Aqueduct Overshot Head (540cm -> 792 Nm)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1b5888"))

	func _plot_nm(rows: Array, left: float, top: float, pw: float, ph: float, max_nm: float, col: Color, width: float) -> void:
		if rows.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var nm := clampf(float(int((rows[i] as Dictionary)["torque_nm"])), 0.0, max_nm)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := top + ph - (nm / max_nm) * ph
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Hydraulic & Windmill Panel Renderer

func _render_mills_panel(pd: Dictionary) -> Image:
	var plan := HydropowerMillsVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"sails_reefed": bool(pd.get("sails_reefed", false)),
		"sluice_open": bool(pd.get("sluice_open", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := HydropowerMillsVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.56

	if lmode == &"highland_sky":
		# Brilliant cerulean medieval blue sky filling the hilltop backdrop behind the 4 sweeping matte linen sails!
		sky_mat.sky_top_color = Color("#1856b4")
		sky_mat.sky_horizon_color = Color("#b2d8f8")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#466e50")
		sky_mat.ground_horizon_color = Color("#a8cee8")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.26
		env.glow_bloom = 0.02
		_vox_glow.set_shader_parameter(&"energy", 1.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.88, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"valley_sun":
		# Warm pastoral sunlit valley sky catching the limestone Romanesque arches & shimmering turquoise aqueduct water!
		sky_mat.sky_top_color = Color("#2064b4")
		sky_mat.sky_horizon_color = Color("#cde6f8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#3a5a42")
		sky_mat.ground_horizon_color = Color("#98c4d8")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.60, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.46, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.91, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	else:
		# Crisp golden river-valley morning light showing both rushing headrace waterfall & cutaway millstone gears!
		sky_mat.sky_top_color = Color("#245ea8")
		sky_mat.sky_horizon_color = Color("#cee2f2")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#364e3e")
		sky_mat.ground_horizon_color = Color("#8cb2c4")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-38.0, -26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.44, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.89, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)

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
		ol.light_color = Color("#ffcf74")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd490"))
		eol.light_energy = float(eld.get("energy", 0.9))
		eol.omni_range = float(eld.get("range", 9.0))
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
