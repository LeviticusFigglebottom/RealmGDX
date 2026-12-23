extends SceneTree
## Cloud X, docs/cloud/x/LIFE_GAPS.md plan 3: a loyal companion who falls leaves you their house. From New Journey, by
## player commands (walk by LifeJourney's steps, E, the cards' buttons, the wait key, quick save and quick load).
##   HE0  New Journey boots; Alden's Cottage stands on the deed roll as his, at its own door
##   HE1  while he lives its door says whose it is: E gives no card, and no money buys it
##   HE2  Alden earned and asked (approval 25), killed: he left no will, the player is told, the door sells the house
##   HE3  planted fault: the loyalty is not asked: the same death at 25 leaves a will, so HE2's question is red
##   HE4  gifts on two days make him loyal
##   HE5  planted fault: the call out of _member_fell is gone: he is dead and the door still says he lives there
##   HE6  at the crag, in the fight with its men, loyal Alden is killed: the player is told what he left and where, once,
##        and it stands in the journal
##   HE7  the door: the will's card with the town's tenth; too poor, the sum is said and the house waits
##   HE8  taken for the tenth: "Your home"; the first house is the hearth; the receipt says who left it
##   HE9  at night the player sleeps there to first light
##   HE10 quick save and quick load keep the house, its chest and the deed; nothing is told again
##   HE11 a week on, its upkeep is paid like any home's
##   HE12 0 orphan nodes
## THE KILLING BLOW IS AIMED BY THIS TEST. A companion seldom dies by himself: at 0 health he is knocked out unless one
## cut or thrust goes 30 past it (CombatRules.npc_falls). So the last blow is given through RigActor.receive_hit, the
## call every foe's blow makes, with a cut heavy enough; the crag's skirmisher is named as the one who gave it. From
## there on it is the game's own way: _fall, die, ValleyWarBand._member_fell.
## Other stand-ins: HE2, HE3 and HE5 strike him where he stands in town (the same path; the walk to the crag is HE6's);
## each goes back to a quick save made just before; the tenth is credited (days of work); the hero's health is topped up
## at the crag; the week of HE11 runs on the Chronicle at once (test_life_property PR13 sleeps through one).
##
## Run: godot --headless --path game --script res://tests/life/test_life_inheritance.gd

const LJ := preload("res://tests/life/life_journey.gd")
const Bond := preload("res://tests/life/test_life_bond.gd")
const SITE := "cottage_back_ne"
const CID := "comp_alden"
const FOE := "bandit_skirmisher"

var checks := 0
var fails := 0
var v: LivingValley = null
var life: ValleyCompanionLife = null


class AnyWill extends ValleyHomes:
	func leaves_a_will(_departed: Dictionary) -> bool:
		return true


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


func _homes() -> ValleyHomes:
	return ValleyHomes.of(v.session)


func _door_life() -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func _cp() -> CompanionParty:
	return v.session.progression.companion_party


func _bid() -> int:
	return int(_homes().house(SITE)["bid"])


func _approval() -> int:
	return int(_cp().get_companion(v.local_slot, CID).get("approval", -999))


func _body() -> EncounterActor:
	return ValleyWarBand.of(v).body_of(v.local_slot, CID).get("actor") as EncounterActor


func _credit(up_to: int) -> void:
	_homes().purse_move(v.local_slot, up_to - _homes().purse_of(v.local_slot))


func _go_door() -> void:
	var hs := _homes().house(SITE)
	await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


func _use() -> void:
	await LJ.press(self, v, &"interact")
	await _frames(2)


func _card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _save() -> void:
	await LJ.press(self, v, &"quick_save")
	await _frames(4)


func _load() -> void:
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife


## The town's half of test_life_bond (the stall, the granary, the asking), on this journey.
func _town(what: String) -> bool:
	var b := Bond.new()
	b.v = v
	b.life = life
	var ok := false
	match what:
		"give":
			ok = await b._give_grain()
		"join":
			ok = await b._join(CID)
		"sleep":
			for _n in 3:
				ok = ok or await b._sleep()
	b.v = null
	b.life = null
	b.free()
	return ok


## The aimed blow (head of this file). True when he is dead by it and the band has seen it.
func _kill_alden() -> bool:
	var foe := (v.combat_encounters._targets_by_id[FOE] as Dictionary).get("actor") as RigActor
	for _try in 30:
		var a := _body()
		if a == null or a.dead:
			break
		a.receive_hit({attacker = foe, attacker_id = foe.actor_id if foe != null else 0, target = a, target_id = a.actor_id, zone = &"torso",
			push = Vector3.FORWARD, dir = Vector3.FORWARD, kind = &"swing", swing = &"right", style = &"simple", family = &"blade", heavy = true,
			damage = a.vitals.hp + 400.0, knock = 1.0, poise = 60.0, point = a.global_position + Vector3.UP, dtype = "cut"})
		await _frames(4)
	await _frames(40)
	return String((_cp().get_departed(v.local_slot).get(CID, {}) as Dictionary).get("status", "")) == "dead"


func _written() -> String:
	var nf := v.session.notice_feed
	return str(nf.get_journal(v.local_slot)) + str(nf.get_notice_board(v.local_slot, _homes().hub_settlement_id()))


func _run() -> void:
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_inheritance")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("HE0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base)
		return
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	var slot := v.local_slot
	var hs := _homes().house(SITE)
	var book := _homes().deeds_book()
	_gate("HE0", not hs.is_empty() and book.properties.has(_bid()) and book.lot_overlaps() == 0
		and int((book.properties[_bid()] as Dictionary)["npc_owner_id"]) == int(_cp().catalog[CID]["person_id"]),
		"New Journey boots; Alden's Cottage is on the deed roll as his", str(hs.get("door", "")))
	if hs.is_empty() or not book.properties.has(_bid()):
		await _end(j, base)
		return

	_credit(900)
	await _go_door()
	var said := LJ.prompt(v)
	await _use()
	var raw := _homes().buy(slot, _bid())
	_gate("HE1", said.contains("Ser Alden of Oakhaven lives here") and LJ.card_ids(v).is_empty() and _door_life().last_text.contains("the house of Ser Alden")
		and String(raw.get("error", "")) == "not_for_sale" and _homes().purse_of(slot) == 900,
		"while he lives the door says whose it is and nobody can buy it", said + " | " + _door_life().last_text)
	_credit(60)

	var got := await _town("give") and await _town("join")
	var a25 := _approval()
	await _save()
	var dead := await _kill_alden()
	await _go_door()
	said = LJ.prompt(v)
	await _use()
	var told := _door_life().last_text
	_gate("HE2", got and a25 == 25 and dead and said.contains("For sale: Alden's Cottage") and LJ.card_ids(v).has("home_buy")
		and told.contains("left no will") and not _homes().claim(slot, _bid()).get("ok", true),
		"killed at approval 25 he leaves no will: told, and the door sells the house", "approval=%d | %s | %s" % [a25, said, told])
	await _card("home_leave")

	await _load()
	_gate("HE2b", _approval() == 25 and _homes().standing_at_door(slot, _bid()) == "held", "going back to before his death gives him his house again")
	var real := _homes()
	var fault := AnyWill.new()
	fault.session = v.session
	fault.houses = real.houses
	fault._order = real._order
	v.session.game_session.register_subsystem(ValleyHomes.SUB_NAME, fault)
	var swapped := _homes() == fault
	dead = await _kill_alden()
	_gate("HE3", swapped and dead and _homes().standing_at_door(slot, _bid()) == "will", "planted fault caught: with the loyalty not asked, 25 is enough and HE2 is red",
		_homes().standing_at_door(slot, _bid()))
	v.session.game_session.register_subsystem(ValleyHomes.SUB_NAME, real)
	await _load()

	var g2 := await _town("give")
	var slept := await _town("sleep")
	var g3 := await _town("give")
	_gate("HE4", g2 and slept and g3 and _approval() >= CompanionParty.LOYAL_THRESHOLD, "gifts on two days make him loyal", "approval=%d" % _approval())

	await _save()
	var wb := ValleyWarBand.of(v)
	var fn := wb.estate_fn
	wb.estate_fn = Callable()
	dead = await _kill_alden()
	await _go_door()
	said = LJ.prompt(v)
	_gate("HE5", dead and said.contains("lives here"), "planted fault caught: without the call a dead man still lives there", said)
	ValleyWarBand.of(v).estate_fn = fn
	await _load()
	ValleyWarBand.of(v).estate_fn = fn

	await _crag()
	await _claim_and_live()
	await _end(j, base)


func _crag() -> void:
	var enc := v.combat_encounters
	var slot := v.local_slot
	var home: Vector3 = enc._bandit_home
	var town := v.player_actor.global_position
	var out := Vector3(town.x - home.x, 0.0, town.z - home.z).normalized()
	await LJ.walk_to(self, v, home + out * 14.0, 0.0)
	var fought := false
	for _i in 1800:
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		var bd := ValleyWarBand.of(v).body_of(slot, CID)
		if String(bd.get("target_id", "")).begins_with("bandit") and int(bd.get("swings", 0)) > 0:
			fought = true
			break
		await process_frame
	var at := _body().global_position.distance_to(home) if _body() != null else -1.0
	var door := _door_life()
	door.last_text = ""
	var before := _written()
	var dead := await _kill_alden()
	var told := door.last_text
	door.last_text = ""
	await _frames(60)
	_gate("HE6", fought and at >= 0.0 and at < 30.0 and dead and told.contains("left you a house: Alden's Cottage") and told.contains("north-east")
		and door.last_text == "" and not before.contains("has left you Alden's Cottage") and _written().contains("has left you Alden's Cottage"),
		"loyal Alden falls at the crag: the player is told what he left and where, once; it is in the journal",
		"fought=%s %.1f m from the camp | %s" % [fought, at, told])
	for _i in 4:
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		await process_frame
	await LJ.walk_to(self, v, town, 0.0)


func _claim_and_live() -> void:
	var slot := v.local_slot
	var bid := _bid()
	_credit(10)
	await _go_door()
	var said := LJ.prompt(v)
	await _use()
	var spec: Dictionary = (v.hud_orchestrator.interaction_card as Control).get(&"_spec")
	var ids := LJ.card_ids(v)
	await _card("home_claim")
	var poor := _door_life().last_text
	_gate("HE7", said.contains("left to you by Ser Alden") and ids.has("home_claim") and str(spec.get("facts", [])).contains("26 coppers")
		and poor.contains("26 coppers") and poor.contains("will wait") and _homes().standing_at_door(slot, bid) == "will" and _homes().purse_of(slot) == 10,
		"the will's card asks the town's tenth; too poor, the sum is said and the house waits", said + " | " + poor)

	_credit(100)
	await _go_door()
	await _use()
	await _card("home_claim")
	var d := _homes().deed(bid)
	_gate("HE8", int(d["owner_slot"]) == slot and String(d["acquisition"]) == "inherited" and _homes().purse_of(slot) == 74 and bool(d["hearth_home"])
		and LJ.prompt(v).contains("Your home: Alden's Cottage") and _door_life().last_text.contains("Ser Alden of Oakhaven left you"),
		"taken for the tenth: the house is home", "%s | %s" % [LJ.prompt(v), _door_life().last_text])

	for _n in 14:
		if ValleyOrientation.may_sleep(v):
			break
		for down: bool in [true, false]:
			Input.parse_input_event(LJ.action_event(&"rest_wait", down))
			await _frames(2)
		await _card("wait_dusk" if LJ.card_ids(v).has("wait_dusk") else "wait_hour")
	await _go_door()
	await _use()
	var t0 := int(v.session.chronicle.get_tick())
	await _card("home_rest")
	var t1 := int(v.session.chronicle.get_tick())
	_gate("HE9", t1 > t0 and posmod(t1, 1440) == ValleyOrientation.WAKE_HOUR * 60 and bool(_door_life().last_result.get("ok", false)),
		"the player sleeps there to first light", "+%d min" % (t1 - t0))

	await _use()
	await _card("home_chest")
	await _card("chest_put_money")
	await _card("chest_back")
	await _card("home_leave")
	await _save()
	_credit(0)
	_door_life().last_text = ""
	await _load()
	d = _homes().deed(bid)
	_gate("HE10", int(d["owner_slot"]) == slot and String(d["acquisition"]) == "inherited" and _homes().purse_of(slot) == 64
		and int(_homes().stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10 and _homes().door_open_for(slot, bid) and _door_life().last_text == "",
		"F5/F9 keep the house and its chest; nothing is told again", "purse=%d %s" % [_homes().purse_of(slot), str(_homes().stash_of(slot, bid))])

	var before := _homes().purse_of(slot)
	v.session.chronicle.call(&"advance_days", 7)
	await _frames(40)
	_gate("HE11", _homes().purse_of(slot) == before - _homes().upkeep_of(bid) and _homes().upkeep_of(bid) == 14 and _door_life().last_text.contains("A week at Alden's Cottage"),
		"a week on its upkeep is paid like any home's", "%d -> %d | %s" % [before, _homes().purse_of(slot), _door_life().last_text])


func _end(j: Dictionary, base: int) -> void:
	v = null
	life = null
	await LJ.finish(self, j)
	await _frames(4)
	var d := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base
	_gate("HE12", d <= 0, "0 orphan nodes after the valley is torn down", "delta=%d" % d)
	print("LIFE INHERITANCE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
