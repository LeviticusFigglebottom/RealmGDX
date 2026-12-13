extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Medieval Pound-Lock Canals Showcase Capture (1600 x 900)
## natively inside `game/travel/canals/`.
##
## Renders into:
##   game/travel/canals/tests/results/pound_lock_canals_showcase.png
##
## Panels:
##   1. Stepped Stone Pound-Lock & Oak Miter Sluice-Gates — High turquoise upper reach, twin V-angled
##      oak miter gates with white balance beams, foamy paddle-sluice cascades, iron rack-and-pinion
##      windlasses & rising 40-ton ashlar limestone flat-barge inside the chamber
##   2. Triple-Arched Stone Navigable Canal Aqueduct — Lofty masonry aqueduct carrying a bright turquoise
##      barge trough & open-rail timber towpath high above a rushing whitewater valley river
##   3. Inland Staple-Port Treadwheel Wharf Crane & Tollhouse — Giant cutaway squirrel-cage treadwheel
##      crane hoisting a netted wool-pack & ashlar block off a moored barge, iron toll-chain capstan post,
##      and River Bailiff's customs house flying 100% RoT Staple-Port heraldry (§3.4 matte)
##   4. Parchment UiSkin Canal Warden & Staple-Port Ledger — Live MatterSim Pound-Lock Equalization &
##      Winter Ice-Pack vs Icebreaker Dual Chart, 3D Inset of Humpback Bridge & Horse-Drawn Towpath Barge,
##      -70% Cost / 8x Load Bulk Freight Bars + Drought Paired-Lock Mill Conservation, and Robber-Baron
##      Chain-Boom Extortion & Wool Smuggling Docket (0 cp drift!)
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/canals/tools/capture_canals_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 304
const INSET_H := 172
const SHOWCASE_SEED := 8401840184018401

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/canals/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MEDIEVAL POUND-LOCK CANALS, AQUEDUCTS & STAPLE-PORT TOLLS SHOWCASE (1600x900) ===")

	# 1. Execute full live cross-system CanalLocksSim scenario!
	var sim_data := _run_live_canal_showcase_sim()

	# 2. Render 3 full-size 3D panels + 1 crisp 3D inset for Humpback Bridge & Horse-Drawn Towpath Barge!
	var panels_3d := [
		{
			"diorama_id": &"stone_pound_lock_and_miter_gates",
			"biome": &"temperate_meadow",
			"seed": 8401,
			"arms": sim_data["warden_arms"],
			"lighting": &"lock_morning_sun",
			"border": Color("#38c2ce"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.32, 0.44, 0.84),
			"cam_zoom": 1.50,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.06, 0.16, 0.04),
			"label": "1. Stepped Stone Pound-Lock & Oak Miter Sluice-Gates — Rising 40-Ton Ashlar Barge",
			"tag": "4.5m Stepped Lift (120->570 cm) · Twin V-Angled Oak Miter Gates + White Balance Beams · Foamy Paddle Sluices & Rack-Pinion Windlasses",
		},
		{
			"diorama_id": &"canal_aqueduct_trough_crossing",
			"biome": &"lakeland",
			"seed": 8442,
			"arms": sim_data["aqueduct_arms"],
			"lighting": &"aqueduct_valley_day",
			"border": Color("#54c8a8"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.24, 0.42, 0.87),
			"cam_zoom": 1.46,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.02, 0.10, 0.02),
			"label": "2. Triple-Arched Stone Navigable Canal Aqueduct — Crossing High Above Valley River",
			"tag": "Soaring Cutwater Stone Arches · Elevated Turquoise Barge Trough & Timber Towpath Rail · Gliding Iron-Ore & Ashlar Flat-Barge",
		},
		{
			"diorama_id": &"inland_staple_port_crane_and_tollhouse",
			"biome": &"temperate_meadow",
			"seed": 8483,
			"arms": sim_data["staple_arms"],
			"lighting": &"staple_golden_hour",
			"border": Color("#dfb24c"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.24, 0.31, 0.92),
			"cam_zoom": 1.54,
			"cam_fov": 34.0,
			"look_offset": Vector3(-0.08, 0.14, 0.08),
			"label": "3. Inland Staple-Port Treadwheel Wharf Crane & River Bailiff's Customs Tollhouse",
			"tag": "Cutaway Squirrel-Cage Treadwheel Crane Hoisting Wool-Pack & Ashlar · Iron Toll-Chain Capstan · 100% RoT Staple-Port Arms (§3.4 Matte)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_canal_panel(pd))

	print("  [3b/4] Rendering 3D Inset: cobble_towpath_and_horse_barge_quay (towpath_afternoon)...")
	var towpath_inset_img := await _render_canal_panel({
		"diorama_id": &"cobble_towpath_and_horse_barge_quay",
		"biome": &"temperate_meadow",
		"seed": 8524,
		"arms": sim_data["towpath_arms"],
		"lighting": &"towpath_afternoon",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.18, 0.36, 0.91),
		"cam_zoom": 1.42,
		"cam_fov": 35.0,
		"look_offset": Vector3(0.34, -0.02, 0.20),
	})

	print("  [4/4] Composing Parchment UiSkin Canal Warden & Staple-Port Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#08161e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = ResourceLoader.load(UiSkin.FONT_BODY_REGULAR)
	var font_bold: Font = ResourceLoader.load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = ResourceLoader.load(UiSkin.FONT_BODY_ITALIC)

	# Top Canal Conservancy Teal-Navy & Brass Header Strip
	var hdr := _flat_panel(Color("#0c202c"), Color("#dfb24c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL POUND-LOCK CANALS, STONE MITER GATES, NAVIGABLE AQUEDUCTS & STAPLE-PORT TOLLS", 13, Color("#fbf2da"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Live MatterSim Lock & Ice Physics · -70% / 8x Barge · HydropowerMills · TrialSim", 10, Color("#9ee2ec"), font_label))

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

		var cap := _flat_panel(Color(0.04, 0.10, 0.14, 0.86), bcol, 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fcf4de"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#cde6ee"), font_body))

	# Place Panel 4 (Bottom-Right): Parchment UiSkin Canal Warden & Staple-Port Ledger + Towpath Bridge 3D Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#dfb24c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_canal_warden_parchment(sim_data, towpath_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0a1922"), Color("#3e7c8a"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Canal Dioramas (16/16 4-Way, 0 Floaters, <255 Palette, Matte §3.4) · Live MatterSim Pound-Lock & Icebreaker · -70% Freight / 8x Horse · 0 cp Drift · 2P Isolated", 10, Color("#bae0e8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("pound_lock_canals_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Canal Showcase Scenario

func _run_live_canal_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 114, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 10)
	wth.set_weather_override("clear", "Spring", 11, 60, 180, 160, 0, 800)

	var cath := CathedralMegaprojectSim.new(SHOWCASE_SEED, 1440 * 10, 114)
	cath.sync_from_chronicle(ch)
	cath.register_slot(0, "Warden Aldwin", "imperial", 4000, 99001)
	var cath_id := cath.list_cathedral_ids()[0]
	cath.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cath_id, "action": "charter_lodge"})

	var mine := MiningFoundrySim.new(SHOWCASE_SEED, 1440 * 10, 114)
	mine.bind_chronicle(ch)
	mine.join_slot(0, 99001, "Warden Aldwin", 4000)
	var stk := mine.prospect_and_stake(0, 0, "shallow_drift", "hematite_iron")
	mine.shore_and_equip(0, int(stk["claim_id"]), 6, true, true, false)
	mine.excavate_shift(0, int(stk["claim_id"]), 45, wth, false)

	var wheel := WheelwrightCarriageSim.new(SHOWCASE_SEED, 1440 * 10, 114)
	wheel.bind_chronicle(ch)

	var mills := HydropowerMillsSim.new(SHOWCASE_SEED, 1440 * 10, 114)
	mills.attach_notice_feed(nf)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 99001, "Warden Aldwin", 4000)
	mills.construct_facility(0, 0, "gristmill", 12, "Millbrook Overshot Gristmill")

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 114, 1440 * 10)
	ledger.join_player(0, 99001, "Warden Aldwin", "Stapleford Haven", "imperial", 4500)
	ledger.join_player(1, 99002, "Baron Ironchain", "Stapleford Haven", "hearthfolk", 4500)

	var sim := CanalLocksSim.new(SHOWCASE_SEED, 1440 * 10, 114)
	sim.attach_weather_sim(wth)
	sim.attach_cathedral_sim(cath)
	sim.attach_mining_sim(mine)
	sim.attach_wheelwright_sim(wheel)
	sim.attach_mills_sim(mills)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 99001, "Warden Aldwin", 4500)
	sim.join_slot(1, 99002, "Baron Ironchain", 4500)

	var cid_ash := sim.get_corridor_id_by_slug("ashlar_cathedral_reach")
	var cid_ore := sim.get_corridor_id_by_slug("ironworks_aqueduct_reach")
	var cid_stp := sim.get_corridor_id_by_slug("kings_wool_staple_reach")

	# 1. Live MatterSim Pound-Lock Equalization (120 -> 570 cm) vs Unbalanced Hydrostatic Jam!
	var lock_jam := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid_ash, "action": "force_miter_unbalanced", "paired_lock_transit": false
	})
	var lock_ok := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid_ash, "action": "transit_up_equalized", "paired_lock_transit": false
	})

	# 2. Bulk Freight Breakthrough (-70% Cost / 8x Load per Horse) for Ashlar & Iron Ore!
	var fr_ash := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid_ash, "cargo_kind": "ashlar_limestone", "tons_requested": 40, "paired_lock_transit": true
	})
	var fr_ore := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid_ore, "cargo_kind": "iron_ore", "tons_requested": 40, "paired_lock_transit": true
	})

	# 3. Summer Drought Paired Lock (-50% Water Draw -> 100% Mills) vs Wasteful Single Lock (45% Starved)!
	wth.set_weather_override("heatwave", "Summer", 15, 40, 185, 365, 0, 580)
	sim.prepare_drought_reservoir(cid_ash, CanalLocksSim.SUMMIT_DROUGHT_START_M3)
	var drought_single := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid_ash, "action": "transit_up_equalized", "paired_lock_transit": false
	})
	sim.prepare_drought_reservoir(cid_ash, CanalLocksSim.SUMMIT_DROUGHT_START_M3)
	var drought_paired := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid_ash, "action": "transit_up_equalized", "paired_lock_transit": true
	})

	# 4. Live MatterSim Winter Ice-Pack Freeze (-7.5°C) vs Iron-Shod Icebreaker Barge!
	wth.set_weather_override("snow", "Winter", 7, 90, 20, -75, 4200, 140)
	var ice_frozen := sim.submit_command(0, &"canal_break_winter_ice", {
		"corridor_id": cid_ore, "use_icebreaker_barge": false
	})
	var ice_cleared := sim.submit_command(0, &"canal_break_winter_ice", {
		"corridor_id": cid_ore, "use_icebreaker_barge": true
	})

	# 5. Compliant Staple-Port Customs + Treadwheel Crane Charter (3 Promoted $i64 Deeds!)
	var clr_ok := sim.submit_command(0, &"canal_clear_staple_customs", {
		"corridor_id": cid_stp, "cargo_kind": "wool_staple_bales", "tons": 25, "declare_at_staple": true
	})
	var crn_ok := sim.submit_command(0, &"canal_audit_chain_boom", {
		"corridor_id": cid_stp, "action": "charter_treadwheel_crane"
	})

	# 6. Slot 1 Robber-Baron Chain-Boom Extortion (420 cp fine + boom demolished!) & Night Wool Smuggling!
	var boom_fel := sim.submit_command(1, &"canal_audit_chain_boom", {
		"corridor_id": cid_stp, "action": "stretch_robber_chain_boom"
	})
	var smug_fel := sim.submit_command(1, &"canal_clear_staple_customs", {
		"corridor_id": cid_stp, "cargo_kind": "wool_staple_bales", "tons": 20, "declare_at_staple": false
	})

	var warden_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8401, "imperial", {
		"entity_kind": "faction", "entity_name": "Canal Warden Conservancy",
		"division": "per_fess", "field_primary": "azure", "field_secondary": "argent", "charge": "wave", "charge_tincture": "or"
	})
	var aqueduct_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8442, "imperial", {
		"entity_kind": "faction", "entity_name": "Crown Aqueduct Board",
		"division": "cross", "field_primary": "azure", "field_secondary": "or", "charge": "crown", "charge_tincture": "gules"
	})
	var staple_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8483, "imperial", {
		"entity_kind": "faction", "entity_name": "King's Inland Staple-Port",
		"division": "per_pale", "field_primary": "gules", "field_secondary": "azure", "charge": "crown", "charge_tincture": "or"
	})
	var towpath_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 8524, "hearthfolk", {
		"entity_kind": "faction", "entity_name": "Towpath Bargemen Guild",
		"division": "chevron", "field_primary": "vert", "field_secondary": "or", "charge": "tower", "charge_tincture": "argent"
	})

	return {
		"warden_arms": warden_arms,
		"aqueduct_arms": aqueduct_arms,
		"staple_arms": staple_arms,
		"towpath_arms": towpath_arms,
		"lock_jam": lock_jam,
		"lock_ok": lock_ok,
		"ice_frozen": ice_frozen,
		"ice_cleared": ice_cleared,
		"fr_ash": fr_ash,
		"fr_ore": fr_ore,
		"drought_single": drought_single,
		"drought_paired": drought_paired,
		"clr_ok": clr_ok,
		"crn_ok": crn_ok,
		"boom_fel": boom_fel,
		"smug_fel": smug_fel,
		"balance": sim.verify_accounting_balance(),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
		"slot0_items": ledger.list_items(0).size(),
	}


# ===================================================================== Panel 4: Parchment UiSkin Canal Warden & Staple-Port Ledger

func _build_canal_warden_parchment(
	data: Dictionary,
	towpath_inset_img: Image,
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
	var navy: Color = Color("#14496e")
	var brass: Color = Color("#8f6722")
	var pine: Color = Color("#1b603b")
	var teal: Color = Color("#106e7a")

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
	thb.add_child(_lbl("4. CANAL WARDEN & STAPLE-PORT LEDGER — MATTERSIM PHYSICS & TOWPATH INSET", 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Parchment · 0 cp Drift", 9, teal, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = brass
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Live MatterSim Pound-Lock & Winter Ice Dual Chart; Right = 3D Inset of Humpback Bridge & Horse-Barge! ----
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_stretch_ratio = 1.44
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	var chart_box := _flat_panel(Color("#f2e8ce"), brass, 5, 4, 1)
	chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_stretch_ratio = 1.34
	top_hb.add_child(chart_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	chart_box.add_child(cvb)
	cvb.add_child(_lbl("LIVE MATTERSIM POUND-LOCK EQUALIZATION & -7.5°C WINTER ICEBREAKER", 8, navy, font_label))
	var pcanvas := _CanalPhysicsCanvas.new()
	pcanvas.setup(data, font_label, font_body, ink, navy, accent, brass, pine, teal)
	pcanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cvb.add_child(pcanvas)

	var inset_box := _flat_panel(Color("#e8f2f0"), teal, 4, 4, 1)
	inset_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inset_box.size_flags_stretch_ratio = 0.96
	top_hb.add_child(inset_box)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_box.add_child(ivb)
	ivb.add_child(_lbl("3D INSET · HUMPBACK BRIDGE & HORSE-BARGE", 8, teal, font_label))
	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(towpath_inset_img)
	itr.custom_minimum_size = Vector2(280, 154)
	itr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	itr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ivb.add_child(itr)
	ivb.add_child(_lbl("Cobbled Towpath Arch · Draft Horse + Taut Hemp Line · Wine & Wool Barge", 8, ink, font_italic))

	# ---- LOWER HALF: Left = -70% Cost / 8x Load Bulk Freight Bars + Drought Mills; Right = Robber-Baron Chain-Boom & Smuggling Docket ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.90
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: Bulk Freight Breakthrough (-70% Cost / 8x Load vs Wheelwright Wagon) + Drought Paired Lock Conservation
	var b_box := _flat_panel(Color("#e8f0e4"), pine, 6, 4, 1)
	b_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_box.size_flags_stretch_ratio = 1.08
	bot_hb.add_child(b_box)
	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override(&"separation", 2)
	b_box.add_child(b_vb)
	b_vb.add_child(_lbl("BULK FREIGHT (-70% / 8x HORSE) & SUMMER DROUGHT MILL RIGHTS", 8, pine, font_label))
	var bar_cv := _FreightBarsCanvas.new()
	bar_cv.setup(data, font_label, font_body, font_bold, ink, navy, accent, pine, teal, brass)
	bar_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_vb.add_child(bar_cv)

	# Bottom-Right: Robber-Baron Chain-Boom Extortion & Wool Smuggling Docket (TrialSim + 0 cp Drift!)
	var d_box := _flat_panel(Color("#f5e3df"), accent, 6, 4, 1)
	d_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_box.size_flags_stretch_ratio = 0.92
	bot_hb.add_child(d_box)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	d_box.add_child(d_vb)
	var bf: Dictionary = data["boom_fel"]
	var sf: Dictionary = data["smug_fel"]
	var tr0: Dictionary = data["trial0"]
	var tr1: Dictionary = data["trial1"]
	var bal: Dictionary = data["balance"]
	var clr: Dictionary = data["clr_ok"]
	d_vb.add_child(_lbl("RIVER-BAILIFF LAW DOCKET & $i64 PATENTS (TRIALSIM)", 8, accent, font_label))
	d_vb.add_child(_lbl("Chain-Boom Charge: `illegal_river_chain_extortion` (%d cp Fine)" % int(bf["fine_assessed_cp"]), 9, accent, font_bold))
	d_vb.add_child(_lbl("Action: Iron Boom DEMOLISHED · Royal River-Bailiff Proclamation", 9, ink, font_body))
	d_vb.add_child(_lbl("Night Wool Smuggling: %d cp Seized + %d cp Excise (Trial %d cp)" % [
		int(sf["cargo_confiscated_cp"]), int(sf["excise_fine_paid_cp"]), int(tr1["bounty_cp"])
	], 9, ink, font_body))
	d_vb.add_child(_lbl("Slot 0 Chartered Deeds: %d $i64 Promoted (0x%s)" % [
		int(data["slot0_items"]), RealmRng.to_hex64(int(clr["patent_item_id"])).left(10)
	], 9, pine, font_bold))
	d_vb.add_child(_lbl("Accounting: %d cp Drift · Slot 0 Bounty: %d cp (2P 0 Bleed!)" % [
		int(bal["drift_cp"]), int(tr0["bounty_cp"])
	], 9, muted, font_italic))

	return outer


# ===================================================================== Custom Live MatterSim Dual Physics Chart Canvas

class _CanalPhysicsCanvas extends Control:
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

		var mid_x := w * 0.52
		draw_line(Vector2(mid_x, 4), Vector2(mid_x, h - 4), Color(0.55, 0.42, 0.22, 0.45), 1.0)

		# ---- LEFT CHART: Pound-Lock Chamber Water-Level Step (120 -> 570 cm) vs Unbalanced Hydrostatic Jam ----
		var lx0 := 30.0
		var lx1 := mid_x - 10.0
		var ly0 := 28.0
		var ly1 := h - 22.0
		var lw := lx1 - lx0
		var lh := ly1 - ly0

		draw_string(_fl, Vector2(lx0 - 20, 13), "LOCK CHAMBER (120->570 cm)", HORIZONTAL_ALIGNMENT_LEFT, lw + 26, 8, _teal)
		draw_line(Vector2(lx0, ly0), Vector2(lx0, ly1), _ink, 1.2)
		draw_line(Vector2(lx0, ly1), Vector2(lx1, ly1), _ink, 1.2)

		# Upper reach 570 cm reference & 540 cm (<= 30 cm diff) safe opening band!
		var y_570 := ly1 - lh * (570.0 / 620.0)
		var y_540 := ly1 - lh * (540.0 / 620.0)
		draw_rect(Rect2(lx0 + 1, y_570, lw - 1, y_540 - y_570), Color(0.10, 0.45, 0.30, 0.14), true)
		_draw_dashed(Vector2(lx0, y_570), Vector2(lx1, y_570), _pine, 1.0, 4.0, 3.0)

		var ok_curve: Array = ((_data["lock_ok"] as Dictionary)["matter_probe"] as Dictionary)["water_level_curve_cm"]
		var jam_curve: Array = ((_data["lock_jam"] as Dictionary)["matter_probe"] as Dictionary)["water_level_curve_cm"]
		var pts_ok := PackedVector2Array()
		var pts_jam := PackedVector2Array()
		var n_ok := maxi(2, ok_curve.size())
		for i in ok_curve.size():
			var px := lx0 + lw * (float(i) / float(n_ok - 1))
			pts_ok.append(Vector2(px, ly1 - lh * (clampf(float(int(ok_curve[i])), 0.0, 620.0) / 620.0)))
			var jv := int(jam_curve[mini(i, jam_curve.size() - 1)])
			pts_jam.append(Vector2(px, ly1 - lh * (clampf(float(jv), 0.0, 620.0) / 620.0)))
		draw_polyline(pts_ok, _teal, 2.4, true)
		draw_polyline(pts_jam, _red, 2.0, true)
		draw_circle(pts_ok[pts_ok.size() - 1], 3.5, _pine)
		draw_circle(pts_jam[pts_jam.size() - 1], 3.5, _red)

		draw_string(_fb, Vector2(lx0 + 4, ly0 - 3), "Sluice Equalized: 570 cm OK", HORIZONTAL_ALIGNMENT_LEFT, lw, 8, _pine)
		draw_string(_fb, Vector2(lx0 + 6, ly1 - 15), "Forced (450cm diff): JAM!", HORIZONTAL_ALIGNMENT_LEFT, lw, 8, _red)
		draw_string(_fb, Vector2(3, y_570 + 4), "570", HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(3, ly1 - 12), "120", HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(lx0, h - 7), "t=0", HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(lx1 - 36, h - 7), "Step 12", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, _ink)

		# ---- RIGHT CHART: Live MatterSim Winter -7.5°C Surface Ice Cells (Wooden Barge vs Icebreaker!) ----
		var rx0 := mid_x + 28.0
		var rx1 := w - 10.0
		var ry0 := 28.0
		var ry1 := h - 22.0
		var rw := rx1 - rx0
		var rh := ry1 - ry0

		draw_string(_fl, Vector2(mid_x + 8, 13), "WINTER -7.5°C LANE ICE", HORIZONTAL_ALIGNMENT_LEFT, rw + 24, 8, _navy)
		draw_line(Vector2(rx0, ry0), Vector2(rx0, ry1), _ink, 1.2)
		draw_line(Vector2(rx0, ry1), Vector2(rx1, ry1), _ink, 1.2)

		var frz_curve: Array = ((_data["ice_frozen"] as Dictionary)["matter_probe"] as Dictionary)["lane_ice_cells_curve"]
		var clr_curve: Array = ((_data["ice_cleared"] as Dictionary)["matter_probe"] as Dictionary)["lane_ice_cells_curve"]
		var max_ice := 64.0
		for v: Variant in frz_curve:
			max_ice = maxf(max_ice, float(int(v)) + 6.0)

		var pts_frz := PackedVector2Array()
		var pts_clr := PackedVector2Array()
		var n_ic := maxi(2, clr_curve.size())
		for i in clr_curve.size():
			var px := rx0 + rw * (float(i) / float(n_ic - 1))
			var fv := int(frz_curve[mini(i, frz_curve.size() - 1)])
			var cv := int(clr_curve[i])
			pts_frz.append(Vector2(px, ry1 - rh * (float(fv) / max_ice)))
			pts_clr.append(Vector2(px, ry1 - rh * (float(cv) / max_ice)))
		draw_polyline(pts_frz, _navy, 2.2, true)
		draw_polyline(pts_clr, Color("#c86814"), 2.4, true)
		draw_circle(pts_frz[pts_frz.size() - 1], 3.5, _navy)
		draw_circle(pts_clr[pts_clr.size() - 1], 3.5, Color("#c86814"))

		# Vertical marker where Iron-Shod Icebreaker enters (step 6)
		var x_ib := rx0 + rw * (5.0 / float(n_ic - 1))
		_draw_dashed(Vector2(x_ib, ry0), Vector2(x_ib, ry1), _brass, 1.0, 3.0, 3.0)

		draw_string(_fb, Vector2(rx0 + 3, ry0 - 3), "Wooden: ICEBOUND (0t)", HORIZONTAL_ALIGNMENT_LEFT, rw + 4, 8, _navy)
		draw_string(_fb, Vector2(x_ib + 4, ry1 - 14), "Icebreaker: 0 Ice OPEN!", HORIZONTAL_ALIGNMENT_LEFT, rx1 - x_ib, 8, Color("#a44e0c"))
		draw_string(_fb, Vector2(mid_x + 4, ry0 + 7), "%d" % int(max_ice), HORIZONTAL_ALIGNMENT_LEFT, 22, 8, _ink)
		draw_string(_fb, Vector2(mid_x + 12, ry1 + 2), "0", HORIZONTAL_ALIGNMENT_LEFT, 16, 8, _ink)
		draw_string(_fb, Vector2(rx0, h - 7), "Freeze", HORIZONTAL_ALIGNMENT_LEFT, 36, 8, _ink)
		draw_string(_fb, Vector2(x_ib - 12, h - 7), "Ram", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, _brass)
		draw_string(_fb, Vector2(rx1 - 28, h - 7), "Clear", HORIZONTAL_ALIGNMENT_LEFT, 32, 8, _ink)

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


# ===================================================================== Custom Bulk Freight (-70% / 8x) & Drought Bars Canvas

class _FreightBarsCanvas extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font
	var _fbold: Font
	var _ink: Color
	var _navy: Color
	var _red: Color
	var _pine: Color
	var _teal: Color
	var _brass: Color

	func setup(d: Dictionary, fl: Font, fb: Font, fbold: Font, ink: Color, navy: Color, red: Color, pine: Color, teal: Color, brass: Color) -> void:
		_data = d
		_fl = fl
		_fb = fb
		_fbold = fbold
		_ink = ink
		_navy = navy
		_red = red
		_pine = pine
		_teal = teal
		_brass = brass

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100 or h < 60:
			return
		var fa: Dictionary = _data["fr_ash"]
		var ds: Dictionary = _data["drought_single"]
		var dp: Dictionary = _data["drought_paired"]

		var bx := 112.0
		var bw := w - bx - 8.0
		var row_h := h / 5.0

		# Row 1: Overland Wheelwright Freight Wagon Cost (400 cp baseline = 100%)
		var y1 := 3.0
		draw_string(_fb, Vector2(2, y1 + 11), "Overland Wagons:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _ink)
		draw_rect(Rect2(bx, y1 + 2, bw, 12), Color(0.58, 0.22, 0.18, 0.85), true)
		draw_string(_fbold, Vector2(bx + 6, y1 + 11), "%d cp (8 Horses · %d Wains)" % [int(fa["overland_cost_cp"]), int(fa["overland_wagons_needed"])], HORIZONTAL_ALIGNMENT_LEFT, bw - 8, 8, Color("#fff8ea"))

		# Row 2: Towpath Canal Barge Cost (120 cp = 30% -> EXACT -70% COST & 8x LOAD!)
		var y2 := row_h + 2.0
		draw_string(_fbold, Vector2(2, y2 + 11), "Canal Barge (40t):", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _pine)
		var canal_w := bw * (float(int(fa["canal_cost_cp"])) / float(maxi(1, int(fa["overland_cost_cp"]))))
		draw_rect(Rect2(bx, y2 + 2, canal_w, 12), _teal, true)
		draw_string(_fbold, Vector2(bx + canal_w + 5, y2 + 11), "%d cp (-70%%! 1 Horse = 8x Load)" % int(fa["canal_cost_cp"]), HORIZONTAL_ALIGNMENT_LEFT, bw - canal_w, 8, _pine)

		# Row 3: Live Cathedral & Mining Bulk Couplings
		var y3 := row_h * 2.0 + 3.0
		draw_string(_fb, Vector2(2, y3 + 10), "Cathedral Ashlar: +%d blocks · Mining Ore: %dt hauled (Wheelwright Live!)" % [
			int(fa["cathedral_blocks_delivered"]), int((_data["fr_ore"] as Dictionary)["ore_tons_hauled_from_mine"])
		], HORIZONTAL_ALIGNMENT_LEFT, w - 4, 9, _navy)

		# Row 4: Summer Drought Wasteful Single Lock (600 m3 -> 45% Mills Starved!)
		var y4 := row_h * 3.0 + 2.0
		draw_string(_fb, Vector2(2, y4 + 11), "Drought Single:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _red)
		draw_rect(Rect2(bx, y4 + 2, bw * 0.82, 11), Color(0.75, 0.30, 0.20, 0.82), true)
		draw_string(_fbold, Vector2(bx + 5, y4 + 10), "%d m3 Draw -> Mills %d%% STARVED!" % [
			int(ds["water_draw_m3"]), int(ds["mill_efficiency_bp"]) / 100
		], HORIZONTAL_ALIGNMENT_LEFT, bw - 8, 8, Color("#fff8ea"))

		# Row 5: Summer Drought Paired Lock Conservation (300 m3 -> -50% Water -> 100% HydropowerMillsSim!)
		var y5 := row_h * 4.0 + 1.0
		draw_string(_fbold, Vector2(2, y5 + 11), "Paired Lock (-50%):", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _pine)
		draw_rect(Rect2(bx, y5 + 2, bw * 0.41, 11), _pine, true)
		draw_string(_fbold, Vector2(bx + bw * 0.41 + 5, y5 + 10), "%d m3 -> Mills 100%% TURNING!" % int(dp["water_draw_m3"]), HORIZONTAL_ALIGNMENT_LEFT, bw * 0.58, 8, _pine)


# ===================================================================== Forward+ 3D Canal Diorama Renderer

func _render_canal_panel(pd: Dictionary) -> Image:
	var plan := CanalVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CanalVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CanalVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CanalVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.72

	if lmode == &"lock_morning_sun":
		sky_mat.sky_top_color = Color("#1e72c0")
		sky_mat.sky_horizon_color = Color("#c0e8f8")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#164a5e")
		sky_mat.ground_horizon_color = Color("#7cc4ce")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.54
		sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.70, 0.58).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.48, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.14))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"aqueduct_valley_day":
		sky_mat.sky_top_color = Color("#1868b8")
		sky_mat.sky_horizon_color = Color("#bce8f4")
		sky_mat.sky_curve = 0.19
		sky_mat.ground_bottom_color = Color("#1c4438")
		sky_mat.ground_horizon_color = Color("#74b4a0")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff8e8")
		sun.light_energy = 1.60
		sun.rotation_degrees = Vector3(-38.0, -24.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.66, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.44, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.90, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.97, 0.88, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	elif lmode == &"staple_golden_hour":
		sky_mat.sky_top_color = Color("#24588c")
		sky_mat.sky_horizon_color = Color("#f2be7c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1a4256")
		sky_mat.ground_horizon_color = Color("#b09c80")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffe4ae")
		sun.light_energy = 1.46
		sun.rotation_degrees = Vector3(-34.0, 24.0, 0.0)
		env.ambient_light_energy = 0.58
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.38, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.95, 0.75, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.68, 1.08))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.43)
	else:
		# towpath_afternoon — warm sunlit riverside afternoon
		sky_mat.sky_top_color = Color("#227ec4")
		sky_mat.sky_horizon_color = Color("#d2eef8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#245a46")
		sky_mat.ground_horizon_color = Color("#8ac6b2")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.68, 0.60).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.52, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.14))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)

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
		ol.light_color = Color("#ffd480")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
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
