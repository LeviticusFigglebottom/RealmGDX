extends SceneTree
## Cloud U, a killing counts everywhere: the people of the road (New Journey, Belorgard's own roads), by his own legs and blows.
##   RK1  a first light cut: they start back, no harm, no deed, the party stands and is no other party for it
##   RK2  the second is meant: an assault; the party scatters, the others run. PLANTED: they stay where they are
##   RK3  struck down, they lie; a further meant cut kills: the book has them, a killing is on his sheet as done, nobody is wanted yet
##   RK4  the party is on no road any more, the body lies there, and the key searches it once
##   RK5  the word reaches the town with the one who got away, and the watch asks for him
##   RK6  F5 and F9: dead, lying where they lay, and the party walks no more. PLANTED: without the book it is on the road again
##   RK7  another traveller tells of it
##   RK8  a lone one killed: nobody tells the town. PLANTED: it is told all the same
##   RK9  the days after: no body, a cairn, and the key reads it; still there after a load
##   RK10 no child is ever a target, though he locks on one
##   RK11 whom a story needs gets away wounded
##   RK12 the watch on patrol does not run: whoever was with the one who was struck comes for him
## HARNESS: he is set down before them; their health is lowered between blows, his is kept up; hours are passed by the call every wait ends in;
## the traffic is at 3 and the staged encounters are off, as in test_road_life_journey.
##   godot --headless --path game --script res://world/killing/tests/test_road_killed.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var launcher: RealmLauncher = null
var rl: RoadLife = null
var rf: RoadFighters = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await _physics(ceili(s * 60.0))


func _drawn_stack() -> void:
	v._mount_ai_stack(true)             # the drawn stack, as a window would have it (test_road_life_journey)
	await _physics(4)
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	rf = v.road_fighters()


func _pass(minutes: int) -> void:
	while minutes > 0:
		ValleyLawLife.pass_minutes(v, mini(minutes, 60))
		minutes -= 60
		await _physics(2)
	await _seconds(1.5)


func _hero() -> RigActor:
	return v.player_actor


func _look(at: Vector3) -> void:
	LJ.face(v, at)
	var eye := _hero().global_position + Vector3.UP * 1.5
	v.player_ctrl.cam_pitch = -atan2(eye.y - at.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))


func _before(at: Vector3, m := 1.2) -> void:
	var from := _hero().global_position
	var off := Vector3(from.x - at.x, 0.0, from.z - at.z)
	off = off.normalized() if off.length() > 0.2 else Vector3.RIGHT
	LJ.stand(v, at + off * m, at)
	_look(at)
	await _physics(2)


func _blow() -> void:
	_hero().vitals.stamina = _hero().vitals.max_stamina
	_hero().vitals.hp = _hero().vitals.max_hp
	Input.action_press(&"attack")
	await _physics(3)
	Input.action_release(&"attack")
	for _i in 120:
		await _physics(1)
		if _hero().fsm.state == ActionFSM.State.IDLE:
			break


func _state(key: String) -> String:
	var r := rf.row_of(key)
	return String(r["f"]["state"]) if not r.is_empty() else ("dead" if rf.book().fallen.has(key) else "none")


## Goes to the nearest party that `want` likes and has its people drawn: their Agents, [] when there is none within `tries` hours.
func _party(want: Callable, tries := 30) -> Array:
	for _t in tries:
		var best: Dictionary = {}
		for q: Dictionary in rl.parties_near(v, _hero().global_position, 900.0):
			if String(q["state"]) in ["moving", "camp", "shelter"] and bool(want.call(q)) and (best.is_empty() or (q["pos"] as Vector3).distance_to(_hero().global_position) < (best["pos"] as Vector3).distance_to(_hero().global_position)):
				best = q
		if best.is_empty():
			await _pass(30)
			continue
		var sid := String(best["sid"])
		LJ.stand(v, (best["pos"] as Vector3) + Vector3(6.0, 0.0, 0.0), best["pos"])
		for _i in 900:
			await _physics(1)
			var q := rl.party(sid)
			if q.is_empty():
				break
			if q["pos"].distance_to(_hero().global_position) > 20.0:
				LJ.stand(v, (q["pos"] as Vector3) + Vector3(6.0, 0.0, 0.0), q["pos"])
			if _i % 60 == 20:
				_hero().face_yaw += PI          # a body does not come up before his eyes: he looks away and back
				v.player_ctrl.cam_yaw += PI
			var c: Array = rf.folk.company(sid) if rf.folk != null else []
			if c.size() == int(q["people"]) and rl.view.has_body(sid):
				return c
	return []


func _fell(a: ValleyResidents.Agent) -> bool:
	for _i in 60:
		var was := a.pos
		await _physics(3)
		var ahead := ((a.pos - was) * 7.0).limit_length(2.0) if not rf.row_of(a.key).is_empty() else Vector3.ZERO
		await _before(a.pos + ahead, 1.25)      # HARNESS: who runs is met where they will be a third of a second on, as a player runs them down
		await _blow()
		var r := rf.row_of(a.key)
		if not r.is_empty():
			if String(r["f"]["state"]) == "floored":
				return true
			r["f"]["hp"] = minf(float(r["f"]["hp"]), 6.0)
	print("INFO %s would not fall: %s at %s, he at %s, weapon %s, swing %s" % [a.key, _state(a.key), a.pos, _hero().global_position, v.fight_archetype(0), str(v.last_melee_swing).left(200)])
	return false


func _finish(a: ValleyResidents.Agent) -> void:
	for _i in 12:
		if _state(a.key) != "floored":
			return
		await _before(TownDead.middle(rf.row_of(a.key)["f"]) + Vector3.UP * 0.2)
		await _blow()


func _save_load() -> void:
	await LJ.press(self, v, &"quick_save")
	await _physics(10)
	await LJ.press(self, v, &"quick_load")
	await _physics(60)
	if launcher.active_world is LivingValley:
		v = launcher.active_world as LivingValley
	await _drawn_stack()
	await _seconds(4.0)


## Is the party `sid` in the road's own reckoning now?
func _walks(sid: String) -> bool:
	return rl.parties_near(v, _hero().global_position, 4000.0).any(func(q: Dictionary) -> bool: return String(q["sid"]) == sid)


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "road_killed")
	v = j.get("v")
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)):
		_gate("RK0", false, "New Journey boots", String(j.get("error", "")))
		quit(1)
		return
	v.session.game_session.config_overrides["travel.traffic_density"] = 3.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	await _drawn_stack()
	var deeds: Object = v.session.deeds
	var law := ValleyLaw.of(v.session)
	var plain := func(q: Dictionary) -> bool: return not bool(q.get("rides", false)) and not String(q["kind"]) in ["patrol", "levy", "army", "hunter", "family"] and (q["pos"] as Vector3).length() > 90.0
	var two := func(q: Dictionary) -> bool: return bool(plain.call(q)) and int(q["people"]) >= 2
	var c := await _party(two)
	_gate("RK0", c.size() >= 2, "two who travel together are met", "%s, weapon %s" % [str(c.map(func(x: ValleyResidents.Agent) -> String: return x.speaker)), v.fight_archetype(0)])
	if c.size() < 2:
		await _end()
		return
	var a: ValleyResidents.Agent = c[0]
	var b: ValleyResidents.Agent = c[1]
	var sid := rf._sid(a)
	var road := String(rl.party(sid)["road"])
	var log0: int = deeds.log.size()
	await _before(a.pos, 1.25)
	await _blow()
	var r := rf.row_of(a.key)
	_gate("RK1", rf.warnings > 0 and not r.is_empty() and float(r["f"]["hp"]) == float(r["f"]["max_hp"]) and deeds.log.size() == log0 and not rf.book().has(sid), "the first light cut only frightens", "%s, said %s" % [_state(a.key), str(rf.said)])
	_gate("RK1", String(rl.party(sid).get("state", "")) == "halt", "and the party stands", String(rl.party(sid).get("state", "")))
	var there := b.pos
	RoadFighters.planted_strolls_on = true
	var down := await _fell(a)
	var last: Dictionary = deeds.log.back() if deeds.log.size() > 0 else {}
	_gate("RK2", down and String(last.get("kind", "")) == "Assault" and rf.book().has(sid), "struck down: an assault, and the party is none any more", "%s, %s" % [last.get("kind"), str(rf.book().broken.get(sid)).left(300)])
	_gate("RK2", b.pos.distance_to(there) < 3.0 and not rf.in_a_fight(b), "planted: the other stands there as if nothing had happened", "%.1f m" % b.pos.distance_to(there))
	RoadFighters.planted_strolls_on = false
	await _seconds(3.0)
	_gate("RK2", rf.in_a_fight(b) and b.pos.distance_to(there) > 2.0 or rf.folk.gone.has(b.key), "the other does not: they run, or stand by the one who is down", "%s, %.1f m" % [_state(b.key), b.pos.distance_to(there)])
	await _finish(a)
	last = deeds.log.back()
	_gate("RK3", String(last.get("kind", "")) == "Kill" and rf.book().fallen.has(a.key) and rf.book().broken[sid]["dead"] == [a.speaker], "a second blow, and they are dead", "%s, %s" % [last.get("kind"), _state(a.key)])
	_gate("RK3", law.open_charges(0).is_empty(), "nobody in town knows of it yet", str(law.open_charges(0)))
	for _i in 1800:                          # he lets the other go, or is not held by them
		_hero().vitals.hp = _hero().vitals.max_hp
		if rf.folk.gone.has(b.key) or not rf.folk.refs.has(b.key):
			break
		if _i % 60 == 0 and rf.row_of(b.key).get("f", {}).get("aggro", false):
			LJ.stand(v, _hero().global_position + (_hero().global_position - b.pos).normalized() * 25.0, b.pos)
		await _physics(1)
	_gate("RK4", not _walks(sid), "the party is on no road any more")
	var lay: Array = (rf.book().fallen[a.key]["pos"] as Array).duplicate()
	var spot := Vector3(lay[0], lay[1], lay[2])
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(2.0)
	_gate("RK4", rf.dead.bodies.has(a.key), "the body lies by the road")
	if rf.dead.bodies.has(a.key):
		await _before(TownDead.middle(rf.dead.bodies[a.key]), 1.0)
		var words: String = v.interact_prompt()
		var purse := RoadLife.money_of(v.session, 0)
		await LJ.press(self, v, &"interact")
		await _physics(3)
		_gate("RK4", words.contains(a.speaker) and bool(rf.book().fallen[a.key]["searched"]) and RoadLife.money_of(v.session, 0) > purse, "the key searches the body, and the purse is his", "%s, %d -> %d" % [words, purse, RoadLife.money_of(v.session, 0)])
		_gate("RK4", not rf.search(a.key), "once")
	var key := a.key
	var name := a.speaker
	await _save_load()
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(3.0)
	_gate("RK6", rf.book().has(sid) and rf.dead.bodies.has(key) and str(rf.book().fallen[key]["pos"]) == str(lay) and bool(rf.book().fallen[key]["searched"]) and not _walks(sid), "after F5 and F9 dead, lying where they lay, and the party walks no more", "body %s" % rf.dead.bodies.has(key))
	RoadDead.planted_walk_again = true
	_gate("RK6", _walks(sid), "planted: without the book they are on the road again")
	RoadDead.planted_walk_again = false
	law = ValleyLaw.of(v.session)
	deeds = v.session.deeds
	var due := int(rf.book().broken[sid]["due"]) - TownMemory.tick_of(v.session)
	_gate("RK5", law.open_charges(0).is_empty(), "before the word is there nobody asks for him", "due in %d min" % due)
	await _pass(due + 65)                    # (the clock the book reads goes on by whole hours while he waits)
	_gate("RK5", bool(rf.book().broken[sid]["told"]) and law.open_charges(0).any(func(ch: Dictionary) -> bool: return String(ch.kind) == "Kill"), "then it is on his sheet", "%s, told %s, known events %s" % [str(law.open_charges(0)), rf.book().broken[sid]["told"], str((rf.book().broken[sid]["evs"] as Array).map(func(e: Array) -> bool: return deeds.store.events.has(int(String(e[0])))))])
	law.answer_all(0)
	v._deeds_presenter().close_card()
	var tells := await _party(func(q: Dictionary) -> bool: return String(q["road"]) == road and not q.has("errand") and not String(q["kind"]) in ["patrol", "levy"])
	if not tells.is_empty():
		var q := rl.party(rf._sid(tells[0]))
		rl.open_card(v, q)
		await _physics(2)
		LJ.press_card(v, "news")
		await _physics(2)
		_gate("RK7", String(rl.last_outcome.get("text", "")).contains(name), "another traveller on that road tells of it", String(rl.last_outcome.get("text", "")))
		LJ.press_card(v, "leave")
		await _physics(2)
	else:
		_gate("RK7", false, "another traveller on that road")
	# ---- a lone one
	c = await _party(func(q: Dictionary) -> bool: return bool(plain.call(q)) and int(q["people"]) == 1 and rl.parties_near(v, q["pos"], 60.0).size() == 1)
	if c.is_empty():
		_gate("RK8", false, "one who travels alone")
	else:
		a = c[0]
		sid = rf._sid(a)
		await _fell(a)
		await _finish(a)
		var row: Dictionary = rf.book().broken.get(sid, {})
		_gate("RK8", rf.book().fallen.has(a.key) and (row.get("away", {"x": 1}) as Dictionary).is_empty(), "a lone one killed, and nobody saw it", str(row).left(300))
		var ch0 := law.open_charges(0).size()
		await _pass(300)
		_gate("RK8", not bool(row["told"]) and law.open_charges(0).size() == ch0, "nobody asks for him", str(law.open_charges(0)))
		var at: Array = (rf.book().fallen[a.key]["pos"] as Array).duplicate() if rf.book().fallen.has(a.key) else [0, 0, 0]
		LJ.stand(v, Vector3(at[0] + 300.0, 0.0, at[2]))
		await _pass(2880)
		var graves: Array = rf.book().graves
		_gate("RK9", rf.book().fallen.is_empty() and graves.size() == 2, "two days on no body lies there: there are cairns", str(graves).left(200))
		spot = Vector3(at[0], at[1], at[2])
		LJ.stand(v, spot + Vector3(30.0, 0.0, 0.0), spot + Vector3(60.0, 0.0, 0.0))
		await _seconds(3.0)
		await _before(spot, 1.0)
		var words: String = v.interact_prompt()
		_gate("RK9", rf._cairns.values().any(func(n: Variant) -> bool: return n != null and is_instance_valid(n) and (n as Node3D).position.distance_to(spot) < 0.1) and words.contains("marker"), "the stones stand there, and the key reads them", words)
		await _save_load()
		_gate("RK9", rf.book().graves.size() == 2, "and after a load")
		law = ValleyLaw.of(v.session)
		RoadFighters.planted_tells_dead = true
		await _seconds(2.5)
		_gate("RK8", law.open_charges(0).any(func(ch: Dictionary) -> bool: return String(ch.kind) == "Kill"), "planted: told all the same, the town knows", str(law.open_charges(0)))
		RoadFighters.planted_tells_dead = false
		law.answer_all(0)
		v._deeds_presenter().close_card()
	# ---- a family
	c = await _party(func(q: Dictionary) -> bool: return String(q["kind"]) == "family", 40)
	var kids := c.filter(func(x: ValleyResidents.Agent) -> bool: return x.age == "child")
	if kids.is_empty():
		_gate("RK10", false, "a family on the road", str(c.size()))
	else:
		var kid: ValleyResidents.Agent = kids[0]
		await _before(kid.pos, 1.0)
		_gate("RK10", rf._before(_hero(), RoadFighters._id(kid.eid)) != kid and not rf.lock_rows(_hero().global_position).any(func(x: Dictionary) -> bool: return String(x["id"]) == RoadFighters._id(kid.eid)), "no child is a target, though he locked on one")
	# ---- one with a matter of the wider world
	c = await _party(plain)
	if c.is_empty():
		_gate("RK11", false, "somebody on the road")
	else:
		a = c[0]
		var matter := String((WorldErrands.doc()["kinds"] as Dictionary).keys()[0])
		rf.folk.refs[a.key]["p"]["errand"] = matter          # HARNESS: they carry one
		var lay2 := await _fell(a)
		rf.folk.refs[a.key]["p"]["errand"] = matter
		await _finish(a)
		_gate("RK11", lay2 and not rf.book().fallen.has(a.key) and (bool(rf.row_of(a.key).get("wounded", false)) or rf.folk.gone.has(a.key)), "one whom a story needs is up and away with a wound", _state(a.key))
	# ---- the armed
	c = await _party(func(q: Dictionary) -> bool: return String(q["kind"]) == "patrol", 60)
	if c.is_empty():
		_gate("RK12", false, "a patrol on the road")
	else:
		a = c[0]
		for _i in 6:
			await _before(a.pos, 1.25)
			await _blow()
			if rl.broken.has(rf._sid(a)):
				break
		await _seconds(1.0)
		var up := c.filter(func(x: ValleyResidents.Agent) -> bool: return bool(rf.row_of(x.key).get("f", {}).get("aggro", false)))
		_gate("RK12", up.size() == c.size() and rf.runs.is_empty(), "the watch on patrol fights, all of them", "%d of %d, said %s" % [up.size(), c.size(), str(rf.said.slice(-4))])
	await _end()


func _end() -> void:
	print("SUMMARY %d/%d" % [checks - fails, checks])
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	await _physics(4)
	quit(0 if fails == 0 else 1)
