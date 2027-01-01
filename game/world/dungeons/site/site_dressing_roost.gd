class_name SiteDressingRoost
extends RefCounted
## A dragon's roost (layout style "roost", SiteLayouts._roost): a round sink of 34 m with 18 m of air and its roof fallen in
## over the middle, walls of layered rock, a ledge six metres up along the back where the beast sleeps, its hoard and its
## bones under that, and boulders inside the way in for whoever comes against its breath. Nothing stands in the middle
## 26 m (DungeonSpace.ROOST_R). Pure voxels, worker-safe, the builder's own generator for every draw.
##
## `b` is the builder's working object (SiteDungeonBuilder._B), `rm` a room record of it.

const K := preload("res://world/dungeons/site/site_dressing_kit.gd")
const DOME := 226.0              # where the roof begins to come down to the walls ...
const SPRING := 164              # ... which it meets this high over the floor
const HOLE := 156.0              # the open sky's half-width
const LEDGE_Y := 100             # the sleeping ledge over the floor
const LEDGE_IN := 14.0           # it stands out over the floor by this ...
const LEDGE_DEEP := 84.0         # ... and goes back into the rock by this
const LEDGE_HALF := 0.62         # half its arc, radians either side of the back
const LEDGE_AIR := 104
const LIES_HALF := 148             # so far to either side of the middle of the ledge (9 m)
const BOULDER_OUT := 1.55        # a boulder reaches this many times its half width from its middle, corners and all


## How far the wall stands from the middle in direction `a` (radians), at the foot.
static func wall_at(rm: Dictionary, a: float) -> float:
	var c: Vector2i = rm.c
	var u: float = cos(a) * 3.0
	var w: float = sin(a) * 3.0
	return float(DungeonSpace.ROOST_FLOOR) + 4.0 + 12.0 * VoxelVolume.value_noise(u + float(c.x), w + float(c.y), 41)


## 0 off the ledge, 1 on it, falling away over its ends.
static func on_ledge(a: float) -> float:
	var off: float = absf(wrapf(a + PI * 0.5, -PI, PI))          # (the back is -z)
	return clampf((LEDGE_HALF - off) / 0.10, 0.0, 1.0)


static func carve(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var fy: int = int(rm.fy)
	var vol: VoxelVolume = b.vol
	var size: Vector3i = b.size
	var rock: PackedInt32Array = b.ids(b.rock_g)
	var other: PackedInt32Array = b.ids(&"dcobble")
	var bands: Array[Vector3i] = []              # [from, to), stone: the layers of the rock, thin and thick by turns
	var y: int = fy
	while y < size.y:
		var t: int = int(b.R.i(5, 17))
		var pick: int = int(b.R.i(0, 5))
		bands.append(Vector3i(y, mini(y + t, size.y), rock[pick % rock.size()] if pick < 4 else other[pick % other.size()]))
		y += t
	var reach: int = DungeonSpace.ROOST_FLOOR + 22 + int(LEDGE_DEEP)
	var high: int = int(rm.get("lord_h", 0))      # made for the great body (LordHalls): the wall goes up straight or leans back, and nothing stands out over the floor
	for dz: int in range(-reach, DungeonSpace.ROOST_FLOOR + 24, 2):
		for dx: int in range(-DungeonSpace.ROOST_FLOOR - 24, DungeonSpace.ROOST_FLOOR + 24, 2):
			var d: float = sqrt(float(dx * dx + dz * dz))
			if d > float(reach):
				continue
			var a: float = atan2(float(dz), float(dx))
			var wall: float = wall_at(rm, a)
			var ledge: float = on_ledge(a) if dz < 0 else 0.0
			var x: int = c.x + dx
			var z: int = c.y + dz
			if x < 2 or z < 2 or x > size.x - 4 or z > size.z - 4:
				continue
			var hi2 := Vector3i(x + 1, 0, z + 1)
			if d < wall:
				var up: int = (high if high > 0 else DungeonSpace.ROOST_H) + int(8.0 * VoxelVolume.value_noise(float(x) / 11.0, float(z) / 11.0, 43))
				if d > DOME and high == 0:
					var s: float = (d - DOME) / (wall - DOME)
					up = int(lerpf(float(up), float(SPRING), 1.0 - sqrt(maxf(0.0, 1.0 - s * s))))
				var hole: float = HOLE + 26.0 * (VoxelVolume.value_noise(float(x) / 23.0, float(z) / 23.0, 47) - 0.5)
				if d < hole:
					vol.fill_box(Vector3i(x, fy, z), Vector3i(hi2.x, size.y - 1, hi2.z), 0)
					continue
				vol.fill_box(Vector3i(x, fy, z), Vector3i(hi2.x, fy + up, hi2.z), 0)
				var skin: int = rock[posmod(int(3.9 * VoxelVolume.value_noise(float(x) / 7.0, float(z) / 7.0, 53)), rock.size())]
				vol.fill_box(Vector3i(x, fy + up + 1, z), Vector3i(hi2.x, mini(fy + up + 4, size.y - 1), hi2.z), skin)
			# the wall: each layer stands back a little more or less than the one under it
			# (in blocks of half a metre: cut to the voxel, the round showed as a fence of thin slats)
			var ex: float = floorf(float(dx) / 8.0) * 8.0 + 4.0
			var ez: float = floorf(float(dz) / 8.0) * 8.0 + 4.0
			var d8: float = sqrt(ex * ex + ez * ez)
			var a8: float = atan2(ez, ex)
			if d > wall - 13.0 and d < wall + 14.0:
				var stood: float = 0.0
				for i: int in bands.size():
					var bd: Vector3i = bands[i]
					if bd.x > fy + (high if high > 0 else SPRING + 40):
						break
					var low: bool = bd.x < fy + DungeonSpace.FIGHT_H          # up to a man's height the layers stand flush: no nook to stoop into
					var k: float = 0.0 if low else float(i)
					var back: float = wall - 7.0 + 14.0 * VoxelVolume.value_noise(a8 * 9.0 + k * 3.7, k * 1.3, 59)
					if low:
						back = maxf(back, float(DungeonSpace.ROOST_FLOOR))
					if high > 0:
						back = maxf(back, stood)
						stood = back
					if d8 >= back:
						vol.fill_box(Vector3i(x, bd.x, z), Vector3i(hi2.x, bd.y - 1, hi2.z), bd.z)
					elif d >= wall and bd.y < fy + (high if high > 0 else SPRING):
						vol.fill_box(Vector3i(x, bd.x, z), Vector3i(hi2.x, bd.y - 1, hi2.z), 0)
			# the ledge at the back
			if ledge > 0.0 and d > wall - LEDGE_IN * ledge - 6.0 * VoxelVolume.value_noise(a * 14.0, 3.0, 61) and d < wall + LEDGE_DEEP * ledge:
				var top: int = fy + LEDGE_Y - int(5.0 * VoxelVolume.value_noise(float(x) / 9.0, float(z) / 9.0, 67))
				var deep: float = clampf((d - wall) / maxf(1.0, LEDGE_DEEP * ledge), 0.0, 1.0)
				var over: int = top + int(float(LEDGE_AIR) * sqrt(maxf(0.0, 1.0 - deep * deep)) * lerpf(0.5, 1.0, ledge))
				if high > 0 and absi(x - c.x) < LIES_HALF and deep < 0.75:      # (she lies there 16 m long and 6 m high: full air over all of her, and only behind it does it fall; new journeys)
					over = top + LEDGE_AIR
				if d < wall:
					# it is thinner towards its edge: a lip, hollow under it, not a drum
					var under: int = top - 10 - int((d - (wall - LEDGE_IN)) * 1.6) if high == 0 else fy
					vol.fill_box(Vector3i(x, maxi(fy, under), z), Vector3i(hi2.x, top - 1, hi2.z), rock[1])
					vol.fill_box(Vector3i(x, top, z), Vector3i(hi2.x, maxi(top, over), hi2.z), 0)       # the wall stands back over it
				else:
					vol.fill_box(Vector3i(x, top - 6, z), Vector3i(hi2.x, top - 1, hi2.z), rock[1])
					vol.fill_box(Vector3i(x, top, z), Vector3i(hi2.x, maxi(top, over), hi2.z), 0)
	# the back is the beast's: the rope up to the way in hung there in one roost of seven, and the gold buried its foot
	(rm.props as Array).append(Rect2i(c.x - 190, c.y - DungeonSpace.ROOST_FLOOR - 20, 380, 140))
	K.anchor(b, "ledge", Vector3(float(c.x), float(fy + LEDGE_Y), float(c.y - DungeonSpace.ROOST_FLOOR - 40)))      # where it sleeps


## A crag come down from the roof: broken flat faces in blocks of a quarter metre, one side steep, layered as the wall is.
static func boulder(b: RefCounted, at: Vector3i, half: Vector3, seed: int) -> void:
	var vol: VoxelVolume = b.vol
	var ids: PackedInt32Array = b.ids(b.rock_g)
	var other: PackedInt32Array = b.ids(&"dcobble")
	var turn: float = VoxelVolume.hash3(seed, 3, 5) * TAU
	var lean := Vector2(cos(turn), sin(turn))
	var n: int = int(maxf(half.x, half.z)) + 4
	for bz: int in range(-n, n + 1, 4):
		for bx: int in range(-n, n + 1, 4):
			var u: float = float(bx) / half.x
			var w: float = float(bz) / half.z
			var far: float = maxf(absf(u * 0.86 + w * 0.5), absf(w * 0.86 - u * 0.5))       # (a block turned, not a ball)
			far += 0.34 * (VoxelVolume.value_noise(float(bx) / 9.0 + 40.0, float(bz) / 9.0, seed) - 0.5)
			if far > 1.0:
				continue
			var slope: float = 0.72 + 0.38 * (u * lean.x + w * lean.y)
			var high: float = half.y * 2.0 * clampf(slope, 0.2, 1.0) * (1.0 - 0.45 * far * far * far)
			high += 7.0 * (VoxelVolume.hash3(bx, bz, seed + 9) - 0.5)
			var top: int = 4 * int(maxf(high, 4.0) / 4.0)
			var y: int = 0
			while y < top:
				var layer: int = int(VoxelVolume.hash3(int(float(y + int(float(bx) * lean.x * 0.4)) / 9.0), seed, 11) * 5.0)
				vol.fill_box(Vector3i(at.x + bx, at.y + y, at.z + bz), Vector3i(at.x + bx + 3, at.y + y + 3, at.z + bz + 3),
					ids[layer % ids.size()] if layer < 4 else other[layer % other.size()])
				y += 4


static func furnish(b: RefCounted) -> void:
	for id: String in b.room_ids:
		var rm: Dictionary = b.rooms[id]
		if not (rm.tags as Array).has("roost"):
			K.claw_marks(b, rm)
			if b.R.chance(0.5):
				K.flowstone_column(b, rm)
			for i: int in 5:
				b._bone_pile(rm)
			continue
		_cover(b, rm)
		_hoard(b, rm)
		_ground(b, rm)
		K.ribcage(b, rm)
		K.great_skull(b, rm)
		for i2: int in 16:
			b._bone_pile(rm)


## Inside the way in, 6 to 10 m from the wall: three boulders the height of two men, either side of the lane.
static func _cover(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var fy: int = int(rm.fy)
	for d: Dictionary in rm.doors:
		var p: Vector3i = d.p
		var out: int = signi(p.x - c.x) if p.x != c.x else 1
		var wall_z: int = c.y + int(sqrt(maxf(0.0, float(DungeonSpace.ROOST_FLOOR * DungeonSpace.ROOST_FLOOR - (p.x - c.x) * (p.x - c.x)))))
		var lane: int = int(d.w) / 2 + 6
		var spots: Array[Vector3i] = [Vector3i(-out * (lane + 22), 0, 60), Vector3i(out * (lane + 14), 0, 104), Vector3i(-out * (lane + 20), 0, 148)]
		var in_most := Vector2(float(p.x + spots[2].x - c.x), float(wall_z - spots[2].z - c.y))       # the one that stands furthest in
		# the open floor: straight across from the boulders, not back towards the gold, and nothing is laid on it afterwards.
		# Kept free round the middle of the room only, the great ribs stood in it (5 roosts of 14 had 25 m and not 26).
		var free_mid := Vector2(-signf(in_most.x) * float(DungeonSpace.ROOST_FLOOR - DungeonSpace.ROOST_R - 4), 0.0)
		rm["clear_c"] = c + Vector2i(free_mid)
		for i: int in spots.size():
			var s: Vector3i = spots[i]
			var at := Vector3i(p.x + s.x, fy, wall_z - s.z)
			var from_mid := Vector2(float(at.x - c.x), float(at.z - c.y))       # (a way in near the side: not grown into the wall)
			var most: float = float(DungeonSpace.ROOST_FLOOR) - 34.0
			if from_mid.length() > most:
				from_mid = from_mid.normalized() * most
				at = Vector3i(c.x + int(from_mid.x), fy, c.y + int(from_mid.y))
			var half := Vector3(17.0 + float(b.R.i(0, 5)), 22.0 + float(b.R.i(0, 5)), 13.0 + float(b.R.i(0, 4)))
			# none may stand in the open floor: that round lies as far to the other side of the roost as its walls allow
			var off: Vector2 = Vector2(float(at.x - c.x), float(at.z - c.y)) - free_mid
			var least: float = float(DungeonSpace.ROOST_R) + maxf(half.x, half.z) * BOULDER_OUT + 4.0
			if off.length() < least:
				off = free_mid + off.normalized() * least
				at = Vector3i(c.x + int(off.x), fy, c.y + int(off.y))
			boulder(b, at, half, at.x * 7 + at.z)
			(rm.props as Array).append(Rect2i(at.x - 26, at.z - 22, 52, 44))
			K.anchor(b, "cover", Vector3(at))


## Gold run down from the ledge in one long drift against its foot, trodden down where it lies to sleep, with what was
## left of those who wanted it.
static func _hoard(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var fy: int = int(rm.fy)
	var gold: PackedInt32Array = b.ids(&"gold")      # theme-lint: ok (a block group of the theme, by its name)
	var vol: VoxelVolume = b.vol
	var r_out: float = float(DungeonSpace.ROOST_FLOOR) + 4.0
	var lo: float = r_out - 62.0
	var mid: float = -PI * 0.5 + (float(b.R.f()) - 0.5) * 0.2
	for dz: int in range(-DungeonSpace.ROOST_FLOOR - 20, -120):
		for dx: int in range(-190, 191):
			var d: float = sqrt(float(dx * dx + dz * dz))
			if d < lo or d > r_out + 16.0:
				continue
			var x: int = c.x + dx
			var z: int = c.y + dz
			var off: float = absf(wrapf(atan2(float(dz), float(dx)) - mid, -PI, PI)) / 0.62
			if off >= 1.0:
				continue
			var big: float = VoxelVolume.value_noise(float(x) / 41.0, float(z) / 41.0, 83)
			var small: float = VoxelVolume.value_noise(float(x) / 9.0, float(z) / 9.0, 89)
			var up: float = clampf((d - lo - 26.0 * big) / 46.0, 0.0, 1.0)
			var high: float = (6.0 + 46.0 * big) * up * (1.0 - off * off) + 5.0 * (small - 0.5)
			if d > float(DungeonSpace.ROOST_FLOOR) - 20.0:          # under the ledge no higher than a man can stand on it
				var head: int = 0
				while head < int(high) + 40 and b.air(x, fy + head, z):
					head += 1
				high = minf(high, float(head - 40))
			if high < 1.0:
				continue
			for y: int in range(fy, fy + int(high)):
				var free: bool = b.air(x, y, z)
				if not free:
					break
				vol.set_voxel(x, y, z, gold[int(VoxelVolume.hash3(x, y * 7 + z, 97) * float(gold.size())) % gold.size()])
	for k: int in 150:
		var a: float = mid + (float(b.R.f()) - 0.5) * 1.5
		var r: float = lo - 34.0 + 60.0 * float(b.R.f())
		b.put(c.x + int(cos(a) * r), fy, c.y + int(sin(a) * r), &"gold" if k % 4 != 0 else &"bone", int(b.R.i(0, 2)))      # theme-lint: ok (the same)
	(rm.props as Array).append(Rect2i(c.x - 170, c.y - DungeonSpace.ROOST_FLOOR, 340, 84))
	K.anchor(b, "hoard", Vector3(float(c.x), float(fy) + 14.0, float(c.y) - float(DungeonSpace.ROOST_FLOOR) + 26.0))


## Under the open roof things grow, and what the breath has swept is ash.
static func _ground(b: RefCounted, rm: Dictionary) -> void:
	var c: Vector2i = rm.c
	var fy: int = int(rm.fy)
	var burn: Array[Vector2] = []
	for i: int in 4:
		burn.append(Vector2(float(b.R.f()) * TAU, 60.0 + 150.0 * float(b.R.f())))
	for dz: int in range(-270, 271):
		for dx: int in range(-270, 271):
			var d: float = sqrt(float(dx * dx + dz * dz))
			if d > 270.0:
				continue
			var x: int = c.x + dx
			var z: int = c.y + dz
			var n: float = VoxelVolume.value_noise(float(x) / 17.0, float(z) / 17.0, 71)
			var g := &""
			var a: float = atan2(float(dz), float(dx))
			for s: Vector2 in burn:                     # fans of ash from where it stood to the wall
				var wide: float = 0.10 + 0.22 * clampf((d - s.y) / 120.0, 0.0, 1.0)
				if d > s.y and absf(wrapf(a - s.x, -PI, PI)) < wide * (0.6 + 0.8 * n):
					g = &"sash"
			if g == &"" and n + 0.35 * VoxelVolume.hash3(x, z, 73) > 0.45 + d / 330.0:
				g = &"dmoss"
			if g != &"" and b.solid(x, fy - 1, z) and b.air(x, fy, z):
				b.put(x, fy - 1, z, g)
	for k: int in 260:                                       # roots and moss hang from the edge of the hole
		var an: float = float(b.R.f()) * TAU
		var rr: float = HOLE + 4.0 + 16.0 * float(b.R.f())
		var hx: int = c.x + int(cos(an) * rr)
		var hz: int = c.y + int(sin(an) * rr)
		var top: int = K.ceiling(b, hx, hz, fy)
		if top < 0:
			continue
		var g2: StringName = &"hmoss" if k % 3 != 0 else &"root"
		for q: int in int(b.R.i(8, 34)):
			b.put(hx, top - 1 - q, hz, g2)
	K.anchor(b, "crater", Vector3(float(c.x), float(fy + 220), float(c.y)))       # (the light; ValleySiteDungeonFx draws the sky over it)
