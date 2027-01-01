extends SceneTree
## The sounds of deeds (game/audio/deed_sounds.json, tools/audio_synth/deed_sounds.py) as the game takes them in.
##   DS1  every row has its file, as long as the row says; loops go round, the rest end; a base name picks among its takes
##   DS2  play_deed says what was played, at the pitch asked for, no nearer or farther than asked
##   DS3  LoopVoice begins at its thing and goes with it, ends over 40 ms and not in one frame, and is gone after leave()
##   DS4  a shove is heard as a shield's face or as two palms, by what is on his arm, once, at the body it meets, and never as
##        the sword in his other hand; a blow of the sword still is (planted: a shove that is told as a swing is heard as the sword)
##   DS5  a hold on a rung is heard by what the rung is of; a slide goes on until it ends
##   DS6  the journal's card: begun, moved, done and lost each ask for a sound of their own, without a place, a second at the most
##   DSP  planted: a name without a file, and a voice cut in one frame, are caught
##   godot --headless --path game --script res://audio/tests/test_deed_sounds.gd

const MANIFEST := "res://audio/deed_sounds.json"

var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


## What is wrong with a row ("" nothing).
func _wrong(bank: SoundBank, row: Dictionary) -> String:
	var got := bank.resolve_stream_info(StringName(String(row["name"])))
	if String(got["source"]) != "disk":
		return "%s has no file" % row["name"]
	var st := got["stream"] as AudioStreamOggVorbis
	if st == null or absf(st.get_length() - float(row["seconds"])) > 0.03:
		return "%s is %.2f s, not %.2f" % [row["name"], st.get_length() if st != null else -1.0, float(row["seconds"])]
	if st.loop != (String(row["kind"]) == "loop"):
		return "%s: loop %s" % [row["name"], st.loop]
	return ""


## The frames a voice takes from whole to silent.
func _frames_out(v: LoopVoice) -> int:
	v.hold(false)
	var n := 0
	while v.playing and n < 60:
		v._process(1.0 / 60.0)
		n += 1
	return n


## Two men a pace apart, the one shoves the other. Returns the cues heard at the hit.
func _shoves(bank: SoundBank, bridge: WorldAudioBridge) -> void:
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true
	arena.add_child(host)
	var a := RigWorld.spawn_actor(arena, arena.ground(60, 86, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", 9301)
	var b := RigWorld.spawn_actor(arena, arena.ground(60, 72, 0.5), 0.0, arena.mat, arena.glow, RigParts.villager(RigWorld.look(1)), &"blade", 9302)
	host.join_player(a, 0)
	host.join_player(b, 1)
	bridge.attach_actor(a, "humanoid", "flesh")
	bridge.attach_actor(b, "humanoid", "flesh")
	for i in 12:
		host.step(1.0 / 60.0)
		await physics_frame
	for board: bool in [false, true]:
		var on := a.rig.held(&"weapon_l")
		if board and on == null:
			on = WeaponKit.make_shield("heater")
			on.set_meta(&"shield_kind", "heater")
			a.rig.hold(&"weapon_l", on)
		b.global_position = a.global_position + a.global_basis.z * 0.95
		b.fsm.state = ActionFSM.State.IDLE
		b.vitals.reset()
		a.vitals.reset()
		bridge.clear_event_log()
		a.command(&"shove")
		for i in 40:
			host.step(1.0 / 60.0)
			await physics_frame
		var heard := bridge.event_log().filter(func(r: Dictionary) -> bool: return r["category"] == &"deed" and String(r.get("cue", "")).begins_with("shove"))
		var sword := bridge.event_log().filter(func(r: Dictionary) -> bool: return r["category"] == &"hit")
		var want := "shove_board" if board else "shove_hands"
		_ok("DS4", heard.size() == 1 and String(heard[0]["cue"]) == want and (heard[0]["pos"] as Vector3).distance_to(b.global_position) < 1.8 and sword.is_empty(),
			"%s: %s, %d times a blade in him" % ["with a shield" if board else "bare armed", heard.map(func(r: Dictionary) -> String: return String(r["cue"])), sword.size()])
	bridge.clear_event_log()
	b.last_hit = {"kind": &"swing", "family": &"blade", "attacker": a, "point": b.global_position}
	b.noise.emit(&"hit_torso", b.global_position)
	_ok("DS4", bridge.event_log().any(func(r: Dictionary) -> bool: return r["category"] == &"hit") and not bridge.event_log().any(func(r: Dictionary) -> bool: return r["category"] == &"deed"), "planted: told as a swing it is heard as the blade")
	bridge.clear_event_log()
	for of: String in ["iron", "wood", "rope"]:
		a.noise.emit(StringName("rung_" + of), a.global_position)
	var held := bridge.event_log().map(func(r: Dictionary) -> String: return String(r["cue"]))
	_ok("DS5", held == ["rung_iron", "rung_wood", "rope_grip"], "a hold on iron, wood and rope: %s" % [held])
	bridge.clear_event_log()
	a.emit_anim_event(&"earth_struck", {"point": a.global_position})
	a.emit_anim_event(&"earth_left", {"point": a.global_position})
	a.emit_anim_event(&"swing", {})
	held = bridge.event_log().map(func(r: Dictionary) -> String: return String(r["cue"]))
	_ok("DS5", held == ["earth_bites", "earth_lets_go"], "a blow into the ground and out of it, and no other beat: %s" % [held])
	a.noise.emit(&"slide_on", a.global_position)
	for i in 8:
		await process_frame
	var v := a.get_node_or_null(^"Loop_ladder_slides") as LoopVoice
	var going := v != null and v.playing
	a.noise.emit(&"slide_off", a.global_position)
	var still := v != null and is_instance_valid(v) and v.playing
	for i in 30:
		await process_frame
	_ok("DS5", going and still and not is_instance_valid(v), "he slides, and it ends over a few frames")
	bridge.detach_all()
	arena.queue_free()


## What the cards of a task ask for: kind -> cue. (ui/hud/task_card.gd: begun | moved | done | lost; the host asks for "task_<kind>".)
func _cards(bank: SoundBank, bridge: WorldAudioBridge) -> void:
	var got := {}
	var long := 0.0
	for kind: String in ["begun", "moved", "done", "lost"]:
		var r := bridge.on_ui_event(StringName("task_" + kind), 0)
		got[String(r.get("cue", ""))] = bool(r.get("ok", false)) and String(r.get("source", "")) == "disk"
		long = maxf(long, (bank.resolve_stream_info(StringName("task_" + kind))["stream"] as AudioStream).get_length())
	_ok("DS6", got.size() == 4 and got.values().all(func(b: bool) -> bool: return b) and not got.has("ui_click") and long <= 1.0, "four kinds, four sounds of their own, %.2f s the longest: %s" % [long, got.keys()])
	_ok("DSP", String(bridge.on_ui_event(&"task_forgotten", 0).get("cue", "")) not in got, "planted: a kind nobody made a sound for gets none of these")


func _run() -> void:
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var rows: Array = (JSON.parse_string(FileAccess.get_file_as_string(MANIFEST)) as Dictionary)["sounds"]
	_ok("DS1", bank.add_manifest(MANIFEST) == rows.size(), "%d cues are taken in" % rows.size())
	var bad: Array = rows.map(func(r: Dictionary) -> String: return _wrong(bank, r)).filter(func(s: String) -> bool: return s != "")
	_ok("DS1", bad.is_empty(), "each has its file: %s" % [bad])
	var heard := {}
	for i in 24:
		heard[bank.resolve_stream_info(&"axe_tree", 1, 0, i)["resolved_name"]] = true
	_ok("DS1", heard.size() == 3, "the axe has %d sounds in 24 blows" % heard.size())
	var valley := FileAccess.get_file_as_string("res://scenes/valley/living_valley.gd")
	_ok("DS1", valley.contains("\"deed_sounds\""), "the living valley takes the manifest in")

	var bridge := WorldAudioBridge.new()
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 1)
	var r := bridge.play_deed(&"tree_goes", Vector3(3, 0, 0), 0, 0.82, 0.0, 90.0, 0.0)
	var p: AudioStreamPlayer3D = bank._pool_3d[int(r["player_index"])]
	_ok("DS2", bool(r["ok"]) and r["category"] == &"deed" and r["cue"] == &"tree_goes" and is_equal_approx(p.pitch_scale, 0.82) and p.max_distance == 90.0 and p.global_position.is_equal_approx(Vector3(3, 0, 0)),
		"pitch %.2f, heard to %.0f m" % [p.pitch_scale, p.max_distance])

	var hand := Node3D.new()
	root.add_child(hand)
	var v := LoopVoice.at(hand, bank, &"ladder_slides", 12.0)
	v.set_process(false)
	for i in 6:
		v._process(1.0 / 60.0)
	hand.global_position = Vector3(0, 5, 0)
	_ok("DS3", v.playing and v.share == 1.0 and v.global_position.y == 5.0, "it plays where the hand is")
	var out := _frames_out(v)
	_ok("DS3", out >= 2 and out <= 4, "it ends in %d frames of a 60th" % out)
	v.hold(true)
	v._process(1.0 / 60.0)
	_ok("DS3", v.playing, "and begins again")
	v.leave()
	v.hold(true)
	for i in 5:
		v._process(1.0 / 60.0)
	_ok("DS3", v.is_queued_for_deletion(), "after leave() it is gone, whatever is asked of it")

	_cards(bank, bridge)
	await _shoves(bank, bridge)
	_ok("DSP", _wrong(bank, {"name": "tree_sings", "kind": "sfx", "seconds": 1.0}) != "", "a name without a file is caught: %s" % _wrong(bank, {"name": "tree_sings", "kind": "sfx", "seconds": 1.0}))
	var cut := LoopVoice.at(hand, bank, &"ladder_slides", 12.0)
	cut.set_process(false)
	cut.fade_s = 0.0
	for i in 3:
		cut._process(1.0 / 60.0)
	_ok("DSP", _frames_out(cut) < 2, "a voice cut in one frame is caught")
	print("SUMMARY: %d passed, %d failed" % [_pass, _fail])
	for n: Node in [bridge, bank, hand]:
		n.queue_free()
	await process_frame
	quit(_fail)
