extends "res://tests/war/test_enlist_journey.gd"
## The SERVE journey in another realm (docs/cloud/u/PRESETS.md): "A Land at War", then the card of Frontier Colonies. The
## country has colonies for realms and few of them; its history runs on until one lies before another's town (WarStart), and the
## newcomer begins where that host takes men.


func _only() -> String:
	return "serve"


func _preset() -> String:
	return "frontier_colonies"


func _war_seed() -> int:
	return 1
