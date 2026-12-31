class_name HouseFill
extends RefCounted
## Furnishes the bare rooms of the peoples' own houses (CultureForms) by what each kind is for: until now a villa of fifty square metres had a
## fire, a bed, a chest and a stool, as a hut had. Which pieces, and how much of the floor they may take: data, `towns/house_fill.json`.
## Runs on a grown form after RoomFit, on a worker, for journeys whose rooms are RoomsSwitch.LIVED_IN or later. No dice but the house's seed.
##
## What stays free, whatever is set: the floor inside the door, three metres by three somewhere in the room (as far as it had them), a
## way of one metre to all that could be walked to before and to the front of every piece, the ring round the fire, and the windows.

const TABLE := "towns/house_fill.json"
const IRON := &"iron"               # theme-lint: ok, the palette's own material id
const E := 2                     # one cell is E by E voxels
const BODY := 27                 # air a body needs over the floor (RoomAudit.BODY)
const STEP := 5
const WIDE := 8                  # cells: a way of one metre
const OPEN := 26                 # cells: three metres, and a hand over (one cell in two is asked)
const FRONT := 6                 # cells before a piece from which it is used
const DOOR := 12                 # cells inside the door that stay free, each way
const FIRE := 9                  # cells round the fire
const USE := 6                   # cells round where somebody stands to his work
const NARROW := 6                # stairs where a metre has no room: 0.75 m
const FOOT := 5                  # cells of floor before the first tread and after the last
const TREAD := 4                 # up and on: the cottages' stairs (CottageGrammar)
const MOST := 16

const _Theme := preload("res://themes/theme_data.gd")
## Along the wall, off the wall, up: voxels. `free`: it stands in the room and not against a wall, with room on all sides.
const SIZES := {
	"bed": Vector3i(14, 26, 9), "chest": Vector3i(14, 9, 9), "cupboard": Vector3i(18, 8, 31), "shelf": Vector3i(26, 6, 32), "bench": Vector3i(24, 6, 7),
	"jars": Vector3i(26, 8, 13), "barrels": Vector3i(20, 10, 13), "sacks": Vector3i(24, 9, 10), "loom": Vector3i(24, 12, 30), "crates": Vector3i(20, 11, 18),
	"washstand": Vector3i(12, 8, 18), "cradle": Vector3i(12, 9, 9), "candles": Vector3i(14, 8, 24), "desk": Vector3i(20, 18, 14), "arms": Vector3i(20, 6, 28),
	"cushions": Vector3i(26, 12, 5), "table": Vector3i(28, 30, 13), "low_table": Vector3i(24, 24, 8),
	"lampstand": Vector3i(8, 8, 24), "basket": Vector3i(10, 8, 9), "stool": Vector3i(8, 8, 7),
}
const MANY: Array[String] = ["jars", "barrels", "sacks", "crates", "bench", "chest", "shelf", "cushions", "lampstand", "basket"]
const FREE: Array[String] = ["table", "low_table"]

var f: CultureForms
var nx := 0
var nz := 0
var level := 0                   # the height the most of the floor lies at, in the form's own frame
var stand := PackedByteArray()   # floor one walks from the door, at any height
var roofed := PackedByteArray()  # ... and has a roof over it
var place := PackedByteArray()   # ... at `level`, where a thing may be set
var wall := PackedByteArray()
var kept := PackedByteArray()
var kept_hard := PackedByteArray()
var _walk: PackedInt32Array      # sums of `stand`
var _from := Vector2i(-1, -1)
var _must: Array[Vector2i] = []
var feet: Array = []             # [the height of a floor, the floor before the stairs that begin there]


static func rows() -> Dictionary:
	return _Theme.table(TABLE).get("kinds", {})


## A people's house that has a row in the table.
static func takes(kind: String) -> bool:
	return rows().has(kind)


## Sets `kind`'s pieces out in the grown form, and the ways up where it has floors nobody came to. Returns what it set: [[piece, x, z, y]], voxels.
## `bare`: the ways up alone (a house the player may buy: furnishing it is his, OwnRoom).
static func fill(form: CultureForms, kind: String, bare := false) -> Array:
	var row: Dictionary = rows().get(kind, {})
	if row.is_empty() or form.door.is_empty():
		return []
	var me := HouseFill.new()
	me.f = form
	if bare:
		row = {"pieces": [], "floors": row.get("floors", [])}
	return me._fill(row)


func _fill(row: Dictionary) -> Array:
	var out: Array = []
	var d: Array = f.door                             # [x, y, z, w, h], it looks to +z
	var from := Vector3i(int(d[0]), int(d[1]), int(d[2]) - 4)
	var heights: Array = row.get("floors", [])
	var landings: Array[Vector3i] = []
	for up: int in heights:                           # the ways up first, one over the other: each begins where the last one ended
		_must.clear()
		if not _read(from, landings.size() > 0):
			break
		var top := _flight(up)
		if top.y < 0:
			break
		out.append(["stairs", top.x, top.z, top.y])
		landings.append(top)
		from = top
	from = Vector3i(int(d[0]), int(d[1]), int(d[2]) - 4)
	for i in landings.size() + 1:
		_must.clear()
		if _read(from if i == 0 else landings[i - 1], i > 0):
			_furnish(row["pieces"] if i == 0 else row.get("upstairs", []), i, out)
	return out


func _furnish(pieces_of: Array, storey: int, out: Array) -> void:
	var shares: Array = _Theme.table(TABLE).get("share_by_wealth", [0.1])
	var room := float(place.count(1)) * float(shares[clampi(f.wealth, 0, shares.size() - 1)])
	var list := pieces_of.duplicate()
	list.append_array(list.filter(func(p: String) -> bool: return p in MANY))      # once each as written; of stores a second time
	var k := storey * 40
	var n := 0
	for what: String in list:
		k += 1
		if n >= MOST or room <= 0.0:
			break
		var at := _spot(what, k)
		if at.is_empty():
			continue
		_draw(what, at, k)
		var s: Vector3i = SIZES[what]
		room -= float(s.x * s.y) / float(E * E)
		out.append([what, int(at["x"]), int(at["z"]), level])
		n += 1


# ------------------------------------------------------------------ a way up

## Stairs along a wall from this floor to the one one stands on at `up`, with the hole over them and a rail round it: treads of a quarter metre
## as the cottages have them, a metre wide. Returns where one steps off (y < 0: there is no room for them).
func _flight(up: int) -> Vector3i:
	var rise := up - level
	var n := (rise - 1) / TREAD                       # treads, the last a step under the floor above
	var run := n * TREAD / E
	var can := PackedByteArray()
	can.resize(nx * nz)
	for i in can.size():
		can[i] = 1 if place[i] == 1 and kept_hard[i] == 0 else 0
	var free := _sums(can)
	var best := INF
	var found: Array = []
	for w: int in [WIDE, NARROW]:                     # a metre wide where it can be
		for dir: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var lx := run if dir.x != 0 else w
			var lz := run if dir.y != 0 else w
			for z in range(0, nz - lz + 1):
				for x in range(0, nx - lx + 1):
					if not _all(free, x, z, lx, lz):
						continue
					if not _backed(x, z, lx, lz, Vector2i(-1, 0) if dir.y != 0 else Vector2i(0, -1), false) and not _backed(x, z, lx, lz, Vector2i(1, 0) if dir.y != 0 else Vector2i(0, 1), false):
						continue
					var foot := _end(x, z, lx, lz, -dir)
					var off := _end(x, z, lx, lz, dir)
					if not _all(_walk, foot.position.x, foot.position.y, foot.size.x, foot.size.y) or off.position.x < 0 or off.position.y < 0 or off.end.x > nx or off.end.y > nz:
						continue
					var far := (Vector2(x, z) + Vector2(lx, lz) * 0.5).distance_to(Vector2(nx, nz) * 0.5)      # the farthest from the middle
					if -far >= best or not _free_above(Rect2i(x, z, lx, lz), off, up):
						continue
					var was := stand.duplicate()
					_take([0, x, z, lx, lz])
					var got := _reached()
					var good := _comes(got, foot.get_center(), w / 2 + 2) and _must.all(func(m: Vector2i) -> bool: return _comes(got, m, USE + 2) or _in(m, x, z, lx, lz))
					stand = was
					_walk = _sums(stand)
					if good:
						best = -far
						found = [x, z, lx, lz, dir, foot, off]
		if not found.is_empty():
			break
	if found.is_empty():
		return Vector3i(0, -1, 0)
	_draw_flight(found, n, up)
	feet.append([level, found[5]])
	return Vector3i((found[6] as Rect2i).get_center().x * E, up, (found[6] as Rect2i).get_center().y * E)


## The floor at the end of a flight towards `dir`: as wide as it, and a body and a hand deep.
static func _end(x: int, z: int, lx: int, lz: int, dir: Vector2i) -> Rect2i:
	var deep := FOOT if mini(lx, lz) >= WIDE else FOOT - 1
	if dir.x != 0:
		return Rect2i(x + lx if dir.x > 0 else x - deep, z, deep, lz)
	return Rect2i(x, z + lz if dir.y > 0 else z - deep, lx, deep)


func _in(m: Vector2i, x: int, z: int, lx: int, lz: int) -> bool:
	return m.x >= x - 2 and m.y >= z - 2 and m.x < x + lx + 2 and m.y < z + lz + 2


## The floor above is there, with air for a head over it, where the stairs go through it and where one steps off.
func _free_above(at: Rect2i, off: Rect2i, up: int) -> bool:
	for r: Rect2i in [at, off]:
		for cz in range(r.position.y, r.end.y):
			for cx in range(r.position.x, r.end.x):
				if _air(cx * E, up - 1, cz * E) or not _air(cx * E, up, cz * E) or not _air(cx * E, up + BODY, cz * E):
					return false
				if r == at and not _air(cx * E, level + 20, cz * E):      # (a lamp on its chain)
					return false
	return true


func _draw_flight(at: Array, n: int, up: int) -> void:
	var x0 := int(at[0]) * E
	var z0 := int(at[1]) * E
	var lx := int(at[2]) * E
	var lz := int(at[3]) * E
	var dir: Vector2i = at[4]
	var length := lx if dir.x != 0 else lz
	var wide := lz if dir.x != 0 else lx
	# along: u from the foot, across: v
	var cell := func(u: int, v: int) -> Vector2i:
		return Vector2i(x0 + (u if dir.x > 0 else lx - 1 - u), z0 + v) if dir.x != 0 else Vector2i(x0 + v, z0 + (u if dir.y > 0 else lz - 1 - u))
	f._piece(&"stairs")
	for u in length:
		var tread := mini(u / TREAD, n - 1)
		var y := level + (tread + 1) * TREAD - 1                       # its upper voxel
		var hole := y + BODY + 5 > up - 4                    # from here on a head would meet the floor above
		for v in wide:
			var c: Vector2i = cell.call(u, v)
			if hole:
				for yy in range(up - 1, level + 20, -1):      # the floor above, as thick as it is
					if yy < up - 6:
						break
					f.gone(c.x, yy, c.y)
			for yt in range(maxi(y - 5, level), y + 1):
				f.put(c.x, yt, c.y, &"oak" if yt < y or v == 0 or v == wide - 1 else &"plank")
	f._done()
	# the rail round the hole, but where one steps off
	f._piece(&"rail")
	var first := length
	for u2 in length:
		if level + (mini(u2 / TREAD, n - 1) + 1) * TREAD - 1 + BODY + 5 > up - 4:
			first = mini(first, u2)
	for u3 in range(first - 1, length):
		for v2: int in ([-1, wide] if u3 >= first else range(-1, wide + 1)):
			var c2: Vector2i = cell.call(u3, v2)
			if f.filled(c2.x, up, c2.y) or not f.filled(c2.x, up - 1, c2.y):
				continue                                    # a wall is there
			f.put(c2.x, up + 14, c2.y, &"oak")
			if posmod(u3 + v2, 5) == 0:
				for yr in range(up, up + 14):
					f.put(c2.x, yr, c2.y, &"oak")
	f._done()


# ------------------------------------------------------------------ the room, read

func _air(x: int, y: int, z: int) -> bool:
	return y >= 0 and y < f.h and not f.filled(x, y, z)


## `from`: where one stands (voxels, the form's frame); `only`: this storey alone, and nothing of the door or of the works below.
func _read(from: Vector3i, only: bool) -> bool:
	level = 0
	stand = PackedByteArray()                         # each storey is read for itself
	roofed = PackedByteArray()
	place = PackedByteArray()
	wall = PackedByteArray()
	kept = PackedByteArray()
	nx = f.w / E
	nz = f.d / E
	var sz := f.vol.get_size()
	var data := f.vol.get_data()
	var lay := sz.x * sz.z
	var y0 := CultureForms.Y0
	var ways: Array[PackedInt32Array] = []            # every height one can stand at, a column at a time
	ways.resize(nx * nz)
	var sky := PackedInt32Array()
	sky.resize(nx * nz)
	sky.fill(-999)
	for z in nz:
		for x in nx:
			var c := x * E + sz.x * z * E
			var list := PackedInt32Array()
			var run := 0
			for y in sz.y:
				if data[c + lay * y] != 0:
					if run >= BODY:
						list.append(y - run - y0)
					run = 0
				else:
					run += 1
			if run >= BODY:                            # a court under the open sky is walked, nothing is set in it
				list.append(sz.y - run - y0)
				sky[x + nx * z] = sz.y - run - y0
			ways[x + nx * z] = list
	var d: Array = f.door                             # [x, y, z, w, h], it looks to +z
	var start := Vector2i(-1, -1)
	var sy := 0
	for k in range(0, 36, 2):
		var p := Vector2i(from.x, from.z - (0 if only else k)) / E
		if p.y < 0:
			break
		for y2: int in ways[p.x + nx * p.y]:
			if start.x < 0 and absi(y2 - from.y) <= STEP * 2:
				start = p
				sy = y2
		if start.x >= 0:
			break
	if start.x < 0:
		return false
	var low := PackedByteArray()                      # a bed one could step over: no way, but open to the eye
	low.resize(nx * nz)
	var at := PackedInt32Array()
	at.resize(nx * nz)
	at.fill(-999)
	at[start.x + nx * start.y] = sy
	var q: Array[Vector2i] = [start]
	var by := {}
	var h := 0
	var sill := nz if only else int(d[2]) / E - 1
	while h < q.size():
		var c2 := q[h]
		h += 1
		var here := at[c2.x + nx * c2.y]
		by[here] = int(by.get(here, 0)) + 1
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c2 + s
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= sill or at[m.x + nx * m.y] > -999:
				continue
			for y3: int in ways[m.x + nx * m.y]:
				if absi(y3 - here) <= STEP and (absi(y3 - sy) <= STEP if only else true):
					low[m.x + nx * m.y] = 1 if _on_a_thing(m, y3) else 0
					at[m.x + nx * m.y] = y3
					q.append(m)
					break
	for y4: int in by:
		if int(by[y4]) > int(by.get(level, 0)) or not by.has(level):
			level = y4
	stand.resize(nx * nz)
	place.resize(nx * nz)
	roofed.resize(nx * nz)
	wall.resize(nx * nz)
	kept.resize(nx * nz)
	kept_hard.resize(nx * nz)
	for z2 in nz:
		for x2 in nx:
			var i := x2 + nx * z2
			stand[i] = 1 if at[i] > -999 and low[i] == 0 else 0
			roofed[i] = 1 if at[i] > -999 and absi(at[i] - level) <= STEP and at[i] != sky[i] else 0      # (a throne one can climb is no open floor)
			place[i] = 1 if at[i] == level and sky[i] != level and low[i] == 0 else 0
			if stand[i] == 0 and f.filled(x2 * E, level + 6, z2 * E) and f.filled(x2 * E, level + 9, z2 * E):
				wall[i] = 1 if f.filled(x2 * E, level + 22, z2 * E) else 2      # 2: a window in it, or a low one
	_walk = _sums(stand)
	# what stays free
	if only:
		_keep(start, WIDE)
	else:
		for dz in range(0, DOOR):                      # the way in from the door, for the stairs too
			for dx in range(-int(d[3]) / 4 - 1, int(d[3]) / 4 + 2):
				var c3 := Vector2i(int(d[0]) / E + dx, int(d[2]) / E - 2 - dz)
				if c3.x >= 0 and c3.x < nx and c3.y >= 0:
					kept[c3.x + nx * c3.y] = 1
		if f.hearth.x >= 0:
			_keep(Vector2i(f.hearth.x, f.hearth.z) / E, FIRE - 2)
		for u: Array in f.uses:
			for t: Array in u[1]:
				_keep(Vector2i(int(t[0]), int(t[1])) / E, USE)
		for w: Array in f.works:
			_keep(Vector2i(int(w[1]), int(w[3])) / E, USE)
	kept_hard = kept.duplicate()                      # stairs may stand where a table may not
	if not only:
		_keep(Vector2i(int(d[0]), int(d[2])) / E, DOOR + 2)
		if f.hearth.x >= 0:
			_keep(Vector2i(f.hearth.x, f.hearth.z) / E, FIRE)
	for ft: Array in feet:
		if absi(int(ft[0]) - level) <= STEP:
			_keep((ft[1] as Rect2i).get_center(), WIDE + FOOT)      # past its corners too: a body comes from the side
	_from = _near_wide(start, 30)
	if _from.x < 0:
		return false
	_keep_open(start if only else Vector2i(-1, -1))
	var got := _reached()
	for u2: Array in (f.uses if not only else []):
		for t2: Array in u2[1]:
			_want(Vector2i(int(t2[0]), int(t2[1])) / E, got)
	for ft2: Array in feet:
		if absi(int(ft2[0]) - level) <= STEP:
			_must.append((ft2[1] as Rect2i).get_center())
	if f.hearth.x >= 0 and not only:
		_want(Vector2i(f.hearth.x, f.hearth.z) / E, got)
	for gz in range(4, nz, 12):                      # every part of the house one could walk to
		for gx in range(4, nx, 12):
			if got[gx + nx * gz] == 1:
				_must.append(Vector2i(gx, gz))
	return true


## A bed is low enough to be stepped on, and is no way all the same.
func _on_a_thing(c: Vector2i, y: int) -> bool:
	if not is_instance_valid(f.pieces):
		return false
	var i := int(f.pieces.owner.get(Vector3i(c.x * E, y - 1 + CultureForms.Y0, c.y * E), -1))
	if i < 0:
		return false
	var kind := String(f.pieces.list[i]["kind"])
	return kind not in RoomPieces.FLAT and kind != "stairs"


func _keep(c: Vector2i, r: int) -> void:
	for z in range(maxi(c.y - r, 0), mini(c.y + r + 1, nz)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, nx)):
			kept[x + nx * z] = 1


## The largest open square up to three metres, the nearest to the middle of the room, stays as it is. Upstairs (`by`: where one steps off) it is
## two and a half, by the stairs, so that a bed has a wall of its own.
func _keep_open(by: Vector2i) -> void:
	var mid := Vector2.ZERO
	var n := 0
	for i in stand.size():
		if stand[i] == 1:
			mid += Vector2(i % nx, i / nx)
			n += 1
	mid = mid / float(maxi(n, 1)) if by.x < 0 else Vector2(by)
	var under := _sums(roofed)                        # a court is open as it is
	var most := OPEN if by.x < 0 else 20
	for side in range(most, 9, -1):
		var best := INF
		var at := Vector2i(-1, -1)
		for z in range(0, nz - side):
			for x in range(0, nx - side):
				if _all(under, x, z, side, side):
					var far := (Vector2(x, z) + Vector2.ONE * side * 0.5).distance_squared_to(mid)
					if far < best:
						best = far
						at = Vector2i(x, z)
		if at.x >= 0:
			var more := 1 if side < most else 0            # a tight room, one cell more all round: only one voxel in two is asked
			for z2 in range(maxi(at.y - more, 0), mini(at.y + side + more, nz)):
				for x2 in range(maxi(at.x - more, 0), mini(at.x + side + more, nx)):
					kept[x2 + nx * z2] = 1
			return


func _sums(g: PackedByteArray) -> PackedInt32Array:
	var pre := PackedInt32Array()
	pre.resize((nx + 1) * (nz + 1))
	for z in nz:
		var row := 0
		for x in nx:
			row += g[x + nx * z]
			pre[(z + 1) * (nx + 1) + x + 1] = pre[z * (nx + 1) + x + 1] + row
	return pre


func _count(pre: PackedInt32Array, x: int, z: int, w: int, d: int) -> int:
	var x0 := clampi(x, 0, nx)
	var z0 := clampi(z, 0, nz)
	var x1 := clampi(x + w, x0, nx)
	var z1 := clampi(z + d, z0, nz)
	var n := nx + 1
	return pre[z1 * n + x1] - pre[z0 * n + x1] - pre[z1 * n + x0] + pre[z0 * n + x0]


func _all(pre: PackedInt32Array, x: int, z: int, w: int, d: int) -> bool:
	return x >= 0 and z >= 0 and x + w <= nx and z + d <= nz and _count(pre, x, z, w, d) == w * d


## The low corner of a metre by metre of floor nearest to `c`.
func _near_wide(c: Vector2i, r: int) -> Vector2i:
	var best := INF
	var out := Vector2i(-1, -1)
	for z in range(c.y - r, c.y + 1):
		for x in range(c.x - r / 2, c.x + r / 2 + 1):
			if _all(_walk, x, z, WIDE, WIDE):
				var far := Vector2(x + WIDE / 2 - c.x, z + WIDE / 2 - c.y).length_squared()
				if far < best:
					best = far
					out = Vector2i(x, z)
	return out


## What a square of a metre comes over, walked from the door.
func _reached() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(nx * nz)
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	if not _all(_walk, _from.x, _from.y, WIDE, WIDE):
		return out
	var q: Array[Vector2i] = [_from]
	seen[_from.x + nx * _from.y] = 1
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		for k in range(0, WIDE):
			out[c.x + k + nx * c.y] = 1
			out[c.x + k + nx * (c.y + WIDE - 1)] = 1
			out[c.x + nx * (c.y + k)] = 1
			out[c.x + WIDE - 1 + nx * (c.y + k)] = 1
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + s
			if _all(_walk, m.x, m.y, WIDE, WIDE) and seen[m.x + nx * m.y] == 0:
				seen[m.x + nx * m.y] = 1
				q.append(m)
	return out


func _comes(got: PackedByteArray, c: Vector2i, r: int) -> bool:
	for z in range(maxi(c.y - r, 0), mini(c.y + r + 1, nz)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, nx)):
			if got[x + nx * z] == 1:
				return true
	return false


func _want(c: Vector2i, got: PackedByteArray) -> void:
	if _comes(got, c, USE):
		_must.append(c)


# ------------------------------------------------------------------ a spot for a piece

## {x, z: its low corner in voxels, w, d: along x and z, back: Vector2i towards its wall (ZERO: free)}; {} where none will do.
func _spot(what: String, k: int) -> Dictionary:
	var s: Vector3i = SIZES[what]
	var can := PackedByteArray()
	can.resize(nx * nz)
	for i in can.size():
		can[i] = 1 if place[i] == 1 and stand[i] == 1 and kept[i] == 0 else 0
	var free := _sums(can)
	var along := ceili(float(s.x) / E)
	var deep := ceili(float(s.y) / E)
	var tried: Array = []                             # [order, x, z, w, d, back]
	var backs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
	if what in FREE:
		backs = [Vector2i.ZERO]
	for bi in backs.size():
		var b := backs[bi]
		var w := along if b.x == 0 else deep
		var d := deep if b.x == 0 else along
		for z in range(0, nz - d + 1):
			for x in range(0, nx - w + 1):
				if not _all(free, x, z, w, d):
					continue
				if b == Vector2i.ZERO:
					if not _all(_walk, x - FRONT, z - FRONT, w + 2 * FRONT, d + 2 * FRONT):
						continue
				else:
					# a wall behind it, near and along most of it (a round one too), no window behind what is tall; the floor before it free
					if not _backed(x, z, w, d, b, s.z > 14):
						continue
					var fx := x + w if b.x < 0 else (x - FRONT if b.x > 0 else x)
					var fz := z + d if b.y < 0 else (z - FRONT if b.y > 0 else z)
					if not _all(_walk, fx, fz, FRONT if b.x != 0 else w, FRONT if b.y != 0 else d):
						continue
				tried.append([VoxelVolume.hash3(x + 31 * bi, z, f.sd + k * 7), x, z, w, d, b])
	tried.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	for t: Array in tried.slice(0, 24):
		if not _clear_over(t, s.z):
			continue
		var was := stand.duplicate()
		_take(t)
		var got := _reached()
		var mid := Vector2i(int(t[1]) + int(t[3]) / 2, int(t[2]) + int(t[4]) / 2) - (t[5] as Vector2i) * (deep / 2 + FRONT / 2)
		var good := _must.all(func(m: Vector2i) -> bool: return _comes(got, m, USE + 2)) and _comes(got, mid, deep / 2 + FRONT if what in FREE else FRONT)
		if good:
			_must.append(mid)
			return {"x": int(t[1]) * E, "z": int(t[2]) * E, "w": int(t[3]) * E, "d": int(t[4]) * E, "back": t[5]}
		stand = was
		_walk = _sums(stand)
	return {}


func _backed(x: int, z: int, w: int, d: int, b: Vector2i, tall: bool) -> bool:
	var n := d if b.x != 0 else w
	var held := 0
	for i in n:
		for k in range(1, 5):
			var cx := x + i if b.x == 0 else (x - k if b.x < 0 else x + w - 1 + k)
			var cz := z + i if b.y == 0 else (z - k if b.y < 0 else z + d - 1 + k)
			if cx < 0 or cz < 0 or cx >= nx or cz >= nz:
				break
			var is_wall := wall[cx + nx * cz]
			if is_wall == 0:
				continue
			if tall and is_wall == 2:
				return false
			held += 1
			break
	return held * 10 >= n * 7


func _clear_over(t: Array, high: int) -> bool:
	for z in range(int(t[2]) * E, (int(t[2]) + int(t[4])) * E):
		for x in range(int(t[1]) * E, (int(t[1]) + int(t[3])) * E):
			if _air(x, level - 1, z):
				return false
			for y in range(level, level + high + 1):
				if not _air(x, y, z):
					return false
	return true


func _take(t: Array) -> void:
	for z in range(int(t[2]), int(t[2]) + int(t[4])):
		for x in range(int(t[1]), int(t[1]) + int(t[3])):
			stand[x + nx * z] = 0
	_walk = _sums(stand)


# ------------------------------------------------------------------ the pieces

var _at := {}


## A box of a piece in its own measure: `u` along its wall, `v` out from the wall, `y` over the floor.
func _b(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> void:
	var x := int(_at["x"])
	var z := int(_at["z"])
	var w := int(_at["w"])
	var d := int(_at["d"])
	var a := level + y0
	var b := level + y1
	var back: Vector2i = _at["back"]
	if back.y > 0:
		f.box(x + u0, a, z + d - 1 - v1, x + u1, b, z + d - 1 - v0, g)
	elif back.x < 0:
		f.box(x + v0, a, z + u0, x + v1, b, z + u1, g)
	elif back.x > 0:
		f.box(x + w - 1 - v1, a, z + u0, x + w - 1 - v0, b, z + u1, g)
	else:
		f.box(x + u0, a, z + v0, x + u1, b, z + v1, g)


func _pick(of: Array, k: int) -> StringName:
	return of[posmod(k + f.sd, of.size())]


func _draw(what: String, at: Dictionary, k: int) -> void:
	_at = at
	var s: Vector3i = SIZES[what]
	var u := s.x - 1
	var v := s.y - 1
	var cloth: StringName = _pick([&"rug", &"tunic", &"rpaint", &"ochre"], k)
	f._piece(StringName({"cupboard": "wardrobe", "shelf": "stocked_shelf", "jars": "jar", "barrels": "barrel", "sacks": "sack", "crates": "crate", "low_table": "table", "arms": "weapon_rack"}.get(what, what)))
	match what:
		"bed":
			_b(0, 1, 0, u, 4, v, &"plank")
			for c: Vector2i in [Vector2i(0, 0), Vector2i(u - 1, 0), Vector2i(0, v - 1), Vector2i(u - 1, v - 1)]:
				_b(c.x, 0, c.y, c.x + 1, 0, c.y + 1, &"oak")
			_b(0, 5, 0, u, 8, 0, &"oak")
			_b(1, 5, 1, u - 1, 6, v - 1, cloth)
			_b(1, 7, 1, u - 1, 8, 5, &"linen")
		"chest":
			_b(0, 0, 0, u, 6, v, &"oak")
			_b(0, 7, 1, u, 7, v - 1, &"plank")
			for x: int in [2, u - 2]:
				_b(x, 0, v, x, 6, v, IRON)
		"cupboard":
			_b(0, 0, 0, u, 29, v - 1, &"plank")
			_b(0, 30, 0, u, 30, v, &"oak")
			_b(0, 0, v, 0, 29, v, &"oak")
			_b(u, 0, v, u, 29, v, &"oak")
			_b(u / 2, 1, v, u / 2 + 1, 29, v, &"oak")
			_b(u / 2 - 2, 14, v, u / 2 - 2, 16, v, IRON)
			_b(u / 2 + 3, 14, v, u / 2 + 3, 16, v, IRON)
		"shelf":
			for x2: int in [0, u]:
				_b(x2, 0, 0, x2, 31, v, &"oak")
			var goods: Array[StringName] = [&"straw", &"rpaint", &"linen", &"ochre", &"tunic", &"belt"]
			for r in 4:
				_b(0, r * 10 + 1, 0, u, r * 10 + 1, v, &"plank")
				var g := 2
				while r < 3 and g < u - 4:
					var ww := 3 + int(VoxelVolume.hash3(g, r, f.sd % 97 + k) * 3.0)
					_b(g, r * 10 + 2, 1, g + ww - 1, r * 10 + 4 + int(VoxelVolume.hash3(g, r, 5 + k) * 4.0), v - 1, goods[posmod(g + r + k, goods.size())])
					g += ww + 1
		"bench":
			_b(0, 5, 0, u, 6, v, &"plank")
			for x3: int in [1, u - 2]:
				_b(x3, 0, 0, x3 + 1, 4, v, &"oak")
		"jars":
			for j in 3:
				var c2 := 4 + j * 9
				var hh := 9 + posmod(j * 2 + f.sd + k, 4)
				var clay: StringName = &"rpaint" if j % 2 == 0 else &"ochre"
				_b(c2 - 2, 0, 2, c2 + 2, 0, v - 1, clay)
				_b(c2 - 3, 1, 1, c2 + 3, hh - 4, v, clay)
				_b(c2 - 2, hh - 3, 2, c2 + 2, hh - 2, v - 1, clay)
				_b(c2 - 1, hh - 1, 3, c2 + 1, hh, v - 2, &"linen")
		"barrels":
			for j2 in 2:
				var c3 := 4 + j2 * 11
				_b(c3 - 4, 0, 1, c3 + 4, 11, v - 1, &"plank")
				_b(c3 - 3, 0, 0, c3 + 3, 11, v, &"plank")
				for y: int in [2, 9]:
					_b(c3 - 4, y, 1, c3 + 4, y, v - 1, IRON)
					_b(c3 - 3, y, 0, c3 + 3, y, v, IRON)
		"sacks":
			for j3 in 3:
				var c4 := 4 + j3 * 8
				_b(c4 - 3, 0, 1, c4 + 3, 5 + j3 % 2, v - 1, &"linen")
				_b(c4 - 2, 6 + j3 % 2, 2, c4 + 2, 7 + j3 % 2, v - 2, &"linen")
				_b(c4, 8 + j3 % 2, 4, c4, 8 + j3 % 2, 4, &"rope")
		"loom":
			for x4: int in [0, u - 1]:
				_b(x4, 0, 1, x4 + 1, 28, 2, &"oak")
				_b(x4, 0, 1, x4 + 1, 1, v, &"oak")
			_b(0, 27, 1, u, 29, 3, &"oak")
			_b(3, 6, 2, u - 3, 26, 2, &"linen")
			_b(3, 6, 2, u - 3, 15, 2, cloth)
			_b(3, 3, 2, u - 3, 4, 3, &"plank")
		"crates":
			_b(0, 0, 0, 10, 9, v, &"plank")
			_b(12, 0, 1, u, 7, v - 1, &"plank")
			_b(2, 10, 1, 9, 16, v - 2, &"plank")
			for y2: int in [0, 9]:
				_b(0, y2, v, 10, y2, v, &"oak")
		"washstand":
			for x5: int in [0, u]:
				_b(x5, 0, 0, x5, 10, 0, &"oak")
				_b(x5, 0, v, x5, 10, v, &"oak")
			_b(0, 11, 0, u, 12, v, &"plank")
			_b(2, 13, 1, 7, 15, v - 1, &"whitewash")
			_b(9, 13, 2, 10, 17, 4, &"ochre")
		"cradle":
			_b(1, 0, 0, 2, 1, v, &"oak")
			_b(u - 2, 0, 0, u - 1, 1, v, &"oak")
			_b(0, 2, 0, u, 6, v, &"plank")
			_b(1, 6, 1, u - 1, 7, v - 1, &"linen")
			_b(4, 7, 1, u - 1, 8, v - 1, cloth)
		"candles":
			_b(0, 0, 0, u, 11, v, &"ashlar")
			_b(0, 12, 0, u, 12, v, cloth)
			for j4 in 3:
				_b(2 + j4 * 4, 13, 3, 3 + j4 * 4, 15 + j4 % 2 * 3, 4, &"linen")
				_b(2 + j4 * 4, 16 + j4 % 2 * 3, 3, 2 + j4 * 4, 16 + j4 % 2 * 3, 3, &"lamp")
		"desk":
			_b(0, 11, 0, u, 12, 9, &"plank")
			_b(0, 0, 0, 1, 10, 9, &"oak")
			_b(u - 1, 0, 0, u, 10, 9, &"oak")
			_b(3, 13, 2, 9, 13, 7, &"linen")
			_b(12, 13, 2, 16, 14, 5, cloth)
			_b(6, 6, 12, 13, 7, v, &"plank")                 # its stool
			for c5: Vector2i in [Vector2i(6, 12), Vector2i(13, 12), Vector2i(6, v), Vector2i(13, v)]:
				_b(c5.x, 0, c5.y, c5.x, 5, c5.y, &"oak")
		"arms":
			_b(0, 0, 0, u, 2, v, &"oak")
			_b(0, 18, 0, u, 19, 1, &"oak")
			for x6: int in [0, u]:
				_b(x6, 3, 0, x6, 19, 0, &"oak")
			for j5 in 4:
				_b(3 + j5 * 4, 3, 2, 3 + j5 * 4, 24, 2, &"plank")
				_b(3 + j5 * 4, 25, 2, 3 + j5 * 4, 27, 2, IRON)
		"cushions":
			_b(0, 0, 0, u, 1, v, &"rug")
			for j6 in 3:
				_b(1 + j6 * 8, 2, 1, 7 + j6 * 8, 4, 6, [cloth, &"ochre", &"tunic"][j6])
		"table":
			_b(0, 10, 9, u, 11, v - 9, &"plank")
			for c6: Vector2i in [Vector2i(1, 10), Vector2i(u - 2, 10), Vector2i(1, v - 11), Vector2i(u - 2, v - 11)]:
				_b(c6.x, 0, c6.y, c6.x + 1, 9, c6.y + 1, &"oak")
			for v0: int in [1, v - 4]:
				_b(1, 5, v0, u - 1, 6, v0 + 3, &"plank")
				for x7: int in [2, u - 3]:
					_b(x7, 0, v0, x7 + 1, 4, v0 + 3, &"oak")
			_b(6, 12, 13, 10, 12, 16, &"ochre")
			_b(15, 12, 13, 17, 15, 15, &"rpaint")
		"lampstand":
			_b(1, 0, 1, u - 1, 1, v - 1, IRON)
			_b(3, 2, 3, 4, 16, 4, IRON)
			_b(1, 17, 1, u - 1, 18, v - 1, IRON)
			_b(2, 19, 2, 5, 20, 5, &"ember")
			_b(3, 21, 3, 4, 22, 4, &"lamp")
		"basket":
			_b(1, 0, 1, u - 1, 0, v - 1, &"straw")
			_b(0, 1, 0, u, 5, v, &"straw")
			_b(1, 5, 1, u - 1, 6, v - 1, cloth)
			_b(3, 7, 2, u - 3, 7, v - 2, &"linen")
		"stool":
			_b(0, 5, 0, u, 6, v, &"plank")
			for c9: Vector2i in [Vector2i(1, 1), Vector2i(u - 1, 1), Vector2i(1, v - 1), Vector2i(u - 1, v - 1)]:
				_b(c9.x, 0, c9.y, c9.x, 4, c9.y, &"oak")
		"low_table":
			_b(0, 0, 0, u, 0, v, &"rug")
			_b(6, 5, 6, u - 6, 6, v - 6, &"plank")
			for c7: Vector2i in [Vector2i(7, 7), Vector2i(u - 8, 7), Vector2i(7, v - 8), Vector2i(u - 8, v - 8)]:
				_b(c7.x, 1, c7.y, c7.x + 1, 4, c7.y + 1, &"oak")
			_b(10, 7, 10, 13, 7, 13, &"ochre")
			for c8: Vector2i in [Vector2i(9, 0), Vector2i(9, v - 4)]:
				_b(c8.x, 1, c8.y, c8.x + 6, 2, c8.y + 4, cloth)
	f._done()
