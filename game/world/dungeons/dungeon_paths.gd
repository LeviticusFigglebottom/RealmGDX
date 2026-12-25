class_name DungeonPaths
extends RefCounted
## The ways through a level for the bodies that live in it: a graph over the cells they can stand on, made once with the
## level (on its worker). MonsterAI walks straight at its quarry and slides along what it meets; behind a wall wider than
## a post it stood there for ever, having noticed the hero through the stone. Whoever has no straight way takes one of these.
## A place counts where a body has room (the cell and three either way, as DungeonBestiary._move_clamped asks), and two
## places are joined when that body can walk from one to the other in a line. A body wider than a man (width_of) takes only
## the places with room for its shoulders: every place knows how much it has.

const BLOCK := 4                 # cells: one place in each block of this size (0.25 m)
const LEVEL := 10                # cells of height kept apart
const STEP := 2.4                # cells: the pieces a walk is tried in

const TIGHT := 3                 # cells the middle of the narrowest body keeps from where a man could no longer stand
const WIDTHS := 6                # so many widths are told apart ...
const WIDEST := TIGHT * WIDTHS   # ... and this is the widest
const MAN_R := 4.5               # cells: a stand cell has this much room round it already (DungeonWalkability.CAP_R)

var cols: Dictionary = {}        # Vector2i(x, z) -> PackedInt32Array of stand heights
var graph := AStar3D.new()
var build_ms := 0.0
var _one := PackedInt32Array()    # x + z * _w -> the one stand height of the column, -1 none, -2 several (then cols)
var _w := 0
var _h := 0
var _ids: Dictionary[Vector3i, int] = {}        # Vector3i block -> point id
var shut: Dictionary = {}        # id of a closed door, gate or seal -> [lo, hi) cells: nobody of the level opens one
var _cut: Dictionary = {}        # id -> the joins it cut: [[point, point]]
var _of_room: Dictionary[int, PackedInt64Array] = {}    # room -> the points with just so much of it (TIGHT, 2 x TIGHT ... WIDEST)
var _for := TIGHT                # the width the graph is open for: points with less room are switched off


## The room a body of this radius (metres) needs at its middle, in cells: a whole number of TIGHTs, for the walk is felt in
## steps of that; up to a hand of its shoulder may touch the stone.
static func width_of(radius_m: float) -> int:
	return clampi(roundi((radius_m * 16.0 - MAN_R - 1.0) / float(TIGHT)), 1, WIDTHS) * TIGHT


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
		var has: int = o.room(place[k2])
		var same: PackedInt64Array = o._of_room.get(has, PackedInt64Array())
		same.append(id)
		o._of_room[has] = same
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


static var thin_grow := 1        # (tests set it to 0 to show what it was: ways and bodies went through a leaf one cell thick)

func in_shut(x: int, y: int, z: int) -> bool:
	for b: Array in shut.values():      # (nothing is shut while a worker builds)
		var lo: Vector3i = b[0]
		var hi: Vector3i = b[1]
		# (a leaf is one cell thick, and a walk is felt at the middle and three cells either way in steps of up to three:
		# between two of those a thin leaf slipped through, and whoever was shut out walked through the wood)
		var gx := thin_grow if hi.x - lo.x < TIGHT else 0
		var gz := thin_grow if hi.z - lo.z < TIGHT else 0
		if x >= lo.x - gx and x < hi.x + gx and z >= lo.z - gz and z < hi.z + gz and y + 24 >= lo.y and y < hi.y:
			return true
	return false


## Does a shut door, gate or seal stand between two bodies whose feet are at `a` and `b` (cells)?
func shut_between(a: Vector3, b: Vector3) -> bool:
	for box: Array in shut.values():
		var lo: Vector3i = box[0]
		var hi: Vector3i = box[1]
		if AABB(Vector3(lo), Vector3(hi - lo)).intersects_segment(a + Vector3.UP * 14.0, b + Vector3.UP * 14.0) != null:
			return true
	return false


## A body whose middle stands in a shut leaf, or so near that it has no room there, gets out to the side it is on: that
## place, a little clear of the wood. INF: none holds it.
func off_leaf(c: Vector3) -> Vector3:
	for box: Array in shut.values():
		var lo: Vector3 = Vector3(box[0] as Vector3i)
		var hi: Vector3 = Vector3(box[1] as Vector3i)
		var near := float(TIGHT + thin_grow) + 0.5
		if c.x < lo.x - near or c.x > hi.x + near or c.z < lo.z - near or c.z > hi.z + near or c.y + 24.0 < lo.y or c.y >= hi.y:
			continue
		var out := Vector3(1, 0, 0) if hi.x - lo.x < hi.z - lo.z else Vector3(0, 0, 1)
		var off := (c - (lo + hi) * 0.5).dot(out)
		var half := (hi - lo).dot(out) * 0.5
		for side: float in [signf(off) if off != 0.0 else 1.0, -signf(off) if off != 0.0 else -1.0]:
			if side * off < 0.0 and absf(off) > half:
				break                                # (it stands before the wood: never to the other side of it)
			var to := c + out * (side * (half + near + 1.0) - off)
			if room_at(to):
				return Vector3(to.x, stand(to), to.z)
			var free := _free_beside(c, (lo + hi) * 0.5, out * side, half)
			if free.is_finite():
				return free
			var y := stand(to)                       # (no room anywhere on that side: at least out of the wood)
			if y >= 0:
				return Vector3(to.x, y, to.z)
	return Vector3.INF


## The nearest place with room for a body on one side of a leaf, when there is none straight out from it (a narrow place
## behind a secret door): within FREE_M cells, and never past the wood.
const FREE_M := 16

func _free_beside(c: Vector3, mid: Vector3, out: Vector3, half: float) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for dx in range(-FREE_M, FREE_M + 1):
		for dz in range(-FREE_M, FREE_M + 1):
			var p := Vector3(roundf(c.x) + dx, c.y, roundf(c.z) + dz)
			var d := Vector2(p.x - c.x, p.z - c.z).length_squared()
			if d < bd and (p - mid).dot(out) > half and room_at(p):
				bd = d
				best = Vector3(p.x, stand(p), p.z)
	return best


const ROUND: Array[Vector2i] = [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(-2, -2)]

## The cells of room round a place, to all sides and over steps, up to `most`: a whole number of TIGHTs; 0 where nobody goes.
func room(c: Vector3, most := WIDEST) -> int:
	if not room_at(c):
		return 0
	var x := roundi(c.x)
	var z := roundi(c.z)
	var y0 := _stand(x, roundi(c.y), z)
	var out := most
	for d: Vector2i in ROUND:
		var y := y0
		var k := 0
		var n := 0
		while k < out:
			n += 1
			y = _stand(x + d.x * n, y, z + d.y * n)
			if y < 0:
				break
			k += TIGHT
		out = mini(out, maxi(k, TIGHT))
		if out <= TIGHT:
			break
	return out


## Opens the graph for a body of width `w` (width_of).
func _fit(w: int) -> void:
	if w == _for:
		return
	for r: int in _of_room:
		var off: bool = r < w
		if off != (r < _for):
			for id: int in _of_room[r]:
				graph.set_point_disabled(id, off)
	_for = w


## The nearest place with room for a body of width `w`; INF when the level has none.
func roomy(c: Vector3, w := TIGHT) -> Vector3:
	_fit(w)
	var id := graph.get_closest_point(c) if graph.get_point_count() > 0 else -1
	return graph.get_point_position(id) if id >= 0 else Vector3.INF


## The way out of a tight place: the nearest place with room that it can get to in a line, squeezed as it is.
func out_of(c: Vector3, w: int) -> Vector3:
	_fit(w)
	var id := _near(c, w)
	return graph.get_point_position(id) if id >= 0 else Vector3.INF


func room_at(c: Vector3, w := TIGHT) -> bool:
	if w > TIGHT:
		return room(c, w) >= w
	var x := roundi(c.x)
	var z := roundi(c.z)
	var y := _stand(x, roundi(c.y), z)
	return y >= 0 and _stand(x + 3, y, z) >= 0 and _stand(x - 3, y, z) >= 0 and _stand(x, y, z + 3) >= 0 and _stand(x, y, z - 3) >= 0


## Whether a body can walk from `a` to `b` in a line, or to `short` cells before it.
func walk_clear(a: Vector3, b: Vector3, short := 0.0, w := TIGHT) -> bool:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var left := flat.length() - short
	if left <= 0.0:
		return true
	var dir := flat.normalized()
	var at := a
	while left > 0.0:
		var next := at + dir * minf(STEP, left)
		left -= STEP
		if not room_at(next, w):
			return false
		next.y = stand(next)
		at = next
	return absf(at.y - b.y) <= 14.0


## The place of the graph a body at `c` steps to first: the nearest it can walk to, else the nearest of all.
func _near(c: Vector3, w := TIGHT) -> int:
	_fit(w)
	if not shut.is_empty():
		var off := off_leaf(c)
		if off.is_finite():
			c = off                          # (against a shut leaf: not to a place behind it)
	var has := w if w == TIGHT or room_at(c, w) else TIGHT     # (one that stands in a tight place has to get out of it first)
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
					if id < 0 or (w > TIGHT and graph.is_point_disabled(id)):
						continue
					var p := graph.get_point_position(id)
					var d := p.distance_squared_to(c)
					if d < bd and walk_clear(c, p, 0.0, has):
						bd = d
						best = id
		if best >= 0:
			return best
	return graph.get_closest_point(c) if graph.get_point_count() > 0 else -1


const CREEP := 900               # places it feels for at most

## Out of a nook (shoved in there, or saved there): in a line where one leads out, else felt along the floor in steps of two cells, as narrow
## as it can make itself, to the nearest place with room for a body of width `w`. Empty: there is none near.
func creep(c: Vector3, w: int) -> PackedVector3Array:
	var id := _near(c, w)
	if id >= 0 and walk_clear(c, graph.get_point_position(id)):      # (it has come a little way since its way was sought)
		return PackedVector3Array([graph.get_point_position(id)])
	var from := Vector3i(roundi(c.x), _stand(roundi(c.x), roundi(c.y), roundi(c.z)), roundi(c.z))
	if from.y < 0:
		return PackedVector3Array()
	var came := {Vector2i(from.x, from.z): from}
	var q: Array[Vector3i] = [from]
	var k := 0
	while k < q.size() and k < CREEP:
		var at := q[k]
		k += 1
		if k > 1 and room_at(Vector3(at), w):
			var out: Array[Vector3] = []
			while at != from:
				out.push_front(Vector3(at))
				at = came[Vector2i(at.x, at.z)]
			return PackedVector3Array(out)
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var to := Vector3i(at.x + d.x, 0, at.z + d.y)
			if came.has(Vector2i(to.x, to.z)):
				continue
			to.y = _stand(to.x, at.y, to.z)
			if to.y < 0 or not room_at(Vector3(to)) or (not shut.is_empty() and shut_between(Vector3(at), Vector3(to))):
				continue
			came[Vector2i(to.x, to.z)] = at
			q.append(to)
	return PackedVector3Array()


## The way from `a` to `b` (cells), or as near to `b` as there is a way. Empty: this level has no graph.
func way(a: Vector3, b: Vector3, w := TIGHT) -> PackedVector3Array:
	var ia := _near(a, w)
	var ib := _near(b, w)
	if ia < 0 or ib < 0:
		return PackedVector3Array()
	return graph.get_point_path(ia, ib, true)


## The place of the way `pts` a body at `at`, bound for its place `i`, can walk straight to: one no farther than AHEAD,
## found by halves. (Trying one after the other from here made a walk of every place on it: up to 18 ms in a long hall.)
const AHEAD := 72.0              # cells: 4.5 m

func ahead(at: Vector3, pts: PackedVector3Array, i: int, w := TIGHT) -> int:
	var far := i
	while far < pts.size() - 1 and at.distance_squared_to(pts[far + 1]) < AHEAD * AHEAD:
		far += 1
	var by := far - i
	while by > 0:
		if walk_clear(at, pts[i + by], 0.0, w):
			return i + by
		by = by >> 1
	return i


static func length_of(w: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, w.size()):
		l += w[i - 1].distance_to(w[i])
	return l
