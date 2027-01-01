extends SceneTree
## Cloud W (spec A62): borrowed coin has teeth. New Journey, by keys and the cards' buttons.
##   DC1  a loan lapses: the counting house's man, by name, walks up to him in the town within two days and speaks first;
##        nothing stands on his name yet
##   DC2  he gives a part; after F5 and F9 the man still comes back for the rest, on his day and not before
##   DC3  paid: nothing on his name, the loan closed, the house lends again
##   DC4  a second loan refused to his face goes on his name
##   DC6  planted: a house that sends nobody is caught by DC1's check
##   godot --headless --path game --script res://tests/w_travel/test_w_collector_live.gd   (exit 0 = all pass)

const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _rt() -> ValleyRoadTravel:
	return ValleyRoadTravel.of(p.v)


func _slot() -> int:
	return p.v.local_slot


func _click(id: String) -> bool:
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == id and bool(c.on):
			await p.click_choice([id])
			await p.frames(4)
			return true
	return false


func _fines() -> int:
	var n := 0
	for f: Dictionary in p.v.session.surfaces.player_state(_slot()).get("fines", []):
		n += int(String(f.get("jurisdiction", "")) == "counting_house" and not bool(f.get("paid", false)))
	return n


## Waits for `days` days and ends at `hour`.
func _pass(days: int, hour: int) -> void:
	for _d in days:
		ValleyOrientation.pass_minutes(p.v, 1440)
		await p.frames(20)
	ValleyOrientation.pass_minutes(p.v, posmod(hour * 60 - ValleyOrientation.visible_minute(p.v), 1440))
	await p.frames(40)


func _borrow() -> bool:
	var at: Variant = ValleyTravelPlaces.ensure(p.v).use_point("counting_house")
	if not (at is Vector3):
		return false
	for k in 4:                                # somebody who passes by may have the key first: he steps round and asks again
		await p.close_all()
		await p.run_to((at as Vector3) + Vector3(0.5, 0.0, 0.0).rotated(Vector3.UP, k * PI / 2.0))
		await p.press(&"interact")
		await p.frames(4)
		if await _click("bank_loan"):
			await p.close_all()
			return true
	await p.close_all()
	return false


## The debt's own record of the newest loan.
func _debt() -> Dictionary:
	var all := ValleyDebtCollector.debts(p.v.session, _slot())
	return all.back() if not all.is_empty() else {}


## Until the loan has lapsed; the days it took.
func _lapse(n0: int) -> int:
	for d in 14:
		if ValleyDebtCollector.debts(p.v.session, _slot()).size() > n0:
			await p.idle(0.6)
			return d
		await _pass(1, 9)
	return -1


## Does somebody of the counting house come up to him and speak, within `sec` seconds? His card's title, "" when nobody.
func _met(sec: float) -> String:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		var c := p.read_card()
		if (c.get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) == "refuse"):
			return String(c.title)
		await p.idle(0.5)
	return ""


func _run() -> void:
	p = QP.new(self, "collector")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		_ok("DC0", false, "a journey begins", b)
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var s: ValleySession = p.v.session
	var lent := await _borrow()
	ValleyDebtCollector.planted_nobody = true
	var days := await _lapse(0)
	var nobody := await _met(30.0)
	ValleyDebtCollector.planted_nobody = false
	_ok("DC6", nobody == "", "PLANTED FAULT: a house that sends nobody is caught", nobody)
	var who := await _met(120.0)
	_ok("DC1", lent and days > 0 and who != "" and _fines() == 0, "the loan lapsed, and the counting house's man comes to him and speaks", [days, who, p.read_card().get("body", ""), p.clock()])

	var due := ValleyDebtCollector.owed(_debt())
	s.surfaces.credit_coin(_slot(), int(due * 0.4) - p.purse())      # he has not enough
	s.purse.reconcile(_slot())
	p.v.get_node("RealmArrivals").call(&"interact", "debt:%d" % int(_debt().loan_id))
	await p.frames(3)
	var c0 := p.purse()
	var gave := await _click("part")
	var rest := ValleyDebtCollector.owed(_debt())
	await p.close_all()
	var d := await p.quick_save_load()
	s = p.v.session
	var early := await _met(8.0)
	await _pass(3, 11)
	s.surfaces.credit_coin(_slot(), due)
	s.purse.reconcile(_slot())
	var back := await _met(120.0)
	_ok("DC2", gave and c0 - rest < c0 and rest == due - c0 and early == "" and back == who and _fines() == 0, "a part taken; he comes back for the rest, on his day",
		["owed %d, gave %d, left %d" % [due, c0, rest], early, back, d])

	var c1 := p.purse()
	var paid := await _click("pay")
	await p.close_all()
	var st := _rt().bank_state(_slot())
	_ok("DC3", paid and c1 - p.purse() == rest and _fines() == 0 and int(st.debts) == 0 and int(st.bounty) == 0 and String((st.loans[0] as Dictionary).status) == "repaid", "paid: nothing on his name, the loan closed", st)

	var second := await _borrow()
	await _lapse(1)
	var who2 := await _met(120.0)
	var no := await _click("refuse")
	await p.idle(0.6)
	_ok("DC4", second and who2 != "" and no and _fines() == 1 and String((_debt().get("call", {}) as Dictionary).get("stage", "")) == "posted", "refused to his face: it goes on his name", ["lent", second, who2, _fines(), _debt()])
	print("W_COLLECTOR: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
