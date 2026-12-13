extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Free-Company Campaign Showcase Capture (1600 x 900)
## for Mercenary Companies, Standing Armies, Banner Regiments & Warband Supply Logistics
## (`game/combat/mercenaries/`).
##
## Renders into:
##   game/combat/mercenaries/tests/results/mercenary_companies_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/mercenaries/tools/capture_mercenaries_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 6464646464646464

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/mercenaries/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.25)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.08, 0.35, 0.6))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.3, 0.2))

	await process_frame
	print("=== REALMGDX MERCENARY COMPANIES & WARBAND LOGISTICS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live MercenaryCompanySim + C++ Chronicle + WeatherClimateSim + WarbandBattle + FullNeedsDiseaseSim + NoticeFeed!
	var sim_data := _run_live_campaign_showcase()
	var hero_arms: Dictionary = (sim_data["comp0"] as Dictionary)["arms"]

	# 2. Render Panels 1, 2, 3 in Forward+ MSAA 4x (heroic low-3/4 angles with vibrant martial skies & full silhouette clearance!)
	print("  [1/4] Rendering Free-Company Command Pavilion & HeraldryGenerator War Standard...")
	var img_pavilion := await _render_diorama_panel({
		"mode": &"single",
		"diorama_id": &"free_company_command_pavilion",
		"seed": 6101,
		"arms": hero_arms,
		"lighting": &"golden_encampment",
		"cam_dir": Vector3(0.24, 0.16, 0.96),
		"cam_zoom": 2.24,
		"look_offset": Vector3(0.18, 0.24, 0.05),
	})

	print("  [2/4] Rendering Pike & Pavise Armoury Rack & Whetstone Grindwheel...")
	var img_armoury := await _render_diorama_panel({
		"mode": &"single",
		"diorama_id": &"pike_and_pavise_armoury_rack",
		"seed": 6142,
		"arms": hero_arms,
		"lighting": &"crisp_muster_day",
		"cam_dir": Vector3(0.22, 0.14, 0.96),
		"cam_zoom": 2.26,
		"look_offset": Vector3(0.20, 0.36, 0.0),
	})

	print("  [3/4] Rendering Supply Baggage Wain & Siege Field Hospital Logistics Yard...")
	var img_logistics := await _render_diorama_panel({
		"mode": &"logistics_yard",
		"seed": 6211,
		"arms": hero_arms,
		"lighting": &"dusk_campaign_camp",
		"cam_dir": Vector3(0.05, 0.17, 0.98),
		"cam_zoom": 1.98,
		"look_offset": Vector3(0.15, 0.12, 0.0),
	})

	print("  [4/4] Composing live UiSkin War-Chest Payroll, Morale Curve & Chronicle Contract Ledger...")

	# 3. Compose 1600x900 4-panel presentation sheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c0a08")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#17120d"), Color("#c99d44"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MERCENARY COMPANIES, STANDING ARMIES, BANNER REGIMENTS & WARBAND LOGISTICS", 15, Color("#f6e7c4")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · HeraldryGenerator Banners · Live Chronicle Contracts · WeatherClimateSim", 11, Color("#d4bc8c")))

	var panels_meta := [
		{
			"img": img_pavilion,
			"pos": Vector2(10, 48),
			"border": Color("#c94c42"),
			"label": "1. Free-Company Command Pavilion — War-Map Table, Brazier & Live Heraldic War Standard",
			"tag": "Striped Campaign Pavilion · Wax Tactical Markers · Blazing Iron Brazier · Rule-of-Tincture Standard",
		},
		{
			"img": img_armoury,
			"pos": Vector2(805, 48),
			"border": Color("#9ab0c4"),
			"label": "2. Pike & Pavise Armoury Rack — Steel Pikes, Crossbows, Pavise Shields & Grindwheel",
			"tag": "Timber A-Frame Shelter · 9 Pennoned Steel Pikes · Windlass Crossbows · Heraldic Pavises & Whetstone",
		},
		{
			"img": img_logistics,
			"pos": Vector2(10, 464),
			"border": Color("#d49e44"),
			"label": "3. Supply Baggage Wain & Siege Field Hospital — Ration Cart, Pay-Chest, Cots & Cauldron",
			"tag": "Canvas Ration Wain · Gold Iron Pay-Chest & Quivers · White-Crimson Surgeon Pavilion & Boiling Cauldron",
		},
	]

	for pm: Dictionary in panels_meta:
		var p: Vector2 = pm["pos"]
		var bcol: Color = pm["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.15)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(pm["img"] as Image)
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.06, 0.05, 0.04, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pm["label"]), 12, Color("#f7eed8")))
		cvb.add_child(_lbl(String(pm["tag"]), 10, Color("#d4c5a8")))

	# Panel 4 (Bottom-Right): Live UiSkin War-Chest Payroll, Ration Logistics, Morale Curve & Chronicle Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c99d44")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_war_ledger_panel(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#14100c"), Color("#6b5638"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Camp Dioramas (4-Way, 0 Floaters, 148/255 Palette, Matte Cloth §3.4) · 4 Arms & Veterancy · 2x Winter Burn & Camp Pox · WarbandBattle + M8EconomySiege · 2P Isolated · Format-3 $i64", 10, Color("#cfc2a8")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("mercenary_companies_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Campaign Scenario for Panel 4

func _run_live_campaign_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"advance_days", 25)

	var sim := MercenaryCompanySim.new(SHOWCASE_SEED + 1, 2880)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(SHOWCASE_SEED + 1, "alpine", 270 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	wsim.set_weather_override("blizzard", "Winter", 12, 265, 310, -140, 9600, 22, 0)
	var dsim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, SHOWCASE_SEED + 1, null, nf)
	var wb := WarbandBattle.new(SHOWCASE_SEED + 1)
	wb.attach_notice_feed(nf)
	var csim := CaravanRouteSim.new(SHOWCASE_SEED + 1, 2880)
	csim.sync_from_chronicle(ch)

	sim.attach_subsystems(nf, wsim, dsim, wb, null, csim)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 81001, "Capt. Aldric", 8000)
	sim.join_slot(1, 81002, "Capt. Corvus", 8000)

	# Slot 0: Heroic Free Company — The Iron Pike of Morunias
	var ch0 := sim.submit_command(0, &"merc_charter_company", {
		"company_name": "The Iron Pike of Morunias",
		"culture_id": "imperial",
		"pikemen": 14, "crossbowmen": 10, "heavy_lancers": 6, "sappers": 6,
		"initial_ration_days": 5,
		"arms_options": {
			"division": "chevron",
			"field_primary": "gules",
			"field_secondary": "or",
			"charge": "lion",
			"charge_tincture": "sable",
			"banner_shape": "swallowtail",
		},
	})
	# Slot 1: Rival Starved Company — The Black Ravens
	var ch1 := sim.submit_command(1, &"merc_charter_company", {
		"company_name": "The Black Ravens",
		"culture_id": "fjordfolk",
		"pikemen": 10, "crossbowmen": 6, "heavy_lancers": 4, "sappers": 2,
		"initial_ration_days": 1,
		"arms_options": {
			"division": "saltire",
			"field_primary": "sable",
			"field_secondary": "argent",
			"charge": "eagle",
			"charge_tincture": "gules",
			"banner_shape": "swallowtail",
		},
	})
	var id0 := int(ch0["company_id"])
	var id1 := int(ch1["company_id"])
	var daily_rat0 := int((ch0["company"] as Dictionary)["daily_rations"])

	var open_cons := sim.list_contracts("open")
	var pitched_cid := 0
	var siege_cid := 0
	var gar_cid := 0
	for c: Dictionary in open_cons:
		var ct := String(c["contract_type"])
		if ct == "pitched_battle" and pitched_cid == 0:
			pitched_cid = int(c["contract_id"])
		elif ct == "siege_assault" and siege_cid == 0:
			siege_cid = int(c["contract_id"])
		elif ct == "garrison_duty" and gar_cid == 0:
			gar_cid = int(c["contract_id"])

	sim.submit_command(0, &"merc_sign_contract", {"company_id": id0, "contract_id": pitched_cid})
	sim.submit_command(1, &"merc_sign_contract", {"company_id": id1, "contract_id": gar_cid})

	# Multi-day campaign trajectory so BOTH curves are rich & dramatic!
	# Day 1-2: Slot 0 resupplies & pays cleanly through Winter Blizzard; Slot 1 skips payroll & starves!
	sim.submit_command(0, &"merc_march_resupply", {"company_id": id0, "days": 2, "buy_rations": daily_rat0 * 5, "medical_supplies": true, "pay_wages": true})
	sim.submit_command(1, &"merc_pay_and_collect", {"company_id": id1, "action": "skip_payroll"})
	sim.submit_command(1, &"merc_march_resupply", {"company_id": id1, "days": 2, "buy_rations": 0, "medical_supplies": false, "pay_wages": false})

	# Mid-campaign: Slot 0 rejects a rival turncoat bribe & wins pitched battle; Slot 1 hits 0 rations, camp_pox & MUTINIES!
	var rival_rid := int(sim.get_contract(pitched_cid)["enemy_realm_id"])
	sim.attempt_turncoat_bribe(id0, rival_rid, 450, 1)
	sim.submit_command(0, &"merc_march_resupply", {"company_id": id0, "days": 2, "buy_rations": daily_rat0 * 4, "medical_supplies": true, "pay_wages": true})
	sim.submit_command(1, &"merc_march_resupply", {"company_id": id1, "days": 2, "buy_rations": 0, "medical_supplies": false, "pay_wages": false})

	sim.submit_command(0, &"merc_fight_engagement", {"company_id": id0, "tactical_order": "FLANK"})
	sim.submit_command(0, &"merc_pay_and_collect", {"company_id": id0, "action": "settle_all"})

	# Slot 0 takes follow-on siege contract and triumphs to Seasoned Veterans!
	sim.submit_command(0, &"merc_sign_contract", {"company_id": id0, "contract_id": siege_cid})
	sim.submit_command(0, &"merc_fight_engagement", {"company_id": id0, "tactical_order": "FLANK"})
	sim.submit_command(0, &"merc_pay_and_collect", {"company_id": id0, "action": "settle_all"})

	var ledger_rows: Array[Dictionary] = []
	for cid: int in [pitched_cid, siege_cid, gar_cid]:
		ledger_rows.append(sim.get_contract(cid))
	for c: Dictionary in sim.list_contracts("open"):
		if String(c["contract_type"]) == "caravan_screen":
			ledger_rows.append(c)
			break

	return {
		"comp0": sim.get_company(id0),
		"comp1": sim.get_company(id1),
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"contracts": ledger_rows,
		"chronicle_date": sim.chronicle_date,
		"realm_count": sim.realms.size(),
		"notice_s0": nf.get_toasts(0).size(),
		"notice_s1": nf.get_toasts(1).size(),
	}


# ===================================================================== Panel 4: UiSkin War-Chest, Morale Curve & Chronicle Ledger

func _build_uiskin_war_ledger_panel(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("neutral", 0.78, 900)
	var ink: Color = Color("#f0e6d2")
	var muted: Color = Color("#bcae94")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#13100c")
	sb.border_color = Color("#b58c3c")
	sb.set_border_width_all(1)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Title Strip
	var title_hb := HBoxContainer.new()
	title_hb.add_theme_constant_override(&"separation", 5)
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. WAR-CHEST, RATIONS, MORALE CURVE & CHRONICLE LEDGER"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 11)
	tl.add_theme_color_override(&"font_color", Color("#f8e2a0"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Ledger", Color("#2a2016"), Color("#f5d68e")))
	title_hb.add_child(_pill("Chronicle · %d Realms" % int(data["realm_count"]), Color("#1d2e40"), Color("#b2e0ff")))

	var c0: Dictionary = data["comp0"]
	var c1: Dictionary = data["comp1"]
	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]

	# 2. Side-by-Side 2-Player Free-Company Heraldic Banner Cards (height ~78px, strictly inside 763px!)
	var cards_hb := HBoxContainer.new()
	cards_hb.add_theme_constant_override(&"separation", 6)
	root_vb.add_child(cards_hb)

	cards_hb.add_child(_build_company_card(
		c0, s0, "SLOT 0 · VICTORIOUS VETERANS",
		Color("#162319"), Color("#56b86c"), Color("#96f8ae"),
		"Treasury %dcp · Morale %d%% · Bribes Refused: %d" % [int(s0["treasury_cp"]), int(c0["morale_bp"]) / 100, int(c0["bribes_refused"])],
		"Tier %d (%s) · Rations %du · Camp Pox: 0" % [int(c0["veterancy_tier"]), String(c0["veterancy_label"]), int(c0["rations_units"])]
	))
	cards_hb.add_child(_build_company_card(
		c1, s1, "SLOT 1 · MUTINY & DESERTION",
		Color("#281415"), Color("#d24c4c"), Color("#ffa29e"),
		"Unpaid %dcp · Morale %d%% · Allegiance: BRIGAND" % [int(c1["unpaid_wages_cp"]), int(c1["morale_bp"]) / 100],
		"Rations 0u (Starved) · Camp Pox: %d · Bounty %dcp" % [int(c1["camp_pox_cases"]), int(s1["bounty_cp"])]
	))

	# 3. Campaign Morale Curve Chart (Slot 0 Victory vs Slot 1 Mutiny, height ~138px)
	var chart_frame := _flat_panel(Color("#0c0a08"), Color("#9a7c48"), 3, 4, 1)
	chart_frame.custom_minimum_size = Vector2(0, 138)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(chart_frame)
	var m_canvas := _CampaignMoraleCanvas.new(c0["morale_history"], c1["morale_history"], ink, muted)
	m_canvas.custom_minimum_size = Vector2(0, 130)
	m_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(m_canvas)

	# 4. Bottom Split: Left = Payroll & Logistics Breakdown, Right = Live Chronicle Contract Ledger
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 6)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Left: War-Chest Payroll & Winter Logistics Telemetry
	var log_frame := _flat_panel(Color("#16120e"), Color("#866a3e"), 6, 4, 1)
	log_frame.custom_minimum_size = Vector2(314, 136)
	bot_hb.add_child(log_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 3)
	log_frame.add_child(lvb)
	lvb.add_child(_lbl_crisp("PAYROLL & WINTER LOGISTICS (2x BLIZZARD)", 10, Color("#f6d88c")))
	var r0: Dictionary = c0["roster"]
	lvb.add_child(_lbl_crisp("S0 Arms: %d Pike · %d Xbow · %d Lancer · %d Sapper" % [
		int(r0["pikemen"]), int(r0["crossbowmen"]), int(r0["heavy_lancers"]), int(r0["sappers"])], 9, ink))
	_add_metric_bar(lvb, "S0 Payroll", "%dcp/d · Paid %dcp" % [int(c0["daily_payroll_cp"]), int(s0["total_wages_paid_cp"])], 0.92, Color("#52ba6c"))
	_add_metric_bar(lvb, "S0 Rations", "%du · 2x Blizzard Burn" % int(c0["rations_units"]), 0.78, Color("#e0ae48"))
	_add_metric_bar(lvb, "S1 Starved", "0u · Unpaid %dcp · Pox!" % int(c1["unpaid_wages_cp"]), 0.08, Color("#e04646"))
	lvb.add_child(_lbl_crisp("NoticeFeed: S0 Glory=%d · S1 Scandal=%d" % [int(data["notice_s0"]), int(data["notice_s1"])], 9, Color("#cce0f2")))

	# Right: Live C++ Chronicle Contract Ledger
	var con_frame := _flat_panel(Color("#121016"), Color("#7288a8"), 6, 4, 1)
	con_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	con_frame.custom_minimum_size = Vector2(0, 136)
	bot_hb.add_child(con_frame)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	con_frame.add_child(cvb)
	cvb.add_child(_lbl_crisp("LIVE C++ CHRONICLE WAR & GARRISON CONTRACT LEDGER", 10, Color("#b2e0ff")))

	for con: Dictionary in (data["contracts"] as Array):
		var st := String(con["status"])
		var badge_txt := "OPEN"
		var bbg := Color("#1e3248")
		var bfg := Color("#b2e0ff")
		if st == "completed":
			badge_txt = "WON"
			bbg = Color("#183e26")
			bfg = Color("#96f6b0")
		elif st == "voided_mutiny":
			badge_txt = "MUTINY"
			bbg = Color("#50181a")
			bfg = Color("#ffa0a0")
		var ctype := String(con["contract_type"]).replace("_", " ").capitalize()
		var emp := _short_realm(String(con["employer_realm_name"]))
		var ene := _short_realm(String(con["enemy_realm_name"]))
		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override(&"separation", 6)
		cvb.add_child(row_hb)
		row_hb.add_child(_pill(badge_txt, bbg, bfg))
		var rl := _lbl_crisp("%s · %s vs %s (%d+%dcp)" % [ctype, emp, ene, int(con["retainer_cp"]), int(con["victory_spoils_cp"])], 10, ink)
		rl.clip_text = true
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_child(rl)

	return outer


func _short_realm(raw: String) -> String:
	var s := raw.strip_edges()
	for pref: String in ["the Kingdom of ", "the Empire of ", "the Duchy of ", "the Republic of ", "the Realm of ", "the "]:
		if s.begins_with(pref):
			s = s.substr(pref.length())
	return s.left(14)


func _build_company_card(
	comp: Dictionary,
	_sl: Dictionary,
	header: String,
	bg_col: Color,
	border_col: Color,
	hdr_col: Color,
	line1: String,
	line2: String
) -> PanelContainer:
	var pc := _flat_panel(bg_col, border_col, 5, 4, 1)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size = Vector2(0, 76)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 6)
	pc.add_child(hb)

	# Live rendered HeraldryGenerator 2D Heater Shield!
	var shield_tex := HeraldryGenerator.render_shield_texture(comp["arms"] as Dictionary, 52, 62)
	var tr := TextureRect.new()
	tr.texture = shield_tex
	tr.custom_minimum_size = Vector2(50, 60)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	vb.add_child(_lbl_crisp(header, 9, hdr_col))
	var nl := _lbl_crisp(String(comp["name"]), 10, Color("#faf0da"))
	nl.clip_text = true
	vb.add_child(nl)
	var l1 := _lbl_crisp(line1, 9, Color("#e8dcc4"))
	l1.clip_text = true
	vb.add_child(l1)
	var l2 := _lbl_crisp(line2, 9, Color("#c8bba4"))
	l2.clip_text = true
	vb.add_child(l2)
	return pc


func _add_metric_bar(parent: VBoxContainer, label_s: String, val_s: String, frac: float, col: Color) -> void:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	hb.add_child(_lbl_crisp(label_s, 9, Color("#dfd2b6")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_lbl_crisp(val_s, 9, col.lightened(0.32)))

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 5)
	track.color = Color("#241e18")
	parent.add_child(track)
	var fill := ColorRect.new()
	fill.color = col
	fill.size = Vector2(clampf(frac, 0.03, 1.0) * 296.0, 5)
	track.add_child(fill)


class _CampaignMoraleCanvas extends Control:
	var _h0: Array
	var _h1: Array
	var _ink: Color
	var _muted: Color

	func _init(p_h0: Array, p_h1: Array, p_ink: Color, p_muted: Color) -> void:
		_h0 = p_h0
		_h1 = p_h1
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0b0a08"), true)

		var gx0 := 42.0
		var gy0 := 22.0
		var gw := w - 58.0
		var gh := h - 40.0

		draw_string(font, Vector2(gx0, 14.0), "CAMPAIGN MORALE CURVE (0–100%) — SLOT 0 VICTORY vs SLOT 1 WINTER STARVATION MUTINY", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2d692"))

		# Horizontal gridlines (0%, 25% Mutiny, 50%, 75%, 100%)
		for pct: int in [0, 25, 50, 75, 100]:
			var py := gy0 + gh * (1.0 - float(pct) / 100.0)
			var is_mut := (pct == 25)
			var gcol := Color("#c43838") if is_mut else Color(0.32, 0.28, 0.22, 0.45)
			if is_mut:
				for seg in range(0, int(gw), 12):
					draw_line(Vector2(gx0 + float(seg), py), Vector2(minf(gx0 + gw, gx0 + float(seg + 7)), py), gcol, 1.4)
				draw_string(font, Vector2(gx0 + 6.0, py - 4.0), "25% MUTINY THRESHOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ff8a8a"))
			else:
				draw_line(Vector2(gx0, py), Vector2(gx0 + gw, py), gcol, 1.0)
			draw_string(font, Vector2(6.0, py + 3.0), "%3d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)

		var n_pts := maxi(maxi(_h0.size(), _h1.size()), 2)
		var pts0: PackedVector2Array = []
		var pts1: PackedVector2Array = []

		for i in _h0.size():
			var rec: Dictionary = _h0[i]
			var x := gx0 + (float(i) / float(maxi(1, _h0.size() - 1))) * gw
			var y := gy0 + gh * (1.0 - clampf(float(int(rec["morale_bp"])) / 10000.0, 0.0, 1.0))
			pts0.append(Vector2(x, y))

		for i in _h1.size():
			var rec: Dictionary = _h1[i]
			var x := gx0 + (float(i) / float(maxi(1, _h1.size() - 1))) * (gw * 0.72)
			var y := gy0 + gh * (1.0 - clampf(float(int(rec["morale_bp"])) / 10000.0, 0.0, 1.0))
			pts1.append(Vector2(x, y))

		# Draw trajectories + glowing nodes
		if pts0.size() >= 2:
			draw_polyline(pts0, Color("#56d67a"), 2.4, true)
		for i in pts0.size():
			draw_circle(pts0[i], 3.5, Color("#8cf8aa"))
			var note0 := String((_h0[i] as Dictionary).get("note", ""))
			if i == pts0.size() - 1:
				draw_string(font, pts0[i] + Vector2(-96.0, 15.0), "S0: Seasoned Vet", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#96f8b4"))
			elif note0 == "Victory!" and i < pts0.size() - 1:
				draw_string(font, pts0[i] + Vector2(-28.0, 14.0), "Victory!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#fae28c"))

		if pts1.size() >= 2:
			draw_polyline(pts1, Color("#e84a4a"), 2.4, true)
		for i in pts1.size():
			draw_circle(pts1[i], 3.5, Color("#ff8a8a"))
			var note1 := String((_h1[i] as Dictionary).get("note", ""))
			if note1 == "MUTINY!":
				draw_circle(pts1[i], 6.5, Color(1.0, 0.25, 0.25, 0.35))
				draw_string(font, pts1[i] + Vector2(10.0, 4.0), "S1 MUTINY! (0 Rations + Pox)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ff9898"))
			elif note1 == "Skipped Payroll":
				draw_string(font, pts1[i] + Vector2(8.0, -5.0), "Skip Payroll", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffc0a2"))

		# Bottom axis caption
		draw_string(font, Vector2(gx0, gy0 + gh + 14.0), "Muster", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)
		draw_string(font, Vector2(gx0 + gw * 0.34, gy0 + gh + 14.0), "Winter Blizzard March (2x Burn)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)
		draw_string(font, Vector2(gx0 + gw - 86.0, gy0 + gh + 14.0), "Siege & Spoils", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)
		var _unused := n_pts


# ===================================================================== Forward+ 3D Military Camp Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var origin: Vector3i
	var lot: Vector3i
	var res: Dictionary

	if pd["mode"] == &"logistics_yard":
		lot = Vector3i(230, 84, 116)
		origin = Vector3i(10, MercCampVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + MercCampVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = MercCampVoxelBuilder.build_logistics_yard_vignette(vol, origin, pd["arms"] as Dictionary, int(pd["seed"]))
	else:
		var plan := MercCampVoxelBuilder.plan_for({
			"diorama_id": pd["diorama_id"],
			"seed": int(pd["seed"]),
			"facing": Vector3i(0, 0, 1),
			"arms": pd["arms"],
		})
		lot = plan["lot_size"]
		origin = Vector3i(10, MercCampVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + MercCampVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = MercCampVoxelBuilder.build(plan, vol, origin)

	vol.bake_sky()

	# Compute tight above-ground bounding box for commanding hero framing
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
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"golden_encampment":
		# Heroic late-afternoon golden campaign light with seamless horizon blend!
		sky_mat.sky_top_color = Color("#182f52")
		sky_mat.sky_horizon_color = Color("#b88250")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#3a2c20")
		sky_mat.ground_horizon_color = Color("#b88250")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffdca6")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-30.0, 34.0, 0.0)
		fill.light_color = Color("#7da6d8")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-20.0, -144.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.46
		env.glow_bloom = 0.05
		omni_scale = 1.15
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.50, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.24, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.48, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.65, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"crisp_muster_day":
		# Bright highland morning muster sunlight with seamless slate-azure sky!
		sky_mat.sky_top_color = Color("#1f487a")
		sky_mat.sky_horizon_color = Color("#96bad4")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#34444a")
		sky_mat.ground_horizon_color = Color("#96bad4")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 1.32
		sun.rotation_degrees = Vector3(-34.0, -32.0, 0.0)
		fill.light_color = Color("#8cb8e4")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-18.0, 145.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.38
		env.glow_bloom = 0.04
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.44, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.72, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Atmospheric amber dusk camp lighting with seamless indigo-amber horizon!
		sky_mat.sky_top_color = Color("#122240")
		sky_mat.sky_horizon_color = Color("#7e533c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#241b16")
		sky_mat.ground_horizon_color = Color("#7e533c")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffd49c")
		sun.light_energy = 1.12
		sun.rotation_degrees = Vector3(-28.0, 24.0, 0.0)
		fill.light_color = Color("#6e98c8")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.52
		env.glow_bloom = 0.06
		omni_scale = 1.22
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.47, 0.80).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.16, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.48, 0.32, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.60, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.24)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8a36")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffd480")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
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


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl_crisp(text, 9, fg))
	return pc


func _lbl_crisp(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", ThemeDB.fallback_font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
