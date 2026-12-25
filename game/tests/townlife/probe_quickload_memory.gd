extends SceneTree
## Probe (not a test): what a quick load leaves behind with the country on: static memory, nodes, orphans, RSS after each of
## three loads.   godot --headless --path game --script res://tests/townlife/probe_quickload_memory.gd [-- preset=shattered_provinces]
const TD := preload("res://tests/townlife/town_drive.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _say(what: String) -> void:
	var rss := 0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS"):
			rss = int(l.replace("VmRSS:", "").replace("kB", "").strip_edges()) / 1024
			break
	print("MEM %s: rss %d MB, static %d MB, objects %d, nodes %d, orphans %d, resources %d" % [what, rss, int(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))])


func _run() -> void:
	var knobs := TD.COUNTRY.duplicate()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	var D: RefCounted = TD.new(self, "probe_quickload")
	await D.boot("", 5, knobs)
	await D.frames(300)
	_say("booted")
	await D.press(&"quick_save")
	await D.frames(30)
	var old: WeakRef = weakref(D.v)
	for i in 3:
		await D.press(&"quick_load")
		await D.frames(300)
		D.v = D.launcher.active_world as LivingValley
		_say("load %d (the first world %s)" % [i + 1, "is gone" if old.get_ref() == null else "is still there" if old.get_ref() != D.v else "is the same one"])
	quit()
