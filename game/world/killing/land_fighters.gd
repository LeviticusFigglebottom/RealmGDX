class_name LandFighters
extends TownFighters
## The people of the country's hamlets, villages and towns when somebody raises a hand to them (cloud U, docs/cloud/u/KILLING.md).
## The rules are TownFighters' (who is warned, who strikes back, who runs, who goes down and by which blow they die), the people are
## LandFolk's; what is here is what is otherwise in the country: who counts as the watch, whom the people's store has to be told of
## first, the book of the dead (LandDead), and that nobody is a wall: whom a story needs gets away with a wound.

var folk: LandFolk = null
var horn: LandHorn = null
var traces: LandTraces = null
var kin: LandKin = null
var graves: LandGraves = null
var named_now := false                # was his face known in the deed of this moment (no hood)?
var _book_s := 0.0
var _seen_rev := -1
var _seen_crowd := 0
const BOOK_EVERY_S := 1.0


class Bodies extends TownDead:
	func candidates(pos: Vector3) -> Array:
		var g := (_tf as LandFighters).graves
		return super.candidates(pos) + (g.candidates(pos) if g != null and is_instance_valid(g) else [])

	func prompt_for(t: Dictionary) -> String:
		return "[@interact] " + (_tf as LandFighters).graves.words(t, false) if String(t["ref"]).begins_with("grave:") else super.prompt_for(t)

	func use(t: Dictionary) -> bool:
		if not String(t["ref"]).begins_with("grave:"):
			return super.use(t)
		_tf.valley().hud.show_toast((_tf as LandFighters).graves.words(t, true))
		return true

	func _lives() -> Dictionary:
		var b := (_tf as LandFighters).book()
		return {"fallen": b.fallen} if b != null else {}

	func search(key: String) -> bool:
		var got := super.search(key)
		var d: Dictionary = (_tf as LandFighters).book().dead.get(key, {})
		if got and not d.is_empty():
			d["loot"] = true
		return got

	func _in_the_book(_key: String) -> void:
		pass                             # they were entered with the first blow (LandFighters._step_in)

	func _home(a: ValleyResidents.Agent) -> void:
		a.seated = false
		a.phase = ValleyResidents.PH_INDOORS
		a.hidden_as_duelist = false
		(_tf as LandFighters).folk.back_to_day(a)


func _init(lv: Node) -> void:
	super._init(lv)
	dead = Bodies.new(self)
	horn = LandHorn.new(self)
	traces = LandTraces.new(self)
	kin = LandKin.new(self)


func book() -> LandDead:
	var lv := valley()
	return LandDead.of(lv.session) if lv != null and lv.session != null else null


func laws() -> ValleyLawTowns:
	var life := ValleyLawLife.of(valley())
	return life.towns_of(valley()) if life != null else null


func _res() -> ValleyResidents:
	return folk if folk != null and is_instance_valid(folk) and folk.alive() else null


# ------------------------------------------------------------------ every tick

func tick(dt: float) -> void:
	var lv := valley()
	if lv == null or lv.player_actor == null:
		return
	var crowd := SettlementTalk.crowd_of(lv)
	if folk != null and (not is_instance_valid(folk) or not folk.alive() or folk.crowd != crowd):
		_leave()
	if crowd == null or crowd.clock == null:
		return
	_keep_book(lv, crowd, dt)
	kin.tick(dt)
	if crowd.live_towns().is_empty() and rows.is_empty() and dead.bodies.is_empty():
		return
	if folk == null:
		folk = LandFolk.make(crowd)
		lv.add_child(folk)
	folk.evening = evening_of(lv)
	var enc := _enc()
	if enc != null and enc.floor_fn != Callable(self, &"boards_at"):
		enc.floor_fn = Callable(self, &"boards_at")
	folk.read(lv.player_actor.global_position, dt, not rows.is_empty() or not runs.is_empty() or beasts.up())
	for e: int in rows.keys():             # the place fell asleep about them
		if not folk.stands((rows[e]["a"] as ValleyResidents.Agent)):
			_enc().remove_battle_fighter(String(rows[e]["f"]["id"]))
			rows.erase(e)
	super.tick(dt)
	horn.tick(dt)
	traces.tick(dt)
	folk.write(dt)


## The height of the inn's boards at (x, z), NAN outside its room: whoever fights, falls or lies there does so on them.
func boards_at(x: float, z: float) -> float:
	var ev := folk.evening if folk != null and is_instance_valid(folk) else null
	if ev == null or ev.room.is_empty() or not Geometry2D.is_point_in_polygon(Vector2(x, z), ev.room.get("ground", PackedVector2Array()) as PackedVector2Array):
		return NAN
	return float(ev.room["floor"])


static func evening_of(lv: LivingValley) -> TownEvening:
	var life := ValleyLife.of(lv)
	var tl := (life.provider("townlife") as TownLife) if life != null else null
	return tl.handlers.get("evening") as TownEvening if tl != null else null


func _leave() -> void:
	for e: int in rows.keys():
		if _enc() != null:
			_enc().remove_battle_fighter(String(rows[e]["f"]["id"]))
	horn.close()
	rows.clear()
	runs.clear()
	beasts.clear()
	_wait = {}
	_eyed = null
	for key: String in dead.bodies.keys():
		if _enc() != null:
			_enc().remove_battle_fighter(String((dead.bodies[key] as Dictionary)["id"]))
	dead.bodies.clear()
	if folk != null and is_instance_valid(folk):
		folk.queue_free()
	folk = null


## The days go on in the book, and the crowd is told: whose place is empty, who has taken one.
func _keep_book(lv: LivingValley, crowd: SettlementCrowd, dt: float) -> void:
	var b := book()
	if b == null:
		return
	_book_s -= dt
	if _book_s <= 0.0:
		_book_s = BOOK_EVERY_S
		for x: Dictionary in b.advance(TownMemory.tick_of(lv.session), crowd.seed_val, _store()):
			_happened(x)
	if not b.graves.is_empty() or graves != null:
		if graves == null or not is_instance_valid(graves):
			graves = LandGraves.new().setup(self)
			lv.add_child(graves)
		graves.tick(dt, lv, crowd, b)
	if b.rev == _seen_rev and _seen_crowd == crowd.get_instance_id():
		return
	_seen_rev = b.rev
	_seen_crowd = crowd.get_instance_id()
	crowd.take_after(b)
	var tl := (ValleyLife.of(lv).provider("townlife") as TownLife) if ValleyLife.of(lv) != null else null
	if tl != null and tl.handlers.get("city") is TownCity:
		(tl.handlers["city"] as TownCity).people_changed()
	var talk := lv.get_node_or_null(SettlementTalk.NODE_NAME) as SettlementTalk
	if talk != null and not talk.is_open():
		talk.books.clear()                 # (made anew at the next talk, with the names the place has now)


## What the days have brought is known in the place: somebody was found whom nobody saw die.
func _happened(x: Dictionary) -> void:
	var d: Dictionary = x["d"]
	if String(x["what"]) == "found" and not bool(d["named"]):
		_talked_of(d, "slain")


## The place speaks of it, and after some days the next ones do (TownMemory).
func _talked_of(d: Dictionary, kind: String) -> void:
	var lv := valley()
	if kind == "blood":
		kin.owed(d)
	TownMemory.note(lv.session, lv.local_slot, int(String(d["sid"])), TownMemory.ALL, kind, "%s|%s" % [d["name"], d["place"]])


# ------------------------------------------------------------------ what is otherwise here

func _is_guard(a: ValleyResidents.Agent) -> bool:
	var c: SettlementCrowd.Agent = folk.figures.get(a.key)
	return c != null and c.town != null and laws() != null and laws().is_watch(c.town, c.r)


## Whoever is struck, or fights, is in the people's store from then on: the law, the watch and a grave ask there.
func _step_in(a: ValleyResidents.Agent, made := {}) -> Dictionary:
	_enter(a)
	return super._step_in(a, made)


func _enter(a: ValleyResidents.Agent) -> void:
	var c: SettlementCrowd.Agent = folk.figures.get(a.key)
	if c != null and c.town != null and _store() != null:
		laws().enrol(_store(), c.town, c.r)


func _in_hall(_at: Vector3) -> bool:
	return false


func _lifted_against(a: ValleyResidents.Agent, r: Dictionary, sure: bool, with := "", deadly := true) -> void:
	if String(r["f"]["state"]) == "floored" and not TownDead.young(a.age) and dead.needed_by(a.key) == "":
		var why := needed(a)
		if why != "" and (deadly if with != "" else valley().fight_archetype(0) != "unarmed"):
			_gets_away(a, r)
			return
	super._lifted_against(a, r, sure, with, deadly)


## Whom the world cannot do without yet: one of the Chronicle's own people, whose life and death are its to tell.
func needed(a: ValleyResidents.Agent) -> String:
	var c: SettlementCrowd.Agent = folk.figures.get(a.key)
	return "chronicle" if c != null and int(c.r.get("person", 0)) != 0 else ""


## The blow that would have been their death finds them rolled aside: they are up and gone, hurt, and nobody sees them for some days.
func _gets_away(a: ValleyResidents.Agent, r: Dictionary) -> void:
	var f: Dictionary = r["f"]
	f["meant"] = false
	(f["actor"] as EncounterActor).set(&"mortal", false)
	f["state_t"] = maxf(float(f["state_t"]), DOWN_S)
	r["last_at"] = _t
	r["wounded"] = true
	valley().hud.show_toast(ScreenWords.w("valley.land_dead.gets_away", {"name": a.speaker}))


func _step_out(r: Dictionary, indoors: bool) -> void:
	super._step_out(r, indoors)
	if bool(r.get("wounded", false)) and book() != null:
		book().wound((r["a"] as ValleyResidents.Agent).key, ValleyLivesLife.today(valley()))


## `rec`, the deed: when it is a killing, the book has it too.
func _alarm(rec: Dictionary, victim: ValleyResidents.Agent, killing := false) -> void:
	named_now = bool(rec.get("identified", true))
	if killing:
		var c: SettlementCrowd.Agent = folk.figures.get(victim.key)
		var seen: bool = not (rec.get("witnesses", []) as Array).is_empty() or c != null and horn.on.get("tw") == c.town      # the whole place is up for what he did before
		if c != null and c.town != null:
			var d := book().enter(c.town.rec, c.town.cast, c.r, TownMemory.tick_of(valley().session), int(rec.get("event", 0)), seen, seen and bool(rec.get("identified", true)))
			d["hood"] = not bool(rec.get("identified", true))
			book().stain[str(valley().local_slot)] = TownMemory.tick_of(valley().session)
			if not seen:
				traces.unseen(victim.key)
			if seen:
				_talked_of(d, "blood" if bool(d["named"]) else "slain")
	super._alarm(rec, victim, killing)
	var v: SettlementCrowd.Agent = folk.figures.get(victim.key)
	if v != null and v.town != null and (not killing or not (rec.get("witnesses", []) as Array).is_empty() or horn.on.get("tw") == v.town):      # who lives cries out themselves
		horn.raise(v.town, victim, int(rec.get("event", 0)), killing)


func _run_on(x: Dictionary, res: ValleyResidents, hero: RigActor, dt: float) -> void:
	if String(x["what"]) == "horn" and int(x["i"]) >= (x["way"] as PackedVector2Array).size():
		x["what"] = "away"
		horn.blown()
	super._run_on(x, res, hero, dt)


func _say(a: ValleyResidents.Agent, what: String, n: int) -> void:
	if what != "neighbour":
		super._say(a, what, n)
		return
	last_said = ScreenWords.w("valley.land_dead.neighbour_%d" % (1 + posmod(a.eid + int(_t), n)))
	BarkLabel.spawn(_res(), a.pos + Vector3(0.0, 1.95, 0.0), last_said, 2.6, 60, a.eid)
	WorldSound.utter(valley(), {"id": a.eid, "sex": String((a.person["look"] as Dictionary)["sex"])}, last_said, a.pos + Vector3.UP * 1.55, true)


## (Nobody is read while no such people are near him: then a shot has met none of them.)
func by_eid(eid: int) -> ValleyResidents.Agent:
	return super.by_eid(eid) if _res() != null else null
