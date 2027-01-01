extends "res://tests/playtest3/test_first_evening_hall.gd"
## The first evening as a new player plays it, by keys and the mouse's button, in the hall a new journey has, from New Journey to a
## killing and the load after it. (Until 1 January this suite played the old room behind the door: test_first_evening_old_room.)
##   FE1  New Journey by the title's own buttons; the goal says to go into the Flagon; W alone takes him in, in the same valley
##   FE2  E and the number keys talk through Marta's own scene; the line has moved on, and nobody sends him to her again
##   FE8  saved by F5 after her talk and read back by F9, the journey goes on from there
##   FE3  in the evening E opens the talk of whom the prompt names, two more guests, every row once by its number key; the lens is set
##        once for a conversation and not again while nobody has moved. PLANTED: a lens set anew is counted (the lens only with a window:
##        without one nobody is drawn and there is no picture to set)
##   FE4  no goal, prompt, line or card names nobody
##   FE5  a guest struck dead by the mouse: the watch is not there in the same instant but is sent for or comes, nobody sits on
##   FE6  F5; out by the door on his own feet: the town has the charge and the price on his head
##   FE7  F9: the charge stands; in again by the door: the dead man does not sit at his place
## HARNESS: his own life and breath are kept whole while he strikes (the row asks what a killing does, not who wins).
##   godot --headless --path game --script res://tests/playtest3/test_first_evening_keys.gd

const PeopleE := preload("res://people/people_enums.gd")
const MARTA := "marta_quillfeather"


func _res() -> ValleyResidents:
	return p.v.ai_director.residents


## Whoever of the grown sits or stands in the hall, Marta and the watch apart, the nearest to him first.
func _guests() -> Array:
	var me: Vector3 = p.v.player_actor.global_position
	var tf: TownFighters = p.v.town_fighters()
	var out: Array = _res().agents.filter(func(a: ValleyResidents.Agent) -> bool:
		return (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.age == "adult" and a.key != MARTA and not tf._is_guard(a)
			and bool(p.v.world.landscape.call(&"in_tavern", a.pos)) and _alive(a.key)))
	out.sort_custom(func(a: ValleyResidents.Agent, b: ValleyResidents.Agent) -> bool: return a.pos.distance_to(me) < b.pos.distance_to(me))
	return out


func _alive(key: String) -> bool:
	var pid := int(p.v.session.deeds.person_by_key(key))
	return pid == 0 or (int(p.v.session.deeds.store.persons[pid].flags) & PeopleE.P_ALIVE) != 0


func _clock() -> int:
	return posmod(ValleyOrientation.visible_minute(p.v), 1440)


## The row of the bar's card by its number key.
func _row(id: String) -> void:
	await p.frames(30)
	await p.key(str(Array(ValleyRest.of(p.v).choice_ids()).find(id) + 1))
	await p.frames(40)


## By day the guests are out: he waits in the common room, by the card at the bar's end, until they have come in.
func _until_evening() -> void:
	for _k in 6:
		if _clock() >= 18 * 60 or _clock() < 5 * 60:
			break
		await p.go(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4, false)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		await p.frames(50)
		await p.key("E")
		await p.frames(20)
		var ids := Array(ValleyRest.of(p.v).choice_ids()) if ValleyRest.of(p.v).card_open() else []
		print("INFO at the bar at %02d:%02d: '%s', the card %s" % [_clock() / 60, _clock() % 60, p.hud_prompt(), ids])
		if ids.has("wait_dusk"):
			await _row("wait_dusk")
		elif ids.has("wait_hour"):
			await _row("wait_hour")
		await p.close_all()
	await _until("two guests in the hall in the evening", func() -> bool: return _guests().size() >= 2, 120.0)


## E at `a`, then every row once by its number key; what was said, and how often the lens was set anew while neither of them moved.
## `plant`: the lens is set elsewhere once, as it was before the cure; that has to be counted.
func _talk_through(a: ValleyResidents.Agent, plant := false) -> Dictionary:
	var out := {"open": false, "shots": 0, "said": [], "asked": [], "by_himself": false}
	var t := ValleyTalk.of(p.v)
	for _try in 4:
		out["how"] = await p.go(a.pos, 1.5, false)
		p.look_at(a.pos)
		await p.frames(45)                   # (he stops before them: first_hour.json stands_s)
		if t.is_open():
			out.by_himself = t.talking_key == a.key      # who has something to say to him begins by himself (Ser Aldric, of the crag)
		else:
			out["named"] = p.hud_prompt()
			await p.key("E")
			await p.frames(40)
		if t.is_open() and t.talking_key == a.key:
			break
		out["got"] = [t.talking_key if t.is_open() else "", p.panel()]
		await p.close_all()                  # somebody else had something to say first, or stood between
		await p.frames(60)
	out.open = t.is_open() and t.talking_key == a.key
	if not out.open:
		return out
	out["named_them"] = String(out.get("named", "")).contains(a.speaker.get_slice(" ", 0))
	var was := {}
	var asked := {}
	for turn in 24:
		await p.frames(20)
		if not t.is_open():
			break
		var at: Vector3 = (t.get(&"shot") as Dictionary).get("at", Vector3.INF)
		if plant and turn % 2 == 1:
			at += Vector3(0.4, 0.0, 0.0)
		var now := {"lens": at, "he": p.v.player_actor.global_position, "they": a.pos}
		out["lens_seen"] = int(out.get("lens_seen", 0)) + int(at.is_finite())
		if not was.is_empty() and (was.lens as Vector3).is_finite() and at.is_finite() and at.distance_to(was.lens) > 0.05 \
				and (now.he as Vector3).distance_to(was.he) < 0.05 and (now.they as Vector3).distance_to(was.they) < 0.05:
			out.shots += 1
			print("INFO the lens went from %s to %s while %s speaks; asked %s" % [was.lens, at, a.key, asked.keys()])
		was = now
		out.said.append(str(t.panel.get(&"_text").text).left(160))
		var rows := _rows(t)
		var pick := -1
		for i in mini(9, rows.size()):
			var id := String(rows[i])
			if asked.has(id) or id in ["farewell", FlagonRoom.TAKE] or id.begins_with("attitude:") or id.contains("threat"):
				continue
			pick = i
			asked[id] = true
			break
		if pick < 0:
			break
		await p.key(str(pick + 1))
	out.asked = asked.keys()
	for _i in 4:
		if not t.is_open():
			break
		await p.key("ESC")
		await p.frames(20)
	out["closed"] = not t.is_open()
	await p.close_all()
	return out


## Every word that stood on the screen so far: goals, prompts, lines.
func _nobody_named() -> Array:
	var all: Array = p.goal_log.map(func(g: Dictionary) -> String: return String(g["text"]))
	all.append_array(p.prompts_seen.keys())
	all.append_array(p.toast_seen.keys())
	return all.filter(_names_nobody)


static func _names_nobody(line: String) -> bool:
	var s := line.replace("   [@", " [@")           # (two keys on one line stand three spaces apart)
	return s.begins_with(" ") or s.contains("Someone Here") or s.contains("  ") or s.contains("{") or s.contains("<null>") or s.begins_with(": ") or s.contains("with .")


## Down at the middle of whoever lies there, or at the breast of whoever stands.
func _aim(a: ValleyResidents.Agent) -> Vector3:
	var at: Vector3 = a.pos
	var h := 1.1
	var f: Dictionary = (p.v.town_fighters() as TownFighters).row_of(a.key).get("f", {})
	if f.get("actor") is RigActor and String(f.get("state", "")) == "floored":
		h = 0.2
		for hb: Hurtbox in (f["actor"] as RigActor)._hurt_areas():
			if hb.zone == &"torso":
				at = Vector3(hb.centre().x, a.pos.y, hb.centre().z)
	p.look_at(at)
	var eye: Vector3 = p.v.player_actor.global_position + Vector3.UP * 1.5
	p.v.player_ctrl.cam_pitch = -atan2(eye.y - (at.y + h), maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))
	return at


## Out by the door on his own feet, as one who knows the room: to the middle of it, to the door's line, out. "keys" when W did it all.
func _out(door: Vector3, od: Vector3) -> String:
	var e := FlagonDoor.of(p.v).entry()
	var how := "keys"
	for to: Vector3 in [e["room_center"], door - od * 2.2, door + od * 2.5]:
		for _try in 4:                     # the watch's card, or somebody in the way, stops him: he goes on
			var left: float = await p.walk_keys(to, 0.6, 15.0, true)
			if left <= 1.1:
				break
			if p.panel() == "":            # a table, a guest: a step to the side and on
				var side: Vector3 = (to - p.v.player_actor.global_position).cross(Vector3.UP).normalized() * (1.0 if _try % 2 == 0 else -1.0)
				await p.walk_keys(p.v.player_actor.global_position + side * 1.5, 0.3, 1.2, false)
			await _no_arrest()
		p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
	if _in_hall():
		how = "not out: %s" % p.v.player_actor.global_position.snappedf(0.1)
	return how


## The watch's card holds his hands: he will not go quietly, by its own button.
func _no_arrest() -> void:
	if Array(p.card_ids()).has("arrest:resist"):
		await p.press_card("arrest:resist")
	elif p.panel() != "":
		await p.close_all()


func _strike_dead(a: ValleyResidents.Agent) -> Dictionary:
	var out := {"clicks": 0, "dead": "", "sides": 0}
	var missed := 0
	var there := _guests().map(func(g: ValleyResidents.Agent) -> String: return g.key)
	var t0: float = p.sim_s
	while p.sim_s - t0 < 90.0 and out.dead == "":
		p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
		p.v.player_actor.vitals.stamina = p.v.player_actor.vitals.max_stamina
		await _no_arrest()
		var at := _aim(a)
		var me: Vector3 = p.v.player_actor.global_position
		if missed >= 2:                       # a post, a bench or the table's edge takes the blade: round to another side of them, as anyone would
			missed = 0
			out.sides = int(out.sides) + 1
			var off := Vector3(me.x - at.x, 0.0, me.z - at.z).normalized().rotated(Vector3.UP, TAU * 0.23 * int(out.sides))
			await p.walk_keys(at + off * 1.0, 0.25, 2.5, false)
			at = _aim(a)
		elif Vector2(at.x - me.x, at.z - me.z).length() > 1.35:
			await p.walk_keys(at, 1.05, 2.5, false)
			at = _aim(a)
		var far := Vector2(at.x - p.v.player_actor.global_position.x, at.z - p.v.player_actor.global_position.z).length()
		await p.click_left()
		out.clicks = int(out.clicks) + 1
		for _i in 40:
			await physics_frame
			p.observe()
			if p.v.player_actor.fsm.state == ActionFSM.State.IDLE:
				break
		missed = 0 if bool(p.v.last_melee_swing.get("hit", false)) else missed + 1
		var row: Dictionary = (p.v.town_fighters() as TownFighters).row_of(a.key)
		print("INFO click %d at %.1f s: %s %.2f m off, %s, hp %s; it met %s; %d are in it" % [out.clicks, p.sim_s - t0, a.key, far, row.get("f", {}).get("state", "no fight"), row.get("f", {}).get("hp", "-"),
			str({"hit": p.v.last_melee_swing.get("hit"), "whom": p.v.last_melee_swing.get("target_id", p.v.last_melee_swing.get("targets"))}).left(120), (p.v.town_fighters() as TownFighters).rows.size()])
		for key: String in there:             # the others step in: whoever falls dead first is the dead man of this row
			if not _alive(key):
				out.dead = key
	return out


func _go() -> void:
	if not await _begin():
		return
	var goal := String(p.v.hud.goal_text())
	var valley_id: int = p.v.get_instance_id()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var way := await _along_the_street(door + od * 2.0)
	p.look_at(door)
	var way_in: String = await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 2.0)
	_ok("FE1", goal.contains("Flagon") and way == "keys" and way_in == "keys" and FlagonDoor.of(p.v).own_hall() and p.v.get_instance_id() == valley_id,
		"from New Journey into the town's own hall by W", [goal, way, way_in])

	if "part=killing" in OS.get_cmdline_user_args():       # that part alone, for whoever mends it
		await _talk_with(MARTA, ["who", "go"], "marta")
		await _until_evening()
		await _killing(door, od)
		quit(1 if _fails > 0 else 0)
		return
	var late := WilkinLine.is_late(posmod(p.tick(), 1440))
	var m := await _talk_with(MARTA, ["who", "look", "go_late" if late else "go"], "marta")
	print("INFO marta: ", m)
	_ok("FE2", bool(m.open) and not m.has("missing") and bool(m.get("closed", false)), "the number keys take him through Marta's own scene, Esc ends it", [m.get("took", []), m.get("missing", ""), m.get("why", "")])
	_ok("FE2", _line().fact(0, "yes") == 1 and _line().current_step_id(0) == "aldric" and not FlagonDoor.of(p.v).first_visit(), "he has heard of Wilkin and will go, and she has welcomed him", [_line().facts(0), _line().current_step_id(0)])
	await p.close_all()
	await p.key("F5")
	await p.frames(40)
	await p.key("F9")
	await _loaded()
	_ok("FE8", _in_hall() and _line().current_step_id(0) == "aldric" and not FlagonDoor.of(p.v).first_visit(), "saved after her talk, the journey goes on from there when it is loaded", [_line().current_step_id(0), str(p.v.get(&"last_quickload_result")).left(160)])

	await _until_evening()
	var talked: Array = []
	for _n in 8:
		var next: Array = _guests().filter(func(a: ValleyResidents.Agent) -> bool: return not talked.any(func(r: Dictionary) -> bool: return r.key == a.key))
		if next.is_empty() or talked.filter(func(r: Dictionary) -> bool: return bool(r.open)).size() >= 2:
			break
		var r := await _talk_through(next[0])
		r["key"] = (next[0] as ValleyResidents.Agent).key
		print("INFO talked: ", r)
		talked.append(r)
	var spoke: Array = talked.filter(func(r: Dictionary) -> bool: return bool(r.open))
	_ok("FE3", spoke.size() == 2 and spoke.all(func(r: Dictionary) -> bool: return (bool(r.named_them) or bool(r.by_himself)) and bool(r.closed) and not (r.asked as Array).is_empty()), "E opens the talk of whom the prompt names, two more guests, and Esc ends it",
		talked.map(func(r: Dictionary) -> Array: return [r.key, r.open, r.get("named", ""), (r.asked as Array).size(), r.get("got", "")]))
	if DisplayServer.get_name() == "headless":          # nobody is drawn then, so the talk has no picture (StandIns.shown): nothing could be measured
		print("NOTE FE3, the lens: not asked without a window")
	else:
		_ok("FE3", spoke.size() > 0 and spoke.all(func(r: Dictionary) -> bool: return int(r.shots) == 0 and int(r.lens_seen) >= 2), "one place for the lens in each conversation", spoke.map(func(r: Dictionary) -> Array: return [r.key, r.shots, r.lens_seen, (r.said as Array).size()]))
		if not spoke.is_empty() and _res().agent(String(spoke[0].key)) != null:
			var again := await _talk_through(_res().agent(String(spoke[0].key)), true)
			_ok("FE3", int(again.shots) > 0, "PLANTED: a lens set elsewhere in the middle of a talk is counted", [again.shots, (again.said as Array).size()])
	_ok("FE4", _nobody_named().is_empty(), "no goal, prompt or line names nobody", _nobody_named())
	_ok("FE4", ["Someone Here is waiting", " wants a word", "Talk to {name}"].all(_names_nobody), "PLANTED: such words are found", "")

	await _killing(door, od)
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("INFO where the keys did not carry him: ", p.stuck_spots)
	print("FIRST EVENING BY KEYS: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	await p.finish()
	quit(1 if _fails > 0 else 0)


## The valley after F9: another node, and it stands.
func _loaded() -> void:
	await p.frames(30)
	await _until("the valley after the load", func() -> bool:
		var w: Variant = (p.j["launcher"] as RealmLauncher).active_world
		return w is LivingValley and bool((w as LivingValley).get(&"_ready_done")) and FlagonHall.of(w as LivingValley) != null, 60.0)
	await p.frames(120)
	p.v = (p.j["launcher"] as RealmLauncher).active_world as LivingValley


func _killing(door: Vector3, od: Vector3) -> void:
	await _until("a guest in the hall", func() -> bool: return not _guests().is_empty(), 60.0)
	var tf: TownFighters = p.v.town_fighters()
	var man: ValleyResidents.Agent = null
	for g: ValleyResidents.Agent in _guests():
		if tf._pid(g) != 0 and tf.dead.needed_by(g.key) == "" and man == null:
			man = g
	if man == null:
		_ok("FE5", false, "one of the guests may die", _guests().map(func(g: ValleyResidents.Agent) -> String: return g.key))
		return
	var guards := func() -> Array: return _res().agents.filter(func(a: ValleyResidents.Agent) -> bool: return tf._is_guard(a) and bool(p.v.world.landscape.call(&"in_tavern", a.pos)))
	var before: int = (guards.call() as Array).size()
	print("INFO in the hall: %s; he goes for %s" % [_guests().map(func(g: ValleyResidents.Agent) -> String: return g.key), man.key])
	var k := await _strike_dead(man)
	_ok("FE5", k.dead != "", "he strikes a man dead by the mouse", k)
	if k.dead == "":
		return
	var in_that_instant: int = (guards.call() as Array).size()
	_ok("FE5", in_that_instant <= maxi(before, 1), "the watch does not stand there in the same instant, out of nothing", [before, in_that_instant])
	var watch := -1.0
	var t0: float = p.sim_s
	var at: Vector3 = p.v.player_actor.global_position
	while p.sim_s - t0 < 25.0:
		await p.frames(1)
		p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
		if watch < 0.0 and (tf._warrant_key() != "" or (guards.call() as Array).size() > 0 or tf.runs.values().any(func(x: Dictionary) -> bool: return String(x["what"]) == "watch")):
			watch = snappedf(p.sim_s - t0, 0.1)
		if watch >= 0.0 and p.sim_s - t0 > 10.0:
			break
	_ok("FE5", watch >= 0.0, "the watch is sent for, or comes", watch)
	var sit: Array = _guests().filter(func(g: ValleyResidents.Agent) -> bool: return g.seated and g.pos.distance_to(at) < 12.0).map(func(g: ValleyResidents.Agent) -> String: return g.key)
	_ok("FE5", sit.is_empty(), "nobody sits on beside the dead", sit)

	await _no_arrest()
	await p.key("F5")
	await p.frames(40)
	print("INFO F5 after it: ", str(p.v.get(&"last_quicksave_result")).left(300))
	var out := await _out(door, od)
	var law := ValleyLaw.of(p.v.session)
	var price := law.bounty(0)
	_ok("FE6", out == "keys" and not _in_hall() and price >= 200, "out by the door, and the price of a killing is on his head", [out, price, p.v.player_actor.global_position.snappedf(0.1)])
	await _no_arrest()
	await p.key("F9")
	await _loaded()
	law = ValleyLaw.of(p.v.session)
	_ok("FE7", law.bounty(0) >= 200 and not _alive(k.dead), "loaded again: the charge stands, and the dead is dead", [law.bounty(0), _alive(k.dead), str(p.v.get(&"last_quickload_result")).left(160)])
	law.answer_all(0)          # (he is wanted out here, and whether the watch stops him before the door hangs on how fast the box is: this row is about the hall)
	await _no_arrest()
	var back := await _out(door, od)
	var in_left: float = await p.walk_keys(door - od * 2.2, 0.6, 15.0, false)
	await p.frames(120)
	var dead := _res().agent(k.dead)
	_ok("FE7", back == "keys" and in_left < 1.1 and _in_hall() and (dead == null or not (dead.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or (p.v.town_fighters() as TownFighters).is_floored(k.dead)), "in again: nobody of his name sits at his place", [back, in_left, k.dead, dead.phase if dead != null else "gone"])
