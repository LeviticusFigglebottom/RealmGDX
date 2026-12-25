extends SceneTree
## Cloud W, row 10 of the slice plan (docs/cloud/w/reach/own_trade.md): anybody comes to run a business. New Journey ->
## "The Open World" by clicks (seed 11), a newcomer with a newcomer's purse; E by real input, card rows clicked, F5 / F9.
##   OT1  a stranger is not let the shop; who has done a little trade with the keeper is, for coin he has
##   OT2  the shop is his: rent named on its page, the purse pays the sum down once
##   OT3  goods from the pack go on the shelves: moved, not copied, in the one ledger
##   OT4  quick save and quick load keep the shop, the storeroom, the purse and the pack
##   OT5  two weeks on: takings inside what the town spends, his grain sold at the stalls' price, all of it in the till
##   OT6  the till is fetched by hand, once
##   OT7  he gives the shop back: what was his on the shelves is in the pack again
##   OT8  with savings (coin GIVEN by the test) he rents a frontage: a stall stands on clear ground and its door answers E
##   OT9  after some weeks he sells up, for less than he paid, and the stall is gone
##   OT10 a shop nobody looks at is let to somebody else, and he is told
## Days between visits are passed by ValleyOrientation.pass_minutes (the living clock), not by keys.
## Planted by W_OWN_PLANT=1 (a town without a bound, a till no neglect empties): OT5 and OT10 must fail. Planted inside
## the run: OT3 asks its own count of a pack with one measure too many.
##   godot --headless --path game --script res://tests/w_travel/test_w_own_trade_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const DAY := 1440

var p: QP
var tl: TownLife
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _rec() -> Dictionary:
	return TownOwn.normalize(TownLifeLog.of(p.v.session).part(p.v.local_slot, "own"))


func _shop() -> Dictionary:
	for b: Dictionary in tl.businesses(p.v):
		if String(b["sid"]) == TownLife.VALLEY_SID and String(b["kind"]) == "general_shop":
			return b
	return {}


func _row(id: String) -> Dictionary:
	for ch: Dictionary in p.read_card().get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


func _ids() -> Array:
	return (p.read_card().get("choices", []) as Array).map(func(c: Dictionary) -> String: return ("" if bool(c.on) else "(off)") + String(c.id))


## Clicks exactly the row `id`.
func _click(id: String) -> bool:
	var ok := p._press_on(p.card(), id) if p.card_open() else false
	await p.frames(4)
	return ok


## Runs to a business's door and presses E.
func _visit(b: Dictionary) -> bool:
	await p.close_all()
	var at: Vector3 = b["pos"]
	for off: Vector3 in [Vector3(0, 0, 1.4), Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, -1.4)]:
		await p.run_to(at + off)
		LJ.face(p.v, at)
		await p.frames(2)
		if String(p.v.interact_target().get("id", "")) == "town:" + String(b["bid"]):
			await p.press(&"interact")
			await p.frames(4)
			return p.card_open()
	return false


func _pass_days(n: int) -> void:
	await p.close_all()
	for _i in n:
		ValleyOrientation.pass_minutes(p.v, DAY)
		await p.frames(20)
	await p.close_all()


## To ten in the morning.
func _morning() -> void:
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, posmod(10 * 60 - posmod(ValleyOrientation.visible_minute(p.v), DAY), DAY))
	await p.frames(60)


## Waits by the hour for the shop to be open: a journey may begin on a day of rest or in a town's trouble, when it is shut.
func _till_open(shop: Dictionary) -> void:
	for _i in 24 * 8:
		if tl.is_open_now(p.v, shop):
			break
		ValleyOrientation.pass_minutes(p.v, 60)
		await p.frames(4)
	print("  the shop is open: %s, hour %.1f, %s" % [tl.is_open_now(p.v, shop), tl.hour_of(p.v), str(TownModel.hours_of(shop, tl.crises_at(p.v, "valley"), tl.rhythm_at(p.v, "valley")))])


func _grain() -> int:
	return p.v.session.surfaces.goods_of(p.v.local_slot, &"grain")


func _stored(bid: String) -> int:
	return int(TownOwnTrade.store_view(p.v, p.v.local_slot, bid).get("grain", 0))


## Every measure of grain the ledger knows, pack and shelves.
func _all_grain(bid: String) -> int:
	return p.v.session.m9_world.item_ledger.goods_count(p.v.local_slot, "grain") + _stored(bid)


func _run() -> void:
	var plant := OS.get_environment("W_OWN_PLANT") == "1"
	if plant:
		TownOwn.cfg("trade")["town_cap"] = [9000, 9000, 9000, 9000]
		TownOwn.cfg("week")["takings_cap"] = [9000, 9000, 9000, 9000]
		TownOwn.cfg("week")["turns_per_week"] = 12.0
		TownOwn.cfg("neglect")["lost_after"] = 9000
	p = QP.new(self, "own_trade")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		_ok("OT0", false, "The Open World begins", str(b))
		quit(1)
		return
	await p.frames(30)
	var s := p.v.session
	var slot := p.v.local_slot
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	await _morning()
	var shop := _shop()
	var bid := String(shop["bid"])
	await _till_open(shop)
	print("  the purse on the first morning: %d; the town's troubles: %s" % [p.purse(), str(tl.crises_at(p.v, "valley"))])
	var opened := await _visit(shop)
	var stranger := _row("own:lease:" + bid).is_empty()
	var why := TownOwn.willing(int(s.world_seed), shop, tl.state_of(p.v, shop), tl.crises_at(p.v, "valley"))
	_ok("OT1", opened and (stranger or why != ""), "a stranger is not let the shop (%s)" % ("the keeper wants to sell anyway: " + why if why != "" else "no word of it"), str(_ids()))
	await _click("act:haggle")
	await _click("act:odd_job")
	await _click("buy")
	await _click("buy:grain_sack")
	await _click("buy:grain_sack")
	for _i in 8:
		if int(tl.state_of(p.v, shop).get("friend", 0)) >= int(TownOwn.cfg("lease")["friend"]):
			break
		await _click("buy:trail_bread")
	await _click("back")
	var lease := _row("own:lease:" + bid)
	_ok("OT1", bool(lease.get("on", false)), "after a morning's trade the keeper lets it, for coin he has", "purse %d; %s" % [p.purse(), str(lease)])
	var purse0 := p.purse()
	await _click("own:lease:" + bid)
	var e := TownOwn.entry(_rec(), bid)
	var paid := int(e.get("paid", 0))
	_ok("OT2", not e.is_empty() and int(e["rent"]) > 0 and paid > 0 and p.purse() == purse0 - paid and not _row("own:store:" + bid).is_empty(),
		"the shop is his on lease, its page open", "%d down, %d a week; purse %d -> %d; %s" % [paid, int(e.get("rent", 0)), purse0, p.purse(), str(_ids())])
	var had := _grain()
	var all0 := _all_grain(bid)
	await _click("own:store:" + bid)
	print("  storeroom: %s" % str(p.read_card()))
	await _click("own:put:grain:" + bid)
	_ok("OT3", had > 0 and _grain() == 0 and _stored(bid) == had and _all_grain(bid) == all0, "the grain in his pack lies on the shelves, the same grain",
		"%d carried, now %d carried and %d stored" % [had, _grain(), _stored(bid)])
	s.m9_world.item_ledger.add_goods(slot, "grain", 1)
	_ok("OT3", _all_grain(bid) != all0, "planted: a measure too many is seen by the same count")
	s.m9_world.item_ledger.take_goods(slot, "grain", 1)
	await p.close_all()
	var before := {"own": JSON.stringify(_rec(), "", true), "stored": _stored(bid), "purse": p.purse(), "grain": _grain()}
	await p.press(&"quick_save")
	await p.frames(10)
	(_rec()["owned"] as Dictionary).erase(bid)                     # what the load must bring back
	p.v.session.surfaces.credit_coin(slot, 7)
	await p.press(&"quick_load")
	await p.frames(60)
	s = p.v.session
	tl = ValleyLife.of(p.v).provider("townlife") as TownLife
	var after := {"own": JSON.stringify(_rec(), "", true), "stored": _stored(bid), "purse": p.purse(), "grain": _grain()}
	_ok("OT4", before == after and had == _stored(bid), "a quick save and load keep the shop, the shelves and the purse", "" if before == after else "%s\n   %s" % [str(before), str(after)])
	await _pass_days(14)
	shop = _shop()
	await _visit(shop)
	await _click("own:manage:" + bid)
	e = TownOwn.entry(_rec(), bid)
	var led: Array = e.get("ledger", [])
	var town_cap := 240
	var most := 0
	var goods := 0
	var nets := 0
	for w: Dictionary in led:
		most = maxi(most, int(w["takings"]) + int(w["goods"]))
		goods += int(w["goods"])
		nets += int(w["net"]) - int(w["robbed"])
	var till := int(e.get("till", 0))
	_ok("OT5", led.size() >= 2 and most > 0 and most <= town_cap and goods > 0 and _stored(bid) == 0 and till == nets,
		"two weeks of trade: the town's coin and his grain's price lie in the till", "most in a week %d of %d, grain brought %d, till %d (the weeks' nets %d); %s" % [most, town_cap, goods, till, nets, String(p.read_card().get("body", ""))])
	var purse1 := p.purse()
	await _click("own:collect:" + bid)
	var again := await _click("own:collect:" + bid)
	_ok("OT6", till > 0 and p.purse() == purse1 + till and not again, "the till is fetched, once", "%d -> %d" % [purse1, p.purse()])
	s.surfaces.credit_goods(slot, &"grain", 3)      # three measures carried in, to have something on the shelves
	s.purse.reconcile(slot)
	await _click("own:store:" + bid)
	await _click("own:put:grain:" + bid)
	var laid := _stored(bid)
	await _click("own:manage:" + bid)
	await _click("own:leave:" + bid)
	await _click("own:leave_yes:" + bid)
	_ok("OT7", laid == 3 and not TownOwn.owns(_rec(), bid) and _grain() == 3 and _row("own:manage:" + bid).is_empty(), "he gives the shop back and carries his grain away",
		"laid %d, carries %d; %s" % [laid, _grain(), String(p.read_card().get("body", ""))])
	# ---- savings, and a stall of his own
	s.surfaces.credit_coin(slot, 1200)
	s.purse.reconcile(slot)
	await _visit(shop)
	await _click("own:found:valley")
	var opens: Array = _ids().filter(func(x: String) -> bool: return x.begins_with("own:open:"))
	var purse2 := p.purse()
	if not opens.is_empty():
		await _click(String(opens[0]))
	var fbid := "valley:own:" + (String(opens[0]).split(":")[3] if not opens.is_empty() else "")
	e = TownOwn.entry(_rec(), fbid)
	var gp := ValleyGroundedProps.of(p.v)
	await p.close_all()
	var fb := tl.business(p.v, fbid)
	var met := await _visit(fb) if not fb.is_empty() else false
	_ok("OT8", not e.is_empty() and p.purse() == purse2 - int(e.get("paid", 0)) and gp.get_node_or_null("OwnStallBody") != null and met and not _row("own:manage:" + fbid).is_empty(),
		"a stall of his own stands in the town and answers E", "%s at %s for %d; %s" % [String(e.get("name", "")), str(e.get("pos", [])), int(e.get("paid", 0)), str(_ids())])
	await _click("own:manage:" + fbid)
	await _click("own:leave:" + fbid)
	var early := _row("own:leave_yes:" + fbid).is_empty()
	for _w in 5:                                     # he looks in every week, and empties the till
		await _pass_days(7)
		await _visit(fb)
		await _click("own:manage:" + fbid)
		await _click("own:collect:" + fbid)
	await _click("own:leave:" + fbid)
	var purse3 := p.purse()
	var sold := await _click("own:leave_yes:" + fbid)
	var got := p.purse() - purse3
	_ok("OT9", early and sold and got > 0 and got < int(e.get("paid", 0)) and not TownOwn.owns(_rec(), fbid) and gp.get_node_or_null("OwnStallBody") == null,
		"after some weeks he sells up for less than he paid; not in the first week", "%d of %d" % [got, int(e.get("paid", 0))])
	# ---- and one he forgets
	await _visit(shop)
	await _click("own:lease:" + bid)
	var leased := TownOwn.owns(_rec(), bid)
	for _w in 13:
		await _pass_days(7)
	await _visit(shop)
	var told := String(p.read_card().get("body", ""))
	_ok("OT10", leased and not TownOwn.owns(_rec(), bid) and told.contains("let to somebody else"), "a shop nobody looks at is let to somebody else, and he is told", told)
	print("W_OWN_TRADE: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
