extends SceneTree
## Cloud CT, rows V91, A51 and A52: the council's chamber against a real session (Chronicle, purse, council, election, save)
## without a world: a stand-in valley holds the room, the clock's hour, the residents' table and the player's body. What the
## journey (test_town_council_hall) does not live through.
##   CS1  whom the town chose at the election sits in the chamber at the next sitting, at a speaker's place, votes, and is not at
##        the bench that evening; planted: an election that seats nobody leaves the place to the realm's own
##   CS2  a promise and the council do not fight: what the promise gives already the town does not bring to a vote; the chosen
##        one is for the motion they were chosen on; planted: the same mind without the promise votes against it
##   CS3  a player who holds the town's chair has a ballot below a Councillor's rank, it is counted, and once; planted: a second player
##        without the chair is refused
##   CS3b a Councillor's ballot from the chamber's card
##   CS4  a sworn member's word wins two, a stranger's one, on the same council
##   CS5  two players, one word each on one motion: each their own, a second refused, both in the outcome with what each did; planted:
##        the vote less the wrong player's word is another vote
##   CS6  nobody calls the vote: at 22:00 it is taken with the player there, and told; planted: not at 21:00; the day's turn does not vote again
##   CS7  the stall toll through the chamber: carried, every stall is cheaper by the council's own bound; planted: voted down, no price moves
##   CS9  the quarrel the town puts before the council (ValleyMatters) begins and ends on the same days whether frames are many or
##        none between the nights; planted: left to the frames' poll it does not
##   CS8  a save and a load keep the motion, who put it, both words, the chair and its promise
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_council_session.gd


class Hud extends Node:
	var said: Array[String] = []

	func show_toast(text: String) -> void:
		said.append(text)


class Ai extends Node:
	var table: ResidentScheduleTable = null
	var places: Object = null
	var nav: Object = null
	var residents: Object = null
	var rigs: Object = null


class World extends Node3D:
	var council_room: CouncilRoom = null
	var culture_id := &"hearthfolk"


class Clock extends Node:
	signal day_rolled(day_start: int, days: int)


class Valley extends Node:
	var living_clock: Clock = null
	var session: ValleySession = null
	var local_slot := 0
	var world: World = null
	var player_actor: Node3D = null
	var ai_director: Ai = null
	var hud: Hud = null


class Town extends TownLife:
	func town_of(_lv: Node, _sid: String) -> Dictionary:
		return {"sid": TownLife.VALLEY_SID, "entity": 1, "name": "Belorgard", "tier": "town", "culture": ""}

	func crises_at(_lv: Node, _sid: String) -> Array:
		return []

	func businesses(_lv: Node) -> Array:
		return []


const WATCH := "fund_watch"
const TOLL := "lower_tariff"

var _n := 0
var _fails := 0
var lv: Valley = null
var tl: Town = null
var el: TownElection = null
var ch: TownCouncilHall = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _valley(s: ValleySession) -> void:
	if lv != null:
		lv.free()
	lv = Valley.new()
	lv.session = s
	lv.ai_director = Ai.new()
	lv.ai_director.table = ResidentScheduleTable.new(int(s.world_seed))
	lv.add_child(lv.ai_director)
	lv.hud = Hud.new()
	lv.add_child(lv.hud)
	lv.world = World.new()
	lv.add_child(lv.world)
	lv.world.council_room = CouncilRoom.new()
	lv.world.add_child(lv.world.council_room)
	lv.player_actor = Node3D.new()
	lv.add_child(lv.player_actor)
	root.add_child(lv)
	lv.player_actor.global_position = Vector3(0, 0, 3.4)
	tl = Town.new()
	el = tl.handlers["election"] as TownElection
	ch = TownCouncilHall.new()


func _c() -> ValleyCouncil:
	return ValleyCouncil.of(lv.session)


func _fl() -> FactionLedger:
	return _c().ledger()


func _fid() -> String:
	return _c().town_faction()


func _seats() -> Array:
	return (_fl().factions[_fid()] as Dictionary)["councillors"]


func _to(day: int, hour: int) -> void:
	lv.session.chronicle.run_to_tick(day * 1440 + hour * 60)
	_c().on_day()


## On to the next sitting evening, `hour` o'clock.
func _evening(hour := 18) -> void:
	_to(_c().today() + 1, 6)
	_to(_c().next_sitting_day() - 1, hour)


func _tick() -> void:
	ch.on_valley_tick(lv, 0.5)


## Gives the council minds of these scores on `kind` (within the vote's own noise), the realm's names and ids left as they are.
func _minds(kind: String, scores: Array) -> void:
	var def: Dictionary = FactionLedger.MOTION_CATALOG[kind]
	var key: String = "loyal" if kind == WATCH else "kind"
	for i in _seats().size():
		_seats()[i]["traits"] = {key: roundi((float(scores[i]) - float(def["base_score"])) / float(def["trait_weights"][key]))}
		_seats()[i].erase("pledge")


func _rank(slot: int, idx: int) -> void:
	var rep: Dictionary = (_fl()._slots[slot]["factions"] as Dictionary)[_fid()]
	rep["rank_index"] = idx
	rep["rank_id"] = String(FactionLedger.RANK_LADDER[idx]["id"])


## A motion of `kind` and no other before the council.
func _put(kind: String) -> String:
	for m: Dictionary in _c().open_motions(_fid()):
		(_fl().factions[_fid()]["motions"] as Dictionary).erase(m["motion_id"])
	_fl().lapse_policy(_fid(), kind)
	return String(_fl().table_motion(_fid(), kind).get("motion_id", ""))


func _run() -> void:
	var s := ValleySession.new()
	var b := s.boot({"seed": 11, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1], "starting_coin": 1600})
	_ok("CS0", bool(b.get("ok", false)), "a session for two players")
	if bool(b.get("ok", false)):
		_valley(s)
		_chosen()
		_promise()
		_chair_of_a_player()
		_bonus()
		_two_words()
		_ten_o_clock()
		_toll()
		_saved()
		_same_days()
		lv.free()
	print("TOWN COUNCIL SESSION: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _election() -> Dictionary:
	var d := TownElection.next_day(TownLife.today(lv) + 1)
	_to(d, 10)
	el.refresh(tl, lv)
	_to(d, 16)
	el.refresh(tl, lv)
	return lv.session.ensure_election_sim(0).town_campaign(TownElection._seat(lv.session), d)


func _town_seats() -> Array:
	return _seats().filter(func(x: Dictionary) -> bool: return int(x.get("town", 0)) != 0)


func _chosen() -> void:
	TownElection.planted_no_chair = true
	_election()
	_evening()
	_tick()
	var none := _town_seats().is_empty() and TownCouncilHall.seated_resident(lv) == "" and ch.seats.values().all(func(x: Dictionary) -> bool: return String(x.get("resident", "")) == "")
	TownElection.planted_no_chair = false
	var e := _election()
	var key := String(e["winner_id"])
	var pl: Dictionary = (TownElection.doc()["pledges"] as Dictionary)[String((e["candidates"][key] as Dictionary)["platform_id"])]
	el.refresh(tl, lv)
	var by_day: bool = not lv.ai_director.table.posted.has(key) or TownLife.hour_of(lv) < 17.0
	var days := _c().sits_in_days() - 1
	_evening()
	_tick()
	el.refresh(tl, lv)
	var seat: Dictionary = {}
	for x: Dictionary in ch.seats.values():
		if String(x.get("resident", "")) == key:
			seat = x
	var ms := _c().open_motions(_fid())
	var mine := {}
	for bl: Dictionary in _fl().council_ballots(_fid(), String(ms[0]["motion_id"]))["ballots"]:
		if String(bl["name"]) == String(e["candidates"][key]["name"]):
			mine = bl
	_ok("CS1", _town_seats().size() == 1 and String(seat.get("place", "")) == "speaker" and not mine.is_empty() and int(seat["side"]) == int(TownCouncilHall.SIDE[mine["vote"]])
		and TownCouncilHall.seated_resident(lv) == key and lv.ai_director.table.posted.has(key) and by_day and days <= 7 and _seats().size() == FactionLedger.COUNCIL_SEATS,
		"chosen on the election day, he sits in the chamber at the next sitting and votes", "%s: %s on '%s'" % [mine.get("name", ""), mine.get("vote", ""), ms[0]["title"]])
	_ok("CS1p", none, "planted: an election that seats nobody: only the realm's own are there")
	_ok("CS2", String(ms[0]["motion_kind"]) != String(pl["motion"]) and _c().effect_for(String(pl["motion"]), _fid()) > 0 and String(_town_seats()[0]["pledge"]) == String(pl["motion"]),
		"what his promise gives already is not before the council", "promised %s, before it %s" % [pl["motion"], ms[0]["motion_kind"]])


func _promise() -> void:
	var cd: Dictionary = _town_seats()[0]
	var kind := String(cd["pledge"])
	var before := _c().strength_bp(kind)
	var mid := _put(kind)
	cd["traits"] = {"greedy": 60}                     # by himself he would be against either
	var how := func() -> String:
		for bl: Dictionary in _fl().council_ballots(_fid(), mid)["ballots"]:
			if int(bl["id"]) == int(cd["id"]):
				return String(bl["vote"])
		return ""
	var bound: String = how.call()
	var held := _fl().leaning(_fid(), mid)
	cd.erase("pledge")
	var free: String = how.call()
	cd["pledge"] = kind
	for x: Dictionary in _seats():
		_fl().sway_councillor(_fid(), mid, int(x["id"]), 60)
	_c().sit_tonight()
	var eff: Dictionary = _c().effects.get(kind, {})
	_ok("CS2b", bound == "aye" and held.x >= 1 and free == "nay" and before > 0 and not bool(eff.get("pledge", false)) and _c().strength_bp(kind) >= before,
		"he is for the motion he was chosen on, and it takes the promise's place (planted: without the promise he votes against)", "%s, without %s; %d -> %d bp" % [bound, free, before, _c().strength_bp(kind)])
	_c().effects.clear()
	for k: String in ValleyCouncil.wired_motions():
		_fl().lapse_policy(_fid(), k)


func _chair_of_a_player() -> void:
	_evening()
	var home := int(lv.session.active_settlement_id)
	_fl().set_town_chair(home, {"slot": 0, "name": "You"})
	var mid := _put(WATCH)
	_minds(WATCH, [20.0, 20.0, -20.0, -20.0])
	lv.local_slot = 0
	ch.floor_card(lv)
	var ids: Array = (ch.last_card["choices"] as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
	var rank := int(_fl().get_faction_rep(0, _fid())["rank_index"])
	var before := _c().standing_vote(_fid(), mid)
	ch._lv = lv
	ch.choose(lv, "ballot:aye")
	var after := _c().standing_vote(_fid(), mid)
	var twice := _c().vote(0, mid, "aye")
	var other := _c().vote(1, mid, "aye")
	lv.local_slot = 1
	ch.floor_card(lv)
	var ids1: Array = (ch.last_card["choices"] as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
	lv.local_slot = 0
	_ok("CS3", _seats().size() == 4 and rank < 5 and "ballot:aye" in ids and not bool(before["passed"]) and bool(after["passed"]) and int(after["ayes"]) == int(before["ayes"]) + 1
		and not bool(twice["ok"]) and not bool(other["ok"]) and not ("ballot:aye" in ids1),
		"the town's chair gives a player a ballot, once (planted: the other player has none)", "rank %d; %d to %d -> %d to %d" % [rank, before["ayes"], before["nays"], after["ayes"], after["nays"]])
	var o: Dictionary = _c().sit_tonight()[0]
	ch.result(lv)
	_ok("CS3a", bool(o["passed"]) and int(o["ayes"]) == 3 and String(ch.last_card["facts"][0]["v"]).ends_with(", you"), "and it carries the motion", "%d to %d, for: %s" % [o["ayes"], o["nays"], ch.last_card["facts"][0]["v"]])
	# a Councillor, without the chair
	var keys := (TownElection.doc()["people"] as Dictionary).keys()
	_fl().set_town_chair(home, {"id": TownElection.CHAIR_ID, "name": "Orin Hartley", "role": "councillor", "traits": (TownElection.doc()["people"][keys[0]] as Dictionary)["traits"], "pledge": WATCH})
	_evening()
	mid = _put(TOLL)
	_fl().seat_by_station(1, _fid(), 5)
	lv.local_slot = 1
	ch.floor_card(lv)
	var n0 := int(_c().standing_vote(_fid(), mid)["nays"])
	ch.choose(lv, "ballot:nay")
	var pv: Dictionary = (_fl().get_motion(_fid(), mid)["player_votes"] as Dictionary).get("1", {})
	_ok("CS3b", int(_fl().get_faction_rep(1, _fid())["rank_index"]) == 5 and String(pv.get("vote", "")) == "nay" and int(_c().standing_vote(_fid(), mid)["nays"]) == n0 + int(pv.get("weight", 0)) and str(ch.last_card["notice"]).contains("nay"),
		"a Councillor casts his ballot from the chamber's card", str(pv))
	lv.local_slot = 0
	_put(TOLL)


func _bonus() -> void:
	_evening()
	var mid := _put(WATCH)
	_minds(WATCH, [20.0, -8.0, -12.0, -16.0, -30.0])
	for m: Array in [[0, 1], [1, 5]]:
		_rank(m[0], m[1])
	var one := _c().would_win(0, mid, "aye")
	var two := _c().would_win(1, mid, "aye")
	var a0 := int(_c().standing_vote(_fid(), mid)["ayes"])
	var r := _c().speak(1, mid, "aye")
	var a1 := int(_c().standing_vote(_fid(), mid)["ayes"])
	_ok("CS4", one.size() == 1 and two.size() == 2 and (r["won"] as Array).size() == 2 and a1 == a0 + 2 and String(one[0]["name"]) == String(_seats()[1]["name"]),
		"a sworn member's word wins two, a stranger's the one least sure", "%d -> %d for: %s" % [a0, a1, r["won"]])


func _two_words() -> void:
	_evening()
	var mid := _put(WATCH)
	_minds(WATCH, [20.0, 20.0, 9.0, -10.0, -20.0])
	for slot in 2:
		_rank(slot, 0)
	var r0 := _c().speak(0, mid, "nay")
	var clean := not _c().has_spoken(1, mid)
	var r1 := _c().speak(1, mid, "aye")
	var again := not bool(_c().speak(0, mid, "nay")["ok"]) and not bool(_c().speak(1, mid, "nay")["ok"])
	var st: Dictionary = _c()._slots
	var less0 := _c().standing_vote(_fid(), mid, st[0]["spoken"][mid]["sway"])
	var less1 := _c().standing_vote(_fid(), mid, st[1]["spoken"][mid]["sway"])
	var o: Dictionary = _c().sit_tonight()[0]
	var ws: Array = o["words"]
	_ok("CS5", bool(r0["ok"]) and bool(r1["ok"]) and clean and again and ws.size() == 2 and int(ws[0]["slot"]) == 0 and String(ws[0]["side"]) == "nay" and int(ws[1]["slot"]) == 1 and String(ws[1]["side"]) == "aye"
		and bool(ws[0]["counted"]) == (bool(less0["passed"]) != bool(o["passed"])) and bool(ws[1]["counted"]) == (bool(less1["passed"]) != bool(o["passed"])),
		"two players, one word each, both in the outcome", "%s / %s; %d to %d; %s" % [r0["won"], r1["won"], o["ayes"], o["nays"], str(ws)])
	_ok("CS5p", int(less0["ayes"]) != int(less1["ayes"]), "planted: less the wrong player's word it is another vote", "%d, %d" % [less0["ayes"], less1["ayes"]])
	var said: Array = []
	for slot in 2:
		lv.local_slot = slot
		ch.result(lv)
		said.append(ch.last_text)
	lv.local_slot = 0
	_ok("CS5b", said[0] != said[1] and String(said[0]).ends_with(TownCouncilHall.W("counted_nobody")) and String(said[1]).contains(String(r1["won"][0])), "each hears what became of their own word", str(said).replace("\n", " / "))


func _ten_o_clock() -> void:
	_c().effects.clear()
	for k: String in ValleyCouncil.wired_motions():
		_fl().lapse_policy(_fid(), k)
	_evening()
	_put(WATCH)
	var n := _c().sittings
	_tick()
	_to(_c().today(), 21)
	_tick()
	var early := _c().sittings
	ch.last_card = {}
	_to(_c().today(), 22)
	_tick()
	var at_ten := _c().sittings
	var told := str(ch.last_card.get("title", ""))
	var st := TownCouncilHall.state_of(lv)
	_to(_c().today() + 1, 6)
	_tick()
	_ok("CS6", early == n and at_ten == n + 1 and (told.begins_with("Carried") or told.begins_with("Voted down")) and st == "risen" and _c().sittings == at_ten and _c().sits_in_days() == ValleyCouncil.sits_every(),
		"at 22:00 the vote is taken and told (planted: not at 21:00); the day's turn does not vote again", "'%s'" % told)


func _toll() -> void:
	var down := _toll_vote(-20.0)
	var up := _toll_vote(20.0)
	var bound := int(ValleyCouncil.motion_cfg(TOLL)["peak_bp"])
	var ok := 0
	for g: Variant in up[1]:
		var plain := int(up[1][g][0])
		var now := int(up[1][g][1])
		ok += int(now <= plain and now >= floori(plain * (1.0 - bound / 10000.0)))
	var cheaper := (up[1] as Dictionary).values().filter(func(p: Array) -> bool: return int(p[1]) < int(p[0])).size()
	_ok("CS7", bool(up[0]) and cheaper >= 4 and ok == (up[1] as Dictionary).size(), "the stall toll carried in the chamber: the stalls are cheaper, inside the council's bound", "%d of %d cheaper: %s" % [cheaper, up[1].size(), str(up[1]).left(160)])
	_ok("CS7p", not bool(down[0]) and (down[1] as Dictionary).values().all(func(p: Array) -> bool: return p[0] == p[1]), "planted: voted down, no price moves")


## Votes on the toll with every mind at `score` by "stay for the vote": [passed, {good: [price without the relief, price]}].
func _toll_vote(score: float) -> Array:
	_c().effects.clear()
	_c().apply_effects()
	_evening()
	_put(TOLL)
	_minds(TOLL, [score, score, score, score, score])
	ch._lv = lv
	ch.listen(lv)
	ch.choose(lv, "stay")
	var s := lv.session.surfaces
	var out: Dictionary = {}
	for g: Variant in ValleySurfaces.BASE_PRICES.keys():
		var now := s.buy_price(g)
		var bp := s.policy_buy_relief_bp
		s.policy_buy_relief_bp = 0
		out[String(g)] = [s.buy_price(g), now]
		s.policy_buy_relief_bp = bp
	return [bool((_c().last_outcomes()[-1] as Dictionary)["passed"]), out]


## Forty days of a fresh journey, `polls` frames of a second in each, the council and the matter told of each day's turn as LivingClock tells
## them: what began and ended when.
func _forty(polls: int, told: bool) -> String:
	var s := ValleySession.new()
	s.boot({"seed": 11, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0], "starting_coin": 100})
	_valley(s)
	var vm := ValleyMatters.new()
	if told:
		lv.living_clock = Clock.new()
		lv.add_child(lv.living_clock)
	vm.on_valley_tick(lv, 0.01)
	var d0 := _c().today()
	for d in range(1, 41):
		s.chronicle.run_to_tick((d0 + d) * 1440 + 8 * 60)
		_c().on_day()
		if told:
			lv.living_clock.day_rolled.emit((d0 + d) * 1440, 1)
		if d % 9 == polls or polls > 1:
			for _i in 8:
				vm.on_valley_tick(lv, 0.25)
	var out := str(vm.log)
	s.release()
	return out


func _same_days() -> void:
	lv.session.release()
	var many := _forty(3, true)
	var few := _forty(1, true)
	var p_many := _forty(3, false)
	var p_few := _forty(1, false)
	_ok("CS9", many == few and many.contains("began"), "the town's quarrels fall on the same days however the frames fall (planted: by the poll alone they do not)", many.left(260))
	_ok("CS9p", p_many != p_few, "planted: left to the poll", "%s | %s" % [p_many.left(140), p_few.left(140)])


func _saved() -> void:
	_c().effects.clear()
	_evening()
	var mid := _put(WATCH)
	_minds(WATCH, [20.0, 20.0, 9.0, -10.0, -20.0])
	_town_seats()[0]["pledge"] = WATCH
	_c().speak(0, mid, "aye")
	_c().speak(1, mid, "nay")
	var by := String(_fl().get_motion(_fid(), mid)["tabled_by"])
	var v0 := _c().standing_vote(_fid(), mid)
	var path := ProjectSettings.globalize_path("user://town_council_session.rlmsav")
	var sv := lv.session.save_valley(path)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var old := lv.session
	_valley(s2)
	old.release()
	var v1 := _c().standing_vote(_fid(), mid) if _fl().get_motion(_fid(), mid).size() > 0 else {}
	_ok("CS8", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and by != "" and String(_fl().get_motion(_fid(), mid).get("tabled_by", "")) == by and _c().spoken_side(0, mid) == "aye" and _c().spoken_side(1, mid) == "nay"
		and v1.get("ayes") == v0["ayes"] and v1.get("nays") == v0["nays"] and _town_seats().size() == 1 and String(_town_seats()[0]["pledge"]) == WATCH and TownCouncilHall.state_of(lv) == "sitting",
		"a save and a load keep the motion, who put it, both words and the chair", "%s; %d to %d; %s" % [by, v0["ayes"], v0["nays"], sv.get("error", "")])
