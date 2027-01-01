extends "res://world/killing/tests/test_land_killed.gd"
## Cloud U, a killing counts everywhere: in the inn of a country place, of an evening (TownEvening's own guests), by blows.
##   LI1  who sits there is one of the place, and can be struck: the first light cut frightens, they leave the bench
##   LI2  struck down and killed on the inn's floor: the body lies in the room, on its boards, and nobody sits in their place
##   LI3  the others do not sit on beside the dead. PLANTED: read without the inn's guests nobody there can be struck
##   LI4  F5 and F9, and the next evening: the dead one is not among the guests
## HARNESS: he is set down in the room and beside whom he strikes.
##   godot --headless --path game --script res://world/killing/tests/test_land_inn.gd

var ev: TownEvening = null
var floor_y := 0.0


func _before(at: Vector3, m := 1.2) -> void:
	var a := _hero()
	for k in 16:
		var o := Vector2.from_angle(k * TAU / 16.0) * m
		c.v.world.teleport_player(a, Vector3(at.x + o.x, floor_y + 0.05, at.z + o.y))
		a.velocity = Vector3.ZERO
		await _physics(2)
		if not BenchSeat.jammed(a) and absf(a.global_position.y - floor_y) < 0.4:
			break
	_look(at)
	await _physics(2)


## Into the first house of the place that has a common room; true once somebody sits there.
func _inside() -> bool:
	var tw := _tw()
	for id: String in TownEvening.taps_of(tw):
		for _i in 900:
			if String((tw.doors.get(id, {}) as Dictionary).get("source", "")) == "prefab":
				break
			await _physics(1)
		var dr: Dictionary = tw.doors.get(id, {})
		if dr.is_empty():
			continue
		HomeVisits.set_down(c.v, dr["door"], dr["out_dir"], true)
		for _i in 1500:
			await _physics(1)
			if not ev.room.is_empty() and ev.seated.values().any(func(s: Dictionary) -> bool: return bool(s["sit"])):
				floor_y = float(ev.room["floor"])
				return true
	return false


## HARNESS: they are given a bold heart (TownFighters' own measure): whoever is timid is out of the door and far down the street before the
## second cut, and what is asked here is a death in the room.
func _embolden(a: ValleyResidents.Agent) -> void:
	lf._enter(a)
	var tr: Array = lf._store().persons[lf._pid(a)].traits
	for i in PeopleEnums.TRAIT_POLES.size():
		if StringName(PeopleEnums.TRAIT_POLES[i][0]) == &"bold":
			tr[i] = 60
		elif StringName(PeopleEnums.TRAIT_POLES[i][1]) == &"bold":
			tr[i] = -60


## The guest with the most room round them: a cut is an arm's length wide, and on a full bench it met the neighbour.
func _guest() -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	var most := -1.0
	for a: ValleyResidents.Agent in lf.folk.agents:
		var f: SettlementCrowd.Agent = lf.folk.figures[a.key]
		if not ev.seated.has(a.key) or String(f.r.get("role", "")) == "innkeep" or a.age in ["child", "youth"] or int(f.r.get("person", 0)) != 0 or a.phase != ValleyResidents.PH_AT:
			continue
		var near := 9.0
		for o: ValleyResidents.Agent in lf.folk.agents:
			if o != a and ev.seated.has(o.key):
				near = minf(near, o.pos.distance_to(a.pos))
		if near > most:
			most = near
			best = a
	if best != null:
		print("INFO %s is chosen, the next one sits %.1f m off" % [best.key, most])
	return best


func _run() -> void:
	c = LC.new()
	await c.boot(self, "land_inn")
	if c.v == null:
		quit(1)
		return
	rec = c.nearest(["hamlet", "village", "town"])
	await c.pass_to_hour(19.2)
	await c.into(rec)
	lf = c.v.land_fighters()
	ev = LandFighters.evening_of(c.v)
	var sits := await _inside()
	for h: float in [19.8, 20.4]:                 # (who works late comes late)
		if not sits:
			await c.pass_to_hour(h)
			sits = await _inside()
	c.gate("LI1", sits, "people sit in the inn", "%s, %d there" % [rec["name"], ev.seated.size()])
	await c.seconds(1.0)
	var keep := lf.folk.evening
	var a := _guest() if sits else null
	if a == null:
		for k: String in ev.seated:
			var x: ValleyResidents.Agent = lf.folk.agent(k)
			print("INFO %s: %s, %s, %s" % [k, ev.seated[k]["sit"], [x.age, x.phase, x.pos] if x != null else "not read", (lf.folk.figures[k] as SettlementCrowd.Agent).r.get("person") if x != null else 0])
		print("INFO %d read, evening known %s" % [lf.folk.agents.size(), lf.folk.evening != null])
		c.gate("LI1", false, "one of the place sits there", str(ev.seated.keys()))
		quit(await c.end("LAND INN"))
		return
	lf.folk.evening = null                       # PLANTED: as if nobody knew of the inn's guests
	lf.folk._read(a, lf.folk.figures[a.key])
	c.gate("LI3", a.phase == ValleyResidents.PH_INDOORS, "planted: without the inn's guests nobody there is in reach")
	lf.folk.evening = keep
	lf.folk._read(a, lf.folk.figures[a.key])
	var key := a.key
	var most: int = ev.seated.size()
	_embolden(a)
	for _i in 4:                                 # (a first cut may still meet whoever gets up beside them)
		await _before(a.pos, 1.1)
		await _blow()
		if not lf.row_of(key).is_empty():
			break
	c.gate("LI1", not lf.row_of(key).is_empty() and lf.warnings > 0, "a cut at the one on the bench frightens them up", "%s, %s, he at %s, they at %s" % [_state(key), str(lf.said), _hero().global_position, a.pos])
	var down := await _fell(a)
	await _finish(a)
	var book := lf.book()
	var lies: Array = book.fallen.get(key, {}).get("pos", [0.0, -999.0, 0.0])
	c.gate("LI2", down and book.dead.has(key) and absf(float(lies[1]) - floor_y) < 0.03, "killed, and the body lies on the inn's floor", "down %s, now %s, body at %s, floor %.2f, the boards there %.2f; said %s; last swing %s" % [down, _state(key), lies, floor_y, lf.boards_at(float(lies[0]), float(lies[2])), str(lf.said), str(c.v.last_melee_swing).left(260)])
	await _answered()
	await c.seconds(20.0)
	c.gate("LI3", not ev.seated.has(key) and ev.seated.size() < most, "nobody sits in their place, and the others have gone", "%d sat, %d now" % [most, ev.seated.size()])
	await _answered()
	await c.save_load()
	lf = c.v.land_fighters()
	ev = LandFighters.evening_of(c.v)
	await c.pass_to_hour(12.0)
	await c.pass_to_hour(19.5)
	await c.into(rec)
	sits = await _inside()
	c.gate("LI4", sits and lf.book().dead.has(key) and not ev.seated.has(key), "the next evening others sit there, the dead one does not", "%d there" % ev.seated.size())
	quit(await c.end("LAND INN"))
