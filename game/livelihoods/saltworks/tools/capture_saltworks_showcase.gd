extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Saltworks, Brine Panning, Alder Smokehouses,
## Hanseatic Herring Guilds & Royal Salt Gabelle Showcase (1600 x 900) natively inside
## `game/livelihoods/saltworks/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/saltworks/tests/results/saltworks_fishery_showcase.png
##
## Panels:
##   1. Coastal Solar Salt Pans             — Stepped terraced clay-and-timber tidal brine basins
##                                            shimmering turquoise -> emerald-jade -> rose-pink ->
##                                            snow-white harvested salt pyramids, sluice paddles,
##                                            wooden rakes, wicker baskets & live Hanseatic pennant
##   2. Brine-Boiling Wich House            — Open-fronted smoky brick-and-timber boiling shed with
##                                            a massive riveted shallow iron evaporation pan steaming
##                                            over a blazing 112°C hearth, conical wicker draining
##                                            barrows, brine cistern launder & Pure White Saltern Loaves
##   3. Alder Smokehouse & Drying Racks     — Cutaway pitched dark-timber curing house venting cool
##                                            alder smoke (61°C) over silvery herring & golden stockfish
##                                            racks, stone baffle hearth, outdoor A-frame stockfish
##                                            trestles & split reddish-golden alder cordwood ricks
##   4. Coastal Parchment UiSkin Broadsheet — Saltern Evaporation & 180-Day Spoilage Comparison,
##                                            Live C++ MatterSim Brine/Smokehouse Thermal Chart,
##                                            Royal Salt Gabelle Ledger & Live Diorama 4 Inset
##                                            (`hanseatic_herring_coopering_wharf`)!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/saltworks/tools/capture_saltworks_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/saltworks/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.30)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL SALTWORKS, BRINE PANNING, SMOKEHOUSES & ROYAL GABELLE SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + SaltworksFisherySim + WeatherClimateSim + MatterSim + FullNeedsDiseaseSim + TrialSim + M8EconomySiege!
	var sim_data := _run_live_showcase_sim()

	var boil_c := float(int((sim_data["curve_boil"] as Dictionary)["peak_brine_dc"])) / 10.0
	var cold_c := float(int((sim_data["curve_cold_smoke"] as Dictionary)["peak_temp_dc"])) / 10.0
	var sun_salt := int((sim_data["sun_solar"] as Dictionary)["salt_yield"])
	var storm_salt := int((sim_data["storm_solar"] as Dictionary)["salt_yield"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 4 (`hanseatic_herring_coopering_wharf`) Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"coastal_solar_salt_pans",
			"biome": &"lakeland",
			"seed": 7201,
			"hearth_lit": true,
			"smoke_active": true,
			"lighting": &"coastal_summer_sun",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.22, 0.38, 0.90),
			"cam_zoom": 1.80,
			"look_offset": Vector3(0.26, -0.64, 0.22),
			"extra_lights": [
				{"pos": Vector3(68.0, 32.0, 56.0), "color": Color("#fff8e4"), "energy": 0.95, "range": 14.0},
				{"pos": Vector3(96.0, 22.0, 92.0), "color": Color("#ffffff"), "energy": 0.72, "range": 11.0},
			],
			"label": "1. Coastal Solar Salt Pans — Turquoise -> Jade -> Rose-Pink Brine & Snow-White Salt Pyramids",
			"tag": "Summer Sun +%d Salt (0 cp Fuel) vs Storm Diluted +%d (-85%%) · Sluice Paddles · Rakes · Wicker Baskets & Guild Pennant" % [sun_salt, storm_salt],
		},
		{
			"assembly_id": &"brine_boiling_wich_house",
			"biome": &"temperate_meadow",
			"seed": 7202,
			"hearth_lit": true,
			"smoke_active": true,
			"lighting": &"wich_hearth_dusk",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.16, 0.32, 0.93),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.06, -0.36, 0.16),
			"extra_lights": [
				{"pos": Vector3(59.0, 14.0, 70.0), "color": Color("#ff8428"), "energy": 1.75, "range": 12.0},
				{"pos": Vector3(62.0, 44.0, 46.0), "color": Color("#e4f0fc"), "energy": 0.92, "range": 12.0},
				{"pos": Vector3(94.0, 20.0, 88.0), "color": Color("#fff2dc"), "energy": 1.05, "range": 10.0},
			],
			"label": "2. Brine-Boiling Wich House — %.1f°C Rainproof Iron Cauldron, Steam & Saltern Loaves" % boil_c,
			"tag": "Riveted Shallow Iron Evaporation Pan over Glowing Hearth · Brine Launder · Conical Wicker Draining Baskets & White Loaves",
		},
		{
			"assembly_id": &"alder_smokehouse_and_drying_racks",
			"biome": &"pine_upland",
			"seed": 7203,
			"hearth_lit": true,
			"smoke_active": true,
			"lighting": &"smokehouse_morning",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.18, 0.32, 0.93),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.14, -0.36, 0.16),
			"extra_lights": [
				{"pos": Vector3(48.0, 16.0, 46.0), "color": Color("#ff9c46"), "energy": 1.30, "range": 11.0},
				{"pos": Vector3(72.0, 26.0, 68.0), "color": Color("#f6f2e4"), "energy": 1.05, "range": 13.0},
			],
			"label": "3. Alder Cold-Smoking Fishhouse — %.1f°C Cool Smoke (180-Day Shelf Life) & Stockfish Racks" % cold_c,
			"tag": "Hanging Silvery Herring & Golden Smoked Stockfish · Stone Heat-Baffle Hearth · Outdoor Hjell Trestles & Split Alder Logs",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_saltworks_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering hanseatic_herring_coopering_wharf inset for Panel 4 Hanseatic Quay & Gabelle Ledger...")
	var wharf_inset_img := await _render_saltworks_panel({
		"assembly_id": &"hanseatic_herring_coopering_wharf",
		"biome": &"lakeland",
		"seed": 7204,
		"hearth_lit": true,
		"smoke_active": true,
		"lighting": &"hanseatic_harbour",
		"cam_dir": Vector3(-0.22, 0.36, 0.91),
		"cam_zoom": 1.82,
		"look_offset": Vector3(0.10, -0.36, 0.08),
		"extra_lights": [
			{"pos": Vector3(64.0, 28.0, 68.0), "color": Color("#fff6de"), "energy": 1.05, "range": 14.0},
		],
	}, 260, 140)

	print("  [4/4] Composing Coastal Parchment UiSkin Saltern Evaporation, Smokehouse Thermal, Spoilage & Royal Gabelle Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0e171f")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#122434"), Color("#d2a648"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL SALTWORKS, BRINE PANNING, ALDER SMOKEHOUSES & HANSEATIC HERRING GUILDS", 15, Color("#f8eed4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Solar Pans & 112°C Iron Boil · 61°C Alder Cold-Smoke (180d) · Royal 15% Gabelle · $i64 Casks", 10, Color("#cbe4f0"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#46c4cc") if i == 0 else (Color("#e08844") if i == 1 else Color("#b89c5a"))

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

		var cap := _flat_panel(Color(0.05, 0.08, 0.11, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d4e4ee"), font_body))

	# Place Panel 4 (Bottom-Right): Coastal Parchment UiSkin Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d2a648")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_coastal_parchment_card(sim_data, wharf_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#101d28"), Color("#78663a"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Coastal Saltworks/Fishery Dioramas (16/16 4-Way, 0 Floaters, Live Heraldry §3.4) · Weather+MatterSim · FullNeedsDisease · TrialSim Gabelle · Format-3 $i64", 10, Color("#cfc8ae"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("saltworks_fishery_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + SaltworksFisherySim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 113, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 7474747474747474)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 93, null, nf)

	var sim := SaltworksFisherySim.new(7474747474747474, 5760, 116)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_needs_sim(fns)
	sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()

	var ws := WorldSilhouettes.new(7474747474747474)
	ws.seed_from_chronicle(ch)
	var econ := M8EconomySiege.new(ws, 7474747474747474)
	var port_sid := int(sim.get_site(sids[2])["chronicle_settlement_id"])
	econ.start_siege(port_sid, 99, "trebuchet")
	sim.attach_m8_economy(econ)

	var ledger := ItemLedger.new(null, 7474747474747474, 116, 5760)
	ledger.join_player(0, 83001, "Hanseatic Salter Freya", "Lubeckhaven", "fjordfolk", 4800)
	ledger.join_player(1, 83002, "Faux-Saunier Bastien", "Lubeckhaven", "clanfolk", 2200)
	sim.attach_item_ledger(ledger)
	sim.join_slot(0, 83001, "Hanseatic Salter Freya", 4800, "fjordfolk")
	sim.join_slot(1, 83002, "Faux-Saunier Bastien", 2200, "clanfolk")

	var w_sun := WeatherClimateSim.new(8811, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 85, 220, 330, 0, 800, 0)
	var w_storm := WeatherClimateSim.new(8812, "lakeland", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 15, 210, 240, 110, 9200, 120, 0)

	# Slot 0: Sunny Solar Salt + Storm-Proof Iron Brine-Boil -> 61°C Cold-Smoked Casks -> 15% Royal Gabelle -> Fair & Siege Contracts!
	var sun_solar := sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 6}, ledger, w_sun)
	var storm_boil := sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[1], "method": "iron_boil_pan", "brine_vats": 5}, ledger, w_storm)
	var smoke_ok := sim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": sids[2], "fish_species": "herring", "fresh_fish_units": 30, "alder_stoking_mode": "cold_alder"}, ledger)
	var pk_cask := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "herring_cask", "units": 4, "declare_gabelle": true}, ledger)
	var pk_loaf := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[1], "product_kind": "saltern_loaf", "units": 3, "declare_gabelle": true}, ledger)
	var ct_fair := sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {"site_id": sids[2], "contract_kind": "hanseatic_herring_fair", "cask_units": 2}, ledger)
	var ct_siege := sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {"site_id": sids[2], "contract_kind": "winter_siege_garrison", "cask_units": 2}, ledger)
	var ration_safe := sim.submit_command(0, &"saltworks_consume_or_provision_rations", {"ration_kind": "cured_herring_cask", "storage_days": 90, "servings": 2}, ledger, null, fns)

	# Slot 1: Rainstorm Pan Dilution (-85%) + 900°C Smokehouse Grease Fire + Spoiled Fish Poisoning + Faux-Saunier Gabelle Bust!
	var storm_solar := sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 6}, ledger, w_storm)
	sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 6}, ledger, w_sun)
	var smoke_fire := sim.submit_command(1, &"saltworks_smoke_cure_fish", {"site_id": sids[2], "fish_species": "herring", "fresh_fish_units": 12, "alder_stoking_mode": "overstoked"}, ledger)
	var ration_rot := sim.submit_command(1, &"saltworks_consume_or_provision_rations", {"ration_kind": "fresh_unsalted_fish", "storage_days": 10, "servings": 1}, ledger, null, fns)
	var smug_bust := sim.submit_command(1, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "saltern_loaf", "units": 4, "declare_gabelle": false}, ledger, null, null, tsim)

	# Live C++ MatterSim thermal curves for Panel 4 scientific chart!
	var curve_fire := SaltworksFisherySim.run_smokehouse_matter_probe("overstoked")
	var curve_boil := SaltworksFisherySim.run_brine_boil_matter_probe(true, true)
	var curve_cold_smoke := SaltworksFisherySim.run_smokehouse_matter_probe("cold_alder")
	var curve_cold_pan := SaltworksFisherySim.run_brine_boil_matter_probe(false, true)

	return {
		"sim": sim,
		"port_site": sim.get_site(sids[2]),
		"saltern_site": sim.get_site(sids[0]),
		"sun_solar": sun_solar,
		"storm_solar": storm_solar,
		"storm_boil": storm_boil,
		"smoke_ok": smoke_ok,
		"smoke_fire": smoke_fire,
		"pk_cask": pk_cask,
		"pk_loaf": pk_loaf,
		"ct_fair": ct_fair,
		"ct_siege": ct_siege,
		"ration_safe": ration_safe,
		"ration_rot": ration_rot,
		"smug_bust": smug_bust,
		"acct": sim.verify_accounting_balance(),
		"curve_fire": curve_fire,
		"curve_boil": curve_boil,
		"curve_cold_smoke": curve_cold_smoke,
		"curve_cold_pan": curve_cold_pan,
	}


# ===================================================================== Panel 4: Coastal Parchment UiSkin Broadsheet

func _build_coastal_parchment_card(
	data: Dictionary,
	wharf_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	# Authentic warm coastal parchment UiSkin frame (`hearthfolk` parchment + maritime teal/crimson/brass ink)!
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#1e1b18"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#4a3a28"))
	var crimson_label: Color = theme.get_meta("label_ink_color", Color("#76241c"))
	var sea_navy := Color("#164a6c")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 18
		custom_sb.content_margin_right = 18
		custom_sb.content_margin_top = 16
		custom_sb.content_margin_bottom = 14
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var port: Dictionary = data["port_site"]
	var pk_c: Dictionary = data["pk_cask"]
	var pk_l: Dictionary = data["pk_loaf"]
	var ct_f: Dictionary = data["ct_fair"]
	var ct_s: Dictionary = data["ct_siege"]
	var sm_b: Dictionary = data["smug_bust"]
	var acct: Dictionary = data["acct"]
	var cask_hex := RealmRng.to_hex64(int(pk_c["ledger_item_id"]))
	var loaf_hex := RealmRng.to_hex64(int(pk_l["ledger_item_id"]))

	# 1. Coastal Parchment Broadsheet Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. SALTERN EVAPORATION, 180-DAY SPOILAGE & ROYAL GABELLE LEDGER", 10, sea_navy, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("HANSEATIC QUAY · %s" % String(port["settlement_name"]).to_upper(), 9, crimson_label, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#286484")
	root_vb.add_child(rule)

	# 2. Top Dual Chart Row: Saltern Yield & 180d Spoilage Bars (Left) | Live C++ MatterSim Brine/Smokehouse Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 152)
	root_vb.add_child(vis_hb)

	var evap_box := _flat_panel(Color("#f4edd8"), Color("#2c6c84"), 6, 3, 1)
	evap_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evap_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(evap_box)
	var ev_vb := VBoxContainer.new()
	ev_vb.add_theme_constant_override(&"separation", 2)
	evap_box.add_child(ev_vb)
	ev_vb.add_child(_lbl("EVAPORATION YIELD & 180-DAY RATION SPOILAGE", 8, sea_navy, font_label))
	var ev_chart := _EvapAndSpoilageWidget.new(data, font_label, font_body)
	ev_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev_vb.add_child(ev_chart)

	var therm_box := _flat_panel(Color("#131c24"), Color("#9a6a30"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM BRINE BOIL & SMOKEHOUSE (°C)", 8, Color("#ffd068"), font_label))
	var therm_chart := _SaltworksMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Royal Salt Gabelle Ledger & 2P Isolation (Left) | Hanseatic Herring Coopering Wharf Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: Royal Salt Gabelle Ledger, $i64 Goods & Faux-Saunier Bust
	var left_card := _flat_panel(Color("#f4edd8"), Color("#8e6c32"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ROYAL SALT GABELLE (15%) & $i64 HANSEATIC LEDGER", 8, crimson_label, font_label))
	l_vb.add_child(_lbl("Crown Herring Casks (4): 180d 0%% Spoil · 0x%s…%s" % [
		cask_hex.substr(0, 4), cask_hex.substr(12, 4)
	], 10, ink_dark, font_body))
	l_vb.add_child(_lbl("Pure White Saltern Loaves (3): 98.5%% Pure · 0x%s…%s" % [
		loaf_hex.substr(0, 4), loaf_hex.substr(12, 4)
	], 10, sea_navy, font_body))
	l_vb.add_child(_lbl("Hanseatic Fair +%d cp · M8 Siege +%d cp · Treasury %d cp (0 Drift)" % [
		int(ct_f["gross_revenue_cp"]), int(ct_s["gross_revenue_cp"]), int(acct["crown_treasury_cp"])
	], 9, muted_dark, font_body))
	l_vb.add_child(_lbl("Chronicle: 9 Coastal Salterns, Wich Works & Hanseatic Quays · 0%% Siege Rot", 9, Color("#185630"), font_body))
	var smug_box := _flat_panel(Color(0.68, 0.16, 0.14, 0.14), Color("#9c2c24"), 4, 2, 1)
	l_vb.add_child(smug_box)
	smug_box.add_child(_lbl("Slot 1 Faux-Saunier: GABELLE SEIZED (%d cp fine, %d seized, TrialSim Riot) · 0 Bleed!" % [
		int(sm_b["fine_cp"]), int(sm_b["confiscated_units"])
	], 9, Color("#7c1812"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64)", 9, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 4 (`hanseatic_herring_coopering_wharf`) Inset Card!
	var right_card := _flat_panel(Color("#ebe4ce"), Color("#226288"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("HANSEATIC HERRING COOPERING WHARF (DIORAMA 4)", 8, sea_navy, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#0e2030"), Color("#226288"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 110)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(wharf_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 108)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Moored Herring Buss Skiff", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Cooper Oak-Stave Bench", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Crown-Branded Casks", 9, Color("#165830"), font_body))
	rt_vb.add_child(_lbl("Gabelle Steelyard Scale", 9, sea_navy, font_body))
	rt_vb.add_child(_lbl("Live Heraldry Guild Banner", 9, crimson_label, font_italic))

	r_vb.add_child(_lbl("Oak Pilings · Pickled Casks · Steelyard · Customs Desk · Matte Sail §3.4", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _EvapAndSpoilageWidget extends Control:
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
		var sun_s := int((_data["sun_solar"] as Dictionary)["salt_yield"])
		var stm_s := int((_data["storm_solar"] as Dictionary)["salt_yield"])
		var boil_s := int((_data["storm_boil"] as Dictionary)["salt_yield"])

		var rows := [
			{
				"title": "SOLAR PAN (SUMMER SUN) vs RAINPROOF IRON BOIL",
				"frac": 1.0,
				"bar_col": Color("#2294a2"),
				"bg_col": Color("#dfeef0"),
				"note": "Solar +%d (0 cp Fuel) · Storm Boil 112°C +%d (100%% Safe)" % [sun_s, boil_s],
			},
			{
				"title": "OPEN SOLAR PAN IN STORM (BRINE_RAIN_DILUTED)",
				"frac": 0.15,
				"bar_col": Color("#c86824"),
				"bg_col": Color("#f2e4d4"),
				"note": "Diluted +%d Salt (-85%% Yield Cut! Needs Iron Cauldron)" % stm_s,
			},
			{
				"title": "90-DAY WINTER SIEGE: CURED (0%) vs FRESH (100% ROT)",
				"frac": 0.96,
				"bar_col": Color("#227a44"),
				"bg_col": Color("#e0ecd8"),
				"note": "Cured Cask: 180d Safe · Fresh >4d: FOOD POISONING!",
			},
		]

		var band_h := h / 3.0
		for i in range(3):
			var row: Dictionary = rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg_col"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#7a8a90", 0.55), false, 1.0)
			draw_string(_fl, Vector2(5.0, y0 + 11.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1a242c"))
			var bx := 5.0
			var by := y0 + 15.0
			var bw := w - 10.0
			var bar_h := 9.0
			draw_rect(Rect2(bx, by, bw, bar_h), Color("#cbc4b0"), true)
			draw_rect(Rect2(bx, by, bw * float(row["frac"]), bar_h), row["bar_col"], true)
			if i == 2:
				# Highlight tiny 4-day fresh window (4/180) in crimson on left of shelf-life bar!
				draw_rect(Rect2(bx, by, maxf(6.0, bw * (4.0 / 180.0)), bar_h), Color("#b42420"), true)
			draw_string(_fb, Vector2(5.0, y0 + 35.0), String(row["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#201c16"))


class _SaltworksMatterChartWidget extends Control:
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
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#0c1218"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#465c6e"), false, 1.0)

		# Dual-band vertical temperature scale: 0..140°C fills bottom 52%, 140..960°C fills top 48%
		# so Cold Pan (34°C), Alder Cold-Smoke (45..70°C), Iron Brine Boil (105..112°C) & Grease Fire (900°C) ALL separate cleanly!
		var y_70 := _temp_to_y(70.0, top, ph)
		var y_45 := _temp_to_y(45.0, top, ph)
		draw_rect(Rect2(left + 1.0, y_70, pw - 2.0, y_45 - y_70), Color("#2ca868", 0.30), true)

		# Reference Threshold Lines: 450°C Grease Fire, 140°C Scale Break & 105°C Brine Boil!
		var y_450 := _temp_to_y(450.0, top, ph)
		var y_140 := _temp_to_y(140.0, top, ph)
		var y_105 := _temp_to_y(105.0, top, ph)
		draw_line(Vector2(left, y_450), Vector2(right, y_450), Color("#f24a38", 0.65), 1.0)
		draw_line(Vector2(left, y_140), Vector2(right, y_140), Color("#465c6e", 0.45), 1.0)
		draw_line(Vector2(left, y_105), Vector2(right, y_105), Color("#46c8dc", 0.65), 1.0)
		draw_string(_fb, Vector2(4.0, y_450 + 3.0), "450°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7664"))
		draw_string(_fb, Vector2(4.0, y_105 + 3.0), "105°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6ce4f4"))
		draw_string(_fb, Vector2(8.0, y_45 + 1.0), "45°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76f0a4"))
		draw_string(_fb, Vector2(left + 5.0, y_450 - 3.0), "GREASE FIRE >=450°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff8a78", 0.92))
		draw_string(_fb, Vector2(left + 5.0, y_70 - 3.0), "45-70°C SAFE COLD-SMOKE", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#88f6b4", 0.94))

		_plot_curve((_data["curve_fire"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#f44434"), 2.3)
		_plot_curve((_data["curve_boil"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#3ad6ee"), 2.2)
		_plot_curve((_data["curve_cold_smoke"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#4ce88e"), 2.1)
		_plot_curve((_data["curve_cold_pan"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#8898b0"), 1.6)

		var fire_c := float(int((_data["curve_fire"] as Dictionary)["peak_temp_dc"])) / 10.0
		var boil_c := float(int((_data["curve_boil"] as Dictionary)["peak_brine_dc"])) / 10.0
		var cold_c := float(int((_data["curve_cold_smoke"] as Dictionary)["peak_temp_dc"])) / 10.0
		var cpan_c := float(int((_data["curve_cold_pan"] as Dictionary)["peak_brine_dc"])) / 10.0
		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Grease Fire %.0f°C (Rack Lost)" % fire_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6a56"))
		draw_string(_fb, Vector2(left + 150.0, ly1), "■ Iron Boil %.1f°C (Steam)" % boil_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#60e2f8"))
		draw_string(_fb, Vector2(left, ly2), "■ Alder Smoke %.1f°C (180d)" % cold_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#68f09c"))
		draw_string(_fb, Vector2(left + 150.0, ly2), "■ Cold Pan %.0f°C (Reject)" % cpan_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b8c6dc"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf(temp_c, 0.0, 960.0)
		var norm := (t / 140.0) * 0.52 if t <= 140.0 else (0.52 + ((t - 140.0) / 820.0) * 0.48)
		return top + ph - clampf(norm, 0.0, 1.0) * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 0.0, 960.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Saltworks & Fishery Panel Renderer

func _render_saltworks_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := SaltworksFisheryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"smoke_active": bool(pd.get("smoke_active", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := SaltworksFisheryVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"coastal_summer_sun":
		# Radiant sunny coastal summer sky so turquoise -> jade -> rose-pink brine & snow-white salt pyramids shine!
		sky_mat.sky_top_color = Color("#1b62b4")
		sky_mat.sky_horizon_color = Color("#c8e8f4")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#1c4e6c")
		sky_mat.ground_horizon_color = Color("#7eb6cc")
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.00
		sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.35
		_vox_glow.set_shader_parameter(&"energy", 1.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.66, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.44, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"wich_hearth_dusk":
		# Warm atmospheric twilight dusk so the glowing 112°C brine hearth & towering white steam plumes glow dramatically!
		sky_mat.sky_top_color = Color("#14223a")
		sky_mat.sky_horizon_color = Color("#704436")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1c2026")
		sky_mat.ground_horizon_color = Color("#4a3830")
		sun.light_color = Color("#ffd4a4")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-34.0, -26.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.52
		env.glow_bloom = 0.06
		omni_scale = 0.60
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.54, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.16, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.32, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.58, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.18)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"smokehouse_morning":
		# Crisp pale Baltic morning sunlight so cool blue-grey alder smoke, silvery herring & golden stockfish gleam!
		sky_mat.sky_top_color = Color("#1e4876")
		sky_mat.sky_horizon_color = Color("#d8e6f0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1f3648")
		sky_mat.ground_horizon_color = Color("#7c9eb2")
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 0.90
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.52
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.84, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	else:
		# Bright Hanseatic North-Sea harbour daylight for the fishing pier, herring buss skiff & Crown-branded casks!
		sky_mat.sky_top_color = Color("#1e5ca6")
		sky_mat.sky_horizon_color = Color("#cbe4f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#123650")
		sky_mat.ground_horizon_color = Color("#5890b0")
		sun.light_color = Color("#fff5dc")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-40.0, -24.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.28
		env.glow_bloom = 0.02
		omni_scale = 0.45
		_vox_glow.set_shader_parameter(&"energy", 1.60)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.64, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.40, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)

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
		if lkind == &"HEARTH_FIRE":
			ol.light_color = Color("#ff7620")
			ol.light_energy = float(ld.get("energy", 3.0)) * omni_scale
		elif lkind == &"LANTERN":
			ol.light_color = Color("#ffd476")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#fff6e0")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 9.0))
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
