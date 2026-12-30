extends SceneTree
## The hero's own voice comes out of his mouth, wherever he stands, and his breath is no speech to the mix.
##   godot --headless --path game --script res://audio/world/tests/test_hero_voice_place.gd

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


static func _off(hv: HeroVoice) -> float:
	return hv._player.global_position.distance_to(hv.actor.global_position + HeroVoice.MOUTH)


func _say(hv: HeroVoice, kind: StringName) -> void:
	hv._player.stop()
	hv.speak(kind)
	for i in 600:
		if hv._player.playing:
			return
		await process_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	AudioBuses.need([&"Voice", &"SFX"])
	var a := RigActor.new()
	root.add_child(a)
	a.set_physics_process(false)
	a.global_position = Vector3(180, 12, -60)
	var hv := HeroVoice.new()
	hv.actor = a
	hv.appearance = HeroLook.random_appearance(77)
	a.add_child(hv)
	await process_frame
	await _say(hv, &"effort")
	_check(hv._player.playing and _off(hv) < 0.1, "a swing's shout comes from him: %.1f m off" % _off(hv))
	_check(hv._player.bus == SoundBank.BUS_SFX and hv._player.volume_db < -6.0, "it is breath among the blows: %s, %.0f dB" % [hv._player.bus, hv._player.volume_db])
	a.global_position += Vector3(3, 0, 0)
	await process_frame
	_check(not hv._player.playing or _off(hv) < 0.1, "and goes with him: %.1f m off" % _off(hv))
	await _say(hv, &"greet")
	_check(hv._player.bus == SoundBank.BUS_VOICE and _off(hv) < 0.1, "a greeting is speech: %s" % hv._player.bus)
	var took := PackedFloat32Array()
	for k in 8:
		var vn := HeroLook.voice_notes(hv.appearance, 3)
		var t0 := Time.get_ticks_usec()
		ProceduralFoley.synthesize_bark(vn.notes, float(vn.cadence), k)
		took.append((Time.get_ticks_usec() - t0) / 1000.0)
	took.sort()
	print("a bark of three syllables is made in %.0f to %.0f ms" % [took[0], took[-1]])
	# One word cuts off another that is still being made: no frame waits for the one nobody will hear.
	var gate := Semaphore.new()
	hv._player.stop()
	hv._due = {"kind": &"hurt", "line": "", "out": [null], "task": WorkerThreadPool.add_task(func() -> void: gate.wait(), true, "a slow word")}
	var slow: int = hv._due["task"]
	var help := Thread.new()            # were it waited for, the gate would be opened only after three seconds
	var opened := [false]
	help.start(func() -> void:
		OS.delay_msec(3000)
		opened[0] = true
		gate.post())
	hv.speak(&"effort")
	_check(not opened[0] and hv._cut.size() == 1, "a word that cuts off another does not wait for it")
	for i in 600:
		if hv._player.playing:
			break
		await process_frame
	_check(hv._player.playing, "and is heard")
	help.wait_to_finish()
	while not WorkerThreadPool.is_task_completed(slow):
		await process_frame
	for i in 3:
		await process_frame
	_check(hv._cut.is_empty(), "the word cut off is cleared away when its worker is done")
	# Planted: a voice that is not put to his mouth stands where the plain Node leaves it.
	hv.set_process(false)
	hv._player.position = Vector3(0.0, 1.55, 0.0)
	_check(_off(hv) > 100.0, "planted: under a plain Node the player does not follow: %.0f m off" % _off(hv))
	print("hero_voice_place: %d checks, %d failed" % [_n, _fails])
	a.queue_free()
	await process_frame
	await process_frame
	quit(1 if _fails else 0)
