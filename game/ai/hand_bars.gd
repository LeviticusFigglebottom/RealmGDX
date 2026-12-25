class_name HandBars
extends RefCounted
## What hands have put in the way of whoever walks without physics (lane DG alive, docs/cloud/dg/BUILD.md "Walls are
## walls"): the pieces a player sets (ValleyWorks) and the edges of what is dug or heaped up (ValleyEarth). WalkRound,
## TownNav and PathWalk ask here, so residents, foes, bands, companions and beasts all keep to one answer.
##
## The world is cut into quarter-metre squares, the grid the pieces and the earth are made on. A square is
##   OPEN   free                       WIDE   free, a shoulder's width from a wall (gone through where it must be)
##   CLIMB  a fence, or the lip of a pit: walked round while there is a way, else climbed. No beast climbs a fence.
##   WALL   nobody's middle goes there.
## A door bay is open to whoever has hands (they push it: `knocks`, answered by ValleyWorks); to a beast only while the
## door stands open. Ways are found by the engine's own grid search, a window of a cluster of pieces at a time.
## Main thread only.

enum { OPEN, WIDE, CLIMB, WALL }
enum { M_WIDE = 1, M_LANE, M_EDGE, M_RAIL, M_WALL }      # what a square is, whoever asks (_mark)

const C := 0.25
const BODY_M := 0.36               # nobody's middle comes nearer to a wall
const SOLID_M := 0.2               # nearer than this is in the wall itself, door bay or not: a doorpost keeps its shoulder's width
const WIDE_M := 0.72
const SECT := 32                   # squares in a sector (8 m): pieces in touching sectors are looked at together
const EDGE_CELLS := 3              # a step of so many squares is no step any more
const MARGIN := 8                  # squares round a cluster that a way may use
const SPAN_MAX := 400              # squares: a wider cluster (a wall over the land) is looked at by windows
const OUT_MPS := 2.4               # somebody a wall was put round comes out of it at this pace
const CLIMB_MPS := 0.42            # over a fence, up or down the side of a pit
const FALL_MPS := 1.9
const COST_WIDE := 1.7
const COST_CLIMB := 26.0

static var on := true                            # tests: false = as it was, straight through
static var version := 0                          # op_lint: static ok, main thread only; what stands has changed: ways are asked again
static var walk_fn := Callable()                 # op_lint: static ok, main thread only; (Vector3) -> bool: no way into the river
static var stats := {"ways": 0, "way_us_max": 0, "grids": 0, "grid_us_max": 0}     # op_lint: static ok, main thread only
static var _src: Dictionary = {}                 # op_lint: static ok, main thread only; key -> {rows, lane}
static var _solid: Dictionary = {}               # op_lint: static ok, main thread only; square -> how many pieces hold it
static var _near: Dictionary = {}                # op_lint: static ok, main thread only
static var _rail: Dictionary = {}                # op_lint: static ok, main thread only
static var _wide: Dictionary = {}                # op_lint: static ok, main thread only
static var _lane: Dictionary = {}                # op_lint: static ok, main thread only; square -> key of the door
static var _shut: Dictionary = {}                # op_lint: static ok, main thread only; key of a door -> true
static var _edge: Dictionary = {}                # op_lint: static ok, main thread only; square -> true: the lip of a pit
static var _mark: Dictionary = {}                # op_lint: static ok, main thread only; square -> M_*: all of the above in one word
static var _sect: Dictionary = {}                # op_lint: static ok, main thread only; sector -> how many squares and pieces are in it
static var _doors_v := 0                         # op_lint: static ok, main thread only
static var _touched: Dictionary = {}             # op_lint: static ok, main thread only; sectors changed since the clusters were made
static var _clusters: Array[Dictionary] = []     # op_lint: static ok, main thread only; {r: Rect2i, sect: {}, grids: {}}
static var _clusters_v := -1                     # op_lint: static ok, main thread only
static var edge_owner := 0                       # op_lint: static ok, main thread only; the ValleyEarth whose pits these are
static var _ask_end := 0                         # op_lint: static ok, main thread only
static var _ask_us := 0                          # op_lint: static ok, main thread only
static var knocks: Dictionary = {}               # op_lint: static ok, main thread only; key of a door -> msec somebody last went for it


# ------------------------------------------------------------------ what stands

static func cell(p: Vector2) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = cell_q16(p)
	ValleyLife.QE("hand_bars.cell", _qt)
	return _qr


static func cell_q16(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / C), floori(p.y / C))


static func mid(c: Vector2i) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = mid_q16(c)
	ValleyLife.QE("hand_bars.mid", _qt)
	return _qr


static func mid_q16(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * C


static func _count(d: Dictionary, k: Vector2i, by: int) -> void:
	var _qt := ValleyLife.QB()
	_count_q16(d, k, by)
	ValleyLife.QE("hand_bars._count", _qt)


static func _count_q16(d: Dictionary, k: Vector2i, by: int) -> void:
	var n := int(d.get(k, 0)) + by
	if n <= 0:
		d.erase(k)
	else:
		d[k] = n


## `rows`: [[Rect2 footprint (metres), low: bool]], low: a fence. `lane`: the way through a door bay, or an empty Rect2.
static func stand(key: String, rows: Array, lane := Rect2()) -> void:
	var _qt := ValleyLife.QB()
	stand_q16(key, rows, lane)
	ValleyLife.QE("hand_bars.stand", _qt)


static func stand_q16(key: String, rows: Array, lane := Rect2()) -> void:
	if _src.has(key):
		gone(key)
	_src[key] = {"rows": rows, "lane": lane}
	_write(key, 1)


static func gone(key: String) -> void:
	var _qt := ValleyLife.QB()
	gone_q16(key)
	ValleyLife.QE("hand_bars.gone", _qt)


static func gone_q16(key: String) -> void:
	if not _src.has(key):
		return
	_write(key, -1)
	_src.erase(key)
	_shut.erase(key)
	knocks.erase(key)


static func _remark(k: Vector2i) -> void:
	var _qt := ValleyLife.QB()
	_remark_q16(k)
	ValleyLife.QE("hand_bars._remark", _qt)


static func _remark_q16(k: Vector2i) -> void:
	var m := 0
	if _solid.has(k):
		m = M_WALL
	elif _lane.has(k):
		m = M_LANE
	elif _near.has(k):
		m = M_WALL
	elif _rail.has(k):
		m = M_RAIL
	elif _edge.has(k):
		m = M_EDGE
	elif _wide.has(k):
		m = M_WIDE
	if m == 0:
		_mark.erase(k)
	else:
		_mark[k] = m


static func has(key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_q16(key)
	ValleyLife.QE("hand_bars.has", _qt)
	return _qr


static func has_q16(key: String) -> bool:
	return _src.has(key)


## The squares whose middles lie within `r` grown by `by`.
static func _cells(r: Rect2, by: float) -> Rect2i:
	var _qt := ValleyLife.QB()
	var _qr: Rect2i = _cells_q16(r, by)
	ValleyLife.QE("hand_bars._cells", _qt)
	return _qr


static func _cells_q16(r: Rect2, by: float) -> Rect2i:
	var g := r.grow(by)
	var a := Vector2i(ceili(g.position.x / C - 0.5), ceili(g.position.y / C - 0.5))
	return Rect2i(a, Vector2i(ceili(g.end.x / C - 0.5), ceili(g.end.y / C - 0.5)) - a)


static func _write(key: String, by: int) -> void:
	var _qt := ValleyLife.QB()
	_write_q16(key, by)
	ValleyLife.QE("hand_bars._write", _qt)


static func _write_q16(key: String, by: int) -> void:
	var s: Dictionary = _src[key]
	var sects := {}
	var cells := {}
	for row: Array in s["rows"]:
		var r: Rect2 = row[0]
		var low: bool = row[1]
		var out := _cells(r, WIDE_M)
		var body := _cells(r, BODY_M)
		var core := _cells(r, SOLID_M)
		for z in range(out.position.y, out.end.y):
			for x in range(out.position.x, out.end.x):
				var k := Vector2i(x, z)
				cells[k] = true
				_count(_wide, k, by)
				if body.has_point(k):
					_count(_rail if low else _near, k, by)
					if not low and core.has_point(k):
						_count(_solid, k, by)
		for z2 in range(out.position.y >> 5, ((out.end.y - 1) >> 5) + 1):
			for x2 in range(out.position.x >> 5, ((out.end.x - 1) >> 5) + 1):
				sects[Vector2i(x2, z2)] = true
	var lane: Rect2 = s["lane"]
	if lane.size != Vector2.ZERO:
		var ln := _cells(lane, 0.0)
		for z3 in range(ln.position.y, ln.end.y):
			for x3 in range(ln.position.x, ln.end.x):
				var k2 := Vector2i(x3, z3)
				cells[k2] = true
				if by > 0:
					_lane[k2] = key
				elif _lane.get(k2, "") == key:
					_lane.erase(k2)
	for k3: Vector2i in cells:
		_remark(k3)
	for q: Vector2i in sects:
		_count(_sect, q, by)
		_touched[q] = true
	version += 1


static func set_shut(key: String, shut: bool) -> void:
	var _qt := ValleyLife.QB()
	set_shut_q16(key, shut)
	ValleyLife.QE("hand_bars.set_shut", _qt)


static func set_shut_q16(key: String, shut: bool) -> void:
	if _shut.has(key) == shut or not _src.has(key):
		return
	if shut:
		_shut[key] = true
	else:
		_shut.erase(key)
	_doors_v += 1


## The lips of pits, ditches and heaps: `cols` square -> bool. Only what changed is given.
static func set_edges(cols: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	set_edges_q16(cols)
	ValleyLife.QE("hand_bars.set_edges", _qt)


static func set_edges_q16(cols: Dictionary) -> void:
	var any := false
	for k: Vector2i in cols:
		var is_edge: bool = cols[k]
		if _edge.has(k) == is_edge:
			continue
		any = true
		if is_edge:
			_edge[k] = true
		else:
			_edge.erase(k)
		_remark(k)
		var q := Vector2i(k.x >> 5, k.y >> 5)
		_count(_sect, q, 1 if is_edge else -1)
		_touched[q] = true
	if any:
		version += 1


## Another world: nothing of the last one stands. `what`: "" all, "earth" the edges alone, else the keys beginning so.
static func clear(what := "") -> void:
	var _qt := ValleyLife.QB()
	clear_q16(what)
	ValleyLife.QE("hand_bars.clear", _qt)


static func clear_q16(what := "") -> void:
	if what == "" or what == "earth":
		var off := {}
		for k: Vector2i in _edge:
			off[k] = false
		set_edges(off)
	if what != "earth":
		for key: String in _src.keys():
			if key.begins_with(what):
				gone(key)
	if _src.is_empty() and _edge.is_empty():
		for d: Dictionary in [_solid, _near, _rail, _wide, _lane, _mark, _shut, _sect, _touched, knocks]:
			d.clear()
		_clusters.clear()
		version += 1


static func nothing() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = nothing_q16()
	ValleyLife.QE("hand_bars.nothing", _qt)
	return _qr


static func nothing_q16() -> bool:
	return _sect.is_empty() or not on


# ------------------------------------------------------------------ questions

static func state(k: Vector2i, hands := true) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = state_q16(k, hands)
	ValleyLife.QE("hand_bars.state", _qt)
	return _qr


static func state_q16(k: Vector2i, hands := true) -> int:
	var m: int = _mark.get(k, 0)
	match m:
		0:
			return OPEN
		M_WIDE:
			return WIDE
		M_WALL:
			return WALL
		M_LANE:
			return WIDE if hands or not _shut.has(_lane[k]) else WALL
		M_RAIL:
			return CLIMB if hands else WALL
	return CLIMB


static func at(p: Vector2, hands := true) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = at_q16(p, hands)
	ValleyLife.QE("hand_bars.at", _qt)
	return _qr


static func at_q16(p: Vector2, hands := true) -> int:
	return OPEN if nothing() else state(cell(p), hands)


## Whether nobody could stand there (in a wall, on a fence, on the lip of a pit).
static func barred(p: Vector2, hands := true) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = barred_q16(p, hands)
	ValleyLife.QE("hand_bars.barred", _qt)
	return _qr


static func barred_q16(p: Vector2, hands := true) -> bool:
	return not nothing() and state(cell(p), hands) >= CLIMB


## Whether anything of the kind stands in the eight metres round about: most of the world says no here, at once.
static func about(p: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = about_q16(p)
	ValleyLife.QE("hand_bars.about", _qt)
	return _qr


static func about_q16(p: Vector2) -> bool:
	if nothing():
		return false
	var c := cell(p)
	var q := Vector2i(c.x >> 5, c.y >> 5)
	for z in range(q.y - 1, q.y + 2):
		for x in range(q.x - 1, q.x + 2):
			if _sect.has(Vector2i(x, z)):
				return true
	return false


## The part of a-b inside `r` as (t0, t1), or (1, 0) for none.
static func _clip(r: Rect2, a: Vector2, b: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _clip_q16(r, a, b)
	ValleyLife.QE("hand_bars._clip", _qt)
	return _qr


static func _clip_q16(r: Rect2, a: Vector2, b: Vector2) -> Vector2:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for axis in 2:
		if absf(d[axis]) < 1e-7:
			if a[axis] < r.position[axis] or a[axis] > r.end[axis]:
				return Vector2(1, 0)
			continue
		var u := (r.position[axis] - a[axis]) / d[axis]
		var v := (r.end[axis] - a[axis]) / d[axis]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	return Vector2(t0, t1) if t0 <= t1 else Vector2(1, 0)


## The worst square on the line a-b.
static func _worst(a: Vector2, b: Vector2, hands: bool) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _worst_q16(a, b, hands)
	ValleyLife.QE("hand_bars._worst", _qt)
	return _qr


static func _worst_q16(a: Vector2, b: Vector2, hands: bool) -> int:
	var n := maxi(1, ceili(a.distance_to(b) / 0.12))
	var worst := OPEN
	var last := Vector2i(1 << 30, 0)
	for i in n + 1:
		var k := cell(a.lerp(b, float(i) / float(n)))
		if k == last:
			continue
		last = k
		worst = maxi(worst, state(k, hands))
		if worst == WALL:
			return WALL
	return worst


## Whether the straight way from a to b goes through any of it.
static func crosses(a: Vector2, b: Vector2, hands := true) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = crosses_q16(a, b, hands)
	ValleyLife.QE("hand_bars.crosses", _qt)
	return _qr


static func crosses_q16(a: Vector2, b: Vector2, hands := true) -> bool:
	if nothing():
		return false
	for cl: Dictionary in _find_clusters():
		var t := _clip(cl["m"], a, b)
		if t.x <= t.y and _worst(a.lerp(b, t.x), a.lerp(b, t.y), hands) >= CLIMB:
			return true
	return false


## `p`, or the nearest place where somebody can stand.
static func outside(p: Vector2, hands := true) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = outside_q16(p, hands)
	ValleyLife.QE("hand_bars.outside", _qt)
	return _qr


static func outside_q16(p: Vector2, hands := true) -> Vector2:
	if nothing() or state(cell(p), hands) < CLIMB:
		return p
	var c := cell(p)
	var best := p
	var best_d := INF
	for r in range(1, 25):
		if float(r - 1) * C > best_d:
			break
		for z in range(-r, r + 1):
			for x in ([-r, r] if absi(z) < r else range(-r, r + 1)):
				var k := c + Vector2i(x, z)
				if state(k, hands) >= CLIMB:
					continue
				var d := mid(k).distance_to(p)
				if d < best_d:
					best_d = d
					best = mid(k)
	return best


## `p` unless it is barred, else `other`: a pace aside is not taken into a wall.
static func or_else(p: Vector2, other: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = or_else_q16(p, other)
	ValleyLife.QE("hand_bars.or_else", _qt)
	return _qr


static func or_else_q16(p: Vector2, other: Vector2) -> Vector2:
	return other if barred(p) else p


## In a door bay, the middle of it: nobody brushes along a doorpost. The nearer the leaf the narrower. Elsewhere `p`.
static func _in_door(p: Vector2, spare := 0.08) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _in_door_q16(p, spare)
	ValleyLife.QE("hand_bars._in_door", _qt)
	return _qr


static func _in_door_q16(p: Vector2, spare := 0.08) -> Vector2:
	var key: String = _lane.get(cell(p), "")
	if key == "":
		return p
	var l: Rect2 = (_src[key] as Dictionary)["lane"]
	var m := l.get_center()
	var a := 0 if l.size.x < l.size.y else 1           # across the opening
	var room := spare + maxf(0.0, absf(p[1 - a] - m[1 - a]) - 0.35) * 0.5 if spare > 0.0 else 0.0
	p[a] = clampf(p[a], m[a] - room, m[a] + room)
	return p


## One step of somebody without a planned way: along a wall, never into it; out of it if one was put round them. A fence
## or a pit's side stops them unless `over` (their way leads there) or they are on it already.
static func slide(a: Vector2, b: Vector2, dt: float, hands := true, over := false) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = slide_q16(a, b, dt, hands, over)
	ValleyLife.QE("hand_bars.slide", _qt)
	return _qr


static func slide_q16(a: Vector2, b: Vector2, dt: float, hands := true, over := false) -> Vector2:
	if nothing():
		return b
	b = _in_door(b)
	var to := state(cell(b), hands)
	if to < CLIMB:
		return b
	var from := state(cell(a), hands)
	if to == CLIMB and (over or from == CLIMB):
		return a.move_toward(b, CLIMB_MPS * maxf(dt, 0.0)) if dt > 0.0 else b
	if from >= CLIMB:
		return a.move_toward(outside(a, hands), OUT_MPS * maxf(dt, 0.0))
	var x := Vector2(b.x, a.y)
	var y := Vector2(a.x, b.y)
	var first := x if absf(b.x - a.x) >= absf(b.y - a.y) else y
	for q: Vector2 in [first, y if first == x else x]:
		if q != a and state(cell(q), hands) < CLIMB:
			return q
	return a


## The height of somebody at `y` whose ground is `ground` now: up and down the side of a pit over a moment, never in the
## air for longer.
static func height(y: float, ground: float, p: Vector2, dt: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = height_q16(y, ground, p, dt)
	ValleyLife.QE("hand_bars.height", _qt)
	return _qr


static func height_q16(y: float, ground: float, p: Vector2, dt: float) -> float:
	if absf(ground - y) < 0.3 or absf(ground - y) > 8.0 or not about(p):
		return ground
	return move_toward(y, ground, FALL_MPS * dt)


## Somebody with hands is at `p` and goes `dir`: the door before them, or in which they stand, is wanted open.
static func knock(p: Vector2, dir: Vector2) -> void:
	var _qt := ValleyLife.QB()
	knock_q16(p, dir)
	ValleyLife.QE("hand_bars.knock", _qt)


static func knock_q16(p: Vector2, dir: Vector2) -> void:
	if _lane.is_empty():
		return
	for q: Vector2 in [p, p + dir * 0.55]:
		var key: String = _lane.get(cell(q), "")
		if key != "":
			knocks[key] = Time.get_ticks_msec()


## Whether whoever stands at `p` has walls on every side and no door: no way leads out of what is built round about.
static func shut_in(p: Vector2, hands := true) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = shut_in_q16(p, hands)
	ValleyLife.QE("hand_bars.shut_in", _qt)
	return _qr


static func shut_in_q16(p: Vector2, hands := true) -> bool:
	if not about(p):
		return false
	for cl: Dictionary in _find_clusters():
		var r: Rect2i = cl["r"]
		var k := cell(p)
		if not r.has_point(k):
			continue
		if r.size.x > SPAN_MAX or r.size.y > SPAN_MAX:
			r = Rect2i(k, Vector2i.ONE).grow(64).intersection(r)
		var g := _grid(cl, r, hands)
		var from := _free_near(g, k)
		var hi := r.end - Vector2i.ONE
		for to: Vector2i in [Vector2i(r.position.x, k.y), Vector2i(hi.x, k.y), Vector2i(k.x, r.position.y), Vector2i(k.x, hi.y), r.position, hi]:
			var out := _free_near(g, to)
			if not g.is_point_solid(out) and not g.get_id_path(from, out).is_empty():
				return false
		return true
	return false


# ------------------------------------------------------------------ ways

## The clusters: touching sectors with something in them. One whose sectors did not change keeps its grids.
static func _find_clusters() -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = _find_clusters_q16()
	ValleyLife.QE("hand_bars._find_clusters", _qt)
	return _qr


static func _find_clusters_q16() -> Array[Dictionary]:
	if _clusters_v == version:
		return _clusters
	_clusters_v = version
	var old := _clusters
	_clusters = []
	var left := _sect.duplicate()
	while not left.is_empty():
		var first: Vector2i = left.keys()[0]
		left.erase(first)
		var ring: Array[Vector2i] = [first]
		var lo := first
		var hi := first
		var changed: Array[Vector2i] = []
		var i := 0
		while i < ring.size():
			var q := ring[i]
			i += 1
			lo = Vector2i(mini(lo.x, q.x), mini(lo.y, q.y))
			hi = Vector2i(maxi(hi.x, q.x), maxi(hi.y, q.y))
			if _touched.has(q):
				changed.append(q)
			for z in range(q.y - 1, q.y + 2):
				for x in range(q.x - 1, q.x + 2):
					var n := Vector2i(x, z)
					if left.has(n):
						left.erase(n)
						ring.append(n)
		var even := Vector2i(floori(lo.x / 2.0), floori(lo.y / 2.0)) * 2      # in steps of 16 m: a hamlet that grows keeps its grid
		var end := Vector2i(floori(hi.x / 2.0) + 1, floori(hi.y / 2.0) + 1) * 2
		var r := Rect2i(even * SECT, (end - even) * SECT).grow(MARGIN)
		var cl := {"r": r, "m": Rect2(Vector2(r.position) * C, Vector2(r.size) * C), "grids": {}}
		for o: Dictionary in old:
			if o["r"] == r:
				cl["grids"] = o["grids"]
				for t: Vector2i in _touched:                      # (a piece taken down may leave its sector empty)
					if not changed.has(t) and r.intersects(Rect2i(t * SECT, Vector2i.ONE * SECT)):
						changed.append(t)
				_patch(cl["grids"], changed)
		_clusters.append(cl)
	_touched.clear()
	return _clusters


## The grids of a cluster brought in line with the sectors that changed.
static func _patch(grids: Dictionary, sects: Array[Vector2i]) -> void:
	var _qt := ValleyLife.QB()
	_patch_q16(grids, sects)
	ValleyLife.QE("hand_bars._patch", _qt)


static func _patch_q16(grids: Dictionary, sects: Array[Vector2i]) -> void:
	for key: String in grids.keys():
		var row: Dictionary = grids[key]
		if row["whole"]:
			grids.erase(key)
			continue
		var g: AStarGrid2D = row["g"]
		var town: Dictionary = row["town"]
		var hands: bool = row["hands"]
		for q: Vector2i in sects:
			var r := Rect2i(q * SECT, Vector2i.ONE * SECT).intersection(g.region)
			g.fill_solid_region(r, false)
			g.fill_weight_scale_region(r, 1.0)
			for z in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var k := Vector2i(x, z)
					if town.has(k):
						g.set_point_solid(k)
					elif _mark.has(k):
						_enter(g, k, hands)


static func _enter(g: AStarGrid2D, k: Vector2i, hands: bool) -> void:
	var _qt := ValleyLife.QB()
	_enter_q16(g, k, hands)
	ValleyLife.QE("hand_bars._enter", _qt)


static func _enter_q16(g: AStarGrid2D, k: Vector2i, hands: bool) -> void:
	match state(k, hands):
		WALL:
			g.set_point_solid(k)
		CLIMB:
			g.set_point_weight_scale(k, COST_CLIMB)
		_:
			g.set_point_weight_scale(k, COST_WIDE)


## The grids walkers with hands need, made before they are asked for (a journey's load).
static func warm() -> void:
	var _qt := ValleyLife.QB()
	warm_q16()
	ValleyLife.QE("hand_bars.warm", _qt)


static func warm_q16() -> void:
	if nothing():
		return
	for cl: Dictionary in _find_clusters():
		var r: Rect2i = cl["r"]
		if r.size.x <= SPAN_MAX and r.size.y <= SPAN_MAX:
			_grid(cl, r, true)


static func _grid(cl: Dictionary, window: Rect2i, hands: bool) -> AStarGrid2D:
	var _qt := ValleyLife.QB()
	var _qr: AStarGrid2D = _grid_q16(cl, window, hands)
	ValleyLife.QE("hand_bars._grid", _qt)
	return _qr


static func _grid_q16(cl: Dictionary, window: Rect2i, hands: bool) -> AStarGrid2D:
	var key := "%s|%s|%d|%d" % [window, hands, 0 if hands else _doors_v, WalkRound._version]
	var grids: Dictionary = cl["grids"]
	if grids.has(key):
		return (grids[key] as Dictionary)["g"]
	var t0 := Time.get_ticks_usec()
	var g := AStarGrid2D.new()
	g.region = window
	g.cell_size = Vector2.ONE * C
	g.offset = Vector2.ONE * C * 0.5
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	# Whole pieces at a time, in the order `_remark` weighs them: what is wide, what is climbed, what stands, the doors.
	var here: Array[Dictionary] = []
	for key2: String in _src:
		var sr: Dictionary = _src[key2]
		var any := false
		for row: Array in sr["rows"]:
			var w := _cells(row[0], WIDE_M).intersection(window)
			if w.has_area():
				any = true
				g.fill_weight_scale_region(w, COST_WIDE)
		if any:
			here.append(sr)
	for k: Vector2i in _edge:
		if window.has_point(k):
			g.set_point_weight_scale(k, COST_CLIMB)
	for low: bool in [true, false]:
		for sr2: Dictionary in here:
			for row2: Array in sr2["rows"]:
				if bool(row2[1]) != low:
					continue
				var b := _cells(row2[0], BODY_M).intersection(window)
				if low and hands:
					g.fill_weight_scale_region(b, COST_CLIMB)
				elif b.has_area():
					g.fill_solid_region(b)
	for k3: Vector2i in _lane:
		if window.has_point(k3):
			g.set_point_solid(k3, state(k3, hands) == WALL)
			g.set_point_weight_scale(k3, COST_WIDE)
	# The town's houses and what else stands about (TownNav's boxes) are walls too.
	var town := {}
	var nav := WalkRound.nav()
	var m := Rect2(Vector2(window.position) * C, Vector2(window.size) * C)
	for i in nav.boxes.size():
		var bb := Rect2(nav._bb[i * 4], nav._bb[i * 4 + 1], nav._bb[i * 4 + 2] - nav._bb[i * 4], nav._bb[i * 4 + 3] - nav._bb[i * 4 + 1])
		if not bb.intersects(m):
			continue
		var bx: Dictionary = nav.boxes[i]
		var a0 := cell(bb.position)
		var a1 := cell(bb.end)
		for z in range(a0.y, a1.y + 1):
			for x in range(a0.x, a1.x + 1):
				var k6 := Vector2i(x, z)
				if not window.has_point(k6):
					continue
				var l := TownNav._local(bx, mid(k6))
				if absf(l.x) < float(bx["hx"]) + WalkRound.BODY_M and absf(l.y) < float(bx["hz"]) + WalkRound.BODY_M:
					g.set_point_solid(k6)
					town[k6] = true
	for old: String in grids.keys():             # the same for other doors or another town: past use
		if (grids[old] as Dictionary)["hands"] == hands and (grids[old] as Dictionary)["g"].region == window or grids.size() > 4:
			grids.erase(old)
	grids[key] = {"g": g, "town": town, "hands": hands, "whole": not hands}
	stats["grids"] = int(stats["grids"]) + 1
	stats["grid_us_max"] = maxi(int(stats["grid_us_max"]), Time.get_ticks_usec() - t0)
	return g


static func _free_near(g: AStarGrid2D, k: Vector2i) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = _free_near_q16(g, k)
	ValleyLife.QE("hand_bars._free_near", _qt)
	return _qr


static func _free_near_q16(g: AStarGrid2D, k: Vector2i) -> Vector2i:
	if g.is_in_boundsv(k) and not g.is_point_solid(k) and g.get_point_weight_scale(k) < COST_CLIMB:
		return k
	for r in range(1, 25):
		var best := Vector2i.ZERO
		var best_d := INF
		for z in range(-r, r + 1):
			for x in ([-r, r] if absi(z) < r else range(-r, r + 1)):
				var q := k + Vector2i(x, z)
				if g.is_in_boundsv(q) and not g.is_point_solid(q) and g.get_point_weight_scale(q) < COST_CLIMB:
					var d := Vector2(x, z).length()
					if d < best_d:
						best_d = d
						best = q
		if best_d < INF:
			return best
	return k


## The way from `a` to `b` (both in or on the border of the cluster), the last point first asked for; [points, short]:
## short when there is no way there, and it ends as near as one can come.
static func _way(cl: Dictionary, a: Vector2, b: Vector2, hands: bool) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _way_q16(cl, a, b, hands)
	ValleyLife.QE("hand_bars._way", _qt)
	return _qr


static func _way_q16(cl: Dictionary, a: Vector2, b: Vector2, hands: bool) -> Array:
	var t0 := Time.get_ticks_usec()
	var r: Rect2i = cl["r"]
	if r.size.x > SPAN_MAX or r.size.y > SPAN_MAX:
		var ca := cell(a)
		var cb := cell(b)
		var w := Rect2i(Vector2i(mini(ca.x, cb.x), mini(ca.y, cb.y)), (ca - cb).abs() + Vector2i.ONE).grow(64)
		r = w.intersection(r)
	var g := _grid(cl, r, hands)
	var hi := r.end - Vector2i.ONE
	var ka := cell(a).clamp(r.position, hi)
	var kb := cell(b).clamp(r.position, hi)
	var from := _free_near(g, ka)
	var to := _free_near(g, kb)
	var out := PackedVector2Array()
	var short := false
	for _try in 5:
		var ids := g.get_id_path(from, to, true)
		out = PackedVector2Array()
		short = ids.is_empty() or ids[ids.size() - 1] != to
		if ids.is_empty():
			break
		out = _pull(ids, hands, g)
		var wet := Vector2i(1 << 30, 0)
		if walk_fn.is_valid():
			var p := a
			for q: Vector2 in out:
				var n := maxi(1, ceili(p.distance_to(q)))
				for i in range(1, n + 1):
					var x := p.lerp(q, float(i) / float(n))
					if not _edge.has(cell(x)) and not bool(walk_fn.call(Vector3(x.x, 0.0, x.y))):
						wet = cell(x)
						break
				if wet.x != 1 << 30:
					break
				p = q
		if wet.x == 1 << 30:
			break
		g.fill_solid_region(Rect2i(wet - Vector2i(2, 2), Vector2i(5, 5)).intersection(r))      # the river: another way (and the grid remembers)
		stats["wet"] = int(stats.get("wet", 0)) + 1
	if ka != from or out.is_empty():
		out.insert(0, mid(from))
	elif not out.is_empty() and out[0].distance_to(mid(from)) < 0.01:
		out.remove_at(0)
	if not short and kb == to:
		if out.is_empty():
			out.append(b)
		else:
			out[out.size() - 1] = b
	if not _lane.is_empty():
		out = _through_doors(out, a)
	_ask_end = Time.get_ticks_usec()
	_ask_us = _ask_end - t0
	stats["ways"] = int(stats["ways"]) + 1
	stats["way_us_max"] = maxi(int(stats["way_us_max"]), Time.get_ticks_usec() - t0)
	return [out, short]


## A way through a door bay goes straight through the middle of it, from before the wall to behind it: a walker's corners
## are rounded (PathWalk), and one that lay in the opening would be cut through the doorpost.
static func _through_doors(way: PackedVector2Array, from: Vector2) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _through_doors_q16(way, from)
	ValleyLife.QE("hand_bars._through_doors", _qt)
	return _qr


static func _through_doors_q16(way: PackedVector2Array, from: Vector2) -> PackedVector2Array:
	var out := way
	for key: String in _src:
		var l: Rect2 = (_src[key] as Dictionary)["lane"]
		if l.size == Vector2.ZERO:
			continue
		var m := l.get_center()
		var th := 1 if l.size.x < l.size.y else 0      # the axis one goes through along
		var p := from
		for i in out.size():
			var q := out[i]
			if (p[th] < m[th]) != (q[th] < m[th]):
				var x := p.lerp(q, (m[th] - p[th]) / (q[th] - p[th]))
				if absf(x[1 - th] - m[1 - th]) < l.size[1 - th] * 0.5:
					var step := Vector2.ZERO
					step[th] = l.size[th] * 0.5 * signf(q[th] - p[th])
					var made := PackedVector2Array()
					for j in i:
						if not l.has_point(out[j]):
							made.append(out[j])
					made.append(m - step)
					made.append(m + step)
					for j in range(i, out.size()):
						if j == out.size() - 1 or not l.has_point(out[j]):
							made.append(out[j])
					out = made
					break
			p = q
	return out


## The squares of a way as its corners: a straight line wherever none of it is worse than what it leaves out.
static func _pull(ids: Array[Vector2i], hands: bool, g: AStarGrid2D) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _pull_q16(ids, hands, g)
	ValleyLife.QE("hand_bars._pull", _qt)
	return _qr


static func _pull_q16(ids: Array[Vector2i], hands: bool, g: AStarGrid2D) -> PackedVector2Array:
	var turn: Array[Vector2i] = [ids[0]]
	var worst: Array[int] = [state(ids[0], hands)]       # of the squares since the turn before
	var w := OPEN
	for i in range(1, ids.size()):
		w = maxi(w, state(ids[i], hands))
		if i == ids.size() - 1 or ids[i + 1] - ids[i] != ids[i] - ids[i - 1]:
			turn.append(ids[i])
			worst.append(w)
			w = OPEN
	var out := PackedVector2Array([mid(turn[0])])
	var k := 0
	while k < turn.size() - 1:
		var j := k + 1
		var may := worst[j]
		var most := may
		for n in range(k + 2, turn.size()):
			most = maxi(most, worst[n])
			if _sees(g, turn[k], turn[n], most, hands):
				j = n
		out.append(mid(turn[j]))
		k = j
	return out


static func _sees(g: AStarGrid2D, a: Vector2i, b: Vector2i, most: int, hands: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _sees_q16(g, a, b, most, hands)
	ValleyLife.QE("hand_bars._sees", _qt)
	return _qr


static func _sees_q16(g: AStarGrid2D, a: Vector2i, b: Vector2i, most: int, hands: bool) -> bool:
	var pa := mid(a)
	var pb := mid(b)
	var n := maxi(1, ceili(pa.distance_to(pb) / 0.12))
	var last := a
	for i in range(1, n):
		var k := cell(pa.lerp(pb, float(i) / float(n)))
		if k != last:
			last = k
			if g.is_point_solid(k) or state(k, hands) > most:
				return false
	return true


## Whether somebody on his way may look for it anew just now: a wall that goes up in a busy place is not thought about by
## everybody in one frame.
static func may_ask() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = may_ask_q16()
	ValleyLife.QE("hand_bars.may_ask", _qt)
	return _qr


static func may_ask_q16() -> bool:
	return Time.get_ticks_usec() - _ask_end > _ask_us * 3


## `path` from `from`, bent round what hands put in its way. `marks`, when given, is filled with the index in the answer
## at which each point of `path` is reached. Where there is no way the answer ends as near as one can come.
static func bend(path: PackedVector2Array, from: Vector2, hands := true, marks: Array[int] = []) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = bend_q16(path, from, hands, marks)
	ValleyLife.QE("hand_bars.bend", _qt)
	return _qr


static func bend_q16(path: PackedVector2Array, from: Vector2, hands := true, marks: Array[int] = []) -> PackedVector2Array:
	if nothing() or path.is_empty():
		return path
	var hit := false
	var p := from
	for q: Vector2 in path:
		if crosses(p, q, hands):
			hit = true
			break
		p = q
	if not hit:
		return path
	marks.clear()
	var out := PackedVector2Array()
	p = from
	for i in path.size():
		var q := path[i]
		var ended := false
		var done := {}
		for _k in 8:
			var first := -1
			var first_t := Vector2(2, 2)
			var list := _find_clusters()
			for ci in list.size():
				if done.has(ci):
					continue
				var t := _clip(list[ci]["m"], p, q)
				if t.x <= t.y and t.x < first_t.x and _worst(p.lerp(q, t.x), p.lerp(q, t.y), hands) >= CLIMB:
					first = ci
					first_t = t
			if first < 0:
				out.append(q)
				break
			done[first] = true
			var a := p.lerp(q, first_t.x)
			var b := p.lerp(q, first_t.y)
			if first_t.x > 0.0:
				out.append(a)
			var got := _way(list[first], a, b, hands)
			out.append_array(got[0])
			if out.is_empty():
				out.append(a)                    # there already, or no step can be taken
			p = out[out.size() - 1]
			if bool(got[1]):
				ended = true
				break
			if first_t.y >= 1.0:
				break
		marks.append(out.size() - 1)
		if ended:
			break
		p = out[out.size() - 1]
	while marks.size() < path.size():
		marks.append(out.size() - 1)
	return out
