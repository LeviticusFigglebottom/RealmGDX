extends "res://rig/tests/table_gear_on_back.gd"
## Does GB6 see a shaft in his legs: the halberd and the spear at a run as they hung before, 12 degrees from upright. GB6 must be red.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_deep_plant.gd


func _initialize() -> void:
	ArmsWorn.slant_long = 0.2126
	_only = PackedStringArray(["halberd", "spear_heater"])
	_states = PackedStringArray(["run", "sprint"])
	_run.call_deferred()
