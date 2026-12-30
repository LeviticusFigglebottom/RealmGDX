extends RefCounted
## The living rock of a cave: one skin of small facets through the steps of its voxels, bedded and hollowed as the country's own rock is
## (RockBody's beds and joints, at a room's scale), damp where water runs, with dripstone under the roof. Only drawn: the voxels stay the
## body. The rock is read by the lattice cube of CUBE voxels; each cube the face runs through holds one corner of the skin, and never leaves
## it, so skin and body are never further apart than that. What stands out before the skin by more than a hand is left as voxels.
## Runs on a worker. Lengths are voxels, 1/16 m.

const RockBody := preload("res://world/nature/rock_body.gd")
const FineCraft := preload("res://world/grammar/fine_craft.gd")
const S := 1.0 / 16.0
const CUBE := 4
const ROCK := ["drock", "ddirt", "sbasalt", "silt", "sash", "dmoss", "seep", "dcobble", "dplaster"]      # what a cave's shell is mixed of
const HAND := 1.6                      # voxels
const KIND := 6.0                      # the shader's mark for living rock
const MEASURE := 2                     # RockBody's broken faces: the thinnest beds, the nearest joints ...
const SCALE := 5.0                     # ... built so many times too large and shrunk to a room
const CLEAR := 36                      # nothing hangs lower over a floor than this

var d: PackedByteArray
var sz: Vector3i
var _cls := PackedByteArray()          # voxel id -> 1 air, 2 rock, 4 anything else
var _tone: Array[Color] = []           # voxel id -> its colour
var _wet := PackedByteArray()
var _seed := 0
var _beds := PackedFloat32Array()      # where each bed ends, from the lowest
var _share := PackedFloat32Array()
var _tones := PackedFloat32Array()
var _jump := PackedFloat32Array()      # by the lattice's column: how far its joint block stands back, -1 not asked yet
var _wide := 0


## The skin of a level: {first column of a drawn piece: {arrays, cubes, gone: what it stands for (_stand_for)}}.
static func draw(built: Dictionary, off: Vector3, kept: Array[AABB]) -> Dictionary:
	var c := new()
	c.sz = (built["volume"] as VoxelVolume).get_size()
	c.d = (built["volume"] as VoxelVolume).get_data()
	c._seed = String(built.get("hash", "")).hash() & 0xffff
	c._read(built["pal"] as VoxelPalette)
	return c._skin(off, kept)


func _read(pal: VoxelPalette) -> void:
	_cls.resize(256)
	_cls.fill(4)
	_cls[0] = 1
	_wet.resize(256)
	_tone.resize(256)
	_tone.fill(Color(0.1, 0.1, 0.1))
	var entries: Array = pal.get("_entries")
	for g: Variant in pal.groups:
		var name := String(g)
		if name in ["root", "hmoss"]:                    # what hangs is drawn by itself (SiteShell)
			for id0: Variant in pal.groups[g]:
				_cls[int(id0)] = 1
		if not name in ROCK:
			continue
		var mean := Color(0.0, 0.0, 0.0)
		var ids: Variant = pal.groups[g]
		for id: Variant in ids:
			mean += ((entries[int(id)] as Array)[0] as Color) * (1.0 / float(ids.size()))
		for id2: Variant in ids:
			_cls[int(id2)] = 2
			_tone[int(id2)] = mean.lerp((entries[int(id2)] as Array)[0] as Color, 0.6)
			_wet[int(id2)] = 1 if name == "seep" else 0


func _skin(off: Vector3, kept: Array[AABB]) -> Dictionary:
	var nx := floori(sz.x / float(CUBE))
	var ny := floori(sz.y / float(CUBE))
	var nz := floori(sz.z / float(CUBE))
	var lay := sz.x * sz.z
	_wide = nx
	_jump.resize(nx * nz)
	_jump.fill(-1.0)
	_lay_beds()
	# the lattice's corners
	var node := PackedByteArray()
	node.resize(nx * ny * nz)
	var q := 0
	for j in ny:
		for k in nz:
			var at := CUBE * (sz.x * k + lay * j)
			for i in nx:
				node[q] = _cls[d[at]]
				at += CUBE
				q += 1
	var plain := PackedByteArray()                     # rows of nothing but rock
	plain.resize(ny * nz)
	for r in ny * nz:
		plain[r] = 1 if node.slice(r * nx, (r + 1) * nx).count(2) == nx else 0
	var mark := PackedInt32Array()                     # cube -> its corner of the skin
	mark.resize(node.size())
	mark.fill(-1)
	var place := PackedVector3Array()
	var tint := PackedColorArray()
	var cubes := PackedInt32Array()
	var sound := PackedByteArray()                     # 1: rock and air and nothing else
	var up := nx * nz
	for j in ny - 1:
		for k in nz - 1:
			var r0 := j * nz + k
			if plain[r0] == 1 and plain[r0 + 1] == 1 and plain[r0 + nz] == 1 and plain[r0 + nz + 1] == 1:
				continue
			for i in nx - 1:
				var n := r0 * nx + i
				var m := node[n] | node[n + 1] | node[n + nx] | node[n + nx + 1] | node[n + up] | node[n + up + 1] | node[n + up + nx] | node[n + up + nx + 1]
				if (m & 3) != 3:
					continue
				var lo := Vector3i(i, j, k) * CUBE
				var barred := false
				for b: AABB in kept:
					if b.intersects(AABB(Vector3(lo), Vector3.ONE * CUBE)):
						barred = true
						break
				if barred:
					continue
				mark[n] = place.size()
				cubes.append(n)
				_corner(lo, place, tint, sound)
	return _faces(off, node, mark, place, tint, cubes, sound, nx, ny, nz)


## The corner of the skin in one cube: where the face runs, how it lies, what colour the rock is there.
func _corner(lo: Vector3i, place: PackedVector3Array, tint: PackedColorArray, sound: PackedByteArray) -> void:
	var seen := 0                                      # which of the 27 are rock
	var lay := sz.x * sz.z
	var full := Vector3.ZERO
	var rock := 0
	var other := 0
	var tone := Color(0.0, 0.0, 0.0)
	var wet := 0
	for b in 3:
		for c in 3:
			var at := lo.x + sz.x * (lo.z + c * 2) + lay * (lo.y + b * 2)
			for a in 3:
				var id := d[at]
				var cl := _cls[id]
				if cl == 2:
					rock += 1
					seen |= 1 << (a + 3 * c + 9 * b)
					full += Vector3(a - 1, b - 1, c - 1)
					tone += _tone[id]
					wet += _wet[id]
				elif cl == 4:
					other += 1
				at += 2
	var n := -full
	n = n.normalized() if n.length_squared() > 0.01 else Vector3.UP
	var mid := Vector3(lo) + Vector3.ONE * (CUBE * 0.5)
	var p := mid + n * ((float(rock) / 27.0 - 0.5) * CUBE)
	if absf(n.y) > 0.85:                                # floors and flat roofs to the voxel
		var h := 0
		for c2: Vector2i in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3)]:
			for y in CUBE:
				h += 1 if _cls[d[lo.x + c2.x + sz.x * (lo.z + c2.y) + lay * (lo.y + y)]] == 2 else 0
		p = Vector3(mid.x, lo.y + (h / 4.0 if n.y > 0.0 else CUBE - h / 4.0), mid.z)
	var deep := 0.12
	var shade := 1.0
	if n.y < 0.6:                                      # beds, joints and hollows: a wall's and a roof's
		var got := _bedded(p, n)
		deep = 0.4 + 1.7 * got.x
		shade = lerpf(1.12, 0.66, got.x) * got.y
	p -= n * deep
	p = p.clamp(Vector3(lo) + Vector3.ONE * 0.05, Vector3(lo) + Vector3.ONE * (CUBE - 0.05))
	place.append(p)
	var proud := false                                 # rock that would stand out unseen before the skin
	if (absf(n.x) + absf(n.y) + absf(n.z)) * 2.0 + (mid - p).dot(n) > HAND:
		for q in 27:
			if (seen >> q) & 1 == 1 and (mid + Vector3(posmod(q, 3) - 1, floori(q / 9.0) - 1, posmod(floori(q / 3.0), 3) - 1) * 1.5 - p).dot(n) > HAND:
				proud = true
				break
	tone *= 1.0 / float(maxi(rock, 1))
	var run := VoxelVolume.value_noise((p.x + p.z) / 7.0, p.y / 70.0, 811)          # where water comes down
	var damp := maxf(smoothstep(0.62, 0.80, run) * (1.0 if n.y < 0.6 else 0.3), float(wet) / float(maxi(rock, 1)))
	shade *= lerpf(1.10, 0.62, clampf((float(rock) / 27.0 - 0.35) * 1.6, 0.0, 1.0)) * lerpf(1.0, 0.5, damp)       # dark in the hollows
	shade *= 0.86 + 0.28 * VoxelVolume.value_noise(p.x / 21.0 + p.y / 40.0, p.z / 21.0 - p.y / 33.0, 812)
	tint.append(Color(tone.r * shade, tone.g * shade, tone.b * shade, 0.16 + 0.5 * damp))
	sound.append(0 if other > 0 else (2 if proud else 1))


## How deep the rock is weathered out at `p` (0 the brow of a bed, 1 its hollow), and the bed's own tone. The country's beds and joints.
func _bedded(p: Vector3, n: Vector3) -> Vector2:
	var m := p * (S * SCALE)
	var rise := m.y - Vector2(m.x, m.z).dot(RockBody.DIP)
	var k := clampi(_beds.bsearch(rise), 1, _beds.size() - 1)
	var at := (rise - _beds[k - 1]) / maxf(_beds[k] - _beds[k - 1], 0.01)      # 0 its foot, 1 its brow
	var c := floori(p.x / float(CUBE)) + _wide * floori(p.z / float(CUBE))
	if _jump[c] < 0.0:
		var joint := RockBody._column(Vector2(m.x, m.z), RockBody.MASS_M[MEASURE], _seed)
		_jump[c] = VoxelVolume.hash3(joint.x, joint.y, _seed)
	var jump := _jump[c] * (1.0 if posmod(k, 2) == 0 else 0.4)
	var soft := (1.0 - smoothstep(0.15, 0.55, at)) * lerpf(0.9, 0.35, _share[k])
	return Vector2(clampf(soft * (1.0 - 0.6 * maxf(n.y, 0.0)) + jump * 0.45, 0.0, 1.0), _tones[k])


func _lay_beds() -> void:
	var low := -0.2 * float(sz.x + sz.z) * S * SCALE       # (the beds lean)
	var high := (0.2 * float(sz.x + sz.z) + float(sz.y)) * S * SCALE
	for k in range(floori(low / RockBody.RISE_M[MEASURE]) - 1, ceili(high / RockBody.RISE_M[MEASURE]) + 2):
		_beds.append(RockBody.bed_y(k, MEASURE, _seed))
		_share.append(RockBody.bed_share(k - 1, MEASURE, _seed))
		_tones.append(lerpf(0.88, 1.12, VoxelVolume.hash3(k, 5, _seed)))


func _faces(off: Vector3, node: PackedByteArray, mark: PackedInt32Array, place: PackedVector3Array, tint: PackedColorArray, cubes: PackedInt32Array, sound: PackedByteArray, nx: int, ny: int, nz: int) -> Dictionary:
	var up := nx * nz
	var bufs := {}
	var step: Array[int] = [1, up, nx]                 # along x, y, z
	var last := Vector2i(-1, -1)
	var idx := PackedInt32Array()                      # what is drawn of the piece in hand: corners by their number in `place`
	for ci in cubes.size():
		var n := cubes[ci]
		var here := node[n]
		if here == 4:
			continue
		var home := Vector2i(floori(place[ci].x / 128.0) * 128, floori(place[ci].z / 128.0) * 128)
		if home != last:
			if last.x >= 0:
				bufs[last] = idx
			idx = bufs.get(home, PackedInt32Array())
			last = home
		for ax in 3:
			if (here | node[n + step[ax]]) != 3:
				continue
			var a := step[posmod(ax + 1, 3)]
			var b := step[posmod(ax + 2, 3)]
			if n < a + b:
				continue
			var i1 := mark[n - a]
			var i2 := mark[n - a - b]
			var i3 := mark[n - b]
			if i1 < 0 or i2 < 0 or i3 < 0:
				continue
			if here != 2:
				var t := i1
				i1 = i3
				i3 = t
			# two facets, across the shorter way: a brow stays a brow (wound the engine's way, clockwise)
			if place[ci].distance_squared_to(place[i2]) <= place[i1].distance_squared_to(place[i3]):
				idx.append_array([ci, i2, i1, ci, i3, i2])
			else:
				idx.append_array([i1, i3, i2, i1, ci, i3])
	if last.x >= 0:
		bufs[last] = idx
	var out := {}
	for home2: Vector2i in bufs:
		out[home2] = {arrays = _piece(bufs[home2], place, tint, off), cubes = PackedInt32Array(), gone = PackedInt32Array()}
	_stand_for(out, mark, place, cubes, sound, nx, nz)
	return out


## The mesh of one piece. Corners are shared; every facet's own normal is the shader's work (kind 6), this one is for the lamps' first guess.
func _piece(idx: PackedInt32Array, place: PackedVector3Array, tint: PackedColorArray, off: Vector3) -> Array:
	var own := {}
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	ix.resize(idx.size())
	for t in range(0, idx.size(), 3):
		var fn := (place[idx[t + 2]] - place[idx[t]]).cross(place[idx[t + 1]] - place[idx[t]])
		for w in 3:
			var g := idx[t + w]
			var i: int = own.get(g, -1)
			if i < 0:
				i = v.size()
				own[g] = i
				v.append((place[g] + off) * S)
				ns.append(fn)
				cs.append(tint[g])
			else:
				ns[i] += fn
			ix[t + w] = i
	for i2 in ns.size():
		ns[i2] = ns[i2].normalized()
	var uv := PackedVector2Array()
	uv.resize(v.size())
	uv.fill(Vector2(FineCraft.GRAINED, KIND))
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


## What each piece leaves out while it is meshed: whole cubes (their first voxel's index), and single voxels where some rock stands out
## before the skin and stays.
func _stand_for(out: Dictionary, mark: PackedInt32Array, place: PackedVector3Array, cubes: PackedInt32Array, sound: PackedByteArray, nx: int, nz: int) -> void:
	var up := nx * nz
	var whole_of := {}                                 # (plain arrays: a packed one in a dictionary is handed out as a copy)
	var single_of := {}
	for ci in cubes.size():
		var n := cubes[ci]
		if sound[ci] == 0:
			continue
		var whole := true
		for s: int in [1, -1, nx, -nx, up, -up]:       # beside something built, or a kept wall, the skin has an edge: the voxels stay
			var m := n + s
			if m >= 0 and m < mark.size() and mark[m] >= 0 and sound[mark[m]] == 0:
				whole = false
				break
		if not whole:
			continue
		var lo := Vector3i(posmod(n, nx), floori(n / float(up)), posmod(floori(n / float(nx)), nz)) * CUBE
		var first := lo.x + sz.x * (lo.z + sz.z * lo.y)
		var single := PackedInt32Array()
		if sound[ci] == 2:
			single = _behind(lo, place[ci])
		for hz in range(floori((lo.z - 2) / 128.0), floori((lo.z + CUBE + 1) / 128.0) + 1):
			for hx in range(floori((lo.x - 2) / 128.0), floori((lo.x + CUBE + 1) / 128.0) + 1):
				var home := Vector2i(hx, hz) * 128
				if hx < 0 or hz < 0:
					continue
				if not whole_of.has(home):
					whole_of[home] = []
					single_of[home] = []
				if sound[ci] == 2:
					(single_of[home] as Array).append_array(single)
				else:
					(whole_of[home] as Array).append(first)
	for h: Vector2i in whole_of:
		if not out.has(h):
			out[h] = {arrays = []}
		out[h].cubes = PackedInt32Array(whole_of[h] as Array)
		out[h].gone = PackedInt32Array(single_of[h] as Array)


## The rock of a cube that does not stand out before its corner of the skin.
func _behind(lo: Vector3i, face: Vector3) -> PackedInt32Array:
	var out := PackedInt32Array()
	var full := Vector3.ZERO
	var cells: Array[Vector3i] = []
	for y in CUBE:
		for z in CUBE:
			for x in CUBE:
				if _cls[d[lo.x + x + sz.x * (lo.z + z + sz.z * (lo.y + y))]] == 2:
					cells.append(Vector3i(x, y, z))
					full += Vector3(x - 1.5, y - 1.5, z - 1.5)
	var lie := (-full).normalized()
	for c: Vector3i in cells:
		if (Vector3(lo + c) + Vector3.ONE * 0.5 - face).dot(lie) < HAND:
			out.append(lo.x + c.x + sz.x * (lo.z + c.z + sz.z * (lo.y + c.y)))
	return out
