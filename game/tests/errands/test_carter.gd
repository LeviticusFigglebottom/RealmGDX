extends SceneTree
## Grain for another village by the carter (ValleyCarter), over a live ValleySession begun by the wizard's own clicks (seed
## 1: "Bread for Fenarfell"), the valley's carts stood in for by a roster of three. Seconds; the played proof is
## test_carter_played.gd.
##   CA01  the errand is on the first evening's board, and its words name the way (the roads shut: the carter alone; open:
##         the carter or he himself) and the size, no more than rules.own_max measures of his own
##   CA02  taken, the journal's line names the way too
##   CA03  given to the carter: the grain leaves the pack, a cart is hired, bound for Fenarfell, and carries it
##   CA04  nothing is credited while it rolls; it is there after its hours; Fenarfell's stock rises, not the home town's
##   CA05  the errand closes for that town by its own predicate, as this slot's deed; the journal has it
##   CA06  the board says so, with who sent it
##   CA07  the outcome is told once, and somebody says it once
##   CA08  saved in the middle: the same load, digest equal, and it arrives after the load
##   CA09  the player falls on the cart himself: the errand stands, the board says the cart was lost, he is told what he can do,
##         the grain is in his pack
##   CA10  men on the road fall on it (a certain risk): lost, told, the errand can be tried again and then succeeds
##   CA11  sent in two parts: the first is told as a part, the second ends it
##   CA12  a load that comes after the errand is over is told so
##   CA13  brought by hand and ridden with are worth more than handing it over: money and regard
##   CA14  a robbed cart's wreck is cleared after WRECK_DAYS
##   godot --headless --path game --script res://tests/errands/test_carter.gd -- [--planted]
## --planted: ValleyCarter.planted_home_only (grain is only ever for the town it is given in): CA03 and what hangs on it go red.

const EV := preload("res://tests/errands/evening_lib.gd")
const U := preload("res://people/tests/t_util.gd")
const TOWN := "Fenarfell"

var u: Object = null
var s: ValleySession = null
var carter: ValleyCarter = null
var carts: ValleyCaravanParties = null
var roads := EV.Roads.new()
var qid := ""
var sid := 0


func _initialize() -> void:
	_run.call_deferred()


func _roster() -> Array:
	var out: Array = []
	for i in 3:
		out.append({"id": 101 + i, "type": "cart", "pos": Vector3(60.0 + 40.0 * i, 0.0, -5.0), "s": 10.0 * i, "road": "east_highroad", "wagon": i == 1,
			"names": ["Tam Weller"], "moving": true, "drawn": i == 0, "hired_s": 12.5})
	return out


## The first evening of seed 1, the bread errand taken.
func _begin() -> bool:
	s = await EV.open(self, 1)
	if s == null:
		return false
	s.road_gate = roads.why
	carts = ValleyCaravanParties.new(s, _roster)
	carter = ValleyCarter.of(s)
	qid = ""
	for n: Dictionary in s.quest_board.notices(0):
		if String(n["settlement_name"]) == TOWN and String(n["way"]) == "carter":
			qid = String(n["quest_id"])
			sid = int(n["settlement_id"])
	return qid != ""


func _give(n: int) -> void:
	s.surfaces.credit_goods(0, &"grain", n)


func _pack() -> int:
	return s.surfaces.goods_of(0, &"grain")


## Runs the Chronicle on, an hour at a time as the living clock does, ticking the loads; returns what was told.
func _hours(h: int) -> Array:
	var told: Array = []
	for _i in h:
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
		told.append_array(carter.tick())
	return told


func _stock(at: int) -> float:
	return float(ValleyDeedConsequences.snapshot(s, at)["stock"])


func _posted(what: String) -> String:
	for p: Dictionary in s.quest_board.proclamations:
		if String(p["text"]).contains(what):
			return String(p["text"])
	return ""


func _run() -> void:
	u = U.new("carter")
	ValleyCarter.planted_home_only = "--planted" in OS.get_cmdline_user_args() or "--planted" in OS.get_cmdline_args()
	if not await _begin():
		u.check(false, "CA00 seed 1 begins with the bread errand on its board", s != null)
		_end()
		return
	var home := int(s.active_settlement_id)
	# CA01
	var row := {}
	for n: Dictionary in s.quest_board.notices(0):
		if String(n["quest_id"]) == qid:
			row = n
	var want := carter.measures_wanted(0, sid)
	var said_shut := String(row["offer"])
	roads.shut = false
	var said_open := String(s.quest_board.notices(0).filter(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid)[0]["offer"])
	roads.shut = true
	u.check(said_shut.contains("the carter by the granary") and not said_shut.contains("yourself") and said_open.contains("or bring it yourself"),
		"CA01 the notice names the way, true for the roads of the day", [said_shut, said_open])
	u.check(want >= 1 and want <= 4 and said_shut.contains("%d measure" % want), "CA01 it says the size, what one purse can bear", [want, carter.all_wanted(0, sid)])
	u.check(String(s.quest_board.hook_quest(0, 0, "Ser Aldric").get("quest_id", "")) == qid and String(s.quest_board.hook_quest(0, 0, "Ser Aldric")["way_words"]).contains("the carter"),
		"CA01 the giver hands out the same errand with the same way")
	# CA02
	var acc := s.quest_board.accept(0, qid)
	var obj := String(s.quest_log.get_entry(0, qid).get("objective", ""))
	u.check(bool(acc["ok"]) and obj.contains(TOWN) and obj.contains("the carter") and obj.length() <= 96, "CA02 the journal's line names the way, short enough for the goal line", obj)
	# CA03
	_give(want + 2)
	var ers := carter.errands(0, home)
	var asked: Array = carter.granary_rows(0, ers[0]) if not ers.is_empty() else []
	u.check(asked.size() == 1 and bool(asked[0]["enabled"]), "CA03 at the granary he is asked whose bread it is; the roads shut, the carter is the one way", asked)
	var was_there := _stock(sid)
	var was_home := _stock(home)
	var sent := carter.send(0, qid) if not ers.is_empty() else {"ok": false}
	if not bool(sent["ok"]):
		s.perform_deed(0, "deliver_grain", {"settlement_id": home, "advance_days": 0, "amount": want * 400})      # what the old granary did with it
	var r: Dictionary = sent.get("run", {})
	u.check(bool(sent["ok"]) and _pack() == 2 and int(r.get("n", 0)) == want, "CA03 the errand's own size goes, the rest stays in the pack", sent)
	var p := carts.get_party(int(r.get("cart", 0)))
	u.check(int(p.get("destination", 0)) == sid and bool(r.get("hired", false)) and not (p.get("load", {}) as Dictionary).is_empty() and int(r.get("cart", 0)) != 101,
		"CA03 a real cart of the valley's road carries it, bound for there; the one before his eyes is not the one taken", p)
	# CA08 in the middle
	var hours := maxi(2, ceili(float(int(r.get("arrive", 0)) - int(r.get("depart", 0))) / 60.0))
	r["risk"] = 0
	var told := _hours(hours / 2)
	u.check(told.is_empty() and String(s.quest_director.get_quest(qid)["state"]) == "active" and absf(_stock(sid) - was_there) < 400.0,
		"CA04 while it rolls nothing is credited", [told, was_there, _stock(sid)])
	var saved: Variant = JSON.parse_string(JSON.stringify(carter.to_dict(0)))
	var back := ValleyCarter.new()
	var fr := back.from_dict(0, saved)
	var same := JSON.stringify(back.to_dict(0)) == JSON.stringify(carter.to_dict(0)) and not back.runs(0).is_empty()
	u.check(bool(fr["ok"]) and int(back.runs(0)[0]["sid"] if not back.runs(0).is_empty() else 0) == sid, "CA08 saved and loaded on the road: the same load for the same town", fr)
	carter.from_dict(0, saved)
	u.check(same or int(carter.runs(0)[0]["s_mm"] if not carter.runs(0).is_empty() else -1) == 12500, "CA08 where the cart had got to is kept with it")
	# CA04..CA07
	told = _hours(hours / 2 + 3)
	u.check(_stock(sid) > was_there + 400.0 and _stock(home) < was_home + 400.0, "CA04 the grain is in %s's store, not in the home town's" % TOWN, [was_there, _stock(sid), was_home, _stock(home)])
	var q := s.quest_director.get_quest(qid)
	var e := s.quest_log.get_entry(0, qid)
	u.check(String(q["state"]) == "resolved" and int(q["resolved_by_slot"]) == 0, "CA05 the errand closes for %s, as his deed" % TOWN, [q["state"], q.get("resolved_by_slot")])
	u.check(String(e["status"]) == "completed", "CA05 the journal has it settled", e["status"])
	var pr := _posted("came by cart from")
	u.check(pr.contains(TOWN) and pr.contains("sent it"), "CA06 the board says so, and who sent it", s.quest_board.proclamations.slice(0, 2))
	u.check(told.size() == 1 and String(told[0]["line"]).contains(TOWN), "CA07 what came of it is told once", told)
	var one := carter.say(0)
	u.check(one.contains(TOWN) and carter.say(0) == "", "CA07 somebody says it to him, once", one)
	# CA09
	await _begin()
	s.quest_board.accept(0, qid)
	want = carter.measures_wanted(0, sid)
	_give(want)
	sent = carter.send(0, qid)
	var tid := int((sent.get("run", {}) as Dictionary).get("cart", 0))
	var raid := carts.raid(0, tid, {"power": 100000.0})
	told = carter.tick()
	u.check(String(raid.get("outcome", "")) == "raid_plundered" and _pack() == want, "CA09 the cart he fell on gives him the grain back", [raid.get("outcome", raid), _pack()])
	u.check(String(s.quest_director.get_quest(qid)["state"]) == "active" and _posted("stripped on our own road") != "", "CA09 the errand stands, and the board tells of the cart",
		s.quest_board.proclamations.map(func(x: Dictionary) -> String: return String(x["text"])))
	u.check(told.size() == 1 and String(told[0]["line"]).contains("by the carter would still do it"), "CA09 he is told what he can do now", told)
	# CA14
	var day0 := int(s.chronicle.call(&"get_tick"))
	s.chronicle.call(&"run_to_tick", day0 + ValleyCaravanParties.WRECK_DAYS * 1440 + 60)
	carts.tick({})
	u.check(String(carts.get_party(tid)["status"]) == "on_road", "CA14 the wreck is cleared after %d days and a cart drives that road again" % ValleyCaravanParties.WRECK_DAYS)
	# CA10
	await _begin()
	s.quest_board.accept(0, qid)
	want = carter.measures_wanted(0, sid)
	_give(want * 2 + 3)
	sent = carter.send(0, qid)
	if bool(sent["ok"]):
		(sent["run"] as Dictionary)["risk"] = 10000
	told = _hours(hours + 2)
	u.check(told.size() == 1 and String((told[0]["run"] as Dictionary)["state"]) == "lost" and _posted("was robbed on the road") != "", "CA10 men on the road take it: told, and on the board", told)
	u.check(String(s.quest_director.get_quest(qid)["state"]) == "active" and String(s.quest_log.get_entry(0, qid)["objective"]).contains("the carter by the granary"),
		"CA10 the errand stands and says the way again", s.quest_log.get_entry(0, qid)["objective"])
	sent = carter.send(0, qid)
	if bool(sent["ok"]):
		(sent["run"] as Dictionary)["risk"] = 0
	_hours(hours + 2)
	u.check(String(s.quest_director.get_quest(qid)["state"]) == "resolved", "CA10 sent again, it ends the hunger", [sent.get("error", ""), _pack(), s.quest_director.get_quest(qid)["state"]])
	# CA11
	await _begin()
	s.quest_board.accept(0, qid)
	_give(1)
	sent = carter.send(0, qid)
	if bool(sent["ok"]):
		(sent["run"] as Dictionary)["risk"] = 0
	told = _hours(hours + 2)
	u.check(told.size() == 1 and String(told[0]["line"]).contains("more from you would end the hunger") and String(s.quest_director.get_quest(qid)["state"]) == "active",
		"CA11 a part is told as a part", told)
	_give(carter.measures_wanted(0, sid))
	sent = carter.send(0, qid)
	if bool(sent["ok"]):
		(sent["run"] as Dictionary)["risk"] = 0
	_hours(hours + 2)
	u.check(String(s.quest_director.get_quest(qid)["state"]) == "resolved", "CA11 the rest ends it", s.quest_director.get_quest(qid)["state"])
	# CA12
	await _begin()
	s.quest_board.accept(0, qid)
	_give(1)
	sent = carter.send(0, qid)
	if bool(sent["ok"]):
		(sent["run"] as Dictionary)["risk"] = 0
	s.quest_director.deed_deliver_goods(s.chronicle, 0, sid, "grain", 40000, s.quest_log)      # somebody else's convoy
	_hours(1)
	s.sync_all()
	told = _hours(hours + 2)
	u.check(told.size() == 1 and String(told[0]["line"]).contains("but late"), "CA12 a load that comes too late is told so", told)
	# CA13
	var worth := {}
	for way: String in ["sent", "rode", "hand"]:
		await _begin()
		roads.shut = false
		s.quest_board.accept(0, qid)
		want = carter.measures_wanted(0, sid)
		_give(want)
		var purse0: int = s.surfaces.coin_of(0)
		match way:
			"sent":
				var a := carter.send(0, qid)
				if bool(a["ok"]):
					(a["run"] as Dictionary)["risk"] = 0
				_hours(hours + 2)
			"rode":
				carter.ride(0, qid)
				_hours(hours)
				carter.rode_in(0, sid)
				_hours(1)
			"hand":
				_hours(6)
				carter.give_by_hand(0, sid)
				_hours(1)
		worth[way] = [s.surfaces.coin_of(0) - purse0, int(VillagesLog.of(s).town(0, sid)["regard"]), String(s.quest_director.get_quest(qid)["state"]), _posted("came")]
		roads.shut = true
	u.check(worth.values().all(func(w: Array) -> bool: return String(w[2]) == "resolved"), "CA13 with the roads open all three ways end it", worth)
	u.check(int(worth["hand"][0]) > int(worth["rode"][0]) and int(worth["rode"][0]) > int(worth["sent"][0]) and int(worth["hand"][1]) > int(worth["rode"][1]) and int(worth["rode"][1]) > int(worth["sent"][1]),
		"CA13 riding with it is worth more than handing it over, bringing it himself most", worth)
	_end()


func _end() -> void:
	carts = null                       # let go before the engine is: the session holds the Chronicle's library
	carter = null
	s = null
	quit(u.finish())
