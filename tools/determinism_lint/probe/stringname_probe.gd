extends SceneTree
## Does Godot order StringNames by text? Standalone (no game project, no extensions):
##   godot --headless --path tools/determinism_lint/probe --script stringname_probe.gd [-- rev]
## Makes the same names in forward or reverse order and prints how sort(), sort_custom(a < b), bsearch and
## hash() treat them. Measured on 4.8-beta5: sort follows the order the names were made, not their text.


func _init() -> void:
	call_deferred("quit")
	var base := ["pine", "ash", "oak", "birch", "elm", "yew", "alder", "rowan"]
	if OS.get_cmdline_user_args().has("rev"):
		base.reverse()
	var made: Array[StringName] = []
	for n: String in base:
		made.append(StringName("tree_" + n))
	var text: Array[String] = []
	for x in made:
		text.append(String(x))
	text.sort()
	var a := made.duplicate()
	a.sort()
	var c := made.duplicate()
	c.sort_custom(func(p: StringName, q: StringName) -> bool: return p < q)
	var t := made.duplicate()
	t.sort_custom(func(p: StringName, q: StringName) -> bool: return String(p) < String(q))
	var lt_bad := 0
	for i in made.size():
		for j in made.size():
			if i != j and (made[i] < made[j]) != (String(made[i]) < String(made[j])):
				lt_bad += 1
	print("version          ", Engine.get_version_info().string)
	print("made in order    ", made)
	print("sort()           ", a, "  text order: ", _s(a) == text)
	print("sort_custom(a<b) ", c, "  text order: ", _s(c) == text)
	print("sort_custom(Str) ", t, "  text order: ", _s(t) == text)
	print("a < b disagrees with text on %d of %d ordered pairs" % [lt_bad, made.size() * (made.size() - 1)])
	print("bsearch(tree_oak) in sort() result: %d (text position %d)" % [a.bsearch(&"tree_oak"), text.find("tree_oak")])
	print("hash(&\"tree_oak\") ", hash(&"tree_oak"), " == hash(\"tree_oak\"): ", hash(&"tree_oak") == hash("tree_oak"))


func _s(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for x in arr:
		out.append(String(x))
	return out
