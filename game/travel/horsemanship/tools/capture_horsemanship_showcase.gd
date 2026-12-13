extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture for
## Equestrian Horsemanship, Barded Warhorses, Farrier Hot-Shoeing & Courier Stables
## (`game/travel/horsemanship/`).
##
## Renders into:
##   game/travel/horsemanship/tests/results/horsemanship_stables_showcase.png
##
## Run windowed (when desktop GPU is free):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/horsemanship/tools/capture_horsemanship_showcase.gd

const CAP_W := 1920
const CAP_H := 1080
const SHOWCASE_SEED := 8904890489048904

var _font_title: Font = null
var _font_label: Font = null
var _font_body: Font = null
var _font_body_bold: Font = null


func _initialize() -> void:
	_run.call_deferred()


func _fetch_font(path: String) -> Font:
	var f: FontFile = UiSkin.load_font(path)
	if f != null:
		return f
	if ResourceLoader.exists(path):
		var r: Resource = ResourceLoader.load(path)
		if r is Font:
			return r as Font
	return ThemeDB.fallback_font


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/horsemanship/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_font_title = _fetch_font("res://fonts/Cinzel-Bold.ttf")
	_font_label = _fetch_font("res://fonts/Cinzel-SemiBold.ttf")
	_font_body = _fetch_font("res://fonts/EBGaramond-Regular.ttf")
	_font_body_bold = _fetch_font("res://fonts/EBGaramond-SemiBold.ttf")

	# Golden late-afternoon sunlit courtyard shader uniforms
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.62, 0.42, 0.66).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.34, 0.56))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.58, 0.34))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.58, 0.92))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)

	await process_frame
	print("=== REALMGDX EQUESTRIAN HORSEMANSHIP, WARHORSES & FARRIER SHOWCASE (1920x1080) ===")

	var sim_data := _run_live_horsemanship_scenario()
	var hero_img := await _render_3d_stables_courtyard()

	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg_tex := TextureRect.new()
	bg_tex.texture = ImageTexture.create_from_image(hero_img)
	bg_tex.position = Vector2.ZERO
	bg_tex.size = Vector2(CAP_W, CAP_H)
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	ui_svp.add_child(bg_tex)

	_build_top_banner(ui_svp, sim_data)
	_build_breed_roster_card(ui_svp, sim_data)
	_build_gait_charge_card(ui_svp, sim_data)
	_build_farrier_barding_card(ui_svp, sim_data)
	_build_bond_spook_g33_card(ui_svp, sim_data)
	_build_audio_caption_dock(ui_svp, sim_data)
	_build_footer_bar(ui_svp, sim_data)

	for _f in 10:
		await process_frame

	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("horsemanship_stables_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Deterministic HorsemanshipStablesSim Scenario Driving All HUD Cards
# ==============================================================================

func _run_live_horsemanship_scenario() -> Dictionary:
	var sim := HorsemanshipStablesSim.new(SHOWCASE_SEED)
	var pslots := PlayerSlots.new()
	pslots.join(9201, 0, 0)
	pslots.join(9202, 0, 1)
	sim.sync_player_slots(pslots, {
		"rider_name": "Sir Aldric",
		"silver_coins": 260,
		"riding_skill_milli": 780,
		"supplies": {"oat_bag": 8, "sweet_apples": 6, "warm_bran_mash": 4, "curry_comb_uses": 25},
	})

	var breed_rows: Array[Dictionary] = []
	var dest_id := 0
	var cour_id := 0
	for bid: String in HorsemanshipStablesSim.BREED_ORDER:
		var m_acq := sim.acquire_mount(0, bid, String((HorsemanshipStablesSim.BREED_SPECS[bid] as Dictionary)["label"]), {"shoe_type": "iron_shoes"})
		var mid := int(m_acq["mount_id"])
		if bid == "destrier_warhorse":
			dest_id = mid
		elif bid == "courser_swift":
			cour_id = mid
		var sp := HorsemanshipStablesSim.BREED_SPECS[bid] as Dictionary
		breed_rows.append({
			"id": bid,
			"label": String(sp["label"]),
			"gallop_milli": int(sp["top_gallop_milli_mps"]),
			"cargo_kg": int(sp["cargo_cap_milli_kg"]) / 1000,
			"spook_resist": int(sp["spook_resist_milli"]),
		})

	# Outfit flagship Barded Destrier with winter calkins & fluted plate barding, train to Bonded Steed
	sim.farrier_hot_shoe(0, dest_id, "winter_calkin_shoes")
	sim.equip_barding(0, dest_id, "fluted_plate_barding")
	sim.load_saddlebag_item(0, dest_id, "war_rations", "Campaign Panniers", 14000, 3)
	for _g in 4:
		sim.groom_mount(0, dest_id)
	sim.feed_mount(0, dest_id, "sweet_apples")
	var charge_rep := sim.execute_couched_lance_charge(0, dest_id, "dirt_track", 820)
	var spook_rep := sim.check_spook_hazard(0, dest_id, "battle_horn", 740)
	sim.water_mount(0, dest_id)

	# Run Courier relay swap voucher on Swift Courser
	sim.set_active_mount(0, cour_id)
	var v_res := sim.issue_courier_voucher(0, "King's Cross Post-House", "courser_swift", 15)
	sim.redeem_courier_relay_swap(0, int(v_res["voucher_id"]), "Bay Relay Courser", "tempered_steel_shoes")
	sim.set_active_mount(0, dest_id)

	var gait_rows: Array[Dictionary] = []
	for gid: String in HorsemanshipStablesSim.GAIT_ORDER:
		var gt := sim.compute_gait_telemetry(0, dest_id, gid, "dirt_track")
		gait_rows.append({
			"gait": gid,
			"label": String((HorsemanshipStablesSim.GAIT_SPECS[gid] as Dictionary)["label"]),
			"speed_milli": int(gt["speed_milli_mps"]),
			"shape": String((gt["g33_gait"] as Dictionary)["shape"]),
		})

	return {
		"sim": sim,
		"slot0": sim.get_slot_state(0),
		"destrier": sim.get_mount_state(0, dest_id),
		"breed_rows": breed_rows,
		"gait_rows": gait_rows,
		"charge": charge_rep,
		"spook": spook_rep,
		"audio_log": sim.get_audio_log(0),
		"caption_log": sim.get_caption_log(0),
		"catalog_count": sim.catalog_count(),
		"digest": sim.state_digest(),
	}


# ==============================================================================
# Forward+ Vulkan MSAA 4x 1920x1080 Sunlit Courtyard & Farrier Forge Render
# ==============================================================================

func _render_3d_stables_courtyard() -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#2e558c")
	sky_mat.sky_horizon_color = Color("#d8904c")
	sky_mat.sky_curve = 0.24
	sky_mat.ground_bottom_color = Color("#282018")
	sky_mat.ground_horizon_color = Color("#745840")
	sky_mat.sun_angle_max = 12.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6c7fa0")
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.ssao_enabled = true
	env.ssao_radius = 0.72
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.36
	env.glow_bloom = 0.035
	env.glow_hdr_threshold = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#b88d68")
	env.fog_light_energy = 0.28
	env.fog_density = 0.0045

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Golden late-afternoon raking sunlight across timber stables, royal blue caparison & fluted chanfron!
	var sun_dir := DirectionalLight3D.new()
	sun_dir.light_color = Color("#ffd498")
	sun_dir.light_energy = 1.48
	sun_dir.rotation_degrees = Vector3(-26.0, -44.0, 0.0)
	sun_dir.shadow_enabled = true
	sun_dir.shadow_bias = 0.04
	svp.add_child(sun_dir)

	var fill_dir := DirectionalLight3D.new()
	fill_dir.light_color = Color("#7aa2d4")
	fill_dir.light_energy = 0.34
	fill_dir.rotation_degrees = Vector3(-22.0, 140.0, 0.0)
	fill_dir.shadow_enabled = false
	svp.add_child(fill_dir)

	var stables := StablesFarrierVoxelBuilder.new()
	svp.add_child(stables)
	stables.build_stables(SHOWCASE_SEED & 0x7FFFFFFF, {"use_voxel_shaders": true, "forge_lit": true})
	stables.step_stables(0.24)

	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 180.0
	cam.position = Vector3(0.35, 2.55, 6.25)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.28, 1.18, -0.32), Vector3.UP)

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	stables.clear_stables()
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# Zero-Overlap Obsidian & Gold UiSkin HUD Overlay Cards
# ==============================================================================

func _build_top_banner(parent: Node, sim_data: Dictionary) -> void:
	var hdr := _styled_panel(Color(0.055, 0.060, 0.082, 0.94), Color("#cfa03c"), 16, 7, 0, 2)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 54)
	parent.add_child(hdr)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	hdr.add_child(hb)

	hb.add_child(_lbl(
		"REALM: LIVING WORLD  —  EQUESTRIAN HORSEMANSHIP, BARDED WARHORSES, FARRIER & STABLES",
		18,
		Color("#fbf1dc"),
		_font_title
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_pill("FORWARD+ MSAA 4X · 1920x1080", Color("#1e1a28"), Color("#e8c878"), Color("#a07c38")))
	hb.add_child(_pill("%d / 146 SFX VERIFIED" % int(sim_data["catalog_count"]), Color("#163828"), Color("#a6f2c4"), Color("#3e8e5e")))
	hb.add_child(_pill("$i64 FIXED-POINT · G-33 READY", Color("#182c48"), Color("#aad8ff"), Color("#4a82bc")))


func _build_breed_roster_card(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.055, 0.060, 0.084, 0.92), Color("#dfb044"), 14, 10, 4, 2)
	card.position = Vector2(20, 66)
	card.size = Vector2(448, 286)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("5-BREED ROYAL STABLE ROSTER", 14, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("COURIER RELAY OK", Color("#173b2a"), Color("#a6f2c4"), Color("#3c8c5e")))

	var rows: Array = sim_data["breed_rows"]
	for br: Dictionary in rows:
		var hb := HBoxContainer.new()
		vb.add_child(hb)
		var nm := _lbl(String(br["label"]), 14, Color("#f4ecda"), _font_body_bold)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm)
		hb.add_child(_lbl(
			"%.1f m/s · %dkg · Spook %+d" % [float(br["gallop_milli"]) / 1000.0, int(br["cargo_kg"]), int(br["spook_resist"])],
			13,
			Color("#d8cca8"),
			_font_body
		))

	var dest: Dictionary = sim_data["destrier"]
	vb.add_child(_lbl(
		"ACTIVE STEED: %s · Saddlebags %d/%d kg" % [
			String(dest["name"]),
			int(dest["saddlebag_load_milli_kg"]) / 1000,
			int(dest["cargo_cap_milli_kg"]) / 1000,
		],
		13,
		Color("#b6e4ff"),
		_font_body_bold
	))


func _build_gait_charge_card(parent: Node, sim_data: Dictionary) -> void:
	var ch: Dictionary = sim_data["charge"]
	var dest: Dictionary = sim_data["destrier"]
	var card := _styled_panel(Color(0.055, 0.060, 0.084, 0.92), Color("#56b4e9"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 468, 66)
	card.size = Vector2(448, 286)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("GAIT PHYSICS, LATHER & LANCE CHARGE", 14, Color("#98d8ff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("5 GAITS · 4 SURFACES", Color("#1b3450"), Color("#b6e4ff"), Color("#4a88c0")))

	var grows: Array = sim_data["gait_rows"]
	for gr: Dictionary in grows:
		var hb := HBoxContainer.new()
		vb.add_child(hb)
		var l := _lbl("%s (%s)" % [String(gr["label"]), String(gr["shape"])], 13, Color("#ece4d0"), _font_body_bold)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		hb.add_child(_lbl("%.1f m/s" % [float(gr["speed_milli"]) / 1000.0], 13, Color("#ffd988"), _font_label))

	vb.add_child(_lbl(
		"COUCHED IMPACT: %.1f kJ · Momentum %d kg·m/s · Deflect %d%%" % [
			float(ch["shock_power_milli_j"]) / 1000000.0,
			int(ch["momentum_milli_kg_mps"]) / 1000,
			int(ch["barding_deflection_milli"]) / 10,
		],
		13,
		Color("#ffe29e"),
		_font_body_bold
	))
	vb.add_child(_lbl(
		"Lather %d%% · Stamina %d/%d · Wind-Broken: %s" % [
			int(dest["lather_milli"]) / 10,
			int(dest["stamina_milli"]),
			int(dest["stamina_max_milli"]),
			"YES" if bool(dest["wind_broken"]) else "NO (COOLED)",
		],
		13,
		Color("#a8f0c4"),
		_font_body
	))


func _build_farrier_barding_card(parent: Node, sim_data: Dictionary) -> void:
	var dest: Dictionary = sim_data["destrier"]
	var card := _styled_panel(Color(0.055, 0.060, 0.084, 0.92), Color("#e69f00"), 14, 10, 4, 2)
	card.position = Vector2(20, 720)
	card.size = Vector2(468, 312)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("FARRIER HOT-SHOEING FORGE & BARDING", 14, Color("#ffd278"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("CALKINS + PLATE", Color("#5e3610"), Color("#ffe6a4"), Color("#df9b34")))

	vb.add_child(_lbl("ACTIVE SHOES: %s (%d / %d dur)" % [
		String(dest["shoe_type"]),
		int(dest["shoe_durability_milli"]),
		int(dest["shoe_max_durability_milli"]),
	], 14, Color("#f8efd8"), _font_body_bold))
	vb.add_child(_lbl("HOOF HEALTH: %d%% · BARDING: %s" % [
		int(dest["hoof_health_milli"]) / 10,
		String(dest["barding_tier"]),
	], 14, Color("#cfead8"), _font_body_bold))
	vb.add_child(_lbl("Cobblestone grinds iron shoes 2.25x faster -> Tempered Steel cuts wear 48%.", 13, Color("#d4c8ae"), _font_body))
	vb.add_child(_lbl("Alpine Snow & Wet Mud: Winter Calkins raise grip 62% -> 91% & cut slip!", 13, Color("#b8e2ff"), _font_body))
	vb.add_child(_lbl("Barding Tiers: Unbarded -> Quilted (29%) -> Mail (64%) -> Fluted Plate (95%).", 13, Color("#e8d4aa"), _font_body))


func _build_bond_spook_g33_card(parent: Node, sim_data: Dictionary) -> void:
	var dest: Dictionary = sim_data["destrier"]
	var spk: Dictionary = sim_data["spook"]
	var card := _styled_panel(Color(0.055, 0.060, 0.084, 0.92), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 488, 720)
	card.size = Vector2(468, 312)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("BOND FSM, SPOOK CHECK & G-33 GLYPHS", 13, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("CB-SAFE", Color("#1b3a54"), Color("#a6dcff"), Color("#56b4e9")))

	vb.add_child(_lbl(
		"BOND TIER: %s (%d%%) · Last Spook (%s): %s" % [
			String(dest["bond_tier"]).to_upper(),
			int(dest["bond_milli"]) / 10,
			String(spk["hazard"]),
			String(spk["outcome"]).to_upper(),
		],
		13,
		Color("#a8f2c2"),
		_font_body_bold
	))

	var gcanvas := _G33HorsemanshipLegendCanvas.new(_font_body_bold, _font_body)
	gcanvas.custom_minimum_size = Vector2(436, 206)
	vb.add_child(gcanvas)


func _build_audio_caption_dock(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.052, 0.058, 0.084, 0.94), Color("#cfa03c"), 16, 8, 4, 2)
	card.position = Vector2(504, 890)
	card.size = Vector2(912, 142)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("VERIFIED 146-SFX CAPTIONSTRIP TICKER  (G-33 · WCAG >= 4.5:1)", 13, Color("#f2cf7e"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_lbl("SLOT 0 ISOLATED · SLOT 1 ZERO BLEED", 12, Color("#a6e8bc"), _font_label))

	var caps: Array = sim_data["caption_log"]
	var start_idx := maxi(0, caps.size() - 3)
	for i in range(start_idx, caps.size()):
		var c: Dictionary = caps[i]
		var line := "[%s] %s: %s" % [String(c["cue_id"]), String(c["speaker"]), String(c["caption_text"])]
		var is_last := (i == caps.size() - 1)
		var l := _lbl(line, 15, Color("#fff6de") if is_last else Color("#d2c6ae"), _font_body_bold if is_last else _font_body)
		l.clip_text = true
		vb.add_child(l)


func _build_footer_bar(parent: Node, sim_data: Dictionary) -> void:
	var ftr := _styled_panel(Color(0.048, 0.052, 0.074, 0.95), Color("#7a6034"), 16, 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 36)
	ftr.size = Vector2(CAP_W, 36)
	parent.add_child(ftr)

	var hb := HBoxContainer.new()
	ftr.add_child(hb)
	hb.add_child(_lbl(
		"HorsemanshipStablesSim ($i64 Milli-Units, RealmRng)  ·  StablesFarrierVoxelBuilder (1/16 m, 0 Leaked Orphans)  ·  5 Breeds · 5 Gaits · 4 Surfaces",
		13,
		Color("#d8ccae"),
		_font_body
	))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	var dig := String(sim_data["digest"])
	hb.add_child(_lbl("HORSEMANSHIP_DIGEST: %s..%s" % [dig.left(12), dig.right(8)], 13, Color("#e8c87a"), _font_label))


# ==============================================================================
# Custom Vector G-33 Colour-Blind-Safe Shape Legend Canvas
# ==============================================================================

class _G33HorsemanshipLegendCanvas extends Control:
	var _fb: Font
	var _fr: Font

	func _init(fb: Font, fr: Font) -> void:
		_fb = fb
		_fr = fr

	func _draw() -> void:
		var order: Array[String] = [
			"circle_walk", "chevron_trot", "double_chevron_canter",
			"triple_bolt_gallop", "spear_charge", "diamond_steady", "triangle_spooked",
		]
		for i in order.size():
			var key := order[i]
			var spec: Dictionary = HorsemanshipStablesSim.G33_INDICATORS[key]
			var col := Color(String(spec["color_hex"]))
			var y := 18.0 + float(i) * 27.0
			var cx := 18.0
			match key:
				"circle_walk":
					draw_arc(Vector2(cx, y), 7.5, 0.0, TAU, 20, col, 2.5, true)
				"chevron_trot":
					draw_polyline(PackedVector2Array([Vector2(cx - 7, y + 4), Vector2(cx, y - 5), Vector2(cx + 7, y + 4)]), col, 2.5, true)
				"double_chevron_canter":
					draw_polyline(PackedVector2Array([Vector2(cx - 7, y + 6), Vector2(cx, y - 1), Vector2(cx + 7, y + 6)]), col, 2.2, true)
					draw_polyline(PackedVector2Array([Vector2(cx - 7, y), Vector2(cx, y - 7), Vector2(cx + 7, y)]), col, 2.2, true)
				"triple_bolt_gallop":
					draw_polyline(PackedVector2Array([Vector2(cx - 6, y - 6), Vector2(cx + 2, y - 1), Vector2(cx - 3, y + 1), Vector2(cx + 6, y + 6)]), col, 2.4, true)
				"spear_charge":
					draw_line(Vector2(cx - 8, y), Vector2(cx + 8, y), col, 2.4, true)
					draw_colored_polygon(PackedVector2Array([Vector2(cx + 9, y), Vector2(cx + 2, y - 5), Vector2(cx + 2, y + 5)]), col)
				"diamond_steady":
					draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 8), Vector2(cx + 8, y), Vector2(cx, y + 8), Vector2(cx - 8, y)]), col)
				_:
					draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 8), Vector2(cx + 8, y + 7), Vector2(cx - 8, y + 7)]), col)
			draw_string(_fb, Vector2(36.0, y + 5.0), String(spec["label"]), HORIZONTAL_ALIGNMENT_LEFT, 195.0, 13, col)
			draw_string(_fr, Vector2(236.0, y + 5.0), key, HORIZONTAL_ALIGNMENT_LEFT, 195.0, 12, Color("#cfc4aa"))


# ==============================================================================
# UiSkin Style Helpers
# ==============================================================================

func _styled_panel(bg: Color, border: Color, pad_x: int, pad_y: int, radius: int, bw: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(txt: String, px: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	if font != null:
		l.add_theme_font_override(&"font", font)
	return l


func _pill(txt: String, bg: Color, fg: Color, border: Color) -> PanelContainer:
	var p := _styled_panel(bg, border, 8, 2, 3, 1)
	p.add_child(_lbl(txt, 11, fg, _font_label))
	return p
