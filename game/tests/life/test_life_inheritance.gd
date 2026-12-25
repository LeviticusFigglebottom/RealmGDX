extends "res://tests/life/test_life_bond.gd"
## Cloud X, docs/cloud/x/LIFE_GAPS.md plan 3: a loyal companion who falls leaves you their house. From New Journey, by
## player commands (walk by LifeJourney's steps, E, the cards' buttons, the wait key, quick save and quick load).
##   HE0  New Journey boots; Alden's Cottage stands on the deed roll as his, at its own door
##   HE1  while he lives its door says whose it is and is on the latch: E is a knock, and no money buys it
##   HE1b by day he goes in and it is no deed; by night, with Alden asleep there (and not at the Flagon), it is a Trespass,
##        once a night; planted: with him travelling with the player (HE4b) the same step is none
##   HE2  Alden earned and asked (approval 25), killed: he left no will, the player is told, the door sells the house
##   HE3  planted fault: the loyalty is not asked: the same death at 25 leaves a will, so HE2's question is red
##   HE4  gifts on two days make him loyal
##   HE5  planted fault: the call out of _member_fell is gone: he is dead and the door still says he lives there
##   HE5b planted fault: the will told in the same breath as the death stands above it: HE6b is red
##   HE6b the death is told first and read, then the will; the journal has them in that order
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

const SITE := "cottage_back_sw"
const CID := "comp_alden"



class AnyWill extends ValleyHomes:
	func leaves_a_will(_departed: Dictionary) -> bool:
		return true


func _homes() -> ValleyHomes:
	return ValleyHomes.of(v.session)


func _door_life() -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func _bid() -> int:
	return int(_homes().house(SITE)["bid"])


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


## The town's half of test_life_bond (the stall, the granary, the asking), on this journey: its own helpers, inherited.
## (A second SceneTree made with new() never gets a frame: a helper of its own that waits for one waits for ever.)
func _town(what: String) -> bool:
	match what:
		"give":
			return await _give_grain()
		"join":
			return await _join(CID)
	for _n in 3:
		if await _sleep():
			return true
	return false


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


## What is told of the estate: it waits until the death has been read.
func _told() -> String:
	for _i in 900:
		if _door_life().last_text.contains("Alden's Cottage") and _door_life().last_text.contains("left"):
			break
		await process_frame
	return _door_life().last_text


## Reads the feedback line: the estate stands in it alone, not above the death.
func _estate_alone() -> bool:
	var shown: String = v.hud._status_toast_lbl.text
	return shown.contains("Alden's Cottage") and not shown.contains("is dead") and not shown.contains("has fallen")


func _journal_at(part: String) -> int:
	var js: Array = v.session.surfaces.player_state(v.local_slot).get("journal", [])
	for i in js.size():
		if (String(js[i].get("title", "")) + " " + String(js[i].get("body", ""))).contains(part):
			return i
	return -1


func _written() -> String:
	var bodies := (v.session.surfaces.player_state(v.local_slot).get("journal", []) as Array).map(func(e: Dictionary) -> String: return String(e["body"]))
	return "\n".join(PackedStringArray(bodies))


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
	var ids := LJ.card_ids(v)
	await _card("home_leave")
	var raw := _homes().buy(slot, _bid())
	_gate("HE1", said.contains("Ser Alden of Oakhaven lives here") and ids == PackedStringArray(["home_visit", "home_leave"]) and not _door_life().room.is_shut(SITE)
		and String(raw.get("error", "")) == "not_for_sale" and _homes().purse_of(slot) == 900,
		"while he lives the door says whose it is, is on the latch by day, and nobody can buy it", said + " | " + str(ids))
	_credit(60)
	await _latch()

	var got := await _town("give") and await _town("join")
	var a25 := _approval()
	await _save()
	var dead := await _kill_alden()
	await _go_door()
	said = LJ.prompt(v)
	await _use()
	var told := await _told()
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
	for _i in 16:
		if TownLife.hour_of(v) >= 22.0:
			break
		ValleyOrientation.pass_minutes(v, 60)            # code: the evening
		await _frames(90)
	var none := await _visit()
	_gate("HE4b", HomeVisits.is_night(TownLife.hour_of(v)) and none == 0, "planted: with him travelling with the player nobody sleeps there: no Trespass", "%d at %.1f h" % [none, TownLife.hour_of(v)])
	await _load()
	var wb := ValleyWarBand.of(v)
	var fn := wb.estate_fn
	wb.estate_fn = Callable()
	dead = await _kill_alden()
	await _go_door()
	said = LJ.prompt(v)
	v.hud.show_toast(life._line("fallen_toast") % "Ser Alden of Oakhaven")
	v.hud.show_toast(ValleyHomes.word("told_will", {"holder": "Ser Alden of Oakhaven", "label": "Alden's Cottage", "where": "there"}))
	_gate("HE5b", not _estate_alone(), "planted fault caught: told in one breath, the will stands above the death", v.hud._status_toast_lbl.text.replace("\n", " / "))
	_gate("HE5", dead and said.contains("lives here"), "planted fault caught: without the call a dead man still lives there", said)
	ValleyWarBand.of(v).estate_fn = fn
	await _load()
	ValleyWarBand.of(v).estate_fn = fn

	await _at_the_crag()
	await _claim_and_live()
	await _end(j, base)


## The Trespasses against Alden alone: the test's straight walk to his house goes through other people's homes, whose
## sleepers wake too.
func _trespasses() -> int:
	var pid := v.session.deeds.person_by_key("holder:" + CID)
	return v.session.deeds.log.filter(func(d: Dictionary) -> bool: return pid != 0 and String(d.get("kind", "")) == "Trespass" and int(d.get("victim", 0)) == pid).size()


## In by the door's card and out by the doorway; how many deeds it made.
func _visit() -> int:
	await _go_door()
	await _frames(40)
	var n := _trespasses()
	await _use()
	await _card("home_visit")
	await _frames(60)
	var inside := LJ._in_house(v, _homes().house(SITE))
	await _frames(60)
	await LJ.out_of_house(self, v, _homes().house(SITE))
	return _trespasses() - n if inside else -1


func _latch() -> void:
	await _save()
	var hour := TownLife.hour_of(v)
	var by_day := await _visit() if not HomeVisits.is_night(hour) else -2
	for _i in 16:
		if TownLife.hour_of(v) >= 22.0:
			break
		ValleyOrientation.pass_minutes(v, 60)            # code: the evening
		await _frames(90)
	var gone := life.candidate_body(CID) == null
	var by_night := await _visit()
	var second := await _visit()
	_gate("HE1b", by_day == 0 and gone and by_night == 1 and second == 0, "by day the house may be entered; by night on Alden asleep it is a Trespass, once", 
		"%.1f h: %d; at night, gone from the Flagon %s: %d then %d | %s" % [hour, by_day, gone, by_night, second, _door_life().last_text])
	await _load()


func _at_the_crag() -> void:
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
	var at_once := door.last_text
	var told := await _told()
	var alone := _estate_alone()
	var at_death := _journal_at("left your war band")
	var at_will := _journal_at("left you a house")
	_gate("HE6b", at_once == "" and alone and at_death >= 0 and at_death < at_will, "the death is told first, then the will; the journal has them in that order too",
		"at once '%s', alone %s, journal %d < %d" % [at_once, alone, at_death, at_will])
	door.last_text = ""
	await _frames(60)
	var again := door.last_text
	_gate("HE6", fought and at >= 0.0 and at < 30.0 and dead and told.contains("left you a house: Alden's Cottage") and told.contains("south-west")
		and door.last_text == "" and not before.contains("left you a house: Alden's Cottage") and _written().contains("left you a house: Alden's Cottage"),
		"loyal Alden falls at the crag: the player is told what he left and where, once; it is in the journal",
		"fought=%s %.1f m from the camp | %s | again '%s' | written before %s, after %s, feed bound %s" % [fought, at, told, again,
		before.contains("left you a house: Alden's Cottage"), _written().contains("left you a house: Alden's Cottage"), _homes().deeds_book().notice_feed == v.session.notice_feed])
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
	var poor := LJ.hint_of(v, "home_claim")      # S12: too poor, the button is shut and says it
	var lit := LJ.press_card(v, "home_claim")
	poor = "" if lit or bool(_homes().claim(slot, bid)["ok"]) else poor
	await _card("home_leave")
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
	await LJ.at_home(self, v, _homes().house(SITE), "in")
	var t0 := int(v.session.chronicle.get_tick())
	await LJ.at_home(self, v, _homes().house(SITE), "bed")
	await _frames(2)
	var t1 := int(v.session.chronicle.get_tick())
	_gate("HE9", t1 > t0 and posmod(t1, 1440) == ValleyOrientation.WAKE_HOUR * 60 and bool(_door_life().last_result.get("ok", false)),
		"the player sleeps there to first light", "+%d min" % (t1 - t0))

	await LJ.at_home(self, v, _homes().house(SITE), "chest")
	await _card("chest_put_money")
	await _card("chest_back")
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
