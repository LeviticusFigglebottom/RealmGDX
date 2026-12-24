extends SceneTree
## Cloud W, INBOX_W 09:15 ET: one ledger for every thing owned, proved in one life played as a player plays it
## (New Journey -> "A Merchant's Life" by clicks, seed 11; walked, E and F5/F9 by input, card buttons clicked):
##   J1  BUY     a good bought at a stall is a ledger stack, and the purse counts the same number
##   J2  GATHER  herbs picked at the glade are ledger goods
##   J3  FISH    a rod is bought and a fish landed: a ledger thing and a ledger stack
##   J4  STEAL   wares lifted from a stall are ledger goods with the stolen mark
##   J5  HOUSE   a house bought at its door
##   J6  AWAY    one of each kind (market good, herb, stolen ware, the rod) put in its chest by the card: each leaves
##               the pack, none is lost or doubled, the ware keeps its mark, the pack grows lighter
##   J7  KEEP    a night in the house's bed, F5, F9: pack and chest are the same, stack for stack
##   J8  BACK    taken out by the card; the chest is empty and the pack whole again
##   J9  SELL    a carried good is sold at a stall: the ledger, the purse's goods and the money move together
##   J10 PLANTED a second copy of a good (the old way: put in the chest and still carried) is caught by the count
##   godot --headless --path game --script res://tests/w_ledger/test_w_one_ledger_journey.gd   (exit = failures)
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] [%s] %s%s" % ["PASS" if cond else "FAIL", gid, title, "" if d == "" else " -- " + d.left(700)])


func _led() -> ItemLedger:
	return p.v.session.m9_world.item_ledger


func _slot() -> int:
	return p.v.local_slot


func _sf() -> ValleySurfaces:
	return p.v.session.surfaces


func _dp() -> ValleyDeedsPresenter:
	return p.v._deeds_presenter()


## {good id (with "!" when stolen): count} in `cid` ("" = the pack), money left out.
func _goods(cid := "") -> Dictionary:
	var out := {}
	for r: Dictionary in _led().goods_rows(_slot(), cid):
		var k := String(r["id"]) + ("!" if bool(r.get("stolen", false)) else "")
		if String(r["id"]) != PropertyDeeds.STASH_COIN_ID:
			out[k] = int(out.get(k, 0)) + int(r["count"])
	return out


func _items(cid := "") -> Array[int]:
	var out: Array[int] = []
	for it: ItemModel in _led().list_items(_slot()) if cid == "" else _led().list_away(_slot(), cid):
		if cid != "" or not _led().is_away(_slot(), it.item_id):
			out.append(int(it.item_id))
	out.sort()
	return out


static func _sum(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k: Variant in b:
		out[k] = int(out.get(k, 0)) + int(b[k])
	return out


## The purse's market goods equal the ledger's honest stacks, good for good. "" when they do.
func _purse_fault() -> String:
	for g: StringName in ValleyPurse.GOODS:
		var a := _sf().goods_of(_slot(), g)
		var b := _led().goods_count(_slot(), String(g), "", 0)
		if a != b:
			return "%s: purse %d, ledger %d" % [g, a, b]
	return ""


func _stall_count() -> int:
	return int((_dp()._residents().get(&"places") as Object).call(&"anchor_count", "market", "stall_front"))


## Opens the first stall whose card has an enabled row that starts with `prefix`; the row's id, "" if none.
func _stall_row(prefix: String) -> String:
	for i in _stall_count():
		var places: Object = _dp()._residents().get(&"places")
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		await p.run_to(_dp().stall_front_at(i, 0.0))
		LJ.face(p.v, Vector3(vd.x, 0.0, vd.y))
		await p.frames(2)
		await p.press(&"interact")
		await p.frames(3)
		for c: Dictionary in p.read_card().get("choices", []):
			if String(c.id).begins_with(prefix) and bool(c.get("on", false)):
				return String(c.id)
		await p.close_all()
	return ""


## Passes the time until the stalls are kept.
func _to_market_hours() -> void:
	for _i in 16:
		if ValleyDeedsPresenter.stalls_kept_at(ValleyOrientation.visible_minute(p.v) - 45):
			return
		if ValleyOrientation.may_sleep(p.v):
			await p.sleep_flagon()
		else:
			await p.press(&"rest_wait")
			await p.frames(2)
			if await p.click_choice(["wait_hour", "wait_dusk"]) == "":
				await p.sleep_flagon()
			await p.close_all()


func _land_open(id: String) -> bool:
	var land := ValleyLand.of(p.v)
	var at := land.place_pos(id)
	var back := Vector3(0.0, 0.0, 1.2)
	for dir: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2), Vector3(-1.2, 0, 0)]:
		if absf(p.v.world.ground_y_at(at.x + dir.x, at.z + dir.z) - at.y) < 0.6:
			back = dir
			break
	await p.run_to(at + back)
	p.v.player_actor.face_yaw = atan2(-back.x, -back.z)
	await p.frames(3)
	await p.press(&"interact")
	await p.frames(2)
	return land.card_open()


func _land_click(id: String) -> Dictionary:
	var land := ValleyLand.of(p.v)
	var i := land.choice_index(id)
	var b := land.card().choice_button_at(i) if i >= 0 else null
	if b == null or b.disabled:
		return {}
	land.last_result = {}
	b.pressed.emit()
	await p.frames(2)
	return land.last_result


func _gather() -> int:
	var rec: Dictionary = ValleyGroundedProps.of(p.v).placed.get("herbalist_glade", {})
	if rec.is_empty():
		return 0
	var use: Vector3 = rec["use"]
	var fp: Rect2 = rec["footprint"]
	var mid := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
	var out := Vector3(use.x - mid.x, 0.0, use.z - mid.z)
	out = out.normalized() if out.length() > 0.05 else Vector3(0.0, 0.0, 1.0)
	await p.run_to(use + out * 1.5)
	LJ.face(p.v, use)
	await p.frames(2)
	var n0 := StationCraft.flora_count(p.v.session, _slot(), "herbs")
	var pr := p.v.interact_prompt()
	await p.press(&"interact")
	await p.frames(2)
	print("  glade: prompt '%s', site open %s '%s', %s" % [pr, p.v.is_wilderness_site_open(), p.v.wilderness_sites.active_site_id(), p.clock()])
	for i in 12:
		var b := p.v.wilderness_sites.get_action_button(i)
		if b != null and String(b.get_meta(&"choice_id", "")) == "gather_herbs" and not b.disabled:
			p.v.last_wilderness_receipt = {}
			b.pressed.emit()
			await p.frames(2)
			print("  glade: %s" % str(p.v.last_wilderness_receipt).left(300))
			break
	await p.frames(2)
	p.v.action_close_wilderness_site(false)
	await p.close_all()
	return StationCraft.flora_count(p.v.session, _slot(), "herbs") - n0


func _door(hs: Dictionary) -> void:
	await LJ.walk_to(self, p.v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(p.v, hs["door"] as Vector3)
	await physics_frame
	await LJ.press(self, p.v, &"interact")
	await p.frames(2)


## Presses the chest card's row `id`, turning its pages as a player would. False when no page has it.
func _chest(id: String) -> bool:
	for _i in 6:
		if LJ.press_card(p.v, id):
			await p.frames(2)
			return true
		if not LJ.press_card(p.v, "chest_more"):
			return false
		await p.frames(2)
	return false


func _run() -> void:
	p = QP.new(self, "w_one_ledger")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_gate("BOOT", false, "New Journey boots", b)
		_end()
		return
	await p.frames(10)
	var slot := _slot()

	# J1 BUY
	await _to_market_hours()
	var row := await _stall_row("buy:")
	if row == "":
		row = await _stall_row("buy")
	var g0 := _goods()
	var c0 := p.purse()
	await p.click_choice([row])
	await p.close_all()
	var g1 := _goods()
	_gate("J1", row != "" and g1 != g0 and p.purse() < c0 and _purse_fault() == "", "a good bought at a stall is in the one ledger",
		"%s: %s -> %s, purse %d -> %d %s" % [row, g0, g1, c0, p.purse(), _purse_fault()])

	# J4 STEAL (while the stalls are kept)
	var st := await _stall_row("steal")
	await p.click_choice([st])
	await p.close_all()
	var wares := _led().goods_count(slot, ValleyLaw.GOODS_ID, "", 1)
	_gate("J4", wares == 1 and p.v.session.hub_cc.underworld.items_by_slot.get(slot, {}).is_empty(),
		"a lifted ware is a ledger good with the stolen mark, and nowhere else", "wares %d" % wares)

	# J2 GATHER
	var got := await _gather()
	_gate("J2", got > 0, "herbs picked at the glade are ledger goods", _goods())

	# J3 FISH
	await _land_open("fishing")
	await _land_click("buy:rod")
	var land := ValleyLand.of(p.v)
	var meat0 := _led().goods_count(slot, "meat_fish")
	for _i in 30:
		if _led().goods_count(slot, "meat_fish") > meat0:
			break
		for _w in 600:
			var vt := p.v.player_actor.vitals
			if vt == null or (vt.stamina >= 10.0 and vt.winded <= 0.0):
				break
			await process_frame
		await _land_click("cast")
	await _land_click("leave")
	await p.close_all()
	var rod := land.tool_item(slot, "rod")
	_gate("J3", rod != null and _led().goods_count(slot, "meat_fish") > meat0 and _purse_fault() == "",
		"the rod is a ledger thing and the catch a ledger stack", "%s; %s" % [_goods(), _purse_fault()])

	# J5 HOUSE
	var homes := ValleyHomes.of(p.v.session)
	var hs := homes.house("cottage_e")
	var bid := int(hs.get("bid", 0))
	var price := int(hs.get("price", 200))
	if p.purse() < price:
		print("  NOTE: the purse %d is short of the house's %d: %d credited by code (days of work not played)" % [p.purse(), price, price - p.purse()])
		_sf().credit_coin(slot, price - p.purse() + 40)
		p.v.session.purse.reconcile(slot)
	# STAGED: the theft of J4, seen or not, is settled with the watch, and the town thinks of him as before it: this is of the
	# ledger, and a town that saw him steal sells him no house (why_standing_too_low).
	ValleyLaw.of(p.v.session).answer_all(slot)
	var reps: Dictionary = homes.call(&"_progression").faction_ledger._slots[slot]["settlements"]
	if reps.has(homes.hub_settlement_id()):
		reps[homes.hub_settlement_id()]["standing"] = maxi(0, int(reps[homes.hub_settlement_id()]["standing"]))
	await p.close_all()
	await _door(hs)
	var card5 := str(LJ.card_ids(p.v))
	LJ.press_card(p.v, "home_buy")
	await p.frames(3)
	_gate("J5", homes.owner_of(bid) == slot, "a house is bought at its door", "bid %d purse %d; card %s, prompt '%s'" % [bid, p.purse(), card5, LJ.prompt(p.v)])
	var cid := String(homes.deeds_book().properties[bid]["storage_chest_id"])

	# J6 AWAY
	await LJ.at_home(self, p.v, hs, "chest")
	await p.frames(2)
	var whole := _goods()
	var items0 := _items()
	var kg0 := float(_led().slot_state(slot)["encumbrance_kg"])
	var herb := ""
	var market := ""
	for k: String in whole:
		if herb == "" and StationCraft.is_flora_of("herbs", k):
			herb = k
		if market == "" and StringName(k) in ValleyPurse.GOODS and k != "meat_fish":
			market = k
	var put := [market, herb, ValleyLaw.GOODS_ID]
	var pressed: Array = []
	for id: String in put:
		pressed.append(await _chest("chest_put:" + id))
	pressed.append(await _chest("chest_put_item:%d" % (rod.item_id if rod != null else 0)))
	var in_chest := _goods(cid)
	_gate("J6", not false in pressed and _sum(_goods(), in_chest) == whole and int(in_chest.get(ValleyLaw.GOODS_ID + "!", 0)) == 1
		and in_chest.size() == 3 and _items(cid) == [rod.item_id] and not rod.item_id in _items() and not land.has_tool(slot, "rod")
		and float(_led().slot_state(slot)["encumbrance_kg"]) < kg0 and _purse_fault() == "",
		"a market good, a herb, the stolen ware and the rod go in the chest: moved, none lost or doubled",
		"pressed %s; pack %s; chest %s; %s" % [pressed, _goods(), in_chest, _purse_fault()])

	# J10 PLANTED
	_led().add_goods(slot, market, 1, {}, "")
	_gate("J10", _sum(_goods(), _goods(cid)) != whole, "planted: a good both carried and in the chest is caught by the count")
	_led().take_goods(slot, market, 1, "", 0)
	await p.close_all()

	# J7 KEEP
	for _i in 14:
		if ValleyOrientation.may_sleep(p.v):
			break
		await p.press(&"rest_wait")
		await p.frames(2)
		await p.click_choice(["wait_dusk", "wait_hour"])
		await p.close_all()
	var t0 := p.tick()
	await LJ.at_home(self, p.v, hs, "bed")
	await p.frames(6)
	var slept := p.tick() - t0
	await p.close_all()
	var pack7 := _led().goods_rows(slot)
	var chest7 := _led().goods_rows(slot, cid)
	var it7 := [_items(), _items(cid)]
	var saved := await p.quick_save_load()
	homes = ValleyHomes.of(p.v.session)
	_gate("J7", slept > 0 and _led().goods_rows(slot) == pack7 and _led().goods_rows(slot, cid) == chest7 and [_items(), _items(cid)] == it7
		and not chest7.is_empty() and _purse_fault() == "",
		"a night, F5 and F9 keep the pack and the chest, stack for stack", "slept %d; %s; %s" % [slept, saved, _purse_fault()])

	# J8 BACK
	await LJ.at_home(self, p.v, homes.house("cottage_e"), "chest")
	await p.frames(2)
	var before8 := _sum(_goods(), _goods(cid))
	pressed = []
	for id: String in put:
		pressed.append(await _chest("chest_take:" + id))
	pressed.append(await _chest("chest_take_item:%d" % rod.item_id))
	await p.close_all()
	_gate("J8", not false in pressed and _goods(cid).is_empty() and _items(cid).is_empty() and _goods() == before8 and _items() == items0
		and _led().goods_count(slot, ValleyLaw.GOODS_ID, "", 1) == 1 and ValleyLand.of(p.v).has_tool(slot, "rod"),
		"taken out again: the chest is empty, the pack whole, the ware still marked", "pressed %s; pack %s" % [pressed, _goods()])

	await LJ.out_of_house(self, p.v, homes.house("cottage_e"))
	# J9 SELL
	await _to_market_hours()
	var srow := await _stall_row("sell")
	var g9 := _goods()
	var c9 := p.purse()
	await p.click_choice([srow])
	await p.close_all()
	var n9 := 0
	for k: String in g9:
		n9 += int(g9[k]) - int(_goods().get(k, 0))
	_gate("J9", srow != "" and n9 >= 1 and p.purse() > c9 and _purse_fault() == "", "a carried good is sold at a stall out of the ledger",
		"%s: %d gone, purse %d -> %d %s" % [srow, n9, c9, p.purse(), _purse_fault()])
	_end()


func _end() -> void:
	print("W ONE LEDGER JOURNEY: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)
