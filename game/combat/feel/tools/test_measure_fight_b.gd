extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new, a careless and a skilled player on foot against giant_scorpion and charcoal_outlaws.
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_b.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:giant_scorpion", "wild:charcoal_outlaws"])
	_enc = _encs[0]
	_policies.assign(["new", "careless", "skilled"])
	_runs = 6
	_timeout_s = 100.0
	_main.call_deferred()
