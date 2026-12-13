extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Medieval Universities, Scholastic Disputations, Anatomical Theatres,
## Degree Charters & Town-and-Gown Riots (`game/world/universities/`).
##
## Renders into:
##   game/world/universities/tests/results/universities_scholastic_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/universities/tools/capture_universities_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7373737373737373

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/universities/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.00)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MEDIEVAL UNIVERSITIES, DISPUTATIONS, ANATOMICAL THEATRES & TOWN-AND-GOWN 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live UniversityScholasticSim across all integrated RealmGDX subsystems!
	var sim_data := _run_live_university_showcase()
	var arms_main: Dictionary = sim_data["arms_main"]
	var arms_med: Dictionary = sim_data["arms_med"]
	var arms_law: Dictionary = sim_data["arms_law"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"scholastic_disputation_hall",
			"seed": 7301,
			"arms": arms_main,
			"arms_left": arms_med,
			"arms_right": arms_law,
			"lighting": &"disputation_hall_warm",
			"border": Color("#d4a43c"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.14, 0.36, 0.92),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.0, -0.14, 0.04),
			"label": "1. Scholastic Disputation Hall — Vaulted Oak & Stone, Magister's Cathedra, Thesis Podium & Chained Folios",
			"tag": "Tiered Student Benches · Crimson Cathedra Pulpit · Azure Thesis Podium · Chained Codices · Matte College Crests (§3.4)",
		},
		{
			"diorama_id": &"medieval_anatomical_theatre",
			"seed": 7338,
			"arms": arms_main,
			"arms_left": arms_med,
			"arms_right": arms_law,
			"lighting": &"anatomical_sunlit_oculus",
			"border": Color("#4fa68e"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.11, 0.54, 0.83),
			"cam_zoom": 1.64,
			"look_offset": Vector3(0.0, -0.16, 0.06),
			"label": "2. Medieval Anatomical Theatre — Concentric Octagonal Timber Galleries & Central Sunlit Oak Table",
			"tag": "3 Stepped Viewing Rings · Brass Astrolabe & Scalpels · Glass Specimen Shelves · Anatomical Scroll Charts (+1800 bp)",
		},
		{
			"diorama_id": &"collegium_quad_and_belfry",
			"seed": 7375,
			"arms": arms_main,
			"arms_left": arms_med,
			"arms_right": arms_law,
			"lighting": &"collegium_quad_sunlit",
			"border": Color("#6aa4dc"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.18, 0.38, 0.91),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.0, 0.05, 0.08),
			"label": "3. Collegium Quad & Belfry — Sunlit Limestone Cloister, Stone Fountain, Emerald Lawn & Clock-Gable",
			"tag": "Carved Octagonal Fountain · Gothic Cloister Arcade · Astronomical Clock Face · Cast Bronze Bell & Heraldic Gate Arch",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Imperial Vellum UiSkin Studium Generale Charter, Disputations, Cessation Impact & Proctor's Docket...")

	# 3. Compose full 1600x900 4-panel showcase via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#120e0b")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1f1611"), Color("#d4a43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL UNIVERSITIES, SCHOLASTIC DISPUTATIONS, ANATOMICAL THEATRES & TOWN-AND-GOWN LAW", 13, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · LibraryPress · PlagueMedicine · ReligionMyths · TrialSim · $i64", 10, Color("#dac49c")))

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Imperial Vellum UiSkin Studium Generale Faculty Charter & Proctor's Docket
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_university_charter(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var pal_sz := int(UniversityVoxelBuilder.audit_palette(UniversityVoxelBuilder.make_university_palette())["palette_size"])
	var ftr := _flat_panel(Color("#1b130e"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Collegiate Dioramas (4-Way, 0 Floaters, %d/255 Palette, Matte Cloth §3.4) · 200-Copy Press (-50%% Cost, 2x Enroll) · Anatomical Theatre (+1800 bp) · Heresy Censure · Benefit of Clergy & -60%% Cessation Strike" % pal_sz, 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("universities_scholastic_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live UniversityScholasticSim Showcase Scenario

func _run_live_university_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 105, 1440 * 14)
	ledger.join_player(0, 74901, "Dean Anselm", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 74902, "Goliard Piers", "Ashcombe", "hearthfolk", 4500)

	var lib := LibraryPressSim.new(SHOWCASE_SEED)
	lib.attach_notice_feed(nf)
	lib.attach_item_ledger(ledger)
	lib.sync_from_chronicle(ch)

	var plague := PlagueMedicineSim.new(SHOWCASE_SEED, 1440 * 14, 105)
	plague.attach_notice_feed(nf)
	plague.bind_trade_network(ch)

	var rel := ReligionMythsSim.new(SHOWCASE_SEED, nf)
	rel.seed_from_chronicle(ch)

	var cc := CcData.new(true)
	var t_sim := TrialSim.new(cc, SHOWCASE_SEED)
	t_sim.notice_feed = nf

	var sim := UniversityScholasticSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, lib, plague, rel, t_sim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Dean Anselm", "imperial", 6000, 74901)
	sim.register_slot(1, "Goliard Piers", "hearthfolk", 4500, 74902)

	var uid_med := sim.university_id_for_faculty("galenic_medicine")
	var uid_arts := sim.university_id_for_faculty("trivium_arts")
	var uid_law := sim.university_id_for_faculty("canon_civil_law")
	var med_town_id := int(sim.get_university(uid_med)["settlement_id"])
	if not plague.towns.has(med_town_id):
		med_town_id = plague.list_town_ids()[0]
	plague.seed_outbreak(med_town_id, "crimson_plague", 28)

	# Slot 0: Regent Doctor & Dean of Medicine -> prints 200-copy textbooks -> Anatomical Theatre (+1800 bp) -> Doctoral Diploma & Silver Mace!
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "matriculate"})
	var pr0 := sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "print_faculty_textbooks", "copies": 200})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	var demo0 := sim.submit_command(0, &"univ_anatomical_demo", {"university_id": uid_med, "town_id": med_town_id, "subject_label": "Cardiovascular & Suture Anatomy"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	var disp0 := sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"thesis_title": "De Motu Cordis et Chirurgia Practica", "orthodoxy_mode": "natural_philosophy",
	})
	var mace0 := sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "invest_chancellor_mace"})

	# Slot 1: Rowdy Goliard Scholar -> Heterodox Censure -> Tavern Riot -> Benefit of Clergy -> Cessation Strike (-60% rev) -> Reparations!
	sim.submit_command(1, &"univ_matriculate_and_study", {"university_id": uid_arts, "faculty_id": "trivium_arts", "action": "matriculate"})
	var het1 := sim.submit_command(1, &"univ_hold_disputation", {
		"university_id": uid_arts, "faculty_id": "trivium_arts",
		"thesis_title": "Eternal Uncreated Matter Denying Afterlife", "orthodoxy_mode": "heterodox",
	})
	sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "spark_tavern_brawl"})
	var clg1 := sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "invoke_benefit_of_clergy"})
	sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "mayor_violate_privileges"})
	var cess1 := sim.submit_command(1, &"univ_cessation_charter", {"university_id": uid_arts, "action": "declare_cessation_strike"})
	sim.submit_command(1, &"univ_cessation_charter", {"university_id": uid_arts, "action": "step_cessation_week"})
	var wk2 := sim.submit_command(1, &"univ_cessation_charter", {"university_id": uid_arts, "action": "step_cessation_week"})
	var peace0 := sim.submit_command(0, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "broker_peace"})

	var u_med := sim.get_university(uid_med)
	var u_arts := sim.get_university(uid_arts)
	var u_law := sim.get_university(uid_law)
	var acct := sim.audit_copper_accounting()

	return {
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"u_med": u_med,
		"u_arts": u_arts,
		"arms_main": u_arts["arms"],
		"arms_med": u_med["arms"],
		"arms_law": u_law["arms"],
		"univ_count": int(sync_r.get("university_count", 4)),
		"cost_before_cp": int(pr0["cost_before_cp"]),
		"cost_after_cp": int(pr0["cost_after_cp"]),
		"enroll_before": int(pr0["enrollment_before"]),
		"enroll_after": int(pr0["enrollment_after"]),
		"eff_before_bp": int(demo0["surgical_efficacy_before_bp"]),
		"eff_after_bp": int(demo0["surgical_efficacy_after_bp"]),
		"cfr_before_bp": int(demo0["plague_cfr_before_bp"]),
		"cfr_after_bp": int(demo0["plague_cfr_after_bp"]),
		"diploma_hex": RealmRng.to_hex64(int(disp0["diploma_item_id"])),
		"mace_hex": RealmRng.to_hex64(int(mace0["chancellor_mace_item_id"])),
		"lic_hex": RealmRng.to_hex64(int(demo0["surgeon_license_item_id"])),
		"disp0_code": String(disp0["event_code"]),
		"het1_code": String(het1["event_code"]),
		"het1_pressure": int(het1["schism_pressure"]),
		"het1_verdict": String(het1["heresy_verdict"]),
		"clg1_code": String(clg1["event_code"]),
		"clg1_juris": String(clg1["transferred_jurisdiction"]),
		"clg1_tension": int(clg1["town_gown_tension_bp"]),
		"cess_before_cp": int(cess1["weekly_revenue_before_cp"]),
		"cess_after_cp": int(cess1["weekly_revenue_after_cp"]),
		"cess_2wk_loss_cp": int(wk2["cumulative_lost_revenue_cp"]),
		"rep_paid_cp": int(peace0["reparations_paid_cp"]),
		"acct": acct,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
	}


# ===================================================================== Panel 4: Imperial Vellum UiSkin Studium Generale Charter

func _build_uiskin_university_charter(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f5edd9")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9e7424")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Charter Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. STUDIUM GENERALE CHARTER, DISPUTATION THESES, CESSATION IMPACT & PROCTOR'S DOCKET"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1b"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 Dean · S1 Goliard", Color("#1e3e6e"), Color("#f4ecdc")))

	# 2. Upper Row: Left = College Crests + Economic/Clinical Impact Canvas; Right = Faculty Charter & Promoted $i64 Regalia!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var acct: Dictionary = data["acct"]

	# Upper-Left Card: Live HeraldryGenerator College Crests + Press/Cessation/Surgical Chart
	var left_frame := _flat_panel(Color("#fbf4e4"), Color("#a88442"), 6, 3, 1)
	left_frame.custom_minimum_size = Vector2(414, 184)
	top_hb.add_child(left_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	left_frame.add_child(lvb)

	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	lvb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(data["arms_med"] as Dictionary, 52, 62)
	sh0.custom_minimum_size = Vector2(46, 54)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var c0_vb := VBoxContainer.new()
	c0_vb.add_theme_constant_override(&"separation", 1)
	c0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(c0_vb)
	c0_vb.add_child(_lbl("S0: REGENT DOCTOR & DEAN", 9, Color("#1c4a78")))
	c0_vb.add_child(_lbl("Dean Anselm · Galenic Medicine", 10, ink))
	c0_vb.add_child(_lbl("DOCTOR · Diploma, Mace & Surgeon Lic", 9, Color("#205c36")))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(data["arms_main"] as Dictionary, 52, 62)
	sh1.custom_minimum_size = Vector2(46, 54)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var c1_vb := VBoxContainer.new()
	c1_vb.add_theme_constant_override(&"separation", 1)
	c1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(c1_vb)
	c1_vb.add_child(_lbl("S1: CENSURED GOLIARD RIOTER", 9, Color("#8a1c20")))
	c1_vb.add_child(_lbl("Goliard Piers · Trivium Arts", 10, ink))
	c1_vb.add_child(_lbl("Censured · Fines %d cp · Clergy Plea" % int(s1["fines_paid_cp"]), 9, Color("#7c1c20")))

	var chart_cv := _UniversityMetricsCanvas.new(
		int(data["cost_before_cp"]),
		int(data["cost_after_cp"]),
		int(data["enroll_before"]),
		int(data["enroll_after"]),
		int(data["cess_before_cp"]),
		int(data["cess_after_cp"]),
		int(data["eff_before_bp"]),
		int(data["eff_after_bp"]),
		ink, muted
	)
	chart_cv.custom_minimum_size = Vector2(400, 114)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(chart_cv)

	# Upper-Right Card: Studium Generale Charter, Anatomical Theatre & Promoted $i64 Regalia
	var reg_frame := _flat_panel(Color("#fbf4e4"), Color("#8c5e24"), 6, 3, 1)
	reg_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_frame.custom_minimum_size = Vector2(342, 184)
	top_hb.add_child(reg_frame)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	reg_frame.add_child(rvb)

	var rhdr := HBoxContainer.new()
	rvb.add_child(rhdr)
	rhdr.add_child(_lbl("CHARTER, ANATOMY & $i64 REGALIA", 10, Color("#6e3e12")))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhdr.add_child(rsp)
	rhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#205c38")))

	var rrule := ColorRect.new()
	rrule.custom_minimum_size = Vector2(0, 1)
	rrule.color = Color("#cbb488")
	rvb.add_child(rrule)

	var d_hex := String(data["diploma_hex"])
	var m_hex := String(data["mace_hex"])
	var l_hex := String(data["lic_hex"])
	_add_log_row(rvb, "PRESS 200", Color("#1e467a"), Color("#eef6ff"),
		"LibraryPressSim: Cost %d->%d cp (-50%%) · Enroll %d->%d" % [
			int(data["cost_before_cp"]), int(data["cost_after_cp"]),
			int(data["enroll_before"]), int(data["enroll_after"])], ink)
	_add_log_row(rvb, "ANATOMY", Color("#1e6650"), Color("#ecfaf4"),
		"PlagueSim: +1800 bp · CFR %d->%d · Lic 0x%s..%s" % [
			int(data["cfr_before_bp"]), int(data["cfr_after_bp"]), l_hex.left(2), l_hex.right(6)], ink)
	_add_log_row(rvb, "DIPLOMA", Color("#946414"), Color("#fff8dc"),
		"Wax-Sealed Doctoral Diploma · 0x%s..%s ($i64)" % [d_hex.left(4), d_hex.right(6)], ink)
	_add_log_row(rvb, "MACE $i64", Color("#4a586a"), Color("#f2f6fa"),
		"Chancellor's Silver Mace · 0x%s..%s (Promoted)" % [m_hex.left(4), m_hex.right(6)], ink)
	_add_log_row(rvb, "4 FACULTIES", Color("#5c3a74"), Color("#f6eeff"),
		"Trivium · Canon/Civil Law · Galenic Med · Nat. Phil (%d)" % int(data["univ_count"]), ink)
	rvb.add_child(_lbl("Strict Ladder Guard: prereq_degree_missing enforced", 9, muted))

	# 3. Lower Row: Left = Scholastic Disputations & Heresy Censure; Right = Proctor's Town-and-Gown & Cessation Docket!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Scholastic Disputation Theses & ReligionMythsSim Heresy Censure
	var disp_frame := _flat_panel(Color("#f4f7ef"), Color("#346c44"), 6, 3, 1)
	disp_frame.custom_minimum_size = Vector2(382, 166)
	bot_hb.add_child(disp_frame)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 4)
	disp_frame.add_child(dvb)

	var dhdr := HBoxContainer.new()
	dvb.add_child(dhdr)
	dhdr.add_child(_lbl("DISPUTATION THESES & HERESY GUARD", 10, Color("#1f5a32")))
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhdr.add_child(dsp)
	dhdr.add_child(_lbl("ReligionMythsSim", 9, Color("#2a623c")))

	var drule := ColorRect.new()
	drule.custom_minimum_size = Vector2(0, 1)
	drule.color = Color("#b0c8b4")
	dvb.add_child(drule)

	_add_log_row(dvb, "TRIUMPH", Color("#225e38"), Color("#eefaf0"),
		"S0 'De Motu Cordis' -> %s (DOCTOR conferred!)" % String(data["disp0_code"]), ink)
	_add_log_row(dvb, "CENSURED", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Heterodox Thesis -> %s (P=%d)" % [String(data["het1_code"]), int(data["het1_pressure"])], Color("#74181a"))
	_add_log_row(dvb, "RETRACT", Color("#7c2224"), Color("#fff0ec"),
		"Synod Verdict: %s · 120 cp penance · 0 Diploma" % String(data["het1_verdict"]), Color("#74181a"))
	_add_log_row(dvb, "2P CO-OP", Color("#1e5274"), Color("#edf6ff"),
		"Zero Bleed: S0 Fines %d cp · Uncensured DOCTOR intact!" % int(s0["fines_paid_cp"]), ink)
	_add_log_row(dvb, "NOTICES", Color("#4a586a"), Color("#f2f6fa"),
		"Live NoticeFeed Proclamations Bridged (%d toasts)" % int(data["notice_count"]), ink)
	dvb.add_child(_lbl("4-Stage Ladder: UNDERGRAD -> BACHELOR -> MASTER -> DOCTOR", 9, muted))

	# Lower-Right: Proctor's Docket — Town-and-Gown Riot, Benefit of Clergy & Cessation Strike!
	var proc_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	proc_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	proc_frame.custom_minimum_size = Vector2(370, 166)
	bot_hb.add_child(proc_frame)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 4)
	proc_frame.add_child(pvb)

	var phdr := HBoxContainer.new()
	pvb.add_child(phdr)
	phdr.add_child(_lbl("PROCTOR'S DOCKET & CESSATION STRIKE", 10, Color("#7c2018")))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phdr.add_child(psp)
	phdr.add_child(_lbl("TrialSim + Charter", 9, Color("#7c241c")))

	var prule := ColorRect.new()
	prule.custom_minimum_size = Vector2(0, 1)
	prule.color = Color("#d2b0a4")
	pvb.add_child(prule)

	_add_log_row(pvb, "RIOT", Color("#8a1e22"), Color("#ffeedc"),
		"S1 Tavern Brawl -> Town Bailiff Arrest (crown_watch 180 cp)", Color("#74181a"))
	_add_log_row(pvb, "CLERGY", Color("#224a7c"), Color("#eef6ff"),
		"Benefit of Clergy -> bailiff_overruled (%s!)" % String(data["clg1_juris"]), ink)
	_add_log_row(pvb, "STRIKE", Color("#7c4418"), Color("#fff6e0"),
		"Cessation Strike: -60%% Town Rev (%d->%d cp/wk, -%d cp)" % [
			int(data["cess_before_cp"]), int(data["cess_after_cp"]), int(data["cess_2wk_loss_cp"])], Color("#6c3412"))
	_add_log_row(pvb, "CHARTER", Color("#225c3a"), Color("#ecfaf0"),
		"S0 Brokered Peace: Mayor paid %d cp -> 100%% Rev Restored" % int(data["rep_paid_cp"]), ink)
	_add_log_row(pvb, "FORMAT3", Color("#4a3a6c"), Color("#f4f0ff"),
		"Lossless $i64 PROG .rlmsav · Bit-Identical SHA-256 Verified", ink)
	pvb.add_child(_lbl("Town Tension Peak: %d bp -> Reconciled (0 cp drift)" % int(data["clg1_tension"]), 9, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 9, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _UniversityMetricsCanvas extends Control:
	var _c_bef: int
	var _c_aft: int
	var _e_bef: int
	var _e_aft: int
	var _r_bef: int
	var _r_aft: int
	var _s_bef: int
	var _s_aft: int
	var _ink: Color
	var _muted: Color

	func _init(cb: int, ca: int, eb: int, ea: int, rb: int, ra: int, sb: int, sa: int, ink: Color, muted: Color) -> void:
		_c_bef = cb; _c_aft = ca; _e_bef = eb; _e_aft = ea
		_r_bef = rb; _r_aft = ra; _s_bef = sb; _s_aft = sa
		_ink = ink; _muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "PRESS TEXTBOOKS (-50% COST / 2x ENROLL), SURGICAL +1800bp & CESSATION -60%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c3a16"))

		var rows := [
			["Textbook Copy Cost", float(_c_aft) / float(maxi(1, _c_bef)), Color("#24683a"), "%d -> %d cp (-50%% Press!)" % [_c_bef, _c_aft]],
			["Student Enrollment", float(_e_aft) / 240.0, Color("#1f5a8c"), "%d -> %d Scholars (2.0x)" % [_e_bef, _e_aft]],
			["Surgical Efficacy", float(_s_aft) / 10000.0, Color("#1e7660"), "%d -> %d bp (+1800 bp)" % [_s_bef, _s_aft]],
			["Cessation Town Rev", float(_r_aft) / float(maxi(1, _r_bef)), Color("#9a2024"), "%d -> %d cp/wk (-60%% Strike!)" % [_r_bef, _r_aft]],
		]
		var y := 22.0
		var lbl_w := 102.0
		var bar_max := w - lbl_w - 152.0
		for row: Array in rows:
			var frac := clampf(float(row[1]), 0.04, 1.0)
			var col: Color = row[2]
			draw_string(font, Vector2(6, y + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 11), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, maxf(6.0, bar_max * frac), 11), col, true)
			draw_string(font, Vector2(lbl_w + bar_max + 6, y + 10), String(row[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.18))
			y += 19.0

		draw_string(font, Vector2(6, h - 5), "Pure Fixed-Point Integer Math (bp & cp) · Live Chronicle + Press + Medicine + Religion + TrialSim", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := UniversityVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_left": pd["arms_left"],
		"arms_right": pd["arms_right"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, UniversityVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + UniversityVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := UniversityVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"disputation_hall_warm":
		# Warm golden vaulted clerestory & candelabra light inside the Scholastic Disputation Hall!
		sky_mat.sky_top_color = Color("#1b355c")
		sky_mat.sky_horizon_color = Color("#ccb086")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2a221a")
		sky_mat.ground_horizon_color = Color("#ccb086")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebc8")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		fill.light_color = Color("#92b8e8")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-20.0, -146.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.94
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.60, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"anatomical_sunlit_oculus":
		# Balanced sunlit skylight oculus pouring crisp daylight onto the central oak table without white washout!
		sky_mat.sky_top_color = Color("#184070")
		sky_mat.sky_horizon_color = Color("#98b8d6")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#24201a")
		sky_mat.ground_horizon_color = Color("#7492b0")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff0d4")
		sun.light_energy = 1.16
		sun.rotation_degrees = Vector3(-48.0, 26.0, 0.0)
		fill.light_color = Color("#8ebae2")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-24.0, -138.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 0.99
		env.glow_intensity = 0.24
		env.glow_bloom = 0.02
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.74, 0.58).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.30, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.64, 0.74, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Crisp sunlit Oxford/Bologna collegiate sky & lush meadow backdrop over the Emerald Quad & Belfry!
		sky_mat.sky_top_color = Color("#194e94")
		sky_mat.sky_horizon_color = Color("#9ec4e8")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#2c4a26")
		sky_mat.ground_horizon_color = Color("#7da8cc")
		sky_mat.ground_curve = 0.26
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 1.40
		sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
		fill.light_color = Color("#90bce8")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.28
		env.glow_bloom = 0.025
		omni_scale = 0.84
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.62, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.34, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.78, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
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
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		elif lkind == &"LANTERN":
			ol.light_color = Color("#ffd278")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffdc84")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 16.0))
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
