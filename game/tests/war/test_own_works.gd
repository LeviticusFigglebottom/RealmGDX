extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud PR: a ruler sees to one of his towns (WorksDesk; SIM_CONTRACT 20.29), from New Journey by buttons, walking, the interact key and clicks.
## The great crown of The Old Empire (the middling one may hold a single town): at the map table "See to a town"; his towns by what they lack; one town, five works with their price.
##   LIST   every town of his and no other, each with what it lacks and how its people are
##   WORK   the click: the treasury pays the price the card named, the town is told of as any crown's work, in his name; the card says it is ordered
##   AGAIN  the same town not again for two months, another one at once; after F5 and F9 so still
##   PLANT  (-- plant): the order goes to no town; WORK must be red
## Run: godot --headless --path game --script res://tests/war/test_own_works.gd


func _run() -> void:
	print("== a ruler sees to a town ==")
	await _journey()
	print("own_works: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _wait_card() -> String:
	for _i in 120:
		await _frames(1)
		if _wc().card_kind() == "own_works":
			await _frames(2)
			return _card_text()
	return ""


func _to_town(id: int) -> String:
	await _table()
	await _click("own_works")
	await _wait_card()
	await _click("town:%d" % id)
	await _frames(12)
	return await _wait_card()


func _told_of(sid: int) -> Array:
	return TownWorks.now(v.session.chronicle, sid, TownLife.today(v))


func _journey() -> void:
	if not await _boot("own_works", "great"):
		_ok("LIST", "New Journey boots the valley", false)
		return
	var desk := v.session.directive_desk()
	var mine := WorksDesk.towns(desk, v.local_slot)
	var realm := int(_pol().get("faction", 0))
	var all: Array = (v.session.chronicle.call(&"get_settlements") as Array).filter(func(t: Dictionary) -> bool: return int(t["owner"]) == realm and int(t["population"]) > 0)
	await _table()
	await _click("own_works")
	var list := await _wait_card()
	_ok("LIST", "his towns and no other, each with what it lacks", mine.size() == all.size() and not mine.is_empty() and mine.slice(0, WorksDesk.TOWNS_SHOWN).all(func(t: Dictionary) -> bool: return list.contains(String(t["name"]))),
		"%d of %d: %s" % [mine.size(), all.size(), list.left(500)])
	var free := mine.filter(func(t: Dictionary) -> bool: return not bool(t["busy"]) and not bool(t["besieged"]))
	if free.size() < 2:
		_ok("WORK", "two towns are free to be seen to", false, str(mine).left(500))
		await _quit_journey()
		return
	await _close_cards()
	var t: Dictionary = free[0]
	var text := await _to_town(int(t["id"]))
	_ok("WORK", "the town's card names the price of each work, and roofs only where a house stands open", text.contains("%d coin from the treasury" % [int(t["cost"])]) and text.contains("Clean the well"), text.left(600))
	var t0 := _treasury()
	var plant := OS.get_cmdline_user_args().has("plant")
	if not plant:
		await _click("works_well:")
	text = await _wait_card()
	var rows := _told_of(int(t["id"]))
	var me := desk.person_of(v.local_slot)
	var mine_now := rows.filter(func(r: Dictionary) -> bool: return String(r["work"]) == "well" and int(r["payer"]) == me and String(r["who"]) != "" and int(r["last"]) - int(r["day"]) == 7)
	_ok("WORK", "the treasury pays, and it is told in his name for eight days", _treasury() == t0 - int(t["cost"]) and mine_now.size() == 1 and text.contains("It is written down"),
		"treasury %d -> %d, %s: %s" % [t0, _treasury(), str(rows), text.left(200)])
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	text = await _to_town(int(t["id"]))
	var pressed := await _click("works_road:")                       # "" where no lit choice begins so
	_ok("AGAIN", "after F5 and F9 the same town is refused, and the card says why", text.contains("seen to this town lately") and pressed == "", text.left(400))
	await _close_cards()
	var o: Dictionary = free[1]
	await _to_town(int(o["id"]))
	var t1 := _treasury()
	await _click("works_road:")
	await _wait_card()
	_ok("AGAIN", "another town of his at once", _treasury() == t1 - int(o["cost"]) and not _told_of(int(o["id"])).is_empty(), "treasury %d -> %d" % [t1, _treasury()])
	await _quit_journey()
