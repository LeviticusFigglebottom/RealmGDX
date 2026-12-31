extends RefCounted
## Water at a place, and no voxels: pools and rills under the country's own water (voxel_water.gdshader), a stream that falls (poi_fall.gdshader).
## For node parts (`"node": true`, PoiBody): main thread, bars nobody. `skin` (any thread) lays the same water over what a kind has drawn in voxels.

const Overworld := preload("res://world/grammar/voxel_overworld.gd")
const FALL := preload("res://shaders/poi_fall.gdshader")
const STEP := 0.2
const SKIN_DEEP := 0.42                  # COLOR.r of drawn water: two thirds of a metre, dark enough to hide the voxels under it

static var _mat: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = Overworld.water_material(-1000.0)
	return _mat


## Water over `r` (x and z, metres): `lie` (x, z) -> [metres of water there, less than 0 where the ground stands over it; its surface's height;
## how broken it is, 0 to 1]. The shader ends it where it has no depth, so its edge is as smooth as the ground's.
static func sheet(r: Rect2, lie: Callable, far_m := 140.0) -> MeshInstance3D:
	var nx := ceili(r.size.x / STEP) + 1
	var nz := ceili(r.size.y / STEP) + 1
	var v := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var deep := PackedFloat32Array()
	for k in nz:
		for i in nx:
			var x := r.position.x + float(i) * STEP
			var z := r.position.y + float(k) * STEP
			var l: Array = lie.call(x, z)
			var m := float(l[0])
			v.append(Vector3(x, float(l[1]), z))
			n.append(Vector3.UP)
			cl.append(Color(clampf((m + 0.6) / 3.0, 0.0, 1.0), clampf(float(l[2]), 0.0, 1.0), 0.0, 1.0))
			uv.append(Vector2(maxf(m, 0.0) * 1.6, 0.0))
			deep.append(m)
	var ix := PackedInt32Array()
	for k in nz - 1:
		for i in nx - 1:
			var o := k * nx + i
			if maxf(maxf(deep[o], deep[o + 1]), maxf(deep[o + nx], deep[o + nx + 1])) > -0.02:
				ix.append_array(PackedInt32Array([o, o + 1, o + nx, o + 1, o + nx + 1, o + nx]))
	if ix.is_empty():
		return MeshInstance3D.new()
	return _node(v, n, uv, cl, PackedVector2Array(), ix, material(), far_m)


## A stream over a lip at (0, high, 0) down to y 0, `half` metres wide to each side, thrown out toward +z.
static func fall(high: float, half: float, out_m := 0.42) -> MeshInstance3D:
	var rows := maxi(ceili(high * 4.0), 6)
	var cols := maxi(ceili(half * 8.0), 4)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for j in rows + 1:
		var t := float(j) / float(rows)
		var wide := half * (1.0 - 0.06 * sin(PI * minf(t * 2.0, 1.0)) + 0.10 * t)
		var z := 0.08 + out_m * sqrt(t)
		for i in cols + 1:
			var x := (float(i) / float(cols) * 2.0 - 1.0) * wide
			v.append(Vector3(x, high * (1.0 - t) + 0.02, z + 0.05 * sin(x * 5.0) * t))
			n.append(Vector3(0.0, 0.5 * (1.0 - t), 1.0).normalized())
			uv.append(Vector2(x, t))
			uv2.append(Vector2(wide, 0.0))
	var ix := PackedInt32Array()
	for j in rows:
		for i in cols:
			var o := j * (cols + 1) + i
			ix.append_array(PackedInt32Array([o, o + 1, o + cols + 1, o + 1, o + cols + 2, o + cols + 1]))
	var m := ShaderMaterial.new()
	m.shader = FALL
	m.set_shader_parameter(&"high", high)
	return _node(v, n, uv, PackedColorArray(), uv2, ix, m, 420.0)


## The water a canvas holds, wherever a voxel of it lies open to the air: one flat surface a finger over the voxels, which stay as its bed.
## [] where there is none. For a surface named "water" (PoiBodyStand gives it `material`).
static func skin(c: PoiCanvas, wet: PackedInt32Array) -> Array:
	var data := c.vol.get_data()
	var is_wet := PackedByteArray()
	is_wet.resize(256)
	for id_v: int in wet:
		is_wet[id_v] = 1
	var lay_n := c.sx * c.sz
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var seen := {}
	for id_v: int in wet:
		var at := data.find(id_v)
		while at >= 0:
			var from := at
			var last := at
			if not seen.has(at) and _open(data, at, lay_n):
				var row_end := at - posmod(at, c.sx) + c.sx
				while last + 1 < row_end and is_wet[data[last + 1]] == 1 and _open(data, last + 1, lay_n):
					last += 1
					seen[last] = true
				while from - 1 >= row_end - c.sx and not seen.has(from - 1) and is_wet[data[from - 1]] == 1 and _open(data, from - 1, lay_n):
					from -= 1
					seen[from] = true
				var y := floori(float(at) / float(lay_n))
				var k := floori(float(posmod(at, lay_n)) / float(c.sx))
				var a := Vector3(posmod(from, c.sx) - c.cx, y + 1 - c.gy, k - c.cz) * PoiCanvas.S + Vector3(0.0, 0.012, 0.0)
				var long := float(last - from + 1) * PoiCanvas.S
				var o := v.size()
				v.append_array([a, a + Vector3(long, 0.0, 0.0), a + Vector3(long, 0.0, PoiCanvas.S), a + Vector3(0.0, 0.0, PoiCanvas.S)])
				for _q in 4:
					n.append(Vector3.UP)
					cl.append(Color(SKIN_DEEP, 0.0, 0.0, 1.0))
					uv.append(Vector2(1.5, 0.0))
				ix.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3]))
			at = data.find(id_v, last + 1)
	if ix.is_empty():
		return []
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


static func _open(data: PackedByteArray, at: int, lay_n: int) -> bool:
	return at + lay_n >= data.size() or data[at + lay_n] == 0


static func _node(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, cl: PackedColorArray, uv2: PackedVector2Array, ix: PackedInt32Array, mat: ShaderMaterial, far_m: float) -> MeshInstance3D:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	if not cl.is_empty():
		arr[Mesh.ARRAY_COLOR] = cl
	if not uv2.is_empty():
		arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far_m
	return mi
