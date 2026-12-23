extends SceneTree
## A long war journey, saved, read by other eyes, loaded and compared: a write is checked by its lengths and checksums only
## (SaveGame.read_envelope `keep` false), so our own encoder writing bad JSON must be seen here, on the largest save we have.
##   LW1  "A Land at War" from New Journey, thirty days on, six nights: the save is a large one (over 20 MB)
##   LW2  every JSON part of the file parses with the engine's own parser and with our strict one
##   LW3  the file holds what the session held when it was asked for, part by part, byte for byte
##   LW4  F9, then F5 again: the two files hold the same, part by part, but for where he stands and the rebuilt hamlet's fingerprint; the Chronicle's hash is the same
##   LW5  planted: one letter of one part bent, its checksum mended: the light check passes it, LW2's eyes do not
##   godot --headless --path game --script res://tests/saves/test_save_long_war.gd   (exit = failures)
## What a load sets anew: his place on the ground (settled onto it) and the fingerprint of the hamlet's voxels, which are
## built again for the day it is now (thirty days went by without a build).
const MAY_MOVE: Array[String] = ["/pos", "/voxel_hashes/", "/hamlet_hash"]
const LIB := preload("res://tests/saves/save_memory_lib.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	failures += int(not cond)
	print("%s %s" % ["ok  " if cond else "FAIL", what])


## Every leaf at which two decoded values differ, as "path: a | b" (the first forty).
func _diff(a: Variant, b: Variant, path: String, out: Array) -> void:
	if out.size() >= 40 or a == b:
		return
	if a is Dictionary and b is Dictionary:
		for k: Variant in a:
			if not (b as Dictionary).has(k):
				out.append("%s/%s: gone" % [path, k])
			else:
				_diff(a[k], b[k], "%s/%s" % [path, k], out)
		for k: Variant in b:
			if not (a as Dictionary).has(k):
				out.append("%s/%s: new" % [path, k])
	elif a is Array and b is Array and (a as Array).size() == (b as Array).size():
		for i in (a as Array).size():
			_diff(a[i], b[i], "%s[%d]" % [path, i], out)
	else:
		out.append("%s: %s | %s" % [path, str(a).left(60), str(b).left(60)])


## [tag/section, payload] of every JSON part of a chunk list {tag, flags, payload}.
func _json_parts(chunks: Array) -> Array:
	var out: Array = []
	for c: Dictionary in chunks:
		var fl := int(c["flags"])
		if fl & SaveGame.F_SECTIONED:
			for s: Dictionary in SaveGame.unpack_sections(c["payload"])["sections"]:
				if int(s["flags"]) & SaveGame.F_JSON:
					out.append(["%s/%d" % [c["tag"], int(s["key"])], s["payload"]])
		elif fl & SaveGame.F_JSON:
			out.append([String(c["tag"]), c["payload"]])
	return out


func _bad(parts: Array) -> Array:
	var bad: Array = []
	for r: Array in parts:
		var text := (r[1] as PackedByteArray).get_string_from_utf8()
		var j := JSON.new()
		if j.parse(text) != OK or not (j.data is Dictionary) or not bool(SaveGame.decode_json_payload(r[1])["ok"]):
			bad.append(r[0])
	return bad


func _by_tag(chunks: Array) -> Dictionary:
	var out := {}
	for c: Dictionary in chunks:
		out[String(c["tag"])] = c["payload"]
	return out


func _run() -> void:
	var p := LIB.new(self)
	if not await p.boot(OS.get_user_data_dir().path_join("long_war_%d" % OS.get_process_id()), 11, true, "war"):
		_ok(false, "LW1 New Journey reaches the valley")
		quit(1)
		return
	var v: LivingValley = p.v
	for i in 6:
		await p.save_once("rest")
	v.session.advance_world_days(30)
	await p.frames(10)
	paused = true                                     # the save and the look at the session in one still moment
	v.session.reconcile_purses()
	var res := v.action_quick_save(true)
	var gs := v.session.game_session
	var want := _by_tag(GameSession.encode_game_plan(gs._collect_game_plan()))
	var hash0 := String(gs.chronicle.call(&"state_hash"))
	var path := String(res.get("path", ""))
	var bytes := FileAccess.get_file_as_bytes(path)
	_ok(bool(res.get("ok", false)) and bytes.size() > 20 * 1048576, "LW1 thirty days and six nights into a war: the save is %.1f MB" % (bytes.size() / 1048576.0))
	var env: Dictionary = SaveGame.read_envelope(bytes, {}, true).get("envelope", {})
	var parts := _json_parts(env.get("chunks", []))
	var bad := _bad(parts)
	_ok(parts.size() >= 10 and bad.is_empty(), "LW2 %d parts parse with the engine's parser and with ours %s" % [parts.size(), str(bad)])
	var have := _by_tag(env.get("chunks", []))
	var off := want.keys().filter(func(t: String) -> bool: return not have.has(t) or have[t] != want[t])
	_ok(want.size() >= 10 and off.is_empty(), "LW3 %d parts of the session are in the file byte for byte %s" % [want.size(), str(off)])
	# --- planted, on the smallest JSON part
	var smallest: Dictionary = {}
	for c: Dictionary in env["chunks"]:
		if int(c["flags"]) & SaveGame.F_JSON and (smallest.is_empty() or (c["payload"] as PackedByteArray).size() < (smallest["payload"] as PackedByteArray).size()):
			smallest = c
	if smallest.is_empty():                           # every JSON part sits in sections: bend the end of the last one
		for c: Dictionary in env["chunks"]:
			if int(c["flags"]) & SaveGame.F_SECTIONED:
				smallest = c
	var bent := smallest.duplicate()
	var pl: PackedByteArray = (smallest["payload"] as PackedByteArray).duplicate()
	pl[pl.size() - 1] = 0x2C                            # the last "}" becomes a comma
	bent["payload"] = pl
	var chunks2: Array = (env["chunks"] as Array).map(func(c: Dictionary) -> Dictionary: return bent if c["tag"] == bent["tag"] else c)
	var b2: PackedByteArray = SaveGame.build_envelope(env["header"], chunks2).get("bytes", PackedByteArray())
	var light := bool(SaveGame.check_bytes(b2)["ok"])
	var seen := _bad(_json_parts(chunks2))
	_ok(light and seen.size() == 1, "LW5 planted: %s ends in a comma: the light check passes it, the parsers do not %s" % [bent["tag"], str(seen)])
	env = {}
	parts = []
	chunks2 = []
	b2 = PackedByteArray()
	# --- and back: loaded, and saved again in the same still moment; the two files side by side
	var ld := v.action_quick_load(true)
	var hash1 := String(v.session.game_session.chronicle.call(&"state_hash"))
	res = v.action_quick_save(true)
	env = SaveGame.read_envelope(FileAccess.get_file_as_bytes(String(res.get("path", ""))), {}, true).get("envelope", {})
	var again := _by_tag(env.get("chunks", []))
	var other: Array = []
	for t: String in have:
		if not again.has(t):
			other.append("%s gone" % t)
		elif again[t] != have[t]:
			var a := _json_parts([{"tag": t, "flags": SaveGame.F_SECTIONED if int(SaveGame.default_flags(t)) & SaveGame.F_SECTIONED else SaveGame.F_JSON, "payload": have[t]}])
			var b := _json_parts([{"tag": t, "flags": SaveGame.F_SECTIONED if int(SaveGame.default_flags(t)) & SaveGame.F_SECTIONED else SaveGame.F_JSON, "payload": again[t]}])
			for k in mini(a.size(), b.size()):
				if a[k][1] != b[k][1]:
					_diff(JSON.parse_string((a[k][1] as PackedByteArray).get_string_from_utf8()), JSON.parse_string((b[k][1] as PackedByteArray).get_string_from_utf8()), String(a[k][0]), other)
	var lost := other.filter(func(x: String) -> bool: return not MAY_MOVE.any(func(m: String) -> bool: return x.contains(m)))
	print("  differs after F9 and F5: %s" % str(other).left(1500))
	_ok(bool(ld.get("ok", false)) and bool(res.get("ok", false)) and hash1 == hash0 and lost.is_empty(),
		"LW4 loaded and saved again: the Chronicle's hash and %d parts are the same but for his place and the rebuilt hamlet's fingerprint %s" % [have.size(), str(lost).left(700)])
	paused = false
	print("SAVE LONG WAR: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(failures)
