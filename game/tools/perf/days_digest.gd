extends SceneTree
## The whole living valley, several days on, written down: for old code against new. The game is started by its buttons, seed 11, and
## `days` nights pass; after each the journey is saved and every part of the save is written to out=<dir>/dayN/<part>.json, so that two trees'
## folders can be compared part by part. mid=1: the save falls in the middle of the day's round of quests (LivingClock).
##   godot --headless --fixed-fps 60 --path game --script res://tools/perf/days_digest.gd -- out=<dir> [days=4] [mid=1] [tour=1]
##   tour=1: between the nights he stands in three of the country's towns and on the road between them, another three each day
##   Each part's sum is said as well (PART day1 JRNL 123456 md5), for two runs whose folders do not lie side by side.
##   read=<save> out=<dir>: one save already there is taken apart

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const STOP_FRAMES := 600              # a stop of the tour: more than its ground takes to come


var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("read="):                # a save that is there already, taken apart and nothing played
			_write(a.trim_prefix("read="), String(OS.get_cmdline_user_args()[-1]).trim_prefix("out="))
			quit(fails)
			return
	var out := "user://days_digest"
	var days := 4
	var mid := false
	var tour := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
		elif a.begins_with("days="):
			days = int(a.trim_prefix("days="))
		mid = mid or a == "mid=1"
		tour = tour or a == "tour=1"
	var d: RefCounted = TD.new(self, "days_digest")
	var j: Dictionary = await d.boot()
	var v: LivingValley = d.v
	if v == null:
		print("DAYS DIGEST FAIL no valley %s" % j)
		quit(1)
		return
	var ck := v.living_clock as LivingClock
	for n in days:
		if tour:
			await _tour(d, v, n)
		ck.advance_minutes(1440)
		await d.frames(3 if mid else 400)
		if not mid:
			ck.flush_jobs()
		var res := v.action_quick_save(true)
		_write(String(res.get("path", v.quick_save_path())), out.path_join("day%d" % (n + 1)))
		print("DAY %d tick %d saved %s" % [n + 1, ck._tick(), res.get("ok")])
		await d.frames(400)
	await d.finish()
	print("DAYS DIGEST DONE" if fails == 0 else "DAYS DIGEST: %d DAYS NOT WRITTEN" % fails)
	quit(fails)


## Three towns and the half of the way to each, six in the morning's light or whatever hour it is: the clock is the game's own.
func _tour(d: RefCounted, v: LivingValley, n: int) -> void:
	var home := v.player_actor.global_position
	var at := Vector2(home.x, home.z)
	var ts := WildEncounters.towns(v)
	for k in mini(3, ts.size()):
		var c: Vector2 = (ts[(n * 3 + k) % ts.size()] as Dictionary)["pos"]
		for to: Vector2 in [at.lerp(c, 0.5), c]:
			await _stop(d, v, LJ.ground(v, Vector3(to.x, 0.0, to.y)))
		at = c
	await _stop(d, v, home)


## Every stop is as many frames long, however long the ground was in coming: two runs of the same code live through the same minutes.
func _stop(d: RefCounted, v: LivingValley, at: Vector3) -> void:
	LJ.stand(v, at)
	var till := Engine.get_physics_frames() + STOP_FRAMES
	while v.world.is_held(v.player_actor) and Engine.get_physics_frames() < till:
		OS.delay_msec(100)                 # frames run far quicker than the clock here: the workers get their time, and he waits a few of them
		await physics_frame
	if Engine.get_physics_frames() >= till:
		print("DAYS DIGEST: the ground at %s came %d frames late" % [at, Engine.get_physics_frames() - till])
	while Engine.get_physics_frames() < till:
		await physics_frame


func _write(path: String, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var read := SaveGame.read_envelope(FileAccess.get_file_as_bytes(path))
	var env: Dictionary = read.get("envelope", {})
	if not bool(read.get("ok", false)) or (env.get("chunks", []) as Array).is_empty():
		print("DAYS DIGEST FAIL %s could not be read: %s" % [path, read.get("error", "no parts in it")])
		fails += 1
		return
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
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(data if not data.is_empty() else PackedByteArray([0]))
	print("PART %s %s %d %s" % [p.get_base_dir().get_file(), p.get_file(), data.size(), h.finish().hex_encode()])
