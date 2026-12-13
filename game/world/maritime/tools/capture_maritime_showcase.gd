extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Nautical Showcase Capture (1600 x 900) for Maritime Shipping Lanes,
## Coastal Ports, Ferry Networks, Contraband Coves & Sea-Monster Encounters (`game/world/maritime/`).
##
## Renders into:
##   game/world/maritime/tests/results/maritime_shipping_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/maritime/tools/capture_maritime_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://world/maritime/tests/results")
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

	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.16)
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.35, 1.15, 1.5))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.4, 0.9))

	await process_frame
	print("=== REALMGDX MARITIME SHIPPING FORWARD+ 4-PANEL SHOWCASE CAPTURE (1600x900) ===")

	# 1. Run live C++ Chronicle + WeatherClimateSim + SailingNavalSim + MaritimeShippingSim scenario for Panel 4!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ 3D voxel showcase panels with dramatic horizons & generous caption headroom!
	var panels_3d := [
		{
			"diorama_id": &"harbor_customs_quay",
			"biome": &"lakeland",
			"seed": 91101,
			"sail_variant": 0,
			"lighting": &"harbor_morning",
			"water_scatter": Color("#0e5474"),
			"bed_color": Color("#092234"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.40, 0.16, 0.90),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.05, -0.30, 0.10),
			"label": "1. Harbor Customs Quay — Merchant Cog & Crane Hoist",
			"tag": "Ashlar Stone Pier · Swivel Crane Hoist · Tariff Toll Post · Terracotta Wine Amphorae · Moored Cog",
		},
		{
			"diorama_id": &"smugglers_sea_cave",
			"biome": &"pine_upland",
			"seed": 91202,
			"sail_variant": 0,
			"lighting": &"moonlit_fog",
			"water_scatter": Color("#082438"),
			"bed_color": Color("#05101a"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.20, 0.08, 0.97),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, 0.02, -0.05),
			"label": "2. Smuggler's Sea Cave — Moonlit Fog & Contraband Cove",
			"tag": "Arched Basalt Sea-Cliff Grotto · Hidden Skiff Dock · Shuttered Signal Lantern · Contraband Casks",
		},
		{
			"diorama_id": &"deep_sea_serpent_breach",
			"biome": &"lakeland",
			"seed": 91303,
			"sail_variant": 1,
			"lighting": &"ocean_squall",
			"water_scatter": Color("#0c587a"),
			"bed_color": Color("#082034"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.24, 0.13, 0.96),
			"cam_zoom": 1.56,
			"look_offset": Vector3(-0.18, -0.10, -0.05),
			"label": "3. Deep Sea Serpent Breach — Foamy Azure Waves & Wreck Spar",
			"tag": "Coiled Emerald-and-Obsidian Leviathan · White-Capped Ocean Swells · Splintered Wreck Spar & Rigging",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_maritime_panel(pd))

	print("  [4/4] Composing live UiSkin Nautical Sea-Lane Chart & Admiralty Telemetry...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1420")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#121f30"), Color("#c89a4e"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MARITIME SHIPPING LANES, COASTAL PORTS, CONTRABAND COVES & SEA-SERPENT ENCOUNTERS", 14, Color("#fce8be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · WeatherClimateSim + SailingNavalSim · Live Chronicle", 11, Color("#b8cfe2")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_fog: bool = pd["lighting"] == &"moonlit_fog"

		var frame := ColorRect.new()
		frame.color = Color("#d89c46") if is_fog else Color("#4a7092")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.05, 0.08, 0.13, 0.88), Color("#d89c46") if is_fog else Color("#8ab0cc"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fff3d4")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#c2d8ea")))

	# Place Panel 4 (Bottom-Right): Live UiSkin Nautical Sea-Lane Chart & Admiralty Telemetry!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89a4e")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_nautical_chart_card(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#111b28"), Color("#4a6884"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("Maritime Trade & Shipping: 4 Coastal Voxel Dioramas (4-Way, 0 Floaters) · WeatherClimateSim Tailwind & Lit Lighthouse (-50% Storm Hazard) · 5 Encounters · 2P Charter vs Fog Smuggling · Format-3 $i64", 10, Color("#b8cbe0")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("maritime_shipping_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + Weather + Maritime Telemetry

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"})
	ch.call(&"advance_days", 15)

	var sim := MaritimeShippingSim.new(5252525252525252, 3600)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, 5252525252525252, 100, 3600)
	ledger.join_player(0, 91001, "GuildFactor_0", "Port North", "fjordfolk", 500)
	ledger.join_player(1, 91002, "CoveRunner_1", "Port South", "fjordfolk", 500)
	sim.join_slot(0, 91001, "GuildFactor_0", 2000)
	sim.join_slot(1, 91002, "CoveRunner_1", 2000)

	var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
	var fids := MaritimeShippingSim._sorted_int_keys(sim.ferries)
	var p0 := pids[0]
	var p1 := pids[1]
	var p2 := pids[2]
	var p3 := pids[mini(3, pids.size() - 1)]

	var lk01 := MaritimeShippingSim.lane_key_for(p0, p1)
	var l01: Dictionary = sim.sea_lanes[lk01]
	var hdg01 := int(l01["heading_ab_deg"]) if p0 == int(l01["from_id"]) else int(l01["heading_ba_deg"])
	var tail_from := posmod(hdg01 + 180, 360)

	var climate := WeatherClimateSim.new(5252525252525252, "lakeland", 3600, true)
	var sailing := SailingNavalSim.new(5252525252525252, 0.0, 12.0)

	# 1. Measure Storm Hazard: Dark Coast vs Lit M8 Lighthouse (-50% exact cut!)
	climate.set_weather_override("storm", "Autumn", 22, 275, tail_from, 85, 9200, 95)
	sim.sync_weather_from_climate(climate, sailing)
	sim.set_port_lighthouse(p1, false, false)
	var nav_storm_dark := sim.compute_lane_navigation(p0, p1, "cog")
	sim.set_port_lighthouse(p1, true, true)
	var nav_storm_lit := sim.compute_lane_navigation(p0, p1, "cog")

	# 2. Switch to Brisk Tailwind -> Slot 0 legitimate charter + escort + ferry booking!
	climate.set_weather_override("clear", "Summer", 11, 165, tail_from, 210, 0, 800)
	sim.sync_weather_from_climate(climate, sailing)
	var nav_tailwind := sim.compute_lane_navigation(p0, p1, "cog")
	sim.set_lane_conditions(p0, p1, 0, 600, "none")

	var pre_p1_salt := sim.get_port_price_bps(p1, "salt")
	sim.submit_command(0, &"maritime_book_ferry", {"ferry_id": fids[0]})
	var ch0 := sim.submit_command(0, &"maritime_charter_cargo", {
		"origin_port_id": p0, "dest_port_id": p1, "good_id": "salt", "qty": 12
	}, ledger, ch)
	var vid0 := int(ch0["voyage_id"])
	sim.submit_command(0, &"maritime_escort_convoy", {"voyage_id": vid0, "added_strength": 20})
	for _i in 60:
		if String(sim.get_voyage(vid0)["status"]) == "delivered":
			break
		sim.step_ticks(1, ch)
	var post_p1_salt := sim.get_port_price_bps(p1, "salt")

	# 3. Trigger sea-serpent sighting on outer lane p1 -> p3 for live Admiralty map & report!
	sim.set_lane_conditions(p1, p3, 0, 800, "sea_serpent_sighting")
	var v_serp := sim.dispatch_npc_convoy(p1, p3, "wine", 10, "cog", 26)
	var vid_serp := int(v_serp["voyage_id"])
	for _i in 35:
		if String(sim.get_voyage(vid_serp)["status"]) != "sailing":
			break
		sim.step_ticks(1, ch)

	# 4. Slot 1 Fog Smuggling -> Huge profit + ItemLedger mint!
	climate.set_weather_override("fog", "Autumn", 23, 55, 220, 110, 300, 62)
	sim.sync_weather_from_climate(climate)
	var sm_fog := sim.submit_command(1, &"maritime_smuggle_cove", {
		"origin_port_id": p0, "dest_port_id": p2, "good_id": "spices", "qty": 8
	}, ledger, ch)

	# 5. Slot 1 Clear-Noon Smuggling Bust -> Confiscation, Fine & NoticeFeed Admiralty Warrant!
	climate.set_weather_override("clear", "Summer", 12, 165, tail_from, 225, 0, 800)
	sim.sync_weather_from_climate(climate, sailing)
	var sm_bust := sim.submit_command(1, &"maritime_smuggle_cove", {
		"origin_port_id": p0, "dest_port_id": p2, "good_id": "amber", "qty": 5
	}, ledger, ch)

	# 6. Derelict Salvage by Slot 1
	var spw := sim.spawn_derelict_wreck(p0, p1, "amber", 5, 220)
	var salv := sim.submit_command(1, &"maritime_salvage_wreck", {"wreck_id": int(spw["wreck_id"])}, ledger, ch)

	# Extract live Admiralty NoticeFeed warrant + serpent sighting text
	var warrant_txt := String((sm_bust.get("warrant", {}) as Dictionary).get("text", "Admiralty Warrant issued for contraband smuggling."))
	var serpent_txt := "Leviathan sea-serpent breached off outer shipping lane."
	for ev: Dictionary in sim.encounter_log:
		if String(ev.get("kind", "")) == "sea_serpent_sighting":
			serpent_txt = String(ev.get("summary", serpent_txt))
			break

	var s0_st := sim.get_slot_state(0)
	var s1_st := sim.get_slot_state(1)
	return {
		"sim": sim,
		"p0": p0, "p1": p1, "p2": p2, "p3": p3,
		"charter_voyage": sim.get_voyage(vid0),
		"serpent_voyage": sim.get_voyage(vid_serp),
		"ferry": sim.get_ferry(fids[0]),
		"wind_azimuth_deg": int(nav_tailwind["wind_azimuth_deg"]),
		"wind_speed_dkts": int(nav_tailwind["wind_speed_dkts"]),
		"point_of_sail": String(nav_tailwind["point_of_sail"]),
		"tail_mult_bps": int(nav_tailwind["speed_mult_bps"]),
		"tail_eta": int(nav_tailwind["eta_ticks"]),
		"storm_dark_bps": int(nav_storm_dark["effective_hazard_bps"]),
		"storm_lit_bps": int(nav_storm_lit["effective_hazard_bps"]),
		"salt_delta_pct": ((post_p1_salt - pre_p1_salt) * 100) / 10000,
		"s0_tariff_cp": int(s0_st["tariffs_paid_cp"]),
		"s0_profit_cp": int(s0_st["legitimate_profit_cp"]),
		"s0_escort_cp": int(s0_st["escort_payouts_cp"]),
		"s1_fog_profit_cp": int(sm_fog.get("net_profit_cp", 0)),
		"s1_bust_fine_cp": int(sm_bust.get("fine_cp", 0)),
		"s1_bounty_cp": sim.get_slot_total_bounty(1),
		"s1_salvage_cp": int(salv.get("coin_gain_cp", 0)),
		"s0_bounty_cp": sim.get_slot_total_bounty(0),
		"warrant_txt": warrant_txt,
		"serpent_txt": serpent_txt,
		"p1_name": String((sim.ports[p1] as Dictionary)["name"]),
		"p2_name": String((sim.ports[p2] as Dictionary)["name"]),
	}


# ===================================================================== Panel 4: UiSkin Nautical Sea-Lane Chart

func _build_uiskin_nautical_chart_card(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4e3c2b"))
	var accent: Color = theme.get_meta("accent_color", Color("#8a2820"))
	var metal: Color = theme.get_meta("metal_color", Color("#8a682e"))
	var ground: Color = theme.get_meta("ground_color", Color("#e2d6ba"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 16
		custom_sb.content_margin_right = 16
		custom_sb.content_margin_top = 12
		custom_sb.content_margin_bottom = 12
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Title Row
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ADMIRALTY SEA-LANE CHART, WIND ROSE & TRADE LEDGER"
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 13)
	tl.add_theme_color_override(&"font_color", ink)
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	var skin_tag := Label.new()
	skin_tag.text = "UiSkin Portolan · Live Chronicle"
	skin_tag.theme_type_variation = &"SubtitleLabel"
	skin_tag.add_theme_font_size_override(&"font_size", 10)
	skin_tag.add_theme_color_override(&"font_color", muted)
	title_hb.add_child(skin_tag)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# Split Body: Left = Portolan Sea-Lane Chart + Wind Rose | Right = Lighthouse Hazards + Charter vs Smuggling + Admiralty Notices
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(body_hb)

	# Left: Nautical Sea-Lane Chart with Wind Rose
	var chart_panel := PanelContainer.new()
	chart_panel.theme_type_variation = &"InnerRecessPanel"
	chart_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_panel.size_flags_stretch_ratio = 1.04
	body_hb.add_child(chart_panel)

	var chart_vb := VBoxContainer.new()
	chart_vb.add_theme_constant_override(&"separation", 2)
	chart_panel.add_child(chart_vb)

	var ch_hdr := Label.new()
	ch_hdr.text = "COASTAL PORT LANES, LIGHTHOUSES & WIND ROSE"
	ch_hdr.theme_type_variation = &"SectionLabel"
	ch_hdr.add_theme_font_size_override(&"font_size", 9)
	ch_hdr.add_theme_color_override(&"font_color", muted)
	chart_vb.add_child(ch_hdr)

	var chart_canvas := _NauticalChartCanvas.new()
	chart_canvas.setup(data, ink, muted, accent, metal, ground)
	chart_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_vb.add_child(chart_canvas)

	# Right Column: Lighthouse Hazard Ratings + Charter vs Smuggling Ledger + NoticeFeed Admiralty Reports
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_stretch_ratio = 0.96
	right_vb.add_theme_constant_override(&"separation", 5)
	body_hb.add_child(right_vb)

	# Box A: Lighthouse Hazard Ratings & Wind Coupling
	var haz_panel := PanelContainer.new()
	haz_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(haz_panel)
	var haz_vb := VBoxContainer.new()
	haz_vb.add_theme_constant_override(&"separation", 3)
	haz_panel.add_child(haz_vb)
	var hhdr := Label.new()
	hhdr.text = "LIGHTHOUSE HAZARD RATINGS & WIND COUPLING"
	hhdr.theme_type_variation = &"SectionLabel"
	hhdr.add_theme_font_size_override(&"font_size", 9)
	hhdr.add_theme_color_override(&"font_color", muted)
	haz_vb.add_child(hhdr)

	var dark_pct := int(data["storm_dark_bps"]) / 100
	var lit_pct := int(data["storm_lit_bps"]) / 100
	var tail_pct := (int(data["tail_mult_bps"]) - 10000) / 100
	_add_metric_bar(haz_vb, "Tailwind (%s)" % String(data["point_of_sail"]).capitalize(),
		"+%d%% speed · ETA %dt" % [tail_pct, int(data["tail_eta"])],
		clampf(float(int(data["tail_mult_bps"])) / 16000.0, 0.2, 1.0), Color("#186478"), ink)
	_add_metric_bar(haz_vb, "Storm (No Lighthouse)",
		"%d%% wreck risk · EXTREME" % dark_pct,
		clampf(float(dark_pct) / 100.0, 0.2, 1.0), Color("#94221c"), ink)
	_add_metric_bar(haz_vb, "Storm + Lit Lighthouse",
		"%d%% risk (-50%% HALVED)" % lit_pct,
		clampf(float(lit_pct) / 100.0, 0.15, 1.0), Color("#1f6a38"), ink)

	# Box B: Charter vs Smuggling Ledger (2-Player Isolated!)
	var led_panel := PanelContainer.new()
	led_panel.theme_type_variation = &"InnerRecessPanel"
	led_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(led_panel)
	var led_vb := VBoxContainer.new()
	led_vb.add_theme_constant_override(&"separation", 2)
	led_panel.add_child(led_vb)
	var lhdr := Label.new()
	lhdr.text = "CHARTER vs SMUGGLING LEDGER (2-PLAYER ISOLATED)"
	lhdr.theme_type_variation = &"SectionLabel"
	lhdr.add_theme_font_size_override(&"font_size", 9)
	lhdr.add_theme_color_override(&"font_color", muted)
	led_vb.add_child(lhdr)

	_add_ledger_row(led_vb, "Slot 0 Insured Charter (%s)" % String(data["p1_name"]),
		"+%dcp profit · Salt %+d%%" % [int(data["s0_profit_cp"]), int(data["salt_delta_pct"])], Color("#1b6032"), ink)
	_add_ledger_row(led_vb, "Slot 0 Customs Tariff + Escort",
		"-%dcp tariff · +%dcp escort" % [int(data["s0_tariff_cp"]), int(data["s0_escort_cp"])], Color("#205274"), ink)
	_add_ledger_row(led_vb, "Slot 1 Fog Smuggle (%s Cave)" % String(data["p2_name"]),
		"+%dcp profit (Evaded!)" % int(data["s1_fog_profit_cp"]), Color("#8c5210"), ink)
	_add_ledger_row(led_vb, "Slot 1 Clear-Noon Customs Bust",
		"-%dcp fine · %dcp bounty" % [int(data["s1_bust_fine_cp"]), int(data["s1_bounty_cp"])], Color("#94221c"), ink)
	_add_ledger_row(led_vb, "Slot 1 Derelict Wreck Salvage",
		"+%dcp + Relic (S0 Bounty: %d)" % [int(data["s1_salvage_cp"]), int(data["s0_bounty_cp"])], Color("#4e3668"), ink)

	# Box C: NoticeFeed Admiralty Reports
	var rep_panel := PanelContainer.new()
	rep_panel.theme_type_variation = &"InnerRecessPanel"
	right_vb.add_child(rep_panel)
	var rep_vb := VBoxContainer.new()
	rep_vb.add_theme_constant_override(&"separation", 2)
	rep_panel.add_child(rep_vb)
	var rhdr := Label.new()
	rhdr.text = "NOTICEFEED ADMIRALTY REPORTS"
	rhdr.theme_type_variation = &"SectionLabel"
	rhdr.add_theme_font_size_override(&"font_size", 9)
	rhdr.add_theme_color_override(&"font_color", accent)
	rep_vb.add_child(rhdr)

	var r1 := Label.new()
	r1.text = "• %s" % String(data["warrant_txt"])
	r1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r1.add_theme_font_size_override(&"font_size", 10)
	r1.add_theme_color_override(&"font_color", ink)
	rep_vb.add_child(r1)

	var r2 := Label.new()
	r2.text = "• %s" % String(data["serpent_txt"])
	r2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r2.add_theme_font_size_override(&"font_size", 10)
	r2.add_theme_color_override(&"font_color", Color("#184f44"))
	rep_vb.add_child(r2)

	return outer


func _add_metric_bar(parent: VBoxContainer, left_txt: String, right_txt: String, frac: float, col: Color, ink: Color) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	parent.add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var ll := Label.new()
	ll.text = left_txt
	ll.add_theme_font_size_override(&"font_size", 10)
	ll.add_theme_color_override(&"font_color", ink)
	hb.add_child(ll)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var rl := Label.new()
	rl.text = right_txt
	rl.add_theme_font_size_override(&"font_size", 10)
	rl.add_theme_color_override(&"font_color", col)
	hb.add_child(rl)
	var trk := ColorRect.new()
	trk.custom_minimum_size = Vector2(0, 5)
	trk.color = Color(0.18, 0.22, 0.26, 0.22)
	vb.add_child(trk)
	var fl := ColorRect.new()
	fl.color = col
	fl.anchor_left = 0.0
	fl.anchor_top = 0.0
	fl.anchor_right = clampf(frac, 0.08, 1.0)
	fl.anchor_bottom = 1.0
	trk.add_child(fl)


func _add_ledger_row(parent: VBoxContainer, left_txt: String, right_txt: String, val_col: Color, ink: Color) -> void:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	var ll := Label.new()
	ll.text = left_txt
	ll.add_theme_font_size_override(&"font_size", 10)
	ll.add_theme_color_override(&"font_color", ink)
	hb.add_child(ll)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var rl := Label.new()
	rl.text = right_txt
	rl.add_theme_font_size_override(&"font_size", 10)
	rl.add_theme_color_override(&"font_color", val_col)
	hb.add_child(rl)


class _NauticalChartCanvas extends Control:
	var _data: Dictionary = {}
	var _ink: Color = Color("#221e1a")
	var _muted: Color = Color("#4e3c2b")
	var _accent: Color = Color("#8a2820")
	var _metal: Color = Color("#8a682e")
	var _ground: Color = Color("#e2d6ba")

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
		if rect.size.x < 30 or rect.size.y < 30 or not _data.has("sim"):
			return
		var sim: MaritimeShippingSim = _data["sim"]
		var font := ThemeDB.fallback_font

		# Pale nautical portolan sea-chart wash + rhumb lines + brass chart border
		draw_rect(rect, Color("#d4dfd8"), true)
		var grid_col := Color(0.18, 0.34, 0.44, 0.16)
		for gx in range(28, int(size.x), 42):
			draw_line(Vector2(gx, 4), Vector2(gx, size.y - 38), grid_col, 1.0)
		for gy in range(22, int(size.y - 38), 38):
			draw_line(Vector2(4, gy), Vector2(size.x - 4, gy), grid_col, 1.0)
		draw_rect(rect.grow(-2), _metal.darkened(0.15), false, 1.2)

		var pids := MaritimeShippingSim._sorted_int_keys(sim.ports)
		if pids.is_empty():
			return
		var min_x := 1e12
		var max_x := -1e12
		var min_z := 1e12
		var max_z := -1e12
		for pid: int in pids:
			var p: Dictionary = sim.ports[pid]
			var x := float(int(p["x_m"]))
			var z := float(int(p["z_m"]))
			min_x = minf(min_x, x); max_x = maxf(max_x, x)
			min_z = minf(min_z, z); max_z = maxf(max_z, z)
		var span_x := maxf(200.0, max_x - min_x)
		var span_z := maxf(200.0, max_z - min_z)
		var pad_l := 20.0
		var pad_r := 76.0 # Leave clean breathing room on top-right for Compass Wind Rose!
		var pad_t := 22.0
		var pad_b := 44.0
		var draw_w := maxf(40.0, size.x - pad_l - pad_r)
		var draw_h := maxf(40.0, size.y - pad_t - pad_b)

		var pos_by_pid := {}
		for pid: int in pids:
			var p: Dictionary = sim.ports[pid]
			var nx := (float(int(p["x_m"])) - min_x) / span_x
			var nz := (float(int(p["z_m"])) - min_z) / span_z
			pos_by_pid[pid] = Vector2(pad_l + nx * draw_w, pad_t + nz * draw_h)

		# Draw all Chronicle coastal sea lanes
		for lk: String in sim.sea_lanes.keys():
			var l: Dictionary = sim.sea_lanes[lk]
			var pa: Vector2 = pos_by_pid[int(l["from_id"])]
			var pb: Vector2 = pos_by_pid[int(l["to_id"])]
			draw_line(pa, pb, Color(0.14, 0.34, 0.48, 0.34), 1.3, true)

		# Highlight Featured Routes:
		#   - Chartered Cog Lane (Emerald)
		#   - Smuggler Cove Run (Crimson Dashed)
		#   - Sea-Serpent Alert Lane (Teal)
		var col_charter := Color("#1c6e3a")
		var col_smuggle := Color("#a8221e")
		var col_serpent := Color("#116e66")
		var p0 := int(_data["p0"])
		var p1 := int(_data["p1"])
		var p2 := int(_data["p2"])
		var p3 := int(_data["p3"])
		if pos_by_pid.has(p0) and pos_by_pid.has(p1):
			draw_line(pos_by_pid[p0], pos_by_pid[p1], col_charter, 3.2, true)
		if pos_by_pid.has(p0) and pos_by_pid.has(p2):
			draw_dashed_line(pos_by_pid[p0], pos_by_pid[p2], col_smuggle, 2.8, 6.0)
		if pos_by_pid.has(p1) and pos_by_pid.has(p3):
			draw_line(pos_by_pid[p1], pos_by_pid[p3], col_serpent, 2.6, true)

		# Draw Coastal Ports + Lit Lighthouse Beacon Halos!
		var key_pids := {p0: true, p1: true, p2: true, p3: true}
		for pid: int in pids:
			var pt: Vector2 = pos_by_pid[pid]
			var pinfo: Dictionary = sim.ports[pid]
			var is_key := key_pids.has(pid)
			var is_lit := bool(pinfo["has_lighthouse"]) and bool(pinfo["lighthouse_lit"])
			if is_lit:
				draw_circle(pt, 9.0 if is_key else 5.2, Color(0.95, 0.74, 0.22, 0.30))
			var rad := 5.0 if is_key else 2.6
			draw_circle(pt, rad + 1.2, _ink)
			draw_circle(pt, rad, Color("#f2c244") if is_lit else Color("#5e6a74"))
			if is_key:
				var pname := String(pinfo["name"])
				var tag := pname + (" [LH]" if is_lit else "")
				var lx := clampf(pt.x + 7.0, 6.0, size.x - 108.0)
				var ly := clampf(pt.y - 6.0, 14.0, size.y - 46.0)
				draw_string(font, Vector2(lx, ly), tag, HORIZONTAL_ALIGNMENT_LEFT, 108, 10, _ink)

		# Draw Serpent Breach Marker halfway along p1 -> p3
		if pos_by_pid.has(p1) and pos_by_pid.has(p3):
			var sp_pt: Vector2 = (pos_by_pid[p1] as Vector2).lerp(pos_by_pid[p3] as Vector2, 0.52)
			draw_circle(sp_pt, 7.2, _ink)
			draw_circle(sp_pt, 5.8, col_serpent)
			draw_string(font, sp_pt + Vector2(-3.5, 4.0), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

		# Draw Ornate 8-Point Compass Wind Rose in Top-Right Corner!
		var rc := Vector2(size.x - 42.0, 44.0)
		var rr := 28.0
		draw_circle(rc, rr + 3.0, Color(0.89, 0.84, 0.72, 0.92))
		draw_arc(rc, rr, 0.0, TAU, 36, _metal.darkened(0.25), 1.6, true)
		draw_arc(rc, rr - 5.0, 0.0, TAU, 32, Color(_metal.r, _metal.g, _metal.b, 0.45), 1.0, true)
		for k in 8:
			var ang := float(k) * (PI / 4.0)
			var len_r := rr - 2.0 if (k % 2 == 0) else rr - 9.0
			draw_line(rc, rc + Vector2(sin(ang), -cos(ang)) * len_r, _ink if k % 2 == 0 else _muted, 1.3 if k % 2 == 0 else 0.9, true)
		draw_string(font, rc + Vector2(-3.5, -rr - 4.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_string(font, rc + Vector2(rr + 3.0, 3.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)
		draw_string(font, rc + Vector2(-3.0, rr + 10.0), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)
		draw_string(font, rc + Vector2(-rr - 10.0, 3.5), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Live Wind Vector Arrow on Compass Rose (pointing downwind direction!)
		var w_az := int(_data["wind_azimuth_deg"])
		var dw_rad := deg_to_rad(float(posmod(w_az + 180, 360)))
		var tip := rc + Vector2(sin(dw_rad), -cos(dw_rad)) * (rr - 4.0)
		var tail := rc - Vector2(sin(dw_rad), -cos(dw_rad)) * (rr - 12.0)
		draw_line(tail, tip, Color("#155c8e"), 2.8, true)
		draw_circle(tip, 3.0, Color("#b8281c"))
		var w_kts := float(int(_data["wind_speed_dkts"])) / 10.0
		draw_string(font, rc + Vector2(-32.0, rr + 21.0), "Wind %.1f kt" % w_kts, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#15486e"))

		# Crisp Bottom Legend Strip
		var leg_y := size.y - 34.0
		draw_rect(Rect2(5, leg_y - 2, size.x - 10, 30), Color(_ground.r, _ground.g, _ground.b, 0.94), true)
		draw_line(Vector2(5, leg_y - 2), Vector2(size.x - 5, leg_y - 2), _metal, 1.0)
		draw_circle(Vector2(16, leg_y + 8), 4.0, col_charter)
		draw_string(font, Vector2(24, leg_y + 12), "Charter Cog", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_circle(Vector2(106, leg_y + 8), 4.0, col_smuggle)
		draw_string(font, Vector2(114, leg_y + 12), "Smuggler Cove", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_circle(Vector2(210, leg_y + 8), 4.0, Color("#e0a824"))
		draw_string(font, Vector2(218, leg_y + 12), "Lit Lighthouse", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_circle(Vector2(16, leg_y + 21), 4.0, col_serpent)
		draw_string(font, Vector2(24, leg_y + 25), "S Sea-Serpent Sighting", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
		draw_string(font, Vector2(168, leg_y + 25), "Ports:%d  Lanes:%d  Ferries:%d" % [pids.size(), sim.sea_lanes.size(), sim.ferries.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _muted)


# ===================================================================== Forward+ 3D Nautical Diorama Renderer

func _render_maritime_panel(pd: Dictionary) -> Image:
	var plan := MaritimeVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"sail_variant": int(pd.get("sail_variant", 0)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, MaritimeVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + MaritimeVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := MaritimeVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground solid bounding box for crisp hero framing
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

	if lmode == &"moonlit_fog":
		# Dramatic moonlit coastal sea-fog highlighting the glowing amber shuttered signal lantern inside the cave!
		sky_mat.sky_top_color = Color("#08142a")
		sky_mat.sky_horizon_color = Color("#34506c")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#08121c")
		sky_mat.ground_horizon_color = Color("#243b52")
		sun.light_color = Color("#8eb4e6")
		sun.light_energy = 0.56
		sun.rotation_degrees = Vector3(-26.0, 28.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.82
		env.glow_bloom = 0.14
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_light_color = Color("#486886")
		env.fog_light_energy = 0.90
		env.fog_density = 0.022
		omni_scale = 1.65
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.44, 0.79).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.05, 0.10, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.36, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.55, 0.72, 0.95, 0.55))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.62)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.28)
	elif lmode == &"ocean_squall":
		# Dramatic deep-sea squall daylight highlighting emerald serpent scales, obsidian spines & white foam!
		sky_mat.sky_top_color = Color("#184272")
		sky_mat.sky_horizon_color = Color("#9cc2dc")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#0c2e48")
		sky_mat.ground_horizon_color = Color("#2c6486")
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-34.0, -32.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.68
		env.glow_bloom = 0.10
		omni_scale = 1.25
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.46, 0.56, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.32, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.62, 0.78, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.25))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)
	else:
		# Crisp golden coastal morning sunlight for Harbor Customs Quay!
		sky_mat.sky_top_color = Color("#2462b0")
		sky_mat.sky_horizon_color = Color("#c8e2f4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#123c58")
		sky_mat.ground_horizon_color = Color("#3e7c9e")
		sun.light_color = Color("#fff4da")
		sun.light_energy = 1.64
		sun.rotation_degrees = Vector3(-36.0, 38.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.60, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.40, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 1.20))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

	# Deep seabed plane + expansive VoxelLiquid rippling ocean horizon (`WaterStyle.ocean`) stretching cleanly to the sky!
	var cx_w := (float(origin.x) + float(lot.x) * 0.5) * S
	var cz_w := (float(origin.z) + float(lot.z) * 0.5) * S
	var water_y := (float(origin.y) - 0.55) * S

	var bed := MeshInstance3D.new()
	var bmesh := PlaneMesh.new()
	bmesh.size = Vector2(360.0, 360.0)
	bed.mesh = bmesh
	bed.position = Vector3(cx_w, water_y - 2.4, cz_w)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = pd["bed_color"]
	bmat.roughness = 0.95
	bed.material_override = bmat
	svp.add_child(bed)

	var cell_m := S * 20.0
	var wave_mesh := SailingNavalSim.build_ocean_wave_mesh(
		Vector2i(160, 160),
		0.0,
		cell_m,
		Vector3(cx_w - 80.0 * cell_m, water_y, cz_w - 80.0 * cell_m),
		0.85,
		0.10 if lmode == &"ocean_squall" else 0.05
	)
	var water_mi := MeshInstance3D.new()
	water_mi.mesh = wave_mesh
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ocean_mat := WaterStyle.material(&"ocean")
	ocean_mat.set_shader_parameter(&"ripple_strength", 0.55)
	ocean_mat.set_shader_parameter(&"foam_width", 0.24)
	ocean_mat.set_shader_parameter(&"shore_foam", 0.0)
	ocean_mat.set_shader_parameter(&"churn", 0.02)
	ocean_mat.set_shader_parameter(&"wake_foam", 0.0)
	ocean_mat.set_shader_parameter(&"wake_normal", 0.0)
	ocean_mat.set_shader_parameter(&"reflection_strength", 0.35)
	ocean_mat.set_shader_parameter(&"sparkle", 0.35)
	ocean_mat.set_shader_parameter(&"scatter_color", pd["water_scatter"])
	for si in wave_mesh.get_surface_count():
		water_mi.set_surface_override_material(si, ocean_mat)
	svp.add_child(water_mi)

	for ch_d: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch_d["mesh"]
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
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffc268")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.5))
		ol.shadow_enabled = (lkind == &"FIRE")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
	var cam := Camera3D.new()
	cam.fov = 36.0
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
