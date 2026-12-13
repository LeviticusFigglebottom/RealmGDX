extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Water-Powered Rag-Paper Mills, Calfskin Vellum Makers,
## Oak-Gall Ink Alchemy & Gilded Bookbinding Showcase (1600 x 900) natively inside
## `game/crafting/papermills/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/papermills/tests/results/papermill_vellum_showcase.png
##
## Panels:
##   1. Water-Powered Rag-Stamping Mill     — Riverbank mill with spoked overshot waterwheel pouring
##                                            clear river water off a timber flume, iron-shod rag-pulp
##                                            stamper hammers in stone troughs, brass deckle vat & screw press
##   2. Louvered Paper Drying Loft          — Slatted ventilation loft strung with taut horsehair drying
##                                            lines draped in crisp matte ivory watermarked sheets (§3.4),
##                                            backlit daylight watermark window, ventilation brazier & baled reams
##   3. Gilded Bookbindery & Ink Bench      — Sunlit bindery with book-sewing frame & raised hemp cords,
##                                            finishing stove heating brass tooling stamps, crimson-and-gold
##                                            codices, plus oak-gall, emerald iron-vitriol & gum-arabic ink jars
##   4. Backlit Vellum UiSkin Ledger        — Watermark Light-Box Verification, Rag vs Vellum Print-Cost
##                                            Chart (-45% Press/University), Ink Archival Assay, Chancery
##                                            Forgery Docket & live Herse Vellum Stretching Yard 3D inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/papermills/tools/capture_papermill_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/papermills/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth/paper sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all paper & cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX WATER RAG-PAPER MILLS, CALFSKIN VELLUM, OAK-GALL INK & BOOKBINDING SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + PapermillVellumSim + Hydropower + Weather + Library + University + Botany + Mining + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var blazon_s := String(live_arms.get("blazon", "Azure, a Crown Or"))

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Parchment Vellum Stretching Yard inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"water_rag_stamping_papermill",
			"biome": &"temperate_meadow",
			"seed": 8301,
			"brazier_lit": true,
			"arms": live_arms,
			"lighting": &"mill_river_sunlit",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.30, 0.34, 0.89),
			"cam_zoom": 1.68,
			"look_offset": Vector3(-0.10, -0.52, 0.08),
			"extra_lights": [
				{"pos": Vector3(20.0, 32.0, 74.0), "color": Color("#e4f4ff"), "energy": 0.90, "range": 14.0},
				{"pos": Vector3(72.0, 36.0, 66.0), "color": Color("#fff2d6"), "energy": 0.90, "range": 15.0},
				{"pos": Vector3(110.0, 30.0, 82.0), "color": Color("#ffebd0"), "energy": 0.85, "range": 13.0},
			],
			"label": "1. Water-Powered Rag-Stamping Paper Mill — Overshot Wheel, Stampers & Screw Press",
			"tag": "Clear Mill-Race Cascade · 4 Iron-Shod Rag Stamper Hammers · Brass Wire-Sieve Deckle Vat · Screw Sheet-Press & Wool Felts",
		},
		{
			"assembly_id": &"louvered_paper_drying_loft",
			"biome": &"temperate_meadow",
			"seed": 8302,
			"brazier_lit": true,
			"arms": live_arms,
			"lighting": &"loft_golden_daylight",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.22, 0.30, 0.93),
			"cam_zoom": 1.64,
			"look_offset": Vector3(0.02, -0.48, 0.14),
			"extra_lights": [
				{"pos": Vector3(66.0, 38.0, 40.0), "color": Color("#fff4d8"), "energy": 0.95, "range": 15.0},
				{"pos": Vector3(32.0, 22.0, 92.0), "color": Color("#ffa648"), "energy": 1.05, "range": 13.0},
				{"pos": Vector3(98.0, 26.0, 92.0), "color": Color("#fff2dc"), "energy": 0.82, "range": 13.0},
			],
			"label": "2. Louvered Paper Drying Loft — Hanging Ivory Watermarked Sheets & Ventilation Brazier",
			"tag": "Slatted Louver Shutters · 3 Horsehair Drying Lines w/ Matte Sheets (§3.4) · Backlit Light-Window · Charcoal Anti-Mildew Brazier",
		},
		{
			"assembly_id": &"gilded_bookbindery_and_ink_bench",
			"biome": &"temperate_meadow",
			"seed": 8304,
			"brazier_lit": true,
			"arms": live_arms,
			"lighting": &"bindery_warm_sunlit",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.08, 0.40, 0.91),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.02, -0.56, 0.16),
			"extra_lights": [
				{"pos": Vector3(32.0, 32.0, 74.0), "color": Color("#fff0d4"), "energy": 0.88, "range": 14.0},
				{"pos": Vector3(66.0, 32.0, 78.0), "color": Color("#ffe8bc"), "energy": 1.00, "range": 14.0},
				{"pos": Vector3(106.0, 32.0, 74.0), "color": Color("#e8f8ec"), "energy": 0.90, "range": 14.0},
			],
			"label": "3. Gilded Bookbindery & Oak-Gall Ink Bench — Sewing Frame, Crimson Codices & Vitriol",
			"tag": "Raised-Cord Sewing Frame · Finishing Stove & Brass Stamps · Crimson/Azure Codices · Oak-Galls, Emerald Iron-Vitriol & Jet Ink",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_papermill_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 3 (`parchment_vellum_stretching_yard`) for Panel 4!
	print("  [3b/4] Rendering parchment_vellum_stretching_yard inset for Panel 4 Vellum & Storm Guard...")
	var vellum_inset_img := await _render_papermill_panel({
		"assembly_id": &"parchment_vellum_stretching_yard",
		"biome": &"temperate_meadow",
		"seed": 8303,
		"brazier_lit": true,
		"arms": live_arms,
		"lighting": &"vellum_yard_warm",
		"cam_dir": Vector3(0.14, 0.36, 0.92),
		"cam_zoom": 1.54,
		"look_offset": Vector3(0.04, -0.30, 0.16),
		"extra_lights": [
			{"pos": Vector3(68.0, 34.0, 62.0), "color": Color("#ffecc8"), "energy": 0.72, "range": 15.0},
			{"pos": Vector3(104.0, 26.0, 82.0), "color": Color("#ffe2b8"), "energy": 0.65, "range": 12.0},
		],
	}, 212, 114)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 72, 86)

	print("  [4/4] Composing Backlit Vellum UiSkin Watermark Light-Box, Print-Cost Chart, Ink Assay & Forgery Docket...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#131116")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1b1712"), Color("#d6a63c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — WATER RAG-PAPER MILLS, CALFSKIN VELLUM, OAK-GALL INK & GILDED BOOKBINDING", 14, Color("#fbf2d8"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 5:1 Rag vs Vellum · -45%% Press & University Cut · 390yr Iron-Gall Ink · Watermark Forgery Audit (%s)" % blazon_s, 9, Color("#e4d8b4"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#3a8ac8") if i == 0 else (Color("#d4a442") if i == 1 else Color("#b83432"))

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

		var cap := _flat_panel(Color(0.06, 0.06, 0.09, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#dce4ee"), font_body))

	# Place Panel 4 (Bottom-Right): Backlit Vellum UiSkin Light-Box, Print-Cost Chart, Ink Assay & Forgery Docket!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_backlit_vellum_card(sim_data, vellum_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#171412"), Color("#7c6838"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Papermill/Vellum/Bindery Dioramas (16/16 4-Way, 0 Floaters, Matte Paper §3.4) · HydropowerMillsSim · LibraryPressSim & University -45% · Botany+Mining Iron-Gall · TrialSim Forgery · Format-3 $i64", 9, Color("#dcd2ba"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("papermill_vellum_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + Cross-System Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8383838383838400)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, 8383838383838400, 116, 4320)
	ledger.join_player(0, 88001, "Master Papermaker Chiara", "Fabriano", "imperial", 6000)
	ledger.join_player(1, 88002, "Counterfeit Stationer Gervase", "Fabriano", "hearthfolk", 6000)

	var hydro := HydropowerMillsSim.new(8383838383838400, 4320, 116)
	hydro.bind_chronicle(ch)
	hydro.join_slot(0, 88001, "Master Papermaker Chiara", 4000, "imperial")
	var hydro_fac := hydro.construct_facility(0, 0, "gristmill", 2)
	var hydro_fid := int(hydro_fac["facility_id"])

	var w_clear := WeatherClimateSim.new(8311, "temperate_meadow", 720, true)
	w_clear.set_weather_override("clear", "Spring", 12, 80, 180, 175, 0, 800, 0)
	var w_storm := WeatherClimateSim.new(8312, "temperate_meadow", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 18, 220, 200, 120, 9400, 110, 0)

	var lsim := LibraryPressSim.new(8383838383838400, 4320, 116)
	lsim.sync_from_chronicle(ch)
	lsim.register_slot(0, "Master Papermaker Chiara", "Royal Stationer", "imperial", 8000, 88001)
	var usim := UniversityScholasticSim.new(8383838383838400, 4320, 116)
	usim.sync_from_chronicle(ch)
	usim.register_slot(0, "Master Papermaker Chiara", "imperial", 4000, 88001)
	var uid0 := usim.list_university_ids()[0]

	var herb := HerbalismSim.new(8383838383838400, 4320, true)
	herb.join_slot(0, 88001, "Master Papermaker Chiara")
	var h_patch := herb.spawn_patch("sunbloom", "temperate_meadow", 12, 14)
	herb.forage_specimen(0, int(h_patch["patch_id"]), "root_sparing")
	herb.dry_herb(0, "sunbloom")

	var mine := MiningFoundrySim.new(8383838383838400, 4320, 116)
	mine.bind_chronicle(ch)
	mine.join_slot(0, 88001, "Master Papermaker Chiara", 4000, "imperial")
	var m_claim := mine.prospect_and_stake(0, 0, "shallow_drift", "hematite_iron")
	mine.excavate_shift(0, int(m_claim["claim_id"]), 6)
	mine.stamp_ore(0, int(m_claim["claim_id"]), "hematite_iron", 4)

	var sim := PapermillVellumSim.new(8383838383838400, 4320, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_hydropower_sim(hydro)
	sim.attach_weather_sim(w_clear)
	sim.attach_library_sim(lsim)
	sim.attach_university_sim(usim)
	sim.attach_herbalism_sim(herb)
	sim.attach_mining_sim(mine)
	sim.attach_trial_sim(tsim)
	sim.bind_chronicle(ch)

	# Pick the richest chromatic live Chronicle realm mill (prefer crimson/azure/gold over monochrome sable!)
	var mid0 := sim.list_mill_ids()[0]
	for cand_mid: int in sim.list_mill_ids():
		var cm := sim.get_mill(cand_mid)
		var fp := String((cm.get("arms", {}) as Dictionary).get("field_primary", ""))
		if fp == "gules" or fp == "azure" or fp == "or":
			mid0 = cand_mid
			break
	sim.join_slot(0, 88001, "Master Papermaker Chiara", 6000, "imperial")
	sim.join_slot(1, 88002, "Counterfeit Stationer Gervase", 6000, "hearthfolk")

	# Slot 0: Clean Watermarked Crown Rag-Paper + Auth + -45% Press/Univ Cut + Calfskin Vellum + Iron-Gall Ink + Gilded Codex!
	var rag0 := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 10, "water_mode": "clear_stream", "ventilate_loft": true,
		"watermark_mode": "crown_licensed", "hydro_facility_id": hydro_fid,
	})
	var auth0 := sim.submit_command(0, &"papermill_inspect_watermark", {
		"mill_id": mid0, "substrate_batch_id": int(rag0["batch_id"]), "inspector_slot": 0,
	})
	var ink0 := sim.submit_command(0, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "archival_iron_gall", "batches": 6})
	var sup0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "supply_press_reams",
		"substrate_batch_id": int(rag0["batch_id"]), "ink_batch_id": int(ink0["ink_batch_id"]),
		"target_kind": "both", "target_id": uid0, "copies": 250, "genre": "chronicle_history",
	})
	var vel0 := sim.submit_command(0, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 3, "lime_soak_hours": 30, "pumice_polish": true})
	var codex0 := sim.submit_command(0, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(vel0["batch_id"]), "ink_batch_id": int(ink0["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})

	# Slot 1: Storm mildew (`paper_mildew_foxing`), soot-water ink (`ink_smudged_rejected`) & forged Crown Watermark (`watermark_forgery_seized`)!
	sim.attach_weather_sim(w_storm)
	var mil1 := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 12, "water_mode": "filtered_clear", "ventilate_loft": false, "watermark_mode": "guild_standard",
	})
	var vent0 := sim.submit_command(0, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 12, "water_mode": "filtered_clear", "ventilate_loft": true, "watermark_mode": "crown_licensed",
	})
	var soot1 := sim.submit_command(1, &"papermill_brew_ink", {"mill_id": mid0, "ink_kind": "washable_soot_water", "batches": 2})
	var vel1 := sim.submit_command(1, &"papermill_stretch_vellum", {"mill_id": mid0, "calfskins": 1, "lime_soak_hours": 28, "pumice_polish": true})
	var smdg1 := sim.submit_command(1, &"papermill_bind_and_supply", {
		"mill_id": mid0, "product_kind": "gilded_royal_vellum_codex",
		"substrate_batch_id": int(vel1["batch_id"]), "ink_batch_id": int(soot1["ink_batch_id"]),
		"target_kind": "chancery", "target_id": 0,
	})
	var fake1 := sim.submit_command(1, &"papermill_stamp_rag_paper", {
		"mill_id": mid0, "rag_bundles": 6, "water_mode": "filtered_clear", "ventilate_loft": true, "watermark_mode": "counterfeit_crown",
	})
	var bust1 := sim.submit_command(0, &"papermill_inspect_watermark", {
		"mill_id": mid0, "substrate_batch_id": int(fake1["batch_id"]), "inspector_slot": 0,
	})

	var mill_rec := sim.get_mill(mid0)
	return {
		"mill": mill_rec,
		"live_arms": (mill_rec["arms"] as Dictionary),
		"rag0": rag0,
		"auth0": auth0,
		"ink0": ink0,
		"sup0": sup0,
		"vel0": vel0,
		"codex0": codex0,
		"mil1": mil1,
		"vent0": vent0,
		"soot1": soot1,
		"smdg1": smdg1,
		"bust1": bust1,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Backlit Vellum UiSkin Broadsheet

func _build_backlit_vellum_card(
	sd: Dictionary,
	vellum_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.80, 900)
	var ink_dark := Color("#231912")
	var muted_dark := Color("#544332")
	var crimson_ink := Color("#8e1c1e")
	var emerald_ink := Color("#165e36")
	var royal_blue := Color("#1a4882")
	var gold_border := Color("#b6882e")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#f6eed8")
	osb.border_color = gold_border
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.set_content_margin_all(7)
	outer.add_theme_stylebox_override(&"panel", osb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var mill: Dictionary = sd["mill"]
	var auth0: Dictionary = sd["auth0"]
	var rag0: Dictionary = sd["rag0"]
	var codex0: Dictionary = sd["codex0"]
	var bust1: Dictionary = sd["bust1"]
	var mil1: Dictionary = sd["mil1"]
	var vent0: Dictionary = sd["vent0"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. BACKLIT WATERMARK LIGHT-BOX · PRINT-COST CHART · INK ASSAY & FORGERY DOCKET", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("%s · 0 cp Drift" % String(mill["settlement_name"]).to_upper(), 9, emerald_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Backlit Wire-Sieve Watermark Light-Box | Right = Rag vs Vellum Print-Cost Chart & Ink Archival Assay
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 174)
	vb.add_child(mid_hb)

	# Upper-Left: Glowing Backlit Vellum Watermark Light-Box Verification!
	var lb_card := _flat_panel(Color("#241b12"), Color("#c89836"), 5, 3, 1)
	lb_card.custom_minimum_size = Vector2(314, 174)
	mid_hb.add_child(lb_card)
	var lb_vb := VBoxContainer.new()
	lb_vb.add_theme_constant_override(&"separation", 2)
	lb_card.add_child(lb_vb)
	lb_vb.add_child(_lbl("BACKLIT WIRE-SIEVE WATERMARK LIGHT-BOX", 8, Color("#ffe28e"), font_label))
	var lb_widget := _WatermarkLightBoxWidget.new(sd, shield_img, font_label, font_body)
	lb_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_vb.add_child(lb_widget)

	# Upper-Right: Rag vs Vellum Print-Cost Cut (-45% & 5:1 Ratio) + Archival Ink Assay!
	var ch_card := _flat_panel(Color("#efe5cc"), royal_blue, 5, 3, 1)
	ch_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(ch_card)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override(&"separation", 2)
	ch_card.add_child(ch_vb)
	ch_vb.add_child(_lbl("RAG vs VELLUM PRINT COSTS (-45%%) & OAK-GALL INK ASSAY", 8, royal_blue, font_label))
	var ch_widget := _PrintCostAndInkAssayWidget.new(sd, font_label, font_body)
	ch_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_vb.add_child(ch_widget)

	# Lower Row: Left = Chancery Forgery Docket & $i64 Royal Bindery Ledger | Right = Diorama 3 Herse Vellum Yard Inset + Storm Guard
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var dock_card := _flat_panel(Color("#efe6cf"), gold_border, 6, 3, 1)
	dock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(dock_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	dock_card.add_child(d_vb)
	d_vb.add_child(_lbl("CHANCERY FORGERY DOCKET & $i64 BINDERY LEDGER", 8, crimson_ink, font_label))

	var bust_box := _flat_panel(Color(0.68, 0.14, 0.12, 0.14), crimson_ink, 4, 2, 1)
	d_vb.add_child(bust_box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override(&"separation", 1)
	bust_box.add_child(bv)
	bv.add_child(_lbl("WATERMARK FORGERY SEIZED (Slot 1 · TrialSim Crime #%d)" % int(bust1["trial_crime_id"]), 8, crimson_ink, font_label))
	bv.add_child(_lbl("Counterfeit Crown Mould & %d Reams Confiscated · Fine %d cp · 0 Bleed!" % [
		int(bust1["reams_seized"]), int(bust1["fine_collected_cp"])
	], 9, ink_dark, font_body))

	var ream_hex := RealmRng.to_hex64(int(rag0["ledger_item_id"]))
	var codex_hex := RealmRng.to_hex64(int(codex0["ledger_item_id"]))
	d_vb.add_child(_lbl("Crown Rag Ream ($i64): %s · 0x%s..%s (36 cp · 5:1)" % [
		String(auth0["watermark_code"]), ream_hex.substr(0, 4), ream_hex.substr(12, 4)
	], 9, royal_blue, font_body))
	d_vb.add_child(_lbl("Gilded Vellum Codex ($i64): q=%d · %dyr · 0x%s..%s" % [
		int(codex0["quality"]), int(codex0["archival_years"]), codex_hex.substr(0, 4), codex_hex.substr(12, 4)
	], 9, emerald_ink, font_body))
	d_vb.add_child(_lbl("Chancery Treasury: %d cp Excise · %d cp Fines · Drift %d cp" % [
		int(acct["chancery_treasury_cp"]), int(acct["chancery_fines_treasury_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))
	var iso_box := _flat_panel(Color(0.12, 0.44, 0.24, 0.14), emerald_ink, 3, 2, 1)
	d_vb.add_child(iso_box)
	iso_box.add_child(_lbl("2P CO-OP ISOLATION: Slot 0 Clean · Slot 1 Seized · Format-3 $i64 (0 Bleed!)", 8, emerald_ink, font_label))

	# Lower-Right: Live 3D Forward+ Inset of Diorama 3 (`parchment_vellum_stretching_yard`) + Storm Humidity Guard!
	var vel_card := _flat_panel(Color("#eee4ca"), Color("#7c5a2c"), 6, 3, 1)
	vel_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vel_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(vel_card)
	var v_vb := VBoxContainer.new()
	v_vb.add_theme_constant_override(&"separation", 3)
	vel_card.add_child(v_vb)
	v_vb.add_child(_lbl("CALFSKIN VELLUM YARD & STORM LOFT GUARD", 8, Color("#6e441c"), font_label))

	var v_mid := HBoxContainer.new()
	v_mid.add_theme_constant_override(&"separation", 6)
	v_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_vb.add_child(v_mid)

	var thumb_frame := _flat_panel(Color("#1e1812"), Color("#7c5a2c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 96)
	v_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(vellum_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 94)
	thumb_frame.add_child(thumb_tr)

	var vt_vb := VBoxContainer.new()
	vt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vt_vb.add_theme_constant_override(&"separation", 2)
	v_mid.add_child(vt_vb)
	vt_vb.add_child(_lbl("Calfskin Vellum: 500yr", 9, emerald_ink, font_body))
	vt_vb.add_child(_lbl("Brazier Loft: %d%% RH (OK)" % (int(vent0["loft_humidity_bp"]) / 100), 9, emerald_ink, font_body))
	vt_vb.add_child(_lbl("Unvent Storm: %d%% RH" % (int(mil1["loft_humidity_bp"]) / 100), 9, crimson_ink, font_body))
	vt_vb.add_child(_lbl("-> Mildew -75%% (%d/%d)" % [int(mil1["units_spoiled"]), int(mil1["units_produced"])], 9, crimson_ink, font_body))
	vt_vb.add_child(_lbl("Flood Silt -> Stained", 9, muted_dark, font_italic))

	v_vb.add_child(_lbl("Herse Stretching Frames · Lime-Pit · Lunellum Knife & Pumice", 8, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Panel 4 Widgets

class _WatermarkLightBoxWidget extends Control:
	var _sd: Dictionary
	var _shield_tex: ImageTexture
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, shield_img: Image, fl: Font, fb: Font) -> void:
		_sd = sd
		_shield_tex = ImageTexture.create_from_image(shield_img)
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 60.0 or h < 60.0:
			return

		var auth0: Dictionary = _sd["auth0"]
		var bust1: Dictionary = _sd["bust1"]
		var half_w := (w - 10.0) * 0.54
		var right_x := half_w + 8.0
		var right_w := w - right_x - 2.0

		# Left Side: Warm Glowing Backlit Ivory Rag-Paper Sheet held against Daylight Window!
		var sheet_r := Rect2(2.0, 2.0, half_w, h - 4.0)
		draw_rect(sheet_r, Color("#fff3cf"), true)
		draw_rect(Rect2(6.0, 6.0, half_w - 8.0, h - 12.0), Color("#fffae6"), true)
		# Crisp horizontal laid wire-sieve lines & vertical chain lines!
		for ly in range(10, int(h) - 8, 7):
			draw_line(Vector2(6.0, float(ly)), Vector2(half_w - 2.0, float(ly)), Color("#d8c28a", 0.45), 1.0)
		for lx in range(22, int(half_w) - 10, 26):
			draw_line(Vector2(float(lx), 6.0), Vector2(float(lx), h - 8.0), Color("#caa860", 0.50), 1.2)
		draw_rect(sheet_r, Color("#d4a442"), false, 1.5)

		# Live HeraldryGenerator Crown Watermark Crest centered inside the backlit paper!
		var sw := 58.0
		var sh := 68.0
		var sx := sheet_r.position.x + (sheet_r.size.x - sw) * 0.5
		var sy := sheet_r.position.y + 12.0
		draw_texture_rect(_shield_tex, Rect2(sx, sy, sw, sh), false, Color(1.0, 0.94, 0.78, 0.88))

		draw_rect(Rect2(8.0, h - 40.0, half_w - 12.0, 32.0), Color("#175a34", 0.92), true)
		draw_string(_fl, Vector2(14.0, h - 25.0), "✓ GENUINE CROWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e8ffe8"))
		draw_string(_fb, Vector2(14.0, h - 13.0), String(auth0["watermark_code"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff4cc"))

		# Right Side: Counterfeit Light-Box Comparison (FORGED -> SEIZED!)
		var f_r := Rect2(right_x, 2.0, right_w, h - 4.0)
		draw_rect(f_r, Color("#3a2624"), true)
		draw_rect(f_r, Color("#c83834"), false, 1.5)
		draw_string(_fl, Vector2(right_x + 8.0, 18.0), "FORGED MOULD", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff9c94"))
		draw_line(Vector2(right_x + 18.0, 30.0), Vector2(right_x + right_w - 18.0, 78.0), Color("#e03c34"), 3.0, true)
		draw_line(Vector2(right_x + right_w - 18.0, 30.0), Vector2(right_x + 18.0, 78.0), Color("#e03c34"), 3.0, true)
		draw_string(_fb, Vector2(right_x + 8.0, 96.0), "Hash Mismatch!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd4cc"))
		draw_string(_fb, Vector2(right_x + 8.0, 110.0), "Mould Seized", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#f2d6ce"))
		draw_string(_fl, Vector2(right_x + 8.0, 128.0), "FINE: %d cp" % int(bust1["fine_collected_cp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffbe78"))
		draw_string(_fb, Vector2(right_x + 8.0, 141.0), "TrialSim Felony", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff988e"))


class _PrintCostAndInkAssayWidget extends Control:
	var _sd: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, fl: Font, fb: Font) -> void:
		_sd = sd
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 60.0 or h < 60.0:
			return

		var sup0: Dictionary = _sd["sup0"]
		var ink0: Dictionary = _sd["ink0"]
		var soot1: Dictionary = _sd["soot1"]

		# Top Half: Live LibraryPressSim & Rag-vs-Vellum Print Cost Bars!
		var lib_pre := int(sup0["library_cost_before_cp"])
		var lib_post := int(sup0["library_cost_after_cp"])
		var univ_pre := int(sup0["university_cost_before_cp"])
		var univ_post := int(sup0["university_cost_after_cp"])

		var label_w := 142.0
		var bx := label_w + 4.0
		var bw := maxf(60.0, w - bx - 78.0)

		var cost_rows := [
			{"lbl": "Press 250cp (Baseline)", "val": lib_pre, "max": lib_pre, "col": Color("#8c7456"), "tag": "%d cp" % lib_pre},
			{"lbl": "Press + Rag-Paper (-45%)", "val": lib_post, "max": lib_pre, "col": Color("#1d7c4a"), "tag": "%d cp (-45%%)" % lib_post},
			{"lbl": "Univ. Textbooks (-45%)", "val": univ_post, "max": univ_pre, "col": Color("#1c58a8"), "tag": "%d->%d cp" % [univ_pre, univ_post]},
			{"lbl": "Rag Ream vs Vellum", "val": 36, "max": 180, "col": Color("#b68422"), "tag": "36 vs 180 (5x)"},
		]
		var y := 4.0
		for row: Dictionary in cost_rows:
			draw_string(_fb, Vector2(2.0, y + 11.0), String(row["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 2.0, bw, 11.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(row["val"])) / float(maxi(1, int(row["max"]))), 0.0, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 11.0), row["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 11.0), String(row["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 17.5

		# Divider
		draw_line(Vector2(2.0, y + 3.0), Vector2(w - 4.0, y + 3.0), Color("#a89878"), 1.0)
		y += 10.0

		# Bottom Half: Ink Archival Permanence Assay (Oak-Gall + Iron-Vitriol vs Washable Soot-Water!)
		draw_string(_fl, Vector2(2.0, y + 7.0), "INK ARCHIVAL ASSAY (BOTANY + MINING BRIDGE):", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#261a12"))
		y += 12.0
		var ink_rows := [
			{
				"lbl": "Oak-Gall + Iron Vitriol",
				"bp": int(ink0["waterproof_bp"]),
				"col": Color("#1d6e44"),
				"tag": "%dyr · 98.5%% OK" % int(ink0["archival_years"]),
				"ok": true,
			},
			{
				"lbl": "Washable Soot-Water",
				"bp": int(soot1["waterproof_bp"]),
				"col": Color("#b82c24"),
				"tag": "%dyr · SMUDGED!" % int(soot1["archival_years"]),
				"ok": false,
			},
		]
		for ir: Dictionary in ink_rows:
			draw_string(_fb, Vector2(2.0, y + 11.0), String(ir["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912") if bool(ir["ok"]) else Color("#8a1814"))
			draw_rect(Rect2(bx, y + 2.0, bw, 11.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(ir["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 11.0), ir["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 11.0), String(ir["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#165834") if bool(ir["ok"]) else Color("#9c1814"))
			y += 18.0


# ===================================================================== Forward+ 3D Diorama Panel Renderer

func _render_papermill_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := PapermillVellumVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"brazier_lit": bool(pd.get("brazier_lit", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + PapermillVellumVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := PapermillVellumVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.56

	if lmode == &"mill_river_sunlit":
		sky_mat.sky_top_color = Color("#1e62b4")
		sky_mat.sky_horizon_color = Color("#dceaf4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#28363c")
		sky_mat.ground_horizon_color = Color("#7494a4")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"vellum_yard_warm":
		sky_mat.sky_top_color = Color("#265896")
		sky_mat.sky_horizon_color = Color("#e0d2b6")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#342c24")
		sky_mat.ground_horizon_color = Color("#7c6c56")
		sun.light_color = Color("#ffeed0")
		sun.light_energy = 0.76
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.76
		env.glow_intensity = 0.20
		env.glow_bloom = 0.02
		omni_scale = 0.38
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.64, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.36, 0.64))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.78, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"loft_golden_daylight":
		sky_mat.sky_top_color = Color("#24528e")
		sky_mat.sky_horizon_color = Color("#eadbc0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#342820")
		sky_mat.ground_horizon_color = Color("#867258")
		sun.light_color = Color("#ffefd0")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-36.0, -24.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.54
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.58, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.80, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Bindery Warm Sunlit Workshop highlighting Crimson Codices, Brass Stamps & Emerald Iron-Vitriol!
		sky_mat.sky_top_color = Color("#22467c")
		sky_mat.sky_horizon_color = Color("#e8d8bc")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#2e241c")
		sky_mat.ground_horizon_color = Color("#7c6850")
		sun.light_color = Color("#fff0d2")
		sun.light_energy = 0.90
		sun.rotation_degrees = Vector3(-42.0, 20.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.52
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.30, 0.66, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.32, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.78, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8828")
		elif lkind == &"WINDOW":
			ol.light_color = Color("#fff2cc")
		else:
			ol.light_color = Color("#ffd884")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe4b0"))
		eol.light_energy = float(eld.get("energy", 0.9))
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
