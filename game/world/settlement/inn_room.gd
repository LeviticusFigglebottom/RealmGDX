class_name InnRoom
extends RefCounted
## Lane N, the taproom of a country inn (docs/cloud/n/VILLAGE_EVENING.md): where in a grown house people can sit and stand, read from
## the house's own collision and nothing else, so that every people's inn answers, and a new one too. No house is changed for it.
##
##   measure(col, door, n)   {floor, seats, stands, cells}: the floor's height, every place to sit [{at, face, h}] with a table or the
##                           room before it, and free places to stand [{at, face}]; in the house's own space, metres
##                           With `people`: `tables` too, the small ones that people sets before benches without any (cloud CT, TableSets.
##                           stands), and no place to stand within TABLE_CLEAR_M of one
##   world_of(b, room)       the same in the world, for the building `b` of a settlement record
##
## The house is laid on a grid of CELL_M. Of each cell the top that a foot or a hand would meet is kept, up to TOP_M over the floor:
## about the floor's own height it is floor, between SEAT_LO and SEAT_HI a seat, over that a table, a counter or a wall. What is
## reached from the door on the floor, as wide as a man, is the room. Pure: it can run on a worker.

const CELL_M := 0.125
const TOP_M := 1.15               # higher tops are the undersides' business: shelves, the upper floor
const HEAD_M := 1.7
const SEAT_LO := 0.28
const SEAT_HI := 0.62
const WIDE := 2                   # cells to each side of a man's middle (a man is 0.6 m wide)
const REACH := 52                 # cells from the door: the room, not the whole house (6.5 m)
const POSE_SEAT_M := 0.24         # the height of seat the people's sitting pose was made for (SettlementCrowd.BENCH_UP; SCALE.md: a bench is 0.44)
const BENCH_M := 0.4375           # and the one the hero's is made for (BenchSeat.SEAT_VOX)
const APART_M := 0.7              # between two who sit
const EDGE := 2                   # cells from where he sits to the edge of the seat, at the most
const KNEES := 5.0                # cells of open floor before a seat without a table
const STAND_APART_M := 0.8
const TABLE_CLEAR_M := 0.55
const DOOR_CLEAR_M := 1.5         # nobody sits or stands in the way in

## Planted faults for the tests: "blind" (no bench is seen), "roofed" (a yard has no floor, as it was), "coarse" (he sits where his cell is, as he did).
static var planted := ""


static func measure(col: PackedVector3Array, door: Vector3, n: Vector3, people := "") -> Dictionary:
	var out := {"floor": door.y, "seats": [], "stands": [], "tables": [], "cells": 0}
	if col.is_empty():
		return out
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v: Vector3 in col:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.z))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.z))
	var w := ceili((hi.x - lo.x) / CELL_M) + 1
	var d := ceili((hi.y - lo.y) / CELL_M) + 1
	if w * d > 250000 or w < 8 or d < 8:
		return out
	var tops: Array = _tops(col, lo, w, d, door.y)
	var top: PackedFloat32Array = tops[0]
	var under: PackedFloat32Array = tops[1]
	var inward := -Vector2(n.x, n.z).normalized()
	# An inn round a yard under the open sky (the wellfolk's): the yard has no floor of the house's, it is the ground the house stands on.
	var bare := 0
	for k0 in range(4, 20):
		var i0 := _cell(Vector2(door.x, door.z) + inward * (k0 * CELL_M), lo, w, d)
		bare += int(i0 >= 0 and top[i0] == -INF)
	if bare >= 8 and planted != "roofed":
		for i00 in w * d:
			if top[i00] == -INF:
				top[i00] = door.y
	# The floor inside: the commonest top a little way in from the door.
	var tally := {}
	for k in range(4, 22):
		for s in range(-3, 4):
			var p := Vector2(door.x, door.z) + inward * (k * CELL_M) + Vector2(-inward.y, inward.x) * (s * CELL_M)
			var i := _cell(p, lo, w, d)
			if i >= 0 and absf(top[i] - door.y) < 0.35:
				var q := roundi(top[i] * 16.0)
				tally[q] = int(tally.get(q, 0)) + 1
	var fy := door.y
	var most := 0
	for q2: int in tally:
		if int(tally[q2]) > most:
			most = int(tally[q2])
			fy = q2 / 16.0
	out["floor"] = fy
	var free := PackedByteArray()
	free.resize(w * d)
	for i2 in w * d:
		free[i2] = 1 if absf(top[i2] - fy) < 0.13 and under[i2] - top[i2] > HEAD_M else 0
	var stand := PackedByteArray()
	stand.resize(w * d)
	for z in range(WIDE, d - WIDE):
		for x in range(WIDE, w - WIDE):
			var ok := 1
			for dz in range(-WIDE, WIDE + 1):
				for dx in range(-WIDE, WIDE + 1):
					if dx * dx + dz * dz <= WIDE * WIDE + 1 and free[x + dx + (z + dz) * w] == 0:
						ok = 0
						break
				if ok == 0:
					break
			stand[x + z * w] = ok
	var seen := _flood(stand, w, d, lo, Vector2(door.x, door.z), inward)
	out["cells"] = seen.size()
	if seen.is_empty():
		return out
	var way := func(p: Vector2) -> bool:           # the way in from the door
		var r := p - Vector2(door.x, door.z)
		return r.dot(inward) < 0.6 or r.dot(inward) < DOOR_CLEAR_M and absf(r.dot(Vector2(-inward.y, inward.x))) < 0.75
	var got: Array = []
	if planted != "blind":
		got = _seats(top, under, seen, w, d, lo, fy, way)
		_to_board(col, got, fy)
	out["seats"] = got
	var mid := Vector2.ZERO
	var a := Vector2(INF, INF)
	var z1 := Vector2(-INF, -INF)
	for i3: int in seen:
		var c3 := _at(i3, lo, w)
		mid += c3
		a = a.min(c3)
		z1 = z1.max(c3)
	out["ground"] = PackedVector2Array([a, Vector2(z1.x, a.y), z1, Vector2(a.x, z1.y)])      # what he can walk on, from the door in
	mid /= seen.size()
	var keys: Array = seen.keys()
	keys.sort()
	var stands: Array = []
	for i4: int in keys:
		var p2 := _at(i4, lo, w)
		if way.call(p2):
			continue
		if got.any(func(s2: Dictionary) -> bool: return Vector2(s2["at"].x, s2["at"].z).distance_to(p2) < STAND_APART_M) \
				or stands.any(func(s3: Dictionary) -> bool: return Vector2(s3["at"].x, s3["at"].z).distance_to(p2) < STAND_APART_M):
			continue
		var f := (mid - p2).normalized() if mid.distance_to(p2) > 0.3 else -inward
		stands.append({"at": Vector3(p2.x, fy, p2.y), "face": f})
		if stands.size() >= 24:
			break
	if people != "":
		var feel := func(p3: Vector2) -> float:
			var i5 := _cell(p3, lo, w, d)
			return top[i5] if i5 >= 0 and top[i5] > -INF else NAN
		var bench := got.map(func(s4: Dictionary) -> Dictionary: return {"pos": Vector3(s4["at"].x, fy, s4["at"].z), "yaw": atan2((s4["face"] as Vector2).x, (s4["face"] as Vector2).y)})
		var tables := TableSets.stands(bench, feel, people)
		out["tables"] = tables
		stands = stands.filter(func(s5: Dictionary) -> bool: return tables.all(func(t: Dictionary) -> bool: return Vector2(t["pos"].x, t["pos"].z).distance_to(Vector2(s5["at"].x, s5["at"].z)) >= TABLE_CLEAR_M))
	out["stands"] = stands
	return out


static func _cell(p: Vector2, lo: Vector2, w: int, d: int) -> int:
	var x := floori((p.x - lo.x) / CELL_M)
	var z := floori((p.y - lo.y) / CELL_M)
	return x + z * w if x >= 0 and z >= 0 and x < w and z < d else -1


static func _at(i: int, lo: Vector2, w: int) -> Vector2:
	@warning_ignore("integer_division")
	return lo + Vector2(i % w + 0.5, i / w + 0.5) * CELL_M


## [the highest upward face of each cell up to TOP_M over `y0`, the lowest downward face over that]. Collision is made of level and
## upright faces; the few slanting ones (a roof) count by their own height at the cell.
static func _tops(col: PackedVector3Array, lo: Vector2, w: int, d: int, y0: float) -> Array:
	var top := PackedFloat32Array()
	top.resize(w * d)
	top.fill(-INF)
	var level: Array = []
	for i in range(0, col.size() - 2, 3):
		var a := col[i]
		var b := col[i + 1]
		var c := col[i + 2]
		var area := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(area) < 0.00001 or minf(a.y, minf(b.y, c.y)) > y0 + 4.0 or maxf(a.y, maxf(b.y, c.y)) < y0 - 0.5:
			continue
		level.append([a, b, c, area])
	var under := PackedFloat32Array()
	under.resize(w * d)
	under.fill(INF)
	for turn in 2:
		for t: Array in level:
			var a2: Vector3 = t[0]
			var b2: Vector3 = t[1]
			var c2: Vector3 = t[2]
			var area2: float = t[3]
			var x0 := maxi(0, ceili((minf(a2.x, minf(b2.x, c2.x)) - lo.x) / CELL_M - 0.5))
			var x1 := mini(w - 1, floori((maxf(a2.x, maxf(b2.x, c2.x)) - lo.x) / CELL_M - 0.5))
			var z0 := maxi(0, ceili((minf(a2.z, minf(b2.z, c2.z)) - lo.y) / CELL_M - 0.5))
			var z1 := mini(d - 1, floori((maxf(a2.z, maxf(b2.z, c2.z)) - lo.y) / CELL_M - 0.5))
			for z in range(z0, z1 + 1):
				var pz := lo.y + (z + 0.5) * CELL_M
				for x in range(x0, x1 + 1):
					var px := lo.x + (x + 0.5) * CELL_M
					var u := ((px - a2.x) * (c2.z - a2.z) - (c2.x - a2.x) * (pz - a2.z)) / area2
					var v := ((b2.x - a2.x) * (pz - a2.z) - (px - a2.x) * (b2.z - a2.z)) / area2
					if u < -0.001 or v < -0.001 or u + v > 1.001:
						continue
					var y := a2.y + (b2.y - a2.y) * u + (c2.y - a2.y) * v
					var k := x + z * w
					if turn == 0:
						if y <= y0 + TOP_M and y > top[k]:
							top[k] = y
					elif y > top[k] + 0.05 and y < under[k]:
						under[k] = y
	return [top, under]


## The places a man stands on, reached from inside the door: {cell: steps}.
static func _flood(stand: PackedByteArray, w: int, d: int, lo: Vector2, door: Vector2, inward: Vector2) -> Dictionary:
	var seen := {}
	var q := PackedInt32Array()
	for k in range(4, 20):
		var i := _cell(door + inward * (k * CELL_M), lo, w, d)
		if i >= 0 and stand[i] == 1:
			q.append(i)
			seen[i] = 0
			break
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		if int(seen[c]) >= REACH:
			continue
		@warning_ignore("integer_division")
		var z := c / w
		var x := c % w
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x2 := x + o.x
			var z2 := z + o.y
			if x2 < 0 or z2 < 0 or x2 >= w or z2 >= d:
				continue
			var i2 := x2 + z2 * w
			if stand[i2] == 1 and not seen.has(i2) and (_at(i2, lo, w) - door).dot(inward) > 0.2:      # never out again by the door
				seen[i2] = int(seen[c]) + 1
				q.append(i2)
	return seen


## Benches, stools and chairs: seat-high tops with air over them, near where a man can stand; facing the table before them, else the open room.
static func _seats(top: PackedFloat32Array, under: PackedFloat32Array, seen: Dictionary, w: int, d: int, lo: Vector2, fy: float, way: Callable) -> Array:
	var out: Array = []
	for z in range(3, d - 3):
		for x in range(3, w - 3):
			var i := x + z * w
			var h := top[i] - fy
			if h < SEAT_LO or h > SEAT_HI or under[i] - top[i] < 0.8:
				continue
			# a seat holds a man: its neighbours to the one side or the other are as high
			var wide := 0
			for o: int in [1, -1, w, -w]:
				wide += 1 if absf(top[i + o] - top[i]) < 0.07 else 0
			if wide < 2:
				continue
			var p := _at(i, lo, w)
			if way.call(p) or out.any(func(s: Dictionary) -> bool: return Vector2(s["at"].x, s["at"].z).distance_to(p) < APART_M):
				continue
			var near := false
			for k in range(1, 8):
				for o2: int in [1, -1, w, -w]:
					var j := i + o2 * k
					near = near or (j >= 0 and j < top.size() and seen.has(j))
			if not near:
				continue
			var face := Vector2.ZERO
			var best := 0.0
			for o3: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var score := _before(top, under, seen, w, d, x, z, o3, fy)
				if score > best:
					best = score
					face = Vector2(o3)
			if best <= 0.0:                      # the back row of a bed, or a ledge with a wall before it
				continue
			out.append({"at": Vector3(p.x, top[i], p.y), "face": face, "h": h})
	return out


## The cells are twice as coarse as a place at a table may be: whoever has a board before him within an arm's length is moved along the way he
## looks until its edge is AT_EDGE_M from him (his knees reach 25 cm, SeatedArms.EDGE begins at 22), as far as the seat under him goes.
const BACK_M := 0.09               # so much of the seat is behind the middle of him
const LEAST_EDGE_M := 0.2195        # SeatedArms.EDGE, 22 cm, less the rounding
const AT_EDGE_M := 0.235
const FINE_M := 0.0125
static func _to_board(col: PackedVector3Array, got: Array, fy: float) -> void:
	var flat: Array = []                          # the level faces a seat or a board is made of
	for i in range(0, col.size() - 2, 3):
		var y := col[i].y - fy
		if y > SEAT_LO and y < 1.0 and absf(col[i + 1].y - col[i].y) < 0.001 and absf(col[i + 2].y - col[i].y) < 0.001:
			flat.append(PackedVector2Array([Vector2(col[i].x, col[i].z), Vector2(col[i + 1].x, col[i + 1].z), Vector2(col[i + 2].x, col[i + 2].z), Vector2(y, 0.0)]))
	for s: Dictionary in got:
		var at := Vector2(s["at"].x, s["at"].z)
		var f: Vector2 = s["face"]
		var by: Array = flat.filter(func(t: PackedVector2Array) -> bool:
			return minf(t[0].x, minf(t[1].x, t[2].x)) < at.x + 0.9 and maxf(t[0].x, maxf(t[1].x, t[2].x)) > at.x - 0.9 \
					and minf(t[0].y, minf(t[1].y, t[2].y)) < at.y + 0.9 and maxf(t[0].y, maxf(t[1].y, t[2].y)) > at.y - 0.9)
		var high := func(k: float) -> float:
			var q := at + f * k + Vector2(f.y, f.x) * 0.003      # (off the line where two faces meet)
			var y2 := 0.0
			for t: PackedVector2Array in by:
				if t[3].x > y2 and Geometry2D.point_is_inside_triangle(q, t[0], t[1], t[2]):
					y2 = t[3].x
			return y2
		var edge := NAN
		var front := NAN
		for n in 57:
			var h: float = high.call(n * FINE_M)
			if h > SEAT_HI:
				edge = n * FINE_M
				break
			if h <= SEAT_LO and is_nan(front):
				front = n * FINE_M
		if is_nan(edge):
			continue
		var back := 0.0
		for n2 in range(1, 33):
			var h2: float = high.call(-n2 * FINE_M)
			if h2 < SEAT_LO or h2 > SEAT_HI:
				break
			back = -n2 * FINE_M
		var to := clampf(edge - AT_EDGE_M, back + BACK_M, maxf((edge if is_nan(front) else front) - 0.08, back + BACK_M)) if planted != "coarse" else 0.0
		s["at"] = (s["at"] as Vector3) + Vector3(f.x, 0.0, f.y) * to
		s["edge"] = edge - to                     # m from him to the board
	if planted == "coarse":
		return
	for i2 in range(got.size() - 1, -1, -1):      # a bench pushed so far under its board that his belly would be in it is no place
		if float((got[i2] as Dictionary).get("edge", 1.0)) < LEAST_EDGE_M:
			got.remove_at(i2)


## How well one sits at (x, z) looking `o`: the edge of the seat is within EDGE cells, and beyond it comes a table, or floor that can be walked on,
## the more of it the better. 0: his knees would be in a wall, or in another's back.
static func _before(top: PackedFloat32Array, under: PackedFloat32Array, seen: Dictionary, w: int, d: int, x: int, z: int, o: Vector2i, fy: float) -> float:
	var open := 0.0
	for k in range(1, 14):
		var xx := x + o.x * k
		var zz := z + o.y * k
		if xx < 0 or zz < 0 or xx >= w or zz >= d:
			break
		var i := xx + zz * w
		var h := top[i] - fy
		if open == 0.0 and h >= SEAT_LO and h <= SEAT_HI:
			if k > EDGE:
				return 0.0
			continue
		if open == 0.0 and h > SEAT_HI and h < 1.0 and under[i] - top[i] > 0.6:
			return 20.0 if _beyond(top, seen, w, d, xx, zz, o, fy) else 0.0
		if absf(h) > 0.13 or under[i] - top[i] < HEAD_M:
			break
		open += 1.0
	return open if open >= KNEES else 0.0


## Whether the table before him has another side: floor or a seat, not the wall it is fixed to.
static func _beyond(top: PackedFloat32Array, seen: Dictionary, w: int, d: int, x: int, z: int, o: Vector2i, fy: float) -> bool:
	for k in range(1, 14):
		var xx := x + o.x * k
		var zz := z + o.y * k
		if xx < 0 or zz < 0 or xx >= w or zz >= d:
			return false
		var i := xx + zz * w
		var h := top[i] - fy
		if seen.has(i) or (h >= SEAT_LO and h <= SEAT_HI):
			return true
		if h > 1.0 or h < -0.3:
			return false
	return false


## The room of building `b` (a settlement record's) in the world: `at` world places, `yaw` instead of `face`.
static func world_of(b: Dictionary, room: Dictionary) -> Dictionary:
	var put := func(s: Dictionary) -> Dictionary:
		var at: Vector3 = s["at"]
		var q: Vector2 = Vector2(b["pos"]) + SettlementPlanner.in_world(b, Vector2(at.x, at.z))
		var f: Vector2 = SettlementPlanner.in_world(b, s["face"])
		return {"at": Vector3(q.x, float(b["y"]) + at.y, q.y), "yaw": atan2(f.x, f.y), "h": float(s.get("h", 0.0))}
	var table := func(t: Dictionary) -> Dictionary:
		var p: Vector3 = t["pos"]
		var q: Vector2 = Vector2(b["pos"]) + SettlementPlanner.in_world(b, Vector2(p.x, p.z))
		var f: Vector2 = SettlementPlanner.in_world(b, Vector2(sin(float(t["yaw"])), cos(float(t["yaw"]))))
		return t.merged({"pos": Vector3(q.x, float(b["y"]) + p.y, q.y), "yaw": atan2(f.x, f.y), "top": float(b["y"]) + float(t["top"])}, true)
	var ground := PackedVector2Array()
	for c: Vector2 in room.get("ground", PackedVector2Array()):
		ground.append(Vector2(b["pos"]) + SettlementPlanner.in_world(b, c))
	return {"floor": float(b["y"]) + float(room["floor"]), "ground": ground, "tables": (room.get("tables", []) as Array).map(table), "seats": (room["seats"] as Array).map(put), "stands": (room["stands"] as Array).map(put), "cells": room["cells"]}


## Worker: the room of the house `part` as the region's kit has it (what stands in the world has let its shapes go: the kit reads them again).
static func grown(part: Dictionary, kit: Object) -> Dictionary:
	var pf: Dictionary = kit.call(&"prefab", part)
	var dw := SettlementDoors.doorway_of(pf)
	return measure(PackedVector3Array(), Vector3.ZERO, Vector3.BACK) if dw.is_empty() else measure(pf.get("col", PackedVector3Array()), dw["at"], dw["n"], String((part.get("style", {}) as Dictionary).get("culture", "")))
