extends SceneTree
## WS2 frames owed to the PC (docs/visual-audit/slice-ws2/README.md): the real flow, windowed, five PNGs.
##   title -> New Journey (old_empire, seed 11, first settlement, the market_craft background: sellsword, tied to Marta)
##   -> the valley at 18:00 -> the Flagon's door -> the inn as an interior -> 30 s -> 2 min -> back out.
## Frames (1920x1080 by default; `out=<dir>`, default user://ws2_frames):
##   ws2_1_door_outside.png    the valley, 18:00: the camera 5.8 m out on the door's axis, 1.7 m up, on the doorway
##   ws2_2_first_interior.png  the first frame inside (the player's own camera at the inn's arrival spot, yaw 0.5)
##   ws2_3_inn_30s.png         30 s from the door (the caption log must show >= 2 quirk barks or tells)
##   ws2_4_inn_2min.png        2 min from the door, the player turned to the gibbet (the dark POI in view)
##   ws2_5_walk_out.png        the first valley frame after walking back out (on the forecourt, facing out)
##   godot --path game --script res://tools/visual_audit/ws2_flagon_frames.gd -- out=C:/tmp/ws2
## Headless it runs the flow and skips the PNGs (no rendered texture).

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")

var _out := "user://ws2_frames"
var _shots: Array[String] = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	if DisplayServer.get_name() == "headless":
		print("  (headless) would save %s" % file_name)
		return
	var img := root.get_texture().get_image()
	var path := _out.path_join(file_name)
	if img != null and img.save_png(path) == OK:
		_shots.append(path)
		print("  saved %s" % path)


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("ws2_frames_tmp")
	DoorTest._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := DoorTest.make_launcher(self, tmp, "frames")
	await _frames(3)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(30)
	var v := launcher.active_world as LivingValley
	if v == null:
		printerr("ws2_flagon_frames: New Journey failed: %s" % String(j.get("error", "")))
		quit(1)
		return
	v.atmosphere_rig.set_hour(18.0, true)
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	# 1. The door from outside: the player stands on the forecourt; a still camera 5.8 m out looks at the doorway.
	v.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	var cam := Camera3D.new()
	cam.fov = 70.0
	v.add_child(cam)
	cam.global_position = door + od * 5.8 + Vector3(0.0, 1.7, 0.0)
	cam.look_at(door + Vector3(0.0, 1.45, 0.0), Vector3.UP)
	cam.make_current()
	await _physics(30)
	await _shot("ws2_1_door_outside.png")
	cam.queue_free()
	await _frames(2)
	# 2. Through the door (the interact key).
	v.action_context_interact()
	while launcher.active_scene_id != "inn":
		await _frames(1)
	var sc: Node = launcher.active_world
	await _physics(20)
	while not sc.mview.stream.complete():
		await _physics(5)
	await _shot("ws2_2_first_interior.png")
	# 3. 30 s from the door (the player steps into the doorway, as the scene gate does).
	var b = sc.bubble
	b.source_of(0).send(&"move", {"dir": Vector3(0.0, 0.0, 1.0)})
	await _physics(150)
	b.source_of(0).send(&"move", {"dir": Vector3.ZERO})
	await _physics(30 * 60 - 150)
	await _shot("ws2_3_inn_30s.png")
	# 4. 2 min: turn to the gibbet.
	await _physics(90 * 60)
	var pc: PlayerController = sc.pc
	var to: Vector3 = sc.vpos(InnT.gibbet_cage()) - (pc.actor.global_position + Vector3(0.0, 1.55, 0.0))
	pc.cam_yaw = atan2(-to.x, -to.z)
	pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await _physics(4)
	await _shot("ws2_4_inn_2min.png")
	# 5. Back to the threshold, turned to the way out, and out.
	pc.actor.global_position = sc.vpos(InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	await _physics(10)
	sc.action_leave_interior()
	while launcher.active_scene_id != "valley":
		await _frames(1)
	await _frames(30)
	await _shot("ws2_5_walk_out.png")
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	DoorTest._rm_tree(tmp)
	print("ws2_flagon_frames: %d frames in %s" % [_shots.size(), _out])
	quit(0)
