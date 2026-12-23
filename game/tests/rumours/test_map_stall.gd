extends SceneTree
## The valley's map on a market stall's card (docs/cloud/u/RUMOURS.md, AUDIT_ITEMS.md): until now only an innkeeper
## sold it. New Journey, a night at the Flagon, a kept stall in the morning, E, the card's row, one press.
##   MS1  a kept stall's card offers the map at the innkeeper's price (data/surfacing/rumours.json talk.map_price)
##   MS2  bought: the purse pays that price once, every road is on the map and the fog lifts along them (what Marta's
##        map does: ValleyRumours.buy), the journal says so
##   MS3  the card stays open and no longer offers it; pressing for it anyway costs nothing
##   MS4  an empty purse: the row is off and says why
##   MS5  another player slot is still offered its own map
##   MS6  planted faults: a stall that charges another price (a true sale, undone after), and money taken for no map,
##        fail MS2's check
## Run: godot --headless --path game --script res://tests/rumours/test_map_stall.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ROW := "rumours:map"

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _set_purse(cp: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, cp - _purse())
	v.session.purse.reconcile(v.local_slot)


func _row() -> Dictionary:
	var card: Control = v.hud_orchestrator.interaction_card
	for c: Dictionary in ((card.get(&"_spec") as Dictionary).get("choices", []) as Array):
		if String(c["id"]) == ROW:
			return c
	return {}


func _sleep() -> void:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	for dist: float in [2.0, 1.5, 2.6, 1.0]:
		await LJ.walk_to(self, v, door + od * dist, 0.0)
		LJ.face(v, door + od * (dist + 4.0))
		await _frames(2)
		if LJ.prompt(v).containsn("rest at the tavern"):
			break
	await LJ.press(self, v, &"interact")
	await LJ.answer_inn(self, v)
	await _frames(3)


## Walks round the stalls until one opens its card (they are kept from about 07:40).
func _open_stall(timeout_s: float) -> bool:
	var dp := v.deeds_presenter
	var places: Object = v.ai_director.residents.get(&"places")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout_s * 1000.0):
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var front := dp.stall_front_at(i, v.player_actor.global_position.y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), dp.observers(), front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0:
				continue
			var kp := front
			for o: Dictionary in dp.observers():
				if int(o.id) == keeper:
					kp = o.pos
			await LJ.walk_to(self, v, front + (Vector3(kp.x, front.y, kp.z) - front) * 0.35, 0.0)
			LJ.face(v, kp)
			await _frames(1)
			await LJ.press(self, v, &"interact")
			await _frames(3)
			if Array(LJ.card_ids(v)).has("buy_grain"):
				return true
			dp.close_card()
		await _frames(60)
	return false


## MS2's check on a sale: what was paid and what the map learnt.
static func sold_ok(paid: int, price: int, roads_known: bool, cells: int) -> bool:
	return paid == price and roads_known and cells > 20


func _knows_all(mk: MapKnowledge) -> bool:
	for id: String in ValleyRumours.roads(v).keys():
		if not mk.knows_road(v.local_slot, id):
			return false
	return true


func _run() -> void:
	var j := await LJ.begin(self, "map_stall")
	v = j.get("v")
	_gate("MS0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	await _frames(10)
	var slot := v.local_slot
	var vr := ValleyLife.of(v).provider("rumours") as ValleyRumours
	var mk := MapKnowledge.of(v)
	var price := int((vr.mill.data["talk"] as Dictionary)["map_price"])
	_set_purse(200)
	await _sleep()
	var opened := await _open_stall(200.0)
	var row := _row() if opened else {}
	_gate("MS1", opened and bool(row.get("enabled", false)) and String(row.get("text", "")).contains(str(price)),
		"a kept stall offers the valley's map at the innkeeper's %d copper" % price, "%s | %s" % [str(LJ.card_ids(v)), str(row)])
	if row.is_empty():
		await _end(j)
		return

	# MS4 first, while the slot has no map: an empty purse, the card asked again.
	var purse := _purse()
	_set_purse(price - 1)
	v.deeds_presenter._reopen_stall()
	await _frames(2)
	var poor := _row()
	var pressed := LJ.press_card(v, ROW)
	_gate("MS4", not poor.is_empty() and not bool(poor["enabled"]) and String(poor["hint"]) != "" and not pressed and _purse() == price - 1,
		"with %d copper the row is off and says why" % (price - 1), str(poor))
	_set_purse(purse)
	v.deeds_presenter._reopen_stall()
	await _frames(2)

	# MS6: planted fault, a true sale through the card at another price; then the slot's book, map and purse go back.
	var talk: Dictionary = vr.mill.data["talk"]
	var book := RumourBook.of(v.session)
	var book0 := book.to_dict(slot).duplicate(true)
	var map0 := mk.to_dict(slot).duplicate(true)
	var knew := _knows_all(mk)
	talk["map_price"] = price + 3
	var f0 := _purse()
	var fc := mk.revealed_cells(slot)
	LJ.press_card(v, ROW)
	await _frames(4)
	var f_paid := f0 - _purse()
	var f_ok := sold_ok(f_paid, price, _knows_all(mk), mk.revealed_cells(slot) - fc)
	talk["map_price"] = price
	book.from_dict(slot, book0)
	mk.from_dict(slot, map0)
	_set_purse(purse)
	v.deeds_presenter._reopen_stall()
	await _frames(2)
	_gate("MS6", f_paid == price + 3 and not f_ok and not knew and not _knows_all(mk) and not sold_ok(price, price, _knows_all(mk), 0),
		"planted faults: a sale at another price, and money taken for no map, fail the sale's check", "paid %d" % f_paid)

	var cells0 := mk.revealed_cells(slot)
	var p0 := _purse()
	var clicked := LJ.press_card(v, ROW)
	await _frames(4)
	var paid := p0 - _purse()
	var titles: Array = vr.journal_log.map(func(e: Dictionary) -> String: return String(e["title"]))
	_gate("MS2", clicked and sold_ok(paid, price, _knows_all(mk), mk.revealed_cells(slot) - cells0) and titles.has(String(talk["map_journal_title"])),
		"one press buys it: %d copper, every road known, the fog lifted along them" % price, "paid %d, cells %d -> %d" % [paid, cells0, mk.revealed_cells(slot)])
	var p1 := _purse()
	var said := ValleyRumours.stall_buy(v, ROW)
	_gate("MS3", Array(LJ.card_ids(v)).has("buy_grain") and _row().is_empty() and _purse() == p1 and said == String(talk["map_owned"]),
		"the card stays open without the row; asked again, nothing is paid", said)

	v.local_slot = slot + 1
	# Order G025: the stall also has the other side's book of these years; this gate is about the map's row alone.
	var theirs := ValleyRumours.stall_choices(v).filter(func(r: Dictionary) -> bool: return String(r["id"]) != "rumours:" + ValleyRumours.OTHER_BOOK)
	v.local_slot = slot
	_gate("MS5", theirs.size() == 1 and String((theirs[0] as Dictionary)["id"]) == ROW, "another player's slot is still offered its own", str(theirs))
	v.deeds_presenter.close_card()
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("MAP STALL: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
