class_name GuildHallVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Craft Guild Halls, Masterwork Examination Forges,
## Charter Council Chambers, Goldsmith & Glass Ateliers, and Apprentice Workshop Yards
## natively inside `game/crafting/guilds/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval craft-guild voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `master_smith_exam_forge`      — Double-bellows arched stone master hearth with glowing coal bed,
##                                       gilded presentation anvil on stepped oak plinth, trophy sword
##                                       display rack with guild crest banner & brass-scale assay bench.
##   2. `guild_charter_council_chamber`— Carved oak guildmaster dais & high chair, wax-sealed royal
##                                       charter desk with vellum scroll & candlesticks, 3 hanging
##                                       HeraldryGenerator guild crests & riveted iron strongbox.
##   3. `glass_and_goldsmith_atelier`  — Jeweler's loupe bench with gemstones, domed cupelling kiln &
##                                       molten gold crucibles, glowing leaded stained-glass sample frame
##                                       & locked bullion display cabinet.
##   4. `apprentice_workshop_yard`     — Covered clay-tile timber practice bays with stone-carving block,
##                                       spring-pole wood-turning lathe, trainee tool racks & roofed
##                                       guild notice slate.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"master_smith_exam_forge",
	&"guild_charter_council_chamber",
	&"glass_and_goldsmith_atelier",
	&"apprentice_workshop_yard",
]

const LOT_SIZES := {
	&"master_smith_exam_forge":       Vector3i(132, 74, 112),
	&"guild_charter_council_chamber": Vector3i(132, 76, 112),
	&"glass_and_goldsmith_atelier":   Vector3i(128, 72, 112),
	&"apprentice_workshop_yard":      Vector3i(132, 68, 112),
}

const DEFAULT_BIOME := {
	&"master_smith_exam_forge":       &"pine_upland",
	&"guild_charter_council_chamber": &"temperate_meadow",
	&"glass_and_goldsmith_atelier":   &"temperate_meadow",
	&"apprentice_workshop_yard":      &"mixed_forest",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"guild_or",
	&"guild_argent",
	&"guild_gules",
	&"guild_azure",
	&"guild_vert",
	&"guild_sable",
	&"guild_purpure",
	&"velvet_crimson",
	&"velvet_navy",
	&"parchment",
]

## Lean biome shade caps keeping the merged craft-guild palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 3, &"moss": 2, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated guildhall masonry, carved timber, precious metals, matte heraldic cloths,
## stained-glass sample pigments, wax seals, crucibles & glowing hearth embers.
const _GUILD_EXTRA_GROUPS := [
	# Matte non-swaying Heraldic & Guildhall Cloths (STYLE_RULES §3.4: sway=0.0, glow=false, Surface.CLOTH)
	[&"guild_or",         ["#d8aa2c", "#f2cf62", "#9e7616"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_gules",      ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_azure",      ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_vert",       ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_sable",      ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"guild_purpure",    ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",   ["#841c24", "#a82832", "#581016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_navy",      ["#1c2e54", "#2c4678", "#101c36"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",        ["#efe5c8", "#ded0ac", "#c8b68c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Precious & Worked Guild Metals (Gilded Anvil, Bullion, Trophy Swords, Strongbox Iron)
	[&"gold",             ["#cc9e24", "#f0c844", "#ffe47e", "#946c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",            ["#8e6822", "#be9238", "#e0b656"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",           ["#c4ccd4", "#e4ecf4", "#909aa4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",            ["#7a8490", "#a6b0bc", "#525a64"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",     ["#26282e", "#383c44", "#181a1e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",           ["#a85a30", "#cc7444", "#7c3e1e"], 0.0, false, VoxelPalette.Surface.METAL],
	# Architectural Stone, Marble, Limestone Carving Blocks, Hearth Brick & Carved Woods
	[&"marble_light",     ["#e8e2d4", "#d6cfc0", "#f4f0e6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_dark",      ["#464a52", "#585d66", "#34373e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_brick",     ["#7e3824", "#94462e", "#5e2618", "#482018"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_block",  ["#ddd6c4", "#ccc4b0", "#ece6d6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_board",      ["#2a2e36", "#363b44", "#1e2128"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta_tile",  ["#a85234", "#c26442", "#843c24"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mahogany",         ["#54281a", "#6e3624", "#3c1c12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",        ["#9c7040", "#b88852", "#7a542c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_bellows",  ["#6e4426", "#54321a", "#865432"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"crucible_clay",    ["#8c6244", "#a47654", "#6e4a32"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_red",          ["#b81e22", "#dc2e32", "#861216"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"book_binding",     ["#6e2220", "#1e4a34", "#243464", "#7a521e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"quench_oil",       ["#1e2c32", "#2c4048", "#141e22"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"vitrine_glass",    ["#a8d4e0", "#c8eaf2", "#84b4c4"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Glowing Forge Embers, Molten Crucible Gold, Candles, Lamps & Jewel Stained-Glass Panes (NEVER cloth!)
	[&"forge_ember",      ["#e64810", "#ff7c1e", "#ffc448"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"molten_gold",      ["#ffaa18", "#ffdc58", "#fff096"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"guild_lamp",       ["#ffe496", "#ffbe54"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_ruby",     ["#d82436", "#ff4a5a"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_sapphire", ["#1e5ad8", "#488cff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_amber",    ["#e6a218", "#ffd44c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_emerald",  ["#1e9c52", "#46d47e"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_amethyst", ["#8a32b8", "#bc5eff"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

## Maps HeraldryGenerator tinctures to our matte non-swaying guild cloth groups.
const TINCTURE_TO_CLOTH := {
	"or": &"guild_or",
	"argent": &"guild_argent",
	"gules": &"guild_gules",
	"azure": &"guild_azure",
	"vert": &"guild_vert",
	"sable": &"guild_sable",
	"purpure": &"guild_purpure",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"master_smith_exam_forge"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 195)
## combining M4BiomeData masonry/timber ramps with curated guildhall, stained glass, precious metal & matte cloth groups.
static func guild_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("guild_" + String(valid_b))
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
			if dst_entries.size() >= 115:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Enforce STYLE_RULES §3.4 strictly on all inherited cloth groups!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _GUILD_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential base groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4c4844", "#5c5750", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#ece4d2", "#ddd3be"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"tile"):
		compact.register_group(&"tile", ["#a4523a", "#924631", "#b0603f"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#4e545c", "#3e444c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c8bc9c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL)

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


## Pure deterministic planner for all 4 medieval craft-guild voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"master_smith_exam_forge"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 1505))), 1505)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 74, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var guild_arms: Dictionary = {}
	var raw_arms: Variant = spec.get("guild_arms", ctx.get("guild_arms", {}))
	if raw_arms is Dictionary:
		guild_arms = (raw_arms as Dictionary).duplicate(true)

	var guild_arms_list: Array = []
	var raw_list: Variant = spec.get("guild_arms_list", ctx.get("guild_arms_list", []))
	if raw_list is Array:
		for item_v in (raw_list as Array):
			if item_v is Dictionary:
				guild_arms_list.append((item_v as Dictionary).duplicate(true))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"guild_arms": guild_arms,
		"guild_arms_list": guild_arms_list,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned craft-guild voxel diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := guild_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear destination lot cleanly above ground pad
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
		var st := _GuildBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _GuildBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _GuildBuildState) -> void:
	match aid:
		&"master_smith_exam_forge":
			_build_master_smith_exam_forge(st)
		&"guild_charter_council_chamber":
			_build_guild_charter_council_chamber(st)
		&"glass_and_goldsmith_atelier":
			_build_glass_and_goldsmith_atelier(st)
		&"apprentice_workshop_yard":
			_build_apprentice_workshop_yard(st)


# ===================================================================== 1. master_smith_exam_forge

static func _build_master_smith_exam_forge(st: _GuildBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	# 1. Courtyard Paving & Stepped Ashlar Examination Hall Floor (x = 8..123, z = 10..98)
	st.paint_cobble_rect(0, 0, 131, 111)
	for lz in range(10, 96):
		for lx in range(8, 124):
			var on_border := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 92)
			if on_border:
				st.put_g(lx, 0, lz, &"ashlar", -1)
			else:
				var checker := ((lx / 4) + (lz / 4)) % 2 == 0
				st.put_g(lx, 0, lz, &"dstone" if checker else &"cobble", 0 if ((lx + lz) % 5 != 0) else 1)
	# Warm crimson guild runner mat leading from South entrance to the Gilded Presentation Anvil!
	for lz in range(68, 94):
		for lx in range(58, 74):
			var is_trim := (lx == 58 or lx == 73 or lz == 93)
			st.put_g(lx, 0, lz, &"guild_or" if is_trim else &"velvet_crimson", 0)

	# 2. Cutaway Stone & Timber Smithy Hall Shell (North Wall + Partial West/East Bays; open South +Z!)
	#    North Wall (x = 8..123, z = 10..15, y = 1..44) with coursed ashlar & dark timber beam cornice
	for ly in range(1, 45):
		for lz in range(10, 16):
			for lx in range(8, 124):
				if ly <= 10:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly >= 42:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					# Stone piers every 28 voxels with brick infill around the central furnace bay
					if lx <= 15 or lx >= 116 or (lx >= 42 and lx <= 90):
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"hearth_brick"))

	#    West & East Half-Walls / Timber Framing (z = 16..76, authentic weathered stone & hearth-brick smithy walls!)
	for side: int in [0, 1]:
		var wx0 := 8 if side == 0 else 118
		var wx1 := 13 if side == 0 else 123
		for lz in range(16, 76):
			var wall_h := 38 if lz <= 46 else (26 if lz <= 62 else 14)
			for ly in range(1, wall_h + 1):
				for lx in range(wx0, wx1 + 1):
					if ly <= 10:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
					elif lz == 46 or lz == 62 or lz == 75:
						st.put_g(lx, ly, lz, &"doak", 0)
					elif ly == wall_h:
						st.put_g(lx, ly, lz, &"oak", 0)
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"dstone"))

	#    Four Grounded Heavy Oak Posts & Cutaway North Roof Beam Canopy (only z = 10..44 so forge interior stays open!)
	for px: int in [11, 44, 86, 119]:
		st.fill_timber_box(Vector3i(px, 1, 42), Vector3i(px + 2, 42, 44), true, &"doak")
		st.fill_box_g(Vector3i(px - 1, 1, 41), Vector3i(px + 3, 4, 45), &"ashlar", 1)
	# Overhead tie beams connecting North wall (z=15) to front posts (z=42)
	for px: int in [11, 44, 86, 119]:
		st.fill_timber_box(Vector3i(px, 40, 15), Vector3i(px + 2, 42, 44), false, &"doak")
	st.fill_timber_box(Vector3i(11, 41, 42), Vector3i(121, 43, 44), false, &"doak")
	# Sloped slate canopy over back hearth zone (z = 10..45, rising toward North chimney!)
	for lz in range(10, 46):
		var ry := 44 + (45 - lz) / 3
		for lx in range(8, 124):
			st.put_g(lx, ry, lz, &"slate", (lx + lz) % 2)
			if ry > 44:
				st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 3. DOUBLE-BELLOWS MASTER HEARTH (Center-Back: x = 44..88, z = 16..38)
	#    Massive stepped hearth masonry base (y = 1..15)
	for ly in range(1, 16):
		for lz in range(16, 38):
			for lx in range(46, 86):
				if ly >= 10 and lx >= 52 and lx <= 79 and lz >= 20 and lz <= 36:
					# Deep glowing firebowl cavity!
					if ly == 10:
						st.put_g(lx, ly, lz, &"hearth_brick", 2)
					elif ly <= 13 and lx >= 54 and lx <= 77 and lz >= 22 and lz <= 34:
						# Glowing coal & molten orange ember bed!
						var h := VoxelVolume.hash3(lx, ly, lz)
						if ly == 13 and h > 0.30:
							st.put_g(lx, ly, lz, &"forge_ember", 2 if h > 0.72 else (1 if h > 0.48 else 0))
						elif ly == 12:
							st.put_g(lx, ly, lz, &"forge_ember", 1 if h > 0.45 else 0)
						else:
							st.put_g(lx, ly, lz, &"wrought_iron", 2)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"hearth_brick"))
	# Stone hearth coping lip + iron grate rim
	st.fill_box_g(Vector3i(45, 15, 36), Vector3i(86, 16, 38), &"ashlar", 0)
	st.fill_box_g(Vector3i(51, 14, 35), Vector3i(80, 15, 36), &"wrought_iron", 0)

	#    Stone Side Jambs & Arched Chimney Hood rising through the roof (y = 16..68!)
	for lx_j: int in [46, 80]:
		st.fill_box_g(Vector3i(lx_j, 16, 16), Vector3i(lx_j + 5, 32, 34), &"hearth_brick", -1)
		st.fill_box_g(Vector3i(lx_j + 1, 16, 34), Vector3i(lx_j + 4, 32, 35), &"ashlar", 0)
	# Hood arch & tapered stone chimney breast (y = 30..69)
	for ly in range(30, 70):
		var inset_x := mini(14, (ly - 30) / 3)
		var inset_z := mini(10, (ly - 30) / 4)
		var hx0 := 46 + inset_x
		var hx1 := 85 - inset_x
		var hz1 := 36 - inset_z
		for lz in range(16, hz1 + 1):
			for lx in range(hx0, hx1 + 1):
				var is_shell := (lx <= hx0 + 2 or lx >= hx1 - 2 or lz <= 18 or lz >= hz1 - 2 or ly >= 67)
				if is_shell:
					if ly == 31 and lx >= 63 and lx <= 68 and lz >= hz1 - 2:
						st.put_g(lx, ly, lz, &"gold", 1)  # Gilded guild keystone plaque!
					elif ly >= 66:
						st.put_g(lx, ly, lz, &"ashlar", 0)
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"hearth_brick"))
	# Warm glowing iron flue grille & ember glow light
	st.add_light(Vector3(st.wp(66, 20, 32)), &"FORGE", 2.8, 12.0)

	#    TWIN DOUBLE-BELLOWS (Left x = 28..45, Right x = 87..104, z = 20..35 — 6-connected to hearth & floor!)
	for side: int in [-1, 1]:
		var bx_near := 45 if side == -1 else 86
		var bx_far := 30 if side == -1 else 101
		var bx_min := mini(bx_near, bx_far)
		var bx_max := maxi(bx_near, bx_far)
		# Grounded heavy oak bellows A-frame trestle
		st.fill_timber_box(Vector3i(bx_min + 2, 1, 22), Vector3i(bx_min + 4, 15, 24), true, &"oak")
		st.fill_timber_box(Vector3i(bx_max - 4, 1, 22), Vector3i(bx_max - 2, 15, 24), true, &"oak")
		st.fill_timber_box(Vector3i(bx_min + 2, 1, 31), Vector3i(bx_min + 4, 15, 33), true, &"oak")
		st.fill_timber_box(Vector3i(bx_max - 4, 1, 31), Vector3i(bx_max - 2, 15, 33), true, &"oak")
		st.fill_timber_box(Vector3i(bx_min + 2, 12, 22), Vector3i(bx_max - 2, 13, 33), false, &"oak")
		# Tapered pleated leather double-chamber bellows body (y = 14..23, connected to furnace via brass tuyere!)
		for ix in range(0, 15):
			var lx := bx_near + side * ix
			var half_z := 2 + (ix * 4) / 14
			var half_y := 1 + (ix * 4) / 14
			var cy := 17 + (ix / 5)
			for lz in range(27 - half_z, 28 + half_z):
				for ly in range(cy - half_y, cy + half_y + 1):
					var is_board := (ly == cy - half_y or ly == cy + half_y or ly == cy)
					var pleat := ((lx + ly) % 2 == 0)
					if is_board:
						st.put_g(lx, ly, lz, &"honey_oak", 0 if ly == cy + half_y else 2)
					else:
						st.put_g(lx, ly, lz, &"leather_bellows", 0 if pleat else 1)
		# Brass tuyere blast nozzle plugging directly into the masonry furnace wall!
		var noz_x := 46 if side == -1 else 85
		st.fill_box_g(Vector3i(mini(bx_near, noz_x), 14, 26), Vector3i(maxi(bx_near, noz_x), 17, 29), &"brass", 1)
		# Overhead bellows rocker pole & pull-chain (6-connected down from rocker beam!)
		var post_x := 36 if side == -1 else 95
		st.fill_timber_box(Vector3i(post_x, 1, 20), Vector3i(post_x + 1, 33, 21), true, &"doak")
		st.line6_g(Vector3i(bx_far - side * 2, 22, 27), Vector3i(post_x, 32, 21), &"oak", 0)
		st.line6_g(Vector3i(post_x, 32, 21), Vector3i(post_x + side * 6, 30, 34), &"oak", 0)
		st.fill_box_g(Vector3i(post_x + side * 6, 18, 34), Vector3i(post_x + side * 6, 30, 34), &"iron", 0)

	# 4. GILDED PRESENTATION ANVIL (Center Hero Focal Piece: x = 56..76, z = 50..66)
	#    2-Step octagonal stone & iron-banded oak plinth (y = 1..11)
	for lz in range(50, 67):
		for lx in range(56, 76):
			var dx := absi(lx - 66)
			var dz := absi(lz - 58)
			if dx + dz <= 14:
				st.put_g(lx, 1, lz, &"ashlar", 0)
				st.put_g(lx, 2, lz, &"ashlar", 1)
			if dx + dz <= 11:
				st.put_g(lx, 3, lz, &"gold" if (dx + dz == 11) else &"ashlar", 1)
	# Heavy iron-hooped oak anvil stump (x = 61..71, z = 54..62, y = 4..12)
	for ly in range(4, 13):
		for lz in range(54, 63):
			for lx in range(61, 72):
				var is_band := (ly == 6 or ly == 11) and (lx == 61 or lx == 71 or lz == 54 or lz == 62)
				st.put_g(lx, ly, lz, &"gold" if is_band else &"doak", 1 if is_band else 0)
	# Iconic Gilded Presentation Anvil (y = 13..22): base feet, pinched waist, heavy top face, pointed bick horn & gilded side plaques!
	st.fill_box_g(Vector3i(61, 13, 55), Vector3i(71, 14, 61), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(63, 15, 56), Vector3i(69, 17, 60), &"wrought_iron", 1)
	# Gilded guild crest relief bands along the anvil waist
	st.fill_box_g(Vector3i(64, 15, 61), Vector3i(68, 17, 61), &"gold", 1)
	st.fill_box_g(Vector3i(64, 15, 55), Vector3i(68, 17, 55), &"gold", 1)
	# Broad anvil working table face (x = 59..73, z = 55..61, y = 18..21)
	st.fill_box_g(Vector3i(59, 18, 55), Vector3i(73, 21, 61), &"steel", 0)
	st.fill_box_g(Vector3i(60, 21, 56), Vector3i(72, 21, 60), &"silver", 1)  # Mirror-lapped presentation face!
	# Tapered anvil bick horn projecting West (x = 52..58) & square heel East (x = 74..76)
	for hx in range(0, 7):
		var hw := maxi(0, 2 - hx / 2)
		var hh := maxi(0, 2 - hx / 3)
		st.fill_box_g(Vector3i(58 - hx, 19 + (2 - hh) / 2, 58 - hw), Vector3i(58 - hx, 21, 58 + hw), &"gold" if hx >= 4 else &"steel", 1)
	st.fill_box_g(Vector3i(74, 19, 56), Vector3i(76, 21, 60), &"gold", 0)
	# Glowing white-hot Masterwork Examination Billet + Master's Forging Hammer resting on the anvil face!
	st.fill_box_g(Vector3i(61, 22, 57), Vector3i(70, 22, 58), &"forge_ember", 2)
	st.fill_box_g(Vector3i(67, 22, 59), Vector3i(70, 24, 60), &"steel", 1)  # Hammer head
	st.fill_box_g(Vector3i(69, 23, 61), Vector3i(74, 23, 61), &"honey_oak", 0)  # Hammer shaft
	st.add_light(Vector3(st.wp(66, 25, 58)), &"ANVIL", 1.5, 6.5)

	# 5. TROPHY SWORD DISPLAY RACK & GUILD HERALDIC BANNER (West Wing: x = 16..34, z = 48..76)
	#    Carved dark-oak & crimson-velvet trophy stand displaying 3 Masterwork Presentation Blades!
	st.fill_timber_box(Vector3i(16, 1, 48), Vector3i(21, 3, 74), false, &"mahogany")
	st.fill_timber_box(Vector3i(16, 4, 48), Vector3i(18, 28, 74), false, &"mahogany")
	st.fill_box_g(Vector3i(19, 5, 50), Vector3i(19, 26, 72), &"velvet_crimson", 0)
	# Gilded crown molding atop the rack
	st.fill_box_g(Vector3i(16, 28, 48), Vector3i(21, 29, 74), &"gold", 1)
	# 3 Horizontal Masterwork Swords mounted on gilded pegs at y = 9, 16, 23!
	for si in 3:
		var sy := 9 + si * 7
		# Gilded mounting brackets
		st.fill_box_g(Vector3i(19, sy - 1, 55), Vector3i(20, sy, 55), &"gold", 1)
		st.fill_box_g(Vector3i(19, sy - 1, 67), Vector3i(20, sy, 67), &"gold", 1)
		# Blade (z = 51..66), Crossguard (z = 67), Grip (z = 68..70), Pommel (z = 71)
		var blade_g: StringName = &"silver" if si == 2 else (&"steel" if si == 1 else &"brass")
		st.fill_box_g(Vector3i(20, sy, 51), Vector3i(20, sy + 1, 66), blade_g, 1)
		st.fill_box_g(Vector3i(20, sy - 2, 67), Vector3i(20, sy + 3, 67), &"gold", 1)
		st.fill_box_g(Vector3i(20, sy, 68), Vector3i(20, sy + 1, 70), &"velvet_crimson" if si == 2 else &"leather_bellows", 0)
		st.fill_box_g(Vector3i(20, sy, 71), Vector3i(20, sy + 1, 71), &"gold", 2)

	#    Guild Smiths Heraldic Banner hung on the West-North stone wall (x = 18..30, z = 16)
	var smith_arms: Dictionary = st.plan.get("guild_arms", {})
	if smith_arms.is_empty():
		smith_arms = {"division": "chevron", "field_primary": "gules", "field_secondary": "or", "charge": "anvil", "charge_tincture": "sable"}
	_build_wall_guild_banner(st, 26, 36, 16, smith_arms)

	# 6. GUILD ASSAY BENCH & OIL/WATER QUENCH TROUGHS (East Wing: x = 90..115, z = 48..76)
	#    Oak Quench Trough (x = 92..100, z = 46..56, y = 1..10) with dark oil surface
	st.fill_timber_box(Vector3i(92, 1, 46), Vector3i(100, 10, 56), false, &"doak")
	st.fill_box_g(Vector3i(93, 3, 47), Vector3i(99, 9, 55), &"quench_oil", 0)
	st.fill_box_g(Vector3i(92, 5, 46), Vector3i(100, 5, 56), &"iron", 0)
	#    Guild Assay Inspection Bench (x = 92..114, z = 60..76, y = 1..12)
	for lx_l: int in [93, 112]:
		for lz_l: int in [61, 74]:
			st.fill_timber_box(Vector3i(lx_l, 1, lz_l), Vector3i(lx_l + 1, 10, lz_l + 1), true, &"oak")
	st.fill_timber_box(Vector3i(92, 11, 60), Vector3i(114, 12, 76), false, &"honey_oak")
	# Brass Assay Balance Scale (grounded at x = 100, z = 68, y = 13..22)
	st.fill_box_g(Vector3i(98, 13, 66), Vector3i(102, 14, 70), &"brass", 0)
	st.fill_box_g(Vector3i(100, 15, 68), Vector3i(100, 22, 68), &"brass", 1)
	st.fill_box_g(Vector3i(95, 22, 68), Vector3i(105, 22, 68), &"gold", 1)
	# Left & Right hanging scale pans (6-connected down from beam ends!)
	st.fill_box_g(Vector3i(95, 17, 68), Vector3i(95, 21, 68), &"brass", 2)
	st.fill_box_g(Vector3i(94, 16, 67), Vector3i(96, 16, 69), &"gold", 1)
	st.fill_box_g(Vector3i(105, 17, 68), Vector3i(105, 21, 68), &"brass", 2)
	st.fill_box_g(Vector3i(104, 16, 67), Vector3i(106, 16, 69), &"gold", 1)
	# Touchstone assay slab, open Hallmark Ledger & red wax seal pot on bench
	st.fill_box_g(Vector3i(107, 13, 62), Vector3i(112, 14, 66), &"slate_board", 0)
	st.fill_box_g(Vector3i(109, 15, 64), Vector3i(110, 15, 65), &"gold", 2)  # Assay test streak!
	st.fill_box_g(Vector3i(106, 13, 69), Vector3i(112, 14, 74), &"parchment", 0)
	st.fill_box_g(Vector3i(94, 13, 72), Vector3i(96, 15, 74), &"wax_red", 0)

	# 7. Grounded Wrought-Iron Torch Braziers flanking South Entrance
	for bx: int in [46, 86]:
		st.fill_box_g(Vector3i(bx - 1, 1, 86), Vector3i(bx + 1, 2, 88), &"ashlar", 1)
		st.fill_box_g(Vector3i(bx, 3, 87), Vector3i(bx, 15, 87), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(bx - 2, 15, 85), Vector3i(bx + 2, 17, 89), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(bx - 1, 18, 86), Vector3i(bx + 1, 19, 88), &"forge_ember", 2)
		st.add_light(Vector3(st.wp(bx, 22, 87)), &"LAMP", 1.4, 7.0)

	st.door_world_pos = st.wp(66, 0, 96)
	st.anchors["master_hearth"] = st.wp(66, 14, 28)
	st.anchors["presentation_anvil"] = st.wp(66, 21, 58)
	st.anchors["assay_bench"] = st.wp(103, 13, 68)
	st.anchors["sword_rack"] = st.wp(20, 16, 61)
	st.interactables.append({"id": &"examine_masterwork", "world_pos": st.wp(66, 18, 58), "stand_pos": st.wp(66, 0, 68)})
	st.interactables.append({"id": &"assay_ledger", "world_pos": st.wp(103, 13, 68), "stand_pos": st.wp(103, 0, 80)})


# ===================================================================== 2. guild_charter_council_chamber

static func _build_guild_charter_council_chamber(st: _GuildBuildState) -> void:
	st.fill_ground_pad(&"ashlar")
	st.paint_cobble_rect(0, 0, 131, 111)

	# 1. Regal Checkered Limestone & Dark-Marble Council Floor (x = 8..123, z = 10..98)
	for lz in range(10, 98):
		for lx in range(8, 124):
			var on_rim := (lx <= 11 or lx >= 120 or lz <= 13 or lz >= 94)
			if on_rim:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			else:
				var sq := (((lx / 6) + (lz / 6)) % 2 == 0)
				st.put_g(lx, 0, lz, &"marble_light" if sq else &"marble_dark", 0)
	# Ceremonial Crimson & Gold Guild Runner Carpet leading to the Dais (x = 56..75, z = 44..95)
	for lz in range(44, 96):
		for lx in range(56, 76):
			var is_gold_edge := (lx == 56 or lx == 57 or lx == 74 or lx == 75 or lz == 95)
			st.put_g(lx, 0, lz, &"guild_or" if is_gold_edge else &"velvet_crimson", 0)

	# 2. Cutaway Grand Council Chamber Walls (North Stone & Oak-Wainscoted Wall + Flank Walls)
	for ly in range(1, 54):
		for lz in range(10, 15):
			for lx in range(8, 124):
				if ly <= 16 and lz == 14:
					# Carved mahogany wainscoting along North chamber face
					var rib := (lx % 6 == 0 or ly == 16 or ly == 1)
					st.put_g(lx, ly, lz, &"doak" if rib else &"mahogany", 0)
				elif ly >= 48:
					st.put_g(lx, ly, lz, &"ashlar", 0)
				else:
					# Clerestory arched stained-glass lancets at y = 38..46!
					var in_win := (ly >= 38 and ly <= 46 and ((lx >= 24 and lx <= 34) or (lx >= 61 and lx <= 71) or (lx >= 98 and lx <= 108)))
					if in_win:
						if lx == 24 or lx == 34 or lx == 61 or lx == 71 or lx == 98 or lx == 108 or ly == 46:
							st.put_g(lx, ly, lz, &"wrought_iron", 0)
						else:
							var sg: StringName = &"stained_amber" if ((lx + ly) % 3 == 0) else (&"stained_ruby" if (lx % 2 == 0) else &"stained_sapphire")
							st.put_g(lx, ly, lz, sg, 0)
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	# Decorative Stone Pilasters dividing the 3 Heraldic Banner Bays along the North Wall
	for px: int in [14, 46, 84, 116]:
		st.fill_box_g(Vector3i(px, 1, 15), Vector3i(px + 3, 52, 17), &"ashlar", 0)
		st.fill_box_g(Vector3i(px - 1, 50, 15), Vector3i(px + 4, 52, 18), &"gold", 1)

	# Side Cutaway Walls (West x = 8..13, East x = 118..123, z = 15..78)
	for side: int in [0, 1]:
		var wx0 := 8 if side == 0 else 118
		var wx1 := 13 if side == 0 else 123
		for lz in range(15, 78):
			var wh := 44 if lz <= 46 else (28 if lz <= 62 else 14)
			for ly in range(1, wh + 1):
				for lx in range(wx0, wx1 + 1):
					if ly <= 14:
						st.put_g(lx, ly, lz, &"mahogany", 0)
					elif ly == wh:
						st.put_g(lx, ly, lz, &"ashlar", 0)
					else:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	# Overhead Crenellated Cornice & Exposed Hammerbeam Ceiling Trusses at North Bay (z = 10..28)
	st.fill_box_g(Vector3i(8, 53, 10), Vector3i(123, 55, 22), &"ashlar", 0)
	for lx_c in range(10, 122, 8):
		st.fill_box_g(Vector3i(lx_c, 56, 10), Vector3i(lx_c + 3, 58, 13), &"ashlar", 1)

	# 3. THREE HANGING GUILD HERALDIC CRESTS (Live HeraldryGenerator arms on North Wall!)
	var arms_list: Array = st.plan.get("guild_arms_list", [])
	var fallback_arms := [
		{"division": "chevron", "field_primary": "gules", "field_secondary": "or", "charge": "anvil", "charge_tincture": "sable"},
		{"division": "quarterly", "field_primary": "azure", "field_secondary": "purpure", "charge": "crown", "charge_tincture": "or"},
		{"division": "per_fess", "field_primary": "vert", "field_secondary": "sable", "charge": "tower", "charge_tincture": "argent"},
	]
	var banner_xs := [30, 66, 102]
	for bi in 3:
		var barms: Dictionary = arms_list[bi] if (bi < arms_list.size() and arms_list[bi] is Dictionary and not (arms_list[bi] as Dictionary).is_empty()) else fallback_arms[bi]
		_build_wall_guild_banner(st, banner_xs[bi], 35, 15, barms)

	# 4. CARVED OAK GUILDMASTER DAIS & HIGH THRONE (North-Center: x = 40..92, z = 18..48)
	#    3 Stepped Carved Oak Platform Tiers with Gold Stair Nosings (y = 1..6)
	st.fill_timber_box(Vector3i(40, 1, 18), Vector3i(92, 2, 46), false, &"oak")
	st.fill_box_g(Vector3i(40, 2, 46), Vector3i(92, 2, 46), &"gold", 1)
	st.fill_timber_box(Vector3i(44, 3, 18), Vector3i(88, 4, 42), false, &"mahogany")
	st.fill_box_g(Vector3i(44, 4, 42), Vector3i(88, 4, 42), &"gold", 1)
	st.fill_timber_box(Vector3i(48, 5, 18), Vector3i(84, 6, 38), false, &"mahogany")
	st.fill_box_g(Vector3i(48, 6, 38), Vector3i(84, 6, 38), &"gold", 1)
	# Crimson dais carpet inlaid on top tier
	st.fill_box_g(Vector3i(52, 6, 20), Vector3i(80, 6, 36), &"velvet_crimson", 0)

	#    High Carved Guildmaster Chair (Center: x = 60..72, z = 20..28, y = 7..25)
	st.fill_timber_box(Vector3i(61, 7, 21), Vector3i(71, 11, 27), false, &"mahogany")
	st.fill_box_g(Vector3i(62, 11, 22), Vector3i(70, 11, 26), &"velvet_crimson", 1)  # Velvet cushion
	st.fill_timber_box(Vector3i(61, 12, 21), Vector3i(71, 24, 22), true, &"doak")      # Tall carved gothic back
	st.fill_box_g(Vector3i(63, 14, 22), Vector3i(69, 22, 22), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(65, 25, 21), Vector3i(67, 26, 22), &"gold", 2)             # Gilded crest finial
	st.fill_timber_box(Vector3i(60, 11, 21), Vector3i(61, 15, 27), false, &"mahogany")
	st.fill_timber_box(Vector3i(71, 11, 21), Vector3i(72, 15, 27), false, &"mahogany")

	#    Flanking Senior Warden Chairs (Left x = 49..56, Right x = 76..83, z = 23..29)
	for wx: int in [50, 76]:
		st.fill_timber_box(Vector3i(wx, 7, 23), Vector3i(wx + 6, 10, 28), false, &"oak")
		st.fill_box_g(Vector3i(wx + 1, 10, 24), Vector3i(wx + 5, 10, 27), &"velvet_navy", 0)
		st.fill_timber_box(Vector3i(wx, 11, 23), Vector3i(wx + 6, 19, 24), true, &"oak")
		st.fill_box_g(Vector3i(wx + 2, 19, 23), Vector3i(wx + 4, 20, 24), &"gold", 1)

	# 5. WAX-SEALED ROYAL CHARTER DESK (Center Foreground: x = 48..84, z = 54..68, y = 1..15)
	#    Ornate carved council table with velvet apron & gilded lion-foot bases
	for lx_p: int in [50, 81]:
		st.fill_timber_box(Vector3i(lx_p, 1, 56), Vector3i(lx_p + 2, 11, 66), true, &"mahogany")
		st.fill_box_g(Vector3i(lx_p - 1, 1, 55), Vector3i(lx_p + 3, 2, 67), &"gold", 0)
	st.fill_timber_box(Vector3i(48, 12, 54), Vector3i(84, 13, 68), false, &"mahogany")
	# Matte crimson velvet table runner hanging down front edge (6-connected from table top!)
	st.fill_box_g(Vector3i(56, 14, 54), Vector3i(76, 14, 68), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(56, 7, 68), Vector3i(76, 13, 68), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(56, 6, 68), Vector3i(76, 6, 68), &"guild_or", 1)

	#    Unfurled Royal Charter Scroll with Raised Red Wax Seal & Gold Ribbons (x = 59..73, z = 56..65, y = 15!)
	st.fill_box_g(Vector3i(59, 15, 56), Vector3i(73, 15, 65), &"parchment", 0)
	st.fill_box_g(Vector3i(58, 15, 56), Vector3i(58, 16, 65), &"parchment", 2)  # Rolled scroll ends
	st.fill_box_g(Vector3i(74, 15, 56), Vector3i(74, 16, 65), &"parchment", 2)
	# Crisp inked decree lines across parchment
	for iz: int in [58, 60, 62]:
		st.fill_box_g(Vector3i(61, 15, iz), Vector3i(70, 15, iz), &"guild_sable", 0)
	# Prominent Crimson Royal Wax Seal & Gold Silk Ribbon!
	st.fill_box_g(Vector3i(69, 15, 63), Vector3i(71, 16, 64), &"wax_red", 1)
	st.fill_box_g(Vector3i(70, 15, 65), Vector3i(70, 15, 66), &"guild_or", 1)
	# Brass Inkwell + White Quill Feather + Twin Gilded Candlesticks with Glowing Flames
	st.fill_box_g(Vector3i(77, 14, 58), Vector3i(79, 16, 60), &"brass", 1)
	st.line6_g(Vector3i(78, 17, 59), Vector3i(80, 21, 57), &"guild_argent", 1)
	for cx: int in [52, 80]:
		st.fill_box_g(Vector3i(cx - 1, 14, 56), Vector3i(cx + 1, 14, 58), &"gold", 0)
		st.fill_box_g(Vector3i(cx, 15, 57), Vector3i(cx, 19, 57), &"gold", 1)
		st.fill_box_g(Vector3i(cx, 20, 57), Vector3i(cx, 22, 57), &"parchment", 0)
		st.put_g(cx, 23, 57, &"guild_lamp", 0)
		st.add_light(Vector3(st.wp(cx, 25, 57)), &"CANDLE", 1.35, 6.5)

	# 6. IRON GUILD TREASURY STRONGBOX (East Wing: x = 94..112, z = 44..60)
	#    Stepped Stone Treasury Plinth + Heavy Riveted Wrought-Iron Strongbox with Gold Bullion!
	st.fill_box_g(Vector3i(94, 1, 44), Vector3i(112, 3, 60), &"ashlar", 0)
	st.fill_box_g(Vector3i(96, 4, 46), Vector3i(110, 14, 58), &"wrought_iron", 0)
	# Iron corner straps & steel rivets
	for ry in [5, 9, 13]:
		st.fill_box_g(Vector3i(96, ry, 46), Vector3i(110, ry, 46), &"steel", 0)
		st.fill_box_g(Vector3i(96, ry, 58), Vector3i(110, ry, 58), &"steel", 0)
	# Prominent Gilded Brass Escutcheon & Padlock on South Face
	st.fill_box_g(Vector3i(101, 9, 58), Vector3i(105, 13, 59), &"gold", 1)
	st.fill_box_g(Vector3i(102, 7, 59), Vector3i(104, 10, 59), &"brass", 1)
	# Stacked Guild Gold Ingot Bars & Silver Coin Coffer displayed atop the vaulted lid!
	st.fill_box_g(Vector3i(98, 15, 49), Vector3i(102, 16, 51), &"gold", 2)
	st.fill_box_g(Vector3i(103, 15, 49), Vector3i(107, 16, 51), &"gold", 1)
	st.fill_box_g(Vector3i(100, 17, 49), Vector3i(105, 18, 51), &"gold", 2)
	st.fill_box_g(Vector3i(99, 15, 53), Vector3i(106, 17, 56), &"silver", 1)

	# 7. ARCHIVE CHARTER BOOKCASES (West Wing: x = 15..24, z = 42..72)
	st.fill_timber_box(Vector3i(15, 1, 42), Vector3i(23, 30, 72), false, &"mahogany")
	for shelf_y: int in [6, 13, 20]:
		st.fill_box_g(Vector3i(18, shelf_y, 44), Vector3i(23, shelf_y + 4, 70), &"doak", 2)
		for bz in range(45, 70, 3):
			var bcol := (bz + shelf_y) % 4
			st.fill_box_g(Vector3i(20, shelf_y, bz), Vector3i(23, shelf_y + 3 + (bz % 2), bz + 1), &"book_binding", bcol)

	# Twin Standing Brass Floor Candelabra flanking the Dais
	for lx_c: int in [36, 96]:
		st.fill_box_g(Vector3i(lx_c - 1, 1, 34), Vector3i(lx_c + 1, 2, 36), &"brass", 0)
		st.fill_box_g(Vector3i(lx_c, 3, 35), Vector3i(lx_c, 22, 35), &"brass", 1)
		st.fill_box_g(Vector3i(lx_c - 2, 22, 35), Vector3i(lx_c + 2, 22, 35), &"gold", 1)
		for ox: int in [-2, 0, 2]:
			st.put_g(lx_c + ox, 23, 35, &"parchment", 0)
			st.put_g(lx_c + ox, 24, 35, &"guild_lamp", 0)
		st.add_light(Vector3(st.wp(lx_c, 26, 35)), &"CANDLE", 1.5, 8.0)

	st.door_world_pos = st.wp(66, 0, 98)
	st.anchors["guildmaster_dais"] = st.wp(66, 11, 24)
	st.anchors["charter_desk"] = st.wp(66, 15, 61)
	st.anchors["treasury_strongbox"] = st.wp(103, 14, 52)
	st.interactables.append({"id": &"lobby_charter_desk", "world_pos": st.wp(66, 15, 61), "stand_pos": st.wp(66, 0, 72)})
	st.interactables.append({"id": &"guild_strongbox", "world_pos": st.wp(103, 10, 58), "stand_pos": st.wp(103, 0, 64)})


# ===================================================================== 3. glass_and_goldsmith_atelier

static func _build_glass_and_goldsmith_atelier(st: _GuildBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	st.paint_cobble_rect(0, 0, 127, 111)

	# 1. Refined Limestone & Warm Slate Atelier Floor with Central Terracotta Inlay (x = 8..119, z = 10..96)
	for lz in range(10, 96):
		for lx in range(8, 120):
			if lx <= 10 or lx >= 117 or lz <= 12 or lz >= 93:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			elif lx >= 38 and lx <= 84 and lz >= 48 and lz <= 80:
				var rim := (lx == 38 or lx == 84 or lz == 48 or lz == 80)
				if rim:
					st.put_g(lx, 0, lz, &"terracotta_tile", 2)
				else:
					var sq := (((lx / 4) + (lz / 4)) % 2 == 0)
					st.put_g(lx, 0, lz, &"marble_light" if sq else &"terracotta_tile", 1)
			else:
				var checker := (((lx / 6) + (lz / 6)) % 2 == 0)
				st.put_g(lx, 0, lz, &"ashlar" if checker else &"marble_light", 1 if checker else 1)

	# 2. Half-Timbered Cream Limewash Atelier Walls (North + Cutaway West/East)
	for ly in range(1, 48):
		for lz in range(10, 15):
			for lx in range(8, 120):
				if ly <= 9:
					st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
				elif ly == 10 or ly == 46 or ly == 47 or lx <= 11 or lx >= 116 or lx == 44 or lx == 83:
					st.put_g(lx, ly, lz, &"oak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", 0 if ((lx + ly) % 3 != 0) else 1)

	for side: int in [0, 1]:
		var wx0 := 8 if side == 0 else 115
		var wx1 := 12 if side == 0 else 119
		for lz in range(15, 76):
			var wh := 40 if lz <= 46 else (24 if lz <= 62 else 12)
			for ly in range(1, wh + 1):
				for lx in range(wx0, wx1 + 1):
					if ly <= 9:
						st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
					elif ly == wh or lz == 46 or lz == 62:
						st.put_g(lx, ly, lz, &"oak", 0)
					else:
						st.put_g(lx, ly, lz, &"whitewash", 0)
	# Sloped clay peg-tile roof overhang at North edge (z = 10..24), anchored onto North wall y = 47!
	for lz in range(10, 25):
		var ry := 44 + (24 - lz) / 3
		for lx in range(8, 120):
			st.put_g(lx, ry, lz, &"tile", (lx + lz) % 3)
			st.put_g(lx, ry - 1, lz, &"oak", 1)

	# 3. LUMINOUS STAINED-GLASS SAMPLE FRAME (Center-North Hero Showpiece: x = 47..81, z = 16..24, y = 1..44)
	#    Carved Gothic Oak Easel Frame standing on heavy ashlar plinth holding a vivid leaded stained-glass rosette!
	st.fill_box_g(Vector3i(47, 1, 16), Vector3i(81, 6, 24), &"ashlar", 0)
	st.fill_timber_box(Vector3i(48, 7, 18), Vector3i(50, 44, 21), true, &"doak")
	st.fill_timber_box(Vector3i(78, 7, 18), Vector3i(80, 44, 21), true, &"doak")
	st.fill_timber_box(Vector3i(48, 7, 18), Vector3i(80, 9, 21), false, &"doak")
	st.fill_timber_box(Vector3i(48, 42, 18), Vector3i(80, 44, 21), false, &"doak")
	st.fill_box_g(Vector3i(62, 45, 19), Vector3i(66, 47, 20), &"gold", 1)  # Finial crest

	#    Leaded Jewel Stained-Glass Rosette & Lancet Grid (x = 51..77, y = 10..41, z = 19..20!)
	var rcx := 64
	var rcy := 28
	for ly in range(10, 42):
		for lx in range(51, 78):
			var dx := lx - rcx
			var dy := ly - rcy
			var r2 := dx * dx + dy * dy
			var is_lead := (lx == 51 or lx == 77 or ly == 10 or ly == 41 or ly == 18 or lx == 59 or lx == 69)
			if r2 >= 100 and r2 <= 126:
				is_lead = true
			if r2 >= 30 and r2 <= 42:
				is_lead = true
			if is_lead:
				st.put_g(lx, ly, 19, &"wrought_iron", 0)
				st.put_g(lx, ly, 20, &"wrought_iron", 0)
			else:
				var sg: StringName = &"stained_sapphire"
				if r2 < 30:
					sg = &"stained_amber" if (r2 < 12) else &"stained_ruby"
				elif r2 < 100:
					var quad := (1 if dx >= 0 else 0) + (2 if dy >= 0 else 0)
					if (dx * dy) == 0 or absi(dx) == absi(dy):
						sg = &"stained_amber"
					else:
						sg = [&"stained_ruby", &"stained_emerald", &"stained_sapphire", &"stained_amethyst"][quad]
				elif ly < 18:
					# Lower 3 sample swatch panels: Ruby, Emerald, Amethyst!
					sg = &"stained_ruby" if lx < 59 else (&"stained_emerald" if lx < 69 else &"stained_amethyst")
				else:
					sg = &"stained_sapphire" if ((lx + ly) % 3 != 0) else &"stained_amethyst"
				st.put_g(lx, ly, 19, sg, 0)
				st.put_g(lx, ly, 20, sg, 1)
	st.add_light(Vector3(st.wp(64, 28, 25)), &"STAINED", 1.7, 9.0)

	# 4. CUPELLING KILN & MOLTEN GOLD CRUCIBLES (West Wing: x = 16..40, z = 24..54)
	#    Domed brick & clay jeweler's crucible furnace (x = 16..34, z = 24..40)
	for ly in range(1, 28):
		var shrink := maxi(0, (ly - 14) / 2)
		var x0 := 16 + shrink
		var x1 := 34 - shrink
		var z0 := 24 + shrink
		var z1 := 40 - shrink
		if x0 > x1 or z0 > z1:
			break
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var open_mouth := (ly >= 10 and ly <= 17 and lx >= 21 and lx <= 29 and lz >= 36)
				if open_mouth:
					if ly <= 12 and lx >= 23 and lx <= 27 and lz <= 38:
						# Glowing Molten Gold Crucible seated inside the kiln mouth!
						st.put_g(lx, ly, lz, &"molten_gold", 1 if ly == 12 else 0)
					continue
				if ly == 9 and lx >= 21 and lx <= 29 and lz >= 32 and lz <= 38:
					st.put_g(lx, ly, lz, &"forge_ember", 1)
				else:
					st.put_w(st.wp(lx, ly, lz), Masonry.brick(st.pal, lx, ly, lz, &"hearth_brick"))
	# Brick chimney stack rising straight from dome top (x = 23..27, z = 30..34, y = 26..44)
	st.fill_box_g(Vector3i(23, 25, 30), Vector3i(27, 44, 34), &"hearth_brick", 0)
	st.fill_box_g(Vector3i(22, 43, 29), Vector3i(28, 44, 35), &"ashlar", 0)
	st.add_light(Vector3(st.wp(25, 14, 41)), &"CRUCIBLE", 2.0, 9.0)

	#    Crucible Cooling & Ingot Pouring Table (x = 18..36, z = 46..58)
	for lx_l: int in [19, 34]:
		for lz_l: int in [47, 56]:
			st.fill_timber_box(Vector3i(lx_l, 1, lz_l), Vector3i(lx_l + 1, 9, lz_l + 1), true, &"oak")
	st.fill_box_g(Vector3i(18, 10, 46), Vector3i(36, 11, 58), &"dstone", 0)  # Heatproof slate top
	# 3 Clay Crucibles (one glowing with freshly poured molten gold!) + cast gold & silver ingots
	for ci in 3:
		var cx := 21 + ci * 5
		st.fill_box_g(Vector3i(cx - 1, 12, 49), Vector3i(cx + 1, 15, 51), &"crucible_clay", ci % 2)
		st.put_g(cx, 15, 50, &"molten_gold" if ci == 0 else &"gold", 1)
	st.fill_box_g(Vector3i(21, 12, 54), Vector3i(25, 13, 55), &"gold", 2)
	st.fill_box_g(Vector3i(27, 12, 54), Vector3i(31, 13, 55), &"silver", 1)

	# 5. JEWELER'S LOUPE BENCH (Center Foreground: x = 44..78, z = 56..74)
	for lx_l: int in [45, 75]:
		for lz_l: int in [57, 72]:
			st.fill_timber_box(Vector3i(lx_l, 1, lz_l), Vector3i(lx_l + 1, 11, lz_l + 1), true, &"mahogany")
	st.fill_timber_box(Vector3i(44, 12, 56), Vector3i(78, 13, 74), false, &"honey_oak")
	# Matte navy velvet gem-setting mat on bench center
	st.fill_box_g(Vector3i(50, 14, 59), Vector3i(72, 14, 71), &"velvet_navy", 0)
	# Articulated Brass Jeweler's Loupe & Magnifier Stand (x = 56, z = 63, y = 15..22)
	st.fill_box_g(Vector3i(54, 15, 61), Vector3i(57, 15, 64), &"brass", 0)
	st.fill_box_g(Vector3i(55, 16, 62), Vector3i(55, 21, 62), &"brass", 1)
	st.fill_box_g(Vector3i(56, 21, 62), Vector3i(59, 21, 64), &"brass", 2)
	st.fill_box_g(Vector3i(58, 20, 64), Vector3i(60, 21, 66), &"gold", 1)
	st.put_g(59, 20, 65, &"vitrine_glass", 1)  # Crystal loupe lens!
	# Gemstones & Gold Chalice in progress beneath the loupe
	st.put_g(59, 15, 65, &"stained_ruby", 1)
	st.put_g(62, 15, 66, &"stained_emerald", 1)
	st.put_g(64, 15, 64, &"stained_sapphire", 1)
	st.fill_box_g(Vector3i(66, 15, 63), Vector3i(68, 15, 65), &"gold", 0)
	st.fill_box_g(Vector3i(67, 16, 64), Vector3i(67, 18, 64), &"gold", 1)
	st.fill_box_g(Vector3i(66, 19, 63), Vector3i(68, 21, 65), &"gold", 2)
	# Bench Brass Oil Lamp illuminating gemstones
	st.fill_box_g(Vector3i(73, 14, 60), Vector3i(75, 16, 62), &"brass", 1)
	st.fill_box_g(Vector3i(74, 17, 61), Vector3i(74, 20, 61), &"guild_lamp", 0)
	st.add_light(Vector3(st.wp(74, 22, 61)), &"LAMP", 1.5, 7.0)

	# 6. LOCKED BULLION DISPLAY CABINET (East Wing: x = 88..112, z = 28..64)
	#    Tall carved mahogany & leaded vitrine-glass treasury cabinet with gold padlock!
	st.fill_timber_box(Vector3i(88, 1, 28), Vector3i(112, 10, 64), false, &"mahogany")
	# Vertical mahogany cabinet corner stiles & top pediment (y = 11..36)
	for cx: int in [88, 110]:
		for cz: int in [28, 46, 62]:
			st.fill_timber_box(Vector3i(cx, 11, cz), Vector3i(cx + 2, 35, cz + 2), true, &"mahogany")
	# Solid back panel (x = 111..112) & velvet interior display shelves (y = 11, 20, 29)
	st.fill_timber_box(Vector3i(111, 11, 28), Vector3i(112, 35, 64), false, &"doak")
	for sy: int in [11, 20, 29]:
		st.fill_box_g(Vector3i(90, sy, 30), Vector3i(110, sy, 62), &"velvet_crimson", 0)
	# Top gilded cornice & crown pediment
	st.fill_timber_box(Vector3i(87, 35, 27), Vector3i(113, 37, 65), false, &"mahogany")
	st.fill_box_g(Vector3i(87, 37, 27), Vector3i(113, 38, 65), &"gold", 1)
	# Locked Bullion, Gilded Crown & Silverware displayed on the crimson shelves!
	# Bottom shelf (y = 12..15): Stacked Gold & Silver Bullion Bars!
	for bi in 4:
		var bz := 34 + bi * 7
		st.fill_box_g(Vector3i(95, 12, bz), Vector3i(104, 14, bz + 3), &"gold" if (bi % 2 == 0) else &"silver", 1)
		st.fill_box_g(Vector3i(97, 15, bz + 1), Vector3i(102, 16, bz + 2), &"gold", 2)
	# Middle shelf (y = 21..27): Masterwork Gilded Crown & Jewelled Ewer!
	st.fill_box_g(Vector3i(96, 21, 36), Vector3i(102, 24, 42), &"gold", 2)
	st.put_g(96, 25, 39, &"stained_ruby", 1)
	st.put_g(99, 25, 36, &"stained_sapphire", 1)
	st.put_g(99, 25, 42, &"stained_emerald", 1)
	st.fill_box_g(Vector3i(97, 21, 52), Vector3i(101, 27, 56), &"silver", 1)
	st.fill_box_g(Vector3i(98, 23, 51), Vector3i(100, 25, 51), &"gold", 1)
	# Top shelf (y = 30..33): Stained Glass Lanterns & Reliquary Boxes
	st.fill_box_g(Vector3i(96, 30, 38), Vector3i(102, 33, 44), &"gold", 1)
	st.fill_box_g(Vector3i(96, 30, 50), Vector3i(102, 33, 56), &"copper", 1)
	# Leaded glass display doors along West cabinet face (x = 89) + Heavy Brass Padlock!
	for lz in range(30, 62):
		for ly in range(12, 35):
			if lz == 46 or ly == 20 or ly == 29:
				st.put_g(89, ly, lz, &"brass", 0)
			elif (lx_mod_check(lz, ly)):
				st.put_g(89, ly, lz, &"vitrine_glass", 0)
	st.fill_box_g(Vector3i(87, 19, 45), Vector3i(89, 23, 48), &"gold", 1)  # Padlock escutcheon!

	# Goldsmith Guild Banner hung on North-East Wall (x = 98, z = 15)
	var gold_arms: Dictionary = st.plan.get("guild_arms", {})
	if gold_arms.is_empty():
		gold_arms = {"division": "bend", "field_primary": "azure", "field_secondary": "or", "charge": "crown", "charge_tincture": "gules"}
	_build_wall_guild_banner(st, 99, 34, 15, gold_arms)

	st.door_world_pos = st.wp(64, 0, 96)
	st.anchors["stained_glass_frame"] = st.wp(64, 24, 20)
	st.anchors["crucible_kiln"] = st.wp(25, 14, 34)
	st.anchors["loupe_bench"] = st.wp(60, 15, 65)
	st.anchors["bullion_cabinet"] = st.wp(98, 22, 46)
	st.interactables.append({"id": &"jeweler_bench", "world_pos": st.wp(60, 15, 65), "stand_pos": st.wp(60, 0, 78)})


static func lx_mod_check(lz: int, ly: int) -> bool:
	return (lz % 4 == 0) or (ly % 5 == 0)


# ===================================================================== 4. apprentice_workshop_yard

static func _build_apprentice_workshop_yard(st: _GuildBuildState) -> void:
	st.fill_ground_pad(&"grass")
	# Cobbled apprentice courtyard with grassy perimeter border (grounded at y = 0 on top of y = -1!)
	st.paint_cobble_rect(8, 8, 123, 103)
	for lz in range(8, 104):
		for lx in range(8, 124):
			if lx == 8 or lx == 123 or lz == 8 or lz == 103:
				st.put_g(lx, 0, lz, &"ashlar", 0)
			else:
				var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, 0, lz, &"mortar" if is_seam else &"cobble", 0 if is_seam else -1)

	# 1. Covered L-Shaped Timber Practice Bays (North Wing z = 12..46 + West Wing x = 12..46, z = 46..84)
	#    Low stone yard wall behind the practice bays
	for lx in range(12, 120):
		for ly in range(1, 22):
			for lz in range(12, 16):
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	for lz in range(16, 86):
		for ly in range(1, 20):
			for lx in range(12, 16):
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))

	#    Heavy Oak Timber Posts supporting the Sloped Clay-Tile Practice Roof Canopy!
	var post_coords := [
		Vector2i(14, 44), Vector2i(46, 44), Vector2i(82, 44), Vector2i(116, 44),
		Vector2i(14, 82), Vector2i(46, 82),
		Vector2i(14, 15), Vector2i(46, 15), Vector2i(82, 15), Vector2i(116, 15),
	]
	for pc: Vector2i in post_coords:
		var top_y := 34 if pc.y <= 16 else 27
		st.fill_box_g(Vector3i(pc.x - 1, 1, pc.y - 1), Vector3i(pc.x + 3, 3, pc.y + 3), &"ashlar", 1)
		st.fill_timber_box(Vector3i(pc.x, 4, pc.y), Vector3i(pc.x + 2, top_y, pc.y + 2), true, &"oak")
	# Tie Beams & 6-Connected Knee Braces
	st.fill_timber_box(Vector3i(14, 26, 44), Vector3i(118, 28, 46), false, &"oak")
	st.fill_timber_box(Vector3i(14, 33, 15), Vector3i(118, 35, 17), false, &"oak")
	st.fill_timber_box(Vector3i(46, 26, 44), Vector3i(48, 28, 84), false, &"oak")
	st.fill_timber_box(Vector3i(14, 33, 15), Vector3i(16, 35, 84), false, &"oak")
	for px: int in [14, 46, 82, 116]:
		st.line6_g(Vector3i(px + 1, 27, 44), Vector3i(px + 1, 34, 16), &"doak", 0)
		st.line6_g(Vector3i(px + 1, 22, 45), Vector3i(px + 1, 26, 40), &"oak", 1)

	#    Sloped Clay Peg-Tile Lean-To Roof over North Practice Bays (x = 12..120, z = 12..48)
	for lz in range(12, 49):
		var ry := 28 + (48 - lz) / 4
		for lx in range(12, 121):
			st.put_g(lx, ry, lz, &"tile", (lx + lz) % 3)
			if ry > 28 or lz == 12 or lz == 48 or lx == 12 or lx == 120:
				st.put_g(lx, ry - 1, lz, &"doak", 0)
	#    West Lean-To Extension (x = 12..50, z = 49..86)
	for lx in range(12, 51):
		var ry := 28 + (50 - lx) / 5
		for lz in range(49, 87):
			st.put_g(lx, ry, lz, &"tile", (lx + lz) % 3)
			if ry > 28 or lx == 12 or lx == 50 or lz == 86:
				st.put_g(lx, ry - 1, lz, &"doak", 0)

	# 2. BAY 1 (WEST): STONE-CARVING BLOCK & MASON'S BANKER (x = 20..40, z = 54..76)
	#    Sturdy Oak Banker Trestle
	for lx_b: int in [22, 36]:
		for lz_b: int in [56, 70]:
			st.fill_timber_box(Vector3i(lx_b, 1, lz_b), Vector3i(lx_b + 2, 10, lz_b + 2), true, &"oak")
	st.fill_timber_box(Vector3i(21, 10, 55), Vector3i(39, 12, 73), false, &"honey_oak")
	#    Half-Carved Pale Limestone Architectural Capital Block (stepped gothic volutes & relief!)
	st.fill_box_g(Vector3i(25, 13, 59), Vector3i(35, 21, 69), &"limestone_block", 0)
	# Carved recessed panels & scalloped cornice on top half
	st.fill_box_g(Vector3i(24, 21, 58), Vector3i(36, 22, 70), &"limestone_block", 2)
	st.fill_box_g(Vector3i(27, 15, 69), Vector3i(33, 19, 69), &"limestone_block", 1)
	# Mason's Mallet, Steel Chisels & Brass Plumb-Square on banker edge
	st.fill_box_g(Vector3i(22, 13, 68), Vector3i(24, 15, 71), &"oak", 0)
	st.fill_box_g(Vector3i(36, 13, 60), Vector3i(38, 13, 66), &"steel", 1)
	st.fill_box_g(Vector3i(36, 13, 68), Vector3i(38, 13, 72), &"brass", 1)
	# Limestone chips & dust scattered cleanly on floor beside banker (grounded y = 1!)
	for ci in 6:
		st.put_g(23 + ci * 3, 1, 75 + (ci % 2), &"limestone_block", 2)

	# 3. BAY 2 (NORTH-CENTER): SPRING-POLE WOOD-TURNING LATHE (x = 52..78, z = 22..40)
	#    Heavy Twin-Rail Oak Lathe Bed on A-Frame Legs
	for lx_l: int in [53, 74]:
		st.fill_timber_box(Vector3i(lx_l, 1, 24), Vector3i(lx_l + 2, 12, 26), true, &"doak")
		st.fill_timber_box(Vector3i(lx_l, 1, 32), Vector3i(lx_l + 2, 12, 34), true, &"doak")
		st.fill_timber_box(Vector3i(lx_l, 5, 26), Vector3i(lx_l + 2, 6, 32), false, &"oak")
	st.fill_timber_box(Vector3i(52, 12, 25), Vector3i(77, 14, 27), false, &"oak")
	st.fill_timber_box(Vector3i(52, 12, 31), Vector3i(77, 14, 33), false, &"oak")
	#    Headstock & Tailstock Poppets + Turned Baluster Spindle suspended between iron centers!
	st.fill_timber_box(Vector3i(55, 14, 26), Vector3i(58, 22, 32), true, &"mahogany")
	st.fill_timber_box(Vector3i(71, 14, 26), Vector3i(74, 22, 32), true, &"mahogany")
	# Turned oak spindle with decorative bead rings (x = 58..71, y = 18..20, z = 28..30)
	for lx in range(58, 72):
		var is_bead := (lx == 61 or lx == 65 or lx == 68)
		var r := 2 if is_bead else 1
		st.fill_box_g(Vector3i(lx, 19 - r / 2, 29 - r / 2), Vector3i(lx, 19 + r / 2, 29 + r / 2), &"honey_oak" if (lx % 2 == 0) else &"oak", 0)
	#    Foot Treadle Plank (y = 2, z = 28..38) + Matte Rope Drive Cord + Overhead Spring Pole (6-connected!)
	st.fill_timber_box(Vector3i(63, 1, 24), Vector3i(66, 2, 38), false, &"plank")
	st.fill_box_g(Vector3i(65, 2, 29), Vector3i(65, 28, 29), &"rope", 0)  # Vertical matte rope drive cord!
	st.line6_g(Vector3i(65, 28, 29), Vector3i(65, 32, 17), &"honey_oak", 0)  # Overhead sapling spring-pole!

	# 4. BAY 3 (NORTH-EAST): TRAINEE TOOL RACKS & PRACTICE BENCH (x = 86..114, z = 20..40)
	#    Tall Pegged Oak Tool Rack against North Wall (x = 88..112, z = 16..20, y = 1..25)
	st.fill_timber_box(Vector3i(88, 1, 16), Vector3i(112, 25, 18), false, &"oak")
	st.fill_timber_box(Vector3i(88, 8, 19), Vector3i(112, 9, 19), false, &"doak")
	st.fill_timber_box(Vector3i(88, 17, 19), Vector3i(112, 18, 19), false, &"doak")
	# Hanging Hand Saws, Tongs, Hammers & Framing Squares mounted on pegs (6-connected to rack!)
	for tx: int in [91, 96, 101, 106, 110]:
		st.fill_box_g(Vector3i(tx, 10, 19), Vector3i(tx + 1, 16, 19), &"steel", 1)
		st.fill_box_g(Vector3i(tx, 19, 19), Vector3i(tx + 1, 23, 19), &"iron" if (tx % 2 == 0) else &"brass", 0)
	# Apprentice Tool Bench + Stacked Oak Lumber & Raw Ashlar Blocks
	st.fill_timber_box(Vector3i(90, 1, 28), Vector3i(110, 9, 36), false, &"oak")
	st.fill_box_g(Vector3i(92, 10, 30), Vector3i(98, 11, 34), &"iron", 0)
	st.fill_box_g(Vector3i(101, 10, 30), Vector3i(107, 12, 34), &"limestone_block", 0)

	# 5. ROOFED GUILD NOTICE SLATE & APPRENTICE BELL (South-East Courtyard: x = 80..108, z = 64..78)
	#    Grounded Oak Posts + Dark Slate Posting Board + Pinned Parchment Ordinances & Wax Seals!
	st.fill_box_g(Vector3i(81, 1, 68), Vector3i(85, 3, 72), &"ashlar", 0)
	st.fill_box_g(Vector3i(103, 1, 68), Vector3i(107, 3, 72), &"ashlar", 0)
	st.fill_timber_box(Vector3i(82, 4, 69), Vector3i(84, 30, 71), true, &"doak")
	st.fill_timber_box(Vector3i(104, 4, 69), Vector3i(106, 30, 71), true, &"doak")
	# Dark Slate Notice Board (x = 85..103, y = 10..26, z = 70)
	st.fill_box_g(Vector3i(85, 10, 70), Vector3i(103, 26, 70), &"slate_board", 0)
	st.fill_timber_box(Vector3i(84, 9, 69), Vector3i(104, 10, 71), false, &"oak")
	st.fill_timber_box(Vector3i(84, 26, 69), Vector3i(104, 27, 71), false, &"oak")
	# Pinned Parchment Guild Notices & Red Wax Seals on South Face (z = 71)
	st.fill_box_g(Vector3i(87, 18, 71), Vector3i(92, 24, 71), &"parchment", 0)
	st.put_g(90, 19, 71, &"wax_red", 1)
	st.fill_box_g(Vector3i(95, 19, 71), Vector3i(101, 24, 71), &"parchment", 1)
	st.put_g(98, 20, 71, &"wax_red", 1)
	st.fill_box_g(Vector3i(88, 12, 71), Vector3i(95, 16, 71), &"parchment", 0)
	# Chalk tally marks on remaining slate
	st.put_g(98, 14, 71, &"guild_argent", 1)
	st.put_g(100, 14, 71, &"guild_argent", 1)
	st.put_g(100, 12, 71, &"guild_argent", 1)
	# Small Pitched Clay-Tile Hood Roof over Notice Slate + Hanging Brass Apprentice Bell
	for dy in range(0, 5):
		st.fill_box_g(Vector3i(81, 28 + dy, 66 + dy), Vector3i(107, 28 + dy, 74 - dy), &"tile", dy % 2)
	st.fill_box_g(Vector3i(93, 27, 72), Vector3i(95, 27, 72), &"iron", 0)
	st.fill_box_g(Vector3i(93, 25, 72), Vector3i(95, 26, 72), &"brass", 2)  # Hanging bell!

	# Courtyard Lantern Post (Center-South x = 64, z = 74)
	st.fill_box_g(Vector3i(63, 1, 73), Vector3i(65, 3, 75), &"ashlar", 0)
	st.fill_timber_box(Vector3i(64, 4, 74), Vector3i(64, 24, 74), true, &"doak")
	st.fill_box_g(Vector3i(64, 24, 74), Vector3i(64, 24, 77), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(63, 21, 76), Vector3i(65, 23, 78), &"guild_lamp", 0)
	st.add_light(Vector3(st.wp(64, 22, 77)), &"LAMP", 1.6, 8.5)

	st.door_world_pos = st.wp(66, 0, 102)
	st.anchors["stone_carving_block"] = st.wp(30, 18, 64)
	st.anchors["wood_lathe"] = st.wp(65, 19, 29)
	st.anchors["tool_racks"] = st.wp(100, 15, 19)
	st.anchors["notice_slate"] = st.wp(94, 18, 71)
	st.interactables.append({"id": &"apprentice_task_board", "world_pos": st.wp(94, 18, 71), "stand_pos": st.wp(94, 0, 78)})
	st.interactables.append({"id": &"practice_lathe", "world_pos": st.wp(65, 18, 29), "stand_pos": st.wp(65, 0, 42)})


# ===================================================================== Shared Wall-Hung Guild Heraldry Banner

static func _build_wall_guild_banner(st: _GuildBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	# Iron mounting brackets plugged into wall at wall_z - 1 -> crossbar at wall_z + 1 (100% 6-connected!)
	st.fill_box_g(Vector3i(cx - 5, top_y, wall_z - 1), Vector3i(cx - 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx + 5, top_y, wall_z - 1), Vector3i(cx + 5, top_y + 1, wall_z + 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 6, top_y, wall_z + 1), Vector3i(cx + 6, top_y + 1, wall_z + 1), &"wrought_iron", 1)
	st.put_g(cx - 7, top_y, wall_z + 1, &"gold", 2)
	st.put_g(cx + 7, top_y, wall_z + 1, &"gold", 2)

	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "azure")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "anvil")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"guild_azure")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, &"guild_or")
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"guild_or")

	# 11x16 Matte Non-Swaying Heraldic Guild Banner hanging cleanly downwards from top_y - 1 -> top_y - 16!
	for dy in range(16):
		var wy := top_y - 1 - dy
		for dx in range(-5, 6):
			# Classic swallowtail notch at bottom 4 rows
			if dy >= 12 and absi(dx) <= (dy - 12):
				continue
			var nx := (dx * 1000) / 5
			var ny := (dy * 1000) / 15
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = g1 if slot == 0 else g2
			if dy == 15 or absi(dx) == 5:
				fg = &"guild_or"
			st.put_g(cx + dx, wy, wall_z + 1, fg, 0)
			if dy >= 2 and dy <= 10 and absi(dx) <= 3:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((dy - 2) * 24) / 9
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, gc, 1)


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

class _GuildBuildState:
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
		walk_start_world = o + Vector3i(14, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x - 14, 0, ls.z - 10)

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

	func fill_ground_pad(surface_group := &"cobble") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_cobble_rect(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if is_seam and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"cobble", p.x / 2, 1, p.z / 2))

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
		res["hash"] = GuildHallVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
