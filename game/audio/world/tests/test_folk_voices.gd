extends SceneTree
## FolkVoices (cloud AU, ledger A66): every people has its voices; one person one voice for good; moods and lengths by the
## line; never over speech, never two of one mouth, no take twice in short time; loaded by threads and only the peoples
## about him; under the valley's barks and the inn's; nothing made by formula any more. Each rule with a fault planted.
##   godot --headless --path game --script res://audio/world/tests/test_folk_voices.gd

var _fails := 0
var _n := 0
var bank: SoundBank
var ws: WorldSound
var fv: FolkVoices
var f: SoundFacts


class Host extends Node3D:
	var ai_director: AiDirector = null


class Room extends Node3D:                 # as much of the inn as is asked
	signal bark_shown(speaker: int, text: String, priority: int, at: Vector3)
	var store: PersonStore = null
	var npcs := {}


class RoomHost extends Node3D:
	var bubble: Room = null


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	_run.call_deferred()


func _run() -> void:
	bank = SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var host := Host.new()
	root.add_child(host)
	ws = WorldSound.mount(host, bank, null, 7, 0, [&"voices", &"mix"] as Array[StringName])
	ws.host = null
	ws.set_process(false)
	fv = ws.layer(&"voices") as FolkVoices
	f = ws.facts
	f.place = SoundFacts.TOWN
	f.town = "home"
	f.people = "hearthfolk"
	_off_until_asked()
	_peoples()
	_persons()
	await _loading()
	_lines()
	_rules()
	_never_over_speech()
	_the_old_formula()
	await _gate(host)
	await _inn()
	_cost()
	host.free()
	_check(not bank.bark_fn.is_valid(), "gone, the bank has its own way again")
	bank.free()
	for i in 4:
		await process_frame
	print("folk_voices: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


## The player has not asked for made-up voices in passing: nobody mutters; the words are shown by whoever shows them.
func _off_until_asked() -> void:
	var prefs := ClientPrefsStore.new()
	bank.bind_prefs(prefs)
	_check(fv.passing() == "off", "off by default")
	_check(not fv.utter(_who(1), "Good day to you.", f.pos) and not fv.chat(_who(1), f.pos) and int(fv.refused["off"]) == 2 and int(fv.refused["unread"]) == 0, "off: no mutter under a line and none in passing")
	fv.utter(_who(1), "Thieves!", f.pos, true)
	_check(int(fv.refused["off"]) == 2 and int(fv.refused["unread"]) == 1, "off: a cry of danger is asked for all the same")
	fv.refused["unread"] = 0
	var ma := MaterialAudio.new()
	bank.bridge_material_audio(ma)
	bank.clear_slot_logs()
	bank.bark_fn = Callable()                             # a scene without this layer: no voice by formula either
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	_check(not bank._voice_player.playing and bank.captions_for_slot(0).size() == 1, "off: no voice by formula, and the words are shown")
	prefs.set_pref(0, "audio.passing_voices", "few")
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	_check(bank._voice_player.stream != null, "planted: where they are asked for, the same line makes one")
	bank._voice_player.stop()
	bank.bark_fn = fv._old_bark
	bank.unbridge_material_audio(ma)
	bank.clear_slot_logs()


func _wait_loaded(people: String) -> int:
	var t0 := Time.get_ticks_msec()
	fv._want(people)
	while not fv._asked.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		fv._collect()
		await process_frame
	return Time.get_ticks_msec() - t0


func _quiet() -> void:
	for m: FolkVoices.Mouth in fv.mouths:
		m.left = 0.0
		m.player.stop()
	fv.now += 60.0


func _who(id: int, people := "hearthfolk", sex := "m", age := "adult", mood := 0.0) -> Dictionary:
	return {"id": id, "people": people, "sex": sex, "age": age, "mood": mood}


# ---- who has which voice --------------------------------------------------------------------------------------------

func _peoples() -> void:
	var missing: Array[String] = []
	for row: Variant in (DataRoot.load_json("cultures/_index.json") as Dictionary).get("cultures", []):
		var id := String((row as Dictionary)["id"]) if row is Dictionary else String(row)
		if not fv.throats.has(id):
			missing.append(id)
	_check(missing.is_empty() and fv.throats.size() >= 11, "every people of the world has its voices: %d (missing %s)" % [fv.throats.size(), missing])
	var gone: Array[String] = []
	for p: String in fv.throats:
		for v: Dictionary in fv.throats[p]:
			if not ResourceLoader.exists(FolkVoices.FOLDER % v["name"]):
				gone.append(String(v["name"]))
	_check(gone.is_empty(), "every throat has its file: %s" % [gone])
	_check(fv.people_of("no_such_people") == "hearthfolk", "a people nobody made a voice for speaks as the home valley does")


func _persons() -> void:
	var wrong := 0
	var pitches := {}
	for id in 300:
		for sex: String in ["m", "f"]:
			for age: String in ["adult", "elder"]:
				var a := fv.throat_of(id, "clanfolk", sex, age)
				if a != fv.throat_of(id, "clanfolk", sex, age) or String(a["sex"]) != sex or String(a["age"]) != age or String(a["people"]) != "clanfolk":
					wrong += 1
		pitches["%s %.3f" % [fv.throat_of(id, "clanfolk", "m", "adult")["name"], fv.pitch_of(id)]] = true
	_check(wrong == 0, "one person has one throat of the right people, sex and age, always")
	_check(pitches.size() > 200, "300 men are %d voices" % pitches.size())
	_check(String(fv.throat_of(5, "fenfolk", "f", "child")["age"]) == "child", "a child speaks as a child")
	_check(fv.throat_of(5, "fenfolk", "x", "adult") == fv.throat_of(5, "fenfolk", "", "adult"), "of whom the sex is not known one voice is chosen, and kept")
	var drifts := {}                                      # planted: a voice drawn anew each time
	for i in 20:
		drifts[fv.throat_of(FolkVoices._mix(5, i), "clanfolk", "m", "adult")["name"]] = true
	_check(drifts.size() > 1, "planted: a voice by the draw is not one voice (%d)" % drifts.size())


func _loading() -> void:
	_check(not fv.utter(_who(1), "Good day to you.", f.pos), "what is not read yet is not said")
	_check(int(fv.refused["unread"]) == 1, "... and nothing waited for it")
	var ms := await _wait_loaded("hearthfolk")
	_check(fv._streams.size() == 9, "nine throats read by the loader's threads in %d ms" % ms)
	await _wait_loaded("fjordfolk")
	await _wait_loaded("wellfolk")
	_check(fv._streams.size() == 18 and not fv._streams.has("vo_hearthfolk_man_1"), "only the last two peoples stay loaded: %d files" % fv._streams.size())
	await _wait_loaded("hearthfolk")


# ---- what a line sounds like ----------------------------------------------------------------------------------------

func _lines() -> void:
	_check(FolkVoices.syllables("Good day to you.") == 4 and FolkVoices.syllables("Mind the step") == 3 and FolkVoices.syllables("") == 0, "syllables are counted, about")
	var got: Array[String] = []
	for row: Array in [["Fresh bread.", 0.0, false], ["What do you want?", 0.0, false], ["Leave me be.", -60.0, false], ["Get out!", -60.0, false], ["What a day!", 70.0, false], ["Thief!", 0.0, true]]:
		got.append(fv.mood_of(row[0], row[1], row[2]))
	_check(",".join(got) == "talk,ask,low,cross,glad,call", "the mood follows the line and the heart: %s" % [got])
	var lengths: Array[float] = []
	for line: String in ["Aye.", "The miller has not opened his door since the frost, and nobody asks him why."]:
		_quiet()
		fv.utter(_who(3), line, f.pos + Vector3(2, 1.5, 0))
		lengths.append(float(fv.said.back()["s"]))
	_check(lengths[1] > lengths[0] * 1.6 and lengths[1] < 3.6, "a long line is a longer mutter, never a speech: %.2f s and %.2f s" % [lengths[0], lengths[1]])


func _rules() -> void:
	_quiet()
	_check(not fv.utter(_who(1), "Good day.", f.pos + Vector3(40, 0, 0)), "forty metres off nobody hears a mutter")
	_check(fv.utter(_who(1), "Good day.", f.pos + Vector3(3, 1.5, 0)) and fv.sounding(), "near by he does")
	_check(not fv.utter(_who(1), "And again.", f.pos + Vector3(3, 1.5, 0)), "nobody speaks over himself")
	_check(fv.utter(_who(2), "Good day.", f.pos + Vector3(-3, 1.5, 0)) and not fv.utter(_who(3), "Good day.", f.pos), "two at once and no third")
	_check(fv.utter(_who(4), "Thieves!", f.pos, true), "but a call for help is let in")
	var p := fv.mouths[1].player
	_check(p.bus == SoundBank.BUS_VOICE and p.volume_db < -3.0, "on the voice's slider, softly (%.1f dB)" % p.volume_db)
	# A take of a throat does not come twice within again_s.
	_quiet()
	var last := {}
	var soonest := INF
	for i in 400:
		fv.now += 1.0
		for m: FolkVoices.Mouth in fv.mouths:
			m.left = 0.0
		if fv.utter(_who(9), "The barley is late again.", f.pos):
			var key := "%s:%d" % [fv.said.back()["name"], fv.said.back()["take"]]
			soonest = minf(soonest, fv.now - float(last.get(key, -1e9)))
			last[key] = fv.now
	_check(soonest >= 25.0 and last.size() >= 5, "one man for 400 s: no phrase twice within %.0f s, %d phrases" % [soonest, last.size()])
	fv._spoken.clear()                                    # planted: a man who does not remember what he said
	var a := fv.take_for(fv.throat_of(9, "hearthfolk", "m", "adult"), "talk", 4)
	fv._spoken.clear()
	_check(a == fv.take_for(fv.throat_of(9, "hearthfolk", "m", "adult"), "talk", 4), "planted: without a memory the same phrase comes at once again")


func _never_over_speech() -> void:
	_quiet()
	fv.utter(_who(1), "Good day to you, and mind the step there.", f.pos + Vector3(2, 1.5, 0))
	var left := fv.mouths[0].left if fv.mouths[0].left > 0.0 else fv.mouths[1].left
	f.talking = true
	var t := 0.0
	while fv.sounding() and t < 5.0:
		fv.tick(0.016, f)
		t += 0.016
	_check(t < 0.2 and left > 0.5, "a talk opens: who muttered is silent after %.2f s (he had %.2f s to go)" % [t, left])
	_check(not fv.utter(_who(2), "Good day.", f.pos) and not fv.chat(_who(2), f.pos), "while it is open nobody mutters")
	f.talking = false
	_quiet()
	var desk := ws.layer(&"mix")
	fv.utter(_who(5), "Good day.", f.pos)
	_check(desk.call(&"_speech_heard") == false, "music and birds do not make room for a mutter")
	_quiet()
	# It ends at its take's end and does not run into the next one.
	fv.utter(_who(5), "Aye.", f.pos + Vector3(1, 1, 0))
	var s := float(fv.said.back()["s"])
	var gone := 0.0
	while fv.sounding() and gone < 6.0:
		fv.tick(1.0 / 60.0, f)
		gone += 1.0 / 60.0
	_check(absf(gone - s) < 0.05, "he falls silent when his phrase is done: %.2f s of %.2f s" % [gone, s])


func _the_old_formula() -> void:
	_quiet()
	var ma := MaterialAudio.new()
	bank.bridge_material_audio(ma)
	bank.clear_slot_logs()
	var n := fv.said.size()
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	_check(fv.said.size() == n + 1 and bank.captions_for_slot(0).size() == 1, "MaterialAudio's line is a voice made beforehand, and its words are shown once: %d" % bank.captions_for_slot(0).size())
	_check(not bank._voice_player.playing, "nothing is made by formula in the frame that asks")
	_quiet()
	bank.bark_fn = Callable()                             # planted: the old way
	var t0 := Time.get_ticks_usec()
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	var old_us := Time.get_ticks_usec() - t0
	bank.bark_fn = fv._old_bark
	t0 = Time.get_ticks_usec()
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Key's on the peg.")
	var new_us := Time.get_ticks_usec() - t0
	_check(new_us * 4 < old_us, "a bark costs %d us; planted: by formula %d us" % [new_us, old_us])
	bank.unbridge_material_audio(ma)


# ---- who calls ------------------------------------------------------------------------------------------------------

func _gate(host: Host) -> void:
	_quiet()
	var ai := AiDirector.new()
	host.ai_director = ai
	host.add_child(ai)
	ai.set_process(false)
	ai.gate = AmbientBarkGate.new(7)
	ws.host = host
	fv._listen()
	var n := fv.said.size()
	bank.clear_slot_logs()
	_check(ai.gate.say("Hobb Ironhand", "Mind the sparks.", {"speaker_pos": Vector3(3, 0, 0), "listener_pos": Vector3.ZERO}), "the gate lets a bark through")
	_check(fv.said.size() == n + 1 and int(fv.said.back()["id"]) == FolkVoices._name_id("Hobb Ironhand"), "and it is voiced, once")
	_check(bank.captions_for_slot(0).is_empty(), "the voice writes nothing: the words are the gate's")
	_check(not ai.gate.say("Hobb Ironhand", "Mind the sparks.", {"speaker_pos": Vector3(3, 0, 0), "listener_pos": Vector3.ZERO}) and fv.said.size() == n + 1, "a line the gate keeps back is not voiced")
	ws.host = null
	host.ai_director = null
	ai.free()
	await process_frame


func _inn() -> void:
	var h := RoomHost.new()
	root.add_child(h)
	h.bubble = Room.new()
	h.add_child(h.bubble)
	h.bubble.store = PersonStore.new()
	var sid := h.bubble.store.add_person({"name": "Marta", "first": "Marta", "sex": "f", "age_band": "elder"})
	var w2 := WorldSound.mount(h, bank, null, 7, 0, [&"voices"] as Array[StringName])
	w2.set_process(false)
	w2.host = null
	var v2 := w2.layer(&"voices") as FolkVoices
	v2._listen()
	v2._want("hearthfolk")
	while not v2._asked.is_empty():
		v2._collect()
		await process_frame
	h.bubble.bark_shown.emit(sid, "*wipes a mug*", 20, Vector3(1, 1.7, 0))
	_check(v2.said.is_empty(), "wiping a mug is no word")
	h.bubble.bark_shown.emit(sid, "Ale's fresh tonight.", 20, Vector3(1, 1.7, 0))
	_check(v2.said.size() == 1 and String(v2.said[0]["name"]) == "vo_hearthfolk_old_woman", "the inn's Marta mutters as an old woman: %s" % [v2.said.map(func(r: Dictionary) -> String: return r["name"])])
	h.free()
	await process_frame


func _cost() -> void:
	_quiet()
	var worst := 0
	var sum := 0
	for i in 60:
		_quiet()
		var t0 := Time.get_ticks_usec()
		fv.utter(_who(i), "The barley is late again this year.", f.pos + Vector3(2, 1, 0))
		var us := Time.get_ticks_usec() - t0
		worst = maxi(worst, us)
		sum += us
	var t1 := Time.get_ticks_usec()
	for i in 2000:
		fv.tick(0.001, f)
	var frame := float(Time.get_ticks_usec() - t1) / 2000.0
	var bytes := 0
	for v: Dictionary in fv.throats["hearthfolk"]:
		bytes += int(v["bytes"])
	print("  cost: a mutter begins in %.0f us (worst %d), a frame %.1f us, a people in memory %d KiB" % [sum / 60.0, worst, frame, bytes / 1024])
	_check(sum / 60.0 < 1500.0 and frame < 40.0 and bytes < 800 * 1024, "it costs little")
