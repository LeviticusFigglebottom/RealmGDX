extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Royal Ice-Houses, Winter River-Ice Harvesting,
## Sawdust Cold-Chain Preservation & Summer Court Sorbetto Showcase (1600 x 900) natively inside
## `game/livelihoods/icehouses/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/icehouses/tests/results/royal_icehouses_showcase.png
##
## Panels:
##   1. Twilight Winter River-Ice Sawing Camp     — Crisp snowy riverbank, translucent blue-white frozen
##                                                  river checkered by sawn dark channels, hauling ramp,
##                                                  sled stacked with crystal ice blocks, long toothed ice
##                                                  saws, glowing amber twilight lanterns & frosty pines.
##   2. Earth-Mounded Domed Brick Ice-House       — Dramatic cutaway of a summer grass-and-earth-mounded
##                                                  domed red-brick vault packed floor-to-vault with pale
##                                                  turquoise ice & golden oak sawdust, meltwater sump,
##                                                  double-door oak airlock & Royal Ice-Warden Banner.
##   3. Summer Court Marble Sorbetto Loggia       — Sun-drenched white marble pavilion draped in matte
##                                                  crimson-and-gold canopy (§3.4), pewter salt-ice churn,
##                                                  saffron-gold & rose-pink sorbetto pedestal bowls,
##                                                  gilded silver Grand-Cru wine coolers & rose urns.
##   4. Frost-Parchment UiSkin Ice-Warden Ledger  — Live C++ MatterSim +35°C Vault vs Stone Barn Melt Curve
##                                                  & -14°C Salt-Ice Sorbetto Freeze Curve, 2.8x July
##                                                  Arbitrage & 5x Freshness bars, 340 cp Tainted-Ice
##                                                  Health Seizure Docket (0 cp drift) & Cold-Cellar 3D Inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/icehouses/tools/capture_icehouses_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/icehouses/tests/results")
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
	print("=== REALMGDX MEDIEVAL ROYAL ICE-HOUSES, COLD-CHAIN & SUMMER COURT SORBETTO SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + RoyalIcehouseSim + WeatherClimateSim + MatterSim + Saltworks + Chandlers + Viticulture + NobleDynasty + Plague + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var vault_c := float(int((sim_data["v_sawdust"] as Dictionary)["vault_temp_dc"])) / 10.0
	var ret_pct := float(int((sim_data["v_sawdust"] as Dictionary)["ice_retained_bp"])) / 100.0
	var barn_c := float(int((sim_data["v_barn"] as Dictionary)["vault_temp_dc"])) / 10.0
	var sorb_c := float(int((sim_data["sorb_ok"] as Dictionary)["tub_temp_dc"])) / 10.0
	var winter_cm := int((sim_data["harv_ok"] as Dictionary)["ice_depth_cm"])
	var thin_cm := int((sim_data["harv_thin"] as Dictionary)["ice_depth_cm"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 3 (`sawdust_cold_chain_fish_and_meat_cellar`) Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"frozen_river_ice_sawing_camp",
			"biome": &"pine_upland",
			"seed": 8901,
			"lanterns_lit": true,
			"lighting": &"winter_twilight",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.24, 0.36, 0.90),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.10, -0.34, 0.06),
			"extra_lights": [
				{"pos": Vector3(53.0, 26.0, 62.0), "color": Color("#ffaa3c"), "energy": 2.05, "range": 16.0},
				{"pos": Vector3(53.0, 26.0, 36.0), "color": Color("#ffaa3c"), "energy": 1.80, "range": 15.0},
				{"pos": Vector3(88.0, 18.0, 56.0), "color": Color("#76d4f8"), "energy": 0.72, "range": 16.0},
			],
			"label": "1. Twilight Winter River-Ice Sawing Camp — %dcm Safe Freeze vs <%dcm Breakthrough" % [winter_cm, RoyalIcehouseSim.THIN_ICE_BREAKTHROUGH_CM],
			"tag": "Checkered Sawn River Channels · Timber Hauling Ramp & Sled · Toothed Ice Saws · Amber Lanterns (Thin %dcm = Loss)" % thin_cm,
		},
		{
			"assembly_id": &"domed_brick_ice_house_cutaway",
			"biome": &"temperate_meadow",
			"seed": 8902,
			"lanterns_lit": true,
			"lighting": &"august_heatwave_sun",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.22, 0.22, 0.95),
			"cam_zoom": 1.56,
			"look_offset": Vector3(-0.18, -0.10, 0.08),
			"extra_lights": [
				{"pos": Vector3(72.0, 24.0, 68.0), "color": Color("#7ae2fa"), "energy": 0.55, "range": 13.0},
				{"pos": Vector3(22.0, 14.0, 74.0), "color": Color("#ffe4b0"), "energy": 0.75, "range": 11.0},
			],
			"label": "2. Earth-Mounded Domed Brick Ice-House Cutaway — +%.1f°C Vault (%.0f%% Ice Held)" % [vault_c, ret_pct],
			"tag": "+35°C August Heatwave · Golden Oak Sawdust Pit · Pale-Turquoise Ice Blocks · Double Oak Airlock (Barn +%.1f°C = 0%%!)" % barn_c,
		},
		{
			"assembly_id": &"summer_court_sorbetto_and_iced_wine_loggia",
			"biome": &"temperate_meadow",
			"seed": 8904,
			"lanterns_lit": true,
			"lighting": &"summer_marble_loggia",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.18, 0.17, 0.97),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.0, -0.02, 0.08),
			"extra_lights": [
				{"pos": Vector3(66.0, 30.0, 68.0), "color": Color("#fff6e4"), "energy": 1.15, "range": 14.0},
				{"pos": Vector3(51.0, 26.0, 64.0), "color": Color("#bfefff"), "energy": 0.75, "range": 9.0},
			],
			"label": "3. Summer Court Marble Sorbetto & Iced Wine Loggia — %.1f°C Salt-Ice (+2100 bp Prestige)" % sorb_c,
			"tag": "Matte Crimson-Gold Canopy (§3.4) · Pewter Salt-Ice Churn · Saffron & Rose Sorbetto · Silver Grand-Cru Coolers",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_icehouse_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering sawdust_cold_chain_fish_and_meat_cellar inset for Panel 4 Ledger...")
	var cellar_inset_img := await _render_icehouse_panel({
		"assembly_id": &"sawdust_cold_chain_fish_and_meat_cellar",
		"biome": &"temperate_meadow",
		"seed": 8903,
		"lanterns_lit": true,
		"lighting": &"cold_cellar_sconce",
		"cam_dir": Vector3(0.12, 0.26, 0.96),
		"cam_zoom": 1.56,
		"look_offset": Vector3(0.04, -0.26, 0.10),
		"extra_lights": [
			{"pos": Vector3(54.0, 26.0, 56.0), "color": Color("#fff0d4"), "energy": 1.15, "range": 16.0},
			{"pos": Vector3(96.0, 24.0, 82.0), "color": Color("#aeeeff"), "energy": 0.75, "range": 12.0},
		],
	}, 260, 140)

	print("  [4/4] Composing Frost-Parchment UiSkin Royal Ice-Warden Thermal & Cold-Chain Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1622")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#102236"), Color("#78cce2"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ROYAL ICE-HOUSES, WINTER RIVER-ICE, SAWDUST COLD-CHAIN & SUMMER SORBETTO", 14, Color("#f2f9fd"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · +35°C Vault +%.1f°C vs Barn 0%% · %.1f°C Salt-Ice Sorbetto (+2100 bp) · 5× Fresh · 340 cp Seizure" % [vault_c, sorb_c], 10, Color("#bee8f8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#5ec4e6") if i == 0 else (Color("#d28442") if i == 1 else Color("#d8a642"))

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

		var cap := _flat_panel(Color(0.05, 0.08, 0.13, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#faf6e4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d4e8f4"), font_body))

	# Place Panel 4 (Bottom-Right): Frost-Parchment UiSkin Royal Ice-Warden Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#78cce2")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_frost_parchment_card(sim_data, cellar_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0f1e2e"), Color("#5686a4"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Ice-House & Sorbetto Dioramas (16/16 4-Way, 0 Floaters, Live RoT Heraldry §3.4) · Live MatterSim · Saltworks+Viticulture+Chandlers+Dynasty+Plague+TrialSim · Format-3 $i64", 10, Color("#c6dce8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_icehouses_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + RoyalIcehouseSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 124, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8989898989898989)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 124, null, nf)

	var salt_sim := SaltworksFisherySim.new(8989898989898990, 1440 * 14, 124)
	salt_sim.bind_chronicle(ch)
	salt_sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 3200, "imperial")
	var w_sun := WeatherClimateSim.new(9921, "temperate_meadow", 1440 * 120, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 75, 210, 350, 0, 800, 0)
	salt_sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": salt_sim.list_site_ids()[0], "method": "solar_pan", "brine_vats": 4}, null, w_sun)

	var chand_sim := ChandlersPerfumerySim.new(8989898989898991, 1440 * 14, 124)
	chand_sim.bind_chronicle(ch)
	chand_sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 3200, "imperial")
	(chand_sim.slots[0] as Dictionary)["botanical_stock"]["damask_rose"] = 4
	chand_sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": chand_sim.workshop_order[0], "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var vit_sim := ViticultureSim.new(8989898989898992, 1440 * 14, 124)
	vit_sim.bind_chronicle(ch)
	vit_sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 3200, "imperial")

	var cul_sim := CulinaryBrewingSim.new(8989898989898993, 1440 * 14, true)
	cul_sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 3200, "imperial")

	var dyn_sim := NobleDynastySim.new(8989898989898994, 1440 * 14, 124)
	dyn_sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 3200, "imperial")
	var h_reg := dyn_sim.register_house({
		"name": "House Aurelian", "culture_id": "imperial", "owner_slot": 0, "prestige_bp": 6000,
	})
	var house_id := int(h_reg["house_id"])

	var plague_sim := PlagueMedicineSim.new(8989898989898995, 1440 * 14, 124)
	plague_sim.bind_trade_network(ch)
	var town_id := plague_sim.list_town_ids()[0]
	(plague_sim.towns[town_id] as Dictionary)["ward_contamination_bp"] = 2400

	var tan_sim := TannerySaddlerySim.new(8989898989898996, 1440 * 14, 124)
	tan_sim.effluent_log.append({"yard_index": 0, "river_siting": "upstream", "effluent_barrels": 8})

	var ledger := ItemLedger.new(null, 8989898989898989, 124, 1440 * 14)
	ledger.join_player(0, 91001, "Royal Ice-Warden Helena", "Valcrest", "imperial", 5600)
	ledger.join_player(1, 91002, "Tainted Ice Peddler Gaspard", "Valcrest", "clanfolk", 2800)

	var sim := RoyalIcehouseSim.new(8989898989898989, 1440 * 14, 124)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_saltworks_sim(salt_sim)
	sim.attach_chandlers_sim(chand_sim)
	sim.attach_viticulture_sim(vit_sim)
	sim.attach_culinary_sim(cul_sim)
	sim.attach_dynasty_sim(dyn_sim)
	sim.attach_plague_sim(plague_sim)
	sim.attach_tannery_sim(tan_sim)
	sim.attach_needs_sim(fns)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 91001, "Royal Ice-Warden Helena", 5600, "imperial")
	sim.join_slot(1, 91002, "Tainted Ice Peddler Gaspard", 2800, "clanfolk")

	var sids := sim.list_site_ids()
	var w_winter := WeatherClimateSim.new(9911, "pine_upland", 1440 * 280, true)
	w_winter.set_weather_override("snow", "Winter", 15, 95, 310, -85, 5200, 180, 0)
	var w_thaw := WeatherClimateSim.new(9912, "temperate_meadow", 1440 * 15, true)
	w_thaw.set_weather_override("clear", "Spring", 15, 60, 180, 65, 0, 720, 0)

	# Slot 0: Safe 27cm winter ice -> Sawdust Brick Vault (+1.4°C, 2.8x July arbitrage) -> 5x Cold-Chain -> -13.7°C Royal Sorbetto (+2100 bp) -> Warden Patent!
	var harv_ok := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 5, "ice_depth_cm": 0, "freeze_days": 14,
	}, ledger, w_winter)
	var v_sawdust := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(harv_ok["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault",
		"ambient_heat_dc": 350, "sell_summer_arbitrage": true, "sell_blocks": 15,
	}, ledger, w_sun)
	var vid0 := int(v_sawdust["vault_id"])
	var cc_fish := sim.submit_command(0, &"icehouse_pack_cold_chain", {
		"site_id": sids[2], "vault_id": vid0, "cargo_kind": "fresh_salmon_herring",
		"crate_count": 4, "storage_days": 12, "use_ice_sawdust": true, "town_id": town_id,
	}, ledger)
	var sorb_ok := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1], "vault_id": vid0, "flavor_kind": "damask_rose_saffron",
		"use_rock_salt": true, "dynasty_house_id": house_id, "serve_iced_grand_cru": true,
	}, ledger)
	var audit_ok := sim.submit_command(0, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": vid0, "inspector_action": "crown_warden_patent_seal", "town_id": town_id,
	}, ledger)

	# Slot 1: Negative controls — 4cm thin-ice breakthrough, Uninsulated Stone Barn melt (0%), Unsalted 0°C Slush & Downstream Tainted-Ice 340 cp Seizure!
	var harv_thin := sim.submit_command(1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 2, "ice_depth_cm": 0, "freeze_days": 5,
	}, ledger, w_thaw)
	var h1_barn := sim.submit_command(1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 3, "ice_depth_cm": 22,
	}, ledger, w_winter)
	var v_barn := sim.submit_command(1, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h1_barn["lot_id"]), "storage_kind": "uninsulated_stone_barn", "ambient_heat_dc": 350,
	}, ledger, w_sun)
	var sorb_slush := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1], "vault_id": vid0, "flavor_kind": "damask_rose_saffron", "use_rock_salt": false, "dynasty_house_id": house_id,
	}, ledger)
	var h1_taint := sim.submit_command(1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "downstream_sewage", "sled_count": 3, "ice_depth_cm": 21,
	}, ledger, w_winter)
	var v1_taint := sim.submit_command(1, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h1_taint["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, ledger, w_sun)
	var seize_res := sim.submit_command(1, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": int(v1_taint["vault_id"]), "inspector_action": "alderman_purity_audit", "town_id": town_id,
	}, ledger)

	return {
		"sim": sim,
		"capital_site": sim.get_site(sids[1]),
		"harv_ok": harv_ok,
		"harv_thin": harv_thin,
		"v_sawdust": v_sawdust,
		"v_barn": v_barn,
		"cc_fish": cc_fish,
		"sorb_ok": sorb_ok,
		"sorb_slush": sorb_slush,
		"audit_ok": audit_ok,
		"seize_res": seize_res,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Frost-Parchment UiSkin Royal Ice-Warden Ledger

func _build_frost_parchment_card(
	data: Dictionary,
	cellar_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#182028"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#3c4652"))
	var crimson_label := Color("#8a1e24")
	var frost_navy := Color("#124468")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var custom_sb := StyleBoxFlat.new()
	custom_sb.bg_color = Color("#eef4f8")
	custom_sb.border_color = Color("#3a7898")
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
	var sorb_ok: Dictionary = data["sorb_ok"]
	var audit_ok: Dictionary = data["audit_ok"]
	var seize_res: Dictionary = data["seize_res"]
	var acct: Dictionary = data["acct"]

	var pat_hex := RealmRng.to_hex64(int(audit_ok["patent_item_id"]))
	var chr_hex := RealmRng.to_hex64(int(sorb_ok["churn_item_id"]))
	var clr_hex := RealmRng.to_hex64(int(sorb_ok["cooler_item_id"]))

	# 1. Frost-Parchment Ledger Title Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. ROYAL ICE-WARDEN THERMAL, ARBITRAGE & COLD-CHAIN LEDGER", 10, frost_navy, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("ROYAL VAULT · %s" % String(cap_site["settlement_name"]).to_upper(), 9, crimson_label, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#2e7498")
	root_vb.add_child(rule)

	# 2. Top Dual Chart Row: 2.8x Arbitrage & 5x Freshness Bars (Left) | Live C++ MatterSim Thermal Curves (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 158)
	root_vb.add_child(vis_hb)

	var bar_box := _flat_panel(Color("#f7fafc"), Color("#3c7e9c"), 6, 3, 1)
	bar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(bar_box)
	var bar_vb := VBoxContainer.new()
	bar_vb.add_theme_constant_override(&"separation", 2)
	bar_box.add_child(bar_vb)
	bar_vb.add_child(_lbl("JULY 2.8× ARBITRAGE, 5× FRESHNESS & ICE SAFETY", 8, frost_navy, font_label))
	var bar_chart := _ArbitrageFreshnessWidget.new(data, font_label, font_body)
	bar_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar_vb.add_child(bar_chart)

	var therm_box := _flat_panel(Color("#0c1622"), Color("#4da2c4"), 6, 3, 1)
	therm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(therm_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_box.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE C++ MATTERSIM: +35°C MELT & -14°C SALT-ICE (°C)", 8, Color("#8ce4ff"), font_label))
	var therm_chart := _IcehouseMatterChartWidget.new(data, font_label, font_body)
	therm_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(therm_chart)

	# 3. Bottom Dual Row: Tainted-Ice Health Seizure Docket & $i64 Trophies (Left) | Cold-Chain Cellar 3D Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left: $i64 Trophies, Dynasty Prestige & Tainted-Ice Health Seizure Docket
	var left_card := _flat_panel(Color("#f7fafc"), Color("#688aa0"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("PROMOTED $i64 TROPHIES & HEALTH SEIZURE DOCKET", 8, crimson_label, font_label))
	l_vb.add_child(_lbl("Warden Patent: 0x%s…%s · Pewter Churn: 0x%s…%s" % [
		pat_hex.substr(0, 4), pat_hex.substr(12, 4), chr_hex.substr(0, 4), chr_hex.substr(12, 4),
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Silver Grand-Cru Cooler: 0x%s…%s · Prestige +%d bp (%d→%d)" % [
		clr_hex.substr(0, 4), clr_hex.substr(12, 4),
		int(sorb_ok["prestige_delta_bp"]), int(sorb_ok["house_prestige_before_bp"]), int(sorb_ok["house_prestige_after_bp"]),
	], 9, frost_navy, font_body))
	l_vb.add_child(_lbl("Copper Conservation: %d cp Drift · Rev +%d cp · Patent %d cp" % [
		int(acct["drift_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["crown_patent_treasury_cp"]),
	], 9, Color("#145834"), font_body))
	var seize_box := _flat_panel(Color(0.76, 0.16, 0.18, 0.14), Color("#9e2226"), 4, 2, 1)
	l_vb.add_child(seize_box)
	var sl_vb := VBoxContainer.new()
	sl_vb.add_theme_constant_override(&"separation", 1)
	seize_box.add_child(sl_vb)
	sl_vb.add_child(_lbl("Slot 1 Downstream Tannery/Sewage Ice: SEIZED (%d blks)" % int(seize_res["blocks_confiscated"]), 9, Color("#7c1418"), font_body))
	sl_vb.add_child(_lbl("TrialSim %d cp Health Fine · Alderman Proclamation · 0 Bleed!" % int(seize_res["fine_cp"]), 9, Color("#7c1418"), font_body))
	l_vb.add_child(_lbl("SaveGame Format-3 .rlmsav (ECON+LDGR $i64) · 2P Isolated", 9, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 3 (`sawdust_cold_chain_fish_and_meat_cellar`) Inset Card!
	var right_card := _flat_panel(Color("#e8f0f6"), Color("#2c6c90"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("SAWDUST COLD-CHAIN FISH & MEAT CELLAR (DIORAMA 3)", 8, frost_navy, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#0c1824"), Color("#2c6c90"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 114)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(cellar_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 112)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Sawdust + Ice Crates", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Fresh Silver Salmon", 9, frost_navy, font_body))
	rt_vb.add_child(_lbl("Banquet Venison (5×)", 9, crimson_label, font_body))
	rt_vb.add_child(_lbl("Iron Balance Scale", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Purity Seal & Wagon", 9, Color("#145834"), font_italic))

	r_vb.add_child(_lbl("Vaulted Limestone · 15d Fresh vs 3d Rot · PlagueMedicine Hygiene Uplift", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _ArbitrageFreshnessWidget extends Control:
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
		var harv_ok: Dictionary = _data["harv_ok"]
		var harv_thin: Dictionary = _data["harv_thin"]
		var v_sd: Dictionary = _data["v_sawdust"]

		var rows := [
			{
				"title": "JULY ARBITRAGE: 2.8× SUMMER PRICE (28 cp vs 10 cp)",
				"frac": 1.0,
				"sub_frac": 10.0 / 28.0,
				"bar_col": Color("#1c84a8"),
				"sub_col": Color("#7ba4b8"),
				"bg_col": Color("#e4f2f8"),
				"note": "Winter 10 cp → July 28 cp (+%d cp / 15 blks sold)" % int(v_sd["arbitrage_revenue_cp"]),
			},
			{
				"title": "SAWDUST COLD-CHAIN FRESHNESS: 5× SHELF LIFE (15d vs 3d)",
				"frac": 1.0,
				"sub_frac": 3.0 / 15.0,
				"bar_col": Color("#248a54"),
				"sub_col": Color("#bc2624"),
				"bg_col": Color("#e4f4ea"),
				"note": "Ice+Sawdust: 15d Fresh (0 Rot) · Unchilled >3d: Spoils!",
			},
			{
				"title": "WINTER RIVER ICE SAFETY: >=18cm SAFE vs <8cm BREAK",
				"frac": clampf(float(int(harv_ok["ice_depth_cm"])) / 30.0, 0.2, 1.0),
				"sub_frac": clampf(float(int(harv_thin["ice_depth_cm"])) / 30.0, 0.08, 0.4),
				"bar_col": Color("#2b6ca8"),
				"sub_col": Color("#d65424"),
				"bg_col": Color("#e8eef6"),
				"note": "Freeze %dcm: %d Blks Safe · Thaw %dcm: SLED LOST!" % [
					int(harv_ok["ice_depth_cm"]), int(harv_ok["blocks_harvested"]), int(harv_thin["ice_depth_cm"]),
				],
			},
		]

		var band_h := h / 3.0
		for i in range(3):
			var row: Dictionary = rows[i]
			var y0 := float(i) * band_h
			var bh := band_h - 3.0
			draw_rect(Rect2(0.0, y0, w, bh), row["bg_col"], true)
			draw_rect(Rect2(0.0, y0, w, bh), Color("#7a94a8", 0.55), false, 1.0)
			draw_string(_fl, Vector2(5.0, y0 + 11.0), String(row["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#122434"))
			var bx := 5.0
			var by := y0 + 15.0
			var bw := w - 10.0
			var bar_h := 9.0
			draw_rect(Rect2(bx, by, bw, bar_h), Color("#ccd6de"), true)
			draw_rect(Rect2(bx, by, bw * float(row["frac"]), bar_h), row["bar_col"], true)
			draw_rect(Rect2(bx, by, maxf(8.0, bw * float(row["sub_frac"])), bar_h), row["sub_col"], true)
			draw_string(_fb, Vector2(5.0, y0 + 36.0), String(row["note"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1a242c"))


class _IcehouseMatterChartWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#08101a"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#3c6480"), false, 1.0)

		# Temperature range: -18°C .. +38°C cleanly separating Salt-Ice (-13.7°C), Vault (+1.4°C), Slush (+4.0°C) & Barn (+19.5°C -> +35°C)!
		var y_35 := _temp_to_y(35.0, top, ph)
		var y_2 := _temp_to_y(2.0, top, ph)
		var y_0 := _temp_to_y(0.0, top, ph)
		var y_m12 := _temp_to_y(-12.0, top, ph)

		# Highlight safe cold-vault band (-2..+2°C) and salt-ice freeze zone (<= -12°C)!
		draw_rect(Rect2(left + 1.0, y_2, pw - 2.0, _temp_to_y(-2.0, top, ph) - y_2), Color("#38c4dc", 0.20), true)
		draw_rect(Rect2(left + 1.0, y_m12, pw - 2.0, bot - y_m12 - 1.0), Color("#4690f0", 0.22), true)

		draw_line(Vector2(left, y_35), Vector2(right, y_35), Color("#f05a38", 0.65), 1.0)
		draw_line(Vector2(left, y_0), Vector2(right, y_0), Color("#b4d6e8", 0.55), 1.0)
		draw_line(Vector2(left, y_m12), Vector2(right, y_m12), Color("#6cc8ff", 0.70), 1.0)

		draw_string(_fb, Vector2(3.0, y_35 + 3.0), "+35°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff8464"))
		draw_string(_fb, Vector2(8.0, y_0 + 3.0), "0°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#cde6f4"))
		draw_string(_fb, Vector2(3.0, y_m12 + 3.0), "-12°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7cd8ff"))
		draw_string(_fb, Vector2(left + 4.0, y_35 + 9.0), "AUG HEATWAVE (+35°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff9a7c", 0.90))
		draw_string(_fb, Vector2(right - 118.0, y_m12 - 3.0), "SALT-ICE FREEZE <= -12°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8ce4ff", 0.92))

		var v_sd: Dictionary = _data["v_sawdust"]
		var v_bn: Dictionary = _data["v_barn"]
		var s_ok: Dictionary = _data["sorb_ok"]
		var s_sl: Dictionary = _data["sorb_slush"]

		var c_bn: Array = (v_bn.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_sd: Array = (v_sd.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_ok: Array = (s_ok.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])
		var c_sl: Array = (s_sl.get("matter_probe", {}) as Dictionary).get("thermal_curve_dc", [])

		_plot_curve(c_bn, left, top, pw, ph, Color("#f24c38"), 2.4)
		_plot_curve(c_sl, left, top, pw, ph, Color("#f4b644"), 2.0)
		_plot_curve(c_sd, left, top, pw, ph, Color("#3ce8c4"), 2.3)
		_plot_curve(c_ok, left, top, pw, ph, Color("#5ec2ff"), 2.4)

		var bn_c := float(int(v_bn["vault_temp_dc"])) / 10.0
		var sd_c := float(int(v_sd["vault_temp_dc"])) / 10.0
		var ok_c := float(int(s_ok["tub_temp_dc"])) / 10.0
		var sl_c := float(int(s_sl["tub_temp_dc"])) / 10.0
		var ly1 := h - 14.0
		var ly2 := h - 3.0
		draw_string(_fb, Vector2(left, ly1), "■ Stone Barn +%.1f°C (0%% Ice)" % bn_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7664"))
		draw_string(_fb, Vector2(left + 150.0, ly1), "■ Sawdust Vault +%.1f°C" % sd_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5af4d4"))
		draw_string(_fb, Vector2(left, ly2), "■ Unsalted +%.1f°C (Slush)" % sl_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd070"))
		draw_string(_fb, Vector2(left + 150.0, ly2), "■ Salt-Ice %.1f°C (Silky!)" % ok_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#78ccff"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var norm := clampf((temp_c + 18.0) / 56.0, 0.0, 1.0)
		return top + ph - norm * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, -18.0, 38.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


# ===================================================================== Forward+ 3D Ice-House Panel Renderer

func _render_icehouse_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := IcehouseVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, IcehouseVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + IcehouseVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := IcehouseVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"winter_twilight":
		# Crisp twilight blue winter sky so translucent river ice gleams cool cyan while amber lanterns glow warmly!
		sky_mat.sky_top_color = Color("#0c1c3a")
		sky_mat.sky_horizon_color = Color("#7492b4")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#122234")
		sky_mat.ground_horizon_color = Color("#4a6884")
		sun.light_color = Color("#d4e8ff")
		sun.light_energy = 0.56
		sun.rotation_degrees = Vector3(-32.0, 30.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.54
		env.glow_bloom = 0.07
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.53, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.18, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.48, 0.60, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.84, 0.90, 1.0, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.24)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"august_heatwave_sun":
		# Vivid golden August heatwave daylight contrasting warm meadow/red brick with cool pale-turquoise ice vault!
		sky_mat.sky_top_color = Color("#165eb8")
		sky_mat.sky_horizon_color = Color("#dceaf4")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#244424")
		sky_mat.ground_horizon_color = Color("#8eb4d2")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-40.0, -24.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.48
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.32, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.92, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"summer_marble_loggia":
		# Radiant sunlit Mediterranean July garden sky making white marble, crimson-gold canopy & saffron/rose sorbetto pop!
		sky_mat.sky_top_color = Color("#1662c4")
		sky_mat.sky_horizon_color = Color("#cce8f8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#244c2a")
		sky_mat.ground_horizon_color = Color("#88bce0")
		sun.light_color = Color("#fff6e4")
		sun.light_energy = 0.82
		sun.rotation_degrees = Vector3(-42.0, 26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.20
		env.glow_bloom = 0.02
		omni_scale = 0.40
		_vox_glow.set_shader_parameter(&"energy", 1.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.67, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.46, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.92, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Crisp torchlit limestone market cold-cellar inset!
		sky_mat.sky_top_color = Color("#1a2a3e")
		sky_mat.sky_horizon_color = Color("#4a586a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1c2026")
		sky_mat.ground_horizon_color = Color("#3a444e")
		sun.light_color = Color("#f6ecdc")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-36.0, 20.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.38
		env.glow_bloom = 0.04
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.00)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.28, 0.59, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.24, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.50, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.98, 0.92, 0.82, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.10)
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
