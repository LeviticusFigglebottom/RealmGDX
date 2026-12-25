extends SceneTree
## Walks the real valley with closed eyes: sets hour, weather and place, records what the mixer puts out, and writes one
## WAV with a list of what stands at which second. Headless; the engine's dummy driver mixes in real time, so a sheet of a
## minute takes a minute. The numbers per scene come out as well: loudness, peak, voices at once, main-thread cost.
##
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/closed_eyes.gd -- out=/tmp/eyes scenes=noon,night,rain [secs=8]

const Recorder := preload("res://tools/audio/world_recorder.gd")
const SCENES := {                # name: [hour, weather, move from the green in metres (or "dungeon"), what is to be heard]
	"noon": [12.0, "clear", Vector2(0, 0), "the village at noon"],
	"dawn": [5.6, "clear", Vector2(70, 40), "the meadow at dawn"],
	"night": [1.0, "clear", Vector2(70, 40), "the meadow at one in the night"],
	"rain": [15.0, "rain", Vector2(70, 40), "rain in the open"],
	"storm": [22.0, "storm", Vector2(70, 40), "a storm in the evening"],
	"snow": [10.0, "snow", Vector2(70, 40), "snow falling"],
	"evening": [20.0, "clear", Vector2(0, 0), "the village in the evening"],
	"barrow": [12.0, "clear", "dungeon", "the barrow under ground"],
}

var lv: LivingValley = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"out": "/tmp/closed_eyes", "scenes": ",".join(SCENES.keys()), "secs": "8"}
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	var base := OS.get_user_data_dir().path_join("closed_eyes")
	DirAccess.make_dir_recursive_absolute(base)
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	await _secs(1.0)
	var ws := WorldSound.of(lv)
	print("CLOSED EYES: world sound %s, layers %s" % ["on" if ws != null else "OFF", ws.layers.keys() if ws != null else []])
	var home := lv.player_actor.global_position
	if lv.world.anchors.has("green_centre"):
		home = lv.world.world_pos(Vector3(lv.world.anchors.green_centre)) + Vector3.UP
	var all := PackedVector2Array()
	var rows: Array = []
	for n: String in String(opt["scenes"]).split(",", false):
		if not SCENES.has(n):
			push_error("no scene '%s'" % n)
			quit(2)
			return
		var sc: Array = SCENES[n]
		if (sc[2] is String) != lv._in_dungeon:
			lv.action_toggle_dungeon()
			await _secs(1.0)
		if sc[2] is Vector2 and not lv._in_dungeon:
			var at := home + Vector3((sc[2] as Vector2).x, 0.0, (sc[2] as Vector2).y)
			lv.player_actor.global_position = at + Vector3.UP * 6.0      # he falls to the ground
		if lv.ai_director != null and lv.ai_director.clock != null:
			lv.ai_director.clock.set_minute(float(sc[0]) * 60.0)
		lv.set_live_weather(String(sc[1]))
		await _secs(3.0)                          # the fades have run
		var rec := Recorder.new()
		rec.start(2.0)
		var voices := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(float(opt["secs"]) * 1000.0):
			await process_frame
			rec.pump()
			var now := 0
			for p in lv.sound_bank._pool_3d:
				now += int(p.playing)
			voices = maxi(voices, now)
		var pcm := rec.stop()
		rows.append({"scene": n, "say": sc[3], "at_s": snappedf(all.size() / AudioServer.get_mix_rate(), 0.1), "rms_db": snappedf(Recorder.rms_db(pcm), 0.1),
			"peak": snappedf(Recorder.peak(pcm), 0.001), "voices_3d_max": voices, "lost_frames": rec.lost, "facts": ws.facts.row() if ws != null else {}})
		print("SCENE ", JSON.stringify(rows.back()))
		all.append_array(pcm)
	Recorder.save_wav(all, String(opt["out"]) + ".wav")
	FileAccess.open(String(opt["out"]) + ".json", FileAccess.WRITE).store_string(JSON.stringify(rows, " "))
	lv.prepare_for_teardown()
	lv.free()
	await process_frame
	quit(0)


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame
