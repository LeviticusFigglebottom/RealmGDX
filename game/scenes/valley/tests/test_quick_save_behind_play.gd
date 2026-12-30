extends SceneTree
## The quick save the player asks for is written behind play (LivingValley.action_quick_save_behind), and is still his save of that moment:
##   Q1  he presses the key; until the file is on the disk he goes on (two days, coin, a wound, another place): the file holds the moment
##       of the press in every part, its size and header as the plain way writes them. Planted: the session as it is afterwards is another
##   Q2  "Saved" is said when the file is there, not at the press; and only then does leaving count the play before it as kept
##   Q3  pressed three times while the first is written: all are told, and the file is the last moment
##   Q4  pressed, and the key back at once: he waits for the save, and stands in the moment of the press
##   Q5  pressed while the autosave is written: both are whole, each of its own moment
##   Q6  the file cannot be written: that is said, and the play counts as not kept
##   Q7  the plain way (leaving, a house's door) while one is written: it stands after it
##   Q8  pressed and the window closed in the same frame: it is there and whole
##   Q10 the skill book, which the people's talk only asks, is not written with them, and is the session's own after the way back
##   Q9  the program killed while the new file is half written, whole beside the old one, or being put in its place: the old save or the
##       new one is there, whole
## Run: godot --headless --path game --script res://scenes/valley/tests/test_quick_save_behind_play.gd [-- part=moment (Q1, Q2) | killed (Q9)]

var checks := 0
var failures := 0
static var shut := false                       # the writer stands still while this is on


func _ok(id: String, cond: bool, what: String) -> void:
	checks += 1
	failures += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


static func _gate(_at: String) -> void:
	while shut:
		OS.delay_msec(2)


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("close="):
			_child_close.call_deferred(arg.trim_prefix("close="))
			return
		if arg.begins_with("kill="):
			_child_kill.call_deferred(arg.trim_prefix("kill=").split("|"))
			return
		if arg == "part=killed":
			_killed.call_deferred()
			return
		_first_only = _first_only or arg == "part=moment"
	_run.call_deferred()


var _first_only := false


func _end() -> void:
	print("QUICK SAVE BEHIND PLAY: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	print("RESULT quick_save_behind_play %s" % ("ALL_PASS" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)


func _boot(dir: String) -> LivingValley:
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = dir.path_join("saves")
	lv.prefs_dir = dir.path_join("prefs")
	lv.quick_save_base = dir.path_join("quick/quick.rlmsav")
	lv.enable_autosave = true
	lv.autosave_behind_play = true
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	return lv


func _key(lv: LivingValley, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	lv._unhandled_input(e)


func _toast(lv: LivingValley) -> String:
	return lv.hud._status_toast_lbl.text.get_slice("\n", 0)


func _written(lv: LivingValley) -> int:
	var frames := 0
	while lv.autosave_manager.is_saving_quick() and frames < 5000:
		frames += 1
		await process_frame
	return frames


## The file's parts by tag, {} when it is not whole.
func _parts(path: String) -> Dictionary:
	var v := SaveGame.validate_file(path)
	var out := {}
	if bool(v["ok"]):
		for c: Dictionary in v["envelope"]["chunks"]:
			out[String(c["tag"])] = c["payload"]
	return out


func _holds(text: PackedByteArray, word: String) -> bool:
	return text.get_string_from_ascii().contains(word)


func _apart(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for tag: String in a:
		if not b.has(tag) or a[tag] != b[tag]:
			out.append("%s %s" % [tag, _first_apart(a[tag], b.get(tag, PackedByteArray()))])
	for tag: String in b:
		if not a.has(tag):
			out.append(tag)
	return out


## Where two payloads part: some words before it in the one, and what the other has there.
func _first_apart(a: PackedByteArray, b: PackedByteArray) -> String:
	var lo := 0
	var hi := mini(a.size(), b.size())
	while lo < hi:
		var mid := (lo + hi + 1) >> 1
		if a.slice(0, mid) == b.slice(0, mid):
			lo = mid
		else:
			hi = mid - 1
	var end := 0
	while end < mini(a.size(), b.size()) - lo and a[a.size() - 1 - end] == b[b.size() - 1 - end]:
		end += 1
	var ea := a.size() - end
	var eb := b.size() - end
	return "%d of %d and %d bytes: ...%s | %s, and up to %s | %s" % [lo, a.size(), b.size(), a.slice(maxi(0, lo - 90), lo + 50).get_string_from_ascii(), b.slice(maxi(0, lo - 20), lo + 50).get_string_from_ascii(),
		a.slice(maxi(0, ea - 60), ea + 30).get_string_from_ascii(), b.slice(maxi(0, eb - 60), eb + 30).get_string_from_ascii()]


## The save of this very moment as the plain way writes it, in a file of its own. Nothing moves meanwhile (one frame, the tree paused).
func _plain(lv: LivingValley, path: String) -> Dictionary:
	var at := lv.quick_save_base
	var kept := [lv._unsaved_s, lv._unsaved_when_taken]
	lv.quick_save_base = path
	lv.action_quick_save(true)
	lv.quick_save_base = at
	lv._unsaved_s = kept[0]
	lv._unsaved_when_taken = kept[1]
	return _parts(path)


func _live(lv: LivingValley, much := true) -> void:
	if much:
		lv.session.advance_world_days(2)
	lv.session.surfaces.credit_coin(lv.local_slot, 777)
	lv.player_actor.vitals.hp = maxf(1.0, lv.player_actor.vitals.hp * 0.6)
	lv.player_actor.global_position += Vector3(37.0, 0.0, 11.0)
	lv.road_encounters.rumour_sim.command_history.append({"later": 1})


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("quick_behind_%d" % OS.get_process_id())
	var lv := await _boot(dir)
	var quick := lv.quick_save_path()
	SaveGame.at_step = _gate
	# --- Q1, Q2 (the land writes its day's stock on the board each half second, and with every save: both saves after its first)
	await create_timer(ValleyLand.TICK_S + 0.2).timeout
	paused = true
	lv._unsaved_s = 100.0
	var want := _plain(lv, dir.path_join("want/a.rlmsav"))
	shut = true
	var t0 := Time.get_ticks_usec()
	_key(lv, &"quick_save")
	var press_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var at_press := _toast(lv)
	paused = false
	var there := FileAccess.file_exists(quick)
	_live(lv)
	for _i in 12:
		await process_frame
	var before := _toast(lv)
	var unsaved := lv._unsaved_s
	shut = false
	var frames := await _written(lv)
	var got := _parts(quick)
	var apart := _apart(want, got)
	var hdr := SaveGame.validate_file(quick)["envelope"]["header"] as Dictionary
	var hdr0 := SaveGame.validate_file(dir.path_join("want/a.rlmsav"))["envelope"]["header"] as Dictionary
	var heads: Array = hdr0.keys().filter(func(k: Variant) -> bool: return not String(k).contains("wallclock") and hdr0[k] != hdr.get(k))
	paused = true
	var now := _plain(lv, dir.path_join("want/b.rlmsav"))
	paused = false
	var planted := _apart(now, got)
	_ok("Q1", want.size() >= 10 and apart.is_empty() and heads.is_empty() and planted.size() >= 3,
		"the file is the moment of the press in all its %d parts %s %s; planted, afterwards %d parts are another's (%d frames more, %.0f ms at the press)" % [want.size(), apart, heads, planted.size(), frames, press_ms])
	_ok("Q2", not there and at_press == LivingValley.saving_words() and before != "Journey saved." and _toast(lv) == "Journey saved." and unsaved >= 100.0 and lv._unsaved_s < 60.0,
		"'%s' at the press, '%s' while it is written, '%s' once it is there; unsaved %.0f s, then %.0f" % [at_press, before, _toast(lv), unsaved, lv._unsaved_s])
	if _first_only:
		_end()
		return
	# --- Q3
	var told: Array = []
	shut = true
	for n in 3:
		lv.action_quick_save_behind(func(r: Dictionary) -> void: told.append([n, bool(r.get("ok", false))]))
		if n < 2:
			_live(lv, false)
	var last_state := _state(lv)
	_live(lv, false)
	shut = false
	await _written(lv)
	var back := _state_in(quick, lv)
	_ok("Q3", told == [[0, true], [1, true], [2, true]] and back == last_state, "three presses, each told %s, and the file is the last: %s of %s" % [told, back, last_state])
	# --- Q4
	shut = true
	var here := _state(lv)
	_key(lv, &"quick_save")
	_live(lv, false)
	var gone := _state(lv)
	_open_soon()
	var r4 := lv.action_quick_load(true)
	_ok("Q4", bool(r4.get("ok", false)) and _state(lv) == here and gone != here, "the key back at once waits for the save: %s, not %s" % [_state(lv), gone])
	for _i in 6:
		await physics_frame
	await create_timer(0.5).timeout          # the book is handed to his talk by a look taken four times a second
	# --- Q10
	var crim := PackedByteArray()
	for sec: Dictionary in SaveGame.unpack_sections(_parts(quick).get("CRIM", PackedByteArray()))["sections"]:
		crim.append_array(sec["payload"])
	var svc: Object = lv.session.deeds.dialogue
	var with_it := JSON.stringify(ValleyPeopleSave.capture(svc, ["store", "grammar"]))
	_ok("Q10", _holds(crim, "deed_surfacing") and not _holds(crim, "skill_book") and _holds(with_it.to_ascii_buffer(), "skill_book") \
			and svc.get(&"skill_book") != null and svc.get(&"skill_book") == lv.session.surfaces.skill_book,
		"the people's part (%d bytes) goes without the skill book their talk asks, which is the session's own again after the way back; planted, the book in it is %d bytes more" % [crim.size(), with_it.length()])
	# --- Q5
	shut = true
	var auto_state := _state(lv)
	var a := lv.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "beside", true, {"force": true})
	_live(lv, false)
	var quick_state := _state(lv)
	_key(lv, &"quick_save")
	var both := lv.autosave_manager.is_in_flight() and lv.autosave_manager.is_saving_quick()
	_live(lv, false)
	shut = false
	await _written(lv)
	var auto_file := String(lv.last_autosave_result.get("path", ""))
	_ok("Q5", bool(a.get("started", false)) and both and _state_in(auto_file, lv) == auto_state and _state_in(quick, lv) == quick_state and auto_state != quick_state,
		"beside an autosave: each its own moment, %s and %s" % [_state_in(auto_file, lv), _state_in(quick, lv)])
	# --- Q6
	var good := FileAccess.get_file_as_bytes(quick)
	DirAccess.make_dir_recursive_absolute(dir.path_join("no"))
	FileAccess.open(dir.path_join("no/way"), FileAccess.WRITE).store_string("a file where a folder should be")
	lv.quick_save_base = dir.path_join("no/way/quick.rlmsav")
	lv._unsaved_s = 200.0
	var said: Array = []
	lv.action_quick_save_behind(func(r: Dictionary) -> void: said.append(bool(r.get("ok", false))))
	await _written(lv)
	_key(lv, &"quick_save")
	await _written(lv)
	_ok("Q6", said == [false] and _toast(lv) == "The journey could not be saved." and lv.unsaved_play_s() >= 200.0 and FileAccess.get_file_as_bytes(quick) == good,
		"a save that cannot be written: told %s, '%s', %.0f s not kept" % [said, _toast(lv), lv.unsaved_play_s()])
	lv.quick_save_base = dir.path_join("quick/quick.rlmsav")
	# --- Q7
	shut = true
	_key(lv, &"quick_save")
	_live(lv, false)
	var later := _state(lv)
	_open_soon()
	var r7 := lv.save_before_leaving()
	_ok("Q7", bool(r7.get("ok", false)) and _state_in(quick, lv) == later and not lv.autosave_manager.is_saving_quick() and lv._unsaved_s == 0.0
		and not _held_in(lv.session.last_voxel_state_summary), "the plain way beside it stands after it: %s of %s" % [_state_in(quick, lv), later])
	var strays: Array = Array(DirAccess.get_files_at(quick.get_base_dir())).filter(func(f: String) -> bool: return f.contains(".chron") or f.ends_with(SaveGame.TMP_SUFFIX))
	SaveGame.at_step = Callable()
	lv.queue_free()
	await process_frame
	await process_frame
	# --- Q8
	var dir8 := dir + "_close"
	_program("close=" + dir8, dir8)
	var q8 := _parts(dir8.path_join("quick/quick.rlmsav"))
	_ok("Q8", FileAccess.file_exists(dir8.path_join("under_way.txt")) and q8.size() >= 10 and strays.is_empty(), "the window closed in the frame of the press: %d parts, nothing left lying about %s" % [q8.size(), strays])
	_killed()


func _killed() -> void:
	var dir := OS.get_user_data_dir().path_join("quick_behind_%d" % OS.get_process_id())
	var whole: Array = []
	for k in 4:
		var dir9 := dir + "_kill%d" % k
		_program("kill=%s|%d" % [dir9, k], dir9)
		var file := dir9.path_join("quick/quick.rlmsav")
		var first := FileAccess.get_file_as_string(dir9.path_join("first.txt"))
		var rec := SaveGame.load_file_with_recovery(file, "", {}, true)
		var died := FileAccess.get_file_as_string(dir9.path_join("died.txt"))
		whole.append([died, bool(rec["ok"]), FileAccess.get_md5(String(rec.get("path", ""))) == first])
	_ok("Q9", whole.size() == 4 and whole.all(func(w: Array) -> bool: return w[0] != "" and w[1]) and bool(whole[0][2]) and bool(whole[1][2]), "killed while it is written: at what step, whole, the old one: %s" % [whole])
	_end()


func _held_in(v: Dictionary) -> bool:
	return v.values().any(func(x: Variant) -> bool: return x is Dictionary and (x as Dictionary).has(RealmRng.HELD))


## Somebody else opens the gate a moment from now: the main thread is about to wait for the writer.
func _open_soon() -> void:
	WorkerThreadPool.add_task(func() -> void:
		OS.delay_msec(150)
		shut = false, true)                     # (a high task: on four cores the low ones share one thread, and the held writer may have it)


## What tells one moment of these from another: his coin.
func _state(lv: LivingValley) -> int:
	return lv.session.purse.coin(lv.local_slot)


func _state_in(path: String, lv: LivingValley) -> int:
	var other := ValleySession.new()
	if not bool(other.load_valley(path).get("ok", false)):
		return -1
	return other.purse.coin(lv.local_slot)


func _program(arg: String, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
		"res://scenes/valley/tests/test_quick_save_behind_play.gd", "--", arg])


func _child_close(dir: String) -> void:
	var lv := await _boot(dir)
	_key(lv, &"quick_save")
	if lv.autosave_manager.is_saving_quick():
		FileAccess.open(dir.path_join("under_way.txt"), FileAccess.WRITE).store_string("yes")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	quit(0)


static var steps := 0

## A save, then another behind play, and the program dies at that one's step `k`.
func _child_kill(a: PackedStringArray) -> void:
	var lv := await _boot(a[0])
	lv.action_quick_save(true)
	FileAccess.open(a[0].path_join("first.txt"), FileAccess.WRITE).store_string(FileAccess.get_md5(lv.quick_save_path()))
	_live(lv, false)
	var k := a[1].to_int()
	SaveGame.at_step = func(at: String) -> void:
		if steps == k:
			var f := FileAccess.open(a[0].path_join("died.txt"), FileAccess.WRITE)
			f.store_string(at)
			f.close()
			OS.kill(OS.get_process_id())
			OS.delay_msec(5000)
		steps += 1
	_key(lv, &"quick_save")
	while lv.autosave_manager.is_saving_quick():
		await process_frame
	quit(0)
