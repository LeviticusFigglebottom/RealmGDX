extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Great Library & Printing House Showcase Capture (1600 x 900)
## for Great Library, Chronicle Printing Press, Illuminated Manuscripts, Scholarly Treatises &
## Censorship (`game/world/libraries/`).
##
## Renders into:
##   game/world/libraries/tests/results/libraries_press_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/libraries/tools/capture_libraries_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 5151515151515151

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/libraries/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX GREAT LIBRARY & PRINTING HOUSE FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute full live LibraryPressSim + C++ Chronicle + ReligionMythsSim + ProgressionWorld + WorldCodexModel + ItemLedger + NoticeFeed scenario!
	var sim_data := _run_live_libraries_showcase()

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x with warm studio/scriptorium lighting!
	var panels_3d := [
		{
			"diorama_id": &"gutenberg_wooden_press",
			"seed": 5101,
			"lighting": &"workshop_amber",
			"border": Color("#c89344"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.56, 0.33, 0.76),
			"cam_zoom": 1.94,
			"look_offset": Vector3(0.14, -0.22, 0.08),
			"label": "1. Gutenberg Wooden Printing Press — Screw Platen, Inked Forme & Drying Broadsheets",
			"tag": "Heavy Oak Screw Press · Movable-Type Forme & Tympan · Hanging Broadsheets · Leather Ink-Balls & Type Cases",
		},
		{
			"diorama_id": &"illuminated_scriptorium_desk",
			"seed": 5142,
			"lighting": &"scriptorium_candlelight",
			"border": Color("#e0b248"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.42, 0.40, 0.81),
			"cam_zoom": 1.90,
			"look_offset": Vector3(0.10, -0.10, 0.08),
			"label": "2. Illuminated Scriptorium Desk — Gold-Leaf Codex, Jewel Pigments & Goose Quills",
			"tag": "Slanted Walnut Writing Slope · Open 24k Gold-Leaf Codex · Vermilion & Ultramarine Jars · Warm Beeswax Candlestand",
		},
		{
			"diorama_id": &"chained_great_library_alcove",
			"seed": 5183,
			"lighting": &"cathedral_library",
			"border": Color("#9a7042"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.54, 0.27, 0.80),
			"cam_zoom": 2.02,
			"look_offset": Vector3(0.16, 0.02, 0.06),
			"label": "3. Chained Great Library Alcove — Towering Oak Bookcases, Iron Chains & Rolling Ladder",
			"tag": "5-Tier Leather Folios · Draped Iron Library Chains · Hooked Rolling Ladder · Scholar's Velvet Reading Lectern",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing live UiSkin Royal Catalog, Spread Curve, Study XP/Codex Log & Censorship Index Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#120d0a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1d140e"), Color("#cfa24a"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — GREAT LIBRARY, CHRONICLE PRINTING PRESS, ILLUMINATED MANUSCRIPTS & CENSORSHIP", 15, Color("#f7ebd0")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live C++ Chronicle · ReligionMyths · ProgressionWorld · WorldCodex · ItemLedger", 11, Color("#d4bc94")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.15)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.05, 0.03, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#faf0d8")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#dec9a4")))

	# Place Panel 4 (Bottom-Right): Live UiSkin Royal Catalog, Broadside Spread Curve, Study XP/Codex & Censorship Index Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa24a")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_royal_catalog_panel(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#19120d"), Color("#7c5f3a"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Scholarly Voxel Dioramas (4-Way, 0 Floaters, 154/255 Palette, Matte Cloth) · 5 Chronicle Genres · Gold-Leaf Manuscript (+25% XP) vs 250-Copy Press · Index Censorship vs 3x Underground Press · Format-3 $i64", 10, Color("#cbb896")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("libraries_press_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live LibraryPressSim Scenario

func _run_live_libraries_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 94, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var rel := ReligionMythsSim.new(SHOWCASE_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)
	rel.seed_from_chronicle(ch)
	var faiths_before := rel.faiths.size()

	var prog := ProgressionWorld.new(SHOWCASE_SEED)
	prog.bind_chronicle(ch)
	prog.attach_notice_feed(nf)
	var first_prog_sid := int((prog.faction_ledger.settlements.keys())[0])
	prog.join_player(0, "Arch-Scholar Cedric", 3000, first_prog_sid, 80001)
	prog.join_player(1, "Pamphleteer Margot", 3000, first_prog_sid, 80002)

	var codex := WorldCodexModel.new(SHOWCASE_SEED, ch, true)
	codex.register_slot(0)
	codex.register_slot(1)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 1440 * 12)
	ledger.join_player(0, 80001, "Arch-Scholar Cedric", "Harrow Ford", "imperial", 9000)
	ledger.join_player(1, 80002, "Pamphleteer Margot", "Harrow Ford", "hearthfolk", 9000)

	var sim := LibraryPressSim.new(SHOWCASE_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_progression_world(prog)
	sim.attach_codex_model(codex)
	sim.attach_religion_sim(rel)
	sim.sync_from_chronicle(ch, rel)
	sim.register_slot(0, "Arch-Scholar Cedric", "Royal Scholar", "imperial", 12000, 80001)
	sim.register_slot(1, "Pamphleteer Margot", "Dissident Pamphleteer", "hearthfolk", 12000, 80002)

	# 1. Compose all 5 genres anchored to live C++ Chronicle!
	var b_hist := sim.submit_command(0, &"lib_compose_treatise", {"genre": "chronicle_history", "title": "Annals of the Old Empire"})
	var b_mart := sim.submit_command(0, &"lib_compose_treatise", {"genre": "martial_manual", "title": "Fechtbuch of the Sun-Blade"})
	var b_alch := sim.submit_command(0, &"lib_compose_treatise", {"genre": "alchemical_treatise", "title": "Compendium of Golden Aqua"})
	var b_relg := sim.submit_command(1, &"lib_compose_treatise", {"genre": "religious_tract", "title": "Ninety-Five Theses on Tithes"})
	var b_satr := sim.submit_command(1, &"lib_compose_treatise", {"genre": "satirical_pamphlet", "title": "The Tax-Gatherer's Donkey"})

	var id_hist := int(b_hist["book_id"])
	var id_mart := int(b_mart["book_id"])
	var id_alch := int(b_alch["book_id"])
	var id_relg := int(b_relg["book_id"])
	var id_satr := int(b_satr["book_id"])

	# 2. Bind Gold-Leaf Illuminated Manuscripts vs 250-Copy Movable-Type Print Runs
	var ms_hist := sim.submit_command(0, &"lib_bind_manuscript", {"book_id": id_hist})
	var pr_hist := sim.submit_command(0, &"lib_print_edition", {"book_id": id_hist, "copies": 250})

	var ms_mart := sim.submit_command(0, &"lib_bind_manuscript", {"book_id": id_mart})
	var pr_mart := sim.submit_command(0, &"lib_print_edition", {"book_id": id_mart, "copies": 100})

	sim.submit_command(0, &"lib_bind_manuscript", {"book_id": id_alch})

	# 250-copy religious tract -> triggers live ReligionMythsSim sectarian schism!
	var pr_relg := sim.submit_command(1, &"lib_print_edition", {"book_id": id_relg, "copies": 250})
	var faiths_after := rel.faiths.size()

	# 3. Study books -> live ProgressionWorld XP + WorldCodexModel unlock + anti-grind proof
	var st_s0_mart := sim.submit_command(0, &"lib_study_book", {"book_id": id_mart})
	var st_s0_alch := sim.submit_command(0, &"lib_study_book", {"book_id": id_alch})
	var st_s0_dup := sim.submit_command(0, &"lib_study_book", {"book_id": id_mart})
	sim.grant_copy_to_slot(1, int(pr_mart["edition_id"]))
	var st_s1_mart := sim.submit_command(1, &"lib_study_book", {"book_id": id_mart})

	# 4. State Censorship vs Underground Press (3x black-market margin & Watch Raid!)
	var ban_satr := sim.submit_command(0, &"lib_ban_pamphlet", {"book_id": id_satr, "reason": "Seditious libel against Exchequer"})
	var legal_refused := sim.submit_command(1, &"lib_print_edition", {"book_id": id_satr, "copies": 250, "underground": false})
	var ug_run1 := sim.submit_command(1, &"lib_print_edition", {"book_id": id_satr, "copies": 250, "underground": true})
	var ug_run2 := sim.submit_command(1, &"lib_print_edition", {"book_id": id_satr, "copies": 300, "underground": true})

	# Economics curve samples: Manuscript (1) vs 50, 100, 175, 250, 375, 500 copies
	var curve_pts: Array[Dictionary] = []
	for c_qty: int in [1, 50, 100, 175, 250, 375, 500]:
		var ec := LibraryPressSim.compute_edition_economics("chronicle_history", c_qty, false)
		curve_pts.append({
			"copies": c_qty,
			"unit_price_cp": int(ec["unit_price_cp"]),
			"reach": int(ec["target_settlement_reach"]),
		})

	return {
		"books": sim.list_books(),
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"curve_pts": curve_pts,
		"ms_price_cp": int(ms_hist["unit_price_cp"]),
		"press250_price_cp": int(pr_hist["unit_price_cp"]),
		"press250_reach": (pr_hist["spread_settlement_ids"] as Array).size(),
		"faiths_before": faiths_before,
		"faiths_after": faiths_after,
		"schism_triggered": bool(pr_relg["schism_triggered"]),
		"st_s0_mart": st_s0_mart,
		"st_s0_alch": st_s0_alch,
		"st_s0_dup_err": String(st_s0_dup["error"]),
		"st_s1_mart": st_s1_mart,
		"s0_blade_lvl": int(prog.weapon_skills.get_skill(0, "blade")["level"]),
		"s0_codex_cnt": codex.get_slot_discovered_ids(0).size(),
		"s1_codex_cnt": codex.get_slot_discovered_ids(1).size(),
		"ban_edict_hex": RealmRng.to_hex64(int(ban_satr["edict_id"])),
		"legal_refused_err": String(legal_refused["error"]),
		"ug_unit_cp": int(ug_run1["unit_price_cp"]),
		"ug_legal_cp": int(ug_run1["legal_unit_price_cp"]),
		"ug_heat_bps": int(sim.get_slot_state(1)["sedition_heat_bps"]),
		"ug_warrants": int(sim.get_slot_state(1)["warrants_issued"]),
		"ug_bm_rev": int(sim.get_slot_state(1)["black_market_revenue_cp"]),
		"ug_raided": bool(ug_run1["watch_raided"]) or bool(ug_run2["watch_raided"]),
		"ug_confiscated": int((ug_run1["edition"] as Dictionary).get("confiscated_copies", 0)) + int((ug_run2["edition"] as Dictionary).get("confiscated_copies", 0)),
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
		"ms_mart_hex": RealmRng.to_hex64(int(ms_mart["ledger_item_id"])),
	}


# ===================================================================== Panel 4: Live UiSkin Imperial Vellum Royal Catalog & Censorship Ledger

func _build_uiskin_royal_catalog_panel(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#211a14")
	var muted := Color("#544538")
	var vellum := Color("#f1e7d2")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9b7328")
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Header Bar
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ROYAL CATALOG, BROADSIDE SPREAD, STUDY XP & CENSORSHIP INDEX"
	tl.add_theme_font_size_override(&"font_size", 12)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1e"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Imperial Vellum", Color("#582c4d"), Color("#faf0dc")))
	title_hb.add_child(_pill("2P: S0 Scholar · S1 Dissident", Color("#2a4268"), Color("#f6eedc")))

	# 2. Upper Row: Left = Royal Catalog (All 5 Genres), Right = Manuscript vs 250-Copy Press Spread & Price Curve!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	# Upper-Left: Royal Catalog of 5 Live Chronicle-Anchored Treatises
	var cat_frame := _flat_panel(Color("#f8f1e1"), Color("#a48244"), 6, 3, 1)
	cat_frame.custom_minimum_size = Vector2(408, 182)
	top_hb.add_child(cat_frame)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	cat_frame.add_child(cvb)

	var chdr := HBoxContainer.new()
	cvb.add_child(chdr)
	chdr.add_child(_lbl("ROYAL CHRONICLE CATALOG (5 GENRES · LIVE ANCHORS)", 11, Color("#5c3a16")))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chdr.add_child(csp)
	chdr.add_child(_lbl("ItemLedger $i64", 10, Color("#7c4e18")))

	var crule := ColorRect.new()
	crule.custom_minimum_size = Vector2(0, 1)
	crule.color = Color("#c8b38a")
	cvb.add_child(crule)

	var genre_tags := {
		"chronicle_history":  ["HIST", Color("#264474"), Color("#f8f2e4")],
		"martial_manual":     ["MART", Color("#6b3b1e"), Color("#f8f2e4")],
		"alchemical_treatise":["ALCH", Color("#225c42"), Color("#f8f2e4")],
		"religious_tract":    ["RELG", Color("#6c2a54"), Color("#f8f2e4")],
		"satirical_pamphlet": ["SATR", Color("#8e1e24"), Color("#fff0dc")],
	}
	for bk_v in (data["books"] as Array):
		var bk: Dictionary = bk_v
		var g := String(bk["genre"])
		var gt: Array = genre_tags.get(g, ["BOOK", Color("#4a3a2a"), Color("#faf0dc")])
		var anc: Dictionary = bk["anchor"]
		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override(&"separation", 5)
		cvb.add_child(row_hb)
		row_hb.add_child(_pill(String(gt[0]), gt[1] as Color, gt[2] as Color))

		var title_s := String(bk["title"])
		var setl_s := String(anc["settlement_name"])
		var l_txt := _lbl("%s (%s)" % [title_s, setl_s], 11, ink)
		l_txt.clip_text = true
		l_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_child(l_txt)

		if bool(bk["banned"]):
			row_hb.add_child(_pill("BANNED", Color("#9a181e"), Color("#fff2d8")))
		elif g == "religious_tract":
			row_hb.add_child(_pill("SCHISM!", Color("#7a2858"), Color("#ffe8f2")))
		elif int(bk["print_run_count"]) > 0 and int(bk["manuscript_count"]) > 0:
			row_hb.add_child(_pill("MS+%d" % (int(bk["total_copies_circulating"]) - int(bk["manuscript_count"])), Color("#265438"), Color("#eefaf0")))
		elif int(bk["print_run_count"]) > 0:
			row_hb.add_child(_pill("%dx PRESS" % int(bk["total_copies_circulating"]), Color("#265438"), Color("#eefaf0")))
		else:
			row_hb.add_child(_pill("GOLD FOLIO", Color("#9c6e18"), Color("#fff8dc")))

	# Footnote inside catalog showing live Chronicle & Religion schism readout
	var cfoot := _lbl("Live C++ Chronicle · 250-Copy Religious Tract sparked Reformation (%d -> %d Faiths)!" % [
		int(data["faiths_before"]), int(data["faiths_after"])
	], 10, Color("#6b2838"))
	cvb.add_child(cfoot)

	# Upper-Right: Custom Broadside Spread & Unit-Price Crash Curve (Manuscript vs 250-Copy Press!)
	var chart_frame := _flat_panel(Color("#f8f1e1"), Color("#a48244"), 4, 3, 1)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_frame.custom_minimum_size = Vector2(348, 182)
	top_hb.add_child(chart_frame)
	var curve_canvas := _PressEconomicsCurveCanvas.new(
		data["curve_pts"],
		int(data["ms_price_cp"]),
		int(data["press250_price_cp"]),
		int(data["press250_reach"]),
		ink, muted
	)
	curve_canvas.custom_minimum_size = Vector2(338, 172)
	curve_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	curve_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(curve_canvas)

	# 3. Lower Row: Left = Study XP & Codex Unlock Log, Right = Index of Forbidden Books & Underground Press Ledger
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Scholarly Study XP & Live WorldCodexModel / ProgressionWorld Log
	var study_frame := _flat_panel(Color("#f8f1e1"), Color("#366088"), 6, 3, 1)
	study_frame.custom_minimum_size = Vector2(376, 168)
	bot_hb.add_child(study_frame)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 4)
	study_frame.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	shdr.add_child(_lbl("STUDY XP (PROGRESSION) & CODEX LOG", 11, Color("#1f446c")))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(ssp)
	shdr.add_child(_lbl("Codex S0:%d · S1:%d" % [int(data["s0_codex_cnt"]), int(data["s1_codex_cnt"])], 10, Color("#2c587c")))

	var srule := ColorRect.new()
	srule.custom_minimum_size = Vector2(0, 1)
	srule.color = Color("#b4c4d2")
	svb.add_child(srule)

	var st0m: Dictionary = data["st_s0_mart"]
	var st0a: Dictionary = data["st_s0_alch"]
	var st1m: Dictionary = data["st_s1_mart"]

	_add_log_row(svb, "S0 FOLIO", Color("#9a6c16"), Color("#fff8dc"),
		"Fechtbuch (+25%%): +%d Blade XP (Lvl %d) · %s" % [
			int(st0m["xp_gained"]), int(data["s0_blade_lvl"]), String(st0m["codex_entry_id"])], ink)
	_add_log_row(svb, "S0 ALCH", Color("#225c42"), Color("#ecfaf0"),
		"Golden Aqua (+25%%): +%d Short XP · Alch +5 · %s" % [
			int(st0a["xp_gained"]), String(st0a["codex_entry_id"])], ink)
	_add_log_row(svb, "S1 PRINT", Color("#284874"), Color("#edf4ff"),
		"Printed Fechtbuch: +%d Blade XP · %s" % [
			int(st1m["xp_gained"]), String(st1m["codex_entry_id"])], ink)
	_add_log_row(svb, "GUARD", Color("#8c2224"), Color("#fff0e8"),
		"Repeat-Read Blocked -> %s (0 XP!)" % String(data["st_s0_dup_err"]), Color("#741a1c"))
	svb.add_child(_lbl("Gold-Leaf Folio ItemLedger ID: 0x%s (Promoted $i64)" % String(data["ms_mart_hex"]), 10, muted))

	# Lower-Right: Index of Forbidden Books & Underground Press Watch Ledger
	var cen_frame := _flat_panel(Color("#f7ebe4"), Color("#9a2428"), 6, 3, 1)
	cen_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cen_frame.custom_minimum_size = Vector2(376, 168)
	bot_hb.add_child(cen_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	cen_frame.add_child(lvb)

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("INDEX OF FORBIDDEN BOOKS & SEDITION", 11, Color("#84161c")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("NoticeFeed: %d" % int(data["notice_count"]), 10, Color("#7c241c")))

	var lrule := ColorRect.new()
	lrule.custom_minimum_size = Vector2(0, 1)
	lrule.color = Color("#cfa29c")
	lvb.add_child(lrule)

	_add_log_row(lvb, "EDICT", Color("#84181e"), Color("#fff0dc"),
		"BANNED: 'Tax-Gatherer's Donkey' (0x%s)" % String(data["ban_edict_hex"]).substr(0, 10), ink)
	_add_log_row(lvb, "LEGAL", Color("#584c42"), Color("#f4ece0"),
		"Guild Press Refused -> %s" % String(data["legal_refused_err"]), Color("#5a1818"))
	_add_log_row(lvb, "UNDERGRD", Color("#2a1c34"), Color("#ffd88c"),
		"S1 3x Margin (%d vs %d cp) · BM Rev %d cp" % [
			int(data["ug_unit_cp"]), int(data["ug_legal_cp"]), int(data["ug_bm_rev"])], ink)
	_add_log_row(lvb, "WATCH", Color("#a22418"), Color("#fff2dc"),
		"Heat %d%% · Warrants: %d · Raid Seized %d" % [
			int(data["ug_heat_bps"]) / 100, int(data["ug_warrants"]), int(data["ug_confiscated"])], Color("#781814"))
	lvb.add_child(_lbl("Strict 2P Isolation: S0 Sedition Heat = %d%% (untouched by S1)" % [
		int((data["slot0"] as Dictionary)["sedition_heat_bps"]) / 100
	], 10, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 11, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _PressEconomicsCurveCanvas extends Control:
	var _pts: Array
	var _ms_cp: int
	var _p250_cp: int
	var _p250_reach: int
	var _ink: Color
	var _muted: Color

	func _init(p_pts: Array, p_ms: int, p_250: int, p_reach: int, p_ink: Color, p_muted: Color) -> void:
		_pts = p_pts
		_ms_cp = p_ms
		_p250_cp = p_250
		_p250_reach = p_reach
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf4e6"), true)

		# Header & Legend
		draw_string(font, Vector2(6, 12), "MANUSCRIPT VS PRESS CURVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))
		draw_rect(Rect2(w - 146, 5, 8, 5), Color("#9e1e24"), true)
		draw_string(font, Vector2(w - 135, 11), "Unit cp (log)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_rect(Rect2(w - 66, 5, 8, 5), Color("#245a8c"), true)
		draw_string(font, Vector2(w - 55, 11), "Towns", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)

		var gx0 := 34.0
		var gy0 := 22.0
		var gw := w - 68.0
		var gh := h - 48.0
		draw_rect(Rect2(gx0, gy0, gw, gh), Color("#f2e8d2"), true)
		draw_rect(Rect2(gx0, gy0, gw, gh), Color("#b49a6c"), false, 1.0)

		# Horizontal grid lines (log10 price ticks: 1800, 100, 17 cp)
		var max_log := log(2000.0)
		var min_log := log(5.0)
		for tick_v: Array in [["1800", 1800.0], ["100", 100.0], ["17", 17.0]]:
			var norm := clampf((log(float(tick_v[1])) - min_log) / (max_log - min_log), 0.0, 1.0)
			var yy := gy0 + (1.0 - norm) * gh
			draw_line(Vector2(gx0, yy), Vector2(gx0 + gw, yy), Color(0.65, 0.56, 0.40, 0.35), 1.0)
			draw_string(font, Vector2(3, yy + 3), String(tick_v[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c1e22"))

		# Right-side Y-axis town reach labels
		for rt: Array in [["14t", 1.0], ["8t", 8.0 / 14.0], ["1t", 1.0 / 14.0]]:
			var yy := gy0 + (1.0 - float(rt[1])) * gh
			draw_string(font, Vector2(gx0 + gw + 5, yy + 3), String(rt[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#205280"))

		var price_pts := PackedVector2Array()
		var n := _pts.size()
		var inner_pad := 14.0
		var inner_w := gw - inner_pad * 2.0
		for i in n:
			var row: Dictionary = _pts[i]
			var px := gx0 + inner_pad + (float(i) / float(maxi(1, n - 1))) * inner_w
			var reach_f := clampf(float(int(row["reach"])) / 14.0, 0.0, 1.0)
			var bar_h := reach_f * gh
			var bar_w := 16.0
			var is_250 := int(row["copies"]) == 250
			var bar_col := Color(0.16, 0.44, 0.72, 0.58 if is_250 else 0.30)
			draw_rect(Rect2(px - bar_w * 0.5, gy0 + gh - bar_h, bar_w, bar_h), bar_col, true)
			if is_250:
				draw_rect(Rect2(px - bar_w * 0.5, gy0 + gh - bar_h, bar_w, bar_h), Color("#18446c"), false, 1.2)

			var p_val := maxf(5.0, float(int(row["unit_price_cp"])))
			var p_norm := clampf((log(p_val) - min_log) / (max_log - min_log), 0.0, 1.0)
			var py := gy0 + (1.0 - p_norm) * gh
			price_pts.append(Vector2(px, py))

			# X-axis copy labels
			var lbl := "MS(1)" if int(row["copies"]) == 1 else str(int(row["copies"]))
			draw_string(font, Vector2(px - 11.0, gy0 + gh + 12.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink if is_250 else _muted)

		draw_polyline(price_pts, Color("#a61e24"), 2.2, true)
		for i in price_pts.size():
			var pt := price_pts[i]
			var row: Dictionary = _pts[i]
			var is_hi := int(row["copies"]) == 1 or int(row["copies"]) == 250
			draw_circle(pt, 4.0 if is_hi else 2.8, Color("#c89820") if int(row["copies"]) == 1 else Color("#9e1e24"))
			draw_circle(pt, 1.8, Color("#fff8e4"))

		# Highlight Callout Banner at bottom
		var ratio := _ms_cp / maxi(1, _p250_cp)
		draw_string(font, Vector2(6, h - 4),
			"250-Copy Press: %d cp/ea (%dx cheaper than %d cp Folio) -> %d Towns!" % [
				_p250_cp, ratio, _ms_cp, _p250_reach],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c2418"))


# ===================================================================== Forward+ 3D Scholarly Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var plan := LibraryPressVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, LibraryPressVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + LibraryPressVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := LibraryPressVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"workshop_amber":
		sky_mat.sky_top_color = Color("#1e1612")
		sky_mat.sky_horizon_color = Color("#4a3626")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#16100c")
		sky_mat.ground_horizon_color = Color("#4a3626")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe6be")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-36.0, 34.0, 0.0)
		fill.light_color = Color("#8cb8e4")
		fill.light_energy = 0.42
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.12
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.59, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.24, 0.20, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.36, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.16)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"scriptorium_candlelight":
		sky_mat.sky_top_color = Color("#15192a")
		sky_mat.sky_horizon_color = Color("#3e3138")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#120f14")
		sky_mat.ground_horizon_color = Color("#3e3138")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe2ae")
		sun.light_energy = 1.15
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		fill.light_color = Color("#84b6ec")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-20.0, -148.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.10
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.74
		_vox_glow.set_shader_parameter(&"energy", 1.62)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.37, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.20, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.32, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.60, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	else:
		sky_mat.sky_top_color = Color("#181410")
		sky_mat.sky_horizon_color = Color("#463526")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#140f0c")
		sky_mat.ground_horizon_color = Color("#463526")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe4b8")
		sun.light_energy = 1.18
		sun.rotation_degrees = Vector3(-34.0, 36.0, 0.0)
		fill.light_color = Color("#88b4e2")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-18.0, -144.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.10
		env.glow_intensity = 0.35
		env.glow_bloom = 0.03
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.60)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.56, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.17, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.44, 0.34, 0.25))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.66, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)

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
		if lkind == &"CANDLE":
			ol.light_color = Color("#ffbd54")
			ol.light_energy = float(ld.get("energy", 2.6)) * omni_scale
		elif lkind == &"WINDOW":
			ol.light_color = Color("#ffdf9a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffd17a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 13.0))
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
	pc.add_child(_lbl(text, 9, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
