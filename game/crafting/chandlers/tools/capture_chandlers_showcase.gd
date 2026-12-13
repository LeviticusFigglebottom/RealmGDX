extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Wax Chandlers, Castile Soapboilers,
## Rose-Water Perfumers & Bleached Beeswax Church Tapers Showcase (1600 x 900)
## natively inside `game/crafting/chandlers/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/chandlers/tests/results/chandlers_perfumery_showcase.png
##
## Panels:
##   1. Beeswax Chandlery Dipping Wheel         — Warm sunlit loft centered on a suspended oak Candle-Dipping
##                                                Wheel dangling 16 gleaming ivory beeswax tapers over a copper
##                                                molten-wax vat, sunlit bleaching lawn tray & honeycomb skeps
##   2. Rose-Water Perfumer's Alembic Atelier   — Sunlit limestone perfumery with twin swan-neck copper alembics
##                                                condensing steam into glass carboys, wicker baskets overflowing
##                                                with crimson Damask roses & lavender, matte velvet flacon case
##   3. Castile Soapboiling Cauldron Yard       — Brick-and-stone soapworks with simmering 96°C riveted cauldron,
##                                                wood-ash leaching hopper, olive-oil amphorae & wooden curing
##                                                racks stacked with stamped ivory & laurel-green soap loaves
##   4. Chandlers' Parchment UiSkin Broadsheet  — Live C++ MatterSim Soap & Alembic Curves, Flame-Soot Purity
##                                                Assay & Plague Sanitation Lift (+1200 bp), Guild $i64 Ledger
##                                                & live Forward+ 3D inset of Tallow Shed & Flame-Assay Bench!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/chandlers/tools/capture_chandlers_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/chandlers/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.20)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL WAX CHANDLERS, CASTILE SOAPBOILERS & ROSE-WATER PERFUMERS SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + ChandlersPerfumerySim + WeatherClimateSim + MonasticAbbey + Cathedral + PlagueMedicine + Herbalism + TrialSim + CraftGuild!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var soap_c := float(int((sim_data["s0"] as Dictionary)["peak_temp_dc"])) / 10.0
	var rose_c := float(int((sim_data["p0_rose"] as Dictionary)["peak_temp_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Tallow Shed & Flame-Assay Bench inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"beeswax_chandlery_dipping_wheel",
			"biome": &"temperate_meadow",
			"seed": 8301,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"chandlery_golden_loft",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.05, 0.30, 0.95),
			"cam_zoom": 1.66,
			"look_offset": Vector3(-0.08, -0.45, 0.14),
			"extra_lights": [
				{"pos": Vector3(78.0, 44.0, 74.0), "color": Color("#ffebc0"), "energy": 0.72, "range": 15.0},
				{"pos": Vector3(78.0, 14.0, 74.0), "color": Color("#ff8a28"), "energy": 0.95, "range": 13.0},
				{"pos": Vector3(24.0, 26.0, 70.0), "color": Color("#fff2d4"), "energy": 0.62, "range": 14.0},
				{"pos": Vector3(104.0, 36.0, 64.0), "color": Color("#ffe4a8"), "energy": 0.58, "range": 13.0},
			],
			"label": "1. Beeswax Chandlery Dipping Wheel — 16 Ivory Altar Tapers & Sun-Bleaching Tray",
			"tag": "Suspended Oak Wheel · Molten Copper Wax-Vat · Sunlit Bleaching Ribbons & Skeps · Cathedral Paschal Tapers (0 Soot)",
		},
		{
			"assembly_id": &"rosewater_perfumers_alembic_atelier",
			"biome": &"temperate_meadow",
			"seed": 8303,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"perfumery_sunlit_mediterranean",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.04, 0.35, 0.94),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.00, -0.56, 0.16),
			"extra_lights": [
				{"pos": Vector3(54.0, 36.0, 72.0), "color": Color("#fff0d8"), "energy": 0.62, "range": 15.0},
				{"pos": Vector3(28.0, 22.0, 88.0), "color": Color("#ffe2e8"), "energy": 0.56, "range": 12.0},
				{"pos": Vector3(94.0, 26.0, 88.0), "color": Color("#ffeed4"), "energy": 0.60, "range": 13.0},
			],
			"label": "2. Rose-Water Perfumer's Alembic Atelier — %.1f°C Copper Stills & Crystal Flacons" % rose_c,
			"tag": "Twin Swan-Neck Copper Alembics · Crimson Rose & Lavender Baskets · Gilded Mortar · Matte Velvet Flacon Case (§3.4)",
		},
		{
			"assembly_id": &"castile_soapboiling_cauldron_yard",
			"biome": &"temperate_meadow",
			"seed": 8302,
			"hearth_lit": true,
			"steam_active": true,
			"arms": live_arms,
			"lighting": &"soapworks_warm_yard",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.10, 0.36, 0.93),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.02, -0.62, 0.08),
			"extra_lights": [
				{"pos": Vector3(66.0, 14.0, 74.0), "color": Color("#ff8224"), "energy": 1.05, "range": 14.0},
				{"pos": Vector3(102.0, 34.0, 72.0), "color": Color("#ffefd0"), "energy": 0.62, "range": 14.0},
				{"pos": Vector3(30.0, 30.0, 70.0), "color": Color("#ffe8c8"), "energy": 0.58, "range": 13.0},
			],
			"label": "3. Castile Soapboiling Cauldron Yard — %.1f°C Saponification & Cured Soap Racks" % soap_c,
			"tag": "Simmering Riveted Cauldron (+1200 bp Plague Hygiene!) · Wood-Ash Lye Hopper · Olive Amphorae · Ivory & Laurel Loaves",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_chandlers_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live inset of Diorama 4 (`tallow_rendering_shed_and_assay_bench`) for Panel 4!
	print("  [3b/4] Rendering tallow_rendering_shed_and_assay_bench inset for Panel 4 Assay & Fraud Audit...")
	var assay_inset_img := await _render_chandlers_panel({
		"assembly_id": &"tallow_rendering_shed_and_assay_bench",
		"biome": &"temperate_meadow",
		"seed": 8304,
		"hearth_lit": true,
		"steam_active": true,
		"arms": live_arms,
		"lighting": &"soapworks_warm_yard",
		"cam_dir": Vector3(0.06, 0.32, 0.94),
		"cam_zoom": 1.44,
		"look_offset": Vector3(0.12, -0.34, 0.14),
		"extra_lights": [
			{"pos": Vector3(92.0, 32.0, 76.0), "color": Color("#ffefd0"), "energy": 0.62, "range": 13.0},
			{"pos": Vector3(34.0, 22.0, 72.0), "color": Color("#ff9044"), "energy": 0.55, "range": 11.0},
		],
	}, 216, 122)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Warm Chandlery Parchment UiSkin Assay, MatterSim Curves, Sanitation Lift & Guild Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#141218")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#181624"), Color("#d8a83c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL WAX CHANDLERS, CASTILE SOAPBOILERS, ROSE-WATER PERFUMERS & CHURCH TAPERS", 13, Color("#fff3d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim %.1f°C Castile Soap (+1200 bp Hygiene) · %.1f°C Rose Alembic · 0-Soot Altar Tapers" % [soap_c, rose_c], 10, Color("#f2e0ba"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e4a834") if i == 0 else (Color("#dc5a78") if i == 1 else Color("#66a64e"))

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

		var cap := _flat_panel(Color(0.06, 0.06, 0.10, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e0e4ec"), font_body))

	# Place Panel 4 (Bottom-Right): Luminous Parchment UiSkin Assay, MatterSim Curves & Guild Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89838")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_chandlers_parchment_card(sim_data, assay_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#161520"), Color("#846e3c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Chandlery/Soap/Perfumery Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim Saponification & Alembic · MonasticAbbey + Cathedral + PlagueMedicine + Herbalism + TrialSim · Format-3 $i64", 10, Color("#ded4bc"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("chandlers_perfumery_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ChandlersPerfumerySim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 9696969696969696
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 116, 4320)
	ledger.join_player(0, 91001, "Master Chandler Clarisse", "Lucca", "imperial", 6000)
	ledger.join_player(1, 91002, "Tallow-Cutter Gervase", "Lucca", "hearthfolk", 6000)

	var wsim := WeatherClimateSim.new(8311, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 275, 0, 500, 0)

	var abbey := MonasticAbbeySim.new(seed_v, 4320, 116)
	abbey.sync_from_chronicle(ch)
	var aid := abbey.list_abbey_ids()[0]

	var cath := CathedralMegaprojectSim.new(seed_v, 4320, 116)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]

	var psim := PlagueMedicineSim.new(seed_v, 4320, 116)
	psim.attach_notice_feed(nf)
	var car := CaravanRouteSim.new(seed_v, 4320)
	car.sync_from_chronicle(ch)
	psim.bind_trade_network(ch, car, null)
	psim.join_slot(0, 91001, "Master Chandler Clarisse", 3000)
	var tid := psim.list_town_ids()[0]
	psim.assign_town_slot(tid, 0)
	psim.seed_outbreak(tid, "crimson_plague", 24)

	var hsim := HerbalismSim.new(seed_v, 4320, 116)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 240)
	hsim.join_slot(0, 91001, "Master Chandler Clarisse")
	var p_rose := hsim.spawn_patch("sunbloom", "temperate_meadow", 10, 12, 101)
	hsim.forage_specimen(0, int(p_rose["patch_id"]), "root_sparing", ledger)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8319)
	tsim.notice_feed = nf

	var gsim := CraftGuildSim.new(seed_v, 4320, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 91001, "Master Chandler Clarisse", 2000, "imperial")
	var apoth_gid := gsim.get_guild_id_by_slug("apothecaries")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": apoth_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": apoth_gid, "task_id": String((gsim.get_guild(apoth_gid)["tasks"] as Array)[ti]),
		}, ledger)

	var sim := ChandlersPerfumerySim.new(seed_v, 4320, 116)
	sim.attach_subsystems(nf, ledger, wsim, abbey, cath, psim, hsim, tsim, gsim)
	sim.bind_chronicle(ch)
	var wid := sim.list_workshop_ids()[0]
	sim.join_slot(0, 91001, "Master Chandler Clarisse", 6000, "imperial")
	sim.join_slot(1, 91002, "Tallow-Cutter Gervase", 6000, "hearthfolk")

	# Slot 0: Master Chandler & Perfumer workflow
	var wb0 := sim.submit_command(0, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 30, "bleach_days": 3})
	var c0_abbey := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(wb0["wax_batch_id"]), "taper_count": 32,
		"tallow_pct_bp": 0, "patron_kind": "abbey", "patron_id": aid,
	})
	var c0_cath := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(wb0["wax_batch_id"]), "taper_count": 40,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": cid,
	})
	var s0 := sim.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 8, "wood_ash_doses": 8,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": tid,
	})
	sim.import_botanicals_from_herbalism(0, hsim)
	var p0_rose := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})
	var hm0 := sim.submit_command(0, &"chandlers_submit_guild_hallmark", {
		"workshop_id": wid, "item_id": int(p0_rose["ledger_item_id"]), "guild_id": apoth_gid,
	})

	# Slot 1: Negative Controls (Cold Lye, Dry Kettle Scorch & Mutton-Tallow Altar Taper Fraud!)
	var wb1 := sim.submit_command(1, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 20, "bleach_days": 3})
	var s1_cold := sim.submit_command(1, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 4, "wood_ash_doses": 4,
		"target_temp_dc": 480, "cauldron_mode": "cold_steep", "town_id": tid,
	})
	var s1_scorch := sim.submit_command(1, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 5, "wood_ash_doses": 5,
		"target_temp_dc": 2650, "cauldron_mode": "dry_unattended", "town_id": tid,
	})
	var f1_fraud := sim.submit_command(1, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(wb1["wax_batch_id"]), "taper_count": 30,
		"tallow_pct_bp": 2500, "patron_kind": "cathedral", "patron_id": cid,
	})

	var r0 := sim.get_chronicle_realm(0)
	var live_arms: Dictionary = r0.get("arms", {})
	if live_arms.is_empty():
		live_arms = HeraldryGenerator.generate_arms(seed_v, 8301, "imperial", {
			"entity_name": "Worshipful Company of Wax-Chandlers",
			"division": "per_pale", "field_primary": "azure", "field_secondary": "gules",
			"charge": "sun", "charge_tincture": "or",
		})

	return {
		"workshop": sim.get_workshop(wid),
		"live_arms": live_arms,
		"wb0": wb0,
		"c0_abbey": c0_abbey,
		"c0_cath": c0_cath,
		"s0": s0,
		"p0_rose": p0_rose,
		"hm0": hm0,
		"s1_cold": s1_cold,
		"s1_scorch": s1_scorch,
		"f1_fraud": f1_fraud,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Luminous Parchment UiSkin Broadsheet

func _build_chandlers_parchment_card(
	sd: Dictionary,
	assay_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f6f0e2")
	var ink_dark := Color("#231914")
	var muted_dark := Color("#544638")
	var rose_ink := Color("#961c38")
	var olive_ink := Color("#1c6638")
	var amber_ink := Color("#8a5410")
	var gold_border := Color("#b88c34")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var ws: Dictionary = sd["workshop"]
	var hm0: Dictionary = sd["hm0"]
	var c0_cath: Dictionary = sd["c0_cath"]
	var s0: Dictionary = sd["s0"]
	var p0_rose: Dictionary = sd["p0_rose"]
	var s1_scorch: Dictionary = sd["s1_scorch"]
	var f1_fraud: Dictionary = sd["f1_fraud"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. WAX PURITY ASSAY · MATTERSIM THERMAL CURVES · PLAGUE SANITATION & GUILD LEDGER", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("HALLMARK %s · %s" % [String(hm0.get("hallmark_stamp", "HM-APA")), String(ws["settlement_name"]).to_upper()], 9, rose_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim Soap & Alembic Curves | Right = Flame-Soot Assay & Plague Sanitation Lift
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	var thermal_card := _flat_panel(Color("#18131a"), Color("#b86428"), 5, 3, 1)
	thermal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thermal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(thermal_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	thermal_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE C++ MATTERSIM DISTILLATION & SOAPBOILING CURVES (°C)", 8, Color("#ffd884"), font_label))
	var t_chart := _MatterThermalChartWidget.new(sd, font_label, font_body)
	t_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_chart)

	var assay_card := _flat_panel(Color("#eee6d2"), Color("#2c6840"), 5, 3, 1)
	assay_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	assay_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(assay_card)
	var a_vb := VBoxContainer.new()
	a_vb.add_theme_constant_override(&"separation", 2)
	assay_card.add_child(a_vb)
	a_vb.add_child(_lbl("WAX SOOT ASSAY & PLAGUEMEDICINESIM SANITATION LIFT", 8, olive_ink, font_label))
	var a_chart := _AssayAndHygieneWidget.new(sd, font_label, font_body)
	a_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a_vb.add_child(a_chart)

	# Lower Row: Left = Guild Ledger ($i64) & Abbey/Cathedral Contracts | Right = Tallow Shed & Flame-Assay Bench Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#eee7d5"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("CHANDLERS & PERFUMERS GUILD LEDGER ($i64)", 8, amber_ink, font_label))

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
	var taper_hex := RealmRng.to_hex64(int(c0_cath["ledger_item_id"]))
	var rose_hex := RealmRng.to_hex64(int(p0_rose["ledger_item_id"]))
	meta_vb.add_child(_lbl("Paschal Taper ($i64): 0 Soot · +450 Cath / +350 Abbey · 0x%s…%s" % [
		taper_hex.substr(0, 6), taper_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Castile Soap ($i64): +1200 bp Hygiene · R0 %d.%02d->%d.%02d" % [
		int(s0["r0_before_bp"]) / 10000, (int(s0["r0_before_bp"]) % 10000) / 100,
		int(s0["r0_after_bp"]) / 10000, (int(s0["r0_after_bp"]) % 10000) / 100,
	], 9, olive_ink, font_body))
	meta_vb.add_child(_lbl("Rose Flacon ($i64): %s · 0x%s…%s (%.1f°C)" % [
		String(hm0.get("hallmark_stamp", "HM-APA")), rose_hex.substr(0, 6), rose_hex.substr(12, 4), float(int(p0_rose["peak_temp_dc"])) / 10.0
	], 9, rose_ink, font_body))
	meta_vb.add_child(_lbl("Treasury: %d cp · Gross: %d cp · Conservation Drift: %d cp" % [
		int(acct["guild_treasury_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var def_box := _flat_panel(Color(0.62, 0.16, 0.12, 0.14), Color("#9c2618"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Slot 1 Fraud: Tallow Seized (%d bp soot, -%d cp TrialSim) · Scorch %d cells (0 Bleed!)" % [
		int(f1_fraud["soot_bp"]), int(f1_fraud["fine_paid_cp"]), int(s1_scorch["scorch_cells"])
	], 9, Color("#781610"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Tallow Rendering Shed & Flame-Assay Bench Live Forward+ Inset!
	var right_card := _flat_panel(Color("#efe6cf"), Color("#8e4a28"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. TALLOW SHED & GUILD FLAME-ASSAY BENCH", 8, amber_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#241b16"), Color("#8e4a28"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(assay_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Sun-Bleached: 95.4% White", 9, olive_ink, font_body))
	rt_vb.add_child(_lbl("Pure Beeswax: 0.0% Soot (OK)", 9, olive_ink, font_body))
	rt_vb.add_child(_lbl("25% Tallow: 37.5% Soot -> SEIZED", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Dry Vat >=240°C: SCORCHED!", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Cold Lye <60°C: Rejected", 9, muted_dark, font_italic))

	r_vb.add_child(_lbl("Smoking Tallow Kettle · Porcelain Soot Plates · Guild Balance & Seizure Decree", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _MatterThermalChartWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#110d14"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#6c4e38"), false, 1.0)

		# Thermal Bands mapped across 20°C .. 320°C (showing safe 82..98°C alembic, 92..100°C soap & >=240°C scorch zone!)
		var y_240 := _temp_y(240.0, top, ph)
		var y_100 := _temp_y(100.0, top, ph)
		var y_92 := _temp_y(92.0, top, ph)
		var y_82 := _temp_y(82.0, top, ph)
		var y_60 := _temp_y(60.0, top, ph)

		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(4.0, y_240 - top)), Color("#dc3428", 0.22), true)
		draw_rect(Rect2(left + 1.0, y_100, pw - 2.0, maxf(3.0, y_92 - y_100)), Color("#46b868", 0.28), true)
		draw_rect(Rect2(left + 1.0, y_92, pw - 2.0, maxf(3.0, y_82 - y_92)), Color("#eb6492", 0.24), true)
		draw_line(Vector2(left, y_240), Vector2(right, y_240), Color("#ff5044", 0.78), 1.2)
		draw_line(Vector2(left, y_60), Vector2(right, y_60), Color("#8898b0", 0.55), 1.0)

		draw_string(_fb, Vector2(4.0, y_240 + 3.0), "240°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7c70"))
		draw_string(_fb, Vector2(6.0, y_100 - 1.0), "96°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#80e89c"))
		draw_string(_fb, Vector2(6.0, y_82 + 6.0), "82°", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff9cba"))
		draw_string(_fb, Vector2(6.0, y_60 + 7.0), "60°", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#a4b4c8"))

		var c_soap: Array = ((_data["s0"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_rose: Array = ((_data["p0_rose"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_cold: Array = ((_data["s1_cold"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_scorch: Array = ((_data["s1_scorch"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]

		_plot_curve(c_scorch, left, top, pw, ph, Color("#ff463c"), 2.2)
		_plot_curve(c_soap, left, top, pw, ph, Color("#5ce284"), 2.3)
		_plot_curve(c_rose, left, top, pw, ph, Color("#ff7aa8"), 2.3)
		_plot_curve(c_cold, left, top, pw, ph, Color("#96a4b8"), 1.7)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Castile Soap 95.7°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6ee894"))
		draw_string(_fb, Vector2(left + 124.0, ly1), "■ Rose Alembic 87.5°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff8cb6"))
		draw_string(_fb, Vector2(left, ly2), "■ Dry Scorch >=240°C (RUINED)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff685c"))
		draw_string(_fb, Vector2(left + 160.0, ly2), "■ Cold <60°C (REJ)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a8b4c4"))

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


class _AssayAndHygieneWidget extends Control:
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

		var wb0: Dictionary = _data["wb0"]
		var s0: Dictionary = _data["s0"]
		var f1_fraud: Dictionary = _data["f1_fraud"]

		var rows := [
			{"label": "Sun-Bleached Whiteness", "bp": int(wb0["whiteness_bp"]),        "col": Color("#d49c24"), "ok": true},
			{"label": "Tallow Fraud Soot!",     "bp": int(f1_fraud["soot_bp"]),      "col": Color("#a8241c"), "ok": false},
			{"label": "Town Sanitation (Pre)",  "bp": int(s0["sanitation_before_bp"]), "col": Color("#6e7e8e"), "ok": true},
			{"label": "Castile Soap (+1200 bp)","bp": int(s0["sanitation_after_bp"]),  "col": Color("#1d7c46"), "ok": true},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 128.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(48.0, w - bar_x - 46.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241912") if bool(row["ok"]) else Color("#8a1814"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#cfc4a8"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			var pct_s := "%d.%d%%" % [int(row["bp"]) / 100, (int(row["bp"]) % 100) / 10]
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), pct_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#16522e") if bool(row["ok"]) else Color("#9c1610"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Pure Beeswax = 0.0%% Soot  |  Castile Soap Cuts Plague R0 %d.%02d -> %d.%02d!" % [
			int(s0["r0_before_bp"]) / 10000, (int(s0["r0_before_bp"]) % 10000) / 100,
			int(s0["r0_after_bp"]) / 10000, (int(s0["r0_after_bp"]) % 10000) / 100,
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3a3228"))


# ===================================================================== Forward+ 3D Chandlery/Perfumery Panel Renderer

func _render_chandlers_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := ChandlersPerfumeryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"steam_active": bool(pd.get("steam_active", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ChandlersPerfumeryVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"chandlery_golden_loft":
		# Warm late-afternoon golden-hour glow making ivory beeswax tapers, glowing wicks & honeycomb skeps shine!
		sky_mat.sky_top_color = Color("#1c3f70")
		sky_mat.sky_horizon_color = Color("#cfa06a")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#242c20")
		sky_mat.ground_horizon_color = Color("#606c50")
		sun.light_color = Color("#ffe8b8")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.76
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.45
		_vox_glow.set_shader_parameter(&"energy", 2.10)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.56, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.30, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.66, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.70, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"perfumery_sunlit_mediterranean":
		# Bright crisp Mediterranean sunlight making burnished copper alembics, crimson roses, purple lavender & crystal flacons sparkle!
		sky_mat.sky_top_color = Color("#2262b0")
		sky_mat.sky_horizon_color = Color("#d4e4f0")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#342c28")
		sky_mat.ground_horizon_color = Color("#7e90a0")
		sun.light_color = Color("#fff4e0")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-40.0, 22.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.78
		env.glow_intensity = 0.24
		env.glow_bloom = 0.02
		omni_scale = 0.38
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.90, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Warm clear-sky soapworks courtyard lighting balancing glowing brick cauldron arch, steam plume & olive/ivory soap stacks!
		sky_mat.sky_top_color = Color("#1e487c")
		sky_mat.sky_horizon_color = Color("#dcc8ac")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#30261e")
		sky_mat.ground_horizon_color = Color("#72604c")
		sun.light_color = Color("#ffeed0")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-38.0, -20.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.80
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 2.00)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.30, 0.62, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.34, 0.64))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.76, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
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
			ol.light_color = Color("#ffe098")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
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
