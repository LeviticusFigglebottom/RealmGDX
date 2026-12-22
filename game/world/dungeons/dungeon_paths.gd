class_name DungeonPaths
extends RefCounted
## The ways through a level for the bodies that live in it: a graph over the cells they can stand on, made once with the
## level (on its worker). MonsterAI walks straight at its quarry and slides along what it meets; behind a wall wider than
## a post it stood there for ever, having noticed the hero through the stone. Whoever has no straight way takes one of these.
## A place counts where a body has room (the cell and three either way, as DungeonBestiary._move_clamped asks), and two
## places are joined when that body can walk from one to the other in a line.

const BLOCK := 4                 # cells: one place in each block of this size (0.25 m)
const LEVEL := 10                # cells of height kept apart
const STEP := 2.4                # cells: the pieces a walk is tried in

var cols: Dictionary = {}        # Vector2i(x, z) -> PackedInt32Array of stand heights
var graph := AStar3D.new()
var build_ms := 0.0
var _one := PackedInt32Array()    # x + z * _w -> the one stand height of the column, -1 none, -2 several (then cols)
var _w := 0
var _h := 0
var _ids: Dictionary[Vector3i, int] = {}        # Vector3i block -> point id
var shut: Dictionary = {}        # id of a closed door, gate or seal -> [lo, hi) cells: nobody of the level opens one
var _cut: Dictionary = {}        # id -> the joins it cut: [[point, point]]


static func build(p_cols: Dictionary) -> DungeonPaths:
	var t0 := Time.get_ticks_usec()
	var o := DungeonPaths.new()
	o.cols = p_cols
	for c0: Vector2i in p_cols:
		o._w = maxi(o._w, c0.x + 1)
		o._h = maxi(o._h, c0.y + 1)
	o._one.resize(o._w * o._h)
	o._one.fill(-1)
	for c1: Vector2i in p_cols:
		var ys: PackedInt32Array = p_cols[c1]
		if not ys.is_empty() and c1.x >= 0 and c1.y >= 0:
			o._one[c1.y * o._w + c1.x] = ys[0] if ys.size() == 1 else -2
	# (typed throughout: a worker runs this, and an operator whose types the compiler cannot settle is not safe there)
	var place: Dictionary[Vector3i, Vector3] = {}
	var from_mid: Dictionary[Vector3i, float] = {}
	for col: Vector2i in p_cols:
		var bx: int = floori(float(col.x) / float(BLOCK))
		var bz: int = floori(float(col.y) / float(BLOCK))
		var off: float = absf(float(col.x) - (float(bx) + 0.5) * float(BLOCK)) + absf(float(col.y) - (float(bz) + 0.5) * float(BLOCK))
		var ys2: PackedInt32Array = p_cols[col]
		for y: int in ys2:
			var k := Vector3i(bx, floori(float(y) / float(LEVEL)), bz)
			if place.has(k):
				var had: float = from_mid[k]
				if had <= off:
					continue
			if o.room_at(Vector3(col.x, y, col.y)):
				place[k] = Vector3(col.x, y, col.y)
				from_mid[k] = off
	for k2: Vector3i in place:
		var id: int = o._ids.size()
		o._ids[k2] = id
		o.graph.add_point(id, place[k2])
	var beside: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]
	for k3: Vector3i in place:
		var a: Vector3 = place[k3]
		var ia: int = o._ids[k3]
		for d: Vector2i in beside:
			for up: int in range(-1, 2):
				var kn: Vector3i = k3 + Vector3i(d.x, up, d.y)
				if not place.has(kn):
					continue
				var b: Vector3 = place[kn]
				if o.walk_clear(a, b):
					var ib: int = o._ids[kn]
					o.graph.connect_points(ia, ib)
	o.build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	return o


## The height a body stands at in the column of `c`, near `c`'s own height; -1 none.
func stand(c: Vector3) -> int:
	return _stand(roundi(c.x), roundi(c.y), roundi(c.z))


func _stand(x: int, cy: int, z: int) -> int:
	if x < 0 or z < 0 or x >= _w or z >= _h:
		return -1
	var best := _one[z * _w + x]
	if best == -1:
		return -1
	if best >= 0:
		if absi(best - cy) >= 6 or (not shut.is_empty() and in_shut(x, best, z)):
			return -1
		return best
	best = -1
	var bd := 6
	for y: int in (cols.get(Vector2i(x, z), PackedInt32Array()) as PackedInt32Array):
		var d := absi(y - cy)
		if d < bd:
			bd = d
			best = y
	if best >= 0 and not shut.is_empty() and in_shut(x, best, z):
		return -1
	return best


## A door, gate or seal that is shut: no way leads through it until open_door(id). (The level's walk counts them as open.)
func shut_door(id: String, lo: Vector3i, hi: Vector3i) -> void:
	shut[id] = [lo, hi]
	var cuts: Array = []
	for k: Vector3i in _ids:
		var at := graph.get_point_position(int(_ids[k]))
		if at.x < lo.x - 14 or at.x > hi.x + 14 or at.z < lo.z - 14 or at.z > hi.z + 14 or at.y < lo.y - 24 or at.y > hi.y + 24:
			continue
		for n: int in graph.get_point_connections(int(_ids[k])):
			if n > int(_ids[k]) and not walk_clear(at, graph.get_point_position(n)):
				graph.disconnect_points(int(_ids[k]), n)
				cuts.append([int(_ids[k]), n])
	_cut[id] = cuts


func open_door(id: String) -> void:
	if not shut.has(id):
		return
	shut.erase(id)
	var still: Array = []
	for c: Array in _cut.get(id, []):
		if walk_clear(graph.get_point_position(int(c[0])), graph.get_point_position(int(c[1]))):
			graph.connect_points(int(c[0]), int(c[1]))
		else:
			still.append(c)
	_cut.erase(id)
	for other: String in _cut:
		(_cut[other] as Array).append_array(still)
		break


func in_shut(x: int, y: int, z: int) -> bool:
	for b: Array in shut.values():      # (nothing is shut while a worker builds)
		var lo: Vector3i = b[0]
		var hi: Vector3i = b[1]
		if x >= lo.x and x < hi.x and z >= lo.z and z < hi.z and y + 24 >= lo.y and y < hi.y:
			return true
	return false


func room_at(c: Vector3) -> bool:
	var x := roundi(c.x)
	var z := roundi(c.z)
	var y := _stand(x, roundi(c.y), z)
	return y >= 0 and _stand(x + 3, y, z) >= 0 and _stand(x - 3, y, z) >= 0 and _stand(x, y, z + 3) >= 0 and _stand(x, y, z - 3) >= 0


## Whether a body can walk from `a` to `b` in a line, or to `short` cells before it.
func walk_clear(a: Vector3, b: Vector3, short := 0.0) -> bool:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var left := flat.length() - short
	if left <= 0.0:
		return true
	var dir := flat.normalized()
	var at := a
	while left > 0.0:
		var next := at + dir * minf(STEP, left)
		left -= STEP
		if not room_at(next):
			return false
		next.y = stand(next)
		at = next
	return absf(at.y - b.y) <= 14.0


## The place of the graph a body at `c` steps to first: the nearest it can walk to, else the nearest of all.
func _near(c: Vector3) -> int:
	var b := Vector3i(floori(c.x / BLOCK), floori(c.y / LEVEL), floori(c.z / BLOCK))
	var best := -1
	var bd := INF
	for r in 4:
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				for dy in [-1, 0, 1]:
					var id := int(_ids.get(b + Vector3i(dx, dy, dz), -1))
					if id < 0:
						continue
					var p := graph.get_point_position(id)
					var d := p.distance_squared_to(c)
					if d < bd and walk_clear(c, p):
						bd = d
						best = id
		if best >= 0:
			return best
	return graph.get_closest_point(c) if graph.get_point_count() > 0 else -1


## The way from `a` to `b` (cells), or as near to `b` as there is a way. Empty: this level has no graph.
func way(a: Vector3, b: Vector3) -> PackedVector3Array:
	var ia := _near(a)
	var ib := _near(b)
	if ia < 0 or ib < 0:
		return PackedVector3Array()
	return graph.get_point_path(ia, ib, true)


## The place of the way `pts` a body at `at`, bound for its place `i`, can walk straight to: one no farther than AHEAD,
## found by halves. (Trying one after the other from here made a walk of every place on it: up to 18 ms in a long hall.)
const AHEAD := 72.0              # cells: 4.5 m

func ahead(at: Vector3, pts: PackedVector3Array, i: int) -> int:
	var far := i
	while far < pts.size() - 1 and at.distance_squared_to(pts[far + 1]) < AHEAD * AHEAD:
		far += 1
	var by := far - i
	while by > 0:
		if walk_clear(at, pts[i + by]):
			return i + by
		by = by >> 1
	return i


static func length_of(w: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, w.size()):
		l += w[i - 1].distance_to(w[i])
	return l
