extends "res://tests/plot/test_plot_crown.gd"
## Cloud U plot (docs/cloud/u/PLOT.md; QA 2026-12-23): a sentence is something that happens. New Journey as a noble of a great realm (The Old
## Empire), by keys: at the map table a claimant is backed and the hopeless blow is struck.
##   TAKEN   the watch comes; "Go with them": the walked player is in the lock-up, half his purse gone, and cannot walk out
##   SITS    F5/F9 in the cell; the guard's card, "sit out the rest": two days, not a year; the gate opens
##   FREE    the Chronicle holds his person no longer; a year has not gone by; the court may be asked again
##   RANSOM  F9 to the cell; too poor, the choice is shut; [SETUP] coin; paid, the gate opens
##   ESCAPE  F9: out by the bars or caught at them, at the odds on the card, and each costs what it said
##   EXILE   banished: F5/F9, seen by a guard in the town, put out again; seen again, the pardon bought
##   RULER   (test_plot_warned) a ruler with nothing against him is told so
## Run: godot --headless --path game --script res://tests/plot/test_plot_cell.gd


func _run() -> void:
	print("== a sentence served ==")
	await _cell(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 1)
	print("plot_cell: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 or _checks == 0 else 0)


func _cell(seed_val: int) -> void:
	if not await _begin_noble(seed_val, false):
		_ok("BOOT", "New Journey as a noble boots the valley", false)
		return
	var desk := v.session.plot_desk()
	print("     %s" % str(_plot()))
	_ok("BOOT", "for a noble the price is prison", String(_plot().fate) == "prison", str(_plot().fate))
	await _page("")
	await _click("plot_start")
	var purse := p.purse()
	for _i in 8:
		if int(_plot().get("claimant", 0)) != 0 or not bool(_plot().get("in_plot", false)):
			break
		await _page("claimant")
		var pick := ""
		for o: Dictionary in desk.options(0):
			if String(o.id).begins_with("back:") and bool(o.enabled) and float(o.tell) < 0.3 and _card_ids().has("plot_" + String(o.id)):
				pick = "plot_" + String(o.id)
				break
		if pick == "" or PlotDesk.abed(_tick()):
			await _close_cards()
			await _flagon("sleep")
			continue
		purse = p.purse()                               # before he asks: who is betrayed at his first word has paid by the next line
		await _click(pick)
	if bool(_plot().get("in_plot", false)):
		purse = p.purse()
		await _close_cards()
		await _press(&"quick_save")
		await _frames(4)
		for k in 6:                                     # the blow has a chance; this journey is of the one that fails: another hour, another throw
			if k > 0:
				print("     the seat was his: F9, and %d h later" % k)
				await _frames(20)
				await _close_cards()                    # the news of it stands open: F9 waits until it is closed
				await _press(&"quick_load")
				await _frames(30)
				await _close_cards()
				print("     back: in the plot %s, strike %.2f, day %d hour %d" % [str(_plot().get("in_plot")), float(_plot().get("strike", 0.0)), _tick() / 1440, _hour()])
				desk = v.session.plot_desk()
				for _h in k:
					await _flagon("wait_hour")
					await _close_cards()
			await _page("blow")
			await _click("plot_strike")
			if String(desk.last_result(0).get("outcome", "")) != "coup":
				break
	print("     %s" % str(desk.last_result(0).get("notice_text", "")))
	_ok("TAKEN", "the plot is over and he is judged", not bool(_plot().get("in_plot", false)) and String(desk.last_result(0).get("fate", "")) == "prison", str(desk.last_result(0)).left(200))
	await _close_cards()
	var t0 := _tick()
	await _wait(func() -> bool: return _life().card_kind() == "fate", 30.0)
	_ok("TAKEN", "the watch comes for him, and says what it will be", _card_text().contains("Two days of it are sat in the lock-up"), _card_text())
	await _click("go")
	await _frames(10)
	var lw := ValleyLaw.of(v.session)
	_ok("TAKEN", "he is in the cell, with the guard's card, and half his purse is gone", lw.serving(0) and _at_cell() and _card_text().contains("The Lock-up") and p.purse() == purse - purse / 2, "%d -> %d, %s" % [purse, p.purse(), _card_text().left(200)])
	await _close_cards()
	await _walk(Vector3(0.0, 0.0, -14.0), 0.0)
	await _frames(20)
	_ok("TAKEN", "he cannot walk out", _at_cell())
	await _save_load()
	_ok("SITS", "F5/F9: he sits there still, and the Chronicle holds him too", lw.serving(0) and _at_cell() and bool(_plot().captive))
	var pl := ValleyLawLife.of(v).places(v)
	LJ.face(v, pl.cell_door)
	await _frames(6)
	await _press(&"interact")
	await _frames(4)
	await _click("wait_out")
	await _wait(func() -> bool: return not lw.serving(0) and not bool(_plot().captive), 60.0)
	await _close_cards()
	_ok("FREE", "the gate opens, and the Chronicle holds him no longer", not lw.serving(0) and not bool(_plot().captive) and not _life().bodies.any(func(b: WarMessenger.Person) -> bool: return b.state == "here"), str(_life().said.slice(-2)))
	var days := float(_tick() - t0) / 1440.0
	_ok("FREE", "two days have gone by, not a year", days >= 1.9 and days < 3.0, "%.1f days" % days)
	await _step_out()
	_ok("FREE", "and he walks where he likes", not _at_cell())
	await _ways_out(purse)
	await _quit_journey()


func _cell_card() -> void:
	await _close_cards()
	LJ.face(v, ValleyLawLife.of(v).places(v).cell_door)
	await _frames(6)
	await _press(&"interact")
	await _frames(4)


## From the save in the cell: the ransom; the bars; the border and the pardon.
func _ways_out(_was: int) -> void:
	var lw := ValleyLaw.of(v.session)
	await _close_cards()
	await _press(&"quick_load")
	await _frames(30)
	await _cell_card()
	var st := _plot()
	_ok("WAYS", "the guard's card has the ransom with its price, a friend or none, and the bars with the odds and the cost", _card_ids().has("plot_ransom") and _card_ids().has("plot_escape") and _card_text().contains(VoiceWords.money(int(st.ransom_cp)).replace("coppers", "coin"))
		and _card_text().contains("%s of a hundred. Out, you are banished" % PlotLife.pct(float(st.escape))) and _card_text().contains("speak"), _card_text())
	_ok("WAYS", "with %d in the purse the ransom is shut" % p.purse(), await _click("plot_ransom") == "")
	await _close_cards()
	ValleyManor.of(v.session).purse_move(0, 3000)
	print("[SETUP] 3000 in the purse: the bars, the ransom and the pardon are tried from here")
	await _press(&"quick_save")
	await _frames(4)
	await _cell_card()
	var had := p.purse()
	await _click("plot_ransom")
	await _frames(20)
	_ok("RANSOM", "paid: the gate opens at once, and the Chronicle holds him no longer", p.purse() == had - int(st.ransom_cp) and not lw.serving(0) and not bool(_plot().captive) and String(_plot().sentence) == "", str(_life().said.slice(-2)))
	await _step_out()
	_ok("RANSOM", "and he walks where he likes", not _at_cell())
	# The bars: F9 after each try, an hour later each time, until he has been both caught and out.
	var caught := false
	var out := false
	for i in 12:
		if caught and out:
			break
		await _close_cards()
		await _press(&"quick_load")
		await _frames(30)
		if i > 0:                                     # another hour, another throw
			await _cell_card()
			await _click("wait_hour")
			await _frames(4)
			await _close_cards()
			await _press(&"quick_save")
			await _frames(4)
		await _cell_card()
		had = p.purse()
		var t1 := _tick()
		var got := await _click("plot_escape")
		await _frames(20)
		print("     try %d at %d (%d to serve), '%s': %s" % [i, t1, lw.minutes_left(0), got, String(_plot().sentence)])
		if String(_plot().sentence) == "exile":
			if not out:
				out = true
				var far := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length()
				_ok("ESCAPE", "out: he is past the last house, banished, and hunted", far > 70.0 and not lw.serving(0) and bool(_plot().outlaw) and lw.bounty(0) > 0, "%.0f m, %s" % [far, str(lw.record(0)).left(120)])
				var cell_save := v.quick_save_base          # the border keeps a save of its own: the one in the cell is wanted again
				v.quick_save_base = OS.get_user_data_dir().path_join("cell_border.rlmsav")
				await _border(lw)
				v.quick_save_base = cell_save
		elif not caught:
			caught = true
			_ok("ESCAPE", "caught: half the purse, and more hours; it is not to be tried again", lw.serving(0) and _at_cell() and p.purse() == had - had / 2 and int(lw.sentence(0).hours) > 48 and String(_plot().sentence) == "prison" and _card_text().contains("looked at every bar"), "%d -> %d, %s" % [had, p.purse(), _card_text().left(300)])
	_ok("ESCAPE", "both were seen", caught and out)


func _border(lw: ValleyLaw) -> void:
	await _press(&"quick_save")
	await _frames(4)
	await _close_cards()
	await _press(&"quick_load")
	await _frames(30)
	_ok("EXILE", "F5/F9: banished still", String(_plot().sentence) == "exile")
	var seen := await _find_guard()
	_ok("EXILE", "in the town the watch acts on sight, and says when it ends", seen and _card_text().contains("somebody else than") and _card_text().contains("days"), _card_text())
	var had := p.purse()
	await _click("go")
	await _frames(20)
	_ok("EXILE", "he is put out again, and it costs him", Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length() > 70.0 and p.purse() == had - had / 10)
	seen = await _find_guard()
	had = p.purse()
	var price := int(_plot().pardon_cp)
	var why := "seen %s, open: %s, card %s, at %s, hour %d" % [str(seen), _open_things(), str(_card_ids()), str(v.player_actor.global_position), _hour()]
	await _click("pardon")
	await _frames(20)
	_ok("EXILE", "a pardon bought: of the realm again, nobody's outlaw, no price on his head", seen and String(_plot().sentence) == "" and not bool(_plot().outlaw) and int(_plot().realm) != 0 and lw.bounty(0) == 0 and p.purse() == had - price, "%d -> %d, bounty %d, %s, %s" % [had, p.purse(), lw.bounty(0), why, str(_life().said.slice(-2))])


## Walks up to a guard who is about.
func _find_guard() -> bool:
	for _i in 12:
		var best := Vector3.INF
		var st: Object = v.session.deeds.get(&"store")
		for o: Dictionary in v._deeds_presenter().observers():
			if st.persons.has(int(o.id)) and st.token(int(st.persons[int(o.id)].role)) == &"role.guard":
				best = o.pos
		if best != Vector3.INF:
			await _walk(Vector3(best.x, 0.0, best.z), 2.5)
			if await _wait(func() -> bool: return _life().card_kind() == "border", 4.0):
				return true
		else:
			await _walk(Vector3(0.0, 0.0, -14.0), 0.0)
			await _wait(func() -> bool: return _life().card_kind() == "border", 4.0)
	return _life().card_kind() == "border"
