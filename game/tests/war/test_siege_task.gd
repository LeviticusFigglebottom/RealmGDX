extends SceneTree
## Cloud W (one standard for every quest): a siege he has stood at the lines of is a matter in his journal (WordGiven._siege), on a real
## session with no scene; the siege's own record is set by hand as ValleySiege writes it.
##   ST1  nobody who has only heard of it has a row; from the lines' card on he has one: whose side, why, how big, what if he stays away
##   ST2  a day's assault done, a truce bought and the other side each change the aim, never the row
##   ST3  the town holds: kept, for its helper; lost, for the besiegers' man. It falls: the other way round. Sacked is told as sacked
##   ST4  the next siege of the same town is another row, and he is nobody's man in it
##   ST5  he rides away and comes back: one row all the time; saved and loaded it is the same
##   PLANT (ST_PLANT=1) as it was, no row at all: every check but ST1's first must fail
##   godot --headless --path game --script res://tests/war/test_siege_task.gd

const U := preload("res://people/tests/t_util.gd")

var u: RefCounted
var s: ValleySession
var st: ValleySiege.State
var sid := 0
var realm := 0


func _initialize() -> void:
	_go.call_deferred()


func _lay(since: int) -> void:
	st.siege = {"sid": sid, "besieger": 0, "besieger_realm": realm, "realm": 0, "since_tick": since, "breaches": 0, "relief_days": 0, "assault_day": -1, "dir_mx": 1000, "dir_mz": 0,
		"grain_in": 0, "done_bp": 4000, "ev_seen": 0}


func _look() -> Dictionary:
	if OS.get_environment("ST_PLANT") != "1":
		WordGiven._siege(s, 0, _now())
	var rows: Array = s.quest_log.tasks(0).filter(func(t: Dictionary) -> bool: return String(t["quest_id"]).begins_with("word_siege_"))
	return rows[0].merged({"rows": rows.size()}) if not rows.is_empty() else {"rows": 0}


func _now() -> int:
	return int(s.chronicle.call(&"get_tick"))


func _lift(outcome: String) -> void:
	var sg := st.siege
	st.siege = {}
	st.history.append({"sid": int(sg.sid), "since_tick": int(sg.since_tick), "end_tick": _now(), "breaches": 0, "outcome": outcome, "besieger_realm": realm, "severity_bp": 3000, "dir_mx": 1000, "dir_mz": 0})


func _status(since: int) -> Dictionary:
	return s.quest_log.accepted_entry(0, "word_siege_%d_%d" % [sid, since])


func _go() -> void:
	u = U.new("siege_task")
	s = ValleySession.new()
	u.check(bool(s.boot({"preset": "old_empire", "seed": 2, "jump_in_year": 2, "player_slots": [0]}).get("ok", false)), "boot")
	st = ValleySiege.state_of(s)
	sid = int(s.active_settlement_id)
	var home := ValleySiege.town_row(s, sid)
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r.id) != int(home.owner) and bool(r.get("alive", false)):
			realm = int(r.id)
	var t0 := _now()
	_lay(t0)
	var ss := st.slot_state(0)
	u.check(int(_look()["rows"]) == 0, "ST1 heard of and not seen, it is no matter of his")
	ss["lines"] = t0
	var t := _look()
	var town := s.settlement_name(sid)
	u.check(int(t["rows"]) == 1 and String(t.get("aim", "")).contains(town) and String(t.get("who", "")).contains(town) and String(t.get("why", "")).contains("40 in a hundred")
			and int(t.get("scale", 0)) == PlayerQuestLog.SCALE_TOWN and String(t.get("if_late", "")).contains(town), "ST1 from the lines on: what, for whom, why, how big, and what comes of it without him", t)
	var aims := [String(t.get("aim", ""))]
	@warning_ignore("integer_division")
	st.siege["assault_day"] = _now() / 1440
	aims.append(String(_look().get("aim", "")))
	ss["truce_until_tick"] = _now() + 3 * 1440
	aims.append(String(_look().get("aim", "")))
	ss["truce_until_tick"] = 0
	ss["sided"] = "besiegers"
	t = _look()
	aims.append(String(t.get("aim", "")))
	var all := {}
	for a: String in aims:
		all[a] = true
	u.check(all.size() == 4 and not all.has("") and int(t["rows"]) == 1 and not String(t["who"]).contains("people"), "ST2 each answer has its own aim, and it stays one row", aims)
	_lift("taken")
	_look()
	u.check(String(_status(t0).get("status", "")) == "completed", "ST3 the town falls: kept, for the besiegers' man", _status(t0).get("status", ""))

	var want := [["town", "raised", "completed"], ["town", "yielded", "completed"], ["town", "taken", "failed"], ["town", "sacked", "failed"], ["besiegers", "raised", "failed"]]
	var bad: Array = []
	for k in want.size():
		var since := t0 + 10 + k
		_lay(since)
		ss["lines"] = since - 5
		if int(_look()["rows"]) != 0:
			bad.append("a row before he saw it")
		ss["lines"] = since
		ss["sided"] = ""
		if not String(_look().get("aim", "")).begins_with("Help "):
			bad.append("not nobody's man")
		ss["sided"] = want[k][0]
		_look()
		if k == 0:
			var was := st.siege                      # he rides away, and back
			st.siege = {}
			st.away.append(was)
			var n := int(_look()["rows"])
			st.away.clear()
			st.siege = was
			var path := OS.get_user_data_dir().path_join("siege_task.rlmsav")
			s.save_valley(path)
			var s2 := ValleySession.new()
			s2.boot({"preset": "old_empire", "seed": 2, "jump_in_year": 0, "player_slots": [0]})
			s2.load_valley(path)
			var mine := s.quest_log.accepted_entry(0, "word_siege_%d_%d" % [sid, since])
			var back := s2.quest_log.accepted_entry(0, "word_siege_%d_%d" % [sid, since])
			if OS.get_environment("ST_PLANT") != "1":
				WordGiven._siege(s2, 0, _now())
			u.check(n == 1 and int(_look()["rows"]) == 1 and String(back.get("status", "")) == "active" and String((back.get("task", {}) as Dictionary).get("aim", "-")) == String((mine.get("task", {}) as Dictionary).get("aim", "+"))
					and int(ValleySiege.state_of(s2).slot_state(0).get("lines", -1)) == since, "ST5 away, back, saved and loaded: the same one row", back.get("task", {}))
		_lift(want[k][1])
		_look()
		var e := _status(since)
		if String(e.get("status", "")) != String(want[k][2]):
			bad.append([want[k], e.get("status", "none")])
	u.check(bad.is_empty() and int(_look()["rows"]) == 0, "ST3 ST4 held, yielded, fallen, sacked: each ends as his side would have it, each siege a row of its own", bad)
	quit(u.finish())
