extends SceneTree
## The day's quests are worded over many frames (LivingClock._sync_quests, QuestDirector.sync_slice_*). What happens in the middle of
## such a round must not be undone by its end:
##   QS1  a night slept in the middle (the realm moves on, everything is synced): no quest reads open whose affair is over
##   QS2  time that passes in the middle with nobody syncing (a journey): the round ends on the day it is, not the day it began
##   QS3  one night in the middle in which an affair ends, synced by whoever ended it: what it closed stays closed
##   QS4  saved in the middle and loaded, the round of the loaded journey ends as one whole sync does
##   QS5  a round nothing disturbs still ends, one share after another
##   godot --headless --path game --script res://tests/world/test_quest_slice.gd [-- --planted]

const BOOT := {"preset": "old_empire", "seed": 1, "jump_in_year": 60, "player_slots": [0]}
var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _boot() -> ValleySession:
	var s := ValleySession.new()
	return s if bool(s.boot(BOOT).get("ok", false)) else null


func _on(s: ValleySession, days: int) -> void:
	s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + days * 1440)


## Runs `n` shares of the clock's quest job (-1: to its end). Returns how many it took.
func _shares(c: LivingClock, n := -1) -> int:
	var jobs: Array = c.get(&"_jobs")
	var k := 0
	while not jobs.is_empty() and k != n and k < 20000:
		c.call(&"_run_job", jobs.pop_front())
		k += 1
	return k


func _clock(s: ValleySession) -> LivingClock:
	var c := LivingClock.new()
	c.session = s
	c.quests_a_frame = 1                      # (so that the middle of a round is met on any machine)
	c.call(&"_queue", &"quests")
	return c


## quest id -> its state, as the board has it.
func _states(s: ValleySession) -> Dictionary:
	var out := {}
	for q: Dictionary in s.quest_director.get_all_quests():
		out[String(q["quest_id"])] = String(q["state"])
	return out


## The affairs that are open now: each must be an open quest, and no other quest may be open.
func _wrong(s: ValleySession) -> Array:
	var open := {}
	for sit: Dictionary in s.chronicle.call(&"view").call(&"get_active_situations", 0):
		if s.quest_director.data.quest_kind_for_situation(String(sit.get("kind_token", ""))) != "":
			open["q_%d" % int(sit["id"])] = true
	var st := _states(s)
	var bad: Array = []
	for id: String in st:
		if (st[id] == "active") != open.has(id):
			bad.append("%s %s" % [id, st[id]])
	for id: String in open:
		if not st.has(id):
			bad.append(id + " missing")
	return bad


func _run() -> void:
	QuestDirector.planted_old_lists = "--planted" in OS.get_cmdline_user_args()
	var s := _boot()
	if s == null:
		_ok("QS0", false, "the Chronicle boots")
		quit(1)
		return
	s.sync_all()
	_on(s, 3)
	var c := _clock(s)
	var n := _shares(c)
	_ok("QS5", n > 3 and n < 20000 and _wrong(s).is_empty(), "undisturbed: %d shares, then nothing wrong (%s)" % [n, str(_wrong(s).slice(0, 3))])
	# QS1
	c.call(&"_queue", &"quests")
	_shares(c, 2)
	_on(s, 60)
	s.sync_all()
	_shares(c)
	var bad := _wrong(s)
	_ok("QS1", bad.is_empty(), "sixty days and a whole sync in the middle: %d quests wrong (%s)" % [bad.size(), str(bad.slice(0, 3))])
	# QS2
	c.call(&"_queue", &"quests")
	_shares(c, 2)
	_on(s, 60)
	_shares(c)
	bad = _wrong(s)
	_ok("QS2", bad.is_empty(), "sixty days in the middle, no sync: %d quests wrong (%s)" % [bad.size(), str(bad.slice(0, 3))])
	# QS3: lists read, then a night in which something closes (affairs end with the day), and the sync of whoever closed it
	var closed := 0
	var tries := 0
	while closed == 0 and tries < 400:
		tries += 1
		c.call(&"_queue", &"quests")
		_shares(c, 2)
		var was: int = s.chronicle.call(&"view").call(&"get_active_situations", 0).size()
		var t := int(s.chronicle.call(&"get_tick"))
		s.chronicle.call(&"run_to_tick", t + 1440)
		if s.chronicle.call(&"view").call(&"get_active_situations", 0).size() < was:
			closed = 1
			s.sync_all()
		_shares(c)
	bad = _wrong(s)
	_ok("QS3", closed > 0 and bad.is_empty(), "an affair ended in the middle of a round (after %d days) and was synced: %d quests wrong (%s)" % [tries, bad.size(), str(bad.slice(0, 3))])
	# QS4
	_on(s, 30)
	c.call(&"_queue", &"quests")
	_shares(c, 3)
	var path := "user://test_quest_slice.valley.save"
	var saved: Dictionary = s.save_valley(path)
	var s2 := _boot()
	var c2 := LivingClock.new(s2)
	c2.quests_a_frame = 1
	c2.call(&"_queue", &"quests")
	_shares(c2, 2)                       # and in the middle of one of its own
	var loaded: Dictionary = s2.load_valley(path)
	_shares(c2)
	c2.free()
	bad = _wrong(s2) if bool(loaded.get("ok", false)) else ["not loaded: " + str(loaded.get("error", ""))]
	_ok("QS4", bool(saved.get("ok", false)) and bad.is_empty(), "saved in the middle and loaded: %d quests wrong (%s)" % [bad.size(), str(bad.slice(0, 3))])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c.free()
	print("QUEST SLICE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
