extends "res://tests/life/test_defeat_frame.gd"
# Where the frames of a wake go: every frame over 25 ms with the spans that ran in it.
var _n := 0

func _frame() -> Dictionary:
	LoadTrace.reset()
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var d: Dictionary = await super()
	_n += 1
	if float(d["wall"]) > 25.0 or LoadTrace.spans.keys().any(func(k: String) -> bool: return k.begins_with("leave")):
		print("WAKEPART f%d %.0f ms  physics %.0f process %.0f  %s" % [_n, d["wall"], Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, _big()])
	return d

func _run() -> void:
	await _frames(2)
	var j: Dictionary = await _begin("wake_probe")
	print("boot ", j.get("ok"), " ", j.get("error", ""))
	for barrow: bool in [true, true, true, false, false]:
		ValleyOrientation.pass_minutes(v, posmod(22 * 60 - ValleyOrientation.visible_minute(v), 1440))
		v.session.flush_p5_day()
		if barrow:
			v.action_toggle_dungeon()
		await _frames(30)
		_n = 0
		print("WAKEPART --- ", "barrow" if barrow else "open")
		var d := await _defeat()
		print("WAKEPART longest %.0f at frame %d of %d" % [d["wall"], d["at"], d["frames"]])
	await LJ.finish(self, j)
	quit(0)

func _big() -> Dictionary:
	var out := {}
	for k: String in LoadTrace.spans:
		if float(LoadTrace.spans[k]) >= 4.0:
			out[k] = snappedf(float(LoadTrace.spans[k]), 0.1)
	return out
