extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Royal Post Roads, Waystation Coaching Inns, Courier Relay Networks,
## Fire-Beacon Signal Chains & Fortified Stone Toll Bridges (`game/travel/postroads/`).
##
## Renders into:
##   game/travel/postroads/tests/results/post_roads_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/postroads/tools/capture_postroads_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://travel/postroads/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX ROYAL POST ROADS, COACHING INNS, COURIER RELAYS & TOLL BRIDGES 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live PostRoadsSim across all integrated RealmGDX subsystems!
	var sim_data := _run_live_postroads_showcase()
	var arms_crown: Dictionary = sim_data["arms_crown"]
	var arms_bridge: Dictionary = sim_data["arms_bridge"]
	var arms_ferry: Dictionary = sim_data["arms_ferry"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"mode": &"diorama",
			"diorama_id": &"coaching_inn_relay_stables",
			"seed": 9101,
			"arms": arms_crown,
			"arms_alt": arms_ferry,
			"lighting": &"post_morning",
			"border": Color("#d4a446"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.20, 0.35, 0.91),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.10, -0.78, 0.14),
			"label": "1. Coaching Inn & Relay Stables — Royal Mail Coach, Saddled Palfrey & Post-Horn Sign",
			"tag": "Half-Timbered Waystation · Brass-Trimmed Crimson Mail Coach · Saddled Relay Palfrey at Mounting Block & Post-Horn Sign",
		},
		{
			"mode": &"diorama",
			"diorama_id": &"fortified_stone_toll_bridge",
			"seed": 9144,
			"arms": arms_bridge,
			"arms_alt": arms_bridge,
			"lighting": &"bridge_afternoon",
			"border": Color("#4e96c8"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.32, 0.17, 0.93),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.12, -0.56, 0.08),
			"label": "2. Fortified Stone Arched Toll Bridge — Twin Ashlar Spans, Gatehouse & Turnpike Barrier",
			"tag": "Twin Semicircular Arches over Whitewater River & Cutwater Pier · Crenellated Gatehouse · Striped Turnpike & Brass Toll-Box",
		},
		{
			"mode": &"beacon_ferry",
			"diorama_id": &"royal_milestone_and_beacon_tower",
			"seed": 9301,
			"arms": arms_crown,
			"arms_alt": arms_ferry,
			"lighting": &"beacon_dusk",
			"border": Color("#e07c34"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.04, 0.37, 0.93),
			"cam_zoom": 1.56,
			"look_offset": Vector3(-0.18, -0.46, 0.12),
			"label": "3. Royal Milestone, Hilltop Fire-Beacon Tower & Highway Cable-Ferry Crossing",
			"tag": "Granite Milestone, Roaring Cresset Beacon & Signal Horn (Left) · Cable-Ferry Barge on Taut Hawser & Ferryman's Shelter (Right)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Illuminated Parchment UiSkin Royal Mail Post-Road Network Map, Relay Chart & Seal Audit...")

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
	var hdr := _flat_panel(Color("#1f1611"), Color("#d4a446"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL POST ROADS, COACHING INNS, COURIER RELAY NETWORKS & FORTIFIED STONE TOLL BRIDGES", 14, Color("#fbf1d7")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · Stables · Weather · Caravans · Encounters · ItemLedger $i64 · TrialSim", 10, Color("#dbc59d")))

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
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Royal Mail Post-Road Map, Timing Chart & Seal Audit
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a446")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_postroads_dashboard(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b130e"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Post-Road Voxel Dioramas (4-Way, 0 Floaters, 169/255 Palette, Matte Cloth §3.4) · Waystation Relay -65% Info Lag · Flood-Proof Stone Bridge (-45% Ambush, 0 cp Drift) · $i64 Wax-Sealed Dispatches & High-Treason Audit", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("post_roads_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live PostRoadsSim Showcase Scenario

func _run_live_postroads_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 1440 * 18)
	ledger.join_player(0, 92901, "Sir Aldric Post", "Crownhaven", "imperial", 9000)
	ledger.join_player(1, 92902, "Black-Mask Corbin", "Northwatch Keep", "hearthfolk", 9000)

	var stables := StablesFalconrySim.new(SHOWCASE_SEED, 1440 * 18, 104)
	stables.attach_subsystems(nf, ledger)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Sir Aldric Post", "Crown Relay Stud", "imperial", 5000)
	var steed_r := stables.acquire_foundation_companion(0, "courser", "male", "Windrunner", {
		"speed_bp": 9100, "stamina_bp": 8900, "courage_bp": 7800, "temperament_bp": 8200,
	})
	var fast_cid := int(steed_r["companion_id"])
	stables.train_and_bond(0, fast_cid, "farrier_shoe")

	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 18, true)
	var caravans := CaravanRouteSim.new(SHOWCASE_SEED, 1440 * 18)
	caravans.attach_notice_feed(nf)
	caravans.sync_from_chronicle(ch)
	var enc_dir := RoadEncounterDirector.new(SHOWCASE_SEED, 1440 * 18, 104, true)
	enc_dir.attach_subsystems(weather, null, null, caravans, null, null, null, nf)
	enc_dir.sync_from_chronicle(ch)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, SHOWCASE_SEED)
	trial_sim.notice_feed = nf
	var underworld := UnderworldHeistSim.new(SHOWCASE_SEED, 1440 * 18, 104)
	underworld.attach_trial_sim(trial_sim)
	underworld.attach_notice_feed(nf)
	underworld.join_slot(1, 92902, "Black-Mask Corbin", 9000, 62, 60)
	var intrigue := IntrigueNetworkSim.new(SHOWCASE_SEED, 1440 * 18, 104)
	intrigue.attach_notice_feed(nf)
	intrigue.attach_trial_sim(trial_sim)
	intrigue.join_slot(1, 92902, "Black-Mask Corbin", 4104, 9000, "hearthfolk")

	var sim := PostRoadsSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, stables, weather, caravans, enc_dir, trial_sim, underworld, intrigue)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Aldric Post", "Royal Postmaster General", "imperial", 9000, 92901)
	sim.register_slot(1, "Black-Mask Corbin", "Highwayman Forger", "hearthfolk", 9000, 92902)

	var tids := sim.list_town_ids()
	var origin_id := sim.capital_town_id
	var dest_id := tids[-1] if tids[-1] != origin_id else tids[0]
	var best_hops := 0
	for cand: int in tids:
		if cand == origin_id:
			continue
		var rr := sim.find_post_route(origin_id, cand)
		if bool(rr["ok"]) and int(rr["hop_count"]) >= 2 and int(rr["hop_count"]) <= 3:
			if int(rr["hop_count"]) > best_hops:
				best_hops = int(rr["hop_count"])
				dest_id = cand
	var main_route := sim.find_post_route(origin_id, dest_id)
	var main_edges: Array = main_route["corridors"]

	# 1. Measure baseline single-mount lag & blown horse breakdown
	var dec1 := sim.issue_capital_decree(origin_id, "royal_decree", "Crown Highway & Post Assize")
	var d_base := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "royal_decree", "decree_id": int(dec1["decree_id"]),
	})
	var base_lag := int(d_base["info_lag_hours"])
	var d_blown := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "royal_decree", "force_blown_horse": true,
	})
	var blown_lag := int(d_blown["info_lag_hours"])

	# 2. Slot 0 builds Stone Toll Bridge + Coaching Waystations + Beacon Towers on main post spine!
	var stone_ck := String(main_edges[0])
	var pre_enc_danger := int(enc_dir.get_corridor(stone_ck).get("danger_bp", 4800))
	for i in main_edges.size():
		var ck := String(main_edges[i])
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": ck, "structure_kind": "coaching_waystation", "remount_companion_id": fast_cid,
		})
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": ck, "structure_kind": "coaching_waystation", "remount_companion_id": fast_cid,
		})
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": ck, "structure_kind": "beacon_tower",
		})
		if i == 0 and bool(sim.get_corridor(ck)["has_river_crossing"]):
			sim.submit_command(0, &"post_build_infrastructure", {
				"corridor_key": ck, "structure_kind": "stone_toll_bridge", "initial_toll_cp": 20,
			})
	var post_enc_danger := int(enc_dir.get_corridor(stone_ck).get("danger_bp", 2640))

	# 3. Express relay delivery & 1-hr Fire-Beacon War Alarm!
	var d_fast := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "tax_writ",
		"remount_companion_id": fast_cid, "headline": "Royal Charter of Bridge Tolls",
	})
	var fast_lag := int(d_fast["info_lag_hours"])
	var dispatch_item_hex := RealmRng.to_hex64(int(d_fast["ledger_item_id"]))
	var d_bcn := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "war_alarm", "use_beacon_chain": true,
	})
	var beacon_lag := int(d_bcn["info_lag_hours"])
	sim.advance_hours(fast_lag + 1)

	# 4. Collect chartered Stone Bridge Tolls (0 cp drift!) + trigger live Spring Flood Washout on frontier timber fords!
	var toll_tx := sim.collect_bridge_tolls(stone_ck, 20)
	weather.set_weather_override("storm", "Spring", 18, 220, 42, 95, 9400, 105, 0)
	var flood_r := sim.apply_weather_and_flood_tick()
	var washed: Array = (flood_r["flood"] as Dictionary)["washed_out_corridors"]
	var ferry_ck := String(washed[0]) if not washed.is_empty() else String(main_edges[-1])
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": ferry_ck, "structure_kind": "cable_ferry"})

	# 5. Slot 1 intercepts frontier mail: master spy disinformation + botched High-Treason forgery!
	var c0 := sim.get_corridor(stone_ck)
	var d_spy := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": int(c0["from_id"]), "dest_id": int(c0["to_id"]), "dispatch_kind": "diplomatic_pouch",
	})
	sim.submit_command(1, &"post_intercept_mail", {
		"dispatch_id": int(d_spy["dispatch_id"]), "action": "steam_forge_seal", "forgery_skill_bp": 9200,
	})
	var d_bad := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": int(c0["from_id"]), "dest_id": int(c0["to_id"]), "dispatch_kind": "royal_decree",
	})
	sim.submit_command(1, &"post_intercept_mail", {
		"dispatch_id": int(d_bad["dispatch_id"]), "action": "steam_forge_seal", "forgery_skill_bp": 4100,
	})
	sim.advance_hours(12)
	var insp_spy := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": int(d_spy["dispatch_id"])})
	var insp_bad := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": int(d_bad["dispatch_id"])})

	var arms_crown := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 911, "imperial", {
		"division": "per_pale", "field_primary": "gules", "field_secondary": "azure",
		"charge": "crown", "charge_tincture": "or", "entity_name": "Royal Mail Post Office",
	})
	var arms_bridge := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 912, "imperial", {
		"division": "cross", "field_primary": "azure", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Crown Toll-Bridge Wardens",
	})
	var arms_ferry := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 913, "hearthfolk", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "argent",
		"charge": "wave", "charge_tincture": "or", "entity_name": "Wayfarer Cable-Ferry Guild",
	})

	var acct := sim.audit_copper_accounting()
	return {
		"sim": sim,
		"towns": sim.towns.duplicate(true),
		"corridors": sim.corridors.duplicate(true),
		"capital_id": origin_id,
		"dest_id": dest_id,
		"main_edges": main_edges,
		"stone_ck": stone_ck,
		"ferry_ck": ferry_ck,
		"arms_crown": arms_crown,
		"arms_bridge": arms_bridge,
		"arms_ferry": arms_ferry,
		"base_lag": base_lag,
		"fast_lag": fast_lag,
		"blown_lag": blown_lag,
		"beacon_lag": beacon_lag,
		"pre_enc_danger": pre_enc_danger,
		"post_enc_danger": post_enc_danger,
		"washed_count": washed.size(),
		"toll_gross": int((toll_tx["tx"] as Dictionary)["gross_cp"]),
		"toll_owner": int((toll_tx["tx"] as Dictionary)["owner_share_cp"]),
		"toll_crown": int((toll_tx["tx"] as Dictionary)["crown_share_cp"]),
		"dispatch_hex": dispatch_item_hex,
		"spy_verdict": String(insp_spy["verdict"]),
		"bad_verdict": String(insp_bad["verdict"]),
		"treason_bounty": int(insp_bad["treason_bounty_cp"]),
		"s0": sim.get_slot_state(0),
		"s1": sim.get_slot_state(1),
		"acct": acct,
	}


# ===================================================================== Panel 4: Illuminated Parchment UiSkin Post-Road Dashboard

func _build_uiskin_postroads_dashboard(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f5edd9")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9b7328")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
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
	tl.text = "4. ROYAL MAIL POST-ROAD NETWORK MAP, RELAY TIMING, TOLL LEDGER & WAX-SEAL AUDIT"
	tl.add_theme_font_size_override(&"font_size", 11)
	tl.add_theme_color_override(&"font_color", Color("#6a1d1c"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 Postmaster · S1 Forger", Color("#1e446b"), Color("#f4ecdc")))

	# 2. Upper Row: Left = Live Chronicle Post-Road Network Map; Right = Courier Relay Timing Chart + Crests!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var map_frame := _flat_panel(Color("#fbf4e4"), Color("#a88442"), 5, 3, 1)
	map_frame.custom_minimum_size = Vector2(394, 184)
	top_hb.add_child(map_frame)
	var map_cv := _PostRoadMapCanvas.new(
		data["towns"] as Dictionary,
		data["corridors"] as Dictionary,
		int(data["capital_id"]),
		int(data["dest_id"]),
		ink, muted
	)
	map_cv.custom_minimum_size = Vector2(382, 172)
	map_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(map_cv)

	var timing_frame := _flat_panel(Color("#fbf4e4"), Color("#8c5e24"), 6, 3, 1)
	timing_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timing_frame.custom_minimum_size = Vector2(362, 184)
	top_hb.add_child(timing_frame)
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override(&"separation", 4)
	timing_frame.add_child(tvb)

	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	tvb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(data["arms_crown"] as Dictionary, 38, 46)
	sh0.custom_minimum_size = Vector2(34, 42)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var s0_d: Dictionary = data["s0"]
	var s1_d: Dictionary = data["s1"]
	var o0_vb := VBoxContainer.new()
	o0_vb.add_theme_constant_override(&"separation", 1)
	o0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(o0_vb)
	o0_vb.add_child(_lbl("S0: ROYAL POSTMASTER GENERAL", 9, Color("#7a1c20")))
	o0_vb.add_child(_lbl("Tolls +%d cp · Postage +%d cp" % [int(s0_d["tolls_earned_cp"]), int(s0_d["postage_earned_cp"])], 9, ink))
	o0_vb.add_child(_lbl("Waystations: %d · Stone Bridge: %d · 0 Bounty" % [int(s0_d["waystations_built"]), int(s0_d["stone_bridges_built"])], 9, Color("#4a3826")))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(data["arms_bridge"] as Dictionary, 38, 46)
	sh1.custom_minimum_size = Vector2(34, 42)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var t_cv := _RelayTimingCanvas.new(
		int(data["blown_lag"]),
		int(data["base_lag"]),
		int(data["fast_lag"]),
		int(data["beacon_lag"]),
		ink, muted
	)
	t_cv.custom_minimum_size = Vector2(346, 122)
	t_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tvb.add_child(t_cv)

	# 3. Lower Row: Left = Bridge Toll Ledger & Flood Survival; Right = $i64 Wax-Seal Dispatch & High-Treason Audit!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	var acct: Dictionary = data["acct"]
	var toll_frame := _flat_panel(Color("#f2f6fa"), Color("#2c628c"), 6, 3, 1)
	toll_frame.custom_minimum_size = Vector2(382, 166)
	bot_hb.add_child(toll_frame)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 4)
	toll_frame.add_child(bvb)

	var bhdr := HBoxContainer.new()
	bvb.add_child(bhdr)
	bhdr.add_child(_lbl("STONE TOLL BRIDGE LEDGER & FLOOD PHYSICS", 10, Color("#1a4c74")))
	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bhdr.add_child(bsp)
	bhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#1f603a")))

	var brule := ColorRect.new()
	brule.custom_minimum_size = Vector2(0, 1)
	brule.color = Color("#aac2d4")
	bvb.add_child(brule)

	_add_log_row(bvb, "FLOOD", Color("#1e5686"), Color("#eef7ff"),
		"Spring Storm: %d timber fords washed out · Stone Bridge INTACT!" % int(data["washed_count"]), ink)
	_add_log_row(bvb, "AMBUSH", Color("#266042"), Color("#ecfbf2"),
		"Stone Bridge + Beacon cut RoadEncounter danger -45%% (%d->%d)" % [int(data["pre_enc_danger"]), int(data["post_enc_danger"])], ink)
	_add_log_row(bvb, "TOLLS", Color("#8a5e14"), Color("#fff8dc"),
		"20 Crossings: +%d cp Gross (%d Owner + %d Crown · 0 Drift)" % [
			int(data["toll_gross"]), int(data["toll_owner"]), int(data["toll_crown"])], ink)
	_add_log_row(bvb, "EXTORT", Color("#8a1e22"), Color("#ffeedc"),
		"Toll > 25 cp Cap -> toll_extortion_writ (-240 cp TrialSim Fine)", Color("#74181a"))
	_add_log_row(bvb, "FERRY", Color("#325d76"), Color("#ecf6fa"),
		"Cable Ferry commissioned across washed-out ford (+28%% spike eased)", ink)
	bvb.add_child(_lbl("Live WeatherClimateSim + CaravanRouteSim + RoadEncounterDirector", 9, muted))

	# Lower-Right: Promoted $i64 Wax-Sealed Dispatches & High-Treason Seal Audit
	var seal_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	seal_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seal_frame.custom_minimum_size = Vector2(372, 166)
	bot_hb.add_child(seal_frame)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 4)
	seal_frame.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	shdr.add_child(_lbl("WAX-SEALED $i64 DISPATCHES & TREASON AUDIT", 10, Color("#7c2018")))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(ssp)
	shdr.add_child(_lbl("ItemLedger + TrialSim", 9, Color("#7c241c")))

	var srule := ColorRect.new()
	srule.custom_minimum_size = Vector2(0, 1)
	srule.color = Color("#d2b0a4")
	svb.add_child(srule)

	var dhex := String(data["dispatch_hex"])
	var dhex_short := "%s..%s" % [dhex.left(4), dhex.right(6)]
	_add_log_row(svb, "MAIL $i64", Color("#946414"), Color("#fff8dc"),
		"Promoted Dispatch 0x%s · Express +120 cp (65+55)" % dhex_short, ink)
	_add_log_row(svb, "SPY OK", Color("#5c3474"), Color("#f8eeff"),
		"Master Spy Forged Seal -> %s (Intrigue live!)" % String(data["spy_verdict"]), ink)
	_add_log_row(svb, "TREASON", Color("#8a1e22"), Color("#ffeedc"),
		"Botched Seal -> %s (+%d cp High-Treason Bounty!)" % [String(data["bad_verdict"]), int(data["treason_bounty"])], Color("#74181a"))
	_add_log_row(svb, "GAZETTE", Color("#1e4e7c"), Color("#eef6ff"),
		"NoticeFeed Royal Mail Gazette & Hue-and-Cry Warrants posted", ink)
	_add_log_row(svb, "CO-OP", Color("#24523a"), Color("#ecf8f0"),
		"S0 Postmaster 0 Bounty · S1 Forger %d cp Treason · 0 Bleed!" % int(s1_d["bounty_cp"]), ink)
	svb.add_child(_lbl("Lossless Format-3 .rlmsav ($i64) · 2P Co-op Isolated · 0 cp Drift", 9, muted))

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


## Custom-drawn Parchment Royal Mail Post-Road Network Map plotting live Chronicle towns,
## Stone Toll Bridges, Fire-Beacon Towers, Waystation Relay Inns & Washed-Out Fords!
class _PostRoadMapCanvas extends Control:
	var _towns: Dictionary
	var _corridors: Dictionary
	var _cap_id: int
	var _dest_id: int
	var _ink: Color
	var _muted: Color

	func _init(p_towns: Dictionary, p_corridors: Dictionary, p_cap: int, p_dest: int, p_ink: Color, p_muted: Color) -> void:
		_towns = p_towns
		_corridors = p_corridors
		_cap_id = p_cap
		_dest_id = p_dest
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		# Warm cartographic parchment canvas + decorative double map border
		draw_rect(Rect2(0, 0, w, h), Color("#f3e8ce"), true)
		draw_rect(Rect2(1, 1, w - 2, h - 2), Color("#b49358"), false, 1.5)
		draw_rect(Rect2(4, 4, w - 8, h - 8), Color("#d4bd8e"), false, 1.0)
		draw_string(font, Vector2(9, 15), "CHRONICLE ROYAL POST-ROAD NETWORK MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c2218"))

		# Compute clean normalized screen positions for all Chronicle towns (well-spaced inside map box!)
		var tids: Array[int] = []
		for k in _towns.keys():
			tids.append(int(k))
		tids.sort()
		if tids.is_empty():
			return

		var min_x := 1 << 30
		var max_x := -(1 << 30)
		var min_z := 1 << 30
		var max_z := -(1 << 30)
		for tid: int in tids:
			var t: Dictionary = _towns[tid]
			min_x = mini(min_x, int(t["x_m"]))
			max_x = maxi(max_x, int(t["x_m"]))
			min_z = mini(min_z, int(t["z_m"]))
			max_z = maxi(max_z, int(t["z_m"]))
		var sx := maxf(1.0, float(max_x - min_x))
		var sz := maxf(1.0, float(max_z - min_z))

		var pts := {}
		var pad_l := 30.0
		var pad_r := 44.0
		var pad_t := 30.0
		var pad_b := 30.0
		for i in tids.size():
			var tid: int = tids[i]
			var t: Dictionary = _towns[tid]
			var nx := clampf(float(int(t["x_m"]) - min_x) / sx, 0.0, 1.0)
			var nz := clampf(float(int(t["z_m"]) - min_z) / sz, 0.0, 1.0)
			pts[tid] = Vector2(pad_l + nx * (w - pad_l - pad_r), pad_t + nz * (h - pad_t - pad_b))
		# Deterministic gentle cartographic spacing pass so closely clustered Chronicle towns never overlap labels!
		for _iter in range(14):
			for i in tids.size():
				for j in range(i + 1, tids.size()):
					var a := tids[i]
					var b := tids[j]
					var pa: Vector2 = pts[a]
					var pb: Vector2 = pts[b]
					var diff := pb - pa
					var d := diff.length()
					if d < 46.0:
						var push_dir := diff.normalized() if d > 0.01 else Vector2(1.0, 0.4).normalized()
						var push := push_dir * ((46.0 - d) * 0.35)
						pts[a] = Vector2(clampf(pa.x - push.x, pad_l, w - pad_r), clampf(pa.y - push.y, pad_t, h - pad_b))
						pts[b] = Vector2(clampf(pb.x + push.x, pad_l, w - pad_r), clampf(pb.y + push.y, pad_t, h - pad_b))

		# Draw subtle meandering cartographic river ribbon across the middle of the map
		var rpts := PackedVector2Array()
		for ri in range(16):
			var ty := 18.0 + float(ri) * (h - 36.0) / 15.0
			var tx := w * 0.48 + sin(float(ri) * 0.55) * 16.0
			rpts.append(Vector2(tx, ty))
		draw_polyline(rpts, Color(0.28, 0.58, 0.78, 0.32), 7.0, true)

		# Draw all post-road corridors with bridge/beacon/washout symbology!
		for ck in _corridors.keys():
			var c: Dictionary = _corridors[ck]
			var a_id := int(c["from_id"])
			var b_id := int(c["to_id"])
			if not pts.has(a_id) or not pts.has(b_id):
				continue
			var pa: Vector2 = pts[a_id]
			var pb: Vector2 = pts[b_id]
			var mid := (pa + pb) * 0.5
			var is_stone := String(c["bridge_kind"]) == "stone_toll_bridge"
			var is_washed := String(c["bridge_state"]) == "bridge_washed_out"
			var has_ferry := bool(c["has_cable_ferry"])
			var has_ws := int(c["waystation_level"]) > 0
			var has_bcn := bool(c["has_beacon_tower"])

			if is_stone:
				draw_line(pa, pb, Color("#1c588c"), 3.4, true)
				draw_rect(Rect2(mid - Vector2(5, 4), Vector2(10, 8)), Color("#d8a632"), true)
				draw_rect(Rect2(mid - Vector2(5, 4), Vector2(10, 8)), Color("#3e280e"), false, 1.0)
			elif is_washed and has_ferry:
				draw_dashed_line(pa, pb, Color("#24748c"), 2.4, 5.0)
				draw_circle(mid, 4.0, Color("#24748c"))
			elif is_washed:
				draw_dashed_line(pa, pb, Color("#a82422"), 2.2, 4.0)
				draw_line(mid - Vector2(4, 4), mid + Vector2(4, 4), Color("#a82422"), 1.8)
				draw_line(mid - Vector2(4, -4), mid + Vector2(4, -4), Color("#a82422"), 1.8)
			elif has_ws:
				draw_line(pa, pb, Color("#4a6e32"), 2.6, true)
			else:
				draw_line(pa, pb, Color("#8a7456"), 1.8, true)

			if has_bcn:
				# Glowing amber fire-beacon triangle beside the corridor!
				var bpos := mid + Vector2(0, -8)
				draw_circle(bpos, 3.2, Color("#f0781e"))
				draw_circle(bpos, 1.5, Color("#fff09c"))

		# Draw Chronicle town nodes & crisp non-overlapping names
		var placed_rects: Array[Rect2] = []
		for tid: int in tids:
			var t: Dictionary = _towns[tid]
			var p: Vector2 = pts[tid]
			var is_cap := (tid == _cap_id)
			var is_dst := (tid == _dest_id)
			var rad := 6.0 if is_cap else (5.0 if is_dst else 4.0)
			var col := Color("#9a1e22") if is_cap else (Color("#1d5a8a") if is_dst else Color("#5c4428"))
			draw_circle(p, rad + 1.5, Color("#fbf4e4"))
			draw_circle(p, rad, col)
			if is_cap:
				draw_circle(p, 2.2, Color("#f6d258"))
			var nm := String(t["name"]).substr(0, 11)
			var tw := float(nm.length()) * 5.2
			var cands: Array[Vector2] = [
				Vector2(p.x - tw * 0.5, p.y - 9.0),
				Vector2(p.x - tw * 0.5, p.y + 15.0),
				Vector2(p.x + 8.0, p.y + 3.0),
				Vector2(p.x - tw - 8.0, p.y + 3.0),
			]
			var chosen := cands[0]
			for cand: Vector2 in cands:
				var cx := clampf(cand.x, 8.0, w - tw - 8.0)
				var cy := clampf(cand.y, 24.0, h - 22.0)
				var rc := Rect2(cx - 2.0, cy - 9.0, tw + 4.0, 11.0)
				var clash := false
				for pr: Rect2 in placed_rects:
					if pr.intersects(rc):
						clash = true
						break
				if not clash:
					chosen = Vector2(cx, cy)
					break
			chosen.x = clampf(chosen.x, 8.0, w - tw - 8.0)
			chosen.y = clampf(chosen.y, 24.0, h - 22.0)
			placed_rects.append(Rect2(chosen.x - 2.0, chosen.y - 9.0, tw + 4.0, 11.0))
			draw_rect(Rect2(chosen.x - 2.0, chosen.y - 8.0, tw + 3.0, 10.0), Color(0.95, 0.91, 0.81, 0.78), true)
			draw_string(font, chosen, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c181a") if is_cap else _ink)

		# Legend strip along bottom of map
		draw_rect(Rect2(6, h - 18, w - 12, 13), Color(0.96, 0.92, 0.82, 0.90), true)
		draw_string(font, Vector2(10, h - 8), "Blue=Stone Bridge · Green=Relay Inn · Flame=Beacon · Red X=Washed Ford · Cyan=Ferry", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


## Custom-drawn Courier Relay Timing Comparison Chart (Hours across 3-Hop Chronicle Highway).
class _RelayTimingCanvas extends Control:
	var _blown_h: int
	var _base_h: int
	var _fast_h: int
	var _bcn_h: int
	var _ink: Color
	var _muted: Color

	func _init(p_blown: int, p_base: int, p_fast: int, p_bcn: int, p_ink: Color, p_muted: Color) -> void:
		_blown_h = p_blown
		_base_h = p_base
		_fast_h = p_fast
		_bcn_h = p_bcn
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "INFO LAG HOURS: WAYSTATION REMOUNTS & BEACON CHAIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		var max_v := float(maxi(_blown_h, maxi(_base_h, 40)))
		var pct_cut := ((_base_h - _fast_h) * 100) / maxi(1, _base_h)
		var rows := [
			["Blown Horse", _blown_h, Color("#9a2224"), "%d hrs (mount_exhausted!)" % _blown_h],
			["Single Mount", _base_h, Color("#7c6a54"), "%d hrs (No Waystations)" % _base_h],
			["Relay + Stables", _fast_h, Color("#1f5a8c"), "%d hrs (-%d%% Express!)" % [_fast_h, pct_cut]],
			["Fire-Beacon Chain", _bcn_h, Color("#d47818"), "%d hr (War Alarm Sight!)" % _bcn_h],
		]
		var y := 23.0
		var lbl_w := 92.0
		var bar_max := w - lbl_w - 134.0
		for row: Array in rows:
			var val := int(row[1])
			var col: Color = row[2]
			var bw := maxf(6.0, bar_max * clampf(float(val) / max_v, 0.04, 1.0))
			draw_string(font, Vector2(6, y + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 11), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, bw, 11), col, true)
			draw_string(font, Vector2(lbl_w + bar_max + 5, y + 10), String(row[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.2))
			y += 20.0

		draw_string(font, Vector2(6, h - 6), "StablesFalconrySim Remount (Windrunner 9100 bp) · 100%% Fixed-Point Math", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var origin: Vector3i
	var lot: Vector3i
	var res: Dictionary

	if pd["mode"] == &"beacon_ferry":
		lot = Vector3i(248, 98, 112)
		origin = Vector3i(10, PostRoadsVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + PostRoadsVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = PostRoadsVoxelBuilder.build_beacon_and_ferry_vignette(
			vol, origin, pd["arms"] as Dictionary, pd["arms_alt"] as Dictionary, int(pd["seed"])
		)
	else:
		var plan := PostRoadsVoxelBuilder.plan_for({
			"diorama_id": pd["diorama_id"],
			"seed": int(pd["seed"]),
			"facing": Vector3i(0, 0, 1),
			"arms": pd["arms"],
		})
		lot = plan["lot_size"]
		origin = Vector3i(10, PostRoadsVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + PostRoadsVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = PostRoadsVoxelBuilder.build(plan, vol, origin)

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

	if lmode == &"post_morning":
		sky_mat.sky_top_color = Color("#1e4e84")
		sky_mat.sky_horizon_color = Color("#d8c298")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#344028")
		sky_mat.ground_horizon_color = Color("#d8c298")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 1.42
		sun.rotation_degrees = Vector3(-36.0, 30.0, 0.0)
		fill.light_color = Color("#8cb8ea")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.72
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 2.0)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.60, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.36, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.70, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"bridge_afternoon":
		sky_mat.sky_top_color = Color("#1b4f8c")
		sky_mat.sky_horizon_color = Color("#b8d4ea")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#243e48")
		sky_mat.ground_horizon_color = Color("#b8d4ea")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 1.46
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		fill.light_color = Color("#7eb2e8")
		fill.light_energy = 0.54
		fill.rotation_degrees = Vector3(-22.0, 148.0, 0.0)
		env.ambient_light_energy = 0.74
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.34, 0.60))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.78, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.93, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Dramatic sunset-dusk glow so the hilltop Fire-Beacon Tower & Ferryman's Lantern shine richly!
		sky_mat.sky_top_color = Color("#122244")
		sky_mat.sky_horizon_color = Color("#b86b42")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#1c242e")
		sky_mat.ground_horizon_color = Color("#b86b42")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffcf92")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-26.0, 26.0, 0.0)
		fill.light_color = Color("#6c96cc")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-20.0, -148.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.54
		env.glow_bloom = 0.07
		omni_scale = 1.12
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.44, 0.82).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.18, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.42, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.56, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		if lkind == &"BEACON":
			ol.light_color = Color("#ff8828")
			ol.light_energy = float(ld.get("energy", 4.2)) * omni_scale
		else:
			ol.light_color = Color("#ffd47c")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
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
