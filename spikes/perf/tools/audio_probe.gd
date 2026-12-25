extends SceneTree
## Audio check without listening: loads the dungeon muted, visits views, and prints which music and
## ambience beds are playing and how many positioned loops are live at each.
## Run: godot --path game --script res://tools/audio_probe.gd -- view1 view2 ...

func _initialize() -> void:
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	var scene: Node = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	root.add_child(scene)
	while not scene.has_node("Audio") or not scene.is_node_ready():
		await process_frame
	var audio: Node = scene.get_node("Audio")
	for v in OS.get_cmdline_user_args():
		scene.set_view(StringName(v))
		await create_timer(4.0).timeout
		var beds: Array = []
		for p: AudioStreamPlayer in audio._beds.values():
			if p.playing and p.get_meta(&"want") > 0.0:
				beds.append("%s %.0fdB" % [p.get_meta(&"name"), p.volume_db])
		var live := 0
		for l: Dictionary in audio._loops:
			if not (l.player as AudioStreamPlayer3D).stream_paused:
				live += 1
		print("PROBE %s: %s | loops live %d of %d | sounds %d" % [v, ", ".join(beds), live, audio._loops.size(), audio._streams.size()])
	quit()
