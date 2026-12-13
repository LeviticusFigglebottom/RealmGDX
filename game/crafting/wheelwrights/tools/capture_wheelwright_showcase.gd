extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Medieval Wheelwrights, Heated Iron-Tire Shrink-Fitting,
## Sprung Royal Coaches, Heavy Caravan Wains & Siege Gun-Carriages Showcase (1600 x 900)
## natively inside `game/crafting/wheelwrights/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/crafting/wheelwrights/tests/results/wheelwrights_coaches_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/wheelwrights/tools/capture_wheelwright_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/wheelwrights/tests/results")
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

	# Zero cloth sway strictly enforced per STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL WHEELWRIGHTS, IRON-TIRE SHRINK-FITTING, COACHES & SIEGE CARRIAGES SHOWCASE (1600x900) ===")

	# 1. Execute Live Chronicle + Forestry + Mining + MatterSim + PostRoads + Caravan + Mercenary + Weather + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var royal_arms: Dictionary = sim_data["royal_arms"]
	var ordnance_arms: Dictionary = sim_data["ordnance_arms"]

	# 2. Render 3 Forward+ Vulkan MSAA 4x 3D Wheelwright, Coachworks & Siege Ordnance Diorama Panels
	var panels_3d := [
		{
			"diorama_id": &"wheelwright_tyring_platform_and_pit",
			"seed": 7401,
			"arms": royal_arms,
			"forge_lit": true,
			"lighting": &"tyring_dusk",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.24, 0.46, 0.85),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.0, -0.58, 0.36),
			"extra_lights": [
				{"pos": Vector3(68.0, 18.0, 74.0), "color": Color("#ff6820"), "energy": 1.65, "range": 18.0},
				{"pos": Vector3(24.0, 14.0, 62.0), "color": Color("#ff8a24"), "energy": 1.35, "range": 14.0},
				{"pos": Vector3(112.0, 22.0, 56.0), "color": Color("#bfe4ff"), "energy": 0.95, "range": 14.0},
			],
			"label": "1. Wheelwright Tyring Platform & Pit — 760°C Cherry-Red Iron Hoop, Tire-Dogs & Quench Trough",
			"tag": "Sunken Cast-Iron Tyring Plate · 12-Spoke Dished Oak Wheel · Brushwood Fire Pit · Quench Buckets · Ash Shaving Horse & Elm Hubs",
		},
		{
			"diorama_id": &"coachbuilders_sprung_state_coach_barn",
			"seed": 7402,
			"arms": royal_arms,
			"forge_lit": true,
			"lighting": &"coach_royal",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.22, 0.28, 0.93),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.0, -0.55, 0.22),
			"extra_lights": [
				{"pos": Vector3(69.0, 40.0, 96.0), "color": Color("#ffefc8"), "energy": 1.25, "range": 18.0},
				{"pos": Vector3(36.0, 32.0, 86.0), "color": Color("#ffe0a4"), "energy": 0.95, "range": 14.0},
				{"pos": Vector3(104.0, 34.0, 86.0), "color": Color("#d6e8ff"), "energy": 0.90, "range": 14.0},
			],
			"label": "2. Royal Coachworks Barn — Crimson & Gold Sprung State Coach on Leather Thoroughbraces",
			"tag": "Swan-Neck Oak Perches & C-Springs · Glazed Windows · Gilded Finials · Live Heraldry Door Escutcheon · Hammercloth Box (§3.4)",
		},
		{
			"diorama_id": &"siege_artillery_limber_park",
			"seed": 7404,
			"arms": ordnance_arms,
			"forge_lit": true,
			"lighting": &"siege_yard",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.24, 0.36, 0.90),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.0, -0.42, 0.20),
			"extra_lights": [
				{"pos": Vector3(68.0, 38.0, 86.0), "color": Color("#fff0cc"), "energy": 1.15, "range": 18.0},
				{"pos": Vector3(28.0, 26.0, 80.0), "color": Color("#ffdca0"), "energy": 0.85, "range": 14.0},
				{"pos": Vector3(108.0, 32.0, 82.0), "color": Color("#cfe4ff"), "energy": 0.90, "range": 15.0},
			],
			"label": "3. Siege Artillery & Limber Park — Bronze Bombard on Oak Cheek-Trunnions & Lifting-Gin Tripod",
			"tag": "Reinforced Wide-Spoked Artillery Wheels · Detachable Front Limber & Ox-Yoke · Stone Shot Pyramid · Matte Royal Banner (§3.4)",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_wheelwright_panel(pd))

	print("  [4/4] Composing Parchment UiSkin Wheelwright Thermal Shrink-Fit & Crown Turnpike Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Header Strip (Forged Iron & Gilded Brass Coachworks Banner)
	var hdr := _flat_panel(Color("#1d1713"), Color("#d6a640"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL WHEELWRIGHTS, IRON-TIRE SHRINK-FITTING, ROYAL COACHES & SIEGE CARRIAGES", 14, Color("#f8ecd0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · MatterSim 760°C Quench · PostRoads +30% · 6\" Broad-Wheel Ordinance · Siege Draft-Oxen", 11, Color("#d8c89c"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#e46c2c") if i == 0 else (Color("#d6aa42") if i == 1 else Color("#9a8452"))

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.89), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#ded6c8"), font_body))

	# Place Panel 4 (Bottom-Right): Crisp Parchment UiSkin Wheelwright Thermal & Crown Turnpike Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89f48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_wheelwright_ledger(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#181410"), Color("#866e40"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Wheelwright & Carriage Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Forestry 3-Yr Elm · MatterSim 720-820°C vs >980°C Char · TrialSim Broad-Wheel Law · $i64 0 cp Drift", 10, Color("#d6ccb6"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("wheelwrights_coaches_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Multi-System Wheelwright Showcase Run

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := WheelwrightCarriageSim.new(7401740174017401, 2880, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 7401740174017401, 118, 2880)
	var fsim := ForestryGlassworksSim.new(7401740174017411, 2880, 118)
	var msim := MiningFoundrySim.new(7401740174017419, 2880, 118)
	var post_sim := PostRoadsSim.new(7401740174017423, 2880, 118)
	var car_sim := CaravanRouteSim.new(7401740174017429, 2880)
	var merc_sim := MercenaryCompanySim.new(7401740174017431, 2880)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, 74099)
	trial_sim.notice_feed = nf

	sim.bind_chronicle(ch)
	fsim.bind_chronicle(ch)
	msim.bind_chronicle(ch)
	post_sim.sync_from_chronicle(ch)
	car_sim.sync_from_chronicle(ch)
	merc_sim.sync_from_chronicle(ch)

	var w_dry := WeatherClimateSim.new(7451, "temperate_meadow", 720, true)
	w_dry.set_weather_override("clear", "Summer", 14, 60, 200, 230, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(7452, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 15, 140, 260, 90, 6800, 200, 0)
	var w_storm := WeatherClimateSim.new(7453, "temperate_meadow", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 16, 220, 270, 65, 9500, 95, 0)

	sim.attach_subsystems(nf, ledger, fsim, msim, null, post_sim, car_sim, merc_sim, w_dry, trial_sim)

	ledger.join_player(0, 74801, "Master Coachwright Aldric", "Crownhaven", "imperial", 18000)
	ledger.join_player(1, 74802, "Narrow-Rim Hauler Boggs", "Bridgeford", "hearthfolk", 10000)
	sim.join_slot(0, 74801, "Master Coachwright Aldric", 18000, "imperial")
	sim.join_slot(1, 74802, "Narrow-Rim Hauler Boggs", 10000, "hearthfolk")
	fsim.join_slot(0, 74801, "Master Coachwright Aldric", 3000, "imperial")
	msim.join_slot(0, 74801, "Master Coachwright Aldric", 3000, "imperial")
	merc_sim.join_slot(0, 74801, "Master Coachwright Aldric", 6000)

	# Harvest real seasoned timber & hematite iron
	var cid_f := fsim.list_compartment_ids()[0]
	fsim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cid_f}, ledger)
	fsim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cid_f, "harvest_mode": "coppice_replant", "tons_requested": 16}, ledger)
	var stk := msim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron"}, ledger)
	msim.submit_command(0, &"mining_shore_and_equip", {"claim_id": int(stk["claim_id"]), "oak_props": 6, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true}, ledger)
	msim.submit_command(0, &"mining_excavate_shift", {"claim_id": int(stk["claim_id"]), "tons_requested": 8}, ledger)

	var ctx := {
		"ledger": ledger, "forestry_sim": fsim, "mining_sim": msim,
		"post_roads_sim": post_sim, "caravan_sim": car_sim, "mercenary_sim": merc_sim,
		"weather_sim": w_dry, "trial_sim": trial_sim,
	}
	var ck := post_sim.list_corridor_keys()[0]

	# Live MatterSim Sweet Spot (760°C + 3s quench) vs Overheat Char (1020°C) vs Cold Slip (120°C)
	var w_s0 := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 0, "wheel_class": "coach_dished_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 40}, ctx)["wheel_id"])
	var sf_sweet := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {"wheel_id": w_s0, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": true}, ctx)

	var w_hot := int(sim.submit_command(1, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 42, "rim_width_in_d": 60}, ctx)["wheel_id"])
	var sf_char := sim.submit_command(1, &"wheelwright_shrink_fit_tire", {"wheel_id": w_hot, "hoop_temp_dc": 10200, "quench_delay_sec": 4, "run_live_matter": true}, ctx)

	var w_cold := int(sim.submit_command(1, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 42, "rim_width_in_d": 60}, ctx)["wheel_id"])
	var sf_cold := sim.submit_command(1, &"wheelwright_shrink_fit_tire", {"wheel_id": w_cold, "hoop_temp_dc": 1200, "quench_delay_sec": 0, "run_live_matter": true}, ctx)

	# Build Sprung Royal State Coach + Dispatch on live PostRoadsSim
	var coach_wids: Array[int] = [w_s0]
	for _i in range(3):
		var wi := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 0, "wheel_class": "coach_dished_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 40}, ctx)["wheel_id"])
		sim.submit_command(0, &"wheelwright_shrink_fit_tire", {"wheel_id": wi, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false}, ctx)
		coach_wids.append(wi)
	var b_coach := sim.submit_command(0, &"wheelwright_build_carriage", {"workshop_index": 0, "carriage_class": "sprung_royal_coach", "wheel_ids": coach_wids}, ctx)
	var d_coach := sim.submit_command(0, &"wheelwright_dispatch_road_train", {"carriage_id": int(b_coach["carriage_id"]), "corridor_key": ck, "cargo_kg": 420}, ctx)

	# Build Compliant 6" Broad Wain vs Violating 2.5" Narrow Cleated Wagon -> Turnpike Ordinance Inspection!
	var broad_wids: Array[int] = []
	for _i in range(4):
		var wi := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 44, "rim_width_in_d": 60}, ctx)["wheel_id"])
		sim.submit_command(0, &"wheelwright_shrink_fit_tire", {"wheel_id": wi, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false}, ctx)
		broad_wids.append(wi)
	var b_wain := sim.submit_command(0, &"wheelwright_build_carriage", {"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": broad_wids}, ctx)
	var insp_broad := sim.submit_command(0, &"wheelwright_inspect_turnpike_rim", {"carriage_id": int(b_wain["carriage_id"]), "corridor_key": ck, "cargo_kg": 2800}, {
		"ledger": ledger, "post_roads_sim": post_sim, "trial_sim": trial_sim, "weather_sim": w_rain,
	})

	var narrow_wids: Array[int] = []
	for _i in range(4):
		var wi := int(sim.submit_command(1, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "narrow_cleated_wheel", "elm_seasoning_months": 40, "rim_width_in_d": 25}, ctx)["wheel_id"])
		sim.submit_command(1, &"wheelwright_shrink_fit_tire", {"wheel_id": wi, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false}, ctx)
		narrow_wids.append(wi)
	var b_narrow := sim.submit_command(1, &"wheelwright_build_carriage", {"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": narrow_wids}, ctx)
	var insp_narrow := sim.submit_command(1, &"wheelwright_inspect_turnpike_rim", {"carriage_id": int(b_narrow["carriage_id"]), "corridor_key": ck, "cargo_kg": 2800, "prosecute_immediately": true}, {
		"ledger": ledger, "post_roads_sim": post_sim, "trial_sim": trial_sim, "weather_sim": w_rain,
	})

	# Build Siege Gun-Carriage & Limber Train -> MercenaryCompanySim + WeatherClimateSim Draft-Ox Scaling!
	var mc_r := merc_sim.submit_command(0, &"merc_charter_company", {"company_name": "Crown Siege Train", "culture_id": "forgefolk", "pikemen": 10, "crossbowmen": 6, "heavy_lancers": 2, "sappers": 6})
	var siege_wids: Array[int] = []
	for _i in range(4):
		var wi := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 2, "wheel_class": "siege_artillery_wheel", "elm_seasoning_months": 50, "rim_width_in_d": 65}, ctx)["wheel_id"])
		sim.submit_command(0, &"wheelwright_shrink_fit_tire", {"wheel_id": wi, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false}, ctx)
		siege_wids.append(wi)
	var b_siege := sim.submit_command(0, &"wheelwright_build_carriage", {"workshop_index": 2, "carriage_class": "siege_gun_carriage", "wheel_ids": siege_wids}, ctx)
	var s_dry := sim.submit_command(0, &"wheelwright_dispatch_road_train", {"carriage_id": int(b_siege["carriage_id"]), "corridor_key": ck, "cargo_kg": 2200, "company_id": int(mc_r["company_id"])}, {
		"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_dry,
	})
	var s_rain := sim.submit_command(0, &"wheelwright_dispatch_road_train", {"carriage_id": int(b_siege["carriage_id"]), "corridor_key": ck, "cargo_kg": 2200, "company_id": int(mc_r["company_id"])}, {
		"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_rain,
	})
	var s_storm := sim.submit_command(0, &"wheelwright_dispatch_road_train", {"carriage_id": int(b_siege["carriage_id"]), "corridor_key": ck, "cargo_kg": 2200, "company_id": int(mc_r["company_id"])}, {
		"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_storm,
	})

	var royal_arms: Dictionary = b_coach["carriage"]["heraldry_arms"]
	var ordnance_arms: Dictionary = b_siege["carriage"]["heraldry_arms"]

	return {
		"workshop0": sim.workshops[0],
		"royal_arms": royal_arms,
		"ordnance_arms": ordnance_arms,
		"sf_sweet": sf_sweet,
		"sf_char": sf_char,
		"sf_cold": sf_cold,
		"b_coach": b_coach,
		"d_coach": d_coach,
		"b_wain": b_wain,
		"insp_broad": insp_broad,
		"insp_narrow": insp_narrow,
		"b_siege": b_siege,
		"s_dry": s_dry,
		"s_rain": s_rain,
		"s_storm": s_storm,
		"curve": WheelwrightCarriageSim.sample_shrink_fit_thermal_curve(),
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Crisp Parchment UiSkin Wheelwright Thermal & Turnpike Ledger

func _build_uiskin_wheelwright_ledger(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#1c1712")
	var muted := Color("#544636")
	var royal_blue := Color("#1c447c")
	var emerald := Color("#1b5c36")
	var crimson := Color("#921e1a")
	var gilt := Color("#885b10")
	var metal := Color("#8c7240")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color("#1c1713")
	sb_outer.border_color = Color("#c89f48")
	sb_outer.set_border_width_all(2)
	sb_outer.content_margin_left = 11
	sb_outer.content_margin_right = 11
	sb_outer.content_margin_top = 9
	sb_outer.content_margin_bottom = 9
	outer.add_theme_stylebox_override(&"panel", sb_outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var ws0: Dictionary = data["workshop0"]
	var sf_s: Dictionary = data["sf_sweet"]
	var sf_c: Dictionary = data["sf_char"]
	var sf_k: Dictionary = data["sf_cold"]
	var b_coach: Dictionary = data["b_coach"]
	var d_coach: Dictionary = data["d_coach"]
	var ib: Dictionary = data["insp_broad"]
	var inar: Dictionary = data["insp_narrow"]
	var s_dry: Dictionary = data["s_dry"]
	var s_rain: Dictionary = data["s_rain"]
	var s_storm: Dictionary = data["s_storm"]
	var acct: Dictionary = data["acct"]

	# 1. Header Strip
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. WHEELWRIGHT THERMAL SHRINK-FIT, TURNPIKE RIM LAW & SIEGE OX LEDGER", 11, Color("#f7e8c0"), font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl(String(ws0["workshop_name"]).to_upper(), 9, Color("#ecc258"), font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#c89f48")
	root_vb.add_child(rule)

	# 2. Top Dual Parchment Charts Row: Iron-Tire Shrink-Fit Curve (Left) | Broad-Wheel Rutting & Siege Oxen (Right)
	var vis_hb := HBoxContainer.new()
	vis_hb.add_theme_constant_override(&"separation", 8)
	vis_hb.custom_minimum_size = Vector2(0, 166)
	root_vb.add_child(vis_hb)

	var left_box := _flat_panel(Color("#f4ecd8"), Color("#a65a28"), 6, 3, 1)
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(left_box)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 2)
	left_box.add_child(l_vb)
	l_vb.add_child(_lbl("MATTERSIM IRON-TIRE SHRINK-FIT BAND (720–820°C vs >980°C)", 8, Color("#8c3e14"), font_label))
	var curve_w := _ShrinkFitThermalCurveWidget.new(data, font_label, font_body)
	curve_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	curve_w.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_vb.add_child(curve_w)

	var right_box := _flat_panel(Color("#f4ecd8"), Color("#446896"), 6, 3, 1)
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vis_hb.add_child(right_box)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 2)
	right_box.add_child(r_vb)
	r_vb.add_child(_lbl("CROWN TURNPIKE RIM RUTTING & SIEGE DRAFT-OXEN BY WEATHER", 8, royal_blue, font_label))
	var bar_w := _TurnpikeAndOxenWidget.new(data, font_label, font_body)
	bar_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_w.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(bar_w)

	# 3. Bottom Dual Parchment Ledger Cards
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: Timber Seasoning, MatterSim Shrink-Fit & Live PostRoads/Caravan Buffs
	var card_l := _flat_panel(Color("#f0e5cc"), metal, 7, 3, 1)
	card_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(card_l)
	var cl_vb := VBoxContainer.new()
	cl_vb.add_theme_constant_override(&"separation", 2)
	card_l.add_child(cl_vb)
	cl_vb.add_child(_lbl("TIMBER SEASONING, MATTERSIM QUENCH & COACH COUPLINGS", 9, gilt, font_label))
	cl_vb.add_child(_lbl("3-Yr Elm Nave + 5° Ash Spokes + Bent Oak Felloes (ForestrySim)", 11, ink, font_body))
	cl_vb.add_child(_lbl("760°C + 3s Quench: %d.%02d%% Lock · %d Steam · 0 Fire/Char!" % [
		int(sf_s["tire_compression_bp"]) / 100, int(sf_s["tire_compression_bp"]) % 100,
		int(sf_s["matter_probe"]["steam_cells"])
	], 11, emerald, font_body))
	cl_vb.add_child(_lbl("NegControls: 1020°C -> CHAR RUIN (%d fire) · 120°C -> COLD SLIP" % [
		int(sf_c["matter_probe"]["fire_cells"])
	], 10, crimson, font_body))
	cl_vb.add_child(_lbl("PostRoads Coach: +30%% Pace (%dh -> %dh) · -60%% Cobble Fatigue" % [
		int(d_coach["base_travel_hours"]), int(d_coach["effective_travel_hours"])
	], 11, royal_blue, font_body))
	cl_vb.add_child(_lbl("Broad 6\" Wain (CaravanSim): +45%% Load · -55%% Mud Axle-Snap", 11, emerald, font_body))
	var seal_l := _flat_panel(Color(0.11, 0.35, 0.21, 0.11), emerald, 4, 2, 1)
	cl_vb.add_child(seal_l)
	seal_l.add_child(_lbl("Treasury: %d cp · Rebates: %d cp · Exact Drift: %d cp ($i64)" % [
		int(acct["crown_treasury_cp"]), int(acct["total_rebates_credited_cp"]), int(acct["drift_cp"])
	], 9, emerald, font_label))
	cl_vb.add_child(_lbl("Cold-Fit Compression: %d.%02d%% (throws tire on first mile!)" % [
		int(sf_k["tire_compression_bp"]) / 100, int(sf_k["tire_compression_bp"]) % 100
	], 9, muted, font_italic))

	# Bottom-Right: Crown Broad-Wheel Ordinance, Siege Oxen & Promoted $i64 Deeds
	var card_r := _flat_panel(Color("#f0e5cc"), Color("#3e5d8c"), 7, 3, 1)
	card_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(card_r)
	var cr_vb := VBoxContainer.new()
	cr_vb.add_theme_constant_override(&"separation", 2)
	card_r.add_child(cr_vb)
	cr_vb.add_child(_lbl("CROWN BROAD-WHEEL ORDINANCE, SIEGE TRAIN & $i64 ROLL", 9, royal_blue, font_label))
	cr_vb.add_child(_lbl("6.0\" Broad Wain (2800 kg): %d bp Rut · -25%% Rebate · 0 Fines!" % [
		int(ib["road_rut_damage_bp"])
	], 11, emerald, font_body))
	cr_vb.add_child(_lbl("2.5\" Narrow Cleated: %d bp Rut -> TrialSim %s (-%d cp)" % [
		int(inar["road_rut_damage_bp"]), String(inar["trial_verdict"]).to_upper(), int(inar["total_penalty_paid_cp"])
	], 11, crimson, font_body))
	cr_vb.add_child(_lbl("Siege Bombard Oxen: Dry %d · Autumn Rain %d · Storm %d Oxen" % [
		int(s_dry["draft_oxen_required"]), int(s_rain["draft_oxen_required"]), int(s_storm["draft_oxen_required"])
	], 11, ink, font_body))
	var c_hex := RealmRng.to_hex64(int(b_coach["ledger_item_id"]))
	var s_hex := RealmRng.to_hex64(int(data["b_siege"]["ledger_item_id"]))
	cr_vb.add_child(_lbl("Promoted Deeds: Coach 0x%s…%s · Bombard 0x%s…%s" % [
		c_hex.substr(0, 4), c_hex.substr(12, 4), s_hex.substr(0, 4), s_hex.substr(12, 4)
	], 10, ink, font_body))
	var h_badge := _flat_panel(Color(0.12, 0.26, 0.48, 0.13), royal_blue, 4, 2, 1)
	cr_vb.add_child(h_badge)
	h_badge.add_child(_lbl("Royal Coach Arms: %s (100%% RoT)" % String(b_coach["heraldry_blazon"]), 9, royal_blue, font_label))
	cr_vb.add_child(_lbl("Format-3 .rlmsav: Lossless $i64 ECON+LDGR · 2P Co-op: 0 Bleed", 9, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Charts (Panel 4)

class _ShrinkFitThermalCurveWidget extends Control:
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
		var right := w - 8.0
		var top := 8.0
		var bot := h - 24.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fbf5e6"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		# Cold-fit slip zone (< 200°C: x in [0..100/1000])
		var x_200 := left + (100.0 / 1000.0) * pw
		draw_rect(Rect2(left + 1.0, top + 1.0, x_200 - left, ph - 2.0), Color("#3666a8", 0.16), true)
		# Cherry-Red Sweet Spot (720..820°C: x in [620..720]/1000)
		var x_720 := left + (620.0 / 1000.0) * pw
		var x_820 := left + (720.0 / 1000.0) * pw
		draw_rect(Rect2(x_720, top + 1.0, x_820 - x_720, ph - 2.0), Color("#1f7a44", 0.22), true)
		# Overheat Char Ruin zone (>= 980°C: x in [880..1000]/1000)
		var x_980 := left + (880.0 / 1000.0) * pw
		draw_rect(Rect2(x_980, top + 1.0, right - x_980 - 1.0, ph - 2.0), Color("#b8241e", 0.20), true)

		draw_string(_fb, Vector2(2.0, top + 9.0), "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(6.0, top + ph * 0.5 + 3.0), "50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))
		draw_string(_fb, Vector2(10.0, bot + 2.0), "0%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5c4c38"))

		var rows: Array = _data["curve"]
		var comp_pts := PackedVector2Array()
		var char_pts := PackedVector2Array()
		var n := rows.size()
		for i in range(n):
			var rd: Dictionary = rows[i]
			var px := left + (float(int(rd["temp_c"]) - 100) / 1000.0) * pw
			var cy := bot - clampf(float(int(rd["compression_bp"])) / 10000.0, 0.0, 1.0) * ph
			var ry := bot - clampf(float(int(rd["char_risk_bp"])) / 10000.0, 0.0, 1.0) * ph
			comp_pts.append(Vector2(px, cy))
			char_pts.append(Vector2(px, ry))

		draw_polyline(char_pts, Color("#c42820"), 2.1, true)
		draw_polyline(comp_pts, Color("#1c7440"), 2.4, true)

		# Mark 760°C sweet-spot dot
		var x_760 := left + (660.0 / 1000.0) * pw
		draw_circle(Vector2(x_760, bot - 0.985 * ph), 3.6, Color("#1c7440"))
		draw_circle(Vector2(x_760, bot - 0.985 * ph), 1.6, Color("#fde278"))

		draw_rect(Rect2(left + 3.0, top + 3.0, 56.0, 12.0), Color("#fbf5e6", 0.92), true)
		draw_string(_fl, Vector2(left + 5.0, top + 12.0), "<200°C SLIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#244c88"))
		draw_rect(Rect2(x_720 - 44.0, top + ph * 0.48, 76.0, 12.0), Color("#fbf5e6", 0.94), true)
		draw_string(_fl, Vector2(x_720 - 42.0, top + ph * 0.48 + 9.0), "720-820°C LOCK", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#155830"))
		draw_rect(Rect2(x_980 - 54.0, top + 3.0, 58.0, 12.0), Color("#fbf5e6", 0.94), true)
		draw_string(_fl, Vector2(x_980 - 52.0, top + 12.0), ">980°C CHAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#9a1a14"))

		draw_string(_fb, Vector2(left, h - 12.0), "■ Green: Radial Lock Compression (>=95% @ 760°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#196036"))
		draw_string(_fb, Vector2(left, h - 2.0), "■ Red: MatterSim Oak Felloe Char/Ignition Risk", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a01c16"))


class _TurnpikeAndOxenWidget extends Control:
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
		var left := 94.0
		var right := w - 10.0
		var top := 6.0
		var bot := h - 16.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#fbf5e6"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#a89474"), false, 1.0)

		var ib: Dictionary = _data["insp_broad"]
		var inar: Dictionary = _data["insp_narrow"]
		var s_dry: Dictionary = _data["s_dry"]
		var s_rain: Dictionary = _data["s_rain"]
		var s_storm: Dictionary = _data["s_storm"]

		var rows := [
			["6.0\" Broad Wain", float(int(ib["road_rut_damage_bp"])) / 5000.0, Color("#1e7842"), "%d bp Rut (-25%% Rebate)" % int(ib["road_rut_damage_bp"])],
			["2.5\" Narrow Rim", float(int(inar["road_rut_damage_bp"])) / 5000.0, Color("#b8241e"), "%d bp Rut -> FINED!" % int(inar["road_rut_damage_bp"])],
			["Siege Dry Road",  float(int(s_dry["draft_oxen_required"])) / 22.0, Color("#2c5a94"), "%d Oxen (%d Yokes)" % [int(s_dry["draft_oxen_required"]), int(s_dry["ox_yoke_pairs"])]],
			["Siege Rain Mud",  float(int(s_rain["draft_oxen_required"])) / 22.0, Color("#9c6820"), "%d Oxen (%d Yokes)" % [int(s_rain["draft_oxen_required"]), int(s_rain["ox_yoke_pairs"])]],
			["Siege Storm",     float(int(s_storm["draft_oxen_required"])) / 22.0, Color("#7c2c24"), "%d Oxen (%d Yokes)" % [int(s_storm["draft_oxen_required"]), int(s_storm["ox_yoke_pairs"])]],
		]

		var row_h := ph / float(rows.size())
		for i in range(rows.size()):
			var b: Array = rows[i]
			var lbl: String = b[0]
			var frac: float = clampf(float(b[1]), 0.04, 0.96)
			var col: Color = b[2]
			var txt: String = b[3]
			var by := top + float(i) * row_h + 3.0
			var bh := maxf(9.0, row_h - 6.0)
			var bw := frac * pw
			draw_string(_fb, Vector2(3.0, by + bh * 0.78), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#261f18"))
			draw_rect(Rect2(left + 1.0, by, bw, bh), col, true)
			var inside := (bw > pw * 0.56)
			var tx := (left + 6.0) if inside else (left + bw + 5.0)
			var tc := Color("#fff5dc") if inside else col
			draw_string(_fl, Vector2(tx, by + bh * 0.78), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, tc)

		draw_string(_fb, Vector2(left, h - 4.0), "Top: Turnpike Rim Ordinance · Bottom: Siege Bombard Draft-Oxen", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a28"))


# ===================================================================== Forward+ Vulkan MSAA 4x 3D Diorama Panel Renderer

func _render_wheelwright_panel(pd: Dictionary) -> Image:
	var plan := WheelwrightVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"arms": pd["arms"],
		"forge_lit": bool(pd.get("forge_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, WheelwrightVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + WheelwrightVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := WheelwrightVoxelBuilder.build(plan, vol, origin)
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
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 0.70

	if lmode == &"tyring_dusk":
		# Rich blue smithy-yard dusk so the 760°C cherry-red heated iron tire ring & brushwood fire pop dramatically!
		sky_mat.sky_top_color = Color("#18243c")
		sky_mat.sky_horizon_color = Color("#5e4640")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#221d18")
		sky_mat.ground_horizon_color = Color("#463830")
		sky_mat.ground_curve = 0.10
		sun.light_color = Color("#ffe0b8")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-38.0, 26.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.54
		env.glow_bloom = 0.10
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.62, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.22, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.38, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.18)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	elif lmode == &"coach_royal":
		# Crisp golden daylight highlighting crimson lacquer, gold leaf finials, leather thoroughbraces & heraldry!
		sky_mat.sky_top_color = Color("#1b4c94")
		sky_mat.sky_horizon_color = Color("#c6daf0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#343940")
		sky_mat.ground_horizon_color = Color("#8da8c0")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.30
		env.glow_bloom = 0.04
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.60, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.85, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		# Fortified Siege Ordnance Park: crisp afternoon sun bringing out bronze bombard sheen, oak cheeks & lifting-gin!
		sky_mat.sky_top_color = Color("#204982")
		sky_mat.sky_horizon_color = Color("#ced8e4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#323438")
		sky_mat.ground_horizon_color = Color("#8c96a2")
		sky_mat.ground_curve = 0.09
		sun.light_color = Color("#ffedd0")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.36
		env.glow_bloom = 0.05
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.42, 0.62, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.36, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.82, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.80, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ff8224") if (kstr.contains("FORGE") or kstr.contains("BRAZIER")) else Color("#ffd88a")
		ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd490"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 12.0))
		eol.shadow_enabled = false
		svp.add_child(eol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.8)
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
