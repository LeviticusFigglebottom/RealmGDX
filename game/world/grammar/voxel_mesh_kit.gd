extends RefCounted
## Mesh tools for 1/16 m voxel content in the overworld.
##   greedy(): a GDScript greedy mesher for small VoxelVolume prefabs (flora, cover), optionally at a coarser grid
##             (2 = 1/8 m voxels). Used for everything that is instanced hundreds of times, where the native per-face
##             mesh (30-40k triangles for one oak) is far too heavy.
##   Batch:    merges native VoxelVolume meshes (buildings, walls, vignettes) into one surface per material, so a
##             whole 64 m cell of craft is one draw call.
## Vertex layout matches the native mesher: COLOR.rgb shade, COLOR.a sky openness, UV (sway, surface kind),
## UV2 the sway anchor (here the vertex's own xz, which keeps merged quads from tearing).

const SHADE: Array[float] = [0.80, 0.90, 1.0, 1.10]


static func _h3(x: int, y: int, z: int) -> float:
	var n: int = x * 374761393 + y * 1103515245 + z * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


## `data`: VoxelVolume.get_data() (index x + nx*(z + nz*y)); `entries`: VoxelPalette._entries ([Color, sway, glow, surface]).
## `down`: voxels per output cell. `pivot`: voxel coords that become the mesh origin. `canonical`: collapse each of
## foliage and wood to one colour with clump shades (trees), so large faces merge.
## Returns mesh arrays (or an empty array when nothing is solid).
static func greedy(data: PackedByteArray, size: Vector3i, entries: Array, down: int, pivot: Vector3, canonical: bool, voxel_m := 1.0 / 16.0) -> Array:
	var gx := size.x / down
	var gy := size.y / down
	var gz := size.z / down
	var n_ids := entries.size()
	var is_sway := PackedByteArray()
	is_sway.resize(256)
	for id in range(1, n_ids):
		if entries[id] != null and float(entries[id][1]) > 0.0:
			is_sway[id] = 1
	# ---- downsample to cell ids
	var g := PackedByteArray()
	g.resize(gx * gy * gz)
	var sxz := size.x * size.z
	var need := maxi(1, (down * down * down) / 2)
	var need_solid := maxi(1, (down * down * down) / 4)
	var sum_leaf := Vector3.ZERO
	var n_leaf := 0
	var sum_wood := Vector3.ZERO
	var n_wood := 0
	for y in gy:
		for z in gz:
			for x in gx:
				var cs := 0
				var cw := 0
				var ids := 0
				var idw := 0
				for dy in down:
					var by := (y * down + dy) * sxz
					for dz in down:
						var bz := by + (z * down + dz) * size.x + x * down
						for dx in down:
							var id := data[bz + dx]
							if id != 0:
								if is_sway[id] != 0:
									cs += 1
									ids = id
								else:
									cw += 1
									idw = id
				var pick := 0
				if cw >= need_solid:
					pick = idw
				elif cs + cw >= need:
					pick = ids if cs >= cw else idw
				if pick != 0:
					g[x + gx * (z + gz * y)] = pick
					var c: Color = entries[pick][0]
					if is_sway[pick] != 0:
						sum_leaf += Vector3(c.r, c.g, c.b)
						n_leaf += 1
					else:
						sum_wood += Vector3(c.r, c.g, c.b)
						n_wood += 1
	if n_leaf + n_wood == 0:
		return []
	# ---- keys: 0 empty, else colour key (canonical: 1..3 wood shades, 4 a pale bark's dark mark, 5..8 leaf shades;
	# else the palette id)
	var pale_bark := n_wood > 0 and (sum_wood.x + sum_wood.y + sum_wood.z) / float(n_wood) > 1.05
	var key := PackedByteArray()
	key.resize(g.size())
	for y in gy:
		for z in gz:
			for x in gx:
				var i := x + gx * (z + gz * y)
				var id := g[i]
				if id == 0:
					continue
				if canonical:
					if is_sway[id] != 0:
						key[i] = 5 + clampi(int(_h3(x / 3, y / 2, z / 3) * 4.0), 0, 3)
					elif pale_bark and _h3(x / 2, y, z / 2 + 17) < 0.17:
						key[i] = 4          # a birch's dark bark mark: a dash two cells wide, one high
					else:
						key[i] = 1 + clampi(int(_h3(x / 2, y / 4, z / 2) * 3.0), 0, 2)
				else:
					key[i] = id
	var leaf_c := Color(1, 1, 1)
	var wood_c := Color(1, 1, 1)
	var leaf_sway := 0.45
	if n_leaf > 0:
		sum_leaf /= float(n_leaf)
		leaf_c = Color(sum_leaf.x, sum_leaf.y, sum_leaf.z)
	if n_wood > 0:
		sum_wood /= float(n_wood)
		wood_c = Color(sum_wood.x, sum_wood.y, sum_wood.z)
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var cell := voxel_m * float(down)
	var org := -pivot * voxel_m
	var dims: Array[int] = [gx, gy, gz]
	var strides: Array[int] = [1, gx * gz, gx]
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for a in 3:
		var ua := (a + 1) % 3
		var va := (a + 2) % 3
		var na := dims[a]
		var nu := dims[ua]
		var nv := dims[va]
		var sa := strides[a]
		var su := strides[ua]
		var sv := strides[va]
		var mask := PackedByteArray()
		mask.resize(nu * nv)
		for sgn in 2:
			var nrm: Vector3 = axes[a] * (1.0 if sgn == 1 else -1.0)
			var face_mul := 0.92
			if a == 1:
				face_mul = 1.0 if sgn == 1 else 0.70
			var flip := (axes[ua].cross(axes[va])).dot(nrm) < 0.0
			for s in na:
				var any := false
				for q in nv:
					for p in nu:
						var i := s * sa + p * su + q * sv
						var k := key[i]
						if k != 0:
							var sn := s + (1 if sgn == 1 else -1)
							if sn >= 0 and sn < na and key[i + (sa if sgn == 1 else -sa)] != 0:
								k = 0
						mask[q * nu + p] = k
						if k != 0:
							any = true
				if not any:
					continue
				for q in nv:
					var p := 0
					while p < nu:
						var k := mask[q * nu + p]
						if k == 0:
							p += 1
							continue
						var w := 1
						while p + w < nu and mask[q * nu + p + w] == k:
							w += 1
						var h := 1
						var grow := true
						while q + h < nv and grow:
							for t in w:
								if mask[(q + h) * nu + p + t] != k:
									grow = false
									break
							if grow:
								h += 1
						for hh in h:
							for t in w:
								mask[(q + hh) * nu + p + t] = 0
						var base: Vector3 = org + axes[a] * (float(s + sgn) * cell) + axes[ua] * (float(p) * cell) + axes[va] * (float(q) * cell)
						var du: Vector3 = axes[ua] * (float(w) * cell)
						var dv: Vector3 = axes[va] * (float(h) * cell)
						var col: Color
						var sway := 0.0
						var kind := 3.0
						if canonical:
							if k >= 5:
								col = leaf_c * SHADE[k - 5]
								sway = leaf_sway
								kind = 1.0
							elif k == 4:
								col = wood_c * 0.16
							else:
								col = wood_c * SHADE[k - 1]
						else:
							var e: Array = entries[k]
							col = e[0]
							sway = float(e[1])
							kind = float(e[3])
						col = Color(col.r * face_mul, col.g * face_mul, col.b * face_mul, 1.0)
						var b := v.size()
						var p1 := base + du
						var p2 := base + du + dv
						var p3 := base + dv
						if not flip:
							var tmp := p1
							p1 = p3
							p3 = tmp
						v.push_back(base)
						v.push_back(p1)
						v.push_back(p2)
						v.push_back(p3)
						for _i in 4:
							nr.push_back(nrm)
							cl.push_back(col)
							uv.push_back(Vector2(sway, kind))
						uv2.push_back(Vector2(base.x, base.z))
						uv2.push_back(Vector2(p1.x, p1.z))
						uv2.push_back(Vector2(p2.x, p2.z))
						uv2.push_back(Vector2(p3.x, p3.z))
						ix.push_back(b)
						ix.push_back(b + 1)
						ix.push_back(b + 2)
						ix.push_back(b)
						ix.push_back(b + 2)
						ix.push_back(b + 3)
						p += w
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


static func to_mesh(arrays: Array, mat: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if arrays.is_empty() or (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


## See Batch.put_surface.
static func put_surface(mesh: ArrayMesh, a: Array) -> void:
	Batch.put_surface(mesh, a)


## Mesh arrays with every vertex colour multiplied by `tint` (alpha, the sky openness, left alone).
static func tinted(a: Array, tint: Color) -> Array:
	if tint == Color.WHITE:
		return a
	var out := a.duplicate()
	var c := (a[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	for i in c.size():
		var k := c[i]
		c[i] = Color(k.r * tint.r, k.g * tint.g, k.b * tint.b, k.a)
	out[Mesh.ARRAY_COLOR] = c
	return out


## Merges meshes into one opaque surface and one glow surface. Native "solid" and "sway" surfaces share the voxel
## shader, so both go to the opaque surface.
class Batch:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var gv := PackedVector3Array()
	var gn := PackedVector3Array()
	var gc := PackedColorArray()
	var guv := PackedVector2Array()
	var guv2 := PackedVector2Array()
	var gix := PackedInt32Array()

	func add_arrays(a: Array, xf: Transform3D, glow := false) -> void:
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if av == null or av.is_empty():
			return
		var cnt := av.size()
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ac: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var au: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var au2: Variant = a[Mesh.ARRAY_TEX_UV2]
		var ai: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var tv := xf * av
		var tn: PackedVector3Array = Transform3D(xf.basis, Vector3.ZERO) * an
		# UV2 is the voxel centre (x, z): it takes the same turn about Y and the same shift, as one 2D transform.
		var u2 := PackedVector2Array()
		if au2 != null:
			var bx := xf.basis.x
			var bz := xf.basis.z
			u2 = Transform2D(Vector2(bx.x, bx.z), Vector2(bz.x, bz.z), Vector2(xf.origin.x, xf.origin.z)) * (au2 as PackedVector2Array)
		else:
			u2.resize(cnt)
		var base := gv.size() if glow else v.size()
		var idx := ai.duplicate()
		if base != 0:
			for i in idx.size():
				idx[i] += base
		if glow:
			gv.append_array(tv)
			gn.append_array(tn)
			gc.append_array(ac)
			guv.append_array(au)
			guv2.append_array(u2)
			gix.append_array(idx)
		else:
			v.append_array(tv)
			n.append_array(tn)
			c.append_array(ac)
			uv.append_array(au)
			uv2.append_array(u2)
			ix.append_array(idx)

	## Adds every surface of a native VoxelVolume mesh ("glow" surfaces go to the glow bucket).
	func add_mesh(m: ArrayMesh, xf: Transform3D) -> void:
		for si in m.get_surface_count():
			add_arrays(m.surface_get_arrays(si), xf, m.surface_get_name(si) == "glow")

	func is_empty() -> bool:
		return v.is_empty() and gv.is_empty()

	## Hands this batch's glow faces to another batch (one glow mesh for many chunks). Empties the glow bucket.
	func move_glow_to(other: Batch) -> void:
		if gv.is_empty():
			return
		var base := other.gv.size()
		var idx := gix.duplicate()
		if base != 0:
			for i in idx.size():
				idx[i] += base
		other.gv.append_array(gv)
		other.gn.append_array(gn)
		other.gc.append_array(gc)
		other.guv.append_array(guv)
		other.guv2.append_array(guv2)
		other.gix.append_array(idx)
		gv = PackedVector3Array()
		gn = PackedVector3Array()
		gc = PackedColorArray()
		guv = PackedVector2Array()
		guv2 = PackedVector2Array()
		gix = PackedInt32Array()

	## Moves every vertex (to re-centre a batch on the node that will carry it). UV2 (the sway anchor) moves too.
	func shift(d: Vector3) -> void:
		var xf := Transform3D(Basis.IDENTITY, d)
		var x2 := Transform2D(0.0, Vector2(d.x, d.z))
		v = xf * v
		gv = xf * gv
		uv2 = x2 * uv2
		guv2 = x2 * guv2

	## The glow faces as a mesh of their own (so they can skip the shadow passes), or null. Empties the glow bucket.
	func take_glow(glow_mat: Material) -> ArrayMesh:
		if gv.is_empty():
			return null
		var a2: Array = []
		a2.resize(Mesh.ARRAY_MAX)
		a2[Mesh.ARRAY_VERTEX] = gv
		a2[Mesh.ARRAY_NORMAL] = gn
		a2[Mesh.ARRAY_COLOR] = gc
		a2[Mesh.ARRAY_TEX_UV] = guv
		a2[Mesh.ARRAY_TEX_UV2] = guv2
		a2[Mesh.ARRAY_INDEX] = gix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		mesh.surface_set_material(0, glow_mat)
		gv = PackedVector3Array()
		gn = PackedVector3Array()
		gc = PackedColorArray()
		guv = PackedVector2Array()
		guv2 = PackedVector2Array()
		gix = PackedInt32Array()
		return mesh

	## `packed`: 24 bytes a vertex for 36 (put_surface): for what is only drawn.
	func commit(mat: Material, glow_mat: Material, packed := false) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		if not v.is_empty():
			var a: Array = []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_TEX_UV] = uv
			a[Mesh.ARRAY_TEX_UV2] = uv2
			a[Mesh.ARRAY_INDEX] = ix
			_put(mesh, a, packed)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		if not gv.is_empty():
			var a2: Array = []
			a2.resize(Mesh.ARRAY_MAX)
			a2[Mesh.ARRAY_VERTEX] = gv
			a2[Mesh.ARRAY_NORMAL] = gn
			a2[Mesh.ARRAY_COLOR] = gc
			a2[Mesh.ARRAY_TEX_UV] = guv
			a2[Mesh.ARRAY_TEX_UV2] = guv2
			a2[Mesh.ARRAY_INDEX] = gix
			_put(mesh, a2, packed)
			mesh.surface_set_material(mesh.get_surface_count() - 1, glow_mat)
		return mesh

	## Adds a surface to `mesh` with its attributes packed (16-bit positions inside the surface's own box, 24 bytes a vertex
	## for 36) when the box is small enough that a step of it is two millimetres at most (a 128 m block); whole otherwise. Nothing that is read
	## back (RegionSites.raw_decodable) may be stored so.
	const PACK_MAX_M := 130.0

	static func put_surface(mesh: ArrayMesh, a: Array) -> void:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var flags := 0
		if a[Mesh.ARRAY_NORMAL] != null and not v.is_empty():
			var lo := v[0]
			var hi := v[0]
			for i in range(0, v.size(), 4):         # a corner of every face is enough to know the size by
				lo = lo.min(v[i])
				hi = hi.max(v[i])
			var d := hi - lo
			if maxf(d.x, maxf(d.y, d.z)) < PACK_MAX_M:
				flags = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)

	static func _put(mesh: ArrayMesh, a: Array, packed: bool) -> void:
		if packed:
			put_surface(mesh, a)
		else:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
