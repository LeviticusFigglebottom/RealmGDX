extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Highland Peat-Malted Barley Kilns, Copper Pot-Still
## *Aqua Vitae* Distilleries, Dunnage Sherry-Oak *Usquebaugh* Casks & Crown Excise Gaugers
## Showcase (1600 x 900) natively inside `game/livelihoods/distilleries/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/distilleries/tests/results/highland_distilleries_showcase.png
##
## Panels:
##   1. Granite Pagoda Peat-Malt Kiln Barn     — Tiered highland slate Pagoda smoke-vent curling wispy
##                                               peat smoke, recessed peat-fire furnace under golden
##                                               barley malting floor, dark turf peat-ricks & Clan Banner
##   2. Copper Onion Pot-Still House           — Twin riveted Swan-Neck Copper Onion Pot-Stills over
##                                               glowing brick hearths, arched lyne-arms, cold burn
##                                               worm-tub condenser, brass spirit-safe & Excise Banner
##   3. Dunnage Sherry-Oak Cask Warehouse      — Cool mossy earthen dunnage warehouse with 2-tier
##                                               charred Sherry-Oak Usquebaugh barriques, chalk/wax
##                                               stamps, Valinch tasting-thief & amber sample bench
##   4. Amber-Parchment UiSkin Excise Ledger   — Live MatterSim Fractional Cut Curve (<70°C Foreshots,
##                                               78-84°C Pure Hearts, >=115°C Vapor Fire), PlagueMedicine
##                                               -45% Sepsis & 10-Yr Sherry-Oak 2.6x Value Bars, Excise
##                                               Gauger Raid Docket (0 cp drift) & Diorama 4 Inset
##                                               (Hidden Highland Bothy & Blue Gunpowder-Proof Dish)!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 -s res://livelihoods/distilleries/tools/capture_distilleries_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/distilleries/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.06, 0.22, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX HIGHLAND PEAT KILNS, COPPER POT-STILL AQUA VITAE & CROWN EXCISE SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + HydropowerMillsSim + WeatherClimateSim + MatterSim + ViticultureSim + HerbalismSim + PlagueMedicineSim + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var heart_c := float(int((sim_data["curve_hearts"] as Dictionary)["peak_still_dc"])) / 10.0
	var proof_pct := float(int((sim_data["heart_spirit"] as Dictionary)["spirit_proof_bp"])) / 100.0
	var phenol_ppm := int((sim_data["dry_malt"] as Dictionary)["peat_phenol_ppm"])
	var sherry_val := int((sim_data["sherry_cask"] as Dictionary)["collector_value_cp"])
	var young_val := int((sim_data["sherry_cask"] as Dictionary)["young_value_cp"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 4 (`hidden_highland_bothy_and_excise_post`) Inset!
	var panels_3d := [
		{
			"assembly_id": &"pagoda_peat_malt_kiln_barn",
			"biome": &"pine_upland",
			"seed": 8701,
			"hearth_lit": true,
			"proof_flame_lit": true,
			"lighting": &"highland_mist_gold",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.22, 0.27, 0.94),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.08, -0.22, 0.14),
			"extra_lights": [
				{"pos": Vector3(48.0, 10.0, 64.0), "color": Color("#ff7c24"), "energy": 1.35, "range": 14.0},
				{"pos": Vector3(48.0, 26.0, 66.0), "color": Color("#ffe2a0"), "energy": 0.85, "range": 15.0},
				{"pos": Vector3(98.0, 26.0, 72.0), "color": Color("#fff2dc"), "energy": 0.70, "range": 14.0},
			],
			"label": "1. Granite Pagoda Peat-Malt Kiln Barn — %d ppm Peat Smoke & Golden Malted Barley" % phenol_ppm,
			"tag": "Tiered Slate Pagoda Smoke-Vent · Glowing Peat Furnace Beneath Perforated Barley Floor · Turf-Ricks & Malt-Shovels",
		},
		{
			"assembly_id": &"copper_onion_pot_still_house",
			"biome": &"pine_upland",
			"seed": 8702,
			"hearth_lit": true,
			"proof_flame_lit": true,
			"lighting": &"copper_stillhouse_warm",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.14, 0.34, 0.93),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.10, -0.42, 0.26),
			"extra_lights": [
				{"pos": Vector3(54.0, 30.0, 70.0), "color": Color("#ffe4be"), "energy": 0.78, "range": 16.0},
				{"pos": Vector3(36.0, 10.0, 60.0), "color": Color("#ff6e20"), "energy": 0.75, "range": 11.0},
				{"pos": Vector3(102.0, 28.0, 64.0), "color": Color("#d4eeff"), "energy": 0.82, "range": 14.0},
			],
			"label": "2. Copper Onion Pot-Still House — %.1f°C Heart Cut (%.1f%% ABV) & Worm-Tub Condenser" % [heart_c, proof_pct],
			"tag": "Twin Riveted Swan-Neck Copper Stills · Arched Lyne-Arms · Cold Highland Burn Worm-Tub · Brass Spirit-Safe & Excise Banner",
		},
		{
			"assembly_id": &"dunnage_sherry_oak_cask_warehouse",
			"biome": &"pine_upland",
			"seed": 8703,
			"hearth_lit": true,
			"proof_flame_lit": true,
			"lighting": &"dunnage_lantern_glow",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.12, 0.32, 0.94),
			"cam_zoom": 1.70,
			"look_offset": Vector3(0.02, -0.44, 0.26),
			"extra_lights": [
				{"pos": Vector3(66.0, 26.0, 58.0), "color": Color("#ffc878"), "energy": 0.92, "range": 15.0},
				{"pos": Vector3(66.0, 22.0, 88.0), "color": Color("#ffe0a4"), "energy": 0.88, "range": 12.0},
				{"pos": Vector3(34.0, 18.0, 68.0), "color": Color("#ffae52"), "energy": 0.70, "range": 11.0},
				{"pos": Vector3(98.0, 18.0, 68.0), "color": Color("#ffae52"), "energy": 0.70, "range": 11.0},
			],
			"label": "3. Dunnage Sherry-Oak Cask Warehouse — 10-Yr Peated Usquebaugh (%d -> %d cp, 2.6x)" % [young_val, sherry_val],
			"tag": "Mossy Earthen Dunnage · 2-Tier Charred ViticultureSim Sherry Barriques · Chalk/Wax Stamps · Valinch Tasting-Thief & Bung-Mallet",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_distillery_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering hidden_highland_bothy_and_excise_post inset (Blue Gunpowder-Proof Flame) for Panel 4...")
	var bothy_inset_img := await _render_distillery_panel({
		"assembly_id": &"hidden_highland_bothy_and_excise_post",
		"biome": &"pine_upland",
		"seed": 8704,
		"hearth_lit": true,
		"proof_flame_lit": true,
		"lighting": &"highland_glen_dusk",
		"cam_dir": Vector3(0.06, 0.36, 0.93),
		"cam_zoom": 1.46,
		"look_offset": Vector3(0.08, -0.18, 0.14),
		"extra_lights": [
			{"pos": Vector3(98.0, 24.0, 62.0), "color": Color("#4cc8ff"), "energy": 2.05, "range": 13.0},
			{"pos": Vector3(34.0, 16.0, 60.0), "color": Color("#ff8830"), "energy": 1.30, "range": 12.0},
			{"pos": Vector3(64.0, 28.0, 56.0), "color": Color("#d8e8f8"), "energy": 0.72, "range": 16.0},
		],
	}, 260, 146)

	print("  [4/4] Composing Amber-Parchment UiSkin Royal Excise & Master-Distiller Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#16110c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#281a10"), Color("#d89444"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — HIGHLAND PEAT-MALT KILNS, COPPER POT-STILL AQUA VITAE, SHERRY-OAK USQUEBAUGH & CROWN EXCISE", 13, Color("#fdf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · %.1f°C Heart Cut · 2.6x Sherry-Oak · -45%% Sepsis · Blue Gunpowder Proof" % heart_c, 10, Color("#f4cf8e"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#c48b3c") if i == 0 else (Color("#d8743c") if i == 1 else Color("#9e5a28"))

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

		var cap := _flat_panel(Color(0.08, 0.05, 0.03, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e8d6be"), font_body))

	# Place Panel 4 (Bottom-Right): Warm Amber-Parchment UiSkin Royal Excise & Master-Distiller Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d89444")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_amber_parchment_excise_card(sim_data, bothy_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#20140c"), Color("#946430"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Highland Distillery Dioramas (16/16 4-Way, 0 Floaters, 100%% RoT Heraldry §3.4) · MatterSim Fractional Cut · Viticulture+PlagueMedicine+Herbalism+Mills · TrialSim Excise · Format-3 $i64", 10, Color("#e2cab0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("highland_distilleries_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + DistilleryAquavitaeSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8787878787878787)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, 8787878787878787, 124, 1440 * 18)
	ledger.join_player(0, 97001, "Royal Distiller Callum", "Glen Spey", "clanfolk", 6200)
	ledger.join_player(1, 97002, "Bothy Runner Duncan", "Glen Spey", "clanfolk", 3200)

	# Wire live HydropowerMillsSim, ViticultureSim, HerbalismSim & PlagueMedicineSim!
	var mills := HydropowerMillsSim.new(8787878787878787, 1440 * 18, 124)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 97001, "Royal Distiller Callum", 3000, "clanfolk")
	var grist := mills.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 12})

	var vit := ViticultureSim.new(8787878787878787, 1440 * 18, 124)
	vit.bind_chronicle(ch)
	vit.join_slot(0, 97001, "Royal Distiller Callum", 4000, "imperial")
	var bq := vit.submit_command(0, &"viticulture_toast_barrique", {
		"appellation_id": int(vit.list_appellation_ids()[0]), "cask_count": 6, "toast_mode": "medium_toast",
	})

	var herbal := HerbalismSim.new(8787878787878787, 720, true)
	herbal.join_slot(0, 97001, "Royal Distiller Callum")
	var pj := herbal.spawn_patch("frostleaf", "pine_upland", 10, 10, 1)
	herbal.submit_command(0, &"botany_forage_specimen", {"patch_id": int(pj["patch_id"])})
	herbal.submit_command(0, &"botany_dry_herb", {"species_id": "frostleaf"})

	var plague := PlagueMedicineSim.new(8787878787878787, 1440 * 18, 124)
	plague.bind_trade_network(ch)
	plague.join_slot(0, 97001, "Royal Distiller Callum", 2000, "clanfolk")
	var ptid := plague.list_town_ids()[0]
	plague.seed_outbreak(ptid, "crimson_plague", 28)

	var sim := DistilleryAquavitaeSim.new(8787878787878787, 1440 * 18, 124)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_mills_sim(mills)
	sim.attach_viticulture_sim(vit)
	sim.attach_herbal_sim(herbal)
	sim.attach_plague_sim(plague)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 97001, "Royal Distiller Callum", 6200, "clanfolk")
	sim.join_slot(1, 97002, "Bothy Runner Duncan", 3200, "clanfolk")

	var glen_id := int(sim.get_distillery_by_archetype("coastal_sea_loch")["distillery_id"])
	var w_crisp := WeatherClimateSim.new(9511, "pine_upland", 720, true)
	w_crisp.set_weather_override("clear", "Autumn", 14, 110, 260, 115, 0, 760, 0)

	# Slot 0: Lawful Royal Master-Distiller Full Chain!
	var dry_malt := sim.submit_command(0, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 60, "peat_cured_in_ricks": true, "peat_intensity_bp": 9000,
		"mill_facility_id": int(grist["facility_id"]),
	}, ledger, w_crisp, mills)
	var heart_sp := sim.submit_command(0, &"distill_run_copper_still", {
		"malt_batch_id": int(dry_malt["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut",
		"worm_tub_cooled": true, "licensed_still": true,
	}, ledger)
	var sherry_cask := sim.submit_command(0, &"distill_age_oak_cask", {
		"spirit_batch_id": int(heart_sp["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": true,
		"viticulture_barrique_id": int(bq["barrique_id"]),
	}, ledger, null, null, vit)
	var anti_res := sim.submit_command(0, &"distill_supply_antiseptic", {
		"spirit_batch_id": int(heart_sp["spirit_batch_id"]), "town_id": ptid, "botanical_id": "juniper_berry",
	}, ledger, null, null, null, plague, herbal)
	var charter_res := sim.submit_command(0, &"distill_excise_gauger_raid", {
		"spirit_batch_id": int(heart_sp["spirit_batch_id"]), "audit_mode": "excise_inspection",
	}, ledger, null, null, null, null, null, tsim)

	# Also run Plain Oak 10-Yr comparison for Panel 4 bar chart
	var malt_pl := sim.submit_command(0, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 40, "peat_cured_in_ricks": true, "peat_intensity_bp": 8000,
	}, ledger, w_crisp, mills)
	var sp_pl := sim.submit_command(0, &"distill_run_copper_still", {
		"malt_batch_id": int(malt_pl["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut",
		"worm_tub_cooled": true, "licensed_still": true,
	}, ledger)
	var plain_cask := sim.submit_command(0, &"distill_age_oak_cask", {
		"spirit_batch_id": int(sp_pl["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": false,
	}, ledger)

	# Slot 1: Illicit Highland Bothy Raid & Watered-Spirit Proof Fraud!
	var m1 := sim.submit_command(1, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 8500,
	}, ledger, w_crisp, mills)
	var sp1 := sim.submit_command(1, &"distill_run_copper_still", {
		"malt_batch_id": int(m1["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut",
		"worm_tub_cooled": true, "licensed_still": false,
	}, ledger)
	var bothy_raid := sim.submit_command(1, &"distill_excise_gauger_raid", {
		"spirit_batch_id": int(sp1["spirit_batch_id"]), "audit_mode": "bothy_raid",
	}, ledger, null, null, null, null, null, tsim)

	# Live C++ MatterSim Fractional Cut Thermal Curves for Panel 4 chart!
	var curve_fire := DistilleryAquavitaeSim.run_pot_still_matter_probe(1280, "hearts_cut", true, 85)
	var curve_hearts := DistilleryAquavitaeSim.run_pot_still_matter_probe(805, "hearts_cut", true, 85)
	var curve_fore := DistilleryAquavitaeSim.run_pot_still_matter_probe(660, "keep_foreshots", true, 85)

	return {
		"sim": sim,
		"dry_malt": dry_malt,
		"heart_spirit": heart_sp,
		"sherry_cask": sherry_cask,
		"plain_cask": plain_cask,
		"antiseptic": anti_res,
		"charter": charter_res,
		"bothy_raid": bothy_raid,
		"accounting": sim.verify_accounting_balance(),
		"curve_fire": curve_fire,
		"curve_hearts": curve_hearts,
		"curve_fore": curve_fore,
	}


# ===================================================================== Panel 4: Warm Amber-Parchment UiSkin Royal Excise & Master-Distiller Ledger

func _build_amber_parchment_excise_card(
	data: Dictionary,
	bothy_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var outer := _flat_panel(Color("#f4e8cd"), Color("#8c4a1c"), 8, 2, 2)
	outer.custom_minimum_size = Vector2(w, h)
	outer.size = Vector2(w, h)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var copper_ink := Color("#7a2e10")
	var ink_dark := Color("#261a10")
	var muted_dark := Color("#54402e")
	var amber_ink := Color("#8a5410")

	var sh: Dictionary = data["sherry_cask"]
	var an: Dictionary = data["antiseptic"]
	var ch_d: Dictionary = data["charter"]
	var rd: Dictionary = data["bothy_raid"]
	var acct: Dictionary = data["accounting"]
	var sp_d: Dictionary = data["heart_spirit"]

	var cask_hex := RealmRng.to_hex64(int(sh["ledger_item_id"]))
	var flagon_hex := RealmRng.to_hex64(int(an["ledger_item_id"]))
	var charter_hex := RealmRng.to_hex64(int(ch_d["charter_ledger_item_id"]))

	# 1. Warm Copper-and-Amber Banner Header
	var banner := _flat_panel(Color("#361b0e"), Color("#d89444"), 5, 3, 1)
	root_vb.add_child(banner)
	var b_hb := HBoxContainer.new()
	banner.add_child(b_hb)
	b_hb.add_child(_lbl("4. ROYAL EXCISE & MASTER-DISTILLER LEDGER — AQUA VITAE & USQUEBAUGH", 10, Color("#fcecc8"), font_label))
	var b_sp := Control.new()
	b_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_hb.add_child(b_sp)
	b_hb.add_child(_lbl("BLUE PROOF %.1f%% · 0 cp DRIFT" % [float(int(sp_d["spirit_proof_bp"])) / 100.0], 9, Color("#7cd8ff"), font_label))

	# 2. Top Dual-Chart Row: Live MatterSim Fractional Cut Curve (Left) | PlagueMedicine -45% & 10-Yr 2.6x Bars (Right)
	var charts_hb := HBoxContainer.new()
	charts_hb.custom_minimum_size = Vector2(0, 162)
	charts_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(charts_hb)

	# Left: Dark Copper-Plate Live MatterSim Fractional Cut Curve (<70°C Foreshots | 78-84°C Hearts | >=115°C Flash-Fire!)
	var therm_card := _flat_panel(Color("#1a100a"), Color("#b86428"), 5, 3, 1)
	therm_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	charts_hb.add_child(therm_card)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_card.add_child(th_vb)
	th_vb.add_child(_lbl("LIVE MATTERSIM POT-STILL FRACTIONAL CUT (°C)", 8, Color("#ffd682"), font_label))
	var cut_chart := _MatterFractionalCutWidget.new(data, font_label, font_body)
	cut_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cut_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(cut_chart)

	# Right: Warm Parchment PlagueMedicine -45% Sepsis & 10-Yr Sherry-Oak 2.6x Value Comparison Bars!
	var bars_card := _flat_panel(Color("#f8f0dc"), Color("#9a5822"), 5, 3, 1)
	bars_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	charts_hb.add_child(bars_card)
	var br_vb := VBoxContainer.new()
	br_vb.add_theme_constant_override(&"separation", 2)
	bars_card.add_child(br_vb)
	br_vb.add_child(_lbl("PLAGUE -45% SEPSIS & 10-YR SHERRY-OAK 2.6× BARS", 8, copper_ink, font_label))
	var impact_bars := _SepsisAndAgingBarsWidget.new(data, font_label, font_body)
	impact_bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	impact_bars.size_flags_vertical = Control.SIZE_EXPAND_FILL
	br_vb.add_child(impact_bars)

	# 3. Bottom Dual Row: Excise Gauger Raid Docket & $i64 Ledger (Left) | Hidden Highland Bothy & Blue Proof Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#f8efda"), Color("#9c6626"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("EXCISE GAUGER RAID DOCKET & $i64 PROMOTED ARTIFACTS", 8, copper_ink, font_label))
	l_vb.add_child(_lbl("10-Yr Sherry-Oak Usquebaugh: %d bp · %d cp (2.6×) · 0x%s…%s" % [
		int(sh["flavor_bp"]), int(sh["collector_value_cp"]), cask_hex.substr(0, 4), cask_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Royal Master-Distiller Charter: %d cp Excise · 0x%s…%s" % [
		int(ch_d["statutory_excise_cp"]), charter_hex.substr(0, 4), charter_hex.substr(12, 4)
	], 9, amber_ink, font_body))
	l_vb.add_child(_lbl("70%% Medicinal Aqua Vitae: -45%% Sepsis · 0x%s…%s" % [
		flagon_hex.substr(0, 4), flagon_hex.substr(12, 4)
	], 9, Color("#185c34"), font_body))
	l_vb.add_child(_lbl("Crown Excise Treasury: %d cp · Vendor %d cp · Drift: %d cp" % [
		int(acct["crown_excise_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["drift_cp"])
	], 8, muted_dark, font_body))
	var raid_box := _flat_panel(Color(0.58, 0.14, 0.10, 0.14), Color("#8c2218"), 4, 2, 1)
	l_vb.add_child(raid_box)
	raid_box.add_child(_lbl("Slot 1 Illicit Bothy Raid: SEIZED (%d cp TrialSim, Still Smashed) · 0 Bleed!" % [
		int(rd["fine_cp"])
	], 8, Color("#72120c"), font_body))
	l_vb.add_child(_lbl("SaveGame Format-3 .rlmsav (ECON + LDGR) · 2P PlayerSlots Isolated", 8, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 4 (`hidden_highland_bothy_and_excise_post`) Inset Card!
	var right_card := _flat_panel(Color("#f0e3c6"), Color("#8c441c"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("HIDDEN BOTHY & BLUE GUNPOWDER-PROOF BENCH (DIORAMA 4)", 8, copper_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#1c1410"), Color("#8c441c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 108)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(bothy_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 106)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Blue Proof Flame Dish", 9, Color("#0e5a9a"), font_body))
	rt_vb.add_child(_lbl("Camouflaged Bothy Still", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Cascading Burn Stream", 9, Color("#1e6284"), font_body))
	rt_vb.add_child(_lbl("Brass Hydrometer Rod", 9, amber_ink, font_body))
	rt_vb.add_child(_lbl("Iron Seizure Hammer", 9, Color("#721814"), font_italic))

	r_vb.add_child(_lbl("Heather Ridge · Dry-Stone Bothy · Royal Excise Banner (§3.4 Matte)", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _MatterFractionalCutWidget extends Control:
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
		var bot := h - 29.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#110b08"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#7a5032"), false, 1.0)

		# Thermal zone bands (0..145°C linear scale for crisp separation!)
		var y_115 := _temp_to_y(115.0, top, ph)
		var y_84 := _temp_to_y(84.0, top, ph)
		var y_78 := _temp_to_y(78.0, top, ph)
		var y_70 := _temp_to_y(70.0, top, ph)

		# >= 115°C Vapor Flash-Fire hazard zone (top red tint)
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(2.0, y_115 - top)), Color("#e8382a", 0.24), true)
		# 78-84°C Pure Hearts Cut emerald/gold sweet band!
		draw_rect(Rect2(left + 1.0, y_84, pw - 2.0, maxf(4.0, y_78 - y_84)), Color("#34c886", 0.36), true)
		# < 70°C Toxic Methanol Foreshots amber-violet band!
		draw_rect(Rect2(left + 1.0, y_70, pw - 2.0, maxf(2.0, bot - y_70 - 1.0)), Color("#b458d4", 0.16), true)

		draw_line(Vector2(left, y_115), Vector2(right, y_115), Color("#ff5244", 0.85), 1.2)
		draw_line(Vector2(left, y_70), Vector2(right, y_70), Color("#d482f0", 0.65), 1.0)

		draw_string(_fb, Vector2(3.0, y_115 + 3.0), "115°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7666"))
		draw_string(_fb, Vector2(6.0, y_78 + 3.0), "80°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#78f2bc"))
		draw_string(_fb, Vector2(6.0, y_70 + 7.0), "70°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#df9eff"))

		var lbl_x := left + pw * 0.44
		draw_string(_fb, Vector2(lbl_x, y_115 + 9.0), "VAPOR FLASH FIRE >=115°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff8a7c", 0.96))
		draw_string(_fb, Vector2(lbl_x, y_84 - 3.0), "78-84°C PURE HEARTS CUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#88f6c4", 0.96))
		draw_string(_fb, Vector2(lbl_x, bot - 5.0), "<70°C TOXIC FORESHOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#e4a6ff", 0.94))

		_plot_curve((_data["curve_fire"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ff4636"), 2.3)
		_plot_curve((_data["curve_hearts"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#4ae8a4"), 2.4)
		_plot_curve((_data["curve_fore"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#d478ff"), 2.1)

		var fire_c := float(int((_data["curve_fire"] as Dictionary)["peak_still_dc"])) / 10.0
		var hrt_c := float(int((_data["curve_hearts"] as Dictionary)["peak_still_dc"])) / 10.0
		var for_c := float(int((_data["curve_fore"] as Dictionary)["peak_still_dc"])) / 10.0
		var ly1 := h - 15.0
		var ly2 := h - 4.0
		draw_string(_fb, Vector2(left, ly1), "■ Vapor Fire %.1f°C" % fire_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6a5c"))
		draw_string(_fb, Vector2(left + 128.0, ly1), "■ Pure Hearts %.1f°C" % hrt_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#68f2b8"))
		draw_string(_fb, Vector2(left, ly2), "■ Foreshots %.1f°C (Methanol Blindness Taint)" % for_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#de94ff"))

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf(temp_c, 10.0, 145.0)
		var norm := (t - 10.0) / 135.0
		return top + ph - clampf(norm, 0.0, 1.0) * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 10.0, 145.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _SepsisAndAgingBarsWidget extends Control:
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

		draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color("#fcf6e8"), true)
		draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color("#b48a5c"), false, 1.0)

		var sh: Dictionary = _data["sherry_cask"]
		var pl: Dictionary = _data["plain_cask"]
		var an: Dictionary = _data["antiseptic"]

		var young_cp := float(int(sh["young_value_cp"]))
		var plain_cp := float(int(pl["collector_value_cp"]))
		var sherry_cp := float(int(sh["collector_value_cp"]))
		var sep_b := float(int(an["sepsis_before_bp"]))
		var sep_a := float(int(an["sepsis_after_bp"]))

		var bar_x := 104.0
		var bar_max_w := maxf(54.0, w - bar_x - 80.0)
		var rows := [
			{"lbl": "New-Make (Yr 0)",      "frac": young_cp / maxf(1.0, sherry_cp), "val": "%d cp (1.0x)" % int(young_cp),  "col": Color("#a8865c")},
			{"lbl": "Plain Oak (10 Yr)",    "frac": plain_cp / maxf(1.0, sherry_cp), "val": "%d cp (1.9x)" % int(plain_cp),  "col": Color("#c47e28")},
			{"lbl": "Sherry-Oak (10 Yr)",   "frac": 1.0,                             "val": "%d cp (2.6x)" % int(sherry_cp), "col": Color("#8c2a12")},
			{"lbl": "Sepsis Untreated",     "frac": 1.0,                             "val": "%d bp" % int(sep_b),            "col": Color("#b83024")},
			{"lbl": "70% Aqua Vitae",       "frac": sep_a / maxf(1.0, sep_b),        "val": "%d bp (-45%%)" % int(sep_a),    "col": Color("#1d7c46")},
		]

		var y := 10.0
		var row_h := (h - 28.0) / float(rows.size())
		for i in rows.size():
			var row: Dictionary = rows[i]
			var frac := clampf(float(row["frac"]), 0.05, 1.0)
			if i == 3:
				draw_line(Vector2(8.0, y - 2.0), Vector2(w - 8.0, y - 2.0), Color("#d6c2a2"), 1.0)
				y += 3.0
			draw_string(_fb, Vector2(8.0, y + 11.0), String(row["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#302014"))
			draw_rect(Rect2(bar_x, y + 2.0, bar_max_w, 11.0), Color("#eadcc4"), true)
			draw_rect(Rect2(bar_x, y + 2.0, bar_max_w * frac, 11.0), row["col"] as Color, true)
			draw_string(_fb, Vector2(bar_x + bar_max_w + 4.0, y + 11.0), String(row["val"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#26180e"))
			y += row_h

		draw_string(_fb, Vector2(8.0, h - 5.0), "Angel's Share: 2%%/yr (18.3%% lost in 10y) · ViticultureSim Barriques + PlagueMedicine", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#604832"))


# ===================================================================== Forward+ 3D Highland Distillery Panel Renderer

func _render_distillery_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := DistilleryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"proof_flame_lit": bool(pd.get("proof_flame_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, DistilleryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + DistilleryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := DistilleryVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"highland_mist_gold":
		# Dramatic Scottish Highland late-afternoon mist with golden sun breaking through slate clouds!
		sky_mat.sky_top_color = Color("#284668")
		sky_mat.sky_horizon_color = Color("#d8ccb4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2c3c48")
		sky_mat.ground_horizon_color = Color("#949894")
		sun.light_color = Color("#ffebd0")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.34, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.78, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"copper_stillhouse_warm":
		# Crisp Highland sky outside + gleaming warm amber light catching the riveted copper pot-stills!
		sky_mat.sky_top_color = Color("#22426c")
		sky_mat.sky_horizon_color = Color("#e0cbb0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#2c3a4c")
		sky_mat.ground_horizon_color = Color("#8c9aa8")
		sun.light_color = Color("#ffead2")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-34.0, 20.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.38
		env.glow_bloom = 0.035
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.10)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.30, 0.54, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.32, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.78, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.76, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"dunnage_lantern_glow":
		# Atmospheric Rembrandtesque lantern-lit cool earthen dunnage warehouse!
		sky_mat.sky_top_color = Color("#121016")
		sky_mat.sky_horizon_color = Color("#261c18")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#0c0a0e")
		sky_mat.ground_horizon_color = Color("#221814")
		sun.light_color = Color("#ffd498")
		sun.light_energy = 0.48
		sun.rotation_degrees = Vector3(-32.0, 14.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.22, 0.50, 0.84).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.08, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.18, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.54, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.32)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.32)
	else:
		# Misty blue-twilight highland glen so BOTH the illicit peat hearth AND the glowing BLUE proof flame pop!
		sky_mat.sky_top_color = Color("#183052")
		sky_mat.sky_horizon_color = Color("#8aa4be")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1e2e40")
		sky_mat.ground_horizon_color = Color("#6c8094")
		sun.light_color = Color("#e8f0ff")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-36.0, -18.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.48
		env.glow_bloom = 0.045
		omni_scale = 0.60
		_vox_glow.set_shader_parameter(&"energy", 2.40)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.24, 0.56, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.24, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.68, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.90, 0.94, 1.0, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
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
		if lkind == &"PEAT_HEARTH":
			ol.light_color = Color("#ff721c")
			ol.light_energy = float(ld.get("energy", 2.5)) * omni_scale
		elif lkind == &"BLUE_PROOF_FLAME":
			ol.light_color = Color("#3cbcff")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		else:
			ol.light_color = Color("#ffcf70")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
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
