extends SceneTree
## Cloud Y, the land calls him onward (INBOX_Y 2026-12-22 18:05 ET, 1 and 2), as a player meets it: New Journey through the
## wizard by clicks, then keys and card buttons only.
##   OJ0  New Journey boots the valley
##   OJ1  the first day is his own: no thread begins
##   OJ2  after a night's sleep one waits by a road near him; walking up shows its words, once told, on the map
##   OJ3  the card's choice leads on to a place he has not found; the journal has it
##   OJ4  F5, walk away, F9 in the middle: the same thread, the same spot, the same people
##   OJ5  at the place (after dark) the second choice ends it and changes something he can count
##   OJ6  the next day somebody stands in town who tells of it and points on; the purse and the state move with the answer
##   OJ7  a townsman speaks of it in an ordinary talk
##   OJ8  never two at once, one begun a day; the next is another one, on another road
##   OJ9  F5 and F9 after the end: it stays ended, nothing is paid twice
##   OJ10 no card told a tag, a doubled article or an unfilled word; planted: a brace is caught
##   OJ11 no SCRIPT ERROR
##   OJ12 the lamp on the hill (seed 11's first thread) burns after dark only, goes dark and comes back, at its place
##   OJ13 the first thread belongs to this kind of world (the dead walk, a wild land, outlaws, trade, war) where it has one
##
## Env: Y_ONWARD_PRESET (old_empire), Y_COUNTRY_SEED.
## Run: godot --headless --path game --script res://tests/wild/test_onward_journey.gd   (a few minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const OP := preload("res://tests/wild/tools/onward_player.gd")
const PC := preload("res://tests/wild/test_wild_places_change.gd")

var checks := 0
var fails := 0
var p: Variant = null
var o: Variant = null
var wall := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## All a load must bring back of the threads.
func _shot() -> String:
	return RealmRng.canonical_json(OnwardLog.of(p.v.session).to_dict(p.v.local_slot))


func _count() -> Dictionary:
	var pl: ValleyPlaces = o.places()
	var sl: Dictionary = pl.store(p.v).slot(p.v.local_slot)
	return {"money": p.purse(), "hour": ValleyPlaces._tick(p.v), "boons": (sl["boons"] as Dictionary).size(), "found": (sl["discovered"] as Dictionary).size(),
		"hooks": o.on().encounter_hooks(p.v, Vector3.ZERO).size()}


func _run() -> void:
	wall = Time.get_ticks_msec()
	p = QP.new(self, "y_onward")
	var preset := OS.get_environment("Y_ONWARD_PRESET")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	if not (await p.boot(true, preset if preset != "" else "old_empire", int(seed_s)) if seed_s.is_valid_int() else await p.boot(true, preset if preset != "" else "old_empire")):
		_gate("OJ0", false, "New Journey boots the valley")
		await _end()
		return
	_gate("OJ0", true, "New Journey through the wizard by clicks boots the valley")
	o = OP.new(p)
	await p.go(Vector3(0, 0, -6), 2.0)
	await p.idle(3.0)
	_gate("OJ1", (o.st()["runs"] as Dictionary).is_empty() and int(o.st()["first_day"]) == ValleyPlaces.today(p.v), "the first day is his own")

	var slept: bool = await o.sleep_to_next_day()
	await p.idle(2.0)
	var l: Dictionary = o.live()
	if not slept or l.is_empty():
		_gate("OJ2", false, "after a night one waits by the road", "slept %s, state %s" % [slept, str(o.st())])
		await _end()
		return
	var id := String(l["id"])
	var facts: Dictionary = o.on().world_facts(p.v)
	var called: Array = OnwardThreads.WORLD_FACTS.filter(func(f: String) -> bool: return float(facts.get(f, 0.0)) >= 0.5)
	var row0 := OnwardThreads.thread(id)
	var its: Array = (row0.get("when", []) as Array) + (row0.get("fits", []) as Array)
	var has_own := OnwardThreads.order(0, facts).any(func(x: String) -> bool: return not ((OnwardThreads.thread(x).get("when", []) as Array) + (OnwardThreads.thread(x).get("fits", []) as Array)).is_empty() \
		and OnwardThreads._holds((OnwardThreads.thread(x).get("when", []) as Array) + (OnwardThreads.thread(x).get("fits", []) as Array), facts))
	_gate("OJ13", OnwardThreads._holds(its, facts) == has_own, "the first thread is of this kind of world, where the world has one of its own", "'%s' in a world of %s" % [id, called])
	var begun := {id: int(l["run"]["day"])}
	var start: Vector3 = o.on().spot_now(p.v)
	var from: Vector3 = p.v.player_actor.global_position
	var dist := Vector2(start.x - from.x, start.z - from.z).length()
	var pins0: int = p.markers().size()
	var toasts0: int = p.toasts.size()
	var reached: bool = await o.walk_to(start, "onward:" + id)
	var signs := 0
	for i in range(toasts0, p.toasts.size()):
		if String(p.toasts[i]["text"]) == String(o.on().toast_log.back() if not o.on().toast_log.is_empty() else "~"):
			signs += 1
	_gate("OJ2", reached and dist < 130.0 and p.markers().size() > pins0 and o.on().toast_log.size() == 1, "'%s' waits by a road near him, told once, on the map" % id,
		"%.0f m off at %s; HUD '%s'; sign %s, on screen %d" % [dist, str(start), p.hud_prompt(), str(o.on().toast_log), signs])
	if not reached:
		await _end()
		return

	# The first choice that leads on, with whatever it teaches.
	var lead: Array = []
	for c: Dictionary in OnwardThreads.thread(id)["start"]["choices"]:
		if String(c["go"]) == "place" and not (c.get("needs", {}) as Dictionary).has("money"):
			lead.append(String(c["id"]))
	lead.reverse()                                       # the last of them is the one that asks for more care
	var ch: String = await o.answer(lead)
	l = o.live()
	var pid := String(((l.get("run", {}) as Dictionary).get("place", {}) as Dictionary).get("id", ""))
	var q := {}
	for r: Variant in p.quests():
		if str(r).contains(String(OnwardThreads.thread(id)["title"])):
			q = {"row": str(r)}
	_gate("OJ3", ch in lead and String(l["run"]["state"]) == "open" and pid != "" and not o.places().is_discovered(p.v, pid) and not q.is_empty(),
		"the choice leads on to a place he has not found, and the journal has it", "%s -> %s, %s" % [ch, str(l["run"]["place"]), str(q).left(160)])

	var before := _shot()
	var spot: Vector3 = o.on().spot_now(p.v)
	await p.key("F5")
	await p.frames(6)
	o.st()["runs"][id]["vars"] = {}                      # planted: what a load must bring back
	o.st()["runs"][id]["spot"] = [0, 0]
	var spoiled := _shot() != before
	await p.go(p.v.player_actor.global_position + Vector3(6, 0, 6), 1.0, false)
	await p.key("F9")
	await p.frames(12)
	var after := _shot()
	_gate("OJ4", spoiled and after == before and o.on().spot_now(p.v).distance_to(spot) < 0.1, "F5 and F9 in the middle bring back the same thread",
		"spoiled %s, %.2f m off%s" % [spoiled, o.on().spot_now(p.v).distance_to(spot), "" if after == before else "\n    was " + before + "\n    is  " + after])

	var dusk: bool = await o.wait_for_dusk()
	var dark := await _beacon_after_dark(id)
	_gate("OJ12", dark == "", "a thread that promises a light on the hill shows one, after dark only, at the place it leads to", dark)
	var c0 := _count()
	var m: Dictionary = await o.meet([])
	var run: Dictionary = o.st()["runs"][id]
	if "stop=4" in OS.get_cmdline_user_args():
		await _end()
		return
	var c1 := _count()
	_gate("OJ5", bool(m["ok"]) and String(run["state"]) == "done" and String(run["end"]) != "" and str(c0) != str(c1), "at the place the second choice ends it and changes something",
		"%s (evening %s, %s) end %s; %s -> %s" % [str(m), dusk, p.clock_str(), String(run["end"]), str(c0), str(c1)])

	slept = await o.sleep_to_next_day()
	await p.idle(2.0)
	var line: String = await o.town_talk()
	_gate("OJ7", line != "", "a townsman speaks of it in an ordinary talk", line)
	var nxt: Dictionary = o.live()
	var purse0: int = p.purse()
	var h: Dictionary = await o.hear([])
	var tail := String(o.story[o.story.size() - 2]) if o.story.size() >= 2 else ""
	var pointed := false
	for oid: Variant in (OnwardThreads.doc()["threads"] as Dictionary).keys():
		pointed = pointed or tail.contains(String(OnwardThreads.thread(String(oid))["tease"]).left(18))
	_gate("OJ6", slept and bool(h["ok"]) and String(h["id"]) == id and String(run_of(id)["later"]["state"]) == "done" and pointed,
		"the next day somebody in town tells of it and points on", "%s, purse %d -> %d | %s" % [str(h), purse0, p.purse(), tail.right(200)])
	if not nxt.is_empty():
		begun[String(nxt["id"])] = int(nxt["run"]["day"])
	var days := {}
	for k: Variant in begun.keys():
		days[begun[k]] = true
	var roads := {}
	for r: Variant in (o.st()["runs"] as Dictionary).values():
		roads[String((r as Dictionary)["road"])] = true
	_gate("OJ8", roads.size() == 2 and begun.size() == 2 and days.size() == 2 and (o.st()["runs"] as Dictionary).size() == 2, "the next day's thread is another one on another road, one a day", str(begun) + " " + str(roads.keys()))

	before = _shot()
	purse0 = p.purse()
	await p.key("F5")
	await p.frames(6)
	await p.key("F9")
	await p.frames(12)
	_gate("OJ9", _shot() == before and p.purse() == purse0 and o.on().teller(p.v).is_empty(), "a load after the end leaves it ended", "purse %d -> %d" % [purse0, p.purse()])

	var slips: Array[String] = []
	for t: String in o.story + Array(o.on().toast_log):
		if PC.slip(t.trim_prefix("TOWN: ")) != "" and not t.begins_with("CARD"):
			slips.append(PC.slip(t) + " in: " + t.left(120))
		elif t.contains("{") or t.contains("}"):
			slips.append(t.left(120))
	_gate("OJ10", slips.is_empty() and PC.slip("Here is {nobody}.") != "", "no slip in the words", str(slips.slice(0, 3)))
	_gate("OJ11", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 5)))
	await _end()


## Waits by the road for the dark (the clock runs) and looks for the light. "" when it is as the thread's data says.
func _beacon_after_dark(id: String) -> String:
	var wants := OnwardThreads.thread(id).has("beacon")
	if not wants:
		return ""
	if not ValleyOnward.night(p.v) and p.v.get_node_or_null("OnwardBeacon") != null:
		return "it burns by day"
	for _i in 100:                                     # from six in the evening to eight, with a margin (60 ended at two minutes to eight)
		if ValleyOnward.night(p.v):
			break
		await p.idle(3.0)
	await p.idle(1.5)
	var b := p.v.get_node_or_null("OnwardBeacon") as Node3D
	if not ValleyOnward.night(p.v) or b == null:
		return "night %s, light %s" % [ValleyOnward.night(p.v), b != null]
	var at: Vector3 = o.on().spot_now(p.v)
	var seen := {}
	for _i in 26:
		seen[b.visible] = true
		await p.idle(1.0)
	return "" if b.global_position.distance_to(at) < 2.0 and seen.size() == 2 else "%.1f m off, seen %s" % [b.global_position.distance_to(at), str(seen)]


func run_of(id: String) -> Dictionary:
	return o.st()["runs"][id]


func _end() -> void:
	print("  wall %.0f s, how %s" % [(Time.get_ticks_msec() - wall) / 1000.0, str(p.how)])
	print("test_onward_journey: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)
