extends SceneTree
## Lane N, play review of 2026-12-22 03:00 ET, part "words" (docs/cloud/n/reach/review_words.md): items 17, 18 and 28.
## A player from New Journey (the real wizard, LifeJourney.begin) in the walked valley, with real input only: keys
## through Input.parse_input_event (E), the move key held with the camera turned toward where they go, the talk
## panel's and the cards' buttons pressed through their pressed signal. The test only reads state.
##   GOSSIP  (17) "Who should I know here?" (since 31 December nobody is asked after people he has not heard of): the answer
##           names a real person of the town; now that one can be asked after by name, the asking is answered, and the
##           questions stand there again with a way back
##   NIGHT   a night at the Flagon really passes (without it the thefts were tried at dusk, as the stalls shut)
##   THEFT   (18) a theft at a manned stall by the card's button says where the player stands: "Nobody saw you" /
##           "Nobody else saw you, but <keeper> knows your face" / "<Name> saw you" with what the watch does, and
##           each claim is the deed's own record (witnesses, the keeper's memory of it, the hue and cry); twice
##   ASSIZE  (28) the court hears the keeper's word (the theft is on the sheet); after "Plead guilty" the card stays
##           up with the verdict in its notice (the court's own line), and a shout from the stall is not heard at
##           the court (the toast is the court's, not a stale "Thief!"); "Leave the court" puts the card away
##   ERRORS  0 SCRIPT ERROR
## Planted faults each check catches are listed in the note. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_rv_words_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var j: Dictionary = {}
var v: LivingValley = null
var slot := 0
var trap := ErrorTrap.new()
var how := {"keys": 0, "step": 0}
var _recs: Array = []
var _toast_seen := ""
var _toast_log: Array = []            # [ms, toast text] each time the feedback line changes


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


# ------------------------------------------------------------------ eyes

func frames(n: int) -> void:
	for _i in n:
		await process_frame


func phys(n: int) -> void:
	for _i in n:
		await physics_frame


func toast_text() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl") if v.hud != null else null
	return lbl.text if lbl != null else ""


func card_spec() -> Dictionary:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return {}
	return card.get(&"_spec") as Dictionary


func card_title() -> String:
	return String(card_spec().get("title", ""))


func dp() -> ValleyDeedsPresenter:
	return v.call(&"_deeds_presenter") as ValleyDeedsPresenter


func store() -> Object:
	return v.session.deeds.ensure()


func talk() -> ValleyTalk:
	return ValleyTalk.of(v)


func menu_ids() -> Array:
	return (talk().last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("id", "")))


func page_ids() -> Array:
	return (talk().last_response.get("page", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("id", "")))


func _watch_toast() -> void:
	if v == null or not is_instance_valid(v) or v.hud == null:
		return
	var t := toast_text()
	if t != _toast_seen:
		_toast_seen = t
		_toast_log.append([Time.get_ticks_msec(), t.replace("\n", " / ")])


# ------------------------------------------------------------------ hands

func key(kc: Key, hold_frames := 1) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold_frames if pressed else 2)


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		look_at(to)
		await physics_frame
		nframe += 1
		if left < best - 0.3:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 180:
			break
	Input.action_release(&"move_forward")
	await frames(2)
	look_at(to)
	return left


## Walks by keys, sidestepping where stuck; where the keys still cannot get there, LifeJourney's stepping carries the
## body the rest at walking pace (logged as "step").
func go(to: Vector3, stop := 1.0) -> String:
	var left := await walk_keys(to, stop)
	var tries := 0
	while left > stop and tries < 4:
		var base := v.player_actor.global_position
		var dir := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(70.0 if tries % 2 == 0 else -70.0)) * 3.0
		await walk_keys(base + Vector3(dir.x, 0, dir.y), 0.5, 2.0)
		left = await walk_keys(to, stop, 10.0)
		tries += 1
	if left <= stop + 0.05:
		how["keys"] += 1
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	look_at(to)
	await frames(2)
	how["step"] += 1
	print("    STEP: keys stuck %.1f m short of (%.0f, %.0f); LifeJourney stepping carried the rest" % [left, to.x, to.z])
	return "keys+step"


func press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await frames(4)
	return ok


## A click on the talk panel's button for `id` (the button's pressed signal). True when it was there.
func press_talk(id: String) -> bool:
	var pn: DialoguePanel = talk().panel
	if pn == null:
		return false
	for b: Button in pn.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await frames(3)
			return true
	return false


func close_all() -> void:
	for _i in 4:
		if not v._is_any_modal_open() and card_title() == "" and not talk().is_open():
			return
		await key(KEY_ESCAPE)
		await frames(2)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("== lane N review, words: gossip, where a thief stands, the verdict on the court's card ==")
	j = await LJ.begin(self, "n_rv_words")
	v = j.get("v")
	_ok("BOOT", "New Journey through the wizard reaches the walked valley", bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null or not bool(j.get("ok", false)):
		quit(1)
		return
	slot = v.local_slot
	await frames(90)
	if &"planted_hear_all" in dp():
		dp().set(&"planted_hear_all", OS.get_environment("N_PLANT").contains("hear"))
	dp().deed_done.connect(func(rec: Dictionary) -> void: _recs.append(rec))
	process_frame.connect(_watch_toast)
	await _gate_gossip()
	await close_all()
	var slept := await _rest()
	print("  a night at the Flagon: %d min, now %s" % [slept, _clock()])
	_ok("NIGHT", "a night at the Flagon brings the morning, when the stalls are kept", slept >= 6 * 60, "%d min, %s" % [slept, _clock()])
	var recs := await _gate_theft()
	await close_all()
	await _gate_assize(recs)
	await close_all()
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	print("  reached by keys %d times, by stepping %d" % [how["keys"], how["step"]])
	await LJ.finish(self, j)
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


# ------------------------------------------------------------------ GOSSIP (17)

## Walks up to the nearest resident who is out and presses E until the talk opens. The person's key, "" if nobody.
func _open_talk(but: Dictionary = {}) -> String:
	for _try in 8:
		var me := v.player_actor.global_position
		var best: Dictionary = {}
		for c: Dictionary in talk()._candidates():
			if String(c.key) == ValleyMounts.MASTER_KEY or but.has(String(c.key)):
				continue
			if best.is_empty() or (c.pos as Vector3).distance_to(me) < (best.pos as Vector3).distance_to(me):
				best = c
		if best.is_empty():
			await frames(60)
			continue
		var a: ValleyResidents.Agent = talk()._residents().agent(String(best.key))
		await go(a.pos, 1.3)
		look_at(a.pos)
		await phys(2)
		await key(KEY_E)
		await frames(6)
		if talk().is_open():
			return talk().talking_key
		await close_all()
	return ""


func _gate_gossip() -> void:
	var who := ""
	var met := {}
	for _n in 8:                                           # (who sees nobody all day cannot say whom to know: he asks the next)
		who = await _open_talk(met)
		if who == "":
			break
		met[who] = true
		await press_talk(TalkMenu.QUESTIONS)
		if TalkMenu.WHO in page_ids():
			break
		await close_all()
	_ok("GOSSIP", "walking up to a resident and pressing E opens the talk", who != "", "with '%s'" % who)
	if who == "":
		return
	var npc := talk().talking
	var me := int(talk().last_response.get("player", 0))
	_ok("GOSSIP", "the questions offer \"Who should I know here?\", and nobody he has not heard of", TalkMenu.WHO in page_ids() and not page_ids().any(func(id: String) -> bool: return id.begins_with("people:") and talk().menus().knows_of(talk().menu_ctx(), int(id.get_slice(":", 1))).is_empty()), "%s after %d" % [str(page_ids()), met.size()])
	await press_talk(TalkMenu.WHO)
	var texts: Array = (talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", "")))
	print("    %s on whom to know: %s" % [store().display_name(npc), " / ".join(PackedStringArray(texts))])
	# The answer names a real person of the town: someone in Belorgard's people, not the speaker, not the player.
	var named := 0
	for id: int in store().persons.keys():
		if named == 0 and id != npc and id != me and not store().is_player(id) and String(store().first_name(id)).length() >= 3 and " ".join(PackedStringArray(texts)).contains(String(store().first_name(id))):
			named = id
	_ok("GOSSIP", "the answer names a real person of the town (bounded)", texts.size() >= 1 and texts.size() <= 4 and named != 0, "%d lines, names '%s'" % [texts.size(), store().first_name(named) if named != 0 else ""])
	if not page_ids().any(func(id: String) -> bool: return id.begins_with("people:")):
		await press_talk(TalkMenu.QUESTIONS)
	var people_rows := page_ids().filter(func(id: String) -> bool: return id.begins_with("people:"))
	var told := people_rows.filter(func(id: String) -> bool: return " ".join(PackedStringArray(texts)).contains(String(store().first_name(int(id.get_slice(":", 1))))))
	_ok("GOSSIP", "now he can ask after one he was told of just now, and there is a way back", told.size() >= 1 and (TalkMenu.BACK in page_ids() or "farewell" in page_ids()) and page_ids().size() <= TalkMenu.MOST, str(page_ids()))
	if people_rows.is_empty():
		return
	await press_talk(String((told if not told.is_empty() else people_rows)[0]))
	var t2: Array = (talk().last_response.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return int(l.get("who", 0)) == npc and String(l.get("kind", "")) == "topic")
	print("    asked about %s: %s" % [people_rows[0], " / ".join(PackedStringArray(t2.map(func(l: Dictionary) -> String: return String(l.text))))])
	_ok("GOSSIP", "asking about that one answers, and the talk goes on", not t2.is_empty() and page_ids().size() >= 2, str(page_ids()))
	await close_all()
	if not talk().is_open():
		return
	await press_talk("farewell")
	await frames(4)


# ------------------------------------------------------------------ THEFT (18)

func _clock() -> String:
	var m := posmod(int(v.session.chronicle.call(&"get_tick")), 1440)
	return "%02d:%02d" % [m / 60, m % 60]


## A night at the Sunken Flagon: a few steps out from its door, E (the market keeps the day's hours).
func _rest() -> int:
	await close_all()
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var t0 := int(v.session.chronicle.call(&"get_tick"))
	await go(door + od * 2.2, 0.5)               # under the rest's words (3 m): from 5 m E did nothing and no night passed
	for dist: float in [2.0, 1.5, 2.6]:
		look_at(door + od * 10.0)
		await frames(3)
		if v.hud.prompt_text().contains("Rest at the tavern"):
			break
		await LJ.walk_to(self, v, door + od * dist, 0.0)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	await key(KEY_E)
	await LJ.answer_inn(self, v)                 # the Flagon asks first (lane N time): "Take a room for the night"
	await frames(6)
	await close_all()
	return int(v.session.chronicle.call(&"get_tick")) - t0

## A manned stall (its keeper behind it on two looks a moment apart). {i, front, keeper}.
func _manned_stall(timeout_s := 240.0) -> Dictionary:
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
			var keeper: int = ValleyPeople.stall_keeper_near(store(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0 or int(store().persons[keeper].wealth) < 4 * 65536:
				continue
			best = {"i": i, "front": front, "keeper": keeper}
			break
		if not best.is_empty():
			if int(seen.get("i", -1)) == int(best.i) and int(seen.get("keeper", 0)) == int(best.keeper):
				return best
			seen = best
		await frames(30)
	return {}


func _keeper_pos(keeper: int, fallback: Vector3) -> Vector3:
	for o: Dictionary in dp().observers():
		if int(o.id) == keeper:
			return o.pos
	return fallback


## Walk up to the stall by keys, face the keeper, E, the card's "steal". The deed record ({} when none).
var _stall_at := Vector3.INF


func _steal(st: Dictionary, quiet := false) -> Dictionary:
	var kp := _keeper_pos(int(st.keeper), st.front)
	await go(st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.6)
	# Up to the counter until the HUD offers the stall (the keeper within reach of the hand).
	var want := ThemeData.word("prompt.stall", "Trade at the stall")
	for _i in 6:
		kp = _keeper_pos(int(st.keeper), kp)
		look_at(kp)
		await phys(3)
		await frames(1)
		if LJ.prompt(v).contains(want):
			break
		await walk_keys(kp, maxf(1.0, Vector2(kp.x - v.player_actor.global_position.x, kp.z - v.player_actor.global_position.z).length() - 0.6), 1.0)
	print("    at the stall: prompt '%s', keeper %.1f m" % [LJ.prompt(v), Vector2(kp.x - v.player_actor.global_position.x, kp.z - v.player_actor.global_position.z).length()])
	if quiet:
		# The player looks about and waits until nobody but the keeper (busy with another customer) would see the
		# hand go in: the test asks CrimeWitness, the game's own sight rule, the question the player answers by looking.
		var dl: ValleyDeeds = v.session.deeds
		var t0 := Time.get_ticks_msec()
		var eyes: Array = [1]
		while Time.get_ticks_msec() - t0 < 60000:
			eyes = CrimeWitness.witnesses(dl.store, dl.person_of(slot), int(st.keeper), v.player_actor.global_position, dp().observers(), dp()._los)
			if eyes.is_empty() or not LJ.prompt(v).contains(want):
				break
			await frames(20)
		print("    looked about for %.0f s: %d would see" % [float(Time.get_ticks_msec() - t0) / 1000.0, eyes.size()])
	await key(KEY_E)
	await frames(4)
	if not ("steal" in LJ.card_ids(v)):
		print("    stall card: %s, prompt '%s'" % [str(LJ.card_ids(v)), LJ.prompt(v)])
		if "arrest:pay" in LJ.card_ids(v):      # the watch was quicker than his second go: he settles for the first, and comes again
			await press_card("arrest:pay")
			await frames(30)
		await close_all()
		return {}
	var n0 := _recs.size()
	if _stall_at == Vector3.INF:
		_stall_at = kp                  # where the first robbed keeper stood
	await press_card("steal")
	await frames(4)
	return _recs[-1] if _recs.size() > n0 else {}


## What the player was told, checked against the deed's own record.
func _check_stand(n: int, rec: Dictionary) -> void:
	var said := String(dp().get(&"last_stand")) if &"last_stand" in dp() else ""     # (absent on the tree before the fix)
	var tt := toast_text()
	var w: Array = rec.get("witnesses", [])
	var vic := int(rec.get("victim", 0))
	var ev := int(rec.get("event", 0))
	var knows := vic != 0 and ev != 0 and not (store().info_row(vic, ev) as Dictionary).is_empty()
	var hue := String(rec.get("hue_and_cry", ""))
	print("    theft %d: witnesses %d, keeper remembers %s, hue '%s'; toast '%s'" % [n, w.size(), str(knows), hue, tt.replace("\n", " / ")])
	_ok("THEFT", "theft %d: the toast says where the player stands" % n, said != "" and Array(tt.split("\n")).any(func(l: String) -> bool: return l.ends_with(String(dp().get(&"last_notice")))), "said '%s', in short '%s'" % [said, dp().get(&"last_notice")])
	var first := "" if w.is_empty() else String(store().first_name(int(w[0])))
	var rule_ok := (said.begins_with("Nobody") if w.is_empty() else said.begins_with(first + " saw you"))
	_ok("THEFT", "theft %d: the witness rule spoken (\"Nobody saw you\" / \"<Name> saw you\") as the deed recorded it" % n, rule_ok, said)
	var truthful := (said.contains("knows your face") == (w.is_empty() and knows)) and ((said.contains("The cry reaches") or said.contains("is of the watch, and will come")) == (hue != ""))
	_ok("THEFT", "theft %d: what it says of the watch is the record's (the keeper's memory, the hue and cry)" % n, truthful,
		"knows=%s hue='%s'" % [str(knows), hue])


func _gate_theft() -> Array:
	var out: Array = []
	var st := await _manned_stall()
	_ok("THEFT", "a manned stall in the market", not st.is_empty())
	if st.is_empty():
		return out
	for n in 2:
		var rec := await _steal(st, n == 1)
		# While he looks about the keeper may leave her stall (her round, noon): the player finds a kept one again.
		for _again in 2:
			if not rec.is_empty():
				break
			var st2 := await _manned_stall()
			if st2.is_empty():
				break
			st = st2
			rec = await _steal(st, n == 1)
		_ok("THEFT", "theft %d by the stall card's button is a deed" % (n + 1), not rec.is_empty() and String(rec.get("kind", "")) == "Theft")
		if rec.is_empty():
			continue
		out.append(rec)
		await _check_stand(n + 1, rec)
		await close_all()
		await frames(30)
	return out


# ------------------------------------------------------------------ ASSIZE (28)

func _gate_assize(recs: Array) -> void:
	var life := ValleyLawLife.of(v)
	var law := ValleyLaw.of(v.session)
	var stall_keeper := int((recs[0] as Dictionary).get("victim", 0)) if not recs.is_empty() else 0
	var court: Vector3 = life.places(v).court
	# The watch may meet him on the way (the cry reached it): he puts its card away (Esc) and walks on; before the court
	# nobody of the watch comes (ValleyDeedsPresenter's law hold), and the plea is his to make.
	for _try in 6:
		await close_all()
		await go(court, 1.0)
		look_at(court)
		await phys(2)
		if card_title() == "":
			await key(KEY_E)
			await frames(6)
		if card_title() == "The Assize":
			break
		print("    on the way to the court: card '%s'" % card_title())
	var ids := LJ.card_ids(v)
	var charges := law.open_charges(slot).map(func(c: Dictionary) -> String: return String(c.kind))
	_ok("ASSIZE", "at the assize the court hears the keeper's word: the theft is on the sheet and the plea offered",
		card_title() == "The Assize" and "plead_guilty" in ids and charges.has("Theft"), "card '%s' %s charges %s" % [card_title(), str(ids), str(charges)])
	if not ("plead_guilty" in ids):
		return
	var log0 := _toast_log.size()
	var ms0 := Time.get_ticks_msec()
	await press_card("plead_guilty")
	await frames(6)
	for row: Array in _toast_log.slice(maxi(0, log0 - 6)):
		print("    toast at %+d ms: %s" % [int(row[0]) - ms0, String(row[1]).left(200)])
	var spec := card_spec()
	var note: Dictionary = spec.get("notice", {})
	var line := life.last_line
	print("    verdict card '%s': notice '%s: %s'; toast '%s'" % [card_title(), String(note.get("title", "")), String(note.get("text", "")), toast_text().replace("\n", " / ")])
	_ok("ASSIZE", "after the plea the court's card stays up with the verdict in its notice", card_title() == "The Assize" and life.card_kind() == "verdict"
		and String(note.get("text", "")) == line and line.contains("Verdict:"), "notice '%s' line '%s'" % [String(note.get("text", "")), line])
	var t0 := Time.get_ticks_msec()
	var stale := ""
	while Time.get_ticks_msec() - t0 < 3000:
		await frames(5)
		for ln: String in toast_text().split("\n"):
			if ln.to_lower().contains("thief") or ln.to_lower().contains("guard"):
				stale = ln
	_ok("ASSIZE", "for three seconds after the verdict no shout takes the toast", stale == "", stale)
	await press_card("leave")
	await frames(4)
	_ok("ASSIZE", "\"Leave the court\" (or \"Go with the guard\") puts the card away", card_title() == "" or life.card_kind() != "verdict", card_title())
	# A shout at the stall is heard at the stall: the keeper's cry does not reach the player at the court.
	# Taken from where he stood at the theft: by now he may have gone in, or be walking past the court.
	var kp := _stall_at if _stall_at != Vector3.INF else _keeper_pos(stall_keeper, Vector3.INF)
	var shout := {"speaker": stall_keeper, "kind": "crime", "text": "Thief!"}
	# (before the fix every shout was toasted wherever the player stood: heard everywhere)
	var rule := dp().has_method(&"crime_shout_heard")
	# The court may lie within a shout of the stall: the listener is taken further off than one carries, the same way.
	var carries: float = float(v.session.deeds.barks.get(&"hearing")) if v.session.deeds.barks != null else 14.0
	var me := v.player_actor.global_position
	var away := Vector3(me.x - kp.x, 0.0, me.z - kp.z)
	var ear := me if away.length() > carries + 2.0 else kp + (away.normalized() if away.length() > 0.5 else Vector3.RIGHT) * (carries + 6.0)
	var heard_here: bool = kp != Vector3.INF and (not rule or dp().call(&"crime_shout_heard", shout, {stall_keeper: kp}, ear))
	var heard_there: bool = kp != Vector3.INF and (not rule or dp().call(&"crime_shout_heard", shout, {stall_keeper: kp}, kp + Vector3(1.5, 0, 0)))
	_ok("ASSIZE", "a shout from the stall is heard at the stall and not at the court (stale shouts do not bury the verdict)",
		kp != Vector3.INF and heard_there and not heard_here, "keeper %.0f m from the player, asked %.0f m off" % ([kp.distance_to(me), kp.distance_to(ear)] if kp != Vector3.INF else [-1.0, -1.0]))
