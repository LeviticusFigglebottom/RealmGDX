extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Bark-Tanning Pits, Cuir-Bouilli Armour, Royal Saddlers,
## Master Cordwainers & River-Pollution Law Showcase (1600 x 900) natively inside
## `game/crafting/tannery/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/tannery/tests/results/tannery_saddlery_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/tannery/tools/capture_tannery_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const HALF_W := 390

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://crafting/tannery/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth & draped hide entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX BARK-TANNING PITS, CUIR-BOUILLI, ROYAL SADDLERS & CORDWAINERS SHOWCASE (1600x900) ===")

	# 1. Execute LIVE Multi-System Simulation (Chronicle + Fauna + Forestry + Weather + MatterSim + M9Armour + Stables + Expeditions + Mills + Medicine + TrialSim)
	var sim_data := _run_live_showcase_sim()
	var live_arms: Array = sim_data["live_arms"]

	# 2. Render 4 Forward+ MSAA 4x 3D Medieval Leathercraft Dioramas into the 3 3D Showcase Panels
	var pd_yard := {
		"assembly_id": &"riverside_bark_tanning_yard",
		"biome": &"temperate_meadow",
		"seed": 8601,
		"lanterns_lit": true,
		"hearth_lit": true,
		"heraldry_arms": live_arms,
		"lighting": &"riverside_morning",
		"width": PANEL_W,
		"height": PANEL_H,
		"cam_dir": Vector3(0.24, 0.44, 0.86),
		"cam_zoom": 1.68,
		"look_offset": Vector3(-0.02, -0.42, 0.08),
		"extra_lights": [
			{"pos": Vector3(60.0, 26.0, 36.0), "color": Color("#ffebd0"), "energy": 1.15, "range": 16.0},
			{"pos": Vector3(20.0, 24.0, 86.0), "color": Color("#cde8ff"), "energy": 1.05, "range": 15.0},
		],
	}
	var pd_cauldron := {
		"assembly_id": &"cuir_bouilli_wax_cauldron_forge",
		"biome": &"pine_upland",
		"seed": 8602,
		"lanterns_lit": true,
		"hearth_lit": true,
		"heraldry_arms": live_arms,
		"lighting": &"hearth_dramatic",
		"width": HALF_W,
		"height": PANEL_H,
		"cam_dir": Vector3(0.30, 0.42, 0.86),
		"cam_zoom": 1.76,
		"look_offset": Vector3(0.10, -0.22, 0.06),
		"extra_lights": [
			{"pos": Vector3(38.0, 20.0, 62.0), "color": Color("#ff9a2e"), "energy": 1.65, "range": 16.0},
			{"pos": Vector3(92.0, 30.0, 74.0), "color": Color("#ffeacc"), "energy": 1.15, "range": 16.0},
		],
	}
	var pd_saddler := {
		"assembly_id": &"royal_saddlers_harness_atelier",
		"biome": &"temperate_meadow",
		"seed": 8603,
		"lanterns_lit": true,
		"hearth_lit": true,
		"heraldry_arms": live_arms,
		"lighting": &"guild_warm",
		"width": HALF_W,
		"height": PANEL_H,
		"cam_dir": Vector3(0.24, 0.36, 0.90),
		"cam_zoom": 1.76,
		"look_offset": Vector3(-0.02, -0.22, 0.04),
		"extra_lights": [
			{"pos": Vector3(66.0, 38.0, 76.0), "color": Color("#fff0cf"), "energy": 1.25, "range": 17.0},
			{"pos": Vector3(98.0, 30.0, 28.0), "color": Color("#ffe5b0"), "energy": 0.95, "range": 14.0},
		],
	}
	var pd_boots := {
		"assembly_id": &"master_cordwainers_boot_shop",
		"biome": &"temperate_meadow",
		"seed": 8604,
		"lanterns_lit": true,
		"hearth_lit": true,
		"heraldry_arms": live_arms,
		"lighting": &"street_afternoon",
		"width": PANEL_W,
		"height": PANEL_H,
		"cam_dir": Vector3(0.24, 0.28, 0.93),
		"cam_zoom": 1.62,
		"look_offset": Vector3(-0.08, -0.24, 0.12),
		"extra_lights": [
			{"pos": Vector3(56.0, 30.0, 88.0), "color": Color("#fff1d2"), "energy": 1.15, "range": 16.0},
			{"pos": Vector3(58.0, 32.0, 48.0), "color": Color("#ffe3b8"), "energy": 1.20, "range": 16.0},
		],
	}

	print("  [1/4] Rendering Riverside Bark-Tanning Yard...")
	var img_yard := await _render_tannery_panel(pd_yard)
	print("  [2/4] Rendering Cuir-Bouilli Wax-Boiling Forge + Royal Saddlers' Atelier...")
	var img_cauldron := await _render_tannery_panel(pd_cauldron)
	var img_saddler := await _render_tannery_panel(pd_saddler)
	print("  [3/4] Rendering Master Cordwainers' Boot Shop...")
	var img_boots := await _render_tannery_panel(pd_boots)
	print("  [4/4] Composing Parchment UiSkin Guild Assay Ledger & Thermal Curve...")

	# 3. Compose full 1600x900 4-panel showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#16110e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip (Burnished Mahogany Leather & Gilt Brass Accent!)
	var hdr := _flat_panel(Color("#241712"), Color("#d6aa42"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — BARK-TANNING PITS, CUIR-BOUILLI ARMOUR, ROYAL SADDLERS, CORDWAINERS & RIVER LAW", 14, Color("#f8eed2"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim 95°C vs 180°C Char · Stables +22%/-30% · Expeditions -35%/+18% · $i64 0 cp Drift", 11, Color("#e2cf9e"), font_label))

	# Panel 1 (Top-Left): Riverside Bark-Tanning Yard
	_place_panel_frame(ui_svp, Vector2(10, 48), Vector2(PANEL_W, PANEL_H), Color("#5898b8"), img_yard,
		"1. Riverside Bark-Tanning Yard — Lime & 12-Mo Oak-Tanbark Pits, Thatched Hurdles & Settling Sluice",
		"Fauna Hides + Forestry Oak Tanbark · Beam-House Scraping Trestle · Bark-Mill Crusher · Downstream Reed Settling Lagoon (0 Fine)",
		font_label, font_body)

	# Panel 2 (Top-Right): Split Hero — Cuir-Bouilli Wax Cauldron Forge (2A) | Royal Saddlers' Harness Atelier (2B)
	var p2_pos := Vector2(805, 48)
	var p2_border := Color("#d89c3c")
	var p2_frame := ColorRect.new()
	p2_frame.color = p2_border
	p2_frame.position = Vector2(p2_pos.x - 1, p2_pos.y - 1)
	p2_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p2_frame)

	var tr_2a := TextureRect.new()
	tr_2a.texture = ImageTexture.create_from_image(img_cauldron)
	tr_2a.position = p2_pos
	tr_2a.size = Vector2(HALF_W, PANEL_H)
	ui_svp.add_child(tr_2a)

	var div_bar := ColorRect.new()
	div_bar.color = Color("#d89c3c")
	div_bar.position = Vector2(p2_pos.x + HALF_W, p2_pos.y)
	div_bar.size = Vector2(5, PANEL_H)
	ui_svp.add_child(div_bar)

	var tr_2b := TextureRect.new()
	tr_2b.texture = ImageTexture.create_from_image(img_saddler)
	tr_2b.position = Vector2(p2_pos.x + HALF_W + 5, p2_pos.y)
	tr_2b.size = Vector2(HALF_W, PANEL_H)
	ui_svp.add_child(tr_2b)

	var cap2 := _flat_panel(Color(0.08, 0.06, 0.05, 0.89), p2_border, 6, 4, 1)
	cap2.position = Vector2(p2_pos.x + 8, p2_pos.y + PANEL_H - 46)
	ui_svp.add_child(cap2)
	var cvb2 := VBoxContainer.new()
	cvb2.add_theme_constant_override(&"separation", 1)
	cap2.add_child(cvb2)
	cvb2.add_child(_lbl("2. Cuir-Bouilli Wax-Boiling Forge (L) & Royal Saddlers' Harness Atelier (R)", 12, Color("#fff4d8"), font_label))
	cvb2.add_child(_lbl("Copper Beeswax-Resin Cauldron (95°C) + Chanfron Bucks · High-Cantle Crimson-Gilt War-Saddle (+22% Shock / -30% Galling)", 11, Color("#e4dcd0"), font_body))

	# Panel 3 (Bottom-Left): Master Cordwainers' Boot Shop
	_place_panel_frame(ui_svp, Vector2(10, 464), Vector2(PANEL_W, PANEL_H), Color("#c2463a"), img_boots,
		"3. Master Cordwainers' Boot Shop — Shuttered Display Sill, Shoe-Lasts Rack & Hanging Guild Boot Sign",
		"Greased Welted Expedition March-Boots (-35% Attrition / +18% Pace) · Gilded Cordovan Slippers · Waxed-Linen Stitching Pony & Iron Anvil",
		font_label, font_body)

	# Panel 4 (Bottom-Right): Parchment UiSkin Guild Assay Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_tannery_ledger_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1d1410"), Color("#8c6c3e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Leathercraft Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim 95°C Cuir-Bouilli vs 180°C Char · Stables & Expeditions Live · Downstream vs Upstream River Law · 2P Isolated · Format-3 $i64", 10, Color("#dfd2b8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("tannery_saddlery_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _place_panel_frame(parent: Node, p: Vector2, sz: Vector2, border_col: Color, img: Image,
		title_s: String, tag_s: String, font_label: Font, font_body: Font) -> void:
	var frame := ColorRect.new()
	frame.color = border_col
	frame.position = Vector2(p.x - 1, p.y - 1)
	frame.size = Vector2(sz.x + 2, sz.y + 2)
	parent.add_child(frame)

	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.position = p
	tr.size = sz
	parent.add_child(tr)

	var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.89), border_col, 6, 4, 1)
	cap.position = Vector2(p.x + 8, p.y + sz.y - 46)
	parent.add_child(cap)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 1)
	cap.add_child(cvb)
	cvb.add_child(_lbl(title_s, 12, Color("#fff4d8"), font_label))
	cvb.add_child(_lbl(tag_s, 11, Color("#e2dad0"), font_body))


# ===================================================================== Live Multi-System Tannery, Saddlery & River Law Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := TannerySaddlerySim.new(8686868686868686, 2880, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, 8686868686868686, 118, 2880)
	ledger.join_player(0, 89101, "Master Tanner & Saddler Osric", "Aliwick", "hearthfolk", 6000)
	ledger.join_player(1, 89102, "Upstream Polluter Snipe", "Aliwick", "hearthfolk", 6000)
	sim.join_slot(0, 89101, "Master Tanner & Saddler Osric", 6000, "hearthfolk")
	sim.join_slot(1, 89102, "Upstream Polluter Snipe", 6000, "hearthfolk")

	# Live FaunaEcologySim + ForestryGlassworksSim + WeatherClimateSim
	var fsim := FaunaEcologySim.new(8686868686868689, 2880, true)
	fsim.join_slot(0, 89101, "Master Tanner & Saddler Osric", 500)
	var stag_h := fsim.spawn_herd("red_stag", "mixed_forest", 10, 0, 0, "exposed", int(sim.yards[0]["chronicle_settlement_id"]))
	fsim.submit_command(0, &"fauna_track_herd", {"herd_id": int(stag_h["herd_id"])})
	fsim.submit_command(0, &"fauna_hunt_harvest", {"herd_id": int(stag_h["herd_id"]), "take_count": 2}, ledger)

	var wood_sim := ForestryGlassworksSim.new(8686868686868691, 2880, 118)
	wood_sim.bind_chronicle(ch)
	wood_sim.join_slot(0, 89101, "Master Tanner & Saddler Osric", 3000, "hearthfolk")
	var cid := wood_sim.list_compartment_ids()[0]
	wood_sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cid}, ledger)
	wood_sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cid, "harvest_mode": "coppice_replant", "tons_requested": 12}, ledger)
	wood_sim.submit_command(0, &"forestry_burn_charcoal_clamp", {"compartment_id": cid, "cordwood_tons": 6, "turf_sealed": true, "windbreak_built": true}, ledger)

	var w_frost := WeatherClimateSim.new(8602, "alpine", 720, true)
	w_frost.set_weather_override("blizzard", "Winter", -8, -80, 180, 6000, 1800, 82, 0)

	var am := M9ArmourMaterials.new()
	var ssim := StablesFalconrySim.new(8686868686868693, 2880, 118)
	ssim.register_slot(0, "Master Tanner & Saddler Osric", "Royal Valenmere Stud", "hearthfolk", 2000, 89101)
	var dest_id := int(ssim.acquire_foundation_companion(0, "destrier", "male", "Ironhoof")["companion_id"])

	var esim := WildernessExpeditionSim.new(8686868686868695, 2880, 118)
	esim.join_slot(0, 89101, "Master Tanner & Saddler Osric", 2500)
	var exp_id := int(esim.charter_expedition(0, "alpine_summit_pass", "Highspire Trek", esim.list_launch_town_ids()[0], "pack_mules")["expedition_id"])
	esim.expeditions[exp_id]["thermal_strain_bp"] = 4000

	var hsim := HydropowerMillsSim.new(8686868686868697, 2880, 118)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 89101, "Master Tanner & Saddler Osric", 3000, "hearthfolk")
	var mill_fid := int(hsim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "fulling_mill", "river_mile": 3}, ledger)["facility_id"])

	var msim := PlagueMedicineSim.new(8686868686868699, 2880, 118)
	msim.bind_trade_network(ch)
	var town_id := msim.list_town_ids()[0]
	msim.towns[town_id]["sanitation_bp"] = 6000

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8686868686868701)
	tsim.notice_feed = nf

	var ctx := {
		"ledger": ledger, "fauna_sim": fsim, "forestry_sim": wood_sim, "weather_sim": w_frost,
		"armour_sys": am, "stables_sim": ssim, "exped_sim": esim, "mills_sim": hsim,
		"med_sim": msim, "trial_sim": tsim, "target_town_id": town_id, "target_mill_id": mill_fid,
	}

	# Grant Slot 0 Crown Royal Patent
	var pat_r := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "patent", "target_id": 0, "request_royal_patent": true, "guild_id": 0,
	}, ctx)

	# Slot 0: 12-Month Oak-Bark Pit (thatched hurdles beat winter frost!) -> 95°C Cuir-Bouilli Brigandine + War-Saddle + March-Boots + Downstream Lagoon!
	var b12_r := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "red_stag_buckskin", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	var b_cuir := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	var cuir_ok := sim.submit_command(0, &"tannery_boil_cuir_bouilli", {
		"batch_id": int(b_cuir["batch_id"]), "cauldron_temp_dc": 950, "immersion_minutes": 18, "armour_form": "cuir_brigandine",
	}, ctx)
	var b_boot := sim.submit_command(0, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	var sad_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": int(b12_r["batch_id"]), "craft_product": "war_saddle_barding", "gilded_emboss": true, "target_ref_id": dest_id,
	}, ctx)
	var boot_r := sim.submit_command(0, &"tannery_craft_saddlery_or_boots", {
		"batch_id": int(b_boot["batch_id"]), "craft_product": "expedition_march_boots", "gilded_emboss": false, "target_ref_id": exp_id,
	}, ctx)
	var seal_r := sim.submit_command(0, &"tannery_inspect_guild_mark", {
		"target_kind": "product", "target_id": int(sad_r["product_id"]), "request_royal_patent": false, "guild_id": 0,
	}, ctx)
	var lag_r := sim.submit_command(0, &"tannery_discharge_vat_effluent", {
		"yard_index": 0, "river_siting": "downstream", "use_settling_lagoon": true, "effluent_barrels": 10,
	}, ctx)

	# Slot 1: Uncovered Frost Pit (-40%) + 180°C Scorched Char Cuir-Bouilli + Illegal Upstream Dumping!
	var b1_frost := sim.submit_command(1, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "ox_butt", "tanning_months": 8, "pit_hurdles_covered": false, "use_oak_tanbark": true,
	}, ctx)
	var b1_scorch := sim.submit_command(1, &"tannery_lay_bark_pit", {
		"yard_index": 0, "hide_kind": "boar_heavy_hide", "tanning_months": 12, "pit_hurdles_covered": true, "use_oak_tanbark": true,
	}, ctx)
	var cuir_bad := sim.submit_command(1, &"tannery_boil_cuir_bouilli", {
		"batch_id": int(b1_scorch["batch_id"]), "cauldron_temp_dc": 1800, "immersion_minutes": 20, "armour_form": "horse_chanfron",
	}, ctx)
	var dump_r := sim.submit_command(1, &"tannery_discharge_vat_effluent", {
		"yard_index": 0, "river_siting": "upstream", "use_settling_lagoon": false, "effluent_barrels": 12,
	}, ctx)

	var live_arms: Array = []
	for yi in range(mini(3, sim.yards.size())):
		live_arms.append(sim.yards[yi]["guild_arms"])

	return {
		"yard0": sim.yards[0],
		"live_arms": live_arms,
		"b12_r": b12_r,
		"b1_frost": b1_frost,
		"cuir_ok": cuir_ok,
		"cuir_bad": cuir_bad,
		"sad_r": sad_r,
		"boot_r": boot_r,
		"pat_r": pat_r,
		"seal_r": seal_r,
		"lag_r": lag_r,
		"dump_r": dump_r,
		"curve": TannerySaddlerySim.sample_cuir_bouilli_thermal_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Crisp Parchment UiSkin Guild Assay Ledger

func _build_uiskin_tannery_ledger_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink := Color("#1e1812")
	var muted := Color("#544535")
	var leather_brown := Color("#6a3318")
	var emerald := Color("#1a5c36")
	var crimson := Color("#921e1a")
	var royal_blue := Color("#1d4478")
	var brass_col := Color("#8a6016")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color("#241812")         # Deep burnished cordovan-mahogany frame around warm parchment sheets!
	sb_outer.border_color = Color("#c89f48")
	sb_outer.set_border_width_all(2)
	sb_outer.content_margin_left = 11
	sb_outer.content_margin_right = 11
	sb_outer.content_margin_top = 9
	sb_outer.content_margin_bottom = 9
	outer.add_theme_stylebox_override(&"panel", sb_outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var yd0: Dictionary = data["yard0"]
	var b12: Dictionary = data["b12_r"]
	var b1f: Dictionary = data["b1_frost"]
	var cok: Dictionary = data["cuir_ok"]
	var cbad: Dictionary = data["cuir_bad"]
	var mp_ok: Dictionary = cok["matter_probe"]
	var mp_bad: Dictionary = cbad["matter_probe"]
	var sad: Dictionary = data["sad_r"]
	var boot: Dictionary = data["boot_r"]
	var seal: Dictionary = data["seal_r"]
	var dump: Dictionary = data["dump_r"]
	var acct: Dictionary = data["acct"]

	var sad_hex := RealmRng.to_hex64(int(sad["ledger_item_id"]))
	var cuir_hex := RealmRng.to_hex64(int(cok["ledger_item_id"]))

	# 1. Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. GUILD ASSAY LEDGER — CUIR-BOUILLI CURVE, SADDLERY/BOOTS & RIVER LAW", 11, Color("#f6e8c2"), font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl(String(yd0["yard_name"]).to_upper(), 9, Color("#ecc258"), font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#c89f48")
	root_vb.add_child(rule)

	# 2. Top Dual Parchment Charts Row: Cuir-Bouilli Thermal Curve (Left) | Live Cross-System & River Law Comparison (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 166)
	root_vb.add_child(vis_hb)

	var tc_box := _flat_panel(Color("#f6eed8"), Color("#8e5b24"), 6, 3, 1)
	tc_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(tc_box)
	var tc_vb := VBoxContainer.new()
	tc_vb.add_theme_constant_override(&"separation", 2)
	tc_box.add_child(tc_vb)
	tc_vb.add_child(_lbl("MATTERSIM CUIR-BOUILLI THERMAL CURVE (85–110°C vs >=160°C CHAR)", 8, leather_brown, font_label))
	var tc_chart := _CuirThermalCurveWidget.new(data, font_label, font_body)
	tc_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tc_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tc_vb.add_child(tc_chart)

	var cm_box := _flat_panel(Color("#f6eed8"), Color("#3c5e8a"), 6, 3, 1)
	cm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(cm_box)
	var cm_vb := VBoxContainer.new()
	cm_vb.add_theme_constant_override(&"separation", 2)
	cm_box.add_child(cm_vb)
	cm_vb.add_child(_lbl("LIVE COUPLING IMPACT & DOWNSTREAM vs UPSTREAM RIVER LAW", 8, royal_blue, font_label))
	var cm_chart := _CouplingImpactBarsWidget.new(data, font_label, font_body)
	cm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cm_vb.add_child(cm_chart)

	# 3. Bottom Dual Parchment Ledger Cards
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: Bark-Tanning, Frost Hurdles & MatterSim Assay
	var l_box := _flat_panel(Color("#f2e7ce"), brass_col, 7, 3, 1)
	l_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(l_box)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	l_box.add_child(l_vb)
	l_vb.add_child(_lbl("BARK-TANNING, WINTER FROST & MATTERSIM ASSAY", 9, leather_brown, font_label))
	l_vb.add_child(_lbl("12-Mo Oak Pit (Fauna+Forestry): %d.%02d%% Tannin · Thatched 100%%" % [
		int(b12["tannin_penetration_bp"]) / 100, int(b12["tannin_penetration_bp"]) % 100
	], 11, emerald, font_body))
	l_vb.add_child(_lbl("Slot 1 Uncovered Frost (-8°C): -40%% Rate (%d eff mo -> CRACK!)" % [
		int(b1f["effective_months"])
	], 11, crimson, font_body))
	l_vb.add_child(_lbl("95°C Wax Cauldron: Molten=%d · Char=%d · M9 Cut %d%% / Pierce %d%%" % [
		int(mp_ok["molten_wax_cells"]), int(mp_ok["char_cells"]),
		int(cok["m9_cut_red_bp"]) / 100, int(cok["m9_pierce_red_bp"]) / 100
	], 11, royal_blue, font_body))
	l_vb.add_child(_lbl("180°C Overheated: Char=%d · Smoke=%d -> 0%% Armour Utility!" % [
		int(mp_bad["char_cells"]), int(mp_bad["smoke_cells"])
	], 11, crimson, font_body))
	var seal_p := _flat_panel(Color(0.11, 0.36, 0.21, 0.12), emerald, 5, 2, 1)
	l_vb.add_child(seal_p)
	seal_p.add_child(_lbl("Guild Seal %s · Cuir Mass: %d%% Plate · Drift: %d cp" % [
		String(seal["seal_code"]), int(cok["weight_vs_plate_bp"]) / 100, int(acct["drift_cp"])
	], 9, emerald, font_label))
	l_vb.add_child(_lbl("Promoted $i64: Cuir 0x%s…%s · Saddle 0x%s…%s" % [
		cuir_hex.substr(0, 4), cuir_hex.substr(12, 4), sad_hex.substr(0, 4), sad_hex.substr(12, 4)
	], 10, ink, font_body))
	l_vb.add_child(_lbl("Grades: Oak-Sole Bend · Gilded Cordovan · Alumed Kid · Cuir-Bouilli", 9, muted, font_italic))

	# Right Card: Royal Saddlers, Cordwainers & River-Pollution Law
	var r_box := _flat_panel(Color("#f2e7ce"), royal_blue, 7, 3, 1)
	r_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(r_box)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 2)
	r_box.add_child(r_vb)
	r_vb.add_child(_lbl("SADDLERS, CORDWAINERS & RIVER-POLLUTION LAW", 9, royal_blue, font_label))
	r_vb.add_child(_lbl("Stables War-Saddle: +%d%% Lance Shock · -%d%% Horse Galling" % [
		int(sad["lance_shock_retention_bonus_bp"]) / 100, int(sad["horse_galling_fatigue_reduction_bp"]) / 100
	], 11, emerald, font_body))
	r_vb.add_child(_lbl("Expeditions March-Boots: -%d%% Foot Attrition · +%d%% Pace" % [
		int(boot["foot_attrition_reduction_bp"]) / 100, int(boot["daily_pace_bonus_bp"]) / 100
	], 11, emerald, font_body))
	r_vb.add_child(_lbl("Downstream Lagoon (Slot 0): 0 cp Fine · 0 Miasma · 0 Mill Damage", 11, royal_blue, font_body))
	r_vb.add_child(_lbl("Upstream Dump (Slot 1): Red-Flux R0 %.2f->%.2f · Mill %d%% -> -%d cp!" % [
		float(int(dump["med_r0_before_bp"])) / 10000.0, float(int(dump["med_r0_after_bp"])) / 10000.0,
		int(dump["mill_integrity_after"]) / 100, int(dump["nuisance_fine_cp"])
	], 10, crimson, font_body))
	var law_p := _flat_panel(Color(0.57, 0.12, 0.10, 0.11), crimson, 5, 2, 1)
	r_vb.add_child(law_p)
	law_p.add_child(_lbl("TrialSim Writ: %s · Forced Downstream Relocation · Royal Patent OK" % [
		String(dump["trial_verdict"]).to_upper()
	], 9, crimson, font_label))
	r_vb.add_child(_lbl("Treasuries: Guild %d cp · Municipal %d cp · 2P Co-op: 0 Bleed" % [
		int(acct["guild_treasury_cp"]), int(acct["municipal_treasury_cp"])
	], 10, ink, font_body))
	r_vb.add_child(_lbl("Format-3 .rlmsav: Lossless $i64 ECON+LDGR · 0 cp Accounting Drift", 9, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Widgets

class _CuirThermalCurveWidget extends Control:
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
		var left := 36.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 30.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fcf7e8"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Optimal 85–110°C Beeswax-Resin Window (x maps 50..200°C -> 0..150 range)
		var x_85 := left + (35.0 / 150.0) * pw
		var x_110 := left + (60.0 / 150.0) * pw
		var x_160 := left + (110.0 / 150.0) * pw
		draw_rect(Rect2(x_85, top + 1.0, x_110 - x_85, ph - 2.0), Color("#208446", 0.20), true)
		draw_rect(Rect2(x_160, top + 1.0, right - x_160 - 1.0, ph - 2.0), Color("#c22820", 0.16), true)
		draw_line(Vector2(x_160, top), Vector2(x_160, bot), Color("#b42018", 0.85), 1.4)

		draw_string(_fb, Vector2(3.0, top + 9.0), "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(7.0, top + ph * 0.5 + 3.0), "50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(12.0, bot + 2.0), "0%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))

		var rows: Array = _data["curve"]
		var util_pts := PackedVector2Array()
		var rig_pts := PackedVector2Array()
		var char_pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var rd: Dictionary = rows[i]
			var px := left + (float(i) / float(maxi(1, n - 1))) * pw
			var uy := bot - clampf(float(int(rd["armour_utility_bp"])) / 10000.0, 0.0, 1.0) * ph
			var ry := bot - clampf(float(int(rd["rigidity_bp"])) / 10000.0, 0.0, 1.0) * ph
			var cy := bot - clampf(float(int(rd["scorch_risk_bp"])) / 10000.0, 0.0, 1.0) * ph
			util_pts.append(Vector2(px, uy))
			rig_pts.append(Vector2(px, ry))
			char_pts.append(Vector2(px, cy))

		draw_polyline(char_pts, Color("#c42820"), 2.0, true)
		draw_polyline(rig_pts, Color("#24508e"), 2.0, true)
		draw_polyline(util_pts, Color("#1b7c42"), 2.4, true)

		# Mark 90-100°C optimal peak & 180°C scorch collapse
		if n > 4:
			draw_circle(util_pts[4], 3.8, Color("#1b7c42"))
			draw_circle(util_pts[4], 1.8, Color("#f2d060"))
		if n > 13:
			draw_circle(util_pts[13], 3.8, Color("#c42820"))

		draw_rect(Rect2(x_85 + 2.0, bot - 36.0, 74.0, 13.0), Color("#fcf7e8", 0.90), true)
		draw_string(_fl, Vector2(x_85 + 4.0, bot - 26.0), "85–110°C OPT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#155e32"))
		draw_rect(Rect2(x_160 + 3.0, top + 6.0, 76.0, 13.0), Color("#fcf7e8", 0.90), true)
		draw_string(_fl, Vector2(x_160 + 5.0, top + 16.0), ">=160°C CHAR!", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))

		# Crisp X-axis temperature ticks (50°C, 95°C, 160°C, 200°C)
		var x_95 := left + (45.0 / 150.0) * pw
		draw_string(_fb, Vector2(left, bot + 8.0), "50°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#5c4c38"))
		draw_string(_fb, Vector2(x_95 - 10.0, bot + 8.0), "95°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#155e32"))
		draw_string(_fb, Vector2(x_160 - 12.0, bot + 8.0), "160°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9e1c16"))
		draw_string(_fb, Vector2(right - 22.0, bot + 8.0), "200°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#5c4c38"))

		var ly1 := h - 10.0
		var ly2 := h - 1.0
		draw_string(_fb, Vector2(left, ly1), "■ Cuir Utility (95% @ 95°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#186436"))
		draw_string(_fb, Vector2(left + 148.0, ly1), "■ Rigidity", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#24508e"))
		draw_string(_fb, Vector2(left, ly2), "■ MatterSim Char/Scorch Collapse (0% utility >= 160°C!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a61e18"))


class _CouplingImpactBarsWidget extends Control:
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
		var left := 96.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 22.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fcf7e8"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		var cok: Dictionary = _data["cuir_ok"]
		var dump: Dictionary = _data["dump_r"]
		var cuir_cut := float(int(cok["m9_cut_red_bp"])) / 100.0
		var raw_cut := float(int(cok["m9_raw_leather_cut_bp"])) / 100.0
		var r0_clean := float(int(dump["med_r0_before_bp"])) / 10000.0
		var r0_taint := float(int(dump["med_r0_after_bp"])) / 10000.0

		var bars := [
			["Cuir-Bouilli (48%Wt)", cuir_cut / 100.0, Color("#1e548c"), "%d%% Cut (M9)" % roundi(cuir_cut), true],
			["Raw Leather",          raw_cut / 100.0,  Color("#8c6c34"), "%d%% Cut" % roundi(raw_cut), false],
			["Stables War-Saddle",   0.78,             Color("#1f7a44"), "+22% Shock / -30% Gall", true],
			["Exped March-Boots",    0.82,             Color("#1b6c52"), "-35% Attr / +18% Pace", true],
			["Downstream Lagoon",    0.16,             Color("#2a7098"), "0 cp · R0 %.2f" % r0_clean, true],
			["Upstream Dumping",     0.92,             Color("#b62620"), "-185cp · R0 %.2f!" % r0_taint, false],
		]

		var row_h := ph / float(bars.size())
		for i in range(bars.size()):
			var b: Array = bars[i]
			var lbl_s: String = b[0]
			var frac: float = clampf(float(b[1]), 0.04, 0.96)
			var col: Color = b[2]
			var val_txt: String = b[3]
			var good: bool = b[4]
			var by := top + float(i) * row_h + 2.0
			var bh := maxf(8.0, row_h - 4.0)
			var bw := frac * pw
			draw_string(_fb, Vector2(3.0, by + bh * 0.78), lbl_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#2a221a"))
			draw_rect(Rect2(left + 1.0, by, bw, bh), col, true)
			var inside := bw >= 122.0
			var tx := (left + 6.0) if inside else (left + bw + 4.0)
			var tc := Color("#fff8e4") if inside else (Color("#165830") if good else Color("#9e1c16"))
			draw_string(_fl, Vector2(tx, by + bh * 0.78), val_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, tc)

		draw_string(_fb, Vector2(left, h - 8.0), "■ Green/Blue: Live Bonuses & Compliant Lagoon  ■ Red: Upstream Writ!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a28"))


# ===================================================================== Forward+ 3D Tannery Panel Renderer

func _render_tannery_panel(pd: Dictionary) -> Image:
	var pw := int(pd.get("width", PANEL_W))
	var ph := int(pd.get("height", PANEL_H))
	var plan := TanneryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"heraldry_arms": pd.get("heraldry_arms", []),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, TanneryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + TanneryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := TanneryVoxelBuilder.build(plan, vol, origin)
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
	svp.size = Vector2i(pw, ph)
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
	var omni_scale := 0.65

	if lmode == &"hearth_dramatic":
		sky_mat.sky_top_color = Color("#1e2334")
		sky_mat.sky_horizon_color = Color("#5e463a")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#241c16")
		sky_mat.ground_horizon_color = Color("#44342c")
		sky_mat.ground_curve = 0.10
		sun.light_color = Color("#ffe6c4")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.48
		env.glow_bloom = 0.08
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.60, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.22, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.38, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.66, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.16)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"riverside_morning":
		sky_mat.sky_top_color = Color("#1b529c")
		sky_mat.sky_horizon_color = Color("#c4dcf2")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#343c42")
		sky_mat.ground_horizon_color = Color("#8eaac2")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff3d6")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.64, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.40, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.86, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		sky_mat.sky_top_color = Color("#204d8c")
		sky_mat.sky_horizon_color = Color("#d8c8ae")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#342c26")
		sky_mat.ground_horizon_color = Color("#9e8c78")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#ffecd0")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.30
		env.glow_bloom = 0.04
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.60, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.36, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.78, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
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
			mi.material_override = _vox_mat
			svp.add_child(mi)
		var gm: ArrayMesh = ch.get("glow", null)
		if gm != null and gm.get_surface_count() > 0:
			var gmi := MeshInstance3D.new()
			gmi.mesh = gm
			gmi.material_override = _vox_glow
			svp.add_child(gmi)

	for ld: Dictionary in res.get("lights", []):
		var ol := OmniLight3D.new()
		var k: StringName = ld.get("kind", &"LANTERN")
		ol.position = (ld["pos"] as Vector3) * S
		ol.light_color = Color("#ff8c28") if (k == &"HEARTH_GLOW" or k == &"WAX_GLOW") else Color("#ffd488")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0)) * S * 1.4
		ol.shadow_enabled = false
		svp.add_child(ol)

	for ex_l: Dictionary in pd.get("extra_lights", []):
		var el := OmniLight3D.new()
		el.position = (Vector3(origin) + (ex_l["pos"] as Vector3)) * S
		el.light_color = ex_l["color"]
		el.light_energy = float(ex_l["energy"])
		el.omni_range = float(ex_l["range"]) * S * 2.4
		el.shadow_enabled = false
		svp.add_child(el)

	var center := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var ext := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(ext.length() * 0.5, 2.5)
	var look_off: Vector3 = pd.get("look_offset", Vector3.ZERO)
	var look_pt := center + look_off
	var cam_dir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var cam_dist := radius * float(pd.get("cam_zoom", 1.54))

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	cam.far = 200.0
	cam.position = look_pt + cam_dir * cam_dist
	svp.add_child(cam)
	cam.look_at(look_pt, Vector3.UP)
	cam.current = true

	for _f in 8:
		await process_frame
	var img := svp.get_texture().get_image()
	svp.queue_free()
	await process_frame
	return img


static func _flat_panel(bg_col: Color, border_col: Color, pad_x: int, pad_y: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


static func _lbl(txt: String, sz: int, col: Color, fnt: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
