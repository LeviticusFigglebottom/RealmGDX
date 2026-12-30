extends SceneTree
## Cloud CT, rows A51 and G159: an election day in Belorgard. From New Journey, by player commands (walk, face, interact, a card's
## buttons, the wait key, quick save and quick load): the player lives till the eve, reads who stands, goes to the square, speaks,
## buys votes, and hears the count.
##   ED1  an ordinary day: no hustings, no prompt where they would stand, no word of it; planted: nor at noon of the eve
##   ED2  the evening before, the inn's card and the notice board name the two, what they promise and the hour
##   ED3  election day: a table and two candidates apart, clear of walls; before the hour nothing; those who vote come to the square
##   ED4  a candidate names themself on the HUD and says what they promise; the table tells who votes and how they lean
##   ED5  a stranger has no vote and cannot stand, and the buttons say why
##   ED6  one speech for the one behind: half an hour, votes move, and it is spent
##   ED7  one vote bought: the price leaves the one purse; told of, the watch asks for more than before
##   ED9p planted: after a quick save, the count seats nobody, and ED10's reading of the council catches it
##   ED8  quick save, another vote bought and that count held, quick load: the speech and the first vote are kept, the rest undone
##   ED9  the count by the clerk's "wait": a winner, the votes, what the player's word and money did to it
##   ED10 the winner sits on the realm's council in the town's chair, five as before, and is found there on the hall's card
##   ED11 the promise is kept in town: goods cheaper at the stalls, or a watch's shift better paid; or, where the council has it in
##        force already, the town's keepers ask less (both ways and their planted faults: test_town_election_session ES6)
##   ED12 once per election: the table only tells what came of it, by evening all is packed up, everyone back to their day
##   ED13 loaded back before the count, sworn to the realm at its hall: he stands himself and votes; a bought vote is told of, and
##        the watch wants him
##   ED14 a town that likes him chooses him: the chair is his, and an Elder's rank
## Run: godot --headless --path game --script res://tests/townlife/test_town_election_day.gd

const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var el: TownElection = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


# ------------------------------------------------------------------ the player's hands

func _open(b: Dictionary) -> String:
	for _i in 6:
		await D.go_to(b)
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return pr
		await D.click("leave")
		await D.frames(30)            # somebody stands in the way: a moment later
	return ""


## Walks up to the table or a candidate from the front, and opens its card. Returns the prompt.
func _meet(id: String) -> String:
	for m: Dictionary in el.meets(tl, v):
		if String(m["id"]) == id:
			for i in 6:
				var yaw := float(m["yaw"]) + 0.35 * i * (1 if i % 2 == 0 else -1)
				await D.run_to(m["pos"] + Vector3(sin(yaw), 0.0, cos(yaw)) * 1.5, m["pos"])
				var pr: String = D.prompt()
				await D.press(&"interact")
				await D.frames(2)
				if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == "election:" + id:
					return pr
				await D.click("leave")
				await D.frames(30)
	return ""


func _inn() -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == "inn":
			return b
	return {}


func _night() -> void:
	await D.to_dusk()
	var inn := _inn()
	await _open(inn)
	await D.click("beds")
	for id: String in D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(id):
			break
	await D.click("back")
	await D.click("leave")
	await D.frames(4)


## The wait key and "an hour", until the clock shows `hour`.
func _wait_until(hour: float) -> void:
	for _i in 14:
		if TownLife.hour_of(v) >= hour:
			return
		await D.press(&"rest_wait")
		var rq := ValleyRest.of(v)
		if rq.card_open():
			rq._card.choice_selected.emit("wait_hour")
		await D.frames(8)


# ------------------------------------------------------------------ what is read

func _c() -> Dictionary:
	return el.campaign(tl, v, TownElection.next_day(TownLife.today(v)))


func _sim() -> ElectionCampaignSim:
	return v.session.election_sim


func _purse() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _body() -> String:
	return String(tl.last_card.get("body", ""))


func _row(id: String) -> Dictionary:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return c
	return {}


func _votes() -> Dictionary:
	return _sim().count(_c())["votes"]


func _bounty() -> int:
	return ValleyLaw.of(v.session).bounty(v.local_slot)


func _ledger() -> FactionLedger:
	return (v.session.progression as ProgressionWorld).faction_ledger


func _councillors() -> Array:
	return ((_ledger().factions[ValleyCouncil.of(v.session).town_faction()] as Dictionary)["councillors"] as Array).map(func(x: Dictionary) -> String: return String(x["name"]))


## Does the one the count named sit in the town's chair?
func _seated(c: Dictionary) -> bool:
	var w: Dictionary = c["candidates"][String(c["winner_id"])]
	var ch := _ledger().town_chair(int(v.session.active_settlement_id))
	if int(w["slot"]) >= 0:
		return int(ch.get("slot", -1)) == int(w["slot"]) and int(tl.rank_of(v)) >= 4
	return String(ch.get("name", "")) == String(w["name"]) and String(w["name"]) in _councillors() and _councillors().size() == 5


func _refind() -> void:
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	el = tl.handlers["election"] as TownElection


func _run() -> void:
	D = TD.new(self, "town_election_day")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("ED0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		_refind()
		v.session.surfaces.credit_coin(v.local_slot, 600)   # scaffolding: a fortnight's beds and two votes
		await _fortnight()
	TownElection.planted_no_chair = false
	await D.finish()
	print("TOWN ELECTION DAY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _fortnight() -> void:
	var at := el.stands(tl, v)
	print("  day %d (of the week %d), %.1f h; the next election day is %d; the hustings at %s" % [TownLife.today(v), TownLife.today(v) % 7, TownLife.hour_of(v), TownElection.next_day(TownLife.today(v)), str(at)])
	if TownElection.next_day(TownLife.today(v)) <= TownLife.today(v) + 1:   # begun on the eve or the day itself: the next one is lived through
		await _night()
		await _night()
	if at.size() == 3:
		await D.run_to(at[0]["pos"] + Vector3(sin(at[0]["yaw"]), 0, cos(at[0]["yaw"])) * 1.5, at[0]["pos"])
	var pr0: String = D.prompt()
	await _open(_inn())
	var ord := _body()
	await D.click("leave")
	_gate("ED1", at.size() == 3 and el.meets(tl, v).is_empty() and el.look.is_empty() and not pr0.contains(TownElection.word("clerk_name")) and not ord.contains(TownElection._clock("count")),
		"an ordinary day: no hustings, no prompt, no word of it", pr0)
	# ---- to the eve
	var nights := 0
	while TownElection.next_day(TownLife.today(v)) != TownLife.today(v) + 1 and nights < 15:
		await _night()
		nights += 1
	await _open(_inn())
	var early := _body()
	var h0 := TownLife.hour_of(v)
	await D.click("leave")
	_gate("ED1p", h0 < 16.0 and not early.contains(TownElection._clock("count")), "planted: at %.1f h of the eve nobody speaks of it yet" % h0, early.left(80))
	await D.to_dusk()
	await _open(_inn())
	var eve := _body()
	await D.click("leave")
	var c := _c()
	var ks: Array = (c["candidates"] as Dictionary).keys()
	ks.sort()
	var names: Array = ks.map(func(k: String) -> String: return String(c["candidates"][k]["name"]))
	var board := str(v.session.quest_board.proclamations)
	_gate("ED2", names.size() == 2 and names.all(func(n: String) -> bool: return eve.contains(n) and board.contains(n)) and eve.contains("16:00"), "the evening before (%.1f h, after %d nights) the inn's card and the board name them" % [TownLife.hour_of(v), nights], eve.left(200))
	# ---- the day
	await _night()
	var dawn := el.meets(tl, v).size()
	var h1 := TownLife.hour_of(v)
	await _wait_until(9.0)
	await D.frames(20)
	var ms := el.meets(tl, v)
	var apart := ms.size() == 3
	for i in ms.size():
		for k in i:
			apart = apart and (ms[i]["pos"] as Vector3).distance_to(ms[k]["pos"]) >= 2.4
	var table: ResidentScheduleTable = v.ai_director.table
	var crowd := 0
	var mine := 0
	for p: Dictionary in table.people:
		var plan := table.at_person(p, posmod(ValleyOrientation.visible_minute(v), 1440))
		crowd += int(String(plan["source"]) == "posted" and String(plan["zone"]) == "market")
		mine += int(String(p["key"]) in ks and String(plan["activity"]) == "at_home")
	_gate("ED3", dawn == 0 and h1 < 8.0 and TownElection.next_day(TownLife.today(v)) == TownLife.today(v) and apart and el.look.size() == 3 and crowd == 7 and mine == 2,
		"at %.1f h nothing yet, at %.1f h a table and two candidates, and the seven who vote on the square" % [h1, TownLife.hour_of(v)], "%s, crowd %d" % [str(ms), crowd])
	if ms.size() != 3:
		return
	# ---- hearing them
	var heard := true
	for k: String in ks:
		var pr := await _meet(k)
		heard = heard and pr.contains(String(c["candidates"][k]["name"])) and _body().contains(String(TownElection._pledge(String(c["candidates"][k]["platform_id"]))["says"]))
		print("  '%s' -> %s | %s" % [pr, _body(), str(tl.last_card.get("facts", []))])
		await D.click("leave")
	var prc := await _meet(TownElection.CLERK)
	var stand_no := _row("election:stand:low_levy")
	await D.click("election:voters")
	var rows: Array = tl.last_card.get("facts", [])
	print("  '%s' -> %s" % [prc, str(rows)])
	_gate("ED4", heard and prc.contains("16:00") and rows.size() == 7 and rows.all(func(r: Dictionary) -> bool: return String(r["k"]) != "" and not String(r["v"]).contains("{")), "both are heard, the table shows the seven", prc)
	await D.click("election:back")
	await D.click("leave")
	# ---- a stranger's place
	var win0 := String(_sim().count(c)["winner_id"])
	var who := String(ks[0]) if String(ks[1]) == win0 else String(ks[1])
	await _meet(who)
	var vote_no := _row("election:vote")
	_gate("ED5", int(tl.rank_of(v)) == 0 and not bool(vote_no["enabled"]) and String(vote_no["hint"]) == TownElection.word("vote_no") and not bool(stand_no["enabled"]) and String(stand_no["hint"]).contains("Sworn"),
		"no vote and no candidacy for a stranger, and why", "%s / %s" % [vote_no["hint"], stand_no["hint"]])
	# ---- one speech for the one behind, to what moves the most
	var v0 := _votes()
	var t0 := ValleyOrientation.visible_minute(v)
	await D.click("election:speak:for")
	var best := ""
	var best_n := -1
	for r: Dictionary in (tl.last_card["choices"] as Array):
		if String(r["id"]).begins_with("election:plea:") and String(r["hint"]).to_int() > best_n:
			best = String(r["id"])
			best_n = String(r["hint"]).to_int()
	var spoke: bool = await D.click(best)
	var said := _body()
	var took := ValleyOrientation.visible_minute(v) - t0
	_gate("ED6", spoke and absi(took - 30) <= 2 and not (_sim().acts_of(_c(), 0)["speech"] as Dictionary).is_empty() and not bool(_row("election:speak:for")["enabled"]) and not bool(_row("election:speak:against")["enabled"])
		and int(_c()["candidates"][who]["momentum_bp"]) != 0, "one speech for %s: half an hour, and spent" % c["candidates"][who]["name"], "%s (%s) %s -> %s, %d min" % [said, best, v0, _votes(), took])
	# ---- one vote bought
	var m0 := _purse()
	var b0 := _bounty()
	await D.click("election:offer")
	var cheap := ""
	var price := 1 << 20
	for r: Dictionary in (tl.last_card["choices"] as Array):
		var pr2 := String(r["text"]).get_slice(", ", 1).to_int()
		if String(r["id"]).begins_with("election:buy:") and bool(r["enabled"]) and pr2 < price:
			cheap = String(r["id"])
			price = pr2
	var bought: bool = await D.click(cheap)
	var br: Array = _sim().acts_of(_c(), 0)["bribes"]
	var told := br.size() == 1 and bool(br[0]["seen"])
	_gate("ED7", bought and br.size() == 1 and _purse() == m0 - price and ((_bounty() > b0) == told) and _body().contains("watch has your name") == told, "a vote bought: the price is paid, %s" % ("it is told, and the watch knows" if told else "nobody tells"),
		"%s purse %d -> %d, bounty %d -> %d, %s" % [_body(), m0, _purse(), b0, _bounty(), _votes()])
	await D.click("leave")
	# ---- quick save, another, quick load
	await D.press(&"quick_save")
	await D.frames(30)
	var mid := RealmRng.canonical_json(_votes())
	var m1 := _purse()
	await _meet(who)
	await D.click("election:offer")
	var second := false
	for r: Dictionary in (tl.last_card["choices"] as Array):
		if String(r["id"]).begins_with("election:buy:") and bool(r["enabled"]):
			second = await D.click(String(r["id"]))
			break
	var two := (_sim().acts_of(_c(), 0)["bribes"] as Array).size()
	var spent := not bool(_row("election:offer").get("enabled", true))
	await D.click("leave")
	# ---- the count with the old fault, then back to the save
	TownElection.planted_no_chair = true
	await _meet(TownElection.CLERK)
	await D.click("election:wait")
	var pc := _c()
	_gate("ED9p", String(pc["state"]) == "closed" and not _seated(pc), "planted: counted, and nobody takes the chair: caught", str(_councillors()))
	await D.click("leave")
	TownElection.planted_no_chair = false
	await D.press(&"quick_load")
	await D.frames(90)
	_refind()
	el.refresh(tl, v)
	var a := _sim().acts_of(_c(), 0)
	_gate("ED8", String(_c()["state"]) == "open" and second and two == 2 and spent and (a["bribes"] as Array).size() == 1 and not (a["speech"] as Dictionary).is_empty() and _purse() == m1 and RealmRng.canonical_json(_votes()) == mid and el.meets(tl, v).size() == 3
		and (_c()["candidates"] as Dictionary).keys().all(func(k: String) -> bool: return k in ks), "quick save, a second vote and a count, quick load: as it was saved, before the count", "%d then %d bought, purse %d / %d, %s / %s" % [two, (a["bribes"] as Array).size(), m1, _purse(), mid, _votes()])
	# ---- the count as it is
	var council := ValleyCouncil.of(v.session)
	var fid := council.town_faction()
	var was := _councillors()
	var grain0 := v.session.surfaces.buy_price(&"grain") + v.session.surfaces.buy_price(&"cloth") + v.session.surfaces.buy_price(&"luxury")
	var pay0 := council.watch_pay(100, fid)
	var ran0: Dictionary = council.effects.duplicate(true)
	var laws0 := _ledger().get_enacted_policies(fid).size()
	var shop0 := tl.extra_price_bp(v, _inn())
	await _meet(TownElection.CLERK)
	var open_before := String(_c()["state"]) == "open"
	await D.click("election:wait")
	c = _c()
	var w := String(c["winner_id"])
	var sw := TownElection.swing(_sim(), c, 0)
	var told_how := _body().contains("Without you") if bool(sw["turned"]) else (_body().contains("You moved") if int(sw["moved"]) > 0 else _body().contains("changed no vote"))
	_gate("ED9", open_before and String(c["state"]) == "closed" and absf(TownLife.hour_of(v) - 16.0) < 0.2 and _body().contains(String(c["candidates"][w]["name"]) + " is chosen") and told_how,
		"at %.1f h the count names a winner and what the player did to it" % TownLife.hour_of(v), "%s | %s" % [_body(), sw])
	await D.click("leave")
	# ---- who sits
	_gate("ED10", _seated(c) and was.size() == 5 and _councillors() != was, "%s sits on the council of %s" % [c["candidates"][w]["name"], council.realm_name(fid)], "%s -> %s" % [was, _councillors()])
	# ---- what follows in town
	council.apply_effects()
	var grain1 := v.session.surfaces.buy_price(&"grain") + v.session.surfaces.buy_price(&"cloth") + v.session.surfaces.buy_price(&"luxury")
	var pay1 := council.watch_pay(100, fid)
	var levy := String(c["candidates"][w]["platform_id"]) == "low_levy"
	var kind := "lower_tariff" if levy else "fund_watch"
	var keepers := tl.extra_price_bp(v, _inn()) - shop0
	if ran0.has(kind):      # the council had passed it by itself before the day (the town's own matters come before it)
		_gate("ED11", not bool(c["kept"]) and keepers == int(TownElection.doc()["already_bp"]) and pay1 == pay0 and grain1 == grain0 and _ledger().get_enacted_policies(fid).size() == laws0,
			"the council had it in force: that is left alone, and the town's keepers ask less instead", "keepers %d bp, a shift of 100 pays %d -> %d, stalls %d -> %d" % [keepers, pay0, pay1, grain0, grain1])
	else:
		_gate("ED11", bool(c["kept"]) and keepers == 0 and ((grain1 < grain0 and pay1 == pay0) if levy else (pay1 > pay0 and grain1 == grain0)) and council.days_left(kind) == 14 and _ledger().get_enacted_policies(fid).size() == laws0,
			"the promise is kept: %s, until the next choosing, and no enactment of the council's" % ("goods are cheaper at the stalls" if levy else "a watch's shift pays more"), "stalls %d -> %d, a shift of 100 pays %d -> %d; in force %s" % [grain0, grain1, pay0, pay1, council.effect_lines(fid)])
	# ---- once
	var pr3 := await _meet(TownElection.CLERK)
	var only: PackedStringArray = D.card_ids()
	await D.click("leave")
	var inn_says := ""
	await _open(_inn())
	inn_says = _body()
	await D.click("leave")
	await D.to_dusk()
	await D.frames(8)
	_gate("ED12", only == PackedStringArray(["leave"]) and pr3.contains(String(c["candidates"][w]["name"])) and el.meets(tl, v).is_empty() and el.look.is_empty() and table_posted() == 0 and inn_says.contains("is chosen"),
		"the table only tells it, the inn too; at %.1f h all is packed up" % TownLife.hour_of(v), "%s; %s" % [pr3, only])
	await _night()
	_gate("ED12b", _seated(c) and _sim().campaigns.size() <= 3, "the next morning, the council read anew from the realm, the chair is still kept", str(_councillors()))
	# ---- the other way: he stands himself
	await D.press(&"quick_load")
	await D.frames(90)
	_refind()
	var prog: ProgressionWorld = v.session.progression
	for _i in 30:      # scaffolding: the good name of some weeks' service; the oath is sworn by the hall's own buttons
		prog.dispatch_deed(v.local_slot, fid, "Rescue", int(v.session.active_settlement_id), 1.0)
	var hall: ValleyFactionHall = ValleyLife.of(v).provider("factions") as ValleyFactionHall
	await D.run_to(hall.hall_pos(v), hall.hall_pos(v), 1.4)
	await D.press(&"interact")
	await D.frames(3)
	await D.click("rank")
	await D.click("rank")
	await D.click("leave")
	el.refresh(tl, v)
	await _meet(TownElection.CLERK)
	var stood: bool = await D.click("election:stand:low_levy")
	var voted: bool = await D.click("election:vote")
	print("  sworn: rank %d; stood %s, voted %s, %s" % [tl.rank_of(v), stood, voted, _votes()])
	# ---- a vote asked of somebody who tells
	c = _c()
	var teller := 0
	for e: Dictionary in (c["electors"] as Dictionary).values():
		if TownElection.tells(int(v.session.world_seed), 0, int(c["town_day"]), e) and int(e["id"]) != int(_sim().acts_of(c, 0)["bribes"][0]["elector_id"]):
			teller = int(e["id"])
	var bo0 := _bounty()
	await D.click("election:offer")
	var asked: bool = await D.click("election:buy:%d" % teller)
	_gate("ED13", stood and voted and int(_votes().get("slot_0", 0)) >= 1 and teller != 0 and asked and _bounty() > bo0 and _body().contains("watch has your name") and int(c["candidates"]["slot_0"]["scandal_bp"]) > 0,
		"sworn at the hall he stands and votes; the honest one he asks holds the coin up: he is shamed, the watch wants him", "%s bounty %d -> %d, %s" % [_body(), bo0, _bounty(), _votes()])
	# scaffolding: a town that has known him for years (five of the seven), so that he wins it
	var n := 0
	for e: Dictionary in (c["electors"] as Dictionary).values():
		if n < 5 and int(e["id"]) != teller:
			(e["opinions"] as Dictionary)["slot_0"] = 2000
			n += 1
	await D.click("election:wait")
	c = _c()
	_gate("ED14", String(c["winner_id"]) == "slot_0" and _seated(c) and _body().contains("You are chosen") and _body().contains("Without you it was") and _councillors().size() == 4, "chosen, he holds the town's chair and an Elder's rank",
		"%s rank %d, chair %s" % [_body(), tl.rank_of(v), _ledger().town_chair(int(v.session.active_settlement_id))])


func table_posted() -> int:
	return (v.ai_director.table as ResidentScheduleTable).posted.size()
