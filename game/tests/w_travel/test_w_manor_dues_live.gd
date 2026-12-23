extends SceneTree
## Cloud W (spec A49): a manor's taxes arrive as coin, and those who pay feel them. The live valley from New Journey; the
## holding is bought through the exchequer card's own act with coin given for it, the rest is met by walking and pressing.
##   MD1  a week on, the reeve walks up with the dues and speaks first; the chest has not grown yet
##   MD2  put in the chest, it is there to the copper; three tax days, and the chest grows on each
##   MD3  rents raised: more comes next week, a household falls short, and all who pay think less of the lord
##   MD4  F5 and F9 with the reeve on the way: he still comes; the short household let off is grateful
##   MD5  pressed instead, it is not, and the chest has the coin
##   MD7  G063: a caravan met on the road to his land offers the lord its due, which goes into the chest; the next owes
##        half, and nobody owes it to a man with no land there (planted: another town's road shows no such row)
##   MD6  planted: tenants who mind nothing are caught by MD3's and MD5's check
##   godot --headless --path game --script res://tests/w_travel/test_w_manor_dues_live.gd   (exit 0 = all pass)

const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _m() -> ValleyManor:
	return ValleyManor.of(p.v.session)


func _eid() -> int:
	return _m().estate_here(p.v.local_slot)


func _chest() -> int:
	return int((_m().sim.estates[_eid()] as Dictionary)["treasury_cp"])


func _dues() -> Dictionary:
	return (_m().meta[_eid()] as Dictionary).get("dues", {})


func _love(id: int) -> int:
	return p.v.session.deeds.store.opinion(id, p.v.session.deeds.person_of(p.v.local_slot))


func _all_love() -> int:
	var n := 0
	for t: Array in ValleyManorDues.tenants(_m(), _eid()):
		n += _love(int(t[0]))
	return n


## To ten in the morning after the next reckoning. True when dues are on their way.
func _next_tax_day() -> bool:
	for _d in 9:
		ValleyOrientation.pass_minutes(p.v, 1440)
		await p.frames(30)
		if not _dues().is_empty() and not bool(_dues().done):
			ValleyOrientation.pass_minutes(p.v, posmod(600 - ValleyOrientation.visible_minute(p.v), 1440))
			await p.frames(30)
			return true
	return false


func _met(sec := 150.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		if (p.read_card().get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) in ["chest", "forgive"]):
			return true
		await p.idle(0.5)
	return false


func _click(id: String) -> bool:
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == id and bool(c.on):
			await p.click_choice([id])
			await p.frames(4)
			return true
	return false


## A tax day from end to end, answered the plain way; what the chest gained.
func _plain_week() -> int:
	if not await _next_tax_day() or not await _met():
		return -1
	var c0 := _chest()
	if not await _click("chest"):
		await _click("forgive")
	await p.close_all()
	return _chest() - c0


func _run() -> void:
	p = QP.new(self, "dues")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		_ok("MD0", false, "a journey begins", b)
		quit(1)
		return
	await p.frames(30)
	var s: ValleySession = p.v.session
	s.surfaces.credit_coin(p.v.local_slot, 20000)
	s.purse.reconcile(p.v.local_slot)
	var bought := _m().perform("manor_buy_town_merchant_house", p.v.local_slot)
	var came := await _next_tax_day()
	var c0 := _chest()
	var sum := int(_dues().get("sum", 0))
	var met := await _met()
	var body := String(p.read_card().get("body", ""))
	_ok("MD1", bool(bought.get("ok", false)) and came and met and sum > 0 and _chest() == c0 and body.contains(str(sum)), "the reeve comes to him with the dues", [bought.get("text", ""), sum, body])
	if not await _click("chest"):
		await _click("forgive")
	await p.close_all()
	var gains := [_chest() - c0]
	gains.append(await _plain_week())
	gains.append(await _plain_week())
	_ok("MD2", int(gains[0]) == sum and gains.all(func(g: int) -> bool: return g > 0), "the chest grows on each tax day", gains)

	await _next_tax_day()
	var fair := int(_dues().sum) + int(_dues().short)
	await _met()
	var raised := await _click("raise")
	if not await _click("chest"):
		await _click("forgive")
	await p.close_all()
	var l0 := _all_love()
	await _next_tax_day()
	var high := int(_dues().sum) + int(_dues().short)
	var l1 := _all_love()
	_ok("MD3", raised and high > fair and int(_dues().short) > 0 and l1 < l0, "raised rents bring more and are resented", ["%d -> %d, short %d" % [fair, high, int(_dues().short)], "%d -> %d" % [l0, l1]])

	var d := await p.quick_save_load()
	var again := await _met()
	var who := int(_dues().who)
	var o0 := _love(who)
	var let := await _click("forgive")
	await p.close_all()
	_ok("MD4", again and let and _love(who) > o0, "after F5 and F9 he still comes; let off, they are grateful", [d, "%d -> %d" % [o0, _love(who)]])

	await _next_tax_day()
	await _met()
	who = int(_dues().who)
	var o1 := _love(who)
	var c1 := _chest()
	var due := int(_dues().sum) + int(_dues().short)
	var pressed := await _click("press")
	await p.close_all()
	_ok("MD5", pressed and _love(who) < o1 and _chest() - c1 == due, "pressed, they are not, and the chest has it all", ["%d -> %d" % [o1, _love(who)], _chest() - c1, due])

	await _caravans()
	ValleyManorDues.planted_deaf = true
	var l2 := _all_love()
	await _next_tax_day()
	await _met()
	await _click("press")
	await p.close_all()
	var moved := _all_love() < l2 - 20
	ValleyManorDues.planted_deaf = false
	_ok("MD6", not moved, "PLANTED FAULT: tenants who mind nothing are caught", "%d -> %d" % [l2, _all_love()])
	print("W_MANOR_DUES: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


## Meets a caravan bound for `to_id`, staged as the road stages one; the sum its card names as the due, 0 when it names none.
func _caravan(to_id: int) -> int:
	var rt := ValleyRoadTravel.of(p.v)
	var slot := p.v.local_slot
	var at := p.v.player_actor.global_position
	rt._stage(slot, "caravan_merchant", {"to_id": to_id, "to_name": p.v.session.settlement_name(to_id), "from_id": 0, "from_name": "", "tick_to": 1}, {"at": at, "out": Vector3(1.0, 0.0, 0.0)})
	rt.open_road(slot)
	await p.frames(4)
	var rx := RegEx.create_from_string("\\((\\d+) coppers?\\)")
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == "tax" and bool(c.on):
			var m := rx.search(String(c.text))
			return int(m.get_string(1)) if m != null else -1
	return 0


func _caravans() -> void:
	var s: ValleySession = p.v.session
	var home := s.active_settlement_id
	var c0 := _chest()
	var first := await _caravan(home)
	var took := await _click("tax")
	await p.close_all()
	var c1 := _chest()
	var next := await _caravan(home)
	await _click("leave")
	await p.close_all()
	var other := 0
	for h: Dictionary in s.valley_map.hamlets:
		if int(h["settlement_id"]) != home:
			other = int(h["settlement_id"])
	var away := await _caravan(other)
	await _click("leave")
	await p.close_all()
	_ok("MD7", first > 0 and took and c1 - c0 == first and next == first / 2 and away == 0, "a caravan on his own road pays the due into the chest, the next one half, another town's none",
		[first, c1 - c0, next, away])
