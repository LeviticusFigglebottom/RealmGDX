extends SceneTree
## Does a stored callable outlive its owner safely? A targeter keeps a provider of a node that is then freed; its memory is
## used again; the targeter asks its providers as it does ten times a second. Counts the engine's errors.
##   form=lambda  a lambda that uses `self` (it holds the node's bare address: Callable.is_valid() reads it after the free)
##   form=named   Callable(node, &"rows") (it holds the node's id)
##   form=signal  the lambda connected to a signal of a node that outlives it (the engine takes it off when the owner goes)
## A fresh process each: the lambda may also crash it.
## godot --headless --path game --script res://tools/perf/freed_lambda_hammer.gd -- form=lambda|named|signal [rounds=400]


signal asked(slot: int)


class Owner extends Node:
	var foes: Array[Dictionary] = []

	func rows(_slot: int) -> Array:
		return foes

	func lambda() -> Callable:
		return func(_slot: int) -> Array: return foes


class Ear extends Logger:
	var lines: Dictionary = {}

	func _log_error(_function: String, _file: String, _line: int, code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		lines[code] = int(lines.get(code, 0)) + 1


func _initialize() -> void:
	var form := "lambda"
	var rounds := 400
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("form="):
			form = arg.trim_prefix("form=")
		elif arg.begins_with("rounds="):
			rounds = int(arg.trim_prefix("rounds="))
	var ear := Ear.new()
	OS.add_logger(ear)
	var lock := LockOnTargeter.new()
	var alive := 0                              # a freed owner's provider that still called itself valid
	for i in rounds:
		var o := Owner.new()
		root.add_child(o)
		if form == "signal":
			asked.connect(o.lambda())
		else:
			lock.add_provider(o.lambda() if form == "lambda" else Callable(o, &"rows"))
		o.free()
		var fill: Array[PackedByteArray] = []
		for size in range(256, 1600, 16):       # the freed node's memory is written over, whatever its size class
			for k in 6:
				var b := PackedByteArray()
				b.resize(size)
				b.fill(0x5A + k)
				fill.append(b)
		lock.candidates(self)
		asked.emit(0)
		alive += lock.providers.size() + asked.get_connections().size()
		lock.providers.clear()
	OS.remove_logger(ear)
	print("HAMMER form=%s rounds=%d errors=%s still valid=%d" % [form, rounds, ear.lines, alive])
	quit()
