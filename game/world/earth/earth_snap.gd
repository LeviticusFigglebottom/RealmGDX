class_name EarthSnap
extends RefCounted
## A copy of one plot's ground for a worker (EarthLedger.plot_copy): 34 x 34 columns, the plot and one cell round it.

const W := 34

var plot := Vector2i.ZERO
var seed_val := 1
var h := PackedInt32Array()           # natural top, in cells
var m := PackedByteArray()            # the field's cell byte (material * 4 + shade)
var t := PackedByteArray()            # 1: the surface is altered
var e: Dictionary[int, int] = {}      # (y + 2048) << 12 | j << 6 | i -> material


func mat(i: int, y: int, j: int) -> int:
	var v: int = e.get(((y + 2048) << 12) | (j << 6) | i, -1)
	if v >= 0:
		return v
	var k: int = j * W + i
	return EarthStrata.natural(plot.x * 32 - 1 + i, y, plot.y * 32 - 1 + j, h[k], m[k] >> 2, seed_val)


## `solid`, with nothing outside the copied ground.
func solid_in(i: int, y: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < W and j < W and solid(i, y, j)


func solid(i: int, y: int, j: int) -> bool:
	var v: int = e.get(((y + 2048) << 12) | (j << 6) | i, -1)
	return v > 0 if v >= 0 else y < h[j * W + i]
