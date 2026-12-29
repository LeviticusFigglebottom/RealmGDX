extends SceneTree
## The whole living valley, several days on, written down: for old code against new. The game is started by its buttons, seed 11, and
## `days` nights pass; after each the journey is saved and every part of the save is written to out=<dir>/dayN/<part>.json, so that two trees'
## folders can be compared part by part. mid=1: the save falls in the middle of the day's round of quests (LivingClock).
##   godot --headless --fixed-fps 60 --path game --script res://tools/perf/days_digest.gd -- out=<dir> [days=4] [mid=1]

const TD := preload("res://tests/townlife/town_drive.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var out := "user://days_digest"
	var days := 4
	var mid := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
		elif a.begins_with("days="):
			days = int(a.trim_prefix("days="))
		mid = mid or a == "mid=1"
	var d: RefCounted = TD.new(self, "days_digest")
	var j: Dictionary = await d.boot()
	var v: LivingValley = d.v
	if v == null:
		print("DAYS DIGEST FAIL no valley %s" % j)
		quit(1)
		return
	var ck := v.living_clock as LivingClock
	for n in days:
		ck.advance_minutes(1440)
		await d.frames(3 if mid else 400)
		if not mid:
			ck.flush_jobs()
		var res := v.action_quick_save(true)
		_write(String(res.get("path", v.quick_save_path())), out.path_join("day%d" % (n + 1)))
		print("DAY %d tick %d saved %s" % [n + 1, ck._tick(), res.get("ok")])
		await d.frames(400)
	await d.finish()
	print("DAYS DIGEST DONE")
	quit(0)


func _write(path: String, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var env := SaveGame.read_envelope(FileAccess.get_file_as_bytes(path))
	for c: Variant in env.get("chunks", []):
		var ch: Dictionary = c
		var tag := String(ch.get("tag", "x"))
		var data: PackedByteArray = ch.get("payload", PackedByteArray())
		if int(ch.get("flags", 0)) & SaveGame.F_SECTIONED:
			for s: Dictionary in SaveGame.unpack_sections(data).get("sections", []):
				_put(dir.path_join("%s_%s" % [tag, SaveGame.tag_of(int(s["key"])) if int(s["key"]) > 255 else str(s["key"])]), s["payload"])
		else:
			_put(dir.path_join(tag), data)


func _put(p: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(p + ".json", FileAccess.WRITE)
	f.store_buffer(data)
	f.close()
