extends SceneTree
## The player's cache of houses (user://cache/craft_*) is thrown away when a script that makes them changes, and only then:
##   C1 every script of the world that a builder reaches, by path or class name, is named in craft_sources.gd (planted: one left out);
##   C2 a changed builder is another key, each one of them; its old text gives the old key again;
##   C3 what makes no house is not in it: no test, no tool, no pager, no cave.
## godot --headless --path game --script res://world/region/tests/test_craft_sources.gd

const Sources := preload("res://world/grammar/craft_sources.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const W := "res://world/"

var fails := 0
var classes := {}                     # class name -> script path
var _path_re := RegEx.create_from_string("res://[\\w/.]+\\.gd")
var _name_re := RegEx.create_from_string("\\b[A-Z]\\w+\\b")
var _text_re := RegEx.create_from_string("\"[^\"\\n]*\"")
var _note_re := RegEx.create_from_string("#[^\\n]*")


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The world's scripts a script names.
func _names(path: String) -> Array[String]:
	var src := _note_re.sub(FileAccess.get_file_as_string(path), "", true)
	var out: Array[String] = []
	for m: RegExMatch in _path_re.search_all(src):
		if m.get_string().begins_with(W) and FileAccess.file_exists(m.get_string()):
			out.append(m.get_string())
	for m: RegExMatch in _name_re.search_all(_text_re.sub(src, "", true)):
		var p := String(classes.get(m.get_string(), ""))
		if p.begins_with(W) and p != path:
			out.append(p)
	return out


## The scripts reached from the builders that `files` does not name: "script < who names it".
func _left_out(files: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var todo: Array[String] = []
	for r: String in Sources.ROOTS:
		todo.append(W + r)
		seen[W + r] = "a builder"
	while not todo.is_empty():
		var f: String = todo.pop_back()
		if f not in files:
			out.append("%s < %s" % [f.trim_prefix(W), String(seen[f]).get_file()])
		for d: String in _names(f):
			if not seen.has(d) and not Sources.NOT_BUILDERS.has(d.trim_prefix(W)):
				seen[d] = f
				todo.append(d)
	return out


func _run() -> void:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		classes[String(c["class"])] = String(c["path"])
	var files := Sources.paths()
	var out := _left_out(files)
	_ok(classes.size() > 100 and out.is_empty(), "C1 every script a builder reaches is in the key (%d scripts) %s" % [files.size(), out.slice(0, 5)])
	var fewer := files.duplicate()
	fewer.erase(W + "masonry.gd")
	_ok(_left_out(fewer).size() == 1, "C1 planted: one left out is told: %s" % [_left_out(fewer)])

	var key := Job._sources_hash()
	var same: Array[String] = []
	for f: String in files:
		if Job._sources_hash({f: FileAccess.get_file_as_string(f) + "\n# changed"}) == key:
			same.append(f)
	_ok(key != "" and same.is_empty(), "C2 a change to any of them is another key %s" % [same])
	var m := W + "masonry.gd"
	_ok(Job._sources_hash({m: FileAccess.get_file_as_string(m)}) == key, "C2 and the same text the same key")

	var odd := files.filter(func(f: String) -> bool:
		return f.contains("/tests/") or f.contains("/tools/") or f.contains("/dungeons/") or f.ends_with("region_pager.gd"))
	_ok(odd.is_empty(), "C3 no test, tool, cave or pager in it %s" % [odd])
	print("CRAFT SOURCES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
