extends SceneTree
## The room he pays for is the room he sleeps and wakes in (EYES, 31 December: he paid, and stood at the bar again in the morning).
##   RU1  before he has paid, the bed upstairs answers the interact key and says whose it is
##   RU2  Marta takes his coppers and gives him the key, and says so before the night, not after it; the aim is his bed
##   RU3  the interact key at the bed: the night passes, one night is paid once, and he stands beside that bed at first light
##   RU4  he stands on the boards there, in the room, and not in the wall or on the floor below
##   RU5  the quick way, on the bar's own card, ends in the same room
##   RU6  a journey with the older rooms wakes where he lay down, as it always did
##   RU7  at the bar the room he has paid for has no price a second time
##   godot --headless --path game --script res://tests/prod_quest/test_room_upstairs.gd

var _bad := 0
var v: LivingValley
var s := 0
var heard: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more).left(700)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _boot() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"orientation": "offer", "seed": 11})
	var tmp := OS.get_user_data_dir().path_join("room_upstairs")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	s = v.local_slot
	ValleyOrientation.of(v).choose("begin")
	await _frames(20)


func _down() -> void:
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(4)


func _hour(h: float) -> void:
	ValleyLawLife.pass_minutes(v, posmod(roundi((h - TownLife.hour_of(v)) * 60.0), 1440))
	await _frames(10)


func _stand(at: Vector3, to: Vector3) -> void:
	v.world.teleport_player(v.player_actor, at)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(to.x - at.x, to.z - at.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	await _physics(20)


func _bed() -> Dictionary:
	for t: Dictionary in FlagonHall.of(v).interact_candidates(v.player_actor.global_position):
		if String(t["ref"]) == FlagonHall.HIS_BED:
			return t
	return {}


func _nights() -> int:
	return int(v.session.surfaces.player_state(s).get("rest_count", 0))


func _run() -> void:
	await _boot()
	var hall := FlagonHall.of(v)
	_ok("RU0", hall.has_rooms(), "this journey's Flagon has the rooms upstairs", [v.session.rooms_rev, FlagonDoor.of(v).own_hall()])
	if not hall.has_rooms():
		quit(1)
		return
	await _hour(19.0)
	var by := hall.bedside()
	await _stand(by, hall.in_hall(FlagonHall.BED_AT))
	_ok("RU4", v.player_actor.global_position.distance_to(by) < 0.3, "one can stand there", [by, v.player_actor.global_position])
	var t := _bed()
	_ok("RU1", not t.is_empty() and hall.prompt_for(t).contains("Look at the bed"), "the bed has a prompt", [t, hall.prompt_for(t) if not t.is_empty() else ""])
	v.action_context_interact()
	await _frames(6)
	_ok("RU1", _nights() == 0 and v.hud._status_toast_lbl.text.contains("Marta has the keys"), "unpaid, it says who has the keys", v.hud._status_toast_lbl.text)

	var rate := v.session.surfaces.room_rate(FlagonRoom.INN_ID, s)
	var coin := v.session.surfaces.coin_of(s)
	var talk := ValleyTalk.of(v)
	ValleyOrientation.of(v)._fact("heard")
	ValleyOrientation.of(v)._fact("no")                  # she keeps her usual page, and her price
	await _frames(40)
	talk.talking_key = "marta_quillfeather"
	talk.talk_to(v.session.deeds.person_by_key("marta_quillfeather"))
	await _frames(2)
	talk.choose(FlagonRoom.ASK)
	await _frames(2)
	var yes := ""
	for r0: Dictionary in talk.last_response.get("menu", []):
		yes = String(r0["label"]) if String(r0["id"]) == FlagonRoom.TAKE else yes
	_ok("RU2", yes.contains(str(rate)) and not yes.contains("07:00") and not yes.contains("{"), "his yes names the price and no hour of waking: it buys the key", yes)
	talk.choose(FlagonRoom.TAKE)
	await _frames(6)
	var said := " ".join((talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
	_ok("RU2", hall.has_key() and _nights() == 0 and v.session.surfaces.coin_of(s) == coin - rate and said.contains("last door"), "paid, the key is his, and no night has passed", [said, hall.has_key(), _nights(), coin, rate])
	_ok("RU2", not (talk.last_response.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == FlagonRoom.ASK), "she sells it once")
	var rest := ValleyRest.of(v)
	rest._mode = "inn"
	var bar := rest.card_spec()
	var bed: Array = (bar["choices"] as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) == "sleep")
	ValleyRest.planted_paid_again = true
	var again := str(rest.card_spec())
	ValleyRest.planted_paid_again = false
	rest._mode = ""
	_ok("RU7", bed.size() == 1 and bool(bed[0]["enabled"]) and String(bar["body"]).contains("paid for") and not str([bar["body"], bed]).contains("copper") and again.contains("copper"),
		"at the bar the room he has paid for has no price a second time; planted, it has", [bar["body"], bed])
	talk.close()
	await _stand(by, hall.in_hall(FlagonHall.BED_AT))
	t = _bed()
	_ok("RU3", not t.is_empty() and hall.prompt_for(t).contains("Go to bed"), "the bed is his now", hall.prompt_for(t) if not t.is_empty() else "")
	var day := ValleyOrientation.visible_minute(v) / 1440
	v.action_context_interact()
	await _physics(40)
	await _woke("RU3", by)
	_ok("RU3", _nights() == 1 and v.session.surfaces.coin_of(s) == coin - rate and not hall.has_key() and ValleyOrientation.visible_minute(v) / 1440 == day + 1, "one night, paid once", [_nights(), coin, v.session.surfaces.coin_of(s)])

	await _hour(19.0)
	await _stand(hall.at("bed") + Vector3(0.0, 0.1, 0.0), hall.at("book"))
	ValleyRest.of(v).ask_inn()
	await _frames(4)
	ValleyRest.of(v)._on_choice("sleep")
	await _physics(40)
	await _woke("RU5", by)
	await _down()

	RoomsSwitch.new_journeys = RoomsSwitch.FIRST_PASS
	RoomsSwitch.leave()
	await _boot()
	hall = FlagonHall.of(v)
	await _hour(19.0)
	await _stand(hall.at("bed") + Vector3(0.0, 0.1, 0.0), hall.at("book"))
	var lay := v.player_actor.global_position
	v.action_rest_tavern()
	await _physics(20)
	_ok("RU6", not hall.has_rooms() and _nights() == 1 and v.player_actor.global_position.distance_to(lay) < 0.5, "the older rooms: he wakes where he lay down", [v.session.rooms_rev, lay, v.player_actor.global_position])
	await _down()
	RoomsSwitch.new_journeys = RoomsSwitch.NEW_JOURNEYS
	print("TEST room_upstairs %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(int(_bad > 0))


func _woke(id: String, by: Vector3) -> void:
	var at := v.player_actor.global_position
	_ok(id, absf(TownLife.hour_of(v) - 7.0) < 0.3, "it is first light", TownLife.hour_of(v))
	_ok(id, Vector2(at.x - by.x, at.z - by.z).length() < 0.4 and absf(at.y - by.y) < 0.25, "he stands beside his bed, on the boards", [at, by])
	await _frames(1)
