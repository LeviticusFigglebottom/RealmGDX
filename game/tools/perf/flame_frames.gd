extends SceneTree
## Close-ups of the voxel flames, for before/after pictures when the flame code changes (perf round six: the flames
## moved to the GPU). Windowed; headless it only prints where it would look.
##   godot --path game --script res://tools/perf/flame_frames.gd -- out=<dir> [tag=before]
## Frames, 1280x720: <tag>_flagon_hearth.png (the inn's hearth fire), <tag>_dungeon_brazier.png (the dungeon's first
## brazier). The camera stands 1.5-2.2 m off the flame, a little above it, out in the room.
## Also prints the frame time over 3 s at each view.

var _out := "user://flame_frames"
var _tag := "shot"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("tag="):
			_tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _scene("res://scenes/inn/inn_evening.tscn", 1.5, "flagon_hearth", Vector3(0.0, 0.45, 1.0).normalized() * 2.2)
	await _scene("res://scenes/dungeon/dungeon.tscn", 1.7, "dungeon_brazier")
	quit()


## `from`: the camera's offset from the flame (zero: the clearest of eight sides). The hearth opens to +z, the side its
## light stands on (scenes/dungeon/dungeon.gd _build_lights).
func _scene(path: String, size: float, file_name: String, from := Vector3.ZERO) -> void:
	var s: Node = (load(path) as PackedScene).instantiate()
	root.add_child(s)
	await _seconds(8.0)
	var flame: Node3D = null
	for f: Node in s.find_children("*", "MultiMeshInstance3D", true, false):
		if f is VoxelFlame and is_equal_approx(float(f.get("size")), size):
			flame = f
			break
	if flame == null:
		printerr("flame_frames: no flame of size %s in %s" % [size, path])
		s.queue_free()
		await _frames(3)
		return
	var at := flame.global_position + Vector3(0.0, 0.35 * size, 0.0)
	var best := Vector3.FORWARD
	var far := -1.0
	var space := (s as Node3D).get_world_3d().direct_space_state
	for k in 8:
		var d := Vector3(sin(k * TAU / 8.0), 0.35, cos(k * TAU / 8.0)).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + d * 2.5))
		var free := 2.5 if hit.is_empty() else at.distance_to(hit["position"])
		if free > far + 0.05:
			far = free
			best = d
	var cam := Camera3D.new()
	cam.fov = 60.0
	s.add_child(cam)
	cam.global_position = at + (from if from != Vector3.ZERO else best * minf(1.5, far - 0.2))
	cam.look_at(at, Vector3.UP)
	cam.make_current()
	await _seconds(3.0)
	print("flame_frames: %s flame at %s, camera %s, fps %.1f" % [file_name, flame.global_position.snappedf(0.01),
			cam.global_position.snappedf(0.01), Engine.get_frames_per_second()])
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		var img := root.get_texture().get_image()
		var p := _out.path_join("%s_%s.png" % [_tag, file_name])
		print("flame_frames: saved %s err=%d" % [p, img.save_png(p)])
	s.queue_free()
	await _frames(5)


func _seconds(t: float) -> void:
	await create_timer(t).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame
