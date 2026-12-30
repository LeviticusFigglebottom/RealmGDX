extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new, a careless and a skilled player on foot against harpy_flock and dust_devil.
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_a.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:harpy_flock", "wild:dust_devil"])
	_enc = _encs[0]
	_policies.assign(["new", "careless", "skilled"])
	_runs = 6
	_timeout_s = 100.0
	_main.call_deferred()
