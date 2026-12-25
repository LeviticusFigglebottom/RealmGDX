extends Logger
## Counts engine and script errors raised while a headless AI test runs, so a test can assert "zero script errors"
## instead of only reading its own return values. Register with OS.add_logger(), remove with OS.remove_logger().

var errors: Array[String] = []
var warnings: int = 0
var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	_mutex.lock()
	if error_type == ERROR_TYPE_WARNING:
		warnings += 1
	else:
		errors.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


func error_count() -> int:
	_mutex.lock()
	var n := errors.size()
	_mutex.unlock()
	return n


func first_errors(n: int = 5) -> String:
	_mutex.lock()
	var out := "; ".join(errors.slice(0, n))
	_mutex.unlock()
	return out
