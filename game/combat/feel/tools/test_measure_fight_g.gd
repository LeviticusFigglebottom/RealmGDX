extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a measure and no test: a new player on foot against vrykolakas with one set of strengths: he knows nothing, has a light, has found the grave.
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_measure_fight_g.gd


func _initialize() -> void:
	_encs = PackedStringArray(["wild:vrykolakas"])
	_enc = _encs[0]
	_policies.assign(["new@v", "new+torch@v", "new+grave@v"])
	_tunes = {"v": {"strength": {"hp": 300.0, "damage": 38.0, "poise": 120.0}, "light": {"rage_s": 0.0, "nerve_s": 9.0}}}
	_runs = 30
	_timeout_s = 100.0
	_main.call_deferred()
