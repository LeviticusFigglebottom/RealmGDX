class_name FestivalVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Seasonal Town Festivals & Jousting Tournaments
## natively inside `game/world/festivals/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval festival voxel assemblies (1/16 m voxel scale, 4-way cardinal facing):
##   1. `jousting_tilt_yard`     — Central timber tilt barrier, striped crimson-and-gold royal
##                                 viewing pavilion, heraldic shield posts (live HeraldryGenerator
##                                 coats of arms) & jousting lance racks.
##   2. `harvest_maypole_square` — Ribbon-wound timber festival maypole with overhead flower wreath
##                                 and 6-connected ribbon streamers, garlanded market stalls,
##                                 feast trestle table with cider casks & harvest wreaths.
##   3. `midwinter_bonfire_ring` — Stone-ringed Yule bonfire stack glowing on winter snow,
##                                 evergreen pine boughs & snow-dusted Yule firs, glowing
##                                 paper/iron shepherd's-crook lanterns & mulled-wine cauldron.
##   4. `bardic_stage_wagon`     — Wheeled painted minstrel stage cart with pleated velvet curtained
##                                 backdrop, carved lute stand & scroll lectern, brass footlight
##                                 lanterns & wooden audience benches.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/waypoint transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 175`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"jousting_tilt_yard",
	&"harvest_maypole_square",
	&"midwinter_bonfire_ring",
	&"bardic_stage_wagon",
]

const LOT_SIZES := {
	&"jousting_tilt_yard":     Vector3i(136, 76, 112),
	&"harvest_maypole_square": Vector3i(128, 84, 112),
	&"midwinter_bonfire_ring": Vector3i(128, 72, 112),
	&"bardic_stage_wagon":     Vector3i(120, 72, 104),
}

const DEFAULT_BIOME := {
	&"jousting_tilt_yard":     &"temperate_meadow",
	&"harvest_maypole_square": &"temperate_meadow",
	&"midwinter_bonfire_ring": &"pine_upland",
	&"bardic_stage_wagon":     &"mixed_forest",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"fest_crimson",
	&"fest_gold_cloth",
	&"fest_azure",
	&"fest_emerald",
	&"fest_plum",
	&"fest_sable",
	&"fest_argent",
	&"fest_fringe",
]

## Lean biome shade caps keeping the merged festival palette strictly <= 175 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 3, &"dirt": 2, &"sand": 3, &"soil": 1, &"pebble": 2,
	&"stone": 3, &"dstone": 2, &"ashlar": 4, &"cobble": 4, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2, &"pinebark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"moss": 2, &"leaf": 3, &"oakleaf": 3, &"autumn": 3, &"pine": 3, &"bush": 2, &"flower": 3,
	&"tuft": 1, &"straw": 2, &"hay": 2, &"canvas": 3, &"linen": 2, &"rope": 2, &"rug": 2,
	&"ember": 2, &"lamp": 1,
}

## Festival-specific curated material groups (matte non-swaying royal cloth, heraldic tinctures,
## metals, feast goods, snow, painted stage timbers, and small warm fire/lantern cores).
const _FESTIVAL_EXTRA_GROUPS := [
	# Matte non-swaying festival & heraldic cloths (STRICT STYLE_RULES §3.4: sway=0.0, glow=false, CLOTH)
	[&"fest_crimson",    ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_gold_cloth", ["#d8a82e", "#f4cf62", "#9e7518"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_azure",      ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_emerald",    ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_plum",       ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_sable",      ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"fest_fringe",     ["#cfa22c", "#ebd064", "#987216"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Metals, painted wood & musical instrument woods
	[&"gold",            ["#b68a1e", "#e4b838", "#fae07c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#846020", "#b68832", "#dcaf4e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#6a707a", "#8e96a2", "#464c54"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"paint_crimson",   ["#8f221e", "#b5332c", "#5e1512"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_azure",     ["#224a7e", "#3464a2", "#163054"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_gold",      ["#c49428", "#e2b644", "#8e6816"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cedar",           ["#9c5d32", "#ba7442", "#784422"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"birch_bark",      ["#ddd6c8", "#c4bcb0", "#544c44"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Feast foods, cider, winter snow, pine boughs & bonfire char/ash
	[&"bread",           ["#9a5a22", "#c48038", "#703c14"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"cheese",          ["#d8ab3c", "#f2cf66", "#b08424"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"pumpkin",         ["#cc5a18", "#e67428", "#9a3e0e"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"apple",           ["#b82420", "#dc3c30", "#7c1614"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"roast",           ["#763218", "#9c4824", "#52200e"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"mulled_wine",     ["#6e1424", "#982034", "#480a16"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"snow",            ["#eef3f8", "#dce6f0", "#c4d2e0", "#f8fbff"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"ice_cobble",      ["#727e8a", "#8894a2", "#5c6672"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pine_bough",      ["#1b3d24", "#265232", "#142c1a", "#326640"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"char",            ["#1e1814", "#2c241e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash",             ["#68645e", "#7e7a72"],            0.0, false, VoxelPalette.Surface.SOIL],
	# Small glowing light-bearing cores ONLY (bonfire flames & lantern cores)
	[&"hot",             ["#c83a0c", "#ff7c1e", "#ffe06e"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"paper_lamp",      ["#ffe088", "#ffb84e"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

## Maps HeraldryGenerator tincture names to our matte non-swaying festival cloth groups.
const TINCTURE_TO_CLOTH := {
	"or": &"fest_gold_cloth",
	"argent": &"fest_argent",
	"gules": &"fest_crimson",
	"azure": &"fest_azure",
	"vert": &"fest_emerald",
	"sable": &"fest_sable",
	"purpure": &"fest_plum",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"jousting_tilt_yard"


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


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 180 / 255 entries)
## combining M4BiomeData ground/stone/timber ramps with curated matte non-swaying festival cloths.
static func festival_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("festival_" + String(valid_b))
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
			if dst_entries.size() >= 190:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Enforce STYLE_RULES §3.4 strictly on all inherited cloth groups too!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _FESTIVAL_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups exist even on austere biomes
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#524d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#8e887c", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c8bc9c", "#b8ac8c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"ember"):
		compact.register_group(&"ember", ["#ff7c24", "#ffd262"], 0.0, true, VoxelPalette.Surface.MATTE)
	if not compact.groups.has(&"lamp"):
		compact.register_group(&"lamp", ["#ffe08a"], 0.0, true, VoxelPalette.Surface.GLASS)
	if not compact.groups.has(&"sand"):
		compact.register_group(&"sand", ["#c2a86c", "#b39a60", "#cfb57a"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"autumn"):
		compact.register_group(&"autumn", ["#c46a24", "#dc8832", "#9e481c"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"flower"):
		compact.register_group(&"flower", ["#e04646", "#f0c83c", "#f4eee0"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"oakleaf"):
		compact.register_group(&"oakleaf", ["#365e20", "#46762a", "#588c34"], 0.0, false, VoxelPalette.Surface.LEAF)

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


## Pure deterministic planner for all 4 medieval festival voxel assemblies.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"jousting_tilt_yard"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 1420))), 1420)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(128, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var comp_arms: Array = []
	var raw_arms: Variant = spec.get("competitor_arms", ctx.get("competitor_arms", []))
	if raw_arms is Array:
		for a_v in (raw_arms as Array):
			if a_v is Dictionary:
				comp_arms.append((a_v as Dictionary).duplicate(true))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"competitor_arms": comp_arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned festival assembly into `world` anchored at `origin` (`origin.y` = ground walk surface).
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
	var prof := festival_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear destination lot cleanly above ground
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
		var st := _FestBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _FestBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _FestBuildState) -> void:
	match aid:
		&"jousting_tilt_yard":
			_build_jousting_tilt_yard(st)
		&"harvest_maypole_square":
			_build_harvest_maypole_square(st)
		&"midwinter_bonfire_ring":
			_build_midwinter_bonfire_ring(st)
		&"bardic_stage_wagon":
			_build_bardic_stage_wagon(st)


# ===================================================================== 1. jousting_tilt_yard

static func _build_jousting_tilt_yard(st: _FestBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	st.fill_ground_pad(&"grass")

	# Cobblestone royal pavilion apron (north) & packed sandy-earth jousting list track (south)
	st.paint_cobble_rect(14, 6, 122, 46)
	st.paint_path(8, 48, 128, 98, &"sand")
	# Darker hoof-churned jousting lanes along both sides of central tilt barrier
	st.paint_path(16, 54, 120, 64, &"path")
	st.paint_path(16, 76, 120, 86, &"path")
	# Ashlar stone curbing separating royal apron from list sands
	for lx in range(14, 123):
		var p := st.wp(lx, -1, 47)
		st.put_w(p, Masonry.ashlar(st.pal, p.x, 2, p.z, &"ashlar"))

	# Perimeter split-rail jousting arena fence along South, East & West (with rider entrance openings!)
	_build_tilt_fence_run_x(st, 8, 128, 100, 12)
	_build_tilt_fence_run_z(st, 8, 48, 60, 12)
	_build_tilt_fence_run_z(st, 8, 86, 100, 12)
	_build_tilt_fence_run_z(st, 128, 48, 60, 12)
	_build_tilt_fence_run_z(st, 128, 86, 100, 12)
	# Corner pennon posts at South-West and South-East arena corners
	_build_pennon_pole(st, 8, 100, 30, &"fest_crimson", &"fest_gold_cloth")
	_build_pennon_pole(st, 128, 100, 30, &"fest_azure", &"fest_gold_cloth")

	# ---- CENTRAL TIMBER TILT BARRIER (x = 24..112, z = 69..71, y = 0..17) ----
	_build_central_tilt_barrier(st, 24, 112, 70)

	# ---- STRIPED CRIMSON-AND-GOLD ROYAL VIEWING PAVILION (x = 30..106, z = 10..42) ----
	_build_royal_viewing_pavilion(st, 30, 106, 10, 42)

	# ---- 4 HERALDIC SHIELD POSTS (wired directly to HeraldryGenerator coats of arms!) ----
	var arms_list: Array = st.plan.get("competitor_arms", [])
	var default_specs := [
		{"division": "plain",    "field_primary": "gules",  "field_secondary": "gules",  "charge": "lion",  "charge_tincture": "or"},
		{"division": "per_pale", "field_primary": "azure",  "field_secondary": "gules",  "charge": "crown", "charge_tincture": "or"},
		{"division": "chevron",  "field_primary": "sable",  "field_secondary": "argent", "charge": "tower", "charge_tincture": "gules"},
		{"division": "cross",    "field_primary": "vert",   "field_secondary": "or",     "charge": "eagle", "charge_tincture": "sable"},
	]
	var shield_spots := [
		Vector3i(20, 0, 40),
		Vector3i(116, 0, 40),
		Vector3i(18, 0, 70),
		Vector3i(118, 0, 70),
	]
	for si in 4:
		var a_dict: Dictionary = arms_list[si] if si < arms_list.size() else HeraldryGenerator.generate_arms(seed_v, 9100 + si, "imperial", default_specs[si])
		var sp: Vector3i = shield_spots[si]
		_build_heraldic_shield_post(st, sp.x, sp.z, a_dict)

	# ---- 2 JOUSTING LANCE RACKS flanking the Royal Pavilion ----
	_build_lance_rack(st, 10, 18, &"fest_crimson", &"fest_gold_cloth")
	_build_lance_rack(st, 112, 18, &"fest_azure", &"fest_argent")

	# Warm heraldic lantern posts flanking the Royal Pavilion steps
	_build_wrought_lantern_post(st, 57, 45, 24)
	_build_wrought_lantern_post(st, 79, 45, 24)

	st.anchors[&"tilt_barrier"] = st.wp(68, 12, 70)
	st.anchors[&"royal_pavilion"] = st.wp(68, 22, 26)
	st.anchors[&"west_lance_rack"] = st.wp(16, 10, 24)
	st.anchors[&"east_lance_rack"] = st.wp(118, 10, 24)
	st.door_world_pos = st.wp(68, 0, 106)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(14, 0, 105)
	st.walk_target_world = st.wp(122, 0, 105)
	st.walk_waypoints_world = [st.wp(14, 0, 105), st.wp(68, 0, 105), st.wp(122, 0, 105)]
	st.interactables.append({"id": &"royal_joust_marshal", "command_op": &"festival_enter_tourney", "world_pos": st.wp(68, 10, 44), "stand_pos": st.wp(68, 0, 50)})


static func _build_tilt_fence_run_x(st: _FestBuildState, x0: int, x1: int, z: int, spacing: int) -> void:
	for x in range(x0, x1 + 1, spacing):
		st.fill_timber_box(Vector3i(x, 0, z), Vector3i(x + 1, 12, z + 1), true, &"oak")
		st.put_g(x, 13, z, &"gold", 1)
		st.put_g(x + 1, 13, z + 1, &"gold", 1)
	# Ensure end post
	st.fill_timber_box(Vector3i(x1 - 1, 0, z), Vector3i(x1, 12, z + 1), true, &"oak")
	# Dual horizontal whitewashed rails (y = 5..6 & y = 10..11)
	st.fill_box_g(Vector3i(x0, 5, z), Vector3i(x1, 6, z + 1), &"whitewash", 0)
	st.fill_box_g(Vector3i(x0, 10, z), Vector3i(x1, 11, z + 1), &"whitewash", 0)


static func _build_tilt_fence_run_z(st: _FestBuildState, x: int, z0: int, z1: int, spacing: int) -> void:
	for z in range(z0, z1 + 1, spacing):
		st.fill_timber_box(Vector3i(x, 0, z), Vector3i(x + 1, 12, z + 1), true, &"oak")
	st.fill_timber_box(Vector3i(x, 0, z1 - 1), Vector3i(x + 1, 12, z1), true, &"oak")
	st.fill_box_g(Vector3i(x, 5, z0), Vector3i(x + 1, 6, z1), &"whitewash", 0)
	st.fill_box_g(Vector3i(x, 10, z0), Vector3i(x + 1, 11, z1), &"whitewash", 0)


static func _build_central_tilt_barrier(st: _FestBuildState, x0: int, x1: int, zc: int) -> void:
	# Grounded heavy oak support posts every 11 voxels + stone foot sockets
	for x in range(x0, x1 + 1, 11):
		st.fill_box_g(Vector3i(x - 1, 0, zc - 2), Vector3i(x + 2, 1, zc + 2), &"dstone", 0)
		st.fill_timber_box(Vector3i(x, 0, zc - 1), Vector3i(x + 1, 16, zc + 1), true, &"doak")
		# Side timber kick-braces (6-connected down to ground & post!)
		st.line6_g(Vector3i(x, 0, zc - 3), Vector3i(x, 7, zc - 1), &"oak", 0)
		st.line6_g(Vector3i(x, 0, zc + 3), Vector3i(x, 7, zc + 1), &"oak", 0)
	# End terminal posts with gilded ball finials
	for ex: int in [x0, x1 - 1]:
		st.fill_timber_box(Vector3i(ex, 0, zc - 1), Vector3i(ex + 1, 20, zc + 1), true, &"doak")
		st.fill_box_g(Vector3i(ex, 21, zc - 1), Vector3i(ex + 1, 22, zc + 1), &"gold", 1)
		st.put_g(ex, 23, zc, &"gold", 2)
		st.put_g(ex + 1, 23, zc, &"gold", 2)

	# Continuous oak backing plank core (y = 3..15, z = zc) + chamfered coping cap (y = 16..17)
	st.fill_timber_box(Vector3i(x0, 3, zc), Vector3i(x1, 15, zc), false, &"plank")
	st.fill_timber_box(Vector3i(x0, 16, zc - 1), Vector3i(x1, 16, zc + 1), false, &"oak")
	st.fill_timber_box(Vector3i(x0 + 1, 17, zc), Vector3i(x1 - 1, 17, zc), false, &"doak")

	# Vibrant striped crimson-and-gold matte non-swaying cloth caparison draped over BOTH sides!
	for x in range(x0 + 2, x1 - 1):
		var stripe_idx := ((x - x0) / 5) % 2
		var cg: StringName = &"fest_crimson" if stripe_idx == 0 else &"fest_gold_cloth"
		for y in range(4, 16):
			var shade := 1 if (y == 15) else (2 if (y == 4) else 0)
			var use_g: StringName = &"fest_fringe" if (y == 4 and (x % 2 == 0)) else cg
			st.put_g(x, y, zc - 1, use_g, shade)
			st.put_g(x, y, zc + 1, use_g, shade)


static func _build_royal_viewing_pavilion(st: _FestBuildState, x0: int, x1: int, z0: int, z1: int) -> void:
	var xc := (x0 + x1) / 2
	# 1. Ashlar masonry plinth (y = 0..4) + heavy timber dais deck (y = 5..7)
	for y in range(0, 5):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	st.fill_timber_box(Vector3i(x0 - 1, 5, z0 - 1), Vector3i(x1 + 1, 7, z1 + 1), false, &"oak")
	st.fill_timber_box(Vector3i(x0, 7, z0), Vector3i(x1, 7, z1), false, &"plank")

	# 2. Centered grand timber stairs descending South (x = xc-7..xc+7, z = z1+1..z1+7)
	for step in range(7):
		var sy := 6 - step
		var sz := z1 + 1 + step
		st.fill_timber_box(Vector3i(xc - 7, 0, sz), Vector3i(xc + 7, sy, sz), false, &"plank")
		# Crimson velvet carpet runner down center of stairs & dais (matte non-swaying CLOTH!)
		st.fill_box_g(Vector3i(xc - 3, sy, sz), Vector3i(xc + 3, sy, sz), &"fest_crimson", 0)
		st.put_g(xc - 4, sy, sz, &"fest_gold_cloth", 1)
		st.put_g(xc + 4, sy, sz, &"fest_gold_cloth", 1)
	# Royal carpet runner across dais deck up to throne
	for z in range(z0 + 4, z1 + 2):
		st.fill_box_g(Vector3i(xc - 4, 7, z), Vector3i(xc + 4, 7, z), &"fest_crimson", 0)
		st.put_g(xc - 5, 7, z, &"fest_gold_cloth", 1)
		st.put_g(xc + 5, 7, z, &"fest_gold_cloth", 1)
	# Flanking oak stair cheek walls & gilded newel posts
	for sx: int in [xc - 8, xc + 7]:
		for step in range(7):
			var sy := 11 - step
			var sz := z1 + 1 + step
			st.fill_timber_box(Vector3i(sx, 0, sz), Vector3i(sx + 1, sy, sz), true, &"doak")
		st.fill_timber_box(Vector3i(sx, 0, z1 + 7), Vector3i(sx + 1, 11, z1 + 8), true, &"doak")
		st.fill_box_g(Vector3i(sx, 12, z1 + 7), Vector3i(sx + 1, 13, z1 + 8), &"gold", 1)

	# 3. Front gallery balustrade + scalloped crimson/gold pavilion bunting (left & right of stairs)
	for seg: Array in [[x0 + 1, xc - 9], [xc + 9, x1 - 1]]:
		var sx0: int = seg[0]
		var sx1: int = seg[1]
		st.fill_timber_box(Vector3i(sx0, 8, z1 - 1), Vector3i(sx1, 15, z1), false, &"oak")
		st.fill_timber_box(Vector3i(sx0, 16, z1 - 1), Vector3i(sx1, 16, z1 + 1), false, &"doak")
		for x in range(sx0 + 1, sx1):
			var cg: StringName = &"fest_crimson" if (((x - x0) / 5) % 2 == 0) else &"fest_gold_cloth"
			for y in range(8, 16):
				var vg: StringName = &"fest_fringe" if (y == 8 and (x % 2 == 0)) else cg
				st.put_g(x, y, z1 + 1, vg, 0 if y < 15 else 1)

	# 4. Rear paneled royal timber wall & crimson/gold tapestry backdrop (z = z0..z0+2, y = 8..40)
	st.fill_timber_box(Vector3i(x0, 8, z0), Vector3i(x1, 41, z0 + 1), true, &"doak")
	for x in range(x0 + 4, x1 - 3):
		for y in range(10, 39):
			var stripe: StringName = &"fest_crimson" if (((x - x0) / 6) % 2 == 0) else &"fest_gold_cloth"
			if x >= xc - 10 and x <= xc + 10 and y >= 14 and y <= 35:
				stripe = &"fest_crimson"
				# Woven golden royal crown motif centered on backdrop tapestry!
				var gx := ((x - (xc - 8)) * 24) / 17
				var gy := ((33 - y) * 24) / 17
				if x >= xc - 8 and x <= xc + 8 and y >= 17 and y <= 33:
					var sample := HeraldryGenerator.sample_charge_glyph("crown", gx, gy)
					if sample > 0:
						stripe = &"fest_gold_cloth"
			st.put_g(x, y, z0 + 2, stripe, 0 if (y > 11 and y < 38) else 2)

	# 5. Royal Viewing Throne (center) + two flanking Noble Viewing Benches!
	# High-backed carved dark-oak throne with crimson cushion & gilded crown finials
	st.fill_timber_box(Vector3i(xc - 5, 8, z0 + 4), Vector3i(xc + 5, 13, z0 + 12), false, &"doak")
	st.fill_box_g(Vector3i(xc - 4, 14, z0 + 5), Vector3i(xc + 4, 15, z0 + 11), &"fest_crimson", 0)
	st.fill_timber_box(Vector3i(xc - 5, 14, z0 + 4), Vector3i(xc + 5, 29, z0 + 5), true, &"doak")
	st.fill_box_g(Vector3i(xc - 3, 16, z0 + 6), Vector3i(xc + 3, 27, z0 + 6), &"fest_crimson", 1)
	st.fill_box_g(Vector3i(xc - 4, 30, z0 + 4), Vector3i(xc + 4, 31, z0 + 5), &"gold", 1)
	st.fill_timber_box(Vector3i(xc - 5, 14, z0 + 5), Vector3i(xc - 4, 18, z0 + 12), false, &"oak")
	st.fill_timber_box(Vector3i(xc + 4, 14, z0 + 5), Vector3i(xc + 5, 18, z0 + 12), false, &"oak")
	# Flanking Lord & Lady viewing benches
	for bx0: int in [x0 + 8, xc + 11]:
		var bx1 := bx0 + 16
		st.fill_timber_box(Vector3i(bx0, 8, z0 + 10), Vector3i(bx0 + 2, 12, z0 + 16), true, &"oak")
		st.fill_timber_box(Vector3i(bx1 - 2, 8, z0 + 10), Vector3i(bx1, 12, z0 + 16), true, &"oak")
		st.fill_timber_box(Vector3i(bx0, 12, z0 + 10), Vector3i(bx1, 13, z0 + 16), false, &"plank")
		st.fill_box_g(Vector3i(bx0 + 1, 14, z0 + 11), Vector3i(bx1 - 1, 14, z0 + 15), &"fest_azure", 0)

	# 6. 6 Grand Pavilion Timber Columns supporting the roof plate (y = 8..42)
	var col_xs := [x0 + 1, x0 + 18, xc - 9, xc + 8, x1 - 19, x1 - 2]
	for cx: int in col_xs:
		st.fill_timber_box(Vector3i(cx, 8, z1 - 2), Vector3i(cx + 2, 42, z1), true, &"oak")
		st.fill_box_g(Vector3i(cx, 18, z1 - 2), Vector3i(cx + 2, 19, z1), &"gold", 0)
		st.fill_box_g(Vector3i(cx, 38, z1 - 2), Vector3i(cx + 2, 39, z1), &"gold", 1)
		st.fill_timber_box(Vector3i(cx, 8, z0 + 1), Vector3i(cx + 2, 42, z0 + 3), true, &"oak")
	# Heavy timber roof eaves perimeter beam (y = 41..43)
	st.fill_timber_box(Vector3i(x0 - 2, 41, z0 - 2), Vector3i(x1 + 2, 43, z1 + 2), false, &"doak")
	st.fill_box_g(Vector3i(x0 - 1, 41, z0 + 2), Vector3i(x1 + 1, 42, z1 - 2), &"oak", 0)

	# 7. STRIPED CRIMSON-AND-GOLD PEAKED ROYAL PAVILION CANOPY ROOF (y = 43..63)
	# Matte non-swaying cloth (Surface.CLOTH, sway=0.0, glow=false)!
	var rx0 := x0 - 3
	var rx1 := x1 + 3
	var rz0 := z0 - 3
	var rz1 := z1 + 3
	for step in range(21):
		var ry := 43 + step
		var ix0 := rx0 + step
		var ix1 := rx1 - step
		var iz0 := mini(rz0 + step, (rz0 + rz1) / 2 - 1)
		var iz1 := maxi(rz1 - step, (rz0 + rz1) / 2 + 1)
		if ix0 > ix1:
			break
		for z in range(iz0, iz1 + 1):
			for x in range(ix0, ix1 + 1):
				var on_shell := (x <= ix0 + 1 or x >= ix1 - 1 or z <= iz0 + 1 or z >= iz1 - 1 or step == 0 or step == 20)
				if not on_shell:
					continue
				# Alternating bold crimson & royal-gold striped canopy panels!
				var stripe_band := (posmod(x - rx0, 12) < 6)
				if x == ix0 or x == ix1:
					stripe_band = (posmod(z - rz0, 10) < 5)
				var cg: StringName = &"fest_crimson" if stripe_band else &"fest_gold_cloth"
				var shade := 1 if (step % 4 == 0) else 0
				if step == 20:
					cg = &"fest_fringe"
					shade = 1
				st.put_g(x, ry, z, cg, shade)

	# 8. Scalloped royal valance fringe hanging along all 4 pavilion eaves (y = 38..42, 6-connected!)
	for x in range(rx0, rx1 + 1):
		var drop := 3 if (posmod(x, 6) < 3) else 5
		var cg: StringName = &"fest_crimson" if (posmod(x - rx0, 12) < 6) else &"fest_gold_cloth"
		for dy in range(1, drop + 1):
			var vg: StringName = &"fest_fringe" if dy == drop else cg
			st.put_g(x, 43 - dy, rz1, vg, 0 if dy < drop else 1)
			st.put_g(x, 43 - dy, rz0, vg, 0 if dy < drop else 1)
	for z in range(rz0, rz1 + 1):
		var drop := 3 if (posmod(z, 6) < 3) else 5
		var cg: StringName = &"fest_crimson" if (posmod(z - rz0, 10) < 5) else &"fest_gold_cloth"
		for dy in range(1, drop + 1):
			var vg: StringName = &"fest_fringe" if dy == drop else cg
			st.put_g(rx0, 43 - dy, z, vg, 0 if dy < drop else 1)
			st.put_g(rx1, 43 - dy, z, vg, 0 if dy < drop else 1)

	# 9. Twin gilded ridge finials & static stiff royal pennons atop pavilion peak (y = 63..74)
	var ridge_z := (rz0 + rz1) / 2
	for fx: int in [xc - 18, xc + 18]:
		st.fill_box_g(Vector3i(fx, 63, ridge_z), Vector3i(fx + 1, 72, ridge_z + 1), &"gold", 1)
		st.put_g(fx, 73, ridge_z, &"gold", 2)
		st.put_g(fx + 1, 73, ridge_z, &"gold", 2)
		# Stiff sculpted crimson-and-gold pennant streaming +X from mast (6-connected, non-swaying CLOTH!)
		for dx in range(1, 10):
			var h_span := 4 if dx < 5 else (3 if dx < 8 else 1)
			var py0 := 71 - h_span
			for py in range(py0, 72):
				var pg: StringName = &"fest_crimson" if ((py + dx) % 2 == 0 or dx < 5) else &"fest_gold_cloth"
				st.put_g(fx + 1 + dx, py, ridge_z, pg, 0)


static func _build_heraldic_shield_post(st: _FestBuildState, cx: int, cz: int, arms: Dictionary) -> void:
	# Grounded ashlar plinth + carved oak post + gilded spear finial
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 3, cz + 2), &"ashlar", 1)
	st.fill_timber_box(Vector3i(cx - 1, 4, cz - 1), Vector3i(cx + 1, 32, cz + 1), true, &"doak")
	st.fill_box_g(Vector3i(cx - 1, 33, cz - 1), Vector3i(cx + 1, 35, cz + 1), &"gold", 1)
	st.put_g(cx, 36, cz, &"gold", 2)

	# Iron mounting bracket projecting +Z onto the shield backplate
	st.fill_box_g(Vector3i(cx - 1, 20, cz + 2), Vector3i(cx + 1, 22, cz + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, 14, cz + 2), Vector3i(cx + 1, 16, cz + 3), &"iron", 0)

	# 11x13 3D Heater Shield facing +Z painted with exact HeraldryGenerator division, tinctures & charge!
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"fest_crimson")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, &"fest_gold_cloth")
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"fest_gold_cloth")
	var rim_g: StringName = &"gold" if String(arms.get("rim_metal", "or")) == "or" else &"steel"

	var z_back := cz + 3
	var z_face := cz + 4
	for dy in range(13):
		var wy := 25 - dy  # top y = 25 down to tip y = 13
		var hw := 5
		if dy >= 7:
			hw = maxi(0, 5 - (dy - 6))
		for dx in range(-hw, hw + 1):
			var wx := cx + dx
			var is_rim := (dy == 0 or absi(dx) == hw or dy == 12)
			# Solid oak shield backing (6-connected across whole shield!)
			st.put_g(wx, wy, z_back, &"oak", 0)
			if is_rim:
				st.put_g(wx, wy, z_face, rim_g, 1)
			else:
				var nx := (dx * 1000) / 5
				var ny := (dy * 1000) / 12
				var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
				var fg: StringName = g1 if slot == 0 else g2
				st.put_g(wx, wy, z_face, fg, 0)
				# Centered charge appliqué (1 voxel proud on shield center!)
				if dy >= 2 and dy <= 8 and absi(dx) <= 3:
					var gx := ((dx + 3) * 24) / 7
					var gy := ((dy - 2) * 24) / 7
					if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
						st.put_g(wx, wy, z_face + 1, gc, 1)


static func _build_lance_rack(st: _FestBuildState, x0: int, z0: int, stripe_a: StringName, stripe_b: StringName) -> void:
	# Twin A-frame oak trestles grounded at y = 0..16, x = x0..x0+12, z = z0..z0+14
	for dz: int in [0, 12]:
		var z := z0 + dz
		st.fill_timber_box(Vector3i(x0, 0, z), Vector3i(x0 + 1, 2, z + 1), true, &"doak")
		st.fill_timber_box(Vector3i(x0 + 10, 0, z), Vector3i(x0 + 11, 2, z + 1), true, &"doak")
		st.line6_g(Vector3i(x0 + 1, 2, z), Vector3i(x0 + 5, 16, z), &"oak", 0)
		st.line6_g(Vector3i(x0 + 1, 2, z + 1), Vector3i(x0 + 5, 16, z + 1), &"oak", 0)
		st.line6_g(Vector3i(x0 + 10, 2, z), Vector3i(x0 + 6, 16, z), &"oak", 0)
		st.line6_g(Vector3i(x0 + 10, 2, z + 1), Vector3i(x0 + 6, 16, z + 1), &"oak", 0)
		st.fill_timber_box(Vector3i(x0 + 2, 7, z), Vector3i(x0 + 9, 8, z + 1), false, &"doak")
		st.fill_timber_box(Vector3i(x0 + 4, 15, z), Vector3i(x0 + 7, 16, z + 1), false, &"doak")
	# Longitudinal brace beam tying the two A-frames together
	st.fill_timber_box(Vector3i(x0 + 5, 7, z0), Vector3i(x0 + 6, 8, z0 + 13), false, &"doak")

	# 3 Horizontal striped medieval jousting lances resting cleanly across the A-frame cradles!
	var lance_slots := [
		Vector3i(x0 + 3, 9, z0 - 4),
		Vector3i(x0 + 8, 9, z0 - 4),
		Vector3i(x0 + 5, 17, z0 - 4),
	]
	for ls: Vector3i in lance_slots:
		for dz in range(22):
			var lz := ls.z + dz
			var vid_g: StringName = stripe_a if ((dz / 2) % 2 == 0) else stripe_b
			if dz >= 19:
				# Blunted steel tourney coronel lance tip!
				vid_g = &"steel"
			elif dz == 4 or dz == 5:
				# Flared steel vamplate handguard
				st.fill_box_g(Vector3i(ls.x - 1, ls.y - 1, lz), Vector3i(ls.x + 1, ls.y + 1, lz), &"steel", 1)
				continue
			st.put_g(ls.x, ls.y, lz, vid_g, 0)
			if dz < 14:
				st.put_g(ls.x + 1, ls.y, lz, vid_g, 2)


static func _build_pennon_pole(st: _FestBuildState, cx: int, cz: int, height: int, col_a: StringName, col_b: StringName) -> void:
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, 2, cz + 1), &"dstone", 0)
	st.fill_timber_box(Vector3i(cx, 3, cz), Vector3i(cx + 1, height, cz + 1), true, &"oak")
	st.put_g(cx, height + 1, cz, &"gold", 1)
	st.put_g(cx + 1, height + 1, cz, &"gold", 2)
	for dx in range(1, 9):
		var h := 4 if dx < 4 else (2 if dx < 7 else 1)
		for py in range(height - h, height):
			st.put_g(cx + 1 + dx, py, cz, col_a if ((dx + py) % 2 == 0) else col_b, 0)


# ===================================================================== 2. harvest_maypole_square

static func _build_harvest_maypole_square(st: _FestBuildState) -> void:
	st.fill_ground_pad(&"grass")
	# Town square cobblestone plaza (x = 8..120, z = 8..104) with warm ashlar curb
	st.paint_cobble_rect(8, 8, 120, 104)
	for lx in range(8, 121):
		st.put_w(st.wp(lx, -1, 8), Masonry.ashlar(st.pal, lx, 2, 8, &"ashlar"))
		st.put_w(st.wp(lx, -1, 104), Masonry.ashlar(st.pal, lx, 2, 104, &"ashlar"))
	for lz in range(8, 105):
		st.put_w(st.wp(8, -1, lz), Masonry.ashlar(st.pal, 8, 2, lz, &"ashlar"))
		st.put_w(st.wp(120, -1, lz), Masonry.ashlar(st.pal, 120, 2, lz, &"ashlar"))

	# Circular mosaic ashlar dance floor centered at (64, 52)
	var cx := 64
	var cz := 52
	for dz in range(-26, 27):
		for dx in range(-26, 27):
			var d2 := dx * dx + dz * dz
			if d2 >= 21 * 21 and d2 <= 26 * 26:
				st.put_g(cx + dx, -1, cz + dz, &"ashlar", 3 if (d2 < 23 * 23) else 0)
			elif d2 <= 10 * 10:
				st.put_g(cx + dx, -1, cz + dz, &"ashlar", 1)

	# ---- RIBBON-WOUND TIMBER FESTIVAL MAYPOLE (cx = 64, cz = 52, y = 0..78) ----
	# 1. Stepped octagonal ashlar stone plinth (y = 0..6) + autumn harvest wreath collar!
	for y in range(0, 7):
		var r := 8 if y < 3 else (6 if y < 5 else 4)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var p := st.wp(cx + dx, y, cz + dz)
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Base harvest garland ring sitting squarely on plinth ledge (y = 3..4, r = 6..7)
	for dz in range(-8, 9):
		for dx in range(-8, 9):
			var d2 := dx * dx + dz * dz
			if d2 >= 42 and d2 <= 60:
				var g: StringName = &"flower" if ((dx + dz) % 3 == 0) else (&"autumn" if ((dx * 3 + dz) % 2 == 0) else &"oakleaf")
				st.put_g(cx + dx, 3, cz + dz, g, -1)
				if (dx + dz) % 2 == 0:
					st.put_g(cx + dx, 4, cz + dz, &"autumn" if (dx % 2 == 0) else &"oakleaf", -1)

	# 2. Tall timber maypole shaft (y = 6..75) spirally wrapped in 4 vibrant matte ribbons!
	var rib_groups: Array[StringName] = [&"fest_crimson", &"fest_gold_cloth", &"fest_azure", &"fest_emerald"]
	for y in range(6, 76):
		var rad := 2 if y < 34 else 1
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if rad == 2 and absi(dx) == 2 and absi(dz) == 2:
					continue
				var is_outer := (absi(dx) == rad or absi(dz) == rad)
				if is_outer and y >= 10 and y <= 70:
					var ang_slot := 0
					if dx >= 0 and dz >= 0:
						ang_slot = 0
					elif dx < 0 and dz >= 0:
						ang_slot = 1
					elif dx < 0 and dz < 0:
						ang_slot = 2
					else:
						ang_slot = 3
					var rib_i := posmod((y / 3) + ang_slot, 4)
					st.put_g(cx + dx, y, cz + dz, rib_groups[rib_i], 0 if (y % 3 != 0) else 1)
				else:
					st.put_g(cx + dx, y, cz + dz, &"birch_bark" if y >= 34 else &"oak", 0)
	# Gilded sunburst finial crowning the top of the maypole (y = 75..81)
	st.fill_box_g(Vector3i(cx - 1, 75, cz - 1), Vector3i(cx + 1, 77, cz + 1), &"gold", 1)
	st.fill_box_g(Vector3i(cx - 2, 76, cz), Vector3i(cx + 2, 76, cz), &"gold", 2)
	st.fill_box_g(Vector3i(cx, 76, cz - 2), Vector3i(cx, 76, cz + 2), &"gold", 2)
	st.fill_box_g(Vector3i(cx, 78, cz), Vector3i(cx, 81, cz), &"gold", 2)

	# 3. Overhead Flower & Evergreen Crown Wreath (y = 63..66, r = 10..12) held by 4 oak spokes!
	st.fill_timber_box(Vector3i(cx - 11, 64, cz), Vector3i(cx + 11, 65, cz), false, &"oak")
	st.fill_timber_box(Vector3i(cx, 64, cz - 11), Vector3i(cx, 65, cz + 11), false, &"oak")
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			var d2 := dx * dx + dz * dz
			if d2 >= 96 and d2 <= 148:
				for dy in range(0, 3):
					var wg: StringName = &"oakleaf"
					if (dx + dz + dy) % 4 == 0:
						wg = &"flower"
					elif (dx - dz + dy) % 3 == 0:
						wg = &"autumn"
					st.put_g(cx + dx, 63 + dy, cz + dz, wg, -1)

	# 4. 8 Graceful 6-Connected Matte Ribbon Streamers sweeping down to 8 oak dance-ring posts!
	var post_dirs := [
		Vector2i(22, 0), Vector2i(16, 16), Vector2i(0, 22), Vector2i(-16, 16),
		Vector2i(-22, 0), Vector2i(-16, -16), Vector2i(0, -22), Vector2i(16, -16),
	]
	for pi in post_dirs.size():
		var pd: Vector2i = post_dirs[pi]
		var px := cx + pd.x
		var pz := cz + pd.y
		# Grounded carved oak perimeter dance post (y = 0..22)
		st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, 1, pz + 1), &"dstone", 0)
		st.fill_timber_box(Vector3i(px, 2, pz), Vector3i(px + 1, 21, pz + 1), true, &"oak")
		st.put_g(px, 22, pz, &"gold", 1)
		st.put_g(px + 1, 22, pz + 1, &"gold", 1)
		# Attach point on overhead wreath rim (radius 11 along direction pd)
		var rx := cx + (pd.x * 11) / 22
		var rz := cz + (pd.y * 11) / 22
		var midx := cx + (pd.x * 17) / 22
		var midz := cz + (pd.y * 17) / 22
		var rg: StringName = rib_groups[pi % 4]
		# Two-segment catenary curve (6-connected!) from crown wreath to post cap
		st.line6_g(Vector3i(rx, 63, rz), Vector3i(midx, 40, midz), rg, 0)
		st.line6_g(Vector3i(midx, 40, midz), Vector3i(px, 21, pz), rg, 1)

	# ---- 2 GARLANDED MARKET STALLS (NW & NE) ----
	_build_garlanded_market_stall(st, 12, 12, &"fest_crimson", &"linen", true)
	_build_garlanded_market_stall(st, 86, 12, &"fest_azure", &"fest_gold_cloth", false)

	# ---- FEAST TRESTLE TABLE WITH CIDER CASKS & HARVEST WREATHS (South Plaza) ----
	_build_feast_trestle_table(st, 38, 84, 54, 12)
	# Stacked iron-hooped cider casks on wooden rack (West of feast table)
	_build_cider_cask_rack(st, 14, 80)
	# Twin harvest-wreath lantern posts flanking East & West edges of the square
	_build_harvest_wreath_post(st, 108, 86)
	_build_harvest_wreath_post(st, 108, 52)
	_build_harvest_wreath_post(st, 20, 52)

	st.anchors[&"maypole"] = st.wp(cx, 32, cz)
	st.anchors[&"feast_table"] = st.wp(65, 14, 90)
	st.anchors[&"nw_stall"] = st.wp(27, 14, 22)
	st.anchors[&"ne_stall"] = st.wp(101, 14, 22)
	st.anchors[&"cider_casks"] = st.wp(22, 10, 88)
	st.door_world_pos = st.wp(64, 0, 108)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(14, 0, 106)
	st.walk_target_world = st.wp(114, 0, 106)
	st.walk_waypoints_world = [st.wp(14, 0, 106), st.wp(64, 0, 106), st.wp(114, 0, 106)]
	st.interactables.append({"id": &"harvest_feast_table", "command_op": &"festival_dice_wager", "world_pos": st.wp(65, 13, 90), "stand_pos": st.wp(65, 0, 78)})


static func _build_garlanded_market_stall(st: _FestBuildState, x0: int, z0: int, col_a: StringName, col_b: StringName, bakery_goods: bool) -> void:
	var w := 30
	var d := 18
	# 4 grounded corner oak posts (front shorter than back so canopy slopes rain-wise!)
	for dx: int in [0, w - 2]:
		st.fill_timber_box(Vector3i(x0 + dx, 0, z0), Vector3i(x0 + dx + 1, 30, z0 + 1), true, &"oak")
		st.fill_timber_box(Vector3i(x0 + dx, 0, z0 + d - 2), Vector3i(x0 + dx + 1, 24, z0 + d - 1), true, &"oak")
	# Rear timber wainscoting & front merchant counter
	st.fill_timber_box(Vector3i(x0, 0, z0), Vector3i(x0 + w - 1, 16, z0 + 1), false, &"plank")
	st.fill_timber_box(Vector3i(x0, 0, z0 + d - 7), Vector3i(x0 + w - 1, 10, z0 + d - 2), false, &"oak")
	st.fill_timber_box(Vector3i(x0 - 1, 11, z0 + d - 8), Vector3i(x0 + w, 12, z0 + d - 1), false, &"plank")
	# Side bracing rails
	st.fill_timber_box(Vector3i(x0, 24, z0), Vector3i(x0 + 1, 25, z0 + d - 1), false, &"doak")
	st.fill_timber_box(Vector3i(x0 + w - 2, 24, z0), Vector3i(x0 + w - 1, 25, z0 + d - 1), false, &"doak")
	st.fill_timber_box(Vector3i(x0, 24, z0 + d - 2), Vector3i(x0 + w - 1, 25, z0 + d - 1), false, &"doak")
	st.fill_timber_box(Vector3i(x0, 30, z0), Vector3i(x0 + w - 1, 31, z0 + 1), false, &"doak")

	# Sloped striped matte festival cloth awning (Surface.CLOTH, sway=0.0, glow=false!)
	for dz in range(-1, d + 2):
		var ry := 31 - ((dz + 1) * 7) / (d + 2)
		for dx in range(-1, w + 1):
			var cg: StringName = col_a if (((dx + 1) / 4) % 2 == 0) else col_b
			st.put_g(x0 + dx, ry, z0 + dz, cg, 0)
			st.put_g(x0 + dx, ry - 1, z0 + dz, cg, 2)
	# Scalloped awning front fringe + leafy autumn harvest garland across front fascia!
	for dx in range(-1, w + 1):
		var drop := 2 if (dx % 4 < 2) else 3
		var cg: StringName = col_a if (((dx + 1) / 4) % 2 == 0) else col_b
		for dy in range(1, drop + 1):
			st.put_g(x0 + dx, 24 - dy, z0 + d + 1, &"fest_fringe" if dy == drop else cg, 0)
		# Autumn greenery garland tucked directly under the front eave beam
		var gg: StringName = &"flower" if (dx % 5 == 0) else (&"autumn" if (dx % 2 == 0) else &"oakleaf")
		st.put_g(x0 + dx, 24, z0 + d, gg, -1)

	# Abundant festival stall goods arranged on the plank counter (y = 13..16)
	if bakery_goods:
		# Bread loaves, stacked golden cheese wheels, crimson apples & harvest pumpkins!
		st.fill_box_g(Vector3i(x0 + 3, 13, z0 + d - 6), Vector3i(x0 + 8, 15, z0 + d - 3), &"bread", -1)
		st.fill_box_g(Vector3i(x0 + 11, 13, z0 + d - 6), Vector3i(x0 + 15, 15, z0 + d - 3), &"cheese", -1)
		st.fill_box_g(Vector3i(x0 + 12, 16, z0 + d - 5), Vector3i(x0 + 14, 17, z0 + d - 4), &"cheese", 1)
		st.fill_box_g(Vector3i(x0 + 18, 13, z0 + d - 6), Vector3i(x0 + 22, 15, z0 + d - 3), &"apple", -1)
		st.fill_box_g(Vector3i(x0 + 24, 13, z0 + d - 6), Vector3i(x0 + 27, 16, z0 + d - 3), &"pumpkin", -1)
		st.put_g(x0 + 25, 17, z0 + d - 5, &"oakleaf", 0)
	else:
		# Dyed festival cloth bolts, spice pots & gilded harvest trinkets!
		st.fill_box_g(Vector3i(x0 + 3, 13, z0 + d - 6), Vector3i(x0 + 9, 15, z0 + d - 3), &"fest_crimson", 0)
		st.fill_box_g(Vector3i(x0 + 4, 16, z0 + d - 5), Vector3i(x0 + 8, 17, z0 + d - 4), &"fest_gold_cloth", 1)
		st.fill_box_g(Vector3i(x0 + 12, 13, z0 + d - 6), Vector3i(x0 + 18, 15, z0 + d - 3), &"fest_emerald", 0)
		st.fill_box_g(Vector3i(x0 + 21, 13, z0 + d - 6), Vector3i(x0 + 26, 16, z0 + d - 3), &"fest_plum", 0)
		st.put_g(x0 + 23, 17, z0 + d - 5, &"brass", 2)

	# Hanging warm brass stall lantern beneath front center beam (6-connected!)
	var lx := x0 + w / 2
	var lz := z0 + d - 2
	st.put_g(lx, 23, lz, &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, 20, lz - 1), Vector3i(lx + 1, 22, lz + 1), &"iron", 0)
	st.put_g(lx, 21, lz, &"paper_lamp", 0)
	st.put_g(lx, 21, lz + 1, &"paper_lamp", 0)
	st.add_light(Vector3(st.wp(lx, 21, lz + 2)), &"LAMP", 1.5, 6.2)


static func _build_feast_trestle_table(st: _FestBuildState, x0: int, z0: int, length: int, width: int) -> void:
	# 3 sturdy grounded trestle supports
	for tx: int in [x0 + 4, x0 + length / 2, x0 + length - 5]:
		st.fill_timber_box(Vector3i(tx - 1, 0, z0 + 1), Vector3i(tx + 1, 10, z0 + 2), true, &"doak")
		st.fill_timber_box(Vector3i(tx - 1, 0, z0 + width - 3), Vector3i(tx + 1, 10, z0 + width - 2), true, &"doak")
		st.fill_timber_box(Vector3i(tx - 1, 4, z0 + 1), Vector3i(tx + 1, 5, z0 + width - 2), false, &"doak")
	st.fill_timber_box(Vector3i(x0 + 4, 4, z0 + width / 2), Vector3i(x0 + length - 5, 5, z0 + width / 2), false, &"doak")
	# Oak tabletop (y = 10..11) + cream linen feast runner (matte non-swaying CLOTH!)
	st.fill_timber_box(Vector3i(x0, 10, z0), Vector3i(x0 + length - 1, 11, z0 + width - 1), false, &"plank")
	st.fill_box_g(Vector3i(x0 + 2, 12, z0 + 2), Vector3i(x0 + length - 3, 12, z0 + width - 3), &"linen", 0)
	# Draped runner ends hanging cleanly over East & West table lips
	st.fill_box_g(Vector3i(x0 - 1, 8, z0 + 3), Vector3i(x0 - 1, 12, z0 + width - 4), &"linen", 1)
	st.fill_box_g(Vector3i(x0 + length, 8, z0 + 3), Vector3i(x0 + length, 12, z0 + width - 4), &"linen", 1)

	# Feast platters: center roast, bread loaves, cheese rounds, brass goblets & cider pitchers!
	var xm := x0 + length / 2
	var zm := z0 + width / 2
	st.fill_box_g(Vector3i(xm - 5, 13, zm - 2), Vector3i(xm + 5, 13, zm + 2), &"steel", 1)
	st.fill_box_g(Vector3i(xm - 3, 14, zm - 1), Vector3i(xm + 3, 15, zm + 1), &"roast", -1)
	st.fill_box_g(Vector3i(x0 + 7, 13, zm - 1), Vector3i(x0 + 12, 14, zm + 1), &"bread", -1)
	st.fill_box_g(Vector3i(x0 + length - 13, 13, zm - 1), Vector3i(x0 + length - 8, 14, zm + 1), &"cheese", -1)
	st.fill_box_g(Vector3i(x0 + 16, 13, zm - 1), Vector3i(x0 + 19, 14, zm + 1), &"apple", -1)
	st.fill_box_g(Vector3i(x0 + length - 20, 13, zm - 1), Vector3i(x0 + length - 17, 15, zm + 1), &"pumpkin", -1)
	for gx: int in [x0 + 10, x0 + 20, xm - 6, xm + 6, x0 + length - 19, x0 + length - 10]:
		st.fill_box_g(Vector3i(gx, 13, z0 + 2), Vector3i(gx, 14, z0 + 2), &"gold", 1)
		st.fill_box_g(Vector3i(gx, 13, z0 + width - 3), Vector3i(gx, 14, z0 + width - 3), &"brass", 2)

	# Flanking oak feast benches (North & South of trestle table!)
	for bz: int in [z0 - 6, z0 + width + 2]:
		st.fill_timber_box(Vector3i(x0 + 4, 0, bz), Vector3i(x0 + 6, 5, bz + 3), true, &"doak")
		st.fill_timber_box(Vector3i(x0 + length - 7, 0, bz), Vector3i(x0 + length - 5, 5, bz + 3), true, &"doak")
		st.fill_timber_box(Vector3i(x0 + 2, 6, bz), Vector3i(x0 + length - 3, 7, bz + 3), false, &"plank")


static func _build_cider_cask_rack(st: _FestBuildState, x0: int, z0: int) -> void:
	# Grounded oak chock cradle + 2 lower cider casks + 1 pyramid-stacked top cask with brass spigots!
	st.fill_timber_box(Vector3i(x0, 0, z0 + 1), Vector3i(x0 + 16, 2, z0 + 3), false, &"doak")
	st.fill_timber_box(Vector3i(x0, 0, z0 + 11), Vector3i(x0 + 16, 2, z0 + 13), false, &"doak")
	_build_horizontal_cask(st, x0 + 4, 6, z0 + 2, 11)
	_build_horizontal_cask(st, x0 + 12, 6, z0 + 2, 11)
	_build_horizontal_cask(st, x0 + 8, 11, z0 + 2, 11)


static func _build_horizontal_cask(st: _FestBuildState, cx: int, cy: int, z0: int, length: int) -> void:
	for dz in range(length):
		var swell := 4 if (dz >= 2 and dz <= length - 3) else 3
		var is_hoop := (dz == 1 or dz == 3 or dz == length - 4 or dz == length - 2)
		for dy in range(-swell, swell + 1):
			for dx in range(-swell, swell + 1):
				if dx * dx + dy * dy <= swell * swell:
					var on_rim := (dx * dx + dy * dy >= (swell - 1) * (swell - 1))
					var g: StringName = &"iron" if (is_hoop and on_rim) else &"oak"
					st.put_g(cx + dx, cy + dy, z0 + dz, g, 0 if g == &"iron" else -1)
	# Gleaming brass cider spigot projecting from front bung
	st.fill_box_g(Vector3i(cx, cy - 1, z0 + length), Vector3i(cx, cy - 1, z0 + length + 1), &"brass", 2)
	st.put_g(cx, cy - 2, z0 + length + 1, &"brass", 1)


static func _build_harvest_wreath_post(st: _FestBuildState, cx: int, cz: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, 2, cz + 1), &"ashlar", 0)
	st.fill_timber_box(Vector3i(cx, 3, cz), Vector3i(cx + 1, 24, cz + 1), true, &"oak")
	# Woven autumn harvest wreath mounted on post face (z = cz + 2, 6-connected!)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var d2 := dx * dx + dy * dy
			if d2 >= 7 and d2 <= 18:
				var wg: StringName = &"flower" if ((dx + dy) % 3 == 0) else (&"autumn" if (dx % 2 == 0) else &"oakleaf")
				st.put_g(cx + dx, 15 + dy, cz + 2, wg, -1)
				if dy == -3 or dy == 3 or dx == -3 or dx == 3:
					st.put_g(cx + dx, 15 + dy, cz + 1, &"oakleaf", 0)
	# Crimson ribbon bow at base of wreath (matte CLOTH!)
	st.fill_box_g(Vector3i(cx - 1, 10, cz + 2), Vector3i(cx + 1, 11, cz + 2), &"fest_crimson", 0)
	# Warm lantern crowning the post
	st.fill_box_g(Vector3i(cx - 1, 25, cz - 1), Vector3i(cx + 1, 28, cz + 1), &"iron", 0)
	st.put_g(cx, 26, cz + 1, &"paper_lamp", 0)
	st.put_g(cx, 27, cz + 1, &"paper_lamp", 0)
	st.put_g(cx, 26, cz - 1, &"paper_lamp", 0)
	st.put_g(cx + 1, 26, cz, &"paper_lamp", 0)
	st.put_g(cx - 1, 26, cz, &"paper_lamp", 0)
	st.add_light(Vector3(st.wp(cx, 27, cz)), &"LAMP", 1.35, 6.0)


# ===================================================================== 3. midwinter_bonfire_ring

static func _build_midwinter_bonfire_ring(st: _FestBuildState) -> void:
	st.fill_ground_pad(&"snow")
	var cx := 64
	var cz := 56

	# Cleared frost-dusted cobble pathways radiating N/S/E/W + central stone bonfire apron
	for lz in range(4, st.lot.z - 4):
		for lx in range(cx - 7, cx + 8):
			st.put_g(lx, -1, lz, &"ice_cobble", -1)
	for lx in range(4, st.lot.x - 4):
		for lz in range(cz - 7, cz + 8):
			st.put_g(lx, -1, lz, &"ice_cobble", -1)
	for dz in range(-28, 29):
		for dx in range(-28, 29):
			var d2 := dx * dx + dz * dz
			if d2 <= 28 * 28:
				st.put_g(cx + dx, -1, cz + dz, &"ice_cobble" if (d2 > 14 * 14) else &"ash", -1)

	# ---- STONE-RINGED YULE BONFIRE STACK (cx = 64, cz = 56) ----
	# 1. Circular mortared stone hearth ring (r = 14..18, y = 0..6) with snow dusting on outer edge!
	for dz in range(-19, 20):
		for dx in range(-19, 20):
			var d2 := dx * dx + dz * dz
			if d2 >= 14 * 14 and d2 <= 18 * 18:
				var h := 6 if ((dx * 3 + dz * 5) % 4 != 0) else 5
				for y in range(0, h):
					var p := st.wp(cx + dx, y, cz + dz)
					var vid: int = Masonry.rubble(st.pal, p.x, p.y, p.z, &"stone") if st.pal.groups.has(&"stone") else st.pal.pick(&"ice_cobble", p.x, p.y, p.z)
					st.put_w(p, vid)
				if d2 >= 16 * 16 and (dx + dz) % 2 == 0:
					st.put_g(cx + dx, h, cz + dz, &"snow", 0)
			elif d2 < 14 * 14:
				# Charred ember & ash hearth floor
				st.put_g(cx + dx, 0, cz + dz, &"char" if ((dx + dz) % 2 == 0) else &"ash", -1)
				if d2 <= 10 * 10 and (posmod(dx * 7 + dz * 11, 5) == 0):
					st.put_g(cx + dx, 1, cz + dz, &"hot", 0)

	# 2. Dramatic crisscross & teepee Yule timber log pyre (y = 1..22)
	for tier in range(5):
		var ty := 1 + tier * 3
		var span := 10 - tier * 2
		if span < 3:
			break
		if tier % 2 == 0:
			for oz: int in [-span, 0, span]:
				st.fill_timber_box(Vector3i(cx - span, ty, cz + oz - 1), Vector3i(cx + span, ty + 2, cz + oz + 1), false, &"pinebark")
		else:
			for ox: int in [-span, 0, span]:
				st.fill_timber_box(Vector3i(cx + ox - 1, ty, cz - span), Vector3i(cx + ox + 1, ty + 2, cz + span), false, &"oak")
	# Leaning diagonal teepee Yule logs around the pyre (6-connected from hearth floor up to y = 24!)
	var log_bases := [
		Vector2i(10, 0), Vector2i(7, 7), Vector2i(0, 10), Vector2i(-7, 7),
		Vector2i(-10, 0), Vector2i(-7, -7), Vector2i(0, -10), Vector2i(7, -7),
	]
	for lb: Vector2i in log_bases:
		st.line6_g(Vector3i(cx + lb.x, 1, cz + lb.y), Vector3i(cx + lb.x / 4, 22, cz + lb.y / 4), &"char", 0)
		st.line6_g(Vector3i(cx + lb.x - signi(lb.x), 1, cz + lb.y), Vector3i(cx + lb.x / 4, 21, cz + lb.y / 4), &"pinebark", 0)

	# 3. Sculpted glowing bonfire flame core & licking tongues (y = 4..35, 100% 6-connected!)
	for y in range(4, 35):
		var progress := float(y - 4) / 31.0
		var r_max := maxi(1, int(round((1.0 - progress * 0.88) * 7.2)))
		if y >= 33:
			r_max = 0
		var wobble_x := 1 if (y >= 18 and y <= 26) else 0
		var wobble_z := 1 if (y >= 22 and y <= 30) else 0
		if y >= 31:
			wobble_x = 0
			wobble_z = 0
		for dz in range(-r_max, r_max + 1):
			for dx in range(-r_max, r_max + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r_max * r_max:
					var h_idx := 2 if (d2 <= maxi(1, (r_max * r_max) / 3) and y < 22) else (1 if y < 28 else 0)
					st.put_g(cx + dx + wobble_x, y, cz + dz + wobble_z, &"hot", h_idx)
		# Keep central axis connected throughout flame column
		st.put_g(cx, y, cz, &"hot", 2 if y < 22 else (1 if y < 30 else 0))
	# Strong warm Yule bonfire light illuminating the twilight winter snow!
	st.add_light(Vector3(st.wp(cx, 24, cz)), &"FIRE", 3.4, 15.0)
	st.add_light(Vector3(st.wp(cx, 12, cz + 10)), &"FIRE", 1.8, 9.5)

	# ---- 4 SNOW-LADEN EVERGREEN YULE PINES & GARLANDED PINE BOUGH ARCH ----
	_build_snowy_yule_pine(st, 20, 20, 46)
	_build_snowy_yule_pine(st, 108, 20, 48)
	_build_snowy_yule_pine(st, 20, 92, 44)
	_build_snowy_yule_pine(st, 108, 92, 46)
	_build_yule_evergreen_arch(st, cx, 16)

	# ---- 6 GLOWING PAPER/IRON SHEPHERD'S-CROOK YULE LANTERNS AROUND THE RING ----
	var lantern_ring := [
		Vector2i(32, 0), Vector2i(22, 24), Vector2i(-22, 24),
		Vector2i(-32, 0), Vector2i(-22, -24), Vector2i(22, -24),
	]
	for lr: Vector2i in lantern_ring:
		_build_yule_crook_lantern(st, cx + lr.x, cz + lr.y, -signi(lr.x) if lr.x != 0 else 1)

	# ---- MULLED-WINE CAULDRON ON TRIPOD + SERVING BENCH + FIREWOOD STACK ----
	_build_mulled_wine_station(st, 92, 62)
	_build_snowy_firewood_stack(st, 24, 52)
	# Curved warming logs/benches beside the bonfire ring
	_build_warming_bench(st, 52, 86, 24)

	st.anchors[&"yule_bonfire"] = st.wp(cx, 16, cz)
	st.anchors[&"mulled_wine_cauldron"] = st.wp(98, 12, 66)
	st.anchors[&"yule_arch"] = st.wp(cx, 24, 16)
	st.door_world_pos = st.wp(cx, 0, 106)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(14, 0, 104)
	st.walk_target_world = st.wp(114, 0, 104)
	st.walk_waypoints_world = [st.wp(14, 0, 104), st.wp(cx, 0, 104), st.wp(114, 0, 104)]
	st.interactables.append({"id": &"mulled_wine_cauldron", "command_op": &"festival_commission_ballad", "world_pos": st.wp(98, 10, 66), "stand_pos": st.wp(88, 0, 74)})


static func _build_snowy_yule_pine(st: _FestBuildState, cx: int, cz: int, height: int) -> void:
	# Trunk grounded solidly at y = 0..height-8
	st.fill_timber_box(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, height - 8, cz + 1), true, &"pinebark")
	# Layered evergreen pine boughs with crisp winter snow caps & crimson Yule ribbon accents!
	var base_y := 8
	var span := height - base_y
	for ly in range(base_y, height + 1):
		var t := float(ly - base_y) / maxf(1.0, float(span))
		var tier_wave := (posmod(ly - base_y, 7) < 4)
		var r := maxi(1, int(round((1.0 - t * 0.88) * (11.5 if tier_wave else 8.0))))
		if ly >= height - 2:
			r = 0
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + (1 if r <= 2 else 0):
					var is_snow_cap := (posmod(ly - base_y, 7) == 3 and d2 >= maxi(1, (r - 2) * (r - 2))) or (ly >= height - 2)
					if is_snow_cap:
						st.put_g(cx + dx, ly, cz + dz, &"snow", 0 if (dx + dz) % 2 == 0 else 3)
					elif posmod(ly - base_y, 7) == 1 and d2 >= (r - 1) * (r - 1) and ((dx + dz) % 4 == 0):
						# Matte crimson Yule ribbon tied onto evergreen boughs!
						st.put_g(cx + dx, ly, cz + dz, &"fest_crimson", 0)
					else:
						st.put_g(cx + dx, ly, cz + dz, &"pine_bough", -1)


static func _build_yule_evergreen_arch(st: _FestBuildState, cx: int, cz: int) -> void:
	# Twin timber archway pillars (x = cx-12 & cx+12) joined by pine-bough lintel & crimson Yule bow!
	for px: int in [cx - 13, cx + 11]:
		st.fill_box_g(Vector3i(px - 1, 0, cz - 2), Vector3i(px + 3, 2, cz + 2), &"ice_cobble", 0)
		st.fill_timber_box(Vector3i(px, 3, cz - 1), Vector3i(px + 2, 32, cz + 1), true, &"pinebark")
		# Snow-dusted pine bough wrapping around pillars
		for y in range(6, 31, 4):
			st.fill_box_g(Vector3i(px - 1, y, cz - 2), Vector3i(px + 3, y + 1, cz + 2), &"pine_bough", -1)
	# Overhead arch beam + lush evergreen swag + snow crest
	st.fill_timber_box(Vector3i(cx - 14, 30, cz - 1), Vector3i(cx + 14, 32, cz + 1), false, &"doak")
	for lx in range(cx - 14, cx + 15):
		var arch_lift := maxi(0, 4 - (absi(lx - cx) * 4) / 14)
		for dy in range(-1, 3):
			st.fill_box_g(Vector3i(lx, 32 + arch_lift + dy, cz - 2), Vector3i(lx, 32 + arch_lift + dy, cz + 2), &"pine_bough", -1)
		st.fill_box_g(Vector3i(lx, 35 + arch_lift, cz - 1), Vector3i(lx, 35 + arch_lift, cz + 1), &"snow", 0)
	# Central crimson ribbon bow & hanging glowing iron Yule lantern!
	st.fill_box_g(Vector3i(cx - 3, 33, cz + 2), Vector3i(cx + 3, 36, cz + 3), &"fest_crimson", 0)
	st.fill_box_g(Vector3i(cx - 1, 29, cz), Vector3i(cx + 1, 31, cz), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, 24, cz - 1), Vector3i(cx + 1, 28, cz + 1), &"iron", 0)
	for dy in range(25, 28):
		st.put_g(cx, dy, cz + 1, &"paper_lamp", 0)
		st.put_g(cx, dy, cz - 1, &"paper_lamp", 0)
		st.put_g(cx + 1, dy, cz, &"paper_lamp", 0)
		st.put_g(cx - 1, dy, cz, &"paper_lamp", 0)
	st.add_light(Vector3(st.wp(cx, 26, cz)), &"LAMP", 1.7, 7.5)


static func _build_yule_crook_lantern(st: _FestBuildState, cx: int, cz: int, arm_dir_x: int) -> void:
	# Wrought-iron shepherd's-crook lantern post holding a glowing paper/iron lantern!
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, 2, cz + 1), &"ice_cobble", 0)
	st.fill_box_g(Vector3i(cx, 3, cz), Vector3i(cx, 26, cz), &"iron", 0)
	st.put_g(cx + arm_dir_x, 26, cz, &"iron", 1)
	st.put_g(cx + arm_dir_x * 2, 26, cz, &"iron", 1)
	st.put_g(cx + arm_dir_x * 3, 26, cz, &"iron", 1)
	st.put_g(cx + arm_dir_x * 3, 25, cz, &"iron", 0)
	var lx := cx + arm_dir_x * 3
	# 3x4x3 ribbed paper-and-iron lantern body (100% 6-connected to crook!)
	st.fill_box_g(Vector3i(lx - 1, 24, cz - 1), Vector3i(lx + 1, 24, cz + 1), &"iron", 2)
	st.fill_box_g(Vector3i(lx - 1, 20, cz - 1), Vector3i(lx + 1, 20, cz + 1), &"iron", 2)
	for dy in range(21, 24):
		st.fill_box_g(Vector3i(lx - 1, dy, cz - 1), Vector3i(lx + 1, dy, cz + 1), &"paper_lamp", 0 if dy == 22 else 1)
		st.put_g(lx - 1, dy, cz - 1, &"iron", 0)
		st.put_g(lx + 1, dy, cz - 1, &"iron", 0)
		st.put_g(lx - 1, dy, cz + 1, &"iron", 0)
		st.put_g(lx + 1, dy, cz + 1, &"iron", 0)
	st.add_light(Vector3(st.wp(lx, 22, cz)), &"LAMP", 1.55, 6.8)


static func _build_mulled_wine_station(st: _FestBuildState, x0: int, z0: int) -> void:
	# Ember stone pit + heavy oak/iron tripod + bubbling cast-iron mulled-wine cauldron!
	var cx := x0 + 6
	var cz := z0 + 6
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 >= 14 and d2 <= 25:
				st.fill_box_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + dx, 2, cz + dz), &"ice_cobble", 0)
			elif d2 < 14:
				st.put_g(cx + dx, 0, cz + dz, &"char", 0)
				if d2 <= 8:
					st.put_g(cx + dx, 1, cz + dz, &"hot", 0 if d2 > 3 else 1)
	# 3-legged iron tripod (6-connected from ground to apex y = 24!)
	st.line6_g(Vector3i(cx - 6, 0, cz - 4), Vector3i(cx, 24, cz), &"iron", 0)
	st.line6_g(Vector3i(cx + 6, 0, cz - 4), Vector3i(cx, 24, cz), &"iron", 0)
	st.line6_g(Vector3i(cx, 0, cz + 6), Vector3i(cx, 24, cz), &"iron", 0)
	# Iron suspension chain descending cleanly from apex y = 24 to cauldron rim y = 12
	st.fill_box_g(Vector3i(cx, 12, cz), Vector3i(cx, 23, cz), &"iron", 1)
	# Cast-iron cauldron bowl (y = 5..12) brimming with spiced ruby mulled wine!
	for dy in range(5, 13):
		var r := 4 if (dy >= 7 and dy <= 11) else 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					if dy >= 11 and d2 < (r - 1) * (r - 1):
						st.put_g(cx + dx, dy, cz + dz, &"mulled_wine", 1 if dy == 12 else 0)
					else:
						st.put_g(cx + dx, dy, cz + dz, &"iron", 2 if dy == 12 else 0)
	# Brass ladle resting in cauldron
	st.line6_g(Vector3i(cx + 1, 12, cz + 1), Vector3i(cx + 4, 17, cz + 3), &"brass", 2)
	st.add_light(Vector3(st.wp(cx, 6, cz)), &"FIRE", 1.15, 5.5)

	# Snow-dusted oak serving bench with steaming pewter mugs & spice jars beside cauldron
	st.fill_timber_box(Vector3i(x0 + 1, 0, z0 + 15), Vector3i(x0 + 3, 8, z0 + 21), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 11, 0, z0 + 15), Vector3i(x0 + 13, 8, z0 + 21), true, &"doak")
	st.fill_timber_box(Vector3i(x0, 9, z0 + 14), Vector3i(x0 + 14, 10, z0 + 22), false, &"plank")
	for mx: int in [x0 + 3, x0 + 6, x0 + 9, x0 + 12]:
		st.fill_box_g(Vector3i(mx, 11, z0 + 17), Vector3i(mx + 1, 13, z0 + 18), &"steel", 1)
		st.put_g(mx, 13, z0 + 17, &"mulled_wine", 1)


static func _build_snowy_firewood_stack(st: _FestBuildState, x0: int, z0: int) -> void:
	# Side rack stakes + stacked split logs capped with a blanket of fresh snow!
	st.fill_timber_box(Vector3i(x0, 0, z0), Vector3i(x0 + 1, 12, z0 + 1), true, &"doak")
	st.fill_timber_box(Vector3i(x0, 0, z0 + 12), Vector3i(x0 + 1, 12, z0 + 13), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 10, 0, z0), Vector3i(x0 + 11, 12, z0 + 1), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + 10, 0, z0 + 12), Vector3i(x0 + 11, 12, z0 + 13), true, &"doak")
	for y in range(0, 9):
		var inset := 0 if y < 6 else (y - 5)
		st.fill_timber_box(Vector3i(x0 + 1, y, z0 + 1 + inset), Vector3i(x0 + 10, y, z0 + 12 - inset), false, &"oak" if y % 2 == 0 else &"pinebark")
	st.fill_box_g(Vector3i(x0 + 1, 9, z0 + 4), Vector3i(x0 + 10, 10, z0 + 9), &"snow", 0)


static func _build_warming_bench(st: _FestBuildState, x0: int, z0: int, length: int) -> void:
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0), Vector3i(x0 + 4, 5, z0 + 4), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + length - 5, 0, z0), Vector3i(x0 + length - 3, 5, z0 + 4), true, &"doak")
	st.fill_timber_box(Vector3i(x0, 6, z0), Vector3i(x0 + length - 1, 7, z0 + 4), false, &"plank")
	# Crimson wool lap blanket folded on bench (matte non-swaying CLOTH!)
	st.fill_box_g(Vector3i(x0 + 5, 8, z0 + 1), Vector3i(x0 + 10, 8, z0 + 3), &"fest_crimson", 0)


# ===================================================================== 4. bardic_stage_wagon

static func _build_bardic_stage_wagon(st: _FestBuildState) -> void:
	st.fill_ground_pad(&"grass")
	st.paint_cobble_rect(8, 8, 112, 96)
	# Ashlar stone border around the minstrel performance square
	for lx in range(8, 113):
		st.put_w(st.wp(lx, -1, 8), Masonry.ashlar(st.pal, lx, 2, 8, &"ashlar"))
		st.put_w(st.wp(lx, -1, 96), Masonry.ashlar(st.pal, lx, 2, 96, &"ashlar"))

	# ---- WHEELED PAINTED MINSTREL STAGE CART (x = 22..98, z = 18..54) ----
	# 1. Four iron-rimmed spoked wooden wheels grounded at y = 0..13!
	var wx_left := 34
	var wx_right := 86
	var wz_back := 20
	var wz_front := 52
	_build_spoked_wagon_wheel(st, wx_left, 6, wz_back)
	_build_spoked_wagon_wheel(st, wx_right, 6, wz_back)
	_build_spoked_wagon_wheel(st, wx_left, 6, wz_front)
	_build_spoked_wagon_wheel(st, wx_right, 6, wz_front)
	# Axles, undercarriage chassis & grounded prop jacks
	st.fill_timber_box(Vector3i(wx_left - 1, 6, wz_back), Vector3i(wx_left + 1, 8, wz_front), false, &"doak")
	st.fill_timber_box(Vector3i(wx_right - 1, 6, wz_back), Vector3i(wx_right + 1, 8, wz_front), false, &"doak")
	st.fill_timber_box(Vector3i(24, 8, wz_back + 2), Vector3i(96, 10, wz_front - 2), false, &"oak")
	# West hitch shafts resting on a grounded wooden prop stand (0 floaters!)
	st.fill_timber_box(Vector3i(10, 7, 30), Vector3i(24, 8, 31), false, &"oak")
	st.fill_timber_box(Vector3i(10, 7, 42), Vector3i(24, 8, 43), false, &"oak")
	st.fill_timber_box(Vector3i(12, 0, 30), Vector3i(13, 7, 43), true, &"doak")
	# East boarding steps descending from stage deck to cobbles
	for s in range(5):
		st.fill_timber_box(Vector3i(97 + s * 2, 0, 32), Vector3i(98 + s * 2, 9 - s * 2, 42), false, &"plank")

	# 2. Elevated Stage Deck (x = 22..98, z = 18..54, y = 10..12) + painted carnival fascia!
	st.fill_timber_box(Vector3i(22, 10, 18), Vector3i(98, 12, 54), false, &"plank")
	for x in range(22, 99):
		var pg: StringName = &"paint_crimson" if (((x - 22) / 6) % 2 == 0) else &"paint_azure"
		st.put_g(x, 10, 54, pg, 0)
		st.put_g(x, 11, 54, &"paint_gold" if (x % 6 == 0) else pg, 1)
		st.put_g(x, 12, 54, &"gold", 0)
		st.put_g(x, 10, 18, pg, 0)
		st.put_g(x, 11, 18, pg, 0)

	# 3. Stage Corner & Proscenium Columns + Painted Side Wing Panels (y = 12..46)
	for cx: int in [23, 95]:
		st.fill_timber_box(Vector3i(cx, 12, 19), Vector3i(cx + 2, 46, 21), true, &"doak")
		st.fill_timber_box(Vector3i(cx, 12, 51), Vector3i(cx + 2, 46, 53), true, &"doak")
		st.fill_box_g(Vector3i(cx, 28, 51), Vector3i(cx + 2, 29, 53), &"gold", 1)
	# Rear painted stage backwall (z = 19..20)
	st.fill_timber_box(Vector3i(25, 13, 19), Vector3i(95, 46, 20), true, &"doak")

	# 4. PLEATED VELVET CURTAINED BACKDROP & GATHERED SIDE DRAPES (STYLE_RULES §3.4 matte CLOTH!)
	for x in range(26, 95):
		var pleat := 1 if (posmod(x, 5) == 0 or posmod(x, 5) == 1) else 0
		for y in range(13, 45):
			# Deep starry royal-azure center backdrop flanked by rich crimson velvet curtains!
			var in_side_curtain := (x < 40 or x > 80)
			var g: StringName = &"fest_crimson" if in_side_curtain else &"fest_azure"
			var shade := 1 if pleat == 1 else 0
			if not in_side_curtain and ((x * 7 + y * 13) % 29 == 0) and y > 22:
				g = &"fest_gold_cloth"
				shade = 1
			if y == 13 or y == 44:
				g = &"fest_fringe"
				shade = 1
			st.put_g(x, y, 21, g, 2)
			if pleat == 1 or in_side_curtain:
				st.put_g(x, y, 22, g, shade)
	# Proscenium side curtains hanging down front corners (x = 26..34 & x = 86..94, z = 51..52)
	for x in range(26, 35):
		for y in range(14, 46):
			var drop_cut := 0 if x < 31 else (x - 30) * 4
			if y >= 14 + drop_cut:
				st.put_g(x, y, 51, &"fest_crimson", 0)
				st.put_g(x, y, 52, &"fest_crimson" if (y > 14 + drop_cut) else &"fest_fringe", 1)
	for x in range(86, 95):
		for y in range(14, 46):
			var drop_cut := 0 if x > 89 else (90 - x) * 4
			if y >= 14 + drop_cut:
				st.put_g(x, y, 51, &"fest_crimson", 0)
				st.put_g(x, y, 52, &"fest_crimson" if (y > 14 + drop_cut) else &"fest_fringe", 1)

	# 5. Arched Painted Minstrel Canopy Roof (y = 46..63) + Gilded Sunburst Crest (y = 64..69)!
	st.fill_timber_box(Vector3i(21, 45, 17), Vector3i(99, 47, 55), false, &"doak")
	var prev_za := 17
	var prev_zb := 55
	for step in range(17):
		var ry := 47 + step
		var dz_in := (step * step) / 18
		var z_a := mini(17 + dz_in, 35)
		var z_b := maxi(55 - dz_in, 37)
		for x in range(21, 100):
			var stripe := (posmod(x - 21, 8) < 4)
			var rg: StringName = &"paint_crimson" if stripe else &"paint_azure"
			if step == 16 or x == 21 or x == 99:
				rg = &"paint_gold"
			# Bridge smoothly across step slope so shell is 100% 6-connected!
			for za_fill in range(prev_za, z_a + 1):
				st.put_g(x, ry, za_fill, rg, 0)
			for zb_fill in range(z_b, prev_zb + 1):
				st.put_g(x, ry, zb_fill, rg, 0)
			if step == 16:
				for z in range(z_a, z_b + 1):
					st.put_g(x, ry, z, &"paint_gold", 1)
		prev_za = z_a
		prev_zb = z_b
	# Front proscenium scalloped valance (y = 41..45, z = 54)
	for x in range(22, 99):
		var drop := 2 if (posmod(x, 6) < 3) else 4
		var cg: StringName = &"fest_crimson" if (posmod(x, 8) < 4) else &"fest_gold_cloth"
		for dy in range(1, drop + 1):
			st.put_g(x, 46 - dy, 54, &"fest_fringe" if dy == drop else cg, 0)
	# Gilded Lyre / Sunburst Crest mounted solidly atop the canopy crown ridge (z = 35..37, y = 63..70)!
	var scx := 60
	st.fill_box_g(Vector3i(scx - 5, 63, 35), Vector3i(scx + 5, 65, 37), &"gold", 1)
	st.fill_box_g(Vector3i(scx - 4, 66, 35), Vector3i(scx - 3, 69, 37), &"gold", 2)
	st.fill_box_g(Vector3i(scx + 3, 66, 35), Vector3i(scx + 4, 69, 37), &"gold", 2)
	st.fill_box_g(Vector3i(scx - 3, 69, 35), Vector3i(scx + 3, 70, 37), &"gold", 2)
	st.fill_box_g(Vector3i(scx, 66, 36), Vector3i(scx, 68, 36), &"brass", 2)
	# Decorative gilded front proscenium emblem directly attached to front eave beam (y = 47..52, z = 54..55)!
	st.fill_box_g(Vector3i(scx - 5, 47, 54), Vector3i(scx + 5, 50, 55), &"gold", 1)
	st.fill_box_g(Vector3i(scx - 3, 51, 54), Vector3i(scx + 3, 52, 55), &"gold", 2)

	# 6. CARVED LUTE STAND WITH PEAR-BODIED LUTE + BALLAD SCROLL LECTERN + TABOR DRUM!
	# Lute stand & cedar lute (centered at x = 60, z = 36)
	st.fill_timber_box(Vector3i(58, 13, 35), Vector3i(62, 14, 38), false, &"doak")
	st.fill_timber_box(Vector3i(60, 15, 36), Vector3i(60, 24, 37), true, &"oak")
	# Pear-shaped cedar lute body leaning on stand
	st.fill_box_g(Vector3i(58, 16, 37), Vector3i(62, 22, 39), &"cedar", 0)
	st.fill_box_g(Vector3i(59, 15, 37), Vector3i(61, 23, 39), &"cedar", 1)
	st.put_g(60, 19, 40, &"dark", 0)  # Soundhole rosette!
	st.fill_box_g(Vector3i(60, 23, 38), Vector3i(60, 29, 38), &"doak", 0)  # Neck
	st.fill_box_g(Vector3i(60, 29, 36), Vector3i(60, 30, 38), &"brass", 2) # Angled pegbox!
	# Minstrel's ballad scroll lectern (x = 44, z = 38)
	st.fill_timber_box(Vector3i(43, 13, 37), Vector3i(47, 14, 40), false, &"doak")
	st.fill_timber_box(Vector3i(45, 15, 38), Vector3i(45, 24, 39), true, &"oak")
	st.fill_timber_box(Vector3i(42, 24, 37), Vector3i(48, 25, 41), false, &"oak")
	st.fill_box_g(Vector3i(43, 26, 38), Vector3i(47, 26, 40), &"linen", 0)
	# Bard's copper-hooped tabor drum (x = 76, z = 36)
	st.fill_box_g(Vector3i(74, 13, 35), Vector3i(78, 19, 39), &"paint_crimson", 0)
	st.fill_box_g(Vector3i(74, 14, 35), Vector3i(78, 14, 39), &"brass", 2)
	st.fill_box_g(Vector3i(74, 18, 35), Vector3i(78, 18, 39), &"brass", 2)
	st.fill_box_g(Vector3i(75, 20, 36), Vector3i(77, 20, 38), &"linen", 0)

	# 7. 4 GLOWING BRASS FOOTLIGHT LANTERNS ALONG FRONT STAGE LIP (z = 52..53, y = 13..16)
	for fx: int in [36, 52, 68, 84]:
		st.fill_box_g(Vector3i(fx - 1, 13, 51), Vector3i(fx + 1, 13, 53), &"brass", 1)
		st.fill_box_g(Vector3i(fx - 1, 14, 53), Vector3i(fx + 1, 16, 53), &"brass", 0)  # Rear reflector hood!
		st.put_g(fx, 14, 52, &"paper_lamp", 0)
		st.put_g(fx, 15, 52, &"paper_lamp", 0)
		st.add_light(Vector3(st.wp(fx, 16, 50)), &"LAMP", 1.25, 5.2)

	# ---- WOODEN AUDIENCE BENCHES + FLANKING LANTERN POSTS (South Square) ----
	for bz: int in [68, 82]:
		_build_audience_bench(st, 26, bz, 30)
		_build_audience_bench(st, 64, bz, 30)
	_build_wrought_lantern_post(st, 16, 74, 24)
	_build_wrought_lantern_post(st, 104, 74, 24)

	st.anchors[&"stage_center"] = st.wp(60, 18, 38)
	st.anchors[&"lute_stand"] = st.wp(60, 20, 38)
	st.anchors[&"audience_benches"] = st.wp(60, 8, 76)
	st.door_world_pos = st.wp(60, 0, 98)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(14, 0, 96)
	st.walk_target_world = st.wp(106, 0, 96)
	st.walk_waypoints_world = [st.wp(14, 0, 96), st.wp(60, 0, 96), st.wp(106, 0, 96)]
	st.interactables.append({"id": &"bardic_stage_lectern", "command_op": &"festival_commission_ballad", "world_pos": st.wp(45, 22, 39), "stand_pos": st.wp(60, 0, 62)})


static func _build_spoked_wagon_wheel(st: _FestBuildState, cx: int, cy: int, cz: int) -> void:
	var r := 6
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d2 := dx * dx + dy * dy
			if d2 >= 24 and d2 <= 38:
				var is_tire := d2 >= 31
				st.put_g(cx + dx, cy + dy, cz, &"iron" if is_tire else &"oak", 0)
				st.put_g(cx + dx, cy + dy, cz + 1, &"iron" if is_tire else &"oak", 2)
			elif d2 <= 4:
				st.put_g(cx + dx, cy + dy, cz, &"brass", 1)
				st.put_g(cx + dx, cy + dy, cz + 1, &"doak", 0)
			elif d2 < 24 and (dx == 0 or dy == 0 or absi(dx) == absi(dy)):
				st.put_g(cx + dx, cy + dy, cz, &"oak", 0)
				st.put_g(cx + dx, cy + dy, cz + 1, &"oak", 1)
				if absi(dx) == absi(dy) and dx != 0:
					st.put_g(cx + dx, cy + dy - signi(dy), cz, &"oak", 0)
					st.put_g(cx + dx, cy + dy - signi(dy), cz + 1, &"oak", 1)


static func _build_audience_bench(st: _FestBuildState, x0: int, z0: int, length: int) -> void:
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0), Vector3i(x0 + 4, 6, z0 + 5), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + length - 5, 0, z0), Vector3i(x0 + length - 3, 6, z0 + 5), true, &"doak")
	st.fill_timber_box(Vector3i(x0, 7, z0), Vector3i(x0 + length - 1, 8, z0 + 5), false, &"plank")
	st.fill_timber_box(Vector3i(x0 + 3, 3, z0 + 2), Vector3i(x0 + length - 4, 4, z0 + 3), false, &"oak")


static func _build_wrought_lantern_post(st: _FestBuildState, cx: int, cz: int, height: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, 2, cz + 1), &"dstone", 0)
	st.fill_box_g(Vector3i(cx, 3, cz), Vector3i(cx, height, cz), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, height, cz - 1), Vector3i(cx + 1, height + 4, cz + 1), &"iron", 2)
	for dy in range(height + 1, height + 4):
		st.put_g(cx, dy, cz + 1, &"paper_lamp", 0)
		st.put_g(cx, dy, cz - 1, &"paper_lamp", 0)
		st.put_g(cx + 1, dy, cz, &"paper_lamp", 0)
		st.put_g(cx - 1, dy, cz, &"paper_lamp", 0)
	st.put_g(cx, height + 5, cz, &"gold", 1)
	st.add_light(Vector3(st.wp(cx, height + 2, cz)), &"LAMP", 1.5, 6.5)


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

class _FestBuildState:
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

	func fill_ground_pad(surface_group := &"grass") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"grass"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"path") -> void:
		var pg: StringName = group if pal.groups.has(group) else &"dirt"
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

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
		res["hash"] = FestivalVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
