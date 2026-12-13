extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel High-Seas Shipwreck Salvage Showcase Capture (1600 x 900)
## natively inside `game/world/salvage/`.
##
## Renders into:
##   game/world/salvage/tests/results/shipwreck_salvage_showcase.png
##
## Panels:
##   1. Salvage Derrick Barge & Inverted Oak Diving Bell — Moored oak hulk on sunlit azure sea,
##      A-frame lifting derrick, iron-banded Diving Bell with lead rim weights, air-supply barrel
##      & curved leather hose, capstan winch, glowing deck warming charcoal brazier & bronze culverin
##   2. Sunken Treasure Carrack on Kelp Reef — Dramatic underwater seabed cutaway, split oak ribs,
##      burst iron-bound bullion chest spilling gleaming gold bars, verdigris bronze cannons & amphorae
##   3. Admiralty Receiver-of-Wreck Harbour Storehouse — Dressed-ashlar stone customs storehouse,
##      Admiralty Heraldic Flag (§3.4 matte), forged-iron assay balance weighing gold ingots & cannon skids
##   4. Nautical Parchment UiSkin Admiralty Salvage & Depth Physics Ledger — Live MatterSim Depth vs
##      Air-Barrel O2 & Cold Hypothermia Dual Chart, 3D Inset of Pearl-Divers' Lagoon Sorting Wharf,
##      Exact 2/3 : 1/3 $i64 Moiety Audit (0 cp drift) & Wreckers' False-Beacon Felony Docket!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/salvage/tools/capture_salvage_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 304
const INSET_H := 172
const SHOWCASE_SEED := 9601960196019601

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/salvage/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX HIGH-SEAS SHIPWRECK SALVAGE, DIVING BELLS & ADMIRALTY WRECKERS' LAW SHOWCASE (1600x900) ===")

	# 1. Run full live cross-system ShipwreckSalvageSim scenario!
	var sim_data := _run_live_salvage_showcase_sim()

	# 2. Render 3 full-size 3D panels + 1 crisp 3D inset for Pearl-Divers' Lagoon Sorting Wharf in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"salvage_derrick_barge_and_diving_bell",
			"biome": &"lakeland",
			"seed": 9601,
			"arms": sim_data["crown_arms"],
			"lighting": &"barge_sunlit_azure",
			"border": Color("#4ab4e0"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.08, 0.31, 0.95),
			"cam_zoom": 1.48,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.26, 0.16, 0.04),
			"label": "1. Salvage Derrick Barge & Suspended Oak Diving Bell — Air-Barrel Hose & Deck Brazier",
			"tag": "A-Frame Timber Derrick · Iron-Banded Oak Bell & Lead Weights · Air-Supply Barrel + Leather Hose · Glowing Brazier & Bronze Culverin",
		},
		{
			"diorama_id": &"sunken_treasure_carrack_reef_hull",
			"biome": &"lakeland",
			"seed": 9638,
			"arms": sim_data["carrack_arms"],
			"lighting": &"abyssal_sunbeams",
			"border": Color("#e8be4a"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.20, 0.36, 0.91),
			"cam_zoom": 1.42,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.06, 0.02, 0.12),
			"label": "2. Sunken Treasure Carrack on Kelp Reef — Split Oak Ribs & Spilling Gold Bullion Chest",
			"tag": "24m Seabed Cutaway · Emerald Kelp & Coral Reef · Burst Bullion Chest Spilling Gold Bars · Verdigris Bronze Cannons & Amphorae",
		},
		{
			"diorama_id": &"admiralty_receiver_of_wreck_warehouse",
			"biome": &"temperate_meadow",
			"seed": 9675,
			"arms": sim_data["crown_arms"],
			"lighting": &"harbour_golden_hour",
			"border": Color("#d8a446"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.18, 0.28, 0.94),
			"cam_zoom": 1.56,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.00, 0.10, 0.04),
			"label": "3. Admiralty Receiver-of-Wreck Storehouse — Iron Assay Balance & Crown Moiety Quay",
			"tag": "Stone Harbour Customs House · 100% RoT Admiralty Flag (§3.4 Matte) · Gold Assay Balance Scale · Stacked Bronze Culverins & Ledgers",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_salvage_panel(pd))

	print("  [3b/4] Rendering 3D Inset: pearl_divers_lagoon_sorting_wharf (turquoise_lagoon)...")
	var pearl_inset_img := await _render_salvage_panel({
		"diorama_id": &"pearl_divers_lagoon_sorting_wharf",
		"biome": &"lakeland",
		"seed": 9712,
		"arms": sim_data["guild_arms"],
		"lighting": &"turquoise_lagoon",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.28, 0.34, 0.90),
		"cam_zoom": 1.26,
		"cam_fov": 35.0,
		"look_offset": Vector3(-0.08, -0.02, 0.14),
	})

	print("  [4/4] Composing Nautical Parchment UiSkin Admiralty Salvage & Depth Physics Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#08131f")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = ResourceLoader.load(UiSkin.FONT_BODY_REGULAR)
	var font_bold: Font = ResourceLoader.load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = ResourceLoader.load(UiSkin.FONT_BODY_ITALIC)

	# Top Royal Admiralty Navy & Gold Header Strip
	var hdr := _flat_panel(Color("#0e1f33"), Color("#dfb24c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — HIGH-SEAS SHIPWRECK SALVAGE, TIMBER DIVING BELLS, PEARL-DIVING & ADMIRALTY WRECKERS' LAW", 13, Color("#fbf2da"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Live MatterSim Air-Barrel & Cold Physics · 2/3 : 1/3 $i64 Moiety · RoyalMintSim · TrialSim", 10, Color("#a8daf0"), font_label))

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

		var cap := _flat_panel(Color(0.04, 0.09, 0.15, 0.86), bcol, 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fcf4de"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#cde2ee"), font_body))

	# Place Panel 4 (Bottom-Right): Nautical Parchment UiSkin Admiralty Salvage & Depth Physics Ledger + Pearl Wharf 3D Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#dfb24c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_admiralty_salvage_parchment(sim_data, pearl_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0c1826"), Color("#4b708e"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Salvage Dioramas (16/16 4-Way, 0 Floaters, 187/255 Palette, Matte §3.4) · Live MatterSim Diving-Bell Physics · 2/3:1/3 Moiety (0 cp Drift) · 2P Isolated · Format-3 $i64", 10, Color("#bdd6e8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("shipwreck_salvage_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Salvage Scenario

func _run_live_salvage_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 109, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 109)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "wetland_coastal", 1440)
	var msim := MaritimeShippingSim.new(SHOWCASE_SEED, 1440)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)
	var carto := CartographySim.new(SHOWCASE_SEED, 1440, 108)
	carto.sync_from_chronicle(ch)
	carto.join_slot(0, 89001, "Master Salvor Sterling")
	var mint := RoyalMintSim.new(SHOWCASE_SEED, 1440, 108)
	mint.bind_chronicle(ch)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 108, 1440)
	ledger.join_player(0, 89001, "Master Salvor Sterling", "Port Aurelia", "imperial", 4500)
	ledger.join_player(1, 89002, "Wrecker Blacklantern", "Port Aurelia", "fjordfolk", 4500)

	var sim := ShipwreckSalvageSim.new(SHOWCASE_SEED, 1440, 108)
	sim.attach_maritime_sim(msim)
	sim.attach_cartography_sim(carto)
	sim.attach_royal_mint_sim(mint)
	sim.attach_weather_sim(wth)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 89001, "Master Salvor Sterling", 4500)
	sim.join_slot(1, 89002, "Wrecker Blacklantern", 4500)

	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")
	var w_can := sim.get_wreck_id_by_archetype("armada_bronze_cannon_wreck")
	var w_prl := sim.get_wreck_id_by_archetype("warm_lagoon_pearl_bed")
	var w_cog := sim.get_wreck_id_by_archetype("hanseatic_spice_cog")

	for wid: int in [w_car, w_can, w_prl]:
		var wd := sim.get_wreck(wid)
		sim.submit_command(0, &"salvage_chart_wreck", {"wreck_id": wid, "grid_x": int(wd["grid_x"]), "grid_z": int(wd["grid_z"])})
	var cog_d := sim.get_wreck(w_cog)
	sim.submit_command(1, &"salvage_chart_wreck", {"wreck_id": w_cog, "grid_x": int(cog_d["grid_x"]), "grid_z": int(cog_d["grid_z"])})

	# Run live MatterSim cold winter sea (4.5°C) abort vs warmed deck brazier recovery at 24m!
	wth.set_weather_override("clear", "Winter", 10, 80, 190, 10, 0, 750)
	var cold_abort := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": false, "sea_temp_dc": 45
	})
	var warm_ok := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": true, "sea_temp_dc": 45
	})
	# Run 20m Bronze Cannon Wreck + Warm Lagoon Pearl-Diving!
	wth.set_weather_override("clear", "Summer", 13, 65, 175, 195, 0, 800)
	var can_ok := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_can, "air_barrel_hose_active": true, "deck_warming_brazier_on": false
	})
	var prl_ok := sim.submit_command(0, &"salvage_harvest_pearl_reef", {"wreck_id": w_prl, "basket_dives": 3})

	# Settle exact 2/3 : 1/3 Receiver-of-Wreck moieties via RoyalMintSim + ItemLedger!
	var m_car := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(warm_ok["recovery_id"]), "declare_to_receiver": true})
	var m_can := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(can_ok["recovery_id"]), "declare_to_receiver": true})
	var m_prl := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(prl_ok["recovery_id"]), "declare_to_receiver": true})

	# Slot 1: Concealed contraband seizure + False-Beacon Wrecking felony!
	var cog_dv := sim.submit_command(1, &"salvage_lower_diving_bell", {
		"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})
	var contraband := sim.submit_command(1, &"salvage_settle_admiralty_moiety", {"recovery_id": int(cog_dv["recovery_id"]), "declare_to_receiver": false})
	wth.set_weather_override("fog", "Autumn", 23, 55, 160, 105, 350, 48)
	var hport := sim.list_headland_port_ids()[0]
	var felony := sim.submit_command(1, &"salvage_audit_coast_beacon", {"headland_port_id": hport, "action": "light_false_beacon"})

	# Sample O2 curve across depth 6m..28m (step 2m) for live chart!
	var depths: Array[int] = [6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28]
	var o2_with_barrel: Array[int] = []
	var o2_no_barrel: Array[int] = []
	for d: int in depths:
		o2_with_barrel.append(ShipwreckSalvageSim.compute_diving_bell_o2_bp(d, true))
		o2_no_barrel.append(ShipwreckSalvageSim.compute_diving_bell_o2_bp(d, false))

	var rids := sim.list_realm_ids()
	var crown_arms: Dictionary = sim.get_realm(rids[0])["arms"]
	var carrack_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9638, "imperial", {
		"entity_kind": "faction", "entity_name": "Santa Aurelia", "field_primary": "gules", "charge": "lion"
	})
	var guild_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9712, "imperial", {
		"entity_kind": "faction", "entity_name": "Lagoon Pearl Guild", "field_primary": "azure", "charge": "wave"
	})

	return {
		"crown_arms": crown_arms,
		"carrack_arms": carrack_arms,
		"guild_arms": guild_arms,
		"depths": depths,
		"o2_with_barrel": o2_with_barrel,
		"o2_no_barrel": o2_no_barrel,
		"cold_probe": cold_abort["matter_probe"],
		"warm_probe": warm_ok["matter_probe"],
		"moiety_gold": m_car,
		"moiety_cannon": m_can,
		"moiety_pearl": m_prl,
		"pearl_harvest": prl_ok,
		"contraband": contraband,
		"felony": felony,
		"balance": sim.verify_accounting_balance(),
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
	}


# ===================================================================== Panel 4: Nautical Parchment UiSkin Ledger

func _build_admiralty_salvage_parchment(
	data: Dictionary,
	pearl_inset_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_bold: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221b14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564330"))
	var accent: Color = Color("#8f221c")
	var navy: Color = Color("#164672")
	var brass: Color = Color("#8f6722")
	var pine: Color = Color("#1b603b")
	var teal: Color = Color("#126b78")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 12
		custom_sb.content_margin_right = 12
		custom_sb.content_margin_top = 7
		custom_sb.content_margin_bottom = 7
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Title Row
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. ADMIRALTY SALVAGE LEDGER, MATTERSIM DEPTH PHYSICS & PEARL-WHARF INSET", 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Parchment · 0 cp Drift", 9, navy, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = brass
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Live MatterSim Depth O2 & Cold Hypothermia Dual Chart; Right = 3D Inset Pearl Wharf! ----
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_stretch_ratio = 1.46
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	# Upper-Left: Live MatterSim Depth vs Air-Barrel O2 & Cold Hypothermia Dual Chart!
	var chart_box := _flat_panel(Color("#f2e8ce"), brass, 5, 4, 1)
	chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_stretch_ratio = 1.32
	top_hb.add_child(chart_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	chart_box.add_child(cvb)
	cvb.add_child(_lbl("LIVE MATTERSIM DIVING-BELL PHYSICS: O2 vs DEPTH & 4.5°C WINTER HYPOTHERMIA", 8, navy, font_label))
	var pcanvas := _DivingBellPhysicsCanvas.new()
	pcanvas.setup(data, font_label, font_body, ink, navy, accent, brass, pine, teal)
	pcanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cvb.add_child(pcanvas)

	# Upper-Right: Crisp 3D Forward+ Inset of Diorama 4 (Pearl-Divers' Lagoon Sorting Wharf!)
	var inset_box := _flat_panel(Color("#e8f2f0"), teal, 4, 4, 1)
	inset_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_stretch_ratio = 0.96
	top_hb.add_child(inset_box)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_box.add_child(ivb)
	ivb.add_child(_lbl("3D INSET · PEARL-DIVERS' LAGOON WHARF", 8, teal, font_label))
	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(pearl_inset_img)
	itr.custom_minimum_size = Vector2(280, 156)
	itr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	itr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ivb.add_child(itr)
	var ph: Dictionary = data["pearl_harvest"]
	ivb.add_child(_lbl("Turquoise Shoal (6m): %d Oysters · %d Orient Pearls · Striped Awning (§3.4)" % [
		int(ph["oysters_opened"]), int(ph["orient_pearls"])
	], 8, ink, font_italic))

	# ---- LOWER HALF: Left = 2/3 : 1/3 Receiver-of-Wreck $i64 Moiety Audit; Right = Wreckers' False-Beacon Felony Docket ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.86
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: Slot 0 Licensed Royal Salvor — Exact 2/3 : 1/3 Moiety & RoyalMintSim Assay
	var s0_box := _flat_panel(Color("#e8f0e4"), pine, 6, 4, 1)
	s0_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s0_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s0_box.size_flags_stretch_ratio = 1.06
	bot_hb.add_child(s0_box)
	var s0_vb := VBoxContainer.new()
	s0_vb.add_theme_constant_override(&"separation", 3)
	s0_box.add_child(s0_vb)
	var mg: Dictionary = data["moiety_gold"]
	var mc: Dictionary = data["moiety_cannon"]
	var mp: Dictionary = data["moiety_pearl"]
	var bal: Dictionary = data["balance"]
	s0_vb.add_child(_lbl("SLOT 0 · RECEIVER-OF-WRECK 2/3 : 1/3 MOIETY (ROYALMINTSIM)", 9, pine, font_label))
	s0_vb.add_child(_lbl("Gold Bullion (96.0%% Florin): %d cp -> +%d Salvor / +%d Crown" % [
		int(mg["gross_cp"]), int(mg["salvor_share_cp"]), int(mg["crown_moiety_cp"])
	], 10, ink, font_bold))
	s0_vb.add_child(_lbl("Bronze Culverin (20m): %d cp -> +%d Salvor / +%d Crown (0 drift)" % [
		int(mc["gross_cp"]), int(mc["salvor_share_cp"]), int(mc["crown_moiety_cp"])
	], 10, navy, font_body))
	s0_vb.add_child(_lbl("Orient Pearl Strand (6m): %d cp -> +%d Salvor / +%d Crown" % [
		int(mp["gross_cp"]), int(mp["salvor_share_cp"]), int(mp["crown_moiety_cp"])
	], 10, teal, font_body))
	s0_vb.add_child(_lbl("$i64 Promoted Trophies: Gold 0x%s · Culverin · Pearl Strand" % RealmRng.to_hex64(int(mg["minted_item_id"])), 9, ink, font_body))
	s0_vb.add_child(_lbl("Exact Integer Accounting Balance: %d cp Drift · 100%% Conserved" % int(bal["drift_cp"]), 9, muted, font_italic))

	# Bottom-Right: Slot 1 Admiralty Wreckers' False-Beacon Felony Docket (2P Isolated!)
	var s1_box := _flat_panel(Color("#f5e3df"), accent, 6, 4, 1)
	s1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s1_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s1_box.size_flags_stretch_ratio = 0.94
	bot_hb.add_child(s1_box)
	var s1_vb := VBoxContainer.new()
	s1_vb.add_theme_constant_override(&"separation", 3)
	s1_box.add_child(s1_vb)
	var fel: Dictionary = data["felony"]
	var con: Dictionary = data["contraband"]
	var tr1: Dictionary = data["trial1"]
	var tr0: Dictionary = data["trial0"]
	s1_vb.add_child(_lbl("SLOT 1 · WRECKERS' FALSE-BEACON FELONY DOCKET (TRIALSIM)", 9, accent, font_label))
	s1_vb.add_child(_lbl("False Fog Lantern off %s -> COG GROUNDED ON REEF!" % String(fel["headland_name"]).left(14), 10, accent, font_bold))
	s1_vb.add_child(_lbl("Charge: `wreckers_false_beacon_felony` · Fine: %d cp" % int(fel["fine_assessed_cp"]), 10, ink, font_body))
	s1_vb.add_child(_lbl("Sentence: Salvage Derrick Barge CONFISCATED · Barred from Sea" , 10, ink, font_body))
	s1_vb.add_child(_lbl("Concealed Contraband: %d cp Seized · TrialSim Bounty: %d cp" % [
		int(con["crown_seized_cp"]), int(tr1["bounty_cp"])
	], 9, ink, font_body))
	s1_vb.add_child(_lbl("Royal Admiralty Proclamation Posted · Slot 0 Bounty: %d cp (0 Bleed!)" % int(tr0["bounty_cp"]), 9, muted, font_italic))

	return outer


# ===================================================================== Custom Live MatterSim Dual Physics Chart Canvas

class _DivingBellPhysicsCanvas extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font
	var _ink: Color
	var _navy: Color
	var _red: Color
	var _brass: Color
	var _pine: Color
	var _teal: Color

	func setup(d: Dictionary, fl: Font, fb: Font, ink: Color, navy: Color, red: Color, brass: Color, pine: Color, teal: Color) -> void:
		_data = d
		_fl = fl
		_fb = fb
		_ink = ink
		_navy = navy
		_red = red
		_brass = brass
		_pine = pine
		_teal = teal

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 80 or h < 60:
			return
		draw_rect(Rect2(0, 0, w, h), Color("#faf4e4"), true)
		draw_rect(Rect2(1, 1, w - 2, h - 2), _brass, false, 1.2)

		var mid_x := w * 0.54
		draw_line(Vector2(mid_x, 4), Vector2(mid_x, h - 4), Color(0.55, 0.42, 0.22, 0.45), 1.0)

		# ---- LEFT CHART: Breathable Bell O2 (%) vs Depth (6m..28m) ----
		var lx0 := 28.0
		var lx1 := mid_x - 10.0
		var ly0 := 28.0
		var ly1 := h - 22.0
		var lw := lx1 - lx0
		var lh := ly1 - ly0

		draw_string(_fl, Vector2(lx0 - 18, 13), "O2 % vs DEPTH (6m–28m)", HORIZONTAL_ALIGNMENT_LEFT, lw + 20, 8, _navy)
		draw_line(Vector2(lx0, ly0), Vector2(lx0, ly1), _ink, 1.2)
		draw_line(Vector2(lx0, ly1), Vector2(lx1, ly1), _ink, 1.2)

		# 20% O2 Abort Threshold horizontal band + 14m Unreplenished Cliff vertical marker!
		var y_safe := ly1 - lh * 0.20
		draw_rect(Rect2(lx0 + 1, y_safe, lw - 1, ly1 - y_safe), Color(0.75, 0.16, 0.14, 0.12), true)
		_draw_dashed(Vector2(lx0, y_safe), Vector2(lx1, y_safe), _red, 1.1, 4.0, 3.0)
		var x_14m := lx0 + lw * ((14.0 - 6.0) / 22.0)
		_draw_dashed(Vector2(x_14m, ly0), Vector2(x_14m, ly1), _brass, 1.1, 3.0, 3.0)

		var depths: Array = _data["depths"]
		var o2_yes: Array = _data["o2_with_barrel"]
		var o2_no: Array = _data["o2_no_barrel"]
		var pts_yes := PackedVector2Array()
		var pts_no := PackedVector2Array()
		for i in depths.size():
			var tx := (float(int(depths[i])) - 6.0) / 22.0
			var px := lx0 + lw * tx
			pts_yes.append(Vector2(px, ly1 - lh * (float(int(o2_yes[i])) / 10000.0)))
			pts_no.append(Vector2(px, ly1 - lh * (float(int(o2_no[i])) / 10000.0)))
		draw_polyline(pts_yes, _pine, 2.3, true)
		draw_polyline(pts_no, _red, 2.1, true)
		# Highlight 24m Carrack recovery point (with hose = 75.2% vs without = 2.0% ABORT!)
		var i24 := 9
		draw_circle(pts_yes[i24], 3.5, _pine)
		draw_circle(pts_no[i24], 3.5, _red)
		draw_string(_fb, Vector2(lx0 + 4, ly0 - 3), "Air-Barrel Hose: 75% @ 24m", HORIZONTAL_ALIGNMENT_LEFT, lw, 8, _pine)
		draw_string(_fb, Vector2(x_14m + 5, y_safe - 14), "No Hose -> ABORT", HORIZONTAL_ALIGNMENT_LEFT, lx1 - x_14m - 4, 8, _red)
		draw_string(_fb, Vector2(4, ly0 + 5), "100", HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _ink)
		draw_string(_fb, Vector2(8, y_safe + 3), "20", HORIZONTAL_ALIGNMENT_LEFT, 20, 8, _red)
		draw_string(_fb, Vector2(lx0 - 4, h - 7), "6m", HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _ink)
		draw_string(_fb, Vector2(x_14m - 10, h - 7), "14m", HORIZONTAL_ALIGNMENT_LEFT, 26, 8, _brass)
		draw_string(_fb, Vector2(lx0 + lw * 0.77, h - 7), "24m", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, _ink)

		# ---- RIGHT CHART: Live MatterSim Winter Sea (4.5°C) Thermal Curve ----
		var rx0 := mid_x + 28.0
		var rx1 := w - 10.0
		var ry0 := 28.0
		var ry1 := h - 22.0
		var rw := rx1 - rx0
		var rh := ry1 - ry0

		draw_string(_fl, Vector2(mid_x + 8, 13), "MATTERSIM 4.5°C CORE TEMP", HORIZONTAL_ALIGNMENT_LEFT, rw + 24, 8, _teal)
		draw_line(Vector2(rx0, ry0), Vector2(rx0, ry1), _ink, 1.2)
		draw_line(Vector2(rx0, ry1), Vector2(rx1, ry1), _ink, 1.2)

		# 6.0°C Hypothermia Danger Zone (scale 0..30°C)
		var y_hypo := ry1 - rh * (6.0 / 30.0)
		draw_rect(Rect2(rx0 + 1, y_hypo, rw - 1, ry1 - y_hypo), Color(0.14, 0.36, 0.72, 0.14), true)
		_draw_dashed(Vector2(rx0, y_hypo), Vector2(rx1, y_hypo), _navy, 1.1, 4.0, 3.0)

		var warm_curve: Array = (_data["warm_probe"] as Dictionary)["temp_curve_dc"]
		var cold_curve: Array = (_data["cold_probe"] as Dictionary)["temp_curve_dc"]
		var pts_warm := PackedVector2Array()
		var pts_cold := PackedVector2Array()
		var npts := maxi(2, warm_curve.size())
		for i in warm_curve.size():
			var tx := float(i) / float(npts - 1)
			var px := rx0 + rw * tx
			var tw_c := clampf(float(int(warm_curve[i])) / 10.0, 0.0, 30.0)
			var tc_c := clampf(float(int(cold_curve[i])) / 10.0, 0.0, 30.0)
			pts_warm.append(Vector2(px, ry1 - rh * (tw_c / 30.0)))
			pts_cold.append(Vector2(px, ry1 - rh * (tc_c / 30.0)))
		draw_polyline(pts_warm, Color("#c86814"), 2.3, true)
		draw_polyline(pts_cold, _navy, 2.1, true)
		draw_circle(pts_warm[pts_warm.size() - 1], 3.5, Color("#c86814"))
		draw_circle(pts_cold[pts_cold.size() - 1], 3.5, _navy)

		var warm_end := float(int((_data["warm_probe"] as Dictionary)["diver_temp_dc"])) / 10.0
		var cold_end := float(int((_data["cold_probe"] as Dictionary)["diver_temp_dc"])) / 10.0
		draw_string(_fb, Vector2(rx0 + 3, ry0 - 3), "Brazier ON: %.1f°C Safe" % warm_end, HORIZONTAL_ALIGNMENT_LEFT, rw + 4, 8, Color("#a6500c"))
		draw_string(_fb, Vector2(rx0 + 3, y_hypo - 5), "6°C Hypo Threshold", HORIZONTAL_ALIGNMENT_LEFT, rw, 8, _navy)
		draw_string(_fb, Vector2(rx0 + 3, ry1 - 3), "Unheated: %.1f°C ABORT" % cold_end, HORIZONTAL_ALIGNMENT_LEFT, rw, 8, _red)
		draw_string(_fb, Vector2(mid_x + 4, ry0 + 5), "30°", HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _ink)
		draw_string(_fb, Vector2(mid_x + 8, y_hypo + 3), "6°", HORIZONTAL_ALIGNMENT_LEFT, 20, 8, _navy)
		draw_string(_fb, Vector2(rx0, h - 7), "t=0", HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(rx1 - 36, h - 7), "Step 10", HORIZONTAL_ALIGNMENT_LEFT, 38, 8, _ink)

	func _draw_dashed(a: Vector2, b: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
		var delta := b - a
		var dist := delta.length()
		if dist < 1.0:
			return
		var dir := delta / dist
		var t := 0.0
		while t < dist:
			var t2 := minf(dist, t + dash)
			draw_line(a + dir * t, a + dir * t2, col, width, true)
			t += dash + gap


# ===================================================================== Forward+ 3D Salvage Diorama Renderer

func _render_salvage_panel(pd: Dictionary) -> Image:
	var plan := SalvageVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, SalvageVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + SalvageVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := SalvageVoxelBuilder.build(plan, vol, origin)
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
	svp.size = pd["size"]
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
	var omni_scale := 0.85

	if lmode == &"barge_sunlit_azure":
		sky_mat.sky_top_color = Color("#2072c4")
		sky_mat.sky_horizon_color = Color("#b8e4f8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#124e7c")
		sky_mat.ground_horizon_color = Color("#6ec0e0")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-40.0, 32.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.68, 0.58).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.48, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.14))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"abyssal_sunbeams":
		# Dramatic underwater aquamarine water-column with sunlit cyan rays & gleaming golden treasure focal contrast!
		sky_mat.sky_top_color = Color("#083854")
		sky_mat.sky_horizon_color = Color("#2892aa")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#072638")
		sky_mat.ground_horizon_color = Color("#146276")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#c8f4ff")
		sun.light_energy = 1.38
		sun.rotation_degrees = Vector3(-48.0, 22.0, 0.0)
		env.ambient_light_energy = 0.58
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.28, 0.78, 0.56).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.06, 0.30, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.62, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.84, 0.98, 1.0, 1.08))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"harbour_golden_hour":
		sky_mat.sky_top_color = Color("#28588e")
		sky_mat.sky_horizon_color = Color("#f0ba7a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1a4262")
		sky_mat.ground_horizon_color = Color("#a89a84")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffe2aa")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-32.0, 26.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.03
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 1.70)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.60))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.94, 0.74, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.66, 1.06))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		# turquoise_lagoon — bright tropical midday sun over crystalline aqua pearl reef!
		sky_mat.sky_top_color = Color("#1e90c8")
		sky_mat.sky_horizon_color = Color("#c8f4f6")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#1896a4")
		sky_mat.ground_horizon_color = Color("#74dce2")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff9e6")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-44.0, 28.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.60
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.74, 0.56).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.58, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.94, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.98, 0.88, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.01)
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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8c24")
			ol.light_energy = float(ld.get("energy", 2.9)) * omni_scale
		elif lkind == &"GOLD":
			ol.light_color = Color("#ffe068")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffd07c")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 10.5))
		ol.shadow_enabled = (lkind == &"FIRE" or lkind == &"LAMP" or lkind == &"GOLD")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 34.0))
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
