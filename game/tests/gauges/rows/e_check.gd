extends SceneTree
## Loads every row driver of grader E and says which do not parse.


func _initialize() -> void:
	for f: String in DirAccess.get_files_at("res://tests/gauges/rows"):
		if f.begins_with("e_") and f.ends_with(".gd") and f != "e_check.gd":
			var s: Variant = load("res://tests/gauges/rows/" + f)
			print("CHECK %s %s" % [f, s is GDScript and (s as GDScript).can_instantiate()])
	quit(0)
