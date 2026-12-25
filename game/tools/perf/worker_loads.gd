extends SceneTree
## Which resources the game asks for first on a worker, and from which line. The first load() of a shader or a scene on a worker
## can need the main thread; if the main thread is waiting for that worker, the game hangs for ever (RigBake.material did).
## A loader of ours stands before the engine's: it is asked about every resource that is not in the cache, on the thread that
## wants it, notes it and says no. No class of the game is named here: that would load it before its time.
##   REALM_REGION=1 godot --headless --path game --script res://tools/perf/worker_loads.gd -- --saves-root=<empty> --prefs-dir=<empty> [wait=25]


class Ear extends ResourceFormatLoader:
	var lock := Mutex.new()
	var rows: Array = []
	var asked := 0
	var phase := "start"

	func _get_recognized_extensions() -> PackedStringArray:
		return []

	func _recognize_path(path: String, _type: StringName) -> bool:
		var main := OS.get_thread_caller_id() == OS.get_main_thread_id()
		var at := ""
		if not main:
			for b: ScriptBacktrace in Engine.capture_script_backtraces(false):
				for i in b.get_frame_count():
					if not b.get_frame_file(i).ends_with("worker_loads.gd"):
						at += "%s:%d < " % [b.get_frame_file(i).trim_prefix("res://"), b.get_frame_line(i)]
		lock.lock()
		asked += 1
		if not main:
			rows.append("%s | %s | %s" % [phase, path, at])
		lock.unlock()
		return false


var ear := Ear.new()


func _initialize() -> void:
	ResourceLoader.add_resource_format_loader(ear, true)
	_run.call_deferred()


func _tell(phase: String) -> void:
	ear.lock.lock()
	var rows := ear.rows
	ear.rows = []
	print("LOADS %s: %d asked so far, on workers in this part %d" % [ear.phase, ear.asked, rows.size()])
	ear.phase = phase
	ear.lock.unlock()
	var seen := {}
	for r: String in rows:
		seen[r] = int(seen.get(r, 0)) + 1
	for r: String in seen:
		print("LOADS   %dx %s" % [seen[r], r])


func _run() -> void:
	var wait := 25.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("wait="):
			wait = a.substr(5).to_float()
	# planted: a worker's first load must be heard, with its line
	var id := WorkerThreadPool.add_task(func() -> void: ResourceLoader.load("res://tools/perf/worker_loads_planted.none"))
	while not WorkerThreadPool.is_task_completed(id):
		await process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	_tell("title and new world")
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(3.0).timeout
	var menu: Node = null
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method("launch_new_world") and n.has_method("show_screen"):
			menu = n
			break
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("launch_new_world")
	var lv: Node = null
	var until := Time.get_ticks_msec() + 240000
	while lv == null and Time.get_ticks_msec() < until:
		await create_timer(0.5).timeout
		var w: Variant = launcher.get("active_world")
		if w is Node and (w as Node).get("session") != null:
			lv = w
	if lv == null:
		_tell("")
		print("LOADS no valley came")
		OS.kill(OS.get_process_id())
		return
	_tell("in the valley")
	await create_timer(wait).timeout
	_tell("a journey")
	lv.call("_travel_to_hamlet", 1)
	await create_timer(wait).timeout
	_tell("the barrow")
	lv.call("action_toggle_dungeon")
	await create_timer(wait).timeout
	_tell("")
	print("LOADS done")
	OS.kill(OS.get_process_id())
