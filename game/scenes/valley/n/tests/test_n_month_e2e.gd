extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (INBOX_N 2026-12-22 evening: "a month of honest work that is worth living"; docs/cloud/n/reach/month.md). New
## Journey, Needs: full, 150 copper, thirty days: mornings at the mill race, afternoons at the face, in the wood or on the
## strip by turns, the sale, a meal, a bed. What is earned goes up a ladder of wishes: the mare, a plot, a house built
## stage by stage, a bed of one's own, a hearth and a chest, a shop, the horse's gear. The hero is placed by code (the
## walked week is test_n_mixed_week_e2e); the cards' own choices do everything.
##   MO01 FED       thirty days, no need at its worst
##   MO02 HOME      before the month is out he sleeps in his own bed, in a house he built
##   MO03 STEPS     never more than STEP_MAX_DAYS days without a wish come true while the ladder lasts
##   MO04 BOUNDED   the last ten days' work earns no more than the first ten's by a quarter (with two paid hands by half, their wages taken off), and at least MONTH_KEEP of it
##   MO05 SHOP      a shop of his own opened and paid something into its till
##   MO06 ORDERS    he keeps at least three promises to neighbours who asked for something by name
##   MO08 SHARE     from the stall on he puts coin on the cart that goes round the hamlets, and some of it comes home
##   MO09 MORNING   "on day 30, does he still have a reason to get up?": on at least MORNINGS_MIN of the last ten days
##                  somebody or something waits for him (a neighbour's order open, his cart, a wage due, news of his hands),
##                  besides the day's work
##   MO10 PINES     once a hand carries his strip he has the pines above Halungard as well (ValleyUpland; the road's four hours are
##                  passed and paid for in his own day, the walk there is test_n_upland_e2e): with everything running, wages taken
##                  off, the last ten days bring no more than twice an honest day (TWICE_HONEST); N_PINES=0: without them
##   WK06 ERRORS    0 script errors
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_month_e2e.gd (N_DAYS=30)

const STEP_MAX_DAYS := 7
const MONTH_KEEP := 0.4
const MORNINGS_MIN := 7
const TWICE_HONEST := 332    # a day: test_n_mixed_week_e2e's 166
const HANDS_TOP := 1.5       # with a hand on the land and one at the stall, each paid: half again his own work, not more
const LADDER_FURNISH: Array[String] = ["bed", "hearth", "chest", "shelves", "workbench"]

var steps: Array = []          # [day, what, copper]
var day_no := 0
var hs: ValleyHomestead = null


## The evening's round: his own counter first, then the neighbour's order, then the stalls (what a promise still needs is
## kept back). The sum counts the order's pay.
func sell_all() -> int:
	var sl := v.local_slot
	var c0 := purse()
	if hs != null and hs.phase(sl) == "home" and not hs.business(sl).is_empty():
		_hs("stock")
		if _hs("collect"):
			shop_cp += purse() - c0
	var held := {}
	await _buy_the_rest()
	if await open("buyer"):
		if offered("order:take"):
			var wish: Dictionary = land.slot_state(sl).get("order", {})
			var can: bool = String(wish["good"]) in ["meat_fish", "stone", "grain", "luxury"]
			print("      day %d: asked for %d %s (%s)" % [day_no, int(wish["qty"]), String(wish["good"]), "promised" if can else "turned down"])
			await pick("order:take" if can else "order:pass")
		if offered("order:give"):
			var c1 := purse()
			if bool((await pick("order:give")).get("ok", false)):
				orders_kept += 1
				print("      day %d: an order kept (%d)" % [day_no, purse() - c1])
		await leave()
		var o: Dictionary = land.slot_state(sl).get("order", {})
		if not o.is_empty() and int(o["taken"]) == 1:
			held = o
	if not held.is_empty() and land._goods(sl, StringName(String(held["good"]))) > 0:
		for g: String in goods().keys():
			if g != String(held["good"]) and await open("buyer"):
				await pick("sell:" + g)
				await leave()
	else:
		await super.sell_all()
	if not held.is_empty():
		print("      day %d: %s of %d %s for the promise" % [day_no, land._order_have(sl, held), int(held["qty"]), String(held["good"])])
	return purse() - c0


var orders_kept := 0
var bought_for := 0


## A promise of grain that falls due tonight and has not grown in time (another crop stood on the strip): he buys what is
## missing at a stall, as anybody with coin in his purse would. It costs him more than the neighbour pays for as much.
func _buy_the_rest() -> void:
	var sl := v.local_slot
	var o: Dictionary = land.slot_state(sl).get("order", {})
	if int(o.get("taken", 0)) != 1 or String(o["good"]) != "grain" or int(o["until"]) > land._day():
		return
	var c0 := purse()
	v.deeds_presenter.open_stall(int(v.session.deeds.store.person_by_key(&"wendel_marsh")))
	await _frames(3)
	for _i in 12:
		if land._order_have(sl, o) >= int(o["qty"]) or purse() < 60 or not LJ.press_card(v, "buy_grain"):
			break
		await _frames(3)
	LJ.press_card(v, "leave")
	await _frames(3)
	bought_for += 1
	print("      day %d: grain bought for the promise, %d copper; %d of %d" % [day_no, c0 - purse(), land._order_have(sl, o), int(o["qty"])])


## The strip bears what is wanted: grain while a neighbour waits for grain, else what the season offers first.
func day_farm(d: int) -> void:
	var o: Dictionary = land.slot_state(v.local_slot).get("order", {})
	if not land.rented(v.local_slot):      # leased before it is asked what it shall bear
		await trade("field", "rent")
	if String(o.get("good", "")) == "grain" and await open("field"):
		if offered("till"):
			await work("field", "till", 25.0)
		if offered("sow:turnip"):
			await work("field", "sow:turnip", 1.0)
		await leave()
	_alone = false                         # no shift at the forge: after the strip he goes to the face or into the wood (_run)
	await super.day_farm(d)


func _step(what: String, cp: int) -> void:
	steps.append([day_no, what, cp])
	print("      day %d: %s (%d)" % [day_no, what, cp])


func _have(rows: Array, id: String) -> bool:
	return rows.any(func(c: Dictionary) -> bool: return String(c["id"]) == id and bool(c.get("enabled", true)))


## One choice at the plot's table or the door, when it is offered; true when it went through.
func _hs(id: String, door := false) -> bool:
	var sl := v.local_slot
	if not _have(hs.door_choices(sl) if door else hs.table_choices(sl), id):
		return false
	return bool(hs.choose(sl, id).get("ok", false))


func _wishes() -> void:
	var sl := v.local_slot
	var keep := 45
	var mo := ValleyMounts.of(v)
	var c0 := purse()
	if not mo.owns_horse(sl):
		if purse() >= ValleyMounts.price_cp("bramble") + keep and bool(mo.choose(sl, "buy").get("ok", false)):
			_step("the mare", c0 - purse())
		return
	if hs.phase(sl) == "home" and not hs.business(sl).is_empty():
		await _hands()
	match hs.phase(sl):
		"sale":
			if purse() >= ValleyHomestead.plot_price() + keep and _hs("buy_plot"):
				_step("a plot of land", c0 - purse())
		"plans":
			if purse() >= 80 + keep and _hs("plan:plot_shopfront"):
				_step("the plans of a shopfront", c0 - purse())
		"building":
			for g: String in ["stone", "timber", "iron"]:
				_hs("carry:" + g)
				if purse() > keep:
					_hs("buy:" + g)
			if purse() > keep and _hs("hire"):
				_step("the builders for stage %d" % (hs.stage(sl) + 1), c0 - purse())
		"home":
			for f: String in LADDER_FURNISH:
				for row: Dictionary in hs.door_choices(sl):
					if String(row["id"]) == "furnish:" + f and bool(row.get("enabled", true)) and purse() > keep + 40:
						var c1 := purse()
						if _hs("furnish:" + f, true):
							_step("a %s" % f, c1 - purse())
							return
			if hs.business(sl).is_empty():
				if _hs("open_shop:farmstall", true):
					_step("a produce stall of his own", 0)


var share_out := 0
var share_in := 0
var waits: Array = []          # [day, what waits for him this morning]
var heard_hands := 0
var heard_pines := 0
var wages := 0
var late_wages := 0
var shed_goods := 0
var brought: Dictionary = {}       # hand -> measures by the wage days
var hired: Array[String] = []


## The evening's round of the hands: the shed emptied, the wages paid when they fall due (N_HANDS=0: he hires nobody).
func _hands() -> void:
	if OS.get_environment("N_HANDS") == "0":
		return
	var sl := v.local_slot
	var hd := land.hands
	for b: Dictionary in hd.rec_of(sl)["list"]:
		if int(b["since"]) >= 7:
			brought[String(b["key"])] = int(brought.get(String(b["key"]), 0)) + int(b["brought"])
	var r := hd.choose(sl, "shed")
	if bool(r.get("ok", false)):
		shed_goods += int(r["qty"])
	for h: Dictionary in (hd.rec_of(sl)["list"] as Array).duplicate():
		if int(h["since"]) >= 7:
			var paid := int(hd.choose(sl, "pay:" + String(h["key"])).get("paid", 0))
			wages += paid
			late_wages += paid if day_no > last_from else 0


var last_from := 20
var pines_day := -9
var pines_paid := 0
var visits := 0


## Up to Halungard and back in a morning, every fourth day (the road and the card's rules; the scene itself is not built here).
func _pines() -> void:
	var sl := v.local_slot
	if OS.get_environment("N_HANDS") == "0" or OS.get_environment("N_PINES") == "0" or hs.phase(sl) != "home" or int(land.upland.rec_of(sl)["heard"]) == 0 or day_no - pines_day < 4 or hour() > 11.0:
		return
	var had := land.upland.owns(sl)
	if not had and purse() < ValleyUpland.rule("price_cp") + 100:
		return
	pines_day = day_no
	visits += 1
	var c0 := purse()
	var way := {"purse": {"coin_cp": c0}, "upland": ValleyUpland.pack(v, sl)}
	var ctx := ValleyUpland.into_road(way)
	ctx["been"] = true
	ctx["reeve"] = "Old Torv"
	ctx["folk"] = ["Sigrun Aske", "Bera Holt"]
	ctx["seekers"] = [{"key": "hh7_m0", "name": "Aud Stenn", "first": "Aud", "sex": "f", "age_band": "adult", "traits": [10, 20, 60, -30, 0, 10, 50, 0]}]
	ValleyUpland.visit(ctx)
	for id: String in ["buy", "hire:hh7_m0", "seal", "feed", "give", "treat:pay", "take", "order:send"]:
		if bool(ValleyUpland.act(ctx, id).get("ok", false)):
			_news("at the pines: %s" % id)
	ValleyUpland.out_of_road(way, ctx)
	ValleyUpland.come_home(v, sl, way)
	ValleyOrientation.pass_minutes(v, 240)
	await _frames(3)
	if not had:
		_step("the pines above Halungard", ValleyUpland.rule("price_cp"))
	else:
		pines_paid += c0 - purse()
		late_wages += c0 - purse() if day_no > last_from else 0


## The loader's stand by day: what came home is taken, and a new share goes on while the purse can spare it (N_HANDS=0: not).
func _cart() -> void:
	if OS.get_environment("N_HANDS") == "0" or hs.phase(v.local_slot) != "home" or hs.business(v.local_slot).is_empty() or hour() >= 19.0:
		return
	if not await open("carter"):
		return
	var c0 := purse()
	if offered("share:valley:collect"):
		await pick("share:valley:collect")
		share_in += purse() - c0
		_news("the cart came home with %d" % (purse() - c0))
	if offered("share:upland:collect"):
		await pick("share:upland:collect")
		_news("Tessa's cart brought timber down")
	c0 = purse()
	for c: Dictionary in land.card_choices.duplicate():
		if String(c["id"]).begins_with("share:valley:coin:") and bool(c.get("enabled", true)) and c0 > 400:
			await pick(String(c["id"]))
			share_out += c0 - purse()
			_news("%d of his on the cart" % (c0 - purse()))
			break
	await leave()


func _news(what: String) -> void:
	waits.append([day_no, what])


## What waits for him this morning besides the work (his own records, as the cards and toasts told them).
func _what_waits() -> void:
	var rec := land._ensure_slot(v.local_slot)
	var o: Dictionary = rec.get("order", {})
	if not o.is_empty():
		_news("%s of %s" % ["a promise to keep" if int(o["taken"]) == 1 else "a wish", String(ValleyOrders.kind(String(o["id"]))["who"])])
	for h: Dictionary in land.hands.rec_of(v.local_slot)["list"]:
		if int(h["since"]) >= 7:
			_news("%s's wage" % String(h["key"]))
	if land.upland.log_lines.size() > heard_pines:
		_news(land.upland.log_lines[-1])
	heard_pines = land.upland.log_lines.size()
	if land.hands.log_lines.size() > heard_hands:
		_news(land.hands.log_lines[-1])
	heard_hands = land.hands.log_lines.size()


## In the morning, while folk sit on the bench: one for the land, one for the stall.
func _hire() -> void:
	var sl := v.local_slot
	if OS.get_environment("N_HANDS") == "0" or hs.phase(sl) != "home" or hs.business(sl).is_empty() or hour() >= 11.0:
		return
	if land.hands.hand(sl, hired[-1] if not hired.is_empty() else "").is_empty() or hired.size() < 2:
		if not await open("hiring"):
			return
		for job: String in ["land", "stall"]:
			for c: Dictionary in land.card_choices.duplicate():
				if String(c["id"]).begins_with("hire:%s:" % job) and bool(c["enabled"]) and land.hands._count(sl, job) == 0:
					if bool((await pick(String(c["id"]))).get("ok", false)):
						hired.append(String(c["id"]).get_slice(":", 2))
						_step("%s for the %s" % [land.hands.full_name(hired[-1]), job], 0)
					break
		await leave()


var shop_cp := 0
var own_nights := 0
var camps := 0


func sleep() -> bool:
	if hs != null and hs.phase(v.local_slot) == "home":
		for _i in 13:
			if ValleyOrientation.may_sleep(v):
				break
			ValleyRest.of(v).wait(60)
			await _frames(2)
		if _hs("sleep", true):
			await _frames(6)
			own_nights += 1
			return true
	elif hs != null and purse() < 25 and hs.phase(v.local_slot) in ["plans", "building"]:
		for _i in 13:                       # a blanket on his own ground costs nothing
			if ValleyOrientation.may_sleep(v):
				break
			ValleyRest.of(v).wait(60)
			await _frames(2)
		if _hs("camp"):
			await LJ.through_night(self, v)
			await _frames(6)
			camps += 1
			return true
	return await super.sleep()


var mornings: Array[String] = []


## What stands open when he wakes (a caller at the door, a card of the town's): read and answered plainly.
func _answer_morning() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		var card: Control = v.hud_orchestrator.interaction_card
		var ids := LJ.card_ids(v)
		mornings.append("day %d: '%s' %s" % [day_no, String(card.call(&"title_text")) if card != null and card.has_method(&"title_text") else "", str(ids)])
		print("      ", mornings[-1])
		var hit := false
		for want: String in ["leave", "later", "ok", "decline", "refuse", "listen", "no"]:
			if ids.has(want) and LJ.press_card(v, want):
				hit = true
				break
		if not hit:
			for down: bool in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.physical_keycode = KEY_ESCAPE
				ev.pressed = down
				Input.parse_input_event(ev)
				await _frames(2)
		await _frames(3)


func _run() -> void:
	print("test_n_month_e2e: a month of honest work")
	var days := int(OS.get_environment("N_DAYS")) if OS.get_environment("N_DAYS") != "" else 30
	var j := await _boot("month")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	hs = ValleyHomestead.of(v)
	last_from = days - 10
	var worst := {"hunger": 0.0, "thirst": 0.0, "fatigue": 0.0}
	var earned: Array[int] = []
	await sleep()
	for d in days:
		day_no = d + 1
		var c0 := purse()
		await _answer_morning()
		await drink()
		_what_waits()
		await _hire()
		await _pines()
		var h0 := hour()
		if not land.has_tool(v.local_slot, "rod"):
			await trade("fishing", "buy:rod")
		var dry := 0
		while hour() < 11.0 and dry < 3:
			var r := await work("fishing", "cast", 6.0)
			if r.is_empty():
				break
			dry = 0 if int(r.get("caught", 0)) > 0 else dry + 1
		await leave()
		var what: String = ["quarry", "hunt", "farm"][d % 3]
		var wants := String((land.slot_state(v.local_slot).get("order", {}) as Dictionary).get("good", ""))
		what = {"stone": "quarry", "grain": "farm", "luxury": "farm"}.get(wants, what)
		if what == "farm" and land.hands._count(v.local_slot, "land") > 0:
			what = "quarry" if d % 2 == 0 else "hunt"      # the strip and the pen are the hand's now: the day is his own
		await call(&"day_" + what, d)
		# The strip and the pen are done by ten: the rest of the day is at the face, or in the wood when the face is worked out.
		if what == "farm" and hour() < 14.0:
			var keep := _keep_grain
			await day_quarry(d)
			if hour() < 13.0:
				await day_hunt(d)
			_keep_grain = keep
		_keep_grain = false
		var h1 := hour()
		if h1 - h0 < 0.5:
			print("      idle day %d: modal %s, pick %s, prompt '%s', hero %s down %s, dungeon %s, foes %s, mounted %s" % [day_no, v._is_any_modal_open(), str(v.key_use().get("pick", {})), v.interact_prompt(), str(v.player_actor.global_position.round()), v.player_actor.is_down(), v._in_dungeon, ValleyRest.fight_refusal(v, v.local_slot), ValleyMounts.of(v).is_mounted(v.local_slot)])
		await _cart()
		var inc := await sell_all()
		earned.append(inc)
		await _wishes()
		await eat()
		await drink()
		for k: String in worst.keys():
			worst[k] = maxf(float(worst[k]), need(k))
		await sleep()
		print("  day %d %s %s: %.1f-%.1f h, earned %d, purse %d -> %d, home %s/%d, prices meat %d stone %d grain %d, glut %s, left %s" % [day_no, land.season(), what, h0, h1, inc, c0, purse(), hs.phase(v.local_slot), hs.stage(v.local_slot),
			v.session.surfaces.sell_price(&"meat_fish"), v.session.surfaces.sell_price(&"stone"), v.session.surfaces.sell_price(&"grain"), str(land.shared.get("glut", {})), str(goods())])
	var first := 0
	var last := 0
	for i in mini(10, days):
		first += earned[i]
		last += earned[days - 1 - i]
	last -= late_wages                 # what the hands bring in is his only after their wage
	var gap := 0
	var prev := 0
	for s: Array in steps:
		gap = maxi(gap, int(s[0]) - prev)
		prev = int(s[0])
	print("  month: earned %s, purse %d, own nights %d, camps %d, shop %d, refused %s" % [str(earned), purse(), own_nights, camps, shop_cp, " | ".join(refused)])
	print("  steps: %s" % str(steps))
	_ok("MO01", "fed, watered and rested all month", worst.values().all(func(x: float) -> bool: return x < NEED_WORST), str(worst))
	_ok("MO02", "he sleeps in his own bed in a house he built", own_nights > 0, "%d nights" % own_nights)
	_ok("MO03", "a wish comes true at least once in %d days while the ladder lasts" % STEP_MAX_DAYS, steps.size() >= 6 and gap <= STEP_MAX_DAYS, "longest wait %d days, %d steps, the last on day %d" % [gap, steps.size(), prev])
	_ok("MO04", "the work neither dries up nor runs away", last <= first * (1.25 if late_wages == 0 else HANDS_TOP) and last >= first * MONTH_KEEP, "first ten days %d, last ten %d (wages of %d taken off)" % [first, last, late_wages])
	_ok("MO05", "his own shop pays", shop_cp > 0, "%d copper" % shop_cp)
	_ok("MO06", "neighbours ask, and most promises are kept", orders_kept >= 3, "%d kept, %d of them with grain he had to buy" % [orders_kept, bought_for])
	print("  hands: %s %s; wages %d, %d measures from the shed; told: %s" % [str(hired), str(brought), wages, shed_goods, " | ".join(land.hands.log_lines)])
	if OS.get_environment("N_HANDS") != "0":
		_ok("MO07", "a hand for the land and one for the stall, paid on the day, still with him at the end; each brings in something every week", hired.size() >= 2 and wages > 0 and brought.size() >= 2 and brought.values().all(func(x: int) -> bool: return x >= 3) and (land.hands.rec_of(v.local_slot)["list"] as Array).size() >= 2, "%s, wages %d" % [str(brought), wages])
	var late := {}
	for w: Array in waits:
		if int(w[0]) > days - 10:
			late[int(w[0])] = (late.get(int(w[0]), []) as Array) + [String(w[1])]
	print("  the last ten mornings: %s" % str(late))
	if OS.get_environment("N_HANDS") != "0":
		_ok("MO08", "he has a share in the cart, and some of it came home", share_out > 0 and share_in > 0, "%d out, %d home" % [share_out, share_in])
		_ok("MO09", "on most of the last mornings something waits for him besides the work", late.size() >= MORNINGS_MIN, "%d of 10" % late.size())
	if OS.get_environment("N_HANDS") != "0" and OS.get_environment("N_PINES") != "0":
		_ok("MO10", "a stand of pines besides, and with everything running no more than twice an honest day", land.upland.owns(v.local_slot) and last <= TWICE_HONEST * 10, "%d a day of the last ten, wages off; %d visits, %d paid up there; %s" % [last / 10, visits, pines_paid, " | ".join(land.upland.log_lines)])
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_month_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
