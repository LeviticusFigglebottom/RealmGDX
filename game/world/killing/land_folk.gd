class_name LandFolk
extends ValleyResidents
## The people of the country's places in the shape TownFighters knows (cloud U, docs/cloud/u/KILLING.md): so that there is one set of rules
## for whoever is struck, in Belorgard and in a hamlet of twelve, and not two.
##
## Each figure of SettlementCrowd near the player has one Agent here, read from them every tick. While TownFighters has hold of somebody
## (`external_hold`) it is the other way round: the crowd's figure is held (SettlementCrowd.Agent.held) and stands, walks and kneels as this one
## does; while their fighting body stands for them (`hidden_as_duelist`) the figure is not drawn (`elsewhere`).
## Nothing of ValleyResidents' own day is used: it is never set up, never ticked, and builds nothing.

const NEAR_M := 70.0
const CLOSE_M := 9.0                 # whoever is nearer than this is read every tick, the others LOOK_S apart while nothing is up
const LOOK_S := 0.5
const SLICE := 24                     # so many of the others a tick, in turn
const HIDES_MIN := 90.0                # who has run home from him stays behind the door so many minutes of the clock

var crowd: SettlementCrowd = null
var evening: TownEvening = null         # who sits in the inn he is near
var figures: Dictionary = {}           # key -> SettlementCrowd.Agent
var _in: Dictionary = {}               # key -> the clock minute (counted on, over days) until which they stay behind their door
var _was := {}                         # key -> where they were in the last tick, for the figure's gait
var _minutes := 0.0
var _min_was := -1.0
var _look_t := 0.0
var _close: Array[Agent] = []          # whoever was within CLOSE_M and a few steps more at the last look
var _turn_i := 0


class Doors extends BelorgardPlaces:
	var folk: LandFolk = null

	func home(lot: String) -> Dictionary:
		var tw := folk.town_with(lot)
		if tw == null:
			return super.home(lot)
		var d: Dictionary = tw.doors.get(lot, {})
		if not d.is_empty():
			var o: Vector3 = d["outside"]
			return {"door": Vector2(o.x, o.z), "out": Vector2(0, 1), "seat": Vector2(o.x, o.z), "side": Vector2(1, 0)}
		var b := ValleyLawTowns._building(tw, lot)
		return {"door": b.get("door", tw.rec["pos"]), "out": Vector2(0, 1), "seat": b.get("door", tw.rec["pos"]), "side": Vector2(1, 0)}

	func ground(p: Vector2) -> Vector3:
		var boards := folk.boards_at(p.x, p.y)
		return Vector3(p.x, folk.crowd.ground_y(p.x, p.y, 0.0) if is_nan(boards) else boards, p.y)


class Streets extends TownNav:
	var folk: LandFolk = null

	func plain_path(from: Vector2, to: Vector2) -> PackedVector2Array:
		var tw := folk.town_at(from)
		if tw == null:
			return PackedVector2Array([to])
		var i := box_index_at(from, 0.0)
		if i >= 0 and box_index_at(to, 0.0) != i:        # out of the house by its door, and then along the street
			var o: Vector2 = folk.places.home(String((tw.rec["buildings"] as Array)[i]["id"]))["door"]
			var out := PackedVector2Array([o])
			out.append_array(folk.crowd.way(tw, o, to))
			return out
		return folk.crowd.way(tw, from, to)

	func box_index_at(p: Vector2, inflate: float = INFLATE_M) -> int:
		var tw := folk.town_at(p)
		if tw == null:
			return -1
		var bs: Array = tw.rec["buildings"]
		for i in bs.size():
			var b: Dictionary = bs[i]
			var half := SettlementPlanner.own_half(b)
			var to := p - Vector2(b["pos"])
			if to.length() < half.length() + inflate and absf(to.dot(SettlementPlanner.in_world(b, Vector2(1, 0)))) < half.x + inflate \
					and absf(to.dot(SettlementPlanner.in_world(b, Vector2(0, 1)))) < half.y + inflate:
				return i
		return -1


static func make(sc: SettlementCrowd) -> LandFolk:
	var f := LandFolk.new()
	f.name = "LandFolk"
	f.crowd = sc
	f.clock = sc.clock
	f._rigs = sc._rigs
	f.world = sc.world
	f.world_seed = sc.world_seed
	var d := Doors.new()
	d.folk = f
	f.places = d
	var n := Streets.new()
	n.folk = f
	f.nav = n
	return f


## The three point at each other: let go by hand, or none of them is ever freed.
func teardown() -> void:
	if places is Doors:
		(places as Doors).folk = null
	if nav is Streets:
		(nav as Streets).folk = null
	places = null
	nav = null
	figures.clear()
	evening = null
	crowd = null
	super.teardown()


const BY_WALL_M := 1.5                # the room's plan ends at its cells; who is thrown against the wall lies up to a man's length past it (half a metre was too little: SK, 1 January). Asked only while he is in that room

## The height of the inn's boards at (x, z), NAN outside its room.
func boards_at(x: float, z: float) -> float:
	if evening == null or evening.room.is_empty():
		return NAN
	var plan := evening.room.get("ground", PackedVector2Array()) as PackedVector2Array
	var at := Vector2(x, z)
	var on := Geometry2D.is_point_in_polygon(at, plan)
	for i in plan.size():
		on = on or Geometry2D.get_closest_point_to_segment(at, plan[i], plan[(i + 1) % plan.size()]).distance_to(at) <= BY_WALL_M
	return float(evening.room["floor"]) if on else NAN


func alive() -> bool:
	return crowd != null and is_instance_valid(crowd) and not crowd._torn_down


func town_at(p: Vector2) -> SettlementCrowd.Town:
	for tw: SettlementCrowd.Town in crowd.towns:
		if tw.live and p.distance_to(tw.rec["pos"]) <= float(tw.rec.get("radius", 60.0)) + 60.0:
			return tw
	return null


func town_with(building: String) -> SettlementCrowd.Town:
	for tw: SettlementCrowd.Town in crowd.towns:
		if tw.live and tw.pieces.has(building):
			return tw
	return null


func town_of_key(key: String) -> SettlementCrowd.Town:
	var c: SettlementCrowd.Agent = figures.get(key, null)
	return c.town if c != null else crowd.town_of(key)


# ------------------------------------------------------------------ every tick

## Before TownFighters looks: who is near him, and where they are.
## `up`: somebody is struck, runs or fights: then everybody is read every tick.
func read(hero: Vector3, dt: float, up: bool) -> void:
	var m := clock.minute_f()
	if _min_was >= 0.0:
		_minutes += fposmod(m - _min_was, 1440.0)
	_min_was = m
	var at := Vector2(hero.x, hero.z)
	_look_t -= dt
	if _look_t > 0.0:
		for a: Agent in (agents if up else _close):
			_read_one(a)
		if not up:
			for _k in mini(SLICE, agents.size()):
				_turn_i = (_turn_i + 1) % agents.size()
				_read_one(agents[_turn_i])
		return
	_look_t = LOOK_S
	for key: String in figures.keys():
		var c: SettlementCrowd.Agent = figures[key]
		if c.town == null or not c.town.live or c.town.by_key.get(key) != c \
				or (c.pos2.distance_to(at) > NEAR_M + 15.0 and not external_hold.has(c.eid) and not _in.has(key)):
			_forget(key)
	for tw: SettlementCrowd.Town in crowd.towns:
		if not tw.live or at.distance_to(tw.rec["pos"]) > float(tw.rec.get("radius", 60.0)) + NEAR_M:
			continue
		for c: SettlementCrowd.Agent in tw.agents:
			if not figures.has(c.key) and c.pos2.distance_to(at) <= NEAR_M:
				_take(c)
	for key: String in _in.keys():
		if _minutes >= float(_in[key]):
			_in.erase(key)
			_let_go(key)
	_close.clear()
	for a: Agent in agents:
		if (figures[a.key] as SettlementCrowd.Agent).pos2.distance_squared_to(at) < (CLOSE_M + 4.0) * (CLOSE_M + 4.0):
			_close.append(a)
			_read_one(a)


func _read_one(a: Agent) -> void:
	var c: SettlementCrowd.Agent = figures.get(a.key)
	if c != null and c.town != null and not external_hold.has(a.eid):
		_read(a, c)


func _take(c: SettlementCrowd.Agent) -> void:
	var a := Agent.new()
	a.key = c.key
	a.eid = c.eid
	a.person = {"key": c.key, "home": String(c.r.get("home", "")), "look": {"sex": String(c.r.get("sex", "m")), "age_band": c.age}}
	a.speaker = c.name
	a.age = c.age
	agents.append(a)
	by_key[a.key] = a
	figures[a.key] = c
	_read(a, c)


func _forget(key: String) -> void:
	var a: Agent = by_key.get(key)
	external_hold.erase(a.eid)
	agents.erase(a)
	_close.erase(a)
	by_key.erase(key)
	figures.erase(key)
	_in.erase(key)
	_was.erase(key)


func _read(a: Agent, c: SettlementCrowd.Agent) -> void:
	crowd.stand(c)
	var sits: Dictionary = evening.seated.get(a.key, {}) if evening != null and not c.held else {}
	if not sits.is_empty():              # in the inn, of an evening: the bench and the body there are TownEvening's
		a.speaker = c.name
		a.pos = sits["pos"]
		a.yaw = float(sits["yaw"])
		if bool(sits["sit"]):
			a.pos.y = float(evening.room["floor"])
		a.phase = PH_AT
		a.speed_now = 0.0
		var there: StandIns = evening._people
		a.rig = there.rig_of(a.key) if there != null and is_instance_valid(there) else null
		a.drawn = a.rig != null
		a.target = Vector2(a.pos.x, a.pos.z)
		a.hidden_as_duelist = false
		a.summoned = false
		return
	a.speaker = c.name
	a.age = c.age
	a.pos = c.pos
	a.yaw = c.yaw
	a.phase = PH_INDOORS if _in.has(a.key) else c.phase
	a.speed_now = c.speed_now
	a.rig = c.rig if c.drawn else null
	a.look = c.look
	a.drawn = c.drawn
	a.target = (c.spots[c.entry] as Dictionary)["pt"] if c.entry < c.spots.size() else c.pos2
	a.hidden_as_duelist = false
	a.summoned = c.held                  # another matter leads them (a talk, the watch's errand)


## After TownFighters has moved whom it holds: their figures in the crowd do as they do.
func write(dt: float) -> void:
	if external_hold.is_empty():
		return
	for a: Agent in agents:
		var c: SettlementCrowd.Agent = figures[a.key]
		if not external_hold.has(a.eid) or c.town == null:
			continue
		c.held = true
		c.elsewhere = a.hidden_as_duelist
		c.phase = PH_AT
		c.pos2 = Vector2(a.pos.x, a.pos.z)
		c.base = c.pos2
		c.yaw = a.yaw
		c.pose = a.pose_kind
		var before: Vector2 = _was.get(a.key, c.pos2)
		c.led = (c.pos2 - before) / dt if dt > 0.0 and before.distance_to(c.pos2) < 1.0 else Vector2.ZERO
		c.speed_now = c.led.length()
		_was[a.key] = c.pos2
		if c.elsewhere and c.rig != null and is_instance_valid(c.rig):
			c.rig.visible = false


## TownFighters is done with them: behind their door for a while, or back to what they were at.
func back_to_day(a: Agent) -> void:
	external_hold.erase(a.eid)
	a.hidden_as_duelist = false
	a.pose_kind = &""
	var c: SettlementCrowd.Agent = figures.get(a.key)
	if c == null:
		return
	c.pose = &""
	c.pos2 = Vector2(a.pos.x, a.pos.z)
	c.base = c.pos2
	if a.phase == PH_INDOORS:
		stay_in(a.key, HIDES_MIN)
	else:
		c.elsewhere = false
		_was.erase(a.key)
		crowd.send_back(a.key)


## Behind the door they stand at, for `minutes` of the clock.
func stay_in(key: String, minutes: float) -> void:
	var c: SettlementCrowd.Agent = figures.get(key)
	if c == null:
		return
	_in[key] = _minutes + minutes
	c.held = true
	c.elsewhere = true
	c.led = Vector2.ZERO
	c.phase = PH_INDOORS


func _let_go(key: String) -> void:
	var c: SettlementCrowd.Agent = figures.get(key)
	_was.erase(key)
	if c == null:
		return
	c.elsewhere = false
	c.held = false
	c.synced = false                     # where the clock has them, as anybody who comes into view


## Is somebody kept behind their door by what they saw?
func hides(key: String) -> bool:
	return _in.has(key)


# ------------------------------------------------------------------ their looks

func look_again(a: Agent) -> NpcLook:
	var c: SettlementCrowd.Agent = figures[a.key]
	return NpcAssembler.look_for(crowd._look_person(c), crowd._look_ctx(c))


func look_again_soon(a: Agent, id: String) -> bool:
	if _rigs == null or not _rigs.threaded:
		return false
	var c: SettlementCrowd.Agent = figures[a.key]
	_rigs.request(id, crowd._look_person(c), crowd._look_ctx(c))
	return true


func agent(key: String) -> Agent:
	return by_key.get(key)


## Is `a` still one of a living place? (It falls asleep when he rides off, and its figures are gone in that very frame.)
func stands(a: Agent) -> bool:
	var c: SettlementCrowd.Agent = figures.get(a.key)
	return by_key.get(a.key) == a and c != null and c.town != null and c.town.live
