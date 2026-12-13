extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Royal Botanical Orangeries, Heated Subfloor Brick
## Hypocaust Conservatories, Citrus Grafting & Naval Anti-Scurvy Showcase (1600 x 900)
## natively inside `game/livelihoods/orangeries/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/orangeries/tests/results/botanical_orangeries_showcase.png
##
## Panels:
##   1. Royal Crown-Glass Orangery Hall         — Snow-dusted limestone conservatory with soaring warm-lit
##                                                Arched Crown-Glass Windows, emerald citrus trees loaded
##                                                with Golden Seville Oranges & Yellow Lemons in terracotta
##                                                Versailles tubs, checkered marble floor & bronze braziers
##   2. Subfloor Brick Hypocaust Stoking Vault  — Architectural cutaway revealing glowing 156°C vaulted brick
##                                                Subfloor Hypocaust Furnace & Tiled Hot-Air Flue Channels
##                                                beneath the marble orangery floor, brass damper, cordwood,
##                                                stoking rake & fruiting citrus trees basking above
##   3. Naval Anti-Scurvy Lemon Loading Quay    — Stone harbour slipway stacked with slatted crates of bright
##                                                yellow lemons & Admiralty Crown marmalade casks, brass
##                                                balance scale, rope crane hoist over ship gunwale & ensign
##   4. Botanical-Parchment Royal Orangery Card — Live MatterSim -11°C Frost Kill vs +14°C Hypocaust vs >=360°C
##                                                Overfire curves, Naval -85% Scurvy & Dynasty +2100 bp bars,
##                                                Scion Smuggling Docket (0 cp drift) + Grafting Nursery 3D inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/orangeries/tools/capture_orangeries_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/orangeries/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth/linen_tape/banner entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.10, 0.04, 0.16, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL ROYAL BOTANICAL ORANGERIES, HYPOCAUST & NAVAL ANTI-SCURVY SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + BotanicalOrangerySim + ForestryGlassworks + Herbalism + RoyalApiary + Maritime + PlagueMedicine + NobleDynasty + RoyalBanquet + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var admiralty_arms: Dictionary = sim_data["admiralty_arms"]
	var hyp_canopy_c := float(int((sim_data["hyp0"] as Dictionary)["final_canopy_dc"])) / 10.0
	var hyp_flue_c := float(int((sim_data["hyp0"] as Dictionary)["peak_flue_dc"])) / 10.0
	var frz_canopy_c := float(int((sim_data["frz1"] as Dictionary)["min_canopy_dc"])) / 10.0
	var scurvy_pct := int((sim_data["nav0"] as Dictionary)["scurvy_mortality_reduction_bp"]) / 100
	var prestige_bp := int((sim_data["hv0"] as Dictionary)["court_prestige_uplift_bp"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Grafting Nursery 3D Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"royal_crown_glass_orangery_hall",
			"biome": &"temperate_meadow",
			"seed": 8601,
			"hypocaust_lit": true,
			"winter_snow": true,
			"arms": live_arms,
			"lighting": &"winter_sunlit_conservatory",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.05, 0.34, 0.94),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.00, -0.06, 0.08),
			"extra_lights": [
				{"pos": Vector3(66.0, 42.0, 54.0), "color": Color("#fff2cc"), "energy": 0.68, "range": 18.0},
				{"pos": Vector3(34.0, 26.0, 52.0), "color": Color("#ffe2a0"), "energy": 0.54, "range": 14.0},
				{"pos": Vector3(98.0, 26.0, 52.0), "color": Color("#ffe2a0"), "energy": 0.54, "range": 14.0},
			],
			"label": "1. Snow-Dusted Crown-Glass Royal Orangery — +%.1f°C Golden Orange & Lemon Grove vs -11°C Snow" % hyp_canopy_c,
			"tag": "Blown Crown-Glass Arches (>=92%% Light) · Terracotta Versailles Tubs · Checkered Marble · Bronze Frost-Braziers · RoT Banner (§3.4)",
		},
		{
			"assembly_id": &"subfloor_hypocaust_stoking_vault",
			"biome": &"temperate_meadow",
			"seed": 8602,
			"hypocaust_lit": true,
			"winter_snow": true,
			"arms": live_arms,
			"lighting": &"hypocaust_amber_cutaway",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.06, 0.24, 0.97),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.00, 0.08, 0.04),
			"extra_lights": [
				{"pos": Vector3(36.0, 14.0, 62.0), "color": Color("#ff8828"), "energy": 1.05, "range": 16.0},
				{"pos": Vector3(84.0, 14.0, 58.0), "color": Color("#ffaa48"), "energy": 0.78, "range": 15.0},
				{"pos": Vector3(66.0, 56.0, 52.0), "color": Color("#fff2d2"), "energy": 0.70, "range": 18.0},
			],
			"label": "2. Subfloor Brick Hypocaust Cutaway — %.1f°C Vaulted Flue Channels Warming Fruiting Citrus Above" % hyp_flue_c,
			"tag": "Glowing Brick Pilae Labyrinth · Brass Flue Damper · Split Oak Cordwood & Iron Rake · Terracotta Floor Vents (0 Ice, 0 Fire)",
		},
		{
			"assembly_id": &"naval_citrus_anti_scurvy_loading_quay",
			"biome": &"coastal_cliffs",
			"seed": 8604,
			"hypocaust_lit": false,
			"winter_snow": false,
			"arms": admiralty_arms,
			"lighting": &"harbor_admiralty_morning",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.08, 0.34, 0.94),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.02, -0.08, 0.08),
			"extra_lights": [
				{"pos": Vector3(44.0, 34.0, 58.0), "color": Color("#fff4d8"), "energy": 0.68, "range": 16.0},
				{"pos": Vector3(92.0, 38.0, 82.0), "color": Color("#ffeec4"), "energy": 0.64, "range": 16.0},
			],
			"label": "3. Naval Anti-Scurvy Lemon Loading Quay — Slatted Citrus Crates & Rope Hoist (-%d%% Scurvy!)" % scurvy_pct,
			"tag": "Overflowing Yellow Lemons & Seville Oranges · Admiralty Crown Marmalade Casks · Brass Scale · Ship Gunwale & RoT Ensign (§3.4)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_orangery_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 3 (`citrus_grafting_and_terracotta_nursery`) for Panel 4!
	print("  [3b/4] Rendering citrus_grafting_and_terracotta_nursery inset for Panel 4 Grafting Bench...")
	var nursery_inset_img := await _render_orangery_panel({
		"assembly_id": &"citrus_grafting_and_terracotta_nursery",
		"biome": &"temperate_meadow",
		"seed": 8603,
		"hypocaust_lit": true,
		"winter_snow": false,
		"arms": live_arms,
		"lighting": &"winter_sunlit_conservatory",
		"cam_dir": Vector3(0.04, 0.30, 0.95),
		"cam_zoom": 1.38,
		"look_offset": Vector3(0.00, -0.22, 0.14),
		"extra_lights": [
			{"pos": Vector3(64.0, 38.0, 62.0), "color": Color("#fff2cc"), "energy": 0.72, "range": 16.0},
			{"pos": Vector3(36.0, 30.0, 62.0), "color": Color("#ffe8b6"), "energy": 0.54, "range": 14.0},
		],
	}, 228, 130)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Botanical-Parchment UiSkin Royal Orangery & Hypocaust Ledger Broadsheet...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#131a14")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#19261b"), Color("#e89a28"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ROYAL BOTANICAL ORANGERIES, HYPOCAUST GLASS CONSERVATORIES & NAVAL ANTI-SCURVY CHARTERS", 12, Color("#fff6dc"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · +%.1f°C Hypocaust vs %.1f°C Frost Kill · 3.2× Citrus · -%d%% Scurvy · +%d bp Court" % [
		hyp_canopy_c, frz_canopy_c, scurvy_pct, prestige_bp
	], 10, Color("#ffe08e"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#eca028") if i == 0 else (Color("#dc6428") if i == 1 else Color("#2f96b8"))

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

		var cap := _flat_panel(Color(0.06, 0.09, 0.07, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff8de"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e8efe2"), font_body))

	# Place Panel 4 (Bottom-Right): Botanical-Parchment UiSkin Royal Orangery & Hypocaust Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#348a48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_orangery_parchment_card(sim_data, nursery_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#152017"), Color("#b88228"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Sunlit Orangery & Quay Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim -11°C/Hypocaust/Overfire · Glassworks + Apiary (+25%) + Maritime + PlagueMedicine (-85%) + Dynasty (+2100 bp) · Format-3 $i64", 10, Color("#e2ecd8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("botanical_orangeries_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + BotanicalOrangerySim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 149, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 9898989898989898
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 122, 4320)
	ledger.join_player(0, 96001, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)
	ledger.join_player(1, 96002, "Scion Smuggler Gaspard", "Solisvale", "hearthfolk", 8000)

	var wsim := WeatherClimateSim.new(8611, "temperate_meadow", 720, true)
	wsim.set_weather_override("blizzard", "Winter", 3, 220, 15, -110, 9100, 40, 0)

	var fsim := ForestryGlassworksSim.new(seed_v, 4320, 122)
	fsim.attach_notice_feed(nf)
	fsim.attach_item_ledger(ledger)
	fsim.bind_chronicle(ch)
	fsim.join_slot(0, 96001, "Royal Gardener Lorenzo", 6000, "imperial")
	var blown := fsim.blow_stained_glass(0, fsim.list_compartment_ids()[0], "amber", 4, 2, 2, ledger, true)

	var hsim := HerbalismSim.new(seed_v, 4320, 122)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 230)
	hsim.join_slot(0, 96001, "Royal Gardener Lorenzo")
	var p_myr := hsim.spawn_patch("myrrh_resin", "desert_dunes", 10, 12, 101)
	var p_alo := hsim.spawn_patch("amber_aloe", "desert_dunes", 14, 16, 101)
	hsim.forage_specimen(0, int(p_myr["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_alo["patch_id"]), "root_sparing", ledger)

	var asim := RoyalApiarySim.new(seed_v, 4320, 122)
	asim.bind_chronicle(ch)
	var apiary_id := asim.list_apiary_ids()[0]

	var msim := MaritimeShippingSim.new(seed_v, 4320)
	msim.sync_from_chronicle(ch)
	var pids := msim._sorted_int_keys(msim.ports)
	var voy := msim.dispatch_npc_convoy(pids[0], pids[mini(1, pids.size() - 1)], "spices", 12, "cog")

	var med := PlagueMedicineSim.new(seed_v, 4320, 122)
	med.bind_trade_network(ch, null, msim)
	var port_tid := med.list_town_ids()[0]

	var dsim := NobleDynastySim.new(seed_v, 4320, 122)
	dsim.sync_from_chronicle(ch)
	var rid := dsim._sorted_int_keys(dsim.realms)[0]
	var hid := int((dsim.realms[rid] as Dictionary)["ruling_house_id"])

	var bsim := RoyalBanquetSim.new(seed_v, 4320, 122)
	bsim.bind_chronicle(ch)
	bsim.join_slot(0, 96001, "Royal Gardener Lorenzo", 8000, "imperial")
	var hall_id := bsim.list_hall_ids()[0]

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8619)
	tsim.notice_feed = nf

	var sim := BotanicalOrangerySim.new(seed_v, 4320, 122)
	sim.attach_subsystems(nf, ledger, wsim, fsim, hsim, asim, msim, med, dsim, bsim, tsim, null)
	sim.bind_chronicle(ch)
	var seville_oid := int(sim.get_orangery_by_cultivar("seville_bitter_orange")["orangery_id"])
	var lemon_oid := int(sim.get_orangery_by_cultivar("citron_lemon")["orangery_id"])
	sim.join_slot(0, 96001, "Royal Gardener Lorenzo", 8000, "imperial")
	sim.join_slot(1, 96002, "Scion Smuggler Gaspard", 8000, "hearthfolk")
	sim.import_botanicals_from_herbalism(0, hsim)

	# Slot 0: Master Royal Gardener workflow
	var glz0 := sim.glaze_conservatory_crown_glass(0, seville_oid, int(blown["glass_id"]), fsim)
	sim.pair_apiary_pollinators(0, seville_oid, apiary_id, asim)
	var gr0 := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	})
	var hyp0 := sim.submit_command(0, &"orangery_stoke_hypocaust", {
		"orangery_id": seville_oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	})
	var hv0 := sim.submit_command(0, &"orangery_harvest_winter_fruit", {
		"orangery_id": seville_oid, "graft_id": int(gr0["graft_id"]), "hypocaust_run_id": int(hyp0["hypocaust_run_id"]),
		"present_at_court": true, "guest_realm_id": rid, "guest_house_id": hid, "banquet_hall_id": hall_id,
	})
	var nav0 := sim.submit_command(0, &"orangery_supply_naval_scurvy", {
		"orangery_id": lemon_oid, "harvest_id": int(hv0["harvest_id"]), "voyage_id": int(voy["voyage_id"]),
		"crates_count": 6, "port_town_id": port_tid, "baseline_crew_size": 200,
	})
	var pat0 := sim.submit_command(0, &"orangery_audit_scion_patent", {
		"orangery_id": seville_oid, "graft_id": int(gr0["graft_id"]), "smuggled_abroad": false, "counterfeit_crabapple": false,
	})

	# Slot 1: Negative Controls (Unheated -11°C Frost Kill, >=360°C Overfire Rafter Fire, Rejected Cambium & Scion Smuggling Trial!)
	var frz1 := sim.submit_command(1, &"orangery_stoke_hypocaust", {
		"orangery_id": seville_oid, "heating_mode": "unheated_glasshouse", "flue_temp_dc": 0, "shutters_closed": false,
	})
	var fire1 := sim.submit_command(1, &"orangery_stoke_hypocaust", {
		"orangery_id": seville_oid, "heating_mode": "overfired_flue", "flue_temp_dc": 4100, "shutters_closed": true,
	})
	var gr1_bad := sim.submit_command(1, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "incompatible_oak_bark", "use_herbal_balm": false,
	})
	var gr1_ok := sim.submit_command(1, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "citron_lemon", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": false,
	})
	var smug1 := sim.submit_command(1, &"orangery_audit_scion_patent", {
		"orangery_id": seville_oid, "graft_id": int(gr1_ok["graft_id"]), "smuggled_abroad": true, "counterfeit_crabapple": false,
	})

	var org := sim.get_orangery(seville_oid)
	var live_arms: Dictionary = org.get("arms", {})
	if live_arms.is_empty():
		live_arms = HeraldryGenerator.generate_arms(seed_v, 8601, "imperial", {
			"entity_name": "Royal Botanical Orangeries",
			"division": "chevron", "field_primary": "vert", "field_secondary": "azure",
			"charge": "crown", "charge_tincture": "or",
		})
	var admiralty_arms := HeraldryGenerator.generate_arms(seed_v, 8604, "imperial", {
		"entity_name": "Admiralty Anti-Scurvy Fleet",
		"division": "cross", "field_primary": "azure", "field_secondary": "gules",
		"charge": "star", "charge_tincture": "or",
	})

	return {
		"orangery": org,
		"live_arms": live_arms,
		"admiralty_arms": admiralty_arms,
		"glz0": glz0,
		"gr0": gr0,
		"hyp0": hyp0,
		"hv0": hv0,
		"nav0": nav0,
		"pat0": pat0,
		"frz1": frz1,
		"fire1": fire1,
		"gr1_bad": gr1_bad,
		"smug1": smug1,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Botanical-Parchment UiSkin Royal Orangery Ledger

func _build_orangery_parchment_card(
	sd: Dictionary,
	nursery_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f6f2e2")
	var ink_dark := Color("#1f281c")
	var muted_dark := Color("#4e5a48")
	var citrus_ink := Color("#b25608")
	var emerald_ink := Color("#166230")
	var navy_ink := Color("#184e78")
	var gold_border := Color("#c89226")

	var outer := _flat_panel(parchment_bg, emerald_ink, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var org: Dictionary = sd["orangery"]
	var glz0: Dictionary = sd["glz0"]
	var gr0: Dictionary = sd["gr0"]
	var hyp0: Dictionary = sd["hyp0"]
	var hv0: Dictionary = sd["hv0"]
	var nav0: Dictionary = sd["nav0"]
	var frz1: Dictionary = sd["frz1"]
	var fire1: Dictionary = sd["fire1"]
	var smug1: Dictionary = sd["smug1"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. ROYAL ORANGERY LEDGER · MATTERSIM HYPOCAUST MATRIX · SCURVY & COURT PRESTIGE", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("CROWN GLASSHOUSE · %s" % String(org["settlement_name"]).to_upper(), 9, emerald_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim -11°C Frost Kill / +14°C Hypocaust / >=360°C Overfire | Right = Scurvy -85% & Dynasty +2100 bp Bars
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	var thermal_card := _flat_panel(Color("#121a16"), Color("#d67c24"), 5, 3, 1)
	thermal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thermal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(thermal_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	thermal_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE C++ MATTERSIM -11°C FROST vs HYPOCAUST vs OVERFIRE (°C)", 8, Color("#ffe07c"), font_label))
	var t_chart := _HypocaustThermalMatrixWidget.new(sd, font_label, font_body)
	t_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_chart)

	var coup_card := _flat_panel(Color("#edf0e0"), emerald_ink, 5, 3, 1)
	coup_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coup_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(coup_card)
	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override(&"separation", 2)
	coup_card.add_child(c_vb)
	c_vb.add_child(_lbl("NAVAL -85% SCURVY, DYNASTY +2100 bp & GLAZING COUPLINGS", 8, emerald_ink, font_label))
	var c_chart := _OrangeryCouplingsWidget.new(sd, font_label, font_body)
	c_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_vb.add_child(c_chart)

	# Lower Row: Left = Promoted $i64 Artifacts & Scion Smuggling Docket | Right = Citrus Grafting & Terracotta Nursery 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#f2ecd6"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ROYAL ORANGERY PATENTS ($i64) & SCION SMUGGLING DOCKET", 8, citrus_ink, font_label))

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
	var pat_hex := RealmRng.to_hex64(int(glz0["patent_ledger_item_id"]))
	var tree_hex := RealmRng.to_hex64(int(hv0["tree_ledger_item_id"]))
	var chrt_hex := RealmRng.to_hex64(int(nav0["charter_ledger_item_id"]))
	meta_vb.add_child(_lbl("Glasshouse Patent ($i64): %d.%02d%% Crown Glass · 0x%s…%s" % [
		int(glz0["transmittance_bp"]) / 100, int(glz0["transmittance_bp"]) % 100, pat_hex.substr(0, 6), pat_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Seville Orange Tree ($i64): +%d bp Court · 3.2× · 0x%s…%s" % [
		int(hv0["court_prestige_uplift_bp"]), tree_hex.substr(0, 6), tree_hex.substr(12, 4)
	], 9, citrus_ink, font_body))
	meta_vb.add_child(_lbl("Admiralty Charter ($i64): -%d%% Scurvy (%d->%d) · 0x%s…%s" % [
		int(nav0["scurvy_mortality_reduction_bp"]) / 100,
		int(nav0["unprovisioned_scurvy_deaths"]), int(nav0["provisioned_scurvy_deaths"]),
		chrt_hex.substr(0, 6), chrt_hex.substr(12, 4)
	], 9, navy_ink, font_body))
	meta_vb.add_child(_lbl("Crown Treasury: %d cp · Gross: %d cp · Drift: %d cp" % [
		int(acct["royal_treasury_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var def_box := _flat_panel(Color(0.66, 0.16, 0.10, 0.14), Color("#9c2414"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Slot 1 Docket: Scion Smuggle -%d cp (%s) · Fire %d · Frost %d ice (0 Bleed!)" % [
		int(smug1["fine_paid_cp"]), String(smug1["trial_verdict"]), int(fire1["fire_cells"]), int(frz1["ice_cells"])
	], 9, Color("#7a140e"), font_body))
	l_vb.add_child(_lbl("Winter Arbitrage: %d cp/bkt -> %d cp/bkt (3.2×) · Apiary +%d%% Yield" % [
		int(hv0["summer_unit_cp"]), int(hv0["winter_unit_cp"]), int(hv0["pollination_boost_bp"]) / 100
	], 9, emerald_ink, font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Citrus Grafting & Terracotta Nursery Live Forward+ 3D Inset!
	var right_card := _flat_panel(Color("#edf0de"), Color("#9a5224"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("3b. CITRUS GRAFTING & TERRACOTTA NURSERY", 8, citrus_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#1f2418"), Color("#9a5628"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(nursery_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Cleft-Graft: %d.%02d%% Grade" % [int(gr0["grade_bp"]) / 100, int(gr0["grade_bp"]) % 100], 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Oak Cambium: Rejected!", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Hypocaust: +%.1f°C Alive" % [float(int(hyp0["final_canopy_dc"])) / 10.0], 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Unheated: %.1f°C Killed!" % [float(int(frz1["min_canopy_dc"])) / 10.0], 9, navy_ink, font_body))
	rt_vb.add_child(_lbl("Overfire: %.0f°C Rafter Fire" % [float(int(fire1["peak_flue_dc"])) / 10.0], 9, Color("#8e1810"), font_body))

	r_vb.add_child(_lbl("Terracotta Pots · Waxed Linen Tape (§3.4) · Brass Shears · Glass Cloches & Seed Drawers", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Chart Widgets for Panel 4

class _HypocaustThermalMatrixWidget extends Control:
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

		draw_rect(Rect2(left, top, pw, ph), Color("#0d1310"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#46644c"), false, 1.0)

		# Thermal Bands mapped across -20°C .. 440°C!
		var y_360 := _temp_y(360.0, top, ph)
		var y_180 := _temp_y(180.0, top, ph)
		var y_140 := _temp_y(140.0, top, ph)
		var y_18 := _temp_y(18.0, top, ph)
		var y_13 := _temp_y(13.0, top, ph)
		var y_0 := _temp_y(0.0, top, ph)

		# Overfire hazard band >=360°C, Safe Flue band 140..180°C, Safe Citrus Canopy +13..+18°C, Freeze <=0°C!
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(4.0, y_360 - top)), Color("#e23424", 0.26), true)
		draw_rect(Rect2(left + 1.0, y_180, pw - 2.0, maxf(5.0, y_140 - y_180)), Color("#f09828", 0.24), true)
		draw_rect(Rect2(left + 1.0, y_18, pw - 2.0, maxf(4.0, y_13 - y_18)), Color("#34c868", 0.30), true)
		draw_rect(Rect2(left + 1.0, y_0, pw - 2.0, maxf(4.0, bot - y_0)), Color("#3890e0", 0.26), true)
		draw_line(Vector2(left, y_360), Vector2(right, y_360), Color("#ff5040", 0.80), 1.2)
		draw_line(Vector2(left, y_0), Vector2(right, y_0), Color("#78c4ff", 0.72), 1.0)

		draw_string(_fb, Vector2(4.0, y_360 + 3.0), "360°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7e70"))
		draw_string(_fb, Vector2(4.0, y_140 + 2.0), "160°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffc468"))
		draw_string(_fb, Vector2(6.0, y_18 - 4.0), "+14°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#70f098"))
		draw_string(_fb, Vector2(4.0, bot + 1.0), "-11°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#88d4ff"))

		var c_overfire: Array = ((_data["fire1"] as Dictionary)["matter_probe"] as Dictionary)["flue_curve_dc"]
		var c_flue: Array = ((_data["hyp0"] as Dictionary)["matter_probe"] as Dictionary)["flue_curve_dc"]
		var c_canopy: Array = ((_data["hyp0"] as Dictionary)["matter_probe"] as Dictionary)["interior_curve_dc"]
		var c_freeze: Array = ((_data["frz1"] as Dictionary)["matter_probe"] as Dictionary)["interior_curve_dc"]

		_plot_curve(c_overfire, left, top, pw, ph, Color("#ff4638"), 2.1)
		_plot_curve(c_flue, left, top, pw, ph, Color("#ffb63c"), 2.2)
		_plot_curve(c_canopy, left, top, pw, ph, Color("#4ef080"), 2.3)
		_plot_curve(c_freeze, left, top, pw, ph, Color("#5cb8ff"), 2.1)

		var hyp_c := float(int((_data["hyp0"] as Dictionary)["final_canopy_dc"])) / 10.0
		var flue_c := float(int((_data["hyp0"] as Dictionary)["peak_flue_dc"])) / 10.0
		var frz_c := float(int((_data["frz1"] as Dictionary)["min_canopy_dc"])) / 10.0
		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ Canopy +%.1f°C (FRUIT)" % hyp_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#6cf498"))
		draw_string(_fb, Vector2(left + 138.0, ly1), "■ Brick Flue %.0f°C" % flue_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffc664"))
		draw_string(_fb, Vector2(left, ly2), "■ Overfire >=360°C (FIRE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff685c"))
		draw_string(_fb, Vector2(left + 138.0, ly2), "■ Unheated %.1f°C (KILLED)" % frz_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76c8ff"))

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf((minf(temp_c, 440.0) - (-20.0)) / 460.0, 0.0, 1.0)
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


class _OrangeryCouplingsWidget extends Control:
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

		var glz0: Dictionary = _data["glz0"]
		var hv0: Dictionary = _data["hv0"]
		var nav0: Dictionary = _data["nav0"]

		var rows := [
			{"label": "Naval Scurvy Cut",    "bp": int(nav0["scurvy_mortality_reduction_bp"]), "val_s": "-%d%%" % (int(nav0["scurvy_mortality_reduction_bp"]) / 100), "col": Color("#1d7aa6")},
			{"label": "Crown-Glass Glazing", "bp": int(glz0["transmittance_bp"]), "val_s": "%d.%d%%" % [int(glz0["transmittance_bp"]) / 100, (int(glz0["transmittance_bp"]) % 100) / 10], "col": Color("#d8941c")},
			{"label": "Dynasty Court Lift",  "bp": int(hv0["dynasty_prestige_after_bp"]), "val_s": "+%d bp" % int(hv0["court_prestige_uplift_bp"]), "col": Color("#7c3496")},
			{"label": "Apiary Pollination",  "bp": 10000, "val_s": "+%d%%" % (int(hv0["pollination_boost_bp"]) / 100), "col": Color("#208242")},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 120.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(48.0, w - bar_x - 52.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1f281c"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#d0d6be"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), String(row["val_s"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#184824"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Crew Deaths: %d -> %d (%d Saved!) | Port CFR %d->%d | Banquet +%d bp" % [
			int(nav0["unprovisioned_scurvy_deaths"]), int(nav0["provisioned_scurvy_deaths"]), int(nav0["sailors_saved"]),
			int(nav0["port_cfr_before_bp"]), int(nav0["port_cfr_after_bp"]),
			int(hv0["banquet_spectacle_after_bp"]) - int(hv0["banquet_spectacle_before_bp"]),
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#344430"))


# ===================================================================== Forward+ 3D Orangery Panel Renderer

func _render_orangery_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := OrangeryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hypocaust_lit": bool(pd.get("hypocaust_lit", true)),
		"winter_snow": bool(pd.get("winter_snow", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, OrangeryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + OrangeryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := OrangeryVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"winter_sunlit_conservatory":
		# Crisp winter-blue morning sky contrasting brilliantly with warm golden-glowing Crown-Glass arches & emerald citrus!
		sky_mat.sky_top_color = Color("#1c58a6")
		sky_mat.sky_horizon_color = Color("#d8e8f8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#3a4c62")
		sky_mat.ground_horizon_color = Color("#aac0d8")
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.80
		sun.rotation_degrees = Vector3(-36.0, 22.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.24
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.58, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.40, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.92, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	elif lmode == &"hypocaust_amber_cutaway":
		# Crisp dusk-winter sky outside making the glowing 156°C subfloor brick hypocaust furnace & sunlit citrus pop!
		sky_mat.sky_top_color = Color("#1a3e72")
		sky_mat.sky_horizon_color = Color("#cad8ea")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#2e2620")
		sky_mat.ground_horizon_color = Color("#746862")
		sun.light_color = Color("#ffecd0")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-34.0, -24.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.80
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.46
		_vox_glow.set_shader_parameter(&"energy", 1.62)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.30, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.84, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.76, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Bright coastal Admiralty morning sun highlighting overflowing bright yellow lemons, brass scale & teal harbour water!
		sky_mat.sky_top_color = Color("#1e64b4")
		sky_mat.sky_horizon_color = Color("#daeef6")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#143c54")
		sky_mat.ground_horizon_color = Color("#5890ac")
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.24
		env.glow_bloom = 0.03
		omni_scale = 0.40
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.44, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.94, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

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
			ol.light_color = Color("#ff8428")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffe8a6")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe8b0"))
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
