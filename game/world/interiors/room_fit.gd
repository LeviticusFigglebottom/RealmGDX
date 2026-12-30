class_name RoomFit
extends RefCounted
## Sets a built room out for use: the ways from the front door to every place of use stay clear at their
## width, and so does the floor inside the door; loose furniture that stands in them, in a wall or in another piece goes to the
## nearest spot that is free. The builders stay as they are; this runs on what they built (VoxelCraft.grow_structure, ctx
## "rooms"), only for journeys begun since. No dice: the same building gives the same room.
##
## What belongs together moves as one and keeps facing as it did: a table with its seats and its ware, a bed with the chest at
## its foot, barrels on one another. What is good where it stands is not touched. What finds no spot is left out, and told.

const TABLES: Array[String] = ["table", "round_table", "trestle_table", "desk"]
const SEATS: Array[String] = ["bench", "stool", "chair", "armchair"]
const BEDS: Array[String] = ["bed", "pallet_bed", "bunk_bed", "bedroll"]
const STORES: Array[String] = ["barrel", "crate", "sack", "keg", "chest", "strongbox", "washstand", "chamber_pot", "bathtub", "wardrobe"]
## The tithe granary burns and is emptied by deeds that grow it again and compare (ValleyMatterSite, ValleyDeeds).
const LEAVE: Array[String] = ["granary"]
## What a builder set wrong and no rule finds a better place for, mended by hand: per kind of building [piece, its lowest corner
## as built, by how much it goes (OUT: it is taken out)]. What stands on it goes with it. test_rooms_kinds tells a mend that finds nothing.
const OUT := Vector3i(0, -999, 0)
const MENDS := {
	"tavern": [["counter", Vector3i(85, 21, 50), Vector3i(-6, 0, 0)]],      # theme-lint: ok (a key: the kind of building or piece)
	"sawmill": [["crate", Vector3i(20, 21, 24), Vector3i(64, 0, 36)]],                    # it left 0.6 m round the saw
	"moot_hall": [["counter", Vector3i(85, 21, 57), Vector3i(2, 0, 0)], ["pew", Vector3i(34, 21, 55), Vector3i(0, 0, 8)]],
	"bandit_hideout": [["pallet_bed", Vector3i(20, 14, 50), Vector3i(4, 0, -4)], ["pallet_bed", Vector3i(100, 14, 50), Vector3i(-4, 0, -4)],
		["crate", Vector3i(88, 14, 22), Vector3i(-5, 0, 7)], ["barrel", Vector3i(101, 14, 22), Vector3i(-1, 0, 6)]],
	"hillfort": [["crate", Vector3i(100, 14, 46), Vector3i(-5, 0, 0)]],
	"stone_keep": [["trestle_table", Vector3i(50, 22, 68), Vector3i(-18, 0, 18)]],        # beside the fire, off the way in; not before the weapons
	"watermill": [["sack", Vector3i(89, 21, 60), OUT]],          # behind the stones, where nobody comes; one stands upstairs  # theme-lint: ok (a key: the kind of building or piece)
	"council_hall": [["stocked_shelf", Vector3i(45, 61, 57), Vector3i(2, 0, 0)]],          # their backs were in the wall
	"guildhall": [["stocked_shelf", Vector3i(23, 61, 62), Vector3i(2, 0, 0)], ["trestle_table", Vector3i(46, 21, 52), Vector3i(-16, 0, 13)]],      # theme-lint: ok (a key: the kind of building or piece)
	"courthouse": [["stocked_shelf", Vector3i(23, 61, 59), Vector3i(2, 0, 0)], ["pew", Vector3i(32, 21, 54), Vector3i(-7, 0, 0)], ["pew", Vector3i(32, 21, 68), Vector3i(-7, 0, 0)]],
	"temple": [["pew", Vector3i(60, 18, 34), Vector3i(-9, 0, 0)], ["pew", Vector3i(82, 18, 34), Vector3i(10, 0, 0)],      # they left 0.4 m before the door
		["pew", Vector3i(82, 18, 70), Vector3i(10, 0, 0)], ["pew", Vector3i(60, 18, 70), OUT]],
}
const SMALL := 600               # what hangs together of fewer voxels than this is no building
const NOWHERE := Vector3i(9999, 0, 0)
const FAR := 44                  # as far as a piece is carried (2.75 m)
const NUDGE := 12                # as far off the ground floor (upstairs, in the yard): only out of what it stands in
const BEFORE_DOOR := 52          # 3.2 m: what one has before him coming in
const WAY_TO_FIRE := 16
const BY_COUNTER := 8
const HANGS := 34               # nothing hangs lower than this where one walks (2.1 m)
const BY := 26                   # a moved piece stands within this of a way

var vol: VoxelVolume
var led: RoomPieces
var a: RoomAudit
var kept := PackedByteArray()    # floor of the ways and of the door
var told := {"loose": 0, "moved": [], "left": [], "lost": []}
var _lay := 0
var ground := -1


## Whether the journey being played has its rooms set out.
static func on() -> bool:
	return RoomsSwitch.at(RoomsSwitch.FIRST_PASS)


static func takes(kind: String) -> bool:
	return kind not in LEAVE


## `uses` as RoomAudit.report has them. Moves the pieces in `v` and in `ledger`; returns {loose, moved: [[kind, by]], left: [kind]}.
static func settle(v: VoxelVolume, solid: PackedByteArray, ledger: RoomPieces, door: Vector3i, out: Vector2i, uses: Array, public: bool, mends: Array = [], ground := -1) -> Dictionary:
	var f := RoomFit.new()
	f.vol = v
	f.led = ledger
	uses = uses + ledger.feet
	ledger.sort_wares()
	f._mend(mends)
	f.ground = ground
	var probe := RoomAudit.new(v, solid, ground)
	var fy := -99
	if probe.stand_in(door, out, -1, uses):
		fy = probe.fy
		f._ground(solid, door, out, uses, public, fy, probe.deep if probe.yard else -1)
	f._elsewhere(solid, fy)
	return f.told


func _mend(mends: Array) -> void:
	for m: Array in mends:
		var at := -1
		for i in led.list.size():
			if int(led.list[i]["n"]) > 0 and String(led.list[i]["kind"]) == String(m[0]) and (led.list[i]["lo"] as Vector3i) == (m[1] as Vector3i):
				at = i
		if at < 0:
			(told["lost"] as Array).append(m)
			continue
		var g := {at: true}
		for turn in 3:
			for i in led.list.size():
				if not g.has(i) and int(led.list[i]["n"]) > 0 and (led.list[i]["lo"] as Vector3i).y > (led.list[at]["lo"] as Vector3i).y and g.keys().any(_on.bind(i, true)):
					g[i] = true
		_lift(g)
		for i: int in g:
			led.list[i]["hit"] = {}
			for p: Dictionary in led.list:
				(p["hit"] as Dictionary).erase(i)
		var by: Vector3i = m[2]
		_hanging(g.keys())
		if by == OUT:
			for i: int in g:
				led.list[i]["n"] = 0
				led.list[i]["vox"] = {}
			continue
		_draw(g.keys(), by)


func _ground(solid: PackedByteArray, door: Vector3i, out: Vector2i, uses: Array, public: bool, fy: int, below: int) -> void:
	var probe := RoomAudit.new(vol, solid, ground)
	probe.stand_in(door, out, fy, [], below)
	var sets := _sets(fy).filter(func(g: Array) -> bool:           # what stands in a yard or a square is left to it
		var r := _rect(g[0])
		var under := 0
		for z in range(maxi(r.position.y, 0), mini(r.end.y, probe.sz.z)):
			for x in range(maxi(r.position.x, 0), mini(r.end.x, probe.sz.x)):
				under += 1 if probe.covered(x, z) else 0
		return under * 4 >= r.get_area())
	if sets.is_empty():
		return
	var lifted := {}
	for g: Array in sets:
		for i: int in g:
			lifted[i] = true
	told["loose"] = sets.size()
	var bad := {}                        # what stands in the house or in another piece
	for c: Array in led.clips():
		bad[int(c[4])] = true
	var was := {}                        # pieces that touch take turns in being drawn: where all stay, all stays
	for i: int in lifted:
		for p: Vector3i in led.list[i]["vox"]:
			was[p] = vol.get_voxel(p.x, p.y, p.z)
	_lift(lifted)
	a = RoomAudit.new(vol, solid, ground)
	if not a.stand_in(door, out, fy, [], below):
		for g: Array in sets:
			_draw(g, Vector3i.ZERO)
		return
	_lay = a.sz.x * a.sz.z
	_keep_ways(uses, public, probe.open)
	# the good ones first, then the rest by weight: beds, tables, seats, stores
	var rest: Array = []
	for g: Array in sets:
		if not g.any(func(i: int) -> bool: return bad.has(i)) and _off_ways(g):
			_put(g, Vector3i.ZERO)
		else:
			rest.append(g)
	rest.sort_custom(func(p: Array, q: Array) -> bool: return _weight(p) * 1000 + int(p[0]) < _weight(q) * 1000 + int(q[0]))
	for g: Array in rest:
		var by := _spot(g)
		if by == NOWHERE:
			(told["left"] as Array).append(led.list[g[0]]["kind"])
			_hanging(g)
			for i: int in g:
				led.list[i]["n"] = 0
				led.list[i]["vox"] = {}
				led.list[i]["hit"] = {}
			continue
		(told["moved"] as Array).append([led.list[g[0]]["kind"], [by.x, by.z]])
		_hanging(g)
		_put(g, by)
	if (told["moved"] as Array).is_empty() and (told["left"] as Array).is_empty():
		for p: Vector3i in was:
			vol.set_voxel(p.x, p.y, p.z, was[p])
	for i in led.list.size():
		var hit: Dictionary = led.list[i]["hit"]
		for o: int in hit.keys():
			if lifted.has(o) or lifted.has(i):
				hit.erase(o)


func _weight(g: Array) -> int:
	var k := String(led.list[g[0]]["kind"])
	return 0 if k in BEDS else (1 if k in TABLES else (2 if k in SEATS else 3))


## Whether what hangs with its lowest voxel over `p` is less than 2.1 m over what is under it.
static func low(v: VoxelVolume, p: Vector3i) -> bool:
	for y in range(p.y, maxi(p.y - HANGS, -1), -1):
		if v.get_voxel(p.x, y, p.z) != 0:
			return true
	return false


static func loose(kind: String) -> bool:
	return kind in TABLES or kind in SEATS or kind in BEDS or kind in STORES


## The loose furniture of the ground floor, what belongs together in one set, its main piece first.
func _sets(fy: int) -> Array:
	var on_floor: Array = []
	for i in led.list.size():
		var p := led.list[i]
		if int(p["n"]) > 0 and absi((p["lo"] as Vector3i).y - fy) <= 1 and loose(String(p["kind"])):
			on_floor.append(i)
	var sets: Array = []
	var of := {}
	for i: int in on_floor:
		if String(led.list[i]["kind"]) in TABLES or String(led.list[i]["kind"]) in BEDS:
			of[i] = sets.size()
			sets.append([i])
	for i: int in on_floor:
		if of.has(i):
			continue
		var k := String(led.list[i]["kind"])
		var best := -1
		var bd := 7 if k in SEATS else 9
		for s in sets.size():
			var main := String(led.list[sets[s][0]]["kind"])
			if (k in SEATS and main in TABLES) or (k == "chest" and main in BEDS):
				var d := _gap(i, sets[s][0])
				if d < bd:
					bd = d
					best = s
		if best >= 0:
			(sets[best] as Array).append(i)
			of[i] = best
		else:
			of[i] = sets.size()
			sets.append([i])
	# what stands on them, however high
	for turn in 3:
		for i in led.list.size():
			if of.has(i) or int(led.list[i]["n"]) == 0 or (led.list[i]["lo"] as Vector3i).y <= fy + 1:
				continue
			for j: int in of.keys():
				if _on(i, j):
					of[i] = of[j]
					(sets[of[j]] as Array).append(i)
					break
	return sets


func _rect(i: int) -> Rect2i:
	var lo: Vector3i = led.list[i]["lo"]
	var hi: Vector3i = led.list[i]["hi"]
	return Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1)


func _gap(i: int, j: int) -> int:
	var p := _rect(i)
	var q := _rect(j)
	return maxi(maxi(p.position.x - q.end.x, q.position.x - p.end.x), maxi(maxi(p.position.y - q.end.y, q.position.y - p.end.y), 0))


## `i` stands on `j`: a voxel of its lowest layer is right over one of j's, or in its top.
func _on(i: int, j: int, turned := false) -> bool:
	if turned:                           # for any(): asked the other way round
		return _on(j, i)
	if not _rect(i).intersects(_rect(j)):
		return false
	var below: Dictionary = led.list[j]["vox"]
	var y := (led.list[i]["lo"] as Vector3i).y
	for p: Vector3i in led.list[i]["vox"]:
		if p.y == y and (below.has(p + Vector3i.DOWN) or below.has(p)):
			return true
	return false


func _lift(out: Dictionary) -> void:
	for i: int in out:
		for p: Vector3i in led.list[i]["vox"]:
			vol.set_voxel(p.x, p.y, p.z, led.beneath(p, out))
	for i: int in out:
		for p: Vector3i in led.list[i]["vox"]:
			if led.layers.has(p):
				led.layers[p] = (led.layers[p] as Array).filter(func(l: Array) -> bool: return not out.has(int(l[0])))


## `g` is lifted and goes elsewhere: tells what stood on it, was noted by nobody and now hangs in the air.
func _hanging(g: Array) -> void:
	for i: int in g:
		for p: Vector3i in led.list[i]["vox"]:
			var q := p + Vector3i.UP
			if vol.get_voxel(q.x, q.y, q.z) == 0 or vol.get_voxel(p.x, p.y, p.z) != 0:
				continue
			var seen := {q: true}
			var todo: Array[Vector3i] = [q]
			while not todo.is_empty() and seen.size() < SMALL:
				var c: Vector3i = todo.pop_back()
				for k in 27:
					var n := Vector3i(k % 3 - 1, k / 3 % 3 - 1, k / 9 - 1)
					if not seen.has(c + n) and vol.get_voxel(c.x + n.x, c.y + n.y, c.z + n.z) != 0:
						seen[c + n] = true
						todo.append(c + n)
			if seen.size() < SMALL:
				(told["lost"] as Array).append(["ware of the " + String(led.list[i]["kind"]), q, "in the air"])
				return


## Never over something in silence: a piece carried elsewhere that meets what stands there is told.
func _draw(g: Array, by: Vector3i) -> void:
	var into := 0
	for i: int in g:
		for p: Vector3i in led.list[i]["vox"] if by != Vector3i.ZERO else {}:
			into += 1 if vol.get_voxel(p.x + by.x, p.y + by.y, p.z + by.z) != 0 else 0
	if into > 4:
		(told["lost"] as Array).append([led.list[g[0]]["kind"], by, "is set into %d voxels of something" % into])
	for i: int in g:
		var l := led.list[i]
		var to := {}
		for p: Vector3i in l["vox"]:
			var t := p + by
			if not led.layers.has(t):
				led.layers[t] = [[-1, vol.get_voxel(t.x, t.y, t.z)]]
			(led.layers[t] as Array).append([i, l["vox"][p]])
			vol.set_voxel(t.x, t.y, t.z, l["vox"][p])
			to[t] = l["vox"][p]
		l["vox"] = to
		l["lo"] = (l["lo"] as Vector3i) + by
		l["hi"] = (l["hi"] as Vector3i) + by


## Drawn, and its floor taken for whoever comes next.
func _put(g: Array, by: Vector3i) -> void:
	_draw(g, by)
	for i: int in g:
		for p: Vector3i in led.list[i]["vox"]:
			var c := p.x + a.sz.x * p.z
			a.high[c] = mini(a.high[c], maxi(p.y - a.fy, 0))


## Marks the floor inside the door and the widest way there is, up to the wanted width, to each place of use. Where the room
## as it was built (`built`: its open floor) has such a way, it is that one, so that nothing gives way for a shorter.
func _keep_ways(uses: Array, public: bool, built: PackedByteArray) -> void:
	kept.resize(_lay)
	var need := RoomAudit.WAY_PUBLIC if public else RoomAudit.WAY
	var side := Vector2i(absi(a.out.y), absi(a.out.x))
	var wide := clampi(a.doorway(), 12, need)
	for k in range(1, (RoomAudit.DOOR_DEEP_PUBLIC if public else RoomAudit.DOOR_DEEP) + 5):
		for u in range(-wide / 2, wide / 2):
			var p := Vector2i(a.door.x, a.door.z) - a.out * k + side * u
			if p.x >= 0 and p.y >= 0 and p.x < a.sz.x and p.y < a.sz.z:
				kept[p.x + a.sz.x * p.y] = 1
	for u: Dictionary in uses:
		if absi(int(u.get("y", a.fy)) - a.fy) > 6 or not a.of_room(u):
			continue
		var most := RoomAudit.THROUGH if String(u["kind"]) == RoomAudit.STAIR else (RoomAudit.WAY if bool(u.get("staff", false)) else need)
		for n: int in [24, 20, 16, 14, 12, 10, 9]:         # as wide as the empty room lets, and where it was if it was that wide
			if n <= most and (_way(n, u["at"], built) or _way(n, u["at"], a.open)):
				break


## A square of n moved from the door to the nearest of `points` by the shortest way: its floor is kept. False: there is none.
func _way(n: int, points: Array, floor_open: PackedByteArray) -> bool:
	var fl := a.flat()
	var pre := HouseRoom._sums(floor_open, fl)
	var start := Vector2i(a.door.x, a.door.z) - a.out * (n / 2 + 4) - Vector2i(n / 2, n / 2)
	var q := PackedInt32Array()
	var from := {}
	for r in range(0, 14):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p := start + Vector2i(dx, dz)
				if q.is_empty() and maxi(absi(dx), absi(dz)) == r and HouseRoom._full(pre, fl, p.x, p.y, n):
					q.append(p.x + fl.x * p.y)
					from[q[0]] = -1
	var h := 0
	while h < q.size():
		var i := q[h]
		h += 1
		var c := Vector2i(i % fl.x, i / fl.x)
		for p: Vector2i in points:
			if (p.clamp(c, c + Vector2i(n - 1, n - 1)) - p).length_squared() <= RoomAudit.REACH * RoomAudit.REACH:
				while i >= 0:
					var o := Vector2i(i % fl.x, i / fl.x)
					for z in n:
						for x in n:
							kept[o.x + x + fl.x * (o.y + z)] = 1
					i = from[i]
				return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + d
			if HouseRoom._full(pre, fl, m.x, m.y, n) and not from.has(m.x + fl.x * m.y):
				from[m.x + fl.x * m.y] = i
				q.append(m.x + fl.x * m.y)
	return false


func _off_ways(g: Array) -> bool:
	return g.all(func(i: int) -> bool: return (led.list[i]["vox"] as Dictionary).keys().all(func(p: Vector3i) -> bool: return kept[p.x + a.sz.x * p.z] == 0))


## Every voxel of the set in free air over the floor, off the ways, and under this room's roof if it was.
func _fits(g: Array, by: Vector3i, indoors := false) -> bool:
	for i: int in g:
		for p: Vector3i in led.list[i]["vox"]:
			var t := p + by
			if t.x < 1 or t.z < 1 or t.x >= a.sz.x - 1 or t.z >= a.sz.z - 1:
				return false
			var c := t.x + a.sz.x * t.z
			if kept[c] == 1 or a.met_now(vol, t) or not a.met(t.x, a.fy - 1, t.z):
				return false
			if a.open[c] == 0 or (indoors and a.roof[c] == 0):
				return false
	return true


func _spot(g: Array) -> Vector3i:
	var box := _rect(g[0])
	var tall := 0
	for i: int in g:
		if absi((led.list[i]["lo"] as Vector3i).y - a.fy) <= 1:
			box = box.merge(_rect(i))
		tall = maxi(tall, (led.list[i]["hi"] as Vector3i).y - a.fy + 1)
	var store := _weight(g) == 3 or _weight(g) == 0
	# the floor it could stand on, for quick refusal; and what is near a way
	var room := PackedByteArray()
	room.resize(_lay)
	for c in _lay:
		room[c] = 1 if kept[c] == 0 and a.open[c] == 1 and a.high[c] >= tall and a.solid[a.data[c + _lay * (a.fy - 1)]] == 1 else 0
	var pre := HouseRoom._sums(room, a.flat())
	var ways := HouseRoom._sums(kept, a.flat())
	var indoors := false                 # what is indoors stays indoors
	for i: int in g:
		for p: Vector3i in led.list[i]["vox"]:
			indoors = indoors or a.roof[p.x + a.sz.x * p.z] == 1
	var best := NOWHERE
	var bd := 1 << 30
	for dz in range(-FAR, FAR + 1):
		for dx in range(-FAR, FAR + 1):
			var d := dx * dx + dz * dz
			if d >= bd or d > FAR * FAR:
				continue
			var r := Rect2i(box.position + Vector2i(dx, dz), box.size)
			if not Rect2i(Vector2i.ZERO, a.flat()).encloses(r) or _sum(pre, r) != r.get_area() or _sum(ways, r.grow(BY)) == 0:
				continue
			if (store and not _by_wall(r)) or not _fits(g, Vector3i(dx, 0, dz), indoors):
				continue
			d += _unwelcome(r, store)
			if d < bd:
				bd = d
				best = Vector3i(dx, 0, dz)
	return best


## What a spot costs although it is free: right before who comes in, before a fire, against a counter. Taken when there is no other.
func _unwelcome(r: Rect2i, store: bool) -> int:
	var n := 0
	var side := Vector2i(absi(a.out.y), absi(a.out.x))
	var at := Vector2i(a.door.x, a.door.z)
	var half := side * (clampi(a.doorway(), 12, RoomAudit.WAY_PUBLIC) / 2 + 6)
	if Rect2i(at - half, Vector2i.ZERO).expand(at + half).expand(at - a.out * BEFORE_DOOR).intersects(r):
		n += FAR * FAR
	if store:
		return n
	for i in led.list.size():
		if int(led.list[i]["n"]) == 0 or absi((led.list[i]["lo"] as Vector3i).y - a.fy) > 2:
			continue
		var k := String(led.list[i]["kind"])
		if k.contains("hearth") and _rect(i).grow(WAY_TO_FIRE).intersects(r):
			n += FAR * FAR
		elif k == "counter" and _rect(i).grow(BY_COUNTER).intersects(r):
			n += FAR * FAR / 2
	return n


func _sum(pre: PackedInt32Array, r: Rect2i) -> int:
	var q := r.intersection(Rect2i(Vector2i.ZERO, a.flat()))
	if not q.has_area():
		return 0
	var w := a.sz.x + 1
	return pre[q.end.y * w + q.end.x] - pre[q.position.y * w + q.end.x] - pre[q.end.y * w + q.position.x] + pre[q.position.y * w + q.position.x]


## Two thirds of a side of it within 0.15 m of a wall or of another piece.
func _by_wall(r: Rect2i) -> bool:
	for s: Array in [[r.position + Vector2i(-2, 0), Vector2i(0, 1), r.size.y], [r.position + Vector2i(0, -2), Vector2i(1, 0), r.size.x],
			[Vector2i(r.end.x + 1, r.position.y), Vector2i(0, 1), r.size.y], [Vector2i(r.position.x, r.end.y + 1), Vector2i(1, 0), r.size.x]]:
		var n := 0
		for k in int(s[2]):
			var p: Vector2i = (s[0] as Vector2i) + (s[1] as Vector2i) * k
			n += 1 if a.met_now(vol, Vector3i(p.x, a.fy + 4, p.y)) else 0
		if n * 3 >= int(s[2]) * 2:
			return true
	return false


## Off the ground floor nobody's ways are known here: a piece that stands in the building or in another is only moved out of it.
func _elsewhere(solid: PackedByteArray, fy: int) -> void:
	for c: Array in led.clips():
		var i := int(c[4])
		var p := led.list[i]
		if int(p["n"]) == 0 or absi((p["lo"] as Vector3i).y - fy) <= 1 or not loose(String(p["kind"])):
			continue
		_lift({i: true})
		var best := NOWHERE
		var bd := 1 << 30
		for dz in range(-NUDGE, NUDGE + 1):
			for dx in range(-NUDGE, NUDGE + 1):
				var d := dx * dx + dz * dz
				if d < bd and _airy(p, Vector3i(dx, 0, dz), solid):
					bd = d
					best = Vector3i(dx, 0, dz)
		if best == NOWHERE:
			_draw([i], Vector3i.ZERO)             # as the builder had it: the audit tells it
			continue
		_draw([i], best)
		(told["moved"] as Array).append([p["kind"], [best.x, best.z]])
		p["hit"] = {}


## Every voxel in the air, and the floor under each foot.
func _airy(p: Dictionary, by: Vector3i, solid: PackedByteArray) -> bool:
	var sz := vol.get_size()
	var y := (p["lo"] as Vector3i).y
	for q: Vector3i in p["vox"]:
		var t := q + by
		if t.x < 0 or t.z < 0 or t.x >= sz.x or t.z >= sz.z or vol.get_voxel(t.x, t.y, t.z) != 0:
			return false
		if t.y == y and y != ground and solid[vol.get_voxel(t.x, t.y - 1, t.z)] == 0:
			return false
	return true
