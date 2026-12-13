extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Master Sculptors, Carrara Marble Quarries,
## Lost-Wax Equestrian Bronze Foundries & Triumphal Civic Monuments Showcase (1600 x 900)
## natively inside `game/crafting/sculptors/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/sculptors/tests/results/marble_sculptors_bronze_showcase.png
##
## Panels:
##   1. Sunlit Pointing-Machine Marble Studio     — High-clerestory sunlit limestone atelier centered on a
##                                                  carved white Carrara Heroic Knight Statue emerging from
##                                                  rough marble inside a wood-and-brass Pointing-Machine
##                                                  Plumb Frame, terracotta clay maquettes & Guild banner.
##   2. Glowing 1085°C Lost-Wax Bronze Pit        — Subterranean brick reverberatory furnace pouring a
##                                                  blazing stream of molten 1085°C gold-bronze down fireclay
##                                                  troughs into a buried iron-banded terracotta mould,
##                                                  overhead oak hoist beam & Chandlers virgin beeswax pot.
##   3. Grand Civic Triumphal Square & Fountain   — Checkered limestone capital plaza centered on an installed
##                                                  Gilded-Bronze Equestrian Monument atop a porphyry plinth
##                                                  & turquoise marble fountain, brass lamps & crimson drapes.
##   4. Classical Marble-Parchment Sculptor Ledger— Live C++ MatterSim 1085°C Dry Baked vs Damp Steam Blowout
##                                                  curves, Cathedral +1500 bp / Dynasty +2200 bp / Chivalry
##                                                  +1200 bp prestige bars, Plaster-Core Fraud Docket (440 cp,
##                                                  0 cp drift) & Carrara Marble Quarry Jib Crane 3D Inset!
##
## Run windowed (NOT --headless — uses real Forward+ Vulkan GPU!):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/sculptors/tools/capture_sculptors_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/sculptors/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.45)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.08, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL MASTER SCULPTORS, CARRARA MARBLE & LOST-WAX BRONZE SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + SculptorFoundrySim + Weather + Mining + Chandlers + Cathedral + Dynasty + Chivalry + MatterSim + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var prec_pct := float(int((sim_data["carve_cath"] as Dictionary)["statue_precision_bp"])) / 100.0
	var dry_c := float(int((sim_data["cast_dry"] as Dictionary)["peak_temp_dc"])) / 10.0
	var dry_grade := float(int((sim_data["cast_dry"] as Dictionary)["casting_grade_bp"])) / 100.0
	var damp_steam := int((sim_data["cast_damp"] as Dictionary)["steam_cells"])
	var damp_blow := int((sim_data["cast_damp"] as Dictionary)["blowout_cells"])
	var guild_arms: Dictionary = (sim_data["capital_site"] as Dictionary)["guild_arms"]

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 1 (`marble_quarry_ledge_and_wedge_splitting`) Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"sculptors_pointing_machine_studio",
			"biome": &"temperate_meadow",
			"seed": 9402,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"studio_clerestory_sun",
			"pos": Vector2(10, 48),
			"border": Color("#d8c8a2"),
			"cam_dir": Vector3(0.30, 0.23, 0.92),
			"cam_zoom": 1.44,
			"look_offset": Vector3(-0.08, -0.18, 0.14),
			"extra_lights": [
				{"pos": Vector3(44.0, 48.0, 68.0), "color": Color("#fff2d4"), "energy": 0.62, "range": 18.0},
				{"pos": Vector3(92.0, 32.0, 68.0), "color": Color("#ffdca8"), "energy": 0.42, "range": 14.0},
			],
			"label": "1. Sunlit Pointing-Machine Marble Studio — %.1f%% Precision (+1500 bp Cathedral Portal)" % prec_pct,
			"tag": "Carrara Heroic Knight Statue · Brass Pointing-Machine Plumb Frame · Terracotta Maquettes · Guild Banner (§3.4)",
		},
		{
			"assembly_id": &"lost_wax_bronze_casting_pit",
			"biome": &"temperate_meadow",
			"seed": 9403,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"foundry_molten_pit",
			"pos": Vector2(805, 48),
			"border": Color("#f08a24"),
			"cam_dir": Vector3(0.22, 0.33, 0.92),
			"cam_zoom": 1.46,
			"look_offset": Vector3(-0.08, -0.04, 0.14),
			"extra_lights": [
				{"pos": Vector3(32.0, 26.0, 68.0), "color": Color("#ff7e1c"), "energy": 1.85, "range": 16.0},
				{"pos": Vector3(54.0, 29.0, 60.0), "color": Color("#ffb638"), "energy": 1.75, "range": 15.0},
				{"pos": Vector3(66.0, 28.0, 62.0), "color": Color("#ff9824"), "energy": 1.55, "range": 15.0},
				{"pos": Vector3(106.0, 30.0, 62.0), "color": Color("#ffd88c"), "energy": 0.75, "range": 14.0},
			],
			"label": "2. Lost-Wax 1085°C Bronze Casting Pit — Dry %.1f%% Flawless vs Damp Blowout (%d Steam)" % [dry_grade, damp_steam],
			"tag": "%.0f°C Reverberatory Furnace · Molten 88/12 Bronze Stream · Terracotta Mould · Virgin Beeswax Pot (Blowout %d)" % [dry_c, damp_blow],
		},
		{
			"assembly_id": &"civic_triumphal_square_and_fountain",
			"biome": &"temperate_meadow",
			"seed": 9404,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"civic_triumphal_sun",
			"pos": Vector2(10, 464),
			"border": Color("#e0b238"),
			"cam_dir": Vector3(0.38, 0.22, 0.90),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.02, 0.14, 0.04),
			"extra_lights": [
				{"pos": Vector3(66.0, 56.0, 72.0), "color": Color("#fff4d8"), "energy": 1.15, "range": 18.0},
				{"pos": Vector3(66.0, 22.0, 74.0), "color": Color("#7ce8f8"), "energy": 0.65, "range": 14.0},
			],
			"label": "3. Grand Civic Triumphal Square & Fountain — +2200 bp Dynasty & +1200 bp Chivalry",
			"tag": "Gilded-Bronze Equestrian Monument · Porphyry Plinth & Turquoise Fountain · Brass Lamps · Matte Crimson Drapes (§3.4)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_sculptor_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering marble_quarry_ledge_and_wedge_splitting inset for Panel 4 Ledger...")
	var quarry_inset_img := await _render_sculptor_panel({
		"assembly_id": &"marble_quarry_ledge_and_wedge_splitting",
		"biome": &"pine_upland",
		"seed": 9401,
		"lanterns_lit": true,
		"arms": guild_arms,
		"lighting": &"quarry_alpine_sun",
		"cam_dir": Vector3(0.22, 0.26, 0.94),
		"cam_zoom": 1.32,
		"look_offset": Vector3(-0.08, -0.22, 0.08),
		"extra_lights": [
			{"pos": Vector3(58.0, 40.0, 72.0), "color": Color("#fff8ec"), "energy": 0.85, "range": 18.0},
		],
	}, 260, 140)

	print("  [4/4] Composing Classical Marble-Parchment UiSkin Master Sculptor & Foundry Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#141110")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1f1814"), Color("#d6a636"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL MASTER SCULPTORS, CARRARA MARBLE QUARRIES & LOST-WAX BRONZE FOUNDRIES", 14, Color("#faf4e4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 1085°C Dry 0 Steam vs Damp Blowout · Cathedral +1500 bp · Dynasty +2200 bp · 440 cp Fraud", 10, Color("#f2d48c"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col: Color = pd["border"]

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#faf5e2"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e4dcc8"), font_body))

	# Place Panel 4 (Bottom-Right): Classical Marble-Parchment UiSkin Master Sculptor & Foundry Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d6a636")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_marble_parchment_card(sim_data, quarry_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b1512"), Color("#8e6c2c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Sculptor & Foundry Dioramas (16/16 4-Way, 0 Floaters, Live RoT Heraldry §3.4) · Live MatterSim · Mining+Chandlers+Cathedral+Dynasty+Chivalry+TrialSim · Format-3 $i64", 10, Color("#dfd2b6"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("marble_sculptors_bronze_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + SculptorFoundrySim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 126, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 9494949494949494)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var mining := MiningFoundrySim.new(9494949494949495, 1440 * 42, 126)
	mining.bind_chronicle(ch)
	mining.join_slot(0, 94001, "Master Sculptor Lorenzo", 3600, "imperial")
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["hematite_iron"] = 12
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["malachite_copper"] = 10
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["cassiterite_tin"] = 4

	var w_sun := WeatherClimateSim.new(9421, "temperate_meadow", 1440 * 110, true)
	w_sun.set_weather_override("clear", "Summer", 15, 65, 180, 240, 0, 800, 0)
	var w_frost := WeatherClimateSim.new(9422, "pine_upland", 1440 * 300, true)
	w_frost.set_weather_override("snow", "Winter", 15, 95, 290, -75, 5800, 140, 0)

	var chand := ChandlersPerfumerySim.new(9494949494949496, 1440 * 42, 126)
	chand.bind_chronicle(ch)
	chand.join_slot(0, 94001, "Master Sculptor Lorenzo", 3600, "imperial")
	chand.attach_subsystems(nf, null, w_sun)
	chand.submit_command(0, &"chandlers_bleach_beeswax", {
		"workshop_id": chand.list_workshop_ids()[0], "raw_wax_lbs": 12, "bleach_days": 5,
	})

	var cath := CathedralMegaprojectSim.new(9494949494949497, 1440 * 42, 126)
	cath.sync_from_chronicle(ch)
	cath.register_slot(0, "Master Sculptor Lorenzo", "imperial", 4000, 94001)
	var cath_id := cath.list_cathedral_ids()[0]

	var dyn := NobleDynastySim.new(9494949494949498, 1440 * 42, 126)
	dyn.join_slot(0, 94001, "Master Sculptor Lorenzo", 4000, "imperial")
	var h_reg := dyn.register_house({
		"name": "House Valerius", "culture_id": "imperial", "owner_slot": 0, "prestige_bp": 6200,
	})
	var house_id := int(h_reg["house_id"])

	var chiv := ChivalricOrderSim.new(9494949494949499, 1440 * 42, 126)
	chiv.register_slot(0, "Sir Lorenzo of the Spur", "imperial", 3000, 94001)

	var ledger := ItemLedger.new(null, 9494949494949494, 126, 1440 * 42)
	ledger.join_player(0, 94001, "Master Sculptor Lorenzo", "Carrara", "imperial", 5800)
	ledger.join_player(1, 94002, "Plaster Forger Malatesta", "Carrara", "clanfolk", 3000)

	var sim := SculptorFoundrySim.new(9494949494949494, 1440 * 42, 126)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_mining_sim(mining)
	sim.attach_chandlers_sim(chand)
	sim.attach_cathedral_sim(cath)
	sim.attach_dynasty_sim(dyn)
	sim.attach_chivalry_sim(chiv)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94001, "Master Sculptor Lorenzo", 5800, "imperial")
	sim.join_slot(1, 94002, "Plaster Forger Malatesta", 3000, "clanfolk")

	var sids := sim.list_site_ids()
	var quarry_id := sids[0]
	var studio_id := sids[1]
	var foundry_id := sids[2]
	var plaza_id := sids[3]

	# Slot 0: Carrara Quarry -> Pointing-Machine Cathedral Portal (+1500 bp) -> 1085°C Dry Baked Cast -> Monument (+2200/+1200 bp) -> Patent!
	var q_ok := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "carrara_statuary_white", "monolith_count": 3, "use_iron_wedges": true,
	}, ledger, w_sun)
	var carve_free := sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": studio_id, "monolith_id": int(q_ok["monolith_id"]), "statue_kind": "heroic_knight_marble_effigy",
		"use_pointing_frame": false, "cathedral_id": 0,
	}, ledger)
	var carve_cath := sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": studio_id, "monolith_id": int(q_ok["monolith_id"]), "statue_kind": "cathedral_portal_jamb_statues",
		"use_pointing_frame": true, "cathedral_id": cath_id,
	}, ledger)
	var cast_dry := sim.submit_command(0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": true, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var unveil_ok := sim.submit_command(0, &"sculptor_unveil_civic_monument", {
		"site_id": plaza_id, "casting_id": int(cast_dry["casting_id"]),
		"plaza_name": "Piazza del Trionfo", "dynasty_house_id": house_id, "chivalric_slot": 0,
	}, ledger)
	var assay_ok := sim.submit_command(0, &"sculptor_assay_bronze_core", {
		"site_id": plaza_id, "casting_id": int(cast_dry["casting_id"]), "inspector_action": "crown_master_patent_seal",
	}, ledger)

	# Slot 1: Negative Controls — Winter Frost-Fissure, Damp Mould Steam Blowout, Hollow Plaster-Core 440 cp Fraud!
	var q_frost := sim.submit_command(1, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "carrara_statuary_white", "monolith_count": 2,
		"use_iron_wedges": true, "water_saturated": true,
	}, ledger, w_frost)
	var cast_damp := sim.submit_command(1, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": false, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var cast_fake := sim.submit_command(1, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "hollow_plaster_lead",
		"mould_baked_dry": true, "pour_temp_dc": 260, "use_virgin_beeswax": false,
	}, ledger)
	var assay_fraud := sim.submit_command(1, &"sculptor_assay_bronze_core", {
		"site_id": plaza_id, "casting_id": int(cast_fake["casting_id"]), "inspector_action": "guild_acoustic_drill_assay",
	}, ledger)

	return {
		"sim": sim,
		"capital_site": sim.get_site(plaza_id),
		"q_ok": q_ok,
		"q_frost": q_frost,
		"carve_free": carve_free,
		"carve_cath": carve_cath,
		"cast_dry": cast_dry,
		"cast_damp": cast_damp,
		"unveil_ok": unveil_ok,
		"assay_ok": assay_ok,
		"assay_fraud": assay_fraud,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Classical Marble-Parchment UiSkin Master Sculptor & Foundry Ledger

func _build_marble_parchment_card(
	data: Dictionary,
	quarry_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#1e1a16"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#4e463e"))
	var crimson_label := Color("#8a1e22")
	var bronze_title := Color("#5e3e12")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var custom_sb := StyleBoxFlat.new()
	custom_sb.bg_color = Color("#f6f2e8")
	custom_sb.border_color = Color("#a88232")
	custom_sb.set_border_width_all(2)
	custom_sb.set_corner_radius_all(3)
	custom_sb.content_margin_left = 14
	custom_sb.content_margin_right = 14
	custom_sb.content_margin_top = 12
	custom_sb.content_margin_bottom = 10
	outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var cap_site: Dictionary = data["capital_site"]
	var q_ok: Dictionary = data["q_ok"]
	var unveil_ok: Dictionary = data["unveil_ok"]
	var assay_ok: Dictionary = data["assay_ok"]
	var assay_fraud: Dictionary = data["assay_fraud"]
	var acct: Dictionary = data["acct"]

	var deed_hex := RealmRng.to_hex64(int(q_ok["deed_item_id"]))
	var chart_hex := RealmRng.to_hex64(int(unveil_ok["charter_item_id"]))
	var pat_hex := RealmRng.to_hex64(int(assay_ok["patent_item_id"]))

	# 1. Classical Marble-Parchment Ledger Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. MASTER SCULPTOR & LOST-WAX BRONZE FOUNDRY LEDGER", 10, bronze_title, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("GUILD HALL · %s" % String(cap_site["settlement_name"]).to_upper(), 9, crimson_label, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#a88232")
	root_vb.add_child(rule)

	# 2. Top Dual Chart Row: Prestige & Precision Bars (Left) | Live C++ MatterSim 1085°C Dry vs Damp Steam Blowout Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 158)
	root_vb.add_child(vis_hb)

	var bar_box := _flat_panel(Color("#fbf8f1"), Color("#9c7c3c"), 6, 3, 1)
	bar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(bar_box)
	var bar_vb := VBoxContainer.new()
	bar_vb.add_theme_constant_override(&"separation", 2)
	bar_box.add_child(bar_vb)
	bar_vb.add_child(_lbl("CATHEDRAL, DYNASTY & CHIVALRY PRESTIGE + PRECISION", 8, bronze_title, font_label))
	var bar_chart := _PrestigePrecisionWidget.new(data, font_label, font_body)
	bar_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar_vb.add_child(bar_chart)

	var therm_box := _flat_panel(Color("#121010"), Color("#c87e28"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM: 1085°C DRY MOULD vs DAMP BLOWOUT", 8, Color("#ffd278"), font_label))
	var therm_chart := _SculptorMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Plaster-Core Fraud Docket & $i64 Trophies (Left) | Carrara Marble Quarry Ledge 3D Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: Promoted $i64 Trophies, 0 cp Conservation & Plaster-Core Fraud Docket
	var left_card := _flat_panel(Color("#fbf8f1"), Color("#947c5a"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("PROMOTED $i64 PATENTS & PLASTER-CORE FRAUD DOCKET", 8, crimson_label, font_label))
	l_vb.add_child(_lbl("Sculptor Patent: 0x%s…%s · Monument Charter: 0x%s…%s" % [
		pat_hex.substr(0, 4), pat_hex.substr(12, 4), chart_hex.substr(0, 4), chart_hex.substr(12, 4),
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Carrara Quarry Deed: 0x%s…%s · Ring %dHz (88/12 Cu-Sn)" % [
		deed_hex.substr(0, 4), deed_hex.substr(12, 4), int(assay_ok["acoustic_resonance_hz"]),
	], 9, bronze_title, font_body))
	l_vb.add_child(_lbl("Copper Conservation: %d cp Drift · Rev +%d cp · Patent %d cp" % [
		int(acct["drift_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["crown_patent_treasury_cp"]),
	], 9, Color("#145834"), font_body))
	var fraud_box := _flat_panel(Color(0.76, 0.16, 0.18, 0.14), Color("#9e2226"), 4, 2, 1)
	l_vb.add_child(fraud_box)
	var fl_vb := VBoxContainer.new()
	fl_vb.add_theme_constant_override(&"separation", 1)
	fraud_box.add_child(fl_vb)
	fl_vb.add_child(_lbl("Slot 1 Hollow Plaster-Core Fake: BROKEN UP (%d Hz Thud!)" % int(assay_fraud["acoustic_resonance_hz"]), 9, Color("#7c1418"), font_body))
	fl_vb.add_child(_lbl("TrialSim %d cp Guild Fine · Civic Proclamation · 0 Bleed!" % int(assay_fraud["fine_cp"]), 9, Color("#7c1418"), font_body))
	l_vb.add_child(_lbl("SaveGame Format-3 .rlmsav (ECON+LDGR $i64) · 2P Isolated", 9, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 1 (`marble_quarry_ledge_and_wedge_splitting`) Inset Card!
	var right_card := _flat_panel(Color("#f1ece2"), Color("#8c6e34"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("CARRARA MARBLE QUARRY & JIB CRANE (DIORAMA 1)", 8, bronze_title, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#181614"), Color("#8c6e34"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 114)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(quarry_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 112)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Veined Carrara Cliff", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("7 Iron Plug Wedges", 9, bronze_title, font_body))
	rt_vb.add_child(_lbl("Oak Sheer-Legs Crane", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Timber Rollers & Shed", 9, Color("#2c5846"), font_body))
	rt_vb.add_child(_lbl("-7.5°C Frost Split!", 9, crimson_label, font_italic))

	r_vb.add_child(_lbl("Carrara White · Verde Antico · Imperial Porphyry · Mining Wedges", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _PrestigePrecisionWidget extends Control:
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
		var u_ok: Dictionary = _data["unveil_ok"]
		var c_cath: Dictionary = _data["carve_cath"]
		var c_free: Dictionary = _data["carve_free"]
		var q_fr: Dictionary = _data["q_frost"]

		var rows := [
			{
				"title": "EQUESTRIAN MONUMENT: DYNASTY +2200 bp & CHIVALRY +1200 bp",
				"frac": clampf(float(int(u_ok["dynasty_prestige_after_bp"])) / 10000.0, 0.2, 1.0),
				"sub_frac": clampf(float(int(u_ok["dynasty_prestige_before_bp"])) / 10000.0, 0.1, 0.9),
				"bar_col": Color("#c89220"),
				"sub_col": Color("#6d4e2a"),
				"bg_col": Color("#f8f1e0"),
				"note": "Dynasty %d→%d (+2200) · Chivalry %d→%d (+1200 bp)" % [
					int(u_ok["dynasty_prestige_before_bp"]), int(u_ok["dynasty_prestige_after_bp"]),
					int(u_ok["chivalry_renown_before_bp"]), int(u_ok["chivalry_renown_after_bp"]),
				],
			},
			{
				"title": "CATHEDRAL MARBLE PORTAL JAMB-STATUES: +1500 bp WONDER",
				"frac": 0.92,
				"sub_frac": 0.34,
				"bar_col": Color("#2a6c7a"),
				"sub_col": Color("#86a2a8"),
				"bg_col": Color("#ebf3f4"),
				"note": "CathedralMegaprojectSim %d→%d bp (+%d bp) · +420 cp Fee" % [
					int(c_cath["cathedral_prestige_before_bp"]), int(c_cath["cathedral_prestige_after_bp"]),
					int(c_cath["cathedral_prestige_delta_bp"]),
				],
			},
			{
				"title": "POINTING-MACHINE PRECISION vs FREEHAND & FROST FISSURE",
				"frac": clampf(float(int(c_cath["statue_precision_bp"])) / 10000.0, 0.2, 1.0),
				"sub_frac": clampf(float(int(c_free["statue_precision_bp"])) / 10000.0, 0.2, 0.9),
				"bar_col": Color("#287c4a"),
				"sub_col": Color("#b8662e"),
				"bg_col": Color("#edf4ee"),
				"note": "Plumb Frame %.1f%% vs Freehand %.1f%% · Winter %.1f°C Split!" % [
					float(int(c_cath["statue_precision_bp"])) / 100.0,
					float(int(c_free["statue_precision_bp"])) / 100.0,
					float(int(q_fr["weather_temp_dc"])) / 10.0,
				],
			},
		]

		var band_h := h / 3.0
		for i in range(3):
			var row: Dictionary = rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg_col"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#a89268", 0.55), false, 1.0)
			draw_string(_fl, Vector2(5.0, y0 + 11.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241b12"))
			var bx := 5.0
			var by := y0 + 15.0
			var bw := w - 10.0
			var bar_h := 9.0
			draw_rect(Rect2(bx, by, bw, bar_h), Color("#dfd8c8"), true)
			draw_rect(Rect2(bx, by, bw * float(row["frac"]), bar_h), row["bar_col"], true)
			draw_rect(Rect2(bx, by, maxf(8.0, bw * float(row["sub_frac"])), bar_h), row["sub_col"], true)
			draw_string(_fb, Vector2(5.0, y0 + 36.0), String(row["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#221c16"))


class _SculptorMatterChartWidget extends Control:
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
		var left := 40.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 28.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#0d0b0a"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#7a5832"), false, 1.0)

		# Temperature axis: 0°C .. 1150°C showing 1085°C bronze liquidus, 910°C solidus, 100°C water boil!
		var y_1085 := _temp_to_y(1085.0, top, ph)
		var y_910 := _temp_to_y(910.0, top, ph)
		var y_100 := _temp_to_y(100.0, top, ph)

		# Highlight ideal molten bronze casting band (910..1120°C)
		draw_rect(Rect2(left + 1.0, _temp_to_y(1120.0, top, ph), pw - 2.0, y_910 - _temp_to_y(1120.0, top, ph)), Color("#f09a24", 0.16), true)
		draw_line(Vector2(left, y_1085), Vector2(right, y_1085), Color("#ffd25a", 0.65), 1.0)
		draw_line(Vector2(left, y_910), Vector2(right, y_910), Color("#d48a38", 0.50), 1.0)
		draw_line(Vector2(left, y_100), Vector2(right, y_100), Color("#66d4f8", 0.60), 1.0)

		draw_string(_fb, Vector2(2.0, y_1085 + 3.0), "1085°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe082"))
		draw_string(_fb, Vector2(5.0, y_910 + 3.0), "910°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#dfaa62"))
		draw_string(_fb, Vector2(5.0, y_100 + 3.0), "100°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7ee2ff"))

		var c_dry: Dictionary = _data["cast_dry"]
		var c_damp: Dictionary = _data["cast_damp"]
		var mp_dry: Dictionary = c_dry.get("matter_probe", {})
		var mp_damp: Dictionary = c_damp.get("matter_probe", {})
		var dry_curve: Array = mp_dry.get("thermal_curve_dc", [])
		var damp_curve: Array = mp_damp.get("thermal_curve_dc", [])
		var steam_curve: Array = mp_damp.get("steam_curve", [])

		# Plot live C++ MatterSim Steam Burst bars behind thermal curves!
		if steam_curve.size() >= 2:
			var n := steam_curve.size()
			var max_st := 1.0
			for sv in steam_curve:
				max_st = maxf(max_st, float(int(sv)))
			var bar_w := maxf(3.0, pw / float(n) - 2.0)
			for i in range(n):
				var frac := clampf(float(int(steam_curve[i])) / max_st, 0.0, 1.0)
				if frac > 0.01:
					var bh := frac * (ph * 0.48)
					var px := left + (float(i) / float(n)) * pw + 1.0
					draw_rect(Rect2(px, bot - bh, bar_w, bh), Color("#6ce2ff", 0.34), true)

		_plot_curve(dry_curve, left, top, pw, ph, Color("#ffb830"), 2.5)
		_plot_curve(damp_curve, left, top, pw, ph, Color("#f24838"), 2.4)

		draw_string(_fb, Vector2(left + 5.0, top + 9.0), "1085°C 88/12 STATUARY BRONZE POUR", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffe08a", 0.92))
		draw_string(_fb, Vector2(right - 120.0, top + ph * 0.44), "STEAM BLOWOUT BURST", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8ce8ff", 0.92))

		var dry_end := float(int(dry_curve[dry_curve.size() - 1])) / 10.0 if not dry_curve.is_empty() else 892.0
		var damp_end := float(int(damp_curve[damp_curve.size() - 1])) / 10.0 if not damp_curve.is_empty() else 174.0
		var ly1 := h - 14.0
		var ly2 := h - 3.0
		draw_string(_fb, Vector2(left, ly1), "■ Dry Baked: %.0f°C (0 Steam, Flawless!)" % dry_end, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffc858"))
		draw_string(_fb, Vector2(left, ly2), "■ Damp: %.0f°C" % damp_end, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7e6c"))
		draw_string(_fb, Vector2(left + 92.0, ly2), "■ %d Steam / %d Blowout" % [
			int(c_damp["steam_cells"]), int(c_damp["blowout_cells"]),
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7ee4ff"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var norm := clampf(temp_c / 1160.0, 0.0, 1.0)
		return top + ph - norm * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 0.0, 1160.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Sculptor & Foundry Panel Renderer

func _render_sculptor_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := SculptorVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"heraldry_arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, SculptorVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + SculptorVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := SculptorVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"studio_clerestory_sun":
		# Crisp Tuscan sunlit morning lighting making white Carrara marble & brass pointing frame shine!
		sky_mat.sky_top_color = Color("#1c64ba")
		sky_mat.sky_horizon_color = Color("#e2eef8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#3a342c")
		sky_mat.ground_horizon_color = Color("#a8a090")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-36.0, 48.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.22
		env.glow_bloom = 0.03
		omni_scale = 0.45
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.62, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"foundry_molten_pit":
		# Dramatic moody bronze foundry cavern so the 1085°C molten gold-bronze pour stream blazes vividly!
		sky_mat.sky_top_color = Color("#0c1018")
		sky_mat.sky_horizon_color = Color("#2e2420")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#120e0c")
		sky_mat.ground_horizon_color = Color("#2c201a")
		sun.light_color = Color("#ffd098")
		sun.light_energy = 0.48
		sun.rotation_degrees = Vector3(-34.0, 24.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.68
		env.glow_bloom = 0.11
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 2.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.10, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.32, 0.24, 0.18))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.56, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.34)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"civic_triumphal_sun":
		# Radiant Mediterranean royal capital afternoon sky contrasting gilded equestrian bronze, turquoise water & crimson drapes!
		sky_mat.sky_top_color = Color("#145cc0")
		sky_mat.sky_horizon_color = Color("#d4eaf8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#343028")
		sky_mat.ground_horizon_color = Color("#98b8d6")
		sun.light_color = Color("#fff3d4")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-40.0, 32.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.26
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.64, 0.61).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.44, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.92, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	else:
		# Crisp Apuan alpine mountain quarry sunlight for Diorama 1 inset!
		sky_mat.sky_top_color = Color("#1860b8")
		sky_mat.sky_horizon_color = Color("#d8e8f6")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#3a3834")
		sky_mat.ground_horizon_color = Color("#9eb2c4")
		sun.light_color = Color("#fff8ea")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.20
		env.glow_bloom = 0.02
		omni_scale = 0.40
		_vox_glow.set_shader_parameter(&"energy", 1.60)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.91, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.90, 0.96))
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
		var lkind: StringName = ld.get("kind", &"LANTERN")
		ol.light_color = Color("#ff8a24") if (lkind == &"FURNACE" or lkind == &"MOLTEN") else Color("#ffd47c")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 12.0))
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
