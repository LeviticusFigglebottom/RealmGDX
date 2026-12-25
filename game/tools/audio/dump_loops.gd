extends SceneTree
## What the engine itself plays at a loop's joint: every looping sound of the catalogue is mixed by Godot's own decoder for
## its whole length and SPARE_S more, and written as raw float stereo beside a list, for tools/audio_audit/heard_files.py
## (au_kit.seam). ffmpeg and Godot do not cut an MP3's padding alike, so the file is not decoded elsewhere for this.
##   godot --headless --path game --script res://tools/audio/dump_loops.gd -- out=DIR [only=amb_inn]

const SPARE_S := 3.0


func _initialize() -> void:
	var dir := OS.get_user_data_dir().path_join("loops")
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			dir = a.trim_prefix("out=")
		elif a.begins_with("only="):
			only = a.trim_prefix("only=")
	DirAccess.make_dir_recursive_absolute(dir)
	var folder := {"music": "music", "amb": "amb", "loop": "sfx"}
	var rows: Array = []
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://audio/sounds.json"))["sounds"]:
		if not folder.has(e["kind"]) or (only != "" and e["name"] != only):
			continue
		var path := "res://audio/%s/%s.mp3" % [folder[e["kind"]], e["name"]]
		var s := load(path) as AudioStreamMP3
		if s == null:
			rows.append({"name": e["name"], "error": "no stream"})
			continue
		s.loop = true
		var rate := AudioServer.get_mix_rate()
		var pb := s.instantiate_playback()
		pb.start(0.0)
		var want := int((s.get_length() + SPARE_S) * rate)
		var f := FileAccess.open(dir.path_join(String(e["name"]) + ".f32"), FileAccess.WRITE)
		var got := 0
		while got < want:
			var b := pb.mix_audio(1.0, 4096)
			if b.is_empty():
				break
			f.store_buffer(b.to_byte_array())
			got += b.size()
		f.close()
		rows.append({"name": e["name"], "kind": e["kind"], "length_s": s.get_length(), "rate": rate, "frames": got, "bytes": s.data.size()})
	var l := FileAccess.open(dir.path_join("loops.json"), FileAccess.WRITE)
	l.store_string(JSON.stringify(rows, " "))
	l.close()
	print("DUMP LOOPS: %d loops in %s" % [rows.size(), dir])
	quit(0)
