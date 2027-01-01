extends SceneTree
## A night paid for at the Flagon counts for the first evening (QA, 2026-12-22): he reached her door, was taken in, and slept.
## New Journey by the wizard's buttons; the night by the keys: E at the door, the card's "Sit until dusk" and "Sleep", F5 and F9.
##   FN1  the first evening, "Rest at the Tavern" at the door: next morning the bed is found and closed in the journal, and the aim
##        is to ask Marta what is wrong
##   FN2  the same after F5 and F9, and after the title and Continue
##   FN3  Marta next day, before and after a load: not as to a new face, and she speaks of the night; the second talk is her own
##   FN4  a night slept elsewhere is no welcome: he has not been under her roof, and she greets a stranger
##   FN5  planted: the call as it was (the night alone) does not pass FN1; the words of a stranger are told apart
## FN1 to FN5 are about the door that asked for a bed itself: an older journey still has it. A new one has the hall behind the door:
##   FN6  he greets Marta, asks for the bed at the bar's end and sleeps: in the morning the night counts as it does in FN1
##   FN7  the same after F5 and F9; and Marta, whom he greeted, does not take him for a new face before or after the load
##   godot --headless --path game --script res://tests/prod_quest/test_flagon_night_counts.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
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


## The bed is found and closed, he has seen Marta watch her door, and nobody sends him to look for a bed again.
func _in_the_morning() -> Array:
	var l := _line()
	var bed := v.session.quest_log.get_entry(0, "orient_bed")
	var aim := l.aim(0, 7 * 60)
	return [l.current_step_id(0) == "ask" and l.fact(0, "at_flagon") > 0 and l.fact(0, "watch") > 0 and String(bed.get("status", "")) == "completed"
		and l.entry_id(0) == "orient_wilkin" and aim == WilkinLine.words("aim.ask"), l.current_step_id(0), l.facts(0), bed.get("status", ""), aim]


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
	LJ._read_on(self, la)               # (he reads the cards that only tell him something: they stood over F5 and the next key)
	await _frames(30)
	var o := ValleyOrientation.of(v)
	if o.line().offer_pending(0):
		o.choose("begin")
	await _frames(30)
	# A journey opens at 15:00 and Marta lets her rooms from dusk: he comes to the door at seven in the evening.
	if v != null:
		ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))
		await _frames(6)
	return _line().current_step_id(0) == "flagon"


## The words she has for one she does not know.
func _as_a_stranger(t: String) -> bool:
	return ["know that face.", "know your face well enough", "new face", "stranger", "walked in out of the dusk", "Don't know you", "took you for somebody else"].any(
		func(w: String) -> bool: return t.contains(w))


func _run() -> void:
	await _frames(2)
	FD.as_before()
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
	var m := _in_the_morning()
	_ok("FN1", said.to_lower().contains("rest at the tavern") and asked and pressed and v.session.surfaces.coin_of(0) < coin0 and bool(m[0]),
		"a night taken at the door: in the morning it is Marta who wants something", [said, asked, pressed, m])
	# ---- FN2 the load
	for _i in 300:
		if not ValleyOrientation.is_asking(v):
			break
		await process_frame
	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(60)
	var m2 := _in_the_morning()
	var path := v.quick_save_path()
	_ok("FN2", FileAccess.file_exists(path), "F5 in the morning has written the journey")
	# ---- FN3 her words
	var first := await _marta_says()
	var second := await _marta_says()
	var third := await _marta_says()
	var guest: Array = (LineT.data()["marta_first_words"]["guest"] as Dictionary).values()
	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(60)
	var again := await _marta_says()
	# Since 31 December Wilkin's matter is her first word to whoever has slept there; the words for a guest stand behind it.
	var watching := "\n".join(PackedStringArray(_strings(DataPacks.load_json("quests/talks/wilkin_marta_watching.json"))))
	_ok("FN3", (first[0] in guest or watching.contains(first[0])) and not (second[0] in guest) and [first[0], second[0], again[0]].all(func(w: String) -> bool: return not _as_a_stranger(w)) and first[0] != second[0] and not third.is_empty(),
		"she speaks of the night or of what she watches her door for, once, and knows him after a load", [first, second, third, again])
	la.return_to_menu()
	await _frames(6)
	print("  Continue: %s" % str(la.load_world_from_save(path)).left(200))
	await _frames(90)
	for _i in 3600:                     # the new hall's valley takes longer to stand than the old one's did
		v = la.active_world as LivingValley
		if v != null and v.session != null:
			break
		await process_frame
	if v == null or v.session == null:
		_ok("FN2", false, "Continue brings the valley back")
		quit(1)
		return
	await _frames(60)
	var m3 := _in_the_morning()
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
		var hers := await _marta_says()
		_ok("FN4", int(v.session.surfaces.player_state(0).get("rest_count", 0)) == before + 1 and _line().fact(0, "watch") == 0 and _line().current_step_id(0) in ["flagon", "ask"]
			and not (hers[0] in guest), "a bed elsewhere is a night, not hers",
			[int(v.session.surfaces.player_state(0).get("rest_count", 0)) - before, _line().current_step_id(0), _line().facts(0), hers[0]])
		_ok("FN5", not bool(_in_the_morning()[0]) and _as_a_stranger(hers[0]), "planted: the night alone does not pass FN1, and a stranger's words are told apart", hers[0])
	la.queue_free()
	await _frames(6)
	await _by_the_hall()
	print("FLAGON NIGHT COUNTS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)


func _by_the_hall() -> void:
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	FD.one_verb = true
	if not await _new_journey("fh"):
		_ok("FN6", false, "a third journey")
		return
	var own := FlagonDoor.of(v).own_hall()
	var stands: bool = await LJ.stand_for_rest(self, v, 3)
	var said := v.hud.prompt_text()
	var before := _in_the_morning()
	var coin0 := v.session.surfaces.coin_of(0)
	await LJ.press(self, v, &"interact")
	await _frames(6)
	if _press_card("wait_dusk"):
		await _frames(30)
		await LJ.stand_for_rest(self, v, 3)
		await LJ.press(self, v, &"interact")
		await _frames(6)
	var pressed := _press_card("sleep")
	await _frames(60)
	var m := _in_the_morning()
	_ok("FN6", own and stands and pressed and v.session.surfaces.coin_of(0) < coin0 and not bool(before[0]) and bool(m[0]),
		"the bed at the bar counts for the first evening, and did not before he slept", [own, said, pressed, before, m])
	var first := await _marta_says()
	await _key(KEY_F5)
	await _key(KEY_F9)
	await _frames(60)
	var m2 := _in_the_morning()
	var again := await _marta_says()
	_ok("FN7", bool(m2[0]) and not first.is_empty() and not again.is_empty() and not _as_a_stranger(first[0]) and not _as_a_stranger(again[0]),
		"the same after F9, and she knows him before and after it", [m2, first, again])
	la.queue_free()
	await _frames(4)


## Every sentence in a file of a talk.
func _strings(d: Variant) -> Array:
	if d is String:
		return [d]
	var out: Array = []
	for x: Variant in (d.values() if d is Dictionary else (d if d is Array else [])):
		out.append_array(_strings(x))
	return out
