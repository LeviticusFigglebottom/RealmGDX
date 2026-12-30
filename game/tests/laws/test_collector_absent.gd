extends "res://tests/laws/test_stop_and_ask.gd"
## Cloud U, AUDIT_11 row 7 and AUDIT_12 row 3, played (New Journey, walking, keys, card clicks): the collector and somebody who is not there.
##   AW1  he walks out of the town before the collector comes and home after he has gone: nothing is owed, nothing is written against
##        him, neither on the screen nor on the board
##   AW2  the next visit he is asked once, for that day's due alone; he pays, and is not asked again that day
##   AW3  a debt he made by refusing stands as it stood after a visit he was away for: no more, no less
##   AW4  planted: with the old rule the same walk costs him the due, and he is told so (AW1's row sees it)
##   godot --headless --path game --script res://tests/laws/test_collector_absent.gd

const AWAY := Vector2(150.0, -20.0)      # on the highroad east, out of the collector's sight


## The next visit's morning, he out on the road; the visit goes by; he comes home. What he was told meanwhile.
func _visit_away() -> Dictionary:
	var rc := _rc()
	var day := p.tick() / 1440
	while not rc.is_visit_day(day) or day * 1440 + 480 <= p.tick():
		day += 1
	await _pass(day * 1440 + 480 - p.tick())
	await p.run_to(Vector3(AWAY.x, 0.0, AWAY.y))
	p.new_toasts()
	await _pass(75)                                     # he has come and stands at the board
	var came := int(rc.visit.get("day", -1)) == day and rc.collector_here()
	var asked := _asked()
	var far := _me().length()
	var until := 0
	while not bool(rc.visit.get("closed", false)) and until < 14:
		await _pass(60)
		until += 1
	var told := " / ".join(PackedStringArray(p.new_toasts()))
	await p.run_to(Vector3(2.0, 0.0, -9.0))
	await _frames(60)
	told += " / " + " / ".join(PackedStringArray(p.new_toasts()))
	return {"came": came, "asked": asked, "far": far, "closed": bool(rc.visit.get("closed", false)), "told": told, "arrears": int(rc.slot_state(0).get("arrears", 0)), "board": await _board()}


## What the notice board's card says, by the key.
func _board() -> String:
	var bp := ValleyDeeds.NOTICE_BOARD_POS
	await p.run_to(bp + Vector3(0.0, 0.0, 1.6))
	LJ.stand(v, bp + Vector3(0.0, 0.0, 1.6), bp)
	await _frames(10)
	await p.press(&"interact")
	await _frames(6)
	var said := str(_spec()) if p.card_open() else ""
	await p.close_all()
	return said


static func _written(r: Dictionary) -> bool:
	return int(r.arrears) > 0 or String(r.told).contains("written against you") or String(r.board).contains("written against you")


func _tithe(_book: RealmLawBook) -> void:
	var r := await _visit_away()
	print("  away: %s" % str(r).left(700))
	_ok("AW1", "away when the collector came: nothing owed, nothing written against him", bool(r.came) and bool(r.closed) and not bool(r.asked) and not _written(r) and String(r.board) != "",
		"%.0f m off, arrears %d, told '%s'" % [r.far, r.arrears, String(r.told).left(200)])
	if not _ok("AW2", "the next visit he comes across and asks", await _met()):
		return
	var due: Dictionary = _rc().assess(0).duplicate()      # as asked: paid, the sum on the roll is nought
	var c0 := p.purse()
	await _click("pay")
	await p.close_all()
	_ok("AW2", "for that day's due alone, and he pays it", int(due.arrears) == 0 and int(due.amount) == int(due.tax) and p.purse() == c0 - int(due.tax) and int(due.tax) > 0, str(due))
	await p.run_to(Vector3(8.0, 0.0, -4.0))
	await p.run_to(Vector3(2.0, 0.0, -9.0))
	await _pass(30)
	_ok("AW2", "and is not asked again that day", not _asked() and p.purse() == c0 - int(due.tax))
	if not _ok("AW3", "a week on he is asked again", await _met()):
		return
	await _click("refuse")
	await p.close_all()
	var owed := int(_rc().slot_state(0).arrears)
	r = await _visit_away()
	_ok("AW3", "refused, then away for a visit: he owes what he owed", owed > 0 and bool(r.came) and int(r.arrears) == owed, "%d, then %d" % [owed, r.arrears])
	RealmCollectors.planted_absent_owes = true
	r = await _visit_away()
	RealmCollectors.planted_absent_owes = false
	_ok("AW4", "planted: by the old rule the walk costs him", int(r.arrears) > owed and _written(r), "%d, then %d; told '%s'" % [owed, r.arrears, String(r.told).left(200)])


func _only() -> String:
	return "tithe"
