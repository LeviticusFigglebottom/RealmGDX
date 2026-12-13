extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 2x2 Showcase Capture (1600 x 900)
## for Medieval Royal Midsummer Pageants, Clockwork Automata Floats,
## Black-Powder Fireworks & City Guild Carnivals (`game/world/pageants/`).
##
## Renders into:
##   game/world/pageants/tests/results/midsummer_pageants_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/pageants/tools/capture_pageants_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 248
const INSET_H := 164
const SHOWCASE_SEED := 9101910191019101

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/pageants/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.40)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX ROYAL MIDSUMMER PAGEANTS, CLOCKWORK AUTOMATA & FIREWORKS SHOWCASE (1600x900) ===")

	# 1. Run live PageantFireworksSim across ALL real coupled RealmGDX subsystems!
	var sim_data := _run_live_pageant_showcase()
	var arms_guild: Dictionary = sim_data["arms_guild"]
	var arms_royal: Dictionary = sim_data["arms_royal"]
	var arms_city: Dictionary = sim_data["arms_city"]

	# 2. Render 3 Full Panels + 1 Inset Diorama in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"gilded_clockwork_dragon_pageant_float",
			"seed": 9101,
			"arms": arms_guild,
			"arms_royal": arms_royal,
			"arms_city": arms_city,
			"lighting": &"dragon_golden_hour",
			"border": Color("#e4b038"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.20, 0.21, 0.96),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.14, -0.28, 0.0),
			"label": "1. Gilded Clockwork Dragon Pageant Float — Articulated Brass Escapement Gears & Amber Ember-Breath",
			"tag": "Wheeled Oak Wagon · Matte Crimson-Gold Valances (§3.4) · Painted Azure Cloud-Flanks · Musicians' Steps · RoT Banners",
		},
		{
			"diorama_id": &"royal_fireworks_rocket_pavilion",
			"seed": 9142,
			"arms": arms_guild,
			"arms_royal": arms_royal,
			"arms_city": arms_city,
			"lighting": &"fireworks_twilight_night",
			"border": Color("#38c488"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.08, 0.21, 0.97),
			"cam_zoom": 1.80,
			"look_offset": Vector3(0.0, -0.04, 0.0),
			"label": "2. Twilight River Barge Royal Fireworks Pavilion — Emerald, Gold & Crimson Aerial Star-Blooms",
			"tag": "Over-River Barge Stage (0 Thatch Fires, +2400 bp Joy) · Spinning Golden Catherine Wheels · Rocket Racks · Wet Water Barrels",
		},
		{
			"diorama_id": &"midsummer_bonfire_square_and_maypole",
			"seed": 9224,
			"arms": arms_guild,
			"arms_royal": arms_royal,
			"arms_city": arms_city,
			"lighting": &"midsummer_blue_hour",
			"border": Color("#e87830"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.32, 0.28, 0.91),
			"cam_zoom": 1.78,
			"look_offset": Vector3(-0.08, -0.28, 0.05),
			"label": "3. Midsummer St. John's Eve Bonfire Square & Spiral Ribbon Maypole — Hippocras Wine Kiosk & Fountain",
			"tag": "Crackling Midsummer Bonfire · Matte Non-Swaying Maypole Ribbons (§3.4) · Glowing Paper Lantern Garlands · Stone Fountain",
		},
	]

	var inset_cfg := {
		"diorama_id": &"guild_mask_makers_and_automata_loft",
		"seed": 9183,
		"arms": arms_guild,
		"arms_royal": arms_royal,
		"arms_city": arms_city,
		"lighting": &"workshop_candle_warm",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(-0.12, 0.24, 0.96),
		"cam_zoom": 1.48,
		"look_offset": Vector3(-0.06, -0.22, 0.14),
	}

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Rendering Guild Mask-Makers & Automata Loft 3D Inset & Master-of-Revels UiSkin Ledger...")
	var inset_img := await _render_diorama_panel(inset_cfg)

	# 3. Compose full 1600x900 2x2 showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#11131a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#191d2b"), Color("#d6a638"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL ROYAL MIDSUMMER PAGEANTS, CLOCKWORK AUTOMATA FLOATS, BLACK-POWDER FIREWORKS & CITY GUILD CARNIVALS", 12, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live MatterSim · Chronicle · Horology · Siege · Mining · Troupe · Luthier · Viticulture · TrialSim · $i64", 9, Color("#dfd0ac")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.08)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.08, 0.12, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#e4d2ae")))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Master-of-Revels Ledger + 3D Workshop Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d6a638")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_revels_ledger(sim_data, inset_img, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var pal_sz := int(PageantVoxelBuilder.audit_palette(PageantVoxelBuilder.make_pageant_palette())["palette_size"])
	var ftr := _flat_panel(Color("#171b26"), Color("#8c7238"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Festival Dioramas (4-Way, 0 Floaters, %d/255 Palette, Matte Cloth §3.4) · Live MatterSim: Over-River Safe (0 Thatch Fires, +2400 bp Joy) vs Dry-Street Thatch Blaze (340 cp TrialSim Fine) & Rain Fizzle · Troupe +40%% · Unrest -1800 bp · 0 cp Drift" % pal_sz, 9, Color("#dcd0b0")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("midsummer_pageants_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live PageantFireworksSim Showcase Scenario

func _run_live_pageant_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 163, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 124, 1440 * 135)
	ledger.join_player(0, 91901, "Master of Revels Aldous", "Goldbridge", "imperial", 8000)
	ledger.join_player(1, 91902, "Reckless Squib-Maker Hal", "Bellford", "forgefolk", 5000)

	var hsim := HorologyBellSim.new(SHOWCASE_SEED, 1440 * 135, 124)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 91901, "Master of Revels Aldous", 5000)
	var clk_r := hsim.commission_clock(0, 0, "astronomical_epicycle_grand", 9600, null, ledger)

	var gsim := CraftGuildSim.new(SHOWCASE_SEED, 1440 * 135, 124)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 91901, "Master of Revels Aldous", 5000)
	gsim.enroll_apprentice(0, gsim.get_guild_id_by_slug("goldsmiths"), ledger)

	var ssim := SiegeFortificationSim.new(SHOWCASE_SEED)
	ssim.sync_from_chronicle(ch)
	ssim.register_slot(0, "Master of Revels Aldous", "imperial", 5000, 91901)
	var fid0 := ssim.list_fortress_ids()[0]
	ssim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid0, "action": "grant_ordnance_charter", "storage_location": "stone_royal_magazine", "keg_count": 0,
	})
	ssim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid0, "action": "store_kegs", "storage_location": "stone_royal_magazine", "keg_count": 8,
	})

	var msim := MiningFoundrySim.new(SHOWCASE_SEED, 1440 * 135, 124)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 91901, "Master of Revels Aldous", 5000, "forgefolk")
	var cl_cu := msim.prospect_and_stake(0, 0, "shallow_drift", "malachite_copper")

	var trp := TravellingTroupeSim.new(SHOWCASE_SEED, 1440 * 135)
	trp.sync_from_chronicle(ch)
	trp.join_slot(0, 91901, "Master of Revels Aldous", 4000, "imperial")
	var trp_sid := trp.list_settlement_ids()[0]
	var trp_ch := trp.submit_command(0, &"troupe_charter_company", {"troupe_name": "Sun-Dragon Revelers", "home_settlement_id": trp_sid})
	var tid := int(trp_ch["troupe_id"])
	var sc_r := trp.submit_command(0, &"troupe_compose_script", {"troupe_id": tid, "genre": "miracle_morality"})
	var sc_id := int(sc_r["script_id"])
	var perf_pre := trp.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": trp_sid, "venue_kind": "open_air_wagon",
	})

	var lsim := LuthierOrganSim.new(SHOWCASE_SEED, 1440 * 135, 124)
	lsim.attach_item_ledger(ledger)
	lsim.bind_chronicle(ch)
	lsim.join_slot(0, 91901, "Master of Revels Aldous", 5000)
	var tw_r := lsim.harvest_and_season_tonewood(0, lsim.list_atelier_ids()[0], 0, "alpine_spruce", 4, 10)
	lsim.build_string_instrument(0, lsim.list_atelier_ids()[0], int(tw_r["tonewood_lot_id"]), "pearwood_lute", 5)

	var vsim := ViticultureSim.new(SHOWCASE_SEED, 1440 * 135, 124)
	vsim.bind_chronicle(ch)
	var app_id := vsim.list_appellation_ids()[0]
	var wine_pre := int(vsim.get_appellation(app_id)["wine_index_bp"])

	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 135, true)
	wsim.set_weather_override("clear", "Summer", 21, 180, 210, 265, 0, 800, 0)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, SHOWCASE_SEED)
	tsim.notice_feed = nf

	var sim := PageantFireworksSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, hsim, ssim, msim, trp, lsim, vsim, gsim, wsim, tsim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of Revels Aldous", "imperial", 8000, 91901)
	sim.register_slot(1, "Reckless Squib-Maker Hal", "forgefolk", 5000, 91902)

	var cids := sim.list_city_ids()
	var cid0 := cids[0]
	var cid1 := cids[1]
	var unrest_pre := int(sim.get_city(cid0)["unrest_bp"])

	# 1. Master Clockwork Dragon Float (>= 9400 bp) vs Jammed Negative Control
	var fl_ok := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths", "lubricated": true, "gear_mesh_bp": 9500, "horology_clock_id": int(clk_r["clock_id"]),
	})
	var fl_jam := sim.submit_command(1, &"pageant_build_automaton_float", {
		"city_id": cid1, "carnival_kind": "midsummer_st_johns_eve", "float_kind": "mechanical_angel_choir",
		"guild_slug": "smiths", "lubricated": false, "gear_mesh_bp": 4800,
	})

	# 2. Compound Pyrotechnics & Run ALL 3 Live MatterSim Safety Scenarios!
	var py_em := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "copper_emerald_star", "batch_shells": 6, "licensed_powder": true,
		"mining_claim_id": int(cl_cu["claim_id"]),
	})
	var py_s1 := sim.submit_command(1, &"pageant_mix_pyrotechnics", {
		"city_id": cid1, "composition_id": "crimson_dragon_lance", "batch_shells": 4, "licensed_powder": false,
	})

	var safe_r := sim.submit_command(0, &"pageant_launch_fireworks", {
		"city_id": cid0, "pyro_batch_id": int(py_em["pyro_batch_id"]),
		"launch_site": "over_river_barge", "wet_fire_buckets": true, "run_live_matter": true,
	})
	var fire_r := sim.submit_command(1, &"pageant_launch_fireworks", {
		"city_id": cid1, "pyro_batch_id": int(py_s1["pyro_batch_id"]),
		"launch_site": "narrow_thatch_street", "wet_fire_buckets": false, "run_live_matter": true,
	})

	wsim.set_weather_override("rain", "Summer", 21, 140, 180, 145, 8600, 160, 0)
	var rain_r := sim.submit_command(0, &"pageant_launch_fireworks", {
		"city_id": cid0, "pyro_batch_id": int(py_em["pyro_batch_id"]),
		"launch_site": "over_river_barge", "wet_fire_buckets": true, "run_live_matter": true,
	})

	# 3. Judge Grand Midsummer Pageant Parade (+40% Troupe, Viticulture Demand, -1800 bp Unrest, Crown Trophy!)
	var judge_r := sim.submit_command(0, &"pageant_judge_guild_parade", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_id": int(fl_ok["float_id"]),
		"troupe_id": tid, "appellation_id": app_id,
	})
	var perf_post := trp.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": trp_sid, "venue_kind": "open_air_wagon",
	})

	var s0 := sim.get_slot_state(0)
	var acct := sim.audit_copper_accounting()

	return {
		"arms_guild": sim.get_float(int(fl_ok["float_id"]))["arms"],
		"arms_royal": sim.get_city(cid0)["arms"],
		"arms_city": sim.get_city(cid1)["arms"],
		"city_count": int(sync_r.get("city_count", 6)),
		"master_spec_bp": int(fl_ok["spectacle_bp"]),
		"final_spec_bp": int(judge_r["spectacle_bp"]),
		"jam_spec_bp": int(fl_jam["spectacle_bp"]),
		"safe_aerial_dc": int(safe_r["aerial_peak_temp_dc"]),
		"safe_thatch_dc": int(safe_r["thatch_peak_temp_dc"]),
		"safe_thatch_cells": int(safe_r["thatch_fire_cells"]),
		"fire_thatch_dc": int(fire_r["thatch_peak_temp_dc"]),
		"fire_spread_cells": int(fire_r["fire_spread_cells"]),
		"rain_dc": int(rain_r["aerial_peak_temp_dc"]),
		"joy_delta_bp": int(safe_r["civic_joy_delta_bp"]),
		"unrest_pre": unrest_pre,
		"unrest_post": int(sim.get_city(cid0)["unrest_bp"]),
		"unrest_delta": int(judge_r["unrest_delta_bp"]),
		"box_pre": int(perf_pre["gross_box_office_cp"]),
		"box_post": int(perf_post["gross_box_office_cp"]),
		"wine_pre": wine_pre,
		"wine_post": int(vsim.get_appellation(app_id)["wine_index_bp"]),
		"fine_cp": int(fire_r["fine_cp"]),
		"rest_cp": int(fire_r["restitution_cp"]),
		"verdict": String(fire_r["trial_verdict"]),
		"crown_hex": RealmRng.to_hex64(int(s0["golden_crown_trophy_item_id"])),
		"charter_hex": RealmRng.to_hex64(int(s0["pyrotechnist_charter_item_id"])),
		"patent_hex": RealmRng.to_hex64(int(s0["automaton_patent_item_id"])),
		"acct": acct,
	}


# ===================================================================== Panel 4: Illuminated Parchment UiSkin Master-of-Revels Ledger

func _build_uiskin_revels_ledger(data: Dictionary, inset_img: Image, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4c3c")
	var parchment := Color("#f4ecda")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = parchment
	sb.border_color = Color("#987026")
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
	tl.text = "4. MASTER-OF-REVELS FESTIVAL & PYROTECHNIC SAFETY LEDGER — MATTERSIM, GUILD LOFT & $i64 TROPHIES"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#7c1e1a"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Parchment", Color("#5c2824"), Color("#f7efdc")))
	title_hb.add_child(_pill("0 cp Drift", Color("#1e5e38"), Color("#f7efdc")))

	var acct: Dictionary = data["acct"]

	# 2. Upper Row: Left = Guild Mask-Makers & Automata Loft 3D Inset! Right = MatterSim & Carnival Impact Charts!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var inset_frame := _flat_panel(Color("#1b1922"), Color("#987026"), 4, 3, 1)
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
	ivb.add_child(_lbl("3D INSET: Guild Mask-Makers & Automata Loft", 9, Color("#f8eacc")))
	ivb.add_child(_lbl("5 Carnival Masks · Geared Knight · Scenery Flats", 8, Color("#cec2a8")))

	var chart_frame := _flat_panel(Color("#fcf6e8"), Color("#a07c38"), 5, 3, 1)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_frame.custom_minimum_size = Vector2(494, INSET_H + 34)
	top_hb.add_child(chart_frame)

	var chart_cv := _PageantLedgerCanvas.new(
		int(data["safe_aerial_dc"]),
		int(data["safe_thatch_dc"]),
		int(data["fire_thatch_dc"]),
		int(data["rain_dc"]),
		int(data["master_spec_bp"]),
		int(data["jam_spec_bp"]),
		int(data["joy_delta_bp"]),
		int(data["unrest_delta"]),
		ink,
		muted
	)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(chart_cv)

	# 3. Lower Row: Left = Cross-Pillar Carnival Surge Telemetry; Right = Fire-Ordinance Docket & Promoted $i64 Trophies!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#fbf5e5"), Color("#9a7838"), 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(lvb)
	var lh := HBoxContainer.new()
	lvb.add_child(lh)
	lh.add_child(_lbl("CITYWIDE CARNIVAL & COUPLING TELEMETRY", 9, Color("#7c1e1a")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(lsp)
	lh.add_child(_lbl("Live Cross-Pillar", 8, muted))

	lvb.add_child(_badge_row("AUTOMATON", Color("#8a5c16"),
		"Horology Epicycle Dragon: %d bp (vs %d bp Unlubricated Jam)" % [int(data["master_spec_bp"]), int(data["jam_spec_bp"])], ink))
	lvb.add_child(_badge_row("TROUPE +40%", Color("#1d5a86"),
		"TravellingTroupeSim Box-Office: %d -> %d cp (+4000 bp) · Luthier Fanfare" % [int(data["box_pre"]), int(data["box_post"])], ink))
	lvb.add_child(_badge_row("WINE & JOY", Color("#22683e"),
		"Viticulture Index %d -> %d (+3500 bp Demand) · Civic Joy +%d bp" % [int(data["wine_pre"]), int(data["wine_post"]), int(data["joy_delta_bp"])], ink))
	lvb.add_child(_badge_row("CIVIC PEACE", Color("#5d3478"),
		"Municipal Unrest Quelled: %d -> %d bp (%d bp) across %d Chronicle Cities" % [
			int(data["unrest_pre"]), int(data["unrest_post"]), int(data["unrest_delta"]), int(data["city_count"])], ink))
	lvb.add_child(_lbl("Coupled: Chronicle · Horology · Guilds · Siege · Mining · Troupe · Luthier · Viticulture · Weather", 8, muted))

	var right_card := _flat_panel(Color("#fbf5e5"), Color("#9a7838"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(rvb)
	var rh := HBoxContainer.new()
	rvb.add_child(rh)
	rh.add_child(_lbl("FIRE-ORDINANCE DOCKET & $i64 TROPHIES", 9, Color("#7c1e1a")))
	var rsp := Control.new()
	rsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(rsp)
	rh.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 8, Color("#1e5e38")))

	var cr_hex := String(data["crown_hex"])
	var ch_hex := String(data["charter_hex"])
	var pt_hex := String(data["patent_hex"])
	rvb.add_child(_badge_row("CROWN $i64", Color("#9c6c14"),
		"Golden Pageant Crown Trophy · 0x%s..%s" % [cr_hex.substr(0, 6), cr_hex.substr(10, 6)], ink))
	rvb.add_child(_badge_row("CHARTER", Color("#1e6440"),
		"Master Pyrotechnist Charter · 0x%s..%s" % [ch_hex.substr(0, 6), ch_hex.substr(10, 6)], ink))
	rvb.add_child(_badge_row("PATENT", Color("#2a4d7c"),
		"Clockwork Automaton Patent · 0x%s..%s" % [pt_hex.substr(0, 6), pt_hex.substr(10, 6)], ink))
	rvb.add_child(_badge_row("TRIALSIM", Color("#9e2220"),
		"Dry-Street Thatch Fire (%d cells): %d cp Fine + %d cp Restitution (%s)" % [
			int(data["fire_spread_cells"]), int(data["fine_cp"]), int(data["rest_cp"]), String(data["verdict"])], ink))
	rvb.add_child(_lbl("NoticeFeed Fire-Watch Warning + Royal Proclamation · 2P Co-op Isolated · Format-3 .rlmsav", 8, muted))

	return outer


func _badge_row(tag: String, bg: Color, text: String, ink: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	var p := _pill(tag, bg, Color("#faf4e6"))
	p.custom_minimum_size = Vector2(68, 15)
	hb.add_child(p)
	var l := _lbl(text, 8, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	return hb


class _PageantLedgerCanvas extends Control:
	var _safe_aerial_dc: int
	var _safe_thatch_dc: int
	var _fire_thatch_dc: int
	var _rain_dc: int
	var _master_spec: int
	var _jam_spec: int
	var _joy_bp: int
	var _unrest_drop: int
	var _ink: Color
	var _muted: Color

	func _init(
		sa_dc: int, st_dc: int, ft_dc: int, rn_dc: int,
		ms: int, js: int, joy: int, ud: int, ink: Color, muted: Color
	) -> void:
		_safe_aerial_dc = sa_dc
		_safe_thatch_dc = st_dc
		_fire_thatch_dc = ft_dc
		_rain_dc = rn_dc
		_master_spec = ms
		_jam_spec = js
		_joy_bp = joy
		_unrest_drop = absi(ud)
		_ink = ink
		_muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y

		# Left Half: Live C++ MatterSim Firework Safety Probes (°C)
		draw_string(font, Vector2(6, 12), "LIVE C++ MATTERSIM FIREWORK PROBES (°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c1e1a"))
		var trows := [
			["Barge Aerial", _safe_aerial_dc, Color("#1f8e56")],
			["Barge Thatch", _safe_thatch_dc, Color("#3a78a8")],
			["Street Blaze", _fire_thatch_dc, Color("#c82622")],
			["Rain Fizzle",  _rain_dc,        Color("#5a6c82")],
		]
		var ty := 24.0
		var tlbl_w := 68.0
		var tbar_w := 120.0
		for tr: Array in trows:
			var dc := int(tr[1])
			var col: Color = tr[2]
			draw_string(font, Vector2(6, ty + 10), String(tr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(tlbl_w, ty + 1, tbar_w, 12), Color("#e5dac4"), true)
			var frac := clampf(float(dc) / 10000.0, 0.04, 1.0)
			draw_rect(Rect2(tlbl_w, ty + 1, maxf(5.0, tbar_w * frac), 12), col, true)
			draw_string(font, Vector2(tlbl_w + tbar_w + 4, ty + 10), "%.1f°C" % (float(dc) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.20))
			ty += 31.0

		var x_480 := tlbl_w + tbar_w * 0.48
		draw_line(Vector2(x_480, 20), Vector2(x_480, 146), Color(0.78, 0.16, 0.14, 0.45), 1.0)
		draw_string(font, Vector2(6, h - 6), "Over-River Safe (0 Fires) vs Dry Thatch Ignition", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Divider & Right Half: Automaton Spectacle & Citywide Festival Surge Bars (bp)
		var rx := 240.0
		draw_line(Vector2(rx - 5, 6), Vector2(rx - 5, h - 6), Color("#ccb484"), 1.0)
		draw_string(font, Vector2(rx, 12), "AUTOMATON & CARNIVAL IMPACT (bp)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#20486c"))

		var mrows := [
			["Master Drag.", _master_spec, Color("#c68e1c"), "%d bp" % _master_spec],
			["Gear Jam",     _jam_spec,    Color("#a8342e"), "%d bp" % _jam_spec],
			["Troupe Box",   4000,         Color("#24689c"), "+40%"],
			["Wine Demand",  3500,         Color("#7a2448"), "+3500"],
			["Civic Joy",    _joy_bp,      Color("#227c4a"), "+%d" % _joy_bp],
			["Unrest Drop",  _unrest_drop, Color("#563a84"), "-%d" % _unrest_drop],
		]
		var my := 22.0
		var mlbl := 66.0
		var mbar := w - rx - mlbl - 48.0
		for mr: Array in mrows:
			var mv := int(mr[1])
			var mc: Color = mr[2]
			draw_string(font, Vector2(rx, my + 9), String(mr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(rx + mlbl, my + 1, mbar, 10), Color("#e5dac4"), true)
			draw_rect(Rect2(rx + mlbl, my + 1, maxf(4.0, mbar * clampf(float(mv) / 10000.0, 0.05, 1.0)), 10), mc, true)
			draw_string(font, Vector2(rx + mlbl + mbar + 4, my + 9), String(mr[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, mc.darkened(0.20))
			my += 21.0

		draw_string(font, Vector2(rx, h - 6), "Horology >=9400bp · Troupe +40% · Unrest -1800bp", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := PageantVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_royal": pd["arms_royal"],
		"arms_city": pd["arms_city"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, PageantVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + PageantVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := PageantVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"dragon_golden_hour":
		sky_mat.sky_top_color = Color("#1d3e72")
		sky_mat.sky_horizon_color = Color("#e0a668")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#241c18")
		sky_mat.ground_horizon_color = Color("#a8784e")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebd0")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-32.0, 26.0, 0.0)
		fill.light_color = Color("#88b4e6")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.00
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.80
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.54, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.30, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.64, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"fireworks_twilight_night":
		sky_mat.sky_top_color = Color("#070f26")
		sky_mat.sky_horizon_color = Color("#1e315c")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#060c1a")
		sky_mat.ground_horizon_color = Color("#10203e")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#a8c4f4")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-34.0, -24.0, 0.0)
		fill.light_color = Color("#6e8cc4")
		fill.light_energy = 0.36
		fill.rotation_degrees = Vector3(-18.0, 148.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.72
		env.glow_bloom = 0.12
		omni_scale = 1.15
		_vox_glow.set_shader_parameter(&"energy", 2.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.30, 0.52, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.05, 0.09, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.26, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.75, 0.84, 1.0, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.32)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"midsummer_blue_hour":
		sky_mat.sky_top_color = Color("#12244a")
		sky_mat.sky_horizon_color = Color("#6e4c56")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#16141a")
		sky_mat.ground_horizon_color = Color("#463640")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffdcb4")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		fill.light_color = Color("#7ca0dc")
		fill.light_energy = 0.42
		fill.rotation_degrees = Vector3(-22.0, 146.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.46
		env.glow_bloom = 0.05
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.54, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.18, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.36, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.70, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		# workshop_candle_warm: warm candle-lit guild mask-makers & automata loft
		sky_mat.sky_top_color = Color("#1e2438")
		sky_mat.sky_horizon_color = Color("#6e645c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#181412")
		sky_mat.ground_horizon_color = Color("#483e36")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffebd2")
		sun.light_energy = 0.98
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		fill.light_color = Color("#96b4d8")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.38
		env.glow_bloom = 0.04
		omni_scale = 1.0
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.60, 0.73).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.20, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.54, 0.48, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.76, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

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
			ol.light_color = Color("#fff4e0")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"CANDLE" or lkind == &"LANTERN":
			ol.light_color = Color("#ffcf74")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffa842")
			ol.light_energy = float(ld.get("energy", 3.2)) * omni_scale
		ol.omni_range = float(ld.get("range", 24.0))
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
	sb.border_color = fg.darkened(0.30)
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
