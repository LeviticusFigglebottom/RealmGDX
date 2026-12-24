extends "res://tests/life/test_life_law.gd"
## Lane DG way (a): out of the lock-up by a hole under its bars, from New Journey. The theft, the watch and the arrest
## are the player's own (test_life_law's steps: walk, E, the cards); then every step is E and a button of the card.
##   CW1  in the lock-up the card offers the spoon; with it, digging; the earth under the straw really goes
##   CW2  a spoon is slow: an hour is a tenth of the way or less, and does not let him out (fault: "go under" is not offered)
##   CW3  served out, he is let go, and the hole is still there; after quick save and quick load too
##   CW4  taken again (setup: the sentence is given by the test) with a pick in his pack he cuts it through (heard, he sits it out and is taken again)
##   CW5  under the bars: he stands beyond them, is not serving, and what the watch held stays with it
##   CW6  nobody misses him before the morning round (fault: no charge yet); at the round the watch has his name again
##   CW7  two days later the floor is laid in stone, and a spoon cannot cut it
##   CW8  taken again he sits the hours he still owed as well, once, and the watch still has the pack he left
##   LW20 zero script errors, zero orphans (the parent suite's own last check)
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_cell_e2e.gd

const StandIn := preload("res://scenes/valley/dg/tests/earth_stand_in.gd")


func key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


func ways() -> EarthWays:
	return EarthWays.of(v)


func at_card() -> PackedStringArray:
	for _i in 6:
		if not LJ.card_ids(v).is_empty():
			break
		await key(KEY_E)
		await _frames(2)
	return LJ.card_ids(v)


func settle() -> void:
	var e := EarthWaysEarth.node(v)
	if e != null and e.has_method(&"settle"):
		e.call(&"settle")
	await _frames(4)


func beyond() -> float:
	var g := ways().cell.line_of(v)
	return (v.player_actor.global_position - (g.at as Vector3)).dot(g.dir as Vector3)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "dg_cell")
	v = j.get("v")
	if not _gate("CW0", bool(j.get("ok", false)) and ways() != null, "New Journey boots the valley with the ways in it", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	slot = v.local_slot
	if EarthWaysEarth.node(v) == null:
		StandIn.under(v)
		print("  (no ValleyEarth in this tree: the stand-in holds the ground)")
	await _frames(4)
	await _rest()
	var st := await _manned_stall(func(r: Dictionary) -> float: return float(_near(r, 4.0) * 10 + _near(r, 10.0)))
	if st.is_empty():
		_gate("CW0", false, "a stall to steal from")
		await _end(j, base_orphans)
		return
	await _named_theft(st)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and not (dp().is_card_open() and "arrest:jail" in LJ.card_ids(v)):
		await _frames(5)
	await _press_card("arrest:jail")
	await _frames(6)
	if not _gate("CW0", law().serving(slot), "a theft, the watch, and the lock-up", "%d h" % int(law().sentence(slot).get("hours", 0))):
		await _end(j, base_orphans)
		return

	# ---- CW1, CW2: the spoon
	var ids := await at_card()
	var had := "earth_spoon" in ids and not ("earth_dig" in ids)
	await _press_card("earth_spoon")
	await _frames(3)
	ids = await at_card()
	var p0 := ways().cell.progress(v)
	var tk0 := tick()
	var spells := 0
	for _i in 8:
		await _to_night()
		if "earth_spoon" in await at_card():             # he was heard: another bowl, another spoon
			await _press_card("earth_spoon")
			await _frames(3)
		if not ("earth_dig" in await at_card()):
			break
		await _press_card("earth_dig")
		await _frames(3)
		spells += 1
		if ways().cell.progress(v) > p0:
			break
	await settle()
	var p1 := ways().cell.progress(v)
	print("  the spoon: %d spells, %.3f -> %.3f, said: %s" % [spells, p0, p1, str(ways().lines.slice(-3))])
	_gate("CW1", had and p1 > p0 and spells > 0, "the spoon from the bowl digs under the straw", "%.0f%% after %d spells, %d min" % [p1 * 100.0, spells, tick() - tk0])
	_gate("CW2", p1 < 0.15 and not ("earth_out" in await at_card()), "FAULT held: a hole not cut through offers no way out", "%.0f%%" % (p1 * 100.0))

	# ---- CW3: served out, and the hole stays
	await at_card()
	await _press_card("wait_out")
	await _frames(6)
	var p2 := ways().cell.progress(v)
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(12)
	if EarthWaysEarth.node(v) == null:
		_gate("CW3", false, "the ground is there after a load")
	await settle()
	var p3 := ways().cell.progress(v)
	_gate("CW3", not law().serving(slot) and is_equal_approx(p2, p1) and is_equal_approx(p3, p1), "let out, the hole stays, and after a load", "%.3f %.3f %.3f" % [p1, p2, p3])

	# ---- CW4: again, with a pick
	EarthWays.give_thing(v, slot, "quarry_pick")          # setup: the foreman sells it (test_n_land_e2e buys one by key)
	law().ledger(slot).add_goods(slot, ValleyLaw.GOODS_ID, 1, {"stolen": false})   # setup: a ware of his own; stolen ones the watch keeps when it lets him out
	var whole := EarthWaysEarth.way_through(v, ways().cell.path(v))
	var n4 := 0
	var held := 0
	for _try in 5:                                             # heard, he loses the pick for that sentence: it goes better the next time
		law().start_sentence(slot, 30, "taken up on the road")     # setup: the second arrest
		life()._place_in_cell(v)
		await _frames(6)
		held = law().held_count(slot)
		await _to_night()
		for _i in 6:
			if "earth_out" in await at_card() or ways().cell.tool(v, slot) != "pick" or not law().serving(slot):
				break
			await _press_card("earth_dig")
			await _frames(3)
			n4 += 1
			await _to_night()
		if ways().cell.progress(v) >= 0.999 and law().serving(slot):
			break
		print("  heard at it, or out of time (%.0f%%); he sits it out" % (ways().cell.progress(v) * 100.0))
		if law().serving(slot):
			await at_card()
			await _press_card("wait_out")
		await _frames(80)
	await settle()
	var pick_kept := int(EarthWaysSave.state_of(v.session).of_slot(slot).get("no_pick", 0)) == 0
	print("  the pick: %d spells, through %s, pick kept %s, left %d min, said %s" % [n4, ways().cell.progress(v), pick_kept, law().minutes_left(slot), str(ways().lines.slice(-3))])
	_gate("CW4", "earth_out" in await at_card() , "by night, with a pick, it is cut through", "%d spells" % n4)
	_gate("CW4", not whole and EarthWaysEarth.way_through(v, ways().cell.path(v)), "the ground itself says there is a way under the bars, and there was none before (fault held)")

	# ---- CW5: under the bars
	var in0 := beyond()
	await _press_card("earth_out")
	await _frames(20)
	_gate("CW5", not law().serving(slot) and in0 < 0.0 and beyond() > 0.8 and law().pack_goods(slot).is_empty() and held > 0,
		"he stands beyond the bars, free, and his pack on its peg", "%.1f m -> %.1f m, held %d" % [in0, beyond(), held])
	await _frames(30)
	_gate("CW5", beyond() > 0.8 and not law().serving(slot), "and is not put back")

	# ---- CW6: the morning round
	var b0 := law().bounty(slot)
	var gone: Dictionary = EarthWaysSave.state_of(v.session).of_slot(slot).get("gone", {})
	_gate("CW6", int(gone.get("found", 1)) == 0 and int(gone.get("round", 0)) > tick(), "FAULT held: before the round nobody has missed him", "bounty %d, round in %d min" % [b0, int(gone.get("round", 0)) - tick()])
	await _away()
	ValleyLawLife.pass_minutes(v, int(gone.get("round", 0)) - tick() + 70)      # (the Chronicle steps by its hour)
	await _frames(60)
	var found := int((EarthWaysSave.state_of(v.session).of_slot(slot).get("gone", {}) as Dictionary).get("found", 0)) == 1
	_gate("CW6", found and law().bounty(slot) > b0 and _charged(), "the round finds straw, a hole and nobody: he is wanted for it", "bounty %d -> %d: %s" % [b0, law().bounty(slot), law().charge_words(slot)])

	# ---- CW7: stone
	ValleyLawLife.pass_minutes(v, 2 * 1440 + 70)
	await _frames(60)
	await settle()
	_gate("CW7", ways().cell.paved(v) and ways().cell.progress(v) < 0.02, "two days on the floor is stone", "%.2f" % ways().cell.progress(v))
	EarthWaysSave.state_of(v.session).of_slot(slot).merge({"spoon": 1, "no_pick": 1}, true)
	var pr := ways().cell.progress(v)
	var r7 := ways().cell.dig_spell(v, slot)
	_gate("CW7", ways().cell.progress(v) == pr and String(r7.line) == EarthWays.word("cell_hint_stone"), "and a spoon only sings on it")

	# ---- CW8: taken again: the rest of the old sentence is served with the new one, and the pack is still on its peg
	var owes := law().owed_hours(slot)
	law().start_sentence(slot, 4, "test")
	await _frames(30)
	var left := law().minutes_left(slot)
	var want := mini(4 + owes, ValleyLaw.SENTENCE_MAX_H) * 60
	_gate("CW8", owes > 0 and absi(left - want) <= 5 and law().owed_hours(slot) == 0 and left > 4 * 60 + 5,
		"taken again he sits what he still owed as well, once", "%d h owed, %d min to sit, %d wanted" % [owes, left, want])
	_gate("CW8", law().held_count(slot) >= held, "and the watch still has the pack he left", "%d of %d" % [law().held_count(slot), held])
	law().release(slot, true)
	_gate("CW8", law().owed_hours(slot) == 0 and not law().serving(slot), "let out, he owes nothing more")
	await _end(j, base_orphans)


## Waits in the lock-up by its card ("wait an hour") until the watch sleeps.
func _to_night() -> void:
	for _i in 24:
		if EarthWays.in_hours(EarthWays.minute_of_day(v), [21, 4]) or not law().serving(slot):
			return
		if posmod(21 * 60 - EarthWays.minute_of_day(v), 1440) > law().minutes_left(slot) - 60:
			return                                     # he will be out before the dark: by day, then
		if not ("wait_hour" in await at_card()):
			return
		await _press_card("wait_hour")
		await _frames(3)


func _away() -> void:
	await LJ.walk_to(self, v, life().places(v).cell + Vector3(24.0, 0.0, 10.0), 0.0)


func _charged() -> bool:
	for c: Dictionary in law().open_charges(slot):
		if String(c.get("subtype", "")) == ValleyLaw.BREAK_SUBKIND:
			return true
	return false

