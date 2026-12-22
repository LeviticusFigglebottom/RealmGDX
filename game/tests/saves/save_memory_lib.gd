extends RefCounted
## What a save leaves in memory: New Journey by the title's buttons, then saves of every kind, measured after each.
## Shared by test_save_memory.gd and the longer probe_save_memory.gd. Not a test: preload it.

const KINDS: Array[String] = ["interval", "rest", "quick", "quickload"]

var tree: SceneTree
var launcher: RealmLauncher = null
var v: LivingValley = null


func _init(p_tree: SceneTree) -> void:
	tree = p_tree


func frames(n: int) -> void:
	for _i in n:
		await tree.process_frame


func boot(dir: String, seed_val: int, behind: bool, experience := "") -> bool:
	for sub: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(dir.path_join(sub))
	launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = dir.path_join("saves")
	launcher.prefs_dir = dir.path_join("prefs")
	launcher.slot = 0
	tree.root.add_child(launcher)
	await frames(6)
	var menu: Node = launcher.get(&"menu_node")
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await frames(10)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_val
	await frames(2)
	if experience != "":
		(menu.find_child("Experience_" + experience, true, false) as Button).pressed.emit()
		await frames(4)
		(menu.find_child("SeedSpin", true, false) as SpinBox).value = seed_val
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	var t0 := Time.get_ticks_msec()
	while not (launcher.get(&"active_world") is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await tree.process_frame
	v = launcher.get(&"active_world") as LivingValley
	if v == null:
		return false
	v.autosave_behind_play = behind
	await frames(60)
	return v.autosave_manager != null


## One save of `kind`, finished and collected before this returns: {ok, ms: time the main thread was held}.
func save_once(kind: String) -> Dictionary:
	var am := v.autosave_manager
	am.advance_clock(3600.0)                          # past the gap and past the wait for him to stand still
	var t0 := Time.get_ticks_usec()
	var res: Dictionary = {}
	match kind:
		"interval":
			res = v.request_valley_autosave(AutosaveManager.TRIGGER_TIMER, "clock", true)
		"travel":
			res = v.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "travel", true, {"force": true})
		"rest":
			res = v.action_rest_tavern()
		"quick":
			res = v.action_quick_save(true)
		"quickload":
			res = v.action_quick_save(true)
			if bool(res.get("ok", false)):
				res = v.action_quick_load(true)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var ok := bool(res.get("ok", false)) and (bool(res.get("saved", true)) or bool(res.get("started", false)))
	res = {}
	while not am.poll():
		await tree.process_frame
	await frames(8)
	return {"ok": ok, "ms": ms}


static func rss_mb() -> float:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return 0.0
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			return float(l.trim_prefix("VmRSS:").strip_edges().get_slice(" ", 0).to_int()) / 1024.0
	return 0.0


static func static_mb() -> float:
	return OS.get_static_memory_usage() / 1048576.0


static func line(what: String) -> String:
	return "%-28s static %7.1f  rss %7.1f  video %6.1f  objects %d  nodes %d  resources %d" % [what, static_mb(), rss_mb(),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))]
