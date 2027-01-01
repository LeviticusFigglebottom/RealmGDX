extends "res://world/killing/tests/test_road_killed.gd"
## Cloud U, a killing counts everywhere: somebody killed on a road of the open country, near a town that has a watch (New Journey with the
## country open, seed 5; test_road_killed has the rest).
##   RC1  the deed is written for that town, not for Belorgard, and nobody asks for him yet
##   RC2  after a load, and when whoever got away is there, it stands on his sheet as done there: a watch of that town has it
##   RC3  the body lay there through the load
## HARNESS: as there; he is set down by the town.
##   godot --headless --path game --script res://world/killing/tests/test_road_killed_country.gd

const LC := preload("res://tests/life/life_country.gd")


## Two at least on foot, neither armed nor with children, out on the road, and nearer to town `rec` than to any other with a watch.
func _likes(q: Dictionary, rec: Dictionary) -> bool:
	var at := Vector2((q["pos"] as Vector3).x, (q["pos"] as Vector3).z)
	return not bool(q.get("rides", false)) and int(q["people"]) >= 2 and not q.has("errand") and not String(q["kind"]) in ["patrol", "levy", "army", "hunter", "family"] \
		and int(rf._town(q["pos"])["sid"]) == int(rec["settlement_id"]) and at.distance_to(rec["pos"]) > float(rec.get("radius", 60.0)) + 60.0


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var c: RefCounted = LC.new()
	await c.boot(self, "road_killed_country")
	v = c.v
	if v == null:
		quit(1)
		return
	launcher = c.D.launcher
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.traffic_density"] = 3.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	await _drawn_stack()
	var rec: Dictionary = c.nearest(["town", "city", "metropolis", "capital"])
	_gate("RC0", not rec.is_empty(), "a town in the country", rec.get("name", ""))
	LJ.stand(v, Vector3((rec["pos"] as Vector2).x, 0.0, (rec["pos"] as Vector2).y))
	await c.D.wait_ground()
	await _seconds(3.0)
	var sid0 := int(rec["settlement_id"])
	var ps := await _party(_likes.bind(rec))
	_gate("RC0", ps.size() >= 2, "two who travel together near it", str(ps.map(func(x: ValleyResidents.Agent) -> String: return x.speaker)))
	if ps.is_empty():
		await _end()
		return
	var a: ValleyResidents.Agent = ps[0]
	var sid := rf._sid(a)
	await _fell(a)
	await _finish(a)
	var law := ValleyLaw.of(v.session)
	var last: Dictionary = v.session.deeds.log.back()
	_gate("RC1", String(last.get("kind", "")) == "Kill" and int(law.town_of(int(last["event"])).sid) == sid0 and law.open_charges(0).is_empty(), "killed, and it is a matter of that town, which knows nothing yet",
		"%s, %s, %s" % [last.get("kind"), law.town_of(int(last.get("event", 0))), str(rf.book().broken.get(sid)).left(300)])
	var key := a.key
	var spot := a.pos
	await _save_load()
	LJ.stand(v, spot + Vector3(3.0, 0.0, 0.0), spot)
	await _seconds(3.0)
	_gate("RC3", rf.dead.bodies.has(key) and not _walks(sid), "after F5 and F9 the body lies there, and the party walks no more")
	law = ValleyLaw.of(v.session)
	await _pass(int(rf.book().broken[sid]["due"]) - TownMemory.tick_of(v.session) + 65)
	var kill: Array = law.open_charges(0).filter(func(ch: Dictionary) -> bool: return String(ch.kind) == "Kill")
	_gate("RC2", bool(rf.book().broken[sid]["told"]) and kill.size() == 1 and int(kill[0].sid) == sid0 and law.watch_told(int(kill[0].ev)), "then its watch knows of it and it stands on his sheet as done there", "%s, told %s" % [str(law.open_charges(0)), str(rf.book().broken[sid]["told"])])
	await _end()
