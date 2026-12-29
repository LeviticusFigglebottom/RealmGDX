extends SceneTree
## QA AUDIT_12, two faults of the later commits, on a session without a scene (runs on 86ae59887d too; both green there).
##  RD1 a refused collector's debt stands after a visit during which he was away the whole day
##  RD2 control: the same visit, he in town: the debt stands
##  RD3 a load in the middle of the clock's quest round leaves the journey as the same load without a round leaves it
##  RD4 a sleep over the next midnight in the middle of the round leaves the quests as a fresh round words them
var fails := 0


func ok(id: String, good: bool, t: String) -> void:
	print("[%s] %s %s" % ["PASS" if good else "FAIL", id, t])
	if not good:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func fresh() -> Array:
	var s := ValleySession.new()
	s.boot({"seed": 1, "jump_in_year": 60, "player_slots": [0]})
	var c := LivingClock.new(s)
	return [s, c]


func debt(away: bool) -> Array:
	var sc := fresh()
	var s: ValleySession = sc[0]
	var c: LivingClock = sc[1]
	var rc := RealmCollectors.of(s)
	rc.summon_collector(60)
	var r := rc.tithe_act(0, "refuse")
	var a0 := int(rc.slot_state(0).get("arrears", -1))
	rc.step(int(rc.visit.leave_tick))
	var a1 := int(rc.slot_state(0).get("arrears", -1))
	c.advance_minutes(7 * 1440)
	c.flush_jobs()
	if rc.has_method(&"set_slot_in_valley"):
		rc.call(&"set_slot_in_valley", 0, not away)
	rc.summon_collector(60)
	rc.step(int(rc.visit.leave_tick))
	var a2 := int(rc.slot_state(0).get("arrears", -1))
	c.free()
	return [r.get("outcome", r), a0, a1, a2]


func quests(s: ValleySession) -> Dictionary:
	var out := {}
	for q: Dictionary in s.quest_director.get_all_quests():
		out[String(q.get("quest_id", q.get("id", "?")))] = String(q.get("state", "?"))
	return out


func journal(s: ValleySession) -> Dictionary:
	var out := {}
	for e: Dictionary in s.quest_log.get_entries(0):
		out[String(e.get("quest_id", "?"))] = String(e.get("status", "?"))
	return out


func diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a:
		if a[k] != b.get(k, "(none)"):
			out.append("%s %s, should be %s" % [k, a[k], b.get(k, "(none)")])
	for k: String in b:
		if not a.has(k):
			out.append("%s missing, should be %s" % [k, b[k]])
	return out


func start_round(c: LivingClock) -> int:
	c.flush_jobs()
	c.refresh_quests()
	for i in 1:                                     # the first frame of the round: it is under way
		c.pump()
	return c.pending_jobs().size()


func _run() -> void:
	var d1 := debt(true)
	ok("RD1", int(d1[2]) > 0 and int(d1[3]) >= int(d1[2]), "away: refused (%s), owed %d, after that visit %d, after the one he was away for %d" % d1)
	var d2 := debt(false)
	ok("RD2", int(d2[2]) > 0 and int(d2[3]) >= int(d2[2]), "in town: refused (%s), owed %d, after that visit %d, after the next %d" % d2)
	var path := OS.get_user_data_dir().path_join("q13_round.json")
	var sc := fresh()
	var s: ValleySession = sc[0]
	var c: LivingClock = sc[1]
	c.refresh_quests()
	c.flush_jobs()
	var n := 0
	for q: Dictionary in s.quest_director.get_quests_by_state("active"):
		if s.quest_log.accept_quest(0, q, int(s.chronicle.call(&"get_tick"))):
			n += 1
	print("%d quests in the world; taken up %d; saved %s" % [quests(s).size(), n, s.save_valley(path).get("ok")])
	c.advance_minutes(20 * 1440)
	var left := start_round(c)
	print("%d quests twenty days on; round under way, %d jobs wait; loads now: %s" % [quests(s).size(), left, s.load_valley(path).get("ok")])
	c.flush_jobs()
	var got := quests(s)
	var got_j := journal(s)
	var sc2 := fresh()
	var s2: ValleySession = sc2[0]
	var c2: LivingClock = sc2[1]
	c2.advance_minutes(20 * 1440)
	c2.flush_jobs()
	s2.load_valley(path)
	c2.flush_jobs()
	var dq := diff(got, quests(s2))
	var dj := diff(got_j, journal(s2))
	ok("RD3", left > 0 and dq.is_empty() and dj.is_empty(), "after the load %d quests of the world differ %s; %d of his journal differ %s" % [dq.size(), str(dq.slice(0, 5)), dj.size(), str(dj.slice(0, 8))])
	c.refresh_quests()
	c.flush_jobs()
	left = start_round(c)
	c.advance_minutes(3 * 1440)
	c.flush_jobs()
	got = quests(s)
	got_j = journal(s)
	c.refresh_quests()
	c.flush_jobs()
	dq = diff(got, quests(s))
	dj = diff(got_j, journal(s))
	ok("RD4", left > 0 and dq.is_empty() and dj.is_empty(), "slept three days in the round: %d quests stale %s; %d of the journal stale %s" % [dq.size(), str(dq.slice(0, 5)), dj.size(), str(dj.slice(0, 5))])
	c.free()
	c2.free()
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
