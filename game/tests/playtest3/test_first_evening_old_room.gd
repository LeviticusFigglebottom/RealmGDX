extends SceneTree
## The first evening in the room behind the Flagon's door, by keys, from New Journey to the morning after a killing. Journeys begun before
## the town's own hall (29 December) still have that room; a new one has the hall, and test_first_evening_keys plays it there.
##   FE1  New Journey by the title's own buttons; the goal says to go into the Flagon; W and E take him in
##   FE2  E and the number keys talk through every row Marta has, her own scene's first; the line has moved on when
##        she has welcomed him (it said "be welcomed by Marta" for the whole evening)
##   FE3  the lens is set once for a conversation and not again while nobody has moved
##   FE4  the opening's own card never names nobody
##   FE5  a man struck down before the room: people shout, flee or fight, nobody sits on; the watch comes by the door, not
##        in the same instant
##   FE6  F5 inside; out by the door: the town has the charge and the price on his head
##   FE7  F9: the charge stands; in again: the dead man's seat is empty
##   godot --headless --path game --script res://tests/playtest3/test_first_evening_old_room.gd

const LJ := preload("res://tests/life/life_journey.gd")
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
	preload("res://tests/slice_ws2/test_flagon_door.gd").as_before()      # this suite plays the room behind the Flagon's door, as journeys begun before the hall have it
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


## Down at the middle of `body`, who lies there.
func _look_down(body: RigActor) -> void:
	var pc := inn.get(&"pc") as PlayerController
	var at := body.global_position
	for hb: Hurtbox in body._hurt_areas():
		if hb.zone == &"torso":
			at = hb.centre()
	_face(at)
	var eye := pc.actor.global_position + Vector3.UP * 1.5
	pc.cam_pitch = -atan2(eye.y - at.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))


## Where a spell of his has a free way to `to`: round `n`, a little over two metres off, no wood and no other guest between.
func _clear_line(a: RigActor, n: Node3D, to: Vector3) -> void:
	var space := a.get_world_3d().direct_space_state
	for ring: float in [2.4, 1.8]:
		for k in 16:
			var off := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0)
			var at := _free_beside(a, Vector3(n.global_position.x, a.global_position.y, n.global_position.z), off, ring)
			if Vector2(at.x - n.global_position.x, at.z - n.global_position.z).length() > ring + 0.8:
				continue
			var free := true
			for side: float in [-0.12, 0.0, 0.12]:
				var from := at + Vector3.UP * 1.4 + off.cross(Vector3.UP) * side
				var q := PhysicsRayQueryParameters3D.create(from, to, 1 | RigActor.ACTOR_LAYER, [a.get_rid(), (n as CollisionObject3D).get_rid()])
				free = free and space.intersect_ray(q).is_empty()
			if free:
				a.global_position = at
				return
	print("INFO nowhere has he a free way to ", n.get(&"key"))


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
	for i in 64:                       # his own distance first, then nearer, then farther: never into the wall
		var to: Vector3 = at + away.rotated(Vector3.UP, TAU / 16.0 * float((i % 16 + 1) >> 1) * (1.0 if i % 2 == 0 else -1.0)) * stop * [1.0, 0.8, 1.25, 1.5][i / 16]
		q.transform = Transform3D(Basis(), to + Vector3.UP * 0.95)
		if space.intersect_shape(q, 1).is_empty():
			print("INFO set down at turn %d" % i)
			return to
	print("INFO no free floor beside him: he stays where he is")
	return a.global_position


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
	for _i in 180:                     # he came down from the height he was set at while the talk opened, and the lens went after him (AU's trace, FE3)
		await physics_frame
		if a.is_on_floor():
			break
	await _frames(20)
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
	for _try in 6:                       # the watch may stop him on the way for the price on his head: he will not go quietly, and runs on
		if not how.begins_with("keys(interrupted"):
			break
		print("INFO stopped on his way: %s, card %s" % [how, str(p.card_text()).left(200)])
		if not LJ.press_card(v, "arrest:resist"):
			p.close_all()
		await _frames(10)
		how = await p.go(door, 0.9, true)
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
			print("INFO the lens went from %s to %s; speaking: %s at %s, he at %s; asked %s" % [last, at, panel.get(&"npc"), _npc(key).global_position, (inn.get(&"pc") as PlayerController).actor.global_position, asked.keys()])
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

	print("INFO inside: card '%s', horizon %s" % [_card(), _horizon()])
	var no_name: Array = []
	var m := await _talk(&"marta")
	print("INFO marta: ", m)
	for h: Dictionary in [_horizon()]:
		if String(h.title).begins_with(" ") or String(h.title).contains("Someone Here"):
			no_name.append(h)
	_ok("FE2", bool(m.open) and int(m.get("id", 0)) == int(_npc(&"marta").get(&"actor_id")) and bool(m.closed) and _card() == "", "E opens Marta's talk, the number keys go through it, Esc ends it", [m.how, m.get("asked", []), m.get("got", ""), m.get("escs", 0), m.get("closed", false)])
	var ln := OrientationLine.of((_launcher().get(&"_parked_valley") as LivingValley).session)
	_ok("FE2", ln.fact(0, "yes") == 1 and ln.current_step_id(0) == "aldric", "her own scene was gone through by its rows: he has heard of Wilkin and will go", [ln.facts(0), ln.current_step_id(0)])
	await _stuck_save()
	if inn != null and "room" in OS.get_cmdline_user_args():
		await _nobody_stares()
		if inn != null and not await _back_in():
			_ok("FE10", false, "read back, and in by the door again")
		await _evening_with(&"harl")
		await _burnt_planted()
		await _end()
		return
	if inn != null and "taken" in OS.get_cmdline_user_args():
		for planted: bool in [false, true]:
			if inn != null or await _back_from_the_cell():
				await _taken_from_here(planted)
		await _end()
		return
	if inn != null and "save" in OS.get_cmdline_user_args():
		((inn.get(&"pc") as PlayerController).actor).hit_taken.connect(func(info: Dictionary) -> void:
			var by: Variant = info.get("attacker")
			_hits.append("%s %.1f at frame %d" % [(by as Node).name if by is Node and is_instance_valid(by) else info.get("kind", "?"), float(info.get("damage", 0.0)), Engine.get_physics_frames()]))
		await _needed_here()
		if "wall" in OS.get_cmdline_user_args():
			await _in_the_wall()
		await _his_own_again()
		var me := (inn.get(&"pc") as PlayerController).actor          # (Rusk is after him for Marta, and rightly: struck down he is led out of the room, to the cell, and there is
		me.spared = func(_blow: Dictionary) -> bool:                  # nobody left here to cast. That is FE12's matter; in this part he keeps his feet)
			me.vitals.hp = me.vitals.max_hp
			return true
		await _burnt_here()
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


## Where `_walk` leaves him the bar may stand between them, or he in its wood: then he is put on her own side, on her floor, where a blade reaches.
func _on_her_side(a: RigActor, her: Node3D) -> String:
	var space := a.get_world_3d().direct_space_state
	var sh := CapsuleShape3D.new()
	sh.radius = 0.28
	sh.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.exclude = [a.get_rid()]
	q.collision_mask = a.collision_mask
	var good := func(at: Vector3) -> bool:
		q.transform = Transform3D(Basis(), at + Vector3.UP * 0.95)
		var up := Vector3.UP * 1.0
		return space.intersect_shape(q, 1).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(at + up, her.global_position + up, 1)).is_empty()
	var at := a.global_position
	if absf(at.y - her.global_position.y) < 0.3 and bool(good.call(at)):
		return "a free way"
	for ring: float in [1.2, 1.0, 1.4, 0.8]:
		for k in 24:
			var to := her.global_position + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24.0) * ring + Vector3.UP * 0.05
			if bool(good.call(to)):
				a.global_position = to
				a.velocity = Vector3.ZERO
				return "put on her side, %.1f m" % ring
	return "nowhere has he a free way to her"


## The first evening needs Marta: struck down, she lies there, and no further blow is her death (FE9).
func _needed_here() -> void:
	var her := _npc(&"marta")
	var pc := inn.get(&"pc") as PlayerController
	var alive := func() -> bool: return (int((_bubble().get(&"store") as Object).get(&"persons")[int(her.get(&"actor_id"))].flags) & PeopleEnums.P_ALIVE) != 0
	var said: Array = []
	_bubble().connect(&"caption", func(t: String, _k: String) -> void: said.append(t))
	print("INFO to Marta: ", await _walk(her.global_position, 1.3), ", ", _on_her_side(pc.actor, her), "; she is needed for '", her.get(&"needed"), "'")
	var down := false
	var over := 0
	for _i in 90:
		pc.actor.vitals.hp = pc.actor.vitals.max_hp
		pc.actor.vitals.stamina = pc.actor.vitals.max_stamina
		if her.global_position.distance_to(pc.actor.global_position) > 1.6:
			await _walk(her.global_position, 1.2)
			_on_her_side(pc.actor, her)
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


## With "save wall": he is set into the wall by Marta's bar four times, as this test did by mistake in a run whose casts then harmed nobody
## (30 December, a9322df5b5), and the fall net takes him out each time. What follows is asked of him after that.
func _in_the_wall() -> void:
	var pc := inn.get(&"pc") as PlayerController
	var net: Object = _bubble().get(&"net")
	for at: Vector3 in [Vector3(-1.17, 3.0, 4.87), Vector3(-1.17, 3.01, 4.87), Vector3(-0.98, 3.01, 5.1), Vector3(-1.17, 3.15, 4.87)]:
		var n0 := int(net.get(&"respawns"))
		pc.actor.global_position = at
		pc.actor.velocity = Vector3.ZERO
		await _click()
		for _i in 240:
			await physics_frame
			if int(net.get(&"respawns")) > n0:
				break
		print("INFO set into the wall at %s: caught %d times ('%s'), he is %s" % [at, int(net.get(&"respawns")) - n0, net.get(&"last_reason"), _how_he_is(pc)])
	_ok("FE13", int(net.get(&"respawns")) >= 4, "set into the wall the fall net takes him out", int(net.get(&"respawns")))


## FE13: after the fight over Marta nobody helps him: struck down or not, within 60 s he is on his feet by himself, or a page waits for his
## answer, and once it has it his legs and hands are his own.
func _his_own_again() -> void:
	var pc := inn.get(&"pc") as PlayerController
	for t in 30:
		if t % 3 == 0:
			print("INFO +%d s after Marta: %s" % [t * 2, _how_he_is(pc)])
		var panel := inn.get(&"panel") as DialoguePanel
		if panel != null and panel.visible:
			print("INFO a page is open to him: he answers it")
			_no_arrest()
		if t >= 6 and not pc.actor.is_down() and not pc.actor.yielded:
			break
		await _frames(120)
	var legs := await _legs(pc)
	_ok("FE13", legs > 0.5 and not pc.actor.is_down(), "after the fight over Marta he is his own man again", [legs, _how_he_is(pc)])


## FE11: somebody is killed where he sits at the table, by the bar and on the open floor, on three evenings. Within ten seconds one of the
## others has struck at the killer, or the watch bars the door; nobody who goes for him stands and stares, nobody sits or chats by the dead,
## and the next evening the room is itself again.
func _nobody_stares() -> void:
	for c: Array in [["at the table", &"odile"], ["by the bar", &"mags"], ["on the open floor", &"tobble"], ["PLANTED, no way round", &"odile"]]:
		if String(c[0]) != "at the table" and not await _back_in():      # (else the watch stops him on the next evening for the last one)
			_ok("FE11", false, "read back, and in by the door again", c[0])
			return
		var b := _bubble()
		var pc := inn.get(&"pc") as PlayerController
		var npcs: Dictionary = b.get(&"npcs")
		var chat: Array = []
		b.connect(&"bark_shown", func(_id: int, text: String, _p: int, _at: Vector3) -> void: chat.append(text))
		var man := await _evening_with(c[1])
		if man == null and String(c[0]) == "PLANTED, no way round":      # (nobody dies in this row: Harl or Brannoc will do, on this evening or the next)
			for _i in 3:
				for o: Node in npcs.values():
					if man == null and bool(o.call(&"is_present")) and not bool(o.call(&"is_down")) and not bool(o.get(&"young")) and o.get(&"key") != &"marta":
						man = o as Node3D
				if man != null:
					break
				await _evening_with(c[1])
		if man == null:
			_ok("FE11", false, "%s is in the room" % c[1])
			continue
		if String(c[0]).begins_with("PLANTED"):
			await _round_the_table()              # (nobody need die for it)
			continue
		if man.get(&"actor_id") != _npc(c[1]).get(&"actor_id"):
			print("INFO FE11 %s is not in this evening, it is %s" % [c[1], man.name])
		if String(c[0]) != "at the table" and String(c[0]) != "PLANTED, no way round":
			var door: Vector3 = b.get(&"door_at")
			var spot: Vector3 = (_npc(&"marta").global_position if c[1] == &"mags" else door).lerp(door if c[1] == &"mags" else man.global_position, 0.35)
			spot.y = man.global_position.y
			man.global_position = _free_beside(man as RigActor, spot, Vector3.FORWARD, 0.1 if c[1] == &"tobble" else 0.9)
			man.set(&"seat_pos", man.global_position)
			man.set(&"standing_post", true)
			man.call(&"_sit_down")
			await _frames(10)
		var id := int(man.get(&"actor_id"))
		var how := await _walk(man.global_position, 1.3)
		var n := 0
		while not bool(man.get(&"dead")) and n < 30:
			n += 1
			_whole(pc)
			for o: RigActor in npcs.values():            # HARNESS: who fights for them is put back a few steps, or their blows stagger him out of every cut
				if o != man and o.get(&"mode") == &"fight" and o.global_position.distance_to(pc.actor.global_position) < 2.6:
					var off := o.global_position - pc.actor.global_position
					o.global_position = _free_beside(o, pc.actor.global_position, Vector3(off.x, 0.0, off.z).normalized(), 3.2)
			(man.get(&"vitals") as Object).set(&"hp", minf(float((man.get(&"vitals") as Object).get(&"hp")), 2.0))
			if man.global_position.distance_to(pc.actor.global_position) > 1.5:
				await _walk(man.global_position, 1.2)
			_face(man.global_position)
			pc.cam_pitch = -0.9 if bool(man.call(&"is_down")) else 0.0
			_no_arrest()
			await _click()
			for _k in 24:
				await physics_frame
		if not bool(man.get(&"dead")):
			var g := root.gui_get_focus_owner()
			print("INFO FE11 it did not come to it: %s" % {"he": [ActionFSM.State.keys()[pc.actor.fsm.state], pc.actor.is_down(), pc.actor.yielded, pc.is_processing_unhandled_input()], "mouse": Input.mouse_mode,
				"focus": g.get_path() if g != null else "", "them": [man.name, man.get(&"mode"), man.call(&"is_down"), man.call(&"may_die"), man.get(&"finish_cuts")], "off_m": man.global_position.distance_to(pc.actor.global_position),
				"free": b.get(&"free") if &"free" in b else "", "others": npcs.values().filter(func(o: Node) -> bool: return bool(o.call(&"is_present"))).map(func(o: Node) -> String: return "%s %s" % [o.name, o.get(&"mode")])})
			_ok("FE11", false, "%s is dead %s" % [c[1], c[0]], [how, n])
			continue
		chat.clear()
		var struck := -1.0
		var barred := -1.0
		var stare := {}
		var was := {}
		var sat: Array = []
		var came := {}          # who fights: since when, from how far, by him when
		for k in 60 * 25:
			_whole(pc)
			await physics_frame
			var t := k / 60.0
			for i: int in npcs:
				var o := npcs[i] as RigActor
				if i == id or not bool(o.call(&"is_present")) or o.is_down():
					continue
				var off := Vector2(o.global_position.x - pc.actor.global_position.x, o.global_position.z - pc.actor.global_position.z).length()
				if o.get(&"mode") == &"fight":
					if not came.has(o.name):
						came[o.name] = [snappedf(t, 0.1), snappedf(off, 0.1)]
					elif off < 2.0 and (came[o.name] as Array).size() == 2:
						(came[o.name] as Array).append(snappedf(t, 0.1))
					if off < 2.0 and o.fsm.is_attack() and struck < 0.0:
						struck = t
					var still: bool = off > 1.9 and o.global_position.distance_to(was.get(i, Vector3.INF)) < 0.004
					stare[i] = float(stare.get(i, 0.0)) + 1.0 / 60.0 if still else minf(float(stare.get(i, 0.0)), 0.0)
					stare["most"] = maxf(float(stare.get("most", 0.0)), float(stare[i]))
				if o.get(&"mode") == &"hold" and o.global_position.distance_to(b.get(&"door_at")) < 1.0 and barred < 0.0:
					barred = t
				was[i] = o.global_position
				if t > 5.0 and o.get(&"mode") == &"seat" and not (o.name in sat):
					sat.append(o.name)
		var first := struck if barred < 0.0 else (barred if struck < 0.0 else minf(struck, barred))
		var acts: Array = npcs.values().filter(func(o: Node) -> bool: return bool(o.call(&"is_present"))).map(func(o: Node) -> String: return "%s %s" % [o.name, o.get(&"mode")])
		var row := {"struck_s": struck, "barred_s": barred, "stared_s": snappedf(float(stare.get("most", 0.0)), 0.1), "came": came, "sat": sat, "said": chat, "they": acts}
		_ok("FE11", first >= 0.0 and first <= 10.0 and float(stare.get("most", 0.0)) < 4.0, "a killing %s: within ten seconds he is struck at or the door is barred, and nobody stands and stares" % c[0], row)
		_ok("FE11", sat.is_empty() and not chat.any(func(t: String) -> bool: return t.contains("knot")), "nobody sits down or chats by the dead", [sat, chat])


func _back_from_the_cell() -> bool:
	await _key(KEY_ESCAPE)
	await _key(KEY_F9)
	await _frames(240)
	return await _enter()


## FE12: he kills one of them, and whoever goes for him strikes him down: he does not get up free in the same room. He comes to in the
## town's cell, judged, and has paid.
func _taken_from_here(planted: bool) -> void:
	var b := _bubble()
	var pc := inn.get(&"pc") as PlayerController
	var man := await _evening_with(&"odile")
	if man == null:
		_ok("FE12", false, "a guest is in the room")
		return
	const Bubble := preload("res://scenes/inn/inn_bubble.gd")
	Bubble.planted_goes_free = planted
	var how := await _walk(man.global_position, 1.3)
	for _n in 30:
		if bool(man.get(&"dead")):
			break
		_whole(pc)
		(man.get(&"vitals") as Object).set(&"hp", minf(float((man.get(&"vitals") as Object).get(&"hp")), 2.0))
		if man.global_position.distance_to(pc.actor.global_position) > 1.5:
			await _walk(man.global_position, 1.2)
		_face(man.global_position)
		pc.cam_pitch = -0.9 if bool(man.call(&"is_down")) else 0.0
		_no_arrest()
		await _click()
		for _k in 24:
			await physics_frame
	var killed := bool(man.get(&"dead"))
	for _i in 60 * 40:
		await physics_frame
		if pc.actor.is_down():
			break
		pc.actor.vitals.hp = minf(pc.actor.vitals.hp, 1.0)
	var fell := pc.actor.is_down()
	for _i in 60 * 60:
		await process_frame
		if _launcher().active_world is LivingValley or (planted and not pc.actor.is_down()):
			break
	b = null
	await _frames(120)
	Bubble.planted_goes_free = false
	var v := _launcher().active_world as LivingValley
	if planted:
		_ok("FE12", fell and v == null, "PLANTED: he gets up in the same room and is free", [killed, fell, how])
		return
	inn = null if v != null else inn
	if v == null:
		_ok("FE12", false, "he is carried out to the cell", [killed, fell, how])
		return
	var law := ValleyLaw.of(v.session)
	var pl := ValleyLawLife.of(v).places(v)
	var p := v.player_actor.global_position
	_ok("FE12", killed and fell and law.serving(0) and Vector2(p.x - (pl.cell as Vector3).x, p.z - (pl.cell as Vector3).z).length() < 3.0 and not v.player_actor.is_down(),
		"struck down after a killing in her room he comes to in the town's cell", [killed, fell, law.sentence(0) if law.serving(0) else {}, ValleyLawLife.of(v).card_kind(), law.purse(0)])


## One of them who goes for him, with a table between: led round it he is by him in a few seconds, walking straight at him (PLANTED) he is not.
func _round_the_table() -> void:
	var b := _bubble()
	var pc := inn.get(&"pc") as PlayerController
	var ways := b.get(&"ways") as RoomWay
	var man: RigActor = null
	for n: RigActor in (b.get(&"npcs") as Dictionary).values():
		if bool(n.call(&"is_present")) and not n.is_down() and bool(b.call(&"_fences", n)):
			man = n
	if man == null:                      # HARNESS: this evening has nobody of that kind; one of them is given the heart for it
		for n: RigActor in (b.get(&"npcs") as Dictionary).values():
			if bool(n.call(&"is_present")) and not n.is_down() and not bool(n.get(&"young")) and n.get(&"key") != &"marta":
				man = n
		if man != null:
			man.set(&"retaliate", true)
			print("INFO %s is given the heart to fight" % man.name)
	if man == null:
		_ok("FE11", false, "somebody who fights is in the room")
		return
	for _i in 600:
		if ways.ready():
			break
		await physics_frame
	var spots: Array = []
	for n: Node3D in (b.get(&"npcs") as Dictionary).values():
		var seat: Vector3 = n.get(&"seat_pos")
		if seat != Vector3.ZERO:
			for way: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
				spots.append(_free_beside(pc.actor, Vector3(seat.x, pc.actor.global_position.y, seat.z), way, 0.8))
	var from := Vector3.INF
	var to := Vector3.INF
	var most := 1.3
	for p: Vector3 in spots:
		for q: Vector3 in spots:
			var off := p.distance_to(q)
			if off < 3.0 or off > 6.0:            # (nearer a sword reaches over the table)
				continue
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, q + Vector3.UP * 0.5, 1)
			if pc.actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue                          # nothing stands between
			var w := ways.way(p, q)
			var long := 0.0
			for i in range(1, w.size()):
				long += w[i - 1].distance_to(w[i])
			if long <= 9.0 and w.size() > 2 and w[-1].distance_to(q) < 0.5 and long / off > most:       # (he has ten seconds, at a walk)
				most = long / off
				from = p
				to = q
	if from == Vector3.INF:
		_ok("FE11", false, "two places with a table between", spots.size())
		return
	for planted: bool in [true, false]:
		RoomWay.planted_none = planted
		for n: RigActor in (b.get(&"npcs") as Dictionary).values():      # him alone
			if n != man and n.get(&"mode") == &"fight":
				n.call(&"leave_or_hold")
		pc.actor.global_position = to
		pc.actor.velocity = Vector3.ZERO
		man.global_position = from
		man.velocity = Vector3.ZERO
		man.call(&"engage", pc.actor, 60.0)
		var by := -1.0
		for k in 60 * 10:
			_whole(pc)
			pc.actor.global_position = Vector3(to.x, pc.actor.global_position.y, to.z)
			await physics_frame
			if by < 0.0 and man.fsm.is_attack() and Vector2(man.global_position.x - to.x, man.global_position.z - to.z).length() < 2.0:
				by = k / 60.0
		var how := {"who": man.name, "off_m": snappedf(from.distance_to(to), 0.1), "way_is_longer": snappedf(most, 0.01), "strikes_at_s": by, "ends_at_m": snappedf(man.global_position.distance_to(to), 0.1)}
		if planted:
			_ok("FE11", by < 0.0, "PLANTED: straight at him, the table holds him off for ten seconds", how)
		else:
			_ok("FE11", by >= 0.0 and by < 10.0, "a table between them: he comes round it and strikes", how)
	RoomWay.planted_none = false


## Out, the journey as it was saved in her room by day (_stuck_save), and in by the door.
func _back_in() -> bool:
	var v := await _leave()
	for _try in 4:                       # (F9 waits while a page is open, and outside the watch may be at him before the key)
		if _try > 0 and ValleyLaw.of(v.session).bounty(0) == 0:      # (the journey read back knows no killing)
			break
		if _try > 0:
			print("INFO F9 was not taken, he closes the page first: ", v._is_any_modal_open())
			await _key(KEY_ESCAPE)
		await _key(KEY_F9)
		await _frames(240)
		v = _launcher().active_world as LivingValley
	return await _enter()


## The watch in the room stops him for the first blow already: he will not go quietly.
func _no_arrest() -> void:
	var panel := inn.get(&"panel") as DialoguePanel
	if panel == null or not panel.visible:
		return
	var b := _bubble()
	var rusk := int((b.get(&"store") as Object).call(&"person_by_key", &"rusk"))
	(b.get(&"dialogue") as Object).call(&"choose", int(inn.get(&"pc").get(&"actor").get(&"actor_id")), rusk, "resist")
	panel.call(&"close")


var _landed: Array = []    # where his casts came down, and on whom
var _hits: Array = []      # who struck him, with what, when


## What holds him, if anything does: nothing here is put right, only said.
func _how_he_is(pc: PlayerController) -> Dictionary:
	var a := pc.actor
	var b := _bubble()
	var ko := KeysOwner.of(pc)
	var panel := inn.get(&"panel") as DialoguePanel
	return {"state": ActionFSM.State.keys()[a.fsm.state], "down_s": snappedf(a.downed_t, 0.1), "yielded": a.yielded, "sitting": a.sitting, "bench": a.bench != null, "dead": a.dead,
		"input": pc.input_enabled, "keys_held_by": ko.names() if ko != null else [], "page": panel != null and panel.visible, "paused": paused, "hp": snappedf(a.vitals.hp, 0.1),
		"at": a.global_position.snappedf(0.1), "in_wall": a.test_move(a.global_transform, Vector3(0.05, 0.0, 0.0)) and a.test_move(a.global_transform, Vector3(-0.05, 0.0, 0.0)),
		"fight": (b.get(&"npcs") as Dictionary).values().filter(func(o: Node) -> bool: return o.get(&"mode") == &"fight").map(func(o: Node) -> String: return "%s %.1f m" % [o.name, (o as Node3D).global_position.distance_to(a.global_position)]),
		"taken": b.get(&"_taken"), "last_hits": _hits.slice(-3),
		"last_harm": (b.get(&"damage_log") as Array).filter(func(h: Dictionary) -> bool: return int(h.id) == a.actor_id).slice(-2), "his_id": a.actor_id}


## Half a second of W each way: how far his own legs carry him.
func _legs(pc: PlayerController) -> float:
	var most := 0.0
	for k in 4:
		var from := pc.actor.global_position
		pc.cam_yaw = k * PI * 0.5
		Input.action_press(&"move_forward")
		for _i in 30:
			await physics_frame
		Input.action_release(&"move_forward")
		most = maxf(most, pc.actor.global_position.distance_to(from))
	return snappedf(most, 0.01)


func _whole(pc: PlayerController) -> void:
	pc.actor.vitals.hp = pc.actor.vitals.max_hp
	pc.actor.vitals.stamina = pc.actor.vitals.max_stamina


## The next evening, everybody else in the room.
func _evening_with(key: StringName) -> Node3D:
	var b := _bubble()
	var st := b.get(&"store") as Object
	var pc := inn.get(&"pc") as PlayerController
	(b.get(&"_fetching") as Dictionary).clear()
	for _i in 60:
		b.call(&"advance_minutes", 30)
		_whole(pc)
		if pc.actor.is_down():
			pc.actor.get_up(1.0)
		await _frames(3)
		if int(st.call(&"hour_of", st.get(&"tick"))) == 19:
			break
	for _i in 60:
		await _frames(30)
		_whole(pc)
		var n := _npc(key)
		if bool(n.call(&"is_present")) and n.get(&"mode") in [&"seat", &"stand"]:
			var foes: Array = (b.get(&"npcs") as Dictionary).values().filter(func(o: Node) -> bool: return o.get(&"mode") == &"fight")
			for o: Node in foes:
				o.set(&"foe", null)
			return n
	for o: Node in (b.get(&"npcs") as Dictionary).values():         # that one is out tonight: another grown guest
		if bool(o.call(&"is_present")) and bool(o.call(&"may_die")) and not (o.get(&"key") in [&"marta", &"rusk", &"harl", &"brannoc"]) and o.get(&"mode") in [&"seat", &"stand"]:
			return o as Node3D
	return null


## FE10: flame and storm on Marta, on Pip and on one of the grown guests, at the end of their strength and lying there. Nobody is dead in the
## journey's books who gets up again, and nobody who must live is dead at all.
func _burnt_here() -> void:
	var b := _bubble()
	var st := b.get(&"store") as Object
	var pc := inn.get(&"pc") as PlayerController
	while int(st.call(&"hour_of", st.get(&"tick"))) < 19:
		b.call(&"advance_minutes", 30)
		await _frames(4)
	for _i in 120:
		await _frames(30)
		if bool(_npc(&"pip").call(&"is_present")) and bool(_npc(&"harl").call(&"is_present")):
			break
	(b.get(&"magic") as MagicSystem).impact.connect(func(_by: int, _spell: String, point: Vector3, who: int, _sub: String) -> void: _landed.append([point.snappedf(0.1), who]))
	var casts := 0
	var unseen := 0
	for key: StringName in [&"marta", &"pip", &"harl"]:
		var n := _npc(key)
		var id := int(n.get(&"actor_id"))
		if not bool(n.call(&"is_present")):
			_ok("FE10", false, "%s is in the room" % key)
			continue
		for spell: String in ["ember_dart", "lightning"]:
			if bool(n.call(&"is_down")):
				n.call(&"get_up", 1.0)
			var harm0 := (b.get(&"damage_log") as Array).size()
			var log0 := (b.get(&"deed_log") as Array).size()
			for _c in 4:
				var how := _how_he_is(pc)
				_whole(pc)
				var no0 := (b.get(&"refusals") as Array).size()
				_landed.clear()
				var w: Dictionary = (b.get(&"magic") as MagicSystem).will_of(pc.actor.actor_id)
				w["cur"] = float(w["max"])
				await _walk(n.global_position, 2.5)
				_clear_line(pc.actor, n, n.global_position + Vector3.UP * (0.3 if bool(n.call(&"is_down")) else 1.1))
				await _frames(3)
				_face(n.global_position)
				if not bool(n.call(&"is_down")):
					n.get(&"vitals").set(&"hp", 0.5)
				inn.call(&"send", &"cast", {"spell": spell, "point": n.global_position + Vector3.UP * (0.3 if bool(n.call(&"is_down")) else 1.1)})
				var took: Array = await _comes_down()
				unseen += int(_seen[0] == 0 or _seen[1] == 0)
				casts += 1
				if not _landed.any(func(l: Array) -> bool: return int(l[1]) == id):
					print("INFO %s missed %s, who is at %s, %s, %.1f m from him; refused %s; it met %s; [begun, let go, seconds of the room, still in his hand, still flying] %s; before it he was %s" % [spell, key, n.global_position.snappedf(0.1), n.get(&"mode"), n.global_position.distance_to(pc.actor.global_position),
						(b.get(&"refusals") as Array).slice(no0), _landed, took, how])
			var harm: Array = (b.get(&"damage_log") as Array).slice(harm0).filter(func(h: Dictionary) -> bool: return int(h.id) == id)
			var alive := (int((st.get(&"persons") as Dictionary)[id].flags) & PeopleEnums.P_ALIVE) != 0
			var kills := (b.get(&"deed_log") as Array).slice(log0).filter(func(d: Dictionary) -> bool: return String(d.kind_name) == "Kill" and id in (d.targets as Array)).size()
			_ok("FE10", not harm.is_empty(), "%s reaches %s" % [spell, key], [harm.size(), n.call(&"is_down")])
			_ok("FE10", alive != bool(n.get(&"dead")) and kills == int(not alive) and (alive or key == &"harl"), "%s on %s: dead in the books only who is dead on the floor, and never who must live" % [spell, key],
				{"alive": alive, "dead": n.get(&"dead"), "down": n.call(&"is_down"), "kills": kills})
	print("INFO wrongly in or out of the matter book, and mended: ", b.get(&"book_mended"))
	var hid := int(_npc(&"harl").get(&"actor_id"))
	for planted: bool in [true, false]:
		b.get_script().set(&"planted_out_of_book", planted)
		((b.get(&"mactors") as Object).call(&"unregister", hid))
		for _i in 6:
			await physics_frame
		_ok("FE10", ((b.get(&"mactors") as Object).get(&"bodies") as Dictionary).has(hid) != planted, "%swho stands in the room can be reached by fire and spell, however they came in" % ("PLANTED, not so: " if planted else ""), planted)
	_ok("FE10", casts > 0 and unseen == 0, "every spell he cast is seen to fly and to burst where it came down", [casts, unseen])
	await _burnt_planted()


## Waits by the room's own clock until his spell has come down, at most four seconds of it: eighty pictures were less than its windup
## whenever the pictures ran fast, and the next one was begun before this one had left his hand.
var _seen := [0, 0]                # of the last spell: seen flying, its flash where it came down
func _comes_down() -> Array:
	var m := _bubble().get(&"magic") as MagicSystem
	_landed.clear()
	var seen := [0, 0]
	var began := func(_a: int, _s: String, _t: float) -> void: seen[0] += 1
	var let_go := func(_a: int, _s: String, _o: Vector3, _d: Vector3) -> void: seen[1] += 1
	m.cast_started.connect(began)
	m.cast_released.connect(let_go)
	var t0 := float(m.get(&"_time"))
	_seen = [0, 0]
	var view := inn.get(&"mview") as Node3D
	var old: Array = (view.get(&"_bolts") as Dictionary).keys()
	for _i in 1200:
		await physics_frame
		_seen[0] = maxi(_seen[0], (view.get(&"_bolts") as Dictionary).keys().filter(func(k: Variant) -> bool: return not k in old).size())
		if not _landed.is_empty() or float(m.get(&"_time")) - t0 > 4.0:
			break
	for _i in 20:
		_seen[1] = maxi(_seen[1], view.find_children("*", "OmniLight3D", false, false).filter(func(l: Node) -> bool:
			return (l as OmniLight3D).light_energy > 0.5 and _landed.any(func(at: Array) -> bool: return (l as OmniLight3D).position.distance_to(at[0]) < 0.15)).size())
		await physics_frame
	m.cast_started.disconnect(began)
	m.cast_released.disconnect(let_go)
	return [seen[0], seen[1], snappedf(float(m.get(&"_time")) - t0, 0.01), m.casts.size(), m.bolts.size()]


## As it was until 29 December: his flame fells Harl, who lies there, and the book has him dead.
func _burnt_planted() -> void:
	var b := _bubble()
	var pc := inn.get(&"pc") as PlayerController
	var h := _npc(&"harl")
	var hid := int(h.get(&"actor_id"))
	if bool(h.call(&"is_down")):
		h.call(&"get_up", 1.0)
	b.get_script().set(&"planted_lying_is_dead", true)
	var m := b.get(&"magic") as MagicSystem          # PLANTED too: as it was until 30 December, nothing of a spell is drawn in this room
	var drawn: Array = []
	for sig: Signal in [m.bolt_moved, m.impact, m.tell]:
		for c: Dictionary in sig.get_connections():
			if (c["callable"] as Callable).get_object() == inn.get(&"mview"):
				drawn.append([sig, c["callable"]])
				sig.disconnect(c["callable"])
	var dark: Array = []
	for _c in 4:
		if bool(h.call(&"is_down")):
			break
		_whole(pc)
		print("INFO before the cast at Harl: %s" % _how_he_is(pc))
		var w: Dictionary = (b.get(&"magic") as MagicSystem).will_of(pc.actor.actor_id)
		w["cur"] = float(w["max"])
		await _walk(h.global_position, 2.5)
		_face(h.global_position)
		h.get(&"vitals").set(&"hp", 0.5)
		inn.call(&"send", &"cast", {"spell": "ember_dart", "point": h.global_position + Vector3.UP * 1.1})
		await _comes_down()
		dark.append(_seen.duplicate())
	b.get_script().set(&"planted_lying_is_dead", false)
	for d: Array in drawn:
		(d[0] as Signal).connect(d[1])
	_ok("FE10", drawn.size() == 3 and dark.size() > 0 and dark.all(func(x: Array) -> bool: return x == [0, 0]), "PLANTED: without that he sees nothing of his spell", [drawn.size(), dark])
	var alive := (int(((b.get(&"store") as Object).get(&"persons") as Dictionary)[hid].flags) & PeopleEnums.P_ALIVE) != 0
	_ok("FE10", not alive and not bool(h.get(&"dead")), "PLANTED: before the cure his flame had Harl dead in the book, who only lies there", [alive, h.get(&"dead")])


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
	_ok("FE8", line.marta_knows(0) == OrientationLine.MARTA_KNOWS and line.current_step_id(0) == "aldric", "saved in her room after her talk, the journey goes on from there when it is loaded",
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
		if bool(man.call(&"is_down")):    # with others at him a cut is for one who lies there only when he looks down at them
			_look_down(man as RigActor)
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
	law.answer_all(0)          # (he is wanted out here, and whether the watch stops him before the door hangs on how fast the box is: this row is about the room)
	p.close_all()
	var again := await _enter()
	var there: Node3D = _npc(victim) if again else null
	var lies := there != null and bool(there.get(&"dead")) and bool(there.call(&"is_down"))       # the same evening: his body may still lie there
	_ok("FE7", again and (there == null or not bool(there.call(&"is_present")) or lies), "in again: he does not sit at his place", [again, there != null and bool(there.call(&"is_present")), lies])


func _end() -> void:
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("FIRST EVENING: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)
