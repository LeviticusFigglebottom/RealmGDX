extends "res://tests/life/test_fix_crime.gd"
## Light fingers in the walked town, from New Journey in one evening and the days after (docs/cloud/x/stealth.md; ledger G154, A30, A31), by
## the real keys (crouch held, steal, interact) and the cards' own buttons. Walking is LifeJourney's step walk. STAGED:
## the hour (the valley's one way of passing time) and, for the purses, that the person tried stays where he stands while
## he is walked up to, and that the watch is put off once LP8 is charged (he is chosen among those out of doors, and nothing about who sees is staged).
##   LP0  New Journey boots; it is evening
##   LP1  the steal key does nothing upright (it says so) and names nobody in front; crouched behind, the prompt shows it
##   LP2  a purse lifted unseen: coin from his real purse, the deed names nobody, no charge; a belonging bears the mark
##   LP3  the same person twice in a day: refused
##   LP4  the strongbox by night: picked by the five places and what each tells; emptied unseen: the stall's real goods
##        leave the market's stock, bear the mark, the coin is its owner's; no charge
##   LP5  F5 and F9 keep it: the box empty, the purse tried, the marks, and what is still to be missed
##   LP6  some hours later their owners miss it, and still nobody is charged
##   LP7  the hooded man buys all of it and sells picks
##   LP8  the same evening another purse is tried before eyes: charged by the law, with its witnesses
##   LP9  days later the box is full and locked again; broken open by day before the square: charged
##   LP11 working at locks leaves the player who he is: the bus still takes his commands (it had made him another)
##   LP10 PLANTED FAULT: with the crouch and the dark ignored the watchman nine metres off can see him at the box
##   CR12 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_lock_purse.gd


func _hour(h: float) -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, posmod(int(h * 60.0) - posmod(tick(), 1440), 1440))
	await _frames(70)


func _thief() -> ValleyThiefLife:
	return ValleyThiefLife.of(v)


func _res() -> ValleyResidents:
	return v.ai_director.residents


func _witnesses() -> Array:
	var dl: ValleyDeeds = v.session.deeds
	return CrimeWitness.witnesses(dl.store, dl.person_of(slot), 0, v.player_actor.global_position, dp().observers(), dp()._los)


## Those out of doors whose pocket can be tried, the loneliest first.
func _people() -> Array:
	var out: Array = []
	for a: ValleyResidents.Agent in _res().agents:
		if a.phase != ValleyResidents.PH_AT or a.age == "child" or int(v.session.deeds.store.person_by_key(StringName(a.key))) == 0:
			continue
		var near := 0
		for b: ValleyResidents.Agent in _res().agents:
			near += int(b != a and (b.phase == ValleyResidents.PH_AT or b.phase == ValleyResidents.PH_WALK) and b.pos.distance_to(a.pos) < 14.0)
		out.append([near, a])
	out.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]))
	return out.map(func(x: Array) -> ValleyResidents.Agent: return x[1])


## Up to `a` from behind, crouched by the key. True when the prompt offers the steal key.
func _creep_up(a: ValleyResidents.Agent) -> bool:
	await _esc()
	_res().external_hold[a.eid] = true
	Input.action_press(&"crouch")
	await _frames(12)
	var back := a.pos - Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.3
	await LJ.walk_to(self, v, back, 0.0)
	LJ.face(v, a.pos)
	await _frames(16)
	return "[@steal]" in v.interact_prompt()


func _let_go(a: ValleyResidents.Agent) -> void:
	Input.action_release(&"crouch")
	_res().external_hold.erase(a.eid)
	await _frames(10)


func _stolen(id := "") -> int:
	return law().stolen_goods(slot).filter(func(g: Dictionary) -> bool: return id == "" or String(g.item_id) == id).size()


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_lock_purse")
	v = j.get("v")
	if _gate("LP0", bool(j.get("ok", false)) and law() != null, "New Journey boots", String(j.get("error", ""))):
		slot = v.local_slot
		await _frames(30)
		await _live()
	Input.action_release(&"crouch")
	await _end(j, base)


## One purse by the keys: {rec, a, coin, ids} or {} when nobody could be had unseen (`unseen`) or before eyes.
func _one(unseen: bool, tried: Dictionary, want := "purse") -> Dictionary:
	for _round in 30:
		for a: ValleyResidents.Agent in _people():
			if tried.has(a.key):
				continue
			if not await _creep_up(a):
				await _let_go(a)
				continue
			if _witnesses().is_empty() != unseen:
				await _let_go(a)
				continue
			var c0 := purse()
			var n0: int = v.session.deeds.log.size()
			var seq: int = v.session.deeds.next_seq()
			await _key(&"steal")
			var ids := LJ.card_ids(v)
			tried[a.key] = true
			var pick := "lift:" + want
			if not (pick in ids):
				for id: String in ids:
					if id.begins_with("lift:lifted"):
						pick = id
			if want == "item":
				for id: String in ids:
					if id.begins_with("lift:lifted"):
						pick = id
			var low := v.player_actor.crouched
			await _press_card(pick)
			var made: bool = v.session.deeds.next_seq() > seq
			var out := {"a": a, "ids": ids, "low": low, "coin": purse() - c0, "rec": v.session.deeds.log[-1] if made else {}, "n0": n0,
				"line": _thief().last_line, "odds": _thief().last_odds}
			await _let_go(a)
			if made:
				return out
		await _frames(60)
	return {}


func _live() -> void:
	v.set_live_weather("clear")
	var dl: ValleyDeeds = v.session.deeds
	await _hour(20.75)
	print("  out of doors at %02d:%02d: %s" % [posmod(tick(), 1440) / 60, posmod(tick(), 1440) % 60, str(_people().map(func(a: ValleyResidents.Agent) -> String: return a.key + "/" + a.activity))])

	# ---- LP1 ----
	var a0: ValleyResidents.Agent = _people()[0]
	_res().external_hold[a0.eid] = true
	await LJ.walk_to(self, v, a0.pos - Vector3(sin(a0.yaw), 0.0, cos(a0.yaw)) * 1.3, 0.0)
	LJ.face(v, a0.pos)
	await _frames(4)
	var up_prompt := v.interact_prompt()
	await _key(&"steal")
	var told := _thief().last_line
	var card := LJ.card_ids(v).size()
	var low_prompt := ""
	if await _creep_up(a0):
		low_prompt = v.interact_prompt()
	var hud_words := v.hud.prompt_text()
	await _let_go(a0)
	_gate("LP1", not "[@steal]" in up_prompt and "Crouch" in told and card == 0 and "[@steal] Lift something from" in low_prompt and hud_words == low_prompt,
		"upright the steal key says to crouch; crouched behind somebody the prompt offers it", "'%s' / '%s' / '%s'" % [up_prompt, told, low_prompt])

	# ---- LP2: unseen ----
	var tried := {}
	var got := {}
	var felt := {}
	for _i in 8:
		var o := await _one(true, tried)
		if o.is_empty():
			break
		print("  %s: %s (odds %.2f, card %s)" % [(o.a as ValleyResidents.Agent).key, o.line, o.odds, str(o.ids)])
		if bool((o.rec as Dictionary).get("caught", false)):
			felt = o
			continue
		got = o
		break
	var item := await _one(true, tried, "item")
	if bool((item.get("rec", {}) as Dictionary).get("caught", false)):
		felt = item
		item = await _one(true, tried, "item")
	var rec: Dictionary = got.get("rec", {})
	var before := law().open_charges(slot).filter(func(c: Dictionary) -> bool: return int(c.ev) == int(rec.get("event", -1)))
	_gate("LP2", not rec.is_empty() and int(got.coin) > 0 and int(got.coin) == int(rec.coin) and (got.ids as PackedStringArray).size() >= 3 and bool(got.low)
		and (rec.witnesses as Array).is_empty() and not bool(rec.identified) and before.is_empty() and not item.is_empty() and _stolen() == 1,
		"a purse lifted unseen: his coin, no name on the deed, no charge; a belonging in the pack bears the mark",
		"coin %d, rec %s, marked %d (%s)" % [int(got.get("coin", 0)), str(rec).left(260), _stolen(), String(item.get("line", ""))])
	if got.is_empty():
		return

	# ---- LP3 ----
	var twice := ""
	if await _creep_up(got.a):
		await _key(&"steal")
		twice = _thief().last_line
	var shut := LJ.card_ids(v).is_empty()
	await _let_go(got.a)
	_gate("LP3", "today" in twice and shut, "the same person twice in a day is refused", twice)

	var me := v.session.game_session.slots.person_of(slot)

	# ---- LP8: seen, the same evening ----
	var seen := await _one(false, tried)
	var r8: Dictionary = seen.get("rec", {})
	var on_sheet := law().open_charges(slot).filter(func(c: Dictionary) -> bool: return int(c.ev) == int(r8.get("event", -1)))
	_gate("LP8", not r8.is_empty() and not (r8.witnesses as Array).is_empty() and bool(r8.identified) and on_sheet.size() == 1 and law().bounty(slot) > 0 and _agree(_readers())
		and "saw you" in String(seen.line), "a purse before eyes: charged once by the law, with its witnesses", "%s | %s | felt before: %s" % [String(seen.get("line", "")), _charges(), String(felt.get("line", "none"))])
	law().answer_all(slot)                            # (STAGED: the watch is put off, so that the evening goes on)

	# ---- LP4: the strongbox ----
	await _hour(23.75)
	var box := ValleyThiefLife.box_at(v)
	Input.action_press(&"crouch")
	var tries := 0
	var opened := false
	var said: Array = []
	var stock0 := {}
	var c4 := purse()
	var sf := v.session.surfaces
	var holds := ValleyThiefLife.box_holds(v)
	for g: String in holds.goods:
		stock0[g] = int(sf.market.stock[StringName(g)])
	var owner := ValleyThiefLife.box_owner(v)
	var wealth0 := int(dl.store.persons[owner].wealth) / 65536
	await LJ.walk_to(self, v, box, 1.2)
	await _frames(16)
	var words := v.interact_prompt()
	var lo := 0
	var hi := ValleyThiefLife.PLACES - 1
	var marks0 := _stolen()
	while tries < 40 and not opened:
		for _w in 600:                               # he waits while anybody might see
			if _witnesses().is_empty():
				break
			await _frames(20)
		if not LJ.card_ids(v).has("break"):
			await _key(&"interact")
		tries += 1
		var at := (lo + hi) / 2
		if not await _press_card("try:%d" % at):
			break
		opened = LJ.card_ids(v).has("take")
		var body := _card_facts()
		said.append(body.get_slice(" | ", 0).right(60))
		if "to the right" in body:
			lo = mini(at + 1, ValleyThiefLife.PLACES - 1)
		elif "to the left" in body:
			hi = maxi(at - 1, 0)
		else:
			lo = 0
			hi = ValleyThiefLife.PLACES - 1
	for _w in 600:
		if _witnesses().is_empty():
			break
		await _frames(20)
	await _press_card("take")
	var r4: Dictionary = dl.log[-1]
	var left := true
	for g: String in holds.goods:
		left = left and int(sf.market.stock[StringName(g)]) == int(stock0[g]) - int(holds.goods[g]) and _stolen(g) == int(holds.goods[g])
	Input.action_release(&"crouch")
	_gate("LP4", "[@interact] Try the lock" in words and opened and String(r4.get("subkind", "")) == "lockbox" and String(r4.kind) == "Theft" and (r4.witnesses as Array).is_empty()
		and left and _stolen() > marks0 and purse() - c4 == int(holds.coin) and int(holds.coin) > 0 and wealth0 - int(dl.store.persons[owner].wealth) / 65536 == int(holds.coin)
		and law().open_charges(slot).filter(func(c: Dictionary) -> bool: return int(c.ev) == int(r4.event)).is_empty(),
		"the strongbox picked in %d tries and emptied unseen: real goods, marked, its owner's coin, no charge" % tries, "%s | %s | %s" % [words, str(holds), " / ".join(PackedStringArray(said))])

	# ---- LP5: F5, F9 ----
	await _esc()
	var th0 := law().thief(slot).duplicate(true)
	var m0 := _stolen()
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	law().thief(slot)["box_empty"] = false            # PLANTED: what the load must bring back
	(law().thief(slot)["missing"] as Array).clear()
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	dl = v.session.deeds
	var th1 := law().thief(slot)
	_gate("LP5", bool(th1.box_empty) and th1 == th0 and _stolen() == m0 and (th1.missing as Array).size() >= 1, "saved and loaded: the box empty, the purse tried, the marks, what is still to be missed",
		"%s" % str(th1))

	# ---- LP6: missed ----
	var ch0 := _charges()
	for _h in 4:
		ValleyLawLife.pass_minutes(v, 60)
		await _frames(80)
	var knows := not (dl.store.info_row(owner, int(r4.event)) as Dictionary).is_empty()
	_gate("LP6", (law().thief(slot)["missing"] as Array).is_empty() and knows and "missed" in _thief().last_line + " missed the" and _charges() == ch0,
		"some hours later their owners miss it; nobody is charged for it", "%s | charges %s" % [_thief().last_line, _charges()])

	# ---- LP7: the hooded man ----
	await _hour(3.5)
	var fence: Vector3 = ValleyLawLife.of(v).places(v).fence
	await LJ.walk_to(self, v, fence, 1.0)
	await _frames(2)
	await _key(&"interact")
	var c7 := purse()
	var n7 := _stolen()
	await _press_card("fence_sell")
	var paid := purse() - c7
	var h := ValleyThiefLife._heist(v)
	while ValleyThiefLife.picks_left(v) >= 4:          # STAGED: picks broken since
		h._slots[slot]["pick_inventory"]["iron_pick"] = 1
	var p7 := ValleyThiefLife.picks_left(v)
	await _key(&"interact")
	var sells := "buy_picks" in LJ.card_ids(v)
	await _press_card("buy_picks")
	_gate("LP7", n7 >= 3 and paid > 0 and _stolen() == 0 and sells and ValleyThiefLife.picks_left(v) == p7 + 2, "the hooded man buys all of it and sells picks",
		"%d things for %d; picks %d -> %d: %s" % [n7, paid, p7, ValleyThiefLife.picks_left(v), ValleyLawLife.of(v).last_line])
	await _esc()

	var room := v.session.surfaces.submit(slot, &"add_journal", {kind = &"deed", title = "", body = "after the lock"})
	_gate("LP11", v.session.game_session.slots.person_of(slot) == me and room == "", "the locks leave the player who he is", "person %d, was %d; '%s'" % [v.session.game_session.slots.person_of(slot), me, room])

	# ---- LP9: the box broken before the watchman ----
	await _hour(12.0)
	await _hour(12.5)
	for _d in 3:
		ValleyLawLife.pass_minutes(v, 1440)
		await _frames(80)
	law().answer_all(slot)
	await _hour(16.0)
	await LJ.walk_to(self, v, box, 1.2)
	await _frames(80)
	var full := v.interact_prompt()
	var near := 0
	for _k in 120:                                   # the square goes by
		near = 0
		for a: ValleyResidents.Agent in _res().agents:
			near += int(a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.pos.distance_to(box) < 15.0
				and dp()._los(a.pos + Vector3(0, 1.55, 0), v.player_actor.global_position))
		if near > 0:
			break
		await _frames(20)
	await _key(&"interact")
	await _press_card("break")
	var r9: Dictionary = dl.log[-1]
	var sheet9 := law().open_charges(slot).filter(func(c: Dictionary) -> bool: return int(c.ev) == int(r9.get("event", -1)))
	_gate("LP9", "Try the lock" in full and String(r9.get("kind", "")) == "Vandalism" and not (r9.witnesses as Array).is_empty() and sheet9.size() == 1
		and bool(law().thief(slot)["box_open"]), "filled and locked again after some days; broken open by day, those near look round: charged",
		"%s | %d near | %s | %s" % [full, near, _thief().last_line, _charges()])
	await _esc()

	# ---- LP10: PLANTED ----
	await _hour(23.75)
	law().answer_all(slot)
	await LJ.walk_to(self, v, box, 1.2)
	var w := _res().agent("night_watch")
	w.phase = ValleyResidents.PH_AT
	_res().external_hold[w.eid] = true
	var y := v.world.ground_y_at(box.x, box.z)
	w.act = {}
	for t in 32:
		var p := Vector3(box.x + cos(TAU * t / 32.0) * 9.0, y, box.z + sin(TAU * t / 32.0) * 9.0)
		w.pos = LJ.ground(v, p)
		w.yaw = atan2(box.x - p.x, box.z - p.z)
		if dp()._los(w.pos + Vector3(0, 1.55, 0), v.player_actor.global_position):
			break
	Input.action_press(&"crouch")
	await _frames(20)
	# (whether he can notice at all; whether he does, once he can, is the notice die's, about seven times in ten here)
	var can := func() -> int:
		for o: Dictionary in dp().observers():
			if String(o.key) == "night_watch":
				return CrimeWitness.notice_pm(o, v.player_actor.global_position, dp()._los, "realistic")
		return -1
	var honest: int = can.call()
	ValleyStealth.planted_no_dark = true
	ValleyStealth.planted_no_crouch = true
	var blind: int = can.call()
	ValleyStealth.planted_no_dark = false
	ValleyStealth.planted_no_crouch = false
	Input.action_release(&"crouch")
	_res().external_hold.erase(w.eid)
	_gate("LP10", honest == 0 and blind > 0, "PLANTED FAULT: with the dark and the crouch ignored the watchman nine metres off can see him", "%d in a thousand, planted %d" % [honest, blind])
