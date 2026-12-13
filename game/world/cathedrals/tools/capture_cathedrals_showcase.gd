extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Grand Cathedral Mason Lodges, Limestone Quarries, Flying-Buttress Vaulting,
## Treadwheel Cranes & Multi-Decade Civic Megaprojects (`game/world/cathedrals/`).
##
## Renders into:
##   game/world/cathedrals/tests/results/cathedral_megaproject_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/cathedrals/tools/capture_cathedrals_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7474747474747474

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/cathedrals/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX GRAND CATHEDRAL MASON LODGES, QUARRIES & FLYING-BUTTRESS VAULTING 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live CathedralMegaprojectSim across Chronicle, WeatherClimateSim, ForestryGlassworksSim, CraftGuildSim & MonasticAbbeySim!
	var sim_data := _run_live_cathedral_showcase()
	var arms_lodge: Dictionary = sim_data["arms_lodge"]
	var arms_bishop: Dictionary = sim_data["arms_bishop"]
	var arms_quarry: Dictionary = sim_data["arms_quarry"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"ashlar_limestone_quarry_face",
			"seed": 7401,
			"arms": arms_lodge,
			"arms_bishop": arms_bishop,
			"arms_quarry": arms_quarry,
			"lighting": &"quarry_morning",
			"border": Color("#d4aa54"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.32, 0.35, 0.88),
			"cam_zoom": 1.88,
			"look_offset": Vector3(0.0, -0.04, 0.16),
			"label": "1. Ashlar Limestone Quarry Face — Terraced Cliff, Iron-Wedge Splitting Seams & Shear-Legs Hoist",
			"tag": "Stepped Cream Limestone Benches · Banker-Marked Ashlar Stacks · Heavy Ox-Wain Loading Sled · Chisel Rack & Standard",
		},
		{
			"diorama_id": &"treadwheel_crane_and_scaffolding",
			"seed": 7438,
			"arms": arms_lodge,
			"arms_bishop": arms_bishop,
			"arms_quarry": arms_quarry,
			"lighting": &"cathedral_sunlit",
			"border": Color("#7cb2e8"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.38, 0.25, 0.89),
			"cam_zoom": 2.10,
			"look_offset": Vector3(0.0, 0.56, 0.06),
			"label": "2. Rising Gothic Nave, Putlog Scaffolding & Giant Double-Spoked Treadwheel Crane",
			"tag": "Twin-Rim Spoked Treadwheel Hoisting Limestone Keystone on Taut Hemp Rope · 4-Tier Lashed Scaffolding · Lime Trough",
		},
		{
			"diorama_id": &"flying_buttress_vault_centering",
			"seed": 7475,
			"arms": arms_lodge,
			"arms_bishop": arms_bishop,
			"arms_quarry": arms_quarry,
			"lighting": &"choir_golden_hour",
			"border": Color("#db7052"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.22, 0.24, 0.94),
			"cam_zoom": 1.96,
			"look_offset": Vector3(0.0, 0.32, 0.04),
			"label": "3. Cutaway Choir Bay — Exterior Flying Buttresses, Carved Pinnacles, Vault Centering & Rose Window",
			"tag": "Double-Tier Stone Flyers + Pinnacles (>=149% Margin) · Curved Oak Vault Centering Ribs · Ruby/Cobalt Crown Rose Glass",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Master Mason's Vellum UiSkin Structural Thrust Diagram, Spire Race & Consecration Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#13100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1f1812"), Color("#d4aa54"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — GRAND CATHEDRAL MASON LODGES, LIMESTONE QUARRIES, FLYING-BUTTRESS VAULTING & TREADWHEEL CRANES", 14, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · WeatherClimateSim · ForestryGlassworks · CraftGuild · MonasticAbbey · $i64", 10, Color("#dac49c")))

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Master Mason's Vellum UiSkin Structural Thrust Diagram, Spire Race & Lodge Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4aa54")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_mason_ledger(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b1510"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Masonry Dioramas (4-Way, 0 Floaters, 157/255 Palette, Matte Cloth §3.4) · Lateral-Thrust Vault Physics · Winter Mortar Frost Guard · $i64 Rose Glass + Bourdon Bell (+3000 bp) · 2x Abbey Pilgrims · 0 cp Drift", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("cathedral_megaproject_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live CathedralMegaprojectSim Showcase Scenario

func _run_live_cathedral_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 40)
	weather.set_weather_override("clear", "Spring", 13, 55, 220, 160, 0)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 112, 1440 * 40)
	ledger.join_player(0, 74901, "Master Mason Villard", "Osafell", "imperial", 9000)
	ledger.join_player(1, 74902, "Hubristic Bishop Corvus", "Stonemere", "hearthfolk", 9000)

	var guild := CraftGuildSim.new(SHOWCASE_SEED)
	guild.anchor_guilds_to_chronicle(ch)
	guild.join_slot(0, 74901, "Master Mason Villard", 4000, "imperial")
	var mgid := guild.get_guild_id_by_slug("masons")
	guild.submit_command(0, &"guild_enroll_apprentice", {"guild_id": mgid})

	var forestry := ForestryGlassworksSim.new(SHOWCASE_SEED, 1440 * 40, 112)
	forestry.attach_notice_feed(nf)
	forestry.attach_item_ledger(ledger)
	forestry.attach_weather_sim(weather)
	forestry.bind_chronicle(ch)
	forestry.join_slot(0, 74901, "Master Mason Villard", 4000, "imperial")
	var fcid := forestry.compartment_order[0]
	forestry.submit_command(0, &"forestry_charter_compartment", {"compartment_id": fcid})
	var glass0 := forestry.blow_stained_glass(0, fcid, "ruby", 6, 3, 3, ledger, true)

	var abbey := MonasticAbbeySim.new(SHOWCASE_SEED)
	abbey.attach_subsystems(nf, ledger)
	abbey.sync_from_chronicle(ch)

	var sim := CathedralMegaprojectSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(weather, guild, abbey, nf, ledger, forestry)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Mason Villard", "imperial", 6500, 74901)
	sim.register_slot(1, "Hubristic Bishop Corvus", "hearthfolk", 6500, 74902)

	var cids := sim.list_cathedral_ids()
	var cid0 := cids[0]
	var cid1 := cids[1]

	for pair: Array in [[0, cid0], [1, cid1]]:
		var sl := int(pair[0])
		var cid := int(pair[1])
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "charter_lodge"})
		for _k in 5:
			sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "raise_indulgences"})
		sim.submit_command(sl, &"cathedral_charter_project", {"cathedral_id": cid, "action": "endow_fabric", "amount_cp": 3500})
		sim.submit_command(sl, &"cathedral_quarry_ashlar", {"cathedral_id": cid, "blocks_requested": 330})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_FOUNDATIONS, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "lay_courses"})
		sim.submit_command(sl, &"cathedral_advance_masonry", {"cathedral_id": cid, "target_stage": CathedralMegaprojectSim.STAGE_CHOIR_APSE, "action": "strike_centering"})

	# Deep Winter Freeze (-7.5°C): Slot 0 straw-caps (0 damage), Slot 1 builds uncapped (mortar_frost_spalling -2200 bp)!
	weather.set_weather_override("snow", "Winter", 5, 165, 25, -75, 6800)
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "cap_winter_straw"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})

	# Spring Thaw: Slot 0 engineers 8 Flying Buttress Pairs + 16 Pinnacles -> 52m Consecrated Wonder!
	weather.set_weather_override("clear", "Spring", 13, 55, 220, 160, 0)
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "uncap_winter_straw"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "build_buttresses", "buttress_pairs": 8, "pinnacle_count": 16})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "lay_courses", "target_height_cm": 5200})
	sim.submit_command(0, &"cathedral_advance_masonry", {"cathedral_id": cid0, "target_stage": CathedralMegaprojectSim.STAGE_CROSSING_SPIRE, "action": "strike_centering"})
	var bell0 := sim.mint_compatible_bourdon_bell(0, "Great Bourdon 'Emmanuel' (4200 kg, F#2)", "Osafell Foundry", 4200.0, "F#2", ledger)
	sim.submit_command(0, &"cathedral_install_craftwork", {"cathedral_id": cid0, "install_kind": "rose_window", "item_id": int(glass0["ledger_item_id"])})
	sim.submit_command(0, &"cathedral_install_craftwork", {"cathedral_id": cid0, "install_kind": "bourdon_bell", "item_id": int(bell0["item_id"])})
	var consec0 := sim.submit_command(0, &"cathedral_consecrate_wonder", {"cathedral_id": cid0})

	# Slot 1 skips flying buttresses -> catastrophic vault_centering_collapse!
	sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "lay_courses"})
	var coll1 := sim.submit_command(1, &"cathedral_advance_masonry", {"cathedral_id": cid1, "target_stage": CathedralMegaprojectSim.STAGE_NAVE_FLYING_BUTTRESSES, "action": "strike_centering"})

	var c0 := sim.get_cathedral(cid0)
	var c1 := sim.get_cathedral(cid1)
	var lb := sim.get_spire_race_leaderboard()
	var acct := sim.audit_copper_accounting()

	return {
		"cath0": c0,
		"cath1": c1,
		"leaderboard": lb,
		"arms_lodge": c0["arms"],
		"arms_bishop": c1["arms"],
		"arms_quarry": sim.get_cathedral(cids[2])["arms"],
		"cathedral_count": int(sync_r.get("cathedral_count", 6)),
		"realm_count": int(sync_r.get("realm_count", 3)),
		"rose_hex": RealmRng.to_hex64(int(glass0["ledger_item_id"])),
		"bell_hex": RealmRng.to_hex64(int(bell0["item_id"])),
		"charter_hex": RealmRng.to_hex64(int(consec0["charter_item_id"])),
		"pilgrims_before": int(consec0["pilgrims_before"]),
		"pilgrims_after": int(consec0["pilgrims_after"]),
		"coll1_thrust": int(coll1["thrust_kn_bp"]),
		"coll1_cap": int(coll1["capacity_kn_bp"]),
		"coll1_margin": int(coll1["safety_margin_bp"]),
		"coll1_injured": int(coll1["injured_masons"]),
		"acct": acct,
	}


# ===================================================================== Panel 4: Master Mason's Vellum UiSkin Ledger

func _build_uiskin_mason_ledger(data: Dictionary, w: int, h: int) -> PanelContainer:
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

	# 1. Illuminated Master Mason Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. MASTER MASON'S GOTHIC THRUST DIAGRAM, 5-STAGE SPIRE RACE & CONSECRATION LEDGER"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1b"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 52m Wonder · S1 Collapse", Color("#1e3e6e"), Color("#f4ecdc")))

	# 2. Upper Row: Left = Gothic Lateral-Thrust Structural Cross-Section Diagram; Right = 5-Stage Spire Race Elevation Chart!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var c0: Dictionary = data["cath0"]
	var c1: Dictionary = data["cath1"]

	var thrust_canvas := _GothicThrustDiagram.new(
		int(c0["thrust_kn_bp"]),
		int(c0["capacity_kn_bp"]),
		int(c0["safety_margin_bp"]),
		int(data["coll1_thrust"]),
		int(data["coll1_cap"]),
		int(data["coll1_margin"]),
		ink,
		muted
	)
	thrust_canvas.custom_minimum_size = Vector2(368, 214)
	top_hb.add_child(thrust_canvas)

	var race_canvas := _SpireRaceElevationChart.new(
		data["leaderboard"] as Array,
		int(c0["cathedral_id"]),
		int(c1["cathedral_id"]),
		ink,
		muted
	)
	race_canvas.custom_minimum_size = Vector2(388, 214)
	top_hb.add_child(race_canvas)

	# 3. Bottom Ledger Row: Left = Winter Frost Guard & Collapse Telemetry; Right = Cross-Craft $i64 & Consecration Accounting!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(bot_hb)

	var left_box := _vellum_card(Color("#efe4ca"), Color("#b89a66"))
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.custom_minimum_size = Vector2(368, 122)
	bot_hb.add_child(left_box)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 2)
	left_box.add_child(lvb)
	lvb.add_child(_lbl("WEATHER FROST GUARD & VAULT CENTERING TELEMETRY", 10, Color("#6a1b1b")))
	lvb.add_child(_lbl("• S0 Master Mason: -7.5°C Straw-Thatch Cap -> 0 Spalling (Stab 10000 bp)", 10, Color("#1b5828")))
	lvb.add_child(_lbl("• S0 Engineering: 8 Flyer Pairs + 16 Pinnacles -> 52m, Margin 149.8%", 10, Color("#1b5828")))
	lvb.add_child(_lbl("• S1 Rival Bishop: Uncapped -7.5°C -> mortar_frost_spalling (-2200 bp)", 10, Color("#8c1e22")))
	lvb.add_child(_lbl("• S1 Unbuttressed 38m Nave -> vault_centering_collapse (%d injured, 0 bleed)" % int(data["coll1_injured"]), 10, Color("#8c1e22")))
	lvb.add_child(_lbl("• CraftGuild Banker-Mark: %s · Chronicle: %d Sees / %d Realms" % [
		String(c0["banker_mark_code"]), int(data["cathedral_count"]), int(data["realm_count"])
	], 10, ink))

	var right_box := _vellum_card(Color("#efe4ca"), Color("#b89a66"))
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.custom_minimum_size = Vector2(388, 122)
	bot_hb.add_child(right_box)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 2)
	right_box.add_child(rvb)
	var acct: Dictionary = data["acct"]
	rvb.add_child(_lbl("GRAND CONSECRATION TE DEUM & CROSS-CRAFT $i64 LEDGER", 10, Color("#1e3e6e")))
	rvb.add_child(_lbl("• Forestry Rose Glass ($i64): 0x%s (+1500 bp)" % String(data["rose_hex"]), 10, ink))
	rvb.add_child(_lbl("• Belfry Bourdon Bell ($i64): 0x%s (+1500 bp -> +3000 bp)" % String(data["bell_hex"]), 10, ink))
	rvb.add_child(_lbl("• Lodge Charter ($i64): 0x%s (CONSECRATED_WONDER)" % String(data["charter_hex"]), 10, Color("#1b5828")))
	rvb.add_child(_lbl("• MonasticAbbey Pilgrims: %d -> %d/day (2x) · Prestige: %d bp" % [
		int(data["pilgrims_before"]), int(data["pilgrims_after"]), int(c0["wonder_prestige_bp"])
	], 10, Color("#6a1b1b")))
	rvb.add_child(_lbl("• Zero-Drift Copper Audit: Grants %d · Wages %d · Drift = %d cp" % [
		int(acct["patron_grants_cp"]), int(acct["wages_paid_cp"]), int(acct["total_drift_cp"])
	], 10, Color("#1b5828")))

	# 4. Illuminated 5-Stage Construction Milestone Ribbon Strip
	var rib_hb := HBoxContainer.new()
	rib_hb.add_theme_constant_override(&"separation", 4)
	root_vb.add_child(rib_hb)
	for st_row: Array in [
		["1. FOUNDATIONS (6m)", Color("#4e5a44")],
		["2. CHOIR APSE (22m)", Color("#3a5c6e")],
		["3. NAVE + FLYERS (38m)", Color("#2a5478")],
		["4. CROSSING SPIRE (52m)", Color("#1f6b3a")],
		["5. CONSECRATED WONDER", Color("#8a5c14")],
	]:
		var pill := _pill(String(st_row[0]), st_row[1] as Color, Color("#fbf4e2"))
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rib_hb.add_child(pill)

	return outer


class _GothicThrustDiagram extends Control:
	var _t0: int
	var _c0: int
	var _m0: int
	var _t1: int
	var _c1: int
	var _m1: int
	var _ink: Color
	var _muted: Color

	func _init(p_t0: int, p_c0: int, p_m0: int, p_t1: int, p_c1: int, p_m1: int, p_ink: Color, p_muted: Color) -> void:
		_t0 = p_t0
		_c0 = p_c0
		_m0 = p_m0
		_t1 = p_t1
		_c1 = p_c1
		_m1 = p_m1
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf3e0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#b89a66"), false, 1.5)
		draw_string(font, Vector2(7, 13), "GOTHIC LATERAL-THRUST CROSS-SECTION (kN_bp)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		# Subtle drafting grid lines
		for gx in range(24, int(w) - 10, 24):
			draw_line(Vector2(gx, 18), Vector2(gx, h - 38), Color("#e6dac0"), 1.0)
		for gy in range(28, int(h) - 38, 24):
			draw_line(Vector2(8, gy), Vector2(w - 8, gy), Color("#e6dac0"), 1.0)

		var base_y := h - 42.0
		var mid_x := w * 0.50
		var nave_hw := 44.0
		var wall_w := 14.0
		var pier_x_l := mid_x - nave_hw - 62.0
		var pier_x_r := mid_x + nave_hw + 44.0

		# Ground plinth line
		draw_line(Vector2(14, base_y), Vector2(w - 14, base_y), Color("#5c4a3a"), 2.0)

		# Inner Nave Walls (left & right)
		draw_rect(Rect2(mid_x - nave_hw - wall_w, base_y - 110, wall_w, 110), Color("#d6cab2"), true)
		draw_rect(Rect2(mid_x - nave_hw - wall_w, base_y - 110, wall_w, 110), _ink, false, 1.2)
		draw_rect(Rect2(mid_x + nave_hw, base_y - 110, wall_w, 110), Color("#d6cab2"), true)
		draw_rect(Rect2(mid_x + nave_hw, base_y - 110, wall_w, 110), _ink, false, 1.2)

		# Pointed Gothic Ribbed Vault Arch spanning the nave
		var prev_l := Vector2(mid_x - nave_hw, base_y - 96)
		var prev_r := Vector2(mid_x + nave_hw, base_y - 96)
		for step in range(1, 13):
			var t := float(step) / 12.0
			var lx := lerpf(mid_x - nave_hw, mid_x, t)
			var rx := lerpf(mid_x + nave_hw, mid_x, t)
			var ay := base_y - 96.0 - sin(t * PI * 0.5) * 44.0
			draw_line(prev_l, Vector2(lx, ay), Color("#4a3a28"), 2.6)
			draw_line(prev_r, Vector2(rx, ay), Color("#4a3a28"), 2.6)
			prev_l = Vector2(lx, ay)
			prev_r = Vector2(rx, ay)
		# Crossing spirelet outline above vault apex
		draw_line(Vector2(mid_x - 10, base_y - 140), Vector2(mid_x, base_y - 166), Color("#8a6626"), 1.8)
		draw_line(Vector2(mid_x + 10, base_y - 140), Vector2(mid_x, base_y - 166), Color("#8a6626"), 1.8)

		# LEFT SIDE: PROPERLY BUTTRESSED (Slot 0 — SAFE 149.8%!)
		draw_rect(Rect2(pier_x_l, base_y - 104, 18, 104), Color("#cbbda2"), true)
		draw_rect(Rect2(pier_x_l, base_y - 104, 18, 104), _ink, false, 1.2)
		# Heavy Stone Pinnacle atop Left Outer Pier
		var pin_pts := PackedVector2Array([
			Vector2(pier_x_l + 2, base_y - 104),
			Vector2(pier_x_l + 16, base_y - 104),
			Vector2(pier_x_l + 9, base_y - 144),
		])
		draw_colored_polygon(pin_pts, Color("#e4d8be"))
		draw_polyline(PackedVector2Array([pin_pts[0], pin_pts[1], pin_pts[2], pin_pts[0]]), _ink, 1.2)
		# Double-Tier Flying Buttress Arch Flyers on Left!
		for fy: float in [base_y - 98.0, base_y - 72.0]:
			draw_line(Vector2(mid_x - nave_hw - wall_w, fy), Vector2(pier_x_l + 18, fy + 22.0), Color("#b8a88a"), 6.0)
			draw_line(Vector2(mid_x - nave_hw - wall_w, fy - 3.0), Vector2(pier_x_l + 18, fy + 19.0), _ink, 1.2)
			draw_line(Vector2(mid_x - nave_hw - wall_w, fy + 3.0), Vector2(pier_x_l + 18, fy + 25.0), _ink, 1.2)
		# Green Safe Force Resultant Arrows (Outward Thrust -> Downward into Pier!)
		_draw_arrow(Vector2(mid_x - nave_hw + 4, base_y - 98), Vector2(pier_x_l + 14, base_y - 76), Color("#1b6b36"), 2.2)
		_draw_arrow(Vector2(pier_x_l + 9, base_y - 142), Vector2(pier_x_l + 9, base_y - 96), Color("#1e4e8c"), 2.2)
		_draw_arrow(Vector2(pier_x_l + 9, base_y - 74), Vector2(pier_x_l + 9, base_y - 8), Color("#1b6b36"), 2.4)
		draw_string(font, Vector2(12, base_y - 146), "PINNACLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e4e8c"))
		draw_string(font, Vector2(12, base_y - 135), "GRAVITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e4e8c"))
		draw_string(font, Vector2(12, base_y - 122), "+416 kN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e4e8c"))
		var m0_tenths := (_m0 + 5) / 10
		var m1_tenths := (_m1 + 5) / 10
		draw_string(font, Vector2(12, base_y - 16), "SAFE %d.%d%%" % [m0_tenths / 10, m0_tenths % 10], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1b6b36"))

		# RIGHT SIDE: UNBUTTRESSED (Slot 1 — COLLAPSE 65.5%!)
		# Red Lateral Thrust Bursting Outward through unbuttressed wall!
		_draw_arrow(Vector2(mid_x + nave_hw - 4, base_y - 98), Vector2(pier_x_r + 18, base_y - 98), Color("#b01e22"), 2.8)
		# Red fracture zig-zag crack on right wall
		var crack := PackedVector2Array([
			Vector2(mid_x + nave_hw + 4, base_y - 106),
			Vector2(mid_x + nave_hw + 11, base_y - 90),
			Vector2(mid_x + nave_hw + 3, base_y - 72),
			Vector2(mid_x + nave_hw + 12, base_y - 54),
		])
		draw_polyline(crack, Color("#b01e22"), 2.2)
		draw_string(font, Vector2(mid_x + nave_hw + 22, base_y - 112), "NO FLYERS!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b01e22"))
		draw_string(font, Vector2(mid_x + nave_hw + 22, base_y - 84), "THRUST > CAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b01e22"))
		draw_string(font, Vector2(mid_x + nave_hw + 22, base_y - 72), "COLLAPSE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b01e22"))
		draw_string(font, Vector2(mid_x + nave_hw + 22, base_y - 16), "MARGIN %d.%d%%" % [m1_tenths / 10, m1_tenths % 10], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b01e22"))

		# Bottom engineering summary lines
		draw_string(font, Vector2(7, h - 22), "Slot 0 (52m Buttressed): Thrust %d.%02d kN vs Cap %d.%02d kN -> SAFE (%d bp)" % [
			_t0 / 100, _t0 % 100, _c0 / 100, _c0 % 100, _m0
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1b6b36"))
		draw_string(font, Vector2(7, h - 9), "Slot 1 (38m Unbuttressed): Thrust %d.%02d kN vs Cap %d.%02d kN -> COLLAPSED" % [
			_t1 / 100, _t1 % 100, _c1 / 100, _c1 % 100
		], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b01e22"))

	func _draw_arrow(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		draw_line(a, b, col, width)
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var head := PackedVector2Array([b, b - dir * 7.0 + perp * 3.8, b - dir * 7.0 - perp * 3.8])
		draw_colored_polygon(head, col)


class _SpireRaceElevationChart extends Control:
	var _rows: Array
	var _cid0: int
	var _cid1: int
	var _ink: Color
	var _muted: Color

	func _init(p_rows: Array, p_cid0: int, p_cid1: int, p_ink: Color, p_muted: Color) -> void:
		_rows = p_rows
		_cid0 = p_cid0
		_cid1 = p_cid1
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf3e0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#b89a66"), false, 1.5)
		draw_string(font, Vector2(7, 13), "5-STAGE RIVAL BISHOPRIC SPIRE RACE ELEVATION CHART (cm / m)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		# Vertical elevation scale bars up to 56m
		var plot_l := 36.0
		var plot_r := w - 12.0
		var plot_t := 26.0
		var plot_b := h - 48.0
		var plot_h := plot_b - plot_t
		var max_cm := 5600.0

		for m_tick: int in [0, 20, 40, 52]:
			var ty := plot_b - (float(m_tick * 100) / max_cm) * plot_h
			draw_string(font, Vector2(5, ty + 3), "%dm" % m_tick, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)
		draw_line(Vector2(plot_l, plot_b), Vector2(plot_r, plot_b), _ink, 1.4)
		draw_line(Vector2(plot_l, plot_t), Vector2(plot_l, plot_b), _ink, 1.4)

		# Always show Slot 0 (#1 Wonder), top 3 NPC rivals, AND Slot 1 (Collapsed Rival) for crystal-clear 2P Spire Race!
		var display_rows: Array = []
		var row_s1: Dictionary = {}
		for rv in _rows:
			var r: Dictionary = rv
			if int(r["cathedral_id"]) == _cid1:
				row_s1 = r
			elif display_rows.size() < 4:
				display_rows.append(r)
		if not row_s1.is_empty():
			display_rows.append(row_s1)

		var show_n := display_rows.size()
		var slot_w := (plot_r - plot_l - 12.0) / float(maxi(1, show_n))
		for i in range(show_n):
			var r: Dictionary = display_rows[i]
			var cid := int(r["cathedral_id"])
			var h_cm := int(r["height_cm"])
			var col := Color("#746b5e")
			var role_tag := "NPC"
			if cid == _cid0:
				col = Color("#1f6b3a")
				role_tag = "S0 #1"
			elif cid == _cid1:
				col = Color("#a82226")
				role_tag = "S1 FAIL"

			var bx := plot_l + 8.0 + float(i) * slot_w
			var bw := minf(48.0, slot_w - 14.0)
			var bh := maxf(8.0, (float(h_cm) / max_cm) * plot_h)
			var by := plot_b - bh

			# Cathedral spire silhouette bar + pointed Gothic spire finial triangle (or jagged collapse edge for S1)!
			if cid == _cid1:
				# Dashed ghost bar up to 38m showing collapsed height!
				var ghost_h := (3800.0 / max_cm) * plot_h
				var ghost_y := plot_b - ghost_h
				draw_rect(Rect2(bx, ghost_y, bw, ghost_h - bh), Color(0.68, 0.14, 0.16, 0.16), true)
				draw_rect(Rect2(bx, ghost_y, bw, ghost_h - bh), Color("#b02024"), false, 1.0)
				draw_rect(Rect2(bx, by, bw, bh), col, true)
				draw_rect(Rect2(bx, by, bw, bh), _ink, false, 1.0)
				draw_string(font, Vector2(bx + 1, ghost_y - 3), "38->22m", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#9a1a1e"))
			else:
				draw_rect(Rect2(bx, by + 10.0, bw, maxf(2.0, bh - 10.0)), col, true)
				var spire_tri := PackedVector2Array([
					Vector2(bx, by + 10.0),
					Vector2(bx + bw, by + 10.0),
					Vector2(bx + bw * 0.5, by),
				])
				draw_colored_polygon(spire_tri, col.lightened(0.16))
				draw_rect(Rect2(bx, by + 10.0, bw, maxf(2.0, bh - 10.0)), _ink, false, 1.0)
				draw_string(font, Vector2(bx + 2, by - 3), "%d.%dm" % [h_cm / 100, (h_cm % 100) / 10], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.25))

			var sname := String(r["settlement_name"]).substr(0, 9)
			draw_string(font, Vector2(bx - 1, plot_b + 11), sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_string(font, Vector2(bx + 2, plot_b + 22), role_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.15))

		# Reference elevation threshold lines & pill-backed labels drawn cleanly on top!
		var ry48 := plot_b - (4800.0 / max_cm) * plot_h
		draw_line(Vector2(plot_l, ry48), Vector2(plot_r, ry48), Color("#1e4e8c"), 1.1)
		draw_rect(Rect2(plot_r - 82.0, ry48 - 11.0, 80.0, 10.0), Color("#faf3e0"), true)
		draw_string(font, Vector2(plot_r - 80.0, ry48 - 3.0), "48m Wonder Cert", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1e4e8c"))

		var ry28 := plot_b - (2800.0 / max_cm) * plot_h
		draw_line(Vector2(plot_l, ry28), Vector2(plot_r, ry28), Color("#c27b26"), 1.1)
		draw_rect(Rect2(plot_r - 150.0, ry28 + 2.0, 76.0, 10.0), Color("#faf3e0"), true)
		draw_string(font, Vector2(plot_r - 148.0, ry28 + 10.0), "28m Thrust Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b56414"))

		draw_string(font, Vector2(7, h - 9), "5 Stages: FOUNDATIONS (6m) -> CHOIR (22m) -> NAVE (38m) -> SPIRE (52m) -> WONDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := CathedralWorksVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_bishop": pd["arms_bishop"],
		"arms_quarry": pd["arms_quarry"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + CathedralWorksVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := CathedralWorksVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"quarry_morning":
		# Crisp golden-morning limestone quarry sun against cool azure sky so cream limestone cliff pops!
		sky_mat.sky_top_color = Color("#194684")
		sky_mat.sky_horizon_color = Color("#b8d2ea")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#363129")
		sky_mat.ground_horizon_color = Color("#b8d2ea")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 1.40
		sun.rotation_degrees = Vector3(-36.0, 38.0, 0.0)
		fill.light_color = Color("#8ebae8")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
		env.ambient_light_energy = 0.72
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.30
		env.glow_bloom = 0.025
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.59, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.70, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"cathedral_sunlit":
		# Deep azure medieval sky silhouetting the giant wooden Double-Spoked Treadwheel Crane & Gothic Nave!
		sky_mat.sky_top_color = Color("#173e78")
		sky_mat.sky_horizon_color = Color("#c8d8e8")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#34302a")
		sky_mat.ground_horizon_color = Color("#c8d8e8")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 1.42
		sun.rotation_degrees = Vector3(-34.0, -34.0, 0.0)
		fill.light_color = Color("#92bce8")
		fill.light_energy = 0.52
		fill.rotation_degrees = Vector3(-20.0, 142.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.44, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.30, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.76, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Dramatic Vespers golden-twilight illuminating the exterior Flying Buttresses & glowing Ruby/Cobalt Rose Window!
		sky_mat.sky_top_color = Color("#12244a")
		sky_mat.sky_horizon_color = Color("#d89862")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#241e18")
		sky_mat.ground_horizon_color = Color("#d89862")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffdca6")
		sun.light_energy = 1.12
		sun.rotation_degrees = Vector3(-28.0, 30.0, 0.0)
		fill.light_color = Color("#7da2dc")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-18.0, -144.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.42
		env.glow_bloom = 0.035
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 1.78)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.48, 0.79).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.20, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.54, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
			ol.light_color = Color("#ff8a30")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"STAINED":
			ol.light_color = Color("#ffd498")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#ffdc84")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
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


func _vellum_card(bg: Color, border: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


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
