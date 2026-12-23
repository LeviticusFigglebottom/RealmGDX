extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): the plot a player joined takes the seat, and somebody brings the new ruler's thanks. The Old Empire,
## seed 110: a realm of one town whose ruler nobody would stand up for. From New Journey, by keys, without the plots page (test_plot_join's
## steps, joining at the first word).
## Run: godot --headless --path game --script res://tests/plot/test_plot_won.gd


func _run() -> void:
	print("== a plot that takes the seat ==")
	_takes_time = false
	await _journey(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 110)
	_ok("END", "the seat was taken", _way_it_went == "won", _way_it_went)
	print("plot_won: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
