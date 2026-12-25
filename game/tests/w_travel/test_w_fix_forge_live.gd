extends SceneTree
## Audit 1 round 2, finding 5 (docs/cloud/qa/AUDIT_1.md, INBOX_W 10:00 UTC; cloud W's craft): the forge always lost
## and its card lied. QA bought the smith's lot (iron and charcoal, 173-175 copper at Belorgard's dear iron), forged a
## knife the card called "worth about 45 copper (the materials cost 40)", and the smith paid 72 at best; making took
## no time and the lot stayed on sale after the smith's 3-a-day cap.
## Played as QA played it (game/tests/qa/qa_play_common.gd): Title -> New Journey -> "A Merchant's Life" -> Begin
## Journey by button clicks (seed 11 typed), E through Input.parse_input_event, card choices clicked, the body walked
## along the ground (LifeJourney's stand-walk).
##   F1  HONEST    the card's "materials cost" is what the materials cost in this town today (the lot's price
##                 without the keeper's markup), not the realm's base price.
##   F2  WORTH     the piece's worth is measured against that cost (0.35x botched .. 1.6x masterwork), and the
##                 smith's offer for it is that worth (less glut), so a good piece can pay and a poor one loses.
##   F5  KITCHEN   a dish at the Flagon's yard kitchen takes its hour the same way.
##   F3  TIME      making the piece runs the walked clock on by its hours (the forge two).
##   F4  BOUNDED   rounds of buy, make, sell: the offers sag with each sale, the smith's day purse and three sales a day
##                 bound what he pays, and once he takes no more work today he sells no more stock today.
##   godot --headless --path game --script res://tests/w_travel/test_w_fix_forge_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var line := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(600))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _choice(c: Dictionary, id: String) -> Dictionary:
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


## Walks to the forge and presses E; returns the card.
func _open_forge(pt: Dictionary) -> Dictionary:
	await p.close_all()
	await p.go_to_point(pt)
	await p.press(&"interact")
	await p.frames(4)
	return p.read_card()


func _run() -> void:
	p = QP.new(self, "wforge")
	var b: Dictionary = await p.boot("trade")
	_gate("BOOT", bool(b.get("ok", false)), "New Journey -> A Merchant's Life by button clicks", b)
	if not bool(b.get("ok", false)):
		_finish()
		return
	await p.frames(30)
	# QA arrived at 18:00; the smith's day is the morning's: a night at the Flagon first (three pieces take six hours).
	await p.sleep_flagon()
	await p.survey("forge")
	var pts: Array = p.find(["rehost:craft:forge"])
	if pts.is_empty():
		_gate("F1", false, "the forge was not found by the survey")
		_finish()
		return
	var pt: Dictionary = pts[0]
	var sc: StationCraft = StationCraft.of(p.v.session)
	var rounds: Array = []
	var start_purse := p.purse()
	var made_lines: Array = []
	var minutes: Array = []
	var offers: Array = []
	var lot_prices: Array = []
	for k in 3:
		var c := await _open_forge(pt)
		var buy := _choice(c, "buy")
		var p0 := p.purse()
		if await p.click_choice(["buy"]) == "":
			rounds.append({"k": k, "error": "buy off", "card": c.get("choices", [])})
			break
		lot_prices.append(p0 - p.purse())
		await p.close_all()
		c = await _open_forge(pt)
		var t0 := p.fine_tick()
		var town_cost := sc.town_cost(p.v.session, StationCraft.needs("forge", String((StationCraft.RECIPES["forge"] as Array)[0]["id"]), String((StationCraft.MATERIALS["forge"] as Array)[0]["id"])))
		if await p.click_choice(["make"]) == "":
			rounds.append({"k": k, "error": "make off", "card": c.get("choices", [])})
			break
		minutes.append(p.fine_tick() - t0)
		var res: Dictionary = sc.last_by_slot.get(p.v.local_slot, {})
		var said := String(p.read_card().get("body", "")) + " " + String(p.read_card().get("notice", ""))
		made_lines.append(said)
		await p.close_all()
		c = await _open_forge(pt)
		var sell := _choice(c, "sell")
		var rx := RegEx.create_from_string("\\((\\d+) coppers?\\)")      # the card says "178 coppers" (VoiceWords.money)
		var mm := rx.search(String(sell.get("text", "")))
		var offer := int(mm.get_string(1)) if mm != null else -1
		var p1 := p.purse()
		if bool(sell.get("on", false)):
			await p.click_choice(["sell"])
		offers.append({"offer": offer, "paid": p.purse() - p1, "fair": int(res.get("fair_cp", 0)), "cost": int(res.get("cost_cp", 0)), "town_cost": town_cost, "q": float(res.get("quality01", 0.0))})
		rounds.append({"k": k, "lot": lot_prices[k], "res_cost": int(res.get("cost_cp", 0)), "fair": int(res.get("fair_cp", 0))})
		await p.close_all()
	print("  rounds %s\n  offers %s\n  minutes %s\n  lines %s" % [str(rounds), str(offers), str(minutes), str(made_lines)])
	var honest := not offers.is_empty()
	var worth_ok := not offers.is_empty()
	for o: Dictionary in offers:
		honest = honest and int(o.cost) == int(o.town_cost) and int(o.cost) > 0
		var r := float(o.fair) / maxf(1.0, float(o.cost))
		worth_ok = worth_ok and r >= 0.35 - 0.01 and r <= 1.6 * 1.6 + 0.01 and int(o.offer) <= int(o.fair) and (int(o.paid) == int(o.offer) or int(o.paid) == 0)
	worth_ok = worth_ok and int(offers[0].paid) == int(offers[0].offer) and int(offers[0].paid) > 0
	var said_ok := not made_lines.is_empty() and offers.size() == made_lines.size()
	for i in made_lines.size():
		said_ok = said_ok and String(made_lines[i]).contains("the materials cost %d" % int(offers[i].cost))
	_gate("F1", honest and said_ok and not lot_prices.is_empty() and int(offers[0].cost) >= int(round(float(lot_prices[0]) / StationCraft.SUPPLY_MARKUP)) - 1,
		"HONEST: the card's materials cost is the town's price of the materials (the lot less the keeper's markup)", "lots %s offers %s" % [str(lot_prices), str(offers)])
	_gate("F2", worth_ok, "WORTH: the piece's worth follows that cost and its quality; the smith pays the offer on the card", str(offers))
	var timed := minutes.size() == offers.size() and not minutes.is_empty() and minutes.all(func(m: int) -> bool: return m >= 110)
	_gate("F3", timed, "TIME: forging a piece runs the walked clock on by about two hours", str(minutes))
	var c3 := await _open_forge(pt)
	var buy3 := _choice(c3, "buy")
	# The day's last offer against its first: a merchant's own knack of the trade (trade.glut_mult) hides the first sale's
	# glut from him, so his second offer is as good as his first and the third is not. (Read since the card says "coppers":
	# till then no offer was read here at all, and -1 / fair passed for a sag.)
	var last: Dictionary = offers[offers.size() - 1] if not offers.is_empty() else {}
	# Where iron is dear the first piece may spend the smith's whole day purse (140 at ordinary prices: with 420 a master
	# earned 600 to 995 a day, test_w_no_money_loop NL5). Then he must stop because of the purse, and not before.
	var purse_left := sc.buyer_purse(p.v.session, "forge") - int(sc.buyer_state(p.v.session, p.v.local_slot, "forge")["spent_cp"])
	var spent_out := offers.size() < 3 and purse_left < sc.supply_price(p.v.session, "forge")
	var sag := spent_out or offers.size() >= 3 and float(last.offer) / maxf(1.0, float(last.fair)) < float(offers[0].offer) / maxf(1.0, float(offers[0].fair)) - 0.05
	var spent := start_purse - p.purse()
	_gate("F4", not offers.is_empty() and sag and not buy3.is_empty() and not bool(buy3.get("on", true)) and absi(spent) <= sc.buyer_purse(p.v.session, "forge") + 3 * 200,
		"BOUNDED: offers sag with each sale, the purse moves within the day's bounds, and once the smith takes no more work he sells no more stock today",
		"purse %d -> %d, %d sold, the smith's purse %d, buy now %s" % [start_purse, p.purse(), offers.size(), purse_left, str(buy3)])
	# F5: the Flagon's kitchen keeps the same rule (QA audit 2 top-ten, PLAY_2 #14).
	await p.close_all()
	var kp: Array = p.find(["prop:flagon_kitchen"])
	var k_min := -1
	# A ledger that has not heard of the time (it stood at its own first year through every game: QA ROWS_3). The new
	# journeys open on year 100, the ledger's first year, so the test sets it wrong instead of trusting the two to differ.
	StationCraft._ledger(p.v.session).current_year = 7
	var k_line := "not found"
	if not kp.is_empty():
		await _open_forge(kp[0])
		await p.click_choice(["buy"])
		await p.close_all()
		await _open_forge(kp[0])
		var kt := p.fine_tick()
		k_line = await p.click_choice(["make"])
		k_min = p.fine_tick() - kt
		k_line += " " + String(p.read_card().get("body", "")) + " " + String(p.read_card().get("notice", ""))
		await p.close_all()
	var dish: ItemModel = StationCraft._ledger(p.v.session).get_item(p.v.local_slot, int((sc.last_by_slot.get(p.v.local_slot, {}) as Dictionary).get("item_id", 0)))
	var year := int(p.v.session.chronicle.call(&"get_year"))
	_gate("F6", dish != null and dish.crafted_year == year and year != 7, "DATED: what he makes carries the year he made it in", "made %s, year %d" % [str(dish.crafted_year) if dish != null else "nothing", year])
	_gate("F5", k_min >= 55 and k_min <= 75, "KITCHEN: a dish at the Flagon's kitchen takes its hour on the walked clock", "%d min; %s" % [k_min, k_line])
	_finish()


func _finish() -> void:
	print("W FIX FORGE: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
