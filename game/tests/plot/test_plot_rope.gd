extends "res://tests/plot/test_plot_join.gd"
## Cloud U plot (docs/cloud/u/PLOT.md): the gallows and the ways out of it. "The Open World", The Old Empire.
##   [SETUP] he has joined the realm's plot and it is found out (test_plot_join plays that by keys)
##   TOLD    before he joins, the card says what is left him if it comes out
##   PLEAD   from the cell, F5; everything he owns, at the odds on the card: prison instead, or not; F9 until both were seen
##   FRIEND  somebody who thinks well of him is on the card with the odds; heard, he walks free
##   BARS    out from under the rope, or caught, and then it is this midnight
##   NOBODY  nothing helped: the hour comes, and he wakes as nobody
## The world is looked for from seed 14 on: the land by the road decides how far out the banished is set (seeds 6, 7 and 10: 56 m, inside the 70 asked here).
## Run: godot --headless --path game --script res://tests/plot/test_plot_rope.gd


func _run() -> void:
	print("== under the rope ==")
	await _rope()
	print("plot_rope: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _cell_card() -> void:
	await _close_cards()
	LJ.face(v, ValleyLawLife.of(v).places(v).cell_door)
	await _frames(6)
	await _press(&"interact")
	await _frames(4)


## F9; not the first try (`h` > 0): an hour by the guard's card, and F5: another hour, another throw.
func _again(h: int) -> void:
	await _close_cards()
	await _press(&"quick_load")
	await _frames(30)
	if h > 0:
		await _cell_card()
		await _click("wait_hour")
		await _frames(4)
		await _close_cards()
		await _press(&"quick_save")
		await _frames(4)
	await _cell_card()


func _rope() -> void:
	if not await _open_world("rope", plot_world(14)):
		_ok("BOOT", "New Journey boots the valley", false)
		return
	var desk := v.session.plot_desk()
	desk.hear(0)
	_life()._st = desk.state(0)
	_ok("TOLD", "the offer says before he joins what is left him if it comes out", str(_life().spec(v, "offer").facts).contains("to plead for your life with all you own, to have a friend speak for you, or to break out")
		and String(desk.options(0).filter(func(o: Dictionary) -> bool: return String(o.id) == "join")[0].hint).contains("the gallows"))
	print("[SETUP] he joins, and the blow is struck too early")
	desk.issue(0, "join", {"quiet": true})
	await _wait(func() -> bool: return bool(_t().member), 5.0)
	for t: Dictionary in v.session.chronicle.call(&"plot_targets", desk.person_of(0), 4, 0):
		if bool(_plot().dares) or not bool(_plot().get("in_plot", false)):
			break
		desk.issue(0, "win_persuade:%d" % int(t.person), {"quiet": true})
	await _press(&"quick_save")
	await _frames(4)
	for k in 6:                              # the blow may fall well: then F9, and it is struck an hour later
		if k > 0:
			await _close_cards()
			await _press(&"quick_load")
			await _frames(30)
			for _h in k:
				await _flagon("wait_hour")
				await _step_out()
			desk = v.session.plot_desk()
		desk.issue(0, "strike", {"quiet": true})
		var came := str(desk.last_result(0).get("outcome", desk.last_result(0).get("reason", "")))
		print("     %s" % came)
		if came != "coup":
			break
	await _step_out()
	await _wait(func() -> bool: return _life().card_kind() == "fate", 30.0)
	_ok("TOLD", "the watch comes: the gallows, and a day", _card_text().contains("The sentence is the gallows"), _card_text())
	await _click("go")
	await _frames(10)
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	var lw := ValleyLaw.of(v.session)
	var heard := false
	var unheard := false
	for i in 9:
		if heard and unheard:
			break
		await _again(i)
		if i == 0:
			_ok("PLEAD", "the odds are on the card", _card_text().contains("Heard in %s of a hundred" % PlotLife.pct(float(_plot().plea))), _card_text())
		await _click("plot_plead")
		await _frames(10)
		if String(_plot().sentence) == "prison":
			if not heard:
				_ok("PLEAD", "heard: prison instead, and he owns nothing", p.purse() == 0 and lw.serving(0) and _at_cell() and _card_ids().has("plot_ransom"), "%d, %s" % [p.purse(), _card_text().left(200)])
			heard = true
		elif not unheard:
			unheard = true
			_ok("PLEAD", "not heard: he owns nothing, and the rope stands; it is not to be tried again", p.purse() == 0 and String(_plot().sentence) == "gallows" and _card_text().contains("does not hear you again"), _card_text().left(400))
	_ok("PLEAD", "both were seen", heard and unheard)
	await _again(0)
	var fr: Array = v.session.chronicle.call(&"plot_friends", desk.person_of(0))
	print("     friends: %s" % str(fr))
	_ok("FRIEND", "whoever would speak for him is on the card with the odds, or it says there is nobody", _card_text().contains(String(fr[0].name)) and _card_text().contains("heard in %s of a hundred" % PlotLife.pct(float(fr[0].heard))) if not fr.is_empty() else _card_text().contains("nobody at court"))
	var out := false
	var caught := false
	for i in 14:
		if out and caught:
			break
		await _again(i)
		await _click("plot_escape")
		await _frames(10)
		if String(_plot().sentence) == "exile":
			if not out:
				_ok("BARS", "out from under the rope: alive, past the last house, banished", bool(_plot().alive) and not lw.serving(0) and Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length() > 70.0)
			out = true
		else:
			if not caught:
				_ok("BARS", "caught: the hour is this midnight", String(_plot().sentence) == "gallows" and int(_plot().sentence_due) <= _tick() and _at_cell(), "%d min" % (int(_plot().sentence_due) - _tick()))
			caught = true
	_ok("BARS", "both were seen", out and caught)
	await _again(0)
	await _to_the_rope()
	_ok("NOBODY", "he lives on as somebody new, out by the road, and can act", bool(_plot().get("alive", false)) and String(_plot().sentence) == "" and not lw.serving(0) and not _at_cell(), str(_plot()).left(200))
	await _save_load()
	_ok("NOBODY", "F5/F9: no dead save", bool(_plot().get("alive", false)) and String(_t().stage) == "")
	await _quit_journey()
