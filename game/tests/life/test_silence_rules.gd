extends SceneTree
## Silencing a witness (docs/cloud/x/law.md): the rules, on a headless valley session, no walked town. Seconds.
##   SR1  the price: a robbed keeper wants what was taken back and more than a thief can gain; the honest and the greedy
##        ask more; hearsay is half
##   SR2  the odds: the greedy and crooked are likely to take it, the honest unlikely, a grave crime and a victim harder
##   SR3  fear: the timid keep it longer, 1 to 7 days
##   SR4  only somebody the player knows of is offered; a second witness is, once they have said it to the player's face
##   SR12 penance (ValleyLaw.atone): a little, once a week, not while a charge is open; kept by a save
##   SR5  paid: the price leaves the purse, the memory stays, and neither the hour nor the night brings it out;
##        CONTROL: unpaid, the same theft is charged; PLANTED: gossip that ignores the mark carries it to the watch
##   SR6  no coin, no deed; asked again the same day the answer is the same
##   SR7  an honest one refuses and tells: a second charge, and they are its witness
##   SR8  a threat holds while the fear lasts, then it comes out; coin can replace fear; PLANTED: fear that never ends
##   SR9  the assize hears the silenced one no more and weighs less; the card's count agrees; PLANTED: a court that does
##   SR10 the marks survive the save and the snapshot, an older snapshot loads, and they go when the crime is forgotten
##   SR11 seen paying: the bribe is a charge of its own
##   godot --headless --path game --script res://tests/life/test_silence_rules.gd

const E := preload("res://people/people_enums.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const HONEST := 2
const GREEDY := 3
const BOLD := 0

var checks := 0
var fails := 0
var s: ValleySession = null
var dl: ValleyDeeds = null
var law: ValleyLaw = null
var pid := 0
var near: Array = []           # who stands by while the player talks


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _boot(coin := 900) -> void:
	near = []
	s = ValleySession.new()
	s.boot({"seed": 1, "player_slots": [0]})
	dl = s.deeds
	pid = dl.join_slot(0, "Aaron Wayfarer", "a red hood")
	dl.advance_to_hour(11)
	law = ValleyLaw.of(s)
	law.pay(0, coin - law.purse(0))
	dl.eyes[0] = _look


## The scene's eyes (a method, not a lambda: a session may outlive this script).
func _look() -> Dictionary:
	return {"pos": Vector3.ZERO, "observers": near, "los": Callable()}


func _id(key: String) -> int:
	return dl.person_by_key(key)


func _obs(key: String, at := Vector3(0, 1.5, 2)) -> Dictionary:
	return {"id": _id(key), "key": key, "pos": at, "facing": Vector3(0, 0, -1), "awake": true}


func _theft(keeper: String, seen_by: Array = [], coin := 10) -> Dictionary:
	return dl.record(0, &"Theft", {"victim_key": keeper, "pos": Vector3.ZERO, "observers": seen_by.map(func(k: String) -> Dictionary: return _obs(k)),
		"coin": coin, "magnitude": 0.6, "subkind": "stall", "place_key": "market", "mode": "omniscient"})


## A temper of the test's choosing (PLANTED: which of the town's people says yes is their nature and the day's luck).
func _temper(key: String, axis: int, v: int) -> void:
	dl.store.persons[_id(key)].traits[axis] = v


func _willing(key: String) -> void:
	_temper(key, HONEST, -100)
	_temper(key, GREEDY, 100)


func _upright(key: String) -> void:
	_temper(key, HONEST, 100)
	_temper(key, GREEDY, -100)


func _p(verb: String, key: String) -> float:
	var npc := _id(key)
	var c: Dictionary = Ctx.build(dl.store, npc, pid, dl.dialogue.memory(pid), dl.dialogue.overrides_for(pid))
	return dl.dialogue.silence_p(verb, pid, npc, c, law.silence_stake(0, npc)[verb])


func _ask(key: String, verb: String) -> Dictionary:
	dl.dialogue.choose(pid, _id(key), "open")
	return dl.dialogue.choose(pid, _id(key), "attitude:" + verb)


func _law_line(r: Dictionary) -> String:
	for l: Dictionary in r.lines:
		if String(l.kind) == "law":
			return String(l.text)
	return ""


func _label(r: Dictionary, id: String) -> String:
	for m: Dictionary in r.menu:
		if String(m.id) == id:
			return String(m.label)
	return ""


func _kinds() -> Array:
	return law.open_charges(0).map(func(c: Dictionary) -> String: return String(c.kind))


func _holders(ev: int) -> int:
	return dl.store.persons.keys().filter(func(id: int) -> bool: return not dl.store.is_player(id) and not dl.store.info_row(id, ev).is_empty()).size()


## A theft only its keeper knows of, paid for (or not); then the hour and the night. What came out.
func _night(pay: bool, planted := false) -> Dictionary:
	_boot()
	_willing("dain_copper")
	var rec := _theft("dain_copper")
	var ev := int(rec.event)
	var out := {"ev": ev, "price": int(law.silence_stake(0, _id("dain_copper")).bribe.price), "purse0": law.purse(0)}
	if pay:
		var r := _ask("dain_copper", "bribe")
		out["line"] = _law_line(r)
		out["after"] = _label(r, "attitude:bribe")
	out["paid"] = int(out.purse0) - law.purse(0)
	PeopleSim.planted_mark_ignored = planted
	dl.advance_to_hour(9)
	law.charge_known(0)
	law.sync_warrant(0)
	PeopleSim.planted_mark_ignored = false
	out["holders"] = _holders(ev)
	out["charges"] = _kinds()
	out["warrant"] = not dl.arrest_goal(0).is_empty()
	return out


func _run() -> void:
	# ---- SR1-SR3: the numbers ----
	var fair := ValleyLaw.silence_price(22, 0, 0, 0, 0)
	var robbed := ValleyLaw.silence_price(22, 0, 0, 0, 20 + ValleyLaw.GOODS_VALUE_CP)
	_gate("SR1", fair == 22 and ValleyLaw.silence_price(22, 100, 0, 0, 0) == 33 and ValleyLaw.silence_price(22, 0, 100, 0, 0) == 33
		and ValleyLaw.silence_price(40, 0, 0, 1, 0) == 20 and robbed >= ValleyDeeds.THEFT_MAX_COIN + ValleyLaw.GOODS_VALUE_CP + ValleyLaw.FINE_MIN_CP,
		"honest and greedy ask more, hearsay half, a robbed keeper more than was taken", "fair %d robbed %d" % [fair, robbed])
	_boot()
	var ps := {}
	for k: String in ["dain_copper", "maelis_coin", "tessa_road", "vela_loom"]:
		_theft(k)
		ps[k] = snappedf(_p("bribe", k), 0.01)
	_theft("dain_copper", ["marta_quillfeather"])
	ps["marta"] = snappedf(_p("bribe", "marta_quillfeather"), 0.01)
	_theft("dain_copper", ["wendel_marsh"])
	ps["wendel"] = snappedf(_p("bribe", "wendel_marsh"), 0.01)
	var c: Dictionary = Ctx.build(dl.store, _id("marta_quillfeather"), pid, dl.dialogue.memory(pid), {})
	var st := {"price": 200, "grave": false, "victim": false}
	var light: float = dl.dialogue.silence_p("bribe", pid, _id("marta_quillfeather"), c, st)
	st.grave = true
	var grave: float = dl.dialogue.silence_p("bribe", pid, _id("marta_quillfeather"), c, st)
	_gate("SR2", ps.dain_copper > 0.7 and ps.dain_copper > ps.maelis_coin and ps.maelis_coin > ps.vela_loom and ps.wendel < 0.35 and grave < light,
		"the crooked likely take it, the honest unlikely, a grave crime harder", "%s light %.2f grave %.2f" % [str(ps), light, grave])
	var bold := PeopleSim.fear_days([100, 0, 0, 0, 0, 0, 0, 0])
	var plain := PeopleSim.fear_days([0, 0, 0, 0, 0, 0, 0, 0])
	var timid := PeopleSim.fear_days([-100, 0, 0, 0, 0, 0, 0, 0])
	_gate("SR3", bold == 1 and plain == 2 and timid == 7, "the timid keep it longer", [bold, plain, timid])

	# ---- SR4: who the player can know of ----
	_boot()
	var r4 := _theft("vela_loom", ["marta_quillfeather", "harl_tenpenny"])
	var w4: Array = r4.witnesses
	var first := law.silence_stake(0, int(w4[0]))
	var hidden := law.silence_stake(0, int(w4[1]))
	dl.dialogue.choose(pid, int(w4[1]), "open")
	var told: Dictionary = dl.dialogue.choose(pid, int(w4[1]), "topic:your_deeds")
	var after := law.silence_stake(0, int(w4[1]))
	_gate("SR4", w4.size() == 2 and not first.is_empty() and hidden.is_empty() and not after.is_empty() and "stall" in _label(told, "attitude:bribe")
		and law.silence_stake(0, _id("odile_vane")).is_empty(), "offered only over what the player can know they saw", [first.get("bribe", {}).get("label", ""), _label(told, "attitude:threaten")])

	# ---- SR5: paid ----
	var paid := _night(true)
	var unpaid := _night(false)
	var plant := _night(true, true)
	_gate("SR5", int(paid.paid) == int(paid.price) and "will say nothing of what you took from his stall" in String(paid.line) and int(paid.holders) == 1
		and (paid.charges as Array).is_empty() and not bool(paid.warrant), "paid: the hour and the night bring nothing out", paid)
	_gate("SR5c", "Theft" in unpaid.charges and int(unpaid.holders) > 1, "CONTROL: unpaid, it is charged and spreads", unpaid)
	_gate("SR5p", int(plant.holders) > 1 and "Theft" in plant.charges, "PLANTED FAULT caught: gossip that ignores the mark carries it", plant)

	# ---- SR6 ----
	_boot(5)
	_theft("dain_copper", [], 1)
	var n6: int = dl.log.size()
	_ask("dain_copper", "bribe")
	var broke: bool = dl.log.size() == n6 and law.purse(0) == 6
	_boot()
	_temper("tessa_road", HONEST, 0)      # not so honest that she runs to the watch
	_theft("tessa_road")
	var same := true
	var a0 := ""
	for i in 5:
		_boot_talk_only()
		var ok6 := bool(_try("tessa_road").ok)
		a0 = str(ok6) if i == 0 else a0
		same = same and (str(ok6) == a0)
		if ok6:
			break
	_gate("SR6", broke and same, "no coin, no deed; the same day, the same answer", "broke %s answer %s" % [broke, a0])

	# ---- SR7: refused and told ----
	_boot()
	_upright("wendel_marsh")
	_theft("vela_loom", ["wendel_marsh"])
	var b7 := law.bounty(0)
	var c7 := law.purse(0)
	var r7 := _ask("wendel_marsh", "bribe")
	var bribe7 := law.open_charges(0).filter(func(ch: Dictionary) -> bool: return String(ch.kind) == "Bribe")
	_gate("SR7", bribe7.size() == 1 and law.bounty(0) > b7 and law.purse(0) == c7 and "tells the watch that you offered a bribe" in _law_line(r7)
		and not PeopleSim.keeps_quiet(dl.store, _id("wendel_marsh"), int(bribe7[0].ev)) and law.court_witnesses(0).any(func(w: Dictionary) -> bool: return int(w.witness_id) == _id("wendel_marsh")),
		"an honest one refuses and tells: a second charge", "%s bounty %d -> %d %s" % [_law_line(r7), b7, law.bounty(0), str(_kinds())])

	_willing("wendel_marsh")
	var again := _law_line(_ask("wendel_marsh", "bribe"))
	_gate("SR7b", "what he saw at the stall and the bribe you offered" in again and not law.court_witnesses(0).any(func(w: Dictionary) -> bool: return int(w.witness_id) == _id("wendel_marsh")),
		"bought after all, he says nothing of the refused bribe either", again)

	# ---- SR12: penance (A48) ----
	_boot()
	var clean := String(law.atone(0).why)
	_theft("vela_loom", ["wendel_marsh"])
	dl.store.persons[pid].infamy = int(0.25 * ValleyDeeds.E.FX_ONE)
	var b9 := law.bounty(0)
	var open9 := law.atone(0)
	law.answer_all(0)
	var one := law.atone(0)
	var two := law.atone(0)
	law.from_dict(0, law.to_dict(0))
	var loaded := String(law.atone(0).why)
	dl.advance_days(ValleyLaw.ATONE_DAYS)
	var b9b := law.bounty(0)
	var week := law.atone(0, 0.5)
	_gate("SR12", clean == "clean" and String(open9.why) == "open" and float(open9.left) == 0.25 and b9 > 0 and absf(float(one.lowered) - ValleyLaw.ATONE_MOST) < 0.001
		and String(two.why) == "early" and loaded == "early" and absf(float(week.lowered) - ValleyLaw.ATONE_MOST * 0.5) < 0.001 and law.bounty(0) == b9b,
		"penance lowers the town's memory of him a little, once a week, never while a charge is open, and no bounty with it",
		[clean, open9, one, String(two.why), loaded, week])

	# ---- SR8: fear ----
	var f8 := _fear(false)
	_gate("SR8", bool(f8.cowed) and (f8.during as Array).is_empty() and "Theft" in f8.late and "Threaten" in f8.late, "a threat holds for its days, then the theft and the threat come out", f8)
	_gate("SR8b", bool(f8.replaced), "coin can replace fear, a second threat is not offered", f8.get("offer", ""))
	var p8 := _fear(true)
	_gate("SR8p", (p8.late as Array).is_empty(), "PLANTED FAULT caught: fear that never ends keeps it in for ever", p8)

	# ---- SR9: the court ----
	_boot()
	_willing("marta_quillfeather")
	_theft("vela_loom", ["marta_quillfeather", "harl_tenpenny"])
	var w0 := law.court_witnesses(0)
	var sc0 := _score()
	var line9 := _law_line(_ask("marta_quillfeather", "bribe"))
	var w1 := law.court_witnesses(0)
	var sc1 := _score()
	ValleyLaw.planted_court_deaf = true
	var wp := law.court_witnesses(0)
	ValleyLaw.planted_court_deaf = false
	_gate("SR9", w1.size() == w0.size() - 1 and sc1 < sc0 - 10.0 and law.silent_witnesses(0) == 1 and "The charge stands, with one witness fewer" in line9 and "Theft" in _kinds(),
		"the assize hears one fewer and weighs less; the charge stands", "%d -> %d witnesses, case %.1f -> %.1f" % [w0.size(), w1.size(), sc0, sc1])
	_gate("SR9p", wp.size() == w0.size(), "PLANTED FAULT caught: a court that ignores the mark hears her", wp.size())
	var tr := law.stand_trial(0, false)
	_gate("SR9t", int(tr.witnesses) == w1.size() and int((tr.docket.scores as Dictionary).direct_eyewitnesses) == w1.size(), "the trial's own words count the same", tr.line)

	# ---- SR10: saves ----
	var marks: Dictionary = dl.store.silenced.duplicate()
	var cap: Dictionary = ValleyPeopleSave.capture_people(dl)
	dl.store.silenced.clear()
	ValleyPeopleSave.restore_people(dl, cap)
	var kept: bool = not marks.is_empty() and dl.store.silenced == marks
	var snap: PackedByteArray = dl.store.snapshot()
	var other: Object = ValleyPeople.build(3, 0)
	other.load_snapshot(snap)
	var old: Dictionary = bytes_to_var(snap)
	old.erase("silenced")
	var older: Object = ValleyPeople.build(3, 0)
	older.load_snapshot(var_to_bytes(old))
	var k0 := String(marks.keys()[0])
	var had: bool = other.silenced == marks
	other.info.clear()                   # nobody remembers it any more, nor the bribe it was the cause of
	other.goals.clear()
	other.set_tick(int(other.tick) + 61 * 1440)
	other.forget_events()
	_gate("SR10", kept and had and older.silenced.is_empty() and not other.silenced.has(k0), "saved, in the snapshot, an older one loads, forgotten with the crime",
		"%s kept %s snapshot %s gone %s" % [str(marks), kept, had, not other.silenced.has(k0)])

	# ---- SR11: seen paying ----
	_boot()
	_willing("dain_copper")
	_theft("dain_copper")
	near = [_obs("odile_vane")]
	var line11 := ""
	for i in 8:
		if dl.talk_witnesses(pid, _id("dain_copper")).size() == 1:
			break
		near[0].pos.z = 2.0 - 0.2 * i
	line11 = _law_line(_ask("dain_copper", "bribe"))
	near = [_obs("odile_vane", Vector3(0, 1.5, 9))]
	var far := dl.talk_witnesses(pid, _id("dain_copper")).size()
	_gate("SR11", _kinds() == ["Bribe"] and "Odile saw you pay" in line11 and far == 0, "seen paying is a charge of its own; from nine metres nobody sees it", line11)
	s = null
	dl = null
	law = null
	print("SILENCE RULES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _boot_talk_only() -> void:
	dl.dialogue.choose(pid, _id("tessa_road"), "farewell")


func _try(key: String) -> Dictionary:
	_ask(key, "bribe")
	return dl.dialogue.last_attitude


## The prosecution's weight of a trial begun now (not guilty), put back after.
func _score() -> float:
	var tr: TrialSim = law.cc(0).trials
	var b: Dictionary = tr.begin_trial(0, ValleyLaw.JURISDICTION, law.magistrate(), law.court_witnesses(0), [], "surrender", law.now_tick())
	tr.active_trials_by_slot.erase(0)
	return float((b.trial.scores as Dictionary).effective_score)


## A theft whose keeper is frightened: what is charged a day before the fear ends, and two days after.
func _fear(planted: bool) -> Dictionary:
	_boot()
	_temper("vela_loom", BOLD, -100)
	var ev := int(_theft("vela_loom").event)
	var out := {"cowed": false}
	for i in 12:                         # the day's answer may be no: another day, another theft
		_ask("vela_loom", "threaten")
		if bool(dl.dialogue.last_attitude.ok):
			out.cowed = true
			break
		_boot()
		_temper("vela_loom", BOLD, -100)
		dl.advance_days(i + 1)
		dl.advance_to_hour(11)
		ev = int(_theft("vela_loom").event)
	var stake := law.silence_stake(0, _id("vela_loom"))
	out["offer"] = str(stake.keys())
	out["replaced"] = stake.has("bribe") and not stake.has("threaten")
	var days := PeopleSim.fear_days(dl.store.persons[_id("vela_loom")].traits)
	out["days"] = days
	out["until"] = int(dl.store.silenced.get("%d:%d" % [_id("vela_loom"), ev], -1)) - int(dl.store.tick)
	dl.advance_days(days - 1)
	law.charge_known(0)
	out["during"] = _kinds()
	PeopleSim.planted_fear_forever = planted
	dl.advance_days(2)
	law.charge_known(0)
	out["late"] = _kinds()
	PeopleSim.planted_fear_forever = false
	return out
