extends RefCounted
## Cloud X (docs/cloud/x/property.md): the inside of a house the player may own in the country, whatever people built it. The cottage
## grammar furnishes its own (HomeDwellers `own`, CottageInterior._furnish_own); the other peoples' forms and the town builders'
## houses carry their bed, chest and fire as strokes, so they are found among the pieces the builder told (RoomPieces), and what a
## house does not have is set into it where the floor loses least. `fit` writes into the grown house's `meta`, for VoxelCraft._inside_of:
##   looks  [kind "bed" | "chest" | "hearth", floor "g", x, y, z, way x, way z]: where a body stands to use the piece, and which way it lies
##   room   [x0, y, z0, x1, z1]: the floor one can walk on from the front door, so that a deck round a hut is not taken for the hut
## Runs on the craft worker, on this house's own volume. No dice: the same house has the same room.

const HEAD := 27                 # air a body needs over the floor (HouseRoom.HEAD)
const STEP := 5
const BODY2 := 26                # a body's half width in voxels, squared
const USE := 12                  # as far from a piece as it is still used from
const WAY_IN := Vector2i(15, 34) # to either side of the door's middle, and in from it: nothing is set down there
const TRIES := 40
const KINDS := {"bed": ["bed", "pallet_bed", "bunk_bed", "bedroll", "bed_double", "bed_bunk", "bed_box", "bed_pallet"],
	"chest": ["chest", "strongbox"], "hearth": ["hearth", "interior_hearth"]}
## Along the wall, out from it, height; the fire stands free.
const SIZES := {"bed": Vector3i(23, 9, 12), "chest": Vector3i(13, 8, 9), "hearth": Vector3i(11, 2, 11)}
const WANTED: Array[String] = ["hearth", "bed", "chest"]

## Tests only: "blind" (the builder's pieces are not seen), "bare" (nothing is set into the house).
static var planted := ""

var vol: VoxelVolume
var sz := Vector3i.ZERO
var door := Vector2i.ZERO
var out_d := Vector2i(0, 1)
var fy := -1
var air := PackedByteArray()          # a floor with room for a head over it
var roofed := PackedByteArray()
var level := PackedInt32Array()       # its height
var stand := PackedByteArray()        # a body's middle, reached from the door


## Finds or sets the three pieces. `ledger`: the pieces the builder told, null where it tells none (the cottages, whose looks are in
## `meta` already).
static func fit(v: VoxelVolume, meta: Dictionary, pal: VoxelPalette, ledger: RoomPieces) -> void:
	var o: RefCounted = new()
	o.call(&"_fit", v, meta, pal, ledger)


func _fit(v: VoxelVolume, meta: Dictionary, pal: VoxelPalette, ledger: RoomPieces) -> void:
	vol = v
	sz = v.get_size()
	var looks: Array = meta.get("looks", [])
	meta["looks"] = looks
	if not _read(meta, RoomAudit.solid_of(pal)):
		return
	stand = _reach()
	var lacks: Array[String] = []
	for what: String in WANTED:
		if looks.any(func(l: Array) -> bool: return String(l[0]) in KINDS[what]):
			continue
		var row := _told(what, ledger)
		if row.is_empty():
			lacks.append(what)
		else:
			looks.append(row)
	for what2: String in lacks:
		var r := _place(what2, looks)
		if r.size.x > 0:
			_draw(what2, r, pal)
			looks.append(_look(what2, r))
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-1, -1)
	for i in stand.size():
		if stand[i] == 1:
			var p := Vector2i(i % sz.x, i / sz.x)
			lo = lo.min(p)
			hi = hi.max(p)
	if hi.x >= 0:
		meta["room"] = [lo.x - 4, fy, lo.y - 4, hi.x + 5, hi.y + 5]


## The floor inside the front door. False where there is none.
func _read(meta: Dictionary, solid: PackedByteArray) -> bool:
	var at := Vector3i.ZERO
	if meta.has("front_door"):
		var fd: Array = meta["front_door"]
		at = Vector3i(int(fd[0]), int(fd[1]), int(fd[2]))
	elif meta.has("door"):
		at = Vector3i(int(meta["door"][0]), int(meta["door"][1]), int(meta["door"][2]))
		if meta.has("door_n"):
			out_d = Vector2i(int(meta["door_n"][0]), int(meta["door_n"][2]))
	else:
		return false
	door = Vector2i(at.x, at.z)
	var data := vol.get_data()
	var lay := sz.x * sz.z
	for k in range(6, 26, 2):
		var p := door - out_d * k
		if not _in(p):
			break
		for y in range(at.y + 5, maxi(at.y - 7, 1), -1):
			var i := p.x + sz.x * p.y
			if solid[data[i + lay * (y - 1)]] == 1 and solid[data[i + lay * y]] == 0:
				fy = y
				break
		if fy >= 0:
			break
	if fy < 0:
		return false
	air.resize(lay)
	roofed.resize(lay)
	level.resize(lay)
	for i2 in lay:
		var f := -1
		for y2 in range(mini(fy + STEP, sz.y - 1), maxi(fy - STEP - 1, 0), -1):
			if solid[data[i2 + lay * (y2 - 1)]] == 1 and solid[data[i2 + lay * y2]] == 0:
				f = y2
				break
		if f < 0:
			continue
		var free := true
		for h in range(1, HEAD):
			if f + h < sz.y and solid[data[i2 + lay * (f + h)]] == 1:
				free = false
				break
		if not free:
			continue
		air[i2] = 1
		level[i2] = f
		for y3 in range(f + HEAD, sz.y):
			if solid[data[i2 + lay * y3]] == 1:
				roofed[i2] = 1
				break
	return true


func _in(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < sz.x and p.y < sz.z


## How far in from the door's plane, and how far beside its middle.
func _deep(p: Vector2i) -> Vector2i:
	var r := door - p
	return Vector2i(absi(r.x * out_d.y - r.y * out_d.x), r.x * out_d.x + r.y * out_d.y)


## Every place a body's middle comes to from the door, never out by it again.
func _reach() -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(sz.x * sz.z)
	var body: Array[Vector2i] = []
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= BODY2:
				body.append(Vector2i(dx, dz))
	var ok := PackedByteArray()           # 0 not asked, 1 room, 2 none
	ok.resize(sz.x * sz.z)
	var fits := func(p: Vector2i) -> bool:
		var i := p.x + sz.x * p.y
		if ok[i] == 0:
			ok[i] = 1
			for o: Vector2i in body:
				if not _in(p + o) or air[p.x + o.x + sz.x * (p.y + o.y)] == 0:
					ok[i] = 2
					break
		return ok[i] == 1
	var q: Array[Vector2i] = []
	for k in range(4, 30):
		var p := door - out_d * k
		if _in(p) and fits.call(p):
			q.append(p)
			seen[p.x + sz.x * p.y] = 1
			break
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if _in(n) and seen[n.x + sz.x * n.y] == 0 and _deep(n).y >= 4 and fits.call(n) and absi(level[n.x + sz.x * n.y] - level[c.x + sz.x * c.y]) <= STEP:
				seen[n.x + sz.x * n.y] = 1
				q.append(n)
	return seen


## The builder's own piece, where one can come to it.
func _told(what: String, ledger: RoomPieces) -> Array:
	var best: Array = []
	if ledger == null or planted == "blind":
		return best
	for p: Dictionary in ledger.list:
		if int(p["n"]) <= 0 or String(p["kind"]) not in KINDS[what]:
			continue
		var lo: Vector3i = p["lo"]
		var hi: Vector3i = p["hi"]
		if lo.y < fy - 6 or lo.y > fy + STEP:
			continue
		var row := _look(what, Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1))
		if not row.is_empty():
			return row
	return best


## [kind, floor, x, y, z, way x, way z] of the reached place nearest the piece on `r`; [] when none is near enough.
func _look(what: String, r: Rect2i) -> Array:
	var best := Vector2i(-1, -1)
	var least := INF
	var mid := r.get_center()
	for z in range(maxi(r.position.y - USE, 0), mini(r.end.y + USE, sz.z)):
		for x in range(maxi(r.position.x - USE, 0), mini(r.end.x + USE, sz.x)):
			if stand[x + sz.x * z] == 0:
				continue
			var gx := maxi(maxi(r.position.x - x, x - r.end.x + 1), 0)
			var gz := maxi(maxi(r.position.y - z, z - r.end.y + 1), 0)
			var gap := sqrt(float(gx * gx + gz * gz))
			if gap > USE:
				continue
			var m := gap + 0.1 * Vector2(x - mid.x, z - mid.y).length()
			if m < least:
				least = m
				best = Vector2i(x, z)
	if best.x < 0:
		return []
	return [what, "g", best.x, level[best.x + sz.x * best.y], best.y, mid.x - best.x, mid.y - best.y]


static func _sums(g: PackedByteArray, w: int, d: int, want: int) -> PackedInt32Array:
	var pre := PackedInt32Array()
	pre.resize((w + 1) * (d + 1))
	for z in d:
		var row := 0
		for x in w:
			row += 1 if g[x + w * z] == want else 0
			pre[(z + 1) * (w + 1) + x + 1] = pre[z * (w + 1) + x + 1] + row
	return pre


func _count(pre: PackedInt32Array, r: Rect2i) -> int:
	var c := r.intersection(Rect2i(0, 0, sz.x, sz.z))
	var w := sz.x + 1
	return pre[c.end.y * w + c.end.x] - pre[c.position.y * w + c.end.x] - pre[c.end.y * w + c.position.x] + pre[c.position.y * w + c.position.x]


## Where `what` goes: on roofed floor against a wall (the fire free of one), off the way in, where the way to nothing is cut and the
## least floor is lost. An empty rectangle where the house has no such place.
func _place(what: String, looks: Array) -> Rect2i:
	if planted == "bare":
		return Rect2i()
	var no_floor := _sums(roofed, sz.x, sz.z, 0)
	var no_air := _sums(air, sz.x, sz.z, 0)
	var used := _sums(stand, sz.x, sz.z, 1)
	var size: Vector3i = SIZES[what]
	var found: Array = []
	for turn in 2:
		var w := size.x if turn == 0 else size.z
		var d := size.z if turn == 0 else size.x
		for z in range(1, sz.z - d, 2):
			for x in range(1, sz.x - w, 2):
				var r := Rect2i(x, z, w, d)
				if _count(no_floor, r) > 0 or _count(used, r.grow(USE)) == 0:
					continue
				var way := false
				for c: Vector2i in [r.position, Vector2i(r.end.x - 1, z), Vector2i(x, r.end.y - 1), r.end - Vector2i.ONE, r.get_center()]:
					var dp := _deep(c)
					way = way or dp.x < WAY_IN.x and dp.y < WAY_IN.y or dp.y < 6
				if way:
					continue
				var backs: Array[Rect2i] = [Rect2i(x, z - 2, w, 2), Rect2i(x, r.end.y, w, 2)] if turn == 0 else [Rect2i(x - 2, z, 2, d), Rect2i(r.end.x, z, 2, d)]
				if what == "hearth":
					if _count(no_air, r.grow(3)) > 0:
						continue
				elif not backs.any(func(b: Rect2i) -> bool: return _count(no_air, b) * 10 >= b.get_area() * 6):
					continue
				found.append([_count(used, r.grow(5)), x + z * sz.x, r])
	found.sort()
	var before := stand
	var had := before.count(1)
	for k in mini(found.size(), TRIES):
		var at := k if k < TRIES / 2 else maxi(k, k * found.size() / TRIES)      # the best ones, then some of all
		var r2: Rect2i = found[at][2]
		if level[r2.position.x + sz.x * r2.position.y] != level[r2.end.x - 1 + sz.x * (r2.end.y - 1)]:
			continue
		var was := air.duplicate()
		for z2 in range(r2.position.y, r2.end.y):
			for x2 in range(r2.position.x, r2.end.x):
				air[x2 + sz.x * z2] = 0
		stand = _reach()
		if stand.count(1) * 2 >= had and looks.all(func(l: Array) -> bool: return String(l[1]) != "g" or stand[int(l[2]) + sz.x * int(l[4])] == 1) and not _look(what, r2).is_empty():
			return r2
		air = was
		stand = before
	return Rect2i()


func _draw(what: String, r: Rect2i, pal: VoxelPalette) -> void:
	var y := level[r.position.x + sz.x * r.position.y]
	var g := func(names: Array) -> StringName:
		for n: StringName in names:
			if pal.groups.has(n):
				return n
		return pal.groups.keys()[0]
	var wood: StringName = g.call([&"plank", &"dplank", &"oak", &"doak", &"wood"])
	var dark: StringName = g.call([&"oak", &"doak", &"dplank", &"plank", &"wood"])
	var box := func(b: Rect2i, y0: int, y1: int, what_of: StringName) -> void:
		for yy in range(y0, y1 + 1):
			for zz in range(b.position.y, b.end.y):
				for xx in range(b.position.x, b.end.x):
					vol.set_voxel(xx, yy, zz, pal.pick(what_of, xx, yy, zz))
	match what:
		"bed":
			box.call(r, y, y + 4, wood)
			box.call(r.grow(-1), y + 5, y + 6, g.call([&"rug", &"tunic", &"cloth", &"linen", &"canvas"]))
			var head := r.grow(-1)
			if head.size.x > head.size.y:
				head.size.x = 5
			else:
				head.size.y = 5
			box.call(head, y + 7, y + 8, g.call([&"linen", &"canvas", &"cloth", &"rug"]))
		"chest":
			box.call(r, y, y + 7, dark)
			var band := g.call([&"iron", &"steel", &"found"]) as StringName
			for x: int in [r.position.x, r.end.x - 1]:
				for z in range(r.position.y, r.end.y):
					vol.set_voxel(x, y + 4, z, pal.pick(band, x, y + 4, z))
			for z2: int in [r.position.y, r.end.y - 1]:
				for x2 in range(r.position.x, r.end.x):
					vol.set_voxel(x2, y + 4, z2, pal.pick(band, x2, y + 4, z2))
		"hearth":
			var stone: StringName = g.call([&"cobble", &"found", &"drystone", &"slab", &"stone"])
			var fire: StringName = g.call([&"ember", &"lamp", &"fire"])
			var c := r.get_center()
			for z3 in range(r.position.y, r.end.y):
				for x3 in range(r.position.x, r.end.x):
					var m := (x3 - c.x) * (x3 - c.x) + (z3 - c.y) * (z3 - c.y)
					if m <= 27:
						vol.set_voxel(x3, y, z3, pal.pick(stone if m > 12 else fire, x3, y, z3))
						if m > 16:
							vol.set_voxel(x3, y + 1, z3, pal.pick(stone, x3, y + 1, z3))
