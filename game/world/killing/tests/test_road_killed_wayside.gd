extends "res://world/killing/tests/test_road_killed.gd"
## Cloud U, a killing counts everywhere: the pilgrims, pedlars, drovers and patrols of the country's roads (RoadsideTravellers), whose way is a
## reckoning by the clock; by his own legs and blows, with the helpers of test_road_killed.
##   RW1  one of a group takes a first light cut: no deed, the group stands
##   RW2  the second is meant: an assault; whoever is with them runs or fights
##   RW3  struck down and struck again they are dead: in the book, and the body lies there
##   RW4  they are on no road any more, also after F5 and F9, and the dead keep their face
##   RW5  PLANTED: without the book they walk there again
##   RW6  days later others go there, with other faces
##   godot --headless --path game --script res://world/killing/tests/test_road_killed_wayside.gd

var ws: RoadsideTravellerView = null


## He goes to a group of the roster that is in sight of the road, and looks at them till they are drawn and known.
func _meet() -> Array:
	for _t in 24:
		var best := -1
		var where := Vector2.ZERO
		for i in ws.tv.roster.size():
			var ag: Dictionary = ws.tv.roster[i]
			var ms: Array = ws.tv.members(i, ws.last_t)
			if ms.is_empty() or String(ag["kind"]) == "patrol":
				continue
			var p: Vector2 = ms[0]["pos"]
			if p.length() > 330.0 and (best < 0 or p.length() < where.length()):
				best = i
				where = p
		if best < 0:
			await _pass(20)
			continue
		var ag: Dictionary = ws.tv.roster[best]
		for _i in 900:
			var ms: Array = ws.tv.members(best, ws.last_t)
			if ms.is_empty():
				break
			var p: Vector2 = ms[0]["pos"]
			var at := Vector3(p.x, float(v.world.call(&"stand_y_at", p.x, p.y)), p.y)
			if _i % 120 == 0 or at.distance_to(_hero().global_position) > 16.0:
				LJ.stand(v, at + Vector3(6.0, 0.0, 0.0), at)
			await _physics(1)
			var c: Array = rf.folk.company(rf.book().daily_sid(RoadDead.WAYSIDE, String(ag["id"]))) if rf.folk != null else []
			if c.size() == int(ag["people"]):
				return c
	return []


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "road_killed_wayside")
	v = j.get("v")
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)):
		_gate("RW0", false, "New Journey boots", String(j.get("error", "")))
		quit(1)
		return
	v.session.game_session.config_overrides["travel.traffic_density"] = 0.0      # only they are about
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	await _drawn_stack()
	ws = v.ai_director.roadside_travellers
	ValleyLawLife.pass_minutes(v, posmod(10 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await _seconds(1.0)
	var deeds: Object = v.session.deeds
	var c := await _meet()
	_gate("RW0", not c.is_empty(), "travellers of the country's road", "%s of %d groups" % [str(c.map(func(x: ValleyResidents.Agent) -> String: return x.speaker)), ws.tv.roster.size()])
	if c.is_empty():
		await _end()
		return
	var a: ValleyResidents.Agent = c[0]
	var sid := rf._sid(a)
	var gid := sid.get_slice(":", 1)
	var log0: int = deeds.log.size()
	await _before(a.pos, 1.25)
	await _blow()
	var r := rf.row_of(a.key)
	await _seconds(0.5)
	_gate("RW1", not r.is_empty() and float(r["f"]["hp"]) == float(r["f"]["max_hp"]) and deeds.log.size() == log0 and ws.struck.has(gid), "the first light cut only frightens, and they stand", "%s, %s" % [_state(a.key), rf._party(a)])
	var down := await _fell(a)
	var last: Dictionary = deeds.log.back() if deeds.log.size() > 0 else {}
	_gate("RW2", down and String(last.get("kind", "")) == "Assault" and rf.book().has(sid), "struck down: an assault", "%s, %s" % [last.get("kind"), str(rf.book().broken.get(sid)).left(260)])
	await _seconds(3.0)
	_gate("RW2", c.slice(1).all(func(b: ValleyResidents.Agent) -> bool: return rf.in_a_fight(b) or rf.runs.has(b.eid) or rf.folk.gone.has(b.key)), "whoever is with them runs, or stands by them", str(c.slice(1).map(func(b: ValleyResidents.Agent) -> String: return _state(b.key))))
	await _finish(a)
	var f: Dictionary = rf.book().fallen.get(a.key, {})
	_gate("RW3", String((deeds.log.back() as Dictionary).get("kind", "")) == "Kill" and not f.is_empty() and String(f.get("to", "")) != "" and rf.dead.bodies.has(a.key), "a second blow, and they are dead", str(f).left(300))
	if f.is_empty():
		await _end()
		return
	var spot := Vector3(f["pos"][0], f["pos"][1], f["pos"][2])
	var face := str(rf.folk._look_person(a))
	var key := a.key
	LJ.stand(v, spot + Vector3(140.0, 0.0, 0.0))
	await _seconds(6.0)
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(2.0)
	var drawn := func() -> bool: return ws.drawn.any(func(e: Array) -> bool: return String(ws.tv.roster[int(e[0])]["id"]) == gid)
	_gate("RW4", ws.gone.has(gid) and not drawn.call(), "nobody of them is on the road any more", "gone %s" % ws.gone)
	await _save_load()
	ws = v.ai_director.roadside_travellers
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(3.0)
	_gate("RW4", ws.gone.has(gid) and not drawn.call() and rf.dead.bodies.has(key) and str(rf.folk._look_person(rf.folk.agent(key))) == face, "nor after F5 and F9; the body lies there with the same face", "gone %s, body %s" % [ws.gone, rf.dead.bodies.has(key)])
	RoadDead.planted_walk_again = true
	await _seconds(2.0)
	_gate("RW5", not ws.gone.has(gid), "planted: without the book they walk there again", str(ws.gone))
	RoadDead.planted_walk_again = false
	await _seconds(1.5)
	LJ.stand(v, spot + Vector3(140.0, 0.0, 0.0))
	await _pass(int(RoadDead.rules()["others_days"]) * 1440 + 120)
	_gate("RW6", not ws.gone.has(gid) and int(ws.turns.get(gid, 0)) == 1, "days later others go there", str(ws.turns))
	await _end()
