extends SceneTree
## "Talk to Marta" talks to Marta: the interact key acts on the person its prompt names, whatever way the hero's body stands
## while the lens looks at her, and whoever else is about.
##   TN1  the market town: she is looked at, his body turned away, another right before his body: she answers, and he turns to her
##   TN2  somebody steps between, nearer and in the line of sight, in the moment of the press: it is still she who was read
##   TN3  gone out of reach in that moment, somebody else there: nobody is called by her name
##   TN4  planted: looked for a second time by his body, as before: the other one answers, or nobody
##   TN5  the same in a place of the country (SettlementTalk)
##   TN6  the same in the Flagon's room, and TN7 in the hamlet's own scene (HamletTalk)
##   godot --headless --path game --script res://tests/people_p4/test_talk_named.gd

const LC := preload("res://tests/life/life_country.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(500)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _press(n: Node) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = down
		n.get_viewport().push_input(ev)


func _key(talk: ResidentTalk) -> String:
	return talk.talking_key if talk.is_open() else ""


## `her` before the lens at 2 m, his body the other way, `other` 1 m before his body. Nothing runs between this and the press.
func _place(v: LivingValley, her: Object, other: Object) -> Vector3:
	var at := v.player_actor.global_position
	var look := Vector3(0.0, 0.0, 1.0)
	for k in 8:                       # a side on which nothing else offers itself
		look = Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
		her.set(&"pos", at + look * 2.0)
		other.set(&"pos", at - look * 1.0)
		v.player_ctrl.cam_yaw = atan2(look.x, look.z) + PI
		v.player_actor.face_yaw = atan2(-look.x, -look.z)
		if v.interact_prompt().contains(_name(v, her)):
			break
	v.hud.ask_prompt_now()
	return look


func _name(v: LivingValley, a: Object) -> String:
	for t: ResidentTalk in [ValleyTalk.of(v), SettlementTalk.of(v)]:
		for c: Dictionary in t._candidates():
			if String(c["key"]) == String(a.get(&"key")):
				return String(c["name"])
	return "?"


## Two who can be spoken to: whoever `talk` offers, nobody with a trade's card.
func _two(talk: ResidentTalk, agents: Array) -> Array:
	var can := talk._candidates().map(func(c: Dictionary) -> String: return String(c["key"]))
	return agents.filter(func(a: Object) -> bool: return can.has(String(a.get(&"key"))) and talk._person_for({"key": a.get(&"key")}) != 0).slice(0, 2)


func _town(gid: String, v: LivingValley, talk: ResidentTalk, agents: Array) -> void:
	var two := _two(talk, agents)
	if two.size() < 2:
		_ok(gid, false, "setup: two people to talk to", two.size())
		return
	var her: Object = two[0]
	var other: Object = two[1]
	var was := [her.get(&"pos"), other.get(&"pos")]
	var hk := String(her.get(&"key"))
	var look := _place(v, her, other)
	var read := v.hud.prompt_text()
	_press(v)
	var got := _key(talk)
	await _frames(40)
	var off := rad_to_deg(absf(angle_difference(v.player_actor.rotation.y, atan2(look.x, look.z))))
	_ok(gid, read.contains(_name(v, her)) and got == hk and off < 25.0, "looked at, his back to her, another before him: she answers and he turns to her", [read, got, hk, off])
	talk.close()
	await _frames(2)
	look = _place(v, her, other)
	read = v.hud.prompt_text()
	other.set(&"pos", v.player_actor.global_position + look * 0.8)
	_press(v)
	got = _key(talk)
	_ok("TN2" if gid == "TN1" else gid, read.contains(_name(v, her)) and got == hk, "somebody steps between as he presses: still her", [read, got])
	talk.close()
	await _frames(2)
	if gid == "TN1":
		look = _place(v, her, other)
		read = v.hud.prompt_text()
		her.set(&"pos", v.player_actor.global_position + look * 9.0)
		_press(v)
		_ok("TN3", read.contains(_name(v, her)) and _key(talk) != hk, "gone in that moment: no talk with her from nine metres off", [read, _key(talk)])
		talk.close()
		await _frames(2)
		LivingValley.planted_second_search = true
		_place(v, her, other)
		read = v.hud.prompt_text()
		_press(v)
		got = _key(talk)
		LivingValley.planted_second_search = false
		_ok("TN4", read.contains(_name(v, her)) and got != hk, "planted: searched again by his body, it is not she", [read, got])
		talk.close()
	her.set(&"pos", was[0])
	other.set(&"pos", was[1])
	await _frames(2)


func _country() -> RefCounted:
	LC.LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS            # the rooms a player has, not the shared drivers' old ones
	var c := LC.new()
	if not await c.boot_seed(self, "talk_named", 1, {}):
		_ok("TN1", false, "setup: a journey")
	return c


## In the Flagon: Marta before the lens, his back to her, a guest before his body.
func _inn() -> void:
	# The room behind the door, as journeys begun before the hall still have it.
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.call(&"apply_session_config", {"via": "door", "interior": "sunken_flagon", "interior_minute": 1200, "interior_day_tick": 0, "local_place": "Belorgard"})
	root.add_child(sc)
	await _frames(60)
	var a: RigActor = sc.pc.actor
	sc.pc.set_view(&"tp")
	var marta: int = sc.bubble.store.person_by_key(&"marta")
	var her: RigActor = sc.bubble.npcs[marta]
	var guest: RigActor = sc.bubble.npcs[sc.bubble.store.person_by_key(&"mags")]
	var got := []
	for k in 12:
		var out := Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0))
		a.global_position = her.global_position + out * 1.9
		a.velocity = Vector3.ZERO
		sc.bubble.teleported(a)
		sc.pc.cam_yaw = atan2(out.x, out.z)
		await _frames(12)
		if a.global_position.distance_to(her.global_position + out * 1.9) > 0.5:
			continue
		a.face_yaw = atan2(out.x, out.z)
		a.rotation.y = a.face_yaw
		guest.global_position = a.global_position + out * 1.0
		var it: Dictionary = sc.interaction()
		if int(it.get("id", 0)) != marta or bool(sc.hud.offers_nothing(it)):
			continue
		_press(sc)
		await _frames(4)
		got = [it.get("name", ""), sc.panel.visible, sc.panel.npc == marta]
		break
	_ok("TN6", got.size() == 3 and got[1] and got[2], "in the Flagon: Marta named, Marta answers", got)
	sc.queue_free()
	await _frames(3)


func _demo() -> void:
	var hd: HamletDemo = (load("res://scenes/hamlet/hamlet_demo.tscn") as PackedScene).instantiate()
	hd.set(&"build_visual_meshes", false)
	root.add_child(hd)
	await _frames(12)
	var talk := HamletTalk.of(hd)
	var got := []
	for n: Node3D in hd.npc_actors:
		if not n.is_visible_in_tree():
			continue
		var key := String(n.get(&"resident").get("resident_id", ""))
		for k in 6:
			var out := Vector3(sin(TAU * k / 6.0), 0.0, cos(TAU * k / 6.0))
			hd.player_actor.global_position = n.global_position + out * 1.5
			hd.player_ctrl.cam_yaw = atan2(out.x, out.z)
			await _frames(3)
			hd.player_actor.face_yaw = atan2(out.x, out.z)
			hd.player_actor.rotation.y = hd.player_actor.face_yaw
			if String(hd.interact_target().get("key", "")) == key:
				hd.use_interact_target(hd.interact_target())
				got = [key, _key(talk)]
				break
		if not got.is_empty():
			break
	_ok("TN7", got.size() == 2 and got[0] == got[1], "in the hamlet's scene: whoever is named answers", got)
	talk.close()
	hd.queue_free()
	await _frames(3)


func _run() -> void:
	await _inn()
	await _demo()
	var c: RefCounted = await _country()
	var v: LivingValley = c.v
	v.player_ctrl.set_view(&"tp")
	await c.pass_to_hour(11.0)
	await _frames(10)
	var res: ValleyResidents = ValleyTalk.of(v)._residents()
	await _town("TN1", v, ValleyTalk.of(v), res.agents)
	await c.into(SettlementServices.design_of(v).settlement_recs[0])
	await _frames(10)
	await _town("TN5", v, SettlementTalk.of(v), SettlementTalk.of(v).crowd().drawn_agents())
	print("TALK NAMED: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	await c.end("TALK NAMED")
	quit(1 if _failed > 0 else 0)
