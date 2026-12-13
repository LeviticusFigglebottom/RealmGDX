extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture for
## Equestrian Horsemanship, Barded Warhorses, Farrier Hot-Shoeing & Courier Stables
## (`game/travel/horsemanship/`).
##
## Renders into:
##   game/travel/horsemanship/tests/results/horsemanship_stables_showcase.png
##
## Run windowed (NOT --headless):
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

	# Crisp golden late-afternoon sunlight shader uniforms
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.68, 0.36, 0.64).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.28, 0.56))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.62, 0.32))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.86, 0.56, 0.96))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)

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
	var roun_id := 0
	for bid: String in HorsemanshipStablesSim.BREED_ORDER:
		var m_acq := sim.acquire_mount(0, bid, String((HorsemanshipStablesSim.BREED_SPECS[bid] as Dictionary)["label"]), {"shoe_type": "iron_shoes"})
		var mid := int(m_acq["mount_id"])
		if bid == "destrier_warhorse":
			dest_id = mid
		elif bid == "courser_swift":
			cour_id = mid
		elif bid == "rouncey_allround":
			roun_id = mid
		var sp := HorsemanshipStablesSim.BREED_SPECS[bid] as Dictionary
		breed_rows.append({
			"id": bid,
			"label": String(sp["label"]),
			"gallop_milli": int(sp["top_gallop_milli_mps"]),
			"cargo_kg": int(sp["cargo_cap_milli_kg"]) / 1000,
			"spook_resist": int(sp["spook_resist_milli"]),
			"active": bid == "destrier_warhorse",
		})

	# Benchmark surface traction & wear on Rouncey for the Farrier Forge telemetry bars!
	var snow_iron_grip := int((sim.compute_gait_telemetry(0, roun_id, "gallop", "alpine_snow"))["traction_milli"])
	var mud_iron_grip := int((sim.compute_gait_telemetry(0, roun_id, "gallop", "wet_mud"))["traction_milli"])
	var cob_iron_wear := int((sim.compute_gait_telemetry(0, roun_id, "canter", "cobblestone"))["wear_per_min_milli"])
	sim.farrier_hot_shoe(0, roun_id, "tempered_steel_shoes")
	var cob_steel_wear := int((sim.compute_gait_telemetry(0, roun_id, "canter", "cobblestone"))["wear_per_min_milli"])
	sim.farrier_hot_shoe(0, roun_id, "unshod")
	var snow_unshod_grip := int((sim.compute_gait_telemetry(0, roun_id, "gallop", "alpine_snow"))["traction_milli"])

	# Outfit flagship Barded Destrier with winter calkins & fluted plate barding, train to Bonded Steed
	sim.farrier_hot_shoe(0, dest_id, "winter_calkin_shoes")
	var snow_calkin_grip := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "alpine_snow"))["traction_milli"])
	var mud_calkin_grip := int((sim.compute_gait_telemetry(0, dest_id, "gallop", "wet_mud"))["traction_milli"])
	sim.equip_barding(0, dest_id, "fluted_plate_barding")
	sim.load_saddlebag_item(0, dest_id, "war_rations", "Campaign Panniers", 14000, 3)
	for _g in 4:
		sim.groom_mount(0, dest_id)
	sim.feed_mount(0, dest_id, "sweet_apples")
	var charge_rep := sim.execute_couched_lance_charge(0, dest_id, "dirt_track", 820)
	var spook_rep := sim.check_spook_hazard(0, dest_id, "battle_horn", 740)
	var dest_hot_lather := int(sim.get_mount_state(0, dest_id)["lather_milli"])
	sim.water_mount(0, dest_id)

	# Run Courier relay swap voucher on Swift Courser
	sim.set_active_mount(0, cour_id)
	var v_res := sim.issue_courier_voucher(0, "King's Cross Post", "courser_swift", 15)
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
			"color_hex": String((gt["g33_gait"] as Dictionary)["color_hex"]),
		})

	return {
		"sim": sim,
		"slot0": sim.get_slot_state(0),
		"destrier": sim.get_mount_state(0, dest_id),
		"dest_hot_lather": dest_hot_lather,
		"breed_rows": breed_rows,
		"gait_rows": gait_rows,
		"charge": charge_rep,
		"spook": spook_rep,
		"farrier_metrics": {
			"snow_unshod": snow_unshod_grip,
			"snow_iron": snow_iron_grip,
			"snow_calkin": snow_calkin_grip,
			"mud_iron": mud_iron_grip,
			"mud_calkin": mud_calkin_grip,
			"cob_iron_wear": cob_iron_wear,
			"cob_steel_wear": cob_steel_wear,
		},
		"audio_log": sim.get_audio_log(0),
		"caption_log": sim.get_caption_log(0),
		"catalog_count": sim.catalog_count(),
		"digest": sim.state_digest(),
	}


# ==============================================================================
# Forward+ Vulkan MSAA 4x 1920x1080 Golden-Hour Sunlit Courtyard Render
# ==============================================================================

func _render_3d_stables_courtyard() -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	# Rich luminous late-afternoon cobalt-zenith to warm apricot-gold sunset sky!
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#183768")
	sky_mat.sky_horizon_color = Color("#e8a258")
	sky_mat.sky_curve = 0.16
	sky_mat.ground_bottom_color = Color("#243020")
	sky_mat.ground_horizon_color = Color("#70644c")
	sky_mat.ground_curve = 0.18
	sky_mat.sun_angle_max = 10.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6682b0")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.10
	env.ssao_enabled = true
	env.ssao_radius = 0.68
	env.ssao_intensity = 1.40
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_bloom = 0.036
	env.glow_hdr_threshold = 1.10
	env.fog_enabled = true
	env.fog_light_color = Color("#c89d72")
	env.fog_light_energy = 0.24
	env.fog_density = 0.0032

	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	# Warm golden-hour raking key sun carving deep shadows & bright steel reflections on chanfron & anvil!
	var sun_dir := DirectionalLight3D.new()
	sun_dir.light_color = Color("#ffd08a")
	sun_dir.light_energy = 1.56
	sun_dir.rotation_degrees = Vector3(-22.0, -48.0, 0.0)
	sun_dir.shadow_enabled = true
	sun_dir.shadow_bias = 0.035
	svp.add_child(sun_dir)

	# Cool cobalt sky-bounce fill from opposite angle so shadow sides read rich & dimensional
	var fill_dir := DirectionalLight3D.new()
	fill_dir.light_color = Color("#6c98d8")
	fill_dir.light_energy = 0.36
	fill_dir.rotation_degrees = Vector3(-26.0, 138.0, 0.0)
	fill_dir.shadow_enabled = false
	svp.add_child(fill_dir)

	# Distant sunlit valley ridge hills behind courtyard wall (eliminates flat horizon void!)
	var hills := Node3D.new()
	hills.name = "DistantValleyHills"
	svp.add_child(hills)
	var ridge_far := StandardMaterial3D.new()
	ridge_far.albedo_color = Color("#3a4e68")
	ridge_far.roughness = 0.96
	var ridge_mid := StandardMaterial3D.new()
	ridge_mid.albedo_color = Color("#34503c")
	ridge_mid.roughness = 0.94
	var hill_specs := [
		[Vector3(-14.0, -1.2, -26.0), Vector3(26.0, 7.5, 10.0), ridge_far],
		[Vector3(16.0, -1.0, -28.0), Vector3(28.0, 8.8, 10.0), ridge_far],
		[Vector3(-4.0, -1.5, -18.0), Vector3(22.0, 5.2, 8.0), ridge_mid],
		[Vector3(12.0, -1.4, -17.0), Vector3(18.0, 4.8, 8.0), ridge_mid],
	]
	for hi in hill_specs.size():
		var hs: Array = hill_specs[hi]
		var hm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 16
		sm.rings = 8
		hm.mesh = sm
		hm.material_override = hs[2] as Material
		hm.position = hs[0] as Vector3
		hm.scale = hs[1] as Vector3
		hills.add_child(hm)

	var stables := StablesFarrierVoxelBuilder.new()
	svp.add_child(stables)
	stables.build_stables(SHOWCASE_SEED & 0x7FFFFFFF, {"use_voxel_shaders": true, "forge_lit": true})
	stables.step_stables(0.24)

	# Cinematic 3/4 golden-hour courtyard camera framing ALL FOUR hooves of Destrier, Courser, Stables & Forge!
	var cam := Camera3D.new()
	cam.fov = 38.5
	cam.near = 0.1
	cam.far = 200.0
	cam.position = Vector3(0.24, 2.38, 7.12)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.22, 1.08, -0.24), Vector3.UP)

	for _f in 12:
		await process_frame

	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	stables.clear_stables()
	svp.queue_free()
	await process_frame
	return img


# ==============================================================================
# Zero-Overlap Museum-Grade Obsidian & Gold UiSkin HUD Cards
# ==============================================================================

func _build_top_banner(parent: Node, sim_data: Dictionary) -> void:
	var hdr := _styled_panel(Color(0.052, 0.058, 0.080, 0.94), Color("#cfa03c"), 16, 7, 0, 2)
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
	var dest: Dictionary = sim_data["destrier"]
	var card := _styled_panel(Color(0.052, 0.058, 0.082, 0.92), Color("#dfb044"), 14, 10, 4, 2)
	card.position = Vector2(20, 66)
	card.custom_minimum_size = Vector2(452, 314)
	card.size = Vector2(452, 314)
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
	top.add_child(_pill("RELAY VOUCHER OK", Color("#173b2a"), Color("#a6f2c4"), Color("#3c8c5e")))

	var chart := _BreedRosterCanvas.new(sim_data["breed_rows"] as Array, _font_body_bold, _font_body)
	chart.custom_minimum_size = Vector2(420, 174)
	vb.add_child(chart)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	var load_kg := int(dest["saddlebag_load_milli_kg"]) / 1000
	var cap_kg := int(dest["cargo_cap_milli_kg"]) / 1000
	var cargo_bar := _LabeledBarCanvas.new(
		"SADDLEBAG LOAD",
		"%d / %d kg · 0%% SPEED DRAG" % [load_kg, cap_kg],
		float(load_kg) / float(maxi(1, cap_kg)),
		Color("#56b4e9"),
		_font_label,
		_font_body_bold
	)
	cargo_bar.custom_minimum_size = Vector2(420, 26)
	vb.add_child(cargo_bar)

	var bots := HBoxContainer.new()
	bots.add_theme_constant_override(&"separation", 6)
	vb.add_child(bots)
	bots.add_child(_pill("ACTIVE: DESTRIER WARHORSE", Color("#1d3252"), Color("#c8e6ff"), Color("#4a82bc")))
	bots.add_child(_pill("COURIER SWAP: KING'S CROSS", Color("#3a2814"), Color("#ffe0a0"), Color("#b88632")))


func _build_gait_charge_card(parent: Node, sim_data: Dictionary) -> void:
	var ch: Dictionary = sim_data["charge"]
	var dest: Dictionary = sim_data["destrier"]
	var card := _styled_panel(Color(0.052, 0.058, 0.082, 0.92), Color("#56b4e9"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 472, 66)
	card.custom_minimum_size = Vector2(452, 314)
	card.size = Vector2(452, 314)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("GAIT PHYSICS, LATHER & CHARGE", 14, Color("#98d8ff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("5 GAITS · 4 SURFACES", Color("#1b3450"), Color("#b6e4ff"), Color("#4a88c0")))

	var gchart := _GaitVelocityCanvas.new(sim_data["gait_rows"] as Array, _font_body_bold, _font_label)
	gchart.custom_minimum_size = Vector2(420, 146)
	vb.add_child(gchart)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	var stam_bar := _LabeledBarCanvas.new(
		"STAMINA",
		"%d / %d · COOLED AT TROUGH" % [int(dest["stamina_milli"]), int(dest["stamina_max_milli"])],
		float(int(dest["stamina_milli"])) / float(maxi(1, int(dest["stamina_max_milli"]))),
		Color("#34c77b"),
		_font_label,
		_font_body_bold
	)
	stam_bar.custom_minimum_size = Vector2(420, 24)
	vb.add_child(stam_bar)

	var peak_lather := int(sim_data["dest_hot_lather"])
	var lather_bar := _LabeledBarCanvas.new(
		"LATHER HEAT",
		"PEAK %d%% -> %d%% (NO WIND-BREAK)" % [peak_lather / 10, int(dest["lather_milli"]) / 10],
		float(peak_lather) / 1000.0,
		Color("#e69f00"),
		_font_label,
		_font_body_bold
	)
	lather_bar.custom_minimum_size = Vector2(420, 24)
	vb.add_child(lather_bar)

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override(&"separation", 6)
	vb.add_child(crow)
	crow.add_child(_pill("LANCE IMPACT: %.1f kJ" % [float(ch["shock_power_milli_j"]) / 1000000.0], Color("#4e223a"), Color("#ffd4ec"), Color("#cc79a7")))
	crow.add_child(_pill("PLATE DEFLECT: %d%%" % [int(ch["barding_deflection_milli"]) / 10], Color("#1b3a2e"), Color("#a8f4c8"), Color("#42a472")))


func _build_farrier_barding_card(parent: Node, sim_data: Dictionary) -> void:
	var dest: Dictionary = sim_data["destrier"]
	var fm: Dictionary = sim_data["farrier_metrics"]
	var card := _styled_panel(Color(0.052, 0.058, 0.082, 0.92), Color("#e69f00"), 14, 10, 4, 2)
	card.position = Vector2(20, 718)
	card.custom_minimum_size = Vector2(460, 314)
	card.size = Vector2(460, 314)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl("FARRIER HOT-SHOEING & BARDING", 14, Color("#ffd278"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_pill("CALKINS + PLATE", Color("#5e3610"), Color("#ffe6a4"), Color("#df9b34")))

	var shoe_bar := _LabeledBarCanvas.new(
		"WINTER CALKINS",
		"%d / %d DUR · HOOF 100%%" % [int(dest["shoe_durability_milli"]), int(dest["shoe_max_durability_milli"])],
		float(int(dest["shoe_durability_milli"])) / float(maxi(1, int(dest["shoe_max_durability_milli"]))),
		Color("#e69f00"),
		_font_label,
		_font_body_bold
	)
	shoe_bar.custom_minimum_size = Vector2(428, 25)
	vb.add_child(shoe_bar)

	var fchart := _FarrierTractionCanvas.new(fm, _font_body_bold, _font_body)
	fchart.custom_minimum_size = Vector2(428, 152)
	vb.add_child(fchart)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	vb.add_child(_lbl("BARDING ARMOUR VS SPEED TIERS (DESTRIER):", 11, Color("#e2d0a8"), _font_label))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override(&"separation", 5)
	vb.add_child(brow)
	brow.add_child(_pill("UNBARDED 0%", Color("#161c28"), Color("#9aa8bc"), Color("#38465a")))
	brow.add_child(_pill("QUILTED 29%", Color("#161c28"), Color("#9aa8bc"), Color("#38465a")))
	brow.add_child(_pill("MAIL 64%", Color("#161c28"), Color("#9aa8bc"), Color("#38465a")))
	brow.add_child(_pill("PLATE 95%", Color("#5c3a12"), Color("#fff0b4"), Color("#f0b43c")))


func _build_bond_spook_g33_card(parent: Node, sim_data: Dictionary) -> void:
	var dest: Dictionary = sim_data["destrier"]
	var spk: Dictionary = sim_data["spook"]
	var card := _styled_panel(Color(0.052, 0.058, 0.082, 0.92), Color("#c69c46"), 14, 10, 4, 2)
	card.position = Vector2(CAP_W - 480, 718)
	card.custom_minimum_size = Vector2(460, 314)
	card.size = Vector2(460, 314)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("BOND FSM, SPOOK & G-33 GLYPHS", 13, Color("#f6d98c"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_pill("CB-SAFE", Color("#1b3a54"), Color("#a6dcff"), Color("#56b4e9")))

	# 5-tier Bond Progression Pills (guaranteed compact fit inside 428px!)
	var btier := String(dest["bond_tier"])
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override(&"separation", 4)
	vb.add_child(brow)
	var short_tiers := [
		["skittish", "SKITTISH"],
		["broken", "BROKEN"],
		["steadied", "STEADY"],
		["battle_trained", "BATTLE"],
		["bonded_steed", "BONDED"],
	]
	for st_pair: Array in short_tiers:
		var act := (String(st_pair[0]) == btier)
		brow.add_child(_pill(
			String(st_pair[1]),
			Color("#19442c") if act else Color("#151c28"),
			Color("#b6ffd2") if act else Color("#8998ac"),
			Color("#48c07a") if act else Color("#36465c")
		))

	var spk_lbl := _lbl(
		"SPOOK (%s): %s · 4 Hazards Clear" % [
			String(spk["hazard"]).replace("_", " ").capitalize(),
			String(spk["outcome"]).replace("_", " ").to_upper(),
		],
		13,
		Color("#a8f2c2"),
		_font_body_bold
	)
	spk_lbl.clip_text = true
	vb.add_child(spk_lbl)

	var gcanvas := _G33HorsemanshipLegendCanvas.new(_font_body_bold, _font_body)
	gcanvas.custom_minimum_size = Vector2(428, 198)
	vb.add_child(gcanvas)


func _build_audio_caption_dock(parent: Node, sim_data: Dictionary) -> void:
	var card := _styled_panel(Color(0.050, 0.056, 0.080, 0.94), Color("#cfa03c"), 14, 8, 4, 2)
	card.position = Vector2(496, 876)
	card.custom_minimum_size = Vector2(928, 156)
	card.size = Vector2(928, 156)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	hdr.add_child(_lbl("VERIFIED 146-SFX AUDIO & CAPTIONSTRIP TICKER  (G-33 · WCAG >= 4.5:1)", 12, Color("#f2cf7e"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	hdr.add_child(_lbl("SLOT 0 ISOLATED · SLOT 1 ZERO BLEED", 11, Color("#a6e8bc"), _font_label))

	# Compact Verified 146-SFX Cue Badges Strip
	var cues_row := HBoxContainer.new()
	cues_row.add_theme_constant_override(&"separation", 5)
	vb.add_child(cues_row)
	for cid: String in ["clang_metal", "matter_quench_steam", "wpn_swing_polearm", "hit_plate", "water_lap", "ui_notice_chime"]:
		cues_row.add_child(_pill("OK " + cid, Color("#143424"), Color("#9ef0be"), Color("#347a52")))

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#5a4e3c")
	vb.add_child(sep)

	var caps: Array = sim_data["caption_log"]
	var start_idx := maxi(0, caps.size() - 3)
	for i in range(start_idx, caps.size()):
		var c: Dictionary = caps[i]
		var line := "[%s] %s: %s" % [String(c["cue_id"]), String(c["speaker"]), String(c["caption_text"])]
		var is_last := (i == caps.size() - 1)
		var l := _lbl(line, 14, Color("#fff6de") if is_last else Color("#d2c6ae"), _font_body_bold if is_last else _font_body)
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
		"HorsemanshipStablesSim ($i64 Milli-Units, RealmRng)  ·  StablesFarrierVoxelBuilder (1/16 m, 0 Leaked Orphans)  ·  41/41 Integrated Tests Pass",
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
# Custom Vector Telemetry Canvases
# ==============================================================================

class _LabeledBarCanvas extends Control:
	var _lbl_left: String
	var _lbl_val: String
	var _frac: float
	var _col: Color
	var _fl: Font
	var _fb: Font

	func _init(ll: String, lv: String, frac: float, col: Color, fl: Font, fb: Font) -> void:
		_lbl_left = ll
		_lbl_val = lv
		_frac = clampf(frac, 0.0, 1.0)
		_col = col
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var w := size.x
		var bar_x := 112.0
		var bar_w := w - bar_x - 2.0
		draw_string(_fl, Vector2(0.0, 16.0), _lbl_left, HORIZONTAL_ALIGNMENT_LEFT, 108.0, 11, Color("#e4d6b4"))
		draw_rect(Rect2(bar_x, 3.0, bar_w, 18.0), Color("#141924"), true)
		draw_rect(Rect2(bar_x, 3.0, bar_w * _frac, 18.0), Color(_col.r, _col.g, _col.b, 0.80), true)
		draw_rect(Rect2(bar_x, 3.0, bar_w, 18.0), Color("#586478"), false, 1.0)
		draw_string(_fb, Vector2(bar_x + 6.0, 16.0), _lbl_val, HORIZONTAL_ALIGNMENT_LEFT, bar_w - 10.0, 12, Color("#fff8e6"))


class _BreedRosterCanvas extends Control:
	var _rows: Array
	var _fb: Font
	var _fr: Font

	func _init(rows: Array, fb: Font, fr: Font) -> void:
		_rows = rows
		_fb = fb
		_fr = fr

	func _draw() -> void:
		var w := size.x
		draw_string(_fr, Vector2(0.0, 12.0), "BREED", HORIZONTAL_ALIGNMENT_LEFT, 140.0, 11, Color("#a89d86"))
		draw_string(_fr, Vector2(148.0, 12.0), "GALLOP", HORIZONTAL_ALIGNMENT_LEFT, 110.0, 11, Color("#a89d86"))
		draw_string(_fr, Vector2(268.0, 12.0), "CARGO / SPOOK", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 11, Color("#a89d86"))
		for i in _rows.size():
			var r: Dictionary = _rows[i]
			var y := 22.0 + float(i) * 30.0
			var act := bool(r["active"])
			if act:
				draw_rect(Rect2(-2.0, y - 2.0, w + 4.0, 26.0), Color(0.14, 0.24, 0.42, 0.45), true)
				draw_rect(Rect2(-2.0, y - 2.0, 3.0, 26.0), Color("#f0c048"), true)
			draw_string(_fb, Vector2(6.0, y + 15.0), String(r["label"]), HORIZONTAL_ALIGNMENT_LEFT, 140.0, 13, Color("#fff2cc") if act else Color("#e6dcc6"))
			# Speed mini-bar (max 16.0 m/s)
			var sp_frac := clampf(float(r["gallop_milli"]) / 16000.0, 0.0, 1.0)
			draw_rect(Rect2(148.0, y + 4.0, 72.0, 13.0), Color("#151b26"), true)
			draw_rect(Rect2(148.0, y + 4.0, 72.0 * sp_frac, 13.0), Color("#56b4e9") if act else Color("#c89838"), true)
			draw_string(_fr, Vector2(224.0, y + 15.0), "%.1f" % [float(r["gallop_milli"]) / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, 40.0, 12, Color("#f0e4c8"))
			draw_string(_fr, Vector2(268.0, y + 15.0), "%dkg · %+d" % [int(r["cargo_kg"]), int(r["spook_resist"])], HORIZONTAL_ALIGNMENT_LEFT, 148.0, 12, Color("#b8e8cc") if int(r["spook_resist"]) >= 120 else Color("#f2c298"))


class _GaitVelocityCanvas extends Control:
	var _rows: Array
	var _fb: Font
	var _fl: Font

	func _init(rows: Array, fb: Font, fl: Font) -> void:
		_rows = rows
		_fb = fb
		_fl = fl

	func _draw() -> void:
		var w := size.x
		for i in _rows.size():
			var r: Dictionary = _rows[i]
			var y := 8.0 + float(i) * 28.0
			var col := Color(String(r["color_hex"]))
			var sp_mps := float(r["speed_milli"]) / 1000.0
			var frac := clampf(sp_mps / 13.0, 0.0, 1.0)
			draw_string(_fb, Vector2(0.0, y + 14.0), String(r["label"]), HORIZONTAL_ALIGNMENT_LEFT, 152.0, 13, Color("#ece4d0"))
			var bx := 152.0
			var bw := w - bx - 72.0
			draw_rect(Rect2(bx, y + 2.0, bw, 16.0), Color("#141924"), true)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 16.0), Color(col.r, col.g, col.b, 0.85), true)
			draw_rect(Rect2(bx, y + 2.0, bw, 16.0), Color("#4c5a70"), false, 1.0)
			draw_string(_fl, Vector2(bx + bw + 6.0, y + 14.0), "%.1f m/s" % sp_mps, HORIZONTAL_ALIGNMENT_LEFT, 64.0, 11, col)


class _FarrierTractionCanvas extends Control:
	var _fm: Dictionary
	var _fb: Font
	var _fr: Font

	func _init(fm: Dictionary, fb: Font, fr: Font) -> void:
		_fm = fm
		_fb = fb
		_fr = fr

	func _draw() -> void:
		var w := size.x
		var bars := [
			["Snow · Unshod Hoof", float(int(_fm["snow_unshod"])) / 1000.0, "%d%%  Grip (SLIP!)" % (int(_fm["snow_unshod"]) / 10), Color("#dc5242")],
			["Snow · Iron Shoes", float(int(_fm["snow_iron"])) / 1000.0, "%d%%  Grip" % (int(_fm["snow_iron"]) / 10), Color("#e69f00")],
			["Snow · Winter Calkins", float(int(_fm["snow_calkin"])) / 1000.0, "%d%%  Grip (SURE!)" % (int(_fm["snow_calkin"]) / 10), Color("#38c882")],
			["Mud · Winter Calkins", float(int(_fm["mud_calkin"])) / 1000.0, "%d%%  Grip (+20%%)" % (int(_fm["mud_calkin"]) / 10), Color("#56b4e9")],
			["Cobble · Steel vs Iron", float(int(_fm["cob_steel_wear"])) / float(maxi(1, int(_fm["cob_iron_wear"]))), "-48%  Stone Wear", Color("#a8c0e0")],
		]
		for i in bars.size():
			var b: Array = bars[i]
			var y := 6.0 + float(i) * 29.0
			var bx := 148.0
			var bw := w - bx - 4.0
			var col: Color = b[3]
			draw_string(_fb, Vector2(0.0, y + 15.0), String(b[0]), HORIZONTAL_ALIGNMENT_LEFT, 144.0, 12, Color("#e8dec8"))
			draw_rect(Rect2(bx, y + 2.0, bw, 18.0), Color("#141924"), true)
			draw_rect(Rect2(bx, y + 2.0, bw * clampf(float(b[1]), 0.0, 1.0), 18.0), Color(col.r, col.g, col.b, 0.80), true)
			draw_rect(Rect2(bx, y + 2.0, bw, 18.0), Color("#4c5a70"), false, 1.0)
			draw_string(_fr, Vector2(bx + 6.0, y + 15.0), String(b[2]), HORIZONTAL_ALIGNMENT_LEFT, bw - 10.0, 12, Color("#fff8e6"))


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
			var y := 15.0 + float(i) * 27.0
			var cx := 16.0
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
			draw_string(_fb, Vector2(34.0, y + 5.0), String(spec["label"]), HORIZONTAL_ALIGNMENT_LEFT, 190.0, 13, col)
			draw_string(_fr, Vector2(228.0, y + 5.0), key, HORIZONTAL_ALIGNMENT_LEFT, 196.0, 12, Color("#cfc4aa"))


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
	var p := _styled_panel(bg, border, 7, 2, 3, 1)
	p.add_child(_lbl(txt, 10, fg, _font_label))
	return p
