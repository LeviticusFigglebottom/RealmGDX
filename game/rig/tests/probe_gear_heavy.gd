extends "res://rig/tests/test_gear_on_back.gd"
## A heavy, tall man with sword and heater shield, in every state: numbers, every line is a FAIL line.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_gear_heavy.gd


func _initialize() -> void:
	ROWS = {
		"heavy": {body = "masc", build = "heavy", height = "tall", skin = "umber", hair = "wild", beard = "short", dress = "man_at_arms", arch = "arming_sword", shield = "heater_shield"},
		"heavy_gambeson": {body = "masc", build = "heavy", height = "tall", skin = "umber", hair = "wild", beard = "short", dress = "man_at_arms", arch = "arming_sword", shield = "heater_shield", worn = ["gambeson"]},
		"heavy_cloak": {body = "masc", build = "heavy", height = "tall", skin = "umber", hair = "wild", beard = "short", dress = "man_at_arms", arch = "arming_sword", shield = "heater_shield", worn = ["cloak"]},
	}
	_table = true
	_only = PackedStringArray(ROWS.keys())
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_n += 1
	print("  [FAIL] HEAVY %s %s :: %s" % [id, "ok" if ok else "RED", what])
