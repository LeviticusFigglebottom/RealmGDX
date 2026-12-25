extends RefCounted
## The beasts of a body that do not stand where they are drawn all day (row `beasts`, `out`): a flock that grazes the slope before the
## place by day and lies in its fold by night, and the dog that is by its master. Whoever looks on sees them walk; where nobody
## looks, or when the hour leapt, they are where they would be by now. PoiBodyStand owns one for a standing body.
##   out: {"hours": [from, to], "graze": [nearest, furthest]}    out on the land before the place, metres from its edge
##   out: {"hours": [from, to], "by": "person:day"}              beside whoever stands at that hook
##   out: ..., "shut": "fold", "gate": "act:fold"                where that act was done they stay in; the hook they come out by

const WALK_MPS := 0.75
const DOG_MPS := 1.5
const RISE_MPS := 1.5                    # how fast its feet find another height (a yard's edge)
const STAY_H := [0.12, 0.35]             # hours of the day before a beast looks for other grass
const APART_M := 1.7
const STEEP := 0.55                      # rise over a metre: no beast grazes there

var beasts: Array = []                   # [{row, home, home_yaw, rec: StandIns' beast, out: bool, spot, till, way, seed}]
var mid := Vector2.ZERO
var yaw := 0.0
var half := Vector2.ZERO
var floor_y := 0.0
var terrain: WildPlaces.Terrain = null
var way_of := Callable()                 # (from, to) -> PackedVector3Array: round what stands in the yard
var floor_of := Callable()               # (x, z) from its middle -> the yard's height there over `floor_y`, NAN: the land's own
var gate := Vector3.INF                  # where they come out of the fold
var front := Vector3.INF
var _started := false


static func wanted(rows: Array) -> bool:
	return rows.any(func(b: Dictionary) -> bool: return b.has("out"))


func add(row: Dictionary, home: Vector3, home_yaw: float, rec: Dictionary) -> void:
	beasts.append({"row": row, "home": home, "home_yaw": home_yaw, "rec": rec, "out": false, "spot": home, "till": -1.0, "way": PackedVector3Array(),
		"seed": hash([snappedf(home.x, 0.1), snappedf(home.z, 0.1), beasts.size()])})


## The body was grown again round them: they are where they were.
func take_over(old: RefCounted) -> void:
	if old == null or (old.get(&"beasts") as Array).size() != beasts.size():
		return
	_started = true
	for i in beasts.size():
		var was: Dictionary = (old.get(&"beasts") as Array)[i]
		var b: Dictionary = beasts[i]
		for k: String in ["out", "spot", "till", "way", "face"]:
			if was.has(k):
				b[k] = was[k]
		for k: String in ["pos", "at", "yaw", "clip"]:
			(b["rec"] as Dictionary)[k] = (was["rec"] as Dictionary)[k]


## Twice a second: `hour` of the day, `at_once`: nobody saw where they were. `did`: the acts done there -> how long ago.
func tend(hour: float, at_once: bool, hooks: Callable, did: Dictionary) -> void:
	at_once = at_once or not _started
	_started = true
	for i in beasts.size():
		var b: Dictionary = beasts[i]
		var o: Dictionary = (b["row"] as Dictionary).get("out", {})
		if o.is_empty():
			continue
		var hs: Array = o["hours"]
		var out := PoiBodyStand.hour_in(hour, float(hs[0]), float(hs[1])) and not did.has(String(o.get("shut", "-")))
		if o.has("by"):
			if out == bool(b["out"]) and not at_once:
				continue
			var by: Array = hooks.call(String(o["by"])) if out else []
			b["out"] = out and not by.is_empty()
			if not bool(b["out"]):
				_to(b, b["home"], b["home_yaw"], at_once, PackedVector3Array())
				continue
			var face := float(by[0]["yaw"])
			var beside := (by[0]["pos"] as Vector3) + Basis(Vector3.UP, face) * Vector3(1.1, 0.0, 0.45)
			_to(b, beside, face + 0.35, at_once, _by_yard((b["rec"] as Dictionary)["pos"], beside))
			continue
		var turned := out != bool(b["out"])
		if not turned and not at_once and (not out or hour < float(b["till"]) and hour > float(b["till"]) - 1.0 or not (b["way"] as PackedVector3Array).is_empty()):
			continue
		b["out"] = out
		if not out:
			var back := PackedVector3Array() if gate == Vector3.INF else _by_yard(front, gate)
			if gate != Vector3.INF:
				back.append(gate)
			_to(b, b["home"], b["home_yaw"], at_once, back)
			continue
		var n := int(hour * 6.0)
		var r := RandomNumberGenerator.new()
		r.seed = hash([b["seed"], n])
		b["till"] = hour + lerpf(float(STAY_H[0]), float(STAY_H[1]), r.randf())
		var m: Array = o["graze"]
		var spot := graze_at(i, r, float(m[0]), float(m[1]), b["spot"] if not turned and not at_once else Vector3.INF)
		if spot == Vector3.INF:
			if turned or at_once:
				b["out"] = false                          # no grass there for it: it stays by the rack
				_to(b, b["home"], b["home_yaw"], at_once, PackedVector3Array())
			continue
		var way := PackedVector3Array()
		if turned and gate != Vector3.INF:
			way.append(gate)
			way.append_array(_by_yard(gate, front))
		_to(b, spot, r.randf() * TAU, at_once, way)


## Grass for beast `i`: before the place, off roads, water, woods and steep ground, no nearer to another than APART_M; near `last`, where
## it has one. Vector3.INF where there is none.
func graze_at(i: int, r: RandomNumberGenerator, near_m: float, far_m: float, last: Vector3) -> Vector3:
	for t in 40:
		var p := Vector2.ZERO
		if last != Vector3.INF and t < 20:
			var a := r.randf() * TAU
			p = Vector2(last.x, last.z) + Vector2(cos(a), sin(a)) * r.randf_range(1.5, 4.5)
		else:
			p = mid + PoiBody.turn(Vector2(r.randf_range(-1.0, 1.0) * (half.x + 4.0), half.y + r.randf_range(near_m, far_m)), yaw)
		var off := PoiBody.turn(p - mid, -yaw)
		if off.y < half.y + near_m or off.y > half.y + far_m or absf(off.x) > half.x + 6.0:
			continue
		if not grass(p) or beasts.any(func(q: Dictionary) -> bool: return not is_same(q, beasts[i]) and bool(q["out"]) and Vector2(q["spot"].x, q["spot"].z).distance_to(p) < APART_M):
			continue
		return Vector3(p.x, terrain.height(p.x, p.y), p.y)
	return Vector3.INF


func grass(p: Vector2) -> bool:
	if terrain.road_edge(p.x, p.y) < 1.5 or terrain.river_edge(p.x, p.y) < 2.0 or not terrain.building_clear(p.x, p.y) or terrain.forest(p.x, p.y) > 0.45:
		return false
	return absf(terrain.height(p.x + 0.5, p.y) - terrain.height(p.x - 0.5, p.y)) < STEEP and absf(terrain.height(p.x, p.y + 0.5) - terrain.height(p.x, p.y - 0.5)) < STEEP


func _by_yard(from: Vector3, to: Vector3) -> PackedVector3Array:
	return way_of.call(from, to) if way_of.is_valid() and from != Vector3.INF and to != Vector3.INF else PackedVector3Array()


func _to(b: Dictionary, at: Vector3, face: float, at_once: bool, way: PackedVector3Array) -> void:
	b["spot"] = at
	b["face"] = face
	var rec: Dictionary = b["rec"]
	if at_once:
		b["way"] = PackedVector3Array()
		rec["pos"] = Vector3(at.x, _y(at), at.z)
		rec["at"] = rec["pos"]                                  # it did not run there
		rec["yaw"] = face
		rec["clip"] = _rests(b)
		return
	way.append(at)
	b["way"] = way


## What it does where it has got to.
func _rests(b: Dictionary) -> String:
	var row: Dictionary = b["row"]
	if not bool(b["out"]):
		return String(row.get("clip", "stand"))
	return "sit" if (row["out"] as Dictionary).has("by") else "graze"


func step(dt: float) -> void:
	for b: Dictionary in beasts:
		var way: PackedVector3Array = b["way"]
		if way.is_empty():
			continue
		var rec: Dictionary = b["rec"]
		var pos: Vector3 = rec["pos"]
		var to := Vector2(way[0].x - pos.x, way[0].z - pos.z)
		var go := (DOG_MPS if (b["row"]["out"] as Dictionary).has("by") else WALK_MPS) * dt
		if to.length() <= go:
			pos.x = way[0].x
			pos.z = way[0].z
			way.remove_at(0)
			b["way"] = way
			if way.is_empty():
				rec["yaw"] = b["face"] if not bool(b["out"]) or (b["row"]["out"] as Dictionary).has("by") else rec["yaw"]
				rec["clip"] = _rests(b)
		else:
			var s := to.normalized() * go
			pos.x += s.x
			pos.z += s.y
		pos.y = move_toward(pos.y, _y(pos), maxf(RISE_MPS * dt, absf(pos.y - _y(pos)) - 1.0))
		rec["pos"] = pos


## What it stands on: the yard's own ground within it (raised under the fold, fallen away beside it), the land outside.
func _y(p: Vector3) -> float:
	var q := PoiBody.turn(Vector2(p.x, p.z) - mid, -yaw)
	if absf(q.x) > half.x or absf(q.y) > half.y:
		return terrain.height(p.x, p.z)
	var up: float = floor_of.call(q.x, q.y) if floor_of.is_valid() else 0.0
	return terrain.height(p.x, p.z) if is_nan(up) else floor_y + up
