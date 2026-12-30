extends "res://tests/life/test_sleep_frame.gd"
## Diagnosis, not to be merged: what is written into the people's store late after a wake, frame by frame, in both lives.

func _people() -> String:
	return JSON.stringify(bytes_to_var(v.session.deeds.store.snapshot()), "", true)

func world_state() -> Dictionary:
	ValleyWeRoads.tell_before_hours(v)
	v.session.flush_p5_day()
	var was := _people()
	print("FAIL SLEEPDIAG wake %s tick %d people %d" % ["card" if v.hours_behind_card else "call", tick(), was.hash()])
	for f in 400:
		await process_frame
		var now := _people()
		if now != was:
			var n := 0
			while n < mini(was.length(), now.length()) and was[n] == now[n]:
				n += 1
			print("FAIL SLEEPDIAG   frame %d, %d minute, %d -> %d, len %d -> %d, at %d of tables %d:\nFAIL SLEEPDIAG      %s\nFAIL SLEEPDIAG      %s" % [f, ValleyOrientation.visible_minute(v), was.hash(), now.hash(), was.length(), now.length(), n, now.find("\"tables\""), was.substr(maxi(0, n - 260), 460), now.substr(maxi(0, n - 260), 460)])
			was = now
	return {}

func save_sections() -> Dictionary:
	return {}

func _live(_s: Array, _t: Array) -> Dictionary:
	for i in 3:
		_to_hour(21)
		v.autosave_manager.advance_clock(3600.0)
		await _press(await _rest_card(), "sleep", 2)
		await world_state()
	_to_hour(10)
	await _press(await _rest_card(), "wait_dusk", 2)
	await world_state()
	return {}

func _run() -> void:
	for r in 2:
		var j: Dictionary = await _begin("sleep_diag_%d" % r, r == 1)
		await _live([], [])
		await LJ.finish(self, j)
		await _frames(10)
	quit(1)
