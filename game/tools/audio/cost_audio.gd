extends SceneTree
## What the sound costs where it is loaded: every cue of the bank and of the lists beside it read cold on the main thread
## (as play does when a cue was not warmed), the cues that have no file and are made in the frame that wants them, the
## Vault's and the inn's own bank (DungeonAudio.setup), and the bytes each kind holds. Run alone; numbers are this machine's.
##   godot --headless --path game --script res://tools/audio/cost_audio.gd


static func bytes_of(s: AudioStream) -> int:
	if s is AudioStreamMP3:
		return (s as AudioStreamMP3).data.size()
	if s is AudioStreamWAV:
		return (s as AudioStreamWAV).data.size()
	if s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).packet_sequence != null:
		var n := 0
		for page: Array in (s as AudioStreamOggVorbis).packet_sequence.packet_data:
			for p: PackedByteArray in page:
				n += p.size()
		return n
	return 0


static func ms(t0: int) -> float:
	return (Time.get_ticks_usec() - t0) / 1000.0


func _row(name: String, a: Array[float], bytes: int) -> void:
	a.sort()
	var sum := 0.0
	for x in a:
		sum += x
	print("COST %-34s %4d sounds  %8.1f ms in all, median %.2f, worst %.2f ms, %6.2f MB" % [name, a.size(), sum, a[a.size() / 2] if not a.is_empty() else 0.0, a[-1] if not a.is_empty() else 0.0, bytes / 1048576.0])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var bank := SoundBank.new()
	root.add_child(bank)
	var t := Time.get_ticks_usec()
	bank.setup()
	print("COST SoundBank.setup (lists, players) %.1f ms" % ms(t))
	for kind: String in ["sfx", "loop", "amb", "music"]:
		var a: Array[float] = []
		var b := 0
		for cue: StringName in bank.cues_by_kind(kind):
			t = Time.get_ticks_usec()
			var i := bank.resolve_stream_info(cue)
			a.append(ms(t))
			b += bytes_of(i["stream"])
		_row("read cold, kind " + kind, a, b)
	for list: String in ["creature_sounds", "mount_sounds"]:
		var a: Array[float] = []
		var b := 0
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/%s.json" % list))
		for e: Dictionary in doc["sounds"]:
			t = Time.get_ticks_usec()
			var i := bank.resolve_stream_info(StringName(String(e["name"])))
			a.append(ms(t))
			b += bytes_of(i["stream"])
		_row("read cold, %s (never warmed)" % list, a, b)
	bank.add_manifest("res://audio/people_sounds.json")       # as WorldSound's people take it in
	# Every cue the bridge can ask for by a surface, the water or a body, that has no file.
	var made: Array[float] = []
	var mb := 0
	var names: Array[String] = []
	var ask: Array = [&"water_splash", &"water_submerge", &"water_surface", &"actor_skeleton_hurt", &"actor_skeleton_death"]
	for s: Variant in MaterialAudio.SURFACE_SFX:
		ask.append_array((MaterialAudio.SURFACE_SFX[s] as Dictionary).values())
	for cue: StringName in ask:
		if names.any(func(n: String) -> bool: return n.begins_with(String(cue) + " ")):
			continue
		t = Time.get_ticks_usec()
		var i := bank.resolve_stream_info(cue, 11)
		if String(i["source"]) != "disk":
			made.append(ms(t))
			names.append("%s %.1f" % [cue, made[-1]])
			mb += bytes_of(i["stream"])
	print("COST no file, made in the frame that asks: ", ", ".join(names))
	_row("made on the main thread", made, mb)
	bank.free()
	var held: Array = []                      # the second time the streams are still held, as after DungeonAudio.prefetch
	for how: String in ["nothing held", "every file in memory (prefetched)"]:
		var da := DungeonAudio.new()
		root.add_child(da)
		t = Time.get_ticks_usec()
		da.setup([], func() -> Vector3: return Vector3.ZERO)
		print("COST DungeonAudio.setup, %s: %.1f ms" % [how, ms(t)])
		held.append(da._streams)
		da.free()
	await process_frame
	quit(0)
