extends SceneTree
## Scratch: the title screen built three times with the drawing on. RACE lines tell of two workers at one volume's cover.
func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()
func _run() -> void:
	for i in 3:
		var m: Node = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
		root.add_child(m)
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 20000:
			await process_frame
		print("SEQ title ", i, " backdrop ", m.find_children("*", "TitleBackdrop", true, false).size())
		m.queue_free()
		for _k in 5:
			await process_frame
	print("SEQ done")
	quit(0)
