extends "res://tests/life/test_sleep_frame.gd"
## Diagnosis, not to be merged: what the road was told, since when, and how far the weather is worked out, before each move and at each state.
var _idle := 0.0

func _say(what: String) -> void:
	var w: Object = v.session.weather_sim
	print("FAIL SLEEPDIAG %s tick %d sky %d weather_tick %d %s told %s want %s hash %s" % [what, tick(), ValleyOrientation.visible_minute(v), int(w.get("current_tick")), w.get("weather_state"),
		v.session.chronicle.call(&"get_road_weather"), ValleyWeRoads.road_weather(v.session), v.session.chronicle.call(&"state_hash")])

func _press(rq: ValleyRest, id: String, after := 60) -> Dictionary:
	_say("card open  ")
	var left := _idle
	while left > 0.0:
		await process_frame
		left -= v.get_process_delta_time()
	_say("before " + id)
	var out := await super(rq, id, after)
	_say("after " + id + "  ")
	return out

func _run() -> void:
	for r in 4:
		_idle = [0.0, 0.0, 1.0, 3.0][r]
		var j: Dictionary = await _begin("sleep_diag_%d" % r, r != 0)
		print("FAIL SLEEPDIAG === life %d, card %s, idle %.0f s" % [r, r != 0, _idle])
		await _live([], [])
		_say("end")
		await LJ.finish(self, j)
		await _frames(10)
	quit(1)
