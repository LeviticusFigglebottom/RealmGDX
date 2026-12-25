class_name EarthSnap
extends RefCounted
## A copy of one plot's ground for a worker (EarthLedger.plot_copy): 34 x 34 columns, the plot and one cell round it.

const W := 34

var plot := Vector2i.ZERO
var seed_val := 1
var h := PackedInt32Array()           # natural top, in cells
var m := PackedByteArray()            # the field's cell byte (material * 4 + shade)
var t := PackedByteArray()            # 1: the surface is altered
var o := PackedByteArray()            # 1: a lode comes to the day here: drawn by cells, though nobody has touched it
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
	field = null
	bare()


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
