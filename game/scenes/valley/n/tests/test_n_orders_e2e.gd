extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/month.md): a neighbour's order, lived through. New Journey, Needs: full; E at the buyer, the
## card's buttons, nights at the Flagon. Code places the hero and puts the goods wanted in his pack.
##   OR01 ASKED     some days on, the buyer's card names a neighbour, what they want it for, how much, by when, for how much
##   OR02 PROMISE   the promise is made by a button; without the goods the hand-over is shut and says what he carries
##   OR03 KEPT      handed over: the goods go, the sum named is paid though the stalls are full of that good, the market's
##                  purse and glut do not move, and the neighbour thinks better of him
##   OR04 SAVE      an open promise comes back through F5 and F9
##   OR05 THANKS    days later the neighbour, met in the street, tells him what came of it; once
##   OR06 BROKEN    a promise not kept is told and costs him in that neighbour's opinion
##   OR08 NO        a wish may be turned down: gone at once, no ill will
##   OR07 MEAL      eating of his own goods takes them out of the pack
##   WK06 ERRORS    0 script errors
## Planted (N_ORDERS_PLANT=glut): the sum is the glutted one: OR03 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_orders_e2e.gd


func _rec() -> Dictionary:
	return land._ensure_slot(v.local_slot)


func _opinion(key: String) -> int:
	return int((v.session.deeds.store as Object).call(&"opinion", land._asker_id(key), v.session.deeds.person_of(v.local_slot)))


## Nights until a wish stands (at most `most`).
func _until_asked(most: int) -> bool:
	for _i in most:
		if not (_rec().get("order", {}) as Dictionary).is_empty():
			return true
		v.session.surfaces.credit_coin(v.local_slot, 20)      # code: the night's money, this is no test of the purse
		await sleep()
	return not (_rec().get("order", {}) as Dictionary).is_empty()


func _body() -> String:
	return String(land.card_spec(v.local_slot, "buyer").get("body", ""))


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _run() -> void:
	print("test_n_orders_e2e: a neighbour wants something")
	var j := await _boot("orders")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	await sleep()
	await open("buyer")                      # the buyer has met him
	await leave()
	var asked := await _until_asked(5)
	var o: Dictionary = (_rec().get("order", {}) as Dictionary).duplicate()
	if not asked:
		_ok("OR01", "somebody asks within five days", false)
		quit(1)
		return
	var k := ValleyOrders.kind(String(o["id"]))
	var who := String(k["who"])
	await open("buyer")
	var body := _body()
	_ok("OR01", "the buyer's card names who, why, how much, by when and the sum", offered("order:take") and body.contains(land.asker_name(who)) and body.contains(String(k["ask"])) and body.contains(str(int(o["pay"]))), body)
	var take := await pick("order:take")
	var short := land.card_choices.filter(func(c: Dictionary) -> bool: return String(c["id"]) == "order:give")
	_ok("OR02", "promised; the hand-over is shut until he carries it", bool(take.get("ok", false)) and short.size() == 1 and not bool((short[0] as Dictionary)["enabled"]) and String((short[0] as Dictionary)["hint"]) != "", str(short))
	await leave()

	await _key(KEY_F5)
	await _frames(20)
	(_rec()["order"] as Dictionary)["taken"] = 0
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	_ok("OR04", "F5 and F9 bring the promise back", int((_rec().get("order", {}) as Dictionary).get("taken", 0)) == 1 and int((_rec()["order"] as Dictionary).get("until", 0)) == int(o["until"]), str(_rec().get("order", {})))

	var good := StringName(String(o["good"]))
	land.shared["glut"][String(good)] = 5000            # code: the stalls full of it
	land._apply_market()
	if OS.get_environment("N_ORDERS_PLANT") == "glut":
		(_rec()["order"] as Dictionary)["pay"] = v.session.surfaces.sell_price_for(sl, good) * int(o["qty"])
	land._give(sl, good, int(o["qty"]))
	var op0 := _opinion(who)
	var p0 := purse()
	var m0 := int(v.session.surfaces.market["merchant_coin"])
	var glutted := v.session.surfaces.trade_total(sl, &"sell", good, int(o["qty"]))
	await open("buyer")
	var give := await pick("order:give")
	await leave()
	_ok("OR03", "handed over: paid the good's worth though the stalls are full, and thought better of", bool(give.get("ok", false)) and purse() - p0 == int(o["pay"]) and int(o["pay"]) > int(glutted * 1.6) and land._goods(sl, good) == 0
		and int(v.session.surfaces.market["merchant_coin"]) == m0 and land.glut_bp(good) == 5000 and _opinion(who) > op0,
		"%s | paid %d of %d, the stalls would give %d, opinion %d -> %d, carries %d, market purse %d -> %d, glut %d" % [String(give.get("line", "")), purse() - p0, int(o["pay"]), glutted, op0, _opinion(who), land._goods(sl, good), m0, int(v.session.surfaces.market["merchant_coin"]), land.glut_bp(good)])

	# Some days on, near the neighbour by day.
	for _i in int(ValleyOrders.cfg()["thanks_after_days"]):
		v.session.surfaces.credit_coin(sl, 20)
		await sleep()
	land.last_thanks = ""
	var heard := false
	for _t in 60:
		for ag: ValleyResidents.Agent in land._residents().agents:
			if ag.key == who and (ag.phase == ValleyResidents.PH_AT or ag.phase == ValleyResidents.PH_WALK):
				LJ.stand(v, ag.pos + Vector3(1.5, 0.0, 0.0), ag.pos)
		await _frames(45)
		if land.last_thanks != "":
			heard = true
			break
		if _t % 10 == 9:
			ValleyRest.of(v).wait(60)
	var once := (_rec().get("thanks", {}) as Dictionary).is_empty()
	_ok("OR05", "met in the street, the neighbour tells him what came of it, once", heard and land.last_thanks.contains(String(k["after"])) and once, land.last_thanks)

	# The next wish, promised and forgotten.
	var again := await _until_asked(6)
	var o2: Dictionary = (_rec().get("order", {}) as Dictionary).duplicate()
	var broke := false
	var op1 := 0
	var op2 := 0
	if again:
		var who2 := String(ValleyOrders.kind(String(o2["id"]))["who"])
		if hour() < 7.0 or hour() >= 19.0:
			await sleep()
		await open("buyer")
		await pick("order:take")
		await leave()
		op1 = _opinion(who2)
		for _i in 10:
			if String((_rec().get("order", {}) as Dictionary).get("id", "")) != String(o2["id"]):
				broke = true
				break
			v.session.surfaces.credit_coin(sl, 20)
			await sleep()
		op2 = _opinion(who2)
	_ok("OR06", "a broken promise is told and remembered", broke and op2 < op1 and String(o2["id"]) != String(o["id"]), "%s: opinion %d -> %d" % [str(o2), op1, op2])
	# A wish turned down: gone at once, and nobody the worse for it.
	var third := await _until_asked(6)
	if hour() < 7.0 or hour() >= 19.0:
		await sleep()
	var o3: Dictionary = (_rec().get("order", {}) as Dictionary).duplicate()
	var who3 := String(ValleyOrders.kind(String(o3.get("id", ""))).get("who", ""))
	var op3 := _opinion(who3) if third else 0
	await open("buyer")
	var no := await pick("order:pass")
	await leave()
	_ok("OR08", "a wish may be turned down with no ill will", third and bool(no.get("ok", false)) and (_rec().get("order", {}) as Dictionary).is_empty() and _opinion(who3) == op3, "%s | %s" % [str(o3), String(no.get("line", ""))])

	# A meal from his own goods uses them up (it did not: one measure of grain fed a man for ever).
	land._give(sl, &"grain", 2 - land._goods(sl, &"grain"))
	var had := land._goods(sl, &"grain")
	var ate := land.choose(sl, "field", "eat:grain")
	_ok("OR07", "a bowl of his own porridge takes a measure of his grain", had == 2 and bool(ate.get("ok", false)) and land._goods(sl, &"grain") == 1, "%d -> %d" % [had, land._goods(sl, &"grain")])
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_orders_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
