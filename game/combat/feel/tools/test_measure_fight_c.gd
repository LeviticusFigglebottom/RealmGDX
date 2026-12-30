extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new, a careless and a skilled player on foot against bone_coyote and satyr_band.
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_c.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:bone_coyote", "wild:satyr_band"])
	_enc = _encs[0]
	_policies.assign(["new", "careless", "skilled"])
	_runs = 6
	_timeout_s = 100.0
	_main.call_deferred()
