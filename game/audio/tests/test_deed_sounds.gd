extends SceneTree
## The sounds of deeds (game/audio/deed_sounds.json, tools/audio_synth/deed_sounds.py) as the game takes them in.
##   DS1  every row has its file, as long as the row says; loops go round, the rest end; a base name picks among its takes
##   DS2  play_deed says what was played, at the pitch asked for, no nearer or farther than asked
##   DS3  LoopVoice begins at its thing and goes with it, ends over 40 ms and not in one frame, and is gone after leave()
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
