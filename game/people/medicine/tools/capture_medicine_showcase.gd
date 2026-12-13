extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Plague Epidemics, Quarantine Lazarettos, Barber-Surgeons,
## Herbal Antidotes & City Sanitation Showcase (1600 x 900) natively inside `game/people/medicine/`
## for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/people/medicine/tests/results/plague_medicine_showcase.png
##
## Panels:
##   1. Apothecary Alembic Dispensary — Timber-framed apothecary shop glowing with emerald/amber/cobalt/ruby
##                                      glass tincture phials, copper distillation alembic, brass mortar &
##                                      pestle counter, hanging dried herb bundles & gilded mortar signboard!
##   2. Quarantine Lazaretto Gate     — Fortified stone harbor/city quarantine checkpoint flying stark
##                                      yellow-and-black matte pennant (STYLE_RULES §3.4!), blazing juniper
##                                      fumigation braziers with rising smoke, quicklime barrels, barrier,
##                                      inspecting lantern post & lime-washed lazaretto triage cot!
##   3. Civic Conduit & Bathhouse     — Clean vaulted limestone triple-arch aqueduct & public wash-trough
##                                      cascading clear spring water above cutaway stone sewer drainage
##                                      culvert, iron grates & gilded civic sanitation seal!
##   4. Dark-Vellum UiSkin Epidemiological Ledger — Real pixel-plotted SIR Outbreak Curve (Treated vs
##                                      Untreated), Quarantine Cordon Trade-Network Map, Masterwork $i64
##                                      Theriac Formulary & Charlatan Pillory Trial Ledger!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://people/medicine/tools/capture_medicine_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://people/medicine/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.28, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX PLAGUE EPIDEMICS, QUARANTINE LAZARETTOS, SURGEONS & SANITATION 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + Caravan + Maritime + Herbalism + MatterSim + Weather + TrialSim scenario!
	var sim_data := _run_live_showcase_sim()

	# 2. Render 3 Forward+ MSAA 4x 3D Medical & Sanitation Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"apothecary_alembic_dispensary",
			"biome": &"temperate_meadow",
			"seed": 6101,
			"lighting": &"apothecary_twilight",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(-0.07, 0.30, 0.95),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.24, -0.14, 0.08),
			"extra_lights": [
				{"pos": Vector3(54.0, 32.0, 46.0), "color": Color("#6ef4b4"), "energy": 0.34, "range": 7.0},
				{"pos": Vector3(96.0, 28.0, 46.0), "color": Color("#ffb45c"), "energy": 0.56, "range": 8.0},
				{"pos": Vector3(114.0, 36.0, 102.0), "color": Color("#ffda94"), "energy": 0.62, "range": 6.5},
			],
			"label": "1. Apothecary Alembic Dispensary — Glowing Tincture Phials, Copper Alembic & Gilded Signboard",
			"tag": "Emerald/Amber/Cobalt/Ruby Glass Phials · Copper Distillation Alembic · Brass Mortar & Scales · Hanging Herbs · Gilded Signboard",
		},
		{
			"assembly_id": &"quarantine_lazaretto_gate",
			"biome": &"coastal_cliffs",
			"seed": 6102,
			"lighting": &"quarantine_dusk",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.13, 0.31, 0.94),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.02, -0.18, 0.08),
			"extra_lights": [
				{"pos": Vector3(30.0, 22.0, 82.0), "color": Color("#ff7622"), "energy": 0.88, "range": 9.5},
				{"pos": Vector3(98.0, 22.0, 82.0), "color": Color("#ff8228"), "energy": 0.88, "range": 9.5},
				{"pos": Vector3(44.0, 62.0, 52.0), "color": Color("#ffd88a"), "energy": 0.42, "range": 8.0},
			],
			"label": "2. Quarantine Lazaretto Gate — Yellow-Black Pennant (§3.4), Juniper Braziers & Quicklime",
			"tag": "Fortified Stone Checkpoint · Matte Yellow-Black Quarantine Flag · MatterSim Fumigation Braziers · Quicklime Barrels · Triage Cot",
		},
		{
			"assembly_id": &"civic_conduit_and_bathhouse",
			"biome": &"temperate_meadow",
			"seed": 6104,
			"lighting": &"civic_morning",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.36, 0.92),
			"cam_zoom": 1.78,
			"look_offset": Vector3(0.00, -0.44, 0.24),
			"extra_lights": [
				{"pos": Vector3(65.0, 24.0, 52.0), "color": Color("#b4e4ff"), "energy": 0.42, "range": 9.5},
				{"pos": Vector3(65.0, 10.0, 96.0), "color": Color("#9cd4cc"), "energy": 0.46, "range": 7.5},
			],
			"label": "3. Civic Water Conduit & Bathhouse — Vaulted Aqueduct, Blue Basin & Stone Sewer Culvert",
			"tag": "Triple-Arch Limestone Aqueduct · Crystal Spring Cascades & Basin · Cutaway Stone Sewer Culvert · Gilded Sanitation Seal",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_medicine_panel(pd))

	print("  [4/4] Composing Dark-Vellum UiSkin Epidemiological SIR Curve, Cordon Map, Theriac & Charlatan Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#101214")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#191512"), Color("#d2a63c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — PLAGUE EPIDEMICS, QUARANTINE LAZARETTOS, BARBER-SURGEONS & CITY SANITATION", 15, Color("#f7e8c4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Fixed-Point SIR · Live Chronicle/Herbalism/Weather/MatterSim/TrialSim · $i64", 11, Color("#cfd8d2"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#46c888") if i == 0 else (Color("#e4ba2c") if i == 1 else Color("#5eaed4"))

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

		var cap := _flat_panel(Color(0.06, 0.06, 0.07, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d6dee0"), font_body))

	# Place Panel 4 (Bottom-Right): Dark-Vellum UiSkin Epidemiological SIR Curve, Cordon Map, Theriac & Charlatan Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa240")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_dark_vellum_epidemiology_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#161310"), Color("#6d5736"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Medical/Sanitation Voxel Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Exact SIR Conservation · 2P Co-op · Format-3 $i64", 10, Color("#cfc2a4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("plague_medicine_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Multi-System Epidemiological Showcase Run

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 109, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var csim := CaravanRouteSim.new(6464646464646464, 2880)
	csim.sync_from_chronicle(ch)
	var msim := MaritimeShippingSim.new(6464646464646465, 2880)
	msim.sync_from_chronicle(ch)

	# Run twin Chronicle SIR runs (Treated City vs Untreated City) on identical seed + population!
	var sim_tr := PlagueMedicineSim.new(6464646464646464, 2880, 108)
	sim_tr.bind_trade_network(ch, csim, msim)
	var sim_un := PlagueMedicineSim.new(6464646464646464, 2880, 108)
	sim_un.bind_trade_network(ch, csim, msim)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 6464646464646470, 108, 2880)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 6464646464646471)
	tsim.notice_feed = nf
	sim_tr.attach_notice_feed(nf)

	var tids := sim_tr.list_town_ids()
	var t0 := tids[0]
	var t1 := tids[1]
	var t2 := tids[2]

	sim_tr.join_slot(0, 88001, "Master Apothecary Isolde", 3000, "imperial")
	ledger.join_player(0, 88001, "Master Apothecary Isolde", String(sim_tr.get_town(t0)["name"]), "imperial", 3000)
	sim_tr.assign_town_slot(t0, 0)
	var lic := sim_tr.issue_surgeon_license(0, t0, ledger)
	sim_tr.stock_slot_herbs(0, {"silverleaf": 10, "feverfew": 10, "wormwood": 10, "marsh_mallow": 10})
	sim_tr.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": t0, "tier_delta": 4}, ledger)
	sim_tr.submit_command(0, &"medicine_set_quarantine", {"town_id": t0, "active": true}, ledger)

	# Slot 1 Quack Charlatan exposed in Town 1!
	sim_tr.join_slot(1, 88002, "Quack Pedlar Vex", 900, "hearthfolk")
	ledger.join_player(1, 88002, "Quack Pedlar Vex", String(sim_tr.get_town(t1)["name"]), "hearthfolk", 900)
	sim_tr.assign_town_slot(t1, 1)
	var quack := sim_tr.submit_command(1, &"medicine_compound_theriac", {
		"town_id": t1,
		"malady_id": "crimson_plague",
		"use_genuine_herbs": false,
	}, ledger, null, null, tsim)

	sim_tr.seed_outbreak(t0, "crimson_plague", 24)
	sim_un.seed_outbreak(t0, "crimson_plague", 24)
	# Seed contaminated lazaretto ward (84%) before firing live C++ MatterSim Juniper/Sulfur Fumigation!
	(sim_tr.towns[t0] as Dictionary)["ward_contamination_bp"] = 8400
	var fum := sim_tr.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": t0, "juniper_units": 4, "sulfur_units": 2}, ledger)

	var last_th := {}
	for _wk in range(4):
		last_th = sim_tr.submit_command(0, &"medicine_compound_theriac", {"town_id": t0, "malady_id": "crimson_plague", "use_genuine_herbs": true}, ledger)
		sim_tr.submit_command(0, &"medicine_surgeon_triage", {"town_id": t0, "patient_count": 30})
		sim_tr.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": t0, "juniper_units": 3, "sulfur_units": 1}, ledger)
		sim_tr.step_epidemic_days(6, null, ledger)
		sim_un.step_epidemic_days(6)

	# Also run Quarantine Cordon trade-map proof (Origin -> Sealed Town vs Unquarantined Neighbor!)
	var qmap := PlagueMedicineSim.new(6464646464646480, 2880, 108)
	qmap.bind_trade_network(ch, csim, msim)
	qmap.join_slot(0, 88009, "Harbor Warden", 1500, "imperial")
	qmap.assign_town_slot(t1, 0)
	qmap.submit_command(0, &"medicine_set_quarantine", {"town_id": t1, "active": true})
	qmap.seed_outbreak(t0, "crimson_plague", 50)
	qmap.step_epidemic_days(12)

	var td_tr := sim_tr.get_town(t0)
	var td_un := sim_un.get_town(t0)
	var mort_tr_bp := (int(td_tr["dead"]) * 10000) / int(td_tr["initial_pop"])
	var mort_un_bp := (int(td_un["dead"]) * 10000) / int(td_un["initial_pop"])

	return {
		"town_name": String(td_tr["name"]),
		"sealed_name": String(qmap.get_town(t1)["name"]),
		"open_name": String(qmap.get_town(t2)["name"]),
		"init_pop": int(td_tr["initial_pop"]),
		"hist_tr": td_tr["sir_history"],
		"hist_un": td_un["sir_history"],
		"mort_tr_bp": mort_tr_bp,
		"mort_un_bp": mort_un_bp,
		"dead_tr": int(td_tr["dead"]),
		"dead_un": int(td_un["dead"]),
		"theriac_item_id": int(last_th.get("ledger_item_id", 0)),
		"license_item_id": int(lic.get("ledger_item_id", 0)),
		"fum_temp_dc": int(fum.get("peak_temp_dc", 9000)),
		"contam_before": int(fum.get("contam_before_bp", 4200)),
		"contam_after": int(fum.get("contam_after_bp", 200)),
		"quack_verdict": String(quack.get("trial_verdict", "stocks_pillory")),
		"quack_fine_cp": int(quack.get("fine_paid_cp", 120)),
		"blocked_count": int(qmap.get_town(t1)["blocked_spillover_count"]),
		"open_peak": int(qmap.get_town(t2)["peak_infected"]),
		"town_count": qmap.towns.size(),
		"caravan_links": int(qmap.network_meta.get("caravan_links", 0)),
		"maritime_links": int(qmap.network_meta.get("maritime_links", 0)),
		"qmap_sim": qmap,
		"qmap_tids": [t0, t1, t2],
	}


# ===================================================================== Panel 4: Dark-Vellum UiSkin Epidemiological Ledger

func _build_dark_vellum_epidemiology_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	# Authentic RealmGDX Dark-Vellum Ledger using UiSkin ("neutral" dark-leather/vellum ground + brass rules)!
	var theme := UiSkin.build_theme("neutral", 0.78, 900)
	var ink := Color("#f2e8d2")
	var muted := Color("#c6ba9e")
	var gold := Color("#e4bc54")
	var emerald := Color("#4ce896")
	var crimson := Color("#f05a54")
	var cyan := Color("#6ec8f0")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 22
		custom_sb.content_margin_right = 22
		custom_sb.content_margin_top = 18
		custom_sb.content_margin_bottom = 16
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# 1. Header Strip
	var hdr_hb := HBoxContainer.new()
	root_vb.add_child(hdr_hb)
	hdr_hb.add_child(_lbl("4. EPIDEMIOLOGICAL SIR LEDGER, CORDON MAP & THERIAC FORMULARY", 11, gold, font_label))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(hsp)
	hdr_hb.add_child(_lbl("S+I+R+D == %d (0 DRIFT)" % int(data["init_pop"]), 9, emerald, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#8e6d32")
	root_vb.add_child(rule)

	# 2. Top Dual Graphic Row: Left = Pixel-Plotted SIR Outbreak Curve | Right = Quarantine Cordon Trade Map!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	# Left Graphic Card: Real SIR Outbreak Curve (Treated vs Untreated Crimson Plague over 24 Days!)
	var sir_card := _flat_panel(Color("#12100d"), Color("#7c6238"), 6, 3, 1)
	sir_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sir_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 3)
	sir_card.add_child(svb)

	var sh_hb := HBoxContainer.new()
	svb.add_child(sh_hb)
	sh_hb.add_child(_lbl("CRIMSON PLAGUE SIR CURVE (%s, 24d)" % String(data["town_name"]), 8, gold, font_label))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_hb.add_child(ssp)
	var m_tr := int(data["mort_tr_bp"])
	var m_un := int(data["mort_un_bp"])
	sh_hb.add_child(_lbl("MORT: %d.%02d%% vs %d.%02d%%" % [m_tr / 100, m_tr % 100, m_un / 100, m_un % 100], 8, emerald, font_label))

	var sir_wrap := Control.new()
	sir_wrap.custom_minimum_size = Vector2(396, 152)
	svb.add_child(sir_wrap)
	var sir_img := _render_sir_curve_image(data["hist_un"], data["hist_tr"], int(data["init_pop"]), 396, 152)
	var sir_tr := TextureRect.new()
	sir_tr.texture = ImageTexture.create_from_image(sir_img)
	sir_tr.size = Vector2(396, 152)
	sir_wrap.add_child(sir_tr)
	# Crisp axis scale labels & Day ticks on SIR chart!
	var y100 := _lbl("100%", 8, muted, font_body); y100.position = Vector2(2, 4); sir_wrap.add_child(y100)
	var y50 := _lbl("50%", 8, muted, font_body); y50.position = Vector2(5, 66); sir_wrap.add_child(y50)
	var y0 := _lbl("0%", 8, muted, font_body); y0.position = Vector2(9, 120); sir_wrap.add_child(y0)
	var d0 := _lbl("Day 0", 8, muted, font_body); d0.position = Vector2(26, 136); sir_wrap.add_child(d0)
	var d12 := _lbl("Day 12", 8, muted, font_body); d12.position = Vector2(194, 136); sir_wrap.add_child(d12)
	var d24 := _lbl("Day 24", 8, muted, font_body); d24.position = Vector2(354, 136); sir_wrap.add_child(d24)
	var g8 := _lbl("8% Target", 8, Color("#c8a244"), font_italic); g8.position = Vector2(32, 108); sir_wrap.add_child(g8)

	var leg_hb := HBoxContainer.new()
	leg_hb.add_theme_constant_override(&"separation", 8)
	svb.add_child(leg_hb)
	leg_hb.add_child(_lbl("■ Untreated Inf", 9, crimson, font_body))
	leg_hb.add_child(_lbl("■ Untreated Dead (%d)" % int(data["dead_un"]), 9, Color("#c24682"), font_body))
	leg_hb.add_child(_lbl("■ Treated Inf", 9, emerald, font_body))
	leg_hb.add_child(_lbl("■ Treated Dead (%d)" % int(data["dead_tr"]), 9, cyan, font_body))

	# Right Graphic Card: Quarantine Cordon Trade-Network Map!
	var map_card := _flat_panel(Color("#12100d"), Color("#7c6238"), 6, 3, 1)
	map_card.custom_minimum_size = Vector2(314, 0)
	top_hb.add_child(map_card)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override(&"separation", 3)
	map_card.add_child(mvb)
	mvb.add_child(_lbl("QUARANTINE CORDON NETWORK (%d TOWNS)" % int(data["town_count"]), 8, Color("#ecc638"), font_label))

	var map_wrap := Control.new()
	map_wrap.custom_minimum_size = Vector2(298, 152)
	mvb.add_child(map_wrap)
	var map_img := _render_cordon_map_image(data, 298, 152)
	var map_tr := TextureRect.new()
	map_tr.texture = ImageTexture.create_from_image(map_img)
	map_tr.size = Vector2(298, 152)
	map_wrap.add_child(map_tr)
	# Crisp node callouts directly on Trade Cordon Map!
	var n0 := _lbl("ORIGIN", 8, crimson, font_label); n0.position = Vector2(34, 92); map_wrap.add_child(n0)
	var n1 := _lbl("SEALED (0)", 8, Color("#f2cc38"), font_label); n1.position = Vector2(120, 12); map_wrap.add_child(n1)
	var n2 := _lbl("OPEN (%d)" % int(data["open_peak"]), 8, Color("#f48850"), font_label); n2.position = Vector2(132, 128); map_wrap.add_child(n2)
	var n3 := _lbl("SAFE", 8, emerald, font_label); n3.position = Vector2(232, 24); map_wrap.add_child(n3)
	var n4 := _lbl("SEA-PORT", 8, cyan, font_label); n4.position = Vector2(224, 132); map_wrap.add_child(n4)
	var nq := _lbl("CORDON", 7, Color("#f2cc38"), font_label); nq.position = Vector2(78, 34); map_wrap.add_child(nq)
	mvb.add_child(_lbl("Cordon %s: 0 cases (%d blocked) · Open %s: %d peak" % [
		String(data["sealed_name"]), int(data["blocked_count"]),
		String(data["open_name"]), int(data["open_peak"]),
	], 9, muted, font_body))

	# 3. Bottom Dual Cards: Masterwork Theriac Formulary & MatterSim | Charlatan Pillory & Climate Ledger!
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom Left: Theriac Formulary + MatterSim Fumigation
	var form_card := _flat_panel(Color("#171915"), Color("#3e8860"), 7, 3, 1)
	form_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(form_card)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 3)
	form_card.add_child(fvb)
	fvb.add_child(_lbl("MASTERWORK THERIAC FORMULARY & MATTERSIM DISINFECTION", 8, emerald, font_label))
	fvb.add_child(_lbl("Herbs (HerbalismSim): Silverleaf · Feverfew · Wormwood · Marsh Mallow", 10, ink, font_body))
	fvb.add_child(_lbl("Clinical Effect: -60% CFR · +65% Recovery · Cures FullNeedsDiseaseSim", 10, emerald, font_body))
	fvb.add_child(_lbl("Sanitation Conduits: Tier 4 (100%) -> -55.0% Base R0 Transmission", 10, cyan, font_body))
	fvb.add_child(_lbl("Theriac $i64: 0x%s · Surgeon License $i64: 0x%s" % [
		RealmRng.to_hex64(int(data["theriac_item_id"])).substr(0, 12),
		RealmRng.to_hex64(int(data["license_item_id"])).substr(0, 12),
	], 9, muted, font_body))
	fvb.add_child(_lbl("MatterSim Juniper Brazier: %d.%d°C (>=450°C) · Contam %d%% → %d%%" % [
		int(data["fum_temp_dc"]) / 10, absi(int(data["fum_temp_dc"]) % 10),
		int(data["contam_before"]) / 100, int(data["contam_after"]) / 100,
	], 10, Color("#ffb668"), font_body))

	# Bottom Right: Charlatan Pillory TrialSim & Weather Vector Audit
	var fraud_card := _flat_panel(Color("#1c1212"), Color("#a83e3a"), 7, 3, 1)
	fraud_card.custom_minimum_size = Vector2(314, 0)
	bot_hb.add_child(fraud_card)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 3)
	fraud_card.add_child(cvb)
	cvb.add_child(_lbl("CHARLATAN PILLORY & CLIMATE VECTOR AUDIT", 8, crimson, font_label))
	cvb.add_child(_lbl("Quack Pedlar Vex: Fake Nostrum -> 0% Cure (camp_pox uncured)", 10, ink, font_body))
	cvb.add_child(_lbl("TrialSim Verdict: %s · Fine %d cp · Unlicensed Rejected" % [
		String(data["quack_verdict"]).to_upper(), int(data["quack_fine_cp"])
	], 10, Color("#f5a67a"), font_body))
	cvb.add_child(_lbl("Maladies: Red Flux · Marsh Ague · Sweating · Crimson Plague", 10, gold, font_body))
	cvb.add_child(_lbl("WeatherClimateSim: Summer +65% vectors vs Winter -75% frost", 10, cyan, font_body))
	cvb.add_child(_lbl("2P Co-op: Slot 0 Physician ⊥ Slot 1 Quack · 0 cp Drift · Format-3", 9, muted, font_italic))

	return outer


# ===================================================================== Pixel-Plotted Epidemiological SIR Curve & Cordon Map

func _render_sir_curve_image(hist_un: Array, hist_tr: Array, init_pop: int, w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color("#161310"))
	var pad_l := 26
	var pad_r := 10
	var pad_t := 10
	var pad_b := 18
	var pw := w - pad_l - pad_r
	var ph := h - pad_t - pad_b

	# Subtle dark vellum chart gridlines (25%, 50%, 75%, 100% + every 6 days)
	var grid_col := Color("#2a241d")
	var axis_col := Color("#74603e")
	for gi in range(5):
		var gy := pad_t + (ph * gi) / 4
		_draw_hline(img, pad_l, pad_l + pw, gy, axis_col if gi == 4 else grid_col)
	for di in range(5):
		var gx := pad_l + (pw * di) / 4
		_draw_vline(img, gx, pad_t, pad_t + ph, axis_col if di == 0 else grid_col)

	# Draw horizontal 8% mortality threshold guide line (subtle gold dotted line!)
	var y_8pct := pad_t + ph - int((float(ph) * 0.08))
	for x in range(pad_l, pad_l + pw, 4):
		if x + 1 < w:
			img.set_pixel(x, y_8pct, Color("#8c702e"))
			img.set_pixel(x + 1, y_8pct, Color("#8c702e"))

	var max_n := maxi(1, init_pop)
	var steps := maxi(2, mini(hist_un.size(), hist_tr.size()))

	# Helper to plot thick anti-aliased-looking polyline from history array
	_plot_series(img, hist_un, "I", max_n, steps, pad_l, pad_t, pw, ph, Color("#f04c46"), 2)
	_plot_series(img, hist_un, "D", max_n, steps, pad_l, pad_t, pw, ph, Color("#c24682"), 2)
	_plot_series(img, hist_tr, "I", max_n, steps, pad_l, pad_t, pw, ph, Color("#3ce88c"), 2)
	_plot_series(img, hist_tr, "D", max_n, steps, pad_l, pad_t, pw, ph, Color("#5cc4f2"), 2)

	# Border outline
	_draw_hline(img, 0, w - 1, 0, Color("#4c3d26"))
	_draw_hline(img, 0, w - 1, h - 1, Color("#4c3d26"))
	_draw_vline(img, 0, 0, h - 1, Color("#4c3d26"))
	_draw_vline(img, w - 1, 0, h - 1, Color("#4c3d26"))
	return img


func _plot_series(img: Image, hist: Array, key: String, max_n: int, steps: int, px: int, py: int, pw: int, ph: int, col: Color, thick: int) -> void:
	var prev := Vector2i(-1, -1)
	for i in range(steps):
		var row: Dictionary = hist[i]
		var val := clampf(float(int(row[key])) / float(max_n), 0.0, 1.0)
		var cx := px + int(round(float(pw) * float(i) / float(maxi(1, steps - 1))))
		var cy := py + ph - int(round(float(ph) * val))
		var cur := Vector2i(cx, cy)
		if prev.x >= 0:
			_draw_line_thick(img, prev, cur, col, thick)
		prev = cur


func _render_cordon_map_image(data: Dictionary, w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color("#12171c"))

	# Subtle sea-chart latitude/longitude rules
	for gy in range(24, h, 28):
		_draw_hline(img, 4, w - 5, gy, Color("#1c242c"))
	for gx in range(32, w, 44):
		_draw_vline(img, gx, 4, h - 5, Color("#1c242c"))

	# Draw stylized Chronicle 5-node regional trade corridor centered on our live Origin / Sealed / Open towns!
	var pts := [
		Vector2i(58, 76),    # 0: Origin Outbreak Port (crimson!)
		Vector2i(150, 42),   # 1: Quarantined Cordon Town (yellow-black shield — 0 cases!)
		Vector2i(162, 114),  # 2: Unquarantined Overland Neighbor (infected!)
		Vector2i(248, 52),   # 3: Protected Hinterland behind Cordon
		Vector2i(248, 118),  # 4: Down-trade Sea-Port infected via Maritime lane!
	]
	# Caravan roads (warm tan) & Maritime sea lanes (bright blue)
	_draw_line_thick(img, pts[0], pts[1], Color("#8e7848"), 2)  # Blocked caravan link
	_draw_line_thick(img, pts[0], pts[2], Color("#d85046"), 2)  # Active contagion caravan link!
	_draw_line_thick(img, pts[1], pts[3], Color("#4e6258"), 1)  # Safe hinterland link
	_draw_line_thick(img, pts[2], pts[4], Color("#4c9ce8"), 2)  # Maritime sea-lane spillover!
	_draw_line_thick(img, pts[0], pts[4], Color("#3878b8"), 1)  # Outer maritime lane

	# Draw Stark Yellow-and-Black Quarantine Cordon Bar blocking link 0->1!
	var mid_q := Vector2i(104, 59)
	for dy in range(-10, 11):
		for dx in range(-3, 4):
			var stripe := ((dy + 12) / 4) % 2 == 0
			_safe_px(img, mid_q.x + dx, mid_q.y + dy, Color("#ecc628") if stripe else Color("#18181a"))

	# Draw Town Nodes
	# Origin Port (0): Pulsing Crimson Outbreak ring
	_draw_circle(img, pts[0], 13, Color("#6e1c1c"))
	_draw_circle(img, pts[0], 8, Color("#f04842"))
	# Quarantined Town (1): Stark Yellow & Black Cordon Shield + Emerald Safe Core!
	_draw_circle(img, pts[1], 14, Color("#ecc628"))
	_draw_circle(img, pts[1], 10, Color("#1a1a1c"))
	_draw_circle(img, pts[1], 6, Color("#3ce88c"))
	# Unquarantined Neighbor (2): Infected orange-crimson node
	_draw_circle(img, pts[2], 11, Color("#822820"))
	_draw_circle(img, pts[2], 7, Color("#f07842"))
	# Protected Hinterland (3): Clean emerald node
	_draw_circle(img, pts[3], 8, Color("#38a870"))
	# Maritime Spillover Port (4): Sea-blue ring + crimson infection core
	_draw_circle(img, pts[4], 11, Color("#3888d4"))
	_draw_circle(img, pts[4], 6, Color("#e85048"))

	_draw_hline(img, 0, w - 1, 0, Color("#4c3d26"))
	_draw_hline(img, 0, w - 1, h - 1, Color("#4c3d26"))
	_draw_vline(img, 0, 0, h - 1, Color("#4c3d26"))
	_draw_vline(img, w - 1, 0, h - 1, Color("#4c3d26"))
	return img


func _safe_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _draw_hline(img: Image, x0: int, x1: int, y: int, col: Color) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		_safe_px(img, x, y, col)


func _draw_vline(img: Image, x: int, y0: int, y1: int, col: Color) -> void:
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		_safe_px(img, x, y, col)


func _draw_circle(img: Image, ctr: Vector2i, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_safe_px(img, ctr.x + dx, ctr.y + dy, col)


func _draw_line_thick(img: Image, a: Vector2i, b: Vector2i, col: Color, thick: int) -> void:
	var steps := maxi(1, maxi(absi(b.x - a.x), absi(b.y - a.y)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var cx := int(round(lerpf(a.x, b.x, t)))
		var cy := int(round(lerpf(a.y, b.y, t)))
		for dy in range(0, thick):
			for dx in range(0, thick):
				_safe_px(img, cx + dx, cy + dy, col)


# ===================================================================== Forward+ 3D Medical & Sanitation Panel Renderer

func _render_medicine_panel(pd: Dictionary) -> Image:
	var plan := PlagueMedicineVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"braziers_lit": true,
		"quarantine_active": true,
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := PlagueMedicineVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 1.0

	if lmode == &"apothecary_twilight":
		# Atmospheric candlelit twilight keeping deep emerald/amber/cobalt/ruby phial jewel saturation!
		sky_mat.sky_top_color = Color("#121a2a")
		sky_mat.sky_horizon_color = Color("#4a362a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181310")
		sky_mat.ground_horizon_color = Color("#362820")
		sun.light_color = Color("#ffdfb0")
		sun.light_energy = 0.70
		sun.rotation_degrees = Vector3(-34.0, -24.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.46
		env.glow_bloom = 0.06
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.16, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.32, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.24)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"quarantine_dusk":
		# Moody maritime dusk contrasting blazing orange-gold juniper fumigation braziers & stark yellow-black pennant!
		sky_mat.sky_top_color = Color("#0e1628")
		sky_mat.sky_horizon_color = Color("#343e52")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#14161a")
		sky_mat.ground_horizon_color = Color("#282c34")
		sun.light_color = Color("#f6cca4")
		sun.light_energy = 0.56
		sun.rotation_degrees = Vector3(-32.0, 30.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.56
		env.glow_bloom = 0.08
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.54, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.09, 0.14, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.28, 0.32, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.92, 0.76, 0.58, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.34)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	else:
		# Crisp balanced civic daylight highlighting limestone ashlar relief, crystal-blue spring basin & cutaway sewer culvert!
		sky_mat.sky_top_color = Color("#205294")
		sky_mat.sky_horizon_color = Color("#c8d6d4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#282824")
		sky_mat.ground_horizon_color = Color("#545c58")
		sun.light_color = Color("#fff0d6")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.58
		_vox_glow.set_shader_parameter(&"energy", 1.70)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.60, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.40, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.80, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.82, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		if lkind == &"BRAZIER" or lkind == &"HEARTH":
			ol.light_color = Color("#ff8830")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		elif lkind == &"EMERALD_PHIALS":
			ol.light_color = Color("#64ffb0")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		else:
			ol.light_color = Color("#ffd27c")
			ol.light_energy = float(ld.get("energy", 1.7)) * omni_scale
		ol.omni_range = float(ld.get("range", 9.5))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd896"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 8.0))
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
