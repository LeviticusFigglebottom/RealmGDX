extends SceneTree
## B9 save migration from every released format (docs/SAVES.md §7, docs/cloud/t/REACH_B9.md). The fixtures in
## res://tests/saves/fixtures/released/ were written by the code of each release tag (released_formats.json says how;
## tools/save_audit/released/make_released_fixtures.sh rebuilds them). For each one this proves the current build
## reads it into a session a player can go on playing, through the paths the game uses:
##
##   F1  proto-0.1 (Chronicle format 1, contract 0.2): refused with a clear error, the running session untouched,
##       and the Load Journey shelf lists it as a file that could not be read (no crash, nothing overwritten)
##   F2  proto-0.2 / m2-0.1 (format 2, contract 0.3) and m3-0.1 (format 2, contract 0.4, the knob table of its day):
##       ValleySession.load_valley reads it, the Chronicle's year, tick and people come back, a player joins, a day
##       passes, and it saves as today's format 3 and reloads byte-identically
##   F3  every published playtest (the format-3 .rlmsav its ValleySession wrote): the Title's Load Journey shelf lists it,
##       Load hands its path on (load_world), load_valley reads it with the tick, people, accepted notices and
##       player of that day, a day passes, it saves again and reloads byte-identically
##   F4  preferences: the m2 layout (user://m2_prefs_<slot>.cfg) migrates key by key; the playtest prefs_<slot>.cfg
##       and host_prefs.cfg load with every value the player set (accessibility, camera, sound, toggles)
##   F5  planted faults: a one-byte flip of a released fixture, and a released knob table with a CHANGED line (not an
##       appended knob), are both refused and leave the running session as it was
## Headless: godot --headless --path game --script res://tests/saves/test_save_released_formats.gd   (exit = failures)

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const FIX := "res://tests/saves/fixtures/released/"
## Add the tag of every published build here, with the save gen_playtest_fixture.gd writes inside its checkout.
const PLAYTESTS: Array[String] = ["playtest-2026-12-18", "playtest-2026-12-21"]

var _passed := 0
var _failed := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _gunzip_to(name: String, dst_name: String) -> String:
	var gz := FileAccess.get_file_as_bytes(FIX + name)
	var raw := gz.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var p := _tmp.path_join(dst_name)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()
	return p


func _write(p: String, data: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(data)
	f.close()


func _boot() -> ValleySession:
	var s: ValleySession = ValleySessionT.new()
	var b := s.boot({"seed": 4242, "player_slots": [0], "jump_in_year": 1, "config_overrides": {"world.size": "small"}})
	_ok(bool(b.get("ok", false)), "a fresh session boots (%s)" % String(b.get("error", "")))
	return s


func _chron(s: ValleySession) -> Dictionary:
	var ch: Object = s.chronicle
	if ch == null:
		return {}
	return {"year": int(ch.call(&"get_year")), "tick": int(s.deeds.chronicle_tick()), "hash": String(ch.call(&"state_hash")),
		"settlements": (ch.call(&"get_settlements") as Array).size(), "players": (ch.call(&"players") as Array).size()}


func _clean(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for sub: String in DirAccess.get_directories_at(dir_path):
		_clean(dir_path.path_join(sub))
	for fn: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(fn))
	DirAccess.remove_absolute(dir_path)


func _run() -> void:
	print("=== test_save_released_formats ===")
	_tmp = OS.get_user_data_dir().path_join("b9_released_formats")
	_clean(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "released_formats.json"))
	_ok(manifest != null and (manifest.get("formats", []) as Array).size() >= 5, "the released-format manifest lists every tag")

	var live := _boot()
	var live_before := _chron(live)

	# ---- F1: proto-0.1, format 1 -------------------------------------------------------------------------------
	var f1 := _gunzip_to("proto-0.1_chronicle_f1_c0.2.sav.gz", "f1/proto01.rlmsav")
	var v1 := SaveGame.validate_file(f1)
	var l1 := live.load_valley(f1)
	_ok(not bool(l1.get("ok", true)) and String(l1.get("error", "")) != "",
		"F1 proto-0.1 format 1 is refused with a reason ('%s' / validate '%s')" % [String(l1.get("error", "")), String(v1.get("code", ""))])
	_ok(_chron(live).hash == live_before.hash, "F1 the running session is untouched by the refused load")
	var shelf := _tmp.path_join("shelf")
	DirAccess.make_dir_recursive_absolute(shelf.path_join("old"))
	_write(shelf.path_join("old/proto01.rlmsav"), FileAccess.get_file_as_bytes(f1))
	var pt_paths := {}
	for tag3: String in PLAYTESTS:
		pt_paths[tag3] = _gunzip_to(tag3 + "_valley_f3.rlmsav.gz", "shelf/%s/%s.rlmsav" % [tag3, tag3])
	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = shelf
	menu.prefs_dir = _tmp.path_join("menu_prefs")
	root.add_child(menu)
	await process_frame
	menu.refresh_save_discovery()
	var shelf_ok := {}
	for e: Dictionary in menu.discovered_saves:
		shelf_ok[String(e["filename"])] = bool(e["ok"])
	_ok(shelf_ok.get("proto01.rlmsav", true) == false, "F1 the Load Journey shelf lists the format-1 file as unreadable (%s)" % str(shelf_ok))

	# ---- F2: format 2 snapshots ---------------------------------------------------------------------------------
	for row: Array in [["m2-0.1_chronicle_f2_c0.3.sav.gz", "proto-0.2 / m2-0.1"], ["m3-0.1_chronicle_f2_c0.4.sav.gz", "m3-0.1"]]:
		var p := _gunzip_to(String(row[0]), "f2/%s" % String(row[0]).trim_suffix(".sav.gz") + ".rlmsav")
		var tag := String(row[1])
		var hdr: Dictionary = (SaveGame.validate_file(p).get("envelope", {}) as Dictionary).get("header", {})
		var s := _boot()
		var ld := s.load_valley(p)
		var c := _chron(s)
		_ok(bool(ld.get("ok", false)) and int(c.get("year", -1)) == 1 and int(c.get("settlements", 0)) > 0,
			"F2 %s: load_valley reads the snapshot (year %d, %d settlements, err '%s')" % [tag, int(c.get("year", -1)), int(c.get("settlements", 0)), String(ld.get("error", ""))])
		_ok(int(c.get("tick", -1)) == int(hdr.get("tick", -2)), "F2 %s: the tick of the save (%d vs %d)" % [tag, int(c.get("tick", -1)), int(hdr.get("tick", -2))])
		await _play_on(s, tag)
		s.release()

	# ---- F3: every playtest build a player could save in (format 3) ----------------------------------------------
	for tag3: String in PLAYTESTS:
		var expect: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + tag3 + "_expect.json"))
		_ok(shelf_ok.get(tag3 + ".rlmsav", false) == true, tag3 + ": F3 the Load Journey shelf lists the playtest save as readable")
		var emitted := [""]
		menu.load_world.connect(func(path: String, _h: Dictionary) -> void: emitted[0] = path, CONNECT_ONE_SHOT)
		var tl := menu.trigger_load_save(String(pt_paths[tag3]))
		_ok(bool(tl.get("ok", false)) and String(emitted[0]) == String(pt_paths[tag3]), tag3 + ": F3 Load hands the playtest save on to the world (load_world)")
		var s3 := _boot()
		var ld3 := s3.load_valley(String(emitted[0]))
		var c3 := _chron(s3)
		_ok(bool(ld3.get("ok", false)), tag3 + ": F3 load_valley reads the playtest save (err '%s')" % String(ld3.get("error", "")))
		_ok(int(c3.get("tick", -1)) == int(expect["chronicle_tick"]), tag3 + ": F3 the day and hour of the save (tick %d vs %d)" % [int(c3.get("tick", -1)), int(expect["chronicle_tick"])])
		var ph := str(int(s3.deeds.store.state_hash())) if s3.deeds.store != null else "0"
		_ok(ph == String(expect["people_hash"]), tag3 + ": F3 the town's people come back as they were (people hash %s vs %s)" % [ph, String(expect["people_hash"])])
		var acc := 0
		for n: Dictionary in s3.quest_board.notices(0):
			if bool(n.accepted) and str(n.quest_id) in (expect["accepted_quests"] as Array):
				acc += 1
		_ok(acc == (expect["accepted_quests"] as Array).size(), tag3 + ": F3 the notices the player had taken are still taken (%d of %d)" % [acc, (expect["accepted_quests"] as Array).size()])
		_ok(int(c3.get("players", 0)) >= 1, tag3 + ": F3 the player of that day is in the world (%d)" % int(c3.get("players", 0)))
		await _play_on(s3, tag3)
		s3.release()

	# ---- F4: preferences ----------------------------------------------------------------------------------------
	var expect: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "playtest-2026-12-18_expect.json"))   # the preferences of that build
	var pd := _tmp.path_join("prefs_m2")
	_write(pd.path_join("m2_prefs_0.cfg"), FileAccess.get_file_as_bytes(FIX + "m2_prefs_0.cfg"))
	var st := ClientPrefsStore.new(true, "", pd)
	var lr := st.load_slot(0)
	_ok(bool(lr.get("migrated_legacy", false)) and str(st.get_pref(0, "gameplay.combat_style")) == "directional"
		and str(st.get_pref(0, "camera.perspective")) == "third_person" and str(st.get_pref(0, "gameplay.gore")) == "full"
		and is_equal_approx(float(st.get_pref(0, "input.mouse_sensitivity")), 2.5),
		"F4 m2 prefs migrate key by key (style %s, camera %s, gore %s, sens %s)" % [st.get_pref(0, "gameplay.combat_style"),
			st.get_pref(0, "camera.perspective"), st.get_pref(0, "gameplay.gore"), st.get_pref(0, "input.mouse_sensitivity")])
	var pp := _tmp.path_join("prefs_pt")
	_write(pp.path_join("prefs_0.cfg"), FileAccess.get_file_as_bytes(FIX + "playtest-2026-12-18_prefs_0.cfg"))
	_write(pp.path_join("host_prefs.cfg"), FileAccess.get_file_as_bytes(FIX + "playtest-2026-12-18_host_prefs.cfg"))
	var st2 := ClientPrefsStore.new(true, "", pp)
	st2.load_slot(0)
	st2.load_host()
	var bad: Array[String] = []
	var want: Dictionary = expect["prefs_slot0"]
	for k: String in want.keys():
		if not _same(st2.get_pref(0, k), want[k]):
			bad.append("%s=%s (want %s)" % [k, str(st2.get_pref(0, k)), str(want[k])])
	var want_h: Dictionary = expect["prefs_host"]
	for k: String in want_h.keys():
		if not _same(st2.get_host_prefs().get(k, null), want_h[k]):
			bad.append("host %s" % k)
	_ok(bad.is_empty() and want.size() >= 30, "F4 playtest prefs: all %d player and %d host values as set (%s)" % [want.size(), want_h.size(), ", ".join(bad)])
	_ok(str(st2.get_pref(0, "accessibility.colour_blind_cues")) == "deuteranopia" and bool(st2.get_pref(0, "accessibility.motion_reduction"))
		and is_equal_approx(float(st2.get_pref(0, "accessibility.text_size")), 1.25), "F4 the accessibility choices survive the upgrade")

	# ---- F5: planted faults -------------------------------------------------------------------------------------
	var live_now := _chron(live)
	var m3p := _tmp.path_join("f2/m3-0.1_chronicle_f2_c0.4.rlmsav")
	var b := FileAccess.get_file_as_bytes(m3p)
	var flip := b.duplicate()
	flip[flip.size() / 2] = flip[flip.size() / 2] ^ 0x10
	var pf := _tmp.path_join("f5/flip.rlmsav")
	_write(pf, flip)
	var lf := live.load_valley(pf)
	_ok(not bool(lf.get("ok", true)) and _chron(live).hash == live_now.hash, "F5 planted: a one-byte flip in a released save is refused, session untouched ('%s')" % String(lf.get("error", "")))
	var needle := "combat.difficulty=\"".to_ascii_buffer()
	var at := _find(b, needle)
	var changed := b.duplicate()
	var ok_plant := at >= 0
	if ok_plant:
		var vpos := at + needle.size()
		changed[vpos] = (0x7A if changed[vpos] != 0x7A else 0x79)   # same length, a value the schema never wrote
	var pk := _tmp.path_join("f5/knob.rlmsav")
	_write(pk, changed)
	var lk := live.load_valley(pk)
	_ok(ok_plant and not bool(lk.get("ok", true)) and _chron(live).hash == live_now.hash,
		"F5 planted: a released knob table with a changed line is refused, session untouched (found=%s, '%s')" % [str(ok_plant), String(lk.get("error", ""))])

	live.release()
	menu.queue_free()
	await process_frame
	_clean(_tmp)
	print("RELEASED_SAVE_FORMATS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


## JSON keeps every number as a float: compare numbers as numbers, the rest as text.
func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return str(a) == str(b)


func _find(hay: PackedByteArray, needle: PackedByteArray) -> int:
	for i in hay.size() - needle.size():
		var hit := true
		for j in needle.size():
			if hay[i + j] != needle[j]:
				hit = false
				break
		if hit:
			return i
	return -1


## The session goes on: a player is in the world, a day passes, today's save format holds it byte for byte.
func _play_on(s: ValleySession, tag: String) -> void:
	if (s.chronicle.call(&"players") as Array).is_empty():
		var j := s.join_slot(0)
		_ok(bool(j.get("ok", false)), "%s: a player joins the loaded world (%s)" % [tag, String(j.get("error", ""))])
	var t0 := int(s.deeds.chronicle_tick())
	s.deeds.advance_days(1)
	_ok(int(s.deeds.chronicle_tick()) / 1440 == t0 / 1440 + 1, "%s: a day passes in the loaded world (%d -> %d)" % [tag, t0, int(s.deeds.chronicle_tick())])
	var p := _tmp.path_join("resave/%s.rlmsav" % tag.replace(" ", "").replace("/", "_"))
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var sv := s.save_valley(p)
	var env := SaveGame.validate_file(p)
	_ok(bool(sv.get("ok", false)) and int((env.get("envelope", {}) as Dictionary).get("format_version", 0)) == SaveGame.FORMAT_VERSION,
		"%s: saves again as today's format %d (%s)" % [tag, SaveGame.FORMAT_VERSION, String(sv.get("error", ""))])
	var before := _chron(s)
	var s2 := _boot()
	var ld := s2.load_valley(p)
	var after := _chron(s2)
	_ok(bool(ld.get("ok", false)) and String(after.get("hash", "")) == String(before.get("hash", "x")) and int(after.get("tick", -1)) == int(before.get("tick", -2)),
		"%s: the re-save reloads byte-identically (hash %s)" % [tag, String(after.get("hash", ""))])
	s2.release()
