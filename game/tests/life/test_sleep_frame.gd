extends SceneTree
## Cloud X (lead 19:10 ET item 1, QA AUDIT_2 "waking from a sleep 2-9 s"): the hours of a sleep, and of a long wait, pass
## behind the loading card a little a frame (ValleyOrientation.pass_then, ValleyPassage), and the world is the one the
## single call makes. Two New Journeys of one seed, needs on:
##   B  hours_behind_card off (as every headless suite runs).   A  hours_behind_card and autosave_behind_play on, as in a window.
##   SF0  both boot
##   SF1  the Flagon's room by walk, E and the card's button; two more nights; a wait to dusk:
##        the same Chronicle hash, tick, sky, purse, people, needs and body after
##        each, and (SF1b) the same save, section by section, but for what counts real seconds
##        (when he overheard a traveller after the wake follows real seconds: held to 3 minutes; SF1p plants 4)
##   SF2  PLANTED FAULT: an hour fewer is another hash
##   SF3  no frame from the button to 60 frames after the wake is over 0.1 s, the sleep's own save with it
##   SF4  PLANTED FAULT: a frame that works 120 ms more while the hours pass is over it (the single call itself is not, on a quick machine)
##   SF5  the words and the save come on the wake, not before it: while the hours pass neither has come
##   SF6  the save made by the wake holds the morning
##   SF6b the session read a part a frame (GameSession.read_ahead) is the session read at once
##   SF7  a quick save in the middle holds the whole night, once; SF8 a load in the middle drops the night
##   SF9  leaving to the title in the middle: no card, no paused tree; SF10 zero errors and orphans
##   SF11 hours that pass in one go are lived by the Chronicle in the weather that lies here as they begin, however lately it
##        came. PLANTED: told only at the next quarter second, as before. SF12: the same of whom death may not take
## Frame time is this thread's CPU time, best of up to three nights (see test_defeat_frame).
##   godot --headless --path game --script res://tests/life/test_sleep_frame.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const DF := preload("res://tests/life/test_defeat_frame.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const LIMIT_MS := 100.0
const REPEATS := 3
## Beside test_defeat_frame's: what is learnt by walking, who walks the roads and what they called out follow real seconds too.
const REAL_TIME := ["/skill_book", "/wild_encounters", "/line_memory"]
const WOKE := "You take a room for the night"

## SF4's planted fault.
class Slow extends Node:
	var v: LivingValley = null
	var did := false
	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_d: float) -> void:
		if did or not v.living_clock.passing():
			return
		did = true
		var t := Time.get_ticks_usec()
		while Time.get_ticks_usec() - t < 120000:
			pass

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func rests() -> int:
	return int(v.session.surfaces.player_state(v.local_slot).get("rest_count", 0))


## Read when the Chronicle knows the weather that lies here now: play tells it within a quarter second, and a hash taken sooner or
## later than that is another one of the same world. The people are read after the look (_live): who comes to the door on the new
## day is written among them by the next ticks of play.
func world_state() -> Dictionary:
	v.session.flush_p5_day()
	ValleyWeRoads.tell_before_hours(v)
	return {"hash": String(v.session.chronicle.call(&"state_hash")), "tick": tick(),
		"purse": int(v.session.surfaces.coin_of(v.local_slot)), "rests": rests(),
		"hp": v.player_actor.vitals.hp}


var _people := {}                   # hash -> snapshot: what parts them is printed when they differ
var _heard: Array = []              # a state's: sid -> [first, last], the sky's minutes

func save_sections() -> Dictionary:
	var left := DF.LOOK_S
	while left > 0.0:
		await process_frame
		left -= v.get_process_delta_time()
	v.session.flush_p5_day()
	var out := {}
	var road: Dictionary = RoadLifeLog.of(v.session).slot(v.local_slot)["met"]
	var heard := {}
	for sid: String in road:
		if sid.ends_with(":heard"):            # overheard once he is awake, by the real seconds then: held to 3 minutes, as the sky's
			heard[sid] = [int(road[sid]["first"]), int(road[sid]["last"])]
	_heard.append(heard)
	for c: Dictionary in v.session.game_session._collect_game_plan():
		if c.has("json"):
			out[String(c["tag"])] = JSON.stringify(c["json"], "", true).hash()
		for s: Array in (c.get("slots", []) as Array) + (c.get("tags", []) as Array):
			if s[1] is Dictionary:
				for k: Variant in s[1]:
					var part: Variant = s[1][k]
					if String(k) == "road_life" and part is Dictionary:
						part = (part as Dictionary).duplicate(true)
						for sid: String in heard:
							if (part.get("met", {}) as Dictionary).has(sid):
								part["met"][sid].erase("first")
								part["met"][sid].erase("last")
					var text := JSON.stringify(part, "", true)
					DF._texts[text.hash()] = text
					out["%s/%s/%s" % [c["tag"], s[0], k]] = text.hash()
	return out


## Lets the passage and its card go.
func _settle() -> void:
	for _i in 900:
		var l := FlagonDoor.launcher_of(v)
		var card: CanvasLayer = l.call(&"loading_veil") if l != null else null
		if not ValleyPassage.is_running(v) and not paused and (card == null or not card.visible):
			break
		await process_frame
	await _frames(3)


func _to_hour(h: int) -> void:
	ValleyOrientation.pass_minutes(v, posmod(h * 60 - ValleyOrientation.visible_minute(v), 1440))
	v.session.flush_p5_day()


## The rest card, opened as the interact key opens it.
func _rest_card() -> ValleyRest:
	var rq := ValleyRest.of(v)
	for _t in 4:
		if rq.card_open():
			return rq
		await LJ.stand_for_rest(self, v)
		await LJ.press(self, v, &"interact")
		await _frames(3)
	return rq


## Presses `id` on the open card and runs to `after` frames past the end: the longest frame {cpu, wall, frames}.
func _press(rq: ValleyRest, id: String, after := 60) -> Dictionary:
	var out := {"cpu": 0.0, "wall": 0.0, "frames": 0, "at": -1, "early": false, "ran": false}
	var saves0 := v.autosave_manager.get_history().size()
	var busy := v.autosave_manager.is_in_flight()       # the timer's save, begun before the button
	v.hud._status_toast_lbl.text = ""
	var c0 := DF.cpu_usec()
	var w0 := Time.get_ticks_usec()
	rq._card.choice_selected.emit(id)
	var left := after
	while left > 0 and int(out["frames"]) < 2000:
		await process_frame
		out["frames"] += 1
		var wall := (Time.get_ticks_usec() - w0) / 1000.0
		var cpu := (DF.cpu_usec() - c0) / 1000.0 if c0 >= 0 else wall
		c0 = DF.cpu_usec()
		w0 = Time.get_ticks_usec()
		if cpu > float(out["cpu"]):
			out["cpu"] = cpu
			out["at"] = out["frames"]
		out["wall"] = maxf(out["wall"], wall)
		if ValleyPassage.is_running(v):
			out["ran"] = true
		if v.living_clock.passing():
			out["early"] = bool(out["early"]) or v.hud._status_toast_lbl.text.contains(WOKE) \
				or (not busy and (v.autosave_manager.get_history().size() > saves0 or v.autosave_manager.is_in_flight()))
		if not ValleyPassage.is_running(v):
			left -= 1
	await _settle()
	return out


func _begin(tag: String, behind: bool) -> Dictionary:
	var j: Dictionary = await ZJ.begin(self, tag)
	v = j.get("v")
	if v != null and v.hud_orchestrator != null and v.hud_orchestrator.music_director != null:
		v.hud_orchestrator.music_director.prewarm_stems()
	if bool(j.get("ok", false)):
		v.hours_behind_card = behind
		v.autosave_behind_play = behind
		v.session.surfaces.credit_coin(v.local_slot, 500)
		await _frames(60)
	return j


## The nights both runs live: what the world holds after each, and its save.
func _live(states: Array, sections: Array) -> Dictionary:
	var best := {"cpu": INF}
	var early := false
	var ran := true
	var sky: Array = []
	for i in REPEATS:
		_to_hour(21)
		v.autosave_manager.advance_clock(3600.0)
		var d := await _press(await _rest_card(), "sleep")
		early = early or bool(d["early"])
		ran = ran and bool(d["ran"])
		sky.append(ValleyOrientation.visible_minute(v))
		states.append(world_state())
		sections.append(await save_sections())
		states.back()["people"] = _people_hash()
		print("    %d s, night %d: %d frames, longest cpu %.0f ms (frame %d), clock %.0f" % [Time.get_ticks_msec() / 1000, i, d["frames"], d["cpu"], d["at"], d["wall"]])
		if float(d["cpu"]) < float(best["cpu"]):
			best = d
	# The wait is counted from the minute at which the card opens, and the sky goes on a minute a second until the button: a second's
	# difference ended it a minute later, and the Chronicle's hash holds the minute it was run to. The sky stands still for this move.
	v.atmosphere_rig.clock_running = false
	_to_hour(10)
	var rq := await _rest_card()
	var w := await _press(rq, "wait_dusk")
	sky.append(ValleyOrientation.visible_minute(v))
	states.append(world_state())
	v.atmosphere_rig.clock_running = true
	sections.append(await save_sections())
	states.back()["people"] = _people_hash()
	print("    wait to dusk: %d frames, longest cpu %.0f ms (frame %d)" % [w["frames"], w["cpu"], w["at"]])
	best["sky"] = sky
	best["early"] = early
	best["ran"] = ran and bool(w["ran"])
	best["wait_cpu"] = w["cpu"]
	return best


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await _begin("sleep_frame_b", false)
	if not _gate("SF0", bool(j.get("ok", false)), "New Journey boots the valley (one-call run)", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	var bs: Array = []
	var bsec: Array = []
	var b := await _live(bs, bsec)
	await LJ.finish(self, j)
	await _frames(10)

	j = await _begin("sleep_frame_a", true)
	if not _gate("SF0a", bool(j.get("ok", false)), "New Journey boots the valley (the card's run)", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	var as_: Array = []
	var asec: Array = []
	var a := await _live(as_, asec)
	var bad := PackedStringArray()
	var diff := PackedStringArray()
	for i in bs.size():
		# the sky's own minute runs on with real seconds after the wake; it stood still for the wait, which is held to the minute
		if as_[i] != bs[i] or absi(int(a["sky"][i]) - int(b["sky"][i])) > (3 if i < REPEATS else 0):
			bad.append("%d: %s WANT %s" % [i, str(as_[i]), str(bs[i])])
			if as_[i]["people"] != bs[i]["people"]:
				DF._say_apart("%d:people" % i, _people_text(as_[i]["people"]), _people_text(bs[i]["people"]))
		for k: String in DF.differing(asec[i], bsec[i]):
			if not REAL_TIME.any(func(e: String) -> bool: return k.ends_with(e)):
				diff.append("%d:%s" % [i, k])
		for w: String in _heard_apart(_heard[bs.size() + i], _heard[i]):
			diff.append("%d:%s" % [i, w])
	_gate("SF1", bad.is_empty() and bool(a["ran"]) and not bool(b["ran"]), "sleeps and a wait behind the card leave the world the single call leaves",
		"; ".join(bad) if not bad.is_empty() else "%d moves, last %s" % [bs.size(), bs.back()["hash"]])
	_gate("SF1b", diff.is_empty(), "and the same save, section by section", ", ".join(diff))
	var at := {"x:heard": [1000, 1000]}
	_gate("SF1p", _heard_apart({"x:heard": [1003, 1003]}, at).is_empty() and _heard_apart({"x:heard": [1004, 1004]}, at).size() == 1 \
		and _heard_apart({"x:heard": [1000, 996]}, at).size() == 1, "PLANTED FAULT: a traveller overheard more than 3 minutes apart is a difference")
	_gate("SF3", float(a["cpu"]) < LIMIT_MS and float(a["wait_cpu"]) < LIMIT_MS, "no frame of the sleep, the wake, its save or the wait over %.0f ms" % LIMIT_MS,
		"sleep %.0f ms, wait %.0f ms" % [a["cpu"], a["wait_cpu"]])
	print("    the single call with its save: %.0f ms" % b["cpu"])
	_gate("SF5", not bool(a["early"]), "neither the words nor the save come before the wake")

	# ---- the file the wake writes ----
	for _i in 600:
		if not v.autosave_manager.is_in_flight() and not v.autosave_manager.has_pending():
			break
		await process_frame
	_to_hour(21)
	var n0 := v.autosave_manager.get_history().size()
	var rq := await _rest_card()
	for _i in 6000:                        # the timer's own save, asked for by the hours just moved, goes first
		if not v.autosave_manager.is_in_flight() and not v.autosave_manager.has_pending():
			break
		v.autosave_manager.advance_clock(1.0)
		await process_frame
	v.autosave_manager.advance_clock(300.0)
	n0 = v.autosave_manager.get_history().size()
	await _press(rq, "sleep", 1)
	var morning := tick()
	for _i in 6000:
		if v.autosave_manager.get_history().size() > n0:
			break
		await process_frame
	var hist := v.autosave_manager.get_history()
	var f := _in_file(String((hist.back() as Dictionary).get("path", ""))) if hist.size() > n0 else {"ok": false}
	_gate("SF6", bool(f["ok"]) and int(f.get("tick", -1)) == morning and int(f.get("rests", -1)) == rests(), "the sleep's save holds the morning",
		"%s, want tick %d rests %d" % [str(f), morning, rests()])

	# ---- the reading in parts ----
	var gs := v.session.game_session
	paused = true
	RealmRng.hold_encoding = true
	var whole := _plan_hash(gs)
	RealmRng.hold_encoding = false
	var turns := 1
	while not gs.read_ahead(500):
		turns += 1
	var parts := _plan_hash(gs)
	v.session.surfaces.credit_coin(v.local_slot, 1)
	var stale := _plan_hash(gs)
	gs.drop_read_ahead()
	RealmRng.hold_encoding = true
	var moved := _plan_hash(gs)
	RealmRng.hold_encoding = false
	paused = false
	_gate("SF6b", turns > 3 and parts == whole, "read a part a frame, the save is the one read at once", "%d turns" % turns)
	_gate("SF6p", stale == parts and moved != parts, "PLANTED FAULT: a purse changed in between is missing from it, and the check sees that")

	# ---- interruptions ----
	var qs := v.quick_save_path()
	var r0 := rests()
	var m := await _to_the_middle()
	var sr: Dictionary = v.action_quick_save(true)
	f = _in_file(qs)
	await _settle()
	_gate("SF7", bool(m["ok"]) and bool(sr.get("ok", false)) and int(f.get("tick", -1)) == tick() and int(f.get("rests", -1)) == r0 + 1
		and ValleyOrientation.visible_minute(v) == int(m["wake"]), "a save in the middle holds the whole night, once", "%s, %s, now %d" % [str(m), str(f), ValleyOrientation.visible_minute(v)])
	var saved := tick()
	m = await _to_the_middle()
	var lr: Dictionary = v.action_quick_load(true)
	await _settle()
	await _frames(30)
	_gate("SF8", bool(m["ok"]) and bool(lr.get("ok", false)) and tick() == saved and rests() == r0 + 1 and not v.living_clock.passing(),
		"a load in the middle leaves the night behind", "%s tick %d, saved %d, rests %d" % [str(lr.get("error", "")), tick(), saved, rests()])
	var told := await _hours_after_a_change("blizzard", false)
	var late := await _hours_after_a_change("clear", true)
	_gate("SF11", told["new"] and told["lived"] and late["new"] and not late["lived"], "the hours are lived in the weather they begin in; PLANTED: told late they are not", "%s / %s" % [told, late])
	var bound := _hour_of_the_bound(false)
	var unbound := _hour_of_the_bound(true)
	_gate("SF12", not bound.is_empty() and bound == ValleyLivesLife._spare(v) and unbound.is_empty(), "nor is anybody taken who is bound to him as they begin; PLANTED: told late nobody is known to be bound", "%s / %s" % [bound, unbound])
	v.set_live_weather("auto")
	_to_hour(21)
	var slow := Slow.new()
	slow.v = v
	root.add_child(slow)
	var sd := await _press(await _rest_card(), "sleep")
	_gate("SF4", slow.did and float(sd["cpu"]) >= LIMIT_MS, "PLANTED FAULT: a frame with 120 ms of work in the hours is over the limit", "%.0f ms, frame %d" % [sd["cpu"], sd["at"]])
	slow.queue_free()
	var h0 := String(v.session.chronicle.call(&"state_hash"))
	ValleyOrientation.pass_minutes(v, 8 * 60)
	var short := String(v.session.chronicle.call(&"state_hash"))
	ValleyOrientation.pass_minutes(v, 60)
	_gate("SF2", short != String(v.session.chronicle.call(&"state_hash")) and short != h0, "PLANTED FAULT: an hour fewer is another hash", short)
	m = await _to_the_middle()
	var launcher: RealmLauncher = j["launcher"]
	var card: CanvasLayer = launcher.call(&"loading_veil")
	launcher.return_to_menu()
	await _frames(10)
	_gate("SF9", bool(m["ok"]) and not paused and not card.visible and launcher.menu_node.visible, "leaving in the middle: no card, no paused tree", str(m))
	await _end(j, base_orphans)


func _people_hash() -> int:
	var b: PackedByteArray = v.session.deeds.store.snapshot()
	_people[hash(b)] = b
	return hash(b)


func _people_text(h: int) -> String:
	return JSON.stringify(bytes_to_var(_people[h]), "", true)


## Who was overheard in both lives, but more than 3 of the sky's minutes apart. Not to the minute, as all else in the save is: it
## happens after the wake, on the first real seconds he stands there, and a slow machine has other seconds.
static func _heard_apart(ha: Dictionary, hb: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for sid: String in hb:
		if ha.has(sid) and (absi(ha[sid][0] - hb[sid][0]) > 3 or absi(ha[sid][1] - hb[sid][1]) > 3):
			out.append("heard %s at %s / %s" % [sid, ha[sid], hb[sid]])
	return out


## The session's sections as a save writes them.
static func _plan_hash(gs: GameSession) -> int:
	return hash(GameSession.encode_game_plan(gs._collect_game_plan()))


## The weather turns to `state` and an hour passes before the road's quarter second is round: whether that was news, and
## whether the Chronicle was told as the hour began.
func _hours_after_a_change(state: String, late: bool) -> Dictionary:
	var ch: Object = v.session.chronicle
	var roads := ValleyWeRoads.of(v)
	roads._accum = -1.0e6
	v.set_live_weather(state)
	await _frames(1)
	var want := ValleyWeRoads.road_weather(v.session)
	var is_new := not ValleyWeRoads._same(ch.call(&"get_road_weather"), want)
	var t0 := tick()
	ValleyOrientation.planted_tells_late = late
	ValleyOrientation.pass_minutes(v, 60)
	ValleyOrientation.planted_tells_late = false
	roads._accum = 0.0
	var now: Dictionary = ch.call(&"get_road_weather")
	return {"new": is_new, "lived": ValleyWeRoads._same(now, want) and int(now.get("since", 0)) <= t0 + 1, "want": want, "told": now, "from": t0}


## Who is known to be bound to a player in an hour begun before the lives' half second is round, nobody being known before it.
func _hour_of_the_bound(late: bool) -> Array:
	var st := ValleyLivesLife.lives(v)
	st["spare"] = []
	ValleyOrientation.planted_tells_late = late
	ValleyOrientation.pass_minutes(v, 60)
	ValleyOrientation.planted_tells_late = false
	return (st["spare"] as Array).duplicate()


## Into a night at the Flagon with two of its hours gone: {ok, wake: the minute it should end at}.
func _to_the_middle() -> Dictionary:
	_to_hour(21)
	v.autosave_manager.advance_clock(3600.0)
	var wake := ValleyOrientation.visible_minute(v) + (24 - 21 + ValleyOrientation.WAKE_HOUR) * 60
	var t0 := tick()
	v.action_rest_tavern()
	var on := ValleyPassage.is_running(v)
	if on:
		v.living_clock.step_passage()
		v.living_clock.step_passage()
	return {"ok": on and tick() - t0 == 120 and paused, "wake": wake}


func _in_file(path: String) -> Dictionary:
	var s := ValleySession.new()
	var r: Dictionary = s.load_valley(path)
	var out := {"ok": bool(r.get("ok", false)), "error": String(r.get("error", ""))}
	if bool(out["ok"]):
		out["tick"] = int(s.chronicle.call(&"get_tick"))
		out["rests"] = int(s.surfaces.player_state(0).get("rest_count", 0))
	s.release()
	return out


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
	_gate("SF10", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("SLEEP FRAME: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
