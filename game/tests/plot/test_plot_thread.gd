extends SceneTree
## Cloud U plot (docs/cloud/u/PLOT.md): the rules of being drawn into the realm's plot, and the Chronicle's side of them, without a scene.
##   RULES   bounds of the approach (no plot, no thread; grace, hours, rest, once a plot; the chance by standing), who speaks, who warns, who
##           is to be won, how the steps follow each other and end
##   SAVE    a thread's JSON round trip keeps 64-bit ids; a bad save is refused
##   DESK    a real session (The Old Empire, seed 23): a nobody hears, joins, wins people; the leader refuses the word, then strikes on it
##   GIVEN   the same (the first seed from 4 on that has a plot): the plot is given up: the reward, the leader's sentence, those he sold
## Run: godot --headless --path game --script res://tests/plot/test_plot_thread.gd

const DAY := 1440
var _checks := 0
var _fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: Variant = "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, label, ("  (" + str(detail).left(500) + ")") if str(detail) != "" else ""])


func _run() -> void:
	_rules()
	_steps()
	_save()
	_desk()
	_given()
	print("plot_thread: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _rules() -> void:
	var th := PlotThread.new()
	var t := th.slot(0)
	th.began(0, 1000 * DAY)
	var st := {"plot": 77, "in_plot": false, "captive": false, "standing": 1.0, "is_ruler": false, "members": 2}
	var days := 0
	var first := -1
	for d in 4000:
		if PlotThread.comes(t, st, (1001 + d) * DAY + 12 * 60, 5, 0):
			days += 1
			first = d if first < 0 else first
	_ok("RULES", "a stranger is thought of on a day in three", days > 1200 and days < 1600, days)
	var noon := (1001 + first) * DAY + 12 * 60
	_ok("RULES", "a lord sooner than a stranger, and never surely", PlotThread.come_chance(1.0) < PlotThread.come_chance(3.0) and PlotThread.come_chance(4.0) <= 0.8)
	_ok("RULES", "no plot, nobody comes", not PlotThread.comes(t, st.merged({"plot": 0}, true), noon, 5, 0) and not PlotThread.comes(t, {}, noon, 5, 0))
	_ok("RULES", "not one who is in it, nor a prisoner", not PlotThread.comes(t, st.merged({"in_plot": true}, true), noon, 5, 0) and not PlotThread.comes(t, st.merged({"captive": true}, true), noon, 5, 0))
	_ok("RULES", "not at night", not PlotThread.comes(t, st, noon + 11 * 60, 5, 0) and not PlotThread.comes(t, st, noon - 5 * 60, 5, 0))
	var early := 0
	for s in 200:
		early += 1 if PlotThread.comes(t, st, 1000 * DAY + 15 * 60, s, 0) else 0
	t["since"] = 1000 * DAY + 60
	for s in 200:
		early += 1 if PlotThread.comes(t, st, 1000 * DAY + 17 * 60, s, 0) else 0
	_ok("RULES", "not in the journey's first hours", early == 0, early)
	t["done"] = [77]
	_ok("RULES", "a plot he turned down does not come again", not PlotThread.comes(t, st, noon, 5, 0))
	t["done"] = []
	t["rest"] = noon + DAY
	_ok("RULES", "nor another before he has had his rest", not PlotThread.comes(t, st, noon, 5, 0))
	var lead := {"person": 1, "leader": true, "my_opinion": 900, "residence": 5, "ruler_opinion": -800, "traits": [0, 0, 0, 0, 0, 0, 90, 0], "name": "L", "role": "noble"}
	var here := {"person": 2, "my_opinion": -100, "residence": 5, "ruler_opinion": -600, "traits": [0, 0, 0, 0, 0, 0, 0, 0], "name": "H", "role": "noble"}
	var friend := {"person": 3, "my_opinion": 500, "residence": 6, "ruler_opinion": -100, "traits": [0, 0, 0, 0, 0, 0, 0, 0], "name": "F", "role": "official"}
	var me := {"person": 4, "player": true, "my_opinion": 1000, "residence": 5, "ruler_opinion": 0, "traits": [0, 0, 0, 0, 0, 0, 0, 0]}
	_ok("RULES", "the plot sends one who lives here before a friend from afar, its leader last, the player never", int(PlotThread.speaker([lead, friend, here, me], 5).person) == 2
		and int(PlotThread.speaker([lead, friend, me], 5).person) == 3 and int(PlotThread.speaker([lead], 5).person) == 1 and PlotThread.speaker([me], 5).is_empty())
	_ok("RULES", "a ruler is warned by the plotter who thinks least ill of him", int(PlotThread.warner([lead, here, friend], []).person) == 3 and bool(PlotThread.warner([lead, here, friend], []).repents))
	var court := [{"person": 8, "name": "C", "role": "official", "tell": 0.3}, {"person": 9, "name": "D", "role": "official", "tell": 0.7}]
	_ok("RULES", "else by one at court who would tell him; by nobody when nobody would", int(PlotThread.warner([lead, here], court).person) == 9 and PlotThread.warner([lead, here], court.slice(0, 1)).is_empty())
	var rows := [{"person": 1, "ok": true, "kin": true, "accept": 1.0, "tell": 1.0}, {"person": 2, "ok": true, "accept": 0.5, "tell": 0.0}, {"person": 3, "ok": true, "accept": 0.55, "tell": 0.9}, {"person": 4, "ok": false, "accept": 1.0, "tell": 0.0}]
	_ok("RULES", "whom to win: the likeliest yes for the least danger, not the ruler's kin, nobody twice", int(PlotThread.pick_target(rows, []).person) == 2 and int(PlotThread.pick_target(rows, [2]).person) == 3 and PlotThread.pick_target(rows, [2, 3]).is_empty())


func _steps() -> void:
	var th := PlotThread.new()
	var noon := 500 * DAY + 12 * 60
	th.send(0, "offer", 9, 3, noon)
	for i in PlotThread.MISSES - 1:
		th.missed(0, noon)
	_ok("STEPS", "whoever is not heard comes again on another day", th.slot(0).stage == "offer" and int(th.slot(0).due) == 501 * DAY + 9 * 60)
	th.missed(0, noon)
	_ok("STEPS", "but not for ever", th.slot(0).stage == "" and (th.slot(0).done as Array).has(9) and int(th.slot(0).rest) == noon + PlotThread.REST_DAYS * DAY)
	th.send(1, "offer", 9, 3, noon)
	th.wait(1, noon)
	_ok("STEPS", "time to think is a day", int(th.slot(1).asked) == 1 and int(th.slot(1).due) >= noon + 12 * 60)
	th.joined(1, noon)
	th.next_step(1, noon, true, {"person": 5}, true)
	_ok("STEPS", "the first errand is today's, also when the leader dares already", th.slot(1).stage == "task" and int(th.slot(1).due) == noon and int(th.slot(1).target) == 5)
	th.approached(1, true)
	th.next_step(1, noon, true, {"person": 6})
	_ok("STEPS", "one won, and the leader dares: they meet tonight", th.slot(1).stage == "meet" and int(th.slot(1).due) == 500 * DAY + 21 * 60, th.slot(1))
	th.word_given(1, 500 * DAY + 23 * 60)
	_ok("STEPS", "the blow falls at two in the morning", th.slot(1).stage == "strike" and int(th.slot(1).due) == 501 * DAY + 2 * 60)
	th.meet_again(1, 501 * DAY + 2 * 60)
	_ok("STEPS", "called off: another night", th.slot(1).stage == "meet" and int(th.slot(1).due) == 501 * DAY + 21 * 60)
	th.joined(2, noon)
	th.slot(2)["plot"] = 11
	for i in PlotThread.TASKS:
		th.next_step(2, noon, false, {"person": 20 + i})
		th.approached(2, false)
	th.next_step(2, noon, false, {"person": 30})
	_ok("STEPS", "after so many refusals nothing more is asked", th.slot(2).stage == "idle", th.slot(2))
	th.ended(2, noon, {"outcome": "coup"})
	_ok("STEPS", "the end is told, and the thread is over", th.slot(2).stage == "news" and not bool(th.slot(2).member) and int(th.slot(2).plot) == 0 and (th.slot(2).done as Array).has(11))
	th.ended(2, 500 * DAY + 23 * 60, {"outcome": "coup"})
	_ok("STEPS", "nobody brings the news in the night", int(th.slot(2).due) == 501 * DAY + 9 * 60)
	th.ended(2, 500 * DAY + 23 * 60, {"outcome": "crushed", "fate": "prison"})
	_ok("STEPS", "the watch, at any hour", int(th.slot(2).due) == 500 * DAY + 23 * 60)


func _save() -> void:
	var th := PlotThread.new()
	var big := (7 << 56) | 12345
	th.send(0, "offer", big, big + 1, 777)
	th.wait(0, 777)
	th.slot(0)["asked_of"] = [big + 2]
	th.slot(0)["news"] = {"outcome": "coup", "paid": 500, "member": true, "vars": {"leader": "X"}}
	th.slot(0)["done"] = [big + 3]
	var d: Dictionary = JSON.parse_string(JSON.stringify(th.to_dict(0)))
	var re := PlotThread.new()
	var r := re.from_dict(0, d)
	_ok("SAVE", "a thread comes back as it was, ids and all", bool(r.ok) and re.slot(0) == th.slot(0), "%s | %s" % [str(re.slot(0)), str(th.slot(0))])
	_ok("SAVE", "a save without one is an empty thread; a bad one is refused", bool(re.from_dict(0, {}).ok) and re.slot(0) == PlotThread.blank() and not bool(re.from_dict(0, {"schema_version": 9}).ok) and not bool(re.from_dict(0, 3).ok))
	_ok("SAVE", "a slot never spoken to saves nothing", PlotThread.new().to_dict(0).is_empty())


func _session(seed_val: int) -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": seed_val, "jump_in_year": 100, "player_slots": [0], "threads": 2, "starting_coin": 400, "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s if bool(r.get("ok", false)) else null


func _desk() -> void:
	var s := _session(23)
	_ok("DESK", "a session whose realm has a plot", s != null and int(s.plot_desk().state(0).get("plot", 0)) != 0)
	if s == null:
		return
	var desk := s.plot_desk()
	var st := desk.state(0)
	_ok("DESK", "to a nobody it is unknown", String(desk.issue(0, "join").get("reason", "")) == "unknown_plot" and String(desk.issue(0, "expose").get("reason", "")) == "unknown_plot")
	_ok("DESK", "a word in the ear, and nothing else has changed", desk.hear(0) and not bool(desk.state(0).in_plot) and int(desk.state(0).members) == int(st.members))
	_ok("DESK", "what he risks and is paid can be read", String(st.fate) == "gallows" and int(st.reward) > 0 and float(st.leak) >= 0.01, "%s %s %s" % [str(st.fate), str(st.reward), str(st.leak)])
	var people: Array = s.chronicle.call(&"plot_people", desk.person_of(0))
	_ok("DESK", "its people, the leader first, each with what they hold against the ruler", people.size() - int(st.members) in [0, 1] and bool(people[0].leader) and int(people[0].person) == int(st.leader)
		and people.all(func(x: Dictionary) -> bool: return (x.why as Array).all(func(q: Dictionary) -> bool: return int(q.weight) > 0 and String(q.text) != "")), "%d people, %d members, leader %d, %s" % [people.size(), int(st.members), int(st.leader), str(people).left(900)])
	_ok("DESK", "why: in words, never empty", not PlotLife.reasons(people[0], st).is_empty() and not " ".join(PackedStringArray(PlotLife.reasons(people[0], st))).contains("{"), PlotLife.reasons(people[0], st))
	_ok("DESK", "he joins", String(desk.issue(0, "join").get("outcome", "")) == "joined" and int(desk.state(0).members) == int(st.members) + 1)
	var asked := []
	var won := 0
	for i in 40:
		st = desk.state(0)
		if not bool(st.get("in_plot", false)) or bool(st.dares) and won > 0:
			break
		var who := PlotThread.pick_target(s.chronicle.call(&"plot_targets", desk.person_of(0), 4, 0), asked)
		if who.is_empty():
			break
		asked.append(int(who.person))
		won += 1 if String(desk.issue(0, "win_persuade:%d" % int(who.person), {"quiet": true}).get("outcome", "")) == "won" else 0
	st = desk.state(0)
	print("     asked %d, won %d, strike %.2f, dares %s, in it %s" % [asked.size(), won, float(st.get("strike", 0.0)), str(st.get("dares", false)), str(st.get("in_plot", false))])
	if bool(st.get("in_plot", false)):
		var r := desk.issue(0, "strike", {"quiet": true})
		_ok("DESK", "the word is given: its leader strikes when he dares, else says no and nothing is lost", (String(r.get("outcome", "")) in ["coup", "crushed"]) if bool(st.dares) else (String(r.get("reason", "")) == "not_ready" and bool(desk.state(0).in_plot)), str(r).left(300))
	s.release()


func _given() -> void:
	var s: ValleySession = null                       # the first world with a plot in it (seed 4 had one until the worlds' histories changed)
	for sd in range(4, 34):
		s = _session(sd)
		if s != null and int(s.plot_desk().state(0).get("plot", 0)) != 0:
			print("     given up in seed %d" % sd)
			break
		if s != null:
			s.release()
		s = null
	if s == null:
		_ok("GIVEN", "a world with a plot in it", false)
		return
	var desk := s.plot_desk()
	var st := desk.state(0)
	var purse := ValleyManor.of(s).purse_of(0)
	desk.hear(0)
	var r := desk.issue(0, "expose")
	_ok("GIVEN", "given up: the plot is out and the ruler pays what was promised", String(r.get("outcome", "")) == "exposed" and int(desk.state(0).plot) == 0 and ValleyManor.of(s).purse_of(0) == purse + PlotDesk.reward_cp(st), "%d -> %d, %s" % [purse, ValleyManor.of(s).purse_of(0), str(r).left(300)])
	s.release()
