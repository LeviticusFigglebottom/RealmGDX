extends "res://tests/life/test_fix_crime.gd"
## Cloud Y part 2, VH: a theft at a stall reaches the villains, and what they want of the thief (docs/cloud/y/VILLAINS.md,
## "What the villains hear"). From New Journey by the player's hands (the helpers of test_fix_crime.gd: keys through
## Input, walking on the ground, the card's own buttons), time by the game's own waiting. old_empire seed 13: a tyrant, a
## usurper and an outlaw are live.
##   VH1  an honest half day: nobody waits, nothing is kept
##   VH2  a theft at a stall by keys; that minute nobody has come
##   VH3  hours later somebody has: the player alone is told, once; the key by the wanted post names him; his card has
##        choices. Not on the notice board
##   VH4  F5; the answer by the card: the purse, the pack and the villain show it; F9: he waits again, all as it was
##   VH5  answered again and saved: F5, F9 and he is not back
##   VH6  a quiet, then the other villain's messenger (the tyrant's sergeant), and his answer
##   VH7  from the next day a townsman speaks of it in an ordinary talk, by key
##   VH8  the villain at home remembers it on the parley card; evidence got from the runner exposes them at the board
##   VH9  the usurper stands on the west road: talk, and tell them where the tyrant's men will be (rivals)
##   VH10 Continue from the menu keeps the answers and the grudges
##   VH11 PLANTED: a forged answer does nothing; with deed_recorded cut off, a theft reaches nobody
##   VH12 no script errors, no orphans
##   godot --headless --path game --script res://tests/wild/test_villains_hear_journey.gd   (several minutes)

const E := preload("res://world/wild/villains/villain_ears.gd")


func roll() -> VillainRoll:
	return VillainRoll.of(v.session)


func vv() -> ValleyVillains:
	return ValleyLife.of(v).provider("villains") as ValleyVillains


## F5, F9 and the rest as a keyboard sends them.
func _fkey(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(8)


## Waits `minutes` a half hour at a time, paying the watch when it comes (a player with money would), until `done` says so.
## Minutes waited, or -1.
func _wait(minutes: int, done: Callable) -> int:
	var t := 0
	while t <= minutes:
		if done.call():
			return t
		ValleyLawLife.pass_minutes(v, 30)
		t += 30
		await _frames(70)                     # the provider looks once a second
		if dp().is_card_open() and "arrest:pay" in LJ.card_ids(v):
			if not await _press_card("arrest:pay"):
				await _press_card("arrest:jail")
			await _esc()
	return -1


func _waiting() -> bool:
	return not E.word(roll(), slot).is_empty()


func _go(at: Vector3, side: Vector3) -> Dictionary:
	await _esc()
	await LJ.walk_to(self, v, at + side.normalized() * 1.3, 0.0)
	LJ.face(v, at)
	await _frames(3)
	return v.interact_target()


## Up to the messenger, E. The card's choices.
func _speak() -> PackedStringArray:
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, -1)]:
		var t := await _go(ValleyVillains.WORD_POS, side)
		if String(t.get("spot", "")) == "word":
			await _key(&"interact")
			await _frames(2)
			return LJ.card_ids(v)
	return PackedStringArray()


func _steal() -> Dictionary:
	var tried := {}
	for _try in 14:
		var st := await _manned_stall(func(q: Dictionary) -> float: return -1.0 if tried.has(int(q.i)) else 10.0 - float(_near(q, 10.0)))
		if st.is_empty():
			tried.clear()
			await _frames(30)
			continue
		tried[int(st.i)] = true
		var rec := await _steal_at(st, tried.size() < 5)
		if not rec.is_empty() and not rec.has("skipped"):
			return rec
	return {}


## A word with whoever is about, by key, until somebody speaks of the villains. The line, or "".
func _town_says() -> String:
	var talk := ValleyTalk.of(v)
	for _try in 40:
		await _esc()
		var me := v.player_actor.global_position
		var best := {}
		for c: Dictionary in talk._candidates():
			if best.is_empty() or (c.pos as Vector3).distance_to(me) < (best.pos as Vector3).distance_to(me):
				best = c
		if best.is_empty():
			ValleyLawLife.pass_minutes(v, 30)
			await _frames(60)
			continue
		await LJ.walk_to(self, v, best.pos, 1.2)
		await _frames(2)
		if String(v.interact_target().get("kind", "")) != "talk":
			await _frames(40)
			continue
		await _key(&"interact")
		await _frames(3)
		var line := ""
		for l: Dictionary in talk.last_response.get("lines", []):
			if String(l.get("kind", "")) == "villain_word":
				line = String(l.text)
		talk.close()
		await _frames(2)
		if line != "":
			return line
		await _frames(60)
	return ""


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "villains_hear", "old_empire", 13)
	v = j.get("v")
	if v == null or not bool(j.get("ok", false)):
		_gate("VH0", false, "New Journey boots", String(j.get("error", "")))
		await _end(j, base)
		return
	slot = v.local_slot
	await _frames(90)
	await _hear()
	await _continue(j)
	await _end(j, base)


func _hear() -> void:
	var ol := roll().live_of("outlaw")
	var ty := roll().live_of("tyrant")
	var us := roll().live_of("usurper")
	# ---- VH1
	var h0 := await _wait(10 * 60, _waiting)
	var t := await _go(ValleyVillains.WORD_POS, Vector3(1, 0, 0))
	_gate("VH1", ol != "" and ty != "" and h0 < 0 and not E.has_ear(roll(), slot) and String(t.get("spot", "")) != "word", "ten honest hours: nobody waits behind the wanted post, nothing is kept",
		"now %02d:%02d" % [posmod(tick(), 1440) / 60, posmod(tick(), 1440) % 60])
	# into a morning with the stalls manned
	ValleyLawLife.pass_minutes(v, posmod(9 * 60 - posmod(tick(), 1440), 1440))
	await _frames(70)
	# ---- VH2
	var rec := await _steal()
	await _frames(70)
	var heard: Array = (E.ear(roll(), slot)["heard"] as Array) if E.has_ear(roll(), slot) else []
	_gate("VH2", not rec.is_empty() and not _waiting() and heard.size() == 2 and int(heard[0]["hear"]) > tick() and int(heard[0]["taken"]) == int(rec.get("coin", -1)),
		"a theft at a stall by keys; word of it is on its way to two villains, and nobody has come yet",
		"took %s, %s" % [str(rec.get("coin")), str(heard.map(func(h: Dictionary) -> String: return "%s %s in %d min" % [E.role_of(roll(), h.vid), h.route, int(h.hear) - tick()]))])
	if rec.is_empty():
		return
	# ---- VH3
	var feed0: int = (v.session.notice_feed.get_notice_board(slot, int(v.session.active_settlement_id)) as Array).size() if v.session.notice_feed.has_method(&"get_notice_board") else -1
	var took := await _wait(24 * 60, _waiting)
	var w := E.word(roll(), slot).duplicate(true)
	if took < 0:
		_gate("VH3", false, "somebody comes")
		return
	var told: Array = v.session.quest_log.get_rumors(slot).filter(func(rm: Dictionary) -> bool: return String(rm.get("rumor_id", "")).begins_with("villain_word_"))
	t = await _go(ValleyVillains.WORD_POS, Vector3(1, 0, 0))
	var pr := LJ.prompt(v)
	var ids := await _speak()
	var body := _card_facts()
	_gate("VH3", took >= 120 and told.size() == 1 and pr == VillainRoll.word("word.%s.prompt" % String(w.role)) and ids.size() >= 4 and "close" in ids
		and body.contains(String(w.keeper_name)) and not body.contains("{") and not String(told[0].text).contains("{"),
		"hours later somebody has come: told once, the key names him, his card names the matter", "after %d min: '%s' / '%s' %s '%s'" % [took, String(told[0].text) if not told.is_empty() else "", pr, str(ids), body.left(260)])
	var board: Array = v.session.quest_board.proclamations.filter(func(p: Dictionary) -> bool: return not told.is_empty() and String(p.get("text", "")) == String(told[0].text))
	_gate("VH3b", board.is_empty() and feed0 <= ((v.session.notice_feed.get_notice_board(slot, int(v.session.active_settlement_id)) as Array).size() if feed0 >= 0 else feed0), "and the notice board says nothing of it")
	# ---- VH4: answered, F9, there again
	await _press_card("close")
	await _esc()
	var roles := [String(w.role)]
	var pick := {"outlaw": "word:sell", "tyrant": "word:pay"}
	var c0 := purse()
	var g0 := law().stolen_goods(slot).size()
	await _fkey(KEY_F5)
	var dg := roll().digest()
	await _speak()
	var pressed := await _press_card(String(pick[roles[0]]))
	var after := {"purse": purse(), "goods": law().stolen_goods(slot).size(), "word": _waiting(), "said": _card_facts()}
	await _esc()
	_gate("VH4a", pressed and not bool(after.word) and _right(String(roles[0]), c0, g0, after, ol, w), "the answer by the card: the purse, the pack and the villain show it", "%d -> %s" % [c0, str(after)])
	await _fkey(KEY_F9)
	_gate("VH4b", _waiting() and purse() == c0 and law().stolen_goods(slot).size() == g0 and roll().digest() == dg, "F9: he waits again, the purse, the pack and the villains as they were", "%d, %d goods" % [purse(), law().stolen_goods(slot).size()])
	# ---- VH5
	ids = await _speak()
	pressed = await _press_card(String(pick[roles[0]]))
	await _esc()
	await _fkey(KEY_F5)
	await _fkey(KEY_F9)
	await _frames(70)
	t = await _go(ValleyVillains.WORD_POS, Vector3(1, 0, 0))
	_gate("VH5", pressed and not _waiting() and String(t.get("spot", "")) != "word" and purse() == int(after.purse) and (E.ear(roll(), slot)["told"] as Array).size() == 1,
		"answered the same and saved: after F5, F9 he is not back, and it was booked once", "purse %d" % purse())
	# ---- VH6
	var ans_tick := tick()
	took = await _wait(4 * 1440, _waiting)
	var w2 := E.word(roll(), slot).duplicate(true)
	if took >= 0:
		c0 = purse()
		g0 = law().stolen_goods(slot).size()
		ids = await _speak()
		var body2 := _card_facts()
		pressed = await _press_card(String(pick.get(String(w2.role), "")))
		after = {"purse": purse(), "goods": law().stolen_goods(slot).size(), "word": _waiting(), "said": _card_facts()}
		await _esc()
		_gate("VH6", String(w2.role) != String(roles[0]) and tick() - ans_tick >= E.QUIET_MIN - 60 and pressed and _right(String(w2.role), c0, g0, after, ol, w2),
			"a day and a half of quiet, then the other one's messenger, and his answer", "%s after %d min: %s '%s' -> %s" % [w2.role, tick() - ans_tick, str(ids), body2.left(240), str(after)])
	else:
		_gate("VH6", false, "the second messenger comes")
	# ---- VH7
	ValleyLawLife.pass_minutes(v, 1440 + posmod(10 * 60 - posmod(tick(), 1440), 1440) - (1440 if posmod(tick(), 1440) < 9 * 60 else 0))
	await _frames(70)
	var line := await _town_says()
	_gate("VH7", line != "" and not line.contains("{") and not line.begins_with("word."), "a townsman speaks of it in an ordinary talk", line)
	# ---- VH8
	t = await _go(ValleyVillains.LOOKOUT_POS, Vector3(0, 0, -1))
	await _key(&"interact")
	var hold := _card_facts()
	await _press_card("close")
	await _esc()
	var mem := VillainRoll.word("word.outlaw.first.choices.sell.memory")
	await _go(ValleyVillains.WANTED_POS, Vector3(-1, 0, 1))
	await _key(&"interact")
	for _k in 4:
		if String(vv()._ctx.get("vid", "")) == ol:
			break
		await _press_card("board:next")
	var exposed := await _press_card("board:expose")
	await _esc()
	_gate("VH8", String(t.get("vid", "")) == ol and hold.contains(mem) and exposed and bool(roll().villains[ol]["exposed"]), "the chief remembers the sale at the lookout; what the runner let you see exposes them at the board", hold.left(300))
	# ---- VH9
	t = await _go(ValleyVillains.HALL_POS, Vector3(1, 0, 0))
	var at_hall := String(t.get("vid", "")) == us and us != ""
	await _key(&"interact")
	await _press_card("lair:talk")
	var no_incite := not ("lair:incite" in LJ.card_ids(v))
	await _esc()
	await _go(ValleyVillains.CONTACT_POS, Vector3(1, 0, 0))
	await _key(&"interact")
	await _press_card("contact:hear")
	await _esc()
	await _go(ValleyVillains.HALL_POS, Vector3(1, 0, 0))
	await _key(&"interact")
	var f0 := float(roll().villains[ty]["followers"])
	var told_on := await _press_card("lair:incite")
	var said9 := _card_facts()
	await _esc()
	_gate("VH9", at_hall and no_incite and roll().evidence(slot, us) == 1 and told_on and float(roll().villains[ty]["followers"]) < f0 and roll().grudge(slot, ty) >= 1.0,
		"the usurper is met on the west road; once you know something of the tyrant, you can tell it there, and it costs the tyrant men", "%.1f -> %.1f" % [f0, float(roll().villains[ty]["followers"])])
	# ---- VH11 planted
	await _esc()
	vv()._ctx = {"spot": "word", "vid": ol}
	vv().sync(v)
	var d0 := roll().digest()
	var forged := vv().choose(v, "word:share")
	_gate("VH11a", not bool(forged.get("ok", true)) and roll().digest() == d0, "planted: an answer with nobody there to hear it changes nothing", said9.left(0) + str(forged.get("why")))
	vv()._ctx = {}
	v.session.deeds.deed_recorded.disconnect(vv()._on_deed)
	var n0: int = (E.ear(roll(), slot)["heard"] as Array).size()
	await _go(Vector3.ZERO, Vector3(1, 0, 0))
	var rec2 := await _steal()
	_gate("VH11b", not rec2.is_empty() and (E.ear(roll(), slot)["heard"] as Array).size() == n0, "planted: with the signal cut, a theft reaches nobody (it is the signal they listen to)", "heard %d" % n0)
	v.session.deeds.deed_recorded.connect(vv()._on_deed)
	await _fkey(KEY_F5)


## Does the world show what `role`'s answer owes: the runner bought the goods (evidence), or the keeper's fine was paid?
func _right(role: String, c0: int, g0: int, after: Dictionary, ol: String, w: Dictionary) -> bool:
	if String(after.said).contains("{") or String(after.said) == "":
		return false
	if role == "outlaw":
		return g0 >= 1 and int(after.purse) == c0 + E.WARES_CP * g0 and int(after.goods) == 0 and roll().evidence(slot, ol) >= 1
	var st: Object = v.session.deeds.store
	return int(after.purse) == c0 - E.fine_of(w) and int(after.goods) == g0 and st.has_method(&"opinion") and int(st.rel(int(w.keeper), v.session.deeds.person_of(slot)).get("familiarity", 0)) > 0


func _continue(j: Dictionary) -> void:
	var path := v.quick_save_path()
	if not FileAccess.file_exists(path) or not E.has_ear(roll(), slot):
		_gate("VH10", false, "a save to continue from")
		return
	var dg := roll().digest()
	var c0 := purse()
	var keep: String = String(j["tmp"]).path_join("hear.rlmsav")
	DirAccess.copy_absolute(path, keep)
	var launcher: RealmLauncher = j["launcher"]
	launcher.return_to_menu()
	await process_frame
	var r: Dictionary = launcher.load_world_from_save(keep)
	await _frames(4)
	v = launcher.active_world as LivingValley
	if v == null:
		_gate("VH10", false, "Continue opens the valley", str(r.get("error", "")))
		return
	var same := roll().digest() == dg and purse() == c0
	await _frames(90)
	_gate("VH10", bool(r.get("ok", false)) and same and v.session.deeds.deed_recorded.is_connected(vv()._on_deed), "Continue from the menu: the answers, the grudges and the purse are there, and they listen again")
