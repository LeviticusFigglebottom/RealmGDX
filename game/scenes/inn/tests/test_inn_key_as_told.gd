extends SceneTree
## In the Flagon the interact key does what the HUD says, and nothing where it offers the key nothing. The real
## InnEvening, a real press of the key:
##   IK1  a hero who has only just come in, a patron before him: the HUD is quiet, and the key starts no talk
##   IK2  round every table, post, door and hearth, facing it and with his back to it: where the HUD offers the key
##        nothing, the key opens and moves nothing; where it names a table, that table opens
##   IK3  at the strongbox the HUD offers only the take key: the interact key does nothing
##   IK4  PLANTED FAULT: the old way (the nearest table opens behind his back) is caught by IK2's own look
##   godot --headless --path game --script res://scenes/inn/tests/test_inn_key_as_told.gd   (exit = failures)

var _p := 0
var _f := 0
var sc: Node = null
var a: RigActor = null
var _sent: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _place(body: RigActor, pos: Vector3) -> void:
	body.global_position = pos
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()
	sc.bubble.teleported(body)


func _look(at: Vector3) -> void:
	var to := at - (a.global_position + Vector3(0.0, 1.55, 0.0))
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)


## Waits for the lens to come round to where he looks (it is never quite still: he breathes) and for the door he last
## swung to hang still, since its handle, and so his reach to it, moves with the leaf.
func _still() -> void:
	var still := 0
	var hung := Vector3.ZERO
	var at := a.global_position
	for _i in 120:
		await _frames(1)
		if Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() > 0.3:
			return                     # he has been put back on the floor: the spot is no good
		var hang := Vector3.ZERO
		for x: DungeonDoor in sc._doors:
			hang += x.handle_position()
		still = still + 1 if hang.is_equal_approx(hung) else 0
		hung = hang
		if still >= 7:
			break


## The words the HUD gives the interact key ("" when it offers it nothing).
func _told() -> String:
	if sc.hud.prompt_text() == "" or not String(sc.hud._prompt_sig).begins_with("interact:"):
		return ""
	return String(sc.hud._prompt.text)


## What is open or changed now.
func _state() -> String:
	var doors: Array = sc._doors.map(func(x: DungeonDoor) -> bool: return x.is_open)
	return "activity %s, tales %s, talk %s, doors %s" % [sc.is_inn_activity_open(), sc.is_inn_tales_gear_open(), sc.panel != null and sc.panel.visible, str(doors.count(true))]


func _press() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	root.push_input(ev)
	await _frames(2)


func _shut() -> void:
	if sc.is_inn_activity_open():
		sc.action_close_inn_activity()
	if sc.is_inn_tales_gear_open():
		sc.action_close_inn_tales_gear()
	if sc.panel != null and sc.panel.visible:
		sc.panel.close()
	await _frames(2)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await _frames(16)
	while not sc.mview.stream.complete():
		await _frames(5)
	a = sc.pc.actor

	# IK1: on the threshold again, a patron in his face.
	var who := -1
	for id: int in sc.bubble.npcs:
		if (sc.bubble.npcs[id] as RigActor).is_present() and not (sc.bubble.npcs[id] as RigActor).is_down():
			who = id
			break
	var npc: RigActor = sc.bubble.npcs[who]
	_place(a, sc.bubble.spawn_at)
	sc.hud._stepped = false
	sc.hud._time = 0.0
	var ahead := Vector3(-sin(sc.pc.cam_yaw), 0.0, -cos(sc.pc.cam_yaw))
	_place(npc, a.global_position + ahead * 1.4)
	_look(npc.global_position + Vector3(0.0, 1.4, 0.0))
	await _frames(1)
	_place(npc, a.global_position + ahead * 1.4)
	var kind := String(sc.interaction().get("kind", ""))
	var t1 := _told()
	var s1 := _state()
	await _press()
	_ok("IK1", kind == "npc" and t1 == "" and _state() == s1, "just come in, a patron before him: no words, no talk", "%s '%s' | %s -> %s" % [kind, t1, s1, _state()])
	await _shut()
	sc.hud._stepped = true

	# IK2: the sweep.
	var places: Array = []
	for row: Array in [["activity", sc.hearth_activities], ["tales", sc.patron_tales_gear]]:
		var at: Dictionary = row[1].get_station_positions()
		for sid: String in at:
			places.append([row[0], sid, at[sid]])
	for x: DungeonDoor in sc._doors:
		places.append(["door", "", x.handle_position() - Vector3(0.0, 1.0, 0.0)])
	for prop: String in ["hearth", "well", "thatch"]:
		if sc.bubble.props.has(prop):
			places.append([prop, "", sc.bubble.props[prop].pos])
	var silent := 0
	var behind := 0
	var named := 0
	var bad: Array[String] = []
	var plant := Vector3.INF
	for pl: Array in places:
		for r: float in [1.2, 2.0, 2.8]:
			for k in (7 if r < 2.5 else 3):     # thickest within the old 2.2 m
				for facing: float in [1.0, -1.0]:
					var ang := TAU * k / 7.0 + r
					var c: Vector3 = pl[2]
					var at := Vector3(c.x + sin(ang) * r, c.y + 0.05, c.z + cos(ang) * r)
					_place(a, at)
					var toward := Vector3(c.x, a.global_position.y + 1.4, c.z)
					_look(toward if facing > 0.0 else a.global_position * 2.0 - toward + Vector3(0.0, 2.8, 0.0))
					await _still()
					if Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() > 0.3:
						continue               # inside a wall: the inn has just put him back on the floor
					var told := _told()
					var it: Dictionary = sc.interaction()
					var s0 := _state()
					await _press()
					var s2 := _state()
					if told == "":
						silent += 1
						if not sc.hearth_activities.find_nearest_station(a.global_position, 2.2).is_empty() or not sc.patron_tales_gear.find_nearest_station(a.global_position, 2.2).is_empty():
							behind += 1
							plant = a.global_position
						if s2 != s0:
							bad.append("%s %s %.1f m: silent (%s), %s -> %s" % [pl[0], pl[1], r, str(it).left(160), s0, s2])
					elif String(it.get("kind", "")) in ["inn_activity", "inn_tales_gear"]:
						named += 1
						if s2 == s0:
							bad.append("%s %s %.1f m: '%s' did nothing" % [pl[0], pl[1], r, told])
					await _shut()
	_ok("IK2", silent > 20 and behind > 5 and named > 20 and bad.is_empty(), "%d spots with no words for the key (a table within the old 2.2 m at %d): nothing happens; at %d a named table opens" % [silent, behind, named],
		"%d bad: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])

	# IK3: the strongbox.
	var box: Vector3 = sc.bubble.props["takings"].pos
	var seen := ""
	var ok3 := false
	for k in 16:
		_place(a, Vector3(box.x + sin(TAU * k / 8.0) * 1.2, box.y - (0.9 if k < 8 else 0.0), box.z + cos(TAU * k / 8.0) * 1.2))
		_look(box)
		await _frames(5)
		if String(sc.interaction().get("kind", "")) == "strongbox":
			seen = sc.hud.prompt_text()
			var s3 := _state()
			var none := _told() == ""
			await _press()
			ok3 = none and _state() == s3
			break
	_ok("IK3", ok3, "at the strongbox only the take key is offered, and the interact key does nothing", seen)

	# IK4: the old way, planted at a spot IK2 found silent with a table behind him.
	_place(a, plant)
	var s4 := _state()
	var near: Dictionary = sc.hearth_activities.find_nearest_station(plant, 2.2)
	if not near.is_empty():
		sc.action_open_inn_activity(String(near["id"]), 0)
	else:
		sc.action_open_inn_tales_gear(String(sc.patron_tales_gear.find_nearest_station(plant, 2.2)["id"]), 0)
	_ok("IK4", _state() != s4, "PLANTED FAULT: a table opened with no words is seen", "%s -> %s" % [s4, _state()])
	await _shut()
	sc.queue_free()
	await _frames(4)
	print("INN KEY AS TOLD: %d passed, %d failed" % [_p, _f])
	quit(_f)
