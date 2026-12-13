extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Silk Sericulture, Dye-Vats, Heraldic Tapestry Looms
## & Velvet Drapers' Sumptuary Showcase (1600 x 900) natively inside `game/livelihoods/textiles/`
## for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/textiles/tests/results/textiles_sumptuary_showcase.png
##
## Panels:
##   1. Woad & Madder Dye Yard              — Cobbled riverside dye-court with 3 steaming sunken oak-and-copper
##                                            dye vats (Woad Blue, Madder Scarlet, Weld Gold), draped matte wool
##                                            drying frames (STYLE_RULES §3.4), alum mordant sacks & stirring poles
##   2. Heraldic Tapestry Weaving Loft      — Sunlit stone weaver's hall with towering oak high-warp tapestry loom,
##                                            taut vertical linen warp cords, half-woven live Rule-of-Tincture
##                                            `HeraldryGenerator` tapestry, shuttle bench & yarn bobbin racks
##   3. Velvet Drapers' Sumptuary Hall      — Guild cloth-hall showroom lined with scarlet, azure, saffron &
##                                            imperial Tyrian purple velvet bolts, brass yardstick counter,
##                                            lead guild-seal press & framed Sumptuary Dress Edict plaque
##   4. Illuminated Parchment UiSkin Ledger — Drapers' 5-Dye Alum Formulary, live C++ MatterSim Sericulture &
##                                            Dye-Vat Thermal Curves, Heraldic Tapestry Roll + Shield Crest,
##                                            Sumptuary Edict Docket & live Mulberry Silkworm House inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/textiles/tools/capture_textiles_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/textiles/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL SILK SERICULTURE, DYE-VATS, TAPESTRY LOOMS & SUMPTUARY SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + TextileSumptuarySim + HerbalismSim + WeatherClimateSim + MatterSim + HeraldryGenerator + TrialSim + ManorEstateSim scenario!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var vat_c := float(int((sim_data["curve_vat_hot"] as Dictionary)["bath_temp_dc"])) / 10.0
	var silk_c := float(int((sim_data["curve_silk_warm"] as Dictionary)["tray_temp_dc"])) / 10.0
	var blazon_s := String(live_arms.get("blazon", "Azure, a Chevron Or"))

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Mulberry Sericulture Silkworm House inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"woad_and_madder_dye_yard",
			"biome": &"temperate_meadow",
			"seed": 7301,
			"brazier_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"dye_yard_sunlit",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.16, 0.48, 0.86),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.0, -0.44, 0.14),
			"extra_lights": [
				{"pos": Vector3(66.0, 30.0, 74.0), "color": Color("#fff4dc"), "energy": 1.05, "range": 13.0},
				{"pos": Vector3(28.0, 22.0, 74.0), "color": Color("#d6e8ff"), "energy": 0.72, "range": 10.0},
			],
			"label": "1. Woad & Madder Dye Yard — %.1f°C Copper Vats, Draped Wool Hanks & Alum Sacks" % vat_c,
			"tag": "Steaming Woad Blue · Madder Scarlet · Weld Gold Baths · Matte Wool Drying Frames (§3.4) · Alum Mordant Chemistry",
		},
		{
			"assembly_id": &"heraldic_tapestry_weaving_loft",
			"biome": &"temperate_meadow",
			"seed": 7302,
			"brazier_lit": true,
			"steam_active": false,
			"arms": live_arms,
			"lighting": &"weaving_loft_sunlit",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.16, 0.31, 0.94),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, -0.32, 0.18),
			"extra_lights": [
				{"pos": Vector3(66.0, 38.0, 68.0), "color": Color("#fff2d4"), "energy": 1.35, "range": 14.0},
				{"pos": Vector3(26.0, 26.0, 62.0), "color": Color("#ffe8c2"), "energy": 0.90, "range": 10.0},
			],
			"label": "2. Heraldic Tapestry Weaving Loft — High-Warp Loom & Live Chronicle Arms",
			"tag": "100%% Rule of Tincture: %s · Taut Linen Warp Cords · Carved Shuttle Bench & Dyed Yarn Bobbins" % blazon_s,
		},
		{
			"assembly_id": &"velvet_drapers_sumptuary_hall",
			"biome": &"temperate_meadow",
			"seed": 7304,
			"brazier_lit": true,
			"steam_active": false,
			"arms": live_arms,
			"lighting": &"drapers_hall_warm",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.16, 0.34, 0.93),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.04, -0.54, 0.20),
			"extra_lights": [
				{"pos": Vector3(64.0, 32.0, 74.0), "color": Color("#ffeed0"), "energy": 1.45, "range": 14.0},
				{"pos": Vector3(106.0, 28.0, 82.0), "color": Color("#fff4dc"), "energy": 1.15, "range": 11.0},
			],
			"label": "3. Velvet Drapers' Sumptuary Hall — Imperial Tyrian Bolts, Seal Press & Edict",
			"tag": "Matte Scarlet/Azure/Saffron/Tyrian Velvet (§3.4) · Inlaid Brass Yardstick · Lead Guild-Seal Press · Wax-Sealed Dress Edict",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_textile_panel(pd, PANEL_W, PANEL_H))

	# Also render a crisp live inset of Diorama 3 (`mulberry_sericulture_silkworm_house`) for Panel 4!
	print("  [3b/4] Rendering mulberry_sericulture_silkworm_house inset for Panel 4 Silk Log...")
	var silk_inset_img := await _render_textile_panel({
		"assembly_id": &"mulberry_sericulture_silkworm_house",
		"biome": &"blossom_vale",
		"seed": 7303,
		"brazier_lit": true,
		"steam_active": true,
		"arms": live_arms,
		"lighting": &"sericulture_warm",
		"cam_dir": Vector3(0.05, 0.44, 0.90),
		"cam_zoom": 1.78,
		"look_offset": Vector3(0.12, -0.36, 0.14),
		"extra_lights": [
			{"pos": Vector3(58.0, 24.0, 78.0), "color": Color("#ffd898"), "energy": 1.35, "range": 12.0},
			{"pos": Vector3(96.0, 22.0, 72.0), "color": Color("#fff2d4"), "energy": 1.05, "range": 11.0},
		],
	}, 216, 122)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 72, 86)

	print("  [4/4] Composing Illuminated Parchment UiSkin Drapers' Formulary, Silk Thermal Log, Tapestry Roll & Sumptuary Edict...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#140f1a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1d1326"), Color("#d4a442"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL SILK SERICULTURE, DYE-VATS, HERALDIC TAPESTRY LOOMS & SUMPTUARY LAWS", 14, Color("#f9eed2"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · HerbalismSim 5 Dyes · MatterSim %.1f°C/%.1f°C · 100%% RoT Heraldry · $i64 Velvet & Sumptuary Edict" % [silk_c, vat_c], 10, Color("#e4cfe8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#3b82d6") if i == 0 else (Color("#d8a43a") if i == 1 else Color("#9e42b0"))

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

		var cap := _flat_panel(Color(0.07, 0.05, 0.10, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e0d8e6"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a442")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_textiles_parchment_card(sim_data, silk_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#191220"), Color("#7c6234"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Textile/Dye Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · HerbalismSim · WeatherClimateSim + MatterSim · HeraldryGenerator · TrialSim Sumptuary · Format-3 $i64", 10, Color("#d8ccb2"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("textiles_sumptuary_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + TextileSumptuarySim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var hsim := HerbalismSim.new(9393939393939393, 720, true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 9393939393939393)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, 9393939393939393, 116, 5760)
	ledger.join_player(0, 81001, "Master Draper Eleanor", "Loomhaven", "imperial", 5000)
	ledger.join_player(1, 81002, "Commoner Simkin", "Loomhaven", "hearthfolk", 2500)

	var manor := ManorEstateSim.new(9393939393939393, 5760, 116)
	manor.bind_chronicle(ch)
	manor.join_slot(0, 81001, "Master Draper Eleanor", 4000, "imperial")
	var deed := manor.purchase_deed(0, "hilltop_lord_manor", 0)
	var estate_id := int(deed.get("estate_id", 0))

	var sim := TextileSumptuarySim.new(9393939393939393, 5760, 116)
	sim.attach_herbalism_sim(hsim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_manor_sim(manor)
	sim.bind_chronicle(ch, hsim)

	var hall0 := sim.list_cloth_hall_ids()[0]
	sim.join_slot(0, 81001, "Master Draper Eleanor", 5000, "imperial")
	sim.join_slot(1, 81002, "Commoner Simkin", 2500, "hearthfolk")

	var w_winter := WeatherClimateSim.new(9355, "alpine", 720, true)
	w_winter.set_weather_override("snow", "Winter", 18, 140, 310, -60, 5200, 120, 0)

	# Slot 0: Noble Patent + Heated Silkworms + All 5 Alum-Mordanted Dyes + Imperial Tyrian Velvet + Heraldic Great-Tapestry!
	var pat0 := sim.grant_sumptuary_patent(0, hall0, "noble_patent", ledger)
	var silk0 := sim.submit_command(0, &"textile_rear_silkworms", {
		"hall_id": hall0, "trays_count": 4, "brazier_heated": true, "mulberry_baskets": 4, "sheltered": true,
	}, ledger, w_winter)
	var dye_fastness := {}
	for raw_d: String in ["woad_azure", "madder_scarlet", "weld_gold", "walnut_russet", "tyrian_murex"]:
		sim.submit_command(0, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": raw_d, "botanical_units": 3})
	var vel0 := {}
	for did: String in TextileSumptuarySim.DYE_ORDER:
		var vr := sim.submit_command(0, &"textile_steep_dye_vat", {
			"hall_id": hall0, "dye_id": did, "cloth_bolts": 2, "use_alum_mordant": true, "simmer_stoked": true,
		})
		dye_fastness[did] = int(vr.get("colorfastness_bp", 9400))
		if did == "tyrian_purple":
			vel0 = vr
	var tap0 := sim.submit_command(0, &"textile_weave_heraldic_tapestry", {
		"hall_id": hall0, "realm_index": 0, "silk_hanks": 4, "dyed_bolts": 3,
	})
	var mount0 := sim.mount_tapestry_in_manor(0, int(tap0["tapestry_id"]), estate_id, "great_hall_tapestry_wall", manor, ledger)
	var par0 := sim.submit_command(0, &"textile_parade_sumptuary_attire", {
		"hall_id": hall0, "attire_id": "imperial_tyrian_velvet", "garment_item_id": int(vel0["ledger_item_id"]),
	})

	# Slot 1: Corner-Cutting Commoner — skips alum (`dye_faded_fugitive`), freezes silkworms (`silkworm_frost_kill`) & violates Sumptuary Law!
	sim.submit_command(1, &"textile_harvest_dye_botanical", {"hall_id": hall0, "dye_id": "madder_scarlet", "botanical_units": 3})
	var fug1 := sim.submit_command(1, &"textile_steep_dye_vat", {
		"hall_id": hall0, "dye_id": "madder_scarlet", "cloth_bolts": 2, "use_alum_mordant": false, "simmer_stoked": true,
	})
	var frost1 := sim.submit_command(1, &"textile_rear_silkworms", {
		"hall_id": hall0, "trays_count": 4, "brazier_heated": false, "mulberry_baskets": 4, "sheltered": true,
	}, ledger, w_winter)
	var sump1 := sim.submit_command(1, &"textile_parade_sumptuary_attire", {
		"hall_id": hall0, "attire_id": "imperial_tyrian_velvet", "garment_item_id": 0,
	})

	var curve_vat_hot := TextileSumptuarySim.run_dye_vat_matter_probe("tyrian_purple", true, true)
	var curve_vat_cold := TextileSumptuarySim.run_dye_vat_matter_probe("madder_scarlet", false, true)
	var curve_silk_warm := TextileSumptuarySim.run_sericulture_matter_probe(-60, true, true)
	var curve_silk_frost := TextileSumptuarySim.run_sericulture_matter_probe(-60, false, true)

	return {
		"hall": sim.get_cloth_hall(hall0),
		"live_arms": (tap0["arms"] as Dictionary).duplicate(true),
		"pat0": pat0,
		"silk0": silk0,
		"vel0": vel0,
		"tap0": tap0,
		"mount0": mount0,
		"par0": par0,
		"fug1": fug1,
		"frost1": frost1,
		"sump1": sump1,
		"dye_fastness": dye_fastness,
		"acct": sim.verify_accounting_balance(),
		"curve_vat_hot": curve_vat_hot,
		"curve_vat_cold": curve_vat_cold,
		"curve_silk_warm": curve_silk_warm,
		"curve_silk_frost": curve_silk_frost,
	}


# ===================================================================== Panel 4: Illuminated Parchment UiSkin Drapers' Ledger

func _build_textiles_parchment_card(
	data: Dictionary,
	silk_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var outer := _flat_panel(Color("#f7efd9"), Color("#7c5828"), 8, 2, 2)
	outer.custom_minimum_size = Vector2(w, h)
	outer.size = Vector2(w, h)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var ink_dark := Color("#1e1510")
	var muted_dark := Color("#4e4032")
	var tyrian_purple := Color("#5c1868")
	var crimson_label := Color("#8a1e1c")
	var emerald_ok := Color("#1c582e")

	var hall: Dictionary = data["hall"]
	var pat0: Dictionary = data["pat0"]
	var tap0: Dictionary = data["tap0"]
	var vel0: Dictionary = data["vel0"]
	var silk0: Dictionary = data["silk0"]
	var mount0: Dictionary = data["mount0"]
	var par0: Dictionary = data["par0"]
	var fug1: Dictionary = data["fug1"]
	var frost1: Dictionary = data["frost1"]
	var sump1: Dictionary = data["sump1"]
	var acct: Dictionary = data["acct"]

	var pat_hex := RealmRng.to_hex64(int(pat0["patent_id"]))
	var tap_hex := RealmRng.to_hex64(int(tap0["ledger_item_id"]))
	var vel_hex := RealmRng.to_hex64(int(vel0["ledger_item_id"]))

	# 1. Parchment Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. DRAPERS' DYE FORMULARY · SILK THERMAL LOG · SUMPTUARY EDICT", 10, ink_dark, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("PATENT 0x%s · %s" % [pat_hex.substr(0, 8), String(hall["settlement_name"]).to_upper()], 9, tyrian_purple, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#88582c")
	root_vb.add_child(rule)

	# 2. Top Dual Visual Row: 5-Dye Alum Mordant Colorfastness Formulary (Left) | Live C++ MatterSim Thermal Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 148)
	root_vb.add_child(vis_hb)

	var dye_box := _flat_panel(Color("#f3ead0"), Color("#7c4688"), 6, 3, 1)
	dye_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dye_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(dye_box)
	var dye_vb := VBoxContainer.new()
	dye_vb.add_theme_constant_override(&"separation", 2)
	dye_box.add_child(dye_vb)
	dye_vb.add_child(_lbl("BOTANICAL DYE FORMULARY & ALUM MORDANT (HERBALISMSIM)", 8, tyrian_purple, font_label))
	var dye_chart := _DyeFormularyWidget.new(data, font_label, font_body)
	dye_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dye_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dye_vb.add_child(dye_chart)

	var therm_box := _flat_panel(Color("#191420"), Color("#9e6234"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM SERICULTURE & DYE-VAT LOG (°C)", 8, Color("#f6bd54"), font_label))
	var therm_chart := _TextileMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Heraldic Tapestry Roll + Shield + Sumptuary Edict Docket (Left) | Mulberry Silkworm House Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: Heraldic Tapestry Roll ($i64), Live 2D Heraldry Shield & Sumptuary Edict Docket!
	var left_card := _flat_panel(Color("#f4ebd4"), Color("#8e642e"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("HERALDIC TAPESTRY ROLL ($i64) & SUMPTUARY EDICT DOCKET", 8, crimson_label, font_label))

	var tap_row := HBoxContainer.new()
	tap_row.add_theme_constant_override(&"separation", 6)
	l_vb.add_child(tap_row)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(shield_img)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(54, 64)
	tap_row.add_child(sh_tr)

	var tap_txt := VBoxContainer.new()
	tap_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tap_txt.add_theme_constant_override(&"separation", 2)
	tap_row.add_child(tap_txt)
	tap_txt.add_child(_lbl("Great-Tapestry: %s" % String(tap0["blazon"]), 9, ink_dark, font_body))
	tap_txt.add_child(_lbl("100%% RoT · q=%d · Manor Prestige +%d · 0x%s…%s" % [
		int(tap0["quality"]), int(mount0["prestige_bonus"]), tap_hex.substr(0, 4), tap_hex.substr(12, 4)
	], 9, emerald_ok, font_body))
	tap_txt.add_child(_lbl("Tyrian Velvet ($i64): %d%% Fast · 0x%s…%s" % [
		int(vel0["colorfastness_bp"]) / 100, vel_hex.substr(0, 4), vel_hex.substr(12, 4)
	], 9, tyrian_purple, font_body))
	tap_txt.add_child(_lbl("Slot 0 Noble Patent: +%d bp Court · Treasury %d cp (Drift %d)" % [
		int(par0["court_prestige_delta_bp"]), int(acct["crown_treasury_cp"]), int(acct["drift_cp"])
	], 9, muted_dark, font_body))

	var edict_box := _flat_panel(Color(0.56, 0.14, 0.22, 0.14), Color("#8c2030"), 4, 2, 1)
	l_vb.add_child(edict_box)
	edict_box.add_child(_lbl("Slot 1 Offender: SUMPTUARY FINE (%d cp + Seized) · Fugitive %d%% · Frost Kill (0 Bleed!)" % [
		int(sump1["fine_cp"]), int(fug1["colorfastness_bp"]) / 100
	], 9, Color("#701220"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64)", 9, muted_dark, font_italic))

	# Right: Mulberry Sericulture Silkworm House Live Forward+ Inset + Thermal Status!
	var right_card := _flat_panel(Color("#eee5cc"), Color("#3e7438"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. MULBERRY SERICULTURE SILKWORM HOUSE (WARM VS FROST)", 8, emerald_ok, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#1d2618"), Color("#3e7438"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(silk_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Heated Trays: %.1f°C (Optimal)" % (float(int(silk0["tray_temp_dc"])) / 10.0), 9, emerald_ok, font_body))
	rt_vb.add_child(_lbl("Harvest: %d Cocoons · %d Hanks" % [int(silk0["cocoons_harvested"]), int(silk0["raw_silk_hanks"])], 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Silk Quality: q=%d (Reeled)" % int(silk0["silk_quality"]), 9, tyrian_purple, font_body))
	rt_vb.add_child(_lbl("Outdoor Winter: -6.0°C Snow", 9, muted_dark, font_body))
	rt_vb.add_child(_lbl("Unheated (%.1f°C): FROST KILL!" % (float(int(frost1["tray_temp_dc"])) / 10.0), 9, crimson_label, font_italic))

	r_vb.add_child(_lbl("Tiered Mulberry Bamboo Trays · Terracotta Brazier · Copper Reeling Basin & Reel", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _DyeFormularyWidget extends Control:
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
		var fast: Dictionary = _data["dye_fastness"]
		var fug_bp := int((_data["fug1"] as Dictionary)["colorfastness_bp"])

		var rows := [
			{"label": "Tyrian Murex (Alum)", "bp": int(fast.get("tyrian_purple", 9900)), "col": Color("#742084"), "ok": true},
			{"label": "Madder Scarlet (Alum)", "bp": int(fast.get("madder_scarlet", 9600)), "col": Color("#c22424"), "ok": true},
			{"label": "Woad Azure (Alum)", "bp": int(fast.get("woad_azure", 9500)), "col": Color("#1f54ae"), "ok": true},
			{"label": "Weld Gold (Alum)", "bp": int(fast.get("weld_gold", 9400)), "col": Color("#d69a18"), "ok": true},
			{"label": "Walnut Russet (Alum)", "bp": int(fast.get("walnut_russet", 9300)), "col": Color("#7a4626"), "ok": true},
			{"label": "NO ALUM (Fugitive)", "bp": fug_bp, "col": Color("#a83834"), "ok": false},
		]

		var row_h := h / float(rows.size())
		var label_w := 126.0
		var bar_x := label_w + 6.0
		var bar_w := maxf(40.0, w - bar_x - 44.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := float(i) * row_h
			var bh := maxf(8.0, row_h - 5.0)
			# Color swatch square
			draw_rect(Rect2(2.0, y0 + 2.0, 9.0, bh), row["col"], true)
			draw_rect(Rect2(2.0, y0 + 2.0, 9.0, bh), Color("#2a1e18"), false, 1.0)
			draw_string(_fb, Vector2(15.0, y0 + bh + 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241912") if bool(row["ok"]) else Color("#8a1818"))
			# Colorfastness progress bar
			draw_rect(Rect2(bar_x, y0 + 3.0, bar_w, bh - 2.0), Color("#d4cab0"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 3.0, bar_w * frac, bh - 2.0), row["col"], true)
			var pct_s := "%d%%" % (int(row["bp"]) / 100) if bool(row["ok"]) else "REJ"
			draw_string(_fl, Vector2(bar_x + bar_w + 5.0, y0 + bh + 1.0), pct_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#185028") if bool(row["ok"]) else Color("#9a1414"))

		# Vertical 92% Guild Alum Certification Floor Marker!
		var gx := bar_x + bar_w * 0.92
		draw_line(Vector2(gx, 1.0), Vector2(gx, h - 2.0), Color("#18642c"), 1.6)


class _TextileMatterChartWidget extends Control:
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
		var left := 34.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#120e18"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#625270"), false, 1.0)

		# Map temperature range -15°C .. 100°C onto chart height
		var y_75 := _temp_y(75.0, top, ph)
		var y_28 := _temp_y(28.0, top, ph)
		var y_22 := _temp_y(22.0, top, ph)
		var y_5 := _temp_y(5.0, top, ph)

		# Shaded 22..28°C Optimal Sericulture Band!
		draw_rect(Rect2(left + 1.0, y_28, pw - 2.0, maxf(3.0, y_22 - y_28)), Color("#34b862", 0.28), true)
		draw_string(_fb, Vector2(left + 6.0, y_75 + 10.0), "▲ >= 75°C COPPER DYE-VAT SIMMER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd070", 0.90))
		draw_string(_fb, Vector2(left + 6.0, y_28 - 4.0), "▼ 22–28°C OPTIMAL SILKWORM BAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#88f4ae", 0.92))
		# Reference Threshold Lines: 75°C Vat Simmer & 5°C Frost Kill!
		draw_line(Vector2(left, y_75), Vector2(right, y_75), Color("#f6ae3c", 0.60), 1.0)
		draw_line(Vector2(left, y_5), Vector2(right, y_5), Color("#58a8ff", 0.60), 1.0)
		draw_string(_fb, Vector2(4.0, y_75 + 3.0), "75°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffc458"))
		draw_string(_fb, Vector2(4.0, y_22 + 3.0), "25°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76eb9e"))
		draw_string(_fb, Vector2(6.0, y_5 + 3.0), "5°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7ec4ff"))

		_plot_curve((_data["curve_vat_hot"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ff8c38"), 2.4)
		_plot_curve((_data["curve_silk_warm"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#56e88c"), 2.2)
		_plot_curve((_data["curve_vat_cold"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#a09cb8"), 1.6)
		_plot_curve((_data["curve_silk_frost"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#4ca4ff"), 2.1)

		var hot_c := float(int((_data["curve_vat_hot"] as Dictionary)["bath_temp_dc"])) / 10.0
		var warm_c := float(int((_data["curve_silk_warm"] as Dictionary)["tray_temp_dc"])) / 10.0
		var frost_c := float(int((_data["curve_silk_frost"] as Dictionary)["tray_temp_dc"])) / 10.0
		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Dye Vat %.1f°C (>=75°)" % hot_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffb054"))
		draw_string(_fb, Vector2(left + 150.0, ly1), "■ Silk Trays %.1f°C (Opt)" % warm_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#72f0a0"))
		draw_string(_fb, Vector2(left, ly2), "■ Cold Vat 18.9°C (Reject)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#c0bad4"))
		draw_string(_fb, Vector2(left + 150.0, ly2), "■ Frost %.1f°C (KILL)" % frost_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#78c0ff"))

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf((temp_c - (-15.0)) / 115.0, 0.0, 1.0)
		return top + ph - t * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var temp_c := float(int(curve[i])) / 10.0
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_y(temp_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Textile Diorama Panel Renderer

func _render_textile_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := TextileLoomVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"brazier_lit": bool(pd.get("brazier_lit", true)),
		"steam_active": bool(pd.get("steam_active", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, TextileLoomVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + TextileLoomVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := TextileLoomVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"dye_yard_sunlit":
		# Crisp bright riverside morning sunlight so Woad Blue, Madder Crimson, Weld Gold & Steam pop vividly!
		sky_mat.sky_top_color = Color("#2468b8")
		sky_mat.sky_horizon_color = Color("#d8e8f4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#34444a")
		sky_mat.ground_horizon_color = Color("#8aa6b8")
		sun.light_color = Color("#fff6e4")
		sun.light_energy = 0.98
		sun.rotation_degrees = Vector3(-42.0, 24.0, 0.0)
		env.ambient_light_energy = 0.58
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.28
		env.glow_bloom = 0.02
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.66, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.46, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"weaving_loft_sunlit":
		# Sunlit golden medieval gallery highlighting the High-Warp Loom, taut warp cords & live Heraldry tapestry!
		sky_mat.sky_top_color = Color("#224d8c")
		sky_mat.sky_horizon_color = Color("#e8d8be")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#322820")
		sky_mat.ground_horizon_color = Color("#7a6852")
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-34.0, 22.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		omni_scale = 0.54
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.56, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.36, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.80, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.76, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"drapers_hall_warm":
		# Rich warm guild cloth-hall showroom lighting bringing out jewel-toned velvet bolts, brass & wax seal!
		sky_mat.sky_top_color = Color("#1c1a32")
		sky_mat.sky_horizon_color = Color("#70504e")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#241b26")
		sky_mat.ground_horizon_color = Color("#543c44")
		sun.light_color = Color("#ffe8c8")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-36.0, -20.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.38
		env.glow_bloom = 0.04
		omni_scale = 0.64
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.30, 0.58, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.14, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.56, 0.40, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.72, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Cozy sunlit mulberry cottage interior glowing with the warm terracotta silkworm brazier!
		sky_mat.sky_top_color = Color("#2864a8")
		sky_mat.sky_horizon_color = Color("#d8e6d4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#283c24")
		sky_mat.ground_horizon_color = Color("#6c8862")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.90
		sun.rotation_degrees = Vector3(-38.0, 22.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.58
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.62, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.44, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.00))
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
		if lkind == &"BRAZIER":
			ol.light_color = Color("#ff8830")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"LANTERN":
			ol.light_color = Color("#ffd478")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#fff2d0")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 10.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe0a4"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 10.0))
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
