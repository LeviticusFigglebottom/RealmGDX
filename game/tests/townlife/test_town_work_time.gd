extends SceneTree
## Cloud CT, QA AUDIT_4 item 3: work in the town's houses takes its time. From New Journey, by player commands only (walk,
## face, interact, a card's button): "an hour's carrying" moves the clock an hour and says so on its button, once a day;
## the night watch is not on offer by day and says from when; taken after dusk it lasts until six in the morning; a game
## that can be played again and again takes minutes each time, and the keeper likes it once a day.
##   WT1  the odd job: its button says "Takes an hour.", the clock moves 60 minutes, the pay comes, the day's bound holds
##   WT2  by day the night watch is shut and says "from 18:00" (planted: asked for directly it is refused, no time, no pay)
##   WT3  three throws at the peg: ten minutes each; the smith's regard rises once
##   WT4  after dusk the watch is taken: it is six o'clock, eight copper richer; it is not on offer again that morning
##   WT6  at once after an act has passed an hour, the town goes by the new one (a card offered a shut shop's work)
##   WT7  a barred shop offers no hand in the till but its back shutter: half an hour, an item and coin or caught; one a night
##   WT5  the sky and the Chronicle agree afterwards
## Run: godot --headless --path game --script res://tests/townlife/test_town_work_time.gd

const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _biz(kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == kind and String(b["sid"]) == TownLife.VALLEY_SID:
			return b
	return {}


func _open(b: Dictionary) -> bool:
	for _i in 6:
		await D.go_to(b)
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return true
		await D.click("leave")
		await D.frames(30)            # somebody stands in the way: a moment later
	return false


func _row(aid: String) -> Dictionary:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == "act:" + aid:
			return c
	return {}


func _now() -> int:
	return ValleyOrientation.visible_minute(v)


func _purse() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _run() -> void:
	D = TD.new(self, "town_work_time")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("WT0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		await _days_work()
	await D.finish()
	print("TOWN WORK TIME: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _days_work() -> void:
	# ---- the odd job
	var shop := _biz("general_shop")
	_gate("WT1a", await _open(shop) and String(_row("odd_job").get("hint", "")).contains("Takes an hour."), "the odd job's button says how long it takes", str(_row("odd_job")))
	var t0 := _now()
	var m0 := _purse()
	var went: bool = await D.click("act:odd_job")
	var t1 := _now()
	_gate("WT1b", went and t1 - t0 >= 60 and t1 - t0 <= 62 and _purse() > m0, "an hour's carrying takes an hour and pays", "%d min, purse %d -> %d" % [t1 - t0, m0, _purse()])
	_gate("WT1c", not bool(_row("odd_job").get("enabled", true)), "once a day")
	await D.click("leave")
	# ---- by day no night watch
	var tower := _biz("guard_tower")
	var opened: bool = await _open(tower)
	var row := _row("night_watch")
	_gate("WT2a", opened and not ValleyOrientation.may_sleep(v) and not row.is_empty() and not bool(row["enabled"]) and String(row["hint"]).contains("18:00"), "at %.1f h the night watch is shut and says from when" % TownLife.hour_of(v), str(row))
	t0 = _now()
	m0 = _purse()
	var forced: Dictionary = tl.do_act(v, tower, "night_watch")
	_gate("WT2p", not bool(forced.get("ok", true)) and _now() - t0 <= 1 and _purse() == m0, "planted: asked for directly by day it is refused")
	await D.click("leave")
	# ---- a barred door offers no hand in the till; the back shutter is a night's work of its own (QA AUDIT_6)
	var dusk: bool = await D.to_dusk()
	for _i in 8:
		if TownLife.hour_of(v) >= 21.0:
			break
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(20)
	opened = await _open(shop)
	var lifts := _row("lift")
	row = _row("break_in")
	_gate("WT7a", opened and not tl.is_open_now(v, shop) and lifts.is_empty() and bool(row.get("enabled", false)) and bool(row.get("harm", false)) and String(row.get("hint", "")).contains("30 minutes"),
		"at %.1f h the shop is barred: nothing to pocket from the shelf, but a shutter to force" % TownLife.hour_of(v), "lift %s, break_in %s" % [str(lifts), str(row)])
	var st0 := tl.state_of(v, shop).duplicate(true)
	t0 = _now()
	m0 = _purse()
	went = await D.click("act:break_in")
	# Since the locks (cloud X, ledger A30) the row opens the lock's own card and no die is thrown at it: he breaks it, and empties what is behind it.
	# What was asked of the outcome is asked as before: half an hour, and either lighter by a thing and his coin, or caught.
	# STAGED: the watch is put off, for whoever is seen at it is charged now and an arrest would end the test's day.
	await D.click("locks:break")
	ValleyLaw.of(v.session).answer_all(v.local_slot)
	if not tl.card_open():                         # somebody saw it: the card went down, and he goes in all the same
		await _open(shop)
		await D.click("act:break_in")
	await D.click("locks:take")
	var st1 := tl.state_of(v, shop)
	var won := int(st1.get("till", 0)) < int(st0.get("till", 0)) and _purse() - m0 == int(st0["till"]) - int(st1["till"]) and str(st1["stock"]) != str(st0["stock"])
	var caught := int(st1.get("friend", 0)) <= int(st0.get("friend", 0)) - 50 and _purse() == m0
	_gate("WT7b", went and _now() - t0 >= 30 and _now() - t0 <= 32 and won != caught, "it takes half an hour, and either the shelf and till are lighter or he is caught at it",
		"%d min, won %s, caught %s, purse %d -> %d, till %s -> %s" % [_now() - t0, won, caught, m0, _purse(), st0.get("till"), st1.get("till")])
	await D.click("leave")
	ValleyLaw.of(v.session).answer_all(v.local_slot)
	var other := _biz("bakery")
	var kinds_shut := not tl.is_open_now(v, other)
	var second: Dictionary = tl.do_act(v, other, "break_in")
	_gate("WT7p", kinds_shut and not bool(second.get("ok", true)), "planted: a second shutter the same night is refused, asked for directly", str(second))
	# ---- the night watch after dusk
	opened = await _open(tower)
	t0 = _now()
	m0 = _purse()
	went = await D.click("act:night_watch")
	_gate("WT4a", dusk and opened and went and posmod(_now(), 1440) >= 360 and posmod(_now(), 1440) <= 362 and _now() > t0 + 300 and _purse() == m0 + 8,
		"the watch taken at %.1f h lasts until six, for eight copper" % (posmod(t0, 1440) / 60.0), "now %.2f h, purse %d -> %d" % [posmod(_now(), 1440) / 60.0, m0, _purse()])
	_gate("WT4b", not bool(_row("night_watch").get("enabled", true)), "in the morning there is no second one")
	await D.click("leave")
	# ---- a game again and again
	var smith := _biz("smith")
	for _i in 30:                    # the smith's rest day may be the day the journey opens on, or this one
		if tl.is_open_now(v, smith) and TownLife.hour_of(v) < 15.0:
			break
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(20)
	opened = await _open(smith)
	var throws := 0
	var friend: Array = [int(tl.state_of(v, smith).get("friend", 0))]
	t0 = _now()
	for _i in 3:
		if await D.click("act:horseshoe_toss"):
			throws += 1
			friend.append(int(tl.state_of(v, smith).get("friend", 0)))
	_gate("WT3", opened and throws == 3 and absi(_now() - t0 - 30) <= 3 and int(friend[1]) > int(friend[0]) and int(friend[3]) == int(friend[1]), "three throws at the peg take half an hour; the smith's regard rises once", "%d min, regard %s" % [_now() - t0, str(friend)])
	await D.click("leave")
	# ---- the card drawn the moment an act has passed an hour goes by the new hour (it offered the work of a shut shop)
	opened = await _open(smith)
	var h0 := TownLife.hour_of(v)
	var struck: Dictionary = tl.do_act(v, smith, "strike_for_smith")
	var h1 := TownLife.hour_of(v)
	var lag := WildEncounters.hour_of(v)
	_gate("WT6", opened and bool(struck.get("ok", false)) and absf(h1 - h0 - 1.0) < 0.05 and h1 - lag > 0.5, "at once after an hour at the sledge the town goes by the new hour; planted: the residents' clock is still an hour behind",
		"%.2f h -> %.2f h, theirs %.2f h" % [h0, h1, lag])
	await D.click("leave")
	var tick := int(v.session.chronicle.get_tick())
	_gate("WT5", absi(_now() - tick) <= 60, "the sky and the Chronicle agree to the step", "%d min" % (_now() - tick))
