class_name DungeonLife
extends RefCounted
## The dungeon's slow life, laid on the finished stone: moss and roots hanging from damp ceilings
## (voxel.gdshader sways their tips in the draught), water seeping from cracks down the walls into
## puddles at their feet, drips falling from the ceiling, and where bats roost, flies gather and
## bugs live. It places voxels and anchors only; the scene brings them to life (DungeonAmbience,
## Critters).

const FY := DungeonBuilder.FY
const UY := DungeonUndercroft.UY
const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const HEADROOM := 30            # strands stop this far above the floor, clear of a standing face

var b: DungeonBuilder
var _wet: Dictionary = {}       # palette ids water, moss and roots take to: masonry, rock, earth
var _ground: Dictionary = {}    # palette ids a puddle can lie in: flags, cobbles, earth


func _init(builder: DungeonBuilder) -> void:
	b = builder
	for g: StringName in [&"dcobble", &"dmortar", &"drock", &"cstone", &"dflag", &"dstone", &"ddirt", &"dmoss", &"stain", &"dplaster"]:
		for id: int in b.pal.groups.get(g, []):
			_wet[id] = true
	for g: StringName in [&"dcobble", &"dmortar", &"dflag", &"ddirt", &"cstone", &"dstone", &"drock"]:
		for id: int in b.pal.groups.get(g, []):
			_ground[id] = true


func build() -> void:
	var c: Dictionary = DungeonChapel.CRYPT
	# The crypt: the wettest place in the dungeon. Moss off the vaults, roots through the joints,
	# water running down the walls.
	_drape(c.lo, c.hi, 0.03, &"hmoss", 12, 0, 11)
	_drape(c.lo, c.hi, 0.02, &"root", 10, 0, 12)
	_seeps(c.lo, c.hi, 6, 13)
	_puddles(c.lo, c.hi, 2, 14)
	# The chapel's drain channel and the old drains under the inn and the block.
	for z: Dictionary in [DungeonChapel.CHANNEL_N, DungeonUndercroft.DRAIN_A, DungeonUndercroft.DRAIN_B]:
		_drape(z.lo, z.hi, 0.03, &"hmoss", 8, 0, 21)
		_drape(z.lo, z.hi, 0.025, &"root", 8, 0, 22)
		_seeps(z.lo, z.hi, 5, 23)
		_puddles(z.lo, z.hi, 2, 24)
	var s: Dictionary = DungeonUndercroft.SERVICE
	_drape(s.lo, s.hi, 0.02, &"root", 4, 0, 31)
	_seeps(s.lo, s.hi, 2, 32)
	_puddles(s.lo, s.hi, 2, 33)
	# The entrance tunnel and the caved-in one: roots through the earth, the odd seep and puddle.
	for t: Dictionary in [DungeonBuilder.TUNNEL_A, DungeonBuilder.TUNNEL_B]:
		_drape(t.lo, t.hi, 0.02, &"root", 10, 0, 41)
		_seeps(t.lo, t.hi, 2, 42)
		_puddles(t.lo, t.hi, 2, 43)
	# The burrows are low: only short root tips, which brush a crouching head.
	_drape(Vector3i(384, FY, 366), Vector3i(432, FY + 24, 512), 0.08, &"root", 3, 12, 51)
	_drape(Vector3i(286, FY, 306), Vector3i(322, FY + 24, 362), 0.08, &"root", 3, 12, 52)
	# The hall: long tresses of moss round the daylight shaft (fed by the light), a little in the corners.
	var sh := DungeonBuilder.SHAFT
	_drape(Vector3i(sh.x - 40, FY + 100, sh.y - 34), Vector3i(sh.x + 30, FY + 168, sh.y + 30), 0.14, &"hmoss", 40, 0, 61)
	_drape(DungeonBuilder.HALL.lo + Vector3i(0, 100, 0), DungeonBuilder.HALL.hi, 0.012, &"hmoss", 16, 0, 62)
	_drape(DungeonBuilder.HALL.lo + Vector3i(0, 100, 0), DungeonBuilder.HALL.hi, 0.008, &"root", 22, 0, 63)
	# The gaol: water comes down the back wall of every other cell.
	for i in DungeonPrison.CELL_Z.size():
		var z0: int = DungeonPrison.CELL_Z[i]
		var west := Vector3i(DungeonPrison.WEST_X.x, FY, z0)
		var east := Vector3i(DungeonPrison.EAST_X.x, FY, z0)
		if i % 2 == 0:
			_seeps(west, west + Vector3i(DungeonPrison.WEST_X.y - DungeonPrison.WEST_X.x - 4, DungeonPrison.CELL_H, DungeonPrison.CELL_D), 1, 70 + i)
		else:
			_seeps(east + Vector3i(4, 0, 0), east + Vector3i(DungeonPrison.EAST_X.y - DungeonPrison.EAST_X.x, DungeonPrison.CELL_H, DungeonPrison.CELL_D), 1, 80 + i)
	_seeps(DungeonPrison.INTERRO.lo, DungeonPrison.INTERRO.hi, 1, 90)
	_roosts()
	_gatherings()


# ---------- hanging strands ----------

## Strands from the ceilings over [lo, hi): in clumps (a soft noise decides where), each a straight
## column so the shader can keep its root fixed and swing its tip. `min_clear` overrides HEADROOM in
## low crawls (0 = use HEADROOM).
func _drape(lo: Vector3i, hi: Vector3i, chance: float, group: StringName, max_len: int, min_clear: int, seed: int) -> void:
	var clear := HEADROOM if min_clear == 0 else min_clear
	for z in range(lo.z, hi.z):
		for x in range(lo.x, hi.x):
			var clump := smoothstep(0.4, 0.75, VoxelVolume.value_noise(x / 6.0, z / 6.0, seed))
			if VoxelVolume.hash3(x, z, seed) > chance * clump * 2.5:
				continue
			var top := _ceiling(x, z, lo.y, hi.y)
			if top < 0 or not _wet.has(b.volume.get_voxel(x, top, z)):
				continue
			if _strand_beside(x, top - 1, z):
				continue                                    # strands, not curtains: one column apart
			var floor_y := top - 1
			while floor_y > lo.y - 8 and not b.solid(x, floor_y, z):
				floor_y -= 1
			var room := top - 1 - floor_y
			var n := mini(max_len, room - clear)
			n = int(n * (0.35 + 0.65 * VoxelVolume.hash3(x, z, seed + 1)))
			if n < 2:
				continue
			for i in n:
				var tip := n - 1 - i
				var shade := 1 if i < 2 else (3 if tip == 0 and group == &"hmoss" else int(VoxelVolume.hash3(x, top - i, z) * 2.99))
				b.put(x, top - 1 - i, z, group, shade)


func _strand_beside(x: int, y: int, z: int) -> bool:
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var id := b.volume.get_voxel(x + d.x, y, z + d.y)
		if (b.pal.groups[&"hmoss"] as Array).has(id) or (b.pal.groups[&"root"] as Array).has(id):
			return true
	return false


## The lowest ceiling voxel over (x, z) inside [lo.y, hi.y]: solid with air under it.
func _ceiling(x: int, z: int, lo_y: int, hi_y: int) -> int:
	var y := hi_y
	while y > lo_y:
		if b.solid(x, y, z) and not b.solid(x, y - 1, z):
			return y
		y -= 1
	return -1


## The first air voxel over the floor at (x, z), searching up from lo_y (-1 if none).
func _floor_at(x: int, z: int, lo_y: int, hi_y: int) -> int:
	for y in range(lo_y - 4, hi_y):
		if b.solid(x, y - 1, z) and not b.solid(x, y, z):
			return y
	return -1


# ---------- water ----------

## `count` seeps on the stone walls of a zone: from a random spot in the room, walk to a wall.
func _seeps(lo: Vector3i, hi: Vector3i, count: int, seed: int) -> void:
	var made := 0
	for t in count * 40:
		if made >= count:
			return
		var x := lo.x + 2 + int(VoxelVolume.hash3(t, seed, 1) * (hi.x - lo.x - 4))
		var z := lo.z + 2 + int(VoxelVolume.hash3(t, seed, 2) * (hi.z - lo.z - 4))
		var dir := DIRS[int(VoxelVolume.hash3(t, seed, 3) * 3.99)]
		var fy := _floor_at(x, z, lo.y, hi.y)
		if fy < 0:
			continue
		var y := fy + 16 + int(VoxelVolume.hash3(t, seed, 4) * 14.0)
		if y >= hi.y or b.solid(x, y, z):
			continue
		var p := Vector3i(x, y, z)
		var steps := 0
		while steps < 60 and not b.solid(p.x + dir.x, p.y, p.z + dir.z):
			p += dir
			steps += 1
		var w := p + dir
		if steps >= 60 or not _wet.has(b.volume.get_voxel(w.x, w.y, w.z)):
			continue
		if _seep(w, -dir, seed * 31 + t):
			b.anchors.seeps.append(Vector3(w) + Vector3(-dir) + Vector3(0.5, 0.5, 0.5))
			made += 1


## A crack in the wall at `w` (n = out of the wall) with water running from it to the floor: the
## streak widens as it falls and wanders a little; a puddle gathers at its foot.
func _seep(w: Vector3i, n: Vector3i, seed: int) -> bool:
	var side := Vector3i(absi(n.z), 0, absi(n.x))
	var painted := 0
	# The crack: a short jagged split, a voxel wide, darker than the joints.
	var cx := 0
	for i in range(1, 7):
		cx += (1 if VoxelVolume.hash3(i, seed, 5) > 0.6 else (-1 if VoxelVolume.hash3(i, seed, 6) > 0.7 else 0))
		_paint(w + side * cx + Vector3i(0, i, 0), n, &"dark")
	var off := 0
	var y := w.y
	var foot := Vector3i(-1, -1, -1)
	while y > 1:
		var cur := Vector3i(w.x, y, w.z) + side * off
		var front := cur + n
		if b.solid(front.x, front.y, front.z) or not b.solid(cur.x, cur.y, cur.z):
			break
		var fell := w.y - y
		var width := 1 + (1 if fell > 6 else 0) + (1 if fell > 18 and VoxelVolume.hash3(y, seed, 7) > 0.4 else 0)
		for k in width:
			if _paint(cur + side * (k - width / 2), n, &"seep"):
				painted += 1
		if b.solid(front.x, front.y - 1, front.z):
			foot = front
			break
		if VoxelVolume.hash3(y, seed, 8) < 0.16:
			off += 1 if VoxelVolume.hash3(y, seed, 9) > 0.5 else -1
		y -= 1
	if foot.y < 0 or painted < 6:
		return painted > 0
	_puddle(foot + n * 2, Vector2(3.0 + VoxelVolume.hash3(seed, 1, 1) * 2.5, 2.5 + VoxelVolume.hash3(seed, 2, 2) * 2.0), seed)
	return true


## Paints a wall voxel (solid, wet-taking, with air in front of it).
func _paint(p: Vector3i, n: Vector3i, group: StringName) -> bool:
	if not _wet.has(b.volume.get_voxel(p.x, p.y, p.z)) or b.solid(p.x + n.x, p.y + n.y, p.z + n.z):
		return false
	b.put(p.x, p.y, p.z, group)
	return true


## `count` puddles in the low, flat parts of a zone's floor, each under a drip.
func _puddles(lo: Vector3i, hi: Vector3i, count: int, seed: int) -> void:
	var made := 0
	for t in count * 30:
		if made >= count:
			return
		var x := lo.x + 4 + int(VoxelVolume.hash3(t, seed, 11) * (hi.x - lo.x - 8))
		var z := lo.z + 4 + int(VoxelVolume.hash3(t, seed, 12) * (hi.z - lo.z - 8))
		var fy := _floor_at(x, z, lo.y, hi.y)
		if fy < 0:
			continue
		var c := Vector3i(x, fy, z)
		if _puddle(c, Vector2(3.5 + VoxelVolume.hash3(t, seed, 13) * 4.0, 3.0 + VoxelVolume.hash3(t, seed, 14) * 3.0), seed + t):
			_drip(c)
			made += 1


## A shallow puddle: the floor's top voxel becomes water over a ragged oval, where the floor is flat
## stone or earth. c = the air voxel on the floor at its middle. False if too little of it fits.
func _puddle(c: Vector3i, r: Vector2, seed: int) -> bool:
	var cells: Array[Vector2i] = []
	for dz in range(-ceili(r.y) - 1, ceili(r.y) + 2):
		for dx in range(-ceili(r.x) - 1, ceili(r.x) + 2):
			var q := Vector2(dx / r.x, dz / r.y).length() + (VoxelVolume.value_noise((c.x + dx) / 3.0, (c.z + dz) / 3.0, seed) - 0.5) * 0.7
			if q > 1.0:
				continue
			var x := c.x + dx
			var z := c.z + dz
			if b.solid(x, c.y, z) or not b.solid(x, c.y - 2, z) or not _ground.has(b.volume.get_voxel(x, c.y - 1, z)):
				continue
			cells.append(Vector2i(x, z))
	if cells.size() < 6:
		return false
	for cell in cells:
		b.liquid(cell.x, c.y - 1, cell.y)
	return true


## A drip: water gathering on the ceiling over c and falling to it every few seconds.
func _drip(c: Vector3i) -> void:
	var y := c.y
	while y < c.y + 160 and not b.solid(c.x, y, c.z):
		y += 1
	if y >= c.y + 160:
		return
	b.put(c.x, y, c.z, &"seep")   # the wet spot it falls from
	b.anchors.drips.append({top = Vector3(c.x + 0.5, y, c.z + 0.5), bottom = c.y - 0.2})


# ---------- creatures' places ----------

## Bat roosts: spots on the ceiling high over the chapel nave and the hall's north-west corner.
func _roosts() -> void:
	var n: Dictionary = DungeonChapel.NAVE
	_roost(Vector3i((n.lo as Vector3i).x + 4, FY + 100, (n.lo as Vector3i).z + 6), Vector3i((n.lo as Vector3i).x + 70, (n.hi as Vector3i).y + 4, (n.hi as Vector3i).z - 6), n.lo, n.hi, 9, 101)
	var h: Dictionary = DungeonBuilder.HALL
	_roost(Vector3i((h.lo as Vector3i).x + 6, FY + 130, (h.lo as Vector3i).z + 6), Vector3i((h.lo as Vector3i).x + 60, (h.hi as Vector3i).y + 4, (h.lo as Vector3i).z + 50), h.lo, h.hi, 12, 102)


func _roost(lo: Vector3i, hi: Vector3i, fly_lo: Vector3i, fly_hi: Vector3i, count: int, seed: int) -> void:
	var spots: Array[Vector3] = []
	for t in count * 12:
		if spots.size() >= count:
			break
		var x := lo.x + int(VoxelVolume.hash3(t, seed, 1) * (hi.x - lo.x))
		var z := lo.z + int(VoxelVolume.hash3(t, seed, 2) * (hi.z - lo.z))
		var top := _ceiling(x, z, lo.y, hi.y)
		if top < 0:
			continue
		spots.append(Vector3(x + 0.5, top, z + 0.5))
	b.anchors.roosts.append({spots = spots, lo = Vector3(fly_lo) + Vector3(8, 40, 8), hi = Vector3(fly_hi) - Vector3(8, 6, 8)})


## Where flies hang in the air and where beetles and roaches live (centre, radius, kinds).
func _gatherings() -> void:
	var mid := DungeonChapel.MID
	for p: Vector3 in [Vector3(212, UY + 12, mid), Vector3(244, UY + 9, 25), Vector3(228, UY + 6, mid + 4),
			Vector3(323, DungeonUndercroft.CELLAR.hi.y - 10, DungeonUndercroft.CELLAR.hi.z - 3)]:
		b.anchors.flies.append(p)
	for g: Array in [
			[Vector3(260, UY, 40), 40.0, [&"roach", &"beetle"], 18],     # the crypt
			[Vector3(300, UY, 200), 30.0, [&"roach"], 8],                # the chapel channel
			[Vector3(420, UY, 360), 40.0, [&"roach"], 10],               # drain A
			[Vector3(516, UY, 520), 40.0, [&"roach", &"beetle"], 10],    # drain B
			[Vector3(456, FY, 420), 24.0, [&"roach"], 6],                # the gaol's west cells
			[Vector3(572, FY, 516), 24.0, [&"roach"], 6],                # and east
			[Vector3(300, DungeonUndercroft.UY, 500), 22.0, [&"roach"], 6],   # the cellar's larder corner
			[Vector3(405, FY, 440), 30.0, [&"beetle"], 8],               # the escape burrow
			[Vector3(70, FY, 264), 40.0, [&"beetle"], 8]]:               # the entrance tunnel
		b.anchors.bugs.append({centre = g[0], radius = g[1], kinds = g[2], count = g[3]})
