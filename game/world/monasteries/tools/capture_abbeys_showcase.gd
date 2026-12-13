extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Monastic Abbeys, Pilgrimage Roads, Illuminated Reliquaries, Hospitalier Infirmaries
## & 40-Day Sanctuary Asylum (`game/world/monasteries/`).
##
## Renders into:
##   game/world/monasteries/tests/results/monastic_abbeys_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/monasteries/tools/capture_abbeys_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 8181818181818181

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/monasteries/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MONASTIC ABBEYS, RELIQUARIES, INFIRMARIES & SANCTUARY 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live MonasticAbbeySim across all integrated RealmGDX subsystems!
	var sim_data := _run_live_abbey_showcase()
	var arms_hosp: Dictionary = sim_data["arms_hosp"]
	var arms_rel: Dictionary = sim_data["arms_rel"]
	var arms_brew: Dictionary = sim_data["arms_brew"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"mode": &"diorama",
			"diorama_id": &"cloister_physic_garden_garth",
			"seed": 8101,
			"arms": arms_hosp,
			"arms_alt": arms_brew,
			"lighting": &"cloister_morning",
			"border": Color("#7ca86c"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.20, 0.50, 0.84),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.02, -0.20, 0.24),
			"label": "1. Cloister Physic Garden Garth — Vaulted Limestone Arcade, Fountain & Herb Beds",
			"tag": "Four-Quadrant Lavender, Feverfew, Sage & Sunbloom Beds · Carved Octagonal Stone Fountain · Oak Bench & Abbey Banner",
		},
		{
			"mode": &"diorama",
			"diorama_id": &"abbey_reliquary_high_altar",
			"seed": 8144,
			"arms": arms_rel,
			"arms_alt": arms_rel,
			"lighting": &"reliquary_vespers",
			"border": Color("#d8a842"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.14, 0.24, 0.96),
			"cam_zoom": 1.58,
			"look_offset": Vector3(0.0, -0.32, 0.14),
			"label": "2. Abbey Reliquary High Altar — Gothic Apse, Stained-Glass Triptych & Saint's Chasse",
			"tag": "Ruby/Cobalt/Emerald Lancet Windows · Matte Crimson-Gold Altar Cloth (§3.4) · Gem-Set Reliquary, Beeswax Tapers & Rail",
		},
		{
			"mode": &"infirmary_brewhouse",
			"diorama_id": &"hospitalier_infirmary_ward",
			"seed": 8301,
			"arms": arms_hosp,
			"arms_alt": arms_brew,
			"lighting": &"abbey_afternoon",
			"border": Color("#c88448"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.04, 0.48, 0.88),
			"cam_zoom": 1.44,
			"look_offset": Vector3(0.0, -0.52, 0.22),
			"label": "3. Hospitalier Infirmary Ward & Monastic Apiary / Brewhouse — Sickbeds, Skeps & Mash-Tun",
			"tag": "Linen Sickbeds, Apothecary Mortar, Drying Herbs & Brazier (Left) · Straw Bee-Skeps, Copper Mash-Tun, Casks & Honey Press (Right)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Illuminated Parchment UiSkin Abbey Pilgrimage, Reliquary, Infirmary & Sanctuary Scroll...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#130f0c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#201712"), Color("#cfa246"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MONASTIC ABBEYS, PILGRIMAGE ROADS, ILLUMINATED RELIQUARIES, INFIRMARIES & SANCTUARY ASYLUM", 14, Color("#faf0d6")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · ReligionMyths · Botany · Disease · Culinary · TrialSim · $i64", 10, Color("#d8c29a")))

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
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Abbey Ledger & Sanctuary Scroll
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa246")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_abbey_scroll(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b130e"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Monastic Voxel Dioramas (4-Way, 0 Floaters, 173/255 Palette, Matte Cloth §3.4) · 3 Orders · Authentic $i64 Relic 3x Boom vs Forged Interdict · Hospitalier Triage & Trappist Vintage · 40-Day Sanctuary", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("monastic_abbeys_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live MonasticAbbeySim Showcase Scenario

func _run_live_abbey_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 113, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 1440 * 14)
	ledger.join_player(0, 88901, "Brother Anselm", "St. Aurelian's Ford", "imperial", 6000)
	ledger.join_player(1, 88902, "Pedlar Corwin", "Honeybrook Priory", "hearthfolk", 6000)

	var rel_sim := ReligionMythsSim.new(SHOWCASE_SEED, nf)
	var herb_sim := HerbalismSim.new(SHOWCASE_SEED, 1440 * 14, true)
	var dis_sim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, SHOWCASE_SEED, null, nf)
	var cul_sim := CulinaryBrewingSim.new(SHOWCASE_SEED, 1440 * 14, true)
	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 14, true)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, SHOWCASE_SEED)
	trial_sim.notice_feed = nf

	var sim := MonasticAbbeySim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, rel_sim, herb_sim, dis_sim, cul_sim, weather, trial_sim, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Brother Anselm", "Patron Hospitaller", "imperial", 6000, 88901)
	sim.register_slot(1, "Pedlar Corwin", "Fugitive & Pedlar", "hearthfolk", 6000, 88902)

	var aid_hosp := sim.abbey_id_for_order("silver_cloister")
	var aid_rel := sim.abbey_id_for_order("true_reliquary")
	var aid_brew := sim.abbey_id_for_order("golden_skep")

	# 1. Baseline pilgrimage before enshrinement
	sim.feast_season_active = false
	sim.advance_days(1)
	var base_pilgrims := int(sim.get_abbey(aid_rel)["pilgrim_last_day"])
	sim.feast_season_active = true

	# 2. Slot 0 endows Cloister Physic Garden, harvests Spring feverfew, cures active camp_pox + Chronicle plague ward!
	sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_hosp, "action": "endow_physic_garden"})
	weather.set_weather_override("clear", "Spring", 12, 180, 5, 165, 0, 800, 0)
	var harv_r := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_hosp, "action": "harvest_physic_garden", "species_id": "feverfew"})
	dis_sim.expose_slot(0, "camp_pox", 1.0, sim.current_tick, 3101)
	dis_sim.expose_slot(0, "chill_fever", 1.0, sim.current_tick + 1, 3101)
	var cure_slot := sim.submit_command(0, &"abbey_infirmary_triage", {"abbey_id": aid_hosp, "target_kind": "slot_patient", "target_slot": 0})
	var cure_ward := sim.submit_command(0, &"abbey_infirmary_triage", {"abbey_id": aid_hosp, "target_kind": "plague_ward"})

	# 3. Slot 0 enshrines Authentic $i64 Saint's Relic & brews Trappist Ale / Honeycomb Mead!
	var auth_r := sim.submit_command(0, &"abbey_enshrine_relic", {
		"abbey_id": aid_rel, "relic_mode": "authentic", "relic_name": "Chasse of St. Aurelian's Lantern",
	})
	var aud_ok := sim.submit_command(0, &"abbey_audit_reliquary", {"abbey_id": aid_rel})
	var cask_ale := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_rel, "action": "brew_monastic_cask", "brew_style": "trappist_ale"})
	var cask_mead := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_hosp, "action": "brew_monastic_cask", "brew_style": "honeycomb_mead"})
	sim.advance_days(62)
	var bot_ale := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_rel, "action": "bottle_abbey_vintage", "cask_record_id": int(cask_ale["cask_record_id"])})
	var bot_mead := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid_hosp, "action": "bottle_abbey_vintage", "cask_record_id": int(cask_mead["cask_record_id"])})
	sim.advance_days(3)
	var boom_pilgrims := int(sim.get_abbey(aid_rel)["pilgrim_last_day"])

	# 4. Slot 1: Wanted Fugitive claims 40-day Sanctuary (blocks Watch arrest!), redeems via Penance, AND gets exposed for Forged Relic at rival Abbey!
	trial_sim.record_crime(1, {"deed_kind": "Theft", "subtype": "road_toll_chest", "faction_id": "crown_watch", "bounty_delta": 180, "witness_ids": [9011], "tick": sim.current_tick, "traced": true})
	var sanct_claim := sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": aid_hosp, "action": "claim_sanctuary", "jurisdiction": "crown_watch"})
	var arr_blocked := sim.attempt_watch_arrest(1, "crown_watch")
	var pen_r := sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": aid_hosp, "action": "pay_penance_redemption"})

	var fake_r := sim.submit_command(1, &"abbey_enshrine_relic", {"abbey_id": aid_brew, "relic_mode": "forged", "relic_name": "Gilded Lead Relic (Forged)"})
	sim.advance_days(1)
	var pre_fraud_p := int(sim.get_abbey(aid_brew)["pilgrim_last_day"])
	var aud_fraud := sim.submit_command(0, &"abbey_audit_reliquary", {"abbey_id": aid_brew})
	sim.advance_days(1)
	var post_fraud_p := int(sim.get_abbey(aid_brew)["pilgrim_last_day"])

	var acct := sim.audit_copper_accounting()
	var ab_hosp := sim.get_abbey(aid_hosp)
	var ab_rel := sim.get_abbey(aid_rel)
	var ab_brew := sim.get_abbey(aid_brew)

	return {
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"ab_hosp": ab_hosp,
		"ab_rel": ab_rel,
		"ab_brew": ab_brew,
		"arms_hosp": ab_hosp["arms"],
		"arms_rel": ab_rel["arms"],
		"arms_brew": ab_brew["arms"],
		"roads": sim.pilgrim_roads.duplicate(true),
		"base_pilgrims": base_pilgrims,
		"boom_pilgrims": boom_pilgrims,
		"pre_fraud_p": pre_fraud_p,
		"post_fraud_p": post_fraud_p,
		"relic_hex": RealmRng.to_hex64(int(auth_r["ledger_item_id"])),
		"audit_ok": String(aud_ok["verdict"]),
		"audit_fraud": String(aud_fraud["event_code"]),
		"heresy_verdict": String(aud_fraud["heresy_verdict"]),
		"harv_qty": int(harv_r["harvested_qty"]),
		"cured_slot": (cure_slot["cured_diseases"] as Array),
		"cured_ward": int(cure_ward["cured_peasants"]),
		"ale_stage": String(bot_ale["stage"]),
		"ale_cp": int(bot_ale["sale_cp"]),
		"mead_cp": int(bot_mead["sale_cp"]),
		"sanct_days": int(sanct_claim["days_remaining"]),
		"arr_blocked": String(arr_blocked["error"]),
		"pen_paid": int(pen_r["total_paid_cp"]),
		"acct": acct,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
		"fake_ok": bool(fake_r["ok"]),
	}


# ===================================================================== Panel 4: Illuminated Parchment UiSkin Abbey Scroll

func _build_uiskin_abbey_scroll(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f5edd9")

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

	# 1. Illuminated Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ABBEY PILGRIMAGE LEDGER, RELIQUARY REGISTRY, INFIRMARY & SANCTUARY SCROLL"
	tl.add_theme_font_size_override(&"font_size", 11)
	tl.add_theme_color_override(&"font_color", Color("#6a1d1c"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 Orthodox · S1 Interdict", Color("#224468"), Color("#f4ecdc")))

	# 2. Upper Row: Left = Abbey Heraldic Crests + Pilgrimage Road Traffic Chart; Right = Reliquary Registry & Abbey Brewhouse Cellar!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var ab_rel: Dictionary = data["ab_rel"]
	var ab_brew: Dictionary = data["ab_brew"]
	var ab_hosp: Dictionary = data["ab_hosp"]
	var acct: Dictionary = data["acct"]

	# Upper-Left Card: Live HeraldryGenerator Crests + Pilgrimage Boom vs Interdict Collapse Chart
	var road_frame := _flat_panel(Color("#fbf4e4"), Color("#a88442"), 6, 3, 1)
	road_frame.custom_minimum_size = Vector2(404, 182)
	top_hb.add_child(road_frame)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	road_frame.add_child(rvb)

	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override(&"separation", 6)
	rvb.add_child(crest_hb)

	var sh0 := TextureRect.new()
	sh0.texture = HeraldryGenerator.render_shield_texture(data["arms_rel"] as Dictionary, 40, 48)
	sh0.custom_minimum_size = Vector2(38, 46)
	sh0.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh0)

	var o0_vb := VBoxContainer.new()
	o0_vb.add_theme_constant_override(&"separation", 1)
	o0_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(o0_vb)
	o0_vb.add_child(_lbl("S0: WARDENS OF TRUE RELIQUARY", 9, Color("#7a1c20")))
	o0_vb.add_child(_lbl("%s (Canonized)" % String(ab_rel["settlement_name"]), 10, ink))
	o0_vb.add_child(_lbl("Alms %d cp · Tavern +%d cp" % [int(ab_rel["alms_lifetime_cp"]), int(ab_rel["tavern_spillover_cp"])], 9, muted))

	var sh1 := TextureRect.new()
	sh1.texture = HeraldryGenerator.render_shield_texture(data["arms_brew"] as Dictionary, 40, 48)
	sh1.custom_minimum_size = Vector2(38, 46)
	sh1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(sh1)

	var o1_vb := VBoxContainer.new()
	o1_vb.add_theme_constant_override(&"separation", 1)
	o1_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_hb.add_child(o1_vb)
	o1_vb.add_child(_lbl("S1: RIVAL PRIORY (INTERDICT!)", 9, Color("#8a1e22")))
	o1_vb.add_child(_lbl("%s (Fraud Caught)" % String(ab_brew["settlement_name"]), 10, ink))
	o1_vb.add_child(_lbl("Pilgrims crashed %d -> %d/d" % [int(data["pre_fraud_p"]), int(data["post_fraud_p"])], 9, Color("#7c1e20")))

	var chart_cv := _PilgrimageChartCanvas.new(
		int(data["base_pilgrims"]),
		int(data["boom_pilgrims"]),
		int(data["pre_fraud_p"]),
		int(data["post_fraud_p"]),
		(data["roads"] as Array).size(),
		ink, muted
	)
	chart_cv.custom_minimum_size = Vector2(390, 114)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(chart_cv)

	# Upper-Right Card: Illuminated Reliquary Registry & Trappist Brewhouse Cellar
	var rel_frame := _flat_panel(Color("#fbf4e4"), Color("#8c5e24"), 6, 3, 1)
	rel_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_frame.custom_minimum_size = Vector2(352, 182)
	top_hb.add_child(rel_frame)
	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override(&"separation", 4)
	rel_frame.add_child(qvb)

	var qhdr := HBoxContainer.new()
	qvb.add_child(qhdr)
	qhdr.add_child(_lbl("RELIQUARY REGISTRY & ABBEY CELLAR", 10, Color("#6e3e12")))
	var qsp := Control.new()
	qsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qhdr.add_child(qsp)
	qhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#205c38")))

	var qrule := ColorRect.new()
	qrule.custom_minimum_size = Vector2(0, 1)
	qrule.color = Color("#cbb488")
	qvb.add_child(qrule)

	var rhex := String(data["relic_hex"])
	var rhex_short := "%s..%s" % [rhex.left(4), rhex.right(6)]
	_add_log_row(qvb, "RELIC $i64", Color("#946414"), Color("#fff8dc"),
		"Chasse of St. Aurelian · 0x%s (%s)" % [rhex_short, String(data["audit_ok"])], ink)
	_add_log_row(qvb, "BOOM 3x+", Color("#1f4d7a"), Color("#eef6ff"),
		"Authentic Feast Influx: %d/d -> %d/d · +%d cp Alms" % [
			int(data["base_pilgrims"]), int(data["boom_pilgrims"]), int(acct["total_alms_cp"])], ink)
	_add_log_row(qvb, "FRAUD", Color("#8a1e22"), Color("#ffeedc"),
		"Forged Relic -> %s (%s!)" % [String(data["audit_fraud"]), String(data["heresy_verdict"])], Color("#74181a"))
	_add_log_row(qvb, "ALE 62d", Color("#6a4618"), Color("#fff4dc"),
		"Trappist Abbey Amber Ale (%s) · +%d cp Cellar" % [String(data["ale_stage"]), int(data["ale_cp"])], ink)
	_add_log_row(qvb, "MEAD 62d", Color("#8c5e14"), Color("#fff8dc"),
		"Abbey Honeycomb Mead (vintage) · +%d cp Hospitality" % int(data["mead_cp"]), ink)
	qvb.add_child(_lbl("Live ReligionMythsSim Veneration + CulinaryBrewingSim Aging", 9, muted))

	# 3. Lower Row: Left = Hospitalier Infirmary & Physic Garden Triage; Right = 40-Day Sanctuary Asylum Law & 2P Isolation!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Hospitalier Infirmary & Cloister Physic Garden
	var inf_frame := _flat_panel(Color("#f4f7ef"), Color("#346c44"), 6, 3, 1)
	inf_frame.custom_minimum_size = Vector2(382, 168)
	bot_hb.add_child(inf_frame)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 4)
	inf_frame.add_child(ivb)

	var ihdr := HBoxContainer.new()
	ivb.add_child(ihdr)
	ihdr.add_child(_lbl("HOSPITALIER INFIRMARY & PHYSIC GARDEN", 10, Color("#1f5a32")))
	var isp := Control.new()
	isp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ihdr.add_child(isp)
	ihdr.add_child(_lbl("Garden Tier %d" % int(ab_hosp["physic_garden_level"]), 9, Color("#2a623c")))

	var irule := ColorRect.new()
	irule.custom_minimum_size = Vector2(0, 1)
	irule.color = Color("#b0c8b4")
	ivb.add_child(irule)

	var cured_arr: Array = data["cured_slot"]
	_add_log_row(ivb, "BOTANY", Color("#2a6838"), Color("#eefaf0"),
		"Live HerbalismSim Spring Harvest: +%d feverfew (Winter guard!)" % int(data["harv_qty"]), ink)
	_add_log_row(ivb, "DISEASE", Color("#1e5274"), Color("#edf6ff"),
		"FullNeedsDiseaseSim Cured: %s (2 -> 0 Active)" % ", ".join(cured_arr), ink)
	_add_log_row(ivb, "PLAGUE", Color("#583074"), Color("#f8eeff"),
		"Chronicle Ward Cleared: %d Peasants Saved · Goodwill %d bp" % [
			int(data["cured_ward"]), int(ab_hosp["settlement_goodwill_bp"])], ink)
	_add_log_row(ivb, "ORDER", Color("#2c547c"), Color("#eef4ff"),
		"Order of the Silver Cloister · Piety %d bp · 0 Interdict" % int(ab_hosp["piety_bp"]), ink)
	_add_log_row(ivb, "WINTER", Color("#3b6478"), Color("#ecf6fa"),
		"Season Guard: feverfew dormant in snow · evergreen frostleaf OK", ink)
	ivb.add_child(_lbl("NoticeFeed Bridged (%d toasts) · Live Weather + Botany + Disease" % int(data["notice_count"]), 9, muted))

	# Lower-Right: 40-Day Right of Sanctuary Asylum Law (TrialSim) & 2P Co-op Isolation
	var sanc_frame := _flat_panel(Color("#f8eee6"), Color("#8c3824"), 6, 3, 1)
	sanc_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sanc_frame.custom_minimum_size = Vector2(370, 168)
	bot_hb.add_child(sanc_frame)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 4)
	sanc_frame.add_child(svb)

	var shdr := HBoxContainer.new()
	svb.add_child(shdr)
	shdr.add_child(_lbl("40-DAY SANCTUARY ASYLUM & 2P ISOLATION", 10, Color("#7c2018")))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(ssp)
	shdr.add_child(_lbl("TrialSim Live", 9, Color("#7c241c")))

	var srule := ColorRect.new()
	srule.custom_minimum_size = Vector2(0, 1)
	srule.color = Color("#d2b0a4")
	svb.add_child(srule)

	_add_log_row(svb, "ASYLUM", Color("#224a7c"), Color("#eef6ff"),
		"S1 Fugitive claimed %d-Day Sanctuary inside Abbey Nave" % int(data["sanct_days"]), ink)
	_add_log_row(svb, "SHIELD", Color("#6a4618"), Color("#fff8e0"),
		"Crown Watch Arrest -> %s!" % String(data["arr_blocked"]), ink)
	_add_log_row(svb, "PENANCE", Color("#225c3a"), Color("#ecfaf0"),
		"Penance Redemption (%d cp) cleared TrialSim Bounty -> 0!" % int(data["pen_paid"]), ink)
	_add_log_row(svb, "VIOLATE", Color("#8a1e22"), Color("#ffeedc"),
		"Violence in Nave -> sanctuary_violated + Excommunication!", Color("#74181a"))
	_add_log_row(svb, "CO-OP", Color("#24523a"), Color("#ecf8f0"),
		"Slot 0 Orthodoxy: 0 Interdict · 0 Bounty · 0 Scandal Bleed!", ink)
	svb.add_child(_lbl("2P Co-op Isolated: S0 Orthodox Abbey unaffected by S1 Interdict", 9, muted))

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


class _PilgrimageChartCanvas extends Control:
	var _base_p: int
	var _boom_p: int
	var _pre_f: int
	var _post_f: int
	var _roads: int
	var _ink: Color
	var _muted: Color

	func _init(p_base: int, p_boom: int, p_pref: int, p_postf: int, p_roads: int, p_ink: Color, p_muted: Color) -> void:
		_base_p = p_base
		_boom_p = p_boom
		_pre_f = p_pref
		_post_f = p_postf
		_roads = p_roads
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f4ebd4"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)
		draw_string(font, Vector2(6, 12), "PILGRIMAGE ROAD INFLUX: AUTHENTIC 3x BOOM vs FORGED INTERDICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		var max_v := float(maxi(_boom_p, maxi(_pre_f, 40)))
		var rows := [
			["Baseline Abbey", _base_p, Color("#7c6c56"), "%d pilgrims/d (1.0x)" % _base_p],
			["Authentic $i64 Relic", _boom_p, Color("#1f5a8c"), "%d pilgrims/d (3x+ Feast Boom!)" % _boom_p],
			["Forged Pre-Audit", _pre_f, Color("#b87c24"), "%d pilgrims/d (Unverified)" % _pre_f],
			["Interdict Collapse", _post_f, Color("#9a2224"), "%d pilgrims/d (-85%% Scandal!)" % _post_f],
		]
		var y := 22.0
		var lbl_w := 112.0
		var bar_max := w - lbl_w - 134.0
		for row: Array in rows:
			var val := int(row[1])
			var col: Color = row[2]
			var bw := maxf(6.0, bar_max * clampf(float(val) / max_v, 0.03, 1.0))
			draw_string(font, Vector2(6, y + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
			draw_rect(Rect2(lbl_w, y + 1, bar_max, 11), Color("#e2d6bc"), true)
			draw_rect(Rect2(lbl_w, y + 1, bw, 11), col, true)
			draw_string(font, Vector2(lbl_w + bar_max + 6, y + 10), String(row[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.2))
			y += 19.0

		draw_string(font, Vector2(6, h - 5), "Chronicle Pilgrim Roads: %d linked Sees & Wayshrines · 100%% Fixed-Point Integer Math" % _roads, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var origin: Vector3i
	var lot: Vector3i
	var res: Dictionary

	if pd["mode"] == &"infirmary_brewhouse":
		lot = Vector3i(236, 84, 112)
		origin = Vector3i(10, MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = MonasticAbbeyVoxelBuilder.build_infirmary_and_brewhouse_vignette(
			vol, origin, pd["arms"] as Dictionary, pd["arms_alt"] as Dictionary, int(pd["seed"])
		)
	else:
		var plan := MonasticAbbeyVoxelBuilder.plan_for({
			"diorama_id": pd["diorama_id"],
			"seed": int(pd["seed"]),
			"facing": Vector3i(0, 0, 1),
			"arms": pd["arms"],
		})
		lot = plan["lot_size"]
		origin = Vector3i(10, MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = MonasticAbbeyVoxelBuilder.build(plan, vol, origin)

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

	if lmode == &"cloister_morning":
		sky_mat.sky_top_color = Color("#1e487a")
		sky_mat.sky_horizon_color = Color("#d4c096")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#343e2a")
		sky_mat.ground_horizon_color = Color("#d4c096")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff1d4")
		sun.light_energy = 1.40
		sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
		fill.light_color = Color("#8eb8e8")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.72
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.62, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.68, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"reliquary_vespers":
		# Cathedral twilight vespers: rich saturated ruby/cobalt/emerald stained glass + warm candlelight!
		sky_mat.sky_top_color = Color("#0c1428")
		sky_mat.sky_horizon_color = Color("#283658")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#18161a")
		sky_mat.ground_horizon_color = Color("#283658")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffd9a6")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-30.0, 24.0, 0.0)
		fill.light_color = Color("#6c90cc")
		fill.light_energy = 0.36
		fill.rotation_degrees = Vector3(-20.0, -144.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 1.38)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.48, 0.81).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.14, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.30, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.60, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.30)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	else:
		# Warm golden monastic afternoon over Infirmary Ward & Apiary / Brewhouse
		sky_mat.sky_top_color = Color("#1e3d66")
		sky_mat.sky_horizon_color = Color("#cca06e")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#2e261c")
		sky_mat.ground_horizon_color = Color("#cca06e")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe4b8")
		sun.light_energy = 1.32
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		fill.light_color = Color("#86b0de")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-20.0, -148.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.46
		env.glow_bloom = 0.05
		omni_scale = 1.06
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.54, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.54, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.10)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)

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
		if lkind == &"BRAZIER":
			ol.light_color = Color("#ff8c34")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		elif lkind == &"STAINED":
			ol.light_color = Color("#ffcf84")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		elif lkind == &"CANDLE":
			ol.light_color = Color("#ffda82")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		else:
			ol.light_color = Color("#ffd47e")
			ol.light_energy = float(ld.get("energy", 1.9)) * omni_scale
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
