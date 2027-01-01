extends "res://tests/prod_quest/test_own_life_unasked.gd"
## The same for a beggar of the town (what is asked: test_own_life_unasked).
##   godot --headless --path game --script res://tests/prod_quest/test_own_life_beggar.gd


func _part() -> void:
	station = "beggar"
	await super()
