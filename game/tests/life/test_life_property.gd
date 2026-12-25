extends SceneTree
## B2 cloud X, part 4 (property): from New Journey, a house in the walked town is bought at its door and lived in,
## by player commands only (walk, face, the interact key, the card's buttons, quick save / quick load, the forge's
## shift for money; since AUDIT_1 item 4 a shift is once a day, so PR4 credits the further days' wages by code).
## Time passes only by the game's own means (the house's bed, the forge shift).
##   PR0  New Journey boots the valley; the town's houses are on the deed roll from the real cottages
##   PR1  at the door of Eastgate Cottage the prompt says "For sale" with its price
##   PR2  planted fault: buying it with the starting purse is refused, with the reason, and nothing changes
##   PR3  Orchard End asks a standing the newcomer has not got: refused with that reason
##   PR4  a shift at the forge earns its wage once a day; the rest of the price is credited for the other days
##   PR5  buying it: the deed is the player's, the purse paid the price, the door now says "Your home"
##   PR6  the door takes its owner in (A39; the room itself is test_life_house_inside) and refuses any other slot
##   PR7  sleeping at home is free, passes the clock to first light, and makes it the hearth home
##   PR8  the chest takes money from the purse
##   PR9  furnishing: the price is paid and the set stands by the door as placed props
##   PR10 a lodger takes the spare room (a furnished one) at a fixed weekly rent
##   PR11 quick save and quick load keep the chest, the furnishings and the lodger (and the props come back)
##   PR12 the money comes back out of the chest after the reload
##   PR13 a week of nights at home: the lodger's rent is paid and the upkeep charged on the living clock
## Run: godot --headless --path game --script res://tests/life/test_life_property.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _orphans0 := 0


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


func _life(v: LivingValley) -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func _go_door(v: LivingValley, hs: Dictionary) -> void:
	await LJ.out_of_house(self, v, hs)
	var at := ValleyHomesLife.door_point(hs)
	await LJ.walk_to(self, v, at, 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


func _use(v: LivingValley) -> void:
	await LJ.press(self, v, &"interact")
	await _frames(2)


## Lane N time: until dusk, the wait key (rest_wait through Input.parse_input_event) and its card's "until dusk".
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


## The reason or words under the open card's button.
func _hint(v: LivingValley, id: String) -> String:
	var spec: Dictionary = v.hud_orchestrator.interaction_card.get(&"_spec")
	for c: Dictionary in spec.get("choices", []):
		if String(c["id"]) == id:
			return String(c.get("hint", ""))
	return ""


func _card(v: LivingValley, id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _run() -> void:
	_orphans0 = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_property")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("PR0", false, "New Journey boots the valley", String(j.get("error", "")))
		_end(j)
		return
	await _frames(4)
	var slot := v.local_slot
	var homes := ValleyHomes.of(v.session)
	var life := _life(v)
	var east := homes.house("cottage_e")
	var orchard := homes.house("cottage_back_se")
	var bid := int(east.get("bid", 0))
	var book := homes.deeds_book()
	_gate("PR0", life != null and not east.is_empty() and not orchard.is_empty() and book != null and book.properties.has(bid)
		and book.lot_overlaps() == 0, "New Journey boots; the town's cottages are on the deed roll",
		"bid=%d lot=%s overlaps=%d" % [bid, str(east.get("lot", [])), book.lot_overlaps() if book != null else -1])
	if life == null or east.is_empty():
		_end(j)
		return

	# PR1: walk to the door; the prompt.
	await _go_door(v, east)
	var t := v.interact_target()
	var pr := LJ.prompt(v)
	_gate("PR1", String(t.get("provider", "")) == "property" and pr.contains("For sale") and pr.contains("200"),
		"the cottage's door offers it for sale with its price", pr)

	# PR2 (planted fault): the starting purse cannot pay.
	var purse0 := homes.purse_of(slot)
	await _use(v)
	var ids := LJ.card_ids(v)
	# S12: a sale the town would refuse is a shut button with its reason; the deed book refuses it past the button too.
	var why := _hint(v, "home_buy")
	var pressed := await _card(v, "home_buy")
	var forced := homes.buy(slot, bid)
	await _card(v, "home_leave")        # a shut button leaves the card open; he puts it down himself
	_gate("PR2", ids.has("home_buy") and not pressed and not bool(forced["ok"]) and homes.owner_of(bid) < 0 and homes.purse_of(slot) == purse0
		and why.contains("cannot pay") and why == String(forced["text"]), "planted fault: too poor, the button is shut with the sale's own refusal",
		"purse=%d hint=%s" % [purse0, why])

	# PR3: the second house asks a standing.
	await _go_door(v, orchard)
	await _use(v)
	why = _hint(v, "home_buy")
	pressed = await _card(v, "home_buy")
	forced = homes.buy(slot, int(orchard["bid"]))
	await _card(v, "home_leave")
	_gate("PR3", not pressed and homes.owner_of(int(orchard["bid"])) < 0 and String(forced.get("error", "")) == "standing_too_low"
		and why.contains("standing") and why == String(forced["text"]), "Orchard End's button is shut to a newcomer, for standing", why)

	# PR4: earn it at the forge. A shift is once a day now (AUDIT_1 item 4, test_fix_forge): the first shift is worked
	# here by the interact key, a second press the same day pays nothing; the rest of the price stands for the days
	# of work a player would put in (about ten shifts and nights), credited by code, not reached - this test is about
	# the house, and those days are not what it checks.
	var forge: Vector3 = v.world.smithy_pos
	await LJ.walk_to(self, v, forge, 4.5)    # the forge's work, clear of the farrier's anvil (2.6 m) in front of it
	var p_shift0 := homes.purse_of(slot)
	await _use(v)
	await _frames(4)
	LJ.take_shift(v)                          # the smith asks first
	await _frames(4)
	var p_shift1 := homes.purse_of(slot)
	await _use(v)
	await _frames(4)
	var p_shift2 := homes.purse_of(slot)
	var days_cp := maxi(0, 200 + 60 - p_shift2)
	v.session.surfaces.credit_coin(slot, days_cp)          # code: the further days of work
	if v.session.purse != null:
		v.session.purse.reconcile(slot)
	_gate("PR4", p_shift1 > p_shift0 and p_shift2 == p_shift1 and homes.purse_of(slot) >= 260,
		"a shift at the forge earns its wage once a day (the rest of the price: days of work, credited)",
		"purse %d -> %d (shift) -> %d (again, same day) + %d for the other days = %d" % [p_shift0, p_shift1, p_shift2, days_cp, homes.purse_of(slot)])

	# PR5: buy it.
	await _go_door(v, east)
	var before := homes.purse_of(slot)
	await _use(v)
	await _card(v, "home_buy")
	var d := homes.deed(bid)
	_gate("PR5", int(d.get("owner_slot", -1)) == slot and homes.purse_of(slot) == before - 200 and LJ.prompt(v).contains("Your home"),
		"bought: the deed is the player's, the price paid, the door says home", "purse %d -> %d, %s" % [before, homes.purse_of(slot), LJ.prompt(v)])

	# PR6: the door opens to its owner and no one else.
	var went := await LJ.at_home(self, v, east, "in")
	_gate("PR6", went and LJ.card_ids(v).is_empty() and homes.door_open_for(slot, bid)
		and not homes.door_open_for(slot + 1, bid), "the door takes its owner in and refuses another slot", str(v.player_actor.global_position))

	# PR7: sleep at home.
	var t0 := int(v.session.chronicle.get_tick())
	var p7 := homes.purse_of(slot)
	await LJ.at_home(self, v, east, "bed")
	await _frames(2)
	var t1 := int(v.session.chronicle.get_tick())
	_gate("PR7", t1 > t0 and t1 - t0 <= 1440 and posmod(t1, 1440) == ValleyOrientation.WAKE_HOUR * 60 and homes.purse_of(slot) == p7
		and bool(homes.deed(bid).get("hearth_home", false)), "sleeping at home is free, passes time to first light, binds the hearth",
		"tick %d -> %d (+%d min)" % [t0, t1, t1 - t0])

	# PR8: the chest takes money.
	await LJ.at_home(self, v, east, "chest")
	var p8 := homes.purse_of(slot)
	await _card(v, "chest_put_money")
	_gate("PR8", int(homes.stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10 and homes.purse_of(slot) == p8 - 10,
		"the chest takes 10 from the purse", "stash=%s" % str(homes.stash_of(slot, bid)))

	# PR9: furnish.
	await _card(v, "chest_back")
	await LJ.at_home(self, v, east, "deed")
	var p9 := homes.purse_of(slot)
	await _card(v, "home_furnish")
	await _frames(20)
	_gate("PR9", homes.sets_of(slot, bid) == 1 and homes.purse_of(slot) == p9 - 30 and life.decor_count(v, "cottage_e") >= 3,
		"a furnishing set is bought and placed by the door", "sets=%d props=%d" % [homes.sets_of(slot, bid), life.decor_count(v, "cottage_e")])

	# PR10: let the spare room.
	await _card(v, "home_let")
	var lodger := String(homes.home_state(slot, bid).get("lodger", ""))
	_gate("PR10", lodger != "" and homes.rent_of(slot, bid) == 16, "a lodger takes the furnished room at a fixed rent",
		"%s, %d a week" % [lodger, homes.rent_of(slot, bid)])
	await _card(v, "home_leave")

	# PR11: quick save and quick load.
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	homes = ValleyHomes.of(v.session)
	life = _life(v)
	var st := homes.stash_of(slot, bid)
	_gate("PR11", int(homes.deed(bid).get("owner_slot", -1)) == slot and int(st.get(ValleyHomes.MONEY_KEY, 0)) == 10
		and homes.sets_of(slot, bid) == 1 and String(homes.home_state(slot, bid).get("lodger", "")) == lodger
		and life.decor_count(v, "cottage_e") >= 3, "a save and reload keep the deed, chest, furnishings and lodger",
		"stash=%s sets=%d props=%d" % [str(st), homes.sets_of(slot, bid), life.decor_count(v, "cottage_e")])

	# PR12: the money comes back out.
	await LJ.at_home(self, v, east, "chest")
	var p12 := homes.purse_of(slot)
	await _card(v, "chest_take_money")
	_gate("PR12", homes.purse_of(slot) == p12 + 10 and homes.stash_of(slot, bid).is_empty(), "the money comes back out of the chest",
		"purse %d -> %d" % [p12, homes.purse_of(slot)])
	await _card(v, "chest_back")

	# PR13: a week of nights at home. Cloud Z: a night at home now sleeps as the Flagon's room does (to first light:
	# ValleyOrientation.after_rest), so a week is counted in days. Lane N: beds are taken by night only, so each day is
	# waited through to dusk first with the wait key.
	var weeks0 := int(homes.to_dict(slot).get("weeks_done", 0))
	var p13 := homes.purse_of(slot)
	var nights := 0
	var day0 := homes.today()
	while int(homes.to_dict(slot).get("weeks_done", 0)) == weeks0 and nights < 24:
		await _wait_for_night(v)     # lane N time (QA audit 1 item 8): beds are for the night; the wait key passes the day
		await LJ.at_home(self, v, east, "bed")
		await _frames(2)
		nights += 1
	await _frames(3)
	var upkeep := homes.upkeep_of(bid)
	_gate("PR13", int(homes.to_dict(slot).get("weeks_done", 0)) == weeks0 + 1 and homes.today() - day0 <= 7 and homes.purse_of(slot) == p13 + 16 - upkeep
		and String(homes.deed(bid).get("tax_status", "")) == "current",
		"a week of nights: rent received, upkeep charged (player.property_upkeep)",
		"nights=%d days=%d purse %d -> %d (rent 16, upkeep %d)" % [nights, homes.today() - day0, p13, homes.purse_of(slot), upkeep])
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _orphans0
	_gate("PR_ORPH", orphans <= 0, "no orphan nodes at the end", "delta=%d" % orphans)
	print("LIFE PROPERTY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
