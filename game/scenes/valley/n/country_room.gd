class_name CountryRoom
extends RefCounted
## Lane N (docs/cloud/n/reach/wishes.md): the room behind the door of a house he buys in a town of the country. Belorgard's three
## houses are grown with a bed, a chest and a hearth of his, and so are a town's empty houses (cloud X, OwnRoom); in a journey of the
## first country they are not, whatever people's they are, and are not grown again for him. There the room is read as an inn's is (InnRoom: the floor reached from the door), its own bed
## and hearth are found where its builder says they are used from (the prefab's `uses`), and what it lacks of a bed and a chest is
## set down where it stands at a wall and shuts nothing off.
##
##   lay(pf)          on a worker, in the house's own space: {floor, rect, looks, pieces, grid (InnRoom's, with the pieces set down in it)}
##                      looks  [{kind: bed | chest | hearth, pos, way}]: where one stands to use it, and which way it lies
##                      pieces [{kind: bed | chest, pos (its middle), yaw}]: what is set down here
##   frame(b, dr, r)  the same in the world, in the shape of ValleyHouseRoom's frames, for building `b` and its door `dr`
## Pure but for `mesh` (main thread). No RNG: one house, one room.

const S := 1.0 / 16.0
const CELL := InnRoom.CELL_M
const SIZES := {"bed": [Vector2(1.0, 1.9), Vector2(0.9, 1.65)], "chest": [Vector2(0.9, 0.65)]}      # along the wall, out of it (m)
const HIGH := {"bed": 0.6, "chest": 0.7}
const USE_M := 0.45                 # one stands this far before a piece
const OWN_REACH_M := 1.6            # a use of the house's own counts when floor is reached this near
const OWN_M := 0.3                  # nearer than this to its place of use he stands in it: the way to the thing is felt for
const ROOMY := 3                    # cells: a hand more than a man needs, so that he does not scrape along the bed; where there is no such place, as he fits
const KNEE_M := 0.4                 # what is lower is a step or a thing InnRoom has seen
const APART_M := 0.9                # between two places of use
const KEEP := 0.8                   # of the floor that stays reached

## Planted faults for the tests: "bare" (the room is read and nothing is set down or found in it), "thin" (thin timbers are not seen).
static var planted := ""


static func lay(pf: Dictionary) -> Dictionary:
	var out := {"floor": 0.0, "rect": Rect2(), "looks": [], "pieces": []}
	var dw := SettlementDoors.doorway_of(pf)
	if dw.is_empty():
		return out
	var door: Vector3 = dw["at"]
	var n: Vector3 = dw["n"]
	var m := InnRoom.measure(pf.get("col", PackedVector3Array()), door, n)
	if not m.has("grid") or (m["grid"]["seen"] as Dictionary).is_empty():
		return out
	var g := _walked(m, pf["col"], door, n)
	if g.is_empty():
		return out
	out["floor"] = m["floor"]
	var box: PackedVector2Array = m["ground"]
	out["rect"] = Rect2(box[0], box[2] - box[0]).abs()
	if planted == "bare":
		return out
	out["grid"] = g
	var taken: Array[Vector2] = []
	for kind: String in ["hearth", "bed"]:
		var at := _own(pf.get("uses", []), kind, g)
		if not at.is_empty():
			(out["looks"] as Array).append({"kind": kind, "pos": Vector3((at["stand"] as Vector2).x, float(m["floor"]), (at["stand"] as Vector2).y), "way": at["way"]})
			taken.append(at["stand"])
	for kind: String in ["bed", "chest"]:
		if kind == "bed" and (out["looks"] as Array).any(func(l: Dictionary) -> bool: return String(l["kind"]) == "bed"):
			continue
		for way_in: Array in [[SIZES[kind][0], ROOMY], [SIZES[kind][-1], ROOMY], [SIZES[kind][0], InnRoom.WIDE], [SIZES[kind][-1], InnRoom.WIDE]]:
			var size: Vector2 = way_in[0]
			var p := _place(g, size, Vector2(door.x, door.z), -Vector2(n.x, n.z).normalized(), taken, int(way_in[1]))
			if p.is_empty():
				continue
			var mid: Vector2 = p["mid"]
			var way: Vector2 = p["way"]
			(out["pieces"] as Array).append({"kind": kind, "size": size, "pos": Vector3(mid.x, float(m["floor"]), mid.y), "way": way})
			(out["looks"] as Array).append({"kind": kind, "pos": Vector3((p["stand"] as Vector2).x, float(m["floor"]), (p["stand"] as Vector2).y), "way": way})
			taken.append(p["stand"])
			break
	return out


## The floor behind the door of `pf` as he can walk it, whatever stands on it (InnRoom's grid); {} for none.
static func floor_of(pf: Dictionary) -> Dictionary:
	var dw := SettlementDoors.doorway_of(pf)
	if dw.is_empty():
		return {}
	var m := InnRoom.measure(pf.get("col", PackedVector3Array()), dw["at"], dw["n"])
	return _walked(m, pf["col"], dw["at"], dw["n"]) if m.has("grid") else {}


static func _walked(m: Dictionary, col: PackedVector3Array, door: Vector3, n: Vector3) -> Dictionary:
	var g: Dictionary = m["grid"]
	if planted != "thin":
		_bar(g, col, float(m["floor"]))
		g["seen"] = InnRoom._flood(InnRoom.standing(g["free"], int(g["w"]), int(g["d"])), int(g["w"]), int(g["d"]), g["lo"], Vector2(door.x, door.z), -Vector2(n.x, n.z).normalized())
	return g if not (g["seen"] as Dictionary).is_empty() else {}


## Takes from the free floor of `g` whatever a body strikes above it: every upright face between KNEE_M and HEAD_M over the floor that runs
## through a cell and not along its edge. InnRoom looks at the middle of each cell alone, and a brace or a post half a cell thick stands
## between two middles (a man stopped before a chest nobody could reach).
static func _bar(g: Dictionary, col: PackedVector3Array, floor_y: float) -> void:
	var w := int(g["w"])
	var d := int(g["d"])
	var lo: Vector2 = g["lo"]
	var free: PackedByteArray = g["free"]
	for i in range(0, col.size() - 2, 3):
		var a := col[i]
		var b := col[i + 1]
		var c := col[i + 2]
		if maxf(a.y, maxf(b.y, c.y)) < floor_y + KNEE_M or minf(a.y, minf(b.y, c.y)) > floor_y + InnRoom.HEAD_M:
			continue
		var x0 := (minf(a.x, minf(b.x, c.x)) - lo.x) / CELL
		var x1 := (maxf(a.x, maxf(b.x, c.x)) - lo.x) / CELL
		var z0 := (minf(a.z, minf(b.z, c.z)) - lo.y) / CELL
		var z1 := (maxf(a.z, maxf(b.z, c.z)) - lo.y) / CELL
		if minf(x1 - x0, z1 - z0) > 0.01:
			continue                                     # no upright face along the walls' own lines: a floor, a slope
		if x1 - x0 < 0.01 and absf(x0 - roundf(x0)) < 0.2 or z1 - z0 < 0.01 and absf(z0 - roundf(z0)) < 0.2:
			continue                                     # along the edge of the cells: what stands behind it is seen from its middle
		for z in range(maxi(0, floori(z0 + 0.1)), mini(d - 1, ceili(z1 - 0.1) - 1 if z1 - z0 > 0.01 else floori(z1)) + 1):
			for x in range(maxi(0, floori(x0 + 0.1)), mini(w - 1, ceili(x1 - 0.1) - 1 if x1 - x0 > 0.01 else floori(x1)) + 1):
				free[x + z * w] = 0
	g["free"] = free


## The house's own `kind` ("bed", also "bed_double" and the like): {stand: the reached floor nearest its place of use, way}.
static func _own(uses: Array, kind: String, g: Dictionary) -> Dictionary:
	for u: Dictionary in uses:
		if not String(u["kind"]).begins_with(kind):
			continue
		var at := Vector2((u["pos"] as Vector3).x, (u["pos"] as Vector3).z)
		var best := Vector2.INF
		for i: int in g["seen"]:
			var c := InnRoom._at(i, g["lo"], int(g["w"]))
			if c.distance_squared_to(at) < best.distance_squared_to(at):
				best = c
		if best.distance_to(at) <= OWN_REACH_M:
			return {"stand": best, "way": (at - best).normalized() if at.distance_to(best) > OWN_M else _solid_way(g, best)}
	return {}


## Which way the thing lies that one stands before at `at` (its builder names the standing place, not the thing): the nearest of the four
## sides where the floor ends, over the breadth of a man.
static func _solid_way(g: Dictionary, at: Vector2) -> Vector2:
	var w := int(g["w"])
	var d := int(g["d"])
	var free: PackedByteArray = g["free"]
	var i := InnRoom._cell(at, g["lo"], w, d)
	var c := Vector2i(i % w, i / w)      # op_lint: whole numbers
	var best := Vector2i(0, 1)
	var near := 99.0
	for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		var sum := 0.0
		for a in range(-2, 3):
			var k := 0
			while k < 16:
				var q := c + way * k + Vector2i(-way.y, way.x) * a
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= d or free[q.x + q.y * w] == 0:
					break
				k += 1
			sum += float(k) / 5.0
		if sum < near - 0.01:
			near = sum
			best = way
	return Vector2(best)


## Room for a piece of `size` with its back to a wall and somebody before it: {mid, way (to the wall), stand}, the one farthest from
## the door; {} for none. `wide`: the clear cells round him all the way to it. Marks its floor as
## taken in `g`.
static func _place(g: Dictionary, size: Vector2, door: Vector2, inward: Vector2, taken: Array[Vector2], wide: int) -> Dictionary:
	var w := int(g["w"])
	var d := int(g["d"])
	var free: PackedByteArray = g["free"]
	var seen: Dictionary = g["seen"]
	var lo: Vector2 = g["lo"]
	var cw := ceili(size.x / CELL)
	var cd := ceili(size.y / CELL)
	var cu := ceili(USE_M / CELL)
	var spots: Array = []
	for i: int in seen:                                   # where he would stand before it
		var sx := i % w
		@warning_ignore("integer_division")
		var sz := i / w
		var at := InnRoom._at(i, lo, w)
		var r := at - door
		if r.dot(inward) < 0.7 or taken.any(func(t: Vector2) -> bool: return t.distance_to(at) < APART_M):
			continue
		for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var along := Vector2i(-way.y, way.x)
			var o := Vector2i(sx, sz) + way * cu - along * (cw >> 1)
			var ok := true
			var wall := 0
			for a in cw:
				for b in cd + 1:
					var c := o + along * a + way * b
					var on := c.x >= 0 and c.y >= 0 and c.x < w and c.y < d and free[c.x + c.y * w] == 1
					if b == cd:
						wall += int(not on)
					elif not on:
						ok = false
						break
				if not ok:
					break
			if not ok or wall * 4 < cw * 3:
				continue
			var mid := InnRoom._at(o.x + o.y * w, lo, w) + (Vector2(along) * float(cw - 1) + Vector2(way) * float(cd - 1)) * 0.5 * CELL
			var rm := mid - door
			if absf(rm.dot(Vector2(-inward.y, inward.x))) < size.length() * 0.5 + 0.5 and rm.dot(inward) < size.length() * 0.5 + 1.2:
				continue                                          # the way in stays free
			spots.append({"mid": mid, "way": Vector2(way), "stand": at, "far": mid.distance_to(door), "o": o, "along": along, "i": i})
	spots.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p["i"]) < int(q["i"]) if is_equal_approx(float(p["far"]), float(q["far"])) else float(p["far"]) > float(q["far"]))
	var was := seen.size()
	for k in mini(spots.size(), 24 if wide == InnRoom.WIDE else 60):
		var s: Dictionary = spots[k]
		var left := free.duplicate()
		for a in cw:
			for b in cd:
				var c: Vector2i = (s["o"] as Vector2i) + (s["along"] as Vector2i) * a + Vector2i(s["way"]) * b
				left[c.x + c.y * w] = 0
		var now := InnRoom._flood(InnRoom.standing(left, w, d), w, d, lo, door, inward)
		var all: Array[Vector2] = taken.duplicate()
		all.append(s["stand"])
		if now.size() < int(float(was) * KEEP) - cw * cd * 2 or all.any(func(t: Vector2) -> bool: return not _reached(now, t, lo, w)):
			continue
		if wide > InnRoom.WIDE and not _reached(InnRoom._flood(InnRoom.standing(left, w, d, wide), w, d, lo, door, inward), s["stand"], lo, w):
			continue
		g["free"] = left
		g["seen"] = now
		return s
	return {}


static func _reached(seen: Dictionary, at: Vector2, lo: Vector2, w: int) -> bool:
	for i: int in seen:
		if InnRoom._at(i, lo, w).distance_to(at) < CELL * 1.5:
			return true
	return false


## What `lay` found, in the world, as ValleyHouseRoom.frame gives a house of Belorgard; `room`: the floor he can walk, along the wall
## and inward from the sill (the houses of a town stand at any angle).
static func frame(b: Dictionary, dr: Dictionary, r: Dictionary) -> Dictionary:
	if (r["looks"] as Array).is_empty():
		return {}
	var out: Vector3 = dr["out_dir"]
	var side := Vector3(-out.z, 0.0, out.x)
	var put := func(p: Vector3) -> Vector3:
		var q: Vector2 = Vector2(b["pos"]) + SettlementPlanner.in_world(b, Vector2(p.x, p.z))
		return Vector3(q.x, float(b["y"]) + p.y, q.y)
	var turned := func(v: Vector2) -> float:
		var q := SettlementPlanner.in_world(b, v)
		return atan2(q.x, q.y)
	var looks: Array[Dictionary] = []
	for l: Dictionary in r["looks"]:
		looks.append({"kind": l["kind"], "pos": put.call(l["pos"]), "floor": "g", "yaw": turned.call(l["way"])})
	var fitted: Array[Dictionary] = []
	for p: Dictionary in r["pieces"]:
		fitted.append({"kind": p["kind"], "size": p["size"], "pos": put.call(p["pos"]), "yaw": turned.call(p["way"])})
	var door: Vector3 = dr["door"]
	var rect: Rect2 = r["rect"]
	var a := Vector2(INF, INF)
	var z := Vector2(-INF, -INF)
	for c: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
		var rel: Vector3 = (put.call(Vector3(c.x, 0.0, c.y)) as Vector3) - door
		var h := Vector2(rel.dot(side), -rel.dot(out))
		a = a.min(h)
		z = z.max(h)
	var mid: Vector3 = put.call(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	return {"door": door, "out": out, "side": side, "w": float(dr["width"]), "h": float(dr["height"]), "looks": looks, "fitted": fitted,
		"centre": Vector2(mid.x, mid.z), "half": rect.size * 0.5, "room": Rect2(a, z - a).grow(0.35)}


## The bed or the chest itself, its middle on the floor at the origin, its back to +Z.
static func mesh(kind: String, size: Vector2) -> ArrayMesh:
	var cell := Vector3i(roundi(size.x / S), 24, roundi(size.y / S))
	var vol := VoxelVolume.new()
	vol.create(cell + Vector3i(2, 0, 2))
	var pal := InteriorHost.aliased(&"cottage")
	pal.apply_to(vol)
	var kit := BedroomKit.new(InteriorHost.new(vol, pal))
	var o := Vector3i(1, 0, 1)
	if kind == "bed":
		kit.bed(o, Vector3i(1, 0, 0), Vector3i(0, 0, 1), cell.x, cell.z, &"patch", 7)
	else:
		kit.chest(o, Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	var sz := vol.get_size()
	return vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3(-float(sz.x) * 0.5, 0.0, -float(sz.z) * 0.5)) as ArrayMesh
