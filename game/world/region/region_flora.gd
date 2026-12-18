extends RefCounted
## Which tree, shrub or rock stands at a scatter point of a region page (docs/cloud/l/FLORA.md). Each point asks
## RegionDesign.biome_pick for its biome (dithered and clumpy, so two biomes interfinger over tens of metres) and
## draws from that biome's lists in data/themes/fantasy/lands/biome_flora.json: how dense, how the trees gather
## (forest, copse, groves, scattered), lone trees, stands of one species, waterside trees by rivers. A biome the data
## does not list answers "legacy" and the scatter keeps Belorgard's shared variants for it.
##
## Pure: a function of the design, the point, its lattice cell and the page seed. Any thread.

var design: RegionDesign
var data := {}
var salt := 17
var stand_scale := 0.024
var entries: Array = []              # per design.biome_ids index: Dictionary or null
var names: Array = []                # every variant the region's biomes name (built by BiomeFloraSet)


func _init(p_design: RegionDesign, p_data: Dictionary) -> void:
	design = p_design
	data = p_data
	salt = int(data.get("salt", 17))
	stand_scale = float(data.get("stand_scale", 0.024))
	var table: Dictionary = data.get("biomes", {})
	var seen := {}
	for id: Variant in design.biome_ids:
		var e: Variant = table.get(String(id))
		if e is Dictionary:
			var ed := _prepare(e)
			entries.append(ed)
			for key in ["trees", "under", "rocks", "waterside"]:
				for v: String in (ed[key] as Array)[0]:
					seen[v] = true
		else:
			entries.append(null)
	names = seen.keys()
	names.sort()


## VoxelOverworld._h2, the scatter's own hash.
static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


## Lists as [names, cumulative weights] for weighted draws.
static func _prepare(e: Dictionary) -> Dictionary:
	var out := e.duplicate()
	for key in ["trees", "under", "rocks", "waterside"]:
		var src: Dictionary = e.get(key, {})
		var ks: Array = src.keys()
		ks.sort()
		var cum := PackedFloat32Array()
		var acc := 0.0
		for k: String in ks:
			acc += float(src[k])
			cum.append(acc)
		out[key] = [ks, cum]
	return out


static func _draw(list: Array, u: float) -> String:
	var ks: Array = list[0]
	var cum: PackedFloat32Array = list[1]
	if ks.is_empty():
		return ""
	var t := u * cum[cum.size() - 1]
	for i in cum.size():
		if t < cum[i]:
			return ks[i]
	return ks[ks.size() - 1]


## The biome index whose flora stands at (x, z).
func biome_at(x: float, z: float) -> int:
	return design.biome_pick(x, z, salt)


## [] for a biome the data does not list (the caller keeps Belorgard's rule); [""] for nothing here; else
## [variant, is_tree]. `b` is the design's sample_biome at the point, `copse` and `clump` the scatter's own noises.
func choose(x: float, z: float, gi: int, gj: int, s: int, b: Dictionary, road: float, clump: float, copse: float) -> Array:
	var bi := biome_at(x, z)
	if bi < 0 or bi >= entries.size() or entries[bi] == null:
		return []
	var e: Dictionary = entries[bi]
	var fw := clampf(float(b["forest_weight"]) * float(e.get("forest_mul", 1.0)) + float(e.get("forest_add", 0.0)), 0.0, 0.95)
	if float(b.get("reed_weight", 0.0)) > 0.5:
		fw = 0.0                                       # the river's own edge: reeds and cover only
	var rw := float(b["rock_weight"])
	var waterside := String(b["tree_species"]) == "willow" and not ((e["waterside"] as Array)[0] as Array).is_empty()
	var p_tree := 0.0
	match String(e.get("cluster", "copse")):
		"forest", "copse":
			p_tree = clampf(fw * 1.25 - 0.16, 0.0, 0.85) * (0.35 + clump * 1.1)
			if fw < 0.3:
				p_tree = 0.42 if copse > 0.74 else (0.10 if (road > 5.0 and road < 9.0 and copse > 0.5) else 0.004)
				if b.has("copse"):
					p_tree *= float(b["copse"])
		"groves":
			var gs := float(e.get("grove_scale", 0.035))
			var grove := ValleyLandscapeBuilder._vnoise(x * gs + 3.0, z * gs - 7.0, s + 227 + bi * 13)
			p_tree = float(e.get("grove_p", 0.5)) * (0.6 + fw) if grove > float(e.get("grove_cut", 0.6)) else 0.0
		"scattered":
			p_tree = float(e.get("scatter_p", 0.005)) * (0.5 + fw * 2.0)
	p_tree = maxf(p_tree, float(e.get("lone_tree", 0.0)))
	if waterside:
		p_tree = maxf(p_tree, 0.18)
	var roll := _h2(gi, gj, s + 3)
	if roll < p_tree:
		var mix := ValleyLandscapeBuilder._vnoise(x * stand_scale + 8.0, z * stand_scale - 2.0, s + 19 + bi * 7) * 0.7 + _h2(gi, gj, s + 4) * 0.3
		var v := _draw(e["waterside"] if waterside else e["trees"], clampf(mix, 0.0, 0.9999))
		return [v, true] if v != "" else [""]
	var p_under := (fw * 0.30 + (0.10 if copse > 0.7 else 0.012) + rw * 0.05) * float(e.get("under_mul", 1.0)) + float(e.get("under_add", 0.0))
	if roll < p_tree + p_under:
		var pk := _h2(gi, gj, s + 6)
		var rocks: Array = e["rocks"]
		var v2 := ""
		if pk < float(e.get("rock_share", 0.15)) + rw * 0.5 and not (rocks[0] as Array).is_empty():
			v2 = _draw(rocks, _h2(gi, gj, s + 8))
		else:
			v2 = _draw(e["under"], _h2(gi, gj, s + 9))
		return [v2, false] if v2 != "" else [""]
	return [""]
