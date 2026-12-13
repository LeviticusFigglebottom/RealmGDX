extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Festive Showcase Capture (1600 x 900) for Seasonal Town Festivals,
## 8-Competitor Jousting Tournaments, Tavern Dice & Chronicle-Driven Bardic Ballads (`game/world/festivals/`).
##
## Renders into:
##   game/world/festivals/tests/results/festivals_tourney_showcase.png
##
## Panels:
##   1. Jousting Tilt Yard — Striped crimson-and-gold royal pavilion, tilt barrier, Heraldry shields & lance racks
##   2. Harvest Maypole Square — Ribbon-wound maypole, garlanded market stalls, feast trestle & cider casks
##   3. Midwinter Yule Bonfire — Glowing Yule bonfire, snow-dusted firs, shepherd's-crook lanterns & mulled wine
##   4. UiSkin Grand Tourney Bracket (live HeraldryGenerator competitor shields) + Tavern Dice Ledger + Chronicle Ballad
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/festivals/tools/capture_festivals_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://world/festivals/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.0)

	# Keep gentle wind params for foliage while all festival cloth strictly has sway == 0.0 (STYLE_RULES §3.4)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.55, 0.30, 0.80, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX SEASONAL FESTIVALS & GRAND TOURNEY FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live C++ Chronicle + FestivalTourneySim + HeraldryGenerator + MountedCombatSim scenario!
	var sim_data := _run_live_showcase_sim()
	var tourney: Dictionary = sim_data["tourney"]
	var top_arms: Array = []
	for ci in 4:
		top_arms.append((tourney["competitors"][ci] as Dictionary)["arms"])

	# 2. Render 3 Forward+ 3D voxel showcase panels (heroic low-angle horizons + foreground props clear of caption bars!)
	var panels_3d := [
		{
			"assembly_id": &"jousting_tilt_yard",
			"biome": &"temperate_meadow",
			"seed": 7101,
			"competitor_arms": top_arms,
			"lighting": &"summer_tourney",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.36, 0.17, 0.92),
			"cam_zoom": 1.92,
			"look_offset": Vector3(0.08, -0.08, 0.45),
			"label": "1. Jousting Tilt Yard — Summer Grand Tourney",
			"tag": "Striped Royal Viewing Pavilion · Central Timber Tilt Barrier · Live Heraldry Shield Posts · Lance Racks",
		},
		{
			"assembly_id": &"harvest_maypole_square",
			"biome": &"temperate_meadow",
			"seed": 7202,
			"competitor_arms": [],
			"lighting": &"autumn_harvest",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.32, 0.21, 0.92),
			"cam_zoom": 2.04,
			"look_offset": Vector3(-0.15, -0.05, 0.65),
			"label": "2. Harvest Maypole Square — Autumn Fair & Feast",
			"tag": "Ribbon-Wound Maypole & Wreath · Garlanded Market Stalls · Feast Trestle Table · Cider Casks",
		},
		{
			"assembly_id": &"midwinter_bonfire_ring",
			"biome": &"pine_upland",
			"seed": 7303,
			"competitor_arms": [],
			"lighting": &"twilight_yule",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.32, 0.17, 0.93),
			"cam_zoom": 1.84,
			"look_offset": Vector3(0.28, 0.08, 0.22),
			"label": "3. Midwinter Yule Bonfire — Twilight Frostfeast",
			"tag": "Stone-Ringed Yule Bonfire · Snow-Dusted Evergreens · Glowing Paper/Iron Lanterns · Mulled-Wine Cauldron",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_festival_panel(pd))

	print("  [4/4] Composing UiSkin Grand Tourney Bracket (Heraldry Shields) + Tavern Dice Ledger + Chronicle Ballad...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#14100e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Royal Festival Header Banner
	var hdr := _flat_panel(Color("#241512"), Color("#d6a446"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — SEASONAL TOWN FESTIVALS, JOUSTING TOURNAMENTS, TAVERN DICE & BARDIC BALLADS", 15, Color("#fff0c8"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Matte Non-Swaying Cloth · Live Chronicle & Heraldry · UiSkin Broadsheet", 11, Color("#dccaa4"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_yule: bool = pd["lighting"] == &"twilight_yule"

		var frame := ColorRect.new()
		frame.color = Color("#e09c44") if is_yule else Color("#c29346")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.06, 0.88), Color("#e09c44") if is_yule else Color("#cfa048"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d4d8df"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin Grand Tourney Bracket + Tavern Dice Ledger + Chronicle Ballad!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d6a446")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_festival_broadsheet(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b1310"), Color("#6d5534"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Festival Voxel Kits (16/16 4-Way, 0 Floaters) · 8-Knight Tourney + $i64 Trophy Helm · Knucklebones & Crown-and-Anchor Anti-Cheat · Live C++ Chronicle Ballads", 10, Color("#cbbba0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("festivals_tourney_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + FestivalTourneySim Run

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), 77, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})
	ch.call(&"run_years", 3)

	var summer_tick := 115 * CalendarHud.TICKS_PER_DAY + 600
	var sim := FestivalTourneySim.new(5151515151515151, summer_tick)
	var nf := NoticeFeed.new(true)
	var dsim := DisguiseSim.new(77)
	dsim.notice_feed = nf
	sim.attach_notice_feed(nf)
	sim.attach_disguise_sim(dsim)

	var ledger := ItemLedger.new(null, 5151515151515151, 4, summer_tick)
	ledger.join_player(0, 61001, "Ser Rowan Hearthbrook", "Moraedor", "hearthfolk", 600)
	ledger.join_player(1, 61002, "Dame Astrid Snowcrest", "Moraedor", "fjordfolk", 600)
	sim.join_slot(0, 61001, "Ser Rowan Hearthbrook", 600, "hearthfolk")
	sim.join_slot(1, 61002, "Dame Astrid Snowcrest", 600, "fjordfolk")

	var msim := MountedCombatSim.new(77)
	msim.register_slot(0, {"riding_skill": 92.0})
	var mreg := msim.register_mount(0, "warhorse", "Sunbreaker")
	var mid := int(mreg["mount_id"])
	msim.equip_mount_gear(0, mid, "spurs", "gilded_masterwork")
	msim.equip_mount_gear(0, mid, "stirrups", "high_cantle_war")
	msim.equip_barding(0, mid, "con.plate", "steel")
	msim.mount_up(0, mid)

	var setls: Array = ch.call(&"get_settlements")
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	var host_sid := int((setls[0] as Dictionary)["id"])
	var host_name := String((setls[0] as Dictionary)["name"])

	var fest_res := sim.sync_season_from_tick(summer_tick, host_sid, host_name, ch)
	var ct := sim.create_tournament(host_sid, ch, {"entry_fee_cp": 50, "house_purse_cp": 400})
	var tid := int(ct["tournament_id"])
	sim.submit_command(0, &"festival_enter_tourney", {"tournament_id": tid, "riding_skill": 95, "lance_skill": 95}, ledger, ch, msim)
	sim.submit_command(1, &"festival_enter_tourney", {"tournament_id": tid, "riding_skill": 78, "lance_skill": 78}, ledger, ch, null)

	var fin := sim.resolve_tournament_to_champion(tid, ledger, {
		0: {"stance": "balanced", "aim": "shield"},
		1: {"stance": "couch_charge", "aim": "crest"},
	})

	# Tavern Dice rounds (Knucklebones + Crown-and-Anchor + Caught Loaded-Dice Scandal!)
	var d1 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 25, "game_mode": "knucklebones", "bet_choice": "low", "round_id": 101})
	var d2 := sim.submit_command(0, &"festival_dice_wager", {"wager_cp": 30, "game_mode": "crown_and_anchor", "bet_choice": "anchor", "round_id": 102})
	var d3 := sim.submit_command(1, &"festival_dice_wager", {"wager_cp": 40, "game_mode": "knucklebones", "bet_choice": "seven", "round_id": 201, "loaded_dice": true, "settlement_id": host_sid})

	# Chronicle-driven Bardic Ballad dynamically referencing Chronicle lore + Tourney Champion!
	var b_res := sim.submit_command(0, &"festival_commission_ballad", {"subject_kind": "grand_chronicle", "settlement_id": host_sid}, ledger, ch)

	return {
		"sim": sim,
		"festival": fest_res["festival"],
		"tourney": sim.get_tournament(tid),
		"final_award": fin,
		"dice_rounds": [d1["round"], d2["round"]],
		"dice_scandal": d3.get("scandal", {}),
		"ballad": b_res["ballad"],
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
	}


# ===================================================================== Panel 4: UiSkin Grand Tourney Bracket + Dice + Ballad

func _build_uiskin_festival_broadsheet(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = theme.get_meta("metal_color", Color("#7e6132"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 14
		custom_sb.content_margin_right = 14
		custom_sb.content_margin_top = 10
		custom_sb.content_margin_bottom = 10
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var tourney: Dictionary = data["tourney"]
	var fest: Dictionary = data["festival"]
	var fin: Dictionary = data["final_award"]
	var ballad: Dictionary = data["ballad"]

	# Title Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. GRAND TOURNEY BRACKET, TAVERN DICE & CHRONICLE BALLAD", 12, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("%s · Tavern +%d%%" % [String(fest["festival_name"]), int(fest["tavern_surge_pct"])], 11, accent, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# ---- TOP SECTION: 8-Competitor Single-Elimination Jousting Bracket with Live Heraldry Shields! ----
	var brk_panel := _recess_card(theme, 8, 6)
	root_vb.add_child(brk_panel)
	var brk_vb := VBoxContainer.new()
	brk_vb.add_theme_constant_override(&"separation", 4)
	brk_panel.add_child(brk_vb)

	var brk_cols := HBoxContainer.new()
	brk_cols.add_theme_constant_override(&"separation", 8)
	brk_vb.add_child(brk_cols)

	var comps: Array = tourney["competitors"]
	var qf_list: Array = tourney["rounds"][0]
	var sf_list: Array = tourney["rounds"][1]
	var fin_m: Dictionary = tourney["rounds"][2][0]

	# Column 1: Quarterfinals (4 matches, 8 competitors with live miniature HeraldryGenerator heater shields!)
	var qf_col := VBoxContainer.new()
	qf_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qf_col.size_flags_stretch_ratio = 1.28
	qf_col.add_theme_constant_override(&"separation", 3)
	brk_cols.add_child(qf_col)
	qf_col.add_child(_lbl("QUARTERFINALS (8 KNIGHTS)", 9, muted, font_label))
	for m_v in qf_list:
		var md: Dictionary = m_v
		qf_col.add_child(_bracket_match_pill(md, comps, ink, muted, accent, font_body, true))

	# Column 2: Semifinals (2 matches)
	var sf_col := VBoxContainer.new()
	sf_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sf_col.size_flags_stretch_ratio = 1.05
	sf_col.add_theme_constant_override(&"separation", 12)
	brk_cols.add_child(sf_col)
	sf_col.add_child(_lbl("SEMIFINALS", 9, muted, font_label))
	for m_v in sf_list:
		var md: Dictionary = m_v
		sf_col.add_child(_bracket_match_pill(md, comps, ink, muted, accent, font_body, true))

	# Column 3: Grand Final & Champion Trophy Showcase with Larger Heraldry Shield!
	var fin_col := VBoxContainer.new()
	fin_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin_col.size_flags_stretch_ratio = 1.15
	fin_col.add_theme_constant_override(&"separation", 4)
	brk_cols.add_child(fin_col)
	fin_col.add_child(_lbl("GRAND FINAL & CHAMPION", 9, accent, font_label))
	fin_col.add_child(_bracket_match_pill(fin_m, comps, ink, muted, accent, font_body, false))

	var champ_box := _flat_panel(Color(0.54, 0.14, 0.12, 0.14), Color("#b4842c"), 6, 3, 1)
	fin_col.add_child(champ_box)
	var ch_hb := HBoxContainer.new()
	ch_hb.add_theme_constant_override(&"separation", 6)
	champ_box.add_child(ch_hb)
	var champ_arms: Dictionary = tourney["champion_arms"]
	var sh_big := HeraldryGenerator.render_shield_image(champ_arms, 64, 76)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(sh_big)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(44, 52)
	ch_hb.add_child(sh_tr)
	var ch_vb := VBoxContainer.new()
	ch_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_vb.add_theme_constant_override(&"separation", 1)
	ch_hb.add_child(ch_vb)
	ch_vb.add_child(_lbl("CHAMPION: %s" % _short_name(String(fin["champion_name"]), 22), 10, accent.darkened(0.1), font_label))
	ch_vb.add_child(_lbl("Purse: %d cp · %d Lances Broken" % [int(fin["purse_awarded_cp"]), int(fin["total_lances_broken"])], 11, ink, font_body))
	var trophy_lbl := _lbl("Trophy: %s" % String(fin["trophy_name"]), 10, muted, font_italic)
	trophy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ch_vb.add_child(trophy_lbl)

	# ---- BOTTOM SECTION: Left = Tavern Dice Ledger | Right = Live Chronicle Bardic Ballad ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: Tavern Dice Ledger & Anti-Cheat Scandal Box
	var dice_panel := _recess_card(theme, 8, 6)
	dice_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dice_panel.size_flags_stretch_ratio = 0.92
	bot_hb.add_child(dice_panel)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 3)
	dice_panel.add_child(dvb)
	dvb.add_child(_lbl("TAVERN DICE LEDGER (PROVABLY FAIR + ANTI-CHEAT)", 9, muted, font_label))

	for r_v in (data["dice_rounds"] as Array):
		var rd: Dictionary = r_v
		var m_lbl := "Knucklebones" if String(rd["game_mode"]) == "knucklebones" else "Crown & Anchor"
		var net := int(rd["net_cp"])
		var oc := Color("#1c6632") if net > 0 else (Color("#8f1e1b") if net < 0 else muted)
		var row_hb := HBoxContainer.new()
		dvb.add_child(row_hb)
		row_hb.add_child(_lbl("%s [%s]" % [m_lbl, String(rd["bet_choice"]).capitalize()], 11, ink, font_body))
		var rsp := Control.new()
		rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_child(rsp)
		row_hb.add_child(_lbl("%+d cp" % net, 11, oc, font_label))
		dvb.add_child(_lbl("  %s · proof:%s" % [String(rd["detail"]), String(rd["fairness_proof"]).substr(0, 8)], 10, muted, font_body))

	var scand: Dictionary = data["dice_scandal"]
	if not scand.is_empty():
		var sc_box := _flat_panel(Color(0.62, 0.14, 0.12, 0.14), Color("#98221e"), 5, 3, 1)
		dvb.add_child(sc_box)
		var sc_vb := VBoxContainer.new()
		sc_vb.add_theme_constant_override(&"separation", 1)
		sc_box.add_child(sc_vb)
		sc_vb.add_child(_lbl("LOADED DICE CAUGHT — SLOT 1 SCANDAL", 9, Color("#8e1b18"), font_label))
		var sc_txt := _lbl("%s fined %d cp + Watch Bounty · Slot 0 100%% Isolated" % [
			_short_name(String(scand["player_name"]), 18), int(scand["fine_cp"])
		], 10, ink, font_body)
		sc_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sc_vb.add_child(sc_txt)

	# Bottom-Right: Live Chronicle-Driven Bardic Ballad Box
	var bal_panel := _recess_card(theme, 8, 6)
	bal_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bal_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bal_panel.size_flags_stretch_ratio = 1.08
	bot_hb.add_child(bal_panel)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 3)
	bal_panel.add_child(bvb)
	bvb.add_child(_lbl("CHRONICLE BARDIC BALLAD — %s" % String(ballad["title"]).to_upper(), 9, accent, font_label))

	var stanzas: Array = ballad["stanzas"]
	# Display the key heroic Chronicle stanza (Stanza 2) & Tournament Victory stanza (Stanza 4) crisply!
	var excerpt_lines: Array[String] = []
	if stanzas.size() >= 4:
		var s2: Array = stanzas[1]
		var s4: Array = stanzas[3]
		excerpt_lines.append("“%s" % String(s2[0]))
		excerpt_lines.append("%s”" % String(s2[1]))
		excerpt_lines.append("“%s" % String(s4[0]))
		excerpt_lines.append("%s”" % String(s4[2]))
	for el: String in excerpt_lines:
		var ll := _lbl(el, 11, ink, font_italic)
		ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bvb.add_child(ll)
	var ref_lbl := _lbl("— %s" % String(ballad["refrain"]), 10, accent.darkened(0.18), font_italic)
	ref_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bvb.add_child(ref_lbl)

	return outer


func _bracket_match_pill(
	m: Dictionary,
	comps: Array,
	ink: Color,
	muted: Color,
	accent: Color,
	font_body: Font,
	compact: bool
) -> Control:
	var pc := _flat_panel(Color(0.18, 0.13, 0.08, 0.08), Color(0.52, 0.39, 0.20, 0.55), 3 if compact else 4, 3, 1)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	pc.add_child(vb)

	var sa := int(m["seed_a"])
	var sb := int(m["seed_b"])
	var win_s := int(m["winner_seed"])
	var pairs := [[sa, int(m["points_a"])], [sb, int(m["points_b"])]]
	for row: Array in pairs:
		var s_idx := int(row[0])
		var pts := int(row[1])
		var c: Dictionary = comps[s_idx]
		var is_w := (s_idx == win_s)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 4)
		vb.add_child(hb)

		# Live miniature HeraldryGenerator 2D heater shield icon!
		var sh_img := HeraldryGenerator.render_shield_image(c["arms"], 32, 38)
		var sh := TextureRect.new()
		sh.texture = ImageTexture.create_from_image(sh_img)
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sh.custom_minimum_size = Vector2(14, 16)
		hb.add_child(sh)

		var nm := _lbl(_short_name(String(c["name"]), 20 if compact else 23), 10, accent if is_w else muted, font_body)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm)

		var sc := _lbl("%d" % pts, 10, ink if is_w else muted, font_body)
		hb.add_child(sc)
	return pc


func _recess_card(skin_theme: Theme, pad_x: int, pad_y: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"InnerRecessPanel"
	var csb: StyleBox = skin_theme.get_stylebox("panel", "InnerRecessPanel")
	if csb != null:
		var dsb := csb.duplicate()
		dsb.content_margin_left = pad_x
		dsb.content_margin_right = pad_x
		dsb.content_margin_top = pad_y
		dsb.content_margin_bottom = pad_y
		pc.add_theme_stylebox_override(&"panel", dsb)
	return pc


static func _short_name(s: String, max_len: int) -> String:
	var clean := s.strip_edges()
	if clean.length() <= max_len:
		return clean
	return clean.substr(0, max_len - 1) + "…"


# ===================================================================== Forward+ 3D Festival Panel Renderer

func _render_festival_panel(pd: Dictionary) -> Image:
	var plan := FestivalVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"competitor_arms": pd.get("competitor_arms", []),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, FestivalVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + FestivalVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := FestivalVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for clean hero framing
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

	if lmode == &"twilight_yule":
		# Atmospheric winter twilight sky contrasting against blazing golden Yule bonfire & crisp winter snow!
		sky_mat.sky_top_color = Color("#091334")
		sky_mat.sky_horizon_color = Color("#583e5e")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#121a2a")
		sky_mat.ground_horizon_color = Color("#2e3750")
		sun.light_color = Color("#92b4ec")
		sun.light_energy = 0.50
		sun.rotation_degrees = Vector3(-24.0, -40.0, 0.0)
		env.ambient_light_energy = 0.40
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.62
		env.glow_bloom = 0.08
		omni_scale = 1.02
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.55, 0.36, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.07, 0.13, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.30, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.75, 0.84, 1.0, 0.55))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.54)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.26)
	elif lmode == &"autumn_harvest":
		# Crisp golden-afternoon autumn harvest sky & warm sunlight making ribbons, flowers & feast table pop!
		sky_mat.sky_top_color = Color("#245ea8")
		sky_mat.sky_horizon_color = Color("#f0d8aa")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#3a4a24")
		sky_mat.ground_horizon_color = Color("#6c8650")
		sun.light_color = Color("#ffe6bc")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-34.0, 40.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.52, 0.58, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.42, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.84, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Jubilant sunlit Summer Grand Tourney blue sky highlighting crimson-and-gold pavilion & tilt yard!
		sky_mat.sky_top_color = Color("#2268c4")
		sky_mat.sky_horizon_color = Color("#cde4f8")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#345022")
		sky_mat.ground_horizon_color = Color("#648a4e")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.03
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.64, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.46, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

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
			ol.light_color = Color("#ff8424")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		else:
			ol.light_color = Color("#ffc468")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		ol.omni_range = float(ld.get("range", 7.0))
		ol.shadow_enabled = (lkind == &"FIRE")
		svp.add_child(ol)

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
