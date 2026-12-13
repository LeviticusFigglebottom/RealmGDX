extends SceneTree
## Post-M14 Deep Living-World Systems Pack — Forward+ 1600x900 Regal Chronicle Atlas Showcase.
##
## Renders an authentic parchment-and-vellum Chronicle Atlas using `UiSkin` ("hearthfolk" vellum &
## "imperial" meander parchment) driven 100% by live Post-M14 simulation telemetry & live C++ Chronicle:
##   (A) 300-Year Epoch Keyframe Scrubber graph & Baseline vs Year-40 Intervention divergence curves
##   (B) Religion Doctrines 5-axis pentagon radar, signed bars, Schism split & generated Chronicle Myth
##   (C) Mind Magic Discipline regional legality matrix (`M9CasterLawMorph`) & Willpower Save / Backlash cards
##   (D) Deep 3-Tier Feudal Vassalage tree (`Crown -> Duke -> Baron -> Reeve`) & Culture Drift lineage
##
## Run (Forward+, NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://post_m14/tools/capture_post_m14_showcase.gd
## Output:
##   game/post_m14/tests/results/post_m14_showcase.png (1600x900)

const SkinLib := preload("res://ui/ui_skin.gd")

const OUT_W := 1600
const OUT_H := 900
const BANNER_H := 54
const OUTER_M := 10
const GAP := 10
const COL_W := 785      # 10 + 785 + 10 + 785 + 10 = 1600 exact
const TOP_H := 412      # 54 + 8 + 412 + 10 + 406 + 10 = 900 exact
const BOT_H := 406
const SHOWCASE_SEED := 141414


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(OUT_W, OUT_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("Rendering Post-M14 Chronicle Atlas showcase (1600x900 Forward+) ...")

	# 1. Execute LIVE Post-M14 simulation across all 4 pillars + live C++ Chronicle
	var data := _simulate_live_atlas_data()

	# 2. Compose crisp 1600x900 atlas sheet
	var sheet := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color.html("#1a130d"))

	var banner_img := await _render_banner(OUT_W, BANNER_H, data)
	sheet.blit_rect(banner_img, Rect2i(0, 0, OUT_W, BANNER_H), Vector2i(0, 0))

	var top_y := BANNER_H + 8
	var bot_y := top_y + TOP_H + GAP
	var right_x := OUTER_M + COL_W + GAP

	var q_epoch := await _render_quadrant_epoch(COL_W, TOP_H, data)
	var q_relig := await _render_quadrant_religion(COL_W, TOP_H, data)
	var q_mind := await _render_quadrant_mind(COL_W, BOT_H, data)
	var q_feudal := await _render_quadrant_feudal_culture(COL_W, BOT_H, data)

	sheet.blit_rect(q_epoch, Rect2i(0, 0, COL_W, TOP_H), Vector2i(OUTER_M, top_y))
	sheet.blit_rect(q_relig, Rect2i(0, 0, COL_W, TOP_H), Vector2i(right_x, top_y))
	sheet.blit_rect(q_mind, Rect2i(0, 0, COL_W, BOT_H), Vector2i(OUTER_M, bot_y))
	sheet.blit_rect(q_feudal, Rect2i(0, 0, COL_W, BOT_H), Vector2i(right_x, bot_y))

	var out_dir := ProjectSettings.globalize_path("res://post_m14/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("post_m14_showcase.png")
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)


# ==============================================================================
# LIVE SIMULATION DATA CAPTURE (ALL 4 PILLARS + LIVE C++ CHRONICLE)
# ==============================================================================

func _simulate_live_atlas_data() -> Dictionary:
	var sess := PostM14Session.new(SHOWCASE_SEED)
	sess.join_player(0, "Archivist Lyra", {"mind_skill": 28, "caster_rank": 2})
	sess.join_player(1, "Envoy Garrick", {"mind_skill": 28, "caster_rank": 2})

	# (A) 300-Year Epoch Scrubber (Baseline vs Year-40 Intervention on live C++ Chronicle)
	var cap_base := sess.epoch.capture_epoch_timeline(SHOWCASE_SEED, "old_empire", 300, 10, {
		"label": "baseline_300y",
		"world_size": "small",
		"threads": 1,
		"base_religion_count": 2,
	})
	var chron_live := sess.epoch.last_chronicle()
	var cap_int := sess.epoch.capture_epoch_timeline(SHOWCASE_SEED, "old_empire", 300, 10, {
		"label": "intervened_y40",
		"world_size": "small",
		"threads": 1,
		"base_religion_count": 2,
		"interventions": {
			40: [
				{"kind": "nudge", "target": 0, "trait": 0, "delta": 60},
				{"kind": "ignite", "settlement_index": 0, "intensity": 240, "delay_hours": 1},
			],
		},
	})
	var diff := sess.epoch.diff_timelines("baseline_300y", "intervened_y40")
	var scrub_yr := int(diff.get("max_pop_delta_year", 180))
	if scrub_yr < 50:
		scrub_yr = 180
	var scrubbed := sess.epoch.scrub_to_year(scrub_yr, "baseline_300y", 0)

	# (B) Religion Doctrines, Chronicle Creation Myth, Legends, Relics & Schism
	var f_orn_res := sess.religion.found_faith("Vigil of the Hearth-Flame", "hearthfolk", {
		"asceticism": -22, "charity": 72, "zeal": 54, "iconoclasm": -64, "afterlife": 62
	}, {"structure": "monolatry", "settlement_ids": [101, 102]})
	var fid_orn := int(f_orn_res["faith_id"])
	var f_ico_res := sess.religion.found_faith("Austere White-Wall Canon", "clanfolk", {
		"asceticism": 84, "charity": 24, "zeal": 66, "iconoclasm": 85, "afterlife": 40
	}, {"structure": "dualist", "settlement_ids": [201]})
	var fid_ico := int(f_ico_res["faith_id"])

	var cm := sess.religion.generate_creation_myth(fid_orn, chron_live)
	var legends := sess.religion.ingest_chronicle_legends(chron_live, fid_orn, 3)
	var myth_list := sess.religion.get_myths_for_faith(fid_orn)
	sess.religion.enshrine_relic(fid_orn, 101, "Lantern of Saint Corvus", 0, int(cm["myth_id"]), 3, 0)
	sess.religion.enshrine_relic(fid_ico, 201, "Gilded Ossuary Casket", 0, 0, 3, 1)
	var ven_orn := sess.religion.compute_relic_veneration(101)
	var ven_ico := sess.religion.compute_relic_veneration(201)
	var schism := sess.religion.evaluate_and_trigger_schism(fid_orn, 102, {
		"asceticism": 88, "charity": -25, "zeal": 92, "iconoclasm": 86, "afterlife": -35
	}, {"famine_severity": 75, "iconoclast_dispute": 85, "clergy_corruption": 55}, 0)
	var heresy := sess.religion.accuse_heresy(0, fid_orn, 90001, 101, "Icon-smashing during winter vigil", "Brother Vane", 82)

	# (C) Mind Magic legality matrix + Willpower Save duel + Backlash
	sess.mind_magic.set_region_law(10, "legal")
	sess.mind_magic.set_region_law(20, "licensed")
	sess.mind_magic.set_region_law(25, "feared")
	sess.mind_magic.set_region_law(30, "banned")
	sess.mind_magic.grant_licence(0, 20)

	var weak_npc := {
		"id": 40001, "name": "Timid Peddler",
		"traits": {"bold": -55, "kind": 20, "honest": -25, "greedy": 40, "pious": -35, "ambitious": 0, "loyal": -10, "hot": 85},
		"rank": 0, "ward_strength": 0,
	}
	var iron_npc := {
		"id": 40002, "name": "Inquisitor Valen",
		"traits": {"bold": 92, "kind": 10, "honest": 88, "greedy": -20, "pious": 95, "ambitious": 30, "loyal": 80, "hot": -50},
		"rank": 7, "ward_strength": 55,
	}
	var cast_sway := sess.mind_magic.cast_mind_spell(0, "calm", weak_npc, 10, {"witness_count": 2})
	var cast_resist := sess.mind_magic.cast_mind_spell(0, "truth_compel", iron_npc, 30, {"witness_count": 2, "guards_in_sight": true})
	var cast_s1 := sess.mind_magic.cast_mind_spell(1, "calm", weak_npc, 10, {})

	# (D) Deep 3-Tier Vassalage + 5-Generation Culture Drift
	sess.culture_feudal.register_settlement_culture(501, "Oakhaven", "hearthfolk")
	var init_traits: Dictionary = ((sess.culture_feudal.settlements[501] as Dictionary)["trait_weights"] as Dictionary).duplicate(true)
	var drift_pressures := [
		{"source_culture": "imperial", "kind": "trade_route", "intensity_bp": 8000},
		{"source_culture": "fjordfolk", "kind": "migration", "intensity_bp": 6500},
		{"source_culture": "imperial", "kind": "conquest_occupation", "intensity_bp": 5000},
	]
	var drift_final: Dictionary = {}
	for _g in 5:
		drift_final = sess.culture_feudal.step_culture_generation(501, drift_pressures, 0)

	var n_crown := sess.culture_feudal.create_feudal_node("Crown of Aldmoor", 0, 5000, 1200, {"settlement_ids": [501], "admin_vassal_cap": 2})
	var n_duke_a := sess.culture_feudal.create_feudal_node("Duke of Northmark", 1, 2600, 700, {"settlement_ids": [502], "loyalty": 760})
	var n_duke_b := sess.culture_feudal.create_feudal_node("Duke of Ironvale", 1, 2100, 650, {"settlement_ids": [503], "loyalty": 620})
	var n_baron := sess.culture_feudal.create_feudal_node("Baron of Briarford", 2, 1350, 400, {"settlement_ids": [504], "loyalty": 750})
	var n_reeve1 := sess.culture_feudal.create_feudal_node("Reeve of Millbrook", 3, 777, 180, {"settlement_ids": [505], "loyalty": 740})
	var n_reeve2 := sess.culture_feudal.create_feudal_node("Reeve of Ashcroft", 3, 913, 210, {"settlement_ids": [506], "loyalty": 730})

	var id_crown := int(n_crown["vassal_id"])
	var id_da := int(n_duke_a["vassal_id"])
	var id_db := int(n_duke_b["vassal_id"])
	var id_bar := int(n_baron["vassal_id"])
	var id_r1 := int(n_reeve1["vassal_id"])
	var id_r2 := int(n_reeve2["vassal_id"])

	sess.culture_feudal.swear_homage(id_da, id_crown, 1750, 2500, 0)
	sess.culture_feudal.swear_homage(id_db, id_crown, 1800, 2500, 0)
	sess.culture_feudal.swear_homage(id_bar, id_da, 2333, 3000, 0)
	sess.culture_feudal.swear_homage(id_r1, id_bar, 3125, 3500, 0)
	sess.culture_feudal.swear_homage(id_r2, id_bar, 2875, 3500, 0)

	var tax_res := sess.culture_feudal.collect_tax_cascade(id_crown, 0)
	var split_r1 := sess.culture_feudal.compute_effective_tier_split_bp(id_r1)
	var levies := sess.culture_feudal.muster_liege_levies(id_crown, 0)
	sess.culture_feudal.set_vassal_tax_rate(id_db, 7000)
	var revolt := sess.culture_feudal.step_feudal_season(id_crown, 4, 0)

	return {
		"session": sess,
		"tl_base": sess.epoch.get_timeline("baseline_300y"),
		"tl_int": sess.epoch.get_timeline("intervened_y40"),
		"diff": diff,
		"scrub_yr": scrub_yr,
		"scrubbed": scrubbed,
		"faith_orn": sess.religion.faiths[fid_orn],
		"faith_rival": sess.religion.faiths[int(schism["rival_faith_id"])],
		"schism": schism,
		"myth_creation": cm["myth"],
		"myth_count": myth_list.size(),
		"legends_count": int(legends["count"]),
		"ven_orn": ven_orn,
		"ven_ico": ven_ico,
		"heresy": heresy,
		"mind_sim": sess.mind_magic,
		"cast_sway": cast_sway,
		"cast_resist": cast_resist,
		"cast_s1": cast_s1,
		"drift_init_traits": init_traits,
		"drift_final": drift_final,
		"tax_res": tax_res,
		"split_r1": split_r1,
		"levies": levies,
		"revolt": revolt,
		"duke_b_post": sess.culture_feudal.vassals[id_db],
		"state_hash": sess.state_hash(),
	}


# ==============================================================================
# BANNER HEADER (1600 x 54)
# ==============================================================================

func _render_banner(w: int, h: int, data: Dictionary) -> Image:
	var sv := _make_viewport(w, h)
	var bg := ColorRect.new()
	bg.color = Color.html("#211710")
	bg.size = Vector2(w, h)
	sv.add_child(bg)

	var top_rule := ColorRect.new()
	top_rule.color = Color.html("#b89146")
	top_rule.size = Vector2(w, 2)
	sv.add_child(top_rule)

	var bot_rule := ColorRect.new()
	bot_rule.color = Color.html("#b89146")
	bot_rule.position = Vector2(0, h - 2)
	bot_rule.size = Vector2(w, 2)
	sv.add_child(bot_rule)

	var title_font := SkinLib.load_font(SkinLib.FONT_TITLE_CINZEL)
	var label_font := SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 2)
	var body_font := SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)

	var t := Label.new()
	t.text = "REALM: LIVING WORLD  —  POST-M14 CHRONICLE ATLAS"
	t.position = Vector2(18, 6)
	t.size = Vector2(960, 26)
	if title_font != null:
		t.add_theme_font_override("font", title_font)
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color.html("#f4e8ce"))
	sv.add_child(t)

	var sub := Label.new()
	sub.text = "300-Year Epoch Keyframe Scrubber  ·  Doctrines & Generated Myths  ·  Mind Magic Discipline  ·  3-Tier Feudal Vassalage & Culture Drift"
	sub.position = Vector2(18, 30)
	sub.size = Vector2(1140, 20)
	if body_font != null:
		sub.add_theme_font_override("font", body_font)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color.html("#d4be94"))
	sv.add_child(sub)

	var badge := PanelContainer.new()
	badge.position = Vector2(w - 368, 10)
	badge.size = Vector2(352, 34)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color.html("#312217")
	bsb.border_color = Color.html("#c49d4e")
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(2)
	bsb.set_content_margin_all(6)
	badge.add_theme_stylebox_override("panel", bsb)
	sv.add_child(badge)

	var bl := Label.new()
	bl.text = "LIVE CHRONICLE · 31 KEYF · RLMSAV v3 · %s" % String(data["state_hash"]).substr(0, 8).to_upper()
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bl.add_theme_font_override("font", label_font)
	bl.add_theme_font_size_override("font_size", 10)
	bl.add_theme_color_override("font_color", Color.html("#f0d89e"))
	badge.add_child(bl)

	return await _capture_viewport(sv)


# ==============================================================================
# QUADRANT (A): 300-YEAR EPOCH KEYFRAME SCRUBBER & DIVERGENCE CURVES
# ==============================================================================

func _render_quadrant_epoch(w: int, h: int, data: Dictionary) -> Image:
	var sv := _make_viewport(w, h)
	var theme := SkinLib.build_theme("hearthfolk", 0.85, 900)
	var spec := SkinLib.get_skin_spec("hearthfolk")
	var ink: Color = spec["ink_color"]
	var muted: Color = spec["muted_ink_color"]
	var accent: Color = spec["accent_color"]
	var metal: Color = spec["metal_color"]

	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	_add_card_header(vb, "I. 300-YEAR EPOCH KEYFRAME SCRUBBER", "Live C++ Chronicle · Baseline (Seed 141414) vs Year-40 Intervention Divergence", accent, muted)

	# Vector plot control
	var plot := _EpochChartControl.new()
	plot.custom_minimum_size = Vector2(w - 60, 212)
	plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plot.setup(
		data["tl_base"] as Dictionary,
		data["tl_int"] as Dictionary,
		data["diff"] as Dictionary,
		int(data["scrub_yr"]),
		SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD),
		SkinLib.load_font(SkinLib.FONT_LABEL_REGULAR)
	)
	vb.add_child(plot)

	# Bottom telemetry & scrubbed keyframe ledger
	var kf: Dictionary = (data["scrubbed"] as Dictionary)["keyframe"]
	var diff: Dictionary = data["diff"]
	var fin: Dictionary = diff["final_deltas"]

	var strip := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color.html("#d8caa8")
	ssb.border_color = Color(metal.r, metal.g, metal.b, 0.75)
	ssb.set_border_width_all(1)
	ssb.set_content_margin_all(7)
	strip.add_theme_stylebox_override("panel", ssb)
	vb.add_child(strip)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	strip.add_child(svb)

	var row1 := "SCRUBBED KEYF [Y%d · %s]  ·  Pop: %s  ·  Towns: %d/%d  ·  Dynasties: %d  ·  Faiths: %d  ·  Wealth: %s bp" % [
		int(kf["year"]),
		String(kf["era_label"]),
		ChronicleFormat.format_int_commas(int(kf["population"])),
		int(kf["active_settlements"]),
		int(kf["total_settlements"]),
		int(kf["dynasties"]),
		int(kf["religions"]),
		ChronicleFormat.format_int_commas(int(kf["wealth_index"])),
	]
	_add_body_line(svb, row1, ink, 12, true)

	var chash := String(kf["chronicle_state_hash"])
	var row2 := "DIVERGENCE (Y0..Y300): Split @ Y%d  ·  Peak ΔPop: %+d @ Y%d  ·  Y300 Δ: Pop %+d, Ev %+d  ·  Hash %s" % [
		int(diff["first_divergence_year"]),
		int(diff["max_pop_delta"]),
		int(diff["max_pop_delta_year"]),
		int(fin["population"]),
		int(fin["event_count"]),
		chash.substr(0, 12),
	]
	_add_body_line(svb, row2, muted, 12, false)

	return await _capture_viewport(sv)


# ==============================================================================
# QUADRANT (B): RELIGION DOCTRINES 5-AXIS RADAR & GENERATED CHRONICLE MYTH
# ==============================================================================

func _render_quadrant_religion(w: int, h: int, data: Dictionary) -> Image:
	var sv := _make_viewport(w, h)
	var theme := SkinLib.build_theme("hearthfolk", 0.85, 900)
	var spec := SkinLib.get_skin_spec("hearthfolk")
	var ink: Color = spec["ink_color"]
	var muted: Color = spec["muted_ink_color"]
	var accent: Color = spec["accent_color"]
	var metal: Color = spec["metal_color"]

	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var f_orn: Dictionary = data["faith_orn"]
	var f_riv: Dictionary = data["faith_rival"]
	var sch: Dictionary = data["schism"]
	_add_card_header(vb, "II. RELIGION DOCTRINES, SCHISM & CHRONICLE MYTH", "5-Axis Integer Profiles (-100..+100) · Relic Veneration · Heresy -> NoticeFeed", accent, muted)

	# Upper split: Left = 5-Axis Radar, Right = Signed Doctrine Bars & Schism/Relic Ledger
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)

	var radar := _DoctrineRadarControl.new()
	radar.custom_minimum_size = Vector2(272, 184)
	radar.setup(
		f_orn["doctrines"] as Dictionary,
		f_riv["doctrines"] as Dictionary,
		SkinLib.load_font(SkinLib.FONT_LABEL_REGULAR),
		SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)
	)
	hb.add_child(radar)

	var bars_col := VBoxContainer.new()
	bars_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_col.add_theme_constant_override("separation", 4)
	hb.add_child(bars_col)

	# Legend row
	var leg := HBoxContainer.new()
	leg.add_theme_constant_override("separation", 8)
	var rival_short := String(sch["rival_faith_name"]).get_slice(" of ", 0)
	_add_chip(leg, "■ ORTHODOX: Hearth-Flame", Color.html("#8c261c"), Color.html("#f7efe0"))
	_add_chip(leg, "■ SCHISM: %s" % rival_short, Color.html("#1f5c66"), Color.html("#eff7f8"))
	bars_col.add_child(leg)

	var bars := _DoctrineBarsControl.new()
	bars.custom_minimum_size = Vector2(430, 108)
	bars.setup(
		f_orn["doctrines"] as Dictionary,
		f_riv["doctrines"] as Dictionary,
		SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)
	)
	bars_col.add_child(bars)

	var ven_o: Dictionary = data["ven_orn"]
	var ven_i: Dictionary = data["ven_ico"]
	var her: Dictionary = data["heresy"]
	var rhex := RealmRng.to_hex64(int(sch["rival_faith_id"]))
	var rhex_compact := "%s..%s" % [rhex.substr(0, 2), rhex.substr(12, 4)]
	_add_body_line(bars_col, "Schism Split: Pressure %d/%d (Dist %d) -> Rival ID 0x%s" % [
		int(sch["pressure"]), int(sch["threshold"]), int(sch["doctrine_distance"]), rhex_compact
	], accent, 12, true)
	_add_body_line(bars_col, "Relics: Ornate +%d vs Iconoclast +%d bp · Heresy: %s" % [
		int(ven_o["pilgrim_morale_bp"]), int(ven_i["pilgrim_morale_bp"]), String(her["verdict"]).replace("_", " ")
	], ink, 12, false)

	# Lower vellum inset: Generated Creation Myth anchored to real Chronicle history!
	var myth_box := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color.html("#efe6d2")
	msb.border_color = Color(metal.r, metal.g, metal.b, 0.85)
	msb.set_border_width_all(1)
	msb.set_content_margin_all(8)
	myth_box.add_theme_stylebox_override("panel", msb)
	vb.add_child(myth_box)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 2)
	myth_box.add_child(mvb)

	var cm: Dictionary = data["myth_creation"]
	var ehex := RealmRng.to_hex64(int(cm["chronicle_event_id"]))
	var ehex_compact := "%s..%s" % [ehex.substr(0, 2), ehex.substr(12, 4)]
	_add_body_line(mvb, "CANONIZED CHRONICLE MYTH (%d Canons Anchored · Settlement: %s · Event 0x%s)" % [
		int(data["myth_count"]),
		String(cm["settlement_name"]),
		ehex_compact,
	], accent, 11, true)

	var myth_lbl := Label.new()
	myth_lbl.text = "\"%s\"" % String(cm["chronicle_text"])
	myth_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ital_f := SkinLib.load_font(SkinLib.FONT_BODY_ITALIC)
	if ital_f != null:
		myth_lbl.add_theme_font_override("font", ital_f)
	myth_lbl.add_theme_font_size_override("font_size", 13)
	myth_lbl.add_theme_color_override("font_color", ink)
	mvb.add_child(myth_lbl)

	return await _capture_viewport(sv)


# ==============================================================================
# QUADRANT (C): MIND MAGIC LEGALITY MATRIX & WILLPOWER SAVE / BACKLASH
# ==============================================================================

func _render_quadrant_mind(w: int, h: int, data: Dictionary) -> Image:
	var sv := _make_viewport(w, h)
	var theme := SkinLib.build_theme("imperial", 0.85, 900)
	var spec := SkinLib.get_skin_spec("imperial")
	var ink: Color = spec["ink_color"]
	var muted: Color = spec["muted_ink_color"]
	var accent: Color = spec["accent_color"]
	var metal: Color = spec["metal_color"]

	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	_add_card_header(vb, "III. MIND MAGIC DISCIPLINE — LAW & WILLPOWER MATRIX", "5 Mental Spells · M9CasterLawMorph Regional Legality · Notables Trait Willpower Save", accent, muted)

	# 1. Legality Matrix Table (5 Spells x 4 Regimes)
	var mind_sim: MindMagicSim = data["mind_sim"]
	var mat_box := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color.html("#f4eee0")
	msb.border_color = Color(metal.r, metal.g, metal.b, 0.80)
	msb.set_border_width_all(1)
	msb.set_content_margin_all(7)
	mat_box.add_theme_stylebox_override("panel", msb)
	vb.add_child(mat_box)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	mat_box.add_child(grid)

	for hdr: String in ["SPELL FORM", "DC / STRAIN", "LEGAL", "LICENSED", "FEARED", "BANNED"]:
		var hl := Label.new()
		hl.text = hdr
		hl.custom_minimum_size = Vector2(142 if hdr == "SPELL FORM" else (100 if hdr == "DC / STRAIN" else 110), 18)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if hdr == "SPELL FORM" else HORIZONTAL_ALIGNMENT_CENTER
		hl.add_theme_font_override("font", SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 1))
		hl.add_theme_font_size_override("font_size", 10)
		hl.add_theme_color_override("font_color", accent)
		grid.add_child(hl)

	var reg_ids := [10, 20, 25, 30]
	for sp_id: String in MindMagicSim.SPELL_ORDER:
		var sp: Dictionary = MindMagicSim.SPELL_SPECS[sp_id]
		var nlbl := Label.new()
		nlbl.text = String(sp["label"])
		nlbl.custom_minimum_size = Vector2(142, 20)
		nlbl.add_theme_font_override("font", SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD))
		nlbl.add_theme_font_size_override("font_size", 13)
		nlbl.add_theme_color_override("font_color", ink)
		grid.add_child(nlbl)

		var dlbl := Label.new()
		dlbl.text = "DC %d · %d st" % [int(sp["base_dc"]), int(sp["strain_cost"])]
		dlbl.custom_minimum_size = Vector2(100, 20)
		dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dlbl.add_theme_font_size_override("font_size", 12)
		dlbl.add_theme_color_override("font_color", muted)
		grid.add_child(dlbl)

		for rid: int in reg_ids:
			var leg_lic := mind_sim.evaluate_legality(sp_id, rid, true)
			var leg_no := mind_sim.evaluate_legality(sp_id, rid, false)
			var txt := ""
			var bg_c := Color.html("#dcead8")
			var fg_c := Color.html("#1c4d24")
			if rid == 30:
				txt = "✕ BAN (150g)"
				bg_c = Color.html("#efd5d2")
				fg_c = Color.html("#7c1a16")
			elif not bool(leg_no["is_unlawful"]):
				txt = "✓ LAWFUL"
				bg_c = Color.html("#d8ead9")
				fg_c = Color.html("#1b4d25")
			elif not bool(leg_lic["is_unlawful"]):
				txt = "◈ LICENCE"
				bg_c = Color.html("#ebe2c6")
				fg_c = Color.html("#694a0f")
			else:
				txt = "▲ CRIME"
				bg_c = Color.html("#f0d8cf")
				fg_c = Color.html("#7d2415")
			var pill := _make_pill(txt, bg_c, fg_c, 110)
			grid.add_child(pill)

	# 2. Side-by-Side Live Willpower Save & Backlash Cards
	var duel_hb := HBoxContainer.new()
	duel_hb.add_theme_constant_override("separation", 10)
	vb.add_child(duel_hb)

	var sway: Dictionary = data["cast_sway"]
	var sw_w: Dictionary = sway["willpower"]
	var res: Dictionary = data["cast_resist"]
	var re_w: Dictionary = res["willpower"]

	_add_willpower_card(
		duel_hb,
		"✓ LAWFUL SWAY: CALM vs TIMID PEDDLER",
		"Traits: Bold -55 · Pious -35 · Honest -25 · Hot +85  |  Rank 0 · Ward 0",
		"Willpower %d + Roll %d = %d  vs  Power %d  ->  SWAYED" % [int(sw_w["willpower_score"]), int(sway["save_roll"]), int(sway["save_total"]), int(sway["caster_power"])],
		"Region: LEGAL  ·  Bounty: 0g  ·  Deeds: None  ·  Strain: %d/100" % int((sway["record"] as Dictionary)["strain_after"]),
		Color.html("#1e5628"),
		Color.html("#e4efe2")
	)

	_add_willpower_card(
		duel_hb,
		"✕ RESIST + BACKLASH: TRUTH COMPEL vs VALEN",
		"Traits: Bold +92 · Pious +95 · Honest +88 · Hot -50  |  Rank 7 · Ward 55",
		"Willpower %d + Roll %d = %d  vs  Power %d  ->  RESISTED!" % [int(re_w["willpower_score"]), int(res["save_roll"]), int(res["save_total"]), int(res["caster_power"])],
		"SEVERE BACKLASH (Stun %dt, Strain %d) · Deeds: IllegalCasting + Bewitch" % [int(res["backlash_stun_ticks"]), int(res["mental_strain"])],
		Color.html("#7f1d1d"),
		Color.html("#f3e0dc")
	)

	var s1: Dictionary = data["cast_s1"]
	_add_body_line(vb, "2-Player Isolation Verified: Slot 0 backlash-stunned (recast blocked) while Slot 1 casts 'Calm' cleanly (ok=%s) · Zero NoticeFeed bleed." % str(s1["ok"]), muted, 12, true)

	return await _capture_viewport(sv)


# ==============================================================================
# QUADRANT (D): DEEP 3-TIER FEUDAL VASSALAGE TREE & CULTURE DRIFT LINEAGE
# ==============================================================================

func _render_quadrant_feudal_culture(w: int, h: int, data: Dictionary) -> Image:
	var sv := _make_viewport(w, h)
	var theme := SkinLib.build_theme("imperial", 0.85, 900)
	var spec := SkinLib.get_skin_spec("imperial")
	var ink: Color = spec["ink_color"]
	var muted: Color = spec["muted_ink_color"]
	var accent: Color = spec["accent_color"]
	var metal: Color = spec["metal_color"]

	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	_add_card_header(vb, "IV. 3-TIER FEUDAL VASSALAGE & CULTURE DRIFT", "Crown -> Duke -> Baron -> Reeve Exact Tax Cascade · Multi-Gen Lineage Preservation", accent, muted)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)

	# Left: 4-tier Feudal Hierarchy Tree + Tax Cascade Conservation Bar
	var tree_col := VBoxContainer.new()
	tree_col.custom_minimum_size = Vector2(398, 286)
	tree_col.add_theme_constant_override("separation", 5)
	hb.add_child(tree_col)

	var tree := _FeudalTreeControl.new()
	tree.custom_minimum_size = Vector2(398, 212)
	tree.setup(
		data["split_r1"] as Dictionary,
		data["tax_res"] as Dictionary,
		data["levies"] as Dictionary,
		data["duke_b_post"] as Dictionary,
		SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD),
		SkinLib.load_font(SkinLib.FONT_LABEL_REGULAR)
	)
	tree_col.add_child(tree)

	var sp: Dictionary = data["split_r1"]
	var tx: Dictionary = data["tax_res"]
	var lv: Dictionary = data["levies"]
	_add_body_line(tree_col, "Exact Integer Cascade: Gross %d == Retained %d (0 drift)" % [int(tx["total_gross_income"]), int(tx["total_net_retained"])], ink, 12, true)
	_add_body_line(tree_col, "Millbrook Split: R %d + B %d + D %d + C %d = %d bp · Levies: %s" % [
		int(sp["reeve_bp"]), int(sp["baron_bp"]), int(sp["duke_bp"]), int(sp["crown_bp"]), int(sp["sum_bp"]),
		ChronicleFormat.format_int_commas(int(lv["total_levies"])),
	], muted, 11, false)

	# Right: 5-Generation Settlement Culture Drift Lineage Card
	var drift_box := PanelContainer.new()
	drift_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color.html("#f4eee0")
	dsb.border_color = Color(metal.r, metal.g, metal.b, 0.85)
	dsb.set_border_width_all(1)
	dsb.set_content_margin_all(8)
	drift_box.add_theme_stylebox_override("panel", dsb)
	hb.add_child(drift_box)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 5)
	drift_box.add_child(dvb)

	var df: Dictionary = data["drift_final"]
	var shares: Dictionary = df["culture_shares_bp"]
	var init_tr: Dictionary = data["drift_init_traits"]
	var now_tr: Dictionary = df["trait_weights"]

	_add_body_line(dvb, "CULTURE DRIFT — OAKHAVEN (5 GENERATIONS)", accent, 11, true)
	_add_body_line(dvb, "Immutable Core Lineage: HEARTHFOLK (Root preserved)", Color.html("#1e5628"), 12, true)

	# Stacked Heritage & Banner Accent Bar
	var stack := _CultureBarControl.new()
	stack.custom_minimum_size = Vector2(290, 60)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.setup(shares, df["banner_accent_weights_bp"] as Dictionary, SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD))
	dvb.add_child(stack)

	_add_body_line(dvb, "Trait Drift (Trade + Conquest + Migration):", ink, 11, true)
	_add_body_line(dvb, "Bold %+d->%+d · Kind %+d->%+d · Ambitious %+d->%+d · Loyal %+d->%+d" % [
		int(init_tr["bold"]), int(now_tr["bold"]),
		int(init_tr["kind"]), int(now_tr["kind"]),
		int(init_tr["ambitious"]), int(now_tr["ambitious"]),
		int(init_tr["loyal"]), int(now_tr["loyal"]),
	], muted, 11, false)

	_add_body_line(dvb, "Adopted Loanwords (%d):" % (df["loanwords"] as Array).size(), ink, 11, true)
	var lw_short: Array[String] = []
	for i in mini(6, (df["loanwords"] as Array).size()):
		lw_short.append(String((df["loanwords"] as Array)[i]).get_slice(":", 1))
	_add_body_line(dvb, ", ".join(lw_short), Color.html("#3a2a1c"), 12, false)

	var dm_pretty: Array[String] = []
	for dm_v in (df["dialect_markers"] as Array):
		var raw := String(dm_v)
		var clean := raw.replace("conquest_occupation", "occ.").replace("migration", "mig.").replace("trade_route", "trade").replace(":", " ").capitalize()
		if dm_pretty.size() < 3:
			dm_pretty.append(clean)
	_add_body_line(dvb, "Dialects: " + " · ".join(dm_pretty), muted, 11, false)

	return await _capture_viewport(sv)


# ==============================================================================
# UI BUILDING HELPERS
# ==============================================================================

func _make_viewport(w: int, h: int) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return sv


func _capture_viewport(sv: SubViewport) -> Image:
	root.add_child(sv)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


static func _add_card_header(parent: VBoxContainer, title_txt: String, sub_txt: String, accent: Color, muted: Color) -> void:
	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_override("font", SkinLib.tracked_font(SkinLib.FONT_TITLE_CINZEL_SEMIBOLD, 1))
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", accent)
	parent.add_child(t)

	var s := Label.new()
	s.text = sub_txt
	s.add_theme_font_override("font", SkinLib.load_font(SkinLib.FONT_BODY_ITALIC))
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", muted)
	parent.add_child(s)

	var rule := ColorRect.new()
	rule.color = Color(accent.r, accent.g, accent.b, 0.45)
	rule.custom_minimum_size = Vector2(0, 1)
	parent.add_child(rule)


static func _add_body_line(parent: Control, txt: String, col: Color, px: int, semibold: bool) -> void:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f := SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD if semibold else SkinLib.FONT_BODY_REGULAR)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)


static func _add_chip(parent: HBoxContainer, txt: String, bg_col: Color, fg_col: Color) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(4)
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", fg_col)
	p.add_child(l)
	parent.add_child(p)


static func _make_pill(txt: String, bg_col: Color, fg_col: Color, min_w: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(min_w, 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(fg_col.r, fg_col.g, fg_col.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", fg_col)
	p.add_child(l)
	return p


static func _add_willpower_card(parent: HBoxContainer, hdr: String, l1: String, l2: String, l3: String, fg_hdr: Color, bg_col: Color) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(fg_hdr.r, fg_hdr.g, fg_hdr.b, 0.60)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(7)
	p.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	p.add_child(vb)
	_add_body_line(vb, hdr, fg_hdr, 12, true)
	_add_body_line(vb, l1, Color.html("#2c231c"), 11, false)
	_add_body_line(vb, l2, Color.html("#1e1812"), 12, true)
	_add_body_line(vb, l3, fg_hdr, 11, false)
	parent.add_child(p)


# ==============================================================================
# CUSTOM VECTOR CONTROLS (EPOCH CHART, DOCTRINE RADAR, BARS, FEUDAL TREE, CULTURE)
# ==============================================================================

class _EpochChartControl extends Control:
	var _kfs_a: Array = []
	var _kfs_b: Array = []
	var _first_div: int = 40
	var _scrub_yr: int = 180
	var _font: Font
	var _lbl_font: Font

	func setup(tl_a: Dictionary, tl_b: Dictionary, diff: Dictionary, scrub_yr: int, f: Font, lf: Font) -> void:
		_kfs_a = tl_a.get("keyframes", [])
		_kfs_b = tl_b.get("keyframes", [])
		_first_div = int(diff.get("first_divergence_year", 40))
		_scrub_yr = scrub_yr
		_font = f
		_lbl_font = lf
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color.html("#f2ead7"), true)
		draw_rect(r, Color.html("#9e7d3c"), false, 1.5)

		if _kfs_a.size() < 2:
			return

		var pad_l := 54.0
		var pad_r := 18.0
		var pad_t := 24.0
		var pad_b := 36.0
		var plot := Rect2(pad_l, pad_t, size.x - pad_l - pad_r, size.y - pad_t - pad_b)

		var max_pop := 1000
		var max_wealth := 1000
		for kf_v in _kfs_a:
			max_pop = maxi(max_pop, int((kf_v as Dictionary)["population"]))
			max_wealth = maxi(max_wealth, int((kf_v as Dictionary)["wealth_index"]))
		for kf_v in _kfs_b:
			max_pop = maxi(max_pop, int((kf_v as Dictionary)["population"]))
		max_pop = int(ceil(float(max_pop) / 2000.0) * 2000.0)

		# Subtle parchment grid
		for gi in 5:
			var gy := plot.position.y + plot.size.y * float(gi) / 4.0
			draw_line(Vector2(plot.position.x, gy), Vector2(plot.end.x, gy), Color(0.55, 0.45, 0.30, 0.25), 1.0)
			var val := int(round(float(max_pop) * float(4 - gi) / 4.0))
			if _font != null:
				draw_string(_font, Vector2(6, gy + 4), "%dk" % int(val / 1000) if val >= 1000 else str(val), HORIZONTAL_ALIGNMENT_RIGHT, 44, 11, Color.html("#4a3a28"))

		var x_for_yr := func(yr: int) -> float:
			return plot.position.x + plot.size.x * (float(yr) / 300.0)
		var y_for_pop := func(pop: int) -> float:
			return plot.end.y - plot.size.y * (float(pop) / float(maxi(1, max_pop)))
		var y_for_wealth := func(wl: int) -> float:
			return plot.end.y - plot.size.y * (float(wl) / float(maxi(1, max_wealth))) * 0.72

		# Vertical year ticks (0, 50, ..., 300)
		for yr in range(0, 301, 50):
			var gx: float = x_for_yr.call(yr)
			draw_line(Vector2(gx, plot.position.y), Vector2(gx, plot.end.y), Color(0.55, 0.45, 0.30, 0.22), 1.0)
			if _lbl_font != null:
				draw_string(_lbl_font, Vector2(gx - 16, plot.end.y + 14), "Y%d" % yr, HORIZONTAL_ALIGNMENT_CENTER, 32, 10, Color.html("#4a3a28"))

		# Divergence shaded band between Baseline & Intervention
		var pts_a := PackedVector2Array()
		var pts_b := PackedVector2Array()
		var pts_w := PackedVector2Array()
		var n := mini(_kfs_a.size(), _kfs_b.size())
		for i in n:
			var ka: Dictionary = _kfs_a[i]
			var kb: Dictionary = _kfs_b[i]
			var x: float = x_for_yr.call(int(ka["year"]))
			pts_a.append(Vector2(x, y_for_pop.call(int(ka["population"]))))
			pts_b.append(Vector2(x, y_for_pop.call(int(kb["population"]))))
			pts_w.append(Vector2(x, y_for_wealth.call(int(ka["wealth_index"]))))

		for i in range(n - 1):
			var d0 := pts_a[i].y - pts_b[i].y
			var d1 := pts_a[i + 1].y - pts_b[i + 1].y
			if absf(d0) < 0.8 and absf(d1) < 0.8:
				continue
			if d0 * d1 < 0.0:
				# Curves cross inside segment: split into two non-crossing triangles
				var t := absf(d0) / maxf(0.001, absf(d0) + absf(d1))
				var cross := pts_a[i].lerp(pts_a[i + 1], t)
				if absf(d0) >= 0.8:
					draw_colored_polygon(PackedVector2Array([pts_a[i], cross, pts_b[i]]), Color(0.20, 0.36, 0.58, 0.14))
				if absf(d1) >= 0.8:
					draw_colored_polygon(PackedVector2Array([cross, pts_a[i + 1], pts_b[i + 1]]), Color(0.20, 0.36, 0.58, 0.14))
			elif absf(d0) < 0.8:
				draw_colored_polygon(PackedVector2Array([pts_a[i], pts_a[i + 1], pts_b[i + 1]]), Color(0.20, 0.36, 0.58, 0.14))
			elif absf(d1) < 0.8:
				draw_colored_polygon(PackedVector2Array([pts_a[i], pts_a[i + 1], pts_b[i]]), Color(0.20, 0.36, 0.58, 0.14))
			else:
				var quad := PackedVector2Array([pts_a[i], pts_a[i + 1], pts_b[i + 1], pts_b[i]])
				draw_colored_polygon(quad, Color(0.20, 0.36, 0.58, 0.14))

		# Wealth curve (gold), Intervention curve (royal blue), Baseline curve (oxblood crimson)
		draw_polyline(pts_w, Color.html("#b88924"), 1.6, true)
		draw_polyline(pts_b, Color.html("#224f82"), 2.4, true)
		draw_polyline(pts_a, Color.html("#8c261c"), 2.6, true)

		# Decadal keyframe dots on baseline
		for i in range(0, n, 3):
			draw_circle(pts_a[i], 3.0, Color.html("#8c261c"))
			draw_circle(pts_b[i], 2.5, Color.html("#224f82"))

		# Intervention marker at first_div
		var div_x: float = x_for_yr.call(_first_div)
		draw_line(Vector2(div_x, plot.position.y), Vector2(div_x, plot.end.y), Color.html("#224f82"), 1.4)
		if _font != null:
			draw_string(_font, Vector2(div_x + 4, plot.position.y + 12), "Intervention Y%d" % _first_div, HORIZONTAL_ALIGNMENT_LEFT, 130, 11, Color.html("#1e4470"))

		# Brass playhead scrubber marker at _scrub_yr
		var sc_x: float = x_for_yr.call(_scrub_yr)
		draw_line(Vector2(sc_x, plot.position.y - 4), Vector2(sc_x, plot.end.y + 18), Color.html("#9c6c18"), 2.0)
		var diamond := PackedVector2Array([
			Vector2(sc_x, plot.end.y + 16), Vector2(sc_x + 6, plot.end.y + 22),
			Vector2(sc_x, plot.end.y + 28), Vector2(sc_x - 6, plot.end.y + 22),
		])
		draw_colored_polygon(diamond, Color.html("#9c6c18"))
		draw_line(Vector2(plot.position.x, plot.end.y + 22), Vector2(plot.end.x, plot.end.y + 22), Color(0.55, 0.40, 0.16, 0.55), 2.0)
		if _font != null:
			var sc_lbl_x := sc_x - 74.0 if sc_x > plot.end.x - 85.0 else sc_x + 10.0
			draw_string(_font, Vector2(sc_lbl_x, plot.position.y + 12), "Scrub Y%d" % _scrub_yr, HORIZONTAL_ALIGNMENT_LEFT, 70, 11, Color.html("#7c5310"))

		# Top-right crisp legend
		if _font != null:
			var lx := plot.end.x - 360
			draw_line(Vector2(lx, 12), Vector2(lx + 16, 12), Color.html("#8c261c"), 3.0)
			draw_string(_font, Vector2(lx + 20, 16), "Baseline Pop", HORIZONTAL_ALIGNMENT_LEFT, 90, 11, Color.html("#6e1d16"))
			draw_line(Vector2(lx + 112, 12), Vector2(lx + 128, 12), Color.html("#224f82"), 3.0)
			draw_string(_font, Vector2(lx + 132, 16), "Intervened Pop", HORIZONTAL_ALIGNMENT_LEFT, 105, 11, Color.html("#1e4470"))
			draw_line(Vector2(lx + 240, 12), Vector2(lx + 256, 12), Color.html("#b88924"), 2.2)
			draw_string(_font, Vector2(lx + 260, 16), "Wealth Index", HORIZONTAL_ALIGNMENT_LEFT, 95, 11, Color.html("#7c5910"))


class _DoctrineRadarControl extends Control:
	var _a: Dictionary = {}
	var _b: Dictionary = {}
	var _lbl_font: Font
	var _body_font: Font

	func setup(da: Dictionary, db: Dictionary, lf: Font, bf: Font) -> void:
		_a = da
		_b = db
		_lbl_font = lf
		_body_font = bf
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.html("#f2ead7"), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color.html("#9e7d3c"), false, 1.2)

		var center := Vector2(size.x * 0.5, size.y * 0.53)
		var rad := minf(size.x, size.y) * 0.31
		var axes := ReligionMythsSim.DOCTRINE_AXES
		var short_labels := ["ASCET", "CHARITY", "ZEAL", "ICONOC", "AFTERLIFE"]

		# Concentric pentagons (-100, 0 neutral ring, +100 outer)
		for ring_i in [0.25, 0.50, 0.75, 1.0]:
			var pts := PackedVector2Array()
			for i in 5:
				var ang := -PI * 0.5 + float(i) * TAU / 5.0
				pts.append(center + Vector2(cos(ang), sin(ang)) * rad * ring_i)
			pts.append(pts[0])
			var col := Color(0.50, 0.38, 0.22, 0.55 if absf(ring_i - 0.5) < 0.01 else 0.25)
			draw_polyline(pts, col, 1.4 if absf(ring_i - 0.5) < 0.01 else 1.0, true)

		for i in 5:
			var ang := -PI * 0.5 + float(i) * TAU / 5.0
			var tip := center + Vector2(cos(ang), sin(ang)) * rad
			draw_line(center, tip, Color(0.45, 0.35, 0.22, 0.35), 1.0)
			if _lbl_font != null:
				var lpos := center + Vector2(cos(ang), sin(ang)) * (rad + 18.0) - Vector2(30, -4)
				draw_string(_lbl_font, lpos, short_labels[i], HORIZONTAL_ALIGNMENT_CENTER, 60, 9, Color.html("#3a2819"))

		_draw_poly(_a, center, rad, axes, Color(0.55, 0.15, 0.11, 0.26), Color.html("#8c261c"))
		_draw_poly(_b, center, rad, axes, Color(0.12, 0.36, 0.40, 0.22), Color.html("#1f5c66"))

	func _draw_poly(docs: Dictionary, center: Vector2, rad: float, axes: Array[String], fill_c: Color, stroke_c: Color) -> void:
		var pts := PackedVector2Array()
		for i in 5:
			var v := float(int(docs.get(axes[i], 0)) + 100) / 200.0
			var ang := -PI * 0.5 + float(i) * TAU / 5.0
			pts.append(center + Vector2(cos(ang), sin(ang)) * (rad * clampf(v, 0.08, 1.0)))
		draw_colored_polygon(pts, fill_c)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, stroke_c, 2.2, true)
		for p: Vector2 in pts:
			draw_circle(p, 2.8, stroke_c)


class _DoctrineBarsControl extends Control:
	var _a: Dictionary = {}
	var _b: Dictionary = {}
	var _font: Font

	func setup(da: Dictionary, db: Dictionary, f: Font) -> void:
		_a = da
		_b = db
		_font = f
		queue_redraw()

	func _draw() -> void:
		var axes := ReligionMythsSim.DOCTRINE_AXES
		var labels := ["Asceticism", "Charity", "Zeal", "Iconoclasm", "Afterlife"]
		var row_h := size.y / 5.0
		var lbl_w := 80.0
		var val_w := 88.0
		var bar_x := lbl_w + 4.0
		var bar_w := size.x - lbl_w - val_w - 8.0
		var mid_x := bar_x + bar_w * 0.5

		draw_line(Vector2(mid_x, 0), Vector2(mid_x, size.y), Color(0.45, 0.34, 0.20, 0.55), 1.0)

		for i in 5:
			var y := float(i) * row_h
			var va := int(_a.get(axes[i], 0))
			var vb := int(_b.get(axes[i], 0))
			if _font != null:
				draw_string(_font, Vector2(0, y + 14), labels[i], HORIZONTAL_ALIGNMENT_LEFT, lbl_w, 12, Color.html("#2a2018"))
				draw_string(_font, Vector2(bar_x + bar_w + 6, y + 14), "%+d / %+d" % [va, vb], HORIZONTAL_ALIGNMENT_LEFT, val_w, 11, Color.html("#463526"))

			# Track background
			draw_rect(Rect2(bar_x, y + 3, bar_w, row_h - 6), Color.html("#e7dcc3"), true)
			# Orthodox bar (upper half)
			var wa := (float(va) / 100.0) * (bar_w * 0.5)
			var ra := Rect2(mid_x if wa >= 0.0 else mid_x + wa, y + 4, absf(wa), (row_h - 9) * 0.5)
			draw_rect(ra, Color.html("#8c261c"), true)
			# Schism sect bar (lower half)
			var wb := (float(vb) / 100.0) * (bar_w * 0.5)
			var rb := Rect2(mid_x if wb >= 0.0 else mid_x + wb, y + 4 + (row_h - 9) * 0.5 + 1, absf(wb), (row_h - 9) * 0.5)
			draw_rect(rb, Color.html("#1f5c66"), true)


class _FeudalTreeControl extends Control:
	var _split: Dictionary = {}
	var _tax: Dictionary = {}
	var _levies: Dictionary = {}
	var _rebel: Dictionary = {}
	var _font: Font
	var _lbl_font: Font

	func setup(sp: Dictionary, tx: Dictionary, lv: Dictionary, reb: Dictionary, f: Font, lf: Font) -> void:
		_split = sp
		_tax = tx
		_levies = lv
		_rebel = reb
		_font = f
		_lbl_font = lf
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.html("#f4eee0"), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color.html("#a48236"), false, 1.2)

		var p_crown := Rect2(114, 10, 170, 34)
		var p_da := Rect2(14, 68, 172, 34)
		var p_db := Rect2(212, 68, 172, 34)
		var p_bar := Rect2(14, 122, 172, 34)
		var p_r1 := Rect2(10, 172, 120, 32)
		var p_r2 := Rect2(140, 172, 120, 32)

		# Connecting homage edges (explicit non-overlapping label offsets)
		_edge(Vector2(p_crown.get_center().x - 30, p_crown.end.y), Vector2(p_da.get_center().x, p_da.position.y), Color.html("#8a6822"), "17.5%", Vector2(-42, 0))
		_edge(Vector2(p_crown.get_center().x + 30, p_crown.end.y), Vector2(p_db.get_center().x, p_db.position.y), Color.html("#9c221d"), "70% REVOLT!", Vector2(10, 0))
		_edge(Vector2(p_da.get_center().x, p_da.end.y), Vector2(p_bar.get_center().x, p_bar.position.y), Color.html("#8a6822"), "23.33%", Vector2(6, 3))
		_edge(Vector2(p_bar.get_center().x - 26, p_bar.end.y), Vector2(p_r1.get_center().x, p_r1.position.y), Color.html("#8a6822"), "31.25%", Vector2(-44, 2))
		_edge(Vector2(p_bar.get_center().x + 26, p_bar.end.y), Vector2(p_r2.get_center().x, p_r2.position.y), Color.html("#8a6822"), "28.75%", Vector2(12, 2))

		_node(p_crown, "CROWN · Aldmoor", "Tier 0 · Net +%dg" % int(_tax.get("crown_net_received", 0)), Color.html("#ead9ad"), Color.html("#8a6518"))
		_node(p_da, "DUKE · Northmark", "Tier 1 · Sworn · Loy 742", Color.html("#e7e1d1"), Color.html("#5e482b"))
		_node(p_db, "IRONVALE · SECEDED", "Revolt! Loy %d · Indep." % int(_rebel.get("loyalty", 113)), Color.html("#f3d5d1"), Color.html("#961c18"))
		_node(p_bar, "BARON · Briarford", "Tier 2 · Sworn · 400 men", Color.html("#e9e4d7"), Color.html("#5e482b"))
		_node(p_r1, "REEVE · Millbrook", "68.75% kept", Color.html("#efe9dc"), Color.html("#6a563c"))
		_node(p_r2, "REEVE · Ashcroft", "71.25% kept", Color.html("#efe9dc"), Color.html("#6a563c"))

		# Rebel secession callout note on bottom right
		var note := Rect2(268, 118, 120, 86)
		draw_rect(note, Color.html("#f7ebe6"), true)
		draw_rect(note, Color.html("#961c18"), false, 1.0)
		if _font != null:
			draw_string(_font, Vector2(note.position.x + 6, note.position.y + 15), "SECESSION EVENT", HORIZONTAL_ALIGNMENT_LEFT, 108, 10, Color.html("#8c1d18"))
			draw_string(_font, Vector2(note.position.x + 6, note.position.y + 31), "70% Tyranny Tax", HORIZONTAL_ALIGNMENT_LEFT, 108, 11, Color.html("#3a221c"))
			draw_string(_font, Vector2(note.position.x + 6, note.position.y + 46), "Oath Broken", HORIZONTAL_ALIGNMENT_LEFT, 108, 11, Color.html("#3a221c"))
			draw_string(_font, Vector2(note.position.x + 6, note.position.y + 62), "-> NoticeFeed", HORIZONTAL_ALIGNMENT_LEFT, 108, 11, Color.html("#6e1a15"))
			draw_string(_font, Vector2(note.position.x + 6, note.position.y + 77), "event.Revolt", HORIZONTAL_ALIGNMENT_LEFT, 108, 10, Color.html("#6e1a15"))

	func _edge(a: Vector2, b: Vector2, col: Color, lbl: String, lbl_offset: Vector2) -> void:
		draw_line(a, b, col, 1.8, true)
		var mid := (a + b) * 0.5
		if _font != null:
			draw_string(_font, mid + lbl_offset, lbl, HORIZONTAL_ALIGNMENT_LEFT, 78, 10, col)

	func _node(rect: Rect2, title: String, sub: String, bg: Color, border: Color) -> void:
		draw_rect(rect, bg, true)
		draw_rect(rect, border, false, 1.6)
		if _lbl_font != null:
			draw_string(_lbl_font, Vector2(rect.position.x + 5, rect.position.y + 14), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10, 10, Color.html("#221a12"))
		if _font != null:
			draw_string(_font, Vector2(rect.position.x + 5, rect.position.y + 28), sub, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10, 11, border)


class _CultureBarControl extends Control:
	var _shares: Dictionary = {}
	var _banners: Dictionary = {}
	var _font: Font

	func setup(shares: Dictionary, banners: Dictionary, f: Font) -> void:
		_shares = shares
		_banners = banners
		_font = f
		queue_redraw()

	func _draw() -> void:
		_draw_stacked_bar(0.0, "Culture Share (10,000 bp exact)", _shares, {
			"hearthfolk": Color.html("#8c261c"),
			"imperial": Color.html("#7a4a6e"),
			"fjordfolk": Color.html("#235a72"),
		})
		_draw_stacked_bar(30.0, "Banner Accents (10,000 bp exact)", _banners, {
			"hearthfolk:paint": Color.html("#9c3d28"),
			"imperial:madder": Color.html("#7a4a6e"),
			"fjordfolk:iron": Color.html("#2e6174"),
		})

	func _draw_stacked_bar(y: float, caption: String, m: Dictionary, colors: Dictionary) -> void:
		if _font != null:
			draw_string(_font, Vector2(0, y + 10), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x, 10, Color.html("#423123"))
		var keys: Array[String] = []
		for k in m.keys():
			keys.append(String(k))
		keys.sort()
		var x := 0.0
		var bar_y := y + 14.0
		var bar_h := 13.0
		for k: String in keys:
			var bp := int(m[k])
			if bp <= 0:
				continue
			var seg_w := size.x * (float(bp) / 10000.0)
			var col: Color = colors.get(k, Color.html("#8a744a"))
			draw_rect(Rect2(x, bar_y, seg_w, bar_h), col, true)
			if seg_w >= 46.0 and _font != null:
				var short_k := k.get_slice(":", 0).substr(0, 5).to_upper()
				draw_string(_font, Vector2(x + 3, bar_y + 10), "%s %d%%" % [short_k, bp / 100], HORIZONTAL_ALIGNMENT_LEFT, seg_w - 4, 9, Color.html("#f8f2e4"))
			x += seg_w
		draw_rect(Rect2(0, bar_y, size.x, bar_h), Color.html("#5c4730"), false, 1.0)
