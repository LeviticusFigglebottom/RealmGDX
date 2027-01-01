extends SceneTree
## Cloud X (lead 10:15 ET item 2, QA AUDIT_2 "a barrow defeat is a 7.3 s frame"): the hours a defeat costs pass behind the
## loading card, a little a frame (ValleyPassage, LivingClock.step_passage), and the world is the one the single call made.
##
## What the 7.3 s were (measured before the change): not the four hours (about 10 ms, 0.1 to 0.2 s over a midnight) but
## the autosave the fight had held back. The wake let it go, and headless a save is written in the frame that asks for
## it (3 to 12 s; in a window a worker writes it). Now no save falls between the fall and the end of the wake's grace.
##
## Two New Journeys of the same seed (rules: every defeat "rescued", no wounds: four hours, so both runs draw the same):
##   A: the hours behind the card. B: the same defeats in one call (LivingValley.defeat_behind_fade = false).
##   DF0  both journeys boot
##   DF1  three defeats in a row (18:00, 22:00 over midnight, 02:00): the same Chronicle hash, tick, sky, carry, purse and
##        people after each, and (DF1b) the same save, section by section, but for what follows real seconds
##   DF2  PLANTED FAULT: an hour fewer gives another hash, so DF1 would see lost hours
##   DF3  from the fall to 60 frames after the wake no frame that he sees holds any of the hours of A, and none holds a save,
##        with an autosave waiting; the last is out of the barrow and over a midnight (the stair, the pages, the day's board)
##   DF4  PLANTED FAULTS: B's one call holds all the hours in a frame he sees, and a save let go in its wake is counted
##   DF6  when the card goes, nothing the wake asked for is still to come (the pages' dress, the people's places, the snow). PLANTED: the
##        card goes at once
##   DF5  that waiting autosave was not lost: it is written after the grace, with the defeat in it
## Interruptions, each in the middle of the hours (the Chronicle half way), in A:
##   DI1  a second blow and a second wake call: one defeat, one row, four hours
##   DI2  keys: F5 and Escape under the card do nothing; the card swallows them
##   DI3  a save (LivingValley.action_quick_save, and the autosave manager's own) finishes the hours first: the file holds
##        the target tick and the defeat's row. PLANTED: with the hook taken out the file is short, and the check says so
##   DI4  a load drops the defeat with the journey: the saved tick, on his feet, no row, no later defeat, keys live.
##        PLANTED: the same predicate refuses a hero still down
##   DI5  leaving to the title: no card left up, no paused tree, no passage; DI6 zero errors and orphans
##
## The down itself is by code (RigActor._down, as test_config_live_defeat; two runs must fall on the same minute); the
## same path by the foes' own blows is test_fix_defeat's.
##
## Frame time is printed and judged by nobody: the same frame was seen at 60 and at 112 ms of this thread's own CPU time, as
## the machine was shared or not. What made the long frames is counted instead: the Chronicle's minutes in frames without the card, and the saves.
##   godot --headless --path game --script res://tests/life/test_defeat_frame.gd     (about 2 min)

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

## The road is empty in both runs: lane Y draws who is met by the seconds played, so under load one run met somebody and the
## other did not, and their worlds differed by that and not by the defeat.
const RULES := {"combat.defeat_outcomes": ["rescued"], "combat.wounds": "off", "travel.encounter_rate": 0.0}
const HOURS := 4
## Real seconds of play before two saves are compared: some systems look at the day once a second (ValleyVillains).
const LOOK_S := 2.5
## Save sections that count real seconds (the wet and cold of the body, a bark's timer and which he overheard, a patrol's step), not the clock.
const REAL_TIME := ["/needs", "/valley_people", "/valley_player", "/valley_surfaces", "/valley_state", "/line_memory"]
## And single fields that do, in sections that must otherwise be the same: the road's own minutes of play and the
## sky's minute at which its quiet stretch began (lane Y's pacing).
const REAL_TIME_FIELDS := {"wild_encounters": ["play_ms", "last_min"], "notice_feed": ["last_toast_ms"]}      # (the last toast's real millisecond)

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ measures

## This thread's CPU time in microseconds, or -1.
static func cpu_usec() -> int:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	if f == null:
		return -1
	var t := f.get_line().get_slice(" ", 0)
	return int(t) / 1000 if t.is_valid_int() else -1


## One frame: {wall, cpu} in ms.
func _frame() -> Dictionary:
	var w := Time.get_ticks_usec()
	var c := cpu_usec()
	await process_frame
	var wall := (Time.get_ticks_usec() - w) / 1000.0
	return {"wall": wall, "cpu": (cpu_usec() - c) / 1000.0 if c >= 0 else wall}


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func rows() -> int:
	var d: Variant = v.session.journey.get("defeats", [])
	return (d as Array).size() if d is Array else 0


func up() -> bool:
	return not v.player_actor.is_down() and v._downed_t < 0.0


## What the world holds: the Chronicle, its minute, the sky's, the purse, the people.
## Both worlds are brought to the same minute first, `past` the Chronicle's own hour (later at each defeat, so that it still
## lies ahead of the sky): the sky runs on by real seconds
## while the test looks, and the minute it has asked the Chronicle to run to is part of the hash (chunk SCHD). Under load one
## run was a minute further, and nothing else in 1.3 MB of world was different.
func world_state(past := 20) -> Dictionary:
	ValleyOrientation.pass_minutes(v, tick() + past - ValleyOrientation.visible_minute(v))
	v.session.flush_p5_day()
	return {"hash": String(v.session.chronicle.call(&"state_hash")), "tick": tick(),
		"visible": ValleyOrientation.visible_minute(v), "purse": int(v.session.surfaces.coin_of(v.local_slot)),
		"people": hash(v.session.deeds.store.snapshot()), "rows": rows()}


## What the Chronicle and the road's log hold, in words: only printed, when two worlds that should be the same are not.
func told() -> Dictionary:
	var out := {"wild": JSON.stringify(WildEncounterLog.of(v.session).to_dict(v.local_slot), "", true)}
	var ch: Object = v.session.chronicle
	for f: StringName in [&"players", &"get_realms", &"get_settlements", &"get_provinces", &"get_parties", &"get_summary", &"event_count", &"hash_line"]:
		out[String(f)] = str(ch.call(f))
	for n: Variant in ch.call(&"get_notables", 0):
		out["person " + str((n as Dictionary).get("id", 0))] = str(n)
	for sl: Dictionary in ch.call(&"players"):
		for o: Variant in ch.call(&"events_since", 0, 0.0, false).slice(-1):
			out["last"] = str(o)
	var ev: Array = v.session.chronicle.call(&"events_since", 0, 0.0, false)
	for e: Variant in ev.slice(-120):
		out["event " + str((e as Dictionary).get("id", 0))] = "%s | %s" % [str((e as Dictionary).get("tick", "")), str((e as Dictionary).get("text", ""))]
	return out


func _print_apart(a: Dictionary, b: Dictionary) -> void:
	for k: String in a.keys() + b.keys().filter(func(x: Variant) -> bool: return not a.has(x)):
		if a.get(k) != b.get(k):
			_print_cut(k, str(a.get(k, "-")), str(b.get(k, "-")))


## The two texts from a little before where they part.
func _print_cut(k: String, a: String, b: String) -> void:
	var i := 0
	while i < mini(a.length(), b.length()) and a[i] == b[i]:
		i += 1
	i = maxi(0, i - 160)
	print("    APART %s\n      card: ...%s\n      call: ...%s" % [k, a.substr(i, 420), b.substr(i, 420)])


## The save's sections by name, hashed, once every system has looked at the new hour.
func save_sections() -> Dictionary:
	var left := LOOK_S
	while left > 0.0:
		await process_frame
		left -= v.get_process_delta_time()
	v.session.flush_p5_day()
	var out := {}
	for c: Dictionary in v.session.game_session._collect_game_plan():
		if c.has("json"):
			out[String(c["tag"])] = JSON.stringify(c["json"], "", true).hash()
		for s: Array in (c.get("slots", []) as Array) + (c.get("tags", []) as Array):
			if s[1] is Dictionary:
				for k: Variant in s[1]:
					var part: Variant = s[1][k]
					if part is Dictionary and REAL_TIME_FIELDS.has(String(k)):
						part = (part as Dictionary).duplicate()
						for f: String in REAL_TIME_FIELDS[String(k)]:
							(part as Dictionary).erase(f)
					if part is Dictionary and String(k) == "road_life" and (part as Dictionary).get("met") is Dictionary:
						# What a passer-by has told him of who is on the roads: it is told when somebody of the town comes within nine metres, by where
						# they happen to walk in that second of play (RoadLife._hear), and not by the clock. Whom he has met himself stays.
						part = (part as Dictionary).duplicate(true)
						for id: Variant in ((part as Dictionary)["met"] as Dictionary).keys():
							if String(id).ends_with(":heard") or String(id).begins_with("trade:heard:"):
								((part as Dictionary)["met"] as Dictionary).erase(id)
					if part is Dictionary and String(k) == "valley_court":
						part = _without_the_watch(part as Dictionary)
					var text := JSON.stringify(part, "", true)
					_texts[text.hash()] = text
					out["%s/%s/%s" % [c["tag"], s[0], k]] = text.hash()
	return out


## The court's section but for the night (`night.slots.<n>.word`) in which a watchman last had a word for him: that is had when
## one on his round comes within seven metres of him, by the seconds that pass while he stands there.
static func _without_the_watch(court: Dictionary) -> Dictionary:
	var out := court.duplicate(true)
	for s: Variant in ((out.get("night", {}) as Dictionary).get("slots", {}) as Dictionary).values():
		(s as Dictionary).erase("word")
	return out


static func differing(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in a.keys() + b.keys().filter(func(x: Variant) -> bool: return not a.has(x)):
		if a.get(k) != b.get(k) and not REAL_TIME.any(func(r: String) -> bool: return k.ends_with(r)):
			out.append(k)
			_say_apart(k, str(_texts.get(a.get(k), "")), str(_texts.get(b.get(k), "")))
	return out


static var _apart := PackedStringArray()      # where they parted, for the row itself
static var _texts := {}      # the sections' words by their hash, so that two that differ can be told apart

## Where two sections part, a little before and after it.
static func _say_apart(k: String, a: String, b: String) -> void:
	var i := 0
	while i < mini(a.length(), b.length()) and a[i] == b[i]:
		i += 1
	_apart.append("%s: %s / %s" % [k, a.substr(maxi(0, i - 60), 90), b.substr(maxi(0, i - 60), 90)])
	print("    %s parts at %d:\n      %s\n      %s" % [k, i, a.substr(maxi(0, i - 160), 420), b.substr(maxi(0, i - 160), 420)])


# ------------------------------------------------------------------ the fall

## Downs him and brings the wake near (2.5 s on the ground cut short).
func _fall() -> void:
	v.last_defeat = {}
	v.player_actor._down()
	await _frames(3)
	v._downed_t = 2.6


## A defeat from the fall to `after` frames past the wake: {ok, wall, cpu, frames, seen: the minutes that passed in frames without the card, saves}.
func _defeat(after := 60) -> Dictionary:
	var t0 := tick()
	await _fall()
	v.living_clock.reset_perf()
	var worst := {"wall": 0.0, "cpu": 0.0}
	var seen := 0
	var covered := false
	var saves := v.autosave_manager.get_history().size()
	var was := tick()
	var at := -1
	var n := 0
	var left := after
	var ran := false
	var wholes := 0
	var gone := -1
	var settled := -1                      # -1 the card has not gone, 1 when it went nothing of the wake was still to come, 0 it was
	while n < 2000 and left > 0:
		var f := await _frame()
		n += 1
		if float(f["cpu"]) > float(worst["cpu"]):
			at = n
		worst["wall"] = maxf(worst["wall"], f["wall"])
		worst["cpu"] = maxf(worst["cpu"], f["cpu"])
		seen += 0 if covered else tick() - was
		was = tick()
		covered = ValleyPassage.is_running(v) and bool(veil().call(&"is_up"))
		if not v.last_defeat.is_empty():
			left -= 1
		if settled < 0 and ran and not ValleyPassage.is_running(v):
			settled = int(v._pages_laid and not v.ai_director.clock.jumped() and absi(ValleyOpenSky.of(v)._land_snow._tick - tick()) < WeLandSnow.LEAP_TICKS
				and absf(v.ai_director.clock.day() * 1440.0 + v.ai_director.clock.minute_f() - v.ai_director.weather_life._clock_at) < 45.0)
			gone = n
		if ValleyPassage.is_running(v):
			wholes = v.hud.wholes
		elif gone >= 0 and n == gone + 2 and v.hud.wholes != wholes:
			settled = 0                       # the first frame he saw had to ask for all that is in reach
		ran = ran or ValleyPassage.is_running(v)
	return {"settled": settled, "ok": left == 0 and up() and not paused, "wall": worst["wall"], "cpu": worst["cpu"], "frames": n, "at": at, "seen": seen, "saves": v.autosave_manager.get_history().size() - saves,
		"hours_ms": int(v.living_clock.perf_report()["max_step_usec"]) / 1000.0, "minutes": tick() - t0}


## Into the middle of the hours: the card is up and the Chronicle has moved an hour but not four. The steps are the
## passage's own, taken here one at a time so that the middle is the middle on any machine.
func _to_the_middle() -> bool:
	var t0 := tick()
	await _fall()
	for _i in 60:
		if ValleyPassage.is_running(v):
			break
		await process_frame
	if not ValleyPassage.is_running(v):
		return false
	v.living_clock.step_passage()
	v.living_clock.step_passage()
	return tick() - t0 == 120 and paused and veil() != null and bool(veil().call(&"is_up"))


func veil() -> CanvasLayer:
	var l := FlagonDoor.launcher_of(v)
	return l.call(&"loading_veil") if l != null else null


## Waits for the wake (when one is due) and the card's going.
func _settle() -> void:
	for _i in 600:
		if not ValleyPassage.is_running(v) and up() and not veil().visible:
			break
		await process_frame
	await _frames(5)


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


## The hero stands in a live world, with nothing of a defeat about him.
func free_of_it() -> bool:
	return up() and not paused and not ValleyPassage.is_running(v) and not v.living_clock.passing() \
		and not veil().visible and v.defeat_plan.is_empty()


## A file's minute and its rows of defeat, read by a session of its own.
func _in_file(path: String) -> Dictionary:
	var s := ValleySession.new()
	var r: Dictionary = s.load_valley(path)
	var out := {"ok": bool(r.get("ok", false)), "error": String(r.get("error", "")), "tick": -1, "rows": -1}
	if bool(out["ok"]):
		out["tick"] = int(s.chronicle.call(&"get_tick"))
		out["rows"] = (s.journey.get("defeats", []) as Array).size()
	s.release()
	return out


static func file_is_whole(f: Dictionary, want_tick: int, want_rows: int) -> bool:
	return bool(f["ok"]) and int(f["tick"]) == want_tick and int(f["rows"]) == want_rows


# ------------------------------------------------------------------ the run

func _begin(tag: String) -> Dictionary:
	var j: Dictionary = await ZJ.begin(self, tag, "old_empire", 11, "market_craft", RULES)
	v = j.get("v")
	if v != null and v.hud_orchestrator != null and v.hud_orchestrator.music_director != null:
		# In a window the music's stems are made on a worker at boot (WorldHudOrchestrator); headless the first use makes
		# them in the frame (0.1 s each), which no player meets.
		v.hud_orchestrator.music_director.prewarm_stems()
	if bool(j.get("ok", false)):
		await _frames(60)
	return j


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ---- B: in one call ----
	var j: Dictionary = await _begin("defeat_frame_b")
	if not _gate("DF0", bool(j.get("ok", false)), "New Journey boots the valley (one-call run)", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	v.defeat_behind_fade = false
	var b_states: Array = []
	var b_sections: Array = []
	var b_told: Array = []
	var b_seen := 0
	for i in 3:
		var d := await _defeat()
		b_seen = maxi(b_seen, int(d["seen"]))
		b_states.append(world_state(20 + 15 * i))
		b_told.append(told())
		b_sections.append(await save_sections())
		print("    one call %d: longest frame %.0f ms (cpu %.0f)" % [i, d["wall"], d["cpu"]])
	# the plant for DF3: a save let go in the wake, as the end of the fight did
	_ask_save()
	var b_saves := v.autosave_manager.get_history().size()
	await _fall()
	v._downed_t = -1.0
	v.autosave_manager.set_slot_blocked(v.local_slot, AutosaveManager.BLOCK_COMBAT, false)
	v._wake_from_defeat()
	v._revive_grace_t = 0.0
	var planted := {"wall": 0.0, "cpu": 0.0}
	for _i in 20:
		var f := await _frame()
		planted = {"wall": maxf(planted["wall"], f["wall"]), "cpu": maxf(planted["cpu"], f["cpu"])}
	b_saves = v.autosave_manager.get_history().size() - b_saves
	await LJ.finish(self, j)
	await _frames(10)

	# ---- A: behind the card ----
	j = await _begin("defeat_frame_a")
	if not _gate("DF0a", bool(j.get("ok", false)), "New Journey boots the valley (the card's run)", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	var same := true
	var whole := true
	var diff := PackedStringArray()
	var said := PackedStringArray()
	for i in 3:
		var d := await _defeat()
		whole = whole and bool(d["ok"]) and int(d["minutes"]) == HOURS * 60
		var st := world_state(20 + 15 * i)
		if st != b_states[i]:
			_print_apart(told(), b_told[i])
		same = same and st == b_states[i]
		said.append("%d: %s tick %d%s" % [i, st["hash"], st["tick"], "" if st == b_states[i] else " WANT %s" % str(b_states[i])])
		diff.append_array(differing(await save_sections(), b_sections[i]))
		print("    behind the card %d: %d frames, longest %.0f ms (cpu %.0f), hours %.1f ms" % [i, d["frames"], d["wall"], d["cpu"], d["hours_ms"]])
	_gate("DF1", same and whole, "the hours behind the card leave the world the single call leaves", "; ".join(said))
	_gate("DF1b", diff.is_empty(), "and the same save, section by section", ", ".join(diff) + ("  " + " | ".join(_apart) if not diff.is_empty() else ""))
	ValleyOrientation.pass_minutes(v, (HOURS - 1) * 60)
	var short := world_state()
	ValleyOrientation.pass_minutes(v, 60)
	_gate("DF2", short["hash"] != world_state()["hash"], "PLANTED FAULT: an hour fewer is another hash", String(short["hash"]))

	# ---- the frame, with a save waiting, and up the barrow's stair ----
	var seen := 0
	var saves := 0
	var ok := true
	var settled := PackedInt32Array()
	var saves0 := 0
	var rows0 := 0
	for barrow: bool in [false, true]:         # both over midnight, the heaviest four hours; the barrow last (DF5 reads on)
		ValleyOrientation.pass_minutes(v, posmod(22 * 60 - ValleyOrientation.visible_minute(v), 1440))
		v.session.flush_p5_day()
		if barrow:
			v.action_toggle_dungeon()
		await _frames(30)
		v._revive_grace_t = 5.0                # the fight holds the save that is asked for now
		_ask_save()
		saves0 = v.autosave_manager.get_history().size()
		rows0 = rows()
		var d := await _defeat()
		ok = ok and bool(d["ok"]) and int(d["minutes"]) == HOURS * 60 and not v._in_dungeon
		settled.append(d["settled"])
		seen += int(d["seen"])
		saves += int(d["saves"])
		print("    %s over midnight, a save waiting: %d frames, longest %.0f ms (cpu %.0f, frame %d), an hour's step %.1f ms" % [
			"out of the barrow" if barrow else "in the open", d["frames"], d["wall"], d["cpu"], d["at"], d["hours_ms"]])
	_gate("DF3", ok and seen < 60 and saves == 0, "the hours pass behind the card, not in a frame he sees, and no frame of the defeat or the wake holds a save",
		"%d minutes without the card, %d saves" % [seen, saves])
	_gate("DF6", settled.size() >= 2 and not settled.has(0) and not settled.has(-1), "when the card goes the pages are dressed, everybody stands where the new hour has them, the snow lies as it does then and the words for what is in reach are asked", str(settled))
	_gate("DF4", b_seen >= HOURS * 60 and b_saves > 0, "PLANTED FAULTS: the hours in one call and a save let go in the wake are counted",
		"%d minutes without the card, %d saves (longest %.0f ms, cpu %.0f)" % [b_seen, b_saves, planted["wall"], planted["cpu"]])
	var waited := v.autosave_manager.get_history().size() == saves0 and v.autosave_manager.has_pending()
	for _i in 3000:
		if v.autosave_manager.get_history().size() > saves0:
			break
		await process_frame
	var hist := v.autosave_manager.get_history()
	var f_auto := _in_file(String((hist.back() as Dictionary).get("path", ""))) if hist.size() > saves0 else {"ok": false}
	_gate("DF5", waited and bool(f_auto["ok"]) and file_is_whole(f_auto, tick(), rows0 + 1), "the waiting autosave comes after the grace, with the defeat in it",
		"waited %s, %s, tick %d rows %d" % [str(waited), str(f_auto), tick(), rows()])

	ValleyPassage.planted_no_settling = true
	v.action_toggle_dungeon()
	await _frames(30)
	var hasty := await _defeat()
	ValleyPassage.planted_no_settling = false
	_gate("DF6p", int(hasty["settled"]) == 0, "PLANTED FAULT: a card that goes with the wake itself is seen", str(hasty["settled"]))

	await _interruptions()

	# ---- leaving in the middle ----
	var mid := await _to_the_middle()
	var launcher: RealmLauncher = j["launcher"]
	var card := veil()
	var clock: LivingClock = v.living_clock
	launcher.return_to_menu()
	var at_once := not paused and (not is_instance_valid(clock) or not clock.passing())
	await _frames(10)
	_gate("DI5", mid and at_once and not paused and is_instance_valid(card) and not card.visible and not bool(card.call(&"is_up"))
			and launcher.menu_node != null and launcher.menu_node.visible, "leaving to the title in the middle: no card, no paused tree",
		"in the middle %s, paused %s, card %s" % [str(mid), str(paused), str(card.visible)])
	await _end(j, base_orphans)


## An autosave the minimum gap no longer holds, as a deed's an hour into play.
func _ask_save() -> void:
	v.autosave_manager.advance_clock(3600.0)
	v.autosave_manager.request_autosave(AutosaveManager.TRIGGER_DEED_MAJOR, {"session": v.session.game_session, "label": "defeat frame"})
	v.autosave_manager.advance_clock(120.0)


func _interruptions() -> void:
	# ---- a second defeat ----
	var t0 := tick()
	var r0 := rows()
	var seq0 := v._defeat_seq
	var mid := await _to_the_middle()
	v.player_actor.receive_hit({"push": Vector3.FORWARD, "damage": 50.0, "kind": &"cut", "zone": &"torso", "attacker": null, "swing": &"left"})
	v.player_actor._down()
	v._wake_from_defeat()
	await _settle()
	await _frames(60)
	_gate("DI1", mid and free_of_it() and once(t0, r0, seq0), "a second blow in the middle: one defeat, one row, four hours",
		"in the middle %s, +%d min, +%d rows, +%d defeats" % [str(mid), tick() - t0, rows() - r0, v._defeat_seq - seq0])
	v.session.journey["defeats"] = (v.session.journey["defeats"] as Array) + [{"slot": v.local_slot, "outcome": "planted"}]
	_gate("DI1p", not once(t0, r0, seq0), "PLANTED FAULT: a second row is seen")
	(v.session.journey["defeats"] as Array).pop_back()

	# ---- keys, then saves ----
	var qs := v.quick_save_path()
	DirAccess.remove_absolute(qs)
	t0 = tick()
	r0 = rows()
	mid = await _to_the_middle()
	var sw0 := int(veil().get(&"swallowed"))
	_key(KEY_F5)
	_key(KEY_ESCAPE)
	var swallowed := int(veil().get(&"swallowed")) - sw0
	_gate("DI2", mid and swallowed == 4 and not FileAccess.file_exists(qs) and not v._is_any_modal_open(), "F5 and Escape go nowhere under the card",
		"swallowed %d of 4, file %s, menu %s" % [swallowed, str(FileAccess.file_exists(qs)), str(v._is_any_modal_open())])
	var running := ValleyPassage.is_running(v)
	var sr: Dictionary = v.action_quick_save(true)
	var whole := free_but_card()
	var f := _in_file(qs)
	await _settle()
	_gate("DI3", running and bool(sr.get("ok", false)) and whole and file_is_whole(f, t0 + HOURS * 60, r0 + 1) and free_of_it() and tick() == t0 + HOURS * 60 and rows() == r0 + 1,
		"a save in the middle holds the whole defeat, once", "%s, want tick %d rows %d; after: tick %d rows %d" % [str(f), t0 + HOURS * 60, r0 + 1, tick(), rows()])
	# the autosave manager's own way to a file, which goes through no valley code
	t0 = tick()
	r0 = rows()
	mid = await _to_the_middle()
	var ar: Dictionary = v.autosave_manager.save_on_exit(v.session.game_session, "in the middle")
	f = _in_file(String(ar.get("path", "")))
	await _settle()
	_gate("DI3b", mid and file_is_whole(f, t0 + HOURS * 60, r0 + 1) and free_of_it(), "an autosave in the middle too", str(f) + " " + str(ar.get("error", "")))
	t0 = tick()
	r0 = rows()
	mid = await _to_the_middle()
	v.session.game_session.before_save = Callable()
	var pr: Dictionary = v.session.save_valley(qs + ".planted.rlmsav")
	f = _in_file(String(pr.get("path", "")))
	await _settle()
	_gate("DI3p", mid and bool(f["ok"]) and not file_is_whole(f, t0 + HOURS * 60, r0 + 1), "PLANTED FAULT: without GameSession.before_save the file is short", str(f))

	# ---- a load ----
	v.action_quick_save(true)
	var saved := tick()
	var saved_rows := rows()
	mid = await _to_the_middle()
	seq0 = v._defeat_seq
	var lr: Dictionary = v.action_quick_load(true)
	_gate("DI4p", _refuses_a_hero_still_down(), "PLANTED FAULT: a hero left down after the load is seen")
	await _settle()
	await _frames(120)
	var live := v.is_processing_unhandled_input() and v.player_ctrl.input_enabled and not bool(veil().call(&"is_up"))
	_gate("DI4", mid and bool(lr.get("ok", false)) and free_of_it() and live and tick() == saved and rows() == saved_rows and v._defeat_seq == seq0,
		"a load in the middle leaves the defeat behind", "%s tick %d (saved %d) rows %d (%d) defeats +%d, keys live %s" % [
		str(lr.get("error", "")), tick(), saved, rows(), saved_rows, v._defeat_seq - seq0, str(live)])
	# and a load that fails leaves it running
	mid = await _to_the_middle()
	t0 = tick() - 120
	r0 = rows()
	var keep := v.quick_save_base
	v.quick_save_base = qs + ".none.rlmsav"
	lr = v.action_quick_load(true)
	v.quick_save_base = keep
	var still := ValleyPassage.is_running(v)
	await _settle()
	_gate("DI4b", mid and not bool(lr.get("ok", false)) and still and tick() == t0 + HOURS * 60 and rows() == r0 + 1 and free_of_it(),
		"a load that fails in the middle loses nothing of it", "running %s, +%d min, +%d rows" % [str(still), tick() - t0, rows() - r0])


func once(t0: int, r0: int, seq0: int) -> bool:
	return tick() - t0 == HOURS * 60 and rows() == r0 + 1 and v._defeat_seq == seq0 + 1


## Right after a finished passage: only its card may still be fading.
func free_but_card() -> bool:
	return up() and not paused and not ValleyPassage.is_running(v) and not v.living_clock.passing()


func _refuses_a_hero_still_down() -> bool:
	v._downed_t = 0.0
	var seen := not free_but_card()
	v._downed_t = -1.0
	return seen


func _end(j: Dictionary, base_orphans: int) -> void:
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("DI6", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("DEFEAT FRAME: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
