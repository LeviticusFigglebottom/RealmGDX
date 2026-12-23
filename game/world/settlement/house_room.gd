class_name HouseRoom
extends RefCounted
## How much room a grown building has inside, read back from its voxels and nothing else (SETTLEMENTS.md 22): the largest open
## square of floor under a roof that is reached from its front door, how wide the door is, and how wide the ways to what is
## used there are. A voxel is 1/16 m.

const HEAD := 27                 # air a body needs over the floor (CottageInterior.CAP_H, 26, and one)
const STEP := 5                  # a rise this small is floor


## The level one stands on just inside a door at `at`; `ground` is the terrain's own, where the building laid no floor (-1: none).
static func floor_at(vol: VoxelVolume, at: Vector3i, out_dir: Vector2i, ground := -1) -> int:
	var sz := vol.get_size()
	for k in range(6, 26, 2):
		var p := Vector2i(at.x, at.z) - out_dir * k
		if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.z:
			break
		for y in range(at.y + 5, maxi(at.y - 7, 1), -1):
			if vol.get_voxel(p.x, y, p.y) == 0 and (vol.get_voxel(p.x, y - 1, p.y) != 0 or y == ground):
				return y
	return -1


## The highest single rise on the way in, from the ground before the door to the floor behind it: voxels.
static func rise(vol: VoxelVolume, at: Vector3i, out_dir: Vector2i, fy: int, ground: int) -> int:
	var sz := vol.get_size()
	var on := ground
	var most := 0
	for q in range(56, -9, -1):
		var p := Vector2i(at.x, at.z) + out_dir * q
		var y := fy + 2 if q > 0 else fy + STEP
		var hit := ground
		if p.x >= 0 and p.y >= 0 and p.x < sz.x and p.y < sz.z:
			while y > ground and vol.get_voxel(p.x, y - 1, p.y) == 0:
				y -= 1
			hit = y
		most = maxi(most, hit - on)
		on = hit
	return most


## {clear, door, step, court, ways: [[kind, width]], room: cells reached}: voxels. `meta` is VoxelCraft.grow_structure's. `court` is
## the largest open square reached whether or not a roof is over it.
static func measure(vol: VoxelVolume, meta: Dictionary, solid: PackedByteArray) -> Dictionary:
	var at := Vector3i.ZERO
	var out_dir := Vector2i(0, 1)
	if meta.has("front_door"):
		var fd: Array = meta["front_door"]
		at = Vector3i(int(fd[0]), int(fd[1]), int(fd[2]))
	elif meta.has("door"):
		at = Vector3i(int(meta["door"][0]), int(meta["door"][1]), int(meta["door"][2]))
		if meta.has("door_n"):
			out_dir = Vector2i(int(meta["door_n"][0]), int(meta["door_n"][2]))
	else:
		return {}
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	# the floor's level inside: the first standing level a little way in
	var ground := int(meta.get("gy", -1))       # the overworld's ground is the floor where the builder's bare pad came out
	var fy := floor_at(vol, at, out_dir, ground)
	if fy < 0:
		return {}
	var open := PackedByteArray()
	open.resize(lay)
	var air := PackedByteArray()              # the same without a roof: the way through a thick wall lies open to the sky
	air.resize(lay)
	for z in sz.z:
		for x in sz.x:
			var i2 := x + sz.x * z
			var floor_y := -1
			for y2 in range(fy + STEP, fy - STEP - 1, -1):
				if y2 > 0 and solid[data[i2 + lay * y2]] == 0 and (y2 == ground or solid[data[i2 + lay * (y2 - 1)]] == 1):
					floor_y = y2
					break
			if floor_y < 0:
				continue
			var free := true
			for h in range(0, HEAD):
				if floor_y + h < sz.y and solid[data[i2 + lay * (floor_y + h)]] == 1:
					free = false
					break
			if not free:
				continue
			var roof := false
			for y3 in range(floor_y + HEAD, sz.y):
				if solid[data[i2 + lay * y3]] == 1:
					roof = true
					break
			open[i2] = 1 if roof else 0
			air[i2] = 1
	var size2 := Vector2i(sz.x, sz.z)
	var start := Vector2i(at.x, at.z) - out_dir * 8
	var door := 0
	for q in range(0, 8):                       # the narrowest of the way through the front wall
		var pd := Vector2i(at.x, at.z) - out_dir * q
		var side := Vector2i(out_dir.y, out_dir.x).abs()
		var wd := 1 if _on(air, size2, pd) else 0
		for s: int in [1, -1]:
			var e := 1
			while wd > 0 and e < 40 and _on(air, size2, pd + side * e * s):
				wd += 1
				e += 1
		if wd > 0:
			door = wd if door == 0 else mini(door, wd)
	var body := _cover(open, size2, start, 9)
	var yard := _cover(air, size2, start, 9)
	var clear := 0
	for n in range(80, 8, -2):
		if _largest(open, yard, size2, n):        # an inn's rooms are reached over its court
			clear = n
			break
	var court := clear
	for n2 in range(80, clear, -4):
		if _largest(air, yard, size2, n2):
			court = n2
			break
	var low := ground if ground >= 0 else int(meta.get("y0", fy))
	var up := rise(vol, at, out_dir, fy, low)
	if up > 4 and reached(vol, at, out_dir, fy, low):
		up = 4                                   # not straight in, but by a stair
	var ways: Array = []
	for u: Array in meta.get("uses", []):
		var best := 0
		for w in [20, 18, 16, 14, 12, 10]:
			var cov := _cover(open, size2, start, w)
			if (u[1] as Array).any(func(t: Array) -> bool: return _near(cov, size2, Vector2i(int(t[0]), int(t[1])), 9)):
				best = w
				break
		ways.append([u[0], best])
	return {"clear": clear, "door": door, "court": court, "step": up, "ways": ways, "room": body.count(1), "open": open, "body": body}


static func _on(g: PackedByteArray, sz: Vector2i, p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < sz.x and p.y < sz.y and g[p.x + sz.x * p.y] == 1


static func _near(g: PackedByteArray, sz: Vector2i, p: Vector2i, r: int) -> bool:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz <= r * r and _on(g, sz, p + Vector2i(dx, dz)):
				return true
	return false


static func _sums(g: PackedByteArray, sz: Vector2i) -> PackedInt32Array:
	var pre := PackedInt32Array()
	pre.resize((sz.x + 1) * (sz.y + 1))
	for z in sz.y:
		var row := 0
		for x in sz.x:
			row += g[x + sz.x * z]
			pre[(z + 1) * (sz.x + 1) + x + 1] = pre[z * (sz.x + 1) + x + 1] + row
	return pre


static func _full(pre: PackedInt32Array, sz: Vector2i, x: int, z: int, n: int) -> bool:
	if x < 0 or z < 0 or x + n > sz.x or z + n > sz.y:
		return false
	var w := sz.x + 1
	return pre[(z + n) * w + x + n] - pre[z * w + x + n] - pre[(z + n) * w + x] + pre[z * w + x] == n * n


## The floor a square of n voxels can be moved over from near `start`.
static func _cover(g: PackedByteArray, sz: Vector2i, start: Vector2i, n: int) -> PackedByteArray:
	var pre := _sums(g, sz)
	var out := PackedByteArray()
	out.resize(g.size())
	var seen := PackedByteArray()
	seen.resize(g.size())
	var q: Array[Vector2i] = []
	var bd := 1 << 30
	var first := Vector2i(-1, -1)
	for dz in range(-n - 10, 11):
		for dx in range(-n - 10, 11):
			var p := start + Vector2i(dx, dz)
			if _full(pre, sz, p.x, p.y, n):
				var d := absi(2 * dx + n) + absi(2 * dz + n)
				if d < bd:
					bd = d
					first = p
	if first.x < 0:
		return out
	q.append(first)
	seen[first.x + sz.x * first.y] = 1
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		for z in n:
			out[c.x + sz.x * (c.y + z)] = 1
			out[c.x + n - 1 + sz.x * (c.y + z)] = 1
		for x in n:
			out[c.x + x + sz.x * c.y] = 1
			out[c.x + x + sz.x * (c.y + n - 1)] = 1
		for d2: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + d2
			if _full(pre, sz, m.x, m.y, n) and seen[m.x + sz.x * m.y] == 0:
				seen[m.x + sz.x * m.y] = 1
				q.append(m)
	return out


static func _largest(g: PackedByteArray, near: PackedByteArray, sz: Vector2i, n: int) -> bool:
	var pre := _sums(g, sz)
	for z in range(0, sz.y - n + 1):
		for x in range(0, sz.x - n + 1):
			if near[x + n / 2 + sz.x * (z + n / 2)] == 1 and _full(pre, sz, x, z, n):
				return true
	return false


## Whether a body half a metre wide comes from the ground outside to the floor behind the door, no step over `most` voxels: for a
## door reached by a stair along the front or round a corner, which rise() does not see.
static func reached(vol: VoxelVolume, at: Vector3i, out_dir: Vector2i, fy: int, ground: int, most := 4) -> bool:
	var sz := vol.get_size()
	var free := func(x: int, z: int, y0: int, y1: int) -> bool:
		for y in range(y0, y1):
			if vol.get_voxel(x, y, z) != 0:
				return false
		return true
	var goal := Vector2i(at.x, at.z) - out_dir * 8
	var seen := {}
	var q: Array[Vector3i] = [Vector3i(goal.x, fy, goal.y)]       # from the floor down and out: a step down is a step up for one who comes
	seen[Vector2i(goal.x, goal.y) * 1000 + Vector2i(fy, 0)] = true
	var i := 0
	while i < q.size() and i < 40000:
		var c := q[i]
		i += 1
		if c.y <= ground and (c.x < 3 or c.z < 3 or c.x > sz.x - 4 or c.z > sz.z - 4):
			return true
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var x := c.x + d.x
			var z := c.z + d.y
			if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
				continue
			var y := mini(c.y + most, sz.y - 1)
			while y > maxi(c.y - most, ground) and vol.get_voxel(x, y - 1, z) == 0:
				y -= 1
			if y > ground and vol.get_voxel(x, y - 1, z) == 0 or y > c.y + most - 1 and vol.get_voxel(x, y, z) != 0:
				continue
			var k := Vector2i(x, z) * 1000 + Vector2i(y, 0)
			if seen.has(k) or not free.call(x, z, y, mini(y + HEAD, sz.y)):
				continue
			var fits := true
			for e: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
				var ex := x + e.x
				var ez := z + e.y
				if ex >= 0 and ez >= 0 and ex < sz.x and ez < sz.z and not free.call(ex, ez, y + most + 1, mini(y + HEAD, sz.y)):
					fits = false
					break
			if fits:
				seen[k] = true
				q.append(Vector3i(x, y, z))
	return false
