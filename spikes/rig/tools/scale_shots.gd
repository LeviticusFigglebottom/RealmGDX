extends SceneTree
## Release (rig village) scale captures, run against the scene the export runs:
##   coverage: a downward ray every 2 voxels over the whole region once the collision is complete, as a
##             raw map (tools: game/tools/scale_legend.py adds the key and pairs it with `legacy`);
##   shots:    the v2 cottage in the village with the player beside its door, first person at the door,
##             inside the hall, at the stair foot, and among the trees off the trail (needs a window).
## Run: godot --path spikes/rig --fixed-fps 60 --script res://tools/scale_shots.gd -- out=<dir> [legacy] [noshots]

const S := 1.0 / 16.0
const EYE := 21.5

var out := "res://../../captures/scale"
var scene: Node
var p: PlayerController
var b: RegionBuilder
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func w(v: Vector3) -> Vector3:
	return (v + scene.OFF) * S


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for a: String in args:
		if a.begins_with("out="):
			out = a.substr(4)
	var legacy := args.has("legacy")
	AudioServer.set_bus_mute(0, true)
	scene = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(scene)
	p = scene.player
	b = scene.builder
	var f := 0
	while f < 60 * 120 and not (legacy or (scene.spawned and scene.collision_done())):
		await physics_frame
		f += 1
	for i in 10:
		await physics_frame
	await _coverage("legacy" if legacy else "release")
	if legacy or args.has("noshots") or DisplayServer.get_name() == "headless":
		quit()
		return
	await _shots()
	quit()


func _coverage(tag: String) -> void:
	var space := p.get_world_3d().direct_space_state
	var img := Image.create(b.nx / 2, b.nz / 2, false, Image.FORMAT_RGB8)
	var hit := 0
	var miss := 0
	for z in range(0, b.nz, 2):
		for x in range(0, b.nx, 2):
			var q := PhysicsRayQueryParameters3D.create(w(Vector3(x + 0.5, b.ny + 4, z + 0.5)), w(Vector3(x + 0.5, -40, z + 0.5)), 1)
			var r := space.intersect_ray(q)
			var g := (b.volume.get_column_top(x, z) + 1) * S
			if r.is_empty():
				miss += 1
				img.set_pixel(x / 2, z / 2, Color(0.85, 0.1, 0.1))
			else:
				hit += 1
				var dy: float = (r.position as Vector3).y - (g + scene.OFF.y * S)
				var shade := clampf(g / (b.ny * S) * 2.5, 0.25, 1.0)
				img.set_pixel(x / 2, z / 2, Color(0.1, shade * 0.8, 0.2) if absf(dy) <= 0.02 else Color(0.9, 0.8, 0.1))
	var sp: Vector3 = scene.vox(scene.spawn_pos)
	img.fill_rect(Rect2i(int(sp.x / 2) - 2, int(sp.z / 2) - 2, 5, 5), Color(1, 1, 1))
	var path := out.path_join("coverage_%s_raw.png" % tag)
	img.save_png(ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)
	print("COVERAGE %s: %d columns with collision, %d without (%.1f %%)" % [tag, hit, miss, 100.0 * miss / (hit + miss)])


# ------------------------------------------------------------------ shots

func _place(v: Vector3, yaw: float) -> void:
	p.global_position = w(v)
	p.velocity = Vector3.ZERO
	p.cam_yaw = yaw
	p.reset_physics_interpolation()
	if scene.has_method("teleported"):
		scene.teleported(w(v))


func _look(eye: Vector3, at: Vector3) -> void:
	cam.global_position = w(eye)
	cam.look_at(w(at), Vector3.UP)


func _shot(name: String) -> void:
	for i in 6:
		_hide_overlays(root)
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := out.path_join(name)
	img.save_png(ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)
	print("SHOT ", ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)


## Floor height (voxels) under column (x, z) below `from` (the first upward face).
func _floor(x: float, z: float, from: float) -> float:
	var space := p.get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(w(Vector3(x, from, z)), w(Vector3(x, -40, z)), 1))
	return from if r.is_empty() else (r.position as Vector3).y / S - scene.OFF.y


func _shots() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.05
	cam.far = 400.0
	scene.add_child(cam)
	cam.make_current()
	cam.cull_mask = 0xFFFFF & ~ViewModel.VM_LAYER
	_hide_overlays(root)
	var df: Vector2i = b.door_front()
	var hb: Dictionary = b.house_box()
	var street := _floor(df.x, df.y + 6, 200)
	# 1. The house in the village, the player beside the steps (third person, from across the street).
	_place(Vector3(df.x + 16, street + 0.5, df.y + 4), 0.0)
	for i in 30:
		await physics_frame
	_freeze(true)
	_look(Vector3(df.x - 30, street + 34, df.y + 120), Vector3(df.x - 6, street + 40, hb.z1 - 10))
	await _shot("village_house_player.png")
	# 2. First person, a few paces in front of the door (the villagers out of the way).
	p.visible = false
	for d: Node3D in scene.dummies:
		if d != scene.sitter:
			d.visible = false
	_look(Vector3(df.x, street + EYE, df.y + 34), Vector3(df.x, street + 26, hb.z1))
	await _shot("village_door_first_person.png")
	# 3. Inside, a step in from the door, looking across the hall.
	var anchors: Dictionary = b.anchors.get(&"house", {})
	var stairs: Array = anchors.get(&"stairs", [])
	var g_in := _floor(df.x, hb.z1 - 12, street + 40)
	var room := Rect2i(b.house_lot.x + 1, b.house_lot.y + 1, b.house_plan.length_x() - 1, b.house_plan.length_z() - 1)
	var eye := _free_eye(room, g_in, Vector2(df.x, hb.z1 - 26))
	_look(eye, _far_floor(room, g_in, eye))
	await _shot("village_interior.png")
	# 4. The stair, from a pace back from its foot.
	if not stairs.is_empty():
		var st: Dictionary = stairs[0]
		var path: Array = st.path
		var foot: Vector2 = Vector2(st.foot[0]) + Vector2(0.5, 0.5)
		var t1: Vector3i = path[mini(3, path.size() - 1)]
		var dir := (Vector2(t1.x, t1.z) - foot).normalized()
		var e := foot - dir * 6.0
		var gf := _floor(e.x, e.y, g_in + 30)
		_look(Vector3(e.x, gf + EYE, e.y), Vector3(t1.x, t1.y + 10, t1.z))
		await _shot("village_stair_foot.png")
	# 5. The wood off the trail: the player among the trunks (third person), then its own view.
	var spot := _forest_spot()
	if spot != Vector2i(-1, -1):
		var gy := _floor(spot.x, spot.y, b.ny + 4)
		p.visible = true
		_freeze(false)
		_place(Vector3(spot.x, gy + 0.5, spot.y), 0.0)
		for i in 30:
			await physics_frame
		_freeze(true)
		var pv: Vector3 = scene.vox(p.global_position)
		var head := pv + Vector3(0, 20, 0)
		var best := head + Vector3(0, 10, 0)
		for k in 16:                          # the first direction with 70 voxels of clear sight to the head
			var d := Vector3(cos(k * TAU / 16.0), 0.25, sin(k * TAU / 16.0)).normalized()
			if _sight(head, head + d * 70.0):
				best = head + d * 70.0
				break
		_look(best, pv + Vector3(0, 14, 0))
		await _shot("village_forest_player.png")
		p.visible = false
		_look(Vector3(pv.x, pv.y + EYE, pv.z), Vector3(pv.x + 60, pv.y + EYE - 4, pv.z - 40))
		await _shot("village_forest_first_person.png")


## A forest column off the trails with trunks round it: the densest open forest spot near the middle.
func _forest_spot() -> Vector2i:
	var best := Vector2i(-1, -1)
	var bn := -1
	for z in range(60, b.nz - 60, 16):
		for x in range(60, b.nx - 60, 16):
			if b.mat[z * b.nx + x] != 5 or b._trail_d(x, z) < 40.0:
				continue
			var gy := b.gh(x, z)
			var free := true
			for k in range(1, 30, 3):
				if b.volume.get_voxel(x, gy + k, z) != 0:
					free = false
					break
			if not free:
				continue
			var n := 0
			for dz in range(-48, 49, 4):
				for dx in range(-48, 49, 4):
					var c := b.volume.get_voxel(x + dx, b.gh(x + dx, z + dz) + 11, z + dz)
					if c != 0 and (b.pal.groups[&"bark"].has(c) or b.pal.groups[&"birch"].has(c) or b.pal.groups[&"pinebark"].has(c)):
						n += 1
			if n > bn:
				bn = n
				best = Vector2i(x, z)
	return best


func _hide_overlays(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_overlays(c)


func _solid_v(x: int, y: int, z: int) -> bool:
	return b.volume.get_voxel(x, y, z) != 0


## A standing eye on floor y nearest `near` inside `room`: a column of radius 5 and 30 high, clear.
func _free_eye(room: Rect2i, y: float, near: Vector2) -> Vector3:
	var yi := roundi(y)
	var best := Vector3(near.x, y + EYE, near.y)
	var bd := INF
	for z in range(room.position.y + 5, room.end.y - 5):
		for x in range(room.position.x + 5, room.end.x - 5):
			var d := Vector2(x - near.x, z - near.y).length_squared()
			if d >= bd or not _solid_v(x, yi - 1, z):
				continue
			var ok := true
			for dz in range(-5, 6):
				for dx in range(-5, 6):
					if dx * dx + dz * dz > 25:
						continue
					for k in range(0, 30, 3):
						if _solid_v(x + dx, yi + k, z + dz):
							ok = false
							break
					if not ok:
						break
				if not ok:
					break
			if ok:
				bd = d
				best = Vector3(x + 0.5, y + EYE, z + 0.5)
	return best


func _far_floor(room: Rect2i, y: float, eye: Vector3) -> Vector3:
	var best := Vector3(room.get_center().x, y + 14, room.get_center().y)
	var bd := -1.0
	for z in range(room.position.y + 3, room.end.y - 3, 2):
		for x in range(room.position.x + 3, room.end.x - 3, 2):
			var t := Vector3(x, y + 14, z)
			var d := Vector2(x - eye.x, z - eye.z).length_squared()
			if d > bd and _sight(eye, t):
				bd = d
				best = t
	return best


func _sight(a: Vector3, c: Vector3) -> bool:
	var n := int(a.distance_to(c))
	for i in range(2, n):
		var q := a.lerp(c, float(i) / n)
		if _solid_v(int(q.x), int(q.y), int(q.z)):
			return false
	return true


## The player still and its first-person arm overlay off (the controller re-shows it every frame).
func _freeze(on: bool) -> void:
	p.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if p.vm != null:
		p.vm.set_shown(false)
