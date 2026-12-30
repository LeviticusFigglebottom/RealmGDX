extends SceneTree
## Gauge: the frame rate does not change the history (tools/gauges/same_history.py --valley, once with --fixed-fps 60 and
## once with 30). New Journey through the wizard, the real valley scene with its walking people and its own clock; the
## hero stands still. One line for every hour of the Chronicle: the hour and a hash for every part of the save.
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/gauge_same_frames.gd -- out=FILE [hours=2] [walk=1] [dump=DIR]
## walk: he walks a square by the W key, four seconds a side, two seconds' rest, by the game's seconds.

const LJ := preload("res://tests/life/life_journey.gd")
const AP := preload("res://tests/gauges/as_player.gd")
## Left out, each because it holds the moment inside the hour at which the frame came, not a history: the sky's hundredths
## of a minute, the patrol's and the encounters' running milliseconds, the timers of idle talk.
const MOMENTS: Array[String] = ["ahead_c", "sky_c", "patrol_elapsed_ms", "play_ms", "barks"]
const Town := preload("res://tests/gauges/gauge_same_town.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := {"out": "", "hours": "2", "dump": "", "walk": "0"}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	AP.before()
	var j: Dictionary = await LJ.begin(self, "gauge_frames")
	AP.after()
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		print("GAUGE boot failed: ", j.get("error", ""))
		quit(1)
		return
	var f := FileAccess.open(String(a.out), FileAccess.WRITE)
	var last := int(v.session._current_chronicle_tick()) / 60
	var seen := 0
	var frames := 0
	var secs := 0.0
	var side := -1
	var held := false
	var from: Vector3 = v.player_actor.global_position
	while seen < int(a.hours) and frames < 200000:
		await process_frame
		frames += 1
		if String(a.walk) == "1":
			secs += v.get_process_delta_time()
			var leg := int(secs / 6.0)
			var down := fmod(secs, 6.0) < 4.0
			if leg != side:
				side = leg
				v.player_actor.face_yaw = float(leg % 4) * PI * 0.5
			if down != held:
				held = down
				var e := InputEventKey.new()
				e.physical_keycode = KEY_W
				e.keycode = KEY_W
				e.pressed = down
				Input.parse_input_event(e)
		var h := int(v.session._current_chronicle_tick()) / 60
		if h == last:
			continue
		last = h
		seen += 1
		var line := str(h)
		var p := Town.parts(v.session, v.session.deeds, String(a.dump), h, MOMENTS)
		for k: Variant in p.keys():
			line += " %s=%s" % [k, p[k]]
		f.store_line(line)
	f.close()
	print("GAUGE done, hours %d in %d frames; he stands at %s, began at %s" % [seen, frames, v.player_actor.global_position, from])
	await LJ.finish(self, j)
	quit(0 if seen == int(a.hours) else 1)
