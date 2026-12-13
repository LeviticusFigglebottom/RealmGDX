extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Showcase Capture (1600 x 900) for Physical Caravan Parties,
## Escort Contracts, Bandit Ambushes & Living Trade-Route Economy Coupling (`game/world/caravans/`).
##
## Renders into:
##   game/world/caravans/tests/results/caravans_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/caravans/tools/capture_caravans_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://world/caravans/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 1.9)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.70, 0.42, 1.05, 1.4))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.0, 0.7))

	await process_frame
	print("=== REALMGDX PHYSICAL CARAVANS FORWARD+ 4-PANEL SHOWCASE CAPTURE (1600x900) ===")

	# 1. Run live C++ Chronicle + CaravanRouteSim scenario to power Panel 4 telemetry!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ 3D voxel showcase panels (heroic low-angle horizons + generous caption headroom!)
	var panels_3d := [
		{
			"assembly_id": &"covered_trade_wagon",
			"biome": &"temperate_meadow",
			"seed": 88101,
			"banner_style": 0,
			"lighting": &"highway_morning",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.46, 0.16, 0.87),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.20, -0.05, 0.05),
			"label": "1. Covered Trade Wagon — Cobblestone Highway",
			"tag": "Hooped Canvas Tilt · Spoked Wheels · Cargo Crates & Barrels · Hanging Brass Lantern",
		},
		{
			"assembly_id": &"armoured_bullion_cart",
			"biome": &"temperate_meadow",
			"seed": 88202,
			"banner_style": 0,
			"lighting": &"afternoon_gold",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.45, 0.15, 0.88),
			"cam_zoom": 1.84,
			"look_offset": Vector3(0.20, 0.05, -0.25),
			"label": "2. Armoured Bullion Cart — Royal Highway Milestone",
			"tag": "Iron-Banded Treasury Vault · Guard Footboards · Guild Pennant · Carved Ashlar Milestone",
		},
		{
			"assembly_id": &"roadside_camp_laager",
			"biome": &"mixed_forest",
			"seed": 88303,
			"banner_style": 2,
			"lighting": &"twilight_brazier",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.22, 0.21, 0.95),
			"cam_zoom": 1.80,
			"look_offset": Vector3(0.05, -0.15, 0.15),
			"label": "3. Roadside Camp Laager — Twilight Defensive Halt",
			"tag": "Circled Wagons · Warm Campfire Brazier & Cauldron · Tethered Pack Mule · Sentry Watch",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_caravan_panel(pd))

	print("  [4/4] Composing live UiSkin Trade-Route Map & Escort vs Ambush Telemetry Card...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121114")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1f1913"), Color("#c89a4e"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — PHYSICAL CARAVAN PARTIES, ESCORT CONTRACTS & LIVING TRADE-ROUTE ECONOMY", 15, Color("#fce8be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live C++ Chronicle Roads · UiSkin Telemetry", 12, Color("#d4c5a5")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_twilight: bool = pd["lighting"] == &"twilight_brazier"

		var frame := ColorRect.new()
		frame.color = Color("#d29648") if is_twilight else Color("#5c4c36")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.07, 0.09, 0.87), Color("#d29648") if is_twilight else Color("#a6854d"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fff3d4")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#c4d2de")))

	# Place Panel 4 (Bottom-Right): Live UiSkin Trade-Route Map & Escort vs Ambush Telemetry Card!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89a4e")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_telemetry_card(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#191714"), Color("#5c4a32"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("GAME_PLAN §7.3 Never-Cut Physical Caravans: 4 Voxel Assemblies (4-Way, 0 Floaters, RigActor Verified) · 5 Slot-Scoped CommandOps · Escort Payout vs Highway Raid Bounty & Scarcity Spike · Format-3 $i64", 10, Color("#c2b6a0")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("caravans_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + CaravanRouteSim Telemetry Run

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"})
	ch.call(&"advance_days", 15)

	var sim := CaravanRouteSim.new(4848484848484848, 3600)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, 4848484848484848, 100, 3600)
	ledger.join_player(0, 81001, "EscortCaptain_0")
	ledger.join_player(1, 81002, "HighwayRaider_1")
	sim.join_slot(0, 81001, "EscortCaptain_0", 400)
	sim.join_slot(1, 81002, "HighwayRaider_1", 400)

	var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
	var s0 := sids[0]
	var s1 := sids[1]
	var s2 := sids[2]
	var s3 := sids[mini(3, sids.size() - 1)]
	for ek: String in sim.road_edges.keys():
		var e: Dictionary = sim.road_edges[ek]
		sim.set_road_conditions(int(e["from_id"]), int(e["to_id"]), 92, "clear", false, 0, "none")

	# Route A (Escorted Delivery by Slot 0): s0 -> s1
	var pre_s1_grain := sim.get_good_price_cp(s1, "grain")
	var pre_s1_grain_bps := sim.get_good_price_bps(s1, "grain")
	var pre_s1_salt := sim.get_good_price_cp(s1, "salt")
	var pre_s1_salt_bps := sim.get_good_price_bps(s1, "salt")
	var da := sim.dispatch_caravan(s0, s1, "covered_trade_wagon", ["grain", "salt", "cloth", "spices"], 12)
	var cid_a := int(da["caravan_id"])
	var manifest_a: Array = ((da["caravan"] as Dictionary)["cargo"] as Array).duplicate(true)
	var a_edge: Dictionary = sim.road_edges[String((da["caravan"] as Dictionary)["route_edges"][0])]
	sim.set_road_conditions(int(a_edge["from_id"]), int(a_edge["to_id"]), 18, "clear", false, 0, "bandit_ambush")
	sim.submit_command(0, &"caravan_accept_escort", {"caravan_id": cid_a, "added_strength": 18}, ledger, ch)
	for _i in 35:
		sim.step_ticks(1, ch)
		if String(sim.get_caravan(cid_a)["status"]) == "encounter_pending":
			sim.submit_command(0, &"caravan_defend_ambush", {"caravan_id": cid_a, "defense_bonus": 20}, ledger, ch)
			break
	sim.set_road_conditions(int(a_edge["from_id"]), int(a_edge["to_id"]), 95, "clear", false, 0, "none")
	for _i in 80:
		var ca := sim.get_caravan(cid_a)
		if String(ca["status"]) == "delivered":
			break
		if String(ca["status"]) == "encounter_pending":
			sim.submit_command(0, &"caravan_defend_ambush", {"caravan_id": cid_a, "defense_bonus": 20}, ledger, ch)
		sim.step_ticks(2, ch)
	var post_s1_grain := sim.get_good_price_cp(s1, "grain")
	var post_s1_grain_bps := sim.get_good_price_bps(s1, "grain")
	var post_s1_salt := sim.get_good_price_cp(s1, "salt")
	var post_s1_salt_bps := sim.get_good_price_bps(s1, "salt")

	# Route B (Highway Raid by Slot 1): s0 -> s2
	var pre_s2_spices := sim.get_good_price_cp(s2, "spices")
	var pre_s2_spices_bps := sim.get_good_price_bps(s2, "spices")
	var pre_s2_iron := sim.get_good_price_cp(s2, "iron")
	var pre_s2_iron_bps := sim.get_good_price_bps(s2, "iron")
	var db := sim.dispatch_caravan(s0, s2, "armoured_bullion_cart", ["spices", "iron", "tools"], 12)
	var cid_b := int(db["caravan_id"])
	sim.step_ticks(3, ch)
	var raid_res := sim.submit_command(1, &"caravan_raid_cargo", {"caravan_id": cid_b}, ledger, ch)
	var post_s2_spices := sim.get_good_price_cp(s2, "spices")
	var post_s2_spices_bps := sim.get_good_price_bps(s2, "spices")
	var post_s2_iron := sim.get_good_price_cp(s2, "iron")
	var post_s2_iron_bps := sim.get_good_price_bps(s2, "iron")

	# Route C (Active Storm Camp Laager): s1 -> s3, stepped out onto open northern highway before storm strikes!
	var dc := sim.dispatch_caravan(s1, s3, "covered_trade_wagon", ["timber", "ale"], 18)
	var cid_c := int(dc["caravan_id"])
	sim.step_ticks(7, ch)
	var c_cur := sim.get_caravan(cid_c)
	var c_eidx := mini(int(c_cur["edge_index"]), (c_cur["route_edges"] as Array).size() - 1)
	var c_edge: Dictionary = sim.road_edges[String((c_cur["route_edges"] as Array)[c_eidx])]
	sim.set_road_conditions(int(c_edge["from_id"]), int(c_edge["to_id"]), 90, "storm", false, 0, "none")
	sim.step_ticks(2, ch)

	# Extract live NoticeFeed rumour line!
	var rumour_line := "Shortage reported after highway raid on bullion caravan."
	var digest := nf.pop_arrival_digest(0, s2, 5)
	if not digest.is_empty():
		rumour_line = String(digest[0].get("text", rumour_line))
	else:
		var t_arr: Array = (nf._get_slot_state(0) as Dictionary).get("toasts", [])
		if not t_arr.is_empty():
			rumour_line = String((t_arr[-1] as Dictionary).get("text", rumour_line))

	return {
		"sim": sim,
		"caravan_escort": sim.get_caravan(cid_a),
		"caravan_raided": sim.get_caravan(cid_b),
		"caravan_storm": sim.get_caravan(cid_c),
		"manifest": manifest_a,
		"escort_dest": String((sim.settlements[s1] as Dictionary)["name"]),
		"raid_dest": String((sim.settlements[s2] as Dictionary)["name"]),
		"escort_payout_cp": int(sim.get_slot_state(0)["escort_payouts_cp"]),
		"escort_standing": sim.get_slot_standing(0, int((sim.settlements[s0] as Dictionary)["owner_faction"])),
		"raider_bounty_cp": int(raid_res.get("bounty_cp", 0)),
		"grain_pre_cp": pre_s1_grain,
		"grain_post_cp": post_s1_grain,
		"grain_delta_pct": ((post_s1_grain_bps - pre_s1_grain_bps) * 100) / 10000,
		"salt_pre_cp": pre_s1_salt,
		"salt_post_cp": post_s1_salt,
		"salt_delta_pct": ((post_s1_salt_bps - pre_s1_salt_bps) * 100) / 10000,
		"spices_pre_cp": pre_s2_spices,
		"spices_post_cp": post_s2_spices,
		"spices_delta_pct": ((post_s2_spices_bps - pre_s2_spices_bps) * 100) / 10000,
		"iron_pre_cp": pre_s2_iron,
		"iron_post_cp": post_s2_iron,
		"iron_delta_pct": ((post_s2_iron_bps - pre_s2_iron_bps) * 100) / 10000,
		"rumour_line": rumour_line,
	}


# ===================================================================== Panel 4: Live UiSkin Telemetry Card

func _build_uiskin_telemetry_card(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = theme.get_meta("metal_color", Color("#7e6132"))
	var ground: Color = theme.get_meta("ground_color", Color("#e5d7be"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	# Trim margin slightly so all 406px vertical real estate reads luxuriously without crowding
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 18
		custom_sb.content_margin_right = 18
		custom_sb.content_margin_top = 14
		custom_sb.content_margin_bottom = 14
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Title Row
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. LIVING TRADE-ROUTE LEDGER & CARAVAN TELEMETRY"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 14)
	tl.add_theme_color_override(&"font_color", ink)
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	var skin_tag := Label.new()
	skin_tag.text = "UiSkin: Hearthfolk · Live Chronicle"
	skin_tag.theme_type_variation = &"SubtitleLabel"
	skin_tag.add_theme_font_size_override(&"font_size", 11)
	skin_tag.add_theme_color_override(&"font_color", muted)
	title_hb.add_child(skin_tag)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# Body Split: Left = Stylized Parchment Trade-Route Map | Right = Manifest & Price-Impact Telemetry
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(body_hb)

	# Left: Map Box
	var map_panel := PanelContainer.new()
	map_panel.theme_type_variation = &"InnerRecessPanel"
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_stretch_ratio = 1.06
	body_hb.add_child(map_panel)

	var map_vb := VBoxContainer.new()
	map_vb.add_theme_constant_override(&"separation", 3)
	map_panel.add_child(map_vb)

	var map_hdr := Label.new()
	map_hdr.text = "CHRONICLE ROAD GRAPH & LIVE CARAVAN PARTIES"
	map_hdr.theme_type_variation = &"SectionLabel"
	map_hdr.add_theme_font_size_override(&"font_size", 10)
	map_hdr.add_theme_color_override(&"font_color", muted)
	map_vb.add_child(map_hdr)

	var map_canvas := _TradeRouteMapCanvas.new()
	map_canvas.setup(data, ink, muted, accent, metal, ground)
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_vb.add_child(map_canvas)

	# Right: Manifest + Escort vs Raid Price Impact + NoticeFeed Rumour
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.94
	right_vb.add_theme_constant_override(&"separation", 6)
	body_hb.add_child(right_vb)

	# Box A: Live Caravan Manifest
	var man_panel := PanelContainer.new()
	man_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(man_panel)
	var man_vb := VBoxContainer.new()
	man_vb.add_theme_constant_override(&"separation", 2)
	man_panel.add_child(man_vb)
	var mhdr := Label.new()
	mhdr.text = "CARGO MANIFEST — COVERED TRADE WAGON"
	mhdr.theme_type_variation = &"SectionLabel"
	mhdr.add_theme_font_size_override(&"font_size", 10)
	mhdr.add_theme_color_override(&"font_color", muted)
	man_vb.add_child(mhdr)
	for row: Dictionary in (data["manifest"] as Array):
		var rhb := HBoxContainer.new()
		man_vb.add_child(rhb)
		var gname := Label.new()
		gname.text = "%s (%d)" % [String(row["good_name"]), int(row["qty"])]
		gname.add_theme_font_size_override(&"font_size", 12)
		gname.add_theme_color_override(&"font_color", ink)
		rhb.add_child(gname)
		var rsp := Control.new()
		rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(rsp)
		var gval := Label.new()
		gval.text = "%d cp" % int(row["line_value_cp"])
		gval.add_theme_font_size_override(&"font_size", 12)
		gval.add_theme_color_override(&"font_color", metal.darkened(0.25))
		rhb.add_child(gval)

	# Box B: Escort Delivery vs Highway Raid Price-Impact Telemetry
	var imp_panel := PanelContainer.new()
	imp_panel.theme_type_variation = &"InnerRecessPanel"
	imp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(imp_panel)
	var imp_vb := VBoxContainer.new()
	imp_vb.add_theme_constant_override(&"separation", 4)
	imp_panel.add_child(imp_vb)
	var ihdr := Label.new()
	ihdr.text = "PRICE IMPACT: ESCORT DELIVERY vs HIGHWAY RAID"
	ihdr.theme_type_variation = &"SectionLabel"
	ihdr.add_theme_font_size_override(&"font_size", 10)
	ihdr.add_theme_color_override(&"font_color", muted)
	imp_vb.add_child(ihdr)

	var green_c := Color("#1f6434")
	var red_c := Color("#8e1f1c")
	_add_impact_row(imp_vb, "Escort -> %s (Grain)" % String(data["escort_dest"]),
		"%d -> %d cp  (%+d%%)" % [int(data["grain_pre_cp"]), int(data["grain_post_cp"]), int(data["grain_delta_pct"])],
		clampf(absf(float(data["grain_delta_pct"])) / 50.0, 0.15, 1.0), green_c, ink)
	_add_impact_row(imp_vb, "Escort -> %s (Salt)" % String(data["escort_dest"]),
		"%d -> %d cp  (%+d%%)" % [int(data["salt_pre_cp"]), int(data["salt_post_cp"]), int(data["salt_delta_pct"])],
		clampf(absf(float(data["salt_delta_pct"])) / 50.0, 0.15, 1.0), green_c, ink)
	_add_impact_row(imp_vb, "Raided -> %s (Spices)" % String(data["raid_dest"]),
		"%d -> %d cp  (%+d%%)" % [int(data["spices_pre_cp"]), int(data["spices_post_cp"]), int(data["spices_delta_pct"])],
		clampf(absf(float(data["spices_delta_pct"])) / 50.0, 0.15, 1.0), red_c, ink)
	_add_impact_row(imp_vb, "Raided -> %s (Iron)" % String(data["raid_dest"]),
		"%d -> %d cp  (%+d%%)" % [int(data["iron_pre_cp"]), int(data["iron_post_cp"]), int(data["iron_delta_pct"])],
		clampf(absf(float(data["iron_delta_pct"])) / 50.0, 0.15, 1.0), red_c, ink)

	var slot_line := Label.new()
	slot_line.text = "Slot 0 Escort: +%d cp · Stand %+d  |  Slot 1 Raid: Bounty %d cp" % [
		int(data["escort_payout_cp"]), int(data["escort_standing"]), int(data["raider_bounty_cp"])]
	slot_line.add_theme_font_size_override(&"font_size", 10)
	slot_line.add_theme_color_override(&"font_color", ink)
	imp_vb.add_child(slot_line)

	# Box C: NoticeFeed Rumour Box
	var rum_panel := PanelContainer.new()
	rum_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(rum_panel)
	var rum_vb := VBoxContainer.new()
	rum_vb.add_theme_constant_override(&"separation", 1)
	rum_panel.add_child(rum_vb)
	var rhdr := Label.new()
	rhdr.text = "NOTICEFEED TRADE-DISRUPTION RUMOUR"
	rhdr.theme_type_variation = &"SectionLabel"
	rhdr.add_theme_font_size_override(&"font_size", 9)
	rhdr.add_theme_color_override(&"font_color", accent)
	rum_vb.add_child(rhdr)
	var rtxt := Label.new()
	rtxt.text = "\"%s\"" % String(data["rumour_line"])
	rtxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtxt.add_theme_font_size_override(&"font_size", 11)
	rtxt.add_theme_color_override(&"font_color", ink)
	rum_vb.add_child(rtxt)

	return outer


func _add_impact_row(parent: VBoxContainer, left_txt: String, right_txt: String, bar_frac: float, bar_col: Color, ink: Color) -> void:
	var row_vb := VBoxContainer.new()
	row_vb.add_theme_constant_override(&"separation", 2)
	parent.add_child(row_vb)
	var hb := HBoxContainer.new()
	row_vb.add_child(hb)
	var ll := Label.new()
	ll.text = left_txt
	ll.add_theme_font_size_override(&"font_size", 11)
	ll.add_theme_color_override(&"font_color", ink)
	hb.add_child(ll)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var rl := Label.new()
	rl.text = right_txt
	rl.add_theme_font_size_override(&"font_size", 11)
	rl.add_theme_color_override(&"font_color", bar_col)
	hb.add_child(rl)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 6)
	track.color = Color(0.25, 0.20, 0.14, 0.22)
	row_vb.add_child(track)
	var fill := ColorRect.new()
	fill.color = bar_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_right = clampf(bar_frac, 0.08, 1.0)
	fill.anchor_bottom = 1.0
	track.add_child(fill)


class _TradeRouteMapCanvas extends Control:
	var _data: Dictionary = {}
	var _ink: Color = Color("#281d14")
	var _muted: Color = Color("#5a4734")
	var _accent: Color = Color("#8e241c")
	var _metal: Color = Color("#8a6830")
	var _ground: Color = Color("#e5d7be")

	func setup(d: Dictionary, ink: Color, muted: Color, accent: Color, metal: Color, ground: Color) -> void:
		_data = d
		_ink = ink
		_muted = muted
		_accent = accent
		_metal = metal
		_ground = ground
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if rect.size.x < 20 or rect.size.y < 20 or not _data.has("sim"):
			return
		var sim: CaravanRouteSim = _data["sim"]
		# Subtle aged parchment cartography wash + border rule
		draw_rect(rect, _ground.darkened(0.03), true)
		draw_rect(rect.grow(-2), _metal.darkened(0.15), false, 1.0)

		# Compute bounding box across Chronicle settlements
		var sids := CaravanRouteSim._sorted_int_keys(sim.settlements)
		if sids.is_empty():
			return
		var min_x := 1e12
		var max_x := -1e12
		var min_z := 1e12
		var max_z := -1e12
		for sid: int in sids:
			var s: Dictionary = sim.settlements[sid]
			var x := float(int(s["x_m"]))
			var z := float(int(s["z_m"]))
			min_x = minf(min_x, x)
			max_x = maxf(max_x, x)
			min_z = minf(min_z, z)
			max_z = maxf(max_z, z)
		var span_x := maxf(200.0, max_x - min_x)
		var span_z := maxf(200.0, max_z - min_z)
		var pad_l := 24.0
		var pad_r := 26.0
		var pad_t := 22.0
		var pad_b := 48.0
		var draw_w := maxf(40.0, size.x - pad_l - pad_r)
		var draw_h := maxf(40.0, size.y - pad_t - pad_b)

		var pos_by_sid := {}
		for sid: int in sids:
			var s: Dictionary = sim.settlements[sid]
			var nx := (float(int(s["x_m"])) - min_x) / span_x
			var nz := (float(int(s["z_m"])) - min_z) / span_z
			pos_by_sid[sid] = Vector2(pad_l + nx * draw_w, pad_t + nz * draw_h)

		# Draw all Chronicle road edges
		for ek: String in sim.road_edges.keys():
			var e: Dictionary = sim.road_edges[ek]
			var pa: Vector2 = pos_by_sid[int(e["from_id"])]
			var pb: Vector2 = pos_by_sid[int(e["to_id"])]
			draw_line(pa, pb, Color(_muted.r, _muted.g, _muted.b, 0.36), 1.4, true)

		# Highlight the 3 live caravan routes (Escort = Emerald, Raided = Crimson, Storm Laager = Amber)
		var col_esc := Color("#1f6b36")
		var col_raid := Color("#a8221e")
		var col_storm := Color("#b86b18")
		_draw_caravan_route(_data["caravan_escort"], pos_by_sid, col_esc, 3.2, false)
		_draw_caravan_route(_data["caravan_raided"], pos_by_sid, col_raid, 3.0, true)
		_draw_caravan_route(_data["caravan_storm"], pos_by_sid, col_storm, 2.8, false)

		# Draw settlement pins (highlight key trade hubs)
		var font := ThemeDB.fallback_font
		var key_sids := {}
		for ck: String in ["caravan_escort", "caravan_raided", "caravan_storm"]:
			var cd: Dictionary = _data[ck]
			key_sids[int(cd["origin_id"])] = true
			key_sids[int(cd["destination_id"])] = true

		for sid: int in sids:
			var p: Vector2 = pos_by_sid[sid]
			var is_key := key_sids.has(sid)
			var r := 5.2 if is_key else 2.8
			draw_circle(p, r + 1.2, _ink)
			draw_circle(p, r, _metal.lightened(0.25) if is_key else _ground.darkened(0.15))
			if is_key:
				var sname := String((sim.settlements[sid] as Dictionary)["name"])
				var lx := clampf(p.x + 7.0, 8.0, size.x - 86.0)
				var ly := clampf(p.y - 6.0, 14.0, size.y - 46.0)
				draw_string(font, Vector2(lx, ly), sname, HORIZONTAL_ALIGNMENT_LEFT, 90, 10, _ink)

		# Draw live caravan party markers (Wagon square / Raid X / Storm Camp diamond)
		_draw_party_marker(_data["caravan_escort"], min_x, min_z, span_x, span_z, pad_l, pad_t, draw_w, draw_h, col_esc, "W")
		_draw_party_marker(_data["caravan_raided"], min_x, min_z, span_x, span_z, pad_l, pad_t, draw_w, draw_h, col_raid, "X")
		_draw_party_marker(_data["caravan_storm"], min_x, min_z, span_x, span_z, pad_l, pad_t, draw_w, draw_h, col_storm, "C")

		# Crisp legend strip at bottom of map canvas (bound directly to live telemetry percentages!)
		var leg_y := size.y - 34.0
		draw_rect(Rect2(6, leg_y - 2, size.x - 12, 30), Color(_ground.r, _ground.g, _ground.b, 0.92), true)
		draw_line(Vector2(6, leg_y - 2), Vector2(size.x - 6, leg_y - 2), _metal, 1.0)
		draw_circle(Vector2(18, leg_y + 8), 4.0, col_esc)
		draw_string(font, Vector2(26, leg_y + 12), "W Escort (%+d%%)" % int(_data.get("grain_delta_pct", -19)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _ink)
		draw_circle(Vector2(168, leg_y + 8), 4.0, col_raid)
		draw_string(font, Vector2(176, leg_y + 12), "X Raided (%+d%% Spike)" % int(_data.get("iron_delta_pct", 43)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _ink)
		draw_circle(Vector2(18, leg_y + 21), 4.0, col_storm)
		draw_string(font, Vector2(26, leg_y + 25), "C Storm Laager Camp", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _ink)
		draw_string(font, Vector2(168, leg_y + 25), "Towns: %d  Roads: %d" % [sids.size(), sim.road_edges.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _muted)

	func _draw_caravan_route(cd: Dictionary, pos_by_sid: Dictionary, col: Color, width: float, dashed: bool) -> void:
		var nodes: Array = cd.get("route_nodes", [])
		for i in range(0, nodes.size() - 1):
			var a := int(nodes[i])
			var b := int(nodes[i + 1])
			if pos_by_sid.has(a) and pos_by_sid.has(b):
				var pa: Vector2 = pos_by_sid[a]
				var pb: Vector2 = pos_by_sid[b]
				if dashed:
					draw_dashed_line(pa, pb, col, width, 6.0)
				else:
					draw_line(pa, pb, col, width, true)

	func _draw_party_marker(cd: Dictionary, min_x: float, min_z: float, span_x: float, span_z: float,
			pad_l: float, pad_t: float, draw_w: float, draw_h: float, col: Color, glyph: String) -> void:
		var wp: Array = cd.get("world_pos_m", [0, 0])
		var nx := (float(int(wp[0])) - min_x) / span_x
		var nz := (float(int(wp[1])) - min_z) / span_z
		var p := Vector2(pad_l + nx * draw_w, pad_t + nz * draw_h)
		draw_circle(p, 7.5, _ink)
		draw_circle(p, 6.0, col)
		draw_string(ThemeDB.fallback_font, p + Vector2(-4, 4), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)


# ===================================================================== Forward+ 3D Caravan Renderer

func _render_caravan_panel(pd: Dictionary) -> Image:
	var plan := CaravanVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"banner_style": int(pd.get("banner_style", 0)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, CaravanVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + CaravanVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := CaravanVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground solid bounding box for crisp hero framing!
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

	if lmode == &"twilight_brazier":
		# Deep atmospheric twilight blue-indigo zenith & warm burnt-amber horizon lit by glowing brazier!
		sky_mat.sky_top_color = Color("#101b3e")
		sky_mat.sky_horizon_color = Color("#b85830")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#1c1816")
		sky_mat.ground_horizon_color = Color("#5a3424")
		sun.light_color = Color("#ff9a58")
		sun.light_energy = 0.58
		sun.rotation_degrees = Vector3(-18.0, 52.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.72
		env.glow_bloom = 0.10
		omni_scale = 1.35
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.65, 0.28, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.14, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.36, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.62, 0.30, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.45)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.26)
	elif lmode == &"afternoon_gold":
		# Warm golden-afternoon royal road sunlight highlighting riveted iron & guild pennant!
		sky_mat.sky_top_color = Color("#2a5ea8")
		sky_mat.sky_horizon_color = Color("#e0cfaf")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#3a4a24")
		sky_mat.ground_horizon_color = Color("#869468")
		sun.light_color = Color("#ffe7be")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-34.0, 42.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 1.8)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.55, 0.56, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.40, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.80, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Crisp morning highway sunlight for Covered Trade Wagon!
		sky_mat.sky_top_color = Color("#3272be")
		sky_mat.sky_horizon_color = Color("#cde4f4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#364e24")
		sky_mat.ground_horizon_color = Color("#7ea26a")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.03
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 1.9)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.66, 0.60).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.46, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.84, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)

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
			ol.light_color = Color("#ff7e22")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffbd64")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		ol.omni_range = float(ld.get("range", 7.0))
		ol.shadow_enabled = (lkind == &"FIRE")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.2)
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


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
