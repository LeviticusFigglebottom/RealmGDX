extends SceneTree
## What a dungeon's great moment says with `sounded` is heard, and nobody has to hang it on by hand.
##   MH1  each kind's word goes to the bridge of the scene as its row "moment.<kind>.<what>", where it happens (planted: the signal not
##        connected, and nothing is heard)
##   MH2  a word without a row, a scene without a bridge, a place nowhere: silence and no error
##   MH3  every word the scripts say has its row in data/audio/deeds.json and its file (said as NOT CHECKED while the rows are not in the tree)
##   godot --headless --path game --script res://world/dungeons/db/tests/test_site_moments_heard.gd

const DIR := "res://world/dungeons/db/"
const KINDS := {"graves": "site_moments_live.gd", "gallery": "moment_gallery.gd", "water": "moment_water.gd"}


class Scene extends Node3D:
	var audio_bridge: WorldAudioBridge = null


var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, got := "") -> void:
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if c or got == "" else ": " + got])
	_pass += int(c)
	_fail += int(not c)


static func words_of(file: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("sounded\\.emit\\(([^,]+),")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	for hit: RegExMatch in re.search_all(FileAccess.get_file_as_string(DIR + file)):
		for w: RegExMatch in word.search_all(hit.get_string(1).replace("== \"plate\"", "")):
			if not out.has(w.get_string(1)):
				out.append(w.get_string(1))
	return out


func _node(sd: ValleySiteDungeons, kind: String, hung := true) -> Node3D:
	var n := (load(DIR + KINDS[kind]) as GDScript).new() as Node3D
	n.set(&"sd", sd)
	n.set(&"m", {"kind": kind})
	if hung:
		n.connect(&"sounded", Callable(n, &"_heard"))
	return n


func _asked(br: WorldAudioBridge) -> Array:
	return br.event_log().filter(func(r: Dictionary) -> bool: return r.get("category") == &"deed").map(func(r: Dictionary) -> String: return String(r.get("cue", "")))


func _run() -> void:
	var scene := Scene.new()
	root.add_child(scene)
	var bank := SoundBank.new()
	scene.add_child(bank)
	bank.setup()
	var br := WorldAudioBridge.new()
	br.auto_tick = false
	scene.add_child(br)
	br.setup(bank, null, 0, 7)
	scene.audio_bridge = br
	var world := Node3D.new()
	scene.add_child(world)
	var sd := ValleySiteDungeons.new(world)
	var rows: Dictionary = br._deeds
	var own := {}
	for k: String in rows:
		if k.begins_with("moment."):
			own[k] = rows[k]

	var at := Vector3(3, 1, 4)
	for kind: String in KINDS:
		rows["moment.%s.proof" % kind] = ["proof_of_%s" % kind, 0.0, 30.0]
		var n := _node(sd, kind)
		n.emit_signal(&"sounded", "proof", at)
		var last: Dictionary = br.event_log()[-1] if not br.event_log().is_empty() else {}
		_ok(last.get("cue") == StringName("proof_of_%s" % kind) and (last.get("pos", Vector3.INF) as Vector3).is_equal_approx(at), "MH1 %s: its word is heard where it happens" % kind, str(last).left(200))
		n.free()
	var deaf := _node(sd, "graves", false)
	var before := _asked(br).size()
	deaf.emit_signal(&"sounded", "proof", at)
	_ok(_asked(br).size() == before, "MH1 planted: a signal nobody listens to is not heard")
	deaf.free()

	var n2 := _node(sd, "graves")
	n2.emit_signal(&"sounded", "no_such_word", at)
	n2.emit_signal(&"sounded", "proof", Vector3.INF)
	scene.audio_bridge = null
	n2.emit_signal(&"sounded", "proof", at)
	_ok(_asked(br).size() == before, "MH2 no row, nowhere, no bridge: silence")
	n2.free()

	if own.is_empty():
		print("  [NOT CHECKED] MH3: no row moment.* in data/audio/deeds.json yet (they come with claude/cloud-au-peoples)")
	else:
		bank.add_manifest("res://audio/moment_sounds.json")
		bank.add_manifest("res://audio/deed_sounds.json")
		var bad: Array[String] = []
		var count := 0
		for kind: String in KINDS:
			var words := words_of(String(KINDS[kind]))
			count += words.size()
			for w: String in words:
				var key := "moment.%s.%s" % [kind, w]
				if not own.has(key) or String(bank.resolve_stream_info(StringName(String((own[key] as Array)[0])))["source"]) != "disk":
					bad.append(key)
		_ok(bad.is_empty() and count >= 12, "MH3 all %d words have a row and a file" % count, str(bad))
	scene.queue_free()
	await process_frame
	print("SUMMARY passed=%d failed=%d" % [_pass, _fail])
	quit(int(_fail > 0))
