extends RefCounted
## What grows on a burial plain follows its graves: asphodel along the rows and about the barrows' feet, grass between the
## stones, nothing tall on the processional way, no tree on a grave or within a rider's reach of the way.
## The fields are RegionDesign.necropolis_in's (region_necropolis.gd names their keys); a land without them grows as its list says.

const LAND := "necropolis_plain"
const ROW_M := 1.7                    # a row's strip to either side of its line: the grave and a step before it
const WAY_TREE_M := 3.2               # a rider passes under no bough
const FOOT_M := 2.4                   # the ring about a barrow where the dead are remembered


## The fields that touch `r`, or none where the design knows no burial plains.
static func fields(design: RegionDesign, r: Rect2) -> Array:
	# signal_fit: ok the burial plains' graves come with the worldgen branch prod-worldgen-forms; till then there are none
	return design.call(&"necropolis_in", r) if is_instance_valid(design) and design.has_method(&"necropolis_in") else []


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## x: metres from the nearest way's edge, negative on it. y: 1 on a row of graves or at a barrow's foot, falling to 0.
static func at(fs: Array, p: Vector2) -> Vector2:
	var out := Vector2(INF, 0.0)
	for f: Dictionary in fs:
		var pts: PackedVector2Array = f["way"]["pts"]
		for i in range(1, pts.size()):
			out.x = minf(out.x, _seg(p, pts[i - 1], pts[i]) - float(f["way"]["width"]) * 0.5)
		for row: Dictionary in f["rows"]:
			var half: Vector2 = (row["dir"] as Vector2) * (float(row["length"]) * 0.5)
			out.y = maxf(out.y, 1.0 - _seg(p, (row["pos"] as Vector2) - half, (row["pos"] as Vector2) + half) / ROW_M)
		for b: Dictionary in f["barrows"]:
			var off := p.distance_to(b["pos"]) - float(b["r"])
			if off > -0.5:
				out.y = maxf(out.y, (1.0 - off / FOOT_M) * 0.7)
	return out


## May no tree or bush stand at p?
static func bars_tree(fs: Array, p: Vector2) -> bool:
	if fs.is_empty():
		return false
	var a := at(fs, p)
	return a.x < WAY_TREE_M or a.y > 0.0
