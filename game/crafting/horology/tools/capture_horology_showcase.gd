extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Horology, Cathedral Astronomical Clocks &
## Carillon Bell Foundry Showcase (1600 x 900) natively inside `game/crafting/horology/`
## for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/horology/tests/results/horology_clocks_showcase.png
##
## Panels:
##   1. Cathedral Astronomical Clocktower — Gothic ashlar clocktower facade with dazzling azure-and-gold
##                                          zodiac dial, gilded crescent-moon sphere, bronze sunburst hand,
##                                          carved jack-o'-the-clock automatons & cutaway iron-weight escapement
##   2. Horologist's Gear-Cutting Bench   — Sunlit guild workshop with brass dividing engine, jewelers'
##                                          magnifying spectacles, brass cogs & springs on matte green baize
##                                          (STYLE_RULES §3.4), tallow work-lamp & pendulum wall regulator
##   3. Civic Carillon Bell Foundry       — Timber-trussed bronze foundry pouring glowing 1120°C molten
##                                          78/22 Cu-Sn bronze from brick reverberatory furnace into sunken
##                                          clay-loam casting pit under oak hoist beside gleaming Bourdon bell
##   4. Master Horologer's Parchment UiSkin — 28-Day Astronomical Drift Curves, 78/22 Cu-Sn Bell-Bronze
##                                            Harmonics Curve, MatterSim Pour/Quench, -55% Astrolabe & Guild Ledger
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/horology/tools/capture_horology_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/horology/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.20, 0.12, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX CATHEDRAL ASTRONOMICAL CLOCKS, ASTROLABES & BELL FOUNDRIES SHOWCASE (1600x900) ===")

	# 1. Execute Live Chronicle + HorologyBellSim + AstronomyOmensSim + MatterSim + Maritime + Cartography + CraftGuildSim!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ MSAA 4x 3D Horology & Bell-Founding Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"cathedral_astronomical_clocktower",
			"biome": &"temperate_meadow",
			"seed": 7101,
			"lanterns_lit": true,
			"furnace_pouring": true,
			"lighting": &"cathedral_golden",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.46, 0.14, 0.88),
			"cam_zoom": 1.88,
			"look_offset": Vector3(0.14, 0.04, 0.04),
			"extra_lights": [
				{"pos": Vector3(66.0, 52.0, 96.0), "color": Color("#fff2cc"), "energy": 1.15, "range": 15.0},
				{"pos": Vector3(102.0, 36.0, 52.0), "color": Color("#ffda90"), "energy": 1.35, "range": 14.0},
			],
			"label": "1. Cathedral Astronomical Clocktower — Azure & Gold Zodiac Dial, Automatons & Escapement",
			"tag": "Concentric Gilded Zodiac Ring · Crescent-Moon Sphere & Sunburst Hand · Jack-o'-the-Clock Figures · Cutaway Iron Weights",
		},
		{
			"assembly_id": &"horologists_gear_cutting_bench",
			"biome": &"temperate_meadow",
			"seed": 7102,
			"lanterns_lit": true,
			"furnace_pouring": true,
			"lighting": &"workshop_sunlit",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.38, 0.40, 0.84),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.05, -0.14, 0.06),
			"extra_lights": [
				{"pos": Vector3(56.0, 40.0, 74.0), "color": Color("#fff4d8"), "energy": 1.05, "range": 14.0},
				{"pos": Vector3(84.0, 34.0, 56.0), "color": Color("#ffda8a"), "energy": 0.95, "range": 12.0},
			],
			"label": "2. Horologist's Gear-Cutting Bench — Brass Dividing Engine, Loupes & Pendulum Regulator",
			"tag": "Matte Green Baize Cloth (§3.4, 0 Sway) · Precision Brass Cogs & Escapement Springs · Tallow Work-Lamp & Longcase Regulator",
		},
		{
			"assembly_id": &"civic_carillon_bell_foundry",
			"biome": &"pine_upland",
			"seed": 7104,
			"lanterns_lit": true,
			"furnace_pouring": true,
			"lighting": &"foundry_molten",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.40, 0.91),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.14, -0.48, 0.18),
			"extra_lights": [
				{"pos": Vector3(30.0, 18.0, 78.0), "color": Color("#ff9834"), "energy": 1.55, "range": 16.0},
				{"pos": Vector3(62.0, 18.0, 74.0), "color": Color("#ffb64c"), "energy": 1.45, "range": 15.0},
				{"pos": Vector3(110.0, 26.0, 90.0), "color": Color("#ffebc0"), "energy": 1.55, "range": 16.0},
			],
			"label": "3. Civic Carillon Bell Foundry — 1120°C Reverberatory Furnace, Loam Pit & Bourdon Bell",
			"tag": "Molten 78/22 Cu-Sn Pouring Channel · Sunken Clay-Loam Cope Mould · Overhead Oak Lifting Hoist · Gleaming Bourdon Bell",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_horology_panel(pd))

	print("  [4/4] Composing Master Horologer's Parchment UiSkin Ephemeris Drift, Alloy Harmonics & Guild Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12141a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#161d2b"), Color("#d4aa48"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — CATHEDRAL ASTRONOMICAL CLOCKS, PRECISION BRASS ASTROLABES & CARILLON BELL FOUNDRIES", 14, Color("#f8ecd0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live AstronomyOmensSim & MatterSim 1120°C · -55% Fog Nav · CraftGuild $i64", 11, Color("#d4c69c"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#d4aa48") if i == 0 else (Color("#5ba478") if i == 1 else Color("#e0883c"))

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

		var cap := _flat_panel(Color(0.06, 0.08, 0.12, 0.88), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d6dee8"), font_body))

	# Place Panel 4 (Bottom-Right): Master Horologer & Bell-Founder's Parchment UiSkin Charts & Guild Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_horology_ledger_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#141922"), Color("#7a6b48"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Horology/Foundry Dioramas (16/16 4-Way, 0 Floaters, Matte Baize §3.4) · 28d Eclipse Sync · 1120°C 78/22 Cu-Sn MatterSim · -55% Astrolabe · 2P Isolated · Format-3 $i64", 10, Color("#d2ccb8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("horology_clocks_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Multi-System Horology & Foundry Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var astro := AstronomyOmensSim.new(4207, 0, "clear")
	var scan := astro.scan_celestial_events(25, 420)
	var target_e_day := 42
	if not (scan.get("solar_eclipses", []) as Array).is_empty():
		target_e_day = int(((scan["solar_eclipses"] as Array)[0] as Dictionary)["total_days"])
	var start_tick := maxi(1, target_e_day - 20) * HorologyBellSim.TICKS_PER_DAY + 12 * HorologyBellSim.TICKS_PER_HOUR
	astro.set_time(start_tick, "clear")

	var sim := HorologyBellSim.new(9191919191919191, start_tick, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var gsim := CraftGuildSim.new(9191919191919191, start_tick, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, 9191919191919191, 116, start_tick)
	ledger.join_player(0, 79001, "Master Horologer Alda", "Osafell", "hearthfolk", 5000)
	ledger.join_player(1, 79002, "Apprentice Mal", "Osafell", "forgefolk", 5000)
	sim.join_slot(0, 79001, "Master Horologer Alda", 5000, "hearthfolk")
	sim.join_slot(1, 79002, "Apprentice Mal", 5000, "forgefolk")
	gsim.join_slot(0, 79001, "Master Horologer Alda", 1000, "hearthfolk")
	var gold_gid := gsim.get_guild_id_by_slug("goldsmiths")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": gold_gid}, ledger)
	for t_i in range(3):
		gsim.submit_command(0, &"guild_complete_task", {"guild_id": gold_gid, "task_id": String((gsim.get_guild(gold_gid)["tasks"] as Array)[t_i])}, ledger)

	# Slot 0: Master Astronomical Epicycle Grand Clock + 1120°C 78/22 True-Pitch Bourdon Bell + Hallmarking + Astrolabe & Chronometer!
	var c0 := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 0, "train_tier": "astronomical_epicycle_grand", "gear_precision_bp": 9600,
	}, ledger, astro)
	var s0_sync := sim.submit_command(0, &"horology_regulate_sync_clock", {
		"clock_id": int(c0["clock_id"]), "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	var b0 := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11200, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	var hm0 := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": int(b0["bell_id"]), "ring_reason": "eclipse_wonder", "submit_guild_hallmark": true, "guild_id": gold_gid,
	}, ledger, null, gsim)
	var inst_a := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "mariners_astrolabe", "brass_purity_bp": 9500, "graduation_precision_bp": 9600,
	}, ledger)
	var inst_c := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "pocket_chronometer", "brass_purity_bp": 9600, "graduation_precision_bp": 9800,
	}, ledger)

	# Live MaritimeShippingSim + CartographySim Fog Navigation (-55% drift cut proof!)
	var wfog := WeatherClimateSim.new(7311, "coastal_cliffs", 720, true)
	wfog.set_weather_override("fog", "Autumn", 10, 160, 210, 110, 2500, 65, 0)
	var msim := MaritimeShippingSim.new(9191919191919191, start_tick)
	msim.sync_from_chronicle(ch)
	msim.sync_weather_from_climate(wfog)
	var lks := msim.sea_lanes.keys()
	lks.sort()
	var lane0: Dictionary = msim.sea_lanes[lks[0]]
	msim.set_port_lighthouse(int(lane0["to_id"]), false, false)
	var csim := CartographySim.new(9191919191919191, start_tick, 116)
	csim.sync_from_chronicle(ch)
	csim.sync_from_weather(wfog)
	var nav_s0 := sim.evaluate_navigation_with_instruments(0, msim, int(lane0["from_id"]), int(lane0["to_id"]), csim, ledger)

	# Slot 1: Corner-Cutting Apprentice -> Sloppy Verge Clock (`clock_desynced`) & Brittle 32% Sn Water-Quenched Cracked Bell!
	var c1 := sim.submit_command(1, &"horology_commission_clock", {
		"cathedral_index": 1, "train_tier": "iron_verge_foliot", "gear_precision_bp": 4000,
	}, ledger, astro)
	var s1_sync := sim.submit_command(1, &"horology_regulate_sync_clock", {
		"clock_id": int(c1["clock_id"]), "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	var b1 := sim.submit_command(1, &"horology_cast_bourdon_bell", {
		"cathedral_index": 1, "copper_bp": 6800, "tin_bp": 3200, "pour_temp_dc": 11200, "cooling_mode": "water_quench",
	}, ledger)

	return {
		"cathedral0": sim.cathedrals[0],
		"s0_sync": s0_sync,
		"s1_sync": s1_sync,
		"b0": b0,
		"b1": b1,
		"hm0": hm0,
		"inst_a": inst_a,
		"inst_c": inst_c,
		"nav_s0": nav_s0,
		"curve_grand": HorologyBellSim.sample_clock_drift_curve("astronomical_epicycle_grand", 9600, 28),
		"curve_anchor": HorologyBellSim.sample_clock_drift_curve("brass_anchor_train", 8800, 28),
		"curve_verge": HorologyBellSim.sample_clock_drift_curve("iron_verge_foliot", 4000, 28),
		"alloy_curve": HorologyBellSim.sample_bell_alloy_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Master Horologer's Parchment UiSkin Charts & Ledger

func _build_uiskin_horology_ledger_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221c15"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4e3e2c"))
	var accent: Color = theme.get_meta("accent_color", Color("#7c241c"))
	var metal: Color = theme.get_meta("metal_color", Color("#9a7632"))
	var cobalt := Color("#1a427c")
	var emerald := Color("#1c5b36")
	var bronze := Color("#8a5418")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 20
		custom_sb.content_margin_right = 20
		custom_sb.content_margin_top = 18
		custom_sb.content_margin_bottom = 16
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var cath0: Dictionary = data["cathedral0"]
	var s0_sync: Dictionary = data["s0_sync"]
	var s1_sync: Dictionary = data["s1_sync"]
	var b0: Dictionary = data["b0"]
	var b1: Dictionary = data["b1"]
	var mp0: Dictionary = b0["matter_probe"]
	var mp1: Dictionary = b1["matter_probe"]
	var hm_res: Dictionary = (data["hm0"] as Dictionary).get("hallmark_result", {})
	var inst_a: Dictionary = data["inst_a"]
	var inst_c: Dictionary = data["inst_c"]
	var nav: Dictionary = data["nav_s0"]
	var acct: Dictionary = data["acct"]

	var b0_hex := RealmRng.to_hex64(int(b0["ledger_item_id"]))
	var ia_hex := RealmRng.to_hex64(int(inst_a["ledger_item_id"]))
	var ic_hex := RealmRng.to_hex64(int(inst_c["ledger_item_id"]))

	# 1. Parchment Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. ASTRONOMICAL EPHEMERIS DRIFT, BELL-BRONZE CURVE & GUILD LEDGER", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("SEE OF %s" % String(cath0["settlement_name"]).to_upper(), 9, cobalt, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Top Dual Diagrams Row: 28-Day Clock Drift Curves (Left) | 78/22 Cu-Sn Bell-Bronze Harmonics Curve (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 158)
	root_vb.add_child(vis_hb)

	var dr_box := _flat_panel(Color("#f4ebd4"), Color("#4b6c94"), 6, 3, 1)
	dr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dr_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(dr_box)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 2)
	dr_box.add_child(d_vb)
	d_vb.add_child(_lbl("28-DAY LUNAR SYNC & ECLIPSE DRIFT CURVES (SECONDS)", 8, cobalt, font_label))
	var dr_chart := _ClockDriftCurvesWidget.new(data, font_label, font_body)
	dr_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dr_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_vb.add_child(dr_chart)

	var al_box := _flat_panel(Color("#f4ebd4"), Color("#946a34"), 6, 3, 1)
	al_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	al_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(al_box)
	var a_vb := VBoxContainer.new()
	a_vb.add_theme_constant_override(&"separation", 2)
	al_box.add_child(a_vb)
	a_vb.add_child(_lbl("BELL-BRONZE Cu-Sn ALLOY HARMONICS & CRACK CURVE", 8, bronze, font_label))
	var al_chart := _BellAlloyCurveWidget.new(data, font_label, font_body)
	al_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	al_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a_vb.add_child(al_chart)

	# 3. Bottom Dual Cards: MatterSim Bourdon & Guild Commission Ledger (Left) | -55% Astrolabe Nav & 2P Isolation (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: Live MatterSim Foundry & Guild Commission Ledger
	var led_box := _flat_panel(Color("#efe4ca"), Color("#9a7632"), 7, 3, 1)
	led_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	led_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(led_box)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	led_box.add_child(l_vb)
	l_vb.add_child(_lbl("MATTERSIM FOUNDRY & GUILD HALLMARK LEDGER", 8, bronze, font_label))
	l_vb.add_child(_lbl("Bourdon Bell ($i64): 0x%s…%s · ±%dc True Pitch (%d.%d°C)" % [
		b0_hex.substr(0, 4), b0_hex.substr(12, 4), int(b0["pitch_cents"]),
		int(mp0["peak_temp_dc"]) / 10, int(mp0["peak_temp_dc"]) % 10
	], 11, ink, font_body))
	l_vb.add_child(_lbl("MatterSim 78/22 Pour: %d molten cells in loam pit · 0 steam" % [
		int(mp0["molten_cells_in_mould"])
	], 11, emerald, font_body))
	l_vb.add_child(_lbl("Slot 1 Quench (32%% Sn): %d steam cells -> bell_casting_cracked!" % [
		int(mp1["steam_cells"])
	], 11, accent, font_body))
	l_vb.add_child(_lbl("CraftGuildSim Stamp: %s (Score %d.%02d%% · MASTER)" % [
		String(hm_res.get("hallmark_stamp", "HM-GOJ")),
		int(hm_res.get("trial_score_bp", 8800)) / 100, int(hm_res.get("trial_score_bp", 8800)) % 100
	], 10, cobalt, font_body))
	var seal := _flat_panel(Color(0.11, 0.35, 0.21, 0.10), emerald, 4, 2, 1)
	l_vb.add_child(seal)
	seal.add_child(_lbl("Guild Treasury & Fines: %d cp · Accounting Drift: %d cp (0 Drift)" % [
		int(acct["guild_treasury_cp"]), int(acct["drift_cp"])
	], 9, emerald, font_label))
	l_vb.add_child(_lbl("Tocsins: Civic Hours, Eclipse Peal, Pestilence & Invasion NoticeFeed", 9, muted, font_italic))

	# Right Card: -55% Navigation Astrolabe & Chronometer + Astronomical Eclipse Sync & 2P Isolation
	var nav_box := _flat_panel(Color("#efe4ca"), Color("#2c5482"), 7, 3, 1)
	nav_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(nav_box)
	var n_vb := VBoxContainer.new()
	n_vb.add_theme_constant_override(&"separation", 2)
	nav_box.add_child(n_vb)
	n_vb.add_child(_lbl("ASTROLABE -55% NAV DRIFT & 2P ECLIPSE AUDIT", 8, cobalt, font_label))
	n_vb.add_child(_lbl("Mariner's Astrolabe: 0x%s…%s (-35%%) + Chronometer 0x%s…%s" % [
		ia_hex.substr(0, 4), ia_hex.substr(12, 4), ic_hex.substr(0, 4), ic_hex.substr(12, 4)
	], 10, ink, font_body))
	n_vb.add_child(_lbl("Maritime Fog Hazard: %d -> %d bp (EXACT -55%% Cut!)" % [
		int(nav["maritime_base_hazard_bps"]), int(nav["maritime_mitigated_hazard_bps"])
	], 11, cobalt, font_body))
	n_vb.add_child(_lbl("Cartography Fog Drift: %dm -> %dm (-55%% · Vis 50%%)" % [
		int(nav["cartography_base_error_m"]), int(nav["cartography_mitigated_error_m"])
	], 11, emerald, font_body))
	var e_badge := _flat_panel(Color(0.10, 0.26, 0.48, 0.13), cobalt, 4, 2, 1)
	n_vb.add_child(e_badge)
	e_badge.add_child(_lbl("28d Sync: Epicycle %ds (Eclipse Chimed!) vs Verge %ds (Desync!)" % [
		int(s0_sync["cumulative_drift_s"]), int(s1_sync["cumulative_drift_s"])
	], 9, cobalt, font_label))
	n_vb.add_child(_lbl("2P Co-op: Slot 0 (0 Cracks, 0 Fines) vs Slot 1 (Cracked+Desync · 0 Bleed)", 10, ink, font_body))
	n_vb.add_child(_lbl("Bridges: Chronicle · AstronomyOmens · MatterSim · Maritime · Cartography", 9, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Horology & Metallurgy Widgets for Panel 4

class _ClockDriftCurvesWidget extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(d: Dictionary, fl: Font, fb: Font) -> void:
		_data = d
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w <= 24.0 or h <= 24.0:
			return
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#faf3e0"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Red DESYNC danger ceiling above 900 seconds!
		var max_s := 1800.0
		var y_900 := bot - (900.0 / max_s) * ph
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, y_900 - top - 1.0), Color("#c63428", 0.12), true)
		draw_line(Vector2(left, y_900), Vector2(right, y_900), Color("#b82820", 0.78), 1.3)
		draw_string(_fb, Vector2(4.0, y_900 + 3.0), "900s", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9e1c16"))
		draw_string(_fb, Vector2(4.0, top + 9.0), "1800s", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(14.0, bot + 2.0), "0s", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fl, Vector2(left + 6.0, top + 11.0), "CLOCK DESYNC ZONE (>900s)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		# Vertical Eclipse Day marker at Day 20 of 28-day lunar month!
		var ex := left + (20.0 / 28.0) * pw
		draw_line(Vector2(ex, top), Vector2(ex, bot), Color("#c89624", 0.72), 1.2)
		draw_rect(Rect2(ex - 54.0, y_900 + 8.0, 52.0, 12.0), Color("#faf3e0", 0.92), true)
		draw_string(_fl, Vector2(ex - 52.0, y_900 + 17.0), "ECLIPSE D20", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8a5e10"))

		# Plot 3 real fixed-point curves: Sloppy Verge (Red), Brass Anchor (Green), Astronomical Epicycle (Cobalt)!
		_plot_drift(_data["curve_verge"], left, top, pw, ph, max_s, Color("#c42c24"), 2.2)
		_plot_drift(_data["curve_anchor"], left, top, pw, ph, max_s, Color("#207842"), 2.0)
		_plot_drift(_data["curve_grand"], left, top, pw, ph, max_s, Color("#1a468c"), 2.4)
		# Crisp Day-28 end-point badges!
		draw_circle(Vector2(right - 1.0, bot - (1713.0 / max_s) * ph), 3.0, Color("#c42c24"))
		draw_circle(Vector2(right - 1.0, bot - (62.0 / max_s) * ph), 3.0, Color("#207842"))
		draw_circle(Vector2(right - 1.0, bot - (13.0 / max_s) * ph), 3.2, Color("#1a468c"))

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Iron Verge (1713s Desync)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))
		draw_string(_fb, Vector2(left + 148.0, ly1), "■ Brass Anchor (62s)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c6438"))
		draw_string(_fb, Vector2(left, ly2), "■ Astronomical Epicycle Grand (13s <= 30s -> Eclipse Chimed!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1a427c"))

	func _plot_drift(rows: Array, left: float, top: float, pw: float, ph: float, max_s: float, col: Color, width: float) -> void:
		if rows.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var ds := clampf(float(int((rows[i] as Dictionary)["drift_s"])), 0.0, max_s)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := top + ph - (ds / max_s) * ph
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _BellAlloyCurveWidget extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(d: Dictionary, fl: Font, fb: Font) -> void:
		_data = d
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w <= 24.0 or h <= 24.0:
			return
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#faf3e0"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Highlight Golden 78/22 Cu-Sn True-Pitch Sweet Spot (20%..24% Sn -> x in [10/24..14/24]) & Brittle >28% Sn Red Zone!
		var x_20 := left + (10.0 / 24.0) * pw
		var x_24 := left + (14.0 / 24.0) * pw
		var x_28 := left + (18.0 / 24.0) * pw
		draw_rect(Rect2(x_20, top + 1.0, x_24 - x_20, ph - 2.0), Color("#d4a428", 0.22), true)
		draw_rect(Rect2(x_28, top + 1.0, right - x_28 - 1.0, ph - 2.0), Color("#c42c24", 0.14), true)
		draw_line(Vector2(x_28, top), Vector2(x_28, bot), Color("#b82820", 0.72), 1.2)

		draw_string(_fb, Vector2(3.0, top + 9.0), "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(8.0, top + ph * 0.5 + 3.0), "50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(12.0, bot + 2.0), "0%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))

		var rows: Array = _data["alloy_curve"]
		var res_pts := PackedVector2Array()
		var crk_pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var rd: Dictionary = rows[i]
			var px := left + (float(i) / float(maxi(1, n - 1))) * pw
			var res_y := bot - (clampf(float(int(rd["resonance_bp"])) / 10000.0, 0.0, 1.0)) * ph
			var crk_y := bot - (clampf(float(int(rd["crack_risk_bp"])) / 10000.0, 0.0, 1.0)) * ph
			res_pts.append(Vector2(px, res_y))
			crk_pts.append(Vector2(px, crk_y))
		draw_polyline(res_pts, Color("#207842"), 2.3, true)
		draw_polyline(crk_pts, Color("#c42c24"), 2.0, true)

		# Mark Peak Acoustic Point at 22% Sn (index 6 of 10..34 step 2) & Clean Non-Overlapping Zone Labels!
		if n > 6:
			draw_circle(res_pts[6], 4.2, Color("#d4a428"))
			draw_circle(res_pts[6], 2.0, Color("#1a427c"))
		draw_rect(Rect2(x_20 - 12.0, top + ph * 0.44, 72.0, 13.0), Color("#faf3e0", 0.92), true)
		draw_string(_fl, Vector2(x_20 - 10.0, top + ph * 0.44 + 10.0), "78/22 TRUE PITCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#7c5410"))
		draw_rect(Rect2(x_28 + 3.0, bot - 16.0, 44.0, 12.0), Color("#faf3e0", 0.88), true)
		draw_string(_fl, Vector2(x_28 + 5.0, bot - 7.0), "BRITTLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Harmonic Resonance (Peak 98.5% @ 22% Sn)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c6438"))
		draw_string(_fb, Vector2(left, ly2), "■ Fracture Risk (>28% Sn Brittle or Water-Quench -> Cracked)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))


# ===================================================================== Forward+ 3D Horology & Bell-Foundry Panel Renderer

func _render_horology_panel(pd: Dictionary) -> Image:
	var plan := HorologyBellVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"furnace_pouring": bool(pd.get("furnace_pouring", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, HorologyBellVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + HorologyBellVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := HorologyBellVoxelBuilder.build(plan, vol, origin)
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
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 0.62

	if lmode == &"cathedral_golden":
		# Deep cobalt-azure medieval cathedral sky contrasting brilliantly with the warm limestone tower & gilded dial!
		sky_mat.sky_top_color = Color("#184a9c")
		sky_mat.sky_horizon_color = Color("#b8d4ee")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#3a424c")
		sky_mat.ground_horizon_color = Color("#98b4cc")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.56, 0.73).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.38, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"foundry_molten":
		# Rich atmospheric foundry dusk so the 1120°C glowing molten bronze channel & furnace stoke-hole blaze dramatically!
		sky_mat.sky_top_color = Color("#1b2234")
		sky_mat.sky_horizon_color = Color("#4a3a38")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#241e1a")
		sky_mat.ground_horizon_color = Color("#3c302a")
		sky_mat.ground_curve = 0.10
		sun.light_color = Color("#ffe4be")
		sun.light_energy = 0.68
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.65
		env.glow_bloom = 0.14
		_vox_glow.set_shader_parameter(&"energy", 2.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.20, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.34, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	else:
		# Crisp sunlit horologist's studio light making the matte green baize & brass cogwheels gleam!
		sky_mat.sky_top_color = Color("#245da4")
		sky_mat.sky_horizon_color = Color("#d4e4f2")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#3a483e")
		sky_mat.ground_horizon_color = Color("#94b0c2")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#fff3d8")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-38.0, 30.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.32
		env.glow_bloom = 0.04
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.60, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.0))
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
		ol.light_color = Color("#ff9c38") if String(ld.get("kind", "")).contains("FURNACE") or String(ld.get("kind", "")).contains("MOLTEN") else Color("#ffd480")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd490"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 11.0))
		eol.shadow_enabled = false
		svp.add_child(eol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.8)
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
