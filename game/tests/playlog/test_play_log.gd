extends SceneTree
## The opt-in play log (docs/GAPS.md G-40), from New Journey, by keys and pad:
##   PL1  off by default: a played stretch with a seen theft writes no file and counts nothing
##   PL2  the switch is in Settings > Gameplay, reached from the pause menu by keys, with plain words on what is written,
##        that it stays on the machine, and the file's own place; the pad's button turns it
##   PL3  on: real time played, the pause menu apart; the purse over time; a seen deed as the first thing answered; a defeat
##   PL4  the file stands beside the journey's saves, every line reads, the first in plain words; no names in it
##   PL5  switched off again it stops; the choice is kept in the player's settings; a second sitting has its own file
##   PL6  the journey's world is the same with the log on and off (state hash)
##   PL8  the journey left: what was played since the last writing is written
##   PL7  PLANTED FAULT: a log that writes though it was never asked is caught by PL1's own look
##   godot --headless --path game --script res://tests/playlog/test_play_log.gd   (exit = failures)

const QPL := preload("res://tests/qa/qa_play_lib.gd")

var _p := 0
var _f := 0
var q: RefCounted
var v: LivingValley
var walked := false          # the switch was reached with the keys alone


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _logs() -> PackedStringArray:
	var dir := String(v.autosave_manager.resolve_world_dir(v.session.game_session.world_id)["path"])
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if f.ends_with(".telemetry.jsonl"):
			out.append(dir.path_join(f))
	return out


func _lines(path: String) -> Array:
	var out: Array = []
	for l: String in FileAccess.get_file_as_string(path).strip_edges().split("\n"):
		out.append(JSON.parse_string(l))
	return out


func _summary(path: String) -> Dictionary:
	for r: Variant in _lines(path):
		if r is Dictionary and String((r as Dictionary).get("kind", "")) == "summary":
			return (((r as Dictionary)["summary"] as Dictionary)["slots"] as Dictionary).get("0", {})
	return {}


func _played(slot: Dictionary) -> int:
	var ms := 0
	for k: String in slot.get("played_ms", {}):
		ms += int(slot.played_ms[k])
	return ms


## A crime seen in the square, by the crime path itself.
func _seen_theft() -> bool:
	var dp := v._deeds_presenter()
	for _i in 60:
		for o: Dictionary in dp.observers():
			var at := (o.pos as Vector3) + (o.facing as Vector3) * 1.5
			var rec: Dictionary = v.session.deeds.record(0, &"Vandalism", {"pos": at, "observers": dp.observers(), "los": dp._los})
			if not (rec.witnesses as Array).is_empty():
				return true
		await q.frames(20)
	return false


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await q.frames(2)


func _tap_pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await q.frames(2)


## The arrow key down the page until the focus is where it is meant to be.
func _step_to(there: Callable) -> void:
	for _i in 80:
		var at := root.gui_get_focus_owner()
		if at != null and bool(there.call(at)):
			return
		await _tap(KEY_DOWN)


func _toggle() -> CheckButton:
	var sw: Control = v.pause_menu.settings_window()
	return (sw.get(&"_rows") as Dictionary)["records.play_log"]["toggle"] as CheckButton


## Settings from the pause menu, the Gameplay page, the focus on the play log's switch; pressed by the pad's A or Enter.
func _press_switch(pad: bool) -> Control:
	if not v.pause_menu.visible:
		await q.key("ESC")
	var sw: Control = v.pause_menu.settings_window()
	if not bool(sw.call(&"is_open")):
		await _step_to(func(c: Control) -> bool: return c is Button and (c as Button).text.to_lower().begins_with("settings"))
		await _tap(KEY_ENTER)
		await q.frames(4)
	for _i in 12:                                # the tabs turn with the pad's shoulder
		if String(sw.call(&"active_tab")) == "gameplay":
			break
		await _tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _step_to(func(c: Control) -> bool: return c == _toggle())
	walked = root.gui_get_focus_owner() == _toggle()
	for down: bool in [true, false]:
		var e: InputEvent
		if pad:
			var jb := InputEventJoypadButton.new()
			jb.button_index = JOY_BUTTON_A
			jb.pressed = down
			e = jb
		else:
			var k := InputEventKey.new()
			k.keycode = KEY_ENTER
			k.physical_keycode = KEY_ENTER
			k.pressed = down
			e = k
		Input.parse_input_event(e)
		await q.frames(3)
	return sw


func _run() -> void:
	root.size = Vector2i(1600, 900)
	q = QPL.new(self, "play_log")
	if not await q.boot():
		_ok("boot", false, "New Journey")
		quit(1)
		return
	v = q.v
	await q.close_all()
	var pl := ValleyPlayLog.of(v)
	var seen0 := await _seen_theft()
	await q.idle(2.0)
	var tel := v.session.telemetry
	_ok("PL1", not pl.is_on() and seen0 and _logs().is_empty() and tel.event_count() == 0 and tel.slot_summary(0).is_empty(), "off by default: nothing counted, nothing written")
	tel.set_enabled(true)
	tel.record_balance(0, 0, 5)
	tel.flush_sidecar(pl._save_path())
	_ok("PL7", not _logs().is_empty(), "PLANTED: a log written unasked is seen")
	for f: String in _logs():
		DirAccess.remove_absolute(f)
	v.session.telemetry = BalanceTelemetryLog.new(false, v.session.world_seed)
	tel = v.session.telemetry
	pl.file = ""

	var h0 := String(v.session.chronicle.call(&"state_hash"))
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	var sw := await _press_switch(false)
	var row: Node = _toggle().get_parent().get_parent()
	var said := (row.find_child("RowDoc", true, false) as Label).text
	_ok("PL2", walked, "reached from the pause menu with the arrow key and Enter")
	_ok("PL2", pl.is_on() and _toggle().button_pressed and String(sw.call(&"tab_for_pref", "records.play_log")) == "gameplay", "the switch, by keys, in Settings > Gameplay")
	_ok("PL2", said.contains("stays on this machine") and said.contains("money you had") and String(sw.call(&"log_place_text")) == "Written to: " + pl.place(), "plain words, and the file's place", String(sw.call(&"log_place_text")))
	if int(v.session.chronicle.call(&"get_tick")) == t0:
		_ok("PL6", String(v.session.chronicle.call(&"state_hash")) == h0, "the world's hash does not move with it")
	await q.idle(1.5)                       # in the pause menu
	await q.close_all()
	await q.idle(3.0)
	var seen1 := await _seen_theft()
	await q.idle(1.5)
	# a fight lost, the way the valley ends one
	v._down_info = {"victor_kind": &"bandit"}
	v._plan_defeat()
	v.defeat_behind_fade = false
	v._wake_from_defeat()
	await q.idle(1.5)
	pl._coin_t = ValleyPlayLog.COIN_EVERY_S
	await q.frames(3)
	pl.write()
	var fs := _logs()
	_ok("PL4", fs.size() == 1 and fs[0] == pl.place() and DirAccess.dir_exists_absolute(fs[0].get_base_dir()), "one file, beside the journey's saves, where Settings says", str(fs))
	if fs.is_empty():
		quit(_f)
		return
	var s := _summary(fs[0])
	var ms: Dictionary = s.get("played_ms", {})
	_ok("PL3", int(ms.get("play", 0)) >= 5000 and int(ms.get("paused", 0)) >= 1400, "real time played, the pause menu apart", str(ms))
	_ok("PL3", seen1 and int(s.get("first_consequence_played_s", -1)) >= 2 and int(s.first_consequence_played_s) <= int(s.played_s), "how soon he was answered", "%s of %s s" % [str(s.get("first_consequence_played_s")), str(s.get("played_s"))])
	_ok("PL3", (s.get("balance_samples", []) as Array).size() >= 2 and int((s.balance_samples as Array).back().units) == v.session.surfaces.coin_of(0), "the purse over time", str(s.get("balance_samples")))
	_ok("PL3", not (s.get("defeat_outcomes", {}) as Dictionary).is_empty(), "a fight lost", str(s.get("defeat_outcomes")))
	var rows := _lines(fs[0])
	var text := FileAccess.get_file_as_string(fs[0])
	var named := false
	for id: int in v.session.deeds.store.persons:
		named = named or text.contains(String(v.session.deeds.store.first_name(id)))
	_ok("PL4", rows.all(func(r: Variant) -> bool: return r is Dictionary) and String(rows[0].kind) == "about" and String(rows[0].text).contains("sent nowhere") and not named and not text.contains(OS.get_user_data_dir()),
		"every line reads, plain words first, nobody named", "%d lines" % rows.size())

	await _press_switch(true)
	await q.close_all()
	var stamp := FileAccess.get_file_as_string(fs[0])
	await _seen_theft()
	await q.idle(1.5)
	pl.write()
	_ok("PL5", not pl.is_on() and FileAccess.get_file_as_string(fs[0]) == stamp, "the pad turns it off: what is there stays, nothing more is written")
	await _press_switch(true)
	var sw2: Control = v.pause_menu.settings_window()
	sw2.call(&"close")
	v.prefs_store.save_slot(0)
	var again := ClientPrefsStore.new(true, "", v.prefs_store.slot_prefs_path(0).get_base_dir())
	again.load_slot(0)
	pl.file = ""                            # the next sitting: the scene stands anew
	pl.write()
	_ok("PL5", bool(again.get_pref(0, "records.play_log")) and _logs().size() == 2, "on again it is kept in his settings, and the next sitting has its own file", str(_logs().size()))
	await q.close_all()
	await q.idle(1.0)
	pl.write()
	var last := FileAccess.get_file_as_string(pl.place())
	var played := _played(_summary(pl.place()))
	await q.idle(3.0)
	_ok("PL8", FileAccess.get_file_as_string(pl.place()) == last, "between two writings the file rests")
	var at := pl.place()
	(q.j["launcher"] as Node).call(&"return_to_menu")
	await create_timer(1.5).timeout
	_ok("PL8", _played(_summary(at)) >= played + 2500, "the journey left: the last of the sitting is written", "%d ms, then %d" % [played, _played(_summary(at))])
	_ok("ERR", q.trap.lines.is_empty(), "no script error", str(q.trap.lines.slice(0, 3)))
	await q.finish()
	print("PLAY LOG: %d passed, %d failed" % [_p, _f])
	quit(_f)
