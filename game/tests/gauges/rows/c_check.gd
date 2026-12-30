extends SceneTree
## Loads grader C's drivers and says which do not parse.


func _initialize() -> void:
	for f: String in ["c_base", "c_bout", "c_magic", "c_water", "c_delve"]:
		var s: Variant = load("res://tests/gauges/rows/%s.gd" % f)
		print("CHECK %s %s" % [f, s is GDScript and (s as GDScript).can_instantiate()])
	quit(0)
