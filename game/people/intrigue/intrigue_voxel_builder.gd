class_name IntrigueVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Courtly Intrigue, Spy Networks, Blackmail Dossiers
## & Secret Societies natively inside `game/people/intrigue/`.
##
## Exact 4 moody, atmospheric, 6-connected medieval spycraft dioramas (1/16 m scale, 4-way facing):
##   1. `secret_cipher_study`        — Candlelit wood-paneled spymaster chamber with concentric brass
##                                     cipher wheel desk, pigeon-coop window with homing doves,
##                                     ajar secret wall panel, pinned whisper-map & wax-sealed dossier shelf.
##   2. `whispering_dead_drop_alley` — Shadowed wet-cobblestone back-alley archway with loose-brick
##                                     dead-drop niche & hidden cipher tube, shuttered tavern backdoor
##                                     with glowing speakeasy peep-slit & dim wrought-iron wall sconce.
##   3. `masked_conclave_cellar`     — Vaulted stone undercroft meeting ring with hooded crimson velvet
##                                     banners, circular obsidian oath-table, 6 gilded masquerade masks,
##                                     conclave chairs & 4 tall roaring floor braziers.
##   4. `royal_chancery_vault`       — Barred wrought-iron grate archive room with floor-to-ceiling
##                                     treaty scroll racks & leaning ladder, riveted iron strongbox &
##                                     screw-driven brass & iron wax-seal press with molten red wax crucible.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/waypoint transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 175`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"secret_cipher_study",
	&"whispering_dead_drop_alley",
	&"masked_conclave_cellar",
	&"royal_chancery_vault",
]

const LOT_SIZES := {
	&"secret_cipher_study":        Vector3i(116, 72, 96),
	&"whispering_dead_drop_alley": Vector3i(116, 72, 96),
	&"masked_conclave_cellar":     Vector3i(120, 72, 100),
	&"royal_chancery_vault":       Vector3i(116, 72, 96),
}

const DEFAULT_BIOME := {
	&"secret_cipher_study":        &"temperate_meadow",
	&"whispering_dead_drop_alley": &"mixed_forest",
	&"masked_conclave_cellar":     &"underdeep",
	&"royal_chancery_vault":       &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"velvet_crimson",
	&"velvet_midnight",
	&"cloak_shadow",
	&"banner_gold",
]

## Lean biome shade caps keeping the merged intrigue palette strictly <= 175 / 255.
const _SHADE_CAPS := {
	&"dirt": 2, &"soil": 1, &"grass": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"slate": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated moody spycraft, chancery & secret-society material ramps (strictly < 255 total palette entries).
const _INTRIGUE_EXTRA_GROUPS := [
	# Matte non-swaying velvet banners, cloaks, runners & linens (STYLE_RULES §3.4: sway=0.0, glow=false, CLOTH)
	[&"linen",           ["#ebe2ce", "#d8ccb4", "#bfb298"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",  ["#8c1820", "#b2222c", "#5c0e14", "#ca323a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_midnight", ["#1c243a", "#2a3654", "#121726"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloak_shadow",    ["#242228", "#34313a", "#17151a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d4a432", "#ecc456", "#9a721c"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Wood paneling, carved furniture & secret panels
	[&"walnut",          ["#4a2c1c", "#5e3924", "#382014", "#6e462d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"ebony_wood",      ["#241914", "#32241c", "#18100d"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_leather",    ["#4c1e1a", "#203428", "#2a2444", "#5c3e1c"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Moody stonework, wet midnight cobbles, slate flagstones, brick & polished obsidian
	[&"slate_flag",      ["#383d46", "#464c56", "#2c3038", "#545b66"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_cobble",      ["#3c404a", "#4a505c", "#2e323a", "#58606e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"obsidian",        ["#14151c", "#1e202c", "#2a2d3e", "#0c0d12"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"brick",           ["#8a3e2c", "#743224", "#9e4c36", "#58241a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wall_slate",      ["#2c303a", "#363c48", "#22262e"],          0.0, false, VoxelPalette.Surface.STONE],
	# Spycraft & chancery metals
	[&"brass",           ["#967024", "#c69a38", "#e8c05e", "#6e5018"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#cfa026", "#f2c84a", "#fae688", "#946d14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#767e88", "#9aa2ac", "#4e545c"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter",          ["#8e949e", "#b0b8c2", "#666c76"],          0.0, false, VoxelPalette.Surface.METAL],
	# Dossiers, scrolls, crimson wax seals, ink, homing pigeons & damp moss
	[&"parchment",       ["#efe3c4", "#dfd0aa", "#faf2dc"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"scroll_aged",     ["#d6be8c", "#c0a672", "#e4cfa0"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_crimson",     ["#b81c22", "#df2c32", "#7e1014"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax",         ["#f0e2b8", "#dcc892", "#faf4da"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"pigeon_feather",  ["#bcc2ca", "#e2e6ec", "#767e88", "#484e56"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"ivy_moss",        ["#284c26", "#386434", "#1c381a"],          0.0, false, VoxelPalette.Surface.GRASS],
	[&"char",            ["#1a1512", "#28201c"],                     0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash",             ["#64605a", "#78726a"],                     0.0, false, VoxelPalette.Surface.SOIL],
	# Small glowing light-bearing cores ONLY (candles, braziers, sconce flame, molten red wax seal)
	[&"candle_flame",    ["#ffe684", "#ffa834", "#fff6c8"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",   ["#cc380c", "#ff7c20", "#ffe064"],          0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_warm",    ["#ffd274", "#ffaa3c"],                     0.0, true,  VoxelPalette.Surface.GLASS],
	[&"molten_wax",      ["#e62028", "#ff5244", "#ff8c52"],          0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := str(raw_id).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd canonical_assembly_id:114")
	var sn := StringName(s)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd canonical_assembly_id:115")
	if sn in ALL_ASSEMBLIES:
		return sn
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd canonical_assembly_id:117")
	return &"secret_cipher_study"


static func _quantize_facing(raw: Variant) -> Vector3i:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _quantize_facing:133")
	return Vector3i(0, 0, 1)


static func _safe_int(v: Variant, fallback: int) -> int:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		return v
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _safe_int:139")
	if v is float:
		return int(v) if is_finite(v) else fallback
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _safe_int:141")
	if v is bool:
		return 1 if v else 0
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _safe_int:143")
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _safe_int:147")
	return fallback


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 185 / 255 entries)
## with matte non-swaying velvets/cloths and rich candlelit spycraft material ramps.
static func intrigue_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:154")
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:155")
	var src_pal: VoxelPalette = prof.palette
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:156")
	var src_entries: Array = src_pal.get("_entries")

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:158")
	var compact := VoxelPalette.new(&"empty")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:159")
	compact._kit = StringName("intrigue_" + String(valid_b))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:160")
	var dst_entries: Array = compact.get("_entries")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:161")
	for gname: StringName in src_pal.groups:
		if not _SHADE_CAPS.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		var is_cloth := gname in CLOTH_GROUPS
		for i in take:
			if dst_entries.size() >= 120:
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

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:183")
	for item: Array in _INTRIGUE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:189")
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#383632"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:191")
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#847e74", "#746e66", "#645f58", "#928b80"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:193")
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#52504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:195")
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#5c5a54", "#6a6660", "#4e4c46"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:197")
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#3e2c1c"], 0.0, false, VoxelPalette.Surface.WOOD)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:199")
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3a281c", "#2c1e14", "#20160f"], 0.0, false, VoxelPalette.Surface.WOOD)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:201")
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#765232", "#644428", "#865e3a"], 0.0, false, VoxelPalette.Surface.WOOD)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:203")
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#32343a", "#464a52", "#202226"], 0.0, false, VoxelPalette.Surface.METAL)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:205")
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#cfc6b2", "#beb49e"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:207")
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#3e444e", "#30363e"], 0.0, false, VoxelPalette.Surface.STONE)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:209")
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d0c4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:211")
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#9c8458", "#846e48"], 0.0, false, VoxelPalette.Surface.CLOTH)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:213")
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#7e1e24", "#5c141a"], 0.0, false, VoxelPalette.Surface.CLOTH)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:215")
	if not compact.groups.has(&"dark"):
		compact.register_group(&"dark", ["#141214"], 0.0, false, VoxelPalette.Surface.STONE)

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:218")
	prof.palette = compact
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd intrigue_profile:219")
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`) and palette < 255.
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var entries: Array = pal.get("_entries")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:226")
	var pal_count := maxi(0, entries.size() - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:227")
	var cloth_ids := 0
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:228")
	var sway_violations := 0
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:229")
	var glow_violations := 0
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:230")
	var surface_violations := 0
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:231")
	var checked_groups: Array[StringName] = []
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:232")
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
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd audit_cloth_palette:246")
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval courtly-intrigue dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"secret_cipher_study"))))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:260")
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:261")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:262")
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:263")
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:266")
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 6140))), 6140)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:267")
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:268")
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(116, 72, 96))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:269")
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd plan_for:271")
	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"lodge_id": str(spec.get("lodge_id", ctx.get("lodge_id", "velvet_quill"))),
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned spycraft diorama into `world` anchored at `origin` (`origin.y` = walk floor).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:289")
	var vsz := world.get_size()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:290")
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:293")
	var norm := plan
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:294")
	if not plan.has("version") or not plan.has("assembly_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:297")
	var aid := canonical_assembly_id(norm["assembly_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:298")
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[aid]))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:299")
	var prof := intrigue_profile(biome, &"", str(norm.get("data_dir", "")))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:300")
	var pal: VoxelPalette = prof.palette
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:301")
	pal.apply_to(world)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:302")
	var pal_audit := audit_cloth_palette(pal)

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:304")
	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:305")
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:306")
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:308")
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:309")
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:310")
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:311")
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:312")
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:313")
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:314")
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:317")
	var need_stage := facing != Vector3i(0, 0, 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:318")
	if not need_stage:
		var st := _IntBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:323")
	var pad := 8
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:324")
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:325")
	var stage_vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:326")
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:327")
	pal.apply_to(stage_vol)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:328")
	var st := _IntBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:329")
	_dispatch_assembly(aid, st)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:330")
	var raw_res := st.finalize()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd build:331")
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _IntBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	match aid:
		&"secret_cipher_study":
			_build_secret_cipher_study(st)
		&"whispering_dead_drop_alley":
			_build_whispering_dead_drop_alley(st)
		&"masked_conclave_cellar":
			_build_masked_conclave_cellar(st)
		&"royal_chancery_vault":
			_build_royal_chancery_vault(st)


# ===================================================================== 1. secret_cipher_study

static func _build_secret_cipher_study(st: _IntBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"slate_flag")
	# Warm parquet walnut study floorboards bordered by dark slate masonry
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:351")
	st.paint_plank_floor(10, 10, 105, 85, &"walnut")
	# Matte crimson & gold woven spymaster rug centered under the brass cipher desk (STYLE_RULES §3.4)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:353")
	for z in range(28, 72):
		for x in range(30, 86):
			var outer_b := (x <= 32 or x >= 83 or z <= 30 or z >= 69)
			var inner_b := (x == 35 or x == 80 or z == 33 or z == 66) and not outer_b
			if outer_b:
				st.put_g(x, 0, z, &"velvet_midnight", 0)
			elif inner_b:
				st.put_g(x, 0, z, &"banner_gold", 0)
			else:
				var diamond := (absi((x - 58) % 8) + absi((z - 50) % 8)) == 4
				st.put_g(x, 0, z, &"banner_gold" if diamond else &"velvet_crimson", 0 if ((x + z) % 3 != 0) else 2)

	# ---- CUTAWAY WOOD-PANELED BACK WALL (z=8..13) & WEST WALL (x=8..13) ----
	# Stone backing foundation + rich dark walnut wainscotting + recessed paneled upper walls
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:367")
	for y in range(0, 56):
		for z in range(8, 12):
			for x in range(8, 108):
				# Carve pigeon-coop lancet window opening on left (x=18..34, y=22..44)
				if x >= 18 and x <= 34 and y >= 22 and y <= 44:
					continue
				# Carve recessed secret alcove cavity on right (x=78..97, y=1..42, z=10..11)
				if x >= 78 and x <= 97 and y >= 1 and y <= 42 and z >= 10:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))
	# Interior walnut wainscoting face (z=12..13, excluding window & secret alcove)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:379")
	for y in range(0, 52):
		for x in range(12, 106):
			if x >= 17 and x <= 35 and y >= 21 and y <= 45:
				continue
			if x >= 77 and x <= 98 and y >= 0 and y <= 43:
				continue
			var is_rail := (y <= 2 or y == 20 or y == 21 or y == 50 or y == 51)
			var is_stile := (posmod(x, 10) == 0 or posmod(x, 10) == 1)
			if is_rail or is_stile:
				st.put_g(x, y, 12, &"ebony_wood", 0)
				st.put_g(x, y, 13, &"walnut", 0)
			else:
				var g: StringName = &"walnut" if y < 22 else &"wall_slate"
				st.put_g(x, y, 12, g, 1 if y < 22 else 0)
	# Heavy carved crown cornice & corner pilasters
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:394")
	st.fill_timber_box(Vector3i(8, 52, 8), Vector3i(107, 56, 15), false, &"ebony_wood")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:395")
	for px: int in [8, 37, 74, 104]:
		st.fill_timber_box(Vector3i(px, 0, 11), Vector3i(px + 2, 54, 14), true, &"ebony_wood")

	# West Cutaway Wall (x=8..13, z=12..78, y=0..52)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:399")
	for y in range(0, 52):
		for z in range(12, 78):
			for x in range(8, 12):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))
			var is_rail := (y <= 2 or y == 21 or y == 50)
			st.put_g(12, y, z, &"ebony_wood" if is_rail else &"walnut", 0 if is_rail else 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:406")
	st.fill_timber_box(Vector3i(8, 52, 12), Vector3i(14, 55, 79), false, &"ebony_wood")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:407")
	st.fill_timber_box(Vector3i(8, 0, 76), Vector3i(13, 54, 79), true, &"ebony_wood")

	# ---- PIGEON-COOP WINDOW WITH HOMING PIGEONS (x=17..35, y=21..45, z=6..18) ----
	# Solid timber window casing & deep cantilevered coop sill
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:411")
	st.fill_timber_box(Vector3i(16, 20, 7), Vector3i(36, 22, 19), false, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:412")
	st.fill_timber_box(Vector3i(16, 44, 7), Vector3i(36, 46, 15), false, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:413")
	st.fill_timber_box(Vector3i(16, 20, 7), Vector3i(18, 46, 15), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:414")
	st.fill_timber_box(Vector3i(34, 20, 7), Vector3i(36, 46, 15), true, &"doak")
	# Leaded iron mullion lattice in upper half of window (6-connected to frame!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:416")
	st.fill_box_g(Vector3i(26, 22, 10), Vector3i(26, 44, 10), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:417")
	st.fill_box_g(Vector3i(18, 35, 10), Vector3i(34, 35, 10), &"iron", 0)
	# Twin angled dark-wood shutters folded open inside flanking the window
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:419")
	st.fill_box_g(Vector3i(14, 22, 13), Vector3i(16, 44, 16), &"walnut", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:420")
	st.fill_box_g(Vector3i(36, 22, 13), Vector3i(38, 44, 16), &"walnut", 1)
	# Wooden pigeon-coop roosting box dividers on the window sill (y=23..30)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:422")
	for rx: int in [19, 25, 33]:
		st.fill_box_g(Vector3i(rx, 23, 12), Vector3i(rx, 30, 18), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:424")
	st.fill_box_g(Vector3i(19, 30, 12), Vector3i(33, 30, 18), &"oak", 1)
	# Two perched homing messenger pigeons (6-connected to sill y=22 + tiny crimson cipher capsule!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:426")
	_build_homing_pigeon(st, 22, 23, 16, true)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:427")
	_build_homing_pigeon(st, 29, 23, 15, false)
	# Subtle moonlit window rim light
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:429")
	st.add_light(Vector3(st.wp(26, 36, 14)), &"MOON", 0.65, 6.0)

	# ---- FRAMED COURT INTRIGUE MAP WITH RED WHISPER-THREADS (x=42..71, y=24..46, z=12..14) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:432")
	st.fill_box_g(Vector3i(42, 24, 13), Vector3i(71, 46, 13), &"ebony_wood", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:433")
	st.fill_box_g(Vector3i(43, 25, 13), Vector3i(70, 45, 13), &"brass", 0)  # gilt inner frame trim
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:434")
	st.fill_box_g(Vector3i(44, 26, 13), Vector3i(69, 44, 13), &"scroll_aged", 0)
	# Subtle inked coastline, winding river & mountain ridges painted directly on aged parchment (z=13)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:436")
	for rx in range(45, 69):
		var ry := 34 + roundi(sin(float(rx - 45) * 0.26) * 3.0)
		st.put_g(rx, ry, 13, &"velvet_midnight", 1)  # inked river course
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:439")
	for mx: int in [48, 52, 62, 65]:
		st.put_g(mx, 41, 13, &"walnut", 2)
		st.put_g(mx + 1, 42, 13, &"walnut", 2)
		st.put_g(mx + 2, 41, 13, &"walnut", 2)
	# Corner brass compass rose in lower-left of map
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:444")
	st.put_g(46, 28, 13, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:445")
	st.put_g(47, 28, 13, &"brass", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:446")
	st.put_g(48, 28, 13, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:447")
	st.put_g(47, 27, 13, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:448")
	st.put_g(47, 29, 13, &"brass", 1)
	# Taut wax-crimson & gold intrigue web threads pinned across court nodes (z=14 -> 6-connected to z=13!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:450")
	st.line6_g(Vector3i(47, 31, 14), Vector3i(56, 40, 14), &"wax_crimson", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:451")
	st.line6_g(Vector3i(56, 40, 14), Vector3i(66, 33, 14), &"wax_crimson", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:452")
	st.line6_g(Vector3i(47, 31, 14), Vector3i(66, 33, 14), &"banner_gold", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:453")
	st.line6_g(Vector3i(56, 40, 14), Vector3i(58, 29, 14), &"wax_crimson", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:454")
	for pin: Vector3i in [Vector3i(47, 31, 14), Vector3i(56, 40, 14), Vector3i(66, 33, 14), Vector3i(58, 29, 14)]:
		st.put_g(pin.x, pin.y, pin.z, &"gold", 2)

	# ---- SECRET AJAR WALL PANEL & HIDDEN SPY ALCOVE (x=76..99, y=0..44, z=8..28) ----
	# Solid back wall of hidden stone recess (z=8..9) + hidden iron strongbox + hooded cloak inside!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:459")
	for y in range(0, 44):
		for x in range(77, 99):
			st.put_g(x, y, 8, &"dstone", 2)
			st.put_g(x, y, 9, &"obsidian", 1)
	# Hidden iron coffer on alcove floor (x=82..93, y=0..9, z=10..15)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:464")
	st.fill_box_g(Vector3i(82, 0, 10), Vector3i(93, 8, 15), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:465")
	st.fill_box_g(Vector3i(82, 3, 15), Vector3i(93, 3, 15), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:466")
	st.fill_box_g(Vector3i(87, 4, 15), Vector3i(88, 6, 15), &"gold", 1)
	# Secret dagger & black-cloak hanging on iron peg inside recess (y=18..36)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:468")
	st.fill_box_g(Vector3i(89, 34, 10), Vector3i(89, 34, 12), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:469")
	st.fill_box_g(Vector3i(86, 18, 10), Vector3i(92, 34, 11), &"cloak_shadow", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:470")
	st.fill_box_g(Vector3i(87, 34, 10), Vector3i(91, 38, 11), &"cloak_shadow", 1)  # hood
	# Glowing brass spy bullseye lantern resting on hidden coffer
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:472")
	st.fill_box_g(Vector3i(84, 9, 12), Vector3i(86, 12, 14), &"brass", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:473")
	st.put_g(85, 10, 14, &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:474")
	st.put_g(85, 11, 14, &"lantern_warm", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:475")
	st.add_light(Vector3(st.wp(85, 12, 17)), &"LAMP", 1.15, 5.5)

	# Hinged walnut secret wall panel swung AJAR into room from hinge at x=77, z=13 -> (x=90, z=26)!
	# Grounded continuously at y=0 AND hinged to pilaster at x=77!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:479")
	for step in range(0, 16):
		var px := 77 + step
		var pz := 13 + (step * 11) / 15
		for y in range(0, 42):
			var is_frame := (y <= 2 or y >= 40 or step <= 1 or step >= 14 or y == 20)
			st.put_g(px, y, pz, &"ebony_wood" if is_frame else &"walnut", 0 if is_frame else 1)
			st.put_g(px, y, pz + 1, &"walnut", 2 if is_frame else 0)
			# Ensure diagonal step is strictly 6-connected!
			if step > 0:
				var prev_z := 13 + ((step - 1) * 11) / 15
				if pz != prev_z:
					st.put_g(px, y, prev_z, &"walnut", 0)
	# Hidden brass shelf brackets on the back face of the swung-open secret door
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:492")
	st.fill_box_g(Vector3i(83, 15, 19), Vector3i(87, 16, 20), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:493")
	st.fill_box_g(Vector3i(84, 17, 19), Vector3i(86, 20, 20), &"parchment", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:494")
	st.put_g(85, 18, 20, &"wax_crimson", 1)

	# ---- WAX-SEALED DOSSIER ARCHIVE SHELF (West Wall x=13..23, z=20..66, y=0..46) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:497")
	st.fill_timber_box(Vector3i(13, 0, 20), Vector3i(23, 46, 21), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:498")
	st.fill_timber_box(Vector3i(13, 0, 65), Vector3i(23, 46, 66), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:499")
	st.fill_timber_box(Vector3i(13, 0, 42), Vector3i(23, 46, 43), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:500")
	st.fill_box_g(Vector3i(13, 0, 20), Vector3i(14, 46, 66), &"walnut", 2)  # solid backing
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:501")
	for sy: int in [1, 10, 19, 28, 37, 45]:
		st.fill_timber_box(Vector3i(13, sy, 20), Vector3i(23, sy + 1, 66), false, &"walnut")
	# Populate pigeonhole tiers with leather cipher books, parchment scroll bundles & crimson wax seals!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:504")
	var shelf_ys := [12, 21, 30, 39]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:505")
	for si in shelf_ys.size():
		var by: int = shelf_ys[si]
		for slot_z in range(23, 63, 6):
			if slot_z >= 41 and slot_z <= 44:
				continue
			var kind := (si * 7 + slot_z) % 3
			if kind == 0:
				# Upright leather cipher codices
				for bz in range(slot_z, slot_z + 4):
					var bh := 5 + ((bz + si) % 3)
					st.fill_box_g(Vector3i(15, by, bz), Vector3i(21, by + bh, bz), &"book_leather", (bz + si) % 4)
					st.put_g(22, by + bh - 2, bz, &"gold", 1)  # gilt spine band
			elif kind == 1:
				# Stacked parchment dossiers with vivid crimson wax seals facing out!
				st.fill_box_g(Vector3i(15, by, slot_z), Vector3i(22, by + 2, slot_z + 4), &"parchment", 0)
				st.fill_box_g(Vector3i(15, by + 3, slot_z + 1), Vector3i(21, by + 4, slot_z + 4), &"scroll_aged", 0)
				st.put_g(22, by + 1, slot_z + 2, &"wax_crimson", 1)
				st.put_g(21, by + 4, slot_z + 2, &"wax_crimson", 0)
			else:
				# Bound scroll cubby with brass cipher tube
				st.fill_box_g(Vector3i(15, by, slot_z), Vector3i(22, by + 1, slot_z + 1), &"parchment", 1)
				st.fill_box_g(Vector3i(15, by, slot_z + 2), Vector3i(22, by + 1, slot_z + 3), &"brass", 1)
				st.fill_box_g(Vector3i(15, by + 2, slot_z + 1), Vector3i(22, by + 3, slot_z + 2), &"scroll_aged", 0)
				st.put_g(22, by + 2, slot_z + 1, &"wax_crimson", 1)

	# ---- HERO CENTERPIECE: SPYMASTER'S BRASS CIPHER WHEEL DESK (x=38..74, z=36..58, y=0..18) ----
	# Solid carved walnut pedestal drawer cabinets on left & right (grounded cleanly to y=0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:532")
	st.fill_box_g(Vector3i(39, 0, 38), Vector3i(48, 13, 56), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:533")
	st.fill_box_g(Vector3i(64, 0, 38), Vector3i(73, 13, 56), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:534")
	st.fill_box_g(Vector3i(48, 4, 38), Vector3i(64, 13, 41), &"ebony_wood", 0)  # modesty apron
	# Brass drawer pulls on front faces
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:536")
	for dy: int in [4, 9]:
		st.fill_box_g(Vector3i(42, dy, 57), Vector3i(45, dy, 57), &"brass", 1)
		st.fill_box_g(Vector3i(67, dy, 57), Vector3i(70, dy, 57), &"brass", 1)
	# Heavy overhanging polished desk tabletop (y=14..15)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:540")
	st.fill_box_g(Vector3i(37, 14, 36), Vector3i(75, 15, 58), &"ebony_wood", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:541")
	st.fill_box_g(Vector3i(38, 15, 37), Vector3i(74, 15, 57), &"walnut", 1)
	# Matte midnight-velvet desk blotter cloth (STYLE_RULES §3.4)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:543")
	st.fill_box_g(Vector3i(43, 16, 40), Vector3i(69, 16, 54), &"velvet_midnight", 0)

	# Concentric Brass Cipher Wheel mounted prominently in center of desk (cx=56, cz=47, y=17..20)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:546")
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d2 := dx * dx + dz * dz
			if d2 <= 36:
				# Outer notched brass cipher ring (radius 5..6)
				if d2 >= 24:
					var notch := ((dx + dz) & 1) == 0
					st.put_g(56 + dx, 17, 47 + dz, &"brass" if notch else &"gold", 1 if notch else 0)
				elif d2 >= 12:
					# Middle dark obsidian/iron rotor ring
					st.put_g(56 + dx, 17, 47 + dz, &"obsidian", 1)
					if (dx == 0 or dz == 0):
						st.put_g(56 + dx, 18, 47 + dz, &"gold", 2)
				else:
					# Inner rotating golden wheel hub
					st.put_g(56 + dx, 17, 47 + dz, &"gold", 1)
					st.put_g(56 + dx, 18, 47 + dz, &"brass", 2)
	# Raised brass central spindle & pointer needle
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:564")
	st.fill_box_g(Vector3i(56, 18, 47), Vector3i(56, 20, 47), &"gold", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:565")
	st.fill_box_g(Vector3i(57, 19, 47), Vector3i(61, 19, 47), &"brass", 2)

	# Unrolled Wax-Sealed Blackmail Dossier on left of desk (x=39..47, z=43..54)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:568")
	st.fill_box_g(Vector3i(39, 16, 43), Vector3i(47, 16, 54), &"parchment", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:569")
	st.fill_box_g(Vector3i(41, 17, 45), Vector3i(45, 17, 45), &"ebony_wood", 0)  # ink cipher lines
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:570")
	st.fill_box_g(Vector3i(41, 17, 48), Vector3i(44, 17, 48), &"ebony_wood", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:571")
	st.fill_box_g(Vector3i(42, 17, 51), Vector3i(44, 17, 52), &"wax_crimson", 1)  # bold crimson wax seal!
	# Brass inkwell & white feather quill
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:573")
	st.fill_box_g(Vector3i(47, 16, 41), Vector3i(48, 18, 42), &"brass", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:574")
	st.line6_g(Vector3i(48, 18, 42), Vector3i(50, 23, 40), &"pigeon_feather", 1)

	# Tall 3-Branch Glowing Brass Candelabra on right of desk (x=68, z=43, y=16..31)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:577")
	_build_brass_candelabra(st, 68, 16, 43)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:578")
	st.add_light(Vector3(st.wp(68, 30, 44)), &"LAMP", 2.4, 9.5)

	# High-Backed Crimson-Velvet Spymaster Armchair tucked in front-right (x=51..61, z=61..70)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:581")
	st.fill_box_g(Vector3i(51, 0, 61), Vector3i(52, 8, 62), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:582")
	st.fill_box_g(Vector3i(60, 0, 61), Vector3i(61, 8, 62), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:583")
	st.fill_box_g(Vector3i(51, 0, 69), Vector3i(52, 22, 70), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:584")
	st.fill_box_g(Vector3i(60, 0, 69), Vector3i(61, 22, 70), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:585")
	st.fill_box_g(Vector3i(51, 8, 61), Vector3i(61, 9, 70), &"walnut", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:586")
	st.fill_box_g(Vector3i(52, 10, 62), Vector3i(60, 10, 69), &"velvet_crimson", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:587")
	st.fill_box_g(Vector3i(52, 10, 69), Vector3i(60, 21, 70), &"velvet_crimson", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:588")
	st.fill_box_g(Vector3i(51, 22, 69), Vector3i(61, 23, 70), &"ebony_wood", 0)

	# Small floor brazier / waste-charcoal bucket for burning cipher slips (x=90..96, z=54..60)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:591")
	st.fill_box_g(Vector3i(91, 0, 55), Vector3i(95, 7, 59), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:592")
	st.fill_box_g(Vector3i(92, 6, 56), Vector3i(94, 7, 58), &"char", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:593")
	st.put_g(93, 8, 57, &"brazier_ember", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:594")
	st.add_light(Vector3(st.wp(93, 11, 57)), &"FIRE", 1.2, 6.0)

	# Anchors & Metadata
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:597")
	st.door_world_pos = st.wp(58, 0, 88)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:598")
	st.walk_start_world = st.wp(58, 0, 86)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:599")
	st.walk_target_world = st.wp(58, 0, 66)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:600")
	st.walk_waypoints_world = [st.wp(58, 0, 82), st.wp(58, 0, 72)]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:601")
	st.anchors = {
		"cipher_desk": st.wp(56, 17, 47),
		"pigeon_coop": st.wp(26, 23, 16),
		"secret_panel": st.wp(85, 10, 14),
		"dossier_shelf": st.wp(18, 22, 42),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_secret_cipher_study:607")
	st.interactables = [
		{"id": "brass_cipher_wheel", "kind": "cipher_desk", "world_pos": st.wp(56, 17, 47), "stand_pos": st.wp(56, 0, 62)},
		{"id": "pigeon_dispatch_coop", "kind": "messenger", "world_pos": st.wp(26, 23, 16), "stand_pos": st.wp(26, 0, 24)},
		{"id": "secret_wall_vault", "kind": "hidden_cache", "world_pos": st.wp(86, 8, 14), "stand_pos": st.wp(86, 0, 26)},
	]


# ===================================================================== 2. whispering_dead_drop_alley

static func _build_whispering_dead_drop_alley(st: _IntBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"wet_cobble")
	# Rain-slicked midnight cobblestones with a recessed center stone drain gutter
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:619")
	for z in range(6, 90):
		for x in range(8, 108):
			var in_gutter := (x >= 56 and x <= 59)
			var p := st.wp(x, -1, z)
			if in_gutter:
				st.put_w(p, st.pal.pick(&"dstone", x, 0, z))
			else:
				var seam := (posmod(x + (z / 4) * 2, 5) == 0 or posmod(z, 4) == 0)
				if seam:
					st.put_w(p, st.pal.groups[&"mortar"][0])
				else:
					st.put_w(p, st.pal.pick(&"wet_cobble", x / 3, 1, z / 3))
	# Damp alley moss tufts tucked tightly against masonry foundations (0 floaters!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:632")
	for mz: int in [14, 24, 48, 66, 78]:
		st.fill_box_g(Vector3i(33, 0, mz), Vector3i(35, 1, mz + 3), &"ivy_moss", 0)
		st.fill_box_g(Vector3i(80, 0, mz + 2), Vector3i(82, 1, mz + 5), &"ivy_moss", 1)

	# ---- WEST TAVERN REAR WALL (x=10..32, z=8..86, y=0..56) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:637")
	for y in range(0, 32):
		for z in range(8, 86):
			for x in range(10, 33):
				# Carve recessed shuttered tavern backdoor opening (z=52..68, y=0..25, x=28..32)
				if z >= 52 and z <= 68 and y < 25 and x >= 28:
					continue
				# Carve upper shuttered tavern window (z=20..34, y=14..26, x=28..32)
				if z >= 20 and z <= 34 and y >= 14 and y <= 26 and x >= 28:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))
	# Half-timbered jettied upper storey above stone base (y=32..56)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:649")
	for y in range(32, 54):
		for z in range(8, 86):
			for x in range(10, 35):
				var is_beam := (y == 32 or y == 33 or y == 52 or y == 53 or posmod(z, 14) <= 1 or x == 34 and posmod(z, 14) <= 1)
				if x >= 33 and not is_beam:
					st.put_g(x, y, z, &"plast", 1 if ((y + z) % 5 == 0) else 0)
				elif is_beam:
					st.put_g(x, y, z, &"doak", 0)
				else:
					st.put_g(x, y, z, &"dstone", 1)
	# Sloped dark slate eaves on West building
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:660")
	for dy in range(0, 8):
		st.fill_box_g(Vector3i(10, 54 + dy, 8), Vector3i(37 - dy * 2, 54 + dy, 86), &"slate", dy % 2)

	# ---- SHUTTERED TAVERN BACKDOOR WITH SPEAKEASY PEEP-SLIT (x=27..33, z=52..68, y=0..25) ----
	# Heavy arched stone door frame
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:665")
	st.fill_box_g(Vector3i(28, 25, 50), Vector3i(33, 27, 70), &"ashlar", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:666")
	st.fill_box_g(Vector3i(28, 0, 50), Vector3i(33, 26, 51), &"ashlar", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:667")
	st.fill_box_g(Vector3i(28, 0, 69), Vector3i(33, 26, 70), &"ashlar", 0)
	# Thick iron-strapped oak tavern backdoor
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:669")
	st.fill_timber_box(Vector3i(27, 0, 52), Vector3i(29, 24, 68), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:670")
	for hy: int in [5, 19]:
		st.fill_box_g(Vector3i(30, hy, 52), Vector3i(30, hy + 1, 68), &"iron", 0)
	# Brass door ring & glowing eye-level speakeasy peep-slit (y=15..16, z=58..62)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:673")
	st.fill_box_g(Vector3i(30, 11, 64), Vector3i(30, 12, 65), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:674")
	st.fill_box_g(Vector3i(28, 15, 58), Vector3i(29, 16, 62), &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:675")
	st.put_g(30, 15, 60, &"iron", 1)  # vertical peep bar!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:676")
	st.put_g(30, 16, 60, &"iron", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:677")
	st.add_light(Vector3(st.wp(34, 16, 60)), &"LAMP", 0.85, 5.5)

	# Shuttered tavern alley window (z=20..34, y=14..26) with barred dark shutters + warm crack
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:680")
	st.fill_box_g(Vector3i(27, 14, 20), Vector3i(28, 26, 34), &"lantern_warm", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:681")
	st.fill_timber_box(Vector3i(29, 14, 20), Vector3i(30, 26, 26), true, &"walnut")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:682")
	st.fill_timber_box(Vector3i(29, 14, 28), Vector3i(30, 26, 34), true, &"walnut")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:683")
	st.fill_box_g(Vector3i(31, 19, 20), Vector3i(31, 20, 34), &"iron", 0)  # iron shutter bar

	# ---- EAST TENEMENT WALL WITH LOOSE-BRICK DEAD-DROP NICHE (x=83..106, z=8..86) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:686")
	for y in range(0, 52):
		for z in range(8, 86):
			for x in range(83, 106):
				# Brick infill patch around the dead-drop (z=48..70, y=6..28, x=83..86)
				if z >= 48 and z <= 70 and y >= 6 and y <= 28 and x <= 86:
					# Hollow out the dead-drop niche cavity (z=55..62, y=12..18, x=83..85)
					if z >= 55 and z <= 62 and y >= 12 and y <= 18 and x <= 85:
						continue
					var pb := st.wp(x, y, z)
					st.put_w(pb, Masonry.brick(st.pal, pb.x, pb.y, pb.z, &"brick"))
				else:
					var p := st.wp(x, y, z)
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar" if y > 28 else &"dstone"))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:699")
	for dy in range(0, 7):
		st.fill_box_g(Vector3i(81 + dy * 2, 52 + dy, 8), Vector3i(106, 52 + dy, 86), &"slate", dy % 2)

	# ---- LOOSE-BRICK DEAD-DROP NICHE & HIDDEN CIPHER CYLINDER (x=81..86, y=11..19, z=54..63) ----
	# Back wall of cavity is solid brick at x=86; build projecting stone sill ledge below (y=10..11)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:704")
	st.fill_box_g(Vector3i(81, 10, 54), Vector3i(85, 11, 63), &"dstone", 1)
	# Two loose stretcher bricks pulled halfway out onto the sill!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:706")
	st.fill_box_g(Vector3i(79, 12, 55), Vector3i(82, 13, 58), &"brick", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:707")
	st.fill_box_g(Vector3i(80, 12, 60), Vector3i(83, 13, 62), &"brick", 0)
	# Hidden wax-sealed parchment cipher cylinder + leather spy pouch nestled inside niche!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:709")
	st.fill_box_g(Vector3i(83, 12, 56), Vector3i(85, 14, 61), &"parchment", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:710")
	st.fill_box_g(Vector3i(82, 13, 58), Vector3i(84, 14, 59), &"wax_crimson", 1)  # glowing-bright red wax seal
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:711")
	st.fill_box_g(Vector3i(83, 15, 56), Vector3i(85, 16, 58), &"book_leather", 0)
	# Secret thieves'/spies' chalk guild mark etched right on the brickwork beside the dead-drop!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:713")
	st.put_g(82, 17, 52, &"parchment", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:714")
	st.put_g(82, 18, 51, &"parchment", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:715")
	st.put_g(82, 18, 53, &"parchment", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:716")
	st.put_g(82, 19, 52, &"parchment", 2)
	# Subtle warm rim bounce on the dead-drop niche so the player's eye catches the hidden seal!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:718")
	st.add_light(Vector3(st.wp(77, 15, 58)), &"LAMP", 0.95, 5.2)

	# ---- MONUMENTAL VAULTED STONE BACK-ALLEY ARCHWAY & BRIDGE (x=31..85, z=24..44, y=0..60) ----
	# Stout ashlar arch piers on both sides of alley throat
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:722")
	for y in range(0, 30):
		for z in range(24, 44):
			for x in range(31, 39):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
			for x in range(77, 85):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Vaulted voussoir semicircular stone arch spanning x=31..85, arch center=(58, 28), inner radius=19
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:731")
	for y in range(26, 52):
		for z in range(24, 44):
			for x in range(31, 85):
				var dx := float(x - 58)
				var dy := float(y - 28)
				var dist := sqrt(dx * dx + dy * dy)
				if dy >= 0.0 and dist < 19.0:
					continue
				if dy < 0.0 and x >= 39 and x <= 76:
					continue
				var p := st.wp(x, y, z)
				if dist >= 19.0 and dist <= 23.0 and dy >= 0.0:
					var ang := atan2(dy, dx)
					st.put_w(p, Masonry.voussoir(st.pal, ang, dist - 19.0))
				else:
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))
	# Overhead timber-framed covered bridge gallery spanning the alley (y=52..62)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:748")
	st.fill_timber_box(Vector3i(31, 51, 22), Vector3i(85, 53, 46), false, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:749")
	st.fill_box_g(Vector3i(32, 54, 23), Vector3i(84, 60, 45), &"plast", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:750")
	for bx in range(32, 85, 10):
		st.fill_timber_box(Vector3i(bx, 53, 22), Vector3i(bx + 1, 61, 46), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:752")
	st.fill_box_g(Vector3i(31, 61, 21), Vector3i(85, 63, 47), &"slate", 0)
	# Matte crimson tavern pennant hanging from iron bracket on archway keystone (STYLE_RULES §3.4)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:754")
	st.fill_box_g(Vector3i(57, 48, 44), Vector3i(59, 49, 49), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:755")
	for py in range(39, 48):
		var half_w := 3 if py >= 43 else maxi(0, (py - 39))
		for dx in range(-half_w, half_w + 1):
			var border := (absi(dx) == half_w or py == 47)
			st.put_g(58 + dx, py, 48, &"banner_gold" if border else &"velvet_crimson", 0)

	# ---- DIM WROUGHT-IRON WALL SCONCE LANTERN (West Arch Pier x=38..45, y=24..34, z=44) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:762")
	st.fill_box_g(Vector3i(38, 27, 44), Vector3i(44, 28, 44), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:763")
	st.line6_g(Vector3i(38, 22, 44), Vector3i(42, 27, 44), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:764")
	st.fill_box_g(Vector3i(43, 24, 43), Vector3i(45, 27, 45), &"iron", 1)
	# Warm flickering lantern glass core inside iron cage
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:766")
	st.put_g(44, 25, 44, &"candle_flame", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:767")
	st.put_g(44, 26, 44, &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:768")
	st.put_g(44, 25, 45, &"lantern_warm", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:769")
	st.put_g(45, 25, 44, &"lantern_warm", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:770")
	st.add_light(Vector3(st.wp(46, 25, 46)), &"LAMP", 2.6, 11.5)

	# ---- SHADOWED ALLEY COVER PROPS: STACKED BARRELS, CRATES & BACK-ALLEY GATE ----
	# Stacked oak tavern casks & supply crate by West wall (x=33..41, z=70..83)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:774")
	_build_alley_barrel(st, 37, 0, 74)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:775")
	_build_alley_barrel(st, 37, 0, 81)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:776")
	st.fill_box_g(Vector3i(33, 0, 62), Vector3i(40, 7, 68), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:777")
	st.fill_box_g(Vector3i(33, 0, 62), Vector3i(40, 0, 68), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:778")
	st.fill_box_g(Vector3i(33, 7, 62), Vector3i(40, 7, 68), &"doak", 0)
	# Barred iron-grate distant end-of-alley exit gate at back (z=10..11, x=34..82)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:780")
	for gx in range(36, 81, 4):
		st.fill_box_g(Vector3i(gx, 0, 10), Vector3i(gx, 32, 10), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:782")
	for gy: int in [4, 16, 28]:
		st.fill_box_g(Vector3i(33, gy, 10), Vector3i(83, gy + 1, 10), &"iron", 1)

	# Anchors & Metadata
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:786")
	st.door_world_pos = st.wp(58, 0, 88)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:787")
	st.walk_start_world = st.wp(58, 0, 86)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:788")
	st.walk_target_world = st.wp(58, 0, 34)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:789")
	st.walk_waypoints_world = [st.wp(58, 0, 80), st.wp(58, 0, 58), st.wp(58, 0, 34)]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:790")
	st.anchors = {
		"dead_drop_niche": st.wp(83, 13, 58),
		"tavern_backdoor": st.wp(31, 10, 60),
		"wall_sconce": st.wp(44, 25, 44),
		"alley_archway": st.wp(58, 28, 34),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_whispering_dead_drop_alley:796")
	st.interactables = [
		{"id": "loose_brick_dead_drop", "kind": "dead_drop", "world_pos": st.wp(83, 13, 58), "stand_pos": st.wp(76, 0, 58)},
		{"id": "shuttered_tavern_door", "kind": "backdoor", "world_pos": st.wp(30, 14, 60), "stand_pos": st.wp(36, 0, 60)},
	]


# ===================================================================== 3. masked_conclave_cellar

static func _build_masked_conclave_cellar(st: _IntBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"slate_flag")
	# Concentric stone undercroft floor with inlaid obsidian & brass ritual ring around cx=60, cz=52
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:807")
	for z in range(6, 94):
		for x in range(6, 114):
			var dx := x - 60
			var dz := z - 52
			var d2 := dx * dx + dz * dz
			var p := st.wp(x, -1, z)
			if d2 >= 620 and d2 <= 690:
				st.put_w(p, st.pal.groups[&"brass"][1])  # outer ceremonial brass ring
			elif d2 >= 380 and d2 <= 430:
				st.put_w(p, st.pal.groups[&"velvet_crimson"][0])  # crimson ring inlay
			elif d2 < 620:
				st.put_w(p, st.pal.pick(&"obsidian" if ((dx + dz) % 6 == 0) else &"slate_flag", x / 4, 0, z / 4))
			else:
				st.put_w(p, st.pal.pick(&"dstone", x / 5, 1, z / 5))

	# ---- VAULTED STONE UNDERCROFT WALLS & RIBBED ARCHES (Back z=8..14, West x=8..14) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:823")
	for y in range(0, 56):
		for z in range(8, 14):
			for x in range(8, 112):
				# Carve 3 deep arched gothic banner alcoves into back wall (z=11..13)
				var in_alcove := false
				for acx: int in [30, 60, 90]:
					var adx := x - acx
					if absi(adx) <= 8 and y >= 4 and y <= 44:
						if y <= 34 or (adx * adx + (y - 34) * (y - 34) <= 64):
							in_alcove = true
				if in_alcove and z >= 11:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))

	# West cutaway vaulted stone wall (x=8..14, z=14..82) with central banner alcove
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:839")
	for y in range(0, 54):
		for z in range(14, 82):
			for x in range(8, 14):
				var adz := z - 50
				var in_walc := absi(adz) <= 8 and y >= 4 and y <= 42 and (y <= 32 or (adz * adz + (y - 32) * (y - 32) <= 64))
				if in_walc and x >= 11:
					continue
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"dstone"))

	# Heavy carved vaulted stone pilasters & springing ceiling vault ribs (y=0..62)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:850")
	for px: int in [14, 44, 76, 106]:
		st.fill_box_g(Vector3i(px - 2, 0, 12), Vector3i(px + 2, 56, 17), &"ashlar", 1)
		st.fill_box_g(Vector3i(px - 3, 0, 12), Vector3i(px + 3, 3, 18), &"dstone", 0)  # plinth
		st.fill_box_g(Vector3i(px - 3, 48, 12), Vector3i(px + 3, 50, 19), &"ashlar", 0)  # capital
		# Overhead springing stone vault ribs projecting forward into the cellar ceiling!
		for step in range(0, 18):
			var ry := mini(65, 50 + int(sqrt(float(step) * 12.0)))
			var rz := 17 + step
			st.fill_box_g(Vector3i(px - 1, ry, rz), Vector3i(px + 1, ry + 2, rz + 1), &"ashlar", 2)
	# Sweeping stone cornice rib across top of back & west walls
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:860")
	st.fill_box_g(Vector3i(8, 56, 8), Vector3i(112, 60, 18), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:861")
	st.fill_box_g(Vector3i(8, 54, 14), Vector3i(18, 58, 82), &"dstone", 0)

	# ---- HOODED CRIMSON SECRET-SOCIETY BANNERS IN ALCOVES (STYLE_RULES §3.4: MATTE, SWAY=0) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:864")
	for acx: int in [30, 60, 90]:
		_build_conclave_banner_back(st, acx, 42, 12)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:866")
	_build_conclave_banner_west(st, 12, 40, 50)
	# Two hooded secret-society crimson/shadow robe stands flanking center alcove (x=47 & x=73, z=20)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:868")
	_build_hooded_robe_stand(st, 48, 0, 21)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:869")
	_build_hooded_robe_stand(st, 72, 0, 21)

	# ---- HERO CENTERPIECE: CIRCULAR OBSIDIAN OATH-TABLE (cx=60, cz=52, y=0..16, radius=17) ----
	# Solid carved octagonal stone pedestal grounded directly on floor y=0..12
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:873")
	for y in range(0, 13):
		var pr := 10 if y <= 2 else (7 if y <= 10 else 11)
		for dz in range(-pr, pr + 1):
			for dx in range(-pr, pr + 1):
				if dx * dx + dz * dz <= pr * pr:
					st.put_g(60 + dx, y, 52 + dz, &"dstone" if y <= 2 else &"obsidian", 0 if (dx + dz + y) % 3 != 0 else 1)
	# Thick circular polished obsidian tabletop (y=13..15, radius=17) with inlaid gold/crimson cipher rim!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:880")
	for y in range(13, 16):
		var tr := 16 if y == 13 else 17
		for dz in range(-tr, tr + 1):
			for dx in range(-tr, tr + 1):
				var d2 := dx * dx + dz * dz
				if d2 > tr * tr:
					continue
				if y == 15 and d2 >= 245 and d2 <= 289:
					# Gleaming gold/brass engraved outer rim ring
					st.put_g(60 + dx, y, 52 + dz, &"gold" if ((dx + dz) % 2 == 0) else &"brass", 1)
				elif y == 15 and d2 >= 80 and d2 <= 105:
					# Inner crimson oath circle inlay
					st.put_g(60 + dx, y, 52 + dz, &"wax_crimson", 0)
				else:
					st.put_g(60 + dx, y, 52 + dz, &"obsidian", 1 if y == 15 else 0)

	# Central Obsidian & Gold Oath Chalice + Wax-Sealed Lodge Charter on center of table
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:897")
	st.fill_box_g(Vector3i(58, 16, 50), Vector3i(62, 16, 54), &"velvet_crimson", 0)  # matte altar cloth
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:898")
	st.fill_box_g(Vector3i(59, 17, 51), Vector3i(61, 18, 53), &"gold", 0)  # chalice base
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:899")
	st.put_g(60, 19, 52, &"gold", 1)  # stem
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:900")
	st.fill_box_g(Vector3i(59, 20, 51), Vector3i(61, 22, 53), &"gold", 2)  # cup
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:901")
	st.put_g(60, 22, 52, &"wax_crimson", 1)  # oath wine inside cup

	# 6 Gilded Masquerade Masks arranged ceremonially on crimson velvet pads around the table perimeter!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:904")
	var mask_angles := [0.0, PI / 3.0, 2.0 * PI / 3.0, PI, 4.0 * PI / 3.0, 5.0 * PI / 3.0]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:905")
	for mi in mask_angles.size():
		var ang: float = mask_angles[mi]
		var mx := 60 + roundi(cos(ang) * 12.0)
		var mz := 52 + roundi(sin(ang) * 12.0)
		_build_gilded_mask_on_table(st, mx, 16, mz)
		# Matching carved dark-oak high-backed conclave seat outside the table ring!
		var cx := 60 + roundi(cos(ang) * 24.0)
		var cz := 52 + roundi(sin(ang) * 24.0)
		if cx >= 20 and cx <= 102 and cz >= 22 and cz <= 84:
			_build_conclave_seat(st, cx, 0, cz, ang)

	# ---- 4 TALL WROUGHT-IRON FLOOR BRAZIERS WITH ROARING EMBERS ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:917")
	var brazier_pts := [
		Vector3i(26, 0, 26),
		Vector3i(94, 0, 26),
		Vector3i(26, 0, 76),
		Vector3i(94, 0, 76),
	]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:923")
	for bp: Vector3i in brazier_pts:
		_build_tall_floor_brazier(st, bp.x, bp.y, bp.z)
		st.add_light(Vector3(st.wp(bp.x, 30, bp.z)), &"FIRE", 2.35, 11.5)

	# Anchors & Metadata
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:928")
	st.door_world_pos = st.wp(60, 0, 92)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:929")
	st.walk_start_world = st.wp(60, 0, 90)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:930")
	st.walk_target_world = st.wp(60, 0, 72)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:931")
	st.walk_waypoints_world = [st.wp(60, 0, 86), st.wp(60, 0, 74)]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:932")
	st.anchors = {
		"oath_table": st.wp(60, 16, 52),
		"center_banner": st.wp(60, 28, 12),
		"brazier_nw": st.wp(26, 26, 26),
		"brazier_ne": st.wp(94, 26, 26),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_masked_conclave_cellar:938")
	st.interactables = [
		{"id": "obsidian_oath_table", "kind": "conclave_oath", "world_pos": st.wp(60, 16, 52), "stand_pos": st.wp(60, 0, 74)},
		{"id": "gilded_mask_altar", "kind": "secret_society", "world_pos": st.wp(60, 20, 52), "stand_pos": st.wp(46, 0, 68)},
	]


# ===================================================================== 4. royal_chancery_vault

static func _build_royal_chancery_vault(st: _IntBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"slate_flag")
	# Checkerboard imperial chancery floor tiles
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:949")
	for z in range(6, 90):
		for x in range(6, 110):
			var chk := ((x / 6) + (z / 6)) % 2 == 0
			var p := st.wp(x, -1, z)
			st.put_w(p, st.pal.pick(&"ashlar" if chk else &"slate_flag", x / 6, 0, z / 6))
	# Matte crimson & gold chancery carpet runner leading to strongbox & seal press (STYLE_RULES §3.4)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:955")
	for z in range(28, 86):
		for x in range(48, 68):
			var border := (x <= 50 or x >= 65 or z == 28 or z == 85)
			st.put_g(x, 0, z, &"banner_gold" if border else &"velvet_crimson", 0)

	# ---- HEAVY ASHLAR ARCHIVE VAULT WALLS (Back z=8..13, West x=8..13) ----
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:961")
	for y in range(0, 58):
		for z in range(8, 13):
			for x in range(8, 108):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:966")
	for y in range(0, 56):
		for z in range(13, 82):
			for x in range(8, 13):
				var p := st.wp(x, y, z)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Riveted wrought-iron vault reinforcement bands & corner stone piers
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:972")
	for y_band: int in [0, 24, 54]:
		st.fill_box_g(Vector3i(8, y_band, 12), Vector3i(107, y_band + 1, 14), &"iron", 0)
		st.fill_box_g(Vector3i(12, y_band, 13), Vector3i(14, y_band + 1, 82), &"iron", 0)

	# ---- BARRED IRON-GRATE ARCHIVE PARTITION & PORTCULLIS GATE (East Side x=94..104, z=14..78) ----
	# Framing stone arch piers + heavy wrought-iron barred vault partition & locked grate door!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:978")
	st.fill_box_g(Vector3i(96, 0, 14), Vector3i(105, 56, 22), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:979")
	st.fill_box_g(Vector3i(96, 0, 72), Vector3i(105, 56, 80), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:980")
	st.fill_box_g(Vector3i(96, 48, 14), Vector3i(105, 56, 80), &"dstone", 1)
	# Vertical forged iron grate bars spanning z=22..72, y=0..48 (6-connected top & bottom!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:982")
	for gz in range(25, 70, 4):
		st.fill_box_g(Vector3i(100, 0, gz), Vector3i(101, 48, gz), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:984")
	for gy: int in [6, 18, 30, 42]:
		st.fill_box_g(Vector3i(99, gy, 22), Vector3i(102, gy + 1, 72), &"iron", 1)
	# Ornate brass vault lockplate & keyhole on the iron grate gate
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:987")
	st.fill_box_g(Vector3i(98, 20, 46), Vector3i(102, 26, 51), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:988")
	st.fill_box_g(Vector3i(98, 22, 48), Vector3i(98, 24, 49), &"obsidian", 0)

	# ---- TOWERING TREATY SCROLL RACKS & LEANING LADDER (Back z=14..24, West x=14..24) ----
	# Back towering scroll archive rack (x=18..90, z=14..24, y=0..50)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:992")
	for ux: int in [18, 42, 66, 89]:
		st.fill_timber_box(Vector3i(ux, 0, 14), Vector3i(ux + 1, 51, 24), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:994")
	for sy: int in [1, 11, 21, 31, 41, 50]:
		st.fill_timber_box(Vector3i(18, sy, 14), Vector3i(90, sy + 1, 24), false, &"walnut")
		# Brass shelf index strip
		st.fill_box_g(Vector3i(19, sy, 25), Vector3i(89, sy, 25), &"brass", 0)
	# Populate all 4 upper bays with rows of rolled treaty scrolls + crimson & gold wax ribbon seals!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:999")
	for bay_y: int in [13, 23, 33, 43]:
		for sx in range(21, 88, 3):
			if (sx >= 41 and sx <= 44) or (sx >= 65 and sx <= 68):
				continue
			var g_scroll: StringName = &"parchment" if ((sx + bay_y) % 2 == 0) else &"scroll_aged"
			st.fill_box_g(Vector3i(sx, bay_y, 15), Vector3i(sx + 1, bay_y + 1, 24), g_scroll, 0)
			st.fill_box_g(Vector3i(sx, bay_y + 2, 16), Vector3i(sx + 1, bay_y + 3, 23), &"scroll_aged" if g_scroll == &"parchment" else &"parchment", 1)
			if (sx + bay_y) % 5 == 0:
				st.put_g(sx, bay_y, 24, &"wax_crimson", 1)
			elif (sx + bay_y) % 7 == 0:
				st.put_g(sx, bay_y + 2, 23, &"gold", 1)
	# Leaning dark-oak archive ladder grounded at z=32 -> resting cleanly on rack at y=46, z=25!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1011")
	st.line6_g(Vector3i(32, 0, 32), Vector3i(32, 46, 25), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1012")
	st.line6_g(Vector3i(39, 0, 32), Vector3i(39, 46, 25), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1013")
	for r_i in range(1, 9):
		var ry := r_i * 5
		var rz := 32 - (r_i * 7) / 9
		st.fill_box_g(Vector3i(32, ry, rz), Vector3i(39, ry, rz), &"oak", 1)

	# West wall lower scroll cabinet (x=14..23, z=28..68, y=0..34)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1019")
	st.fill_timber_box(Vector3i(14, 0, 28), Vector3i(23, 34, 29), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1020")
	st.fill_timber_box(Vector3i(14, 0, 67), Vector3i(23, 34, 68), true, &"doak")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1021")
	for sy: int in [1, 11, 21, 32]:
		st.fill_timber_box(Vector3i(14, sy, 28), Vector3i(23, sy + 1, 68), false, &"walnut")
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1023")
	for bay_y: int in [13, 23]:
		for sz in range(31, 65, 4):
			st.fill_box_g(Vector3i(15, bay_y, sz), Vector3i(23, bay_y + 2, sz + 2), &"parchment" if (sz % 8 == 3) else &"book_leather", 0)
			st.put_g(23, bay_y + 1, sz + 1, &"wax_crimson", 1)

	# ---- RIVETED IRON ROYAL STRONGBOX (x=28..46, z=44..62, y=0..20) ----
	# Raised stone plinth
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1030")
	st.fill_box_g(Vector3i(26, 0, 42), Vector3i(48, 2, 64), &"dstone", 0)
	# Heavy iron-armored treasury chest body + arched lid
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1032")
	st.fill_box_g(Vector3i(28, 3, 44), Vector3i(46, 15, 62), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1033")
	st.fill_box_g(Vector3i(29, 16, 45), Vector3i(45, 18, 61), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1034")
	st.fill_box_g(Vector3i(31, 19, 47), Vector3i(43, 19, 59), &"iron", 2)
	# Brass reinforcement ribs, corner bosses & double royal padlock plate
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1036")
	for sx: int in [29, 37, 45]:
		st.fill_box_g(Vector3i(sx, 3, 44), Vector3i(sx, 19, 62), &"brass", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1038")
	st.fill_box_g(Vector3i(28, 9, 44), Vector3i(46, 10, 62), &"steel", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1039")
	st.fill_box_g(Vector3i(35, 11, 63), Vector3i(39, 15, 63), &"gold", 1)  # royal crest lock escutcheon

	# ---- HERO CENTERPIECE: GLOWING RED WAX-SEAL PRESS BENCH (x=54..86, z=38..64, y=0..38) ----
	# Solid stone & walnut chancery workbench
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1043")
	st.fill_box_g(Vector3i(55, 0, 39), Vector3i(61, 13, 63), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1044")
	st.fill_box_g(Vector3i(79, 0, 39), Vector3i(85, 13, 63), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1045")
	st.fill_box_g(Vector3i(54, 14, 38), Vector3i(86, 16, 64), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1046")
	st.fill_box_g(Vector3i(55, 16, 39), Vector3i(85, 16, 63), &"ebony_wood", 0)

	# Heavy Screw-Driven Cast-Iron & Brass Wax-Seal Press (cx=68, cz=50, y=17..38)
	# Base anvil platen + open parchment treaty sheet
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1050")
	st.fill_box_g(Vector3i(60, 17, 44), Vector3i(76, 18, 56), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1051")
	st.fill_box_g(Vector3i(62, 19, 46), Vector3i(74, 19, 54), &"parchment", 2)
	# Freshly stamped GLOWING RED MOLTEN WAX SEAL POOL directly under the die!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1053")
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				var is_core := (dx * dx + dz * dz <= 1)
				st.put_g(68 + dx, 20, 50 + dz, &"molten_wax" if is_core else &"wax_crimson", 1)
	# Twin heavy arched iron press pillars & top yoke beam (y=18..33)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1059")
	st.fill_box_g(Vector3i(60, 18, 49), Vector3i(62, 33, 51), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1060")
	st.fill_box_g(Vector3i(74, 18, 49), Vector3i(76, 33, 51), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1061")
	st.fill_box_g(Vector3i(60, 31, 48), Vector3i(76, 34, 52), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1062")
	st.fill_box_g(Vector3i(65, 31, 48), Vector3i(71, 34, 52), &"brass", 1)  # central brass collar
	# Vertical threaded brass press screw descending to signet stamp die at y=22
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1064")
	st.fill_box_g(Vector3i(67, 22, 49), Vector3i(69, 37, 51), &"brass", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1065")
	st.fill_box_g(Vector3i(66, 22, 48), Vector3i(70, 23, 52), &"gold", 1)  # royal signet die head
	# Top horizontal turnbar lever with twin weighted gold counter-knobs (y=36..38)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1067")
	st.fill_box_g(Vector3i(57, 37, 50), Vector3i(79, 37, 50), &"steel", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1068")
	st.fill_box_g(Vector3i(55, 36, 49), Vector3i(57, 38, 51), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1069")
	st.fill_box_g(Vector3i(79, 36, 49), Vector3i(81, 38, 51), &"gold", 1)

	# Glowing Brass Wax-Melting Crucible & Scarlet Wax Sticks beside press (x=80, z=50, y=17..24)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1072")
	st.fill_box_g(Vector3i(78, 17, 48), Vector3i(83, 19, 53), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1073")
	st.fill_box_g(Vector3i(79, 20, 49), Vector3i(82, 22, 52), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1074")
	st.fill_box_g(Vector3i(80, 22, 50), Vector3i(81, 23, 51), &"molten_wax", 2)  # glowing molten wax!
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1075")
	st.put_g(80, 18, 53, &"brazier_ember", 1)  # burner ember beneath crucible
	# Stack of scarlet sealing-wax sticks & brass candlestick on bench
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1077")
	st.fill_box_g(Vector3i(78, 17, 57), Vector3i(83, 18, 59), &"wax_crimson", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1078")
	_build_brass_candelabra(st, 57, 17, 58)

	# Warm dramatic lighting on wax-seal press & scroll racks
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1081")
	st.add_light(Vector3(st.wp(68, 25, 53)), &"FIRE", 2.2, 9.5)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1082")
	st.add_light(Vector3(st.wp(57, 30, 58)), &"LAMP", 1.8, 9.0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1083")
	st.add_light(Vector3(st.wp(80, 26, 51)), &"FIRE", 1.2, 6.0)

	# Anchors & Metadata
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1086")
	st.door_world_pos = st.wp(58, 0, 88)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1087")
	st.walk_start_world = st.wp(58, 0, 86)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1088")
	st.walk_target_world = st.wp(58, 0, 68)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1089")
	st.walk_waypoints_world = [st.wp(58, 0, 82), st.wp(58, 0, 70)]
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1090")
	st.anchors = {
		"wax_seal_press": st.wp(68, 20, 50),
		"iron_strongbox": st.wp(37, 12, 53),
		"scroll_racks": st.wp(54, 24, 20),
		"iron_grate": st.wp(100, 22, 48),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_royal_chancery_vault:1096")
	st.interactables = [
		{"id": "royal_wax_seal_press", "kind": "forge_seal", "world_pos": st.wp(68, 20, 50), "stand_pos": st.wp(68, 0, 66)},
		{"id": "iron_treaty_strongbox", "kind": "vault_chest", "world_pos": st.wp(37, 14, 53), "stand_pos": st.wp(37, 0, 68)},
		{"id": "treaty_scroll_archive", "kind": "dossier_archive", "world_pos": st.wp(54, 20, 24), "stand_pos": st.wp(54, 0, 30)},
	]


# ===================================================================== Shared Hand-Crafted Props (6-Connected!)

static func _build_homing_pigeon(st: _IntBuildState, cx: int, by: int, cz: int, has_capsule: bool) -> void:
	# Tiny perched dove/pigeon grounded cleanly on coop sill y=by-1
	var zzt := Time.get_ticks_usec()
	st.put_g(cx, by, cz, &"brass", 0)  # feet
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1108")
	st.fill_box_g(Vector3i(cx - 1, by + 1, cz - 1), Vector3i(cx + 1, by + 2, cz + 1), &"pigeon_feather", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1109")
	st.put_g(cx - 1, by + 2, cz, &"pigeon_feather", 2)  # dark wing feather
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1110")
	st.put_g(cx + 1, by + 2, cz, &"pigeon_feather", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1111")
	st.put_g(cx, by + 3, cz + 1, &"pigeon_feather", 1)  # head
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1112")
	st.put_g(cx, by + 3, cz + 2, &"brass", 2)  # beak
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1113")
	st.put_g(cx, by + 1, cz - 2, &"pigeon_feather", 3)  # tail
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_homing_pigeon:1114")
	if has_capsule:
		st.put_g(cx + 1, by, cz + 1, &"wax_crimson", 1)  # tiny crimson cipher capsule tied to leg!


static func _build_brass_candelabra(st: _IntBuildState, cx: int, by: int, cz: int) -> void:
	# Grounded 3-branch medieval brass candelabra
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 1, by, cz - 1), Vector3i(cx + 1, by, cz + 1), &"brass", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_brass_candelabra:1121")
	st.fill_box_g(Vector3i(cx, by + 1, cz), Vector3i(cx, by + 7, cz), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_brass_candelabra:1122")
	st.fill_box_g(Vector3i(cx - 3, by + 5, cz), Vector3i(cx + 3, by + 5, cz), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_brass_candelabra:1123")
	for ox: int in [-3, 0, 3]:
		var top_y := by + (8 if ox == 0 else 6)
		st.put_g(cx + ox, top_y, cz, &"gold", 1)  # drip cup
		st.fill_box_g(Vector3i(cx + ox, top_y + 1, cz), Vector3i(cx + ox, top_y + 4, cz), &"beeswax", 0)
		st.put_g(cx + ox, top_y + 5, cz, &"candle_flame", 0)
		st.put_g(cx + ox, top_y + 6, cz, &"candle_flame", 2)


static func _build_alley_barrel(st: _IntBuildState, cx: int, by: int, cz: int) -> void:
	var zzt := Time.get_ticks_usec()
	for dy in range(0, 10):
		var r := 2 if (dy == 0 or dy == 9) else 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var is_hoop := (dy == 2 or dy == 7)
					st.put_g(cx + dx, by + dy, cz + dz, &"iron" if is_hoop else &"oak", 0)


static func _build_conclave_banner_back(st: _IntBuildState, cx: int, top_y: int, wall_z: int) -> void:
	# Wrought-iron mounting bar anchored directly to stone wall
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 6, top_y, wall_z - 1), Vector3i(cx + 6, top_y + 1, wall_z + 1), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_banner_back:1144")
	st.put_g(cx - 6, top_y + 1, wall_z + 1, &"gold", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_banner_back:1145")
	st.put_g(cx + 6, top_y + 1, wall_z + 1, &"gold", 1)
	# Matte crimson velvet swallowtail banner hanging 6-connected down from bar (STYLE_RULES §3.4)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_banner_back:1147")
	for dy in range(1, 27):
		var y := top_y - dy
		for dx in range(-5, 6):
			# Swallowtail notch at bottom
			if dy > 20 and absi(dx) < (dy - 20):
				continue
			var is_border := (absi(dx) == 5 or dy == 1)
			var is_mask_emblem := (dy >= 8 and dy <= 14 and absi(dx) <= 3 and not (dy == 11 and absi(dx) == 2))
			var g: StringName = &"banner_gold" if (is_border or is_mask_emblem) else &"velvet_crimson"
			st.put_g(cx + dx, y, wall_z + 1, g, 0 if ((dx + dy) % 3 != 0) else 2)


static func _build_conclave_banner_west(st: _IntBuildState, wall_x: int, top_y: int, cz: int) -> void:
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(wall_x - 1, top_y, cz - 5), Vector3i(wall_x + 1, top_y + 1, cz + 5), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_banner_west:1161")
	for dy in range(1, 24):
		var y := top_y - dy
		for dz in range(-4, 5):
			if dy > 18 and absi(dz) < (dy - 18):
				continue
			var is_border := (absi(dz) == 4 or dy == 1)
			var is_emblem := (dy >= 7 and dy <= 12 and absi(dz) <= 2)
			st.put_g(wall_x + 1, y, cz + dz, &"banner_gold" if (is_border or is_emblem) else &"velvet_crimson", 0)


static func _build_hooded_robe_stand(st: _IntBuildState, cx: int, by: int, cz: int) -> void:
	# Grounded wooden cloak stand draped with hooded shadow-cloak & crimson trim (matte CLOTH)
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 2, by, cz - 2), Vector3i(cx + 2, by + 1, cz + 2), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1174")
	st.fill_box_g(Vector3i(cx, by + 2, cz), Vector3i(cx, by + 20, cz), &"oak", 0)
	# Draped cloak skirt & shoulders
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1176")
	for dy in range(3, 21):
		var rx := 3 if dy <= 16 else 2
		for dz in range(-2, 3):
			for dx in range(-rx, rx + 1):
				if absi(dx) == rx or absi(dz) == 2 or dy == 20:
					var trim := (dx == 0 and dz == 2)
					st.put_g(cx + dx, by + dy, cz + dz, &"velvet_crimson" if trim else &"cloak_shadow", 0)
	# Hooded cowl & gilded mask tucked inside shadow cowl
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1184")
	st.fill_box_g(Vector3i(cx - 2, by + 21, cz - 2), Vector3i(cx + 2, by + 25, cz + 1), &"velvet_crimson", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1185")
	st.fill_box_g(Vector3i(cx - 1, by + 22, cz + 1), Vector3i(cx + 1, by + 23, cz + 2), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1186")
	st.put_g(cx - 1, by + 23, cz + 2, &"obsidian", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_hooded_robe_stand:1187")
	st.put_g(cx + 1, by + 23, cz + 2, &"obsidian", 0)


static func _build_gilded_mask_on_table(st: _IntBuildState, cx: int, by: int, cz: int) -> void:
	# Matte crimson velvet cushion + sculpted golden masquerade mask with dark eye slits
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 2, by, cz - 2), Vector3i(cx + 2, by, cz + 2), &"velvet_crimson", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_gilded_mask_on_table:1193")
	st.fill_box_g(Vector3i(cx - 2, by + 1, cz - 1), Vector3i(cx + 2, by + 2, cz + 1), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_gilded_mask_on_table:1194")
	st.put_g(cx - 1, by + 2, cz + 1, &"obsidian", 0)  # left eye slit
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_gilded_mask_on_table:1195")
	st.put_g(cx + 1, by + 2, cz + 1, &"obsidian", 0)  # right eye slit
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_gilded_mask_on_table:1196")
	st.put_g(cx, by + 3, cz, &"gold", 2)  # brow crest


static func _build_conclave_seat(st: _IntBuildState, cx: int, by: int, cz: int, ang: float) -> void:
	# Heavy carved dark-oak conclave chair oriented outward away from table center
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 3, by, cz - 3), Vector3i(cx + 3, by + 7, cz + 3), &"ebony_wood", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_seat:1202")
	st.fill_box_g(Vector3i(cx - 2, by + 8, cz - 2), Vector3i(cx + 2, by + 8, cz + 2), &"velvet_crimson", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_seat:1203")
	var bx := roundi(cos(ang) * 3.0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_seat:1204")
	var bz := roundi(sin(ang) * 3.0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_conclave_seat:1205")
	if absi(bx) >= absi(bz):
		var sx := cx + (3 if bx >= 0 else -3)
		st.fill_box_g(Vector3i(sx, by + 8, cz - 3), Vector3i(sx, by + 20, cz + 3), &"ebony_wood", 0)
		st.fill_box_g(Vector3i(sx, by + 10, cz - 2), Vector3i(sx, by + 18, cz + 2), &"velvet_crimson", 2)
	else:
		var sz := cz + (3 if bz >= 0 else -3)
		st.fill_box_g(Vector3i(cx - 3, by + 8, sz), Vector3i(cx + 3, by + 20, sz), &"ebony_wood", 0)
		st.fill_box_g(Vector3i(cx - 2, by + 10, sz), Vector3i(cx + 2, by + 18, sz), &"velvet_crimson", 2)


static func _build_tall_floor_brazier(st: _IntBuildState, cx: int, by: int, cz: int) -> void:
	# Grounded stone base plinth + wrought-iron tripod stem + flared ember bowl + roaring flame!
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(cx - 3, by, cz - 3), Vector3i(cx + 3, by + 2, cz + 3), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_tall_floor_brazier:1218")
	st.fill_box_g(Vector3i(cx - 1, by + 3, cz - 1), Vector3i(cx + 1, by + 19, cz + 1), &"iron", 0)
	# Flared forged iron fire-bowl (y=20..24)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_tall_floor_brazier:1220")
	for dy in range(0, 5):
		var r := 2 + dy / 2
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var is_rim := (d2 >= (r - 1) * (r - 1) or dy <= 1)
					if is_rim:
						st.put_g(cx + dx, by + 20 + dy, cz + dz, &"brass" if dy == 4 else &"iron", 1)
					else:
						st.put_g(cx + dx, by + 20 + dy, cz + dz, &"brazier_ember", dy % 3)
	# Roaring brazier flame tongue (strictly 6-connected to ember bed!)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_tall_floor_brazier:1232")
	st.fill_box_g(Vector3i(cx - 1, by + 25, cz - 1), Vector3i(cx + 1, by + 26, cz + 1), &"brazier_ember", 1)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_tall_floor_brazier:1233")
	st.put_g(cx, by + 27, cz, &"brazier_ember", 2)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _build_tall_floor_brazier:1234")
	st.put_g(cx, by + 28, cz, &"candle_flame", 2)


# ===================================================================== 4-Way Cardinal Rotation & Blitting

static func _rot_local_pt(p: Vector3i, cl: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	if facing == Vector3i(0, 0, 1):
		return p
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_local_pt:1242")
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, cl.x - 1 - p.x)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_local_pt:1244")
	if facing == Vector3i(0, 0, -1):
		return Vector3i(cl.x - 1 - p.x, p.y, cl.z - 1 - p.z)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_local_pt:1246")
	return Vector3i(cl.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	if facing == Vector3i(0, 0, 1):
		return d
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_dir:1252")
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_dir:1254")
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_dir:1256")
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, cl: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	var lp := wp - s_origin
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_world_pt:1261")
	var rl := _rot_local_pt(lp, cl, facing)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _rot_world_pt:1262")
	return d_origin + rl


static func _blit_and_transform(
	src: VoxelVolume,
	s_origin: Vector3i,
	canon_lot: Vector3i,
	dst: VoxelVolume,
	d_origin: Vector3i,
	dest_lot: Vector3i,
	facing: Vector3i,
	res: Dictionary
) -> Dictionary:
	var ssz := src.get_size()
	var sdata := src.get_data()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var syb := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			if sz < 0 or sz >= ssz.z:
				continue
			var srow := ssx * (sz + syb)
			for lx in range(0, canon_lot.x):
				var sx := s_origin.x + lx
				if sx < 0 or sx >= ssz.x:
					continue
				var id := int(sdata[sx + srow])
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
	var zzt := Time.get_ticks_usec()
	var ctx := HashingContext.new()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1354")
	ctx.start(HashingContext.HASH_SHA256)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1355")
	var sz := vol.get_size()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1356")
	var data := vol.get_data()
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1357")
	var x0 := clampi(origin.x, 0, sz.x)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1358")
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1359")
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1360")
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1361")
	var z0 := clampi(origin.z, 0, sz.z)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1362")
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1363")
	var sx := sz.x
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1364")
	var szz := sz.z
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1365")
	for y in range(y0, y1):
		var ybase := y * szz
		for z in range(z0, z1):
			var start_i := x0 + sx * (z + ybase)
			ctx.update(data.slice(start_i, start_i + (x1 - x0)))
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1370")
	var meta := {
		"assembly_id": String(res["assembly_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1376")
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	zzt = LoadTrace.zz(zzt, "intrigue_voxel_builder.gd _compute_world_hash:1377")
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _IntBuildState:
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
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"dstone")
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

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"doak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"doak"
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

	func fill_ground_pad(surface_group := &"slate_flag") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"dstone"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_plank_floor(x0: int, z0: int, x1: int, z1: int, group := &"walnut") -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var seam := (posmod(lx, 5) == 0 or posmod(lz + (lx / 5) * 7, 18) == 0)
				if seam:
					put_g(lx, -1, lz, &"ebony_wood", 0)
				else:
					put_w(p, pal.pick(group, lx / 5, 0, lz / 6))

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
		res["hash"] = IntrigueVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
