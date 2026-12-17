class_name RegionSites
extends RefCounted
## The sites that stand in the country outside Belorgard, and their craft on a streamed page
## (docs/slice/b1/PADS.md).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const BEL_HALF := 256.0


## How far a pad can change a cell from its centre along each axis (m): its extent, its apron, the cell pass's
## margin and one more metre.
static func pad_reach(pad: PackedFloat64Array, at := 0) -> Vector2:
	var reach := maxf(pad[at + 2], 0.0) + pad[at + 7] + float(F.MARGIN) * F.CELL + 1.0
	return Vector2(pad[at + 5] + reach, pad[at + 6] + reach)


## Belorgard's cells are frozen: a pad may not reach them, nor leave the open pages.
static func pad_allowed(design: RegionDesign, pad: PackedFloat64Array, at := 0) -> bool:
	var reach := pad_reach(pad, at)
	var x := pad[at]
	var z := pad[at + 1]
	if absf(x) - reach.x < BEL_HALF and absf(z) - reach.y < BEL_HALF:
		return false
	var e := design.extent()
	return x - reach.x > e.position.x and z - reach.y > e.position.y and x + reach.x < e.end.x and z + reach.y < e.end.y
