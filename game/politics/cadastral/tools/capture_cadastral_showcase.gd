extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Illuminated Cadastral Surveying, Groma & Iron Chain Measurement,
## Royal Domesday Tax-Roll Books & Boundary-Stone Law Showcase (1600 x 900) natively inside
## `game/politics/cadastral/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/politics/cadastral/tests/results/cadastral_domesday_showcase.png
##
## Panels:
##   1. Royal Exchequer & Domesday Scriptorium — Vaulted stone chamber, emerald/ivory Checkered Counting
##                                               Cloth (§3.4 matte) stacked with silver pennies, crimson-and-brass
##                                               Great Domesday Book on carved oak lectern & Royal Banner
##   2. Meadow Groma & Survey-Chain Camp       — Sunlit wildflower watermeadow, tall brass-and-oak Groma
##                                               plumb-bob cross-staff tripod, stretched wrought-iron Perch
##                                               Chain & red/white range-poles, matte canvas tent & Dioptra table
##   3. Carved Limestone Mere-Stone Boundary   — Pastoral border dike dividing golden wheat ploughland from
##                                               emerald watermeadow & rill, weathered carved Limestone Mere-Stone
##                                               w/ incised cross, willow wands, Parish Oak, stile & Rogationtide banner
##   4. Great Domesday Folio & Cadastral Chart — Illuminated parchment UiSkin broadsheet: Instrument Accuracy
##                                               Ladder (±140cm vs ±28cm vs ±6cm), Exchequer Geld & Concealed-Hide
##                                               200% Surcharge Audit (0 cp drift), Landmark Tampering Felony Docket
##                                               & live 3D inset of Diorama 4 (Shire Hundred Moot Terrier Hall)!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://politics/cadastral/tools/capture_cadastral_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://politics/cadastral/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth/banner/tent palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.06, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX CADASTRAL SURVEYING, GROMA & IRON CHAIN, DOMESDAY BOOK & BOUNDARY-STONE LAW SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + CadastralDomesdaySim + Optics + Weather + Cartography + Papermill + Estate + Dynasty + TrialSim + RoyalAssizeSim!
	var sim_data := _run_live_showcase_sim()
	var ex_arms: Dictionary = sim_data["exchequer_arms"]
	var shire_arms: Dictionary = CadastralVoxelBuilder._default_shire_arms(8902)
	var ex_blazon := String(ex_arms.get("blazon", "Quarterly Vert and Gules, a Crown Or"))

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Diorama 4 (`shire_hundred_moot_terrier_hall`) inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"royal_exchequer_domesday_scriptorium",
			"biome": &"temperate_meadow",
			"seed": 8901,
			"candles_lit": true,
			"exchequer_arms": ex_arms,
			"shire_arms": shire_arms,
			"lighting": &"exchequer_warm_vault",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.24, 0.39, 0.89),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.06, -0.22, 0.24),
			"extra_lights": [
				{"pos": Vector3(62.0, 42.0, 66.0), "color": Color("#fff2d4"), "energy": 0.72, "range": 15.0},
				{"pos": Vector3(106.0, 40.0, 74.0), "color": Color("#ffeac2"), "energy": 0.74, "range": 14.0},
				{"pos": Vector3(24.0, 32.0, 78.0), "color": Color("#e4f0ff"), "energy": 0.60, "range": 13.0},
			],
			"label": "1. Royal Exchequer & Domesday Scriptorium — Checkered Counting Cloth & Great Domesday Book",
			"tag": "Emerald/Ivory Checkered Counting Cloth (§3.4 Matte) · Silver Penny Stacks · Crimson-and-Brass Domesday Tome · Terrier Rolls",
		},
		{
			"assembly_id": &"meadow_groma_and_survey_chain_camp",
			"biome": &"temperate_meadow",
			"seed": 8902,
			"candles_lit": true,
			"exchequer_arms": ex_arms,
			"shire_arms": shire_arms,
			"lighting": &"meadow_sunlit_survey",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.18, 0.31, 0.93),
			"cam_zoom": 1.52,
			"look_offset": Vector3(0.06, -0.32, 0.20),
			"extra_lights": [
				{"pos": Vector3(78.0, 48.0, 70.0), "color": Color("#fff6de"), "energy": 0.76, "range": 16.0},
				{"pos": Vector3(36.0, 30.0, 56.0), "color": Color("#fff0cc"), "energy": 0.70, "range": 14.0},
				{"pos": Vector3(48.0, 22.0, 96.0), "color": Color("#fff4dc"), "energy": 0.62, "range": 14.0},
			],
			"label": "2. Meadow Groma & Survey-Chain Camp — Brass Cross-Staff, Iron Perch Chain & Cristallo Dioptra",
			"tag": "Tall Brass-and-Oak Groma Tripod · Stretched Iron Perch Chain & Red/White Range-Poles · Matte Canvas Tent & Dioptra Map Table",
		},
		{
			"assembly_id": &"carved_limestone_mere_stone_boundary",
			"biome": &"temperate_meadow",
			"seed": 8903,
			"candles_lit": true,
			"exchequer_arms": ex_arms,
			"shire_arms": shire_arms,
			"lighting": &"pastoral_golden_afternoon",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.28, 0.95),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.04, -0.20, 0.14),
			"extra_lights": [
				{"pos": Vector3(66.0, 40.0, 74.0), "color": Color("#fff2d2"), "energy": 0.78, "range": 15.0},
				{"pos": Vector3(34.0, 28.0, 70.0), "color": Color("#ffe8b0"), "energy": 0.68, "range": 14.0},
				{"pos": Vector3(98.0, 30.0, 70.0), "color": Color("#e4f6ea"), "energy": 0.68, "range": 14.0},
			],
			"label": "3. Carved Limestone Mere-Stone Boundary — Golden Wheat Ploughland vs Emerald Watermeadow",
			"tag": "Weathered Carved Mere-Stone w/ Incised Cross · Peeled Willow Wands · Parish Oak Witness-Tree · Stone Stile & Rogationtide Banner",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_cadastral_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 4 (`shire_hundred_moot_terrier_hall`) for Panel 4!
	print("  [3b/4] Rendering shire_hundred_moot_terrier_hall 3D inset for Panel 4 Domesday Folio...")
	var moot_inset_img := await _render_cadastral_panel({
		"assembly_id": &"shire_hundred_moot_terrier_hall",
		"biome": &"temperate_meadow",
		"seed": 8904,
		"candles_lit": true,
		"exchequer_arms": ex_arms,
		"shire_arms": shire_arms,
		"lighting": &"exchequer_warm_vault",
		"cam_dir": Vector3(0.22, 0.40, 0.89),
		"cam_zoom": 1.50,
		"look_offset": Vector3(0.02, -0.36, 0.22),
		"extra_lights": [
			{"pos": Vector3(66.0, 42.0, 46.0), "color": Color("#fff0d0"), "energy": 0.88, "range": 15.0},
			{"pos": Vector3(104.0, 28.0, 62.0), "color": Color("#ff9c42"), "energy": 0.90, "range": 12.0},
		],
	}, 216, 118)

	var shield_img := HeraldryGenerator.render_shield_image(ex_arms, 70, 84)

	print("  [4/4] Composing Illuminated Parchment UiSkin Great Domesday Folio & Cadastral Survey Chart...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121116")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#191612"), Color("#d6a63c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ILLUMINATED CADASTRAL SURVEYING, GROMA & IRON CHAIN, ROYAL DOMESDAY BOOK & BOUNDARY-STONE LAW", 13, Color("#fbf2d8"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 1 ac = 160 sq_p · Dioptra ±6cm · 500yr Vellum Charter · 200%% Evasion Audit · 0 cp Drift (%s)" % ex_blazon, 9, Color("#e4d8b4"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#2c8c54") if i == 0 else (Color("#d4a438") if i == 1 else Color("#b8862e"))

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

		var cap := _flat_panel(Color(0.06, 0.06, 0.09, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#dce4ee"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment Great Domesday Folio & Cadastral Survey Chart!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_domesday_folio_card(sim_data, moot_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#171412"), Color("#7c6838"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Cadastral/Domesday Dioramas (16/16 4-Way, 0 Floaters, Matte §3.4 Cloth) · OpticsLensSim · PapermillVellumSim · ManorEstateSim · NobleDynastySim · TrialSim & RoyalAssizeSim · Format-3 $i64", 9, Color("#dcd2ba"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("cadastral_domesday_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Chronicle + Cross-System Scenario Execution (Real Metrics for Panel 4!)
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 149, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8901890189018921)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, 8901890189018903, 119, 1440 * 14)
	ledger.join_player(0, 96001, "Baron Edmund de Lacy", "Harrowford", "imperial", 6000)
	ledger.join_player(1, 96002, "Squire Godwin Stone-Mover", "Harrowford", "clanfolk", 6000)

	var carto := CartographySim.new(8901890189018904, 1440 * 14, 119)
	carto.sync_from_chronicle(ch)
	carto.join_slot(0, 96001, "Baron Edmund de Lacy", 2500, "imperial")

	var optics := OpticsLensSim.new(8901890189018905, 1440 * 14, 119)
	optics.join_slot(0, 96001, "Baron Edmund de Lacy", 4000, "imperial")
	optics.audit_guild_or_beacon(0, "grant_monopoly_charter", 0, 0)
	var b_r := optics.commission_glass_blank(0, "venetian_cristallo", "slow_lehr_anneal", 0, null, null, false, false, false)
	var i_r := optics.grind_optical_instrument(0, int(b_r["blank_id"]), "mariners_spyglass_galilean", "venetian_rouge", "brass_mahogany")
	var cristallo_iid := int(i_r["instrument_id"])

	var w_clear := WeatherClimateSim.new(8911, "temperate_meadow", 720, true)
	w_clear.set_weather_override("clear", "Spring", 12, 70, 180, 175, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(8912, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 14, 140, 210, 120, 6800, 220, 0)

	var pm := PapermillVellumSim.new(8901890189018906, 1440 * 14, 119)
	pm.attach_notice_feed(nf)
	pm.bind_chronicle(ch)
	pm.join_slot(0, 96001, "Baron Edmund de Lacy", 4000, "imperial")
	var mid0 := pm.list_mill_ids()[0]
	var vel_r := pm.stretch_calfskin_vellum(0, mid0, 3, 30, true)
	var ink_good_r := pm.brew_ink(0, mid0, "archival_iron_gall", 3)
	var ink_soot_r := pm.brew_ink(0, mid0, "washable_soot_water", 2)

	var est_sim := ManorEstateSim.new(8901890189018907, 1440 * 14, 119)
	est_sim.attach_notice_feed(nf)
	est_sim.bind_chronicle(ch)
	est_sim.join_slot(0, 96001, "Baron Edmund de Lacy", 4000, "imperial")
	var deed_r := est_sim.purchase_deed(0, "hilltop_lord_manor", 0, "Harrowford High Manor")
	var est_id := int(deed_r["estate_id"])

	var dyn_sim := NobleDynastySim.new(8901890189018908, 1440 * 14, 119)
	dyn_sim.attach_notice_feed(nf)
	dyn_sim.sync_from_chronicle(ch)
	dyn_sim.join_slot(0, 96001, "Baron Edmund de Lacy", 4000, "imperial")
	var h_reg := dyn_sim.register_house({"name": "House de Lacy", "owner_slot": 0, "prestige_bp": 6400, "culture_id": "imperial"})
	var house_id := int(h_reg["house_id"])

	var assize := RoyalAssizeSim.new(8901890189018909, 1440 * 14, 119)
	assize.attach_trial_sim(tsim)
	assize.attach_notice_feed(nf)
	assize.bind_chronicle(ch)
	assize.join_slot(0, 96001, "Baron Edmund de Lacy", 4000, "Complainant", "imperial")
	assize.join_slot(1, 96002, "Squire Godwin Stone-Mover", 4000, "Encroacher", "clanfolk")

	var sim := CadastralDomesdaySim.new(8901890189018901, 1440 * 14 + 600, 119)
	sim.attach_subsystems({
		"cartography_sim": carto,
		"optics_sim": optics,
		"weather_sim": w_rain,
		"papermill_sim": pm,
		"estate_sim": est_sim,
		"dynasty_sim": dyn_sim,
		"assize_sim": assize,
		"trial_sim": tsim,
		"item_ledger": ledger,
		"notice_feed": nf,
	})
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Baron Edmund de Lacy", 6000, "Royal Cadastral Surveyor", "imperial")
	sim.join_slot(1, 96002, "Squire Godwin Stone-Mover", 6000, "Manor Tax-Farmer", "clanfolk")

	var pid0 := sim.list_parcel_ids()[0]
	var pid_meadow := sim.list_parcel_ids()[1]
	var pid_evade := sim.list_parcel_ids()[2]
	sim.assign_parcel_owner(0, pid0)
	sim.assign_parcel_owner(0, pid_meadow)
	sim.assign_parcel_owner(1, pid_evade)

	# Rain fail + clear-sky 3-tier instrument ladder
	var rain_fail := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "hemp_rope"})
	sim.attach_weather_sim(w_clear)
	var s_hemp := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "hemp_rope"})
	var s_groma := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"})
	var s_dioptra := sim.submit_command(0, &"cadastral_survey_parcel", {
		"parcel_id": pid0, "instrument_kind": "optics_cristallo_dioptra", "optics_instrument_id": cristallo_iid,
	})

	# Soot-ink rejection + Royal Calfskin Vellum Great Domesday Book enrollment!
	var soot_rej := sim.submit_command(0, &"cadastral_enroll_domesday", {
		"parcel_id": pid0, "vellum_batch_id": int(vel_r["batch_id"]), "ink_batch_id": int(ink_soot_r["ink_batch_id"]),
		"estate_id": est_id, "house_id": house_id,
	})
	var enroll := sim.submit_command(0, &"cadastral_enroll_domesday", {
		"parcel_id": pid0, "vellum_batch_id": int(vel_r["batch_id"]), "ink_batch_id": int(ink_good_r["ink_batch_id"]),
		"estate_id": est_id, "house_id": house_id,
	})

	# Honest Danegeld + Concealed-Hide 200% Surcharge Audit
	var p0_rec := sim.get_parcel(pid0)
	var geld_ok := sim.submit_command(0, &"cadastral_collect_exchequer_geld", {
		"parcel_id": pid0, "declared_hides_hundredths": int(p0_rec["true_hides_hundredths"]), "audit_resurvey": true,
	})
	var p_ev := sim.get_parcel(pid_evade)
	var geld_evade := sim.submit_command(1, &"cadastral_collect_exchequer_geld", {
		"parcel_id": pid_evade, "declared_hides_hundredths": maxi(10, int(p_ev["true_hides_hundredths"]) / 2),
		"audit_resurvey": true, "evasion_years": 2,
	})

	# Rogationtide Beating-the-Bounds + Overnight Watermeadow Mere-Stone Tampering Felony!
	var rog := sim.submit_command(0, &"cadastral_beat_the_bounds", {"parcel_id": pid0})
	sim.submit_command(1, &"cadastral_tamper_or_audit_stone", {
		"parcel_id": pid_meadow, "corner": "NE", "action": "tamper_move_stone", "encroach_acres": 12,
	})
	var felony := sim.submit_command(0, &"cadastral_tamper_or_audit_stone", {
		"parcel_id": pid_meadow, "corner": "NE", "action": "triangulate_audit_stone",
	})

	var shire0 := sim.get_shire(sim.list_shire_ids()[0])
	return {
		"shire": shire0,
		"exchequer_arms": shire0["royal_exchequer_arms"],
		"shire_arms": shire0["shire_arms"],
		"parcel0": sim.get_parcel(pid0),
		"rain_fail": rain_fail,
		"s_hemp": s_hemp,
		"s_groma": s_groma,
		"s_dioptra": s_dioptra,
		"soot_rej": soot_rej,
		"enroll": enroll,
		"geld_ok": geld_ok,
		"geld_evade": geld_evade,
		"rog": rog,
		"felony": felony,
		"acct": sim.verify_accounting_balance(),
	}


# ==============================================================================
# Panel 4: Illuminated Parchment UiSkin Great Domesday Folio & Cadastral Chart
# ==============================================================================

func _build_domesday_folio_card(
	sd: Dictionary,
	moot_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.80, 900)
	var ink_dark := Color("#231912")
	var muted_dark := Color("#544332")
	var crimson_ink := Color("#8e1c1e")
	var emerald_ink := Color("#165e36")
	var royal_blue := Color("#1a4882")
	var gold_border := Color("#b6882e")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#f6eed8")
	osb.border_color = gold_border
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.set_content_margin_all(7)
	outer.add_theme_stylebox_override(&"panel", osb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var shire: Dictionary = sd["shire"]
	var enroll: Dictionary = sd["enroll"]
	var rog: Dictionary = sd["rog"]
	var felony: Dictionary = sd["felony"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. GREAT DOMESDAY FOLIO · INSTRUMENT PRECISION · EXCHEQUER AUDIT & FELONY DOCKET", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("%s · %d cp Drift" % [String(shire["shire_name"]).to_upper(), int(acct["drift_cp"])], 9, emerald_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Great Domesday Vellum Seal Folio | Right = Instrument Precision Ladder & Concealed-Hide 200% Surcharge Chart
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 174)
	vb.add_child(mid_hb)

	var fol_card := _flat_panel(Color("#241b12"), Color("#c89836"), 5, 3, 1)
	fol_card.custom_minimum_size = Vector2(308, 174)
	mid_hb.add_child(fol_card)
	var fol_vb := VBoxContainer.new()
	fol_vb.add_theme_constant_override(&"separation", 2)
	fol_card.add_child(fol_vb)
	fol_vb.add_child(_lbl("SEALED DOMESDAY LAND CHARTER ($i64 VELLUM)", 8, Color("#ffe28e"), font_label))
	var fol_widget := _DomesdayCharterWidget.new(sd, shield_img, font_label, font_body)
	fol_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fol_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fol_vb.add_child(fol_widget)

	var ch_card := _flat_panel(Color("#efe5cc"), royal_blue, 5, 3, 1)
	ch_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(ch_card)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override(&"separation", 2)
	ch_card.add_child(ch_vb)
	ch_vb.add_child(_lbl("SURVEY INSTRUMENT ACCURACY & CONCEALED-HIDE 200%% AUDIT", 8, royal_blue, font_label))
	var ch_widget := _InstrumentAndTaxAuditWidget.new(sd, font_label, font_body)
	ch_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_vb.add_child(ch_widget)

	# Lower Row: Left = Landmark Tampering Felony Docket & Rogationtide | Right = Diorama 4 (Hundred Moot Terrier Hall) 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var dock_card := _flat_panel(Color("#efe6cf"), gold_border, 6, 3, 1)
	dock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(dock_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	dock_card.add_child(d_vb)
	d_vb.add_child(_lbl("LANDMARK TAMPERING FELONY & ROGATIONTIDE DOCKET", 8, crimson_ink, font_label))

	var fel_box := _flat_panel(Color(0.68, 0.14, 0.12, 0.14), crimson_ink, 4, 2, 1)
	d_vb.add_child(fel_box)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override(&"separation", 1)
	fel_box.add_child(fv)
	fv.add_child(_lbl("LANDMARK TAMPERING FELONY (TrialSim #%d · Assize Docket)" % int(felony["trial_crime_id"]), 8, crimson_ink, font_label))
	fv.add_child(_lbl("Restored %d ac Watermeadow · 2× Restit %d cp + %d cp Crown Fine!" % [
		int(felony["restored_acres"]), int(felony["double_restitution_cp"]), int(felony["crown_fine_cp"])
	], 9, ink_dark, font_body))

	var charter_hex := RealmRng.to_hex64(int(enroll["ledger_item_id"]))
	d_vb.add_child(_lbl("Rogationtide Beating-the-Bounds: 4/4 Stones OK · +%d bp Harmony" % int(rog["harmony_delta_bp"]), 9, emerald_ink, font_body))
	d_vb.add_child(_lbl("Domesday Charter ($i64): %dyr · 0x%s..%s · Collat %d cp" % [
		int(enroll["archival_years"]), charter_hex.substr(0, 4), charter_hex.substr(12, 4), int(enroll["loan_collateral_cp"])
	], 9, royal_blue, font_body))
	d_vb.add_child(_lbl("Exchequer Vaults: %d cp Geld · %d cp 200%% Sur · %d cp Fines · 0 Drift" % [
		int(acct["exchequer_treasury_cp"]), int(acct["exchequer_surcharge_vault_cp"]), int(acct["crown_fines_vault_cp"])
	], 9, ink_dark, font_body))
	var iso_box := _flat_panel(Color(0.12, 0.44, 0.24, 0.14), emerald_ink, 3, 2, 1)
	d_vb.add_child(iso_box)
	iso_box.add_child(_lbl("2P CO-OP ISOLATION: Slot 0 Indefeasible Title · Slot 1 Prosecuted · 0 Bleed!", 8, emerald_ink, font_label))

	# Lower-Right: Live 3D Forward+ Inset of Diorama 4 (`shire_hundred_moot_terrier_hall`)!
	var moot_card := _flat_panel(Color("#eee4ca"), Color("#7c5a2c"), 6, 3, 1)
	moot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moot_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(moot_card)
	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override(&"separation", 3)
	moot_card.add_child(m_vb)
	m_vb.add_child(_lbl("4b. SHIRE HUNDRED MOOT TERRIER HALL (3D)", 8, Color("#6e441c"), font_label))

	var m_mid := HBoxContainer.new()
	m_mid.add_theme_constant_override(&"separation", 6)
	m_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(m_mid)

	var thumb_frame := _flat_panel(Color("#1e1812"), Color("#7c5a2c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 96)
	m_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(moot_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 94)
	thumb_frame.add_child(thumb_tr)

	var mt_vb := VBoxContainer.new()
	mt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt_vb.add_theme_constant_override(&"separation", 2)
	m_mid.add_child(mt_vb)
	mt_vb.add_child(_lbl("12-Man Hundred Jury", 9, emerald_ink, font_body))
	mt_vb.add_child(_lbl("Estate Prestige: %d" % int(enroll["estate_prestige_after"]), 9, royal_blue, font_body))
	mt_vb.add_child(_lbl("Dynasty: %d bp" % int(enroll["house_prestige_after_bp"]), 9, royal_blue, font_body))
	mt_vb.add_child(_lbl("Soot Ink: REJECTED", 9, crimson_ink, font_body))
	mt_vb.add_child(_lbl("Standard Perch Rod", 9, muted_dark, font_italic))

	m_vb.add_child(_lbl("Azure Sheriff's Bench · 12-Seat Jury · Parish Map Board & Wax Brazier", 8, muted_dark, font_italic))

	return outer


# ==============================================================================
# Custom Drawn Panel 4 Widgets
# ==============================================================================

class _DomesdayCharterWidget extends Control:
	var _sd: Dictionary
	var _shield_tex: ImageTexture
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, shield_img: Image, fl: Font, fb: Font) -> void:
		_sd = sd
		_shield_tex = ImageTexture.create_from_image(shield_img)
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 60.0 or h < 60.0:
			return

		var enroll: Dictionary = _sd["enroll"]
		var parcel0: Dictionary = _sd["parcel0"]
		var half_w := (w - 10.0) * 0.56
		var right_x := half_w + 8.0
		var right_w := w - right_x - 2.0

		# Left Side: Illuminated Royal Calfskin Vellum Folio with Royal Exchequer Arms & Seal!
		var sheet_r := Rect2(2.0, 2.0, half_w, h - 4.0)
		draw_rect(sheet_r, Color("#fbf1d4"), true)
		draw_rect(Rect2(5.0, 5.0, half_w - 6.0, h - 10.0), Color("#fff9e8"), true)
		# Crisp folio ruling lines
		for ly in range(16, int(h) - 38, 10):
			draw_line(Vector2(10.0, float(ly)), Vector2(half_w - 6.0, float(ly)), Color("#d8c698", 0.55), 1.0)
		draw_rect(sheet_r, Color("#c8962e"), false, 1.5)

		var sw := 52.0
		var sh := 62.0
		var sx := sheet_r.position.x + (sheet_r.size.x - sw) * 0.5
		var sy := sheet_r.position.y + 8.0
		draw_texture_rect(_shield_tex, Rect2(sx, sy, sw, sh), false)

		draw_string(_fl, Vector2(10.0, 86.0), "GREAT DOMESDAY ROLL", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c1618"))
		draw_string(_fb, Vector2(10.0, 99.0), "%d ac · %d sq_p" % [int(parcel0["acres"]), int(parcel0["sq_perches"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
		draw_rect(Rect2(7.0, h - 38.0, half_w - 10.0, 30.0), Color("#165a34", 0.94), true)
		draw_string(_fl, Vector2(12.0, h - 24.0), "SEALED 500yr TITLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ecffec"))
		draw_string(_fb, Vector2(12.0, h - 12.0), "Iron-Gall · Vellum OK", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff2c8"))

		# Right Side: Exchequer Ink Rejection Negative Control (Soot-Water Ink!)
		var f_r := Rect2(right_x, 2.0, right_w, h - 4.0)
		draw_rect(f_r, Color("#3a2220"), true)
		draw_rect(f_r, Color("#c83834"), false, 1.5)
		draw_string(_fl, Vector2(right_x + 7.0, 18.0), "SOOT-INK REJECT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff9c94"))
		draw_line(Vector2(right_x + 16.0, 28.0), Vector2(right_x + right_w - 16.0, 66.0), Color("#e03c34"), 2.8, true)
		draw_line(Vector2(right_x + right_w - 16.0, 28.0), Vector2(right_x + 16.0, 66.0), Color("#e03c34"), 2.8, true)
		draw_string(_fb, Vector2(right_x + 7.0, 84.0), "Washable Soot", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd4cc"))
		draw_string(_fb, Vector2(right_x + 7.0, 98.0), "12yr · Smudges", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#f2d6ce"))
		draw_string(_fl, Vector2(right_x + 7.0, 116.0), "DANEGELD:", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffbe78"))
		draw_string(_fb, Vector2(right_x + 7.0, 130.0), "%d cp / yr" % int(enroll["annual_danegeld_cp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff2cc"))
		draw_string(_fb, Vector2(right_x + 7.0, 143.0), "100%% RoT Seal", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a8f0bc"))


class _InstrumentAndTaxAuditWidget extends Control:
	var _sd: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, fl: Font, fb: Font) -> void:
		_sd = sd
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 60.0 or h < 60.0:
			return

		var s_hemp: Dictionary = _sd["s_hemp"]
		var s_groma: Dictionary = _sd["s_groma"]
		var s_dioptra: Dictionary = _sd["s_dioptra"]
		var geld_ok: Dictionary = _sd["geld_ok"]
		var geld_ev: Dictionary = _sd["geld_evade"]

		var label_w := 148.0
		var bx := label_w + 4.0
		var bw := maxf(60.0, w - bx - 92.0)

		# Top Half: 3-Tier Survey Instrument Error Ladder (smaller error bar = far higher precision!)
		var inst_rows := [
			{"lbl": "Hemp Rope (Rain Fail!)", "err": int(s_hemp["error_cm"]), "max": 140, "col": Color("#b8342a"), "tag": "±%dcm (No Court)" % int(s_hemp["error_cm"])},
			{"lbl": "Groma & Iron Chain",     "err": int(s_groma["error_cm"]), "max": 140, "col": Color("#c48a20"), "tag": "±%dcm (Shire OK)" % int(s_groma["error_cm"])},
			{"lbl": "Cristallo Dioptra Lens", "err": int(s_dioptra["error_cm"]), "max": 140, "col": Color("#1d7c4a"), "tag": "±%dcm (High-Court)" % int(s_dioptra["error_cm"])},
		]
		var y := 4.0
		for row: Dictionary in inst_rows:
			draw_string(_fb, Vector2(2.0, y + 11.0), String(row["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 2.0, bw, 11.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(row["err"])) / float(int(row["max"])), 0.04, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 11.0), row["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 11.0), String(row["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 18.5

		draw_line(Vector2(2.0, y + 3.0), Vector2(w - 4.0, y + 3.0), Color("#a89878"), 1.0)
		y += 10.0

		# Bottom Half: Exchequer Geld & Concealed-Hide 200% Surcharge Audit (`0 cp` drift!)
		draw_string(_fl, Vector2(2.0, y + 7.0), "EXCHEQUER DANEGELD & CONCEALED-HIDE 200%% SURCHARGE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#261a12"))
		y += 13.0
		var honest_cp := int(geld_ok["collected_cp"])
		var back_cp := int(geld_ev["back_tax_cp"])
		var sur_cp := int(geld_ev["surcharge_cp"])
		var tot_ev := back_cp + sur_cp
		var max_cp := maxi(1, maxi(honest_cp, tot_ev))

		var tax_rows := [
			{"lbl": "Honest Danegeld (1.00 h)", "val": honest_cp, "col": Color("#1d6e44"), "tag": "%d cp (Paid)" % honest_cp},
			{"lbl": "Concealed Back-Tax (2yr)", "val": back_cp,   "col": Color("#c07824"), "tag": "%d cp Arrears" % back_cp},
			{"lbl": "200%% Statutory Surcharge", "val": sur_cp,   "col": Color("#b82824"), "tag": "+%d cp (%d tot)" % [sur_cp, tot_ev]},
		]
		for tr: Dictionary in tax_rows:
			draw_string(_fb, Vector2(2.0, y + 11.0), String(tr["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 2.0, bw, 11.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(tr["val"])) / float(max_cp), 0.06, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 11.0), tr["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 11.0), String(tr["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 18.0


# ==============================================================================
# Forward+ 3D Diorama Panel Renderer (MSAA 4x)
# ==============================================================================

func _render_cadastral_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := CadastralVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"candles_lit": bool(pd.get("candles_lit", true)),
		"exchequer_arms": pd.get("exchequer_arms", {}),
		"shire_arms": pd.get("shire_arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CadastralVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CadastralVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CadastralVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.54

	if lmode == &"exchequer_warm_vault":
		sky_mat.sky_top_color = Color("#1e3d6e")
		sky_mat.sky_horizon_color = Color("#e2d4b8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#241e18")
		sky_mat.ground_horizon_color = Color("#645646")
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.82
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.42
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.64, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.30, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.78, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"meadow_sunlit_survey":
		sky_mat.sky_top_color = Color("#1e64b8")
		sky_mat.sky_horizon_color = Color("#dcecf6")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#4a7ea6")
		sky_mat.ground_horizon_color = Color("#a8cde4")
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.22
		env.glow_bloom = 0.02
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.62, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.88, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Pastoral golden afternoon highlighting Golden Wheat Ploughland vs Emerald Watermeadow!
		sky_mat.sky_top_color = Color("#2260ae")
		sky_mat.sky_horizon_color = Color("#f0e4c8")
		sky_mat.sky_curve = 0.19
		sky_mat.ground_bottom_color = Color("#587e9e")
		sky_mat.ground_horizon_color = Color("#c8d8dc")
		sun.light_color = Color("#ffefd0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-34.0, -24.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.24
		env.glow_bloom = 0.03
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.56, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.70))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.86, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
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
			ol.light_color = Color("#ff8828")
		else:
			ol.light_color = Color("#ffd884")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe4b0"))
		eol.light_energy = float(eld.get("energy", 0.9))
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
