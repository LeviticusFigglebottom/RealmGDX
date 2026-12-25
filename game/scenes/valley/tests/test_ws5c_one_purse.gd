extends SceneTree
## WS5c: WS5's money moves through the valley's one purse (docs/slice/ws5c/README.md), in the real LivingValley.
##   - FINE: a fresh traveller (120 cp) wanted for the granary's arson pays the fine F at the arrest card: the purse
##     falls by F on every one of ws7's six readings (ValleySurfaces, the item ledger, the property-deeds coin, the
##     Market, Inventory and Companions pages), the player's Person wealth in Belorgard's store follows it, and the
##     warrant closes for the whole watch.
##   - SHORT: with less than F in the purse the card shows "Pay the fine" disabled with words for the player, and
##     paying anyway leaves the purse and the warrant as they were (the guard says so).
##   - THEFT: coin lifted from a stall lands in the purse once (the keeper's loss), on every reading.
##   - GRAIN: a measure bought at the stall card costs the slate price from the purse and shows in the ledger; given
##     to the granary, it leaves the purse's goods and the ledger alike; with too little coin the stall says so.
##   - Zero script errors, zero orphan nodes.
##   godot --headless --path game --script res://scenes/valley/tests/test_ws5c_one_purse.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const E := preload("res://people/people_enums.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, p: Vector2) -> void:
	var y := float(lv.world.landscape.ground_y_at(p.x, p.y)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.y))


func _button(lv: LivingValley, id: String) -> Button:
	var card: Control = lv.hud_orchestrator.interaction_card
	if card == null:
		return null
	for i in 8:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


## ws7's six readings of the purse (test_ws7_economy._readings) plus the player's Person wealth in Belorgard's store.
func _readings(lv: LivingValley) -> Dictionary:
	var host := lv.hud_orchestrator.screens_host
	var sess := lv.session
	var slot := lv.local_slot
	host.market_screen.refresh()
	host.inventory_screen.refresh()
	host.companions_screen.refresh()
	var r := sess.purse.readings(slot)
	r["market"] = host.market_screen.get_player_coin()
	r["inventory"] = int(host.inventory_screen.get("_cached_coin"))
	r["companions"] = int(host.companions_screen.get("_cached_coin"))
	var pid := sess.deeds.person_of(slot)
	r["person"] = int(sess.deeds.store.persons[pid].wealth) / E.FX_ONE if pid != 0 else -1
	return r


static func _all(r: Dictionary, v: int) -> bool:
	for k: Variant in r.keys():
		if int(r[k]) != v:
			return false
	return true


func _ledger_grain(lv: LivingValley) -> int:
	var st: Dictionary = lv.session.m9_world.item_ledger.slot_state(lv.local_slot)
	return int(((st.get("commodities", {}) as Dictionary).get(ValleyPurse.stack_key(&"grain"), {}) as Dictionary).get("count", 0))


func _set_purse(lv: LivingValley, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(lv.local_slot, cp - s.surfaces.coin_of(lv.local_slot))
	s.purse.reconcile(lv.local_slot)
	s.deeds.reconcile_purse(lv.local_slot)


func _run() -> void:
	var u = U.new("ws5c_one_purse")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ws5c_one_purse_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var slot := lv.local_slot
	u.check(s != null and s.deeds != null and s.purse != null and lv.hud_orchestrator != null, "the live valley carries the deeds, the purse and the hub")
	var pres := lv._deeds_presenter()
	var dl := s.deeds
	dl.join_slot(slot)
	var r0 := _readings(lv)
	u.check(_all(r0, 120), "FRESH: 120 cp on all six readings, and Belorgard's ledger holds the same for the player's Person", str(r0))

	# ---- wanted for the granary's arson (the card), the watch takes the warrant ----
	preload("res://tests/life/life_journey.gd").dry_sky(lv)      # this is of fire and fines, not of rain
	for i in 40:                        # pressed when the HUD offers the granary: somebody nearer has the key first
		_stand(lv, Vector2(ValleyDeeds.GRANARY_POS.x - 5.0 + 0.7 * float(i % 4), ValleyDeeds.GRANARY_POS.z + 1.0))
		await _settle(2)
		if String(lv.interact_target().get("kind", "")) == "deeds_granary":
			break
		await _settle(20)
	await _settle(2)
	lv.action_context_interact()
	await _settle(2)
	var burn := _button(lv, "burn")
	u.check(burn != null, "the granary card: set the thatch alight")
	if burn != null:
		burn.pressed.emit()
	await _settle(2)
	pres.close_card()
	# Cloud X (QA audit 2 #4): the keeper, away at the time, no longer names an arsonist nobody saw: he is told here.
	var fires: Array = dl.log.filter(func(d: Dictionary) -> bool: return String(d.kind) == "Arson")
	if not fires.is_empty() and (fires[0].witnesses as Array).is_empty():
		dl._tell("wendel_marsh", int(fires[0].event), int(fires[0].agent))
	var hours := 0
	while dl.arrest_goal(slot).is_empty() and hours < 48:
		dl.advance_minutes(60)
		hours += 1
	var g := dl.arrest_goal(slot)
	u.check(not g.is_empty(), "the watch takes the warrant", "%s after %d h" % [str(g), hours])
	if g.is_empty():
		_finish(u, lv, base_orphans)
		return
	var cause := int(g.cause)
	# The fine the watch asks is the charge sheet's (AUDIT_1 item 9, ValleyLaw.fine_due: each charge's bounty, the
	# watch's fine; a burnt granary the bread it cost, 160..300), as the arrest card reads it. Past a fresh purse.
	var fine: int = int(dl.arrest_choice(slot, "open").get("fine", dl.dialogue.arrest_fine(cause)))
	var r1 := _readings(lv)
	u.check(_all(r1, 120), "the arson moved no coin: still 120 on every reading", str(r1))

	# ---- SHORT: F - 1 in the purse ----
	_set_purse(lv, fine - 1)
	var card := pres.open_arrest()
	await _settle(2)
	var pay := _button(lv, "arrest:pay")
	var hint := pay.tooltip_text if pay != null else ""
	print("  short: fine %d, purse %d; pay button '%s' disabled=%s hint '%s'" % [fine, fine - 1, pay.text if pay != null else "", str(pay.disabled if pay != null else null), hint])
	u.check(pay != null and pay.disabled and pay.text.contains("%d coppers" % fine), "SHORT: 'Pay the fine' is shown, with the fine in coppers, and cannot be chosen", pay.text if pay != null else "no button")
	u.check(hint.contains("Your purse holds %d coppers" % (fine - 1)) and hint.contains("1 short") and not hint.contains("ledger") and not hint.contains("wealth"),
		"SHORT: the card tells the player why, in the game's words", hint)
	u.check(_button(lv, "arrest:jail") != null and not _button(lv, "arrest:jail").disabled and _button(lv, "arrest:resist") != null,
		"SHORT: going quietly and resisting are still offered")
	u.check(bool(card.get("ok", true)), "SHORT: the card opened")
	pres.close_card()
	var tried := dl.arrest_choice(slot, "pay")
	var r2 := _readings(lv)
	u.check(not bool(tried.get("paid", true)) and not (tried.lines as Array).is_empty() and _all(r2, fine - 1) and not dl.arrest_goal(slot).is_empty(),
		"SHORT: paying anyway takes nothing, the guard says so, and the warrant stands", "%s / %s" % [str(tried.get("lines", [])), str(r2)])

	# ---- FINE: 120 cp over the fine, paid at the card ----
	u.check(fine >= ValleyLaw.GRANARY_MIN_CP and fine <= ValleyLaw.GRANARY_MAX_CP, "the granary's fine is within its bounds", str(fine))
	_set_purse(lv, fine + 120)
	pres.open_arrest()
	await _settle(2)
	pay = _button(lv, "arrest:pay")
	u.check(pay != null and not pay.disabled and pay.text == "Pay the fine (%d coppers)" % fine, "FINE: with the fine and 120 cp the card offers the fine", pay.text if pay != null else "no button")
	if pay != null:
		pay.pressed.emit()
	await _settle(2)
	var r3 := _readings(lv)
	u.check(_all(r3, 120), "FINE: the purse falls by F on all six readings, and the people's ledger follows", "F=%d %s" % [fine, str(r3)])
	var watch_ok := true
	var guards: Array = []
	for id: int in dl.store.persons.keys():
		if dl.store.token(int(dl.store.persons[id].role)) == &"role.guard":
			guards.append(dl.store.display_name(id))
			watch_ok = watch_ok and bool(dl.store.handled.get("%d:%d" % [id, cause], false))
			var gl: Dictionary = dl.store.goals.get(id, {})
			watch_ok = watch_ok and not (StringName(gl.get("goal", "")) == &"arrest" and int(gl.get("target", 0)) == dl.person_of(slot))
	u.check(dl.arrest_goal(slot).is_empty() and watch_ok and guards.size() >= 3, "FINE: the warrant is closed for the whole watch", str(guards))
	var judged := false
	for id in dl.store.events_since(cause, {"kind": "Judgement"}, 16):
		judged = judged or int(dl.store.event(int(id)).causes[0]) == cause
	u.check(judged, "FINE: a Judgement event cites the arson")
	dl.advance_minutes(120)
	var r3b := _readings(lv)
	u.check(dl.arrest_goal(slot).is_empty() and _all(r3b, 120), "FINE: two hours on, nobody takes the warrant again and the purse holds", str(r3b))
	var journal: Array = s.surfaces.player_state(slot).get("journal", [])
	var noted := false
	for e: Variant in journal:
		noted = noted or (e is Dictionary and String((e as Dictionary).get("title", "")) == "Paid the watch's fine")
	u.check(noted, "FINE: the journal says the fine was paid")

	# ---- THEFT: coin from a stall lands in the purse once ----
	dl.advance_to_hour(11)
	var table := ResidentScheduleTable.new(lv.valley_seed, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var keeper_o: Dictionary = {}
	for o: Dictionary in obs:
		if String(o.key) == "vela_loom":
			keeper_o = o
	u.check(not keeper_o.is_empty(), "Vela Ashcombe keeps her stall at 11:00")
	if not keeper_o.is_empty():
		var at: Vector3 = (keeper_o.pos as Vector3) + (keeper_o.facing as Vector3) * 1.0
		var kw0 := int(dl.store.persons[int(keeper_o.id)].wealth)
		var c0 := s.purse.coin(slot)
		var th := dl.steal_from_stall(slot, at, obs)
		var take := int(th.get("coin", 0))
		var r4 := _readings(lv)
		var kloss := (kw0 - int(dl.store.persons[int(keeper_o.id)].wealth)) / E.FX_ONE
		u.check(bool(th.get("ok", false)) and take > 0 and _all(r4, c0 + take) and kloss == take,
			"THEFT: the coin lifted lands in the purse once, on every reading (the keeper's loss)", "take %d, keeper -%d, %s" % [take, kloss, str(r4)])

	# ---- GRAIN: bought at the stall card, given to the granary ----
	var c5 := s.purse.coin(slot)
	var price: int = s.surfaces.buy_price(&"grain")
	var offer := pres.grain_offer()
	u.check(offer.contains("%d coppers" % price) and offer.contains("holds %d" % c5) and s.purse.coin(slot) == c5,
		"GRAIN: the stall names its price and the purse before he pays", offer)
	var said := pres.buy_grain()
	var r5 := _readings(lv)
	u.check(_all(r5, c5 - price) and s.surfaces.goods_of(slot, &"grain") == 1 and _ledger_grain(lv) == 1,
		"GRAIN: a measure costs the slate price from the purse and shows in the ledger", "%s; %s" % [said, str(r5)])
	var dg := dl.deliver_grain(slot, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs)
	var r6 := _readings(lv)
	u.check(bool(dg.get("ok", false)) and s.surfaces.goods_of(slot, &"grain") == 0 and _ledger_grain(lv) == 0 and _all(r6, c5 - price),
		"GRAIN: given to the granary, it leaves the purse's goods and the ledger alike; no coin moves", str(r6))
	price = s.surfaces.buy_price(&"grain")
	_set_purse(lv, price - 1)
	var said2 := pres.buy_grain()
	u.check(s.surfaces.goods_of(slot, &"grain") == 0 and _all(_readings(lv), price - 1) and said2.contains("your purse holds %d" % (price - 1)),
		"GRAIN: with too little coin the stall says so and nothing moves", said2)
	_finish(u, lv, base_orphans)


func _finish(u: Variant, lv: LivingValley, base_orphans: int) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	# Known and not this lane's: refreshing the Companions page in a live valley leaves a lambda whose captures are
	# freed (16 "Lambda capture at index N was freed", the same on the unmodified base; docs/slice/ws5c/README.md).
	var all_errs: Array = (_log.get(&"errors") as Array).duplicate()
	var known := all_errs.filter(func(e: String) -> bool: return e.contains("Lambda capture at index"))
	var other := all_errs.filter(func(e: String) -> bool: return not e.contains("Lambda capture at index"))
	print("  errors: %d, of which %d are the Companions page's known freed-lambda captures" % [all_errs.size(), known.size()])
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	u.check(other.is_empty() and orphans == 0, "zero script errors (but the Companions page's known one) and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [other.size(), orphans, "; ".join(other.slice(0, 4))])
	OS.remove_logger(_log)
	quit(u.finish())
