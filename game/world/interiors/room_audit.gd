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
const LINTEL := 32               # 2.0 m will do under a lintel or a tie beam ...
const LINTEL_DEEP := 8           # ... no deeper than 0.5 m along the way
const STEP := 4
const WAY := 16                  # 1.0 m
const WAY_PUBLIC := 24           # 1.5 m
const THROUGH := 12              # behind a yard the way leads through the house's own door, and is as wide as that lets one: 0.75 m
const DOOR_DEEP := 24            # the clear space inside the door: 1.5 m deep, as wide as the doorway
const DOOR_DEEP_PUBLIC := 32     # 2 m where the public comes in
const REACH := 13                # a thing is used from 0.8 m
const LOW := 5                   # over this a thing that is drawn must be met (0.3 m)
## Rooms the public comes into: ways of 1.5 m. The rest: 1.0 m.
const PUBLIC: Array[String] = ["tavern", "wayside_inn", "inn", "coaching_inn", "chapel", "church", "temple", "shrine", "moot_hall", "guildhall", "courthouse", "trading_post", "general_store", "bakery",      # theme-lint: ok (a key: the kind of building or piece)
	"apothecary", "armourer", "bathhouse", "gaming_house", "covered_bazaar", "library", "hospital", "theatre", "cathedral", "monastery", "bank", "temple_citadel", "village_hall", "polder_hall",      # theme-lint: ok (a key: the kind of building or piece)
	"council_longhouse", "chief_mead_hall", "chief_blackhouse", "stave_hall", "hold_hall", "dome_temple", "podium_temple", "spirit_house", "basilica", "ziggurat_court", "clan_store",      # theme-lint: ok (a key: the kind of building or piece)
	"stilt_store", "fjord_store", "taberna", "spice_store", "trade_tent", "canopy_store", "burrow_store", "hold_store", "bank_house", "argentaria", "money_court", "khan_tent", "shop_house",      # theme-lint: ok (a key: the kind of building or piece)
	"smithy", "guild_hall", "town_hall", "tavern_hall"]      # theme-lint: ok (a key: the kind of building or piece)
const STAFF: Array[String] = ["bar", "work", "shop", "vault", "guard", "store", "strongroom"]      # places of those who work there: 1.0 m
const RULES: Array[String] = ["way", "door", "head", "ghost", "clip", "seat", "idle", "dense", "mend"]

var vol: VoxelVolume
var solid: PackedByteArray
var data: PackedByteArray
var sz: Vector3i
var fy := -1                     # the level a body stands at inside
var door := Vector3i.ZERO
var out := Vector2i(0, 1)
var open := PackedByteArray()    # a body can stand in this column, under a roof
var roof := PackedByteArray()        # 1 where something is overhead
var pieces: RoomPieces = null        # which voxels are furniture, when the builder told; without it all that is no wall counts
var yard := false                    # behind the door is a yard: floor without a roof counts too
var deep := 0                        # ... which lies so much lower than the house's floor (fy)
var within := PackedByteArray()      # the room as dense() walked it: its floor, furniture or not
var high := PackedInt32Array()   # air over the floor there
var _cov := {}


## `ground`: the first air over the land round the building (a builder's gy): the land itself is not in the volume.
func _init(v: VoxelVolume, s: PackedByteArray, ground := -1) -> void:
	vol = v
	solid = s
	data = v.get_data()
	sz = v.get_size()
	if ground > 0:
		var id := maxi(solid.find(1), 1)
		for i in range(sz.x * sz.z * (ground - 1), sz.x * sz.z * ground):
			if data[i] == 0:
				data[i] = id


static func is_public(kind: String) -> bool:
	return kind in PUBLIC


## A builder's room_slots as places of use: {kind, at, y, staff}.
static func uses_of(slots: Dictionary) -> Array:
	var out2: Array = []
	for what: Variant in slots:
		for s: Dictionary in slots[what]:
			var p := Vector3i(s["pos"])
			out2.append({"kind": String(s.get("id", what)), "at": [Vector2i(p.x, p.z)], "y": p.y, "staff": String(what) in STAFF, "yard": String(s.get("floor", "")) == "yard"})
	return out2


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


const AT_BOARD := Vector2(3.5, 4.5)       # from a seat's middle to the edge of its table: who sits there is 22 to 25 cm from it (InnRoom._to_board; SeatedArms.EDGE)
const BOARD_FAR := 14            # voxels: a table farther off is not his

## The table a seat with the corners `lo` and `hi` belongs to: [the way to it, voxels from the seat's middle to the edge of its board],
## [] without one. A bench is sat on across, a stool any way; the board is felt for at the seat's middle and halfway to its ends.
func board_of(lo: Vector3i, hi: Vector3i) -> Array:
	var long_x := hi.x - lo.x > hi.z - lo.z + 3
	var long_z := hi.z - lo.z > hi.x - lo.x + 3
	var mid := Vector2(lo.x + hi.x + 1, lo.z + hi.z + 1) * 0.5
	var best: Array = []
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		if (long_x and d.x != 0) or (long_z and d.y != 0):
			continue
		var half := 0.5 * float(hi.x - lo.x + 1 if d.x != 0 else hi.z - lo.z + 1)
		var wide := 0.25 * float(hi.z - lo.z + 1 if d.x != 0 else hi.x - lo.x + 1)
		for turn: float in [0.0, -1.0, 1.0]:
			var side := Vector2(d.y, d.x) * wide * turn
			for k in range(-2, BOARD_FAR - floori(half) + 1):
				var q := mid + side + Vector2(d) * (half + float(k) + 0.5)
				if not _is_board(floori(q.x), lo.y, floori(q.y)) or not _is_board(floori(q.x) + d.x * 3, lo.y, floori(q.y) + d.y * 3):
					continue                      # (a chair's back is as high as a table, and thin)
				if best.is_empty() or half + float(k) < float(best[1]) - 0.01:
					best = [d, half + float(k)]
				break
	return best


## A board at a table's height (0.6 to 0.95 m over `foot`) in this column, with air over it.
func _is_board(x: int, foot: int, z: int) -> bool:
	for y in range(foot + 15, foot + 8, -1):
		if met(x, y, z):
			return y < foot + 15 and not met(x, y + 1, z) and not met(x, y + 4, z) and not met(x, y + 9, z)
	return false


## The same in `v` as it stands now (`data` is of when this was made).
func met_now(v: VoxelVolume, p: Vector3i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < sz.x and p.y < sz.y and p.z < sz.z and solid[v.get_voxel(p.x, p.y, p.z)] == 1


## False where no floor is found inside the door. `below`: behind the door is a yard so much lower than `level`, as an earlier
## audit of the same house found (`deep`, where `yard`).
func stand_in(at: Vector3i, out_dir: Vector2i, level := -1, uses: Array = [], below := -1) -> bool:
	door = at
	out = out_dir
	fy = level
	deep = maxi(below, 0)
	yard = below >= 0
	if yard:
		_floors()
		return true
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
	yard = false
	_floors()
	if largest() < WAY:                      # a gate: the rooms lie round a yard, and the ways go through it
		yard = true
		_floors()
		var top := fy                        # the house itself stands a few steps over its yard
		for u: Dictionary in uses:
			var y := int(u.get("y", fy))
			if y > top and y <= fy + 8 and (u["at"] as Array).any(roofed):
				top = y
		if largest() > 0 and top > fy:
			deep = top - fy
			fy = top
			_floors()
	var was := fy
	for u: Dictionary in uses:               # up a flight of steps: the floor its places of use are on
		if largest() == 0 and level < 0:
			fy = int(u.get("y", was))
			_floors()
	if largest() == 0:
		fy = was
		_floors()
	return true


func _floors() -> void:
	var at := door
	var lay := sz.x * sz.z
	roof.resize(lay)
	roof.fill(0)
	open.resize(lay)
	high.resize(lay)
	for z in sz.z:
		for x in sz.x:
			var i := x + sz.x * z
			open[i] = 0
			high[i] = 0
			var f := -1
			for y in range(mini(fy + STEP, sz.y - 1), maxi(fy - 1 - deep, 0), -1):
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
			var over := h < 64 and f + h < sz.y
			var y2 := f + h
			while not over and y2 < sz.y:
				over = solid[data[i + lay * y2]] == 1
				y2 += 1
			roof[i] = 1 if over else 0
			open[i] = 1 if over or yard else 0
	# never out again by the door
	var side := Vector2i(absi(out.y), absi(out.x))
	for u in range(-40, 41):
		for k2 in range(0, 3):
			var q := Vector2i(at.x, at.z) + side * u + out * k2
			if q.x >= 0 and q.y >= 0 and q.x < sz.x and q.y < sz.z:
				open[q.x + sz.x * q.y] = 0
	_cov.clear()


func flat() -> Vector2i:
	return Vector2i(sz.x, sz.z)


## Something is overhead there and half a metre round it: the place is indoors.
func roofed(p: Vector2i) -> bool:
	for o: Vector2i in [Vector2i.ZERO, Vector2i(8, 0), Vector2i(-8, 0), Vector2i(0, 8), Vector2i(0, -8)]:
		var q := p + o
		if q.x < 0 or q.y < 0 or q.x >= sz.x or q.y >= sz.z:
			return false
		if not covered(q.x, q.y):
			return false
	return true


## Something is overhead there, whatever stands under it.
func covered(x: int, z: int) -> bool:
	for y in range(fy + BODY, sz.y):
		if data[x + sz.x * (z + sz.z * y)] != 0:
			return true
	return false


## The ground floor drawn, a sign for 2 x 2 columns: # wall or higher than a man, o furniture, . floor, : floor reached at the full
## width of a way, "," by a body only, ~ low (under 2.2 m), ? drawn but gone through, D the door, U a place of use; nothing: out of doors.
func plan(uses: Array, need := WAY) -> String:
	var wide := cover(need)
	var c := cover(9)
	var lay := sz.x * sz.z
	var loose := ghosts()
	var rows: Array[String] = []
	for z in range(0, sz.z - 1, 2):
		var r := ""
		for x in range(0, sz.x - 1, 2):
			var i := x + sz.x * z
			var s := " "
			if solid[data[i + lay * (fy + 4)]] == 1 and solid[data[i + lay * (fy + 26)]] == 1:
				s = "#"
			elif open[i] == 1:
				s = "~" if high[i] < HEADROOM else (":" if wide[i] == 1 else ("," if c[i] == 1 else "."))
			elif solid[data[i + lay * (fy - 1)]] == 1 and high[i] < BODY and roofed(Vector2i(x, z)):
				s = "o"
			if loose.any(func(g: Vector3i) -> bool: return absi(g.x - x) < 2 and absi(g.z - z) < 2):
				s = "?"
			if absi(x - door.x) < 2 and absi(z - door.z) < 2:
				s = "D"
			for u: Dictionary in uses:
				if (u["at"] as Array).any(func(p: Vector2i) -> bool: return absi(p.x - x) < 2 and absi(p.y - z) < 2):
					s = "U"
			r += s
		if r.strip_edges() != "":
			rows.append(r.rstrip(" "))
	var deep := ""                       # the way in, voxel by voxel: the lowest air across the doorway, - where a column is no floor
	var side := Vector2i(absi(out.y), absi(out.x))
	for k in range(0, 44):
		var low := 99
		for u in range(-clampi(doorway(), 12, 24) / 2, clampi(doorway(), 12, 24) / 2):
			var p := Vector2i(door.x, door.z) - out * k + side * u
			if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.z or open[p.x + sz.x * p.y] == 0:
				low = mini(low, -1 if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.z else -high[p.x + sz.x * p.y])
			else:
				low = mini(low, high[p.x + sz.x * p.y])
		deep += " %d" % low
	rows.append("way in (doorway %d wide):%s" % [doorway(), deep])
	return "\n".join(rows)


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
	var best := 0                        # a door's open leaf stands at one jamb: a body goes in a hand's breadth beside the middle
	for off: int in [0, -2, 2, -4, 4]:
		best = maxi(best, _door_clear(wide, off))
	return best


func _door_clear(wide: int, off: int) -> int:
	var side := Vector2i(absi(out.y), absi(out.x))
	var from := -1
	for k in range(1, 64):
		var free := true
		for u in range(-wide / 2, wide / 2):
			var p := Vector2i(door.x, door.z) - out * k + side * (u + off)
			free = free and HouseRoom._on(open, flat(), p)
		if free and from < 0:
			from = k                     # within the wall's thickness the opening is as wide as it is
		elif not free and from >= 0:
			return 64 if _the_house(k, wide, off, k - from) else k - from
		elif not free and k > 14:
			return 0
	return 64


## What ends the free floor there is the room's own wall, from the floor to over a man's head, or, a metre in and more, its stair,
## hearth or dais: a small room is no cluttered one.
func _the_house(k: int, wide: int, off: int, clear: int) -> bool:
	var side := Vector2i(absi(out.y), absi(out.x))
	for u in range(-wide / 2, wide / 2):
		var p := Vector2i(door.x, door.z) - out * k + side * (u + off)
		if not HouseRoom._on(open, flat(), p):
			for y in range(fy + 2, fy + HEADROOM):
				if is_instance_valid(pieces) and clear >= WAY:
					if pieces.owner.has(Vector3i(p.x, y, p.y)) or _moved_here(Vector3i(p.x, y, p.y)):
						return false
				elif not met(p.x, y, p.y):
					return false
	return true


func _moved_here(p: Vector3i) -> bool:
	for q: Dictionary in pieces.list:
		if int(q["n"]) > 0 and (q["vox"] as Dictionary).has(p):
			return true
	return false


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
			var way := PackedInt32Array()
			while i >= 0:
				if (door.x - i % sz.x) * out.x + (door.z - i / sz.x) * out.y > 6:       # under the front door's own lintel the door's height holds
					way.append(i)
				i = from[i]
			return _lowest(way)
		for d: int in [1, -1, sz.x, -sz.x]:
			var j := i + d
			if j >= 0 and j < c.size() and c[j] == 1 and not from.has(j):
				from[j] = i
				q2.append(j)
	return [0, Vector2i.ZERO]


## [the lowest air on a way, where], a lintel left out where there is something else.
func _lowest(way: PackedInt32Array) -> Array:
	var low := 99
	var at := 0
	var k := 0
	while k < way.size():
		var e := k
		var run := high[way[k]]
		if run < HEADROOM:
			while e + 1 < way.size() and high[way[e + 1]] < HEADROOM:
				e += 1
				run = mini(run, high[way[e]])
			if run >= LINTEL and e - k + 1 <= LINTEL_DEEP:
				k = e + 1
				continue
		for j in range(k, e + 1):
			if high[way[j]] < low:
				low = high[way[j]]
				at = way[j]
		k = e + 1
	return [low, Vector2i(at % sz.x, at / sz.x)]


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
		if high[i] < BODY:
			taken += 1
		for d: int in [1, -1, sz.x, -sz.x]:
			var j := i + d
			var into := (door.x - j % sz.x) * out.x + (door.z - j / sz.x) * out.y
			if j < 0 or j >= lay or seen[j] == 1 or into < 5 or (deep == 0 and solid[data[j + lay * (fy - 1)]] == 0) or wall.call(j):
				continue
			seen[j] = 1
			q.append(j)
	within = seen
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


## Behind the door is a yard, a square, a bridge, and no room.
func open_air() -> bool:
	return yard or not roofed(Vector2i(door.x, door.z) - out * 16)


## A yard, a pit, a jetty, a place before the house: not of this room.
func of_room(u: Dictionary) -> bool:
	if not (u["at"] as Array).any(roofed):
		return false
	return yard or not (bool(u.get("yard", false)) or (u["at"] as Array).all(func(p: Vector2i) -> bool: return (p.x - door.x) * out.x + (p.y - door.z) * out.y > 0))


## `uses` [{kind, at: [Vector2i ...]}]. {rule: [String]}; the rules without a fault are left out.
func report(uses: Array, public: bool) -> Dictionary:
	var bad := {}
	var say := func(rule: String, what: String) -> void: (bad.get_or_add(rule, []) as Array).append(what)
	var need := WAY_PUBLIC if public else WAY
	var clear := door_clear(clampi(doorway(), 12, need))
	if open_air():
		clear = 64                           # a gate, a bridge, a scaffold: no door to a room
	var want := DOOR_DEEP_PUBLIC if public else DOOR_DEEP
	if clear < want:
		say.call("door", "%d of %d deep" % [clear, want])
	for u: Dictionary in uses:
		if not of_room(u):
			continue
		var staff := bool(u.get("staff", false))
		var w := way_to(u["at"])
		if w < (THROUGH if yard else (WAY if staff else need)):
			say.call("way", "%s %d" % [u["kind"], w])
		var hd := head_to(u["at"])
		if int(hd[0]) > 0 and int(hd[0]) < HEADROOM:
			say.call("head", "%s %d at %s" % [u["kind"], hd[0], hd[1]])
	for g: Vector3i in ghosts():
		say.call("ghost", "%s of id %d" % [g, data[g.x + sz.x * (g.z + sz.z * g.y)]])
	return bad
