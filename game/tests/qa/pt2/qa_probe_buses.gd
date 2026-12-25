extends SceneTree
## QA audit 3: the crash of the chaos-maker (signal 11 on the sound thread, godot+4462bd1). The same call the game
## makes when a scene, a dungeon or the soundscape sets its mixer up (SoundBank.ensure_buses), over and over for 40 s
## while the sound thread mixes. Prints how many calls it lived through. A stress, not play: it shows the cause.
##   godot --headless --path game --script res://tests/qa2/qa_probe_buses.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bank := SoundBank.new()
	var t0 := Time.get_ticks_msec()
	var n := 0
	var said := 0
	while Time.get_ticks_msec() - t0 < 40000:
		for _i in 2000:
			bank.ensure_buses()
			n += 1
		if Time.get_ticks_msec() - t0 > said * 5000:
			print("[buses] %d calls, %d s" % [n, said * 5])
			said += 1
		await process_frame
	print("[buses] LIVED through %d calls in 40 s" % n)
	bank.free()
	quit(0)
