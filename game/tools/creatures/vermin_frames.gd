extends SceneTree
## Lane creatures: the rats and bats of the cellars and the undercroft as the dungeon scene shows them, with its own
## lamps (`_lit` frames add a hand lamp, to judge the model where the scene is dark). Run with --fixed-fps 30.
##   godot --path game --fixed-fps 30 --script res://tools/creatures/vermin_frames.gd -- out=<dir>

const SIZE := Vector2i(960, 540)

var _out := ""
var _d: Node3D = null
var _cam: Camera3D = null
var _lamp: OmniLight3D = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


## The yaw round `at` from which the camera sees it, and a place for it `dist` away.
func _view(at: Vector3, yaw: float, dist: float, up: float) -> Vector3:
	var space := _d.get_world_3d().direct_space_state
	for i in 32:
		var y := yaw + 0.2 * ((i + 1) >> 1) * (1 if i & 1 else -1)
		var p := at + Vector3(sin(y) * dist, up, cos(y) * dist)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p, at.lerp(p, 0.3))).is_empty():
			return p
	return at + Vector3(sin(yaw) * dist, up, cos(yaw) * dist)


func _look(at: Vector3, yaw: float, dist: float, up: float, fov: float) -> void:
	_cam.make_current()
	_cam.fov = fov
	_cam.global_position = _view(at, yaw, dist, up)
	_cam.look_at(at)
	_lamp.global_position = _cam.global_position + Vector3(0, 0.4, 0)


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	DirAccess.make_dir_recursive_absolute(_out)
	_d = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_d)
	await _frames(90)
	_d.set_process(false)
	_d.set_physics_process(false)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.near = 0.03
	_d.add_child(_cam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.88, 0.7)
	_lamp.light_energy = 0.8
	_lamp.omni_range = 5.0
	_lamp.visible = false
	_d.add_child(_lamp)
	var hero: Camera3D = _d.get(&"_cam")      # the critters go by where the game's own camera is
	var rats: RatPack = _d.find_children("*", "RatPack", true, false)[0]
	var rows: Array = rats.get(&"_rats")
	print("rats: ", rows.size())
	var shown := 0
	for k in range(0, rows.size(), maxi(1, rows.size() / 4)):
		if shown >= 4:
			break
		var r: Dictionary = rows[k]
		var world: CritterWorld = rats.get(&"_world")
		hero.global_position = world.to_scene(r.pos) + Vector3(0.0, 1.6, 6.0)
		await _frames(20)
		var at := world.to_scene(r.pos)
		_look(at + Vector3(0, 0.08, 0), float(r.yaw) + 1.1, 0.95, 0.45, 40.0)
		await _frames(2)
		await _shot("rat_%d" % shown)
		_lamp.visible = true
		await _frames(2)
		await _shot("rat_%d_lit" % shown)
		_lamp.visible = false
		shown += 1
	# A bolt, frame by frame.
	var b: Dictionary = rows[0]
	var rw: CritterWorld = rats.get(&"_world")
	hero.global_position = rw.to_scene(b.pos) + Vector3(0.0, 1.6, 6.0)
	await _frames(10)
	_lamp.visible = true
	hero.global_position = rw.to_scene(b.pos) + Vector3(0.5, 0.6, 0.5)
	await _frames(6)
	for i in 4:
		_look(rw.to_scene(b.pos) + Vector3(0, 0.08, 0), float(b.yaw) + 1.4, 1.2, 0.5, 45.0)
		await _frames(2)
		await _shot("rat_bolt_%d" % i)
	_lamp.visible = false
	# The roosts: asleep from a hero's eye, close, and taking wing.
	var flyers: Flyers = _d.find_children("*", "Flyers", true, false)[0]
	var roosts: Array = flyers.get(&"_roosts")
	print("roosts: ", roosts.size())
	for k in mini(2, roosts.size()):
		var ro: Dictionary = roosts[k]
		var bat: Dictionary = ro.bats[0]
		hero.global_position = (bat.hang as Vector3) + Vector3(0.0, 0.0, 40.0)
		await _frames(10)
		_look(bat.hang, 0.6, 0.9, -0.35, 40.0)
		await _frames(2)
		await _shot("bat_hang_%d" % k)
		_lamp.visible = true
		await _frames(2)
		await _shot("bat_hang_%d_lit" % k)
		_look(ro.centre, 0.6, 4.5, -1.0, 60.0)
		_lamp.visible = false
		await _frames(2)
		await _shot("bat_roost_%d" % k)
		hero.global_position = bat.hang
		await _frames(25)
		_lamp.visible = true
		for i in 4:
			var up: Dictionary = bat
			for o: Dictionary in ro.bats:
				if int(o.state) == 2:
					up = o
					break
			_look(up.pos, atan2((up.vel as Vector3).x, (up.vel as Vector3).z) + 0.7, 1.1, 0.1, 50.0)
			await _frames(1)
			await _shot("bat_fly_%d_%d" % [k, i])
			await _frames(3)
		_lamp.visible = false
	print("VERMIN_FRAMES done")
	root.remove_child(_d)
	_d.free()
	quit(0)
