extends SceneTree
## Our own native classes with their methods' types, in the form of extension_api.json's "classes", for op_lint.py:
##   godot --headless --path game --script <repo>/tools/op_lint/dump_extensions.gd -- out=<repo>/tools/op_lint/extension_classes.json
func _initialize() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var classes: Array = []
	var names := Array(ClassDB.get_class_list())
	names.sort()
	for n: String in names:
		if ClassDB.class_get_api_type(n) != ClassDB.API_EXTENSION:
			continue
		var methods: Array = []
		for m: Dictionary in ClassDB.class_get_method_list(n, true):
			var r: Dictionary = m["return"]
			var t := type_string(int(r["type"]))
			if int(r["type"]) == TYPE_NIL:
				t = "Variant" if int(r["usage"]) & PROPERTY_USAGE_NIL_IS_VARIANT else "void"
			elif int(r["type"]) == TYPE_OBJECT:
				t = String(r["class_name"]) if String(r["class_name"]) != "" else "Object"
			elif int(r["type"]) == TYPE_INT and String(r["class_name"]) != "":
				t = "int"
			var args: Array = []                              # for tools/signal_fit
			var asked := (m["args"] as Array).size() - (m["default_args"] as Array).size()
			for g: Dictionary in m["args"]:
				var gt := String(g["class_name"]) if int(g["type"]) == TYPE_OBJECT and String(g["class_name"]) != "" else type_string(int(g["type"]))
				var row := {"name": g["name"], "type": "Variant" if int(g["type"]) == TYPE_NIL else gt}
				if args.size() >= asked:
					row["default_value"] = ""
				args.append(row)
			methods.append({"name": m["name"], "return_value": {"type": t}, "arguments": args})
		var props: Array = []
		for p: Dictionary in ClassDB.class_get_property_list(n, true):
			if int(p["usage"]) & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) == 0:
				props.append({"name": p["name"], "type": String(p["class_name"]) if int(p["type"]) == TYPE_OBJECT else type_string(int(p["type"]))})
		var constants: Array = []
		for c: String in ClassDB.class_get_integer_constant_list(n, true):
			constants.append({"name": c})
		classes.append({"name": n, "inherits": ClassDB.get_parent_class(n), "methods": methods, "properties": props, "constants": constants})
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"classes": classes}, " ") + "\n")
	f.close()
	print("EXT %d classes" % classes.size())
	quit()
