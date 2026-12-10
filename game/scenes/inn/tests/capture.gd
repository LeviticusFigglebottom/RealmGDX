extends SceneTree
## Windowed captures of the M2 inn (run with --fixed-fps 30). Args after --: shot names (default: all).
## Each shot: a voxel-space camera from/to (or the player's own camera), optional setup callable.
const OUT := "res://../captures/m2/"
var sc: Node
var shots := {}


func _initialize() -> void:
	_go.call_deferred()


func V(x: float, y: float, z: float) -> Vector3:
	return sc.vpos(Vector3(x, y, z))


func _go() -> void:
	var want := OS.get_cmdline_user_args()
	AudioServer.set_bus_mute(0, true)
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	root.add_child(sc)
	for i in 30:
		await process_frame
	var fy := 48.0
	shots = {
		"overview": [V(132, fy + 64, 398), V(300, fy + 6, 520)],
		"bar": [V(250, fy + 30, 452), V(305, fy + 18, 470)],
		"hearth": [V(250, fy + 30, 520), V(160, fy + 14, 470)],
		"balcony_door3": [V(316, 108 + 24, 548), V(316, 108 + 18, 574)],
		"gibbet": [V(200, fy + 26, 372), V(230, fy + 50, 262)],
		"player_fp": "pc",
	}
	var names: Array = want if not want.is_empty() else shots.keys()
	for n in names:
		await shoot(n)
	quit()


func shoot(n: String, extra_frames := 20) -> void:
	var s = shots.get(n)
	var cam: Camera3D
	if s is String:
		cam = sc.pc.cam
	else:
		cam = Camera3D.new()
		cam.fov = 70
		cam.near = 0.03
		root.add_child(cam)
		cam.global_position = s[0]
		cam.look_at(s[1])
	cam.make_current()
	for i in extra_frames:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var p := ProjectSettings.globalize_path(OUT) + n + ".png"
	img.save_png(p)
	print("shot ", n, " -> ", p)
	if not (s is String):
		cam.queue_free()
