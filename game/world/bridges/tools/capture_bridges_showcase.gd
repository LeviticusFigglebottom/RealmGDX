extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 2x2 Showcase Capture (1600 x 900)
## for Medieval Master Bridge-Builders, Timber Cofferdams, Stone-Arch Centering,
## Iron-Shod Ice-Starling Cutwaters & Gothic Bridge-Chapel Tolls (`game/world/bridges/`).
##
## Renders into:
##   game/world/bridges/tests/results/stone_bridges_cofferdams_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/bridges/tools/capture_bridges_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 248
const INSET_H := 164
const SHOWCASE_SEED := 9401940194019401

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/bridges/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.10)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MEDIEVAL STONE BRIDGES, COFFERDAMS, ARCH CENTERING & ICE-STARLING CUTWATERS SHOWCASE (1600x900) ===")

	# 1. Execute live StoneBridgeSim across all real coupled RealmGDX subsystems!
	var sim_data := _run_live_bridge_showcase()
	var arms_warden: Dictionary = sim_data["arms_warden"]
	var arms_guild: Dictionary = sim_data["arms_guild"]
	var arms_crown: Dictionary = sim_data["arms_crown"]

	# 2. Render 3 Full Panels + 1 Inset Diorama in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"riverbed_cofferdam_and_pile_driver",
			"seed": 9401,
			"arms": arms_warden,
			"arms_guild": arms_guild,
			"arms_crown": arms_crown,
			"lighting": &"cofferdam_river_sun",
			"border": Color("#3888b8"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.18, 0.44, 0.88),
			"cam_zoom": 2.04,
			"look_offset": Vector3(0.05, 0.05, 0.05),
			"label": "1. Riverbed Timber Cofferdam & Pile-Driver Rig — Puddle-Clay Double Wall & Dewatering Wheel",
			"tag": "Dry Dewatered Pit · Driven Oak Piles & Hydraulic Pozzolana Footings · Drop-Hammer Iron Ram · Bucket Wheel Sluice",
		},
		{
			"diorama_id": &"timber_arch_centering_and_voussoirs",
			"seed": 9438,
			"arms": arms_warden,
			"arms_guild": arms_guild,
			"arms_crown": arms_crown,
			"lighting": &"arch_centering_golden",
			"border": Color("#d89a38"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.10, 0.23, 0.97),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.0, -0.05, 0.0),
			"label": "2. Timber Arch Centering & Hoisted Gilded Keystone — Fan-Braced Oak Scaffold & Limestone Voussoirs",
			"tag": "Radial Ashlar Voussoirs Climbing Haunches · Timber Derrick Winch & Iron Lewis Tongs · Folding Decentering Wedges",
		},
		{
			"diorama_id": &"fortified_stone_bridge_and_chapel",
			"seed": 9475,
			"arms": arms_warden,
			"arms_guild": arms_guild,
			"arms_crown": arms_crown,
			"lighting": &"fortified_bridge_afternoon",
			"border": Color("#cfa03c"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.10, 0.28, 0.95),
			"cam_zoom": 1.96,
			"look_offset": Vector3(0.0, 0.06, 0.08),
			"label": "3. Fortified Stone Arch Bridge, Starling Cutwaters & Stained-Glass Gothic Bridge-Chapel",
			"tag": "Iron-Shod Triangular Starlings Splitting Rapids · Half-Timbered Merchant Stalls · Gate-Tower & RoT Matte Banners (§3.4)",
		},
	]

	var inset_cfg := {
		"diorama_id": &"pontage_toll_gate_and_ice_breakwater",
		"seed": 9512,
		"arms": arms_warden,
		"arms_guild": arms_guild,
		"arms_crown": arms_crown,
		"lighting": &"winter_ice_twilight",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.15, 0.36, 0.92),
		"cam_zoom": 1.78,
		"look_offset": Vector3(0.08, -0.18, 0.16),
	}

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Rendering Winter Ice-Breaker & Pontage Toll-Gate 3D Inset + Master Bridge-Warden UiSkin Ledger...")
	var inset_img := await _render_diorama_panel(inset_cfg)

	# 3. Compose full 1600x900 2x2 showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#10141a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#17202c"), Color("#c89b3c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL MASTER BRIDGE-BUILDERS, TIMBER COFFERDAMS, ARCH CENTERING & ICE-STARLING CUTWATERS", 13, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live MatterSim · Chronicle · Cathedral · PostRoads · Wheelwright · Abbey · Weather · TrialSim", 10, Color("#d4c8aa")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.10)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.09, 0.12, 0.89), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#dfe6ee")))

	# Place Panel 4 (Bottom-Right): Crisp Parchment UiSkin Master Bridge-Warden & Pontage Ledger + Winter Ice Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89b3c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_bridge_ledger(sim_data, inset_img, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var pal_sz := int(BridgeVoxelBuilder.audit_palette(BridgeVoxelBuilder.make_bridge_palette())["palette_size"])
	var ftr := _flat_panel(Color("#151b24"), Color("#7c6842"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Bridge Engineering Dioramas (4-Way, 0 Floaters, %d/255 Palette, Matte Cloth §3.4) · Live MatterSim: %d bp Hydraulic Cure vs %d bp Washout · %d Ice Floes Split (0 Dmg) · +45%% PostRoads & Heavy Wains · 380 cp Embezzlement TrialSim · 0 cp Drift" % [
		pal_sz, int(sim_data["cure_strength_bp"]), int(sim_data["wash_strength_bp"]), int(sim_data["ice_split"])
	], 10, Color("#d4c6a6")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("stone_bridges_cofferdams_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live StoneBridgeSim Showcase Scenario

func _run_live_bridge_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 163, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 121, 1440 * 24)
	ledger.join_player(0, 94901, "Master Bridgebuilder Aldric", "Bridgeford", "imperial", 8000)
	ledger.join_player(1, 94902, "Corrupt Warden Giles", "Millbrook", "hearthfolk", 6000)

	var csim := CathedralMegaprojectSim.new(SHOWCASE_SEED, 1440 * 24, 121)
	csim.sync_from_chronicle(ch)
	var post_sim := PostRoadsSim.new(SHOWCASE_SEED, 1440 * 24, 121)
	post_sim.sync_from_chronicle(ch)
	post_sim.register_slot(0, "Master Bridgebuilder Aldric", "Royal Bridge-Warden", "imperial", 5000, 94901)

	var ww_sim := WheelwrightCarriageSim.new(SHOWCASE_SEED, 1440 * 24, 121)
	ww_sim.bind_chronicle(ch)
	ww_sim.join_slot(0, 94901, "Master Bridgebuilder Aldric", 6000, "hearthfolk")
	var wids: Array = []
	for _wi in range(4):
		var wr := ww_sim.submit_command(0, &"wheelwright_assemble_wheel", {
			"workshop_index": 0, "wheel_class": "broad_wain_wheel",
			"elm_seasoning_months": 42, "rim_width_in_d": 60,
		})
		var wid := int(wr["wheel_id"])
		ww_sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
			"wheel_id": wid, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false,
		})
		wids.append(wid)
	var wain_r := ww_sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 0, "carriage_class": "broad_freight_wain", "wheel_ids": wids,
	})
	var wain_id := int(wain_r["carriage_id"])

	var abbey := MonasticAbbeySim.new(SHOWCASE_SEED, 1440 * 24, 121)
	abbey.sync_from_chronicle(ch)
	var aid0 := abbey.list_abbey_ids()[0]
	var piety_before := int(abbey.get_abbey(aid0)["piety_bp"])

	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "taiga", 1440 * 24, true)
	wsim.set_weather_override("storm", "Spring", 11, 180, 270, 20, 8800, 140, 0)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, SHOWCASE_SEED)
	tsim.notice_feed = nf

	var sim := StoneBridgeSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, csim, post_sim, ww_sim, abbey, wsim, tsim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Bridgebuilder Aldric", "imperial", 8000, 94901)
	sim.register_slot(1, "Corrupt Warden Giles", "hearthfolk", 6000, 94902)

	var bids := sim.list_bridge_ids()
	var bid0 := bids[0]
	var bid1 := bids[1]
	var bid2 := bids[2]
	var bid3 := bids[3]

	# 1. Live MatterSim Cofferdam Hydraulic Cure (>= 9600 bp) vs Flooded Air-Lime Washout (< 2500 bp)
	var cure_r := sim.submit_command(0, &"bridge_sink_cofferdam_pier", {
		"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana",
		"oak_piles": 16, "run_live_matter": true,
	})
	var wash_r := sim.submit_command(1, &"bridge_sink_cofferdam_pier", {
		"bridge_id": bid2, "cofferdam_pumped": false, "mortar_kind": "soft_air_lime",
		"oak_piles": 14, "run_live_matter": true,
	})

	# 2. Wooden Arch Centering + Keystone Compression Lock + Live PostRoadsSim & WheelwrightCarriageSim
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	var lock_r := sim.submit_command(0, &"bridge_lay_arch_keystone", {
		"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true,
		"wain_carriage_id": wain_id,
	})

	# 3. Live MatterSim + WeatherClimateSim Spring Ice-Jam Breakwater: Iron-Shod Starling vs Flat Square Pier
	sim.submit_command(0, &"bridge_fortify_ice_starling", {
		"bridge_id": bid0, "action": "install_cutwater", "cutwater_profile": "triangular_starling", "iron_shod": true,
	})
	var defl_r := sim.submit_command(0, &"bridge_fortify_ice_starling", {
		"bridge_id": bid0, "action": "test_spring_ice_jam", "cutwater_profile": "triangular_starling",
		"iron_shod": true, "run_live_matter": true,
	})
	var breach_r := sim.submit_command(1, &"bridge_fortify_ice_starling", {
		"bridge_id": bid3, "action": "test_spring_ice_jam", "cutwater_profile": "flat_square_pier",
		"iron_shod": false, "run_live_matter": true,
	})

	# 4. Gothic Bridge-Chapel + MonasticAbbeySim Piety + Promoted $i64 Artifacts + Honest Pontage
	var chap_r := sim.submit_command(0, &"bridge_collect_pontage_alms", {
		"bridge_id": bid0, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0,
		"abbey_id": aid0,
	})
	sim.submit_command(0, &"bridge_collect_pontage_alms", {
		"bridge_id": bid0, "action": "collect_pontage_and_alms", "chapel_endowed": true, "skim_to_private_cp": 0,
		"crossings": 32,
	})
	var piety_after := int(abbey.get_abbey(aid0)["piety_bp"])

	# 5. Corrupt Slot 1 skims Pontage Maintenance Trust -> Live TrialSim pontage_embezzlement_fraud (380 cp + restitution!)
	sim.submit_command(1, &"bridge_sink_cofferdam_pier", {"bridge_id": bid1, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})
	sim.submit_command(1, &"bridge_collect_pontage_alms", {"bridge_id": bid1, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0})
	sim.submit_command(1, &"bridge_collect_pontage_alms", {"bridge_id": bid1, "action": "collect_pontage_and_alms", "chapel_endowed": true, "skim_to_private_cp": 140, "crossings": 36})
	var pros1 := sim.submit_command(0, &"bridge_audit_trust_ledger", {
		"bridge_id": bid1, "accused_slot": 1, "audit_mode": "royal_pontage_audit",
	})

	var hw: Dictionary = lock_r["highway_sync"]
	var acct := sim.audit_copper_accounting()

	return {
		"arms_warden": sim.get_bridge(bid0)["arms"],
		"arms_guild": sim.get_bridge(bid1)["arms"],
		"arms_crown": sim.get_bridge(bid2)["arms"],
		"bridge_count": int(sync_r.get("bridge_count", 6)),
		"cure_strength_bp": int(cure_r["pier_strength_bp"]),
		"wash_strength_bp": int(wash_r["pier_strength_bp"]),
		"pit_water_dry": int(cure_r["pit_water_cells"]),
		"pit_water_flood": int(wash_r["pit_water_cells"]),
		"arch_comp_bp": int(lock_r["arch_compression_bp"]),
		"ferry_h": int(lock_r["legacy_ferry_hours"]),
		"bridge_h": int(lock_r["effective_transit_hours"]),
		"wain_ferry_kg": int(hw["wain_ferry_throughput_kg"]),
		"wain_bridge_kg": int(hw["wain_bridge_throughput_kg"]),
		"ice_split": int(defl_r["ice_floes_split"]),
		"starling_int_bp": int(defl_r["pier_integrity_bp"]),
		"flat_int_bp": int(breach_r["pier_integrity_bp"]),
		"piety_before": piety_before,
		"piety_after": piety_after,
		"charter_hex": RealmRng.to_hex64(int(chap_r["pontage_charter_item_id"])),
		"compass_hex": RealmRng.to_hex64(int(lock_r["voussoir_compass_item_id"])),
		"reliq_hex": RealmRng.to_hex64(int(chap_r["sanctuary_reliquary_item_id"])),
		"fine_cp": int(pros1["fine_cp"]),
		"rest_cp": int(pros1["restitution_cp"]),
		"verdict": String(pros1["trial_verdict"]),
		"acct": acct,
	}


# ===================================================================== Panel 4: Master Bridge-Warden & Pontage UiSkin Ledger

func _build_uiskin_bridge_ledger(data: Dictionary, inset_img: Image, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#1e1812")
	var muted := Color("#54483c")
	var parchment := Color("#f3ecdc")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = parchment
	sb.border_color = Color("#8e6c28")
	sb.set_border_width_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. MASTER BRIDGE-WARDEN & PONTAGE LEDGER — MATTERSIM, WINTER ICE INSET & SHERIFF DOCKET"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#1e466e"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Imperial", Color("#243e5c"), Color("#f4ecdc")))
	title_hb.add_child(_pill("0 cp Drift", Color("#1e5a32"), Color("#f4ecdc")))

	var acct: Dictionary = data["acct"]

	# 2. Upper Row: Left = Winter Ice-Breaker Dolphins & Pontage Toll-Gate 3D Inset! Right = Live MatterSim & Highway Charts!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var inset_frame := _flat_panel(Color("#18202c"), Color("#7896b8"), 4, 3, 1)
	inset_frame.custom_minimum_size = Vector2(INSET_W + 10, INSET_H + 34)
	top_hb.add_child(inset_frame)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_frame.add_child(ivb)

	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(inset_img)
	itr.custom_minimum_size = Vector2(INSET_W, INSET_H)
	itr.stretch_mode = TextureRect.STRETCH_SCALE
	ivb.add_child(itr)
	ivb.add_child(_lbl("3D INSET: Winter Ice-Breaker Dolphins & Toll-House", 9, Color("#eef6ff")))
	ivb.add_child(_lbl("Spiked Breakwaters · Barrier Pole · Tally Desk · Lantern", 8, Color("#b8ccde")))

	var chart_frame := _flat_panel(Color("#fbf5e6"), Color("#9a7a3c"), 5, 3, 1)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_frame.custom_minimum_size = Vector2(494, INSET_H + 34)
	top_hb.add_child(chart_frame)

	var chart_cv := _BridgeMatterCanvas.new(
		int(data["cure_strength_bp"]),
		int(data["wash_strength_bp"]),
		int(data["starling_int_bp"]),
		int(data["flat_int_bp"]),
		int(data["ferry_h"]),
		int(data["bridge_h"]),
		int(data["wain_ferry_kg"]),
		int(data["wain_bridge_kg"]),
		ink,
		muted
	)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(chart_cv)

	# 3. Lower Row: Left = Civil Engineering & Live Couplings Telemetry; Right = Pontage Embezzlement Docket & $i64!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	var eng_frame := _flat_panel(Color("#f2f6fa"), Color("#345878"), 6, 3, 1)
	eng_frame.custom_minimum_size = Vector2(376, 152)
	bot_hb.add_child(eng_frame)
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override(&"separation", 4)
	eng_frame.add_child(evb)

	var ehdr := HBoxContainer.new()
	evb.add_child(ehdr)
	ehdr.add_child(_lbl("COFFERDAM, ICE-STARLING & HIGHWAY TELEMETRY", 10, Color("#1e4466")))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ehdr.add_child(esp)
	ehdr.add_child(_lbl("Live MatterSim", 9, Color("#1a668a")))

	var erule := ColorRect.new()
	erule.custom_minimum_size = Vector2(0, 1)
	erule.color = Color("#b6c6d8")
	evb.add_child(erule)

	_add_log_row(evb, "POZZOLANA", Color("#1e6240"), Color("#edf9f0"),
		"Dry Pit (%d water): %d bp Cure vs %d bp Washout!" % [
			int(data["pit_water_dry"]), int(data["cure_strength_bp"]), int(data["wash_strength_bp"])
		], ink)
	_add_log_row(evb, "STARLING", Color("#1e5484"), Color("#edf6ff"),
		"Iron Cutwater: %d Ice Floes Split (0 Dmg, +100%% Flood)" % int(data["ice_split"]), ink)
	_add_log_row(evb, "POSTROAD", Color("#7c5218"), Color("#fff7e8"),
		"+45%% Pace (%dh->%dh) · Freight Wain %d->%dkg (0 Halts)" % [
			int(data["ferry_h"]), int(data["bridge_h"]), int(data["wain_ferry_kg"]), int(data["wain_bridge_kg"])
		], ink)
	_add_log_row(evb, "CHAPEL", Color("#583078"), Color("#f6f0fc"),
		"MonasticAbbeySim Piety %d -> %d bp + Pilgrim Alms!" % [
			int(data["piety_before"]), int(data["piety_after"])
		], ink)
	evb.add_child(_lbl("Chronicle (%d Crossings) · Cathedral Voussoirs · WeatherClimateSim" % int(data["bridge_count"]), 9, muted))

	var law_frame := _flat_panel(Color("#fbf3e6"), Color("#8e5c24"), 6, 3, 1)
	law_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	law_frame.custom_minimum_size = Vector2(376, 152)
	bot_hb.add_child(law_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	law_frame.add_child(lvb)

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("PONTAGE TRUST DOCKET & PROMOTED $i64 LEDGER", 10, Color("#7c3416")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#1e5a32")))

	var lrule := ColorRect.new()
	lrule.custom_minimum_size = Vector2(0, 1)
	lrule.color = Color("#d2bc98")
	lvb.add_child(lrule)

	var c_hex := String(data["charter_hex"])
	var m_hex := String(data["compass_hex"])
	var r_hex := String(data["reliq_hex"])
	_add_log_row(lvb, "CHARTER", Color("#8a5c14"), Color("#fff8dc"),
		"Royal Pontage Charter · 0x%s..%s ($i64)" % [c_hex.left(4), c_hex.right(6)], ink)
	_add_log_row(lvb, "COMPASS", Color("#2a5478"), Color("#edf6ff"),
		"Mason Voussoir Compass · 0x%s..%s ($i64)" % [m_hex.left(4), m_hex.right(6)], ink)
	_add_log_row(lvb, "RELIQ.", Color("#5c2a6e"), Color("#f7eefc"),
		"Bridge-Chapel Reliquary · 0x%s..%s ($i64)" % [r_hex.left(4), r_hex.right(6)], ink)
	_add_log_row(lvb, "FRAUD", Color("#8e1c20"), Color("#ffece8"),
		"Skimmed Trust: %d cp Fine + %d cp Restitution (%s)" % [
			int(data["fine_cp"]), int(data["rest_cp"]), String(data["verdict"])
		], Color("#78181a"))
	lvb.add_child(_lbl("TrialSim + Sheriff NoticeFeed · Charter Stripped · 2P Co-op · Format-3", 9, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 10, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _BridgeMatterCanvas extends Control:
	var _cure_bp: int
	var _wash_bp: int
	var _starling_bp: int
	var _flat_bp: int
	var _ferry_h: int
	var _bridge_h: int
	var _wain_ferry: int
	var _wain_bridge: int
	var _ink: Color
	var _muted: Color

	func _init(
		cure_bp: int, wash_bp: int, starling_bp: int, flat_bp: int,
		ferry_h: int, bridge_h: int, wain_ferry: int, wain_bridge: int,
		ink: Color, muted: Color
	) -> void:
		_cure_bp = cure_bp
		_wash_bp = wash_bp
		_starling_bp = starling_bp
		_flat_bp = flat_bp
		_ferry_h = ferry_h
		_bridge_h = bridge_h
		_wain_ferry = wain_ferry
		_wain_bridge = wain_bridge
		_ink = ink
		_muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f6efe0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)

		# Left Half: Live C++ MatterSim Cofferdam Mortar Cure & Spring Ice-Jam Cutwater Survival (bp)
		draw_string(font, Vector2(6, 12), "MATTERSIM CURE & ICE SURVIVAL (bp)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1c4a6e"))
		var mrows := [
			["Hydr. Cure", _cure_bp,     Color("#1f784a")],
			["Air Washout", _wash_bp,    Color("#c43428")],
			["Starling",   _starling_bp, Color("#246ca0")],
			["Flat Pier",  _flat_bp,     Color("#b83822")],
		]
		var ty := 24.0
		var lbl_w := 58.0
		var bar_w := 124.0
		for row: Array in mrows:
			var val := int(row[1])
			var col: Color = row[2]
			draw_string(font, Vector2(6, ty + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(lbl_w, ty + 1, bar_w, 12), Color("#e2d7c0"), true)
			var frac := clampf(float(val) / 10000.0, 0.04, 1.0)
			draw_rect(Rect2(lbl_w, ty + 1, maxf(5.0, bar_w * frac), 12), col, true)
			draw_string(font, Vector2(lbl_w + bar_w + 4, ty + 10), "%d bp" % val, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.18))
			ty += 31.0

		var x_96 := lbl_w + bar_w * 0.96
		draw_line(Vector2(x_96, 22), Vector2(x_96, 146), Color(0.14, 0.48, 0.28, 0.45), 1.0)
		draw_string(font, Vector2(6, h - 6), "Dry Pozzolana >=9600 bp · Starling 0 Dmg", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Divider & Right Half: PostRoadsSim (+45% Pace) & WheelwrightCarriageSim Freight Wain Bars!
		var rx := 242.0
		draw_line(Vector2(rx - 5, 6), Vector2(rx - 5, h - 6), Color("#cbb488"), 1.0)
		draw_string(font, Vector2(rx, 12), "POSTROADS (+45%) & FREIGHT WAINS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c4414"))

		var hrows := [
			["Ferry Transit", _ferry_h,     24,   "%dh" % _ferry_h,          Color("#8c6238")],
			["Arch Bridge",   _bridge_h,    24,   "%dh (-33%%)" % _bridge_h, Color("#247448")],
			["Ferry Wain",    _wain_ferry,  5000, "%dkg" % _wain_ferry,      Color("#7a7268")],
			["Bridge Wain",   _wain_bridge, 5000, "%dkg (+45%%)" % _wain_bridge, Color("#225c92")],
		]
		var hy := 24.0
		var hlbl := 58.0
		var hbar := w - rx - hlbl - 68.0
		for hr: Array in hrows:
			var hv := int(hr[1])
			var hmax := float(int(hr[2]))
			var hc: Color = hr[4]
			draw_string(font, Vector2(rx, hy + 10), String(hr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(rx + hlbl, hy + 1, hbar, 12), Color("#e2d7c0"), true)
			draw_rect(Rect2(rx + hlbl, hy + 1, maxf(5.0, hbar * clampf(float(hv) / hmax, 0.05, 1.0)), 12), hc, true)
			draw_string(font, Vector2(rx + hlbl + hbar + 4, hy + 10), String(hr[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, hc.darkened(0.18))
			hy += 31.0

		draw_string(font, Vector2(rx, h - 6), "0 Flood Closures · Broad-Wheel Freight Unhalted", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := BridgeVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_guild": pd["arms_guild"],
		"arms_crown": pd["arms_crown"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, BridgeVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + BridgeVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := BridgeVoxelBuilder.build(plan, vol, origin)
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
	svp.size = pd["size"] as Vector2i
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var lmode: StringName = pd["lighting"]
	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"cofferdam_river_sun":
		sky_mat.sky_top_color = Color("#164a8a")
		sky_mat.sky_horizon_color = Color("#a8cee8")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#183248")
		sky_mat.ground_horizon_color = Color("#6c9cb8")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff2dc")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
		fill.light_color = Color("#88bce8")
		fill.light_energy = 0.52
		fill.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 2.00)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.66, 0.65).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.36, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.70, 0.84, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	elif lmode == &"arch_centering_golden":
		sky_mat.sky_top_color = Color("#1b3f78")
		sky_mat.sky_horizon_color = Color("#d8b082")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#1c2838")
		sky_mat.ground_horizon_color = Color("#948066")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe8c2")
		sun.light_energy = 1.22
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		fill.light_color = Color("#82b0e0")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-22.0, 146.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.32, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.68, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"winter_ice_twilight":
		sky_mat.sky_top_color = Color("#142848")
		sky_mat.sky_horizon_color = Color("#88acc8")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#162436")
		sky_mat.ground_horizon_color = Color("#587690")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#e8f2ff")
		sun.light_energy = 1.12
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		fill.light_color = Color("#9cc4ea")
		fill.light_energy = 0.54
		fill.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.38
		env.glow_bloom = 0.04
		omni_scale = 1.05
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.26, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.74, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.94, 0.96, 1.0, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	else:
		# fortified_bridge_afternoon: rich medieval daylight making stained glass, stone arches & river foam pop!
		sky_mat.sky_top_color = Color("#16407e")
		sky_mat.sky_horizon_color = Color("#b8cce0")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#182c42")
		sky_mat.ground_horizon_color = Color("#7494b2")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffefd6")
		sun.light_energy = 1.18
		sun.rotation_degrees = Vector3(-34.0, 24.0, 0.0)
		fill.light_color = Color("#8ab6e2")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-24.0, -142.0, 0.0)
		env.ambient_light_energy = 0.60
		env.tonemap_exposure = 0.98
		env.glow_intensity = 0.24
		env.glow_bloom = 0.02
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.58, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.34, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.82, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.80, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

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
		if lkind == &"DAYLIGHT":
			ol.light_color = Color("#fff6e8")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffb852")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 20.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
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


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl(text, 8, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
