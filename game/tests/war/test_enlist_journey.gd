extends SceneTree
## Cloud U enlist (docs/cloud/u/ENLIST.md): war for one who rules nothing, played from New Journey.
##
## Every journey: Title -> New Journey -> a way to begin -> Quick Begin by button clicks (QA's driver); then the player
## walks (LifeJourney's stepping walk), presses keys (Input.parse_input_event) and clicks card buttons.
##   SERVE   "A Land at War": the recruiting serjeant's card, the terms in numbers before the click, a term of 7 days; F5/F9
##           in service; the days at the inn, the roll and the pay; the drum's warning, the call card, the march (F5/F9 on
##           the road), the battle around him fought with the attack key; paid on the drumhead, marks, made file-leader;
##           the next drum with two men beside him who answer the shout.
##   FIELD   the same war: he runs from the line while it fights: struck off as a deserter, the watch has a charge on him,
##           the realm's regard falls; the drum and the pay stop; he goes back into the ranks and serves what he owes.
##   MISS    the first war again: he does not answer the drum: a fine out of his pay and a mark; the next drum's card says
##           what a second time is; he stays away again: struck off.
##   FELL    the first war again: he walks into theirs and does not strike: brought down, carried off; that is no desertion;
##           the card says so, and life goes on at the inn.
##   PEACE   "The Open World" (the default world, no war): the garrison honestly said; the roll and the pay; a drum never
##           beats; a term served to its end: the discharge, the sum on top, the regard.
##   WALK    the default world: walks out at the post, after the card named the price; wanted; F5/F9 as a deserter; pays
##           the fine: struck clean, the watch's charge gone, the coin in the realm's treasury; may sign again.
##   ABSENT  the default world: never answers the roll; warned; struck off without a word at the post.
## U_ENLIST_ONLY=serve|field|miss|fell|peace|walk|absent runs one. U_ENLIST_SEED sets another world seed for serve and field.
##   godot --headless --path game --script res://tests/war/test_enlist_journey.gd
## Setup that is not a player act is printed as [SETUP]. Planted faults: docs/cloud/u/ENLIST.md.

const PlayerWords := preload("res://ui/kit/player_words.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_common.gd")
const STUCK_MAX := 12                      # tries at the inn with no hour gone by before _wait gives up
const WAR_SEED := 12                  # his own realm besieges an enemy town 1.6 km off: three hours on the road, so F5 falls into the march
const WW := preload("res://tests/war/war_worlds.gd")
const CAP_DAYS := 40                 # how long he waits for the drum

var _fails := 0
var _checks := 0
var v: LivingValley = null
var p: QP = null
var _last_held := ""
var _last_why := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> bool:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, label, ("  (" + detail + ")") if detail != "" else ""])
	return cond


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	print("== war for one who rules nothing: enlist, march, be paid, rise, desert, make good ==")
	var only := _only()
	for j: String in ["serve", "field", "miss", "fell", "peace", "walk", "absent"]:
		if only == "" or only == j:
			print("-- %s" % j.to_upper())
			await call("_journey_" + j)
			await _quit_journey()
	print("enlist_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


## One journey alone: the CI rows of their own (test_enlist_<journey>.gd) name it, or U_ENLIST_ONLY; "" plays them all (longer
## than a CI row may take).
func _only() -> String:
	return OS.get_environment("U_ENLIST_ONLY")


## Another realm's card clicked after "A Land at War" (test_enlist_<preset>.gd); "" leaves the way its own.
func _preset() -> String:
	return ""


## The world seed of the war's journeys.
func _war_seed() -> int:
	return WAR_SEED


# ------------------------------------------------------------------ the player's means

func _boot(tag: String, way: String, seed_v: int) -> bool:
	p = QP.new(self, "u_enlist_" + tag)
	var b: Dictionary = await p.boot(way, seed_v, "", _preset() if way == "war" else "")
	v = p.v
	if not bool(b.get("ok", false)) or v == null:
		return false
	v.enable_autosave = false
	await _frames(20)
	await p.survey("arrival")
	return true


func _quit_journey() -> void:
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	p = null
	v = null
	await _frames(6)


func _sv() -> ValleyService:
	return ValleyService.of(v)


func _st() -> Dictionary:
	return _sv().state(v.local_slot)


func _told(kind: String) -> Array:
	return _sv().log_lines.filter(func(l: Dictionary) -> bool: return String(l.kind) == kind)


func _day() -> int:
	return p.tick() / 1440


func _card() -> Control:
	return v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null


func _card_text() -> String:
	var c := _card()
	if c == null or not bool(c.call(&"is_open")):
		return ""
	var out: Array = []
	_texts(c, out)
	return " / ".join(out).replace("coppers", "copper")      # the cards count "1 copper, 15 coppers"; the rows below ask for the numbers


func _texts(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	elif n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text())
	for c: Node in n.get_children():
		_texts(c, out)


## The open card's buttons: [{id, on}].
func _buttons() -> Array:
	var out: Array = []
	var c := _card()
	if c == null or not bool(c.call(&"is_open")):
		return out
	for i in 24:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b != null:
			out.append({"id": String(b.get_meta(&"choice_id", "")), "on": not b.disabled, "b": b})
	return out


## Clicks the first enabled button whose id begins with `id_prefix`.
func _click(id_prefix: String) -> String:
	for r: Dictionary in _buttons():
		if String(r.id).begins_with(id_prefix) and bool(r.on):
			(r.b as Button).pressed.emit()
			await _frames(4)
			return String(r.id)
	return ""


func _close_cards() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await p.press(&"ui_cancel")
		await _frames(2)


## Walks to the serjeant, waits for the words on the HUD, presses the key. True when his card is open.
func _to_post() -> bool:
	await _close_cards()
	var at := _sv().post_pos()
	await p.run_to(at, 1.4)
	LJ.face(v, at)
	for _i in 60:
		await _frames(1)
		if _sv().last_prompt != "":
			break
	await p.press(&"interact")
	await _frames(4)
	return _sv().card_kind() == "post"


## The Flagon by its door: E, then a choice of the inn's card.
func _flagon(choice: String) -> bool:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.run_to(door + od * 2.0)
	LJ.face(v, door + od * 6.0)
	# Whoever stands by him may hold the key (a passer-by, his own file), and a step nearer the words are "Enter": the key is
	# pressed only while they offer the room, else he would walk into the Flagon and the valley would stand still behind him.
	var held := ""
	var hall := FlagonDoor.of(v).own_hall()      # there the bed is asked for at the bar
	if hall and not await LJ.stand_for_rest(self, v):
		return false
	for i in (0 if hall else 240):
		await _frames(1)
		held = v.interact_prompt()
		if held.to_lower().contains("rest at the tavern"):
			break
		if i % 60 == 59:
			await _close_cards()
			LJ.stand(v, door + od * (2.2 + 0.4 * (i / 60)))
			LJ.face(v, door + od * 6.0)
	if not hall and not held.to_lower().contains("rest at the tavern"):
		if held != _last_held:
			_last_held = held
			print("  .. the inn's door has not the key (%s): '%s'" % [p.clock(), held])
		return false
	await p.press(&"interact")
	await _frames(3)
	var rq := ValleyRest.of(v)
	for _i in 6:
		if rq.card_open():
			break
		await _frames(1)
	if not rq.card_open() or not rq.choice_ids().has(choice):
		await _close_cards()
		return false
	rq._card.choice_selected.emit(choice)
	await _frames(4)
	if rq.card_open():
		await _close_cards()
	for _i in 10:
		await _frames(1)
	return true


## Hours at the inn until `pred` holds or `cap_h` hours have gone. A long wait takes the night's bed when it is offered.
func _wait(pred: Callable, cap_h: int, by_the_hour := false) -> int:
	var t0 := p.tick()
	var stuck := 0
	while (p.tick() - t0) / 60 < cap_h:
		if bool(pred.call()):
			break
		var before := p.tick()
		if by_the_hour or not await _flagon("sleep"):
			if by_the_hour or not await _flagon("wait_dusk"):
				await _flagon("wait_hour")
		if v._is_any_modal_open() and not bool(pred.call()):
			await _close_cards()
		if p.tick() == before:                        # no room (a wanted man, a second sleep) or no wait: why, once each
			var rq := ValleyRest.of(v)
			var why := "%s | %s | offered %s" % [str(rq.last_result), rq.last_line, str(rq.choice_ids())]
			if why != _last_why:
				_last_why = why
				print("  .. no time passed at the inn (%s): %s" % [p.clock(), why])
				print("     he stands at %s, held %s, below %s, the door at %s, he reads '%s', open: %s" % [v.player_actor.global_position, v.world.is_held(v.player_actor), v._in_dungeon, FlagonDoor.of(v).entry()["door"], v.hud.prompt_text(), v._is_any_modal_open()])
			await _flagon("wait_hour")
		if p.tick() == before:
			await p.idle(1.0)
		stuck = stuck + 1 if p.tick() / 60 == before / 60 else 0
		if stuck >= STUCK_MAX or not v.is_inside_tree():      # never for ever: say how he stands, and let the row be red
			_ok("WAIT", "time passes when he waits", false, "%s, %d tries: words '%s', a page open %s, a card '%s', at %s, valley in the tree %s, inn %s" % [p.clock(), stuck, v.interact_prompt(),
				str(v._is_any_modal_open()), _card_text().left(200), str(v.player_actor.global_position), str(v.is_inside_tree()), str(ValleyRest.of(v).last_result)])
			break
	return (p.tick() - t0) / 60


func _regard(rid: int) -> int:
	var prog: Object = v.session.get(&"progression")
	return int((prog.get(&"faction_ledger") as FactionLedger).get_faction_rep(v.local_slot, _sv().faction_key(rid)).get("standing", 0))


func _task() -> Dictionary:
	for t: Dictionary in (v.session.quest_log as PlayerQuestLog).tasks(v.local_slot, _day()):
		if String(t["quest_id"]).begins_with(ValleyService.TASK):
			return t
	return {}


## One open record of the service, with a day, no field empty and none unfilled.
func _asks(what: String) -> bool:
	var t := _task()
	return not t.is_empty() and String(t["aim"]).contains(what) and int(t["due"]) >= _day() and int(t["scale"]) == PlayerQuestLog.SCALE_REALM \
		and ["who", "why", "due_what", "if_late", "gain", "loss"].all(func(k: String) -> bool: return String(t[k]) != "" and not String(t[k]).contains("%") and not String(t[k]).contains("task."))


func _wanted() -> bool:
	return bool(v.session.surfaces.player_state(v.local_slot).get("wanted", false))


## At the post: the banner whose hosts are nearest a battle (or the town's own), its terms, a signature. The realm's id.
func _enlist(gate: String, days: int) -> int:
	var open := await _to_post()
	var said := _card_text()
	_ok(gate, "PROMPT: a recruiting serjeant by the training yard, named on the HUD, opens a card", open and _buttons().any(func(r: Dictionary) -> bool: return String(r.id).begins_with("terms:")), "%s | %s" % [_sv().last_prompt, said.left(420)])
	var pick := 0
	var near := INF
	for b: Dictionary in _sv().banners():
		var d := float(b.km) if int(b.enemy_army) != 0 else (100.0 if int(b.lines) != 0 else 1000.0)
		if pick == 0 or d < near:
			pick = int(b.realm)
			near = d
	# What the serjeant himself will pay (a realm under a muster law pays half as much again); without a law 20 or 60.
	var bounty := _sv()._bounty(pick, days, _sv()._mult())
	_ok(gate, "BOUNTY: twenty for seven days, sixty for thirty, and more only by a law of the realm", bounty == (60 if days == 30 else 20) * (3 if RealmLawBook.of(v.session).stands("conscription", pick) else 2) / 2, "%d" % bounty)
	await _click("terms:%d" % pick)
	var t := _card_text()
	_ok(gate, "TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click", t.contains("10 copper a day, and 10 more for a battle stood")
		and t.contains("Sign for %d days: %d copper now" % [days, bounty]) and t.contains("every 3 days") and t.contains("fine of %d" % _fine(pick, 7)) and t.contains("2 copper a day served")
		and (t.contains("At war with") or t.contains("No war now")), t.left(1200))
	var coin0 := p.purse()
	await _click("sign:%d:%d" % [pick, days])
	var st := _st()
	_ok(gate, "SIGNED: on the roll as a footman, the bounty in the one purse", String(st.status) == "serving" and int(st.realm) == pick and p.purse() == coin0 + bounty and int(st.end) == _day() + days,
		"purse %d -> %d, %s, until day %d" % [coin0, p.purse(), String(st.realm_name), int(st.end)])
	await _close_cards()
	return pick


func _save_load() -> bool:
	await p.press(&"quick_save")
	await _frames(4)
	await p.press(&"quick_load")
	await _frames(24)
	return v.session != null


## Waits at the inn, answering the roll when it is due, until the drum's card is up. True when it is.
func _await_drum(gate: String) -> bool:
	var t0 := _day()
	var rolls := 0
	while _day() - t0 < CAP_DAYS and String(_st().status) == "serving":
		if _sv().card_kind() == "call":
			break
		if not (_st().call as Dictionary).is_empty():
			await _wait(func() -> bool: return _sv().card_kind() == "call" or (_st().call as Dictionary).is_empty(), 8, true)
			continue
		if _day() - int(_st().roll) >= 3:
			rolls += 1
			await _to_post()
			if _day() >= int(_st().end):
				await _click("discharge")
				await _close_cards()
				print("  the term ran out before a drum; he signs again")
				await _enlist(gate + " AGAIN", 7)
				continue
			await _click("roll")
			await _close_cards()
		await _wait(func() -> bool: return not (_st().call as Dictionary).is_empty() or _day() - int(_st().roll) >= 3, 26)
	print("  the drum after %d days, %d rolls answered; told: %s" % [_day() - t0, rolls, str(_told("call_warn").slice(-1))])
	return _sv().card_kind() == "call"


func _await_battle() -> bool:
	var vb := ValleyBattle.of(v)
	for _i in 3000:
		await _frames(1)
		if vb.is_active():
			return true
		if (_st().march as Dictionary).is_empty():
			return false
	return false


## The line's work: shout, step up to the nearest of theirs and strike with the attack key, until the field is decided.
func _fight() -> Dictionary:
	var vb := ValleyBattle.of(v)
	await p.press(&"warband_charge")
	var t_end := Time.get_ticks_msec() + 300000
	while vb.is_active() and Time.get_ticks_msec() < t_end:
		if v.player_actor.is_down():
			await _frames(10)
			continue
		var enc: ValleyCombatEncounters = v.combat_encounters
		var foe := Vector3.INF
		var best := INF
		for sid: String in vb.soldiers:
			var f: Dictionary = enc._targets_by_id.get(sid, {})
			if int(vb.soldiers[sid].side) != 1 or f.is_empty() or not bool(f.get("alive", false)):
				continue
			var d := (f["pos"] as Vector3).distance_to(v.player_actor.global_position)
			if d < best:
				best = d
				foe = f["pos"]
		if foe == Vector3.INF:
			await _frames(5)
			continue
		if best > 1.6:
			var dir := (foe - v.player_actor.global_position)
			dir.y = 0.0
			LJ.stand(v, v.player_actor.global_position + dir.normalized() * minf(best - 1.3, 7.0 / 60.0), foe)      # a run, a frame at a time
			await physics_frame
			continue
		LJ.face(v, foe)
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
		Input.action_press(&"attack")
		await _frames(3)
		Input.action_release(&"attack")
		await _frames(18)
	return vb.history.back() if not vb.history.is_empty() else {}


# ------------------------------------------------------------------ the journeys

## The fine of who runs from a term of `days` in the realm's own numbers (70 for seven days; a muster law makes it more).
func _fine(rid: int, days: int) -> int:
	return _sv()._desert_fine(rid, _sv()._bounty(rid, days, _sv()._mult()), _sv()._mult())


func _war_boot(tag: String, gate: String, seed_v: int) -> int:
	var sd := OS.get_environment("U_ENLIST_SEED")
	if not _ok(gate, "New Journey, \"A Land at War\", boots the valley", await _boot(tag, "war", int(sd) if sd != "" else seed_v)):
		return 0
	await _frames(30)
	_ok(gate, "GOAL: the line under the sky names the serjeant and where he stands, not a board that knows of no war (QA V10)", String(v.hud.goal_text()).contains(_sv().serjeant_name()) and String(v.hud.goal_text()).contains("training yard"), String(v.hud.goal_text()))
	# The board and whoever hears the news know of it too (lead, 08:58 ET). Planted fault: ValleyService.META never set -> both.
	var word := _sv().war_word()
	v._deeds_presenter().open_board()
	await _frames(4)
	_ok(gate, "BOARD: the notice board tells of the war near here, by its two names and its distance", word.contains("km") and _card_text().contains(word), word)
	v._deeds_presenter().close_card()
	await _frames(4)
	_ok(gate, "TOLD: whoever is asked what has gone wrong begins with it", String((v.session.deeds.dialogue_reasons(0) as Array)[0].text) == word)
	return await _enlist(gate, 7)


func _journey_serve() -> void:
	var rid := await _war_boot("serve", "SERVE", _war_seed())
	if rid == 0:
		return
	_ok("TASK", "the journal says what is asked of him, for whom, why, by when and what if he does not come", _asks("roll" if (_st().call as Dictionary).is_empty() else "fall"), str(_task()))
	ValleyService.planted_no_day = true
	_sv()._to_tasks(v.local_slot)
	_ok("TASK", "PLANTED, no day: the row above is red", not _asks(""))
	ValleyService.planted_no_day = false
	_sv()._to_tasks(v.local_slot)
	var before := _st().duplicate(true)
	await _save_load()
	_ok("SAVE", "F5/F9 in service: the same term, realm, wages and roll", _st() == before, "%s\n    %s" % [str(before), str(_st())])
	if not _ok("DRUM", "within %d days the drum beats and a card calls him to fall in" % CAP_DAYS, await _await_drum("SERVE"), "status %s day %d" % [String(_st().status), _day()]):
		return
	var warn: Dictionary = _told("call_warn").back()
	_ok("DRUM", "he was warned at least an hour before, with the hour and the place", int((_st().call as Dictionary).due) - int(warn.t) >= 60 and p.tick() >= int((_st().call as Dictionary).due) and String(warn.text).contains(" km off") and String(warn.text).contains(" Be at hand at "), String(warn.text))
	_ok("TASK", "the drum has beaten: its day and hour are in the record", _asks("fall") and int(_task()["due"]) * 1440 + int(_task()["due_hour"]) * 60 <= int((_st().call as Dictionary).due) and int(_task()["due_hour"]) >= 0, str(_task()))
	var t := _card_text()
	_ok("DRUM", "the card names both hosts, what is asked, and what staying away costs", t.contains("Our host") and (t.contains("Theirs") or t.contains("Before")) and t.contains("Leaving it while it fights is desertion") and t.contains("copper from your pay"), t.left(700))
	var regard0 := _regard(int(_st().realm))
	var hour0 := p.tick()
	for r: Dictionary in _buttons():
		if String(r.id) == "call_go":
			(r.b as Button).pressed.emit()
	Input.parse_input_event(LJ.action_event(&"quick_save", true))      # F5 with the first step on the road
	await _frames(1)
	Input.parse_input_event(LJ.action_event(&"quick_save", false))
	await _frames(1)
	var on_road := not (ValleyWarCampaign.of(v).slot_state(v.local_slot)["march"] as Dictionary).is_empty() or ValleyBattle.of(v).is_active()
	_ok("MARCH", "he falls in: the campaign's own march with the realm's host", on_road and not (_st().march as Dictionary).is_empty(), str(_told("called").back()))
	var road := _st().duplicate(true)
	await _frames(40)
	await p.press(&"quick_load")
	await _frames(4)
	_ok("SAVE", "F5/F9 on the road: marching again with the same host, from the same hour", not (_st().march as Dictionary).is_empty() and _st().march == road.march and (_told("called").size() == 1),
		"%s; hour %d -> %d" % [str(_st().march), hour0, p.tick()])
	if not _ok("BATTLE", "the hours pass on the road and the battle opens around him", await _await_battle(), "campaign: %s" % str(ValleyWarCampaign.of(v).log_lines.slice(-3))):
		return
	var owed := int(_st().owed)
	var coin0 := p.purse()
	var falls0 := v._defeat_seq
	var h := await _fight()
	var fell := v._defeat_seq > falls0                  # brought down in it (ValleyDefeat may have taken from his purse)
	_ok("BATTLE", "fought to its end (a sally at the siege lines, or a field the Chronicle takes)", bool(h.get("ok", false)) and (int(h.get("ours", 0)) != 0 or String(h.get("why", "")) == "service_sally"), str(h).left(500))
	for _i in 300:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	var st := _st()
	var note := _card_text()
	print("  after the battle: %s" % note.left(900))
	var tip: Dictionary = h.get("tip", {})
	if tip.is_empty():                                  # a sally: WarTip's own row for the same slice
		tip = WarTip.bound(v.session, _sv()._person(v.local_slot), int(h.n[1]), int(h.lost[1]), int(h.player_kills) + int(h.band_kills), RealmBattle.OUTCOME_NAMES.find(String(h.outcome)), 0.5)
	var counted := clampi(int(tip.get("by_player", 0)) - int(tip.get("excess", 0)), 0, 3)
	_ok("LINE", "a card reckons the day: a battle stood, and marks for it and for what WarTip counted", _sv().card_kind() == "notice" and int(st.battles) == 1
		and int(st.marks) == 2 + (1 if String(h.outcome) == "ours" else 0) + counted, "marks %d battles %d kills %d; tip %s" % [int(st.marks), int(st.battles), int(st.kills), str(tip)])
	_ok("PAY", "the serjeant pays on the drumhead what was owed, into the one purse, or says it is late", (int(st.owed) == 0 and ((p.purse() == coin0 + owed + 10 and note.contains("The serjeant pays on the drumhead: %d copper" % (owed + 10))) or (fell and note.contains("The serjeant pays on the drumhead: ")))) or (bool(st.late) and note.contains("No pay chest")),
		"owed before %d, purse %d -> %d, owed now %d" % [owed, coin0, p.purse(), int(st.owed)])
	if fell:
		_ok("LINE", "carried off it senseless is not leaving it", note.contains("You were carried off it senseless") and String(st.status) == "serving")
	_ok("REGARD", "the realm thinks better of him for it", _regard(int(st.realm)) > regard0, "%d -> %d" % [regard0, _regard(int(st.realm))])
	await _click("go_on")
	var fights := 1
	while int(_st().rank) == 0 and fights < 4 and String(_st().status) == "serving":      # a day that earned too little: the next drum
		if not await _await_drum("SERVE"):
			break
		await _click("call_go")
		if await _await_battle():
			await _fight()
			fights += 1
			await _frames(60)
			print("  after battle %d: %s" % [fights, _card_text().left(500)])
			await _click("go_on")
	st = _st()
	_ok("RISE", "made file-leader for what he did in the line: a higher wage", int(st.rank) >= 1 and _told("after").any(func(l: Dictionary) -> bool: return String(l.text).contains("You are made file-leader: 15 coppers a day")),
		"rank %d after %d battles, %d marks" % [int(st.rank), int(st.battles), int(st.marks)])
	if int(st.rank) < 1:
		return
	await _to_post()
	var tt := _card_text()
	_ok("RISE", "the serjeant's roll has him so", tt.contains("File-leader") and tt.contains("15 copper a day"), tt.left(600))
	_ok("RISE", "the roll names its days by the calendar, not by a count of thousands", tt.contains("until " + PlayerWords.day_words(int(_st().end))) and RegEx.create_from_string("day \\d{3,}").search(tt) == null, tt.left(300))
	await _close_cards()
	if await _await_drum("SERVE"):
		_ok("RISE", "the next drum's card promises two men beside him", _card_text().contains("2 men, yours to shout to"), _card_text().left(500))
		await _click("call_go")
		var men := _sv().men_beside(v.local_slot)
		_ok("RISE", "two men of his file stand beside him, unpaid by his purse, and take his shout", men.size() == 2 and men.all(func(m: Dictionary) -> bool: return int(m.wage_cp) == 0), str(men.map(func(m: Dictionary) -> String: return String(m.name))))
		await p.press(&"warband_hold")
		await _frames(4)
		_ok("RISE", "the shout reaches them", _sv().men_beside(v.local_slot).all(func(m: Dictionary) -> bool: return String(m.order) == "hold"))
		if await _await_battle():
			await _fight()
			await _frames(60)
			_ok("RISE", "after the field his file goes back to the serjeants", _sv().men_beside(v.local_slot).is_empty() and (_st().march as Dictionary).is_empty())
	else:
		print("  no second drum in %d days: the men beside him are not seen in this run" % CAP_DAYS)


func _journey_field() -> void:
	WarStart.planted_any = true          # STAGED: a journey begins in his own realm's war where there is one; this one is of a town that stands aside
	print("[SETUP] the journey begins in a town whose own realm is at peace")
	var rid := await _war_boot("field", "FIELD", WW.field_of_others())
	WarStart.planted_any = false
	if rid == 0:
		return
	_ok("FIELD", "a foreign banner at war in reach takes him, though the town's own realm is at peace", int(_st().realm) != int(_sv()._read().here), String(_st().realm_name))
	if not _ok("FIELD", "the drum", await _await_drum("FIELD")):
		return
	await _click("call_go")
	if not _ok("FIELD", "the battle opens", await _await_battle()):
		return
	await _frames(30)
	var r := int(_st().realm)
	var regard0 := _regard(r)
	var coin0 := p.purse()
	var vb := ValleyBattle.of(v)
	var c: Vector3 = vb.battle.center
	var away := (v.player_actor.global_position - c)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	await p.run_to(c + away * 80.0)
	for _i in 300:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	var st := _st()
	_ok("FIELD", "he ran from the line while it fought: struck off as a deserter, told on a card with the price", String(st.status) == "deserter" and int(st.fine) == _fine(r, 7) and _card_text().contains("The fine is %d copper" % _fine(r, 7)),
		"%s | %s" % [str(vb.history.back()).left(300), _card_text().left(400)])
	_ok("FIELD", "no pay: what was owed is forfeit", int(st.owed) == 0 and p.purse() == coin0)
	_ok("FIELD", "the watch has it on its sheet as desertion and he is wanted", _wanted() and ValleyLaw.of(v.session).charge_words(v.local_slot).contains("desertion"), ValleyLaw.of(v.session).charge_words(v.local_slot))
	_ok("FIELD", "the realm's regard falls", _regard(r) < regard0, "%d -> %d" % [regard0, _regard(r)])
	await _click("go_on")
	var told0 := _told("call_warn").size()
	await _to_post()
	var t := _card_text()
	_ok("AMEND", "at the post: the fine or the days, in numbers; no terms offered to a deserter", t.contains("Pay the deserter's fine (%d copper)" % _fine(r, 7)) and t.contains("Go back into the ranks for") and not _buttons().any(func(x: Dictionary) -> bool: return String(x.id).begins_with("sign") or String(x.id).begins_with("terms")), t.left(500))
	var left := int(st.days_left)
	await _click("serve_on")
	st = _st()
	_ok("AMEND", "he serves on: a footman again for the days he owed, the watch's charge answered", String(st.status) == "serving" and int(st.rank) == 0 and int(st.end) == _day() + left and _sv().charge(v.local_slot).is_empty() and not _wanted(),
		"until day %d, wanted %s, drums %d" % [int(st.end), str(_wanted()), told0])
	await _close_cards()
	if not _ok("STAND", "back in the ranks, the drum beats again", await _await_drum("STAND")):
		return
	coin0 = p.purse()
	await _click("call_go")
	if not _ok("STAND", "the hosts meet", await _await_battle()):
		return
	var h := await _fight()
	await _frames(60)
	st = _st()
	# While he served his days the enemy may have come to the town's walls: then the drum calls to a sally, as in BATTLE above.
	_ok("STAND", "he stands in the line of a true field, or of a sally; the Chronicle's own hosts take a field's losses", bool(h.get("ok", false)) and (int(h.get("ours", 0)) != 0 or String(h.get("why", "")) == "service_sally") and int(st.battles) == 1 and int(st.marks) >= 2, "%s | marks %d" % [str(h).left(500), int(st.marks)])
	_ok("STAND", "and is paid for it, or told the pay is late", _card_text().contains("The serjeant pays on the drumhead: ") and (p.purse() > coin0 or _card_text().contains("You were carried off it senseless")) or bool(st.late), "purse %d -> %d; %s" % [coin0, p.purse(), _card_text().left(400)])
	await _click("go_on")


func _journey_miss() -> void:
	if await _war_boot("miss", "MISS", WAR_SEED) == 0:
		return
	if not _ok("MISS", "the drum", await _await_drum("MISS")):
		return
	var regard0 := _regard(int(_st().realm))
	var owed0 := int(_st().owed)
	await _click("call_stay")
	_ok("MISS", "he stays: a mark against him, told; the realm thinks a little less of him; still on the roll", int(_st().missed) == 1 and int(_st().owed) == owed0 - 20 and String(_st().status) == "serving" and _told("missed").size() == 1
		and _regard(int(_st().realm)) < regard0 and not ValleyBattle.of(v).is_active(), str(_told("missed")))
	if not _ok("MISS", "days later, the next drum", await _await_drum("MISS")):
		return
	_ok("MISS", "its card says a second time is desertion", _card_text().contains("You have missed one already: this is desertion"), _card_text().left(700))
	await _click("call_stay")
	for _i in 120:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	_ok("MISS", "struck off as a deserter, on a card", String(_st().status) == "deserter" and _card_text().contains("Twice the drum beat"), _card_text().left(400))
	await _close_cards()


func _journey_fell() -> void:
	if await _war_boot("fell", "FELL", WAR_SEED) == 0:
		return
	var falls0 := v._defeat_seq
	for go in 4:                                       # the line may break before he is brought down: then the next drum
		if v._defeat_seq == falls0 and _ok("FELL", "the drum, and the battle opens", await _await_drum("FELL") and (await _click("call_go")) != "" and await _await_battle(), "field %d" % (go + 1)):
			await _stand_among_them(falls0)
	_ok("FELL", "brought down in the line and carried off: no desertion, a battle stood, the card says so", v._defeat_seq > falls0 and String(_st().status) == "serving" and int(_st().battles) >= 1
		and _card_text().contains("You were carried off it senseless"), "falls %d, battles %d, %s" % [v._defeat_seq - falls0, int(_st().battles), _card_text().left(400)])
	await _click("go_on")
	var t0 := p.tick()
	await _wait(func() -> bool: return p.tick() - t0 >= 26 * 60, 30)
	_ok("FELL", "and a day goes by at the inn as for any man", p.tick() - t0 >= 26 * 60 and String(_st().status) == "serving", p.clock())


## Walks into their line and stands there, striking nobody, until he is brought down or the field is decided; then the
## card after the battle, left open when he fell.
func _stand_among_them(falls0: int) -> void:
	var vb := ValleyBattle.of(v)
	# SETUP: he comes to it hurt. How strong the others are is the world's to say (nine against three, in one of them), and whether a
	# fall is told rightly must not hang on that.
	v.player_actor.vitals.hp = minf(v.player_actor.vitals.hp, 18.0)
	print("  [SETUP] he goes into the line hurt, hp %d" % int(v.player_actor.vitals.hp))
	var t_end := Time.get_ticks_msec() + 240000
	while vb.is_active() and v._defeat_seq == falls0 and Time.get_ticks_msec() < t_end:
		var c: Vector3 = vb.battle.center + (vb.battle.dir as Vector3) * 5.0
		if v.player_actor.global_position.distance_to(c) > 2.0:
			await p.run_to(c)                          # into their line, and stands there
		await _frames(10)
	for _i in 6000:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	if v._defeat_seq == falls0:
		print("  the field was decided before he fell: %s" % str(vb.history.back()).left(200))
		await _click("go_on")


func _journey_peace() -> void:
	if not _ok("PEACE", "New Journey, \"The Open World\", boots the valley", await _boot("peace", "sandbox", WW.town_where("", "sandbox", WW.long_quiet))):
		return
	var rid := await _enlist("PEACE", 7)
	var regard0 := _regard(rid)
	_ok("PEACE", "the terms said honestly that there is no war and what a garrison is for", _sv()._war_line(_sv().war_of(_sv()._read(), rid)).begins_with("No war now"))
	# Cloud PR (five lives, point 2): "a bed, a wage and a place in the line" is kept: the nights until the roll cost him nothing at the Flagon; late pay, no bed.
	var sf: ValleySurfaces = v.session.surfaces
	var bed := sf.room_rate(&"sunken_flagon", v.local_slot)
	var said := ValleyRegard.room_words(v.session, v.local_slot, "room_card")
	var hers: Dictionary = FlagonRoom.answer({"npc": 1, "menu": []}, FlagonRoom.ASK, [], bed, 0, "07:00", "", ValleyRegard.room_words(v.session, v.local_slot, "room_said"))
	_st()["late"] = true
	var unpaid := sf.room_rate(&"sunken_flagon", v.local_slot)
	_st()["late"] = false
	_ok("BED", "the realm pays his bed while he serves, and the card and Marta say why; planted: while its pay is late he pays for himself", bed == 0 and unpaid > 0 and said.contains("roll of") and String(hers["lines"][0]["text"]).contains("serjeant pays")
		and not String(hers["lines"][0]["text"]).contains("copper") and (hers["menu"] as Array).all(func(r: Dictionary) -> bool: return not String(r["label"]).contains("copper") and not String(r["label"]).contains("{")), "%d, late %d; %s; %s" % [bed, unpaid, said, str(hers["lines"])])
	var purse0 := p.purse()
	await _wait(func() -> bool: return _day() - int(_st().roll) >= 3, 90)
	_ok("BED", "three nights at the inn, and his purse is as it was", p.purse() == purse0, "%d -> %d" % [purse0, p.purse()])
	var due := (_day() - int(_st().start)) * 10
	var coin0 := p.purse()
	await _to_post()
	var t := _card_text()
	_ok("ROLL", "three days on, the serjeant has three days' wage or more waiting", t.contains("Answer the roll and draw your pay (%d copper)" % due), "due %d: %s" % [due, t.left(400)])
	await _click("roll")
	_ok("ROLL", "the pay goes into the one purse, and the next roll is set", p.purse() == coin0 + due and int(_st().roll) == _day() and int(_st().owed) == 0, "purse %d -> %d" % [coin0, p.purse()])
	coin0 = p.purse()
	await _click("roll")
	_ok("ROLL", "a second roll the same day pays nothing", p.purse() == coin0)
	await _click("stands")
	await _frames(20)
	_ok("STANDS", "asked how the war stands, the serjeant says it from below: the realm is at peace, and what a man on the roll has to do", _card_text().contains("is at peace") and _card_text().contains("You serve in this host"), _card_text().left(400))
	await _click("go_on")
	await _close_cards()
	# The end of a reign (setup by hand: the campaign is told that he wore the crown an hour ago; the realm stands and is another's).
	var wc := ValleyWarCampaign.of(v)
	wc.slot_state(v.local_slot)["reign"] = rid
	var fallen := func() -> Array: return wc.log_lines.filter(func(l: Dictionary) -> bool: return String(l.kind) == "fallen")
	wc._last_tick = -1                      # the next look at the Chronicle, which it takes by itself
	await _frames(30)
	_ok("REIGN", "a crown that has passed from him is told on a card, with what is left to him", (fallen.call() as Array).size() == 1
		and _card_text().contains("has passed from you") and _card_text().contains("You keep your life"), _card_text().left(400))
	await _click("go_on")
	await _close_cards()
	wc.slot_state(v.local_slot)["reign"] = rid
	wc._reign_step(v.local_slot)
	_ok("REIGN", "and told once", (fallen.call() as Array).size() == 1 and int(wc.slot_state(v.local_slot).get("reign", -1)) == 0)
	await _wait(func() -> bool: return _day() - int(_st().roll) >= 3, 90)
	await _to_post()
	await _click("roll")
	await _close_cards()
	await _wait(func() -> bool: return _day() >= int(_st().end), 60)
	await _frames(10)
	_ok("DISCHARGE", "at the term's end he is told, once", _told("term_over").size() == 1, str(_told("term_over")))
	coin0 = p.purse()
	await _to_post()
	var owed := int(_st().owed)
	_ok("DISCHARGE", "the card offers the discharge with both sums, and no more to walk out from", _card_text().contains("Take your discharge: %d copper owed and 14 on top" % owed) and not _buttons().any(func(x: Dictionary) -> bool: return String(x.id) == "desert"), _card_text().left(500))
	await _click("discharge")
	_ok("BED", "and from the day he is free he pays for it again", sf.room_rate(&"sunken_flagon", v.local_slot) == unpaid, str(sf.room_rate(&"sunken_flagon", v.local_slot)))
	_ok("DISCHARGE", "discharged with honour: paid, thought well of, on nobody's roll, free to sign again", String(_st().status) == "" and p.purse() == coin0 + owed + 14 and _regard(rid) > regard0
		and _buttons().any(func(x: Dictionary) -> bool: return String(x.id).begins_with("terms:")) and String(((_st().record as Array).back() as Dictionary).how) == "discharged",
		"purse %d -> %d, regard %d -> %d" % [coin0, p.purse(), regard0, _regard(rid)])
	_ok("PEACE", "no drum beat in a land at peace", _told("call_warn").is_empty())
	await _close_cards()


func _journey_walk() -> void:
	if not _ok("WALK", "New Journey, \"The Open World\", boots the valley", await _boot("walk", "sandbox", WW.town_where("", "sandbox", WW.long_quiet))):
		return
	var rid := await _enlist("WALK", 7)
	_ok("TASK", "no drum beats: the roll is asked for, with the last day to answer it", _asks("roll") and int(_task()["due"]) == int(_st().roll) + 6, str(_task()))
	await _wait(func() -> bool: return _day() - int(_st().start) >= 2, 60)
	var regard0 := _regard(rid)
	await _to_post()
	var owed := int(_st().owed)
	await _click("desert")
	var t := _card_text()
	_ok("WALK", "the price is named before the last click: the pay lost, the fine, the watch, the realm's memory", t.contains("the %d copper owed you is forfeit, the fine is %d copper, the watch of the town is told" % [owed, _fine(rid, 7)]) and String(_st().status) == "serving", t.left(500))
	var coin0 := p.purse()
	await _click("desert_yes")
	await _frames(4)
	_sv()._to_tasks(v.local_slot)
	_ok("TASK", "the service is no open task any more, and the journal says how it ended", _task().is_empty() and v.session.quest_log.get_entries(v.local_slot, "failed").any(func(e: Dictionary) -> bool: return String(e["quest_id"]).begins_with(ValleyService.TASK)))
	_ok("WALK", "a deserter: wanted, on the watch's sheet, the realm's regard down, no coin taken yet", String(_st().status) == "deserter" and _wanted() and not _sv().charge(v.local_slot).is_empty() and _regard(rid) < regard0 and p.purse() == coin0,
		"regard %d -> %d, charge %s" % [regard0, _regard(rid), str(_sv().charge(v.local_slot))])
	await _close_cards()
	var g: Dictionary = {}
	for _h in 3:                                        # the watch was told: within the hour a guard takes the warrant
		g = v.session.deeds.arrest_goal(v.local_slot)
		if not g.is_empty():
			break
		await _flagon("wait_hour")
	g = v.session.deeds.arrest_goal(v.local_slot)
	_ok("WATCH", "a guard of the watch is after him", not g.is_empty(), str(g))
	await _close_cards()
	var before := _st().duplicate(true)
	await _save_load()
	_ok("SAVE", "F5/F9 as a deserter: still one, at the same price", _st() == before and _wanted(), "%s\n    %s" % [str(before), str(_st())])
	var need := _sv().fine_due(v.local_slot)
	if p.purse() < need:
		print("  [SETUP] a purse of %d for the fine of %d" % [need + 5, need])
		v.session.surfaces.credit_coin(v.local_slot, need + 5 - p.purse())
		v.session.reconcile_purses()
	coin0 = p.purse()
	var tr0 := float((v.session.chronicle.call(&"get_realm_policy", rid) as Dictionary).get("treasury", 0.0))
	await _to_post()
	await _click("fine")
	var tr1 := float((v.session.chronicle.call(&"get_realm_policy", rid) as Dictionary).get("treasury", 0.0))
	_ok("AMEND", "the fine paid: his name struck clean, the watch's charge and the warrant gone", String(_st().status) == "" and p.purse() == coin0 - need and not _wanted() and v.session.deeds.arrest_goal(v.local_slot).is_empty(),
		"purse %d -> %d, wanted %s" % [coin0, p.purse(), str(_wanted())])
	_ok("AMEND", "the coin is in the realm's treasury (10 copper to its coin)", tr1 - tr0 > float(need) / 10.0 - 0.6, "treasury %.1f -> %.1f" % [tr0, tr1])
	_ok("AMEND", "he may put his hand to the roll again", _buttons().any(func(x: Dictionary) -> bool: return String(x.id).begins_with("terms:")))
	await _close_cards()


func _journey_absent() -> void:
	if not _ok("ABSENT", "New Journey, \"The Open World\", boots the valley", await _boot("absent", "sandbox", WW.town_where("", "sandbox", WW.long_quiet))):
		return
	await _enlist("ABSENT", 30)
	var s0 := _day()
	await _wait(func() -> bool: return not _told("roll_warn").is_empty(), 24 * 6)
	_ok("ABSENT", "past the roll day the serjeant asks after him, once, with the last day", _told("roll_warn").size() == 1 and String(_told("roll_warn")[0].text).contains("by " + PlayerWords.day_words(int(_st().roll) + 6)) and String(_st().status) == "serving",
		"after %d days: %s" % [_day() - s0, str(_told("roll_warn"))])
	await _wait(func() -> bool: return String(_st().status) == "deserter", 24 * 6)
	for _i in 200:
		await _frames(1)
		if _sv().card_kind() == "notice":
			break
	_ok("ABSENT", "unseen too long: struck off as a deserter, on a card", String(_st().status) == "deserter" and _day() - s0 == 7 and _card_text().contains("no answer at the roll"), "after %d days: %s" % [_day() - s0, _card_text().left(300)])
	await _close_cards()
