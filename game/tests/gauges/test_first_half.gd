extends "res://tests/gauges/first_half_bot.gd"
## Hollowbone's first half for a newcomer, ten seeds (what is played and printed: first_half_bot.gd). A MEASURE: it is red only when a try
## neither ends down there nor in a fall, for then the bot was lost and its count says nothing. How many fell of ten is for a person to read.
## Must be run with --fixed-fps 60 (else ten tries take an hour):
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/test_first_half.gd


func _done(ends: Dictionary, n: int) -> void:
	var told := int(ends.get("down there", 0)) + int(ends.get("fallen", 0))
	print("TEST first_half %s (%d of %d told, %d fell)" % ["PASS" if told == n and n > 0 else "FAIL", told, n, int(ends.get("fallen", 0))])
	quit(0 if told == n and n > 0 else 1)
