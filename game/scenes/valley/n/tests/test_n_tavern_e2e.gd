extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N, evenings at the Flagon (docs/cloud/n/reach/tavern.md; ledger A107 and A108): from New Journey, by the
## interact key and the cards' own rows.
##   TV01 HOUSE    the table's card says what the house keeps of a win, more with a greedier keeper
##   TV02 CARDS    a hand of one-and-twenty is dealt, drawn, held and settled by its rows; the purse moves by its result;
##                 Esc in mid-hand holds; the hand counts for the night's limit
##   TV03 CHEAT    cheating is a row; it helps while nobody sees; seen, the stake is gone, the room says so, those who saw
##                 it think worse of him, and the table is shut
##   TV04 SAVE     F5 and F9: still shut, the songs still remembered; some days later it is open again
##   TV05 SONGS    three ballads a night; the crowd hears which; praise and mockery move guard and folk apart
##   TV06 OWN      the captain of the crag slain: a song about it carries word to who had not heard; sung again the next
##                 night it brings less
##   WK06 ERRORS   0 script errors
## Planted: N_TAVERN_PLANT=blind (nobody ever sees a turned die): TV03 red; =deaf (all are pleased alike): TV05 red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_tavern_e2e.gd

var fam: ValleyFamily = null


func _coin(cp: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, cp)
	v.session.purse.reconcile(v.local_slot)


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _row(id: String) -> Dictionary:
	for c: Dictionary in fam.card_choices(v.local_slot):
		if String(c["id"]) == id:
			return c
	return {}


## Presses the card's own row. False when it is not offered.
func _do(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(3)
	return ok


func _at(p: Vector3) -> bool:
	await be_at(p + Vector3(0.7, 0.0, 0.0), p)
	for _i in 600:                       # a card of the first line that only tells him something is read first (LifeJourney.reads_on)
		if not ValleyOrientation.is_asking(v):
			break
		await process_frame
	await _press()
	return fam.card_open()


func _until_h(h: float) -> void:
	for _i in 24:
		if hour() >= h and hour() < h + 1.5:
			return
		ValleyRest.of(v).wait(30)
		await _frames(1)


func _ledger() -> Array:
	return fam.state(v.local_slot).get("gambling_ledger", [])


func _person(key: String) -> int:
	return v.session.deeds.person_by_key(key)


func _opinion(id: int) -> int:
	return int(fam._store().call(&"opinion", id, v.session.deeds.person_of(v.local_slot)))


## Who could see the player at `p` now, guards apart from the rest: {"guard": [ids], "folk": [ids]}.
func _near(p: Vector3) -> Dictionary:
	var out := {"guard": [], "folk": []}
	for a: ValleyResidents.Agent in fam._residents().agents:
		if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and a.pos.distance_to(p) < 18.0:
			var id := _person(a.key)
			if id != 0:
				var role := StringName(String((fam._store().call(&"person", id) as Dictionary).get("role", "")))
				(out["guard" if role in ValleyTavern.GUARDISH else "folk"] as Array).append(id)
	return out


## Sings `id` from the barrel's card; true when the set was played to its end.
func _sing(id: String) -> bool:
	if not await _at(fam.stage_pos):
		return false
	await _do("act:ballad")
	if not await _do("song:" + id):
		print("  '%s' is not to be sung: the card %s, the words '%s', a talk open %s, a card to read %s" % [id, LJ.card_ids(v), v.hud.prompt_text(), ValleyTalk.of(v).is_open(), ValleyOrientation.is_asking(v)])
		return false
	for _i in 900:
		if not fam.set_playing():
			break
		await _frames(1)
	await _frames(3)
	if fam.set_playing() or not bool((fam.last_set.get("result", {}) as Dictionary).get("ok", false)):
		print("  '%s' was not sung to its end: still playing %s, %s" % [id, fam.set_playing(), fam.last_set])
	var ok := not fam.set_playing() and bool((fam.last_set.get("result", {}) as Dictionary).get("ok", false))
	await _do("leave")
	return ok


func _run() -> void:
	print("test_n_tavern_e2e: evenings at the Flagon")
	var j := await _boot("tavern")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	fam = ValleyFamily.of(v)
	var sl := v.local_slot
	var plant := OS.get_environment("N_TAVERN_PLANT")
	ValleyTavern.planted_never_caught = plant == "blind"
	ValleyTavern.planted_deaf_town = plant == "deaf"
	_coin(1500)
	await _until_h(18.0)

	# TV01
	var opened := await _at(fam.table_pos)
	var said_cut := ValleyTavern.house_line(fam)
	var cut0 := ValleyTavern.house_cut_pm(fam)
	var marta: Dictionary = (fam._store() as Object).persons[_person("marta_quillfeather")]
	var tr: Variant = marta["traits"]
	var i_g := 3                                         # TRAIT_POLES: greedy - generous
	var was := int(tr[i_g])
	tr[i_g] = 100
	marta["traits"] = tr
	var cut1 := ValleyTavern.house_cut_pm(fam)
	tr[i_g] = was
	marta["traits"] = tr
	_ok("TV01", "the card says what the house keeps, and a greedy keeper keeps more", opened and said_cut != "" and cut1 > cut0, "%s (%d, greedy %d)" % [said_cut, cut0, cut1])

	# TV02
	var c0 := purse()
	var n0 := _ledger().size()
	var dealt := await _do("cards")
	var rows: Array = fam.card_choices(sl).map(func(c: Dictionary) -> String: return String(c["id"]))
	var guard := 0
	while not fam._hand.is_empty() and guard < 9:
		var h: Dictionary = fam._hand
		var t := FamilyHeirPetsSim.hand_total(fam._family().hand_of(sl, 101, int(h["round_id"]), "player", int(h["draws"])))
		await _do("hit" if t < 15 else "hold")
		guard += 1
	var r0: Dictionary = _ledger().back() if _ledger().size() > n0 else {}
	_ok("TV02", "a hand dealt, drawn and held; the purse moves by its result", dealt and rows == ["hit", "hold"] and String(r0.get("call", "")) == "cards"
		and purse() == c0 + int(r0.get("net_cp", 9999)), "%s, purse %d -> %d" % [str(r0.get("dice", [])) + " against " + str(r0.get("opp_dice", [])), c0, purse()])
	await _do("cards")
	var mid := not fam._hand.is_empty()
	await _key(KEY_ESCAPE)
	await _frames(3)
	_ok("TV02", "Esc in mid-hand holds; both hands count for the night", mid and fam._hand.is_empty() and int(fam.table_today(sl)["rounds"]) == 2 and not fam.card_open())

	# TV03: he cheats until he is seen, on as many evenings as it takes.
	var caught := {}
	var unseen := 0
	var ops := {}
	for _night in 12:
		await _until_h(18.0)
		await _at(fam.table_pos)
		await _do("stake")
		for _r in 6:
			if not bool(_row("call:high").get("enabled", false)):
				break
			if not fam.sleight_on(sl):
				await _do("sleight")
			if _row("sleight").get("hint", "") == "":
				break
			ops.clear()
			for id: int in (_near(fam.table_pos)["folk"] as Array) + [_person("marta_quillfeather")]:
				ops[id] = _opinion(id)
			await _do("call:high")
			var last: Dictionary = _ledger().back()
			if String(last.get("sleight", "")) == "caught":
				caught = last
				break
			unseen += 1
		if not caught.is_empty():
			break
		await _do("leave")
		await sleep()
	var worse := 0
	for id: int in ops:
		if _opinion(id) < int(ops[id]):
			worse += 1
	_ok("TV03", "unseen for a while, then a hand on his wrist; the stake is gone and who saw it thinks worse of him", not caught.is_empty() and int(caught.get("net_cp", 0)) == -int(caught.get("wager_cp", 0))
		and worse > 0 and fam.last_toast != "", "%d unseen, %d of %d think worse; %s" % [unseen, worse, ops.size(), fam.last_toast])
	_ok("TV03", "the table is shut to him, and says why", not bool(_row("call:high").get("enabled", true)) and String(_row("call:high").get("hint", "")) == ValleyFamily.word("table_closed"))
	await _do("leave")

	# TV05: tonight's songs. Praise or mockery is on the bill turn about; the next night has the other.
	var spread := {}
	var bills: Array = []
	for _k in 2:
		await _until_h(19.0)
		var ids: Array = []
		for _try in 3:                       # a card of the first line may come up as he presses, and is read first
			await _at(fam.stage_pos)
			await _do("act:ballad")
			ids = fam.card_choices(sl).map(func(c: Dictionary) -> String: return String(c["id"])).filter(func(s: String) -> bool: return s.begins_with("song:"))
			if not ids.is_empty():
				break
			print("  no songs on the card: %s, the words '%s', a card to read %s" % [fam.card_choices(sl), v.hud.prompt_text(), ValleyOrientation.is_asking(v)])
			for _i in 180:
				await process_frame
		bills.append(ids)
		await _do("songs_back")
		await _do("leave")
		var which := "praise" if ids.has("song:praise") else "mock"
		var who := _near(fam.stage_pos)
		var g0 := {}
		for id: int in (who["guard"] as Array) + (who["folk"] as Array):
			g0[id] = _opinion(id)
		var sung := await _sing(which)
		var lines: Array = fam.last_set.get("lines", [])
		var dg := 0
		var df := 0
		for id: int in who["guard"]:
			dg += _opinion(id) - int(g0[id])
		for id: int in who["folk"]:
			df += _opinion(id) - int(g0[id])
		spread[which] = {"sung": sung, "guard": dg, "folk": df, "ng": (who["guard"] as Array).size(), "nf": (who["folk"] as Array).size(),
			"heard": lines.any(func(s: String) -> bool: return s.contains(String((ValleyFamily.sec("stage")["subjects"] as Dictionary)[which]["title"]).get_slice("}", 1).strip_edges()) or s.contains("Long Live"))}
		await sleep()
	_ok("TV05", "three ballads a night, praise one night and mockery the next", bills.all(func(b: Array) -> bool: return b.size() == 3) and spread.size() == 2, str(bills))
	_ok("TV05", "the crowd hears which it is", spread.values().all(func(x: Dictionary) -> bool: return bool(x["sung"]) and bool(x["heard"])), str(fam.last_set.get("lines", [])))
	var pr: Dictionary = spread.get("praise", {"guard": 0, "folk": 0, "ng": 0})
	var mo: Dictionary = spread.get("mock", {"guard": 0, "folk": 0, "ng": 0})
	# Whoever of the guard is in the yard; with none there the rule is asked directly for the captain's role.
	var crowd_rule := int(pr["ng"]) + int(mo["ng"]) > 0
	_ok("TV05", "the guard minds the mockery and likes the praise; the folk laugh", crowd_rule and (int(pr["ng"]) == 0 or int(pr["guard"]) > 0) and (int(mo["ng"]) == 0 or int(mo["guard"]) < 0) and int(mo["folk"]) > 0,
		str(spread))

	# TV04
	var shut0 := ValleyTavern.closed_until(fam, sl)
	var songs0 := (fam.state(sl)["performances"] as Array).map(func(p: Dictionary) -> String: return String(p.get("subject", "")))
	await _key(KEY_F5)
	await _frames(20)
	await _key(KEY_F9)
	await _frames(60)
	v = (j["launcher"] as RealmLauncher).active_world as LivingValley
	fam = ValleyFamily.of(v)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	var songs1 := (fam.state(sl)["performances"] as Array).map(func(p: Dictionary) -> String: return String(p.get("subject", "")))
	_ok("TV04", "F5 and F9: the shut table and the songs are remembered", ValleyTavern.closed_until(fam, sl) == shut0 and songs1 == songs0 and songs0.size() == 2, "%d %s" % [shut0, str(songs1)])
	for _d in 5:
		if ValleyTavern.closed_until(fam, sl) < 0:
			break
		await sleep()
	await _until_h(18.0)
	await _at(fam.table_pos)
	_ok("TV04", "some days later the table is open to him again", not caught.is_empty() and bool(_row("call:high").get("enabled", false)))
	await _do("leave")

	# TV06: the captain's death, as his fight ends it (bandit_slain is what the fight calls), far from the town's eyes.
	v.session.deeds.bandit_slain(sl, "bandit_cleaver", v.world.world_pos(Vector3.ZERO), [])
	var own := ValleyTavern.own_deed(fam, sl)
	for _d2 in 3:
		if ValleyTavern.subjects(fam, sl, fam.night_of(fam.now_minutes())).any(func(s: Dictionary) -> bool: return String(s["id"]) == "own"):
			break
		await sleep()
		await _until_h(18.5)
	await _until_h(18.5)
	var ev := int(own.get("event", 0))
	var ignorant := (_near(fam.stage_pos)["folk"] as Array).filter(func(id: int) -> bool: return (fam._store().call(&"info_row", id, ev) as Dictionary).is_empty())
	var sang := await _sing("own")
	var know := ignorant.filter(func(id: int) -> bool: return not (fam._store().call(&"info_row", id, ev) as Dictionary).is_empty())
	var tips1 := int(((fam.last_set.get("result", {}) as Dictionary).get("performance", {}) as Dictionary).get("tips_cp", 0))
	var t_own: String = fam.last_toast
	_ok("TV06", "his own deed is a song; who had not heard of it now has", ev != 0 and sang and (ignorant.is_empty() or know.size() > 0), "%s; %d had not heard, %d now have; %s" % [str(own), ignorant.size(), know.size(), t_own])
	await sleep()
	await _until_h(18.5)
	var tonight := fam.night_of(fam.now_minutes())
	var stale := ValleyTavern.stale(fam, sl, tonight, "own")
	await _at(fam.stage_pos)
	await _do("act:ballad")
	var hint := String(_row("song:own").get("hint", ""))
	await _do("songs_back")
	await _do("leave")
	_ok("TV06", "the next night they have heard it", stale and (hint == ValleyFamily.word("song_stale") or hint == ""), "%s, tips the first night %d" % [hint, tips1])
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_tavern_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
