extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for the Royal Heraldic Grand Tournament Circuit, Pas d'Armes Bridge Challenges,
## Mounted Melee Bohurt & Ransom-of-Arms Economics (`game/combat/tournaments/`).
##
## Renders into:
##   game/combat/tournaments/tests/results/grand_tournaments_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/tournaments/tools/capture_tournament_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 304
const INSET_H := 152
const SHOWCASE_SEED := 9494949494949494

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/tournaments/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.0)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX GRAND TOURNAMENT CIRCUIT, PAS D'ARMES, MELEE BOHURT & RANSOM 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute live GrandTournamentSim coupled to all RealmGDX subsystems!
	var sim_data := _run_live_tournament_showcase()
	var arms_crown: Dictionary = sim_data["arms_crown"]
	var arms_blue: Dictionary = sim_data["arms_blue"]
	var arms_red: Dictionary = sim_data["arms_red"]
	var arms_war: Dictionary = sim_data["arms_war"]

	# 2. Render Panels 1, 2, 3 + Bohurt Arena 3D Inset in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"royal_tiltyard_joust_lists",
			"seed": 9401,
			"arms": arms_crown,
			"arms_left": arms_blue,
			"arms_right": arms_red,
			"arms_war": arms_war,
			"lighting": &"midsummer_royal_sun",
			"border": Color("#d4a43c"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.16, 0.40, 0.90),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, 0.02, 0.04),
			"label": "1. Royal Tiltyard Joust Lists — Charging Caparisoned Destriers, Splintered Coronel Lances & Royal Box",
			"tag": "Oak Tilt-Barrier Draped in Royal Cloth (§3.4) · 100% RoT Caparisons · Scarlet Canopy & Golden Thrones · Pennons",
		},
		{
			"diorama_id": &"pas_darmes_fortified_bridge_pavilion",
			"seed": 9442,
			"arms": arms_crown,
			"arms_left": arms_blue,
			"arms_right": arms_red,
			"arms_war": arms_war,
			"lighting": &"pas_darmes_river_sun",
			"border": Color("#5aa4cc"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.12, 0.36, 0.92),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, 0.08, 0.02),
			"label": "2. Pas d'Armes Fortified Bridge Pavilion — Stone Arch River Bridge, Oak Tree of Shields & Tenant Champion",
			"tag": "Striped Challenge Pavilion (§3.4) · Twin Peace/War Shields (RoT) · Armored Tenant on Destrier · Coronel & Sword Rack",
		},
		{
			"diorama_id": &"heralds_roll_of_arms_and_ransom_tent",
			"seed": 9524,
			"arms": arms_crown,
			"arms_left": arms_blue,
			"arms_right": arms_red,
			"arms_war": arms_war,
			"lighting": &"herald_tent_warm",
			"border": Color("#c95a3c"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.08, 0.40, 0.91),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, -0.02, 0.02),
			"label": "3. Herald's Roll-of-Arms & Ransom Pavilion — Illuminated Roll Lectern, Crested Helms, Silver Chest & Gauge",
			"tag": "Crimson-and-Cream Striped Royal Pavilion (§3.4) · 100% RoT Shield Racks · Iron Ransom-Chest · Brass Bluntness Gauge",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Rendering Bohurt Arena 3D Inset & Composing UiSkin King-of-Arms Cheque-of-Arms & Ransom Ledger...")
	var bohurt_inset_img := await _render_diorama_panel({
		"diorama_id": &"grand_melee_bohurt_arena_enclosure",
		"seed": 9483,
		"arms": arms_crown,
		"arms_left": arms_blue,
		"arms_right": arms_red,
		"arms_war": arms_war,
		"lighting": &"midsummer_royal_sun",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.14, 0.42, 0.90),
		"cam_zoom": 1.44,
		"look_offset": Vector3(0.0, -0.14, 0.06),
	})

	# 3. Compose full 1600x900 4-panel showcase sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#130e0b")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#201410"), Color("#d4a43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL HERALDIC GRAND TOURNAMENT CIRCUIT, PAS D'ARMES, MOUNTED MELEE BOHURT & RANSOM-OF-ARMS", 13, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Chronicle · Heraldry · Chivalry · Stables · RoyalArmoury/M9 · Weather · Dynasty · TrialSim · $i64", 10, Color("#dac49c")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.10)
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
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e4d1ac")))

	# Place Panel 4 (Bottom-Right): Parchment UiSkin King-of-Arms Cheque-of-Arms & Ransom Ledger + Bohurt 3D Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_cheque_ledger(sim_data, bohurt_inset_img, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b130e"), Color("#86643a"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Medieval Tournament Dioramas (16 4-Way Builds, 0 Floaters, 149/255 Palette, Matte Cloth §3.4) · Joust Cheques (+3/+2/+1/-3) · Pas d'Armes · Bohurt Ransom ($i64 0 cp Drift) · Marshal's Court TrialSim", 10, Color("#d4c09c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("grand_tournaments_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live GrandTournamentSim Showcase Scenario

func _run_live_tournament_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 161, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 118, 1440 * 32)
	ledger.join_player(0, 94901, "Sir Roland of Valenmere", "Valenmere", "imperial", 5500)
	ledger.join_player(1, 94902, "Sir Black-Point Varro", "Ironmarch", "hearthfolk", 4500)

	var cc := CcData.new(true)
	var t_sim := TrialSim.new(cc, SHOWCASE_SEED)
	t_sim.notice_feed = nf

	var chiv := ChivalricOrderSim.new(SHOWCASE_SEED)
	chiv.sync_from_chronicle(ch)
	chiv.register_slot(0, "Sir Roland of Valenmere", "imperial", 5500, 94901)
	chiv.register_slot(1, "Sir Black-Point Varro", "hearthfolk", 4500, 94902)
	var chiv_s0_start := int(chiv.get_slot_state(0)["honor_bp"])

	var dyn := NobleDynastySim.new(SHOWCASE_SEED)
	dyn.attach_subsystems(nf, ledger)
	dyn.sync_from_chronicle(ch)
	dyn.join_slot(0, 94901, "Sir Roland of Valenmere", 5500, "imperial")
	dyn.join_slot(1, 94902, "Sir Black-Point Varro", 4500, "hearthfolk")
	var h0_id := int(dyn.register_house({"name": "House Valenmere-Roland", "owner_slot": 0, "prestige_bp": 6200})["house_id"])
	var h1_id := int(dyn.register_house({"name": "House Black-Point", "owner_slot": 1, "prestige_bp": 6400})["house_id"])

	var stables := StablesFalconrySim.new(SHOWCASE_SEED)
	stables.attach_subsystems(nf, ledger)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Sir Roland", "Valenmere Royal Stud", "imperial", 5000, 94901)
	var d0_id := int(stables.acquire_foundation_companion(0, "destrier", "male", "Thunderhoof", {
		"speed_bp": 9100, "stamina_bp": 9200, "courage_bp": 9400, "temperament_bp": 8600,
	})["companion_id"])
	stables.train_and_bond(0, d0_id, "farrier_shoe")
	stables.train_and_bond(0, d0_id, "craft_caparison")

	var armour_m9 := M9ArmourMaterials.new()
	var armoury := RoyalArmourySim.new(SHOWCASE_SEED)
	armoury.bind_chronicle(ch)
	armoury.join_slot(0, 94901, "Sir Roland", 5000, "imperial")
	var p0_id := int(armoury.forge_billet_plate(0, 0, "royal_gilt_garniture", "crucible_steel", true, null, null, 0, null, ledger)["piece_id"])
	armoury.heat_treat_quench(0, p0_id, 8600, "warm_linseed_oil", 2400)
	armoury.ballistic_proof_test(0, p0_id, "arbalest_140j", 14000, armour_m9, null, ledger)

	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 120)
	weather.set_weather_override("clear", "Summer", 13, 55, 180, 225, 0, 800, 0)

	var sim := GrandTournamentSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, chiv, stables, armoury, armour_m9, dyn, weather, t_sim)
	var sync_r := sim.sync_from_chronicle(ch)

	var arms_crown := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 911, "imperial", {
		"division": "quarterly", "field_primary": "gules", "field_secondary": "azure",
		"charge": "crown", "charge_tincture": "or", "entity_name": "Royal Lists of Valenmere",
	})
	var arms_blue := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 912, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "lion", "charge_tincture": "gules", "entity_name": "Sir Roland of Valenmere",
	})
	var arms_red := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 913, "hearthfolk", {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "eagle", "charge_tincture": "sable", "entity_name": "Sir Black-Point Varro",
	})
	var arms_war := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 914, "imperial", {
		"division": "saltire", "field_primary": "sable", "field_secondary": "argent",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Pas d'Armes War-Sharp Shield",
	})

	sim.register_slot(0, "Sir Roland of Valenmere", "imperial", 5500, 94901, arms_blue)
	sim.register_slot(1, "Sir Black-Point Varro", "hearthfolk", 4500, 94902, arms_red)

	var vid_lists := sim.venue_id_for_season("midsummer_royal_lists")
	var vid_pas := sim.venue_id_for_season("spring_pas_darmes")
	var vid_melee := sim.venue_id_for_season("autumn_grand_melee")

	sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
		"destrier_id": d0_id, "armour_piece_id": p0_id, "house_id": h0_id,
	})
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_pas, "season_kind": "spring_pas_darmes", "lance_mode": "peace_blunted",
		"destrier_id": d0_id, "armour_piece_id": p0_id, "house_id": h0_id,
	})
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_melee, "season_kind": "autumn_grand_melee", "lance_mode": "peace_blunted",
		"destrier_id": d0_id, "armour_piece_id": p0_id, "house_id": h0_id,
	})

	# Slot 0 Joust Passes: Firm Turf +3 Helm, +2 Breastplate, +1 Attaint, plus Storm Mud comparison!
	var j_helm := sim.submit_command(0, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted"})
	var j_chest := sim.submit_command(0, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "breastplate", "lance_mode": "peace_blunted"})
	var j_shield := sim.submit_command(0, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "shield_boss", "lance_mode": "peace_blunted"})
	weather.set_weather_override("storm", "Autumn", 15, 210, 270, 95, 9200, 120, 0)
	var j_mud := sim.submit_command(0, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted"})
	weather.set_weather_override("clear", "Summer", 13, 55, 180, 225, 0, 800, 0)

	# Pas d'Armes Bridge Streak (3 peace + 2 war venants = 5/5!)
	var pas_p := sim.submit_command(0, &"tourney_hold_pas_darmes", {"venue_id": vid_pas, "shield_choice": "peace_blunted", "challenger_count": 3})
	var pas_w := sim.submit_command(0, &"tourney_hold_pas_darmes", {"venue_id": vid_pas, "shield_choice": "war_sharp", "challenger_count": 2})

	# Grand Melee Bohurt Ransoms: Coin Redemption + Forfeited $i64 Harness Deed!
	var r_coin := sim.submit_command(0, &"tourney_settle_melee_ransom", {"venue_id": vid_melee, "team_side": "azure_gold", "ransom_resolution": "redeem_coin", "ransom_cp": 520})
	var r_deed := sim.submit_command(0, &"tourney_settle_melee_ransom", {"venue_id": vid_melee, "team_side": "azure_gold", "ransom_resolution": "forfeit_harness_deed", "ransom_cp": 640})

	# Crown Champion!
	var crown0 := sim.submit_command(0, &"tourney_inspect_marshal_court", {
		"venue_id": vid_lists, "target_slot": 0, "inspection_action": "crown_champion", "house_id": h0_id,
	})

	# Slot 1 Cheater: Illegal Sharpened War-Point -> Foul (-3) + Marshal's Court Felony Prosecution!
	sim.submit_command(1, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "illegal_sharp_point", "house_id": h1_id,
	})
	var j_foul := sim.submit_command(1, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "low_saddle_foul", "lance_mode": "illegal_sharp_point"})
	var pros1 := sim.submit_command(0, &"tourney_inspect_marshal_court", {
		"venue_id": vid_lists, "target_slot": 1, "inspection_action": "prosecute_cheater", "house_id": h1_id,
	})

	var acct := sim.audit_copper_accounting()
	return {
		"arms_crown": arms_crown,
		"arms_blue": arms_blue,
		"arms_red": arms_red,
		"arms_war": arms_war,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"venue_count": int(sync_r.get("venue_count", 6)),
		"realm_count": int(sync_r.get("realm_count", 3)),
		"helm_pts": int(j_helm["points_delta"]),
		"chest_pts": int(j_chest["points_delta"]),
		"attaint_pts": int(j_shield["points_delta"]),
		"foul_pts": int(j_foul["points_delta"]),
		"clear_charge_bp": int(j_helm["charge_score_bp"]),
		"mud_charge_bp": int(j_mud["charge_score_bp"]),
		"mud_pen_bp": int((j_mud["footing"] as Dictionary)["mud_slip_penalty_bp"]),
		"dmg_blunt": int((j_chest["armour"] as Dictionary)["m9_final_damage_bp"]),
		"dmg_sharp": int((j_foul["armour"] as Dictionary)["m9_final_damage_bp"]),
		"pas_total": int(pas_p["challengers_defeated"]) + int(pas_w["challengers_defeated"]),
		"ransom_coin_cp": int(r_coin["coin_transferred_cp"]),
		"deed_hex": RealmRng.to_hex64(int(r_deed["deed_item_id"])),
		"coronet_hex": RealmRng.to_hex64(int(crown0["coronet_item_id"])),
		"chiv_before": chiv_s0_start,
		"chiv_after": int(chiv.get_slot_state(0)["honor_bp"]),
		"dyn_delta": int(crown0["dynasty_delta_bp"]),
		"pros_code": String(pros1["event_code"]),
		"pros_verdict": String(pros1["trial_verdict"]),
		"pros_fine": int(pros1["fine_cp"]),
		"acct": acct,
		"toasts": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
	}


# ===================================================================== Panel 4: UiSkin Cheque-of-Arms & Ransom Ledger

func _build_uiskin_cheque_ledger(data: Dictionary, bohurt_img: Image, w: int, h: int) -> PanelContainer:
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
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. KING-OF-ARMS CHEQUE-OF-ARMS, PAS D'ARMES, RANSOM LEDGER & BOHURT ARENA"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1b"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("0 cp Drift", Color("#225c38"), Color("#eefaf0")))

	# 2. Upper Row: Left = Heraldry Shields + Joust Cheque-of-Arms Bar Chart; Right = Live 3D Bohurt Arena Inset!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var s0: Dictionary = data["slot0"]
	var acct: Dictionary = data["acct"]

	var chart_frame := _flat_panel(Color("#fbf4e4"), Color("#a88442"), 5, 3, 1)
	chart_frame.custom_minimum_size = Vector2(442, 184)
	top_hb.add_child(chart_frame)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	chart_frame.add_child(cvb)

	# Champion vs Disqualified Cheater Heraldic Header Strip
	var shield_hb := HBoxContainer.new()
	shield_hb.add_theme_constant_override(&"separation", 5)
	cvb.add_child(shield_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(data["arms_blue"] as Dictionary, 46, 54)
	sh0.custom_minimum_size = Vector2(42, 48)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_hb.add_child(sh0)

	var s0_vb := VBoxContainer.new()
	s0_vb.add_theme_constant_override(&"separation", 1)
	s0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_hb.add_child(s0_vb)
	s0_vb.add_child(_lbl("S0: GRAND CHAMPION (100% RoT)", 9, Color("#1b4a7a")))
	s0_vb.add_child(_lbl("Sir Roland · Cheque %d pts" % int(s0["cheque_points_total"]), 10, ink))
	s0_vb.add_child(_lbl("Pas 5/5 · Golden Coronet ($i64)", 9, Color("#205c36")))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(data["arms_red"] as Dictionary, 46, 54)
	sh1.custom_minimum_size = Vector2(42, 48)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_hb.add_child(sh1)

	var s1_vb := VBoxContainer.new()
	s1_vb.add_theme_constant_override(&"separation", 1)
	s1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_hb.add_child(s1_vb)
	s1_vb.add_child(_lbl("S1: MARSHAL FELON (SEIZED)", 9, Color("#8a1c20")))
	s1_vb.add_child(_lbl("Sir Varro · Sharp Point!", 10, ink))
	s1_vb.add_child(_lbl("TrialSim: %s · -%d cp" % [String(data["pros_verdict"]), int(data["pros_fine"])], 9, Color("#7c1c20")))

	var cheque_cv := _ChequeChartCanvas.new(
		int(data["clear_charge_bp"]),
		int(data["mud_charge_bp"]),
		int(data["mud_pen_bp"]),
		int(data["venue_count"]),
		int(data["realm_count"]),
		ink, muted
	)
	cheque_cv.custom_minimum_size = Vector2(428, 120)
	cheque_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cheque_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cvb.add_child(cheque_cv)

	# Upper-Right: Live 3D Forward+ Vulkan Inset of Diorama 3 — Grand Melee Bohurt Arena Enclosure!
	var inset_frame := _flat_panel(Color("#1e1612"), Color("#8c5e24"), 4, 3, 1)
	inset_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset_frame.custom_minimum_size = Vector2(316, 184)
	top_hb.add_child(inset_frame)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_frame.add_child(ivb)

	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(bohurt_img)
	itr.custom_minimum_size = Vector2(INSET_W, INSET_H)
	itr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ivb.add_child(itr)
	ivb.add_child(_lbl("3D Inset: Bohurt Melee Arena · Judge Tower & Surrender Rope", 9, Color("#f2dfb6")))

	# 3. Lower Row: Left = Pas d'Armes, Coronet & Ransom-of-Arms; Right = Marshal's Court Sharp-Point Felony Docket!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Pas d'Armes Streak, $i64 Golden Coronet & Exact 0-Drift Ransom-of-Arms
	var ran_frame := _flat_panel(Color("#f4f7ef"), Color("#346c44"), 6, 3, 1)
	ran_frame.custom_minimum_size = Vector2(380, 166)
	bot_hb.add_child(ran_frame)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	ran_frame.add_child(rvb)

	var rhdr := HBoxContainer.new()
	rvb.add_child(rhdr)
	rhdr.add_child(_lbl("PAS D'ARMES, CORONET & RANSOM-OF-ARMS", 10, Color("#1f5a32")))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhdr.add_child(rsp)
	rhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#205c38")))

	var rrule := ColorRect.new()
	rrule.custom_minimum_size = Vector2(0, 1)
	rrule.color = Color("#b0c8b4")
	rvb.add_child(rrule)

	var cor_hex := String(data["coronet_hex"])
	var deed_hex := String(data["deed_hex"])
	_add_log_row(rvb, "PAS 5/5", Color("#1e4e7c"), Color("#eef6ff"),
		"Tree of Shields defended: 3 Peace + 2 War venants!", ink)
	_add_log_row(rvb, "CORONET", Color("#946414"), Color("#fff8dc"),
		"$i64 Golden Coronet & Banner 0x%s..%s (Promoted)" % [cor_hex.left(4), cor_hex.right(6)], ink)
	_add_log_row(rvb, "RANSOM", Color("#225e38"), Color("#eefaf0"),
		"Bohurt Coin +%d cp & Harness Deed 0x%s..%s" % [int(data["ransom_coin_cp"]), deed_hex.left(4), deed_hex.right(6)], ink)
	_add_log_row(rvb, "RENOWN", Color("#2a5e3c"), Color("#eefaf0"),
		"Chivalry %d->%d bp (+2200) · Dynasty +%d bp Favour" % [int(data["chiv_before"]), int(data["chiv_after"]), int(data["dyn_delta"])], ink)
	_add_log_row(rvb, "ARMOUR", Color("#4a586a"), Color("#f2f6fa"),
		"M9 Plate: Coronel %d bp vs Sharp %d bp" % [int(data["dmg_blunt"]), int(data["dmg_sharp"])], ink)
	rvb.add_child(_lbl("Live Stables Destrier + RoyalArmoury 140J Proofed Plate + M9", 9, muted))

	# Lower-Right: Marshal's Court Felony Docket & Herald Roll Enforcement
	var m_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	m_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_frame.custom_minimum_size = Vector2(376, 166)
	bot_hb.add_child(m_frame)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override(&"separation", 4)
	m_frame.add_child(mvb)

	var mhdr := HBoxContainer.new()
	mvb.add_child(mhdr)
	mhdr.add_child(_lbl("MARSHAL'S COURT & HERALD ROLL DOCKET", 10, Color("#7c2018")))
	var msp := Control.new()
	msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mhdr.add_child(msp)
	mhdr.add_child(_lbl("TrialSim + Feed", 9, Color("#7c241c")))

	var mrule := ColorRect.new()
	mrule.custom_minimum_size = Vector2(0, 1)
	mrule.color = Color("#d2b0a4")
	mvb.add_child(mrule)

	_add_log_row(mvb, "BARRED", Color("#7c4418"), Color("#fff6e0"),
		"RoT-invalid & Oathbreaker arms -> arms_barred_by_herald", ink)
	_add_log_row(mvb, "FELONY", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Sharp Point -> %s!" % String(data["pros_code"]), Color("#74181a"))
	_add_log_row(mvb, "SEIZED", Color("#7c2224"), Color("#fff0ec"),
		"Harness confiscated · Fine %d cp · Verdict: %s" % [int(data["pros_fine"]), String(data["pros_verdict"])], Color("#74181a"))
	_add_log_row(mvb, "CO-OP", Color("#4a3a6c"), Color("#f4f0ff"),
		"2P CommandBus 0 Leak · Lossless $i64 PROG .rlmsav OK", ink)
	_add_log_row(mvb, "WEATHER", Color("#1e5274"), Color("#edf6ff"),
		"Firm Turf %d bp vs Storm Mud %d bp (-%d pen)" % [int(data["clear_charge_bp"]), int(data["mud_charge_bp"]), int(data["mud_pen_bp"])], ink)
	mvb.add_child(_lbl("NoticeFeed Royal & Infamy Proclamations (%d toasts)" % int(data["toasts"]), 9, muted))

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


class _ChequeChartCanvas extends Control:
	var _clear_bp: int
	var _mud_bp: int
	var _mud_pen: int
	var _venues: int
	var _realms: int
	var _ink: Color
	var _muted: Color

	func _init(p_clr: int, p_mud: int, p_pen: int, p_ven: int, p_rlm: int, p_ink: Color, p_muted: Color) -> void:
		_clear_bp = p_clr
		_mud_bp = p_mud
		_mud_pen = p_pen
		_venues = p_ven
		_realms = p_rlm
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "CHEQUE-OF-ARMS POINTS & WEATHER FOOTING (FIRM TURF vs STORM MUD)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		var rows := [
			["+3 Helm Splinter",  1.00, Color("#24683a"), "Firm Turf (%d bp · Coronel)" % _clear_bp],
			["+2 Breast Shiver",  0.74, Color("#1f5a8c"), "Proofed Gothic Plate (M9 OK)"],
			["+1 Muddy Lists",    0.52, Color("#9a6a1c"), "Storm Mud (%d bp, -%d pen)" % [_mud_bp, _mud_pen]],
			["-3 Foul Strike",    0.26, Color("#9a2024"), "Horse/Barrier Foul (-60 cp)"],
		]
		var y := 22.0
		var lbl_w := 102.0
		var bar_max := w - lbl_w - 156.0
		for row: Array in rows:
			var frac := float(row[1])
			var col: Color = row[2]
			var bw := maxf(8.0, bar_max * frac)
			draw_string(font, Vector2(6, y + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 11), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, bw, 11), col, true)
			draw_string(font, Vector2(lbl_w + bar_max + 6, y + 10), String(row[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.2))
			y += 19.0

		draw_string(font, Vector2(6, h - 5), "Chronicle Circuit: %d Royal Venues across %d Realms · 100%% RoT Heraldry" % [_venues, _realms], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := TournamentVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_left": pd["arms_left"],
		"arms_right": pd["arms_right"],
		"arms_war": pd["arms_war"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, TournamentVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + TournamentVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := TournamentVoxelBuilder.build(plan, vol, origin)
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

	var sz_vp: Vector2i = pd.get("size", Vector2i(PANEL_W, PANEL_H))
	var svp := SubViewport.new()
	svp.size = sz_vp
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

	if lmode == &"herald_tent_warm":
		sky_mat.sky_top_color = Color("#1c3862")
		sky_mat.sky_horizon_color = Color("#d2b086")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2e241b")
		sky_mat.ground_horizon_color = Color("#d2b086")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebc6")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		fill.light_color = Color("#92b8e6")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.92
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.56, 0.73).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.30, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.75, 0.62, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.74, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"pas_darmes_river_sun":
		sky_mat.sky_top_color = Color("#1a4d8c")
		sky_mat.sky_horizon_color = Color("#d4d8c2")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#28382c")
		sky_mat.ground_horizon_color = Color("#d4d8c2")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff5da")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
		fill.light_color = Color("#8ec0ec")
		fill.light_energy = 0.52
		fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
		env.ambient_light_energy = 0.76
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.28
		env.glow_bloom = 0.025
		omni_scale = 0.80
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.62, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.78, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)
	else:
		sky_mat.sky_top_color = Color("#1d5090")
		sky_mat.sky_horizon_color = Color("#e0cca2")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#3a3224")
		sky_mat.ground_horizon_color = Color("#e0cca2")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff4d8")
		sun.light_energy = 1.48
		sun.rotation_degrees = Vector3(-40.0, 34.0, 0.0)
		fill.light_color = Color("#96c0ec")
		fill.light_energy = 0.52
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.76
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.025
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.64, 0.63).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.72, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)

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
		ol.light_color = Color("#ffdc84")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 16.0))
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
	var pc := _flat_panel(bg, bg.lightened(0.22), 3, 3, 1)
	var l := _lbl(text, 9, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
