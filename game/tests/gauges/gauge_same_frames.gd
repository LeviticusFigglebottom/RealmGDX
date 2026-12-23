extends SceneTree
## Gauge: the frame rate does not change the history (tools/gauges/same_history.py --valley, once with --fixed-fps 60 and
## once with 30). New Journey through the wizard, the real valley scene with its walking people and its own clock; the
## hero stands still. One line for every hour of the Chronicle: the hour and a hash for every part of the save.
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/gauge_same_frames.gd -- out=FILE [hours=2] [dump=DIR]

const LJ := preload("res://tests/life/life_journey.gd")
## Left out, each because it holds the moment inside the hour at which the frame came, not a history: the sky's hundredths
## of a minute, the patrol's and the encounters' running milliseconds, the timers of idle talk.
const MOMENTS: Array[String] = ["ahead_c", "sky_c", "patrol_elapsed_ms", "play_ms", "barks"]
const Town := preload("res://tests/gauges/gauge_same_town.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := {"out": "", "hours": "2", "dump": ""}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	var j: Dictionary = await LJ.begin(self, "gauge_frames")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		print("GAUGE boot failed: ", j.get("error", ""))
		quit(1)
		return
	var f := FileAccess.open(String(a.out), FileAccess.WRITE)
	var last := int(v.session._current_chronicle_tick()) / 60
	var seen := 0
	var frames := 0
	while seen < int(a.hours) and frames < 200000:
		await process_frame
		frames += 1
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
	print("GAUGE done, hours %d in %d frames" % [seen, frames])
	await LJ.finish(self, j)
	quit(0 if seen == int(a.hours) else 1)
