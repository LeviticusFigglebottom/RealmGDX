extends SceneTree
## Visual path captures for M3 Track NAV (docs/NAV.md).
## Needs a window (not --headless):
##   godot --path spikes/nav --fixed-fps 30 --script res://tools/capture_nav.gd
## Renders PNGs into spikes/nav/results/:
##   - nav_cottage_stairs.png   (multi-storey cottage door -> stairs -> upper room)
##   - nav_burned_door.png      (side-by-side BEFORE vs AFTER burned door incremental rebuild)
##   - nav_locked_detour.png    (locked front door forcing no-key detour vs keyholder direct)
##   - nav_outdoor_crossing.png (outdoor sloped VoxelWorld terrain + two crossing agents + scarp detour)
##   - nav_contact_sheet.png    (2x2 overview contact sheet)

const VOX := 1.0 / 16.0
const W := 1280
const H := 720

var _out := ""
var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _scene: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D


func _initialize() -> void:
	_out = ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(W, H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.95
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	await process_frame

	var img_stairs := await _capture_cottage_stairs()
	var img_burned := await _capture_burned_door()
	var img_locked := await _capture_locked_detour()
	var img_outdoor := await _capture_outdoor_crossing()
	_save_contact_sheet(img_stairs, img_burned, img_locked, img_outdoor)

	print("CAPTURE_NAV DONE -> ", _out)
	quit(0)


func _reset(sky_col := Color(0.62, 0.76, 0.90), ambient := 0.55) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	var env_node := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky_col
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.96, 0.93, 0.86)
	e.ambient_light_energy = ambient
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	env_node.environment = e
	_scene.add_child(env_node)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, 32, 0)
	_sun.light_color = Color(1.0, 0.96, 0.88)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 80.0
	_scene.add_child(_sun)

	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.near = 0.05
	_cam.far = 300.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume(vol: VoxelVolume, cut_y := -1, cut_south_z := -1, cut_south_y0 := 0) -> void:
	var v_disp := VoxelVolume.new()
	var sz := vol.get_size()
	v_disp.create(sz)
	v_disp.set_data(vol.get_data())
	# Copy palette via VoxelPalette if needed: wait, build_mesh uses vol's palette, so copy on a clone or edit directly!
	# Simpler: caller passes a display-ready volume (built after nav is computed!)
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
	var _unused := [v_disp, cut_y, cut_south_z, cut_south_y0]


func _add_villager(at: Vector3, yaw: float, seed_id: int) -> void:
	var pal := VoxelPalette.new()
	var look := NpcLook.generate(seed_id, pal)
	var v: VoxelVolume = VillagerBuilder.new(pal, look).build()
	var sz := v.get_size()
	var n := Node3D.new()
	n.position = at * VOX
	n.rotation.y = yaw
	_scene.add_child(n)
	var m := v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), VOX, Vector3(-sz.x / 2.0, 0, -sz.z / 2.0))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
	n.add_child(mi)


func _add_light(at: Vector3, energy := 1.2, rng := 6.0, col := Color(1.0, 0.86, 0.68)) -> void:
	var l := OmniLight3D.new()
	l.position = at * VOX
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.1
	_scene.add_child(l)


func _look(eye: Vector3, target: Vector3) -> void:
	_cam.position = eye * VOX
	_cam.look_at(target * VOX, Vector3.UP)


func _grab() -> Image:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _save_img(img: Image, filename: String) -> void:
	var p := _out.path_join(filename)
	img.save_png(p)
	print("SHOT ", p, " (%dx%d)" % [img.get_width(), img.get_height()])


func _paint_path_with_links(res: Dictionary, main_col: Color, stair_col := Color(1.0, 0.55, 0.1), lift_vox := 3.0, radius := 0.11) -> void:
	# Always render the ACTUAL smoothed `res.points` (never raw_points) so captures honestly reflect smoother output.
	var pts: PackedVector3Array = res.points
	if pts.size() < 2:
		return
	_scene.add_child(NavHelpers.make_path_node(pts, main_col, radius, lift_vox))
	for l: Dictionary in res.links:
		if str(l.kind) == "stair":
			var sub := PackedVector3Array()
			for k in range(int(l.from), mini(int(l.to) + 1, pts.size())):
				sub.append(pts[k])
			if sub.size() >= 2:
				_scene.add_child(NavHelpers.make_path_node(sub, stair_col, radius * 1.38, lift_vox + 0.8, false))


# ------------------------------------------------------------------ 1. Multi-storey cottage + stairs

func _capture_cottage_stairs() -> Image:
	var b := NavHelpers.build_cottage(2003)
	var c: CottageBuilder = b.c
	var vol: VoxelVolume = b.vol
	var sz := vol.get_size()
	var reg := NavHelpers.register_cottage_nav(b, 4)
	var nav: VoxelNav = reg.nav
	var front: Dictionary = c.anchors.doors[0]
	var st: Dictionary = c.anchors.stairs[0]

	var outside := Vector3(front.at.x + 0.5, c.y0, front.at.z + 20.0)
	var up_goal := Vector3(st.top.x + 0.5, c._y_up, st.top.y + 0.5)
	var best_d := -1.0
	for u: Dictionary in c.anchors.get(&"uses", []):
		if absi(int(u.y) - c._y_up) <= 2:
			for pt2: Vector2i in u.at:
				var sn := nav.nearest_stand(Vector3(pt2.x, int(u.y), pt2.y), 8)
				if sn.x != -2147483648 and absi(sn.y - c._y_up) <= 2:
					var dd := Vector2(sn.x - st.top.x, sn.z - st.top.y).length()
					if dd > best_d:
						best_d = dd
						up_goal = Vector3(sn.x + 0.5, sn.y, sn.z + 0.5)

	var res := nav.find_path(outside, up_goal, {})
	print("CAPTURE cottage_stairs ok=%s raw=%d smooth=%d links=%s" % [str(res.ok), (res.raw_points as PackedVector3Array).size(), (res.points as PackedVector3Array).size(), str(res.links)])

	# Cutaway for display ONLY (after nav is built and queried!):
	# Remove roof above upper floor + 22 voxels and open the NORTH exterior wall (which runs right beside
	# the staircase!) while keeping the ENTIRE upper floor planks, beds, dining table, hearth, and stair
	# treads 100% intact. Viewing from the North-West 3/4 angle reveals the ground-floor approach, the
	# entire timber staircase + orange smoothed climb end-to-end, AND the upper floor path to the beds!
	vol.fill_box(Vector3i(0, c._y_up + 22, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	# Find the north edge of the stair treads so we remove ONLY the enclosing north wall, eave beam,
	# and thin timber stair-side panel (dollhouse cross-section) while keeping every stair tread intact!
	var st_z0 := 1 << 20
	var half_w := int(st.get("width", 16)) / 2
	for sp: Vector3i in st.path:
		st_z0 = mini(st_z0, sp.z - half_w)
	vol.fill_box(Vector3i(c.x0 - 6, c.y0 + 12, c.rz0 - 8), Vector3i(c.x1 + 6, c._y_up + 22, maxi(c.z0 + 2, st_z0)), 0)
	# Trim west gable wall on upper storey slightly so the upstairs beds & villager read cleanly
	vol.fill_box(Vector3i(c.x0 - 4, c._y_up + 8, c.z0 - 2), Vector3i(c.x0 + 2, c._y_up + 22, c.z1 + 2), 0)
	var fdb := NavHelpers.door_box(front)

	await _reset()
	_add_volume(vol)
	var cx := (c.x0 + c.x1) * 0.5
	var cz := (c.z0 + c.z1) * 0.5
	_add_light(Vector3(cx, c.y0 + 34, cz), 1.6, 10.0)
	_add_light(Vector3(cx, c._y_up + 24, cz), 1.5, 10.0)
	_paint_path_with_links(res, Color(0.08, 0.88, 1.0), Color(1.0, 0.52, 0.06), 3.4, 0.14)
	_scene.add_child(NavHelpers.make_box_marker(fdb.from - Vector3i(0, 0, 1), fdb.to + Vector3i(0, 0, 1), Color(0.15, 0.95, 0.45, 0.28)))

	# Place villagers near stair approach/entry and upstairs destination
	_add_villager(outside + Vector3(8, 0, 0), PI, 3)
	_add_villager(up_goal + Vector3(0, 0, 0), 2.7, 11)

	# North-West elevated 3/4 view looking directly at the open timber staircase & both storeys!
	_look(Vector3(cx - 72.0, c._y_up + 78.0, c.z0 - 92.0), Vector3(cx + 4.0, c.y0 + 34.0, cz + 4.0))
	var img := await _grab()
	_save_img(img, "nav_cottage_stairs.png")
	return img


# ------------------------------------------------------------------ helper: clear north back door

func _cut_back_door_visual(b: Dictionary, boarded: bool) -> Dictionary:
	var vol: VoxelVolume = b.vol
	var c: CottageBuilder = b.c
	var pal: VoxelPalette = b.pal
	var G: int = c.y0 + 7
	var z0: int = c.z0
	var best_cx: int = (c.x0 + c.x1) / 2
	var best_clear := -1
	for cx_try in range(c.x0 + 12, c.x1 - 11):
		var clr := 0
		for z in range(z0 + 2, mini(c.z1 - 4, z0 + 22)):
			for x in range(cx_try - 6, cx_try + 7):
				var blocked := false
				for y in range(G, G + 26):
					if vol.get_voxel(x, y, z) != 0:
						blocked = true
						break
				if not blocked:
					clr += 1
		if clr > best_clear:
			best_clear = clr
			best_cx = cx_try
	var cx := best_cx
	var x0 := cx - 7
	var x1 := x0 + 14
	var floor_id: int = pal.groups[&"plank"][0]
	var door_id: int = pal.groups[&"oak"][0]
	vol.fill_box(Vector3i(x0 - 5, c.y0, z0 - 18), Vector3i(x1 + 4, G + 34, z0 - 1), 0)
	vol.fill_box(Vector3i(x0 - 2, c.y0, z0 - 12), Vector3i(x1 + 1, c.y0 + 3, z0 - 7), pal.groups[&"ashlar"][0])
	vol.fill_box(Vector3i(x0 - 2, c.y0, z0 - 6), Vector3i(x1 + 1, G - 1, z0 - 1), pal.groups[&"ashlar"][0])
	vol.fill_box(Vector3i(x0, G - 1, z0 - 1), Vector3i(x1 - 1, G - 1, z0 + 2), floor_id)
	vol.fill_box(Vector3i(x0, G, z0 - 1), Vector3i(x1 - 1, G + 34, z0 + 6), 0)
	if boarded:
		vol.fill_box(Vector3i(x0, G, z0 - 1), Vector3i(x1 - 1, G + 33, z0 + 1), door_id)
	return {
		from = Vector3i(x0, G, z0 - 1),
		to = Vector3i(x1, G + 34, z0 + 2),
		outside = Vector3(cx + 0.5, c.y0, z0 - 20),
		inside = Vector3(cx + 0.5, G, z0 + 10),
	}


# ------------------------------------------------------------------ 2. Burned door (BEFORE | AFTER)

func _capture_burned_door() -> Image:
	# Left panel: boarded door blocks direct entry -> red detour around entire house
	var b1 := NavHelpers.build_cottage(2005)
	var bd1 := _cut_back_door_visual(b1, true)
	var reg1 := NavHelpers.register_cottage_nav(b1, 4)
	var nav1: VoxelNav = reg1.nav
	var r_before := nav1.find_path(bd1.outside, bd1.inside, {})
	print("CAPTURE burned_door BEFORE ok=%s cost=%d" % [str(r_before.ok), int(r_before.cost)])

	var c1: CottageBuilder = b1.c
	var v1: VoxelVolume = b1.vol
	var sz1 := v1.get_size()
	v1.fill_box(Vector3i(0, c1.y0 + 28, 0), Vector3i(sz1.x - 1, sz1.y - 1, sz1.z - 1), 0)

	await _reset()
	_add_volume(v1)
	var cx1 := (c1.x0 + c1.x1) * 0.5
	var cz1 := (c1.z0 + c1.z1) * 0.5
	_add_light(Vector3(cx1, c1.y0 + 36, cz1), 1.4, 10.0)
	_paint_path_with_links(r_before, Color(1.0, 0.30, 0.15), Color(1.0, 0.55, 0.1), 3.5, 0.15)
	_scene.add_child(NavHelpers.make_box_marker(bd1.from - Vector3i(0, 0, 1), Vector3i(bd1.to.x, c1.y0 + 28, bd1.to.z + 1), Color(0.95, 0.20, 0.10, 0.45)))
	_add_villager(bd1.outside + Vector3(8, 0, 0), 0.0, 7)
	_look(Vector3(cx1 - 95.0, c1.y0 + 185.0, c1.z0 - 110.0), Vector3(cx1, c1.y0 + 12.0, cz1 + 6.0))
	var img_left := await _grab()

	# Right panel: burn door away + incremental update_volume -> green direct route!
	var b2 := NavHelpers.build_cottage(2005)
	var bd2 := _cut_back_door_visual(b2, true)
	var reg2 := NavHelpers.register_cottage_nav(b2, 4)
	var nav2: VoxelNav = reg2.nav
	var v2: VoxelVolume = b2.vol
	var pal2: VoxelPalette = b2.pal
	v2.fill_box(bd2.from, bd2.to - Vector3i.ONE, 0)
	nav2.update_volume(v2, bd2.from, bd2.to, Vector3i.ZERO, 4)
	var r_after := nav2.find_path(bd2.outside, bd2.inside, {})
	print("CAPTURE burned_door AFTER  ok=%s cost=%d" % [str(r_after.ok), int(r_after.cost)])

	# Visual charring & glowing embers on threshold (display only, after nav!)
	var ember_id: int = pal2.groups[&"lamp"][0]
	var char_id: int = pal2.groups[&"iron"][0]
	for x in range(bd2.from.x, bd2.to.x):
		if (x % 3) == 0:
			v2.set_voxel(x, bd2.from.y - 1, bd2.from.z, ember_id)
		else:
			v2.set_voxel(x, bd2.from.y - 1, bd2.from.z, char_id)
	var c2: CottageBuilder = b2.c
	var sz2 := v2.get_size()
	v2.fill_box(Vector3i(0, c2.y0 + 28, 0), Vector3i(sz2.x - 1, sz2.y - 1, sz2.z - 1), 0)

	await _reset()
	_add_volume(v2)
	_add_light(Vector3(cx1, c2.y0 + 36, cz1), 1.4, 10.0)
	_add_light(Vector3((bd2.from.x + bd2.to.x) * 0.5, bd2.from.y + 4, bd2.from.z), 1.6, 4.0, Color(1.0, 0.5, 0.15))
	_paint_path_with_links(r_after, Color(0.15, 0.96, 0.40), Color(1.0, 0.55, 0.1), 3.5, 0.17)
	_scene.add_child(NavHelpers.make_box_marker(bd2.from - Vector3i(0, 0, 1), Vector3i(bd2.to.x, c2.y0 + 28, bd2.to.z + 1), Color(0.2, 0.95, 0.35, 0.22)))
	_add_villager(bd2.outside + Vector3(8, 0, 0), 0.0, 7)
	_look(Vector3(cx1 - 95.0, c2.y0 + 185.0, c2.z0 - 110.0), Vector3(cx1, c2.y0 + 12.0, cz1 + 6.0))
	var img_right := await _grab()

	# Composite side-by-side 1600x720 with a crisp 4px dark divider
	var half_w := 798
	var comp := Image.create(1600, 720, false, Image.FORMAT_RGB8)
	comp.fill(Color(0.08, 0.09, 0.11))
	img_left.resize(half_w, 720, Image.INTERPOLATE_LANCZOS)
	img_right.resize(half_w, 720, Image.INTERPOLATE_LANCZOS)
	comp.blit_rect(img_left, Rect2i(0, 0, half_w, 720), Vector2i(0, 0))
	comp.blit_rect(img_right, Rect2i(0, 0, half_w, 720), Vector2i(half_w + 4, 0))
	_save_img(comp, "nav_burned_door.png")
	return comp


# ------------------------------------------------------------------ 3. Locked door detour (2 agents)

func _capture_locked_detour() -> Image:
	var b := NavHelpers.build_cottage(2005)
	var bd := _cut_back_door_visual(b, false)
	var reg := NavHelpers.register_cottage_nav(b, 4)
	var nav: VoxelNav = reg.nav
	var c: CottageBuilder = b.c
	var front: Dictionary = c.anchors.doors[0]
	var fdb := NavHelpers.door_box(front)
	var front_id: int = reg.door_ids[0]
	nav.add_door(front_id, fdb.from, fdb.to, VoxelNav.LOCKED, 7)
	nav.add_door(150, bd.from, bd.to, VoxelNav.OPEN, 0)

	var start := Vector3(front.at.x + 0.5, c.y0, front.at.z + 20.0)
	var goal := Vector3(front.at.x + 0.5, c.y0 + 7, front.at.z - 14.0)
	var r_detour := nav.find_path(start, goal, {})
	var r_key := nav.find_path(start, goal, {keys = PackedInt32Array([7])})
	print("CAPTURE locked_detour detour_ok=%s(%d) key_ok=%s(%d)" % [str(r_detour.ok), int(r_detour.cost), str(r_key.ok), int(r_key.cost)])

	var vol: VoxelVolume = b.vol
	var sz := vol.get_size()
	vol.fill_box(Vector3i(0, c.y0 + 28, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)

	await _reset()
	_add_volume(vol)
	var cx := (c.x0 + c.x1) * 0.5
	var cz := (c.z0 + c.z1) * 0.5
	_add_light(Vector3(cx, c.y0 + 36, cz), 1.4, 10.0)
	# Agent A (no key): bright cyan long detour through back door
	_paint_path_with_links(r_detour, Color(0.10, 0.85, 1.0), Color(1.0, 0.55, 0.1), 3.5, 0.15)
	# Agent B (key 7): bright gold direct path through locked front door
	_paint_path_with_links(r_key, Color(1.0, 0.86, 0.12), Color(1.0, 0.55, 0.1), 5.5, 0.15)
	# Mark locked front door (red) and open back door (green), trimmed to cutaway height
	_scene.add_child(NavHelpers.make_box_marker(fdb.from - Vector3i(0, 0, 1), Vector3i(fdb.to.x, c.y0 + 28, fdb.to.z + 1), Color(0.98, 0.15, 0.15, 0.52)))
	_scene.add_child(NavHelpers.make_box_marker(bd.from - Vector3i(0, 0, 1), Vector3i(bd.to.x, c.y0 + 28, bd.to.z + 1), Color(0.15, 0.95, 0.35, 0.32)))
	_add_villager(start + Vector3(-10, 0, 2), PI, 5)
	_add_villager(start + Vector3(12, 0, 2), PI * 0.75, 14)

	_look(Vector3(cx + 96.0, c.y0 + 185.0, c.z1 + 110.0), Vector3(cx + 4.0, c.y0 + 12.0, cz))
	var img := await _grab()
	_save_img(img, "nav_locked_detour.png")
	return img


# ------------------------------------------------------------------ 4. Outdoor sloped terrain + 2 agents crossing

func _capture_outdoor_crossing() -> Image:
	var nx := 192
	var ny := 88
	var nz := 192
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(Vector3i(nx, ny, nz))
	pal.apply_to(vol)

	var grass_g: Array = pal.groups[&"grass"]
	var dirt_g: Array = pal.groups[&"dirt"]
	var stone_g: Array = pal.groups[&"stone"]
	var flower_g: Array = pal.groups.get(&"flower", pal.groups[&"grass"])
	var leaf_g: Array = pal.groups.get(&"leaf", pal.groups[&"grass"])
	var trunk_g: Array = pal.groups.get(&"trunk", pal.groups[&"oak"])

	var gh := PackedInt32Array()
	gh.resize(nx * nz)
	for z in nz:
		for x in nx:
			var h := 10
			if z < 84:
				# Steep rocky scarp cliff (rise 4 every 2 voxels -> unwalkable!)
				if x >= 84 and x < 96:
					h = 10 + ((x - 84) / 2 + 1) * 4
				elif x >= 96:
					h = 34
			else:
				# Gentle sloped grassy meadow rising from 10 to 34
				var t := clampf(float(x - 50) / 80.0, 0.0, 1.0)
				h = 10 + int(round(24.0 * t)) + int(round(2.0 * sin(float(z) * 0.07)))
			gh[z * nx + x] = h
			vol.fill_column(x, z, 0, h - 1, dirt_g[0])
			var is_scarp := (z < 84 and x >= 82 and x < 98)
			var top_id: int = stone_g[(x + z) % stone_g.size()] if is_scarp else grass_g[(x * 3 + z * 5) % grass_g.size()]
			vol.set_voxel(x, h, z, top_id)
			# Natural organic wildflowers/grass tufts via hash3 (swaying -> non-solid!)
			if not is_scarp and VoxelVolume.hash3(x, 17, z) < 0.032 and h + 2 < ny:
				vol.set_voxel(x, h + 1, z, flower_g[int(VoxelVolume.hash3(x, 31, z) * float(flower_g.size())) % flower_g.size()])

	# Add natural stone boulders and two voxel trees on the hillside so agents weave around them cleanly
	var boulders := [Vector3i(92, 0, 126), Vector3i(112, 0, 156)]
	for bp: Vector3i in boulders:
		var bh := gh[bp.z * nx + bp.x]
		vol.fill_blob(Vector3(bp.x, bh + 4, bp.z), Vector3(6.5, 6.0, 6.5), PackedInt32Array(stone_g), 0.25, bp.x)
	var trees := [Vector3i(64, 0, 142), Vector3i(136, 0, 124), Vector3i(52, 0, 56)]
	for tp: Vector3i in trees:
		var th := gh[tp.z * nx + tp.x]
		vol.fill_taper(Vector3(tp.x, th, tp.z), Vector3(tp.x, th + 34, tp.z), 3.6, 2.2, PackedInt32Array(trunk_g), tp.x)
		vol.fill_blob(Vector3(tp.x, th + 40, tp.z), Vector3(13.0, 10.0, 13.0), PackedInt32Array(leaf_g), 0.3, tp.z)

	# Load through VoxelWorld to exercise the VoxelWorld -> VoxelNav path!
	var world := VoxelWorld.new()
	var id_map := world.register_volume_palette(vol, false)
	world.import_volume(vol, Vector3i.ZERO, id_map)

	var nav := VoxelNav.new()
	nav.setup(Vector3i.ZERO, Vector3i(nx, ny, nz), {})
	nav.load_world(world, Vector3i.ZERO, Vector3i(nx, ny, nz))
	nav.build(4)

	var a_from := Vector3(22.5, gh[108 * nx + 22] + 1, 108.5)
	var a_to := Vector3(168.5, gh[168 * nx + 168] + 1, 168.5)
	var b_from := Vector3(22.5, gh[168 * nx + 22] + 1, 168.5)
	var b_to := Vector3(168.5, gh[108 * nx + 168] + 1, 108.5)
	var c_from := Vector3(56.5, gh[40 * nx + 56] + 1, 40.5)
	var c_to := Vector3(128.5, gh[40 * nx + 128] + 1, 40.5)

	var res := nav.find_paths(PackedVector3Array([a_from, b_from, c_from]), PackedVector3Array([a_to, b_to, c_to]), {}, 4)
	print("CAPTURE outdoor_crossing A=%s(%d) B=%s(%d) C_scarp=%s(%d)" % [
		str(res[0].ok), (res[0].points as PackedVector3Array).size(),
		str(res[1].ok), (res[1].points as PackedVector3Array).size(),
		str(res[2].ok), (res[2].points as PackedVector3Array).size(),
	])

	await _reset(Color(0.58, 0.76, 0.94), 0.50)
	_add_volume(vol)
	# Render ACTUAL 3D-faithful smoothed `res[i].points` (never raw_points!): natural diagonals hugging the hillside!
	_scene.add_child(NavHelpers.make_path_node(res[0].points, Color(0.08, 0.88, 1.0), 0.15, 2.6))
	_scene.add_child(NavHelpers.make_path_node(res[1].points, Color(0.98, 0.25, 0.82), 0.15, 3.1))
	_scene.add_child(NavHelpers.make_path_node(res[2].points, Color(1.0, 0.84, 0.12), 0.14, 2.6))

	# Two crossing villagers spaced cleanly along their smoothed crossing trajectories
	var p0: PackedVector3Array = res[0].points
	var p1: PackedVector3Array = res[1].points
	if p0.size() >= 2:
		var idx0 := maxi(1, p0.size() * 2 / 3)
		var v0 := p0[idx0 - 1].lerp(p0[idx0], 0.5)
		_add_villager(v0, atan2(p0[idx0].x - p0[idx0 - 1].x, p0[idx0].z - p0[idx0 - 1].z), 2)
	if p1.size() >= 2:
		var idx1 := maxi(1, p1.size() / 3)
		var v1 := p1[idx1 - 1].lerp(p1[idx1], 0.5)
		_add_villager(v1, atan2(p1[idx1].x - p1[idx1 - 1].x, p1[idx1].z - p1[idx1 - 1].z), 9)

	_look(Vector3(100.0, 140.0, 265.0), Vector3(96.0, 18.0, 108.0))
	var img := await _grab()
	_save_img(img, "nav_outdoor_crossing.png")
	return img


# ------------------------------------------------------------------ 5. Contact sheet

func _save_contact_sheet(i0: Image, i1: Image, i2: Image, i3: Image) -> void:
	var cw := 796
	var ch := 446
	var sheet := Image.create(1600, 900, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.09, 0.11))
	var imgs: Array[Image] = [i0, i1, i2, i3]
	var pos := [Vector2i(2, 2), Vector2i(802, 2), Vector2i(2, 452), Vector2i(802, 452)]
	for k in 4:
		var cp := imgs[k].duplicate() as Image
		cp.resize(cw, ch, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(cp, Rect2i(0, 0, cw, ch), pos[k])
	_save_img(sheet, "nav_contact_sheet.png")
