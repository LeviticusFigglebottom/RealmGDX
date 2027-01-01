extends "res://rig/tests/test_gear_on_back.gd"
## Spear, halberd and long axe on his back, by how aslant they hang: numbers for a decision, no verdict (every line is a FAIL line).
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_long_arms.gd

var _by := 0.0


func _initialize() -> void:
	_go.call_deferred()


func _ok(_id: String, _ok_: bool, _what: String) -> void:
	_n += 1


func _deep(who: String, st: String, k: String, w: Dictionary) -> void:
	if "back" in k:
		print("  [FAIL] LONG %.2f %s %s %s :: nearest %.1f, its middle %.1f (tick %d), from his back %.1f, in him %.1f (tick %d)" % [_by, who, st, k, w.gap * 100.0, w.mid * 100.0, w.mid_at, w.off * 100.0, -w.deep * 100.0, w.deep_at])


func _end() -> void:
	pass


func _go() -> void:
	ROWS = {"spear": {arch = "ash_spear"}, "spear_heater": ROWS["spear_heater"], "halberd": ROWS["halberd"], "dane": ROWS["dane"]}
	_states = PackedStringArray(["stand", "walk", "run", "sprint", "back", "swim", "gallop"])
	for by: float in [0.22, 0.4, 0.55, 0.7]:
		ArmsWorn.slant_long = by
		_by = by
		for who: String in ROWS:
			_only = PackedStringArray([who])
			await _run()
	quit(1)
