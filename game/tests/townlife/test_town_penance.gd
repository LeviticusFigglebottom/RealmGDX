extends "res://tests/townlife/test_town_givers.gd"
## Cloud CT, row A48 "confession clears infamy": from New Journey, by the card's buttons, the interact key and the talk's rows.
## HARNESS: the theft itself is written into the town's book (ValleyDeeds.record, a tradesman robbed and the clerk looking on), and the
## watch's fine is paid by ValleyLaw.settle; everything after it is the player's.
##   PN1  an honest man's temple card has no such row; with a charge open the row is shut and says why (planted: asked for
##        directly it lowers nothing)
##   PN2  the charge settled: three penances, the one he robbed named; coin costs its price and lowers the book
##   PN3  the same week again: shut, with the days
##   PN4  (F9) three hours on the steps lower it by more
##   PN5  (F9) the word: the temple says he owes it; F5 and F9 keep it; the smith's own talk has the row, nobody else's
##        (planted); said, the book is lighter by the most, the smith thinks better of him, the row is gone
## Run: godot --headless --path game --script res://tests/townlife/test_town_penance.gd

const ROBBED: Array[String] = ["orin_forge", "vela_loom", "dain_copper", "maelis_coin", "harl_tenpenny"]

var tlp: TownLife = null


func _run() -> void:
	D = TD.new(self, "town_penance")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("PN0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		await _penance()
	await D.finish()
	print("TOWN PENANCE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _again() -> void:
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	tlp = ValleyLife.of(v).provider("townlife") as TownLife


func _load() -> void:
	await D.press(&"quick_load")
	await D.frames(60)
	_again()


func _temple() -> Dictionary:
	for b: Dictionary in tlp.businesses(v):
		if String(b["kind"]) == "temple" and String(b["sid"]) == TownLife.VALLEY_SID:
			return b
	return {}


func _at_temple() -> bool:
	for _i in 30:
		if tlp.is_open_now(v, _temple()):
			break
		await _hour()
	for _i in 6:
		await D.go_to(_temple())
		await D.press(&"interact")
		await D.frames(2)
		if tlp.card_open() and String((tlp._talk as Dictionary).get("kind", "")) == "temple":
			return true
		await D.click("leave")
		await D.frames(30)
	return false


func _row(id: String) -> Dictionary:
	for c: Dictionary in (tlp.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return c
	return {}


func _book() -> float:
	return float((ValleyLaw.of(v.session).call(&"atone_state", v.local_slot) as Dictionary)["left"])


## At the stall of `key`: E, the card's row for the word that is owed, and their talk is open. False where they keep no stall now.
func _over_counter(key: String) -> bool:
	for _i in 4:
		var at: Vector3 = _agent(key).get(&"pos")
		var off := v.player_actor.global_position - at
		await D.run_to(at + Vector3(off.x, 0.0, off.z).normalized() * 1.2, at)
		LJ.face(v, _agent(key).get(&"pos"))
		await D.frames(2)
		if String(v.interact_target().get("kind", "")) == "deeds_stall":
			await D.press(&"interact")
			await D.frames(4)
			if await D.click("word"):
				await D.frames(4)
			if _talk().is_open() and _talk()._resident_key(_talk().talking) == key:
				return true
			await D.press(&"ui_cancel")
			await D.frames(10)
	return false


func _penance() -> void:
	_again()
	var law := ValleyLaw.of(v.session)
	if not law.has_method(&"atone"):
		_gate("PN1", false, "this tree's law knows no atone (cloud X): nothing to confess to")
		return
	v.session.surfaces.credit_coin(v.local_slot, 300)      # HARNESS: a purse for the fine and the bread line
	var opened := await _at_temple()
	var honest := _row("penance:confess")
	await D.click("leave")
	# HARNESS: he robs somebody who is in town this day (in a war the smith may have marched with the levy)
	var gone: Dictionary = v.session.realm_watch.absent_keys if v.session.realm_watch != null else {}
	var robbed := ""
	for k: String in ROBBED:
		if not gone.has(k) and _agent(k) != null and _agent(k).get(&"phase") != &"away":
			robbed = k
			break
	print("  robbed: %s (gone: %s)" % [robbed, str(gone)])
	var a := _agent(robbed)
	var named: String = String(a.get(&"speaker")).split(" ")[-1]
	var oid := 0
	var at: Vector3 = a.get(&"pos")
	for _i in 4:      # seen by the clerk: a deed nobody saw is on nobody's book
		v.session.deeds.record(v.local_slot, &"Theft", {"victim_key": robbed, "pos": at, "coin": 5, "magnitude": 0.6, "mode": "omniscient", "place_key": "market",
			"observers": [{"id": int(v.session.deeds.person_by_key("rowan_ash")), "key": "rowan_ash", "pos": at + Vector3(0, 1.5, 2), "facing": Vector3(0, 0, -1), "awake": true}]})
	var b0 := _book()
	var charges := law.open_charges(v.local_slot).size()
	opened = await _at_temple() and opened
	var shut := _row("penance:confess")
	tlp.choose(v, "penance:confess")
	tlp.choose(v, "penance:work")
	_gate("PN1", opened and honest.is_empty() and b0 > 0.0 and charges > 0 and not bool(shut.get("enabled", true)) and String(shut.get("hint", "")).contains("charge") and is_equal_approx(_book(), b0),
		"the honest man's card has no such row; with a charge open it is shut and says why; planted: asked for directly it changes nothing", "book %.3f, %d charges, %s" % [b0, charges, str(shut)])
	await D.click("leave")
	law.settle(v.local_slot)
	await D.press(&"quick_save")
	await D.frames(20)
	# ---- coin
	opened = await _at_temple()
	b0 = _book()
	var m0 := TownLife.money_of(v.session, v.local_slot)
	var went: bool = await D.click("penance:confess")
	var three := not _row("penance:alms").is_empty() and not _row("penance:work").is_empty() and String(_row("penance:word").get("text", "")).contains(named)
	var price := TownPenance.alms_price(b0)
	var paid: bool = await D.click("penance:alms")
	var by_coin := b0 - _book()
	_gate("PN2", opened and went and three and paid and m0 - TownLife.money_of(v.session, v.local_slot) == price and by_coin > 0.0, "three penances, the one he robbed named; coin costs its price and the book is lighter",
		"%.3f -> %.3f for %d; %s" % [b0, _book(), price, String(tlp.last_card.get("body", "")).left(160)])
	var early := _row("penance:confess")
	_gate("PN3", _book() <= 0.0 or (not bool(early.get("enabled", true)) and String(early.get("hint", "")).contains("7 days") or String(early.get("hint", "")).contains("seven days")), "not twice in a week, and it says when", str(early))
	await D.click("leave")
	# ---- work
	await _load()
	await _at_temple()
	b0 = _book()
	await D.click("penance:confess")
	var t0 := ValleyOrientation.visible_minute(v)
	went = await D.click("penance:work")
	var by_work := b0 - _book()
	_gate("PN4", went and absi(ValleyOrientation.visible_minute(v) - t0 - 180) <= 2 and by_work >= by_coin and by_work > 0.0, "three hours on the steps lower it at least as much as coin", "%.3f against %.3f, %d min" % [by_work, by_coin, ValleyOrientation.visible_minute(v) - t0])
	await D.click("leave")
	# ---- the word
	await _load()
	await _at_temple()
	b0 = _book()
	await D.click("penance:confess")
	went = await D.click("penance:word")
	var still := _row("penance:confess")
	await D.click("leave")
	await D.press(&"quick_save")
	await D.frames(20)
	await _load()
	var kept := String(TownPenance.owed(v).get("who", "")) == robbed
	_gate("PN5a", went and kept and not bool(still.get("enabled", true)) and String(still.get("hint", "")).contains(named) and is_equal_approx(_book(), b0), "the word is owed, the temple says to whom, and a save keeps it", str(still))
	var others := not (await _meet("rowan_ash")).is_empty() and not _ids().has("penance:say")
	await _bye()
	oid = int(v.session.deeds.person_by_key(robbed))
	var me := int(v.session.deeds.person_of(v.local_slot))
	var over := await _over_counter(robbed)      # a stallholder trades by day: the word is on the stall's card then
	if not over:
		await _meet(robbed)
	print("  said %s" % ("over the counter" if over else "in the talk by the key"))
	var has := _ids().has("penance:say")
	b0 = _book()
	var o0 := int(v.session.deeds.store.opinion(oid, me))
	var said := await _press("penance:say")
	var line := str((_talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
	_gate("PN5b", others and has and said and line.length() > 10 and b0 - _book() > 0.0 and int(v.session.deeds.store.opinion(oid, me)) > o0 and TownPenance.owed(v).is_empty() and not _ids().has("penance:say"),
		"said to the robbed one's face: an answer, a better opinion, and the book is lighter; planted: the clerk's talk has no such row", "%.3f -> %.3f, regard %d -> %d, %s" % [b0, _book(), o0, int(v.session.deeds.store.opinion(oid, me)), line])
	await _bye()
