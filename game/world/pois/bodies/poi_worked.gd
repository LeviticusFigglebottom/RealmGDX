class_name PoiWorked
extends RefCounted
## Stones and boards as a hand left them, seen from where a hand can reach: every piece the mesher draws is told how large it is and where on it one
## looks, and voxel.gdshader (hand_worked.gdshaderinc) puts the joint on its edge, the tool's marks and the grain on its face, moss in the damp of it.
## No triangle more, and nothing past some twenty metres: what is far is as it was. Any thread.

const META := &"poi_worked"
const ROUND := -0.5                     # UV.x: UV2 is the place on a round wall, along it and up
const TALL := 512.0                     # UV.x of a flat piece: -(1 + its width + TALL * its height), in voxels; UV2 is the place on it from its middle, in metres
const STONE := 2                        # VoxelPalette.Surface
const WOOD := 3


static func takes(kind: float) -> bool:
	var k := roundi(kind)
	return k == STONE or k == WOOD


## One surface of the mesher (VoxelVolume.mesh_surfaces), before anything of it is moved. A piece is a rectangle in one shade; the corners of its
## triangles are its own, and follow each other.
static func surface(arr: Array) -> void:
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
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
