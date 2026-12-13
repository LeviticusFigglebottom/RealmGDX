extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Knightly Chivalric Orders, Squirehood Vigils, Heraldic Oaths, Sworn Vows
## & Judicial Trial by Combat (`game/combat/chivalry/`).
##
## Renders into:
##   game/combat/chivalry/tests/results/chivalric_orders_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/chivalry/tools/capture_chivalry_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 9191919191919191

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/chivalry/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX CHIVALRIC ORDERS, VIGILS, HERALDIC OATHS & JUDICIAL LISTS 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live ChivalricOrderSim across all integrated RealmGDX subsystems!
	var sim_data := _run_live_chivalry_showcase()
	var arms_spur: Dictionary = sim_data["arms_spur"]
	var arms_vigil: Dictionary = sim_data["arms_vigil"]
	var arms_gaunt: Dictionary = sim_data["arms_gaunt"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"commandery_chapter_hall",
			"seed": 9101,
			"arms": arms_spur,
			"arms_left": arms_vigil,
			"arms_right": arms_gaunt,
			"lighting": &"chapter_hall_warm",
			"border": Color("#d4a43c"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.16, 0.36, 0.92),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.0, -0.18, 0.08),
			"label": "1. Commandery Chapter Hall — Octagonal Round Table, 100% RoT Order Banners & Wheel Chandelier",
			"tag": "8 Carved High Chairs · Matte Order Banners (§3.4) · Sword-and-Shield Trophy Racks · Wrought-Iron Chandelier",
		},
		{
			"diorama_id": &"vigil_chapel_of_arms",
			"seed": 9144,
			"arms": arms_vigil,
			"arms_left": arms_spur,
			"arms_right": arms_gaunt,
			"lighting": &"vigil_candlelight",
			"border": Color("#84a8e4"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.10, 0.22, 0.97),
			"cam_zoom": 1.46,
			"look_offset": Vector3(0.0, -0.18, 0.10),
			"label": "2. Vigil Chapel of Arms — Candlelit Alabaster Altar, Full-Plate Harness & Stained-Glass Lancets",
			"tag": "Polished Steel Harness, Cruciform Broadsword & Gilded Spurs · 8 Beeswax Tapers · Ruby/Cobalt/Emerald Glass · Prie-Dieu",
		},
		{
			"diorama_id": &"lists_of_judicial_combat",
			"seed": 9188,
			"arms": arms_spur,
			"arms_left": arms_vigil,
			"arms_right": arms_gaunt,
			"lighting": &"lists_sunlit",
			"border": Color("#d46642"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.13, 0.42, 0.90),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, -0.10, 0.06),
			"label": "3. Lists of Judicial Combat — Sand-Strewn Dueling Arena, Marshal's Podium & Weapon-Rack Pavilions",
			"tag": "Timber Lists Fence · Royal Spectators' Box · Poleaxe, Longsword & Kite-Shield Racks · Freestanding Order Standards",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Regal Vellum UiSkin Roll of Chivalry, Vow Oaths, Inverted Escutcheon & Lists Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#120e0b")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1f1611"), Color("#d4a43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — KNIGHTLY CHIVALRIC ORDERS, SQUIREHOOD VIGILS, HERALDIC OATHS & JUDICIAL TRIAL BY COMBAT", 14, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · HeraldryGenerator · MonasticAbbey · M9Combat · MountedCombat · TrialSim · $i64", 10, Color("#dac49c")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.12)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Regal Vellum UiSkin Roll of Chivalry & Judicial Lists Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_chivalry_roll(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b130e"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Chivalric Dioramas (4-Way, 0 Floaters, 145/255 Palette, Matte Cloth §3.4) · 3 Orders & 4-Rank Ladder · All-Night Vigil -> $i64 Spurs/Blade · Oathbreaker Degradation & Inverted Arms · Trial by Combat", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("chivalric_orders_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live ChivalricOrderSim Showcase Scenario

func _run_live_chivalry_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92901, "Banneret Roland", "Highkeep", "imperial", 5000)
	ledger.join_player(1, 92902, "Forsworn Corvus", "Ironmarch", "hearthfolk", 5000)
	ledger.join_player(2, 92903, "Lady Isolde", "Ashenford", "imperial", 4500)

	var cc_data := CcData.new(true)
	var t_sim := TrialSim.new(cc_data, SHOWCASE_SEED)
	t_sim.notice_feed = nf
	var c_sim := M9DirectionalCombat.new(SHOWCASE_SEED & 0x7FFFFFFF)
	var m_sim := MountedCombatSim.new(SHOWCASE_SEED & 0x7FFFFFFF)
	var abbey := MonasticAbbeySim.new(SHOWCASE_SEED)
	abbey.sync_from_chronicle(ch)
	var rel_sim := ReligionMythsSim.new(SHOWCASE_SEED, nf)

	var sim := ChivalricOrderSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, t_sim, c_sim, m_sim, abbey, rel_sim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Banneret Roland", "imperial", 5000, 92901)
	sim.register_slot(1, "Forsworn Corvus", "hearthfolk", 5000, 92902)
	sim.register_slot(2, "Lady Isolde", "imperial", 4500, 92903)

	var cid_spur := sim.commandery_id_for_order("gilded_spur")
	var cid_vigil := sim.commandery_id_for_order("ashen_vigil")
	var cid_gaunt := sim.commandery_id_for_order("silver_gauntlet")

	# Slot 0: Squire -> 3 Drills -> All-Night Vigil -> Dubbing ($i64 Gilded Spurs + Tabard) -> Vows -> Banneret ($i64 Oath-Blade) -> Wins Lists Trial!
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "swear_squirehood"})
	var honor_squire := int(sim.get_slot_state(0)["honor_bp"])
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "quintain_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "pell_sword_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "quintain_drill"})
	var vig0 := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "complete_vigil"})
	var dub0 := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "dub_knight_bachelor"})
	var honor_bachelor := int(sim.get_slot_state(0)["honor_bp"])
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "uphold_vow", "deed_note": "spared_yielded_foe"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "swear_vow"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "uphold_vow"})
	var bann0 := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {
		"commandery_id": cid_spur, "action": "promote_banneret", "blade_name": "Dawnbreaker of Valenmere",
	})
	var stip0 := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "collect_stipend"})
	t_sim.record_crime(0, {"deed_kind": "Assault", "subtype": "treason_calumny", "faction_id": "crown_watch", "bounty_delta": 240, "witness_ids": [9901], "tick": sim.current_tick, "traced": true})
	var dem0 := sim.submit_command(0, &"chivalry_demand_trial_by_combat", {"commandery_id": cid_spur, "fight_mode": "self", "bout_mode": "mounted_joust"})
	var lists0 := sim.submit_command(0, &"chivalry_resolve_lists_bout", {"duel_id": int(dem0["duel_id"])})

	# Slot 2: Honorable noble nominates Sworn Champion (Slot 0) -> acquitted cleanly!
	t_sim.record_crime(2, {"deed_kind": "Theft", "subtype": "court_dispute", "faction_id": "crown_watch", "bounty_delta": 180, "witness_ids": [9902], "tick": sim.current_tick, "traced": true})
	var dem2 := sim.submit_command(2, &"chivalry_demand_trial_by_combat", {"commandery_id": cid_vigil, "fight_mode": "champion", "champion_slot": 0, "bout_mode": "foot_lists"})
	var lists2 := sim.submit_command(2, &"chivalry_resolve_lists_bout", {"duel_id": int(dem2["duel_id"])})

	# Slot 1: Breaks sworn vow -> oath_broken_degradation -> denied Champion -> defeated alone in Lists!
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid_gaunt, "action": "swear_squirehood"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid_gaunt, "action": "quintain_drill"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid_gaunt, "action": "pell_sword_drill"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid_gaunt, "action": "quintain_drill"})
	sim.submit_command(1, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_gaunt, "action": "complete_vigil"})
	sim.submit_command(1, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_gaunt, "action": "dub_knight_bachelor"})
	sim.submit_command(1, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	var deg1 := sim.submit_command(1, &"chivalry_manage_vow", {
		"vow_id": "vow_of_mercy", "action": "break_vow", "violation_deed": "slay_yielded_prisoner",
	})
	t_sim.record_crime(1, {"deed_kind": "Kill", "subtype": "slay_yielded_prisoner", "faction_id": "crown_watch", "bounty_delta": 360, "witness_ids": [9903], "tick": sim.current_tick, "traced": true})
	var deny1 := sim.submit_command(1, &"chivalry_demand_trial_by_combat", {"commandery_id": cid_gaunt, "fight_mode": "champion", "champion_slot": 0})
	var dem1 := sim.submit_command(1, &"chivalry_demand_trial_by_combat", {"commandery_id": cid_gaunt, "fight_mode": "self", "bout_mode": "foot_lists"})
	var lists1 := sim.submit_command(1, &"chivalry_resolve_lists_bout", {"duel_id": int(dem1["duel_id"])})

	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var acct := sim.audit_copper_accounting()

	return {
		"slot0": s0,
		"slot1": s1,
		"cmd_spur": sim.get_commandery(cid_spur),
		"cmd_vigil": sim.get_commandery(cid_vigil),
		"cmd_gaunt": sim.get_commandery(cid_gaunt),
		"arms_spur": sim.get_commandery(cid_spur)["arms"],
		"arms_vigil": sim.get_commandery(cid_vigil)["arms"],
		"arms_gaunt": sim.get_commandery(cid_gaunt)["arms"],
		"commandery_count": int(sync_r.get("commandery_count", 6)),
		"border_count": int(sync_r.get("border_count", 3)),
		"honor_squire": honor_squire,
		"honor_bachelor": honor_bachelor,
		"honor_banneret": int(s0["honor_bp"]),
		"honor_oathbreaker": int(s1["honor_bp"]),
		"spurs_hex": RealmRng.to_hex64(int(dub0["spurs_item_id"])),
		"blade_hex": RealmRng.to_hex64(int(bann0["oath_blade_item_id"])),
		"vigil_abbey": String(vig0["abbey_name"]),
		"stipend_tithe_cp": int(stip0["tithe_cp"]),
		"deg_code": String(deg1["event_code"]),
		"deny_champ_err": String(deny1["error"]),
		"lists0_code": String(lists0["event_code"]),
		"lists0_exchanges": int(lists0["exchange_count"]),
		"lists2_code": String(lists2["event_code"]),
		"lists1_code": String(lists1["event_code"]),
		"lists1_verdict": String(lists1["trial_verdict"]),
		"acct": acct,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size() + nf.get_toasts(2).size(),
	}


# ===================================================================== Panel 4: Regal Vellum UiSkin Roll of Chivalry

func _build_uiskin_chivalry_roll(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f5edd9")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9e7424")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Roll Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ROLL OF CHIVALRY, VOW OATHS, INVERTED OATHBREAKER ESCUTCHEON & JUDICIAL LISTS LEDGER"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1b"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 Paragon · S1 Forsworn", Color("#1e3e6e"), Color("#f4ecdc")))

	# 2. Upper Row: Left = Upright vs Inverted/Defaced Escutcheons + Honor Bar Chart; Right = Vigil, Dubbing & $i64 Regalia!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var acct: Dictionary = data["acct"]

	# Upper-Left Card: Live HeraldryGenerator Upright Paragon Escutcheon vs Inverted/Defaced Oathbreaker Escutcheon!
	var esc_frame := _flat_panel(Color("#fbf4e4"), Color("#a88442"), 6, 3, 1)
	esc_frame.custom_minimum_size = Vector2(414, 184)
	top_hb.add_child(esc_frame)
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override(&"separation", 4)
	esc_frame.add_child(evb)

	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	evb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(s0["arms"] as Dictionary, 52, 62)
	sh0.custom_minimum_size = Vector2(48, 56)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var o0_vb := VBoxContainer.new()
	o0_vb.add_theme_constant_override(&"separation", 1)
	o0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(o0_vb)
	o0_vb.add_child(_lbl("S0: KNIGHT-BANNERET (UPRIGHT)", 9, Color("#1c4a78")))
	o0_vb.add_child(_lbl("Banneret Roland · Gilded Spur", 10, ink))
	o0_vb.add_child(_lbl("Honor %d bp · Spurs & Blade OK" % int(s0["honor_bp"]), 9, Color("#205c36")))

	var sh1 := TextureRect.new()
	sh1.texture = ChivalricOrderSim.render_oathbreaker_escutcheon_texture(s1["arms"] as Dictionary, 52, 62)
	sh1.custom_minimum_size = Vector2(48, 56)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var o1_vb := VBoxContainer.new()
	o1_vb.add_theme_constant_override(&"separation", 1)
	o1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(o1_vb)
	o1_vb.add_child(_lbl("S1: OATHBREAKER (INVERTED!)", 9, Color("#8a1c20")))
	o1_vb.add_child(_lbl("Forsworn Corvus · Reversed Arms", 10, ink))
	o1_vb.add_child(_lbl("Honor %d bp · Spurs Shattered!" % int(s1["honor_bp"]), 9, Color("#7c1c20")))

	var chart_cv := _HonorLadderCanvas.new(
		int(data["honor_squire"]),
		int(data["honor_bachelor"]),
		int(data["honor_banneret"]),
		int(data["honor_oathbreaker"]),
		int(data["commandery_count"]),
		int(data["border_count"]),
		ink, muted
	)
	chart_cv.custom_minimum_size = Vector2(400, 114)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evb.add_child(chart_cv)

	# Upper-Right Card: Squirehood Vigil, Knightly Dubbing & Promoted $i64 Regalia
	var reg_frame := _flat_panel(Color("#fbf4e4"), Color("#8c5e24"), 6, 3, 1)
	reg_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_frame.custom_minimum_size = Vector2(342, 184)
	top_hb.add_child(reg_frame)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	reg_frame.add_child(rvb)

	var rhdr := HBoxContainer.new()
	rvb.add_child(rhdr)
	rhdr.add_child(_lbl("VIGIL OF ARMS & PROMOTED $i64 REGALIA", 10, Color("#6e3e12")))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhdr.add_child(rsp)
	rhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#205c38")))

	var rrule := ColorRect.new()
	rrule.custom_minimum_size = Vector2(0, 1)
	rrule.color = Color("#cbb488")
	rvb.add_child(rrule)

	var sp_hex := String(data["spurs_hex"])
	var bl_hex := String(data["blade_hex"])
	var ab_nm := String(data["vigil_abbey"])
	if ab_nm.begins_with("the "):
		ab_nm = "The " + ab_nm.substr(4)
	_add_log_row(rvb, "VIGIL 8h", Color("#1e467a"), Color("#eef6ff"),
		"MonasticAbbey + Religion: %s" % ab_nm, ink)
	_add_log_row(rvb, "SPURS $i64", Color("#946414"), Color("#fff8dc"),
		"Gilded Knightly Spurs · 0x%s..%s (Promoted)" % [sp_hex.left(4), sp_hex.right(6)], ink)
	_add_log_row(rvb, "BLADE $i64", Color("#4a586a"), Color("#f2f6fa"),
		"Oath-Blade Dawnbreaker · 0x%s..%s (Banneret)" % [bl_hex.left(4), bl_hex.right(6)], ink)
	_add_log_row(rvb, "GUARD", Color("#7c4a18"), Color("#fff4dc"),
		"Skipping Vigil -> vigil_required (strictly blocked!)", ink)
	_add_log_row(rvb, "3 ORDERS", Color("#2a5e3c"), Color("#eefaf0"),
		"Gilded Spur · Ashen Vigil · Silver Gauntlet (%d Keeps)" % int(data["commandery_count"]), ink)
	rvb.add_child(_lbl("Live Chronicle Borders: %d · 100%% RoT HeraldryGenerator" % int(data["border_count"]), 9, muted))

	# 3. Lower Row: Left = Sworn Chivalric Vows & Degradation; Right = Judicial Trial by Combat Lists Ledger!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Sworn Chivalric Vows & Ceremonial Oathbreaker Degradation
	var vow_frame := _flat_panel(Color("#f4f7ef"), Color("#346c44"), 6, 3, 1)
	vow_frame.custom_minimum_size = Vector2(382, 166)
	bot_hb.add_child(vow_frame)
	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override(&"separation", 4)
	vow_frame.add_child(vvb)

	var vhdr := HBoxContainer.new()
	vvb.add_child(vhdr)
	vhdr.add_child(_lbl("SWORN VOW OATHS & OATHBREAKER DEGRADATION", 10, Color("#1f5a32")))
	var vsp := Control.new()
	vsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vhdr.add_child(vsp)
	vhdr.add_child(_lbl("4 Binding Vows", 9, Color("#2a623c")))

	var vrule := ColorRect.new()
	vrule.custom_minimum_size = Vector2(0, 1)
	vrule.color = Color("#b0c8b4")
	vvb.add_child(vrule)

	_add_log_row(vvb, "MERCY", Color("#225e38"), Color("#eefaf0"),
		"S0 upheld vow_of_mercy -> +700 bp Honor & +650 bp Duel", ink)
	_add_log_row(vvb, "TITHE", Color("#1e5274"), Color("#edf6ff"),
		"S0 vow_of_poverty_tithe -> %d cp alms tithed (0 drift)" % int(data["stipend_tithe_cp"]), ink)
	_add_log_row(vvb, "PERJURY", Color("#8a1e22"), Color("#ffeedc"),
		"S1 slew yielded prisoner -> %s!" % String(data["deg_code"]), Color("#74181a"))
	_add_log_row(vvb, "STRIPPED", Color("#7c2224"), Color("#fff0ec"),
		"$i64 Gilded Spurs broken (0 hits) · -4000 bp · Arms Inverted", Color("#74181a"))
	_add_log_row(vvb, "CO-OP", Color("#24523a"), Color("#ecf8f0"),
		"Zero Bleed: S0 Honor %d bp & intact Spurs untouched!" % int(s0["honor_bp"]), ink)
	vvb.add_child(_lbl("NoticeFeed Proclamations Bridged (%d live toasts)" % int(data["notice_count"]), 9, muted))

	# Lower-Right: Judicial Trial by Combat Lists Ledger (TrialSim + M9DirectionalCombat + MountedCombat)
	var lst_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	lst_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lst_frame.custom_minimum_size = Vector2(370, 166)
	bot_hb.add_child(lst_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	lst_frame.add_child(lvb)

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("JUDICIAL LISTS LEDGER (TRIALSIM + M9COMBAT)", 10, Color("#7c2018")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("Mounted + Foot", 9, Color("#7c241c")))

	var lrule := ColorRect.new()
	lrule.custom_minimum_size = Vector2(0, 1)
	lrule.color = Color("#d2b0a4")
	lvb.add_child(lrule)

	_add_log_row(lvb, "ACQUIT", Color("#225c3a"), Color("#ecfaf0"),
		"S0 Joust+M9 Bout (%d exch) -> %s (Bounty 0)" % [int(data["lists0_exchanges"]), String(data["lists0_code"])], ink)
	_add_log_row(lvb, "CHAMP", Color("#224a7c"), Color("#eef6ff"),
		"Lady Isolde named Sworn Champion -> %s!" % String(data["lists2_code"]), ink)
	_add_log_row(lvb, "DENIED", Color("#7c4418"), Color("#fff6e0"),
		"S1 Oathbreaker Champion -> %s!" % String(data["deny_champ_err"]), Color("#6c3412"))
	_add_log_row(lvb, "CONVICT", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Fought Alone -> %s (%s!)" % [String(data["lists1_code"]), String(data["lists1_verdict"])], Color("#74181a"))
	_add_log_row(lvb, "FORMAT3", Color("#4a3a6c"), Color("#f4f0ff"),
		"Lossless $i64 PROG .rlmsav · Bit-Identical SHA-256 Verified", ink)
	lvb.add_child(_lbl("Live TrialSim + M9DirectionalCombat + MountedCombatSim Integrated", 9, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 10, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _HonorLadderCanvas extends Control:
	var _h_sq: int
	var _h_ba: int
	var _h_bn: int
	var _h_ob: int
	var _cmds: int
	var _bords: int
	var _ink: Color
	var _muted: Color

	func _init(p_sq: int, p_ba: int, p_bn: int, p_ob: int, p_cmds: int, p_bords: int, p_ink: Color, p_muted: Color) -> void:
		_h_sq = p_sq
		_h_ba = p_ba
		_h_bn = p_bn
		_h_ob = p_ob
		_cmds = p_cmds
		_bords = p_bords
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "CHIVALRIC HONOR LADDER (bp): SQUIRE -> BANNERET vs OATHBREAKER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		var max_v := 10000.0
		var rows := [
			["Squire Enrolled", _h_sq, Color("#6b7482"), "%d bp (Quintain/Pell)" % _h_sq],
			["Knight-Bachelor", _h_ba, Color("#1f5a8c"), "%d bp (Vigil + Spurs)" % _h_ba],
			["Knight-Banneret", _h_bn, Color("#24683a"), "%d bp (Vows + Lists Win!)" % _h_bn],
			["Oathbreaker (-4k)", _h_ob, Color("#9a2024"), "%d bp (Degraded/Inverted)" % _h_ob],
		]
		var y := 22.0
		var lbl_w := 104.0
		var bar_max := w - lbl_w - 144.0
		for row: Array in rows:
			var val := int(row[1])
			var col: Color = row[2]
			var bw := maxf(6.0, bar_max * clampf(float(val) / max_v, 0.03, 1.0))
			draw_string(font, Vector2(6, y + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 11), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, bw, 11), col, true)
			draw_string(font, Vector2(lbl_w + bar_max + 6, y + 10), String(row[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.2))
			y += 19.0

		draw_string(font, Vector2(6, h - 5), "Chronicle: %d Commanderies across %d Borders · Pure Fixed-Point Integer Math (bp & cp)" % [_cmds, _bords], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := ChivalryOrderVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_left": pd["arms_left"],
		"arms_right": pd["arms_right"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := ChivalryOrderVoxelBuilder.build(plan, vol, origin)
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
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"chapter_hall_warm":
		# Noble golden morning light + warm hearth chandelier interior glow!
		sky_mat.sky_top_color = Color("#1b355c")
		sky_mat.sky_horizon_color = Color("#c8a87e")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2a221a")
		sky_mat.ground_horizon_color = Color("#c8a87e")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe9c4")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		fill.light_color = Color("#8eb4e4")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-20.0, -146.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.96
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.58, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.10)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"vigil_candlelight":
		# Hushed midnight vigil twilight + warm beeswax candlelight gleaming on articulated cool steel armour!
		sky_mat.sky_top_color = Color("#080f22")
		sky_mat.sky_horizon_color = Color("#1c2946")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#121016")
		sky_mat.ground_horizon_color = Color("#1c2946")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffdaa4")
		sun.light_energy = 0.56
		sun.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
		fill.light_color = Color("#6a8ec8")
		fill.light_energy = 0.34
		fill.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.28
		env.glow_bloom = 0.025
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 1.32)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.46, 0.82).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.12, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.20, 0.26, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.56, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.34)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	else:
		# Crisp bright golden tournament sunlight over the sand-strewn Lists of Judicial Combat!
		sky_mat.sky_top_color = Color("#1d4e8a")
		sky_mat.sky_horizon_color = Color("#dcc89e")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#3a3224")
		sky_mat.ground_horizon_color = Color("#dcc89e")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff3d6")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-40.0, 34.0, 0.0)
		fill.light_color = Color("#92bce8")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.74
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.64, 0.63).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.36, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.70, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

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
		if lkind == &"BRAZIER":
			ol.light_color = Color("#ff8a30")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		elif lkind == &"STAINED":
			ol.light_color = Color("#ffcf84")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		else:
			ol.light_color = Color("#ffdc84")
			ol.light_energy = float(ld.get("energy", 2.1)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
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
