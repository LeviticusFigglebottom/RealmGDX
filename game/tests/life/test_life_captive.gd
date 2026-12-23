extends "res://tests/life/test_fix_defeat.gd"
## Cloud X, G106: "captured" is a situation. New Journey with captivity the one enabled outcome (combat.defeat_outcomes, a
## rule of the world's page), the W key to the crag camp, the outlaws strike him down.
##   CA0  boots; the outlaws down him
##   CA1  he wakes tied in their camp, his purse untouched, and the words say so; nobody strikes him in 15 s
##   CA2  he cannot walk off (W held 3 s), and his hands are empty
##   CA3  E opens the card: at least two ways out, each with its price or its hour
##   CA4  F5 and F9: still held, the same ransom
##   CA5  he waits for the dark and works the rope: gone, at no coin, or beaten and hours older; the same draw after F9
##   CA6  held again: he pays; the purse is less by the ransom, he stands clear of them, free after F9 too
##   CA7  held with a companion: they come after dark for half the sum
##   CA8  held and penniless: the work frees him; and one who does nothing is turned out when the hold ends
##   CAp  PLANTED: the check of CA6's place refuses the post; a camp with nobody left holds nobody (the old told line)
## Staged and said so: after the first fall the next ones begin at the camp's edge by code (`_down`), to spare the walk.
##   godot --headless --path game --script res://tests/life/test_life_captive.gd

func _cap() -> ValleyCaptive:
	return ValleyCaptive.of(v)


func _held_again() -> bool:
	LJ.stand(v, v.combat_encounters.get(&"_bandit_home") + Vector3(4, 0, 0))
	await _frames(4)
	v._revive_grace_t = 0.0
	v._down_info = {"victor_kind": &"bandit"}
	v.player_actor._down()
	for _i in 900:
		await _frames(1)
		if ValleyCaptive.holds(v) and not downed():
			break
	await _frames(5)
	return ValleyCaptive.holds(v)


func _pick(id: String) -> bool:
	if not _cap().is_card_open():
		await key(KEY_E)
		await _frames(5)
	var ok := LJ.press_card(v, id)
	for _i in 1200:
		await _frames(1)
		if not ValleyPassage.is_running(v):
			break
	await _frames(10)
	return ok


func _to_hour(h: int) -> void:
	ValleyOrientation.pass_minutes(v, posmod(h * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(20)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await ZJ.begin(self, "life_captive", "old_empire", 11, "market_craft", {"combat.defeat_outcomes": ["captured"]})
	v = j.get("v")
	if not _gate("CA0", bool(j.get("ok", false)), "New Journey boots", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	await _frames(60)
	await go(LOOKOUT, 3.0)
	await go(CAMP, 6.0)
	_gate("CA0", await stand_until_down(), "the outlaws strike him down")
	var had := purse()
	for _i in 900:
		await _frames(1)
		if ValleyCaptive.holds(v) and not downed():
			break
	await _frames(10)
	var post := ValleyCaptive.post(v)
	var st := ValleyCaptive.state(v.session, v.local_slot)
	var said := toast()
	var hp0 := v.player_actor.hp
	await _idle(15.0)
	_gate("CA1", not st.is_empty() and flat(v.player_actor.global_position, post) < 1.6 and purse() == had and v.player_actor.hp >= hp0 and not downed()
		and said.contains("tied"), "he wakes tied in their camp, unrobbed, and is let be", "%s; purse %d (%d); hp %.0f -> %.0f; '%s'" % [str(st), purse(), had, hp0, v.player_actor.hp, said])
	var auto := _cap().is_card_open()
	_cap()._card.dismiss()
	await _frames(5)
	Input.action_press(&"move_forward")
	await _idle(3.0)
	Input.action_release(&"move_forward")
	await _frames(5)
	_gate("CA2", flat(v.player_actor.global_position, post) < 1.8 and v.hands_stowed_by.has(&"captive"), "the rope holds, and his hands are empty", "%.1f m from the post" % flat(v.player_actor.global_position, post))
	var words := v.interact_prompt()
	await key(KEY_E)
	await _frames(5)
	var ids := LJ.card_ids(v)
	_gate("CA3", auto and _cap().is_card_open() and ids.has("pay") and ids.has("slip") and words.contains("get away"), "E opens the card with at least two ways out", "'%s' %s" % [words, str(ids)])
	_cap()._card.dismiss()
	var ransom := int(st.get("ransom", 0))
	await key(KEY_F5)
	await _frames(20)
	await key(KEY_F9)
	await _frames(60)
	st = ValleyCaptive.state(v.session, v.local_slot)
	_gate("CA4", int(st.get("ransom", -1)) == ransom and ransom > 0 and flat(v.player_actor.global_position, ValleyCaptive.post(v)) < 1.8, "F5 and F9: still held, for the same sum", str(st))
	if ValleyCaptive.is_night(ValleyCaptive._minute(v)) == false:
		await _pick("dark")
	_gate("CA5", ValleyCaptive.is_night(ValleyCaptive._minute(v)) and ValleyCaptive.holds(v), "he waits for the dark", "minute %d" % ValleyCaptive._minute(v))
	await key(KEY_F5)
	await _frames(20)
	var ways: Array = []
	for _t in 2:
		had = purse()
		var hp := v.player_actor.hp
		var t0 := chron()
		await _pick("slip")
		var free := not ValleyCaptive.holds(v)
		var fair := (free and purse() == had) or (not free and v.player_actor.hp < hp and chron() - t0 >= 120)
		ways.append([free, fair, _cap().last_line])
		if _t == 0:
			await key(KEY_F9)
			await _frames(60)
	_gate("CA5", bool(ways[0][1]) and bool(ways[1][1]) and ways[0][0] == ways[1][0], "the rope by night: free at no coin, or beaten and hours older; the same after F9", str(ways))
	if ValleyCaptive.holds(v):
		await _pick("pay")

	_gate("CA6", await _held_again(), "held again")
	# The other end of the rope: the hour he was taken is moved (staged) until the journey's own draw goes against him.
	var live: Dictionary = ValleyCaptive._all(v.session)[str(v.local_slot)]
	while RealmRng.draw_f01(RealmRng.hash_string("captive|%d|%d|%d|0" % [int(v.session.world_seed), v.local_slot, int(live["since"])]), 0,
			RealmRng.STREAM_PLR_DEFEAT, ValleyCaptive.DRAW_SLIP) < ValleyCaptive.slip_chance(live):
		live["since"] = int(live["since"]) - 1
	var night := ValleyCaptive.is_night(ValleyCaptive._minute(v))
	var t2 := chron()
	hp0 = v.player_actor.hp
	had = purse()
	await _pick("slip")
	_gate("CA5", night and ValleyCaptive.holds(v) and v.player_actor.hp < hp0 and chron() - t2 >= 180 and purse() == had and not downed()
		and ValleyCaptive.slip_chance(ValleyCaptive.state(v.session, v.local_slot)) > 0.7, "caught at it: beaten, three hours gone, held yet, and the rope has given",
		"hp %.0f -> %.0f, %d minutes, '%s'" % [hp0, v.player_actor.hp, chron() - t2, _cap().last_line])
	await key(KEY_E)
	await _frames(5)
	var sb: Button = _cap()._card.card().call(&"choice_button", "slip")
	_gate("CA5", sb != null and sb.disabled, "one try a night")
	_cap()._card.dismiss()
	ransom = int(ValleyCaptive.state(v.session, v.local_slot).get("ransom", 0))
	had = purse()
	await _pick("pay")
	var near := nearest_foe_m(v.player_actor.global_position)
	_gate("CA6", not ValleyCaptive.holds(v) and purse() == had - ransom and near >= SAFE_M and flat(v.player_actor.global_position, post) > SAFE_M, "he pays and walks: the ransom gone, clear of them",
		"purse %d -> %d for %d, nearest foe %.0f m" % [had, purse(), ransom, near])
	_gate("CAp", nearest_foe_m(post) < SAFE_M, "PLANTED: CA6's place check refuses the post")
	await key(KEY_F5)
	await _frames(20)
	await key(KEY_F9)
	await _frames(60)
	_gate("CA6", not ValleyCaptive.holds(v) and purse() == had - ransom, "free after F9 too")

	var cp: CompanionParty = v.session.progression.companion_party
	if not cp.has_slot(v.local_slot):
		cp.register_slot(v.local_slot)
	for cid: String in cp.catalog:
		cp.earn_terms(v.local_slot, cid, "staged")
		if bool(cp.recruit_companion(v.local_slot, cid, chron()).get("ok", false)):
			break
	var pal := ValleyCaptive.friend(v)
	_gate("CA7", pal != "" and await _held_again(), "held with a companion at his side (staged)", pal)
	ransom = int(ValleyCaptive.state(v.session, v.local_slot).get("ransom", 0))
	had = purse()
	var dark0 := ValleyCaptive.is_night(ValleyCaptive._minute(v))      # sent for by night, they need two hours: it may be dawn by then
	t2 = chron()
	await _pick("friend")
	_gate("CA7", not ValleyCaptive.holds(v) and purse() == had - ceili(ransom * 0.5) and _cap().last_line.contains(pal) and (dark0 or ValleyCaptive.is_night(ValleyCaptive._minute(v))) and chron() - t2 >= 120, "they come after dark, for half the sum",
		"purse %d -> %d of %d; '%s'" % [had, purse(), ransom, _cap().last_line])

	v.session.surfaces.credit_coin(v.local_slot, -purse())
	v.session.purse.reconcile(v.local_slot)
	_gate("CA8", await _held_again() and purse() == 0, "held and penniless")
	var t1 := chron()
	await _pick("work")
	_gate("CA8", not ValleyCaptive.holds(v) and _cap().last_way == "work" and chron() - t1 >= 540, "the work frees him", "%d minutes" % (chron() - t1))
	v.session.surfaces.credit_coin(v.local_slot, 100)
	v.session.purse.reconcile(v.local_slot)
	await _held_again()
	_cap()._card.dismiss()
	ValleyOrientation.pass_minutes(v, 37 * 60)
	await _frames(30)
	_gate("CA8", not ValleyCaptive.holds(v) and _cap().last_way == "over" and purse() == 50, "one who does nothing is turned out in the end", "purse %d, '%s'" % [purse(), _cap().last_line])

	var men: Array = v.combat_encounters.get(&"_fighters")
	for f: Dictionary in men:
		if String(f["kind"]) == "bandit":
			f["alive"] = false
	var p := ValleyCaptive.plan(v, {"outcome": &"captured", "victor": &"bandit", "hours": 10, "coin_taken": 25})
	_gate("CAp", not p.has("held") and int(p["coin_taken"]) == 25, "PLANTED: a camp with nobody left holds nobody", str(p))
	await _end(j, base_orphans)
