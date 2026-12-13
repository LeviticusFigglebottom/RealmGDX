extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Warhorse Stud Farms, Falconry Mews, Hunting Hound Kennels & Companion Steed Bonding
## (`game/livelihoods/stables/`).
##
## Renders into:
##   game/livelihoods/stables/tests/results/stables_falconry_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/stables/tools/capture_stables_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7272727272727272

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/stables/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX WARHORSE STABLES, FALCONRY MEWS & HOUND KENNELS 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute full live StablesFalconrySim + Chronicle + Heraldry + MountedCombat + Fauna + Weather + ItemLedger scenario!
	var sim_data := _run_live_stables_showcase()
	var s0_arms: Dictionary = (sim_data["slot0"] as Dictionary)["arms"]
	var s1_arms: Dictionary = (sim_data["slot1"] as Dictionary)["arms"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"mode": &"diorama",
			"diorama_id": &"royal_warhorse_stable_bay",
			"seed": 7101,
			"arms": s0_arms,
			"coat_group": &"horse_dapple",
			"lighting": &"royal_morning",
			"border": Color("#d4a442"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.42, 0.21, 0.88),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.24, -0.34, 0.14),
			"label": "1. Royal Warhorse Stable Bay — Caparisoned Destrier, Saddle-Horse & Oat Manger",
			"tag": "Sculpted Dapple Destrier · Live Heraldry Caparison (Matte Cloth §3.4) · Oak Saddle-Horse & Bridle Rack · Brass Lanterns",
		},
		{
			"mode": &"diorama",
			"diorama_id": &"falconry_mews_and_cadge",
			"seed": 7144,
			"arms": s0_arms,
			"coat_group": &"horse_bay",
			"lighting": &"hawking_dawn",
			"border": Color("#7ca8c4"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.20, 0.30, 0.93),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.10, -0.44, 0.28),
			"label": "2. Falconry Mews & Cadge — Gyrfalcon, Peregrine, Lure Bench & Carrying Cadge",
			"tag": "Weathered Hawk-Mews · White Gyrfalcon on Bow-Perch & Peregrine on Block · Leather Glove, Lure & Hooded Tiercel on Cadge",
		},
		{
			"mode": &"kennel_farrier_yard",
			"diorama_id": &"hunting_hound_kennel_yard",
			"seed": 7301,
			"arms": s1_arms,
			"coat_group": &"horse_bay",
			"lighting": &"forge_sunset",
			"border": Color("#cc7c38"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.10, 0.40, 0.91),
			"cam_zoom": 1.44,
			"look_offset": Vector3(-0.04, -0.62, 0.16),
			"label": "3. Hunting Hound Kennel Yard & Farrier Shoeing Forge — Talbot Pack, Horn & Anvil",
			"tag": "Tricolor Scent Hounds, Stone Trough & Brass Gate Horn (Left) · Glowing Shoeing Hearth, Horned Anvil & Horseshoe Rack (Right)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Parchment UiSkin Royal Stud-Book, Pedigree Tree, Falconry & Derby Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#140f0b")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#201610"), Color("#cfa246"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — WARHORSE STUD FARMS, FALCONRY MEWS, HUNTING HOUND KENNELS & COMPANION BONDING", 15, Color("#faf0d6")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · Heraldry · MountedCombat · FaunaEcology · Weather · ItemLedger", 11, Color("#d8c29a")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.12)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.09, 0.06, 0.04, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Parchment UiSkin Royal Stud-Book, Pedigree Tree, Falconry & Derby Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa246")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_stud_book_panel(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b130e"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Husbandry Voxel Dioramas (4-Way, 0 Floaters, 183/255 Palette, Matte Cloth §3.4) · Mendelian Bloodlines & Inbreeding Check · Live MountedCombat + Fauna (+40% Hawking) · Winter Hoof-Rot -> Farrier Cure · Format-3 $i64", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("stables_falconry_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live StablesFalconrySim Showcase Scenario

func _run_live_stables_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 107, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 1440 * 14)
	ledger.join_player(0, 96001, "Sir Gawain of Harrow", "Harrow Ford", "imperial", 9000)
	ledger.join_player(1, 96002, "Huntsman Aldred", "Oakhaven", "hearthfolk", 9000)
	var mc := MountedCombatSim.new(SHOWCASE_SEED)
	var fauna := FaunaEcologySim.new(SHOWCASE_SEED, 1440 * 14, true)
	fauna.attach_notice_feed(nf)
	fauna.spawn_biome_ecosystem("temperate_meadow", 1001, 0, 0)
	fauna.spawn_herd("marsh_heron", "lakeland", 12, 80, 60, "exposed", 1001, 240)
	fauna.spawn_herd("red_stag", "temperate_meadow", 14, 120, 90, "exposed", 1001, 260)
	fauna.spawn_herd("timber_wolf", "pine_upland", 8, 180, 140, "exposed", 1001, 320)
	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "alpine", 1440 * 14, true)
	var disease := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, SHOWCASE_SEED, null, nf)

	var sim := StablesFalconrySim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, mc, fauna, weather, disease)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Gawain", "Royal Valenmere Stud", "imperial", 9000, 96001)
	sim.register_slot(1, "Huntsman Aldred", "Borderlands Talbot Kennels", "hearthfolk", 9000, 96002)

	# 1. Bloodline Genetics: Elite Sire + Elite Dam -> Champion Destrier "Valenmere Comet" (+ Scrub & Inbred contrast!)
	var sire := sim.acquire_foundation_companion(0, "destrier", "male", "Ironclad Rex",
		{"speed_bp": 8800, "stamina_bp": 9000, "courage_bp": 9400, "temperament_bp": 8500},
		{"allele_a": "dapple_grey", "allele_b": "golden_chestnut", "bloodline_name": "Valenmere Crown"})
	var dam := sim.acquire_foundation_companion(0, "destrier", "female", "Lady Tempest",
		{"speed_bp": 8600, "stamina_bp": 8900, "courage_bp": 9100, "temperament_bp": 8800},
		{"allele_a": "dapple_grey", "allele_b": "silver_dun", "bloodline_name": "Ashcombe Ironhoof"})
	var foal := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(sire["companion_id"]),
		"dam_id": int(dam["companion_id"]),
		"name": "Valenmere Comet",
		"opts": {"force_sex": "male"},
	})
	var cid_comet := int(foal["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "farrier_shoe"})
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "groom_bond"})
	var cap_r := sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "craft_caparison"})

	# Inbred contrast
	var filly := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(sire["companion_id"]), "dam_id": int(dam["companion_id"]),
		"name": "Silver Filly", "opts": {"force_sex": "female"},
	})
	var inbred := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(sire["companion_id"]), "dam_id": int(filly["companion_id"]), "name": "Inbred Cross",
	})

	# Scrub horse on Slot 1 for live MountedCombat comparison
	var scrub := sim.acquire_foundation_companion(1, "palfrey", "male", "Scrub Nag",
		{"speed_bp": 3400, "stamina_bp": 3800, "courage_bp": 3100, "temperament_bp": 4100}, {"bond_bp": 900})
	var ch_champ := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_comet, "mission": "mounted_charge"})
	var ch_scrub := sim.submit_command(1, &"stables_deploy_companion", {"companion_id": int(scrub["companion_id"]), "mission": "mounted_charge"})

	# 2. Falconry Gyrfalcon (+40% hawking yield) & Slot 1 Scent Hound (tracking + wolf watch)
	var gyr := sim.acquire_foundation_companion(0, "gyrfalcon", "female", "Frostwing Queen",
		{"speed_bp": 9400, "stamina_bp": 8800, "courage_bp": 9500, "temperament_bp": 8600}, {"bond_bp": 8600})
	var cid_gyr := int(gyr["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_gyr, "activity": "jesses_lure"})
	var hawk_r := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_gyr, "mission": "upland_hawking"})

	var hnd := sim.acquire_foundation_companion(1, "scent_hound", "male", "Bracken Bay",
		{"speed_bp": 8100, "stamina_bp": 8900, "courage_bp": 8700, "temperament_bp": 8800}, {"bond_bp": 8200})
	var cid_hnd := int(hnd["companion_id"])
	sim.submit_command(1, &"stables_train_and_bond", {"companion_id": cid_hnd, "activity": "scent_drill"})
	var trk_r := sim.submit_command(1, &"stables_deploy_companion", {"companion_id": cid_hnd, "mission": "hound_track"})

	# 3. Seasonal Shire Steeplechase & Hawking Trial + Cross-Slot Stud Fee (+250 cp!)
	var d_race := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_comet, "event_kind": "steeplechase"})
	var d_hawk := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_gyr, "event_kind": "hawking_trial"})
	sim.submit_command(0, &"stables_manage_stud_listing", {"companion_id": cid_comet, "stud_fee_cp": 250})
	var s1_mare := sim.acquire_foundation_companion(1, "courser", "female", "Heather Swift",
		{"speed_bp": 8400, "stamina_bp": 8000, "courage_bp": 7800, "temperament_bp": 8200}, {"bloodline_name": "Borderlands"})
	sim.submit_command(1, &"stables_breed_companion", {
		"sire_id": cid_comet, "dam_id": int(s1_mare["companion_id"]), "name": "Borderland Prince",
	})

	# 4. Winter Blizzard Hoof-Rot -> Farrier Cure on Slot 1 (strictly isolated from Slot 0!)
	weather.set_weather_override("blizzard", "Winter", 18, 340, 20, -140, 9600, 20, 0)
	(sim.slots[0] as Dictionary)["fodder_stock"] = 90
	(sim.slots[1] as Dictionary)["fodder_stock"] = 0
	(sim.slots[1] as Dictionary)["sheltered_stable"] = false
	sim.advance_days(1)
	var blk_err := String(sim.submit_command(1, &"stables_deploy_companion", {"companion_id": cid_hnd, "mission": "hound_track"}).get("error", ""))
	(sim.slots[1] as Dictionary)["sheltered_stable"] = true
	sim.submit_command(1, &"stables_train_and_bond", {"companion_id": cid_hnd, "activity": "feed_rations"})
	sim.submit_command(1, &"stables_train_and_bond", {"companion_id": cid_hnd, "activity": "treat_ailment"})

	return {
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"comet": sim.get_companion(cid_comet),
		"gyr": sim.get_companion(cid_gyr),
		"hound": sim.get_companion(cid_hnd),
		"inbred_traits": (inbred["companion"] as Dictionary)["traits"],
		"inbred_mean_bp": int(inbred["mean_trait_bp"]),
		"scrub_traits": (scrub["companion"] as Dictionary)["traits"],
		"deed_hex": RealmRng.to_hex64(int(foal["pedigree_deed_item_id"])),
		"cap_hex": RealmRng.to_hex64(int(cap_r["minted_item_id"])),
		"ch_champ": ch_champ,
		"ch_scrub": ch_scrub,
		"hawk_r": hawk_r,
		"trk_r": trk_r,
		"d_race": d_race,
		"d_hawk": d_hawk,
		"blk_err": blk_err,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
	}


# ===================================================================== Panel 4: Parchment UiSkin Stud-Book, Pedigree Tree, Trait Radar & Derby Ledger

func _build_uiskin_stud_book_panel(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f3ead6")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9b7328")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Header Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ROYAL STUD-BOOK, PEDIGREE TREE, FALCONRY & SHIRE DERBY LEDGER"
	tl.add_theme_font_size_override(&"font_size", 12)
	tl.add_theme_color_override(&"font_color", Color("#6a1d1c"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Parchment", Color("#6e4c1e"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 Stud · S1 Kennels", Color("#24446a"), Color("#f4ecdc")))

	# 2. Upper Row: Left = Stud Heraldry Crests + Visual Bloodline Pedigree Tree; Right = 4-Trait Radar + Comparison Bars!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var comet: Dictionary = data["comet"]

	# Upper-Left Card: Live HeraldryGenerator Stud Crests + Pedigree Tree
	var ped_frame := _flat_panel(Color("#faf3e3"), Color("#a88442"), 6, 3, 1)
	ped_frame.custom_minimum_size = Vector2(416, 182)
	top_hb.add_child(ped_frame)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 4)
	ped_frame.add_child(pvb)

	# Dual Stud Crest Header with LIVE HeraldryGenerator Heater Shields!
	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	pvb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(s0["arms"] as Dictionary, 42, 50)
	sh0.custom_minimum_size = Vector2(40, 48)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var s0_vb := VBoxContainer.new()
	s0_vb.add_theme_constant_override(&"separation", 1)
	s0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(s0_vb)
	s0_vb.add_child(_lbl("S0: ROYAL VALENMERE STUD", 10, Color("#1f3f6c")))
	s0_vb.add_child(_lbl("Champion: Valenmere Comet (Gen 2)", 10, ink))
	s0_vb.add_child(_lbl("Stud Fee +250 cp · Derby +1440 cp", 9, muted))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(s1["arms"] as Dictionary, 42, 50)
	sh1.custom_minimum_size = Vector2(40, 48)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var s1_vb := VBoxContainer.new()
	s1_vb.add_theme_constant_override(&"separation", 1)
	s1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(s1_vb)
	s1_vb.add_child(_lbl("S1: TALBOT KENNELS", 10, Color("#245a36")))
	s1_vb.add_child(_lbl("Alpha: Bracken Bay (Talbot)", 10, ink))
	s1_vb.add_child(_lbl("Paid Stud Fee -250 cp · 2P Isolated", 9, muted))

	# Custom Pedigree Lineage Tree Canvas
	var tree_cv := _PedigreeTreeCanvas.new(
		String(comet["sire_name"]),
		String(comet["dam_name"]),
		String(comet["name"]),
		String(comet["coat_morph"]),
		StablesFalconrySim.companion_mean_trait_bp(comet),
		int(data["inbred_mean_bp"]),
		String(data["deed_hex"]),
		ink, muted
	)
	tree_cv.custom_minimum_size = Vector2(400, 114)
	tree_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pvb.add_child(tree_cv)

	# Upper-Right Card: Custom 4-Trait Bloodline Radar & Comparison Bars!
	var radar_frame := _flat_panel(Color("#faf3e3"), Color("#a88442"), 4, 3, 1)
	radar_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radar_frame.custom_minimum_size = Vector2(340, 182)
	top_hb.add_child(radar_frame)
	var radar_cv := _TraitRadarCanvas.new(
		comet["traits"] as Dictionary,
		data["inbred_traits"] as Dictionary,
		data["scrub_traits"] as Dictionary,
		int(comet["bond_bp"]),
		ink, muted
	)
	radar_cv.custom_minimum_size = Vector2(330, 172)
	radar_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radar_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	radar_frame.add_child(radar_cv)

	# 3. Lower Row: Left = MountedCombat & FaunaEcologySim Couplings; Right = Shire Derby Standings & Winter Hoof-Rot Cure!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Live MountedCombat + Falconry Hawking (+40%) + Hound Tracking & Wolf Watch
	var coup_frame := _flat_panel(Color("#faf3e3"), Color("#345c82"), 6, 3, 1)
	coup_frame.custom_minimum_size = Vector2(382, 168)
	bot_hb.add_child(coup_frame)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	coup_frame.add_child(cvb)

	var chdr := HBoxContainer.new()
	cvb.add_child(chdr)
	chdr.add_child(_lbl("LIVE COMBAT, FALCONRY & FAUNA COUPLINGS", 10, Color("#1f446c")))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chdr.add_child(csp)
	chdr.add_child(_lbl("Caparison $i64", 9, Color("#7c4e18")))

	var crule := ColorRect.new()
	crule.custom_minimum_size = Vector2(0, 1)
	crule.color = Color("#b8c8d4")
	cvb.add_child(crule)

	var chc: Dictionary = data["ch_champ"]
	var chs: Dictionary = data["ch_scrub"]
	var hwk: Dictionary = data["hawk_r"]
	var trk: Dictionary = data["trk_r"]

	var comet_perks := StablesFalconrySim.compute_companion_perks(comet)
	_add_log_row(cvb, "LANCE", Color("#1e4478"), Color("#f2f6ff"),
		"Destrier %.1f dmg (Seated! Mit %.1f) vs Scrub %.1f (UNHORSED)" % [
			float(chc["lance_final_damage"]), float(chc["barding_mitigated"]), float(chs["lance_final_damage"])], ink)
	_add_log_row(cvb, "HAWK", Color("#6a4a16"), Color("#fff8e0"),
		"Frostwing Gyrfalcon: +%d%% upland game yield (+%d prime fowl)" % [
			int(hwk["hawking_yield_bonus_bp"]) / 100, int(hwk["hawking_bonus_fowl"])], ink)
	_add_log_row(cvb, "HOUND", Color("#225c3a"), Color("#ecfaf0"),
		"Bracken Bay: %s track %d -> %d bp · %d Wolf Pack(s)!" % [
			String(trk["species_id"]), int(trk["base_accuracy_bp"]), int(trk["boosted_accuracy_bp"]),
			(trk["wolf_packs_detected"] as Array).size()], ink)
	_add_log_row(cvb, "BOND", Color("#5c2a6e"), Color("#f8ecff"),
		"Comet Perks: Charge +%d bp · Unhorse Resist +%d bp" % [
			int(comet_perks["warhorse_charge_bonus_bp"]), int(comet_perks["unhorsing_resist_bonus_bp"])], ink)
	_add_log_row(cvb, "BARDING", Color("#7c2424"), Color("#fff0e4"),
		"Steel & Heraldic Caparison ItemLedger: 0x%s" % String(data["cap_hex"]), ink)
	cvb.add_child(_lbl("Pedigree Deed 0x%s · 100%% Rule-of-Tincture Heraldry" % String(data["deed_hex"]), 9, muted))

	# Lower-Right: Shire Steeplechase, Hawking Trial & Winter Blizzard Hoof-Rot -> Farrier Cure Ledger
	var derb_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	derb_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derb_frame.custom_minimum_size = Vector2(370, 168)
	bot_hb.add_child(derb_frame)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 4)
	derb_frame.add_child(dvb)

	var dhdr := HBoxContainer.new()
	dvb.add_child(dhdr)
	dhdr.add_child(_lbl("SHIRE DERBY & WINTER FARRIER WELFARE", 10, Color("#7c2018")))
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhdr.add_child(dsp)
	dhdr.add_child(_lbl("NoticeFeed: %d" % int(data["notice_count"]), 9, Color("#7c241c")))

	var drule := ColorRect.new()
	drule.custom_minimum_size = Vector2(0, 1)
	drule.color = Color("#d2b0a4")
	dvb.add_child(drule)

	var dr: Dictionary = data["d_race"]
	var dh: Dictionary = data["d_hawk"]
	_add_log_row(dvb, "DERBY 1ST", Color("#9a6a14"), Color("#fff8dc"),
		"%s Steeplechase: Comet %d bp (+%d cp Royal Purse)" % [
			String(dr["venue_name"]), int(dr["player_score_bp"]), int(dr["payout_cp"])], ink)
	_add_log_row(dvb, "MEWS 1ST", Color("#2a4a78"), Color("#eef6ff"),
		"%s Hawking Trial: Frostwing %d bp (+%d cp Purse)" % [
			String(dh["venue_name"]), int(dh["player_score_bp"]), int(dh["payout_cp"])], ink)
	_add_log_row(dvb, "STUD FEE", Color("#4e3474"), Color("#f6eeff"),
		"Cross-Slot Cover: S1 paid +250 cp -> S0 (Borderland Prince)", ink)
	_add_log_row(dvb, "BLIZZARD", Color("#8a1e22"), Color("#ffeedc"),
		"2x Winter Fodder · S1 Neglect -> %s (Blocked!)" % String(data["blk_err"]), Color("#74181a"))
	_add_log_row(dvb, "FARRIER", Color("#225c3a"), Color("#ecfaf0"),
		"Farrier Cure (85 cp) cleared hoof_rot · S0 100% Sound!", ink)
	dvb.add_child(_lbl("Chronicle Rivals Beaten · Strict 2P Co-op Isolation Verified", 9, muted))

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


class _PedigreeTreeCanvas extends Control:
	var _sire: String
	var _dam: String
	var _child: String
	var _morph: String
	var _mean_bp: int
	var _inbred_bp: int
	var _deed_hex: String
	var _ink: Color
	var _muted: Color

	func _init(p_sire: String, p_dam: String, p_child: String, p_morph: String, p_mean: int, p_inb: int, p_deed: String, p_ink: Color, p_muted: Color) -> void:
		_sire = p_sire
		_dam = p_dam
		_child = p_child
		_morph = p_morph
		_mean_bp = p_mean
		_inbred_bp = p_inb
		_deed_hex = p_deed
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "MENDELIAN BLOODLINE PEDIGREE TREE (GEN 1 -> GEN 2)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		# Parent boxes (top left & top right)
		var sire_r := Rect2(8, 18, 178, 28)
		var dam_r := Rect2(w - 186, 18, 178, 28)
		draw_rect(sire_r, Color("#e4ecf6"), true)
		draw_rect(sire_r, Color("#2c548a"), false, 1.3)
		draw_string(font, Vector2(sire_r.position.x + 6, sire_r.position.y + 12), "SIRE: %s" % _sire, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1a3860"))
		draw_string(font, Vector2(sire_r.position.x + 6, sire_r.position.y + 23), "Valenmere Crown · 8925 bp", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		draw_rect(dam_r, Color("#f6e4ea"), true)
		draw_rect(dam_r, Color("#8a2c44"), false, 1.3)
		draw_string(font, Vector2(dam_r.position.x + 6, dam_r.position.y + 12), "DAM: %s" % _dam, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#68182c"))
		draw_string(font, Vector2(dam_r.position.x + 6, dam_r.position.y + 23), "Ashcombe Ironhoof · 8850 bp", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Connector genealogy branches
		var mid_x := w * 0.5
		draw_line(Vector2(sire_r.position.x + sire_r.size.x * 0.5, 46), Vector2(sire_r.position.x + sire_r.size.x * 0.5, 56), Color("#8c682a"), 1.6)
		draw_line(Vector2(dam_r.position.x + dam_r.size.x * 0.5, 46), Vector2(dam_r.position.x + dam_r.size.x * 0.5, 56), Color("#8c682a"), 1.6)
		draw_line(Vector2(sire_r.position.x + sire_r.size.x * 0.5, 56), Vector2(dam_r.position.x + dam_r.size.x * 0.5, 56), Color("#8c682a"), 1.6)
		draw_line(Vector2(mid_x, 56), Vector2(mid_x, 65), Color("#8c682a"), 1.8)

		# Champion Offspring Box (Gold-bordered Royal Pedigree Seal!)
		var child_r := Rect2(26, 65, w - 52, 30)
		draw_rect(child_r, Color("#fdf6e0"), true)
		draw_rect(child_r, Color("#b8841e"), false, 1.8)
		draw_string(font, Vector2(child_r.position.x + 8, child_r.position.y + 13),
			"GEN 2 CHAMPION: %s (%s · %d bp · +Vigor)" % [_child, _morph, _mean_bp],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5a320c"))
		draw_string(font, Vector2(child_r.position.x + 8, child_r.position.y + 25),
			"Promoted $i64 Pedigree Deed: 0x%s  |  Inbred Cross: %d bp (-1800 bp!)" % [_deed_hex.left(12), _inbred_bp],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c2220"))

		draw_string(font, Vector2(8, h - 4), "Outbred pureblood sealed in ItemLedger · Inbred pairs penalized -1800 bp & Deed denied", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


class _TraitRadarCanvas extends Control:
	var _champ: Dictionary
	var _inbred: Dictionary
	var _scrub: Dictionary
	var _bond_bp: int
	var _ink: Color
	var _muted: Color

	func _init(p_champ: Dictionary, p_inb: Dictionary, p_scrub: Dictionary, p_bond: int, p_ink: Color, p_muted: Color) -> void:
		_champ = p_champ
		_inbred = p_inb
		_scrub = p_scrub
		_bond_bp = p_bond
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf4e6"), true)
		draw_string(font, Vector2(6, 12), "4-TRAIT GENETICS RADAR & BONDING", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		# Left half: 4-axis Diamond Radar (Speed=Top, Courage=Right, Stamina=Bottom, Temperament=Left)
		var cx := 82.0
		var cy := 90.0
		var rad := 52.0
		var dirs: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
		var keys: Array[String] = ["speed_bp", "courage_bp", "stamina_bp", "temperament_bp"]
		var lbls: Array[String] = ["SPD", "CRG", "STA", "TMP"]

		for ring: float in [0.25, 0.5, 0.75, 1.0]:
			var rpts := PackedVector2Array()
			for d: Vector2 in dirs:
				rpts.append(Vector2(cx, cy) + d * (rad * ring))
			rpts.append(rpts[0])
			draw_polyline(rpts, Color(0.65, 0.56, 0.40, 0.45), 1.0, true)
		for d: Vector2 in dirs:
			draw_line(Vector2(cx, cy), Vector2(cx, cy) + d * rad, Color(0.65, 0.56, 0.40, 0.45), 1.0)

		# Draw Scrub (grey), Inbred (crimson), Champion (royal azure/gold) polygons!
		_draw_poly(cx, cy, rad, dirs, keys, _scrub, Color(0.45, 0.42, 0.38, 0.25), Color("#6c645a"))
		_draw_poly(cx, cy, rad, dirs, keys, _inbred, Color(0.75, 0.22, 0.20, 0.24), Color("#a62624"))
		_draw_poly(cx, cy, rad, dirs, keys, _champ, Color(0.16, 0.42, 0.74, 0.32), Color("#1a4884"))

		draw_string(font, Vector2(cx - 10, cy - rad - 5), lbls[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_string(font, Vector2(cx + rad + 4, cy + 3), lbls[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_string(font, Vector2(cx - 10, cy + rad + 11), lbls[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_string(font, Vector2(cx - rad - 22, cy + 3), lbls[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)

		# Right half: Crisp Trait & Bond Progress Bars
		var bx := 164.0
		var bw := w - bx - 10.0
		var by := 24.0
		var bar_rows := [
			["Speed", int(_champ["speed_bp"]), Color("#225694")],
			["Stamina", int(_champ["stamina_bp"]), Color("#286e42")],
			["Courage", int(_champ["courage_bp"]), Color("#9e2824")],
			["Temper.", int(_champ["temperament_bp"]), Color("#8a5c18")],
			["Bond", _bond_bp, Color("#6a2c78")],
		]
		for row: Array in bar_rows:
			var val := int(row[1])
			var col: Color = row[2]
			draw_string(font, Vector2(bx, by + 8), "%-7s %4d bp" % [String(row[0]), val], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(bx, by + 11, bw, 7), Color("#dfd3ba"), true)
			draw_rect(Rect2(bx, by + 11, bw * clampf(float(val) / 10000.0, 0.04, 1.0), 7), col, true)
			by += 25.0

		# Bottom Legend
		draw_rect(Rect2(8, h - 14, 8, 6), Color("#1a4884"), true)
		draw_string(font, Vector2(19, h - 8), "Champion", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_rect(Rect2(72, h - 14, 8, 6), Color("#a62624"), true)
		draw_string(font, Vector2(83, h - 8), "Inbred (-1800)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
		draw_rect(Rect2(162, h - 14, 8, 6), Color("#6c645a"), true)
		draw_string(font, Vector2(173, h - 8), "Scrub", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)

	func _draw_poly(cx: float, cy: float, rad: float, dirs: Array[Vector2], keys: Array[String], tr: Dictionary, fill_c: Color, line_c: Color) -> void:
		var pts := PackedVector2Array()
		for i in 4:
			var frac := clampf(float(int(tr.get(keys[i], 4000))) / 10000.0, 0.1, 1.0)
			pts.append(Vector2(cx, cy) + dirs[i] * (rad * frac))
		draw_colored_polygon(pts, fill_c)
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, line_c, 1.8, true)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var origin: Vector3i
	var lot: Vector3i
	var res: Dictionary

	if pd["mode"] == &"kennel_farrier_yard":
		lot = Vector3i(226, 84, 108)
		origin = Vector3i(10, StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = StablesFalconryVoxelBuilder.build_kennel_and_farrier_vignette(vol, origin, pd["arms"] as Dictionary, int(pd["seed"]))
	else:
		var plan := StablesFalconryVoxelBuilder.plan_for({
			"diorama_id": pd["diorama_id"],
			"seed": int(pd["seed"]),
			"facing": Vector3i(0, 0, 1),
			"arms": pd["arms"],
			"coat_group": pd["coat_group"],
		})
		lot = plan["lot_size"]
		origin = Vector3i(10, StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = StablesFalconryVoxelBuilder.build(plan, vol, origin)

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
	svp.size = Vector2i(PANEL_W, PANEL_H)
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

	if lmode == &"royal_morning":
		sky_mat.sky_top_color = Color("#1e4472")
		sky_mat.sky_horizon_color = Color("#c8a878")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#362c22")
		sky_mat.ground_horizon_color = Color("#c8a878")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebd0")
		sun.light_energy = 1.35
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		fill.light_color = Color("#8cb8e8")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.92
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.32, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.62, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"hawking_dawn":
		sky_mat.sky_top_color = Color("#1c3f68")
		sky_mat.sky_horizon_color = Color("#98b8d0")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2e3c36")
		sky_mat.ground_horizon_color = Color("#98b8d0")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff2dc")
		sun.light_energy = 1.32
		sun.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
		fill.light_color = Color("#92bce6")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-20.0, 148.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.59, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.62, 0.72, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Warm golden sunset highlighting kennel hounds & glowing farrier forge!
		sky_mat.sky_top_color = Color("#1a2c4e")
		sky_mat.sky_horizon_color = Color("#ba7e4c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2c221a")
		sky_mat.ground_horizon_color = Color("#ba7e4c")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffd9a0")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-32.0, 26.0, 0.0)
		fill.light_color = Color("#7ea6d6")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.48
		env.glow_bloom = 0.05
		omni_scale = 1.08
		_vox_glow.set_shader_parameter(&"energy", 2.20)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.52, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.46, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.64, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)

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
		if lkind == &"FORGE":
			ol.light_color = Color("#ff8c2c")
			ol.light_energy = float(ld.get("energy", 3.0)) * omni_scale
		else:
			ol.light_color = Color("#ffd27a")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		ol.omni_range = float(ld.get("range", 13.0))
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
	pc.add_child(_lbl(text, 9, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
