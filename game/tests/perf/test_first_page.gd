extends SceneTree
## The program's first page: it is seen and moves while the game behind it is read, and then the launcher stands in its place.
##   F1  the page names no class of the game and reads in no script of it (one name would bring in all of them before the first picture)
##   F2  while the launcher is read the page goes on: no silence of the five seconds after which Windows calls a window dead,
##       and the longest silence is a small part of the whole reading
##   F3  then the launcher is the tree's scene, its menu stands in it, and the page is gone
##   F4  a mod that is turned on is in force behind it as before (the mods' folder by REALM_MODS_DIR)
##   F5  Escape, Enter and the pad's buttons pressed on the page do nothing to it, and the menu stands at its title
##   F6  the window closed while the page reads: the program is gone at once and without a fall (a second program, told `close_me`)
##   F7  the program told to end while the page reads (quit, a limit of frames): it ends by itself with 0, once the reading is done
##   F8  the ways a player has to leave keep nobody waiting: from the window's cross on the page, and from the menu's Quit behind it,
##       to the program's end at most five seconds
##   F9  a data folder with another build's stamp, or none: the page says so and reads nothing; with the same stamp it goes on
## plant=anystamp: the page does not compare (F9 red).
## plant=slow: the cross waits for the reading too (F8 red). plant=quit: that second program goes the engine's own way out before the page can wait (F6 red: it falls).
## plant=plain: read in the plain way, as the program's first scene was (F2 red).
## godot --headless --path game --script res://tests/perf/test_first_page.gd -- --saves-root=<dir> --prefs-dir=<dir> [only=F2: without the other programs]

const PAGE := "res://scenes/first_page.tscn"
const SCRIPT := "res://scenes/first_page.gd"
var _red := 0


func _initialize() -> void:
	_run.call_deferred()


func _say(id: String, ok: bool, what: String) -> void:
	_red += 0 if ok else 1
	print("%s %s: %s" % ["ok  " if ok else "FAIL", id, what])


## How long the second program lived after it was asked to end.
func _after_asked(out: Array) -> int:
	for l: String in "".join(out).split("\n"):
		if l.begins_with("ASKED "):
			return int(Time.get_unix_time_from_system() * 1000.0) - l.get_slice(" ", 1).to_int()
	return -1


func _ask() -> void:
	print("ASKED %d" % int(Time.get_unix_time_from_system() * 1000.0))


## The second program of F6: the page reads, and its window is closed.
func _close_me() -> void:
	var page := (load(PAGE) as PackedScene).instantiate()
	root.add_child(page)
	if "by_menu" in OS.get_cmdline_user_args():
		while current_scene == null:
			await process_frame
		for i in 10:
			await process_frame
		_ask()
		(current_scene.get(&"menu_node") as Node).emit_signal(&"quit_requested")
		return
	await create_timer(2.5).timeout
	if current_scene != null:
		quit(7)                                      # the reading was over already: nothing was asked
		return
	if "plant=quit" in OS.get_cmdline_user_args():
		page.set(&"_stands", 1)                       # it believes its reading done, and waits for nothing
		quit(0)
	elif "by_quit" in OS.get_cmdline_user_args() or "plant=slow" in OS.get_cmdline_user_args():
		_ask()
		quit(0)
	else:
		_ask()
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func _stamps() -> void:
	var dir := ProjectSettings.globalize_path("user://first_page_stamps")
	DirAccess.make_dir_recursive_absolute(dir.path_join("data"))
	var got := []
	for both: Array in [["one", "two"], ["one", ""], ["one", "one"], ["", "two"]]:
		for i in 2:
			var at := dir.path_join(["data_stamp.txt", "data/data_stamp.txt"][i])
			DirAccess.remove_absolute(at)
			if both[i] != "":
				var f := FileAccess.open(at, FileAccess.WRITE)
				f.store_string(both[i])
				f.close()
		var p: Node = (load(SCRIPT) as GDScript).new()
		p.set(&"pack_stamp", dir.path_join("data_stamp.txt"))
		p.set(&"data_dir", dir.path_join("data"))
		got.append(not bool(p.call(&"_data_fits")) and not "plant=anystamp" in OS.get_cmdline_user_args())
		p.free()
	_say("F9", got == [true, true, false, false], "another stamp, none, the same, a game without one: refused %s" % [got])


## F6, F7, F8: programs of their own.
func _programs() -> void:
	var t0 := Time.get_ticks_msec()
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/perf/test_first_page.gd", "--", "close_me"]
	for p: String in ["plant=quit", "plant=slow"]:
		if p in OS.get_cmdline_user_args():
			args.append(p)
	var heard := []
	var ended := OS.execute(OS.get_executable_path(), args, heard)
	var cross_ms := _after_asked(heard)
	_say("F6", ended in [0, 9, 137], "closed while it reads: exit code %d after %d ms" % [ended, Time.get_ticks_msec() - t0])      # (9, 137: Linux's word for a program ended at once)

	t0 = Time.get_ticks_msec()
	heard = []
	ended = OS.execute(OS.get_executable_path(), args + ["by_quit"], heard, true)
	_say("F7", ended == 0, "told to end while it reads: exit code %d after %d ms%s" % [ended, Time.get_ticks_msec() - t0, "" if ended == 0 else "; its last words: " + "".join(heard).right(1500)])
	heard = []
	ended = OS.execute(OS.get_executable_path(), args + ["by_menu"], heard)
	var menu_ms := _after_asked(heard)
	_say("F8", ended == 0 and cross_ms >= 0 and cross_ms < 5000 and menu_ms >= 0 and menu_ms < 5000, "gone %d ms after the cross, %d ms after the menu's Quit (exit code %d)" % [cross_ms, menu_ms, ended])


func _run() -> void:
	if "close_me" in OS.get_cmdline_user_args():
		_close_me()
		return
	if not "only=F2" in OS.get_cmdline_user_args():
		_programs()

	var named: Array[String] = []
	var code := ""
	for l: String in FileAccess.get_file_as_string(SCRIPT).split("\n"):
		code += l.get_slice("#", 0) + "\n"
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if RegEx.create_from_string("\\b%s\\b" % c["class"]).search(code) != null:
			named.append(String(c["class"]))
	var needs := Array(ResourceLoader.get_dependencies(PAGE)).filter(func(d: String) -> bool: return not d.contains(SCRIPT))
	_say("F1", named.is_empty() and needs.is_empty() and not code.contains("preload("), "classes named %s, other files needed %s" % [named, needs])

	var mods := ProjectSettings.globalize_path("user://first_page_mods")
	_copy(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples/example_pack").simplify_path(), mods.path_join("example_pack"))
	var f := FileAccess.open(mods.path_join("enabled.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": ["example_pack"]}))
	f.close()
	OS.set_environment("REALM_MODS_DIR", mods)

	root.size = Vector2i(1600, 900)                  # a headless window has no size, and an event is turned by its size

	_stamps()
	var page := (load(PAGE) as PackedScene).instantiate()
	root.add_child(page)
	if "plant=plain" in OS.get_cmdline_user_args():
		page.set_process(false)
		_plain.call_deferred(page)
	var began := Time.get_ticks_msec()
	var last := began
	var longest := 0
	var silent := ""
	var frames := 0
	while current_scene == null and Time.get_ticks_msec() - began < 240000:
		await process_frame
		var now := Time.get_ticks_msec()
		if frames % 40 == 20:
			_press_all(frames % 80 == 20)
		frames += 1 if current_scene == null else 0
		if now - last > longest:
			longest = now - last
			silent = "from %d ms on, %s" % [last - began, "while it reads" if current_scene == null else "as the launcher is put in"]
		last = now
	var whole := last - began
	print("     read in %d ms, %d pictures of the page meanwhile, the longest silence %d ms (%s)" % [whole, frames, longest, silent])
	_say("F2", longest < 5000 and longest * 4 < whole and frames > 20, "the page goes on while the game is read: %d pictures in %d ms, the longest silence %d ms (%s)" % [frames, whole, longest, silent])

	for i in 5:
		await process_frame
	var l := current_scene
	_say("F3", l != null and l.scene_file_path == "res://scenes/launcher.tscn" and l.get(&"menu_node") is Control and (l.get(&"menu_node") as Control).is_visible_in_tree()
		and not is_instance_valid(page), "the launcher %s, its menu %s, the page %s" % [l, l.get(&"menu_node") if l != null else null, "still there" if is_instance_valid(page) else "gone"])
	var packs := (load("res://core/data_packs.gd") as GDScript).call(&"pack_layers") as Array
	_say("F4", packs.size() == 1 and JSON.stringify(packs).contains("example_pack"), "%d mod in force" % packs.size())
	_say("F5", l != null and String((l.get(&"menu_node") as Node).get(&"current_screen")) == "title" and l.get(&"active_world") == null, "after the keys on the page the menu stands at its title")
	print("FIRST PAGE: %s" % ("PASS" if _red == 0 else "%d red" % _red))
	quit(1 if _red > 0 else 0)


func _press_all(down: bool) -> void:
	for k: Key in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
	for b: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		j.pressed = down
		Input.parse_input_event(j)


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for n: String in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(n), to.path_join(n))
	for d: String in DirAccess.get_directories_at(from):
		_copy(from.path_join(d), to.path_join(d))


func _plain(page: Node) -> void:
	page.call(&"_go", load("res://scenes/launcher.tscn"))
