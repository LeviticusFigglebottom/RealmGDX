extends SceneTree
## A session whose livelihoods have a water field hands the swimmer its query (signal_fit, 2026-12-22: it named a function
## WaterField does not have, so the callable was never valid and the water was dry). ValleyWorld puts its own query over
## it when the walked valley stands; this is the session without one. No button leads here: the wiring itself is called.
##   godot --headless --path game --script res://scenes/valley/tests/test_water_query_wired.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := ValleySession.new()
	var r := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 0})
	var ok := bool(r.get("ok", false)) and s.swim != null and s.livelihoods != null
	print("%s WQ0 the session boots with a swimmer and livelihoods" % ("PASS" if ok else "FAIL"))
	if ok:
		var wf := SwimController.WaterField.new(Vector2i(8, 8), 1.0, Vector3.ZERO)
		wf.levels.fill(3.0)
		s.livelihoods.water_field = wf
		s.swim.water_query = Callable()
		s._wire_live_hooks()
		var y := s.swim.query_water_y(Vector3(2.5, 0.0, 2.5))
		var wet := s.swim.water_query.is_valid() and is_finite(y) and is_equal_approx(y, wf.query_world_y(Vector3(2.5, 0.0, 2.5)))
		print("%s WQ1 the swimmer finds the field's water: %s m" % ["PASS" if wet else "FAIL", str(y)])
		var old := Callable(wf, &"surface_y").is_valid()
		print("%s WQ2 planted: the name it had before is no function of the field" % ("PASS" if not old else "FAIL"))
		ok = wet and not old
	s.release()
	quit(0 if ok else 1)
