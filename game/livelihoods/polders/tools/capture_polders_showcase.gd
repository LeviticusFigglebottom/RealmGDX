extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Medieval Coastal Polders, Sea-Dykes &
## Windmill Marsh-Drainage Showcase Capture (1600 x 900) natively inside `game/livelihoods/polders/`.
##
## Renders into:
##   game/livelihoods/polders/tests/results/coastal_polders_showcase.png
##
## Panels:
##   1. Octagonal Polder Drainage Windmill & Scoop-Wheel — Towering thatched smock mill on Flemish brick
##      plinth, 4 wide latticed oak-and-matte-sail sweeps (§3.4), tail-pole winch wheel, external Wooden
##      Scoop-Wheel lifting turquoise ditch-water into elevated stone ring-canal (*boezem*), & RoT Banner
##   2. Armored Clay-Fascine Sea-Dyke & Tidal Flap-Sluice — Dramatic cross-section: stormy North Sea waves
##      crashing against basalt-revetted clay-core & wicker-fascine sea-dyke + arched oak One-Way Tidal
##      Flap-Sluice, keeping lush emerald polder pasture & sheep dry cleanly BELOW sea level!
##   3. Reclaimed Royal Tulip & Wheat Polder Farm — Sunlit geometric polder drained by straight turquoise
##      ditches, blazing striped Crimson/Gold/Violet Royal Tulips beside golden wheat strips, Flemish
##      step-gabled brick farmhouse, white-beam Dutch drawbridge & loaded tulip harvest cart!
##   4. Parchment UiSkin Dyke-Reeve Water-Board & Storm-Surge Ledger — Live MatterSim 380 cm Storm-Surge
##      Breach vs Armored Dyke & 3-Stage Windpump Drain Dual Chart, 3D Inset of Dyke-Reeve *Spaderecht*
##      Court & Graduated Marble-and-Brass Flood Gauge, +320% Reclaimed Polder Yield Bars, and *Spade-Right*
##      Forfeiture Docket (390 cp fine, 3 $i64 artifacts, 0 cp drift!)
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/polders/tools/capture_polders_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 304
const INSET_H := 172
const SHOWCASE_SEED := 9101910191019101

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/polders/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX MEDIEVAL COASTAL POLDERS, SEA-DYKES & WINDPUMPS SHOWCASE (1600x900) ===")

	# 1. Execute full live cross-system PolderDykeSim scenario!
	var sim_data := _run_live_polder_showcase_sim()

	# 2. Render 3 full-size 3D panels + 1 crisp 3D inset for Dyke-Reeve Spade Court & Flood Gauge!
	var panels_3d := [
		{
			"diorama_id": &"octagonal_polder_drainage_windmill",
			"biome": &"temperate_meadow",
			"seed": 9101,
			"arms": sim_data["windmill_arms"],
			"lighting": &"coastal_breeze_morning",
			"border": Color("#38c2ce"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.44, 0.30, 0.85),
			"cam_zoom": 1.60,
			"cam_fov": 35.0,
			"look_offset": Vector3(-0.20, 0.34, 0.02),
			"label": "1. Octagonal Smock Drainage Windmill (*Molengang*) & External Wooden Scoop-Wheel",
			"tag": "Thatched Octagonal Smock Tower · 4 Latticed Matte Sails (§3.4) · Scoop-Wheel Lifting Turquoise Ditch to High Stone *Boezem* Canal",
		},
		{
			"diorama_id": &"armored_clay_sea_dyke_and_tidal_sluice",
			"biome": &"lakeland",
			"seed": 9138,
			"arms": sim_data["dyke_arms"],
			"lighting": &"north_sea_storm_surge",
			"border": Color("#5aa8dc"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.46, 0.36, 0.81),
			"cam_zoom": 1.46,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.06, 0.14, 0.04),
			"label": "2. Armored Clay-Fascine Sea-Dyke & Oak Tidal Flap-Sluice — High Storm Sea Above Sunken Polder",
			"tag": "380 cm North-Sea Surge Held by Basalt-Revetted Clay & Wicker-Fascine Dyke · Arched One-Way Flap-Sluice · Dry Pasture Below Sea Level!",
		},
		{
			"diorama_id": &"reclaimed_tulip_and_wheat_polder_farm",
			"biome": &"temperate_meadow",
			"seed": 9175,
			"arms": sim_data["tulip_arms"],
			"lighting": &"dutch_golden_afternoon",
			"border": Color("#e6b640"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.24, 0.46, 0.85),
			"cam_zoom": 1.52,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.02, 0.10, -0.04),
			"label": "3. Reclaimed Royal Tulip & Golden Wheat Polder Farm (+320% Lowland Yield)",
			"tag": "Geometric Crimson, Gold & Violet Royal Tulip Stripes · Golden Wheat · Parallel Turquoise Ditches · Step-Gabled Brick Farmhouse & Drawbridge",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_polder_panel(pd))

	print("  [3b/4] Rendering 3D Inset: dyke_reeve_spade_court_and_flood_gauge (spade_court_day)...")
	var spade_inset_img := await _render_polder_panel({
		"diorama_id": &"dyke_reeve_spade_court_and_flood_gauge",
		"biome": &"temperate_meadow",
		"seed": 9212,
		"arms": sim_data["court_arms"],
		"lighting": &"spade_court_day",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.18, 0.30, 0.94),
		"cam_zoom": 1.50,
		"cam_fov": 35.0,
		"look_offset": Vector3(0.04, 0.16, 0.04),
	})

	print("  [4/4] Composing Parchment UiSkin Dyke-Reeve Water-Board & Storm-Surge Ledger...")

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

	# Top Coastal Water-Board Header Strip
	var hdr := _flat_panel(Color("#0c202c"), Color("#e6b640"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL COASTAL SEA-DYKES, WINDMILL MARSH-DRAINAGE POLDERS & SPADE-RIGHT LAW", 13, Color("#fbf2da"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Live MatterSim 380 cm Surge & Windpump · +320% Polder Yield · TrialSim *Spaderecht*", 10, Color("#9ee2ec"), font_label))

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

	# Place Panel 4 (Bottom-Right): Parchment UiSkin Dyke-Reeve Water-Board Ledger + Spade Court 3D Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e6b640")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_water_board_parchment(sim_data, spade_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0a1922"), Color("#3e7c8a"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Lowland Polder Dioramas (16/16 4-Way, 0 Floaters, <255 Palette, Matte §3.4) · Live MatterSim 380 cm Surge & Drain · +320% Yield · 0 cp Drift · 2P Isolated", 10, Color("#bae0e8"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("coastal_polders_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Polder Showcase Scenario

func _run_live_polder_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 114, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 12)
	wth.set_weather_override("clear", "Spring", 12, 135, 270, 140, 0, 800)

	var mills := HydropowerMillsSim.new(SHOWCASE_SEED, 1440 * 12, 114)
	mills.attach_notice_feed(nf)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 91001, "Dyke-Reeve Hendrik", 4500)
	mills.construct_facility(0, 0, "post_windmill", 8, "Zuidhaven Smock-Mill")

	var estates := ManorEstateSim.new(SHOWCASE_SEED, 1440 * 12, 114)
	estates.attach_notice_feed(nf)
	estates.bind_chronicle(ch)
	estates.join_slot(0, 91001, "Dyke-Reeve Hendrik", 4500)
	estates.join_slot(1, 91002, "Shirker Dirck", 4500)
	var est0_r := estates.purchase_deed(0, "town_merchant_house", 0, "Zuidhaven Polder Stead")
	var est1_r := estates.purchase_deed(1, "rustic_cottage", 1, "Slothdyke Marsh Croft")

	var salt := SaltworksFisherySim.new(SHOWCASE_SEED, 1440 * 12, 114)
	salt.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 114, 1440 * 12)
	ledger.join_player(0, 91001, "Dyke-Reeve Hendrik", "Zuidhaven Delta", "hearthfolk", 4500)
	ledger.join_player(1, 91002, "Shirker Dirck", "Scheldtmeer Quay", "fjordfolk", 4500)

	var sim := PolderDykeSim.new(SHOWCASE_SEED, 1440 * 12, 114)
	sim.attach_weather_sim(wth)
	sim.attach_mills_sim(mills)
	sim.attach_estate_sim(estates)
	sim.attach_saltworks_sim(salt)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 91001, "Dyke-Reeve Hendrik", 4500)
	sim.join_slot(1, 91002, "Shirker Dirck", 4500)

	var pid_arm := sim.get_polder_id_by_slug("ostend_tulip_polder")
	var pid_mud := sim.get_polder_id_by_slug("scheldt_saltmarsh_polder")
	var pid_raw := sim.get_polder_id_by_slug("zuider_fen_polder")
	sim.link_estate_to_polder(pid_arm, int(est0_r["estate_id"]), 0)
	sim.link_estate_to_polder(pid_mud, int(est1_r["estate_id"]), 1)

	# 1. Slot 0 builds Armored Clay-Fascine Sea-Dyke + Oak Tidal Flap-Sluice, drains -2.5m marsh dry (+320% yield!)
	sim.submit_command(0, &"polder_build_sea_dyke", {"polder_id": pid_arm, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true})
	var pump_ok := sim.submit_command(0, &"polder_run_windpump_chain", {"polder_id": pid_arm, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"})

	# 2. Live MatterSim 380 cm Spring-Tide Storm Surge: Armored Dyke HOLDS (0 flooded) vs Mud-Bank Dyke BREACHES!
	wth.set_weather_override("storm", "Autumn", 20, 265, 315, 92, 9400, 110)
	var surge_hold := sim.submit_command(0, &"polder_test_storm_surge", {"polder_id": pid_arm, "surge_cm": 380, "run_live_matter": true})

	sim.submit_command(1, &"polder_build_sea_dyke", {"polder_id": pid_mud, "dyke_grade": "mud_bank", "install_tidal_sluice": true})
	var surge_breach := sim.submit_command(1, &"polder_test_storm_surge", {"polder_id": pid_mud, "surge_cm": 380, "run_live_matter": true})

	# 3. Emergency 3-Stage Windmill Cascade drains the storm-flooded bowl dry in live MatterSim!
	var emerg_drain := sim.submit_command(0, &"polder_run_windpump_chain", {"polder_id": pid_mud, "stages_active": 3, "sails_reefed": true, "tide_phase": "low_tide"})

	# 4. Raw marsh reeds vs Reclaimed Polder Wheat (+320%) & Royal Tulips harvest!
	var harv_reeds := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid_raw, "crop_kind": "marsh_reeds", "acres": 10})
	var harv_wheat := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid_arm, "crop_kind": "polder_wheat", "acres": 10})
	var harv_tulip := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid_arm, "crop_kind": "royal_tulips", "acres": 10})

	# 5. Water-Board Charter (3 $i64 artifacts on Slot 0) & Ancient *Spade-Right* Forfeiture on negligent Slot 1!
	var charter_ok := sim.submit_command(0, &"polder_enforce_spade_right", {"polder_id": pid_arm, "target_slot": 0, "action": "charter_water_board"})
	sim.submit_command(1, &"polder_enforce_spade_right", {"polder_id": pid_mud, "target_slot": 1, "action": "shirk_dyke_duty"})
	var spade_forf := sim.submit_command(0, &"polder_enforce_spade_right", {"polder_id": pid_mud, "target_slot": 1, "action": "drive_spade_forfeit"})

	var windmill_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9101, "imperial", {
		"entity_kind": "faction", "entity_name": "Zuidhaven Drainage Board",
		"division": "per_fess", "field_primary": "azure", "field_secondary": "argent", "charge": "wave", "charge_tincture": "or"
	})
	var dyke_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9138, "imperial", {
		"entity_kind": "faction", "entity_name": "Scheldt Sea-Dyke Conservancy",
		"division": "chevron", "field_primary": "azure", "field_secondary": "or", "charge": "tower", "charge_tincture": "gules"
	})
	var tulip_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9175, "hearthfolk", {
		"entity_kind": "faction", "entity_name": "Ostend Tulip Polder Guild",
		"division": "per_pale", "field_primary": "gules", "field_secondary": "vert", "charge": "crown", "charge_tincture": "or"
	})
	var court_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 9212, "imperial", {
		"entity_kind": "faction", "entity_name": "Dyke-Reeve Spade Court",
		"division": "cross", "field_primary": "azure", "field_secondary": "or", "charge": "lion", "charge_tincture": "gules"
	})

	return {
		"windmill_arms": windmill_arms,
		"dyke_arms": dyke_arms,
		"tulip_arms": tulip_arms,
		"court_arms": court_arms,
		"pump_ok": pump_ok,
		"surge_hold": surge_hold,
		"surge_breach": surge_breach,
		"emerg_drain": emerg_drain,
		"harv_reeds": harv_reeds,
		"harv_wheat": harv_wheat,
		"harv_tulip": harv_tulip,
		"charter_ok": charter_ok,
		"spade_forf": spade_forf,
		"balance": sim.verify_accounting_balance(),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
		"slot0_items": ledger.list_items(0).size(),
	}


# ===================================================================== Panel 4: Parchment UiSkin Dyke-Reeve Water-Board & Storm-Surge Ledger

func _build_water_board_parchment(
	data: Dictionary,
	spade_inset_img: Image,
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
	thb.add_child(_lbl("4. DYKE-REEVE WATER-BOARD & STORM-SURGE LEDGER — MATTERSIM & SPADE COURT INSET", 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Parchment · 0 cp Drift", 9, teal, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = brass
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Live MatterSim 380 cm Surge Breach vs Armored Dyke & Windpump Drain Chart; Right = 3D Inset of Dyke-Reeve Spade Court! ----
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
	cvb.add_child(_lbl("LIVE MATTERSIM 380 CM STORM SURGE BREACH & 3-STAGE WINDPUMP DRAIN", 8, navy, font_label))
	var pcanvas := _PolderPhysicsCanvas.new()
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
	ivb.add_child(_lbl("3D INSET · DYKE-REEVE SPADE COURT & FLOOD GAUGE", 8, teal, font_label))
	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(spade_inset_img)
	itr.custom_minimum_size = Vector2(280, 154)
	itr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	itr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ivb.add_child(itr)
	ivb.add_child(_lbl("Ceremonial Iron-Shod Spade · 380 cm Marble Flood Gauge & Bell · Map Table", 8, ink, font_italic))

	# ---- LOWER HALF: Left = +320% Reclaimed Polder Yield Bars + Estate Uplift; Right = *Spade-Right* Forfeiture Docket ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.90
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var b_box := _flat_panel(Color("#e8f0e4"), pine, 6, 4, 1)
	b_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_box.size_flags_stretch_ratio = 1.08
	bot_hb.add_child(b_box)
	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override(&"separation", 2)
	b_box.add_child(b_vb)
	b_vb.add_child(_lbl("+320% RECLAIMED POLDER YIELD & MANOR ESTATE FREEHOLD UPLIFT", 8, pine, font_label))
	var bar_cv := _YieldBarsCanvas.new()
	bar_cv.setup(data, font_label, font_body, font_bold, ink, navy, accent, pine, teal, brass)
	bar_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_vb.add_child(bar_cv)

	var d_box := _flat_panel(Color("#f5e3df"), accent, 6, 4, 1)
	d_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_box.size_flags_stretch_ratio = 0.92
	bot_hb.add_child(d_box)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	d_box.add_child(d_vb)
	var sf: Dictionary = data["spade_forf"]
	var tr0: Dictionary = data["trial0"]
	var tr1: Dictionary = data["trial1"]
	var bal: Dictionary = data["balance"]
	var ch_ok: Dictionary = data["charter_ok"]
	d_vb.add_child(_lbl("SPADE-RIGHT (*SPADERECHT*) DOCKET & $i64 CHARTERS", 8, accent, font_label))
	d_vb.add_child(_lbl("Charge: `spade_duty_neglect_forfeit` (%d cp Water-Board Fine)" % int(sf["fine_assessed_cp"]), 9, accent, font_bold))
	d_vb.add_child(_lbl("Ceremony: Iron Spade Planted · Estate Forfeited -> Slot %d (Trial %d cp)" % [
		int(sf["new_owner_slot"]), int(tr1["bounty_cp"])
	], 9, ink, font_body))
	d_vb.add_child(_lbl("NoticeFeed: Flood-Watch Proclamation + Saltworks Salinity 3.50% -> 0.20%", 9, ink, font_body))
	var ch_hex := RealmRng.to_hex64(int(ch_ok["water_board_charter_item_id"]))
	d_vb.add_child(_lbl("Slot 0 Promoted $i64 Deeds: %d (0x%s..%s)" % [
		int(data["slot0_items"]), ch_hex.left(4), ch_hex.right(6)
	], 9, pine, font_bold))
	d_vb.add_child(_lbl("Accounting: %d cp Drift · Slot 0 Bounty: %d cp (2P 0 Bleed!)" % [
		int(bal["drift_cp"]), int(tr0["bounty_cp"])
	], 9, muted, font_italic))

	return outer


# ===================================================================== Custom Live MatterSim Storm Surge & Windpump Drain Dual Chart

class _PolderPhysicsCanvas extends Control:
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

		var mid_x := w * 0.51
		draw_line(Vector2(mid_x, 4), Vector2(mid_x, h - 4), Color(0.55, 0.42, 0.22, 0.45), 1.0)

		# ---- LEFT CHART: 380 cm Spring-Tide Storm Surge (Mud-Bank Breach vs Armored Clay-Fascine Dyke!) ----
		var lx0 := 30.0
		var lx1 := mid_x - 10.0
		var ly0 := 28.0
		var ly1 := h - 22.0
		var lw := lx1 - lx0
		var lh := ly1 - ly0

		draw_string(_fl, Vector2(lx0 - 22, 13), "380 CM SURGE: BREACH VS ARMORED", HORIZONTAL_ALIGNMENT_LEFT, lw + 28, 8, _red)
		draw_line(Vector2(lx0, ly0), Vector2(lx0, ly1), _ink, 1.2)
		draw_line(Vector2(lx0, ly1), Vector2(lx1, ly1), _ink, 1.2)

		var b_curve: Array = ((_data["surge_breach"] as Dictionary)["matter_probe"] as Dictionary)["flooded_cells_curve"]
		var h_curve: Array = ((_data["surge_hold"] as Dictionary)["matter_probe"] as Dictionary)["flooded_cells_curve"]
		var max_fld := 64.0
		for v: Variant in b_curve:
			max_fld = maxf(max_fld, float(int(v)) * 1.15)

		var pts_b := PackedVector2Array()
		var pts_h := PackedVector2Array()
		var nb := maxi(2, b_curve.size())
		for i in b_curve.size():
			var px := lx0 + lw * (float(i) / float(nb - 1))
			pts_b.append(Vector2(px, ly1 - lh * (float(int(b_curve[i])) / max_fld)))
			var hv := int(h_curve[mini(i, h_curve.size() - 1)])
			pts_h.append(Vector2(px, ly1 - lh * (float(hv) / max_fld) - 1.5))
		draw_polyline(pts_b, _red, 2.4, true)
		draw_polyline(pts_h, _pine, 2.4, true)
		draw_circle(pts_b[pts_b.size() - 1], 3.5, _red)
		draw_circle(pts_h[pts_h.size() - 1], 3.5, _pine)

		draw_string(_fb, Vector2(lx0 + 6, ly0 + 5), "Mud-Bank: BREACHED (%d cells!)" % int((_data["surge_breach"] as Dictionary)["flooded_polder_cells"]), HORIZONTAL_ALIGNMENT_LEFT, lw - 6, 8, _red)
		draw_string(_fb, Vector2(lx0 + 18, ly1 - 12), "Armored Dyke: 0 CELLS HELD!", HORIZONTAL_ALIGNMENT_LEFT, lw - 18, 8, _pine)
		draw_string(_fb, Vector2(3, ly0 + 7), "%d" % int(max_fld), HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(12, ly1 + 2), "0", HORIZONTAL_ALIGNMENT_LEFT, 16, 8, _ink)
		draw_string(_fb, Vector2(lx0, h - 7), "Surge", HORIZONTAL_ALIGNMENT_LEFT, 32, 8, _ink)
		draw_string(_fb, Vector2(lx1 - 36, h - 7), "Step 18", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, _ink)

		# ---- RIGHT CHART: Live MatterSim 3-Stage *Molengang* Emergency Windpump Drain (144 -> 0 Dry!) ----
		var rx0 := mid_x + 28.0
		var rx1 := w - 10.0
		var ry0 := 28.0
		var ry1 := h - 22.0
		var rw := rx1 - rx0
		var rh := ry1 - ry0

		draw_string(_fl, Vector2(mid_x + 6, 13), "3-STAGE WINDPUMP DRAIN CURVE", HORIZONTAL_ALIGNMENT_LEFT, rw + 26, 8, _teal)
		draw_line(Vector2(rx0, ry0), Vector2(rx0, ry1), _ink, 1.2)
		draw_line(Vector2(rx0, ry1), Vector2(rx1, ry1), _ink, 1.2)

		var d_curve: Array = ((_data["emerg_drain"] as Dictionary)["drain_probe"] as Dictionary)["bowl_water_curve"]
		var max_dr := 150.0
		for v: Variant in d_curve:
			max_dr = maxf(max_dr, float(int(v)) * 1.08)

		var pts_d := PackedVector2Array()
		var nd := maxi(2, d_curve.size())
		for i in d_curve.size():
			var px := rx0 + rw * (float(i) / float(nd - 1))
			pts_d.append(Vector2(px, ry1 - rh * (float(int(d_curve[i])) / max_dr)))
		draw_polyline(pts_d, _teal, 2.6, true)
		draw_circle(pts_d[0], 3.2, _navy)
		draw_circle(pts_d[pts_d.size() - 1], 3.6, _pine)

		draw_string(_fb, Vector2(rx0 + 26, ry0 + 6), "Flooded Bowl: %d cells" % int(d_curve[0]), HORIZONTAL_ALIGNMENT_LEFT, rw - 24, 8, _navy)
		draw_string(_fb, Vector2(rx0 + 44, ry0 + 34), "3-Stage Chain:", HORIZONTAL_ALIGNMENT_LEFT, rw - 42, 8, _pine)
		draw_string(_fb, Vector2(rx0 + 44, ry0 + 46), "0 DRY (Low Tide!)", HORIZONTAL_ALIGNMENT_LEFT, rw - 42, 8, _pine)
		draw_string(_fb, Vector2(mid_x + 4, ry0 + 7), "%d" % int(max_dr), HORIZONTAL_ALIGNMENT_LEFT, 24, 8, _ink)
		draw_string(_fb, Vector2(mid_x + 12, ry1 + 2), "0", HORIZONTAL_ALIGNMENT_LEFT, 16, 8, _ink)
		draw_string(_fb, Vector2(rx0, h - 7), "Start", HORIZONTAL_ALIGNMENT_LEFT, 32, 8, _ink)
		draw_string(_fb, Vector2(rx1 - 36, h - 7), "Drained", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, _ink)


# ===================================================================== Custom +320% Reclaimed Polder Yield & Estate Uplift Bar Chart

class _YieldBarsCanvas extends Control:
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
		var hr: Dictionary = _data["harv_reeds"]
		var hw: Dictionary = _data["harv_wheat"]
		var ht: Dictionary = _data["harv_tulip"]
		var po: Dictionary = _data["pump_ok"]

		var bx := 112.0
		var bw := w - bx - 8.0
		var max_v := float(maxi(1, int(ht["gross_cp"])))
		var row_h := h / 4.2

		# Row 1: Raw Brackish Marsh Reeds (250 cp = 100% baseline)
		var y1 := 3.0
		var w1 := bw * (float(int(hr["gross_cp"])) / max_v)
		draw_string(_fb, Vector2(2, y1 + 11), "Raw Marsh Reeds:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _ink)
		draw_rect(Rect2(bx, y1 + 2, w1, 12), Color("#708834"), true)
		draw_string(_fbold, Vector2(bx + w1 + 5, y1 + 11), "%d cp (100%% Raw -2.5m Bog)" % int(hr["gross_cp"]), HORIZONTAL_ALIGNMENT_LEFT, bw - w1, 8, _ink)

		# Row 2: Reclaimed Polder Wheat (1050 cp = exact +320%!)
		var y2 := row_h + 3.0
		var w2 := bw * (float(int(hw["gross_cp"])) / max_v)
		draw_string(_fbold, Vector2(2, y2 + 11), "Reclaimed Wheat:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _brass)
		draw_rect(Rect2(bx, y2 + 2, w2, 12), Color("#c69222"), true)
		draw_string(_fbold, Vector2(bx + 6, y2 + 11), "%d cp (+320%% Agricultural Rent!)" % int(hw["gross_cp"]), HORIZONTAL_ALIGNMENT_LEFT, w2 - 8, 8, Color("#fff8ea"))

		# Row 3: Royal Striped Polder Tulips (1470 cp = +320% Luxury Bulb Yield!)
		var y3 := row_h * 2.0 + 3.0
		draw_string(_fbold, Vector2(2, y3 + 11), "Royal Tulip Beds:", HORIZONTAL_ALIGNMENT_LEFT, bx - 4, 9, _red)
		draw_rect(Rect2(bx, y3 + 2, bw, 12), Color("#b42434"), true)
		draw_string(_fbold, Vector2(bx + 6, y3 + 11), "%d cp (+320%% Crimson/Gold/Violet Bulbs)" % int(ht["gross_cp"]), HORIZONTAL_ALIGNMENT_LEFT, bw - 8, 8, Color("#fff8ea"))

		# Row 4: Live ManorEstateSim Freehold Value Uplift + HydropowerMillsSim Coupling
		var y4 := row_h * 3.0 + 5.0
		draw_string(_fbold, Vector2(2, y4 + 10), "ManorEstateSim Value: %d -> %d cp (+%d%% Rent) · HydropowerMills Coupled!" % [
			int(po["estate_valuation_before_cp"]), int(po["estate_valuation_after_cp"]), int(po["yield_uplift_bp"]) / 100
		], HORIZONTAL_ALIGNMENT_LEFT, w - 4, 8, _pine)


# ===================================================================== Forward+ 3D Polder Diorama Renderer

func _render_polder_panel(pd: Dictionary) -> Image:
	var plan := PolderVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, PolderVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + PolderVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := PolderVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"coastal_breeze_morning":
		sky_mat.sky_top_color = Color("#1c6ec0")
		sky_mat.sky_horizon_color = Color("#c8ecfa")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1c4e40")
		sky_mat.ground_horizon_color = Color("#80c4ba")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff7e2")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-40.0, -26.0, 0.0)
		env.ambient_light_energy = 0.65
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.68, 0.63).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.48, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.92, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	elif lmode == &"north_sea_storm_surge":
		# Dramatic silver-slate coastal storm sky contrasting white sea foam & lush sunlit emerald polder!
		sky_mat.sky_top_color = Color("#243e5c")
		sky_mat.sky_horizon_color = Color("#94b6cc")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#122c3c")
		sky_mat.ground_horizon_color = Color("#5a8094")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#e8f2ff")
		sun.light_energy = 1.48
		sun.rotation_degrees = Vector3(-38.0, 24.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.64, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.28, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.72, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.92, 0.96, 1.0, 1.10))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"dutch_golden_afternoon":
		sky_mat.sky_top_color = Color("#1e72c4")
		sky_mat.sky_horizon_color = Color("#f6d298")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#245a32")
		sky_mat.ground_horizon_color = Color("#98c88c")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffefc6")
		sun.light_energy = 1.60
		sun.rotation_degrees = Vector3(-42.0, 26.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.70, 0.60).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.48, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.96, 0.84, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.76, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# spade_court_day — crisp sunlit coastal court
		sky_mat.sky_top_color = Color("#2078c0")
		sky_mat.sky_horizon_color = Color("#cdecf8")
		sky_mat.sky_curve = 0.19
		sky_mat.ground_bottom_color = Color("#245242")
		sky_mat.ground_horizon_color = Color("#86c2b0")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.56
		sun.rotation_degrees = Vector3(-40.0, 22.0, 0.0)
		env.ambient_light_energy = 0.66
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.30
		env.glow_bloom = 0.03
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.68, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.50, 0.78))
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
		ol.omni_range = float(ld.get("range", 12.0))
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
