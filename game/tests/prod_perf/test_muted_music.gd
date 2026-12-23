extends SceneTree
## Music that live play mutes is not synthesised (100 to 170 ms of the main thread for silence), the mood still changes, and a
## director whose mute is lifted plays the mood that is on.
##   godot --headless --path game --script res://tests/prod_perf/test_muted_music.gd

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	fails += int(not ok)
	print("%s %s" % ["ok  " if ok else "FAIL", what])


func _made(md: AdaptiveMusicDirector) -> int:
	return md._stem_cache.keys().filter(func(k: String) -> bool: return k.begins_with("proc:")).size()


func _run() -> void:
	var loud := AdaptiveMusicDirector.new()
	root.add_child(loud)
	loud.setup()
	loud.set_state(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL)
	_ok(_made(loud) == 1, "not muted, a mood without a track is synthesised (%d made)" % _made(loud))
	var md := AdaptiveMusicDirector.new()
	root.add_child(md)
	md.setup()
	md.suppress_procedural_stems_in_live_play = true
	md.prewarm_stems()
	_ok(md._prewarm_task < 0, "muted, no worker makes any")
	for st: StringName in AdaptiveMusicDirector.ALL_STATES:
		var r := md.set_state(st)
		_ok(bool(r.get("ok", false)) and md.current_state() == st, "muted, the mood goes to %s" % st)
	_ok(_made(md) == 0, "muted, nothing was synthesised (%d made)" % _made(md))
	md.set_state(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL)
	_ok(not md._players[md._active_idx].playing, "muted, nothing plays")
	md.suppress_procedural_stems_in_live_play = false
	var p := md._players[md._active_idx]
	_ok(_made(md) == 1 and p.stream != null and p.playing, "the mute lifted, the mood that is on plays")
	md.tick_music(1.0)
	_ok(p.volume_db > AdaptiveMusicDirector.SILENT_DB, "and is heard (%.0f dB)" % p.volume_db)
	loud.free()
	md.free()
	print("MUTED MUSIC: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
