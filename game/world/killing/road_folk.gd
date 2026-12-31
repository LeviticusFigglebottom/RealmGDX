class_name RoadFolk
extends ValleyResidents
## The people of the road's parties in the shape TownFighters knows (cloud U, docs/cloud/u/KILLING.md), as LandFolk is for the country's places.
##
## Each figure of a party RoadLifeView has drawn near the player has one Agent here, read every tick. While TownFighters has hold of somebody
## (`external_hold`) the figure is led by this one (RoadLifeView.Body.led) and its party stands (RoadLife.stopped). Who has got away, or lies
## dead, is `gone`: their figure is seen no more. Whoever lies dead after a load has an Agent without a figure, made from the book's row.
## Nothing of ValleyResidents' own day is used.

const NEAR_M := 60.0
const LEG_M := 60.0                    # so far they run at once, away from him
const KEY := "road_"

var life: RoadLife = null
var view: RoadLifeView = null
var traffic: RoadTraffic = null        # Belorgard's own carts and walkers, read in the same shape (_read_traffic)
var book: RoadDead = null
var hero := Vector3.ZERO
var refs: Dictionary = {}              # key -> {sid, i, p: the party's record, body: RoadLifeView.Body or null}
var gone: Dictionary = {}              # key -> true
var scattered: Dictionary = {}         # sid -> its record: a group of `traffic` that is no party any more, but still in sight (RoadLife.broken for the others)
var _own: Dictionary = {}              # sid -> RoadLifeView.Body that stands for a group of `traffic`: the group's own arrays, nothing is copied
var _was: Dictionary = {}              # key -> where they were in the last tick


## Wherever a name of a house is asked for, theirs is out of his reach.
class Away extends BelorgardPlaces:
	var folk: RoadFolk = null

	func home(key: String) -> Dictionary:
		var to := folk.away_from_him(folk.by_key.get(key))
		return {"door": to, "out": Vector2(0, 1), "seat": to, "side": Vector2(1, 0)}

	func ground(p: Vector2) -> Vector3:
		return Vector3(p.x, folk.ground_at(p), p.y)


class Open extends TownNav:
	func plain_path(_from: Vector2, to: Vector2) -> PackedVector2Array:
		return PackedVector2Array([to])

	func find_path(_from: Vector2, to: Vector2, _hands := true) -> PackedVector2Array:
		return PackedVector2Array([to])

	func box_index_at(_p: Vector2, _inflate: float = INFLATE_M) -> int:
		return -1


static func make(rl: RoadLife, b: RoadDead, lv: LivingValley) -> RoadFolk:
	var f := RoadFolk.new()
	f.name = "RoadFolk"
	f.life = rl
	f.view = rl.view
	f.book = b
	f.traffic = lv.ai_director.traffic
	f.clock = lv.ai_director.clock
	f._rigs = rl.view._rigs
	f.world = lv.world
	f.world_seed = rl.view.world_seed
	var d := Away.new()
	d.folk = f
	f.places = d
	f.nav = Open.new()
	return f


## The two point at each other: let go by hand, or neither is ever freed.
func teardown() -> void:
	if places is Away:
		(places as Away).folk = null
	places = null
	nav = null
	refs.clear()
	if life != null:
		life.stopped.clear()
	if traffic != null and is_instance_valid(traffic):
		traffic.struck.clear()
		for g: RoadTraffic.Group in traffic.groups:
			g.led.clear()
	traffic = null
	_own.clear()
	life = null
	view = null
	super.teardown()


func alive() -> bool:
	return view != null and is_instance_valid(view) and life != null and life.view == view


static func key_of(sid: String, i: int) -> String:
	return "%s%s_%d" % [KEY, sid.replace(":", "-"), i]


func ground_at(p: Vector2) -> float:
	return float(world.call(&"stand_y_at", p.x, p.y))


# ------------------------------------------------------------------ every tick

## Before TownFighters looks: who is near him, and where they are.
func read(at: Vector3) -> void:
	hero = at
	_read_traffic(at)
	for key: String in refs.keys():
		var b: RoadLifeView.Body = refs[key]["body"]
		if b != null and _body(refs[key]["sid"]) != b:
			refs[key]["body"] = null
			b = null
		if external_hold.has(by_key[key].eid) or book.fallen.has(key):
			continue
		if b == null or not gone.has(key) and by_key[key].pos.distance_to(at) > NEAR_M + 15.0:
			_forget(key)
	for sid: String in view._bodies.keys() + _own.keys():
		var b := _body(sid)
		if b.ghost or b.pos.distance_to(at) > NEAR_M + 15.0 or b.walkers.size() < b.rigs.size():
			continue
		for i in b.rigs.size():
			var key := key_of(sid, i)
			if not refs.has(key) and is_instance_valid(b.rigs[i]):
				_take(key, sid, i, b.party, b)
	for key: String in book.fallen:
		var f: Dictionary = book.fallen[key]
		if not refs.has(key) and Vector2(float(f["pos"][0]) - at.x, float(f["pos"][2]) - at.z).length() < TownDead.DRAW_M:
			_take(key, String(f["sid"]), int(f["i"]), {"id": int(String(f["id"])), "role": f["role"], "kind": f["kind"], "names": []}, null)
			by_key[key].speaker = String(f["name"])
			by_key[key].phase = PH_INDOORS
			gone[key] = true
	for a: Agent in agents:
		var b: RoadLifeView.Body = refs[a.key]["body"]
		if b != null and not external_hold.has(a.eid) and not gone.has(a.key):
			refs[a.key]["p"] = b.party
			_read(a, b, int(refs[a.key]["i"]))


func _body(sid: String) -> RoadLifeView.Body:
	return _own.get(sid) if sid.begins_with(RoadDead.VALLEY) else view._bodies.get(sid)


const KINDS := {"cart": "carter", "mule_train": "carter", "pilgrim": "pilgrim", "hunter": "hunter"}

## The drawn groups of Belorgard's own traffic near him, each as a Body whose people, legs and `led` are the group's.
func _read_traffic(at: Vector3) -> void:
	if traffic == null or not is_instance_valid(traffic):
		_own.clear()
		return
	var seen := {}
	for g: RoadTraffic.Group in traffic.groups:
		if not g.drawn or g.rigs.is_empty() or g.rigs.size() < g.people or g.pos.distance_to(at) > NEAR_M + 15.0:
			continue
		var sid := book.valley_sid(g.id)
		seen[sid] = true
		var b: RoadLifeView.Body = _own.get(sid)
		if b == null or b.walkers != g.walkers:
			b = RoadLifeView.Body.new()
			b.sid = sid
			b.rigs = g.rigs
			b.looks = g.looks
			b.anims = g.anims
			b.walkers = g.walkers
			b.led = g.led
			b.party = {"sid": sid, "id": g.id, "kind": String(KINDS.get(g.type, "traveller")), "role": String(traffic._person_role(g)), "names": g.names, "road": g.road,
				"people": g.people, "state": "moving", "rides": false}
			_own[sid] = b
		b.party["s"] = g.s
		b.party["to"] = _bound_for(g)
		b.party["pos"] = g.pos
		b.pos = g.pos
		b.yaw = g.yaw
	for sid: String in _own.keys():
		if not seen.has(sid):
			_own.erase(sid)


## Inbound to the town; outbound to the nearest town of the country past the road's end, or as far as the valley goes.
func _bound_for(g: RoadTraffic.Group) -> String:
	var lv := world.get_parent() as LivingValley if world is Node else null
	if lv == null:
		lv = get_parent() as LivingValley
	if g.s_dir < 0.0 and lv != null:
		return lv.session.settlement_name()
	var end: Vector2 = traffic.road_point(g.road, float((traffic.roads[g.road] as Dictionary)["s1"]))["p"]
	var best := ""
	var bd := INF
	var dz := SettlementServices.design_of(lv) if lv != null else null
	for rec: Dictionary in dz.settlement_recs if dz != null else []:
		var d := (rec["pos"] as Vector2).distance_to(end)
		if d < bd and int(rec.get("settlement_id", 0)) != 0:
			bd = d
			best = SettlementServices.place_name(rec)
	return best if best != "" else RoadDead.words("far_end")


func _group_of(sid: String) -> int:
	return sid.get_slice(":", 1).to_int() if sid.begins_with(RoadDead.VALLEY) else 0


func _take(key: String, sid: String, i: int, p: Dictionary, b: RoadLifeView.Body) -> void:
	var a := Agent.new()
	a.key = key
	a.eid = AiData.key_id(key)
	refs[key] = {"sid": sid, "i": i, "p": p, "body": b}
	var who := _look_person(a)
	a.age = String(who["age_band"])
	a.person = {"key": key, "home": key, "look": {"sex": String(who["sex"]), "age_band": a.age}}
	var names: Array = p.get("names", [])
	a.speaker = String(names[i]) if i < names.size() else ""
	if i == 0:
		a.held_r = StringName(String(p.get("prop", "")))
	agents.append(a)
	by_key[key] = a
	if b != null:
		_read(a, b, i)


func _forget(key: String) -> void:
	var a: Agent = by_key[key]
	external_hold.erase(a.eid)
	agents.erase(a)
	for d: Dictionary in [by_key, refs, gone, _was]:
		d.erase(key)


func _read(a: Agent, b: RoadLifeView.Body, i: int) -> void:
	var at := b.walkers.at[i]
	a.pos = Vector3(at.x, ground_at(at), at.y)
	a.yaw = b.walkers.face[i]
	a.speed_now = b.walkers.speed(i)
	a.phase = PH_WALK if a.speed_now > 0.0 else PH_AT
	a.rig = b.rigs[i]
	a.look = b.looks[i]
	a.drawn = true
	a.target = at
	a.hidden_as_duelist = false


## After TownFighters has moved whom it holds: their figures do as they do, and the parties they belong to stand.
func write(dt: float) -> void:
	life.stopped.clear()
	if traffic != null and is_instance_valid(traffic):
		traffic.struck.clear()
		for sid: String in scattered:
			traffic.struck[_group_of(sid)] = true
	for a: Agent in agents:
		var r: Dictionary = refs[a.key]
		var b: RoadLifeView.Body = r["body"]
		var held := external_hold.has(a.eid)
		if held and String(r["sid"]).begins_with(RoadDead.VALLEY):
			traffic.struck[_group_of(r["sid"])] = true
		elif held:
			life.stopped[String(r["sid"])] = true
		if b == null:
			continue
		var i := int(r["i"])
		if not held and not gone.has(a.key):
			b.led.erase(i)
			_was.erase(a.key)
			continue
		var before: Vector3 = _was.get(a.key, a.pos)
		_was[a.key] = a.pos
		var hide := a.hidden_as_duelist or gone.has(a.key)
		var led: Dictionary = b.led.get(i, {})
		var stay := bool(led.get("stay", false)) or bool((r["p"] as Dictionary).get("rides", false)) and a.hidden_as_duelist
		if stay and not hide:                # he has got away on foot; the horse is not ridden by nobody
			hide = true
		b.led[i] = {"pos": a.pos, "yaw": a.yaw, "speed": minf(before.distance_to(a.pos) / dt, 5.0) if dt > 0.0 else 0.0, "hide": hide, "stay": stay}


## TownFighters is done with them.
func back_to_day(a: Agent) -> void:
	external_hold.erase(a.eid)
	a.hidden_as_duelist = false
	a.pose_kind = &""


## Their figure is seen no more: dead, or got away.
func is_gone(a: Agent) -> void:
	back_to_day(a)
	a.phase = PH_INDOORS
	gone[a.key] = true


## Those of party `sid` who are here and not gone.
func company(sid: String) -> Array[Agent]:
	var out: Array[Agent] = []
	for a: Agent in agents:
		if String(refs[a.key]["sid"]) == sid and not gone.has(a.key):
			out.append(a)
	return out


## So far away from him over the open ground: straight, or the nearest way to that which is dry and no wall of rock.
func away_from_him(a: Agent) -> Vector2:
	if a == null:
		return Vector2.ZERO
	var here := Vector2(a.pos.x, a.pos.z)
	var off := here - Vector2(hero.x, hero.z)
	off = off.normalized() if off.length() > 0.05 else Vector2(sin(a.yaw), cos(a.yaw))
	var lean := 0.25 * float(int(refs[a.key]["i"]) % 3 - 1)          # not all of them on one another's heels
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.4, -1.4]:
		var dir := off.rotated(lean + turn)
		var fit := true
		var y := a.pos.y
		for k in range(1, 7):
			var p := here + dir * LEG_M * float(k) / 6.0
			var gy := ground_at(p)
			fit = fit and absf(gy - y) < 7.0 and float(world.call(&"water_level_at", p.x, p.y)) < gy + 0.3
			y = gy
		if fit:
			return here + dir * LEG_M
	return here + off * LEG_M


# ------------------------------------------------------------------ their looks

func _look_person(a: Agent) -> Dictionary:
	var r: Dictionary = refs[a.key]
	if String(r["sid"]).begins_with(RoadDead.VALLEY) and traffic != null:
		var g := RoadTraffic.Group.new()       # (also for one who lies there after a load: the same face)
		g.id = _group_of(r["sid"])
		g.turn = String(r["sid"]).get_slice(":", 2).to_int()
		g.type = {"carter": "cart", "pilgrim": "pilgrim", "hunter": "hunter"}.get(String((r["p"] as Dictionary).get("kind", "")), "traveller")
		return traffic._look_person(g, int(r["i"]))
	var b := RoadLifeView.Body.new()
	b.party = r["p"]
	return view._look_person(b, int(r["i"]))


func _look_ctx(_a: Agent) -> Dictionary:
	return {culture = view.culture, wealth = &"common", variety = 1.0, gore = "off"}


func agent(key: String) -> Agent:
	return by_key.get(key)
