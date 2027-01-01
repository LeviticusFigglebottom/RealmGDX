class_name BeastFear
extends RefCounted
## Cloud WE, by the lead's word (docs/cloud/we/fear.md): who runs from a beast of the wild. Questions only, for whoever keeps people: the road's
## (RoadLife, WildEncounters) and those of villages and towns (lane U). Nothing is kept here, nobody is moved; the numbers are data's
## (data/surfacing/beast_fear.json).
##
##   near     the nearest beast that is up and about and that one at a place can see or hear: {pos, species, m, id}, {} for none
##   answer   what fits one of this role and age: run, stand (who bears arms), with (a child goes with its elder)
##   refuge   the nearest door to run to that does not lead past the beast: {pos, id}, {} for none
##   away     which way off a line leads from it: +1 or -1 along `dir`
##   over     none of them is within the larger distance any more
##
## Asked of the lairs that stand now (WildMonsters), a handful. A deer, a fox, a tame dog are no beasts of the wild and frighten nobody.

const PATH := "surfacing/beast_fear.json"
const RUN := &"run"
const STAND := &"stand"
const WITH := &"with"
const EYE := Vector3(0.0, 1.5, 0.0)
const ITS := Vector3(0.0, 0.8, 0.0)

static var off := false                # tests only: nobody asks, as it was until 1 January
static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(PATH)
		_doc = d if d is Dictionary else {}
	return _doc


static func num(key: String) -> float:
	return float((doc().get("numbers", {}) as Dictionary).get(key, 0.0))


static func _wild(lv: Node) -> WildMonsters:
	var w: Variant = lv.get(&"world") if is_instance_valid(lv) else null
	var wm: Variant = (w as Object).get(&"wild_monsters") if w is Object and is_instance_valid(w) else null
	return wm as WildMonsters if wm is WildMonsters and is_instance_valid(wm) else null


## Alive, and to be feared: it hunts, warns, eats or walks its round. One asleep in its lair is not seen for what it is.
static func is_up(b: WildBestiary, rec: Dictionary) -> bool:
	return bool(rec.alive) and not b.buried(rec) and (bool(rec.awake) or b.mood != "" or String(rec.get("doing", "rest")) in ["walk", "stand", "feed"])


## `m`: another distance than seen_m; `plain`: that distance as it is, by eye or not (over).
static func near(lv: Node, pos: Vector3, m := 0.0, plain := false) -> Dictionary:
	var wm := null if off else _wild(lv)
	if wm == null:
		return {}
	var best := {}
	var reach := m if m > 0.0 else num("seen_m")
	var hears := minf(reach, num("heard_m"))
	if not plain:
		var we := WeWeatherLife.on(lv)
		reach = maxf(hears, reach * (we.eyes() if we != null else 1.0))
	for b: WildBestiary in wm.all():
		for rec: Dictionary in b.occupants:
			if not is_up(b, rec):
				continue
			var at := b.cell_to_world(rec.cell)
			var d := at.distance_to(pos)
			if d >= reach or not best.is_empty() and d >= float(best["m"]) or not plain and d > hears and not _seen(lv, pos, at):
				continue
			best = {"pos": at, "species": b.species, "m": d, "id": b.get_instance_id()}
	return best


## Nothing stands between them: no house, no hill.
static func _seen(lv: Node, from: Vector3, at: Vector3) -> bool:
	var w := lv.get(&"world") as Node3D
	if w == null or not w.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(from + EYE, at + ITS, 1)
	return w.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


static func answer(role: String, age := "adult") -> StringName:
	if age in (doc().get("with", []) as Array):
		return WITH
	return STAND if role in (doc().get("stand", []) as Array) else RUN


static func refuge(lv: Node, pos: Vector3, beast: Vector3) -> Dictionary:
	var wm := _wild(lv)
	if wm == null:
		return {}
	var me := Vector2(pos.x, pos.z)
	var it := Vector2(beast.x, beast.z)
	for row: Array in wm._doors(me, num("refuge_m")):
		var door: Vector2 = row[1]
		var nearest := Geometry2D.get_closest_point_to_segment(it, me, door)
		if nearest.distance_to(it) < me.distance_to(it) - 1.0 or door.distance_to(it) < me.distance_to(it):
			continue                                        # past it, or toward it
		var at := Vector3(door.x, pos.y, door.y)
		if _seen(lv, pos, at):
			return {"pos": at, "id": String(row[2])}
	return {}


## +1 when going on along `dir` leads away from it, -1 when turning back does.
static func away(pos: Vector3, dir: Vector3, beast: Vector3) -> float:
	return -1.0 if dir.dot(beast - pos) > 0.0 else 1.0


## Whoever wants to hear that somebody got away from one and goes on (lane U: the tale reaches the next place): called with (lv, at, species).
static var hears: Array[Callable] = []

static func got_away(lv: Node, at: Vector3, species: String) -> void:
	hears = hears.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in hears:
		c.call(lv, at, species)


static func over(lv: Node, pos: Vector3) -> bool:
	return near(lv, pos, num("clear_m"), true).is_empty()


## What they say it was ("a wolf"): the species' own name in this theme.
static func word(species: String) -> String:
	var n := String((WildEncounterDirector.species_names().get(species, {}) as Dictionary).get("name", "")).to_lower()
	if n == "":
		return String((doc().get("words", {}) as Dictionary).get("some", ""))
	return ("an " if n.left(1) in ["a", "e", "i", "o", "u"] else "a ") + n
