extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): the ways to have nothing to do with it; from New Journey, by keys (The Old Empire).
##   LATE    a plotter who finds the player and is not heard for three hours goes, and comes again another day
##   SILENT  "I heard nothing": the plot goes on, the player is not in it, and nobody comes again
## Run: godot --headless --path game --script res://tests/plot/test_plot_silent.gd


func _run() -> void:
	print("== a plot kept quiet ==")
	await _silent()
	print("plot_silent: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _silent() -> void:
	if not await _open_world("silent", plot_world()):
		_ok("BOOT", "New Journey boots the valley", false)
		return
	var L := _life()
	await _step_out()
	var n := await _nights_until(func() -> bool: return L._body("offer") != null, 12)
	await _wait(func() -> bool: return L._body("offer") == null or L._body("offer").state == "here", 90.0)
	_ok("LATE", "somebody finds the player", n >= 1 and L._body("offer") != null, _bodies())
	for _i in 4:
		await _flagon("wait_hour")
		await _wait(func() -> bool: return int(_t().misses) > 0, 1.0)
		if int(_t().misses) > 0:
			break
	_ok("LATE", "not heard for three hours, he goes, and means to come again", int(_t().misses) == 1 and String(_t().stage) == "offer" and int(_t().due) > _tick() and L.card_kind() == "", _bodies())
	await _step_out()
	n = await _nights_until(func() -> bool: return L._body("offer") != null, 3)
	var r := await _hear_plot("offer")
	_ok("LATE", "another day he is heard", bool(r.ok), String(r.detail))
	var plot := int(_plot().plot)
	await _click("silent")
	var st := _plot()
	_ok("SILENT", "the plot goes on without him", int(st.plot) == plot and not bool(st.in_plot) and String(_t().stage) == "", _bodies())
	await _save_load()
	_ok("SILENT", "F5/F9: it is remembered", (_t().done as Array).has(plot) and int(_t().rest) > _tick() + 20 * 1440)
	n = await _nights_until(func() -> bool: return not L.bodies.is_empty(), 3)
	_ok("SILENT", "and nobody comes again", n == -1 and L.bodies.is_empty(), _bodies())
	await _quit_journey()
