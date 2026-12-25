extends SceneTree
## Spec ledger S27: a man who storms his own home town with its besiegers is remembered for it (SiegeTurncoat).
## New Journey (his town is the one his journey begins in), then the Chronicle's own siege of it. The card is opened at the siege
## lines with the interact key and its button is clicked; everything is read after a week, a save and a load.
##   CARD    before he commits the card says whose town it is, the standing, the memory, the price and what the fall changes; to a
##           man without ties it says only that he is one more of the enemy's men, and nothing of this is done to him
##   HOLD    the town holds. STANDING lower with the realm and the town; MEMORY: townspeople who are not of the watch know it, think
##           less of him, and say it to his face; LAW: a charge with a price, a guard with the warrant, and he comes for him
##   AGAIN   another day of the same siege costs standing, and is not a second charge; once the first is paid for, it is
##   FALL    the town falls: the memory, the regard and the standing are there, the charge and the warrant are not
##   FAULTS  each part left undone (SiegeTurncoat.planted) turns that part's own check false
## SETUP by hand, labelled: a war is declared on the town's realm and the attacking host is made strong (or sent home), because no
## seed promises a siege of one's own town; the fight at the works is closed as won (test_siege_* play the fights).
## Run: godot --headless --path game --script res://tests/war/test_siege_own_town.gd   (FAULTS: test_siege_own_town_faults.gd)

const LJ := preload("res://tests/life/life_journey.gd")
const WW := preload("res://tests/war/war_worlds.gd")
const E := preload("res://people/people_enums.gd")
const PRESET := "shattered_provinces"
const HOST_MEN := 5000
const FEW := 40                      # the fewest debug_set_host_troops takes

var _fails := 0
var _checks := 0
var v: LivingValley = null
var slot := 0
var town := 0
var realm := 0
var tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, label, ("  (" + detail + ")") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _hours(n: int) -> void:
	var clock := v.living_clock as LivingClock
	for _h in n:
		clock.advance_minutes(60)
		clock.flush_jobs()
		await _frames(1)


func _vs() -> ValleySiege:
	return ValleySiege.of(v)


func _law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func _ch() -> Object:
	return v.session.chronicle


func _row() -> Dictionary:
	return ValleySiege.town_row(v.session, town)


func _save(name: String) -> bool:
	v.quick_save_base = tmp.path_join(name + ".rlmsav")
	var r := v.action_quick_save(true)
	await _frames(1)
	return bool(r.get("ok", false))


func _load(name: String) -> bool:
	v.quick_save_base = tmp.path_join(name + ".rlmsav")
	var r := v.action_quick_load(true)
	await _frames(4)
	return bool(r.get("ok", false))


# ------------------------------------------------------------------ the world

## SETUP: war on the town's realm, its enemies' hosts made strong, and the days until one lies before the town.
func _besiege() -> bool:
	realm = int(_row().get("owner", 0))
	var d := WW.besiege(_ch(), town, HOST_MEN, 70, true)
	v.session.sync_all()
	await _hours(1)
	print("  besieged on day %d: %s" % [d, str(_vs().state().siege)])
	return d >= 0 and _vs().is_besieged()


func _hosts(men: int) -> void:
	WW.small_hosts(_ch(), realm, men, mini(men, FEW))


# ------------------------------------------------------------------ the act

func _open_card() -> String:
	LJ.stand(v, _vs().lines_pos() + _vs().dir() * 0.8)
	for _i in 60:
		await _frames(1)
		if _vs().last_prompt != "":
			break
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"interact", down))
		await _frames(2)
	return _texts(v.hud_orchestrator.interaction_card) if _vs()._card_open() else ""


static func _texts(n: Node) -> String:
	var out := ""
	if n is Label or n is Button:
		out += String(n.get(&"text")) + " / "
	elif n is RichTextLabel:
		out += (n as RichTextLabel).get_parsed_text() + " / "
	for c: Node in n.get_children():
		out += _texts(c)
	return out


## Joins the assault by the card's own button; the fight is closed as won (SETUP).
func _storm() -> bool:
	if not _vs()._card_open() and await _open_card() == "":
		print("  the lines' card did not open: prompt '%s', open cards %s" % [_vs().last_prompt, str(LJ.card_ids(v))])
	if not LJ.press_card(v, "attack"):
		return false
	await _frames(3)
	var vb := ValleyBattle.of(v)
	if not vb.is_active():
		return false
	vb.close_battle(RealmBattle.OUT_OURS)
	vb.clear_field()
	await _frames(2)
	return true


# ------------------------------------------------------------------ what is left of it

func _reading() -> Dictionary:
	var fl: FactionLedger = v.session.progression.faction_ledger
	var st: Object = v.session.deeds.ensure()
	var me: int = v.session.deeds.join_slot(slot)
	var out := {"town": int(fl.get_settlement_rep(slot, town).get("standing", 0)), "realm": 0, "opinion": 0, "folk": 0}
	for fid: String in fl.factions:
		if fid == _fid:
			out["realm"] = int(fl.get_faction_rep(slot, fid).get("standing", 0))
	for id: int in _folk(st):
		out["opinion"] = int(out.opinion) + int(st.call(&"opinion", id, me))
		out["folk"] = int(out.folk) + 1
	return out

var _fid := ""


## The townspeople who are not of the watch.
func _folk(st: Object) -> Array:
	var out: Array = []
	for id: int in (st.get(&"persons") as Dictionary):
		var p: Dictionary = st.persons[id]
		if (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & (E.P_PLAYER | E.P_OUTLAW)) == 0 and st.token(int(p.role)) != &"role.guard":
			out.append(id)
	out.sort()
	return out


## The storm's deeds in the people's store.
func _events(st: Object) -> Array:
	return (st.events as Dictionary).keys().filter(func(ev: int) -> bool: return st.token(int(st.events[ev].subkind)) == StringName(SiegeTurncoat.SUBKIND))


## {standing, memory, law: bool, why: String} against the reading `was` before the storm.
func _left(was: Dictionary) -> Dictionary:
	var now := _reading()
	var st: Object = v.session.deeds.ensure()
	var evs := _events(st)
	var knows: Array = _folk(st).filter(func(id: int) -> bool: return evs.any(func(ev: int) -> bool: return not (st.info_row(id, ev) as Dictionary).is_empty()))
	var less: Array = knows.filter(func(id: int) -> bool: return int(st.opinion(id, v.session.deeds.person_of(slot))) < 0)
	var said := ""
	for id: int in knows:
		var o: Dictionary = v.session.deeds.opener(slot, String(st.extra[id].get("key", "")))
		if _own_words(String(o.get("deed_line", ""))):
			said = "%s: %s" % [st.display_name(id), String(o.deed_line)]
			break
	var charges := _charges()
	var goal: Dictionary = v.session.deeds.arrest_goal(slot)
	var rec := _law().record(slot)
	return {"standing": int(now.town) < int(was.town) and int(now.realm) < int(was.realm),
		"memory": knows.size() >= 2 and not less.is_empty() and int(now.opinion) < int(was.opinion) and said != "",
		"law": charges.size() == 1 and int(charges[0].bounty) > 0 and bool(rec.wanted) and int(rec.bounty) >= int(charges[0].bounty) and int(goal.get("cause", 0)) in evs,
		"charges": charges, "knows": knows.size(), "opinion": int(now.opinion), "goal": goal,
		"why": "standing town %d -> %d, realm %d -> %d; %d of %d know, %d think ill, opinions %d -> %d, said '%s'; charges %s, bounty %d, warrant %s" % [int(was.town), int(now.town),
			int(was.realm), int(now.realm), knows.size(), int(now.folk), less.size(), int(was.opinion), int(now.opinion), said, str(charges), int(rec.bounty), str(goal)]}


func _charges() -> Array:
	return _law().open_charges(slot).filter(func(c: Dictionary) -> bool: return String(c.subtype) == SiegeTurncoat.SUBKIND)


static func _own_words(line: String) -> bool:
	for w: String in ["our own walls", "came at our walls", "besiegers' copper", "stood in their line", "climbed our walls", "eaten at our tables"]:
		if line.contains(w):
			return true
	return false


## The storm, then a week with the town holding, a save and a load.
func _week_held(was: Dictionary, name: String) -> Dictionary:
	var stormed := await _storm()
	for _d in 7:
		_hosts(FEW)               # SETUP: the hosts have melted away: the town holds
		await _hours(24)
	var saved := await _save(name)
	var loaded := await _load(name)
	var out := _left(was)
	out["ok"] = stormed and saved and loaded and int(_row().get("owner", 0)) == realm
	return out


func _run() -> void:
	print("== a man storms his own town ==")
	var sd := WW.home_falls(PRESET, HOST_MEN)
	if sd == 0:
		_ok("CARD", "a world whose first town can be besieged", false)
		quit(1)
		return
	var j: Dictionary = await LJ.begin(self, "siege_own_town", PRESET, sd)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("CARD", "New Journey boots the valley", false, String(j.get("error", "")))
		quit(1)
		return
	v.enable_autosave = false
	tmp = String(j.tmp)
	slot = v.local_slot
	town = int(v.session.active_settlement_id)
	await _journey()
	await LJ.finish(self, j)
	print("siege_own_town: %d/%d checks pass in %d s" % [_checks - _fails, _checks, Time.get_ticks_msec() / 1000])
	quit(1 if _fails > 0 else 0)


func _journey() -> void:
	_ok("CARD", "the town his journey begins in is his own; another is not", SiegeTurncoat.tie(v.session, slot, town) == "home" and SiegeTurncoat.tie(v.session, slot, town + 1) == "")
	var sieged := await _besiege()
	_ok("CARD", "SETUP: the Chronicle lays siege to his own town", sieged, str(_row()))
	if not sieged:
		return
	_fid = ValleyRankVerbs.of(v.session).home_faction(slot)
	var was := _reading()
	var nm := String(v.session.settlement_name(town))
	var price := VoiceWords.money(SiegeTurncoat.price(v.session, slot))
	var t := await _open_card()
	_ok("CARD", "the card says before he commits: his own town, the standing, the memory, the price, and what the fall changes",
		t.contains(nm + " is your own town.") and t.contains("lose standing") and t.contains("remember it") and t.contains("wants you for " + price) and t.contains("If it falls"), t.left(900))
	var said := SiegeTurncoat.hint(v.session, slot, town + 1, 1, "Elsewhere")
	_ok("CARD", "to a man without ties it says only that he is one more of the enemy's men", said.contains("no ties") and not said.contains("watch"), said)
	if not _vs()._card_open():
		print("  prompt '%s' at %s" % [_vs().last_prompt, str(v.player_actor.global_position)])
		return
	LJ.press_card(v, "leave")
	await _frames(2)
	var now := _reading()
	_ok("CARD", "reading it has cost him nothing", _charges().is_empty() and _events(v.session.deeds.ensure()).is_empty() and int(now.town) == int(was.town) and int(now.realm) == int(was.realm),
		"%s -> %s, %s" % [str(was), str(now), str(_charges())])      # (not the sum of opinions: people come and go in a besieged town)
	if not await _save("before"):
		_ok("HOLD", "the hour before the storm is saved", false)
		return

	if _faults():
		await _journey_faults(was)
	else:
		await _journey_held(was)
		await _journey_fallen(was)


func _faults() -> bool:
	return false


func _journey_held(was: Dictionary) -> void:
	var l := await _week_held(was, "held")
	_ok("HOLD", "a week, a save and a load on, the town still stands", bool(l.ok), str(_row().get("owner", 0)))
	_ok("HOLD", "STANDING: lower with the town and its realm", bool(l.standing), l.why)
	_ok("HOLD", "MEMORY: townspeople know it, think the less of him, and say so to his face", bool(l.memory), l.why)
	_ok("HOLD", "LAW: one charge with its price, and a guard has the warrant", bool(l.law), l.why)
	_ok("HOLD", "the sheet names it in words", _law().charge_words(slot) == "taking arms against the town", _law().charge_words(slot))
	var came := await _guard_comes()
	_ok("HOLD", "the guard comes for him in the town, and the card has the charge", came.contains("taking arms against the town"), came.left(400))

	# ---- another day at the same walls
	LJ.press_card(v, "arrest:pay")               # he answers the guard: going back to a save waits until no card is open
	for _i in 20:
		await _frames(3)
		if not v._is_any_modal_open():
			break
		await LJ.press(self, v, &"ui_cancel")
	await _load("before")
	var first := await _storm()
	var one := _reading()
	await _hours(24)
	var again_card := await _open_card()
	var second := await _storm()
	var two := _reading()
	_ok("AGAIN", "a second day at the walls costs standing again, less than the first, and is no second charge", first and second and again_card.contains("knows already") and int(two.town) < int(one.town)
		and int(one.town) - int(two.town) < int(was.town) - int(one.town) and _charges().size() == 1 and _events(v.session.deeds.ensure()).size() == 1,
		"%d -> %d -> %d, %s" % [int(was.town), int(one.town), int(two.town), str(_charges())])
	_law().answer_charges(slot, _law().open_charges(slot))
	await _hours(24)
	await _open_card()
	var third := await _storm()
	_ok("AGAIN", "the first one paid for, the next storm is a deed and a charge of its own", third and _charges().size() == 1 and _events(v.session.deeds.ensure()).size() == 2, str(_charges()))


func _journey_fallen(was: Dictionary) -> void:
	await _load("before")
	var back := _reading()
	_ok("FALL", "loaded back to before the storm nothing is held against him", _charges().is_empty() and _events(v.session.deeds.ensure()).is_empty() and int(back.town) == int(was.town) and int(back.realm) == int(was.realm), "%s, %s, was %s" % [str(_charges()), str(back), str(was)])
	await _storm()
	var held := _charges().size()
	await _save("fall")
	# Who ends the siege decides what becomes of the town: a realm at the limit its land sets sacks it and goes (cloud PR), one with room keeps
	# it. So from the same save one enemy after another has the strong host, until one of them takes it.
	var h := 0
	for nth: int in [3]:                            # OPEN (25 Dec): at seed 7 all five enemies tried sack it and go; the row wants a world where one has room
		await _load("fall")
		h = 0
		while int(_row().get("owner", 0)) == realm and h < 24 * 24:
			WW.one_host(_ch(), realm, HOST_MEN, nth, FEW)
			await _hours(1)
			h += 1
		print("  the %d. enemy strong: after %d hours the town is %d's, besieged %s, %.2f done" % [nth + 1, h, int(_row().get("owner", 0)), _row().get("besieged"), float(_row().get("siege_progress", 0.0))])
		if int(_row().get("owner", 0)) != realm:
			break
	var fell := int(_row().get("owner", 0)) != realm
	await _hours(24 * 7)
	await _save("fallen")
	await _load("fallen")
	var l := _left(was)
	_ok("FALL", "the charge stood when the town was stormed, and the town has fallen", held == 1 and fell, "charges %d, after %d hours, owner %d" % [held, h, int(_row().get("owner", 0))])
	_ok("FALL", "a week under its new lord: remembered still, thought the less of, and the standing with the town as lost", bool(l.memory) and int(_reading().town) < int(was.town), l.why)
	_ok("FALL", "the new holder's law does not hunt him", (l.charges as Array).is_empty() and (l.goal as Dictionary).is_empty() and not bool(_law().record(slot).wanted), l.why)

	# ---- a town that is not his home, whose people come to think well of him
	var fl: FactionLedger = v.session.progression.faction_ledger
	var other := 0
	for sid: int in fl.settlements:
		if sid != town and other == 0 and fl.factions.has(String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))):
			other = sid
	var before := SiegeTurncoat.tie(v.session, slot, other)
	for _i in 5:
		fl.record_deed(slot, String(fl.settlements[other].controlling_faction), "defend_town", other, 1.0)
	_ok("TIE", "a town he is a stranger to becomes one that knows him once its people think well of him, and the card says so",
		before == "" and SiegeTurncoat.tie(v.session, slot, other) == "known" and SiegeTurncoat.hint(v.session, slot, other, 1, "Elsewhere").contains("know you well"),
		"'%s' -> '%s', standing %d" % [before, SiegeTurncoat.tie(v.session, slot, other), int(fl.get_settlement_rep(slot, other).get("standing", 0))])


## Each part left undone is caught by its own check.
func _journey_faults(was: Dictionary) -> void:
	for part: String in ["standing", "memory", "law"]:
		await _load("before")
		SiegeTurncoat.planted = part
		var f := await _week_held(was, "fault")
		SiegeTurncoat.planted = ""
		_ok("FAULT", "PLANTED, no %s: the week's own check of it fails" % part, bool(f.ok) and not bool(f[part]), f.why)
		if part != "memory":          # the watch acts on what it remembers: with no memory there is no warrant either
			_ok("FAULT", "and the other parts stand", ["standing", "memory", "law"].all(func(q: String) -> bool: return q == part or bool(f[q])), f.why)


## He walks into the square and waits; the text of the arrest card, "" when nobody came.
func _guard_comes() -> String:
	var from := Time.get_ticks_msec()
	while minute() < 9 * 60 or minute() > 17 * 60:
		await _hours(1)
	LJ.stand(v, Vector3(4.0, 0.0, -6.0))
	while Time.get_ticks_msec() - from < 180000:
		await _frames(5)
		if "arrest:pay" in LJ.card_ids(v):
			return _texts(v.hud_orchestrator.interaction_card)
	return ""


func minute() -> int:
	return posmod(int(_ch().call(&"get_tick")), 1440)
