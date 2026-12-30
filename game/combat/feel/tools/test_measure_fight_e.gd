extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new player on foot against vrykolakas (new+torch).
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_e.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:vrykolakas"])
	_enc = _encs[0]
	_policies.assign(["new+torch"])
	_runs = 8
	_timeout_s = 100.0
	_main.call_deferred()
