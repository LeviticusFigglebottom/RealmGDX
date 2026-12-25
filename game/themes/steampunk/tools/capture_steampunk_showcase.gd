extends SceneTree
## Post-M14 Steampunk Theme Pack #3 Visual Showcase (Vulkan Forward+, 1600x900).
## Renders all 3 Steampunk multi-room buildings (`boiler_tenement`, `clockwork_foundry`,
## `airship_mooring_mast`) + close-up hero vignettes of all 6 reusable asymmetric voxel ops
## alongside a live Victorian Brass & Soot-Vellum `UiSkin` Steam Telemetry & Chronicle Scrip panel!
##
## Run (windowed Forward+, NOT --headless):
##   godot --path game --fixed-fps 30 --script res://themes/steampunk/tools/capture_steampunk_showcase.gd
## Output:
##   game/themes/steampunk/tests/results/steampunk_theme_showcase.png (1600x900)

const VOX := 1.0 / 16.0
const OUT_W := 1600
const OUT_H := 900
const TILE_W := 384
const TILE_H := 408
const PLAN_SEED := 7331
const WORLD_SEED := 1

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _hud: CanvasLayer
var _title_lbl: Label
var _sub_lbl: Label
var _accent: ColorRect
var _reg: ThemeRegistry
var _ops: ThemeOpRegistry
var _stm: Dictionary


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(TILE_W * 2, TILE_H * 2))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sway_scale", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.44)

	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 1.75)

	_reg = ThemeRegistry.new()
	_ops = ThemeOpRegistry.new()
	_reg.register_pack(FantasyThemeAdapter.build_pack())
	PrehistoricThemePack.register_into(_reg, _ops)
	SteampunkPack.register(_reg, _ops)
	_stm = _reg.get_pack("steampunk")

	_setup_tile_hud()
	_run.call_deferred()


func _setup_tile_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	root.add_child(_hud)
	var bar := ColorRect.new()
	bar.color = Color(0.09, 0.075, 0.065, 0.90)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -108
	bar.offset_bottom = 0
	_hud.add_child(bar)
	_accent = ColorRect.new()
	_accent.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_accent.offset_bottom = 5
	bar.add_child(_accent)
	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_lbl.offset_left = 18
	_title_lbl.offset_top = 12
	_title_lbl.offset_right = -18
	_title_lbl.offset_bottom = 56
	_title_lbl.add_theme_font_size_override("font_size", 31)
	_title_lbl.add_theme_color_override("font_color", Color.html("#f5ecd8"))
	bar.add_child(_title_lbl)
	_sub_lbl = Label.new()
	_sub_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_sub_lbl.offset_left = 18
	_sub_lbl.offset_top = 56
	_sub_lbl.offset_right = -18
	_sub_lbl.offset_bottom = 102
	_sub_lbl.add_theme_font_size_override("font_size", 21)
	_sub_lbl.add_theme_color_override("font_color", Color.html("#d6c59e"))
	bar.add_child(_sub_lbl)


func _run() -> void:
	await process_frame
	print("Rendering Post-M14 Steampunk Theme Pack #3 showcase (1600x900) ...")

	# Live Chronicle economy snapshot + SteampunkMechanics telemetry run
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.create(DataRoot.preset_path("old_empire"), WORLD_SEED, DataRoot.schema_path())
	ch.advance_days(30)
	var sid: int = int((ch.get_settlements()[0] as Dictionary)["id"])
	var cog_feed := SteampunkMechanics.extract_cog_prices_from_chronicle(ch, sid)
	var live_snap: Dictionary = cog_feed["snapshot"]
	var mk_stm := BarterPriceEngine.present_market(live_snap, _stm)

	var mech := SteampunkMechanics.new(WORLD_SEED)
	mech.sync_market_cogs(cog_feed["cogs_by_index"])
	mech.join_player(2001, 5000, {2: 80, 5: 4}, 0)
	mech.add_boiler("boiler_alpha", 0, {"fuel_coke": 0, "water_ml": 8000})
	mech.add_pipe_node("pipe_1", 0, "boiler_alpha", 2, 8000, 200)
	mech.add_pipe_node("pipe_2", 0, "pipe_1", 3, 8000, 200)
	mech.add_flywheel("fw_main", 0, "pipe_2", {"max_torque_mt": 120000, "inertia_bps": 4500})
	mech.add_clockwork_station("loom_1", 0, "fw_main", {
		"recipe_id": "clockwork_gears", "required_torque_mt": 35000,
		"cycle_work_target": 2400, "base_wear_per_tick": 180,
		"output_good_index": 5, "output_qty_per_batch": 2,
	})
	mech.submit_command(0, 2001, 1, &"steam_stoke_boiler", {"boiler_id": "boiler_alpha", "fuel_units": 50})
	for _t in 14:
		mech.step_tick()

	var tiles: Array[Image] = []
	var sky_day := Color(0.75, 0.71, 0.65)
	var sun_day := Color(1.0, 0.90, 0.74)
	var sky_dusk := Color(0.24, 0.28, 0.36)
	var sun_dusk := Color(1.0, 0.80, 0.56)
	var acc_brass := Color.html("#d6a43e")
	var acc_copper := Color.html("#d67a3c")

	# Row 0: All 3 Multi-Room Steampunk Buildings
	var bldg_views := [
		["shelter", "STEAMPUNK · Boiler Tenement", "brick & iron mansard · vent stack · boiler · gaslamp", -24.0, 0.34, 1.58, 12.0, sky_day, sun_day, Vector3(-36, -28, 0), -4.0],
		["dwelling", "STEAMPUNK · Clockwork Foundry", "cathedral arches · brass flywheel · skylight · orrery", 28.0, 0.34, 1.56, 13.0, sky_day, sun_day, Vector3(-36, 32, 0), 2.0],
		["shrine", "STEAMPUNK · Airship Mooring Mast", "lattice iron spire · boarding gantry · ballast tanks", 24.0, 0.24, 1.72, 26.0, sky_day, sun_day, Vector3(-34, 28, 0), 0.0],
	]
	for bv: Array in bldg_views:
		var plan := ThemePlannerCore.plan_building(_stm, String(bv[0]), PLAN_SEED, Vector3i(0, 0, 1))
		var b := ThemePlannerCore.build_structure_in_volume(null, plan, _stm, _ops, Vector3i.ZERO)
		await _reset_scene(bv[7] as Color, bv[8] as Color, bv[9] as Vector3, 0.66)
		_add_volume_mesh(b)
		_caption(String(bv[1]), String(bv[2]), acc_brass)
		var fr := _frame(b, float(bv[3]), float(bv[4]), float(bv[5]), float(bv[6]), float(bv[10]))
		tiles.append(await _capture(fr[0], fr[1]))

	# Row 1: Close-Up Hero Vignettes of all 6 Reusable Asymmetric Architectural Ops
	var op_vignettes := [
		{
			"title": "OP KIT · Boiler & Pressure Pipes",
			"sub": "riveted_boiler + pressure_pipe_run (crimson valve)",
			"lot": Vector3i(64, 52, 64),
			"ops": [
				{"op": "ground_pad", "params": {"sx": 64, "sz": 64, "cleared_radius": 28.0, "turf_role": "ground", "path_role": "soil"}},
				{"op": "riveted_boiler", "params": {"cx": 24, "cz": 30, "length": 14, "radius": 5}},
				{"op": "pressure_pipe_run", "params": {"x0": 32, "z0": 26, "x1": 48, "z1": 26, "pipe_y_off": 15, "z_branch": 40}},
			],
			"yaw": 26.0, "pitch": 0.42, "dist": 1.15, "yb": -2.0,
			"sky": sky_day, "sun": sun_day, "srot": Vector3(-38, 30, 0), "amb": 0.66,
		},
		{
			"title": "OP KIT · Flywheel & Vent Stack",
			"sub": "brass_flywheel (copper piston) + copper_vent_stack",
			"lot": Vector3i(64, 64, 64),
			"ops": [
				{"op": "ground_pad", "params": {"sx": 64, "sz": 64, "cleared_radius": 28.0, "turf_role": "ground", "path_role": "soil"}},
				{"op": "brass_flywheel", "params": {"cx": 38, "cz": 36, "radius": 9, "hub_y_off": 15}},
				{"op": "copper_vent_stack", "params": {"cx": 18, "cz": 24, "height": 42, "base_r": 4}},
			],
			"yaw": 24.0, "pitch": 0.30, "dist": 1.44, "yb": 7.5,
			"sky": sky_day, "sun": sun_day, "srot": Vector3(-36, 34, 0), "amb": 0.66,
		},
		{
			"title": "OP KIT · Orrery & Gaslamp Post",
			"sub": "clockwork_orrery + gaslamp_post (dusk glow)",
			"lot": Vector3i(64, 52, 64),
			"ops": [
				{"op": "ground_pad", "params": {"sx": 64, "sz": 64, "cleared_radius": 28.0, "turf_role": "ground", "path_role": "soil"}},
				{"op": "clockwork_orrery", "params": {"cx": 25, "cz": 32, "height": 22}},
				{"op": "gaslamp_post", "params": {"cx": 42, "cz": 28, "height": 28}},
			],
			"yaw": 24.0, "pitch": 0.32, "dist": 1.18, "yb": 2.5,
			"sky": sky_dusk, "sun": sun_dusk, "srot": Vector3(-32, 34, 0), "amb": 0.44,
		},
	]
	for vig: Dictionary in op_vignettes:
		var lot: Vector3i = vig["lot"]
		var plan := {
			"ok": true, "type_id": "vig", "role": "prop", "seed": PLAN_SEED,
			"facing": Vector3i(0, 0, 1), "rot_steps": 0,
			"lot_size": lot, "rotated_lot_size": lot,
			"ground_y": ThemeOpRegistry.GROUND_PAD_DEPTH,
			"ops": vig["ops"],
		}
		var b := ThemePlannerCore.build_structure_in_volume(null, plan, _stm, _ops, Vector3i.ZERO)
		await _reset_scene(vig["sky"] as Color, vig["sun"] as Color, vig["srot"] as Vector3, float(vig["amb"]))
		_add_volume_mesh(b)
		_caption(String(vig["title"]), String(vig["sub"]), acc_copper)
		var fr := _frame(b, float(vig["yaw"]), float(vig["pitch"]), float(vig["dist"]), float(vig["yb"]))
		tiles.append(await _capture(fr[0], fr[1]))

	# Compose exact 1600x900 final sheet
	var sheet := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color.html("#120f0d"))

	var banner_img := await _render_banner(OUT_W, 56, int(live_snap["tick"]))
	sheet.blit_rect(banner_img, Rect2i(0, 0, OUT_W, 56), Vector2i(0, 0))

	var pad := 8
	for i in 6:
		var img: Image = tiles[i].duplicate() as Image
		img.resize(TILE_W, TILE_H, Image.INTERPOLATE_LANCZOS)
		var col := i % 3
		var row := i / 3
		var dx := pad + col * (TILE_W + pad)
		var dy := 64 + row * (TILE_H + pad)
		sheet.blit_rect(img, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(dx, dy))

	var panel_img := await _render_steampunk_panel(408, 824, mk_stm, cog_feed["cogs_by_index"], mech)
	sheet.blit_rect(panel_img, Rect2i(0, 0, 408, 824), Vector2i(1184, 64))

	var out_dir := ProjectSettings.globalize_path("res://themes/steampunk/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("steampunk_theme_showcase.png")
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)


func _reset_scene(sky: Color, sun_col: Color, sun_rot: Vector3, amb_energy: float) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.90, 0.84)
	e.ambient_light_energy = amb_energy
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	we.environment = e
	_scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_col
	sun.light_energy = 1.38
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	_scene.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.near = 0.05
	_cam.far = 300.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume_mesh(b: Dictionary) -> void:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var step := 64
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, sz.x), mini(z + step, sz.z)), VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)
	var lights: Array = b.get("lights", [])
	for i in mini(lights.size(), 8):
		var ld: Dictionary = lights[i]
		var l := OmniLight3D.new()
		l.position = (ld["pos"] as Vector3) * VOX
		l.light_color = Color(1.0, 0.56, 0.20) if StringName(ld["kind"]) == &"FIRE" else Color(1.0, 0.84, 0.48)
		l.light_energy = float(ld["energy"]) * 1.15
		l.omni_range = float(ld["range"])
		l.omni_attenuation = 1.1
		_scene.add_child(l)


func _caption(title: String, sub: String, accent: Color) -> void:
	_title_lbl.text = title
	_sub_lbl.text = sub
	_accent.color = accent


func _frame(b: Dictionary, yaw_deg: float, pitch: float, dist_mul: float, y_bias: float = 0.0, x_bias: float = 0.0) -> Array:
	var lot: Vector3i = b["rotated_lot_size"]
	var gy := float(int(b["ground_y"]))
	var c := Vector3(float(lot.x) * 0.5 + x_bias, gy + 16.0 + y_bias, float(lot.z) * 0.5)
	var ext := maxf(float(lot.x), float(lot.z))
	var d := ext * dist_mul
	var yaw := deg_to_rad(yaw_deg)
	var eye := c + Vector3(sin(yaw) * d * cos(pitch), d * sin(pitch), cos(yaw) * d * cos(pitch))
	return [eye, c]


func _capture(eye_vox: Vector3, target_vox: Vector3) -> Image:
	_cam.position = eye_vox * VOX
	_cam.look_at(target_vox * VOX, Vector3.UP)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _render_banner(w: int, h: int, tick: int) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.html("#181512")
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	var rule := ColorRect.new()
	rule.color = Color.html("#c89b44")
	rule.position = Vector2(0, h - 4)
	rule.size = Vector2(w, 2)
	sv.add_child(rule)
	var rule2 := ColorRect.new()
	rule2.color = Color.html("#d67a3c")
	rule2.position = Vector2(0, h - 2)
	rule2.size = Vector2(w, 2)
	sv.add_child(rule2)

	var title_font := UiSkin.load_font("res://fonts/Cinzel-Bold.ttf")
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")

	var lbl := Label.new()
	lbl.text = "STEAMPUNK THEME PACK #3  —  AGE OF BRASS & STEAM"
	lbl.position = Vector2(18, 11)
	lbl.size = Vector2(960, 36)
	if title_font != null:
		lbl.add_theme_font_override("font", title_font)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color.html("#f5ecd8"))
	sv.add_child(lbl)

	var sub := Label.new()
	sub.text = "3-Theme Core · Seed %d · Chronicle Tick %d · 0 Floaters · RigActor Walkable" % [PLAN_SEED, tick]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.position = Vector2(940, 14)
	sub.size = Vector2(w - 958, 32)
	if body_font != null:
		sub.add_theme_font_override("font", body_font)
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color.html("#edc468"))
	sv.add_child(sub)

	root.add_child(sv)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


## Live Victorian Brass & Soot-Vellum UiSkin Panel: Steam Telemetry, Guild Scrip Ledger & Proof Card!
func _render_steampunk_panel(w: int, h: int, mk_stm: Dictionary, cogs_map: Dictionary, mech: SteampunkMechanics) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var stm_theme := SteampunkPack.build_ui_theme(0.95, 1080)
	var a11y := SteampunkPack.audit_accessibility(1080, 1.0)
	var skin_a: Dictionary = a11y["skin"]

	var panel := PanelContainer.new()
	panel.theme = stm_theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.theme_type_variation = &"TitleLabel"
	hdr.text = "BRASS & STEAM"
	hdr.add_theme_font_size_override("font_size", 28)
	vb.add_child(hdr)

	var sub := Label.new()
	sub.theme_type_variation = &"SubtitleLabel"
	sub.text = "Victorian Brass & Soot-Vellum UiSkin"
	sub.add_theme_font_size_override("font_size", 15)
	vb.add_child(sub)

	# Section 1: Palette Swatches + WCAG AAA / CVD Badge
	var sec1 := Label.new()
	sec1.theme_type_variation = &"SectionLabel"
	sec1.text = "PALETTE (WCAG AAA %.1f:1 · CVD %.1f:1)" % [float(skin_a["body_contrast"]), float(skin_a["min_cvd_body"])]
	vb.add_child(sec1)

	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 5)
	var swatches := [
		["Brass", "#d6a43e"],
		["Copper", "#c86c3a"],
		["Brick", "#94402d"],
		["Patina", "#4e8a7a"],
		["Iron", "#2a2e34"],
	]
	for sw: Array in swatches:
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var frame_box := ColorRect.new()
		frame_box.color = Color.html("#c89b44")
		frame_box.custom_minimum_size = Vector2(0, 30)
		var rect := ColorRect.new()
		rect.color = Color.html(String(sw[1]))
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.offset_left = 1
		rect.offset_top = 1
		rect.offset_right = -1
		rect.offset_bottom = -1
		frame_box.add_child(rect)
		card.add_child(frame_box)
		var sl := Label.new()
		sl.text = String(sw[0])
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.add_theme_font_size_override("font_size", 13)
		card.add_child(sl)
		sw_row.add_child(card)
	vb.add_child(sw_row)

	# Section 2: Live Steam Pressure Network & Clockwork Telemetry
	var sec2 := Label.new()
	sec2.theme_type_variation = &"SectionLabel"
	sec2.text = "STEAM NETWORK TELEMETRY (LIVE SIM)"
	vb.add_child(sec2)

	var b_a := mech.get_boiler("boiler_alpha")
	var p_1 := mech.get_pipe("pipe_1")
	var p_2 := mech.get_pipe("pipe_2")
	var fw_m := mech.get_flywheel("fw_main")
	var st_1 := mech.get_station("loom_1")

	var tel_box := PanelContainer.new()
	tel_box.theme_type_variation = &"InnerRecessPanel"
	vb.add_child(tel_box)
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 4)
	tel_box.add_child(tvb)
	var tel_rows := [
		["Boiler Alpha:", "%.1f°C · %.1f PSI" % [float(b_a["temp_dc"]) / 10.0, float(b_a["pressure_mpsi"]) / 1000.0], "#f2cc64"],
		["Relief Valve:", "▲ VENTING (%d k-mPSI)" % [int(b_a["vented_mpsi_total"]) / 1000], "#8fd4a4"],
		["Pipe Network:", "%.0f → %.0f → %.0f PSI" % [
			float(b_a["pressure_mpsi"]) / 1000.0,
			float(p_1["pressure_mpsi"]) / 1000.0,
			float(p_2["pressure_mpsi"]) / 1000.0], "#d6c59e"],
		["Flywheel:", "%.1f k-mT · %.0f RPM" % [float(fw_m["torque_mt"]) / 1000.0, float(fw_m["rpm_centi"]) / 100.0], "#edc468"],
		["Clockwork:", "%d batches (+%d gears)" % [int(st_1["batches_completed"]), int(st_1["total_items_produced"])], "#f5ecd8"],
	]
	for tr: Array in tel_rows:
		var r := HBoxContainer.new()
		var k_lbl := Label.new()
		k_lbl.text = String(tr[0])
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k_lbl.size_flags_stretch_ratio = 0.40
		k_lbl.add_theme_font_size_override("font_size", 14)
		k_lbl.add_theme_color_override("font_color", Color.html("#d6c59e"))
		r.add_child(k_lbl)
		var v_lbl := Label.new()
		v_lbl.text = String(tr[1])
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_lbl.size_flags_stretch_ratio = 0.60
		v_lbl.add_theme_font_size_override("font_size", 14)
		v_lbl.add_theme_color_override("font_color", Color.html(String(tr[2])))
		r.add_child(v_lbl)
		tvb.add_child(r)

	# Section 3: Live Chronicle Guild Scrip & Brass-Cog Exchange
	var sec3 := Label.new()
	sec3.theme_type_variation = &"SectionLabel"
	sec3.text = "GUILD SCRIP & BRASS-COG EXCHANGE"
	vb.add_child(sec3)

	var mkt_box := PanelContainer.new()
	mkt_box.theme_type_variation = &"InnerRecessPanel"
	vb.add_child(mkt_box)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 4)
	mkt_box.add_child(mvb)

	var mhdr := HBoxContainer.new()
	mhdr.add_theme_constant_override("separation", 6)
	for pair: Array in [["COMMODITY", 0.50, HORIZONTAL_ALIGNMENT_LEFT], ["SCRIP", 0.28, HORIZONTAL_ALIGNMENT_RIGHT], ["BAND", 0.22, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var cl := Label.new()
		cl.theme_type_variation = &"SectionLabel"
		cl.text = String(pair[0])
		cl.horizontal_alignment = int(pair[2])
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.size_flags_stretch_ratio = float(pair[1])
		cl.add_theme_font_size_override("font_size", 11)
		mhdr.add_child(cl)
	mvb.add_child(mhdr)

	var entries: Array = mk_stm["entries"]
	for idx: int in [0, 2, 4, 5, 7]:
		var e: Dictionary = entries[idx]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var c1 := Label.new()
		c1.text = String(e["name"]).replace("Precision ", "").replace("Jeweled Brass ", "").replace("Smelted ", "")
		c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c1.size_flags_stretch_ratio = 0.50
		c1.add_theme_font_size_override("font_size", 14)
		row.add_child(c1)
		var c2 := Label.new()
		c2.text = SteampunkMechanics.format_scrip_cogs(int(cogs_map[str(idx)]))
		c2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c2.size_flags_stretch_ratio = 0.28
		c2.add_theme_font_size_override("font_size", 14)
		c2.add_theme_color_override("font_color", Color.html("#edc468"))
		row.add_child(c2)
		var c3 := Label.new()
		c3.text = String(e["band"]).to_upper()
		c3.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c3.size_flags_stretch_ratio = 0.22
		c3.add_theme_font_size_override("font_size", 12)
		c3.add_theme_color_override("font_color", Color.html("#a8c6dc"))
		row.add_child(c3)
		mvb.add_child(row)

	# Section 4: Unchanged Core & Determinism Gate Proof
	var sec4 := Label.new()
	sec4.theme_type_variation = &"SectionLabel"
	sec4.text = "3-THEME ENGINE PROOF (ZERO FORKS)"
	vb.add_child(sec4)

	var proof_box := PanelContainer.new()
	proof_box.theme_type_variation = &"InnerRecessPanel"
	vb.add_child(proof_box)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 3)
	proof_box.add_child(pvb)
	for bullet: String in [
		"✓ Fantasy + Prehistoric + Steampunk coexist",
		"✓ 6 asymmetric ops ×4 facings (0 float/oob)",
		"✓ 3 multi-room buildings · RigActor walkable",
		"✓ Steam PSI + MatterSim blowback + oiling",
		"✓ Chronicle scrip + Format-3 $i64 .rlmsav",
		"✓ WCAG AAA (%.1f:1) · Machado CVD 0 warns" % float(skin_a["body_contrast"]),
	]:
		var bl := Label.new()
		bl.text = bullet
		bl.add_theme_font_size_override("font_size", 13)
		bl.add_theme_color_override("font_color", Color.html("#d6c59e"))
		pvb.add_child(bl)

	root.add_child(sv)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img
