extends SceneTree
## The mix desk: speech and danger get their room, the sliders are not touched, the least heard voice gives way, nothing
## clips, a wall is heard, and it leaves the mixer as it was.
##   godot --headless --path game --script res://audio/world/tests/test_mix_desk.gd

const Desk := preload("res://audio/world/mix_desk.gd")
const Recorder := preload("res://tools/audio/world_recorder.gd")
var _n := 0
var _fails := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _tone(hz: float, s: float, amp: float) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var n := int(s * 22050)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(sin(TAU * hz * i / 22050.0) * amp * 32767.0))
	w.data = d
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


func _effects() -> int:
	var n := 0
	for i in AudioServer.bus_count:
		n += AudioServer.get_bus_effect_count(i)
	return n


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.make_current()
	var bank := SoundBank.new()
	stage.add_child(bank)
	bank.setup()
	var before := _effects()
	var ws := WorldSound.new()
	ws.bank = bank
	stage.add_child(ws)
	ws.set_process(false)
	var desk := Desk.new()
	ws.add_child(desk)
	desk.setup(ws)
	ws.layers[&"mix"] = desk
	var f := ws.facts

	# --- room for speech and danger
	var slider := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))
	f.talking = true
	for k in 60:
		desk.tick(1.0 / 60.0, f)
	_check(absf(float(desk.offsets[&"Music"]) + 10.0) < 0.1 and absf(float(desk.offsets[&"Ambience"]) + 14.0) < 0.1 and float(desk.offsets[&"Voice"]) == 0.0, "a talk: the bed all but goes: %s" % desk.offsets)
	f.in_fight = true
	for k in 60:
		desk.tick(1.0 / 60.0, f)
	_check(absf(float(desk.offsets[&"Ambience"]) + 14.0) < 0.1, "of two states the deeper one, not the sum: %s" % desk.offsets)
	f.talking = false
	f.in_fight = false
	desk.tick(1.0 / 60.0, f)
	var jump := absf(float(desk.offsets[&"Music"]) + 10.0)
	_check(jump < 0.5, "it comes back slowly, no step: %.2f dB in one frame" % jump)
	for k in 1200:
		desk.tick(1.0 / 60.0, f)
	_check(float(desk.offsets[&"Music"]) == 0.0 and float(desk.offsets[&"Ambience"]) == 0.0, "and all the way: %s" % desk.offsets)
	for k in 60:                                       # a spoken line without a talk: less room than a talk
		desk.hold(&"speech", 0.5)
		desk.tick(1.0 / 60.0, f)
	_check(absf(float(desk.offsets[&"Music"]) + 8.0) < 0.1 and absf(float(desk.offsets[&"Ambience"]) + 5.0) < 0.1, "a line said aloud: %s" % desk.offsets)
	for k in 1200:
		desk.tick(1.0 / 60.0, f)
	_check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")) == slider, "the slider's volume was not written")

	# --- voices
	var pool: Array[AudioStreamPlayer3D] = []
	var cues: Array[StringName] = []
	var hum := _tone(220.0, 1.0, 0.2)
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.stream = hum
		p.unit_size = 2.5
		p.max_distance = 60.0
		p.bus = &"SFX"
		p.position = Vector3(3.0 + i, 0, 0)
		stage.add_child(p)
		p.play()
		pool.append(p)
		cues.append(StringName("thing_%d" % i))
	for k in 4:
		await process_frame
	var got: int = desk.choose_voice(pool, cues, &"hit_flesh", &"SFX", Vector3(2, 0, 0), 0.0, 24.0)
	_check(got == 23, "a blow takes the farthest voice, not the oldest: %d" % got)
	_check(desk.choose_voice(pool, cues, &"moth_flutter", &"Ambience", Vector3(0, 0, 20), -16.0, 24.0) == -1, "a moth takes nobody's")
	_check(desk.choose_voice(pool, cues, &"hit_flesh", &"SFX", Vector3(300, 0, 0), 0.0, 24.0) == -1, "what nobody hears is not begun")
	for i in 4:
		cues[i] = &"step_x"
	pool[20].stop()
	await process_frame
	_check(desk.choose_voice(pool, cues, &"step_x", &"SFX", Vector3(40, 0, 0), 0.0, 60.0) == -1, "a fifth far step of the same sort waits though a player is free")
	_check(desk.choose_voice(pool, cues, &"step_x", &"SFX", Vector3(1, 0, 0), 0.0, 60.0) == 3, "a near one takes the farthest of its sort")
	_check(desk.choose_voice(pool, cues, &"door", &"SFX", Vector3(4, 0, 0), 0.0, 60.0) == 20, "else the free one")
	# planted: the old rule (round robin) would take player 0, the nearest of all
	_check(bank._pool_3d_next == 0 and got != bank._pool_3d_next, "planted: the old rule takes the nearest")
	for p in pool:
		p.free()

	# --- a wall between
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 8, 8)
	cs.shape = box
	wall.add_child(cs)
	wall.position = Vector3(5, 0, 0)
	stage.add_child(wall)
	for k in 3:
		await physics_frame
	desk.tick(0.01, f)
	var r1 := bank.play_3d(&"hit_plate", Vector3(10, 0, 0), &"SFX", 1, 0, 1.0, 0.0, 40.0)
	var r2 := bank.play_3d(&"hit_leather", Vector3(-10, 0, 0), &"SFX", 1, 0, 1.0, 0.0, 40.0)
	var b1 := bank._pool_3d[int(r1["player_index"])]
	var b2 := bank._pool_3d[int(r2["player_index"])]
	_check(is_equal_approx(b1.volume_db, -6.0 + float(bank.trim_db["hit_plate"])) and b1.attenuation_filter_cutoff_hz == 900.0, "behind the wall: %.1f dB %.0f Hz" % [b1.volume_db, b1.attenuation_filter_cutoff_hz])
	_check(b2.volume_db == 0.0 and b2.attenuation_filter_cutoff_hz == 5000.0, "in the open")
	var coin := bank._pool_ui[int(bank.play_ui(&"ui_coin_clink")["player_index"])].volume_db
	_check(coin < -10.0, "a coin is brought under a blow by its trim: %.1f dB" % coin)
	var trims := bank.trim_db
	bank.trim_db = {}
	coin = bank._pool_ui[int(bank.play_ui(&"ui_coin_clink")["player_index"])].volume_db
	_check(coin == 0.0, "planted: without the table it is 6 dB over the blow")
	bank.trim_db = trims
	var words := []
	bank.caption_emitted.connect(func(_s: int, _c: StringName, t: String, _b: StringName) -> void: words.append(t))
	bank.play_3d(&"hit_plate", Vector3(500, 0, 0), &"SFX", 1, 0, 1.0, 0.0, 24.0, "[a clash, far off]")
	_check(words == ["[a clash, far off]"], "a sound that is not begun still shows its words: %s" % [words])

	# --- a loop out of the pool ends by itself; the shared stream goes on looping (planted: the shared one would never end)
	var rf := bank.play_3d(&"matter_fire_spread", Vector3(-3, 0, 0), &"SFX", 1)
	var pf := bank._pool_3d[int(rf["player_index"])]
	_check(pf.stream != null and not bool(pf.stream.get(&"loop")) and pf.stream.get_length() > 5.0, "a fire out of the pool burns out")
	_check(bool((rf["stream"] as AudioStream).get(&"loop")), "planted: the shared stream loops, the old rule played that one")

	# --- nothing clips: eight loud tones at once, with the limiter and (planted) without it
	var was_mute := AudioServer.is_bus_mute(0)
	var loud: Array[AudioStreamPlayer] = []
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.stream = _tone(110.0 * (i + 1), 1.0, 0.7)
		p.bus = &"SFX"
		stage.add_child(p)
		loud.append(p)
	var peaks: Array[float] = []
	for with_limiter: bool in [true, false]:
		if not with_limiter:
			desk._take_off(0, desk._limiter)
		var rec := Recorder.new()
		for p in loud:
			p.play()
		await create_timer(0.15).timeout
		rec.start(2.0)
		var until := Time.get_ticks_msec() + 700
		while Time.get_ticks_msec() < until:
			await process_frame
			rec.pump()
		peaks.append(Recorder.peak(rec.stop()))
		_check(rec.frames.size() > 10000, "the mixer was recorded: %d frames" % rec.frames.size())
	var early := Recorder.new()                      # begun before the limiter is hung: it moves behind it, or a sheet is clipped
	early.start(1.0)
	var later := AudioEffectAmplify.new()
	AudioServer.add_bus_effect(0, later)
	_check(AudioServer.get_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1) == later, "planted: what comes later stands behind a recorder that does not look")
	early.pump()
	_check(AudioServer.get_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1) == early._fx, "the recorder hears what leaves the bus")
	early.stop()
	desk._take_off(0, later)
	_check(peaks[0] > 0.3 and peaks[0] <= 0.95, "with the limiter the peak is %.2f" % peaks[0])
	_check(peaks[1] > 1.2, "planted: without it %.2f, over full scale" % peaks[1])
	_check(AudioServer.is_bus_mute(0) == was_mute, "Master's mute was not touched")
	for p in loud:
		p.free()

	# --- cost, then it leaves nothing behind
	var t0 := Time.get_ticks_usec()
	for k in 1000:
		desk.tick(0.016, f)
	var us := (Time.get_ticks_usec() - t0) / 1000.0
	print("mix desk: %.1f us a frame" % us)
	_check(us < 200.0, "cost %.1f us" % us)
	ws.free()
	_check(_effects() == before and not bank.voice_fn.is_valid() and bank.trim_db.is_empty(), "the mixer is as it was: %d effects, %d before" % [_effects(), before])
	stage.free()
	await process_frame
	print("MIX DESK: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)
