extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new player on foot against vrykolakas (by day at the grave, with steel).
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_f.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:vrykolakas"])
	_enc = _encs[0]
	_policies.assign(["new+grave", "new+grave@a", "new+grave@b", "new+grave@c"])
	_tunes = {
		"a": {"strength": {"hp": 230.0, "damage": 32.0}, "light": {"rage_s": 1.2}},
		"b": {"strength": {"hp": 260.0, "damage": 32.0, "poise": 110.0}, "light": {"rage_s": 1.2}},
		"c": {"strength": {"hp": 230.0, "damage": 38.0, "poise": 110.0}, "light": {"rage_s": 2.5}},
	}
	_runs = 30
	_timeout_s = 100.0
	_main.call_deferred()
