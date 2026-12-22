class_name HouseRoom
extends RefCounted
## How much room a grown building has inside, read back from its voxels and nothing else (SETTLEMENTS.md 22): the largest open
## square of floor under a roof that is reached from its front door, how wide the door is, and how wide the ways to what is
## used there are. A voxel is 1/16 m.

const HEAD := 27                 # air a body needs over the floor (CottageInterior.CAP_H, 26, and one)
const STEP := 5                  # a rise this small is floor


## {clear, door, ways: [[kind, width]], room: cells reached}: voxels. `meta` is VoxelCraft.grow_structure's.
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
	var fy := -1
	for k in range(6, 26, 2):
		var p := Vector2i(at.x, at.z) - out_dir * k
		if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.z:
			break
		for y in range(at.y + 5, maxi(at.y - 7, 1), -1):
			var i := p.x + sz.x * p.y
			if solid[data[i + lay * (y - 1)]] == 1 and solid[data[i + lay * y]] == 0:
				fy = y
				break
		if fy >= 0:
			break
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
				if y2 > 0 and solid[data[i2 + lay * (y2 - 1)]] == 1 and solid[data[i2 + lay * y2]] == 0:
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
	var clear := 0
	for n in range(80, 8, -2):
		if _largest(open, body, size2, n):
			clear = n
			break
	var ways: Array = []
	for u: Array in meta.get("uses", []):
		var best := 0
		for w in [20, 18, 16, 14, 12, 10]:
			var cov := _cover(open, size2, start, w)
			if (u[1] as Array).any(func(t: Array) -> bool: return _near(cov, size2, Vector2i(int(t[0]), int(t[1])), 9)):
				best = w
				break
		ways.append([u[0], best])
	return {"clear": clear, "door": door, "ways": ways, "room": body.count(1), "open": open, "body": body}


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
