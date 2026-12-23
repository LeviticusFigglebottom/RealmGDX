extends SceneTree
## A night paid for at the Flagon counts for the first evening (QA, 2026-12-22): he reached her door, was taken in, and slept.
## New Journey by the wizard's buttons; the night by the keys: E at the door, the card's "Sit until dusk" and "Sleep", F5 and F9.
##   FN1  the first evening, "Rest at the Tavern" at the door: next morning the card shows the market, no word of Marta's welcome;
##        the journal has the evening's three steps as done, none as gone another way
##   FN2  the same after F5 and F9, and after the title and Continue
##   FN3  Marta next day, before and after a load: not as to a new face, and she speaks of the night; the second talk is her own
##   FN4  a night slept elsewhere is no welcome: the step is passed over, not done, and she greets a stranger
##   FN5  planted: the call as it was (the night alone) leaves her welcome undone; the words of a stranger are told apart
##   godot --headless --path game --script res://tests/prod_quest/test_flagon_night_counts.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const EVENING: Array[String] = ["arrival", "welcome", "rest"]

var _passed := 0
var _failed := 0
var la: RealmLauncher
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail)])


func _frames(n := 6) -> void:
	for _i in n:
		await process_frame


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


func _line() -> OrientationLine:
	return LineT.of(v.session)


func _beat() -> Dictionary:
	return v.hud_orchestrator.onboarding_overlay.get_current_beat(0)


## The card at the market's step, with nothing on it of a welcome still to come; the evening's steps done, not passed over.
func _at_the_market() -> Array:
	var b := _beat()
	var st := _line().state(0)
	var words := "%s %s %s" % [b.get("title", ""), b.get("body", ""), b.get("hint_resolved", "")]
	var ok: bool = _line().current_step_id(0) == "errand" and String(b.get("step_id", "")) == "errand" and not words.to_lower().contains("welcome")
	for sid: String in EVENING:
		ok = ok and sid in (st["done"] as Array) and not (sid in (st["set_aside"] as Array)) \
			and String(v.session.quest_log.get_entry(0, LineT.QUEST_PREFIX + sid).get("outcome_note", "")) != String(LineT.data()["pass_outcome"])
	return [ok, _line().current_step_id(0), st["done"], st["set_aside"], b.get("title", "")]


func _marta_says() -> Array[String]:
	var npc: int = v.session.deeds.person_by_key("marta_quillfeather")
	var t := ValleyTalk.of(v)
	t.talk_to(npc)
	await _frames()
	var out: Array[String] = []
	for l: Dictionary in t.last_response.get("lines", []):
		out.append(String(l["text"]))
	t.close()
	await _frames()
	return out


func _press_card(id: String) -> bool:
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 12:
		var b := card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			return true
	return false


func _new_journey(tag: String) -> bool:
	var tmp := OS.get_user_data_dir().path_join("flagon_night_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, tag)
	await _frames(3)
	FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	v = la.active_world as LivingValley
	if v == null or v.session == null:
		return false
	await _frames(30)
	var o := ValleyOrientation.of(v)
	if o.line().offer_pending(0):
		o.choose("begin")
	await _frames(30)
	# A journey opens at 15:00 and Marta lets her rooms from dusk: he comes to the door at seven in the evening.
	if v != null:
		ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))
		await _frames(6)
	return _line().current_step_id(0) == "arrival"


func _run() -> void:
	await _frames(2)
	if not await _new_journey("fn"):
		_ok("FN0", false, "New Journey, the card at the first step")
		quit(1)
		return
	# ---- FN1 by the keys
	var said := ""
	var e := FlagonDoor.of(v).entry()
	for d: float in [2.0, 2.4, 1.6, 2.8]:
		v.world.teleport_player(v.player_actor, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * d + Vector3(0.0, 0.1, 0.0))
		v.player_actor.face_yaw = atan2((e["out_dir"] as Vector3).x, (e["out_dir"] as Vector3).z)
		v.player_actor.rotation.y = v.player_actor.face_yaw
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _frames(20)
		said = v.hud.prompt_text()
		if said.to_lower().contains("rest at the tavern"):
			break
	var coin0 := v.session.surfaces.coin_of(0)
	await _key(KEY_E)
	var asked := v.hud_orchestrator.is_interaction_card_open()
	if _press_card("wait_dusk"):             # a bed is for the night (ValleyRest): he sits in her common room until dusk, then asks again
		await _frames(30)
		await _key(KEY_E)
		asked = asked and v.hud_orchestrator.is_interaction_card_open()
	var pressed := _press_card("sleep")
	await _frames(60)
	var m := _at_the_market()
	_ok("FN1", said.to_lower().contains("rest at the tavern") and asked and pressed and v.session.surfaces.coin_of(0) < coin0 and bool(m[0]),
		"a night taken at the door: in the morning the market, her welcome done", [said, asked, pressed, m])
	# ---- FN2 the load
	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(60)
	var m2 := _at_the_market()
	var path := v.quick_save_path()
	# ---- FN3 her words
	var first := await _marta_says()
	var second := await _marta_says()
	var third := await _marta_says()
	var guest: Array = (LineT.data()["marta_first_words"]["guest"] as Dictionary).values()
	var stranger := func(t: String) -> bool:
		return t.contains("know that face.") or t.contains("know your face well enough") or t.contains("new face") or t.contains("stranger") or t.contains("walked in out of the dusk") or t.contains("Don't know you")
	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(60)
	var again := await _marta_says()
	_ok("FN3", first[0] in guest and not (second[0] in guest) and not bool(stranger.call(second[0])) and again[0].begins_with("There you are again") and not third.is_empty(),
		"she speaks of the night, once, and knows him after a load", [first, second[0], again[0]])
	la.return_to_menu()
	await _frames(6)
	la.load_world_from_save(path)
	await _frames(90)
	v = la.active_world as LivingValley
	var m3 := _at_the_market()
	_ok("FN2", bool(m2[0]) and bool(m3[0]), "the same after F9 and after Continue", [m2, m3])
	la.queue_free()
	await _frames(6)

	# ---- FN4, FN5
	if not await _new_journey("fx"):
		_ok("FN4", false, "a second journey")
	else:
		if not ValleyOrientation.may_sleep(v):
			ValleyOrientation.pass_minutes(v, ValleyOrientation.SLEEP_FROM_HOUR * 60 - ValleyOrientation.visible_minute(v) % 1440)
			await _frames(30)
		var before := int(v.session.surfaces.player_state(0).get("rest_count", 0))
		v.session.surfaces.open_inn(&"far_inn", "Far away", 5)
		v.session.surfaces.submit(0, &"rent_room", {inn_id = &"far_inn", nights = 1})
		v.session.surfaces.submit(0, &"rest", {kind = &"sleep", hours = 8, inn_id = &"far_inn"})
		v.session.surfaces.flush()
		ValleyOrientation.after_rest(v, before)
		await _frames(60)
		var st := _line().state(0)
		var hers := await _marta_says()
		_ok("FN4", int(v.session.surfaces.player_state(0).get("rest_count", 0)) == before + 1 and _line().current_step_id(0) == "errand" and "welcome" in (st["set_aside"] as Array)
			and not ("welcome" in (st["done"] as Array)) and not (hers[0] in guest), "a bed elsewhere is a night, not her welcome",
			[int(v.session.surfaces.player_state(0).get("rest_count", 0)) - before, _line().current_step_id(0), st["done"], st["set_aside"], hers[0]])
		_ok("FN5", not bool(_at_the_market()[0]) and bool(stranger.call(hers[0])), "planted: the night alone does not pass FN1, and a stranger's words are told apart", hers[0])
	la.queue_free()
	await _frames(4)
	print("FLAGON NIGHT COUNTS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)
