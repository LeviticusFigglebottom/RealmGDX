class_name SiteDressingRooms
extends RefCounted
## What changes the shape of a site dungeon's rooms rather than what stands in them: halls opened up two storeys with a
## blind gallery along their walls, a stepped lantern in the roof, a wall and roof come down in a corner, a walled shaft
## to look down, a river of fire cut across a floor; and the small litter and the last camps that say who was here.
## `b` is the builder's working object (SiteDungeonBuilder._B), `rm` a room record. Run after the rooms are skinned (the
## raised parts paint their own walls); nothing here puts a voxel on a lane or lowers a ceiling under SiteDressingKit.HANG.

const K := preload("res://world/dungeons/site/site_dressing_kit.gd")
const RAISE := 22                    # voxels a great room's roof goes up
const GALLERY_Y := 38                # the blind gallery's floor over the room's


## True for a room that is opened up. `share`: how many of the rooms that could be are.
static func _opens(rm: Dictionary, share: float) -> bool:
	if bool(rm.blobby) or not (String(rm.shape) in ["rect", "hall", "octagon", "round"]) or int(rm.hx) * int(rm.hz) < 700:
		return false
	return String(rm.role) in ["boss", "hall", "set_piece"] or VoxelVolume.hash3(int(rm.c.x), int(rm.c.y), 91) <= share


## The great square rooms' roofs, before the ways are cut (so the new stone is laid without asking what stands there).
static func raise_roofs(b: RefCounted, share: float) -> void:
	for id: String in b.room_ids:
		var rm: Dictionary = b.rooms[id]
		if String(rm.shape) in ["rect", "hall"] and _opens(rm, share):
			rm["raised"] = raise_roof(b, rm)


## Their galleries, and the lanterns over round rooms, once the ways are there to keep clear of.
static func open_up(b: RefCounted, share: float) -> void:
	for id: String in b.room_ids:
		var rm: Dictionary = b.rooms[id]
		if bool(rm.get("raised", false)):
			gallery(b, rm)
		elif String(rm.shape) in ["octagon", "round"] and _opens(rm, share):
			lantern_roof(b, rm)


static func _rock_over(b: RefCounted, lo: Vector3i, hi: Vector3i) -> bool:
	if hi.y >= int(b.size.y) - 3 or lo.x < 3 or lo.z < 3 or hi.x > int(b.size.x) - 3 or hi.z > int(b.size.z) - 3:
		return false
	for y in range(lo.y, hi.y, 3):
		for z in range(lo.z, hi.z, 4):
			for x in range(lo.x, hi.x, 4):
				if b.air(x, y, z):
					return false
	return true


## The whole roof up by RAISE under a flat-topped vault. False when something lies over the room.
static func raise_roof(b: RefCounted, rm: Dictionary) -> bool:
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var base := hi.y - int(rm.vault)
	var top := mini(hi.y + RAISE, int(b.size.y) - 5)
	if top - hi.y < 12 or not _rock_over(b, Vector3i(lo.x - 2, hi.y + 2, lo.z - 2), Vector3i(hi.x + 2, top + 2, hi.z + 2)):
		return false
	var along_x := int(rm.hx) >= int(rm.hz)
	var n := (hi.z - lo.z) if along_x else (hi.x - lo.x)
	for side in 4:
		var ax := side < 2
		b.lay_wall(ax, [lo.z - 1, hi.z, lo.x - 1, hi.x][side], (lo.x if ax else lo.z) - 1, (hi.x if ax else hi.z) + 1, base, top + 1, rm.wall_g, rm.wall_pat)
	var was := top - 10
	for a in n:
		var t := (a + 0.5) / n * 2.0 - 1.0
		var y1 := top - int(round(10.0 * (1.0 - sqrt(maxf(0.0, 1.0 - t * t)))))
		if along_x:
			b.carve(Vector3i(lo.x, base, lo.z + a), Vector3i(hi.x, y1, lo.z + a + 1))
		else:
			b.carve(Vector3i(lo.x + a, base, lo.z), Vector3i(lo.x + a + 1, y1, hi.z))
		b.lay_roof(along_x, (lo.z if along_x else lo.x) + a, lo.x if along_x else lo.z, hi.x if along_x else hi.z, mini(was, y1), y1 + 1, rm)
		if a > 0 and was > y1:                                   # the riser on the falling side belongs to the course before
			b.lay_roof(along_x, (lo.z if along_x else lo.x) + a, lo.x if along_x else lo.z, hi.x if along_x else hi.z, y1, was + 1, rm)
		was = y1
	rm.top = top
	rm.hi = Vector3i(hi.x, top, hi.z)
	rm.vault = 10
	return true


## A blind gallery let into the two long walls: an arcade of thick piers over a parapet, dark behind, here and there a
## light left burning.
static func gallery(b: RefCounted, rm: Dictionary) -> void:
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var along_x := int(rm.hx) >= int(rm.hz)
	var y0 := int(rm.fy) + GALLERY_Y
	var y1 := mini(y0 + 14, int(rm.top) - 12)
	if y1 - y0 < 9:
		return
	for side in 2:
		var w := {ax = 0 if along_x else 2, n = 1 if side == 0 else -1,
			w = (lo.z - 1 if side == 0 else hi.z) if along_x else (lo.x - 1 if side == 0 else hi.x)}
		var a0 := (lo.x if along_x else lo.z) + 4
		var a1 := (hi.x if along_x else hi.z) - 4
		if rm.has("steps") and int(rm.steps.ax) == (0 if along_x else 2):      # not over steps: its sill would be within a jump
			if int(rm.steps.out) > 0:
				a1 = int(rm.steps.foot) - 4
			else:
				a0 = int(rm.steps.foot) + 4
		var p := K.face(w, a0, -9)
		var q := K.face(w, a1, -1)
		if not _rock_over(b, Vector3i(mini(p.x, q.x), y0 - 2, mini(p.y, q.y)), Vector3i(maxi(p.x, q.x) + 1, y1 + 3, maxi(p.y, q.y) + 1)):
			continue
		for a in range(a0, a1):
			var bay := posmod(a - a0, 12)
			var pier := bay >= 9
			var arch := y1 - (3 if bay in [0, 8] else (1 if bay in [1, 7] else 0))
			for d in range(0, 8):
				var c := K.face(w, a, -d)
				if pier and d < 3:
					for y in range(y0, y1):
						b.put(c.x, y, c.y, b.trim_g)
					continue
				for y in range(y0, arch if d < 3 else y1):
					b.put_id(c.x, y, c.y, 0)
				b.put(c.x, y0 - 1, c.y, b.trim_g)
			if not pier:                                          # the parapet
				var f := K.face(w, a, 0)
				for y in range(y0, y0 + 4):
					if y == y0 + 3 or bay % 3 == 1:
						b.put(f.x, y, f.y, b.trim_g)
			var out := K.face(w, a, 1)                            # a string course under it
			if b.air(out.x, y0 - 2, out.y):
				b.put(out.x, y0 - 2, out.y, b.trim_g)
			if bay == 4 and VoxelVolume.hash3(a, side, 17) < 0.22:
				var l := K.face(w, a, -4)
				b.put(l.x, y0, l.y, &"wax", 1)
				b.put(l.x, y0 + 1, l.y, &"lamp")
				K.anchor(b, "candles", Vector3(l.x + 0.5, y0 + 2, l.y + 0.5))


## A stepped lantern over a round or eight-sided room.
static func lantern_roof(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var y := int((rm.hi as Vector3i).y)
	var r := mini(int(rm.hx), int(rm.hz)) - 6
	if r < 10 or not _rock_over(b, Vector3i(c.x - r, y + 2, c.y - r), Vector3i(c.x + r, mini(y + RAISE, int(b.size.y) - 5), c.y + r)):
		return
	while r >= 5 and y < int(b.size.y) - 8 and y < int((rm.hi as Vector3i).y) + RAISE:
		for dz in range(-r - 1, r + 2):
			for dx in range(-r - 1, r + 2):
				var d := Vector2(dx, dz).length()
				if d <= r:
					for yy in range(y - 1, y + 4):
						b.put_id(c.x + dx, yy, c.y + dz, 0)
				elif d <= r + 1.5:
					for yy in range(y - 1, y + 4):
						if b.solid(c.x + dx, yy, c.y + dz):
							b.put(c.x + dx, yy, c.y + dz, b.trim_g if yy == y - 1 else rm.wall_g)
		y += 4
		r -= 4
	for dz in range(-r - 4, r + 5):
		for dx in range(-r - 4, r + 5):
			if b.solid(c.x + dx, y - 1, c.y + dz):
				b.put(c.x + dx, y - 1, c.y + dz, rm.wall_g)
	rm.top = y


## A corner come down: the wall and the roof in one slope of blocks to the ceiling, a black hole over it, beams out of it.
static func collapse(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 24, 24, 26, true, 24)
	if p.x < 0:
		return
	var c := Vector3(p.x + 12, p.y, p.z + 12)
	var top := K.ceiling(b, p.x + 12, p.z + 12, p.y)
	if top < 0:
		return
	var h := mini(top - p.y - 4, 30)
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var n := VoxelVolume.value_noise((p.x + dx) / 4.0, (p.z + dz) / 4.0, 5)
			if Vector2(dx, dz).length() + n * 4.0 < 10.5:
				for y in range(top - 1, mini(top + 8 + int(n * 6.0), int(b.size.y) - 3)):
					b.put_id(int(c.x) + dx, y, int(c.z) + dz, 0)
	var ids := PackedInt32Array([b.gid(rm.wall_g, 0), b.gid(b.rock_g, 1), b.gid(rm.wall_g, 2), b.gid(b.rock_g, 2)])
	b.vol.fill_cone(c, float(h), 8.4, 1.5, ids, 0.3, p.x, true)        # (its roughness swells it by a third)
	for k in 9:                                                  # whole blocks rolled clear of it
		var bx: int = p.x + int(b.R.i(0, 20))
		var bz: int = p.z + int(b.R.i(0, 20))
		var s := 2 + int(b.R.i(0, 1))
		if b.air(bx, p.y, bz) and b.solid(bx, p.y - 1, bz):
			b.box(Vector3i(bx, p.y, bz), Vector3i(bx + s + 1, p.y + s, bz + s), rm.wall_g)
	for k in 3:
		var a := TAU * k / 3.0 + float(b.R.f())
		b.vol.fill_taper(c + Vector3(cos(a) * 3.0, h * 0.35, sin(a) * 3.0), c + Vector3(cos(a) * 9.5, h * (0.5 + 0.15 * k), sin(a) * 9.5), 1.1, 1.0, b.ids(&"dtimber"), k, true)


## A shaft with a breast-high wall round it, going down out of sight; what light there is comes up it.
static func shaft(b: RefCounted, rm: Dictionary, light: String) -> void:
	var p: Vector3i = b.spot(rm, 21, 21, 16, false, 30)
	if p.x < 0 or p.y < 20:
		return
	var c := Vector2i(p.x + 10, p.z + 10)
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var d := Vector2(dx, dz).length()
			if d <= 7.2:
				b.vol.fill_column(c.x + dx, c.y + dz, 3, p.y - 1, 0)
			elif d <= 9.4:
				for y in range(p.y, p.y + 13):
					b.put(c.x + dx, y, c.y + dz, b.trim_g if y >= p.y + 11 or y < p.y + 2 else rm.wall_g)
				for y in range(4, p.y):
					b.put(c.x + dx, y, c.y + dz, rm.wall_g)
	for y in range(5, p.y):                                      # a stair of single stones round the inside
		var a := y * 0.42
		for r in 3:
			b.put(c.x + int(round(cos(a) * (7.0 - r))), y, c.y + int(round(sin(a) * (7.0 - r))), b.trim_g)
	K.anchor(b, light, Vector3(c.x + 0.5, 9.0, c.y + 0.5))


## A river of molten rock across the floor, banked in black crust; where the way crosses it, a slab of basalt.
static func fire_river(b: RefCounted, rm: Dictionary) -> void:
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var fy := int(rm.fy)
	var along_x: bool = b.R.chance(0.5)
	var mid := float(rm.c.y if along_x else rm.c.x) + (float(b.R.f()) - 0.5) * 0.9 * float(rm.hz if along_x else rm.hx)
	if int(rm.clear) > 0:                                        # round the floor that is fought on, never through it
		if int(rm.clear) + 28 > int(rm.hz if along_x else rm.hx):
			return                                                 # no room for it between the fight and the wall
		mid = float(rm.c.y if along_x else rm.c.x) + (1.0 if mid > float(rm.c.y if along_x else rm.c.x) else -1.0) * float(int(rm.clear) + 14)
	var n := 0
	for a in range((lo.x if along_x else lo.z) - 2, (hi.x if along_x else hi.z) + 2):
		var at := mid + sin(a * 0.11) * 5.0 + sin(a * 0.043 + 1.0) * 6.0
		var wide := 4.5 + 2.0 * VoxelVolume.value_noise(a / 9.0, 0.0, 13)
		for k in range(-9, 10):
			var c := int(round(at)) + k
			var x := a if along_x else c
			var z := c if along_x else a
			var d := absf(c - at)
			if x < lo.x or x >= hi.x or z < lo.z or z >= hi.z:      # never out in a doorway
				continue
			if d > wide + 1.5 or not bool(b.solid(x, fy - 1, z)) or not bool(b.air(x, fy, z)):
				continue
			if not bool(b._rect_free(rm, Rect2i(x, z, 1, 1))):
				if d < wide and b._foot_lane(rm, x, z):
					b.put(x, fy - 1, z, &"sbasalt", 0 if posmod(a, 7) == 0 else 1)
				continue
			if d > wide:
				b.put(x, fy - 1, z, &"sbasalt", 0)
				continue
			b.vol.fill_column(x, z, fy - 3, fy - 1, 0)
			var crust := VoxelVolume.value_noise(x / 3.0, z / 3.0, 29) > 0.74
			b.put(x, fy - 4, z, &"sbasalt" if crust else &"ember", 0 if crust else (2 if d < wide * 0.45 else 1))
			n += 1
		if n > 0 and posmod(a, 22) == 0:
			K.anchor(b, "lava", Vector3(float(a) if along_x else at, fy + 3, at if along_x else float(a)))


## Small things on the floor by the walls, a few to a drift: `groups` are palette groups.
static func litter(b: RefCounted, rm: Dictionary, groups: Array) -> void:
	var fy := int(rm.fy)
	var area := (int(rm.hx) * int(rm.hz)) / 90
	for i in area:
		var x: int = b.R.i(int(rm.lo.x) + 2, int(rm.hi.x) - 3)
		var z: int = b.R.i(int(rm.lo.z) + 2, int(rm.hi.z) - 3)
		var near := minf(minf(x - int(rm.lo.x), int(rm.hi.x) - x), minf(z - int(rm.lo.z), int(rm.hi.z) - z))
		if near > 14.0 and b.R.chance(0.7):
			continue
		var g: StringName = groups[int(b.R.i(0, groups.size() - 1))]
		for k in 3 + int(b.R.i(0, 5)):
			var px: int = x + int(b.R.i(-3, 3))
			var pz: int = z + int(b.R.i(-3, 3))
			if b.air(px, fy, pz) and b.solid(px, fy - 1, pz) and b._rect_free(rm, Rect2i(px, pz, 1, 1)):
				b.put(px, fy, pz, g)


## Where somebody's journey ended: bones sat against the wall under a tally in chalk, a pack, a snapped blade, a candle
## that has only just gone or not quite.
static func last_camp(b: RefCounted, rm: Dictionary) -> void:
	var W: Dictionary = b.wall_piece(rm, 20, 14, 20)
	if W.is_empty():
		return
	var fy := int(rm.fy)
	K.wbox(b, W, 7, fy, 1, 12, fy + 2, 4, &"bone", 1)              # hips
	K.wbox(b, W, 8, fy + 2, 1, 11, fy + 8, 3, &"bone")             # ribs
	for y: int in [fy + 3, fy + 5, fy + 7]:
		K.wbox(b, W, 7, y, 1, 12, y + 1, 4, &"bone", 2)
	K.wbox(b, W, 8, fy + 9, 1, 11, fy + 12, 4, &"bone", 2)         # the head, on its chest
	K.wput(b, W, 8, fy + 10, 3, &"dmortar", 0)
	K.wput(b, W, 10, fy + 10, 3, &"dmortar", 0)
	for u: int in [7, 11]:
		K.wbox(b, W, u, fy, 4, u + 1, fy + 1, 11, &"bone", 1)      # legs out before it
	K.wbox(b, W, 5, fy + 1, 2, 7, fy + 6, 3, &"bone", 1)
	K.wbox(b, W, 8, fy + 2, 3, 11, fy + 6, 4, &"rag")
	K.wbox(b, W, 1, fy, 2, 5, fy + 4, 5, &"dcloth")                # the pack
	K.wbox(b, W, 1, fy + 4, 2, 5, fy + 5, 5, &"rag")
	K.wbox(b, W, 13, fy, 5, 14, fy + 1, 12, K.IRON)                # the blade
	K.wbox(b, W, 12, fy, 11, 15, fy + 1, 12, K.BRASS)
	K.wput(b, W, 16, fy, 3, &"wax", 1)
	K.wput(b, W, 16, fy + 1, 3, &"lamp" if b.R.chance(0.5) else &"wax", -1)
	for d in 11:                                                  # the days, in fives
		for y in range(fy + 13, fy + 17):
			var u := 4 + d
			if d % 5 == 4:
				u = 4 + d - (y - fy - 13)
			var q := K.at(W, u, -1)
			if b.solid(q.x, y, q.y):
				b.put(q.x, y, q.y, &"chalk")


const SEES := 44                          # voxels: so wide is the floor kept bare between the altar and the middle

## The altar of the lord who serves it (LordHalls, new journeys): against the wall across from where one comes in, on three steps between
## two standing lights, and the floor from there to the middle of the hall is kept bare: from where he fights he sees it, and so does
## whoever comes in behind him.
static func his_altar(b: RefCounted, rm: Dictionary) -> bool:
	var c: Vector2i = rm.c
	var fy := int(rm.fy)
	var from := Vector2.ZERO
	for d: Dictionary in rm.doors:
		var p: Vector3i = d.p
		from += Vector2(p.x - c.x, p.z - c.y).normalized()
	var sides: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	sides.sort_custom(func(u: Vector2i, v: Vector2i) -> bool: return from.dot(Vector2(u)) < from.dot(Vector2(v)))
	for out: Vector2i in sides:
		var tan := Vector2i(absi(out.y), absi(out.x))
		var most := int(rm.hx) if out.x != 0 else int(rm.hz)
		for d in range(most, int(most * 0.55), -2):
			for off: int in [0, 14, -14, 28, -28]:
				var m := c + out * d + tan * off
				var half := tan * 17 + Vector2i(absi(out.x), absi(out.y)) * 11
				var r := Rect2i(m - half, half * 2)
				var stands: bool = b._foot_ok(rm, r, 40)
				var free: bool = b._rect_free(rm, r.grow(1))
				if not stands or not free or not _bare(b, c, m - out * 12, fy):
					continue
				(rm.props as Array).append(r)
				(rm.lanes as Array).append(Rect2i(m, Vector2i.ONE).merge(Rect2i(c, Vector2i.ONE)).grow_individual(SEES / 2 * tan.x, SEES / 2 * tan.y, SEES / 2 * tan.x, SEES / 2 * tan.y))
				for k in 3:                              # three steps, up to it
					var h := half - Vector2i(2, 2) * k
					b.box(Vector3i(m.x - h.x, fy + k * 3, m.y - h.y), Vector3i(m.x + h.x, fy + k * 3 + 3, m.y + h.y), b.trim_g)
				var y := fy + 9
				var t := tan * 9 + Vector2i(absi(out.x), absi(out.y)) * 4
				b.box(Vector3i(m.x - t.x, y, m.y - t.y), Vector3i(m.x + t.x, y + 9, m.y + t.y), &"cstone")
				b.box(Vector3i(m.x - t.x - 1, y + 9, m.y - t.y - 1), Vector3i(m.x + t.x + 1, y + 11, m.y + t.y + 1), b.trim_g)
				K.bowl(b, m.x, y + 11, m.y, 2, K.GOLD, &"stain")
				for s: int in [-1, 1]:
					var q := m + tan * (s * 7)
					b.put(q.x, y + 11, q.y, &"wax", 2)
					b.put(q.x, y + 13, q.y, &"lamp")
					K.anchor(b, "candles", Vector3(q.x + 0.5, y + 14, q.y + 0.5))
				K.anchor(b, "his_altar", Vector3(m.x, y + 11, m.y))
				return true
	return false


## Nothing stands between `a` and `z` from a man's knee to over his head?
static func _bare(b: RefCounted, a: Vector2i, z: Vector2i, fy: int) -> bool:
	var n := maxi(absi(z.x - a.x), absi(z.y - a.y))
	for i in range(0, n, 2):
		var p := Vector2(a).lerp(Vector2(z), float(i) / n)
		for y: int in [fy + 8, fy + 24, fy + 36]:
			if b.solid(int(p.x), y, int(p.y)):
				return false
	return true


## A block altar on two steps before whatever is worshipped here: bowls, a stain down its face, offerings.
static func altar(b: RefCounted, rm: Dictionary) -> void:
	var p: Vector3i = b.spot(rm, 18, 14, 20, false, 30)
	if p.x < 0:
		return
	b.box(p, Vector3i(p.x + 18, p.y + 2, p.z + 14), b.trim_g)
	b.box(Vector3i(p.x + 2, p.y + 2, p.z + 2), Vector3i(p.x + 16, p.y + 4, p.z + 12), b.trim_g)
	b.box(Vector3i(p.x + 4, p.y + 4, p.z + 4), Vector3i(p.x + 14, p.y + 11, p.z + 10), &"cstone")
	b.box(Vector3i(p.x + 3, p.y + 11, p.z + 3), Vector3i(p.x + 15, p.y + 13, p.z + 11), &"cstone")
	for z: int in [p.z + 5, p.z + 8]:
		b.put(p.x + 4, p.y + 13, z, &"wax", 1)
		b.put(p.x + 4, p.y + 14, z, &"lamp")
		K.anchor(b, "candles", Vector3(p.x + 4.5, p.y + 15, z + 0.5))
	K.bowl(b, p.x + 11, p.y + 13, p.z + 7, 2, K.GOLD, &"stain")
	for y in range(p.y + 5, p.y + 13):
		b.put(p.x + 10 + (y % 3) / 2, y, p.z + 3 if y > p.y + 10 else p.z + 4, &"stain")
