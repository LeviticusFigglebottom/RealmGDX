extends "res://tests/life/test_sleep_frame.gd"
## Diagnosis, not to be merged: which chunk of the Chronicle differs, and what the journal holds, before and after each move.
var _idle := 0.0
var _seen := 0

func _say(what: String) -> void:
	var ch: Object = v.session.chronicle
	var p := "user://sleepdiag.bin"
	ch.call(&"save_snapshot", ProjectSettings.globalize_path(p))
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		ch.call(&"save_snapshot", ProjectSettings.globalize_path(p))
		f = FileAccess.open(p, FileAccess.READ)
	f.seek(16)
	f.get_64(); f.get_64()
	for i in 3:
		var n := f.get_32()
		f.seek(f.get_position() + n)
	var cursor := f.get_64()
	f.get_64()
	var sums := ""
	while f.get_position() < f.get_length():
		var tag := f.get_buffer(4).get_string_from_ascii()
		f.get_32()
		var size := f.get_64()
		sums += "%s %08x  " % [tag, f.get_32()]
		var at := f.get_position()
		if tag == "JRNL":
			var n := f.get_32()
			for i in n:
				var t := f.get_64()
				var slot := f.get_8()
				var sq := f.get_32()
				var kind := f.get_8()
				var pl := [f.get_64(), f.get_64(), f.get_64(), f.get_64()]
				var ext := []
				for k in f.get_32():
					ext.append(f.get_64())
				if i >= _seen:
					print("FAIL SLEEPDIAG    journal %d/%d (cursor %d) arrival %d slot %d seq %d kind %d payload %s ext %s" % [i, n, cursor, t, slot, sq, kind, pl, ext])
			_seen = n
		f.seek(at + size)
	print("FAIL SLEEPDIAG %s tick %d sky %d hash %s\nFAIL SLEEPDIAG    %s" % [what, tick(), ValleyOrientation.visible_minute(v), ch.call(&"state_hash"), sums])

func _press(rq: ValleyRest, id: String, after := 60) -> Dictionary:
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
		_idle = [0.0, 1.0, 3.0, 3.0][r]
		var j: Dictionary = await _begin("sleep_diag_%d" % r, r != 0)
		_seen = 0
		print("FAIL SLEEPDIAG === life %d, card %s, idle %.0f s" % [r, r != 0, _idle])
		await _live([], [])
		_say("end")
		await LJ.finish(self, j)
		await _frames(10)
	quit(1)
