extends SceneTree
## P1 perf: the cost of InnBubble._slide_off_heads per physics frame (the extra test_move per idle actor with no floor
## contact). Builds the inn, lets it settle, then times the call over 600 physics frames, and counts the actors that
## took the test_move branch.
##   Godot --headless --path game --script res://tools/perf/head_slide_probe.gd

var _inn: Node
var _n := 0
var _times: Array = []
var _probes := 0


func _initialize() -> void:
	_inn = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(_inn)
	physics_frame.connect(_tick)


func _tick() -> void:
	_n += 1
	if _n < 240:
		return
	var bubble: Variant = _inn.get("bubble")
	if bubble == null:
		return
	var t := Time.get_ticks_usec()
	bubble.call(&"_slide_off_heads")
	_times.append((Time.get_ticks_usec() - t) / 1000.0)
	for a: Variant in bubble.host.actors:
		if is_instance_valid(a) and a.is_on_floor():
			var fc := false
			for i in a.get_slide_collision_count():
				if a.get_slide_collision(i).get_normal().y > 0.2:
					fc = true
			if not fc:
				_probes += 1
	if _times.size() >= 600:
		_times.sort()
		var s := 0.0
		for v: float in _times:
			s += v
		print("HEAD_SLIDE_PROBE actors %d frames %d avg %.4f p50 %.4f p90 %.4f p99 %.4f max %.4f ms, test_moves/frame %.1f" % [
			bubble.host.actors.size(), _times.size(), s / _times.size(), _times[300], _times[540], _times[594], _times[599],
			float(_probes) / _times.size()])
		physics_frame.disconnect(_tick)
		_inn.queue_free()
		quit(0)
