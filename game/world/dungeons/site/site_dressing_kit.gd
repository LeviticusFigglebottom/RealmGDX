class_name SiteDressingKit
extends RefCounted
## The pieces SiteDressing sets in a site dungeon's rooms (which style gets which is there). `b` is the builder's working
## object (SiteDungeonBuilder._B), `rm` a room record. A piece that finds no free floor or wall is left out.

const HANG := DungeonSpace.FIGHT_H + 1   # nothing hangs lower than the lens rests

const GOLD := &"gold"                # theme-lint: ok (VoxelPalette group id)
const IRON := &"iron"                # theme-lint: ok (VoxelPalette group id)
const BRASS := &"brass"              # theme-lint: ok (VoxelPalette group id)

const SKULL := ["#####", "#.#.#", "#####", ".###.", ".#.#."]
const SPIRAL := ["..#####..", ".#.....#.", "#..###..#", "#.#...#.#", "#.#.#.#.#", "#.#.###.#", "#.#....#.", "#..####..", ".#......."]
const EYE := ["...#####...", ".##.....##.", "#...###...#", "#...###...#", ".##.....##.", "...#####..."]
const SUNBURST := ["....#....", ".#..#..#.", "..#.#.#..", "....#....", "####.####", "....#....", "..#.#.#..", ".#..#..#.", "....#...."]
const FIGURE := [".##.", ".##.", "####", "####", "####", ".##.", "#..#", "#..#"]
const FRET := ["########", "#......#", "#.####.#", "#.#..#.#", "#.##.#.#", "#....#.."]


# ------------------------------------------------------------------------------------------ helpers

## The voxel `u` along, `v` out from the wall, of a wall piece {r, out}.
static func at(W: Dictionary, u: int, v: int) -> Vector2i:
	var r: Rect2i = W.r
	var o: Vector2i = W.out
	if o.x != 0:
		return Vector2i(r.end.x - 1 - v if o.x > 0 else r.position.x + v, r.position.y + u)
	return Vector2i(r.position.x + u, r.end.y - 1 - v if o.y > 0 else r.position.y + v)


static func wput(b: RefCounted, W: Dictionary, u: int, y: int, v: int, g: StringName, shade := -1) -> void:
	var p := at(W, u, v)
	b.put(p.x, y, p.y, g, shade)


static func wbox(b: RefCounted, W: Dictionary, u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName, shade := -1) -> void:
	for y in range(y0, y1):
		for v in range(v0, v1):
			for u in range(u0, u1):
				wput(b, W, u, y, v, g, shade)


## The first solid voxel over (x, z) from the floor up, or -1 under open sky.
static func ceiling(b: RefCounted, x: int, z: int, fy: int) -> int:
	var y := fy + 6
	while y < int(b.size.y) - 1:
		if b.solid(x, y, z):
			return y
		y += 1
	return -1


## A stretch of a room's flat wall: {ax, w (the wall voxel's coordinate), n (into the room), a0, a1}, or {} (a round or
## blob room has none).
static func wall(b: RefCounted, rm: Dictionary) -> Dictionary:
	if bool(rm.blobby) or not (String(rm.shape) in ["rect", "hall", "cistern", "chasm"]):
		return {}
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	match int(b.R.i(0, 3)):
		0: return {ax = 0, w = lo.z - 1, n = 1, a0 = lo.x + 4, a1 = hi.x - 4}
		1: return {ax = 0, w = hi.z, n = -1, a0 = lo.x + 4, a1 = hi.x - 4}
		2: return {ax = 2, w = lo.x - 1, n = 1, a0 = lo.z + 4, a1 = hi.z - 4}
	return {ax = 2, w = hi.x, n = -1, a0 = lo.z + 4, a1 = hi.z - 4}


## The cell `a` along wall `w`, `out` voxels into the room (0 the wall itself).
static func face(w: Dictionary, a: int, out: int) -> Vector2i:
	var d := int(w.w) + int(w.n) * out
	return Vector2i(a, d) if int(w.ax) == 0 else Vector2i(d, a)


static func face_put(b: RefCounted, w: Dictionary, a: int, y: int, out: int, g: StringName, shade := -1) -> void:
	var p := face(w, a, out)
	b.put(p.x, y, p.y, g, shade)


## A whole patch of standing wall `len` x `ht` from height y0 with air before it: its first coordinate, or -1. Never over a
## doorway, though it be shut: a hidden door is wall too, and what hangs on it would stand in the way once it opens.
static func wall_patch(b: RefCounted, w: Dictionary, len: int, y0: int, ht: int, rm: Dictionary) -> int:
	if w.is_empty() or int(w.a1) - int(w.a0) < len:
		return -1
	for t in 8:
		var a: int = b.R.i(int(w.a0), int(w.a1) - len)
		var ok := true
		for u in range(0, len, 2):
			var before := face(w, a + u, 1)
			if b._foot_lane(rm, before.x, before.y):
				ok = false
				break
			for y in range(y0, y0 + ht, 3):
				var p := face(w, a + u, 0)
				var q := face(w, a + u, 1)
				if not bool(b.solid(p.x, y, p.y)) or not bool(b.air(q.x, y, q.y)):
					ok = false
					break
			if not ok:
				break
		if ok:
			return a
	return -1


## Something drawn softer than a voxel (ValleySiteDungeonFx): cloths {pos, out, w, h, dye}, chains {a, b}, nets {pos, x, z}.
static func soft(b: RefCounted, kind: String, d: Dictionary) -> void:
	if not (b.anchors as Dictionary).has(kind):
		b.anchors[kind] = []
	(b.anchors[kind] as Array).append(d)


static func anchor(b: RefCounted, kind: String, p: Vector3) -> void:
	if not (b.anchors as Dictionary).has(kind):
		b.anchors[kind] = []
	(b.anchors[kind] as Array).append(p)


static func bowl(b: RefCounted, cx: int, y: int, cz: int, r: int, g: StringName, fire: StringName) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d := dx * dx + dz * dz
			if d <= (r - 1) * (r - 1):
				b.put(cx + dx, y, cz + dz, g)
				b.put(cx + dx, y + 1, cz + dz, fire)
			elif d <= r * r + 1:
				b.put(cx + dx, y + 1, cz + dz, g)
				b.put(cx + dx, y + 2, cz + dz, g)


# ------------------------------------------------------------------------------------------ on walls

## `art` painted or carved on a wall, `k` voxels a pixel, its foot `up` over the floor; worn in places.
static func mural(b: RefCounted, rm: Dictionary, art: Array, k: int, g: StringName, up: int) -> void:
	var w := wall(b, rm)
	var y0 := int(rm.fy) + up
	var a := wall_patch(b, w, String(art[0]).length() * k, y0, art.size() * k, rm)
	if a < 0:
		return
	for r in art.size():
		for c in String(art[r]).length():
			if String(art[r])[c] != "#":
				continue
			for dy in k:
				for du in k:
					if VoxelVolume.hash3(a + c * k + du, y0 + dy, r) > 0.1:
						face_put(b, w, a + c * k + du, y0 + (art.size() - 1 - r) * k + dy, 0, g)


## A faded procession of painted figures along a wall, between two ochre lines.
static func fresco(b: RefCounted, rm: Dictionary) -> void:
	var w := wall(b, rm)
	if w.is_empty():
		return
	var y0 := int(rm.fy) + 34
	for a in range(int(w.a0), int(w.a1)):
		var n := a - int(w.a0)
		for y in range(y0, y0 + 13):
			var p := face(w, a, 0)
			if not bool(b.solid(p.x, y, p.y)) or VoxelVolume.value_noise(a / 5.0, y / 5.0, 21) > 0.78:
				continue
			var g := &"dplaster"
			var sh := 3
			var row := y - y0 - 2
			if y == y0 or y == y0 + 12:
				g = &"rug"
			elif n % 7 < 4 and row >= 0 and row < 8 and String(FIGURE[7 - row])[n % 7] == "#":
				g = &"rug"
				sh = [1, 0, 2][(n / 7) % 3]
			b.put(p.x, y, p.y, g, sh)


## A long cloth on a wall rail, forked at its foot, a device in its middle.
static func banner(b: RefCounted, rm: Dictionary, g: StringName, shade: int) -> void:
	var w := wall(b, rm)
	var y1 := mini(int(rm.fy) + 34, int(rm.top) - int(rm.vault) - 3)
	var y0 := int(rm.fy) + 12
	if y1 - y0 < 14:
		return
	var a := wall_patch(b, w, 13, y0, y1 - y0, rm)
	if a < 0:
		return
	for u in 13:
		face_put(b, w, a + u, y1, 1, &"dtimber")
	# the cloth itself hangs from the rod as cloth (ValleySiteDungeonFx), dyed as the palette says
	var at := face(w, a, 1)
	var out := Vector3(0.0, 0.0, float(w.n)) if int(w.ax) == 0 else Vector3(float(w.n), 0.0, 0.0)
	var mid := Vector3(at.x + 6.5, y1, at.y + 0.5) if int(w.ax) == 0 else Vector3(at.x + 0.5, y1, at.y + 6.5)
	soft(b, "cloths", {pos = mid - out * 0.4, out = out, w = 11.0, h = float(y1 - y0), dye = (b.pal.get("_entries") as Array)[b.gid(g, shade)][0]})


## A key-fret of dull metal let into the wall at breast height.
static func inlay_band(b: RefCounted, rm: Dictionary) -> void:
	if bool(rm.blobby) or not (String(rm.shape) in ["rect", "hall", "chasm"]):
		return
	var y0 := int(rm.fy) + 17
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	for side in 4:
		var w := {ax = 0 if side < 2 else 2, w = int([lo.z - 1, hi.z, lo.x - 1, hi.x][side]), n = 1 if side in [0, 2] else -1}
		for a in range(lo.x if side < 2 else lo.z, hi.x if side < 2 else hi.z):
			var p := face(w, a, 0)
			var q := face(w, a, 1)
			for r in 6:
				if String(FRET[5 - r])[posmod(a, 8)] == "#" and b.solid(p.x, y0 + r, p.y) and b.air(q.x, y0 + r, q.y) and VoxelVolume.value_noise(a / 9.0, r / 9.0, side + 70) < 0.8:
					b.put(p.x, y0 + r, p.y, BRASS, 0 if r in [0, 5] else 1)      # (worn away in stretches, not in specks)


## Half-columns up the walls with a rib over the ceiling between them, where the ceiling is high enough.
static func wall_ribs(b: RefCounted, rm: Dictionary, pitch: int, g: StringName, wide: int) -> void:
	if bool(rm.blobby) or not (String(rm.shape) in ["rect", "hall"]):
		return
	var along_x := int(rm.hx) >= int(rm.hz)
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var fy := int(rm.fy)
	var c0 := lo.z if along_x else lo.x
	var c1 := (hi.z if along_x else hi.x) - 1
	var a := (lo.x if along_x else lo.z) + pitch / 2
	var end := (hi.x if along_x else hi.z) - wide
	while a < end:
		for t in wide:
			for side in 2:
				for d in 2:
					var c := c0 + d if side == 0 else c1 - d
					var p := Vector2i(a + t, c) if along_x else Vector2i(c, a + t)
					if not bool(b._rect_free(rm, Rect2i(p, Vector2i.ONE))):
						continue
					for y in range(fy, int(b.size.y) - 1):
						if b.solid(p.x, y, p.y):
							break
						if d == 0 or y < fy + 4:
							b.put(p.x, y, p.y, g)
			for c in range(c0, c1 + 1):
				var p := Vector2i(a + t, c) if along_x else Vector2i(c, a + t)
				var top := ceiling(b, p.x, p.y, fy)
				if top > fy + hang(rm) + 3:
					b.put(p.x, top - 1, p.y, g)
					b.put(p.x, top - 2, p.y, g)
		a += pitch


## A branching vein across a wall: a wandering line with offshoots, thick at its heart.
static func vein(b: RefCounted, rm: Dictionary, g: StringName) -> void:
	var w := wall(b, rm)
	if w.is_empty():
		return
	var fy := int(rm.fy)
	for j in 3:
		var a := float(b.R.i(int(w.a0), int(w.a1)))
		var y := float(fy + 6 + int(b.R.i(0, 20)))
		var da := 0.8 if b.R.chance(0.5) else -0.8
		var dy: float = float(b.R.f()) * 0.8 - 0.2
		for k in 34:
			a += da
			y += dy + (VoxelVolume.hash3(int(a), k, j) - 0.5) * 1.6
			var th := 2 if k > 6 and k < 24 else 1
			for q in th * th:
				var aa := int(a) + q % th
				var yy := int(y) + q / th
				if aa < int(w.a0) or aa >= int(w.a1) or yy <= fy or yy > fy + 40:
					continue
				var p := face(w, aa, 0)
				if b.solid(p.x, yy, p.y) and VoxelVolume.hash3(aa, yy, 8) < 0.8:
					b.put(p.x, yy, p.y, g)


## Creepers down from the vault along the walls.
static func vines(b: RefCounted, rm: Dictionary, n: int) -> void:
	for i in n:
		var w := wall(b, rm)
		if w.is_empty() or int(w.a1) - int(w.a0) < 14:
			return
		var a: int = b.R.i(int(w.a0), int(w.a1) - 12)
		var y := int(rm.top) - int(rm.vault) - 1
		for u in 12:
			var p := face(w, a + u, 1)
			for k in 6 + int(VoxelVolume.value_noise((a + u) / 2.5, i, 31) * 30.0):
				if y - k > int(rm.fy) + 8 and b.air(p.x, y - k, p.y) and VoxelVolume.hash3(p.x, y - k, p.y) < 0.72:
					b.put(p.x, y - k, p.y, &"hmoss")


## A culvert mouth in the wall, stained below, water running from it.
static func outfall_pipe(b: RefCounted, rm: Dictionary) -> void:
	var w := wall(b, rm)
	var y0 := int(rm.fy) + 10
	var a := wall_patch(b, w, 13, y0, 12, rm)
	if a < 0:
		return
	for dy in range(-6, 7):
		for u in range(-6, 7):
			var d := sqrt(float(dy * dy + u * u))
			if d > 6.3:
				continue
			for k in range(-4, 2):
				var p := face(w, a + 6 + u, k)
				if d > 4.6:
					b.put(p.x, y0 + 6 + dy, p.y, &"rust" if (dy + u) % 5 else IRON)
				elif k == -4:
					b.put(p.x, y0 + 6 + dy, p.y, &"dmortar", 0)
				elif dy <= -4:
					b.put(p.x, y0 + 6 + dy, p.y, &"silt")
				else:
					b.put_id(p.x, y0 + 6 + dy, p.y, 0)
	for u in range(3, 10):
		for y in range(int(rm.fy), y0):
			var p := face(w, a + u, 0)
			if VoxelVolume.hash3(u, y, a) < 0.8 and b.solid(p.x, y, p.y):
				b.put(p.x, y, p.y, &"dmoss" if u % 3 else &"seep")
	var s := face(w, a + 6, 2)
	anchor(b, "spout", Vector3(s.x + 0.5, y0 + 3, s.y + 0.5))


## A tall lancet with leaded panes, the night behind it.
static func window(b: RefCounted, rm: Dictionary) -> void:
	var fy := int(rm.fy)
	var c: Vector2i = rm.c
	for t in 14:
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][int(b.R.i(0, 3))]
		var tan := Vector2i(d.y, d.x)
		var q: Vector2i = c + tan * int(b.R.i(-8, 8))
		var k := 0
		while k < 60 and b.air(q.x + d.x * k, fy + 20, q.y + d.y * k):
			k += 1
		if k >= 60 or k < 12:
			continue
		var wp := q + d * k
		var probe := Rect2i(wp.x - 6, wp.y - 6, 13, 13)
		if not bool(b._rect_free(rm, probe)):
			continue
		var ok := true
		for u in range(-5, 6):
			for y in range(fy + 9, fy + 34, 4):
				for dd in range(1, 5):
					if not bool(b.solid(wp.x + tan.x * u + d.x * dd, y, wp.y + tan.y * u + d.y * dd)):
						ok = false
		if not ok:
			continue
		for u in range(-4, 5):
			var arch := fy + 32 - absi(u) * 2
			for y in range(fy + 9, arch + 1):
				var frame := absi(u) == 4 or y == fy + 9 or y >= arch - 1
				for dd in range(-2, 3):
					var x := wp.x + tan.x * u + d.x * dd
					var z := wp.y + tan.y * u + d.y * dd
					if frame:
						if b.solid(x, y, z):
							b.put(x, y, z, &"cstone")
					elif dd < 2:
						b.put_id(x, y, z, 0)
					elif u == 0 or (y - fy) % 7 == 0:
						b.put(x, y, z, IRON)
					else:
						b.put(x, y, z, &"moonpane")
		(rm.props as Array).append(probe)
		anchor(b, "moon", Vector3(wp.x - d.x * 6, fy + 22, wp.y - d.y * 6))
		return


## Four gouges raked down the rock.
static func claw_marks(b: RefCounted, rm: Dictionary) -> void:
	var fy := int(rm.fy)
	var c: Vector2i = rm.c
	for t in 3:
		var ang := float(b.R.f()) * TAU
		for k in 4:
			for y in range(fy + 10, fy + 30):
				var a := ang + k * 0.055 + (y - fy) * 0.004
				var s := 8.0
				while s < 90.0 and b.air(int(c.x + cos(a) * s), y, int(c.y + sin(a) * s)):
					s += 1.0
				if s < 90.0:
					b.put(int(c.x + cos(a) * s), y, int(c.y + sin(a) * s), &"dmortar", 0)


# ------------------------------------------------------------------------------------------ overhead

## A ring hung on chains over the middle of the room, lit.
static func chandelier(b: RefCounted, rm: Dictionary, g: StringName) -> void:
	var c: Vector2i = rm.c
	var fy := int(rm.fy)
	var top := ceiling(b, c.x, c.y, fy)
	if top < fy + hang(rm) + 9:
		return
	var y := maxi(fy + hang(rm) + 1, top - 14)
	for k in 40:
		var ang := TAU * k / 40.0
		var x := c.x + int(round(cos(ang) * 6.0))
		var z := c.y + int(round(sin(ang) * 6.0))
		if not bool(b.air(x, y, z)):
			continue
		b.put(x, y, z, g)
		if k % 8 == 0:
			b.put(x, y + 1, z, &"wax", 1)
			b.put(x, y + 2, z, &"lamp")
			anchor(b, "candles", Vector3(x + 0.5, y + 3, z + 0.5))
	for d: Vector2i in [Vector2i(6, 0), Vector2i(-6, 0), Vector2i(0, 6), Vector2i(0, -6)]:
		soft(b, "chains", {a = Vector3(c.x + d.x + 0.5, y + 1, c.y + d.y + 0.5), b = Vector3(c.x + 0.5, minf(y + 8, top), c.y + 0.5)})
	if top > y + 8:
		soft(b, "chains", {a = Vector3(c.x + 0.5, y + 8, c.y + 0.5), b = Vector3(c.x + 0.5, top, c.y + 0.5)})


## A faceted lamp on a chain.
static func hung_lamp(b: RefCounted, rm: Dictionary, g: StringName) -> void:
	var c: Vector2i = rm.c
	var fy := int(rm.fy)
	var top := ceiling(b, c.x + 3, c.y + 3, fy)
	if top < fy + hang(rm) + 5:
		return
	var y := maxi(fy + hang(rm), top - 9)
	soft(b, "chains", {a = Vector3(c.x + 3.5, y + 4, c.y + 3.5), b = Vector3(c.x + 3.5, top, c.y + 3.5)})
	for dy in 5:
		var r: int = [0, 1, 2, 1, 0][dy]
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r:
					b.put(c.x + 3 + dx, y + dy, c.y + 3 + dz, g if absi(dx) + absi(dz) < 2 else BRASS)
	anchor(b, "lamps", Vector3(c.x + 3.5, y - 1, c.y + 3.5))


## The roof fallen in: a ragged shaft to the sky, moss on the floor under it.
static func sky_shaft(b: RefCounted, rm: Dictionary, r: int) -> void:
	var fy := int(rm.fy)
	for t in 10:
		var x: int = b.R.i(int(rm.lo.x) + r + 3, maxi(int(rm.lo.x) + r + 3, int(rm.hi.x) - r - 3))
		var z: int = b.R.i(int(rm.lo.z) + r + 3, maxi(int(rm.lo.z) + r + 3, int(rm.hi.z) - r - 3))
		if not bool(b.air(x, fy + 4, z)) or not bool(b.solid(x, fy - 1, z)):
			continue
		var top := ceiling(b, x, z, fy)
		if top < 0:
			return
		var sky := int(b.size.y)
		if int(b._sky_over(rm, Rect2i(x - r, z - r, r * 2 + 1, r * 2 + 1))) < sky - 1:
			return                                            # another room lies above this one: there is no sky to fall in
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d := sqrt(float(dx * dx + dz * dz)) + VoxelVolume.value_noise((x + dx) / 3.0, (z + dz) / 3.0, 9) * 3.0
				if d > r + 1.0:
					continue
				for y in range(top - 2, int(b.size.y)):
					b.put_id(x + dx, y, z + dz, 0)
				if d > r - 1.5 and VoxelVolume.hash3(x + dx, z + dz, 4) < 0.35:
					for k in int(b.R.i(3, 9)):
						if top - 3 - k > fy + hang(rm):
							b.put(x + dx, top - 3 - k, z + dz, &"hmoss")
		for k in r * r:
			var gx: int = x + int(b.R.i(-r, r))
			var gz: int = z + int(b.R.i(-r, r))
			if b.solid(gx, fy - 1, gz) and b.air(gx, fy, gz):
				b.put(gx, fy - 1, gz, &"dmoss")
		anchor(b, "sky", Vector3(x, fy + 14, z))
		anchor(b, "shaft", Vector3(x + 0.5, fy, z + 0.5))
		return


## Weed hung from the roof with a cold light at each tip.
static func glow_strands(b: RefCounted, rm: Dictionary, n: int) -> void:
	var fy := int(rm.fy)
	for i in n:
		var x: int = b.R.i(int(rm.lo.x) + 4, int(rm.hi.x) - 4)
		var z: int = b.R.i(int(rm.lo.z) + 4, int(rm.hi.z) - 4)
		if not bool(b.air(x, fy + hang(rm), z)):
			continue
		var top := ceiling(b, x, z, fy)
		if top < fy + hang(rm) + 4:
			continue
		var ln := mini(top - fy - hang(rm), 5 + int(b.R.i(0, 12)))
		for k in range(1, ln):
			b.put(x, top - k, z, &"hmoss")
		b.put(x, top - ln, z, &"fungus", 2)
		if i % 4 == 0:
			anchor(b, "fungus", Vector3(x + 0.5, top - ln, z + 0.5))


# ------------------------------------------------------------------------------------------ on the floor

## A rough upright slab, wider at the foot, a spiral cut in its face.
static func standing_stone(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 9, 5, 30)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	var h := 20 + int(b.R.i(0, 10))
	for y in h:
		var cut := int(float(y) / h * 2.4) + (1 if y > h - 3 else 0)
		for v in 4:
			for u in range(cut, 9 - cut):
				wput(b, W, u, fy + y, v, &"cstone")
	for r in 9:
		for c in 7:
			if String(SPIRAL[r])[c + 1] == "#":
				wput(b, W, c + 1, fy + h - 6 - r, 3, &"cstone", 4)


## A longship drawn into the mound: strakes, a high stem and stern, shields along the rail, its lord amidships.
static func ship(b: RefCounted, rm: Dictionary) -> void:
	for L: int in [44, 34, 26]:
		var W: Dictionary = b.wall_piece(rm, L, 13, 26, 24)
		if W.is_empty():
			continue
		var fy := int(rm.fy)
		for u in L:
			var t := absf((float(u) + 0.5) / L * 2.0 - 1.0)
			var half := int(round(5.0 * sqrt(maxf(0.0, 1.0 - t * t * t))))
			var keel := int(round(9.0 * pow(t, 5.0)))
			for y in range(keel, 8 + int(round(12.0 * pow(t, 4.0)))):
				var hw := int(round(half * sqrt(clampf((y - keel) / 5.0, 0.25, 1.0))))
				for s: int in [-1, 1]:
					wput(b, W, u, fy + y, 6 + s * hw, &"dplank", 1 + (y / 2) % 3 if u % 9 else 0)
				if y == keel:
					for v in range(6 - hw, 7 + hw):
						wput(b, W, u, fy + y, v, &"dtimber")
			if t < 0.7 and u % 5 == 2 and half >= 5:
				for dy in 4:
					for du in 4:
						if (du in [1, 2] or dy in [1, 2]) and u + du < L:
							wput(b, W, u + du, fy + 4 + dy, 6 + half + 1, &"rug", (u / 5) % 4)
		var m := L / 2
		wbox(b, W, m - 5, fy + 3, 4, m + 6, fy + 4, 9, &"rug", 1)
		wbox(b, W, m - 4, fy + 4, 6, m + 3, fy + 5, 7, &"bone")
		wbox(b, W, m + 3, fy + 4, 5, m + 5, fy + 6, 7, &"bone", 2)
		wbox(b, W, m - 3, fy + 4, 8, m + 5, fy + 5, 9, IRON)
		for i in 7:
			wput(b, W, m - 9 + int(b.R.i(0, 4)), fy + 3, 4 + int(b.R.i(0, 4)), GOLD)
		var c := at(W, m, 6)
		anchor(b, "wisps", Vector3(c.x + 0.5, fy + 18, c.y + 0.5))
		return


## A footed bowl with a pale corpse-light in it.
static func wisp_bowl(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 8, 8, 18, true)
	if p.x < 0:
		return
	b.box(Vector3i(p.x + 3, p.y, p.z + 3), Vector3i(p.x + 5, p.y + 7, p.z + 5), &"cstone")
	bowl(b, p.x + 4, p.y + 7, p.z + 4, 3, &"cstone", &"coldlamp")
	anchor(b, "wisps", Vector3(p.x + 4.5, p.y + 11, p.z + 4.5))


## A great fire bowl on a stepped plinth.
static func flame_bowl(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 11, 11, 24, true)
	if p.x < 0:
		return
	b.box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + 10, p.y + 2, p.z + 10), b.trim_g)
	b.box(Vector3i(p.x + 3, p.y + 2, p.z + 3), Vector3i(p.x + 8, p.y + 9, p.z + 8), b.trim_g)
	bowl(b, p.x + 5, p.y + 9, p.z + 5, 5, BRASS, &"ember")
	anchor(b, "bowls", Vector3(p.x + 5.5, p.y + 11, p.z + 5.5))


## A pier faced with skulls, their sockets dark.
static func skull_pillar(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 11, 11, 32, true, 24)
	if p.x < 0:
		return
	var top := ceiling(b, p.x + 5, p.z + 5, p.y)
	if top < 0:
		return
	var cap := mini(top, p.y + 43)
	b.box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + 10, top, p.z + 10), &"dcobble")
	b.box(p, Vector3i(p.x + 11, p.y + 3, p.z + 11), &"cstone")
	b.box(Vector3i(p.x, cap - 3, p.z), Vector3i(p.x + 11, cap, p.z + 11), &"cstone")
	var row := 0
	for y in range(p.y + 4, cap - 8, 6):
		for r in 5:
			for c in 11:
				var k := posmod(c + (row % 2) * 3, 6)
				if k == 5 or String(SKULL[r])[k] != "#":
					continue
				for q: Vector2i in [Vector2i(c, 0), Vector2i(c, 10), Vector2i(0, c), Vector2i(10, c)]:
					b.put(p.x + q.x, y + 4 - r, p.z + q.y, &"bone")
		row += 1


## A shrouded body on a low bier, candles at its head.
static func shrouded(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 26, 10, 14)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	wbox(b, W, 1, fy, 1, 25, fy + 5, 9, &"cstone")
	wbox(b, W, 3, fy + 5, 3, 23, fy + 7, 7, &"linen")
	wbox(b, W, 4, fy + 7, 4, 18, fy + 8, 6, &"linen", 0)
	wbox(b, W, 19, fy + 7, 3, 22, fy + 9, 6, &"linen", 0)
	for v: int in [1, 8]:
		wput(b, W, 24, fy + 5, v, &"wax", 1)
		wput(b, W, 24, fy + 6, v, &"lamp")
		var q := at(W, 24, v)
		anchor(b, "candles", Vector3(q.x + 0.5, fy + 7.5, q.y + 0.5))


## A stalactite and a stalagmite grown into one, waisted.
static func flowstone_column(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 10, 10, 20, false, 14)
	if p.x < 0:
		return
	var top := ceiling(b, p.x + 5, p.z + 5, p.y)
	if top < 0:
		return
	var ids := PackedInt32Array([b.gid(b.rock_g, 1), b.gid(b.rock_g, 2), b.gid(b.rock_g, 3), b.gid(b.rock_g, 2)])
	var mid := (p.y + top) * 0.5
	b.vol.fill_taper(Vector3(p.x + 5, p.y - 1, p.z + 5), Vector3(p.x + 5, mid + 1, p.z + 5), 4.4, 1.6, ids, p.x, true)
	b.vol.fill_taper(Vector3(p.x + 5, top + 1, p.z + 5), Vector3(p.x + 5, mid - 1, p.z + 5), 4.6, 1.6, ids, p.z, true)


## A spray of leaning crystals, lit from within.
static func crystals(b: RefCounted, rm: Dictionary, n: int) -> void:
	for i in n:
		var p: Vector3i = b.spot(rm, 11, 11, 20, true, 14)
		if p.x < 0:
			continue
		var c := Vector3(p.x + 5.5, p.y - 1, p.z + 5.5)
		var dark: int = b.gid(&"scrystal", 0)
		var ids := PackedInt32Array([dark, dark, b.gid(&"scrystal", 1), dark])
		for k in 6:
			var ang := TAU * k / 6.0 + float(b.R.f())
			var lean := 2.0 + 2.5 * float(b.R.f())
			b.vol.fill_taper(c, c + Vector3(cos(ang) * lean, 7.0 + 9.0 * float(b.R.f()), sin(ang) * lean), 1.7, 0.7, ids, p.x + k, true)
		anchor(b, "crystal", c + Vector3(0, 13, 0))


## The lowest anything may hang in this room: over the lens at rest, or over a lord's raised blow.
static func hang_of(rm: Dictionary) -> int:
	return maxi(HANG, int(rm.get("clear_h", 0)) + 1)


## A geode's inside: druses over `share` of the walls and the roof. Each begins as a pale rind and shines only in its middle,
## where its points stand out of the rock, all over a man's head or at the wall's own foot.
static func crystal_lining(b: RefCounted, rm: Dictionary, share: float) -> void:
	var fy := int(rm.fy)
	var hang := fy + hang_of(rm)
	var tall := maxi(int(rm.hi.y) - fy, 30)
	var n := int(share * (14.0 + float(int(rm.hx) + int(rm.hz)) / 9.0))
	for i in n:
		var ang := TAU * float(b.R.f())
		var at := Vector3i(-1, -1, -1)
		if b.R.chance(0.3):                                 # in the roof
			var k := sqrt(float(b.R.f())) * 0.85
			var x := int(rm.c.x) + int(cos(ang) * float(rm.hx) * k)
			var z := int(rm.c.y) + int(sin(ang) * float(rm.hz) * k)
			var top := ceiling(b, x, z, fy)
			if top > hang + 3:
				at = Vector3i(x, top, z)
		else:
			at = wall_at(b, rm, ang, fy + 6 + int(float(tall - 12) * float(b.R.f())))
		if at.x >= 0:
			druse(b, rm, at, 6.0 + 7.0 * float(b.R.f()) * (0.5 + share * 0.5), hang)
	for i in (4 if share > 0.8 else 2):
		var a := TAU * (float(i) + float(b.R.f())) / 4.0
		anchor(b, "crystal", Vector3(float(rm.c.x) + cos(a) * float(rm.hx) * 0.6, hang + 6, float(rm.c.y) + sin(a) * float(rm.hz) * 0.6))


## One druse on the rock about `at`, `r` voxels wide.
static func druse(b: RefCounted, rm: Dictionary, at: Vector3i, r: float, hang: int) -> void:
	var lit: int = b.gid(&"scrystal", 0)
	var hot: int = b.gid(&"scrystal", 1)
	var pale: int = b.gid(&"sice", 0)
	var rind: int = b.gid(&"sice", 2)
	var k := int(r) + 1
	for dy in range(-k, k + 1):
		for dz in range(-k, k + 1):
			for dx in range(-k, k + 1):
				var d := sqrt(float(dx * dx + dy * dy + dz * dz)) / r
				if d > 1.0:
					continue
				var x := at.x + dx
				var y := at.y + dy
				var z := at.z + dz
				if y <= int(rm.fy) or not bool(b.solid(x, y, z)) or not (bool(b.air(x + 1, y, z)) or bool(b.air(x - 1, y, z)) or bool(b.air(x, y, z + 1)) or bool(b.air(x, y, z - 1)) or bool(b.air(x, y - 1, z))):
					continue
				var e := d + (VoxelVolume.value_noise((x + y) / 4.0, (z - y) / 4.0, at.x) - 0.5) * 0.7
				if e < 0.85:
					b.vol.set_voxel(x, y, z, lit if e < 0.3 else (pale if e < 0.6 else rind))
	var ids := PackedInt32Array([pale, lit, pale, lit, hot])
	var into := Vector3(float(int(rm.c.x) - at.x), 0.0, float(int(rm.c.y) - at.z)).normalized()
	for i in 4 + int(r * 0.6):
		var from := Vector3(at) + Vector3(0.5, 0.5, 0.5) + Vector3(-into.z, 0.0, into.x) * (float(b.R.f()) - 0.5) * r + Vector3(0.0, (float(b.R.f()) - 0.5) * r, 0.0)
		var dir := (into * (0.6 + float(b.R.f())) + Vector3(float(b.R.f()) - 0.5, float(b.R.f()) * 1.4 - 0.9, float(b.R.f()) - 0.5)).normalized()
		var ln := (0.35 + 0.65 * float(b.R.f())) * minf(r, 9.0)
		var tip := from + dir * ln
		if from.y < float(hang) + 2.0:                       # none where a man walks under them; a hand's breadth at his feet
			if from.y > float(rm.fy) + 9.0:
				continue
			tip = from + dir * minf(ln, 3.0)
		else:
			tip.y = maxf(tip.y, float(hang) + 1.0)
		b.vol.fill_taper(from - dir * 2.0, tip, 1.2 + 0.09 * r, 0.5, ids, i * 5 + at.z, true)


## The wall as one meets it from the middle of the room at height `y` toward `ang`: its first voxel, or (-1, ...) where a way
## leads out or a door's lane runs.
static func wall_at(b: RefCounted, rm: Dictionary, ang: float, y: int) -> Vector3i:
	var d := Vector2(cos(ang), sin(ang))
	var far := Vector2(float(rm.hx) + 10.0, float(rm.hz) + 10.0).length()
	var k := 8.0
	while k < far:
		var x := int(rm.c.x) + int(d.x * k)
		var z := int(rm.c.y) + int(d.y * k)
		if x < 2 or z < 2 or x > int(b.size.x) - 3 or z > int(b.size.z) - 3:
			break
		if b.solid(x, y, z):
			if b._foot_lane(rm, x - int(d.x * 3.0), z - int(d.y * 3.0)):
				return Vector3i(-1, -1, -1)
			for cb: Dictionary in b.corr_boxes:                # nor beside a way in: nothing grows into it
				if x >= (cb.lo as Vector3i).x - 7 and x < (cb.hi as Vector3i).x + 7 and z >= (cb.lo as Vector3i).z - 7 and z < (cb.hi as Vector3i).z + 7:
					return Vector3i(-1, -1, -1)
			return Vector3i(x, y, z)
		k += 1.0
	return Vector3i(-1, -1, -1)


## Roots of the blight: each comes up out of the floor at the wall, climbs it and goes over the roof toward the next, with
## swellings on it that glow. They lie on rock, never across the floor or lower than a head.
static func sick_roots(b: RefCounted, rm: Dictionary, n: int) -> void:
	var ids: PackedInt32Array = b.ids(&"dtimber")
	var fy := int(rm.fy)
	var hang := fy + hang_of(rm)
	for i in n:
		var ang := TAU * (float(i) + float(b.R.f()) * 0.8) / float(n)
		var turn := (0.5 + float(b.R.f())) * (1.0 if b.R.chance(0.5) else -1.0)
		var foot := wall_at(b, rm, ang, fy + 2)
		if foot.x < 0:
			continue
		var pts: Array[Vector3] = [Vector3(foot) + Vector3(0.5, -3.0, 0.5)]
		var held := true
		for q: Array in [[0.03, 9], [0.07, 18], [0.11, 27], [0.15, 36], [0.2, 45]]:   # close enough that it never leaves the wall for the room
			var a := ang + turn * float(q[0])
			var p := wall_at(b, rm, a, fy + int(q[1]))
			held = held and p.x >= 0
			if held:
				pts.append(Vector3(p) + Vector3(0.5 + 1.5 * cos(a), 0.5, 0.5 + 1.5 * sin(a)))
		if not held:
			continue
		for q: Array in [[0.22, 54], [0.24, 63], [0.26, 76]]:                    # a high room: on up the wall to its roof
			var a := ang + turn * float(q[0])
			var p := wall_at(b, rm, a, fy + int(q[1])) if fy + int(q[1]) < hang + 8 else Vector3i(-1, -1, -1)
			if p.x >= 0:
				pts.append(Vector3(p) + Vector3(0.5 + 1.5 * cos(a), 0.5, 0.5 + 1.5 * sin(a)))
		if pts[-1].y < hang + 5.0:                            # straight up till it is over the lord's head: a slant would hang into his room
			pts.append(Vector3(pts[-1].x, hang + 5.0, pts[-1].z))
		for step in 15:                                      # and over it, in steps short enough to follow its curve
			var t := float(step) / 14.0
			var a := ang + turn * lerpf(0.28, 1.5, t)
			var out := lerpf(0.94, 0.35, minf(t * 1.4, 1.0)) + 0.15 * maxf(t * 3.5 - 2.5, 0.0)
			var x := int(rm.c.x) + int(cos(a) * float(rm.hx) * out)
			var z := int(rm.c.y) + int(sin(a) * float(rm.hz) * out)
			var top := ceiling(b, x, z, fy)
			if top > hang + 4:
				pts.append(Vector3(x + 0.5, maxf(top + 0.5, hang + 5.0), z + 0.5))      # its underside never lower than the lord needs
		var r := 2.8 + 1.2 * float(b.R.f())
		for k in pts.size() - 1:
			var r2 := r * 0.91
			b.vol.fill_taper(pts[k], pts[k + 1], r, r2, ids, i * 7 + k, true)
			if k > 0 and b.R.chance(0.34):
				boil(b, pts[k], r + 1.4, fy, hang)
			r = maxf(r2, 1.0)


## A swelling on a root or a wall, sick light in it.
static func boil(b: RefCounted, p: Vector3, r: float, fy: int, hang: int) -> void:
	if p.y - r < hang and p.y > fy + 12:
		return
	b.vol.fill_blob(p, Vector3(r, r * 0.8, r), PackedInt32Array([b.gid(&"dtimber", 1), b.gid(&"cinder", 1), b.gid(&"dtimber", 0), b.gid(&"cinder", 0)]), 0.35, int(p.x) + int(p.z), true)
	anchor(b, "fungus", p)


## What the blight grows from: a knot of root as high as a house against the wall, split, with its light showing in the splits.
static func sick_heart(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 34, 26, 44, true, 40)
	if p.x < 0:
		p = b.spot(rm, 24, 20, 36, true, 40)
		if p.x < 0:
			return
	var c := Vector3(p.x + 14, p.y + 17, p.z + 12)
	b.vol.fill_blob(c, Vector3(12, 19, 11), b.ids(&"dtimber"), 0.4, p.x, true)
	for y in range(p.y + 2, p.y + 36):                       # the splits: slanting lines through the skin of it
		for z in range(p.z, p.z + 26):
			for x in range(p.x, p.x + 34):
				if not bool(b.solid(x, y, z)) or not (bool(b.air(x + 1, y, z)) or bool(b.air(x - 1, y, z)) or bool(b.air(x, y, z + 1)) or bool(b.air(x, y, z - 1))):
					continue
				var s := absf(VoxelVolume.value_noise((x + z) / 7.0 + y * 0.05, y / 15.0, p.z) - 0.5)
				if s < 0.045 and VoxelVolume.value_noise((x - z) / 9.0, y / 9.0, p.x) > 0.35:
					b.put(x, y, z, &"cinder", 0 if s < 0.022 else 1)
	for k in 7:                                             # it holds the wall and the roof
		var ang := TAU * float(k) / 7.0 + float(b.R.f())
		var top := ceiling(b, int(c.x), int(c.z), p.y + 34)
		b.vol.fill_taper(c + Vector3(cos(ang) * 6.0, 12.0, sin(ang) * 5.0), Vector3(clampf(c.x + cos(ang) * 16.0, p.x + 3.0, p.x + 25.0), float(maxi(top, p.y + 50)) + 1.0, clampf(c.z + sin(ang) * 14.0, p.z + 3.0, p.z + 21.0)), 2.6, 1.6, b.ids(&"dtimber"), k, true)      # over its own plot: beside it the lord walks
	anchor(b, "fungus", c + Vector3(0, 0, 13))
	anchor(b, "fungus", c + Vector3(0, 14, 0))


## A lantern hung from a bracket on a post.
static func lantern(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 5, 6, 34)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	wbox(b, W, 2, fy, 0, 3, fy + 28, 1, &"dtimber")
	wbox(b, W, 2, fy + 27, 0, 3, fy + 28, 5, &"dtimber")
	wput(b, W, 2, fy + 26, 4, IRON)
	wbox(b, W, 1, fy + 25, 3, 4, fy + 26, 6, IRON)
	wbox(b, W, 1, fy + 21, 3, 4, fy + 22, 6, IRON)
	wbox(b, W, 1, fy + 22, 3, 4, fy + 25, 6, &"lamp")
	for u: int in [1, 3]:
		for v: int in [3, 5]:
			wbox(b, W, u, fy + 22, v, u + 1, fy + 25, v + 1, IRON)
	var q := at(W, 2, 5)
	anchor(b, "lamps", Vector3(q.x + 0.5, fy + 21, q.y + 0.5))


## Broken ore piled by the wall, a glint in it, a shovel stuck in the top.
static func ore_heap(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 13, 13, 16, true)
	if p.x < 0:
		return
	b.vol.fill_cone(Vector3(p.x + 6.5, p.y, p.z + 6.5), 7.0, 6.0, 1.0, PackedInt32Array([b.gid(&"drock", 1), b.gid(&"drock", 2), b.gid(&"drock", 3)]), 0.5, p.x, true)
	for k in 26:
		var x: int = p.x + int(b.R.i(1, 11))
		var z: int = p.z + int(b.R.i(1, 11))
		var y := p.y + 8
		while y >= p.y and not bool(b.solid(x, y, z)):
			y -= 1
		if y >= p.y:
			b.put(x, y, z, GOLD)
	for k in 9:
		b.put(p.x + 6 + k / 4, p.y + 5 + k, p.z + 6, &"dtimber")


## Picks, spears and hammers on a rail.
static func tool_rack(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 18, 4, 28)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	for u: int in [0, 17]:
		wbox(b, W, u, fy, 0, u + 1, fy + 20, 2, &"dtimber")
	wbox(b, W, 0, fy + 16, 0, 18, fy + 17, 2, &"dtimber")
	wbox(b, W, 0, fy + 4, 0, 18, fy + 5, 2, &"dtimber")
	for u in range(2, 16, 3):
		wbox(b, W, u, fy + 1, 2, u + 1, fy + 21, 3, &"dplank")
		match (u / 3) % 3:
			0:
				for d in range(-1, 3):
					wput(b, W, u + d, fy + 20 - absi(d) / 2, 2, IRON)
			1: wbox(b, W, u, fy + 21, 2, u + 1, fy + 25, 3, IRON)
			_: wbox(b, W, u - 1, fy + 19, 2, u + 2, fy + 22, 3, IRON)


## The winding gear of a shaft: two trestles, a drum of rope, a bucket of ore.
static func windlass(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 20, 12, 30, false, 24)
	if p.x < 0:
		return
	for x: int in [p.x + 1, p.x + 18]:
		for y in 22:
			var s := y * 5 / 22
			b.put(x, p.y + y, p.z + s, &"dtimber")
			b.put(x, p.y + y, p.z + 1 + s, &"dtimber")
			b.put(x, p.y + y, p.z + 11 - s, &"dtimber")
	for x in range(p.x + 2, p.x + 18):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				if dy * dy + dz * dz <= 5:
					b.put(x, p.y + 20 + dy, p.z + 6 + dz, &"rope" if x > p.x + 4 and x < p.x + 15 else &"dtimber")
	for y in range(p.y + 8, p.y + 18):
		b.put(p.x + 9, y, p.z + 6, &"rope")
	b.box(Vector3i(p.x + 7, p.y + 3, p.z + 4), Vector3i(p.x + 12, p.y + 8, p.z + 9), &"dplank")
	b.box(Vector3i(p.x + 8, p.y + 7, p.z + 5), Vector3i(p.x + 11, p.y + 9, p.z + 8), &"drock")


## A canvas tent on a ridge pole, its flap open to the room.
static func tent(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 22, 22, 24, 24)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	for v in 20:
		for k in 18:
			var u := 10 - k * 10 / 18
			for uu: int in [u, u + 1, 21 - u, 20 - u]:
				wput(b, W, uu, fy + 17 - k, v, &"linen", 3 if v in [0, 1, 18, 19] or k > 15 else 2)
	wbox(b, W, 10, fy, 19, 11, fy + 19, 20, &"dtimber")
	wbox(b, W, 10, fy + 18, 0, 11, fy + 19, 22, &"dtimber")
	wbox(b, W, 5, fy, 2, 17, fy + 2, 9, &"straw")
	wbox(b, W, 6, fy + 2, 3, 16, fy + 3, 8, &"rug", 1)


## An iron cage on straw, old bones in it.
static func cage(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 15, 15, 30, true, 20)
	if p.x < 0:
		return
	for y in 26:
		for k in 14:
			for q: Vector2i in [Vector2i(k, 0), Vector2i(k, 13), Vector2i(0, k), Vector2i(13, k)]:
				if y in [0, 13, 25] or (q.x + q.y) % 3 == 0:
					b.put(p.x + q.x, p.y + y, p.z + q.y, IRON)
	b.box(Vector3i(p.x + 2, p.y, p.z + 2), Vector3i(p.x + 12, p.y + 1, p.z + 12), &"straw")
	b.box(Vector3i(p.x + 4, p.y + 1, p.z + 5), Vector3i(p.x + 9, p.y + 2, p.z + 7), &"bone")
	b.box(Vector3i(p.x + 9, p.y + 1, p.z + 5), Vector3i(p.x + 11, p.y + 3, p.z + 7), &"bone", 2)


## A pot on a tripod over a ring of stones and live embers.
static func cook_fire(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 13, 13, 22, false, 24)
	if p.x < 0:
		return
	var c := Vector3i(p.x + 6, p.y, p.z + 6)
	for k in 18:
		var ang := TAU * k / 18.0
		b.put(c.x + int(round(cos(ang) * 4.0)), p.y, c.z + int(round(sin(ang) * 4.0)), &"dcobble")
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(2, 1)]:
		b.put(c.x + d.x, p.y, c.z + d.y, &"ember")
	for k in 3:
		var ang := TAU * k / 3.0
		for y in 18:
			var t := 1.0 - y / 18.0
			b.put(c.x + int(round(cos(ang) * 6.0 * t)), p.y + y, c.z + int(round(sin(ang) * 6.0 * t)), &"dtimber")
	for y in range(p.y + 11, p.y + 17):
		b.put(c.x, y, c.z, IRON)
	for dy in 4:
		var r := 2 if dy > 0 else 1
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					b.put(c.x + dx, p.y + 7 + dy, c.z + dz, IRON)
	anchor(b, "hearth", Vector3(c.x + 0.5, p.y + 1.5, c.z + 0.5))


## A seated god, twice a man's height, its hands on its knees and its eyes alight.
static func idol(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 26, 18, 34, 30)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	wbox(b, W, 0, fy, 0, 26, fy + 4, 18, b.trim_g)
	wbox(b, W, 2, fy + 4, 0, 24, fy + 6, 16, b.trim_g)
	wbox(b, W, 5, fy + 6, 0, 21, fy + 12, 12, &"cstone")
	for s: int in [5, 16]:
		wbox(b, W, s, fy + 6, 10, s + 5, fy + 14, 15, &"cstone")
		wbox(b, W, s, fy + 14, 9, s + 5, fy + 16, 15, &"cstone", 3)
	wbox(b, W, 7, fy + 12, 1, 19, fy + 24, 8, &"cstone")
	wbox(b, W, 4, fy + 14, 2, 7, fy + 23, 9, &"cstone")
	wbox(b, W, 19, fy + 14, 2, 22, fy + 23, 9, &"cstone")
	wbox(b, W, 9, fy + 24, 1, 17, fy + 33, 9, &"cstone")
	wbox(b, W, 8, fy + 31, 0, 18, fy + 34, 9, GOLD)
	wbox(b, W, 12, fy + 26, 9, 14, fy + 29, 10, &"cstone")
	wbox(b, W, 10, fy + 29, 9, 12, fy + 30, 10, &"ember", 2)
	wbox(b, W, 14, fy + 29, 9, 16, fy + 30, 10, &"ember", 2)
	wbox(b, W, 11, fy + 25, 9, 15, fy + 26, 10, &"dmortar")
	wbox(b, W, 10, fy + 14, 8, 16, fy + 20, 9, GOLD)
	for u in 26:
		for y in range(fy + 5, fy + 32):
			if VoxelVolume.value_noise(u / 4.0, y / 4.0, 3) < 0.62:
				continue
			for v in range(16, -1, -1):
				var q := at(W, u, v)
				if b.solid(q.x, y, q.y):
					b.put(q.x, y, q.y, &"dmoss")
					break
	var g := at(W, 13, 15)
	anchor(b, "wglow", Vector3(g.x, fy + 24, g.y))


## Three painted jars, one perhaps broken.
static func urns(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 16, 6, 14)
	if W.is_empty():
		return
	for i in 3:
		for y in (4 if b.R.chance(0.3) else 9):
			var r: float = [1.4, 2.0, 2.5, 2.5, 2.2, 1.6, 1.0, 1.0, 1.6][y]
			for v in 6:
				for u in 6:
					if Vector2(u - 2.5, v - 2.5).length() <= r + 0.1:
						wput(b, W, i * 5 + u, int(rm.fy) + y, v, &"clay" if y != 4 else BRASS)


## A carved warden the height of the hall: square helm, plaited beard, hands on the haft of a grounded axe.
static func guardian(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 18, 11, 36, 24)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	wbox(b, W, 0, fy, 0, 18, fy + 4, 11, b.trim_g)
	wbox(b, W, 3, fy + 4, 1, 8, fy + 13, 7, &"cstone")
	wbox(b, W, 10, fy + 4, 1, 15, fy + 13, 7, &"cstone")
	wbox(b, W, 3, fy + 12, 1, 15, fy + 25, 7, &"cstone")
	wbox(b, W, 1, fy + 18, 1, 17, fy + 26, 7, &"cstone")
	wbox(b, W, 3, fy + 16, 7, 15, fy + 17, 8, BRASS)
	wbox(b, W, 5, fy + 26, 1, 13, fy + 35, 8, &"cstone")
	wbox(b, W, 5, fy + 31, 8, 13, fy + 32, 9, &"cstone")
	wbox(b, W, 6, fy + 30, 8, 8, fy + 31, 9, &"srune")
	wbox(b, W, 10, fy + 30, 8, 12, fy + 31, 9, &"srune")
	for k in 9:
		wbox(b, W, 6 + k / 4, fy + 28 - k, 8, 12 - k / 4, fy + 29 - k, 9, &"cstone", 3)
	wbox(b, W, 8, fy + 4, 9, 10, fy + 20, 10, &"dtimber")
	wbox(b, W, 4, fy + 5, 9, 14, fy + 11, 10, IRON)
	wbox(b, W, 5, fy + 18, 7, 13, fy + 20, 10, &"cstone")


## A great cat in stone, lying with its paws before it on a plinth against the wall, its head up and its eyes set with something
## that takes the light.
static func stone_cat(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 12, 24, 24, 20)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	wbox(b, W, 0, fy, 0, 12, fy + 4, 24, b.trim_g)
	wbox(b, W, 2, fy + 4, 1, 10, fy + 12, 17, &"cstone")          # the body, higher at the haunch
	wbox(b, W, 1, fy + 4, 1, 11, fy + 11, 7, &"cstone")
	wbox(b, W, 3, fy + 12, 2, 9, fy + 13, 16, &"cstone")
	for s: int in [1, 8]:                                          # the paws
		wbox(b, W, s, fy + 4, 12, s + 3, fy + 7, 23, &"cstone")
	wbox(b, W, 3, fy + 9, 14, 9, fy + 16, 19, &"cstone")          # neck and head
	wbox(b, W, 2, fy + 13, 15, 10, fy + 20, 21, &"cstone")
	wbox(b, W, 4, fy + 13, 21, 8, fy + 17, 23, &"cstone")
	wbox(b, W, 4, fy + 14, 22, 8, fy + 15, 23, &"dmortar")        # the mouth, a little open
	for s: int in [2, 8]:
		wbox(b, W, s, fy + 20, 16, s + 2, fy + 22, 18, &"cstone")
	for s: int in [3, 8]:
		wbox(b, W, s, fy + 17, 21, s + 1, fy + 18, 22, &"ember", 2)
	for v in range(2, 16, 3):                                      # its spots
		for u: int in [2, 9]:
			if VoxelVolume.hash3(u, v, fy) < 0.7:
				wput(b, W, u, fy + 7 + (v * 5) % 4, v, &"dmortar")


## A brass star let into the floor under the room's middle.
static func star_floor(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var fy := int(rm.fy)
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			var d := Vector2(dx, dz).length()
			var a := fposmod(atan2(float(dz), float(dx)) + TAU / 16.0, TAU / 8.0) - TAU / 16.0
			if (absf(d - 11.5) < 0.6 or (d < 10.0 and absf(a) * d < (10.0 - d) * 0.22)) and b.solid(c.x + dx, fy - 1, c.y + dz) and b.air(c.x + dx, fy, c.y + dz):
				b.put(c.x + dx, fy - 1, c.y + dz, BRASS)


static func barrels(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 15, 8, 18, true)
	if p.x < 0:
		return
	for i in 2:
		for y in 11:
			var hoop := y in [2, 8]
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					if Vector2(dx, dz).length() <= (3.4 if y > 1 and y < 9 else 2.9):
						b.put(p.x + 3 + i * 7 + dx, p.y + y, p.z + 4 + dz, &"rust" if hoop else &"dplank", -1 if hoop else 1 + absi(dx + dz) % 3)


## A mushroom as tall as a child, its cap lit from below.
static func great_mushroom(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 11, 11, 24, true, 14)
	if p.x < 0:
		return
	var h := 9 + int(b.R.i(0, 9))
	var r := 3.0 + h * 0.13
	b.vol.fill_taper(Vector3(p.x + 5.5, p.y - 1, p.z + 5.5), Vector3(p.x + 5.5, p.y + h, p.z + 5.5), 1.9, 1.1, b.ids(&"fstem"), p.x, true)
	for y in 4:
		var rr := r * sqrt(1.0 - pow(y / 4.4, 2.0))
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if Vector2(dx, dz).length() > rr:
					continue
				if y == 0:
					b.put(p.x + 5 + dx, p.y + h, p.z + 5 + dz, &"fungus", posmod(dx + dz, 2))
				else:
					b.put(p.x + 5 + dx, p.y + h + y, p.z + 5 + dz, &"clay" if VoxelVolume.hash3(dx, y, dz + h) > 0.15 else &"bone")
	anchor(b, "fungus", Vector3(p.x + 5.5, p.y + h - 2, p.z + 5.5))


## A stake with a horned skull and rag streamers.
static func trophy_pole(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 11, 5, 30, true)
	if p.x < 0:
		return
	for y in 20:
		b.put(p.x + 5, p.y + y, p.z + 2, &"dtimber")
	b.box(Vector3i(p.x + 3, p.y + 19, p.z + 1), Vector3i(p.x + 8, p.y + 24, p.z + 4), &"bone")
	for x: int in [p.x + 4, p.x + 6]:
		for z: int in [p.z + 1, p.z + 3]:
			b.put(x, p.y + 21, z, &"dmortar", 0)
	for k in 5:
		b.put(p.x + 2 - k / 3, p.y + 22 + k, p.z + 2, &"bone", 1)
		b.put(p.x + 8 + k / 3, p.y + 22 + k, p.z + 2, &"bone", 1)
	for k in 9:
		b.put(p.x + 3, p.y + 18 - k, p.z + 2, &"rag")
		if k < 6:
			b.put(p.x + 7, p.y + 18 - k, p.z + 2, &"rug", 1)


## A tree's root come down through the roof and into the floor.
static func root_pillar(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 9, 9, 20, true, 14)
	if p.x < 0:
		return
	var top := ceiling(b, p.x + 4, p.z + 4, p.y)
	if top < 0:
		return
	var ids: PackedInt32Array = b.ids(&"dtimber")
	for k in 3:
		var ang := TAU * k / 3.0 + float(b.R.f())
		var c := Vector3(p.x + 4.5, 0.0, p.z + 4.5)
		var foot := c + Vector3(cos(ang) * 3.0, p.y - 1, sin(ang) * 3.0)
		var waist := c + Vector3(-cos(ang), (p.y + top) * 0.5, -sin(ang))
		b.vol.fill_taper(foot, waist, 1.2, 1.5, ids, k, true)
		b.vol.fill_taper(waist, c + Vector3(sin(ang) * 2.0, top + 1, cos(ang) * 2.0), 1.5, 2.4, ids, k + 7, true)


## A drum column, snapped, its upper drums on the floor beside it.
static func broken_column(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 20, 11, 30, false, 24)
	if p.x < 0:
		return
	var h := 10 + int(b.R.i(0, 16))
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var d := Vector2(dx, dz).length()
			for y in h:
				if d <= (4.6 if y < 3 else 3.6) and not (y > h - 4 and VoxelVolume.hash3(dx, y, dz + p.x) < 0.4):
					b.put(p.x + 5 + dx, p.y + y, p.z + 5 + dz, &"cstone", 4 if y % 9 == 8 else -1)
	for u in range(11, 19):
		for dy in range(-3, 4):
			for dz in range(-3, 4):
				if Vector2(dy, dz).length() <= 3.4 and u != 15:
					b.put(p.x + u, p.y + 3 + dy, p.z + 5 + dz, &"cstone")


## A small boat, stove in on one side.
static func boat(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 26, 12, 14)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	for u in 26:
		var t := absf((u + 0.5) / 13.0 - 1.0)
		for y in 7:
			var hw := int(round(5.0 * sqrt(maxf(0.0, 1.0 - t * t)) * sqrt(clampf((y + 1) / 5.0, 0.0, 1.0))))
			for s: int in [-1, 1]:
				if not (u > 8 and u < 14 and s > 0 and y > 1):
					wput(b, W, u, fy + y, 5 + s * hw, &"dplank", (y / 2) % 3)
			if y == 0:
				wbox(b, W, u, fy, 5 - hw, u + 1, fy + 1, 6 + hw, &"dtimber")
	for u: int in [7, 17]:
		wbox(b, W, u, fy + 5, 1, u + 2, fy + 6, 10, &"dplank")


## A slow fall of molten rock down the wall into a cooling skin.
static func lava_fall(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 13, 9, 34, 20)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	var mid := at(W, 6, 1)
	var top := ceiling(b, mid.x, mid.y, fy)
	if top < 0:
		top = fy + 44
	for u in 13:
		var edge := absf(u - 6.0) / 6.5
		for y in range(fy, top):
			if edge > 0.55 + 0.35 * VoxelVolume.value_noise(u / 2.0, y / 7.0, fy):
				continue
			for v in range(-3, 2 if edge < 0.3 else 1):
				var q := at(W, u, v)
				if v >= 0 or b.solid(q.x, y, q.y):
					b.put(q.x, y, q.y, &"ember", 2 if edge < 0.18 else (1 if edge < 0.4 else 0))
		for v in 9:
			var d := Vector2(u - 6.0, v * 0.9).length()
			var q := at(W, u, v)
			if d <= 6.8 and b.solid(q.x, fy - 1, q.y):
				var skin := d > 2.0 and VoxelVolume.value_noise(u / 2.0, v / 2.0, 77) > 0.35
				b.put(q.x, fy - 1, q.y, &"sbasalt" if skin else &"cinder", 0)
	for y: int in [fy + 5, fy + 24]:
		var q := at(W, 6, 5)
		anchor(b, "lava", Vector3(q.x + 0.5, y, q.y + 0.5))


## Black glass, in blades.
static func obsidian(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 11, 11, 26, true, 14)
	if p.x < 0:
		return
	var ids := PackedInt32Array([b.gid(&"sbasalt", 0), b.gid(&"dmortar", 0), b.gid(&"sbasalt", 0)])
	for k in 5:
		var ang := TAU * k / 5.0 + float(b.R.f())
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var c := Vector3(p.x + 5.5, p.y - 1, p.z + 5.5) + d * 2.0
		b.vol.fill_taper(c, c + d * 2.5 + Vector3.UP * (8.0 + 14.0 * float(b.R.f())), 2.0, 0.5, ids, k + p.x, true)


## Cracks in the floor with the fire showing through: off the lanes, level with the floor, a crust a man can cross
## (cinder, not the builder's ember: that is open lava, which no one stands on).
static func fissure(b: RefCounted, rm: Dictionary) -> void:
	var fy := int(rm.fy)
	for j in 3:
		var x := float(b.R.i(int(rm.lo.x) + 8, int(rm.hi.x) - 8))
		var z := float(b.R.i(int(rm.lo.z) + 8, int(rm.hi.z) - 8))
		var a := float(b.R.f()) * TAU
		for k in 36:
			a += (VoxelVolume.hash3(int(x), k, int(z)) - 0.5) * 1.1
			x += cos(a)
			z += sin(a)
			if b._rect_free(rm, Rect2i(int(x), int(z), 1, 1)) and b.solid(int(x), fy - 1, int(z)) and b.air(int(x), fy, int(z)):
				b.put(int(x), fy - 1, int(z), &"cinder", 0 if k % 3 else 1)
				if k == 18:
					anchor(b, "vents", Vector3(x, fy + 3, z))


## The ribs of something that died here, standing out of the floor either side of its spine.
static func ribcage(b: RefCounted, rm: Dictionary) -> void:
	var along_x := int(rm.hx) >= int(rm.hz)
	for sz: Vector2i in [Vector2i(44, 26), Vector2i(34, 22), Vector2i(26, 18)]:
		var p: Vector3i = b.spot(rm, sz.x if along_x else sz.y, sz.y if along_x else sz.x, 26, false, 40)
		if p.x < 0:
			continue
		var ids := PackedInt32Array([b.gid(&"bone", 0), b.gid(&"bone", 1), b.gid(&"bone", 1)])
		var n := sz.x / 6
		var mid := sz.y * 0.5
		for i in n:
			var u := 3.0 + i * 6.0
			var k := sin((i + 1.0) / (n + 1.0) * PI) * 0.45 + 0.55
			var last := 4 if b.R.chance(0.25) else 7
			for s: float in [-1.0, 1.0]:
				var prev := Vector3.INF
				for j in last + 1:
					var ang := j / 7.0 * 2.35
					var out := mid + s * sin(ang) * (mid - 1.5) * k
					var y := p.y - 1.0 + (1.0 - cos(ang)) * 11.0 * k
					var q := Vector3(p.x + u, y, p.z + out) if along_x else Vector3(p.x + out, y, p.z + u)
					if prev != Vector3.INF:
						b.vol.fill_taper(prev, q, 1.7 - j * 0.1, 1.6 - j * 0.1, ids, i, true)
					prev = q
			var c := Vector3(p.x + u, p.y + 1, p.z + mid) if along_x else Vector3(p.x + mid, p.y + 1, p.z + u)
			b.vol.fill_blob(c, Vector3(2.4, 2.2, 2.4), ids, 0.2, i, true)
		return


## A skull a man could sit in.
static func great_skull(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 17, 20, 20, 24)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	for v in 19:
		var snout := v > 9
		var h := 13.0 if not snout else 9.0 - (v - 9) * 0.25
		for y in 13:
			var hw := 8.0 - maxf(0.0, y - 8.0) if not snout else 5.0 - (v - 9) * 0.2
			for u in 17:
				var side := absf(u - 8.0)
				if side > hw or y > h or (y < 3 and side < (hw - 1.0 if snout else 5.0)):
					continue
				var socket := v >= 7 and v <= 10 and y >= 7 and y <= 10 and absf(side - 5.0) <= 1.8
				var nostril := v >= 16 and y >= 5 and y <= 7 and absf(side - 1.8) < 1.0
				if socket or nostril:
					wput(b, W, u, fy + y, v, &"dmortar", 0)
				else:
					wput(b, W, u, fy + y, v, &"bone", 2 if VoxelVolume.hash3(u, y, v) > 0.6 else 1)
	for u: int in [4, 6, 10, 12]:
		wbox(b, W, u, fy, 18, u + 1, fy + 4, 19, &"bone", 2)


## HANG in this room: higher in a lord's hall, whose raised blow passes under what hangs there.
static func hang(rm: Dictionary) -> int:
	return maxi(HANG, int(rm.get("clear_h", 0)) + 1)
