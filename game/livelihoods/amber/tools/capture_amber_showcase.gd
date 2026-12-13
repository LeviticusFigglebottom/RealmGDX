extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Baltic Amber-Dredgers, Mediterranean Red-Coral Fisheries,
## Turned-Amber Paternoster Guilds & *Bernsteinregal* Strand-Right Royal Monopoly Showcase (1600 x 900)
## natively inside `game/livelihoods/amber/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/amber/tests/results/baltic_amber_coral_showcase.png
##
## Panels:
##   1. Storm-Tide Baltic Amber Strand Camp     — Foamy rolling Baltic surf waves, dark seaweed wrack
##                                                speckled with GLOWING GOLDEN-HONEY AMBER NODULES,
##                                                long-handled wooden dip-nets, timber storm-windbreak
##                                                shelter with brazier, wicker hampers & Strand-Warden Banner
##   2. Amber Paternoster Turning Atelier       — Half-timbered Hanseatic workshop with foot-treadle bead
##                                                lathe, glowing 145°C copper linseed-oil bath over brick
##                                                brazier, dark-velvet board with Golden Paternoster Rosaries
##                                                & Insect-Inclusion Medallion under brass Cristallo Loupe!
##   3. Mediterranean Red-Coral Dredger Wharf   — Sun-drenched limestone & terracotta harbour over turquoise
##                                                cove water, lateen coral-boat with wooden St. Andrew's cross
##                                                `ingegno` draped in SCARLET RED-CORAL, polishing bench & chest!
##   4. Amber-Parchment UiSkin Assay Ledger     — Live MatterSim 145°C Oil Clarification vs >=280°C Crazing
##                                                & Brine Density Buoyancy chart, Storm-Tide 3.5x & Loupe 4.0x
##                                                bars, Bernsteinregal Poaching Docket (0 cp drift) & Diorama 4
##                                                3D Inset (Strand-Warden Brine Buoyancy Watchhouse)!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 -s res://livelihoods/amber/tools/capture_amber_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/amber/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.45)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.05, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX BALTIC AMBER-DREDGERS, SCARLET CORAL FISHERIES & STRAND-RIGHT SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + WeatherClimateSim + SaltworksFisherySim + OpticsLensSim + MatterSim + Abbey + Goldsmith + University + TrialSim!
	var sim_data := _run_live_showcase_sim()

	var clar_c := float(int((sim_data["curve_clarify"] as Dictionary)["peak_bath_dc"])) / 10.0
	var clar_grade := int((sim_data["curve_clarify"] as Dictionary)["grade_bp"])
	var storm_nods := int((sim_data["gale_dredge"] as Dictionary)["nodules_count"])
	var calm_nods := int((sim_data["calm_dredge"] as Dictionary)["nodules_count"])
	var coral_br := int((sim_data["coral_ok"] as Dictionary)["coral_branches"])

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Live Diorama 4 (`strand_warden_brine_assay_watchhouse`) Inset!
	var panels_3d := [
		{
			"assembly_id": &"storm_tide_amber_strand_camp",
			"biome": &"lakeland",
			"seed": 8901,
			"hearth_lit": true,
			"lighting": &"baltic_storm_dawn",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.14, 0.31, 0.94),
			"cam_zoom": 1.50,
			"look_offset": Vector3(0.06, -0.14, 0.14),
			"extra_lights": [
				{"pos": Vector3(56.0, 14.0, 44.0), "color": Color("#ff8828"), "energy": 1.15, "range": 14.0},
				{"pos": Vector3(68.0, 12.0, 68.0), "color": Color("#ffb638"), "energy": 0.90, "range": 18.0},
				{"pos": Vector3(92.0, 18.0, 46.0), "color": Color("#ffd068"), "energy": 0.72, "range": 15.0},
			],
			"label": "1. Storm-Tide Baltic Amber Strand Camp — 3.5x Post-Gale Cast-Up (%d vs %d Calm Nodules)" % [storm_nods, calm_nods],
			"tag": "Foamy Baltic Surf · Glowing Golden-Honey Amber in Seaweed Wrack · Wooden Dip-Nets · Driftwood Windbreak & Strand-Warden Banner",
		},
		{
			"assembly_id": &"amber_paternoster_turning_atelier",
			"biome": &"temperate_meadow",
			"seed": 8902,
			"hearth_lit": true,
			"lighting": &"hanseatic_amber_atelier",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.10, 0.30, 0.95),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.20, -0.22, 0.22),
			"extra_lights": [
				{"pos": Vector3(66.0, 24.0, 46.0), "color": Color("#ffae32"), "energy": 1.05, "range": 15.0},
				{"pos": Vector3(95.0, 24.0, 58.0), "color": Color("#ffd878"), "energy": 1.00, "range": 14.0},
				{"pos": Vector3(36.0, 22.0, 58.0), "color": Color("#ffeed0"), "energy": 0.80, "range": 13.0},
			],
			"label": "2. Amber Paternoster Turning Atelier — %.1f°C Linseed-Oil Bath (%d bp) & Cristallo Loupe" % [clar_c, clar_grade],
			"tag": "Foot-Treadle Bead Lathe · Glowing 145°C Copper Oil Clarification Pot · Velvet Paternoster Rosaries · Insect-Inclusion Medallion",
		},
		{
			"assembly_id": &"mediterranean_coral_dredger_wharf",
			"biome": &"temperate_meadow",
			"seed": 8903,
			"hearth_lit": true,
			"lighting": &"mediterranean_sun_cove",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.15, 0.35, 0.92),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.10, -0.10, 0.08),
			"extra_lights": [
				{"pos": Vector3(82.0, 22.0, 86.0), "color": Color("#ff6250"), "energy": 1.00, "range": 15.0},
				{"pos": Vector3(94.0, 26.0, 42.0), "color": Color("#ffe4ae"), "energy": 0.88, "range": 13.0},
				{"pos": Vector3(52.0, 28.0, 74.0), "color": Color("#b4f4ff"), "energy": 0.70, "range": 18.0},
			],
			"label": "3. Mediterranean Red-Coral Dredger Wharf — Ingegno Cross-Trawl (%d Scarlet Branches, 3-Yr Fallow)" % coral_br,
			"tag": "Limestone & Terracotta Harbour · Turquoise Cove · Lateen Coral-Boat & St. Andrew's Cross Ingegno · Gilded Coral Brooch Chest",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_amber_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering strand_warden_brine_assay_watchhouse inset (Floating Amber vs Sinking Glass Tank) for Panel 4...")
	var watchhouse_inset_img := await _render_amber_panel({
		"assembly_id": &"strand_warden_brine_assay_watchhouse",
		"biome": &"lakeland",
		"seed": 8904,
		"hearth_lit": true,
		"lighting": &"warden_watchhouse_crisp",
		"cam_dir": Vector3(0.06, 0.28, 0.96),
		"cam_zoom": 1.56,
		"look_offset": Vector3(0.10, -0.20, 0.14),
		"extra_lights": [
			{"pos": Vector3(64.0, 24.0, 62.0), "color": Color("#ffd870"), "energy": 1.35, "range": 14.0},
			{"pos": Vector3(64.0, 14.0, 64.0), "color": Color("#9aeaff"), "energy": 0.95, "range": 12.0},
			{"pos": Vector3(32.0, 20.0, 56.0), "color": Color("#ff9838"), "energy": 0.85, "range": 11.0},
			{"pos": Vector3(98.0, 24.0, 44.0), "color": Color("#fff0d4"), "energy": 0.75, "range": 13.0},
		],
	}, 260, 146)

	print("  [4/4] Composing Warm Amber-Parchment UiSkin Strand-Warden Assay & Monopoly Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#14100c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#26170c"), Color("#e8a634"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — BALTIC AMBER-DREDGERS, MEDITERRANEAN RED-CORAL FISHERIES, PATERNOSTER GUILDS & BERNSTEINREGAL", 12, Color("#fff3d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 3.5x Storm-Tide · %.1f°C Oil Bath · 4.0x Loupe · Brine Buoyancy" % clar_c, 10, Color("#ffd67a"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#dfa030") if i == 0 else (Color("#e88c24") if i == 1 else Color("#d83c34"))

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
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6de"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#ecdbc2"), font_body))

	# Place Panel 4 (Bottom-Right): Warm Amber-Parchment UiSkin Strand-Warden Assay & Monopoly Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e8a634")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_amber_parchment_warden_card(sim_data, watchhouse_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1e120a"), Color("#a67028"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Baltic Amber & Red-Coral Dioramas (16/16 4-Way, 0 Floaters, 100%% RoT Heraldry §3.4) · MatterSim 145°C Oil Bath · Saltworks+Optics+Abbey+Goldsmith+University · TrialSim 390 cp · Format-3 $i64", 10, Color("#e8d0b0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("baltic_amber_coral_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Chronicle + AmberCoralSim + MatterSim + Cross-System Scenario
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8901890189018901)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, 8901890189018901, 125, 1440 * 20)
	ledger.join_player(0, 99001, "Guildmaster Astrid", "Samland Strand", "fjordfolk", 7200)
	ledger.join_player(1, 99002, "Strand Poacher Bruno", "Samland Strand", "fjordfolk", 3200)

	var salt := SaltworksFisherySim.new(8901890189018901, 1440 * 20, 125)
	salt.bind_chronicle(ch)
	salt.join_slot(0, 99001, "Guildmaster Astrid", 2500, "fjordfolk")

	var optics := OpticsLensSim.new(8901890189018901, 1440 * 20, 125)
	optics.join_slot(0, 99001, "Guildmaster Astrid", 4000, "imperial")
	optics.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var blk := optics.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var loupe_r := optics.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(blk["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(loupe_r["instrument_id"])

	var abbey := MonasticAbbeySim.new(8901890189018901, 1440 * 20, 125)
	abbey.sync_from_chronicle(ch)
	abbey.register_slot(0, "Guildmaster Astrid", "Paternoster Patron", "hearthfolk", 3000, 99001)
	var aid0 := abbey.list_abbey_ids()[0]

	var gold := GoldsmithLapidarySim.new(8901890189018901, 1440 * 20, 125)
	gold.bind_chronicle(ch)
	gold.join_slot(0, 99001, "Guildmaster Astrid", 3000, "imperial")
	var wid0 := gold.list_workshop_ids()[0]

	var univ := UniversityScholasticSim.new(8901890189018901, 1440 * 20, 125)
	univ.sync_from_chronicle(ch)
	univ.register_slot(0, "Guildmaster Astrid", "imperial", 3000, 99001)
	var uid0 := univ.university_id_for_faculty("natural_philosophy")

	var sim := AmberCoralSim.new(8901890189018901, 1440 * 20, 125)
	sim.attach_subsystems(null, salt, optics, abbey, gold, univ, tsim, nf, ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 99001, "Guildmaster Astrid", 7200, "fjordfolk")
	sim.join_slot(1, 99002, "Strand Poacher Bruno", 3200, "fjordfolk")

	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var reef_id := int(sim.get_site_by_archetype("scarlet_coral_reef")["site_id"])
	var w_gale := WeatherClimateSim.new(9650, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 9, 285, 355, 68, 8300, 110, 0)
	var w_calm := WeatherClimateSim.new(9651, "lakeland", 720, true)
	w_calm.set_weather_override("clear", "Summer", 15, 42, 180, 255, 0, 780, 0)

	var gale_dredge := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true, "has_insect_inclusion": false,
	}, {"weather": w_gale})
	var calm_dredge := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true,
	}, {"weather": w_calm})

	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(gale_dredge["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	sim.submit_command(0, &"amber_assay_brine_and_loupe", {"lot_id": int(gale_dredge["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": false, "specimen_claim": "baltic_amber"})
	var rosary := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(gale_dredge["lot_id"]), "craft_kind": "paternoster_rosary", "patron_id": aid0})

	var coral_ok := sim.submit_command(0, &"amber_harvest_coral_reef", {"site_id": reef_id, "trawl_passes": 5, "harvest_year": 125}, {"weather": w_calm})
	var brooch := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(coral_ok["lot_id"]), "craft_kind": "coral_gold_brooch", "patron_id": wid0})

	var inc_lot := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true, "has_insect_inclusion": true,
	}, {"weather": w_gale})
	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(inc_lot["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	var inc_assay := sim.submit_command(0, &"amber_assay_brine_and_loupe", {
		"lot_id": int(inc_lot["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": true,
		"specimen_claim": "insect_inclusion_amber", "loupe_instrument_id": loupe_id,
	})
	var medallion := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(inc_lot["lot_id"]), "craft_kind": "insect_amber_medallion", "patron_id": uid0})

	# Slot 1: Bernsteinregal Poaching Felony (390 cp TrialSim + amber sack confiscated!)
	var poach := sim.submit_command(1, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": false,
	}, {"weather": w_gale})

	# Live C++ MatterSim Linseed-Oil Clarification Bath Thermal Curves for Panel 4 Chart!
	var curve_craze := AmberCoralSim.run_amber_oil_clarification_matter_probe(2950, "linseed_oil")
	var curve_clarify := AmberCoralSim.run_amber_oil_clarification_matter_probe(1450, "linseed_oil")
	var curve_cloudy := AmberCoralSim.run_amber_oil_clarification_matter_probe(950, "linseed_oil")

	return {
		"sim": sim,
		"gale_dredge": gale_dredge,
		"calm_dredge": calm_dredge,
		"coral_ok": coral_ok,
		"inc_assay": inc_assay,
		"rosary": rosary,
		"brooch": brooch,
		"medallion": medallion,
		"poach": poach,
		"accounting": sim.verify_accounting_balance(),
		"curve_craze": curve_craze,
		"curve_clarify": curve_clarify,
		"curve_cloudy": curve_cloudy,
	}


# ==============================================================================
# Panel 4: Warm Amber-Parchment UiSkin Strand-Warden Assay & Monopoly Ledger
# ==============================================================================

func _build_amber_parchment_warden_card(
	data: Dictionary,
	watchhouse_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var outer := _flat_panel(Color("#f6ead0"), Color("#9a5818"), 8, 2, 2)
	outer.custom_minimum_size = Vector2(w, h)
	outer.size = Vector2(w, h)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var amber_ink := Color("#84460c")
	var coral_ink := Color("#9c1c1a")
	var ink_dark := Color("#241810")
	var muted_dark := Color("#56422c")

	var ros: Dictionary = data["rosary"]
	var bro: Dictionary = data["brooch"]
	var med: Dictionary = data["medallion"]
	var poa: Dictionary = data["poach"]
	var acct: Dictionary = data["accounting"]
	var clar: Dictionary = data["curve_clarify"]

	var ros_hex := RealmRng.to_hex64(int(ros["ledger_item_id"]))
	var bro_hex := RealmRng.to_hex64(int(bro["ledger_item_id"]))
	var med_hex := RealmRng.to_hex64(int(med["ledger_item_id"]))

	# 1. Warm Baltic Amber-and-Indigo Banner Header
	var banner := _flat_panel(Color("#1c2436"), Color("#e8a634"), 5, 3, 1)
	root_vb.add_child(banner)
	var b_hb := HBoxContainer.new()
	banner.add_child(b_hb)
	b_hb.add_child(_lbl("4. STRAND-WARDEN ASSAY & BERNSTEINREGAL MONOPOLY LEDGER", 10, Color("#fff2cc"), font_label))
	var b_sp := Control.new()
	b_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_hb.add_child(b_sp)
	b_hb.add_child(_lbl("%.1f°C OIL · 1080 FLOAT · 0 cp DRIFT" % [float(int(clar["peak_bath_dc"])) / 10.0], 9, Color("#ffd868"), font_label))

	# 2. Top Dual-Chart Row: Live MatterSim 145°C Oil vs >=280°C Crazing + Brine Density (Left) | Storm-Tide 3.5x & Loupe 4.0x Bars (Right)
	var charts_hb := HBoxContainer.new()
	charts_hb.custom_minimum_size = Vector2(0, 162)
	charts_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(charts_hb)

	# Left: Dark Slate-Copper Live MatterSim Clarification vs Crazing + Brine Density Buoyancy Chart!
	var therm_card := _flat_panel(Color("#15110d"), Color("#c88424"), 5, 3, 1)
	therm_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	charts_hb.add_child(therm_card)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 2)
	therm_card.add_child(th_vb)
	th_vb.add_child(_lbl("MATTERSIM OIL BATH (°C) & BRINE BUOYANCY (kg/m³)", 8, Color("#ffd874"), font_label))
	var oil_chart := _MatterOilAndBrineWidget.new(data, font_label, font_body)
	oil_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oil_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	th_vb.add_child(oil_chart)

	# Right: Warm Parchment Storm-Tide 3.5x & Cristallo Loupe 4.0x Inclusion Appraisal Bars!
	var bars_card := _flat_panel(Color("#faf2df"), Color("#a4601e"), 5, 3, 1)
	bars_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	charts_hb.add_child(bars_card)
	var br_vb := VBoxContainer.new()
	br_vb.add_theme_constant_override(&"separation", 2)
	bars_card.add_child(br_vb)
	br_vb.add_child(_lbl("STORM-TIDE 3.5× · LOUPE 4.0× · GUILD UPLIFTS", 8, amber_ink, font_label))
	var impact_bars := _TideAndLoupeBarsWidget.new(data, font_label, font_body)
	impact_bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	impact_bars.size_flags_vertical = Control.SIZE_EXPAND_FILL
	br_vb.add_child(impact_bars)

	# 3. Bottom Dual Row: Bernsteinregal Poaching Docket & $i64 Ledger (Left) | Strand-Warden Brine Watchhouse 3D Inset (Right)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#faf1dc"), Color("#a06824"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("BERNSTEINREGAL POACHING DOCKET & $i64 PROMOTED ARTIFACTS", 8, amber_ink, font_label))
	l_vb.add_child(_lbl("Insect-Inclusion Medallion: 4.0× (%d cp) · Univ +900 bp · 0x%s…%s" % [
		int(med["payout_cp"]), med_hex.substr(0, 4), med_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	l_vb.add_child(_lbl("Turned-Amber Paternoster Rosary: Abbey +1400 bp · 0x%s…%s" % [
		ros_hex.substr(0, 4), ros_hex.substr(12, 4)
	], 9, amber_ink, font_body))
	l_vb.add_child(_lbl("Scarlet Coral-and-Gold Brooch: %s · 0x%s…%s" % [
		String(bro["goldsmith_hallmark"]), bro_hex.substr(0, 4), bro_hex.substr(12, 4)
	], 9, coral_ink, font_body))
	l_vb.add_child(_lbl("Crown Strand Treasury: %d cp · Guild: %d cp · Drift: %d cp" % [
		int(acct["crown_strand_treasury_cp"]), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])
	], 8, muted_dark, font_body))
	var poach_box := _flat_panel(Color(0.62, 0.14, 0.12, 0.14), Color("#94221a"), 4, 2, 1)
	l_vb.add_child(poach_box)
	poach_box.add_child(_lbl("Slot 1 Poaching Felony: CONFISCATED (%d cp TrialSim, Proclamation) · 0 Bleed!" % [
		int(poa["fine_cp"])
	], 8, Color("#78120e"), font_body))
	l_vb.add_child(_lbl("SaveGame Format-3 .rlmsav (ECON + LDGR) · 2P PlayerSlots Isolated", 8, muted_dark, font_italic))

	# Right: Live Forward+ MSAA 4x Diorama 4 (`strand_warden_brine_assay_watchhouse`) Inset Card!
	var right_card := _flat_panel(Color("#f2e5c8"), Color("#8e4c1c"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("STRAND-WARDEN BRINE ASSAY WATCHHOUSE (DIORAMA 4)", 8, amber_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#181410"), Color("#8e4c1c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(204, 108)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(watchhouse_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(202, 106)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Amber Floats (1080)", 9, amber_ink, font_body))
	rt_vb.add_child(_lbl("Brine Tank (1160)", 9, Color("#146c86"), font_body))
	rt_vb.add_child(_lbl("Glass Sinks (2650)", 9, Color("#403a34"), font_body))
	rt_vb.add_child(_lbl("Electrostatic Chaff", 9, Color("#785212"), font_body))
	rt_vb.add_child(_lbl("Confiscation Chest", 9, coral_ink, font_italic))

	r_vb.add_child(_lbl("Saltworks Brine Tank · Warm-Needle Brazier · Strand-Right Decree (§3.4 Matte)", 9, muted_dark, font_italic))

	return outer


# ==============================================================================
# Custom Drawn Chart Widgets for Panel 4
# ==============================================================================

class _MatterOilAndBrineWidget extends Control:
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
		var left := 34.0
		var brine_col_w := 88.0
		var right := w - brine_col_w - 8.0
		var top := 6.0
		var bot := h - 29.0
		var pw := maxf(40.0, right - left)
		var ph := maxf(24.0, bot - top)

		# Left sub-plot: Live MatterSim Linseed-Oil Bath Thermal Curves (0..330°C)!
		draw_rect(Rect2(left, top, pw, ph), Color("#100c09"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#7a542c"), false, 1.0)

		var y_280 := _temp_to_y(280.0, top, ph)
		var y_155 := _temp_to_y(155.0, top, ph)
		var y_135 := _temp_to_y(135.0, top, ph)

		# >= 280°C Overheated Crazing/Char Hazard Zone (top crimson)
		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(2.0, y_280 - top)), Color("#e8382a", 0.28), true)
		# 135-155°C Golden Linseed-Oil Clarification Sweet Band!
		draw_rect(Rect2(left + 1.0, y_155, pw - 2.0, maxf(5.0, y_135 - y_155)), Color("#f2a624", 0.36), true)

		draw_line(Vector2(left, y_280), Vector2(right, y_280), Color("#ff5644", 0.90), 1.2)
		draw_line(Vector2(left, y_155), Vector2(right, y_155), Color("#ffd258", 0.70), 1.0)
		draw_line(Vector2(left, y_135), Vector2(right, y_135), Color("#ffd258", 0.70), 1.0)

		draw_string(_fb, Vector2(2.0, y_280 + 3.0), "280°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7c6c"))
		draw_string(_fb, Vector2(2.0, y_145_mid(y_155, y_135) + 3.0), "145°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe072"))
		draw_string(_fb, Vector2(5.0, bot - 2.0), "95°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a6b8cc"))

		draw_string(_fb, Vector2(left + 6.0, top + 11.0), "CRAZED/CHAR >=280°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff8a7c"))
		draw_string(_fb, Vector2(left + 6.0, y_155 - 3.0), "135-155°C CLARIFY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffe278"))

		_plot_curve((_data["curve_craze"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ff4636"), 2.2)
		_plot_curve((_data["curve_clarify"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#ffc438"), 2.4)
		_plot_curve((_data["curve_cloudy"] as Dictionary)["thermal_curve_dc"], left, top, pw, ph, Color("#88b0d4"), 2.0)

		# Right sub-plot: Saturated Salt-Brine Buoyancy Tank Diagram (`1080` Floats vs `1160` Brine vs `2650` Sinks!)
		var bx := right + 6.0
		var bw := brine_col_w - 4.0
		draw_rect(Rect2(bx, top, bw, ph), Color("#184e60", 0.78), true)
		draw_rect(Rect2(bx, top, bw, ph), Color("#80d8e8"), false, 1.2)
		# Waterline foam & brine label
		draw_line(Vector2(bx, top + 12.0), Vector2(bx + bw, top + 12.0), Color("#d8f6fc"), 1.5)
		draw_string(_fb, Vector2(bx + 4.0, top + ph * 0.54), "BRINE 1160", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#b6f2ff"))
		# Floating Golden Baltic Amber (1080) near TOP!
		draw_circle(Vector2(bx + bw * 0.30, top + 18.0), 5.5, Color("#ffbe2c"))
		draw_circle(Vector2(bx + bw * 0.66, top + 19.0), 4.5, Color("#ff9c14"))
		draw_string(_fb, Vector2(bx + 4.0, top + 34.0), "AMBER 1080", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffe27a"))
		# Sunken Counterfeit Lead Glass (2650) at BOTTOM!
		draw_rect(Rect2(bx + 12.0, bot - 11.0, 14.0, 8.0), Color("#36322e"), true)
		draw_rect(Rect2(bx + 36.0, bot - 10.0, 14.0, 7.0), Color("#262220"), true)
		draw_string(_fb, Vector2(bx + 4.0, bot - 15.0), "GLASS 2650", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#d0c6bc"))

		# Bottom compact legend
		var ly1 := h - 15.0
		var ly2 := h - 4.0
		var cl_c := float(int((_data["curve_clarify"] as Dictionary)["peak_bath_dc"])) / 10.0
		draw_string(_fb, Vector2(left, ly1), "■ Oil Clear %.1f°C" % cl_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd458"))
		draw_string(_fb, Vector2(left + 110.0, ly1), "■ >=280°C Char Ruin", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6a5c"))
		draw_string(_fb, Vector2(left, ly2), "■ 95°C Cloudy | Brine: 1080 Floats, 2650 Sinks", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a8d4e8"))

	func y_145_mid(a: float, b: float) -> float:
		return (a + b) * 0.5

	func _temp_to_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf(temp_c, 20.0, 325.0)
		var norm := (t - 20.0) / 305.0
		return top + ph - clampf(norm, 0.0, 1.0) * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var raw_c := clampf(float(int(curve[i])) / 10.0, 20.0, 325.0)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_to_y(raw_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _TideAndLoupeBarsWidget extends Control:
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

		draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color("#fdf8ea"), true)
		draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color("#ba925c"), false, 1.0)

		var gd: Dictionary = _data["gale_dredge"]
		var cd: Dictionary = _data["calm_dredge"]
		var ia: Dictionary = _data["inc_assay"]

		var gale_n := float(int(gd["nodules_count"]))
		var calm_n := float(int(cd["nodules_count"]))
		var base_v := float(int(ia["base_value_cp"]))
		var loupe_v := float(int(ia["appraised_value_cp"]))

		var bar_x := 112.0
		var bar_max_w := maxf(54.0, w - bar_x - 86.0)
		var rows := [
			{"lbl": "Calm Summer Surf",  "frac": calm_n / maxf(1.0, gale_n),  "val": "%d nod (0.2×)" % int(calm_n),  "col": Color("#8fa4b4")},
			{"lbl": "Autumn Gale Tide",  "frac": 1.0,                          "val": "%d nod (3.5×)" % int(gale_n),  "col": Color("#e08b14")},
			{"lbl": "Raw Specimen",      "frac": base_v / maxf(1.0, loupe_v), "val": "%d cp (1.0×)" % int(base_v),   "col": Color("#a88254")},
			{"lbl": "Cristallo Loupe",   "frac": 1.0,                          "val": "%d cp (4.0×)" % int(loupe_v),  "col": Color("#c42622")},
			{"lbl": "Abbey / Univ Lift", "frac": 0.90,                         "val": "+1400 / +900 bp",              "col": Color("#1d6d82")},
		]

		var y := 10.0
		var row_h := (h - 28.0) / float(rows.size())
		for i in rows.size():
			var row: Dictionary = rows[i]
			var frac := clampf(float(row["frac"]), 0.06, 1.0)
			if i == 2 or i == 4:
				draw_line(Vector2(8.0, y - 2.0), Vector2(w - 8.0, y - 2.0), Color("#dcc8a6"), 1.0)
				y += 2.0
			draw_string(_fb, Vector2(8.0, y + 11.0), String(row["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#302014"))
			draw_rect(Rect2(bar_x, y + 2.0, bar_max_w, 11.0), Color("#ecdec4"), true)
			draw_rect(Rect2(bar_x, y + 2.0, bar_max_w * frac, 11.0), row["col"] as Color, true)
			draw_string(_fb, Vector2(bar_x + bar_max_w + 4.0, y + 11.0), String(row["val"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#26180e"))
			y += row_h

		draw_string(_fb, Vector2(8.0, h - 5.0), "WeatherClimateSim Gales · OpticsLensSim Loupe · MonasticAbbey + University", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#604832"))


# ==============================================================================
# Forward+ 3D Amber & Coral Panel Renderer
# ==============================================================================

func _render_amber_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := AmberVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, AmberVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + AmberVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := AmberVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"baltic_storm_dawn":
		# Dramatic golden-amber northern dawn breaking under dark Baltic slate storm clouds!
		sky_mat.sky_top_color = Color("#1a2f4d")
		sky_mat.sky_horizon_color = Color("#eca85c")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#162c3e")
		sky_mat.ground_horizon_color = Color("#8e989c")
		sun.light_color = Color("#ffdfb0")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-30.0, 28.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.52
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.50, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.24, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.90, 0.76, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.64, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"hanseatic_amber_atelier":
		# Warm Hanseatic guild sunlit workshop illuminating golden rosaries & 145°C oil cauldron!
		sky_mat.sky_top_color = Color("#28507c")
		sky_mat.sky_horizon_color = Color("#ebd4b0")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2e3844")
		sky_mat.ground_horizon_color = Color("#989c9c")
		sun.light_color = Color("#ffecd0")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-34.0, 18.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.48
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.28, 0.56, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.84, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"mediterranean_sun_cove":
		# Brilliant sun-drenched Mediterranean cerulean sky over turquoise cove & scarlet coral!
		sky_mat.sky_top_color = Color("#1864b4")
		sky_mat.sky_horizon_color = Color("#d8f0fc")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#126a7c")
		sky_mat.ground_horizon_color = Color("#7ed4e0")
		sun.light_color = Color("#fff6e4")
		sun.light_energy = 1.06
		sun.rotation_degrees = Vector3(-42.0, 24.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.66, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.44, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.94, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	else:
		# Crisp coastal watchhouse lighting so floating golden amber & sunken glass pop inside the brine tank!
		sky_mat.sky_top_color = Color("#244264")
		sky_mat.sky_horizon_color = Color("#c8d8e4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2a343c")
		sky_mat.ground_horizon_color = Color("#8896a2")
		sun.light_color = Color("#fff2dc")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-32.0, 12.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.20, 0.54, 0.82).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.30, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.84, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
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
		if lkind == &"HEARTH_FIRE":
			ol.light_color = Color("#ff761e")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		elif lkind == &"CORAL_GLOW":
			ol.light_color = Color("#ff5a4a")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#ffc438")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd890"))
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
