class_name CulinaryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Regional Culinary Traditions, Hearth Cooking,
## Ale/Wine/Mead Brewing & Cultural Feast Banquets natively inside `game/livelihoods/culinary/`.
##
## Exact 4 cozy, 6-connected medieval culinary/brewing voxel dioramas (1/16 m scale, 4-way facing):
##   1. `hearth_cauldron_kitchen` — Coursed stone fireplace with crackling embers, wrought-iron crane
##                                  hook holding a bubbling iron stew cauldron, copper kettle, hanging
##                                  herb bundles, butcher block, rising loaves & wall-racked copper pots.
##   2. `copper_brewhouse_cellar` — Gleaming riveted copper mash tun & onion-dome condenser over brick
##                                  firebox, twin iron-hooped oak fermentation tuns with frothy wort,
##                                  emerald hops baskets, brass tap spigots & stacked ale/wine casks.
##   3. `feast_banquet_table`     — Long oak trestle table laid with embroidered cream linen runner,
##                                  glazed roast haunch platter, golden goblets, bread trenchers,
##                                  saffron cheese wheels, berry pie & tall glowing candelabras.
##   4. `brick_bakehouse_oven`    — Domed stretcher-bond brick baker's beehive oven with glowing
##                                  hearth mouth & firewood vault, ashwood bread peel with fresh loaf,
##                                  oak proofing dough troughs, cooling loaf rack & burlap flour sacks.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/waypoint transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 175`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"hearth_cauldron_kitchen",
	&"copper_brewhouse_cellar",
	&"feast_banquet_table",
	&"brick_bakehouse_oven",
]

const LOT_SIZES := {
	&"hearth_cauldron_kitchen": Vector3i(116, 72, 96),
	&"copper_brewhouse_cellar": Vector3i(116, 72, 96),
	&"feast_banquet_table":     Vector3i(124, 72, 96),
	&"brick_bakehouse_oven":    Vector3i(116, 72, 96),
}

const DEFAULT_BIOME := {
	&"hearth_cauldron_kitchen": &"temperate_meadow",
	&"copper_brewhouse_cellar": &"temperate_meadow",
	&"feast_banquet_table":     &"temperate_meadow",
	&"brick_bakehouse_oven":    &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"cloth_crimson",
	&"cloth_gold",
	&"cloth_forest",
	&"burlap",
]

## Lean biome shade caps keeping the merged culinary palette strictly <= 175 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"soil": 1,
	&"stone": 3, &"dstone": 2, &"ashlar": 4, &"cobble": 4, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"slate": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated cozy culinary, brewing & banquet material ramps (strictly < 255 total palette entries).
const _CULINARY_EXTRA_GROUPS := [
	# Matte non-swaying linens, banners, rugs & burlap sacks (STYLE_RULES §3.4: sway=0.0, glow=false, CLOTH)
	[&"linen",         ["#f0e8d6", "#e2d6be", "#cbbfa6"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_crimson", ["#a62224", "#c83636", "#721418"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_gold",    ["#d8a630", "#f2cb5c", "#9c7218"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_forest",  ["#2c5e34", "#407c48", "#1d4224"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",        ["#baa074", "#a48a60", "#ceb48a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Gleaming cookware, brewhouse copper & banquet table metals
	[&"copper",        ["#d87840", "#f09c60", "#b25626", "#883c18"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze",        ["#92662e", "#b88644", "#6a461c"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",          ["#ca9a22", "#f2c646", "#fbe684"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",         ["#967024", "#c49638", "#e6bc5a"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter",        ["#9aa0aa", "#bcc4ce", "#707680"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",         ["#7c848e", "#a2aab4", "#545a62"],          0.0, false, VoxelPalette.Surface.METAL],
	# Warm kitchen masonry, baker's brick, flagstones, butcher-block & earthenware
	[&"brick",         ["#aa462c", "#943a24", "#be5638", "#6e2a1a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"flagstone",     ["#6e6860", "#7e786e", "#5c5750", "#8c8478"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"quarry_tile",   ["#964c34", "#82402c", "#a85a3e"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",    ["#ba5e34", "#9c4824", "#d27446"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"butcher_wood",  ["#b8844c", "#a06e38", "#ce9a60"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_wood",      ["#c49c64", "#ae8852", "#d8b27a"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"cask_oak",      ["#6e4828", "#58381e", "#825834"],          0.0, false, VoxelPalette.Surface.WOOD],
	# Mouth-watering foods, herbs, hops, ales, wines & beeswax
	[&"bread_crust",   ["#ba6e24", "#d68a36", "#8e4e16"],          0.0, false, VoxelPalette.Surface.SOIL],
	[&"dough",         ["#f4ead4", "#e4d6ba", "#fdfaf0"],          0.0, false, VoxelPalette.Surface.SOIL],
	[&"cheese",        ["#e6b432", "#fad65e", "#bc8a1c"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"roast",         ["#823416", "#aa4a20", "#5a220c", "#ca662a"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"stew_broth",    ["#9c4e16", "#c66e22", "#dc9036", "#4a7a2c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"herb_green",    ["#386c2a", "#4e8a38", "#264e1c", "#6aa24a"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"hops_green",    ["#529c34", "#6eb846", "#3a7824"],          0.0, false, VoxelPalette.Surface.LEAF],
	[&"spice_red",     ["#c42820", "#e44234", "#8a1814"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"berry_plum",    ["#5e1e4c", "#802c68", "#3e1032"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"wine_ruby",     ["#701022", "#9a1c34", "#4a0814"],          0.0, false, VoxelPalette.Surface.GLASS],
	[&"ale_amber",     ["#b86a14", "#de8e24", "#f4e4b8"],          0.0, false, VoxelPalette.Surface.GLASS],
	[&"beeswax",       ["#f0e2b4", "#dec890", "#faf2d4"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"char",          ["#1c1612", "#2c241e"],                     0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash",           ["#6e6860", "#847e74"],                     0.0, false, VoxelPalette.Surface.SOIL],
	# Small glowing light-bearing cores ONLY (hearth coals, oven fire, candle flames & lanterns)
	[&"hot",           ["#d43e0c", "#ff8422", "#ffe26a"],          0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_flame",  ["#ffe682", "#ffa832", "#fff6c2"],          0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"hearth_cauldron_kitchen"


static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	elif raw is Vector3:
		var vf: Vector3 = raw
		if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
			return Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
		if absf(vf.z) > 0.01:
			return Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
	return Vector3i(0, 0, 1)


static func _safe_int(v: Variant, fallback: int) -> int:
	if v is int and not (v is bool):
		return v
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is bool:
		return 1 if v else 0
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 185 / 255 entries)
## with matte non-swaying culinary linens/cloths and rich cookware/food ramps.
static func culinary_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("culinary_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		if not _SHADE_CAPS.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		var is_cloth := gname in CLOTH_GROUPS
		for i in take:
			if dst_entries.size() >= 140:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _CULINARY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#8e887c", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#3e2c1c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#825b36", "#704d2c", "#906840"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#36383e", "#4a4e56", "#222428"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#dfd6c2", "#cec4ae"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#ece4d2", "#dbd0bc"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c4b898"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a28a5c", "#8c764c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2624", "#6e1c1a"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#644528", "#543a20"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#567428", "#648430"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4e4a44", "#5c5650"], 0.0, false, VoxelPalette.Surface.STONE)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`) and palette < 255.
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var cloth_ids := 0
	var sway_violations := 0
	var glow_violations := 0
	var surface_violations := 0
	var checked_groups: Array[StringName] = []
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		checked_groups.append(gn)
		for id_v in (pal.groups[gn] as Array):
			var id := int(id_v)
			cloth_ids += 1
			var e: Array = entries[id]
			if absf(float(e[1])) > 0.0001:
				sway_violations += 1
			if bool(e[2]):
				glow_violations += 1
			if int(e[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval culinary/brewing dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"hearth_cauldron_kitchen"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 2420))), 2420)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(116, 72, 96))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"culture_id": str(spec.get("culture_id", ctx.get("culture_id", "hearthfolk"))),
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned culinary diorama into `world` anchored at `origin` (`origin.y` = walk floor).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("assembly_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var aid := canonical_assembly_id(norm["assembly_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[aid]))
	var prof := culinary_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := facing != Vector3i(0, 0, 1)
	if not need_stage:
		var st := _CulBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CulBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CulBuildState) -> void:
	match aid:
		&"hearth_cauldron_kitchen":
			_build_hearth_cauldron_kitchen(st)
		&"copper_brewhouse_cellar":
			_build_copper_brewhouse_cellar(st)
		&"feast_banquet_table":
			_build_feast_banquet_table(st)
		&"brick_bakehouse_oven":
			_build_brick_bakehouse_oven(st)


# ===================================================================== 1. hearth_cauldron_kitchen

static func _build_hearth_cauldron_kitchen(st: _CulBuildState) -> void:
	st.fill_ground_pad(&"flagstone")
	st.paint_flagstone_floor(6, 6, 109, 89)
	# Warm brick hearth apron right in front of the stone fireplace
	st.paint_brick_floor(30, 12, 86, 40)
	# Woven kitchen runner mat beside the butcher block (matte non-swaying CLOTH)
	for z in range(48, 72):
		for x in range(44, 68):
			var edge := (x <= 46 or x >= 65 or z <= 50 or z >= 69)
			var g: StringName = &"cloth_gold" if edge else &"cloth_crimson"
			st.put_g(x, 0, z, g, 0 if ((x + z) % 3 != 0) else 2)

	# ---- BACK CUTAWAY STONE & TIMBER-FRAMED KITCHEN WALL (z = 8..13, y = 0..54) ----
	for y in range(0, 26):
		for z in range(8, 13):
			for x in range(8, 108):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	for y in range(26, 52):
		for z in range(9, 13):
			for x in range(8, 108):
				st.put_g(x, y, z, &"whitewash", 0 if ((x + y) % 5 != 0) else 1)
	# Heavy timber wall frame posts, crossbeams & top wall plate
	for px: int in [8, 32, 84, 105]:
		st.fill_timber_box(Vector3i(px, 0, 8), Vector3i(px + 2, 54, 14), true, &"doak")
	st.fill_timber_box(Vector3i(8, 25, 8), Vector3i(107, 27, 14), false, &"doak")
	st.fill_timber_box(Vector3i(8, 52, 8), Vector3i(107, 55, 15), false, &"doak")
	# West cutaway return stone wall (x = 8..13, z = 8..58, y = 0..46)
	for y in range(0, 24):
		for z in range(13, 58):
			for x in range(8, 13):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	for y in range(24, 46):
		for z in range(13, 54):
			for x in range(9, 13):
				st.put_g(x, y, z, &"plast", 0)
	st.fill_timber_box(Vector3i(8, 0, 56), Vector3i(13, 46, 58), true, &"doak")
	st.fill_timber_box(Vector3i(8, 45, 12), Vector3i(14, 47, 58), false, &"doak")
	st.fill_timber_box(Vector3i(8, 24, 12), Vector3i(14, 26, 58), false, &"doak")

	# ---- MONUMENTAL STONE FIREPLACE & CHIMNEY BREAST (x = 34..82, z = 11..28) ----
	# Solid ashlar stone side piers
	for y in range(0, 30):
		for z in range(12, 28):
			for x in range(34, 44):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
			for x in range(73, 83):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Brick fireback wall & raised brick hearth floor inside firebox
	for y in range(0, 28):
		for z in range(12, 16):
			for x in range(44, 73):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))
	for y in range(0, 3):
		for z in range(15, 29):
			for x in range(42, 75):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))
	# Arched stone lintel & corbelled hood tapering cleanly into tall chimney stack
	for y in range(24, 30):
		var inset := maxi(0, 28 - y) * 2
		for z in range(14, 28):
			for x in range(34, 83):
				if x >= 44 + inset and x <= 72 - inset and y < 28:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Heavy dark-oak hearth mantle beam (y = 30..32) + decorative corbels
	st.fill_timber_box(Vector3i(32, 30, 14), Vector3i(84, 32, 31), false, &"doak")
	st.fill_timber_box(Vector3i(36, 27, 28), Vector3i(39, 29, 30), true, &"oak")
	st.fill_timber_box(Vector3i(77, 27, 28), Vector3i(80, 29, 30), true, &"oak")
	# Tapered chimney hood (y = 33..48) & upper stack (y = 49..65)
	for y in range(33, 66):
		var step := clampi((y - 33) / 2, 0, 10)
		var hx0 := 35 + step
		var hx1 := 81 - step
		var hz1 := maxi(21, 28 - step / 2)
		for z in range(12, hz1 + 1):
			for x in range(hx0, hx1 + 1):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Stone chimney crown coping
	st.fill_box_g(Vector3i(44, 65, 11), Vector3i(72, 66, 24), &"dstone", 0)

	# Mantle shelf props (copper pitcher, spice crocks, brass candleholders with small flame!)
	_build_copper_pitcher(st, 37, 33, 28)
	_build_earthenware_crock(st, 45, 33, 28, &"terracotta")
	_build_earthenware_crock(st, 51, 33, 28, &"cloth_gold")
	_build_mantle_candlestick(st, 66, 33, 28)
	_build_mantle_candlestick(st, 77, 33, 28)
	# Decorative pewter charger plate propped against chimney hood
	for dy in range(0, 7):
		for dx in range(-3, 4):
			if dx * dx + (dy - 3) * (dy - 3) <= 10:
				st.put_g(58 + dx, 33 + dy, 28, &"pewter", 1 if (dx * dx + (dy - 3) * (dy - 3) <= 4) else 0)

	# ---- CRACKLING HEARTH FIRE, IRON CRANE HOOK & BUBBLING STEW CAULDRON ----
	# Wrought-iron firedogs (andirons) grounded on hearth floor y=3
	for fx: int in [50, 66]:
		st.fill_box_g(Vector3i(fx, 3, 18), Vector3i(fx, 4, 24), &"iron", 0)
		st.fill_box_g(Vector3i(fx, 5, 24), Vector3i(fx, 7, 24), &"iron", 1)
	# Charred logs & glowing ember bed
	st.fill_box_g(Vector3i(49, 3, 18), Vector3i(67, 4, 23), &"ash", 0)
	st.fill_box_g(Vector3i(51, 4, 19), Vector3i(65, 5, 22), &"hot", 0)
	st.fill_box_g(Vector3i(52, 5, 19), Vector3i(64, 6, 21), &"char", 0)
	st.fill_box_g(Vector3i(54, 6, 20), Vector3i(62, 6, 22), &"hot", 1)
	for lx in [53, 56, 59, 62]:
		st.put_g(lx, 7, 20, &"hot", 2)
		st.put_g(lx + 1, 8, 21, &"hot", 1)
	st.add_light(Vector3(st.wp(58, 12, 24)), &"FIRE", 3.2, 10.5)

	# Forged wrought-iron crane arm anchored into left ashlar jamb (x=44, y=4..24, z=21)
	st.fill_box_g(Vector3i(44, 4, 21), Vector3i(44, 24, 21), &"iron", 0)
	st.fill_box_g(Vector3i(44, 23, 21), Vector3i(58, 24, 21), &"iron", 1)
	st.line6_g(Vector3i(44, 15, 21), Vector3i(52, 23, 21), &"iron", 0)
	# Vertical forged iron hook chain down to cauldron bail handle
	st.fill_box_g(Vector3i(58, 18, 21), Vector3i(58, 23, 21), &"iron", 1)
	# Cauldron arched bail handle (6-connected to hook & cauldron rim at y=14!)
	st.fill_box_g(Vector3i(52, 18, 21), Vector3i(64, 18, 21), &"iron", 1)
	st.fill_box_g(Vector3i(52, 14, 21), Vector3i(52, 18, 21), &"iron", 0)
	st.fill_box_g(Vector3i(64, 14, 21), Vector3i(64, 18, 21), &"iron", 0)

	# Large bubbling cast-iron stew cauldron (cx=58, cz=21, y=8..16, radius=6)
	for dy in range(0, 9):
		var y := 8 + dy
		var r := 4 if dy == 0 else (5 if dy == 1 else (6 if dy <= 6 else 5))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r + 1:
					continue
				var is_shell := dy <= 1 or d2 >= (r - 1) * (r - 1)
				if is_shell:
					st.put_g(58 + dx, y, 21 + dz, &"iron", 2 if dy == 8 else 0)
				elif dy <= 7:
					# Rich bubbling stew broth with carrot/herb flecks!
					var shade := (dx * 3 + dz * 5 + dy) & 3
					st.put_g(58 + dx, y, 21 + dz, &"stew_broth", shade)
	# Wooden stirring ladle resting inside the cauldron stew
	st.line6_g(Vector3i(59, 15, 21), Vector3i(64, 20, 24), &"ash_wood", 0)

	# Gleaming copper hearth kettle resting on iron trivet beside coals (x=69, z=24)
	st.fill_box_g(Vector3i(67, 3, 22), Vector3i(71, 4, 26), &"iron", 0)
	for dy in range(0, 6):
		var r := 2 if (dy == 0 or dy == 5) else 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(69 + dx, 5 + dy, 24 + dz, &"copper", 1 if dy == 3 else 0)
	st.put_g(69, 11, 24, &"brass", 1)
	st.line6_g(Vector3i(66, 8, 24), Vector3i(65, 10, 24), &"copper", 1) # spout

	# ---- HANGING HERB BUNDLES (6-connected from timber drying rafter!) ----
	# Sturdy timber herb-drying rack beam cantilevered from back wall & side frame at y=38..39
	st.fill_timber_box(Vector3i(13, 38, 26), Vector3i(34, 39, 28), false, &"oak")
	st.fill_timber_box(Vector3i(82, 38, 26), Vector3i(104, 39, 28), false, &"oak")
	st.fill_timber_box(Vector3i(13, 38, 13), Vector3i(15, 39, 28), false, &"oak")
	st.fill_timber_box(Vector3i(103, 38, 13), Vector3i(105, 39, 28), false, &"oak")
	# Vertical timber support bracket post at East wall end (x=103..105, z=26..28) -> floor
	st.fill_timber_box(Vector3i(103, 0, 26), Vector3i(105, 39, 28), true, &"doak")
	# Hang 6 lush herb, garlic & crimson-pepper bundles strictly 6-connected down from y=38!
	_build_hanging_herb_bundle(st, 19, 38, 27, &"herb_green", 8)
	_build_hanging_herb_bundle(st, 25, 38, 27, &"spice_red", 7)
	_build_hanging_herb_bundle(st, 30, 38, 27, &"dough", 6) # garlic braid
	_build_hanging_herb_bundle(st, 87, 38, 27, &"herb_green", 8)
	_build_hanging_herb_bundle(st, 93, 38, 27, &"herb_green", 7)
	_build_hanging_herb_bundle(st, 99, 38, 27, &"spice_red", 8)

	# ---- WALL-RACKED GLEAMING COPPER POTS & SKILLETS (West stone wall x=13..16) ----
	st.fill_box_g(Vector3i(13, 32, 18), Vector3i(14, 33, 52), &"iron", 0)
	for pz_idx in 4:
		var pz := 23 + pz_idx * 8
		var pr := 3 if pz_idx < 2 else 2
		# Hook + vertical copper pan handle (6-connected down to pan top!) + circular hammered copper pan belly
		st.fill_box_g(Vector3i(14, 25 + pr, pz), Vector3i(15, 33, pz), &"iron", 1)
		for dy in range(-pr, pr + 1):
			for dz in range(-pr, pr + 1):
				var d2 := dy * dy + dz * dz
				if d2 <= pr * pr:
					st.put_g(15, 25 + dy, pz + dz, &"copper", 1 if d2 <= 2 else (0 if d2 <= pr * pr - 2 else 2))
					if d2 <= (pr - 1) * (pr - 1):
						st.put_g(16, 25 + dy, pz + dz, &"copper", 1)
	# Oak wall spice shelf below copper pots (x=13..18, z=18..50, y=17..18)
	st.fill_timber_box(Vector3i(13, 17, 18), Vector3i(18, 18, 50), false, &"oak")
	st.fill_timber_box(Vector3i(13, 14, 21), Vector3i(16, 16, 22), true, &"doak")
	st.fill_timber_box(Vector3i(13, 14, 46), Vector3i(16, 16, 47), true, &"doak")
	_build_earthenware_crock(st, 16, 19, 24, &"terracotta")
	_build_earthenware_crock(st, 16, 19, 32, &"pewter")
	_build_copper_pitcher(st, 16, 19, 41)

	# ---- HEAVY END-GRAIN OAK BUTCHER BLOCK (x = 20..40, z = 50..70, y = 0..16) ----
	for lx: int in [21, 37]:
		for lz: int in [51, 67]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 12, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(21, 4, 53), Vector3i(39, 5, 67), false, &"oak")
	# Thick bright end-grain chopping slab (y = 12..16)
	for y in range(12, 17):
		for z in range(50, 71):
			for x in range(20, 41):
				var idx := ((x / 2) + (z / 2)) % 3
				st.put_g(x, y, z, &"butcher_wood", idx)
	# Carved glazed venison roast + herbs + standing steel cleaver on butcher block!
	_build_roast_cut(st, 28, 17, 58)
	# Steel cleaver blade stuck vertically in butcher block + wooden grip
	st.fill_box_g(Vector3i(36, 17, 54), Vector3i(36, 20, 58), &"steel", 1)
	st.fill_box_g(Vector3i(36, 19, 59), Vector3i(36, 20, 62), &"doak", 0)
	# Sliced root turnip & fresh herb sprigs beside roast
	st.fill_box_g(Vector3i(23, 17, 63), Vector3i(26, 18, 66), &"dough", 0)
	st.fill_box_g(Vector3i(24, 19, 64), Vector3i(25, 19, 65), &"herb_green", 1)
	st.fill_box_g(Vector3i(31, 17, 64), Vector3i(34, 18, 66), &"spice_red", 1)

	# ---- BAKER'S SIDE TABLE WITH RISING LOAVES & COPPER POTS (x = 72..104, z = 48..74) ----
	for lx: int in [73, 100]:
		for lz: int in [49, 71]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 13, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(74, 5, 51), Vector3i(101, 6, 71), false, &"oak")
	st.fill_timber_box(Vector3i(72, 14, 48), Vector3i(104, 15, 74), false, &"plank")
	# Dusting of white baker's flour on table center
	for z in range(53, 68):
		for x in range(77, 94):
			if VoxelVolume.hash3(x, 15, z) > 0.42:
				st.put_g(x, 15, z, &"dough", 2)
	# 3 plump rising golden bread loaves & proofing dough bowl
	_build_bread_loaf(st, 80, 16, 56, 7, 5, &"bread_crust")
	_build_bread_loaf(st, 92, 16, 56, 7, 5, &"bread_crust")
	_build_bread_loaf(st, 82, 16, 65, 6, 5, &"dough") # pale rising loaf
	# Golden cheese wheel & copper saucepan on table corner
	_build_cheese_wheel(st, 97, 16, 66, 4)
	_build_copper_stockpot(st, 92, 0, 22) # large gleaming copper pot on hearth floor!
	# Split firewood cradle on East side of hearth (x=86..100, z=15..25)
	st.fill_box_g(Vector3i(86, 0, 15), Vector3i(100, 1, 23), &"iron", 0)
	st.fill_box_g(Vector3i(86, 0, 15), Vector3i(87, 9, 23), &"iron", 0)
	st.fill_box_g(Vector3i(99, 0, 15), Vector3i(100, 9, 23), &"iron", 0)
	for ly in range(2, 9, 2):
		for lz in range(16, 23, 2):
			st.fill_timber_box(Vector3i(88, ly, lz), Vector3i(98, ly + 1, lz + 1), false, &"oak")

	# Warm kitchen ceiling lantern light
	st.add_light(Vector3(st.wp(34, 34, 58)), &"LAMP", 1.7, 9.0)
	st.add_light(Vector3(st.wp(86, 32, 58)), &"LAMP", 1.6, 9.0)

	st.anchors[&"hearth_cauldron"] = st.wp(58, 14, 21)
	st.anchors[&"butcher_block"] = st.wp(30, 16, 60)
	st.anchors[&"baking_table"] = st.wp(88, 16, 60)
	st.door_world_pos = st.wp(58, 0, 90)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(16, 0, 86)
	st.walk_target_world = st.wp(100, 0, 86)
	st.walk_waypoints_world = [st.wp(16, 0, 86), st.wp(58, 0, 86), st.wp(100, 0, 86)]
	st.interactables.append({"id": &"hearth_cauldron", "command_op": &"culinary_cook_dish", "world_pos": st.wp(58, 14, 26), "stand_pos": st.wp(58, 0, 36)})


# ===================================================================== 2. copper_brewhouse_cellar

static func _build_copper_brewhouse_cellar(st: _CulBuildState) -> void:
	st.fill_ground_pad(&"flagstone")
	st.paint_flagstone_floor(6, 6, 109, 89)
	# Central wrought-iron cellar drainage grate set flush in flagstones
	for z in range(52, 64):
		for x in range(48, 62):
			var bar := (x == 48 or x == 61 or z == 52 or z == 63 or (x % 3 == 0))
			st.put_g(x, -1, z, &"iron" if bar else &"dstone", 0)

	# ---- VAULTED STONE CELLAR BACK & WEST CUTAWAY WALLS ----
	for y in range(0, 52):
		for z in range(8, 13):
			for x in range(8, 108):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Stone vaulting pilasters & heavy dark-oak cellar ceiling lintel
	for px: int in [8, 36, 68, 103]:
		st.fill_box_g(Vector3i(px, 0, 12), Vector3i(px + 4, 50, 15), &"dstone", 0)
	st.fill_timber_box(Vector3i(8, 50, 8), Vector3i(107, 53, 16), false, &"doak")
	# West stone return wall (x = 8..13, z = 13..56, y = 0..46) with timber vintage bottle rack!
	for y in range(0, 46):
		for z in range(13, 56):
			for x in range(8, 13):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	st.fill_timber_box(Vector3i(8, 45, 13), Vector3i(14, 48, 56), false, &"doak")

	# Vintage cellar wine/mead bottle rack on West wall (x=13..18, z=20..52, y=0..28)
	for rz: int in [20, 36, 51]:
		st.fill_timber_box(Vector3i(13, 0, rz), Vector3i(18, 28, rz + 1), true, &"doak")
	for sy: int in [6, 13, 20, 27]:
		st.fill_timber_box(Vector3i(13, sy, 20), Vector3i(18, sy, 52), false, &"oak")
		if sy < 27:
			for bz in range(23, 50, 4):
				var bg: StringName = &"wine_ruby" if ((bz + sy) % 8 == 0) else &"ale_amber"
				st.fill_box_g(Vector3i(14, sy + 1, bz), Vector3i(17, sy + 3, bz + 1), bg, 0)
				st.put_g(18, sy + 2, bz, &"beeswax", 0) # wax-sealed neck!

	# ---- GLEAMING RIVETED COPPER MASH TUN & SWAN-NECK CONDENSER (cx=40, cz=32) ----
	# Circular red-brick firebox base (r=14, y=0..10)
	for y in range(0, 11):
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var d2 := dx * dx + dz * dz
				if d2 > 14 * 14:
					continue
				# Recessed glowing firebox opening on South front (dz >= 8, |dx| <= 4, y = 2..8)
				if dz >= 7 and absi(dx) <= 4 and y >= 2 and y <= 8:
					if dz <= 10 and y <= 5:
						st.put_g(40 + dx, y, 32 + dz, &"hot", 1 if y >= 4 else 0)
					elif y == 2:
						st.put_g(40 + dx, y, 32 + dz, &"char", 0)
					continue
				var p := st.wp(40 + dx, y, 32 + dz)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))
	st.add_light(Vector3(st.wp(40, 7, 46)), &"FIRE", 2.4, 8.5)

	# Wide riveted copper mash tun belly (r=13, y=11..26)
	for y in range(11, 27):
		var r := 13 if y < 26 else 12
		var is_band := (y == 14 or y == 22)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				var on_rim := d2 >= (r - 1) * (r - 1)
				if is_band and on_rim:
					var is_rivet := ((dx + dz) % 3 == 0)
					st.put_g(40 + dx, y, 32 + dz, &"gold" if is_rivet else &"bronze", 1 if is_rivet else 0)
				else:
					var shade := 1 if (dx < 0 and dz > 0) else (2 if dx > 5 else 0)
					st.put_g(40 + dx, y, 32 + dz, &"copper", shade)
	# Hammered copper onion dome lid (y=27..40)
	for dy in range(0, 14):
		var t := float(dy) / 13.0
		var r := maxi(3, int(round(12.0 * cos(t * PI * 0.45))))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					var shade := 1 if (dx <= 0 and dz >= 0) else (0 if dy < 10 else 2)
					st.put_g(40 + dx, 27 + dy, 32 + dz, &"copper", shade)
	# Brass steam gauge & copper discharge tap on front of mash tun
	st.fill_box_g(Vector3i(39, 16, 45), Vector3i(41, 18, 46), &"brass", 1)
	st.fill_box_g(Vector3i(40, 12, 45), Vector3i(40, 13, 48), &"brass", 2)
	st.put_g(40, 11, 48, &"brass", 1)

	# Curved copper swan-neck condenser pipe (6-connected from dome top y=40 -> cooling coil vat at x=66, z=28)
	var pipe_pts := [
		Vector3i(40, 40, 32),
		Vector3i(40, 47, 32),
		Vector3i(48, 49, 30),
		Vector3i(58, 46, 29),
		Vector3i(66, 40, 28),
		Vector3i(66, 20, 28),
	]
	for pi in range(pipe_pts.size() - 1):
		var a: Vector3i = pipe_pts[pi]
		var b: Vector3i = pipe_pts[pi + 1]
		st.line6_thick_g(a, b, &"copper", 1)

	# ---- OAK COOLING VAT (cx=66, cz=28, r=7, y=0..21) ----
	_build_open_fermentation_tun(st, 66, 28, 7, 21, &"pewter", false) # cool condenser water

	# ---- TWIN TALL OAK FERMENTATION TUNS WITH FROTHY GOLDEN WORT (x=82..106, z=18..48) ----
	_build_open_fermentation_tun(st, 87, 26, 8, 25, &"ale_amber", true)
	_build_open_fermentation_tun(st, 98, 43, 7, 22, &"ale_amber", true)
	# Long wooden brewer's mash paddle resting inside front fermentation tun
	st.line6_g(Vector3i(96, 18, 43), Vector3i(92, 30, 48), &"ash_wood", 0)
	st.fill_box_g(Vector3i(95, 16, 42), Vector3i(97, 19, 44), &"ash_wood", 1)

	# ---- STACKED OAK ALE & WINE CASKS WITH BRASS TAP SPIGOTS (x=62..106, z=56..86) ----
	# Heavy timber stillage rails & cradle chocks (y=0..5) solidly supporting every lower cask belly!
	st.fill_timber_box(Vector3i(64, 0, 62), Vector3i(104, 5, 65), false, &"doak")
	st.fill_timber_box(Vector3i(64, 0, 73), Vector3i(104, 5, 76), false, &"doak")
	# Bottom tier: 3 stout belly-curved horizontal oak casks facing South (+Z) with brass tap spigots!
	_build_horizontal_cask(st, 70, 3, 60, 19, 6, true)
	_build_horizontal_cask(st, 84, 3, 60, 19, 6, true)
	_build_horizontal_cask(st, 98, 3, 60, 19, 6, true)
	# Oak upper cradle chocks between lower casks (y=13..15) + 2 reserve casks seated solidly on top!
	st.fill_timber_box(Vector3i(72, 13, 64), Vector3i(96, 15, 66), false, &"oak")
	st.fill_timber_box(Vector3i(72, 13, 73), Vector3i(96, 15, 75), false, &"oak")
	_build_horizontal_cask(st, 77, 14, 61, 17, 6, true)
	_build_horizontal_cask(st, 91, 14, 61, 17, 6, true)
	# Coopered oak drip buckets sitting right beneath the lower brass tap spigots (z=81)
	for bx: int in [70, 84, 98]:
		_build_wooden_bucket(st, bx, 0, 82, &"ale_amber")

	# ---- WICKER HOPS BASKETS & MALTED BARLEY SACKS (x=14..52, z=58..86) ----
	_build_hops_basket(st, 22, 0, 64, 6, 10)
	_build_hops_basket(st, 35, 0, 72, 5, 9)
	_build_hops_basket(st, 20, 0, 78, 5, 8)
	# Plump tied sacks of golden malted barley
	_build_grain_sack(st, 46, 0, 72, &"cheese", true)
	_build_grain_sack(st, 54, 0, 78, &"bread_crust", false)
	# Upright tasting keg with pewter ale flagon & wooden mug (x=46, z=56)
	_build_upright_keg(st, 46, 0, 56, 5, 13)
	st.fill_box_g(Vector3i(45, 14, 55), Vector3i(47, 17, 57), &"pewter", 1)
	st.put_g(46, 17, 56, &"ale_amber", 2) # foam top!

	# Warm wrought-iron wall lanterns illuminating the copper tun & casks
	_build_wall_lantern(st, 24, 34, 13)
	_build_wall_lantern(st, 78, 34, 13)
	st.add_light(Vector3(st.wp(46, 34, 48)), &"LAMP", 1.8, 10.0)
	st.add_light(Vector3(st.wp(84, 30, 68)), &"LAMP", 1.7, 9.5)

	st.anchors[&"copper_mash_tun"] = st.wp(40, 24, 32)
	st.anchors[&"fermentation_tuns"] = st.wp(88, 22, 34)
	st.anchors[&"cask_stillage"] = st.wp(84, 14, 70)
	st.door_world_pos = st.wp(58, 0, 90)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(16, 0, 88)
	st.walk_target_world = st.wp(100, 0, 88)
	st.walk_waypoints_world = [st.wp(16, 0, 88), st.wp(58, 0, 88), st.wp(100, 0, 88)]
	st.interactables.append({"id": &"brewhouse_tun", "command_op": &"culinary_brew_cask", "world_pos": st.wp(40, 16, 46), "stand_pos": st.wp(40, 0, 54)})


# ===================================================================== 3. feast_banquet_table

static func _build_feast_banquet_table(st: _CulBuildState) -> void:
	st.fill_ground_pad(&"plank")
	# Warm polished oak plank great-hall floor
	for z in range(6, 90):
		for x in range(6, 118):
			var seam := (z % 6 == 0)
			st.put_g(x, -1, z, &"doak" if seam else &"plank", 0 if ((x / 10 + z / 6) % 2 == 0) else 1)

	# Grand woven crimson-and-gold banquet carpet underneath the trestle table (matte non-swaying CLOTH!)
	for z in range(18, 84):
		for x in range(12, 112):
			var outer := (x <= 15 or x >= 108 or z <= 21 or z >= 80)
			var inner_band := (x == 18 or x == 105 or z == 24 or z == 77)
			if outer:
				st.put_g(x, 0, z, &"cloth_gold", 0 if ((x + z) % 2 == 0) else 2)
			elif inner_band:
				st.put_g(x, 0, z, &"cloth_gold", 1)
			else:
				st.put_g(x, 0, z, &"cloth_crimson", 0 if ((x + z) % 4 != 0) else 2)

	# ---- BACK GREAT-HALL STONE & TIMBER WALL WITH HEARTH & TAPESTRIES (z = 8..13) ----
	for y in range(0, 20):
		for z in range(8, 13):
			for x in range(8, 116):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	for y in range(20, 50):
		for z in range(9, 13):
			for x in range(8, 116):
				st.put_g(x, y, z, &"whitewash", 0)
	for px: int in [8, 38, 84, 113]:
		st.fill_timber_box(Vector3i(px, 0, 8), Vector3i(px + 2, 52, 14), true, &"doak")
	st.fill_timber_box(Vector3i(8, 19, 8), Vector3i(115, 21, 14), false, &"doak")
	st.fill_timber_box(Vector3i(8, 50, 8), Vector3i(115, 53, 15), false, &"doak")

	# Two royal matte cloth banquet tapestries hanging flat against the back plaster wall (STYLE_RULES §3.4)
	for tx: int in [17, 92]:
		st.fill_box_g(Vector3i(tx - 1, 45, 13), Vector3i(tx + 15, 46, 14), &"gold", 1) # rod
		for y in range(23, 45):
			for x in range(tx, tx + 15):
				var border := (x == tx or x == tx + 14 or y == 23 or y == 44)
				var crest := (absi(x - (tx + 7)) + absi(y - 34) <= 4)
				var g: StringName = &"cloth_gold" if (border or crest) else (&"cloth_crimson" if tx < 50 else &"cloth_forest")
				st.put_g(x, y, 13, g, 1 if crest else 0)

	# Cozy recessed hall fireplace centered behind the banquet table (x=48..76, z=8..17)
	for y in range(0, 36):
		for z in range(11, 18):
			for x in range(48, 77):
				if x >= 54 and x <= 70 and y >= 2 and y <= 17 and z >= 13:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	st.fill_timber_box(Vector3i(46, 20, 12), Vector3i(78, 22, 20), false, &"doak")
	st.fill_box_g(Vector3i(55, 2, 13), Vector3i(69, 4, 16), &"char", 0)
	st.fill_box_g(Vector3i(57, 4, 14), Vector3i(67, 7, 16), &"hot", 1)
	st.fill_box_g(Vector3i(59, 8, 14), Vector3i(65, 9, 15), &"hot", 2)
	st.add_light(Vector3(st.wp(62, 12, 20)), &"FIRE", 2.6, 10.5)
	_build_wall_lantern(st, 42, 34, 13)
	_build_wall_lantern(st, 82, 34, 13)

	# ---- LONG OAK TRESTLE BANQUET TABLE (x = 24..100, z = 37..63, y = 0..16) ----
	for tx: int in [30, 62, 94]:
		# Heavy oak trestle feet, upright columns, mid-trestle tie-bar & upper bearer
		st.fill_timber_box(Vector3i(tx - 1, 1, 38), Vector3i(tx + 1, 3, 62), false, &"doak")
		st.fill_timber_box(Vector3i(tx - 1, 3, 41), Vector3i(tx + 1, 13, 44), true, &"doak")
		st.fill_timber_box(Vector3i(tx - 1, 3, 56), Vector3i(tx + 1, 13, 59), true, &"doak")
		st.fill_timber_box(Vector3i(tx - 1, 6, 42), Vector3i(tx + 1, 8, 58), false, &"oak")
		st.fill_timber_box(Vector3i(tx - 1, 12, 39), Vector3i(tx + 1, 13, 61), false, &"oak")
	# Central pegged oak stretcher beam linking all 3 trestles
	st.fill_timber_box(Vector3i(28, 6, 49), Vector3i(96, 8, 51), false, &"oak")
	# Thick polished oak banquet tabletop (y = 14..16)
	st.fill_timber_box(Vector3i(24, 14, 37), Vector3i(100, 16, 63), false, &"plank")
	# Moulded dark-oak trim apron
	st.fill_timber_box(Vector3i(24, 13, 37), Vector3i(100, 13, 37), false, &"doak")
	st.fill_timber_box(Vector3i(24, 13, 63), Vector3i(100, 13, 63), false, &"doak")

	# ---- EMBROIDERED CREAM LINEN RUNNER (Matte Non-Swaying CLOTH, 6-connected over ends!) ----
	for x in range(24, 101):
		for z in range(44, 57):
			var is_edge := (z == 44 or z == 56)
			var is_gold := (z == 45 or z == 55)
			var g: StringName = &"cloth_crimson" if is_edge else (&"cloth_gold" if is_gold else &"linen")
			st.put_g(x, 17, z, g, 0 if (x % 3 != 0) else 1)
	# Draped runner ends hanging down at West (x=23) and East (x=101), y=9..17
	for ex: int in [23, 101]:
		for y in range(9, 18):
			for z in range(44, 57):
				var is_trim := (z == 44 or z == 56 or y == 9)
				var is_gold := (z == 45 or z == 55 or y == 10)
				var g: StringName = &"cloth_crimson" if is_trim else (&"cloth_gold" if is_gold else &"linen")
				st.put_g(ex, y, z, g, 0 if y > 11 else 2)

	# ---- MOUTH-WATERING CENTERPIECE: ROAST HAUNCH PLATTER (x=53..71, z=45..55) ----
	# Gleaming pewter/silver oval platter
	for dz in range(-5, 6):
		for dx in range(-9, 10):
			if (dx * dx) * 25 + (dz * dz) * 81 <= 81 * 25:
				st.put_g(62 + dx, 18, 50 + dz, &"pewter", 1 if absi(dx) < 7 else 0)
	# Sculpted glazed roast haunch with protruding white marrow bone & herb/apple garnish
	for dy in range(0, 6):
		var rx := 6 - dy / 2
		var rz := 4 - dy / 2
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				if dx * dx * 9 + dz * dz * 25 <= rx * rx * 9:
					var sh := 3 if dy >= 4 else (1 if dx < 0 else 0)
					st.put_g(61 + dx, 19 + dy, 50 + dz, &"roast", sh)
	# Protruding bone shank on East side of haunch
	st.fill_box_g(Vector3i(67, 20, 49), Vector3i(70, 21, 51), &"dough", 2)
	# Roast red apples & green rosemary sprigs tucked around platter rim
	for gpos: Vector3i in [Vector3i(55, 19, 47), Vector3i(55, 19, 53), Vector3i(68, 19, 47), Vector3i(68, 19, 53)]:
		st.put_g(gpos.x, gpos.y, gpos.z, &"spice_red", 1)
		st.put_g(gpos.x, gpos.y + 1, gpos.z, &"spice_red", 0)
	for hpos: Vector3i in [Vector3i(58, 19, 46), Vector3i(65, 19, 46), Vector3i(58, 19, 54), Vector3i(65, 19, 54)]:
		st.put_g(hpos.x, hpos.y, hpos.z, &"herb_green", 1)

	# ---- TWIN TALL BRANCHED GOLDEN CANDELABRAS (x=40, z=50 & x=84, z=50) ----
	_build_banquet_candelabra(st, 40, 18, 50)
	_build_banquet_candelabra(st, 84, 18, 50)

	# ---- GOLDEN GOBLETS, BREAD TRENCHERS, CHEESE WHEELS, PIES & FLAGONS ----
	# Saffron cheese wheels (one whole, one wedged)
	_build_cheese_wheel(st, 48, 18, 49, 3)
	_build_cheese_wheel(st, 75, 18, 51, 3)
	# Rustic scored golden bread loaves & deep-dish berry pie
	_build_bread_loaf(st, 29, 18, 48, 6, 4, &"bread_crust")
	_build_berry_pie(st, 93, 18, 50, 4)
	# Pewter wine flagons
	_build_wine_flagon(st, 48, 18, 54)
	_build_wine_flagon(st, 76, 18, 46)

	# 8 Place settings (4 along North side z=40, 4 along South side z=60):
	# oak bread trencher + roast slice + gleaming golden goblet filled with ruby wine / amber ale!
	for sx: int in [32, 50, 74, 92]:
		for side_z: int in [40, 60]:
			# Wooden trencher plate
			st.fill_box_g(Vector3i(sx - 2, 17, side_z - 2), Vector3i(sx + 2, 17, side_z + 2), &"ash_wood", 0)
			st.fill_box_g(Vector3i(sx - 1, 18, side_z - 1), Vector3i(sx + 1, 18, side_z + 1), &"bread_crust", 1)
			st.put_g(sx, 19, side_z, &"roast", 1)
			# Gleaming golden goblet right next to trencher
			var gx := sx + 4
			var gz := side_z + (1 if side_z < 50 else -1)
			_build_golden_goblet(st, gx, 17, gz, &"wine_ruby" if (sx < 60) else &"ale_amber")

	# ---- CARVED HIGH-BACKED OAK HOST CHAIR (West head of table, x=11..20, z=43..57) ----
	st.fill_timber_box(Vector3i(12, 1, 44), Vector3i(14, 28, 46), true, &"doak")
	st.fill_timber_box(Vector3i(12, 1, 54), Vector3i(14, 28, 56), true, &"doak")
	st.fill_timber_box(Vector3i(18, 1, 44), Vector3i(20, 15, 46), true, &"doak")
	st.fill_timber_box(Vector3i(18, 1, 54), Vector3i(20, 15, 56), true, &"doak")
	# Seat, crimson cushion, armrests & ornate carved crest back
	st.fill_timber_box(Vector3i(12, 9, 44), Vector3i(20, 10, 56), false, &"oak")
	st.fill_box_g(Vector3i(14, 11, 46), Vector3i(19, 12, 54), &"cloth_crimson", 1)
	st.fill_timber_box(Vector3i(12, 15, 44), Vector3i(20, 16, 46), false, &"oak")
	st.fill_timber_box(Vector3i(12, 15, 54), Vector3i(20, 16, 56), false, &"oak")
	st.fill_timber_box(Vector3i(12, 11, 46), Vector3i(13, 27, 54), true, &"oak")
	st.fill_box_g(Vector3i(12, 28, 45), Vector3i(14, 29, 55), &"gold", 1)
	st.put_g(13, 30, 50, &"gold", 2)

	# ---- LONG OAK BANQUET BENCHES (North z=27..33 & South z=67..73) ----
	_build_banquet_bench(st, 28, 27, 68)
	_build_banquet_bench(st, 28, 67, 68)

	# Side wine-service cask stand at East corner (x=104..114, z=20..34)
	_build_upright_keg(st, 109, 0, 27, 5, 14)
	_build_golden_goblet(st, 109, 15, 27, &"wine_ruby")

	st.anchors[&"banquet_centerpiece"] = st.wp(62, 20, 50)
	st.anchors[&"host_chair"] = st.wp(16, 14, 50)
	st.door_world_pos = st.wp(62, 0, 90)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(16, 0, 88)
	st.walk_target_world = st.wp(108, 0, 88)
	st.walk_waypoints_world = [st.wp(16, 0, 88), st.wp(62, 0, 88), st.wp(108, 0, 88)]
	st.interactables.append({"id": &"feast_banquet_table", "command_op": &"culinary_host_banquet", "world_pos": st.wp(62, 18, 58), "stand_pos": st.wp(62, 0, 78)})


# ===================================================================== 4. brick_bakehouse_oven

static func _build_brick_bakehouse_oven(st: _CulBuildState) -> void:
	st.fill_ground_pad(&"quarry_tile")
	# Warm bakehouse terracotta quarry-tile floor surrounded by cobble border
	for z in range(6, 90):
		for x in range(6, 110):
			var border := (x < 12 or x > 103 or z < 10 or z > 84)
			if border:
				st.put_g(x, -1, z, &"cobble", (x / 2 + z / 2) % 4)
			else:
				var seam := (x % 6 == 0 or z % 6 == 0)
				st.put_g(x, -1, z, &"mortar" if seam else &"quarry_tile", 0 if ((x / 6 + z / 6) % 2 == 0) else 1)

	# ---- BACK TIMBER-FRAMED BAKEHOUSE WALL (z = 8..13, y = 0..50) ----
	for y in range(0, 18):
		for z in range(8, 13):
			for x in range(8, 108):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	for y in range(18, 48):
		for z in range(9, 13):
			for x in range(8, 108):
				st.put_g(x, y, z, &"whitewash", 0 if ((x + y) % 4 != 0) else 1)
	for px: int in [8, 30, 84, 105]:
		st.fill_timber_box(Vector3i(px, 0, 8), Vector3i(px + 2, 50, 14), true, &"doak")
	st.fill_timber_box(Vector3i(8, 17, 8), Vector3i(107, 19, 14), false, &"doak")
	st.fill_timber_box(Vector3i(8, 48, 8), Vector3i(107, 50, 15), false, &"doak")

	# ---- DOMED STRETCHER-BOND BRICK BAKER'S OVEN (cx=58, cz=35, x=34..82) ----
	# Heavy ashlar & brick base plinth (y=0..16, z=16..55) with arched firewood storage vault underneath!
	for y in range(0, 17):
		for z in range(16, 56):
			for x in range(34, 83):
				# Recessed firewood vault opening on South face (x=47..69, z=43..55, y=0..12)
				var in_vault := (x >= 47 and x <= 69 and z >= 42 and y <= 12)
				if in_vault:
					var vx := x - 58
					var vy := y - 7
					if y <= 7 or (vx * vx * 25 + vy * vy * 121 <= 121 * 25):
						continue
				var p := st.wp(x, y, z)
				if y <= 13:
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
				else:
					st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))
	# Wide overhanging hearth ledge right in front of oven mouth (x=42..74, z=54..61, y=15..16)
	for y in range(15, 17):
		for z in range(54, 62):
			for x in range(42, 75):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Stone corbels under front hearth ledge
	st.fill_box_g(Vector3i(44, 12, 56), Vector3i(47, 14, 59), &"dstone", 0)
	st.fill_box_g(Vector3i(69, 12, 56), Vector3i(72, 14, 59), &"dstone", 0)

	# Stacked split oak baker's firewood billets tucked inside the lower vault!
	for ly in range(0, 8, 2):
		for lx in range(48, 69, 3):
			st.fill_timber_box(Vector3i(lx, ly, 44), Vector3i(lx + 1, ly + 1, 53), false, &"oak")

	# Hemispherical domed stretcher-bond brick oven body (cx=58, cz=35, r=20, y=17..39)
	for dy in range(0, 23):
		var y := 17 + dy
		var frac := float(dy) / 22.0
		var r := maxi(4, int(round(20.0 * sqrt(maxf(0.0, 1.0 - frac * frac * 0.92)))))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				# Hollow oven interior cavity (inner radius r-4, dy=1..14) + front hearth mouth opening!
				var in_mouth := (dz >= 6 and absi(dx) <= 7 and dy >= 1 and dy <= 12 and (dy <= 6 or (dx * dx + (dy - 6) * (dy - 6) <= 49)))
				var in_chamber := (d2 <= (r - 4) * (r - 4) and dy >= 1 and dy <= 14)
				if in_mouth or in_chamber:
					continue
				var p := st.wp(58 + dx, y, 35 + dz)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))

	# Projecting arched brick oven mouth tunnel (x=47..69, z=48..55, y=17..32)
	for dy in range(0, 16):
		var y := 17 + dy
		for z in range(48, 56):
			for x in range(47, 70):
				var dx := x - 58
				var open_m := (dy >= 1 and dy <= 11 and absi(dx) <= 7 and (dy <= 6 or (dx * dx + (dy - 6) * (dy - 6) <= 45)))
				if open_m:
					continue
				if dy > 11 and absi(dx) > 10 - (dy - 11):
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))

	# Tall stepped brick chimney flue rising above the oven front arch (x=52..64, z=47..54, y=31..64)
	for y in range(31, 65):
		var shrink := 1 if y >= 50 else 0
		for z in range(47 + shrink, 55 - shrink):
			for x in range(52 + shrink, 65 - shrink):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.brick(st.pal, p.x, p.y, p.z, &"brick"))
	st.fill_box_g(Vector3i(52, 64, 47), Vector3i(64, 65, 54), &"dstone", 0)

	# Glowing fiery hearth bed & baking golden loaves visible inside the open oven mouth!
	st.fill_box_g(Vector3i(50, 17, 36), Vector3i(66, 17, 50), &"ash", 0)
	st.fill_box_g(Vector3i(52, 18, 38), Vector3i(64, 19, 45), &"hot", 1)
	st.fill_box_g(Vector3i(54, 20, 39), Vector3i(62, 21, 43), &"hot", 2)
	_build_bread_loaf(st, 53, 18, 48, 5, 4, &"bread_crust")
	_build_bread_loaf(st, 61, 18, 48, 5, 4, &"bread_crust")
	# Hinged forged-iron oven damper door swung open to the East side of the mouth
	st.fill_box_g(Vector3i(69, 18, 54), Vector3i(70, 27, 60), &"iron", 0)
	st.put_g(71, 22, 58, &"brass", 1) # door ring handle
	st.add_light(Vector3(st.wp(58, 24, 56)), &"FIRE", 3.4, 11.0)

	# ---- LONG ASHWOOD BREAD PEEL WITH FRESH LOAF (6-connected onto hearth ledge & peel stand!) ----
	# Oak peel rest stand at z=76..78 (grounded!)
	st.fill_timber_box(Vector3i(57, 0, 76), Vector3i(59, 17, 78), true, &"doak")
	st.fill_timber_box(Vector3i(55, 16, 76), Vector3i(61, 16, 78), false, &"oak")
	# Wide wooden paddle resting solidly on stone hearth ledge (z=53..61, y=17) + long shaft to z=82
	st.fill_box_g(Vector3i(55, 17, 53), Vector3i(61, 17, 61), &"ash_wood", 0)
	st.fill_box_g(Vector3i(58, 17, 62), Vector3i(58, 17, 82), &"ash_wood", 1)
	# Fresh steaming golden boule sitting right on the bread peel paddle!
	_build_bread_loaf(st, 56, 18, 55, 5, 5, &"bread_crust")

	# ---- HEAVY OAK PROOFING DOUGH TROUGHS (x=12..34, z=52..82, y=0..16) ----
	for lx: int in [14, 30]:
		for lz: int in [54, 78]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 11, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(15, 5, 55), Vector3i(31, 6, 79), false, &"oak")
	# Deep oak proofing trough box (y=11..16)
	st.fill_timber_box(Vector3i(12, 11, 52), Vector3i(34, 12, 82), false, &"plank")
	st.fill_timber_box(Vector3i(12, 13, 52), Vector3i(13, 16, 82), false, &"oak")
	st.fill_timber_box(Vector3i(33, 13, 52), Vector3i(34, 16, 82), false, &"oak")
	st.fill_timber_box(Vector3i(12, 13, 52), Vector3i(34, 16, 53), false, &"oak")
	st.fill_timber_box(Vector3i(12, 13, 81), Vector3i(34, 16, 82), false, &"oak")
	# Flour-dusted trough bottom + 4 plump pale rising dough loaves!
	st.fill_box_g(Vector3i(14, 13, 54), Vector3i(32, 13, 80), &"dough", 2)
	_build_bread_loaf(st, 16, 14, 56, 6, 5, &"dough")
	_build_bread_loaf(st, 25, 14, 56, 6, 5, &"dough")
	_build_bread_loaf(st, 16, 14, 67, 6, 5, &"dough")
	_build_bread_loaf(st, 25, 14, 67, 6, 5, &"dough")

	# ---- COOLING LOAF RACK (x=88..106, z=24..50, y=0..34) ----
	for lx: int in [88, 104]:
		for lz: int in [24, 48]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 1, 34, lz + 1), true, &"doak")
	for sy: int in [8, 18, 28]:
		st.fill_timber_box(Vector3i(88, sy, 24), Vector3i(105, sy, 49), false, &"plank")
		_build_bread_loaf(st, 91, sy + 1, 27, 6, 5, &"bread_crust")
		_build_bread_loaf(st, 91, sy + 1, 37, 6, 5, &"bread_crust")
		_build_berry_pie(st, 100, sy + 1, 33, 3)

	# ---- PLUMP BURLAP FLOUR SACKS & WATER PAIL (x=76..104, z=60..82) ----
	_build_grain_sack(st, 82, 0, 66, &"dough", true)
	_build_grain_sack(st, 92, 0, 64, &"dough", false)
	_build_grain_sack(st, 96, 0, 74, &"dough", true)
	_build_grain_sack(st, 85, 0, 76, &"dough", false)
	_build_wooden_bucket(st, 71, 0, 72, &"pewter")

	_build_wall_lantern(st, 22, 32, 13)
	_build_wall_lantern(st, 94, 32, 13)
	st.add_light(Vector3(st.wp(32, 30, 64)), &"LAMP", 1.5, 9.0)
	st.add_light(Vector3(st.wp(88, 30, 64)), &"LAMP", 1.5, 9.0)

	st.anchors[&"brick_oven_mouth"] = st.wp(58, 22, 54)
	st.anchors[&"dough_trough"] = st.wp(23, 15, 67)
	st.anchors[&"cooling_rack"] = st.wp(96, 18, 36)
	st.door_world_pos = st.wp(58, 0, 90)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(16, 0, 88)
	st.walk_target_world = st.wp(100, 0, 88)
	st.walk_waypoints_world = [st.wp(16, 0, 88), st.wp(58, 0, 88), st.wp(100, 0, 88)]
	st.interactables.append({"id": &"bakehouse_oven", "command_op": &"culinary_cook_dish", "world_pos": st.wp(58, 18, 56), "stand_pos": st.wp(58, 0, 68)})


# ===================================================================== Shared Sculptural Culinary Prop Helpers

static func _build_hanging_herb_bundle(st: _CulBuildState, cx: int, top_y: int, cz: int, leaf_g: StringName, length: int) -> void:
	# 6-connected twine descending from rafter top_y -> tied cluster -> flared leafy/pepper bundle
	st.fill_box_g(Vector3i(cx, top_y - 2, cz), Vector3i(cx, top_y, cz), &"rope", 0)
	for i in range(0, length):
		var y := top_y - 2 - i
		var spread := 0 if i < 2 else (1 if i < length - 1 else 0)
		for dz in range(-spread, spread + 1):
			for dx in range(-spread, spread + 1):
				if absi(dx) + absi(dz) <= spread + 1:
					st.put_g(cx + dx, y, cz + dz, leaf_g, (i + dx + dz) & 3 if leaf_g == &"herb_green" else ((i + dx) & 1))


static func _build_bread_loaf(st: _CulBuildState, x0: int, y0: int, z0: int, w: int, d: int, g: StringName) -> void:
	for dy in range(0, 4):
		var ix := 1 if dy >= 2 else 0
		var iz := 1 if dy >= 3 else 0
		for z in range(z0 + iz, z0 + d - iz):
			for x in range(x0 + ix, x0 + w - ix):
				var score := (dy == 3 and ((x - x0) % 2 == 0))
				st.put_g(x, y0 + dy, z, &"dough" if (score and g == &"bread_crust") else g, 1 if dy >= 2 else 0)


static func _build_roast_cut(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	for dy in range(0, 4):
		var rx := 4 - dy / 2
		var rz := 3 - dy / 2
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				if dx * dx + dz * dz <= rx * rx:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"roast", 3 if dy == 3 else (1 if dx < 0 else 0))
	st.put_g(cx + 4, y0 + 1, cz, &"dough", 2)


static func _build_cheese_wheel(st: _CulBuildState, cx: int, y0: int, cz: int, r: int) -> void:
	for dy in range(0, 3):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					# Cut a neat triangular tasting wedge out of the South-East quadrant
					if dx > 0 and dz > 0 and dx <= dz:
						continue
					var rind := (dx * dx + dz * dz >= (r - 1) * (r - 1) or dy == 0)
					st.put_g(cx + dx, y0 + dy, cz + dz, &"cheese", 2 if rind else (1 if dy == 2 else 0))


static func _build_berry_pie(st: _CulBuildState, cx: int, y0: int, cz: int, r: int) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d2 := dx * dx + dz * dz
			if d2 > r * r:
				continue
			st.put_g(cx + dx, y0, cz + dz, &"terracotta", 0)
			if d2 >= (r - 1) * (r - 1):
				st.put_g(cx + dx, y0 + 1, cz + dz, &"bread_crust", 1)
				st.put_g(cx + dx, y0 + 2, cz + dz, &"bread_crust", 0)
			else:
				var lattice := ((dx + dz) % 2 == 0)
				st.put_g(cx + dx, y0 + 1, cz + dz, &"berry_plum", 1)
				st.put_g(cx + dx, y0 + 2, cz + dz, &"bread_crust" if lattice else &"berry_plum", 1)


static func _build_golden_goblet(st: _CulBuildState, cx: int, y0: int, cz: int, drink_g: StringName) -> void:
	st.fill_box_g(Vector3i(cx - 1, y0, cz - 1), Vector3i(cx + 1, y0, cz + 1), &"gold", 0)
	st.put_g(cx, y0 + 1, cz, &"gold", 1)
	st.put_g(cx, y0 + 2, cz, &"gold", 1)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if absi(dx) + absi(dz) <= 2:
				var edge := (dx != 0 or dz != 0)
				st.put_g(cx + dx, y0 + 3, cz + dz, &"gold" if edge else drink_g, 1 if edge else 0)
				st.put_g(cx + dx, y0 + 4, cz + dz, &"gold" if edge else drink_g, 2 if edge else 1)


static func _build_wine_flagon(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	for dy in range(0, 6):
		var r := 2 if (dy >= 1 and dy <= 3) else 1
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"pewter", 1 if dy == 2 else 0)
	st.put_g(cx, y0 + 6, cz, &"brass", 1)
	st.fill_box_g(Vector3i(cx + 2, y0 + 2, cz), Vector3i(cx + 3, y0 + 4, cz), &"pewter", 2)


static func _build_banquet_candelabra(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	# Ornate brass/gold footed pedestal
	st.fill_box_g(Vector3i(cx - 2, y0, cz - 2), Vector3i(cx + 2, y0, cz + 2), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 1, y0 + 1, cz - 1), Vector3i(cx + 1, y0 + 1, cz + 1), &"gold", 1)
	st.fill_box_g(Vector3i(cx, y0 + 2, cz), Vector3i(cx, y0 + 8, cz), &"gold", 1)
	# Twin scrolled arms along X (cx-4..cx+4)
	st.fill_box_g(Vector3i(cx - 4, y0 + 6, cz), Vector3i(cx + 4, y0 + 6, cz), &"gold", 1)
	st.put_g(cx - 4, y0 + 7, cz, &"gold", 2)
	st.put_g(cx + 4, y0 + 7, cz, &"gold", 2)
	# 3 tall beeswax taper candles with bright warm glowing candle flames!
	for dx_h: Array in [[-4, 5], [0, 7], [4, 5]]:
		var tx := cx + int(dx_h[0])
		var base_y := y0 + 8 if int(dx_h[0]) != 0 else y0 + 9
		var ch := int(dx_h[1])
		st.fill_box_g(Vector3i(tx, base_y, cz), Vector3i(tx, base_y + ch - 1, cz), &"beeswax", 0)
		st.put_g(tx, base_y + ch, cz, &"candle_flame", 1)
		st.put_g(tx, base_y + ch + 1, cz, &"candle_flame", 2)
	st.add_light(Vector3(st.wp(cx, y0 + 17, cz)), &"LAMP", 2.0, 9.0)


static func _build_banquet_bench(st: _CulBuildState, x0: int, z0: int, length: int) -> void:
	for bx: int in [x0 + 4, x0 + length / 2, x0 + length - 6]:
		st.fill_timber_box(Vector3i(bx, 1, z0), Vector3i(bx + 2, 7, z0 + 6), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 4, 4, z0 + 2), Vector3i(x0 + length - 5, 5, z0 + 4), false, &"oak")
	st.fill_timber_box(Vector3i(x0, 8, z0), Vector3i(x0 + length - 1, 9, z0 + 6), false, &"plank")


static func _build_copper_pitcher(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	for dy in range(0, 6):
		var r := 2 if dy <= 3 else 1
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"copper", 1 if dy == 2 else 0)
	st.fill_box_g(Vector3i(cx + 2, y0 + 2, cz), Vector3i(cx + 3, y0 + 4, cz), &"bronze", 1)


static func _build_copper_stockpot(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	# Low oak trivet stool + wide gleaming riveted copper stockpot
	st.fill_timber_box(Vector3i(cx - 5, y0, cz - 5), Vector3i(cx + 5, y0 + 2, cz + 5), false, &"doak")
	for dy in range(0, 9):
		var r := 5 if dy < 8 else 4
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(cx + dx, y0 + 3 + dy, cz + dz, &"bronze" if dy == 7 else &"copper", 1 if (dx <= 0 and dz >= 0) else 0)
	st.fill_box_g(Vector3i(cx - 1, y0 + 12, cz - 1), Vector3i(cx + 1, y0 + 13, cz + 1), &"brass", 1)


static func _build_earthenware_crock(st: _CulBuildState, cx: int, y0: int, cz: int, g: StringName) -> void:
	for dy in range(0, 5):
		var r := 2 if (dy >= 1 and dy <= 3) else 1
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					st.put_g(cx + dx, y0 + dy, cz + dz, g, 0 if dy < 4 else 2)


static func _build_mantle_candlestick(st: _CulBuildState, cx: int, y0: int, cz: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, y0, cz - 1), Vector3i(cx + 1, y0, cz + 1), &"brass", 1)
	st.fill_box_g(Vector3i(cx, y0 + 1, cz), Vector3i(cx, y0 + 2, cz), &"brass", 2)
	st.fill_box_g(Vector3i(cx, y0 + 3, cz), Vector3i(cx, y0 + 6, cz), &"beeswax", 0)
	st.put_g(cx, y0 + 7, cz, &"candle_flame", 1)
	st.put_g(cx, y0 + 8, cz, &"candle_flame", 2)


static func _build_wall_lantern(st: _CulBuildState, cx: int, y0: int, z_wall: int) -> void:
	# Forged wrought-iron bracket anchored into back stone wall at z_wall
	st.fill_box_g(Vector3i(cx, y0, z_wall), Vector3i(cx, y0 + 3, z_wall + 1), &"iron", 0)
	st.fill_box_g(Vector3i(cx, y0 + 3, z_wall + 1), Vector3i(cx, y0 + 3, z_wall + 5), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 1, y0 - 2, z_wall + 4), Vector3i(cx + 1, y0 + 2, z_wall + 6), &"iron", 0)
	for dy in range(-1, 2):
		st.put_g(cx, y0 + dy, z_wall + 6, &"candle_flame", 0)
		st.put_g(cx + 1, y0 + dy, z_wall + 5, &"candle_flame", 0)
		st.put_g(cx - 1, y0 + dy, z_wall + 5, &"candle_flame", 0)
		st.put_g(cx, y0 + dy, z_wall + 5, &"candle_flame", 2)
	st.add_light(Vector3(st.wp(cx, y0, z_wall + 7)), &"LAMP", 1.5, 8.0)


static func _build_open_fermentation_tun(st: _CulBuildState, cx: int, cz: int, r: int, h: int, fill_g: StringName, frothy: bool) -> void:
	for y in range(0, h + 1):
		var is_hoop := (y == 4 or y == h / 2 or y == h - 3)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				var wall := (y <= 1 or d2 >= (r - 1) * (r - 1))
				if wall:
					if is_hoop:
						st.put_g(cx + dx, y, cz + dz, &"iron", 0)
					else:
						st.put_g(cx + dx, y, cz + dz, &"cask_oak", (dx + dz) & 1)
				elif y <= h - 2:
					if frothy and y >= h - 3:
						var foam := VoxelVolume.hash3(cx + dx, y, cz + dz) > 0.35
						st.put_g(cx + dx, y, cz + dz, fill_g, 2 if foam else 1)
					else:
						st.put_g(cx + dx, y, cz + dz, fill_g, 0)


static func _build_horizontal_cask(st: _CulBuildState, cx: int, y0: int, z0: int, length: int, r_max: int, with_spigot: bool) -> void:
	var cy := y0 + r_max
	for lz in range(0, length):
		var z := z0 + lz
		var frac := absf(float(lz) - float(length - 1) * 0.5) / (float(length) * 0.5)
		var r := maxi(r_max - 1, int(round(float(r_max) - frac * frac * 1.4)))
		var is_hoop := (lz == 2 or lz == 5 or lz == length - 6 or lz == length - 3)
		var is_head := (lz == 0 or lz == length - 1)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dy * dy
				if d2 > r * r + 1:
					continue
				if is_head:
					st.put_g(cx + dx, cy + dy, z, &"doak" if d2 >= (r - 1) * (r - 1) else &"cask_oak", 1 if dy > 0 else 0)
				elif is_hoop and d2 >= (r - 1) * (r - 1):
					st.put_g(cx + dx, cy + dy, z, &"iron", 0)
				else:
					st.put_g(cx + dx, cy + dy, z, &"cask_oak", 2 if dy > 2 else (1 if dy < -2 else 0))
	# Wooden bung stopper on top of cask
	st.fill_box_g(Vector3i(cx - 1, cy + r_max + 1, z0 + length / 2 - 1), Vector3i(cx + 1, cy + r_max + 1, z0 + length / 2 + 1), &"ash_wood", 1)
	# Gleaming brass tap spigot protruding from front head (z0 + length)
	if with_spigot:
		var zf := z0 + length
		st.fill_box_g(Vector3i(cx, cy - 2, zf), Vector3i(cx, cy - 2, zf + 3), &"brass", 1)
		st.put_g(cx, cy - 1, zf + 1, &"gold", 1) # tap key handle
		st.put_g(cx, cy - 3, zf + 3, &"brass", 2) # pour nozzle


static func _build_upright_keg(st: _CulBuildState, cx: int, y0: int, cz: int, r: int, h: int) -> void:
	for dy in range(0, h + 1):
		var is_hoop := (dy == 3 or dy == h - 3)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					var on_edge := (dx * dx + dz * dz >= (r - 1) * (r - 1))
					st.put_g(cx + dx, y0 + dy, cz + dz, &"iron" if (is_hoop and on_edge) else &"cask_oak", 0 if dy < h else 1)


static func _build_wooden_bucket(st: _CulBuildState, cx: int, y0: int, cz: int, fill_g: StringName) -> void:
	for dy in range(0, 6):
		var r := 2 if dy < 3 else 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				if dy == 0 or d2 >= (r - 1) * (r - 1):
					st.put_g(cx + dx, y0 + dy, cz + dz, &"iron" if dy == 2 else &"cask_oak", 0)
				elif dy <= 4:
					st.put_g(cx + dx, y0 + dy, cz + dz, fill_g, 1)


static func _build_hops_basket(st: _CulBuildState, cx: int, y0: int, cz: int, r: int, h: int) -> void:
	for dy in range(0, h):
		var rr := r - 1 if dy < 2 else r
		for dz in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rr * rr:
					continue
				var rim := (dy == 0 or d2 >= (rr - 1) * (rr - 1))
				if rim:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"burlap", (dy + dx + dz) & 1)
				else:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"hops_green", (dx + dz) & 2)
	# Overflowing dome mound of fresh emerald-green hop cones!
	for dy in range(0, 4):
		var mr := maxi(1, r - 1 - dy)
		for dz in range(-mr, mr + 1):
			for dx in range(-mr, mr + 1):
				if dx * dx + dz * dz <= mr * mr:
					st.put_g(cx + dx, y0 + h + dy, cz + dz, &"hops_green", (dx * 3 + dz + dy) % 3)


static func _build_grain_sack(st: _CulBuildState, cx: int, y0: int, cz: int, contents_g: StringName, open_top: bool) -> void:
	for dy in range(0, 11):
		var r := 4 if (dy >= 1 and dy <= 7) else (3 if dy <= 9 else 2)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				if open_top and dy >= 8 and d2 <= (r - 1) * (r - 1):
					st.put_g(cx + dx, y0 + dy, cz + dz, contents_g, 2 if contents_g == &"dough" else 1)
				elif not open_top and dy == 9:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"rope", 0)
				else:
					st.put_g(cx + dx, y0 + dy, cz + dz, &"burlap", (dx + dy) & 1)
	if open_top:
		st.fill_box_g(Vector3i(cx - 1, y0 + 11, cz - 1), Vector3i(cx + 1, y0 + 11, cz + 1), contents_g, 2 if contents_g == &"dough" else 1)


# ===================================================================== 4-Way Cardinal Facing Transforms & Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(pt: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := pt - s_origin
	return d_origin + _rot_local_pt(lp, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _blit_and_transform(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	var y_end := mini(canon_lot.y, dest_lot.y)
	for ly in range(-GROUND_PAD_DEPTH, y_end):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_base := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			var row_s := ssx * (sz + sy_base)
			for lx in range(0, canon_lot.x):
				var id := sdata[s_origin.x + lx + row_s]
				if id == 0:
					continue
				var rl := _rot_local_pt(Vector3i(lx, ly, lz), canon_lot, facing)
				if rl.x < 0 or rl.x >= dest_lot.x or rl.z < 0 or rl.z >= dest_lot.z:
					continue
				var wx := d_origin.x + rl.x
				var wz := d_origin.z + rl.z
				if wx >= 0 and wx < dsz.x and wz >= 0 and wz < dsz.z:
					dst.set_voxel(wx, dy, wz, id)

	var out := res.duplicate(false)
	out["volume"] = dst
	out["lot_origin"] = d_origin
	out["lot_size"] = dest_lot
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var nwp: Array[Vector3i] = []
	for pt: Vector3i in res["walk_waypoints_world"]:
		nwp.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
	out["walk_waypoints_world"] = nwp

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing) if (av is Vector3i) else av
	out["anchors"] = new_anchors

	var new_inter: Array = []
	for it: Dictionary in res["interactables"]:
		var ni := it.duplicate(true)
		if ni.has("world_pos") and ni["world_pos"] is Vector3i:
			ni["world_pos"] = _rot_world_pt(ni["world_pos"], s_origin, canon_lot, d_origin, facing)
		if ni.has("stand_pos") and ni["stand_pos"] is Vector3i:
			ni["stand_pos"] = _rot_world_pt(ni["stand_pos"], s_origin, canon_lot, d_origin, facing)
		new_inter.append(ni)
	out["interactables"] = new_inter

	var new_lights: Array = []
	for ld: Dictionary in res["lights"]:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld["pos"] as Vector3).x), floori((ld["pos"] as Vector3).y), floori((ld["pos"] as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl["pos"] = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out["lights"] = new_lights

	out["hash"] = _compute_world_hash(dst, d_origin, dest_lot, out)
	return out


static func _compute_world_hash(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, res: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := clampi(origin.x, 0, sz.x)
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y)
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	var z0 := clampi(origin.z, 0, sz.z)
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	var sx := sz.x
	var szz := sz.z
	for y in range(y0, y1):
		var ybase := y * szz
		for z in range(z0, z1):
			var start_i := x0 + sx * (z + ybase)
			ctx.update(data.slice(start_i, start_i + (x1 - x0)))
	var meta := {
		"assembly_id": String(res["assembly_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _CulBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary
	var pal_audit: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i, pa: Dictionary) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		pal_audit = pa
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(12, 0, ls.z - 8)
		walk_target_world = o + Vector3i(ls.x - 12, 0, ls.z - 8)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"oak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"oak"
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.72 else (mini(2, arr.size() - 1) if n < 0.14 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

	func line6_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		put_g(cur.x, cur.y, cur.z, group, idx)
		if steps == 0:
			return
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var tgt := Vector3i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), roundi(lerpf(a.z, b.z, t)))
			while cur != tgt:
				if cur.y != tgt.y:
					cur.y += signi(tgt.y - cur.y)
				elif cur.x != tgt.x:
					cur.x += signi(tgt.x - cur.x)
				elif cur.z != tgt.z:
					cur.z += signi(tgt.z - cur.z)
				put_g(cur.x, cur.y, cur.z, group, idx)

	func line6_thick_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		_stamp2(cur, group, idx)
		if steps == 0:
			return
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var tgt := Vector3i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), roundi(lerpf(a.z, b.z, t)))
			while cur != tgt:
				if cur.y != tgt.y:
					cur.y += signi(tgt.y - cur.y)
				elif cur.x != tgt.x:
					cur.x += signi(tgt.x - cur.x)
				elif cur.z != tgt.z:
					cur.z += signi(tgt.z - cur.z)
				_stamp2(cur, group, idx)

	func _stamp2(c: Vector3i, group: StringName, idx: int) -> void:
		for dy in range(0, 2):
			for dz in range(0, 2):
				for dx in range(0, 2):
					put_g(c.x + dx, c.y + dy, c.z + dz, group, idx)

	func fill_ground_pad(surface_group := &"flagstone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_flagstone_floor(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx + (lz / 9) * 4, 10) == 0 or posmod(lz, 9) == 0)
				if is_seam and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"flagstone", lx / 5, 1, lz / 5))

	func paint_brick_floor(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var along := lx + posmod(lz, 2) * 2
				if posmod(along, 4) == 0 and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"brick", along / 4, 2, lz))

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": int(pal_audit["palette_size"]),
			"palette_audit": pal_audit,
			"lot_origin": origin,
			"lot_size": lot,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"ground_y": origin.y - 1,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = CulinaryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
