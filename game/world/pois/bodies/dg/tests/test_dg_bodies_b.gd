extends SceneTree
## Eight bodies among the 88 kinds of place, the wrecks, drowned and hidden ones (docs/cloud/dg/BODIES_B.md), each row of
## data/surfacing/bodies/dg_b.json on every land it names:
##   BB1  the same spec gives the same voxels; three seeds differ in plan, in size and in wear
##   BB2  it keeps to its half extents and its height, and is tall and broad enough to be known from 80 m
##   BB3  every voxel is carried: joined by faces to the ground, and where water stands to its bed
##   BB4  a man of the player's size walks from the way in to every hook the row names; nowhere he can come holds him
##   BB5  each state and each `used` word of the row is seen; the measure of blood too
##   BB6  voxels, palette and time stay in bounds
##   BB7  what moves is a part with a pivot, a drive and voxels of its own
##   BBx  planted: each of these checks catches the fault it is there for
## KINDS=a,b picks kinds. Exit code = failures.
## Run: godot --headless --path game --script res://world/pois/bodies/dg/tests/test_dg_bodies_b.gd

const Bodies := preload("res://world/pois/bodies/dg/dg_bodies_b.gd")
const SEEDS: Array[int] = [5, 8, 23]
const CELL := 2            # voxels: a quarter of a metre
const TALL := 14           # voxels a man needs over his feet
const STEP := 4            # voxels he steps up: half a metre
const JUMP := 8            # and jumps, to get out of a place he fell into
const MAX_MS := 6000       # on a shared machine; what a body takes is printed
const MAX_SOLID := 900000
const MAX_PALETTE := 96

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


func _spec(kind: String, sd: int, land := 0, state := "abandoned", used := {}, gore := "low") -> Dictionary:
	var row: Dictionary = Bodies.rows()[kind]
	var lands: Array = row["lands"]
	var l: Array = lands[land % lands.size()]
	return {"kind": kind, "seed": sd, "state": state, "culture": String(l[0]), "biome": String(l[1]), "extras": {}, "used": used, "gore": gore}


## The layer one stands on in every cell, from the bed up, with room for a man.
func _floors(c: PoiCanvas, data: PackedByteArray, i: int, k: int, bed: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lay := c.sx * c.sz
	var at := i + k * c.sx
	var free := 0
	for y in range(c.sy - 1, bed - 1, -1):
		if data[at + y * lay] == 0:
			free += 1
			continue
		if free >= TALL:
			out.append(y + 1)
		free = 0
	if free >= TALL:
		out.append(bed)
	return out


## {seen: cells (Vector3i: cell x, layer, cell z) reached from the way in, held: those with no way back}
func _walk(c: PoiCanvas, row: Dictionary) -> Dictionary:
	var data := c.vol.get_data()
	var nx := c.sx / CELL
	var nz := c.sz / CELL
	var floors: Array = []
	floors.resize(nx * nz)
	for q in nz:
		var bed := Bodies.bed_layer(c, row, q * CELL)
		for p in nx:
			floors[p + q * nx] = _floors(c, data, p * CELL, q * CELL, bed)
	var open: Array[Vector3i] = []
	for dx in range(-4, 5):
		open.append(Vector3i(nx / 2 + dx, c.gy, nz - 3))
	var starts := open.duplicate()
	var seen := {}
	var back := {}                      # cell -> cells it can be left from (the ways reversed, a jump allowed)
	var head := 0
	while head < open.size():
		var a := open[head]
		head += 1
		if seen.has(a):
			continue
		seen[a] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p2 := a.x + d.x
			var q2 := a.z + d.y
			if p2 < 1 or q2 < 1 or p2 >= nx - 1 or q2 >= nz - 1:
				continue
			for y: int in floors[p2 + q2 * nx]:
				if y - a.y > JUMP or a.y - y > 24:
					continue
				var b := Vector3i(p2, y, q2)
				if not _roomy(floors, nx, b):
					continue
				if not back.has(b):
					back[b] = []
				(back[b] as Array).append(a)
				if y - a.y <= STEP and not seen.has(b):
					open.append(b)
	# From the way in backwards over every step one may take: who is not met is held.
	var free := {}
	var todo: Array[Vector3i] = []
	for s: Vector3i in starts:
		todo.append(s)
	head = 0
	while head < todo.size():
		var a2 := todo[head]
		head += 1
		if free.has(a2):
			continue
		free[a2] = true
		for b2: Vector3i in back.get(a2, []):
			if not free.has(b2):
				todo.append(b2)
	var held: Array = []
	for a3: Vector3i in seen:
		if not free.has(a3):
			held.append(a3)
	# Fewer than four cells is no room for his two feet.
	return {"seen": seen, "held": held if held.size() >= 4 else []}


## He is two cells wide: one of the four squares of two by two that hold this cell lies nearly level.
func _roomy(floors: Array, nx: int, b: Vector3i) -> bool:
	var level := PackedByteArray()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var good := 0
			for y2: int in floors[b.x + dx + (b.z + dz) * nx]:
				good = maxi(good, int(absi(y2 - b.y) <= STEP))
			level.append(good)
	return bool(level[1] & level[3] & level[0]) or bool(level[1] & level[5] & level[2]) or bool(level[7] & level[3] & level[6]) or bool(level[7] & level[5] & level[8])


## The row's hooks nobody can come to within an arm's length (and those missing).
func _out_of_reach(c: PoiCanvas, row: Dictionary, seen: Dictionary) -> Array:
	var cells := {}
	for a: Vector3i in seen:
		var at := Vector2i(a.x, a.z)
		if not cells.has(at):
			cells[at] = []
		(cells[at] as Array).append(a.y)
	var out: Array = []
	var wants: Dictionary = row["hooks"]
	var met := {}
	for h: Dictionary in c.hooks:
		var kind := String(h["kind"])
		if not wants.has(kind):
			continue
		met[kind] = true
		var p: Vector3 = h["pos"]
		var at2 := Vector2i(c.vi(p.x) / CELL, c.vk(p.z) / CELL)
		var near := false
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				for y: int in cells.get(at2 + Vector2i(dx, dz), []):
					near = near or absi(y - c.vy(p.y)) <= 10
		if not near:
			out.append([kind, p.snapped(Vector3.ONE * 0.1)])
	for w: String in wants:
		if not met.has(w):
			out.append([w, "no such hook"])
	return out


## Solid voxels no chain of faces carries down to the ground, or to the bed where water stands: [how many, where one is].
func _hanging(c: PoiCanvas, row: Dictionary) -> Array:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var met := PackedByteArray()
	met.resize(data.size())
	var q := PackedInt32Array()
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		var bed := mini(Bodies.bed_layer(c, row, k), c.gy)
		for y in range(1, bed + 1):
			var at := y * lay + k * c.sx
			for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
				if data[at + i] != 0:
					met[at + i] = 1
					q.append(at + i)
	var head := 0
	while head < q.size():
		var a := q[head]
		head += 1
		for d: int in [1, -1, c.sx, -c.sx, lay, -lay]:
			var b := a + d
			if b >= 0 and b < data.size() and data[b] != 0 and met[b] == 0:
				met[b] = 1
				q.append(b)
	var solid := data.size() - data.count(0)
	if q.size() == solid:
		return [0, ""]
	for y2 in range(1, c.sy):
		for a2 in range(y2 * lay, (y2 + 1) * lay):
			if data[a2] != 0 and met[a2] == 0:
				return [solid - q.size(), c.at_m(a2 % c.sx, y2, (a2 % lay) / c.sx).snapped(Vector3.ONE * 0.1)]
	return [solid - q.size(), "?"]


## {lo, hi} in metres of all that is solid at ground level and over it; clipped: voxels that lie on the canvas' edge.
func _extent(c: PoiCanvas) -> Dictionary:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var lo := Vector3i(c.sx, c.sy, c.sz)
	var hi := Vector3i.ZERO
	var edge := 0
	var b := PoiCanvas.BORDER
	for y in range(c.gy, c.sy):
		if data.slice(y * lay, (y + 1) * lay).count(0) == lay:
			continue
		hi.y = maxi(hi.y, y)
		for k in c.sz:
			var at := y * lay + k * c.sx
			for i in c.sx:
				if data[at + i] == 0:
					continue
				lo.x = mini(lo.x, i)
				hi.x = maxi(hi.x, i)
				lo.z = mini(lo.z, k)
				hi.z = maxi(hi.z, k)
				edge += int(y > c.gy + 8 and (i <= b or k <= b or i >= c.sx - 1 - b or k >= c.sz - 1 - b))
	return {"size": Vector3(float(hi.x - lo.x), float(hi.y - c.gy), float(hi.z - lo.z)) * PoiCanvas.S, "edge": edge}


func _in_bounds(c: PoiCanvas, row: Dictionary) -> Array:
	var e := _extent(c)
	var out: Array = []
	var s: Vector3 = e["size"]
	var tall: Array = row["tall"]
	if s.y < float(tall[0]) or s.y > float(tall[1]):
		out.append(["height", s.y, tall])
	if maxf(s.x, s.z) < 10.0:
		out.append(["narrow", s])
	if int(e["edge"]) > 0:
		out.append(["cut off at the canvas' edge", e["edge"]])
	return out


func _run() -> void:
	await process_frame
	var rows := Bodies.rows()
	var env := OS.get_environment("KINDS")
	for kind: String in (env.split(",") if env != "" else PackedStringArray(rows.keys())):
		var row: Dictionary = rows[kind]
		var lands: Array = row["lands"]
		var plans := {}
		var sizes: Array = []
		var solids := {}
		var faults := {"BB2": [], "BB3": [], "BB4": [], "BB6": []}
		var ms := 0
		var most := 0
		for q in SEEDS.size():
			for land in lands.size():
				var state: String = row["states"][(q + land) % (row["states"] as Array).size()]
				var t0 := Time.get_ticks_msec()
				var g := Bodies.grow(_spec(kind, SEEDS[q], land, state))
				ms = maxi(ms, Time.get_ticks_msec() - t0)
				var c: PoiCanvas = g["canvas"]
				var who := "%d/%s/%s" % [SEEDS[q], lands[land][1], state]
				most = maxi(most, int(g["solid"]))
				if land == 0:
					sizes.append(_extent(c)["size"])
				var b := _in_bounds(c, row)
				if not b.is_empty():
					faults["BB2"].append([who, b])
				var hang := _hanging(c, row)
				if int(hang[0]) > 0 or float(g["floaters"]) > float(g["solid"]) * 0.02:
					faults["BB3"].append([who, hang, "swept", g["floaters"]])
				var w := _walk(c, row)
				var far := _out_of_reach(c, row, w["seen"])
				if not far.is_empty() or not (w["held"] as Array).is_empty():
					var hh: Array = w["held"]
					faults["BB4"].append([who, far, "held", hh.size(), hh.slice(0, 6).map(func(a: Vector3i) -> Vector3: return c.at_m(a.x * CELL, a.y, a.z * CELL).snapped(Vector3.ONE * 0.1))])
				if c.palette_used() > MAX_PALETTE:
					faults["BB6"].append([who, "palette", c.palette_used()])
			var plain := Bodies.grow(_spec(kind, SEEDS[q], 0, "abandoned"))
			plans[(plain["canvas"] as PoiCanvas).structure_digest()] = true
			solids[int(plain["solid"]) / 200] = true
		var base: PoiCanvas = Bodies.grow(_spec(kind, SEEDS[0]))["canvas"]
		var again: PoiCanvas = Bodies.grow(_spec(kind, SEEDS[0]))["canvas"]
		var apart := (sizes[0] as Vector3).distance_to(sizes[1]) > 0.2 and (sizes[1] as Vector3).distance_to(sizes[2]) > 0.2
		_ok("BB1", base.voxel_digest() == again.voxel_digest() and plans.size() == 3 and solids.size() == 3 and apart, "%s: the same twice, three of a kind differ" % kind, [plans.size(), solids.size(), sizes])
		_ok("BB2", faults["BB2"].is_empty(), "%s: in its bounds, and to be seen from afar" % kind, faults["BB2"])
		_ok("BB3", faults["BB3"].is_empty(), "%s: nothing hangs in the air" % kind, faults["BB3"])
		_ok("BB4", faults["BB4"].is_empty(), "%s: he walks to all it offers and out again" % kind, faults["BB4"])
		_ok("BB5", _unseen(kind, row).is_empty(), "%s: what was done to it is seen" % kind, _unseen(kind, row))
		if most > MAX_SOLID or ms > MAX_MS:
			faults["BB6"].append([most, ms])
		_ok("BB6", faults["BB6"].is_empty(), "%s: in its budget" % kind, "%d voxels, %d ms at most %s" % [most, ms, faults["BB6"]])
		if row.has("moves"):
			_ok("BB7", _parts_fault(Bodies.grow(_spec(kind, SEEDS[0]))["parts"], row).is_empty(), "%s: what moves is a part of its own" % kind, _parts_fault(Bodies.grow(_spec(kind, SEEDS[0]))["parts"], row))
	_planted()
	print("DG_BODIES_B: %d failed" % _failed)
	quit(_failed)


## Which of the row's states and `used` words change nothing.
func _unseen(kind: String, row: Dictionary, more: Array = []) -> Array:
	var out: Array = []
	var digs := {}
	for st: String in row["states"]:
		var d := (Bodies.grow(_spec(kind, SEEDS[0], 0, st))["canvas"] as PoiCanvas).structure_digest()
		if digs.has(d):
			out.append(st)
		digs[d] = true
	var st0: String = row["states"][0]
	var plain := Bodies.grow(_spec(kind, SEEDS[0], 0, st0))
	var data: PackedByteArray = (plain["canvas"] as PoiCanvas).vol.get_data()
	for u: String in (row["used"] as Array) + more:
		var other: PackedByteArray = (Bodies.grow(_spec(kind, SEEDS[0], 0, st0, {u: true}))["canvas"] as PoiCanvas).vol.get_data()
		var n := 0
		if other != data:
			for a in range(0, mini(data.size(), other.size()), 3):
				n += int(data[a] != other[a])
		# A third of the voxels looked at: forty of them are a chest, a lamp, a grave's flowers.
		if n < 40:
			out.append([u, n * 3])
	if bool(row.get("blood", true)):
		var by := {}
		for gore: String in ["off", "low", "full"]:
			by[(Bodies.grow(_spec(kind, SEEDS[0], 0, "abandoned", {}, gore))["canvas"] as PoiCanvas).voxel_digest()] = true
		if by.size() < 3:
			out.append(["gore", by.size()])
	return out


func _parts_fault(parts: Array, row: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for r: Dictionary in parts:
		var c: PoiCanvas = r["canvas"]
		seen[String(r["name"])] = String(r["drive"])
		if not r["axis"] is Vector3 or not r["at"] is Vector3 or c.vol.get_data().count(0) == c.vol.get_data().size():
			out.append(r["name"])
	for m: String in row["moves"]:
		if seen.get(m, "") != String(row["moves"][m]):
			out.append([m, "missing"])
	return out


func _planted() -> void:
	var rows := Bodies.rows()
	var kind: String = rows.keys()[0]
	var row: Dictionary = rows[kind]
	var c: PoiCanvas = Bodies.grow(_spec(kind, 5))["canvas"]
	_ok("BBx", int(_hanging(c, row)[0]) == 0, "planted: before the fault nothing hangs", _hanging(c, row))
	c.fill("stone", c.cx, c.sy - 8, c.cz + 60, c.cx + 1, c.sy - 7, c.cz + 61)
	_ok("BBx", int(_hanging(c, row)[0]) == 8, "planted: a stone in the air is caught", _hanging(c, row))
	# On the water: a plank that lies on its face and is held by nothing.
	c = Bodies.grow(_spec(kind, 5))["canvas"]
	var wet := {"water": {"edge": 40.0, "bed": 0.9, "shelf": 1.0}, "hooks": {}}
	c.vol.fill_box(Vector3i(0, 0, 0), Vector3i(c.sx - 1, c.sy - 1, c.sz - 1), 0)
	c.fill("plank", c.cx, c.gy, c.cz, c.cx + 9, c.gy, c.cz + 1)
	_ok("BBx", int(_hanging(c, wet)[0]) == 20 and int(_hanging(c, {"hooks": {}})[0]) == 0, "planted: a plank on the water with no post is caught, on dry ground it lies", _hanging(c, wet))
	# A hook walled in, and a pit nobody climbs out of.
	c = Bodies.grow(_spec(kind, 5))["canvas"]
	var one := {"hooks": {"planted": ""}}
	c.vol.fill_box(Vector3i(0, 0, 0), Vector3i(c.sx - 1, c.sy - 1, c.sz - 1), 0)
	c.hook("planted", Vector3.ZERO)
	_ok("BBx", _out_of_reach(c, one, _walk(c, one)["seen"]).is_empty(), "planted: an open hook is reached")
	c.ring("stone", c.cx, c.cz, 18.0, 14.0, c.gy, c.gy + 20, 4)
	_ok("BBx", _out_of_reach(c, one, _walk(c, one)["seen"]).size() == 1, "planted: a hook walled in is caught", _out_of_reach(c, one, _walk(c, one)["seen"]))
	c.vol.fill_box(Vector3i(0, 0, 0), Vector3i(c.sx - 1, c.sy - 1, c.sz - 1), 0)
	for s in 6:
		c.fill("stone", c.cx - 20, c.gy, c.cz + 60 - s * 4, c.cx + 20, c.gy + s * 3 + 2, c.cz + 63 - s * 4)
	c.ring("stone", c.cx, c.cz + 20, 20.0, 12.0, c.gy, c.gy + 17, 4)
	_ok("BBx", not (_walk(c, one)["held"] as Array).is_empty(), "planted: a pit that holds him is caught", (_walk(c, one)["held"] as Array).size())
	_ok("BBx", _unseen(kind, row, ["never_heard_of"]).size() == 1, "planted: a deed that leaves no mark is caught", _unseen(kind, row, ["never_heard_of"]))
	c = Bodies.grow(_spec(kind, 5))["canvas"]
	c.fill("stone", 0, c.gy + 12, c.cz, 20, c.gy + 14, c.cz + 3)
	_ok("BBx", not _in_bounds(c, row).is_empty(), "planted: what runs over the edge is caught", _in_bounds(c, row))
	_ok("BBx", _parts_fault([], {"moves": {"lamp": "wind"}}).size() == 1, "planted: a missing part is caught")
