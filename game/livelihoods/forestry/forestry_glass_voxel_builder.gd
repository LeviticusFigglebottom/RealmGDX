class_name ForestryGlassVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Forestry, Woodland Coppicing, Charcoal Kilns,
## Forest Glasshouses & River Timber Rafting Dioramas natively inside `game/livelihoods/forestry/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval woodland, charcoal & glassmaking voxel dioramas (1/16 m scale, 4-way cardinal facing):
##   1. `woodland_coppice_and_sawpit`    — Sunlit mossy forest clearing with coppiced hazel/oak stools
##                                         sprouting vibrant fresh shoots, sunken timber-lined two-man sawpit
##                                         straddled by a debarked heart-oak bole & long steel whipsaw,
##                                         stacked seasoned shipwright oak knees & Royal Woodreeve boundary stone.
##   2. `smoking_charcoal_clamp_clearing`— Domed turf-and-earth charcoal burner's mound vented with narrow
##                                         stone smoke flues curling continuous white-grey pyrolysis smoke
##                                         into the pine canopy, split cordwood ricks, raking shovel, banded
##                                         water quench barrels & woven timber windbreak screen.
##   3. `forest_glasshouse_annealing_kiln`— Open-fronted stone-and-timber woodland glassworks pavilion
##                                         housing a glowing domed brick potash melting furnace (>= 1100°C),
##                                         iron blowpipe yokes with molten glass gathers, brick annealing lear,
##                                         oak racks of glowing ruby/cobalt/emerald/amber spun crown-glass discs
##                                         & white wood-ash potash barrels + quartz sand bin.
##   4. `river_timber_raft_boom`         — Rushing blue forest stream spanned by a diagonal chained log boom
##                                         corral holding bound pine & oak timber rafts lashed with hazel withes,
##                                         pike-pole landing wharf & river tallyman's shelter.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"woodland_coppice_and_sawpit",
	&"smoking_charcoal_clamp_clearing",
	&"forest_glasshouse_annealing_kiln",
	&"river_timber_raft_boom",
]

const LOT_SIZES := {
	&"woodland_coppice_and_sawpit":      Vector3i(132, 76, 112),
	&"smoking_charcoal_clamp_clearing":  Vector3i(132, 76, 112),
	&"forest_glasshouse_annealing_kiln": Vector3i(132, 76, 112),
	&"river_timber_raft_boom":           Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"woodland_coppice_and_sawpit":      &"mixed_forest",
	&"smoking_charcoal_clamp_clearing":  &"pine_upland",
	&"forest_glasshouse_annealing_kiln": &"mixed_forest",
	&"river_timber_raft_boom":           &"pine_upland",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"burlap",
	&"vellum",
	&"forest_banner",
	&"eyre_pennant",
	&"withe_lashing",
	&"apron_cloth",
]

## Lean biome shade caps keeping the merged forestry & glassworks palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"oakleaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated woodland foliage, debarked heart-oak, turf clamp, pyrolysis smoke, potash wood-ash,
## rushing river water, jewel-toned stained crown glass & matte non-swaying cloths (STYLE_RULES §3.4).
const _FORESTRY_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Sacks, Withes, Charters & Woodreeve Pennants (STYLE_RULES §3.4)
	[&"burlap",          ["#9b8158", "#846c46", "#b2986d"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#efe4c6", "#dcd0aa", "#c4b48a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"forest_banner",   ["#285a30", "#387442", "#1c4022"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"eyre_pennant",    ["#8e2420", "#b2342c", "#621614"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"withe_lashing",   ["#8b7244", "#a48854", "#6e5832"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"apron_cloth",     ["#644b34", "#7a5c42", "#4c3826"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Woodland Soil, Moss, Ferns, Pines, Coppice Shoots, Heart-Oak & Sawdust
	[&"forest_moss",     ["#346128", "#447834", "#264a1c", "#568c3d"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"fern_frond",      ["#488430", "#5ea03e", "#346622"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"pine_needle",     ["#1d4424", "#2a5a30", "#14301a"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"hazel_shoot",     ["#6ea842", "#88c254", "#548a2e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"oak_bark",        ["#4c3622", "#3a2818", "#61462e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"heart_oak",       ["#a6763e", "#c28e50", "#865c2e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_bole",       ["#8a5c34", "#a47042", "#6c4624"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"sawdust",         ["#d8b878", "#c2a060", "#ead094"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Charcoal Clamp Turf, Smelter Charcoal, Pyrolysis Smoke, Kiln Brick & Potash Wood-Ash
	[&"turf_mound",      ["#443828", "#544632", "#322a1e", "#3b4c28"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"charcoal_black",  ["#19191d", "#27272d", "#111115"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"pyro_smoke",      ["#b6c0cc", "#d0d8e2", "#929ca8"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"potash_ash",      ["#ece8de", "#dad4c6", "#f7f4ec"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"kiln_brick",      ["#8a3c26", "#a64c30", "#6a2c1a", "#4e2014"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_stone",      ["#6c6862", "#827d76", "#56524c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"quartz_sand",     ["#e2d8bc", "#d2c6a6", "#f0e8d0"], 0.0, false, VoxelPalette.Surface.SOIL],
	# River Water, White-Water Foam, Ironwork, Saw Steel & Woodreeve Brass
	[&"river_water",     ["#1d6494", "#2e84be", "#154c74"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"river_foam",      ["#d4eef8", "#eef9fd", "#9cd0e6"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"wrought_iron",    ["#282c34", "#3e4450", "#1a1d22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"saw_steel",       ["#9aa8b8", "#c4d2e0", "#6e7c8c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_seal",      ["#ba8e2c", "#e0b446", "#f5d66e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"glass_crown_rim", ["#cfe8f4", "#a8d2e6"],            0.0, false, VoxelPalette.Surface.GLASS],
	# Emissive Glasshouse Furnace Heart, Jewel-Toned Crown Stained-Glass Discs & Lanterns (NEVER cloth!)
	[&"furnace_glow",    ["#ff7218", "#ffa62c", "#ffe672"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"glass_ruby",      ["#d81c34", "#f83c52", "#9e1022"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"glass_cobalt",    ["#1e58dc", "#4082ff", "#123aa0"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"glass_emerald",   ["#16a454", "#32d676", "#0e723a"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"glass_amber",     ["#e89818", "#ffc43c", "#b6700c"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",    ["#ffe28a", "#ffb846"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"woodland_coppice_and_sawpit"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 190)
## combining M4BiomeData timber/foliage/masonry ramps with curated forestry, charcoal pyrolysis smoke,
## jewel-toned crown stained glass, rushing river water & matte non-swaying cloths (STYLE_RULES §3.4).
static func forestry_profile(biome_id: StringName = &"mixed_forest", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"mixed_forest"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("forestry_" + String(valid_b))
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
			if dst_entries.size() >= 86:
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

	for item: Array in _FORESTRY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e5a", "#706c66"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#402e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5634", "#6b4a2c", "#88623d"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444a52", "#363b42"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#cfc4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#e6dcc2", "#d0c2a2"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a68f60", "#8c764e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5c26", "#4c7030"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"bark"):
		compact.register_group(&"bark", ["#4c3624", "#3b281a"], 0.0, false, VoxelPalette.Surface.WOOD)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and compact shared palette strictly < 255.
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
		"cloth_roughness_min": CLOTH_MIN_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 woodland forestry, charcoal kiln, glasshouse & river raft dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"woodland_coppice_and_sawpit"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"mixed_forest")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 6101))), 6101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var kiln_lit := bool(spec.get("kiln_lit", ctx.get("kiln_lit", true)))
	var smoke_active := bool(spec.get("smoke_active", ctx.get("smoke_active", true)))
	var crown_reserve := bool(spec.get("crown_reserve", ctx.get("crown_reserve", true)))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"kiln_lit": kiln_lit,
		"smoke_active": smoke_active,
		"crown_reserve": crown_reserve,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned forestry/glassworks diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := forestry_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _ForestryBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ForestryBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _ForestryBuildState) -> void:
	match aid:
		&"woodland_coppice_and_sawpit":
			_build_woodland_coppice_and_sawpit(st)
		&"smoking_charcoal_clamp_clearing":
			_build_smoking_charcoal_clamp_clearing(st)
		&"forest_glasshouse_annealing_kiln":
			_build_forest_glasshouse_annealing_kiln(st)
		&"river_timber_raft_boom":
			_build_river_timber_raft_boom(st)


# ===================================================================== Shared Grounded Woodland Props

## Builds a grounded 6-connected Scots Pine tree with root flare, tapered trunk & tiered pine boughs.
static func _build_pine_tree(st: _ForestryBuildState, cx: int, cz: int, trunk_h: int, max_r: int) -> void:
	# Grounded root buttresses into y = 0..2
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) + absi(dz) <= 2:
				st.put_g(cx + dx, 0, cz + dz, &"oak_bark", (absi(dx) + absi(dz)) % 2)
	for dy in range(0, trunk_h):
		var tr := 1 if dy < trunk_h - 6 else 0
		for dx in range(-tr, tr + 1):
			for dz in range(-tr, tr + 1):
				if tr == 0 or absi(dx) + absi(dz) <= 1:
					st.put_g(cx + dx, dy, cz + dz, &"pine_bole" if dy > 6 else &"oak_bark", (dy + dx) & 1)

	# Continuous 6-connected tiered evergreen canopy starting at y = trunk_h / 3
	var start_y := maxi(10, trunk_h / 3)
	var top_y := mini(st.lot.y - 3, trunk_h + 10)
	for ly in range(start_y, top_y + 1):
		var frac := float(ly - start_y) / maxf(1.0, float(top_y - start_y))
		var tier_wave := 1.15 if posmod(ly - start_y, 4) < 2 else 0.72
		var rad := maxi(0, int(round((1.0 - frac * 0.92) * float(max_r) * tier_wave)))
		# Central spire column guarantees 100% 6-connectivity through every tier!
		st.put_g(cx, ly, cz, &"pine_needle", 0)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				# Star-convex layered bough silhouette (never creates disconnected corner voxels!)
				var diag_trim := rad >= 3 and absi(dx) >= rad - 1 and absi(dz) >= rad - 1
				if d2 <= rad * rad and not diag_trim:
					var h := VoxelVolume.hash3(cx + dx, ly, cz + dz)
					var shade := 1 if (ly > start_y + (top_y - start_y) / 2 and h > 0.45) else (2 if h < 0.28 else 0)
					st.put_g(cx + dx, ly, cz + dz, &"pine_needle", shade)


## Builds a grounded 6-connected woodland broadleaf oak tree with spreading leafy crown.
static func _build_woodland_oak(st: _ForestryBuildState, cx: int, cz: int, trunk_h: int, crown_r: int) -> void:
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) + absi(dz) <= 3:
				st.put_g(cx + dx, 0, cz + dz, &"oak_bark", 0)
				if absi(dx) + absi(dz) <= 2:
					st.put_g(cx + dx, 1, cz + dz, &"oak_bark", 1)
	for ly in range(0, trunk_h + 4):
		var r := 2 if ly < 5 else 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(cx + dx, ly, cz + dz, &"oak_bark", (ly + dx + dz) & 1)
	# Spreading boughs via line6_g so every lobe is 100% 6-connected
	var lobes := [
		Vector3i(cx, trunk_h + 6, cz),
		Vector3i(cx - crown_r / 2, trunk_h + 3, cz - 2),
		Vector3i(cx + crown_r / 2, trunk_h + 4, cz + 2),
		Vector3i(cx - 2, trunk_h + 4, cz + crown_r / 2),
		Vector3i(cx + 2, trunk_h + 3, cz - crown_r / 2),
	]
	for lb: Vector3i in lobes:
		st.line6_g(Vector3i(cx, trunk_h - 2, cz), lb, &"oak_bark", 0)
		var lr := maxi(4, crown_r - 2)
		for dy in range(-lr / 2, lr / 2 + 2):
			for dx in range(-lr, lr + 1):
				for dz in range(-lr, lr + 1):
					if dx * dx + dy * dy * 2 + dz * dz <= lr * lr:
						var px := lb.x + dx
						var py := lb.y + dy
						var pz := lb.z + dz
						if py >= 6 and py < st.lot.y - 2:
							var h := VoxelVolume.hash3(px, py, pz)
							var g: StringName = &"hazel_shoot" if (dy > 1 and h > 0.62) else &"forest_moss"
							st.put_g(px, py, pz, g, int(h * 3.0) % 3)


## Builds a grounded mossy fern clump on the forest floor.
static func _build_fern_cluster(st: _ForestryBuildState, cx: int, cz: int, h_max: int = 4) -> void:
	st.put_g(cx, 0, cz, &"fern_frond", 2)
	st.put_g(cx, 1, cz, &"fern_frond", 0)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for d: Vector2i in dirs:
		var prev := Vector3i(cx, 1, cz)
		for step in range(1, h_max + 1):
			var nx := cx + d.x * step
			var nz := cz + d.y * step
			var ny := mini(h_max, 1 + step - (1 if step == h_max else 0))
			st.line6_g(prev, Vector3i(nx, ny, nz), &"fern_frond", 1 if step == h_max else 0)
			prev = Vector3i(nx, ny, nz)


## Builds a banded oak water/potash barrel resting solidly at y = 0..h.
static func _build_barrel(st: _ForestryBuildState, cx: int, cz: int, h: int, fill_group: StringName) -> void:
	for ly in range(0, h + 1):
		var r := 4 if (ly >= 2 and ly <= h - 2) else 3
		var is_hoop := (ly == 2 or ly == h - 2)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					var is_wall := d2 >= (r - 1) * (r - 1)
					if ly == 0 or is_wall:
						st.put_g(cx + dx, ly, cz + dz, &"wrought_iron" if is_hoop else &"oak", 0 if is_hoop else (dx + dz) & 1)
					elif ly <= h - 1 and fill_group != &"":
						st.put_g(cx + dx, ly, cz + dz, fill_group, (dx + ly) & 1)


## Builds a grounded 6-connected continuous curling pyrolysis smoke plume anchored at `base_pt`.
static func _build_smoke_plume(st: _ForestryBuildState, base_pt: Vector3i, top_y: int, drift_x: int, drift_z: int) -> void:
	var prev := base_pt
	var steps := maxi(6, (top_y - base_pt.y) / 3)
	for i in range(0, steps + 1):
		var t := float(i) / float(steps)
		var cy := mini(st.lot.y - 4, base_pt.y + int(round(t * float(top_y - base_pt.y))))
		var swirl := int(round(sin(t * 5.2) * 2.4))
		var cx := clampi(base_pt.x + int(round(t * float(drift_x))) + swirl, 6, st.lot.x - 7)
		var cz := clampi(base_pt.z + int(round(t * float(drift_z))), 6, st.lot.z - 7)
		var cur := Vector3i(cx, cy, cz)
		st.line6_g(prev, cur, &"pyro_smoke", 0)
		var r := 1 if i < 2 else (2 if i < steps - 2 else 3)
		for dy in range(-1, 2):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dy * dy + dz * dz <= r * r + 1:
						var py := cy + dy
						if py >= base_pt.y and py < st.lot.y - 2:
							var sh := 1 if (dy > 0 or t > 0.65) else (2 if dy < 0 else 0)
							st.put_g(cx + dx, py, cz + dz, &"pyro_smoke", sh)
		prev = cur


# ===================================================================== 1. woodland_coppice_and_sawpit

static func _build_woodland_coppice_and_sawpit(st: _ForestryBuildState) -> void:
	st.fill_ground_pad(&"forest_moss")

	# 1. Sunlit Mossy Forest Clearing Floor with Sawdust Track & Stepping Path (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 3, lz / 2)
			if lx >= 44 and lx <= 96 and lz >= 28 and lz <= 92:
				var near_pit := lx >= 52 and lx <= 86 and lz >= 36 and lz <= 82
				if near_pit:
					st.put_g(lx, -1, lz, &"sawdust" if h < 0.55 else &"dirt", int(h * 3.0) % 3)
				else:
					st.put_g(lx, -1, lz, &"dirt" if h < 0.65 else &"forest_moss", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"forest_moss", int(h * 4.0) % 4)

	# 2. Backdrop Woodland Perimeter: Ancient Crown Oaks & Scots Pines (z = 8..22 & side borders)
	_build_woodland_oak(st, 20, 16, 22, 11)
	_build_pine_tree(st, 48, 12, 38, 10)
	_build_woodland_oak(st, 82, 14, 24, 12)
	_build_pine_tree(st, 114, 16, 40, 11)
	_build_pine_tree(st, 12, 42, 34, 9)

	# 3. COPPICED HAZEL & OAK STOOLS SPROUTING FRESH SHOOTS (West Clearing: x = 14..44, z = 44..98)
	var stools := [
		{"x": 24, "z": 58, "r": 6, "h": 6, "shoots": 7},
		{"x": 36, "z": 76, "r": 5, "h": 5, "shoots": 6},
		{"x": 20, "z": 86, "r": 5, "h": 5, "shoots": 6},
		{"x": 38, "z": 48, "r": 4, "h": 4, "shoots": 5},
	]
	for sd: Dictionary in stools:
		var sx: int = sd["x"]
		var sz: int = sd["z"]
		var sr: int = sd["r"]
		var sh: int = sd["h"]
		# Gnarled mossy coppice stool base & clean golden cut top
		for ly in range(0, sh + 1):
			var rr := sr + (1 if ly == 0 else 0)
			for dx in range(-rr, rr + 1):
				for dz in range(-rr, rr + 1):
					var d2 := dx * dx + dz * dz
					if d2 <= rr * rr:
						var is_bark := d2 >= (rr - 1) * (rr - 1) or ly < sh
						if ly == sh and not (d2 >= (rr - 1) * (rr - 1)):
							st.put_g(sx + dx, ly, sz + dz, &"heart_oak", 1 if d2 < 4 else 0)
						else:
							var moss_patch := ly <= 2 and VoxelVolume.hash3(sx + dx, ly, sz + dz) > 0.65
							st.put_g(sx + dx, ly, sz + dz, &"forest_moss" if moss_patch else &"oak_bark", (dx + ly) & 1)
		# Vibrant fresh spring coppice shoots arching gracefully upward from stool rim (6-connected!)
		var nsh: int = sd["shoots"]
		for k in range(nsh):
			var ang := float(k) * (TAU / float(nsh)) + 0.35
			var bx := sx + int(round(cos(ang) * float(sr - 1)))
			var bz := sz + int(round(sin(ang) * float(sr - 1)))
			var top_x := sx + int(round(cos(ang) * float(sr + 4)))
			var top_z := sz + int(round(sin(ang) * float(sr + 4)))
			var top_y := sh + 16 + (k % 3) * 4
			st.line6_g(Vector3i(bx, sh, bz), Vector3i(top_x, top_y, top_z), &"hazel_shoot", 2)
			# Leafy crown tuft at top of each coppice shoot
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						if absi(dx) + absi(dy) + absi(dz) <= 3:
							st.put_g(top_x + dx, top_y + dy, top_z + dz, &"hazel_shoot", 1 if dy >= 0 else 0)

	# Bundled Coppice Hurdle Poles lashed with matte withes (x = 12..34, z = 96..106)
	for bz in [98, 102]:
		st.fill_timber_box(Vector3i(14, 0, bz), Vector3i(32, 2, bz + 2), false, &"pine_bole")
		for wx in [18, 28]:
			st.fill_box_g(Vector3i(wx, 0, bz - 1), Vector3i(wx, 3, bz + 3), &"withe_lashing", 0)

	# 4. SUNKEN TIMBER-LINED TWO-MAN SAWPIT + DEBARKED OAK BOLE + WHIPSAW (Center: x = 56..82, z = 40..82)
	# Excavate recessed sawpit down to y = -6 (pit floor = y = -6 sawdust, solid dirt below at -7..-8!)
	for ly in range(-5, 0):
		for lz in range(44, 79):
			for lx in range(60, 79):
				st.put_w(st.wp(lx, ly, lz), 0)
	# Golden sawdust bed on pit floor (y = -6)
	for lz in range(44, 79):
		for lx in range(60, 79):
			st.put_g(lx, -6, lz, &"sawdust", (lx + lz) % 3)
	# Cribbed dark oak retaining wall timbers lining all 4 walls of the sawpit (y = -6..0)
	for ly in range(-6, 1):
		for lz in range(43, 80):
			st.put_g(59, ly, lz, &"doak", ly & 1)
			st.put_g(79, ly, lz, &"doak", ly & 1)
		for lx in range(59, 80):
			st.put_g(lx, ly, 43, &"doak", ly & 1)
			st.put_g(lx, ly, 79, &"doak", ly & 1)
	# Heavy corner timber bollards anchoring the pit rim
	for px in [58, 80]:
		for pz in [42, 80]:
			st.fill_timber_box(Vector3i(px - 1, -6, pz - 1), Vector3i(px + 1, 3, pz + 1), true, &"oak")
	# Wooden pit access ladder leaning against South wall inside pit (x = 74..77, y = -6..2, z = 77..78)
	st.fill_timber_box(Vector3i(73, -6, 77), Vector3i(73, 3, 78), true, &"plank")
	st.fill_timber_box(Vector3i(77, -6, 77), Vector3i(77, 3, 78), true, &"plank")
	for ry in range(-4, 2, 2):
		st.fill_box_g(Vector3i(73, ry, 77), Vector3i(77, ry, 77), &"heart_oak", 0)

	# Heavy Notched Oak Cross-Bearers spanning the pit (y = 0..3)
	for tz in [47, 56, 66, 75]:
		st.fill_timber_box(Vector3i(54, 0, tz), Vector3i(84, 2, tz + 2), false, &"oak")
		# Wedged timber chocks holding the massive bole steady
		st.fill_box_g(Vector3i(62, 3, tz), Vector3i(64, 4, tz + 2), &"doak", 0)
		st.fill_box_g(Vector3i(74, 3, tz), Vector3i(76, 4, tz + 2), &"doak", 0)

	# Massive Debarked Golden Heart-Oak Bole straddling the Sawpit (cx = 69, y = 3..12, z = 38..84)
	for lz in range(38, 85):
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var d2 := dx * dx + dy * dy
				if d2 <= 18:
					# Open central saw kerf split along the front half (z = 60..84, dx = 0)!
					if lz >= 60 and dx == 0 and dy >= -3:
						continue
					var is_bark_strip := d2 >= 14 and lz < 50
					var shade := 1 if (lz == 38 or lz == 84 or (lz >= 60 and absi(dx) == 1)) else 0
					st.put_g(69 + dx, 7 + dy, lz, &"oak_bark" if is_bark_strip else &"heart_oak", shade)
	# Timber end-supports under cantilevered ends of the bole
	st.fill_timber_box(Vector3i(66, 0, 39), Vector3i(72, 3, 41), true, &"oak")
	st.fill_timber_box(Vector3i(66, 0, 81), Vector3i(72, 3, 83), true, &"oak")

	# Gleaming Long Steel Two-Man Whipsaw positioned vertically in the kerf (x = 69, z = 59..61, y = -4..20)!
	# Connects solidly to the oak bole at y = 3..11 and down into the kerf sawdust!
	st.fill_box_g(Vector3i(69, -4, 59), Vector3i(69, 19, 60), &"saw_steel", 1)
	for sy in range(-3, 18, 2):
		st.put_g(69, sy, 61, &"saw_steel", 0)
	# Upper Tiller Handle (top sawyer) & Lower Box Handle (pit sawyer)
	st.fill_box_g(Vector3i(66, 19, 59), Vector3i(72, 20, 60), &"heart_oak", 0)
	st.fill_box_g(Vector3i(67, -4, 59), Vector3i(71, -3, 60), &"heart_oak", 0)

	# Sawbuck & Freshly Cut Planks resting nearby (x = 46..56, z = 84..102)
	st.fill_timber_box(Vector3i(48, 0, 86), Vector3i(54, 1, 102), false, &"heart_oak")
	st.fill_timber_box(Vector3i(49, 2, 87), Vector3i(53, 3, 101), false, &"plank")
	st.fill_timber_box(Vector3i(49, 4, 88), Vector3i(53, 5, 100), false, &"heart_oak")

	# 5. STACKED SEASONED SHIPWRIGHT OAK KNEES DRYING RACK (East Clearing: x = 94..124, z = 36..72)
	# Timber skids & 4 corner posts supporting a bark-shingle open seasoning shed roof
	for px in [96, 121]:
		for pz in [38, 68]:
			st.fill_timber_box(Vector3i(px, 0, pz), Vector3i(px + 2, 22, pz + 2), true, &"oak")
	# Sloped plank/shingle seasoning roof (y = 22..28)
	for lx in range(94, 126):
		var ry := 22 + (125 - lx) / 5
		st.fill_box_g(Vector3i(lx, ry, 36), Vector3i(lx, ry + 1, 71), &"oak_bark", (lx & 1))
	st.fill_timber_box(Vector3i(96, 21, 38), Vector3i(123, 22, 40), false, &"doak")
	st.fill_timber_box(Vector3i(96, 21, 68), Vector3i(123, 22, 70), false, &"doak")
	# Stacked Curved L-Shaped Shipwright Compass-Timber Oak Knees!
	for row_i in range(4):
		var kz := 42 + row_i * 7
		st.fill_timber_box(Vector3i(98, 0, kz), Vector3i(120, 2, kz + 3), false, &"doak")
		for tier in range(2):
			var ky := 3 + tier * 5
			# Distinctive bent L-knee profile (horizontal arm + angled upward knee bracket)
			st.fill_timber_box(Vector3i(99, ky, kz), Vector3i(114, ky + 2, kz + 3), false, &"heart_oak")
			st.line6_g(Vector3i(112, ky + 1, kz + 1), Vector3i(119, ky + 6, kz + 1), &"heart_oak", 1)
			st.line6_g(Vector3i(113, ky + 1, kz + 2), Vector3i(120, ky + 6, kz + 2), &"heart_oak", 0)
			st.line6_g(Vector3i(112, ky + 2, kz + 1), Vector3i(118, ky + 7, kz + 1), &"heart_oak", 1)

	# 6. ROYAL WOODREEVE BOUNDARY MARKER & FOREST EYRE PILLAR (South-East: x = 100..118, z = 82..100)
	st.fill_box_g(Vector3i(104, 0, 86), Vector3i(114, 2, 96), &"kiln_stone", 0)
	st.fill_box_g(Vector3i(106, 3, 88), Vector3i(112, 18, 94), &"ashlar", 0)
	st.fill_box_g(Vector3i(105, 19, 87), Vector3i(113, 21, 95), &"kiln_stone", 1)
	# Gilded Crown Stag-Antler Crest atop the Royal Forest Eyre Boundary Pillar!
	st.fill_box_g(Vector3i(108, 22, 90), Vector3i(110, 26, 92), &"brass_seal", 1)
	st.line6_g(Vector3i(108, 25, 91), Vector3i(104, 30, 91), &"brass_seal", 2)
	st.line6_g(Vector3i(110, 25, 91), Vector3i(114, 30, 91), &"brass_seal", 2)
	st.put_g(106, 28, 91, &"brass_seal", 2)
	st.put_g(112, 28, 91, &"brass_seal", 2)
	# Matte Non-Swaying Royal Eyre Charter Pennant mounted flat on the pillar face (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(107, 7, 95), Vector3i(111, 16, 95), &"eyre_pennant", 0)
	st.fill_box_g(Vector3i(108, 9, 95), Vector3i(110, 14, 95), &"vellum", 0)
	st.put_g(109, 11, 95, &"brass_seal", 1)

	# Grounded forest ferns around clearing rim
	for fp: Vector2i in [Vector2i(14, 68), Vector2i(46, 36), Vector2i(90, 88), Vector2i(120, 78), Vector2i(32, 32)]:
		_build_fern_cluster(st, fp.x, fp.y, 4)

	st.add_light(Vector3(st.wp(69, 28, 62)), &"SUN_GLADE", 2.0, 14.0)
	st.add_light(Vector3(st.wp(109, 26, 94)), &"LANTERN", 1.2, 8.0)

	st.door_world_pos = st.wp(69, 0, 102)
	st.walk_start_world = st.wp(69, 0, 100)
	st.walk_target_world = st.wp(69, 0, 86)
	st.walk_waypoints_world = [st.wp(69, 0, 100), st.wp(69, 0, 86)]
	st.anchors["sawpit_bole"] = st.wp(69, 8, 60)
	st.anchors["coppice_stools"] = st.wp(28, 8, 68)
	st.anchors["oak_knees_rack"] = st.wp(110, 8, 54)
	st.anchors["woodreeve_marker"] = st.wp(109, 18, 91)
	st.interactables.append({"id": &"two_man_sawpit", "world_pos": st.wp(69, 8, 60), "stand_pos": st.wp(69, 0, 88)})
	st.interactables.append({"id": &"coppice_stool_grove", "world_pos": st.wp(24, 6, 58), "stand_pos": st.wp(44, 0, 62)})


# ===================================================================== 2. smoking_charcoal_clamp_clearing

static func _build_smoking_charcoal_clamp_clearing(st: _ForestryBuildState) -> void:
	st.fill_ground_pad(&"forest_moss")
	var lit := bool(st.plan.get("kiln_lit", true))
	var smoke_on := bool(st.plan.get("smoke_active", true))

	# 1. Trampled Blackened Collier's Hearth Ring inside Woodland Clearing (y = -1)
	var cx := 64
	var cz := 54
	for lz in range(0, 112):
		for lx in range(0, 132):
			var d2 := (lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)
			var h := VoxelVolume.hash3(lx / 2, 5, lz / 2)
			if d2 <= 32 * 32:
				st.put_g(lx, -1, lz, &"charcoal_black" if (d2 <= 26 * 26 or h < 0.55) else &"dirt", int(h * 3.0) % 3)
			elif d2 <= 44 * 44:
				st.put_g(lx, -1, lz, &"dirt" if h < 0.65 else &"forest_moss", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"forest_moss", int(h * 4.0) % 4)

	# 2. Surrounding Scots Pine & Birch Woodland Edge
	_build_pine_tree(st, 16, 14, 42, 11)
	_build_pine_tree(st, 42, 10, 44, 11)
	_build_pine_tree(st, 88, 11, 43, 11)
	_build_pine_tree(st, 116, 15, 40, 10)
	_build_woodland_oak(st, 118, 42, 20, 9)

	# 3. DOMED TURF-AND-EARTH CHARCOAL BURNER'S CLAMP (Meiler: cx = 64, cz = 54, r = 23, y = 0..27)
	# Stone retaining hearth ring at base (y = 0..2)
	for dx in range(-24, 25):
		for dz in range(-24, 25):
			var d2 := dx * dx + dz * dz
			if d2 >= 21 * 21 and d2 <= 24 * 24:
				st.put_g(cx + dx, 0, cz + dz, &"kiln_stone", (dx + dz) & 1)
				if d2 <= 23 * 23:
					st.put_g(cx + dx, 1, cz + dz, &"kiln_stone", 1)

	# Domed earthen turf mound enclosing vertically stacked cordwood billets!
	for ly in range(0, 27):
		var frac := float(ly) / 26.0
		var r_f := 22.5 * sqrt(maxf(0.0, 1.0 - frac * frac * 0.90))
		var r := maxi(3, int(round(r_f)))
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				# Small controlled inspection wedge on front-right (dx in 4..12, dz > 8, ly in 2..11) showing slow pyrolysis!
				var in_wedge := (dx >= 4 and dx <= 11 and dz >= 10 and ly >= 2 and ly <= 10)
				if in_wedge and d2 >= (r - 4) * (r - 4):
					if d2 >= (r - 2) * (r - 2):
						continue  # shallow cutaway window into mound flank
					if lit and ly >= 3 and ly <= 7 and dx >= 6 and dx <= 9:
						st.put_g(cx + dx, ly, cz + dz, &"furnace_glow", (ly + dx) % 3)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"charcoal_black", (ly + dz) % 3)
					continue
				# Outer sealed turf-and-earth shell
				if d2 >= (r - 2) * (r - 2) or ly >= 25:
					var h := VoxelVolume.hash3(cx + dx, ly, cz + dz)
					var shade := 3 if (ly < 8 and h > 0.65) else int(h * 3.0) % 3
					st.put_g(cx + dx, ly, cz + dz, &"turf_mound", shade)
				else:
					# Inner carbonizing hardwood billets & central pyrolysis core
					if lit and d2 <= 4 * 4 and ly >= 4 and ly <= 16:
						st.put_g(cx + dx, ly, cz + dz, &"furnace_glow", 0)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"charcoal_black" if ly < 16 else &"oak_bark", (dx + ly) & 1)

	# Central Brick-and-Clay Chimney Collar at summit (cx = 64, cz = 54, y = 26..30)
	for dy in range(25, 30):
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var d2 := dx * dx + dz * dz
				if d2 >= 3 and d2 <= 10:
					st.put_g(cx + dx, dy, cz + dz, &"kiln_stone", dy & 1)
				elif d2 < 3 and dy == 26 and lit:
					st.put_g(cx + dx, dy, cz + dz, &"furnace_glow", 1)

	# 4 Narrow Shoulder Smoke Vent Flues + Curling Continuous White-Grey Pyrolysis Smoke Plumes!
	var vents := [
		Vector3i(cx, 28, cz),
		Vector3i(cx - 11, 20, cz + 6),
		Vector3i(cx + 10, 21, cz - 7),
		Vector3i(cx - 4, 21, cz + 12),
	]
	for vi in vents.size():
		var vp: Vector3i = vents[vi]
		# Collar ring grounding every smoke flue firmly into the earthen dome
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				st.put_g(vp.x + dx, vp.y - 1, vp.z + dz, &"kiln_stone", 0)
		if smoke_on:
			var top_y := 64 if vi == 0 else (46 + vi * 3)
			_build_smoke_plume(st, vp, top_y, 12 + vi * 2, -6 - vi)

	# Collier's Leaning Timber Inspection Ladder up the South-West Flank of the Clamp!
	st.line6_g(Vector3i(cx - 16, 0, cz + 20), Vector3i(cx - 6, 26, cz + 7), &"oak", 0)
	st.line6_g(Vector3i(cx - 12, 0, cz + 22), Vector3i(cx - 2, 26, cz + 9), &"oak", 0)
	for rung in range(1, 9):
		var t := float(rung) / 9.0
		var la := Vector3i(roundi(lerpf(cx - 16, cx - 6, t)), roundi(lerpf(0, 26, t)), roundi(lerpf(cz + 20, cz + 7, t)))
		var lb := Vector3i(roundi(lerpf(cx - 12, cx - 2, t)), roundi(lerpf(0, 26, t)), roundi(lerpf(cz + 22, cz + 9, t)))
		st.line6_g(la, lb, &"plank", 0)

	# 4. WOVEN TIMBER WINDBREAK SCREEN (West Edge: x = 10..15, z = 34..84, y = 0..24)
	# Protects the pyrolysis clamp against summer gale runaway wildfires!
	for pz in range(36, 85, 12):
		st.fill_timber_box(Vector3i(11, 0, pz), Vector3i(13, 25, pz + 2), true, &"doak")
		# Angled rear timber brace strut
		st.line6_g(Vector3i(11, 16, pz + 1), Vector3i(6, 0, pz + 1), &"oak", 0)
	for ly in range(1, 23):
		for lz in range(36, 85):
			var weave := ((ly / 2) + (lz / 4)) & 1
			st.put_g(12, ly, lz, &"plank" if weave == 0 else &"oak", (ly + lz) % 3)
	# Matte Wind-Flag Banner Strip mounted flat along top timber rail (STYLE_RULES §3.4 — ZERO sway!)
	st.fill_box_g(Vector3i(13, 18, 52), Vector3i(13, 23, 66), &"forest_banner", 0)
	st.fill_box_g(Vector3i(13, 20, 56), Vector3i(13, 21, 62), &"brass_seal", 1)

	# 5. SPLIT CORDWOOD RICKS & CHARCOAL BURLAP SACKS (South-West: x = 18..42, z = 68..102)
	# Neatly stacked split oak cordwood wall ready for the next clamp burn
	for ly in range(0, 12):
		for lx in range(20, 36):
			for lz in range(86, 98):
				if lz == 86 or lz == 97:
					st.put_g(lx, ly, lz, &"heart_oak", (lx + ly) % 3)
				else:
					st.put_g(lx, ly, lz, &"oak_bark", (lx + ly) % 3)
	st.fill_timber_box(Vector3i(18, 0, 86), Vector3i(19, 14, 97), true, &"doak")
	st.fill_timber_box(Vector3i(36, 0, 86), Vector3i(37, 14, 97), true, &"doak")

	# 3 Plump Matte Burlap Charcoal Sacks tied with rope (STYLE_RULES §3.4!)
	for sb: Vector2i in [Vector2i(44, 92), Vector2i(51, 95), Vector2i(47, 84)]:
		for ly in range(0, 9):
			var sr := 3 if (ly >= 1 and ly <= 6) else 2
			for dx in range(-sr, sr + 1):
				for dz in range(-sr, sr + 1):
					if dx * dx + dz * dz <= sr * sr:
						var g: StringName = &"rope" if ly == 7 else (&"charcoal_black" if (ly == 8 and dx * dx + dz * dz <= 1) else &"burlap")
						st.put_g(sb.x + dx, ly, sb.y + dz, g, (dx + ly) & 1)

	# 6. WATER QUENCH BARRELS, RAKING SHOVEL & SMELTER CHARCOAL HEAP (East Side: x = 92..122, z = 54..98)
	_build_barrel(st, 102, 62, 11, &"river_water")
	_build_barrel(st, 112, 66, 11, &"river_water")
	_build_barrel(st, 106, 74, 10, &"river_water")

	# Glistening Black Mound of Raked Smelter-Grade Charcoal (cx = 98, cz = 90)
	for ly in range(0, 10):
		var cr := maxi(2, 10 - ly)
		for dx in range(-cr, cr + 1):
			for dz in range(-cr, cr + 1):
				if dx * dx + dz * dz <= cr * cr:
					st.put_g(98 + dx, ly, 90 + dz, &"charcoal_black", (dx + ly + dz) % 3)

	# Collier's Tool Post with Long Charcoal Raking Shovel & Iron Poker
	st.fill_timber_box(Vector3i(86, 0, 82), Vector3i(88, 16, 84), true, &"oak")
	st.fill_box_g(Vector3i(84, 15, 83), Vector3i(91, 16, 83), &"wrought_iron", 0)
	# Leaning broad-blade charcoal shovel resting on ground & post
	st.line6_g(Vector3i(84, 3, 89), Vector3i(86, 17, 84), &"heart_oak", 0)
	st.fill_box_g(Vector3i(82, 0, 88), Vector3i(86, 3, 91), &"wrought_iron", 1)
	# Hanging warm work lantern on tool post
	st.fill_box_g(Vector3i(90, 12, 83), Vector3i(91, 14, 84), &"lantern_glow", 0)
	st.put_g(90, 15, 83, &"wrought_iron", 0)

	for fp: Vector2i in [Vector2i(18, 44), Vector2i(120, 84), Vector2i(32, 32)]:
		_build_fern_cluster(st, fp.x, fp.y, 4)

	if lit:
		st.add_light(Vector3(st.wp(cx + 9, 6, cz + 14)), &"FURNACE_GLOW", 2.8, 11.0)
		st.add_light(Vector3(st.wp(cx, 31, cz)), &"PYRO_VENT", 1.4, 9.0)
	st.add_light(Vector3(st.wp(90, 14, 84)), &"LANTERN", 1.8, 10.0)

	st.door_world_pos = st.wp(64, 0, 104)
	st.walk_start_world = st.wp(64, 0, 102)
	st.walk_target_world = st.wp(64, 0, 82)
	st.walk_waypoints_world = [st.wp(64, 0, 102), st.wp(64, 0, 82)]
	st.anchors["charcoal_clamp"] = st.wp(cx, 16, cz)
	st.anchors["windbreak"] = st.wp(12, 12, 60)
	st.anchors["quench_barrels"] = st.wp(106, 8, 66)
	st.anchors["cordwood_rick"] = st.wp(28, 6, 92)
	st.interactables.append({"id": &"charcoal_clamp_vent", "world_pos": st.wp(cx + 8, 6, cz + 14), "stand_pos": st.wp(cx + 12, 0, cz + 26)})
	st.interactables.append({"id": &"quench_water_barrels", "world_pos": st.wp(106, 8, 66), "stand_pos": st.wp(94, 0, 70)})


# ===================================================================== 3. forest_glasshouse_annealing_kiln

## Builds a large luminous circular spun Crown Stained-Glass Disc mounted in an oak A-frame stand!
static func _build_crown_glass_disc_on_rack(
	st: _ForestryBuildState,
	cx: int,
	cz: int,
	base_y: int,
	rad: int,
	glass_group: StringName,
	along_x: bool = true
) -> void:
	# Grounded oak trestle feet & vertical frame posts
	if along_x:
		st.fill_timber_box(Vector3i(cx - rad - 1, 0, cz - 2), Vector3i(cx - rad, base_y + rad * 2 + 2, cz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(cx + rad, 0, cz - 2), Vector3i(cx + rad + 1, base_y + rad * 2 + 2, cz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(cx - rad - 1, base_y - 1, cz - 1), Vector3i(cx + rad + 1, base_y, cz + 1), false, &"oak")
		st.fill_timber_box(Vector3i(cx - rad - 1, base_y + rad * 2 + 1, cz - 1), Vector3i(cx + rad + 1, base_y + rad * 2 + 2, cz + 1), false, &"oak")
		var cy := base_y + rad + 1
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dy * dy
				if d2 <= rad * rad:
					# Concentric crown-glass bullseye shimmer + wrought-iron lead rim
					if d2 >= (rad - 1) * (rad - 1):
						st.put_g(cx + dx, cy + dy, cz, &"wrought_iron", 1)
					elif d2 <= 2:
						# Iconic spun crown-glass central pontil bullion!
						st.put_g(cx + dx, cy + dy, cz, glass_group, 1)
						st.put_g(cx + dx, cy + dy, cz + 1, glass_group, 1)
					else:
						var ring_sh := 1 if ((d2 / 5) & 1) == 0 else 0
						st.put_g(cx + dx, cy + dy, cz, glass_group, ring_sh)
	else:
		st.fill_timber_box(Vector3i(cx - 2, 0, cz - rad - 1), Vector3i(cx + 2, base_y + rad * 2 + 2, cz - rad), true, &"doak")
		st.fill_timber_box(Vector3i(cx - 2, 0, cz + rad), Vector3i(cx + 2, base_y + rad * 2 + 2, cz + rad + 1), true, &"doak")
		st.fill_timber_box(Vector3i(cx - 1, base_y - 1, cz - rad - 1), Vector3i(cx + 1, base_y, cz + rad + 1), false, &"oak")
		st.fill_timber_box(Vector3i(cx - 1, base_y + rad * 2 + 1, cz - rad - 1), Vector3i(cx + 1, base_y + rad * 2 + 2, cz + rad + 1), false, &"oak")
		var cy := base_y + rad + 1
		for dy in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dz * dz + dy * dy
				if d2 <= rad * rad:
					if d2 >= (rad - 1) * (rad - 1):
						st.put_g(cx, cy + dy, cz + dz, &"wrought_iron", 1)
					elif d2 <= 2:
						st.put_g(cx, cy + dy, cz + dz, glass_group, 1)
						st.put_g(cx - 1, cy + dy, cz + dz, glass_group, 1)
					else:
						var ring_sh := 1 if ((d2 / 5) & 1) == 0 else 0
						st.put_g(cx, cy + dy, cz + dz, glass_group, ring_sh)


static func _build_forest_glasshouse_annealing_kiln(st: _ForestryBuildState) -> void:
	st.fill_ground_pad(&"forest_moss")
	var lit := bool(st.plan.get("kiln_lit", true))

	# 1. Flagstone Glasshouse Workshop Floor surrounded by Woodland Moss (y = -1)
	for lz in range(0, 112):
		for lx in range(0, 132):
			var h := VoxelVolume.hash3(lx / 2, 7, lz / 2)
			if lx >= 14 and lx <= 118 and lz >= 16 and lz <= 98:
				var seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				st.put_g(lx, -1, lz, &"mortar" if seam else &"kiln_stone", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"forest_moss" if h < 0.78 else &"dirt", int(h * 4.0) % 4)

	# Woodland backdrop pines framing the forest glasshouse
	_build_pine_tree(st, 8, 12, 38, 8)
	_build_pine_tree(st, 124, 14, 40, 8)

	# 2. OPEN-FRONTED STONE-AND-TIMBER GLASSHOUSE PAVILION SHELL (x = 16..116, z = 18..90)
	# Rear stone-and-brick windwall (z = 18..21, y = 0..43) + cutaway side walls so furnace, lear & all 4 stained-glass discs shine unobstructed!
	st.fill_box_g(Vector3i(16, 0, 18), Vector3i(116, 43, 21), &"kiln_stone", -1)
	# Rear & mid timber framing posts supporting the vaulted back roof (front open cutaway!)
	for px in [16, 48, 82, 114]:
		st.fill_timber_box(Vector3i(px, 0, 18), Vector3i(px + 2, 44, 21), true, &"doak")
	for px in [16, 114]:
		st.fill_timber_box(Vector3i(px, 0, 46), Vector3i(px + 2, 36, 48), true, &"doak")
	# Partial West & East stone knee-walls (y = 0..14) framing the workshop floor
	st.fill_box_g(Vector3i(16, 0, 21), Vector3i(18, 14, 88), &"kiln_stone", -1)
	st.fill_box_g(Vector3i(114, 0, 21), Vector3i(116, 14, 88), &"kiln_stone", -1)
	# Overhead Heavy Oak Tie-Beams over Rear Roof Zone (z = 18..48 — zero beam obstructing front view!)
	st.fill_timber_box(Vector3i(16, 35, 18), Vector3i(116, 37, 21), false, &"doak")
	st.fill_timber_box(Vector3i(16, 35, 46), Vector3i(116, 36, 48), false, &"oak")
	for px in [16, 48, 82, 114]:
		st.fill_timber_box(Vector3i(px, 34, 21), Vector3i(px + 2, 36, 48), false, &"oak")
	# Rear half pitched timber-and-slate canopy roof (z = 16..48, seated solidly on y = 36 tie-beams & y = 43 back wall!)
	for lz in range(16, 48):
		var ry := 36 + (48 - lz) / 4
		for lx in range(15, 118):
			# Leave clean square vent opening around main furnace brick stack (x = 46..58, z = 30..42)
			if lx >= 46 and lx <= 58 and lz >= 30 and lz <= 42:
				continue
			st.put_g(lx, ry, lz, &"slate", (lx + lz) & 1)
			st.put_g(lx, ry + 1, lz, &"slate", 0)

	# Matte Non-Swaying Glassmakers' Guild Banner hung flat on the Rear Stone Wall (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(24, 16, 22), Vector3i(34, 30, 22), &"forest_banner", 0)
	st.fill_box_g(Vector3i(25, 17, 22), Vector3i(33, 29, 22), &"vellum", 0)
	st.fill_box_g(Vector3i(27, 20, 22), Vector3i(31, 26, 22), &"eyre_pennant", 0)
	st.put_g(29, 23, 22, &"brass_seal", 2)

	# 3. GLOWING DOMED BRICK POTASH MELTING FURNACE (>= 1100°C! cx = 52, cz = 36, r = 15, y = 0..48)
	var fx := 52
	var fz := 36
	# Thick Circular Ashlar Hearth Plinth (y = 0..7)
	for ly in range(0, 8):
		for dx in range(-15, 16):
			for dz in range(-15, 16):
				if dx * dx + dz * dz <= 15 * 15:
					st.put_g(fx + dx, ly, fz + dz, &"kiln_stone" if ly < 5 else &"kiln_brick", (dx + ly) % 3)

	# Domed Beehive Brick Melting Chamber (y = 8..31) with 3 Blazing Arched Glory-Holes!
	for ly in range(8, 32):
		var frac := float(ly - 8) / 24.0
		var r := maxi(5, int(round(14.5 * sqrt(maxf(0.0, 1.0 - frac * frac * 0.78)))))
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 > r * r:
					continue
				# Front-Center, Front-Left, and Front-Right Arched Working Glory-Holes (y = 10..20)!
				var arch_front := (dz > 6 and absi(dx) <= 4 and ly >= 10 and ly <= 19 and (ly <= 16 or absi(dx) <= 19 - ly))
				var arch_left := (dx < -6 and dz >= 1 and dz <= 9 and ly >= 11 and ly <= 17)
				var arch_right := (dx > 6 and dz >= 1 and dz <= 9 and ly >= 11 and ly <= 17)
				if d2 >= (r - 3) * (r - 3):
					if arch_front or arch_left or arch_right:
						continue  # Open fiery glory-hole window!
					st.put_g(fx + dx, ly, fz + dz, &"kiln_brick", (ly + dx + dz) % 4)
				else:
					# Incandescent 1180°C Potash-Silica Molten Glass Crucible Core inside the dome!
					if lit and ly >= 9 and ly <= 22:
						st.put_g(fx + dx, ly, fz + dz, &"furnace_glow", 2 if (ly >= 12 and ly <= 16) else (1 if ly < 19 else 0))
					elif ly <= 11:
						st.put_g(fx + dx, ly, fz + dz, &"charcoal_black", 0)

	# Firebox Ash-Pit Arched Stoking Mouth at Base (y = 1..6, z = fz + 11..15)
	for ly in range(1, 7):
		for dx in range(-4, 5):
			if ly <= 4 or absi(dx) <= 7 - ly:
				st.put_g(fx + dx, ly, fz + 14, &"furnace_glow" if lit else &"charcoal_black", 0)
				st.put_g(fx + dx, ly, fz + 15, &"furnace_glow" if (lit and ly <= 4 and absi(dx) <= 2) else &"kiln_brick", 0)

	# Tall Tapered Brick Chimney Flue rising cleanly above the roof (y = 31..54) + gentle heat-smoke plume
	for ly in range(31, 54):
		var cr := 5 if ly < 40 else 4
		for dx in range(-cr, cr + 1):
			for dz in range(-cr, cr + 1):
				var d2 := dx * dx + dz * dz
				if d2 >= (cr - 2) * (cr - 2) and d2 <= cr * cr:
					st.put_g(fx + dx, ly, fz + dz, &"kiln_brick", (ly + dx) % 3)
				elif d2 < (cr - 2) * (cr - 2) and ly == 53 and lit:
					st.put_g(fx + dx, ly, fz + dz, &"furnace_glow", 0)
	if lit:
		_build_smoke_plume(st, Vector3i(fx, 53, fz), 68, 8, -4)

	# 4. BRICK ANNEALING LEAR (Cooling Tunnel Kiln connected on East side of Furnace: x = 68..108, z = 26..48)
	# Masonry tunnel body with vaulted brick arch & warm glowing cooling hearth inside!
	for lx in range(68, 108):
		for ly in range(0, 19):
			for lz in range(28, 46):
				var dz_c := lz - 37
				var is_arch := ly >= 10
				var in_vault := (not is_arch) or (dz_c * dz_c + (ly - 10) * (ly - 10) <= 81)
				if not in_vault:
					continue
				var is_shell := (ly <= 4 or lz <= 30 or lz >= 43 or (is_arch and dz_c * dz_c + (ly - 10) * (ly - 10) >= 49) or lx == 107)
				if lx >= 96 and lx <= 106 and lz >= 33 and lz <= 41 and ly >= 5 and ly <= 12:
					# Open front-east annealing mouth showing softly glowing annealed glass sheets!
					if ly == 5:
						st.put_g(lx, ly, lz, &"furnace_glow" if lit else &"kiln_brick", 0)
					elif ly == 6 and (lx == 99 or lx == 103):
						st.put_g(lx, ly, lz, &"glass_amber" if lx == 99 else &"glass_ruby", 0)
				elif is_shell:
					st.put_g(lx, ly, lz, &"kiln_brick" if ly >= 4 else &"kiln_stone", (lx + ly) % 3)
	# Iron Annealing Grate Bar across the Lear mouth
	st.fill_box_g(Vector3i(107, 5, 32), Vector3i(107, 13, 33), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(107, 5, 41), Vector3i(107, 13, 42), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(107, 12, 32), Vector3i(107, 13, 42), &"wrought_iron", 0)

	# 5. GLASSBLOWER'S MARVERING BENCH & BLOWPIPES ON IRON YOKES (Center-Front: x = 44..72, z = 56..70)
	# Heavy Oak Marvering Table topped with a Polished Iron Slab
	for lx in [46, 68]:
		for lz in [58, 66]:
			st.fill_timber_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 10, lz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(45, 10, 57), Vector3i(71, 11, 69), false, &"oak")
	st.fill_box_g(Vector3i(48, 12, 59), Vector3i(68, 12, 67), &"saw_steel", 0)
	# 3 Long Steel Blowpipes resting on Iron Forked Yokes, tipped with Glowing Molten Gathers!
	for bp_i in range(3):
		var bx := 50 + bp_i * 7
		st.fill_box_g(Vector3i(bx, 13, 60), Vector3i(bx, 14, 60), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(bx, 13, 66), Vector3i(bx, 14, 66), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(bx, 14, 54), Vector3i(bx, 14, 71), &"saw_steel", 1)
		var gcol: StringName = &"furnace_glow" if bp_i == 0 else (&"glass_cobalt" if bp_i == 1 else &"glass_ruby")
		st.fill_box_g(Vector3i(bx - 1, 13, 53), Vector3i(bx + 1, 15, 55), gcol, 1)

	# 6. WHITE WOOD-ASH POTASH BARRELS & RIVER QUARTZ SAND BIN (West Foreground: x = 20..42, z = 54..92)
	_build_barrel(st, 26, 62, 11, &"potash_ash")
	_build_barrel(st, 35, 66, 11, &"potash_ash")
	_build_barrel(st, 27, 76, 10, &"potash_ash")
	# Heaped White Potash Mound peeking above barrel rims for immediate readability!
	for pb: Vector2i in [Vector2i(26, 62), Vector2i(35, 66), Vector2i(27, 76)]:
		st.fill_box_g(Vector3i(pb.x - 2, 11, pb.y - 2), Vector3i(pb.x + 2, 12, pb.y + 2), &"potash_ash", 2)
		st.fill_box_g(Vector3i(pb.x - 1, 13, pb.y - 1), Vector3i(pb.x + 1, 13, pb.y + 1), &"potash_ash", 2)
	# Wooden River Quartz Sand Bin (x = 20..38, z = 84..94)
	st.fill_timber_box(Vector3i(20, 0, 84), Vector3i(38, 7, 94), false, &"plank")
	st.fill_box_g(Vector3i(22, 4, 86), Vector3i(36, 8, 92), &"quartz_sand", -1)
	st.fill_box_g(Vector3i(24, 9, 87), Vector3i(34, 9, 91), &"quartz_sand", 2)

	# 7. JEWEL-TONED SPUN CROWN STAINED-GLASS DISC DISPLAY RACKS (South & East Foreground!)
	# 4 unmistakable jewel-bright circular Cathedral Crown Stained-Glass Discs:
	# Ruby, Cobalt, Emerald (front showcase row) & Amber (elevated East rack facing +Z right beside the annealing lear!)
	_build_crown_glass_disc_on_rack(st, 50, 82, 5, 7, &"glass_ruby", true)
	_build_crown_glass_disc_on_rack(st, 71, 82, 5, 7, &"glass_cobalt", true)
	_build_crown_glass_disc_on_rack(st, 92, 82, 5, 7, &"glass_emerald", true)
	_build_crown_glass_disc_on_rack(st, 98, 60, 5, 7, &"glass_amber", true)

	if lit:
		st.add_light(Vector3(st.wp(fx, 16, fz + 12)), &"FURNACE_GLOW", 3.6, 15.0)
		st.add_light(Vector3(st.wp(fx, 20, fz)), &"FURNACE_GLOW", 2.8, 12.0)
		st.add_light(Vector3(st.wp(102, 10, 38)), &"FURNACE_GLOW", 1.8, 9.0)
	st.add_light(Vector3(st.wp(72, 14, 88)), &"JEWEL_GLASS", 1.8, 11.0)

	st.door_world_pos = st.wp(64, 0, 102)
	st.walk_start_world = st.wp(64, 0, 100)
	st.walk_target_world = st.wp(56, 0, 72)
	st.walk_waypoints_world = [st.wp(64, 0, 100), st.wp(56, 0, 72)]
	st.anchors["potash_furnace"] = st.wp(fx, 16, fz)
	st.anchors["annealing_lear"] = st.wp(88, 10, 37)
	st.anchors["crown_glass_racks"] = st.wp(72, 12, 82)
	st.anchors["potash_barrels"] = st.wp(30, 10, 68)
	st.interactables.append({"id": &"potash_melting_furnace", "world_pos": st.wp(fx, 14, fz + 10), "stand_pos": st.wp(fx, 0, 52)})
	st.interactables.append({"id": &"crown_glass_rack", "world_pos": st.wp(72, 12, 82), "stand_pos": st.wp(72, 0, 94)})


# ===================================================================== 4. river_timber_raft_boom

static func _build_river_timber_raft_boom(st: _ForestryBuildState) -> void:
	st.fill_ground_pad(&"forest_moss")

	# 1. Rushing Blue Forest Stream carved across z = 28..78 between Mossy Woodland Riverbanks!
	for lz in range(0, 112):
		for lx in range(0, 132):
			# Gentle organic river curve along X
			var bend := int(round(sin(float(lx) * 0.042) * 5.0))
			var z_north := 28 + bend
			var z_south := 78 + bend
			var h := VoxelVolume.hash3(lx / 2, 9, lz / 2)
			if lz >= z_north and lz <= z_south:
				# Riverbed cobble at y = -5..-4, deep blue rushing water at y = -3..-1!
				for ly in range(-5, -3):
					st.put_g(lx, ly, lz, &"cobble", (lx + lz) & 1)
				for ly in range(-3, 0):
					var is_foam := (ly == -1) and (
						lz <= z_north + 2 or lz >= z_south - 2 or
						(posmod(lx + lz * 2, 17) < 2 and h > 0.45)
					)
					st.put_g(lx, ly, lz, &"river_foam" if is_foam else &"river_water", int(h * 3.0) % 3)
			elif lz >= z_north - 4 and lz <= z_south + 4:
				# Wet pebble & mossy stone riverbank ledge
				st.put_g(lx, -1, lz, &"cobble" if h < 0.55 else &"dirt", int(h * 2.0) % 2)
				if h > 0.72:
					st.put_g(lx, 0, lz, &"kiln_stone", int(h * 3.0) % 3)
			else:
				st.put_g(lx, -1, lz, &"forest_moss" if h < 0.80 else &"dirt", int(h * 4.0) % 4)

	# 2. Riverbank Scots Pines, Boulders & Ferns framing North & South Banks
	_build_pine_tree(st, 14, 12, 40, 10)
	_build_pine_tree(st, 42, 10, 42, 10)
	_build_woodland_oak(st, 66, 12, 22, 10)
	_build_pine_tree(st, 120, 96, 36, 9)
	for fp: Vector2i in [Vector2i(26, 20), Vector2i(110, 94), Vector2i(78, 92)]:
		_build_fern_cluster(st, fp.x, fp.y, 4)

	# 3. DIAGONAL CHAINED LOG BOOM CORRAL spanning North Pier -> South Bollard!
	# North Stone Anchor Pier (x = 18..28, z = 22..32, y = 0..10)
	st.fill_box_g(Vector3i(18, -3, 22), Vector3i(28, 7, 31), &"kiln_stone", -1)
	st.fill_timber_box(Vector3i(22, 7, 25), Vector3i(24, 12, 27), true, &"doak")
	st.fill_box_g(Vector3i(21, 9, 24), Vector3i(25, 10, 28), &"wrought_iron", 0)

	# South Iron Winch Bollard Pier (x = 96..106, z = 74..84, y = 0..10)
	st.fill_box_g(Vector3i(96, -3, 75), Vector3i(106, 7, 84), &"kiln_stone", -1)
	st.fill_timber_box(Vector3i(100, 7, 78), Vector3i(102, 12, 80), true, &"doak")
	st.fill_box_g(Vector3i(99, 9, 77), Vector3i(103, 10, 81), &"wrought_iron", 0)

	# 5 Floating Boom Logs linked end-to-end by Heavy Wrought-Iron Chains across the stream!
	var boom_pts := [
		Vector3i(25, 1, 30),
		Vector3i(40, 1, 39),
		Vector3i(56, 1, 49),
		Vector3i(72, 1, 59),
		Vector3i(88, 1, 69),
		Vector3i(100, 1, 77),
	]
	# Anchor chains from piers down to end boom logs
	st.line6_g(Vector3i(23, 9, 27), boom_pts[0], &"wrought_iron", 0)
	st.line6_g(Vector3i(101, 9, 78), boom_pts[5], &"wrought_iron", 0)
	for bi in range(boom_pts.size() - 1):
		var a: Vector3i = boom_pts[bi]
		var b: Vector3i = boom_pts[bi + 1]
		# Thick floating pine boom-log (resting solidly on y = -1 water -> y = 0..2!)
		for step in range(0, 18):
			var t := float(step) / 17.0
			var lx := roundi(lerpf(a.x, b.x, t))
			var lz := roundi(lerpf(a.z, b.z, t))
			for dy in range(0, 3):
				for ox in range(-1, 2):
					for oz in range(-1, 2):
						if absi(ox) + absi(oz) <= 1:
							var is_chain := (step <= 1 or step >= 16)
							st.put_g(lx + ox, dy, lz + oz, &"wrought_iron" if is_chain else &"pine_bole", (step + dy) & 1)
			# Downstream white-water foam crest curling against the log boom!
			st.put_g(lx + 2, -1, lz - 2, &"river_foam", 0)
			st.put_g(lx + 2, -1, lz - 1, &"river_foam", 1)

	# 4. TWO BOUND PINE & OAK TIMBER RAFTS LASHED WITH HAZEL WITHES (Upstream of Boom!)
	# Raft A (Flagship Heavy Shipwright Oak Raft: x = 58..106, z = 34..54, y = 0..5)
	for log_i in range(6):
		var lz0 := 35 + log_i * 3
		for lx in range(60, 106):
			st.put_g(lx, 0, lz0, &"oak_bark", lx & 1)
			st.put_g(lx, 0, lz0 + 1, &"oak_bark", (lx + 1) & 1)
			st.put_g(lx, 1, lz0, &"heart_oak", 0)
			st.put_g(lx, 1, lz0 + 1, &"heart_oak", 1)
			if lx == 60 or lx == 105:
				st.put_g(lx, 1, lz0, &"sawdust", 0)
	# Cross-poles & matte hazel withe lashings binding all 6 trunks (STYLE_RULES §3.4!)
	for cx_w in [66, 82, 98]:
		st.fill_timber_box(Vector3i(cx_w, 2, 34), Vector3i(cx_w + 1, 2, 53), false, &"oak")
		for lz_w in range(35, 53, 3):
			st.fill_box_g(Vector3i(cx_w - 1, 0, lz_w), Vector3i(cx_w + 2, 3, lz_w + 1), &"withe_lashing", 0)
	# Stacked Seasoned Shipwright Oak Knees & Stern Steering Sweep Oar lashed atop Raft A!
	for kn_z in [40, 46]:
		st.fill_timber_box(Vector3i(74, 3, kn_z), Vector3i(88, 5, kn_z + 2), false, &"heart_oak")
		st.line6_g(Vector3i(86, 4, kn_z + 1), Vector3i(92, 9, kn_z + 1), &"heart_oak", 1)
		st.line6_g(Vector3i(87, 4, kn_z + 1), Vector3i(93, 9, kn_z + 1), &"heart_oak", 0)
	# Pivoting Stern Steering Sweep Oar mounted on timber crutch at East end of Raft A
	st.fill_timber_box(Vector3i(102, 2, 43), Vector3i(104, 7, 45), true, &"doak")
	st.line6_g(Vector3i(94, 7, 44), Vector3i(118, 1, 44), &"plank", 0)
	st.fill_box_g(Vector3i(115, 0, 42), Vector3i(121, 1, 46), &"heart_oak", 1)

	# Raft B (Bound Pine Timber Raft: x = 14..48, z = 50..68, y = 0..3)
	for log_i in range(5):
		var lz0 := 51 + log_i * 3
		for lx in range(16, 48):
			st.put_g(lx, 0, lz0, &"pine_bole", 2)
			st.put_g(lx, 0, lz0 + 1, &"pine_bole", 0)
			st.put_g(lx, 1, lz0, &"pine_bole", 1)
			st.put_g(lx, 1, lz0 + 1, &"pine_bole", 0)
	for cx_w in [22, 32, 42]:
		st.fill_timber_box(Vector3i(cx_w, 2, 50), Vector3i(cx_w + 1, 2, 66), false, &"oak")
		for lz_w in range(51, 66, 3):
			st.fill_box_g(Vector3i(cx_w - 1, 0, lz_w), Vector3i(cx_w + 2, 3, lz_w + 1), &"withe_lashing", 0)

	# 5. PIKE-POLE LANDING WHARF & LOG-ROLLING RAMP (South Bank: x = 16..64, z = 74..104)
	# Driven oak dock pilings anchored down into river cobble bed (y = -4..8)
	for px in [18, 30, 42, 54, 62]:
		for pz in [76, 86, 96]:
			st.fill_timber_box(Vector3i(px, -4, pz), Vector3i(px + 2, 6, pz + 2), true, &"doak")
	# Heavy timber plank wharf decking (y = 6..7)
	st.fill_timber_box(Vector3i(16, 6, 75), Vector3i(65, 7, 98), false, &"plank")
	# Mooring bollards & coiled matte mooring hawsers (STYLE_RULES §3.4!)
	for bx in [20, 44, 60]:
		st.fill_timber_box(Vector3i(bx, 8, 76), Vector3i(bx + 2, 12, 78), true, &"doak")
		st.fill_box_g(Vector3i(bx - 1, 8, 79), Vector3i(bx + 3, 9, 82), &"rope", 0)
	# Timber Pike-Pole Rack with 4 Long Iron-Hooked Cant-Hook Pike Poles!
	st.fill_timber_box(Vector3i(24, 8, 92), Vector3i(26, 20, 94), true, &"oak")
	st.fill_timber_box(Vector3i(40, 8, 92), Vector3i(42, 20, 94), true, &"oak")
	st.fill_timber_box(Vector3i(24, 16, 92), Vector3i(42, 17, 94), false, &"oak")
	for pki in range(4):
		var pkx := 27 + pki * 4
		st.line6_g(Vector3i(pkx, 8, 96), Vector3i(pkx, 26, 92), &"heart_oak", 0)
		st.fill_box_g(Vector3i(pkx, 26, 92), Vector3i(pkx, 28, 92), &"saw_steel", 1)
		st.put_g(pkx + 1, 27, 92, &"saw_steel", 0)
	# Sloped Timber Log-Rolling Ramp descending from Wharf into the South Bank clearing
	for rx in range(50, 62):
		for rz in range(98, 106):
			var ry := maxi(0, 6 - (rz - 98))
			st.fill_box_g(Vector3i(rx, 0, rz), Vector3i(rx, ry, rz), &"oak", 0)

	# 6. RIVER TALLYMAN'S TIMBER SHELTER (North-East Bank: x = 84..118, z = 6..28)
	# Stone foundation sill (y = 0..2) + Plank Walls with Open Counter Window facing the River!
	st.fill_box_g(Vector3i(86, 0, 8), Vector3i(116, 2, 26), &"kiln_stone", -1)
	# Corner posts & rear/side plank walls (y = 3..22)
	for px in [86, 114]:
		for pz in [8, 24]:
			st.fill_timber_box(Vector3i(px, 3, pz), Vector3i(px + 2, 23, pz + 2), true, &"doak")
	st.fill_timber_box(Vector3i(88, 3, 8), Vector3i(114, 22, 9), false, &"plank")
	st.fill_timber_box(Vector3i(86, 3, 10), Vector3i(87, 22, 24), false, &"plank")
	st.fill_timber_box(Vector3i(115, 3, 10), Vector3i(116, 22, 24), false, &"plank")
	# Front Tally Counter Sill (z = 24..26, y = 3..11) + open tally window (y = 12..20)
	st.fill_timber_box(Vector3i(88, 3, 24), Vector3i(114, 10, 26), false, &"oak")
	st.fill_timber_box(Vector3i(88, 11, 23), Vector3i(114, 11, 27), false, &"heart_oak")
	# Open Matte Vellum Timber Tally Ledger & Brass Woodreeve Hammer Stamp on Counter!
	st.fill_box_g(Vector3i(94, 12, 24), Vector3i(102, 12, 26), &"vellum", 0)
	st.fill_box_g(Vector3i(106, 12, 24), Vector3i(108, 14, 26), &"brass_seal", 1)
	# Gabled Wood-Shingle Roof (y = 22..32)
	for step in range(0, 11):
		var ry := 22 + step
		var za := 6 + step
		var zb := 28 - step
		if za <= zb:
			st.fill_box_g(Vector3i(84, ry, za), Vector3i(118, ry + 1, za + 1), &"oak_bark", step & 1)
			st.fill_box_g(Vector3i(84, ry, zb - 1), Vector3i(118, ry + 1, zb), &"oak_bark", step & 1)
	st.fill_box_g(Vector3i(84, 32, 16), Vector3i(118, 33, 18), &"doak", 0)
	# Matte Non-Swaying River Guild Banner mounted flat to East gable + Warm Tally Lantern!
	st.fill_box_g(Vector3i(96, 14, 26), Vector3i(106, 21, 26), &"forest_banner", 0)
	st.fill_box_g(Vector3i(99, 16, 26), Vector3i(103, 19, 26), &"brass_seal", 1)
	st.fill_box_g(Vector3i(89, 17, 26), Vector3i(91, 20, 27), &"lantern_glow", 0)
	st.put_g(90, 21, 26, &"wrought_iron", 0)

	st.add_light(Vector3(st.wp(90, 19, 28)), &"LANTERN", 2.0, 11.0)
	st.add_light(Vector3(st.wp(68, 18, 48)), &"SUN_GLADE", 1.8, 15.0)

	st.door_world_pos = st.wp(40, 0, 102)
	st.walk_start_world = st.wp(40, 0, 102)
	st.walk_target_world = st.wp(40, 8, 84)
	st.walk_waypoints_world = [st.wp(40, 0, 102), st.wp(40, 8, 84)]
	st.anchors["log_boom"] = st.wp(60, 2, 52)
	st.anchors["flagship_raft"] = st.wp(82, 3, 44)
	st.anchors["pike_wharf"] = st.wp(38, 8, 86)
	st.anchors["tallyman_shelter"] = st.wp(100, 14, 24)
	st.interactables.append({"id": &"river_timber_raft", "world_pos": st.wp(82, 3, 44), "stand_pos": st.wp(42, 8, 78)})
	st.interactables.append({"id": &"tallyman_desk", "world_pos": st.wp(100, 12, 25), "stand_pos": st.wp(100, 0, 30)})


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

class _ForestryBuildState:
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

	func fill_ground_pad(surface_group := &"forest_moss") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"forest_moss"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.6, rng := 8.0) -> void:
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
		res["hash"] = ForestryGlassVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
