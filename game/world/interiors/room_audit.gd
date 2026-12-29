class_name RoomAudit
extends RefCounted
## What a room is like to be in, read from its finished voxels and nothing else, so that every builder's rooms answer alike
## (docs/ROOMS.md). A voxel is 1/16 m. Pure: it can run on a worker.
##
##   var a := RoomAudit.new(vol, solid)               solid: 1 for each palette id a body meets (solid_of)
##   a.stand_in(door, out_dir)                        the ground floor, from its front door
##   a.way_to(points)                                 the widest way (voxels) from the door to the nearest of these
##   a.report(uses, public)                           {rule: [what is wrong, ...]}, see RULES
##
## What it does not know is which voxels are one piece: RoomPieces notes that while a builder works.

const BODY := 27                 # air a body needs over the floor (CottageInterior.CAP_H 26, and one)
const HEADROOM := 35             # 2.2 m over every way
const STEP := 4
const WAY := 16                  # 1.0 m
const WAY_PUBLIC := 24           # 1.5 m
const DOOR_DEEP := 24            # the clear space inside the door: 1.5 m deep, as wide as the doorway
const DOOR_DEEP_PUBLIC := 32     # 2 m where the public comes in
const REACH := 13                # a thing is used from 0.8 m
const LOW := 5                   # over this a thing that is drawn must be met (0.3 m)
const RULES: Array[String] = ["way", "door", "head", "ghost", "clip", "seat", "idle", "dense"]

var vol: VoxelVolume
var solid: PackedByteArray
var data: PackedByteArray
var sz: Vector3i
var fy := -1                     # the level a body stands at inside
var door := Vector3i.ZERO
var out := Vector2i(0, 1)
var open := PackedByteArray()    # a body can stand in this column, under a roof
var high := PackedInt32Array()   # air over the floor there
var _cov := {}


func _init(v: VoxelVolume, s: PackedByteArray) -> void:
	vol = v
	solid = s
	data = v.get_data()
	sz = v.get_size()


## 1 for every id a body meets. Leaves and other things that sway are drawn, and gone through.
static func solid_of(pal: VoxelPalette) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	var e: Array = pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		s[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return s


func met(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < sz.x and y < sz.y and z < sz.z and solid[data[x + sz.x * (z + sz.z * y)]] == 1


## False where no floor is found inside the door.
func stand_in(at: Vector3i, out_dir: Vector2i, level := -1) -> bool:
	door = at
	out = out_dir
	fy = level
	var k := 6
	while fy < 0 and k < 30:
		var p := Vector2i(at.x, at.z) - out * k
		for y in range(at.y + 6, maxi(at.y - 8, 1), -1):
			if met(p.x, y - 1, p.y) and not met(p.x, y, p.y) and p.x >= 0 and p.y >= 0:
				fy = y
				break
		k += 2
	if fy < 0:
		return false
	var lay := sz.x * sz.z
	open.resize(lay)
	high.resize(lay)
	for z in sz.z:
		for x in sz.x:
			var i := x + sz.x * z
			open[i] = 0
			var f := -1
			for y in range(mini(fy + STEP, sz.y - 1), maxi(fy - 1, 0), -1):
				if solid[data[i + lay * (y - 1)]] == 1 and solid[data[i + lay * y]] == 0:
					f = y
					break
			if f < 0:
				continue
			var h := 0
			while f + h < sz.y and h < 64 and solid[data[i + lay * (f + h)]] == 0:
				h += 1
			high[i] = h
			if h < BODY:
				continue
			var roof := h < 64 and f + h < sz.y
			var y2 := f + h
			while not roof and y2 < sz.y:
				roof = solid[data[i + lay * y2]] == 1
				y2 += 1
			open[i] = 1 if roof else 0
	# never out again by the door
	var side := Vector2i(absi(out.y), absi(out.x))
	for u in range(-40, 41):
		for k2 in range(0, 3):
			var q := Vector2i(at.x, at.z) + side * u + out * k2
			if q.x >= 0 and q.y >= 0 and q.x < sz.x and q.y < sz.z:
				open[q.x + sz.x * q.y] = 0
	_cov.clear()
	return true


func flat() -> Vector2i:
	return Vector2i(sz.x, sz.z)


## The floor a square of n voxels covers, moved from the door.
func cover(n: int) -> PackedByteArray:
	if not _cov.has(n):
		_cov[n] = HouseRoom._cover(open, flat(), Vector2i(door.x, door.z) - out * (n / 2 + 4), n)
	return _cov[n]


func way_to(points: Array, reach := REACH) -> int:
	for n: int in [32, 28, 24, 20, 16, 14, 12, 10, 9]:
		var c := cover(n)
		if points.any(func(p: Vector2i) -> bool: return HouseRoom._near(c, flat(), p, reach)):
			return n
	return 0


## The largest open square of the floor that is reached, voxels a side.
func largest() -> int:
	var c := cover(9)
	for n in range(80, 8, -4):
		if HouseRoom._largest(open, c, flat(), n):
			return n
	return 0


## How wide the doorway is, at a hand's height.
func doorway() -> int:
	var side := Vector2i(absi(out.y), absi(out.x))
	var best := 0
	for k in range(-1, 5):
		var n := 0
		for turn: int in [-1, 1]:
			var u := 0 if turn > 0 else 1
			while u < 24:
				var p := Vector2i(door.x, door.z) - out * k + side * (u * turn)
				if met(p.x, fy + 14, p.y):
					break
				u += 1
				n += 1
		if n < 40 and (best == 0 or n < best):
			best = n
	return best


## How deep the floor before the door is clear, `wide` voxels across.
func door_clear(wide: int) -> int:
	var side := Vector2i(absi(out.y), absi(out.x))
	var from := -1
	for k in range(1, 64):
		var free := true
		for u in range(-wide / 2, wide / 2):
			var p := Vector2i(door.x, door.z) - out * k + side * u
			free = free and HouseRoom._on(open, flat(), p)
		if free and from < 0:
			from = k                     # within the wall's thickness the opening is as wide as it is
		elif not free and from >= 0:
			return k - from
		elif not free and k > 14:
			return 0
	return 64


## [the lowest air over the way to `points`, where]: the way is the shortest one a body has.
func head_to(points: Array) -> Array:
	var c := cover(9)
	var start := -1
	var goal := {}
	for p: Vector2i in points:
		for dz in range(-REACH, REACH + 1):
			for dx in range(-REACH, REACH + 1):
				var q := p + Vector2i(dx, dz)
				if dx * dx + dz * dz <= REACH * REACH and HouseRoom._on(c, flat(), q):
					goal[q.x + sz.x * q.y] = true
	for k in range(3, 40):
		var p2 := Vector2i(door.x, door.z) - out * k
		if HouseRoom._on(c, flat(), p2):
			start = p2.x + sz.x * p2.y
			break
	if start < 0 or goal.is_empty():
		return [0, Vector2i.ZERO]
	var from := {start: -1}
	var q2 := PackedInt32Array([start])
	var h := 0
	while h < q2.size():
		var i := q2[h]
		h += 1
		if goal.has(i):
			var low := 99
			var at := i
			while i >= 0:
				var deep := (door.x - i % sz.x) * out.x + (door.z - i / sz.x) * out.y
				if high[i] < low and deep > 6:       # under the door's own lintel the door's height holds
					low = high[i]
					at = i
				i = from[i]
			return [low, Vector2i(at % sz.x, at / sz.x)]
		for d: int in [1, -1, sz.x, -sz.x]:
			var j := i + d
			if j >= 0 and j < c.size() and c[j] == 1 and not from.has(j):
				from[j] = i
				q2.append(j)
	return [0, Vector2i.ZERO]


## {taken: floor columns something stands on, floor: all of the room's, share}: the room is what one could walk to from the
## door if the furniture were not there, so everything on its floor that is not as tall as a wall.
func dense() -> Dictionary:
	var lay := sz.x * sz.z
	var wall := func(i: int) -> bool:
		return solid[data[i + lay * (fy + 3)]] == 1 and solid[data[i + lay * (fy + 20)]] == 1 and solid[data[i + lay * (fy + 32)]] == 1
	var p := Vector2i(door.x, door.z) - out * 9
	var q := PackedInt32Array([p.x + sz.x * p.y])
	var seen := PackedByteArray()
	seen.resize(lay)
	seen[q[0]] = 1
	var taken := 0
	var h := 0
	while h < q.size():
		var i := q[h]
		h += 1
		if solid[data[i + lay * (fy + STEP)]] == 1 or high[i] < BODY:
			taken += 1
		for d: int in [1, -1, sz.x, -sz.x]:
			var j := i + d
			var deep := (door.x - j % sz.x) * out.x + (door.z - j / sz.x) * out.y
			if j < 0 or j >= lay or seen[j] == 1 or deep < 5 or solid[data[j + lay * (fy - 1)]] == 0 or wall.call(j):
				continue
			seen[j] = 1
			q.append(j)
	return {"taken": taken, "floor": q.size(), "share": float(taken) / maxf(1.0, float(q.size()))}


## Columns of the room that are drawn over LOW and are met by nobody: [Vector3i ...], one a cluster's first.
func ghosts() -> Array:
	var c := cover(9)
	var out2: Array = []
	var n := 0
	for z in range(1, sz.z - 1):
		for x in range(1, sz.x - 1):
			if c[x + sz.x * z] == 0:
				continue
			for y in range(fy + LOW, mini(fy + BODY, sz.y)):
				var id := data[x + sz.x * (z + sz.z * y)]
				if id != 0 and solid[id] == 0:
					n += 1
					if out2.all(func(o: Vector3i) -> bool: return absi(o.x - x) + absi(o.z - z) > 10):
						out2.append(Vector3i(x, y, z))
					break
	return out2


## `uses` [{kind, at: [Vector2i ...]}]. {rule: [String]}; the rules without a fault are left out.
func report(uses: Array, public: bool) -> Dictionary:
	var bad := {}
	var say := func(rule: String, what: String) -> void: (bad.get_or_add(rule, []) as Array).append(what)
	var need := WAY_PUBLIC if public else WAY
	var clear := door_clear(clampi(doorway(), 12, need))
	var want := DOOR_DEEP_PUBLIC if public else DOOR_DEEP
	if clear < want:
		say.call("door", "%d of %d deep" % [clear, want])
	for u: Dictionary in uses:
		var staff := bool(u.get("staff", false))
		var w := way_to(u["at"])
		if w < (WAY if staff else need):
			say.call("way", "%s %d" % [u["kind"], w])
		var hd := head_to(u["at"])
		if int(hd[0]) > 0 and int(hd[0]) < HEADROOM:
			say.call("head", "%s %d at %s" % [u["kind"], hd[0], hd[1]])
	for g: Vector3i in ghosts():
		say.call("ghost", str(g))
	return bad
