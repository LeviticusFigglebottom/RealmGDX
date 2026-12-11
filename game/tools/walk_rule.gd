extends RefCounted
## The region walk rule: where the release controller's capsule can stand and which way it can walk on a
## voxel heightfield. Shared by game/tools/walkability.gd (the forest numbers) and the spikes/rig gates that
## check it against the controller (tests/test_slopes.gd: ramps; tests/test_routes.gd: the harness's own
## forest routes walked by the release PlayerController). The two copies (game/tools/walk_rule.gd,
## spikes/rig/tools/walk_rule.gd) are kept identical (line endings aside); test_routes checks that.
##
## proto 0.2's rule (in walkability.gd) let a capsule centre stand anywhere with no column within its radius
## more than 25 above it, and stepped between neighbouring centres whose ground differed by <= 4, with no
## going: a scarp rising 4 voxels per voxel counted as a ramp, and the controller stuck there (2 of 60
## routes walked by the controller; verifier F1).
##
## The capsule (radius 4.5) rests on its rounded bottom: over a cell it settles at the highest
## (column top - (R - sqrt(R^2 - d^2))) of the columns its disc covers, d = the distance from the cell's
## centre to the column. That rest height is what the feet follow. Uphill, the controller lifts at most a
## step (4) at a time and then needs going: over k cells the rest height may rise at most
## STEP + 0.5 + SLOPE * (k - 1) * (cell length). SLOPE and LIFT are calibrated by test_slopes (ramps walked and
## sprinted, along the grid and on the diagonal).

const R := 4.5
const STEP := 4.0             # one step-up
static var SLOPE := 1.1       # sustained rise per voxel of going after the first step (calibrated: test_slopes)
static var LIFT := 8.0        # the most the body may rest above its own column on a slope (calibrated: test_slopes)
const LOOK := 6               # cells looked ahead along each move for the going rule
const CAP_H := 26
static var LEGACY := false    # proto 0.2's rule (for the gates' before runs): disc dx^2+dz^2 <= 20, any
                              # column <= 25 above the centre, |ground step| <= 4, no going rule

static var _offs: Array = []  # [dx, dz, sag]: the disc's columns and how far the rounded bottom sags there


static func _disc() -> Array:
	if _offs.is_empty():
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				# nearest point of the column [dx, dx+1] x [dz, dz+1] to the cell centre (0.5, 0.5)
				var ex := maxf(absf(dx) - 0.5, 0.0)
				var ez := maxf(absf(dz) - 0.5, 0.0)
				var d := sqrt(ex * ex + ez * ez)
				if d < R:
					_offs.append([dx, dz, R - sqrt(R * R - d * d)])
	return _offs


## Feet height (y of the surface the capsule rests on, voxels) over every cell; gh = the top solid voxel's y.
static func rest_heights(gh: PackedInt32Array, nx: int, nz: int) -> PackedFloat32Array:
	var rest := PackedFloat32Array()
	rest.resize(nx * nz)
	if LEGACY:
		for i in nx * nz:
			rest[i] = gh[i] + 1
		return rest
	var offs := _disc()
	for z in nz:
		for x in nx:
			var best := -1e9
			for o: Array in offs:
				var xx: int = x + o[0]
				var zz: int = z + o[1]
				if xx < 0 or zz < 0 or xx >= nx or zz >= nz:
					continue
				var h: float = gh[zz * nx + xx] + 1 - o[2]
				if h > best:
					best = h
			rest[z * nx + x] = best
	return rest


## A capsule centre: the disc is clear of the body band (ball: columns with something solid in it), and
## the body does not rest more than LIFT above its own column (held up on an edge rather than standing).
static func feasible(ball: PackedByteArray, gh: PackedInt32Array, rest: PackedFloat32Array, nx: int, nz: int) -> PackedByteArray:
	var feas := PackedByteArray()
	feas.resize(nx * nz)
	var offs := _disc()
	for z in range(5, nz - 5):
		for x in range(5, nx - 5):
			var i := z * nx + x
			if LEGACY:
				var okl := ball[i] == 0
				for dz in range(-5, 6):
					for dx in range(-5, 6):
						if okl and dx * dx + dz * dz <= 20:
							var j := (z + dz) * nx + x + dx
							okl = ball[j] == 0 and gh[j] - gh[i] <= 25
				feas[i] = 1 if okl else 0
				continue
			if ball[i] == 1 or rest[i] - (gh[i] + 1) > LIFT:
				continue
			var ok := true
			for o: Array in offs:
				if ball[(z + o[1]) * nx + x + o[0]] == 1:
					ok = false
					break
			if ok:
				feas[i] = 1
	return feas


## May the capsule walk from cell a to its neighbour b (8-connected)? A step of rest height <= STEP either
## way, and uphill the going rule over the next LOOK cells in that direction.
static func can_step(feas: PackedByteArray, rest: PackedFloat32Array, nx: int, nz: int, a: Vector2i, b: Vector2i) -> bool:
	var ia := a.y * nx + a.x
	var ib := b.y * nx + b.x
	if LEGACY:
		return feas[ib] == 1 and absf(rest[ib] - rest[ia]) <= STEP
	if feas[ib] == 0 or absf(rest[ib] - rest[ia]) > STEP + 0.5:
		return false
	var d := b - a
	var len := 1.41421 if d.x != 0 and d.y != 0 else 1.0
	var r0 := rest[ia]
	for k in range(1, LOOK + 1):
		var q := a + d * k
		if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nz:
			break
		var iq := q.y * nx + q.x
		if feas[iq] == 0:
			break                                   # the path turns before then; judged from there
		if rest[iq] - r0 > STEP + 0.5 + SLOPE * (k - 1) * len:
			return false
	return true


const _NB8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


## A* over feasible capsule centres (8-connected, no corner cutting, can_step), bounded length. Binary heap.
## `inside` (optional): cells allowed (e.g. the forest). `path_out` (optional) receives the route a to b.
static func corridor(feas: PackedByteArray, rest: PackedFloat32Array, nx: int, nz: int, a: Vector2i, b: Vector2i, max_len: float, path_out = null, inside: PackedByteArray = PackedByteArray()) -> bool:
	var hf := PackedFloat64Array([0.0])
	var hc := PackedInt32Array([a.y * nx + a.x])
	var g := {a: 0.0}
	var par := {}
	var closed := {}
	var n := 0
	while hf.size() > 0 and n < 400000:
		var ci: int = hc[0]
		var last := hf.size() - 1
		hf[0] = hf[last]
		hc[0] = hc[last]
		hf.resize(last)
		hc.resize(last)
		var k := 0
		while true:
			var l := 2 * k + 1
			if l >= last:
				break
			var m := l + 1 if l + 1 < last and hf[l + 1] < hf[l] else l
			if hf[m] >= hf[k]:
				break
			var tf := hf[k]
			hf[k] = hf[m]
			hf[m] = tf
			var tc := hc[k]
			hc[k] = hc[m]
			hc[m] = tc
			k = m
		var cur := Vector2i(ci % nx, ci / nx)
		if closed.has(cur):
			continue
		n += 1
		if cur == b:
			if path_out != null:
				var p := b
				while p != a:
					(path_out as Array).append(p)
					p = par[p]
				(path_out as Array).append(a)
				(path_out as Array).reverse()
			return true
		closed[cur] = true
		for d: Vector2i in _NB8:
			var q := cur + d
			if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nz or closed.has(q):
				continue
			if not inside.is_empty() and inside[q.y * nx + q.x] == 0:
				continue
			if d.x != 0 and d.y != 0 and (feas[cur.y * nx + q.x] == 0 or feas[q.y * nx + cur.x] == 0):
				continue                        # no corner cutting
			if not can_step(feas, rest, nx, nz, cur, q):
				continue
			var ng: float = g[cur] + (1.41421 if d.x != 0 and d.y != 0 else 1.0)
			if ng + Vector2(q).distance_to(Vector2(b)) > max_len:
				continue
			if not g.has(q) or ng < g[q]:
				g[q] = ng
				par[q] = cur
				hf.append(ng + Vector2(q).distance_to(Vector2(b)))
				hc.append(q.y * nx + q.x)
				var c := hf.size() - 1
				while c > 0:
					var pp := (c - 1) / 2
					if hf[pp] <= hf[c]:
						break
					var tf := hf[pp]
					hf[pp] = hf[c]
					hf[c] = tf
					var tc := hc[pp]
					hc[pp] = hc[c]
					hc[c] = tc
					c = pp
	return false
