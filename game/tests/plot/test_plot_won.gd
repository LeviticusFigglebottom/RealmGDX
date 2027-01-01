extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): the plot a player joined takes the seat, and somebody brings the new ruler's thanks. The Old Empire,
## the first world where at least four are sworn and none of them is found out in two weeks (WarWorlds.plotted_well; seed 528, found on 25 December 2026: six sworn, and the blow is all but sure; most have no plot
## against a newcomer's ruler at all). From New Journey, by keys, without the plots page (test_plot_join's steps). The blow has a chance, not a promise: if it
## fails he takes up his save by the stone again (F9) and has them wait an hour longer, up to TRIES times: another hour, another throw.
## Run: godot --headless --path game --script res://tests/plot/test_plot_won.gd


const TRIES := 4


func _run() -> void:
	print("== a plot that takes the seat ==")
	await _journey(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else WW.town_where("", "sandbox", WW.plotted_well, 528))
	_ok("END", "the seat was taken", _way_it_went == "won", _way_it_went)
	print("plot_won: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _night(ruler: int) -> Dictionary:
	var now := await super(ruler)
	if int(now.get("ruler", 0)) != ruler and int(now.get("realm", 0)) != 0:
		return now
	for k in TRIES:
		print("     the blow failed: F9, back to the stone, and %d h later" % k)
		await _close_cards()
		await _press(&"quick_load")
		await _frames(30)
		for _h in k:
			await _flagon("wait_hour")
			await _step_out()
		var r := await _speak("meet")
		_ok("MEET", "after F9 they stand by the stone again", bool(r.ok), String(r.detail))
		await _click("tonight")
		for _i in 7:
			if String(_t().stage) != "strike":
				break
			await _flagon("wait_hour")
			await _step_out()
		now = _plot()
		if int(now.get("ruler", 0)) != ruler and int(now.get("realm", 0)) != 0:
			break
	return now
