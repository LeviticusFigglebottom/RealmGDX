extends SceneTree
## The mixer's buses are made once, under the audio lock, and what plays sounds never touches them again (AudioBuses).
## The engine mixes on its own thread: naming a bus's send again while it mixes killed the game (null read in _mix_step).
##
##   godot --headless --path game --script res://audio/tests/test_audio_buses.gd            the gate: 20 s of it
##   ... -- secs=600           longer          -- plant=1    the old line instead: this must die (exit code not 0)
##   ... -- dump=1             prints the whole mixer after sliders and acoustics, to lay two trees side by side

var _passed := 0
var _failed := 0


func _ok(cond: bool, what: String, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL %s %s" % [what, detail])


func _mixer() -> PackedStringArray:
	var out: PackedStringArray = []
	for i in AudioServer.bus_count:
		var row := "BUS %d %s -> %s %.3f dB mute %s" % [i, AudioServer.get_bus_name(i), AudioServer.get_bus_send(i), AudioServer.get_bus_volume_db(i), AudioServer.is_bus_mute(i)]
		for k in AudioServer.get_bus_effect_count(i):
			var fx := AudioServer.get_bus_effect(i, k)
			row += " | " + fx.get_class()
			for p: Dictionary in fx.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_STORAGE and typeof(fx.get(String(p["name"]))) == TYPE_FLOAT:
					row += " %s=%.4f" % [p["name"], fx.get(String(p["name"]))]
		out.append(row)
	return out


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var opt := {"secs": "20", "plant": "0", "dump": "0"}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var prefs := ClientPrefsStore.new()
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs)
	var room := SpatialAcousticsDirector.new()
	root.add_child(room)
	room.setup(bank, prefs)
	var score := AdaptiveMusicDirector.new()
	root.add_child(score)
	score.setup(bank, prefs)

	# The mixer as the player hears it, by the numbers it works with.
	var names: Array[StringName] = [&"Master", &"Music", &"SFX", &"Voice", &"Ambience"]
	_ok(AudioServer.bus_count == names.size(), "five buses", str(AudioServer.bus_count))
	for i in names.size():
		_ok(AudioServer.get_bus_name(i) == String(names[i]), "bus %d" % i, AudioServer.get_bus_name(i))
		_ok(i == 0 or AudioServer.get_bus_send(i) == &"Master", "%s sends to Master" % names[i], AudioServer.get_bus_send(i))
	prefs.set_pref(0, "audio.sfx_volume", 0.25)
	prefs.set_pref(0, "audio.music_volume", 0.0)
	bank.apply_prefs(0)
	_ok(absf(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))) - 0.25) < 0.01, "the effects slider reaches its bus")
	_ok(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music at nought is silent")
	room.set_environment("deep_forest", "rain", &"", 22, 12.0)
	for i in 90:
		room.tick(1.0 / 30.0)
	_ok(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Ambience")) == 2, "the room's two effects lie on Ambience")
	if opt["dump"] == "1":
		print("\n".join(_mixer()))
		quit(0)
		return

	# Everything that plays asks for the buses, as fast as a script can, while the engine's thread mixes.
	var before := _mixer()
	var t0 := Time.get_ticks_msec()
	var asked := 0
	while Time.get_ticks_msec() - t0 < int(float(opt["secs"]) * 1000.0):
		for k in 2000:
			if opt["plant"] == "1":
				for i in range(1, names.size()):
					AudioServer.set_bus_send(i, &"Master")
			else:
				bank.ensure_buses()
				room.call(&"_ensure_buses")
				score.call(&"_ensure_buses")
			asked += 1
		await process_frame
	_ok(_mixer() == before, "asking changes nothing", "%s\nwas\n%s" % ["\n".join(_mixer()), "\n".join(before)])
	print("asked %d times in %s s, the mixer lives" % [asked, opt["secs"]])
	score.teardown()
	room.teardown()
	for n: Node in [score, room, bank]:
		n.queue_free()
	await process_frame
	print("AUDIO_BUSES: passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
