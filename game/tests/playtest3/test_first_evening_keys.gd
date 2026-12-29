extends SceneTree
## 29 December: the first evening as a new player plays it, by keys, from New Journey to the morning after a killing.
##   FE1  New Journey by the title's own buttons; the goal says to go into the Flagon; W and E take him in
##   FE2  the card inside asks for Marta; E and the number keys talk through every row she has; the card has moved on when
##        she has welcomed him (it said "be welcomed by Marta" for the whole evening)
##   FE3  the lens is set once for a conversation and not again while nobody has moved
##   FE4  the opening's own card never names nobody
##   FE5  a man struck down before the room: people shout, flee or fight, nobody sits on; the watch comes by the door, not
##        in the same instant
##   FE6  F5 inside; out by the door: the town has the charge and the price on his head
##   FE7  F9: the charge stands; in again: the dead man's seat is empty
##   godot --headless --path game --script res://tests/playtest3/test_first_evening_keys.gd

const QP := preload("res://tests/gauges/fun_qa_lib.gd")
var victim := &"tobble"             # or, when he has gone out, the next of the guests who sits here (_killing)

var _fails := 0
var _n := 0
var p: Object
var inn: Node


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _process(dt: float) -> bool:
	if p != null:
		p.sim_s += dt
	return false


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _click() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _launcher() -> RealmLauncher:
	return p.j["launcher"] as RealmLauncher


func _bubble() -> Object:
	return inn.get(&"bubble")


func _npc(key: StringName) -> Node3D:
	var b := _bubble()
	return (b.get(&"npcs") as Dictionary).get(int((b.get(&"store") as Object).call(&"person_by_key", key))) as Node3D


func _face(to: Vector3) -> void:
	var pc := inn.get(&"pc") as PlayerController
	var d := to - pc.actor.global_position
	pc.cam_yaw = atan2(-d.x, -d.z)
	pc.cam_pitch = 0.0


## The free floor nearest to his own side, `stop` from `at`: no table or bench in the body, none between the two.
func _free_beside(a: RigActor, at: Vector3, away: Vector3, stop: float) -> Vector3:
	var space := a.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.28
	sh.height = 1.4
	q.shape = sh
	q.exclude = [a.get_rid()]
	q.collision_mask = a.collision_mask
	for i in 16:
		var to := at + away.rotated(Vector3.UP, TAU / 16.0 * float((i + 1) >> 1) * (1.0 if i % 2 == 0 else -1.0)) * stop
		q.transform = Transform3D(Basis(), to + Vector3.UP * 0.95)
		if space.intersect_shape(q, 1).is_empty():
			print("INFO set down at turn %d" % i)
			return to
	print("INFO no free floor beside him")
	return at + away * stop


## W held toward `to`; where a table stops him he is set down beside it, and the row says so.
func _walk(to: Vector3, stop: float) -> String:
	var a := (inn.get(&"pc") as PlayerController).actor
	var best := INF
	var still := 0
	Input.action_press(&"move_forward")
	while true:
		_face(to)
		await physics_frame
		var left := Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length()
		if left <= stop:
			break
		still = 0 if left < best - 0.02 else still + 1
		best = minf(best, left)
		if still > 90:
			break
	Input.action_release(&"move_forward")
	await _frames(4)
	if best <= stop:
		return "keys"
	var away := a.global_position - to
	away.y = 0.0
	a.global_position = _free_beside(a, Vector3(to.x, a.global_position.y, to.z), away.normalized(), stop)
	a.velocity = Vector3.ZERO
	await _frames(6)
	_face(to)
	await _frames(4)
	return "set down (%.1f m short)" % best


func _card() -> String:
	var b: Dictionary = (inn.get(&"world_hud") as WorldHudOrchestrator).onboarding_overlay.get_current_beat(0)
	return String(b.get("title", ""))


func _horizon() -> Dictionary:
	return (_bubble().get(&"arrival_director") as Object).call(&"horizon_prompt_for", 0)


func _enter() -> bool:
	var v := _launcher().active_world as LivingValley
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	p.v = v
	var how: String = await p.go(door, 0.9, false)
	print("INFO to the door: %s; the prompt: %s" % [how, p.hud_prompt()])
	for _try in 4:
		await _key(KEY_E)
		for _i in 1500:
			await process_frame
			var w: Node = _launcher().active_world
			if w != null and is_instance_valid(w) and w != v and w.get(&"bubble") != null:
				inn = w
				break
			if _i > 90 and not bool(FlagonDoor.of(v).get(&"_entering")):
				break
		if inn != null:
			break
		p.close_all()
	if inn == null:
		return false
	for _i in 6000:
		if not bool(_bubble().get(&"people_hold")):
			break
		await physics_frame
	await _frames(60)
	return true


func _leave() -> LivingValley:
	inn.call(&"action_leave_interior")
	for _i in 3000:
		await process_frame
		if _launcher().active_world is LivingValley:
			break
	inn = null
	await _frames(60)
	return _launcher().active_world as LivingValley


## E at `key`, then every row once by its number key; what was said, and how often the lens was set anew.
func _talk(key: StringName) -> Dictionary:
	var out := {"open": false, "rows": [], "shots": 0, "how": await _walk(_npc(key).global_position, 1.7)}
	var named: Dictionary = inn.call(&"interaction")          # whom the prompt names: he alone may answer
	await _key(KEY_E)
	var panel: Object = inn.get(&"panel")
	for _i in 60:
		if bool(panel.get(&"visible")):
			break
		await process_frame
	out.open = bool(panel.get(&"visible")) and String(named.get("kind", "")) == "npc" and int(panel.get(&"npc")) == int(named.get("id", 0))
	out["who"] = String(named.get("name", ""))
	out["id"] = int(named.get("id", 0))
	if int(named.get("id", 0)) != int(_npc(key).get(&"actor_id")):
		print("INFO at %s the prompt named %s" % [key, named])
	if not out.open:
		out["got"] = [named, panel.get(&"npc")]
		if not (inn.get(&"pc") as PlayerController).input_enabled:      # the key meant something else, and that stands open now
			await _key(KEY_ESCAPE)
			await _frames(20)
		return out
	var asked := {}
	var last := Vector3.INF
	for _turn in 24:
		await _frames(20)
		if not bool(panel.get(&"visible")):
			break
		var at: Vector3 = (inn.get(&"_shot") as Dictionary).get("at", Vector3.INF)
		if last != Vector3.INF and at.distance_to(last) > 0.05:
			out.shots += 1
		last = at
		out.rows.append(String(panel.call(&"speech_text")).right(160))
		var menu: Array = panel.get(&"_menu")
		var pick := -1
		for i in mini(9, menu.size()):
			var id := String((menu[i] as Dictionary).get("id", ""))
			if asked.has(id) or id == "farewell" or id == FlagonRoom.TAKE or id.begins_with("attitude:") or id.contains("threat"):
				continue
			pick = i
			asked[id] = true
			break
		if pick < 0:
			break
		await _key((KEY_1 + pick) as Key)
	out["asked"] = asked.keys()
	out["escs"] = 0
	while bool(panel.get(&"visible")) and int(out.escs) < 2:       # the first says farewell and shows her answer, the second puts it away
		await _key(KEY_ESCAPE)
		out.escs += 1
		await _frames(20)
	out["closed"] = not bool(panel.get(&"visible"))
	return out


func _go() -> void:
	p = QP.new(self, "first_evening")
	if not await p.boot_clicks("guided", 1):
		_ok("FE1", false, "New Journey by its buttons", p.boot_info)
		quit(1)
		return
	FlagonDoor.one_verb = true
	await p.frames(200)
	print("INFO the goal outside: %s | cards %s | prompt %s" % [p.goal(), p.card_ids(), p.hud_prompt()])
	print("INFO his past, outside: ", ValleyOpening.of(p.v).result_for(0).get("hook", ""))
	p.close_all()
	var goal := String(p.v.hud.goal_text())      # (the line may be folded away while the evening's card says the same)
	var in_ok := await _enter()
	_ok("FE1", in_ok and goal.contains("Flagon"), "from New Journey to the taproom by W and E", goal)
	if not in_ok:
		await _end()
		return

	var card0 := _card()
	print("INFO inside: card '%s', horizon %s" % [card0, _horizon()])
	var no_name: Array = []
	var m := await _talk(&"marta")
	print("INFO marta: ", m)
	for h: Dictionary in [_horizon()]:
		if String(h.title).begins_with(" ") or String(h.title).contains("Someone Here"):
			no_name.append(h)
	_ok("FE2", bool(m.open) and int(m.get("id", 0)) == int(_npc(&"marta").get(&"actor_id")) and bool(m.closed) and card0 == "A Cup at the Sunken Flagon", "E opens Marta's talk, the number keys go through it, Esc ends it", [m.how, m.get("asked", []), m.get("got", ""), m.get("escs", 0), m.get("closed", false)])
	_ok("FE2", _card() != card0, "she has welcomed him: the card asks for something else", [card0, _card()])
	await _stuck_save()
	if inn != null and "save" in OS.get_cmdline_user_args():
		await _needed_here()
	if inn == null or "save" in OS.get_cmdline_user_args():
		await _end()
		return
	while int((_bubble().get(&"store") as Object).call(&"hour_of", (_bubble().get(&"store") as Object).get(&"tick"))) < 19:
		_bubble().call(&"advance_minutes", 30)               # by day the regulars are out: the hours till the evening
		await _frames(4)
	for _i in 40:                                            # ... and they come in and sit down
		await _frames(30)
		if StringName(_npc(&"odile").get(&"mode")) == &"seat" and StringName(_npc(&"harl").get(&"mode")) == &"seat":
			break
	var o := await _talk(&"odile")
	print("INFO odile: ", o)
	var h2 := await _talk(&"harl")
	print("INFO harl: ", h2, " horizon ", _horizon())
	for h: Dictionary in [_horizon()]:
		if String(h.title).begins_with(" ") or String(h.title).contains("Someone Here"):
			no_name.append(h)
	_ok("FE3", bool(o.open) and bool(h2.open), "E opens the talk of whom the prompt names, two more guests", [o.get("who", ""), h2.get("who", ""), o.get("got", ""), h2.get("got", "")])
	_ok("FE3", int(m.shots) + int(o.shots) + int(h2.shots) == 0, "one place for the lens in each conversation", [m.shots, o.shots, h2.shots])
	_ok("FE4", no_name.is_empty(), "the opening's card never names nobody", no_name)

	await _killing()
	await _end()


## The first evening needs Marta: struck down, she lies there, and no further blow is her death (FE9).
func _needed_here() -> void:
	var her := _npc(&"marta")
	var pc := inn.get(&"pc") as PlayerController
	var alive := func() -> bool: return (int((_bubble().get(&"store") as Object).get(&"persons")[int(her.get(&"actor_id"))].flags) & PeopleEnums.P_ALIVE) != 0
	var said: Array = []
	_bubble().connect(&"caption", func(t: String, _k: String) -> void: said.append(t))
	print("INFO to Marta: ", await _walk(her.global_position, 1.3), "; she is needed for '", her.get(&"needed"), "'")
	var down := false
	var over := 0
	for _i in 90:
		pc.actor.vitals.hp = pc.actor.vitals.max_hp
		pc.actor.vitals.stamina = pc.actor.vitals.max_stamina
		if her.global_position.distance_to(pc.actor.global_position) > 1.6:
			await _walk(her.global_position, 1.2)
		_face(her.global_position)
		if bool(her.call(&"is_down")):
			down = true
			over += 1
			pc.cam_pitch = -0.9
		await _click()
		for _k in 24:
			await physics_frame
		if over >= 8 or not bool(alive.call()):
			break
	_ok("FE9", down and over >= 8 and bool(alive.call()) and not bool(her.get(&"dead")), "struck down and struck again, Marta lives while the evening needs her", [down, over, alive.call(), her.get(&"dead")])
	_ok("FE9", said.any(func(t: String) -> bool: return t.contains("Marta") and t.contains(String(her.get(&"needed")))), "and he is told why", said)


	var st := _bubble().get(&"store") as Object
	var off: Array = []
	var young: Array = []
	for id: int in (_bubble().get(&"npcs") as Dictionary):
		var npc: Node = (_bubble().get(&"npcs") as Dictionary)[id]
		var age := String((st.get(&"extra") as Dictionary)[id].get("age_band", "adult"))
		if age in ["child", "youth"]:
			young.append(npc.name)
			if bool(npc.call(&"may_die")):
				off.append(npc.name)
	_ok("FE9", not young.is_empty() and off.is_empty(), "nobody young dies in her room, by their age", [young, off])


## A journey saved in her room after her welcome stood still at that step when it was loaded. Read back outside with F9, then in again.
func _stuck_save() -> void:
	await _key(KEY_F5)
	await _frames(30)
	print("INFO F5 inside, by day: ", str(inn.get(&"last_quicksave_result")).left(200))
	await _leave()
	await _key(KEY_F9)
	await _frames(240)
	var v := _launcher().active_world as LivingValley
	print("INFO after F9: ", str(v.get(&"last_quickload_result")).left(200))
	var line := ValleyOrientation.of(v).line()
	_ok("FE8", line.marta_knows(0) == OrientationLine.MARTA_KNOWS and line.current_step_id(0) == "rest", "saved in her room after her welcome, the journey goes on from there when it is loaded",
		[line.current_step_id(0), line.marta_knows(0)])
	_ok("FE8", await _enter(), "and he comes in again by E")


func _killing() -> void:
	var b := _bubble()
	var store: Object = b.get(&"store")
	var pc := inn.get(&"pc") as PlayerController
	var in_here: Array = []
	for _i in 60:
		for id: int in b.get(&"npcs"):
			var n: Node3D = (b.get(&"npcs") as Dictionary)[id]
			var k := StringName((store.get(&"extra") as Dictionary)[id].get("key", ""))
			if bool(n.call(&"is_present")) and not (k in [&"marta", &"rusk"]):
				in_here.append(k)
		if not in_here.is_empty():
			break
		await _frames(60)
	print("INFO in the room: ", in_here)
	print("INFO the hour: ", store.call(&"hour_of", store.get(&"tick")))
	if &"tobble" not in in_here and not in_here.is_empty():
		victim = in_here[0]
	var man := _npc(victim)
	if in_here.is_empty() or man == null:
		_ok("FE5", false, "one of the guests is in the room")
		return
	print("INFO he goes for ", victim)
	var vid := int(man.get(&"actor_id"))
	var said: Array = []
	b.connect(&"caption", func(t: String, _k: String) -> void: said.append(t))
	print("INFO to him: ", await _walk(man.global_position, 1.3))
	var t0 := -1.0
	var t := 0.0
	var watch_t := -1.0
	var rusk := _npc(&"rusk")
	var rusk_in := bool(rusk.call(&"is_present"))
	var swings := 0
	var dead_id := func() -> int:             # the others step in: whoever falls dead first is the dead man of this row
		for id: int in b.get(&"npcs"):
			if (int((store.get(&"persons") as Dictionary)[id].flags) & PeopleEnums.P_ALIVE) == 0:
				return id
		return 0
	while t < 60.0 and int(dead_id.call()) == 0:
		pc.actor.vitals.hp = pc.actor.vitals.max_hp      # (seven against one: the row asks what a killing does, not who wins)
		pc.actor.vitals.stamina = pc.actor.vitals.max_stamina
		if man.global_position.distance_to(pc.actor.global_position) > 1.6:
			await _walk(man.global_position, 1.2)
		_face(man.global_position)
		var id0 := pc.actor.fsm.swing_id
		await _click()
		swings += 1
		if swings <= 4:                   # what a click comes to, for whoever reads a red row
			print("INFO click %d: swing %d -> %d, state %s, %.2f m off, he sits %s, blade out %s, captured %s, who has the keys %s" % [swings, id0, pc.actor.fsm.swing_id, pc.actor.fsm.state,
				man.global_position.distance_to(pc.actor.global_position), man.get(&"mode"), pc.actor.get(&"drawn"), Input.mouse_mode, KeysOwner.of(pc).names()])
		for _i in 24:
			await physics_frame
		t += 0.6
	var dead := int(dead_id.call()) != 0
	print("INFO at the end of it: he is down %s, %s is down %s, hp %s" % [pc.actor.is_down(), victim, man.call(&"is_down"), man.get(&"vitals").get(&"hp")])
	if dead:
		vid = int(dead_id.call())
		victim = StringName((store.get(&"extra") as Dictionary)[vid].get("key", ""))
	_ok("FE5", dead, "he strikes a man dead by the mouse", {"swings": swings, "deeds": (b.get(&"deed_log") as Array).map(func(d: Dictionary) -> String: return "%s x%d" % [d.kind_name, (d.witnesses as Array).size()])})
	if not dead:
		return
	var now_in := bool(rusk.call(&"is_present"))
	print("INFO the watch: in the room before %s, in the instant of the killing %s" % [rusk_in, now_in])
	_ok("FE5", rusk_in or not now_in, "the watch is not there in the same instant", [rusk_in, now_in])
	t0 = 0.0
	while t0 < 25.0 and watch_t < 0.0:
		await physics_frame
		t0 += 1.0 / float(Engine.physics_ticks_per_second)
		if bool(rusk.call(&"is_present")):
			watch_t = t0
		if pc.actor.is_down():
			break
	_ok("FE5", watch_t >= 0.0, "the watch comes", watch_t)
	var idle: Array = []
	for id: int in b.get(&"npcs"):
		var n: Object = (b.get(&"npcs") as Dictionary)[id]
		if id != vid and bool(n.call(&"is_present")) and not bool(n.call(&"is_down")) and StringName(n.get(&"mode")) in [&"seat", &"stand"]:
			idle.append(store.call(&"first_name", id))
	_ok("FE5", idle.is_empty(), "nobody sits on beside the dead man", idle)
	print("INFO said: ", said)
	print("INFO horizon after: ", _horizon(), " he is down: ", pc.actor.is_down())

	await _key(KEY_F5)
	await _frames(30)
	print("INFO F5 inside: ", str(inn.get(&"last_quicksave_result")).left(300))
	var v := await _leave()
	var law := ValleyLaw.of(v.session)
	var price := law.bounty(0)
	var pid := v.session.deeds.person_of(0)
	var wanted := PeopleSim._arrester_of(v.session.deeds.store, pid)
	_ok("FE6", price >= 200 and wanted != 0, "outside: the price of a killing on his head and one of the watch after him", [price, wanted])
	await _key(KEY_F9)
	await _frames(240)
	v = _launcher().active_world as LivingValley
	law = ValleyLaw.of(v.session)
	print("INFO after F9: ", str(v.get(&"last_quickload_result")).left(200))
	_ok("FE7", law.bounty(0) == price, "loaded again: the charge stands", [price, law.bounty(0)])
	var again := await _enter()
	var there: Node3D = _npc(victim) if again else null
	var lies := there != null and bool(there.get(&"dead")) and bool(there.call(&"is_down"))       # the same evening: his body may still lie there
	_ok("FE7", again and (there == null or not bool(there.call(&"is_present")) or lies), "in again: he does not sit at his place", [again, there != null and bool(there.call(&"is_present")), lies])


func _end() -> void:
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("FIRST EVENING: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)
