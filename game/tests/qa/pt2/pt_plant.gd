extends SceneTree
## QA playtest 2: makes the save at path= one that a newer build wrote (the DUNG part a version up), as test_two_journeys does.



## The save at `path` with its dungeons' part marked as a newer build's: sound outside, unreadable inside.
func _from_newer_build(path: String) -> int:
	var env: Dictionary = SaveGame.read_envelope(FileAccess.get_file_as_bytes(path)).get("envelope", {})
	var marked := 0
	for c: Dictionary in env.get("chunks", []):
		if String(c.tag) != "DUNG":
			continue
		var b := c.payload as PackedByteArray
		var key := "\"schema_version\":".to_utf8_buffer()
		for i in b.size() - key.size():
			if b[i] == key[0] and b.slice(i, i + key.size()) == key:
				b[i + key.size()] = 57           # "9"
				marked += 1
		c["payload"] = b
	var built := SaveGame.build_envelope(env.get("header", {}), env.get("chunks", []))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(built.bytes)
	f.close()
	return marked if bool(built.ok) else 0


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("path="):
			print("[shelf] planted a newer DUNG part: %d" % _from_newer_build(s.trim_prefix("path=")))
	quit(0)
