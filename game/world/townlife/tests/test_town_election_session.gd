extends SceneTree
## Cloud CT, rows A51 and G159: the election day against a real session (Chronicle, purse, council, save) without a world: a
## stand-in valley holds the clock, the residents' table and the HUD. What the journey (test_town_election_day) does not live
## through.
##   ES1  the dusk bell of the eve says who stands and when the count is; the other bells keep their words; planted: without the
##        election's part it rings its own
##   ES2  the Ledger's count before the hour is refused in words that name the hour; planted: another refusal does not
##   ES3  two players, each one speech, one ballot, a share of the outcome of their own, and no hour passes for the other;
##        planted: a word booked under the other's name is caught
##   ES4  under siege, and under plague, nobody stands; at the hour nothing is counted, the day moves a fortnight on, no second
##        election opens, and what was said and voted is kept; the day after the crisis's end it is not asked again;
##        planted: a siege that keeps nobody away counts at once
##   ES5  the count falls due while the player is in another town: no hustings there, nothing counted there; saved there, loaded,
##        come home: counted once, seated, told once; planted: every town taken for home, the hustings stand abroad
##   ES6  the promise: a new effect until the next choosing and no enactment, so a motion may still be put; over one the council
##        passed it does nothing, and the keepers ask less instead, until the next choosing; planted: without that motion they do not
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_election_session.gd


class Hud extends Node:
	var said: Array[String] = []

	func show_toast(text: String) -> void:
		said.append(text)


class Ai extends Node:
	var table: ResidentScheduleTable = null
	var places: Object = null
	var nav: Object = null


class Valley extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var world: Object = null
	var ai_director: Ai = null
	var hud: Hud = null


class Town extends TownLife:
	var crises: Array = []
	var shown: Dictionary = {}

	func town_of(lv: Node, _sid: String) -> Dictionary:
		return {} if AwayTown.is_away(lv) else {"sid": TownLife.VALLEY_SID, "entity": 1, "name": "Belorgard", "tier": "town", "culture": ""}

	func crises_at(_lv: Node, _sid: String) -> Array:
		return crises

	func businesses(_lv: Node) -> Array:
		return []

	func open_part_page(_lv2: Node, _who: Dictionary, _page2: String, spec: Dictionary) -> Dictionary:
		shown = spec
		return spec


var _n := 0
var _fails := 0
var lv: Valley = null
var tl: Town = null
var el: TownElection = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A stand-in valley round `s`, as a new scene after a load is one.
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
	root.add_child(lv)
	tl = Town.new()
	el = tl.handlers["election"] as TownElection


func _to(day: int, minute: int) -> void:
	lv.session.chronicle.run_to_tick(day * 1440 + minute)


func _next() -> int:
	return TownElection.next_day(TownLife.today(lv) + 1)


func _of(day: int) -> Dictionary:
	return lv.session.ensure_election_sim(0).town_campaign(TownElection._seat(lv.session), day)


func _seated(c: Dictionary) -> bool:
	return String(c["state"]) == "closed" and String((lv.session.progression as ProgressionWorld).faction_ledger.town_chair(int(c["settlement_id"])).get("name", "")) == String(c["candidates"][String(c["winner_id"])]["name"])


func _ring(day: int, from: int, to: int) -> String:
	var r := TownRhythm.new()
	_to(day, from)
	r.tick(tl, lv, 0.0)
	lv.hud.said.clear()
	_to(day, to)
	r.tick(tl, lv, 0.0)
	return lv.hud.said.back() if not lv.hud.said.is_empty() else ""


func _run() -> void:
	var s := ValleySession.new()
	var b := s.boot({"seed": 11, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1], "starting_coin": 1600})
	_ok("ES0", bool(b.get("ok", false)), "a session for two players")
	if bool(b.get("ok", false)):
		_valley(s)
		_bell()
		_two()
		_put_off("siege")
		_put_off("plague")
		_promise()
		_elsewhere()
		var last := lv.session
		lv.free()
		last.release()
	print("TOWN ELECTION SESSION: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _bell() -> void:
	var d := _next()
	TownLifeLog.of(lv.session).set_biz(0, "valley:inn", {"friend": 0})      # the bells speak to who has used the town
	var noon := _ring(d - 1, 11 * 60 + 50, 12 * 60 + 5)
	var at := 0                                                             # by season
	for x: Dictionary in TownRhythm.day_of(11, tl.town_of(lv, ""), d - 1, 12.0)["bells"]:
		at = int(x["hour"]) * 60 if String(x["id"]) == "dusk" else at
	var dusk := _ring(d - 1, at - 10, at + 5)
	var c := _of(d)
	var names: Array = (c.get("candidates", {}) as Dictionary).values().map(func(x: Dictionary) -> String: return String(x["name"]))
	var says := func(line: String) -> bool: return names.size() == 2 and names.all(func(n: String) -> bool: return line.contains(n)) and line.contains("16:00")
	_ok("ES1", says.call(dusk) and noon != "" and not says.call(noon), "the dusk bell of the eve names both and the hour", "%s | noon: %s" % [dusk, noon])
	tl.handlers.erase("election")
	var bare := _own_dusk()
	tl.handlers["election"] = el
	_ok("ES1p", bare != "" and not says.call(bare), "planted: without the part the bell has its own words", bare)

	var model := ElectionCampaignModel.new(lv.session, 0)
	var r := model.tally(int(c["id"]))
	var wrong := model.tally(1)
	_ok("ES2", not bool(r["ok"]) and String(r["message"]).contains("16:00") and String(c["state"]) == "open", "the Ledger's early count is refused and names the hour", String(r["message"]))
	_ok("ES2p", not bool(wrong["ok"]) and not String(wrong["message"]).contains("16:00"), "planted: a count of no election is another refusal", String(wrong["message"]))


## The clock is past dusk: the same crossing, told to a bell that has not rung yet (it remembers a minute before dusk).
func _own_dusk() -> String:
	var r := TownRhythm.new()
	r._last_min = TownLife.now_min(lv) - 20.0
	lv.hud.said.clear()
	r.tick(tl, lv, 0.0)
	return lv.hud.said.back() if not lv.hud.said.is_empty() else ""


func _do(slot: int, at: String, choice: String) -> Dictionary:
	lv.local_slot = slot
	el._at = at
	return el.choose(tl, lv, {}, "election:" + choice)


func _two() -> void:
	var d := _next()
	_to(d, 10 * 60)
	el.refresh(tl, lv)
	var sim := lv.session.ensure_election_sim(0)
	var c := el.here(tl, lv)
	var ks := (c["candidates"] as Dictionary).keys()
	ks.sort()
	var fl := (lv.session.progression as ProgressionWorld).faction_ledger
	for slot in 2:
		fl.seat_by_station(slot, ValleyRankVerbs.of(lv.session).home_faction(slot), 1)      # scaffolding: sworn in, so each has a vote
	var t0 := ValleyOrientation.visible_minute(lv)
	var got: Array = []
	for slot in 2:
		for ch: String in ["plea:for:low_levy", "plea:against:civic_alms", "vote", "vote"]:
			got.append(bool(_do(slot, ks[slot], ch)["ok"]))
	var a0 := sim.acts_of(c, 0)
	var a1 := sim.acts_of(c, 1)
	var own := func() -> bool:
		return String((sim.acts_of(c, 0).get("speech", {}) as Dictionary).get("candidate_id", "")) == ks[0] and String((sim.acts_of(c, 1).get("speech", {}) as Dictionary).get("candidate_id", "")) == ks[1] \
			and String(sim.acts_of(c, 0).get("ballot", "")) == ks[0] and String(sim.acts_of(c, 1).get("ballot", "")) == ks[1]
	var all := 0
	for n: Variant in (sim.count(c)["votes"] as Dictionary).values():
		all += int(n)
	var one := 0
	for n: Variant in (sim.count(c, 0)["votes"] as Dictionary).values():
		one += int(n)
	_ok("ES3", got == [true, false, true, false, true, false, true, false] and own.call() and all == 9 and one == 8 and ValleyOrientation.visible_minute(lv) == t0,
		"two players: one speech and one ballot each, neither moves the other's clock", "%s %s | %s | %s" % [got, sim.count(c)["votes"], a0, a1])
	(c["by_slot"] as Dictionary)["0"] = a1
	_ok("ES3p", not own.call(), "planted: one player's word under the other's name is caught")
	(c["by_slot"] as Dictionary)["0"] = a0
	_to(d, 16 * 60)
	var told: Array = []
	for slot in 2:
		lv.local_slot = slot
		lv.hud.said.clear()
		el.refresh(tl, lv)
		el.refresh(tl, lv)
		told.append(lv.hud.said.duplicate())
	var fame := [0, 1].map(func(x: int) -> int: return int((TownLifeLog.of(lv.session).slot(x)["fame"] as Dictionary).get(TownLife.VALLEY_SID, 0)))
	var win := String(c["winner_id"])
	_ok("ES3b", _seated(c) and told[0].size() == 1 and told[1].size() == 1 and int(fame[ks.find(win)]) > int(fame[1 - ks.find(win)]), "counted once, told to each once, and who backed the winner is the better known", "%s, fame %s" % [told, fame])
	lv.local_slot = 0


func _put_off(crisis: String) -> void:
	var d := _next()
	_to(d, 10 * 60)
	el.refresh(tl, lv)
	var c := _of(d)
	var cid := int(c["id"])
	var ks := (c["candidates"] as Dictionary).keys()
	_do(0, ks[0], "plea:for:low_levy")
	_do(0, ks[0], "vote")
	var kept := RealmRng.canonical_json(c["by_slot"])
	var stood := not el.here(tl, lv).is_empty()
	tl.crises = [crisis]
	var gone := el.here(tl, lv).is_empty() and el.eve_line(tl, lv) == ""
	_to(d, 16 * 60 + 5)
	for _i in 3:
		el.refresh(tl, lv)
	var open: Array = lv.session.election_sim.campaigns.values().filter(func(x: Dictionary) -> bool: return String(x["state"]) == "open")
	var moved := String(c["state"]) == "open" and int(c["town_day"]) == d + 14 and open.size() == 1 and int(open[0]["id"]) == cid
	tl.crises = []
	_to(d, 17 * 60)
	el.refresh(tl, lv)                             # it lifts that same evening: today is past
	var again := _of(d).is_empty() and el.here(tl, lv).is_empty() and RealmRng.canonical_json(c["by_slot"]) == kept
	_ok("ES4-" + crisis, stood and gone and moved and again, "put off a fortnight, one election, what was said is kept", "day %d -> %d, %d open" % [d, int(c["town_day"]), open.size()])
	_to(d + 14, 16 * 60)
	el.refresh(tl, lv)
	_ok("ES4b-" + crisis, _seated(c) and RealmRng.canonical_json(c["by_slot"]) == kept and int((c["tally"]["votes"] as Dictionary).values().reduce(func(a: int, x: Variant) -> int: return a + int(x), 0)) == 8,
		"held a fortnight later, the early vote among them", str(c["tally"].get("votes", {})))
	# planted: the crisis is not one that keeps people home
	var away: Array = TownElection.doc()["stay_away"]
	var d2 := _next()
	_to(d2, 10 * 60)
	el.refresh(tl, lv)
	var c2 := _of(d2)
	away.erase(crisis)
	tl.crises = [crisis]
	_to(d2, 16 * 60)
	el.refresh(tl, lv)
	_ok("ES4p-" + crisis, String(c2["state"]) == "closed" and int(c2["town_day"]) == d2, "planted: a %s that keeps nobody away counts at once" % crisis)
	away.append(crisis)
	tl.crises = []


func _promise() -> void:
	var council := ValleyCouncil.of(lv.session)
	var fl := (lv.session.progression as ProgressionWorld).faction_ledger
	var fid := council.town_faction()
	var shop := {"sid": TownLife.VALLEY_SID}
	var res: Array = []
	for in_force: bool in [false, true]:
		var d := _next()
		council.effects.clear()
		for p: Dictionary in fl.get_enacted_policies(fid):
			fl.lapse_policy(fid, String(p["motion_kind"]))
		_to(d, 10 * 60)
		el.refresh(tl, lv)
		if in_force:         # scaffolding: both motions passed a week ago
			for k: String in ValleyCouncil.wired_motions():
				council.effects[k] = {"faction_id": fid, "motion_id": "m", "title": k, "enacted_day": d - 7, "peak_bp": 1000, "days": 28}
		var before: Dictionary = council.effects.duplicate(true)
		_to(d, 16 * 60)
		el.refresh(tl, lv)
		var c := _of(d)
		var kind := String(TownElection._pledge(String(c["candidates"][String(c["winner_id"])]["platform_id"]))["motion"])
		res.append({"kept": c.get("kept"), "own": bool((council.effects.get(kind, {}) as Dictionary).get("pledge", false)), "left": council.days_left(kind), "same": council.effects == before,
			"laws": fl.get_enacted_policies(fid).size(), "bp": el.price_bp(tl, lv, shop), "abroad": el.price_bp(tl, lv, {"sid": "elsewhere"}), "says": el.outcome(lv, c)})
		if in_force:
			var last_day := TownElection.next_day(d + 1)
			_to(last_day, 9 * 60)
			res.append(el.price_bp(tl, lv, shop))
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	var off := int(TownElection.doc()["already_bp"])
	_ok("ES6", a["kept"] == true and a["own"] and int(a["left"]) == 14 and int(a["laws"]) == 0, "a promise is a new effect for a fortnight, and no enactment", str(a))
	_ok("ES6b", b["kept"] == false and b["same"] and int(b["bp"]) == off and int(b["abroad"]) == 0 and String(b["says"]).contains("a twentieth") and int(res[2]) == 0, "where the council has it in force that stays, and the town's keepers ask less until the next choosing", str(b))
	_ok("ES6p", int(a["bp"]) == 0, "planted: without the council's motion the keepers ask what they did")
	council.effects.clear()


func _elsewhere() -> void:
	var d := _next()
	_to(d - 1, 17 * 60)
	el.refresh(tl, lv)
	var home := int(lv.session.active_settlement_id)
	var other := 0
	for h: Dictionary in lv.session.valley_map.hamlets:
		if int(h["settlement_id"]) != home:
			other = int(h["settlement_id"])
			break
	(lv.session.progression as ProgressionWorld).faction_ledger.set_town_chair(home, {"id": 1, "name": "Whoever Sat Before"})
	var was := (lv.session.progression as ProgressionWorld).faction_ledger.town_chair(home)
	var went := lv.session.travel_to_settlement(0, other)
	if TownLife.today(lv) <= d:
		_to(d + 1, 9 * 60)
	el.refresh(tl, lv)
	var now := TownLife.today(lv)
	_ok("ES5", bool(went.get("ok", false)) and AwayTown.is_away(lv) and String(_find(d)["state"]) == "open" and el.eve_line(tl, lv) == "", "in another town past the day: nothing is counted there", "day %d of %d" % [now, d])
	_to(TownElection.next_day(now), 10 * 60)
	var none := el.here(tl, lv).is_empty()
	AwayTown.planted_off = true
	TownElection.planted_anywhere = true          # home by either of the two rules that ask it
	var there := not el.here(tl, lv).is_empty()
	AwayTown.planted_off = false
	TownElection.planted_anywhere = false
	_ok("ES5p", none and there, "no hustings abroad on the next election day; planted: every town taken for home, they stand there")

	var path := ProjectSettings.globalize_path("user://town_election_away.rlmsav")
	var sv := lv.session.save_valley(path)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var old := lv.session
	_valley(s2)
	old.release()
	el.refresh(tl, lv)
	var still := String(_find(d)["state"])
	lv.session.travel_to_settlement(0, home)
	el.refresh(tl, lv)
	el.refresh(tl, lv)
	var c := _find(d)
	var said := lv.hud.said.filter(func(t: String) -> bool: return t.contains("is chosen"))
	_ok("ES5b", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and still == "open" and not AwayTown.is_away(lv) and _seated(c) and said.size() >= 1 and said.count(said[0]) == 1,
		"saved abroad, loaded, come home: counted, seated and told once", "%s -> %s, %s; saved %s, loaded %s" % [was, (lv.session.progression as ProgressionWorld).faction_ledger.town_chair(home), said, sv.get("ok"), ld.get("ok")])


## The campaign of day `d` whichever town one stands in.
func _find(d: int) -> Dictionary:
	for c: Dictionary in lv.session.ensure_election_sim(0).campaigns.values():
		if int(c.get("town_day", -1)) == d:
			return c
	return {"state": "none", "winner_id": ""}
