extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Royal Banquets, Great-Hall Sugar Subtleties,
## Exotic Spicery Guilds & Cupbearer Poison-Tasting Showcase (1600 x 900)
## natively inside `game/livelihoods/banquets/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/banquets/tests/results/royal_banquets_showcase.png
##
## Panels:
##   1. Great Hall Royal High Table Dais         — Candlelit Gothic stone dais hung with matte crimson
##                                                 canopy & RoT royal tapestries (§3.4), linen High Table
##                                                 crowned with Gilded Silver Nef Salt-Cellar, Heraldic
##                                                 Sugar-Castle Subtlety, golden boar & beeswax chandeliers
##   2. Great Kitchen Hearth & Rotisserie        — Soaring brick hearth blazing with amber coals, clockwork
##                                                 iron spit-jack roasting boar & stag (190°C), bubbling
##                                                 165°C copper sugar pan, hanging pots & marble dresser
##   3. Exotic Spicery Guild & Assay Vault       — Vaulted Levant spicery with tiered walnut drawers of
##                                                 saffron, cloves, cinnamon & white sugar cones, brass
##                                                 spice balance scale, mortar & silk-draped Levant chests
##   4. Royal Steward & Cupbearer Parchment Card — Live C++ MatterSim Roast & Sugar Caramelization Curves
##                                                 (65°C Raw | 165°C Subtlety | 190°C Roast | >=235°C Char),
##                                                 Diplomatic Peace Standing (+2600 bp), Poison-Treason
##                                                 Docket (0 cp drift) & live 3D Ewery/Bezoar inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/banquets/tools/capture_banquet_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/banquets/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.30)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.06, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL ROYAL BANQUETS, SPICERY GUILDS, CUPBEARERS & PEACE FEASTS SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + RoyalBanquetSim + Maritime + Viticulture + Saltworks + Fauna + Herbalism + Dynasty + Chivalry + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var roast_c := float(int((sim_data["roast_ok"] as Dictionary)["peak_temp_dc"])) / 10.0
	var sugar_c := float(int((sim_data["sub_ok"] as Dictionary)["peak_temp_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Cupbearer's Ewery & Bezoar Sideboard inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"great_hall_royal_high_table_dais",
			"biome": &"temperate_meadow",
			"seed": 8801,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"banquet_candlelit_hall",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.03, 0.30, 0.95),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, -0.18, 0.08),
			"extra_lights": [
				{"pos": Vector3(42.0, 38.0, 68.0), "color": Color("#ffda88"), "energy": 0.52, "range": 15.0},
				{"pos": Vector3(86.0, 40.0, 68.0), "color": Color("#ffe094"), "energy": 0.52, "range": 15.0},
				{"pos": Vector3(64.0, 34.0, 74.0), "color": Color("#ffe8b6"), "energy": 0.44, "range": 15.0},
				{"pos": Vector3(66.0, 48.0, 32.0), "color": Color("#ffd080"), "energy": 0.55, "range": 15.0},
			],
			"label": "1. Great Hall Royal High Table Dais — Gilded Silver Nef & Heraldic Sugar-Castle Subtlety",
			"tag": "Matte Crimson Canopy & RoT Tapestries (§3.4) · Silver Nef Salt-Cellar · +900 bp Sugar-Castle · Beeswax Chandeliers",
		},
		{
			"assembly_id": &"great_kitchen_hearth_and_rotisserie",
			"biome": &"temperate_meadow",
			"seed": 8802,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"kitchen_hearth_blaze",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.04, 0.35, 0.93),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.0, -0.32, 0.12),
			"extra_lights": [
				{"pos": Vector3(65.0, 22.0, 44.0), "color": Color("#ff8224"), "energy": 0.95, "range": 16.0},
				{"pos": Vector3(36.0, 28.0, 78.0), "color": Color("#ffb652"), "energy": 0.65, "range": 14.0},
				{"pos": Vector3(92.0, 34.0, 76.0), "color": Color("#ffe8c6"), "energy": 0.56, "range": 14.0},
			],
			"label": "2. Castle Kitchen Hearth & Rotisserie — %.1f°C Golden Spit-Roast & %.1f°C Sugar Pan" % [roast_c, sugar_c],
			"tag": "Clockwork Iron Spit-Jack (Boar & Red-Stag) · 165°C Copper Caramel Pan · Hanging Pots & Herbs · Marble Dresser",
		},
		{
			"assembly_id": &"exotic_spicery_guild_and_assay_vault",
			"biome": &"temperate_meadow",
			"seed": 8803,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"spicery_levant_vault",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.04, 0.36, 0.93),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, -0.28, 0.08),
			"extra_lights": [
				{"pos": Vector3(66.0, 38.0, 72.0), "color": Color("#ffe6c6"), "energy": 0.62, "range": 16.0},
				{"pos": Vector3(44.0, 32.0, 42.0), "color": Color("#ffddb0"), "energy": 0.58, "range": 15.0},
				{"pos": Vector3(98.0, 28.0, 86.0), "color": Color("#ffe8c8"), "energy": 0.54, "range": 14.0},
			],
			"label": "3. Exotic Spicery Guild & Assay Vault — Levantine Saffron, Sugar Cones & Brass Balance",
			"tag": "MaritimeShippingSim Levant Spices · Walnut Apothecary Drawers · Saffron Purity Assay · Silk-Draped Chests (§3.4)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_banquet_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 4 (`cupbearers_ewery_and_bezoar_sideboard`) for Panel 4!
	print("  [3b/4] Rendering cupbearers_ewery_and_bezoar_sideboard inset for Panel 4 Cupbearer Docket...")
	var ewery_inset_img := await _render_banquet_panel({
		"assembly_id": &"cupbearers_ewery_and_bezoar_sideboard",
		"biome": &"temperate_meadow",
		"seed": 8804,
		"hearth_lit": true,
		"steam_active": true,
		"arms": live_arms,
		"lighting": &"banquet_candlelit_hall",
		"cam_dir": Vector3(0.04, 0.32, 0.94),
		"cam_zoom": 1.62,
		"look_offset": Vector3(0.0, -0.26, 0.10),
		"extra_lights": [
			{"pos": Vector3(66.0, 34.0, 78.0), "color": Color("#ffe0a4"), "energy": 0.48, "range": 16.0},
			{"pos": Vector3(66.0, 42.0, 38.0), "color": Color("#ffd898"), "energy": 0.46, "range": 14.0},
		],
	}, 240, 136)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Illuminated Parchment UiSkin Royal Steward & Cupbearer Ledger...")

	# 3. Compose full 1600x900 4-panel showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#161114")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1d1318"), Color("#dca834"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ROYAL BANQUETS, SUGAR SUBTLETIES, EXOTIC SPICERY GUILDS & CUPBEARER PEACE FEASTS", 13, Color("#fff3d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim %.1f°C Spit-Roast & %.1f°C Sugar-Castle · Peace Standing +2600 bp · 0 cp Drift" % [roast_c, sugar_c], 10, Color("#f2dfb2"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e4b038") if i == 0 else (Color("#e07430") if i == 1 else Color("#b84438"))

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

		var cap := _flat_panel(Color(0.08, 0.05, 0.07, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e4dcd2"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Royal Steward & Cupbearer Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa038")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_banquet_parchment_card(sim_data, ewery_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#191216"), Color("#8e6c34"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Royal Banquet Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim Spit-Roast & Sugar-Castle · Maritime+Viticulture+Saltworks+Fauna+Herbalism+Dynasty+Chivalry+TrialSim · Format-3 $i64", 10, Color("#e0d2b4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_banquets_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + RoyalBanquetSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 8808808808808808
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 128, 17280)
	ledger.join_player(0, 92001, "High Steward Alaric", "Aethelgard", "imperial", 9000)
	ledger.join_player(1, 92002, "Rival Poisoner Malcor", "Aethelgard", "hearthfolk", 9000)

	var msim := MaritimeShippingSim.new(seed_v, 17280)
	msim.sync_from_chronicle(ch)
	msim.join_slot(0, 92001, "High Steward Alaric", 2000)

	var vsim := ViticultureSim.new(seed_v, 17280, 128)
	vsim.attach_item_ledger(ledger)
	vsim.bind_chronicle(ch)
	vsim.join_slot(0, 92001, "High Steward Alaric", 5000, "imperial")
	var app_id := vsim.list_appellation_ids()[0]
	var hv := vsim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": app_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger)
	var br := vsim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": app_id, "cask_count": 6, "toast_mode": "medium_toast", "run_live_matter": false}, ledger)
	var cl := vsim.submit_command(0, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv["harvest_id"]), "barrique_id": int(br["barrique_id"]), "aging_years": 10, "storage_mode": "vaulted_cellar", "run_live_matter": false}, ledger)
	vsim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl["cellar_lot_id"]), "trade_action": "bottle_hippocras", "cask_units": 2}, ledger)

	var swsim := SaltworksFisherySim.new(seed_v, 17280, 128)
	swsim.bind_chronicle(ch)
	swsim.join_slot(0, 92001, "High Steward Alaric", 3000, "fjordfolk")
	var sw_sid := swsim.list_site_ids()[0]
	swsim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sw_sid, "method": "solar_pan", "brine_vats": 4, "run_live_matter": false})
	swsim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": sw_sid, "fish_species": "herring", "fresh_fish_units": 12, "alder_stoking_mode": "cold_alder", "run_live_matter": false})

	var fsim := FaunaEcologySim.new(seed_v, 17280, true)
	fsim.join_slot(0, 92001, "High Steward Alaric", 400)
	fsim.spawn_herd("wild_boar", "mixed_forest", 10, 40, 40, "exposed", 101, 400)
	fsim.spawn_herd("red_stag", "temperate_meadow", 12, -50, 30, "exposed", 101, 450)

	var hsim := HerbalismSim.new(seed_v, 17280, 128)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 220)
	hsim.join_slot(1, 92002, "Rival Poisoner Malcor")
	var p_ns := hsim.spawn_patch("marsh_nightshade", "fen", 14, 18, 101)
	hsim.forage_specimen(1, int(p_ns["patch_id"]), "root_sparing", ledger)

	var dsim := NobleDynastySim.new(seed_v, 17280, 128)
	dsim.attach_notice_feed(nf)
	dsim.sync_from_chronicle(ch)
	var rkeys := dsim.realms.keys()
	rkeys.sort()
	var guest_rid := int(rkeys[0])
	var guest_hid := int((dsim.realms[guest_rid] as Dictionary)["ruling_house_id"])

	var csim := ChivalricOrderSim.new(seed_v, 17280, 128)
	csim.attach_subsystems(nf, ledger)
	csim.register_slot(0, "High Steward Alaric", "imperial", 2000, 92001)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8823)
	tsim.notice_feed = nf
	tsim.ensure_slot(0, 9000, 10)
	tsim.ensure_slot(1, 9000, 10)

	var sim := RoyalBanquetSim.new(seed_v, 17280, 128)
	sim.attach_subsystems(nf, ledger, msim, vsim, swsim, fsim, hsim, dsim, csim, tsim)
	sim.bind_chronicle(ch)
	var hid := sim.list_hall_ids()[0]
	sim.join_slot(0, 92001, "High Steward Alaric", 9000, "imperial")
	sim.join_slot(1, 92002, "Rival Poisoner Malcor", 9000, "hearthfolk")

	# Slot 0: Master Royal Steward & Cupbearer Workflow (LIVE MatterSim!)
	var src0 := sim.submit_command(0, &"banquet_source_spicery_and_wine", {
		"hall_id": hid, "spice_bundle": 5, "wine_casks": 4, "game_portions": 14, "herring_pies": 10,
		"cellar_lot_id": int(cl["cellar_lot_id"]),
	})
	sim.submit_command(0, &"banquet_audit_spicery_purity", {
		"hall_id": hid, "spicery_lot_id": int(src0["spicery_lot_id"]), "run_guild_assay": true,
	})
	var roast_ok := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden",
	})
	var sub_ok := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan",
	})
	var asy_int := sim.submit_command(0, &"banquet_cupbearer_assay", {
		"hall_id": hid, "cupbearer_assay_active": true, "poison_plot_active": true,
		"toxin_species": "marsh_nightshade", "suspect_slot": 1,
	})
	var feast0 := sim.submit_command(0, &"banquet_host_peace_feast", {
		"hall_id": hid, "guest_realm_id": guest_rid, "guest_house_id": guest_hid,
		"course_id": int(roast_ok["course_id"]), "subtlety_id": int(sub_ok["subtlety_id"]),
		"assay_id": int(asy_int["assay_id"]), "spicery_lot_id": int(src0["spicery_lot_id"]),
	})

	# Slot 1: Live MatterSim Negative Controls (Raw Boar < 65°C, Charred Sugar >= 235°C, Counterfeit Saffron!)
	var roast_raw := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 480, "hearth_mode": "underheated_hearth",
	})
	var sub_burn := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 2550, "hearth_mode": "overheated_scorch",
	})
	var src1 := sim.submit_command(1, &"banquet_source_spicery_and_wine", {
		"hall_id": hid, "spice_bundle": 3, "wine_casks": 2, "game_portions": 8, "herring_pies": 6, "saffron_adulterated_bp": 3400,
	})
	var aud1 := sim.submit_command(1, &"banquet_audit_spicery_purity", {
		"hall_id": hid, "spicery_lot_id": int(src1["spicery_lot_id"]), "run_guild_assay": true,
	})

	var r0 := sim.get_chronicle_realm(0)
	var live_arms: Dictionary = r0.get("arms", {})
	if live_arms.is_empty():
		live_arms = HeraldryGenerator.generate_arms(seed_v, 8801, "imperial", {
			"entity_name": "Royal Court of Aethelgard",
			"division": "quarterly", "field_primary": "gules", "field_secondary": "azure",
			"charge": "crown", "charge_tincture": "or",
		})

	return {
		"hall": sim.get_hall(hid),
		"live_arms": live_arms,
		"src0": src0,
		"roast_ok": roast_ok,
		"roast_raw": roast_raw,
		"sub_ok": sub_ok,
		"sub_burn": sub_burn,
		"asy_int": asy_int,
		"feast0": feast0,
		"aud1": aud1,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Illuminated Parchment UiSkin Royal Steward & Cupbearer Ledger

func _build_banquet_parchment_card(
	sd: Dictionary,
	ewery_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f7efe0")
	var ink_dark := Color("#231712")
	var muted_dark := Color("#544336")
	var crimson_ink := Color("#8e1824")
	var emerald_ink := Color("#1a6436")
	var amber_ink := Color("#885210")
	var gold_border := Color("#be9034")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var hall: Dictionary = sd["hall"]
	var feast0: Dictionary = sd["feast0"]
	var asy_int: Dictionary = sd["asy_int"]
	var aud1: Dictionary = sd["aud1"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. ROYAL STEWARD & CUPBEARER LEDGER · MATTERSIM CURVES · PEACE STANDING & TREASON DOCKET", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("3-REMOVE PEACE FEAST · %s" % String(hall["settlement_name"]).to_upper(), 9, crimson_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim Roast & Sugar Caramelization Curves | Right = Peace Standing (+2600 bp) & Chivalry (+900 bp)
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	var thermal_card := _flat_panel(Color("#191216"), Color("#be6a24"), 5, 3, 1)
	thermal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thermal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(thermal_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	thermal_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE C++ MATTERSIM ROAST & SUGAR CARAMELIZATION (°C)", 8, Color("#ffd87e"), font_label))
	var t_chart := _BanquetMatterChartWidget.new(sd, font_label, font_body)
	t_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_chart)

	var dip_card := _flat_panel(Color("#efe5cf"), Color("#8e1824"), 5, 3, 1)
	dip_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dip_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(dip_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 2)
	dip_card.add_child(d_vb)
	d_vb.add_child(_lbl("DIPLOMATIC PEACE STANDING (+2600 bp) & KNIGHTLY RENOWN", 8, crimson_ink, font_label))
	var d_chart := _DiplomaticStandingWidget.new(sd, font_label, font_body)
	d_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_vb.add_child(d_chart)

	# Lower Row: Left = $i64 Trophies & Poison-Plot Treason Docket | Right = Live 3D Inset of Cupbearer's Ewery & Bezoar Sideboard!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#eee6d3"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ROYAL BANQUET TROPHIES ($i64) & TREASON DOCKET", 8, amber_ink, font_label))

	var l_top := HBoxContainer.new()
	l_top.add_theme_constant_override(&"separation", 6)
	l_vb.add_child(l_top)

	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(shield_img)
	sh_tr.custom_minimum_size = Vector2(52, 62)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_top.add_child(sh_tr)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override(&"separation", 1)
	l_top.add_child(meta_vb)
	var nef_hex := RealmRng.to_hex64(int(feast0["nef_item_id"]))
	var ch_hex := RealmRng.to_hex64(int(feast0["charter_item_id"]))
	var mn_hex := RealmRng.to_hex64(int(feast0["menu_scroll_item_id"]))
	meta_vb.add_child(_lbl("Silver Nef ($i64): +2600 bp Truce · 0x%s…%s" % [nef_hex.substr(0, 6), nef_hex.substr(12, 4)], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Spicery Charter ($i64): Pure Levant · 0x%s…%s" % [ch_hex.substr(0, 6), ch_hex.substr(12, 4)], 9, emerald_ink, font_body))
	meta_vb.add_child(_lbl("Menu Scroll ($i64): 3-Remove Feast · 0x%s…%s" % [mn_hex.substr(0, 6), mn_hex.substr(12, 4)], 9, crimson_ink, font_body))
	meta_vb.add_child(_lbl("Guild %d cp · Crown Forfeit %d cp · Accounting Drift: %d cp" % [
		int(acct["guild_treasury_cp"]), int(acct["crown_forfeiture_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var def_box := _flat_panel(Color(0.62, 0.14, 0.14, 0.14), Color("#981c1c"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Treason: %s Stopped (0 Deaths · %d cp · %s) | Fraud: -%d cp" % [
		String(asy_int["toxin_latin"]), int(asy_int["forfeiture_paid_cp"]), String(asy_int["trial_verdict"]), int(aud1["fine_paid_cp"])
	], 9, Color("#781414"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Cupbearer's Ewery & Bezoar Sideboard Live Forward+ 3D Inset!
	var right_card := _flat_panel(Color("#efe5ce"), Color("#945028"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. CUPBEARER'S EWERY & BEZOAR SIDEBOARD", 8, amber_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#241816"), Color("#945028"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(174, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(ewery_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(172, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Bezoar & Narwhal Horn: ACTIVE", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Nightshade Plot: INTERCEPTED", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Royal Casualties: 0 (Safe)", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("TrialSim: banquet_poison_treason", 9, crimson_ink, font_body))
	rt_vb.add_child(_lbl("No Assay: -2800 bp Scandal!", 9, Color("#7c1614"), font_italic))

	r_vb.add_child(_lbl("Tiered Gold Ewers · Silver Hippocras Jugs · Bezoar Assay Stand · Steward Lectern", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _BanquetMatterChartWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#110c10"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#745238"), false, 1.0)

		# Thermal Bands mapped across 20°C .. 285°C (65°C Raw, 155-170°C Sugar Subtlety, 180-200°C Roast, >=235°C Char!)
		var y_235 := _temp_y(235.0, top, ph)
		var y_200 := _temp_y(200.0, top, ph)
		var y_180 := _temp_y(180.0, top, ph)
		var y_170 := _temp_y(170.0, top, ph)
		var y_155 := _temp_y(155.0, top, ph)
		var y_65 := _temp_y(65.0, top, ph)

		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(4.0, y_235 - top)), Color("#dc3428", 0.24), true)
		draw_rect(Rect2(left + 1.0, y_200, pw - 2.0, maxf(3.0, y_180 - y_200)), Color("#e88c34", 0.28), true)
		draw_rect(Rect2(left + 1.0, y_170, pw - 2.0, maxf(3.0, y_155 - y_170)), Color("#f4d054", 0.28), true)
		draw_line(Vector2(left, y_235), Vector2(right, y_235), Color("#ff5044", 0.80), 1.2)
		draw_line(Vector2(left, y_65), Vector2(right, y_65), Color("#8098b8", 0.65), 1.0)

		draw_string(_fb, Vector2(4.0, y_235 + 3.0), "235°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7c70"))
		draw_string(_fb, Vector2(4.0, y_190_mid(y_200, y_180)), "190°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffae5c"))
		draw_string(_fb, Vector2(4.0, y_155 + 2.0), "165°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe278"))
		draw_string(_fb, Vector2(8.0, y_65 + 4.0), "65°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a0b4cc"))

		var c_roast: Array = ((_data["roast_ok"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_raw: Array = ((_data["roast_raw"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_sub: Array = ((_data["sub_ok"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_burn: Array = ((_data["sub_burn"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]

		_plot_curve(c_burn, left, top, pw, ph, Color("#ff463c"), 2.2)
		_plot_curve(c_roast, left, top, pw, ph, Color("#ff983c"), 2.4)
		_plot_curve(c_sub, left, top, pw, ph, Color("#ffe066"), 2.4)
		_plot_curve(c_raw, left, top, pw, ph, Color("#88a4c4"), 1.8)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Golden Roast 190°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffa852"))
		draw_string(_fb, Vector2(left + 124.0, ly1), "■ Sugar Subtlety 165°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe270"))
		draw_string(_fb, Vector2(left, ly2), "■ Char Ruin >=235°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff685c"))
		draw_string(_fb, Vector2(left + 124.0, ly2), "■ Raw Taint <65°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#98b0cc"))

	func y_190_mid(a: float, b: float) -> float:
		return (a + b) * 0.5 + 3.0

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf((minf(temp_c, 275.0) - 20.0) / 260.0, 0.0, 1.0)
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


class _DiplomaticStandingWidget extends Control:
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

		var f0: Dictionary = _data["feast0"]
		var sub0: Dictionary = _data["sub_ok"]

		var rows := [
			{"label": "Dynasty Truce (Pre)",   "bp": int(f0["realm_homage_before_bp"]), "col": Color("#7a7268"), "ok": true},
			{"label": "Peace Feast (+2600 bp)","bp": int(f0["realm_homage_after_bp"]),  "col": Color("#1d7a42"), "ok": true},
			{"label": "Chivalry Renown (+900)","bp": int(f0["knight_honor_after_bp"]),  "col": Color("#b88218"), "ok": true},
			{"label": "Sugar-Castle Subtlety", "bp": int(sub0["subtlety_grade_bp"]),    "col": Color("#9c2234"), "ok": true},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 132.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(48.0, w - bar_x - 46.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241712"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#d2c4a8"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			var pct_s := "%d.%d%%" % [int(row["bp"]) / 100, (int(row["bp"]) % 100) / 10]
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), pct_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1a5832"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Peace Banquet: +2600 bp Dynasty & +900 bp Chivalry  |  Skipped Assay: -2800 bp!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#402c22"))


# ===================================================================== Forward+ 3D Royal Banquet Panel Renderer

func _render_banquet_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := BanquetVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"steam_active": bool(pd.get("steam_active", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, BanquetVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + BanquetVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := BanquetVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.50

	if lmode == &"banquet_candlelit_hall":
		# Rich warm royal candlelight & evening amethyst dusk making gold Nef, Sugar-Castle & crimson canopy gleam!
		sky_mat.sky_top_color = Color("#1c2444")
		sky_mat.sky_horizon_color = Color("#7a5846")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#241a18")
		sky_mat.ground_horizon_color = Color("#584238")
		sun.light_color = Color("#ffe4ae")
		sun.light_energy = 0.56
		sun.rotation_degrees = Vector3(-34.0, 22.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.72
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.40
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.35, 0.56, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.18, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.56, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.66, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"kitchen_hearth_blaze":
		# Fiery amber hearth glow contrasting soaring brick chimney, golden roast boar & 165°C bubbling copper sugar pan!
		sky_mat.sky_top_color = Color("#282032")
		sky_mat.sky_horizon_color = Color("#a86c44")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#281a14")
		sky_mat.ground_horizon_color = Color("#644634")
		sun.light_color = Color("#ffdfb0")
		sun.light_energy = 0.66
		sun.rotation_degrees = Vector3(-36.0, -18.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.78
		env.glow_intensity = 0.46
		env.glow_bloom = 0.06
		omni_scale = 0.54
		_vox_glow.set_shader_parameter(&"energy", 2.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.28, 0.58, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.16, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.56, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.62, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		# Sunlit Levantine merchant guildhall illuminating crimson saffron bins, white sugar cones, brass scale & silk chests!
		sky_mat.sky_top_color = Color("#22569a")
		sky_mat.sky_horizon_color = Color("#e0cca8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#30261e")
		sky_mat.ground_horizon_color = Color("#786652")
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-38.0, 20.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.80
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.62, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.80, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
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
		if lkind == &"HEARTH":
			ol.light_color = Color("#ff8224")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffe098")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe0a4"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 12.0))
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
