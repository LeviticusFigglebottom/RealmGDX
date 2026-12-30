extends SceneTree
## AUDIT_1 item 9 (crime), repaired by cloud X (docs/cloud/x/law.md, "One wanted record"). Played as QA's chaos
## player did (docs/cloud/qa/play/PLAY_2.md, chaos findings 1-4, 7, 8): New Journey, a theft at a market stall by
## the card's button, the tithe granary set alight by the card's button, the watch's arrest card, "Resist", a night
## at the Flagon asked for, the assize (plead guilty, pay), and then the warrant looked for everywhere it can show.
## Player commands only: keys go through Input.parse_input_event (E, Esc, U) the way QA's driver sent them
## (qa_play_common.gd on claude/cloud-qa-play2: press / close_all / open_panel, copied here); card choices are the
## card's real Button `pressed`; walking is LifeJourney's step walk (the body stood on the ground a physics frame at a
## time at walking pace, "step"). Time passes by the game's own means (a night at the Flagon; the living clock).
##   CR0  New Journey boots the valley with the law in it
##   CR1  a theft at a manned stall by the card's button while only its keeper looks (QA's theft: the keeper cried
##        "I saw you", no bystander did); the take is a share of the till (bounded THEFT_COIN..THEFT_MAX_COIN), not
##        4 coppers. The keeper knows the face: the watch will act on his word, so it is on the charge sheet
##   CR2  the granary set alight by the card's button, before eyes: arson is on the charge sheet with its own bounty,
##        and the Chronicle's deed did not post a second, witness-less crime (one record)
##   CR3  the one record agrees everywhere: ValleyLaw.record, ValleySurfaces.player_state and the TrialSim the Crime
##        screen reads show the same wanted flag and bounty
##   CR4  the watch comes: the arrest card names arson and theft and asks their fine
##   CR5  "Resist" costs: a charge of resisting the watch, a higher bounty, the guard's blow (hp), the warrant stands
##   CR6  no quiet night while wanted: E at the Flagon does not sleep (the clock does not move)
##   CR7  the assize: a guilty plea is worded as a confession naming arson; a fine is paid (bounded)
##   CR8  the verdict answered everything: no charges, bounty 0, no warrant, player_state clean
##   CR9  the Crime screen (U) shows the same clean record
##   CR10 the next night sleeps, and the morning after no arrest card comes and nobody pursues (QA: "next morning
##        'You're wanted for theft'": the keeper's word reached the watch in the night after the assize)
##   CR11 PLANTED FAULT: a stray bounty written into ValleySurfaces' old fields does not reach player_state (one
##        record); a debt posted on the name the way a loan default is (a fine on the bus) shows in the record and on
##        the Crime screen, and the assize card collects it (QA round 2, AUDIT_1 round 2 item 8)
##   CR12 zero script errors and zero orphan nodes (checked last)
##   godot --headless --path game --script res://tests/life/test_fix_crime.gd

const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

## The game's constants read from the scripts (so this test also runs, and fails, on the tree before the repair).
var K_DEEDS: Dictionary = (load("res://scenes/valley/valley_deeds.gd") as Script).get_script_constant_map()
var K_LAW: Dictionary = (load("res://scenes/valley/valley_law.gd") as Script).get_script_constant_map()
var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func dp() -> ValleyDeedsPresenter:
	return v._deeds_presenter()


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func purse() -> int:
	return v.session.surfaces.coin_of(slot)


func hp() -> int:
	return int(v.session.surfaces.player_state(slot).get("hp", 0))


## One key press and release through Input (QA's qa_play_common.press): the viewport routes it as a real key.
func _key(action: StringName) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await _frames(2)
	Input.parse_input_event(LJ.action_event(action, false))
	await _frames(2)


## Esc (QA's close_all: a real Esc matches dialogue_close and ui_cancel).
func _esc() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await _key(&"dialogue_close")
		await _key(&"ui_cancel")


func _press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(3)
	return ok


func _card_facts() -> String:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if c == null or not bool(c.call(&"is_open")):
		return ""
	var spec: Dictionary = c.get(&"_spec")
	var out: Array = [String(spec.get("body", ""))]
	for f: Dictionary in (spec.get("facts", []) as Array):
		out.append("%s: %s" % [String(f.get("k", "")), String(f.get("v", ""))])
	return " | ".join(out)


## A night at the Sunken Flagon: by its door under the rest's words, E, the card's night (minutes slept).
func _rest() -> int:
	await _esc()
	if not await LJ.stand_for_rest(self, v):      # under the rest's words: no words, no act (QA audit 1 item 3)
		return 0
	if dp().is_card_open():
		await _esc()
	await _key(&"interact")
	# Lane N time: the Flagon asks first. By day the common room's "until dusk" comes first; only the night is
	# measured (CR6: no quiet night while wanted, the card's "sleep" is shut with the innkeeper's reason).
	await LJ.wait_to_night(self, v)
	var t0 := tick()
	var rq := ValleyRest.of(v)
	var sleep_on := rq.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == "sleep" and bool(c.get("enabled", true)))
	if rq.card_open() and sleep_on:          # a player cannot press a shut button
		rq._card.choice_selected.emit("sleep")
	await _frames(3)
	if rq.card_open():
		rq._card.choice_selected.emit("leave")
		await _frames(2)
	return tick() - t0


## A manned stall (its keeper behind it on two looks a moment apart), scored by `want`. {i, front, keeper, obs}.
func _manned_stall(want: Callable, timeout_s := 180.0) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var seen := {}
	while float(Time.get_ticks_msec() - t0) / 1000.0 < timeout_s:
		var obs: Array = dp().observers()
		var y := v.player_actor.global_position.y
		var places: Object = v.ai_director.residents.get(&"places")
		var n := int(places.call(&"anchor_count", "market", "stall_front"))
		var best := {}
		for i in n:
			var front := dp().stall_front_at(i, y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0 or int(v.session.deeds.store.persons[keeper].wealth) < 4 * 65536:
				continue
			var row := {"i": i, "front": front, "keeper": keeper, "obs": obs}
			var sc: float = want.call(row)
			if sc >= 0.0 and (best.is_empty() or sc > float(best.score)):
				row["score"] = sc
				best = row
		if not best.is_empty():
			if int(seen.get("i", -1)) == int(best.i) and int(seen.get("keeper", 0)) == int(best.keeper):
				return best
			seen = best
		await _frames(30)
	return {}


static func _near(st: Dictionary, r: float) -> int:
	var n := 0
	for o: Dictionary in st.obs:
		if int(o.id) != int(st.keeper) and Vector2(o.pos.x - st.front.x, o.pos.z - st.front.z).length() <= r:
			n += 1
	return n


## Walk to the stall, face its keeper, E, press the card's "steal". With `quiet` the player first looks about and
## does not reach for the till while anyone but the keeper would see it (the test asks CrimeWitness, the game's own
## sight-line rule, the question the player answers by looking). The deed record, {"skipped": true} or {}.
func _steal_at(st: Dictionary, quiet := false) -> Dictionary:
	var kp: Vector3 = st.front
	for o: Dictionary in st.obs:
		if int(o.id) == int(st.keeper):
			kp = o.pos
	await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
	LJ.face(v, kp)
	await _frames(1)
	if quiet:
		var dl: ValleyDeeds = v.session.deeds
		var eyes := CrimeWitness.witnesses(dl.store, dl.person_of(slot), int(st.keeper), v.player_actor.global_position, dp().observers(), dp()._los)
		if not eyes.is_empty():
			return {"skipped": true}
	var n0: int = v.session.deeds.log.size()
	await _key(&"interact")
	await _frames(1)
	if not ("steal" in LJ.card_ids(v)):
		print("  stall card: %s, prompt '%s'" % [str(LJ.card_ids(v)), LJ.prompt(v)])
		await _esc()
		return {}
	if quiet:                               # a last look over the shoulder: the square moves while the card opens
		var dl2: ValleyDeeds = v.session.deeds
		if not CrimeWitness.witnesses(dl2.store, dl2.person_of(slot), int(st.keeper), v.player_actor.global_position, dp().observers(), dp()._los).is_empty():
			await _esc()
			return {"skipped": true}
	await _press_card("steal")
	return v.session.deeds.log[-1] if v.session.deeds.log.size() > n0 else {}


func _charges() -> String:
	return str(law().open_charges(slot).map(func(c: Dictionary) -> String: return "%s/%s(%d)" % [String(c.kind), String(c.get("subtype", "")), int(c.bounty)]))


func _kinds() -> Array:
	return law().open_charges(slot).map(func(c: Dictionary) -> String: return String(c.kind))


## The record as each reader sees it: ValleyLaw, ValleySurfaces.player_state, the TrialSim the Crime screen reads.
func _readers() -> Dictionary:
	var ps: Dictionary = v.session.surfaces.player_state(slot)
	var ts: Dictionary = v.session.hub_cc.trials.get_slot_status(slot)
	# Before the repair there is no ValleyLaw.record: the law's own reading was its TrialSim and the warrant.
	var r: Dictionary = law().call(&"record", slot) if law().has_method(&"record") else {"wanted": bool(ts.wanted) or not v.session.deeds.arrest_goal(slot).is_empty(),
		"bounty": int(ts.bounty_cp), "warrant": not v.session.deeds.arrest_goal(slot).is_empty()}
	return {"law_wanted": bool(r.wanted), "law_bounty": int(r.bounty), "warrant": bool(r.warrant),
		"ps_wanted": bool(ps.get("wanted", false)), "ps_bounty": int(ps.get("bounty", 0)),
		"trial_bounty": int(ts.get("bounty_cp", 0))}


func _agree(rd: Dictionary) -> bool:
	return bool(rd.law_wanted) == bool(rd.ps_wanted) and int(rd.law_bounty) == int(rd.ps_bounty) and int(rd.law_bounty) == int(rd.trial_bounty)


## U (open_crime), as QA's open_panel: the Crime screen's own reading of the record. {open, bounty, wanted}.
func _crime_screen() -> Dictionary:
	await _esc()
	await _key(&"open_crime")
	await _frames(4)
	var host: PlayerScreensHost = null
	for n: Node in v.find_children("*", "", true, false):
		if n is PlayerScreensHost:
			host = n as PlayerScreensHost
			break
	var out := {"open": false, "bounty": -1, "wanted": true}
	if host != null and host.crime_screen != null:
		var scr: CrimeStatusScreen = host.crime_screen
		out = {"open": scr.is_visible_in_tree(), "bounty": scr.get_total_bounty_cp(), "wanted": scr.is_wanted()}
	await _esc()
	return out


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "fix_crime")
	v = j.get("v")
	if not _gate("CR0", bool(j.get("ok", false)) and law() != null, "New Journey boots the valley with the law in it", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	slot = v.local_slot
	# The realm's laws are drawn for each world (cloud U): under guest-right no innkeeper turns a wanted man out. Set aside
	# here, but for CR6's own look at it.
	var book := RealmLawBook.of(v.session)
	print("  the realm's own laws: %s" % str(book.here().map(func(l: Dictionary) -> String: return String(l.tag))))
	book.pins = {0: ["alms", "tolls"]}
	await _frames(4)
	var slept0 := await _rest()
	print("  a night at the Flagon: %d min, now %02d:%02d" % [slept0, posmod(tick(), 1440) / 60, posmod(tick(), 1440) % 60])

	# ---- CR1: the theft, when nobody but the keeper is looking (QA's: the keeper cried out, no bystander saw) ----
	var rec: Dictionary = {}
	var tried := {}
	var till := 0
	var c1 := purse()
	for _try in 12:
		var st := await _manned_stall(func(r: Dictionary) -> float: return -1.0 if tried.has(int(r.i)) else 10.0 - float(_near(r, 10.0)))
		if st.is_empty():
			tried.clear()
			await _frames(30)
			continue
		tried[int(st.i)] = true
		till = int(v.session.deeds.store.persons[int(st.keeper)].wealth) / 65536
		c1 = purse()
		rec = await _steal_at(st, true)
		if not rec.is_empty() and not rec.has("skipped"):
			break
		rec = {}
	var take := purse() - c1
	var t_min := int(K_DEEDS.get("THEFT_COIN", 4))
	var t_max := int(K_DEEDS.get("THEFT_MAX_COIN", 20))
	var want_take := mini(clampi(till / int(K_DEEDS.get("THEFT_SHARE", 8)), t_min, t_max), till)
	_gate("CR1", not rec.is_empty() and (rec.get("witnesses", []) as Array).is_empty() and bool(rec.get("identified", false)) and int(rec.get("event", 0)) != 0
		and take == want_take and take >= t_min and take <= t_max,
		"a theft by the stall card's button with only the keeper looking; the take is a bounded share of the till",
		"witnesses=%d take=%d (till %d, want %d) charges=%s" % [(rec.get("witnesses", []) as Array).size(), take, till, want_take, _charges()])

	# ---- CR2: the granary set alight, before eyes ----
	# The player looks about before striking the flint: the test asks CrimeWitness (the game's own sight-line rule)
	# who would see the player at the granary now, and waits on the living clock until somebody would (QA's chaos
	# player burnt it at 18:20 with the square about).
	var gpos: Vector3 = ValleyDeeds.GRANARY_POS
	var stand := gpos + Vector3(-4.5, 0.0, 0.0)
	await _esc()
	await LJ.walk_to(self, v, stand, 0.0)
	LJ.face(v, gpos)
	var seen_by := 0
	var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 60000:
		var dl: ValleyDeeds = v.session.deeds
		seen_by = CrimeWitness.witnesses(dl.store, dl.person_of(slot), 0, v.player_actor.global_position, dp().observers(), dp()._los).size()
		if seen_by > 0:
			break
		await _frames(20)
	var n_crimes0: int = (v.session.hub_cc.trials.crimes_by_slot.get(slot, []) as Array).size()
	var b2 := law().bounty(slot)
	await _key(&"interact")
	await _frames(2)
	var ids2 := LJ.card_ids(v)
	await _press_card("burn")
	await _frames(4)
	var burned := bool(v.session.get_structure_state(0).get("granary_burned", false))
	var arson := law().open_charges(slot).filter(func(c: Dictionary) -> bool: return String(c.kind) == "Arson")
	var n_crimes1: int = (v.session.hub_cc.trials.crimes_by_slot.get(slot, []) as Array).size()
	_gate("CR2", "burn" in ids2 and burned and arson.size() == 1 and int(arson[0].ev) != 0 and n_crimes1 == n_crimes0 + 1 and law().bounty(slot) > b2,
		"the granary set alight by the card's button: arson is charged once, from its witnesses, with its own bounty",
		"card %s burned=%s seen_by=%d crimes %d->%d bounty %d->%d charges=%s" % [str(ids2), str(burned), seen_by, n_crimes0, n_crimes1, b2, law().bounty(slot), _charges()])

	# ---- CR3: one record ----
	var rd3 := _readers()
	_gate("CR3", _agree(rd3) and bool(rd3.ps_wanted) and int(rd3.ps_bounty) > 0, "one wanted record: the law, player_state and the Crime screen's TrialSim agree", str(rd3))

	# ---- CR4: the watch comes and names what you did ----
	var t4 := Time.get_ticks_msec()
	var arrested := false
	while float(Time.get_ticks_msec() - t4) / 1000.0 < 240.0:
		await _frames(5)
		if dp().is_card_open() and "arrest:resist" in LJ.card_ids(v):
			arrested = true
			break
	var facts4 := _card_facts()
	print("  arrest card: %s" % facts4)
	_gate("CR4", arrested and facts4.contains("arson") and facts4.contains("theft"), "the watch comes; the arrest card names arson and theft",
		"after %.0f s" % (float(Time.get_ticks_msec() - t4) / 1000.0))
	if not arrested:
		await _end(j, base_orphans)
		return

	# ---- CR5: resisting costs ----
	var b5 := law().bounty(slot)
	var hp5 := hp()
	var c5 := purse()
	await _press_card("arrest:resist")
	await _frames(4)
	var resisted := law().open_charges(slot).filter(func(c: Dictionary) -> bool: return String(c.get("subtype", "")) == String(K_LAW.get("RESIST_SUBKIND", "resist_arrest")))
	var warrant5 := not v.session.deeds.arrest_goal(slot).is_empty()
	_gate("CR5", resisted.size() == 1 and law().bounty(slot) > b5 and hp() < hp5 and warrant5 and _agree(_readers()),
		"Resist costs: a charge of resisting the watch, a higher bounty, the guard's blow; the warrant stands",
		"bounty %d->%d hp %d->%d purse %d->%d warrant=%s charges=%s" % [b5, law().bounty(slot), hp5, hp(), c5, purse(), str(warrant5), _charges()])

	# ---- CR6: no quiet night while wanted ----
	# Where the realm's own laws hold the guest right, nobody is taken from under an inn's roof and he may sleep (cloud U,
	# ValleyLaw.refuses_rest). Which laws stand is drawn by the world, so here that one is laid aside: the usual rule is asked.
	var book6 := RealmLawBook.of(v.session)
	if book6 != null and book6.stands("guest_right"):
		var had_right := law().refuses_rest(slot)
		var rest_of: Array = []
		for l6: Dictionary in book6.here():
			if String(l6["tag"]) != "guest_right":
				rest_of.append(String(l6["tag"]))
		book6.pins = {0: rest_of}
		print("  [SETUP] this realm holds the guest right: laid aside for CR6")
		_gate("CR6", not had_right and law().refuses_rest(slot), "the guest right shelters a wanted man under the inn's roof; without it he is refused")
	var slept6 := await _rest()
	_gate("CR6", slept6 == 0 and not v.session.deeds.arrest_goal(slot).is_empty(), "no quiet night at the Flagon while the watch holds a warrant", "slept %d min" % slept6)
	book.pins = {0: ["alms", "guest_right"]}
	var sheltered := not law().refuses_rest(slot)
	book.pins = {0: ["alms", "tolls"]}
	_gate("CR6b", sheltered and law().refuses_rest(slot), "but where guest-right is the law, his roof is his own")

	# ---- CR7: the assize ----
	await _esc()
	var court: Vector3 = ValleyLawLife.of(v).places(v).court
	await LJ.walk_to(self, v, court, 1.0)
	await _frames(2)
	if dp().is_card_open():
		await _esc()
	var p7 := LJ.prompt(v)
	await _key(&"interact")
	await _frames(2)
	var ids7 := LJ.card_ids(v)
	var c7 := purse()
	var b7 := law().bounty(slot)
	var t7 := tick()
	await _press_card("plead_guilty")
	await _frames(4)
	var line7 := ValleyLawLife.of(v).last_line
	var fine7 := c7 - purse()
	var hist: Array = v.session.hub_cc.trials.trial_history_by_slot.get(slot, [])
	var verdict := String((hist[-1] as Dictionary).get("verdict", "")) if not hist.is_empty() else ""
	# The magistrate (TrialSim, his traits) gives a fine, or the stocks or the cells: either is the crime answered.
	var answered := (verdict == "fined" and fine7 > 0 and fine7 <= ValleyLaw.BOUNTY_CAP_CP + ValleyLaw.GRANARY_MAX_CP) or (verdict == "gaol_sentence" and law().serving(slot)) \
		or (verdict == "stocks_pillory" and not law().serving(slot) and tick() - t7 >= ValleyLaw.STOCKS_H * 60 - 5)
	_gate("CR7", "plead_guilty" in ids7 and line7.begins_with("You confess to") and line7.contains("arson") and line7.contains("theft") and answered,
		"the assize: a guilty plea is a confession naming the charges; a bounded fine paid or a sentence begun",
		"prompt '%s' card %s bounty %d: '%s' verdict %s fine %d serving %s" % [p7, str(ids7), b7, line7, verdict, fine7, str(law().serving(slot))])
	await _press_card("leave")                  # play review item 28: the verdict stays on the court's card until put away
	if law().serving(slot):
		await _key(&"interact")                 # the lock-up's card: sit out the sentence on the clock
		await _press_card("wait_out")

	# ---- CR8: the paid fine cleared the warrant, in the one record ----
	await _frames(10)
	var rd8 := _readers()
	_gate("CR8", law().open_charges(slot).is_empty() and not bool(rd8.law_wanted) and int(rd8.law_bounty) == 0 and not bool(rd8.warrant) and _agree(rd8),
		"the verdict answered every charge and closed the warrant, in the one record and in player_state", str(rd8))

	# ---- CR9: the Crime screen ----
	var cs9 := await _crime_screen()
	_gate("CR9", bool(cs9.open) and int(cs9.bounty) == 0 and not bool(cs9.wanted), "the Crime screen (U) shows the same clean record", str(cs9))

	# ---- CR10: a night's sleep; next morning nobody comes ----
	# The cell costs no less than the fine (docs/cloud/x/defeat.md): the court left him with next to nothing. By code: two
	# days' wages, for the bed here and the debt of CR11.
	print("  his purse after the court: %d" % purse())
	v.session.surfaces.credit_coin(slot, 60)
	v.session.purse.reconcile(slot)
	await _frames(2)
	var slept10 := await _rest()
	var pursued := false
	var carded := false
	for _i in 40:
		await _frames(3)
		pursued = pursued or dp().pursuit.is_pursuing()
		carded = carded or (dp().is_card_open() and "arrest:resist" in LJ.card_ids(v))
	# How long the night is depends on the hour the cells let the player go (a burnt granary is days in them now).
	_gate("CR10", slept10 >= 60 and posmod(tick(), 1440) >= 6 * 60 and posmod(tick(), 1440) <= 10 * 60 and v.session.deeds.arrest_goal(slot).is_empty() and not pursued and not carded and not bool(_readers().law_wanted),
		"the next night sleeps, and in the morning no arrest card comes and nobody pursues",
		"slept %d min, now %02d:%02d, warrant=%s pursued=%s card=%s" % [slept10, posmod(tick(), 1440) / 60, posmod(tick(), 1440) % 60,
			str(not v.session.deeds.arrest_goal(slot).is_empty()), str(pursued), str(carded)])

	# ---- CR11: planted faults on the record ----
	var raw: Dictionary = v.session.surfaces._players[slot]
	raw["bounty"] = 999
	raw["wanted"] = true                         # PLANTED: the old second record says "wanted, 999"
	var ps_a: Dictionary = v.session.surfaces.player_state(slot)
	var stray_ignored := not bool(ps_a.get("wanted", true)) and int(ps_a.get("bounty", -1)) == 0
	raw["bounty"] = 0
	raw["wanted"] = false
	# A debt posted on the name, as ValleyRoadTravel.check_defaults posts a loan in default (a fine on the bus at the
	# counting house; QA round 2: "243 cp posted on your name", the Crime screen said "Bounty 0", nobody collected).
	var posted := mini(40, maxi(1, purse() - 1))
	v.session.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "counting_house", "amount": posted, "reason": "loan #1 in default (planted)"})
	v.session.surfaces.flush()
	var rd_b := _readers()
	var cs_b := await _crime_screen()
	# The assize collects it: walk there, E, "Pay what is posted on your name".
	await LJ.walk_to(self, v, court, 1.0)
	await _frames(2)
	await _key(&"interact")
	await _frames(2)
	var ids_c := LJ.card_ids(v)
	var c_c := purse()
	await _press_card("pay_posted")
	await _frames(3)
	var rd_c := _readers()
	_gate("CR11", stray_ignored and int(rd_b.ps_bounty) == posted and bool(rd_b.ps_wanted) and _agree(rd_b) and int(cs_b.bounty) == posted and bool(cs_b.wanted)
		and "pay_posted" in ids_c and c_c - purse() == posted and int(rd_c.ps_bounty) == 0 and not bool(rd_c.ps_wanted) and _agree(rd_c),
		"PLANTED FAULT: a stray second record is not read; a debt posted on the name shows in the one record and on the Crime screen, and the assize collects it",
		"stray=%s posted %d: %s screen %s; assize card %s paid %d: %s" % [str(ps_a.get("bounty", -1)), posted, str(rd_b), str(cs_b), str(ids_c), c_c - purse(), str(rd_c)])
	await _end(j, base_orphans)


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
	_gate("CR12", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("FIX CRIME: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
