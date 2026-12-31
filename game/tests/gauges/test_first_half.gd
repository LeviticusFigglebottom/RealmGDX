extends "res://tests/gauges/first_half_bot.gd"
## Hollowbone's first half for a newcomer, ten seeds (what is played and printed: first_half_bot.gd). Red when more than
## MOST of ten fall (the first dungeon of a newcomer), or when a try ends neither down there nor in a fall, for then the count says nothing.
## Must be run with --fixed-fps 60 (else ten tries take an hour):
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/test_first_half.gd


const MOST := 3


func _done(ends: Dictionary, n: int) -> void:
	var told := int(ends.get("down there", 0)) + int(ends.get("fallen", 0))
	var fell := int(ends.get("fallen", 0))
	var good := told == n and n > 0 and fell <= MOST
	print("TEST first_half %s (%d of %d told, %d fell)" % ["PASS" if good else "FAIL", told, n, fell])
	quit(0 if good else 1)
