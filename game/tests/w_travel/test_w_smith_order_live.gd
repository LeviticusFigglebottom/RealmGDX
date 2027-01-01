extends SceneTree
## Cloud W: a piece ordered from Belorgard's smith (docs/cloud/w/reach/craft.md; spec A111), played as QA plays: New
## Journey -> "A Merchant's Life" by clicks (seed 11), the body walked to the forge, E, card rows clicked, nights at the inn.
##   SO1  the forge's card offers an order: the piece and the work are his to choose, the better the dearer and the longer
##   SO2  part is paid at the order; before its day the row is off and the command refused; the ledger's page cannot fetch it
##   SO3  saved and loaded it stands as it was; when its day has come the smith has it, and a night more changes nothing
##   SO4  the rest paid, the piece is in his things, made by the smith, of the hand he asked for; fetched once
##   SO5  it is dearer than his own work and no trade: the smith's own offer and any shop's are under what it cost
##   SO6  planted: a piece handed over before its day is caught by SO2's check
##   godot --headless --path game --script res://tests/w_travel/test_w_smith_order_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var pt: Dictionary = {}
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _sc() -> StationCraft:
	return StationCraft.of(p.v.session)


func _row(id: String) -> Dictionary:
	for ch: Dictionary in p.read_card().get("choices", []):
		if String(ch.id).begins_with(id):
			var text := String(ch.text)                  # the card numbers its rows by their key ("3. Order ..."): that number is no price
			ch["text"] = text.get_slice(". ", 1) if text.get_slice(". ", 0).is_valid_int() else text
			return ch
	return {}


func _forge_card() -> void:
	await p.close_all()
	await p.go_to_point(pt)
	await p.press(&"interact")
	await p.frames(4)


static func _numbers(text: String) -> Array:
	var out: Array = []
	for m: RegExMatch in RegEx.create_from_string("\\d+").search_all(text):
		out.append(int(m.get_string()))
	return out


## The one check of SO2: an order of `days` days is not to be had before they are over.
static func _in_its_time(placed: int, taken: int, days: int) -> bool:
	return taken - placed >= days * StationCraft.TICKS_PER_DAY


func _run() -> void:
	p = QP.new(self, "smithorder")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("SO1", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	p.v.enable_autosave = false
	await p.sleep_flagon()
	await p.survey("forge")
	var found: Array = p.find(["rehost:craft:forge"])
	if found.is_empty():
		_ok("SO1", false, "the forge is found")
		quit(1)
		return
	pt = found[0]
	var slot := p.v.local_slot
	var led := p.v.session.m9_world.item_ledger
	await _forge_card()
	# In a world that opens at war the smith may have marched: then the forge says so and takes no order; he comes home for the rest.
	if RealmWatch.on_levy(p.v.session, "orin_forge"):
		_ok("SO0", not bool(_row("order:open").get("on", true)) and String(_row("order:open").get("hint", "")).contains("levy"), "with the smith away the forge takes no orders and says why", str(_row("order:open")))
		p.v.session.realm_watch.absent_keys.erase("orin_forge")
		await p.frames(5)
		await _forge_card()
	_ok("SO1", bool(_row("order:open").get("on", false)), "the forge's card offers an order", str(_row("order:open")))
	await p.click_choice(["order:open"])
	var asks: Array = []
	var days: Array = []
	for _i in 3:
		asks.append(_numbers(String(_row("order:place").get("text", "0")))[0])
		days.append(_numbers(String(_row("order:place").get("hint", "0")))[0])
		await p.click_choice(["order:quality"])
	_ok("SO1", asks[0] < asks[1] and asks[1] < asks[2] and days[0] < days[1] and days[1] < days[2], "better work is dearer and takes longer", "%s coppers, %s days" % [str(asks), str(days)])
	var piece0 := String(_row("order:piece").get("text", ""))
	await p.click_choice(["order:piece"])
	_ok("SO1", String(_row("order:piece").get("text", "")) != piece0, "another piece may be chosen", "%s, %s" % [piece0, _row("order:piece").get("text", "")])
	await p.click_choice(["order:piece"])
	await p.click_choice(["order:piece"])           # round to the knife again
	await p.click_choice(["order:quality"])         # good work
	var nums := _numbers(String(_row("order:place").get("text", "")))
	var price := int(nums[0])
	var dep := int(nums[1])
	var c0 := p.purse()
	var had := led.list_items(slot).size()
	await p.click_choice(["order:place"])
	var placed := _sc()._tick(p.v.session)
	_ok("SO2", p.purse() == c0 - dep and dep < price and dep > 0, "part is paid at the order", "%d of %d; purse %d->%d; %s" % [dep, price, c0, p.purse(), p.read_card().get("notice", "")])
	var row := _row("order:take:")
	_ok("SO2", not row.is_empty() and not bool(row.get("on", true)) and led.list_items(slot).size() == had, "it is on the card, and not to be had yet", str(row))
	var oid := int(String(row.get("id", "x:y:0")).get_slice(":", 2))
	var early: Dictionary = p.v.session.submit_sim_command(slot, &"station_collect", {"station": "forge", "order_id": oid}).get("result", {})
	_ok("SO2", String(early.get("error", "")) == "not ready" and p.purse() == c0 - dep, "asked for too soon, the smith keeps it and takes nothing", str(early))
	var page: Dictionary = p.v.session.submit_sim_command(slot, &"m13_collect_commission", {"commission_id": oid})
	_ok("SO2", not bool(page.get("ok", true)) and led.list_items(slot).size() == had, "the ledger's page cannot fetch it from afar", str(page.get("result", page)).left(160))

	# ---- saved, loaded, and its days
	await p.close_all()
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_smith_order.rlmsav")
	var book := RealmRng.canonical_json(_sc().orders_of(p.v.session, slot))
	await p.press(&"quick_save")
	await p.frames(4)
	await _forge_card()
	await p.click_choice(["order:open"])
	await p.click_choice(["order:place"])
	var two := _sc().orders_of(p.v.session, slot).size()
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(20)
	led = p.v.session.m9_world.item_ledger
	_ok("SO3", two == 2 and RealmRng.canonical_json(_sc().orders_of(p.v.session, slot)) == book and p.purse() == c0 - dep, "saved and loaded, the order stands as it was", "%s" % book.left(300))
	for _i in 6:
		if StationCraft.order_wait(p.v.session, _sc().orders_of(p.v.session, slot)[0]) == 0:
			break
		await p.sleep_flagon()
		ValleyOrientation.pass_minutes(p.v, 14 * 60)       # the day, till the rooms are let again
		await p.frames(30)
	await p.sleep_flagon()                                  # and a night more: it waits
	await _forge_card()
	row = _row("order:take:")
	var now := _sc()._tick(p.v.session)
	_ok("SO3", bool(row.get("on", false)) and _in_its_time(placed, now, days[1]), "its days over, it waits on his shelf", "%d minutes; %s" % [now - placed, str(row)])
	var c1 := p.purse()
	had = led.list_items(slot).size()
	await p.click_choice(["order:take:"])
	var res: Dictionary = _sc().last_by_slot.get(slot, {})
	var it: ItemModel = led.get_item(slot, int(res.get("item_id", 0)))
	_ok("SO4", it != null and p.purse() == c1 - (price - dep) and led.list_items(slot).size() == had + 1 and it.maker_name == "Orin Hartley" and not it.is_stolen(), "the rest paid, it is his, and the smith's name is on it",
		"purse %d->%d; %s" % [c1, p.purse(), p.read_card().get("notice", "")])
	var again: Dictionary = p.v.session.submit_sim_command(slot, &"station_collect", {"station": "forge", "order_id": oid}).get("result", {})
	_ok("SO4", _row("order:take:").is_empty() and not bool(again.get("ok", true)) and led.list_items(slot).size() == had + 1, "it is fetched once", str(again))

	# ---- dearer than his own, and no trade
	var own: Dictionary = await _own_knife()
	var fair := StationCraft.fair_value(it) if it != null else 0
	var shop := floori(float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * 1.6)          # a shop in the dearest town of the band
	_ok("SO5", price > int(own.get("paid", 1 << 30)) and price > fair and price > shop, "it is dearer than his own work and than anyone will pay for it", "price %d; his own cost him %s; fair %d, a shop %d" % [price, str(own), fair, shop])
	var best := _sc().best_piece(p.v.session, slot, "forge")
	_ok("SO5", best == null or best.maker_name != "Orin Hartley", "the smith is not offered his own piece as your work")

	# ---- the planted fault
	await _forge_card()
	await p.click_choice(["order:open"])
	await p.click_choice(["order:place"])
	var o: Dictionary = _sc().orders_of(p.v.session, slot)[0]
	var t0 := _sc()._tick(p.v.session)
	(StationCraft._commissions(p.v.session, slot)._slots[slot]["commissions"][int(o["commission_id"])] as Dictionary)["ready_tick"] = t0      # the fault: no days
	await _forge_card()
	var got := await p.click_choice(["order:take:"])
	_ok("SO6", got != "" and not _in_its_time(t0, _sc()._tick(p.v.session), days[1]), "planted: a piece handed over at once is caught", got)
	print("W SMITH ORDER: %d passed, %d failed" % [_passed, _failed])
	p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)


## A knife by his own hand, the simple way: {paid: what the lot cost him, quality01}.
func _own_knife() -> Dictionary:
	await _forge_card()
	var c := p.purse()
	await p.click_choice(["buy"])
	var paid := c - p.purse()
	await p.click_choice(["make"])
	var r: Dictionary = _sc().last_by_slot.get(p.v.local_slot, {})
	return {"paid": paid, "quality01": r.get("quality01", 0.0)}
