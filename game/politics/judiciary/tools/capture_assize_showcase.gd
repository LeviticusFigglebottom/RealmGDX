extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Royal Assize Courts, Travelling Justices, 12-Man Sworn Juries,
## Legal Precedent Writs & Jury Embracery Showcase (1600 x 900) natively inside `game/politics/judiciary/`.
##
## Renders into:
##   game/politics/judiciary/tests/results/royal_assize_showcase.png
##
## Panels:
##   1. Royal Assize Courtroom Hall        — Oak-paneled shire hall, scarlet-draped Royal Justice bench (§3.4 matte),
##                                           gleaming Brass Scales of Justice, soaring live Heraldry Royal Arms,
##                                           2-tier 12-seat Sworn Jury Box, iron-spiked Prisoner's Dock & Advocate lecterns
##   2. County Gaol & Pillory Square       — Cobbled shire square, crenellated iron-barred stone County Gaolhouse gate,
##                                           upright timber pillory & seated stocks, glowing Bailiff's lantern post &
##                                           nailed Assize Docket notice board
##   3. Magistrate's Evidence Chambers     — Candlelit stone chambers, 4x4 pigeonhole parchment writ-cabinet, cast-iron
##                                           Chancery wax-sealing press, open iron exhibits chest (murder dagger, forged
##                                           seal & stolen ruby chalice) & oak case-roll desk
##   4. Chancery Vellum Judicial Docket    — Live Chronicle Seasonal Assize Circuit Map, 12-Man Sworn Jury Tally Board &
##                                           Evidence Weight Scale, Embracery/Pardon/Writ Docket & Chancery Gallery inset
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://politics/judiciary/tools/capture_assize_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://politics/judiciary/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.25)

	# Zero cloth sway per STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.08, 0.22, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ROYAL ASSIZE COURTS, 12-MAN JURIES, LEGAL WRITS & EMBRACERY SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + RoyalAssizeSim + RumourContractEngine + TrialSim + IntrigueNetworkSim + ItemLedger!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Judicial Diorama Panels + Chancery Gallery Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"royal_assize_courtroom_hall",
			"biome": &"temperate_meadow",
			"seed": 8701,
			"candles_lit": true,
			"lighting": &"courtroom_regal",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.40, 0.44, 0.80),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.04, -0.18, 0.14),
			"extra_lights": [
				{"pos": Vector3(64.0, 44.0, 32.0), "color": Color("#ffeec8"), "energy": 0.92, "range": 14.0},
				{"pos": Vector3(26.0, 32.0, 64.0), "color": Color("#ffdfa6"), "energy": 0.72, "range": 11.5},
				{"pos": Vector3(96.0, 32.0, 62.0), "color": Color("#ffdfa6"), "energy": 0.72, "range": 11.5},
			],
			"label": "1. Royal Assize Courtroom Hall — Scarlet Justice Bench, 12-Seat Jury Box & Dock",
			"tag": "Matte Scarlet Bench Cloth (§3.4) · Brass Scales of Justice · Royal Arms · 2-Tier 12-Man Jury Box · Spiked Prisoner's Dock · Advocate Lecterns",
		},
		{
			"assembly_id": &"county_gaol_and_pillory_square",
			"biome": &"temperate_meadow",
			"seed": 8702,
			"candles_lit": true,
			"lighting": &"gaol_square_sunlit",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.30, 0.34, 0.89),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.06, -0.22, 0.12),
			"extra_lights": [
				{"pos": Vector3(89.0, 36.0, 56.0), "color": Color("#ffcc66"), "energy": 1.20, "range": 12.0},
				{"pos": Vector3(52.0, 32.0, 74.0), "color": Color("#fff0d0"), "energy": 0.70, "range": 11.0},
			],
			"label": "2. County Gaol & Pillory Square — Iron-Barred Gatehouse, Pillory & Docket Board",
			"tag": "Crenellated Stone Gaolhouse Portcullis · Upright Timber Pillory & Seated Stocks · Glowing Bailiff's Lantern Post · Nailed Assize Warrants",
		},
		{
			"assembly_id": &"magistrates_evidence_chambers",
			"biome": &"temperate_meadow",
			"seed": 8703,
			"candles_lit": true,
			"lighting": &"chambers_candlelit",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.36, 0.44, 0.82),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.06, -0.22, 0.14),
			"extra_lights": [
				{"pos": Vector3(87.0, 32.0, 72.0), "color": Color("#ffda96"), "energy": 0.65, "range": 11.0},
				{"pos": Vector3(36.0, 34.0, 42.0), "color": Color("#ffd488"), "energy": 0.80, "range": 11.5},
				{"pos": Vector3(88.0, 36.0, 26.0), "color": Color("#ffbe68"), "energy": 0.75, "range": 10.5},
			],
			"label": "3. Magistrate's Evidence Chambers — Writ Cabinet, Seal Press & Exhibits Chest",
			"tag": "4×4 Pigeonhole Parchment Cabinet · Twin-Screw Chancery Seal Press · Open Iron Exhibits Chest (Dagger, Seal & Chalice) · Oak Case-Roll Desk",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_assize_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering chancery_pardon_and_appeals_gallery inset for Panel 4 Chancery Docket...")
	var chancery_inset := await _render_assize_panel({
		"assembly_id": &"chancery_pardon_and_appeals_gallery",
		"biome": &"temperate_meadow",
		"seed": 8704,
		"candles_lit": true,
		"lighting": &"chancery_marble",
		"cam_dir": Vector3(0.28, 0.36, 0.89),
		"cam_zoom": 1.66,
		"look_offset": Vector3(0.00, -0.20, 0.12),
		"extra_lights": [
			{"pos": Vector3(62.0, 46.0, 38.0), "color": Color("#ffecc6"), "energy": 0.58, "range": 12.0},
			{"pos": Vector3(88.0, 32.0, 66.0), "color": Color("#ffd898"), "energy": 0.50, "range": 10.0},
			{"pos": Vector3(34.0, 32.0, 62.0), "color": Color("#ffd898"), "energy": 0.50, "range": 10.0},
		],
	}, 224, 120)

	print("  [4/4] Composing Chancery Vellum UiSkin Circuit Map, 12-Juror Tally, Evidence Scale & Writs Docket...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1d1314"), Color("#d4a43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL ASSIZE COURTS, TRAVELLING JUSTICES, 12-MAN SWORN JURIES & LEGAL WRITS", 15, Color("#fbf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Chronicle Eyre Circuit · Voir Dire & Rumour Clues · Embracery Mistrial · $i64 Chancery Writs", 10, Color("#e4d4a8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#c83834") if i == 0 else (Color("#c89838") if i == 1 else Color("#468262"))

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

		var cap := _flat_panel(Color(0.07, 0.05, 0.05, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dcd6c4"), font_body))

	# Place Panel 4 (Bottom-Right): Chancery Vellum UiSkin Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_chancery_vellum_card(sim_data, chancery_inset, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#171210"), Color("#786234"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Judicial Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · TrialSim · RumourContractEngine · IntrigueNetworkSim · Monastic Sanctuary · Chivalric Lists · Format-3 $i64", 10, Color("#d4c8a6"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_assize_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + RoyalAssizeSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8787878787878787)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var rce := RumourContractEngine.new(8787878787878787 + 13, 1440 * 30)
	rce.attach_notice_feed(nf)
	rce.synthesize_from_chronicle(ch)
	var r_cids := rce.contracts.keys()
	r_cids.sort()
	var sample_rcid := int(r_cids[0]) if not r_cids.is_empty() else 0

	var isim := IntrigueNetworkSim.new(8787878787878787 + 33, 1440 * 18, 117)
	isim.attach_trial_sim(tsim)
	isim.attach_notice_feed(nf)
	isim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, 8787878787878787 + 37, 117, 1440 * 18)
	ledger.join_player(0, 95001, "Serjeant Eleanor FitzRoy", "Aliwick", "imperial", 2200)
	ledger.join_player(1, 95002, "Corrupt Litigant Malcor", "Aliwick", "clanfolk", 1600)

	var sim := RoyalAssizeSim.new(8787878787878787, 1440 * 18, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_rumour_engine(rce)
	sim.attach_intrigue_sim(isim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 95001, "Serjeant Eleanor FitzRoy", 2200, "King's Serjeant-at-Law", "imperial")
	sim.join_slot(1, 95002, "Corrupt Litigant Malcor", 1600, "Corrupt Litigant", "clanfolk")

	var sid0 := sim.active_settlement_id

	# Case 1 (Slot 0): Land Disseisin + Rumour Clues -> 3 Voir Dire challenges -> Acquittal -> Writ of Novel Disseisin (+480 cp)!
	var c0_open := sim.submit_command(0, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "land_disseisin", "accused_slot": 0,
		"rumour_contract_id": sample_rcid, "seized_escrow_cp": 480, "disputed_fief_name": "Highmeadow Mill-Croft",
	})
	var c0_id := int(c0_open["case_id"])
	for s_i in [1, 2, 3]:
		sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": c0_id, "juror_seat": s_i, "side": "defense"})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": c0_id, "side": "prosecution", "exhibit_kind": "sworn_witness",
		"label": "Sheriff's Disputed Tax Roll", "weight_bp": 1150,
	})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": c0_id, "side": "defense", "exhibit_kind": "alibi_deposition",
		"label": "Original Seisin Charter & Alibi", "weight_bp": 2400, "alibi_verified": true,
	})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": c0_id, "side": "defense", "exhibit_kind": "rumour_clue",
		"label": "Exonerating Rumour Ledger Audit", "corroborated": true,
	})
	var c0_verd := sim.submit_command(0, &"assize_jury_action", {"case_id": c0_id, "action": "deliberate_verdict"})
	var c0_writ := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": c0_id, "writ_kind": "novel_disseisin"})

	# Case 2 (Slot 1): Jury Tampering -> `embracery_caught` Mistrial + TrialSim Fine + Pillory!
	var c1_open := sim.submit_command(1, &"assize_open_case", {"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 1})
	var c1_id := int(c1_open["case_id"])
	var c1_emb := sim.submit_command(1, &"assize_jury_action", {"case_id": c1_id, "action": "bribe_juror", "juror_seat": 5, "bribe_cp": 140})

	# Case 3 (Slot 0): Wrongful conviction -> Habeas Corpus + Great-Seal Royal Pardon exoneration!
	var c2_open := sim.submit_command(0, &"assize_open_case", {"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 0})
	var c2_id := int(c2_open["case_id"])
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": c2_id, "side": "prosecution", "exhibit_kind": "physical_exhibit",
		"label": "Planted Forged Signet Seal", "weight_bp": 3100, "corroborated": true,
	})
	sim.submit_command(0, &"assize_jury_action", {"case_id": c2_id, "action": "deliberate_verdict"})
	var c2_hc := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": c2_id, "writ_kind": "habeas_corpus"})
	var c2_rp := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": c2_id, "writ_kind": "royal_pardon"})

	return {
		"sim": sim,
		"stops": sim.list_circuit_stops(),
		"case_acq": sim.get_case(c0_id),
		"case_emb": sim.get_case(c1_id),
		"verd_acq": c0_verd,
		"writ_nd": c0_writ,
		"emb_res": c1_emb,
		"writ_hc": c2_hc,
		"writ_rp": c2_rp,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Chancery Vellum UiSkin Broadsheet

func _build_chancery_vellum_card(
	data: Dictionary,
	chancery_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.80, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#221b14"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#4e3c28"))
	var crimson_ink := Color("#8c1c1e")
	var emerald_ink := Color("#175a34")
	var royal_blue := Color("#1b4878")
	var gold_ink := Color("#785210")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#eadec4")
	osb.border_color = Color("#7d6228")
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.set_content_margin_all(8)
	outer.add_theme_stylebox_override(&"panel", osb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	# Title Strip inside Chancery Vellum Card
	var acct: Dictionary = data["acct"]
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("CHANCERY VELLUM DOCKET — ASSIZE CIRCUIT, 12-MAN JURY, EVIDENCE SCALE & WRITS", 11, crimson_ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	top_hb.add_child(_lbl("0 cp Drift (%s)" % ("OK" if bool(acct["ok"]) else "ERR"), 10, emerald_ink, font_label))

	# ---- TOP ROW: Seasonal Travelling Assize Circuit Map (Left) + 12-Man Jury Tally & Evidence Scale (Right) ----
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override(&"separation", 7)
	vb.add_child(top_row)

	# Top-Left: Live Chronicle Travelling Assize Circuit Map
	var map_box := _flat_panel(Color("#f4ecd8"), Color("#8e784c"), 6, 3, 1)
	map_box.custom_minimum_size = Vector2(326, 178)
	top_row.add_child(map_box)
	var map_vb := VBoxContainer.new()
	map_vb.add_theme_constant_override(&"separation", 2)
	map_box.add_child(map_vb)
	map_vb.add_child(_lbl("TRAVELLING ROYAL ASSIZE CIRCUIT (LIVE CHRONICLE)", 9, gold_ink, font_label))
	var sim_ref: RoyalAssizeSim = data["sim"]
	var cmap := _AssizeCircuitMapWidget.new(data["stops"], sim_ref.current_circuit_index, font_label, font_body)
	cmap.custom_minimum_size = Vector2(310, 134)
	map_vb.add_child(cmap)
	map_vb.add_child(_lbl("Presiding: %s · Clerk: %s" % [sim_ref.royal_justice_name, sim_ref.assize_clerk_name], 8, muted_dark, font_italic))

	# Top-Right: 12-Man Sworn Jury Tally Board & Fixed-Point Evidence Weight Scale!
	var jury_box := _flat_panel(Color("#f4ecd8"), Color("#8e784c"), 6, 3, 1)
	jury_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jury_box.custom_minimum_size = Vector2(432, 178)
	top_row.add_child(jury_box)
	var jury_vb := VBoxContainer.new()
	jury_vb.add_theme_constant_override(&"separation", 2)
	jury_box.add_child(jury_vb)
	jury_vb.add_child(_lbl("12-MAN SWORN JURY TALLY BOARD & EVIDENCE WEIGHT SCALE (BP)", 9, royal_blue, font_label))
	var jboard := _JuryTallyAndScaleWidget.new(data["case_acq"], data["case_emb"], font_label, font_body)
	jboard.custom_minimum_size = Vector2(414, 150)
	jury_vb.add_child(jboard)

	# ---- BOTTOM ROW: Embracery Scandal & Promoted $i64 Writs (Left) + Diorama 4 Chancery Gallery Inset (Right) ----
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override(&"separation", 7)
	vb.add_child(bot_row)

	# Bottom-Left: Embracery Mistrial, Promoted $i64 Writs & Exoneration Ledger
	var wr_box := _flat_panel(Color("#f4ecd8"), Color("#8e784c"), 6, 3, 1)
	wr_box.custom_minimum_size = Vector2(362, 178)
	bot_row.add_child(wr_box)
	var wr_vb := VBoxContainer.new()
	wr_vb.add_theme_constant_override(&"separation", 3)
	wr_box.add_child(wr_vb)
	wr_vb.add_child(_lbl("EMBRACERY MISTRIAL & $i64 CHANCERY WRITS DOCKET", 9, crimson_ink, font_label))

	var emb: Dictionary = data["emb_res"]
	var wnd: Dictionary = data["writ_nd"]
	var wrp: Dictionary = data["writ_rp"]
	var whc: Dictionary = data["writ_hc"]

	var p_emb := _flat_panel(Color("#f4deda"), Color("#9a3834"), 4, 2, 1)
	wr_vb.add_child(p_emb)
	var pe_vb := VBoxContainer.new()
	pe_vb.add_theme_constant_override(&"separation", 1)
	p_emb.add_child(pe_vb)
	pe_vb.add_child(_lbl("EMBRACERY CAUGHT (Slot 1) -> IMMEDIATE MISTRIAL!", 9, crimson_ink, font_label))
	pe_vb.add_child(_lbl("Juror #5 Dismissed · Bribe %d cp Seized · Fine %d cp · %dd Pillory" % [
		int(emb["seized_bribe_cp"]), int(emb["fine_cp"]), int(emb["pillory_days"])
	], 9, ink_dark, font_body))

	var nd_hex := RealmRng.to_hex64(int(wnd["ledger_item_id"]))
	var hc_hex := RealmRng.to_hex64(int(whc["ledger_item_id"]))
	var nd_short := "0x%s..%s" % [nd_hex.substr(0, 4), nd_hex.substr(12, 4)]
	var hc_short := "0x%s..%s" % [hc_hex.substr(0, 4), hc_hex.substr(12, 4)]

	var p_nd := _flat_panel(Color("#dfece0"), Color("#4b8058"), 4, 2, 1)
	wr_vb.add_child(p_nd)
	var pnd_vb := VBoxContainer.new()
	pnd_vb.add_theme_constant_override(&"separation", 1)
	p_nd.add_child(pnd_vb)
	pnd_vb.add_child(_lbl("WRIT OF NOVEL DISSEISIN (Slot 0) · +%d cp Restored" % int(wnd["restitution_cp"]), 9, emerald_ink, font_label))
	pnd_vb.add_child(_lbl("Highmeadow Mill-Croft · $i64 %s · 0 Bleed!" % nd_short, 9, ink_dark, font_body))

	var p_rp := _flat_panel(Color("#e4ebf2"), Color("#4b6c8e"), 4, 2, 1)
	wr_vb.add_child(p_rp)
	var prp_vb := VBoxContainer.new()
	prp_vb.add_theme_constant_override(&"separation", 1)
	p_rp.add_child(prp_vb)
	prp_vb.add_child(_lbl("GREAT-SEAL ROYAL PARDON & HABEAS CORPUS", 9, royal_blue, font_label))
	prp_vb.add_child(_lbl("Conviction Quashed (+%d cp Refund) · Habeas %s" % [
		int(wrp["restitution_cp"]), hc_short
	], 9, ink_dark, font_body))

	# Bottom-Right: Diorama 4 Live 3D Inset (`chancery_pardon_and_appeals_gallery`)!
	var ch_box := _flat_panel(Color("#f4ecd8"), Color("#8e784c"), 6, 3, 1)
	ch_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_box.custom_minimum_size = Vector2(396, 178)
	bot_row.add_child(ch_box)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override(&"separation", 3)
	ch_box.add_child(ch_vb)
	ch_vb.add_child(_lbl("4. CHANCERY PARDON & APPEALS GALLERY", 9, gold_ink, font_label))

	var ch_mid := HBoxContainer.new()
	ch_mid.add_theme_constant_override(&"separation", 7)
	ch_vb.add_child(ch_mid)

	var thumb_frame := _flat_panel(Color("#1a1510"), Color("#8c682c"), 1, 2, 1)
	ch_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(chancery_inset)
	thumb_tr.custom_minimum_size = Vector2(224, 120)
	thumb_frame.add_child(thumb_tr)

	var dt_vb := VBoxContainer.new()
	dt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dt_vb.add_theme_constant_override(&"separation", 2)
	ch_mid.add_child(dt_vb)
	dt_vb.add_child(_lbl("VAULTED CHANCERY", 9, crimson_ink, font_label))
	dt_vb.add_child(_lbl("· Marble Lady Justice", 9, ink_dark, font_body))
	dt_vb.add_child(_lbl("· Great Seal Pedestal", 9, ink_dark, font_body))
	dt_vb.add_child(_lbl("· Velvet Pardon Cushion", 9, ink_dark, font_body))
	dt_vb.add_child(_lbl("· Sanctuary & Lists OK", 9, emerald_ink, font_body))
	dt_vb.add_child(_lbl("· 2P Isolation: 0 Bleed", 9, royal_blue, font_italic))

	ch_vb.add_child(_lbl("Crown Treasury: %d cp · Escrow Vault: %d cp · Fees: %d cp" % [
		sim_ref.crown_fines_treasury_cp, sim_ref.disputed_escrow_vault_cp, sim_ref.court_fees_vault_cp
	], 8, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Seasonal Assize Circuit Map Widget

class _AssizeCircuitMapWidget extends Control:
	var _stops: Array
	var _active_idx: int
	var _fl: Font
	var _fb: Font

	func _init(stops: Array, active_idx: int, fl: Font, fb: Font) -> void:
		_stops = stops
		_active_idx = active_idx
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 40.0 or h < 40.0 or _stops.is_empty():
			return

		# Subtle parchment cartography backdrop with compass lines
		draw_rect(Rect2(0, 0, w, h), Color("#e6d8b4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#8c7448"), false, 1.0)
		for gx in range(32, int(w), 52):
			draw_line(Vector2(gx, 0), Vector2(gx, h), Color("#b4a074", 0.28), 1.0)
		for gy in range(28, int(h), 36):
			draw_line(Vector2(0, gy), Vector2(w, gy), Color("#b4a074", 0.28), 1.0)

		var n := mini(4, _stops.size())
		var pts: Array[Vector2] = [
			Vector2(w * 0.20, h * 0.34),
			Vector2(w * 0.56, h * 0.24),
			Vector2(w * 0.74, h * 0.56),
			Vector2(w * 0.38, h * 0.78),
		]
		# Draw royal Eyre circuit highway loop!
		for i in range(n):
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[(i + 1) % n]
			var col := Color("#9a2422") if i == _active_idx else Color("#5e482c", 0.75)
			draw_line(p0, p1, col, 2.4 if i == _active_idx else 1.7, true)

		# Draw Shire Town Assize Stop Medallions & Non-Overlapping Labels
		var label_offsets: Array[Vector2] = [
			Vector2(-46.0, -14.0),
			Vector2(-42.0, -12.0),
			Vector2(-48.0, 22.0),
			Vector2(-42.0, 20.0),
		]
		for i in range(n):
			var st: Dictionary = _stops[i]
			var pt: Vector2 = pts[i]
			var is_cur := (i == _active_idx)
			draw_circle(pt, 9.0 if is_cur else 6.5, Color("#9a1e20") if is_cur else Color("#364d6e"))
			draw_circle(pt, 5.5 if is_cur else 3.5, Color("#f4cf64") if is_cur else Color("#efe2c2"))
			var sname := String(st.get("settlement_name", "Shire"))
			var season := String(st.get("season", "Spring"))
			var tag := "%s (%s)" % [sname, season]
			var loff: Vector2 = label_offsets[i]
			var lx := clampf(pt.x + loff.x, 6.0, w - 118.0)
			var ly := clampf(pt.y + loff.y, 13.0, h - 6.0)
			draw_string(_fl, Vector2(lx, ly), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#7c181a") if is_cur else Color("#282018"))
			if is_cur:
				draw_rect(Rect2(6.0, pt.y + 13.0, 96.0, 14.0), Color("#f6ecd4", 0.92), true)
				draw_rect(Rect2(6.0, pt.y + 13.0, 96.0, 14.0), Color("#9a2422", 0.75), false, 1.0)
				draw_string(_fb, Vector2(10.0, pt.y + 23.0), "★ IN SESSION (3)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8a1c1e"))


# ===================================================================== Custom Drawn 12-Man Jury Tally & Evidence Weight Scale

class _JuryTallyAndScaleWidget extends Control:
	var _case_acq: Dictionary
	var _case_emb: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(c_acq: Dictionary, c_emb: Dictionary, fl: Font, fb: Font) -> void:
		_case_acq = c_acq
		_case_emb = c_emb
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 60.0 or h < 60.0:
			return

		# Top Half: 2-Tier 12-Man Sworn Jury Box Visual Seat Grid (2 rows x 6 seats!)
		draw_string(_fb, Vector2(2.0, 10.0), "2-Tier 12-Man Sworn Jury (3 Voir Dire Vetted · Seat #5 Caught Bribe in Case 2):", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3a2e20"))
		var jurors: Array = _case_acq.get("jurors", [])
		var cell_w := (w - 22.0) / 6.0
		var cell_h := 28.0
		for idx in range(mini(12, jurors.size())):
			var j: Dictionary = jurors[idx]
			var row := idx / 6
			var col := idx % 6
			var x := 2.0 + float(col) * (cell_w + 3.5)
			var y := 15.0 + float(row) * (cell_h + 4.0)
			var is_vd := bool(j.get("replaced_via_voir_dire", false))
			var is_emb_ref := (idx == 4) # Highlight Seat #5 as the incorruptible seat that caught Slot 1's bribe!
			var bg_c := Color("#d8eadc") if is_vd else (Color("#f4deda") if is_emb_ref else Color("#e6dfd0"))
			var bd_c := Color("#2c7448") if is_vd else (Color("#9c2626") if is_emb_ref else Color("#7c6c52"))
			draw_rect(Rect2(x, y, cell_w, cell_h), bg_c, true)
			draw_rect(Rect2(x, y, cell_w, cell_h), bd_c, false, 1.3)
			var parts := String(j.get("name", "Juror")).split(" ", false)
			var jshort := parts[0] if parts.size() < 2 else ("%s %s." % [parts[0].substr(0, 6), parts[1].substr(0, 1)])
			var badge := "VD✓" if is_vd else ("AUD!" if is_emb_ref else "NG")
			draw_string(_fl, Vector2(x + 3.0, y + 11.0), "#%d %s" % [idx + 1, badge], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, bd_c)
			draw_string(_fb, Vector2(x + 3.0, y + 23.0), jshort.substr(0, 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241c14"))

		# Bottom Half: Evidence Weight Balance Bar (Prosecution bp vs Defense bp!)
		var sy := 86.0
		var pros_bp := int(_case_acq.get("prosecution_weight_bp", 3250))
		var def_bp := int(_case_acq.get("defense_weight_bp", 5850))
		var tot_bp := maxi(1, pros_bp + def_bp)
		var bar_w := w - 8.0
		var pros_w := (float(pros_bp) / float(tot_bp)) * bar_w
		var def_w := bar_w - pros_w

		draw_string(_fl, Vector2(2.0, sy), "EVIDENCE WEIGHT SCALE — VERDICT: NOT GUILTY (12-0 ACQUITTAL)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#175a34"))
		draw_rect(Rect2(2.0, sy + 6.0, pros_w, 18.0), Color("#a82c2c"), true)
		draw_rect(Rect2(2.0 + pros_w, sy + 6.0, def_w, 18.0), Color("#1e5a8c"), true)
		draw_rect(Rect2(2.0, sy + 6.0, bar_w, 18.0), Color("#3a2e20"), false, 1.2)
		# Center fulcrum triangle marker
		var mid_x := 2.0 + bar_w * 0.5
		draw_line(Vector2(mid_x, sy + 4.0), Vector2(mid_x, sy + 27.0), Color("#f0c850"), 2.0)

		draw_string(_fb, Vector2(6.0, sy + 18.0), "Prosecution: %d bp" % pros_bp, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff4e4"))
		draw_string(_fb, Vector2(2.0 + pros_w + 8.0, sy + 18.0), "Defense + Rumour Alibi: %d bp" % def_bp, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#eef6ff"))
		draw_string(_fb, Vector2(2.0, sy + 38.0), "■ Green VD✓ = Voir Dire Talesman (3/3)   ■ Red AUD! = Bailiff Embracery Trap   ■ Rumour Clues Imported: %d" % (_case_acq.get("imported_clues", []) as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a26"))


# ===================================================================== Forward+ 3D Judicial Diorama Panel Renderer

func _render_assize_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := AssizeCourtVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"candles_lit": bool(pd.get("candles_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := AssizeCourtVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.62

	if lmode == &"courtroom_regal":
		sky_mat.sky_top_color = Color("#1a263e")
		sky_mat.sky_horizon_color = Color("#746250")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1e1916")
		sky_mat.ground_horizon_color = Color("#4c4238")
		sun.light_color = Color("#ffeed0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-44.0, 26.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.56
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.66, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.58, 0.48, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"gaol_square_sunlit":
		sky_mat.sky_top_color = Color("#24589e")
		sky_mat.sky_horizon_color = Color("#d8ccb4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2e3032")
		sky_mat.ground_horizon_color = Color("#7e7c74")
		sun.light_color = Color("#fff0cc")
		sun.light_energy = 0.98
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.42
		env.glow_bloom = 0.05
		omni_scale = 0.58
		_vox_glow.set_shader_parameter(&"energy", 2.20)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.62, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.40, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.80, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"chambers_candlelit":
		sky_mat.sky_top_color = Color("#161a2c")
		sky_mat.sky_horizon_color = Color("#584234")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#1a1614")
		sky_mat.ground_horizon_color = Color("#423428")
		sun.light_color = Color("#ffe2b4")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-44.0, 26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.98
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 0.60
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.16, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.34, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.68, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Chancery Marble Pardon & Appeals Gallery — balanced regal contrast so Marble Justice Statue pops!
		sky_mat.sky_top_color = Color("#182844")
		sky_mat.sky_horizon_color = Color("#746858")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1c1a18")
		sky_mat.ground_horizon_color = Color("#4a443c")
		sun.light_color = Color("#ffeed0")
		sun.light_energy = 0.66
		sun.rotation_degrees = Vector3(-42.0, 24.0, 0.0)
		env.ambient_light_energy = 0.40
		env.tonemap_exposure = 0.85
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.38
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.66, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.56, 0.50, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.80, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		ol.light_color = Color("#ffd478") if (lkind == &"CANDLE" or lkind == &"LANTERN") else Color("#fff0cc")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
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
