extends SceneTree
## Cloud W ledger, X's law lane (INBOX_W 09:15 ET): the wares lifted from a stall are ItemLedger goods stacks with the
## `stolen` mark (src "x_law"), not UnderworldSim items_by_slot. Played from New Journey by player commands (walk,
## face, E, card buttons, F5/F9); the watch's hold, an old save and the fence's laundering are reached through the
## law's own calls where the walk would take a game day.
##   WL0  New Journey boots the valley with the law and the one inventory in it
##   WL1  a night at the Flagon runs the clock to the morning
##   WL2  a market stall opens (its keeper behind it)
##   WL3  lifting from it puts one ware in the ledger, marked stolen, src x_law; the old store stays empty
##   WL4  the Crime page counts the ledger's stolen goods (UnderworldSim.hot_item_count)
##   WL5  offered at the honest stall, the stolen ware is refused by its mark and stays in the pack
##   WL6  quick save (F5) and quick load (F9) keep the ware and its mark
##   WL7  locked up, the watch takes the wares out of the ledger; a save mid-sentence keeps the hold; let out, his own
##        ware comes back and the stolen ones stay with the watch (cloud Z, QA audit 3: given back, theft paid; until
##        then this check wanted them back with their mark)
##   WL8  an old save (UnderworldSim items, a sentence's held_items) moves into the ledger once; the old place is empty
##   WL9  the fence launders one ware: it leaves the pack while he works, and comes back without the mark
##   WL10 after dark the fence buys the stolen wares from the ledger at his cut
##   WL11 the honest stall buys the laundered (unmarked) ware
##   WL12 PLANTED FAULT: a stack whose mark was stripped (or a ware left in the old store) is caught by the gates' reader
##   WL13 zero script errors (checked last)
##   godot --headless --path game --script res://tests/w_ledger/test_w_ledger_law.gd   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func life() -> ValleyLawLife:
	return ValleyLawLife.of(v)


func led() -> ItemLedger:
	return v.session.m9_world.item_ledger


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func purse() -> int:
	return v.session.surfaces.coin_of(slot)


func dp() -> ValleyDeedsPresenter:
	return v._deeds_presenter()


## The wares in the ledger: {stolen, honest, src_ok} (src_ok: every stolen stack says it came from the law lane).
func wares(container := "") -> Dictionary:
	var out := {"stolen": 0, "honest": 0, "src_ok": true}
	for r: Dictionary in led().goods_rows(slot, container):
		if String(r.get("id", "")) != ValleyLaw.GOODS_ID:
			continue
		if bool(r.get("stolen", false)):
			out.stolen = int(out.stolen) + int(r.count)
			out.src_ok = bool(out.src_ok) and String(r.get("src", "")) == ValleyLaw.GOODS_SRC
		else:
			out.honest = int(out.honest) + int(r.count)
	return out


func old_store() -> Dictionary:
	return v.session.hub_cc.underworld.items_by_slot.get(slot, {})


## The gates' reader: `n` stolen wares carried, each marked, none left in the old store.
func _marks_ok(n: int) -> bool:
	var w := wares()
	return int(w.stolen) == n and bool(w.src_ok) and old_store().is_empty() and law().stolen_goods(slot).size() == n


func _press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _walk_use(at: Vector3, stop := 1.0) -> String:
	await LJ.walk_to(self, v, at, stop)
	await _frames(1)
	var p := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	return p


## A night at the Sunken Flagon: a few steps out from its door, E, and the Flagon's question answered.
func _rest() -> int:
	if dp().is_card_open():
		dp().close_card()
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var t0 := tick()
	# A room costs money: when the purse is short the player works a forge shift first, as a player would.
	if purse() < int(v.session.surfaces.room_rate(&"sunken_flagon")):
		await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
		await LJ.press(self, v, &"interact")
		await _frames(2)
		LJ.take_shift(v)          # the smith asks first
		await _frames(4)
	# 2 m out from the door, facing out (E acts only under the rest's words: QA audit 1 item 3).
	await LJ.walk_to(self, v, door + od * 2.0, 0.0)
	LJ.face(v, door + od * 9.0)
	await _frames(2)
	print("  rest: prompt '%s', purse %d" % [LJ.prompt(v), purse()])
	await LJ.press(self, v, &"interact")
	await LJ.answer_inn(self, v)
	await _frames(3)
	if tick() == t0:
		print("  rest: he did not sleep: %s; card %s" % [v.hud._status_toast_lbl.text, str(LJ.card_ids(v))])
	return tick() - t0


## Waits for a manned stall `want` accepts (score >= 0, best first). {i, front, keeper, obs} or {}.
func _manned_stall(want: Callable, timeout_s := 700.0) -> Dictionary:      # the day must come round to the stalls' hours, by the living clock
	var t0 := Time.get_ticks_msec()
	var seen := {}
	while float(Time.get_ticks_msec() - t0) / 1000.0 < timeout_s:
		var mod := life().minute_of_day(v)
		if mod < 7 * 60 + 40 or mod >= 17 * 60:
			await _frames(10)
			continue
		var obs: Array = dp().observers()
		var y := v.player_actor.global_position.y
		var places: Object = v.ai_director.residents.get(&"places")
		var n := int(places.call(&"anchor_count", "market", "stall_front"))
		var best := {}
		for i in n:
			var front := dp().stall_front_at(i, y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0 or int(v.session.deeds.store.persons[keeper].wealth) < 4 * 65536:
				continue
			var row := {"i": i, "front": front, "keeper": keeper, "obs": obs}
			var sc: float = want.call(row)
			if sc >= 0.0 and (best.is_empty() or sc > float(best.score)):
				row["score"] = sc
				best = row
		if not best.is_empty():
			if int(seen.get("i", -1)) == int(best.i) and int(seen.get("keeper", 0)) == int(best.keeper):
				return best
			seen = best
		await _frames(30)
	return {}


static func _near(st: Dictionary, r: float) -> int:
	var n := 0
	for o: Dictionary in st.obs:
		if int(o.id) != int(st.keeper) and Vector2(o.pos.x - st.front.x, o.pos.z - st.front.z).length() <= r:
			n += 1
	return n


## Walks to the stall, faces its keeper, E, and presses `choice` on the stall card. True when pressed.
func _at_stall(st: Dictionary, choice: String) -> bool:
	var kp: Vector3 = st.front
	for o: Dictionary in dp().observers():
		if int(o.id) == int(st.keeper):
			kp = o.pos
	await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
	LJ.face(v, kp)
	await _frames(1)
	await LJ.press(self, v, &"interact")
	await _frames(1)
	if not (choice in LJ.card_ids(v)):
		print("  stall card: %s, prompt '%s'" % [str(LJ.card_ids(v)), LJ.prompt(v)])
		dp().close_card()
		return false
	return await _press_card(choice)


## Closes whatever card the watch or a stall left open (the arrest card when a theft was seen: walk away from it).
func _clear_cards() -> void:
	if dp().is_card_open():
		dp().close_card()
	await _frames(2)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var j: Dictionary = await LJ.begin(self, "w_ledger_law")
	v = j.get("v")
	if not _gate("WL0", bool(j.get("ok", false)) and law() != null and v.session.m9_world != null and led() != null,
			"New Journey boots the valley with the law and the one inventory in it", String(j.get("error", ""))):
		await _end(j)
		return
	slot = v.local_slot
	await _frames(4)

	# ---- WL1-WL3: morning, a stall, a theft ----
	var slept := await _rest()
	_gate("WL1", slept >= 6 * 60, "a night at the Flagon runs the clock on", "%d min" % slept)
	var st := await _manned_stall(func(r: Dictionary) -> float: return 100.0 - float(_near(r, 10.0)))
	if not _gate("WL2", not st.is_empty(), "a market stall opens with its keeper behind it", "stall %s" % str(st.get("i", -1))):
		await _end(j)
		return
	var w0 := wares()
	var lifted := await _at_stall(st, "steal")
	await _clear_cards()
	var w3 := wares()
	_gate("WL3", lifted and int(w3.stolen) == int(w0.stolen) + 1 and bool(w3.src_ok) and _marks_ok(int(w3.stolen)),
		"lifting from a stall puts one ware in the ledger, marked stolen (src x_law); the old store stays empty",
		"stolen %d -> %d, src_ok %s, old store %d" % [int(w0.stolen), int(w3.stolen), str(w3.src_ok), old_store().size()])
	_gate("WL4", v.session.hub_cc.underworld.hot_item_count(slot) == int(w3.stolen) and v.session.hub_cc.underworld.item_ledger == led(),
		"the Crime page counts the ledger's stolen goods", "hot %d" % v.session.hub_cc.underworld.hot_item_count(slot))

	# ---- WL5: the honest stall reads the mark ----
	var c5 := purse()
	ValleyRegard.planted_blind = true      # this is of the mark on the ware: a keeper who knew him wanted would not trade at all (SP S26)
	var offered := await _at_stall(st, "offer_goods")
	ValleyRegard.planted_blind = false
	await _clear_cards()
	var tx: Array = v.session.hub_cc.underworld.ledger_by_slot.get(slot, [])
	var last_tx: Dictionary = tx[-1] if not tx.is_empty() else {}
	_gate("WL5", offered and String(last_tx.get("reason", "")) == "stolen_goods_rejected" and _marks_ok(int(w3.stolen)) and purse() == c5,
		"the honest stall refuses the stolen ware by its mark; it stays in the pack", "%s, purse %d -> %d" % [String(last_tx.get("kind", "")), c5, purse()])

	# ---- WL6: F5 / F9 ----
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	var w6 := wares()
	_gate("WL6", int(w6.stolen) == int(w3.stolen) and bool(w6.src_ok) and _marks_ok(int(w3.stolen)),
		"quick save and quick load keep the ware and its stolen mark", "stolen %d src_ok %s" % [int(w6.stolen), str(w6.src_ok)])

	# ---- WL7: the watch's hold ----
	var n7 := int(wares().stolen)
	led().add_goods(slot, ValleyLaw.GOODS_ID, 1, {"src": ValleyLaw.GOODS_SRC})      # one honest ware beside them
	var s7 := law().start_sentence(slot, ValleyLaw.SENTENCE_MIN_H, "on the test's word")
	var taken := int(wares().stolen) == 0 and law().held_count(slot) == n7 + 1
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	var kept := law().serving(slot) and law().held_count(slot) == n7 + 1 and int(wares().stolen) == 0
	var rel := law().release(slot, true)
	await _frames(4)
	_gate("WL7", bool(s7.get("ok", false)) and taken and kept and n7 > 0 and int(rel.get("items_back", -1)) == 1 and int(rel.get("items_kept", -1)) == n7
		and int(wares().honest) == 1 and _marks_ok(0),
		"locked up, the watch takes the wares out of the ledger, a save keeps the hold, let out his own comes back and the stolen stay",
		"held %d taken %s kept %s back %d stay %d" % [n7, str(taken), str(kept), int(rel.get("items_back", -1)), int(rel.get("items_kept", -1))])
	led().take_goods(slot, ValleyLaw.GOODS_ID, 1)

	# ---- WL8: an old save moves into the ledger once ----
	var old_item := {"item_id": "lifted_77", "name": "wares from Old Tam's stall", "base_value_cp": 30, "stolen": true,
		"stolen_from": "Old Tam", "stolen_tick": 100, "notoriety": 0.35, "laundered": false, "provenance_hidden": {}, "history": []}
	var page: Dictionary = v.session.hub_cc.to_save_dict()
	((page["crim_slots"] as Dictionary)[str(slot)]["underworld"] as Dictionary)["items"] = {"lifted_77": old_item}
	var lr: Dictionary = v.session.hub_cc.from_save_dict(page)      # the CRIM page's own loader (ValleyPeopleSave.apply_hub)
	var in_old := old_store().size()
	var n8 := int(wares().stolen)
	var moved := law().stolen_goods(slot).size()
	var pl: Dictionary = law().to_dict(slot)
	pl["sentence"] = {"start_tick": tick(), "release_tick": tick() + 60, "hours": 1, "reason": "an old save", "cause": 0, "held_inv": {},
		"held_items": [old_item.duplicate(true)]}
	var lr2 := law().from_dict(slot, JSON.parse_string(JSON.stringify(pl)))
	var held8 := law().held_count(slot)
	law().release(slot, true)
	_gate("WL8", bool(lr.get("ok", false)) and in_old == 1 and moved == n8 + 1 and bool(lr2.get("ok", false)) and held8 == 1 and _marks_ok(n8 + 1)
		and not JSON.stringify(law().to_dict(slot)).contains("held_items"),
		"an old save's underworld items and held_items move into the ledger once; the old place is empty",
		"load %s, old store %d -> %d, stolen %d -> %d, held %d" % [String(lr.get("error", "ok")), in_old, old_store().size(), n8, int(wares().stolen), held8])

	# ---- WL9-WL10: the fence after dark ----
	led().add_goods(slot, ValleyLaw.GOODS_ID, 2, {"stolen": true, "src": ValleyLaw.GOODS_SRC})      # another day's lifting
	var fence_at: Vector3 = life().places(v).fence
	await _walk_use(fence_at, 1.2)
	if life().card_kind() == "alley":
		await _press_card("wait_dark")
		await LJ.press(self, v, &"interact")
		await _frames(2)
	var at_fence := life().card_kind() == "fence" and life().fence_here(v)
	var n9 := int(wares().stolen)
	# Cloud X: by his card, as a player does it. PLANTED: with an empty purse the row is shut and says what you have.
	var had9 := purse()
	v.session.surfaces.credit_coin(slot, -had9)
	life().open_fence(v)
	var shut9 := not await _press_card("launder")
	v.session.surfaces.credit_coin(slot, had9)
	life().open_fence(v)
	var l9 := {"ok": shut9 and await _press_card("launder"), "error": "shut %s, '%s'" % [str(shut9), life().last_line]}
	var w9 := wares()
	_gate("WL9", at_fence and bool(l9.get("ok", false)) and int(w9.stolen) == n9 - 1 and old_store().is_empty()
		and (v.session.hub_cc.underworld.launder_jobs_by_slot.get(slot, {}) as Dictionary).size() == 1,
		"the fence takes one ware to launder: out of the pack while he works", "%s stolen %d -> %d" % [str(l9.get("error", "")), n9, int(w9.stolen)])
	await _walk_use(fence_at, 1.2)
	var q := law().fence_quote(slot)
	var c10 := purse()
	await _press_card("fence_sell")
	_gate("WL10", int(wares().stolen) == 0 and law().stolen_goods(slot).is_empty() and q > 0 and purse() > c10 and purse() - c10 <= q and old_store().is_empty(),
		"the fence buys the stolen wares from the ledger at his cut (heat rises sale by sale)", "paid %d of quote %d, '%s'" % [purse() - c10, q, life().last_line])
	await _clear_cards()

	# ---- WL11: laundered, the mark is gone and the honest stall buys ----
	ValleyLawLife.pass_minutes(v, 90)                       # he said an hour (the Chronicle counts whole ones)
	await _walk_use(fence_at, 1.2)
	var said11 := "%s %s at tick %d of %s" % [life().card_kind(), str(LJ.card_ids(v)), law().now_tick(), str(v.session.hub_cc.underworld.launder_jobs_by_slot.get(slot, {}).values().map(func(x: Dictionary) -> int: return int(x["ready_tick"])))]
	var col := {"ok": await _press_card("launder_collect")}
	await _clear_cards()
	# The keeper robbed first may have counted his till meanwhile and named him: the Flagon lets a wanted man no room.
	# What he owes the law is not this test's: it is answered here by code.
	if law().refuses_rest(slot):
		law().answer_charges(slot, law().open_charges(slot))
	if await _rest() == 0 and LJ.card_ids(v).has("arrest:pay"):      # the watch has just found him at the Flagon's door
		law().answer_charges(slot, law().open_charges(slot))
		await _clear_cards()
		await _rest()
	var w11 := wares()
	var c11 := purse()
	var st11 := await _manned_stall(func(r: Dictionary) -> float: return 100.0 - float(_near(r, 10.0)))
	var sold := not st11.is_empty() and await _at_stall(st11, "offer_goods")
	said11 += "; stall %s at %d, sold %s: %s" % [str(st11.get("i", "none")), posmod(tick(), 1440), str(sold), v.hud._status_toast_lbl.text]
	await _clear_cards()
	_gate("WL11", bool(col.get("ok", false)) and int(w11.honest) == 1 and int(w11.stolen) == 0 and sold and int(wares().honest) == 0 and purse() > c11,
		"collected from the fence the ware has no mark, and the honest stall buys it", "honest %d, purse %d -> %d, at %02d:%02d stall %s, offered %s, collected %s, '%s'" % [int(w11.honest), c11, purse(), life().minute_of_day(v) / 60, life().minute_of_day(v) % 60, str(st11.keys()), sold, str(col.get("error", "ok")), v.hud._status_toast_lbl.text.left(120)])

	# ---- WL12: PLANTED FAULT ----
	led().add_goods(slot, ValleyLaw.GOODS_ID, 1, {"src": ValleyLaw.GOODS_SRC})    # a lifted ware whose mark was stripped
	var caught_strip := not _marks_ok(1)
	led().take_goods(slot, ValleyLaw.GOODS_ID, 1, "", 0)
	led().add_goods(slot, ValleyLaw.GOODS_ID, 1, {"stolen": true, "src": ValleyLaw.GOODS_SRC})
	v.session.hub_cc.underworld.register_item(slot, {"item_id": "lifted_99", "name": "wares", "base_value_cp": 30, "stolen": true})
	var caught_second := not _marks_ok(1)                  # the old store holds a second copy until the law sweeps it
	law().cc(slot)
	_gate("WL12", caught_strip and caught_second and _marks_ok(2),
		"PLANTED FAULT: a stripped mark and a ware left in the old store are caught; the sweep moves the latter once",
		"strip %s second %s, after sweep stolen %d" % [str(caught_strip), str(caught_second), int(wares().stolen)])
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	_gate("WL13", errs == 0, "zero script errors", "errors=%d %s" % [errs, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("W LEDGER LAW: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
