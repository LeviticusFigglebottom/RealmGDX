extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Arcane Academy & Ley-Line Showcase Capture (1600 x 900)
## for Arcane Academies, Ley-Line Conjunctions, Runic Estate/City Wards & Forbidden Grimoires
## (`game/magic/academy/`).
##
## Renders into:
##   game/magic/academy/tests/results/arcane_academy_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://magic/academy/tools/capture_academy_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7171717171717171

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://magic/academy/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX ARCANE ACADEMY, LEY-LINES & FORBIDDEN GRIMOIRES FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute full live ArcaneAcademySim + Chronicle + AstronomyOmensSim + MatterSim + WeatherClimateSim + ItemLedger + ReligionMythsSim + LibraryPressSim scenario!
	var sim_data := _run_live_academy_showcase()

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x with curated dark-fantasy medieval lighting!
	var panels_3d := [
		{
			"diorama_id": &"collegium_orrery_lectern",
			"seed": 7101,
			"lighting": &"collegium_study",
			"border": Color("#d4a84c"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.55, 0.34, 0.76),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.06, -0.22, 0.08),
			"label": "1. Collegium Orrery & Lectern — Brass Celestial Rings, Crystal Focus & Star-Chart Folio",
			"tag": "Vaulted Ashlar Study · Concentric Brass Orrery on Marble Plinth · Beeswax Candelabrum · HeraldryGenerator Tapestry",
		},
		{
			"diorama_id": &"leyline_stone_ritual_circle",
			"seed": 7138,
			"lighting": &"leyline_conjunction",
			"border": Color("#38c8be"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.30, 0.46, 0.83),
			"cam_zoom": 2.02,
			"look_offset": Vector3(0.0, -0.34, 0.04),
			"label": "2. Ley-Line Stone Ritual Circle — Glowing Turquoise Channels, 4 Basalt Obelisks & Copper Brazier",
			"tag": "Carved Granite Dais · Turquoise & Amber Ley-Inlays · 4 Runic Obelisk Pylons · Ritual Chalk Pentacle · Banner",
		},
		{
			"diorama_id": &"forbidden_grimoire_scriptorium",
			"seed": 7212,
			"lighting": &"forbidden_cellar",
			"border": Color("#a45ae0"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.54, 0.35, 0.76),
			"cam_zoom": 1.98,
			"look_offset": Vector3(0.04, -0.34, 0.06),
			"label": "3. Forbidden Grimoire Scriptorium — Chained Velvet Lectern, Violet Bell-Jar & Warded Salt Circle",
			"tag": "Obsidian-Slate Cellar · Iron-Chained Matte Velvet Lectern (§3.4) · Violet Void Containment Jar · Copper Alembic",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Dark-Regal UiSkin Collegium Ley-Line Atlas, Eclipse Chart, Wardstones & Heresy Index...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c0e16")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#151826"), Color("#c89d46"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ARCANE ACADEMIES, LEY-LINE CONJUNCTIONS, RUNIC WARDS & FORBIDDEN GRIMOIRES", 15, Color("#f5ebd4")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · AstronomyOmens · MatterSim · WeatherClimate · ItemLedger · ReligionMyths", 11, Color("#c9bc9e")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.18)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.05, 0.06, 0.10, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 13, Color("#faf2dc")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#d4c7a8")))

	# Place Panel 4 (Bottom-Right): Dark-Regal UiSkin Collegium Ley-Line Atlas, Eclipse Chart, Wardstones & Heresy Index
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89d46")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_dark_regal_atlas_panel(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#121520"), Color("#6d5836"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Medieval-Arcane Voxel Dioramas (4-Way, 0 Floaters, 184/255 Shared Palette, Matte Cloth §3.4) · 4 Chronicle Colleges · Eclipse +40% Resonance · MatterSim 900C/-242C · $i64 Wardstones & Grimoires · 2P Isolated", 10, Color("#c6b89a")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("arcane_academy_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live ArcaneAcademySim Scenario

func _run_live_academy_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 94, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(SHOWCASE_SEED, 0, "clear")
	var scan := astro.scan_celestial_events(0, 720)
	var bm_day := int(((scan["blood_moons"] as Array)[0] as Dictionary)["total_days"])
	var se_day := int(((scan["solar_eclipses"] as Array)[0] as Dictionary)["total_days"])
	astro.set_time(bm_day * 1440 + 22 * 60, "clear")

	var rel := ReligionMythsSim.new(SHOWCASE_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)
	rel.seed_from_chronicle(ch)

	var lib := LibraryPressSim.new(SHOWCASE_SEED)
	lib.attach_notice_feed(nf)
	lib.sync_from_chronicle(ch, rel)
	lib.register_slot(0, "Archmage Aurelia", "Royal Archmage", "imperial", 6000, 91001)
	lib.register_slot(1, "Hedge-Mage Malakor", "Rogue Hedge-Mage", "hearthfolk", 2000, 91002)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, bm_day * 1440)
	ledger.join_player(0, 91001, "Archmage Aurelia", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 91002, "Hedge-Mage Malakor", "Harrow Ford", "hearthfolk", 2000)

	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", bm_day * 1440 + 12 * 60)
	wsim.set_weather_override("heatwave", "Summer", 14, 65, 220, 390, 0)

	var sim := ArcaneAcademySim.new(SHOWCASE_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wsim)
	sim.attach_item_ledger(ledger)
	sim.attach_religion_sim(rel)
	sim.attach_library_sim(lib)
	sim.sync_from_chronicle(ch, rel)
	sim.register_slot(0, "Archmage Aurelia", "ward_weavers_hearth", 5000, 91001)
	sim.register_slot(1, "Hedge-Mage Malakor", "", 1500, 91002)

	# Slot 0 climbs to ARCHMAGE
	sim.defend_thesis(0, "order_brass_orrery", "Celestial Harmonics")
	sim.defend_thesis(0, "ward_weavers_hearth", "Runic Bastion Architecture")
	sim.defend_thesis(0, "order_brass_orrery", "Grand Syzygy Geometry")

	var leys := sim.list_ley_nodes()
	var orrery_nid := 0
	var ward_nid := 0
	var carto_nid := 0
	var setl_ward := 0
	var setl_rain := 0
	for ln_d: Dictionary in leys:
		var ck := String(ln_d["college_key"])
		if ck == "order_brass_orrery" and orrery_nid == 0:
			orrery_nid = int(ln_d["ley_node_id"])
		elif ck == "ward_weavers_hearth" and ward_nid == 0:
			ward_nid = int(ln_d["ley_node_id"])
			setl_ward = int(ln_d["settlement_id"])
		elif ck == "aetheric_cartographers" and carto_nid == 0:
			carto_nid = int(ln_d["ley_node_id"])
			setl_rain = int(ln_d["settlement_id"])

	# Live MatterSim solar flare (Orrery node) vs frost-ward quench (Cartographers node)
	var a_solar := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	a_solar.paint_box_named(Vector3i(12, 2, 12), Vector3i(20, 4, 20), "thatch", true, 0)
	sim.attach_matter_arena(a_solar)
	var solar_r := sim.submit_command(0, &"academy_cast_thermal_rite", {
		"ley_node_id": orrery_nid,
		"mode": "solar_flare",
		"opts": {"center": Vector3(16.0, 3.0, 16.0)},
	})

	var a_frost := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	a_frost.paint_box_named(Vector3i(10, 2, 10), Vector3i(22, 3, 22), "water", false, 0)
	sim.attach_matter_arena(a_frost)
	var frost_r := sim.submit_command(0, &"academy_cast_thermal_rite", {
		"ley_node_id": carto_nid,
		"mode": "frost_ward",
		"opts": {"center": Vector3(16.0, 2.5, 16.0)},
	})

	# Slot 0 casts City Wardstone (Ward-Weavers node -> active mid flux) & Tempest Rain (Cartographers node -> DEAD-ZONE!)
	var ward_r := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": setl_ward, "ley_node_id": ward_nid})
	var wid := int(ward_r["wardstone_id"])
	sim.consume_wardstone_charge(0, wid, "siege")
	var rain_r := sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": setl_rain, "ley_node_id": carto_nid})
	if not bool(sim.get_ley_node(carto_nid)["dead_zone"]):
		sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": setl_rain, "ley_node_id": carto_nid})

	# Slot 1 Rogue Hedge-Mage performs unshielded Blood Moon Forbidden Grimoire binding on watched Orrery node!
	var a_burn := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	sim.attach_matter_arena(a_burn)
	var forb_r := sim.submit_command(1, &"academy_cast_forbidden_grimoire", {
		"ley_node_id": orrery_nid,
		"grimoire_title": "Codex of the Hollow Eclipse",
		"shielded": false,
		"opts": {"center": Vector3(16.0, 3.0, 16.0)},
	})

	# Build 28-day Lunar / Eclipse Conjunction & Backlash Risk Chart samples from live AstronomyOmensSim
	var chart_pts: Array[Dictionary] = []
	for d_off in range(28):
		var illum := AstronomyOmensSim.illumination_bps_for_day(d_off)
		var pot := 0
		var risk := 200
		var tag := ""
		if d_off == 0:
			pot = ArcaneAcademySim.CONJUNCTION_SOLAR_ECLIPSE_POTENCY_BPS
			risk = ArcaneAcademySim.CONJUNCTION_SOLAR_ECLIPSE_BACKLASH_BPS
			tag = "SE"
		elif d_off == 14:
			pot = ArcaneAcademySim.CONJUNCTION_BLOOD_MOON_POTENCY_BPS
			risk = ArcaneAcademySim.CONJUNCTION_BLOOD_MOON_BACKLASH_BPS
			tag = "BM"
		elif d_off == 13 or d_off == 15:
			pot = ArcaneAcademySim.CONJUNCTION_FULL_MOON_POTENCY_BPS
			risk = ArcaneAcademySim.CONJUNCTION_FULL_MOON_BACKLASH_BPS
			tag = "FM" if d_off == 13 else ""
		else:
			pot = (illum * 800) / 10000
			risk = 200 + (illum * 400) / 10000
		chart_pts.append({"day": d_off, "potency_bps": pot, "risk_bps": risk, "tag": tag})

	# Map each college to its associated ley-node for clean Flux Atlas display
	var college_rows: Array[Dictionary] = []
	var all_leys := sim.list_ley_nodes()
	for col: Dictionary in sim.list_colleges():
		var ckey := String(col["key"])
		var matched_ln: Dictionary = all_leys[0]
		for ln: Dictionary in all_leys:
			if String(ln["college_key"]) == ckey:
				matched_ln = ln
				break
		college_rows.append({
			"key": ckey,
			"name": String(col["name"]),
			"seat": String(col["seat_settlement_name"]),
			"flux_bps": int(matched_ln["ley_flux_bps"]),
			"dead_zone": bool(matched_ln["dead_zone"]),
			"orthodox": bool(col["orthodox_sanctioned"]),
		})

	return {
		"college_rows": college_rows,
		"chart_pts": chart_pts,
		"bm_day": bm_day,
		"se_day": se_day,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"ward_r": ward_r,
		"ward_charges": int((sim.wardstones[wid] as Dictionary)["charges_remaining"]),
		"rain_r": rain_r,
		"solar_r": solar_r,
		"frost_r": frost_r,
		"forb_r": forb_r,
		"notice_count": nf.get_toasts(0).size() + nf.get_toasts(1).size(),
	}


# ===================================================================== Panel 4: Dark-Regal UiSkin Atlas & Heresy Index

func _build_dark_regal_atlas_panel(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("dark", 0.78, 900)
	var ink := Color("#f2ead6")
	var muted := Color("#bdb094")
	var slate_bg := Color("#141724")
	var card_bg := Color("#1b1f30")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = slate_bg
	sb.border_color = Color("#c49a42")
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Header Bar
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	title_hb.add_child(_lbl("4. COLLEGIUM LEY-LINE ATLAS, ECLIPSE CONJUNCTION, WARDSTONES & HERESY INDEX", 11, Color("#f2cb6c")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Dark-Regal", Color("#3a2456"), Color("#f6ecff")))
	title_hb.add_child(_pill("2P: S0 Archmage · S1 Heretic", Color("#1d445c"), Color("#e8f8ff")))

	# 2. Upper Row: Left = Collegium Ley-Line Flux Atlas (4 Colleges), Right = 28-Day Lunar/Eclipse Resonance & Backlash Chart!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	# Upper-Left: Collegium Seats & Live Ley-Line Flux Bars
	var flux_frame := _flat_panel(card_bg, Color("#409692"), 6, 3, 1)
	flux_frame.custom_minimum_size = Vector2(404, 180)
	top_hb.add_child(flux_frame)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 5)
	flux_frame.add_child(fvb)

	var fhdr := HBoxContainer.new()
	fvb.add_child(fhdr)
	fhdr.add_child(_lbl("ARCANE COLLEGIUM SEATS & LEY-LINE FLUX ATLAS", 10, Color("#6cece2")))
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhdr.add_child(fsp)
	fhdr.add_child(_lbl("Live Chronicle", 9, muted))

	var frule := ColorRect.new()
	frule.custom_minimum_size = Vector2(0, 1)
	frule.color = Color("#345864")
	fvb.add_child(frule)

	for crow_v in (data["college_rows"] as Array):
		var cr: Dictionary = crow_v
		var flux_bp := int(cr["flux_bps"])
		var is_dead := bool(cr["dead_zone"])
		var row_vb := VBoxContainer.new()
		row_vb.add_theme_constant_override(&"separation", 2)
		fvb.add_child(row_vb)

		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override(&"separation", 4)
		row_vb.add_child(rhb)
		var tag_s := "CLOISTER" if not bool(cr["orthodox"]) else "SANCTION"
		var tag_c := Color("#54226e") if not bool(cr["orthodox"]) else Color("#1e4e5c")
		rhb.add_child(_pill(tag_s, tag_c, Color("#f4f0ff")))
		var nl := _lbl("%s (%s)" % [String(cr["name"]), String(cr["seat"])], 10, ink)
		nl.clip_text = true
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(nl)
		if is_dead:
			rhb.add_child(_pill("DEAD-ZONE %d%%" % (flux_bp / 100), Color("#8c1e28"), Color("#ffece6")))
		else:
			rhb.add_child(_pill("%d%% FLUX" % (flux_bp / 100), Color("#185c58"), Color("#dcfffb")))

		# Ley-flux bar with 15% dead-zone tick
		var bar_bg := ColorRect.new()
		bar_bg.custom_minimum_size = Vector2(384, 6)
		bar_bg.color = Color("#0f121c")
		row_vb.add_child(bar_bg)
		var bar_fill := ColorRect.new()
		bar_fill.position = Vector2(0, 0)
		bar_fill.size = Vector2(maxf(4.0, 384.0 * float(flux_bp) / 10000.0), 6.0)
		bar_fill.color = Color("#d93c46") if is_dead else (Color("#9b58e8") if not bool(cr["orthodox"]) else Color("#34dcd0"))
		bar_bg.add_child(bar_fill)
		var dz_mark := ColorRect.new()
		dz_mark.position = Vector2(384.0 * 0.15, 0)
		dz_mark.size = Vector2(2, 6)
		dz_mark.color = Color("#ffd464")
		bar_bg.add_child(dz_mark)

	fvb.add_child(_lbl("Yellow tick = 15% Dead-Zone floor (<1500 bp blocks rituals -> multi-day recharge)", 9, muted))

	# Upper-Right: Custom 28-Day Lunar / Eclipse Conjunction & Backlash Risk Chart
	var chart_frame := _flat_panel(card_bg, Color("#c49a42"), 4, 3, 1)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_frame.custom_minimum_size = Vector2(352, 180)
	top_hb.add_child(chart_frame)
	var chart_cv := _ConjunctionAtlasCanvas.new(data["chart_pts"], int(data["bm_day"]), int(data["se_day"]))
	chart_cv.custom_minimum_size = Vector2(342, 170)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(chart_cv)

	# 3. Lower Row: Left = Wardstone Roll + Weather/MatterSim, Right = Heresy Index + 2P Isolation
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Lower-Left: Sanctioned Wardstone Roll, WeatherClimateSim & Live MatterSim Telemetry
	var ward_frame := _flat_panel(card_bg, Color("#3e84d4"), 6, 3, 1)
	ward_frame.custom_minimum_size = Vector2(376, 170)
	bot_hb.add_child(ward_frame)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override(&"separation", 4)
	ward_frame.add_child(wvb)

	var whdr := HBoxContainer.new()
	wvb.add_child(whdr)
	whdr.add_child(_lbl("WARDSTONE ROLL, WEATHER & MATTERSIM", 10, Color("#7cc2ff")))
	var wsp := Control.new()
	wsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whdr.add_child(wsp)
	whdr.add_child(_lbl("S0: ARCHMAGE", 9, Color("#f2cb6c")))

	var wrule := ColorRect.new()
	wrule.custom_minimum_size = Vector2(0, 1)
	wrule.color = Color("#2e4f76")
	wvb.add_child(wrule)

	var wr: Dictionary = data["ward_r"]
	var rr: Dictionary = data["rain_r"]
	var sr: Dictionary = data["solar_r"]
	var fr: Dictionary = data["frost_r"]
	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]

	var ward_hex := RealmRng.to_hex64(int(wr["ledger_item_id"]))
	var ward_short := "%s..%s" % [ward_hex.substr(0, 4), ward_hex.substr(ward_hex.length() - 6, 6)]
	_add_log_row(wvb, "WARD", Color("#1e5498"), Color("#e8f4ff"),
		"Siege %d%%->%d%% · %d/5 chg · $i64 0x%s" % [
			int(wr["siege_hazard_before_bps"]) / 100,
			int(wr["siege_hazard_after_bps"]) / 100,
			int(data["ward_charges"]),
			ward_short], ink)
	_add_log_row(wvb, "TEMPEST", Color("#1b6064"), Color("#e0fffc"),
		"WeatherSim: %s -> %s (%d%% precip) · %s" % [
			String(rr["prev_weather"]), String(rr["new_weather"]),
			int(rr["precipitation_bps"]) / 100, String(rr["bulletin_kind"])], ink)
	_add_log_row(wvb, "SOLAR", Color("#9a4c14"), Color("#fff0d4"),
		"MatterSim Flare: %.1f C (%d fire cells ignited!)" % [
			float(int(sr["peak_temp_dc"])) / 10.0, int(sr["fire_cells"])], ink)
	_add_log_row(wvb, "FROST", Color("#224c88"), Color("#dceeff"),
		"MatterSim Frost-Ward: %.1f C (%d water -> ice!)" % [
			float(int(fr["min_temp_dc"])) / 10.0, int(fr["ice_cells"])], ink)
	wvb.add_child(_lbl("Royal Patronage: +%d%% · Stipends: +%d cp · Rank: %s" % [
		int(s0["royal_patronage_bps"]) / 100, int(s0["patronage_earned_cp"]), String(s0["rank_name"])
	], 10, Color("#e8d296")))

	# Lower-Right: Heresy Index, Eclipse Backlash & Strict 2P Co-op Isolation
	var her_frame := _flat_panel(Color("#221628"), Color("#b446d6"), 6, 3, 1)
	her_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	her_frame.custom_minimum_size = Vector2(376, 170)
	bot_hb.add_child(her_frame)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override(&"separation", 4)
	her_frame.add_child(hvb)

	var hhdr := HBoxContainer.new()
	hvb.add_child(hhdr)
	hhdr.add_child(_lbl("FORBIDDEN GRIMOIRE & HERESY INDEX", 10, Color("#e09cff")))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhdr.add_child(hsp)
	hhdr.add_child(_lbl("NoticeFeed: %d" % int(data["notice_count"]), 9, Color("#e4a6a0")))

	var hrule := ColorRect.new()
	hrule.custom_minimum_size = Vector2(0, 1)
	hrule.color = Color("#5e326e")
	hvb.add_child(hrule)

	var forb: Dictionary = data["forb_r"]
	_add_log_row(hvb, "GRIMOIRE", Color("#5c1e7e"), Color("#f8e6ff"),
		"'Hollow Eclipse' ($i64 0x%s) · Blood Moon +40%%" % [
			RealmRng.to_hex64(int(forb["grimoire_id"])).substr(0, 10)], ink)
	_add_log_row(hvb, "BACKLASH", Color("#982222"), Color("#ffece0"),
		"Unshielded Scorch %.1f C · Injury: ley_backlash!" % [
			float(int(forb["backlash_scorch_temp_dc"])) / 10.0], Color("#ffccc0"))
	_add_log_row(hvb, "HERESY", Color("#8a1828"), Color("#fff0dc"),
		"ReligionMyths: %s · Warrant 0x%s" % [
			String(forb["religion_verdict"]).to_upper(),
			RealmRng.to_hex64(int(forb["warrant_id"])).substr(0, 10)], ink)
	_add_log_row(hvb, "INDEX", Color("#4e2838"), Color("#ffdcd8"),
		"LibraryPress Banned Edict: 0x%s" % [
			RealmRng.to_hex64(int(forb["library_ban_edict_id"])).substr(0, 10)], ink)
	hvb.add_child(_lbl("Strict 2P Isolation: S0 Heresy=%s, Burn=%d | S1 Heresy=%s, Burn=%d" % [
		str(s0["heresy_branded"]), int(s0["backlash_count"]),
		str(s1["heresy_branded"]), int(s1["backlash_count"])
	], 9, Color("#98e8d8")))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 11, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _ConjunctionAtlasCanvas extends Control:
	var _pts: Array
	var _bm_day: int
	var _se_day: int

	func _init(p_pts: Array, p_bm: int, p_se: int) -> void:
		_pts = p_pts
		_bm_day = p_bm
		_se_day = p_se

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#151928"), true)

		# Header & Legend
		draw_string(font, Vector2(6, 12), "ECLIPSE CONJUNCTION & BACKLASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#f2cb6c"))
		draw_rect(Rect2(w - 132, 5, 8, 5), Color("#3ee8dc"), true)
		draw_string(font, Vector2(w - 121, 11), "Potency", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e4e8f4"))
		draw_rect(Rect2(w - 66, 5, 8, 5), Color("#e24a84"), true)
		draw_string(font, Vector2(w - 55, 11), "Backlash", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#e4e8f4"))

		var gx0 := 34.0
		var gy0 := 22.0
		var gw := w - 44.0
		var gh := h - 48.0
		draw_rect(Rect2(gx0, gy0, gw, gh), Color("#0e111d"), true)
		draw_rect(Rect2(gx0, gy0, gw, gh), Color("#46506e"), false, 1.0)

		# Y-axis horizontal grid lines (0%, +20%, +32%, +40%)
		for row: Array in [["+40%", 4000.0], ["+32%", 3200.0], ["+20%", 2000.0], ["+0%", 0.0]]:
			var norm := clampf(float(row[1]) / 4500.0, 0.0, 1.0)
			var yy := gy0 + (1.0 - norm) * gh
			draw_line(Vector2(gx0, yy), Vector2(gx0 + gw, yy), Color(0.45, 0.50, 0.68, 0.28), 1.0)
			draw_string(font, Vector2(3, yy + 3), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b8c2dc"))

		var pot_pts := PackedVector2Array()
		var risk_pts := PackedVector2Array()
		var n := _pts.size()
		var pad_x := 8.0
		var inner_w := gw - pad_x * 2.0
		for i in n:
			var pt_d: Dictionary = _pts[i]
			var px := gx0 + pad_x + (float(i) / float(maxi(1, n - 1))) * inner_w
			var p_y := gy0 + (1.0 - clampf(float(int(pt_d["potency_bps"])) / 4500.0, 0.0, 1.0)) * gh
			var r_y := gy0 + (1.0 - clampf(float(int(pt_d["risk_bps"])) / 4500.0, 0.0, 1.0)) * gh
			pot_pts.append(Vector2(px, p_y))
			risk_pts.append(Vector2(px, r_y))

			var tag := String(pt_d["tag"])
			if tag == "BM":
				draw_rect(Rect2(px - 6.0, gy0, 12.0, gh), Color(0.86, 0.16, 0.28, 0.22), true)
				draw_string(font, Vector2(px + 8.0, gy0 + 13.0), "BLOOD +40%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff8896"))
			elif tag == "SE":
				draw_rect(Rect2(px - 4.0, gy0, 10.0, gh), Color(0.95, 0.72, 0.24, 0.18), true)
				draw_string(font, Vector2(px + 8.0, gy0 + 23.0), "ECLIPSE +32%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd670"))

		draw_polyline(risk_pts, Color("#e24a84"), 1.8, true)
		draw_polyline(pot_pts, Color("#3ee8dc"), 2.2, true)
		for i in [0, 13, 14]:
			if i < pot_pts.size():
				draw_circle(pot_pts[i], 3.5, Color("#fff2a8"))
				draw_circle(risk_pts[i], 3.0, Color("#ff689c"))

		# X-axis lunar phase markers
		for xm: Array in [["New", 0], ["Q1", 7], ["Full/Blood", 14], ["Q3", 21], ["28d", 27]]:
			var px := gx0 + pad_x + (float(int(xm[1])) / 27.0) * inner_w
			draw_string(font, Vector2(px - 10.0, gy0 + gh + 11.0), String(xm[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#c6bc9e"))

		draw_string(font, Vector2(6, h - 4),
			"Live AstronomyOmensSim: Blood Moon d%d (+40%%) · Solar Eclipse d%d (+32%%)" % [_bm_day, _se_day],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#98ece2"))


# ===================================================================== Forward+ 3D Arcane Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var plan := ArcaneAcademyVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 20, lot.y + ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := ArcaneAcademyVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"collegium_study":
		sky_mat.sky_top_color = Color("#12172a")
		sky_mat.sky_horizon_color = Color("#3b2e38")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#100e16")
		sky_mat.ground_horizon_color = Color("#3b2e38")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe0ad")
		sun.light_energy = 1.06
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		fill.light_color = Color("#7eb2ee")
		fill.light_energy = 0.42
		fill.rotation_degrees = Vector3(-20.0, -145.0, 0.0)
		env.ambient_light_energy = 0.58
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 1.72)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.59, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.18, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.40, 0.30, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.24)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	elif lmode == &"leyline_conjunction":
		sky_mat.sky_top_color = Color("#081020")
		sky_mat.sky_horizon_color = Color("#1b3348")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#0a0e16")
		sky_mat.ground_horizon_color = Color("#1b3348")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#b8dcff")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		fill.light_color = Color("#5ad8cc")
		fill.light_energy = 0.38
		fill.rotation_degrees = Vector3(-24.0, -140.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 1.62)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.14, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.34, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.75, 0.90, 1.0, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.38)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	else:
		# forbidden_cellar: STYLE_RULES §5.1 L3 blue-slate darkness + warm beeswax + deep violet glow
		sky_mat.sky_top_color = Color("#080a16")
		sky_mat.sky_horizon_color = Color("#241934")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#070810")
		sky_mat.ground_horizon_color = Color("#241934")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#cbbbe6")
		sun.light_energy = 0.80
		sun.rotation_degrees = Vector3(-34.0, 36.0, 0.0)
		fill.light_color = Color("#ffbc72")
		fill.light_energy = 0.36
		fill.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 1.68)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.56, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.10, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.18, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.86, 0.78, 1.0, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.44)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)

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
		if lkind == &"ARCANE_CYAN":
			ol.light_color = Color("#4cf8ee")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		elif lkind == &"VOID_VIOLET":
			ol.light_color = Color("#c86aff")
			ol.light_energy = float(ld.get("energy", 3.0)) * omni_scale
		elif lkind == &"WARD_BLUE":
			ol.light_color = Color("#58b0ff")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		elif lkind == &"AMBER":
			ol.light_color = Color("#ffbd4a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"CANDLE":
			ol.light_color = Color("#ffbe54")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffe09c")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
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
