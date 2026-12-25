extends SceneTree
## Cloud CT, rows A51 and G159: the election day's rules, pure (TownElection's roll, ElectionCampaignSim's town campaign, the
## chair on the council). No world.
##   EL1  the days: one a fortnight, never a market day, its eve, or the council's sitting day
##   EL2  the roll: two stand for different pledges, seven others vote; the same for the same day, others on other days
##   EL3  over 200 elections each pledge wins its share (30 to 70 in a hundred), and no plea is always the best one
##   EL4  a player matters and does not own it: his best words alone turn some, never most; ill chosen words harm
##   EL5  once per election: one speech, two bought votes, one ballot; planted: without the limits a second speech goes through
##   EL6  the count waits for the hour: neither a panel's tally nor the days' passing counts it; planted: not held, it is counted
##   EL7  the vote without a player's words, money, ballot and candidacy is the vote as it was before them
##   EL8  who is honest asks more and tells sooner; a vote told of shames whom it was bought for
##   EL9  a save's JSON brings the campaign back to the same count
##   EL10 whom the town chose sits: the council keeps its size, the next one takes the same chair, a load keeps it
##   EL11 the town's campaign takes the place (and the number) of the one the Ledger had opened for that seat
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_election.gd

var _n := 0
var _fails := 0
var _names := {}


func _initialize() -> void:
	_run()
	print("TOWN ELECTION: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _open(sim: ElectionCampaignSim, seed: int, day: int, limits: Variant = null) -> Dictionary:
	var r := TownElection.roll(seed, day, _names)
	sim.open_town_campaign("seat_1002", 1002, r["electors"], r["candidates"], day, 1, limits if limits is Dictionary else TownElection.doc()["limits"])
	return sim.town_campaign("seat_1002", day)


func _run() -> void:
	for p: Dictionary in ResidentScheduleTable.new(11).people:
		_names[String(p["key"])] = String(p["speaker"])
	var days: Array = []
	var d := 0
	while days.size() < 200:
		d = TownElection.next_day(d + 1)
		days.append(d)
	var gaps := range(1, days.size()).map(func(i: int) -> int: return int(days[i]) - int(days[i - 1]))
	var clash := days.any(func(x: int) -> bool: return x % 7 == TownRhythm.market_offset(11, {"sid": TownLife.VALLEY_SID, "entity": 1}) or (x + 1) % 7 == TownRhythm.market_offset(11, {"sid": TownLife.VALLEY_SID, "entity": 1}) or x % ValleyCouncil.sits_every() == 0)
	_ok("EL1", gaps.all(func(g: int) -> bool: return g == 14) and not clash and TownElection.next_day(int(days[0])) == int(days[0]), "one a fortnight, clear of the market, its eve and the council", str(days.slice(0, 4)))

	var fine := true
	var casts := {}
	for x: int in days.slice(0, 40):
		var r := TownElection.roll(11, x, _names)
		var cs: Array = r["candidates"]
		var es: Array = r["electors"]
		fine = fine and cs.size() == 2 and cs[0]["platform_id"] != cs[1]["platform_id"] and es.size() == 7 and r == TownElection.roll(11, x, _names) \
			and es.all(func(e: Dictionary) -> bool: return e["key"] != cs[0]["key"] and e["key"] != cs[1]["key"] and String(e["name"]) != "")
		casts["%s-%s" % [cs[0]["key"], cs[1]["key"]]] = true
	_ok("EL2", fine and casts.size() >= 8, "two stand, seven others vote, another pair on other days", "%d pairs in 40" % casts.size())

	var won := {}
	var best_plea := {}
	var best_turns := 0
	var all_turns := 0
	var harms := 0
	var close := 0
	var hint_right := 0
	for x: int in days:
		var sim := ElectionCampaignSim.new(11)
		var c := _open(sim, 11, x)
		var res := sim.count(c)
		var pl := String(c["candidates"][String(res["winner_id"])]["platform_id"])
		won[pl] = int(won.get(pl, 0)) + 1
		close += int(int(res["winner_votes"]) <= 5)
		var loser := ""
		for k: Variant in (c["candidates"] as Dictionary).keys():
			if String(k) != String(res["winner_id"]):
				loser = String(k)
		var top := -9999
		var top_p := ""
		for p: String in (TownElection.doc()["pleas"] as Dictionary).keys():
			var s2 := ElectionCampaignSim.new(11)
			var c2 := _open(s2, 11, x)
			var sp := s2.deliver_speech(0, int(c2["id"]), p, loser)
			harms += int(int(sp["delta_bp"]) < 0)
			if int(sp["delta_bp"]) > top:
				top = int(sp["delta_bp"])
				top_p = p
		var movers := {}
		for e: Dictionary in (c["electors"] as Dictionary).values():
			movers[TownElection.care_of(sim, e)] = int(movers.get(TownElection.care_of(sim, e), 0)) + 1
		var hinted := movers.keys()
		hinted.sort_custom(func(a: String, b: String) -> bool: return int(movers[a]) > int(movers[b]) or (movers[a] == movers[b] and a < b))
		hint_right += int(hinted[0] == top_p)
		best_plea[top_p] = int(best_plea.get(top_p, 0)) + 1
		var s3 := ElectionCampaignSim.new(11)
		var c3 := _open(s3, 11, x)
		s3.deliver_speech(0, int(c3["id"]), top_p, loser)
		best_turns += int(String(s3.count(c3)["winner_id"]) == loser)
		var greedy: Array = (c3["electors"] as Dictionary).values().filter(func(e: Dictionary) -> bool: return String(s3.count(c3)["ballots"][int(e["id"])]["candidate_id"]) != loser)
		greedy.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(TownElection.offer_of(a)["price"]) < int(TownElection.offer_of(b)["price"]))
		for e: Dictionary in greedy.slice(0, 2):
			s3.buy_vote(0, int(c3["id"]), int(e["id"]), int(TownElection.offer_of(e)["price"]), int(TownElection.tells(11, 0, x, e)), loser)
		s3.cast_ballot(0, int(c3["id"]), loser)
		all_turns += int(String(s3.count(c3)["winner_id"]) == loser)
	var share := float(won.get("low_levy", 0)) / days.size()
	_ok("EL3", share >= 0.3 and share <= 0.7 and best_plea.values().all(func(n: int) -> bool: return n < 160) and best_plea.size() >= 2, "each pledge wins its share, no plea is always best", "%s, best plea %s, %d of 200 by five votes or fewer" % [won, best_plea, close])
	_ok("EL3b", hint_right >= 100, "the plea the button says moves the most is the best one more often than not", "%d of 200" % hint_right)
	_ok("EL4", best_turns >= 40 and best_turns <= 130 and all_turns > best_turns and all_turns <= 195 and harms > 0, "words alone turn some elections, words, money and a vote more, never all", "speech %d, all %d of 200, %d speeches fell flat of 600" % [best_turns, all_turns, harms])

	var own := 0
	var idle := 0
	for x: int in days:
		var s4 := ElectionCampaignSim.new(11)
		var c4 := _open(s4, 11, x)
		var id4 := int(c4["id"])
		var pledge := "low_levy" if x % 2 == 0 else "strong_watch"
		s4.stand_candidate(0, id4, pledge, 3, "You")
		idle += int(String(s4.count(c4)["winner_id"]) == "slot_0")
		var tops := {}
		for e: Dictionary in (c4["electors"] as Dictionary).values():
			tops[TownElection.care_of(s4, e)] = int(tops.get(TownElection.care_of(s4, e), 0)) + 1
		var order := tops.keys()
		order.sort_custom(func(a: String, b: String) -> bool: return int(tops[a]) > int(tops[b]) or (tops[a] == tops[b] and a < b))
		s4.deliver_speech(0, id4, order[0])
		var left: Array = (c4["electors"] as Dictionary).values().filter(func(e: Dictionary) -> bool: return String(s4.count(c4)["ballots"][int(e["id"])]["candidate_id"]) != "slot_0")
		left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(TownElection.offer_of(a)["price"]) < int(TownElection.offer_of(b)["price"]))
		for e: Dictionary in left.slice(0, 2):
			s4.buy_vote(0, id4, int(e["id"]), int(TownElection.offer_of(e)["price"]), int(TownElection.tells(11, 0, x, e)))
		s4.cast_ballot(0, id4, "slot_0")
		own += int(String(s4.count(c4)["winner_id"]) == "slot_0")
	_ok("EL4b", own >= 30 and own <= 140 and own > idle, "a player who stands can win it by working for it, and does not always", "%d of 200, %d without a word" % [own, idle])

	var day: int = days[3]
	var sim := ElectionCampaignSim.new(11)
	var c := _open(sim, 11, day)
	var cid := int(c["id"])
	var ks := (c["candidates"] as Dictionary).keys()
	var es: Array = (c["electors"] as Dictionary).keys()
	var bare := RealmRng.canonical_json(sim.count(c)["votes"])
	var once := [sim.deliver_speech(0, cid, "low_levy", ks[0]), sim.deliver_speech(0, cid, "low_levy", ks[1]), sim.buy_vote(0, cid, es[0], 80, 0, ks[0]), sim.buy_vote(0, cid, es[0], 80, 0, ks[0]),
		sim.buy_vote(0, cid, es[1], 80, 1, ks[1]), sim.buy_vote(0, cid, es[2], 80, 0, ks[0]), sim.cast_ballot(0, cid, ks[0]), sim.cast_ballot(0, cid, ks[1])].map(func(r: Dictionary) -> bool: return bool(r["ok"]))
	_ok("EL5", once == [true, false, true, false, true, false, true, false], "one speech, two votes bought, one ballot", str(once))
	var loose := ElectionCampaignSim.new(11)
	var lc := _open(loose, 11, day)
	lc.erase("limits")
	loose.deliver_speech(0, int(lc["id"]), "low_levy", ks[0])
	_ok("EL5p", bool(loose.deliver_speech(0, int(lc["id"]), "low_levy", ks[0])["ok"]), "planted: without limits a second speech goes through")

	var early := sim.tally_campaign(cid)
	var rolled := sim.advance_day(3)
	_ok("EL6", String(early.get("reason", "")) == "not_yet" and rolled.is_empty() and String(c["state"]) == "open", "nobody counts before the hour")
	lc["held"] = false
	_ok("EL6p", loose.advance_day(3).size() == 1 and String(lc["state"]) == "closed", "planted: not held, the days count it")

	sim.stand_candidate(0, cid, "low_levy", 3, "You")
	_ok("EL7", RealmRng.canonical_json(sim.count(c, 0)["votes"]) == bare and RealmRng.canonical_json(sim.count(c)["votes"]) != bare and (sim.count(c, 0)["votes"] as Dictionary).size() == 2,
		"without the player it is the vote of before", "%s, now %s" % [bare, sim.count(c)["votes"]])

	var hon := {"id": 1, "traits": {"honest": 80}}
	var sly := {"id": 1, "traits": {"honest": -40}}
	var told := [0, 0]
	for x: int in days:
		told[0] += int(TownElection.tells(11, 0, x, hon))
		told[1] += int(TownElection.tells(11, 0, x, sly))
	_ok("EL8", int(TownElection.offer_of(hon)["price"]) > int(TownElection.offer_of(sly)["price"]) and told[0] > told[1] * 3 and told[1] > 0 and int(c["candidates"][ks[1]]["scandal_bp"]) > 0, "the honest ask more and tell sooner; what is told shames", "told %s of 200" % str(told))

	var back := ElectionCampaignSim.new(11)
	back.import_state_dict(JSON.parse_string(RealmRng.canonical_json(sim.export_state_dict())) as Dictionary)
	var bc := back.town_campaign("seat_1002", day)
	bc["held"] = false
	c["held"] = false
	var t1 := sim.tally_campaign(cid)
	var t2 := back.tally_campaign(cid)
	_ok("EL9", bool(t1["ok"]) and t1 == t2 and sim.state_digest() == back.state_digest(), "a load counts the same", str(t1))

	var fl := FactionLedger.new(11)
	var seats := func() -> Array: return ((fl.factions["free_guild"] as Dictionary)["councillors"] as Array).map(func(x: Dictionary) -> int: return int(x["id"]))
	var was: Array = seats.call()
	fl.set_town_chair(1002, {"id": 800001, "name": "A", "role": "councillor", "traits": {"bold": 20}})
	var one: Array = seats.call()
	fl.set_town_chair(1002, {"id": 800002, "name": "B", "role": "councillor", "traits": {"bold": 20}})
	var two: Array = seats.call()
	var fl2 := FactionLedger.new(11)
	var lr := fl2.from_shared_save_dict(JSON.parse_string(RealmRng.canonical_json(fl.to_shared_save_dict())))
	fl.set_town_chair(1002, {"slot": 0, "name": "You"})
	_ok("EL10", was.size() == 5 and one.size() == 5 and one.has(800001) and two.size() == 5 and two.has(800002) and not two.has(800001) and two.slice(0, 4) == was.slice(0, 4)
		and bool(lr["ok"]) and int(fl2.town_chair(1002)["id"]) == 800002 and fl2.state_hash() != "" and (seats.call() as Array).size() == 4 and not bool(fl.set_town_chair(1, {"id": 3})["ok"]),
		"the chosen sit, one chair a town, five in all; a player's chair is their own", "%s -> %s -> %s, load %s" % [was, one, two, lr])

	var lg := ElectionCampaignSim.new(11)
	var o := lg.open_campaign("seat_1002", 1002, [{"id": 5}], [{"id": "npc_1", "platform_id": "low_levy"}], 14)
	lg.stand_candidate(0, int(o["campaign_id"]), "strong_watch", 2, "You")
	var nc := _open(lg, 11, day)
	_ok("EL11", lg.campaigns.size() == 1 and int(nc["id"]) == int(o["campaign_id"]) and (nc["candidates"] as Dictionary).has("slot_0") and not (nc["candidates"] as Dictionary).has("npc_1"), "one seat, one election: the Ledger's gives way, who stood in it stands")
	for x: int in days.slice(4, 14):
		var k := _open(lg, 11, x)
		k["held"] = false
		lg.tally_campaign(int(k["id"]))
	_open(lg, 11, days[14])
	_ok("EL12", lg.campaigns.size() == ElectionCampaignSim.KEEP_CLOSED + 1, "old counts leave the book", str(lg.campaigns.size()))
