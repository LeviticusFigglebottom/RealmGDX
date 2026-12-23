extends RefCounted
## Helpers for the landform gates and pictures (test_region_landforms.gd, landform_pictures.gd): a region plan with its
## biome lattice replaced (one biome everywhere, or two split along x), and height grids read off a design.
## Use: const Probe := preload("res://world/region/tools/landform_probe.gd").

const D := preload("res://world/region/region_design.gd")


## `plan` with its biomes replaced: `ids` (one or two biome ids); with two, the first holds x < split_x and the second
## x > split_x, blended over `blend_m`. The planner's other records (river, roads, hamlets) are kept.
static func forced_plan(plan: Dictionary, ids: Array, split_x := 0.0, blend_m := 60.0) -> Dictionary:
	var p := plan.duplicate(false)
	var b: Dictionary = (plan["biomes"] as Dictionary).duplicate(false)
	var n := int(b["n"])
	var cell := float(b["cell_m"])
	var org := float(b["origin"])
	var k := ids.size()
	var data := PackedByteArray()
	data.resize(n * n * k)
	for j in n:
		for i in n:
			var o := (j * n + i) * k
			if k == 1:
				data[o] = 255
			else:
				var x := org + float(i) * cell
				var w := clampf((x - split_x) / blend_m + 0.5, 0.0, 1.0)
				data[o + 1] = int(round(w * 255.0))
				data[o] = 255 - data[o + 1]
	b["ids"] = ids.duplicate()
	b["data"] = data
	b["share"] = []
	p["biomes"] = b
	return p


## A design over `plan`, set up like the region's (native when there is a matching kernel).
static func design_for(bel: ValleyLandscapeBuilder, seed_v: int, plan: Dictionary, use_native := true) -> RegionDesign:
	var d := RegionDesign.new()
	d.setup(bel, seed_v, plan, use_native)
	return d


## Design heights on a w x h grid of `step` metres from (x0, z0), row by row.
static func height_grid(d: RegionDesign, x0: float, z0: float, w: int, h: int, step: float) -> PackedFloat64Array:
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	xs.resize(w * h)
	zs.resize(w * h)
	for j in h:
		for i in w:
			xs[j * w + i] = x0 + float(i) * step
			zs[j * w + i] = z0 + float(j) * step
	return d.design_heights(xs, zs)


## One node's numbers [h, O_* ...] (the kernel's when it is there).
static func node_values(d: RegionDesign, x: float, z: float) -> PackedFloat64Array:
	if d.native != null:
		return d.native.call(&"node_values", x, z)
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var h := d.node(x, z, o)
	var out := PackedFloat64Array([h])
	out.append_array(o)
	return out
