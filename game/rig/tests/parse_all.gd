extends SceneTree
## Loads every script in the player/combat/rig/commands folders and reports compile errors (exit = count).

func _initialize() -> void:
	var bad := 0
	for dir: String in ["res://core/commands", "res://combat", "res://rig", "res://actors/player"]:
		for f in _scripts(dir):
			var s := load(f) as GDScript
			if s == null or not s.can_instantiate():
				print("BAD ", f)
				bad += 1
	print("PARSE bad=%d" % bad)
	quit(bad)


func _scripts(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_scripts(dir.path_join(sub)))
	return out
