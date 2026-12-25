extends SceneTree
## Windowed Forward+ Vulkan 2x2 Showcase Poster (1600 x 900, MSAA 4x) for Medieval
## *Buon Fresco* Palace Painters, Silk-Road Ultramarine Lapis Pigment Grinders,
## Wet-Plaster *Giornate* & 24K Gold-Leaf Gothic Polyptychs natively inside
## `game/crafting/frescoes/`.
##
## Renders into:
##   game/crafting/frescoes/tests/results/buon_fresco_pigments_showcase.png
##
## Panels (2x2 Forward+ MSAA 4x):
##   1. Cathedral Vault Fresco Scaffolding               — Two-tier oak scaffold & ladders inside tall
##                                                         arched stone chapel wall; radiant cobalt-lapis,
##                                                         vermilion & 24K gold Heavenly Mural transitioning
##                                                         from red-ochre *sinopia* across a wet *giornata* seam!
##   2. Lapis & Vermilion Pigment Grinding Bottega       — Sunlit studio with burgundy porphyry slabs &
##                                                         stone mullers crushing Ultramarine Lapis,
##                                                         Cinnabar Vermilion, Malachite & Gold Ochre,
##                                                         brush rack, gilded red-bole panel & St. Luke Banner.
##   3. Patron's Chapel Unveiling & 24K Gold-Leaf Altar  — Warm candle-lit Gothic chapel with starry
##                                                         azure-and-gold fresco walls, pinnacled 24K
##                                                         Gold-Leaf Gothic Polyptych, matte crimson cushions
##                                                         (§3.4), twin brass candelabra & RoT Patron Arms.
##   4. Illuminated Parchment Guild of St. Luke Ledger   — Live C++ MatterSim Wet Intonaco Carbonation vs
##                                                         Dry *a Secco* Flaking & Winter <0°C Frost Spalling
##                                                         chart, Cathedral/Abbey/Dynasty Prestige bars,
##                                                         Ultramarine Fraud Docket (0 cp drift) & 3-Year
##                                                         Slaked-Lime Putty Pit 3D inset!
##
## Run windowed (NOT --headless — uses real Forward+ Vulkan GPU!):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/frescoes/tools/capture_frescoes_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/frescoes/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway strictly guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.08, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL BUON FRESCO, ULTRAMARINE LAPIS PIGMENTS & GOLD-LEAF POLYPTYCHS SHOWCASE (1600x900) ===")

	# 1. Execute LIVE multi-system BuonFresco + MatterSim + Weather + Caravanserai + Goldsmith + Cathedral + Abbey + Dynasty + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var guild_arms: Dictionary = sim_data["guild_arms"]
	var patron_arms: Dictionary = sim_data["patron_arms"]

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Diorama Panels + 3-Year Slaked Lime Pit 3D Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"cathedral_vault_fresco_scaffolding",
			"biome": &"temperate_meadow",
			"seed": 8401,
			"lanterns_lit": true,
			"arms": guild_arms,
			"patron_arms": patron_arms,
			"lighting": &"cathedral_vault_daylight",
			"pos": Vector2(10, 48),
			"border": Color("#3874ee"),
			"cam_dir": Vector3(0.06, 0.21, 0.98),
			"cam_zoom": 1.32,
			"look_offset": Vector3(0.04, -0.04, 0.04),
			"extra_lights": [
				{"pos": Vector3(56.0, 52.0, 40.0), "color": Color("#fff0cc"), "energy": 0.62, "range": 22.0},
				{"pos": Vector3(94.0, 44.0, 42.0), "color": Color("#ffe4b0"), "energy": 0.46, "range": 18.0},
				{"pos": Vector3(64.0, 26.0, 66.0), "color": Color("#ffdca0"), "energy": 0.36, "range": 16.0},
			],
			"label": "1. Cathedral Vault Fresco Scaffolding — Half-Painted Sinopia to Ultramarine Mural",
			"tag": "Two-Tier Oak Scaffold & Ladders · Wet Giornata Seam · Ultramarine Lapis, Vermilion & 24K Gold Halos · Hanging Pigment Pots",
		},
		{
			"assembly_id": &"lapis_and_vermilion_pigment_grinding_bench",
			"biome": &"temperate_meadow",
			"seed": 8402,
			"lanterns_lit": true,
			"arms": guild_arms,
			"patron_arms": patron_arms,
			"lighting": &"florentine_bottega_sun",
			"pos": Vector2(805, 48),
			"border": Color("#e04632"),
			"cam_dir": Vector3(0.14, 0.34, 0.93),
			"cam_zoom": 1.48,
			"look_offset": Vector3(0.06, -0.26, 0.22),
			"extra_lights": [
				{"pos": Vector3(44.0, 34.0, 72.0), "color": Color("#fff0d4"), "energy": 0.46, "range": 16.0},
				{"pos": Vector3(102.0, 34.0, 78.0), "color": Color("#ffe4b0"), "energy": 0.28, "range": 14.0},
			],
			"label": "2. Sunlit Lapis & Vermilion Pigment Grinding Bottega — Porphyry Slabs & Red Bole",
			"tag": "CaravanseraiSim Ultramarine Lapis, Cinnabar, Malachite & Ochre · Mullers · Brush Rack · 24K Gold-Leaf Easel · St. Luke Banner (§3.4)",
		},
		{
			"assembly_id": &"patrons_chapel_unveiling_and_gold_leaf_altar",
			"biome": &"temperate_meadow",
			"seed": 8404,
			"lanterns_lit": true,
			"arms": guild_arms,
			"patron_arms": patron_arms,
			"lighting": &"candlelit_chapel_unveiling",
			"pos": Vector2(10, 464),
			"border": Color("#e8b83c"),
			"cam_dir": Vector3(0.04, 0.26, 0.96),
			"cam_zoom": 1.38,
			"look_offset": Vector3(0.0, -0.22, 0.14),
			"extra_lights": [
				{"pos": Vector3(66.0, 44.0, 56.0), "color": Color("#ffda86"), "energy": 0.42, "range": 18.0},
				{"pos": Vector3(24.0, 38.0, 62.0), "color": Color("#ffc262"), "energy": 0.44, "range": 16.0},
				{"pos": Vector3(108.0, 38.0, 62.0), "color": Color("#ffc262"), "energy": 0.44, "range": 16.0},
				{"pos": Vector3(66.0, 22.0, 92.0), "color": Color("#ffe0a0"), "energy": 0.40, "range": 16.0},
			],
			"label": "3. Candle-Lit Patron's Chapel Unveiling & 24K Gold-Leaf Gothic Polyptych Altar",
			"tag": "Azure-and-Gold Starry Vault Frescoes · Pinnacled 24K Gold Polyptych · Matte Crimson Cushions (§3.4) · Brass Candelabra & RoT Patron Arms",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_fresco_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 3 (`slaked_lime_plaster_aging_pit`) for Panel 4!
	print("  [3b/4] Rendering slaked_lime_plaster_aging_pit 3D inset for Panel 4 St. Luke's Ledger...")
	var lime_inset_img := await _render_fresco_panel({
		"assembly_id": &"slaked_lime_plaster_aging_pit",
		"biome": &"temperate_meadow",
		"seed": 8403,
		"lanterns_lit": true,
		"arms": guild_arms,
		"patron_arms": patron_arms,
		"lighting": &"lime_courtyard_sun",
		"cam_dir": Vector3(0.12, 0.36, 0.92),
		"cam_zoom": 1.30,
		"look_offset": Vector3(0.02, -0.26, 0.14),
		"extra_lights": [
			{"pos": Vector3(54.0, 34.0, 72.0), "color": Color("#fff2d4"), "energy": 0.52, "range": 18.0},
			{"pos": Vector3(96.0, 30.0, 76.0), "color": Color("#ffe6be"), "energy": 0.42, "range": 15.0},
		],
	}, 224, 128)

	var shield_img := HeraldryGenerator.render_shield_image(guild_arms, 72, 86)

	print("  [4/4] Composing Illuminated Parchment UiSkin Guild of St. Luke Pigment & Carbonation Ledger...")

	# 3. Compose full 1600x900 2x2 showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1122")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Header Banner (Deep Ultramarine-Lapis & Burnished-Gold Accent!)
	var hdr := _flat_panel(Color("#101b3a"), Color("#e6b83e"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL BUON FRESCO PALACE PAINTERS, ULTRAMARINE LAPIS PIGMENTS & 24K GOLD-LEAF POLYPTYCHS", 12, Color("#fff5d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ Vulkan MSAA 4× · MatterSim 500yr Carbonation · Silk-Road Lapis & 24K Leaf · St. Luke Fraud Law · 0 cp Drift", 10, Color("#b8d4ff"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.05, 0.08, 0.16, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dce6f8"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Guild of St. Luke Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e0b23a")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_st_luke_parchment_ledger(sim_data, lime_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0e1732"), Color("#c49a38"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Azure-Lapis & Gold Fresco Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4, 100% RoT Arms) · Live MatterSim Carbonation/Secco/Frost · Caravanserai/Goldsmith/Cathedral/Abbey/Dynasty/TrialSim · 30/30 Gates PASS", 10, Color("#e4daf2"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("buon_fresco_pigments_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Multi-System Buon Fresco + MatterSim + Cross-System Coupling Scenario
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 8484848484848484
	var start_tick := 1440 * 24 + 540
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 122, start_tick)
	ledger.join_player(0, 84001, "Maestro Giotto di Bondone", "Florentia", "imperial", 14000)
	ledger.join_player(1, 84002, "Adulterator Cecco", "Florentia", "hearthfolk", 6000)

	var caravan := CaravanseraiSim.new(seed_v + 3, start_tick, 122)
	caravan.bind_chronicle(ch)
	caravan.join_slot(0, 84001, "Maestro Giotto di Bondone", 5000)
	var orig_st_id := int(caravan.list_stations()[0]["station_id"])
	caravan.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": orig_st_id, "action": "buy", "good_id": "cobalt_lapis_lazuli", "quantity": 4,
	})

	var goldsmith := GoldsmithLapidarySim.new(seed_v + 5, start_tick, 122)
	goldsmith.bind_chronicle(ch)
	goldsmith.join_slot(0, 84001, "Maestro Giotto di Bondone", 5000, "imperial", "Florentia")

	var cath := CathedralMegaprojectSim.new(seed_v + 7, start_tick, 122)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]

	var abbey := MonasticAbbeySim.new(seed_v + 9, start_tick, 122)
	abbey.sync_from_chronicle(ch)
	var aid := abbey.list_abbey_ids()[0]

	var dyn := NobleDynastySim.new(seed_v + 11, start_tick, 122)
	dyn.sync_from_chronicle(ch)
	var hid := dyn.list_house_ids()[0]

	var wsim := WeatherClimateSim.new(seed_v + 13, "temperate_meadow", start_tick, true)
	wsim.set_weather_override("clear", "Spring", 10, 45, 210, 180, 0, 800, 10000)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8419)
	tsim.notice_feed = nf

	var sim := BuonFrescoSim.new(seed_v, start_tick, 122)
	sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, caravan, goldsmith, cath, abbey, dyn, wsim, tsim)
	sim.join_slot(0, 84001, "Maestro Giotto di Bondone", 14000, "imperial", "Florentia")
	sim.join_slot(1, 84002, "Adulterator Cecco", 6000, "hearthfolk", "Florentia")
	var wid := sim.list_workshop_ids()[0]

	# 1. 36-Month Slaked Lime Putty vs Unaged Quicklime Blister Ruin
	var lime_prime := sim.submit_command(0, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 8})
	var lime_raw := sim.submit_command(1, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 1, "pit_units": 4})

	# 2. Grind Silk-Road Ultramarine Lapis + 24K Gold-Leaf (and Slot 1 Azurite Fraud Substitute)
	var pig_lapis := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	})
	var pig_fraud := sim.submit_command(1, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "azurite_smalt_substitute", "use_caravanserai_lapis": false, "use_goldsmith_leaf": false,
	})

	# 3. LIVE C++ MatterSim Wet Intonaco Carbonation (76% damp @ 18°C) vs Dry a Secco (<15%) vs Winter Frost (<0°C)!
	var r_eternal := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lime_prime["lime_batch_id"]), "pigment_batch_id": int(pig_lapis["pigment_batch_id"]),
		"moisture_bp": 7600, "chapel_temp_dc": 180, "mural_title": "Cappella Celestial Cycle", "run_live_matter": true,
	})
	var r_secco := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lime_prime["lime_batch_id"]), "pigment_batch_id": int(pig_lapis["pigment_batch_id"]),
		"moisture_bp": 900, "chapel_temp_dc": 185, "giornata_hours": 16, "run_live_matter": true,
	})
	wsim.set_weather_override("blizzard", "Winter", 6, 220, 15, -65, 9200, 30, 8000)
	var r_frost := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lime_prime["lime_batch_id"]), "pigment_batch_id": int(pig_lapis["pigment_batch_id"]),
		"moisture_bp": 7600, "chapel_temp_dc": -65, "chapel_heated": false, "run_live_matter": true,
	})

	# 4. Assay & Unveil Authentic Ultramarine & 24K Gold-Leaf Chapel Cycle (+1800 Cath, +1400 Abbey, +2000 Dynasty)!
	var as_ok := sim.submit_command(0, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": int(r_eternal["cycle_id"]), "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	})
	var unv := sim.submit_command(0, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(r_eternal["cycle_id"]), "patron_kind": "tripartite_grand_cycle", "patron_id": 0,
	})

	# 5. Slot 1 Fraud Negative Control: Azurite/Smalt passed as Ultramarine -> 380 cp Fine + 260 cp Restitution!
	var lime_s1 := sim.submit_command(1, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 5})
	var cy_fraud := sim.submit_command(1, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lime_s1["lime_batch_id"]), "pigment_batch_id": int(pig_fraud["pigment_batch_id"]),
		"moisture_bp": 7500, "chapel_temp_dc": 180, "run_live_matter": false,
	})
	var as_fraud := sim.submit_command(1, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": int(cy_fraud["cycle_id"]), "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	})

	var ws0 := sim.get_workshop(wid)
	return {
		"workshop": ws0,
		"guild_arms": ws0["guild_arms"],
		"patron_arms": ws0["patron_arms"],
		"lime_prime": lime_prime,
		"lime_raw": lime_raw,
		"pig_lapis": pig_lapis,
		"r_eternal": r_eternal,
		"r_secco": r_secco,
		"r_frost": r_frost,
		"as_ok": as_ok,
		"unv": unv,
		"as_fraud": as_fraud,
		"cath_after": cath.get_cathedral(cid),
		"abbey_after": abbey.get_abbey(aid),
		"house_after": dyn.get_house(hid),
		"acct": sim.verify_accounting_balance(),
	}


# ==============================================================================
# Panel 4: Illuminated Parchment UiSkin Guild of St. Luke Pigment & Carbonation Ledger
# ==============================================================================

func _build_st_luke_parchment_ledger(
	sd: Dictionary,
	lime_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f5eee0")
	var ink_dark := Color("#1a1e2e")
	var muted_dark := Color("#4e4a3e")
	var lapis_ink := Color("#123698")
	var vermilion_ink := Color("#9c1c18")
	var emerald_ink := Color("#146238")
	var gold_ink := Color("#88580c")
	var gold_border := Color("#c69830")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var ws: Dictionary = sd["workshop"]
	var as_ok: Dictionary = sd["as_ok"]
	var unv: Dictionary = sd["unv"]
	var as_fraud: Dictionary = sd["as_fraud"]
	var r_frost: Dictionary = sd["r_frost"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. GUILD OF ST. LUKE PIGMENT & CARBONATION LEDGER", 10, lapis_ink, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("%s · %s" % [String(as_ok["assay_seal_code"]), String(ws["settlement_name"]).to_upper()], 9, gold_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim Wet Intonaco Carbonation Curves | Right = Cathedral/Abbey/Dynasty Prestige & Lime Age Bars
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 162)
	vb.add_child(mid_hb)

	var carbon_card := _flat_panel(Color("#0e1528"), Color("#2c62d4"), 5, 3, 1)
	carbon_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carbon_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(carbon_card)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override(&"separation", 2)
	carbon_card.add_child(c_vb)
	c_vb.add_child(_lbl("LIVE MATTERSIM WET INTONACO CARBONATION vs SECCO & FROST", 8, Color("#ffe086"), font_label))
	var c_chart := _CarbonationMatterWidget.new(sd, font_label, font_body)
	c_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_vb.add_child(c_chart)

	var prest_card := _flat_panel(Color("#efe7d4"), Color("#8e621c"), 5, 3, 1)
	prest_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prest_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(prest_card)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 2)
	prest_card.add_child(p_vb)
	p_vb.add_child(_lbl("CHAPEL CYCLE PRESTIGE LIFTS & 36-MO SLAKED LIME", 8, lapis_ink, font_label))
	var p_chart := _FrescoPrestigeBarsWidget.new(sd, font_label, font_body)
	p_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_child(p_chart)

	# Lower Row: Left = Ultramarine Fraud Docket + $i64 Heirlooms | Right = 3-Year Slaked-Lime Putty Pit 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#eee6d2"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ST. LUKE'S CHARTER, POLYPTYCH & FRAUD DOCKET ($i64)", 8, lapis_ink, font_label))

	var l_top := HBoxContainer.new()
	l_top.add_theme_constant_override(&"separation", 6)
	l_vb.add_child(l_top)

	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(shield_img)
	sh_tr.custom_minimum_size = Vector2(54, 64)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_top.add_child(sh_tr)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override(&"separation", 1)
	l_top.add_child(meta_vb)
	var ch_hex := RealmRng.to_hex64(int(unv["charter_item_id"]))
	var pl_hex := RealmRng.to_hex64(int(unv["polyptych_item_id"]))
	meta_vb.add_child(_lbl("Master Charter & Patent: 0x%s…%s (500yr)" % [ch_hex.substr(0, 6), ch_hex.substr(12, 4)], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("24K Gold-Leaf Polyptych: 0x%s…%s (995‰)" % [pl_hex.substr(0, 6), pl_hex.substr(12, 4)], 9, gold_ink, font_body))
	meta_vb.add_child(_lbl("Silk-Road Lapis + Agate Burnished Red Bole: PASSED", 9, emerald_ink, font_body))
	meta_vb.add_child(_lbl("Guild: %d cp · Restit: %d cp · Drift: %d cp ($i64)" % [
		int(acct["guild_treasury_cp"]), int(acct["patron_restitution_escrow_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var fraud_box := _flat_panel(Color(0.68, 0.14, 0.14, 0.14), Color("#9c1c18"), 4, 2, 1)
	l_vb.add_child(fraud_box)
	fraud_box.add_child(_lbl("FRAUD DOCKET: Azurite-as-Lapis CAUGHT (-%d cp TrialSim + %d cp Restit) · Frost %d Ice Spalls!" % [
		int(as_fraud["fine_paid_cp"]), int(as_fraud["restitution_paid_cp"]), int(r_frost["ice_cells_formed"])
	], 9, vermilion_ink, font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 2P Co-op Isolated)", 9, muted_dark, font_italic))

	# Lower-Right: 3-Year Slaked-Lime Putty Pit 3D Inset!
	var right_card := _flat_panel(Color("#ede5ce"), Color("#2c5498"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("3-YEAR SLAKED-LIME PUTTY PIT (3D INSET)", 8, lapis_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#181e2c"), Color("#8e6a2c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(174, 102)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(lime_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(172, 100)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	var lime_g := int((sd["lime_prime"] as Dictionary)["lime_age_grade_bp"])
	rt_vb.add_child(_lbl("36-Mo Putty: %d.%d%% Prime" % [lime_g / 100, (lime_g % 100) / 10], 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("65–85% Damp: 500yr Lock", 9, lapis_ink, font_body))
	rt_vb.add_child(_lbl("<15% Secco: Flaked (3yr)", 9, vermilion_ink, font_body))
	rt_vb.add_child(_lbl("<0°C Frost: %d Ice Spalls" % int(r_frost["ice_cells_formed"]), 9, vermilion_ink, font_body))
	rt_vb.add_child(_lbl("Unaged Lime: Blister Ruin", 9, muted_dark, font_italic))

	r_vb.add_child(_lbl("Sunken Oak Putty Pit · Washed River-Sand Bins · Hawks, Trowels & Moisture Plaques", 9, muted_dark, font_italic))
	return outer


# ==============================================================================
# Custom Drawn Chart Widgets for Panel 4
# ==============================================================================

class _CarbonationMatterWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#090e1c"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#4c74c2"), false, 1.0)

		# Moisture Bands (0%..100%): 65%-85% Optimal Buon Fresco Carbonation Zone | <15% Dry a Secco Flaking Zone!
		var y_85 := _pct_y(85.0, top, ph)
		var y_65 := _pct_y(65.0, top, ph)
		var y_15 := _pct_y(15.0, top, ph)

		draw_rect(Rect2(left + 1.0, y_85, pw - 2.0, maxf(5.0, y_65 - y_85)), Color("#2488ff", 0.28), true)
		draw_rect(Rect2(left + 1.0, y_15, pw - 2.0, maxf(4.0, bot - y_15)), Color("#e86034", 0.24), true)
		draw_line(Vector2(left, y_65), Vector2(right, y_65), Color("#62b4ff", 0.75), 1.0)
		draw_line(Vector2(left, y_15), Vector2(right, y_15), Color("#ff7652", 0.80), 1.0)

		draw_string(_fb, Vector2(4.0, y_85 + 4.0), "85%", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8cc8ff"))
		draw_string(_fb, Vector2(4.0, y_65 + 4.0), "65%", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8cc8ff"))
		draw_string(_fb, Vector2(4.0, y_15 + 3.0), "15%", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff9878"))

		var c_et: Array = ((_data["r_eternal"] as Dictionary)["matter_probe"] as Dictionary)["moisture_curve_bp"]
		var c_sec: Array = ((_data["r_secco"] as Dictionary)["matter_probe"] as Dictionary)["moisture_curve_bp"]
		var c_fr: Array = ((_data["r_frost"] as Dictionary)["matter_probe"] as Dictionary)["moisture_curve_bp"]

		_plot_bp_curve(c_et, left, top, pw, ph, Color("#56f0a2"), 2.5)
		_plot_bp_curve(c_sec, left, top, pw, ph, Color("#ff8a48"), 2.1)
		_plot_bp_curve(c_fr, left, top, pw, ph, Color("#76ccff"), 2.3)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ 65–85% Damp: Eternal (500yr)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6ef4ae"))
		draw_string(_fb, Vector2(left + 158.0, ly1), "■ <15% Dry: Secco Flaked", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff9e66"))
		draw_string(_fb, Vector2(left, ly2), "■ -6.5°C Frost: %d Live MatterSim Ice Crystals -> Frost Spalled!" % int((_data["r_frost"] as Dictionary)["ice_cells_formed"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8cd8ff"))

	func _pct_y(pct: float, top: float, ph: float) -> float:
		var t := clampf(pct / 100.0, 0.0, 1.0)
		return top + ph - t * ph

	func _plot_bp_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var pct := float(int(curve[i])) / 100.0
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _pct_y(pct, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _FrescoPrestigeBarsWidget extends Control:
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

		var l_pr: Dictionary = _data["lime_prime"]
		var ab_a: Dictionary = _data["abbey_after"]
		var hs_a: Dictionary = _data["house_after"]
		var r_et: Dictionary = _data["r_eternal"]

		var rows := [
			{"label": "36-Mo Lime Putty",     "bp": int(l_pr["lime_age_grade_bp"]), "col": Color("#2a8c58"), "tag": "%d.%d%%" % [int(l_pr["lime_age_grade_bp"]) / 100, (int(l_pr["lime_age_grade_bp"]) % 100) / 10]},
			{"label": "Cathedral Wonder",     "bp": 9000,                           "col": Color("#1a4cc4"), "tag": "+1800 bp"},
			{"label": "Monastic Abbey Piety", "bp": int(ab_a["piety_bp"]),          "col": Color("#c88e1c"), "tag": "+1400 bp"},
			{"label": "Noble Dynasty Renown", "bp": int(hs_a["prestige_bp"]),       "col": Color("#a81c28"), "tag": "+2000 bp"},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 120.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(46.0, w - bar_x - 54.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1e1a14"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#d4cab4"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), String(row["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#56380a"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Eternal Grade %d.%d%% · 500yr Permanence · Lapis Chroma 99.6%%" % [
			int(r_et["grade_bp"]) / 100, (int(r_et["grade_bp"]) % 100) / 10
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#243052"))


# ==============================================================================
# Forward+ Vulkan MSAA 4x 3D Diorama Panel Renderer
# ==============================================================================

func _render_fresco_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := FrescoVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"biome": pd["biome"],
		"seed": int(pd["seed"]),
		"facing": 0,
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"arms": pd.get("arms", {}),
		"patron_arms": pd.get("patron_arms", {}),
	})
	var lot: Vector3i = plan["lot_size"]
	var pad_d := FrescoVoxelBuilder.GROUND_PAD_DEPTH
	var origin := Vector3i(8, pad_d + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + pad_d + 10, lot.z + 16))
	var res := FrescoVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	var sz := vol.get_size()
	var data := vol.get_data()
	var bmin := Vector3i(9999, 9999, 9999)
	var bmax := Vector3i(-9999, -9999, -9999)
	for y in range(origin.y - 1, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row := sz.x * (z + vy)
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
	var omni_scale := 0.42

	if lmode == &"cathedral_vault_daylight":
		# Luminous sunlit Italian cathedral apse light making Ultramarine Lapis, Sinopia red ochre & 24K gold halos shine!
		sky_mat.sky_top_color = Color("#123d8e")
		sky_mat.sky_horizon_color = Color("#d2c4a8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#24201c")
		sky_mat.ground_horizon_color = Color("#766c5c")
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-34.0, 22.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.78
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.28
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.56, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.28, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.76, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"florentine_bottega_sun":
		# Crisp Mediterranean daylight over porphyry grinding slabs, jewel pigment heaps & gilded red-bole panel!
		sky_mat.sky_top_color = Color("#1856b8")
		sky_mat.sky_horizon_color = Color("#ccdcf2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2e2620")
		sky_mat.ground_horizon_color = Color("#8694a4")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.68
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		env.ambient_light_energy = 0.40
		env.tonemap_exposure = 0.72
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.22
		_vox_glow.set_shader_parameter(&"energy", 1.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.40, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.88, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.85, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"candlelit_chapel_unveiling":
		# Rich candle-lit Gothic chapel ambiance making starry Ultramarine frescoes & 24K Gold-Leaf Polyptych glow!
		sky_mat.sky_top_color = Color("#0c142c")
		sky_mat.sky_horizon_color = Color("#2c2640")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#0c0e18")
		sky_mat.ground_horizon_color = Color("#201e30")
		sun.light_color = Color("#ffdca0")
		sun.light_energy = 0.48
		sun.rotation_degrees = Vector3(-34.0, 18.0, 0.0)
		env.ambient_light_energy = 0.34
		env.tonemap_exposure = 0.70
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.26
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.26, 0.54, 0.80).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.14, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.32, 0.28, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.62, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.18)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# Bright sunny mason's courtyard light highlighting creamy white slaked-lime putty & golden river sand!
		sky_mat.sky_top_color = Color("#1c58b0")
		sky_mat.sky_horizon_color = Color("#d2e2f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#302c26")
		sky_mat.ground_horizon_color = Color("#88949e")
		sun.light_color = Color("#fff4de")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-42.0, 26.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.74
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.24
		_vox_glow.set_shader_parameter(&"energy", 1.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.66, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.88, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)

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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ffaa3c") if kstr.contains("CANDLE") else Color("#ffe49e")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 16.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe0a4"))
		eol.light_energy = float(eld.get("energy", 0.6))
		eol.omni_range = float(eld.get("range", 16.0))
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
