extends "res://actors/player/tests/test_work_free.gd"
## The rows WF1, WF2, WF4 and WF5 of test_work_free.gd (read its head), and beside them what the wait before it comes over somebody does:
## a townsman at the nine places of WF1 with half a second and with nine tenths, everything else the same.
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_work_free_notch.gd


func _rows() -> void:
	var at := PackedVector3Array()
	var ways := PackedVector3Array()
	for k in 3:
		var o := Vector3(float(k) * 14.0, 40.0, 0.0)
		_notch(o, 66.0, float([0.6, 0.8, 0.95][k]))
		_behind(o, 66.0, float([0.6, 0.8, 0.95][k]))
		_box(o + Vector3(0.0, -3.0, 0.0), Vector3(13.0, 1.0, 13.0))
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			at.append(o + Vector3(0.0, 1.2, 0.0))
			ways.append(d)
	for again: float in [0.0, 0.15]:
		for wait: float in [0.5, 0.9]:
			_wait = wait
			_again = again
			var got: Array = await _go(at, ways, 240, false, false, true)
			var out: PackedInt32Array = got[4]
			print("FAIL-LIST a townsman, wait %.2f, again %.2f: out of %d of 9, not out: %s" % [wait, again, range(9).filter(func(i: int) -> bool: return out[i] >= 6).size(),
				range(9).filter(func(i: int) -> bool: return out[i] < 6).map(func(i: int) -> String: return "%d/%d %s" % [i / 3, i % 3, (got[2] as Array)[i]])])
	_wait = 0.0
	_again = 0.0
	for c: Node in _host.get_children():
		c.free()
	await _notches()
