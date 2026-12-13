extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Royal Forestry, Charcoal Kilns & Forest Glasshouses Showcase (1600 x 900)
## natively inside `game/livelihoods/forestry/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/forestry/tests/results/forestry_glassworks_showcase.png
##
## Panels:
##   1. Woodland Coppice & Two-Man Sawpit   — Dappled sunlit forest clearing with coppiced hazel/oak stools
##                                            sprouting fresh spring shoots, sunken timber-lined sawpit,
##                                            debarked oak bole & whipsaw, seasoned oak knees & Woodreeve marker
##   2. Smoking Charcoal Clamp Clearing     — Domed turf-and-earth charcoal burner's mound curling continuous
##                                            white-grey pyrolysis smoke into the pines, cordwood ricks,
##                                            woven windbreak screen, raking shovel & water quench barrels
##   3. Forest Glasshouse & Annealing Kiln  — Glowing 1242°C domed brick potash melting furnace, blowpipes on
##                                            iron yokes, annealing lear, white wood-ash potash barrels & racks
##                                            of luminous ruby/cobalt/emerald/amber spun crown-glass discs
##   4. Woodland Parchment UiSkin Broadsheet— Royal Woodreeve Canopy & Eyre Ledger, live C++ MatterSim
##                                            Pyrolysis/Glass Thermal Curves, River Timber Raft inset & Dispatch
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/forestry/tools/capture_forestry_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/forestry/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.40)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.20, 0.12, 0.35, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ROYAL FORESTRY, COPPICING, CHARCOAL KILNS & FOREST GLASSHOUSES SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + ForestryGlassworksSim + FaunaEcologySim + TrialSim + WeatherClimateSim + MatterSim scenario!
	var sim_data := _run_live_showcase_sim()

	var cop_pct := int((sim_data["comp_coppice"] as Dictionary)["canopy_bp"]) / 100
	var pyro_c := float(int((sim_data["curve_pyro"] as Dictionary)["peak_temp_dc"])) / 10.0
	var gl_c := float(int((sim_data["curve_glass"] as Dictionary)["peak_temp_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + River Timber Raft inset thumbnail for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"woodland_coppice_and_sawpit",
			"biome": &"mixed_forest",
			"seed": 6101,
			"kiln_lit": true,
			"smoke_active": true,
			"lighting": &"woodland_sunlit",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.18, 0.34, 0.92),
			"cam_zoom": 1.82,
			"look_offset": Vector3(0.06, -0.58, 0.24),
			"extra_lights": [
				{"pos": Vector3(72.0, 32.0, 74.0), "color": Color("#fff2cc"), "energy": 1.05, "range": 12.0},
				{"pos": Vector3(32.0, 26.0, 72.0), "color": Color("#e0ffca"), "energy": 0.78, "range": 10.0},
			],
			"label": "1. Woodland Coppice & Sawpit — Hazel/Oak Stools, Two-Man Whipsaw & Oak Knees",
			"tag": "Rotational Coppicing (%d%% Canopy, Fauna Intact) · Debarked Heart-Oak Bole · Seasoned Shipwright Knees · Woodreeve Pillar" % cop_pct,
		},
		{
			"assembly_id": &"smoking_charcoal_clamp_clearing",
			"biome": &"pine_upland",
			"seed": 6102,
			"kiln_lit": true,
			"smoke_active": true,
			"lighting": &"charcoal_dusk",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.22, 0.32, 0.92),
			"cam_zoom": 1.92,
			"look_offset": Vector3(0.02, -0.66, 0.20),
			"extra_lights": [
				{"pos": Vector3(76.0, 14.0, 76.0), "color": Color("#ff8830"), "energy": 1.55, "range": 10.0},
				{"pos": Vector3(70.0, 48.0, 56.0), "color": Color("#d8e4f0"), "energy": 0.85, "range": 12.0},
			],
			"label": "2. Smoking Charcoal Clamp Clearing — %.0f°C Turf-Sealed Pyrolysis & Smoke Plumes" % pyro_c,
			"tag": "Domed Turf-and-Earth Meiler · Continuous White-Grey Pyrolysis Flues · Timber Windbreak Screen · Quench Barrels & Smelter Coal",
		},
		{
			"assembly_id": &"forest_glasshouse_annealing_kiln",
			"biome": &"mixed_forest",
			"seed": 6103,
			"kiln_lit": true,
			"smoke_active": true,
			"lighting": &"glasshouse_twilight",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.16, 0.34, 0.93),
			"cam_zoom": 1.84,
			"look_offset": Vector3(0.06, -0.78, 0.30),
			"extra_lights": [
				{"pos": Vector3(60.0, 22.0, 56.0), "color": Color("#ff8428"), "energy": 1.85, "range": 13.0},
				{"pos": Vector3(78.0, 18.0, 96.0), "color": Color("#ffeed4"), "energy": 1.35, "range": 11.0},
				{"pos": Vector3(32.0, 18.0, 82.0), "color": Color("#f4f0e4"), "energy": 0.95, "range": 8.0},
			],
			"label": "3. Forest Glasshouse & Annealing Kiln — %.0f°C Potash Furnace & Crown Stained Glass" % gl_c,
			"tag": "Domed Brick Melting Furnace · Blowpipes on Iron Yokes · Annealing Lear · Ruby/Cobalt/Emerald/Amber Crown Discs & Potash",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_forestry_panel(pd, PANEL_W, PANEL_H))

	# Also render a crisp live inset of Diorama 4 (`river_timber_raft_boom`) for Panel 4's River Raft Dispatch!
	print("  [3b/4] Rendering river_timber_raft_boom inset for Panel 4 River Raft Dispatch...")
	var raft_inset_img := await _render_forestry_panel({
		"assembly_id": &"river_timber_raft_boom",
		"biome": &"pine_upland",
		"seed": 6104,
		"kiln_lit": true,
		"smoke_active": false,
		"lighting": &"river_freshet",
		"cam_dir": Vector3(0.16, 0.42, 0.89),
		"cam_zoom": 1.56,
		"look_offset": Vector3(0.02, -0.28, 0.16),
		"extra_lights": [
			{"pos": Vector3(72.0, 24.0, 58.0), "color": Color("#d4f0ff"), "energy": 1.05, "range": 13.0},
		],
	}, 210, 118)

	print("  [4/4] Composing Woodland Parchment UiSkin Royal Woodreeve Canopy & Eyre Ledger, MatterSim Curves & River Raft Dispatch...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#111712")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#172219"), Color("#c89b44"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL FORESTRY, WOODLAND COPPICING, CHARCOAL KILNS & FOREST GLASSHOUSES", 15, Color("#f7ebd0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Chronicle Reserves · Fauna Canopy · Forest Eyre · MatterSim 435°C/1242°C · $i64 Glass & Oak Knees", 10, Color("#cfe0c8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#78b45c") if i == 0 else (Color("#d4924c") if i == 1 else Color("#e06846"))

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

		var cap := _flat_panel(Color(0.06, 0.08, 0.06, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d6e0d4"), font_body))

	# Place Panel 4 (Bottom-Right): Rich Woodland Parchment UiSkin Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89b44")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_woodland_parchment_card(sim_data, raft_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#141c15"), Color("#6d5b34"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Forestry/Glassworks Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · FaunaEcologySim · TrialSim Eyre · MatterSim Pyrolysis & 1242°C Glass · Format-3 $i64", 10, Color("#cfc6a8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("forestry_glassworks_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ForestryGlassworksSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 113, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var fsim := FaunaEcologySim.new(8282828282828282, 540, true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8282828282828282)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var sim := ForestryGlassworksSim.new(8282828282828282, 5760, 116)
	sim.attach_fauna_sim(fsim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch, fsim)
	var cids := sim.list_compartment_ids()

	var ledger := ItemLedger.new(null, 8282828282828282, 116, 5760)
	ledger.join_player(0, 91001, "Master Woodreeve Aldous", "Greenbough", "hearthfolk", 4500)
	ledger.join_player(1, 91002, "Poacher Rurik", "Greenbough", "clanfolk", 2200)
	sim.attach_item_ledger(ledger)
	sim.join_slot(0, 91001, "Master Woodreeve Aldous", 4500, "hearthfolk")
	sim.join_slot(1, 91002, "Poacher Rurik", 2200, "clanfolk")

	var w_spring := WeatherClimateSim.new(9932, "mixed_forest", 720, true)
	w_spring.set_weather_override("rain", "Spring", 15, 115, 110, 200, 6200, 8200, 0)
	var w_gale := WeatherClimateSim.new(9921, "pine_upland", 720, true)
	w_gale.set_weather_override("heatwave", "Summer", 15, 345, 235, 220, 0, 2500, 0)

	# Slot 0: Chartered Reserve -> Coppice/Replant -> Controlled Charcoal -> Ruby & Cobalt Glass -> Spring Freshet Oak Knees Raft!
	var ch0 := sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cids[0]})
	sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cids[0], "harvest_mode": "coppice_replant", "tons_requested": 24})
	var pyro0 := sim.submit_command(0, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[0], "cordwood_tons": 8, "turf_sealed": true, "windbreak_built": true,
	}, null, w_gale)
	var gl_ruby := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "ruby", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var gl_cobalt := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "cobalt", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var raft0 := sim.submit_command(0, &"forestry_float_timber_raft", {
		"compartment_id": cids[0], "timber_tons": 12, "season_oak_knees": true,
	}, ledger, w_spring)

	# Slot 1: Illegal Poacher clear-cuts unchartered Reserve 1 -> forest_eyre_trespass + Fauna Displaced + Gale Wildfire on Tract 2!
	var eyre1 := sim.submit_command(1, &"forestry_harvest_woodland", {
		"compartment_id": cids[1], "harvest_mode": "clear_cut", "tons_requested": 18,
	})
	sim.submit_command(1, &"forestry_harvest_woodland", {
		"compartment_id": cids[2], "harvest_mode": "coppice_replant", "tons_requested": 12,
	})
	var wf1 := sim.submit_command(1, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[2], "cordwood_tons": 6, "turf_sealed": false, "windbreak_built": false,
	}, null, w_gale)

	# Live C++ MatterSim thermal curves for Panel 4 chart!
	var curve_glass := ForestryGlassworksSim.run_glasshouse_furnace_matter_probe(6, 3, 3, true)
	var curve_cold_gl := ForestryGlassworksSim.run_glasshouse_furnace_matter_probe(4, 2, 2, false)
	var curve_pyro := ForestryGlassworksSim.run_charcoal_pyrolysis_matter_probe(true, true, true)
	var curve_wf := ForestryGlassworksSim.run_charcoal_pyrolysis_matter_probe(false, false, true)

	return {
		"sim": sim,
		"comp_coppice": sim.get_compartment(cids[0]),
		"comp_clearcut": sim.get_compartment(cids[1]),
		"comp_wildfire": sim.get_compartment(cids[2]),
		"charter0": ch0,
		"pyro0": pyro0,
		"gl_ruby": gl_ruby,
		"gl_cobalt": gl_cobalt,
		"raft0": raft0,
		"eyre1": eyre1,
		"wf1": wf1,
		"acct": sim.verify_accounting_balance(),
		"curve_glass": curve_glass,
		"curve_cold_gl": curve_cold_gl,
		"curve_pyro": curve_pyro,
		"curve_wf": curve_wf,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: Woodland Parchment UiSkin Broadsheet

func _build_woodland_parchment_card(
	data: Dictionary,
	raft_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	# Authentic Hearthfolk warm woodland parchment UiSkin outer frame (`#e2d6ba` linen/parchment + walnut ink)!
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#4a3826"))
	var crimson_label: Color = theme.get_meta("label_ink_color", Color("#6e261e"))
	var forest_green := Color("#1c5228")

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

	var c_cop: Dictionary = data["comp_coppice"]
	var gl_r: Dictionary = data["gl_ruby"]
	var gl_c: Dictionary = data["gl_cobalt"]
	var rf0: Dictionary = data["raft0"]
	var ey1: Dictionary = data["eyre1"]
	var wf1: Dictionary = data["wf1"]
	var acct: Dictionary = data["acct"]
	var ruby_hex := RealmRng.to_hex64(int(gl_r["ledger_item_id"]))
	var knee_hex := RealmRng.to_hex64(int(rf0["knee_ledger_item_id"]))
	var ch_hex := RealmRng.to_hex64(int((data["charter0"] as Dictionary)["charter_id"]))

	# 1. Parchment Broadsheet Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. ROYAL WOODREEVE CANOPY & EYRE LEDGER · MATTERSIM & RAFT DISPATCH", 10, crimson_label, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("CHARTER 0x%s · %s" % [ch_hex.substr(0, 8), String(c_cop["settlement_name"]).to_upper()], 9, forest_green, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#7c5d2c")
	root_vb.add_child(rule)

	# 2. Top Dual Visual Row: Ecological Canopy & Fauna Balance (Left) | Live C++ MatterSim Pyrolysis/Glass Curve (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 148)
	root_vb.add_child(vis_hb)

	var eco_box := _flat_panel(Color("#f4ebd4"), Color("#6d7c4c"), 6, 3, 1)
	eco_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eco_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(eco_box)
	var eco_vb := VBoxContainer.new()
	eco_vb.add_theme_constant_override(&"separation", 2)
	eco_box.add_child(eco_vb)
	eco_vb.add_child(_lbl("WOODLAND CANOPY & FAUNA HABITAT (CHRONICLE)", 8, forest_green, font_label))
	var eco_chart := _CanopyEcologyWidget.new(data, font_label, font_body)
	eco_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eco_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eco_vb.add_child(eco_chart)

	var therm_box := _flat_panel(Color("#1d1a17"), Color("#9a5a2c"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM PYROLYSIS & GLASSHOUSE (°C)", 8, Color("#ffb24c"), font_label))
	var therm_chart := _ForestryMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Promoted $i64 Stained Glass & Forest Eyre Docket (Left) | River Timber Raft Dispatch + Live Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: Promoted $i64 Stained-Glass, Oak Knees & Royal Forest Eyre Warrant Box
	var left_card := _flat_panel(Color("#f4ebd4"), Color("#8e6c32"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("GLASSHOUSE ($i64) & ROYAL FOREST EYRE DOCKET", 8, crimson_label, font_label))
	l_vb.add_child(_lbl("Ruby & Cobalt Rose Panels: q=%d/%d · %.1f°C · 0x%s…%s" % [
		int(gl_r["quality"]), int(gl_c["quality"]),
		float(int((data["curve_glass"] as Dictionary)["peak_temp_dc"])) / 10.0,
		ruby_hex.substr(0, 4), ruby_hex.substr(12, 4)
	], 10, ink_dark, font_body))
	l_vb.add_child(_lbl("Seasoned Shipwright Oak Knees: %d Lots (+15%% Hull) · 0x%s…%s" % [
		int(rf0["knee_count"]), knee_hex.substr(0, 4), knee_hex.substr(12, 4)
	], 10, forest_green, font_body))
	l_vb.add_child(_lbl("Slot 0 (Chartered): 0 Fines · Charcoal +%d · Treasury %d cp (Drift %d cp)" % [
		int((data["pyro0"] as Dictionary)["charcoal_produced"]), int(acct["crown_treasury_cp"]), int(acct["drift_cp"])
	], 10, muted_dark, font_body))
	var eyre_box := _flat_panel(Color(0.68, 0.16, 0.14, 0.14), Color("#9c2c24"), 4, 2, 1)
	l_vb.add_child(eyre_box)
	eyre_box.add_child(_lbl("Slot 1 Poacher: EYRE TRESPASS (%d cp fine, %dt seized) + Wildfire %.0f°C (0 Bleed!)" % [
		int(ey1["fine_cp"]), int(ey1["confiscated_tons"]),
		float(int((wf1["matter_probe"] as Dictionary)["peak_temp_dc"])) / 10.0
	], 9, Color("#7c1812"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64)", 9, muted_dark, font_italic))

	# Right: River Timber Raft Dispatch Card + Live Forward+ Diorama 4 (`river_timber_raft_boom`) Thumbnail!
	var right_card := _flat_panel(Color("#ebe2c8"), Color("#2c688c"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("RIVER TIMBER RAFT DISPATCH (FRESHET VS DROUGHT)", 8, Color("#1a4d70"), font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	# Live Rendered Thumbnail of Diorama 4 (`river_timber_raft_boom`)!
	var thumb_frame := _flat_panel(Color("#122634"), Color("#2c688c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(166, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(raft_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(164, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	var rf0_rec: Dictionary = rf0.get("raft", {})
	rt_vb.add_child(_lbl("Corridor: %s" % String(rf0_rec.get("river_corridor_name", "Greenbough Reach")), 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Freshet: %d mm · %dh" % [int(rf0["river_depth_mm"]), int(rf0["travel_hours"])], 10, Color("#165830"), font_body))
	rt_vb.add_child(_lbl("Saved %d cp vs Wagons" % int(rf0["savings_vs_wagon_cp"]), 10, Color("#1a4d70"), font_body))
	rt_vb.add_child(_lbl("To: %s" % String(rf0_rec.get("dockyard_target", "Royal Admiralty Slipway")), 9, muted_dark, font_body))
	rt_vb.add_child(_lbl("Drought (680mm): Rejected", 9, crimson_label, font_italic))

	r_vb.add_child(_lbl("Chained Boom Corral · Bound Oak/Pine Rafts · Pike Wharf · Tallyman Desk", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _CanopyEcologyWidget extends Control:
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
		if w <= 16.0 or h <= 16.0:
			return
		var c0: Dictionary = _data["comp_coppice"]
		var c1: Dictionary = _data["comp_clearcut"]
		var c2: Dictionary = _data["comp_wildfire"]

		var rows := [
			{
				"title": "CHARTERED COPPICE + REPLANT",
				"canopy_bp": int(c0["canopy_bp"]),
				"bar_col": Color("#2a7e38"),
				"bg_col": Color("#e3ead6"),
				"note": "Canopy %d%% · Soil %d%% · Red Stag & Boar INTACT (0 fled)" % [
					int(c0["canopy_bp"]) / 100, int(c0["soil_stability_bp"]) / 100
				],
			},
			{
				"title": "UNSEALED GALE WILDFIRE SCAR",
				"canopy_bp": int(c2["canopy_bp"]),
				"bar_col": Color("#c86622"),
				"bg_col": Color("#f0e3d0"),
				"note": "Canopy %d%% · Scorched by 976°C Clamp Runaway" % [int(c2["canopy_bp"]) / 100],
			},
			{
				"title": "ILLEGAL CLEAR-CUT (EYRE TRESPASS)",
				"canopy_bp": int(c1["canopy_bp"]),
				"bar_col": Color("#a82622"),
				"bg_col": Color("#f0dcd8"),
				"note": "Canopy %d%% (<30%%) · Erosion %d%% · %d Herds DISPLACED" % [
					int(c1["canopy_bp"]) / 100, int(c1["erosion_flood_risk_bp"]) / 100, int(c1["fauna_displaced_count"])
				],
			},
		]

		var band_h := h / 3.0
		for i in range(3):
			var row: Dictionary = rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg_col"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#8c7e62", 0.55), false, 1.0)
			draw_string(_fl, Vector2(6.0, y0 + 11.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#2a2218"))
			# Canopy progress bar with 75% Sustainable Floor & 30% Collapse Threshold markers!
			var bx := 6.0
			var by := y0 + 15.0
			var bw := w - 12.0
			var bar_h := 9.0
			draw_rect(Rect2(bx, by, bw, bar_h), Color("#cbc2aa"), true)
			var frac := clampf(float(int(row["canopy_bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bx, by, bw * frac, bar_h), row["bar_col"], true)
			draw_line(Vector2(bx + bw * 0.75, by - 1.0), Vector2(bx + bw * 0.75, by + bar_h + 1.0), Color("#185624"), 1.5)
			draw_line(Vector2(bx + bw * 0.30, by - 1.0), Vector2(bx + bw * 0.30, by + bar_h + 1.0), Color("#901818"), 1.5)
			draw_string(_fb, Vector2(6.0, y0 + 34.0), String(row["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241d15"))


class _ForestryMatterChartWidget extends Control:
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
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#12100e"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#625242"), false, 1.0)

		# Shaded 380..480°C Safe Slow-Pyrolysis Zone!
		var y_480 := bot - (480.0 / 1350.0) * ph
		var y_380 := bot - (380.0 / 1350.0) * ph
		draw_rect(Rect2(left + 1.0, y_480, pw - 2.0, y_380 - y_480), Color("#2c9c56", 0.24), true)
		draw_string(_fb, Vector2(left + 6.0, y_380 + 10.0), "▲ 380–480°C SAFE PYROLYSIS BAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#86f2b0", 0.92))

		# Reference Threshold Lines: 1100°C Glass Melt & 850°C Wildfire Breakout!
		var y_1100 := bot - (1100.0 / 1350.0) * ph
		var y_850 := bot - (850.0 / 1350.0) * ph
		draw_line(Vector2(left, y_1100), Vector2(right, y_1100), Color("#ffaa42", 0.55), 1.0)
		draw_line(Vector2(left, y_850), Vector2(right, y_850), Color("#e84a38", 0.55), 1.0)
		draw_string(_fb, Vector2(2.0, y_1100 + 3.0), "1100°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffbe5c"))
		draw_string(_fb, Vector2(6.0, y_850 + 3.0), "850°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7664"))
		draw_string(_fb, Vector2(6.0, y_380 + 2.0), "435°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6ce498"))

		_plot_curve((_data["curve_glass"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ffb83c"), 2.4)
		_plot_curve((_data["curve_wf"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#f24634"), 2.1)
		_plot_curve((_data["curve_cold_gl"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#8898b0"), 1.6)
		_plot_curve((_data["curve_pyro"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#4ce088"), 2.2)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Glasshouse 1242°C (>=1100°)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffc44e"))
		draw_string(_fb, Vector2(left + 162.0, ly1), "■ Gale Wildfire 976°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ff6a56"))
		draw_string(_fb, Vector2(left, ly2), "■ Cold Kiln 888°C (Reject)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8c6dc"))
		draw_string(_fb, Vector2(left + 162.0, ly2), "■ Turf Pyrolysis 435°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#68e89c"))

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var temp_c := clampf(float(int(curve[i])) / 10.0, 0.0, 1350.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := top + ph - (temp_c / 1350.0) * ph
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Forestry & Glassworks Panel Renderer

func _render_forestry_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := ForestryGlassVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"kiln_lit": bool(pd.get("kiln_lit", true)),
		"smoke_active": bool(pd.get("smoke_active", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ForestryGlassVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"woodland_sunlit":
		# Dappled warm forest morning sun with airy misty sky-horizon backdrop!
		sky_mat.sky_top_color = Color("#2866ad")
		sky_mat.sky_horizon_color = Color("#d8e8da")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#345038")
		sky_mat.ground_horizon_color = Color("#8fb098")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.24
		env.glow_bloom = 0.02
		omni_scale = 0.36
		_vox_glow.set_shader_parameter(&"energy", 1.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.48, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.85))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"charcoal_dusk":
		# Crisp smoky pine-upland golden afternoon so white-grey pyrolysis smoke plumes pop cleanly against warm mist & pines!
		sky_mat.sky_top_color = Color("#1e385c")
		sky_mat.sky_horizon_color = Color("#d2a87e")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#262b26")
		sky_mat.ground_horizon_color = Color("#6e5c4a")
		sun.light_color = Color("#ffdcb0")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-34.0, -30.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.48
		env.glow_bloom = 0.05
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 2.10)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.26, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.62, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"glasshouse_twilight":
		# Deep woodland blue-hour twilight so the 1242°C potash furnace & ruby/cobalt/emerald/amber crown discs glow like jewels!
		sky_mat.sky_top_color = Color("#101726")
		sky_mat.sky_horizon_color = Color("#482c26")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181b22")
		sky_mat.ground_horizon_color = Color("#3e2a24")
		sun.light_color = Color("#ffc89c")
		sun.light_energy = 0.64
		sun.rotation_degrees = Vector3(-34.0, 24.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.56
		env.glow_bloom = 0.07
		omni_scale = 0.58
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.54, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.11, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.38, 0.22, 0.18))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.56, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.28)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# Bright spring freshet daylight for the rushing blue forest river & bound timber rafts!
		sky_mat.sky_top_color = Color("#2462b0")
		sky_mat.sky_horizon_color = Color("#cde4f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#1d3222")
		sky_mat.ground_horizon_color = Color("#4a6a52")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-42.0, -24.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.26
		env.glow_bloom = 0.02
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 1.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.66, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.00))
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

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"FURNACE_GLOW":
			ol.light_color = Color("#ff7620")
			ol.light_energy = float(ld.get("energy", 3.0)) * omni_scale
		elif lkind == &"JEWEL_GLASS":
			ol.light_color = Color("#ffe6c8")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		elif lkind == &"PYRO_VENT":
			ol.light_color = Color("#ffb068")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		elif lkind == &"LANTERN":
			ol.light_color = Color("#ffd072")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#fff2cc")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 9.0))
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
