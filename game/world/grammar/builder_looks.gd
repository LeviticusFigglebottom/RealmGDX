extends RefCounted
## What there is to look at in a trade's house that a builder raised whole (the walked town's smithy: M4StructureBuilder),
## for ValleyWorld.home_inside: the builder's own pieces and the spot its keeper stands at. Nothing is drawn here: the
## grown volume is only read. Runs on the craft workers.
##
## A look is [kind, "g", x, y, z] or, for the keeper, [.., dir x, dir z] with the way they face (the same rows as
## CottageInterior's), at a capsule's place (26 high, radius 4.5, steps of 4) reached from the front door.

const CAP_H := 26
const STEP := 4
const REACH := 16              # a piece is looked at from this near its place (voxels)
const KEEPER_OFF := 15         # the keeper keeps this far from the way in (0.9 m)
const DOOR_DEEP := 32          # the way in: 2 m behind the doorway


## `res`: the builder's result; `pieces`: [[kind, Vector2i where it stands]]; the keeper works at the first of them.
static func of(vol: VoxelVolume, res: Dictionary, pieces: Array) -> Array:
	var pal: VoxelPalette = res["palette"]
	var at := Vector3i(res["door_world_pos"])
	var n3 := Vector3i(res["door_facing"])
	var door := Vector2i(at.x, at.z)
	var n := Vector2i(n3.x, n3.z)
	var seen := reach(vol, pal, at.y, door - n * 7)
	var out: Array = []
	for i in pieces.size():
		var p: Vector2i = pieces[i][1]
		var spot := nearest(seen, p, REACH)
		if spot.x >= 0:
			out.append([String(pieces[i][0]), "g", spot.x, at.y, spot.y])
		if i == 0:
			var k := _keeper(seen, p, door, n)
			if k.x >= 0:
				var way := door - k
				var d := Vector2i(signi(way.x), 0) if absi(way.x) > absi(way.y) else Vector2i(0, signi(way.y))
				out.append(["keeper", "g", k.x, at.y, k.y, d.x, d.y])
	return out


## The capsule centres reached at floor `y` from beside `from`: {Vector2i: true}.
static func reach(vol: VoxelVolume, pal: VoxelPalette, y: int, from: Vector2i) -> Dictionary:
	var ents: Array = pal.get("_entries")
	var solid := PackedByteArray()
	solid.resize(256)
	for i in range(1, mini(256, ents.size())):
		solid[i] = 1 if float(ents[i][1]) <= 0.0 else 0
	var sz := vol.get_size()
	var open := PackedByteArray()
	open.resize(sz.x * sz.z)
	for z in sz.z:
		for x in sz.x:
			var ok := solid[vol.get_voxel(x, y - 1, z)] == 1
			for k in range(STEP, CAP_H):
				if not ok:
					break
				ok = solid[vol.get_voxel(x, y + k, z)] == 0
			open[x + z * sz.x] = 1 if ok else 0
	var stand := PackedByteArray()
	stand.resize(sz.x * sz.z)
	for z in range(4, sz.z - 4):
		for x in range(4, sz.x - 4):
			var ok2 := true
			for dz in range(-4, 5):
				for dx in range(-4, 5):
					if dx * dx + dz * dz <= 20 and open[x + dx + (z + dz) * sz.x] == 0:
						ok2 = false
						break
				if not ok2:
					break
			stand[x + z * sz.x] = 1 if ok2 else 0
	var seen := {}
	var q: Array[Vector2i] = []
	for dz in range(-8, 9):
		for dx in range(-8, 9):
			var s := from + Vector2i(dx, dz)
			if q.is_empty() and s.x >= 0 and s.y >= 0 and s.x < sz.x and s.y < sz.z and stand[s.x + s.y * sz.x] == 1:
				q.append(s)
				seen[s] = true
	var head := 0
	while head < q.size():
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p := q[head] + d
			if p.x >= 0 and p.y >= 0 and p.x < sz.x and p.y < sz.z and stand[p.x + p.y * sz.x] == 1 and not seen.has(p):
				seen[p] = true
				q.append(p)
		head += 1
	return seen


static func nearest(seen: Dictionary, at: Vector2i, within: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := within * within + 1
	for p: Vector2i in seen:
		var d := (p - at).length_squared()
		if d < bd or (d == bd and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			bd = d
			best = p
	return best


## Beside the piece at `piece`, out of the way in, the piece between them and the door where the room lets them.
static func _keeper(seen: Dictionary, piece: Vector2i, door: Vector2i, n: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bs := -INF
	for p: Vector2i in seen:
		var away := (p - piece).length()
		if away > 20.0 or strip_gap(p, door, n, 8) < KEEPER_OFF or (door - p).x * n.x + (door - p).y * n.y <= 0:
			continue
		var s := (p - door).length() - absf(away - 12.0) * 2.0
		if s > bs or (s == bs and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			bs = s
			best = p
	return best


## How far `p` stands from the way in (`half` to either side of the doorway's middle, DOOR_DEEP inward).
static func strip_gap(p: Vector2i, door: Vector2i, n: Vector2i, half: int) -> float:
	var r := p - door
	var deep := -(r.x * n.x + r.y * n.y)
	var side := absi(r.x * n.y - r.y * n.x)
	return Vector2(maxf(side - half, 0.0), maxf(maxf(deep - DOOR_DEEP, -deep), 0.0)).length()
