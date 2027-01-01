extends SceneTree
## Audit 1 item 7, lane X's share (docs/cloud/x/companions.md, "Earned, not given"). QA PLAY_1's first-timer had
## Vespera (-40), Ser Alden and Bram (free) in 34 minutes by pressing E and the first button, and every companion
## said "Still here. Still watching how you go about things." a minute after joining. From New Journey, by player
## commands (the E key through Input.parse_input_event, Esc, the card's real buttons; walking is LifeJourney's step
## walk, marked "step"):
##   FC1  the first-timer walks to each of the six, presses E, the card's first button and "join": only Maren (the one
##        whose terms are just "ask") joins; on every other card "join" is shut, not first, with the reason
##   FC2  planted faults: (a) Torin's terms wiped in the data: the free-join count goes to 2 and FC1's rule catches
##        it; (b) the Realm Ledger's door (recruit_companion without asking) is refused ask_in_person
##   FC3  no remark before a deed: Talk on Maren's card is shut, and nothing is said
##   FC4  a deed in the world: a lesson at the drill ring, then Bram's "join" is open and first, and he joins
##   FC5  a talk with a choice: Vespera's wrong answer keeps her shut; the right one opens "join"; she joins
##   FC6  a price that matters: Hilda's 300 is shut while the purse is short; paid, she joins (the purse is topped up
##        as a stand-in for days of work, marked below: earning is not this test's subject)
##   FC7  Alden is earned by a good deed (a crag bandit's death recorded) and told so by name; the party cap (4) holds
##   FC8  overnight (sleep at the Flagon): no companion leaves the party or the war band
##   FC9  after a deed (the granary burnt) talk gives each companion's own words: two companions' lines differ
##   FC10 0 orphan nodes after teardown
##
## Run: godot --headless --path game --script res://tests/life/test_fix_companions.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SIX := ["comp_alden", "comp_bram", "comp_hilda", "comp_maren", "comp_torin", "comp_vespera"]

var checks := 0
var fails := 0
var life: ValleyCompanionLife = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func _party_ids() -> Array:
	var out: Array = []
	for m: Dictionary in life.party(v).get_party(v.local_slot):
		out.append(String(m["companion_id"]))
	out.sort()
	return out


func _band_ids() -> Array:
	var out: Array = []
	for m: Dictionary in ValleyWarBand.of(v).band().members(v.local_slot):
		if String(m.get("source", "")) == "companion":
			out.append(String(m["id"]))
	out.sort()
	return out


## One press and release of a physical key through the viewport (QA's qa_play_lib.gd `key`, claude/cloud-qa-play1).
func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _card_open() -> bool:
	return not LJ.card_ids(v).is_empty()


## The card's choices: [{id, enabled, hint}] in order, read off its real buttons.
func _buttons() -> Array:
	var out: Array = []
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return out
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and b.has_meta(&"choice_id"):
			out.append({"id": String(b.get_meta(&"choice_id", "")), "enabled": not b.disabled, "text": b.text, "hint": b.tooltip_text})
	return out


func _button(id: String) -> Dictionary:
	for b: Dictionary in _buttons():
		if String(b["id"]) == id:
			return b
	return {}


func _close() -> void:
	for _i in 4:
		if not _card_open() and not v._is_any_modal_open():
			return
		await _key(KEY_ESCAPE)
		await _frames(2)
	if _card_open():
		LJ.press_card(v, "leave")
		await _frames(2)


## A card button pressed as a click sends it; false when it is shut or absent.
func _press(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(4)
	return ok


## Where he and `cid` stand, whom he has met and all E could take there: for the failing row's sake.
func _where_he_is(cid: String) -> String:
	var me := v.player_actor.global_position
	var a := life.candidate_body(cid)
	var ids: Array = []
	for t: Dictionary in v.interact_candidates():
		ids.append("%s %.1f/%.1f" % [str(t.get("id", "?")), me.distance_to(t.get("pos", me)), float(t.get("reach", 0.0))])
	return "met %s; he %s, %s %s; E could take: %s" % [ValleyFirstHour.of(v).met, me.snappedf(0.1), cid,
		"nobody" if a == null else str(a.global_position.snappedf(0.1)), ", ".join(ids)]


## Walks (step) up to whoever waits as `cid` (or follows as `cid`) and presses E; true when E opened `want_id`'s card.
func _go_and_e(cid: String, want_prefix: String) -> bool:
	for _try in 4:
		var a: EncounterActor = life.candidate_body(cid) if want_prefix == "comp:ask:" else life._body_actor(v, v.local_slot, cid)
		if a == null:
			print("  (%s has no body in the valley)" % cid)
			return false
		await LJ.walk_to(self, v, a.global_position, 1.2)          # step
		var began := Time.get_ticks_msec()             # he stops before them: in the first hour words come a moment later
		await _frames(2)
		while String(v.interact_target().get("id", "")) != want_prefix + cid and Time.get_ticks_msec() - began < 1500:
			await process_frame
		if String(v.interact_target().get("id", "")) == want_prefix + cid:
			break
	if String(v.interact_target().get("id", "")) != want_prefix + cid:
		print("  (E would use %s near %s)" % [str(v.interact_target().get("id", "nothing")), cid])
		print("  (%s)" % _where_he_is(cid))
		return false
	await _key(KEY_E)
	await _frames(4)
	return _card_open()


func _spoken_since(n: int, kinds: Array) -> Array:
	var out: Array = []
	for e: Dictionary in life.spoken.slice(n):
		if String(e["kind"]) in kinds:
			out.append(e)
	return out


## QA's first-timer on one waiting companion: E, the first button, then "join" if the card still offers it.
## {joined, first, join_enabled, join_hint, prompt}
func _first_timer(cid: String) -> Dictionary:
	var before := _party_ids()
	var out := {"joined": false, "first": "", "join_enabled": false, "join_hint": "", "prompt": ""}
	var a := life.candidate_body(cid)
	if a == null:
		out["first"] = "(nobody waiting)"
		return out
	await LJ.walk_to(self, v, a.global_position, 1.2)
	out["prompt"] = LJ.prompt(v)
	if not await _go_and_e(cid, "comp:ask:"):
		return out
	var bs := _buttons()
	out["first"] = String(bs[0]["id"]) if not bs.is_empty() else ""
	out["join_enabled"] = bool(_button("join").get("enabled", false))
	out["join_hint"] = String(_button("join").get("hint", ""))
	await _press(out["first"])
	if _card_open() and not _button("join").is_empty():
		await _press("join")
	await _close()
	out["joined"] = _party_ids().size() > before.size() and cid in _party_ids()
	return out


func _run() -> void:
	var base_orphans := _orphans()
	# E at the start takes Marta's round, and since V198 only the first companion met then has a key until she has welcomed
	# him (three of six here had none). Who may be met when is test_z_one_on_the_way's; their terms are judged here.
	ValleyFirstHour.planted_no_pacing = true
	var j: Dictionary = await LJ.begin(self, "fix_companions")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("FC0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base_orphans)
		return
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	var slot := v.local_slot
	var cp := life.party(v)
	var waiting := 0
	for cid: String in SIX:
		if life.candidate_body(cid) != null:
			waiting += 1
	_gate("FC0", waiting == 6 and cp.get_party(slot).is_empty(), "New Journey: six companions wait in town, the party is empty",
		"purse=%d minute=%d" % [_purse(), FlagonDoor.valley_minute_of_day(v)])

	# FC1: the first-timer, E and the first button, at each of the six.
	var free: Array = []
	var bad: Array = []
	var p0 := _purse()
	for cid: String in SIX:
		var r := await _first_timer(cid)
		print("  first-timer at %s: prompt '%s' first '%s' join %s (%s) -> %s" % [cid, r.prompt, r.first, "open" if r.join_enabled else "shut", r.join_hint, "JOINED" if r.joined else "no"])
		if bool(r.joined):
			free.append(cid)
		elif r.first == "join" or bool(r.join_enabled) or String(r.join_hint) == "":
			bad.append(cid)
	_gate("FC1", free == ["comp_maren"] and bad.is_empty() and _purse() == p0,
		"the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason",
		"joined=%s bad=%s purse %d->%d" % [str(free), str(bad), p0, _purse()])

	# FC2 (planted faults).
	var saved_terms: Dictionary = (life.doc["candidates"]["comp_torin"] as Dictionary)["terms"]
	(life.doc["candidates"]["comp_torin"] as Dictionary)["terms"] = {}
	var rt := await _first_timer("comp_torin")
	var caught := bool(rt.joined)                                  # FC1's rule: a second free follower
	if bool(rt.joined):
		v.session.submit_sim_command(slot, &"dismiss_companion", {"companion_id": "comp_torin"})
		await _frames(30)
	(life.doc["candidates"]["comp_torin"] as Dictionary)["terms"] = saved_terms
	var n_before := _party_ids().size()
	var lr: Dictionary = v.session.submit_sim_command(slot, &"recruit_companion", {"companion_id": "comp_alden"})
	_gate("FC2", caught and not bool(lr.get("ok", true)) and String(lr.get("error", "")) == "ask_in_person" and _party_ids().size() == n_before,
		"planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused",
		"torin_free_join=%s ledger=%s" % [str(rt.joined), String(lr.get("error", "ok"))])
	await _frames(30)

	# FC3: no remark before a deed.
	var n3 := life.spoken.size()
	var card3 := await _go_and_e("comp_maren", "comp:card:")
	if _button("talk").is_empty():          # what cannot be done yet lies behind "Something else" (TalkMenu.card)
		await _press("card:more")
	var talk3 := _button("talk")
	var pressed3 := await _press("talk")
	await _close()
	_gate("FC3", card3 and not talk3.is_empty() and not bool(talk3["enabled"]) and not pressed3 and _spoken_since(n3, ["talk"]).is_empty()
		and not String(talk3.get("hint", "")).is_empty(),
		"before any deed, Talk on a companion's card is shut with a reason and nothing is said",
		"hint: %s; card %s, talk %s, pressed %s, said %s" % [String(talk3.get("hint", "")), card3, talk3, pressed3, _spoken_since(n3, ["talk"])])

	# FC4: Bram after a lesson at the drill ring.
	var sk := ValleyLife.of(v).provider("skills")
	var tp: Vector3 = sk.call(&"trainer_pos", v) if sk != null else Vector3.INF
	var lesson_ok := false
	if tp.is_finite():
		await LJ.walk_to(self, v, tp, 1.4)
		await _key(KEY_E)
		await _frames(4)
		for b: Dictionary in _buttons():
			if String(b["id"]).begins_with("lesson_") and bool(b["enabled"]):
				lesson_ok = await _press(String(b["id"]))
				break
		await _close()
	var e4 := await _go_and_e("comp_bram", "comp:ask:")
	var first4 := String(_buttons()[0]["id"]) if e4 and not _buttons().is_empty() else ""
	await _press("join")
	await _close()
	_gate("FC4", lesson_ok and ValleySkillLessons.of(v.session).taken(slot) >= 1 and first4 == "join" and "comp_bram" in _party_ids(),
		"a lesson at the drill ring earns Bram: his join is open and first, and he joins", "first=%s party=%s" % [first4, str(_party_ids())])

	# FC5: Vespera's question.
	await _go_and_e("comp_vespera", "comp:ask:")
	var hear_first := not _buttons().is_empty() and String(_buttons()[0]["id"]) == "hear"
	await _press("hear")
	var wrong := await _press("answer:return")
	var shut_after_wrong := not bool(_button("join").get("enabled", true))
	await _press("hear")
	var right := await _press("answer:share")
	var open_after_right := bool(_button("join").get("enabled", false)) and String(_buttons()[0]["id"]) == "join"
	var p5 := _purse()
	await _press("join")
	await _close()
	_gate("FC5", hear_first and wrong and shut_after_wrong and right and open_after_right and "comp_vespera" in _party_ids() and _purse() == p5,
		"Vespera's talk: the wrong answer keeps her shut, the right one opens join; she joins",
		"hear_first=%s shut_after_wrong=%s open_after_right=%s" % [hear_first, shut_after_wrong, open_after_right])

	# FC6: Hilda's price.
	await _go_and_e("comp_hilda", "comp:ask:")
	var j6 := _button("join")
	var shut6 := not j6.is_empty() and not bool(j6["enabled"]) and String(j6.get("hint", "")).contains("300")
	await _close()
	# STAND-IN (not reach): the coppers a few days of work would bring; the join below is the player's own press.
	v.session.surfaces.credit_coin(slot, 320 - _purse())
	if v.session.purse != null:
		v.session.purse.reconcile(slot)
	var p6 := _purse()
	await _go_and_e("comp_hilda", "comp:ask:")
	var first6 := String(_buttons()[0]["id"]) if not _buttons().is_empty() else ""
	await _press("join")
	await _close()
	_gate("FC6", shut6 and first6 == "join" and "comp_hilda" in _party_ids() and p6 - _purse() == 300,
		"Hilda's 300: shut while the purse is short; paid by her join button, she joins", "hint='%s' paid=%d" % [String(j6.get("hint", "")), p6 - _purse()])

	# FC7: Alden earned by a good deed (the deed's record: killing a crag bandit by keys is QA fighter's reach).
	var n7 := life.spoken.size()
	var dr: Dictionary = v.session.deeds.bandit_slain(slot, "bandit_skirmisher", v.player_actor.global_position, [])
	await _frames(4)
	var told := _spoken_since(n7, ["earned"])
	await _go_and_e("comp_alden", "comp:ask:")
	var j7 := _button("join")
	await _press("join")
	await _close()
	_gate("FC7", bool(dr.get("ok", false)) and cp.has_method(&"terms_earned") and String(cp.call(&"terms_earned", slot, "comp_alden")) != "" and not told.is_empty()
		and String(told[0]["line"]).contains("Alden") and life.has_method(&"terms_status") and bool((life.call(&"terms_status", v, "comp_alden") as Dictionary)["ok"])
		and not bool(j7.get("enabled", true)) and String(j7.get("hint", "")).contains("4") and _party_ids().size() == 4,
		"a good deed earns Alden and he is named; the party cap of 4 keeps him waiting",
		"told=%s hint=%s" % [String(told[0]["line"]) if not told.is_empty() else "-", String(j7.get("hint", ""))])

	# FC8: overnight.
	var party8 := _party_ids()
	var band8 := _band_ids()
	var n8 := life.spoken.size()
	var t8: int = life._tick(v)
	var words8 := await LJ.stand_for_rest(self, v)      # under the rest's words: no words, no act (QA audit 1 item 3)
	var stood8 := ""
	if words8:
		await _key(KEY_E)
		stood8 = "words after the press '%s', the inn's card open: %s" % [v.hud.prompt_text(), ValleyRest.of(v).card_open()]
		await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first
	await _frames(30)
	await _close()
	await _frames(60)
	var slept: int = life._tick(v) - t8
	_gate("FC8", slept >= 300 and _party_ids() == party8 and _band_ids() == band8 and _spoken_since(n8, ["walked_out", "dismissed", "fallen"]).is_empty(),
		"a night at the Flagon: nobody leaves the party or the war band", "the words came: %s, %s, slept %d min, party %s, band %s" % [str(words8), stood8, slept, str(_party_ids()), str(_band_ids())])

	# FC9: a deed, then each companion's own words.
	await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS, 2.0)
	await _key(KEY_E)
	await _frames(4)
	var burnt := await _press("burn")
	v.session.surfaces.credit_coin(v.local_slot, 5000)      # stand-in, as in FC6: the fine for it, or he sits in the cell and they wait outside
	await _frames(10)
	for _k in 3:
		if _card_open():
			LJ.press_card(v, "leave")
			LJ.press_card(v, "arrest:pay")
			LJ.press_card(v, "arrest:jail")
			await _frames(4)
	await _close()
	var lines: Dictionary = {}
	for cid: String in _party_ids():
		if lines.size() >= 2:
			break
		var n9 := life.spoken.size()
		var there := await _go_and_e(cid, "comp:card:")
		for _k in 4:                          # the watch has come about the fire: that is answered first, then he goes on to them
			if not Array(LJ.card_ids(v)).any(func(x: String) -> bool: return x.begins_with("arrest:")):
				break
			if not LJ.press_card(v, "arrest:pay"):
				LJ.press_card(v, "arrest:jail")
			await _frames(60)
			ValleyPassage.finish(v)            # (a sentence's hours go by behind a card of their own)
			await _close()
			n9 = life.spoken.size()
			there = await _go_and_e(cid, "comp:card:")
		if not there:
			continue
		var talk9 := _button("talk")
		var ids9 := [LJ.card_ids(v), v.interact_target().get("id", ""), v.hud.prompt_text()]
		await _press("talk")
		await _close()
		var said := _spoken_since(n9, ["talk"])
		if said.is_empty():
			print("  (%s said nothing: button %s, on the card %s, spoken %s)" % [cid, str(talk9), str(ids9), str(life.spoken.slice(n9))])
		if not said.is_empty():
			lines[cid] = String(said[0]["line"])
	var ks := lines.keys()
	var differ := ks.size() == 2 and String(lines[ks[0]]) != String(lines[ks[1]])
	var own := true
	for cid: String in lines:
		if not String(lines[cid]).begins_with(String(cp.catalog[cid]["name"])) or String(lines[cid]).contains("Still watching"):
			own = false
	_gate("FC9", burnt and differ and own, "after a deed, talk gives each companion's own words (two differ)", str(lines))

	await _end(j, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	ValleyFirstHour.planted_no_pacing = false
	life = null
	v = null
	await LJ.finish(self, j)
	await _frames(4)
	var d := _orphans() - base_orphans
	_gate("FC10", d <= 0, "0 orphan nodes after the valley is torn down", "delta=%d" % d)
	print("FIX COMPANIONS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
