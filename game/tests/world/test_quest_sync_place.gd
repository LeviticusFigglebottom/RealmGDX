extends SceneTree
## The realm's quests brought up to the Chronicle place by place (QuestDirector.sync per settlement: ValleySession.sync_place at a
## town's gate, LivingClock's day in small shares) must leave what one full sync leaves.
##   Q1  the living clock's day, run to its end, gives the quests a full sync gives, no share over a few places
##       (31 quests or more: those the realm settled over a year before the journey are history since test_quest_old_history)
##   Q2  a hero who walks into a town after days away reads that town's quests as a full sync words them, closed ones closed
##   Q3  what each costs in one frame (reported)
##   Q4  a journey asked for on the map (sync_place, then LivingClock.refresh_quests) leaves the quests of every other place, and
##       the journal of a hero who has taken some in many places, as a full sync leaves them
##   godot --headless --path game --script res://tests/world/test_quest_sync_place.gd

const BOOT := {"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0]}
const VOLATILE := ["synced_tick", "last_sync_tick", "materialized_tick"]

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _boot() -> ValleySession:
	var s := ValleySession.new()
	if not bool(s.boot(BOOT).get("ok", false)):
		return null
	return s


## quest id -> its content without the ticks a sync stamps.
func _quests(s: ValleySession, place := 0) -> Dictionary:
	var out := {}
	for q: Dictionary in s.quest_director.get_all_quests():
		if place != 0 and int(q.get("settlement_id", 0)) != place:
			continue
		var c := q.duplicate(true)
		for k: String in VOLATILE:
			c.erase(k)
		out[String(q["quest_id"])] = c
	return out


func _differ(a: Dictionary, b: Dictionary) -> Array:
	var bad: Array = []
	for k: String in a:
		if not b.has(k):
			bad.append(k + " missing")
		elif str(a[k]) != str(b[k]):
			for f: String in a[k]:
				if str(a[k][f]) != str((b[k] as Dictionary).get(f)):
					bad.append("%s.%s: %s / %s" % [k, f, str(a[k][f]).left(80), str((b[k] as Dictionary).get(f)).left(80)])
	for k: String in b:
		if not a.has(k):
			bad.append(k + " extra")
	return bad


func _journal(s: ValleySession) -> Dictionary:
	var out := {}
	for e: Dictionary in s.quest_log.get_entries(0):
		var c := e.duplicate(true)
		for k: String in VOLATILE:
			c.erase(k)
			if c.get("quest") is Dictionary:
				(c["quest"] as Dictionary).erase(k)
		out[String(e.get("quest_id", ""))] = c
	return out


## He takes whatever is open, week by week for twelve weeks at least, and sets out while one he has just taken is still open. The
## places they are in. (He set out after twelve weeks whatever there was; in the histories of today all twelve of his quests had
## ended by then, and the row asked about none that ends while he is gone.)
func _take(s: ValleySession) -> Dictionary:
	var places := {}
	for week in 40:
		s.sync_all()
		for q: Dictionary in s.quest_director.get_quests_by_state("active"):
			if s.quest_log.accept_quest(0, q, int(s.chronicle.call(&"get_tick"))):
				places[int(q.get("settlement_id", 0))] = true
		if week >= 11 and not s.quest_log.get_entries(0, "active").is_empty():
			print("    he sets out after %d weeks, %d of his quests open" % [week + 1, s.quest_log.get_entries(0, "active").size()])
			break
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 7 * 1440)
	s.sync_all()
	return places


func _journey(days: int) -> void:
	var full := _boot()
	var gone := _boot()
	var places := {}
	for s: ValleySession in [full, gone]:
		places.merge(_take(s))
	# Closed before he goes: these stay word for word as they are. (A full sync words them again from today's world: a caravan
	# long gone changes its two towns about.)
	var shut_before := {}
	var now_q := _quests(gone)
	for id: String in now_q:
		if String((now_q[id] as Dictionary).get("state", "")) != "active":
			shut_before[id] = now_q[id]
	var open_before := gone.quest_log.get_entries(0, "active").size()
	for s: ValleySession in [full, gone]:
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + days * 1440 + 700)
	full.sync_all()
	gone.active_settlement_id = full.active_settlement_id
	gone.sync_place()
	var clock := LivingClock.new()
	clock.session = gone
	clock.refresh_quests()
	var frames := 0
	while not (clock.get(&"_jobs") as Array).is_empty() and frames < 5000:
		clock.call(&"_run_job", (clock.get(&"_jobs") as Array).pop_front())
		frames += 1
	clock.free()
	var want := _quests(full)
	want.merge(shut_before, true)
	var bad := _differ(want, _quests(gone))
	_ok("Q4", want.size() - shut_before.size() > 5 and bad.is_empty() and frames > 1, "after a journey %d quests of the realm are as a full sync leaves them and the %d closed long before as they were, %d frames later (%s)" % [want.size() - shut_before.size(), shut_before.size(), frames, str(bad.slice(0, 3))])
	var ja := _journal(full)
	var jb := _journal(gone)
	var shut := 0
	for e: Dictionary in ja.values():
		shut += 1 if String(e.get("status", "")) != "active" else 0
	shut -= ja.size() - open_before          # over before he went
	bad = _differ(ja, jb)
	_ok("Q4", ja.size() > 5 and places.size() > 3 and shut > 0 and bad.is_empty(), "and so is the journal: %d quests taken in %d places, %d of them over while he was gone (%s)" % [ja.size(), places.size(), shut, str(bad.slice(0, 3))])


func _run() -> void:
	const DAYS := 40
	var full := _boot()
	var spread := _boot()
	var walked := _boot()
	if full == null or spread == null or walked == null:
		_ok("Q0", false, "the Chronicle boots")
		quit(1)
		return
	for s: ValleySession in [full, spread, walked]:
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + DAYS * 1440)
	# Q1
	var t0 := Time.get_ticks_usec()
	var was := full.quest_director.skip_settled_closed
	full.quest_director.skip_settled_closed = true
	full.quest_director.sync(full.chronicle, full.quest_log, 0)
	full.quest_director.skip_settled_closed = was
	var full_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var clock := LivingClock.new()
	clock.session = spread
	clock.call(&"_queue", &"quests")
	var shares := 0
	var worst := 0.0
	while not (clock.get(&"_jobs") as Array).is_empty() and shares < 5000:
		t0 = Time.get_ticks_usec()
		clock.call(&"_run_job", (clock.get(&"_jobs") as Array).pop_front())
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		shares += 1
	clock.free()
	var a := _quests(full)
	var bad := _differ(a, _quests(spread))
	_ok("Q1", a.size() > 30 and bad.is_empty() and shares > 3, "%d quests the same after %d days, in %d shares (%s)" % [a.size(), DAYS, shares, str(bad.slice(0, 3))])
	# Q2: every town in turn
	var towns := 0
	var wrong: Array = []
	var closed := 0
	var gate: Array[float] = []
	for p: int in walked.quest_director.situation_places(walked.chronicle):
		walked.active_settlement_id = p
		t0 = Time.get_ticks_usec()
		walked.sync_place()
		gate.append((Time.get_ticks_usec() - t0) / 1000.0)
		var here := _quests(walked, p)
		wrong.append_array(_differ(_quests(full, p), here))
		for q: Dictionary in here.values():
			closed += 1 if String(q.get("state", "active")) != "active" else 0
		towns += 1
	_ok("Q2", towns > 5 and wrong.is_empty() and closed > 0, "at each of %d towns the hero finds its quests worded as a full sync words them, %d closed ones among them (%s)" % [towns, closed, str(wrong.slice(0, 3))])
	_journey(DAYS * 4)
	print("     Q3 full sync %.0f ms in one frame; the clock's longest share %.0f ms; a town's gate %.0f ms the first time, then at most %.0f ms" % [full_ms, worst, gate[0], gate.slice(1).max()])
	print("QUEST SYNC PLACE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
