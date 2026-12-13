class_name GoldsmithVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Master Goldsmiths, Lapidary Gem-Cutters,
## Touchstone Fire-Assay, Cloisonné Enamelling & Crown Jewel Hallmarks natively inside
## `game/crafting/goldsmiths/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 jewel-rich medieval voxel dioramas (1/16 m voxel scale, 4-way cardinal facing 0/1/2/3):
##   1. `goldsmiths_filigree_and_enamel_kiln`     — Vaulted goldsmith's workshop with glowing 810°C
##                                                  brick muffle enamel kiln & tall ventilated chimney
##                                                  hood, curved semicircular jeweler's bench with
##                                                  leather skin-apron catch-tray, golden cloisonné
##                                                  chalice & cobalt/ruby/emerald enamel frit jars,
##                                                  drawplate, chasing hammers & Guild Hall banner.
##   2. `lapidary_gem_faceting_mill`              — Bright sunlit stone lapidary bench with hand-cranked
##                                                  horizontal pewter faceting lap-wheel, brass dop-sticks
##                                                  holding faceted ruby/sapphire/emerald crystals, brass
##                                                  OpticsLensSim jeweler's loupe stand, diamond-dust
##                                                  emery horn & matte velvet gem-grading tray (§3.4).
##   3. `goldsmiths_hall_touchstone_assay_court`  — Guild Hall assay chamber with polished black Lydian
##                                                  Touchstone slab, tiered gold test-needles rack,
##                                                  glass-enclosed precision brass assay balance scale,
##                                                  steel hallmark punch-die block & Guild Condemnation
##                                                  Anvil, iron bullion coffer & RoT Guild Banner (§3.4).
##   4. `royal_jewel_house_regalia_vault`         — Iron-grilled vaulted Royal Treasury display chamber
##                                                  housing a crimson-velvet draped dais (§3.4 matte)
##                                                  crowned with a blazing Ruby-and-Gold Royal Crown,
##                                                  Gilded Cloisonné Cathedral Reliquary, engraved
##                                                  heraldic Signet Rings, Sterling Chalice & twin sconces.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`0/+Z`, `1/+X`, `2/-Z`, `3/-X`) with 4/4 unique hashes & identical counts
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth/velvet/banners/vellum (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% Rule-of-Tincture `HeraldryGenerator` banners
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"goldsmiths_filigree_and_enamel_kiln",
	&"lapidary_gem_faceting_mill",
	&"goldsmiths_hall_touchstone_assay_court",
	&"royal_jewel_house_regalia_vault",
]

const LOT_SIZES := {
	&"goldsmiths_filigree_and_enamel_kiln":    Vector3i(128, 82, 112),
	&"lapidary_gem_faceting_mill":             Vector3i(128, 76, 112),
	&"goldsmiths_hall_touchstone_assay_court": Vector3i(128, 78, 112),
	&"royal_jewel_house_regalia_vault":        Vector3i(132, 86, 116),
}

const DEFAULT_BIOME := {
	&"goldsmiths_filigree_and_enamel_kiln":    &"temperate_meadow",
	&"lapidary_gem_faceting_mill":             &"temperate_meadow",
	&"goldsmiths_hall_touchstone_assay_court": &"temperate_meadow",
	&"royal_jewel_house_regalia_vault":        &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"velvet_crimson",
	&"velvet_royal_blue",
	&"velvet_emerald",
	&"vellum",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged goldsmith & jewel palette strictly < 255 entries (~185).
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated Goldsmiths' Hall, Lapidary Jewel, Cloisonné Enamel & Crown Treasury Palette!
const _GOLDSMITH_EXTRA_GROUPS := [
	# Matte Non-Swaying Velvets, Vellum & 100% Rule-of-Tincture Heraldry Tinctures (STYLE_RULES §3.4!)
	[&"velvet_crimson",    ["#8e1422", "#aa2030", "#660c16"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal_blue", ["#183878", "#264e9a", "#102654"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_emerald",    ["#185a34", "#247446", "#103e22"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",            ["#f2e5c6", "#e2d2aa", "#ccb98c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",            ["#d8aa32", "#ecc24c", "#a47e1c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",        ["#e8e2d4", "#f6f2e8", "#bab2a0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",         ["#9e2022", "#bc3032", "#701214"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",         ["#1d4888", "#2c60ab", "#12305c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",          ["#226438", "#30804c", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",         ["#22242a", "#343840", "#14161a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",       ["#60246e", "#7c348c", "#40144a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Vault Limestone, Kiln Firebrick, Lydian Touchstone, Dark Treasury Marble, Terracotta & Horn
	[&"vault_limestone",   ["#ded5c2", "#ece4d2", "#c6bc9f", "#aea48c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"kiln_firebrick",    ["#9a3622", "#b6462e", "#762618"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lydian_touchstone", ["#16181e", "#222630", "#0c0e12"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_marble",      ["#323846", "#424a5a", "#222632"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",        ["#b24e30", "#c85e3e", "#8a3820"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"horn_ivory",        ["#e6dac0", "#d4c4a2", "#b8a682"], 0.0, false, VoxelPalette.Surface.STONE],
	# Jeweler's Benches & Workshop Timbers
	[&"walnut",            ["#482c1c", "#5e3c26", "#321e12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",          ["#6a261c", "#843426", "#4c1a12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",         ["#ae8044", "#c69658", "#8c6230"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_apron",     ["#8e5a30", "#a66e40", "#6e4220"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precious & Precision Metals: 22K/24K Crown Gold, Burnished Gold, 925‰ Sterling, Pewter Lap, Brass, Wrought Iron
	[&"crown_gold",        ["#f8d24c", "#ffe87a", "#d4a224"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"burnished_gold",    ["#e0ac28", "#f2c848", "#b08014"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"sterling_silver",   ["#e6eaef", "#f8fbff", "#b8c2ce"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter_lap",        ["#8c949e", "#a6aeb8", "#6c747e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_tool",        ["#c8942e", "#e0b04a", "#9a6e1c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",      ["#262b34", "#38404c", "#181c22"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_alloy",      ["#c26638", "#dc7c4a", "#924824"], 0.0, false, VoxelPalette.Surface.METAL],
	# Precious Gemstones, Cloisonné Enamel & Cristallo Optics + Selective Radiant Jewel / Kiln Glow!
	[&"oriental_ruby",     ["#d41432", "#f22c4c", "#960a20"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"ceylon_sapphire",   ["#1848c8", "#366cf0", "#0e2c86"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"alpine_emerald",    ["#149448", "#28bc64", "#0c622e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bohemian_garnet",   ["#8c1228", "#b41e3a", "#5e0818"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"cristallo_loupe",   ["#b8e8ff", "#e2f6ff", "#82c8ec"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"ruby_gleam",        ["#ff3c58", "#ff8498"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"sapphire_gleam",    ["#4c8cff", "#92beff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"emerald_gleam",     ["#34e47e", "#88f8b6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"kiln_enamel_glow",  ["#ff8a20", "#ffbe44", "#ffe888"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"torch_flame_glow",  ["#ff9e2c", "#ffd668", "#fff4bc"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"goldsmiths_filigree_and_enamel_kiln"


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
static func goldsmith_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("goldsmith_" + String(valid_b))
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
			if dst_entries.size() >= 62:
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

	for item: Array in _GOLDSMITH_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups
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
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"goldsmiths_filigree_and_enamel_kiln"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", 0)))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(128, 80, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))

	var arms_v: Variant = spec.get("arms", ctx.get("arms", {}))
	var arms: Dictionary = (arms_v as Dictionary).duplicate(true) if (arms_v is Dictionary and not (arms_v as Dictionary).is_empty()) else GoldsmithLapidarySim.build_goldsmiths_hall_arms(p_seed, 6101, "imperial")
	var rot_check := HeraldryGenerator.validate_arms(arms)
	if not bool(rot_check["rule_of_tincture_ok"]):
		arms = GoldsmithLapidarySim.build_goldsmiths_hall_arms(p_seed, 6101, "imperial")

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
		"arms": arms,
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
	var prof := goldsmith_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _GoldsmithBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _GoldsmithBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _GoldsmithBuildState) -> void:
	match aid:
		&"goldsmiths_filigree_and_enamel_kiln":
			_build_goldsmiths_filigree_and_enamel_kiln(st)
		&"lapidary_gem_faceting_mill":
			_build_lapidary_gem_faceting_mill(st)
		&"goldsmiths_hall_touchstone_assay_court":
			_build_goldsmiths_hall_touchstone_assay_court(st)
		&"royal_jewel_house_regalia_vault":
			_build_royal_jewel_house_regalia_vault(st)


# ==============================================================================
# Shared Heraldry Banner (100% Rule-of-Tincture, Matte §3.4 Cloth) & Jewel Helpers
# ==============================================================================

static func _tincture_cloth_group(tinc: String) -> StringName:
	match tinc.strip_edges().to_lower():
		"or":      return &"her_or"
		"argent":  return &"her_argent"
		"gules":   return &"her_gules"
		"azure":   return &"her_azure"
		"vert":    return &"her_vert"
		"sable":   return &"her_sable"
		"purpure": return &"her_purpure"
		_:         return &"her_gules"


## Paints a 100% Rule-of-Tincture `HeraldryGenerator` wall banner using authentic CHARGE_BITMAPS
## and matte non-swaying `Surface.CLOTH` palette entries (anchored solidly into back wall `z_plane - 1`).
static func _paint_rot_banner(
	st: _GoldsmithBuildState,
	x0: int,
	y_bot: int,
	w: int,
	h: int,
	z_plane: int,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", "azure")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1 := _tincture_cloth_group(f1)
	var g2 := _tincture_cloth_group(f2)
	var gc := _tincture_cloth_group(ct)

	# Gilded crossbar & iron wall brackets anchored cleanly into wall at z_plane - 1
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 1), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane), &"crown_gold", 1)
	st.fill_box_g(Vector3i(x0 - 2, y_bot + h, z_plane - 2), Vector3i(x0 - 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(x0 + w, y_bot + h, z_plane - 2), Vector3i(x0 + w + 1, y_bot + h + 1, z_plane - 1), &"wrought_iron", 0)

	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["crown"])
	var cx := w / 2
	var cy := h / 2

	for ly in range(h):
		for lx in range(w):
			# Swallowtail notch at very bottom center (`ly < 4`)
			if ly < 4 and absi(lx - cx) <= (3 - ly):
				continue
			var grp := g1
			var shade := 0
			var is_border := (lx == 0 or lx == w - 1 or ly == h - 1 or (ly == 0 and absi(lx - cx) > 3))
			if is_border:
				grp = &"her_or"
				shade = 1
			else:
				if div == "per_pale":
					grp = g1 if lx < cx else g2
				elif div == "per_fess":
					grp = g1 if ly >= cy else g2
				elif div == "quarterly":
					grp = g1 if ((lx < cx) == (ly >= cy)) else g2
				elif div == "chevron":
					grp = g2 if (absi(lx - cx) + (ly - 3) < (w / 2)) else g1
				elif div == "cross":
					grp = g2 if (absi(lx - cx) <= 2 or absi(ly - cy) <= 2) else g1
				elif div == "saltire":
					grp = g2 if absi(absi(lx - cx) - absi(ly - cy)) <= 2 else g1
				else:
					grp = g1

				# Sample authentic 24x24 HeraldryGenerator charge bitmap centered in the banner!
				var bx := ((lx - 2) * 24) / maxi(1, w - 4)
				var by := ((h - 3 - ly) * 24) / maxi(1, h - 5)
				if bx >= 0 and bx < 24 and by >= 0 and by < 24:
					var row_s: String = String(bmp[by])
					if bx < row_s.length():
						var ch_px := row_s.substr(bx, 1)
						if ch_px != ".":
							grp = gc
							shade = 1 if ch_px == "+" else (2 if ch_px == "-" else 0)

			st.put_g(x0 + lx, y_bot + ly, z_plane, grp, shade)
			# Solid backing cloth voxel at z_plane - 1 guarantees 6-connectivity with wall & rod
			st.put_g(x0 + lx, y_bot + ly, z_plane - 1, grp, 2)


## Builds a faceted octahedral / rose-cut glowing gemstone crystal resting cleanly on `y_base`!
static func _build_faceted_gem(
	st: _GoldsmithBuildState,
	cx: int,
	y_base: int,
	cz: int,
	radius: int,
	height: int,
	body_grp: StringName,
	gleam_grp: StringName
) -> void:
	for dy in range(height):
		var r_here := radius
		if dy == 0:
			r_here = maxi(1, radius - 1)
		elif dy >= height - 2:
			r_here = maxi(0, radius - (dy - (height - 3)))
		for dx in range(-r_here, r_here + 1):
			for dz in range(-r_here, r_here + 1):
				if absi(dx) + absi(dz) <= r_here + (1 if dy > 0 and dy < height - 2 else 0):
					var is_facet_hi := (dy == height - 1) or (dy == height - 2 and dx >= 0 and dz >= 0 and (dx + dz) >= r_here - 1)
					st.put_g(cx + dx, y_base + dy, cz + dz, gleam_grp if is_facet_hi else body_grp, 1 if (dx + dz) > 0 else 0)


## Builds a wall-mounted glowing brass torch sconce anchored solidly to a wall (`wall_dir`: +1 left wall, -1 right wall, 0 back wall).
static func _build_wall_sconce(st: _GoldsmithBuildState, x: int, y: int, z: int, wall_dir: int, lit: bool) -> void:
	if wall_dir == 0:
		# Mounted on back wall (extending +Z)
		st.fill_box_g(Vector3i(x - 1, y - 2, z - 1), Vector3i(x + 1, y + 2, z), &"brass_tool", 1)
		st.fill_box_g(Vector3i(x, y, z), Vector3i(x, y, z + 3), &"crown_gold", 0)
		st.fill_box_g(Vector3i(x - 1, y + 1, z + 2), Vector3i(x + 1, y + 2, z + 4), &"crown_gold", 1)
		if lit:
			st.fill_box_g(Vector3i(x, y + 3, z + 3), Vector3i(x, y + 6, z + 3), &"torch_flame_glow", 1)
			st.put_g(x - 1, y + 4, z + 3, &"torch_flame_glow", 0)
			st.put_g(x + 1, y + 4, z + 3, &"torch_flame_glow", 0)
	else:
		# Mounted on side wall (`wall_dir = +1` extends +X from left wall; `-1` extends -X from right wall)
		var wx := x - wall_dir
		st.fill_box_g(Vector3i(wx, y - 2, z - 1), Vector3i(x, y + 2, z + 1), &"brass_tool", 1)
		st.fill_box_g(Vector3i(mini(x, x + wall_dir * 3), y, z), Vector3i(maxi(x, x + wall_dir * 3), y, z), &"crown_gold", 0)
		var tip_x := x + wall_dir * 3
		st.fill_box_g(Vector3i(tip_x - 1, y + 1, z - 1), Vector3i(tip_x + 1, y + 2, z + 1), &"crown_gold", 1)
		if lit:
			st.fill_box_g(Vector3i(tip_x, y + 3, z), Vector3i(tip_x, y + 6, z), &"torch_flame_glow", 1)
			st.put_g(tip_x, y + 4, z - 1, &"torch_flame_glow", 0)
			st.put_g(tip_x, y + 4, z + 1, &"torch_flame_glow", 0)


# ==============================================================================
# 1. `goldsmiths_filigree_and_enamel_kiln` (128 x 82 x 112)
# Vaulted goldsmith's workshop with glowing 810°C brick muffle enamel kiln & tall
# ventilated chimney hood, curved semicircular jeweler's bench with leather
# skin-apron catch-tray, golden cloisonné chalice & cobalt/ruby/emerald enamel
# frit jars, drawplate, chasing hammers & 100% RoT Guild Hall banner!
# ==============================================================================

static func _build_goldsmiths_filigree_and_enamel_kiln(st: _GoldsmithBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Raised Vaulted Workshop Stone Plinth & Warm Oak/Flagstone Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 2, 104), &"vault_limestone")
	for lz in range(10, 102):
		for lx in range(8, 120):
			if lx <= 50 and lz <= 72:
				var chk := ((lx / 4 + lz / 4) % 2 == 0)
				st.put_g(lx, 2, lz, &"ashlar" if chk else &"dstone", (lx + lz) % 3)
			else:
				st.put_g(lx, 2, lz, &"plank", (lx / 6 + lz) % 3)

	# 2. Vaulted Limestone Back Wall (z=8..14), Left Wall (x=6..12) & Gothic Arch Ribs!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 48, 14), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(12, 48, 96), &"vault_limestone")
	# Warm plastered inset panels inside arches
	st.fill_box_g(Vector3i(54, 14, 14), Vector3i(116, 44, 14), &"whitewash")
	# Stone wainscot & moulded gothic piers
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 12, 15), &"ashlar")
	for px: int in [6, 50, 84, 116]:
		st.fill_box_g(Vector3i(px, 3, 8), Vector3i(px + 5, 48, 16), &"vault_limestone", 1)
	# Front-right Gothic stone pier supporting the vaulted ceiling arch cleanly
	st.fill_box_g(Vector3i(115, 3, 52), Vector3i(121, 48, 58), &"vault_limestone", 1)
	st.fill_box_g(Vector3i(115, 44, 12), Vector3i(121, 48, 58), &"vault_limestone", 0)
	# Sweeping Gothic Ceiling Ribs spanning back-to-front over the rear half (z=14..56, y=46..56, 6-connected!)
	for rx: int in [12, 52, 86, 116]:
		st.fill_box_g(Vector3i(rx, 46, 14), Vector3i(rx + 2, 48, 56), &"vault_limestone", 1)
	# Steep Pitched Terracotta Roof sheltering the rear vault (z=8..60, y=49..69)
	for ry in range(0, 21):
		var z0 := 8 + ry
		var z1 := 59 - ry
		if z0 > z1:
			break
		var yr := 49 + ry
		st.fill_box_g(Vector3i(8, yr, z0), Vector3i(12, yr, z1), &"vault_limestone", 0)
		st.fill_box_g(Vector3i(116, yr, z0), Vector3i(120, yr, z1), &"vault_limestone", 0)
		for lx in range(6, 122):
			st.put_g(lx, yr, z0, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z0 + 1, &"oak", 1)
			st.put_g(lx, yr, z1, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z1 - 1, &"oak", 1)
	st.fill_box_g(Vector3i(6, 68, 32), Vector3i(121, 70, 35), &"terracotta", 0)

	# 3. HERO LEFT: GLOWING 810°C BRICK MUFFLE CLOISONNÉ ENAMEL KILN & TALL VENTILATED CHIMNEY HOOD!
	#    Firebrick Kiln Base & Arched Muffle Dome (x=16..46, z=18..46, y=3..34)
	st.fill_box_g(Vector3i(16, 3, 18), Vector3i(46, 14, 46), &"kiln_firebrick")
	st.fill_box_g(Vector3i(18, 15, 20), Vector3i(44, 30, 44), &"kiln_firebrick")
	st.fill_box_g(Vector3i(20, 31, 22), Vector3i(42, 35, 42), &"kiln_firebrick")
	#    Recessed Blazing 810°C Muffle Chamber opening toward +Z (x=23..39, y=16..27, z=36..44)
	st.fill_box_g(Vector3i(23, 16, 35), Vector3i(39, 27, 44), &"air_clear")
	st.fill_box_g(Vector3i(23, 16, 32), Vector3i(39, 26, 36), &"kiln_enamel_glow" if lit else &"ember")
	#    Refractory shelf slab inside muffle holding a GOLD WIRE CLOISONNÉ ENAMEL PLAQUE vitrifying at 810°C!
	st.fill_box_g(Vector3i(24, 15, 34), Vector3i(38, 16, 43), &"dstone", 1)
	st.fill_box_g(Vector3i(27, 17, 37), Vector3i(35, 18, 41), &"crown_gold", 1)
	st.fill_box_g(Vector3i(28, 18, 38), Vector3i(30, 18, 40), &"sapphire_gleam" if lit else &"ceylon_sapphire", 0)
	st.fill_box_g(Vector3i(31, 18, 38), Vector3i(32, 18, 40), &"ruby_gleam" if lit else &"oriental_ruby", 0)
	st.fill_box_g(Vector3i(33, 18, 38), Vector3i(34, 18, 40), &"emerald_gleam" if lit else &"alpine_emerald", 0)
	#    Ash & Charcoal Firebox Door below muffle (x=25..37, y=5..11, z=43..46)
	st.fill_box_g(Vector3i(25, 5, 43), Vector3i(37, 11, 46), &"air_clear")
	st.fill_box_g(Vector3i(26, 5, 41), Vector3i(36, 9, 44), &"kiln_enamel_glow" if lit else &"ember")
	#    Iron kiln bands & brass temperature-sight damper
	st.fill_box_g(Vector3i(17, 14, 19), Vector3i(45, 15, 45), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(19, 29, 21), Vector3i(43, 30, 43), &"wrought_iron", 0)
	#    Tall Ventilated Masonry Fire-Gilding Chimney Hood rising cleanly above the roof (`y=36..78`, strictly < 82!)
	#    Adjacent Fire-Gilding Amalgam Brazier Hearth (x=16..42, z=48..66, y=3..14) directly under cantilevered hood!
	st.fill_box_g(Vector3i(16, 3, 47), Vector3i(42, 13, 66), &"ashlar")
	st.fill_box_g(Vector3i(20, 14, 51), Vector3i(38, 14, 62), &"kiln_enamel_glow" if lit else &"ember", 0)
	st.fill_box_g(Vector3i(23, 15, 53), Vector3i(35, 16, 60), &"sterling_silver", 1)  # Gilded plate over amalgam hearth!
	st.fill_box_g(Vector3i(25, 16, 55), Vector3i(33, 16, 58), &"crown_gold", 1)
	#    Corner wrought-iron hood struts connecting hearth cleanly to overhanging tapered masonry chimney hood!
	st.fill_box_g(Vector3i(17, 14, 63), Vector3i(19, 32, 65), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(39, 14, 63), Vector3i(41, 32, 65), &"wrought_iron", 0)
	for hy in range(32, 46):
		var inset := (hy - 32) / 2
		var z_front := maxi(40, 65 - inset * 2)
		st.fill_box_g(Vector3i(17 + inset / 2, hy, 22), Vector3i(41 - inset / 2, hy, z_front), &"kiln_firebrick")
	#    Tall Square Brick Flue Stack rising straight through the terracotta roof to open top crown (`y=46..78`)!
	st.fill_box_g(Vector3i(24, 46, 23), Vector3i(35, 78, 34), &"kiln_firebrick")
	st.fill_box_g(Vector3i(26, 74, 25), Vector3i(33, 78, 32), &"air_clear")  # Open ventilated flue crown!
	st.fill_box_g(Vector3i(23, 76, 22), Vector3i(36, 78, 35), &"vault_limestone", 1)
	st.fill_box_g(Vector3i(26, 76, 25), Vector3i(33, 78, 32), &"air_clear")

	# 4. HERO CENTER-FRONT: CURVED SEMICIRCULAR MASTER JEWELER'S BENCH WITH LEATHER SKIN-APRON CATCH-TRAY!
	#    Heavy walnut pedestal legs grounded on workshop floor (x=54..110, z=48..88, y=3..16)
	for bx: int in [56, 74, 90, 105]:
		st.fill_timber_box(Vector3i(bx, 3, 50), Vector3i(bx + 3, 16, 54), true, &"walnut")
	st.fill_timber_box(Vector3i(56, 3, 80), Vector3i(60, 16, 85), true, &"walnut")
	st.fill_timber_box(Vector3i(104, 3, 80), Vector3i(108, 16, 85), true, &"walnut")
	#    Semicircular Honey-Oak Jeweler's Worktop (`y=16..18`) with concave ergonomic cutout facing +Z (`cx=82, cz=86`)!
	for lz in range(48, 87):
		for lx in range(54, 111):
			var dx := lx - 82
			var dz := lz - 86
			var dist2 := dx * dx + dz * dz
			if dist2 >= 210:  # Smooth curved semicircular cutout (radius ~14.5)!
				st.fill_box_g(Vector3i(lx, 16, lz), Vector3i(lx, 18, lz), &"honey_oak", (lx + lz) % 3)
	#    Back wooden rim rail around bench so tiny gems & gold filings never roll off!
	st.fill_timber_box(Vector3i(54, 19, 48), Vector3i(110, 20, 50), false, &"walnut")
	st.fill_timber_box(Vector3i(54, 19, 48), Vector3i(56, 20, 86), false, &"walnut")
	st.fill_timber_box(Vector3i(108, 19, 48), Vector3i(110, 20, 86), false, &"walnut")
	#    Projecting Hardwood Bench-Pin at center of semicircle (`x=80..84, z=70..76, y=17`)
	st.fill_box_g(Vector3i(80, 17, 70), Vector3i(84, 18, 76), &"oak", 0)
	#    Draped Tan Leather Skin-Apron Catch-Tray slung directly beneath the semicircular cutout (`y=11..15`)!
	for lz in range(72, 86):
		for lx in range(67, 98):
			var dx := lx - 82
			var dz := lz - 84
			var r2 := dx * dx + dz * dz
			if r2 <= 245 and r2 >= 18:
				var sag_y := 12 + mini(4, r2 / 60)
				st.put_g(lx, sag_y, lz, &"leather_apron", (lx + lz) % 3)
				st.put_g(lx, sag_y + 1, lz, &"leather_apron", 0)
				# Sparkling gold filings caught in the center of the leather skin!
				if r2 <= 55 and ((lx + lz) % 3 == 0):
					st.put_g(lx, sag_y + 2, lz, &"crown_gold", 1)
	#    Connect leather apron edges cleanly upward to bench rim (`y=15..16`) so 100% 6-connected!
	for lx in range(67, 98):
		for lz in range(72, 86):
			var dx := lx - 82
			var dz := lz - 84
			var r2 := dx * dx + dz * dz
			if r2 >= 195 and r2 <= 255:
				st.fill_box_g(Vector3i(lx, 15, lz), Vector3i(lx, 16, lz), &"leather_apron", 2)

	# 5. HERO PROPS ON THE JEWELER'S BENCH:
	#    (a) Oversized Gleaming GOLDEN CLOISONNÉ CHALICE inlaid with Cobalt, Ruby & Emerald Enamel! (`cx=82, cz=60, y=19..34`)
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			if dx * dx + dz * dz <= 18:
				st.put_g(82 + dx, 19, 60 + dz, &"crown_gold", 1)
	st.fill_box_g(Vector3i(80, 20, 58), Vector3i(84, 21, 62), &"burnished_gold", 0)
	st.fill_box_g(Vector3i(81, 22, 59), Vector3i(83, 25, 61), &"crown_gold", 1)  # Knopped stem
	st.fill_box_g(Vector3i(80, 23, 58), Vector3i(84, 24, 62), &"oriental_ruby", 1)  # Ruby stem knop!
	#    Wide Golden Chalice Cup (`y=26..33, r=5`) inlaid with cloisonné enamel panels!
	for dy in range(26, 34):
		var rad := 3 if dy == 26 else (4 if dy == 27 else 5)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad + 1 and (dy <= 27 or d2 >= (rad - 1) * (rad - 1)):
					var grp := &"crown_gold"
					if dy >= 29 and dy <= 31 and (absi(dx) == rad or absi(dz) == rad):
						var band := posmod(dx + dz + 12, 3)
						grp = &"sapphire_gleam" if band == 0 else (&"ruby_gleam" if band == 1 else &"emerald_gleam")
					st.put_g(82 + dx, dy, 60 + dz, grp, 1 if dy == 33 else 0)

	#    (b) Miniature Jewel Enamel Frit Glass Jars (Cobalt, Crimson Ruby, Alpine Emerald) on left wing (`x=58..72, z=54..66`)!
	var jar_specs := [
		[60, 56, &"ceylon_sapphire", &"sapphire_gleam"],
		[66, 56, &"oriental_ruby",   &"ruby_gleam"],
		[72, 56, &"alpine_emerald",  &"emerald_gleam"],
		[60, 64, &"bohemian_garnet", &"ruby_gleam"],
		[66, 64, &"crown_gold",      &"crown_gold"],
	]
	for js: Array in jar_specs:
		var jx := int(js[0])
		var jz := int(js[1])
		st.fill_box_g(Vector3i(jx - 1, 19, jz - 1), Vector3i(jx + 1, 22, jz + 1), js[2] as StringName, 1)
		st.put_g(jx, 22, jz, js[3] as StringName, 0)
		st.put_g(jx, 23, jz, &"brass_tool", 1)  # Brass jar stopper!

	#    (c) Brass Wire Drawplate, Coiled Gold Filigree, Chasing Hammers & Ring Mandrel (`x=92..106, z=54..76`)!
	st.fill_box_g(Vector3i(95, 19, 54), Vector3i(104, 20, 58), &"wrought_iron", 1)  # Steel Drawplate
	st.fill_box_g(Vector3i(96, 21, 55), Vector3i(103, 21, 57), &"crown_gold", 1)    # Drawn gold wire coils!
	st.fill_box_g(Vector3i(94, 19, 64), Vector3i(102, 19, 65), &"walnut", 0)        # Chasing hammer handle
	st.fill_box_g(Vector3i(101, 19, 62), Vector3i(103, 21, 67), &"sterling_silver", 1)  # Polished hammer head
	st.fill_box_g(Vector3i(96, 19, 72), Vector3i(104, 20, 73), &"pewter_lap", 1)    # Steel ring mandrel
	st.fill_box_g(Vector3i(99, 19, 71), Vector3i(101, 21, 74), &"crown_gold", 1)    # Gold signet ring on mandrel!

	#    Jeweler's Leather-Topped Stool in front of semicircular cutout (`cx=82, cz=94, y=3..12`)
	st.fill_timber_box(Vector3i(78, 3, 90), Vector3i(79, 11, 91), true, &"walnut")
	st.fill_timber_box(Vector3i(85, 3, 90), Vector3i(86, 11, 91), true, &"walnut")
	st.fill_timber_box(Vector3i(78, 3, 97), Vector3i(79, 11, 98), true, &"walnut")
	st.fill_timber_box(Vector3i(85, 3, 97), Vector3i(86, 11, 98), true, &"walnut")
	st.fill_box_g(Vector3i(77, 12, 89), Vector3i(87, 13, 99), &"velvet_crimson", 1)

	# 6. 100% Rule-of-Tincture Goldsmiths' Hall Banner on Back-Right Wall + Warm Wall Sconces!
	_paint_rot_banner(st, 68, 20, 22, 24, 15, arms)
	_build_wall_sconce(st, 58, 28, 15, 0, lit)
	_build_wall_sconce(st, 102, 28, 15, 0, lit)

	st.door_world_pos = st.wp(64, 3, 104)
	st.walk_start_world = st.wp(24, 3, 100)
	st.walk_target_world = st.wp(104, 3, 100)
	st.anchors["enamel_kiln"] = st.wp(31, 18, 39)
	st.anchors["jeweler_bench"] = st.wp(82, 24, 60)
	st.anchors["gilding_hood"] = st.wp(29, 16, 56)
	st.interactables.append({"kind": "cloisonne_kiln", "world_pos": st.wp(31, 18, 39), "stand_pos": st.wp(31, 3, 74)})
	st.interactables.append({"kind": "jeweler_bench", "world_pos": st.wp(82, 24, 60), "stand_pos": st.wp(82, 3, 96)})
	if lit:
		st.add_light(Vector3(st.wp(31, 22, 42)), &"KILN_GLOW", 2.4, 16.0)
		st.add_light(Vector3(st.wp(82, 30, 64)), &"BENCH_GOLD", 1.8, 16.0)


# ==============================================================================
# 2. `lapidary_gem_faceting_mill` (128 x 76 x 112)
# Bright sunlit stone lapidary bench featuring a hand-cranked horizontal pewter
# faceting lap-wheel, brass dop-sticks holding glowing faceted ruby/sapphire/
# emerald crystals, brass OpticsLensSim jeweler's loupe stand, diamond-dust
# emery horn, and matte velvet gem-grading tray (§3.4)!
# ==============================================================================

static func _build_lapidary_gem_faceting_mill(st: _GoldsmithBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Sunlit Pale Limestone & Warm Marble Checkered Lapidary Hall Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 2, 104), &"vault_limestone")
	for lz in range(10, 102):
		for lx in range(8, 120):
			var chk := ((lx / 6 + lz / 6) % 2 == 0)
			st.put_g(lx, 2, lz, &"vault_limestone" if chk else &"ashlar", (lx + lz) % 3)

	# 2. Sunlit Limestone Walls with Twin Arched Clerestory Windows & Terracotta Eave Canopy!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 46, 14), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(12, 42, 92), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 11, 15), &"ashlar")
	for px: int in [6, 42, 82, 116]:
		st.fill_box_g(Vector3i(px, 3, 8), Vector3i(px + 4, 46, 16), &"vault_limestone", 1)

	# Two Bright Sunlit Arched Clerestory Windows flooding the lapidary bench with crisp daylight!
	for wx0: int in [16, 88]:
		st.fill_box_g(Vector3i(wx0, 20, 8), Vector3i(wx0 + 22, 40, 14), &"air_clear")
		st.fill_box_g(Vector3i(wx0 - 1, 19, 8), Vector3i(wx0 + 23, 20, 15), &"vault_limestone", 1)
		for wy in range(21, 41):
			for wx in range(wx0, wx0 + 23):
				var mull := (wx == wx0 or wx == wx0 + 11 or wx == wx0 + 22 or wy == 30 or wy == 40)
				st.put_g(wx, wy, 11, &"wrought_iron" if mull else &"cristallo_loupe", 1 if lit else 0)

	# Terracotta Eave Canopy over back bay (`z=8..44, y=46..64`)
	for ry in range(0, 16):
		var z0 := 8 + ry
		var z1 := 43 - ry
		if z0 > z1:
			break
		var yr := 46 + ry
		st.fill_box_g(Vector3i(8, yr, z0), Vector3i(12, yr, z1), &"vault_limestone", 0)
		st.fill_box_g(Vector3i(116, yr, z0), Vector3i(120, yr, z1), &"vault_limestone", 0)
		for lx in range(6, 122):
			st.put_g(lx, yr, z0, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z0 + 1, &"oak", 1)
			st.put_g(lx, yr, z1, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z1 - 1, &"oak", 1)
	st.fill_box_g(Vector3i(6, 61, 23), Vector3i(121, 63, 27), &"terracotta", 0)

	# Center Back Wall: 100% RoT Lapidary & Goldsmiths' Banner + Rough Crystal Specimen Shelf!
	_paint_rot_banner(st, 52, 20, 22, 22, 15, arms)
	st.fill_timber_box(Vector3i(16, 13, 15), Vector3i(40, 14, 21), false, &"walnut")
	st.fill_timber_box(Vector3i(88, 13, 15), Vector3i(112, 14, 21), false, &"walnut")
	# Grounded brackets beneath specimen shelves
	st.fill_timber_box(Vector3i(18, 3, 15), Vector3i(20, 13, 20), true, &"walnut")
	st.fill_timber_box(Vector3i(36, 3, 15), Vector3i(38, 13, 20), true, &"walnut")
	st.fill_timber_box(Vector3i(90, 3, 15), Vector3i(92, 13, 20), true, &"walnut")
	st.fill_timber_box(Vector3i(108, 3, 15), Vector3i(110, 13, 20), true, &"walnut")
	# Raw rough gem geodes resting on specimen shelves
	_build_faceted_gem(st, 23, 15, 18, 2, 4, &"oriental_ruby", &"ruby_gleam")
	_build_faceted_gem(st, 33, 15, 18, 2, 4, &"ceylon_sapphire", &"sapphire_gleam")
	_build_faceted_gem(st, 95, 15, 18, 2, 4, &"alpine_emerald", &"emerald_gleam")
	_build_faceted_gem(st, 105, 15, 18, 2, 4, &"bohemian_garnet", &"ruby_gleam")

	# 3. HERO LEFT-CENTER: HAND-CRANKED HORIZONTAL PEWTER FACETING LAP-WHEEL BENCH (`x=22..76, z=40..84`)!
	for lx: int in [24, 70]:
		for lz: int in [42, 78]:
			st.fill_timber_box(Vector3i(lx, 3, lz), Vector3i(lx + 3, 16, lz + 3), true, &"walnut")
	# Lower drive beam shelf (`y=7..8`)
	st.fill_timber_box(Vector3i(24, 7, 42), Vector3i(73, 8, 81), false, &"oak")
	# Heavy Honey-Oak Lapidary Bench Tabletop (`y=16..18`)
	st.fill_timber_box(Vector3i(22, 16, 40), Vector3i(76, 18, 84), false, &"honey_oak")
	# Central Vertical Brass Spindle connecting lower gear shelf (`y=8`) through tabletop up to horizontal lap-wheel!
	var wcx := 48
	var wcz := 62
	st.fill_box_g(Vector3i(wcx - 1, 9, wcz - 1), Vector3i(wcx + 1, 21, wcz + 1), &"brass_tool", 1)
	# Lower Brass Bevel Gear & Horizontal Crank Shaft extending out the left side (`x=16..48, y=10, z=62`)!
	st.fill_box_g(Vector3i(wcx - 4, 9, wcz - 4), Vector3i(wcx + 4, 11, wcz + 4), &"brass_tool", 0)
	st.fill_box_g(Vector3i(17, 10, wcz - 1), Vector3i(wcx, 11, wcz + 1), &"wrought_iron", 1)
	# Tall Wooden & Brass Hand-Crank Flywheel on left side of lapidary bench (`x=18..20, cy=14, cz=62, r=9`)!
	for dy in range(-9, 10):
		for dz in range(-9, 10):
			var d2 := dy * dy + dz * dz
			if d2 <= 85 and d2 >= 52:
				st.put_g(19, 14 + dy, wcz + dz, &"mahogany", 1)
				st.put_g(20, 14 + dy, wcz + dz, &"brass_tool", 0)
	# Flywheel spokes connecting rim cleanly to hub (`x=19..20, y=14, z=62`) + crank handle!
	st.fill_box_g(Vector3i(19, 5, wcz), Vector3i(20, 23, wcz), &"honey_oak", 0)
	st.fill_box_g(Vector3i(19, 14, wcz - 9), Vector3i(20, 14, wcz + 9), &"honey_oak", 0)
	st.fill_box_g(Vector3i(15, 20, wcz + 4), Vector3i(19, 21, wcz + 5), &"honey_oak", 1)  # Crank grip!

	# HERO HORIZONTAL PEWTER FACETING LAP-WHEEL (`cx=48, cz=62, y=19..20, r=14`)!
	for dx in range(-14, 15):
		for dz in range(-14, 15):
			var d2 := dx * dx + dz * dz
			if d2 <= 200:
				var is_rim := d2 >= 165
				var is_ring := (d2 >= 75 and d2 <= 95) or (d2 <= 10)
				st.put_g(wcx + dx, 19, wcz + dz, &"brass_tool" if is_rim else &"pewter_lap", 1 if is_ring else 0)
				if d2 <= 180:
					st.put_g(wcx + dx, 20, wcz + dz, &"sterling_silver" if is_ring else &"pewter_lap", 1 if (dx + dz) % 2 == 0 else 0)
	# Brass Splash-Guard Rim around back half of wheel (`z <= wcz - 10`)
	for dx in range(-15, 16):
		for dz in range(-15, 2):
			var d2 := dx * dx + dz * dz
			if d2 >= 200 and d2 <= 238:
				st.fill_box_g(Vector3i(wcx + dx, 19, wcz + dz), Vector3i(wcx + dx, 22, wcz + dz), &"brass_tool", 1)

	# Vertical Brass Faceting Index-Quadrant Mast & Angled Brass Dop-Stick pressing a glowing Oriental Ruby onto the wheel!
	st.fill_box_g(Vector3i(66, 19, 56), Vector3i(69, 34, 59), &"brass_tool", 1)
	st.fill_box_g(Vector3i(64, 29, 55), Vector3i(70, 32, 60), &"crown_gold", 1)  # Indexed facet protractor head!
	st.line6_g(Vector3i(65, 30, 58), Vector3i(54, 22, 62), &"brass_tool", 1)   # Angled brass dop-stick!
	_build_faceted_gem(st, 53, 21, 62, 3, 5, &"oriental_ruby", &"ruby_gleam")  # Sparkling Ruby being faceted!

	# Diamond-Dust Emery Horn (`horn_ivory` + `brass_tool`) & Bronze Mortar on front-left of lapidary bench!
	st.fill_box_g(Vector3i(25, 19, 73), Vector3i(29, 21, 79), &"horn_ivory", 0)
	st.fill_box_g(Vector3i(29, 19, 75), Vector3i(32, 20, 77), &"horn_ivory", 1)
	st.fill_box_g(Vector3i(24, 19, 74), Vector3i(25, 21, 78), &"brass_tool", 1)
	st.fill_box_g(Vector3i(26, 19, 44), Vector3i(32, 23, 50), &"copper_alloy", 0)  # Bronze diamond-crushing mortar
	st.fill_box_g(Vector3i(28, 22, 46), Vector3i(30, 27, 48), &"brass_tool", 1)    # Pestle

	# 4. HERO RIGHT: BRASS `OpticsLensSim` CRISTALLO JEWELER'S LOUPE STAND & MATTE VELVET GEM-GRADING TRAY (§3.4)!
	for lx: int in [84, 113]:
		for lz: int in [46, 86]:
			st.fill_timber_box(Vector3i(lx, 3, lz), Vector3i(lx + 3, 16, lz + 3), true, &"walnut")
	st.fill_timber_box(Vector3i(82, 16, 44), Vector3i(118, 18, 90), false, &"walnut")
	# Matte Royal-Blue Velvet Gem-Grading Tray (`velvet_royal_blue` §3.4) framed in Burnished Gold!
	st.fill_box_g(Vector3i(84, 19, 46), Vector3i(116, 20, 88), &"burnished_gold", 1)
	st.fill_box_g(Vector3i(86, 19, 48), Vector3i(114, 20, 86), &"velvet_royal_blue", 0)
	# Velvet Divider Compartments (`velvet_crimson` border strips §3.4)
	st.fill_box_g(Vector3i(100, 20, 48), Vector3i(100, 20, 86), &"burnished_gold", 0)
	st.fill_box_g(Vector3i(86, 20, 67), Vector3i(114, 20, 67), &"burnished_gold", 0)

	# Four Radiant Oversized Faceted Gemstones displayed on the Matte Velvet Grading Tray!
	_build_faceted_gem(st, 93, 21, 57, 4, 7, &"oriental_ruby",   &"ruby_gleam")      # Oriental Ruby
	_build_faceted_gem(st, 107, 21, 57, 4, 7, &"ceylon_sapphire", &"sapphire_gleam") # Ceylon Sapphire
	_build_faceted_gem(st, 93, 21, 77, 4, 7, &"alpine_emerald",  &"emerald_gleam")   # Alpine Emerald
	_build_faceted_gem(st, 107, 21, 77, 4, 6, &"bohemian_garnet", &"ruby_gleam")     # Bohemian Garnet

	# Iconic Brass `OpticsLensSim` Cristallo Jeweler's Loupe Stand arching over the Ruby & Sapphire!
	st.fill_box_g(Vector3i(111, 21, 49), Vector3i(114, 22, 52), &"brass_tool", 1)
	st.fill_box_g(Vector3i(112, 23, 50), Vector3i(113, 36, 51), &"crown_gold", 1)
	st.line6_g(Vector3i(112, 35, 51), Vector3i(99, 34, 57), &"crown_gold", 1)
	# Circular Brass Loupe Bezel + Crystal-Clear Cristallo Magnifying Lens (`cx=94, cy=33, cz=57, r=5`)!
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 <= 26:
				var is_bezel := d2 >= 16
				st.put_g(94 + dx, 33, 57 + dz, &"crown_gold" if is_bezel else &"cristallo_loupe", 1)
				if is_bezel:
					st.put_g(94 + dx, 34, 57 + dz, &"brass_tool", 1)

	# Small brass caliper & dop-stick rack in foreground of tray (`x=86..96, z=84..86`)
	st.fill_box_g(Vector3i(87, 21, 84), Vector3i(97, 21, 85), &"brass_tool", 1)

	st.door_world_pos = st.wp(64, 3, 104)
	st.walk_start_world = st.wp(20, 3, 100)
	st.walk_target_world = st.wp(108, 3, 100)
	st.anchors["lap_wheel"] = st.wp(wcx, 20, wcz)
	st.anchors["loupe_tray"] = st.wp(100, 22, 67)
	st.interactables.append({"kind": "lapidary_wheel", "world_pos": st.wp(wcx, 20, wcz), "stand_pos": st.wp(wcx, 3, 92)})
	st.interactables.append({"kind": "loupe_grading_tray", "world_pos": st.wp(100, 22, 67), "stand_pos": st.wp(100, 3, 96)})
	if lit:
		st.add_light(Vector3(st.wp(wcx, 34, wcz)), &"LAPIDARY_SUN", 1.7, 16.0)
		st.add_light(Vector3(st.wp(100, 36, 68)), &"JEWEL_SPARKLE", 1.9, 15.0)


# ==============================================================================
# 3. `goldsmiths_hall_touchstone_assay_court` (128 x 78 x 112)
# Guild Hall assay chamber with polished black Lydian Touchstone slab, tiered
# gold test-needles rack, glass-enclosed precision brass assay balance scale,
# steel hallmark punch-die block & Guild Condemnation Anvil, iron bullion coffer,
# and Goldsmiths' Guild Banner (`HeraldryGenerator`, §3.4 matte)!
# ==============================================================================

static func _build_goldsmiths_hall_touchstone_assay_court(st: _GoldsmithBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Checkered Cream Limestone & Dark Slate Marble Guild Hall Court Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(121, 2, 104), &"vault_limestone")
	for lz in range(10, 102):
		for lx in range(8, 120):
			var chk := ((lx / 6 + lz / 6) % 2 == 0)
			st.put_g(lx, 2, lz, &"vault_limestone" if chk else &"vault_marble", 0)

	# 2. Dignified Gothic Guild Hall Walls, Cornices & 100% RoT Goldsmiths' Hall Banner!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 52, 14), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(12, 46, 92), &"vault_limestone")
	st.fill_box_g(Vector3i(115, 3, 8), Vector3i(121, 46, 92), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(121, 14, 15), &"walnut")  # Carved walnut Guild Hall paneling!
	st.fill_box_g(Vector3i(6, 50, 8), Vector3i(121, 54, 17), &"vault_limestone", 1)
	for px: int in [12, 42, 82, 112]:
		st.fill_box_g(Vector3i(px, 3, 10), Vector3i(px + 4, 52, 16), &"vault_limestone", 1)
	# Terracotta Guild Roof Cornice over Rear Bay (`z=8..36, y=54..68`)
	for ry in range(0, 12):
		var z0 := 8 + ry
		var z1 := 35 - ry
		if z0 > z1:
			break
		var yr := 54 + ry
		for lx in range(6, 122):
			st.put_g(lx, yr, z0, &"terracotta", (lx + ry) % 3)
			st.put_g(lx, yr, z1, &"terracotta", (lx + ry) % 3)
			if lx <= 12 or lx >= 115:
				st.fill_box_g(Vector3i(lx, yr, z0 + 1), Vector3i(lx, yr, z1 - 1), &"vault_limestone", 0)
	st.fill_box_g(Vector3i(6, 65, 20), Vector3i(121, 67, 23), &"terracotta", 0)

	# Central Goldsmiths' Hall 100% RoT Banner (`x=50..76, y=20..46, z=15`) + Twin Wall Sconces!
	_paint_rot_banner(st, 50, 20, 26, 26, 15, arms)
	_build_wall_sconce(st, 30, 30, 15, 0, lit)
	_build_wall_sconce(st, 96, 30, 15, 0, lit)

	# 3. HERO CENTER: CARVED OAK TOUCHSTONE ASSAY TABLE WITH LYDIAN TOUCHSTONE, NEEDLES & GLASS BALANCE!
	for lx: int in [26, 94]:
		for lz: int in [34, 62]:
			st.fill_timber_box(Vector3i(lx, 3, lz), Vector3i(lx + 4, 16, lz + 4), true, &"walnut")
	st.fill_timber_box(Vector3i(24, 16, 32), Vector3i(100, 18, 68), false, &"walnut")
	# Matte Crimson Velvet Assay Runner draped across table center (§3.4!)
	st.fill_box_g(Vector3i(28, 19, 36), Vector3i(96, 19, 64), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(28, 19, 36), Vector3i(96, 19, 37), &"her_or", 1)
	st.fill_box_g(Vector3i(28, 19, 63), Vector3i(96, 19, 64), &"her_or", 1)

	# (a) Polished Jet-Black LYDIAN TOUCHSTONE SLAB (`x=31..55, z=43..60, y=20..22`) with Metallic Test Streaks!
	st.fill_box_g(Vector3i(31, 20, 43), Vector3i(55, 22, 60), &"lydian_touchstone", 0)
	st.fill_box_g(Vector3i(32, 22, 44), Vector3i(54, 22, 59), &"lydian_touchstone", 2)  # Mirror-black top!
	# Three authentic Touchstone test streaks visible across the black stone:
	st.fill_box_g(Vector3i(35, 22, 47), Vector3i(50, 22, 48), &"crown_gold", 1)       # 22K Crown Gold streak!
	st.fill_box_g(Vector3i(35, 22, 51), Vector3i(50, 22, 52), &"sterling_silver", 1)  # 925‰ Sterling streak!
	st.fill_box_g(Vector3i(35, 22, 55), Vector3i(47, 22, 56), &"copper_alloy", 0)     # Counterfeit 12K copper streak!
	# Tiered Gold & Silver Test-Needles Star-Rack behind the Touchstone (`x=33..53, z=37..41, y=20..28`)!
	st.fill_box_g(Vector3i(33, 20, 38), Vector3i(53, 21, 41), &"mahogany", 0)
	for ni in range(7):
		var nx := 35 + ni * 3
		var ngrp: StringName = &"crown_gold" if ni < 3 else (&"sterling_silver" if ni < 5 else &"copper_alloy")
		st.fill_box_g(Vector3i(nx, 22, 39), Vector3i(nx, 27 + (ni % 2), 39), ngrp, 1)
	# Nitric Aqua-Fortis Acid Dropper Flasks beside touchstone (`x=57..62, z=48..58`)
	for az: int in [48, 54]:
		st.fill_box_g(Vector3i(57, 20, az), Vector3i(59, 23, az + 2), &"cristallo_loupe", 0)
		st.put_g(58, 22, az + 1, &"emerald_gleam" if az == 48 else &"kiln_enamel_glow", 0)
		st.put_g(58, 24, az + 1, &"brass_tool", 1)

	# (b) GLASS-ENCLOSED PRECISION BRASS ASSAY BALANCE SCALE (`x=65..93, z=39..61, y=20..44`)!
	#     Mahogany Cabinet Frame with 4 corner posts + top crown + glass front/side glazing
	st.fill_box_g(Vector3i(65, 20, 39), Vector3i(93, 21, 61), &"mahogany", 0)
	for gx: int in [65, 92]:
		for gz: int in [39, 60]:
			st.fill_box_g(Vector3i(gx, 22, gz), Vector3i(gx + 1, 42, gz + 1), &"mahogany", 1)
	st.fill_box_g(Vector3i(65, 42, 39), Vector3i(93, 43, 61), &"mahogany", 1)
	#     Rear crystal glass backpane (`z=40`) so balance gleams clearly from the front!
	st.fill_box_g(Vector3i(67, 22, 40), Vector3i(91, 41, 40), &"cristallo_loupe", 0)
	#     Central Brass Balance Pillar (`x=79, z=50, y=22..38`) + Balance Beam (`x=69..89, y=38`) + Hanging Golden Pans!
	st.fill_box_g(Vector3i(78, 22, 49), Vector3i(80, 38, 51), &"crown_gold", 1)
	st.fill_box_g(Vector3i(69, 37, 50), Vector3i(89, 38, 50), &"crown_gold", 1)
	for pan_x: int in [71, 87]:
		st.fill_box_g(Vector3i(pan_x, 27, 50), Vector3i(pan_x, 37, 50), &"brass_tool", 1)  # 6-connected chain rod!
		st.fill_box_g(Vector3i(pan_x - 3, 26, 47), Vector3i(pan_x + 3, 27, 53), &"crown_gold", 1)  # Weighing pan
	st.fill_box_g(Vector3i(70, 28, 49), Vector3i(72, 29, 51), &"crown_gold", 1)       # Gold specimen ingot
	st.fill_box_g(Vector3i(86, 28, 49), Vector3i(88, 29, 51), &"brass_tool", 0)       # Statutory troy weight!

	# 4. HERO FRONT-RIGHT: STEEL HALLMARK PUNCH-DIE BLOCK & GUILD CONDEMNATION ANVIL (`x=82..114, z=74..98`)!
	#    Massive Iron-Banded Oak Anvil Stump (`x=92..106, z=78..92, y=3..15`)
	st.fill_timber_box(Vector3i(92, 3, 78), Vector3i(106, 15, 92), true, &"doak")
	st.fill_box_g(Vector3i(91, 7, 77), Vector3i(107, 8, 93), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(91, 13, 77), Vector3i(107, 14, 93), &"wrought_iron", 0)
	#    Forged Steel Guild Condemnation Anvil (`y=16..26`) with Tapered Horn & Smashed Counterfeit Ring!
	st.fill_box_g(Vector3i(94, 16, 81), Vector3i(104, 18, 89), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(96, 19, 82), Vector3i(102, 21, 88), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(92, 22, 81), Vector3i(107, 25, 89), &"wrought_iron", 1)  # Anvil face
	st.fill_box_g(Vector3i(87, 23, 83), Vector3i(92, 25, 87), &"pewter_lap", 1)    # Tapered horn!
	#    Smashed counterfeit 12K alloy fragment + heavy iron sledgehammer resting on anvil face!
	st.fill_box_g(Vector3i(96, 26, 84), Vector3i(99, 26, 86), &"copper_alloy", 1)
	st.fill_box_g(Vector3i(101, 26, 83), Vector3i(105, 29, 87), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(103, 27, 87), Vector3i(104, 28, 95), &"oak", 0)
	#    Steel Hallmark Punch-Die Rack beside Anvil (`x=76..86, z=80..90, y=3..18`)
	st.fill_timber_box(Vector3i(76, 3, 80), Vector3i(86, 16, 90), true, &"oak")
	st.fill_box_g(Vector3i(77, 17, 81), Vector3i(85, 18, 89), &"wrought_iron", 1)
	for pi in range(4):
		st.fill_box_g(Vector3i(78 + pi * 2, 19, 84), Vector3i(78 + pi * 2, 23, 85), &"sterling_silver", 1)

	# 5. HERO FRONT-LEFT: IRON-BOUND CROWN BULLION COFFER (`x=18..46, z=76..96, y=3..22`)!
	st.fill_timber_box(Vector3i(18, 3, 76), Vector3i(46, 15, 96), false, &"walnut")
	st.fill_box_g(Vector3i(18, 3, 76), Vector3i(46, 15, 77), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(18, 3, 95), Vector3i(46, 15, 96), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(24, 3, 76), Vector3i(26, 15, 96), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(38, 3, 76), Vector3i(40, 15, 96), &"wrought_iron", 1)
	# Open propped lid at rear of coffer (`z=76..79, y=16..27`)
	st.fill_timber_box(Vector3i(18, 16, 76), Vector3i(46, 26, 78), false, &"walnut")
	st.fill_box_g(Vector3i(24, 16, 76), Vector3i(26, 26, 79), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(38, 16, 76), Vector3i(40, 26, 79), &"wrought_iron", 1)
	# Stacked gleaming Crown Gold & 925‰ Sterling Silver Ingots inside the open coffer!
	for ix in range(21, 43, 5):
		st.fill_box_g(Vector3i(ix, 16, 80), Vector3i(ix + 3, 18, 86), &"crown_gold", 1)
		st.fill_box_g(Vector3i(ix, 16, 88), Vector3i(ix + 3, 18, 93), &"sterling_silver", 1)
	st.fill_box_g(Vector3i(26, 19, 82), Vector3i(38, 20, 89), &"crown_gold", 1)

	st.door_world_pos = st.wp(64, 3, 104)
	st.walk_start_world = st.wp(20, 3, 102)
	st.walk_target_world = st.wp(108, 3, 102)
	st.anchors["touchstone_slab"] = st.wp(43, 22, 52)
	st.anchors["assay_balance"] = st.wp(79, 30, 50)
	st.anchors["condemnation_anvil"] = st.wp(99, 25, 85)
	st.interactables.append({"kind": "touchstone_assay", "world_pos": st.wp(43, 22, 52), "stand_pos": st.wp(43, 3, 72)})
	st.interactables.append({"kind": "condemnation_anvil", "world_pos": st.wp(99, 25, 85), "stand_pos": st.wp(99, 3, 100)})
	if lit:
		st.add_light(Vector3(st.wp(64, 36, 52)), &"COURT_LIGHT", 1.8, 18.0)
		st.add_light(Vector3(st.wp(99, 32, 85)), &"ANVIL_FILL", 1.2, 14.0)


# ==============================================================================
# 4. `royal_jewel_house_regalia_vault` (132 x 86 x 116)
# Iron-grilled vaulted Royal Treasury display chamber housing a crimson-velvet
# draped dais (§3.4 matte) crowned with a blazing Ruby-and-Gold Royal Crown,
# Gilded Cloisonné Cathedral Reliquary, engraved heraldic Signet Rings,
# Hallmarked Sterling Chalice & twin brass torch sconces!
# ==============================================================================

static func _build_royal_jewel_house_regalia_vault(st: _GoldsmithBuildState) -> void:
	st.fill_ground_pad(&"dstone")
	var lit := bool(st.plan.get("lanterns_lit", true))
	var arms: Dictionary = st.plan.get("arms", {})

	# 1. Dark Polished Treasury Marble & Gold-Inlaid Floor (y=0..2)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(125, 2, 108), &"vault_marble")
	for lz in range(10, 106):
		for lx in range(8, 124):
			var chk := ((lx / 8 + lz / 8) % 2 == 0)
			var is_gold_inlay := (lx == 66 or lz == 58) and (lx >= 16 and lx <= 116 and lz >= 16 and lz <= 96)
			st.put_g(lx, 2, lz, &"burnished_gold" if is_gold_inlay else (&"vault_marble" if chk else &"dstone"), 0)

	# 2. Monumental Vaulted Royal Treasury Walls & Gothic Ribbed Ceiling (`z=8..15, x=6..13, x=118..125`)!
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(125, 58, 15), &"vault_limestone")
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(13, 56, 102), &"vault_limestone")
	st.fill_box_g(Vector3i(118, 3, 8), Vector3i(125, 56, 102), &"vault_limestone")
	# Stone plinths & fluted gothic pilasters
	st.fill_box_g(Vector3i(6, 3, 8), Vector3i(125, 12, 16), &"vault_marble")
	for px: int in [12, 42, 86, 116]:
		st.fill_box_g(Vector3i(px, 3, 11), Vector3i(px + 4, 58, 17), &"vault_limestone", 1)
	for pz: int in [34, 66, 98]:
		st.fill_box_g(Vector3i(10, 3, pz), Vector3i(15, 56, pz + 4), &"vault_limestone", 1)
		st.fill_box_g(Vector3i(116, 3, pz), Vector3i(121, 56, pz + 4), &"vault_limestone", 1)

	# Arched Vaulted Stone Ceiling sheltering the rear treasury (`z=8..54, y=56..78`) with gilded bosses!
	for ry in range(0, 20):
		var z0 := 8 + ry
		var z1 := 53 - ry
		if z0 > z1:
			break
		var yr := 56 + ry
		for lx in range(6, 126):
			st.put_g(lx, yr, z0, &"vault_limestone", (lx + ry) % 3)
			st.put_g(lx, yr, z1, &"vault_limestone", (lx + ry) % 3)
			if lx <= 13 or lx >= 118:
				st.fill_box_g(Vector3i(lx, yr, z0 + 1), Vector3i(lx, yr, z1 - 1), &"vault_limestone", 0)
	st.fill_box_g(Vector3i(6, 75, 27), Vector3i(125, 78, 34), &"vault_limestone", 1)
	# Gilded crown cresting along treasury cornice!
	for gx in range(14, 118, 6):
		st.fill_box_g(Vector3i(gx, 56, 52), Vector3i(gx + 2, 58, 53), &"crown_gold", 1)

	# 3. WROUGHT-IRON ROYAL TREASURY PORTCULLIS GRILLE framing the Front Left & Right Flanks (`z=99..101`)!
	#    Wide central arched viewing portal (`x=36..95`) left open so the Crown & Reliquary dazzle unobstructed!
	for side_range: Array in [[15, 36], [96, 117]]:
		var sx0 := int(side_range[0])
		var sx1 := int(side_range[1])
		# Heavy iron horizontal rails anchored into side stone piers
		for hy: int in [4, 20, 36, 52]:
			st.fill_box_g(Vector3i(sx0 - 1, hy, 99), Vector3i(sx1 + 1, hy + 1, 101), &"wrought_iron", 0)
		# Vertical iron treasury bars with gilded fleur-de-lis spear finials!
		for bx in range(sx0 + 1, sx1, 4):
			st.fill_box_g(Vector3i(bx, 3, 99), Vector3i(bx + 1, 53, 101), &"wrought_iron", 1)
			st.fill_box_g(Vector3i(bx, 54, 100), Vector3i(bx + 1, 56, 100), &"crown_gold", 1)
		# Framing inner stone/iron gatepost
		var post_x := sx1 if sx0 < 50 else sx0 - 1
		st.fill_box_g(Vector3i(post_x, 3, 98), Vector3i(post_x + 2, 54, 102), &"wrought_iron", 0)

	# 4. TWIN BLAZING BRASS WALL TORCH SCONCES (Side Vault Walls + Rear Vault Wall!)
	_build_wall_sconce(st, 14, 30, 56, 1, lit)
	_build_wall_sconce(st, 117, 30, 56, -1, lit)
	_build_wall_sconce(st, 34, 34, 16, 0, lit)
	_build_wall_sconce(st, 96, 34, 16, 0, lit)
	# Rear Vault 100% Rule-of-Tincture Royal Treasury & Goldsmiths' Banner (`x=53..79, y=28..54, z=16`)!
	_paint_rot_banner(st, 53, 28, 26, 26, 16, arms)

	# 5. HERO CENTER: THREE-TIER STEPPED CRIMSON-VELVET DRAPED ROYAL DAIS (§3.4 Matte!)
	#    Tier 1 Base (`x=24..108, z=26..86, y=3..6`)
	st.fill_box_g(Vector3i(24, 3, 26), Vector3i(108, 6, 86), &"vault_limestone", 1)
	st.fill_box_g(Vector3i(26, 6, 28), Vector3i(106, 6, 84), &"velvet_crimson", 0)
	#    Tier 2 Middle Dais (`x=34..98, z=30..80, y=7..11`) draped in matte crimson velvet & gold fringe!
	st.fill_box_g(Vector3i(34, 7, 30), Vector3i(98, 11, 80), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(34, 7, 80), Vector3i(98, 7, 80), &"her_or", 1)
	st.fill_box_g(Vector3i(34, 11, 80), Vector3i(98, 11, 80), &"her_or", 1)
	#    Front Ceremonial Velvet Steps (`x=54..78, z=81..90`)
	st.fill_box_g(Vector3i(54, 3, 81), Vector3i(78, 8, 85), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(54, 3, 86), Vector3i(78, 5, 90), &"velvet_crimson", 0)

	# 6. HERO CROWN JEWEL #1 (Front-Center Pedestal `cx=66, cz=68`): BLAZING RUBY-AND-GOLD ROYAL CROWN!
	#    Carved Marble & Crimson Velvet Crown Pedestal (`x=56..76, z=58..78, y=12..21`)
	st.fill_box_g(Vector3i(56, 12, 58), Vector3i(76, 18, 78), &"vault_marble", 1)
	st.fill_box_g(Vector3i(55, 19, 57), Vector3i(77, 20, 79), &"crown_gold", 1)
	st.fill_box_g(Vector3i(57, 21, 59), Vector3i(75, 22, 77), &"velvet_crimson", 1)  # Royal Velvet Cushion (§3.4!)
	#    BLAZING SOVEREIGN CROWN (`cx=66, cz=68, y=23..42, r=8`)!
	var ccx := 66
	var ccz := 68
	#    Inner Domed Matte Crimson Velvet Crown Cap (`y=23..33`)
	for dy in range(0, 10):
		var rcap := 6 if dy < 5 else (5 if dy < 8 else 3)
		for dx in range(-rcap, rcap + 1):
			for dz in range(-rcap, rcap + 1):
				if dx * dx + dz * dz <= rcap * rcap + 1:
					st.put_g(ccx + dx, 23 + dy, ccz + dz, &"velvet_crimson", 1 if dy > 6 else 0)
	#    Wide Gleaming 22K Crown Gold Circlet Band (`y=23..28, r=7..8`) studded with glowing Rubies, Sapphires & Emeralds!
	for dy in range(23, 29):
		for dx in range(-8, 9):
			for dz in range(-8, 9):
				var d2 := dx * dx + dz * dz
				if d2 >= 44 and d2 <= 68:
					var grp := &"crown_gold"
					if dy == 25 or dy == 26:
						if (absi(dx) == 8 and absi(dz) <= 1) or (absi(dz) == 8 and absi(dx) <= 1):
							grp = &"ruby_gleam" if lit else &"oriental_ruby"
						elif absi(dx) >= 5 and absi(dz) >= 5:
							grp = &"sapphire_gleam" if ((dx * dz) > 0) else &"emerald_gleam"
					st.put_g(ccx + dx, dy, ccz + dz, grp, 1 if (dy == 23 or dy == 28) else 0)
	#    8 Fleur-de-Lis Golden Spires rising cleanly from the Crown Circlet Rim (`y=29..33`)
	for fp: Array in [[8, 0], [-8, 0], [0, 8], [0, -8], [5, 5], [-5, 5], [5, -5], [-5, -5]]:
		var fx := ccx + int(fp[0])
		var fz := ccz + int(fp[1])
		st.fill_box_g(Vector3i(fx, 29, fz), Vector3i(fx, 32, fz), &"crown_gold", 1)
		st.put_g(fx, 33, fz, &"ruby_gleam" if (int(fp[0]) == 0 or int(fp[1]) == 0) else &"emerald_gleam", 0)
	#    4 Soaring Imperial Gold Arches meeting under the Royal Orb & Jeweled Cross Finial (`y=29..42`)!
	for step_a in range(0, 9):
		var ay := 30 + (step_a * 7) / 8
		var off := 8 - step_a
		st.fill_box_g(Vector3i(ccx + off, ay, ccz), Vector3i(ccx + off, ay + 1, ccz), &"crown_gold", 1)
		st.fill_box_g(Vector3i(ccx - off, ay, ccz), Vector3i(ccx - off, ay + 1, ccz), &"crown_gold", 1)
		st.fill_box_g(Vector3i(ccx, ay, ccz + off), Vector3i(ccx, ay + 1, ccz + off), &"crown_gold", 1)
		st.fill_box_g(Vector3i(ccx, ay, ccz - off), Vector3i(ccx, ay + 1, ccz - off), &"crown_gold", 1)
	#    Golden Monde Orb (`y=37..39`) & Crown Cross (`y=40..44`)!
	st.fill_box_g(Vector3i(ccx - 1, 37, ccz - 1), Vector3i(ccx + 1, 39, ccz + 1), &"crown_gold", 1)
	st.fill_box_g(Vector3i(ccx, 40, ccz), Vector3i(ccx, 44, ccz), &"crown_gold", 1)
	st.fill_box_g(Vector3i(ccx - 2, 42, ccz), Vector3i(ccx + 2, 42, ccz), &"crown_gold", 1)
	st.put_g(ccx, 42, ccz, &"ruby_gleam", 0)

	# 7. HERO CROWN JEWEL #2 (Center-Rear Pedestal `x=48..84, z=33..50`): GILDED CLOISONNÉ CATHEDRAL RELIQUARY SHRINE!
	st.fill_box_g(Vector3i(48, 12, 33), Vector3i(84, 17, 50), &"vault_marble", 0)
	st.fill_box_g(Vector3i(50, 18, 35), Vector3i(82, 29, 48), &"crown_gold", 0)
	#    Cloisonné Enamel Arcade Panels across the Golden Shrine Facade (Cobalt, Ruby, Emerald)!
	for bx_i in range(5):
		var px := 53 + bx_i * 6
		var egrp: StringName = &"sapphire_gleam" if (bx_i % 3 == 0) else (&"ruby_gleam" if (bx_i % 3 == 1) else &"emerald_gleam")
		st.fill_box_g(Vector3i(px, 20, 48), Vector3i(px + 3, 27, 48), egrp if lit else &"ceylon_sapphire", 0)
		st.fill_box_g(Vector3i(px, 20, 35), Vector3i(px + 3, 27, 35), egrp if lit else &"ceylon_sapphire", 0)
	#    Central Cristallo Relic Window framed in Rubies!
	st.fill_box_g(Vector3i(64, 21, 48), Vector3i(68, 26, 48), &"cristallo_loupe", 1)
	st.put_g(66, 23, 48, &"crown_gold", 1)
	#    Pitched Golden Chasse Roof (`y=30..37`) + Jeweled Ridge Cresting + Reliquary Cross (`y=38..44`)!
	for dy in range(0, 7):
		st.fill_box_g(Vector3i(50, 30 + dy, 35 + dy), Vector3i(82, 30 + dy, 48 - dy), &"burnished_gold", 1 if dy % 2 == 0 else 0)
	for rx in range(52, 81, 4):
		st.put_g(rx, 37, 41, &"crown_gold", 1)
		st.put_g(rx, 38, 41, &"sapphire_gleam" if (rx % 8 == 0) else &"ruby_gleam", 0)
	st.fill_box_g(Vector3i(66, 37, 41), Vector3i(66, 44, 42), &"crown_gold", 1)
	st.fill_box_g(Vector3i(64, 41, 41), Vector3i(68, 41, 42), &"crown_gold", 1)

	# 8. HERO CROWN JEWEL #3 (Left Dais Pedestal `x=28..44, z=54..72`): ENGRAVED HERALDIC GOLD SIGNET RINGS & RUBY CORONET!
	st.fill_box_g(Vector3i(28, 7, 54), Vector3i(44, 17, 72), &"vault_marble", 1)
	st.fill_box_g(Vector3i(30, 18, 56), Vector3i(42, 19, 70), &"velvet_crimson", 1)
	#    Giant Heraldic Gold Signet Ring upright on crimson velvet cushion (`cx=36, cz=63`)!
	for dy in range(0, 9):
		for dx in range(-4, 5):
			var d2 := dx * dx + (dy - 4) * (dy - 4)
			if d2 >= 7 and d2 <= 18:
				st.fill_box_g(Vector3i(36 + dx, 20 + dy, 61), Vector3i(36 + dx, 20 + dy, 65), &"crown_gold", 1)
	#    Intaglio Ruby Signet Bezel on top of ring!
	st.fill_box_g(Vector3i(34, 27, 61), Vector3i(38, 29, 65), &"oriental_ruby", 1)
	st.put_g(36, 29, 63, &"ruby_gleam", 0)

	# 9. HERO CROWN JEWEL #4 (Right Dais Pedestal `x=88..104, z=54..72`): HALLMARKED 925‰ STERLING CHALICE & PATEN!
	st.fill_box_g(Vector3i(88, 7, 54), Vector3i(104, 17, 72), &"vault_marble", 1)
	st.fill_box_g(Vector3i(90, 18, 56), Vector3i(102, 19, 70), &"velvet_royal_blue", 1)
	#    Gleaming 925‰ Sterling Silver Chalice with Gold-Gilt Interior & Emerald Knop (`cx=96, cz=62, y=20..33`)!
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if dx * dx + dz * dz <= 10:
				st.put_g(96 + dx, 20, 62 + dz, &"sterling_silver", 1)
	st.fill_box_g(Vector3i(95, 21, 61), Vector3i(97, 25, 63), &"sterling_silver", 0)
	st.fill_box_g(Vector3i(94, 23, 60), Vector3i(98, 24, 64), &"emerald_gleam" if lit else &"alpine_emerald", 0)
	for dy in range(26, 33):
		var rad := 2 if dy == 26 else 4
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad + 1:
					var is_outer := (d2 >= (rad - 1) * (rad - 1)) or dy == 26
					if is_outer:
						st.put_g(96 + dx, dy, 62 + dz, &"sterling_silver", 1)
					elif dy == 27:
						st.put_g(96 + dx, dy, 62 + dz, &"crown_gold", 1)  # Fire-gilded interior cup!
	#    Hallmarked Sterling Paten Plate tilted beside Chalice (`x=91..101, z=67..69, y=20..25`)!
	st.fill_box_g(Vector3i(93, 20, 67), Vector3i(99, 25, 68), &"sterling_silver", 1)
	st.fill_box_g(Vector3i(95, 22, 68), Vector3i(97, 23, 68), &"crown_gold", 1)

	st.door_world_pos = st.wp(66, 3, 106)
	st.walk_start_world = st.wp(44, 3, 104)
	st.walk_target_world = st.wp(88, 3, 104)
	st.anchors["royal_crown"] = st.wp(ccx, 30, ccz)
	st.anchors["cloisonne_reliquary"] = st.wp(66, 28, 42)
	st.anchors["signet_pedestal"] = st.wp(36, 24, 63)
	st.anchors["sterling_chalice"] = st.wp(96, 26, 62)
	st.interactables.append({"kind": "royal_crown_display", "world_pos": st.wp(ccx, 30, ccz), "stand_pos": st.wp(ccx, 3, 92)})
	st.interactables.append({"kind": "reliquary_shrine", "world_pos": st.wp(66, 28, 42), "stand_pos": st.wp(66, 12, 54)})
	if lit:
		st.add_light(Vector3(st.wp(ccx, 38, ccz + 4)), &"CROWN_SPOT", 2.2, 18.0)
		st.add_light(Vector3(st.wp(66, 36, 48)), &"RELIQUARY_GLOW", 1.8, 16.0)
		st.add_light(Vector3(st.wp(20, 34, 56)), &"TORCH_L", 1.5, 16.0)
		st.add_light(Vector3(st.wp(112, 34, 56)), &"TORCH_R", 1.5, 16.0)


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

class _GoldsmithBuildState:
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
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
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
		res["hash"] = GoldsmithVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
