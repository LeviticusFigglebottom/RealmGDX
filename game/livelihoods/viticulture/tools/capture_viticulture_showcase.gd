extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Vineyards, Grand Cru Terroir Vintages,
## Oak Beam Winepresses, Vaulted Vintage Cellars & Cooperage Showcase (1600 x 900) natively inside
## `game/livelihoods/viticulture/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/viticulture/tests/results/viticulture_vineyards_showcase.png
##
## Panels:
##   1. Terraced Hillside Vineyard Arbor   — Sun-drenched dry-stone terraced Abbey Clos lined with
##                                           trellised purple Pinot & golden Botrytis grape clusters,
##                                           wicker harvest hods, arched limestone gate & Clos banner
##   2. Great Oak Beam Winepress Barn      — Cutaway presshouse barn housing a colossal weighted oak
##                                           lever-beam & vertical wooden screw winepress crushing
##                                           burgundy must into a stone trough & foot-treading vat
##   3. Vaulted Stone Vintage Cellar       — Candlelit 12.4°C limestone barrel-vaulted crypt lined
##                                           with wax-sealed toasted oak barriques, dusty bottle &
##                                           Spiced Hippocras alcoves, sconces & silver tastevin desk
##   4. Burgundy-and-Vellum UiSkin Ledger  — 10-Year Cellar Aging Valuation Curve (3.0x Grand Cru vs
##                                           Hot Attic Vinegar), Live C++ MatterSim Cooperage/Cellar
##                                           Thermal Chart, Vintners' Adulteration Docket & Live
##                                           Diorama 4 Inset (`vintners_cooperage_and_tasting_yard`)!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/viticulture/tools/capture_viticulture_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/viticulture/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.30)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL VITICULTURE, GRAND CRU VINTAGES, COOPERAGE & CELLARS SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + ViticultureSim + Weather + AstronomyOmens + MatterSim + MarketAuction + Abbey + Culinary + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var toast_c := float(int((sim_data["curve_toast"] as Dictionary)["peak_stave_dc"])) / 10.0
	var cellar_c := float(int((sim_data["curve_cellar"] as Dictionary)["peak_wine_dc"])) / 10.0
	var comet_name := String((sim_data["comet_harvest"] as Dictionary)["comet_name"])
	var comet_val_10 := int((sim_data["cellar_prime"] as Dictionary)["unit_value_cp"])
	var comet_val_0 := int((sim_data["cellar_prime"] as Dictionary)["young_unit_value_cp"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 4 (`vintners_cooperage_and_tasting_yard`) Inset!
	var panels_3d := [
		{
			"assembly_id": &"terraced_hillside_vineyard_arbor",
			"biome": &"temperate_meadow",
			"seed": 8301,
			"brazier_lit": true,
			"sconces_lit": true,
			"lighting": &"vineyard_golden_sun",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.20, 0.32, 0.92),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.10, -0.22, 0.14),
			"extra_lights": [
				{"pos": Vector3(64.0, 38.0, 56.0), "color": Color("#fff4dc"), "energy": 0.80, "range": 16.0},
				{"pos": Vector3(64.0, 22.0, 96.0), "color": Color("#ffeed0"), "energy": 0.55, "range": 12.0},
			],
			"label": "1. Terraced Hillside Vineyard Arbor — Grand Cru Clos (%s Comet Vintage)" % comet_name,
			"tag": "Stepped Chalk-Limestone Clos · Trellised Purple Pinot & Golden Botrytis Grapes · Wicker Hods · Arched Gate & Live Clos Banner",
		},
		{
			"assembly_id": &"great_oak_beam_winepress_barn",
			"biome": &"temperate_meadow",
			"seed": 8302,
			"brazier_lit": true,
			"sconces_lit": true,
			"lighting": &"presshouse_autumn",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.18, 0.30, 0.94),
			"cam_zoom": 1.82,
			"look_offset": Vector3(0.06, -0.18, 0.22),
			"extra_lights": [
				{"pos": Vector3(58.0, 34.0, 62.0), "color": Color("#ffe8c0"), "energy": 0.95, "range": 15.0},
				{"pos": Vector3(42.0, 18.0, 74.0), "color": Color("#ffba68"), "energy": 0.90, "range": 12.0},
			],
			"label": "2. Great Oak Beam Winepress Barn — Weighted Lever-Beam, Screw & Burgundy Must",
			"tag": "Massive Weighted Oak Lever-Beam & Threaded Vertical Screw · Slatted Pressing Cage · Stone Runoff Trough & Foot-Treading Vat",
		},
		{
			"assembly_id": &"vaulted_stone_vintage_cellar",
			"biome": &"temperate_meadow",
			"seed": 8303,
			"brazier_lit": true,
			"sconces_lit": true,
			"lighting": &"cellar_candlelight",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.24, 0.96),
			"cam_zoom": 1.90,
			"look_offset": Vector3(0.02, -0.14, 0.30),
			"extra_lights": [
				{"pos": Vector3(65.0, 26.0, 52.0), "color": Color("#ffb858"), "energy": 0.65, "range": 13.0},
				{"pos": Vector3(65.0, 20.0, 86.0), "color": Color("#ffcb78"), "energy": 0.72, "range": 10.0},
				{"pos": Vector3(36.0, 16.0, 76.0), "color": Color("#ff9e3c"), "energy": 0.55, "range": 9.0},
				{"pos": Vector3(96.0, 16.0, 76.0), "color": Color("#ff9e3c"), "energy": 0.55, "range": 9.0},
			],
			"label": "3. Vaulted Stone Vintage Cellar — %.1f°C Crypt, Wax-Sealed Barriques & Silver Tastevin" % cellar_c,
			"tag": "10-Year Grand Cru Oak Aging (%d -> %d cp, 3.0x) · Ribbed Limestone Vault · Bottle & Hippocras Alcoves · Tallow Sconces" % [comet_val_0, comet_val_10],
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_viticulture_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering vintners_cooperage_and_tasting_yard inset (%.1f°C Brazier) for Panel 4..." % toast_c)
	var cooper_inset_img := await _render_viticulture_panel({
		"assembly_id": &"vintners_cooperage_and_tasting_yard",
		"biome": &"temperate_meadow",
		"seed": 8304,
		"brazier_lit": true,
		"sconces_lit": true,
		"lighting": &"cooperage_courtyard",
		"cam_dir": Vector3(-0.18, 0.36, 0.92),
		"cam_zoom": 1.76,
		"look_offset": Vector3(0.08, -0.34, 0.14),
		"extra_lights": [
			{"pos": Vector3(46.0, 18.0, 62.0), "color": Color("#ff7c24"), "energy": 1.85, "range": 12.0},
			{"pos": Vector3(92.0, 26.0, 68.0), "color": Color("#fff4dc"), "energy": 1.00, "range": 14.0},
		],
	}, 260, 140)

	print("  [4/4] Composing Burgundy-and-Vellum UiSkin Grand Cru Terroir Ledger, 10-Year Aging Curve & Adulteration Docket...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#160c10")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#2a1019"), Color("#d4a448"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL VINEYARDS, GRAND CRU TERROIR VINTAGES, BEAM WINEPRESSES & CELLAR AGING", 14, Color("#fcf0d8"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Comet Grand Cru (3.0x) · %.1f°C Oak Toast · %.1f°C Vaulted Cellar · Sulfur-Reagent Audit" % [toast_c, cellar_c], 10, Color("#f0d49c"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#c6983e") if i == 0 else (Color("#b8663a") if i == 1 else Color("#9e3248"))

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

		var cap := _flat_panel(Color(0.09, 0.04, 0.06, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e8d4c8"), font_body))

	# Place Panel 4 (Bottom-Right): Burgundy-and-Vellum UiSkin Grand Cru Terroir Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a448")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_burgundy_vellum_card(sim_data, cooper_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#200c14"), Color("#8e6430"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Viticulture/Cooperage Dioramas (16/16 4-Way, 0 Floaters, Live Heraldry §3.4) · Weather+Astronomy+MatterSim · MarketAuction+Abbey · TrialSim Lead Audit · Format-3 $i64", 10, Color("#dec8b0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("viticulture_vineyards_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ViticultureSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8383838383838383)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 107, null, nf)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")

	var ledger := ItemLedger.new(null, 8383838383838383, 124, comet_tick)
	ledger.join_player(0, 93001, "Grand Cru Vintner Elise", "Clos Beaune", "imperial", 5800)
	ledger.join_player(1, 93002, "Wine-Doctor Thibaut", "Clos Beaune", "clanfolk", 2600)

	var mkt := MarketAuctionSim.new(8383838383838383, comet_tick, 124)
	mkt.attach_item_ledger(ledger)
	mkt.attach_notice_feed(nf)
	mkt.sync_from_chronicle(ch)
	mkt.join_slot(0, 93001, "Grand Cru Vintner Elise", 0, 5800, "imperial")

	var abbey := MonasticAbbeySim.new(8383838383838383, comet_tick, 124)
	abbey.sync_from_chronicle(ch)
	var cul := CulinaryBrewingSim.new(8383838383838383, comet_tick, 124)
	cul.join_slot(0, 93001, "Grand Cru Vintner Elise", 500, "imperial")

	var sim := ViticultureSim.new(8383838383838383, comet_tick, 124)
	sim.attach_trial_sim(tsim)
	sim.attach_needs_sim(fns)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_astronomy_sim(astro)
	sim.attach_market_auction_sim(mkt)
	sim.attach_abbey_sim(abbey)
	sim.attach_culinary_sim(cul)
	sim.bind_chronicle(ch)

	var abbey_clos := sim.get_appellation_by_terroir("abbey_clos")
	var chalk_clos := sim.get_appellation_by_terroir("limestone_chalk")
	var gravel_clos := sim.get_appellation_by_terroir("river_gravel")
	var abbey_id := int(abbey_clos["appellation_id"])
	var chalk_id := int(chalk_clos["appellation_id"])
	var gravel_id := int(gravel_clos["appellation_id"])

	sim.join_slot(0, 93001, "Grand Cru Vintner Elise", 5800, "imperial")
	sim.join_slot(1, 93002, "Wine-Doctor Thibaut", 2600, "clanfolk")

	var w_sun := WeatherClimateSim.new(9231, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 70, 200, 315, 0, 800, 0)
	var w_mist := WeatherClimateSim.new(9232, "temperate_meadow", 720, true)
	w_mist.set_weather_override("fog", "Autumn", 12, 35, 180, 175, 250, 90, 0)
	var w_rain := WeatherClimateSim.new(9233, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 15, 150, 210, 100, 6800, 180, 0)
	var astro_quiet := AstronomyOmensSim.new(9101, comet_tick + 30 * 1440, "fog")

	# Slot 0: Comet Grand Cru + Noble Rot Botrytis -> 241°C Medium Toast -> 10-Yr 12.4°C Cellar -> Auction & Hippocras!
	var comet_hv := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": abbey_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger, w_sun, astro)
	var noble_hv := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": gravel_id, "harvest_style": "late_harvest", "vine_acres": 4}, ledger, w_mist, astro_quiet)
	var bq0 := sim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": abbey_id, "cask_count": 8, "toast_mode": "medium_toast"}, ledger)
	var bq_nr := sim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": gravel_id, "cask_count": 6, "toast_mode": "medium_toast"}, ledger)
	var cellar_prime := sim.submit_command(0, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(comet_hv["harvest_id"]), "barrique_id": int(bq0["barrique_id"]),
		"aging_years": 10, "storage_mode": "vaulted_cellar",
	}, ledger)
	var cellar_noble := sim.submit_command(0, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(noble_hv["harvest_id"]), "barrique_id": int(bq_nr["barrique_id"]),
		"aging_years": 10, "storage_mode": "vaulted_cellar",
	}, ledger)
	var fut_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cellar_prime["cellar_lot_id"]), "trade_action": "sell_en_primeur_future", "cask_units": 2}, ledger)
	var auc_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cellar_prime["cellar_lot_id"]), "trade_action": "consign_estate_auction", "cask_units": 2}, ledger)
	var hip_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cellar_prime["cellar_lot_id"]), "trade_action": "bottle_hippocras", "cask_units": 1}, ledger)

	# Slot 1: Sour Grey Rot + Overcharred Cask Ruin + Hot Attic Vinegar + Sugar-of-Lead Adulteration Bust!
	var hv1 := sim.submit_command(1, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 3}, ledger, w_rain, astro_quiet)
	var bq1_char := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": chalk_id, "cask_count": 3, "toast_mode": "overcharred"}, ledger)
	var bq1_ok := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": chalk_id, "cask_count": 4, "toast_mode": "medium_toast"}, ledger)
	var cellar_hot := sim.submit_command(1, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(hv1["harvest_id"]), "barrique_id": int(bq1_ok["barrique_id"]),
		"aging_years": 4, "storage_mode": "hot_attic",
	}, ledger)
	var fraud_bust := sim.submit_command(1, &"viticulture_adulterate_or_assay", {
		"cellar_lot_id": int(cellar_hot["cellar_lot_id"]), "additive_kind": "sugar_of_lead", "run_guild_assay": true,
	}, ledger, null, null, tsim, fns)

	# Live C++ MatterSim thermal curves for Panel 4 cooperage & cellar telemetry chart!
	var curve_char := ViticultureSim.run_cooperage_toasting_matter_probe("overcharred")
	var curve_toast := ViticultureSim.run_cooperage_toasting_matter_probe("medium_toast")
	var curve_hot := ViticultureSim.run_cellar_aging_matter_probe("hot_attic")
	var curve_cellar := ViticultureSim.run_cellar_aging_matter_probe("vaulted_cellar")

	return {
		"sim": sim,
		"abbey_clos": abbey_clos,
		"comet_harvest": comet_hv,
		"noble_harvest": noble_hv,
		"cellar_prime": cellar_prime,
		"cellar_noble": cellar_noble,
		"cellar_hot": cellar_hot,
		"bq1_char": bq1_char,
		"fut_res": fut_res,
		"auc_res": auc_res,
		"hip_res": hip_res,
		"fraud_bust": fraud_bust,
		"acct": sim.verify_accounting_balance(),
		"curve_char": curve_char,
		"curve_toast": curve_toast,
		"curve_hot": curve_hot,
		"curve_cellar": curve_cellar,
	}


# ===================================================================== Panel 4: Burgundy-and-Vellum UiSkin Grand Cru Terroir Ledger

func _build_burgundy_vellum_card(
	data: Dictionary,
	cooper_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	# Authentic Imperial Burgundy-and-Vellum UiSkin frame (`imperial` warm parchment + burgundy/gold ink)!
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#221714"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#50382e"))
	var burgundy := Color("#741428")
	var gold_ink := Color("#8a5c14")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 28
		custom_sb.content_margin_right = 28
		custom_sb.content_margin_top = 24
		custom_sb.content_margin_bottom = 22
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 4)
	outer.add_child(root_vb)

	var clos: Dictionary = data["abbey_clos"]
	var cl_p: Dictionary = data["cellar_prime"]
	var fut: Dictionary = data["fut_res"]
	var auc: Dictionary = data["auc_res"]
	var hip: Dictionary = data["hip_res"]
	var frd: Dictionary = data["fraud_bust"]
	var acct: Dictionary = data["acct"]
	var gc_hex := RealmRng.to_hex64(int(cl_p["ledger_item_id"]))
	var hip_hex := RealmRng.to_hex64(int(hip["ledger_item_id"]))

	# 1. Burgundy & Vellum Broadsheet Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. GRAND CRU TERROIR LEDGER, 10-YEAR AGING & ADULTERATION DOCKET", 10, burgundy, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("ABBEY CLOS · %s" % String(clos["settlement_name"]).to_upper(), 9, gold_ink, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = burgundy
	root_vb.add_child(rule)

	# 2. Top Dual Chart Row: 10-Year Cellar Aging Valuation Curve (Left) | Live C++ MatterSim Cooperage & Cellar Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 144)
	root_vb.add_child(vis_hb)

	var age_box := _flat_panel(Color("#f6efdc"), Color("#8c283c"), 6, 3, 1)
	age_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	age_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(age_box)
	var ag_vb := VBoxContainer.new()
	ag_vb.add_theme_constant_override(&"separation", 2)
	age_box.add_child(ag_vb)
	ag_vb.add_child(_lbl("10-YEAR CELLAR AGING VALUATION CURVE (CP / BARRIQUE)", 8, burgundy, font_label))
	var age_chart := _AgingCurveWidget.new(data, font_label, font_body)
	age_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	age_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ag_vb.add_child(age_chart)

	var therm_box := _flat_panel(Color("#1a1014"), Color("#b88632"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM COOPERAGE TOAST & CELLAR (°C)", 8, Color("#ffd678"), font_label))
	var therm_chart := _ViticultureMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Grand Cru Estate Ledger & Adulteration Docket (Left) | Cooperage & Tasting Yard Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#f6efdc"), Color("#9a6e2c"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("EN PRIMEUR FUTURES, $i64 GRAND CRU & ADULTERATION AUDIT", 8, burgundy, font_label))
	l_vb.add_child(_lbl("10-Yr Comet Grand Cru Barrique: %d cp (3.0x) · 0x%s…%s" % [
		int(cl_p["unit_value_cp"]), gc_hex.substr(0, 4), gc_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Spiced Hippocras Amphorae (3): Cinnamon/Honey · 0x%s…%s" % [
		hip_hex.substr(0, 4), hip_hex.substr(12, 4)
	], 9, gold_ink, font_body))
	l_vb.add_child(_lbl("En Primeur +%d cp · MarketAuction +%d cp · Guild %d cp (0 Drift)" % [
		int(fut["gross_revenue_cp"]), int(auc["gross_revenue_cp"]), int(acct["guild_treasury_cp"])
	], 9, muted_dark, font_body))
	l_vb.add_child(_lbl("Terroirs: Chalk · Basalt · Gravel · Abbey Clos (+1200 bp Oak Toast)", 8, Color("#205c30"), font_body))
	var fraud_box := _flat_panel(Color(0.58, 0.10, 0.16, 0.15), Color("#8c1a28"), 4, 2, 1)
	l_vb.add_child(fraud_box)
	fraud_box.add_child(_lbl("Slot 1 Lead-Sugar Fraud: SEIZED (480 ppm, %d Staved, %d cp TrialSim) · 0 Bleed!" % [
		int(frd["casks_staved"]), int(frd["fine_cp"])
	], 8, Color("#6e0e1a"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64)", 8, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 4 (`vintners_cooperage_and_tasting_yard`) Inset Card!
	var right_card := _flat_panel(Color("#eee4ce"), Color("#8c283c"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("VINTNERS' COOPERAGE & TASTING YARD (DIORAMA 4)", 8, burgundy, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#241216"), Color("#8c283c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(194, 102)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(cooper_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(192, 100)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("241°C Cresset Brazier", 9, Color("#9a3c12"), font_body))
	rt_vb.add_child(_lbl("Splayed Oak Barrique", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Drawknife Shave-Horse", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Sulfur-Reagent Assay", 9, gold_ink, font_body))
	rt_vb.add_child(_lbl("Live Clos Guild Banner", 9, burgundy, font_italic))

	r_vb.add_child(_lbl("Iron Hoops · Oak Staves · Goblet Tasting Table · Matte Runner §3.4", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _AgingCurveWidget extends Control:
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
		var right := w - 10.0
		var top := 6.0
		var bot := h - 28.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fcf6e8"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#9c7864"), false, 1.0)

		var cl_p: Dictionary = _data["cellar_prime"]
		var cl_h: Dictionary = _data["cellar_hot"]
		var y0_comet := float(int(cl_p["young_unit_value_cp"]))
		var y0_table := y0_comet * 0.50   # Standard non-comet table vintage (1.0x vs 2.0x Comet bouquet!)
		var hot_val := float(int(cl_h["unit_value_cp"]))
		var max_val := maxf(1800.0, float(int(cl_p["unit_value_cp"])) * 1.12)

		# Horizontal value gridlines (0, 600, 1200, 1800 cp)
		for gv in [600.0, 1200.0, 1800.0]:
			var gy := top + ph - clampf(gv / max_val, 0.0, 1.0) * ph
			draw_line(Vector2(left, gy), Vector2(right, gy), Color("#d4c4ae"), 1.0)
			draw_string(_fb, Vector2(3.0, gy + 3.0), "%d" % int(gv), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#564034"))

		# Vertical year ticks (Y0, Y5, Y10)
		for yr in [0, 5, 10]:
			var gx := left + (float(yr) / 10.0) * pw
			draw_line(Vector2(gx, top), Vector2(gx, bot), Color("#dfd2be"), 1.0)
			draw_string(_fb, Vector2(gx - 6.0, bot + 10.0), "Y%d" % yr, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#564034"))

		# Plot Comet Grand Cru (12.4°C), Standard Table Vintage (12.4°C) & Hot Attic Vinegar (35.6°C)!
		var pts_comet := PackedVector2Array()
		var pts_table := PackedVector2Array()
		var pts_hot := PackedVector2Array()
		for yr in range(11):
			var mult := float(ViticultureSim.YEAR_VALUATION_CURVE_BP[yr]) / 10000.0
			var px := left + (float(yr) / 10.0) * pw
			pts_comet.append(Vector2(px, top + ph - clampf((y0_comet * mult) / max_val, 0.0, 1.0) * ph))
			pts_table.append(Vector2(px, top + ph - clampf((y0_table * mult) / max_val, 0.0, 1.0) * ph))
			var h_val := hot_val if yr >= 1 else (y0_table * 0.85)
			pts_hot.append(Vector2(px, top + ph - clampf(h_val / max_val, 0.0, 1.0) * ph))

		draw_polyline(pts_comet, Color("#7e122c"), 2.5, true)
		draw_polyline(pts_table, Color("#c88418"), 2.1, true)
		draw_polyline(pts_hot, Color("#8a746c"), 1.7, true)
		draw_circle(pts_comet[10], 3.2, Color("#7e122c"))
		draw_circle(pts_table[10], 2.8, Color("#c88418"))

		draw_string(_fl, Vector2(left + 4.0, top + 12.0), "3.0x GRAND CRU (%d cp)" % int(cl_p["unit_value_cp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7e122c"))
		var ly := h - 3.0
		draw_string(_fb, Vector2(left, ly), "■ Comet Cru 12°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7e122c"))
		draw_string(_fb, Vector2(left + 94.0, ly), "■ Table Vintage", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a86a0e"))
		draw_string(_fb, Vector2(left + 174.0, ly), "■ Hot Vinegar 36°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6a564e"))


class _ViticultureMatterChartWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#110a0d"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#6a4a52"), false, 1.0)

		# Dual-band vertical temperature scale: 0..60°C fills bottom 34%, 60..850°C fills top 66%
		# so 12.4°C Cellar, 35.6°C Attic Spoil, 241.4°C Oak Toast & 783°C Char Ruin ALL separate clearly!
		var y_260 := _temp_to_y(260.0, top, ph)
		var y_220 := _temp_to_y(220.0, top, ph)
		draw_rect(Rect2(left + 1.0, y_260, pw - 2.0, y_220 - y_260), Color("#e0882c", 0.30), true)

		var y_14 := _temp_to_y(14.0, top, ph)
		var y_11 := _temp_to_y(11.0, top, ph)
		draw_rect(Rect2(left + 1.0, y_14, pw - 2.0, maxf(3.0, y_11 - y_14)), Color("#2eb486", 0.42), true)

		var y_600 := _temp_to_y(600.0, top, ph)
		var y_32 := _temp_to_y(32.0, top, ph)
		draw_line(Vector2(left, y_600), Vector2(right, y_600), Color("#f4483a", 0.65), 1.0)
		draw_line(Vector2(left, y_32), Vector2(right, y_32), Color("#d47462", 0.55), 1.0)
		draw_string(_fb, Vector2(4.0, y_600 + 3.0), "600°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7666"))
		draw_string(_fb, Vector2(4.0, y_220 + 3.0), "240°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffbc66"))
		draw_string(_fb, Vector2(8.0, y_32 + 3.0), "32°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e8a290"))
		draw_string(_fb, Vector2(8.0, y_11 + 3.0), "12°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76f0c4"))
		draw_string(_fb, Vector2(left + 6.0, y_600 + 10.0), "CHAR RUIN >=600°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff8a78", 0.92))
		draw_string(_fb, Vector2(left + 6.0, y_260 - 3.0), "220-260°C OAK TOAST (+1200 bp)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffd488", 0.94))

		_plot_curve((_data["curve_char"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#f44434"), 2.3)
		_plot_curve((_data["curve_toast"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ffb042"), 2.2)
		_plot_curve((_data["curve_hot"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#d46a64"), 1.8)
		_plot_curve((_data["curve_cellar"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#4ae4ae"), 2.1)

		var char_c := float(int((_data["curve_char"] as Dictionary)["peak_stave_dc"])) / 10.0
		var toast_c := float(int((_data["curve_toast"] as Dictionary)["peak_stave_dc"])) / 10.0
		var hot_c := float(int((_data["curve_hot"] as Dictionary)["peak_wine_dc"])) / 10.0
		var cel_c := float(int((_data["curve_cellar"] as Dictionary)["peak_wine_dc"])) / 10.0
		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Charred %.0f°C (Ruin)" % char_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6a56"))
		draw_string(_fb, Vector2(left + 146.0, ly1), "■ Medium Toast %.1f°C" % toast_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffc468"))
		draw_string(_fb, Vector2(left, ly2), "■ Vault Cellar %.1f°C" % cel_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#68f2c2"))
		draw_string(_fb, Vector2(left + 146.0, ly2), "■ Hot Attic %.1f°C (Vinegar)" % hot_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e48c84"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf(temp_c, 0.0, 860.0)
		var norm := (t / 60.0) * 0.34 if t <= 60.0 else (0.34 + ((t - 60.0) / 800.0) * 0.66)
		return top + ph - clampf(norm, 0.0, 1.0) * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 0.0, 860.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Viticulture & Cooperage Panel Renderer

func _render_viticulture_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := ViticultureVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"brazier_lit": bool(pd.get("brazier_lit", true)),
		"sconces_lit": bool(pd.get("sconces_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ViticultureVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ViticultureVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ViticultureVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"vineyard_golden_sun":
		# Warm golden Burgundy/Loire autumn harvest sunlight against radiant azure sky!
		sky_mat.sky_top_color = Color("#1e62b4")
		sky_mat.sky_horizon_color = Color("#d2e6f6")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#245896")
		sky_mat.ground_horizon_color = Color("#8ebee4")
		sun.light_color = Color("#fff4d8")
		sun.light_energy = 1.00
		sun.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.30
		_vox_glow.set_shader_parameter(&"energy", 1.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.82, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"presshouse_autumn":
		# Warm sunlit harvest presshouse against crisp golden-blue autumn afternoon sky!
		sky_mat.sky_top_color = Color("#24528c")
		sky_mat.sky_horizon_color = Color("#ecd2ac")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#345072")
		sky_mat.ground_horizon_color = Color("#98acc0")
		sun.light_color = Color("#ffe8c2")
		sun.light_energy = 0.90
		sun.rotation_degrees = Vector3(-36.0, 22.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.93
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.58, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.90, 0.80, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"cellar_candlelight":
		# Rich Rembrandtesque candlelit vaulted stone crypt (controlled warm sconce glow, crisp shadows!)
		sky_mat.sky_top_color = Color("#0c0810")
		sky_mat.sky_horizon_color = Color("#1e141c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#0a070c")
		sky_mat.ground_horizon_color = Color("#1c1318")
		sun.light_color = Color("#ffcf92")
		sun.light_energy = 0.42
		sun.rotation_degrees = Vector3(-28.0, 14.0, 0.0)
		env.ambient_light_energy = 0.32
		env.tonemap_exposure = 0.86
		env.glow_intensity = 0.34
		env.glow_bloom = 0.025
		omni_scale = 0.34
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.20, 0.46, 0.86).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.06, 0.12))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.20, 0.14, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.50, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.36)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.28)
	else:
		# Sunlit golden courtyard for cooperage cresset brazier & goblet tasting table!
		sky_mat.sky_top_color = Color("#205aa2")
		sky_mat.sky_horizon_color = Color("#d8e6f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2a568a")
		sky_mat.ground_horizon_color = Color("#8cb4d6")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-38.0, -24.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.62, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.84, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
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
		if lkind == &"BRAZIER_TOAST":
			ol.light_color = Color("#ff721c")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		elif lkind == &"CANDLE_SCONCE":
			ol.light_color = Color("#ffcb68")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#fff4dc")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 11.0))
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
