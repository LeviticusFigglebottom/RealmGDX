extends "res://tests/plot/test_plot_crown.gd"
## Cloud U plot (docs/cloud/u/PLOT.md; QA 2026-12-23): a sentence is something that happens. New Journey as a noble of a great realm (The Old
## Empire), by keys: at the map table a claimant is backed and the hopeless blow is struck.
##   TAKEN   the watch comes; "Go with them": the walked player is in the lock-up, half his purse gone, and cannot walk out
##   SITS    F5/F9 in the cell; the guard's card, "sit out the rest": two days, not a year; the gate opens
##   FREE    the Chronicle holds his person no longer; a year has not gone by; the court may be asked again
##   EXILE   [SETUP] a banished man's sentence: he is out of the town, and the price stands on the one wanted record
##   RULER   (test_plot_warned) a ruler with nothing against him is told so
## Run: godot --headless --path game --script res://tests/plot/test_plot_cell.gd


func _run() -> void:
	print("== a sentence served ==")
	await _cell(int(OS.get_environment("U_PLOT_SEED")) if OS.get_environment("U_PLOT_SEED") != "" else 1)
	print("plot_cell: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _at_cell() -> bool:
	var pl := ValleyLawLife.of(v).places(v)
	return ValleyLawLife._flat(v.player_actor.global_position, pl.cell) < 4.0


func _cell(seed_val: int) -> void:
	if not await _begin_noble(seed_val, false):
		_ok("BOOT", "New Journey as a noble boots the valley", false)
		return
	var desk := v.session.plot_desk()
	print("     %s" % str(_plot()))
	_ok("BOOT", "for a noble the price is prison", String(_plot().fate) == "prison", str(_plot().fate))
	await _page("")
	await _click("plot_start")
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
		await _click(pick)
	var purse := p.purse()
	if bool(_plot().get("in_plot", false)):
		await _page("blow")
		await _click("plot_strike")
	print("     %s" % str(desk.last_result(0).get("notice_text", "")))
	_ok("TAKEN", "the plot is over and he is judged", not bool(_plot().get("in_plot", false)) and String(desk.last_result(0).get("fate", "")) == "prison", str(desk.last_result(0)).left(200))
	await _close_cards()
	var t0 := _tick()
	await _wait(func() -> bool: return _life().card_kind() == "fate", 30.0)
	_ok("TAKEN", "the watch comes for him, and says what it will be", _card_text().contains("two days in the lock-up"), _card_text())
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
	print("[SETUP] a banished man's sentence is read to him: the Chronicle gives it from standing 3")
	desk.post_price(0, 450, _tick())
	_life()._serve(v, 0, "exile", {})
	await _frames(20)
	var far := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).length()
	_ok("EXILE", "he is out on the road, away from the town", far > 70.0, "%.0f m" % far)
	_ok("EXILE", "with the price on the one wanted record", lw.bounty(0) > 0 and bool(lw.record(0).wanted), str(lw.record(0)).left(200))
	await _quit_journey()
