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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("child="):
			_child(arg.trim_prefix("child=").split("|"))
			return
	_encoding()
	_checksum()
	_behind_play()
	_copy()
	_left_for_later()
	_ironman()
	_power_cut()
	_killed()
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


## What the worker holds is its own: nothing play does to a subsystem's data afterwards reaches it.
func _copy() -> void:
	var gs := GameSession.new()
	gs.slots.join(1, 0, 0)
	var notes := Notes.new()
	notes.d = {"packed": PackedInt64Array([1, 2, 3]), "words": PackedStringArray(["a"]), "deep": [{"in": [{"n": 1}]}], "held": null}
	gs.register_subsystem("notes", notes)
	RealmRng.hold_encoding = true
	var inner := {"purse": [100], "of": PackedInt32Array([5])}
	notes.d["held"] = RealmRng.encode_json_safe(inner, true)
	RealmRng.hold_encoding = false
	var before := GameSession.encode_game_plan(gs._collect_game_plan())
	var taken := gs.take_for_save(OS.get_user_data_dir().path_join("copy.chron.tmp"), {}, true)
	notes.d["packed"][0] = 99
	(notes.d["words"] as PackedStringArray)[0] = "z"
	notes.d["deep"][0]["in"][0]["n"] = 99
	inner["purse"][0] = 0
	inner["of"][0] = 0
	notes.d["new"] = true
	var now := GameSession.encode_game_plan(gs._collect_game_plan())
	var after := GameSession.encode_game_plan(taken["plan"])
	_ok(_payloads(before) == _payloads(after) and _payloads(now) != _payloads(before), "S6 lists, packed arrays and held values changed afterwards do not reach what was taken")


## What is left to whoever writes the save (checksums, texts, a list's saved form): the same words as made at once, of
## that moment, and made the same when asked twice.
func _left_for_later() -> void:
	var purse := {"coin": 100, "of": [1, {"deep": RealmRng.INT64_MAX}], "name": &"Marta"}
	var make := func() -> Dictionary:
		return {
			"sealed": RealmRng.sealed({"purse": purse.duplicate(true)}, "checksum_sha256"),
			"text": RealmRng.json_text(RealmRng.sealed({"purse": purse.duplicate(true)}, "checksum_sha256")),
			"live": RealmRng.sealed({"purse": purse}, "sum"),
		}
	var want := RealmRng.canonical_json(make.call())
	purse.erase("sum")
	RealmRng.hold_encoding = true
	var held: Dictionary = make.call()
	held["formed"] = RealmRng.hold({"n": 1}, func(d: Dictionary) -> void: d["n"] = int(d["n"]) + 1)
	RealmRng.hold_encoding = false
	purse["coin"] = 0
	purse["of"][1]["deep"] = 0
	var got: Dictionary = RealmRng.encode_json_safe(held)
	var again: Dictionary = JSON.parse_string(RealmRng.canonical_json(held))
	var formed: Dictionary = got["formed"]
	got.erase("formed")
	_ok(RealmRng.canonical_json(got) == want and String(got["sealed"]["checksum_sha256"]).length() == 64, "S6 checksums and texts left for the writer are the ones made at once, of that moment")
	# A state of states (the roads' and the wilds' records): each part has its own checksum or its own encoding, and the whole tags every number.
	var part := {"coin": 7, "far": RealmRng.INT64_MAX, "row": [1, 2, {"n": 3}]}
	var whole := func() -> Dictionary:
		return RealmRng.encode_json_safe({"tick": 5, "sims": {"a": RealmRng.sealed(part.duplicate(true), "checksum_sha256", true),
			"b": RealmRng.plain(RealmRng.encode_json_safe(part, true)), "c": RealmRng.plain(RealmRng.encode_json_safe(part))}}, true)
	var at_once := RealmRng.canonical_json(whole.call())
	var in_small := RealmRng.canonical_json({"b": RealmRng.plain(RealmRng.encode_json_safe(part, true))})
	RealmRng.hold_encoding = true
	var left: Dictionary = whole.call()
	var left_small := {"b": RealmRng.plain(RealmRng.encode_json_safe(part, true))}
	RealmRng.hold_encoding = false
	part["row"][2]["n"] = 0
	part["coin"] = 0
	_ok(RealmRng.canonical_json(left) == at_once and at_once.contains(RealmRng.I64_TAG) and RealmRng.canonical_json(left_small) == in_small, "S6 a state of states left for the writer is the one made at once")
	_ok(int(formed["n"]) == 2 and int(again["formed"]["n"]) == 2, "S6 a saved form is made once, however often it is read")


func _payloads(chunks: Array) -> Array:
	return chunks.map(func(c: Dictionary) -> Variant: return c["payload"])


func _notes_in(path: String) -> int:
	var v := SaveGame.validate_file(path)
	if not bool(v["ok"]):
		return -1
	var secs: Dictionary = ((v["envelope"]["chunks_by_tag"] as Dictionary)["NOTB"] as Dictionary)["decoded_sections"]
	return int(secs["0"]["notes"]["save"])


func _fresh(dir: String, world: String, iron: bool) -> Array:
	var gs := GameSession.new()
	gs.world_id = world
	gs.ironman = iron
	gs.slots.join(1, 0, 0)
	var notes := Notes.new()
	notes.d = {"save": 0, "lines": []}
	for i in 300:
		notes.d["lines"].append({"n": i, "text": "line %d" % i})
	gs.register_subsystem("notes", notes)
	return [gs, notes, AutosaveManager.new(null, dir, true)]


func _save(it: Array, n: int, kind: String, background: bool) -> Dictionary:
	(it[1] as Notes).d["save"] = n
	var am: AutosaveManager = it[2]
	am.request_autosave(AutosaveManager.TRIGGER_MANUAL_QUICK if kind == "quick" else AutosaveManager.TRIGGER_TRAVEL, {"force": true, "session": it[0]})
	return am.flush_pending(it[0], {"force": true, "background": background})


## The one file of an Ironman journey: a second save, leaving and dying while it is being written.
func _ironman() -> void:
	var dir := _dir("iron")
	var it := _fresh(dir, "iron", true)
	var am: AutosaveManager = it[2]
	_save(it, 1, "iron", false)
	var a := _save(it, 2, "iron", true)
	it[1].d["save"] = 3
	var b := am.save_on_exit(it[0], "leaving")
	var f := String(am.ironman_slot_path("iron")["path"])
	_ok(bool(a.get("started", false)) and bool(b.get("saved", false)) and _notes_in(f) == 3 and _notes_in(f + SaveGame.BAK_SUFFIX) == 2, "S7 Ironman: leaving while a save is written: both are written, in their order")
	_save(it, 4, "iron", true)
	var dead := am.on_player_death_ironman("iron")
	var left := Array(DirAccess.get_files_at(dir.path_join("iron")))
	_ok(bool(dead["ok"]) and bool(dead["archived"]) and left.size() == 1 and _notes_in(String(dead["archive_path"])) == 4 and am.is_ironman_closed("iron"), "S7 Ironman: death while a save is written archives that save and leaves nothing to go on with %s" % str(left))
	var late := _save(it, 5, "iron", true)
	am.settle()
	_ok(String(late.get("code", "")) == "ironman_closed" and DirAccess.get_files_at(dir.path_join("iron")).size() == 1, "S7 Ironman: nothing is written for the dead")
	# killed between the two halves of a swap, then dead before the next save: the leftover may not bring him back
	var it2 := _fresh(dir, "iron2", true)
	_save(it2, 1, "iron", false)
	var f2 := String((it2[2] as AutosaveManager).ironman_slot_path("iron2")["path"])
	DirAccess.copy_absolute(f2, f2 + SaveGame.TMP_SUFFIX)
	var dead2 := (it2[2] as AutosaveManager).on_player_death_ironman("iron2")
	_ok(bool(dead2["ok"]) and SaveGame.list_saves(dir.path_join("iron2"), true).is_empty() and (it2[2] as AutosaveManager).is_ironman_closed("iron2"), "S7 Ironman: a leftover of a killed write does not outlive him")


## The newest save after a power cut: there by name, but empty, cut short, or as long as it was and all zeros.
func _power_cut() -> void:
	for kind: String in ["ring", "iron", "quick"]:
		var wrong: Array = []
		for hurt: String in ["empty", "cut short", "zeros", "one byte"]:
			var dir := _dir("cut_%s_%s" % [kind, hurt.replace(" ", "_")])
			var it := _fresh(dir, "killed", kind == "iron")
			var last := ""
			for n in range(1, 6):
				last = String(_save(it, n, kind, false)["path"])
			var bak_was := FileAccess.get_file_as_bytes(last + SaveGame.BAK_SUFFIX) if FileAccess.file_exists(last + SaveGame.BAK_SUFFIX) else PackedByteArray()
			var b := FileAccess.get_file_as_bytes(last)
			if hurt == "empty":
				b.clear()
			elif hurt == "cut short":
				b = b.slice(0, b.size() * 2 / 3)
			elif hurt == "zeros":
				b.fill(0)
			else:
				b[b.size() / 2] ^= 0x10
			var f := FileAccess.open(last, FileAccess.WRITE)
			f.store_buffer(b)
			f.close()
			# the title: the save before it, in plain words
			var menu: Node = (load("res://scenes/menu/main_menu.gd") as GDScript).new()
			menu.set("saves_root", dir)
			menu.call("refresh_save_discovery")
			var lt: Dictionary = menu.get("latest_valid_save")
			var said := String(menu.get("save_notice"))
			var title_n := int(lt.get("serial", 0))
			menu.free()
			var got := _after(dir, kind)
			if got != Vector2i(4, 1) or title_n != 4 or not said.contains("damaged"):
				wrong.append([hurt, got, title_n, said])
			if FileAccess.file_exists(last + SaveGame.BAK_SUFFIX) and not bak_was.is_empty() and FileAccess.get_file_as_bytes(last + SaveGame.BAK_SUFFIX) != bak_was:
				wrong.append([hurt, "a damaged save took the good .bak's place"])
		_ok(wrong.is_empty(), "S10 %s: the newest save empty, cut short, zeros or one byte wrong: the fourth loads, the title offers it and says so %s" % [kind, str(wrong)])
	var dir2 := _dir("cut_none")
	var it2 := _fresh(dir2, "killed", true)
	var p := String(_save(it2, 1, "iron", false)["path"])
	FileAccess.open(p, FileAccess.WRITE).close()
	var menu2: Node = (load("res://scenes/menu/main_menu.gd") as GDScript).new()
	menu2.set("saves_root", dir2)
	menu2.call("refresh_save_discovery")
	_ok((menu2.get("latest_valid_save") as Dictionary).is_empty() and (menu2.get("discovered_saves") as Array).size() == 1 and FileAccess.file_exists(p), "S10 the only save damaged: nothing to continue, the file is listed and left alone")
	menu2.free()


var _step := 0


## Run as a program of its own by _killed: three saves in the open, then one behind play, in which it kills itself at step `k`.
func _child(a: PackedStringArray) -> void:
	var it := _fresh(a[0], "killed", a[1] == "iron")
	for n in range(1, 5):
		_save(it, n, a[1], false)
	var k := a[2].to_int()
	if k < 0:                              # killed from outside at some moment: saves without end
		var n2 := 4
		while true:
			n2 += 1
			_save(it, n2, a[1], true)
			(it[2] as AutosaveManager).settle()
			print("SAVED %d" % n2)
	SaveGame.at_step = func(what: String) -> void:
		_step += 1
		if _step == k:
			var f := FileAccess.open(a[0].path_join("step.txt"), FileAccess.WRITE)
			f.store_string(what)
			f.close()
			OS.kill(OS.get_process_id())
	_save(it, 5, a[1], true)
	(it[2] as AutosaveManager).settle()
	SaveGame.at_step = Callable()          # left in the static it outlives this object, and freeing it at exit corrupts the heap (abort or hang)
	quit(0)


## The program killed at every step of a save's writing, and at any moment: the save before it, or it, is there whole.
func _killed() -> void:
	for kind: String in ["ring", "iron", "quick"]:
		var lost: Array = []
		var steps: Array = []
		for k in range(1, 20):
			var dir := _dir("killed_%s_%d" % [kind, k])
			OS.execute(OS.get_executable_path(), _args("%s|%s|%d" % [dir, kind, k]))
			var at := FileAccess.get_file_as_string(dir.path_join("step.txt")) if FileAccess.file_exists(dir.path_join("step.txt")) else ""
			if at != "":
				steps.append(at)
			var got := _after(dir, kind)
			if got.x < 4 or got.y != 1:
				lost.append([at, got])
			if at == "":
				_ok(got.x == 5 and steps.size() == (4 if kind == "ring" else 5), "S8 %s: left alone it writes the fifth save (%d steps)" % [kind, steps.size()])
				break
		_ok(lost.is_empty(), "S8 %s: killed at each of %s: the fourth save or the fifth loads, and the next save is written %s" % [kind, str(steps), str(lost)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad: Array = []
	var highest := 0
	for r in 9:
		var kind2: String = ["ring", "iron", "quick"][r % 3]
		var dir2 := _dir("any_%d" % r)
		var pid := OS.create_process(OS.get_executable_path(), _args("%s|%s|-1" % [dir2, kind2]))
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 30000 and _newest(dir2) < 6:
			OS.delay_msec(20)
		OS.delay_msec(rng.randi_range(0, 60))
		OS.delay_usec(rng.randi_range(0, 999))
		OS.kill(pid)
		while OS.is_process_running(pid):
			OS.delay_msec(5)
		var was := _newest(dir2)
		highest = maxi(highest, was)
		var got2 := _after(dir2, kind2)
		if got2.x < 6 or got2.y != 1:
			bad.append([kind2, was, got2])
	_ok(bad.is_empty() and highest >= 6, "S9 killed at any moment, 9 times (up to save %d): a whole save loads each time %s" % [highest, str(bad)])


func _args(child: String) -> PackedStringArray:
	return PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://core/tests/test_save_behind_play.gd", "--", "child=" + child])


func _dir(name: String) -> String:
	var d := OS.get_user_data_dir().path_join("save_behind_play_%d" % OS.get_process_id()).path_join(name)
	DirAccess.make_dir_recursive_absolute(d)
	return d


## The number of the newest save in the folder by its file dates alone (only while another program writes there).
func _newest(dir: String) -> int:
	var w := dir.path_join("killed")
	var best := 0
	if DirAccess.dir_exists_absolute(w):
		for fn: String in DirAccess.get_files_at(w):
			if fn.ends_with(SaveGame.SAVE_EXT):
				var env := SaveGame.read_envelope(FileAccess.get_file_as_bytes(w.path_join(fn)))
				if bool(env["ok"]):
					best = maxi(best, int((env["envelope"]["header"] as Dictionary).get("save_serial", 0)))
	return best


## (the number of the save a new program loads there, 1 when the title lists it too, the next save is written and no scratch file stays)
func _after(dir: String, kind: String) -> Vector2i:
	var listed := false
	for p: String in load("res://scenes/menu/main_menu.gd").call("_collect_rlmsav_files", dir):
		listed = listed or bool(SaveGame.validate_or_backup(p)["ok"])
	var it := _fresh(dir, "killed", kind == "iron")
	var am: AutosaveManager = it[2]
	var lr := am.load_quicksave(it[0], "killed") if kind == "quick" else am.load_latest_good(it[0], "killed")
	var n := int((it[1] as Notes).d.get("save", 0)) if bool(lr.get("ok", false)) else -1
	it[0].ironman = kind == "iron"
	var nx := _save(it, 77, kind, true)
	am.settle()
	var tmps := 0
	for fn: String in DirAccess.get_files_at(dir.path_join("killed")):
		tmps += int(fn.ends_with(SaveGame.TMP_SUFFIX))
	return Vector2i(n, int(listed and bool(nx.get("started", false)) and _notes_in(String(am.get_history()[0]["path"])) == 77 and tmps == 0))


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
