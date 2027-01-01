extends SceneTree
## Not a test: a tool that closes a world the moment it is ready, as ROOMS did on 1 January (8 of 8 dead in a window, Windows; 4 of 4 clean
## headless). `-- wait=<frames>` between ready and the close, `how=finish|quit` (the launcher freed first, or the window simply shut).
##   godot --path game --script res://tests/crash/close_at_ready.gd -- wait=0 how=finish

const LJ := preload("res://tests/life/life_journey.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var wait := 0
	var how := "finish"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("wait="):
			wait = int(a.get_slice("=", 1))
		if a.begins_with("how="):
			how = a.get_slice("=", 1)
	var j: Dictionary = await LJ.begin(self, "close_at_ready")
	print("READY ok %s after %.1f s" % [j.ok, Time.get_ticks_msec() / 1000.0])
	for _i in wait:
		await process_frame
	if how == "finish":
		await LJ.finish(self, j)
		print("FREED")
	quit(0)
	print("QUIT ASKED")
