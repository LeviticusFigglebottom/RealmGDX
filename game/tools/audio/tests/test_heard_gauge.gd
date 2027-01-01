extends SceneTree
## HeardGauge: what is played is written down with its level at the listener, and what a player does not hear is told apart.
## Each check has its planted fault: a sound at -80 dB, a muted bus, a stolen voice, a throttled request, two musics, a
## director's wish that makes no sound, a caption with no sound behind it.
##   godot --headless --path game --script res://tools/audio/tests/test_heard_gauge.gd

var _n := 0
var _fails := 0
var g: HeardGauge


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _tone(sec: float, amp := 0.25, looped := false) -> AudioStreamWAV:
	var d := PackedByteArray()
	var n := int(22050 * sec)
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(sin(TAU * 441.0 * i / 22050.0) * amp * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = d
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


func _player(s: AudioStream, bus := &"SFX", db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = db
	root.add_child(p)
	p.play()
	return p


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _row(sum: Dictionary, heard: String, contains := "") -> Dictionary:
	for c: Dictionary in sum["cues"]:
		if c["heard"] == heard and (contains == "" or String(c["cue"]).contains(contains)):
			return c
	return {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)          # as every headless check does: no player's mute
	AudioBuses.need([&"Music", &"SFX", &"Voice", &"Ambience"])
	for i in AudioServer.bus_count:
		AudioServer.set_bus_volume_db(i, 0.0)
	g = HeardGauge.mount(self, "user://heard_gauge_test.jsonl")
	await process_frame

	# A tone of amplitude 0.25 is -15.1 dB RMS; at -6 dB it is -21 at the listener.
	g.mark("plain")
	var p := _player(_tone(0.4), &"SFX", -6.0)
	await _wait(0.8)
	var s: Dictionary = g.sum_up()
	var r := _row(s, "heard")
	_check(not r.is_empty() and absf(float(r["level"]) + 21.05) < 0.4 and int(r["n"]) == 1, "one tone, heard, -21 dB: %s" % str(s["cues"]))
	_check(float(s["silence_max_s"]) > 0.15 and float(s["silence_max_s"]) < 0.75, "the silence after it is measured: %s" % s["silence_max_s"])
	p.free()

	# A file read by itself has no path: its loudness is found by its name (planted: without the name it is a guess).
	var raw := AudioStreamOggVorbis.load_from_file("res://audio/sfx/aim_done.ogg")
	raw.set_meta(&"heard_name", "aim_done")
	g.mark("raw")
	p = _player(raw, &"SFX", -3.0)
	await _wait(0.3)
	r = _row(g.sum_up(), "heard", "aim_done")
	_check(not r.is_empty() and absf(float(r["level"]) - (float(g._levels["aim_done.ogg"]) - 3.0)) < 0.2, "a file without a path has its own loudness: %s" % str(r))
	_check(g.own_db(raw) == -20.0 and float(g._levels["aim_done.ogg"]) < -25.0, "planted: by its stream alone it is taken for -20 dB")
	p.free()

	# Planted: played at -80 dB; and on a muted bus.
	g.mark("silent")
	p = _player(_tone(0.5), &"SFX", -80.0)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Voice"), true)
	var p2 := _player(_tone(0.5), &"Voice", 0.0)
	await _wait(0.3)
	s = g.sum_up()
	_check(int(_row(s, "silent").get("n", 0)) == 2, "planted: a sound at -80 dB and one on a muted bus are silent: %s" % str(s["cues"]))
	_check((s["cues"] as Array).all(func(c: Dictionary) -> bool: return c["heard"] == "silent"), "planted: nothing of it is called heard")
	_check(float(s["starts_per_min"]) == 0.0 and int(s["voices_max"]) == 0, "and it is no voice")
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Voice"), false)
	p.free()
	p2.free()
	# Counted as a player's own mute, Master's silences all.
	g.count_master_mute = true
	g.mark("master")
	p = _player(_tone(0.3))
	await _wait(0.2)
	_check(_row(g.sum_up(), "heard").is_empty(), "planted: Master's mute counts when it is asked to")
	g.count_master_mute = false
	p.free()

	# Placed: at 10 m with unit_size 2.5 the engine leaves 12.04 dB less, and the fade to 24 m 4.7 more.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	g.mark("placed")
	var p3 := AudioStreamPlayer3D.new()
	p3.stream = _tone(0.5)
	p3.unit_size = 2.5
	p3.max_distance = 24.0
	p3.bus = &"SFX"
	root.add_child(p3)
	p3.position = Vector3(10, 0, 0)
	p3.play()
	await _wait(0.3)
	s = g.sum_up()
	r = s["cues"][0]
	_check(absf(float(r["level"]) - (-15.05 - 12.04 - 4.68)) < 0.5 and float(r["near"]) == 10.0, "10 m away: %s" % str(r))
	p3.position = Vector3(30, 0, 0)          # planted: beyond its reach
	p3.stop()
	g.mark("far")
	p3.play()
	await _wait(0.3)
	_check(String(g.sum_up()["cues"][0]["heard"]) == "beyond", "planted: beyond max_distance it is not heard")
	p3.free()

	# The bank's pool: 32 voices; the 33rd takes one that had not ended.
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	bank._stream_cache["disk:t"] = {"stream": _tone(3.0), "source": "disk", "path": "", "kind": "sfx"}
	await process_frame
	g.mark("pool")
	for k in 32:
		bank.play_3d(&"t", Vector3(1, 0, 0))
	await process_frame
	await process_frame
	s = g.sum_up()
	_check(int(s["stolen_n"]) == 0 and int(s["voices_max"]) == 32 and int(s["played"]) == 32, "32 at once, none stolen: %d, %d" % [s["stolen_n"], s["voices_max"]])
	_check(String(s["cues"][0]["cue"]) == "t", "the bank's own cache names the stream")
	bank.play_3d(&"t", Vector3(1, 0, 0))
	await process_frame
	await process_frame
	s = g.sum_up()
	_check(int(s["stolen_n"]) == 1 and int(s["stolen"].get("t", 0)) == 1, "planted: the 33rd steals a voice and the gauge says so: %s" % str(s["stolen"]))
	# Planted: too soon after the last.
	bank.enforce_cue_cooldown_in_headless = true
	g.mark("throttle")
	bank.play_ui(&"t")
	bank.play_ui(&"t")
	bank.play_ui(&"t")
	await process_frame
	await process_frame
	s = g.sum_up()
	_check(int(s["throttled"]) == 2 and int(s["asked"]) == 3, "planted: two of three thrown away: %s of %s" % [s["throttled"], s["asked"]])

	# Two musics; and a caption that tells of a rain nobody hears.
	g.mark("music")
	p = _player(_tone(1.0, 0.2, true), &"Music")
	p2 = _player(_tone(1.0, 0.2, true), &"Music")
	bank.emit_caption(0, &"rain_open", "[Rain falls steadily overhead]", &"Ambience")
	await _wait(0.4)
	s = g.sum_up()
	_check(float(s["two_musics_s"]) > 0.25, "planted: two musics at once: %s s" % s["two_musics_s"])
	_check(int((s["captions"] as Dictionary).values()[0]["silent"]) == 1, "planted: the caption has no rain behind it")
	p.free()
	p2.free()

	# The live directors, muted as LivingValley mutes them: asked for, and silent.
	var host := Host.new()
	root.add_child(host)
	host.hud_orchestrator = Hud.new()
	host.add_child(host.hud_orchestrator)
	var md := AdaptiveMusicDirector.new()
	var ad := SpatialAcousticsDirector.new()
	host.hud_orchestrator.music_director = md
	host.hud_orchestrator.acoustics_director = ad
	host.hud_orchestrator.add_child(md)
	host.hud_orchestrator.add_child(ad)
	md.setup(bank)
	ad.setup(bank)
	md.suppress_procedural_stems_in_live_play = true
	ad.suppress_procedural_audio_in_live_play = true
	g.host = host
	g.mark("directors")
	md.set_state(&"wilderness_travel", 0.0)
	ad.set_environment("temperate_meadow", "rain")
	await _wait(0.4)
	s = g.sum_up()
	_check(float(s["wanted"]["music wilderness_travel"]["silent_s"]) > 0.3, "the road's music is asked for and silent: %s" % str(s["wanted"]))
	_check(float(s["wanted"]["layer rain_patter_steady"]["silent_s"]) > 0.3, "so is the rain")
	g.mark("directors on")                    # and with them on they sound: the gauge does not cry silence always
	md.suppress_procedural_stems_in_live_play = false
	md.set_state(&"combat_skirmish", 0.0)
	await _wait(0.4)
	s = g.sum_up()
	_check(float(s["wanted"]["music combat_skirmish"]["silent_s"]) < 0.15 and not _row(s, "heard").is_empty(), "let out, the fight's music is heard: %s" % str(s["wanted"]))
	g.host = null
	host.free()
	bank.free()
	cam.free()

	var sums := g.finish()
	_check(sums.size() >= 9 and FileAccess.get_file_as_string("user://heard_gauge_test.jsonl").count("\n") > 20, "one sum a scene, and the lines are in the file: %d" % sums.size())
	g.free()
	await process_frame
	print("HEARD GAUGE: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


class Hud extends Node:
	var music_director: AdaptiveMusicDirector = null
	var acoustics_director: SpatialAcousticsDirector = null


class Host extends Node:
	var hud_orchestrator: Hud = null
