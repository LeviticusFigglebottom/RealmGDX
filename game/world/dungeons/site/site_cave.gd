extends RefCounted
## The living rock of a cave: one skin of small facets through the steps of its voxels, bedded and hollowed as the country's own rock is
## (RockBody's beds and joints, at a room's scale), damp where water runs, with dripstone under the roof. Only drawn: the voxels stay the
## body. The rock is read by the lattice cube of CUBE voxels; each cube the face runs through holds one corner of the skin, and never leaves
## it, so skin and body are never further apart than that. Where some rock stands out by more than a hand the skin comes forward to it.
## Runs on a worker. Lengths are voxels, 1/16 m.

const RockBody := preload("res://world/nature/rock_body.gd")
const FineCraft := preload("res://world/grammar/fine_craft.gd")
const S := 1.0 / 16.0
const CUBE := 4
const ROCK := ["drock", "ddirt", "sbasalt", "silt", "sash", "dmoss", "seep", "dcobble", "dplaster"]      # what a cave's shell is mixed of
const HAND := 1.6                      # voxels
const DEEP := 2.1                      # a bed's hollow behind its brow
const EVEN := 3                        # how often the skin is drawn smooth before its beds are cut
const EVEN_ROOF := 9                   # ... and a roof, whose many small lumps would each catch the lamp another way
const KIND := 6.0                      # the shader's mark for living rock
const GAP := 2                         # ... corners of the lattice: a notch of half a metre
const MEASURE := 0                     # RockBody's crag: strong beds, and ledges between them ...
const SCALE := 4.0                     # ... built so many times too large and shrunk to a room
const CLEAR := 36                      # nothing hangs lower over a floor than this

var d: PackedByteArray
var sz: Vector3i
var _cls := PackedByteArray()          # voxel id -> 1 air, 2 rock, 4 anything else
var _tone: Array[Color] = []           # voxel id -> its colour
var _wet := PackedByteArray()
var _chalk := {}                       # the voxels of a scratch, and the rock put for them
var _plain := 0
var _seed := 0
var _place := PackedVector3Array()     # cube by cube: its corner of the skin, how the face lies, how full it is, its colour
var _lie := PackedVector3Array()
var _share_of := PackedFloat32Array()
var _tint := PackedColorArray()
var _open := PackedByteArray()         # by the lattice's column: how open the floor lies, whether water stands
var _pool := PackedByteArray()
var foot: Array = []                   # places for what lies and hangs (SiteShell draws it): the wall's foot, the open floor, [the roof, how far down]
var floor_: Array = []
var roof: Array = []
var _beds := PackedFloat32Array()      # where each bed ends, from the lowest
var _share := PackedFloat32Array()
var _tones := PackedFloat32Array()
var _jump := PackedFloat32Array()      # by the lattice's column: how far its joint block stands back, -1 not asked yet
var _wide := 0
var _column := PackedInt32Array()
var _block := PackedInt32Array()       # corner by corner: the block of rock it belongs to, -1 on a floor; which bed and how high in it
var _rise := PackedFloat32Array()
var _gravel := PackedFloat32Array()
var _first := PackedVector3Array()      # where the body's own face runs through each cube
var _mass: Array[Color] = []           # block by block its colour: one stone, one tone
var ledge: Array = []                  # where broken stone lies on a ledge: [place, corner]
var only: Array[AABB] = []             # where the skin is wanted; empty: everywhere
var cold := false                      # frozen: no brown earth, frost on what lies up


## The skin of a level: {first column of a drawn piece: {arrays, cubes: what it stands for (_stand_for)}}.
static func draw(built: Dictionary, off: Vector3, kept: Array[AABB], hand: RefCounted = null) -> Dictionary:
	var c: RefCounted = hand if is_instance_valid(hand) else new()
	c.sz = (built["volume"] as VoxelVolume).get_size()
	c.d = (built["volume"] as VoxelVolume).get_data()
	c._seed = String(built.get("hash", "")).hash() & 0xffff
	c.cold = String(built.get("kind", "")) == "ice_cavern" or String(built.get("style", "")) == "drift"
	c._read(built["pal"] as VoxelPalette)
	c._under_marks(built)
	if (c.only as Array).is_empty():
		c._crumbs(built["pal"] as VoxelPalette, kept)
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
		if name == "chalk":
			for id3: Variant in pal.groups[g]:
				_chalk[int(id3)] = true
		if not name in ROCK:
			continue
		var mean := Color(0.0, 0.0, 0.0)
		var ids: Variant = pal.groups[g]
		for id: Variant in ids:
			mean += ((entries[int(id)] as Array)[0] as Color) * (1.0 / float(ids.size()))
		for id2: Variant in ids:
			_cls[int(id2)] = 2
			if _plain == 0 or name == "drock":
				_plain = int(id2)
			_tone[int(id2)] = mean.lerp((entries[int(id2)] as Array)[0] as Color, 0.6)
			_wet[int(id2)] = 1 if name == "seep" else 0
			if cold and name in ["ddirt", "silt", "dmoss", "dcobble", "dplaster"]:
				var l := 0.28 + 0.6 * _tone[int(id2)].get_luminance()
				_tone[int(id2)] = Color(l * 0.86, l * 0.97, l * 1.08)      # theme-lint: ok (frozen earth, no skin)


## The scratches that tell of a secret are drawn as scratches (SiteShell): the rock under them is rock.
func _under_marks(built: Dictionary) -> void:
	for q: Dictionary in built.get("keep_wall", []):
		if String(q["what"]) != "tell":
			continue
		var lo := (q["lo"] as Vector3i).max(Vector3i.ZERO)
		var hi := (q["hi"] as Vector3i).min(sz)
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				for x in range(lo.x, hi.x):
					var i := x + sz.x * (z + sz.z * y)
					if _chalk.has(d[i]):
						d[i] = _plain


## Lone voxels of laid stone in the living rock, left from the mixing of its stuffs, are rock.
func _crumbs(pal: VoxelPalette, kept: Array[AABB]) -> void:
	var lay := sz.x * sz.z
	var steps: Array[int] = [1, -1, sz.x, -sz.x, lay, -lay]
	for g: String in ["dflag", "dmortar", "sice"]:
		for id: Variant in pal.groups.get(g, []):
			var i := d.find(int(id))
			while i >= 0:
				var same := 0
				var rock := 0
				for s: int in steps:
					if i + s >= 0 and i + s < d.size():
						same += 1 if _cls[d[i + s]] == 4 else 0
						rock += 1 if _cls[d[i + s]] == 2 else 0
				if same < 3 and rock > 0:
					var p := Vector3(posmod(i, sz.x), floori(i / float(lay)), floori(posmod(i, lay) / float(sz.x))) + Vector3.ONE * 0.5
					var free := true
					for b: AABB in kept:
						free = free and not b.has_point(p)
					if free:
						d[i] = _plain
				i = d.find(int(id), i + 1)


func _skin(off: Vector3, kept: Array[AABB]) -> Dictionary:
	var nx := floori(sz.x / float(CUBE))
	var ny := floori(sz.y / float(CUBE))
	var nz := floori(sz.z / float(CUBE))
	var lay := sz.x * sz.z
	_wide = nx
	_jump.resize(nx * nz)
	_jump.fill(-1.0)
	_column.resize(nx * nz)
	_lay_beds()
	# the lattice's corners
	var node := PackedByteArray()
	node.resize(nx * ny * nz)
	var q := 0
	var want := PackedByteArray()                      # rows of the lattice that are asked for at all
	want.resize(ny * nz)
	want.fill(1 if only.is_empty() else 0)
	for o8: AABB in only:
		for j8 in range(maxi(0, floori(o8.position.y / CUBE) - 3), mini(ny, ceili(o8.end.y / CUBE) + 4)):
			for k8 in range(maxi(0, floori(o8.position.z / CUBE) - 3), mini(nz, ceili(o8.end.z / CUBE) + 4)):
				want[j8 * nz + k8] = 1
	for j in ny:
		for k in nz:
			if want[j * nz + k] == 0:
				q += nx
				continue
			var at := CUBE * (sz.x * k + lay * j)
			for i in nx:
				node[q] = _cls[d[at]]
				at += CUBE
				q += 1
	var filled := _close(node, kept, nx, ny, nz)
	var plain := PackedByteArray()                     # rows of nothing but rock
	plain.resize(ny * nz)
	for r in ny * nz:
		plain[r] = 1 if node.slice(r * nx, (r + 1) * nx).count(2) == nx else 0
	var mark := PackedInt32Array()                     # cube -> its corner of the skin
	mark.resize(node.size())
	mark.fill(-1)
	var cubes := PackedInt32Array()
	var sound := PackedByteArray()                     # 0: the voxels stay as well, something built joins the rock here
	var up := nx * nz
	for j in ny - 1:
		for k in nz - 1:
			var r0 := j * nz + k
			if want[r0] == 0:
				continue
			if plain[r0] == 1 and plain[r0 + 1] == 1 and plain[r0 + nz] == 1 and plain[r0 + nz + 1] == 1:
				continue
			for i in nx - 1:
				var n := r0 * nx + i
				var m := node[n] | node[n + 1] | node[n + nx] | node[n + nx + 1] | node[n + up] | node[n + up + 1] | node[n + up + nx] | node[n + up + nx + 1]
				if (m & 3) != 3:
					continue
				var lo := Vector3i(i, j, k) * CUBE
				var firm := 0 if (m & 4) != 0 else 1
				if not only.is_empty():
					var here := 0                      # 2: well inside, 1: at the rim, where the voxels stay under it
					for o9: AABB in only:
						var c9 := Vector3(lo) + Vector3.ONE * 2.0
						here = maxi(here, (2 if o9.grow(-CUBE).has_point(c9) else 1) if o9.has_point(c9) else 0)
					if here == 0:
						continue
					firm = mini(firm, here - 1)
				for b: AABB in kept:
					if b.intersects(AABB(Vector3(lo), Vector3.ONE * CUBE)):
						firm = 0
						break
				mark[n] = _place.size()
				cubes.append(n)
				sound.append(firm)
				var fat := filled[n] | filled[n + 1] | filled[n + nx] | filled[n + nx + 1] | filled[n + up] | filled[n + up + 1] | filled[n + up + nx] | filled[n + up + nx + 1]
				_gather(lo, PackedByteArray([node[n], node[n + 1], node[n + nx], node[n + nx + 1], node[n + up], node[n + up + 1], node[n + up + nx], node[n + up + nx + 1]]) if fat != 0 else PackedByteArray())
	_first = _place.duplicate()
	_smooth(mark, cubes, [1, -1, nx, -nx, up, -up])
	_ground(mark, cubes, nx, nz)
	_blocks(cubes)
	for ci in cubes.size():
		_carve(ci, Vector3(posmod(cubes[ci], nx), floori(cubes[ci] / float(up)), posmod(floori(cubes[ci] / float(nx)), nz)) * CUBE)
	return _faces(off, node, mark, cubes, sound, nx, nz)


## Closes the notches between the steps: a gap no wider than GAP corners with rock on both its sides, across, along or up. No body gets
## into one so narrow, and rock drawn over it takes nothing away. Not where something is kept or stands. Returns which corners were filled.
func _close(node: PackedByteArray, kept: Array[AABB], nx: int, ny: int, nz: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(node.size())
	var up := nx * nz
	var was := node.duplicate()                        # (true rock on both sides, not what another way has filled)
	for step: int in [nx, 1, up]:
		var q := was.find(2)
		while q >= 0:                                    # from each rock corner whose next is air: is there rock again soon
			var a := q + step
			if a < was.size() and was[a] == 1:
				for g in range(1, GAP + 1):
					var e := a + step * g
					if e >= was.size() or was[e] == 4:
						break
					if was[e] == 2:
						for h in g:
							var m := a + step * h
							if _may_fill(m, was, kept, nx, nz):
								node[m] = 2
								out[m] = 1
						break
			q = was.find(2, q + 1)
	return out


func _may_fill(m: int, was: PackedByteArray, kept: Array[AABB], nx: int, nz: int) -> bool:
	var up := nx * nz
	for o: int in [1, -1, nx, -nx, up, -up]:
		if m + o < 0 or m + o >= was.size() or was[m + o] == 4:
			return false
	var p := Vector3(posmod(m, nx), floori(m / float(up)), posmod(floori(m / float(nx)), nz)) * CUBE
	for b: AABB in kept:
		if b.grow(CUBE).has_point(p):
			return false
	return true


## One cube: where the face runs through it, how it lies, what colour the rock is there.
func _gather(lo: Vector3i, corners: PackedByteArray) -> void:
	var lay := sz.x * sz.z
	var full := Vector3.ZERO
	var rock := 0
	var tone := Color(0.0, 0.0, 0.0)
	var wet := 0
	for b in 3:
		for c in 3:
			var at := lo.x + sz.x * (lo.z + c * 2) + lay * (lo.y + b * 2)
			for a in 3:
				var id := d[at]
				if _cls[id] == 2:
					rock += 1
					full += Vector3(a - 1, b - 1, c - 1)
					tone += _tone[id]
					wet += _wet[id]
				at += 2
	if not corners.is_empty():                         # in a filled notch the voxels are no guide: the corners are
		full = Vector3.ZERO
		var many := 0
		for k in 8:
			if corners[k] == 2:
				many += 1
				full += Vector3((k & 1) * 2 - 1, (k >> 2) * 2 - 1, ((k >> 1) & 1) * 2 - 1)
		if rock == 0:
			tone = _tone[_plain]
			rock = 1
		rock = maxi(rock, 1)
		tone *= 27.0 * many / 8.0 / float(rock)
		wet = 0
		rock = roundi(27.0 * many / 8.0)
	var n := -full
	n = n.normalized() if n.length_squared() > 0.01 else Vector3.UP
	var mid := Vector3(lo) + Vector3.ONE * (CUBE * 0.5)
	var p := mid + n * ((float(rock) / 27.0 - 0.5) * CUBE)
	if absf(n.y) > 0.85:                                # floors and flat roofs to the voxel
		var h := 0
		for c2: Vector2i in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3)]:
			var high := 0
			for y in CUBE:
				high += 1 if _cls[d[lo.x + c2.x + sz.x * (lo.z + c2.y) + lay * (lo.y + y)]] == 2 else 0
			h = maxi(h, high)
		p = Vector3(mid.x, lo.y + (h if n.y > 0.0 else CUBE - h), mid.z)
	_place.append(p)
	_lie.append(n)
	_share_of.append(float(rock) / 27.0)
	tone *= 1.0 / float(maxi(rock, 1))
	tone.a = float(wet) / float(maxi(rock, 1))
	_tint.append(tone)


## Draws the skin smooth: what is left of the voxels' steps and lumps goes, the wall's own run stays. Floors keep their height.
func _smooth(mark: PackedInt32Array, cubes: PackedInt32Array, near: Array) -> void:
	for pass_ in EVEN_ROOF:
		var was := _place.duplicate()
		var lay := _lie.duplicate()
		for ci in cubes.size():
			if lay[ci].y > 0.85 or (pass_ >= EVEN and lay[ci].y > -0.5):
				continue
			var n := cubes[ci]
			var sum := Vector3.ZERO
			var way := lay[ci]
			var many := 0
			for s: int in near:
				var m := n + s
				if m < 0 or m >= mark.size() or mark[m] < 0:
					continue
				sum += was[mark[m]]
				way += lay[mark[m]]
				many += 1
			if many > 2:
				# (only across the face: along it the net keeps its even cubes)
				_place[ci] = was[ci] + lay[ci] * ((sum / float(many) - was[ci]).dot(lay[ci]) * 0.75)
				_lie[ci] = way.normalized() if way.length_squared() > 0.01 else lay[ci]


## The floor of the cave: how open it lies (0 at a wall, 1 well out), where the wall's foot is, what hangs over it, where water stands.
func _ground(mark: PackedInt32Array, cubes: PackedInt32Array, nx: int, nz: int) -> void:
	_open.resize(nx * nz)
	_pool.resize(nx * nz)
	var level := PackedByteArray()
	level.resize(nx * nz)
	for ci in cubes.size():
		if _lie[ci].y > 0.85:
			level[posmod(cubes[ci], nx * nz)] = 1
	for c in range(3 * nx + 3, nx * nz - 3 * nx - 3):
		if level[c] == 1:
			_open[c] = level[c - 1] + level[c + 1] + level[c - nx] + level[c + nx] + level[c - 3] + level[c + 3] + level[c - 3 * nx] + level[c + 3 * nx]
	for ci2 in cubes.size():
		var n := _lie[ci2]
		var p := _place[ci2]
		var i := posmod(cubes[ci2], nx)
		var k := posmod(floori(cubes[ci2] / float(nx)), nz)
		if n.y < -0.6:                                  # few and large: one try in every square of a stride and a half
			if posmod(i, 6) == int(VoxelVolume.hash3(floori(i / 6.0), floori(k / 6.0), _seed + 3) * 5.99) and posmod(k, 6) == int(VoxelVolume.hash3(floori(i / 6.0), floori(k / 6.0), _seed + 4) * 5.99):
				var free := _free_under(p)
				if VoxelVolume.hash3(i, k, _seed + 5) < 0.30 and VoxelVolume.value_noise(i / 9.0, k / 9.0, _seed + 8) > 0.58 and free > CLEAR + 9:
					roof.append([p, float(free - CLEAR), ci2])
					var c := i + k * nx
					if VoxelVolume.hash3(i, k, _seed + 6) < 0.6:
						for oz in range(-3, 4):
							for ox in range(-3, 4):
								var o := c + ox + oz * nx
								var far := Vector2(ox * lerpf(0.7, 1.3, VoxelVolume.hash3(i, k, 7)), oz).length() + VoxelVolume.hash3(o, 1, _seed) * 0.8
								if o >= 0 and o < _pool.size() and far < 3.2:
									_pool[o] = maxi(_pool[o], int(255.0 * clampf(3.2 - far, 0.0, 1.0)))
		elif n.y > 0.85:
			var out := _open[i + k * nx]
			if out < 6 and out > 0:
				foot.append([p, ci2])
			elif VoxelVolume.hash3(i, k, _seed + 9) < 0.5 and VoxelVolume.value_noise(i / 5.0, k / 5.0, _seed + 10) > 0.74:
				floor_.append([p, ci2])


func _free_under(p: Vector3) -> int:
	var at := int(p.x) + sz.x * int(p.z)
	var y := int(p.y) - 3
	var n := 0
	while y > 0 and _cls[d[at + sz.x * sz.z * y]] == 1:
		y -= 1
		n += 1
	return n


## Cuts the beds, joints and hollows into one corner, and gives it its colour.
func _carve(ci: int, lo: Vector3) -> void:
	var n := _lie[ci]
	var p := _place[ci]
	var c := int(lo.x / CUBE) + _wide * int(lo.z / CUBE)
	var tone := _tint[ci]
	var damp := tone.a
	var shade := 1.0
	if n.y > 0.75:
		# trodden bare and pale where one goes, dark grit toward the walls, black where water stands
		var path := (1.0 - smoothstep(0.075, 0.09, absf(VoxelVolume.value_noise(p.x / 62.0, p.z / 62.0, _seed + 21) - 0.5))) * clampf((_open[c] - 5.0) / 3.0, 0.0, 1.0)
		var grit := VoxelVolume.value_noise(p.x / 9.0, p.z / 9.0, 22) - 0.5
		shade = 0.62 + 0.42 * VoxelVolume.value_noise(p.x / 27.0, p.z / 27.0, 23) + 0.5 * grit * (1.0 - path) + 0.45 * path
		shade *= lerpf(0.72, 1.0, clampf(_open[c] / 7.0, 0.0, 1.0))
		p.y -= 0.12 + 0.5 * maxf(0.0, grit) * (1.0 - path)
		var water := _pool[c] / 255.0
		damp = maxf(damp, water)
		p.y = lerpf(p.y, _place[ci].y - 0.35, water)
	else:
		var got := _bedded(p, n)
		p -= n * (0.2 + DEEP * clampf(got.x, 0.0, 1.0))
		tone = _mass[_block[ci]] if _block[ci] >= 0 else tone
		shade = got.y * lerpf(0.90, 1.10, VoxelVolume.hash3(_block[ci], 3, _seed))
		var run := VoxelVolume.value_noise((p.x + p.z) / 7.0, p.y / 70.0, 811)      # where water comes down
		damp = maxf(damp, smoothstep(0.70, 0.80, run))
		var out := (p - _first[ci]).dot(n)             # never further from the body's face than a hand, before it or behind
		p += n * (clampf(out, -HAND, HAND) - out)
	if cold and n.y > 0.3:                             # frost on whatever lies up
		var rime := smoothstep(0.3, 0.8, n.y) * (0.35 + 0.5 * VoxelVolume.value_noise(p.x / 11.0, p.z / 11.0, 24))
		tone = tone.lerp(Color(0.72, 0.80, 0.88), rime)      # theme-lint: ok (rime, no skin)
		shade = lerpf(shade, 1.0, rime)
	_place[ci] = p.clamp(lo + Vector3.ONE * 0.05, lo + Vector3.ONE * (CUBE - 0.05))
	_rise[ci] = _rise_at(_place[ci])
	_tint[ci] = Color(tone.r * shade, tone.g * shade, tone.b * shade, 0.16 + 0.5 * damp)
	_gravel[ci] = clampf(1.0 - (_open[c] - 3.0) / 6.0, 0.15, 1.0) if n.y > 0.75 else 0.0


## The bed `p` lies in, and as its fraction how high in it.
func _rise_at(p: Vector3) -> float:
	var m := p * (S * SCALE)
	var rise := m.y - Vector2(m.x, m.z).dot(RockBody.DIP)
	var k := clampi(_beds.bsearch(rise), 1, _beds.size() - 1)
	return float(k) + (rise - _beds[k - 1]) / maxf(_beds[k] - _beds[k - 1], 0.01)


## At `p`: how deep the rock is weathered out (0 the brow of a bed, 1 its hollow), the bed's own tone, how broken it is. The country's beds and joints.
func _bedded(p: Vector3, n: Vector3) -> Vector3:
	var m := p * (S * SCALE)
	var rise := m.y - Vector2(m.x, m.z).dot(RockBody.DIP)
	var k := clampi(_beds.bsearch(rise), 1, _beds.size() - 1)
	var at := (rise - _beds[k - 1]) / maxf(_beds[k] - _beds[k - 1], 0.01)      # 0 its foot, 1 its brow
	var c := floori(p.x / float(CUBE)) + _wide * floori(p.z / float(CUBE))
	_joint_of(c, m)
	var jump := _jump[c] * (0.8 if posmod(k, 2) == 0 else 0.5)
	var soft := (1.0 - smoothstep(0.10, 0.34, at)) * lerpf(0.65, 0.95, _share[k])
	var edge := maxf(smoothstep(0.86, 0.96, at), 1.0 - smoothstep(0.0, 3.0, float(8 - _open_by(c))))
	return Vector3(clampf(soft * (1.0 - 0.6 * maxf(n.y, 0.0)) + jump * 0.5, 0.0, 1.0), _tones[k], edge)


## Which joint column a lattice column stands in: its number, and how far that column stands back.
func _joint_of(c: int, m: Vector3) -> int:
	if _jump[c] < 0.0:
		var joint := RockBody._column(Vector2(m.x, m.z), RockBody.MASS_M[MEASURE], _seed)
		_jump[c] = VoxelVolume.hash3(joint.x, joint.y, _seed)
		_column[c] = (joint.x & 0xfff) | ((joint.y & 0xfff) << 12)
	return _column[c]


## Block by block, between two joints and two beds, one clean face: its corners go onto the plane that lies best among them. What is left
## of the net's own ripple would be dough; the edges are where two such faces meet. Floors lie as they are.
func _blocks(cubes: PackedInt32Array) -> void:
	_block.resize(_place.size())
	_block.fill(-1)
	_rise.resize(_place.size())
	_gravel.resize(_place.size())
	var of := {}                                       # block -> its number
	var mid: Array[Vector3] = []
	var way: Array[Vector3] = []
	var many := PackedInt32Array()
	for ci in cubes.size():
		var n := _lie[ci]
		if n.y > 0.75:
			continue
		var p := _place[ci]
		var m := p * (S * SCALE)
		var rise := m.y - Vector2(m.x, m.z).dot(RockBody.DIP)
		var k := clampi(_beds.bsearch(rise), 1, _beds.size() - 1)
		var side := 8 if n.y < -0.6 else posmod(roundi(atan2(n.z, n.x) / (PI * 0.25)), 8)
		var c := floori(p.x / float(CUBE)) + _wide * floori(p.z / float(CUBE))
		var key := _joint_of(c, m) | (side << 24) | ((k if side < 8 else 0) << 28)
		var b: int = of.get(key, -1)
		if b < 0:
			b = mid.size()
			of[key] = b
			mid.append(Vector3.ZERO)
			way.append(Vector3.ZERO)
			many.append(0)
			_mass.append(Color(0.0, 0.0, 0.0))
		_block[ci] = b
		_mass[b] += _tint[ci]
		mid[b] += p
		way[b] += n
		many[b] += 1
	for b2 in mid.size():
		mid[b2] *= 1.0 / float(many[b2])
		way[b2] = way[b2].normalized()
		_mass[b2] *= 1.0 / float(many[b2])
	for ci2 in cubes.size():
		var b3 := _block[ci2]
		if b3 >= 0 and many[b3] > 3:
			var gap := (mid[b3] - _place[ci2]).dot(way[b3])
			_place[ci2] += way[b3] * clampf(gap, -3.0, 3.0)
			_lie[ci2] = way[b3]


## The most open floor beside a column of the lattice (0: none, no wall's foot).
func _open_by(c: int) -> int:
	var most := 0
	for o: int in [1, -1, _wide, -_wide]:
		if c + o >= 0 and c + o < _open.size():
			most = maxi(most, _open[c + o])
	return most


func _lay_beds() -> void:
	var low := -0.2 * float(sz.x + sz.z) * S * SCALE       # (the beds lean)
	var high := (0.2 * float(sz.x + sz.z) + float(sz.y)) * S * SCALE
	for k in range(floori(low / RockBody.RISE_M[MEASURE]) - 1, ceili(high / RockBody.RISE_M[MEASURE]) + 2):
		_beds.append(RockBody.bed_y(k, MEASURE, _seed))
		_share.append(RockBody.bed_share(k - 1, MEASURE, _seed))
		_tones.append(lerpf(0.88, 1.12, VoxelVolume.hash3(k, 5, _seed)))


func _faces(off: Vector3, node: PackedByteArray, mark: PackedInt32Array, cubes: PackedInt32Array, sound: PackedByteArray, nx: int, nz: int) -> Dictionary:
	var place := _place
	var tint := _tint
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
		var arr := _piece(bufs[home2], place, tint, off)
		out[home2] = {arrays = arr, cubes = PackedInt32Array(), near = near_of(arr)}
	_stand_for(out, cubes, sound, nx, nz)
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
		if fn.y > 4.0 and fn.y > 0.75 * fn.length() and _block[idx[t]] >= 0 and _block[idx[t + 1]] >= 0 and VoxelVolume.hash3(idx[t], 8, _seed) < 0.3:
			ledge.append([(place[idx[t]] + place[idx[t + 1]] + place[idx[t + 2]]) * (1.0 / 3.0), idx[t]])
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
	for g2: int in own:                                # x: 1 frozen, 2 a floor, and on it how much gravel; y: the bed and how high in it
		uv2[own[g2]] = Vector2((1.0 if cold else 0.0) + (0.0 if _block[g2] >= 0 else 2.0 + 0.9 * _gravel[g2]), _rise[g2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


## Which facets lie in which cube of the drawn space: {cube: the first corner of each}, for face_at().
static func near_of(a: Array) -> Dictionary:
	var out := {}
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size() - 2, 3):
		var c := Vector3i(((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) * (1.0 / (3.0 * CUBE * S))).floor())
		if not out.has(c):
			out[c] = []
		(out[c] as Array).append(t)
	return out


## The place on the skin one sees at `p` on the body, whose face looks along `n`: [place, its normal], or [] where there is no skin
## within half a metre. All in the drawn space.
static func face_at(piece: Dictionary, p: Vector3, n: Vector3) -> Array:
	var a: Array = piece.get("rock", [])
	var near: Dictionary = piece.get("near", {})
	if a.is_empty() or near.is_empty():
		return []
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var from := p + n * 0.5
	var best := 1.0
	var got: Array = []
	var beside := 0.45                                 # else the nearest facet: a step's own side has no skin before it
	var other: Array = []
	var home := Vector3i((p * (1.0 / (CUBE * S))).floor())
	for y in range(-2, 3):
		for z in range(-2, 3):
			for x in range(-2, 3):
				for t: int in near.get(home + Vector3i(x, y, z), []):
					var t0 := vs[ix[t]]
					var t1 := vs[ix[t + 1]]
					var t2 := vs[ix[t + 2]]
					var way := (t2 - t0).cross(t1 - t0)
					var mid := (t0 + t1 + t2) * (1.0 / 3.0)
					if mid.distance_to(p) < beside:
						beside = mid.distance_to(p)
						other = [mid, way.normalized()]
					if way.dot(n) <= 0.0:
						continue
					var hit: Variant = Geometry3D.ray_intersects_triangle(from, -n, t0, t1, t2)
					if hit is Vector3 and from.distance_to(hit as Vector3) < best:
						best = from.distance_to(hit as Vector3)
						got = [hit, way.normalized()]
	return got if not got.is_empty() else other


## What each piece leaves out while it is meshed: whole cubes, by their first voxel's index, and single voxels.
func _stand_for(out: Dictionary, cubes: PackedInt32Array, sound: PackedByteArray, nx: int, nz: int) -> void:
	var up := nx * nz
	var single_of := {}
	var whole_of := {}                                 # (plain arrays: a packed one in a dictionary is handed out as a copy)
	for ci in cubes.size():
		var n := cubes[ci]
		if sound[ci] == 0:
			continue
		var lo := Vector3i(posmod(n, nx), floori(n / float(up)), posmod(floori(n / float(nx)), nz)) * CUBE
		var first := lo.x + sz.x * (lo.z + sz.z * lo.y)
		var rows := PackedByteArray()
		for y in CUBE:
			for z in CUBE:
				rows.append_array(d.slice(first + sz.x * (z + sz.z * y), first + sz.x * (z + sz.z * y) + CUBE))
		var single: Array = []                         # something small stands in the rock, a sign, a bone: the rock alone goes
		var mixed := false
		for q in rows.size():
			if _cls[rows[q]] == 4:
				mixed = true
				break
		if mixed:
			for q2 in rows.size():
				if _cls[rows[q2]] == 2:
					single.append(first + posmod(q2, CUBE) + sz.x * (posmod(floori(q2 / float(CUBE)), CUBE) + sz.z * floori(q2 / float(CUBE * CUBE))))
		for hz in range(floori((lo.z - 2) / 128.0), floori((lo.z + CUBE + 1) / 128.0) + 1):
			for hx in range(floori((lo.x - 2) / 128.0), floori((lo.x + CUBE + 1) / 128.0) + 1):
				var home := Vector2i(hx, hz) * 128
				if hx < 0 or hz < 0:
					continue
				if not whole_of.has(home):
					whole_of[home] = []
					single_of[home] = []
				if not mixed:
					(whole_of[home] as Array).append(first)
				else:
					(single_of[home] as Array).append_array(single)
	for h: Vector2i in whole_of:
		if not out.has(h):
			out[h] = {arrays = []}
		out[h].gone = PackedInt32Array(single_of[h] as Array)
		if not out.has(h):
			out[h] = {arrays = []}
		out[h].cubes = PackedInt32Array(whole_of[h] as Array)
