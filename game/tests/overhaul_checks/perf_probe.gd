extends SceneTree
## Overhaul performance probe: opens a scene in a real window at 1920x1080 (never headless: there is no
## renderer there), waits for it to settle, then turns a fixed camera through 8 headings at the player and
## over an overhead pass, recording draw calls and frame time every frame, for tools/overhaul_checks/perf_budget.py.
## Run (Windows, from the repo root, with the game's graphics preset set to High):
##   godot --path game --script res://tests/overhaul_checks/perf_probe.gd -- scene=valley out=<dir>/perf_valley.json
## scene= takes valley | hamlet | inn | slice | dungeon or any res:// .tscn path.

const SCENES := {
	"valley": "res://scenes/valley/living_valley.tscn",
	"hamlet": "res://scenes/hamlet/hamlet_demo.tscn",
	"inn": "res://scenes/inn/inn_evening.tscn",
	"slice": "res://scenes/slice/slice.tscn",
	"dungeon": "res://scenes/dungeon/dungeon.tscn",
}
const SETTLE_FRAMES := 240
const FRAMES_PER_POSE := 60

var _scene := "valley"
var _out := "user://overhaul_checks/perf_valley.json"
var _quality := "unset"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			_scene = a.substr(6)
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("quality="):
			_quality = a.substr(8)
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("perf_probe: needs a real window (run without --headless)")
		quit(1)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	var path: String = SCENES.get(_scene, _scene)
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("perf_probe: cannot load %s" % path)
		quit(1)
		return
	var s := packed.instantiate()
	root.add_child(s)
	# quality= names the preset to measure; apply it (a new journey starts on Medium, so a label alone measured Medium).
	if _quality != "unset":
		var q: Variant = load("res://polish/graphics_quality.gd")
		q.call("apply_preset", _quality, s, root)
		_quality = str(q.call("get_current_preset_name"))
	for i in SETTLE_FRAMES:
		await process_frame
	var focus := _focus_point()
	var cam := Camera3D.new()
	cam.name = "PerfProbeCamera"
	cam.fov = 70.0
	root.add_child(cam)
	cam.make_current()
	var poses: Array = []
	for k in 8:
		var yaw := TAU * float(k) / 8.0
		poses.append({name = "heading_%d" % (k * 45), pos = focus + Vector3(0, 1.6, 0), look = focus + Vector3(sin(yaw) * 10.0, 1.4, cos(yaw) * 10.0)})
	poses.append({name = "overhead", pos = focus + Vector3(0, 40, -40), look = focus})
	var samples: Array = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	for p: Dictionary in poses:
		cam.global_position = p.pos
		cam.look_at(p.look, Vector3.UP)
		for f in FRAMES_PER_POSE:
			await process_frame
			var now := Time.get_ticks_usec()
			samples.append({
				t = float(now - t0) / 1e6,
				frame_ms = float(now - last) / 1000.0,
				draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				pose = p.name,
			})
			last = now
	# The window's pixels, which 3D renders at; get_visible_rect() is the 1600x900 canvas_items base size.
	var size := Vector2(DisplayServer.window_get_size())
	var doc := {
		probe = "perf_probe.gd", scene = _scene, resolution = [int(size.x), int(size.y)],
		gpu = RenderingServer.get_video_adapter_name(), driver = RenderingServer.get_video_adapter_vendor(),
		quality = _quality, samples = samples,
	}
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(doc, "  "))
		f.close()
		print("perf_probe: %s, %d samples -> %s" % [_scene, samples.size(), _out])
	else:
		push_error("perf_probe: cannot write %s" % _out)
	quit()


## The local player's body if the scene has one, else the origin.
func _focus_point() -> Vector3:
	for n in get_nodes_in_group(&"rig_actors"):
		if n is RigActor and (n as RigActor).slot == 0:
			return (n as Node3D).global_position
	var any := get_nodes_in_group(&"rig_actors")
	if not any.is_empty() and any[0] is Node3D:
		return (any[0] as Node3D).global_position
	return Vector3.ZERO
