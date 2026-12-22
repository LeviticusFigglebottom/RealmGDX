extends SceneTree
## The realm's quests brought up to the Chronicle place by place (QuestDirector.sync per settlement: ValleySession.sync_place at a
## town's gate, LivingClock's day in small shares) must leave what one full sync leaves.
##   Q1  the living clock's day, run to its end, gives the quests a full sync gives, no share over a few places
##   Q2  a hero who walks into a town after days away reads that town's quests as a full sync words them, closed ones closed
##   Q3  what each costs in one frame (reported)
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
	_ok("Q1", a.size() > 50 and bad.is_empty() and shares > 3, "%d quests the same after %d days, in %d shares (%s)" % [a.size(), DAYS, shares, str(bad.slice(0, 3))])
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
	print("     Q3 full sync %.0f ms in one frame; the clock's longest share %.0f ms; a town's gate %.0f ms the first time, then at most %.0f ms" % [full_ms, worst, gate[0], gate.slice(1).max()])
	print("QUEST SYNC PLACE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
