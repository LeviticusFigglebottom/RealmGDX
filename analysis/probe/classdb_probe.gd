extends SceneTree
func _init() -> void:
	var out := {}
	for c in ["VoxelVolume", "VoxelConditions", "VoxelLiquid", "MatterSim", "WebView", "UltralightView", "UlView"]:
		if not ClassDB.class_exists(c):
			out[c] = "MISSING"; continue
		var d := {"parent": ClassDB.get_parent_class(c), "methods": [], "props": [], "consts": ClassDB.class_get_integer_constant_list(c, true), "signals": []}
		for m in ClassDB.class_get_method_list(c, true):
			var args := []
			for a in m.args: args.append("%s:%s" % [a.name, type_string(a.type) if a.class_name == "" else a.class_name])
			d.methods.append("%s(%s) -> %s%s defaults=%s" % [m.name, ", ".join(args), type_string(m.return.type), (" " + m.return.class_name) if m.return.class_name != "" else "", str(m.default_args)])
		for p in ClassDB.class_get_property_list(c, true): d.props.append("%s:%s" % [p.name, type_string(p.type)])
		for s in ClassDB.class_get_signal_list(c, true): d.signals.append(s.name)
		out[c] = d
	var all := []
	for c in ClassDB.get_class_list():
		if c.begins_with("Voxel") or c.contains("Web") or c.contains("Matter") or c.contains("Ul"): all.append(c)
	out["_matching_classes"] = all
	var f := FileAccess.open("res://classdb.json", FileAccess.WRITE); f.store_string(JSON.stringify(out, "  ")); f.close()
	quit()
