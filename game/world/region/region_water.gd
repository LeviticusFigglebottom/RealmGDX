extends RefCounted
## The river on a region page: a stepped surface on the 0.5 m lattice, as Belorgard's water is, but with the level
## read from the page (RegionPageField.d_water): the river comes down in 0.25 m steps, each a low riffle with a white
## foot (voxel_water.gdshader's falling face). Water is drawn only where the ground lies under the local level, so it
## never stands above its banks; its bed is carved 2 m and more below it, so it never floats.
## Use: const RegionWater := preload("res://world/region/region_water.gd").

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const DRY := -1000.0
const L := 128                         # lattice cells per tile side


## Water top (m) of lattice cell (li, lj) of the page (terrain cells 2li..2li+1), or DRY.
static func top(f: RegionPageField, li: int, lj: int) -> float:
	var x := (float(li) + 0.5) * 0.5 + f.x0
	var z := (float(lj) + 0.5) * 0.5 + f.z0
	var w := f.water_at(x, z)
	if w < -999.0:
		return DRY
	var lo := 1 << 30
	for dj in 2:
		for di in 2:
			lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
	return w if float(lo) * 0.25 < w - 0.1 else DRY


## Mesh arrays of the water over tile `t`, or [] when the tile is dry.
static func tile(f: RegionPageField, t: int) -> Array:
	var ti := t % F.TILES
	var tj := t / F.TILES
	# A tile with no river node near it is skipped without looking at its cells.
	var any_node := false
	var n0 := RegionPageField.DESIGN_APRON
	for j in range(tj * 64 + n0, tj * 64 + n0 + 65, 4):
		for i in range(ti * 64 + n0, ti * 64 + n0 + 65, 4):
			if f.d_water[j * f.dg + i] > -999.0:
				any_node = true
				break
		if any_node:
			break
	if not any_node:
		return []
	var side := L + G * 2
	var tops := PackedFloat32Array()
	tops.resize(side * side)
	var any := false
	for j in side:
		for i in side:
			var w := top(f, ti * L + i - G, tj * L + j - G)
			tops[j * side + i] = w
			if w > -999.0 and i >= G and j >= G and i < G + L and j < G + L:
				any = true
	if not any:
		return []
	return mesh(f, tops, ti * L, tj * L, L, L)


## The region's water in Belorgard's own upper channel (RegionDesign.bel_reach: from its border down to where its
## own water begins), as mesh arrays, or [] when there is none. `f` is Belorgard's field: read, never changed. A
## lattice cell is wet where it lies within 3 m of the river's edge (Belorgard's own rule for its upper water) and
## its ground is under the reach's level there.
static func reach(d: RegionDesign, f: VoxelTerrainField) -> Array:
	if d.bel_reach.is_empty():
		return []
	var r: Rect2 = d.bel_reach["rect"]
	var li0 := int(floor((r.position.x - f.x0) * 2.0))
	var lj0 := int(floor((r.position.y - f.z0) * 2.0))
	var lw := int(ceil(r.size.x * 2.0))
	var lh := int(ceil(r.size.y * 2.0))
	var side := lw + G * 2
	var tops := PackedFloat32Array()
	tops.resize(side * (lh + G * 2))
	var any := false
	for j in lh + G * 2:
		for i in side:
			tops[j * side + i] = reach_top(d, f, li0 + i - G, lj0 + j - G)
			if tops[j * side + i] > -999.0:
				any = true
	if not any:
		return []
	return mesh(f, tops, li0, lj0, lw, lh)


## Water top (m) of lattice cell (li, lj) of Belorgard's field in the reach, or DRY.
static func reach_top(d: RegionDesign, f: VoxelTerrainField, li: int, lj: int) -> float:
	if li < 0 or lj < 0 or li >= F.N / 2 or lj >= F.N / 2:
		return DRY
	var x := (float(li) + 0.5) * 0.5 + f.x0
	var z := (float(lj) + 0.5) * 0.5 + f.z0
	if f.river_edge_at(x, z) >= 3.0:
		return DRY
	var w := d.bel_reach_level(x, z)
	if w < -999.0:
		return DRY
	var lo := 1 << 30
	for dj in 2:
		for di in 2:
			lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
	return w if float(lo) * 0.25 < w - 0.1 else DRY


const G := 4                           # a ring of neighbours: risers, and foam below a step


## Mesh arrays of the water over lattice cells [li0, li0 + lw) x [lj0, lj0 + lh) of `f`, from their tops and a ring
## of G more (`tops`, lw + 2G a row).
static func mesh(f: VoxelTerrainField, tops: PackedFloat32Array, li0: int, lj0: int, lw: int, lh: int) -> Array:
	var side := lw + G * 2
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nr: Vector3, col: Color, tuv: Vector2) -> void:
		var b := v.size()
		v.append(p0); v.append(p1); v.append(p2); v.append(p3)
		for _k in 4:
			n.append(nr)
			c.append(col)
			uv.append(tuv)
		ix.append(b); ix.append(b + 1); ix.append(b + 2); ix.append(b); ix.append(b + 2); ix.append(b + 3)
	for j in lh:
		var z0 := float(lj0 + j) * 0.5 + f.z0
		var i := 0
		while i < lw:
			var k := (j + G) * side + i + G
			var w: float = tops[k]
			if w < -999.0:
				i += 1
				continue
			var x0 := float(li0 + i) * 0.5 + f.x0
			# Broken water for a couple of metres below a step; cells by a step stay single so each can drop.
			var churn := 0.0
			var near := false
			for d in range(1, G + 1):
				for o: int in [-d, d, -d * side, d * side]:
					var w2: float = tops[k + o]
					if w2 > w + 0.01:
						churn = maxf(churn, 0.62 - 0.12 * float(d))
					if w2 > -999.0 and absf(w2 - w) > 0.01:
						near = true
			var bed := float(f.cell_h((li0 + i) * 2, (lj0 + j) * 2)) * 0.25
			var col := Color(snappedf(clampf((w - bed) / 1.6, 0.0, 1.0), 0.25), snappedf(churn, 0.125), 1.0, 1.0)
			var run := 1
			if not near:
				while i + run < lw:
					var k2 := k + run
					if absf(tops[k2] - w) > 0.001:
						break
					var stepped := false
					for d in range(1, G + 1):
						for o: int in [-d, d, -d * side, d * side]:
							var w3: float = tops[k2 + o]
							if w3 > -999.0 and absf(w3 - w) > 0.01:
								stepped = true
					if stepped:
						break
					var bed2 := float(f.cell_h((li0 + i + run) * 2, (lj0 + j) * 2)) * 0.25
					if absf(snappedf(clampf((w - bed2) / 1.6, 0.0, 1.0), 0.25) - col.r) > 0.01:
						break
					run += 1
			var x1 := x0 + 0.5 * float(run)
			quad.call(Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, w, z0 + 0.5), Vector3(x0, w, z0 + 0.5), Vector3.UP, col, Vector2.ZERO)
			# Risers down to lower water (a riffle's face), and to lower dry ground beside a step.
			if near:
				var fc := Color(col.r, 1.0, 0.0, 1.0)
				for d: Array in [[0, 1, Vector3(0, 0, 1)], [0, -1, Vector3(0, 0, -1)], [1, 0, Vector3(1, 0, 0)], [-1, 0, Vector3(-1, 0, 0)]]:
					var di := int(d[0])
					var dj := int(d[1])
					var nw: float = tops[k + dj * side + di]
					if nw < -999.0:
						var li := li0 + i + di
						var lj := lj0 + j + dj
						var gh := -(1 << 30)
						for cj in 2:
							for ci in 2:
								gh = maxi(gh, f.cell_h(li * 2 + ci, lj * 2 + cj))
						nw = float(gh) * 0.25
					if nw >= w - 0.001:
						continue
					var nr: Vector3 = d[2]
					if dj == 1:
						quad.call(Vector3(x1, w, z0 + 0.5), Vector3(x0, w, z0 + 0.5), Vector3(x0, nw, z0 + 0.5), Vector3(x1, nw, z0 + 0.5), nr, fc, Vector2(nw, w))
					elif dj == -1:
						quad.call(Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, nw, z0), Vector3(x0, nw, z0), nr, fc, Vector2(nw, w))
					elif di == 1:
						quad.call(Vector3(x1, w, z0), Vector3(x1, w, z0 + 0.5), Vector3(x1, nw, z0 + 0.5), Vector3(x1, nw, z0), nr, fc, Vector2(nw, w))
					else:
						quad.call(Vector3(x0, w, z0 + 0.5), Vector3(x0, w, z0), Vector3(x0, nw, z0), Vector3(x0, nw, z0 + 0.5), nr, fc, Vector2(nw, w))
			i += run
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	return arr
