class_name RoadBreaks
extends RefCounted
## Where a road can no longer be driven (lane DG, docs/cloud/dg/WAYS.md "A road dug through"): a ditch or a way of
## EarthWays across it, a heap, or a wall. RoadTraffic's carts ask here: they go round over the open ground beside it
## where a cart has room, else they stand off it, say so, and after a while turn back. Whoever goes on foot finds a way
## of their own (HandBars through GroupWalk). Read again when HandBars has changed, and only where a road and something
## made by hands lie together. Numbers and words: data/ai/earth.json "carts". Main thread only.

const STEP := 0.25
const BIG := 1.0e9

## Tests only: the carts know nothing of it, as it was.
static var off := false

var world: Object = null
var space: Node3D = null                 # whose physics space is asked for trunks and walls beside the road
var by_road: Dictionary = {}             # road id -> [{a, b (metres along it), side (metres to the right going out; NAN: no way round)}]
var last_us := 0                         # what the last reading took
var _seen := -1
var _wait := 0.0


static func num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q24(key)
	ValleyLife.QE("road_breaks.num", _qt)
	return _qr


static func num_q24(key: String) -> float:
	return float((AiData.load_doc("earth").get("carts", {}) as Dictionary)[key])


static func words(blame: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = words_q24(blame)
	ValleyLife.QE("road_breaks.words", _qt)
	return _qr


static func words_q24(blame: int) -> String:
	var l: Array = (AiData.load_doc("earth").get("words", {}) as Dictionary)["cart_stopped"]
	return String(l[posmod(blame, l.size())])


## `tr` a RoadTraffic. Something changed near a road: its breaks are read anew, at most every half second.
func tick(tr: Node3D, roads: Dictionary, dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q24(tr, roads, dt)
	ValleyLife.QE("road_breaks.tick", _qt)


func tick_q24(tr: Node3D, roads: Dictionary, dt: float) -> void:
	_wait -= dt
	if off:
		by_road.clear()
		_seen = -1
		return
	if _seen == HandBars.version or _wait > 0.0 and _seen >= 0:
		return
	_seen = HandBars.version
	_wait = 0.5
	var t0 := Time.get_ticks_usec()
	world = tr.get(&"world") as Object
	space = tr
	by_road.clear()
	if not HandBars.nothing():
		for id: String in roads:
			var list := _read(tr, id, roads[id])
			if not list.is_empty():
				by_road[id] = list
	last_us = Time.get_ticks_usec() - t0


## The next break before a cart at `s` going `dir` (+1 out): {gap (metres to its near edge, below 0: it stands in it), a,
## b, side}, or {}.
func ahead(id: String, s: float, dir: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ahead_q24(id, s, dir)
	ValleyLife.QE("road_breaks.ahead", _qt)
	return _qr


func ahead_q24(id: String, s: float, dir: float) -> Dictionary:
	var best := {}
	for br: Dictionary in by_road.get(id, []):
		var gap := (float(br["a"]) - s) if dir > 0.0 else (s - float(br["b"]))
		if gap < float(br["a"]) - float(br["b"]):
			continue                                          # behind it
		if best.is_empty() or gap < float(best["gap"]):
			best = {"gap": gap, "a": br["a"], "b": br["b"], "side": br["side"]}
	return best


## Where a cart at `s` drives, in metres to the right of the road's middle going out, `lane` being where it would.
func lateral(id: String, s: float, lane: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = lateral_q24(id, s, lane)
	ValleyLife.QE("road_breaks.lateral", _qt)
	return _qr


func lateral_q24(id: String, s: float, lane: float) -> float:
	for br: Dictionary in by_road.get(id, []):
		var side := float(br["side"])
		if is_nan(side):
			continue
		var k := _share(s, float(br["a"]), float(br["b"]), side)
		if k > 0.0:
			return lerpf(lane, side, k)
	return lane


static func _ramp(side: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ramp_q24(side)
	ValleyLife.QE("road_breaks._ramp", _qt)
	return _qr


static func _ramp_q24(side: float) -> float:
	return maxf(6.0, absf(side) * 2.0)


## 0 on the road .. 1 on the way round: past the hole with its whole length before it turns in again.
static func _share(s: float, a: float, b: float, side: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _share_q24(s, a, b, side)
	ValleyLife.QE("road_breaks._share", _qt)
	return _qr


static func _share_q24(s: float, a: float, b: float, side: float) -> float:
	var hold := num("length_m")
	var off := maxf(maxf(a - hold - s, s - b - hold), 0.0)
	return smoothstep(0.0, 1.0, 1.0 - off / _ramp(side))


func _bad(p: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _bad_q24(p)
	ValleyLife.QE("road_breaks._bad", _qt)
	return _qr


func _bad_q24(p: Vector2) -> bool:
	if HandBars.state(HandBars.cell(p), false) >= HandBars.CLIMB:
		return true
	return world != null and world.has_method(&"natural_y_at") and absf(float(world.call(&"ground_y_at", p.x, p.y)) - float(world.call(&"natural_y_at", p.x, p.y))) > 0.6


func _read(tr: Node3D, id: String, r: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _read_q24(tr, id, r)
	ValleyLife.QE("road_breaks._read", _qt)
	return _qr


func _read_q24(tr: Node3D, id: String, r: Dictionary) -> Array:
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	var half := num("half_m")
	var hits: Array = []
	for cl: Dictionary in HandBars._find_clusters():
		var m: Rect2 = (cl["m"] as Rect2)
		for i in range(1, pts.size()):
			var t := HandBars._clip(m, pts[i - 1], pts[i])
			if t.x > t.y:
				continue
			var d := (pts[i] - pts[i - 1]).normalized()
			var right := Vector2(-d.y, d.x)
			var s := cum[i - 1] + (cum[i] - cum[i - 1]) * t.x
			var end := cum[i - 1] + (cum[i] - cum[i - 1]) * t.y
			while s <= end:
				var c := pts[i - 1] + d * (s - cum[i - 1])
				var u := -half
				while u <= half:
					if _bad(c + right * u):
						hits.append(s)
						break
					u += STEP
				s += STEP
	hits.sort()
	var out: Array = []
	for s2: float in hits:
		if not out.is_empty() and s2 - float((out[-1] as Dictionary)["b"]) < num("length_m"):
			(out[-1] as Dictionary)["b"] = s2                 # no cart stands between two ditches so near
		else:
			out.append({"a": s2, "b": s2, "side": NAN})
	for br: Dictionary in out:
		br["side"] = _way_round(tr, id, float(br["a"]), float(br["b"]), float(r["s0"]), float(r["s1"]))
	return out


## The nearest line beside the road on which a cart gets past a..b, or NAN.
func _way_round(tr: Node3D, id: String, a: float, b: float, s0: float, s1: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _way_round_q24(tr, id, a, b, s0, s1)
	ValleyLife.QE("road_breaks._way_round", _qt)
	return _qr


func _way_round_q24(tr: Node3D, id: String, a: float, b: float, s0: float, s1: float) -> float:
	if b - a > num("round_len_m"):
		return NAN
	var off := num("half_m") + 1.0
	while off <= num("round_m"):
		for side: float in [off, -off]:
			var run := num("length_m") + _ramp(side)
			if a - run > s0 and b + run < s1 and _free(tr, id, a, b, side, run):
				return side
		off += 0.5
	return NAN


func _free(tr: Node3D, id: String, a: float, b: float, side: float, run: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _free_q24(tr, id, a, b, side, run)
	ValleyLife.QE("road_breaks._free", _qt)
	return _qr


func _free_q24(tr: Node3D, id: String, a: float, b: float, side: float, run: float) -> bool:
	var half := num("body_half_m")
	var last := INF
	var s := a - run
	while s <= b + run:
		var rp: Dictionary = tr.call(&"road_point", id, s)
		var d: Vector2 = rp["d"]
		var right := Vector2(-d.y, d.x)
		var k := _share(s, a, b, side)
		var c := (rp["p"] as Vector2) + right * (side * k)
		var y := float(tr.call(&"_ground", c.x, c.y))
		if last != INF and absf(y - last) > 0.55:
			return false                                      # too steep a step for a wheel
		last = y
		if k > 0.05:
			for u: float in [-half, -half * 0.5, 0.0, half * 0.5, half]:
				var q := c + right * u
				if _bad(q) or WalkRound.nav().box_index_at(q, 0.2) >= 0 or absf(float(tr.call(&"_ground", q.x, q.y)) - y) > 0.8:
					return false
				if world != null and world.has_method(&"is_walkable") and not bool(world.call(&"is_walkable", Vector3(q.x, y, q.y))):
					return false
			if _solid(Vector3(c.x, y, c.y), half):
				return false
		s += 0.5
	return true


## A trunk, a fence or a boulder there. The ground, carts and whoever walks do not count.
func _solid(at: Vector3, half: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _solid_q24(at, half)
	ValleyLife.QE("road_breaks._solid", _qt)
	return _qr


func _solid_q24(at: Vector3, half: float) -> bool:
	if space == null or not space.is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = half
	q.shape = ball
	q.transform.origin = at + Vector3(0.0, half + 0.75, 0.0)
	q.collision_mask = 1
	for hit: Dictionary in space.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var o := hit["collider"] as Node
		if o is StaticBody3D and o.name != &"CartSolid" and not ValleyEarth._is_ground(o):
			return true
	return false
