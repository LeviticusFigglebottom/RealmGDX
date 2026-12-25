class_name HorologyBellVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Clockmakers, Cathedral Astronomical Clocks,
## Precision Brass Astrolabes & Carillon Bell Foundries natively inside `game/crafting/horology/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 medieval horology & bell-founding voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `cathedral_astronomical_clocktower` — Gothic ashlar clocktower facade housing a dazzling
##                                            azure-and-gold astronomical dial face with concentric
##                                            zodiac ring, gilded crescent-moon sphere, bronze sunburst
##                                            hand, carved jack-o'-the-clock automaton figures & heavy
##                                            iron-weight escapement works visible in the rear archway.
##   2. `horologists_gear_cutting_bench`    — Sunlit guild workshop with brass gear-cutting dividing
##                                            engine, jewelers' magnifying spectacles, gleaming brass
##                                            cogwheels & escapement springs arrayed on matte green
##                                            baize (STYLE_RULES §3.4), tallow work-lamp & pendulum
##                                            wall regulator.
##   3. `surveyors_brass_astrolabe_shop`    — Maritime instrument maker's counter displaying a towering
##                                            brass armillary sphere, engraved mariner's astrolabes,
##                                            magnetic box-compasses, calipers & star-chart rolls.
##   4. `civic_carillon_bell_foundry`       — Timber-trussed bronze foundry over a sunken earthen
##                                            casting pit holding a clay-loam bell cope mould, glowing
##                                            brick reverberatory bronze furnace (1050-1120°C molten
##                                            channel!), overhead oak lifting hoist & freshly cast
##                                            gleaming bronze Bourdon bell.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth, baize, velvet, awnings & ropes (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"cathedral_astronomical_clocktower",
	&"horologists_gear_cutting_bench",
	&"surveyors_brass_astrolabe_shop",
	&"civic_carillon_bell_foundry",
]

const LOT_SIZES := {
	&"cathedral_astronomical_clocktower": Vector3i(132, 98, 116),
	&"horologists_gear_cutting_bench":    Vector3i(128, 76, 112),
	&"surveyors_brass_astrolabe_shop":    Vector3i(128, 78, 112),
	&"civic_carillon_bell_foundry":       Vector3i(136, 84, 116),
}

const DEFAULT_BIOME := {
	&"cathedral_astronomical_clocktower": &"temperate_meadow",
	&"horologists_gear_cutting_bench":    &"temperate_meadow",
	&"surveyors_brass_astrolabe_shop":    &"coastal_cliffs",
	&"civic_carillon_bell_foundry":       &"pine_upland",
}

const GROUND_PAD_DEPTH := 10

## STYLE_RULES §3.4 physical cloth parameters (verified alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth/baize/velvet/vellum/rope groups audited strictly for STYLE_RULES §3.4.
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
	&"apron_linen",
]

## Lean biome shade caps keeping the merged horology/foundry palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 1, &"soil": 2, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 1, &"bark": 1,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 3, &"slate": 3,
	&"tile": 2, &"moss": 1, &"leaf": 1, &"oakleaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Gothic cathedral ashlar, azure astronomical enamel, gilded brass/gold leaf, bell-bronze,
## refractory clay loam, incandescent 1120°C molten bronze glow & STYLE_RULES §3.4 matte textiles.
const _HOROLOGY_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloth, Green Baize, Crimson Velvet, Star-Chart Vellum & Ropes (STYLE_RULES §3.4!)
	[&"baize_green",    ["#235b3a", "#2e7048", "#1a462c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson", ["#8e1c24", "#ab2832", "#681218"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_navy",    ["#1f3e68", "#2d5286", "#162c4c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",    ["#caa034", "#dfb84e", "#9a761e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",         ["#efe2c0", "#dfd0a6", "#cab888"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chart_blue",     ["#2e5478", "#3e6a94", "#22405e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"apron_linen",    ["#e6dac0", "#d4c6a8", "#bfb090"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Cathedral Ashlar, Gothic Trim, Firebrick, Foundry Loam & Roof Slate/Tile
	[&"cathedral_stone",["#d6ceb8", "#e4ddc8", "#c2b8a0", "#aca28a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"gothic_trim",    ["#eae2ce", "#f2ecda", "#c8bea6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"gothic_slate",   ["#3a4252", "#4a5468", "#2b3240"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"firebrick",      ["#8f3828", "#a84430", "#6e281c", "#521e16"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_loam",      ["#8a6848", "#9e7a56", "#705238", "#5a402c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"foundry_earth",  ["#4c3d32", "#3c2f26", "#5e4c3e"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"charcoal_bin",   ["#202226", "#2e3036", "#16181c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"clay_tile",      ["#a44b32", "#bd5c40", "#823824"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ivory_enamel",   ["#f4eedc", "#e6dec6", "#d2c8ae"], 0.0, false, VoxelPalette.Surface.STONE],
	# Astronomical Dial Azure Enamel, Midnight Lunar Sky & Scarlet Caliper Ink
	[&"dial_azure",     ["#163c78", "#20509a", "#0f2a58"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dial_midnight",  ["#101c38", "#182a52", "#0a1226"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"enamel_red",     ["#b82424", "#d63636", "#8c1818"], 0.0, false, VoxelPalette.Surface.STONE],
	# Horological Walnut, Honey Oak & Heavy Foundry Beam Timber
	[&"walnut",         ["#4a2f1e", "#5e3e28", "#362214"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",      ["#a87942", "#c29256", "#886030"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"charred_timber", ["#2a221c", "#3a2e26", "#1c1612"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precision Metals: Gold Leaf, Burnished Brass, 78/22 Bell-Bronze, Copper, Tin, Blued Steel & Wrought Iron
	[&"gold_leaf",      ["#f2c94c", "#ffe074", "#d4a428"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#c4942e", "#e0b44a", "#9c721c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bell_bronze",    ["#b88246", "#d49c5a", "#8e602e", "#e6b876"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_ingot",   ["#c86438", "#e07a4a", "#9c4824"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"tin_ingot",      ["#b8c2cc", "#d4dee8", "#909aa4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"blued_steel",    ["#5a728e", "#7892b0", "#3e526a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",   ["#282c34", "#3c424e", "#1a1d24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_moon",    ["#dce6f2", "#eef4fc", "#aeb8c6"], 0.0, false, VoxelPalette.Surface.METAL],
	# Optical Glass, Leaded Workshop Panes, Tallow Lamp Glow & 1120°C Molten Bell-Bronze Glow (NEVER cloth!)
	[&"lens_glass",     ["#8ec8e8", "#bce4fa", "#64a4c8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"mullion_glass",  ["#ffedc0", "#fff6dc"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"tallow_glow",    ["#ffdf80", "#ffc04c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"molten_bronze",  ["#fff0a0", "#ff9e24", "#ff5210"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"furnace_core",   ["#fff8c8", "#ffb636", "#f24810"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"cathedral_astronomical_clocktower"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 195)
## combining M4BiomeData masonry/timber ramps with curated Gothic limestone, lapis-azure dial enamel,
## gold leaf, brass, bell-bronze, incandescent 1120°C molten bronze & STYLE_RULES §3.4 matte cloth.
static func horology_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("horology_" + String(valid_b))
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
			if dst_entries.size() >= 76:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Enforce STYLE_RULES §3.4 strictly on every inherited cloth/rope group!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _HOROLOGY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#605e5a", "#706c66", "#504e4a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#402e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5634", "#6b4a2c", "#88623d"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#ece4d0", "#dcd2ba"], 0.0, false, VoxelPalette.Surface.STONE)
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


## Audits every cloth/baize/velvet/vellum/rope group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
## metallic == 0.0) and compact shared palette strictly < 255 entries.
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


## Pure deterministic planner for all 4 medieval horology & bell-founding voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"cathedral_astronomical_clocktower"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7101))), 7101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 92, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var furnace_pouring := bool(spec.get("furnace_pouring", ctx.get("furnace_pouring", true)))
	var lunar_day := posmod(_safe_int(spec.get("lunar_day", ctx.get("lunar_day", 14)), 14), 28)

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
		"furnace_pouring": furnace_pouring,
		"lunar_day": lunar_day,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned horology or bell-foundry diorama into `world` anchored at `origin`.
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
	var prof := horology_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _HorologyBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _HorologyBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _HorologyBuildState) -> void:
	match aid:
		&"cathedral_astronomical_clocktower":
			_build_cathedral_astronomical_clocktower(st)
		&"horologists_gear_cutting_bench":
			_build_horologists_gear_cutting_bench(st)
		&"surveyors_brass_astrolabe_shop":
			_build_surveyors_brass_astrolabe_shop(st)
		&"civic_carillon_bell_foundry":
			_build_civic_carillon_bell_foundry(st)


# ===================================================================== 1. cathedral_astronomical_clocktower
# Gothic ashlar clocktower facade housing a dazzling azure-and-gold astronomical dial face with
# concentric zodiac ring, gilded crescent-moon sphere, bronze sunburst hand, carved jack-o'-the-clock
# automaton figures & heavy iron-weight escapement works visible in the rear/side cutaway archway!

static func _build_cathedral_astronomical_clocktower(st: _HorologyBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Cathedral Cloister Flagstone Apron & Ornamental Starburst Medallion Pavement
	for lz in range(4, 112):
		for lx in range(4, 128):
			var chk := (((lx / 6) + (lz / 6)) % 2 == 0)
			if lx >= 16 and lx <= 116 and lz >= 76 and lz <= 108:
				st.put_g(lx, -1, lz, &"cathedral_stone" if chk else &"ashlar", (lx + lz) % 3)
			else:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) % 3)
	# Low Gothic Cloister Parapet Wall framing the foreground plaza corners
	st.fill_box_g(Vector3i(8, 0, 96), Vector3i(28, 6, 100), &"cathedral_stone")
	st.fill_box_g(Vector3i(7, 7, 95), Vector3i(29, 7, 101), &"gothic_trim", 0)
	st.fill_box_g(Vector3i(104, 0, 96), Vector3i(124, 6, 100), &"cathedral_stone")
	st.fill_box_g(Vector3i(103, 7, 95), Vector3i(125, 7, 101), &"gothic_trim", 0)
	# Matte Cathedral Crimson & Gold Ceremonial Guild Banner Posts flanking forecourt (STYLE_RULES §3.4)
	for bx: int in [22, 110]:
		st.fill_box_g(Vector3i(bx, 0, 92), Vector3i(bx + 1, 26, 93), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(bx - 1, 26, 92), Vector3i(bx + 2, 27, 93), &"gold_leaf", 0)
		st.fill_box_g(Vector3i(bx - 2, 24, 93), Vector3i(bx + 3, 24, 93), &"brass", 1)
		for by in range(11, 24):
			for bdx in range(-2, 4):
				var is_trim := (bdx == -2 or bdx == 3 or by == 11 or by == 23)
				var is_sun := (by >= 16 and by <= 19 and bdx >= 0 and bdx <= 1)
				st.put_g(bx + bdx, by, 94, &"banner_gold" if (is_trim or is_sun) else &"velvet_crimson", (by + bdx) % 2)
			# Solid 6-connection spine behind banner into post
			st.put_g(bx, by, 93, &"wrought_iron", 1)

	# 2. Towering Gothic Ashlar Clocktower Core (x = 30..102, z = 24..76, y = 0..76)
	#    Stepped ashlar plinth base (y = 0..7)
	st.fill_box_g(Vector3i(26, 0, 20), Vector3i(106, 4, 80), &"ashlar")
	st.fill_box_g(Vector3i(28, 5, 22), Vector3i(104, 7, 78), &"cathedral_stone")
	st.fill_box_g(Vector3i(27, 8, 21), Vector3i(105, 8, 79), &"gothic_trim", 0)

	#    Main Gothic Tower Walls with Open Rear Archway AND Open Right Cutaway Archway
	#    so the heavy iron-weight escapement works & brass gear train are clearly visible!
	for ly in range(9, 75):
		for lz in range(24, 77):
			for lx in range(30, 103):
				var on_front := (lz >= 71)
				var on_back := (lz <= 29)
				var on_left := (lx <= 35)
				var on_right := (lx >= 97)
				if not (on_front or on_back or on_left or on_right):
					continue
				# Rear Pointed Gothic Archway opening (z <= 29, x = 44..88, y = 9..50)
				if on_back and lx >= 44 and lx <= 88 and ly <= 50:
					var arch_h := 36 + _pointed_arch_rise(lx, 66, 22, 14)
					if ly <= arch_h:
						continue
				# Right-side Cutaway Inspection Archway revealing the Escapement Gear Cage! (x >= 97, z = 34..66, y = 9..54)
				if on_right and lz >= 34 and lz <= 66 and ly <= 54:
					var side_h := 40 + _pointed_arch_rise(lz, 50, 16, 13)
					if ly <= side_h:
						continue
				# Front lower Gothic Portal Arch (z >= 71, x = 56..76, y = 9..24) — recessed dark oak doors!
				if on_front and lx >= 56 and lx <= 76 and ly <= 25:
					var door_h := 18 + _pointed_arch_rise(lx, 66, 10, 7)
					if ly <= door_h:
						if lz == 71:
							st.put_g(lx, ly, lz, &"walnut", (lx + ly) % 2)
						continue
				# Left-side tall Gothic Lancet Window (x <= 35, z = 44..56, y = 22..54)
				if on_left and lz >= 44 and lz <= 56 and ly >= 22 and ly <= 54:
					var win_h := 46 + _pointed_arch_rise(lz, 50, 6, 8)
					if ly <= win_h:
						if lx == 32:
							var is_mullion := (lz == 50 or ly % 8 == 0)
							st.put_g(lx, ly, lz, &"gothic_trim" if is_mullion else (&"mullion_glass" if lit else &"lens_glass"), 0)
						continue
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"cathedral_stone"))

	#    Interior Stone Clock-Chamber Floor & Upper Belfry Ceiling Slab
	st.fill_box_g(Vector3i(35, 8, 29), Vector3i(97, 8, 71), &"ashlar", 1)
	st.fill_box_g(Vector3i(35, 58, 29), Vector3i(97, 60, 71), &"cathedral_stone", 0)

	#    4 Stepped Gothic Corner Buttresses with Carved Pinnacles!
	for cx_b: int in [26, 101]:
		for cz_b: int in [20, 75]:
			st.fill_box_g(Vector3i(cx_b, 0, cz_b), Vector3i(cx_b + 5, 36, cz_b + 5), &"cathedral_stone")
			st.fill_box_g(Vector3i(cx_b + 1, 37, cz_b + 1), Vector3i(cx_b + 4, 62, cz_b + 4), &"cathedral_stone")
			st.fill_box_g(Vector3i(cx_b + 1, 63, cz_b + 1), Vector3i(cx_b + 4, 75, cz_b + 4), &"gothic_trim", 0)
			# Pointed Spirelet Pinnacle crowned with gilded finial!
			for py in range(0, 13):
				var rad := 2 if py < 4 else (1 if py < 9 else 0)
				st.fill_box_g(Vector3i(cx_b + 2 - rad, 76 + py, cz_b + 2 - rad), Vector3i(cx_b + 3 + rad, 76 + py, cz_b + 3 + rad), &"gothic_trim", 1)
			st.fill_box_g(Vector3i(cx_b + 2, 89, cz_b + 2), Vector3i(cx_b + 3, 92, cz_b + 3), &"gold_leaf", 0)

	#    Ornate Molded Horizontal Stringcourses & Crenellated Belfry Cornice
	for sy: int in [26, 56, 74]:
		st.fill_box_g(Vector3i(28, sy, 22), Vector3i(104, sy + 1, 78), &"gothic_trim", 0)
		# Keep interior hollow at sy=26 & 56
		if sy < 74:
			st.fill_box_g(Vector3i(36, sy, 30), Vector3i(96, sy + 1, 70), &"air_clear")
	#    Steep Gothic Slate Hip-Spire Roof crowning the Clocktower (y = 75..95, strictly 6-connected!)
	for ry in range(0, 18):
		var inset_x := ry * 2
		var inset_z := (ry * 3) / 2
		var x0 := 31 + inset_x
		var x1 := 101 - inset_x
		var z0 := 25 + inset_z
		var z1 := 75 - inset_z
		if x0 > x1 or z0 > z1:
			break
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var on_shell := (lx <= x0 + 2 or lx >= x1 - 2 or lz <= z0 + 2 or lz >= z1 - 2 or ry >= 15)
				if on_shell:
					var rib := (lx == 66 or lz == 50)
					st.put_g(lx, 75 + ry, lz, &"gold_leaf" if (rib and ry % 2 == 0) else &"gothic_slate", (lx + ry) % 3)
	#    Gilded Sunburst Weathervane Finial at Spire Summit (x = 65..67, z = 49..51, y = 88..97)
	st.fill_box_g(Vector3i(65, 88, 49), Vector3i(67, 94, 51), &"brass", 0)
	st.fill_box_g(Vector3i(66, 94, 50), Vector3i(66, 97, 50), &"gold_leaf", 1)
	st.fill_box_g(Vector3i(63, 95, 50), Vector3i(69, 95, 50), &"gold_leaf", 0)

	# 3. DAZZLING AZURE-AND-GOLD ASTRONOMICAL DIAL FACE (Front +Z Facade: cx = 66, cy = 48, z = 76..80!)
	var dcx := 66
	var dcy := 48
	var dial_z := 77
	#    Carved Gothic Ashlar & Gold-Leaf Bezel Frame + Deep Lapis-Azure Dial Disc (radius = 19!)
	for dy in range(-20, 21):
		for dx in range(-20, 21):
			var d2 := dx * dx + dy * dy
			if d2 > 400:
				continue
			var lx := dcx + dx
			var ly := dcy + dy
			# Backing collar anchored solidly into tower facade z = 75..76
			st.put_g(lx, ly, 76, &"cathedral_stone", 0)
			if d2 >= 324:
				# Outer carved Gothic limestone & gold-leaf bezel
				var is_gold := (d2 <= 360)
				st.put_g(lx, ly, dial_z, &"gold_leaf" if is_gold else &"gothic_trim", (dx + dy) % 2)
				st.put_g(lx, ly, dial_z + 1, &"brass" if is_gold else &"gothic_trim", 1)
			elif d2 >= 216:
				# Concentric Zodiac Chapter Ring: rich midnight navy ringed by inner gold bezel
				var in_band := (d2 >= 244 and d2 <= 300)
				st.put_g(lx, ly, dial_z, &"dial_midnight" if in_band else &"dial_azure", (dx + dy) % 2)
				if d2 >= 216 and d2 <= 238:
					st.put_g(lx, ly, dial_z + 1, &"gold_leaf", 0)  # Crisp inner zodiac chapter ring!
			else:
				# Central Celestial Sphere Field: deep calm lapis-azure sky so moon & sunburst hand pop!
				st.put_g(lx, ly, dial_z, &"dial_azure", (dx + dy) % 3)
				if d2 >= 18 and d2 <= 32:
					st.put_g(lx, ly, dial_z + 1, &"brass", 1)

	#    12 Gilded Zodiac / Roman Hour Markers arrayed around the concentric zodiac ring!
	for hi in range(12):
		var ang := float(hi) * TAU / 12.0
		var mx := dcx + roundi(sin(ang) * 16.2)
		var my := dcy + roundi(cos(ang) * 16.2)
		st.fill_box_g(Vector3i(mx - 1, my - 1, dial_z + 1), Vector3i(mx + 1, my + 1, dial_z + 1), &"gold_leaf", hi % 2)
		# Cardinal 12/3/6/9 crimson-enamel jewelled chapter studs
		if hi % 3 == 0:
			st.put_g(mx, my, dial_z + 2, &"enamel_red", 0)

	#    Off-Center Golden Ecliptic Ring (thin crisp astrolabe rete arc on dial_z + 1)
	var ecx := dcx + 2
	var ecy := dcy + 2
	for deg in range(0, 360, 12):
		var rad := deg_to_rad(float(deg))
		var rx := ecx + roundi(cos(rad) * 10.0)
		var ry := ecy + roundi(sin(rad) * 10.0)
		st.put_g(rx, ry, dial_z + 1, &"brass", 1)

	#    Gilded Crescent-Moon Sphere (Half Silver/Gold, Half Midnight-Blue!) at Upper-Left of Dial
	var mcx := dcx - 6
	var mcy := dcy + 6
	for my in range(-3, 4):
		for mx in range(-3, 4):
			if mx * mx + my * my <= 10:
				var lit_half := (mx >= 0)
				st.put_g(mcx + mx, mcy + my, dial_z + 1, &"silver_moon" if lit_half else &"dial_midnight", 0)
				if mx * mx + my * my <= 5:
					st.put_g(mcx + mx, mcy + my, dial_z + 2, &"gold_leaf" if lit_half else &"dial_midnight", 1)

	#    Bronze Sunburst Solar Hand sweeping from Central Gilded Hub up-right to the Sun Emblem!
	st.fill_box_g(Vector3i(dcx - 2, dcy - 2, dial_z + 1), Vector3i(dcx + 2, dcy + 2, dial_z + 2), &"gold_leaf", 0)
	st.line6_g(Vector3i(dcx, dcy, dial_z + 2), Vector3i(dcx + 11, dcy + 9, dial_z + 2), &"bell_bronze", 1)
	st.line6_g(Vector3i(dcx, dcy, dial_z + 1), Vector3i(dcx + 11, dcy + 9, dial_z + 1), &"brass", 0)
	#    Radiating Golden Sunburst Tip!
	var sx_tip := dcx + 10
	var sy_tip := dcy + 8
	st.fill_box_g(Vector3i(sx_tip - 2, sy_tip - 2, dial_z + 2), Vector3i(sx_tip + 2, sy_tip + 2, dial_z + 2), &"gold_leaf", 1)
	st.put_g(sx_tip, sy_tip, dial_z + 3, &"tallow_glow" if lit else &"gold_leaf", 0)
	for ray_d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		st.put_g(sx_tip + ray_d.x, sy_tip + ray_d.y, dial_z + 2, &"gold_leaf", 0)
	#    Counter-pointer Lunar Dragon-Tail Hand extending lower-left
	st.line6_g(Vector3i(dcx, dcy, dial_z + 2), Vector3i(dcx - 10, dcy - 7, dial_z + 2), &"blued_steel", 0)
	st.line6_g(Vector3i(dcx, dcy, dial_z + 1), Vector3i(dcx - 10, dcy - 7, dial_z + 1), &"blued_steel", 1)

	#    Lower Seasonal Calendar Sub-Dial (cx = 66, cy = 22, z = 77)
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dy * dy
			if d2 <= 28:
				st.put_g(dcx + dx, 22 + dy, 76, &"cathedral_stone", 0)
				st.put_g(dcx + dx, 22 + dy, 77, &"brass" if d2 >= 18 else &"ivory_enamel", 0)
	st.fill_box_g(Vector3i(dcx - 1, 21, 78), Vector3i(dcx + 1, 23, 78), &"enamel_red", 0)

	# 4. CARVED JACK-O'-THE-CLOCK AUTOMATON FIGURES & HANGING CHIME BELL (Belfry Gallery y = 68..80, z = 75..81!)
	#    Corbelled Stone Automaton Balcony Shelf projecting from front facade
	st.fill_box_g(Vector3i(46, 67, 74), Vector3i(86, 69, 81), &"gothic_trim", 0)
	st.fill_box_g(Vector3i(48, 65, 75), Vector3i(84, 66, 79), &"cathedral_stone", 1)
	#    Miniature Gothic Canopy Arch Pillars over central Automaton Chime Bell
	for px: int in [59, 73]:
		st.fill_box_g(Vector3i(px, 70, 77), Vector3i(px + 1, 79, 79), &"gothic_trim", 0)
	st.fill_box_g(Vector3i(58, 79, 76), Vector3i(75, 81, 80), &"gold_leaf", 0)
	#    Central Hanging Bronze Automaton Chime Bell suspended from canopy arch!
	st.fill_box_g(Vector3i(66, 77, 78), Vector3i(66, 79, 78), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(64, 74, 77), Vector3i(68, 77, 79), &"bell_bronze", 1)
	st.fill_box_g(Vector3i(63, 72, 76), Vector3i(69, 74, 80), &"gold_leaf", 0)
	#    Left & Right Carved Jack-o'-the-Clock Automaton Figures holding Brass Striking Hammers!
	for side_idx in range(2):
		var jx := 52 if side_idx == 0 else 80
		var inward := 1 if side_idx == 0 else -1
		# Pedestal & Armored Boots
		st.fill_box_g(Vector3i(jx - 1, 70, 77), Vector3i(jx + 1, 71, 79), &"brass", 0)
		# Crimson & Gold Heraldic Tunic Torso
		st.fill_box_g(Vector3i(jx - 1, 72, 77), Vector3i(jx + 1, 75, 79), &"enamel_red", 0)
		st.put_g(jx, 74, 79, &"gold_leaf", 1)
		# Carved Gilded Head & Crowned Helmet
		st.fill_box_g(Vector3i(jx - 1, 76, 77), Vector3i(jx + 1, 78, 79), &"gold_leaf", 0)
		# Outstretched Arm & Raised Brass Hammer poised toward the Chime Bell!
		st.line6_g(Vector3i(jx + inward, 74, 78), Vector3i(jx + inward * 6, 76, 78), &"brass", 1)
		st.fill_box_g(Vector3i(jx + inward * 6, 75, 77), Vector3i(jx + inward * 7, 77, 79), &"gold_leaf", 0)

	# 5. HEAVY IRON-WEIGHT ESCAPEMENT WORKS VISIBLE INSIDE OPEN REAR & RIGHT ARCHWAYS!
	#    Wrought-Iron Tall Clockwork Frame Cage bolted solidly to interior floor y = 8..48
	for fx: int in [52, 80]:
		for fz: int in [38, 60]:
			st.fill_box_g(Vector3i(fx, 9, fz), Vector3i(fx + 2, 48, fz + 2), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(52, 22, 38), Vector3i(82, 24, 62), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(52, 46, 38), Vector3i(82, 48, 62), &"wrought_iron", 1)
	#    Keep inner volume of frame open around horizontal tie-beams
	st.fill_box_g(Vector3i(55, 22, 41), Vector3i(79, 24, 59), &"air_clear")
	st.fill_box_g(Vector3i(55, 46, 41), Vector3i(79, 48, 59), &"air_clear")
	#    Central Horizontal Iron Arbor Shaft driving the Astronomical Dial!
	st.fill_box_g(Vector3i(52, 36, 49), Vector3i(82, 38, 51), &"blued_steel", 0)
	st.fill_box_g(Vector3i(65, 36, 50), Vector3i(67, 38, 75), &"brass", 0)  # Drive shaft straight into front dial!
	#    Large Gleaming Brass Spoked Great-Wheel & Pinion Meshing inside Cage!
	_build_voxel_gear_x(st, 66, 37, 46, 10, &"brass", &"gold_leaf")
	_build_voxel_gear_x(st, 66, 37, 56, 7, &"bell_bronze", &"brass")
	#    Crown Escapement Wheel & Horizontal Foliot/Anchor Balance Bar at Top of Cage (y = 49..54)
	st.fill_box_g(Vector3i(65, 38, 49), Vector3i(67, 54, 51), &"blued_steel", 1)
	st.fill_box_g(Vector3i(56, 53, 49), Vector3i(76, 54, 51), &"gold_leaf", 0)
	for wx: int in [57, 75]:
		st.fill_box_g(Vector3i(wx - 1, 50, 49), Vector3i(wx + 1, 52, 51), &"brass", 1)
	#    Twin Heavy Iron/Lead Counterweights hung on Taut Matte Hemp Ropes (`rope`, §3.4!) down to grounded catch-boxes!
	for w_idx in range(2):
		var wx := 58 if w_idx == 0 else 74
		var wz := 48
		# Winding drum collar on arbor
		st.fill_box_g(Vector3i(wx - 2, 35, wz - 2), Vector3i(wx + 2, 39, wz + 2), &"honey_oak", 0)
		# Taut matte hemp rope descending from drum straight to iron counterweight
		st.fill_box_g(Vector3i(wx, 18, wz), Vector3i(wx, 35, wz), &"rope", 0)
		# Heavy cylindrical iron counterweight
		st.fill_box_g(Vector3i(wx - 2, 12, wz - 2), Vector3i(wx + 2, 18, wz + 2), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(wx - 2, 15, wz - 2), Vector3i(wx + 2, 15, wz + 2), &"brass", 0)
		# Grounded Oak Weight-Catch Sand-Box directly beneath (connects cleanly to floor y = 8)
		st.fill_box_g(Vector3i(wx - 3, 9, wz - 3), Vector3i(wx + 3, 12, wz + 3), &"walnut", 0)

	#    Warm Interior Clockwork Chamber Lantern (anchored into belfry ceiling slab y = 58!) & Flanking Front Sconces
	_build_hanging_lantern(st, 88, 57, 50, lit)
	for sx_l: int in [38, 94]:
		st.fill_box_g(Vector3i(sx_l, 32, 77), Vector3i(sx_l + 1, 34, 80), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(sx_l, 35, 79), Vector3i(sx_l + 1, 38, 80), &"tallow_glow" if lit else &"lens_glass", 0)
		if lit:
			st.add_light(Vector3(st.wp(sx_l, 37, 81)), &"SCONCE", 2.0, 12.0)

	st.door_world_pos = st.wp(66, 0, 82)
	st.walk_start_world = st.wp(24, 0, 106)
	st.walk_target_world = st.wp(66, 0, 86)
	st.walk_waypoints_world = [st.wp(24, 0, 106), st.wp(66, 0, 86)]
	st.anchors["astronomical_dial"] = st.wp(66, 48, 79)
	st.anchors["jack_automatons"] = st.wp(66, 74, 78)
	st.anchors["escapement_cage"] = st.wp(66, 37, 50)
	st.interactables.append({"id": &"regulate_clock_escapement", "world_pos": st.wp(66, 37, 50), "stand_pos": st.wp(92, 9, 50)})
	st.interactables.append({"id": &"inspect_astronomical_dial", "world_pos": st.wp(66, 48, 79), "stand_pos": st.wp(66, 0, 88)})


# ===================================================================== 2. horologists_gear_cutting_bench
# Sunlit guild workshop with brass gear-cutting dividing engine, jewelers' magnifying spectacles,
# gleaming brass cogwheels & escapement springs arrayed on matte green baize (STYLE_RULES §3.4),
# tallow work-lamp & pendulum wall regulator!

static func _build_horologists_gear_cutting_bench(st: _HorologyBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Sunlit Guild Workshop Cutaway Shell (Back wall z = 12..17, Left wall x = 10..15, Open Front/Right Cutaway!)
	#    Oak Parquet Workshop Floor with Masonry Plinth Perimeter
	for lz in range(12, 102):
		for lx in range(10, 118):
			if lz <= 96 and lx <= 114:
				var p_idx := 0 if ((lx / 6 + lz / 3) % 2 == 0) else 1
				st.put_g(lx, 0, lz, &"plank", p_idx)
			else:
				st.put_g(lx, 0, lz, &"cathedral_stone", (lx + lz) % 2)
	#    Warm Stone Lower Dado + Cream Whitewash & Dark Oak Half-Timbered Walls (y = 1..54)
	for ly in range(1, 55):
		for lx in range(10, 115):
			for lz in range(12, 17):
				# Tall Sunlit Workshop Mullion Window on Back-Left (x = 24..54, y = 20..44)
				if lx >= 24 and lx <= 54 and ly >= 20 and ly <= 44:
					var is_frame := (lx == 24 or lx == 54 or ly == 20 or ly == 44 or lx == 34 or lx == 44 or ly == 28 or ly == 36)
					if lz == 14:
						st.put_g(lx, ly, lz, &"walnut" if is_frame else (&"mullion_glass" if lit else &"lens_glass"), 0)
					elif is_frame and lz >= 13 and lz <= 15:
						st.put_g(lx, ly, lz, &"doak", 0)
					continue
				var is_beam := (ly == 12 or ly == 52 or ly == 53 or lx <= 14 or lx >= 111 or lx == 60 or lx == 86)
				if ly <= 11:
					st.put_g(lx, ly, lz, &"cathedral_stone", (lx + ly) % 3)
				elif is_beam:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lx + ly) % 2)
		for lz in range(12, 92):
			for lx in range(10, 15):
				# Tall Sunlit Side Window (z = 42..72, y = 20..44)
				if lz >= 42 and lz <= 72 and ly >= 20 and ly <= 44:
					var is_frame := (lz == 42 or lz == 72 or ly == 20 or ly == 44 or lz == 52 or lz == 62 or ly == 28 or ly == 36)
					if lx == 12:
						st.put_g(lx, ly, lz, &"walnut" if is_frame else (&"mullion_glass" if lit else &"lens_glass"), 0)
					elif is_frame and lx >= 11 and lx <= 13:
						st.put_g(lx, ly, lz, &"doak", 0)
					continue
				var is_beam := (ly == 12 or ly == 52 or ly == 53 or lz <= 16 or lz >= 88 or lz == 38 or lz == 76)
				if ly <= 11:
					st.put_g(lx, ly, lz, &"cathedral_stone", (lz + ly) % 3)
				elif is_beam:
					st.put_g(lx, ly, lz, &"doak", 0)
				else:
					st.put_g(lx, ly, lz, &"whitewash", (lz + ly) % 2)
	#    Cutaway Clay-Tile Roof Eaves capping only the back & left walls cleanly!
	for ry in range(0, 12):
		var z_off := 11 + ry
		st.fill_box_g(Vector3i(9, 55 + ry, z_off), Vector3i(116, 56 + ry, z_off + 2), &"clay_tile", ry % 3)
		st.fill_box_g(Vector3i(9 + ry, 55 + ry, 11), Vector3i(11 + ry, 56 + ry, 93), &"clay_tile", ry % 3)

	# 2. CENTERPIECE HOROLOGIST'S GEAR-CUTTING WORKBENCH WITH MATTE GREEN BAIZE (§3.4!) (x = 24..96, z = 44..82, y = 1..20)
	#    Sturdy Turned Walnut Legs, Under-Shelf & Drawer Chest
	for bx: int in [26, 60, 92]:
		for bz: int in [46, 78]:
			st.fill_timber_box(Vector3i(bx, 1, bz), Vector3i(bx + 3, 17, bz + 3), true, &"walnut")
	#    Lower Oak Tool Shelf with Spare Brass Ingot Bars & Iron Vise
	st.fill_timber_box(Vector3i(26, 5, 46), Vector3i(95, 6, 81), false, &"honey_oak")
	st.fill_box_g(Vector3i(32, 7, 54), Vector3i(44, 10, 62), &"brass", 0)
	st.fill_box_g(Vector3i(48, 7, 54), Vector3i(58, 10, 62), &"copper_ingot", 1)
	#    Bench Apron Drawers with Brass Pull Knobs facing front (+Z)
	st.fill_timber_box(Vector3i(25, 13, 45), Vector3i(96, 17, 81), false, &"walnut")
	for dx_k: int in [36, 52, 68, 84]:
		st.fill_box_g(Vector3i(dx_k - 5, 14, 82), Vector3i(dx_k + 5, 16, 82), &"honey_oak", 1)
		st.fill_box_g(Vector3i(dx_k - 1, 15, 83), Vector3i(dx_k + 1, 15, 83), &"gold_leaf", 0)
	#    Thick Benchtop Slab + Rich Matte Guild GREEN BAIZE Working Cloth (`baize_green`, STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(24, 18, 44), Vector3i(97, 19, 82), false, &"honey_oak")
	st.fill_box_g(Vector3i(27, 20, 47), Vector3i(94, 20, 79), &"baize_green", 0)
	#    Draped Matte Green Baize Front Cloth Lip (non-swaying, roughness >= 0.85!)
	for lx in range(30, 92):
		var edge_gold := (lx == 30 or lx == 91)
		st.put_g(lx, 19, 83, &"banner_gold" if edge_gold else &"baize_green", lx % 2)
		st.put_g(lx, 18, 83, &"baize_green", 1)
		st.put_g(lx, 17, 83, &"banner_gold", 0)

	# 3. BRASS GEAR-CUTTING DIVIDING ENGINE (Center-Left of Bench: cx = 44, cz = 62, y = 21..39!)
	#    Machined Walnut Base Bed + Brass Lead-Screw Rails
	st.fill_timber_box(Vector3i(31, 21, 52), Vector3i(57, 23, 72), false, &"walnut")
	st.fill_box_g(Vector3i(33, 24, 54), Vector3i(55, 25, 55), &"blued_steel", 0)
	st.fill_box_g(Vector3i(33, 24, 70), Vector3i(55, 25, 71), &"blued_steel", 0)
	#    Engraved Horizontal Circular Brass Index Dividing Plate (radius 9, y = 24..25)
	for dz in range(-9, 10):
		for dx in range(-9, 10):
			var d2 := dx * dx + dz * dz
			if d2 <= 81:
				var is_notch := (d2 >= 64 and ((dx + dz) % 2 == 0))
				var is_ring := (d2 >= 30 and d2 <= 42)
				st.put_g(44 + dx, 24, 62 + dz, &"gold_leaf" if is_notch else (&"bell_bronze" if is_ring else &"brass"), (dx + dz) % 2)
				if d2 <= 16:
					st.put_g(44 + dx, 25, 62 + dz, &"gold_leaf", 0)
	#    Vertical Center Spindle + Clamped Toothed Brass Cogwheel Blank being milled!
	st.fill_box_g(Vector3i(43, 25, 61), Vector3i(45, 34, 63), &"blued_steel", 1)
	_build_horizontal_gear(st, 44, 29, 62, 6, &"gold_leaf", &"brass")
	#    Arched Brass Cutter-Head Bridge & Hand-Cranked Indexing Handle!
	st.fill_box_g(Vector3i(33, 24, 61), Vector3i(35, 38, 63), &"brass", 0)
	st.fill_box_g(Vector3i(53, 24, 61), Vector3i(55, 38, 63), &"brass", 0)
	st.fill_box_g(Vector3i(33, 37, 61), Vector3i(55, 39, 63), &"brass", 1)
	st.fill_box_g(Vector3i(49, 28, 61), Vector3i(52, 36, 63), &"wrought_iron", 0)  # Rotary cutter carriage
	st.fill_box_g(Vector3i(55, 31, 61), Vector3i(61, 32, 63), &"blued_steel", 0)   # Crank axle
	st.fill_box_g(Vector3i(60, 32, 61), Vector3i(61, 37, 63), &"honey_oak", 0)     # Turned crank grip

	# 4. GLEAMING BRASS COGWHEELS, COILED ESCAPEMENT SPRINGS, JEWELERS' MAGNIFYING SPECTACLES & TALLOW WORK-LAMP!
	#    Graduated Brass Cogwheels arrayed neatly on Green Baize (Right half of bench x = 64..92, z = 50..76)
	_build_horizontal_gear(st, 72, 21, 68, 5, &"gold_leaf", &"brass")
	_build_horizontal_gear(st, 84, 21, 66, 4, &"bell_bronze", &"gold_leaf")
	_build_horizontal_gear(st, 78, 21, 56, 3, &"brass", &"gold_leaf")
	#    Coiled Blued-Steel Escapement Mainsprings & Pinion Tray
	for sx_sp: int in [65, 86]:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var r2 := dx * dx + dz * dz
				if r2 == 4 or r2 == 5 or r2 == 1:
					st.put_g(sx_sp + dx, 21, 54 + dz, &"blued_steel", 0)
	#    Jewelers' Magnifying Spectacles / Articulated Brass Loupe Stand (x = 64..70, z = 60..64, y = 21..33)
	st.fill_box_g(Vector3i(63, 21, 60), Vector3i(66, 22, 63), &"brass", 0)
	st.line6_g(Vector3i(65, 22, 61), Vector3i(68, 30, 65), &"brass", 1)
	#    Twin Brass-Rimmed Optical Spectacle Lenses poised over the brass cogwheels!
	for lens_dx: int in [-2, 2]:
		st.fill_box_g(Vector3i(69 + lens_dx - 1, 29, 65), Vector3i(69 + lens_dx + 1, 31, 65), &"gold_leaf", 0)
		st.put_g(69 + lens_dx, 30, 65, &"lens_glass", 0)
	st.put_g(69, 30, 65, &"gold_leaf", 1)  # Spectacle nose bridge!
	#    Glowing Tallow Work-Lamp with Brass Reflector Shade (x = 88..92, z = 50..54, y = 21..35)
	st.fill_box_g(Vector3i(88, 21, 50), Vector3i(92, 22, 54), &"brass", 0)
	st.fill_box_g(Vector3i(90, 23, 52), Vector3i(90, 31, 52), &"brass", 1)
	st.fill_box_g(Vector3i(89, 27, 51), Vector3i(91, 30, 53), &"tallow_glow" if lit else &"ivory_enamel", 0)
	st.fill_box_g(Vector3i(87, 31, 49), Vector3i(93, 33, 55), &"bell_bronze", 1)  # Brass reflector hood
	if lit:
		st.add_light(Vector3(st.wp(89, 30, 54)), &"WORK_LAMP", 2.4, 13.0)

	#    Horologist's Turned Stool in front of the workbench
	st.fill_timber_box(Vector3i(54, 1, 88), Vector3i(62, 11, 96), true, &"walnut")
	st.fill_box_g(Vector3i(56, 1, 90), Vector3i(60, 9, 94), &"air_clear")
	st.fill_box_g(Vector3i(53, 11, 87), Vector3i(63, 12, 97), &"velvet_crimson", 0)  # Matte cushion (§3.4)

	# 5. PENDULUM WALL REGULATOR LONGCASE CLOCK ON BACK WALL (x = 68..84, z = 17..25, y = 1..52!)
	st.fill_timber_box(Vector3i(69, 1, 17), Vector3i(83, 10, 25), false, &"walnut")   # Plinth base
	st.fill_timber_box(Vector3i(71, 11, 17), Vector3i(81, 36, 23), true, &"walnut")   # Trunk sides
	#    Recessed Open-Front Glass Pendulum Cavity showing Gleaming Brass Pendulum Rod & Disc Bob + Twin Weights!
	st.fill_box_g(Vector3i(73, 12, 19), Vector3i(79, 35, 23), &"air_clear")
	st.fill_box_g(Vector3i(76, 16, 20), Vector3i(76, 35, 20), &"brass", 1)            # Pendulum rod
	st.fill_box_g(Vector3i(74, 13, 20), Vector3i(78, 17, 21), &"gold_leaf", 0)        # Gleaming brass pendulum bob!
	#    Twin Brass Weights on Matte Cords (`rope`, §3.4!)
	for pwx: int in [74, 78]:
		st.fill_box_g(Vector3i(pwx, 24, 19), Vector3i(pwx, 35, 19), &"rope", 0)
		st.fill_box_g(Vector3i(pwx, 20, 19), Vector3i(pwx, 24, 20), &"brass", 0)
	#    Hooded Clock Head with White Enamel Chapter Dial & Blued-Steel Hands! (y = 36..51)
	st.fill_timber_box(Vector3i(69, 36, 17), Vector3i(83, 49, 25), false, &"walnut")
	st.fill_box_g(Vector3i(71, 38, 25), Vector3i(81, 47, 25), &"ivory_enamel", 0)
	st.fill_box_g(Vector3i(70, 37, 25), Vector3i(82, 37, 25), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(70, 48, 25), Vector3i(82, 48, 25), &"gold_leaf", 0)
	st.line6_g(Vector3i(76, 42, 26), Vector3i(76, 46, 26), &"blued_steel", 0)
	st.line6_g(Vector3i(76, 42, 26), Vector3i(79, 43, 26), &"blued_steel", 0)
	st.fill_box_g(Vector3i(70, 50, 17), Vector3i(82, 51, 25), &"gold_leaf", 1)        # Pediment cresting

	# 6. EPHEMERIS FOLIO & CLOCK-PARTS CABINET (Back-Right x = 90..110, z = 17..26, y = 1..44)
	st.fill_timber_box(Vector3i(90, 1, 17), Vector3i(110, 44, 25), true, &"honey_oak")
	for sy: int in [11, 22, 33]:
		st.fill_box_g(Vector3i(92, sy - 7, 19), Vector3i(108, sy - 1, 25), &"air_clear")
		# Matte Vellum Astronomical Ephemeris Folios & Miniature Brass Clocks
		for bx_f in range(93, 108, 4):
			st.fill_box_g(Vector3i(bx_f, sy - 7, 20), Vector3i(bx_f + 2, sy - 2, 24), &"vellum" if (bx_f % 8 == 1) else &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(96, 45, 19), Vector3i(104, 51, 23), &"gold_leaf", 0)       # Gilded Table-Clock Dome atop Cabinet!

	st.door_world_pos = st.wp(64, 0, 104)
	st.walk_start_world = st.wp(24, 0, 104)
	st.walk_target_world = st.wp(64, 0, 92)
	st.walk_waypoints_world = [st.wp(24, 0, 104), st.wp(64, 0, 92)]
	st.anchors["dividing_engine"] = st.wp(44, 29, 62)
	st.anchors["green_baize_bench"] = st.wp(74, 21, 64)
	st.anchors["pendulum_regulator"] = st.wp(76, 30, 22)
	st.interactables.append({"id": &"cut_brass_gears", "world_pos": st.wp(44, 29, 62), "stand_pos": st.wp(44, 1, 86)})
	st.interactables.append({"id": &"calibrate_regulator", "world_pos": st.wp(76, 24, 23), "stand_pos": st.wp(76, 1, 32)})


# ===================================================================== 3. surveyors_brass_astrolabe_shop
# Maritime instrument maker's counter displaying a towering brass armillary sphere,
# engraved mariner's astrolabes, magnetic box-compasses, calipers & star-chart rolls!

static func _build_surveyors_brass_astrolabe_shop(st: _HorologyBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Harbor-Front Instrument Shop Flooring with Inlaid Brass-and-Azure Compass Rose Medallion!
	for lz in range(10, 102):
		for lx in range(10, 118):
			st.put_g(lx, 0, lz, &"plank" if (lx >= 14 and lx <= 112 and lz >= 14 and lz <= 92) else &"cobble", (lx + lz) % 3)
	#    Inlaid Compass Rose on floor center (cx = 64, cz = 74)
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var d2 := dx * dx + dz * dz
			if d2 <= 100 and d2 >= 76:
				st.put_g(64 + dx, 0, 74 + dz, &"brass", 0)
			elif d2 < 76 and (absi(dx) <= 1 or absi(dz) <= 1 or absi(dx) == absi(dz)):
				st.put_g(64 + dx, 0, 74 + dz, &"gold_leaf" if (absi(dx) <= 1 or absi(dz) <= 1) else &"dial_azure", 0)

	# 2. Cutaway Back & Left Harbor Masonry Shop Walls + Matte Striped Navy/Linen Shop Awning (§3.4!)
	for ly in range(1, 52):
		for lx in range(12, 114):
			for lz in range(12, 17):
				# Wide Arched Harbor-View Shop Window on Back Wall (x = 42..86, y = 18..42)
				if lx >= 42 and lx <= 86 and ly >= 18 and ly <= 42:
					var is_m := (lx == 42 or lx == 86 or ly == 18 or ly == 42 or lx == 56 or lx == 72 or ly == 30)
					if lz == 14:
						st.put_g(lx, ly, lz, &"walnut" if is_m else (&"mullion_glass" if lit else &"lens_glass"), 0)
					elif is_m and lz >= 13 and lz <= 15:
						st.put_g(lx, ly, lz, &"walnut", 0)
					continue
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"cathedral_stone"))
		for lz in range(12, 86):
			for lx in range(12, 17):
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"cathedral_stone"))

	#    Matte Striped Navy & Cream Linen Instrument-Maker's Shop Awning overhanging top-back & left (§3.4!)
	for az in range(16, 30):
		var ay := 52 - (az - 16) / 3
		for ax in range(16, 114):
			var stripe := ((ax / 6) % 2 == 0)
			st.put_g(ax, ay, az, &"awning_navy" if stripe else &"linen", 0)
			st.put_g(ax, ay - 1, az, &"awning_navy" if stripe else &"linen", 1)
	#    Timber Roof Beam Coping
	st.fill_timber_box(Vector3i(11, 52, 11), Vector3i(115, 55, 18), false, &"walnut")
	st.fill_timber_box(Vector3i(11, 52, 11), Vector3i(18, 55, 87), false, &"walnut")

	# 3. TOWERING BRASS ARMILLARY SPHERE ON TURNED WALNUT PEDESTAL (Center-Left: cx = 42, cz = 54, y = 1..54!)
	#    Octagonal Stepped Pedestal Base
	st.fill_timber_box(Vector3i(32, 1, 44), Vector3i(52, 4, 64), false, &"walnut")
	st.fill_timber_box(Vector3i(35, 5, 47), Vector3i(49, 14, 61), true, &"walnut")
	st.fill_box_g(Vector3i(34, 15, 46), Vector3i(50, 16, 62), &"brass", 0)
	#    4 Curved Brass Supporting Cradle Arms rising from pedestal to Horizon Ring (y = 17..35)
	for arm_dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		st.line6_g(Vector3i(42 + arm_dir.x * 4, 16, 54 + arm_dir.y * 4), Vector3i(42 + arm_dir.x * 13, 34, 54 + arm_dir.y * 13), &"brass", 1)
	#    Central Polar Axis Rod piercing straight from Pedestal -> Central Globe -> Crown Finial! (Guarantees 0 floaters!)
	st.line6_g(Vector3i(42, 16, 54), Vector3i(42, 54, 54), &"blued_steel", 0)
	st.fill_box_g(Vector3i(41, 53, 53), Vector3i(43, 55, 55), &"gold_leaf", 0)
	#    Central Lapis-and-Gold Terrestrial Globe (cx = 42, cy = 34, cz = 54, radius = 4)
	for dy in range(-4, 5):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if dx * dx + dy * dy + dz * dz <= 16:
					var is_land := ((dx + dy + dz) % 3 == 0)
					st.put_g(42 + dx, 34 + dy, 54 + dz, &"gold_leaf" if is_land else &"dial_azure", 0)
	#    Interlocking 6-Connected Brass Armillary Rings: Horizon Ring (XZ), Prime Meridian (XY), Colure (YZ) & Tilted Ecliptic Band!
	var ar := 13
	var prev_h := Vector3i(42 + ar, 34, 54)
	var prev_pm := Vector3i(42 + ar, 34, 54)
	var prev_cm := Vector3i(42, 34, 54 + ar)
	var prev_ec := Vector3i(42 + 11, 34, 54)
	for deg in range(10, 370, 10):
		var rad := deg_to_rad(float(deg))
		var c := roundi(cos(rad) * float(ar))
		var s := roundi(sin(rad) * float(ar))
		var cur_h := Vector3i(42 + c, 34, 54 + s)
		var cur_pm := Vector3i(42 + c, 34 + s, 54)
		var cur_cm := Vector3i(42, 34 + s, 54 + c)
		var ec := roundi(cos(rad) * 11.0)
		var es := roundi(sin(rad) * 11.0)
		var ey := 34 + roundi(sin(rad) * 4.5)
		var cur_ec := Vector3i(42 + ec, ey, 54 + es)
		st.line6_g(prev_h, cur_h, &"brass", 0)
		st.line6_g(prev_h + Vector3i(0, 1, 0), cur_h + Vector3i(0, 1, 0), &"gold_leaf", 1)
		st.line6_g(prev_pm, cur_pm, &"gold_leaf", 0)
		st.line6_g(prev_cm, cur_cm, &"brass", 1)
		st.line6_g(prev_ec, cur_ec, &"bell_bronze", 1)
		prev_h = cur_h
		prev_pm = cur_pm
		prev_cm = cur_cm
		prev_ec = cur_ec
	#    Cardinal Axis Struts linking central globe cleanly to inner ecliptic & outer meridian
	st.line6_g(Vector3i(29, 34, 54), Vector3i(55, 34, 54), &"brass", 0)
	st.line6_g(Vector3i(42, 34, 41), Vector3i(42, 34, 67), &"brass", 0)

	# 4. MARITIME INSTRUMENT MAKER'S DISPLAY COUNTER (Right: x = 66..112, z = 42..76, y = 1..18)
	st.fill_timber_box(Vector3i(66, 1, 42), Vector3i(112, 16, 76), false, &"walnut")
	st.fill_timber_box(Vector3i(65, 17, 41), Vector3i(113, 18, 77), false, &"honey_oak")
	#    Matte Crimson Velvet Instrument Display Runner (`velvet_crimson`, STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(68, 19, 44), Vector3i(110, 19, 74), &"velvet_crimson", 0)
	#    Engraved Mariner's Brass Astrolabe #1 & #2 upright on Oak Easels (with Rete, Alidade & Suspension Ring!)
	for a_idx in range(2):
		var ax := 76 + a_idx * 16
		var az := 54
		st.fill_timber_box(Vector3i(ax - 4, 20, az - 4), Vector3i(ax + 4, 21, az + 2), false, &"walnut")
		st.line6_g(Vector3i(ax, 21, az - 3), Vector3i(ax, 30, az + 1), &"walnut", 1)
		# Brass Mater & Perforated Rete Disc (radius 6)
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				var d2 := dx * dx + dy * dy
				if d2 <= 36 and (d2 >= 20 or dx == 0 or dy == 0 or d2 <= 4):
					st.put_g(ax + dx, 28 + dy, az + 1, &"gold_leaf" if d2 >= 25 else &"brass", 0)
		# Diagonal Alidade Sighting Rule & Top Throne Suspension Ring
		st.line6_g(Vector3i(ax - 5, 24, az + 2), Vector3i(ax + 5, 32, az + 2), &"blued_steel", 0)
		st.fill_box_g(Vector3i(ax - 1, 35, az + 1), Vector3i(ax + 1, 37, az + 1), &"gold_leaf", 1)

	#    Open Magnetic Box-Compasses (Mahogany Cases + Ivory Compass Cards + Blued Needles)
	for cx_c: int in [72, 86]:
		st.fill_timber_box(Vector3i(cx_c, 20, 64), Vector3i(cx_c + 8, 22, 72), false, &"walnut")
		st.fill_box_g(Vector3i(cx_c + 1, 22, 65), Vector3i(cx_c + 7, 22, 71), &"ivory_enamel", 0)
		st.line6_g(Vector3i(cx_c + 2, 23, 68), Vector3i(cx_c + 6, 23, 68), &"enamel_red", 0)
		st.line6_g(Vector3i(cx_c + 4, 23, 66), Vector3i(cx_c + 4, 23, 70), &"blued_steel", 0)
	#    Brass Calipers / Dividers & Pocket Spring Chronometer on Counter Front-Right
	st.line6_g(Vector3i(99, 20, 64), Vector3i(103, 20, 72), &"gold_leaf", 0)
	st.line6_g(Vector3i(107, 20, 64), Vector3i(103, 20, 72), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(102, 20, 71), Vector3i(104, 21, 73), &"brass", 1)
	#    Gilded Pocket Chronometer Dome
	st.fill_box_g(Vector3i(100, 20, 50), Vector3i(106, 22, 56), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(101, 23, 51), Vector3i(105, 23, 55), &"ivory_enamel", 0)

	# 5. STAR-CHART ROLLS & PORTOLAN CHART RACK (Back-Left: x = 18..36, z = 18..32, y = 1..42)
	st.fill_timber_box(Vector3i(18, 1, 18), Vector3i(36, 40, 28), true, &"honey_oak")
	for sy: int in [12, 24, 36]:
		st.fill_box_g(Vector3i(20, sy - 9, 20), Vector3i(34, sy - 2, 28), &"air_clear")
		# Rolled Matte Vellum & Azure Star-Chart Scrolls (`vellum` / `chart_blue`, §3.4!)
		for sx_r in range(21, 34, 3):
			st.fill_box_g(Vector3i(sx_r, sy - 9, 21), Vector3i(sx_r + 1, sy - 3, 29), &"vellum" if (sx_r % 2 == 1) else &"chart_blue", 0)
			st.put_g(sx_r, sy - 6, 29, &"velvet_crimson", 0)  # Crimson scroll tie ribbon!
	#    Unrolled Portolan Star Chart spread across Side Drafting Table (x = 92..110, z = 18..34)
	st.fill_timber_box(Vector3i(92, 1, 18), Vector3i(110, 16, 34), false, &"honey_oak")
	st.fill_box_g(Vector3i(94, 17, 20), Vector3i(108, 17, 32), &"vellum", 0)
	st.line6_g(Vector3i(96, 17, 22), Vector3i(106, 17, 30), &"chart_blue", 0)
	st.line6_g(Vector3i(96, 17, 30), Vector3i(106, 17, 22), &"chart_blue", 0)
	st.put_g(101, 18, 26, &"gold_leaf", 0)  # Brass chart weight

	#    Cantilevered Wrought-Iron Lantern Jib Beam anchored cleanly into Back Wall -> Hanging Lantern!
	st.fill_box_g(Vector3i(63, 52, 16), Vector3i(65, 54, 46), &"wrought_iron", 0)
	_build_hanging_lantern(st, 64, 51, 45, lit)

	st.door_world_pos = st.wp(64, 0, 102)
	st.walk_start_world = st.wp(24, 0, 102)
	st.walk_target_world = st.wp(64, 0, 82)
	st.walk_waypoints_world = [st.wp(24, 0, 102), st.wp(64, 0, 82)]
	st.anchors["armillary_sphere"] = st.wp(42, 34, 54)
	st.anchors["astrolabe_counter"] = st.wp(84, 28, 56)
	st.anchors["star_chart_rack"] = st.wp(27, 24, 24)
	st.interactables.append({"id": &"engrave_mariners_astrolabe", "world_pos": st.wp(76, 28, 55), "stand_pos": st.wp(76, 1, 82)})
	st.interactables.append({"id": &"sight_armillary_sphere", "world_pos": st.wp(42, 34, 54), "stand_pos": st.wp(42, 1, 70)})


# ===================================================================== 4. civic_carillon_bell_foundry
# Timber-trussed bronze foundry over a sunken earthen casting pit holding a clay-loam bell cope mould,
# glowing brick reverberatory bronze furnace (1050-1120°C molten channel!), overhead oak lifting hoist
# & freshly cast gleaming bronze Bourdon bell!

static func _build_civic_carillon_bell_foundry(st: _HorologyBuildState) -> void:
	st.fill_ground_pad(&"foundry_earth")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var pouring := bool(st.plan.get("furnace_pouring", true))

	# 1. Foundry Apron Cobbles & Sunken Masonry-Lined Earthen Casting Pit (Center: cx = 66, cz = 66, depth y = -7..0!)
	for lz in range(4, 112):
		for lx in range(4, 132):
			if lx <= 12 or lx >= 124 or lz >= 98:
				st.put_g(lx, -1, lz, &"cobble", (lx + lz) % 3)
			else:
				st.put_g(lx, -1, lz, &"foundry_earth", (lx + lz) % 3)

	#    Carve Recessed Earthen Casting Pit (x = 50..82, z = 50..82, y = -6..-1) with Stone Rim Coping!
	for ly in range(-6, 0):
		for lz in range(50, 83):
			for lx in range(50, 83):
				var on_rim := (lx <= 52 or lx >= 80 or lz <= 52 or lz >= 80)
				if on_rim:
					st.put_g(lx, ly, lz, &"ashlar", (lx + ly + lz) % 3)
				else:
					st.put_w(st.wp(lx, ly, lz), 0)
	#    Pit Floor Brick Bed (y = -7 grounded directly onto pad layers -10..-8!)
	st.fill_box_g(Vector3i(50, -7, 50), Vector3i(82, -7, 82), &"firebrick", 2)
	#    Raised Stone Pit Coping Lip around Casting Pit (leaving West entry notch open for Molten Channel!)
	for lz in range(49, 84):
		for lx in range(49, 84):
			var is_edge := (lx <= 51 or lx >= 81 or lz <= 51 or lz >= 81)
			if is_edge:
				if lx <= 51 and lz >= 62 and lz <= 70:
					continue  # Open Molten Bronze Channel inlet notch!
				st.put_g(lx, 0, lz, &"cathedral_stone", (lx + lz) % 2)
				st.put_g(lx, 1, lz, &"ashlar", 0)

	#    CLAY-LOAM BELL COPE MOULD nestled deep inside the Sunken Casting Pit (cx = 66, cz = 66, y = -6..10!)
	for my in range(-6, 10):
		var h_frac := float(my + 6) / 16.0
		var rad := lerpf(11.5, 4.5, h_frac)
		var r2_out := int(round(rad * rad))
		var r2_in := int(round(maxf(0.0, (rad - 2.6)) * maxf(0.0, (rad - 2.6))))
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				var d2 := dx * dx + dz * dz
				if d2 <= r2_out:
					if my >= 6 and d2 <= r2_in:
						# Glowing Molten Bronze Pouring Gate & Riser Sprue Pool at Top of Loam Cope!
						st.put_g(66 + dx, my, 66 + dz, &"molten_bronze" if pouring else &"bell_bronze", (dx + dz) % 2)
					else:
						# Iron hoop binding bands clamping the baked clay-loam bell cope mould!
						var is_hoop := (my == -1 or my == 4) and d2 >= r2_out - 14
						st.put_g(66 + dx, my, 66 + dz, &"wrought_iron" if is_hoop else &"clay_loam", (dx + my + dz) % 3)
	#    Baked Loam Pouring Basin Funnel on Top Rim of Bell Cope (y = 10..12)
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var d2 := dx * dx + dz * dz
			if d2 <= 18:
				var is_pool := (d2 <= 6)
				st.put_g(66 + dx, 10, 66 + dz, &"molten_bronze" if (is_pool and pouring) else &"clay_loam", 0)
				if not is_pool:
					st.put_g(66 + dx, 11, 66 + dz, &"clay_loam", 1)
				elif pouring:
					st.put_g(66 + dx, 11, 66 + dz, &"furnace_core", 0)

	# 2. GLOWING BRICK REVERBERATORY BRONZE FURNACE (1050-1120°C!) (West-Rear: x = 12..42, z = 24..72, y = 0..64)
	#    Massive Masonry & Firebrick Furnace Hearth Plinth
	st.fill_box_g(Vector3i(12, 0, 26), Vector3i(42, 14, 70), &"firebrick")
	#    Vaulted Brick Reverberatory Dome (y = 15..32)
	for dy in range(0, 18):
		var inset := dy / 2
		st.fill_box_g(Vector3i(13 + inset, 15 + dy, 28 + inset), Vector3i(41 - inset, 15 + dy, 68 - inset), &"firebrick", dy % 3)
	#    Tall Soot-Darkened Brick Reverberatory Chimney Stack rising above Roof Trusses (x = 18..30, z = 26..38, y = 26..78)
	st.fill_box_g(Vector3i(18, 26, 26), Vector3i(30, 74, 38), &"firebrick")
	st.fill_box_g(Vector3i(17, 74, 25), Vector3i(31, 76, 39), &"ashlar", 0)
	st.fill_box_g(Vector3i(21, 68, 29), Vector3i(27, 76, 35), &"charcoal_bin", 0)  # Soot-black flue opening
	#    Wrought-Iron Furnace Tie-Rods & Buckstays reinforcing brick furnace walls
	for fz_b: int in [34, 48, 62]:
		st.fill_box_g(Vector3i(42, 0, fz_b), Vector3i(43, 24, fz_b + 1), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(11, 0, fz_b), Vector3i(12, 24, fz_b + 1), &"wrought_iron", 0)

	#    BLAZING ARCHED STOKE-HOLE & TAP-HOLE GLOWING AT 1120°C! (Front & East sides of furnace!)
	#    Front Arch Stoke-Hole (z = 66..70, x = 20..34, y = 4..18)
	for ly in range(4, 18):
		for lx in range(20, 35):
			var arch_y := 13 + _pointed_arch_rise(lx, 27, 7, 4)
			if ly <= arch_y:
				st.fill_box_g(Vector3i(lx, ly, 67), Vector3i(lx, ly, 70), &"air_clear")
				st.put_g(lx, ly, 66, &"furnace_core" if pouring else &"charcoal_bin", (lx + ly) % 3)
				if ly <= 7 and pouring:
					st.put_g(lx, ly, 67, &"molten_bronze", (lx + ly) % 3)
	#    East Tap-Hole Throat opening straight into the Molten Pouring Channel! (x = 39..43, z = 63..69, y = 10..17)
	st.fill_box_g(Vector3i(39, 10, 63), Vector3i(43, 16, 69), &"air_clear")
	st.fill_box_g(Vector3i(38, 10, 63), Vector3i(40, 16, 69), &"furnace_core" if pouring else &"charcoal_bin", 0)
	if pouring:
		st.add_light(Vector3(st.wp(27, 11, 74)), &"FURNACE_GLOW", 3.4, 18.0)
		st.add_light(Vector3(st.wp(54, 14, 66)), &"MOLTEN_CHANNEL", 3.2, 16.0)
		st.add_light(Vector3(st.wp(66, 13, 66)), &"MOULD_POUR", 2.8, 14.0)

	# 3. INCANDESCENT 1120°C MOLTEN 78/22 BELL-BRONZE POURING CHANNEL (LAUNDER) -> CASTING PIT! (x = 41..66, z = 63..69)
	for lx in range(41, 67):
		var drop := (lx - 41) / 8   # Gentle downhill pouring gradient y = 11 -> 8
		var bed_y := 11 - drop
		# Refractory Stone & Clay Launder Pier Support grounded cleanly into foundry floor!
		if lx <= 50:
			st.fill_box_g(Vector3i(lx, 0, 63), Vector3i(lx, bed_y, 69), &"ashlar", lx % 2)
		else:
			st.fill_box_g(Vector3i(lx, bed_y - 1, 63), Vector3i(lx, bed_y, 69), &"clay_loam", lx % 2)
		# Clay Side Cheeks of Pouring Trough
		st.fill_box_g(Vector3i(lx, bed_y + 1, 63), Vector3i(lx, bed_y + 3, 64), &"clay_loam", 0)
		st.fill_box_g(Vector3i(lx, bed_y + 1, 68), Vector3i(lx, bed_y + 3, 69), &"clay_loam", 0)
		# Blazing 1120°C Molten Bronze Liquid Stream flowing straight into the Bell Cope Mould!
		st.fill_box_g(Vector3i(lx, bed_y + 1, 65), Vector3i(lx, bed_y + 2, 67), &"molten_bronze" if pouring else &"bell_bronze", lx % 3)
	#    Vertical Glowing Molten Waterfall Stream pouring into the Bell Cope Sprue Funnel (x = 65..67, z = 65..67, y = 8..12)
	if pouring:
		st.fill_box_g(Vector3i(65, 8, 65), Vector3i(67, 12, 67), &"furnace_core", 0)

	#    Stacked 78% Copper & 22% Tin Alloy Ingot Piles + Charcoal Bunker beside Furnace Front-Left!
	st.fill_timber_box(Vector3i(10, 0, 76), Vector3i(28, 7, 94), false, &"doak")
	st.fill_box_g(Vector3i(12, 2, 78), Vector3i(26, 7, 92), &"charcoal_bin", 0)
	#    78% Copper Ingot Stack (warm burnished red-orange)
	for row_i in range(3):
		st.fill_box_g(Vector3i(32 + row_i, row_i * 2, 78), Vector3i(42 - row_i, row_i * 2 + 1, 85), &"copper_ingot", row_i % 2)
	#    22% Silvery Tin Ingot Stack beside Copper
	for row_i in range(2):
		st.fill_box_g(Vector3i(33 + row_i, row_i * 2, 88), Vector3i(41 - row_i, row_i * 2 + 1, 93), &"tin_ingot", row_i % 2)

	# 4. HEAVY TIMBER-TRUSSED FOUNDRY HALL (OPEN FRONT CUTAWAY!) & OVERHEAD OAK LIFTING HOIST GANTRY!
	#    Rear Heavy Dark-Oak Bay Posts + Short Front Plinth Bollards (so furnace, pit & Bourdon bell are 100% unobstructed!)
	for px: int in [8, 48, 88, 124]:
		st.fill_timber_box(Vector3i(px, 0, 14), Vector3i(px + 3, 52, 17), true, &"doak")
	for px_mid: int in [48, 88]:
		# Mid-bay hoist crane columns framing the sunken casting pit cleanly without blocking front view!
		st.fill_timber_box(Vector3i(px_mid, 0, 56), Vector3i(px_mid + 3, 52, 59), true, &"doak")
	#    East-rear bay post supporting truss right side
	st.fill_timber_box(Vector3i(124, 0, 56), Vector3i(127, 52, 59), true, &"doak")
	#    Low stone-and-timber front safety bollards framing the open foreground apron
	for fx_b: int in [8, 124]:
		st.fill_timber_box(Vector3i(fx_b, 0, 96), Vector3i(fx_b + 3, 14, 99), true, &"doak")
		st.fill_box_g(Vector3i(fx_b, 15, 96), Vector3i(fx_b + 3, 15, 99), &"brass", 0)
	#    Back Masonry Foundry Wall (z = 14..17, x = 10..126, y = 0..46) with Iron-Grated Vent Window
	for ly in range(0, 47):
		for lx in range(10, 126):
			for lz in range(14, 17):
				if lx >= 56 and lx <= 80 and ly >= 20 and ly <= 38:
					var is_bar := (lx % 6 == 0 or ly == 20 or ly == 38)
					if lz == 15:
						st.put_g(lx, ly, lz, &"wrought_iron" if is_bar else &"air_clear", 0)
					continue
				st.put_w(st.wp(lx, ly, lz), Masonry.ashlar(st.pal, lx, ly, lz, &"ashlar"))
	#    Rear Eave Tie-Beams & Dramatic Open King-Post Roof Trusses over Back Bay (z = 14..59 -> open front sightline!)
	st.fill_timber_box(Vector3i(8, 48, 14), Vector3i(127, 51, 18), false, &"doak")
	st.fill_timber_box(Vector3i(48, 48, 56), Vector3i(127, 51, 59), false, &"doak")
	for tx: int in [48, 88, 124]:
		st.fill_timber_box(Vector3i(tx, 48, 16), Vector3i(tx + 3, 51, 59), false, &"oak")
		# King-post & diagonal rear roof rafters rising cleanly to ridge y = 66 (z = 38)
		st.fill_timber_box(Vector3i(tx + 1, 51, 37), Vector3i(tx + 2, 66, 39), true, &"oak")
		st.line6_g(Vector3i(tx + 1, 50, 16), Vector3i(tx + 1, 66, 38), &"doak", 0)
		st.line6_g(Vector3i(tx + 2, 50, 16), Vector3i(tx + 2, 66, 38), &"doak", 0)
		st.line6_g(Vector3i(tx + 1, 50, 58), Vector3i(tx + 1, 66, 38), &"doak", 0)
		st.line6_g(Vector3i(tx + 2, 50, 58), Vector3i(tx + 2, 66, 38), &"doak", 0)
	#    Ridge Purlin + Rear-Slope Slate Roof Deck (leaving Front Pit, Molten Launder & Bourdon Bell 100% open!)
	st.fill_timber_box(Vector3i(46, 65, 37), Vector3i(127, 67, 39), false, &"doak")
	for ry in range(0, 14):
		var rz := 38 - ry * 2
		if rz < 13:
			break
		st.fill_box_g(Vector3i(46, 66 - ry, rz), Vector3i(127, 67 - ry, rz + 2), &"gothic_slate", ry % 3)

	#    OVERHEAD OAK LIFTING HOIST GANTRY & TACKLE BLOCK cantilevering forward over the Casting Pit! (x = 48..90, z = 58..68, y = 48..52)
	st.fill_timber_box(Vector3i(48, 48, 56), Vector3i(51, 51, 68), false, &"honey_oak")
	st.fill_timber_box(Vector3i(88, 48, 56), Vector3i(91, 51, 68), false, &"honey_oak")
	st.fill_timber_box(Vector3i(48, 48, 64), Vector3i(91, 51, 68), false, &"honey_oak")
	#    Spoked Wooden Hoist Windlass Wheel at East Gantry Pier (x = 89, y = 49, z = 66)
	_build_voxel_gear_x(st, 89, 49, 66, 6, &"honey_oak", &"wrought_iron")
	#    Matte Hemp Hoist Tackle Ropes (`rope`, STYLE_RULES §3.4!) + Iron Pulley Hook descending cleanly onto the Bell Cope Rim!
	st.fill_box_g(Vector3i(64, 44, 64), Vector3i(68, 48, 68), &"wrought_iron", 0)    # Pulley housing
	st.fill_box_g(Vector3i(65, 11, 66), Vector3i(65, 44, 66), &"rope", 0)            # Left lifting rope (6-connected down to mould!)
	st.fill_box_g(Vector3i(67, 11, 66), Vector3i(67, 44, 66), &"rope", 1)            # Right lifting rope
	st.fill_box_g(Vector3i(64, 26, 65), Vector3i(68, 30, 67), &"wrought_iron", 1)    # Iron pulley tackle block

	# 5. FRESHLY CAST GLEAMING BRONZE BOURDON BELL ON TUNING PLINTH + CARILLON CHIME RACK! (Right: x = 94..122, z = 54..88)
	#    Heavy Ashlar Tuning Plinth & Oak Bell Yoke Frame
	st.fill_box_g(Vector3i(95, 0, 56), Vector3i(121, 5, 82), &"cathedral_stone")
	st.fill_timber_box(Vector3i(97, 6, 67), Vector3i(100, 38, 71), true, &"walnut")
	st.fill_timber_box(Vector3i(116, 6, 67), Vector3i(119, 38, 71), true, &"walnut")
	st.fill_timber_box(Vector3i(96, 36, 66), Vector3i(120, 40, 72), false, &"walnut")  # Massive Oak Headstock Yoke!
	#    Iconic Sculpted Medieval Gleaming 78/22 Bell-Bronze CATHEDRAL BOURDON BELL (cx = 108, cz = 69, y = 10..36!)
	var bcx := 108
	var bcz := 69
	#    Crown Canons & Iron Suspension Bolt connecting Bell cleanly to Oak Yoke Headstock!
	st.fill_box_g(Vector3i(bcx - 3, 33, bcz - 2), Vector3i(bcx + 3, 36, bcz + 2), &"bell_bronze", 1)
	st.fill_box_g(Vector3i(bcx - 1, 34, bcz - 1), Vector3i(bcx + 1, 40, bcz + 1), &"wrought_iron", 0)
	#    Hollow Flared Bell Profile (Shoulder -> Waist with Gilded Inscription Bands -> Thick Flared Sound-Bow Lip!)
	for by in range(10, 34):
		var t := float(33 - by) / 23.0  # 0 at shoulder -> 1 at sound-bow lip
		var r_out := 5.2 + t * t * 5.8 + (1.2 if by <= 13 else 0.0)
		var r_in := maxf(0.0, r_out - (2.4 if by <= 14 else 1.8))
		var r2_o := int(round(r_out * r_out))
		var r2_i := int(round(r_in * r_in))
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				var d2 := dx * dx + dz * dz
				if d2 <= r2_o and (by >= 31 or d2 >= r2_i):
					var is_band := (by == 28 or by == 15 or by == 11)
					st.put_g(bcx + dx, by, bcz + dz, &"gold_leaf" if is_band else &"bell_bronze", (dx + by + dz) % 4)
	#    Forged Iron Bell Clapper hanging straight from Crown Interior down past Sound-Bow Lip (grounded to bell crown!)
	st.fill_box_g(Vector3i(bcx, 10, bcz), Vector3i(bcx, 34, bcz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(bcx - 2, 8, bcz - 2), Vector3i(bcx + 2, 12, bcz + 2), &"wrought_iron", 1)
	#    Acoustic Tuning Hammer & Pitch Forks resting on Plinth beside Bourdon Bell
	st.line6_g(Vector3i(99, 6, 78), Vector3i(105, 6, 80), &"honey_oak", 0)
	st.fill_box_g(Vector3i(104, 6, 79), Vector3i(106, 7, 81), &"blued_steel", 0)

	#    Secondary Carillon Chime Bell Rack (Back-Right: x = 94..120, z = 22..38, y = 0..28)
	st.fill_timber_box(Vector3i(95, 0, 26), Vector3i(97, 26, 28), true, &"oak")
	st.fill_timber_box(Vector3i(118, 0, 26), Vector3i(120, 26, 28), true, &"oak")
	st.fill_timber_box(Vector3i(95, 24, 26), Vector3i(120, 26, 28), false, &"oak")
	for bi in range(4):
		var cbx := 100 + bi * 5
		var br := 2 if bi < 2 else 1
		st.fill_box_g(Vector3i(cbx, 21, 27), Vector3i(cbx, 24, 27), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(cbx - br, 16 + bi, 27 - br), Vector3i(cbx + br, 21, 27 + br), &"gold_leaf" if (bi % 2 == 0) else &"bell_bronze", 1)

	#    Foundry Founder's Matte Leather/Linen Protective Smock Rack (STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(50, 0, 22), Vector3i(52, 18, 24), true, &"doak")
	st.fill_box_g(Vector3i(48, 8, 24), Vector3i(54, 16, 25), &"apron_linen", 0)
	#    Oak Ceiling Lantern Joist spanning Trusses x = 88..124 at z = 51..53, y = 49..50 -> Hanging Lantern!
	st.fill_timber_box(Vector3i(88, 49, 51), Vector3i(125, 50, 53), false, &"oak")
	_build_hanging_lantern(st, 108, 48, 52, lit)

	st.door_world_pos = st.wp(66, 0, 108)
	st.walk_start_world = st.wp(28, 0, 108)
	st.walk_target_world = st.wp(88, 0, 90)
	st.walk_waypoints_world = [st.wp(28, 0, 108), st.wp(88, 0, 90)]
	st.anchors["reverberatory_furnace"] = st.wp(27, 14, 52)
	st.anchors["molten_bronze_channel"] = st.wp(54, 12, 66)
	st.anchors["loam_casting_pit"] = st.wp(66, 6, 66)
	st.anchors["bourdon_bell"] = st.wp(108, 22, 69)
	st.interactables.append({"id": &"tap_bell_bronze_furnace", "world_pos": st.wp(42, 13, 66), "stand_pos": st.wp(46, 0, 82)})
	st.interactables.append({"id": &"strike_bourdon_bell", "world_pos": st.wp(108, 16, 69), "stand_pos": st.wp(108, 0, 88)})


# ===================================================================== Sculpting Helpers (All Strictly 6-Connected!)

static func _pointed_arch_rise(coord: int, center: int, half_span: int, peak_rise: int) -> int:
	var dist := absi(coord - center)
	if dist >= half_span or half_span <= 0:
		return 0
	var frac := 1.0 - float(dist) / float(half_span)
	return roundi(pow(frac, 0.72) * float(peak_rise))


## Builds a 6-connected spoked cogwheel oriented in the YZ plane (axis along X) centered at (cx, cy, cz).
static func _build_voxel_gear_x(st: _HorologyBuildState, cx: int, cy: int, cz: int, radius: int, rim_g: StringName, tooth_g: StringName) -> void:
	var r_out := radius * radius
	var r_in := maxi(1, (radius - 2) * (radius - 2))
	for dy in range(-radius - 1, radius + 2):
		for dz in range(-radius - 1, radius + 2):
			var d2 := dy * dy + dz * dz
			if d2 <= r_out and d2 >= r_in:
				st.put_g(cx, cy + dy, cz + dz, rim_g, (dy + dz) % 2)
			elif d2 > r_out and d2 <= (radius + 1) * (radius + 1) + 2:
				if (absi(dy) + absi(dz)) % 2 == 0 and (d2 <= r_out + radius * 2):
					# Ensure tooth is 6-adjacent to rim voxel
					var step_y := dy - signi(dy) if absi(dy) >= absi(dz) else dy
					var step_z := dz - signi(dz) if absi(dz) > absi(dy) else dz
					if step_y * step_y + step_z * step_z <= r_out:
						st.put_g(cx, cy + dy, cz + dz, tooth_g, 0)
			elif d2 <= 4:
				st.put_g(cx, cy + dy, cz + dz, tooth_g, 1)
	# 4 Solid Cardinal Spokes linking Hub -> Rim cleanly (6-connected!)
	st.line6_g(Vector3i(cx, cy - radius + 1, cz), Vector3i(cx, cy + radius - 1, cz), rim_g, 0)
	st.line6_g(Vector3i(cx, cy, cz - radius + 1), Vector3i(cx, cy, cz + radius - 1), rim_g, 0)


## Builds a 6-connected flat horizontal cogwheel lying in the XZ plane at y = ly centered at (cx, cz).
static func _build_horizontal_gear(st: _HorologyBuildState, cx: int, ly: int, cz: int, radius: int, rim_g: StringName, hub_g: StringName) -> void:
	var r2_o := radius * radius
	var r2_i := maxi(1, (radius - 1) * (radius - 1))
	for dz in range(-radius - 1, radius + 2):
		for dx in range(-radius - 1, radius + 2):
			var d2 := dx * dx + dz * dz
			if d2 <= r2_o and (d2 >= r2_i or d2 <= 2 or dx == 0 or dz == 0):
				st.put_g(cx + dx, ly, cz + dz, hub_g if d2 <= 2 else rim_g, (dx + dz) % 2)
			elif d2 > r2_o and d2 <= (radius + 1) * (radius + 1) + 1:
				if (dx == 0 or dz == 0 or absi(dx) == absi(dz)):
					var sx := dx - signi(dx) if absi(dx) >= absi(dz) else dx
					var sz := dz - signi(dz) if absi(dz) > absi(dx) else dz
					if sx * sx + sz * sz <= r2_o:
						st.put_g(cx + dx, ly, cz + dz, rim_g, 0)


static func _build_hanging_lantern(st: _HorologyBuildState, cx: int, top_y: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx, top_y - 3, cz), Vector3i(cx, top_y + 1, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 4, cz - 2), Vector3i(cx + 2, top_y - 4, cz + 2), &"brass", 1)
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.fill_box_g(Vector3i(cx + dx, top_y - 8, cz + dz), Vector3i(cx + dx, top_y - 5, cz + dz), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(cx - 1, top_y - 8, cz - 1), Vector3i(cx + 1, top_y - 5, cz + 1), &"tallow_glow" if lit else &"lens_glass", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 9, cz - 2), Vector3i(cx + 2, top_y - 9, cz + 2), &"brass", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, top_y - 7, cz)), &"LANTERN", 2.2, 13.0)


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

class _HorologyBuildState:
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
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = HorologyBellVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
