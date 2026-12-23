extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): the plot a player joined takes the seat, and somebody brings the new ruler's thanks. The Old Empire,
## seed 37: nine are sworn when he is asked, and the odds are better than even once he has won one more. From New Journey, by keys, without
## the plots page (test_plot_join's steps). If the blow fails he takes up his save by the stone again (F9) and sits the night out in the
## common room: another hour, another throw of the Chronicle's.
## Run: godot --headless --path game --script res://tests/plot/test_plot_won.gd


func _run() -> void:
	print("== a plot that takes the seat ==")
	await _journey(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 37)
	_ok("END", "the seat was taken", _way_it_went == "won", _way_it_went)
	print("plot_won: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _night(ruler: int) -> Dictionary:
	var now := await super(ruler)
	if int(now.get("ruler", 0)) != ruler and int(now.get("realm", 0)) != 0:
		return now
	print("     the blow failed: F9, back to the stone")
	await _press(&"quick_load")
	await _frames(30)
	var r := await _speak("meet")
	_ok("MEET", "after F9 they stand by the stone again", bool(r.ok), String(r.detail))
	await _click("tonight")
	for _i in 7:
		if String(_t().stage) != "strike":
			break
		await _flagon("wait_hour")
		await _step_out()
	return _plot()
