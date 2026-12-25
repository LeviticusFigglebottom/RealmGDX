extends SceneTree
## QA 2026-12-23 (docs/cloud/INBOX_W.md): grain bought at 3 without end or change of price, the tithe granary burnt, the
## same grain sold at 36: +1087 copper in 22 minutes after the fine. Played as QA played it (qa_play_common): New Journey ->
## "A Merchant's Life" by clicks (seed 11), E by real input, card rows clicked.
##   GR1  the price of a measure rises as he buys; the card names it and what is left
##   GR2  the stall sells out for the day, and says so; the next day some is back, not all
##   GR3  measures bought one after the other are one line in the journal
##   GR4  the granary burnt, everything sold, the fine paid: less than an honest day (HONEST_DAY_CP)
##   GR6  the fire is in the stalls' price at once, though the clock was last moved to a minute between two hours
##   GR7  cloth and luxury, whose board stands high in any year, are not pressed by the hungry town's rule
##   GR8  the cell instead of the fine leaves him no more than the fine does (+203 against -97 before cloud X)
##   GR5  a town in want is not kept from buying: the relief of a famine has no day's bound
## Planted by W_GRAIN_PLANT=1 (the market as it was: no day's stock, grain's old steps): GR1, GR2 and GR4 must fail.
##   godot --headless --path game --script res://tests/w_travel/test_w_grain_run_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const HONEST_DAY_CP := 75     # as test_w_fix_luxury_live
const TRIES := 60             # what QA's merchant bought

var _served := "not jailed"
var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _sf() -> ValleySurfaces:
	return p.v.session.surfaces


func _grain() -> int:
	return _sf().goods_of(p.v.local_slot, &"grain")


func _row(id: String) -> Dictionary:
	for ch: Dictionary in p.read_card().get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


func _dp() -> ValleyDeedsPresenter:
	return p.v.deeds_presenter


func _stall_count() -> int:
	var r: Object = _dp()._residents()
	var places: Variant = r.get(&"places") if r != null else null
	return int((places as Object).call(&"anchor_count", "market", "stall_front")) if places != null else 0


func _visit_stall(i: int) -> Dictionary:
	var front := _dp().stall_front_at(i, 0.0)
	var r: Object = _dp()._residents()
	var places: Object = r.get(&"places") if r != null else null
	var counter := front
	if places != null and places.call(&"has_anchor", "market", "stall_vendor"):
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		counter = Vector3(vd.x, 0.0, vd.y)
	await p.run_to(front)
	LJ.face(p.v, counter)
	await p.frames(2)
	await p.press(&"interact")
	await p.frames(3)
	return p.read_card()


## At the first stall that is kept (a keeper may be about the square), its card open.
func _at_stall() -> bool:
	for i in _stall_count():
		await p.close_all()
		await _visit_stall(i)
		if not _row("steal").is_empty():
			return true
	return false


## Presses the row `id` until it is gone, disabled, or `most` times; the presses that moved grain.
func _press_row(id: String, most: int) -> int:
	var done := 0
	for i in most:
		if not p.card_open():
			await p.press(&"interact")
			await p.frames(4)
		var r := _row(id)
		for pay: String in ["pay", "arrest:pay"]:                # the watch has come for him: he pays, and trades on
			if r.is_empty() and bool(_row(pay).get("on", false)):
				await p.click_choice([pay])
				await _at_stall()
				r = _row(id)
		if r.is_empty() and bool(_row("arrest:jail").get("on", false)):      # he cannot pay: he sits it out, and trades then
			await _serve()
			r = _row(id)
		if r.is_empty() or not bool(r.get("on", false)):
			break
		var g0 := _grain()
		await p.click_choice([id])
		await p.frames(2)
		if _grain() == g0:
			break
		done += 1
	return done


## He goes quietly, sits the sentence out in the cell and stands at a kept stall again, by day.
func _serve() -> void:
	await p.click_choice(["arrest:jail"])
	await p.frames(6)
	var law := ValleyLaw.of(p.v.session)
	var hours := int(law.sentence(p.v.local_slot).get("hours", 0))
	await p.close_all()
	await p.run_to(ValleyLawLife.of(p.v).places(p.v).cell)
	await p.press(&"interact")
	await p.frames(3)
	await p.click_choice(["wait_out"])
	await p.frames(10)
	await p.close_all()
	var now := posmod(ValleyOrientation.visible_minute(p.v), 1440)
	if now < 9 * 60 or now > 16 * 60:
		ValleyOrientation.pass_minutes(p.v, posmod(10 * 60 - now, 1440))
		await p.frames(90)
	_served = "%d h in the cell, out %s" % [hours, not law.serving(p.v.local_slot)]
	await _at_stall()


func _bought_lines() -> int:
	var n := 0
	for je: Dictionary in _sf().player_state(p.v.local_slot).get("journal", []):
		n += int(String(je.title).begins_with("Bought ") and String(je.title).ends_with(" Grain"))
	return n


func _run() -> void:
	if OS.get_environment("W_GRAIN_PLANT") == "1":
		var m := ValleyLand.cfg("market")
		m["day_stock_goods"] = []
		(m["dearth_step_bp_by_good"] as Dictionary).erase("grain")
		(m["dearth_max_bp_by_good"] as Dictionary).erase("grain")
		m["short_at_bp"] = 1000000
	p = QP.new(self, "grain")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("GR0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var land := ValleyLand.of(p.v)
	var had := _grain()
	var purse0 := p.purse()
	_ok("GR0", await _at_stall(), "he stands at a stall with its card open")
	var lines0 := _bought_lines()
	var price0 := _sf().buy_price(&"grain")
	var hint0 := String(_row("buy_grain").get("hint", ""))
	var n1 := await _press_row("buy_grain", TRIES)
	var price1 := _sf().buy_price(&"grain")
	_ok("GR1", price1 > price0 and hint0.contains("%d copper" % price0) and hint0.contains("left"), "the price rises as he buys, and the card names it",
		"%d -> %d over %d measures; '%s'" % [price0, price1, n1, hint0])
	var out := _row("buy_grain")
	_ok("GR2", n1 > 5 and n1 < TRIES and not out.is_empty() and not bool(out.get("on", true)), "the stall sells out for the day and says so", "%d of %d; %s" % [n1, TRIES, str(out)])
	_ok("GR3", _bought_lines() == lines0 + 1, "%d measures are one line in the journal" % n1, str(_bought_lines() - lines0))
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, 1440 - 187)      # from evening to the next afternoon: the stalls are kept
	await p.frames(90)
	var left := land.day_stock_left("grain")
	_ok("GR2", left > 0 and left < n1, "the next day some of it is back, not all", "%d" % left)
	await _at_stall()
	var n2 := await _press_row("buy_grain", TRIES)
	var spent := purse0 - p.purse()
	await p.close_all()
	var before_fire := p.purse()
	await p.visit(["deeds:granary"], [["burn"]], "the granary")
	await p.frames(90)
	var law := ValleyLaw.of(p.v.session)
	_ok("GR6", _sf().buy_price(&"grain") > 20, "the fire is in the stalls' price at once", "%d" % _sf().buy_price(&"grain"))
	_ok("GR7", not land.in_want("cloth") and not land.in_want("luxury"), "only grain is wanted so: cloth and luxury, dear in any year, sell as before",
		"cloth %s, luxury %s" % [str(_sf().market.price_mult_bp.get(&"cloth")), str(_sf().market.price_mult_bp.get(&"luxury"))])
	_ok("GR5", land.in_want("grain") and land.day_stock_left("grain") == -1, "the granary burnt, the town is in want, and buying for it has no day's bound",
		"buy %d sell %d" % [_sf().buy_price(&"grain"), _sf().sell_price(&"grain")])
	var kept := await _at_stall()
	if not kept:          # the town is at its fire (ValleyDeeds.GRANARY_FIRE_MIN): the keepers come back when it is out
		await p.close_all()
		ValleyOrientation.pass_minutes(p.v, ValleyDeeds.GRANARY_FIRE_MIN + 10)
		await p.frames(90)
		kept = await _at_stall()
	for _d in 3:          # a feast, or the levy: nobody stands at the stalls this evening; a patient man comes again by day
		if kept:
			break
		await p.close_all()
		ValleyOrientation.pass_minutes(p.v, posmod(10 * 60 - posmod(ValleyOrientation.visible_minute(p.v), 1440), 1440))
		await p.frames(90)
		kept = await _at_stall()
		_served += "; he came again at %s, a stall kept: %s" % [p.clock(), kept]
	var n3 := await _press_row("sell:grain", _grain() - had)
	if n3 == 0 and law.wanted_here(p.v.local_slot):      # SP S26: a keeper who knows him wanted takes nothing of his: he answers first, then sells
		await p.close_all()
		p.v.session.deeds.arrest_choice(p.v.local_slot, "open")
		_served += "; the fine first: %s" % str(p.v.session.deeds.arrest_choice(p.v.local_slot, "pay")).left(160)
		await p.close_all()
		kept = await _at_stall()
		n3 = await _press_row("sell:grain", _grain() - had)
	if n3 == 0:       # why not: the stall, the card before him, the watch
		_served += "; no sale: stall %s, clock %s, card %s, closed '%s', goal %s" % [kept, p.clock(), str(p.read_card()).left(700), _sf().market_closed_reason, str(p.v.session.deeds.arrest_goal(p.v.local_slot)).left(160)]
	var owed := law.bounty(p.v.local_slot) if law != null else 0       # what the watch still asks
	var got := p.purse() - before_fire                                  # (less any fine he has paid by now)
	_ok("GR4", n3 > 5 and got - spent - owed < HONEST_DAY_CP, "burning the granary is no trade: less than an honest day",
		"bought %d for %d; sold %d, the purse %+d since the fire, %d owed yet: %+d. %s" % [n1 + n2, spent, n3, got, owed, got - spent - owed, _served])
	# What the cell leaves him, when he will not pay: no more than the fine (GR8).
	await p.close_all()
	for _i in 90:
		if bool(_row("arrest:jail").get("on", false)):
			break
		await p.idle(1.0)
	if bool(_row("arrest:jail").get("on", false)):
		await _serve()
		print("  the cell instead of the fine: %s, %+d copper on the whole affair, %d still asked" % [_served, p.purse() - purse0,
			law.bounty(p.v.local_slot)])
		_ok("GR8", p.purse() - purse0 <= got - spent - owed + 5, "going quietly into the cell leaves him no more than the fine does (cloud X, ValleyLaw.hold_back_bread)",
			"cell %+d, fine %+d" % [p.purse() - purse0, got - spent - owed])
	else:
		print("  the watch did not come in 90 s")
	print("W_GRAIN_RUN: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
