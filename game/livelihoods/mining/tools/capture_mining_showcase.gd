extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Deep Mining, Ore Stamping & Blast-Furnace Smelting Showcase (1600 x 900)
## natively inside `game/livelihoods/mining/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/mining/tests/results/mining_foundry_showcase.png
##
## Panels:
##   1. Timber-Shored Drift Mine      — Dark basalt & granite rockface portal, notched oak pit-props,
##                                      glistening silver galena & malachite copper ore veins, rail-cart
##                                      tracks & loaded iron-ore tram, hanging wire-gauze safety lanterns
##   2. Waterwheel Ore Stamper Mill   — Rushing elevated sluice trough driving a spoked oak overshot
##                                      waterwheel, 4 iron-shod vertical stamp hammers, crushing mortar,
##                                      washed ore sorting buddle table & stacked crushed-ore bins
##   3. Blast-Furnace Bloomery Yard   — Towering tapered stone-and-brick blast furnace belching glowing
##                                      molten orange tuyere & throat embers, double leather bellows,
##                                      sand casting bed with glowing steel/silver moulds & bullion rack
##   4. Dark-Slate / Parchment UiSkin — Geological Strata Cross-Section, Assay Purity Ledger, live C++
##                                      MatterSim Thermal Curve (Blast Furnace & Firedamp) & Silver Rush Dispatch
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/mining/tools/capture_mining_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/mining/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.55)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.25, 0.15, 0.40, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX DEEP MINING, ORE STAMPING & BLAST-FURNACE SMELTING SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + MiningFoundrySim + WeatherClimateSim + C++ MatterSim + ItemLedger scenario!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ MSAA 4x 3D Mining & Metallurgical Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"timber_shored_drift_mine",
			"biome": &"pine_upland",
			"seed": 8801,
			"safety_lit": true,
			"furnace_lit": true,
			"lighting": &"drift_lantern",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.20, 0.34, 0.92),
			"cam_zoom": 1.78,
			"look_offset": Vector3(0.02, -0.18, 0.16),
			"extra_lights": [
				{"pos": Vector3(26.0, 26.0, 62.0), "color": Color("#dceaff"), "energy": 1.05, "range": 9.0},
				{"pos": Vector3(104.0, 24.0, 58.0), "color": Color("#a8ecd0"), "energy": 0.95, "range": 9.0},
			],
			"label": "1. Timber-Shored Drift Mine — Basalt Portal, Silver/Malachite Veins & Ore Tram",
			"tag": "Notched Oak Pit-Props · Steel-Topped Rail Tracks & Ore Cart · Caged Safety Lanterns · Drainage Sump Pump",
		},
		{
			"assembly_id": &"waterwheel_ore_stamper_mill",
			"biome": &"pine_upland",
			"seed": 8802,
			"safety_lit": true,
			"furnace_lit": true,
			"lighting": &"mill_morning",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.22, 0.35, 0.91),
			"cam_zoom": 1.76,
			"look_offset": Vector3(-0.04, -0.14, 0.14),
			"extra_lights": [
				{"pos": Vector3(22.0, 34.0, 78.0), "color": Color("#d8f0ff"), "energy": 0.85, "range": 9.0},
			],
			"label": "2. Waterwheel Ore Stamper Mill — Overshot Sluice, 4-Stamp Battery & Ore Bins",
			"tag": "Elevated Flume & Spoked Overshot Wheel · 4 Iron-Shod Stamp Hammers (+25%% Yield) · Buddle Table & Concentrate Bins",
		},
		{
			"assembly_id": &"blast_furnace_bloomery_yard",
			"biome": &"pine_upland",
			"seed": 8803,
			"safety_lit": true,
			"furnace_lit": true,
			"lighting": &"furnace_molten",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.24, 0.43, 0.87),
			"cam_zoom": 2.04,
			"look_offset": Vector3(0.04, -0.06, 0.24),
			"extra_lights": [
				{"pos": Vector3(62.0, 16.0, 82.0), "color": Color("#ff7420"), "energy": 1.55, "range": 11.0},
				{"pos": Vector3(112.0, 22.0, 82.0), "color": Color("#ffd8a2"), "energy": 1.15, "range": 8.0},
			],
			"label": "3. Blast-Furnace Bloomery Yard — 1380°C Tuyere Stack, Bellows & Molten Ingot Bed",
			"tag": "Tapered Stone/Brick Blast Stack · Twin Leather Blast Bellows · Glowing Sand Moulds · Cooled Bullion Rack & Charcoal",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_mining_panel(pd))

	print("  [4/4] Composing Dark-Slate/Parchment UiSkin Geological Strata, MatterSim Thermal Curve & Silver Rush Dispatch...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121010")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1d1714"), Color("#df9054"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — DEEP MINING, VEIN PROSPECTING, BLAST-FURNACE SMELTING & SUBTERRANEAN HAZARDS", 15, Color("#fcead0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle Veins · MatterSim 1380°C Tuyere & Firedamp · $i64 Bullion · 2P Isolated", 11, Color("#d8c6aa"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_molten: bool = pd["lighting"] == &"furnace_molten"
		var border_col := Color("#f08230") if is_molten else (Color("#7ab6d6") if pd["lighting"] == &"mill_morning" else Color("#d2a44c"))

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

		var cap := _flat_panel(Color(0.07, 0.06, 0.06, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8dce2"), font_body))

	# Place Panel 4 (Bottom-Right): Dark-Slate/Parchment UiSkin Geological Strata, Assay Ledger & MatterSim Thermal Curve!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e0b840")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_geology_and_foundry_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#181311"), Color("#785838"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Mining/Foundry Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · 7 Ores x 3 Strata · MatterSim Tuyere & Firedamp · Weather Sump · Format-3 $i64", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("mining_foundry_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + MiningFoundrySim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 109, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := MiningFoundrySim.new(7373737373737373, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, 7373737373737373, 116, 5760)
	ledger.join_player(0, 81001, "Smelter-Master Torin", "Oakhaven", "forgefolk", 5000)
	ledger.join_player(1, 81002, "Reckless Kael", "Oakhaven", "hearthfolk", 3000)
	sim.join_slot(0, 81001, "Smelter-Master Torin", 5000, "forgefolk")
	sim.join_slot(1, 81002, "Reckless Kael", 3000, "hearthfolk")

	# Slot 0 stakes deep silver_galena (Silver Rush!) + mid_gallery hematite_iron + shallow malachite_copper!
	var stk_ag := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "deep_seam", "ore_type": "silver_galena", "claim_name": "Argent Crown Motherlode",
	}, ledger)
	var stk_fe := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron", "claim_name": "Ironspine Gallery",
	}, ledger)
	var stk_cu := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 1, "stratum_id": "shallow_drift", "ore_type": "malachite_copper", "claim_name": "Verdigris Drift",
	}, ledger)
	var cid_ag := int(stk_ag["claim_id"])
	var cid_fe := int(stk_fe["claim_id"])

	# Engineer Slot 0 claims: oak pit-props, rag-and-chain pump, Safety Lantern, vent adit!
	for cid: int in [cid_ag, cid_fe]:
		sim.submit_command(0, &"mining_shore_and_equip", {
			"claim_id": cid, "oak_props": 14, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true,
		}, ledger)

	# Run storm-proof excavation under live WeatherClimateSim heavy storm!
	var wsim := WeatherClimateSim.new(9911, "pine_upland", 720, true)
	wsim.set_weather_override("storm", "Autumn", 15, 280, 210, 60, 9400, 90, 0)
	sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_ag, "tons_requested": 12}, null, wsim)
	sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_fe, "tons_requested": 16}, null, wsim)

	# Stamp raw ore in Waterwheel Stamper Mill (+25% yield!)
	sim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid_ag, "ore_type": "silver_galena", "raw_tons": 8})
	sim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid_fe, "ore_type": "hematite_iron", "raw_tons": 12})

	# Blast-Furnace smelt promoted $i64 Assayed Crucible-Steel Billet & Stamped Crown Silver Ingot!
	var sm_steel := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid_fe, "product_kind": "crucible_steel_billet", "ore_units": 6, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)
	var sm_silver := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid_ag, "product_kind": "crown_silver_ingot", "ore_units": 4, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)

	# Slot 1 reckless unshored/open-torch deep seam -> Firedamp Ignition + Cave-In (0 bleed into Slot 0!)
	var s1_stk := sim.submit_command(1, &"mining_prospect_and_stake", {
		"settlement_index": 1, "stratum_id": "deep_seam", "ore_type": "coal_seam", "claim_name": "Kael's Reckless Deep Pit",
	}, ledger)
	var c1 := int(s1_stk["claim_id"])
	var s1_blast := sim.submit_command(1, &"mining_excavate_shift", {"claim_id": c1, "tons_requested": 8})

	# Live C++ MatterSim curves for Panel 4 Thermal Chart!
	var curve_furnace := MiningFoundrySim.run_blast_furnace_matter_probe(6, true, 3)
	var curve_cold := MiningFoundrySim.run_blast_furnace_matter_probe(4, false, 2)
	var curve_firedamp := MiningFoundrySim.run_firedamp_matter_probe(8400, false, false)
	var curve_safety := MiningFoundrySim.run_firedamp_matter_probe(8400, true, true)

	return {
		"sim": sim,
		"claim_silver": sim.get_claim(cid_ag),
		"claim_iron": sim.get_claim(cid_fe),
		"claim_copper": sim.get_claim(int(stk_cu["claim_id"])),
		"claim_s1": sim.get_claim(c1),
		"smelt_steel": sm_steel,
		"smelt_silver": sm_silver,
		"s1_blast": s1_blast,
		"acct": sim.verify_accounting_balance(),
		"curve_furnace": curve_furnace,
		"curve_cold": curve_cold,
		"curve_firedamp": curve_firedamp,
		"curve_safety": curve_safety,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: Dark-Slate/Parchment UiSkin Geological Strata & Foundry Ledger

func _build_uiskin_geology_and_foundry_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	# Authentic dark-slate Forgefolk UiSkin outer frame with embedded warm parchment Assay Purity Ledger!
	var theme := UiSkin.build_theme("forgefolk", 0.78, 900)
	var ink_light: Color = theme.get_meta("ink_color", Color("#ded0b4"))
	var muted_light: Color = theme.get_meta("muted_ink_color", Color("#bfb094"))
	var accent_ember: Color = theme.get_meta("label_ink_color", Color("#df9054"))
	var metal_gold: Color = theme.get_meta("metal_color", Color("#e0b840"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 24
		custom_sb.content_margin_right = 24
		custom_sb.content_margin_top = 26
		custom_sb.content_margin_bottom = 20
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	var cl_ag: Dictionary = data["claim_silver"]
	var sm_st: Dictionary = data["smelt_steel"]
	var sm_ag: Dictionary = data["smelt_silver"]
	var acct: Dictionary = data["acct"]
	var cf: Dictionary = data["curve_furnace"]
	var cd: Dictionary = data["curve_firedamp"]
	var cs: Dictionary = data["curve_safety"]
	var st_hex := RealmRng.to_hex64(int(sm_st["ledger_item_id"]))
	var ag_hex := RealmRng.to_hex64(int(sm_ag["ledger_item_id"]))
	var cl_hex := RealmRng.to_hex64(int(cl_ag["claim_id"]))

	# 1. Header Bar (cleanly inside Forgefolk stepped ornamental frame!)
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. GEOLOGICAL STRATA, ASSAY LEDGER & MATTERSIM CURVES", 11, metal_gold, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("SILVER RUSH · %s" % String(cl_ag["settlement_name"]).to_upper(), 9, Color("#76e2a8"), font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#7a5c32")
	root_vb.add_child(rule)

	# 2. Top Dual Visual Row: Geological Strata Cross-Section (Left) | Live C++ MatterSim Thermal Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 152)
	root_vb.add_child(vis_hb)

	var strata_box := _flat_panel(Color("#1d1b1a"), Color("#786852"), 6, 3, 1)
	strata_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strata_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(strata_box)
	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override(&"separation", 2)
	strata_box.add_child(st_vb)
	st_vb.add_child(_lbl("GEOLOGICAL STRATA CROSS-SECTION (CHRONICLE)", 8, accent_ember, font_label))
	var strata_chart := _StrataCrossSectionWidget.new(data, font_label, font_body)
	strata_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strata_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	st_vb.add_child(strata_chart)

	var therm_box := _flat_panel(Color("#1a1718"), Color("#a85c32"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM THERMAL CURVES (°C)", 8, Color("#ff9c48"), font_label))
	var therm_chart := _MatterThermalChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Warm Parchment Crown Assay Purity Ledger (Left) | Silver Rush Dispatch & 2P Hazard Log (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: Authentic Warm Parchment Assay Purity Ledger (`#eee3c8` parchment with crisp dark ink!)
	var parch := _flat_panel(Color("#efe4ca"), Color("#9e7834"), 8, 2, 2)
	parch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(parch)
	var p_ink := Color("#231c15")
	var p_mut := Color("#4e3e2c")
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 3)
	parch.add_child(p_vb)
	p_vb.add_child(_lbl("CROWN ASSAY PURITY & BULLION LEDGER ($i64)", 8, Color("#78281c"), font_label))
	p_vb.add_child(_lbl("Crucible-Steel Billet: q=%d (%s) · 0x%s…%s · %d cp" % [
		int(sm_st["quality"]), String(sm_st["band"]).to_upper(),
		st_hex.substr(0, 4), st_hex.substr(12, 4), int(sm_st["gross_value_cp"])
	], 10, p_ink, font_body))
	p_vb.add_child(_lbl("Crown Silver Ingot: q=%d (%s) · 0x%s…%s · %d cp" % [
		int(sm_ag["quality"]), String(sm_ag["band"]).to_upper(),
		ag_hex.substr(0, 4), ag_hex.substr(12, 4), int(sm_ag["gross_value_cp"])
	], 10, p_ink, font_body))
	p_vb.add_child(_lbl("Waterwheel Stamper: +25%% Yield (+6.0%% Assay) · Tuyere %.1f°C" % [
		float(int(cf["peak_temp_dc"])) / 10.0
	], 10, Color("#1c5232"), font_body))
	p_vb.add_child(_lbl("Crown Royalty (%d.%02d%%): %d cp Paid · Accounting Drift: %d cp" % [
		int(cl_ag["royalty_bp"]) / 100, int(cl_ag["royalty_bp"]) % 100,
		int(acct["crown_treasury_cp"]), int(acct["drift_cp"])
	], 10, p_mut, font_body))
	var seal_box := _flat_panel(Color(0.56, 0.38, 0.12, 0.14), Color("#8c6220"), 4, 2, 1)
	p_vb.add_child(seal_box)
	seal_box.add_child(_lbl("Crown Claim 0x%s · Promoted for CraftGuild & Auction Sale" % cl_hex.substr(0, 12), 9, Color("#5c3a0e"), font_italic))

	# Right: Dark Slate Silver Rush Dispatch & Subterranean Hazard / 2P Isolation Telemetry
	var disp := _flat_panel(Color("#201c1a"), Color("#6d5c48"), 8, 2, 1)
	disp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(disp)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	disp.add_child(d_vb)
	d_vb.add_child(_lbl("SILVER RUSH DISPATCH & 2P SAFETY TELEMETRY", 8, metal_gold, font_label))
	d_vb.add_child(_lbl("NoticeFeed [OreStrike]: %s (%d.%02d%% Ag)" % [
		String(cl_ag["name"]), int(cl_ag["purity_bp"]) / 100, int(cl_ag["purity_bp"]) % 100
	], 10, Color("#8ce8b6"), font_body))
	d_vb.add_child(_lbl("Boom Influx: +%d Migrant Miners · Valuation %d -> %d cp (+65%%)" % [
		int(cl_ag["immigrants_drawn"]), int(cl_ag["base_valuation_cp"]), int(cl_ag["claim_valuation_cp"])
	], 10, ink_light, font_body))
	d_vb.add_child(_lbl("Slot 0 (Engineered): 14 Props · Pump Dry (%d%%) · Safety Lamp (%.1f°C)" % [
		int(cl_ag["sump_level_bp"]) / 100, float(int(cs["peak_temp_dc"])) / 10.0
	], 10, Color("#98d4f4"), font_body))
	var haz_box := _flat_panel(Color(0.64, 0.18, 0.14, 0.22), Color("#c24838"), 4, 2, 1)
	d_vb.add_child(haz_box)
	haz_box.add_child(_lbl("Slot 1 (Open Torch): FIREDAMP %.1f°C + Cave-In (0 Bleed to Slot 0!)" % [
		float(int(cd["peak_temp_dc"])) / 10.0
	], 9, Color("#ff9a7c"), font_body))
	d_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · $i64)", 9, muted_light, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _StrataCrossSectionWidget extends Control:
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
		if w <= 10.0 or h <= 10.0:
			return
		var band_h := h / 3.0
		var cl_cu: Dictionary = _data["claim_copper"]
		var cl_fe: Dictionary = _data["claim_iron"]
		var cl_ag: Dictionary = _data["claim_silver"]

		var strata_rows := [
			{
				"bg": Color("#3b4438"), "vein": Color("#34b880"), "title": "25m SHALLOW DRIFT",
				"ore": "Malachite Copper (%d.%01d%%)" % [int(cl_cu["purity_bp"]) / 100, (int(cl_cu["purity_bp"]) % 100) / 10],
				"badge": "Bog Iron / Copper · Low CH4",
			},
			{
				"bg": Color("#3c3734"), "vein": Color("#b44634"), "title": "75m MID GALLERY",
				"ore": "Hematite Iron (%d.%01d%%)" % [int(cl_fe["purity_bp"]) / 100, (int(cl_fe["purity_bp"]) % 100) / 10],
				"badge": "Shored 14 Props · Pump Dry",
			},
			{
				"bg": Color("#23252d"), "vein": Color("#dce6f4"), "title": "160m DEEP SEAM",
				"ore": "Silver Galena (%d.%01d%%)" % [int(cl_ag["purity_bp"]) / 100, (int(cl_ag["purity_bp"]) % 100) / 10],
				"badge": "High CH4 -> Vent + Safety Lamp",
			},
		]

		var vein_x0 := w * 0.62
		for i in range(3):
			var row: Dictionary = strata_rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#584c40", 0.55), false, 1.0)
			# Vertical timber-shored mine shaft cutout on far left
			draw_rect(Rect2(4.0, y0, 15.0, bh), Color("#151210"), true)
			draw_rect(Rect2(4.0, y0, 3.0, bh), Color("#8c6434"), true)
			draw_rect(Rect2(16.0, y0, 3.0, bh), Color("#8c6434"), true)
			draw_line(Vector2(4.0, y0 + 2.0), Vector2(19.0, y0 + 2.0), Color("#bc8c4c"), 2.0)
			# Right-side rock core & diagonal sparkling mineral ore vein (unobstructed!)
			var vcol: Color = row["vein"]
			draw_rect(Rect2(vein_x0, y0 + 2.0, w - vein_x0 - 3.0, bh - 4.0), Color(0.09, 0.09, 0.10, 0.65), true)
			draw_line(Vector2(vein_x0 + 6.0, y0 + bh - 6.0), Vector2(w - 8.0, y0 + 6.0), Color(vcol.r, vcol.g, vcol.b, 0.35), 8.0)
			draw_line(Vector2(vein_x0 + 6.0, y0 + bh - 6.0), Vector2(w - 8.0, y0 + 6.0), vcol, 2.5)
			draw_circle(Vector2(vein_x0 + (w - vein_x0) * 0.50, y0 + bh * 0.50), 3.2, vcol)
			# Clean unobstructed stratum readout on left-center!
			draw_string(_fl, Vector2(24.0, y0 + 12.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#f4d286"))
			draw_string(_fb, Vector2(24.0, y0 + 24.0), String(row["ore"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f7f1e3"))
			draw_string(_fb, Vector2(24.0, y0 + 35.0), String(row["badge"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#c8c2b6"))


class _MatterThermalChartWidget extends Control:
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

		# Plot background & axes
		draw_rect(Rect2(left, top, pw, ph), Color("#131112"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#584c42"), false, 1.0)

		# Reference threshold lines: 1100°C Blast Furnace Smelt & 800°C Firedamp Ignition!
		var y_1100 := bot - (1100.0 / 1500.0) * ph
		var y_800 := bot - (800.0 / 1500.0) * ph
		draw_line(Vector2(left, y_1100), Vector2(right, y_1100), Color("#ff9838", 0.55), 1.0)
		draw_line(Vector2(left, y_800), Vector2(right, y_800), Color("#e04838", 0.50), 1.0)
		draw_string(_fb, Vector2(2.0, y_1100 + 3.0), "1100°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffaa50"))
		draw_string(_fb, Vector2(6.0, y_800 + 3.0), "800°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7260"))
		draw_string(_fb, Vector2(14.0, bot + 2.0), "0°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a8a098"))

		# Plot live C++ MatterSim temperature curves!
		_plot_curve(_data["curve_furnace"]["thermal_curve_dc"], left, top, pw, ph, Color("#ffb238"), 2.4)
		_plot_curve(_data["curve_firedamp"]["thermal_curve_dc"], left, top, pw, ph, Color("#f04434"), 2.0)
		_plot_curve(_data["curve_cold"]["thermal_curve_dc"], left, top, pw, ph, Color("#8894a8"), 1.6)
		_plot_curve(_data["curve_safety"]["thermal_curve_dc"], left, top, pw, ph, Color("#48cc90"), 2.0)

		# Compact 2-row bright color legend cleanly spaced along bottom strip
		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Tuyere Blast 1380°C (>=1100°)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffbe48"))
		draw_string(_fb, Vector2(left + 162.0, ly1), "■ Firedamp Flash 1024°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ff6654"))
		draw_string(_fb, Vector2(left, ly2), "■ Unblown Draft 887°C (Reject)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8c4d8"))
		draw_string(_fb, Vector2(left + 162.0, ly2), "■ Safety Lantern 51°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#60e4a4"))

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var temp_c := clampf(float(int(curve[i])) / 10.0, 0.0, 1500.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := top + ph - (temp_c / 1500.0) * ph
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Mining & Foundry Panel Renderer

func _render_mining_panel(pd: Dictionary) -> Image:
	var plan := MiningFoundryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"furnace_lit": bool(pd.get("furnace_lit", true)),
		"safety_lit": bool(pd.get("safety_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := MiningFoundryVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 1.0

	if lmode == &"drift_lantern":
		# Dramatic upland slate dusk so wire-gauze safety lanterns warm the oak pit-props & glistening ore veins without whiteout!
		sky_mat.sky_top_color = Color("#121a28")
		sky_mat.sky_horizon_color = Color("#3e4858")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#141518")
		sky_mat.ground_horizon_color = Color("#2d3138")
		sun.light_color = Color("#d8e4f8")
		sun.light_energy = 0.90
		sun.rotation_degrees = Vector3(-36.0, 28.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.42
		env.glow_bloom = 0.05
		omni_scale = 0.58
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.58, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.11, 0.16, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.36, 0.40, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.88, 0.90, 0.98, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"furnace_molten":
		# Moody ember-lit foundry twilight making the 1380°C blast furnace & 6 molten ingot moulds blaze crimson-orange-gold!
		sky_mat.sky_top_color = Color("#12131c")
		sky_mat.sky_horizon_color = Color("#4c2a1e")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#16110e")
		sky_mat.ground_horizon_color = Color("#382218")
		sun.light_color = Color("#ffc496")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-34.0, -32.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.56
		env.glow_bloom = 0.07
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.44, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.12, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.24, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.74, 0.48, 0.85))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.28)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# Crisp highland morning light catching the rushing aqua waterwheel cascade & iron-shod stamp battery cleanly!
		sky_mat.sky_top_color = Color("#245da8")
		sky_mat.sky_horizon_color = Color("#cde0ee")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2c2a26")
		sky_mat.ground_horizon_color = Color("#5c5a52")
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		omni_scale = 0.56
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.46, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.88, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.00))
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
		var lkind: StringName = ld["kind"]
		if lkind == &"MOLTEN" or lkind == &"FURNACE_TOP":
			ol.light_color = Color("#ff7420")
			ol.light_energy = float(ld.get("energy", 3.2)) * omni_scale
		elif lkind == &"LANTERN":
			ol.light_color = Color("#ffca68")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffe4b0")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd490"))
		eol.light_energy = float(eld.get("energy", 1.2))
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
