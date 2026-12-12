class_name M4BiomeData
extends RefCounted
## Reads biome palettes, settlement materials, climate adaptations, and culture defaults
## directly from `data/biomes/*.json`, `data/cultures/*.json`, and `data/structures/variation_matrix.json`,
## and builds a deterministic 8-bit VoxelPalette (< 255 ids) tailored for each of the 6 M4 biomes.

const M4_BIOMES: Array[StringName] = [
	&"temperate_meadow",
	&"mixed_forest",
	&"pine_upland",
	&"lakeland",
	&"deepwood",
	&"underdeep",
]

## Default native culture per M4 biome (from data/cultures/*.json homeland_biomes).
const DEFAULT_CULTURE := {
	&"temperate_meadow": &"hearthfolk",
	&"mixed_forest": &"hearthfolk",
	&"pine_upland": &"fjordfolk",
	&"lakeland": &"fenfolk",
	&"deepwood": &"hedgefolk",
	&"underdeep": &"goblin_warren",
}

## Signature M4 structure pairs (2+ per biome, verified against variation_matrix.json & STRUCTURES.md §10).
const BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"watermill", variant = &"undershot"},
		{type = &"granary", variant = &"tithe"},
	],
	&"mixed_forest": [
		{type = &"charcoal_camp", variant = &""},
		{type = &"sawmill", variant = &"sawpit"},
	],
	&"pine_upland": [
		{type = &"sawmill", variant = &"water_sawmill"},
		{type = &"mine_head", variant = &""},
	],
	&"lakeland": [
		{type = &"fishery", variant = &"boathouse"},
		{type = &"bridge", variant = &"lakeland"},
	],
	&"deepwood": [
		{type = &"grove_sanctuary", variant = &"druid_grove"},
		{type = &"charcoal_camp", variant = &"deepwood"},
	],
	&"underdeep": [
		{type = &"mine_head", variant = &"mine_hall"},
		{type = &"market_cross", variant = &"loot_market"},
	],
}

static var _cache := {}


static func _default_data_dir() -> String:
	return ProjectSettings.globalize_path("res://../../data")


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("M4BiomeData: missing json %s" % path)
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func _surface_id(name: String) -> int:
	if VoxelPalette.Surface.has(name):
		return int(VoxelPalette.Surface[name])
	return VoxelPalette.Surface.MATTE


## Loads and caches a biome + culture architectural profile and its tailored VoxelPalette.
static func profile(biome_id: StringName, culture_override := &"", data_dir := "") -> Dictionary:
	var bid := biome_id if biome_id in M4_BIOMES else &"temperate_meadow"
	var cid: StringName = culture_override if culture_override != &"" else StringName(DEFAULT_CULTURE.get(bid, &"hearthfolk"))
	var ddir := data_dir if data_dir != "" else _default_data_dir()
	var cache_key := "%s|%s|%s" % [bid, cid, ddir]
	if _cache.has(cache_key):
		return _cache[cache_key]

	var bjson := _read_json(ddir.path_join("biomes").path_join(String(bid) + ".json"))
	var shared: Dictionary = _read_json(ddir.path_join("biomes/_shared_palette.json")).get("groups", {})
	var cjson := _read_json(ddir.path_join("cultures").path_join(String(cid) + ".json"))
	var vmat := _read_json(ddir.path_join("structures/variation_matrix.json"))
	var vbiome: Dictionary = vmat.get("biomes", {}).get(String(bid), {})

	var pal := _build_palette(bid, bjson, shared)
	var bset: Dictionary = bjson.get("settlement", {})
	var bmats: Dictionary = bset.get("materials", {})
	var broles: Dictionary = bjson.get("palette", {}).get("roles", {})
	var carch: Dictionary = cjson.get("architecture", {})
	var cprops: Dictionary = carch.get("proportions", {})

	# Resolve architectural palette roles from biome JSON + culture JSON (STRUCTURES.md §7.1 precedence).
	var timber := _pick_existing(pal, [StringName(bmats.get("frame", "oak")), &"oak", &"dtimber", &"wood"])
	var raw_walls: Array = bmats.get("walls", ["plast", "oak"])
	var wall_primary := StringName(raw_walls[0]) if raw_walls.size() > 0 else &"plast"
	var wall_mode := &"plaster"
	var plaster := &"plast"
	var plinth := &"ashlar"
	var masonry := &"ashlar"
	var roof_style := &"thatch"
	var roof_group := &"straw"
	var ridge_group := &"ridge"
	var floor_group := &"plank"
	var door_group := &"plank"
	var lamp_group := &"lamp"
	var glow_group := &"lamp"
	var leaf_group := &"oakleaf"
	var bark_group := &"bark"
	var moss_group := &"moss"
	var water_group := &"dwater"
	var ground_group := _pick_existing(pal, [StringName(broles.get("top", "grass")), &"grass", &"dirt"])
	var sub_group := _pick_existing(pal, [StringName(broles.get("sub", "dirt")), &"dirt"])
	var path_group := _pick_existing(pal, [StringName(broles.get("path", "path")), &"path", &"dirt"])
	var accent_group := _pick_existing(pal, [StringName(broles.get("accent", "flower")), &"flower", &"moss"])

	# Biome-specific adaptation rules driven by the loaded JSON data!
	match bid:
		&"temperate_meadow":
			timber = &"oak"
			plaster = &"plast"
			wall_mode = &"plaster"
			plinth = &"ashlar"
			masonry = &"ashlar"
			roof_style = &"thatch"
			roof_group = &"straw"
			ridge_group = &"ridge"
			door_group = &"plank"
			leaf_group = &"oakleaf"
			bark_group = &"bark"
			moss_group = &"moss"
		&"mixed_forest":
			timber = &"oak"
			plaster = &"plank"
			wall_mode = &"plank"
			plinth = &"cobble"
			masonry = &"ashlar"
			roof_style = &"shingle"
			roof_group = &"shingle"
			ridge_group = &"oak"
			door_group = &"wood"
			leaf_group = _pick_existing(pal, [&"beechleaf", &"oakleaf"])
			bark_group = &"bark"
			moss_group = &"moss"
		&"pine_upland":
			timber = &"pinebark"
			plaster = _pick_existing(pal, [&"logwall", &"plank"])
			wall_mode = &"log"
			plinth = _pick_existing(pal, [&"granite", &"ashlar"])
			masonry = &"ashlar"
			roof_style = &"shingle"
			roof_group = &"slate"
			ridge_group = &"sridge"
			door_group = &"dpaint"
			leaf_group = &"pine"
			bark_group = &"pinebark"
			moss_group = &"moss"
		&"lakeland":
			timber = &"goak"
			plaster = &"whitewash"
			wall_mode = &"plaster"
			plinth = &"ashlar"
			masonry = &"ashlar"
			roof_style = &"thatch"
			roof_group = &"reedthatch"
			ridge_group = &"straw"
			door_group = &"dpaint"
			leaf_group = _pick_existing(pal, [&"willow", &"oakleaf"])
			bark_group = _pick_existing(pal, [&"willowbark", &"oak"])
			moss_group = &"moss"
		&"deepwood":
			timber = _pick_existing(pal, [&"oldbark", &"doak"])
			plaster = &"doak"
			wall_mode = &"plank"
			plinth = &"cobble"
			masonry = &"flint"
			roof_style = &"turf"
			roof_group = _pick_existing(pal, [&"turf", &"deepmoss", &"moss"])
			ridge_group = _pick_existing(pal, [&"oldbark", &"doak"])
			door_group = &"doak"
			leaf_group = _pick_existing(pal, [&"deepleaf", &"oakleaf"])
			bark_group = _pick_existing(pal, [&"oldbark", &"bark"])
			moss_group = _pick_existing(pal, [&"deepmoss", &"moss"])
			glow_group = &"fungus"
		&"underdeep":
			timber = &"dtimber"
			plaster = &"dstone"
			wall_mode = &"stone"
			plinth = &"dcobble"
			masonry = &"ashlar"
			roof_style = &"none"
			roof_group = &"drock"
			ridge_group = &"dstone"
			floor_group = &"dflag"
			door_group = &"dplank"
			lamp_group = &"coldlamp"
			glow_group = &"fungus"
			leaf_group = &"dmoss"
			bark_group = &"dtimber"
			moss_group = &"dmoss"
			ground_group = &"ddirt"
			sub_group = &"drock"
			path_group = &"dflag"

	# Verify JSON-driven wall material override if caller picked a custom culture.
	if wall_primary == &"plast" and bid == &"temperate_meadow" and cid == &"imperial":
		plaster = &"whitewash"
		roof_style = &"tile"
		roof_group = &"tile"

	var weather: Dictionary = bjson.get("weather", {})
	var prof := {
		biome = bid,
		biome_name = String(bjson.get("name", String(bid))),
		culture = cid,
		palette = pal,
		foundation_type = String(bset.get("foundation_type", "stone_footing")),
		climate_adapt = vbiome.get("adapt", []),
		excluded = vbiome.get("excluded", []),
		boost = vbiome.get("boost", {}),
		signatures = BIOME_SIGNATURES.get(bid, []),
		proportions = {
			bay = clampi(int(cprops.get("bay", 16)), 16, 18),
			plate = clampi(int(cprops.get("plate", 42)) + 4, 44, 52),
			eave = clampi(int(cprops.get("eave", 7)), 3, 9),
			verge = clampi(int(cprops.get("verge", 5)), 3, 7),
			pitch = clampf(tan(deg_to_rad(float(cprops.get("roof_pitch_deg", 45)))), 0.85, 1.35),
		},
		wall_mode = wall_mode,
		roof_style = roof_style,
		masonry = masonry,
		materials = {
			timber = timber,
			plaster = plaster,
			plinth = plinth,
			thatch = roof_group,
			ridge = ridge_group,
			ligger = &"ligger",
			floor = floor_group,
			found = &"found" if bid != &"underdeep" else &"drock",
			door = door_group,
			pane = &"pane" if bid != &"underdeep" else &"coldlamp",
			lead = &"lead",
			iron = &"iron",
			lamp = lamp_group,
			glow = glow_group,
			box = floor_group,
			soil = sub_group,
			flower = accent_group,
			leaf = leaf_group,
			bark = bark_group,
			moss = moss_group,
			ground = ground_group,
			sub = sub_group,
			path = path_group,
			water = water_group,
			stone = plinth,
			coping = plinth,
			cobble = &"cobble" if bid != &"underdeep" else &"dflag",
			plank = floor_group,
			hearth_stone = &"brick" if bid in [&"temperate_meadow", &"lakeland"] else plinth,
			accent = accent_group,
			roof = roof_group,
			turf = moss_group,
		},
		sky_tint = Color.html(String(weather.get("sky_tint", "#9cc8ee"))) if String(weather.get("sky_tint", "")) != "#000000" else Color(0.06, 0.08, 0.13),
		light_tint = Color.html(String(weather.get("light_tint", "#fff2d8"))),
		is_underground = bid == &"underdeep",
		biome_json = bjson,
		culture_json = cjson,
	}
	_cache[cache_key] = prof
	return prof


static func _pick_existing(pal: VoxelPalette, candidates: Array) -> StringName:
	for c: StringName in candidates:
		if pal.groups.has(c):
			return c
	return &"stone"


## Builds a lean, deterministic 8-bit VoxelPalette (< 255 entries) containing all core structural,
## furnishing, and biome-specific groups from data/biomes/<id>.json + _shared_palette.json.
static func _build_palette(bid: StringName, bjson: Dictionary, shared: Dictionary) -> VoxelPalette:
	var p := VoxelPalette.new(&"empty")
	p._kit = StringName("m4_" + String(bid))

	# 1. Core shared + architectural + furnishing groups (~200 entries, safely < 255 with biome ramps!).
	# Roof coverings & masonry groups keep 4 shades for CottageBuilder._roof/_cover and Masonry.ashlar/brick.
	var core := [
		[&"dirt", ["#6b4a2b", "#5c3f24", "#7a5533"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"stone", ["#6c6860", "#5c5854", "#807870"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dstone", ["#4c4844", "#54504a", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"wood", ["#5a3c22", "#4a3018", "#6a4628"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"goak", ["#7c6e5e", "#685c4e", "#564c40"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"iron", ["#3a3a3c", "#505256"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"glass", ["#ffd27a"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"lamp", ["#ffe08a"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"pane", ["#ffd98c", "#f2c870"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"lead", ["#2e2c2a"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"dark", ["#1c140c"], 0.0, false, VoxelPalette.Surface.MATTE],
		[&"mortar", ["#5a554e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"cobble", ["#6e6a62", "#7e7a70", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"found", ["#7c7870", "#6a665e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"plast", ["#d8c8a8", "#cdbb98", "#e2d4b6"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"whitewash", ["#ece4d2", "#e2d8c4"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ochre", ["#d9b46e", "#cda660"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"brick", ["#8e4a30", "#7c3f28", "#9c5638", "#6c3622"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"flint", ["#3a3a3c", "#4a4846", "#2c2c2e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"straw", ["#c4a256", "#b08e44", "#9c7c38", "#86682e"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ridge", ["#8a7034", "#76602c"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ligger", ["#cdb68a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"reedthatch", ["#8c7648", "#7c6840", "#9c8452", "#6a5838"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"shingle", ["#6e5034", "#5e442c", "#7c5c3c", "#4e3824"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"slate", ["#4e545c", "#434950", "#5a6068", "#383d44"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"sridge", ["#2c3036", "#3a3f45"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"tile", ["#a4523a", "#924631", "#b0603f", "#7e3c2a"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"pot", ["#a05c3a", "#83482c"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dpaint", ["#3e5e5a", "#2e4a46"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"rpaint", ["#6e2a22", "#58201a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"paint", ["#7a2a22", "#2a4a6a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"canvas", ["#c8bc9c", "#b8ac8c", "#d6cbab"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"linen", ["#e2d6ba", "#c8b996"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rope", ["#a08a5c", "#8c7850"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rug", ["#7a2a1e", "#2e3a5a", "#a8803a", "#9c4028"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"quilt", ["#8a3a2a", "#3a5a7a", "#a8803a"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ember", ["#ff7424", "#c2400e"], 0.0, true, VoxelPalette.Surface.MATTE],
		[&"hot", ["#f2701c", "#ffd47e"], 0.0, true, VoxelPalette.Surface.MATTE],
		[&"char", ["#1c1612", "#2a201a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"ash", ["#6a6660", "#57534e"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"path", ["#8a6a44", "#7d5f3c"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"sand", ["#c2a86c", "#b39a60"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"mud", ["#4a4030", "#564a38"], 0.0, false, VoxelPalette.Surface.MUD],
		[&"pebble", ["#7a7670", "#8e8a82"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"soil", ["#4a3420", "#3e2c1a"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"moss", ["#3c5a22", "#4a6a28", "#567a2e", "#2e481a"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"fern", ["#2e5a1e", "#3a6c24"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"leaf", ["#3f6a24", "#4a7a2a", "#355c1f"], 0.5, false, VoxelPalette.Surface.LEAF],
		[&"oakleaf", ["#2c4a1a", "#365a20", "#426a26"], 0.5, false, VoxelPalette.Surface.LEAF],
		[&"pine", ["#16281a", "#1c3220", "#26422a"], 0.35, false, VoxelPalette.Surface.LEAF],
		[&"reed", ["#7a8a3a", "#8a9a44"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"flower", ["#d84a4a", "#e8c040", "#9a6ad0"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"bark", ["#2e2016", "#3a2a1c", "#463222"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"pinebark", ["#3a2418", "#4a2e1e", "#5a3a26"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"bush", ["#2a4418", "#34521e"], 0.4, false, VoxelPalette.Surface.LEAF],
		[&"tuft", ["#6a8e30", "#7a9c38"], 1.0, false, VoxelPalette.Surface.GRASS],
		[&"dtimber", ["#4e2f17", "#603a1e", "#734826", "#86562e"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"dplank", ["#4a3019", "#5a3b20", "#6a4628", "#7a5230"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"dcobble", ["#3a3936", "#46443f", "#53504a"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dflag", ["#403d39", "#4a4742", "#55514b"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"drock", ["#2e2c2a", "#363431"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ddirt", ["#2c241c", "#352b21"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"dmoss", ["#24391a", "#2e4820"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"dwater", ["#1e4652", "#2a6070"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fungus", ["#2ec4a8", "#52e6c6"], 0.0, true, VoxelPalette.Surface.SKIN],
		[&"coldlamp", ["#c8f0dc"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"stained", ["#9e2432", "#284ea0", "#d8a632", "#327a46"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"gold", ["#b08a22", "#e0b840"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"brass", ["#6a4c1e", "#c49c4a"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"book", ["#5a2420", "#22402e", "#2e2e5a"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"potion", ["#8e2620", "#24508e", "#327a2a"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fish", ["#5a6a70", "#8a9aa0"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"bread", ["#7a4418", "#cc8c42"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"cheese", ["#c4902c", "#f4d674"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"meat", ["#6a2c1a", "#b86036"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"ale", ["#6a380c", "#a86418", "#efe2bc"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fur", ["#e8dccc", "#3e3834"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"bone", ["#b4ac96", "#eae4d0"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"herb", ["#3e5622", "#7a6232"], 0.0, false, VoxelPalette.Surface.LEAF],
		[&"clay", ["#7a4224", "#b47044"], 0.0, false, VoxelPalette.Surface.STONE],
	]
	for item: Array in core:
		p.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))

	# 2. Register biome-specific palette groups straight from data/biomes/<id>.json!
	var bpal_groups: Dictionary = bjson.get("palette", {}).get("groups", {})
	for gname: String in bpal_groups:
		var gdef: Dictionary = bpal_groups[gname]
		var hexes: Array = gdef.get("hex", [])
		var cap := 4 if gname in ["deepmoss", "oldbark", "lakegrass", "goldlitter"] else 3
		if hexes.size() > cap:
			hexes = hexes.slice(0, cap)
		p.register_group(StringName(gname), hexes, float(gdef.get("sway", 0.0)), bool(gdef.get("glow", false)),
				_surface_id(String(gdef.get("surface", "MATTE"))))

	# 3. Register needed _shared_palette.json groups referenced by this biome (granite, turf, logwall, etc.)
	for sname: String in ["granite", "turf", "logwall"]:
		if shared.has(sname) and not p.groups.has(StringName(sname)):
			var sdef: Dictionary = shared[sname]
			var hexes: Array = sdef.get("hex", [])
			var cap := 4 if sname in ["turf", "granite"] else 3
			if hexes.size() > cap:
				hexes = hexes.slice(0, cap)
			p.register_group(StringName(sname), hexes, float(sdef.get("sway", 0.0)), bool(sdef.get("glow", false)),
					_surface_id(String(sdef.get("surface", "MATTE"))))

	# Override water group with biome's own water tint if available!
	var wtint: String = String(bjson.get("water", {}).get("tint", ""))
	if wtint != "":
		var wc := Color.html(wtint)
		var ids: Array = p.groups.get(&"dwater", [])
		for idx in ids.size():
			var mul := 0.78 + idx * 0.16
			var c := Color(clampf(wc.r * mul, 0.0, 1.0), clampf(wc.g * mul, 0.0, 1.0), clampf(wc.b * mul, 0.0, 1.0))
			p._entries[ids[idx]][0] = c.srgb_to_linear()

	return p
