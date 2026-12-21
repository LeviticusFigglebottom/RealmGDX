class_name WaterSurface
extends RefCounted
## The mesh of a stretch of voxel water (voxel_water.gdshader), shared by Belorgard (VoxelOverworld) and the region's pages
## (RegionWater): flat quads on the 0.5 m lattice, at most RUN cells long, a face down every step, and a wet rim on the
## ground beside it. Depth, the distance to the bank, the current and the broken water are read at the lattice's corners,
## so they run smoothly over the quads and the shader draws the voxels.
##   COLOR  r depth (0..1 over DEPTH_M), g churn, b how far along a falls' ledge, a 1 water / 0 the wet rim
##   UV     a flat quad: (metres to the bank up to SHORE_M, 0); a falling face: (foot, lip); the rim: (0 at the water .. 1, 0)
##   UV2    the current (m/s, x and z); on a falling face (0, 0)
## Pure: any thread.

const DEPTH_M := 2.4
const SHORE_M := 3.5
const RUN := 4
const G := 8                           # the ring of neighbour cells `tops` carries: the bank's distance, a riffle's foam
const RIM_UP := 0.55                   # ground up to this far over the water is wet at the waterline


## `tops`: water top (m) per lattice cell, -1000 dry, (lw + 2G) x (lh + 2G) from cell (li0 - G, lj0 - G). `churn_at`:
## Callable(x, z, top) -> float of the caller's own broken water (falls), or an empty Callable. `skip`: Callable(z, top) ->
## bool, cells another mesh draws.
static func mesh(f: VoxelTerrainField, tops: PackedFloat32Array, li0: int, lj0: int, lw: int, lh: int, flow: WaterFlow,
		churn_at := Callable(), skip := Callable()) -> Array:
	var side := lw + G * 2
	var rows := lh + G * 2
	# Metres to the nearest dry cell, by two chamfer passes.
	var shore := PackedFloat32Array()
	shore.resize(side * rows)
	for k in side * rows:
		shore[k] = 0.0 if tops[k] < -999.0 else 99.0
	for j in rows:
		for i in side:
			var k := j * side + i
			var d := shore[k]
			if d <= 0.0:
				continue
			if i > 0:
				d = minf(d, shore[k - 1] + 0.5)
			if j > 0:
				d = minf(d, shore[k - side] + 0.5)
				if i > 0:
					d = minf(d, shore[k - side - 1] + 0.7)
				if i < side - 1:
					d = minf(d, shore[k - side + 1] + 0.7)
			shore[k] = d
	for j in range(rows - 1, -1, -1):
		for i in range(side - 1, -1, -1):
			var k := j * side + i
			var d := shore[k]
			if d <= 0.0:
				continue
			if i < side - 1:
				d = minf(d, shore[k + 1] + 0.5)
			if j < rows - 1:
				d = minf(d, shore[k + side] + 0.5)
				if i < side - 1:
					d = minf(d, shore[k + side + 1] + 0.7)
				if i > 0:
					d = minf(d, shore[k + side - 1] + 0.7)
			shore[k] = d
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	# Corner values, made when first asked: [depth, bank, flow x, flow z, wake].
	var memo := {}
	var corner := func(ci: int, cj: int, w: float) -> Array:
		var key := ci + cj * 4096
		var hit: Variant = memo.get(key)
		if hit != null:
			return hit
		var dep := 0.0
		var sh := 0.0
		var m := 0
		for q in 4:
			var k := (cj + G - 1 + (q >> 1)) * side + ci + G - 1 + (q & 1)
			sh += shore[k]
			if tops[k] > -999.0:
				dep += maxf(tops[k] - float(f.cell_h((li0 + ci - 1 + (q & 1)) * 2, (lj0 + cj - 1 + (q >> 1)) * 2)) * 0.25, 0.0)
				m += 1
		var x := float(li0 + ci) * 0.5 + f.x0
		var z := float(lj0 + cj) * 0.5 + f.z0
		var fl := flow.at(x, z) if flow != null else Vector2.ZERO
		var out := [clampf(dep / 4.0 / DEPTH_M, 0.0, 1.0), minf(sh * 0.25, SHORE_M), fl.x, fl.y, flow.wake_at(x, z, fl) if flow != null else 0.0]
		memo[key] = out
		return out
	var quad := func(p: Array, nr: Vector3, cols: Array, uvs: Array, fls: Array) -> void:
		var b := v.size()
		for q in 4:
			v.append(p[q])
			n.append(nr)
			c.append(cols[q])
			uv.append(uvs[q])
			uv2.append(fls[q])
		ix.append(b); ix.append(b + 1); ix.append(b + 2); ix.append(b); ix.append(b + 2); ix.append(b + 3)
	var none := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for j in lh:
		var z0 := float(lj0 + j) * 0.5 + f.z0
		var i := 0
		while i < lw:
			var k := (j + G) * side + i + G
			var w: float = tops[k]
			var x0 := float(li0 + i) * 0.5 + f.x0
			if w < -999.0:
				_rim(f, tops, shore, k, side, li0 + i, lj0 + j, quad, none)
				i += 1
				continue
			if skip.is_valid() and bool(skip.call(z0 + 0.25, w)):
				i += 1
				continue
			# Broken water for a couple of metres below a step; cells by a step stay single so each can drop.
			var near := false
			var step_churn := 0.0
			for d in range(1, 5):
				for o: int in [-d, d, -d * side, d * side]:
					var w2: float = tops[k + o]
					if w2 > w + 0.01:
						step_churn = maxf(step_churn, 0.62 - 0.12 * float(d))
					if w2 > -999.0 and absf(w2 - w) > 0.01:
						near = true
			var run := 1
			if not near:
				while run < RUN and i + run < lw and (li0 + i + run) % RUN != 0:
					if absf(tops[k + run] - w) > 0.001:
						break
					var stepped := false
					for d in range(1, 5):
						for o: int in [d, -d * side, d * side]:
							var w3: float = tops[k + run + o]
							if w3 > -999.0 and absf(w3 - w) > 0.01:
								stepped = true
					if stepped:
						break
					run += 1
			var x1 := x0 + 0.5 * float(run)
			var cols: Array = []
			var uvs: Array = []
			var fls: Array = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + run, j), Vector2i(i + run, j + 1), Vector2i(i, j + 1)]:
				var a: Array = corner.call(q.x, q.y, w)
				var ch := maxf(step_churn, float(a[4]))
				if churn_at.is_valid():
					ch = maxf(ch, float(churn_at.call(float(li0 + q.x) * 0.5 + f.x0, float(lj0 + q.y) * 0.5 + f.z0, w)))
				cols.append(Color(a[0], minf(ch, 0.98), 1.0, 1.0))
				uvs.append(Vector2(a[1], 0.0))
				fls.append(Vector2(a[2], a[3]))
			quad.call([Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, w, z0 + 0.5), Vector3(x0, w, z0 + 0.5)], Vector3.UP, cols, uvs, fls)
			if near:
				_faces(f, tops, k, side, li0 + i, lj0 + j, w, (cols[0] as Color).r, quad, none)
			i += run
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


## Faces down to lower water (a riffle's face), and to lower dry ground beside a step.
static func _faces(f: VoxelTerrainField, tops: PackedFloat32Array, k: int, side: int, li: int, lj: int, w: float, depth: float, quad: Callable, none: Array) -> void:
	var x0 := float(li) * 0.5 + f.x0
	var z0 := float(lj) * 0.5 + f.z0
	var x1 := x0 + 0.5
	var z1 := z0 + 0.5
	var fc := Color(depth, 1.0, 0.0, 1.0)
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var nw: float = tops[k + d.y * side + d.x]
		if nw < -999.0:
			var gh := -(1 << 30)
			for q in 4:
				gh = maxi(gh, f.cell_h((li + d.x) * 2 + (q & 1), (lj + d.y) * 2 + (q >> 1)))
			nw = float(gh) * 0.25
		if nw >= w - 0.001:
			continue
		var p: Array
		if d.y == 1:
			p = [Vector3(x1, w, z1), Vector3(x0, w, z1), Vector3(x0, nw, z1), Vector3(x1, nw, z1)]
		elif d.y == -1:
			p = [Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, nw, z0), Vector3(x0, nw, z0)]
		elif d.x == 1:
			p = [Vector3(x1, w, z0), Vector3(x1, w, z1), Vector3(x1, nw, z1), Vector3(x1, nw, z0)]
		else:
			p = [Vector3(x0, w, z1), Vector3(x0, w, z0), Vector3(x0, nw, z0), Vector3(x0, nw, z1)]
		var t := Vector2(nw, w)
		quad.call(p, Vector3(d.x, 0, d.y), [fc, fc, fc, fc], [t, t, t, t], none)


## The wet rim: on dry ground that stands less than RIM_UP over water beside it, a dark film over each 0.25 m cell, fading
## away from the waterline. It lies a hair over the ground in the water's own draw.
static func _rim(f: VoxelTerrainField, tops: PackedFloat32Array, shore: PackedFloat32Array, k: int, side: int, li: int, lj: int, quad: Callable, none: Array) -> void:
	var wl := -1000.0
	for o: int in [-1, 1, -side, side, -side - 1, -side + 1, side - 1, side + 1]:
		wl = maxf(wl, tops[k + o])
	if wl < -999.0:
		return
	var wet := func(ci: int, cj: int) -> float:         # wetness at a cell corner: 1 where water touches it
		var a := 0
		for q in 4:
			var ti := k + (0 if (ci - (1 - (q & 1))) >= 0 and (ci - (1 - (q & 1))) < 2 else (-1 if ci - (1 - (q & 1)) < 0 else 1)) \
				+ (0 if (cj - (1 - (q >> 1))) >= 0 and (cj - (1 - (q >> 1))) < 2 else (-side if cj - (1 - (q >> 1)) < 0 else side))
			if tops[ti] > -999.0:
				a += 1
		return minf(float(a) * 0.6, 1.0)
	for q in 4:
		var di := q & 1
		var dj := q >> 1
		var y := float(f.cell_h(li * 2 + di, lj * 2 + dj)) * 0.25
		if y > wl + RIM_UP or y < wl - 0.12:
			continue
		var x0 := float(li) * 0.5 + f.x0 + float(di) * 0.25
		var z0 := float(lj) * 0.5 + f.z0 + float(dj) * 0.25
		var hi := 1.0 - (y - wl) / (RIM_UP + 0.1)
		var cols: Array = []
		var uvs: Array = []
		for e: Vector2i in [Vector2i(di, dj), Vector2i(di + 1, dj), Vector2i(di + 1, dj + 1), Vector2i(di, dj + 1)]:
			cols.append(Color(0.0, 0.0, 0.0, 0.0))
			uvs.append(Vector2(1.0 - float(wet.call(e.x, e.y)) * clampf(hi, 0.0, 1.0), 0.0))
		quad.call([Vector3(x0, y + 0.03, z0), Vector3(x0 + 0.25, y + 0.03, z0), Vector3(x0 + 0.25, y + 0.03, z0 + 0.25), Vector3(x0, y + 0.03, z0 + 0.25)],
			Vector3.UP, cols, uvs, none)
