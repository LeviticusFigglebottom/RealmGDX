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
## What stays free (m): all but the cliff's two sides, the sheet, and the stream above it.
const KEEP: Array[Rect2] = [Rect2(-140, -240, 120, 48), Rect2(-140, -158, 120, 60), Rect2(-140, -240, 24, 140), Rect2(-48, -240, 30, 140), Rect2(-91, -240, 12.5, 140), Rect2(-95, -240, 20, 57)]

## Notches between two faces in which a man was held (test_falls_footing): where his feet came to rest. A fallen stone is wedged in each.
const NOTCHES: Array[Vector3] = [Vector3(-69.0, 11.21, -174.5)]


## Whether this ground has it.
static func stands_in(f: F) -> bool:
	return is_instance_valid(f) and f.land_rev >= F.SPRAY_REV and F.grown_cliff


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
	var got := RockBody.build(null, rect, col, side, keep, [], SEED)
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
		var half := Vector3(0.55, 0.5, 0.5)
		var tip := Vector3(RockBody._h(k, 6, SEED) - 0.5, RockBody._h(k, 7, SEED) * TAU, RockBody._h(k, 8, SEED) - 0.5) * Vector3(0.16, 1.0, 0.16)
		RockBody._stone(buf, shapes, Transform3D(Basis.from_euler(tip), NOTCHES[k] + Vector3.DOWN * (half.y - 0.15)), half, RockBody._cut(half, 0.8, k * 7, 23, SEED), false)
	return {"arrays": _joined(arrays, RockBody._arrays(buf)), "shapes": shapes, "faces": faces}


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
