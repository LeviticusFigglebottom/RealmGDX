extends SceneTree
## Renders TWO windowed 6x4 contact sheets for the 24 canonical M3 cottages (CottageShowcase.entries()):
##   1. results/contact_sheet_exterior.png  — front-3/4 exterior views on biome-tinted ground pads
##   2. results/contact_sheet_interior.png  — steep-3/4 dollhouse interior cutaways (ground; ground+upper
##                                            split for multi-storey houses)
## Run (windowed, NOT --headless):
##   godot --path spikes/cottages --fixed-fps 30 --script res://tools/render_sheets.gd -- [out=results]

const VOX := 1.0 / 16.0
const COLS := 6
const ROWS := 4
const TILE_W := 540
const TILE_H := 380
const CAP_H := 42

var _out_dir := "res://results"
var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _scene: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _env: WorldEnvironment
var _hud: CanvasLayer
var _cap_label: Label
var _badge_label: Label


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out_dir = a.substr(4)
	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.92
	_mat.metallic_specular = 0.22
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_setup_hud()
	_run.call_deferred()


func _setup_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	root.add_child(_hud)
	var bar := ColorRect.new()
	bar.color = Color(0.08, 0.09, 0.11, 0.88)
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -CAP_H
	bar.offset_bottom = 0
	_hud.add_child(bar)

	_cap_label = Label.new()
	_cap_label.anchor_left = 0.0
	_cap_label.anchor_right = 1.0
	_cap_label.anchor_top = 0.0
	_cap_label.anchor_bottom = 1.0
	_cap_label.offset_left = 10
	_cap_label.offset_right = -10
	_cap_label.offset_top = 2
	_cap_label.offset_bottom = -2
	_cap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cap_label.add_theme_font_size_override(&"font_size", 13)
	_cap_label.add_theme_color_override(&"font_color", Color(0.95, 0.94, 0.90))
	bar.add_child(_cap_label)

	var badge_bg := ColorRect.new()
	badge_bg.color = Color(0.08, 0.09, 0.11, 0.78)
	badge_bg.anchor_left = 1.0
	badge_bg.anchor_right = 1.0
	badge_bg.anchor_top = 0.0
	badge_bg.anchor_bottom = 0.0
	badge_bg.offset_left = -138
	badge_bg.offset_right = -6
	badge_bg.offset_top = 6
	badge_bg.offset_bottom = 28
	_hud.add_child(badge_bg)

	_badge_label = Label.new()
	_badge_label.anchor_left = 0.0
	_badge_label.anchor_right = 1.0
	_badge_label.anchor_top = 0.0
	_badge_label.anchor_bottom = 1.0
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override(&"font_size", 12)
	_badge_label.add_theme_color_override(&"font_color", Color(0.95, 0.86, 0.58))
	badge_bg.add_child(_badge_label)


func _reset_scene(sky_col: Color, interior: bool) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky_col
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.86, 0.94) if not interior else Color(0.96, 0.92, 0.86)
	e.ambient_light_energy = 0.52 if not interior else 0.58
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	_env.environment = e
	_scene.add_child(_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 34, 0) if not interior else Vector3(-62, 26, 0)
	_sun.light_energy = 1.25 if not interior else 1.05
	_sun.light_color = Color(1.0, 0.95, 0.86)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	_scene.add_child(_sun)

	_fill = DirectionalLight3D.new()
	_fill.rotation_degrees = Vector3(-25, -130, 0)
	_fill.light_energy = 0.42
	_fill.light_color = Color(0.78, 0.86, 1.0)
	_fill.shadow_enabled = false
	_scene.add_child(_fill)

	_cam = Camera3D.new()
	_cam.fov = 36.0 if not interior else 38.0
	_cam.near = 0.05
	_cam.far = 250.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume(vol: VoxelVolume, offset := Vector3.ZERO) -> void:
	var sz := vol.get_size()
	var step := 64
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, sz.x), mini(z + step, sz.z)), VOX, offset)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)


func _add_omni(at: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = at * VOX
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.15
	_scene.add_child(l)


func _add_ground_pad_world(plan: BuildingPlan, info: Dictionary, ground_y: int) -> void:
	var fp: Rect2i = info.footprint
	var cx := (fp.position.x + fp.end.x - 1) * 0.5
	var cz := (fp.position.y + fp.end.y - 1) * 0.5
	var w := float(fp.size.x + 36)
	var d := float(fp.size.y + 36)
	var bm := BoxMesh.new()
	bm.size = Vector3(w * VOX, 8.0 * VOX, d * VOX)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = _biome_ground_color(plan.biome)
	sm.roughness = 0.98
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = sm
	mi.position = Vector3(cx, ground_y - 4.0, cz) * VOX
	_scene.add_child(mi)
	# Earth path apron aligned directly with the rotated world door_world_pos along door_facing.
	var dw: Vector3i = info.door_world_pos
	var df: Vector3i = info.door_facing
	var edge_dist := 24.0
	var path_len := 22.0
	var along_x := df.x != 0
	var pm := BoxMesh.new()
	pm.size = Vector3((path_len if along_x else 18.0) * VOX, 0.25 * VOX, (18.0 if along_x else path_len) * VOX)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#866948")
	pmat.roughness = 0.98
	var pmi := MeshInstance3D.new()
	pmi.mesh = pm
	pmi.material_override = pmat
	var p_centre := Vector3(dw.x, ground_y + 0.05, dw.z) + Vector3(df.x, 0.0, df.z) * (12.0 + path_len * 0.5)
	pmi.position = p_centre * VOX
	_scene.add_child(pmi)


func _biome_ground_color(biome: StringName) -> Color:
	match biome:
		&"ashlands", &"obsidian_fields":
			return Color("#403c39")
		&"underdeep":
			return Color("#343238")
		&"oasis", &"desert_dunes":
			return Color("#c4a86e")
		&"steppe", &"savanna":
			return Color("#928650")
		&"highland_moor", &"alpine", &"coastal_cliffs":
			return Color("#5c6a3e")
		&"taiga", &"pine_upland":
			return Color("#4c6438")
		&"fen", &"lakeland":
			return Color("#4e6a3a")
		&"witchwood", &"blighted_land":
			return Color("#445238")
		&"blossom_vale":
			return Color("#6a8c3c")
		&"karst", &"chalk_downs":
			return Color("#788a4a")
		&"jungle":
			return Color("#3d682a")
		_:
			return Color("#5c7e30")


func _biome_sky_color(biome: StringName, cond: StringName) -> Color:
	if cond == &"burned":
		return Color("#8c949e")
	if cond == &"ruined":
		return Color("#96a6b4")
	match biome:
		&"ashlands":
			return Color("#928680")
		&"underdeep":
			return Color("#52505c")
		&"oasis":
			return Color("#b8d4e6")
		&"steppe":
			return Color("#b4cce0")
		&"witchwood":
			return Color("#8ea2a6")
		_:
			return Color("#a8c4dc")


func _capture_tile() -> Image:
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != TILE_W or img.get_height() != TILE_H:
		img.resize(TILE_W, TILE_H, Image.INTERPOLATE_LANCZOS)
	return img


func _draw_border(sheet: Image, col: int, row: int, border_col: Color) -> void:
	var x0 := col * TILE_W
	var y0 := row * TILE_H
	for x in range(x0, x0 + TILE_W):
		sheet.set_pixel(x, y0, border_col)
		sheet.set_pixel(x, y0 + TILE_H - 1, border_col)
	for y in range(y0, y0 + TILE_H):
		sheet.set_pixel(x0, y, border_col)
		sheet.set_pixel(x0 + TILE_W - 1, y, border_col)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var entries := CottageShowcase.entries()
	var sheet_ext := Image.create(COLS * TILE_W, ROWS * TILE_H, false, Image.FORMAT_RGB8)
	var sheet_int := Image.create(COLS * TILE_W, ROWS * TILE_H, false, Image.FORMAT_RGB8)
	var abs_out := ProjectSettings.globalize_path(_out_dir)
	DirAccess.make_dir_recursive_absolute(abs_out)

	await process_frame
	for i in entries.size():
		var ent: Dictionary = entries[i]
		var plan := CottageGrammar.plan_for(ent.b, ent.ctx)
		var pf := CottageGrammar.prefab(plan)
		var col := i % COLS
		var row := i / COLS

		# ---- 1. Exterior front-3/4 tile ----
		var img_ext: Image = await _render_exterior(i, ent, plan, pf)
		sheet_ext.blit_rect(img_ext, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(col * TILE_W, row * TILE_H))
		_draw_border(sheet_ext, col, row, Color(0.14, 0.16, 0.19))

		# ---- 2. Interior cutaway tile ----
		var img_int: Image = await _render_interior(i, ent, plan, pf)
		sheet_int.blit_rect(img_int, Rect2i(0, 0, TILE_W, TILE_H), Vector2i(col * TILE_W, row * TILE_H))
		_draw_border(sheet_int, col, row, Color(0.14, 0.16, 0.19))
		print("SHEET %02d/%02d %s (%s %s %s %.1fst %s)" % [i + 1, entries.size(), ent.id, plan.culture, plan.role, plan.shape, plan.storeys, plan.condition])

	var ext_path := abs_out.path_join("sheet_24_cottages_exterior.png")
	var int_path := abs_out.path_join("sheet_24_cottages_interior.png")
	sheet_ext.save_png(ext_path)
	sheet_int.save_png(int_path)
	print("SAVED %s" % ext_path)
	print("SAVED %s" % int_path)
	print("RENDER DONE in %d ms" % [Time.get_ticks_msec() - t0])
	quit(0)


func _render_exterior(idx: int, ent: Dictionary, plan: BuildingPlan, pf: Dictionary) -> Image:
	# Stamp the rotated house into a real world volume so all 4 cardinal facings (S/N/E/W) are visually verified!
	var ground_y := 12
	var lot_w := maxi(plan.lot.size.x, 176)
	var lot_d := maxi(plan.lot.size.y, 176)
	var top_h := ground_y + (int(pf.hi.y) - int(pf.y0)) + 24
	var world := VoxelVolume.new()
	world.create(Vector3i(lot_w + 32, maxi(120, top_h), lot_d + 32))
	(pf.pal as VoxelPalette).apply_to(world)
	var info := CottageGrammar.stamp(plan, pf, world, Vector3i(16, ground_y, 16), {ground_id = 0})
	# Remove buried foundation voxels below ground_y so the ground pad mesh reads cleanly around the plinth.
	world.fill_box(Vector3i(0, 0, 0), Vector3i(world.get_size().x - 1, ground_y - 1, world.get_size().z - 1), 0)

	await _reset_scene(_biome_sky_color(plan.biome, plan.condition), false)
	_add_ground_pad_world(plan, info, ground_y)
	_add_volume(world)
	# Frame the rotated house tightly from a front-3/4 angle relative to info.door_facing (road side).
	var fp: Rect2i = info.footprint
	var wy_hi := ground_y + (int(pf.hi.y) - int(pf.y0))
	var bmin := Vector3(fp.position.x, ground_y, fp.position.y)
	var bmax := Vector3(fp.end.x, wy_hi + 1, fp.end.y)
	var centre := (bmin + bmax) * 0.5
	centre.y -= (bmax.y - bmin.y) * 0.04    # compensate for bottom caption bar while leaving head margin
	var ext := (bmax - bmin) * 0.5
	# Pick local azimuth side so the front door is NEVER occluded behind a T/L wing, and lean-tos stay visible.
	var az_local := 31.0
	if not plan.wing.is_empty():
		var door_b := float(plan.door_bay())
		var wing_c := float(plan.wing_bay0()) + float(plan.wing.bays) * 0.5
		az_local = -32.0 if door_b < wing_c else 32.0
	elif plan.lean_to.get("side", &"") == &"west":
		az_local = -31.0
	var df: Vector3i = info.door_facing
	var base_az := atan2(float(df.x), float(df.z))
	var az := base_az + deg_to_rad(az_local)
	var el := deg_to_rad(25.0)
	var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)).normalized()
	# Rotate key/fill lights with the facing so every rotated house has consistent crisp front-3/4 sunlit modeling.
	_sun.rotation_degrees = Vector3(-42.0, rad_to_deg(base_az) + 34.0, 0.0)
	_fill.rotation_degrees = Vector3(-25.0, rad_to_deg(base_az) - 130.0, 0.0)
	var right := Vector3.UP.cross(dir).normalized()
	var up := dir.cross(right).normalized()
	var proj_w := absf(right.x) * ext.x + absf(right.y) * ext.y + absf(right.z) * ext.z
	var proj_h := absf(up.x) * ext.x + absf(up.y) * ext.y + absf(up.z) * ext.z
	var proj_d := absf(dir.x) * ext.x + absf(dir.y) * ext.y + absf(dir.z) * ext.z
	var vfov := deg_to_rad(_cam.fov)
	var aspect := float(TILE_W) / float(TILE_H - CAP_H)
	var dist_h := (proj_h * 1.30) / tan(vfov * 0.5)
	var dist_w := (proj_w * 1.20) / (tan(vfov * 0.5) * aspect)
	var dist := maxf(dist_h, dist_w) + proj_d * 0.95
	_cam.position = (centre + dir * dist) * VOX
	_cam.look_at(centre * VOX, Vector3.UP)

	var st_s := "1st" if plan.storeys == 1.0 else ("1.5st" if plan.storeys == 1.5 else "2st")
	var tag := "%02d %s · %s (%s)\n%s · %s · %s/%s" % [
			idx + 1, plan.culture, plan.role, plan.shape, plan.biome,
			_cond_label(plan),
			plan.roof.get("form", "gable"), plan.materials.thatch]
	_cap_label.text = tag
	_badge_label.text = "%s · W%d · face %s" % [st_s, plan.wealth, String(plan.facing).substr(0, 1).to_upper()]
	return await _capture_tile()


func _cond_label(plan: BuildingPlan) -> String:
	if plan.condition in [&"burned", &"ruined"]:
		return String(plan.condition)
	if bool(plan.damage.get("abandoned", false)):
		return "abandoned"
	return String(plan.condition)


func _render_interior(idx: int, ent: Dictionary, plan: BuildingPlan, pf: Dictionary) -> Image:
	var c: CottageBuilder = pf.c
	var cond: CottageCondition = pf.cond
	var has_upper := c._up_h > 0 and not cond.upper_gone
	var G := c.y0 + 7
	var U := c._y_up
	var lived_in := not plan.interior.is_empty()
	var role_str := String(plan.interior.get("role", "empty")) if lived_in else _cond_label(plan)
	var hh := int(plan.interior.get("household", 0)) if lived_in else 0
	var placed_n := 0
	for s: String in c.anchors.get(&"interior_log", PackedStringArray()):
		if s.contains(" at "):
			placed_n += 1
	var furn_str := "%s · hh %d · %d pieces" % [role_str, hh, placed_n] if lived_in else "%s · unfurnished" % role_str

	if not has_upper:
		var cut_vol := _make_cutaway(pf, G + 28, c.y0, true)
		await _setup_interior_camera(cut_vol, plan, c, G, G + 28, false, lived_in)
		_cap_label.text = "%02d %s · %s (%s)\n%s" % [idx + 1, plan.culture, plan.role, plan.shape, furn_str]
		_badge_label.text = "GROUND · %s" % _cond_label(plan)
		return await _capture_tile()

	# Multi-storey: render Ground floor (left half) and Upper floor (right half) cleanly side-by-side!
	var half_w := TILE_W / 2
	var usable_h := TILE_H - CAP_H
	var combined := Image.create(TILE_W, TILE_H, false, Image.FORMAT_RGB8)

	# Frame each floor for a tall half-tile (half_w x usable_h) using the centre strip of the viewport.
	_hud.visible = false
	var g_vol := _make_cutaway(pf, G + 28, c.y0, true)
	await _setup_interior_camera(g_vol, plan, c, G, G + 28, false, lived_in, float(half_w) / float(usable_h))
	var g_img: Image = await _capture_tile()

	var u_vol := _make_cutaway(pf, U + 22, U - 2, false)
	await _setup_interior_camera(u_vol, plan, c, U, U + 22, true, lived_in, float(TILE_W - half_w) / float(usable_h))
	var u_img: Image = await _capture_tile()
	_hud.visible = true

	var x_off := (TILE_W - half_w) / 2
	combined.blit_rect(g_img, Rect2i(x_off, 0, half_w, usable_h), Vector2i(0, 0))
	combined.blit_rect(u_img, Rect2i(x_off, 0, TILE_W - half_w, usable_h), Vector2i(half_w, 0))
	# Crisp 2px vertical divider between Ground (left) and Upper (right).
	for y in usable_h:
		combined.set_pixel(half_w - 1, y, Color(0.08, 0.09, 0.12))
		combined.set_pixel(half_w, y, Color(0.08, 0.09, 0.12))
	# Render only the HUD bar onto a quick empty frame and blit its bottom CAP_H strip + badge cleanly.
	await _reset_scene(Color(0.12, 0.13, 0.16), true)
	_cap_label.text = "%02d %s · %s (G | Upper %.1fst)\n%s" % [
			idx + 1, plan.culture, plan.role, plan.storeys, furn_str]
	_badge_label.text = "G | UPPER"
	var hud_img: Image = await _capture_tile()
	combined.blit_rect(hud_img, Rect2i(0, TILE_H - CAP_H, TILE_W, CAP_H), Vector2i(0, TILE_H - CAP_H))
	combined.blit_rect(hud_img, Rect2i(TILE_W - 140, 4, 136, 26), Vector2i(TILE_W - 140, 4))
	return combined


func _crop_center(img: Image, target_w: int, target_h: int) -> Image:
	var sx := img.get_width()
	var sy := img.get_height()
	# Scale preserving aspect so the whole interior fits cleanly inside target_w x target_h.
	var scale := minf(float(target_w) / float(sx), float(target_h) / float(sy))
	var nw := maxi(1, int(round(sx * scale)))
	var nh := maxi(1, int(round(sy * scale)))
	var copy := img.duplicate() as Image
	copy.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(target_w, target_h, false, Image.FORMAT_RGB8)
	out.fill(Color(0.14, 0.15, 0.18))
	out.blit_rect(copy, Rect2i(0, 0, nw, nh), Vector2i((target_w - nw) / 2, (target_h - nh) / 2))
	return out


func _make_cutaway(pf: Dictionary, cut_top: int, cut_bot: int, lower_south: bool) -> VoxelVolume:
	var src: VoxelVolume = pf.vol
	var c: CottageBuilder = pf.c
	var sz: Vector3i = pf.size
	var v := VoxelVolume.new()
	v.create(sz)
	(pf.pal as VoxelPalette).apply_to(v)
	v.set_data(src.get_data())
	# Remove everything above cut_top (and below cut_bot for upper-floor isolated view).
	if cut_top < sz.y:
		v.fill_box(Vector3i(0, cut_top, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if cut_bot > 0:
		v.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, cut_bot - 1, sz.z - 1), 0)
	# For isolated upper-floor cutaway, also crop off lower-storey wing/porch/lean-to roofs outside the upper room.
	if not lower_south:
		if c.rz1 + 2 < sz.z:
			v.fill_box(Vector3i(0, 0, c.rz1 + 2), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
		if c.rz0 - 2 > 0:
			v.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, sz.y - 1, c.rz0 - 3), 0)
		if c.x0 - 2 > 0:
			v.fill_box(Vector3i(0, 0, 0), Vector3i(c.x0 - 3, sz.y - 1, sz.z - 1), 0)
		if c.x1 + 2 < sz.x:
			v.fill_box(Vector3i(c.x1 + 3, 0, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	# Trim the front-most south exterior wall (and any wing south wall) down to waist height so the 3/4 view
	# sees deep into the room without hiding furniture against the south wall!
	var front_z := c.z1 if lower_south else c.rz1
	var trim_y := (c.y0 + 16) if lower_south else (c._y_up + 8)
	if trim_y < cut_top:
		v.fill_box(Vector3i(c.x0 + 2, trim_y, front_z - 1), Vector3i(c.x1 - 2, cut_top - 1, front_z + 2), 0)
		if lower_south and not c.plan.wing.is_empty():
			var wl: int = int(c.plan.wing.bays) * c.plan.bay
			var wx0 := c.x0 + c.plan.wing_bay0() * c.plan.bay
			var wz1 := c.z1 + int(c.plan.wing.depth) * c.plan.bay
			v.fill_box(Vector3i(wx0 + 2, trim_y, wz1 - 1), Vector3i(wx0 + wl - 2, cut_top - 1, wz1 + 2), 0)
	return v


func _setup_interior_camera(vol: VoxelVolume, plan: BuildingPlan, c: CottageBuilder, floor_y: int, cut_top: int, upper: bool, lived_in: bool, target_aspect := 0.0) -> void:
	await _reset_scene(Color(0.14, 0.15, 0.18), true)
	_add_volume(vol)
	# Warm interior lighting so hearth, rugs, wood grain, beds and craft stations read clearly.
	var x0 := c.x0 - (int(plan.lean_to.depth) if not upper and not plan.lean_to.is_empty() and plan.lean_to.side == &"west" else 0)
	var x1 := c.x1 + (int(plan.lean_to.depth) if not upper and not plan.lean_to.is_empty() and plan.lean_to.side == &"east" else 0)
	var z0 := c.rz0 if upper else c.z0
	var z1 := (c.rz1 if upper else c.z1) + (int(plan.wing.depth) * plan.bay if not upper and not plan.wing.is_empty() else 0)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	if lived_in:
		for h: Variant in c.anchors.get(&"hearth", []):
			if h is Vector3:
				_add_omni(Vector3(h.x, floor_y + 10, h.z), Color(1.0, 0.72, 0.42), 1.6, 5.0)
	_add_omni(Vector3(cx, cut_top + 14, cz), Color(1.0, 0.96, 0.90), 1.35, 10.0)

	var centre := Vector3(cx, floor_y + 5.0, cz)
	var span_x := float(x1 - x0 + 10)
	var span_z := float(z1 - z0 + 10)
	var el := deg_to_rad(56.0)
	var az := deg_to_rad(16.0)
	var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)).normalized()
	var right := Vector3.UP.cross(dir).normalized()
	var up := dir.cross(right).normalized()
	var ext := Vector3(span_x * 0.5, 14.0, span_z * 0.5)
	var proj_w := absf(right.x) * ext.x + absf(right.y) * ext.y + absf(right.z) * ext.z
	var proj_h := absf(up.x) * ext.x + absf(up.y) * ext.y + absf(up.z) * ext.z
	var proj_d := absf(dir.x) * ext.x + absf(dir.y) * ext.y + absf(dir.z) * ext.z
	var vfov := deg_to_rad(_cam.fov)
	var aspect := target_aspect if target_aspect > 0.0 else (float(TILE_W) / float(TILE_H - CAP_H))
	var dist := maxf((proj_h * 1.24) / tan(vfov * 0.5), (proj_w * 1.16) / (tan(vfov * 0.5) * aspect)) + proj_d * 0.75
	_cam.position = (centre + dir * dist) * VOX
	_cam.look_at(centre * VOX, Vector3.UP)
