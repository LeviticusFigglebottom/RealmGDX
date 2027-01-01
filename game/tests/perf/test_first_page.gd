extends SceneTree
## The program's first page: it is seen and moves while the game behind it is read, and then the launcher stands in its place.
##   F1  the page names no class of the game and reads in no script of it (one name would bring in all of them before the first picture)
##   F2  while the launcher is read the page goes on: no silence of the five seconds after which Windows calls a window dead,
##       and the longest silence is a small part of the whole reading
##   F3  then the launcher is the tree's scene, its menu stands in it, and the page is gone
## plant=plain: read in the plain way, as the program's first scene was (F2 red).
## godot --headless --path game --script res://tests/perf/test_first_page.gd -- --saves-root=<dir> --prefs-dir=<dir>

const PAGE := "res://scenes/first_page.tscn"
const SCRIPT := "res://scenes/first_page.gd"
var _red := 0


func _initialize() -> void:
	_run.call_deferred()


func _say(id: String, ok: bool, what: String) -> void:
	_red += 0 if ok else 1
	print("%s %s: %s" % ["ok  " if ok else "FAIL", id, what])


func _run() -> void:
	var named: Array[String] = []
	var code := ""
	for l: String in FileAccess.get_file_as_string(SCRIPT).split("\n"):
		code += l.get_slice("#", 0) + "\n"
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if RegEx.create_from_string("\\b%s\\b" % c["class"]).search(code) != null:
			named.append(String(c["class"]))
	var needs := Array(ResourceLoader.get_dependencies(PAGE)).filter(func(d: String) -> bool: return not d.contains(SCRIPT))
	_say("F1", named.is_empty() and needs.is_empty() and not code.contains("preload("), "classes named %s, other files needed %s" % [named, needs])

	var page := (load(PAGE) as PackedScene).instantiate()
	root.add_child(page)
	if "plant=plain" in OS.get_cmdline_user_args():
		page.set(&"_asked", true)
		_plain.call_deferred(page)
	var began := Time.get_ticks_msec()
	var last := began
	var longest := 0
	var frames := 0
	while current_scene == null and Time.get_ticks_msec() - began < 240000:
		await process_frame
		var now := Time.get_ticks_msec()
		frames += 1 if current_scene == null else 0
		longest = maxi(longest, now - last)
		last = now
	var whole := last - began
	print("     read in %d ms, %d pictures of the page meanwhile, the longest silence %d ms" % [whole, frames, longest])
	_say("F2", longest < 5000 and longest * 4 < whole and frames > 20, "the page goes on while the game is read")

	for i in 5:
		await process_frame
	var l := current_scene
	_say("F3", l != null and l.scene_file_path == "res://scenes/launcher.tscn" and l.get(&"menu_node") is Control and (l.get(&"menu_node") as Control).is_visible_in_tree()
		and not is_instance_valid(page), "the launcher %s, its menu %s, the page %s" % [l, l.get(&"menu_node") if l != null else null, "still there" if is_instance_valid(page) else "gone"])
	print("FIRST PAGE: %s" % ("PASS" if _red == 0 else "%d red" % _red))
	quit(1 if _red > 0 else 0)


func _plain(page: Node) -> void:
	page.call(&"_go", load("res://scenes/launcher.tscn"))
