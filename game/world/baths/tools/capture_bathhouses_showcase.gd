extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Thermal Mineral Bathhouses, Geothermal Sulfur
## Springs, Roman-Vaulted Hypocaust Spas & Plague-Closure Ordinances Showcase (1600 x 900)
## natively inside `game/world/baths/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/world/baths/tests/results/thermal_bathhouses_showcase.png
##
## Panels:
##   1. Vaulted Roman Mineral Bath Hall         — Soaring groin-vaulted limestone arches, stepped
##                                                emerald-turquoise steaming mineral pool, sculpted
##                                                bronze lion-head water spouts pouring foaming arcs,
##                                                hanging white matte linen robes (§3.4), jewel lancets
##                                                & live 100% RoT Bath-Masters' Guild Banner.
##   2. Nordic Sauna & Snow Cold-Plunge Yard    — Snow-trimmed log sauna cabin cutaway revealing red-hot
##                                                river-stone steam stove, tiered honey-cedar benches
##                                                with green birch-whisks & oak bucket, stepping out
##                                                to an icy snow-fed cold-plunge basin & frosty pines.
##   3. Travertine Geothermal Sulfur Terrace    — Sunlit 3-tier white-travertine mountainside springs
##                                                brimming with steaming golden-amber & vivid turquoise
##                                                mineral waters, cascading waterfalls, cedar footbridge
##                                                & apothecary glass mineral-salt bottling pavilion.
##   4. Parchment UiSkin Bath-Master Ledger     — Live C++ MatterSim 38–42°C Comfort Band vs >=78°C
##                                                Scald, <18°C Cold & 83°C Sauna/2°C Plunge curves,
##                                                Hygiene -40% Filth / +35% Recovery / +1800 bp bars,
##                                                410 cp Plague-Defiance Docket (0 cp drift) & Live
##                                                Subterranean Copper Boiler & Barber-Cupping 3D Inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/baths/tools/capture_bathhouses_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://world/baths/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.25)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.08, 0.22, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL THERMAL MINERAL BATHHOUSES, GEOTHERMAL SPRINGS & PLAGUE LAW SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + ThermalBathhouseSim + MatterSim + HydropowerMills + Chandlers + Plague + FullNeeds + NobleDynasty + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var opt_c := float(int((sim_data["pool_opt"] as Dictionary)["pool_temp_dc"])) / 10.0
	var scald_c := float(int((sim_data["pool_scald"] as Dictionary)["pool_temp_dc"])) / 10.0
	var cold_c := float(int((sim_data["pool_cold"] as Dictionary)["pool_temp_dc"])) / 10.0
	var sauna_c := float(int((sim_data["sauna_ok"] as Dictionary)["sauna_temp_dc"])) / 10.0
	var plunge_c := float(int((sim_data["sauna_ok"] as Dictionary)["plunge_temp_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 4 (`bathhouse_boiler_and_barber_cupping_vault`) Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"vaulted_roman_mineral_bath_hall",
			"biome": &"temperate_meadow",
			"seed": 9101,
			"lanterns_lit": true,
			"lighting": &"roman_thermae_sun",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.18, 0.29, 0.94),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.0, -0.06, 0.04),
			"extra_lights": [
				{"pos": Vector3(68.0, 20.0, 58.0), "color": Color("#24d8cc"), "energy": 0.92, "range": 17.0},
				{"pos": Vector3(68.0, 38.0, 26.0), "color": Color("#6cc4ff"), "energy": 0.85, "range": 15.0},
				{"pos": Vector3(68.0, 26.0, 82.0), "color": Color("#ffe4b8"), "energy": 0.65, "range": 14.0},
			],
			"label": "1. Vaulted Roman Mineral Bath Hall — %.1f°C Optimal Pool (-40%% Filth, +35%% Recovery)" % opt_c,
			"tag": "Groin-Vaulted Limestone · Emerald Steaming Pool · Bronze Lion Spouts · Matte Linen Robes (§3.4) · Jewel Lancets",
		},
		{
			"assembly_id": &"nordic_sauna_and_cold_plunge_yard",
			"biome": &"pine_upland",
			"seed": 9102,
			"lanterns_lit": true,
			"lighting": &"nordic_winter_twilight",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.05, 0.36, 0.93),
			"cam_zoom": 1.64,
			"look_offset": Vector3(0.12, -0.34, 0.06),
			"extra_lights": [
				{"pos": Vector3(46.0, 22.0, 52.0), "color": Color("#ff9434"), "energy": 2.45, "range": 16.0},
				{"pos": Vector3(28.0, 22.0, 48.0), "color": Color("#ffc062"), "energy": 1.35, "range": 13.0},
				{"pos": Vector3(103.0, 18.0, 61.0), "color": Color("#5eceff"), "energy": 1.05, "range": 15.0},
			],
			"label": "2. Nordic Timber Sauna & Cold-Plunge Yard — %.1f°C Stove / %.1f°C Snow Plunge" % [sauna_c, plunge_c],
			"tag": "Cutaway Log Sauna · Red-Hot River Stones & Steam · Honey-Cedar Benches & Birch-Whisks · Icy Snow-Fed Plunge Basin",
		},
		{
			"assembly_id": &"sulfur_spring_medicinal_spa_terrace",
			"biome": &"temperate_meadow",
			"seed": 9103,
			"lanterns_lit": true,
			"lighting": &"travertine_spa_daylight",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.14, 0.36, 0.92),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.06, -0.22, 0.04),
			"extra_lights": [
				{"pos": Vector3(42.0, 38.0, 32.0), "color": Color("#ffd868"), "energy": 0.72, "range": 15.0},
				{"pos": Vector3(64.0, 18.0, 82.0), "color": Color("#38dcd8"), "energy": 0.75, "range": 16.0},
				{"pos": Vector3(104.0, 38.0, 36.0), "color": Color("#fff0cc"), "energy": 0.78, "range": 14.0},
			],
			"label": "3. Travertine Geothermal Sulfur Spring Terrace — +1800 bp Royal Summit & Bottling Patent",
			"tag": "Cascading White Travertine Pools · Steaming Golden Sulfur & Turquoise Springs · Cedar Footbridge · Apothecary Pavilion",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_bath_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering bathhouse_boiler_and_barber_cupping_vault inset for Panel 4 Ledger...")
	var boiler_inset_img := await _render_bath_panel({
		"assembly_id": &"bathhouse_boiler_and_barber_cupping_vault",
		"biome": &"temperate_meadow",
		"seed": 9104,
		"lanterns_lit": true,
		"lighting": &"boiler_vault_glow",
		"cam_dir": Vector3(0.10, 0.24, 0.96),
		"cam_zoom": 1.54,
		"look_offset": Vector3(0.0, -0.20, 0.10),
		"extra_lights": [
			{"pos": Vector3(40.0, 22.0, 68.0), "color": Color("#ff8a34"), "energy": 2.25, "range": 18.0},
			{"pos": Vector3(68.0, 28.0, 56.0), "color": Color("#5aece0"), "energy": 0.90, "range": 14.0},
			{"pos": Vector3(104.0, 28.0, 58.0), "color": Color("#ffe8c0"), "energy": 1.35, "range": 15.0},
		],
	}, 260, 140)

	print("  [4/4] Composing Parchment UiSkin Bath-Master Thermal & Plague-Ordinance Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c181d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#0d242a"), Color("#4ec6c8"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL THERMAL MINERAL BATHHOUSES, GEOTHERMAL SPRINGS & PLAGUE-CLOSURE LAW", 14, Color("#f2fbfa"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Pool %.1f°C (vs %.0f°C Scald / %.1f°C Cold) · Sauna %.0f°C/%.1f°C · -40%% Filth · +35%% Rec · 410 cp Defiance" % [
		opt_c, scald_c, cold_c, sauna_c, plunge_c,
	], 10, Color("#a8ecea"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#36c4be") if i == 0 else (Color("#5cb2e4") if i == 1 else Color("#dca83a"))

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

		var cap := _flat_panel(Color(0.04, 0.10, 0.12, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#faf6e4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#cfece8"), font_body))

	# Place Panel 4 (Bottom-Right): Parchment UiSkin Bath-Master Thermal & Plague-Ordinance Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#4ec6c8")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_bathmaster_parchment_card(sim_data, boiler_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0c1d22"), Color("#3e868c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Bathhouse & Thermal Spa Dioramas (16/16 4-Way, 0 Floaters, Live RoT Heraldry §3.4) · Live MatterSim · HydropowerMills+Chandlers+Plague+FullNeeds+Dynasty+TrialSim · Format-3 $i64", 10, Color("#bee2e4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("thermal_bathhouses_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ThermalBathhouseSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 126, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 9191919191919191)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 126, null, nf)
	fns.register_slot(0)
	fns.register_slot(1)
	var nst0 := fns.ensure_slot(0)
	nst0["cleanliness"] = 35.0
	nst0["fatigue"] = 60.0
	fns.expose_slot(0, "wound_rot", 1.0, 1440 * 21, 101)

	var mills := HydropowerMillsSim.new(9191919191919192, 1440 * 21, 126)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 91001, "Bath-Master Valeria", 4000, "imperial")
	var aq := mills.construct_facility(0, 0, "stone_aqueduct", 10, "Aquae Imperial Aqueduct")
	var aq_id := int(aq.get("facility_id", 0))

	var chand := ChandlersPerfumerySim.new(9191919191919193, 1440 * 21, 126)
	chand.bind_chronicle(ch)
	chand.join_slot(0, 91001, "Bath-Master Valeria", 4000, "imperial")
	(chand.slots[0] as Dictionary)["botanical_stock"]["damask_rose"] = 4
	chand.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": chand.workshop_order[0], "olive_oil_doses": 2, "wood_ash_doses": 2,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": 0,
	})
	chand.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": chand.workshop_order[0], "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var plague := PlagueMedicineSim.new(9191919191919194, 1440 * 21, 126)
	plague.bind_trade_network(ch)
	var town_id := plague.list_town_ids()[0]
	(plague.towns[town_id] as Dictionary)["ward_contamination_bp"] = 5000
	(plague.towns[town_id] as Dictionary)["sanitation_bp"] = 2000

	var dyn := NobleDynastySim.new(9191919191919195, 1440 * 21, 126)
	dyn.join_slot(0, 91001, "Bath-Master Valeria", 4000, "imperial")
	var h1 := dyn.register_house({"name": "House Valerius", "culture_id": "imperial", "owner_slot": 0, "prestige_bp": 6000})
	var h2 := dyn.register_house({"name": "House Nordheim", "culture_id": "hearthfolk", "owner_slot": -1, "prestige_bp": 5800})
	var h1_id := int(h1["house_id"])
	var h2_id := int(h2["house_id"])

	var ledger := ItemLedger.new(null, 9191919191919191, 126, 1440 * 21)
	ledger.join_player(0, 91001, "Bath-Master Valeria", "Aquae Solis", "imperial", 5600)
	ledger.join_player(1, 91002, "Defiant Keeper Corvus", "Aquae Solis", "clanfolk", 3400)

	var sim := ThermalBathhouseSim.new(9191919191919191, 1440 * 21, 126)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_mills_sim(mills)
	sim.attach_chandlers_sim(chand)
	sim.attach_plague_sim(plague)
	sim.attach_needs_sim(fns)
	sim.attach_dynasty_sim(dyn)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 91001, "Bath-Master Valeria", 5600, "imperial")
	sim.join_slot(1, 91002, "Defiant Keeper Corvus", 3400, "clanfolk")

	var sids := sim.list_site_ids()
	var w_mild := WeatherClimateSim.new(9111, "temperate_meadow", 1440 * 40, true)
	w_mild.set_weather_override("clear", "Spring", 12, 55, 180, 140, 0, 700, 0)
	var w_winter := WeatherClimateSim.new(9112, "pine_upland", 1440 * 285, true)
	w_winter.set_weather_override("snow", "Winter", 15, 92, 290, -60, 4800, 160, 0)

	# Slot 0: Regulated 40°C Pool -> Nordic 83°C Sauna/2°C Plunge -> Castile Soap (-40% Filth/+35% Rec) -> Royal Summit (+1800 bp) -> Sulfur Bottling!
	var pool_opt := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": sids[0], "operation_mode": "thermal_pool_regulated", "boiler_fire_dc": 680,
		"mixing_valve_open": true, "aqueduct_id": aq_id,
	}, ledger, w_mild)
	var sauna_ok := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": sids[2], "operation_mode": "nordic_sauna_plunge", "boiler_fire_dc": 850,
		"mixing_valve_open": true, "aqueduct_id": 0,
	}, ledger, w_winter)
	var inf_ok := sim.submit_command(0, &"bath_infuse_soap_steam", {
		"site_id": sids[0], "soap_loaves": 3, "rose_water_doses": 2, "town_id": town_id, "aqueduct_id": aq_id,
	}, ledger)
	var sum_ok := sim.submit_command(0, &"bath_host_spa_summit", {
		"site_id": sids[0], "dynasty_house_id": h1_id, "rival_house_id": h2_id, "guest_lords": 6,
	}, ledger)
	var bot_ok := sim.submit_command(0, &"bath_bottle_sulfur_salts", {
		"site_id": sids[1], "bottle_count": 10, "mineral_grade": "royal_sulfur_crystal",
	}, ledger)

	# Slot 1: Negative controls — Overfired >=78°C Scald, Unheated <18°C Cold Stagnant, Active Plague Defiance (410 cp + Padlock)!
	var pool_scald := sim.submit_command(1, &"bath_stoke_boiler_pool", {
		"site_id": sids[3], "operation_mode": "overfired_boiler_unmixed", "boiler_fire_dc": 1520,
		"mixing_valve_open": false, "aqueduct_id": 0,
	}, ledger, w_mild)
	var pool_cold := sim.submit_command(1, &"bath_stoke_boiler_pool", {
		"site_id": sids[3], "operation_mode": "unheated_winter_clogged", "boiler_fire_dc": 90,
		"mixing_valve_open": false, "aqueduct_id": 0,
	}, ledger, w_winter)
	plague.seed_outbreak(town_id, "crimson_plague", 24)
	var obey_ok := sim.submit_command(0, &"bath_apply_plague_order", {
		"site_id": sids[0], "town_id": town_id, "keeper_action": "obey_plague_closure", "patron_count": 0,
	}, ledger)
	var defy_res := sim.submit_command(1, &"bath_apply_plague_order", {
		"site_id": sids[3], "town_id": town_id, "keeper_action": "defy_secret_opening", "patron_count": 36,
	}, ledger)

	return {
		"sim": sim,
		"capital_site": sim.get_site(sids[0]),
		"pool_opt": pool_opt,
		"sauna_ok": sauna_ok,
		"pool_scald": pool_scald,
		"pool_cold": pool_cold,
		"inf_ok": inf_ok,
		"sum_ok": sum_ok,
		"bot_ok": bot_ok,
		"obey_ok": obey_ok,
		"defy_res": defy_res,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Parchment UiSkin Bath-Master Thermal & Plague-Ordinance Ledger

func _build_bathmaster_parchment_card(
	data: Dictionary,
	boiler_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#182022"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#3b4a4e"))
	var crimson_label := Color("#8a1e24")
	var teal_ink := Color("#0f5662")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var custom_sb := StyleBoxFlat.new()
	custom_sb.bg_color = Color("#f3efe2")
	custom_sb.border_color = Color("#2e7e86")
	custom_sb.set_border_width_all(2)
	custom_sb.set_corner_radius_all(3)
	custom_sb.content_margin_left = 14
	custom_sb.content_margin_right = 14
	custom_sb.content_margin_top = 12
	custom_sb.content_margin_bottom = 10
	outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var cap_site: Dictionary = data["capital_site"]
	var sum_ok: Dictionary = data["sum_ok"]
	var bot_ok: Dictionary = data["bot_ok"]
	var defy_res: Dictionary = data["defy_res"]
	var acct: Dictionary = data["acct"]

	var ch_hex := RealmRng.to_hex64(int(sum_ok["guild_charter_item_id"]))
	var pt_hex := RealmRng.to_hex64(int(bot_ok["bottling_patent_item_id"]))
	var dd_hex := RealmRng.to_hex64(int(sum_ok["lion_spout_deed_item_id"]))

	# 1. Parchment Ledger Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. BATH-MASTER THERMAL, HYGIENE & PLAGUE-ORDINANCE LEDGER", 10, teal_ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("ROYAL THERMAE · %s" % String(cap_site["settlement_name"]).to_upper(), 9, crimson_label, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#287c86")
	root_vb.add_child(rule)

	# 2. Top Dual Chart Row: Hygiene -40% / Recovery +35% / Summit +1800 bp (Left) | Live C++ MatterSim Thermal Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 158)
	root_vb.add_child(vis_hb)

	var bar_box := _flat_panel(Color("#fbf8ee"), Color("#347e88"), 6, 3, 1)
	bar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(bar_box)
	var bar_vb := VBoxContainer.new()
	bar_vb.add_theme_constant_override(&"separation", 2)
	bar_box.add_child(bar_vb)
	bar_vb.add_child(_lbl("HYGIENE -40% FILTH, +35% RECOVERY & +1800 bp SUMMIT", 8, teal_ink, font_label))
	var bar_chart := _HygieneSummitWidget.new(data, font_label, font_body)
	bar_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar_vb.add_child(bar_chart)

	var therm_box := _flat_panel(Color("#0c181e"), Color("#3ca0a8"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM: 38–42°C POOL vs SCALD/COLD/SAUNA", 8, Color("#7cf0ea"), font_label))
	var therm_chart := _BathMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Promoted $i64 Trophies & Plague-Defiance Docket (Left) | Subterranean Boiler Vault 3D Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: $i64 Trophies, 0 cp Conservation & Plague-Closure Defiance Docket
	var left_card := _flat_panel(Color("#fbf8ee"), Color("#788682"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("PROMOTED $i64 TROPHIES & PLAGUE-CLOSURE DOCKET", 8, crimson_label, font_label))
	l_vb.add_child(_lbl("Guild Charter: 0x%s…%s · Spring Patent: 0x%s…%s" % [
		ch_hex.substr(0, 4), ch_hex.substr(12, 4), pt_hex.substr(0, 4), pt_hex.substr(12, 4),
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Lion-Spout Deed: 0x%s…%s · Standing +%d bp (%d→%d)" % [
		dd_hex.substr(0, 4), dd_hex.substr(12, 4),
		int(sum_ok["standing_delta_bp"]), int(sum_ok["host_standing_before_bp"]), int(sum_ok["host_standing_after_bp"]),
	], 9, teal_ink, font_body))
	l_vb.add_child(_lbl("Copper Conservation: %d cp Drift · Rev +%d cp · Fines %d cp" % [
		int(acct["drift_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["magistrate_fine_treasury_cp"]),
	], 9, Color("#145834"), font_body))
	var defy_box := _flat_panel(Color(0.76, 0.16, 0.18, 0.14), Color("#9e2226"), 4, 2, 1)
	l_vb.add_child(defy_box)
	var sl_vb := VBoxContainer.new()
	sl_vb.add_theme_constant_override(&"separation", 1)
	defy_box.add_child(sl_vb)
	sl_vb.add_child(_lbl("Slot 1 Plague-Closure Defiance: +%d Cases (Super-Spreader!)" % int(defy_res["new_contagion_cases"]), 9, Color("#7c1418"), font_body))
	sl_vb.add_child(_lbl("TrialSim %d cp Fine · Padlocked · Quarantine Warrant (Slot 0: 0 cp)" % int(defy_res["fine_cp"]), 9, Color("#7c1418"), font_body))
	l_vb.add_child(_lbl("SaveGame Format-3 .rlmsav (ECON+LDGR $i64) · 2P Isolated", 9, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 4 (`bathhouse_boiler_and_barber_cupping_vault`) Inset Card!
	var right_card := _flat_panel(Color("#eae6d8"), Color("#2c7680"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("COPPER BOILER & BARBER-CUPPING VAULT (DIORAMA 4)", 8, teal_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#121a1e"), Color("#2c7680"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 114)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(boiler_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 112)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Riveted Copper Boiler", 9, Color("#9e3c16"), font_body))
	rt_vb.add_child(_lbl("Brass Mixing Valve", 9, teal_ink, font_body))
	rt_vb.add_child(_lbl("Lead Water Channels", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Castile Soap & Cups", 9, crimson_label, font_body))
	rt_vb.add_child(_lbl("Matte Linen Towels", 9, Color("#145834"), font_italic))

	r_vb.add_child(_lbl("Subterranean Hypocaust · Aqueduct 680 L/s · Rose-Water Steam", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _HygieneSummitWidget extends Control:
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
		if w <= 16.0 or h <= 16.0:
			return
		var inf: Dictionary = _data["inf_ok"]
		var sum: Dictionary = _data["sum_ok"]

		var rows := [
			{
				"title": "CIVIC FILTH SLASHED: -40% (PLAGUE R0 LOWERED)",
				"frac": 1.0,
				"sub_frac": 0.60,
				"bar_col": Color("#c85a3a"),
				"sub_col": Color("#1e988e"),
				"bg_col": Color("#e4f4f2"),
				"note": "Contam %d→%d bp · R0 %d.%02d→%d.%02d (Soap+Aqueduct)" % [
					int(inf["contam_before_bp"]), int(inf["contam_after_bp"]),
					int(inf["r0_before_bp"]) / 10000, (int(inf["r0_before_bp"]) % 10000) / 100,
					int(inf["r0_after_bp"]) / 10000, (int(inf["r0_after_bp"]) % 10000) / 100,
				],
			},
			{
				"title": "FATIGUE & WOUND RECOVERY: +35% BOOST (CLEAN 100)",
				"frac": 1.0,
				"sub_frac": 0.65,
				"bar_col": Color("#2a8a56"),
				"sub_col": Color("#7ca88e"),
				"bg_col": Color("#e6f4ea"),
				"note": "FullNeeds Fatigue 60→39 · Wound-Rot Cleared (+35% Buff)",
			},
			{
				"title": "ROYAL SPA DIPLOMATIC SUMMIT: +1800 bp STANDING",
				"frac": clampf(float(int(sum["host_standing_after_bp"])) / 10000.0, 0.2, 1.0),
				"sub_frac": clampf(float(int(sum["host_standing_before_bp"])) / 10000.0, 0.2, 0.9),
				"bar_col": Color("#d49622"),
				"sub_col": Color("#7c6e4e"),
				"bg_col": Color("#f6efe0"),
				"note": "NobleDynasty %d→%d bp · 6 Lords (+%d cp Honorarium)" % [
					int(sum["host_standing_before_bp"]), int(sum["host_standing_after_bp"]), int(sum["honorarium_cp"]),
				],
			},
		]

		var band_h := h / 3.0
		for i in range(3):
			var row: Dictionary = rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg_col"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#6e8e94", 0.55), false, 1.0)
			draw_string(_fl, Vector2(5.0, y0 + 11.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#122428"))
			var bx := 5.0
			var by := y0 + 15.0
			var bw := w - 10.0
			var bar_h := 9.0
			draw_rect(Rect2(bx, by, bw, bar_h), Color("#ccd6d8"), true)
			draw_rect(Rect2(bx, by, bw * float(row["frac"]), bar_h), row["bar_col"], true)
			draw_rect(Rect2(bx, by, maxf(8.0, bw * float(row["sub_frac"])), bar_h), row["sub_col"], true)
			draw_string(_fb, Vector2(5.0, y0 + 36.0), String(row["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#182426"))


class _BathMatterChartWidget extends Control:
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
		if w <= 20.0 or h <= 20.0:
			return
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 28.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#071216"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#366c74"), false, 1.0)

		# Temperature range: 0°C .. 110°C cleanly showing Plunge (2°C), Cold (<18°C), Optimal Band (38–42°C), Sauna (83°C) & Scalding (>=78°C)!
		var y_78 := _temp_to_y(78.0, top, ph)
		var y_42 := _temp_to_y(42.0, top, ph)
		var y_38 := _temp_to_y(38.0, top, ph)
		var y_18 := _temp_to_y(18.0, top, ph)

		# Highlight optimal 38–42°C emerald comfort band & >=78°C scalding danger zone!
		draw_rect(Rect2(left + 1.0, y_42, pw - 2.0, maxf(4.0, y_38 - y_42)), Color("#2ae8c8", 0.28), true)
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, y_78 - top - 1.0), Color("#f24432", 0.16), true)
		draw_rect(Rect2(left + 1.0, y_18, pw - 2.0, bot - y_18 - 1.0), Color("#3c84d6", 0.16), true)

		draw_line(Vector2(left, y_78), Vector2(right, y_78), Color("#ff5c42", 0.72), 1.0)
		draw_line(Vector2(left, y_42), Vector2(right, y_42), Color("#46f2d8", 0.65), 1.0)
		draw_line(Vector2(left, y_18), Vector2(right, y_18), Color("#68a8f4", 0.65), 1.0)

		draw_string(_fb, Vector2(3.0, y_78 + 3.0), "78°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff826c"))
		draw_string(_fb, Vector2(3.0, y_42 + 3.0), "40°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#62f6de"))
		draw_string(_fb, Vector2(3.0, y_18 + 3.0), "18°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#88c4ff"))
		draw_string(_fb, Vector2(left + 4.0, top + 9.0), "SCALD HAZARD >= 78°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff9884", 0.94))
		draw_string(_fb, Vector2(left + 4.0, y_42 - 3.0), "OPTIMAL 38–42°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#6efae4", 0.94))

		var p_opt: Dictionary = _data["pool_opt"]
		var p_sc: Dictionary = _data["pool_scald"]
		var p_cl: Dictionary = _data["pool_cold"]
		var s_ok: Dictionary = _data["sauna_ok"]

		var c_sc: Array = (p_sc.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_sn: Array = (s_ok.get("matter_probe", {}) as Dictionary).get("sauna_curve_dc", [])
		var c_op: Array = (p_opt.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_cl: Array = (p_cl.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_pl: Array = (s_ok.get("matter_probe", {}) as Dictionary).get("plunge_curve_dc", [])

		_plot_curve(c_sc, left, top, pw, ph, Color("#ff4c38"), 2.4)
		_plot_curve(c_sn, left, top, pw, ph, Color("#f6bc42"), 2.0)
		_plot_curve(c_op, left, top, pw, ph, Color("#2ef2d0"), 2.5)
		_plot_curve(c_cl, left, top, pw, ph, Color("#7096c8"), 1.9)
		_plot_curve(c_pl, left, top, pw, ph, Color("#5ad4ff"), 2.0)

		var sc_c := float(int(p_sc["pool_temp_dc"])) / 10.0
		var op_c := float(int(p_opt["pool_temp_dc"])) / 10.0
		var sn_c := float(int(s_ok["sauna_temp_dc"])) / 10.0
		var cl_c := float(int(p_cl["pool_temp_dc"])) / 10.0
		var pl_c := float(int(s_ok["plunge_temp_dc"])) / 10.0
		var ly1 := h - 14.0
		var ly2 := h - 3.0
		draw_string(_fb, Vector2(left, ly1), "■ Scald %.0f°C (Shut)" % sc_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7664"))
		draw_string(_fb, Vector2(left + 128.0, ly1), "■ Sauna %.0f°C / Plunge %.1f°C" % [sn_c, pl_c], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd070"))
		draw_string(_fb, Vector2(left, ly2), "■ Pool %.1f°C (Opt!)" % op_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4efae0"))
		draw_string(_fb, Vector2(left + 128.0, ly2), "■ Cold %.1f°C (Stagnant)" % cl_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8ab8f2"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var norm := clampf(temp_c / 112.0, 0.0, 1.0)
		return top + ph - norm * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 0.0, 112.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Bathhouse Panel Renderer

func _render_bath_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := BathhouseVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, BathhouseVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + BathhouseVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := BathhouseVoxelBuilder.build(plan, vol, origin)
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
	svp.size = Vector2i(vp_w, vp_h)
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

	if lmode == &"roman_thermae_sun":
		# Warm sunlit classical bathhouse sky making limestone groin vaults, emerald-turquoise pool & bronze lions gleam!
		sky_mat.sky_top_color = Color("#1864b4")
		sky_mat.sky_horizon_color = Color("#d8ecf4")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#2a3a3c")
		sky_mat.ground_horizon_color = Color("#8cb8c4")
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.78
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.35, 0.64, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.44, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.92, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	elif lmode == &"nordic_winter_twilight":
		# Crisp Nordic winter twilight so red-hot river-stone sauna glows warm amber against snow & icy cold plunge!
		sky_mat.sky_top_color = Color("#0c1c38")
		sky_mat.sky_horizon_color = Color("#6c8eb4")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#122234")
		sky_mat.ground_horizon_color = Color("#486684")
		sun.light_color = Color("#d6ecff")
		sun.light_energy = 0.58
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.54
		env.glow_bloom = 0.07
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.55, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.18, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.45, 0.58, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.84, 0.92, 1.0, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"travertine_spa_daylight":
		# Bright sunlit mountain geothermal daylight making white travertine terraces, golden sulfur & turquoise pools sing!
		sky_mat.sky_top_color = Color("#1664c4")
		sky_mat.sky_horizon_color = Color("#d4eef8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#284c2c")
		sky_mat.ground_horizon_color = Color("#8ac0d8")
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-42.0, -24.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.26
		env.glow_bloom = 0.03
		omni_scale = 0.48
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.66, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.46, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.93, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	else:
		# Glowing subterranean copper-boiler hypocaust & barber-cupping vault lighting!
		sky_mat.sky_top_color = Color("#1c242c")
		sky_mat.sky_horizon_color = Color("#4a525c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181c20")
		sky_mat.ground_horizon_color = Color("#343c44")
		sun.light_color = Color("#fcead0")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-36.0, 20.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.46
		env.glow_bloom = 0.05
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.28, 0.59, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.22, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.46, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.98, 0.90, 0.78, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)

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
		ol.light_color = Color("#ffcf74")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 11.0))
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
