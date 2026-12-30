extends RefCounted
## The cliff the home valley's falls come over (ground 4): the country's own rock (RockBody) in the hill's natural slope, and the boulders
## that stand in the stream on the lip. It was laid of square cells of the ground, bricks between two smooth banks.
## The rock's beds are made for a mountain: on a cliff of twelve metres there was room for one. It is built for a hill SCALE times as large
## and drawn so much smaller. The falls are the same in every world, so is their rock (SEED).

const RockBody := preload("res://world/nature/rock_body.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")

const SCALE := 2.0
const SEED := 5
const RECT := Rect2(-116.0, -208.0, 64.0, 64.0)
const NODE_ROW := 1025                  # VoxelTerrainField.collision_heights: nodes of half a metre from the valley's corner
const HALF := 256.0
## What stays free (m): all but the cliff's two sides, the sheet, and the stream above it. (Beds in the turf of the stream's banks
## showed a hand's breadth of dark front each, and looked like holes.)
const KEEP: Array[Rect2] = [Rect2(-140, -240, 120, 58), Rect2(-140, -158, 120, 60), Rect2(-140, -240, 24, 140), Rect2(-48, -240, 30, 140), Rect2(-91, -240, 12.5, 140), Rect2(-95, -240, 20, 57)]

## Notches between two faces in which a man was held (test_falls_footing): where his feet came to rest. A fallen stone is wedged in each.
const NOTCHES: Array[Vector4] = [Vector4(-68.92, 11.34, -174.51, 0.45), Vector4(-66.38, 2.62, -163.95, 0.55)]      # (w: half the stone's width)


## Whether this ground has it.
static func stands_in(f: F) -> bool:
	return is_instance_valid(f) and f.land_rev >= F.SPRAY_REV and F.grown_cliff


## The stone in notch `k` of `all`, half sunk in both faces, its top a palm over where his feet hung.
static func wedge(buf: RockBody.Buf, shapes: Array, k: int, all: Array[Vector4] = NOTCHES) -> void:
	var n := all[k]
	var half := Vector3(n.w, n.w * lerpf(0.7, 0.95, RockBody._h(k, 9, SEED)), n.w * lerpf(0.75, 1.0, RockBody._h(k, 10, SEED)))
	var tip := Vector3(RockBody._h(k, 6, SEED) - 0.5, RockBody._h(k, 7, SEED) * TAU, RockBody._h(k, 8, SEED) - 0.5) * Vector3(0.12, 1.0, 0.12)
	RockBody._stone(buf, shapes, Transform3D(Basis.from_euler(tip), Vector3(n.x, n.y - half.y + 0.12, n.z)), half, RockBody._cut(half, 0.9, k * 7, 23, SEED), false)


## The height of the ground's nodes at (x, z), between them (m).
static func _at(nodes: PackedFloat32Array, x: float, z: float) -> float:
	var u := (x + HALF) * 2.0
	var w := (z + HALF) * 2.0
	var i := int(u)
	var j := int(w)
	var k := j * NODE_ROW + i
	return lerpf(lerpf(nodes[k], nodes[k + 1], u - float(i)), lerpf(nodes[k + NODE_ROW], nodes[k + NODE_ROW + 1], u - float(i)), w - float(j))


## {arrays, shapes, faces} as RockBody.build gives them, in the valley's metres. (Any thread.) `nodes`: collision_heights().
static func build(nodes: PackedFloat32Array) -> Dictionary:
	var rect := Rect2(RECT.position * SCALE, RECT.size * SCALE)
	var side := int(rect.size.x * 2.0) + 1
	var col := PackedFloat32Array()
	col.resize(side * side)
	for j in side:
		for i in side:
			col[j * side + i] = _at(nodes, (rect.position.x + float(i) * 0.5) / SCALE, (rect.position.y + float(j) * 0.5) / SCALE) * SCALE
	var keep: Array = []
	for r: Rect2 in KEEP:
		keep.append(Rect2(r.position * SCALE, r.size * SCALE))
	var got := RockBody.build(null, rect, col, side, keep, [], SEED, PackedFloat32Array(), true)      # (sound: on a hill this low the hollow under a brow was a black slot in the bank)
	if got.is_empty():
		return {}
	var arrays: Array = got["arrays"]
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in v.size():
		v[k] = v[k] / SCALE
	var shapes: Array = []
	for rec: Array in got["shapes"]:
		var xf: Transform3D = rec[1]
		var size: Vector3 = rec[0]
		if size.y / SCALE >= RockBody.FIRM_M:
			shapes.append([size / SCALE, Transform3D(xf.basis, xf.origin / SCALE), rec[2]])
	var faces: Array = []
	for part: PackedVector3Array in got["faces"]:
		var small := part.duplicate()
		for k in small.size():
			small[k] = small[k] / SCALE
		faces.append(small)
	# The boulders in the stream and at the foot.
	var buf := RockBody.Buf.new()
	for k in F.LIP_STONES.size():
		var st: Array = F.LIP_STONES[k]
		var sx: float = st[0]
		var sz: float = st[1]
		var hx: float = st[2]
		var hz: float = st[3]
		var top: float = st[4]
		var foot := _at(nodes, sx, sz)
		for q: Vector2 in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
			foot = minf(foot, _at(nodes, sx + q.x, sz + q.y))
		foot = maxf(foot, top - 3.0) - 0.25
		if top - foot < 0.4:
			continue
		var half := Vector3(hx * 1.3, (top - foot) * 0.5, hz * 1.3)
		var tip := Vector3(RockBody._h(k, 3, SEED) - 0.5, 0.0, RockBody._h(k, 4, SEED) - 0.5) * 0.22
		var xf := Transform3D(Basis.from_euler(tip) * Basis(Vector3.UP, (RockBody._h(k, 5, SEED) - 0.5) * 1.2), Vector3(sx, (top + foot) * 0.5, sz))
		RockBody._stone(buf, shapes, xf, half, RockBody._cut(half, 0.66, k * 7, 11, SEED), false)
	for k in NOTCHES.size():
		wedge(buf, shapes, k)
	var beds := v.duplicate()                                    # (without the stones laid on them: `_joined` writes into it)
	var tops := _tops(nodes, v)
	var trees: Array = []
	for k in LEDGES.size():
		var led: Array = LEDGES[k]
		var lx: float = led[0]
		var ly: float = led[1]
		var lz := _face_z(tops, lx, ly - 0.4)
		if is_nan(lz):
			continue
		var turn := atan2(_face_z(tops, lx - 1.0, ly - 0.4) - _face_z(tops, lx + 1.0, ly - 0.4), 2.0)
		var half := Vector3(float(led[2]), 1.1, float(led[3]))      # (down into the face: its flat underside was a dark slot)
		var xf := Transform3D(Basis(Vector3.UP, clampf(turn if is_finite(turn) else 0.0, -0.6, 0.6)), Vector3(lx, ly - half.y, lz))
		RockBody._stone(buf, shapes, xf, half, RockBody._cut(half, 0.93, k * 7, 41, SEED), true)
		trees.append(Vector3(lx + (0.5 if k == 1 else -0.4), ly - 0.05, lz))
	var fallen := _rubble(nodes, tops)
	for k in fallen.size():
		var st: Array = fallen[k]
		var at: Vector3 = st[0]
		var r: float = st[1]
		var half := Vector3(r * lerpf(0.85, 1.35, RockBody._h(k, 3, SEED + 70)), r * lerpf(0.65, 1.0, RockBody._h(k, 4, SEED + 70)), r)
		var tip := Vector3(RockBody._h(k, 5, SEED + 70) - 0.5, RockBody._h(k, 6, SEED + 70) * TAU, RockBody._h(k, 7, SEED + 70) - 0.5) * Vector3(0.5, 1.0, 0.5)
		RockBody._stone(buf, shapes, Transform3D(Basis.from_euler(tip), at + Vector3(0.0, half.y * 0.35, 0.0)), half, RockBody._cut(half, 0.72, k * 7, 71, SEED), false)
	var all := _joined(arrays, RockBody._arrays(buf))
	var growth := _growth(_tops(nodes, all[Mesh.ARRAY_VERTEX]))
	for k in fallen.size():                                      # earth gathers between them, and in it something grows
		if RockBody._h(k, 8, SEED + 70) < 0.3:
			var by: Vector3 = fallen[k][0]
			var u := RockBody._h(k, 9, SEED + 70)
			growth.append(["fern" if u < 0.6 else "sedge", by.x + (u - 0.5) * 0.5, by.y, by.z + 0.25, u * TAU, lerpf(0.6, 1.0, u), lerpf(0.6, 1.0, u), u])
	return {"arrays": all, "shapes": shapes, "faces": faces, "growth": growth, "trees": trees, "rubble": fallen, "beds": beds}


## [[place on the ground, half its breadth], ..]: what broke off the beds lies at their foot. Pebbles and stones along the seam where a bed
## goes into the ground (it was a sawtooth of two skins), more of them the higher the face, and a block before every corner that stands
## upright: a corner of two bare walls was a ruler's.
static func _rubble(nodes: PackedFloat32Array, tops: PackedFloat32Array) -> Array:
	var w := int(GRID.size.x / CELL)
	var d := int(GRID.size.y / CELL)
	var out: Array = []
	var blocks: Array[Vector3] = []
	for j in range(3, d - 3):
		for i in range(3, w - 3):
			var x := GRID.position.x + (float(i) + 0.5) * CELL
			var z := GRID.position.y + (float(j) + 0.5) * CELL
			var away := maxf(absf(x + 84.75) - 7.25, 0.0)
			var y := _at(nodes, x, z)
			if away < 0.8 or away > GROWS_M or z > -159.0 or z < -176.5 or y < -1.3 or tops[j * w + i] - y > 0.05:
				continue                                     # (a cell of the ground itself, over the pool)
			if absf(_at(nodes, x + 0.3, z) - _at(nodes, x - 0.3, z)) > 0.75 or absf(_at(nodes, x, z + 0.3) - _at(nodes, x, z - 0.3)) > 0.75:
				continue                                     # nothing lies on so steep a bank
			var tall := 0.0
			var walls := 0
			for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var up := tops[(j + q.y) * w + i + q.x] - y
				tall = maxf(tall, up)
			for q: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				walls += int(tops[(j + q.y) * w + i + q.x] - y > 0.9)
			var u := RockBody._h(i, j, SEED + 71)
			var at := Vector3(x + (u - 0.5) * 0.2, y, z + (RockBody._h(i, j, SEED + 72) - 0.5) * 0.2)
			if tall < 0.05:
				# Out from a corner: the wall is over one diagonal only, and both straight sides are free.
				if walls == 1:
					var room := true
					for b in blocks:
						room = room and b.distance_to(at) > 1.6
					if room:
						blocks.append(at)
						out.append([at, lerpf(0.30, 0.48, u)])
				continue
			if u < (0.07 if tall < 0.6 else 0.15):
				out.append([at, lerpf(0.09, 0.19, u * 14.0) if tall < 0.6 else lerpf(0.12, 0.30, RockBody._h(i, j, SEED + 73))])
	return out


static func _joined(a: Array, b: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	v.append_array(b[Mesh.ARRAY_VERTEX])
	n.append_array(b[Mesh.ARRAY_NORMAL])
	c.append_array(b[Mesh.ARRAY_COLOR])
	uv.append_array(b[Mesh.ARRAY_TEX_UV])
	var ix := PackedInt32Array()
	ix.resize(v.size())
	for k in v.size():
		ix[k] = k
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = ix
	return out


## What holds a man: the beds as they are drawn, and every stone higher than a knee.
static func body_of(got: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "FallsRockBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"rock_beds", true)
	for tris: PackedVector3Array in got["faces"]:
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(tris)
		body.shape_owner_add_shape(body.create_shape_owner(body), sh)
	for rec: Array in got["shapes"]:
		var o := body.create_shape_owner(body)
		body.shape_owner_add_shape(o, Bank.shape_of(rec[0], true, rec[2]))
		body.shape_owner_set_transform(o, rec[1])
	return body

## The cliff's growth and its three ledges. Beside a fall the rock is wet, and where it is wet and level something holds on.
const GRID := Rect2(-110.0, -182.0, 50.0, 26.0)
const CELL := 0.25
## [x, height of the top, half its length, half its depth]: a bed that stands out of the face as a true ledge.
const LEDGES: Array = [[-73.6, 7.3, 1.9, 0.75], [-70.6, 3.6, 1.6, 0.7], [-96.2, 5.4, 1.7, 0.7]]
const GROWS_M := 17.0                   # so far from the sheet something grows on the rock


## The highest stone or ground over every cell of GRID.
static func _tops(nodes: PackedFloat32Array, v: PackedVector3Array) -> PackedFloat32Array:
	var w := int(GRID.size.x / CELL)
	var d := int(GRID.size.y / CELL)
	var out := PackedFloat32Array()
	out.resize(w * d)
	for j in d:
		for i in w:
			out[j * w + i] = _at(nodes, GRID.position.x + (float(i) + 0.5) * CELL, GRID.position.y + (float(j) + 0.5) * CELL)
	for t in range(0, v.size() - 2, 3):
		var a := v[t]
		var b := v[t + 1]
		var c := v[t + 2]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(den) < 1e-5:
			continue
		var i0 := maxi(0, int(floorf((minf(a.x, minf(b.x, c.x)) - GRID.position.x) / CELL)))
		var i1 := mini(w - 1, int(floorf((maxf(a.x, maxf(b.x, c.x)) - GRID.position.x) / CELL)))
		var j0 := maxi(0, int(floorf((minf(a.z, minf(b.z, c.z)) - GRID.position.y) / CELL)))
		var j1 := mini(d - 1, int(floorf((maxf(a.z, maxf(b.z, c.z)) - GRID.position.y) / CELL)))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var x := GRID.position.x + (float(i) + 0.5) * CELL
				var z := GRID.position.y + (float(j) + 0.5) * CELL
				var p := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den
				var q := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den
				if p < 0.0 or q < 0.0 or p + q > 1.0:
					continue
				out[j * w + i] = maxf(out[j * w + i], p * a.y + q * b.y + (1.0 - p - q) * c.y)
	return out


## Where the face, seen from the pool, first stands as high as `y`: the ledge's middle, or NAN.
static func _face_z(tops: PackedFloat32Array, x: float, y: float) -> float:
	var w := int(GRID.size.x / CELL)
	var i := int((x - GRID.position.x) / CELL)
	for j in range(int(GRID.size.y / CELL) - 1, -1, -1):
		if tops[j * w + i] >= y:
			return GRID.position.y + (float(j) + 0.5) * CELL
	return NAN


## [[kind, x, y, z, yaw, breadth, height, chance], ..]: tufts and moss where the rock lies level, turf and fern hanging over its brows.
static func _growth(tops: PackedFloat32Array) -> Array:
	var w := int(GRID.size.x / CELL)
	var d := int(GRID.size.y / CELL)
	var out: Array = []
	for j in range(3, d - 3):
		for i in range(3, w - 3):
			var x := GRID.position.x + (float(i) + 0.5) * CELL
			var z := GRID.position.y + (float(j) + 0.5) * CELL
			var away := maxf(absf(x + 84.75) - 7.25, 0.0)
			if away < 0.35 or away > GROWS_M or z > -159.5 or z < -178.5:
				continue
			var h := tops[j * w + i]
			if h < -0.9:
				continue
			var gx := (tops[j * w + i + 1] - tops[j * w + i - 1]) / (2.0 * CELL)
			var gz := (tops[(j + 1) * w + i] - tops[(j - 1) * w + i]) / (2.0 * CELL)
			var u := RockBody._h(i, j, SEED + 60)
			var u2 := RockBody._h(i, j, SEED + 61)
			var lush := 1.0 - 0.75 * away / GROWS_M
			var brow := Vector2i.ZERO
			for q: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if h - tops[(j + q.y * 2) * w + i + q.x * 2] > 0.8 and absf(h - tops[(j - q.y * 2) * w + i - q.x * 2]) < 0.45:
					brow = q
					break
			if brow != Vector2i.ZERO:
				if u < 0.55 * lush:
					out.append(["hang_wood" if u2 < 0.4 else "hang", x, h - 0.02, z, atan2(-float(brow.y), float(brow.x)) + (u2 - 0.5) * 0.6, lerpf(0.9, 1.5, u2), lerpf(0.9, 2.0, u2), u2])
				elif u < 0.72 * lush:
					out.append(["fern", x, h - 0.03, z, u2 * TAU, lerpf(0.7, 1.15, u2), lerpf(0.6, 1.0, u2), u2])
			elif absf(gx) < 0.7 and absf(gz) < 0.7 and h - tops[(j + 3) * w + i] + absf(tops[j * w + i + 3] - h) + absf(tops[j * w + i - 3] - h) > 0.5:
				if u < 0.40 * lush:
					out.append(["sedge" if u2 < 0.35 else ("grass" if u2 < 0.75 else "fern"), x, h - 0.03, z, u2 * TAU, lerpf(0.7, 1.1, u), lerpf(0.7, 1.1, u2), u])
				elif u < 0.62 * lush:
					out.append(["moss", x, h - 0.01, z, u2 * TAU, lerpf(0.8, 1.4, u2), 1.0, u])
	return out
