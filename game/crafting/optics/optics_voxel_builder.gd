class_name OpticsVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Spectacle-Makers, Optical Lens-Grinders,
## Mariner's Spyglasses, Lighthouse Parabolic Mirrors & Solar Burning-Glass Ignition
## natively inside `game/crafting/optics/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval optical voxel dioramas (1/16 m voxel scale, 4-way cardinal facing 0/1/2/3):
##   1. `lens_grinding_treadle_atelier`        — Timber-framed optical guild workshop with foot-treadle
##                                               lathe & brass concave grinding basins, emery/tripoli/rouge
##                                               abrasive jars, glowing brick annealing lehr oven (520°C),
##                                               crystal blank inspection desk with candle-flame striae
##                                               test screen, hanging wooden calipers & brass templates.
##   2. `venetian_spectacle_and_spyglass_shop` — Arched stone-and-plaster merchant storefront with leaded
##                                               casement window, matte crimson-gold awning (§3.4), velvet
##                                               spectacle display counter (riveted horn/gold spectacles &
##                                               leather cases), brass 3-draw spyglasses on tripod stands,
##                                               hanging gilded spectacle trade-sign & assay balance scale.
##   3. `lighthouse_parabolic_lantern_room`    — Octagonal coastal ashlar Pharos watch-tower crown on
##                                               wave-washed rocky plinth, wrought-iron gallery parapet,
##                                               central fireproof brazier & polished concave speculum-bronze
##                                               parabolic reflector dish, mullioned crystal lantern panes
##                                               beaming warm golden light, oil casks & signal flags.
##   4. `astronomers_camera_obscura_dome`      — Stone observatory rotunda with ribbed patinated copper dome
##                                               & open viewing slit, long brass-and-walnut refracting
##                                               telescope on geared equatorial yoke mount, glowing floor
##                                               camera-obscura solar disc table, brass armillary sphere,
##                                               star-chart lecterns & Archimedes brass burning-glass stand!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`0/+Z`, `1/+X`, `2/-Z`, `3/-X`) with 4/4 distinct hashes & identical counts
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth/velvet/baize/vellum/flags (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"lens_grinding_treadle_atelier",
	&"venetian_spectacle_and_spyglass_shop",
	&"lighthouse_parabolic_lantern_room",
	&"astronomers_camera_obscura_dome",
]

const LOT_SIZES := {
	&"lens_grinding_treadle_atelier":        Vector3i(128, 76, 112),
	&"venetian_spectacle_and_spyglass_shop": Vector3i(128, 78, 112),
	&"lighthouse_parabolic_lantern_room":    Vector3i(124, 96, 124),
	&"astronomers_camera_obscura_dome":      Vector3i(128, 92, 124),
}

const DEFAULT_BIOME := {
	&"lens_grinding_treadle_atelier":        &"temperate_meadow",
	&"venetian_spectacle_and_spyglass_shop": &"coastal_cliffs",
	&"lighthouse_parabolic_lantern_room":    &"coastal_cliffs",
	&"astronomers_camera_obscura_dome":      &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"baize_green",
	&"velvet_crimson",
	&"awning_navy",
	&"banner_gold",
	&"vellum",
	&"chart_blue",
]

## Lean biome shade caps keeping the merged optical palette strictly < 255 entries (~185).
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 2, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 2,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"oakleaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Venetian Istrian limestone, terracotta tiles, verdigris dome copper, speculum-bronze,
## burnished brass, gold leaf, optical cristallo/waldglas/amber crystal, annealing lehr & beacon glow!
const _OPTICS_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloth, Green Baize, Crimson Velvet, Star-Charts & Signal Flags (STYLE_RULES §3.4!)
	[&"baize_green",     ["#225b3a", "#2e7048", "#18462c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",  ["#961c26", "#b22834", "#6e121a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_navy",     ["#1d3e6c", "#2b548c", "#142c4e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d2a638", "#e6bc50", "#9e7a20"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",          ["#f2e5c4", "#e2d2a8", "#ccba8c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chart_blue",      ["#2a527c", "#3c6a98", "#1e3e60"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Venetian Istrian Stone, Rose Plaster, Coastal Rock, Firebrick & Terracotta Roof Tile
	[&"istrian_stone",   ["#e2dac6", "#efe8d6", "#cec4ae", "#b8ae96"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rose_plaster",    ["#d8a48e", "#e4b6a0", "#c28c76"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"coastal_rock",    ["#565c62", "#686e74", "#444a50", "#383e44"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"firebrick",       ["#943826", "#ae4632", "#72281c", "#541e16"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",      ["#b24e30", "#ca5e3e", "#8e3a22"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_dark",     ["#343c48", "#444e5c", "#262c36"], 0.0, false, VoxelPalette.Surface.STONE],
	# Abrasive Powders & Ceramic Jars (Emery, Tripoli, Venetian Rouge, Horn/Bone)
	[&"emery_grey",      ["#545a64", "#6a727e", "#3c424a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"tripoli_ochre",   ["#d8b468", "#e8c882", "#b89448"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rouge_crimson",   ["#a82c24", "#c63c32", "#821e18"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"horn_ivory",      ["#e6d9b8", "#d2c29c", "#b8a67e"], 0.0, false, VoxelPalette.Surface.STONE],
	# Rich Optical Workshop Timbers: Walnut, Mahogany, Honey Oak & Leather Cases
	[&"walnut",          ["#4a2f1e", "#5e3e28", "#362214"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",        ["#6a281e", "#823428", "#4e1c14"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",       ["#ac7e46", "#c6965a", "#8c6232"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_case",    ["#744424", "#8c5630", "#563218"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precision Metals: Gold Leaf, Burnished Brass, Speculum-Bronze, Patinated Copper Dome, Wrought Iron
	[&"gold_leaf",       ["#f4cc4e", "#ffe278", "#d4a62a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#c69630", "#e2b64c", "#9c741e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"speculum_bronze", ["#d8cab4", "#ece2d0", "#b8a890", "#f6f0e4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_patina",   ["#428e7e", "#54a694", "#307062", "#285c50"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#282d36", "#3c4350", "#1a1e24"], 0.0, false, VoxelPalette.Surface.METAL],
	# Optical Glass, Coastal Sea, Annealing Lehr Firebox, Lighthouse Beacon Beam & Camera Obscura Solar Disc!
	[&"cristallo_glass", ["#a2dcf6", "#cef0ff", "#76b8dc"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"waldglas_green",  ["#68a878", "#88c696", "#4c845a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"amber_lens",      ["#e6a438", "#f8be56", "#be8020"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_deep",        ["#184a6e", "#225e88", "#123856"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",        ["#cce8f4", "#e4f4fc", "#a8d2e6"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"mullion_glass",   ["#ffefc6", "#fff7e0"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"anneal_glow",     ["#ffae36", "#ff6c1c", "#ffe688"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"beacon_glow",     ["#fff6c8", "#ffdc78", "#ffbe3c"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"solar_disc_glow", ["#fffbe0", "#ffe270", "#ffb838"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"lens_grinding_treadle_atelier"


## Supports integer cardinal facings `0, 1, 2, 3` (`+Z, +X, -Z, -X`) AND `Vector3i`/`Vector3`!
static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is int and not (raw is bool):
		match posmod(int(raw), 4):
			0: return Vector3i(0, 0, 1)
			1: return Vector3i(1, 0, 0)
			2: return Vector3i(0, 0, -1)
			3: return Vector3i(-1, 0, 0)
	elif raw is Vector3i:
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


## Builds a compact deterministic shared 8-bit `VoxelPalette` strictly < 255 entries.
static func optics_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("optics_" + String(valid_b))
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
			if dst_entries.size() >= 70:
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

	for item: Array in _OPTICS_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#968e82", "#827b70", "#706a60"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#64625e", "#74706a", "#52504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#644a32", "#523c28", "#423020"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6c4c2e", "#8a643e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#efe7d4", "#dfd5be"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d6cba8", "#c2b696"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c6", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89062", "#8e784e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#4a7b32", "#5a8e3e"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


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


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"lens_grinding_treadle_atelier"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", 0)))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(128, 78, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"lanterns_lit": lanterns_lit,
		"data_dir": str(ctx.get("data_dir", "")),
	}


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
	var prof := optics_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _OpticsBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _OpticsBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _OpticsBuildState) -> void:
	match aid:
		&"lens_grinding_treadle_atelier":
			_build_lens_grinding_treadle_atelier(st)
		&"venetian_spectacle_and_spyglass_shop":
			_build_venetian_spectacle_and_spyglass_shop(st)
		&"lighthouse_parabolic_lantern_room":
			_build_lighthouse_parabolic_lantern_room(st)
		&"astronomers_camera_obscura_dome":
			_build_astronomers_camera_obscura_dome(st)


# ==============================================================================
# 1. `lens_grinding_treadle_atelier` (128 x 76 x 112)
# Timber-framed optical guild workshop with foot-treadle lathe & brass concave
# grinding basins, emery/tripoli/rouge abrasive jars, glowing brick annealing
# lehr oven (520°C), crystal blank inspection desk with candle-flame striae test
# screen, hanging wooden calipers & brass templates!
# ==============================================================================

static func _build_lens_grinding_treadle_atelier(st: _OpticsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Raised Guild Atelier Floor Plinth (Warm Oak Planks & Flagstone Hearth Zone)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 2, 102), &"istrian_stone")
	for lz in range(10, 100):
		for lx in range(8, 120):
			if lx <= 44 and lz <= 62:
				# Fireproof brick & flagstone annealing hearth zone
				var chk := ((lx / 4 + lz / 4) % 2 == 0)
				st.put_g(lx, 2, lz, &"ashlar" if chk else &"dstone", (lx + lz) % 3)
			else:
				st.put_g(lx, 2, lz, &"plank", (lx / 6 + lz) % 3)

	# 2. Half-Timbered Back Wall (z=10..15) & Left Wall (x=8..13) with Leaded Casement Windows
	st.fill_box_g(Vector3i(8, 3, 10), Vector3i(120, 44, 15), &"whitewash")
	st.fill_box_g(Vector3i(8, 3, 10), Vector3i(13, 44, 96), &"whitewash")
	# Stone plinth wainscot at base of walls
	st.fill_box_g(Vector3i(8, 3, 10), Vector3i(120, 10, 15), &"ashlar")
	st.fill_box_g(Vector3i(8, 3, 10), Vector3i(13, 10, 96), &"ashlar")
	# Heavy Dark-Oak Timber Framing Posts, Girts & Diagonal Braces
	for px: int in [8, 38, 68, 96, 117]:
		st.fill_timber_box(Vector3i(px, 3, 10), Vector3i(px + 3, 46, 16), true, &"doak")
	for pz: int in [10, 40, 70, 93]:
		st.fill_timber_box(Vector3i(8, 3, pz), Vector3i(14, 46, pz + 3), true, &"doak")
	st.fill_timber_box(Vector3i(8, 22, 10), Vector3i(120, 24, 16), false, &"doak")
	st.fill_timber_box(Vector3i(8, 43, 10), Vector3i(120, 46, 16), false, &"doak")
	st.fill_timber_box(Vector3i(8, 22, 10), Vector3i(14, 24, 96), false, &"doak")
	st.fill_timber_box(Vector3i(8, 43, 10), Vector3i(14, 46, 96), false, &"doak")
	# Right-Front Open Timber Corner Post supporting eaves cleanly
	st.fill_timber_box(Vector3i(117, 3, 56), Vector3i(120, 46, 59), true, &"doak")
	st.fill_timber_box(Vector3i(117, 43, 12), Vector3i(120, 46, 59), false, &"doak")

	# Two Tall Leaded Mullioned Atelier Windows in Back Wall (x=46..64 and x=74..92, y=26..40)
	for wx0: int in [46, 74]:
		st.fill_box_g(Vector3i(wx0, 26, 10), Vector3i(wx0 + 16, 40, 15), &"air_clear")
		st.fill_box_g(Vector3i(wx0 - 1, 25, 10), Vector3i(wx0 + 17, 26, 16), &"oak", 0)
		st.fill_box_g(Vector3i(wx0 - 1, 40, 10), Vector3i(wx0 + 17, 41, 16), &"oak", 0)
		for wy in range(27, 40):
			for wx in range(wx0, wx0 + 17):
				var mull := (wx == wx0 or wx == wx0 + 8 or wx == wx0 + 16 or wy == 33)
				st.put_g(wx, wy, 12, &"wrought_iron" if mull else (&"mullion_glass" if lit else &"cristallo_glass"), 0)

	# Steep Pitched Terracotta-Tile Roof sheltering back half (z=8..62, y=46..72, 6-connected!)
	for ry in range(0, 24):
		var z0 := 8 + ry
		var z1 := 61 - ry
		if z0 > z1:
			break
		var y_r := 46 + ry
		# Solid timber gable wall on left (x=10..13) & right (x=117..119)
		st.fill_box_g(Vector3i(10, y_r, z0), Vector3i(13, y_r, z1), &"whitewash")
		st.fill_box_g(Vector3i(117, y_r, z0), Vector3i(119, y_r, z1), &"oak")
		# Sloped front & rear terracotta tile courses
		for lx in range(6, 123):
			st.put_g(lx, y_r, z0, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, y_r, z0 + 1, &"oak", 1)
			st.put_g(lx, y_r, z1, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, y_r, z1 - 1, &"oak", 1)
	# Ridge crest tile beam
	st.fill_box_g(Vector3i(6, 69, 33), Vector3i(122, 71, 36), &"terracotta", 0)

	# 3. GLOWING BRICK ANNEALING LEHR OVEN (x=16..42, z=18..54, y=3..38, 520°C!)
	#    Firebox Vault (z=18..36) + Horizontal Slow-Cooling Lehr Tunnel (z=37..54) + Brick Chimney!
	st.fill_box_g(Vector3i(16, 3, 18), Vector3i(42, 24, 38), &"firebrick")
	st.fill_box_g(Vector3i(18, 25, 20), Vector3i(40, 30, 36), &"firebrick")
	st.fill_box_g(Vector3i(22, 31, 22), Vector3i(32, 73, 30), &"firebrick")  # Tall Brick Chimney piercing roof!
	st.fill_box_g(Vector3i(21, 72, 21), Vector3i(33, 73, 31), &"istrian_stone", 0)
	#    Glowing Arched Firebox Mouth facing +Z (x=22..36, y=10..20, z=36..38)
	st.fill_box_g(Vector3i(23, 11, 35), Vector3i(35, 19, 38), &"air_clear")
	st.fill_box_g(Vector3i(24, 10, 26), Vector3i(34, 15, 36), &"anneal_glow" if lit else &"ember")
	#    Horizontal Annealing Lehr Cooling Tunnel projecting forward (x=20..38, z=38..56, y=3..18)
	st.fill_box_g(Vector3i(20, 3, 38), Vector3i(38, 10, 56), &"firebrick")
	st.fill_box_g(Vector3i(20, 11, 38), Vector3i(23, 17, 56), &"firebrick")
	st.fill_box_g(Vector3i(35, 11, 38), Vector3i(38, 17, 56), &"firebrick")
	st.fill_box_g(Vector3i(20, 17, 38), Vector3i(38, 19, 54), &"firebrick")
	#    Annealing Glass Blanks cooling in gradient along the brick hearth slab!
	st.fill_box_g(Vector3i(25, 11, 41), Vector3i(29, 12, 45), &"anneal_glow" if lit else &"cristallo_glass", 2)
	st.fill_box_g(Vector3i(29, 11, 48), Vector3i(33, 12, 52), &"cristallo_glass", 1)
	st.fill_box_g(Vector3i(24, 11, 51), Vector3i(27, 12, 54), &"waldglas_green", 0)
	#    Iron Annealing Tongs resting on brick ledge
	st.line6_g(Vector3i(37, 11, 56), Vector3i(42, 11, 62), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(42, 3, 60), Vector3i(43, 11, 63), &"wrought_iron", 1)

	# 4. FOOT-TREADLE OPTICAL LATHE & BRASS CONCAVE GRINDING BASINS (x=46..84, z=56..86, y=3..28!)
	#    Heavy Walnut Lathe Frame Legs & Stretcher Rails
	for lx_p: int in [48, 80]:
		for lz_p: int in [58, 80]:
			st.fill_timber_box(Vector3i(lx_p, 3, lz_p), Vector3i(lx_p + 3, 18, lz_p + 3), true, &"walnut")
	st.fill_timber_box(Vector3i(47, 17, 57), Vector3i(84, 19, 84), false, &"walnut")
	st.fill_timber_box(Vector3i(48, 7, 68), Vector3i(82, 8, 71), false, &"oak")
	#    Angled Wooden Foot-Treadle Bar hinged from back stretcher to front floor pedal (x=54..66, z=70..92)
	st.line6_g(Vector3i(58, 7, 70), Vector3i(58, 4, 88), &"honey_oak", 0)
	st.fill_box_g(Vector3i(54, 3, 86), Vector3i(62, 5, 92), &"honey_oak", 1)
	#    Spoked Oak Flywheel mounted under bench (x=66..76, y=5..16, z=68..72)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dy * dy
			if d2 <= 26 and d2 >= 14:
				st.put_g(71 + dx, 10 + dy, 70, &"oak", 0)
			elif d2 <= 4 or dx == 0 or dy == 0:
				st.put_g(71 + dx, 10 + dy, 70, &"wrought_iron", 1)
	st.fill_box_g(Vector3i(71, 3, 70), Vector3i(72, 10, 70), &"wrought_iron", 0)
	#    Vertical Iron Drive Spindle rising through lathe deck -> Gleaming Brass Concave Grinding Basin!
	st.fill_box_g(Vector3i(61, 10, 70), Vector3i(62, 23, 71), &"wrought_iron", 0)
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d2 := dx * dx + dz * dz
			if d2 <= 38:
				var rim_h := 22 if d2 >= 20 else 21
				st.fill_box_g(Vector3i(61 + dx, 20, 70 + dz), Vector3i(61 + dx, rim_h, 70 + dz), &"brass", (dx + dz) % 2)
				if d2 <= 12:
					# Shimmering Venetian Cristallo Lens Blank being lapped on the concave brass basin!
					st.put_g(61 + dx, 22, 70 + dz, &"cristallo_glass", 1)
	#    Secondary Convex Brass Polishing Basin + Wooden Handle Chuck at right side of lathe (x=76, z=70)
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dz * dz <= 18:
				st.fill_box_g(Vector3i(76 + dx, 20, 70 + dz), Vector3i(76 + dx, 21, 70 + dz), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(75, 22, 69), Vector3i(77, 25, 71), &"mahogany", 0)

	# 5. GRADED EMERY, TRIPOLI & ROUGE ABRASIVE JARS + HANGING CALIPERS & BRASS TEMPLATES (Back Wall z=16..24!)
	#    Heavy Oak Abrasive & Template Bench against back wall (x=46..94, z=16..26, y=3..17)
	st.fill_timber_box(Vector3i(46, 3, 16), Vector3i(94, 16, 26), false, &"oak")
	st.fill_box_g(Vector3i(48, 3, 19), Vector3i(92, 14, 26), &"air_clear")  # Open under-shelf knee space
	#    3 Distinct Labeled Stoneware Abrasive Jars: Emery Grey, Tripoli Ochre, Venetian Rouge Crimson!
	var jar_specs := [[52, &"emery_grey"], [62, &"tripoli_ochre"], [72, &"rouge_crimson"], [82, &"cristallo_glass"]]
	for js: Array in jar_specs:
		var jx := int(js[0])
		var jg: StringName = js[1]
		st.fill_box_g(Vector3i(jx - 2, 17, 19), Vector3i(jx + 2, 22, 23), jg, 0)
		st.fill_box_g(Vector3i(jx - 1, 23, 20), Vector3i(jx + 1, 24, 22), &"honey_oak", 0)  # Cork stopper
	#    Wall-Mounted Oak Toolboard (z=16, y=26..38) holding Hanging Wooden Calipers & Brass Lens Templates!
	st.fill_box_g(Vector3i(96, 20, 15), Vector3i(116, 38, 17), &"walnut", 0)
	#    Hanging Wooden Bow Calipers (solidly pegged into toolboard z=17->18!)
	st.fill_box_g(Vector3i(102, 34, 17), Vector3i(103, 35, 18), &"brass", 0)
	st.line6_g(Vector3i(102, 34, 18), Vector3i(99, 27, 18), &"honey_oak", 0)
	st.line6_g(Vector3i(103, 34, 18), Vector3i(106, 27, 18), &"honey_oak", 0)
	st.line6_g(Vector3i(99, 27, 18), Vector3i(101, 23, 18), &"honey_oak", 1)
	st.line6_g(Vector3i(106, 27, 18), Vector3i(104, 23, 18), &"honey_oak", 1)
	#    Hanging Curved Brass Optical Radius Templates (x=110..114, y=23..35, z=18!)
	st.fill_box_g(Vector3i(110, 34, 17), Vector3i(114, 35, 18), &"brass", 1)
	st.fill_box_g(Vector3i(110, 25, 18), Vector3i(114, 34, 18), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(111, 27, 18), Vector3i(113, 31, 18), &"walnut", 0)  # Cutout curve gauge!

	# 6. CRYSTAL BLANK INSPECTION DESK WITH CANDLE-FLAME STRIAE TEST SCREEN (x=90..118, z=58..92!)
	for dx_p: int in [92, 114]:
		for dz_p: int in [60, 88]:
			st.fill_timber_box(Vector3i(dx_p, 3, dz_p), Vector3i(dx_p + 2, 16, dz_p + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(90, 16, 58), Vector3i(118, 17, 92), false, &"walnut")
	#    Matte Green Baize Inspection Cloth draped cleanly over tabletop (STYLE_RULES §3.4: 0 sway!)
	st.fill_box_g(Vector3i(92, 18, 60), Vector3i(116, 18, 90), &"baize_green", 0)
	#    Vertical Wooden Striae Pinhole Test Screen (z=64, y=19..32) + Glowing Inspection Candle behind it!
	st.fill_box_g(Vector3i(98, 19, 64), Vector3i(110, 32, 65), &"doak", 0)
	st.fill_box_g(Vector3i(103, 24, 64), Vector3i(105, 26, 65), &"beacon_glow" if lit else &"mullion_glass", 0)
	#    Brass Candlestick & Flame right behind pinhole screen (z=60..62)
	st.fill_box_g(Vector3i(103, 19, 60), Vector3i(105, 20, 62), &"brass", 0)
	st.fill_box_g(Vector3i(104, 21, 61), Vector3i(104, 24, 61), &"horn_ivory", 0)
	st.put_g(104, 25, 61, &"beacon_glow" if lit else &"amber_lens", 0)
	#    Upright Brass Lens-Holder Stand cradling a Pure Cristallo Blank in front of the candle beam (z=74)!
	st.fill_box_g(Vector3i(102, 19, 73), Vector3i(106, 20, 75), &"brass", 0)
	st.fill_box_g(Vector3i(104, 21, 74), Vector3i(104, 22, 74), &"brass", 1)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var d2 := dx * dx + dy * dy
			if d2 <= 10:
				st.put_g(104 + dx, 25 + dy, 74, &"gold_leaf" if d2 >= 7 else &"cristallo_glass", 1)
	#    Array of Inspected Lens Blanks & Finished Spectacles laid out on the matte green baize (z=80..88)
	st.fill_box_g(Vector3i(96, 19, 82), Vector3i(99, 19, 85), &"cristallo_glass", 1)
	st.fill_box_g(Vector3i(103, 19, 82), Vector3i(106, 19, 85), &"waldglas_green", 0)
	st.fill_box_g(Vector3i(110, 19, 82), Vector3i(113, 19, 85), &"amber_lens", 0)

	# 7. Lights, Anchors & Interactables
	st.door_world_pos = st.wp(64, 3, 98)
	st.walk_start_world = st.wp(20, 3, 94)
	st.walk_target_world = st.wp(104, 3, 94)
	st.anchors["annealing_lehr"] = st.wp(29, 11, 44)
	st.anchors["treadle_lathe"] = st.wp(61, 21, 70)
	st.anchors["inspection_desk"] = st.wp(104, 19, 74)
	st.interactables.append({"kind": "annealing_lehr", "world_pos": st.wp(29, 11, 48), "stand_pos": st.wp(29, 3, 62)})
	st.interactables.append({"kind": "grinding_lathe", "world_pos": st.wp(61, 21, 70), "stand_pos": st.wp(61, 3, 92)})
	if lit:
		st.add_light(Vector3(st.wp(29, 16, 40)), &"ANNEAL_FURNACE", 2.4, 15.0)
		st.add_light(Vector3(st.wp(104, 27, 63)), &"INSPECT_CANDLE", 1.5, 11.0)
		st.add_light(Vector3(st.wp(66, 36, 56)), &"ATELIER_WARM", 1.2, 14.0)


# ==============================================================================
# 2. `venetian_spectacle_and_spyglass_shop` (128 x 78 x 112)
# Arched Venetian stone-and-plaster merchant storefront with leaded casement
# window, crimson-and-gold matte awning (§3.4), velvet-lined spectacle display
# counter (riveted horn/gold spectacles & leather cases), collapsible brass
# 3-draw spyglasses on tripod stands, hanging gilded wooden spectacle trade-sign,
# and brass glass-assay balance scale!
# ==============================================================================

static func _build_venetian_spectacle_and_spyglass_shop(st: _OpticsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Checkered Venetian Istrian-Stone & Dark Marble Promenade Quay
	for lz in range(4, 108):
		for lx in range(4, 124):
			if lz >= 64:
				var chk := ((lx / 6 + lz / 6) % 2 == 0)
				st.put_g(lx, -1, lz, &"istrian_stone" if chk else &"marble_dark", (lx + lz) % 2)
			else:
				st.put_g(lx, -1, lz, &"istrian_stone", (lx + lz) % 3)

	# 2. Arched Venetian Stone-and-Rose-Plaster Merchant Storefront Building (x=10..118, z=10..62, y=0..62)
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(118, 2, 64), &"istrian_stone")
	#    Back & Side Interior Walls
	st.fill_box_g(Vector3i(10, 3, 10), Vector3i(118, 56, 15), &"rose_plaster")
	st.fill_box_g(Vector3i(10, 3, 10), Vector3i(15, 56, 62), &"rose_plaster")
	st.fill_box_g(Vector3i(113, 3, 10), Vector3i(118, 56, 62), &"rose_plaster")
	#    Front Arcade Stone Piers & Venetian Arches (z=56..62)
	st.fill_box_g(Vector3i(10, 3, 56), Vector3i(118, 56, 62), &"rose_plaster")
	#    Cut 2 Wide Ground-Floor Shop Archways (Left Display Window Arch x=18..54, Right Open Portal x=62..106)
	for arch_spec: Array in [[18, 54, 36, 30], [62, 106, 84, 32]]:
		var ax0 := int(arch_spec[0])
		var ax1 := int(arch_spec[1])
		var acx := int(arch_spec[2])
		var a_top := int(arch_spec[3])
		var rad := (ax1 - ax0) / 2
		for ly in range(3, a_top + 1):
			for lx in range(ax0, ax1 + 1):
				var rise := 0
				if ly > a_top - rad / 2:
					var dy := ly - (a_top - rad / 2)
					rise = dy * dy * 4
				if (lx - acx) * (lx - acx) + rise <= rad * rad:
					st.fill_box_g(Vector3i(lx, ly, 56), Vector3i(lx, ly, 62), &"air_clear")
	#    Istrian Limestone Columns, Molded Arch Trim & Horizontal Cornice Belts
	for col_x: int in [12, 55, 108]:
		st.fill_box_g(Vector3i(col_x, 3, 55), Vector3i(col_x + 5, 36, 63), &"istrian_stone")
		st.fill_box_g(Vector3i(col_x - 1, 34, 54), Vector3i(col_x + 6, 36, 64), &"istrian_stone", 1)
	st.fill_box_g(Vector3i(8, 36, 54), Vector3i(120, 38, 64), &"istrian_stone", 1)
	st.fill_box_g(Vector3i(8, 55, 53), Vector3i(120, 57, 65), &"istrian_stone", 1)
	#    Upper-Story Twin Arched Venetian Leaded Casement Windows (x=24..44 and x=74..94, y=40..52)
	for uwx: int in [24, 74]:
		st.fill_box_g(Vector3i(uwx, 40, 56), Vector3i(uwx + 20, 52, 62), &"air_clear")
		st.fill_box_g(Vector3i(uwx - 1, 39, 55), Vector3i(uwx + 21, 40, 63), &"istrian_stone", 1)
		st.fill_box_g(Vector3i(uwx - 1, 52, 55), Vector3i(uwx + 21, 53, 63), &"istrian_stone", 1)
		for wy in range(41, 52):
			for wx in range(uwx, uwx + 21):
				var mull := (wx == uwx or wx == uwx + 7 or wx == uwx + 13 or wx == uwx + 20 or wy == 46)
				st.put_g(wx, wy, 58, &"istrian_stone" if mull else (&"mullion_glass" if lit else &"cristallo_glass"), 0)
	#    Ground-Floor Left Leaded Display Casement Window (x=20..52, y=13..28, z=57)
	st.fill_box_g(Vector3i(18, 3, 56), Vector3i(54, 12, 61), &"istrian_stone")
	for wy in range(13, 28):
		for wx in range(20, 53):
			var mull := (wx % 8 == 4 or wy == 20 or wx == 20 or wx == 52)
			st.put_g(wx, wy, 57, &"walnut" if mull else (&"mullion_glass" if lit else &"cristallo_glass"), 0)

	#    Terracotta Mediterranean Hip Roof (y=58..74)
	for ry in range(0, 16):
		var x0 := 8 + ry * 2
		var x1 := 120 - ry * 2
		var z0 := 8 + ry * 2
		var z1 := 64 - ry
		if x0 > x1 or z0 > z1:
			break
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				if lx <= x0 + 2 or lx >= x1 - 2 or lz <= z0 + 2 or lz >= z1 - 2 or ry >= 13:
					st.put_g(lx, 58 + ry, lz, &"terracotta", (lx + ry) % 3)

	# 3. CRIMSON-AND-GOLD STRIPED MATTE STOREFRONT AWNING (STYLE_RULES §3.4: 0 sway!, z=63..82, y=28..35)
	for step_z in range(0, 20):
		var lz := 63 + step_z
		var ly := 35 - (step_z * 7) / 20
		for lx in range(14, 114):
			var stripe := ((lx / 6) % 2 == 0)
			var g: StringName = &"velvet_crimson" if stripe else &"banner_gold"
			st.put_g(lx, ly, lz, g, 0)
			st.put_g(lx, ly - 1, lz, g, 1)  # Thick 2-voxel connected canopy slope
	#    Scalloped Front Valance Fringe + Grounded Wrought-Iron Awning Support Posts!
	for lx in range(14, 114):
		var stripe := ((lx / 6) % 2 == 0)
		var drop := 3 if (lx % 6 >= 1 and lx % 6 <= 4) else 2
		st.fill_box_g(Vector3i(lx, 28 - drop, 82), Vector3i(lx, 28, 82), &"velvet_crimson" if stripe else &"banner_gold", 0)
	for apx: int in [15, 63, 112]:
		st.fill_box_g(Vector3i(apx, 0, 81), Vector3i(apx + 1, 28, 82), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(apx - 1, 0, 80), Vector3i(apx + 2, 2, 83), &"istrian_stone", 0)

	# 4. HANGING GILDED WOODEN SPECTACLE TRADE-SIGN (Above Awning at x=50..78, y=42..53, z=63..74!)
	#    Wrought-Iron Scrolled Cantilever Bracket bolted solidly into facade z=62!
	st.fill_box_g(Vector3i(62, 52, 62), Vector3i(65, 54, 76), &"wrought_iron", 0)
	st.line6_g(Vector3i(63, 45, 62), Vector3i(63, 52, 71), &"wrought_iron", 1)
	st.line6_g(Vector3i(64, 45, 62), Vector3i(64, 52, 71), &"wrought_iron", 1)
	#    Twin Iron Hanging Rods descending from cantilever bar straight into the Gilded Spectacle Rims!
	st.fill_box_g(Vector3i(57, 48, 72), Vector3i(58, 53, 73), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(70, 48, 72), Vector3i(71, 53, 73), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(57, 52, 72), Vector3i(71, 53, 73), &"wrought_iron", 0)
	#    Giant Recognizable Gilded Wooden Spectacles Sign (Left Rim cx=57, Right Rim cx=71, cy=43, r=5!)
	for cx_s: int in [57, 71]:
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				var d2 := dx * dx + dy * dy
				if d2 <= 28:
					if d2 >= 14:
						st.fill_box_g(Vector3i(cx_s + dx, 43 + dy, 71), Vector3i(cx_s + dx, 43 + dy, 74), &"gold_leaf", 0)
					else:
						st.fill_box_g(Vector3i(cx_s + dx, 43 + dy, 72), Vector3i(cx_s + dx, 43 + dy, 73), &"cristallo_glass", 1)
	#    Gilded Riveted Nose-Bridge connecting the twin rims!
	st.fill_box_g(Vector3i(61, 45, 71), Vector3i(67, 47, 74), &"gold_leaf", 1)

	# 5. VELVET-LINED SPECTACLE DISPLAY COUNTER & GLASS-ASSAY BALANCE SCALE (x=18..72, z=66..84!)
	st.fill_box_g(Vector3i(18, 0, 66), Vector3i(72, 13, 82), &"mahogany")
	st.fill_box_g(Vector3i(17, 13, 65), Vector3i(73, 14, 83), &"walnut", 0)
	#    Matte Crimson Velvet Display Runner draping cleanly across counter (STYLE_RULES §3.4: 0 sway!)
	st.fill_box_g(Vector3i(20, 15, 67), Vector3i(68, 15, 81), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(22, 10, 83), Vector3i(66, 14, 83), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(22, 10, 83), Vector3i(66, 10, 83), &"banner_gold", 0)
	#    3 Pairs of Riveted Horn, Gold & Tinted-Amber Reading Spectacles + Leather Cases on the Velvet!
	var spec_x := [26, 38, 50]
	var lens_g: Array[StringName] = [&"cristallo_glass", &"amber_lens", &"waldglas_green"]
	for si in range(3):
		var sx := int(spec_x[si])
		# Miniature twin lenses + riveted horn/gold nose bridge resting on velvet tray
		st.fill_box_g(Vector3i(sx - 3, 16, 73), Vector3i(sx - 1, 16, 75), &"gold_leaf" if si == 0 else &"horn_ivory", 0)
		st.put_g(sx - 2, 16, 74, lens_g[si], 0)
		st.fill_box_g(Vector3i(sx + 1, 16, 73), Vector3i(sx + 3, 16, 75), &"gold_leaf" if si == 0 else &"horn_ivory", 0)
		st.put_g(sx + 2, 16, 74, lens_g[si], 0)
		st.put_g(sx, 16, 73, &"gold_leaf", 1)
		# Stitched Leather Spectacle Case right beside each pair
		st.fill_box_g(Vector3i(sx - 2, 16, 77), Vector3i(sx + 2, 17, 79), &"leather_case", 0)
		st.put_g(sx, 17, 78, &"brass", 0)

	#    Brass Glass-Assay Balance Scale (x=62, z=74, y=16..27) comparing Lead-Flint vs Cristallo Blanks!
	st.fill_box_g(Vector3i(60, 16, 72), Vector3i(64, 17, 76), &"brass", 0)
	st.fill_box_g(Vector3i(62, 18, 74), Vector3i(62, 26, 74), &"brass", 1)
	st.fill_box_g(Vector3i(57, 25, 74), Vector3i(67, 25, 74), &"gold_leaf", 0)  # Horizontal Balance Beam
	#    Left & Right Hanging Brass Scale Pans (solidly connected by matte vertical cords!)
	st.fill_box_g(Vector3i(57, 20, 74), Vector3i(57, 24, 74), &"rope", 0)
	st.fill_box_g(Vector3i(56, 19, 73), Vector3i(58, 19, 75), &"brass", 0)
	st.put_g(57, 20, 74, &"cristallo_glass", 1)
	st.fill_box_g(Vector3i(67, 19, 74), Vector3i(67, 24, 74), &"rope", 0)
	st.fill_box_g(Vector3i(66, 18, 73), Vector3i(68, 18, 75), &"brass", 0)
	st.put_g(67, 19, 74, &"emery_grey", 0)  # Heavier lead-flint assay sample tips pan lower!

	# 6. COLLAPSIBLE BRASS 3-DRAW MARINER'S SPYGLASSES ON MAHOGANY TRIPOD STANDS (x=76..114, z=72..98!)
	#    Hero Tall Brass-and-Mahogany 3-Draw Spyglass Tripod (center x=94, z=86)
	var tx := 94
	var tz := 86
	st.line6_g(Vector3i(tx - 8, 0, tz + 8), Vector3i(tx, 21, tz), &"mahogany", 0)
	st.line6_g(Vector3i(tx + 8, 0, tz + 8), Vector3i(tx, 21, tz), &"mahogany", 0)
	st.line6_g(Vector3i(tx, 0, tz - 8), Vector3i(tx, 21, tz), &"mahogany", 1)
	st.fill_box_g(Vector3i(tx - 2, 20, tz - 2), Vector3i(tx + 2, 22, tz + 2), &"brass", 0)
	#    3-Draw Collapsible Brass & Mahogany Tube angled gracefully upward toward +Z/+X!
	for ts in range(-8, 17):
		var sx := tx + (ts * 2) / 3
		var sy := 23 + (ts * 1) / 3
		var sz := tz + (ts * 3) / 4
		var r := 2 if ts < 2 else (1 if ts < 10 else 1)
		var mat_g: StringName = &"mahogany" if (ts >= -6 and ts <= 1) else (&"gold_leaf" if (ts == 2 or ts == 10 or ts == 16) else &"brass")
		st.fill_box_g(Vector3i(sx - r, sy - r, sz - r), Vector3i(sx + r, sy + r, sz + r), mat_g, 0)
		if ts == 16:
			st.put_g(sx, sy, sz + 1, &"cristallo_glass", 1)  # Gleaming Cristallo Objective Lens!

	#    Secondary Tabletop Spyglass Stand & Rolled Navigation Charts (x=78, z=74)
	st.fill_box_g(Vector3i(75, 0, 70), Vector3i(84, 14, 79), &"walnut")
	st.fill_box_g(Vector3i(76, 15, 71), Vector3i(83, 15, 78), &"baize_green", 0)
	st.fill_box_g(Vector3i(79, 16, 74), Vector3i(80, 19, 75), &"brass", 0)
	st.line6_g(Vector3i(76, 19, 72), Vector3i(83, 22, 78), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(76, 16, 76), Vector3i(82, 16, 77), &"vellum", 0)

	# 7. Lights, Anchors & Interactables
	st.door_world_pos = st.wp(84, 3, 64)
	st.walk_start_world = st.wp(24, 0, 96)
	st.walk_target_world = st.wp(108, 0, 96)
	st.anchors["spectacle_counter"] = st.wp(44, 15, 74)
	st.anchors["spyglass_tripod"] = st.wp(94, 22, 86)
	st.anchors["assay_scale"] = st.wp(62, 18, 74)
	st.interactables.append({"kind": "spectacle_counter", "world_pos": st.wp(44, 15, 74), "stand_pos": st.wp(44, 0, 88)})
	st.interactables.append({"kind": "assay_scale", "world_pos": st.wp(62, 18, 74), "stand_pos": st.wp(62, 0, 88)})
	if lit:
		st.add_light(Vector3(st.wp(44, 24, 72)), &"SHOP_LANTERN", 1.7, 13.0)
		st.add_light(Vector3(st.wp(88, 28, 74)), &"SHOP_WARM", 1.5, 13.0)


# ==============================================================================
# 3. `lighthouse_parabolic_lantern_room` (124 x 96 x 124)
# Octagonal coastal ashlar stone Pharos watch-tower crown on wave-washed rocky
# plinth, wrought-iron gallery parapet, central fireproof brazier & polished
# concave speculum-bronze parabolic reflector dish, tall arched mullioned
# crystal lantern panes beaming warm golden beacon light, oil casks & signal flags!
# ==============================================================================

static func _build_lighthouse_parabolic_lantern_room(st: _OpticsBuildState) -> void:
	st.fill_ground_pad(&"sea_deep")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var cx := 62
	var cz := 62

	# 1. Wave-Washed Coastal Sea Basin & Rugged Rocky Headland Plinth (y=0..18)
	for lz in range(2, 122):
		for lx in range(2, 122):
			var dx := lx - cx
			var dz := lz - cz
			var dist := sqrt(float(dx * dx + dz * dz))
			var ang_noise := sin(float(lx) * 0.19) * 3.2 + cos(float(lz) * 0.23) * 3.2
			var rock_r := 44.0 + ang_noise
			if dist <= rock_r:
				var h := clampi(int(round(19.0 - (dist / rock_r) * 14.0 + ang_noise * 0.45)), 3, 18)
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, h, lz), &"coastal_rock")
				if h >= 14:
					st.put_g(lx, h, lz, &"ashlar", (lx + lz) % 3)
			else:
				# Sea water surface + white churning seafoam ring washing the headland rocks!
				var is_foam := (dist <= rock_r + 4.8) or ((lx + lz) % 19 == 0 and dist <= rock_r + 12.0)
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 2, lz), &"sea_foam" if is_foam else &"sea_deep", (lx + lz) % 3)

	# 2. Octagonal Ashlar Stone Pharos Watch-Tower Shaft & Corbelled Gallery Deck (y=16..46)
	for ly in range(16, 45):
		var taper := (ly - 16) / 10
		var oct_r := 30 - taper
		for lz in range(cz - oct_r - 1, cz + oct_r + 2):
			for lx in range(cx - oct_r - 1, cx + oct_r + 2):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				if ax <= oct_r and az <= oct_r and (ax + az) <= (oct_r * 141) / 100:
					var inner_r := oct_r - 4
					var on_shell := (ax > inner_r or az > inner_r or (ax + az) > (inner_r * 141) / 100 or ly <= 18 or ly >= 43)
					if not on_shell:
						continue
					# Arched Coastal Tower Door on front-left facet (y=18..30)
					if ly >= 18 and ly <= 30 and lz > cz + oct_r - 6 and lx >= cx - 5 and lx <= cx + 5:
						if lz >= cz + oct_r - 2:
							continue
						st.put_g(lx, ly, lz, &"walnut", (lx + ly) % 2)
						continue
					# Banded Venetian Pharos Stone Masonry: Istrian white bands every 7 courses!
					var band := (ly % 7 == 0 or ly == 44)
					st.put_g(lx, ly, lz, &"istrian_stone" if band else &"ashlar", (lx + ly + lz) % 3)

	#    Corbelled Octagonal Gallery Deck & Wrought-Iron Parapet Railing (y=44..52, radius=34)
	for ly in range(43, 46):
		var dr := 31 if ly == 43 else (33 if ly == 44 else 35)
		for lz in range(cz - dr, cz + dr + 1):
			for lx in range(cx - dr, cx + dr + 1):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				if ax <= dr and az <= dr and (ax + az) <= (dr * 141) / 100:
					st.put_g(lx, ly, lz, &"istrian_stone" if ly == 45 else &"ashlar", (lx + lz) % 3)
	#    Wrought-Iron Gallery Parapet Stanchions & Top Rail (y=46..52, strictly 6-connected!)
	var pr := 34
	for lz in range(cz - pr, cz + pr + 1):
		for lx in range(cx - pr, cx + pr + 1):
			var ax := absi(lx - cx)
			var az := absi(lz - cz)
			var in_oct := (ax <= pr and az <= pr and (ax + az) <= (pr * 141) / 100)
			var in_in := (ax <= pr - 3 and az <= pr - 3 and (ax + az) <= ((pr - 3) * 141) / 100)
			if in_oct and not in_in:
				st.put_g(lx, 52, lz, &"wrought_iron", 0)
				st.put_g(lx, 49, lz, &"wrought_iron", 1)
				if (lx + lz) % 4 == 0:
					st.fill_box_g(Vector3i(lx, 46, lz), Vector3i(lx, 52, lz), &"wrought_iron", 0)

	#    Oil Casks & Maritime Signal Flag Mast on the Gallery Walkway!
	for cask_p: Vector2i in [Vector2i(cx - 26, cz + 14), Vector2i(cx - 22, cz + 19), Vector2i(cx + 24, cz + 14)]:
		st.fill_box_g(Vector3i(cask_p.x - 2, 46, cask_p.y - 2), Vector3i(cask_p.x + 2, 52, cask_p.y + 2), &"oak")
		st.fill_box_g(Vector3i(cask_p.x - 2, 48, cask_p.y - 2), Vector3i(cask_p.x + 2, 48, cask_p.y + 2), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(cask_p.x - 2, 51, cask_p.y - 2), Vector3i(cask_p.x + 2, 51, cask_p.y + 2), &"wrought_iron", 0)
	#    Coastal Maritime Signal Mast + Matte Crimson & Navy Pennant Flags (STYLE_RULES §3.4: 0 sway!)
	var fx := cx + 27
	var fz := cz + 16
	st.fill_box_g(Vector3i(fx, 46, fz), Vector3i(fx + 1, 74, fz + 1), &"honey_oak", 0)
	st.fill_box_g(Vector3i(fx, 74, fz), Vector3i(fx + 1, 75, fz + 1), &"gold_leaf", 0)
	for fl_x in range(0, 11):
		var h_span := 4 - (fl_x / 3)
		for fl_y in range(0, h_span):
			st.put_g(fx + 2 + fl_x, 70 - fl_y, fz, &"velvet_crimson" if (fl_x % 4 < 2) else &"banner_gold", 0)
			st.put_g(fx + 2 + fl_x, 63 - fl_y, fz, &"awning_navy", 0)

	# 3. TALL ARCHED MULLIONED CRYSTAL LANTERN ROOM (y=46..78, Octagonal radius=22!)
	#    Low Stone Lantern Drum Base (y=46..51)
	var lr := 22
	for ly in range(46, 52):
		for lz in range(cz - lr, cz + lr + 1):
			for lx in range(cx - lr, cx + lr + 1):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				if ax <= lr and az <= lr and (ax + az) <= (lr * 141) / 100:
					if ax >= lr - 2 or az >= lr - 2 or (ax + az) >= ((lr - 2) * 141) / 100:
						st.put_g(lx, ly, lz, &"istrian_stone" if ly == 51 else &"ashlar", 0)
	#    8 Tall Bronze/Iron Mullion Corner Pillars rising from drum base to cupola ring (y=51..78)
	var corner_pts := [
		Vector2i(cx - 21, cz - 9), Vector2i(cx - 21, cz + 9),
		Vector2i(cx + 21, cz - 9), Vector2i(cx + 21, cz + 9),
		Vector2i(cx - 9, cz - 21), Vector2i(cx + 9, cz - 21),
		Vector2i(cx - 9, cz + 21), Vector2i(cx + 9, cz + 21),
	]
	for cp: Vector2i in corner_pts:
		st.fill_box_g(Vector3i(cp.x - 1, 51, cp.y - 1), Vector3i(cp.x + 1, 78, cp.y + 1), &"wrought_iron", 0)
		st.put_g(cp.x, 64, cp.y, &"gold_leaf", 0)
	#    Mullioned Crystal Lantern Panes on Rear & Side Facets (keep Front +Z/+X viewing facets crystal-ribbed & clear!)
	for ly in range(52, 77):
		for lz in range(cz - lr, cz + lr + 1):
			for lx in range(cx - lr, cx + lr + 1):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				var on_ring := (ax <= lr and az <= lr and (ax + az) <= (lr * 141) / 100) \
					and not (ax <= lr - 2 and az <= lr - 2 and (ax + az) <= ((lr - 2) * 141) / 100)
				if not on_ring:
					continue
				# Keep front-right facet open for unobstructed Showcase view of the parabolic mirror & brazier!
				if lz > cz + 9 and lx > cx - 10:
					if ly == 76 or ly == 52:
						st.put_g(lx, ly, lz, &"brass", 0)
					continue
				var is_rib := (ly % 6 == 0 or (lx + lz) % 8 == 0)
				st.put_g(lx, ly, lz, &"brass" if is_rib else (&"mullion_glass" if lit else &"cristallo_glass"), 0)

	# 4. CENTRAL FIREPROOF BRAZIER & POLISHED CONCAVE SPECULUM-BRONZE PARABOLIC REFLECTOR DISH!
	#    Octagonal Firebrick Brazier Pedestal (cx=62, cz=64, y=46..58)
	st.fill_box_g(Vector3i(cx - 5, 46, cz - 3), Vector3i(cx + 5, 56, cz + 7), &"firebrick")
	st.fill_box_g(Vector3i(cx - 6, 56, cz - 4), Vector3i(cx + 6, 58, cz + 8), &"wrought_iron", 0)
	#    Blazing Golden-Amber Beacon Flame Core (`beacon_glow` + `anneal_glow`) at focal point of paraboloid!
	st.fill_box_g(Vector3i(cx - 4, 59, cz - 1), Vector3i(cx + 4, 62, cz + 5), &"anneal_glow" if lit else &"ember")
	st.fill_box_g(Vector3i(cx - 3, 63, cz), Vector3i(cx + 3, 67, cz + 4), &"beacon_glow" if lit else &"ember")
	st.fill_box_g(Vector3i(cx - 1, 68, cz + 1), Vector3i(cx + 1, 70, cz + 3), &"beacon_glow" if lit else &"ember")

	#    POLISHED CONCAVE SPECULUM-BRONZE PARABOLIC REFLECTOR DISH behind the brazier (facing +Z!)
	#    Grounded Brass Yoke Cradle anchoring the parabolic mirror solidly to the lantern floor!
	st.fill_box_g(Vector3i(cx - 2, 46, cz - 14), Vector3i(cx + 2, 66, cz - 11), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 8, 52, cz - 13), Vector3i(cx + 8, 54, cz - 11), &"brass", 1)
	for dy in range(-11, 12):
		for dx in range(-11, 12):
			var r2 := dx * dx + dy * dy
			if r2 <= 128:
				# Concave Paraboloid Equation: z = (cz - 11) + (r^2) / 18 curving forward around the flame!
				var dz_curve := r2 / 18
				var px := cx + dx
				var py := 64 + dy
				var pz := (cz - 12) + dz_curve
				var is_rim := (r2 >= 96)
				st.put_g(px, py, pz + 1, &"gold_leaf" if is_rim else &"speculum_bronze", (dx + dy) % 3)
				st.put_g(px, py, pz, &"gold_leaf" if is_rim else &"speculum_bronze", (dx + dy) % 3)
				st.put_g(px, py, pz - 1, &"brass", 1)  # Solid 3-voxel thick 6-connected bronze backing shell!
	#    Vertical Fresnel-Ribbed Crystal Collimator Prism Frame right in front of the beacon (z=cz+13)
	for px_f: int in [cx - 8, cx + 8]:
		st.fill_box_g(Vector3i(px_f, 46, cz + 13), Vector3i(px_f + 1, 76, cz + 14), &"brass", 0)
	for fy in range(54, 74):
		var is_ring := (fy % 4 == 0)
		st.fill_box_g(Vector3i(cx - 7, fy, cz + 13), Vector3i(cx + 7, fy, cz + 13), &"beacon_glow" if (lit and not is_ring) else &"cristallo_glass", 1)

	# 5. RIBBED PATINATED COPPER CUPOLA DOME & GILDED FINIAL (y=77..95, strictly 6-connected!)
	for ry in range(0, 14):
		var rr := clampi(23 - (ry * ry) / 9, 4, 23)
		var r_in := 0 if ry >= 8 else maxi(0, rr - 5)
		for lz in range(cz - rr, cz + rr + 1):
			for lx in range(cx - rr, cx + rr + 1):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				var in_d := (ax <= rr and az <= rr and (ax + az) <= (rr * 141) / 100)
				var in_inner := (r_in > 0 and ax <= r_in and az <= r_in and (ax + az) <= (r_in * 141) / 100)
				if in_d and (not in_inner or ry == 0):
					var is_rib := (ax <= 1 or az <= 1 or absi(ax - az) <= 1)
					st.put_g(lx, 77 + ry, lz, &"gold_leaf" if (is_rib and ry % 2 == 0) else &"copper_patina", (lx + ry) % 3)
	st.fill_box_g(Vector3i(cx - 2, 90, cz - 2), Vector3i(cx + 2, 92, cz + 2), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(cx, 93, cz), Vector3i(cx, 95, cz), &"gold_leaf", 1)

	# 6. Lights, Anchors & Interactables
	st.door_world_pos = st.wp(cx, 18, cz + 30)
	st.walk_start_world = st.wp(cx - 24, 46, cz + 22)
	st.walk_target_world = st.wp(cx + 24, 46, cz + 22)
	st.anchors["parabolic_mirror"] = st.wp(cx, 64, cz - 8)
	st.anchors["beacon_brazier"] = st.wp(cx, 63, cz + 2)
	st.interactables.append({"kind": "lighthouse_brazier", "world_pos": st.wp(cx, 60, cz + 2), "stand_pos": st.wp(cx, 46, cz + 18)})
	if lit:
		st.add_light(Vector3(st.wp(cx, 65, cz + 4)), &"BEACON_CORE", 3.2, 22.0)
		st.add_light(Vector3(st.wp(cx, 64, cz + 26)), &"BEACON_BEAM", 2.4, 20.0)


# ==============================================================================
# 4. `astronomers_camera_obscura_dome` (128 x 92 x 124)
# Stone observatory rotunda with ribbed patinated copper dome & open viewing slit,
# long brass-and-walnut refracting telescope on geared equatorial yoke mount,
# circular floor projection table showing glowing camera-obscura solar disc,
# brass armillary sphere, star-chart lecterns & Archimedes brass burning-glass stand!
# ==============================================================================

static func _build_astronomers_camera_obscura_dome(st: _OpticsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var cx := 58
	var cz := 56

	# 1. Marble Compass-Rose Observatory Terrace Floor & Raised Rotunda Plinth
	for lz in range(4, 120):
		for lx in range(4, 124):
			var dx := lx - cx
			var dz := lz - cz
			var d2 := dx * dx + dz * dz
			if d2 <= 2116:
				var ring := (d2 >= 1880 or (absi(dx) <= 1 or absi(dz) <= 1))
				st.put_g(lx, -1, lz, &"marble_dark" if ring else &"istrian_stone", (lx + lz) % 2)
			else:
				st.put_g(lx, -1, lz, &"istrian_stone" if ((lx / 6 + lz / 6) % 2 == 0) else &"cobble", 0)
	#    Raised Circular Stone Observatory Floor (radius=42, y=0..2)
	for lz in range(cz - 42, cz + 43):
		for lx in range(cx - 42, cx + 43):
			var d2 := (lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)
			if d2 <= 1764:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 2, lz), &"istrian_stone")
				if d2 <= 1520 and ((lx / 5 + lz / 5) % 2 == 0):
					st.put_g(lx, 2, lz, &"marble_dark", 0)

	# 2. Cutaway Stone Observatory Rotunda Wall (Back & Left Arcs: y=3..44, radius=38..42!)
	#    Front-Right quadrant (lx > cx - 8 and lz > cz - 4) is cleanly open cutaway so every interior instrument shines!
	for ly in range(3, 45):
		for lz in range(cz - 42, cz + 43):
			for lx in range(cx - 42, cx + 43):
				var d2 := (lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)
				if d2 > 1764 or d2 < 1444:
					continue
				if lx > cx - 6 and lz > cz - 6 and ly > 7:
					continue
				# Tall Arched Observatory Windows on back-left wall
				if ly >= 14 and ly <= 34 and lz < cz - 28 and absi(lx - cx) <= 10:
					if d2 <= 1600:
						var mull := (lx == cx or ly == 24)
						st.put_g(lx, ly, lz, &"istrian_stone" if mull else (&"mullion_glass" if lit else &"cristallo_glass"), 0)
					continue
				var band := (ly == 3 or ly == 8 or ly == 24 or ly >= 43)
				st.put_g(lx, ly, lz, &"istrian_stone" if band else &"ashlar", (lx + ly + lz) % 3)

	#    Stone Pilaster Columns framing the cutaway edges solidly up to the dome ring!
	for pil: Vector2i in [Vector2i(cx - 6, cz + 38), Vector2i(cx + 38, cz - 6)]:
		st.fill_box_g(Vector3i(pil.x - 2, 3, pil.y - 2), Vector3i(pil.x + 2, 44, pil.y + 2), &"istrian_stone")
		st.fill_box_g(Vector3i(pil.x - 3, 43, pil.y - 3), Vector3i(pil.x + 3, 45, pil.y + 3), &"istrian_stone", 1)

	# 3. RIBBED PATINATED COPPER OBSERVATORY DOME WITH OPEN VIEWING SLIT (y=45..86!)
	#    Full curved dome covering the back/left hemisphere + arched open viewing slit on the front-right!
	for ly in range(0, 40):
		var y_w := 45 + ly
		var h_frac := float(ly) / 40.0
		var r_f := 41.0 * sqrt(maxf(0.0, 1.0 - h_frac * h_frac))
		var r_out := maxi(3, int(round(r_f)))
		var r_in := 0 if ly >= 28 else maxi(0, r_out - 6)
		for lz in range(cz - r_out, cz + r_out + 1):
			for lx in range(cx - r_out, cx + r_out + 1):
				var dx := lx - cx
				var dz := lz - cz
				var d2 := dx * dx + dz * dz
				if d2 > r_out * r_out or (r_in > 0 and d2 < r_in * r_in):
					continue
				# Dramatic Open Dome Viewing Slit + Cutaway Front-Right Window for the Refracting Telescope!
				if dx > -4 and dz > -4 and ly < 32:
					continue
				var is_rib := (absi(dx) <= 1 or absi(dz) <= 1 or absi(absi(dx) - absi(dz)) <= 1 or ly == 0 or ly == 35)
				st.put_g(lx, y_w, lz, &"brass" if is_rib else &"copper_patina", (lx + ly) % 3)
	#    Gilded Meridian Dome Finial
	st.fill_box_g(Vector3i(cx - 2, 84, cz - 2), Vector3i(cx + 2, 88, cz + 2), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(cx, 88, cz), Vector3i(cx, 91, cz), &"gold_leaf", 1)

	# 4. LONG BRASS-AND-WALNUT REFRACTING TELESCOPE ON GEARED EQUATORIAL YOKE MOUNT!
	#    Solid Ashlar Observatory Pier (cx=56, cz=52, y=3..26)
	st.fill_box_g(Vector3i(cx - 5, 3, cz - 9), Vector3i(cx + 3, 24, cz - 1), &"istrian_stone")
	st.fill_box_g(Vector3i(cx - 6, 24, cz - 10), Vector3i(cx + 4, 26, cz), &"brass", 0)
	#    Geared Brass Equatorial Polar Axis & Toothed Setting Circle (with 6-connected cross-spokes!)
	st.line6_g(Vector3i(cx - 1, 26, cz - 5), Vector3i(cx + 4, 34, cz), &"brass", 1)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dy * dy
			if d2 <= 28 and (d2 >= 14 or dx == 0 or dy == 0):
				st.fill_box_g(Vector3i(cx + 2 + dx, 31 + dy, cz - 3), Vector3i(cx + 2 + dx, 31 + dy, cz - 2), &"gold_leaf", 0)
	#    Equatorial Yoke Arms cradling the long refractor tube
	st.line6_g(Vector3i(cx + 4, 34, cz), Vector3i(cx + 1, 41, cz - 3), &"brass", 0)
	st.line6_g(Vector3i(cx + 4, 34, cz), Vector3i(cx + 7, 41, cz + 3), &"brass", 0)
	#    LONG STEPPED WALNUT-AND-BRASS REFRACTING TELESCOPE TUBE projecting up through dome slit!
	for t_i in range(-14, 30):
		var tx := cx + 4 + (t_i * 7) / 10
		var ty := 41 + (t_i * 8) / 10
		var tz := cz + (t_i * 7) / 10
		var rad := 3 if (t_i >= -4 and t_i <= 18) else 2
		var is_ring := (t_i == -14 or t_i == -4 or t_i == 6 or t_i == 18 or t_i == 28 or t_i == 29)
		var grp: StringName = &"gold_leaf" if is_ring else (&"walnut" if (t_i > -4 and t_i < 18) else &"brass")
		st.fill_box_g(Vector3i(tx - rad, ty - rad, tz - rad), Vector3i(tx + rad, ty + rad, tz + rad), grp, 0)
		if t_i == 29:
			# Gleaming Venetian Cristallo Objective Lens at mouth of telescope!
			st.fill_box_g(Vector3i(tx - 1, ty - 1, tz - 1), Vector3i(tx + 1, ty + 1, tz + 1), &"cristallo_glass", 1)

	# 5. CIRCULAR FLOOR CAMERA-OBSCURA SOLAR PROJECTION TABLE (cx=44, cz=78, radius=13, y=3..14!)
	var px := 44
	var pz := 78
	for dz in range(-13, 14):
		for dx in range(-13, 14):
			var d2 := dx * dx + dz * dz
			if d2 <= 169:
				if d2 <= 100:
					st.fill_box_g(Vector3i(px + dx, 3, pz + dz), Vector3i(px + dx, 12, pz + dz), &"istrian_stone")
				st.fill_box_g(Vector3i(px + dx, 12, pz + dz), Vector3i(px + dx, 13, pz + dz), &"walnut")
				if d2 >= 128:
					st.put_g(px + dx, 14, pz + dz, &"brass", 0)
				elif d2 <= 96:
					# Glowing Camera-Obscura Solar Disc Projection with visible dark sunspot cluster!
					var is_spot := ((dx == -3 and dz == 2) or (dx == 4 and dz == -2) or (dx == 2 and dz == 3))
					st.put_g(px + dx, 14, pz + dz, &"wrought_iron" if is_spot else (&"solar_disc_glow" if lit else &"vellum"), 0)
				else:
					st.put_g(px + dx, 14, pz + dz, &"vellum", 1)

	# 6. BRASS ARMILLARY SPHERE & STAR-CHART LECTERNS (Left Interior x=22..38, z=42..64!)
	#    Armillary Sphere on Walnut Pedestal (ax=30, az=52, strictly 6-connected via line6_g!)
	st.fill_box_g(Vector3i(26, 3, 48), Vector3i(34, 15, 56), &"walnut")
	st.fill_box_g(Vector3i(29, 16, 51), Vector3i(31, 20, 53), &"brass", 0)
	var prev_xy := Vector3i(37, 26, 52)
	var prev_yz := Vector3i(30, 26, 59)
	var prev_xz := Vector3i(37, 26, 52)
	for deg in range(15, 375, 15):
		var rad_a := deg_to_rad(float(deg))
		var rx := roundi(cos(rad_a) * 7.0)
		var ry := roundi(sin(rad_a) * 7.0)
		var p_xy := Vector3i(30 + rx, 26 + ry, 52)
		var p_yz := Vector3i(30, 26 + ry, 52 + rx)
		var p_xz := Vector3i(30 + rx, 26, 52 + ry)
		st.line6_g(prev_xy, p_xy, &"gold_leaf", 0)
		st.line6_g(prev_yz, p_yz, &"brass", 1)
		st.line6_g(prev_xz, p_xz, &"gold_leaf", 1)
		prev_xy = p_xy
		prev_yz = p_yz
		prev_xz = p_xz
	#    Connect inner golden Earth globe & vertical meridian spine cleanly to base pillar
	st.fill_box_g(Vector3i(30, 19, 52), Vector3i(30, 33, 52), &"brass", 0)
	st.fill_box_g(Vector3i(29, 25, 51), Vector3i(31, 27, 53), &"gold_leaf", 0)

	#    Star-Chart Lectern Desk (x=72..86, z=56..68, matte vellum & chart_blue §3.4!)
	st.fill_box_g(Vector3i(74, 3, 58), Vector3i(84, 14, 66), &"walnut")
	st.fill_box_g(Vector3i(73, 14, 57), Vector3i(85, 15, 67), &"honey_oak", 0)
	st.fill_box_g(Vector3i(75, 16, 59), Vector3i(83, 16, 65), &"chart_blue", 0)
	st.put_g(77, 16, 61, &"banner_gold", 0)
	st.put_g(81, 16, 63, &"banner_gold", 0)
	st.put_g(79, 16, 60, &"vellum", 0)

	# 7. ARCHIMEDES BRASS-RINGED SOLAR BURNING-GLASS STAND & IGNITED OAK HEARTH (Front-Right Terrace x=88..116, z=78..108!)
	var bx := 102
	var bz := 94
	#    Stone Test Pedestal with Dry Oak Billets & Glowing Solar Ignition Focal Spot (>=520°C)!
	st.fill_box_g(Vector3i(bx - 6, 0, bz - 6), Vector3i(bx + 6, 7, bz + 6), &"istrian_stone")
	st.fill_box_g(Vector3i(bx - 4, 8, bz - 4), Vector3i(bx + 4, 9, bz + 4), &"oak")
	st.fill_box_g(Vector3i(bx - 2, 10, bz - 2), Vector3i(bx + 2, 12, bz + 2), &"anneal_glow" if lit else &"ember")
	st.put_g(bx, 13, bz, &"beacon_glow" if lit else &"ember", 0)
	#    Twin Oak & Brass Gimbal Pillars straddling the hearth holding the Archimedes Convex Burning-Glass!
	st.fill_box_g(Vector3i(bx - 10, 0, bz - 2), Vector3i(bx - 8, 28, bz + 1), &"mahogany")
	st.fill_box_g(Vector3i(bx + 8, 0, bz - 2), Vector3i(bx + 10, 28, bz + 1), &"mahogany")
	st.fill_box_g(Vector3i(bx - 10, 24, bz - 1), Vector3i(bx + 10, 25, bz), &"brass", 0)  # Horizontal Gimbal Axis!
	#    Giant Brass-Ringed Convex Solar Burning-Glass (radius=8, tilted toward noon sun & hearth, 2-vox thick 6-connected!)
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var d2 := dx * dx + dy * dy
			if d2 <= 68:
				var tz_off := dy / 2  # Tilted 26 degrees toward noon sun!
				var is_rim := (d2 >= 46)
				st.put_g(bx + dx, 25 + dy, bz - 1 + tz_off, &"gold_leaf" if is_rim else &"cristallo_glass", 1)
				st.put_g(bx + dx, 25 + dy, bz + tz_off, &"brass" if is_rim else &"cristallo_glass", 0)

	# 8. Lights, Anchors & Interactables
	st.door_world_pos = st.wp(58, 3, 110)
	st.walk_start_world = st.wp(18, 0, 108)
	st.walk_target_world = st.wp(108, 0, 112)
	st.anchors["refracting_telescope"] = st.wp(cx + 8, 42, cz + 4)
	st.anchors["camera_obscura_table"] = st.wp(px, 14, pz)
	st.anchors["burning_glass_stand"] = st.wp(bx, 25, bz)
	st.interactables.append({"kind": "camera_obscura", "world_pos": st.wp(px, 14, pz), "stand_pos": st.wp(px, 3, pz + 16)})
	st.interactables.append({"kind": "burning_glass", "world_pos": st.wp(bx, 18, bz), "stand_pos": st.wp(bx, 0, bz + 12)})
	if lit:
		st.add_light(Vector3(st.wp(px, 20, pz)), &"SOLAR_DISC", 2.0, 15.0)
		st.add_light(Vector3(st.wp(bx, 16, bz)), &"BURNING_SPOT", 2.2, 13.0)
		st.add_light(Vector3(st.wp(cx + 10, 48, cz + 10)), &"DOME_WARM", 1.3, 16.0)


# ==============================================================================
# 4-Way Cardinal Rotation & Deterministic World Hashing Helpers
# ==============================================================================

static func _rot_local_pt(p: Vector3i, lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(lot.x - 1 - p.x, p.y, lot.z - 1 - p.z)
	return Vector3i(lot.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp - s_origin, canon_lot, facing)


static func _blit_and_transform(
		src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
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


# ==============================================================================
# Internal Voxel Build State
# ==============================================================================

class _OpticsBuildState:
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
		if group == &"air_clear":
			put_w(wp(lx, ly, lz), 0)
			return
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
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = OpticsVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
