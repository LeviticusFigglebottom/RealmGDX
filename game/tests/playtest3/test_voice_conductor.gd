extends SceneTree
## Playtest 3 item E automated gate & planted-fault suite — VoiceConductor & multi-layer voice arbitration.
## Proves that SoundBank._voice_player, FolkVoices, and PeopleVoice NEVER pile up into overlapping gibberish:
##   VC1  VoiceConductor solo-locks dialogue, enforces 1-at-a-time ambient cap, 1.8 s global gap, 4.5 s per-speaker cooldown,
##        urgent callout preemption, and planted_unregulated reproduces the unregulated pile-up.
##   VC2  SoundBank._voice_player enforces max_polyphony == 1 and stops prior stream cleanly; ambient barks obey VoiceConductor.
##   VC3  WorldSound + FolkVoices + PeopleVoice: rapid 5-patron inn bark burst paces to <= 1 non-urgent bark at a time,
##        while urgent alarms break through cleanly.
##   VC4  Opening dialogue (facts.talking = true) silences FolkVoices, blocks PeopleVoice._someone_speaks, and silences every murmur.
##   VC5  Zero orphan nodes on teardown.
##
## Run:
##   godot --headless --path game --script res://tests/playtest3/test_voice_conductor.gd

var passed := 0
var failed := 0


class MockFolk extends RefCounted:
	var eid := 0
	var pos := Vector3.ZERO
	var speed_now := 0.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_WORLD_SOUND", "1")
	_run.call_deferred()


func _ok(tag: String, what: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", tag, what, (" — " + detail) if detail != "" else ""])


func _run() -> void:
	print("== Playtest 3 Item E: VoiceConductor & Overlap Arbitration ==")
	var before_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	_test_conductor_rules()
	await _test_live_soundbank_folk_people()

	await process_frame
	await process_frame
	var after_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_ok("VC5", "zero orphan nodes after VoiceConductor suite teardown", after_orphans <= before_orphans,
		"orphans=%d" % int(after_orphans - before_orphans))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passed, passed + failed, failed])
	quit(failed)


func _test_conductor_rules() -> void:
	var vc := VoiceConductor.new()
	vc.advance(10.0, false)
	var a1 := vc.request_ambient(101, 0, false)
	var a2_busy := vc.request_ambient(102, 1, false)
	var a3_gap := vc.request_ambient(102, 0, false)
	_ok("VC1", "ambient request grants first speaker, blocks concurrent overlap and global-gap rapid-fire",
		a1 and not a2_busy and not a3_gap,
		"a1=%s a2_busy=%s a3_gap=%s blocked=%s" % [a1, a2_busy, a3_gap, str(vc.blocked)])

	# Advance past global gap (2.0 s > 1.8 s) but still inside speaker cooldown (2.0 s < 4.5 s):
	vc.advance(2.0, false)
	var same_too_soon := vc.request_ambient(101, 0, false)
	var other_allowed := vc.request_ambient(102, 0, false)
	_ok("VC1", "after global gap, same speaker waits for 4.5 s cooldown while another speaker can talk",
		not same_too_soon and other_allowed,
		"same=%s other=%s" % [same_too_soon, other_allowed])

	# Urgent crime/combat callout breaks through even while ambient is busy/in gap:
	var urgent_ok := vc.request_ambient(103, 1, true)
	_ok("VC1", "urgent alarm callout bypasses ambient cooldowns when dialogue is closed", urgent_ok)

	# Dialogue open (talking = true) blocks even urgent ambient chatter and ducks crowd loop by -18 dB:
	vc.advance(10.0, true)
	var during_talk := vc.request_ambient(104, 0, true)
	_ok("VC1", "dialogue open blocks ambient chatter and requests -18 dB crowd duck",
		not during_talk and vc.crowd_loop_duck_db() <= -18.0,
		"during_talk=%s duck=%.1f dB" % [during_talk, vc.crowd_loop_duck_db()])

	# A line nobody hears spends no turn: asked, refused by the mouth (too far), and the one beside him may speak at once.
	vc.advance(10.0, false)
	var asked := vc.may_speak(301, 0, false)
	var beside := vc.may_speak(302, 0, false)
	vc.spoke(302)
	_ok("VC1", "the turn is taken by the voice that sounded, not by the asking", asked and beside and not vc.may_speak(303, 0, false))
	for sid in range(1000, 1400):
		vc.advance(2.0, false)
		vc.request_ambient(sid, 0, false)
	_ok("VC1", "who may speak again is forgotten (the list does not grow for hours)", vc.last_speaker_at.size() <= 66, "kept=%d" % vc.last_speaker_at.size())

	# Planted fault: with planted_unregulated = true, 5 rapid simultaneous speakers all pass (reproduces Playtest 3 pile-up).
	vc.planted_unregulated = true
	var pileup := 0
	for sid in range(200, 205):
		if vc.request_ambient(sid, pileup, false):
			pileup += 1
	vc.planted_unregulated = false
	_ok("VC1", "planted fault reproduces unregulated 5-voice simultaneous pile-up", pileup == 5, "pileup=%d" % pileup)


func _test_live_soundbank_folk_people() -> void:
	var host := Node.new()
	host.name = "VoiceTestHost"
	root.add_child(host)
	var bank := SoundBank.new()
	bank.name = "SoundBank"
	host.add_child(bank)
	bank.setup()
	bank._ensure_players()
	bank.bind_prefs(ClientPrefsStore.new())
	bank._prefs.set_pref(0, "audio.passing_voices", "many")      # (off by default since 31 December: then nobody could pile up)
	_ok("VC2", "SoundBank._voice_player enforces max_polyphony == 1 (never 4 simultaneous synth voices)",
		bank._voice_player != null and bank._voice_player.max_polyphony == 1,
		"max_polyphony=%d" % (bank._voice_player.max_polyphony if bank._voice_player != null else -1))

	var ws := WorldSound.mount(host, bank, null, 7, 0, [&"people", &"voices", &"mix"] as Array[StringName])
	ws.set_process(false)
	ws.host = null
	var fv := ws.layer(&"voices") as FolkVoices
	var pv := ws.layer(&"people")
	fv._want("hearthfolk")
	for _i in 40:
		if fv._asked.is_empty():
			break
		fv._collect()
		await process_frame
	pv.call(&"load_all")

	var f := SoundFacts.new(0)
	f.pos = Vector3.ZERO
	f.people = "hearthfolk"
	f.talking = false
	f.hour = 20.0
	fv.now = 10.0
	if ws.conductor != null:
		ws.conductor.now_s = 10.0

	# VC3: Simulate a 5-patron burst arriving through FolkVoices' ambient inn/gate hook within 0.05 s:
	var far_spoke := fv._ambient_utter({"id": 490, "people": "hearthfolk", "sex": "m", "age": "adult"}, "Over here!", Vector3(400.0, 1.5, 0.0), false)
	_ok("VC3", "a voice out of earshot does not silence the one beside him", not far_spoke and ws.conductor.may_speak(491, 0, false))
	var before_said := fv.said.size()
	for i in 5:
		fv._ambient_utter({"id": 500 + i, "people": "hearthfolk", "sex": "m" if i % 2 == 0 else "f", "age": "adult"}, "Ale is warm tonight.", Vector3(2.0, 1.5, 0.0), false)
	var burst_spoken := fv.said.size() - before_said
	_ok("VC3", "5-patron rapid ambient bark burst is paced to at most 1 active speaker (zero overlapping babble)",
		burst_spoken == 1, "spoken=%d/5" % burst_spoken)

	# Urgent crime shout breaks through cleanly:
	var before_urg := fv.said.size()
	var urg_ok := fv._ambient_utter({"id": 599, "people": "hearthfolk", "sex": "m", "age": "adult"}, "Murder! Guards!", Vector3(2.0, 1.5, 0.0), true)
	_ok("VC3", "urgent alarm callout breaks through during ambient playback",
		urg_ok and fv.said.size() == before_urg + 1, "urg_ok=%s" % urg_ok)

	# VC4: Open dialogue (f.talking = true) -> FolkVoices goes quiet, PeopleVoice._someone_speaks skips, and crowd loop ducks -18 dB!
	pv.ears.folk = []
	for i in 12:
		var mf := MockFolk.new()
		mf.eid = 700 + i
		mf.pos = Vector3(2.0 + 0.2 * i, 0.0, 1.0)
		pv.ears.folk.append(mf)
	pv.ears.folk_n = 12
	pv.ears.folk_wide = 12
	pv.ears.folk_at = Vector3(3.0, 0.0, 1.0)
	pv.ears.inn = {"pos": Vector3(2.0, 0.0, 2.0), "n": 9}
	f.talking = false
	var loops := func(where: StringName) -> Array:              # how loud the murmurs (or the room's) stand after three seconds there
		f.place = where
		for _k in 60:
			ws.facts = f
			pv.call(&"tick", 0.05, f)
			fv.tick(0.05, f)
		return (pv._loops as Array).map(func(l: Dictionary) -> float: return float(l["lin"]))
	var room_open := float(loops.call(SoundFacts.INSIDE)[1])
	var street_open := float(loops.call(SoundFacts.TOWN)[0])

	f.talking = true
	var pv_voices_before: int = (pv.said as Array).filter(func(r: Dictionary) -> bool: return r["cls"] == &"voice").size()
	pv._voice_at = 0.0
	var street_talk := float(loops.call(SoundFacts.TOWN)[0])
	var pv_voices_after: int = (pv.said as Array).filter(func(r: Dictionary) -> bool: return r["cls"] == &"voice").size()
	f.talking = false
	loops.call(SoundFacts.INSIDE)
	f.talking = true
	var room_talk := float(loops.call(SoundFacts.INSIDE)[1])
	var fv_talk_blocked := not fv._ambient_utter({"id": 601, "people": "hearthfolk", "sex": "f", "age": "adult"}, "Hello.", Vector3(2.0, 1.5, 0.0), false)
	_ok("VC4", "dialogue open silences FolkVoices, stops PeopleVoice babble, and every murmur falls silent",
		not fv.sounding() and fv_talk_blocked and pv_voices_after == pv_voices_before and street_open > 0.01 and room_open > 0.01 and street_talk == 0.0 and room_talk == 0.0,
		"fv_sounding=%s blocked=%s pv_babble=%d->%d street=%.3f->%.3f room=%.3f->%.3f" % [fv.sounding(), fv_talk_blocked, pv_voices_before, pv_voices_after, street_open, street_talk, room_open, room_talk])

	# VC5: the neighbours' babble. (Above, twelve people make a crowd loop, and with a loop nobody is picked out: nothing was asked there.)
	var babble := func(talks: bool) -> int:
		f.talking = talks
		ws.facts = f
		pv.facts = f
		ws.conductor.talking = talks
		var was: int = (pv.said as Array).size()
		for k in 40:
			pv.now += 9.0
			ws.conductor.now_s = pv.now
			for m: Object in fv.mouths:
				m.set(&"left", 0.0)
			pv._someone_speaks({"laugh_in": 1, "throats": 36})
		return (pv.said as Array).size() - was
	# The talk first: a few voices fill every player there is, and then it would be still without any rule.
	var still: int = babble.call(true)
	var loud: int = babble.call(false)
	_ok("VC5", "while somebody talks with him no neighbour laughs or babbles; after it, they do", loud > 0 and still == 0, "%d in the talk, %d after" % [still, loud])

	host.free()
	await process_frame
