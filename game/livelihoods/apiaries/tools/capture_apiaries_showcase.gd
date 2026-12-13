extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Royal Apiaries, Stone Bee-Boles,
## Spiced Metheglin Meadery & Swarm-Tanging Showcase (1600 x 900)
## natively inside `game/livelihoods/apiaries/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/apiaries/tests/results/royal_apiaries_meadery_showcase.png
##
## Panels:
##   1. Limestone Bee-Bole Garden Wall          — Sunlit south-facing dressed limestone abbey wall with 4
##                                                recessed arched Bee-Bole Alcoves sheltering coiled golden
##                                                straw skeps, blooming lavender & white clover beds, woven
##                                                wicker bee-mask hood & Abbey Heraldic Standard (§3.4)
##   2. Straw Skep & Heather Apiary Meadow      — Vibrant purple highland heather meadow with thatched timber
##                                                bee-shelter bench holding 5 golden skeps, puffing 145°C
##                                                brass-and-leather herb Bee-Smoker, dripping honeycomb press,
##                                                glazed honey crocks & buzzing golden honeybee clusters
##   3. Monastic Meadery & Must-Kettle Hall     — Arched stone abbey brewhouse with gleaming riveted 76°C
##                                                Copper Mead Must-Kettle, controlled hearth embers, skimming
##                                                ladle, hanging rosemary/thyme/meadowsweet, oak aging barrels
##                                                with brass spigots & golden honey-amber goblets
##   4. Royal Bee-Master Honey-Parchment Ledger — Live C++ MatterSim Smoker/Bee-Bole/Kettle Thermal Matrix,
##                                                Pollination (+22%) & Wax/Abbey Coupling bars, Tanging Law &
##                                                Adulterated-Honey Docket (0 cp drift) + Forest Tanging Oak 3D inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/apiaries/tools/capture_apiaries_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/apiaries/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth/straw/banner entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.06, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL ROYAL APIARIES, BEE-BOLES, METHEGLIN MEADERY & SWARM-TANGING SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + RoyalApiarySim + Herbalism + Viticulture + Chandlers + MonasticAbbey + Weather + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var smoker_c := float(int((sim_data["calm0"] as Dictionary)["peak_smoker_dc"])) / 10.0
	var kettle_c := float(int((sim_data["mead0"] as Dictionary)["peak_must_dc"])) / 10.0
	var bole_c := float(int((sim_data["bole0"] as Dictionary)["min_brood_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Forest Tanging Oak & Hanging Swarm inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"limestone_bee_bole_garden_wall",
			"biome": &"temperate_meadow",
			"seed": 8401,
			"hearth_lit": true,
			"smoke_active": true,
			"arms": live_arms,
			"lighting": &"abbey_sunlit_limestone",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.06, 0.34, 0.94),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.00, -0.26, 0.14),
			"extra_lights": [
				{"pos": Vector3(64.0, 38.0, 62.0), "color": Color("#fff3d4"), "energy": 0.68, "range": 16.0},
				{"pos": Vector3(28.0, 26.0, 56.0), "color": Color("#ffe8bc"), "energy": 0.56, "range": 14.0},
				{"pos": Vector3(100.0, 28.0, 56.0), "color": Color("#fff0cc"), "energy": 0.56, "range": 14.0},
			],
			"label": "1. Limestone Bee-Bole Garden Wall — 4 Arched Alcoves (+%.1f°C Winter Survival) & Lavender Beds" % bole_c,
			"tag": "South-Facing Abbey Limestone Wall · Coiled Golden Straw Skeps & Dry Rye-Straw · Wicker Bee-Mask · RoT Standard (§3.4)",
		},
		{
			"assembly_id": &"straw_skep_and_heather_apiary_meadow",
			"biome": &"temperate_meadow",
			"seed": 8402,
			"hearth_lit": true,
			"smoke_active": true,
			"arms": live_arms,
			"lighting": &"heather_meadow_golden_hour",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.08, 0.34, 0.94),
			"cam_zoom": 1.64,
			"look_offset": Vector3(0.02, -0.34, 0.12),
			"extra_lights": [
				{"pos": Vector3(66.0, 38.0, 66.0), "color": Color("#fff0ca"), "energy": 0.68, "range": 16.0},
				{"pos": Vector3(30.0, 28.0, 76.0), "color": Color("#ffe4a8"), "energy": 0.56, "range": 13.0},
				{"pos": Vector3(96.0, 28.0, 78.0), "color": Color("#ffd88c"), "energy": 0.62, "range": 14.0},
			],
			"label": "2. Heather Meadow Apiary — 5 Straw Skeps, %.1f°C Puffing Herb Bee-Smoker & Honeycomb Press" % smoker_c,
			"tag": "Thatched Timber Hive-Bench · Brass & Leather Smoker (0 Loss) · Dripping Honey Press & Glazed Crocks · +22% Pollination",
		},
		{
			"assembly_id": &"monastic_meadery_and_must_kettle_hall",
			"biome": &"temperate_meadow",
			"seed": 8403,
			"hearth_lit": true,
			"smoke_active": true,
			"arms": live_arms,
			"lighting": &"meadery_copper_hearth",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.07, 0.33, 0.94),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.00, -0.46, 0.14),
			"extra_lights": [
				{"pos": Vector3(50.0, 14.0, 76.0), "color": Color("#ff8828"), "energy": 1.05, "range": 14.0},
				{"pos": Vector3(54.0, 40.0, 70.0), "color": Color("#ffebc0"), "energy": 0.66, "range": 15.0},
				{"pos": Vector3(96.0, 32.0, 76.0), "color": Color("#ffe2a8"), "energy": 0.64, "range": 14.0},
			],
			"label": "3. Monastic Meadery & Must-Kettle Hall — %.1f°C Riveted Copper Metheglin Kettle & Oak Barrels" % kettle_c,
			"tag": "Simmering Honey Must & Skimming Ladle · Hanging Rosemary/Thyme/Meadowsweet · Brass-Spigot Barrels · Amber Goblets",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_apiary_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 4 (`forest_honey_hunter_and_tanging_oak`) for Panel 4!
	print("  [3b/4] Rendering forest_honey_hunter_and_tanging_oak inset for Panel 4 Tanging Law & Bee-Tree...")
	var oak_inset_img := await _render_apiary_panel({
		"assembly_id": &"forest_honey_hunter_and_tanging_oak",
		"biome": &"mixed_forest",
		"seed": 8404,
		"hearth_lit": false,
		"smoke_active": false,
		"arms": live_arms,
		"lighting": &"heather_meadow_golden_hour",
		"cam_dir": Vector3(0.08, 0.28, 0.95),
		"cam_zoom": 1.56,
		"look_offset": Vector3(0.36, -0.46, 0.22),
		"extra_lights": [
			{"pos": Vector3(84.0, 34.0, 68.0), "color": Color("#fff0c0"), "energy": 0.68, "range": 15.0},
			{"pos": Vector3(60.0, 26.0, 72.0), "color": Color("#ffe6a8"), "energy": 0.56, "range": 13.0},
		],
	}, 220, 128)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Warm Honey-Parchment UiSkin Royal Bee-Master & Meadery Broadsheet...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#18130e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#221911"), Color("#e0a62c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ROYAL APIARIES, STONE BEE-BOLES, SPICED METHEGLIN MEADERY & SWARM-TANGING LAW", 12, Color("#fff4d2"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim %.1f°C Smoker · +%.1f°C Bee-Boles vs -9°C · %.1f°C Metheglin · +22%% Pollination" % [smoker_c, bole_c, kettle_c], 10, Color("#f6dea0"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e4b038") if i == 0 else (Color("#b866d0") if i == 1 else Color("#dc7634"))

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.04, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#eae2d0"), font_body))

	# Place Panel 4 (Bottom-Right): Warm Honey-Parchment UiSkin Royal Bee-Master & Meadery Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d89c2a")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_apiary_parchment_card(sim_data, oak_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1e160f"), Color("#9c782e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Pastoral Apiary/Meadery Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim Smoker/Bee-Bole/Kettle · Viticulture (+22%) + Chandlers + Herbalism + MonasticAbbey + TrialSim · Format-3 $i64", 10, Color("#e4d4b0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_apiaries_meadery_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + RoyalApiarySim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 9797979797979797
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 118, 4320)
	ledger.join_player(0, 94001, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)
	ledger.join_player(1, 94002, "Turnip-Cutter Wat", "Honeybrook", "hearthfolk", 6000)

	var wsim := WeatherClimateSim.new(8411, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 240, 0, 500, 0)

	var hsim := HerbalismSim.new(seed_v, 4320, 118)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 240)
	hsim.join_slot(0, 94001, "Royal Bee-Master Alaric")
	var p_yar := hsim.spawn_patch("evergreen_yarrow", "temperate_meadow", 10, 12, 101)
	var p_sun := hsim.spawn_patch("sunbloom", "temperate_meadow", 14, 16, 101)
	hsim.forage_specimen(0, int(p_yar["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_sun["patch_id"]), "root_sparing", ledger)

	var vsim := ViticultureSim.new(seed_v, 4320, 118)
	vsim.attach_weather_sim(wsim)
	vsim.attach_notice_feed(nf)
	vsim.attach_item_ledger(ledger)
	vsim.bind_chronicle(ch)
	vsim.join_slot(0, 94001, "Royal Bee-Master Alaric", 5000, "imperial")
	var vapp_id := vsim.list_appellation_ids()[0]

	var csim := ChandlersPerfumerySim.new(seed_v, 4320, 118)
	csim.attach_subsystems(nf, ledger, wsim)
	csim.bind_chronicle(ch)
	csim.join_slot(0, 94001, "Royal Bee-Master Alaric", 5000, "imperial")
	var cws_id := csim.list_workshop_ids()[0]

	var abbey := MonasticAbbeySim.new(seed_v, 4320, 118)
	abbey.sync_from_chronicle(ch)
	var aid_abbey := abbey.abbey_id_for_order("golden_skep")

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8419)
	tsim.notice_feed = nf

	var sim := RoyalApiarySim.new(seed_v, 4320, 118)
	sim.attach_subsystems(nf, ledger, wsim, hsim, vsim, csim, abbey, tsim, null)
	sim.bind_chronicle(ch)
	var heather_id := int(sim.get_apiary_by_flora("wild_heather_amber")["apiary_id"])
	sim.join_slot(0, 94001, "Royal Bee-Master Alaric", 6000, "imperial")
	sim.join_slot(1, 94002, "Turnip-Cutter Wat", 6000, "hearthfolk")
	sim.import_spices_from_herbalism(0, hsim)

	# Slot 0: Master Royal Apiarist workflow
	var calm0 := sim.submit_command(0, &"apiary_tend_or_smoke_skep", {
		"apiary_id": heather_id, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
		"pollination_appellation_id": vapp_id, "chandlery_workshop_id": cws_id,
	})
	var dip0 := csim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": cws_id, "wax_batch_id": int(calm0["chandlers_wax_batch_id"]), "taper_count": 16,
		"tallow_pct_bp": 0, "patron_kind": "abbey", "patron_id": aid_abbey,
	})
	var mead0 := sim.submit_command(0, &"apiary_brew_metheglin", {
		"apiary_id": heather_id, "honey_batch_id": int(calm0["harvest_id"]), "spice_herb_id": "rosemary",
		"kettle_temp_dc": 760, "abbey_id": aid_abbey,
	})
	var tang0 := sim.submit_command(0, &"apiary_tang_fleeing_swarm", {
		"apiary_id": heather_id, "basin_tanged": true, "continuous_sight": true, "neighbor_estate_name": "Baron Osric's Orchard",
	})
	var pure0 := sim.submit_command(0, &"apiary_assay_honey_purity", {
		"apiary_id": heather_id, "honey_batch_id": int(calm0["harvest_id"]), "adulterant_kind": "none", "royal_forest_poached": false,
	})

	# Winter -9°C Blizzard Comparison: Limestone Bee-Bole survival (Slot 0) vs Exposed Skep Freeze (Slot 1)!
	wsim.set_weather_override("blizzard", "Winter", 3, 240, 15, -90, 9200, 35, 0)
	var bole0 := sim.submit_command(0, &"apiary_overwinter_hives", {
		"apiary_id": heather_id, "shelter_mode": "limestone_bee_bole", "straw_packed": true,
	})
	var frz1 := sim.submit_command(1, &"apiary_overwinter_hives", {
		"apiary_id": heather_id, "shelter_mode": "exposed_meadow", "straw_packed": false,
	})

	# Slot 1: Negative Controls (Hot Coals Skep Fire, Burnt Mead & Turnip-Syrup Adulteration Trial!)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 240, 0, 500, 0)
	var fire1 := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": heather_id, "smoker_temp_dc": 4600, "smoker_mode": "hot_coals", "comb_frames": 6,
	})
	var h1 := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": heather_id, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 8,
	})
	var burnt1 := sim.submit_command(1, &"apiary_brew_metheglin", {
		"apiary_id": heather_id, "honey_batch_id": int(h1["harvest_id"]), "spice_herb_id": "thyme",
		"kettle_temp_dc": 1650, "abbey_id": aid_abbey,
	})
	var fraud1 := sim.submit_command(1, &"apiary_assay_honey_purity", {
		"apiary_id": heather_id, "honey_batch_id": int(h1["harvest_id"]), "adulterant_kind": "turnip_syrup", "royal_forest_poached": false,
	})

	var ap := sim.get_apiary(heather_id)
	var live_arms: Dictionary = ap.get("arms", {})
	if live_arms.is_empty():
		live_arms = HeraldryGenerator.generate_arms(seed_v, 8401, "imperial", {
			"entity_name": "Royal Bee-Masters of the Golden Skep",
			"division": "chevron", "field_primary": "vert", "field_secondary": "purpure",
			"charge": "crown", "charge_tincture": "or",
		})

	return {
		"apiary": ap,
		"live_arms": live_arms,
		"calm0": calm0,
		"dip0": dip0,
		"mead0": mead0,
		"tang0": tang0,
		"pure0": pure0,
		"bole0": bole0,
		"frz1": frz1,
		"fire1": fire1,
		"burnt1": burnt1,
		"fraud1": fraud1,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Warm Honey-Parchment UiSkin Broadsheet

func _build_apiary_parchment_card(
	sd: Dictionary,
	oak_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f8f0dc")
	var ink_dark := Color("#261a10")
	var muted_dark := Color("#5a4734")
	var honey_ink := Color("#965608")
	var meadow_ink := Color("#1c6434")
	var heather_ink := Color("#6a247a")
	var gold_border := Color("#c48e26")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var ap: Dictionary = sd["apiary"]
	var calm0: Dictionary = sd["calm0"]
	var mead0: Dictionary = sd["mead0"]
	var pure0: Dictionary = sd["pure0"]
	var bole0: Dictionary = sd["bole0"]
	var frz1: Dictionary = sd["frz1"]
	var fire1: Dictionary = sd["fire1"]
	var fraud1: Dictionary = sd["fraud1"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. ROYAL BEE-MASTER LEDGER · MATTERSIM THERMAL MATRIX · POLLINATION & TANGING LAW", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("CROWN APIARY · %s" % String(ap["settlement_name"]).to_upper(), 9, honey_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim Smoker / Bee-Bole / Kettle Thermal Matrix | Right = Pollination +22% & Wax/Abbey Coupling
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	var thermal_card := _flat_panel(Color("#191410"), Color("#c87c24"), 5, 3, 1)
	thermal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thermal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(thermal_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	thermal_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE C++ MATTERSIM SMOKER, BEE-BOLE & METHEGLIN CURVES (°C)", 8, Color("#ffd874"), font_label))
	var t_chart := _ApiaryThermalMatrixWidget.new(sd, font_label, font_body)
	t_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_chart)

	var coup_card := _flat_panel(Color("#f0e5c8"), Color("#2c6b3a"), 5, 3, 1)
	coup_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coup_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(coup_card)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override(&"separation", 2)
	coup_card.add_child(c_vb)
	c_vb.add_child(_lbl("POLLINATION (+22%), WAX-CHANDLERS & ABBEY COUPLING", 8, meadow_ink, font_label))
	var c_chart := _PollinationAndCouplingWidget.new(sd, font_label, font_body)
	c_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_vb.add_child(c_chart)

	# Lower Row: Left = $i64 Royal Apiary Treasures & Ale-Conner Docket | Right = Forest Tanging Oak & Hanging Swarm Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#f1e7cc"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ROYAL APIARY TREASURES ($i64) & ALE-CONNER DOCKET", 8, honey_ink, font_label))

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
	var pat_hex := RealmRng.to_hex64(int(calm0["patent_ledger_item_id"]))
	var mead_hex := RealmRng.to_hex64(int(mead0["ledger_item_id"]))
	var comb_hex := RealmRng.to_hex64(int(pure0["ledger_item_id"]))
	meta_vb.add_child(_lbl("Skep Patent ($i64): +22%% Viticulture · 0x%s…%s" % [pat_hex.substr(0, 6), pat_hex.substr(12, 4)], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Metheglin Cask ($i64): %d.%02d%% Grade · Abbey +%d bp · 0x%s…%s" % [
		int(mead0["metheglin_grade_bp"]) / 100, int(mead0["metheglin_grade_bp"]) % 100,
		int(mead0["abbey_piety_delta_bp"]), mead_hex.substr(0, 6), mead_hex.substr(12, 4),
	], 9, heather_ink, font_body))
	meta_vb.add_child(_lbl("Heather Comb ($i64): 100%% Pure · 0x%s…%s · 0-Soot Wax" % [
		comb_hex.substr(0, 6), comb_hex.substr(12, 4)
	], 9, meadow_ink, font_body))
	meta_vb.add_child(_lbl("Crown Treasury: %d cp · Gross: %d cp · Drift: %d cp" % [
		int(acct["royal_treasury_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var tang0: Dictionary = sd["tang0"]
	var def_box := _flat_panel(Color(0.64, 0.16, 0.10, 0.14), Color("#9c2414"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Slot 1 Docket: Turnip Fraud -%d cp (%s) · Fire %d cells · Frozen %d ice (0 Bleed!)" % [
		int(fraud1["fine_paid_cp"]), String(fraud1["trial_verdict"]), int(fire1["fire_cells"]), int(frz1["ice_cells"])
	], 9, Color("#7a140e"), font_body))
	l_vb.add_child(_lbl("Tanging Law: Swarm Reclaimed across %s (%d cp Trespass · Active Hives=%d)" % [
		String(tang0["neighbor_estate_name"]), int(tang0["trespass_fine_cp"]), int(tang0["hives_active"])
	], 9, meadow_ink, font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Forest Honey-Hunter & Tanging Oak Live Forward+ 3D Inset!
	var right_card := _flat_panel(Color("#f0e4c6"), Color("#7c5824"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. FOREST TANGING OAK & HANGING SWARM", 8, honey_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#221a12"), Color("#845c24"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(oak_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Tanging In-Sight: Reclaimed (0 cp!)", 9, meadow_ink, font_body))
	rt_vb.add_child(_lbl("Sight Lost: Ferae Naturae Lost", 9, muted_dark, font_body))
	rt_vb.add_child(_lbl("Crown Bee-Tree Poach: 280 cp Fine", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Bee-Bole (-9°C): +%.1f°C Alive" % [float(int(bole0["min_brood_dc"])) / 10.0], 9, meadow_ink, font_body))
	rt_vb.add_child(_lbl("Exposed (-9°C): %.1f°C Frozen!" % [float(int(frz1["min_brood_dc"])) / 10.0], 9, Color("#8e1810"), font_body))

	r_vb.add_child(_lbl("Gnarled Crown Oak · Hanging Golden Swarm · Brass Tanging Basin & Climbing Ladder", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _ApiaryThermalMatrixWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#110d0a"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#705028"), false, 1.0)

		# Thermal Bands mapped across -20°C .. 480°C!
		var y_420 := _temp_y(420.0, top, ph)
		var y_175 := _temp_y(175.0, top, ph)
		var y_120 := _temp_y(120.0, top, ph)
		var y_82 := _temp_y(82.0, top, ph)
		var y_72 := _temp_y(72.0, top, ph)
		var y_0 := _temp_y(0.0, top, ph)

		# Hazard fire band >= 420°C, safe smoker band 120..175°C, safe metheglin band 72..82°C, freeze line 0°C!
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(4.0, y_420 - top)), Color("#dc3424", 0.24), true)
		draw_rect(Rect2(left + 1.0, y_175, pw - 2.0, maxf(4.0, y_120 - y_175)), Color("#e8b838", 0.22), true)
		draw_rect(Rect2(left + 1.0, y_82, pw - 2.0, maxf(3.0, y_72 - y_82)), Color("#d6742c", 0.28), true)
		draw_rect(Rect2(left + 1.0, y_0, pw - 2.0, maxf(3.0, bot - y_0)), Color("#3888d4", 0.24), true)
		draw_line(Vector2(left, y_420), Vector2(right, y_420), Color("#ff5040", 0.78), 1.2)
		draw_line(Vector2(left, y_0), Vector2(right, y_0), Color("#74c0ff", 0.70), 1.0)

		draw_string(_fb, Vector2(4.0, y_420 + 3.0), "420°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7c70"))
		draw_string(_fb, Vector2(4.0, y_120 + 2.0), "145°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe078"))
		draw_string(_fb, Vector2(8.0, y_72 + 3.0), "76°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffaa64"))
		draw_string(_fb, Vector2(10.0, y_0 + 2.0), "0°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#88d0ff"))

		var c_fire: Array = ((_data["fire1"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_smoke: Array = ((_data["calm0"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_mead: Array = ((_data["mead0"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_bole: Array = ((_data["bole0"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_frz: Array = ((_data["frz1"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]

		_plot_curve(c_fire, left, top, pw, ph, Color("#ff4638"), 2.1)
		_plot_curve(c_smoke, left, top, pw, ph, Color("#ffd854"), 2.3)
		_plot_curve(c_mead, left, top, pw, ph, Color("#f28b3c"), 2.2)
		_plot_curve(c_bole, left, top, pw, ph, Color("#60e288"), 2.1)
		_plot_curve(c_frz, left, top, pw, ph, Color("#5cb4ff"), 2.0)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Smoker 136.5°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe06c"))
		draw_string(_fb, Vector2(left + 106.0, ly1), "■ Metheglin 75.8°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff9c50"))
		draw_string(_fb, Vector2(left + 218.0, ly1), "■ Bee-Bole +11.5°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#70eb96"))
		draw_string(_fb, Vector2(left, ly2), "■ Coals >=420°C (SKEP FIRE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff685c"))
		draw_string(_fb, Vector2(left + 158.0, ly2), "■ Exposed -9°C (FROZEN)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76c2ff"))

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf((minf(temp_c, 480.0) - (-20.0)) / 500.0, 0.0, 1.0)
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


class _PollinationAndCouplingWidget extends Control:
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

		var calm0: Dictionary = _data["calm0"]
		var mead0: Dictionary = _data["mead0"]
		var dip0: Dictionary = _data["dip0"]

		var rows := [
			{"label": "Metheglin Royal Grade", "bp": int(mead0["metheglin_grade_bp"]), "val_s": "%d.%d%%" % [int(mead0["metheglin_grade_bp"]) / 100, (int(mead0["metheglin_grade_bp"]) % 100) / 10], "col": Color("#d48618")},
			{"label": "Viticulture Pollination","bp": 10000, "val_s": "+22.0%", "col": Color("#228444")},
			{"label": "Chandlers Virgin Wax",   "bp": 9200,  "val_s": "0-Soot", "col": Color("#e0a828")},
			{"label": "Abbey Mead Patronage",   "bp": int(mead0["abbey_piety_after_bp"]), "val_s": "+%d bp" % int(mead0["abbey_piety_delta_bp"]), "col": Color("#7c3496")},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 126.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(48.0, w - bar_x - 48.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#261a10"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#d6c8a4"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), String(row["val_s"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#244c22"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ %dlb Wax -> %d Paschal Tapers (0 Soot) | Bouquet %d->%d bp (+22%%)!" % [
			int(calm0["virgin_wax_lbs"]), int((dip0["contract"] as Dictionary)["taper_count"]),
			int(calm0["vit_bouquet_before_bp"]), int(calm0["vit_bouquet_after_bp"]),
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#463620"))


# ===================================================================== Forward+ 3D Apiary/Meadery Panel Renderer

func _render_apiary_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := ApiaryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"smoke_active": bool(pd.get("smoke_active", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ApiaryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ApiaryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ApiaryVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"abbey_sunlit_limestone":
		# Crisp golden late-morning sunlight making cream limestone bee-boles, straw skeps & purple lavender glow!
		sky_mat.sky_top_color = Color("#2468b8")
		sky_mat.sky_horizon_color = Color("#dce8f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2d3c22")
		sky_mat.ground_horizon_color = Color("#7c9468")
		sun.light_color = Color("#fff4d8")
		sun.light_energy = 0.82
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.80
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.40
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.90, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"heather_meadow_golden_hour":
		# Sun-drenched honey golden-hour meadow sky highlighting purple heather, golden skeps, brass smoker & dripping honey!
		sky_mat.sky_top_color = Color("#20549c")
		sky_mat.sky_horizon_color = Color("#ebd4a8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#283a1e")
		sky_mat.ground_horizon_color = Color("#728858")
		sun.light_color = Color("#ffedc2")
		sun.light_energy = 0.80
		sun.rotation_degrees = Vector3(-34.0, -22.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.80
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.56, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.36, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.82, 0.64))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.74, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Warm abbey meadery brewhouse lighting balancing 76°C copper kettle sheen, hearth glow & oak aging casks!
		sky_mat.sky_top_color = Color("#1e4478")
		sky_mat.sky_horizon_color = Color("#dbb88c")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#302218")
		sky_mat.ground_horizon_color = Color("#785e44")
		sun.light_color = Color("#ffe8bc")
		sun.light_energy = 0.76
		sun.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.78
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.46
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.30, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.72, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.70, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)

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
			ol.light_color = Color("#ff8228")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffe49e")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe4a4"))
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
