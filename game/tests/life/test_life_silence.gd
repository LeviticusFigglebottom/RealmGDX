extends "res://tests/life/test_fix_crime.gd"
## Silencing a witness, lived in the walked valley from New Journey (docs/cloud/x/law.md): keys, card buttons and the
## talk panel's own buttons; time passes by the valley's one way. The odds and the planted faults of the rules are in
## test_silence_rules (seconds); here the way there: the stall's quiet word, the panel, the assize card, F5 and F9.
## PLANTED for the journey: a fuller purse, the tempers of the three keepers asked, that nobody else is by when they say yes, and their yes or no itself (the odds'
## own knob, _answer): the throw is drawn by the event's number, which moves with whatever else happens in the world.
##   LS0  New Journey boots; morning, the stalls open
##   LS1  a theft only its keeper sees; the stall's card offers a quiet word, the talk's Bribe names what it is about
##        and its price, more than was taken; paid, the purse is lighter by it and the panel says who keeps quiet
##   LS2  quick save and load keep it; the hour and the night after bring no charge and no warrant
##   LS3  an honest keeper refuses and goes to the watch: the bribe is on the sheet, and next hour the theft too
##   LS4  asked again when for sale, she takes it: the charge stands, and the assize card has one witness fewer and
##        says somebody will not speak; the trial counts as the card did; PLANTED: a deaf court counts her
##   LS4h before he pleads he hears the witnesses by the card's row; each says their piece and is answered once
##   LS5  a frightened keeper says nothing while the fear lasts; when it has worn off, the theft is charged
##   LS6  zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_silence.gd

const HONEST := 2
const GREEDY := 3
const BOLD := 0


func _talk() -> ValleyTalk:
	return ValleyTalk.of(v)


func _panel_label(id: String) -> String:
	for b: Button in (_talk().panel.choice_buttons() if _talk().is_open() else []):
		if String(b.get_meta(&"choice_id", "")) == id:
			return "%s %s" % [b.text, b.tooltip_text]      # (the words and the odds stand on the row itself, TalkMenu)
	return ""


func _panel_press(id: String) -> bool:
	for b: Button in (_talk().panel.choice_buttons() if _talk().is_open() else []):
		if String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			await _frames(2)
			return true
	return false


## The word pressed with the wanted answer planted. A yes is to be nobody else's business: nobody is by (STAGED: a watchman may
## stand at the stalls all morning; who sees a payment is test_silence_rules SR11's).
func _answer(id: String, yes: bool) -> void:
	var dl: ValleyDeeds = v.session.deeds
	var look: Callable = dl.eyes.get(slot, Callable())
	if yes:                       # through the game's own eyes: the panel sets the witness rule anew at every press
		dl.eyes[slot] = func() -> Dictionary: return {"pos": v.player_actor.global_position, "observers": [], "los": Callable()}
	var was: Variant = dl.store.knobs.get("dialogue.persuasion_difficulty")
	dl.store.knobs["dialogue.persuasion_difficulty"] = 0.01 if yes else 1000.0
	await _panel_press(id)
	if look.is_valid():
		dl.eyes[slot] = look
	if was == null:
		dl.store.knobs.erase("dialogue.persuasion_difficulty")
	else:
		dl.store.knobs["dialogue.persuasion_difficulty"] = was


func _card_text() -> String:
	var out: Array = []
	for n: Node in v.hud_orchestrator.interaction_card.find_children("*", "Label", true, false):
		out.append((n as Label).text)
	for n2: Node in v.hud_orchestrator.interaction_card.find_children("*", "RichTextLabel", true, false):
		out.append((n2 as RichTextLabel).text)
	return " | ".join(PackedStringArray(out))


func _said() -> String:
	return " / ".join(PackedStringArray((_talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text))))


func _temper(id: int, t: Dictionary) -> void:
	for a: int in t:
		v.session.deeds.store.persons[id].traits[a] = int(t[a])


## The next morning a while after the stalls open, whatever the hour is now.
func _morning() -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, posmod(8 * 60 + 5 - posmod(tick(), 1440), 1440))
	await _frames(40)


## A theft nobody but its keeper sees, at a stall not in `not_at`: {rec, st} or {}.
func _quiet_theft(not_at: Array) -> Dictionary:
	var tried := {}
	for _t in 20:
		var st := await _manned_stall(func(r: Dictionary) -> float: return -1.0 if int(r.keeper) in not_at or tried.has(int(r.i)) else 10.0 - float(_near(r, 10.0)), 40.0)
		if st.is_empty():
			tried.clear()
			await _frames(30)
			continue
		tried[int(st.i)] = true
		var rec := await _steal_at(st, true)
		if not rec.is_empty() and not rec.has("skipped"):
			return {"rec": rec, "st": st}
	return {}


## The quiet word at the stall of `keeper`: E, the card's "word", the talk open.
func _word_with(keeper: int) -> bool:
	for _t in 6:
		await _esc()
		var st := await _manned_stall(func(r: Dictionary) -> float: return 1.0 if int(r.keeper) == keeper else -1.0, 60.0)
		if st.is_empty():
			continue
		var kp: Vector3 = st.front
		for o: Dictionary in st.obs:
			if int(o.id) == keeper:
				kp = o.pos
		await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
		LJ.face(v, kp)
		await _frames(1)
		await _key(&"interact")
		await _frames(1)
		if "word" in LJ.card_ids(v):
			await _press_card("word")
			if _talk().is_open() and _talk().talking == keeper:
				return true
		print("  no word: card %s prompt '%s' stake %s" % [str(LJ.card_ids(v)), LJ.prompt(v), str(law().silence_stake(slot, keeper).keys())])
	return false


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_silence")
	v = j.get("v")
	if _gate("LS0", bool(j.get("ok", false)) and law() != null, "New Journey boots the valley with the law in it", String(j.get("error", ""))):
		slot = v.local_slot
		await _live()
	await _end(j, base)


func _live() -> void:
	await _frames(4)
	var dl: ValleyDeeds = v.session.deeds
	law().pay(slot, 600)
	await _morning()

	# ---- LS1: paid ----
	var a := await _quiet_theft([])
	if not _gate("LS1a", not a.is_empty(), "a theft only its keeper sees"):
		return
	var ka := int(a.rec.victim)
	var ev := int(a.rec.event)
	_temper(ka, {HONEST: -100, GREEDY: 100})
	var talked := await _word_with(ka)
	var label := _panel_label("attitude:bribe")
	var scare := _panel_label("attitude:threaten")
	var price := int(law().silence_stake(slot, ka).get("bribe", {}).get("price", 0))
	var c1 := purse()
	await _answer("attitude:bribe", true)
	var said := _said()
	var quiet := PeopleSim.keeps_quiet(dl.store, ka, ev)
	_gate("LS1", talked and "stall" in label and VoiceWords.money(price) in label and "afraid to speak" in scare and price > int(a.rec.coin) + ValleyLaw.GOODS_VALUE_CP
		and quiet and c1 - purse() == price and "will say nothing of" in said and _panel_label("attitude:bribe") != label,
		"a quiet word at the stall: the choices say what they are about, the price is paid, the panel says who keeps quiet",
		"'%s' '%s' took %d paid %d of %d: %s" % [label, scare, int(a.rec.coin), c1 - purse(), price, said])
	if not quiet:
		return

	# ---- LS2: F5, F9, the hour and the night ----
	await _esc()
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	dl.store.silenced.clear()                       # PLANTED: what the load must bring back
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	dl = v.session.deeds
	var kept := PeopleSim.keeps_quiet(dl.store, ka, ev)
	ValleyLawLife.pass_minutes(v, 60)
	await _frames(40)
	var hour := _charges()
	await _morning()
	_gate("LS2", kept and hour == "[]" and law().open_charges(slot).is_empty() and dl.arrest_goal(slot).is_empty() and (dl.store.info_row(ka, ev) as Dictionary).size() > 0,
		"saved and loaded; neither the hour nor the night brings it out", "kept %s, hour %s, morning %s" % [kept, hour, _charges()])

	# ---- LS5 first half: a frightened keeper (her fear runs while the rest goes on) ----
	var f := await _quiet_theft([ka])
	var kf := int((f.get("rec", {}) as Dictionary).get("victim", 0))
	var cowed := false
	if kf != 0:
		_temper(kf, {BOLD: -100, HONEST: 0})
		if await _word_with(kf):
			await _answer("attitude:threaten", true)
			cowed = PeopleSim.keeps_quiet(dl.store, kf, int(f.rec.event))
			print("  threat: %s" % _said())
	ValleyLawLife.pass_minutes(v, 60)
	await _frames(40)
	var held5 := _charges()

	# ---- LS3: refused ----
	await _morning()
	var b := await _quiet_theft([ka, kf])
	var kb := int((b.get("rec", {}) as Dictionary).get("victim", 0))
	if kb == 0:
		_gate("LS3", false, "a third quiet theft")
		return
	_temper(kb, {HONEST: 100, GREEDY: -100})
	var b3 := law().bounty(slot)
	var c3 := purse()
	var talked3 := await _word_with(kb)
	await _answer("attitude:bribe", false)
	var said3 := _said()
	var told := _kinds()
	await _esc()
	ValleyLawLife.pass_minutes(v, 60)
	await _frames(40)
	_gate("LS3", talked3 and "Bribe" in told and purse() == c3 and law().bounty(slot) > b3 and "tells the watch" in said3 and "Theft" in _kinds() and _agree(_readers()),
		"an honest keeper refuses and goes to the watch: a second charge; the hour brings the theft; one record", "%s | %s then %s, bounty %d -> %d" % [said3, str(told), _charges(), b3, law().bounty(slot)])

	# ---- LS4: for sale after all; the assize without her ----
	# Whoever has said no is not asked a second time that day (TalkMenu). STAGED: the day is struck out of the menu's book, for in a real
	# one the town would have talked, and the bench hears eight at most, with her or without.
	(TalkMenu.register(v.session)._of(slot)["asked"] as Dictionary).clear()
	_temper(kb, {HONEST: -100, GREEDY: 100})
	var theft_ev := int(b.rec.event)
	var talked4 := await _word_with(kb)
	await _answer("attitude:bribe", true)
	var said4 := _said()
	await _esc()
	await LJ.walk_to(self, v, ValleyLawLife.of(v).places(v).court, 1.0)
	await _frames(2)
	if dp().is_card_open():
		await _esc()
	await _key(&"interact")
	await _frames(2)
	var facts := _card_facts()
	var wit := law().court_witnesses(slot)
	var saw := wit.filter(func(w: Dictionary) -> bool: return int(w.hops) == 0).size()
	ValleyLaw.planted_court_deaf = true
	var deaf := law().court_witnesses(slot).size()
	ValleyLaw.planted_court_deaf = false
	# He hears them first, by the card's own rows: each is answered once, and then the bench has no more to call.
	var spoke: Array = []
	var w0 := wit.duplicate(true)
	await _press_card("hear")
	for _i in 3:
		await _frames(2)
		if not "sway" in LJ.card_ids(v):
			break
		spoke.append(_card_text())
		await _press_card("sway")
	await _frames(2)
	var heard := law().hearing(slot).size()
	var moved := law().court_witnesses(slot).filter(func(w: Dictionary) -> bool: return float(w.credibility) != 1.0).size()
	_gate("LS4h", spoke.size() == mini(2, w0.size()) and heard == spoke.size() and moved == heard and not "hear" in LJ.card_ids(v) and "plead_not_guilty" in LJ.card_ids(v)
		and spoke.all(func(t: String) -> bool: return t.length() > 40 and not "{" in t), "the witnesses speak at the bench and each is answered once", "%s | %s" % [str(spoke), str(law().hearing(slot))])
	await _press_card("plead_not_guilty")
	await _frames(4)
	var line := ValleyLawLife.of(v).last_line
	_gate("LS4", talked4 and PeopleSim.keeps_quiet(dl.store, kb, theft_ev) and "The charge stands, with one witness fewer" in said4
		and "Witnesses: %d saw it" % saw in facts and deaf > wit.size() and "Will not speak: 1 other who knows" in facts and VoiceWords.count(saw, "eyewitness", "eyewitnesses") in line,
		"paid at last: the charge stands, the assize card and the trial count without what she will not say",
		"%s | %s | deaf court %d, court %d | %s" % [said4, facts, deaf, wit.size(), line])
	await _press_card("leave")
	if law().serving(slot):
		await _key(&"interact")
		await _press_card("wait_out")
		await _frames(10)

	# ---- LS5 second half: the fear wears off ----
	var left := int(dl.store.silenced.get("%d:%d" % [kf, int(f.rec.event)], 0)) - int(dl.store.tick) if kf != 0 else 0
	var before := "Theft" in _kinds()
	if left > 0:
		ValleyLawLife.pass_minutes(v, left + 70)
		await _frames(60)
	_gate("LS5", cowed and not "Theft" in held5 and left > 0 and not before and not PeopleSim.keeps_quiet(dl.store, kf, int(f.rec.event)) and "Theft" in _kinds(),
		"a frightened keeper says nothing while it lasts; worn off, the theft is charged", "cowed %s, held %s, %d min later %s" % [cowed, held5, left, _charges()])


func _end(j: Dictionary, base_orphans: int) -> void:
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("LS6", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("LIFE SILENCE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
