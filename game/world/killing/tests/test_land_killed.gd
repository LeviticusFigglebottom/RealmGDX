extends SceneTree
## Cloud U, a killing counts everywhere: in a village of the open country (New Journey, seed 5), by his own legs and blows.
##   LK1  a first light cut: they start back, no harm, no deed
##   LK2  the second is meant: they are hurt, it is an assault, done in that village
##   LK3  struck down, they lie; a second press over them kills: the book has them, a killing is on his sheet if it was seen
##   LK4  nobody is there any more in the street, in a talk or among those who see; the body lies there and can be searched
##   LK5  F5 and F9: still dead, and the body lies where it lay. PLANTED: without the book they stand in the street again
##   LK6  no child is ever struck
##   LK7  the next day: taken up, buried, a grave; the place mourned
##   LK10 what it costs a frame while nobody is struck (his place full of people)
##   LK11 a shot from afar meets them, and a spell looks for them here. HARNESS: the way through them is given, no bow is drawn
##   LK9  the grave stands and is read
##   LK8  one of the Chronicle's own people gets away wounded, and is gone for some days
## HARNESS: their health is lowered between blows, his is kept up; hours are passed by the call every wait ends in.
##   godot --headless --path game --script res://world/killing/tests/test_land_killed.gd

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var lf: LandFighters = null
var rec: Dictionary = {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _tw() -> SettlementCrowd.Town:
	return c.life().towns_of(c.v).town(int(rec["settlement_id"]))


func _hero() -> RigActor:
	return c.v.player_actor


func _look(at: Vector3) -> void:
	var v: LivingValley = c.v
	c.LJ.face(v, at)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	var eye := v.player_actor.global_position + Vector3.UP * 1.5
	v.player_ctrl.cam_pitch = -atan2(eye.y - at.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))


## In front of `at`, `m` off it, set down there.
func _before(at: Vector3, m := 1.2) -> void:
	var from := _hero().global_position
	var off := Vector3(from.x - at.x, 0.0, from.z - at.z)
	off = off.normalized() if off.length() > 0.2 else Vector3.RIGHT
	c.LJ.stand(c.v, at + off * m, at)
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


## Somebody grown out of doors, alone in his way, whom `want` likes: (cast row) -> bool.
func _pick(want: Callable) -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in lf.folk.agents if lf.folk != null else []:
		var f: SettlementCrowd.Agent = lf.folk.figures[a.key]
		if a.phase != ValleyResidents.PH_INDOORS and f.drawn and not f.held and not a.age in ["child", "youth"] and bool(want.call(f.r)):
			if best == null or a.pos.distance_to(_hero().global_position) < best.pos.distance_to(_hero().global_position):
				best = a
	return best


func _state(key: String) -> String:
	var r := lf.row_of(key)
	return String(r["f"]["state"]) if not r.is_empty() else ("dead" if lf.book().fallen.has(key) else "none")


func _middle(key: String) -> Vector3:
	var r := lf.row_of(key)
	return TownDead.middle(r["f"]) + Vector3.UP * 0.2 if not r.is_empty() else Vector3.INF


## Strikes `a` until they lie; true when they do.
func _fell(a: ValleyResidents.Agent) -> bool:
	var had := false
	for _i in 40:
		if had and lf.row_of(a.key).is_empty():
			print("INFO %s got home from him" % a.key)
			return false
		had = had or not lf.row_of(a.key).is_empty()
		await _before(a.pos, 1.25)
		await _blow()
		var r := lf.row_of(a.key)
		if not r.is_empty():
			if String(r["f"]["state"]) == "floored":
				return true
			r["f"]["hp"] = minf(float(r["f"]["hp"]), 6.0)
	print("INFO %s would not fall: %s, he at %s, weapon %s, swing %s" % [a.key, _state(a.key), _hero().global_position, c.v.fight_archetype(0), str(c.v.last_melee_swing).left(200)])
	return false


## Cuts at one who lies there until they are dead or gone.
func _finish(a: ValleyResidents.Agent) -> void:
	for _i in 12:
		if _state(a.key) != "floored":
			return
		await _before(_middle(a.key))
		await _blow()


func _answered() -> void:
	ValleyLaw.of(c.v.session).answer_all(0)
	c.v._deeds_presenter().close_card()
	await _physics(4)


func _figure(key: String) -> SettlementCrowd.Agent:
	return _tw().by_key.get(key)


func _run() -> void:
	c = LC.new()
	await c.boot(self, "land_killed")
	if c.v == null:
		quit(1)
		return
	var tiers := OS.get_environment("LK_TIERS").split(",", false)
	rec = c.nearest(Array(tiers) if not tiers.is_empty() else ["farmstead", "hamlet", "village"])
	if rec.is_empty():
		rec = c.nearest(["town"])
	if not c.gate("LK0", not rec.is_empty(), "a place in the country", "%s, %s" % [rec.get("name", ""), rec.get("tier", "")]):
		quit(await c.end("LAND KILLED"))
		return
	await c.pass_to_hour(9.5)
	await c.into(rec)
	lf = c.v.land_fighters()
	var a := _pick(func(r: Dictionary) -> bool: return int(r.get("person", 0)) == 0)
	c.gate("LK0", a != null, "somebody of it is out of doors", "%d about, weapon %s" % [lf.folk.agents.size() if lf.folk != null else -1, c.v.fight_archetype(0)])
	if a == null:
		quit(await c.end("LAND KILLED"))
		return
	var us := PackedFloat32Array()
	for _i in 240:
		var t0 := Time.get_ticks_usec()
		lf.tick(1.0 / 60.0)
		us.append(float(Time.get_ticks_usec() - t0))
	us.sort()
	c.gate("LK10", us[120] < 250.0, "a quiet frame among them costs little", "%d read; middle %.0f us, worst %.0f us" % [lf.folk.agents.size(), us[120], us[239]])
	var log0 := (c.v.session.deeds.log as Array).size()
	await _before(a.pos, 1.25)
	await _blow()
	var r := lf.row_of(a.key)
	c.gate("LK1", lf.warnings > 0 and not r.is_empty() and float(r["f"]["hp"]) == float(r["f"]["max_hp"]) and (c.v.session.deeds.log as Array).size() == log0, "the first light cut only frightens", "%s, said %s" % [_state(a.key), str(lf.said)])
	var down := await _fell(a)
	for _i in 4:                                 # one who lives close by is behind their door before the second cut: then it is another
		if down:
			break
		a = _pick(func(r1: Dictionary) -> bool: return int(r1.get("person", 0)) == 0)
		down = a != null and await _fell(a)
	if a == null:
		c.gate("LK2", false, "somebody is still out of doors")
		quit(await c.end("LAND KILLED"))
		return
	var last: Dictionary = (c.v.session.deeds.log as Array).back() if not (c.v.session.deeds.log as Array).is_empty() else {}
	var law := ValleyLaw.of(c.v.session)
	c.gate("LK2", down and String(last.get("kind", "")) == "Assault" and int(law.town_of(int(last.get("event", 0))).sid) == int(rec["settlement_id"]), "struck down: an assault, done in this village", "%s %s" % [last.get("kind"), law.town_of(int(last.get("event", 0)))])
	await _finish(a)
	var kill: Dictionary = (c.v.session.deeds.log as Array).back()
	var book := lf.book()
	c.gate("LK3", String(kill.get("kind", "")) == "Kill" and book.dead.has(a.key) and book.fallen.has(a.key), "a second blow, and they are dead", "%s, seen by %d, bounty %s" % [kill.get("kind"), (kill.get("witnesses", []) as Array).size(), law.open_charges(0).size()])
	await _answered()
	await c.seconds(2.0)
	var crowd := SettlementTalk.crowd_of(c.v)
	var fig := _figure(a.key)
	var sees: bool = c.life().towns_of(c.v).observers(c.v.session.deeds.ensure()).any(func(o: Dictionary) -> bool: return String(o["key"]) == a.key)
	c.gate("LK4", fig != null and not fig in crowd.drawn_agents() and not sees and lf.dead.bodies.has(a.key), "gone from the street and from every talk, and the body lies there", "phase %s, held %s" % [fig.phase, fig.held])
	if lf.dead.bodies.has(a.key):
		await _before(TownDead.middle(lf.dead.bodies[a.key]), 1.0)
		for _i in 60 * 30:                       # the watch of the place is at him: he lowers his hands, and it is over
			if ValleyKeyGate.fight_on(c.v) == "":
				break
			await _physics(1)
			_hero().vitals.hp = _hero().vitals.max_hp
		await _answered()
		await _before(TownDead.middle(lf.dead.bodies[a.key]), 1.0)
		var words: String = c.v.interact_prompt()
		if words == "":
			var at0 := _hero().global_position
			print("INFO no prompt: fight '%s', modal %s, cards %s, keys %s, he %s, body %s, offered %s" % [ValleyKeyGate.fight_on(c.v), c.v._is_any_modal_open(), str(c.D.card_ids()), KeysOwner.of(c.v.player_ctrl).names(), at0, TownDead.middle(lf.dead.bodies[a.key]), str(lf.dead.candidates(at0))])
		await c.D.press(&"interact")
		await c.D.frames(3)
		c.gate("LK4", words.contains(a.speaker) and bool(book.fallen[a.key]["searched"]), "the key searches the body", words)
	await _answered()
	var lay: Array = (book.fallen[a.key]["pos"] as Array).duplicate()
	var key := a.key
	await c.save_load()
	lf = c.v.land_fighters()
	await c.seconds(4.0)
	book = lf.book()
	fig = _figure(key)
	c.gate("LK5", book.dead.has(key) and book.fallen.has(key) and lf.dead.bodies.has(key) and fig != null and fig.phase == SettlementCrowd.PH_INDOORS and str(book.fallen[key]["pos"]) == str(lay), "after F5 and F9 dead, and lying where they lay", "%s, body %s, figure %s" % [lay, lf.dead.bodies.has(key), fig.phase if fig != null else &"none"])
	LandDead.planted_walks_again = true
	book.rev += 1
	await c.seconds(2.0)
	var hours := CityDay.hours_of_day(fig.r, fig.ri, fig.town.ctx, fig.town.day)
	c.gate("LK5", hours.any(func(h: Array) -> bool: return String(h[0]) != "lost"), "planted: without the book they have their day again", str(hours[10]))
	LandDead.planted_walks_again = false
	book.rev += 1
	await c.seconds(2.0)
	hours = CityDay.hours_of_day(fig.r, fig.ri, fig.town.ctx, fig.town.day)
	c.gate("LK5", hours.all(func(h: Array) -> bool: return String(h[0]) == "lost"), "with it they have none", str(hours[10]))
	var struck := 0
	for x: ValleyResidents.Agent in lf.folk.agents:
		if x.age == "child":
			x.phase = ValleyResidents.PH_AT
			struck += int(lf._before(_hero(), LandFighters._id(x.eid)) == x)
	c.gate("LK6", struck == 0 and TownDead.young("child"), "no child is a target, though he locked on one")
	await c.pass_to_hour(7.0)          # (the day after)
	await c.pass_to_hour(12.5)
	await c.seconds(2.0)
	var now := TownMemory.tick_of(c.v.session)
	c.gate("LK7", not book.fallen.has(key) and bool(book.dead[key]["buried"]) and book.graves.size() == 1 and not book.mourned(int(rec["settlement_id"]), now).is_empty(), "the next noon: taken up, buried, mourned", "lies %s, %s, %s" % [book.fallen.has(key), str(book.graves), book.mourned(int(rec["settlement_id"]), now)])
	var at := LandGraves.plot(rec, int(book.graves[0]["at"])) if not book.graves.is_empty() else Vector2.ZERO
	await _before(Vector3(at.x, 0.0, at.y), 1.2)
	await c.seconds(3.0)
	c.gate("LK9", c.v.interact_prompt().contains(a.speaker) and lf.graves.drawn.size() == 1 and not lf.dead.bodies.has(key), "the body is gone once he looks away, and their grave stands, by the customs of their people, with the name", "%s; %s" % [c.v.interact_prompt(), LandGraves.form(c.v, book.graves[0]) if not book.graves.is_empty() else []])
	var hers := lf.folk.agents.size() if lf.folk != null else 0
	a = _pick(func(_r: Dictionary) -> bool: return true)
	if a != null:                                # HARNESS: the first who is out is made one of the Chronicle's own
		var row: Dictionary = (lf.folk.figures[a.key] as SettlementCrowd.Agent).r
		var was := int(row.get("person", 0))
		row["person"] = 1 if was == 0 else was
		var lay2 := await _fell(a)
		for _i in 4:
			if lay2:
				break
			row["person"] = was
			a = _pick(func(_r: Dictionary) -> bool: return true)
			if a == null:
				break
			row = (lf.folk.figures[a.key] as SettlementCrowd.Agent).r
			was = int(row.get("person", 0))
			row["person"] = 1 if was == 0 else was
			lay2 = await _fell(a)
		await _finish(a)
		await c.seconds(1.0)
		c.gate("LK8", lay2 and not book.dead.has(a.key) and (bool(lf.row_of(a.key).get("wounded", false)) or book.hurt.has(a.key)), "one of the Chronicle's own is up and away with a wound", "%s, hurt %s" % [_state(a.key), book.hurt])
		row["person"] = was
	else:
		c.gate("LK8", false, "somebody is about at noon", hers)
	a = _pick(func(r2: Dictionary) -> bool: return int(r2.get("person", 0)) == 0)      # (cloud SK's shots and spells, in the country)
	if a != null:
		var chest := a.pos + Vector3.UP * 1.1
		var met: Dictionary = lf.swept(chest + Vector3(6.0, 0.0, 0.0), chest - Vector3(1.0, 0.0, 0.0), null)
		var town: Dictionary = c.v.town_fighters().swept(chest + Vector3(6.0, 0.0, 0.0), chest - Vector3(1.0, 0.0, 0.0), null)
		var got: Dictionary = lf.struck_from_afar(a, "shot")
		c.gate("LK11", String(met.get("target_id", "")) != "" and town.is_empty() and not got.is_empty() and bool(got["f"]["meant"]) and c.v.fighters_about() == lf,
			"a shot finds them and is meant; Belorgard's own rules, asked alone, find nobody", "%s, %s" % [met.get("target_id", "nobody"), town])
	else:
		c.gate("LK11", false, "somebody is about for a shot")
	quit(await c.end("LAND KILLED"))
