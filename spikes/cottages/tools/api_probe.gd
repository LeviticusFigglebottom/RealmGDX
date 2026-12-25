extends SceneTree

func _initialize() -> void:
	for m: Dictionary in ClassDB.class_get_method_list(&"VoxelVolume", true):
		var args := []
		for a: Dictionary in m.args:
			args.append("%s:%s" % [a.name, type_string(a.type)])
		print("%s(%s)%s" % [m.name, ", ".join(args), " static" if m.flags & METHOD_FLAG_STATIC else ""])
	quit()
