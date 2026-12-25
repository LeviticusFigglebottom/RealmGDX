extends SceneTree
## Human-scale captures (docs/SCALE.md): first-person views at the player's eye (21.5 voxels over the
## floor, FOV 68 like the game's first-person camera) inside generated v2 cottages, up a staircase, by a
## door, a villager beside the player in a doorway, a v2 forest trail, and cutaway top sheets.
## Needs a window (not --headless):
##   godot --path game --fixed-fps 30 --script res://tools/scale_capture.gd -- out=<dir> [houses] [stair] [door] [forest] [sheet]

const VOX := 1.0 / 16.0
const EYE := 21.5
const SEEDS := [2001, 2003, 2005, 2012, 2013, 2015]
## Cutaway sheet of upper floors: six houses that have one (2015 is a single storey: its tile was black).
const SEEDS_UP := [2001, 2003, 2005, 2012, 2013, 2010]
const W := 1280
const H := 720

var out := "res://../captures/scale"
var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _scene: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a: String in args:
		if a.begins_with("out="):
			out = a.substr(4)
	var all := not (args.has("houses") or args.has("stair") or args.has("door") or args.has("forest") or args.has("sheet"))
	DisplayServer.window_set_size(Vector2i(W, H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 1.0
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	await process_frame
	if all or args.has("houses"):
		for s: int in SEEDS:
			await _house_shots(s)
	if all or args.has("stair"):
		await _stair_shot(2003)
	if all or args.has("door"):
		await _door_shots(2005)
	if all or args.has("sheet"):
		await _sheet(&"g")
		await _sheet(&"u")
	if all or args.has("forest"):
		await _forest()
	quit()


# ------------------------------------------------------------------ scene

func _reset(daylight := 1.0, interior := true) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)
	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.74, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.9, 0.82)
	e.ambient_light_energy = 0.38 if interior else 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	_env.environment = e
	_scene.add_child(_env)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48, 35, 0)
	_sun.light_energy = 1.2 * daylight
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	_scene.add_child(_sun)
	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.near = 0.05
	_cam.far = 300.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume(vol: VoxelVolume, rect := Rect2i(), origin := Vector3.ZERO) -> void:
	var sz := vol.get_size()
	if rect.size == Vector2i.ZERO:
		rect = Rect2i(0, 0, sz.x, sz.z)
	var step := 64
	for z in range(rect.position.y, rect.end.y, step):
		for x in range(rect.position.x, rect.end.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, rect.end.x), mini(z + step, rect.end.y)), VOX, origin)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)


func _light(at: Vector3, energy := 1.4, rng := 5.5) -> void:
	var l := OmniLight3D.new()
	l.position = at * VOX
	l.light_color = Color(1.0, 0.82, 0.6)
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	_scene.add_child(l)


func _capsule(at: Vector3) -> void:
	# The player's capsule (26 tall, radius 4.5 voxels), standing at `at` (feet), as a translucent figure.
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 4.5 * VOX
	c.height = 26.0 * VOX
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.2, 0.15, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.material = m
	mi.mesh = c
	mi.position = (at + Vector3(0, 13, 0)) * VOX
	_scene.add_child(mi)


func _villager(at: Vector3, yaw: float, seed := 3) -> void:
	var pal := VoxelPalette.new()
	var look := NpcLook.generate(seed, pal)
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


func _look(eye: Vector3, target: Vector3) -> void:
	_cam.position = eye * VOX
	_cam.look_at(target * VOX, Vector3.UP)


func _shot(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var p := out.path_join(name)
	img.save_png(p)
	print("SHOT ", ProjectSettings.globalize_path(p))


# ------------------------------------------------------------------ houses

func _build_house(seed: int) -> Dictionary:
	var pal := VoxelPalette.new(&"town")
	var plan := BuildingPlan.generate(seed, {}, pal)
	var vol := VoxelVolume.new()
	var size := Vector3i(plan.length_x() + 80, 160, plan.length_z() + 3 * plan.bay + 80)
	vol.create(size)
	pal.apply_to(vol)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, 11, size.z - 1), pal.groups[&"dirt"][0])
	var c := CottageBuilder.new(vol, pal, plan, Vector3i(40, 12, 30))
	c.build()
	return {vol = vol, c = c, plan = plan}


## Natural light inside: daylight in through the windows (a soft cool light just inside every window
## pane, at the pane's height), the fire in the hearth and the lanterns (warm). The old rig lit the hall
## from two lamps under the ceiling and never found the hearth (its anchor is an array).
func _interior_lights(c: CottageBuilder, vol: VoxelVolume = null) -> void:
	var G := c.y0 + 7
	if vol != null:
		var glass := {}
		for g: StringName in [c._m.pane]:
			for id: int in c.pal.groups[g]:
				glass[id] = true
		var lit := {}
		var x0 := c.x0 - c.plan.bay
		var x1 := c.x1 + c.plan.bay
		var z0 := mini(c.z0, c.rz0) - 2
		var z1 := maxi(c.z1, c.rz1) + 2 * c.plan.bay
		for y: int in [G + 18, (c._y_up + 12) if c._up_h > 0 else -1]:
			if y < 0:
				continue
			for z in range(z0, z1):
				for x in range(x0, x1):
					if not glass.has(vol.get_voxel(x, y, z)):
						continue
					var key := Vector3i(x / 12, y, z / 12)
					if lit.has(key):
						continue
					lit[key] = true
					# step inside: the neighbour column that is air (the room side)
					for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
						var q := Vector3i(x, y, z) + d * 3
						if vol.get_voxel(q.x, q.y, q.z) == 0 and q.x > c.x0 and q.x < c.x1 and q.z > mini(c.z0, c.rz0) and q.z < maxi(c.z1, c.rz1):
							var l := OmniLight3D.new()
							l.position = Vector3(q) * VOX
							l.light_color = Color(0.86, 0.92, 1.0)
							l.light_energy = 0.55
							l.omni_range = 4.5
							l.omni_attenuation = 1.0
							_scene.add_child(l)
							break
	else:
		var xm := (c.x0 + c.x1) / 2.0
		var zm := (c.z0 + c.z1) / 2.0
		var ax := (c.x1 - c.x0) / 4.0
		for k in [-1.0, 1.0]:
			_light(Vector3(xm + k * ax, G + 30, zm), 0.9, 6.0)
		if c._up_h > 0:
			for k in [-1.0, 1.0]:
				_light(Vector3(xm + k * ax, c._y_up + 22, zm), 1.0, 5.5)
	var h: Variant = c.anchors.get(&"hearth")
	if h is Array and not (h as Array).is_empty():
		h = h[0]
	if h is Vector3i:
		_light(Vector3(h) + Vector3(0, 6, 0), 1.6, 4.0)
	for lp: Variant in c.anchors.get(&"lamps", []):
		if lp is Vector3i:
			_light(Vector3(lp) + Vector3(0, -2, 0), 0.7, 3.0)


func _house_shots(seed: int) -> void:
	var b := _build_house(seed)
	var c: CottageBuilder = b.c
	await _reset()
	_add_volume(b.vol)
	_interior_lights(c, b.vol)
	var G := c.y0 + 7
	var d: Dictionary = c.anchors.doors[0]
	var at := Vector3(d.at)
	var n := Vector3(d.n)
	# Ground floor: where a player stands just inside the front door (the free standing spot nearest a
	# step in; proto2 put the eye a fixed 9 voxels in, which jammed it against a stair in 2012 and 2005),
	# looking at the furnished middle of the hall: the table and the hearth (the old aim, the farthest
	# OPEN floor, picked the one bare corner: 2012 read as an empty hall).
	var room := Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)
	var eye := _free_eye(b.vol, room, G, at - n * 14.0)
	_look(eye, _hall_aim(c, room, G, eye))
	await _shot("house_%d_ground.png" % seed)
	# Upper floor: from the stair head, looking down the length of the chamber.
	var st: Array = c.anchors.get(&"stairs", [])
	if c._up_h > 0 and not st.is_empty():
		var top: Vector2i = st[0].top
		var U: int = c._y_up
		var up := Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)
		var e2 := _free_eye(b.vol, up, U, Vector3(top.x, U, top.y))
		_look(e2, _far_floor(b.vol, up, U, e2))
		await _shot("house_%d_upper.png" % seed)


## Where the hall's life is: between the table and the hearth (else the farthest open floor), at seat height.
func _hall_aim(c: CottageBuilder, room: Rect2i, y: int, eye: Vector3) -> Vector3:
	var pts: Array = []
	for u: Dictionary in c.anchors.get(&"uses", []):
		if u.floor == &"g" and String(u.kind) in ["table", "hearth"]:
			var s := Vector2.ZERO
			for p: Vector2i in u.at:
				s += Vector2(p)
			s /= maxf(1.0, (u.at as Array).size())
			if room.has_point(Vector2i(s)):
				pts.append(s)
	var h: Variant = c.anchors.get(&"hearth")
	if h is Array and not (h as Array).is_empty() and h[0] is Vector3i:
		pts.append(Vector2(h[0].x, h[0].z))
	if pts.is_empty():
		return _far_floor(c.vol, room, y, eye)
	var m := Vector2.ZERO
	for p: Vector2 in pts:
		m += p
	m /= pts.size()
	return Vector3(m.x, y + 10, m.y)


## The eye of a player standing on floor y nearest `near`: a capsule-sized column (radius 5, 30 high)
## of air over solid floor.
func _free_eye(vol: VoxelVolume, room: Rect2i, y: int, near: Vector3) -> Vector3:
	var best := Vector3(near.x, y + EYE, near.z)
	var bd := INF
	for z in range(room.position.y + 5, room.end.y - 5):
		for x in range(room.position.x + 5, room.end.x - 5):
			var d := Vector2(x - near.x, z - near.z).length_squared()
			if d >= bd or not _clear(vol, x, y, z, 5, 30):
				continue
			bd = d
			best = Vector3(x + 0.5, y + EYE, z + 0.5)
	return best


## The farthest standable floor point of the room from the eye, aimed at chest height.
func _far_floor(vol: VoxelVolume, room: Rect2i, y: int, eye: Vector3) -> Vector3:
	var best := Vector3(room.get_center().x, y + 14, room.get_center().y)
	var bd := -1.0
	for z in range(room.position.y + 3, room.end.y - 3, 2):
		for x in range(room.position.x + 3, room.end.x - 3, 2):
			var d := Vector2(x - eye.x, z - eye.z).length_squared()
			if d > bd and _clear(vol, x, y, z, 2, 24) and _sight(vol, eye, Vector3(x, y + 14, z)):
				bd = d
				best = Vector3(x, y + 14, z)
	return best


func _clear(vol: VoxelVolume, x: int, y: int, z: int, r: int, h: int) -> bool:
	if vol.get_voxel(x, y - 1, z) == 0:
		return false
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz > r * r:
				continue
			for k in range(0, h, 3):
				if vol.get_voxel(x + dx, y + k, z + dz) != 0:
					return false
	return true


func _sight(vol: VoxelVolume, a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b))
	for i in range(2, n):
		var p := a.lerp(b, float(i) / n)
		if vol.get_voxel(int(p.x), int(p.y), int(p.z)) != 0:
			return false
	return true


func _stair_shot(seed: int) -> void:
	var b := _build_house(seed)
	var c: CottageBuilder = b.c
	await _reset()
	_add_volume(b.vol)
	_interior_lights(c, b.vol)
	var st: Dictionary = c.anchors.stairs[0]
	var G := c.y0 + 7
	var foot: Vector2i = st.foot[0]
	var top: Vector2i = st.top
	# Two steps back from the first tread, looking up the flight to the landing.
	var dir := Vector3(top.x - foot.x, 0, top.y - foot.y).normalized()
	var eye := Vector3(foot.x, G + EYE, foot.y) - dir * 4.0
	_look(eye, Vector3(top.x, G + (c._y_up - G) * 0.8, top.y))
	await _shot("stair_look_up.png")
	# And from the stair head, looking down the last flight: the eye stands at the arrival, a pace back
	# from the top nose, and looks down the flight to its bottom tread (the run of treads with the same
	# direction as the last one). proto2 aimed at the foot round a quarter-turn's corner, and 0.2's first
	# try stood on the deck beside the well: both showed floorboards and a rail, not the flight.
	var path: Array = st.path
	var last: Vector3i = path[-1]
	var k0 := path.size() - 1
	var dl := Vector2i(signi(last.x - path[-2].x), signi(last.z - path[-2].z))
	while k0 > 0 and Vector2i(signi(path[k0].x - path[k0 - 1].x), signi(path[k0].z - path[k0 - 1].z)) == dl:
		k0 -= 1
	var first: Vector3i = path[k0]
	var down := Vector3(first.x - last.x, 0, first.z - last.z).normalized()
	var topc: Vector2i = st.top
	var head := Vector3(topc.x + 0.5, c._y_up + EYE, topc.y + 0.5) + down * 2.0
	_look(head, Vector3(first.x + 0.5, first.y + 2, first.z + 0.5))
	await _shot("stair_look_down.png")


func _door_shots(seed: int) -> void:
	var b := _build_house(seed)
	var c: CottageBuilder = b.c
	var G := c.y0 + 7
	var d: Dictionary = c.anchors.doors[0]
	var at := Vector3(d.at)
	var n := Vector3(d.n)
	var side := Vector3(n.z, 0, -n.x)
	await _reset(1.0, false)
	_add_volume(b.vol)
	_interior_lights(c)
	# First person, standing a pace in front of the door, looking at it.
	var street_y := G - 7.0
	_look(at + n * 44.0 + Vector3(0, street_y + EYE - at.y, 0), at + Vector3(0, 13, 0))
	await _shot("door_first_person.png")
	# The player's capsule beside the door, seen from the street.
	_capsule(Vector3(at.x, G, at.z) + n * 3.0 + side * (float(d.w) / 2.0 + 7.0))
	_villager(Vector3(at.x, G, at.z) - n * 1.0, atan2(n.x, n.z))
	_look(at + n * 70.0 + side * 22.0 + Vector3(0, street_y + 24 - at.y, 0), at + Vector3(0, 12, 0) + side * 6.0)
	await _shot("door_villager_player.png")


func _sheet(f: StringName) -> void:
	# Cutaway top views of the furnished floors (roof and everything over the storey removed), 3 x 2.
	var cw := 640
	var chh := 480
	var sheet := Image.create(cw * 3, chh * 2, false, Image.FORMAT_RGB8)
	var i := 0
	for s: int in (SEEDS if f == &"g" else SEEDS_UP):
		var b := _build_house(s)
		var c: CottageBuilder = b.c
		var vol: VoxelVolume = b.vol
		var sz := vol.get_size()
		var G := c.y0 + 7
		var cut := G + 30
		if f == &"u":
			if c._up_h <= 0:
				continue
			cut = c._y_up + 22
		vol.fill_box(Vector3i(0, cut, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
		if f == &"u":
			pass
		await _reset(0.9, true)
		_add_volume(vol)
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var cx := (c.x0 + c.x1) / 2.0
		var cz := (mini(c.z0, c.rz0) + maxi(c.z1, c.rz1) + plan_extra(b.plan)) / 2.0
		_cam.size = maxf((c.x1 - c.x0) + 2 * b.plan.bay + 16, ((c.z1 - c.z0) + 2 * b.plan.bay + 16) * float(W) / H) * VOX / (float(W) / H)
		_cam.position = Vector3(cx, 150, cz) * VOX
		_cam.rotation_degrees = Vector3(-90, 0, 0)
		_sun.rotation_degrees = Vector3(-70, 20, 0)
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(cw, chh, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, cw, chh), Vector2i((i % 3) * cw, (i / 3) * chh))
		i += 1
	var p := out.path_join("cutaway_%s.png" % ("ground" if f == &"g" else "upper"))
	sheet.save_png(p)
	print("SHOT ", ProjectSettings.globalize_path(p))


func plan_extra(plan: BuildingPlan) -> float:
	return float(plan.bay) if not plan.wing.is_empty() else 0.0


# ------------------------------------------------------------------ forest

func _forest() -> void:
	var r := RegionBuilder.new()
	r.v2 = true
	r.build()
	await _reset(1.0, false)
	var tl: Array = r.trails[2]
	var k := tl.size() / 3
	var p: Vector2i = tl[k]
	var q: Vector2i = tl[mini(k + 40, tl.size() - 1)]
	_add_volume(r.volume, Rect2i(p.x - 128, p.y - 128, 256, 256).intersection(Rect2i(0, 0, r.nx, r.nz)))
	var g := r.gh(p.x, p.y) + 1
	_look(Vector3(p.x, g + EYE, p.y), Vector3(q.x, r.gh(q.x, q.y) + 1 + EYE - 3, q.y))
	await _shot("forest_trail.png")
	# Off the trail: the same wood, between the trunks.
	var o := Vector2i(p.x + 40, p.y)
	_look(Vector3(o.x, r.gh(o.x, o.y) + 1 + EYE, o.y), Vector3(o.x + 40, r.gh(o.x, o.y) + 1 + EYE - 2, o.y + 20))
	await _shot("forest_off_trail.png")
	# And the reference (v1) wood at the same spot, for comparison.
	var r1 := RegionBuilder.new()
	r1.build()
	await _reset(1.0, false)
	_add_volume(r1.volume, Rect2i(p.x - 128, p.y - 128, 256, 256).intersection(Rect2i(0, 0, r1.nx, r1.nz)))
	_look(Vector3(p.x, r1.gh(p.x, p.y) + 1 + EYE, p.y), Vector3(q.x, r1.gh(q.x, q.y) + 1 + EYE - 3, q.y))
	await _shot("forest_v1_same_spot.png")
