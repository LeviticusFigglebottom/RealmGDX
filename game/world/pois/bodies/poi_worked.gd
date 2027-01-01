class_name PoiWorked
extends RefCounted
## Stones and boards as a hand left them, seen from where a hand can reach: every piece the mesher draws is told how large it is and where on it one
## looks, and voxel.gdshader (hand_worked.gdshaderinc) puts the joint on its edge, the tool's marks and the grain on its face, moss in the damp of it.
## No triangle more, and nothing past some twenty metres: what is far is as it was. Any thread.

const META := &"poi_worked"
const ROUND := -0.5                     # UV.x: UV2 is the place on a round wall, along it and up
const TALL := 512.0                     # UV.x of a flat piece: -(1 + its width + TALL * its height), in voxels; UV2 is the place on it from its middle, in metres
const NARROW := 3                       # voxels: wood no broader than this ...
const UPRIGHT := 4                      # ... and at least so tall stands on end (a post, a board of a door): one piece from foot to head
const STONE := 2                        # VoxelPalette.Surface
const WOOD := 3


static func takes(kind: float) -> bool:
	var k := roundi(kind)
	return k == STONE or k == WOOD


## One surface of the mesher (VoxelVolume.mesh_surfaces), before anything of it is moved. A piece is a rectangle in one shade; the corners of its
## triangles are its own, and follow each other.
## The mesher gives a layer at a time, and parts a layer where the shade of a corner falls on it, so a post would show a joint at every layer:
## how far a board on end reaches is read from the voxels behind the face (`vol`, which the mesher moved by `off` voxels).
static func surface(arr: Array, vol: VoxelVolume = null, off := Vector3.ZERO) -> void:
	var size3 := vol.get_size() if vol else Vector3i.ZERO
	var d := vol.get_data() if vol else PackedByteArray()
	var ends: Dictionary[Vector4i, PackedInt32Array] = {}        # a column of a wall's side and its shade -> [from, to, foot, head] of the upright there, or []
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var t := 0
	while t < ix.size():
		var from := mini(ix[t], mini(ix[t + 1], ix[t + 2]))
		var to := maxi(ix[t], maxi(ix[t + 1], ix[t + 2]))
		t += 3
		while t < ix.size() and mini(ix[t], mini(ix[t + 1], ix[t + 2])) <= to:
			from = mini(from, mini(ix[t], mini(ix[t + 1], ix[t + 2])))
			to = maxi(to, maxi(ix[t], maxi(ix[t + 1], ix[t + 2])))
			t += 3
		if uv[from].x > 0.0 or not takes(uv[from].y):
			continue
		var lo := v[from]
		var hi := lo
		for e in range(from + 1, to + 1):
			lo = lo.min(v[e])
			hi = hi.max(v[e])
		var no := n[from].abs()
		var size := (hi - lo) * PoiCanvas.INV
		var mid := (lo + hi) * 0.5
		var said := -(1.0 + minf(roundf(size.z if no.x > 0.5 else size.x), 500.0) + TALL * minf(roundf(size.z if no.y > 0.5 else size.y), 500.0))
		for e in range(from, to + 1):
			var p := v[e] - mid
			uv2[e] = Vector2(p.z if no.x > 0.5 else p.x, p.z if no.y > 0.5 else p.y)
			uv[e].x = said
		if vol == null or no.y > 0.5 or roundi(uv[from].y) != WOOD or (size.z if no.x > 0.5 else size.x) > float(NARROW) + 0.1:
			continue
		var in_v := mid * PoiCanvas.INV - off - n[from] * 0.5
		var way := 2 if no.x > 0.5 else 0
		var run := _upright(d, size3, Vector3i(in_v.floor()), way, ends)
		if run.is_empty():
			continue
		said = -(1.0 + float(run[1] - run[0] + 1) + TALL * minf(float(run[3] - run[2] + 1), 500.0))
		var at := Vector2(float(run[0] + run[1] + 1) * 0.5 + off[way], float(run[2] + run[3] + 1) * 0.5 + off.y) * PoiCanvas.S
		for e in range(from, to + 1):
			uv2[e] = Vector2(v[e][way] - at.x, v[e].y - at.y)
			uv[e].x = said
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2


## The narrow piece of one shade that voxel `q` belongs to, across along axis `way`: [from, to, foot, head] in voxels; [] when it is broad or low.
static func _upright(d: PackedByteArray, size: Vector3i, q: Vector3i, way: int, ends: Dictionary[Vector4i, PackedInt32Array]) -> PackedInt32Array:
	var step := 1 if way == 0 else size.x
	var up := size.x * size.z
	var at := q.x + q.z * size.x + q.y * up
	if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= size.x or q.y >= size.y or q.z >= size.z or d[at] == 0:
		return PackedInt32Array()
	var id := d[at]
	var key := Vector4i(q.x, q.z, way, id)
	var had: PackedInt32Array = ends.get(key, PackedInt32Array())
	if not had.is_empty() and q.y >= had[2] and q.y <= had[3]:
		return had if had[1] - had[0] < NARROW and had[3] - had[2] + 1 >= UPRIGHT else PackedInt32Array()
	var foot := q.y
	while foot > 0 and d[at - (q.y - foot + 1) * up] == id:
		foot -= 1
	var head := q.y
	while head < size.y - 1 and d[at + (head - q.y + 1) * up] == id:
		head += 1
	var lo := 0
	while lo < NARROW and q[way] - lo > 0 and d[at - (lo + 1) * step] == id:
		lo += 1
	var hi := 0
	while hi < NARROW and q[way] + hi < size[way] - 1 and d[at + (hi + 1) * step] == id:
		hi += 1
	var out := PackedInt32Array([q[way] - lo, q[way] + hi, foot, head])
	ends[key] = out
	return out if lo + hi < NARROW and head - foot + 1 >= UPRIGHT else PackedInt32Array()
