class_name EarthSnap
extends RefCounted
## A copy of one plot's ground for a worker (EarthLedger.plot_copy): 34 x 34 columns, the plot and one cell round it.

const W := 34

## Tests only: natural slopes are taken for the steps of their cells, as before 24 December.
static var planted_steps := false

var plot := Vector2i.ZERO
var seed_val := 1
var h := PackedInt32Array()           # natural top, in cells
var m := PackedByteArray()            # the field's cell byte (material * 4 + shade)
var t := PackedByteArray()            # 1: the surface is altered
var o := PackedByteArray()            # 1: a lode comes to the day here: drawn by cells, though nobody has touched it
var n := PackedFloat32Array()         # 17 x 17 nodes of the walked floor (m), 0.5 m apart: VoxelTerrainField.node_height
var b := PackedFloat32Array()         # (W + 1) x (W + 1) corners of the cells on the natural slope (m), NAN where there is none
var r := PackedByteArray()            # 1: the column's top is not a step but lies on that slope (VoxelTerrainField.cell_bends)
var field: VoxelTerrainField = null    # where `fill` is to read nature's columns from, null when they are here
var lodes: Array[EarthLode] = []      # the ore bodies near by (never changed once made)
var e: Dictionary[int, int] = {}      # (y + 2048) << 12 | j << 6 | i -> material


## Reads nature's columns. On a worker (as VoxelTerrainMesher.build_tile reads the field there).
func fill() -> void:
	if not is_instance_valid(field):
		return
	h.resize(W * W)
	m.resize(W * W)
	var ci: int = plot.x * 32 - 1 - roundi(field.x0 / 0.25)
	var cj: int = plot.y * 32 - 1 - roundi(field.z0 / 0.25)
	for j in W:
		for i in W:
			h[j * W + i] = field.cell_h(ci + i, cj + j)
			m[j * W + i] = field.cell_m(ci + i, cj + j)
	n.resize(17 * 17)
	for b1 in 17:
		for a1 in 17:
			n[b1 * 17 + a1] = field.node_height((ci + 1) / 2 + a1, (cj + 1) / 2 + b1)
	b.resize((W + 1) * (W + 1))
	b.fill(NAN)
	r.resize(W * W)
	if not field.bends.is_empty():
		for j in W:
			for i in W:
				if field.cell_bends(ci + i, cj + j):
					slope(field, i, j, ci, cj)
	field = null
	bare()


## Column (i, j) lies on `f`'s natural slope; `ci`, `cj`: the copy's first cell in the field's own count.
func slope(f: VoxelTerrainField, i: int, j: int, ci: int, cj: int) -> void:
	r[j * W + i] = 1
	for q in 4:
		var k: int = (j + (q >> 1)) * (W + 1) + i + (q & 1)
		if is_nan(b[k]):
			b[k] = f.bend_at(float(ci + i + (q & 1)), float(cj + j + (q >> 1))) * 0.25


## The top (m) of an unaltered column at its corner (0 or 1, 0 or 1): the slope's where it lies on one, else the step's.
func top_at(i: int, j: int, di: int, dj: int) -> float:
	var k: int = j * W + i
	if not r.is_empty() and r[k] != 0 and not planted_steps:
		return b[(j + dj) * (W + 1) + i + di]
	return float(h[k]) * 0.25


## Marks the columns where a lode lies bare.
func bare() -> void:
	o.resize(W * W)
	for l: EarthLode in lodes:
		for j in W:
			for i in W:
				if l.at(plot.x * 32 - 1 + i, h[j * W + i] - 1, plot.y * 32 - 1 + j) > 0:
					o[j * W + i] = 1


func mat(i: int, y: int, j: int) -> int:
	var v: int = e.get(((y + 2048) << 12) | (j << 6) | i, -1)
	if v >= 0:
		return v
	var k: int = j * W + i
	return EarthStrata.natural(plot.x * 32 - 1 + i, y, plot.y * 32 - 1 + j, h[k], m[k] >> 2, seed_val, lodes)


## `solid`, with nothing outside the copied ground.
func solid_in(i: int, y: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < W and j < W and solid(i, y, j)


func solid(i: int, y: int, j: int) -> bool:
	var v: int = e.get(((y + 2048) << 12) | (j << 6) | i, -1)
	return v > 0 if v >= 0 else y < h[j * W + i]
