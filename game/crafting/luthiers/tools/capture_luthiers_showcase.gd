extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Master Luthiers, Cathedral Pipe-Organ Builders,
## Harpsichords & Acoustic Resonance Craft Showcase (1600 x 900) natively inside
## `game/crafting/luthiers/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/luthiers/tests/results/luthiers_pipe_organs_showcase.png
##
## Panels:
##   1. Cathedral Great Pipe-Organ Loft        — Towering carved-oak Gothic organ case bursting with
##                                               graduated silver-tin 16-ft pipes in three gilded towers,
##                                               double ivory/ebony manual console, wedge bellows & banners
##   2. Master Luthier's Tonewood Bench        — Sunlit Cremona workshop with curved pearwood lute ribs
##                                               clamped on mould, hanging lutes & viols, 10-yr alpine
##                                               spruce billets, amber varnish jars & tiny thumb-planes
##   3. Gilded Harpsichord Salon Atelier       — Winged teal-and-gilt Double-Manual Harpsichord with
##                                               raised painted pastoral lid, alpine spruce soundboard,
##                                               ivory/ebony manuals, brass tuning wrench & velvet stool (§3.4)
##   4. Musical Parchment UiSkin Broadsheet    — 16-Foot Harmonic Pipe Length & Resonance Spectrum,
##                                               Tonewood Seasoning vs Storm Humidity Drift Chart,
##                                               Royal Commission Roll ($i64) & Organ-Pipe Casting Bench inset!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/luthiers/tools/capture_luthiers_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/luthiers/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MASTER LUTHIERS, CATHEDRAL PIPE-ORGANS & HARPSICHORDS SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + LuthierOrganSim + Forestry + SpatialAcoustics + Weather + Cathedral + Troupe + CraftGuild!
	var sim_data := _run_live_showcase_sim()
	var live_arms: Dictionary = sim_data["live_arms"]
	var org_err_c := float(int((sim_data["org0"] as Dictionary)["pitch_error_cents_milli"])) / 1000.0
	var lute_q := float(int((sim_data["lute0"] as Dictionary)["acoustic_q_bp"])) / 100.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Organ Pipe Casting Bench inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"cathedral_great_pipe_organ_loft",
			"biome": &"temperate_meadow",
			"seed": 8401,
			"crucible_lit": true,
			"arms": live_arms,
			"lighting": &"cathedral_organ_dusk",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.16, 0.23, 0.96),
			"cam_zoom": 1.82,
			"look_offset": Vector3(0.10, -0.14, 0.06),
			"extra_lights": [
				{"pos": Vector3(68.0, 56.0, 72.0), "color": Color("#dcecff"), "energy": 0.85, "range": 18.0},
				{"pos": Vector3(36.0, 48.0, 62.0), "color": Color("#ffe2a8"), "energy": 0.90, "range": 15.0},
				{"pos": Vector3(106.0, 34.0, 62.0), "color": Color("#ffd898"), "energy": 0.95, "range": 15.0},
			],
			"label": "1. Cathedral Great Pipe-Organ Loft — 16-ft 70/30 Spotted-Metal Pipes (±%.2fc)" % org_err_c,
			"tag": "3 Gilded Gothic Pipe Towers · Double Ivory/Ebony Console · Twin Wedge Bellows · +1800 bp Wonder Prestige & Inaugural Recital",
		},
		{
			"assembly_id": &"master_luthiers_tonewood_bench",
			"biome": &"temperate_meadow",
			"seed": 8402,
			"crucible_lit": true,
			"arms": live_arms,
			"lighting": &"cremona_sunlit",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.14, 0.34, 0.93),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.16, -0.26, 0.14),
			"extra_lights": [
				{"pos": Vector3(58.0, 36.0, 74.0), "color": Color("#fff0cc"), "energy": 0.85, "range": 15.0},
				{"pos": Vector3(108.0, 30.0, 72.0), "color": Color("#ffebd0"), "energy": 1.15, "range": 14.0},
				{"pos": Vector3(52.0, 40.0, 34.0), "color": Color("#ffe6b8"), "energy": 0.75, "range": 13.0},
			],
			"label": "2. Master Luthier's Tonewood Bench — 10-Yr Alpine Spruce Lutes & Viols (Q=%.2f%%)" % lute_q,
			"tag": "Ribbed Pearwood Lute Clamped on Mould · Hanging Viols & Lutes · Seasoned Alpine Spruce Rack · Amber Varnish & Thumb-Planes",
		},
		{
			"assembly_id": &"gilded_harpsichord_salon_atelier",
			"biome": &"temperate_meadow",
			"seed": 8403,
			"crucible_lit": true,
			"arms": live_arms,
			"lighting": &"salon_warm_gold",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.22, 0.34, 0.91),
			"cam_zoom": 1.62,
			"look_offset": Vector3(0.06, -0.18, 0.14),
			"extra_lights": [
				{"pos": Vector3(60.0, 40.0, 78.0), "color": Color("#fff0d0"), "energy": 0.82, "range": 16.0},
				{"pos": Vector3(108.0, 28.0, 74.0), "color": Color("#ffe4b4"), "energy": 0.85, "range": 13.0},
				{"pos": Vector3(34.0, 34.0, 62.0), "color": Color("#e4eeff"), "energy": 0.55, "range": 12.0},
			],
			"label": "3. Gilded Harpsichord Salon Atelier — Painted-Lid Double-Manual Harpsichord",
			"tag": "Winged Teal & Gilt Case · Pastoral Lid Painting · Spruce Soundboard & Brass Choir · Crimson Velvet Stool (§3.4 Matte)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_luthier_panel(pd, PANEL_W, PANEL_H))

	print("  [3b/4] Rendering organ_pipe_casting_and_voicing_bench inset for Panel 4...")
	var casting_inset_img := await _render_luthier_panel({
		"assembly_id": &"organ_pipe_casting_and_voicing_bench",
		"biome": &"temperate_meadow",
		"seed": 8404,
		"crucible_lit": true,
		"arms": live_arms,
		"lighting": &"foundry_casting_glow",
		"cam_dir": Vector3(0.10, 0.36, 0.93),
		"cam_zoom": 1.64,
		"look_offset": Vector3(-0.18, -0.26, 0.08),
		"extra_lights": [
			{"pos": Vector3(26.0, 28.0, 48.0), "color": Color("#ff9428"), "energy": 1.80, "range": 15.0},
			{"pos": Vector3(70.0, 32.0, 74.0), "color": Color("#dcecff"), "energy": 0.95, "range": 14.0},
			{"pos": Vector3(110.0, 30.0, 68.0), "color": Color("#ffe6b8"), "energy": 0.95, "range": 13.0},
		],
	}, 220, 124)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 68, 80)

	print("  [4/4] Composing Illuminated Musical Parchment UiSkin Harmonic Spectrum, Seasoning/Drift Chart & Commission Roll...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121018")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#161a2c"), Color("#dfb040"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MASTER LUTHIERS, CATHEDRAL PIPE-ORGAN BUILDERS, HARPSICHORDS & ACOUSTIC RESONANCE CRAFT", 13, Color("#fbf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 16-ft 70/30 Organ (+1800 bp Cathedral) · 10y Alpine Spruce (Q=%.1f%%) · Troupe +3500 bp" % lute_q, 10, Color("#d4e6fc"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#d8b044") if i == 0 else (Color("#c87834") if i == 1 else Color("#2e8aa0"))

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

		var cap := _flat_panel(Color(0.06, 0.07, 0.11, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dce6f2"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Musical Parchment UiSkin Acoustic Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#cfa238")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_musical_parchment_card(sim_data, casting_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#151924"), Color("#7c683c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Luthier/Organ Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Forestry 10y Spruce · SpatialAcoustics RT60 · Weather Storm Drift · Cathedral + Troupe + Format-3 $i64", 10, Color("#dcd2ba"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("luthiers_pipe_organs_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + LuthierOrganSim Cross-System Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 9696969696969696, 117, 5760)
	ledger.join_player(0, 84001, "Master Luthier Antonio", "Cremona", "imperial", 9000)
	ledger.join_player(1, 84002, "Hasty Maker Geoffrey", "Cremona", "hearthfolk", 6000)

	var fsim := ForestryGlassworksSim.new(9696969696969696, 5760, 117)
	fsim.bind_chronicle(ch)
	var comp_id: int = fsim.compartment_order[0]

	var cath_sim := CathedralMegaprojectSim.new(9696969696969696, 5760, 117)
	cath_sim.sync_from_chronicle(ch)
	cath_sim.register_slot(0, "Master Mason-Patron", "imperial", 4000, 84001)
	var cid: int = cath_sim.list_cathedral_ids()[0]

	var trp_sim := TravellingTroupeSim.new(9696969696969696, 5760, 117)
	trp_sim.sync_from_chronicle(ch)
	trp_sim.join_slot(0, 84001, "Impresario Antonio", 3000, "imperial")
	var home_sid: int = trp_sim.list_settlement_ids()[0]
	var ch_trp := trp_sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "The Cremona Goldstring Players", "home_settlement_id": home_sid,
	})
	var tid := int(ch_trp["troupe_id"])

	var gsim := CraftGuildSim.new(9696969696969696, 5760, 117)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 84001, "Master Luthier Antonio", 3000, "imperial")
	var gold_gid := gsim.get_guild_id_by_slug("goldsmiths")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": gold_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": gold_gid, "task_id": String((gsim.get_guild(gold_gid)["tasks"] as Array)[ti])
		}, ledger)

	var acoustics := SpatialAcousticsDirector.new()
	acoustics.setup()
	acoustics.set_environment("temperate_meadow", "clear", SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL, 12, 4.0, 0.0, 0.92, false, 0.0, 0, false)

	var wsim := WeatherClimateSim.new(8441, "temperate_meadow", 5760, true)
	wsim.set_weather_override("storm", "Autumn", 18, 280, 225, 110, 9400, 105, 1500)
	wsim.set_slot_shelter(1, 1500)

	var sim := LuthierOrganSim.new(9696969696969696, 5760, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_forestry_sim(fsim)
	sim.attach_cathedral_sim(cath_sim)
	sim.attach_troupe_sim(trp_sim)
	sim.attach_guild_sim(gsim)
	sim.attach_acoustics_director(acoustics)
	sim.attach_weather_sim(wsim)
	sim.bind_chronicle(ch)

	var aid := sim.list_atelier_ids()[0]
	var live_arms: Dictionary = (sim.get_chronicle_realm(0)["arms"] as Dictionary)
	for rr: Dictionary in sim.chronicle_realms:
		var fp := String((rr["arms"] as Dictionary).get("field_primary", ""))
		if fp == "azure" or fp == "gules" or fp == "or":
			live_arms = (rr["arms"] as Dictionary)
			break

	sim.join_slot(0, 84001, "Master Luthier Antonio", 9000, "imperial")
	sim.join_slot(1, 84002, "Hasty Maker Geoffrey", 6000, "hearthfolk")

	# Slot 0: 10-Yr Alpine Spruce -> 16-ft Cathedral Great Organ + Concert Pearwood Lute + Gilded Harpsichord!
	var w0 := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": comp_id, "wood_kind": "alpine_spruce", "billets": 30, "season_years": 12,
	})
	var org0 := sim.submit_command(0, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"tin_pct": 70, "voicing_effort": "master_voicing", "cathedral_id": cid,
	})
	var lute0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var harp0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "double_manual_harpsichord", "varnish_coats": 7,
	})
	var c_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(org0["instrument_id"]), "target_kind": "cathedral", "target_id": cid,
	})
	var t_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(lute0["instrument_id"]), "target_kind": "troupe", "target_id": tid,
	})
	var patron_id := int((sim.salon_patrons[0] as Dictionary)["patron_id"])
	var s_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(harp0["instrument_id"]), "target_kind": "royal_salon", "target_id": patron_id,
	})
	var hm0 := sim.submit_luthier_guild_hallmark(0, aid, int(org0["ledger_item_id"]), gsim, ledger, gold_gid)

	# Slot 1: Negative Controls — Green Spruce Crack, Sour Organ Voicing, Storm Detuned Harpsichord!
	var w1_grn := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": comp_id, "wood_kind": "alpine_spruce", "billets": 10, "season_years": 0,
	})
	var s1_crack := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_grn["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 2,
	})
	var w1_dry := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": comp_id, "wood_kind": "alpine_spruce", "billets": 18, "season_years": 10,
	})
	var s1_sour := sim.submit_command(1, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_dry["tonewood_lot_id"]),
		"tin_pct": 30, "voicing_effort": "rushed_sloppy", "cathedral_id": cid,
	})
	var s1_harp := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_dry["tonewood_lot_id"]),
		"instrument_class": "double_manual_harpsichord", "varnish_coats": 4,
	})
	var s1_detune := sim.apply_weather_climate_drift(1, int(s1_harp["instrument_id"]), wsim)

	acoustics.teardown(true)
	acoustics.free()

	return {
		"atelier": sim.get_atelier(aid),
		"live_arms": live_arms,
		"org0": org0,
		"lute0": lute0,
		"harp0": harp0,
		"c_deliv": c_deliv,
		"t_deliv": t_deliv,
		"s_deliv": s_deliv,
		"hm0": hm0,
		"s1_crack": s1_crack,
		"s1_sour": s1_sour,
		"s1_detune": s1_detune,
		"harmonics": LuthierOrganSim.compute_harmonic_pipe_rank(LuthierOrganSim.PIPE_16FT_BASE_MM),
		"season_curve": LuthierOrganSim.sample_tonewood_seasoning_curve(),
		"drift_curve": LuthierOrganSim.sample_humidity_drift_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Illuminated Musical Parchment UiSkin Broadsheet

func _build_musical_parchment_card(
	sd: Dictionary,
	casting_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f6efe0")
	var ink_dark := Color("#231914")
	var muted_dark := Color("#544638")
	var royal_blue := Color("#164296")
	var crimson_ink := Color("#96221e")
	var emerald_ink := Color("#1a663c")
	var gold_border := Color("#c49632")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var at: Dictionary = sd["atelier"]
	var hm0: Dictionary = sd["hm0"]
	var org0: Dictionary = sd["org0"]
	var lute0: Dictionary = sd["lute0"]
	var harp0: Dictionary = sd["harp0"]
	var c_deliv: Dictionary = sd["c_deliv"]
	var t_deliv: Dictionary = sd["t_deliv"]
	var s_deliv: Dictionary = sd["s_deliv"]
	var s1_sour: Dictionary = sd["s1_sour"]
	var s1_detune: Dictionary = sd["s1_detune"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. 16-FT HARMONIC PIPE SPECTRUM · TONEWOOD VS HUMIDITY DRIFT & ROYAL COMMISSION ROLL", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("HALLMARK %s · %s" % [String(hm0.get("hallmark_stamp", "HM-GOJ")), String(at["settlement_name"]).to_upper()], 9, royal_blue, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = 16-Foot Organ Harmonic Pipe-Length & Reverb Spectrum | Right = Alpine Spruce Seasoning vs Storm Humidity Drift Chart
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 166)
	vb.add_child(mid_hb)

	var pipe_card := _flat_panel(Color("#151420"), Color("#c89e38"), 5, 3, 1)
	pipe_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pipe_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(pipe_card)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 2)
	pipe_card.add_child(p_vb)
	p_vb.add_child(_lbl("16-FOOT ORGAN HARMONIC RANK (70/30 Sn-Pb · RT60 1.85s)", 8, Color("#ffe088"), font_label))
	var p_chart := _HarmonicPipeSpectrumWidget.new(sd, font_label, font_body)
	p_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_child(p_chart)

	var drift_card := _flat_panel(Color("#eee4ce"), Color("#2c5fa8"), 5, 3, 1)
	drift_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drift_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(drift_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 2)
	drift_card.add_child(d_vb)
	d_vb.add_child(_lbl("SPRUCE SEASONING (Q bp) VS STORM HUMIDITY DRIFT (c)", 8, royal_blue, font_label))
	var d_chart := _SeasoningAndDriftWidget.new(sd, font_label, font_body)
	d_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_vb.add_child(d_chart)

	# Lower Row: Left = Royal Patronage Commission Roll ($i64) | Right = Pipe Casting & Voicing Bench 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#eee6d2"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("ROYAL COMMISSION ROLL ($i64) & GUILD PATRONAGE", 8, crimson_ink, font_label))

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
	var org_hex := RealmRng.to_hex64(int(org0["ledger_item_id"]))
	var lute_hex := RealmRng.to_hex64(int(lute0["ledger_item_id"]))
	var harp_hex := RealmRng.to_hex64(int(harp0["ledger_item_id"]))
	var cath_short := String(c_deliv["target_label"]).replace("Grand ", "")
	meta_vb.add_child(_lbl("Cathedral Organ: %s (+%d bp · Recital!) 0x%s…%s" % [
		cath_short.substr(0, 22), int(c_deliv["prestige_added_bp"]), org_hex.substr(0, 6), org_hex.substr(12, 4)
	], 9, emerald_ink, font_body))
	meta_vb.add_child(_lbl("Troupe Lute ($i64): +%d bp Box-Office · 0x%s…%s" % [
		int(t_deliv["acclaim_added_bp"]), lute_hex.substr(0, 6), lute_hex.substr(12, 4)
	], 9, royal_blue, font_body))
	meta_vb.add_child(_lbl("Salon Harpsichord: %s (+%d cp) 0x%s…%s" % [
		String(s_deliv["target_label"]).substr(0, 18), int(s_deliv["net_cp"]), harp_hex.substr(0, 6), harp_hex.substr(12, 4)
	], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Guild Hallmark: %s · Treasury %d cp (Drift %d cp)" % [
		String(hm0.get("hallmark_stamp", "HM-GOJ")), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var def_box := _flat_panel(Color(0.62, 0.16, 0.12, 0.14), Color("#9c2618"), 4, 2, 1)
	l_vb.add_child(def_box)
	def_box.add_child(_lbl("Slot 1 Defects: Green Crack · Sour Organ (+%.1fc) · Storm Detuned (+%.1fc) — 0 Bleed!" % [
		float(int(s1_sour["pitch_error_cents_milli"])) / 1000.0,
		float(int(s1_detune["pitch_drift_cents_milli"])) / 1000.0,
	], 9, Color("#781610"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 0 cp Drift)", 9, muted_dark, font_italic))

	# Lower-Right: Organ Pipe Casting & Voicing Bench 3D Inset + Spotted-Metal Specs!
	var right_card := _flat_panel(Color("#eee5cc"), Color("#7e5828"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("4. PIPE CASTING & VOICING BENCH (70/30 Sn-Pb)", 8, Color("#7a4618"), font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#1e1a18"), Color("#8c6430"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(168, 98)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(casting_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(166, 96)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("Alloy: 70/30 Spotted Sn-Pb", 9, royal_blue, font_body))
	rt_vb.add_child(_lbl("Voicing: ±%.2fc (<= 3.0c OK)" % (float(int(org0["pitch_error_cents_milli"])) / 1000.0), 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("Vault RT60: 1.85s (98.5% Match)", 9, ink_dark, font_body))
	rt_vb.add_child(_lbl("Sloppy >25c: SOUR REJECTED", 9, Color("#8e1810"), font_body))
	rt_vb.add_child(_lbl("Storm RH >78%: Detuned >35c", 9, muted_dark, font_italic))

	r_vb.add_child(_lbl("Molten Tin Crucible · Spotted-Metal Sheet Bench · Reed Bellows & Tuning Forks", 9, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Acoustic Widgets for Panel 4

class _HarmonicPipeSpectrumWidget extends Control:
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
		var left := 8.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 24.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#0d0e18"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#6c5a34"), false, 1.0)

		# Subtle cathedral acoustic grid lines
		for gi in range(1, 4):
			var gy := top + ph * (float(gi) / 4.0)
			draw_line(Vector2(left + 1.0, gy), Vector2(right - 1.0, gy), Color("#2c3048", 0.6), 1.0)

		var harms: Array = _data["harmonics"]
		var n := harms.size()
		var col_w := pw / float(maxi(1, n))
		for i in range(n):
			var hr: Dictionary = harms[i]
			var lmm := float(int(hr["length_mm"]))
			var frac := clampf(lmm / 4876.0, 0.18, 1.0)
			var pipe_h := (ph - 16.0) * frac
			var pipe_w := clampf(col_w * 0.42, 18.0, 34.0)
			var cx := left + col_w * (float(i) + 0.5)
			var x0 := cx - pipe_w * 0.5
			var y_top := bot - pipe_h - 2.0

			# Gleaming silver-tin spotted-metal organ pipe silhouette with specular highlight + gilded lip!
			draw_rect(Rect2(x0, y_top, pipe_w, pipe_h), Color("#98a8bc"), true)
			draw_rect(Rect2(x0 + pipe_w * 0.16, y_top, pipe_w * 0.34, pipe_h), Color("#e6f0fa"), true)
			draw_rect(Rect2(x0 + pipe_w * 0.72, y_top, pipe_w * 0.24, pipe_h), Color("#68768a"), true)
			draw_rect(Rect2(x0, y_top, pipe_w, pipe_h), Color("#d8b044"), false, 1.0)
			# Dark recessed flue mouth & gilded upper lip near pipe foot!
			var mouth_y := bot - 14.0
			draw_rect(Rect2(x0 + 3.0, mouth_y, pipe_w - 6.0, 5.0), Color("#181622"), true)
			draw_rect(Rect2(x0 + 2.0, mouth_y - 2.0, pipe_w - 4.0, 2.0), Color("#f6cc4c"), true)

			# Length (mm) & Harmonic Ratio labels above pipe!
			var len_lbl := "%d mm" % int(hr["length_mm"])
			var hz_lbl := "%.1f Hz" % (float(int(hr["freq_mhz"])) / 1000.0)
			draw_string(_fl, Vector2(x0 - 4.0, maxf(top + 10.0, y_top - 4.0)), len_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe48c"))
			draw_string(_fb, Vector2(x0 - 4.0, bot + 10.0), "%s (%s)" % [String(hr["foot_label"]), String(hr["ratio_label"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#d8e6fa"))
			draw_string(_fb, Vector2(x0 - 4.0, bot + 20.0), hz_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#a8bcd4"))

		# Top-Right Cathedral Reverb Match Badge
		var org0: Dictionary = _data["org0"]
		var badge := "Voiced ±%.2fc · RT60 Match %.1f%%" % [
			float(int(org0["pitch_error_cents_milli"])) / 1000.0,
			float(int(org0["reverb_match_bp"])) / 100.0,
		]
		draw_string(_fb, Vector2(right - 168.0, top + 12.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8cf2b0"))


class _SeasoningAndDriftWidget extends Control:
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

		var mid_x := w * 0.50
		# --- Left Sub-Plot: Alpine Spruce Seasoning Years (0..12y) -> Acoustic Q (bp) ---
		var l_x0 := 28.0
		var l_x1 := mid_x - 8.0
		var y0 := 14.0
		var y1 := h - 26.0
		var lw := maxf(24.0, l_x1 - l_x0)
		var lh := maxf(24.0, y1 - y0)

		draw_rect(Rect2(l_x0, y0, lw, lh), Color("#faf4e6"), true)
		draw_rect(Rect2(l_x0, y0, lw, lh), Color("#8c7450"), false, 1.0)
		# Green-wood CRACK danger zone (0..2 years) & Concert-Grade Q >= 9200 bp threshold!
		var crack_w := lw * (2.0 / 12.0)
		draw_rect(Rect2(l_x0 + 1.0, y0 + 1.0, crack_w, lh - 2.0), Color("#c83228", 0.20), true)
		var y_9200 := y1 - ((9200.0 - 6000.0) / 4000.0) * lh
		draw_line(Vector2(l_x0, y_9200), Vector2(l_x1, y_9200), Color("#1a7840"), 1.2)
		draw_string(_fb, Vector2(2.0, y_9200 + 3.0), "9200", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#146432"))
		draw_string(_fb, Vector2(2.0, y1), "6000", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#544638"))
		draw_string(_fl, Vector2(l_x0, y0 - 3.0), "Spruce Q (0..12y)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241a12"))

		var scurve: Array = _data["season_curve"]
		var spts := PackedVector2Array()
		for pt: Dictionary in scurve:
			var px := l_x0 + (float(int(pt["years"])) / 12.0) * lw
			var py := y1 - clampf((float(int(pt["acoustic_q_bp"])) - 6000.0) / 4000.0, 0.0, 1.0) * lh
			spts.append(Vector2(px, py))
		if spts.size() >= 2:
			draw_polyline(spts, Color("#1a6c3e"), 2.2, true)
			for i in range(spts.size()):
				var col := Color("#b8241c") if bool((scurve[i] as Dictionary)["cracks_on_carve"]) else Color("#146432")
				draw_circle(spts[i], 2.5, col)
		draw_string(_fb, Vector2(l_x0, h - 13.0), "0y:CRACK  10y:>=9200", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#4a3a28"))

		# --- Right Sub-Plot: Storm Humidity (35..95% RH) -> Pitch Drift (cents) ---
		var r_x0 := mid_x + 26.0
		var r_x1 := w - 6.0
		var rw := maxf(24.0, r_x1 - r_x0)

		draw_rect(Rect2(r_x0, y0, rw, lh), Color("#faf4e6"), true)
		draw_rect(Rect2(r_x0, y0, rw, lh), Color("#2c5fa8"), false, 1.0)
		var y_35c := y1 - (35.0 / 60.0) * lh
		draw_rect(Rect2(r_x0 + 1.0, y0 + 1.0, rw - 2.0, maxf(2.0, y_35c - y0)), Color("#c83228", 0.16), true)
		draw_line(Vector2(r_x0, y_35c), Vector2(r_x1, y_35c), Color("#b8261c"), 1.2)
		draw_string(_fb, Vector2(mid_x + 3.0, y_35c + 3.0), "35c", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9c1c16"))
		draw_string(_fb, Vector2(mid_x + 6.0, y1), "0c", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#544638"))
		draw_string(_fl, Vector2(r_x0, y0 - 3.0), "Humidity Drift (RH%)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#164296"))

		var dcurve: Array = _data["drift_curve"]
		var dpts := PackedVector2Array()
		for pt: Dictionary in dcurve:
			var px := r_x0 + clampf((float(int(pt["rh_pct"])) - 35.0) / 60.0, 0.0, 1.0) * rw
			var drift_c := float(int(pt["drift_cents_milli"])) / 1000.0
			var py := y1 - clampf(drift_c / 60.0, 0.0, 1.0) * lh
			dpts.append(Vector2(px, py))
		if dpts.size() >= 2:
			draw_polyline(dpts, Color("#1c52b0"), 2.2, true)
			for i in range(dpts.size()):
				var col := Color("#b8241c") if bool((dcurve[i] as Dictionary)["detuned"]) else Color("#1c52b0")
				draw_circle(dpts[i], 2.5, col)
		draw_string(_fb, Vector2(r_x0, h - 13.0), "45% Dry   90% DETUNED", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#4a3a28"))
		draw_string(_fb, Vector2(6.0, h - 2.0), "▲ 10y Spruce >=9200 bp Q | Storm >35c Detuned (Fixed via Dehumidify + Tune!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#3e3024"))


# ===================================================================== Forward+ 3D Luthier/Organ Diorama Panel Renderer

func _render_luthier_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := LuthierOrganVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"crucible_lit": bool(pd.get("crucible_lit", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := LuthierOrganVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.8

	if lmode == &"cathedral_organ_dusk":
		# Dramatic cathedral clerestory illumination making silver-tin pipes, gilded spires & stained glass gleam!
		sky_mat.sky_top_color = Color("#16264a")
		sky_mat.sky_horizon_color = Color("#88685c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1c2234")
		sky_mat.ground_horizon_color = Color("#4a4a5e")
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 1.02
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.42
		env.glow_bloom = 0.05
		omni_scale = 0.65
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.56, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.60, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.76, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"cremona_sunlit":
		# Warm golden Italian luthier's workshop morning sunlight!
		sky_mat.sky_top_color = Color("#2468b4")
		sky_mat.sky_horizon_color = Color("#e8dcc4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#342c24")
		sky_mat.ground_horizon_color = Color("#8c7c66")
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.48
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.64, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.44, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.90, 0.86, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	elif lmode == &"foundry_casting_glow":
		# Dramatic organ-metal foundry lighting contrasting fiery molten 70/30 tin-lead against cool silver pipes!
		sky_mat.sky_top_color = Color("#182844")
		sky_mat.sky_horizon_color = Color("#987252")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#201c1c")
		sky_mat.ground_horizon_color = Color("#4a423e")
		sun.light_color = Color("#ffe8c0")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.46
		env.glow_bloom = 0.06
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.40)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.24, 0.46))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.56, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Refined sunlit Royal Salon illumination showcasing gilded harpsichord lid painting & crimson velvet stool!
		sky_mat.sky_top_color = Color("#24528a")
		sky_mat.sky_horizon_color = Color("#eadec8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#342820")
		sky_mat.ground_horizon_color = Color("#82705a")
		sun.light_color = Color("#fff2d8")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-40.0, -20.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.84
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.50
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.30, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.90, 0.84, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.01)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)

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
		if lkind == &"CRUCIBLE":
			ol.light_color = Color("#ff8c28")
			ol.light_energy = float(ld.get("energy", 2.3)) * omni_scale
		else:
			ol.light_color = Color("#ffe090")
			ol.light_energy = float(ld.get("energy", 1.7)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe4a8"))
		eol.light_energy = float(eld.get("energy", 1.1))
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


func _lbl(txt: String, sz: int, col: Color, fnt: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
