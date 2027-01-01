extends RefCounted
## A board on the ground before a place, of square fields one stands on: whoever plays on it goes from field to field with his own feet.
## Fields are Vector2i from its middle, x to its right and y toward its front (the place's +z).

const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var m: PlaceMoment = null
var mid := Vector3.ZERO
var yaw := 0.0
var size_m := 1.1
var half := 3                              # fields from the middle to the rim
var _feet: Dictionary = {}                 # field -> its place on the ground, asked once


func _init(p_m: PlaceMoment, p_mid: Vector3, p_size: float, p_half: int) -> void:
	m = p_m
	mid = p_mid
	yaw = p_m.yaw
	size_m = p_size
	half = p_half


func on(f: Vector2i) -> bool:
	return maxi(absi(f.x), absi(f.y)) <= half


func rim(f: Vector2i) -> bool:
	return maxi(absi(f.x), absi(f.y)) == half


## The middle of a field, on the ground.
func at(f: Vector2i) -> Vector3:
	if not _feet.has(f):
		var q := PoiBody.turn(Vector2(f) * size_m, yaw)
		_feet[f] = m.foot(mid + Vector3(q.x, 0.0, q.y))
	return _feet[f]


## The field a point lies in, and how far from its middle (metres, the wider way).
func field(p: Vector3) -> Vector2i:
	var q := PoiBody.turn(Vector2(p.x - mid.x, p.z - mid.z), -yaw) / size_m
	return Vector2i(roundi(q.x), roundi(q.y))


func off(p: Vector3) -> float:
	var q := PoiBody.turn(Vector2(p.x - mid.x, p.z - mid.z), -yaw) / size_m
	return maxf(absf(q.x - roundf(q.x)), absf(q.y - roundf(q.y))) * size_m


## The one of the four ways that a look (x, z of the world) goes.
func way_of(look: Vector2) -> Vector2i:
	var q := PoiBody.turn(look, -yaw)
	return Vector2i(signi(roundi(signf(q.x))), 0) if absf(q.x) > absf(q.y) else Vector2i(0, signi(roundi(signf(q.y))))


func way_yaw(w: Vector2i) -> float:
	return yaw + atan2(float(w.x), float(w.y))


## The fewest moves from `start` to a state for which `done` holds, as the list of the moves; [] when there are none within `most`.
## next(state, move) -> the state after it, or null where it may not be made. States are compared by `hash`. For walkthroughs and hints.
static func search(start: Variant, moves: Array, next: Callable, done: Callable, most := 12, states := 200000) -> Array:
	var seen := {hash(start): true}
	var row: Array = [[start, []]]
	var i := 0
	while i < row.size() and i < states:
		var s: Variant = row[i][0]
		var way: Array = row[i][1]
		i += 1
		if way.size() >= most:
			continue
		for mv: Variant in moves:
			var to: Variant = next.call(s, mv)
			if to == null:
				continue
			if bool(done.call(to)):
				return way + [mv]
			var k := hash(to)
			if not seen.has(k):
				seen[k] = true
				row.append([to, way + [mv]])
	return []
