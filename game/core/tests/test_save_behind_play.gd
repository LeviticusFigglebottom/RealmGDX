extends SceneTree
## P1 perf: a save's JSON and checksums are made faster (same bytes as the way they were, kept below), and an autosave is
## written on a worker behind play:
##   godot --headless --path game --script res://core/tests/test_save_behind_play.gd
var checks := 0
var failures := 0


class Notes extends RefCounted:
	var d := {"lines": []}

	func save_chunk_tag() -> String:
		return "NOTB"

	func to_dict(_slot: int) -> Dictionary:
		return d                    # its own dictionary, not a copy: what a careless subsystem would hand over

	func from_dict(_slot: int, v: Variant) -> Dictionary:
		d = v
		return {"ok": true, "error": ""}


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func _initialize() -> void:
	_encoding()
	_checksum()
	_behind_play()
	print("SAVE BEHIND PLAY: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _encoding() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var same := 0
	var bad := 0
	var first := ""
	for n in 600:
		var v: Variant = _any(rng, 0)
		for tag: bool in [false, true]:
			var a := _old_enc(v, tag)
			var b := RealmRng.encode_json_safe_checked(v, tag)
			var ok: bool = bool(a["ok"]) == bool(b["ok"])
			if ok and bool(a["ok"]):
				ok = _old_str(a["value"]) == RealmRng.canonical_json(v, tag) and a["value"] == b["value"]
			elif ok:
				bad += 1
				ok = String(b["error"]).left(12) == String(a["error"]).left(12)
			same += int(ok)
			if not ok and first == "":
				first = str(v).left(200) + " | " + str(a["error"]) + " | " + str(b["error"])
	_ok(same == 1200 and bad > 20 and bad < 1000, "S1 1200 random values: the same JSON as before, and the same %d refused %s" % [bad, first])
	var hex := 0
	for n2 in 400:
		var x: int = [0, 1, -1, 255, RealmRng.INT64_MAX, RealmRng.INT64_MIN][n2] if n2 < 6 else ((rng.randi() << 32) | rng.randi()) >> rng.randi_range(0, 60)
		hex += int(RealmRng.to_hex64(x) == "%08x%08x" % [RealmRng.ushr(x, 32) & 0xFFFFFFFF, x & 0xFFFFFFFF] and int(RealmRng.from_hex64(RealmRng.to_hex64(x))["value"]) == x)
	_ok(hex == 400, "S1 64-bit numbers as 16 letters, there and back (%d of 400)" % hex)
	var deep: Array = []
	for _i in 200:
		deep = [deep]
	_ok(not bool(RealmRng.encode_json_safe_checked(deep)["ok"]) and not bool(RealmRng.canonical_json_checked(deep)["ok"]), "S1 a value nested 200 deep is refused")


func _any(rng: RandomNumberGenerator, depth: int) -> Variant:
	match rng.randi_range(0, 15 if depth < 4 else 10):
		0: return null
		1: return rng.randf() < 0.5
		2: return rng.randi_range(-5000, 5000)
		3: return (rng.randi() << 32) | rng.randi()
		4: return rng.randf_range(-1e6, 1e6)
		5: return -0.0 if rng.randf() < 0.5 else (float(rng.randi_range(-9, 9)) if rng.randf() < 0.97 else NAN)
		6: return _word(rng)
		7: return StringName(_word(rng))
		8: return PackedInt64Array([rng.randi(), (rng.randi() << 32) | rng.randi(), -3])
		9: return PackedByteArray([rng.randi() & 255, 0]) if rng.randf() < 0.5 else PackedInt32Array([-7, rng.randi() >> 2])
		10: return PackedFloat32Array([rng.randf(), 1.0]) if rng.randf() < 0.5 else (PackedStringArray([_word(rng), ""]) if rng.randf() < 0.97 else Vector3.ZERO)
		11, 12:
			var a: Array = []
			for _i in rng.randi_range(0, 6):
				a.append(_any(rng, depth + 1))
			return a
	var d := {}
	for _i2 in rng.randi_range(0, 7):
		var k: Variant = _word(rng)
		d[StringName(k) if rng.randf() < 0.2 else (k if rng.randf() < 0.995 else 4)] = _any(rng, depth + 1)
	return d


func _word(rng: RandomNumberGenerator) -> String:
	var s := ""
	for _i in rng.randi_range(0, 9):
		s += ["a", "Z", "0", " ", "\"", "\\", "\n", "\t", char(1), char(31), char(127), "/", "\u00e9", "\u6587", char(0x1F600), "$i64", "\r", char(8), char(12)][rng.randi_range(0, 18)]
	return s


func _checksum() -> void:
	SaveGame.spec_of("PLYR")              # makes the tables
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var good := 0
	for n: int in [SaveGame.CRC_NATIVE_FROM - 1, SaveGame.CRC_NATIVE_FROM, SaveGame.CRC_NATIVE_FROM + 1, 65537, 400001]:
		var b := PackedByteArray()
		b.resize(n)
		for i in n:
			b[i] = rng.randi() & (255 if n % 2 == 1 else 3)
		var c := 0xFFFFFFFF
		for x: int in b:
			c = (SaveGame._crc_table[(c ^ x) & 0xFF] ^ ((c >> 8) & 0x00FFFFFF)) & 0xFFFFFFFF
		good += int(SaveGame.crc32(b) == (c ^ 0xFFFFFFFF) & 0xFFFFFFFF)
	_ok(good == 5, "S2 the checksum is the same by the table and by the gzip trailer (%d of 5 sizes)" % good)


func _behind_play() -> void:
	var dir := OS.get_user_data_dir().path_join("save_behind_play_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var gs := GameSession.new()
	gs.world_id = "behind-play"
	gs.slots.join(1, 0, 0)
	var notes := Notes.new()
	for i in 4000:
		notes.d["lines"].append({"n": i, "text": "line %d" % i})
	gs.register_subsystem("notes", notes)
	var am := AutosaveManager.new(null, dir, true)
	var done: Array = []
	am.autosave_completed.connect(func(r: Dictionary) -> void: done.append(r))
	# the same save, once in the open and once behind play
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"force": true, "wallclock_unix": 5})
	var a := am.flush_pending(gs, {"force": true})
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"force": true, "wallclock_unix": 5})
	var b := am.flush_pending(gs, {"force": true, "background": true})
	(notes.d["lines"] as Array).clear()              # play goes on
	notes.d["lines"].append({"n": -1, "text": "later"})
	_ok(bool(a.get("saved", false)) and bool(b.get("started", false)) and not bool(b["saved"]) and am.is_in_flight(), "S3 the second save is under way when the call returns")
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"force": true})
	var c := am.flush_pending(gs, {"force": true, "background": true})
	_ok(bool(c.get("deferred", false)) and String(c.get("reason", "")) == "in_flight" and am.has_pending(), "S3 a third waits for it, and is not lost")
	var t0 := Time.get_ticks_msec()
	while not am.poll() and Time.get_ticks_msec() - t0 < 20000:
		OS.delay_msec(5)
	_ok(done.size() == 2 and not am.is_in_flight() and int(done[1]["serial"]) == int(done[0]["serial"]) + 1 and int(done[1]["ring_index"]) == 1, "S3 it is announced once, in the next place of the ring with the next number")
	var ea := SaveGame.validate_file(String(done[0]["path"]))
	var eb := SaveGame.validate_file(String(done[1]["path"]))
	var ja: Dictionary = (((ea["envelope"] as Dictionary)["chunks_by_tag"] as Dictionary)["NOTB"] as Dictionary)
	var jb: Dictionary = (((eb["envelope"] as Dictionary)["chunks_by_tag"] as Dictionary)["NOTB"] as Dictionary)
	_ok(bool(ea["ok"]) and bool(eb["ok"]) and ja["payload"] == jb["payload"], "S3 it holds the moment it was asked for, not what happened while it was written")
	# a load asked for while a save is being written gets that save
	var d := am.flush_pending(gs, {"force": true, "background": true})
	var gs2 := GameSession.new()
	var notes2 := Notes.new()
	gs2.register_subsystem("notes", notes2)
	var am2 := AutosaveManager.new(null, dir, true)
	var lr := am2.load_latest_good(gs2, "behind-play")
	_ok(bool(d.get("started", false)) and bool(lr.get("ok", false)) and (notes2.d["lines"] as Array).size() == 1 and not am.is_in_flight(), "S4 a load waits for the save under way and reads it (%s)" % str(lr.get("error", "")))
	# and a quicksave in the open comes after it, never into it
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"force": true})
	am.flush_pending(gs, {"force": true, "background": true})
	var q := am.save_quicksave(gs, "quick", {"force": true})
	_ok(bool(q.get("saved", false)) and done.size() == 5 and int(done[4]["serial"]) == int(done[3]["serial"]) + 1, "S4 a quicksave finishes the save under way first")
	# a save that cannot be written says so
	var failed: Array = []
	am.autosave_failed.connect(func(tr: String, e: String) -> void: failed.append([tr, e]))
	notes.d["bad"] = NAN
	am.request_autosave(AutosaveManager.TRIGGER_TRAVEL, {"force": true})
	am.flush_pending(gs, {"force": true, "background": true})
	am.settle()
	_ok(failed.size() == 1 and done.size() == 5 and not am.is_in_flight(), "S5 a save that fails behind play is reported (%s)" % str(failed))
	var left := 0
	for f: String in DirAccess.get_files_at(dir.path_join("behind-play")):
		left += int(f.ends_with(SaveGame.TMP_SUFFIX))
	_ok(left == 0, "S5 no scratch file stays behind (%d)" % left)


# ---- the encoder as it was (7a920fb5), for S1

static func _old_enc(v: Variant, tag_all_ints: bool = false, depth: int = 0) -> Dictionary:
	if depth > 128:
		return {"ok": false, "value": null, "error": "JSON nesting depth exceeded"}
	if v == null or v is bool:
		return {"ok": true, "value": v, "error": ""}
	if v is String or v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	if v is int:
		var iv := int(v)
		if not tag_all_ints and iv >= -RealmRng.MAX_JSON_SAFE_INT and iv <= RealmRng.MAX_JSON_SAFE_INT:
			return {"ok": true, "value": iv, "error": ""}
		return {"ok": true, "value": {RealmRng.I64_TAG: RealmRng.to_hex64(iv)}, "error": ""}
	if v is float:
		var fv := float(v)
		if not is_finite(fv):
			return {"ok": false, "value": null, "error": "NaN/Inf is not allowed in a save payload"}
		return {"ok": true, "value": fv, "error": ""}
	if v is PackedByteArray:
		var out_b: Array = []
		for x: int in (v as PackedByteArray):
			out_b.append({RealmRng.I64_TAG: RealmRng.to_hex64(x)} if tag_all_ints else x)
		return {"ok": true, "value": out_b, "error": ""}
	if v is PackedInt32Array:
		var out_i32: Array = []
		for x: int in (v as PackedInt32Array):
			out_i32.append({RealmRng.I64_TAG: RealmRng.to_hex64(x)} if tag_all_ints else x)
		return {"ok": true, "value": out_i32, "error": ""}
	if v is PackedInt64Array:
		var out_i64: Array = []
		for x: int in (v as PackedInt64Array):
			if not tag_all_ints and x >= -RealmRng.MAX_JSON_SAFE_INT and x <= RealmRng.MAX_JSON_SAFE_INT:
				out_i64.append(x)
			else:
				out_i64.append({RealmRng.I64_TAG: RealmRng.to_hex64(x)})
		return {"ok": true, "value": out_i64, "error": ""}
	if v is PackedFloat32Array:
		var out_f32: Array = []
		for x: float in (v as PackedFloat32Array):
			if not is_finite(x):
				return {"ok": false, "value": null, "error": "NaN/Inf in PackedFloat32Array"}
			out_f32.append(x)
		return {"ok": true, "value": out_f32, "error": ""}
	if v is PackedFloat64Array:
		var out_f64: Array = []
		for x: float in (v as PackedFloat64Array):
			if not is_finite(x):
				return {"ok": false, "value": null, "error": "NaN/Inf in PackedFloat64Array"}
			out_f64.append(x)
		return {"ok": true, "value": out_f64, "error": ""}
	if v is PackedStringArray:
		var out_s: Array = []
		for x: String in (v as PackedStringArray):
			out_s.append(x)
		return {"ok": true, "value": out_s, "error": ""}
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			var enc := _old_enc(item, tag_all_ints, depth + 1)
			if not bool(enc["ok"]):
				return enc
			out_a.append(enc["value"])
		return {"ok": true, "value": out_a, "error": ""}
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array[String] = []
		var seen_keys: Dictionary = {}
		for k: Variant in d.keys():
			if not (k is String or k is StringName):
				return {"ok": false, "value": null, "error": "object keys must be strings (got %s)" % type_string(typeof(k))}
			var ks_raw := String(k)
			if seen_keys.has(ks_raw):
				return {"ok": false, "value": null, "error": "duplicate stringified object key '%s'" % ks_raw}
			seen_keys[ks_raw] = true
			keys.append(ks_raw)
		keys.sort()
		var out_d: Dictionary = {}
		for ks: String in keys:
			var raw_val: Variant = d[ks] if d.has(ks) else d[StringName(ks)]
			var enc_v := _old_enc(raw_val, tag_all_ints, depth + 1)
			if not bool(enc_v["ok"]):
				return enc_v
			out_d[ks] = enc_v["value"]
		return {"ok": true, "value": out_d, "error": ""}
	return {"ok": false, "value": null, "error": "unsupported value type %s" % type_string(typeof(v))}


static func _old_str(v: Variant) -> String:
	if v == null:
		return "null"
	if v is bool:
		return "true" if v else "false"
	if v is int:
		return str(int(v))
	if v is float:
		var fv := float(v)
		if fv == 0.0:
			fv = 0.0
		var s := JSON.stringify(fv)
		if s.find(".") < 0 and s.find("e") < 0 and s.find("E") < 0:
			s += ".0"
		return s
	if v is String:
		return _old_quote(String(v))
	if v is Array:
		var parts := PackedStringArray()
		for item: Variant in (v as Array):
			parts.append(_old_str(item))
		return "[" + ",".join(parts) + "]"
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array[String] = []
		for k: Variant in d.keys():
			keys.append(String(k))
		keys.sort()
		var parts := PackedStringArray()
		for k: String in keys:
			parts.append(_old_quote(k) + ":" + _old_str(d[k]))
		return "{" + ",".join(parts) + "}"
	return _old_quote(str(v))


static func _old_quote(s: String) -> String:
	var parts := PackedStringArray()
	parts.append("\"")
	var start := 0
	var n := s.length()
	for i in n:
		var code := s.unicode_at(i)
		var esc := ""
		match code:
			0x22: esc = "\\\""
			0x5C: esc = "\\\\"
			0x08: esc = "\\b"
			0x0C: esc = "\\f"
			0x0A: esc = "\\n"
			0x0D: esc = "\\r"
			0x09: esc = "\\t"
			_:
				if code < 0x20:
					esc = "\\u%04x" % code
		if esc != "":
			if i > start:
				parts.append(s.substr(start, i - start))
			parts.append(esc)
			start = i + 1
	if start < n:
		parts.append(s.substr(start, n - start))
	parts.append("\"")
	return "".join(parts)
