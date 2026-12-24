extends SceneTree
## Cloud CT part `own` (TownOwn): the pure rules of owning a business, headless, no world.
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_town_own.gd

const SEED := 424242
const SLOT := 0

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("PASS ", what)
	else:
		_fails += 1
		print("FAIL ", what)


func _kind() -> String:
	var ids := TownCatalog.kind_ids()
	return ids[0] if not ids.is_empty() else ""


func _biz(kind: String, wealth := 1) -> Dictionary:
	return {"bid": "t1:%s" % kind, "kind": kind, "sid": "t1", "index": 0, "name": "Test Business", "keeper": "Ada Keeper", "staff": [],
		"wealth": wealth, "culture": "", "family": "", "building_id": "b1", "pos": Vector3(1, 2, 3), "why": "", "town": "Testford"}


func _initialize() -> void:
	var kind := _kind()
	_ok(kind != "", "a kind of business is in the catalogue")
	_ok(not TownOwn.doc().is_empty(), "own.json loads")
	var biz := _biz(kind)

	# Buying debits the price and records ownership.
	var rec := TownOwn.blank_record()
	var price := TownOwn.sale_price(biz)
	_ok(price >= 200 and price <= 6000, "a business costs a few hundred to a few thousand (%d)" % price)
	_ok(TownOwn.sale_price(biz, ["siege"]) < price, "a business in a crisis sells cheaper")
	var purse := price + 50
	var r := TownOwn.buy(rec, SEED, SLOT, biz, purse, price, 70)
	purse -= int(r.get("paid", 0))
	_ok(bool(r["ok"]) and purse == 50, "buying debits the price (purse %d)" % purse)
	_ok(TownOwn.owns(rec, String(biz["bid"])), "buying records ownership")
	var e := TownOwn.entry(rec, String(biz["bid"]))
	_ok((e["staff"] as Array).size() == 1 and String((e["staff"][0] as Dictionary)["name"]) == "Ada Keeper", "the keeper stays on as manager")
	_ok(not bool(TownOwn.buy(rec, SEED, SLOT, biz, 99999, price, 70)["ok"]), "the same business cannot be bought twice")

	# Planted fault: buying without the coin is refused.
	var rec2 := TownOwn.blank_record()
	var r2 := TownOwn.buy(rec2, SEED, SLOT, biz, price - 1, price, 70)
	_ok(not bool(r2["ok"]) and int(r2["paid"]) == 0 and not TownOwn.owns(rec2, String(biz["bid"])), "planted fault: buying without the coin is refused")

	# Willing: a friend, a crisis, or seeded for sale.
	_ok(TownOwn.willing(SEED, biz, {"friend": 40}, []) == "friend", "a keeper who likes you would sell")
	_ok(TownOwn.willing(SEED, biz, {"friend": 0}, ["famine"]) == "crisis", "a keeper in hard times would sell")
	var n_sale := 0
	for i in 200:
		if TownOwn.for_sale(SEED, {"bid": "t%d:%s" % [i, kind]}):
			n_sale += 1
	_ok(n_sale > 5 and n_sale < 80, "some businesses are seeded for sale (%d of 200)" % n_sale)

	# Weekly takings: positive for a fair markup in a quiet town, lower under siege.
	e["rival"] = {}
	var quiet := {"seed": SEED, "slot": SLOT, "crises": [], "lord": false}
	var siege := {"seed": SEED, "slot": SLOT, "crises": ["siege"], "lord": false}
	var q_sum := 0
	var s_sum := 0
	var q_net := 0
	for w in range(10, 20):
		var wq := TownOwn.week_result(e, w, quiet)
		q_sum += int(wq["takings"])
		q_net += int(wq["net"])
		s_sum += int(TownOwn.week_result(e, w, siege)["takings"])
	_ok(q_sum > 0 and q_net > 0, "a fair markup in a quiet town takes coin (takings %d, net %d over 10 weeks)" % [q_sum, q_net])
	_ok(s_sum < q_sum, "a siege takes less (%d < %d)" % [s_sum, q_sum])
	var cap := int((TownOwn.cfg("week")["takings_cap"] as Array)[1])
	var rich := TownOwn.week_result(e.merged({"wealth": 1, "staff": [{"name": "a", "trait": "skilled", "wage": 0}, {"name": "b", "trait": "skilled", "wage": 0}, {"name": "c", "trait": "skilled", "wage": 0}]}, true), 11, quiet)
	_ok(int(rich["takings"]) <= cap, "takings are capped by the town's wealth (%d <= %d)" % [int(rich["takings"]), cap])

	# Taxes are taken; a lord pays none in their own town; more in war.
	var wr := TownOwn.week_result(e, 12, quiet)
	_ok(int(wr["tax"]) > 0, "the town's levy is taken (%d)" % int(wr["tax"]))
	_ok(wr["hard"] == [] and TownOwn.week_result(e, 12, siege)["hard"] == ["siege"], "a week keeps what kept custom away: nothing in quiet times")
	var days: Dictionary = {}
	var twice := 0
	var said_before := ""
	var thief := false
	var et2 := e.merged({"since": 700, "staff": [{"name": "Odd", "trait": "thief", "wage": 15}]}, true)
	for d in range(701, 742):
		var note := TownOwn.day_note(et2, d, quiet)
		twice += int(note == said_before)
		thief = thief or note.contains("Odd")
		said_before = note
		days[note] = true
	_ok(twice == 0 and days.size() >= 8 and thief, "the book says something else each day (%d lines in forty days), and a light-fingered hand shows" % days.size())
	var honest := TownOwn.day_note(et2.merged({"staff": [{"name": "Odd", "trait": "honest", "wage": 20}]}, true), 701, quiet) + TownOwn.running_line(et2, 700, quiet)
	_ok(not honest.contains("boots") and TownOwn.running_line(et2, 700, quiet) == "" and TownOwn.running_line(et2, 703, quiet).contains("day 4 of 7") , "nothing on the first day; on the fourth: %s" % TownOwn.running_line(et2, 703, quiet))
	var e_hard := e.merged({"ledger": [{"week": 12, "takings": 9, "wages": 2, "tax": 1, "theft": 0, "net": 6, "quit": "", "hard": ["fire", "war"]}, {"week": 13, "takings": 9, "wages": 2, "tax": 1, "theft": 0, "net": 6, "quit": ""}]}, true)
	var told := TownOwn.summary(e_hard, "Testford").split("\n")
	_ok(told[1].contains("the fire and the war") and not told[0].contains("Custom was thin"), "and the week's line says it; a week of an older save says nothing (%s)" % told[1])
	_ok(int(TownOwn.week_result(e, 12, quiet.merged({"lord": true}, true))["tax"]) == 0, "a lord pays no levy in their own town")
	var war := TownOwn.week_result(e, 12, {"seed": SEED, "slot": SLOT, "crises": ["war"], "lord": false})
	_ok(int(war["tax"]) * 10000 / maxi(1, int(war["takings"])) > int(wr["tax"]) * 10000 / maxi(1, int(wr["takings"])), "the levy is higher in war")

	# High markup loses custom to the rival.
	var er := e.duplicate(true)
	er["rival"] = {"name": "Other", "markup": "fair", "strength": 50, "gone": false, "gone_week": 0, "bought": false}
	var fair_bp := TownOwn.rival_share_bp(er)
	er["markup"] = "high"
	var high_bp := TownOwn.rival_share_bp(er)
	_ok(high_bp > fair_bp, "a high markup sends custom to the rival (%d > %d bp)" % [high_bp, fair_bp])
	var eh := er.duplicate(true)
	TownOwn.settle(eh, 14, quiet)
	_ok(String((eh["rival"] as Dictionary)["markup"]) == "low", "the rival undercuts a high markup")
	var hi_take := int(TownOwn.week_result(er, 13, quiet)["takings"])
	var er_none := er.duplicate(true)
	er_none["rival"] = {}
	_ok(hi_take < int(TownOwn.week_result(er_none, 13, quiet)["takings"]), "with a rival, a high markup takes less than without")
	var el := er.duplicate(true)
	el["markup"] = "low"
	el["week"] = 10
	TownOwn.settle(el, 22, quiet)
	_ok(int((el["rival"] as Dictionary)["strength"]) < 50, "undercutting back weakens the rival (%d)" % int((el["rival"] as Dictionary)["strength"]))
	var ef := er.duplicate(true)
	ef["markup"] = "fair"
	(ef["rival"] as Dictionary)["strength"] = 90
	ef["week"] = 10
	TownOwn.settle(ef, 30, quiet)
	_ok(absi(int((ef["rival"] as Dictionary)["strength"]) - 50) <= 3, "the rival pulls back to its mean (%d)" % int((ef["rival"] as Dictionary)["strength"]))

	# A dishonest hire sometimes steals; an honest one never.
	var et := e.duplicate(true)
	et["staff"] = [{"name": "Sly", "trait": "thief", "wage": 15}]
	var stole := 0
	for w in range(0, 30):
		if int(TownOwn.week_result(et, w, quiet)["theft"]) > 0:
			stole += 1
	_ok(stole > 0 and stole < 30, "a light-fingered hire steals some weeks (%d of 30)" % stole)
	var eo := e.duplicate(true)
	eo["staff"] = [{"name": "True", "trait": "honest", "wage": 20}]
	var honest_stole := 0
	for w in range(0, 30):
		honest_stole += int(TownOwn.week_result(eo, w, quiet)["theft"])
	_ok(honest_stole == 0, "an honest hire never steals")

	# Settle: the till fills, the ledger keeps the last four weeks.
	var es := e.duplicate(true)
	es["week"] = 10
	es["till"] = 0
	var done := TownOwn.settle(es, 16, quiet)
	_ok(done.size() == 6 and (es["ledger"] as Array).size() == 4 and int(es["week"]) == 16, "six weeks settled, four kept in the ledger")
	_ok(int(es["till"]) > 0, "the takings wait in the till (%d)" % int(es["till"]))
	TownOwn.settle(es, 16, quiet)
	_ok((es["ledger"] as Array).size() == 4 and int(es["week"]) == 16, "settling again in the same week changes nothing")

	# A long bad run offers a sale.
	var eb := e.duplicate(true)
	eb["staff"] = [{"name": "A", "trait": "skilled", "wage": 34}, {"name": "B", "trait": "skilled", "wage": 34}, {"name": "C", "trait": "skilled", "wage": 34}]
	eb["till"] = 2000
	eb["week"] = 10
	eb["offer"] = 0
	TownOwn.settle(eb, 16, siege)
	_ok(int(eb["bad_run"]) >= 4 and int(eb["offer"]) > 0, "a bad run of weeks brings a buyer (run %d, offer %d)" % [int(eb["bad_run"]), int(eb["offer"])])
	var rec3 := TownOwn.blank_record()
	(rec3["owned"] as Dictionary)[String(biz["bid"])] = eb
	var sale := TownOwn.accept_offer(rec3, String(biz["bid"]))
	_ok(bool(sale["ok"]) and int(sale["amount"]) > 0 and not TownOwn.owns(rec3, String(biz["bid"])), "selling to the buyer pays and ends ownership")
	var eu := e.duplicate(true)
	eu["staff"] = [{"name": "A", "trait": "honest", "wage": 400}]
	eu["till"] = 0
	eu["week"] = 10
	TownOwn.settle(eu, 11, quiet)
	_ok((eu["staff"] as Array).is_empty() and String(((eu["ledger"] as Array).back() as Dictionary)["quit"]) == "A", "unpaid wages: the hire quits")

	# Managing: markup, collect, hire, fire.
	var bid := String(biz["bid"])
	_ok(bool(TownOwn.set_markup(rec, bid, "high")["ok"]) and String(TownOwn.entry(rec, bid)["markup"]) == "high", "the owner sets the markup")
	TownOwn.entry(rec, bid)["till"] = 123
	var col := TownOwn.collect(rec, bid)
	_ok(bool(col["ok"]) and int(col["amount"]) == 123 and int(TownOwn.entry(rec, bid)["till"]) == 0, "collecting empties the till into the purse")
	var apps := TownOwn.applicants(SEED, SLOT, TownOwn.entry(rec, bid), 11)
	_ok(apps.size() >= 1, "applicants ask for work (%d)" % apps.size())
	_ok(bool(TownOwn.hire(rec, bid, apps[0])["ok"]) and (TownOwn.entry(rec, bid)["staff"] as Array).size() == 2, "hiring adds a hand")
	_ok(bool(TownOwn.fire(rec, bid, 1)["ok"]) and (TownOwn.entry(rec, bid)["staff"] as Array).size() == 1, "firing lets one go")
	TownOwn.entry(rec, bid)["rival"] = {"name": "Other", "markup": "fair", "strength": 50, "gone": false, "gone_week": 0, "bought": false}
	_ok(not bool(TownOwn.buyout(rec, bid, 10)["ok"]), "a buyout needs the coin")
	var bo := TownOwn.buyout(rec, bid, 99999)
	_ok(bool(bo["ok"]) and int(bo["paid"]) > 0 and TownOwn.rival_share_bp(TownOwn.entry(rec, bid)) == 0, "buying the rival out ends their share")
	TownOwn.entry(rec, bid)["rival"] = {"name": "Other", "markup": "fair", "strength": 50, "gone": false, "gone_week": 0, "bought": false}
	var sb := TownOwn.sabotage(rec, SEED, SLOT, bid, 11)
	_ok(bool(sb["ok"]), "sabotage is tried (won %s)" % str(sb.get("won")))
	_ok(not bool(TownOwn.sabotage(rec, SEED, SLOT, bid, 11)["ok"]), "sabotage is once a week")

	# Planted fault: managing a business you do not own is refused.
	var other := "t9:nothing"
	_ok(not bool(TownOwn.set_markup(rec, other, "low")["ok"]), "planted fault: setting prices at a business not owned is refused")
	_ok(not bool(TownOwn.collect(rec, other)["ok"]), "planted fault: collecting a till not owned is refused")
	_ok(not bool(TownOwn.hire(rec, other, apps[0])["ok"]) and not bool(TownOwn.fire(rec, other, 0)["ok"]), "planted fault: hiring or firing at a business not owned is refused")
	_ok(not bool(TownOwn.sabotage(rec, SEED, SLOT, other, 11)["ok"]) and not bool(TownOwn.accept_offer(rec, other)["ok"]), "planted fault: sabotage or sale of a business not owned is refused")

	# Founding.
	var town := {"sid": "t1", "name": "Testford", "tier": "town", "wealth": 1, "culture": "", "family": ""}
	var fk := TownOwn.found_kinds(town)
	_ok(not fk.is_empty(), "a kind can be founded in a town (%s)" % ", ".join(fk))
	var fb := TownOwn.founded_biz(town, fk[0], "b7", Vector3(4, 0, 5), 90)
	var cost := TownOwn.found_cost(fk[0], 1)
	var recf := TownOwn.blank_record()
	_ok(not bool(TownOwn.found(recf, SEED, SLOT, town, fb, cost - 1, cost, 70)["ok"]), "planted fault: founding without the coin is refused")
	var fr := TownOwn.found(recf, SEED, SLOT, town, fb, cost, cost, 70)
	_ok(bool(fr["ok"]) and int(fr["paid"]) == cost and bool(TownOwn.entry(recf, String(fb["bid"]))["founded"]), "founding a business records it (%d)" % cost)

	# The page says something of each day; planted: the page as it was, one sentence for the whole week.
	var said := {}
	var had_staff := false
	var de := TownOwn.entry(recf, String(fb["bid"])).duplicate(true)
	de["staff"] = [{"name": "Tib Marl", "trait": "lazy", "wage": 10}]
	for dd in range(71, 78):
		var dl := TownOwn.day_line(de, dd)
		said[dl] = true
		had_staff = had_staff or dl.contains("Tib Marl")
	_ok(TownOwn.day_line(de, 70) == "" and said.size() == 7 and not said.has(""), "seven days, seven different lines on the page (%d)" % said.size())
	_ok(had_staff or range(78, 90).any(func(x: int) -> bool: return TownOwn.day_line(de, x).contains("Tib Marl")), "and one of them is about who works there")
	_ok(TownOwn.summary(de, "Testford", "", 72) != TownOwn.summary(de, "Testford", "", 73) and TownOwn.summary(de, "Testford") == TownOwn.summary(de, "Testford"), "planted: without the day the page says the same twice")

	# Save round-trip of parts.own through TownLifeLog (through JSON, as a save file).
	var log := TownLifeLog.new()
	var p := log.part(SLOT, "own")
	for k: Variant in rec.keys():
		p[k] = rec[k]
	(p["owned"] as Dictionary).merge(recf["owned"] as Dictionary)
	var before := JSON.stringify(TownOwn.normalize(p.duplicate(true)), "", true)
	var text := JSON.stringify(log.to_dict(SLOT))
	var log2 := TownLifeLog.new()
	var res := log2.from_dict(SLOT, JSON.parse_string(text))
	_ok(bool(res["ok"]), "the save loads")
	var after := JSON.stringify(TownOwn.normalize(log2.part(SLOT, "own")), "", true)
	_ok(before == after, "parts.own round-trips through the save")
	if before != after:
		print(before, "\n---\n", after)
	_ok(TownOwn.owns(log2.part(SLOT, "own"), bid) and typeof(TownOwn.entry(log2.part(SLOT, "own"), bid)["till"]) == TYPE_INT, "ownership and whole numbers survive the save")

	print("test_town_own: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
