extends SceneTree
## A key never does what the screen does not say (QA playtest 2, row 4: E 4.4 m before the Flagon's door, nothing on the
## HUD, and the night and 12 copper were gone). The live valley, a real E key through the viewport, the HUD's own words:
##   KT1  4.4 m before the Flagon's door the HUD is empty, and E does nothing: no hour, no copper, no card
##   KT2  where the words "Rest at the Tavern" stand, E asks: a card with the price and the hour he wakes; "Not now"
##        and Esc cost nothing
##   KT3  "sleep" takes the room's price once and he wakes at the hour the card named
##   KT4  by day no bed is offered; by night a purse too light for the room cannot press "sleep"
##   KT5  all round the Flagon's door, the forge and the barrow's stair, 1 to 9 m out: wherever the HUD is empty, E changes
##        nothing (hour, purse, goods, windows, above or below ground)
##   KT6  the smithy and the barrow still answer where their words stand; below, the words for the way up stand at the stair and E takes it;
##        ten metres on there are no words and E does nothing
##   KT7  standing still, the HUD asks the world ten times a second at most, not every frame
##   KT8  the key asks anew before it acts, so the words are never those of a moment ago
##   KT9  a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so
##   godot --headless --path game --script res://scenes/valley/tests/test_key_as_told.gd   (exit = failures)

var _p := 0
var _f := 0
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _settle(2)


func _stand(p: Vector3, look: Vector3) -> void:
	var y := float(lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(look.x - p.x, look.z - p.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(3)


func _stand_below(p: Vector3, look: Vector3) -> void:
	lv.world.teleport_player(lv.player_actor, p + Vector3(0.0, 0.1, 0.0))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(look.x - p.x, look.z - p.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(8)


func _words() -> String:
	return lv.hud.prompt_text() if lv.hud.is_prompt_visible() else ""


func _tick() -> int:
	return int(lv.session.chronicle.call(&"get_tick"))


func _purse() -> int:
	return lv.session.surfaces.coin_of(0)


func _card() -> Control:
	var c: Control = lv.hud_orchestrator.interaction_card
	return c if c != null and lv.hud_orchestrator.is_interaction_card_open() else null


## What a deed would change: the hour, the purse, the nights slept, windows, above or below ground.
func _state() -> String:
	return "%d min, %d copper, %s nights, window %s, below %s" % [_tick(), _purse(), str(lv.session.surfaces.player_state(0).get("rest_count", 0)),
		str(lv.hud_orchestrator.is_any_modal_open()), str(lv._in_dungeon)]


## Nothing open: no card, no pause menu.
func _clear() -> void:
	lv.hud_orchestrator.close_interaction_card()
	for _i in 3:
		if not lv.pause_menu.visible:
			break
		await _key(KEY_ESCAPE)
	await _settle(2)


func _choose(id: String) -> bool:
	var b := _card().call(&"choice_button", id) as Button if _card() != null else null
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await _settle(3)
	return true


## A fighter walks up to a hero who stands still, and off again: his words come and go with him, a tenth of a second behind at most
## (and the frame or two in which it is asked and seen).
func _foe_walks_by() -> void:
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(11.0)
	var al: Dictionary = ce._targets_by_id["duelist_ser_aldric"]
	for _i in 120:
		if bool(al.get("present", false)):
			break
		await _settle(1)
	var post: Vector3 = al["home_pos"]
	var out := Vector3.ZERO
	for k in 12:                           # a side of him where nothing else has words
		var d := Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0))
		await _stand(post + d * 6.0, post)
		if _words() == "":
			out = d
			break
	var me := lv.player_actor.global_position
	var from := -out                       # he comes from in front of the hero
	var late := {}
	var longest := 0
	for way: String in ["in", "out"]:
		var crossed := -1
		var t0 := Time.get_ticks_msec()
		var last := t0
		while Time.get_ticks_msec() - t0 < 4000:
			var now := Time.get_ticks_msec()
			longest = maxi(longest, now - last)
			last = now
			var gone := clampf((now - t0) / 1000.0, 0.0, 1.0) * 3.0
			var want := me + from * (5.0 - gone if way == "in" else 2.0 + gone)
			var at: Vector3 = al["pos"]
			ce.nudge_target("duelist_ser_aldric", Vector3(want.x - at.x, 0.0, want.z - at.z))
			var near := not ce.get_nearest_interactable(lv.player_actor.global_position, lv.interact_forward(), 3.2).is_empty()
			if crossed < 0 and near == (way == "in"):
				crossed = now
			await process_frame
			if crossed >= 0 and _words().contains("Ser Aldric") == (way == "in"):
				late[way] = Time.get_ticks_msec() - crossed
				break
	var still := Vector2(lv.player_actor.global_position.x - me.x, lv.player_actor.global_position.z - me.z).length()
	_ok("KT9", out != Vector3.ZERO and late.size() == 2 and still < 0.3 and int(late.get("in", 9999)) <= 100 + 2 * longest and int(late.get("out", 9999)) <= 100 + 2 * longest,
		"a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so when he leaves",
		"ms late %s, longest frame %d ms, hero moved %.2f m, on his post %s" % [late, longest, still, al.get("present")])


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var base := OS.get_user_data_dir().path_join("test_key_as_told")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	lv.atmosphere_rig.set_hour(lv.atmosphere_rig.get_hour(), true)     # the hour moves only when something spends it
	ValleyOrientation.pass_minutes(lv, posmod(19 * 60 - ValleyOrientation.visible_minute(lv), 1440))      # a journey opens at 15:00; rooms are let from dusk
	lv.atmosphere_rig.set_hour(lv.atmosphere_rig.get_hour(), true)
	await _settle(3)
	var e := FlagonDoor.of(lv).entry()
	var door: Vector3 = e["door"]
	var out: Vector3 = e["out_dir"]

	await _stand(door + out * 4.4, door)
	var w1 := _words()
	var s1 := _state()
	await _key(KEY_E)
	_ok("KT1", w1 == "" and _state() == s1, "4.4 m before the Flagon the HUD is empty and E does nothing", "'%s' | %s -> %s" % [w1, s1, _state()])

	if _card() != null:
		await _key(KEY_ESCAPE)
	await _stand(door + out * 2.4, door)
	var w2 := _words()
	var s2 := _state()
	var t2 := _tick()
	var c2 := _purse()
	await _key(KEY_E)
	var card := _card()
	var spec: Dictionary = card.get(&"_spec") if card != null else {}
	var said := JSON.stringify(spec)
	var rate := lv.session.surfaces.room_rate(&"sunken_flagon")
	_ok("KT2", w2.ends_with("Rest at the tavern") and card != null and _tick() == t2 and _purse() == c2 and said.contains("%d copper" % rate) and said.contains("07:00"),
		"at the words E asks first, with the price and the hour of waking", "'%s' | %s" % [w2, said.left(420)])
	await _choose("leave")
	var s2b := _state()
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	_ok("KT2b", card != null and s2b == s2 and _state() == s2, "\"Not now\" and Esc cost nothing", "%s | %s | %s" % [s2, s2b, _state()])

	await _key(KEY_E)
	var slept := await _choose("sleep")
	var hour := FlagonDoor.valley_minute_of_day(lv)
	_ok("KT3", slept and _purse() == c2 - rate and _tick() > t2 and hour == 7 * 60 and _card() == null, "he sleeps when he says so: one price, awake at the hour named",
		"%d -> %d copper, %d min on, %02d:%02d" % [c2, _purse(), _tick() - t2, hour / 60, hour % 60])

	await _stand(door + out * 2.4, door)
	await _key(KEY_E)
	_ok("KT4", _card() != null and _card().call(&"choice_button", "sleep") == null, "by day the card offers no bed (ValleyRest: rooms are let by night)", _state())
	await _choose("leave")
	ValleyOrientation.pass_minutes(lv, 12 * 60)          # to 19:00: the rooms are let again
	var have := _purse()
	(lv.session.surfaces._players[0] as Dictionary)["coin"] = rate - 1
	await _stand(door + out * 2.4, door)
	await _key(KEY_E)
	var bed := _card().call(&"choice_button", "sleep") as Button if _card() != null else null
	var shut := bed != null and bed.disabled
	_ok("KT4", shut, "a purse of %d cannot press sleep" % (rate - 1), _state())
	await _choose("leave")
	(lv.session.surfaces._players[0] as Dictionary)["coin"] = have
	await _clear()
	ValleyOrientation.pass_minutes(lv, 12 * 60)          # to 07:00, the forge's working day

	var forge: Vector3 = lv.world.smithy_pos
	var stair := lv.world.barrow_way_up()["pos"] as Vector3
	var green := lv.world.world_pos(Vector3(lv.world.anchors.dungeon_portal))      # where its words stood by a grindstone
	var silent := 0
	var bad: Array[String] = []
	for place: Array in [["the Flagon", door], ["the forge", forge], ["the stair", stair], ["the green", green]]:
		for r: float in [1.0, 2.5, 3.5, 4.5, 5.5, 6.8, 7.8, 9.0]:
			for k in 6:
				var a := TAU * k / 6.0 + r
				var c: Vector3 = place[1]
				await _stand(c + Vector3(sin(a), 0.0, cos(a)) * r, c)
				if _words() != "" or lv.pause_menu.visible or lv.hud_orchestrator.is_any_modal_open():
					continue
				silent += 1
				var s0 := _state()
				await _key(KEY_E)
				if _state() != s0:
					bad.append("%.1f m from %s: %s -> %s" % [r, place[0], s0, _state()])
					if lv._in_dungeon:
						lv.action_toggle_dungeon()
					await _clear()
	_ok("KT5", silent > 30 and bad.is_empty(), "where the HUD is empty E changes nothing (%d such spots)" % silent, "%d bad: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

	var worked := false
	for k in 12:
		await _stand(forge + Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0)) * 5.0, forge)
		if _words().ends_with("Work at the smithy"):
			var c6 := _purse()
			await _key(KEY_E)
			worked = _purse() > c6
			break
	_ok("KT6", worked, "at \"Work at the Smithy\" E works a paid shift", _state())
	await _stand(stair, stair + lv.world.barrow_out() * -3.0)
	var w6 := _words()
	await _key(KEY_E)
	await _settle(6)
	var below := lv._in_dungeon
	var foot := lv.player_actor.global_position
	var bier := lv.world.barrow_end.chest_at
	await _stand_below(bier + Vector3(foot.x - bier.x, 0.0, foot.z - bier.z).normalized() * 4.0, bier)          # in the hero's room, nothing in reach
	var w8 := _words()
	await _key(KEY_E)
	await _settle(6)
	var stayed := lv._in_dungeon
	await _stand_below(foot, foot + Vector3(0.0, 0.0, 1.0))
	var w7 := _words()
	await _key(KEY_E)
	_ok("KT6b", w6.contains("Hollowbone Barrow") and below and w8 == "" and stayed and w7.ends_with("Climb back up") and not lv._in_dungeon,
		"the stair goes down where it says so; below, the words for the way up stand at its foot and E takes it, and far from it there are none and E does nothing", "'%s' | '%s' | '%s', stayed %s" % [w6, w8, w7, stayed])

	# The world is asked ten times a second, not every frame; the key asks for itself first.
	await _clear()
	await _stand(door + out * 2.4, door)
	await create_timer(0.3).timeout
	var n0 := lv.hud.asked
	var f0 := Engine.get_process_frames()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	var spent := (Time.get_ticks_msec() - t0) / 1000.0
	var n1 := lv.hud.asked - n0
	_ok("KT7", n1 >= 1 and n1 <= int(spent * 10.0) + 4 and _words().ends_with("Rest at the tavern"), "standing still he costs ten askings a second at most, and the words stay",
		"%d in %d frames, %.1f s, '%s'" % [n1, Engine.get_process_frames() - f0, spent, _words()])
	lv.hud._apply_prompt("[E] Words of a moment ago")
	lv.hud._ask_t = 0.0                    # no asking is due: only the key can set it right
	lv.action_context_interact()
	_ok("KT8", lv.hud.prompt_text().ends_with("Rest at the tavern"), "the key asks the world itself before it acts: the words are those of the act", "'%s'" % lv.hud.prompt_text())
	await _clear()
	await _foe_walks_by()

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(2)
	print("KEY AS TOLD: %d passed, %d failed" % [_p, _f])
	quit(_f)
