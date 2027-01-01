extends RefCounted
## A man's body walked over a grown body (docs/cloud/PLACE_BODIES.md, point 6): he is half a metre broad and a metre and
## three quarters high, steps up one voxel of an eighth (a riser of two holds him), falls as far as he falls. `reach` gives every place he comes to from the way in
## and those of them he can not come back from.

const CELL := 2                 # voxels
const TALL := 14
const STEP := 1
const HOP := 7                 # ... and pulls himself up from a jump (the hop and the mantle of everybody: a metre), to get out of where he fell

var c: PoiCanvas
var land := PackedInt32Array()
var nx := 0
var nz := 0
var gaps: Array = []            # per cell: [floor0, ceiling0, floor1, ceiling1, ...] from the ground up
var seen := {}                  # node (Vector3i: cell, layer, cell) -> true
var back := {}                  # node -> Array of the nodes that lead to it


## `ground`: the first free layer of the land a column (PoiBody's `land`), empty where it is flat.
func _init(canvas: PoiCanvas, ground := PackedInt32Array()) -> void:
	c = canvas
	land = ground
	nx = c.sx / CELL
	nz = c.sz / CELL
	gaps.resize(nx * nz)
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	for q in nz:
		for p in nx:
			var a := p * CELL + q * CELL * c.sx
			var fl := c.gy if land.is_empty() else maxi(maxi(land[a], land[a + 1]), maxi(land[a + c.sx], land[a + c.sx + 1]))
			var top := fl - 1
			for d: int in [0, 1, c.sx, c.sx + 1]:
				top = maxi(top, c.vol.get_column_top((a + d) % c.sx, (a + d) / c.sx))
			var out := PackedInt32Array()
			for y in range(fl, top + 1):
				var at := a + y * lay
				if (data[at] | data[at + 1] | data[at + c.sx] | data[at + c.sx + 1]) != 0:
					if y - fl >= TALL:
						out.append(fl)
						out.append(y)
					fl = y + 1
			out.append(fl)
			out.append(9999)
			gaps[p + q * nx] = out


## The layer he stands on when he comes to a node from height y, or -1.
func _at(p: int, q: int, y: int) -> int:
	if p < 1 or q < 1 or p >= nx - 2 or q >= nz - 2:
		return -1
	var hi := 0
	var ceil_y := 9999
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var g: PackedInt32Array = gaps[p + d.x + (q + d.y) * nx]
		var n := g.size() - 2
		while n >= 0 and g[n] > y + STEP:
			n -= 2
		if n < 0 or g[n + 1] < y + TALL:
			return -1
		hi = maxi(hi, g[n])
		ceil_y = mini(ceil_y, g[n + 1])
	return hi if ceil_y - maxi(hi, y) >= TALL else -1


## Walks from the whole front edge. Returns the nodes he cannot come back from.
func reach() -> Array:
	var open: Array[Vector3i] = []
	for p in range(nx / 2 - 6, nx / 2 + 7):
		var y := _at(p, nz - 4, c.gy if land.is_empty() else land[p * CELL + (nz - 4) * CELL * c.sx])
		if y >= 0:
			open.append(Vector3i(p, y, nz - 4))
	var starts := open.duplicate()
	for s: Vector3i in starts:
		seen[s] = true
	var head := 0
	while head < open.size():
		var a := open[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var y2 := _at(a.x + d.x, a.z + d.y, a.y)
			if y2 < 0:
				continue
			var b := Vector3i(a.x + d.x, y2, a.z + d.y)
			if not back.has(b):
				back[b] = []
			(back[b] as Array).append(a)
			if not seen.has(b):
				seen[b] = true
				open.append(b)
	var home := {}
	var bq: Array[Vector3i] = []
	for s2: Vector3i in starts:
		home[s2] = true
		bq.append(s2)
	head = 0
	while head < bq.size():
		var e := bq[head]
		head += 1
		for f: Vector3i in back.get(e, []):
			if not home.has(f):
				home[f] = true
				bq.append(f)
		# Whoever stands lower beside it gets up here from a jump.
		for d2: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			for down in range(1, HOP + 1):
				var l := Vector3i(e.x + d2.x, e.y - down, e.z + d2.y)
				if seen.has(l) and not home.has(l):
					home[l] = true
					bq.append(l)
	var held: Array = []
	for g: Vector3i in seen:
		if not home.has(g):
			held.append(g)
	return held


func metres(n: Vector3i) -> Vector3:
	return Vector3(float(n.x * CELL + 2 - c.cx), float(n.y - c.gy), float(n.z * CELL + 2 - c.cz)) * PoiCanvas.S


## Did he come within an arm's length of a point?
func came_to(p: Vector3, r := 0.9) -> bool:
	var ri := int(ceil(r / PoiCanvas.S / CELL))
	var p0 := c.vi(p.x) / CELL
	var q0 := c.vk(p.z) / CELL
	var y0 := c.vy(p.y)
	for dq in range(-ri, ri + 1):
		for dp in range(-ri, ri + 1):
			for dy in range(-6, 7):
				if seen.has(Vector3i(p0 + dp, y0 + dy, q0 + dq)):
					return true
	return false
