extends SceneTree
## The real inn: its music is Pip's lute, from where he sits, and stops with his hands; the older inn music is silent.
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://audio/world/tests/test_score_in_inn.gd

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _wait(cond: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seconds * 1000.0:
		if cond.call():
			return true
		await process_frame
	return cond.call()


## The beds and layers the HUD's acoustics made by formula that sound now.
static func _formula(hud: Object) -> Array[String]:
	var out: Array[String] = []
	var a := hud.get(&"acoustics_director") as SpatialAcousticsDirector
	for p: Node in a.find_children("*", "AudioStreamPlayer", true, false):
		if (p as AudioStreamPlayer).playing and (p as AudioStreamPlayer).volume_db > -60.0:
			out.append(String(p.name))
	return out


func _run() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	var sc := (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 60:
		await process_frame
	var stage := sc.get_node_or_null(^"ScoreStage") as ScoreStage
	_check(stage != null, "the inn has the score's stage")
	if stage == null:
		quit(1)
		return
	var s := stage.ws.layer(&"score") as ScoreVoice
	var pip: Node3D = null
	for id: Variant in sc.bubble.npcs:
		if StringName(sc.bubble.npcs[id].key) == &"pip":
			pip = sc.bubble.npcs[id]
	_check(pip != null, "Pip is one of the people")
	pip.seat_action = &"drink"
	await _wait(func() -> bool: return s.players.who == "" and s.players.tune == "", 4.0)
	_check(s.players.tune == "" and s.now.is_empty(), "Pip has his mug: no music (%s)" % s.row())
	var heard := await _wait(func() -> bool:
		pip.seat_action = &"strum"
		return s.players.tune != "", 25.0)
	_check(heard and s.players._p.playing, "Pip plays the lute: a tune (%s)" % s.row())
	_check(s.players._p.global_position.distance_to(pip.global_position) < 2.0, "it comes from where he is")
	var hud: Variant = sc.get(&"world_hud")
	if hud is Object and is_instance_valid(hud):
		var d := (hud as Object).get(&"music_director") as AdaptiveMusicDirector
		await _wait(func() -> bool: return d.yields and not d._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.volume_db > -60.0), 5.0)
		_check(d.yields and not d._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing and p.volume_db > -60.0), "the inn's old music is silent")
		_check(stage.ws.hud() == hud and _formula(hud).is_empty(), "no meadow made by formula sounds in the inn: %s" % [_formula(hud)])
	_check(sc._audio.music_on == false, "and so is the rooms' own")
	var stopped := await _wait(func() -> bool:
		pip.seat_action = &"talk"
		return s.players.tune == "", 2.0)
	_check(stopped and not s.players._p.playing, "he turns to talk: the tune stops")
	var pv := stage.ws.layer(&"people")
	_check(pv != null and sc.audio_bridge.people == pv, "the people's layer has the inn's bridge: steps and blows are its own there too")
	_check(stage.ws.layers.keys().back() == &"mix" and sc.sound_bank.voice_fn.is_valid(), "the mix desk is last and has the inn's bank: %s" % [stage.ws.layers.keys()])
	if pv != null:
		await _wait(func() -> bool: return bool(pv.call(&"has_base", "pe_step_wood_common")) or bool(pv.call(&"is_loaded")), 20.0)
		pip.noise.emit(&"footstep", pip.global_position)
		await process_frame
	stage.read()
	var full: float = sc._audio.bed_gain.get(&"amb_inn", -1.0)
	for id: Variant in sc.bubble.npcs:
		sc.bubble.npcs[id].mode = &"away"
	stage.set_process(false)
	stage.read()
	_check(full > 0.5 and float(sc._audio.bed_gain[&"amb_inn"]) < 0.05, "the murmur goes with the guests: %.2f, and %.2f in an empty room" % [full, sc._audio.bed_gain[&"amb_inn"]])
	_check(ScoreStage.murmur(2) < ScoreStage.murmur(8) - 0.3, "two talk softer than eight")
	print("score_in_inn: %d checks, %d failed" % [_n, _fails])
	sc.queue_free()
	await process_frame
	await process_frame
	quit(1 if _fails else 0)
