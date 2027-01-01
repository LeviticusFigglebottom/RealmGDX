extends "res://world/killing/tests/test_road_killed.gd"
## Cloud U, a killing counts everywhere: Belorgard's own carts and walkers (RoadTraffic), who go the same way every day; by his own legs and
## blows, with the helpers of test_road_killed.
##   RV1  one of a group on the valley's road takes a first light cut: no deed, the group stands
##   RV2  the second is meant: an assault; the others of them run
##   RV3  struck down and struck again they are dead: in the book, with where they were bound for
##   RV4  the others are gone from that road, also after F5 and F9, and the body lies where it lay with the same face
##   RV5  PLANTED: without the book they walk there again
##   RV6  days later others go there: other names, and the road is not empty for good
##   godot --headless --path game --script res://world/killing/tests/test_road_killed_valley.gd

var tr: RoadTraffic = null


func _group(id: int) -> RoadTraffic.Group:
	for g: RoadTraffic.Group in tr.groups:
		if g.id == id:
			return g
	return null


## He goes to the nearest group on the move of `least` people or more, and looks at them till they are drawn and known.
func _meet(least: int) -> Array:
	for _t in 24:
		var best: RoadTraffic.Group = null
		for g: RoadTraffic.Group in tr.groups:
			if g.moving and g.people >= least and g.type != "hunter" and g.stop_i < 0 and (best == null or g.pos.length() < best.pos.length()):
				best = g
		if best == null:
			await _pass(30)
			continue
		for _i in 900:
			if _i % 120 == 0 or best.pos.distance_to(_hero().global_position) > 16.0:
				LJ.stand(v, best.pos + Vector3(6.0, 0.0, 0.0), best.pos)
			await _physics(1)
			var c: Array = rf.folk.company(rf.book().daily_sid(RoadDead.VALLEY, str(best.id))) if rf.folk != null else []
			if c.size() == best.people:
				return c
	return []


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "road_killed_valley")
	v = j.get("v")
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)):
		_gate("RV0", false, "New Journey boots", String(j.get("error", "")))
		quit(1)
		return
	v.session.game_session.config_overrides["travel.traffic_density"] = 0.0      # only the valley's own are about
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	await _drawn_stack()
	tr = v.ai_director.traffic
	ValleyLawLife.pass_minutes(v, posmod(10 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await _seconds(1.0)
	var deeds: Object = v.session.deeds
	var c := await _meet(2)
	_gate("RV0", c.size() >= 2, "a group of the valley's own road", str(c.map(func(x: ValleyResidents.Agent) -> String: return x.speaker)))
	if c.size() < 2:
		await _end()
		return
	var a: ValleyResidents.Agent = c[0]
	var b: ValleyResidents.Agent = c[1]
	var sid := rf._sid(a)
	var id := rf.folk._group_of(sid)
	var g := _group(id)
	var log0: int = deeds.log.size()
	await _before(a.pos, 1.25)
	await _blow()
	var r := rf.row_of(a.key)
	await _seconds(0.6)
	var s0 := g.s
	await _seconds(0.5)
	_gate("RV1", not r.is_empty() and float(r["f"]["hp"]) == float(r["f"]["max_hp"]) and deeds.log.size() == log0 and absf(g.s - s0) < 0.05, "the first light cut only frightens, and they stand", "%s, %.2f m" % [_state(a.key), absf(g.s - s0)])
	var there := b.pos
	var down := await _fell(a)
	var last: Dictionary = deeds.log.back() if deeds.log.size() > 0 else {}
	_gate("RV2", down and String(last.get("kind", "")) == "Assault" and rf.book().has(sid), "struck down: an assault", "%s, %s" % [last.get("kind"), str(rf.book().broken.get(sid)).left(260)])
	await _seconds(3.0)
	_gate("RV2", rf.in_a_fight(b) or b.pos.distance_to(there) > 2.0 or rf.folk.gone.has(b.key), "the other runs, or stands by them", "%s, %.1f m" % [_state(b.key), b.pos.distance_to(there)])
	await _finish(a)
	var f: Dictionary = rf.book().fallen.get(a.key, {})
	_gate("RV3", String((deeds.log.back() as Dictionary).get("kind", "")) == "Kill" and not f.is_empty() and String(f.get("to", "")) != "", "a second blow, and they are dead", str(f).left(300))
	if f.is_empty():
		await _end()
		return
	var lay: Array = (f["pos"] as Array).duplicate()
	var spot := Vector3(lay[0], lay[1], lay[2])
	var face := str(rf.folk._look_person(a))
	var key := a.key
	var names: Array = g.names.duplicate()
	LJ.stand(v, spot + Vector3(140.0, 0.0, 0.0))
	await _seconds(6.0)
	_gate("RV4", tr.gone.has(id) and not g.moving and not g.drawn, "nobody of them is on that road any more", "gone %s, moving %s, drawn %s, scattered %s" % [tr.gone.has(id), g.moving, g.drawn, rf.folk.scattered.keys() if rf.folk != null else []])
	await _save_load()
	tr = v.ai_director.traffic
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(3.0)
	g = _group(id)
	_gate("RV4", tr.gone.has(id) and not g.moving and rf.dead.bodies.has(key) and str(rf.folk._look_person(rf.folk.agent(key))) == face, "nor after F5 and F9; the body lies there with the same face", "gone %s, body %s" % [tr.gone.has(id), rf.dead.bodies.has(key)])
	RoadDead.planted_walk_again = true
	await _seconds(2.0)
	_gate("RV5", not tr.gone.has(id), "planted: without the book they walk there again", str(tr.gone))
	RoadDead.planted_walk_again = false
	await _seconds(1.5)
	LJ.stand(v, spot + Vector3(140.0, 0.0, 0.0))
	await _pass(int(RoadDead.rules()["others_days"]) * 1440 + 120)
	_gate("RV6", not tr.gone.has(id) and _group(id).names.size() == names.size() and not (_group(id).names as Array).any(func(n: String) -> bool: return names.has(n)), "days later others go there", "%s, before %s" % [str(_group(id).names), str(names)])
	await _end()
