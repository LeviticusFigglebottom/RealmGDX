extends SceneTree
## Marta has a word about the room under the eaves (QA AUDIT_PLAYTEST_2; the lead's point 7). New Journey by the wizard's
## buttons, in by the Flagon's door, spoken to through the panel's own choices.
##   MR1  inside, her talk asks "Have you a room for the night?"; the answer names the price and the hour; "Not tonight" goes back
##   MR2  "I'll take it": out through the night: seven in the morning, the price paid once, the card at the market
##   MR3  with too light a purse she says so and offers no bed
##   MR4  in the village her talk has the same word, and the same night
##   MR6  by day she lets no room, inside or in the village, and says from when (the door card's own rule); planted: at dusk
##        the same question sells one
##   MR5  planted: another guest's talk has no such row, and an evening begun without the valley's door has none either
##   godot --headless --path game --script res://tests/prod_quest/test_martas_room.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var _passed := 0
var _failed := 0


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


func _ids(resp: Dictionary) -> Array:
	return (resp.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))


func _until(la: RealmLauncher, scene_id: String) -> void:
	var n := 0
	while (la.active_scene_id != scene_id or la._transitioning or la._veiled_busy) and n < 1500:
		await process_frame
		n += 1
	await _frames(20)


func _run() -> void:
	await _frames(2)
	RoomsSwitch.new_journeys = RoomsSwitch.OLD       # the Flagon as a room behind its door; the hall's own: test_room_upstairs
	var tmp := OS.get_user_data_dir().path_join("martas_room")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "mr")
	await _frames(3)
	FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := la.active_world as LivingValley
	var ori := ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	v.world.teleport_player(v.player_actor, (FlagonDoor.of(v).entry()["outside"] as Vector3) + Vector3(0.0, 0.1, 0.0))
	await _frames(20)
	_ok("MR6", FlagonRoom.refusal(v.session, 0, ValleyOrientation.visible_minute(v)) == "not_yet" and FlagonRoom.refusal(v.session, 0, 19 * 60) == "",
		"at three in the afternoon she lets no room, at seven in the evening she does", ValleyOrientation.visible_minute(v) % 1440)
	ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(10)
	var coin0 := v.session.surfaces.coin_of(0)
	var rate := v.session.surfaces.room_rate(&"sunken_flagon")
	var e := FlagonDoor.of(v).entry()
	v.player_actor.face_yaw = atan2(-(e["out_dir"] as Vector3).x, -(e["out_dir"] as Vector3).z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(3)
	v.action_context_interact()             # in by the door, as the key does it: his purse goes in with him
	await _until(la, "inn")
	var inn: Node = la.active_world
	var panel: Node = inn.panel
	var said: Array = []                     # every answer as the panel was given it
	var marta: int = inn.bubble.store.person_by_key(&"marta")
	var guest: int = inn.bubble.store.person_by_key(&"wendel")
	var seen := func(npc: int) -> Dictionary:
		return inn._with_room({"npc": npc, "closed": false, "lines": [], "menu": [{"id": "attitude:charm"}, {"id": "farewell"}]})
	var row_marta := _ids(seen.call(marta))
	var row_guest := _ids(seen.call(guest))
	inn.panel.choice_selected.emit(marta, "open")
	await _frames(20)
	panel.choice_selected.emit(marta, FlagonRoom.ASK)
	await _frames(3)
	said.append(_text(panel))
	panel.choice_selected.emit(marta, FlagonRoom.NOT_NOW)
	await _frames(3)
	said.append(_text(panel))
	_ok("MR1", row_marta == [FlagonRoom.ASK, "attitude:charm", "farewell"] and said[0].contains("%d copper" % rate) and said[0].contains("07:00")
		and said[0].contains("take it") and said[1].contains("Suit yourself") and said[1].contains("Have you a room"), "her word about the room: price, hour, and a way back", said)
	_ok("MR5", not row_guest.has(FlagonRoom.ASK), "planted: a guest sells no room", row_guest)
	# a light purse
	var poor := FlagonRoom.answer({"npc": marta, "menu": []}, FlagonRoom.ASK, [{"id": "farewell"}], rate, rate - 1, "07:00")
	_ok("MR3", String(poor["lines"][0]["text"]).contains("heavier") and not _ids(poor).has(FlagonRoom.TAKE), "too light a purse: she says so", poor["lines"][0]["text"])
	panel.choice_selected.emit(marta, FlagonRoom.ASK)
	await _frames(3)
	panel.choice_selected.emit(marta, FlagonRoom.TAKE)
	await _until(la, "valley")
	v = la.active_world as LivingValley
	await _frames(60)
	var hour := v.atmosphere_rig.get_hour()
	var l := LineT.of(v.session)
	_ok("MR2", absf(hour - 7.0) < 0.2 and v.session.surfaces.coin_of(0) == coin0 - rate + _paid(l, 0) and l.current_step_id(0) == "ask",
		"taken inside: he comes out at seven, the price paid once, and Marta watches her door", [hour, coin0, rate, v.session.surfaces.coin_of(0), l.current_step_id(0)])
	# in the village
	var npc: int = v.session.deeds.person_by_key("marta_quillfeather")
	var talk := ValleyTalk.of(v)
	var r1: Dictionary = talk.talk_to(npc) if npc != 0 else {}
	var c1 := v.session.surfaces.coin_of(0)
	var had := int(v.session.surfaces.player_state(0).get("rest_count", 0))
	var ids4 := _ids(talk.last_response) if not r1.is_empty() else []
	var ask4 := _bed_row(ids4)
	talk.panel.choice_selected.emit(npc, ask4)
	await _frames(3)
	_ok("MR6", not _ids(talk.last_response).has(FlagonRoom.TAKE) and _text(talk.panel).contains("from dusk"), "in the village by day she says from when", _text(talk.panel).left(200))
	ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(3)
	talk.panel.choice_selected.emit(npc, _bed_row(_ids(talk.last_response)))
	await _frames(3)
	var ids4b := _ids(talk.last_response)
	talk.panel.choice_selected.emit(npc, FlagonRoom.TAKE)
	await _frames(20)
	_ok("MR4", ask4 != "" and ids4b == [FlagonRoom.TAKE, FlagonRoom.NOT_NOW] and int(v.session.surfaces.player_state(0).get("rest_count", 0)) == had + 1
		and v.session.surfaces.coin_of(0) == c1 - rate and not talk.is_open(), "in the village the same word and the same night", [npc, ids4, ids4b, c1, v.session.surfaces.coin_of(0)])
	la.queue_free()
	await _frames(4)
	print("MARTAS ROOM: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)


## The one row that asks for a bed: her usual menu's, or the one on the page of a story of hers. "" when there is none, or two.
func _bed_row(ids: Array) -> String:
	var rows := ids.filter(func(x: Variant) -> bool: return String(x) in [FlagonRoom.ASK, TalkScenes.ROW + "bed"])
	return String(rows[0]) if rows.size() == 1 else ""


func _paid(l: OrientationLine, slot: int) -> int:
	return int(l.state(slot).get("coin_cp", 0))


func _text(n: Node) -> String:
	var out := ""
	for c: Node in n.find_children("*", "", true, false):
		if c is Label and (c as Label).is_visible_in_tree():
			out += (c as Label).text + " | "
		elif c is RichTextLabel and (c as RichTextLabel).is_visible_in_tree():
			out += (c as RichTextLabel).get_parsed_text() + " | "
		elif c is Button and (c as Button).is_visible_in_tree():
			out += (c as Button).text + " | "
	return out
