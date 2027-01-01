extends SceneTree
## B2 cloud X, LIFE_GAPS plan 2: the family lives in the house the player bought in town. From New Journey, by player
## commands: the house at its door (as test_life_property PR5), courting, the proposal and the vows (as test_n_family_e2e
## COURT and WED), the wait key, the door's card, quick save / quick load.
## By code, not reached (each is another test's subject): the wages for the price, the courting gifts and the debt are
## credited; the purse is emptied and three weeks run on the Chronicle at once; before a talk the player is set down
## beside the resident, who walks about.
##   FH0  New Journey boots the valley
##   FH1  Eastgate Cottage is bought at its door
##   FH2  wed on the green: the spouse moves into Eastgate Cottage, told once by the house's name, not "south of" town
##   FH3  from 22:00 on, when the spouse's own evening ends (the smith drinks at the Flagon until later), they go in at
##        Eastgate Cottage; while they are still out, its door says so
##   FH4  the door's card greets the player by the spouse's name
##   FH5  quick save and quick load keep it, and it is not told again
##   FH6  three weeks of upkeep unpaid: the door is shut, the spouse is back at the Flagon, said once
##   FH7  paid at the door: they are home again, said once, and the door greets
##   FH8  planted fault: _bought_home finds nothing: FH2's question answers "the Flagon"
##   FH9  planted fault: _bought_home ignores door_open_for: FH6's question answers "behind the locked door"
##   FH10 page P offers no Lease and no Transfer, and pressing all that is left keeps the house
## Run: godot --headless --path game --script res://tests/life/test_life_family_home.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SITE := "cottage_e"
const LOT := "house_cottage_e"
const FLAGON := "sunken_flagon_tavern"

var checks := 0
var fails := 0
var _orphans0 := 0
var _valley: LivingValley


class NoHouse extends ValleyWeave:
	func _bought_home(_slot: int) -> Dictionary:
		return {}


class NoLock extends ValleyWeave:
	func _bought_home(slot: int) -> Dictionary:
		var h := _town_homes()
		var ids := h.homes_of(slot)
		return h.house_by_bid(ids[0]) if not ids.is_empty() else {}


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
		await physics_frame
		await process_frame


## Long enough for the family's and the weave's own ticks to have run.
func _ticks() -> void:
	await _frames(int(ValleyWeave.TICK_S * 60.0) * 2 + 10)


## A key press through the engine's input path: the valley, the family's cards and the wait card each listen for theirs.
func _press(action_id: StringName) -> void:
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(action_id, down))
		await _frames(2)


func _use() -> void:
	(_valley.hud as ValleyHUD).ask_prompt_now()        # (he reads the screen where he stands: LifeJourney.press)
	await _press(&"interact")
	await _frames(2)


func _card(v: LivingValley, id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _go_door(v: LivingValley, hs: Dictionary) -> void:
	await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


## Everything written on `n`, a card or a page.
static func _text(n: Node) -> String:
	var out := ""
	if n is Label or n is RichTextLabel or n is Button:
		out = String(n.get(&"text")) + "\n"
	for c in n.get_children():
		out += _text(c)
	return out


## Reads the deed beside the house's door by the interact key; what its card says.
func _door_text(v: LivingValley, hs: Dictionary) -> String:
	await LJ.at_home(self, v, hs, "deed")
	return _text(v.hud_orchestrator.interaction_card) if not LJ.card_ids(v).is_empty() else ""


func _credit(v: LivingValley, slot: int, up_to: int) -> void:
	var homes := ValleyHomes.of(v.session)
	homes.purse_move(slot, up_to - homes.purse_of(slot))


func _agent(v: LivingValley, key: String) -> ValleyResidents.Agent:
	return v.ai_director.residents.agent(key)


func _dist(v: LivingValley, key: String, door: Vector3) -> float:
	var a := _agent(v, key)
	return Vector2(a.pos.x - door.x, a.pos.z - door.z).length()


func _where(v: LivingValley, key: String, door: Vector3) -> String:
	var a := _agent(v, key)
	var m := ValleyFamily.of(v).minute_of_day()
	return "%02d:%02d %s/%s, %.1f from the door" % [m / 60, m % 60, a.activity, a.phase, _dist(v, key, door)]


func _talk_to(v: LivingValley, key: String) -> bool:
	var talk := ValleyTalk.of(v)
	for _try in 6:
		var a := _agent(v, key)
		if a != null and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) \
				and not (a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT):
			LJ.stand(v, a.pos + Vector3(0.9, 0.0, 0.0), a.pos)
			await _frames(1)
			await _use()
			if talk.is_open() and talk.talking_key == key:
				return true
			await _bye(v)
		await _frames(20)
	return false


func _bye(v: LivingValley) -> void:
	var talk := ValleyTalk.of(v)
	if talk.is_open():
		talk.choose("farewell")
		await _frames(2)
		talk.close()
	await _frames(2)


static func _has_row(resp: Dictionary, id: String) -> bool:
	return (resp.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == id)


func _night(v: LivingValley) -> void:
	await LJ.stand_for_rest(self, v)
	await _use()
	if not await LJ.answer_inn(self, v):
		print("  no night at the Flagon: '%s', card %s" % [LJ.prompt(v), str(ValleyRest.of(v).choice_ids())])
	await _frames(6)


## The wait key and its card, an hour (or to dusk) at a time, until `minute` of the day has come.
func _wait_until(v: LivingValley, minute: int) -> void:
	var vf := ValleyFamily.of(v)
	var rq := ValleyRest.of(v)
	for _n in 26:
		if vf.minute_of_day() >= minute:
			return
		await _press(&"rest_wait")
		await _frames(2)
		if not rq.card_open():
			return
		var id := "wait_dusk" if rq.choice_ids().has("wait_dusk") and minute > ValleyOrientation.SLEEP_FROM_HOUR * 60 else "wait_hour"
		await _card(v, id)


func _court_and_wed(v: LivingValley, slot: int) -> bool:
	var vf := ValleyFamily.of(v)
	var talk := ValleyTalk.of(v)
	var key := ""
	var npc := 0
	# QA audit 6: "Court ..." stood in every first talk. Today nobody met for the first time has the row; tomorrow they do.
	var met := 0
	var forward := 0
	for a0: ValleyResidents.Agent in v.ai_director.residents.agents:
		if met >= 5 or a0.age != "adult" or a0.key in ["children", "night_watch", "baker", "marta_quillfeather"] or not await _talk_to(v, a0.key):
			continue
		met += 1
		forward += 1 if _has_row(talk.last_response, "family:court") else 0
		await _bye(v)
	_gate("FH1a", met >= 3 and forward == 0, "nobody is to be courted in the first talk", "%d met, %d with the row" % [met, forward])
	await _night(v)
	# At first light most are still indoors or on their way to work: looked for again as the morning goes on.
	for _round in 8:
		for a: ValleyResidents.Agent in v.ai_director.residents.agents:
			if a.age != "adult" or a.key in ["children", "night_watch", "baker", "marta_quillfeather"] or not await _talk_to(v, a.key):
				continue
			for _t in 6:                             # courting is offered once they know each other a little
				if _has_row(talk.last_response, "family:court"):
					break
				await _bye(v)
				if not await _talk_to(v, a.key):
					break
			if not talk.is_open():
				continue
			if _has_row(talk.last_response, "family:court") and String(talk.choose("family:court").get("outcome", "")) != "refused":
				key = a.key
				npc = talk.talking
				break
			await _bye(v)
		if key != "":
			break
		await _frames(400)
	if key == "":
		for a2: ValleyResidents.Agent in v.ai_director.residents.agents:      # why nobody: said, for whoever reads the red row
			var id2 := int(v.session.deeds.store.person_by_key(StringName(a2.key)))
			print("  nobody to court: %s phase %s %s, %s" % [a2.key, str(a2.phase), a2.activity, str(vf.court_status(slot, id2)) if id2 != 0 else "no person"])
		print("  at %02d:%02d" % [v.session.deeds.chronicle_tick() / 60 % 24, v.session.deeds.chronicle_tick() % 60])
		return false
	for _day in 10:
		if int(vf._suitor(slot, npc).get("approval", 0)) >= 80:
			break
		var found: bool = talk.is_open() or await _talk_to(v, key)
		for _h in 12:                            # who keeps indoors at this hour is out at another
			if found or _agent(v, key).phase != ValleyResidents.PH_INDOORS:
				break
			ValleyLawLife.pass_minutes(v, 60)
			await _frames(30)
			found = await _talk_to(v, key)
		var ag := _agent(v, key)
		print("  day %d: %s %s, approval %d, purse %d%s" % [_day, key, "met" if found else "not met", int(vf._suitor(slot, npc).get("approval", 0)), v.session.surfaces.coin_of(slot),
			"" if found else " (phase %s, %s, talk '%s')" % [str(ag.phase) if ag != null else "gone", str(ag.act) if ag != null else "", str(talk.last_response.get("lines", [])).left(200)]])
		if found:
			if not _has_row(talk.last_response, "family:walk"):
				talk.choose("family:court")
			talk.choose("family:walk")
			talk.choose("family:gift:" + vf.favorite_gift(npc))
		await _bye(v)
		await _night(v)
	if not await _talk_to(v, key):
		return false
	talk.choose("family:court")
	talk.choose("family:propose")
	await _bye(v)
	for _n in 3:
		await _night(v)
		if vf.wedding_open(slot):
			break
	LJ.stand(v, vf.green_pos + Vector3(0.5, 0, 0.5))
	await _frames(3)
	await _use()
	if not vf.card_open():
		return false
	vf.card_choose("vows")
	await _ticks()
	return not (vf.state(slot).get("spouse", {}) as Dictionary).is_empty()


## Puts `faulty` in the weave's place, as the valley built it, and gives the two ticks time.
func _swap_weave(v: LivingValley, w: ValleyWeave) -> void:
	var old := ValleyWeave.find(v)
	v.remove_child(old)
	old.free()
	w.name = ValleyWeave.NODE_NAME
	w.host = v
	v.add_child(w)
	w.build(v.world)
	await _ticks()


func _run() -> void:
	_orphans0 = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_family_home")
	var v: LivingValley = j.get("v")
	_valley = v
	_gate("FH0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	await _frames(30)
	var slot := v.local_slot
	var homes := ValleyHomes.of(v.session)
	var vf := ValleyFamily.of(v)
	var east := homes.house(SITE)
	var bid := int(east["bid"])

	_credit(v, slot, 500)
	await _go_door(v, east)
	await _use()
	await _card(v, "home_buy")
	_gate("FH1", homes.owner_of(bid) == slot and LJ.prompt(v).contains("Your home"), "Eastgate Cottage is bought at its door", LJ.prompt(v))

	var wed := await _court_and_wed(v, slot)
	var w := ValleyWeave.find(v)
	var sp: Dictionary = vf.state(slot).get("spouse", {})
	var spouse := String(sp.get("name", ""))
	var board := str(v.session.notice_feed.get_journal(slot)) + str(v.session.notice_feed.get_notice_board(slot, v.session.active_settlement_id))
	_gate("FH2", wed and vf.spouse_home(slot) == LOT and w.moved_in == 1 and w.last_toast.contains("Eastgate Cottage")
		and board.contains("made their home in Eastgate Cottage") and not board.contains("south of Belorgard"),
		"wed: the spouse moves into the bought house, told once by its name", "home=%s moved=%d toast=%s" % [vf.spouse_home(slot), w.moved_in, w.last_toast])
	if not wed:
		_end(j)
		return

	await _wait_until(v, 22 * 60)
	await _ticks()
	var key := String(sp["key"])
	var door := ValleyHomesLife.door_point(east)
	var seen := PackedStringArray([_where(v, key, door)])
	var late := vf.minute_of_day() >= 22 * 60
	var said := await _door_text(v, east)
	if _agent(v, key).phase != ValleyResidents.PH_INDOORS and _dist(v, key, door) > 6.0:
		_gate("FH3", said.contains(spouse + " is out just now") and not said.contains("meets you"), "still out, the door says so", seen[0])
	await _card(v, "home_leave")
	for _n in 5:
		if _agent(v, key).phase == ValleyResidents.PH_INDOORS:
			break
		await _press(&"rest_wait")
		await _card(v, "wait_hour")
		await _ticks()
		seen.append(_where(v, key, door))
	_gate("FH3", late and _agent(v, key).phase == ValleyResidents.PH_INDOORS and _dist(v, key, door) < 2.5,
		"the spouse's night is at Eastgate Cottage", "; ".join(seen))

	said = await _door_text(v, east)
	_gate("FH4", said.contains(spouse + " meets you at the door"), "the door's card greets the player by the spouse's name", said.replace("\n", " | ").left(160))
	await _card(v, "home_leave")

	# A39: the room behind the door. The spouse stands in it while the player is there, and is spoken to like anybody.
	await LJ.at_home(self, v, east, "in")
	await _frames(40)
	var room := (ValleyLife.of(v).provider("property") as ValleyHomesLife).room
	var fr := room.frame(v, SITE)
	var here := _agent(v, key)
	var stands: bool = room.within.has(key) and here.phase == ValleyResidents.PH_AT and ValleyHouseRoom.in_house(fr, here.pos)
	var spoke := false
	if stands:
		for k in 8:                    # beside them, on the floor they stand on
			v.world.teleport_player(v.player_actor, here.pos + Vector3(0.8, 0.1, 0.0).rotated(Vector3.UP, TAU * float(k) / 8.0))
			LJ.face(v, here.pos)
			await _frames(6)
			if LJ.prompt(v).contains("Talk to"):
				break
		await _use()
		spoke = ValleyTalk.of(v).is_open() and ValleyTalk.of(v).talking_key == key
		await _bye(v)
	await LJ.out_of_house(self, v, east)
	await _frames(40)
	_gate("FH4", stands and spoke and _agent(v, key).phase == ValleyResidents.PH_INDOORS and room.within.is_empty(),
		"inside, the spouse stands in the room and is spoken to; when he goes the door is shut behind them", "stands %s spoke %s, then %s" % [stands, spoke, _where(v, key, door)])

	var moved_day := int((vf.state(slot)["spouse"] as Dictionary).get("home_moved_day", -1))
	var told := w.moved_in
	var weave_id := w.get_instance_id()
	await _press(&"quick_save")
	await _frames(3)
	await _press(&"quick_load")
	await _ticks()
	homes = ValleyHomes.of(v.session)
	vf = ValleyFamily.of(v)
	w = ValleyWeave.find(v)
	if w.get_instance_id() != weave_id:
		told = 0             # a weave built anew has told nothing yet
	said = await _door_text(v, east)
	_gate("FH5", vf.spouse_home(slot) == LOT and said.contains(spouse) and int((vf.state(slot)["spouse"] as Dictionary).get("home_moved_day", -2)) == moved_day
		and w.moved_in == told, "a save and reload keep the family there; not told again", "home=%s moved=%d told %d, the day %s was %d; the door: %s; the words '%s'" % [vf.spouse_home(slot), w.moved_in, told, (vf.state(slot)["spouse"] as Dictionary).get("home_moved_day", -2), moved_day, said, LJ.prompt(v)])
	await _card(v, "home_leave")

	# Three weeks unpaid (code: an empty purse, the days run at once), the reckoning by the valley's own tick.
	_credit(v, slot, 0)
	for _d in 3:
		v.session.chronicle.call(&"advance_days", 7)
		_credit(v, slot, 0)
		await _ticks()
	var out_toast := w.last_toast
	_gate("FH6", homes.is_seized(slot, bid) and vf.spouse_home(slot) == FLAGON and out_toast.contains(spouse) and out_toast.contains("Flagon"),
		"three weeks unpaid: the door is shut and the spouse is back at the Flagon, said", "home=%s toast=%s" % [vf.spouse_home(slot), out_toast])
	w.last_toast = ""
	await _ticks()
	_gate("FH6", w.last_toast == "", "it is said once", w.last_toast)

	await _swap_weave(v, NoLock.new())
	_gate("FH9", homes.is_seized(slot, bid) and vf.spouse_home(slot) == LOT, "planted fault: a house taken without asking its door is caught by FH6's question", vf.spouse_home(slot))
	await _swap_weave(v, ValleyWeave.new())
	w = ValleyWeave.find(v)

	_credit(v, slot, 200)
	await _go_door(v, east)
	var at_door := "'%s' for %s" % [LJ.prompt(v), v.interact_target().get("id", "nothing")]
	await _use()
	at_door += ", then the card %s, a talk %s" % [LJ.card_ids(v), ValleyTalk.of(v).is_open()]
	var paid := await _card(v, "home_pay")
	await _ticks()
	_gate("FH7", paid and homes.door_open_for(slot, bid) and vf.spouse_home(slot) == LOT and w.last_toast.contains("back in Eastgate Cottage"),
		"paid at the door: the family is home again, said", "home=%s toast=%s; at the door %s, paid %s" % [vf.spouse_home(slot), w.last_toast, at_door, paid])
	ValleyLife.of(v).provider("property").call(&"close_card")
	await _frames(2)
	said = await _door_text(v, east)
	_gate("FH7", said.contains(spouse + (" meets you at the door" if w._spouse_in(slot) else " is out just now")), "and the door names them again", _where(v, key, door))
	await _card(v, "home_leave")

	await _swap_weave(v, NoHouse.new())
	said = await _door_text(v, east)
	_gate("FH8", vf.spouse_home(slot) == FLAGON and not said.contains(spouse), "planted fault: no bought home found is caught by FH2's and FH4's questions", vf.spouse_home(slot))
	await _card(v, "home_leave")
	await _swap_weave(v, ValleyWeave.new())

	await _page_p(slot, homes, bid)
	_end(j)


## Page P over the journey's own deeds: the house is listed, its row has no Lease and no Transfer, and a press of every
## button on the overview leaves the deed with the player. Planted: the model's transfer, kept, does lose it.
func _page_p(slot: int, homes: ValleyHomes, bid: int) -> void:
	var prog: ProgressionWorld = homes._progression()
	var scr := CompanionsPropertyScreen.new()
	root.add_child(scr)
	scr.bind(slot, prog, "hearthfolk")
	await _frames(2)
	var row := scr.find_child("PropActionRow", true, false)
	var names: Array = row.get_children().map(func(n: Node) -> String: return String(n.name)) if row != null else []
	if row != null:
		for b: Node in row.get_children():
			if is_instance_valid(b) and b is Button:
				(b as Button).pressed.emit()
				await _frames(1)
	_gate("FH10", names == ["SetHearthBtn"] and homes.owner_of(bid) == slot, "page P keeps 'Make it home' and offers no Lease and no Transfer; the house stays yours", str(names))
	scr.transfer_property_deed(bid, -1)
	_gate("FH10", homes.owner_of(bid) != slot, "planted fault: the old button's call would have lost it", "owner=%d" % homes.owner_of(bid))
	scr.queue_free()
	await _frames(2)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _orphans0
	_gate("FH_ORPH", orphans <= 0, "no orphan nodes at the end", "delta=%d" % orphans)
	print("LIFE FAMILY HOME: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
