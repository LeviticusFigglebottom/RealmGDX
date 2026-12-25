extends "res://tests/world/test_valley_load_stress.gd"
## The long valley load stress (full profile): 10 valley loads, 3 whole craft jobs, 100 hammer rounds, 3000 race
## rounds (about 12 minutes on 4 Linux cores). Before the fix a run this long crashed every time
## (docs/slice/valley-crash/README.md); the command-line and environment overrides of the short test still apply.
##   godot --headless --path game --script res://tests/world/test_valley_load_stress_long.gd


func _defaults() -> Dictionary:
	return {"loads": 10, "craft": 3, "hammer": 100, "race": 3000}
