extends SceneTree
## One list of biomes for the game and its packs, the open country (REALM_REGION) on or off (DataRoot._with_country):
##   CB1  country off: the index names the registry's biomes and none of the country's; on: those and the country's, each once
##   CB2  every biome the index names has a file that loads, and the folder's list (DataPacks.list_json) names the same ones
##   CB3  a pack that adds a biome (an index entry and its file): in both lists, country on and off, and its file loads
##   CB5  a pack's unfinished biome file is turned down with a reason (the resolver's rule for new files), never half loaded
##   CB4  a pack that changes one of the country's biomes is heard, and reading the list twice does not grow it
##   godot --headless --path game --script res://core/tests/test_country_biomes.gd

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


static func _index() -> Array:
	var d: Variant = DataRoot.load_json("biomes/_index.json")
	return ((d as Dictionary)["biomes"] as Array).map(func(e: Dictionary) -> String: return String(e["id"])) if d is Dictionary else []


static func _folder() -> Array:
	return DataPacks.list_json("biomes").filter(func(f: String) -> bool: return not f.begins_with("_")).map(func(f: String) -> String: return f.get_basename())


static func _same(a: Array, b: Array) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.sort()
	y.sort()
	return x == y


static func _twice(a: Array) -> bool:
	var seen := {}
	for e: String in a:
		if seen.has(e):
			return true
		seen[e] = true
	return false


func _pack(dir: String, files: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	files["../pack.json"] = {"format": "realm-pack/1", "id": dir.get_file(), "name": "Temp", "version": "0.1.0"}
	for rel: String in files:
		var p := dir.path_join("data").path_join(rel).simplify_path()
		DirAccess.make_dir_recursive_absolute(p.get_base_dir())
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(JSON.stringify(files[rel]))
		f.close()
	return dir


func _run() -> void:
	var was := OS.get_environment("REALM_REGION")
	var own: Array = (DataRoot.country_registry()["add"] as Array).map(func(e: Dictionary) -> String: return String(e["id"]))
	var core: Array = ((DataRoot.load_core_json("biomes/_index.json") as Dictionary)["biomes"] as Array).map(func(e: Dictionary) -> String: return String(e["id"]))
	var tmp := OS.get_user_data_dir().path_join("country_biomes_tmp")
	var glass := {"id": "glass_waste", "name": "Glass Waste", "family": "arid", "rollout": "catalogue", "overlay": false, "layer": "surface"}
	# A new biome is held to its siblings' shape, so the mod brings a whole one: a desert under another name.
	var whole: Dictionary = (DataRoot.load_core_json("biomes/badlands.json") as Dictionary).duplicate(true)
	whole["id"] = "glass_waste"
	whole["name"] = "Glass Waste"
	var thin := _pack(tmp.path_join("thin_pack"), {"biomes/_index.json": {"biomes": [glass]}, "biomes/glass_waste.json": {"id": "glass_waste", "family": "arid"}})
	var adds := _pack(tmp.path_join("glass_waste_pack"), {"biomes/_index.json": {"biomes": [glass]}, "biomes/glass_waste.json": whole})
	var bends := _pack(tmp.path_join("olive_pack"), {"world/region_biomes/olive_terraces.json": {"habitability": 0.123}})
	for on: bool in [false, true]:
		OS.set_environment("REALM_REGION", "1" if on else "0")
		var say := "country %s" % ("on" if on else "off")
		DataPacks.configure({"pack_dirs": []})
		var want := core + own if on else core
		_ok("CB1", _same(_index(), want) and own.size() == 3, "%s: %d biomes in the index" % [say, _index().size()])
		_ok("CB2", _same(_index(), _folder()) and _index().all(func(b: String) -> bool: return DataRoot.load_json("biomes/%s.json" % b) is Dictionary), "%s: the folder's list is the index's, every file loads" % say)
		DataPacks.configure({"pack_dirs": [adds]})
		var g: Variant = DataRoot.load_json("biomes/glass_waste.json")
		_ok("CB3", _same(_index(), want + ["glass_waste"]) and _same(_index(), _folder()) and g is Dictionary and String((g as Dictionary)["id"]) == "glass_waste",
			"%s, a pack adds a biome: %d in the index, %d in the folder's list, its file %s" % [say, _index().size(), _folder().size(), str(g).left(90)])
		DataPacks.configure({"pack_dirs": [thin]})
		var said: Array = (DataPacks.report()["events"] as Array).filter(func(e: Dictionary) -> bool: return String(e["action"]) == "reject" and String(e["file"]) == "biomes/glass_waste.json")
		_ok("CB5", said.size() == 1 and DataRoot.load_json("biomes/glass_waste.json") == null, "%s, a pack's unfinished biome is turned down with a reason (%s)" % [say, String((said[0] as Dictionary)["reason"]) if not said.is_empty() else ""])
		DataPacks.configure({"pack_dirs": [bends]})
		var o: Variant = DataRoot.load_json("biomes/olive_terraces.json")
		_ok("CB4", o is Dictionary and is_equal_approx(float((o as Dictionary)["habitability"]), 0.123) and String((o as Dictionary)["family"]) != "" and _index().size() == want.size() and not _twice(_index()),
			"%s, a pack changes one of the country's: heard, and the list stays %d" % [say, _index().size()])
	DataPacks.configure({"pack_dirs": []})
	OS.set_environment("REALM_REGION", was)
	print("COUNTRY BIOMES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
