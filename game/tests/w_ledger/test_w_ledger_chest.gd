extends SceneTree
## Cloud W ledger, the house chest (X property): a house's chest is the owner's ItemLedger AWAY container
## (`storage_chest_id`); PropertyDeeds.stash_deposit / stash_withdraw move goods between the pack and it (a transfer,
## not a copy), money moves out of and back into the one purse, unique items go by the ledger's put_away / take_up,
## and the deed's old `stash` Dictionary holds nothing while a ledger is bound (an old save's stash migrates once).
## From New Journey, by player commands where there are some (walk, face, the interact key, the card's buttons, the
## wait key, quick save F5 / quick load F9); the purchase money and the grain are credited by code (CH1).
##   CH0  New Journey boots the valley; the deeds are bound to the slot's ItemLedger
##   CH1  the house is bought at its door (the price credited by code, as test_life_property's days of work)
##   CH2  the chest card offers the carried grain; three presses put three grain in: the pack has 2, the chest 3,
##        the one purse's goods (ValleySurfaces) 2, and the load drops by the three's weight (they weigh nothing there)
##   CH3  money: 10 leave the purse and lie in the chest; the deed's `stash` Dictionary is empty (no second count)
##   CH4  a unique item put in the chest leaves the carried items and the load (ledger put_away)
##   CH5  planted faults: a stranger's slot and a put of more than is carried are refused and change nothing
##   CH6  a night in the house's bed, then F5 / F9: the chest's grain, money and item are still there, the pack's too
##   CH7  taken out again by the card (three grain, the money) and take_up for the item: the pack is whole, the chest empty
##   CH8  an old save's stash ({"good:iron": 4, "money_cp": 7}) loads into the chest container once, and saves empty
##   CH9  losing the house (the slot leaves the deeds) empties its chest out of the ledger (bare model)
## Run: godot --headless --path game --script res://tests/w_ledger/test_w_ledger_chest.gd   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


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


func _go_door(v: LivingValley, hs: Dictionary) -> void:
	await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


func _use(v: LivingValley) -> void:
	await LJ.press(self, v, &"interact")
	await _frames(2)


func _card(v: LivingValley, id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _wait_for_night(v: LivingValley) -> void:
	var guard := 0
	while not ValleyOrientation.may_sleep(v) and guard < 14:
		guard += 1
		for pressed: bool in [true, false]:
			var ev := InputEventAction.new()
			ev.action = &"rest_wait"
			ev.pressed = pressed
			Input.parse_input_event(ev)
			await _frames(2)
		var ids := LJ.card_ids(v)
		if not (ids.has("wait_dusk") or ids.has("wait_hour")):
			break
		await _card(v, "wait_dusk" if ids.has("wait_dusk") else "wait_hour")


func _led(v: LivingValley) -> ItemLedger:
	return v.session.m9_world.item_ledger


func _load(led: ItemLedger, slot: int) -> float:
	return float(led.slot_state(slot).get("encumbrance_kg", 0.0))


func _carried_ids(led: ItemLedger, slot: int) -> Array[int]:
	var out: Array[int] = []
	for it: ItemModel in led.list_items(slot):
		out.append(int(it.item_id))
	return out


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "w_ledger_chest")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("CH0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await _frames(4)
	var slot := v.local_slot
	var homes := ValleyHomes.of(v.session)
	var east := homes.house("cottage_e")
	var bid := int(east.get("bid", 0))
	var book := homes.deeds_book()
	var led := _led(v)
	_gate("CH0", book != null and led != null and book.item_ledger == led and book.properties.has(bid),
		"New Journey boots; the deeds are bound to the slot's ItemLedger", "bid=%d" % bid)
	if book == null or led == null or east.is_empty():
		await _end(j)
		return
	var cid := String(book.properties[bid]["storage_chest_id"])

	# CH1: the price (code), the purchase at the door (player).
	v.session.surfaces.credit_coin(slot, 400)
	v.session.surfaces.credit_goods(slot, &"grain", 5)
	v.session.purse.reconcile(slot)
	await _go_door(v, east)
	await _use(v)
	await _card(v, "home_buy")
	_gate("CH1", homes.owner_of(bid) == slot and led.goods_count(slot, "grain") == 5,
		"the house is bought at its door; five grain are carried", "owner=%d grain=%d" % [homes.owner_of(bid), led.goods_count(slot, "grain")])

	# CH2: three grain into the chest by the card.
	await _use(v)
	await _card(v, "home_chest")
	var ids := LJ.card_ids(v)
	var kg0 := _load(led, slot)
	for _i in 3:
		await _card(v, "chest_put:grain")
	var kg1 := _load(led, slot)
	var unit := 0.5
	for r: Dictionary in led.goods_rows(slot, cid):
		if String(r["id"]) == "grain":
			unit = float(r.get("unit_kg", 0.5))
	_gate("CH2", ids.has("chest_put:grain") and led.goods_count(slot, "grain") == 2 and led.goods_count(slot, "grain", cid) == 3
		and v.session.surfaces.goods_of(slot, &"grain") == 2 and absf((kg0 - kg1) - 3.0 * unit) < 0.011
		and int(homes.stash_of(slot, bid).get(ValleyHomes.GOOD_PREFIX + "grain", 0)) == 3,
		"three grain move from the pack into the chest and weigh nothing there",
		"pack=%d chest=%d surfaces=%d load %.2f -> %.2f" % [led.goods_count(slot, "grain"), led.goods_count(slot, "grain", cid),
			v.session.surfaces.goods_of(slot, &"grain"), kg0, kg1])

	# CH3: money.
	var p3 := homes.purse_of(slot)
	await _card(v, "chest_put_money")
	var raw_stash: Dictionary = book.properties[bid]["stash"]
	_gate("CH3", homes.purse_of(slot) == p3 - 10 and led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid) == 10
		and int(led.slot_state(slot)["coin"]) == p3 - 10 and raw_stash.is_empty(),
		"10 leave the purse into the chest; the deed's stash Dictionary holds nothing",
		"purse %d -> %d chest=%d stash=%s" % [p3, homes.purse_of(slot), led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid), str(raw_stash)])
	await _card(v, "chest_back")
	await _card(v, "home_leave")

	# CH4: a unique item.
	var item_id := 0
	for it: ItemModel in led.list_items(slot):
		var worn := false
		for ek: String in (led.slot_state(slot)["equipment"] as Dictionary):
			if int(led.slot_state(slot)["equipment"][ek]) == int(it.item_id):
				worn = true
		if not worn:
			item_id = int(it.item_id)
			break
	if item_id == 0 and not led.list_items(slot).is_empty():
		item_id = int(led.list_items(slot)[0].item_id)
	var kg4 := _load(led, slot)
	var r4 := book.stash_put_item(slot, bid, item_id)
	_gate("CH4", item_id != 0 and bool(r4.get("ok", false)) and led.is_away(slot, item_id) and not _carried_ids(led, slot).has(item_id)
		and _load(led, slot) < kg4 and book.stash_items(bid).size() == 1,
		"a unique item put in the chest leaves the carried items and the load", "item=%d r=%s load %.2f -> %.2f" % [item_id, str(r4), kg4, _load(led, slot)])

	# CH5: planted faults.
	var h5 := led.slot_hash(slot)
	var stranger := book.stash_deposit(slot + 1, bid, "grain", 1)
	var too_many := book.stash_deposit(slot, bid, "grain", 3)
	var too_much_out := book.stash_withdraw(slot, bid, "grain", 4)
	_gate("CH5", not bool(stranger.get("ok", true)) and String(too_many.get("error", "")) == "stash_short_carried"
		and String(too_much_out.get("error", "")) == "stash_short" and led.slot_hash(slot) == h5,
		"planted faults: a stranger, a put of more than is carried, a take of more than lies there: refused, nothing changes",
		"%s / %s / %s" % [str(stranger.get("error", "")), str(too_many.get("error", "")), str(too_much_out.get("error", ""))])

	# CH6: sleep, F5 / F9.
	await _wait_for_night(v)
	await _go_door(v, east)
	await _use(v)
	var t0 := int(v.session.chronicle.get_tick())
	await _card(v, "home_rest")
	var slept := int(v.session.chronicle.get_tick()) > t0
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	homes = ValleyHomes.of(v.session)
	book = homes.deeds_book()
	led = _led(v)
	_gate("CH6", slept and book.item_ledger == led and led.goods_count(slot, "grain", cid) == 3 and led.goods_count(slot, "grain") == 2
		and led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid) == 10 and led.is_away(slot, item_id)
		and v.session.surfaces.goods_of(slot, &"grain") == 2 and (book.properties[bid]["stash"] as Dictionary).is_empty(),
		"a night in the bed, F5 / F9: the chest keeps its grain, money and item; the pack keeps its two",
		"slept=%s chest grain=%d money=%d pack grain=%d away=%s" % [str(slept), led.goods_count(slot, "grain", cid),
			led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid), led.goods_count(slot, "grain"), str(led.is_away(slot, item_id))])

	# CH7: take them out again.
	await _go_door(v, east)
	await _use(v)
	await _card(v, "home_chest")
	var p7 := homes.purse_of(slot)
	for _i in 3:
		await _card(v, "chest_take:grain")
	await _card(v, "chest_take_money")
	var r7 := book.stash_take_item(slot, bid, item_id)
	_gate("CH7", led.goods_count(slot, "grain") == 5 and v.session.surfaces.goods_of(slot, &"grain") == 5
		and homes.purse_of(slot) == p7 + 10 and homes.stash_of(slot, bid).is_empty() and bool(r7.get("ok", false))
		and _carried_ids(led, slot).has(item_id) and not led.is_away(slot, item_id),
		"taken out by the card: five grain carried, the money back in the purse, the item carried, the chest empty",
		"grain=%d purse %d -> %d chest=%s" % [led.goods_count(slot, "grain"), p7, homes.purse_of(slot), str(homes.stash_of(slot, bid))])
	await _card(v, "chest_back")
	await _card(v, "home_leave")

	# CH8: an old save's stash.
	var sd := book.to_slot_save_dict(slot)
	((sd["owned_deeds"] as Dictionary)[str(bid)] as Dictionary)["stash"] = {"good:iron": 4, "money_cp": 7}
	var lr := book.from_slot_save_dict(slot, sd)
	var moved := book.migrate_stashes()
	var again := book.migrate_stashes()
	var sd2 := book.to_slot_save_dict(slot)
	_gate("CH8", bool(lr.get("ok", false)) and moved == 11 and again == 0 and led.goods_count(slot, "iron", cid) == 4
		and led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid) == 7
		and (((sd2["owned_deeds"] as Dictionary)[str(bid)] as Dictionary)["stash"] as Dictionary).is_empty()
		and int(homes.stash_of(slot, bid).get(ValleyHomes.GOOD_PREFIX + "iron", 0)) == 4,
		"an old save's stash moves into the chest container once and saves empty",
		"moved=%d again=%d iron=%d money=%d" % [moved, again, led.goods_count(slot, "iron", cid), led.goods_count(slot, PropertyDeeds.STASH_COIN_ID, cid)])

	_bare_loss()
	await _end(j)


## CH9 on a bare model: the slot leaves the deeds (the house is lost); the chest's goods and item leave the ledger.
func _bare_loss() -> void:
	var led := ItemLedger.new(CraftingData.new(), 7)
	led.join_player(0, 11, "Wren", "Belorgard", "hearthfolk", 50)
	var pd := PropertyDeeds.new()
	pd.register_slot(0, 5000)
	pd.bind_ledger(led)
	var bid := -1
	for k: Variant in pd.properties:
		if bool((pd.properties[k] as Dictionary).get("available_for_sale", false)) and int((pd.properties[k] as Dictionary).get("min_standing", 0)) <= 0:
			bid = int(k)
			break
	var bought := pd.purchase_property(0, bid, 100, 0) if bid >= 0 else {}
	led.add_goods(0, "cloth", 4)
	var dep := pd.stash_deposit(0, bid, "cloth", 4)
	var cid := String(pd.properties[bid]["storage_chest_id"]) if bid >= 0 else ""
	var in_chest := led.goods_count(0, "cloth", cid)
	pd.unregister_slot(0)
	_gate("CH9", bool(bought.get("ok", false)) and bool(dep.get("ok", false)) and in_chest == 4 and led.goods_count(0, "cloth", cid) == 0
		and led.goods_count(0, "cloth") == 0, "losing the house empties its chest out of the ledger",
		"bid=%d bought=%s chest %d -> %d" % [bid, str(bought.get("ok", false)), in_chest, led.goods_count(0, "cloth", cid)])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	await _frames(4)
	print("W LEDGER CHEST: %d/%d passed" % [checks - fails, checks])
	quit(fails)
