class_name M7BiomeData
extends RefCounted
## M7 Civic & Seat biome/culture architectural profiles extending canonical `M4BiomeData` & `DataRoot`.
##
## ZERO duplicated JSON loaders or base palette tables:
##   - Reads biome palettes, culture proportions, climate adaptations, and defaults via `M4BiomeData` (`DataRoot.dir()`).
##   - Compacts palette shades into a lean 8-bit `VoxelPalette` and registers M7's 4 civic/temple/dark groups
##     (`marble`, `seep`, `stain`, `gore`) so all 6 biomes + M4 + M5 + M7 coexist on ONE shared `VoxelVolume`
##     strictly < 255 palette IDs with zero ID clobbering (`world.get_meta(&"m4_palette")`).

const M7_BIOMES: Array[StringName] = M4BiomeData.M4_BIOMES

const DEFAULT_CULTURE := M4BiomeData.DEFAULT_CULTURE

## Signature M7 civic/seat pairings per biome (matching variation_matrix.json & docs/STRUCTURES.md §7.2-7.4).
const BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"manor_house", variant = &"standard"},
		{type = &"bakery", variant = &"standard"},
	],
	&"mixed_forest": [
		{type = &"motte_and_bailey", variant = &"standard"},
		{type = &"toll_house", variant = &"standard"},
	],
	&"pine_upland": [
		{type = &"clan_hall", variant = &"mead_hall"},
		{type = &"stone_keep", variant = &"granite"},
	],
	&"lakeland": [
		{type = &"fortified_manor", variant = &"moated"},
		{type = &"moot_hall", variant = &"standard"},
	],
	&"deepwood": [
		{type = &"clan_hall", variant = &"moot_tree_house"},
		{type = &"hillfort", variant = &"standard"},
	],
	&"underdeep": [
		{type = &"gaol", variant = &"pit_prison"},
		{type = &"stone_keep", variant = &"hold_hall"},
	],
}

## Lean per-group shade caps preserving CottageBuilder's 4-shade roof groups (`straw`, `reedthatch`,
## `shingle`, `slate`, `tile`, `turf`) and 2-shade flowerbox/wall groups (`soil`, `ochre`, `sridge`, `paint`)
## so all 6 biomes + M4 + M5 + M7 merged onto a single shared `VoxelVolume` stay strictly < 255 IDs
## with zero dropped groups and zero out-of-bounds shade lookups in either M4->M5->M7 or M7->M4->M5 order.
const _M7_SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"brick": 3, &"pot": 1, &"quilt": 2,
	&"ash": 1, &"pebble": 1,
	&"moss": 3, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 3, &"fish": 1, &"bread": 2, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3,
	&"deepmoss": 3, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
}

## Extra M7 civic/temple/dark groups (`seep`, `stain`, `gore` match M5 byte-for-byte; `marble` adds +2 IDs).
## Strictly matte/SEEP non-swaying, non-glowing per STYLE_RULES.md §3.4 & §7.2!
const _M7_EXTRA_GROUPS := [
	[&"marble", ["#dfd8cb", "#ccc4b6"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"seep",   ["#2a2824"],                       0.0, false, VoxelPalette.Surface.SEEP],
	[&"stain",  ["#3a1410", "#521c14"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"gore",   ["#2a0a08", "#3e100c", "#521812"], 0.0, false, VoxelPalette.Surface.SEEP],
]


static func clear_cache() -> void:
	M4BiomeData.clear_cache()


static func resolve_culture_id(raw_culture: Variant, biome_id: StringName, culture_map: Dictionary = {}) -> StringName:
	return M4BiomeData.resolve_culture_id(raw_culture, biome_id, culture_map)


static func aliased_palette(base_pal: VoxelPalette) -> VoxelPalette:
	return M4BiomeData.aliased_palette(base_pal)


## Delegates directly to canonical `M4BiomeData.bind_palette_to_volume` so M4, M5, and M7 share the
## exact same `m4_palette` table on any shared `VoxelVolume` with zero ID clobbering.
static func bind_palette_to_volume(world: VoxelVolume, prof: Dictionary) -> Dictionary:
	return M4BiomeData.bind_palette_to_volume(world, prof)


## Builds an isolated M7 architectural profile & lean 8-bit `VoxelPalette` on top of canonical `M4BiomeData`.
static func profile(biome_id: StringName, culture_override: Variant = &"", data_dir := "") -> Dictionary:
	var prof := M4BiomeData.profile(biome_id, culture_override, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m7_" + String(prof.biome))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_M7_SHADE_CAPS.get(gname, ids.size()))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid: int = int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids
	for item: Array in _M7_EXTRA_GROUPS:
		if not compact.groups.has(item[0]):
			compact.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))
	prof.palette = compact
	prof.signatures = BIOME_SIGNATURES.get(prof.biome, [])
	var mats: Dictionary = prof.materials
	mats[&"banner"] = mats.get(&"ribbon", &"rug")
	mats[&"marble"] = &"marble"
	mats[&"seep"] = &"seep"
	mats[&"stain"] = &"stain"
	mats[&"gore"] = &"gore"
	return prof
