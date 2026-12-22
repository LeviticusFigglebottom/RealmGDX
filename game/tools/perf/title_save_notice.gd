extends SceneTree
## The title and its load list when the newest save is damaged (a window: pictures into out=<dir>):
##   godot --path game --script res://tools/perf/title_save_notice.gd -- out=<dir>
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://title_notice"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var saves := out.path_join("saves")
	DirAccess.make_dir_recursive_absolute(saves)
	root.size = Vector2i(1920, 1080)
	var gs := GameSession.new()
	gs.world_id = "notice"
	gs.slots.join(1, 0, 0)
	var am := AutosaveManager.new(null, saves, true)
	var last := ""
	for n in 3:
		last = String(am.save_quicksave(gs, "Halungard", {"force": true}).get("path", ""))
	FileAccess.open(last, FileAccess.WRITE).close()
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	if launcher.get("saves_root") != null:
		launcher.set("saves_root", saves)
	root.add_child(launcher)
	for _i in 150:
		await process_frame
	var menu: Node = root.find_children("*", "MainMenu", true, false).front()
	menu.set("saves_root", saves)
	menu.call("refresh_save_discovery")
	for _i in 60:
		await process_frame
	print("NOTICE \"%s\"" % menu.get("save_notice"))
	root.get_texture().get_image().save_png(out.path_join("title.png"))
	(menu.get("_load_btn") as Button).pressed.emit()
	for _i in 90:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("load.png"))
	quit()
