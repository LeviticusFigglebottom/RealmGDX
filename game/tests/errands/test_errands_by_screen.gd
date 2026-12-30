extends "res://tests/errands/screen_errand.gd"
## S32, for the list: one errand from New Journey to its end by somebody who follows the screen alone, the town's own work (the board,
## a stall that has the good, the board again). screen_errand.gd plays every other kind: kind=giver:odile_vane, kind=plea, kind=story ...
##   godot --headless --path game --script res://tests/errands/test_errands_by_screen.gd [-- planted]      (five minutes; exit 0: it ended)
##   PLANTED: -- planted  the line, the marks and the counters as they were: he goes from stall to stall until its days are over


func _begin_with() -> void:
	opt.merge({"kind": "town", "seed": "11", "preset": "dark_age", "max_min": "7"}, true)
