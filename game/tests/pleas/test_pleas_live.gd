extends SceneTree
## Cloud MQ, what people ask of him, in the walked valley from New Journey (docs/cloud/mq/GENERATED.md): every kind the density
## director thinks up there, every way out of it, from taking it to the word a week later. Setup by code: which kind is asked
## (the director is told to), the hour, the purse. The rest is the player's: he walks (stepped, LJ.walk_to), presses the
## interact key and a card's buttons.
##   PL1  the notice hangs on the board, and the one who asks stands in the town and can be asked without the board
##   PL2  each way out: the people stand where the journal and the map say, the key names them, the card says the price, the
##        purse moves by exactly that, the quest is settled in his journal and proclaimed in the words of what he did
##   PL3  quick save and load between hearing the one and deciding with the other: what he heard is still heard
##   PL4  the Chronicle has his deed
##   PL5  a week later somebody it concerned waits for him, is told of once, says so by the end he chose, and once only
##   PL6  a word a week later that wants an answer takes one (the surety that is called in)
##   PL7  he walked away from it: it lapses, and nobody is left standing
##   PL8  PLANTED (PleaBook.planted_nobody): the board as it was: a siege on it, nobody to do anything with
##   PL10 a foe of a great story can be hurt (he was spawned as the drill-master's duelist, whom no blow touches out of a bout)
##   PL11 a stray at the feet of whoever waits for him leaves him the key, whether he looks at them or a little past them
##        (planted: it takes it)
##   PL12 the board's notice is of the story the one who asks then tells; no kind opens with the story he met last, and from the second
##        of a kind on whoever asks says once that he will have met it before
##   PL9  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pleas/test_pleas_live.gd [-- kinds=feud,debt]   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")

## kind, variant, the steps [role, way], the end, [what the draw of a surety must bring]
const CASES := [
	["debt", "", [["a", "hear"], ["b", "pay"]], "paid"],
	["debt", "", [["a", "hear"], ["b", "surety"]], "surety"],
	["debt", "", [["a", "hear"], ["b", "surety"]], "surety", "no"],
	["debt", "", [["b", ""], ["a", "seize"]], "seized"],
	["feud", "", [["a", ""], ["b", "back_b"]], "for_b"],
	["feud", "", [["a", ""], ["b", ""], ["a", "peace_a"]], "peace"],
	["feud", "", [["a", "back_a"]], "for_a"],
	["missing_person", "left", [["k", ""], ["x", "home"]], "home_left"],
	["missing_person", "left", [["k", ""], ["x", "word"], ["k", "tell"]], "let_go"],
	["missing_person", "left", [["k", ""], ["x", "word"], ["k", "lie"]], "lied"],
	["missing_person", "hurt", [["k", ""], ["x", "carry"]], "carried"],
	["missing_person", "hurt", [["k", ""], ["x", "bonesetter"]], "healed"],
	["missing_person", "held", [["k", ""], ["x", ""], ["h", "ransom"]], "ransomed"],
	["missing_person", "held", [["k", ""], ["h", "draw"]], "freed"],
	["lost_item", "", [["g", ""], ["h", "buy"], ["g", "give"]], "back"],
	["lost_item", "", [["g", ""], ["h", "lean"], ["g", "sell"]], "sold"],
	["caravan_missing", "stuck", [["g", ""], ["d", "axle"]], "in"],
	["caravan_missing", "stuck", [["g", ""], ["d", "lift"]], "in"],
	["caravan_missing", "stuck", [["g", ""], ["d", "skim"]], "skimmed"],
	["caravan_missing", "robbed", [["g", ""], ["h", "toll"]], "tolled"],
	["caravan_missing", "robbed", [["g", ""], ["d", ""], ["h", "draw"]], "cleared"],
	["ambition_blocked", "", [["a", ""], ["b", "share"]], "shared"],
	["ambition_blocked", "", [["a", ""], ["b", "gap"]], "bought"],
	["ambition_blocked", "", [["a", ""], ["b", "lean"]], "leant"],
]

var _failed := 0
var _checks := 0
var v: LivingValley
var vp: ValleyPleas
var trap: SP.ErrorTrap


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
	trap = SP.ErrorTrap.new()
	OS.add_logger(trap)
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var only: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			only = Array(a.trim_prefix("kinds=").split(","))
	for w: Array in _worlds():
		if w.size() > 2 and not only.is_empty() and not (String(w[2]) in only):
			continue
		if _have(w):
			continue
		var j := await LJ.begin(self, "pleas_%s_%d" % [w[0], w[1]], String(w[0]), int(w[1]))
		if not bool(j.ok):
			_ok("PL0", false, "New Journey", j.error)
			break
		v = j.v
		vp = ValleyLife.of(v).provider("pleas") as ValleyPleas
		await _to_hour(10.0)
		ValleyManor.of(v.session).purse_move(v.local_slot, 1200)
		await _run([w[2]] if w.size() > 2 else only)
		await LJ.finish(self, j)
	_ok("PL9", trap.count == 0, "0 SCRIPT ERROR", trap.lines)
	print("PLEAS LIVE: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


## Nothing is left to ask of this world (test_pleas_chronicle: one of several worlds is enough).
func _have(_w: Array) -> bool:
	return false


## preset, seed, [the kinds asked there]
func _worlds() -> Array:
	return [["old_empire", 11]]


func _day() -> int:
	return int(v.session.chronicle.call(&"get_tick")) / 1440


func _hour() -> float:
	return v.atmosphere_rig.get_hour()


## On to `hour`, today or tomorrow, and `days` more.
func _to_hour(hour: float, days := 0) -> void:
	var now := int(v.session.chronicle.call(&"get_tick"))
	var to := (now / 1440 + days) * 1440 + int(hour * 60.0)
	if to <= now:
		to += 1440
	v.living_clock.advance_minutes(to - now)
	v.atmosphere_rig.set_hour(hour, true)
	v.living_clock.flush_jobs()
	for _i in 3:
		await process_frame
	vp.sync(v)


func _book() -> Dictionary:
	return PleaBook.of(v.session).runs(v.local_slot)


func _purse() -> int:
	return ValleyManor.of(v.session).purse_of(v.local_slot)


func _tolls() -> int:
	return int(RealmCollectors.of(v.session).slot_state(v.local_slot).get("toll_total", 0))


## The director puts one of `kind` (and variant) before the town; the ones drawn on the way to it are taken down again.
func _ask_for(kind: String, variant: String, drawn := "") -> String:
	var bd := v.session.quest_board
	bd.ensure_density()
	var home := AwayTown.home_of(v.session)
	for q: Dictionary in bd.density.beat_engine.get_quests_by_state("active"):
		if not _book().has(String(q["quest_id"])) or String(_book()[String(q["quest_id"])]["state"]) == "open":
			bd.density.resolve_quest_moot(String(q["quest_id"]), "the reeve", "The reeve resolved the trouble on their own.")
	for _i in 40:
		bd.density.director_bypass = true
		var r: Dictionary = bd.density.try_spawn_situation(kind, home)
		bd.density.director_bypass = false
		if not bool(r.get("ok", false)):
			return ""
		var qid := String(r["quest"]["quest_id"])
		vp.sync(v)
		if _book().has(qid) and (variant == "" or String(_book()[qid]["variant"]) == variant):
			var trial: Dictionary = (_book()[qid] as Dictionary).duplicate(true)
			if drawn != "":
				PleaBook.close(trial, "surety", 0, v.session.world_seed)
			if String(trial["after"]) == drawn:
				return qid
		bd.density.resolve_quest_moot(qid, "the reeve", "The reeve resolved the trouble on their own.")
	return ""


## Walks to where `role` of the run stands and presses the key. "" or what went wrong.
func _speak(qid: String, role: String, after := false, tries := 2) -> String:
	var at := Vector3.INF
	var who := String(_book()[qid]["people"][role]["name"])
	for _go_there in 3:                                 # about there, and then, near it, exactly there
		for s: Dictionary in vp.spots(v):
			if String(s["qid"]) == qid and String(s["role"]) == role and bool(s["after"]) == after:
				at = s["pos"]
		if at == Vector3.INF:
			return "%s stands nowhere" % role
		LJ.stand(v, at + Vector3(4.0, 0.0, 0.0))
		for _i in 3:
			await physics_frame
	for off: Vector3 in [Vector3(1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(-1.4, 0, 0), Vector3(0, 0, -1.4)]:
		await LJ.walk_to(self, v, at + off, 0.0)
		LJ.face(v, at)
		for _i in 4:
			await process_frame
		if LJ.prompt(v).contains(who):
			break
	var pr := LJ.prompt(v)
	if not pr.contains(who):
		return "the key says '%s', not %s" % [pr, who]
	await LJ.press(self, v, &"interact")
	await process_frame
	if String(vp._ctx.get("qid", "")) != qid and tries > 0 and await LJ.answer_official(self, v):
		return await _speak(qid, role, after, tries - 1)      # the bridge's man had his question first
	if String(vp._ctx.get("qid", "")) == qid:
		return ""
	var was := String(vp._ctx.get("qid", ""))
	for _i in 12:
		await process_frame
	var talk := ValleyTalk.of(v)
	return "no card of theirs: %s; then %s, now %s; talk open %s with %s; the key says '%s' now; on the screen '%s' (its own %s), down %s; modal %s, fight '%s'" % [str(LJ.card_ids(v)), was, vp._ctx.get("qid", ""),
		talk != null and talk.is_open(), talk.talking_key if talk != null else "", LJ.prompt(v), v.hud.prompt_text(), v.hud.prompt_is_manual(), v.player_actor.is_down(), v._is_any_modal_open(), ValleyKeyGate.fight_on(v)]


## PL12: the open card is of a run he has not opened before, or it is not looked at.
func _opening(qid: String, told: Dictionary, odd: Array) -> void:
	var run: Dictionary = _book()[qid]
	if not bool(vp._ctx.get("again", false)):
		if String(vp.card_spec(v)["body"]).contains(PleaBook.again_line(run)) and PleaBook.again_line(run) != "":
			odd.append([qid, "said twice"])
		return
	var kind := String(run["scene"])
	var had: Array = told.get_or_add(kind, [])
	var notice: Array = v.session.quest_board.notices(v.local_slot).filter(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid)
	if not had.is_empty() and had.back() == run["cause"]:
		odd.append([kind, "the same story again", run["cause"]])
	had.append(run["cause"])
	if notice.is_empty() or not String(notice[0]["offer"]).begins_with(PleaBook.fill(run, String(PleaBook.run_def(run)["notice"]))):
		odd.append([kind, run["cause"], "the board says otherwise", notice])
	var line := PleaBook.again_line(run)
	if (line == "") != (int(run["nth"]) < 2) or not String(vp.card_spec(v)["body"]).ends_with(line):
		odd.append([kind, run["nth"], line, vp.card_spec(v)["body"]])
	print("  %s, his %d.: %s" % [kind, run["nth"], String(vp.card_spec(v)["body"]).replace("\n", " / ")])


## PL11: a stray sits at the feet of whoever waits for him. Two rules keep the key for the one who waits: of two things the one
## he looks straight at has it (ValleyKeyGate, since 29 December), and where he looks a little past both, whoever waits for him
## goes before a stray (ValleyFamily._waited_for). The fault was planted in the second alone while he looked straight at them,
## so the first hid it and the row was red with the game in order: now each rule is played where it decides, with its own fault.
const PAST_DEG := 25.0             # past the middle of his view (InteractPick.LOOK_DEG), within the half turn of _waited_for

func _hound_beside(qid: String) -> void:
	vp.sync(v)
	var sp: Array = vp.spots(v).filter(func(x: Dictionary) -> bool: return String(x["qid"]) == qid)
	if sp.is_empty():
		_ok("PL11", false, "somebody stands there")
		return
	var who := String(sp[0]["who"])
	var fam := ValleyFamily.of(v)
	var sid: String = String(fam.stray_pos.keys()[0])
	var home: Vector3 = fam.stray_pos[sid]
	var at: Vector3 = sp[0]["pos"]
	LJ.stand(v, at + Vector3(1.6, 0.0, 0.0), at)
	var me := v.player_actor.global_position
	fam.stray_pos[sid] = me + Vector3(-0.5, 0.0, 0.5)
	var past := me + (Vector3(at.x, me.y, at.z) - me).rotated(Vector3.UP, -deg_to_rad(PAST_DEG))      # away from the hound
	var told := func(to: Vector3, hound_first: bool, nearer_first: bool) -> String:
		LJ.face(v, to)
		ValleyFamily.planted_hound_first = hound_first
		ValleyKeyGate.planted_nearer = nearer_first
		for _i in 20:
			await process_frame
		ValleyFamily.planted_hound_first = false
		ValleyKeyGate.planted_nearer = false
		return v.hud.prompt_text()
	var hound: Vector3 = fam.stray_pos[sid]
	var at_hound: String = await told.call(hound + (hound - at), false, false)
	var straight: Array = [await told.call(at, false, false), await told.call(at, true, true)]
	var aside: Array = [await told.call(past, false, false), await told.call(past, true, false)]
	fam.stray_pos[sid] = home
	_ok("PL11", not at_hound.contains(who) and at_hound != "" and String(straight[0]).contains(who) and straight[1] == at_hound,
		"he looks at whoever waits: a hound beside him does not take the key (planted: it does); turned to the hound, he has the hound", [straight, at_hound])
	_ok("PL11", String(aside[0]).contains(who) and aside[1] == at_hound, "he looks a little past them: the same (planted: the hound has it)", aside)


func _deeds_since(ev0: int) -> int:
	return (v.session.chronicle.call(&"events_since", ev0, 0.0, false) as Array).filter(func(e: Dictionary) -> bool: return String(e.get("text", "")).contains("DEED")).size()


func _win(fid: String) -> bool:
	var enc: Object = v.combat_encounters
	for _i in 40:
		var st: Dictionary = enc.call(&"get_target_status", fid)
		if st.is_empty() or not bool(st.get("alive", true)):
			return not st.is_empty()
		var t: Dictionary = (enc.get(&"_targets_by_id") as Dictionary)[fid]
		LJ.stand(v, (t["actor"] as Node3D).global_position + Vector3(1.2, 0, 0))
		LJ.face(v, (t["actor"] as Node3D).global_position)
		enc.call(&"_apply_damage_to_target", t, {"raw_damage": 60.0, "attacker_slot": v.local_slot})
		await process_frame
	return false


func _run(only: Array) -> void:
	var ended: Array = []                       # [case, qid]
	var first := true
	var loaded := false
	var told := {}                              # kind -> [the stories, as he met them]
	var odd: Array = []                         # PL12
	for c: Array in CASES:
		if not only.is_empty() and not (String(c[0]) in only):
			continue
		if _hour() < 8.0 or _hour() > 16.0:
			await _to_hour(9.0)
		var tag := "%s%s %s" % [c[0], "/" + String(c[1]) if String(c[1]) != "" else "", c[3]]
		var qid := _ask_for(String(c[0]), String(c[1]), String(c[4]) if c.size() > 4 else ("yes" if String(c[3]) == "surety" else ""))
		if qid == "":
			_ok("PL2", false, tag + ": nobody asks")
			continue
		var run: Dictionary = _book()[qid]
		var asks := String(((PleaBook.run_def(run)["first"]) as Array)[0])
		var bad: Array = []
		if first:
			first = false
			var dp := v.deeds_presenter as ValleyDeedsPresenter
			LJ.stand(v, ValleyDeeds.NOTICE_BOARD_POS + Vector3(0, 0, 1.6), ValleyDeeds.NOTICE_BOARD_POS)
			dp.open_board()
			await process_frame
			var on := LJ.card_ids(v).has("accept:" + qid)
			dp.close_card()
			await process_frame
			var why := await _speak(qid, asks)
			_opening(qid, told, odd)
			var ids := LJ.card_ids(v)
			LJ.press_card(v, "take")
			await process_frame
			_ok("PL1", on and why == "" and ids.has("take") and String(run["state"]) == "asked" and String(v.session.quest_log.get_entry(v.local_slot, qid).get("status", "")) == "active",
				"on the board, and asked in the street without it", [on, why, ids, run["state"]])
			LJ.press_card(v, "close")
			await _hound_beside(qid)
		else:
			var r := v.session.quest_board.accept(v.local_slot, qid)
			if not bool(r.get("ok", false)):
				bad.append("not taken: %s" % str(r))
		vp.sync(v)
		var money := _purse()
		var tolls := _tolls()
		var want := 0
		var ev0 := int(v.session.chronicle.call(&"event_count"))
		var trail: Array = [_purse()]
		for st: Array in c[2]:
			run = _book()[qid]
			var why := await _speak(qid, String(st[0]))
			if why != "":
				bad.append(why)
				break
			_opening(qid, told, odd)
			if String(st[1]) == "":
				LJ.press_card(v, "close")
				await process_frame
				continue
			var before := _purse()
			v.session.deeds.sync()
			v.session.deeds.reconcile_purse(v.local_slot)       # what the hours before took out of a purse's copy is not this button's
			if _purse() != before:
				print("  (the purse was %+d behind before '%s')" % [_purse() - before, st[1]])
				money += _purse() - before
			var w := PleaBook.way(run, String(st[1]))
			var spec := vp.card_spec(v)
			for m: String in ["cost", "pay"]:
				if w.has(m):
					want += int(run["money"][String(w[m])]) * (-1 if m == "cost" else 1)
					if not str((spec["choices"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == String(st[1]))).contains(str(run["money"][String(w[m])])):
						bad.append("the price of %s is not said" % st[1])
			if not LJ.press_card(v, String(st[1])):
				bad.append("no button %s in %s" % [st[1], LJ.card_ids(v)])
				break
			await process_frame
			if w.has("fight"):
				want += int(run["money"]["pay"])
				if not await _win(vp.fight_id()):
					bad.append("the fight did not end")
				for _i in 6:
					await process_frame
			trail.append([st, _purse(), v.session.deeds.log.back().get("kind", "") if not v.session.deeds.log.is_empty() else ""])
			LJ.press_card(v, "close")
			await process_frame
			trail.append(_purse())
			if not loaded and st[1] == "hear":
				loaded = true
				var was := JSON.stringify(PleaBook.of(v.session).to_dict(v.local_slot))
				var s1: Dictionary = v.action_quick_save(true)
				PleaBook.mark(run, "nonsense")
				var s2: Dictionary = v.action_quick_load(true)
				for _i in 10:
					await process_frame
				vp = ValleyLife.of(v).provider("pleas") as ValleyPleas
				vp.sync(v)
				_ok("PL3", bool(s1.get("ok", false)) and bool(s2.get("ok", false)) and JSON.stringify(PleaBook.of(v.session).to_dict(v.local_slot)) == was, "saved and loaded between the one and the other",
					[s1.get("error", ""), s2.get("error", ""), _book()[qid]["marks"]])
		run = _book()[qid]
		var e := v.session.quest_log.get_entry(v.local_slot, qid)
		var said := ""
		for p: Dictionary in v.session.quest_board.proclamations:
			if String(p["quest_id"]) == qid:
				said = String(p["text"])
		if String(run["end"]) != String(c[3]):
			bad.append("ended '%s'" % run["end"])
		if String(e.get("status", "")) != "completed" or String(e.get("outcome_note", "")) != String(run["sum"]):
			bad.append("journal: %s %s" % [e.get("status", ""), e.get("outcome_note", "")])
		money -= _tolls() - tolls                           # he crossed the west bridge on the way: its toll is no price of this matter
		if _purse() - money != want:
			bad.append("the purse moved %d, not %d" % [_purse() - money, want])
		if not said.contains(String(run["sum"])) or String(run["sum"]) == "":
			bad.append("proclaimed: " + said)
		if vp.spots(v).any(func(s: Dictionary) -> bool: return String(s["qid"]) == qid):
			bad.append("somebody still stands there")
		if v.session.quest_board.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid):
			bad.append("the notice still hangs")
		_ok("PL2", bad.is_empty(), tag, [bad, trail] if not bad.is_empty() else [run["sum"], "purse %+d" % want])
		v.living_clock.advance_minutes(60)                 # the Chronicle takes a deed in on its next hour
		_ok("PL4", _deeds_since(ev0) > 0, tag + ": the Chronicle has it", _deeds_since(ev0))
		ended.append([tag, qid])

	_ok("PL12", odd.is_empty() and told.values().any(func(t: Array) -> bool: return t.size() >= 3), "each opens with another story, and knows him from the second on", [odd, told])

	# a week later
	var heard: Array = []
	var answered: Array = []
	var quiet := true
	for _d in 14:
		await _to_hour(10.0, 1)
		var now: Array = vp.spots(v).filter(func(s: Dictionary) -> bool: return bool(s["after"]))
		for s: Dictionary in now:
			var qid := String(s["qid"])
			var run: Dictionary = _book()[qid]
			quiet = quiet and _day() >= int(run["end_day"]) + 7
			var why := await _speak(qid, String(s["role"]), true)
			if why != "":
				heard.append([qid, "FAULT " + why])
				run["state"] = "said"
				continue
			var body := String(vp.card_spec(v)["body"])
			var ids := LJ.card_ids(v)
			var c0 := _purse()
			if not ids.has("close"):                       # it wants an answer: he pays what he owes
				LJ.press_card(v, ids[0])
				await process_frame
				answered.append([run["end"], ids[0], _purse() - c0, String(vp.card_spec(v)["body"]).left(60)])
			LJ.press_card(v, "close")
			await process_frame
			heard.append([qid, String(run["end"]), body, String(run["state"])])
		if ended.all(func(e: Array) -> bool: return heard.any(func(h: Array) -> bool: return h[0] == e[1])):
			break
	for e: Array in ended:
		var h: Array = heard.filter(func(x: Array) -> bool: return x[0] == e[1])
		_ok("PL5", h.size() == 1 and h[0].size() == 4 and String(h[0][2]) != "" and String(h[0][3]) == "said", e[0] + ": a week later, once", h)
	_ok("PL5", quiet, "nobody comes before the week is out")
	if only.is_empty() or "debt" in only:
		_ok("PL6", answered.any(func(a: Array) -> bool: return a[0] == "surety" and a[1] == "honour" and int(a[2]) < -20), "the surety is called in, and he pays", answered)

	# PL7
	await _to_hour(9.0)
	var qid7 := _ask_for("feud", "")
	v.session.quest_board.accept(v.local_slot, qid7)
	vp.sync(v)
	var stood := vp.spots(v).filter(func(s: Dictionary) -> bool: return String(s["qid"]) == qid7).size()
	for _d in 40:
		if String(_book()[qid7]["state"]) != "asked":
			break
		await _to_hour(9.0, 1)
	var e7 := v.session.quest_log.get_entry(v.local_slot, qid7)
	_ok("PL7", stood == 2 and String(_book()[qid7]["state"]) == "lapsed" and String(e7.get("status", "")) in ["moot", "failed"] and not vp.spots(v).any(func(s: Dictionary) -> bool: return String(s["qid"]) == qid7),
		"left alone it ends without him", [stood, _book()[qid7]["state"], e7.get("status", ""), e7.get("moot_cause", ""), e7.get("outcome_note", "")])

	# PL10: a great story's foe is a foe, not the drill-master's kind of duelist, whom no blow hurts outside a bout
	var vs := ValleyLife.of(v).provider("stories") as ValleyStories
	var sf: Dictionary = vs.start_fight(v, "war", {"cast": {"name": "Rook", "ref": 7}})
	var foe: Dictionary = (v.combat_encounters.get(&"_targets_by_id") as Dictionary).get(String(sf.get("fid", "")), {})
	var hp0 := float(foe.get("hp", 0.0))
	v.combat_encounters.call(&"_apply_damage_to_target", foe, {"raw_damage": 30.0, "attacker_slot": v.local_slot, "guard_break": true})
	_ok("PL10", hp0 > 0.0 and float(foe["hp"]) < hp0, "a blow hurts a story's foe", [hp0, foe.get("hp")])
	# PL12: loaded in the same minute the count of fights begins anew; the next foe is another than the one who still stands there
	var vs2 := ValleyStories.new()
	vs2._fights = vs._fights - 1
	var sf2: Dictionary = vs2.start_fight(v, "war", {"cast": {"name": "Rook", "ref": 7}})
	var by_id: Dictionary = v.combat_encounters.get(&"_targets_by_id")
	_ok("PL12", sf2.get("fid", "") != sf.get("fid", "") and by_id.has(sf2.get("fid", "")) and is_same(by_id.get(sf.get("fid", "")), foe), "a foe of a journey loaded in the same minute has a name of his own", [sf.get("fid", ""), sf2.get("fid", "")])
	v.combat_encounters.call(&"remove_battle_fighter", String(sf2.get("fid", "")))
	vs._fight = {}
	v.combat_encounters.call(&"remove_battle_fighter", String(sf.get("fid", "")))

	# PL8
	PleaBook.planted_nobody = true
	var bd := v.session.quest_board
	bd.density.director_bypass = true
	bd.density.try_spawn_situation("siege", AwayTown.home_of(v.session))
	bd.density.director_bypass = false
	vp.sync(v)
	var planted := bd.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(PleaBook.scene_of(ValleyPleas.quest(v.session, String(n["quest_id"])))) == "siege")
	var nobody := vp.spots(v).is_empty()
	PleaBook.planted_nobody = false
	var now_on := bd.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(PleaBook.scene_of(ValleyPleas.quest(v.session, String(n["quest_id"])))) == "siege")
	_ok("PL8", planted and nobody and not now_on, "PLANTED: a siege on the board and nobody to speak with; today it is not offered", [planted, nobody, now_on])
