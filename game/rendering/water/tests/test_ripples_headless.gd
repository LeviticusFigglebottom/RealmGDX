extends SceneTree
## WaterRipples without a RenderingDevice (headless, M2 recheck): _init_gpu used to call
## shader_create_from_spirv on a null RenderingDevice (water_ripples.gd:151), a script error on every load of a
## scene with water in a headless run. The gate captures script errors through an OS logger while a WaterRipples
## node goes through _ready, a few frames and _exit_tree, and fails on any error from water_ripples.gd.
##   godot --headless --path game --script res://rendering/water/tests/test_ripples_headless.gd
## Exit code 0 = PASS.


class ErrLog extends Logger:
	var errors: Array[String] = []
	var mutex := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		mutex.lock()
		errors.append("%s:%d %s %s %s" % [file, line, function, code, rationale])
		mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var log := ErrLog.new()
	OS.add_logger(log)
	var rd_present := RenderingServer.get_rendering_device() != null
	var w := WaterRipples.new()
	root.add_child(w)
	var cam := Camera3D.new()
	root.add_child(cam)
	for i in 10:
		await process_frame
	w.splash(Vector3.ZERO, 0.5, 1.0)
	for i in 5:
		await process_frame
	w.queue_free()
	for i in 5:
		await process_frame
	OS.remove_logger(log)
	var mine := log.errors.filter(func(e: String) -> bool: return e.contains("water_ripples"))
	var ok := mine.is_empty()
	print("RIPPLES HEADLESS: rendering device %s; %d errors from water_ripples.gd %s" % [rd_present, mine.size(), mine.slice(0, 3)])
	print("RIPPLES HEADLESS: %s" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
