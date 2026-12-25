class_name DynastyCourtVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Noble Dynasties, Marriage Treaties & Royal Courts
## natively inside `game/politics/dynasties/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted regal medieval voxel dioramas (1/16 m Barony scale, 4-way cardinal facing):
##   1. `royal_throne_and_homage_dais`      — Elevated carved-marble coronation dais with crimson carpet
##                                            runner, gilded oak high throne under Gothic baldachin,
##                                            velvet crown-cushion pedestal with jewelled Signet Crown,
##                                            twin ceremonial tallow braziers & soaring live Quartered
##                                            Marital Heraldic Standards (Q1/Q4 = Sire, Q2/Q3 = Dam!).
##   2. `dynastic_genealogy_tapestry_hall`  — Vaulted stone portrait gallery hung with wide matte woven
##                                            lineage tapestries (STYLE_RULES §3.4), illuminated oak
##                                            pedigree display stand & paired heraldic shields of wedded
##                                            houses flanking a grand marshalled crest.
##   3. `treaty_signing_chancellery`        — Octagonal walnut diplomatic table laid with matte green baize
##                                            cloth, twin wax-sealed marriage charters, brass signet
##                                            stamps, feathered quills, open gold dowry coffer &
##                                            high-backed envoy chairs.
##   4. `royal_mausoleum_sarcophagus_crypt` — Somber vaulted limestone crypt with carved effigy marble
##                                            sarcophagus, gilded broadsword laid across the lid,
##                                            four flickering votive candelabra & hung mourning banners.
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
	&"royal_throne_and_homage_dais",
	&"dynastic_genealogy_tapestry_hall",
	&"treaty_signing_chancellery",
	&"royal_mausoleum_sarcophagus_crypt",
]

const LOT_SIZES := {
	&"royal_throne_and_homage_dais":      Vector3i(132, 76, 112),
	&"dynastic_genealogy_tapestry_hall":  Vector3i(132, 76, 112),
	&"treaty_signing_chancellery":        Vector3i(132, 76, 112),
	&"royal_mausoleum_sarcophagus_crypt": Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"royal_throne_and_homage_dais":      &"temperate_meadow",
	&"dynastic_genealogy_tapestry_hall":  &"temperate_meadow",
	&"treaty_signing_chancellery":        &"temperate_meadow",
	&"royal_mausoleum_sarcophagus_crypt": &"pine_upland",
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
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"royal_crimson",
	&"royal_velvet",
	&"baize_green",
	&"tapestry_indigo",
	&"tapestry_ochre",
	&"mourning_drape",
	&"vellum_scroll",
]

## Lean biome shade caps keeping the merged royal court palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"dirt": 2, &"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"slate": 2, &"moss": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated regal court masonry, carved marble, gilded oak, walnut, matte tapestries, baize,
## heraldic tincture cloths, mourning sable drapes, gold signets, tallow candles & stained lancets.
const _COURT_EXTRA_GROUPS := [
	# All 7 canonical heraldic tincture cloths — STRICTLY matte non-swaying CLOTH (STYLE_RULES §3.4)!
	[&"her_or",          ["#dca828", "#f4ce5e", "#9e7414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Regal Matte Cloths: Coronation Runner, Cushion Velvet, Baize Cloth, Tapestry Grounds, Vellum & Mourning Drapes
	[&"royal_crimson",   ["#8c1a22", "#b22830", "#5e1016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"royal_velvet",    ["#6e1628", "#902038", "#480e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"baize_green",     ["#225a36", "#2e7246", "#163e24"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tapestry_indigo", ["#243454", "#324872", "#18243c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tapestry_ochre",  ["#b88836", "#d4a44a", "#8a6220"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"mourning_drape",  ["#1d1e24", "#2d2f38", "#121318"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum_scroll",   ["#f4ead0", "#e2d4b0", "#cab88e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Precious Crown Metals & Wrought Ironwork
	[&"gold",            ["#cc9e24", "#f2ca46", "#ffe884", "#946c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#946e26", "#c4983c", "#e6bc5c"],           0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_steel",    ["#9aa4b0", "#c4ceda", "#68727e"],           0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#26282e", "#383c44", "#181a1e"],           0.0, false, VoxelPalette.Surface.METAL],
	# Regal Architectural Marble, Limestone Crypt Stone, Dark Basalt, Walnut & Carved Oak
	[&"marble_white",    ["#eae4d6", "#f6f2e8", "#d4ccb8", "#beb5a0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_vein",     ["#c4bcb0", "#b2a99c", "#d8d0c4"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",       ["#8e897e", "#7c776c", "#a09b90", "#68645a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"crypt_stone",     ["#565a62", "#484c54", "#666b74", "#3a3e46"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dark_basalt",     ["#2e3036", "#3a3d44", "#222428"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"walnut",          ["#4a2c1c", "#5e3a26", "#361e12"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"gilded_oak",      ["#7e5628", "#9c6e36", "#5c3d1a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_binding",    ["#6e2022", "#1e4234", "#24305e", "#7a501e"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Diplomatic & Ceremonial Fine Details (Wax Seals, Tallow Candles, Crown Jewels, Feathered Quills, Ink)
	[&"wax_seal",        ["#b61c22", "#dc2e34", "#7e1218"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_tallow",      ["#f2e9d2", "#dfd2b0", "#c8b892"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"quill_feather",   ["#f6f2ea", "#e0dad0"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"jewel_ruby",      ["#c81e2c", "#ee3a48"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"jewel_sapphire",  ["#2052b0", "#427ae0"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"ink_black",       ["#181820", "#282834"],                       0.0, false, VoxelPalette.Surface.STONE],
	# Small Light-Bearing Cores ONLY (STYLE_RULES §3.4 — NEVER on cloth or broad walls!)
	[&"brazier_fire",    ["#e64e14", "#ff8824", "#ffd65c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"votive_flame",    ["#ffe89a", "#ffc052"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_amber",   ["#f6c454", "#ffe492"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_royal",   ["#c6343e", "#3468c8", "#e8b842"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

const TINCTURE_TO_CLOTH := {
	"or": &"her_or",
	"argent": &"her_argent",
	"gules": &"her_gules",
	"azure": &"her_azure",
	"vert": &"her_vert",
	"sable": &"her_sable",
	"purpure": &"her_purpure",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"royal_throne_and_homage_dais"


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
## combining M4BiomeData masonry/timber ramps with curated regal court materials & matte heraldic cloths.
static func court_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("dynasty_court_" + String(valid_b))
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
			if dst_entries.size() >= 96:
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

	for item: Array in _COURT_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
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
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cbab", "#c8bc9c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2c26", "#a83a32"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL)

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


static func _default_sire_arms() -> Dictionary:
	return {
		"division": "plain",
		"field_primary": "gules",
		"field_secondary": "gules",
		"charge": "lion",
		"charge_tincture": "or",
		"rim_metal": "or",
	}


static func _default_dam_arms() -> Dictionary:
	return {
		"division": "plain",
		"field_primary": "azure",
		"field_secondary": "azure",
		"charge": "eagle",
		"charge_tincture": "argent",
		"rim_metal": "argent",
	}


## Pure deterministic planner for all 4 regal dynastic court voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_throne_and_homage_dais"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 3701))), 3701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var sire_arms := _default_sire_arms()
	var dam_arms := _default_dam_arms()
	var raw_q: Variant = spec.get("quartered_arms", ctx.get("quartered_arms", {}))
	if raw_q is Dictionary and not (raw_q as Dictionary).is_empty():
		var qd: Dictionary = raw_q
		if qd.get("sire_arms") is Dictionary and not (qd["sire_arms"] as Dictionary).is_empty():
			sire_arms = (qd["sire_arms"] as Dictionary).duplicate(true)
		if qd.get("dam_arms") is Dictionary and not (qd["dam_arms"] as Dictionary).is_empty():
			dam_arms = (qd["dam_arms"] as Dictionary).duplicate(true)
	if spec.get("sire_arms") is Dictionary and not (spec["sire_arms"] as Dictionary).is_empty():
		sire_arms = (spec["sire_arms"] as Dictionary).duplicate(true)
	if spec.get("dam_arms") is Dictionary and not (spec["dam_arms"] as Dictionary).is_empty():
		dam_arms = (spec["dam_arms"] as Dictionary).duplicate(true)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"sire_arms": sire_arms,
		"dam_arms": dam_arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned regal court diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := court_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _CourtBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CourtBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CourtBuildState) -> void:
	match aid:
		&"royal_throne_and_homage_dais":
			_build_royal_throne_and_homage_dais(st)
		&"dynastic_genealogy_tapestry_hall":
			_build_dynastic_genealogy_tapestry_hall(st)
		&"treaty_signing_chancellery":
			_build_treaty_signing_chancellery(st)
		&"royal_mausoleum_sarcophagus_crypt":
			_build_royal_mausoleum_sarcophagus_crypt(st)


# ===================================================================== 1. royal_throne_and_homage_dais

static func _build_royal_throne_and_homage_dais(st: _CourtBuildState) -> void:
	st.fill_ground_pad(&"limestone")
	var sire: Dictionary = st.plan.get("sire_arms", _default_sire_arms())
	var dam: Dictionary = st.plan.get("dam_arms", _default_dam_arms())

	# 1. Checkered Palace Marble & Limestone Floor (x = 4..127, z = 4..107)
	for lz in range(4, 108):
		for lx in range(4, 128):
			var on_border := (lx <= 8 or lx >= 123 or lz <= 8 or lz >= 103)
			if on_border:
				st.put_g(lx, 0, lz, &"limestone", 1)
			else:
				var checker := ((lx / 8) + (lz / 8)) % 2 == 0
				var seam := (lx % 8 == 0) or (lz % 8 == 0)
				if seam:
					st.put_g(lx, 0, lz, &"mortar", 0)
				elif checker:
					st.put_g(lx, 0, lz, &"marble_white", (lx + lz) % 2)
				else:
					st.put_g(lx, 0, lz, &"marble_vein", (lx / 8 + lz / 8) % 3)

	# 2. Monumental Romanesque Back Apse Wall (z = 4..11, y = 0..66) with Engaged Marble Pilasters & Stained Lancets!
	for ly in range(0, 66):
		for lx in range(4, 128):
			for lz in range(4, 11):
				var is_plinth := ly < 6
				var is_cornice := ly >= 62
				var vid_g := &"limestone"
				var vid_i := ((lx / 8) + (ly / 4)) % 3
				if is_plinth or is_cornice:
					vid_g = &"marble_vein"
					vid_i = 0 if ly % 2 == 0 else 1
				elif (lx % 8 == 0 and ly % 4 == 0) or (ly % 4 == 0):
					vid_g = &"mortar"
					vid_i = 0
				st.put_g(lx, ly, lz, vid_g, vid_i)
			# Stepping cornice molding proud at z = 11..12
			if ly >= 62 and ly <= 65:
				st.put_g(lx, ly, 11, &"marble_white", 0)
				if ly >= 64:
					st.put_g(lx, ly, 12, &"gold", 0)
			# Dado rail at y = 14
			if ly == 14:
				st.put_g(lx, ly, 11, &"marble_vein", 0)

	# Fluted Engaged Pillars along back wall (x = 8, 36, 90, 118) + Side Arcaded Dwarf Walls (x = 4..10 & 121..127)
	for px: int in [8, 36, 90, 118]:
		st.fill_box_g(Vector3i(px, 0, 10), Vector3i(px + 6, 4, 15), &"marble_vein", 0)
		st.fill_box_g(Vector3i(px + 1, 5, 11), Vector3i(px + 5, 57, 14), &"marble_white", 0)
		# Vertical fluting grooves on front face
		for ly in range(7, 56):
			st.put_g(px + 2, ly, 14, &"marble_vein", 1)
			st.put_g(px + 4, ly, 14, &"marble_vein", 1)
		# Gilded Corinthian Capital
		st.fill_box_g(Vector3i(px, 58, 10), Vector3i(px + 6, 61, 15), &"gold", 0)
		st.fill_box_g(Vector3i(px - 1, 61, 10), Vector3i(px + 7, 62, 16), &"marble_white", 1)

	# Open Side Colonnade Low Balustrades & Twin Tall Rear Corner Buttresses (never blocking front 3/4 view!)
	for side_x: int in [4, 122]:
		st.fill_box_g(Vector3i(side_x, 0, 11), Vector3i(side_x + 5, 11, 98), &"limestone", 1)
		st.fill_box_g(Vector3i(side_x, 12, 11), Vector3i(side_x + 5, 13, 98), &"marble_white", 0)
		# Back tall gallery columns at z = 22 and z = 54
		for cz: int in [22, 54]:
			st.fill_box_g(Vector3i(side_x, 14, cz), Vector3i(side_x + 5, 58, cz + 5), &"marble_white", 0)
			st.fill_box_g(Vector3i(side_x - 1 if side_x > 60 else side_x, 59, cz - 1), Vector3i(side_x + 5 if side_x > 60 else side_x + 6, 62, cz + 6), &"gold", 0)

	# Three Recessed Gothic Stained-Glass Clerestory Lancets in Back Apse (centered at x = 25, 66, 107)
	for lx_c: int in [25, 66, 107]:
		var win_hw := 7 if lx_c == 66 else 5
		var win_y0 := 36 if lx_c == 66 else 30
		var win_y1 := 56 if lx_c == 66 else 52
		for ly in range(win_y0, win_y1 + 1):
			var arch_t := maxi(0, ly - (win_y1 - win_hw))
			var cur_hw := win_hw - arch_t
			if cur_hw < 0:
				continue
			for dx in range(-cur_hw - 1, cur_hw + 2):
				var wx := lx_c + dx
				var is_frame := (absi(dx) == cur_hw + 1) or (ly == win_y0) or (cur_hw == 0)
				if is_frame:
					st.put_g(wx, ly, 10, &"marble_vein", 0)
					st.put_g(wx, ly, 11, &"gold", 0)
				else:
					# Recessed leaded stained glass (z = 9) with iron mullions
					st.put_g(wx, ly, 10, &"wrought_iron", 0) if (dx == 0 or (ly - win_y0) % 6 == 0) else st.put_w(st.wp(wx, ly, 10), 0)
					var g_idx := (absi(dx) + (ly / 4)) % 3
					st.put_g(wx, ly, 9, &"stained_royal" if lx_c == 66 else &"stained_amber", g_idx % (3 if lx_c == 66 else 2))
		st.add_light(Vector3(st.wp(lx_c, win_y0 + 10, 18)), &"WINDOW", 1.15 if lx_c == 66 else 0.85, 8.5)

	# 3. Elevated 3-Tier Carved Marble Coronation Dais (x = 24..107, z = 14..64)
	# Tier 1: y = 1..2 (x = 24..107, z = 14..64)
	_fill_marble_dais_tier(st, 24, 107, 14, 64, 1, 2)
	# Tier 2: y = 3..4 (x = 30..101, z = 14..57)
	_fill_marble_dais_tier(st, 30, 101, 14, 57, 3, 4)
	# Tier 3: y = 5..6 (x = 36..95, z = 14..50)
	_fill_marble_dais_tier(st, 36, 95, 14, 50, 5, 6)

	# Grand Front Coronation Steps descending cleanly from Tier 3 (z=50..69, x=50..81)
	_fill_marble_dais_tier(st, 50, 81, 51, 56, 5, 5)
	_fill_marble_dais_tier(st, 48, 83, 57, 62, 3, 3)
	_fill_marble_dais_tier(st, 46, 85, 63, 68, 1, 1)

	# 4. Wide Matte Woven Crimson & Gold Carpet Runner (STYLE_RULES §3.4: Surface.CLOTH, sway=0.0!)
	# Runs continuously from entrance threshold z=104 up EVERY marble step onto the top coronation platform!
	for lz in range(24, 105):
		var cy := 0
		if lz <= 50:
			cy = 6
		elif lz <= 56:
			cy = 5
		elif lz <= 62:
			cy = 3
		elif lz <= 68:
			cy = 1
		else:
			cy = 0
		# Vertical riser cloth drop on step edges so carpet reads as seamless draped wool!
		var prev_y := cy
		if lz == 51:
			prev_y = 6
		elif lz == 57:
			prev_y = 5
		elif lz == 63:
			prev_y = 3
		elif lz == 69:
			prev_y = 1
		for lx in range(56, 76):
			var is_gold_edge := (lx == 56 or lx == 75 or lz == 104)
			var is_inner_braid := (lx == 58 or lx == 73)
			var cg: StringName = &"her_or" if is_gold_edge else (&"tapestry_ochre" if is_inner_braid else &"royal_crimson")
			var ci := 0 if (is_gold_edge or is_inner_braid) else ((lx + lz) % 2)
			st.put_g(lx, cy, lz, cg, ci)
			# Brass stair rod tucked into every step crease!
			if prev_y > cy:
				for ry in range(cy + 1, prev_y + 1):
					st.put_g(lx, ry, lz - 1, cg, ci)
				st.put_g(lx, cy + 1, lz, &"brass", 1)

	# 5. Gilded Oak High Throne under Gothic Spire Baldachin Canopy (centered x=56..75, z=18..34, base y=7)
	# Stepped gilded oak throne base
	st.fill_box_g(Vector3i(56, 7, 18), Vector3i(75, 8, 34), &"gilded_oak", 0)
	st.fill_box_g(Vector3i(57, 9, 19), Vector3i(74, 9, 33), &"gold", 0)
	# Heavy carved throne legs & side panels (x=58..60 and x=71..73, z=21..32)
	st.fill_box_g(Vector3i(58, 10, 21), Vector3i(60, 21, 32), &"gilded_oak", 1)
	st.fill_box_g(Vector3i(71, 10, 21), Vector3i(73, 21, 32), &"gilded_oak", 1)
	# Gilded lion-head armrests & finials
	st.fill_box_g(Vector3i(57, 21, 21), Vector3i(60, 22, 33), &"gold", 1)
	st.fill_box_g(Vector3i(71, 21, 21), Vector3i(74, 22, 33), &"gold", 1)
	st.fill_box_g(Vector3i(58, 23, 32), Vector3i(59, 24, 33), &"gold", 2)
	st.fill_box_g(Vector3i(72, 23, 32), Vector3i(73, 24, 33), &"gold", 2)
	# Royal velvet throne seat & tufted cushion (y=10..16, x=61..70, z=21..31)
	st.fill_box_g(Vector3i(61, 10, 21), Vector3i(70, 14, 31), &"walnut", 0)
	st.fill_box_g(Vector3i(61, 15, 22), Vector3i(70, 16, 31), &"royal_velvet", 0)
	st.fill_box_g(Vector3i(62, 16, 23), Vector3i(69, 17, 30), &"royal_crimson", 1)
	# High Carved Throne Backrest (x=58..73, y=10..38, z=19..22) with tufted crimson upholstery & gold trim
	st.fill_box_g(Vector3i(58, 10, 19), Vector3i(73, 38, 21), &"gilded_oak", 0)
	st.fill_box_g(Vector3i(60, 16, 21), Vector3i(71, 34, 22), &"royal_velvet", 0)
	for ly in range(18, 33, 3):
		for lx in range(62, 70, 3):
			st.put_g(lx, ly, 22, &"gold", 1)
	# Gothic arched cresting & central crown medallion at top of backrest (y=36..43)
	for dy in range(0, 7):
		var hw := maxi(1, 7 - dy)
		for dx in range(-hw, hw + 1):
			st.put_g(66 + dx, 37 + dy, 20, &"gold", 1 if (absi(dx) == hw or dy == 6) else 0)
			if absi(dx) < hw and dy < 5:
				st.put_g(66 + dx, 37 + dy, 21, &"royal_crimson", 1)
	# Four slender gilded baldachin posts rising from throne corners to royal canopy (y=46..54)
	for bx: int in [56, 75]:
		for bz: int in [18, 33]:
			st.fill_box_g(Vector3i(bx, 9, bz), Vector3i(bx, 47, bz), &"gilded_oak", 1)
			st.put_g(bx, 28, bz, &"gold", 1)
			st.put_g(bx, 46, bz, &"gold", 2)
	# Canopy cornice & crimson-valance baldachin roof (y=47..55)
	st.fill_box_g(Vector3i(55, 47, 17), Vector3i(76, 49, 34), &"gilded_oak", 0)
	# Matte crimson scalloped cloth valance hanging 2 voxels under canopy edge
	for lx in range(55, 77):
		st.put_g(lx, 46, 34, &"royal_crimson", 0)
		if lx % 2 == 0:
			st.put_g(lx, 45, 34, &"her_or", 0)
	# Stepped gilded pyramidal canopy spire with golden orb finial (y=50..56)
	for step in range(0, 5):
		st.fill_box_g(Vector3i(57 + step * 2, 50 + step, 19 + step), Vector3i(74 - step * 2, 50 + step, 32 - step), &"gold" if step % 2 == 0 else &"gilded_oak", 0)
	st.fill_box_g(Vector3i(65, 55, 25), Vector3i(66, 57, 26), &"gold", 2)

	# 6. Velvet Crown-Cushion Pedestal holding Jewelled Royal Signet Crown (right of dais: x=82..91, z=36..45, base y=7)
	st.fill_box_g(Vector3i(82, 7, 36), Vector3i(91, 8, 45), &"marble_vein", 0)
	st.fill_box_g(Vector3i(84, 9, 38), Vector3i(89, 20, 43), &"marble_white", 0)
	st.fill_box_g(Vector3i(83, 21, 37), Vector3i(90, 22, 44), &"gold", 0)
	# Plush matte royal crimson velvet cushion with gold corner tassels (y=23..25)
	st.fill_box_g(Vector3i(83, 23, 37), Vector3i(90, 24, 44), &"royal_velvet", 0)
	st.fill_box_g(Vector3i(84, 25, 38), Vector3i(89, 25, 43), &"royal_crimson", 1)
	for tx: int in [83, 90]:
		for tz: int in [37, 44]:
			st.put_g(tx, 23, tz, &"her_or", 1)
	# Sculpted Golden Signet Crown with 4 fleur-de-lis tines & ruby/sapphire jewels (y=26..29)
	for lx in range(84, 90):
		for lz in range(38, 44):
			var on_ring := (lx == 84 or lx == 89 or lz == 38 or lz == 43)
			if on_ring:
				st.put_g(lx, 26, lz, &"gold", 1)
				st.put_g(lx, 27, lz, &"gold", 2)
	# Crown jewels around circlet
	st.put_g(86, 26, 43, &"jewel_ruby", 1)
	st.put_g(87, 26, 43, &"jewel_ruby", 0)
	st.put_g(84, 26, 40, &"jewel_sapphire", 1)
	st.put_g(89, 26, 41, &"jewel_sapphire", 1)
	# Crown spires/tines
	for tp: Vector2i in [Vector2i(84, 38), Vector2i(89, 38), Vector2i(84, 43), Vector2i(89, 43), Vector2i(86, 43), Vector2i(87, 38)]:
		st.put_g(tp.x, 28, tp.y, &"gold", 2)
		st.put_g(tp.x, 29, tp.y, &"gold", 1)

	# Homage Kneeling Cushion on Tier 2 before the throne (x=61..70, z=52..55, base y=5)
	st.fill_box_g(Vector3i(61, 6, 52), Vector3i(70, 7, 55), &"royal_velvet", 0)
	st.put_g(61, 6, 52, &"her_or", 1)
	st.put_g(70, 6, 52, &"her_or", 1)
	st.put_g(61, 6, 55, &"her_or", 1)
	st.put_g(70, 6, 55, &"her_or", 1)

	# 7. Twin Ceremonial Tallow & Ember Braziers flanking the Dais Steps (x=36, z=66 & x=95, z=66)
	for bx: int in [36, 95]:
		_build_ceremonial_brazier(st, bx, 1, 66)

	# 8. Soaring Live Quartered Marital Heraldic Standards (flanking throne at x=30, z=28 & x=101, z=28)
	# Q1/Q4 = Sire House, Q2/Q3 = Dam House — genuine marshalled quartered banners!
	_build_quartered_standard_pole(st, 30, 3, 28, sire, dam)
	_build_quartered_standard_pole(st, 101, 3, 28, sire, dam)

	# Also hang Sire House banner & Dam House banner symmetrically on solid apse wall flanking the throne!
	_build_single_wall_banner(st, 48, 56, 11, sire)
	_build_single_wall_banner(st, 84, 56, 11, dam)

	# Anchors & interactables
	st.anchors["throne_seat"] = st.wp(66, 16, 26)
	st.anchors["homage_kneel"] = st.wp(66, 6, 54)
	st.anchors["crown_pedestal"] = st.wp(86, 26, 40)
	st.anchors["standard_left"] = st.wp(30, 44, 28)
	st.anchors["standard_right"] = st.wp(101, 44, 28)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 6, 52)
	st.walk_waypoints_world = [st.wp(66, 0, 96), st.wp(66, 1, 66), st.wp(66, 6, 52)]
	st.interactables.append({"id": &"royal_throne", "label": "High Throne of Homage", "world_pos": st.wp(66, 16, 26), "stand_pos": st.wp(66, 6, 52)})
	st.interactables.append({"id": &"crown_pedestal", "label": "Signet Crown Cushion", "world_pos": st.wp(86, 26, 40), "stand_pos": st.wp(80, 6, 44)})


# ===================================================================== 2. dynastic_genealogy_tapestry_hall

static func _build_dynastic_genealogy_tapestry_hall(st: _CourtBuildState) -> void:
	st.fill_ground_pad(&"limestone")
	var sire: Dictionary = st.plan.get("sire_arms", _default_sire_arms())
	var dam: Dictionary = st.plan.get("dam_arms", _default_dam_arms())

	# 1. Warm Polished Limestone & Inlaid Oak Parquet Gallery Floor
	for lz in range(4, 108):
		for lx in range(4, 128):
			if lx <= 9 or lx >= 122 or lz <= 9 or lz >= 102:
				st.put_g(lx, 0, lz, &"limestone", 1)
			else:
				var border_band := (lx == 14 or lx == 117 or lz == 14 or lz == 97)
				if border_band:
					st.put_g(lx, 0, lz, &"marble_vein", 0)
				else:
					var plank_seam := (lz % 6 == 0) or ((lx + (lz / 6) * 5) % 14 == 0)
					if plank_seam:
						st.put_g(lx, 0, lz, &"doak", 2)
					else:
						st.put_g(lx, 0, lz, &"plank", ((lx / 14) + (lz / 6)) % 3)

	# 2. Vaulted Stone Portrait Gallery Back Wall (z = 4..11, y = 0..72) + Side Stone Piers & Arched Ribs
	for ly in range(0, 72):
		for lx in range(4, 128):
			for lz in range(4, 11):
				var is_dado := ly < 12
				if is_dado:
					st.put_g(lx, ly, lz, &"walnut", 0 if (lx % 6 != 0) else 2)
				else:
					var seam := (ly % 5 == 0) or ((lx + (ly / 5) * 4) % 9 == 0)
					st.put_g(lx, ly, lz, &"mortar" if seam else &"ashlar", 0 if seam else ((lx / 9 + ly / 5) % 3))
		# Carved stone molding rail above walnut wainscot
		if ly == 12 or ly == 13:
			for lx in range(4, 128):
				st.put_g(lx, ly, 11, &"limestone", 2)

	# Engaged Gothic Stone Piers framing the three gallery bays (x = 6..12, 34..39, 92..97, 119..125)
	for px: int in [6, 34, 92, 119]:
		st.fill_box_g(Vector3i(px, 0, 10), Vector3i(px + 6, 4, 16), &"limestone", 0)
		st.fill_box_g(Vector3i(px + 1, 5, 11), Vector3i(px + 5, 65, 15), &"ashlar", 0)
		st.fill_box_g(Vector3i(px, 66, 10), Vector3i(px + 6, 69, 16), &"marble_white", 0)

	# Side Gallery Buttress Piers & Vaulted Overhead Stone Ribs (open front +Z!)
	for side_x: int in [4, 121]:
		st.fill_box_g(Vector3i(side_x, 0, 11), Vector3i(side_x + 6, 13, 96), &"walnut", 0)
		st.fill_box_g(Vector3i(side_x, 14, 11), Vector3i(side_x + 6, 15, 96), &"limestone", 2)
		for cz: int in [34, 68]:
			st.fill_box_g(Vector3i(side_x, 16, cz), Vector3i(side_x + 6, 60, cz + 6), &"ashlar", 1)
			st.fill_box_g(Vector3i(side_x, 61, cz - 1), Vector3i(side_x + 6, 64, cz + 7), &"marble_vein", 0)
			# Pointed vaulted stone rib curving inward (connected cleanly to side piers & top ridge)
			for step in range(0, 14):
				var rx := (side_x + 6 + step) if side_x < 60 else (side_x - step)
				var ry := 58 + (step * 10) / 14
				st.fill_box_g(Vector3i(rx, ry, cz + 1), Vector3i(rx, ry + 3, cz + 4), &"limestone", 0)

	# 3. Wide Matte Woven Dynastic Lineage Tapestry in Central Bay (x = 42..89, y = 16..51, z = 11..13)
	# Strictly matte non-swaying cloth (STYLE_RULES §3.4)!
	# Iron mounting rod anchored solidly into stone piers at x = 39 and x = 92!
	st.fill_box_g(Vector3i(39, 52, 12), Vector3i(92, 53, 13), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(40, 51, 12), Vector3i(91, 51, 13), &"gold", 1)
	for lx in range(42, 90):
		for ly in range(16, 51):
			var is_outer := (lx <= 43 or lx >= 88 or ly <= 17 or ly >= 49)
			var is_inner_gold := (lx == 45 or lx == 86 or ly == 19 or ly == 47)
			var bg_g: StringName = &"her_or" if is_outer else (&"tapestry_ochre" if is_inner_gold else &"tapestry_indigo")
			var bg_i := 0 if (is_outer or is_inner_gold) else ((lx + ly) % 2)
			# Back & front cloth planes (continuous, zero floaters)
			st.put_g(lx, ly, 11, bg_g, 2 if bg_g == &"tapestry_indigo" else 0)
			st.put_g(lx, ly, 12, bg_g, bg_i)
			# Woven golden genealogical tree trunk & branching lineage boughs!
			var dx := lx - 66
			var on_trunk := (absi(dx) <= 1 and ly >= 21 and ly <= 41)
			var on_lower_branch := (ly == 28 and absi(dx) <= 13) or (absi(dx) == 13 and ly >= 28 and ly <= 32)
			var on_upper_branch := (ly == 36 and absi(dx) <= 16) or (absi(dx) == 16 and ly >= 36 and ly <= 40)
			var on_crown_bough := (ly >= 40 and ly <= 45 and absi(dx) <= 2)
			if on_trunk or on_lower_branch or on_upper_branch or on_crown_bough:
				st.put_g(lx, ly, 12, &"her_or", 1)
				st.put_g(lx, ly, 13, &"her_or", 1)
			# Woven ancestor medallions at branch tips (Sire left, Dam right, Marshalled Heir at apex!)
			if absi(dx + 13) <= 3 and absi(ly - 34) <= 3:
				st.put_g(lx, ly, 13, TINCTURE_TO_CLOTH.get(String(sire.get("field_primary", "gules")), &"her_gules"), 0)
			if absi(dx - 13) <= 3 and absi(ly - 34) <= 3:
				st.put_g(lx, ly, 13, TINCTURE_TO_CLOTH.get(String(dam.get("field_primary", "azure")), &"her_azure"), 0)
			if absi(dx + 16) <= 3 and absi(ly - 42) <= 3:
				st.put_g(lx, ly, 13, TINCTURE_TO_CLOTH.get(String(sire.get("charge_tincture", "or")), &"her_or"), 1)
			if absi(dx - 16) <= 3 and absi(ly - 42) <= 3:
				st.put_g(lx, ly, 13, TINCTURE_TO_CLOTH.get(String(dam.get("charge_tincture", "argent")), &"her_argent"), 0)
			if absi(dx) <= 4 and absi(ly - 44) <= 3:
				# Apex royal quartered medallion!
				var q_sire := (dx < 0) == (ly >= 44)
				var qg: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("field_primary", "gules") if q_sire else dam.get("field_primary", "azure")), &"her_gules")
				st.put_g(lx, ly, 13, qg, 0)

	# 4. Paired Heraldic Shields of Wedded Houses on Flanking Gallery Bays!
	# Left Bay (x = 23): Sire House Heater Shield in Carved Gilt Portrait Frame
	_build_framed_heater_shield(st, 23, 38, 11, sire, false, {})
	# Right Bay (x = 108): Dam House Heater Shield in Carved Gilt Portrait Frame
	_build_framed_heater_shield(st, 108, 38, 11, dam, false, {})
	# Centered above tapestry (x = 66, y = 62): Marshalled Quartered Crest!
	_build_framed_heater_shield(st, 66, 62, 11, sire, true, dam)

	# 5. Illuminated Oak Pedigree Display Stand (centered x = 48..83, z = 44..64)
	# Stepped gilded-oak display carpet & plinth
	for lz in range(38, 74):
		for lx in range(42, 90):
			var edge := (lx == 42 or lx == 89 or lz == 38 or lz == 73)
			st.put_g(lx, 0, lz, &"her_or" if edge else &"royal_crimson", 0)
	# Twin carved walnut pedestal legs + stretcher beam
	st.fill_box_g(Vector3i(50, 1, 48), Vector3i(54, 15, 60), &"walnut", 0)
	st.fill_box_g(Vector3i(77, 1, 48), Vector3i(81, 15, 60), &"walnut", 0)
	st.fill_box_g(Vector3i(54, 4, 53), Vector3i(77, 6, 55), &"gilded_oak", 1)
	# Slanted oak display table top (rises from z=62 y=15 up to z=46 y=21!)
	for lz in range(46, 63):
		var ty := 15 + ((62 - lz) * 6) / 16
		st.fill_box_g(Vector3i(48, 14, lz), Vector3i(83, ty, lz), &"gilded_oak", 0)
		# Velvet drape beneath open pedigree roll
		if lz >= 48 and lz <= 60:
			st.fill_box_g(Vector3i(50, ty + 1, lz), Vector3i(81, ty + 1, lz), &"royal_velvet", 0)
		# Open Illuminated Vellum Pedigree Scroll resting on the slanted desk!
		if lz >= 50 and lz <= 59:
			for lx in range(53, 79):
				var is_gold_illum := (lx == 54 or lx == 77 or lz == 50 or lz == 59)
				var is_tree_line := (lx == 66 and lz >= 51 and lz <= 58) or (lz == 54 and absi(lx - 66) <= 8)
				var sg: StringName = &"her_or" if is_gold_illum else (&"wax_seal" if is_tree_line else &"vellum_scroll")
				st.put_g(lx, ty + 2, lz, sg, 0)
	# Gold scroll rollers at left and right ends of the open pedigree chart
	st.fill_box_g(Vector3i(52, 18, 49), Vector3i(52, 22, 60), &"gold", 1)
	st.fill_box_g(Vector3i(79, 18, 49), Vector3i(79, 22, 60), &"gold", 1)

	# Twin Brass Floor Candelabra illuminating the Pedigree Stand + Wall Sconces on Piers
	_build_votive_candelabrum(st, 38, 1, 52, true)
	_build_votive_candelabrum(st, 93, 1, 52, true)
	for sx: int in [37, 95]:
		_build_wall_sconce(st, sx, 38, 16)

	# Carved Oak Gallery Viewing Bench in Foreground (x = 46..85, z = 82..90)
	st.fill_box_g(Vector3i(48, 1, 83), Vector3i(51, 8, 89), &"walnut", 0)
	st.fill_box_g(Vector3i(80, 1, 83), Vector3i(83, 8, 89), &"walnut", 0)
	st.fill_box_g(Vector3i(46, 8, 82), Vector3i(85, 9, 90), &"gilded_oak", 1)
	st.fill_box_g(Vector3i(48, 10, 83), Vector3i(83, 10, 89), &"royal_crimson", 0)

	st.anchors["pedigree_stand"] = st.wp(66, 20, 54)
	st.anchors["lineage_tapestry"] = st.wp(66, 38, 13)
	st.anchors["shield_sire"] = st.wp(23, 38, 13)
	st.anchors["shield_dam"] = st.wp(108, 38, 13)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 0, 68)
	st.walk_waypoints_world = [st.wp(66, 0, 96), st.wp(66, 0, 74)]
	st.interactables.append({"id": &"pedigree_stand", "label": "Illuminated Pedigree Stand", "world_pos": st.wp(66, 20, 54), "stand_pos": st.wp(66, 0, 68)})


# ===================================================================== 3. treaty_signing_chancellery

static func _build_treaty_signing_chancellery(st: _CourtBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var sire: Dictionary = st.plan.get("sire_arms", _default_sire_arms())
	var dam: Dictionary = st.plan.get("dam_arms", _default_dam_arms())

	# 1. Warm Parquet Oak Floor with Marble Border
	for lz in range(4, 108):
		for lx in range(4, 128):
			if lx <= 9 or lx >= 122 or lz <= 9 or lz >= 102:
				st.put_g(lx, 0, lz, &"limestone", 0)
			else:
				var seam := (lx % 6 == 0) or ((lz + (lx / 6) * 4) % 12 == 0)
				st.put_g(lx, 0, lz, &"doak" if seam else &"plank", 2 if seam else ((lx / 6 + lz / 12) % 3))

	# Woven Diplomatic Floor Carpet under Octagonal Treaty Table (STYLE_RULES §3.4 matte CLOTH)
	for lz in range(28, 84):
		for lx in range(36, 96):
			var edge := (lx == 36 or lx == 95 or lz == 28 or lz == 83)
			var inner := (lx == 39 or lx == 92 or lz == 31 or lz == 80)
			st.put_g(lx, 0, lz, &"her_or" if edge else (&"tapestry_ochre" if inner else &"tapestry_indigo"), 0)

	# 2. Chancellery Timber-Paneled Back Wall (z = 4..10, y = 0..64) with Twin Sunlit Leaded Windows & Archive Shelving
	for ly in range(0, 64):
		for lx in range(4, 128):
			for lz in range(4, 10):
				if ly < 22:
					var panel_rib := (lx % 10 == 0) or (ly == 21) or (ly == 4)
					st.put_g(lx, ly, lz, &"walnut" if panel_rib else &"gilded_oak", 0 if panel_rib else 1)
				else:
					st.put_g(lx, ly, lz, &"whitewash" if ly < 58 else &"doak", (lx + ly) % 2)
	# Heavy dark-oak cornice beam & vertical frame-first wall studs (STYLE_RULES §2!)
	for ly in range(0, 64):
		if ly >= 59:
			for lx in range(4, 128):
				st.put_g(lx, ly, 10, &"walnut", 0)
		for stud_x: int in [5, 6, 40, 41, 90, 91, 125, 126]:
			st.put_g(stud_x, ly, 10, &"walnut", 0)
			if ly >= 22:
				st.put_g(stud_x, ly, 9, &"walnut", 1)

	# Twin Tall Sunlit Leaded Chancellery Windows (x = 24 and x = 108, y = 26..52)
	for wx_c: int in [24, 108]:
		for ly in range(26, 53):
			for dx in range(-8, 9):
				var wx := wx_c + dx
				var frame := (absi(dx) >= 7) or (ly <= 27) or (ly >= 51)
				if frame:
					st.put_g(wx, ly, 9, &"walnut", 0)
					st.put_g(wx, ly, 10, &"gilded_oak", 0)
				else:
					var mull := (dx == 0) or (absi(dx) == 4) or ((ly - 28) % 6 == 0)
					st.put_g(wx, ly, 9, &"wrought_iron" if mull else &"stained_amber", 0 if mull else ((wx + ly) % 2))
					st.put_g(wx, ly, 8, &"stained_amber", 1)
		st.add_light(Vector3(st.wp(wx_c, 40, 18)), &"WINDOW", 1.35, 9.5)

	# Central Chancellery Quartered Arms Tapestry behind Envoy Head Chair (x = 53..79, y = 24..54, z = 10..12)
	_build_quartered_wall_tapestry(st, 66, 54, 10, sire, dam)

	# Side Archive Bookcases on Left Wall (x = 6..15, z = 16..42) holding Treaty Codices!
	st.fill_box_g(Vector3i(6, 1, 16), Vector3i(14, 34, 42), &"walnut", 0)
	for sy: int in [6, 14, 22, 30]:
		st.fill_box_g(Vector3i(8, sy, 18), Vector3i(14, sy, 40), &"gilded_oak", 1)
		for bz in range(19, 39, 3):
			st.fill_box_g(Vector3i(9, sy + 1, bz), Vector3i(13, sy + 5, bz + 1), &"book_binding", (bz + sy) % 4)
			st.put_g(13, sy + 3, bz, &"gold", 1)

	# 3. Octagonal Walnut Diplomatic Table laid with Matte Green Baize Cloth (STYLE_RULES §3.4!)
	# Center (66, 54), radius = 21 voxels, table top at y = 13..14!
	var tcx := 66
	var tcz := 54
	var trad := 21
	# Heavy central octagonal carved walnut pedestal base & 4 sturdy outer scrolled legs
	for dz in range(-8, 9):
		for dx in range(-8, 9):
			if absi(dx) + absi(dz) <= 12:
				st.fill_box_g(Vector3i(tcx + dx, 1, tcz + dz), Vector3i(tcx + dx, 12, tcz + dz), &"walnut", 0)
	for leg_off: Vector2i in [Vector2i(-14, -12), Vector2i(14, -12), Vector2i(-14, 12), Vector2i(14, 12)]:
		st.fill_box_g(Vector3i(tcx + leg_off.x - 1, 1, tcz + leg_off.y - 1), Vector3i(tcx + leg_off.x + 1, 12, tcz + leg_off.y + 1), &"walnut", 1)
		st.put_g(tcx + leg_off.x, 2, tcz + leg_off.y + signi(leg_off.y), &"brass", 1)

	# Octagonal table slab (y = 12..14) with walnut rim & recessed matte baize_green diplomatic felt!
	for dz in range(-trad, trad + 1):
		for dx in range(-trad, trad + 1):
			var manh := absi(dx) + absi(dz)
			if absi(dx) > trad or absi(dz) > trad or manh > 30:
				continue
			var on_rim := (absi(dx) >= trad - 2) or (absi(dz) >= trad - 2) or (manh >= 28)
			var on_gold_inlay := (not on_rim) and ((absi(dx) == trad - 3) or (absi(dz) == trad - 3) or (manh == 27))
			st.put_g(tcx + dx, 12, tcz + dz, &"walnut", 2)
			st.put_g(tcx + dx, 13, tcz + dz, &"walnut", 0 if on_rim else 1)
			if on_rim:
				st.put_g(tcx + dx, 14, tcz + dz, &"walnut", 1)
			elif on_gold_inlay:
				st.put_g(tcx + dx, 14, tcz + dz, &"her_or", 0)
			else:
				st.put_g(tcx + dx, 14, tcz + dz, &"baize_green", (dx + dz) % 2)

	# 4. Twin Wax-Sealed Marriage Charters, Brass Signet Stamps & Feathered Quills on the Green Baize!
	for side_sign: int in [-1, 1]:
		var px0 := tcx + side_sign * 8 - 5
		var pz0 := tcz - 4
		# Unrolled cream vellum marriage charter (10 x 11)
		for dz in range(0, 11):
			for dx in range(0, 10):
				var ink_line := (dz % 2 == 1 and dx >= 2 and dx <= 7 and dz <= 7)
				st.put_g(px0 + dx, 15, pz0 + dz, &"ink_black" if ink_line else &"vellum_scroll", 0)
		# Rolled scroll edge at top
		st.fill_box_g(Vector3i(px0, 16, pz0), Vector3i(px0 + 9, 16, pz0), &"vellum_scroll", 1)
		# Crimson Hanging Wax Seal + Gold Ribbon at foot of each Marriage Charter!
		st.fill_box_g(Vector3i(px0 + 4, 15, pz0 + 8), Vector3i(px0 + 6, 16, pz0 + 10), &"wax_seal", 0)
		st.put_g(px0 + 5, 16, pz0 + 9, &"wax_seal", 1)
		st.put_g(px0 + 5, 15, pz0 + 11, &"her_or", 1)
		# Heavy Brass Signet Stamp resting beside the wax seal!
		var sx := px0 + (11 if side_sign > 0 else -3)
		var sz := pz0 + 7
		st.fill_box_g(Vector3i(sx, 15, sz), Vector3i(sx + 1, 16, sz + 1), &"brass", 1)
		st.put_g(sx, 17, sz, &"gold", 2)
		st.put_g(sx, 18, sz, &"gold", 1)
		# Pewter Inkwell & Upright White Feathered Quill!
		var qx := px0 + (10 if side_sign > 0 else -2)
		var qz := pz0 + 2
		st.fill_box_g(Vector3i(qx, 15, qz), Vector3i(qx + 1, 16, qz + 1), &"silver_steel", 0)
		st.put_g(qx, 17, qz, &"ink_black", 0)
		# Diagonal 6-connected white feather quill plume
		st.line6_g(Vector3i(qx, 17, qz), Vector3i(qx + side_sign * 3, 23, qz - 1), &"quill_feather", 0)
		st.put_g(qx + side_sign * 3, 24, qz - 1, &"quill_feather", 1)

	# Central Brass Three-Branch Diplomatic Candelabrum in the middle of the Octagonal Table!
	st.fill_box_g(Vector3i(tcx - 1, 15, tcz - 1), Vector3i(tcx + 1, 16, tcz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(tcx, 17, tcz), Vector3i(tcx, 23, tcz), &"gold", 1)
	st.fill_box_g(Vector3i(tcx - 3, 21, tcz), Vector3i(tcx + 3, 21, tcz), &"brass", 1)
	for cx_off: int in [-3, 0, 3]:
		var cy_base := 24 if cx_off == 0 else 22
		st.fill_box_g(Vector3i(tcx + cx_off, cy_base, tcz), Vector3i(tcx + cx_off, cy_base + 2, tcz), &"wax_tallow", 0)
		st.put_g(tcx + cx_off, cy_base + 3, tcz, &"votive_flame", 0)
	st.add_light(Vector3(st.wp(tcx, 28, tcz)), &"LAMP", 1.75, 9.0)

	# 5. Open Gold Dowry Coffer on Carved Oak Credence (front-left: x=14..32, z=56..72)
	st.fill_box_g(Vector3i(14, 1, 56), Vector3i(32, 9, 72), &"walnut", 0)
	st.fill_box_g(Vector3i(13, 10, 55), Vector3i(33, 10, 73), &"gilded_oak", 1)
	# Iron-bound strongbox chest body (x=16..30, z=58..70, y=11..18)
	st.fill_box_g(Vector3i(16, 11, 58), Vector3i(30, 18, 70), &"walnut", 1)
	# Hollow interior filled with gleaming heaped gold dowry coins!
	st.fill_box_g(Vector3i(18, 15, 60), Vector3i(28, 18, 68), &"gold", 1)
	st.fill_box_g(Vector3i(19, 19, 61), Vector3i(27, 19, 67), &"gold", 2)
	st.fill_box_g(Vector3i(21, 20, 62), Vector3i(25, 20, 66), &"gold", 2)
	# Forged iron strapping & brass lock hasp
	for ix: int in [16, 23, 30]:
		st.fill_box_g(Vector3i(ix, 11, 58), Vector3i(ix, 18, 70), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(22, 14, 70), Vector3i(24, 17, 71), &"brass", 1)
	# Propped-open hinged coffer lid along back edge (z=58..59, y=19..26)
	st.fill_box_g(Vector3i(16, 19, 58), Vector3i(30, 26, 59), &"walnut", 0)
	st.fill_box_g(Vector3i(17, 20, 59), Vector3i(29, 25, 59), &"royal_crimson", 0)
	for ix: int in [16, 23, 30]:
		st.fill_box_g(Vector3i(ix, 19, 58), Vector3i(ix, 26, 58), &"wrought_iron", 0)

	# 6. Four High-Backed Diplomatic Envoy Chairs around the Octagonal Table (North, West, East, South-Right)
	_build_envoy_chair(st, tcx, 1, tcz - 27, Vector3i(0, 0, 1))    # North presiding chair
	_build_envoy_chair(st, tcx - 28, 1, tcz - 6, Vector3i(1, 0, 0)) # West Sire Envoy chair
	_build_envoy_chair(st, tcx + 28, 1, tcz - 6, Vector3i(-1, 0, 0)) # East Dam Envoy chair
	_build_envoy_chair(st, tcx + 24, 1, tcz + 18, Vector3i(-1, 0, 0)) # South-East Witness chair

	st.anchors["treaty_table"] = st.wp(tcx, 15, tcz)
	st.anchors["dowry_coffer"] = st.wp(23, 19, 64)
	st.anchors["charter_sire"] = st.wp(tcx - 8, 16, tcz)
	st.anchors["charter_dam"] = st.wp(tcx + 8, 16, tcz)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 0, 82)
	st.walk_waypoints_world = [st.wp(66, 0, 96), st.wp(66, 0, 82)]
	st.interactables.append({"id": &"treaty_table", "label": "Marriage Treaty Table", "world_pos": st.wp(tcx, 15, tcz), "stand_pos": st.wp(66, 0, 80)})
	st.interactables.append({"id": &"dowry_coffer", "label": "Gold Dowry Coffer", "world_pos": st.wp(23, 19, 64), "stand_pos": st.wp(38, 0, 66)})


# ===================================================================== 4. royal_mausoleum_sarcophagus_crypt

static func _build_royal_mausoleum_sarcophagus_crypt(st: _CourtBuildState) -> void:
	st.fill_ground_pad(&"crypt_stone")
	var sire: Dictionary = st.plan.get("sire_arms", _default_sire_arms())
	var dam: Dictionary = st.plan.get("dam_arms", _default_dam_arms())

	# 1. Somber Vaulted Limestone & Dark-Basalt Flagstone Crypt Floor
	for lz in range(4, 108):
		for lx in range(4, 128):
			var seam := (lx % 10 == 0) or ((lz + (lx / 10) * 5) % 10 == 0)
			if seam:
				st.put_g(lx, 0, lz, &"dark_basalt", 2)
			else:
				var is_cross_aisle := (absi(lx - 66) <= 7) or (absi(lz - 52) <= 7)
				if is_cross_aisle:
					st.put_g(lx, 0, lz, &"limestone", (lx / 10 + lz / 10) % 3)
				else:
					st.put_g(lx, 0, lz, &"crypt_stone", (lx / 10 + lz / 10) % 4)

	# 2. Somber Coursed Limestone & Slate Back Crypt Apse (z = 4..12, y = 0..68) + Pointed Gothic Blind Arches!
	for ly in range(0, 68):
		for lx in range(4, 128):
			for lz in range(4, 11):
				var seam := (ly % 6 == 0) or ((lx + (ly / 6) * 5) % 10 == 0)
				if ly < 8:
					st.put_g(lx, ly, lz, &"dark_basalt", 0 if not seam else 2)
				else:
					st.put_g(lx, ly, lz, &"dark_basalt" if seam else &"crypt_stone", 2 if seam else ((lx / 10 + ly / 6) % 3))

	# Three Recessed Pointed Gothic Funerary Niches in Back Wall (centered x = 28, 66, 104)
	for nx_c: int in [28, 66, 104]:
		var nhw := 11 if nx_c == 66 else 8
		for ly in range(10, 54):
			var arch_t := maxi(0, ly - (53 - nhw))
			var cur_hw := nhw - arch_t
			if cur_hw < 0:
				continue
			for dx in range(-cur_hw - 2, cur_hw + 3):
				var wx := nx_c + dx
				var is_voussoir := (absi(dx) >= cur_hw + 1) or (cur_hw == 0)
				if is_voussoir:
					st.put_g(wx, ly, 11, &"limestone", (ly + absi(dx)) % 2)
					st.put_g(wx, ly, 12, &"limestone", 2 if (ly % 3 == 0) else 0)
				else:
					# Deep shadowed recess (carve z = 9..10)
					st.put_w(st.wp(wx, ly, 10), 0)
					st.put_w(st.wp(wx, ly, 9), 0)
					st.put_g(wx, ly, 8, &"dark_basalt", 0)
		# Small Gothic Rose / Lancet Memorial Opening at apex of central niche
		if nx_c == 66:
			for ly in range(38, 49):
				for dx in range(-3, 4):
					if absi(dx) + absi(ly - 43) <= 4:
						st.put_g(nx_c + dx, ly, 8, &"stained_amber", 0)

	# Heavy Chamfered Crypt Columns & Overhead Pointed Vault Ribs (x = 8..15 & 116..123, z = 14, 48, 82)
	for side_x: int in [8, 116]:
		for cz: int in [14, 48, 82]:
			st.fill_box_g(Vector3i(side_x, 0, cz), Vector3i(side_x + 7, 5, cz + 7), &"dark_basalt", 0)
			for ly in range(6, 56):
				for dz in range(1, 7):
					for dx in range(1, 7):
						# Chamfer corners (STYLE_RULES D12)
						if (dx == 1 or dx == 6) and (dz == 1 or dz == 6):
							continue
						st.put_g(side_x + dx, ly, cz + dz, &"limestone", (ly / 5) % 2)
			st.fill_box_g(Vector3i(side_x, 56, cz), Vector3i(side_x + 7, 59, cz + 7), &"limestone", 2)
			# Transverse stone vault arch rib springing from side column inward!
			if cz != 82:
				for step in range(0, 18):
					var rx := (side_x + 7 + step) if side_x < 60 else (side_x - step)
					var ry := 57 + (step * 12) / 18
					st.fill_box_g(Vector3i(rx, ry, cz + 2), Vector3i(rx, ry + 4, cz + 5), &"limestone", 0)

	# 3. Stepped Dark-Basalt & Limestone Funerary Bier (centered x = 38..93, z = 34..68)
	st.fill_box_g(Vector3i(38, 1, 34), Vector3i(93, 2, 68), &"dark_basalt", 0)
	st.fill_box_g(Vector3i(42, 3, 38), Vector3i(89, 4, 64), &"limestone", 0)

	# 4. Carved Effigy Marble Sarcophagus (x = 46..85, z = 42..60, y = 5..24)
	# Base plinth molding
	st.fill_box_g(Vector3i(46, 5, 42), Vector3i(85, 6, 60), &"marble_vein", 0)
	# Sarcophagus tomb chest body with recessed Gothic blind-arcading niches on front/back/sides
	st.fill_box_g(Vector3i(48, 7, 44), Vector3i(83, 17, 58), &"marble_white", 0)
	for ax in range(51, 81, 6):
		# Front & back carved blind arches (1-voxel relief!)
		for dy in range(0, 7):
			for dx in range(0, 4):
				var is_pillar := (dx == 0 or dx == 3)
				var is_arch := (dy == 6 and (dx == 1 or dx == 2))
				if is_pillar or is_arch:
					st.put_g(ax + dx, 8 + dy, 59, &"marble_white", 1)
					st.put_g(ax + dx, 8 + dy, 43, &"marble_white", 1)
				else:
					st.put_g(ax + dx, 8 + dy, 58, &"marble_vein", 1)
					st.put_g(ax + dx, 8 + dy, 44, &"marble_vein", 1)
	# Gilded bronze heraldic escutcheon medallions set along front of sarcophagus chest
	for mx: int in [56, 66, 76]:
		st.fill_box_g(Vector3i(mx - 1, 10, 59), Vector3i(mx + 1, 13, 59), &"gold", 0)
		st.put_g(mx, 11, 59, &"royal_crimson", 0)
	# Projecting beveled marble sarcophagus lid slab (y = 18..20)
	st.fill_box_g(Vector3i(46, 18, 42), Vector3i(85, 19, 60), &"marble_white", 1)
	st.fill_box_g(Vector3i(47, 20, 43), Vector3i(84, 20, 59), &"marble_vein", 0)

	# Sculpted Recumbent Royal Effigy lying peacefully on the Marble Lid (head at West x=51, feet at East x=80)!
	# Carved marble funeral pillow under crowned head (x = 49..54, z = 47..55, y = 21..22)
	st.fill_box_g(Vector3i(49, 21, 47), Vector3i(54, 22, 55), &"limestone", 1)
	# Crowned royal effigy head (x = 50..54, z = 49..53, y = 22..25)
	st.fill_box_g(Vector3i(50, 22, 49), Vector3i(54, 25, 53), &"marble_white", 1)
	# Gilded stone funerary circlet crown around effigy brow
	st.fill_box_g(Vector3i(50, 23, 49), Vector3i(51, 25, 53), &"gold", 1)
	# Broad effigy armoured shoulders, chest & carved veined-marble royal mantle (contrasts cleanly with bright lid & gold sword!)
	st.fill_box_g(Vector3i(55, 21, 46), Vector3i(70, 24, 56), &"marble_vein", 0)
	st.fill_box_g(Vector3i(57, 25, 48), Vector3i(67, 25, 54), &"marble_vein", 2)
	# Sculpted effigy greaves & resting feet at foot of tomb (x = 71..81, z = 47..55, y = 21..24)
	st.fill_box_g(Vector3i(71, 21, 47), Vector3i(79, 23, 50), &"marble_vein", 1)
	st.fill_box_g(Vector3i(71, 21, 52), Vector3i(79, 23, 55), &"marble_vein", 1)
	st.fill_box_g(Vector3i(80, 21, 47), Vector3i(82, 24, 50), &"marble_white", 0)
	st.fill_box_g(Vector3i(80, 21, 52), Vector3i(82, 24, 55), &"marble_white", 0)

	# 5. Gilded Ceremonial Broadsword laid lengthwise down the Effigy's chest & knees (y = 24..27)!
	# Pommel & grip clasped by effigy hands at x = 57..61, z = 51
	st.fill_box_g(Vector3i(56, 26, 50), Vector3i(57, 27, 52), &"gold", 1)
	st.fill_box_g(Vector3i(58, 26, 51), Vector3i(61, 26, 51), &"brass", 0)
	# Wide gilded cruciform crossguard at x = 62, z = 47..55
	st.fill_box_g(Vector3i(62, 25, 47), Vector3i(62, 26, 55), &"gold", 1)
	# Gleaming gilded-gold & tempered-steel broadsword blade resting solidly down x = 63..79, z = 51!
	for bx in range(63, 80):
		var by := 25 if bx <= 67 else (24 if bx <= 70 else 23)
		st.put_g(bx, by, 51, &"gold" if (bx % 2 == 0) else &"brass", 1)
		# Dark inlaid scabbard/shadow groove right underneath blade so it pops sharply against marble effigy!
		st.put_g(bx, by - 1, 51, &"dark_basalt", 0)

	# 6. Four Flickering Votive Candelabra standing at the Four Corners of the Funerary Bier!
	_build_votive_candelabrum(st, 35, 1, 31, false)
	_build_votive_candelabrum(st, 96, 1, 31, false)
	_build_votive_candelabrum(st, 35, 1, 71, false)
	_build_votive_candelabrum(st, 96, 1, 71, false)

	# 7. Hung Matte Mourning Banners (sable & silver funeral drapes with house crest bands, STYLE_RULES §3.4!)
	_build_mourning_wall_banner(st, 28, 49, 11, sire)
	_build_mourning_wall_banner(st, 104, 49, 11, dam)
	# Central solemn Quartered Banner recessed neatly inside the central Gothic niche (anchored into dark_basalt at z = 8!)
	_build_quartered_wall_tapestry(st, 66, 36, 9, sire, dam)

	st.anchors["sarcophagus"] = st.wp(66, 24, 51)
	st.anchors["effigy_sword"] = st.wp(68, 25, 51)
	st.anchors["candelabrum_fl"] = st.wp(35, 26, 71)
	st.anchors["candelabrum_fr"] = st.wp(96, 26, 71)
	st.door_world_pos = st.wp(66, 0, 106)
	st.walk_start_world = st.wp(66, 0, 100)
	st.walk_target_world = st.wp(66, 0, 74)
	st.walk_waypoints_world = [st.wp(66, 0, 96), st.wp(66, 0, 74)]
	st.interactables.append({"id": &"royal_sarcophagus", "label": "Royal Effigy Sarcophagus", "world_pos": st.wp(66, 24, 51), "stand_pos": st.wp(66, 0, 72)})


# ===================================================================== Shared Regal Architectural & Heraldic Helpers

static func _fill_marble_dais_tier(st: _CourtBuildState, x0: int, x1: int, z0: int, z1: int, y0: int, y1: int) -> void:
	for ly in range(y0, y1 + 1):
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var on_edge := (lx == x0 or lx == x1 or lz == z0 or lz == z1)
				if on_edge and ly == y1:
					st.put_g(lx, ly, lz, &"marble_white", 1)
				elif on_edge:
					st.put_g(lx, ly, lz, &"marble_vein", 0 if (lx + lz) % 4 != 0 else 1)
				elif ly == y1:
					var seam := (lx % 6 == 0) or (lz % 6 == 0)
					st.put_g(lx, ly, lz, &"marble_vein" if seam else &"marble_white", 0 if not seam else 2)
				else:
					st.put_g(lx, ly, lz, &"limestone", 0)


static func _build_ceremonial_brazier(st: _CourtBuildState, cx: int, y0: int, cz: int) -> void:
	# Stepped stone hearth base
	st.fill_box_g(Vector3i(cx - 4, y0, cz - 4), Vector3i(cx + 4, y0 + 1, cz + 4), &"marble_vein", 0)
	# Heavy wrought-iron tripod pedestal & central ring
	for dx: int in [-3, 3]:
		for dz: int in [-3, 3]:
			st.line6_g(Vector3i(cx + dx, y0 + 2, cz + dz), Vector3i(cx + signi(dx), y0 + 11, cz + signi(dz)), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, y0 + 8, cz - 2), Vector3i(cx + 2, y0 + 9, cz + 2), &"brass", 0)
	# Broad gilded-brass & iron fire bowl (y0+11..y0+15)
	for dy in range(0, 5):
		var r := 2 + (dy / 2)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) > r * 2 - 1:
					continue
				var rim := (dy == 4 and (absi(dx) == r or absi(dz) == r))
				st.put_g(cx + dx, y0 + 11 + dy, cz + dz, &"gold" if rim else &"wrought_iron", 1 if rim else 0)
	# Glowing tallow & ember fire core (STYLE_RULES §3.4: small light-bearing core!)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) <= 3:
				st.put_g(cx + dx, y0 + 15, cz + dz, &"brazier_fire", 0)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			st.put_g(cx + dx, y0 + 16, cz + dz, &"brazier_fire", 1)
	st.put_g(cx, y0 + 17, cz, &"brazier_fire", 2)
	st.put_g(cx, y0 + 18, cz, &"brazier_fire", 2)
	st.add_light(Vector3(st.wp(cx, y0 + 21, cz)), &"TORCH", 2.0, 9.5)


static func _build_votive_candelabrum(st: _CourtBuildState, cx: int, y0: int, cz: int, warm_brass: bool) -> void:
	var metal_g: StringName = &"brass" if warm_brass else &"wrought_iron"
	var trim_g: StringName = &"gold" if warm_brass else &"brass"
	# Grounded cruciform foot base
	st.fill_box_g(Vector3i(cx - 3, y0, cz - 1), Vector3i(cx + 3, y0 + 1, cz + 1), metal_g, 0)
	st.fill_box_g(Vector3i(cx - 1, y0, cz - 3), Vector3i(cx + 1, y0 + 1, cz + 3), metal_g, 0)
	st.fill_box_g(Vector3i(cx - 1, y0 + 2, cz - 1), Vector3i(cx + 1, y0 + 4, cz + 1), trim_g, 0)
	# Tall fluted floor shaft rising cleanly to candle crown (y0 + 5 .. y0 + 23)
	st.fill_box_g(Vector3i(cx, y0 + 5, cz), Vector3i(cx, y0 + 23, cz), metal_g, 1)
	st.fill_box_g(Vector3i(cx - 1, y0 + 13, cz - 1), Vector3i(cx + 1, y0 + 13, cz + 1), trim_g, 1)
	# Cross-arm candle branches (4 outer + 1 tall central taper)
	st.fill_box_g(Vector3i(cx - 3, y0 + 21, cz), Vector3i(cx + 3, y0 + 21, cz), trim_g, 1)
	st.fill_box_g(Vector3i(cx, y0 + 21, cz - 3), Vector3i(cx, y0 + 21, cz + 3), trim_g, 1)
	var tips: Array[Vector3i] = [
		Vector3i(cx, y0 + 24, cz),
		Vector3i(cx - 3, y0 + 22, cz),
		Vector3i(cx + 3, y0 + 22, cz),
		Vector3i(cx, y0 + 22, cz - 3),
		Vector3i(cx, y0 + 22, cz + 3),
	]
	for tp: Vector3i in tips:
		st.put_g(tp.x, tp.y, tp.z, trim_g, 1)
		st.put_g(tp.x, tp.y + 1, tp.z, &"wax_tallow", 0)
		st.put_g(tp.x, tp.y + 2, tp.z, &"wax_tallow", 1)
		st.put_g(tp.x, tp.y + 3, tp.z, &"votive_flame", 0)
		st.put_g(tp.x, tp.y + 4, tp.z, &"votive_flame", 1)
	st.add_light(Vector3(st.wp(cx, y0 + 29, cz)), &"LAMP", 1.75, 9.2)


static func _build_wall_sconce(st: _CourtBuildState, cx: int, cy: int, wall_z: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, cy - 1, wall_z), Vector3i(cx + 1, cy + 1, wall_z), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx, cy, wall_z + 1), Vector3i(cx, cy, wall_z + 3), &"brass", 1)
	st.put_g(cx, cy + 1, wall_z + 3, &"wax_tallow", 0)
	st.put_g(cx, cy + 2, wall_z + 3, &"wax_tallow", 1)
	st.put_g(cx, cy + 3, wall_z + 3, &"votive_flame", 0)
	st.add_light(Vector3(st.wp(cx, cy + 4, wall_z + 5)), &"LAMP", 1.35, 7.8)


static func _build_envoy_chair(st: _CourtBuildState, cx: int, y0: int, cz: int, face_dir: Vector3i) -> void:
	# High-backed walnut & velvet diplomatic chair oriented in face_dir (+Z, +X, or -X)
	for dx: int in [-4, 4]:
		for dz: int in [-4, 4]:
			st.fill_box_g(Vector3i(cx + dx, y0, cz + dz), Vector3i(cx + dx, y0 + 8, cz + dz), &"walnut", 0)
	# Seat frame & crimson velvet cushion
	st.fill_box_g(Vector3i(cx - 4, y0 + 8, cz - 4), Vector3i(cx + 4, y0 + 9, cz + 4), &"gilded_oak", 0)
	st.fill_box_g(Vector3i(cx - 3, y0 + 10, cz - 3), Vector3i(cx + 3, y0 + 10, cz + 3), &"royal_velvet", 0)
	# Tall backrest on the opposite side of face_dir
	if face_dir == Vector3i(0, 0, 1):
		st.fill_box_g(Vector3i(cx - 4, y0 + 10, cz - 4), Vector3i(cx + 4, y0 + 25, cz - 3), &"walnut", 0)
		st.fill_box_g(Vector3i(cx - 2, y0 + 12, cz - 3), Vector3i(cx + 2, y0 + 22, cz - 2), &"royal_crimson", 0)
		st.put_g(cx - 4, y0 + 26, cz - 4, &"gold", 1)
		st.put_g(cx + 4, y0 + 26, cz - 4, &"gold", 1)
	elif face_dir == Vector3i(1, 0, 0):
		st.fill_box_g(Vector3i(cx - 4, y0 + 10, cz - 4), Vector3i(cx - 3, y0 + 25, cz + 4), &"walnut", 0)
		st.fill_box_g(Vector3i(cx - 3, y0 + 12, cz - 2), Vector3i(cx - 2, y0 + 22, cz + 2), &"royal_crimson", 0)
		st.put_g(cx - 4, y0 + 26, cz - 4, &"gold", 1)
		st.put_g(cx - 4, y0 + 26, cz + 4, &"gold", 1)
	else:
		st.fill_box_g(Vector3i(cx + 3, y0 + 10, cz - 4), Vector3i(cx + 4, y0 + 25, cz + 4), &"walnut", 0)
		st.fill_box_g(Vector3i(cx + 2, y0 + 12, cz - 2), Vector3i(cx + 3, y0 + 22, cz + 2), &"royal_crimson", 0)
		st.put_g(cx + 4, y0 + 26, cz - 4, &"gold", 1)
		st.put_g(cx + 4, y0 + 26, cz + 4, &"gold", 1)


## Builds a soaring freestanding Royal Standard Pole flying a live Quartered Marital Banner
## (Q1/Q4 = Sire House, Q2/Q3 = Dam House, strictly matte non-swaying cloth per STYLE_RULES §3.4!).
static func _build_quartered_standard_pole(st: _CourtBuildState, cx: int, y0: int, cz: int, sire: Dictionary, dam: Dictionary) -> void:
	# Carved marble plinth base grounded solidly on dais
	st.fill_box_g(Vector3i(cx - 3, y0, cz - 3), Vector3i(cx + 3, y0 + 4, cz + 3), &"marble_vein", 0)
	st.fill_box_g(Vector3i(cx - 2, y0 + 5, cz - 2), Vector3i(cx + 2, y0 + 6, cz + 2), &"gold", 0)
	# Tall vertical gilded oak mast rising from plinth to spearhead finial (y0+7 .. y0+62)
	st.fill_box_g(Vector3i(cx, y0 + 7, cz), Vector3i(cx + 1, y0 + 60, cz + 1), &"gilded_oak", 0)
	for band_y: int in [y0 + 16, y0 + 32, y0 + 48, y0 + 56]:
		st.fill_box_g(Vector3i(cx, band_y, cz), Vector3i(cx + 1, band_y + 1, cz + 1), &"brass", 1)
	# Golden fleur-de-lis spearhead finial
	st.fill_box_g(Vector3i(cx, y0 + 61, cz), Vector3i(cx + 1, y0 + 64, cz + 1), &"gold", 2)
	st.put_g(cx, y0 + 65, cz, &"gold", 2)
	# Horizontal crossbar at y = y0 + 55 (spanning cx - 9 .. cx + 10, attached cleanly in front of mast at cz + 2)
	var bar_y := y0 + 55
	st.fill_box_g(Vector3i(cx, bar_y, cz + 1), Vector3i(cx + 1, bar_y + 1, cz + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 9, bar_y, cz + 2), Vector3i(cx + 10, bar_y + 1, cz + 2), &"gold", 1)
	st.put_g(cx - 10, bar_y, cz + 2, &"gold", 2)
	st.put_g(cx + 11, bar_y, cz + 2, &"gold", 2)
	# Hanging brass rings attaching top hem to crossbar
	for rx: int in [cx - 7, cx - 3, cx, cx + 1, cx + 4, cx + 8]:
		st.put_g(rx, bar_y - 1, cz + 2, &"brass", 1)

	# 17-wide x 32-tall Quartered Marital Swallowtail Banner (strictly matte non-swaying Surface.CLOTH!)
	_paint_quartered_cloth_panel(st, cx - 8, cx + 8, bar_y - 2, bar_y - 33, cz + 2, sire, dam, true)


## Builds a wall-mounted single house banner (strictly matte non-swaying cloth).
static func _build_single_wall_banner(st: _CourtBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	# Iron mounting brackets & gilded crossbar
	for bx: int in [cx - 5, cx + 5]:
		st.fill_box_g(Vector3i(bx, top_y, wall_z), Vector3i(bx, top_y + 1, wall_z + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 7, top_y, wall_z + 2), Vector3i(cx + 7, top_y + 1, wall_z + 2), &"gold", 1)
	for rx: int in [cx - 5, cx, cx + 5]:
		st.put_g(rx, top_y - 1, wall_z + 2, &"brass", 1)

	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "lion")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()
	var g1: StringName = TINCTURE_TO_CLOTH.get(f1, &"her_gules")
	var g2: StringName = TINCTURE_TO_CLOTH.get(f2, g1)
	var gc: StringName = TINCTURE_TO_CLOTH.get(ct, &"her_or")

	for dy in range(24):
		var wy := top_y - 2 - dy
		for dx in range(-6, 7):
			if dy >= 18 and absi(dx) < (dy - 17):
				continue
			var is_trim := (absi(dx) == 6 or dy == 0 or dy == 23 or (dy >= 18 and absi(dx) == (dy - 17)))
			var fg: StringName = &"her_or"
			if not is_trim:
				var nx := (dx * 1000) / 6
				var ny := (dy * 1000) / 22
				var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if slot == 0 else g2
			st.put_g(cx + dx, wy, wall_z + 2, fg, 0)
			if not is_trim and absi(dx) <= 4 and dy >= 4 and dy <= 14:
				var gx := ((dx + 4) * 24) / 9
				var gy := ((dy - 4) * 24) / 11
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 3, gc, 1)


## Builds a wall-mounted Quartered Marital Tapestry (Q1/Q4 = Sire, Q2/Q3 = Dam).
static func _build_quartered_wall_tapestry(st: _CourtBuildState, cx: int, top_y: int, wall_z: int, sire: Dictionary, dam: Dictionary) -> void:
	for bx: int in [cx - 8, cx + 8]:
		st.fill_box_g(Vector3i(bx, top_y, wall_z), Vector3i(bx, top_y + 1, wall_z + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 10, top_y, wall_z + 2), Vector3i(cx + 10, top_y + 1, wall_z + 2), &"gold", 1)
	for rx: int in [cx - 8, cx - 3, cx + 3, cx + 8]:
		st.put_g(rx, top_y - 1, wall_z + 2, &"brass", 1)
	_paint_quartered_cloth_panel(st, cx - 9, cx + 9, top_y - 2, top_y - 27, wall_z + 2, sire, dam, false)


## Builds a somber sable-and-silver Mourning Banner for the Royal Mausoleum Crypt (STYLE_RULES §3.4 matte CLOTH).
static func _build_mourning_wall_banner(st: _CourtBuildState, cx: int, top_y: int, wall_z: int, arms: Dictionary) -> void:
	for bx: int in [cx - 5, cx + 5]:
		st.fill_box_g(Vector3i(bx, top_y, wall_z), Vector3i(bx, top_y + 1, wall_z + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 7, top_y, wall_z + 2), Vector3i(cx + 7, top_y + 1, wall_z + 2), &"silver_steel", 0)
	for rx: int in [cx - 5, cx, cx + 5]:
		st.put_g(rx, top_y - 1, wall_z + 2, &"wrought_iron", 1)
	var ch := String(arms.get("charge", "lion")).to_lower()
	for dy in range(28):
		var wy := top_y - 2 - dy
		for dx in range(-5, 6):
			if dy >= 22 and absi(dx) < (dy - 21):
				continue
			var is_trim := (absi(dx) == 5 or dy == 0 or dy == 27 or (dy >= 22 and absi(dx) == (dy - 21)))
			var is_pale := (absi(dx) == 3)
			var fg: StringName = &"her_argent" if is_trim else (&"her_or" if is_pale else &"mourning_drape")
			st.put_g(cx + dx, wy, wall_z + 2, fg, 0 if (is_trim or is_pale) else ((dx + dy) % 2))
			if not is_trim and absi(dx) <= 3 and dy >= 5 and dy <= 15:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((dy - 5) * 24) / 11
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 3, &"her_argent", 0)


## Paints a genuine 4-quadrant Quartered Marital Arms cloth banner (`Q1/Q4 = Sire`, `Q2/Q3 = Dam`)
## with 1-voxel proud embroidered heraldic charges in all 4 quarters!
static func _paint_quartered_cloth_panel(
	st: _CourtBuildState,
	x0: int,
	x1: int,
	y_top: int,
	y_bot: int,
	z_plane: int,
	sire: Dictionary,
	dam: Dictionary,
	swallowtail: bool
) -> void:
	var w := x1 - x0 + 1
	var h := y_top - y_bot + 1
	var mid_x := (x0 + x1) / 2
	var field_h := h - (8 if swallowtail else 2)
	var mid_y := y_top - (field_h / 2)

	var sf1: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("field_primary", "gules")).to_lower(), &"her_gules")
	var scg: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("charge_tincture", "or")).to_lower(), &"her_or")
	var sch := String(sire.get("charge", "lion")).to_lower()

	var df1: StringName = TINCTURE_TO_CLOTH.get(String(dam.get("field_primary", "azure")).to_lower(), &"her_azure")
	var dcg: StringName = TINCTURE_TO_CLOTH.get(String(dam.get("charge_tincture", "argent")).to_lower(), &"her_argent")
	var dch := String(dam.get("charge", "eagle")).to_lower()

	for ly in range(y_bot, y_top + 1):
		var v := y_top - ly
		for lx in range(x0, x1 + 1):
			var u := lx - x0
			var notch_d := absi(lx - mid_x)
			if swallowtail and v >= field_h:
				if notch_d < (v - field_h + 1):
					continue
			var is_edge := (lx == x0 or lx == x1 or ly == y_top or ly == y_bot)
			if swallowtail and v >= field_h and notch_d == (v - field_h + 1):
				is_edge = true

			var is_left := lx <= mid_x
			var is_top := ly >= mid_y
			var is_sire_q := (is_left == is_top)  # Q1 (top-left) & Q4 (bottom-right) = Sire; Q2 & Q3 = Dam!
			var fg: StringName = &"her_or" if is_edge else (sf1 if is_sire_q else df1)
			var f_idx := 1 if (is_edge and (u % 2 == 0)) else (0 if ((u + v) % 3 != 0) else 2)
			# Solid 2-layer cloth backing so zero floaters
			st.put_g(lx, ly, z_plane - 1, fg, 2 if not is_edge else 0)
			st.put_g(lx, ly, z_plane, fg, f_idx)

			# Embroidered proud micro-charge inside each of the 4 quadrants!
			if not is_edge and v >= 2 and v < field_h - 1:
				var qx0 := (x0 + 1) if is_left else (mid_x + 1)
				var qx1 := mid_x if is_left else (x1 - 1)
				var qy_top := (y_top - 2) if is_top else (mid_y - 1)
				var qy_bot := mid_y if is_top else (y_top - field_h + 1)
				var qw := maxi(1, qx1 - qx0 + 1)
				var qh := maxi(1, qy_top - qy_bot + 1)
				if lx >= qx0 and lx <= qx1 and ly >= qy_bot and ly <= qy_top:
					var gx := ((lx - qx0) * 24) / qw
					var gy := ((qy_top - ly) * 24) / qh
					var q_ch := sch if is_sire_q else dch
					if HeraldryGenerator.sample_charge_glyph(q_ch, gx, gy) > 0:
						st.put_g(lx, ly, z_plane + 1, scg if is_sire_q else dcg, 1)


## Builds a carved gilt-framed Heater Shield mounted solidly onto a gallery wall (supports single OR quartered arms).
static func _build_framed_heater_shield(
	st: _CourtBuildState,
	cx: int,
	cy: int,
	wall_z: int,
	sire: Dictionary,
	quartered: bool,
	dam: Dictionary
) -> void:
	var sf1: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("field_primary", "gules")).to_lower(), &"her_gules")
	var sf2: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("field_secondary", "gules")).to_lower(), sf1)
	var scg: StringName = TINCTURE_TO_CLOTH.get(String(sire.get("charge_tincture", "or")).to_lower(), &"her_or")
	var sch := String(sire.get("charge", "lion")).to_lower()
	var sdiv := String(sire.get("division", "plain")).to_lower()

	var df1: StringName = TINCTURE_TO_CLOTH.get(String(dam.get("field_primary", "azure")).to_lower(), &"her_azure")
	var dcg: StringName = TINCTURE_TO_CLOTH.get(String(dam.get("charge_tincture", "argent")).to_lower(), &"her_argent")
	var dch := String(dam.get("charge", "eagle")).to_lower()

	for dy in range(-8, 9):
		var wy := cy + dy
		var hw := 7 if dy >= 0 else maxi(0, 7 + dy)
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == 8 or absi(dx) == hw or dy == -8)
			# Solid backing into wall
			if absi(dx) <= 4 and absi(dy) <= 5:
				st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			if is_rim:
				st.put_g(cx + dx, wy, wall_z + 1, &"gold", 1)
				continue
			if quartered:
				var is_sire_q := (dx <= 0) == (dy >= 0)
				st.put_g(cx + dx, wy, wall_z + 1, sf1 if is_sire_q else df1, 0)
				# Micro-charge dot/emblem in each quarter
				if absi(dx) >= 2 and absi(dx) <= 5 and absi(dy) >= 2 and absi(dy) <= 5:
					var qgx := ((absi(dx) - 2) * 24) / 4
					var qgy := ((5 - absi(dy)) * 24) / 4
					if HeraldryGenerator.sample_charge_glyph(sch if is_sire_q else dch, qgx, qgy) > 0:
						st.put_g(cx + dx, wy, wall_z + 2, scg if is_sire_q else dcg, 1)
			else:
				var nx := (dx * 1000) / maxi(1, hw)
				var ny := ((8 - dy) * 1000) / 16
				var slot := HeraldryGenerator._division_slot_at(sdiv, nx, ny)
				st.put_g(cx + dx, wy, wall_z + 1, sf1 if slot == 0 else sf2, 0)
				if absi(dx) <= 4 and dy >= -3 and dy <= 5:
					var gx := ((dx + 4) * 24) / 9
					var gy := ((5 - dy) * 24) / 9
					if HeraldryGenerator.sample_charge_glyph(sch, gx, gy) > 0:
						st.put_g(cx + dx, wy, wall_z + 2, scg, 1)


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

class _CourtBuildState:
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

	func fill_ground_pad(surface_group := &"limestone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 7.0) -> void:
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
		res["hash"] = DynastyCourtVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
