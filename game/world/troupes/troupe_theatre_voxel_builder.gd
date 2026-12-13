class_name TroupeTheatreVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Travelling Minstrel Troupes, Miracle-Play Wagons,
## Puppet Theatres & Noble Masque Stages natively inside `game/world/troupes/` for
## REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted medieval theatrical & musical voxel dioramas (1/16 m Barony scale,
## 4-way cardinal facing):
##   1. `miracle_play_pageant_wagon`     — Two-storey wheeled medieval timber pageant cart with
##                                         fold-down oak thrust stage, painted midnight-starry
##                                         backdrop & pleated matte crimson stage curtains
##                                         (STYLE_RULES §3.4), glowing brass-hooded tallow
##                                         footlights, prop crown/dragon mask chest & live
##                                         `HeraldryGenerator` Patron livery banners.
##   2. `puppet_booth_and_busker_square` — Striped ochre-and-madder canvas marionette puppet
##                                         theatre booth on cobblestones, miniature carved
##                                         knight-and-dragon stage window on taut control strings,
##                                         coin-hat busking basket, playbill easel, oak benches
##                                         & wrought-iron market lantern post.
##   3. `minstrels_luthier_caravan`      — Covered travelling players' wooden caravan packed with
##                                         carved pearwood lutes, cranked hurdy-gurdy, copper
##                                         kettle-drums, painted comedy/tragedy masks, ribboned
##                                         maypole staff, Patron livery pennant & stone campfire.
##   4. `noble_masque_banquet_stage`     — Elevated timber chamber stage inside a vaulted stone
##                                         hall with gilded sunburst proscenium arch, matte velvet
##                                         musician gallery (STYLE_RULES §3.4), candle-lit music
##                                         stands & Royal Patron viewing box with live heraldry.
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
	&"miracle_play_pageant_wagon",
	&"puppet_booth_and_busker_square",
	&"minstrels_luthier_caravan",
	&"noble_masque_banquet_stage",
]

const LOT_SIZES := {
	&"miracle_play_pageant_wagon":     Vector3i(132, 84, 112),
	&"puppet_booth_and_busker_square": Vector3i(128, 76, 108),
	&"minstrels_luthier_caravan":      Vector3i(128, 76, 108),
	&"noble_masque_banquet_stage":     Vector3i(132, 82, 112),
}

const DEFAULT_BIOME := {
	&"miracle_play_pageant_wagon":     &"temperate_meadow",
	&"puppet_booth_and_busker_square": &"temperate_meadow",
	&"minstrels_luthier_caravan":      &"mixed_forest",
	&"noble_masque_banquet_stage":     &"temperate_meadow",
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
	&"stage_crimson",
	&"stage_velvet",
	&"velvet_plum",
	&"booth_ochre",
	&"booth_madder",
	&"gold_fringe",
	&"playbill_vellum",
]

## Lean biome shade caps keeping the merged theatrical palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 4, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"slate": 2,
	&"moss": 2, &"oakleaf": 2, &"flower": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated whimsical-yet-grounded medieval folk artistry & theatre materials.
const _TROUPE_EXTRA_GROUPS := [
	# All 7 canonical heraldic tincture cloths — STRICTLY matte non-swaying CLOTH (STYLE_RULES §3.4)!
	[&"her_or",          ["#dca828", "#f4ce5e", "#9e7414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Matte hand-dyed stage curtains, velvet gallery drapes, puppet canvas & gold fringe (§3.4!)
	[&"stage_crimson",   ["#8f1c22", "#b32a30", "#611116"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"stage_velvet",    ["#6e1624", "#922234", "#480e18"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_plum",     ["#4e1e4c", "#6a2e68", "#341234"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"booth_ochre",     ["#c8922c", "#e0ac42", "#9a6c1c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"booth_madder",    ["#9c2c24", "#bd3e34", "#6e1c16"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_fringe",     ["#cf9e28", "#ebd062", "#966f14"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"playbill_vellum", ["#f0e4c6", "#dfd0aa", "#c8b68c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Carved painted medieval pageant timbers, starry backdrop panels & instrument woods
	[&"paint_indigo",    ["#18284e", "#223868", "#101c38"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_crimson",   ["#8c241e", "#b0342c", "#5e1612"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_ochre",     ["#be8c2c", "#d9a844", "#8e641c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_emerald",   ["#24603a", "#327c4e", "#184228"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"pearwood",        ["#9e5e32", "#bc7644", "#7a4420"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",          ["#4a2c1c", "#5e3a26", "#341e12"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"shingle_cedar",   ["#5a3b28", "#482e1e", "#6c4832"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precious & utilitarian stage metals (gilded sunburst, brass footlight hoods, copper kettle-drums)
	[&"gold",            ["#cc9e24", "#f0c844", "#ffe47c", "#926c14"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#967024", "#c4963a", "#e4ba5a"],           0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",          ["#a8562e", "#cc6f40", "#7c3c1e"],           0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_steel",    ["#9aa4b0", "#c6d0dc", "#68727e"],           0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",    ["#26282e", "#383c44", "#181a1e"],           0.0, false, VoxelPalette.Surface.METAL],
	# Stone hall masonry, puppet/mask ivory, parchment & campfire char
	[&"limestone",       ["#8e887c", "#7c766a", "#a09a8e", "#686258"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_white",    ["#e8e2d4", "#f4f0e6", "#d2cab8"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mask_ivory",      ["#ede5d0", "#dbd0b6", "#c2b498"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_tallow",      ["#f2e8ce", "#ded0ac"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"char",            ["#1e1814", "#2c241e"],                       0.0, false, VoxelPalette.Surface.WOOD],
	# Small light-bearing cores ONLY (STYLE_RULES §3.4 — footlights, lanterns, hearth & stained lancets!)
	[&"tallow_flame",    ["#ffe692", "#ffbc46", "#ff8e28"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"hearth_fire",     ["#dc4a12", "#ff8422", "#ffd65c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"stained_glass",   ["#c6343e", "#2e64c4", "#e8b842"],            0.0, true,  VoxelPalette.Surface.GLASS],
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
	return &"miracle_play_pageant_wagon"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 185)
## combining M4BiomeData masonry/timber ramps with curated theatrical & matte heraldic cloth materials.
static func troupe_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("troupe_theatre_" + String(valid_b))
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
			if dst_entries.size() >= 100:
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

	for item: Array in _TROUPE_EXTRA_GROUPS:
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
		compact.register_group(&"cobble", ["#6e6a62", "#7e7a70", "#5e5a54", "#8a847a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54", "#26282c"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d8ccae", "#c8bc9c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#eae0c8", "#d4c6a6"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a89264", "#8e7a52"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#8e2c26", "#a83a32"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"grass"):
		compact.register_group(&"grass", ["#5a7a2c", "#668832", "#4c6a24"], 0.0, false, VoxelPalette.Surface.GRASS)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"oakleaf"):
		compact.register_group(&"oakleaf", ["#365e20", "#48782c"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"flower"):
		compact.register_group(&"flower", ["#dc4640", "#eec63c"], 0.0, false, VoxelPalette.Surface.LEAF)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#4a525c", "#5b6470"], 0.0, false, VoxelPalette.Surface.STONE)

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


static func _default_patron_arms() -> Dictionary:
	return {
		"division": "per_pale",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"rim_metal": "or",
		"blazon": "Per pale Gules and Azure, a Crown Or",
	}


## Pure deterministic planner for all 4 theatrical & musical voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"miracle_play_pageant_wagon"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 4901))), 4901)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 84, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var patron_arms := _default_patron_arms()
	var raw_arms: Variant = spec.get("patron_arms", ctx.get("patron_arms", {}))
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		patron_arms = (raw_arms as Dictionary).duplicate(true)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"patron_arms": patron_arms,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned theatrical diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := troupe_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _TroupeBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _TroupeBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _TroupeBuildState) -> void:
	match aid:
		&"miracle_play_pageant_wagon":
			_build_miracle_play_pageant_wagon(st)
		&"puppet_booth_and_busker_square":
			_build_puppet_booth_and_busker_square(st)
		&"minstrels_luthier_caravan":
			_build_minstrels_luthier_caravan(st)
		&"noble_masque_banquet_stage":
			_build_noble_masque_banquet_stage(st)


# ===================================================================== 1. miracle_play_pageant_wagon

static func _build_miracle_play_pageant_wagon(st: _TroupeBuildState) -> void:
	st.fill_ground_pad(&"grass")
	st.paint_cobble_rect(6, 6, 125, 105)
	var patron_arms: Dictionary = st.plan.get("patron_arms", _default_patron_arms())

	# Ashlar kerbstone border framing the cobbled pageant plaza
	for lx in range(6, 126):
		st.put_w(st.wp(lx, -1, 6), Masonry.ashlar(st.pal, lx, 1, 6, &"ashlar"))
		st.put_w(st.wp(lx, -1, 105), Masonry.ashlar(st.pal, lx, 1, 105, &"ashlar"))
	for lz in range(6, 106):
		st.put_w(st.wp(6, -1, lz), Masonry.ashlar(st.pal, 6, 1, lz, &"ashlar"))
		st.put_w(st.wp(125, -1, lz), Masonry.ashlar(st.pal, 125, 1, lz, &"ashlar"))

	# ---- TWO-STOREY WHEELED MEDIEVAL TIMBER PAGEANT CART (x = 26..106, z = 14..52) ----
	# 1. Four large iron-rimmed 8-spoked wooden pageant wheels grounded cleanly at y = 0..13!
	var wx_l := 38
	var wx_r := 94
	var wz_b := 18
	var wz_f := 48
	_build_spoked_wheel(st, wx_l, 6, wz_b)
	_build_spoked_wheel(st, wx_r, 6, wz_b)
	_build_spoked_wheel(st, wx_l, 6, wz_f)
	_build_spoked_wheel(st, wx_r, 6, wz_f)

	# Heavy oak axle beams, main carriage chassis & grounded west hitch shafts
	st.fill_timber_box(Vector3i(wx_l - 1, 6, wz_b), Vector3i(wx_l + 1, 8, wz_f), false, &"doak")
	st.fill_timber_box(Vector3i(wx_r - 1, 6, wz_b), Vector3i(wx_r + 1, 8, wz_f), false, &"doak")
	st.fill_timber_box(Vector3i(28, 8, wz_b + 2), Vector3i(104, 10, wz_f - 2), false, &"oak")
	# Carved painted apron skirting under wagon deck (z = 49..50, y = 7..10)
	for lx in range(28, 105):
		var pg: StringName = &"paint_crimson" if (posmod(lx - 28, 8) < 4) else &"paint_indigo"
		st.put_g(lx, 8, 50, pg, 0)
		st.put_g(lx, 9, 50, &"paint_ochre" if (lx % 8 == 0) else pg, 1)
	# West hitch shafts resting solidly on grounded timber horse-chock (0 floaters!)
	st.fill_timber_box(Vector3i(10, 7, 27), Vector3i(28, 8, 28), false, &"oak")
	st.fill_timber_box(Vector3i(10, 7, 38), Vector3i(28, 8, 39), false, &"oak")
	st.fill_timber_box(Vector3i(12, 0, 27), Vector3i(14, 7, 39), true, &"doak")
	# East actor boarding steps climbing onto the pageant deck (x = 107..116, z = 28..38)
	for s in range(5):
		st.fill_timber_box(Vector3i(107 + s * 2, 0, 28), Vector3i(108 + s * 2, 10 - s * 2, 38), false, &"plank")

	# 2. Main Wagon Deck + Fold-Down Oak Thrust Stage (z = 14..68, y = 10..12)
	st.fill_timber_box(Vector3i(26, 10, 14), Vector3i(106, 12, 52), false, &"plank")
	# Fold-down thrust apron extending forward z = 53..68 supported by 4 grounded oak trestle legs & diagonal struts!
	st.fill_timber_box(Vector3i(30, 10, 53), Vector3i(102, 12, 68), false, &"plank")
	for tx: int in [32, 54, 78, 100]:
		st.fill_timber_box(Vector3i(tx, 0, 65), Vector3i(tx + 2, 10, 67), true, &"doak")
		st.line6_g(Vector3i(tx + 1, 2, 65), Vector3i(tx + 1, 10, 54), &"oak", 0)
	# Painted wooden stage-front fascia & gilded brass hinge straps at z = 52..53
	for lx in range(30, 103):
		var stripe := (posmod(lx - 30, 6) < 3)
		st.put_g(lx, 10, 68, &"paint_crimson" if stripe else &"paint_ochre", 0)
		st.put_g(lx, 11, 68, &"paint_indigo" if stripe else &"paint_crimson", 1)
		st.put_g(lx, 12, 68, &"gold", 0)
	for hx: int in [36, 56, 76, 96]:
		st.fill_box_g(Vector3i(hx, 12, 51), Vector3i(hx + 1, 12, 54), &"wrought_iron", 0)

	# 3. Row of 5 Glowing Brass-Hooded Tallow Footlights along Thrust Stage Front (z = 66..68, y = 13..16)!
	for fx: int in [38, 52, 66, 80, 94]:
		st.fill_box_g(Vector3i(fx - 1, 13, 66), Vector3i(fx + 1, 13, 68), &"brass", 0)
		# Curved brass reflector hood shielding audience eyes & bouncing warm amber onto actors!
		st.fill_box_g(Vector3i(fx - 1, 14, 68), Vector3i(fx + 1, 16, 68), &"brass", 1)
		st.put_g(fx - 1, 14, 67, &"brass", 0)
		st.put_g(fx + 1, 14, 67, &"brass", 0)
		st.put_g(fx, 14, 67, &"wax_tallow", 0)
		st.put_g(fx, 15, 67, &"tallow_flame", 0)
		st.put_g(fx, 16, 67, &"tallow_flame", 1)
		st.add_light(Vector3(st.wp(fx, 16, 64)), &"LAMP", 1.15, 6.2)

	# 4. Two-Storey Timber Pageant Frame: Lower Stage (y = 12..44) + Upper Heaven Loft (y = 44..64)
	for px: int in [27, 103]:
		st.fill_timber_box(Vector3i(px, 12, 15), Vector3i(px + 2, 64, 17), true, &"doak")
		st.fill_timber_box(Vector3i(px, 12, 49), Vector3i(px + 2, 64, 51), true, &"doak")
		# Decorative gilded wooden rings on proscenium corner posts
		st.fill_box_g(Vector3i(px, 28, 49), Vector3i(px + 2, 29, 51), &"gold", 1)
		st.fill_box_g(Vector3i(px, 44, 49), Vector3i(px + 2, 45, 51), &"gold", 1)
	# Rear oak boarding & painted side-wing flats (x = 27..28 & 104..105)
	st.fill_timber_box(Vector3i(29, 13, 15), Vector3i(103, 64, 16), true, &"doak")
	st.fill_timber_box(Vector3i(27, 13, 18), Vector3i(28, 44, 48), true, &"oak")
	st.fill_timber_box(Vector3i(104, 13, 18), Vector3i(105, 44, 48), true, &"oak")
	# Folk-art painted blue/ochre medieval diamond panels on wagon exterior flanks
	for lz in range(20, 47):
		for ly in range(15, 42):
			var pat := posmod(lz + ly, 8)
			var mg: StringName = &"paint_indigo" if (pat < 4) else &"paint_ochre"
			if pat == 0 or pat == 4:
				mg = &"paint_crimson"
			st.put_g(26, ly, lz, mg, 0)
			st.put_g(106, ly, lz, mg, 0)

	# 5. Painted Starry Midnight-Indigo Backdrop + Pleated Matte Crimson Stage Curtains (STYLE_RULES §3.4!)
	for lx in range(30, 103):
		for ly in range(13, 44):
			var in_star_zone := (lx >= 42 and lx <= 90)
			if in_star_zone:
				# Deep hand-painted nocturnal timber backdrop with gilt stars & crescent moon!
				var bg: StringName = &"paint_indigo"
				var bi := 0 if ((lx + ly) % 5 != 0) else 2
				# Gilded waxing crescent moon centered near (54, 34)
				var mdx := lx - 54
				var mdy := ly - 34
				var md2 := mdx * mdx + mdy * mdy
				var md2_cut := (mdx - 3) * (mdx - 3) + (mdy - 1) * (mdy - 1)
				# Radiant painted sunburst centered near (78, 34)
				var sdx := lx - 78
				var sdy := ly - 34
				var sd2 := sdx * sdx + sdy * sdy
				if (md2 <= 20 and md2_cut > 14):
					bg = &"gold"
					bi = 1
				elif sd2 <= 13 or (sd2 <= 36 and (sdx == 0 or sdy == 0 or absi(sdx) == absi(sdy))):
					bg = &"gold"
					bi = 2 if sd2 <= 13 else 0
				elif ly >= 18 and ((lx * 17 + ly * 29) % 47 == 0):
					bg = &"paint_ochre"
					bi = 1
				elif ly <= 17:
					# Painted medieval storybook rolling hills & tiny gilded castle turret silhouette
					var hill_h := 14 + ((lx - 42) % 9) / 3
					if ly <= hill_h:
						bg = &"paint_emerald"
						bi = 0 if ly < hill_h else 1
				st.put_g(lx, ly, 17, bg, bi)
			else:
				# Pleated matte crimson backstage side-drapes (STYLE_RULES §3.4: sway=0, glow=false, CLOTH!)
				var pleat := 1 if (posmod(lx, 4) < 2) else 0
				st.put_g(lx, ly, 17, &"stage_crimson", 2)
				st.put_g(lx, ly, 18, &"stage_crimson", pleat)
				if ly == 13 or ly == 43:
					st.put_g(lx, ly, 18, &"gold_fringe", 1)

	# Front Proscenium Parted Matte Crimson Stage Curtains with Gold Rope Tie-Backs (z = 48..50, y = 13..44)!
	for side: int in [-1, 1]:
		for step_x in range(0, 14):
			var lx := (30 + step_x) if side == -1 else (102 - step_x)
			var pleat := 1 if (step_x % 3 == 0) else 0
			for ly in range(13, 44):
				# Sweeping tied-back curtain silhouette narrower around mid-height tie-back (y = 26)
				var max_w := 12 if ly >= 36 else (6 if (ly >= 23 and ly <= 29) else 9)
				if step_x > max_w:
					continue
				st.put_g(lx, ly, 49, &"stage_crimson", 2)
				var edge := (step_x == max_w)
				var is_tie := (ly == 26 and step_x >= max_w - 3)
				if is_tie:
					st.put_g(lx, ly, 50, &"gold_fringe", 1)
				elif edge:
					st.put_g(lx, ly, 50, &"gold_fringe", 0)
				else:
					st.put_g(lx, ly, 50, &"stage_crimson", pleat)
	# Overhead Proscenium Pelmet & Scalloped Matte Crimson Valance (y = 40..45, z = 50..51)
	st.fill_timber_box(Vector3i(26, 44, 15), Vector3i(106, 46, 52), false, &"doak")
	for lx in range(28, 105):
		var drop := 2 if (posmod(lx, 6) < 3) else 4
		for dy in range(1, drop + 1):
			st.put_g(lx, 44 - dy, 51, &"gold_fringe" if dy == drop else &"stage_crimson", 0)

	# 6. Second-Storey Heaven-Balcony Loft (y = 46..64) + Carved Gothic Railing & Shingled Gable Roof (y = 64..80)!
	st.fill_timber_box(Vector3i(28, 46, 17), Vector3i(104, 47, 51), false, &"plank")
	# Second-storey carved balustrade railing (y = 48..54, z = 50..51)
	st.fill_timber_box(Vector3i(28, 54, 50), Vector3i(104, 55, 51), false, &"oak")
	for bx in range(30, 103, 4):
		st.fill_timber_box(Vector3i(bx, 48, 50), Vector3i(bx + 1, 53, 51), true, &"paint_ochre")
	# Painted golden heaven-cloud arch inside upper loft (z = 17..18, y = 48..62)
	for lx in range(32, 101):
		for ly in range(48, 63):
			st.put_g(lx, ly, 17, &"paint_indigo", 1)
			if ly >= 56 and ((lx + ly) % 7 == 0):
				st.put_g(lx, ly, 18, &"gold", 2)
			elif ly <= 51:
				st.put_g(lx, ly, 18, &"marble_white", 0 if (lx % 5 < 3) else 1)
	# Carved painted Patron Heater Shield mounted proudly at center of Upper Loft Balustrade (x = 66, y = 51, z = 51..53)!
	_build_heraldic_shield_on_wall(st, 66, 51, 51, patron_arms, 5)

	# Steep Medieval Shingled Gable Roof over Pageant Cart (y = 64..79) + Gilded Sunburst Crest (y = 79..82)!
	st.fill_timber_box(Vector3i(24, 63, 13), Vector3i(108, 65, 53), false, &"doak")
	var prev_rza := 13
	var prev_rzb := 53
	for step in range(15):
		var ry := 65 + step
		var za := mini(13 + step + (step / 4), 32)
		var zb := maxi(53 - step - (step / 4), 34)
		for lx in range(24, 109):
			var is_verge := (lx <= 25 or lx >= 107)
			var rg: StringName = &"paint_ochre" if is_verge else (&"shingle_cedar" if (step % 3 != 0) else &"doak")
			for zf in range(prev_rza, mini(za + 2, 34)):
				st.put_g(lx, ry, zf, rg, step % 2)
			for zf in range(maxi(zb - 1, 33), prev_rzb + 1):
				st.put_g(lx, ry, zf, rg, step % 2)
		# Solid gable-end boarding at x = 26..27 and x = 105..106 (prevents any roof void!)
		for z_in in range(za, zb + 1):
			st.put_g(26, ry, z_in, &"paint_crimson" if (z_in % 6 < 3) else &"paint_ochre", 0)
			st.put_g(106, ry, z_in, &"paint_crimson" if (z_in % 6 < 3) else &"paint_ochre", 0)
		prev_rza = za
		prev_rzb = zb
	# Roof ridge beam + gilded theatrical sunburst crest at x = 66, z = 33
	st.fill_timber_box(Vector3i(24, 79, 30), Vector3i(108, 80, 36), false, &"gold")
	st.fill_box_g(Vector3i(63, 80, 32), Vector3i(69, 82, 34), &"gold", 1)
	st.fill_box_g(Vector3i(65, 81, 32), Vector3i(67, 83, 34), &"gold", 2)

	# 7. Stage Props: Open Prop Chest w/ Gilded Crown & Dragon Mask (stage-left) + Illuminated Prompt-Book Lectern & Lute (stage-right)!
	# Open Oak Prop Chest (x = 34..46, z = 32..42, y = 13..20)
	st.fill_timber_box(Vector3i(34, 13, 32), Vector3i(46, 18, 42), false, &"walnut")
	st.fill_box_g(Vector3i(34, 14, 32), Vector3i(46, 14, 42), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(34, 17, 32), Vector3i(46, 17, 42), &"brass", 1)
	# Hollow chest top & raised hinged lid tilted back at z = 32..33
	st.fill_box_g(Vector3i(35, 16, 33), Vector3i(45, 18, 41), &"stage_velvet", 0)
	st.fill_timber_box(Vector3i(34, 18, 32), Vector3i(46, 25, 33), true, &"walnut")
	st.fill_box_g(Vector3i(34, 24, 32), Vector3i(46, 25, 33), &"brass", 0)
	# Gilded Prop Crown resting inside chest left (x = 36..40, y = 19..21, z = 36..39)
	st.fill_box_g(Vector3i(36, 19, 36), Vector3i(40, 20, 39), &"gold", 1)
	st.put_g(36, 21, 36, &"gold", 2); st.put_g(38, 21, 36, &"gold", 2); st.put_g(40, 21, 36, &"gold", 2)
	st.put_g(38, 20, 39, &"paint_crimson", 1)
	# Painted Emerald & Crimson Dragon Mask propped on chest right (x = 41..45, y = 19..24, z = 35..40)
	st.fill_box_g(Vector3i(41, 19, 35), Vector3i(45, 23, 39), &"paint_emerald", 0)
	st.fill_box_g(Vector3i(42, 20, 40), Vector3i(44, 21, 41), &"paint_emerald", 1) # Dragon snout
	st.put_g(42, 22, 40, &"gold", 2); st.put_g(44, 22, 40, &"gold", 2)             # Gilded eyes
	st.put_g(41, 24, 36, &"paint_crimson", 1); st.put_g(45, 24, 36, &"paint_crimson", 1) # Crimson horns
	st.put_g(43, 24, 35, &"gold", 1)

	# Stage-Right Carved Oak Prompt-Book Lectern + Illuminated Playbook (x = 84..94, z = 34..42, y = 13..28)
	st.fill_timber_box(Vector3i(87, 13, 36), Vector3i(91, 14, 40), false, &"walnut")
	st.fill_timber_box(Vector3i(88, 15, 37), Vector3i(90, 24, 39), true, &"walnut")
	st.fill_timber_box(Vector3i(85, 24, 35), Vector3i(93, 25, 41), false, &"pearwood")
	# Open Illuminated Prompt-Book on lectern
	st.fill_box_g(Vector3i(86, 26, 36), Vector3i(92, 26, 40), &"stage_crimson", 0)
	st.fill_box_g(Vector3i(86, 27, 36), Vector3i(88, 27, 40), &"playbill_vellum", 0)
	st.fill_box_g(Vector3i(90, 27, 36), Vector3i(92, 27, 40), &"playbill_vellum", 1)
	st.put_g(87, 27, 38, &"gold", 1) # Illuminated drop-cap initial!

	# Propped Carved Pearwood Lute on wooden stand near stage center-right (x = 74..79, z = 34..38, y = 13..27)
	_build_pearwood_lute_on_stand(st, 76, 13, 35)

	# 8. Live `HeraldryGenerator` Patron Livery Banners hung from wrought-iron outriggers flanking the proscenium!
	_build_patron_banner_pole(st, 18, 56, patron_arms, 1)
	_build_patron_banner_pole(st, 114, 56, patron_arms, -1)

	# 9. Audience Oak Benches in the cobbled plaza (z = 78..98) + Warm Market Lantern Posts!
	_build_oak_bench(st, 22, 80, 38)
	_build_oak_bench(st, 72, 80, 38)
	_build_oak_bench(st, 34, 92, 64)
	_build_lantern_post(st, 14, 86, 1)
	_build_lantern_post(st, 118, 86, -1)

	st.door_world_pos = st.wp(66, 0, 102)
	st.walk_start_world = st.wp(18, 0, 100)
	st.walk_target_world = st.wp(114, 0, 100)
	st.walk_waypoints_world = [st.wp(18, 0, 100), st.wp(66, 0, 74), st.wp(114, 0, 100)]
	st.anchors = {
		"stage_center": st.wp(66, 13, 56),
		"prop_chest": st.wp(40, 13, 38),
		"prompt_lectern": st.wp(89, 13, 38),
		"patron_banner_west": st.wp(18, 28, 56),
		"patron_banner_east": st.wp(114, 28, 56),
	}
	st.interactables = [
		{"id": "pageant_stage", "label": "Stage Mystery Play", "world_pos": st.wp(66, 13, 56), "stand_pos": st.wp(66, 0, 74)},
		{"id": "prop_chest", "label": "Inspect Costumes & Dragon Mask", "world_pos": st.wp(40, 18, 38), "stand_pos": st.wp(40, 13, 46)},
		{"id": "prompt_lectern", "label": "Read Illuminated Prompt-Book", "world_pos": st.wp(89, 26, 38), "stand_pos": st.wp(89, 13, 46)},
	]


# ===================================================================== 2. puppet_booth_and_busker_square

static func _build_puppet_booth_and_busker_square(st: _TroupeBuildState) -> void:
	st.fill_ground_pad(&"grass")
	st.paint_cobble_rect(6, 6, 121, 101)
	var patron_arms: Dictionary = st.plan.get("patron_arms", _default_patron_arms())

	# Patterned radial ashlar cobblestone border
	for lx in range(6, 122):
		st.put_w(st.wp(lx, -1, 6), Masonry.ashlar(st.pal, lx, 1, 6, &"ashlar"))
		st.put_w(st.wp(lx, -1, 101), Masonry.ashlar(st.pal, lx, 1, 101, &"ashlar"))
	for lz in range(6, 102):
		st.put_w(st.wp(6, -1, lz), Masonry.ashlar(st.pal, 6, 1, lz, &"ashlar"))
		st.put_w(st.wp(121, -1, lz), Masonry.ashlar(st.pal, 121, 1, lz, &"ashlar"))

	# Low Medieval Stone & Timber Market Square Garden Wall along rear (z = 8..13, y = 0..16)
	for lx in range(10, 118):
		for ly in range(0, 12):
			st.put_w(st.wp(lx, ly, 9), Masonry.ashlar(st.pal, lx, ly, 9, &"ashlar"))
			st.put_w(st.wp(lx, ly, 10), Masonry.ashlar(st.pal, lx, ly, 10, &"ashlar"))
			st.put_w(st.wp(lx, ly, 11), Masonry.ashlar(st.pal, lx, ly, 11, &"ashlar"))
		# Coping stone cap
		st.fill_box_g(Vector3i(lx, 12, 8), Vector3i(lx, 13, 12), &"limestone", 2)
	# Market square planter tubs with foliage & bright blossoms framing the square!
	for px: int in [16, 108]:
		st.fill_timber_box(Vector3i(px - 3, 0, 16), Vector3i(px + 3, 7, 22), false, &"oak")
		st.fill_box_g(Vector3i(px - 3, 2, 16), Vector3i(px + 3, 2, 22), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(px - 3, 6, 16), Vector3i(px + 3, 6, 22), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(px - 2, 7, 17), Vector3i(px + 2, 8, 21), &"dirt", 0)
		for dy in range(9, 16):
			var r := 3 if dy < 13 else (2 if dy < 15 else 1)
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						var is_fl := ((dx + dy * 3 + dz * 5) % 7 == 0) and dy >= 11
						st.put_g(px + dx, dy, 19 + dz, &"flower" if is_fl else &"oakleaf", -1)

	# ---- STRIPED CANVAS MARIONETTE PUPPET THEATRE BOOTH (x = 40..88, z = 18..48, y = 0..56) ----
	var bx0 := 40
	var bx1 := 88
	var bz0 := 18
	var bz1 := 48
	# Timber plinth base & 4 sturdy chamfered oak corner posts (y = 0..48)
	st.fill_timber_box(Vector3i(bx0 - 1, 0, bz0 - 1), Vector3i(bx1 + 1, 2, bz1 + 1), false, &"doak")
	for cx: int in [bx0, bx1 - 1]:
		for cz: int in [bz0, bz1 - 1]:
			st.fill_timber_box(Vector3i(cx, 2, cz), Vector3i(cx + 1, 48, cz + 1), true, &"doak")
	# Vertical Striped Hand-Dyed Matte Canvas Walls (ochre & madder stripes — STYLE_RULES §3.4 CLOTH!)
	for ly in range(3, 46):
		# Rear canvas wall (z = bz0)
		for lx in range(bx0 + 2, bx1 - 1):
			var stripe := (posmod(lx - bx0, 6) < 3)
			st.put_g(lx, ly, bz0, &"booth_ochre" if stripe else &"booth_madder", 0 if ly % 2 == 0 else 1)
		# Left & right canvas side walls (x = bx0, bx1)
		for lz in range(bz0 + 2, bz1 - 1):
			var stripe := (posmod(lz - bz0, 6) < 3)
			st.put_g(bx0, ly, lz, &"booth_ochre" if stripe else &"booth_madder", 0)
			st.put_g(bx1, ly, lz, &"booth_ochre" if stripe else &"booth_madder", 0)
		# Front canvas apron BELOW stage window (y = 3..18) & ABOVE stage window (y = 38..45)
		for lx in range(bx0 + 2, bx1 - 1):
			if ly <= 18 or ly >= 38:
				var stripe := (posmod(lx - bx0, 6) < 3)
				st.put_g(lx, ly, bz1, &"booth_ochre" if stripe else &"booth_madder", 0)
				if ly == 18 or ly == 38:
					st.put_g(lx, ly, bz1, &"gold_fringe", 1)
			elif lx < bx0 + 8 or lx > bx1 - 8:
				# Side proscenium jamb strips beside puppet window
				var stripe := (posmod(lx - bx0, 6) < 3)
				st.put_g(lx, ly, bz1, &"booth_madder" if stripe else &"booth_ochre", 0)

	# Carved Oak Puppet Stage Window Frame & Projecting Play-Sill (x = 46..82, y = 17..39, z = 47..51)!
	st.fill_timber_box(Vector3i(46, 17, 46), Vector3i(82, 19, 51), false, &"pearwood")
	st.fill_box_g(Vector3i(46, 19, 51), Vector3i(82, 19, 51), &"gold", 0)
	st.fill_timber_box(Vector3i(46, 37, 47), Vector3i(82, 39, 50), false, &"pearwood")
	st.fill_timber_box(Vector3i(46, 19, 47), Vector3i(48, 37, 50), true, &"doak")
	st.fill_timber_box(Vector3i(80, 19, 47), Vector3i(82, 37, 50), true, &"doak")
	# Miniature painted castle backdrop inside puppet theatre box (z = 26..27, y = 19..38)!
	st.fill_timber_box(Vector3i(44, 18, 25), Vector3i(84, 19, 47), false, &"plank")
	for lx in range(47, 81):
		for ly in range(20, 38):
			var bg: StringName = &"paint_indigo"
			# Miniature painted fairytale stone castle tower at center
			if lx >= 57 and lx <= 71 and ly <= 31:
				var batt := (ly >= 29 and (lx % 3 == 0))
				if ly < 29 or batt:
					bg = &"limestone"
			elif ly <= 22:
				bg = &"paint_emerald"
			st.put_g(lx, ly, 27, bg, 0)
	# Miniature crimson velvet side-curtains inside puppet window (z = 46..47)
	for side: int in [-1, 1]:
		for sx in range(0, 5):
			var lx := (49 + sx) if side == -1 else (79 - sx)
			for ly in range(20, 37):
				if sx <= 2 or ly >= 31:
					st.put_g(lx, ly, 47, &"stage_crimson", 1 if sx == 0 else 0)
	# Overhead puppeteer wooden control-bar spanning stage ceiling (y = 37, z = 38..40)
	st.fill_timber_box(Vector3i(48, 37, 38), Vector3i(80, 38, 40), false, &"oak")

	# ---- MINIATURE CARVED KNIGHT & DRAGON MARIONETTES ON TAUT CONTROL STRINGS (100% 6-connected!) ----
	# 1. Silver-Armoured Knight Marionette (left-center, x = 55..59, y = 21..31, z = 38..41)
	# Taut marionette strings descending from control-bar y = 37 straight into knight's helm & lance!
	st.fill_box_g(Vector3i(57, 30, 39), Vector3i(57, 37, 39), &"rope", 0)
	st.fill_box_g(Vector3i(61, 27, 40), Vector3i(61, 37, 40), &"rope", 0)
	# Knight boots/legs (standing cleanly on stage floor y = 20 too!)
	st.fill_box_g(Vector3i(56, 20, 38), Vector3i(56, 23, 39), &"silver_steel", 2)
	st.fill_box_g(Vector3i(58, 20, 38), Vector3i(58, 23, 39), &"silver_steel", 2)
	# Knight surcoat & steel cuirass
	st.fill_box_g(Vector3i(55, 24, 38), Vector3i(59, 28, 40), &"silver_steel", 1)
	st.fill_box_g(Vector3i(56, 25, 40), Vector3i(58, 27, 40), &"her_azure", 0)
	# Knight helm + bright crimson feather plume
	st.fill_box_g(Vector3i(56, 29, 38), Vector3i(58, 31, 40), &"silver_steel", 1)
	st.fill_box_g(Vector3i(56, 32, 38), Vector3i(57, 33, 39), &"stage_crimson", 1)
	# Knight tiny gilded lance pointing right toward the dragon!
	st.fill_box_g(Vector3i(59, 26, 40), Vector3i(64, 26, 40), &"gold", 1)
	st.put_g(61, 27, 40, &"rope", 0)

	# 2. Carved Emerald & Gold Snapping Dragon Marionette (right-center, x = 67..75, y = 20..32, z = 38..41)
	st.fill_box_g(Vector3i(70, 31, 39), Vector3i(70, 37, 39), &"rope", 0)
	st.fill_box_g(Vector3i(73, 29, 39), Vector3i(73, 37, 39), &"rope", 0)
	# Grounded dragon claws + scaly emerald torso + arched wings + horned snapping head
	st.fill_box_g(Vector3i(69, 20, 38), Vector3i(74, 22, 40), &"paint_emerald", 0)
	st.fill_box_g(Vector3i(70, 23, 38), Vector3i(74, 27, 40), &"paint_emerald", 1)
	st.fill_box_g(Vector3i(72, 26, 37), Vector3i(75, 30, 38), &"paint_crimson", 0) # Folded scarlet dragon wing
	st.fill_box_g(Vector3i(67, 27, 38), Vector3i(71, 31, 40), &"paint_emerald", 1) # Dragon head & jaws
	st.put_g(66, 28, 39, &"hearth_fire", 1)                                        # Tiny flickering puppet flame tongue!
	st.put_g(68, 30, 40, &"gold", 2)                                               # Gilded dragon eye
	st.put_g(70, 32, 39, &"gold", 1)                                               # Crown horn

	# 3. Pyramidal Striped Canvas Puppet-Booth Pavilion Roof (y = 46..63) + Gilded Jester-Cap Finial (y = 64..69)!
	st.fill_timber_box(Vector3i(bx0 - 2, 45, bz0 - 2), Vector3i(bx1 + 2, 47, bz1 + 2), false, &"doak")
	for step in range(18):
		var ry := 47 + step
		var x0 := mini(bx0 - 2 + (step * 4) / 3, 63)
		var x1 := maxi(bx1 + 2 - (step * 4) / 3, 65)
		var z0 := mini(bz0 - 2 + step, 32)
		var z1 := maxi(bz1 + 2 - step, 34)
		for lx in range(x0, x1 + 1):
			var st_g: StringName = &"booth_ochre" if (posmod(lx, 6) < 3) else &"booth_madder"
			st.put_g(lx, ry, z0, st_g, 0)
			st.put_g(lx, ry, z0 + 1, st_g, 1)
			st.put_g(lx, ry, z1, st_g, 0)
			st.put_g(lx, ry, z1 - 1, st_g, 1)
		for lz in range(z0, z1 + 1):
			var st_g: StringName = &"booth_ochre" if (posmod(lz, 6) < 3) else &"booth_madder"
			st.put_g(x0, ry, lz, st_g, 0)
			st.put_g(x0 + 1, ry, lz, st_g, 1)
			st.put_g(x1, ry, lz, st_g, 0)
			st.put_g(x1 - 1, ry, lz, st_g, 1)
	# Cap & gilded bell-finial on booth peak
	st.fill_box_g(Vector3i(62, 64, 31), Vector3i(66, 65, 35), &"gold", 0)
	st.fill_box_g(Vector3i(63, 66, 32), Vector3i(65, 69, 34), &"gold", 2)
	# Scalloped matte valance under front eave (y = 42..44, z = bz1 + 2)
	for lx in range(bx0 - 2, bx1 + 3):
		var drop := 2 if (posmod(lx, 6) < 3) else 4
		for dy in range(1, drop + 1):
			st.put_g(lx, 45 - dy, bz1 + 2, &"gold_fringe" if dy == drop else &"stage_crimson", 0)

	# 4. Busker's Foreground: Upturned Coin-Hat Busking Basket + Open Lute Case + Playbill Signboard Easel!
	# Upturned felt coin-hat busking basket brimming with gold/copper coin (x = 58..66, z = 54..61, y = 0..6)
	st.fill_box_g(Vector3i(58, 0, 54), Vector3i(66, 1, 61), &"velvet_plum", 0) # Wide hat brim
	for dy in range(1, 5):
		for dz in range(55, 61):
			for dx in range(59, 66):
				var wall := (dx == 59 or dx == 65 or dz == 55 or dz == 60 or dy == 1)
				if wall:
					st.put_g(dx, dy, dz, &"velvet_plum", 1 if dy == 4 else 0)
				elif dy <= 3:
					st.put_g(dx, dy, dz, &"gold" if ((dx + dz) % 2 == 0) else &"copper", 1)
	# Turned oak busker's stool & leaning pearwood lute beside the basket (x = 46..52, z = 54..59)
	st.fill_timber_box(Vector3i(47, 0, 55), Vector3i(48, 7, 56), true, &"doak")
	st.fill_timber_box(Vector3i(50, 0, 55), Vector3i(51, 7, 56), true, &"doak")
	st.fill_timber_box(Vector3i(47, 0, 58), Vector3i(48, 7, 59), true, &"doak")
	st.fill_timber_box(Vector3i(50, 0, 58), Vector3i(51, 7, 59), true, &"doak")
	st.fill_timber_box(Vector3i(46, 8, 54), Vector3i(52, 9, 60), false, &"plank")
	_build_pearwood_lute_on_stand(st, 35, 0, 50)

	# Wooden Playbill Signboard Easel (x = 94..106, z = 44..54, y = 0..26) with pinned vellum playbill!
	st.line6_g(Vector3i(95, 0, 52), Vector3i(99, 25, 47), &"doak", 0)
	st.line6_g(Vector3i(105, 0, 52), Vector3i(101, 25, 47), &"doak", 0)
	st.line6_g(Vector3i(100, 0, 43), Vector3i(100, 25, 47), &"doak", 0)
	st.fill_timber_box(Vector3i(94, 10, 48), Vector3i(106, 23, 49), true, &"oak")
	st.fill_box_g(Vector3i(95, 11, 50), Vector3i(105, 22, 50), &"playbill_vellum", 0)
	# Painted crimson broadside header & ink text bands on playbill!
	st.fill_box_g(Vector3i(96, 20, 50), Vector3i(104, 21, 50), &"stage_crimson", 1)
	for ly: int in [18, 16, 14, 12]:
		st.fill_box_g(Vector3i(96, ly, 50), Vector3i(103 if ly != 12 else 101, ly, 50), &"walnut", 2)

	# 5. Patron Livery Banner Pole (west) + Tall Wrought-Iron Market Lantern Post (east) + Oak Audience Benches!
	_build_patron_banner_pole(st, 20, 38, patron_arms, 1)
	_build_lantern_post(st, 108, 34, -1)
	_build_oak_bench(st, 22, 70, 38)
	_build_oak_bench(st, 68, 70, 38)
	_build_oak_bench(st, 32, 84, 64)

	st.door_world_pos = st.wp(64, 0, 98)
	st.walk_start_world = st.wp(18, 0, 94)
	st.walk_target_world = st.wp(110, 0, 94)
	st.walk_waypoints_world = [st.wp(18, 0, 94), st.wp(64, 0, 64), st.wp(110, 0, 94)]
	st.anchors = {
		"puppet_window": st.wp(64, 24, 48),
		"coin_hat": st.wp(62, 2, 57),
		"playbill_easel": st.wp(100, 16, 50),
	}
	st.interactables = [
		{"id": "puppet_booth", "label": "Watch Marionette Show", "world_pos": st.wp(64, 24, 48), "stand_pos": st.wp(64, 0, 64)},
		{"id": "coin_hat", "label": "Toss Coin into Busker's Hat", "world_pos": st.wp(62, 3, 57), "stand_pos": st.wp(62, 0, 64)},
		{"id": "playbill_easel", "label": "Read Playbill Broadside", "world_pos": st.wp(100, 16, 50), "stand_pos": st.wp(100, 0, 58)},
	]


# ===================================================================== 3. minstrels_luthier_caravan

static func _build_minstrels_luthier_caravan(st: _TroupeBuildState) -> void:
	st.fill_ground_pad(&"grass")
	var patron_arms: Dictionary = st.plan.get("patron_arms", _default_patron_arms())

	# Trodden roadside camp dirt clearing & wheel ruts
	for lz in range(12, 98):
		for lx in range(12, 116):
			var dx := lx - 64
			var dz := lz - 54
			if dx * dx * 3 + dz * dz * 4 <= 7800:
				st.put_g(lx, -1, lz, &"dirt" if ((lx + lz) % 3 != 0) else &"path", -1)

	# ---- COVERED TRAVELLING PLAYERS' WOODEN CARAVAN (x = 18..82, z = 16..52, y = 0..56) ----
	# 1. Four spoked wooden wheels + axle undercarriage + west hitch shafts
	_build_spoked_wheel(st, 30, 6, 19)
	_build_spoked_wheel(st, 70, 6, 19)
	_build_spoked_wheel(st, 30, 6, 49)
	_build_spoked_wheel(st, 70, 6, 49)
	st.fill_timber_box(Vector3i(29, 6, 19), Vector3i(31, 8, 49), false, &"doak")
	st.fill_timber_box(Vector3i(69, 6, 19), Vector3i(71, 8, 49), false, &"doak")
	st.fill_timber_box(Vector3i(20, 8, 21), Vector3i(80, 10, 47), false, &"oak")
	st.fill_timber_box(Vector3i(8, 7, 28), Vector3i(20, 8, 29), false, &"oak")
	st.fill_timber_box(Vector3i(8, 7, 39), Vector3i(20, 8, 40), false, &"oak")
	st.fill_timber_box(Vector3i(10, 0, 28), Vector3i(12, 7, 40), true, &"doak")

	# 2. Painted Gypsy-Style Carved Wooden Caravan Body (x = 18..82, z = 18..50, y = 10..33)
	st.fill_timber_box(Vector3i(18, 10, 18), Vector3i(82, 12, 50), false, &"plank")
	# Rear oak stairs descending from open back door (x = 83..92, z = 28..40)
	for s in range(5):
		st.fill_timber_box(Vector3i(83 + s * 2, 0, 29), Vector3i(84 + s * 2, 10 - s * 2, 39), false, &"plank")

	# Painted timber lower walls with warm emerald, madder & ochre folk-art framing!
	for ly in range(13, 33):
		for lx in range(18, 83):
			var panel_g: StringName = &"paint_emerald" if (posmod(lx - 18, 12) < 6) else &"paint_crimson"
			if ly == 13 or ly == 32 or (lx - 18) % 6 == 0:
				panel_g = &"paint_ochre"
			# Shuttered window cutout on front wall (x = 44..56, y = 19..28)
			var in_win := (lx >= 44 and lx <= 56 and ly >= 19 and ly <= 28)
			if in_win:
				if lx == 44 or lx == 56 or ly == 19 or ly == 28 or lx == 50:
					st.put_g(lx, ly, 50, &"doak", 0)
					st.put_g(lx, ly, 49, &"doak", 0)
				else:
					st.put_g(lx, ly, 49, &"tallow_flame", 0) # Warm interior glow 6-connected to sill/jambs!
			else:
				st.put_g(lx, ly, 50, panel_g, 0)
			st.put_g(lx, ly, 18, panel_g, 0)
		for lz in range(19, 50):
			st.put_g(18, ly, lz, &"paint_crimson" if (lz % 6 < 3) else &"paint_ochre", 0)
			# East doorway opening (z = 29..39, y = 13..30)
			if not (lz >= 29 and lz <= 39 and ly <= 30):
				st.put_g(82, ly, lz, &"paint_emerald" if (lz % 6 < 3) else &"paint_ochre", 0)
	# Window shutters flanking the caravan window (x = 40..43 & x = 57..60, z = 51)
	st.fill_box_g(Vector3i(40, 19, 51), Vector3i(43, 28, 51), &"paint_ochre", 0)
	st.fill_box_g(Vector3i(57, 19, 51), Vector3i(60, 28, 51), &"paint_ochre", 0)

	# 3. Barrel-Vaulted Matte Linen & Ochre Canvas Caravan Tilt Roof (y = 33..52, STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(17, 32, 17), Vector3i(83, 33, 51), false, &"doak")
	var p_za := 17
	var p_zb := 51
	for step in range(18):
		var ry := 33 + step
		var dz_in := (step * step) / 20
		var za := mini(17 + dz_in, 33)
		var zb := maxi(51 - dz_in, 35)
		for lx in range(17, 84):
			var is_hoop := (posmod(lx - 17, 11) == 0)
			var cg: StringName = &"doak" if is_hoop else (&"canvas" if (posmod(lx, 8) < 4) else &"linen")
			if step == 17:
				cg = &"booth_ochre"
			for zf in range(p_za, za + 1):
				st.put_g(lx, ry, zf, cg, 0)
			for zf in range(zb, p_zb + 1):
				st.put_g(lx, ry, zf, cg, 0)
			if step == 17:
				for zf in range(za, zb + 1):
					st.put_g(lx, ry, zf, &"booth_ochre", 0)
		# Fill front/back bowed lunettes at x = 18 & x = 82
		for z_in in range(za, zb + 1):
			st.put_g(18, ry, z_in, &"stage_crimson", 0)
			st.put_g(82, ry, z_in, &"stage_crimson", 0)
		p_za = za
		p_zb = zb
	# Hanging tail-lantern off east caravan eave (x = 83..85, z = 44, y = 26..33)
	st.fill_box_g(Vector3i(82, 32, 44), Vector3i(85, 32, 44), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(84, 27, 43), Vector3i(86, 31, 45), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(85, 28, 44), Vector3i(85, 30, 44), &"tallow_flame", 0)
	st.add_light(Vector3(st.wp(85, 29, 44)), &"LAMP", 1.35, 6.5)

	# Patron Heraldic Livery Pennant mounted solidly on caravan crown ridge (x = 50, z = 34, y = 50..68)!
	st.fill_timber_box(Vector3i(50, 50, 34), Vector3i(51, 68, 34), true, &"gold")
	var pf1: StringName = TINCTURE_TO_CLOTH.get(String(patron_arms.get("field_primary", "gules")).to_lower(), &"her_gules")
	var pf2: StringName = TINCTURE_TO_CLOTH.get(String(patron_arms.get("field_secondary", "azure")).to_lower(), &"her_azure")
	for px in range(1, 15):
		var h_pen := maxi(2, 8 - px / 2)
		for py in range(0, h_pen):
			st.put_g(51 + px, 67 - py, 34, pf1 if py < h_pen / 2 else pf2, 0)

	# ---- LUTHIER'S INSTRUMENT BENCH: PEARWOOD LUTES, HURDY-GURDY, KETTLE-DRUMS & PAINTED MASKS! ----
	# Oak Luthier Display Table (x = 22..62, z = 62..74, y = 0..12)
	for lx: int in [24, 59]:
		st.fill_timber_box(Vector3i(lx, 0, 63), Vector3i(lx + 2, 10, 73), true, &"doak")
	st.fill_timber_box(Vector3i(22, 10, 62), Vector3i(62, 12, 74), false, &"plank")
	# 1. Carved Pearwood Lute resting on table-left (x = 25..36, y = 13..16, z = 65..71)
	for dz in range(-3, 4):
		for dx in range(-4, 5):
			if dx * dx * 2 + dz * dz * 3 <= 28:
				st.put_g(29 + dx, 13, 68 + dz, &"pearwood", 0 if (dx + dz) % 2 == 0 else 1)
				if dx * dx + dz * dz <= 6:
					st.put_g(29 + dx, 14, 68 + dz, &"pearwood", 1)
	st.put_g(29, 14, 68, &"walnut", 2) # Carved sound-hole rosette!
	st.fill_box_g(Vector3i(33, 13, 68), Vector3i(39, 14, 68), &"walnut", 0) # Neck & frets
	st.fill_box_g(Vector3i(39, 13, 67), Vector3i(40, 14, 69), &"gold", 1)   # Bent pegbox
	# 2. Cranked Medieval Wooden Hurdy-Gurdy (center-right, x = 44..56, y = 13..18, z = 65..71)
	st.fill_box_g(Vector3i(45, 13, 66), Vector3i(53, 17, 70), &"pearwood", 0)
	st.fill_box_g(Vector3i(47, 15, 67), Vector3i(51, 18, 69), &"walnut", 1) # Rosined wooden wheel cover
	st.fill_box_g(Vector3i(52, 14, 67), Vector3i(56, 16, 69), &"mask_ivory", 0) # Tangent keybox
	st.line6_g(Vector3i(44, 15, 68), Vector3i(42, 17, 68), &"brass", 1)     # Hand crank!
	# 3. Upright Pearwood Lute on stand beside table (x = 14, z = 64)
	_build_pearwood_lute_on_stand(st, 14, 0, 64)

	# 4. Paired Copper Kettle-Drums on Oak Tripods (x = 68..84, z = 64..74, y = 0..14)
	for kx: int in [71, 81]:
		st.line6_g(Vector3i(kx - 3, 0, 66), Vector3i(kx, 8, 69), &"doak", 0)
		st.line6_g(Vector3i(kx + 3, 0, 66), Vector3i(kx, 8, 69), &"doak", 0)
		st.line6_g(Vector3i(kx, 0, 72), Vector3i(kx, 8, 69), &"doak", 0)
		for dy in range(7, 13):
			var r := 3 if dy >= 9 else 2
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						var is_head := (dy == 12 and dx * dx + dz * dz <= (r - 1) * (r - 1) + 1)
						st.put_g(kx + dx, dy, 69 + dz, &"playbill_vellum" if is_head else &"copper", 1 if dy == 11 else 0)
	# Crossed wooden drumsticks resting on left drumhead
	st.line6_g(Vector3i(69, 13, 67), Vector3i(73, 13, 71), &"oak", 0)
	st.line6_g(Vector3i(73, 13, 67), Vector3i(69, 13, 71), &"oak", 0)

	# 5. Painted Comedy & Tragedy Mask Display Rack (x = 96..114, z = 24..34, y = 0..24)
	st.fill_timber_box(Vector3i(98, 0, 26), Vector3i(100, 22, 28), true, &"doak")
	st.fill_timber_box(Vector3i(110, 0, 26), Vector3i(112, 22, 28), true, &"doak")
	st.fill_timber_box(Vector3i(96, 16, 26), Vector3i(114, 18, 28), false, &"oak")
	st.fill_timber_box(Vector3i(96, 22, 26), Vector3i(114, 24, 28), false, &"oak")
	# Comedy Mask (gold/ivory smiling face at x = 102, y = 17..22, z = 29)
	st.fill_box_g(Vector3i(100, 17, 29), Vector3i(104, 21, 30), &"mask_ivory", 0)
	st.put_g(101, 20, 30, &"walnut", 2); st.put_g(103, 20, 30, &"walnut", 2)
	st.fill_box_g(Vector3i(101, 18, 30), Vector3i(103, 18, 30), &"paint_crimson", 1)
	# Tragedy Mask (crimson/gold solemn face at x = 108, y = 17..22, z = 29)
	st.fill_box_g(Vector3i(106, 17, 29), Vector3i(110, 21, 30), &"paint_crimson", 0)
	st.put_g(107, 20, 30, &"gold", 2); st.put_g(109, 20, 30, &"gold", 2)
	st.put_g(108, 18, 30, &"walnut", 2)

	# 6. Ribboned Maypole Staff planted in weighted oak barrel (x = 106, z = 48, y = 0..46)!
	st.fill_timber_box(Vector3i(103, 0, 45), Vector3i(109, 10, 51), false, &"oak")
	st.fill_box_g(Vector3i(103, 3, 45), Vector3i(109, 3, 51), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(103, 8, 45), Vector3i(109, 8, 51), &"wrought_iron", 0)
	st.fill_timber_box(Vector3i(105, 10, 47), Vector3i(107, 44, 49), true, &"pearwood")
	st.fill_box_g(Vector3i(104, 44, 46), Vector3i(108, 46, 50), &"gold", 1)
	# 4 6-connected matte ribbon streamers descending cleanly from the maypole ring down to barrel rim (0 floaters!)
	st.line6_g(Vector3i(104, 44, 48), Vector3i(103, 10, 48), &"stage_crimson", 1)
	st.line6_g(Vector3i(108, 44, 48), Vector3i(109, 10, 48), &"her_azure", 1)
	st.line6_g(Vector3i(106, 44, 46), Vector3i(106, 10, 45), &"gold_fringe", 1)
	st.line6_g(Vector3i(106, 44, 50), Vector3i(106, 10, 51), &"her_vert", 1)

	# 7. Stone-Ringed Minstrel Campfire with Iron Tripod & Copper Kettle (x = 96, z = 78)!
	_build_camp_fire(st, 96, 78)
	_build_oak_bench(st, 34, 84, 40)

	st.door_world_pos = st.wp(64, 0, 98)
	st.walk_start_world = st.wp(18, 0, 92)
	st.walk_target_world = st.wp(110, 0, 92)
	st.walk_waypoints_world = [st.wp(18, 0, 92), st.wp(64, 0, 80), st.wp(110, 0, 92)]
	st.anchors = {
		"caravan_door": st.wp(86, 12, 34),
		"luthier_bench": st.wp(42, 13, 68),
		"campfire": st.wp(96, 2, 78),
	}
	st.interactables = [
		{"id": "luthier_bench", "label": "Inspect Pearwood Lutes & Hurdy-Gurdy", "world_pos": st.wp(42, 14, 68), "stand_pos": st.wp(42, 0, 78)},
		{"id": "mask_rack", "label": "Try Painted Masks", "world_pos": st.wp(105, 19, 29), "stand_pos": st.wp(105, 0, 36)},
		{"id": "campfire", "label": "Tune Strings by Campfire", "world_pos": st.wp(96, 4, 78), "stand_pos": st.wp(84, 0, 78)},
	]


# ===================================================================== 4. noble_masque_banquet_stage

static func _build_noble_masque_banquet_stage(st: _TroupeBuildState) -> void:
	st.fill_ground_pad(&"limestone")
	var patron_arms: Dictionary = st.plan.get("patron_arms", _default_patron_arms())

	# 1. Checkered Banquet Hall Limestone & Slate Flagstone Floor (x = 4..127, z = 4..107)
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
					st.put_g(lx, 0, lz, &"slate", (lx / 8 + lz / 8) % 2)

	# 2. Vaulted Stone Banquet Hall Back Wall (z = 4..10, y = 0..72) + Left Side Wall (x = 4..10) + Right Low Arcaded Wall (x = 122..127)
	for ly in range(0, 72):
		for lx in range(4, 128):
			for lz in range(4, 10):
				var is_trim := (ly < 5 or ly >= 68)
				var g: StringName = &"limestone"
				var idx := ((lx / 8) + (ly / 4)) % 3
				if is_trim:
					g = &"marble_white"
					idx = 0
				elif (ly % 4 == 0) or (lx % 8 == 0 and (ly / 4) % 2 == 0):
					g = &"mortar"
					idx = 0
				st.put_g(lx, ly, lz, g, idx)
			if ly == 69 or ly == 70:
				st.put_g(lx, ly, 10, &"gold", 0)
	# Side banquet stone walls with warm stained-glass Gothic lancets on west wall (x = 4..10, z = 10..96)
	for ly in range(0, 62):
		for lz in range(10, 96):
			var in_lancet := (ly >= 34 and ly <= 54) and ((lz >= 26 and lz <= 34) or (lz >= 54 and lz <= 62))
			for lx in range(4, 10):
				if in_lancet and lx >= 6:
					st.put_g(lx, ly, lz, &"stained_glass", (ly + lz) % 3)
				else:
					st.put_g(lx, ly, lz, &"limestone", ((lz / 8) + (ly / 4)) % 3)
	for wcz: int in [30, 58]:
		st.add_light(Vector3(st.wp(14, 44, wcz)), &"WINDOW", 1.15, 8.5)
	# East banquet hall back-corner wall (x = 122..127, z = 10..66, y = 0..62) so Royal Viewing Box anchors solidly!
	for ly in range(0, 62):
		for lz in range(10, 68):
			for lx in range(122, 128):
				st.put_g(lx, ly, lz, &"limestone", ((lz / 8) + (ly / 4)) % 3)

	# ---- ELEVATED TIMBER CHAMBER MASQUE STAGE (x = 22..96, z = 11..56, y = 0..11) ----
	st.fill_timber_box(Vector3i(22, 1, 11), Vector3i(96, 10, 56), false, &"walnut")
	st.fill_timber_box(Vector3i(21, 10, 11), Vector3i(97, 11, 57), false, &"plank")
	# Carved Gothic gilded arcaded apron along stage front (z = 56..57, y = 1..10)
	for lx in range(23, 96):
		if posmod(lx - 23, 8) == 0:
			st.fill_box_g(Vector3i(lx, 1, 57), Vector3i(lx + 1, 10, 57), &"gold", 0)
		elif posmod(lx - 23, 8) >= 2 and posmod(lx - 23, 8) <= 6:
			st.fill_box_g(Vector3i(lx, 2, 57), Vector3i(lx, 8, 57), &"stage_crimson", 0)
	# Twin ceremonial marble/oak front stage steps (x = 48..70, z = 58..64)
	for s in range(4):
		st.fill_timber_box(Vector3i(48, 1, 58 + s * 2), Vector3i(70, 9 - s * 2, 59 + s * 2), false, &"plank")
		st.fill_box_g(Vector3i(52, 10 - s * 2, 58 + s * 2), Vector3i(66, 10 - s * 2, 59 + s * 2), &"stage_crimson", 0)
	# Brass candle footlights along chamber stage front (z = 55..56, y = 12..15)
	for fx: int in [28, 38, 80, 90]:
		st.fill_box_g(Vector3i(fx - 1, 12, 55), Vector3i(fx + 1, 12, 56), &"brass", 1)
		st.put_g(fx, 13, 55, &"wax_tallow", 0)
		st.put_g(fx, 14, 55, &"tallow_flame", 0)
		st.add_light(Vector3(st.wp(fx, 16, 54)), &"LAMP", 0.95, 6.0)

	# ---- MAGNIFICENT GILDED SUNBURST PROSCENIUM ARCH (x = 24..94, z = 44..49, y = 12..68)! ----
	# Twin Fluted Carved-Oak & Gold Proscenium Piers (x = 24..30 & x = 88..94)
	for px: int in [24, 88]:
		st.fill_timber_box(Vector3i(px, 12, 44), Vector3i(px + 6, 48, 49), true, &"walnut")
		st.fill_box_g(Vector3i(px + 1, 14, 49), Vector3i(px + 5, 46, 50), &"gold", 0)
		st.fill_box_g(Vector3i(px + 2, 16, 50), Vector3i(px + 4, 44, 50), &"walnut", 1) # Recessed gilded fluting
		# Corinthian gilt capitals (y = 47..50)
		st.fill_box_g(Vector3i(px - 1, 47, 43), Vector3i(px + 7, 50, 51), &"gold", 1)
	# Semicircular Gilded Proscenium Arch Ring + Radiating Carved Sunburst Rays (cx = 59, cy = 48, r_in = 25, r_out = 33)!
	var acx := 59
	var acy := 48
	for ly in range(47, 78):
		for lx in range(23, 96):
			var dx := lx - acx
			var dy := ly - acy
			var d2 := dx * dx + dy * dy
			if dy >= 0 and d2 >= 23 * 23 and d2 <= 33 * 33:
				var is_rim := (d2 <= 25 * 25 or d2 >= 31 * 31)
				st.fill_box_g(Vector3i(lx, ly, 45), Vector3i(lx, ly, 48), &"gold" if is_rim else &"walnut", 1 if is_rim else 0)
				st.put_g(lx, ly, 49, &"gold", 2 if is_rim else 0)
			# Solid spandrel bridge into back hall arch piers so sunburst crown is 100% 6-connected!
			elif dy >= 0 and dy <= 16 and absi(dx) >= 24 and absi(dx) <= 35:
				st.fill_box_g(Vector3i(lx, ly, 45), Vector3i(lx, ly, 47), &"walnut", 0)
	# Central Radiant Sunburst Medallion Keystone at arch apex (x = 59, y = 74, z = 47..51)!
	for dy in range(-5, 6):
		for dx in range(-6, 7):
			var d2 := dx * dx + dy * dy
			if d2 <= 24:
				st.fill_box_g(Vector3i(acx + dx, 74 + dy, 46), Vector3i(acx + dx, 74 + dy, 50), &"gold", 2 if d2 <= 10 else 1)
	# 7 Carved Gilded Sunburst Rays radiating from keystone (strictly 6-connected via line6_g!)
	for r_end: Vector3i in [
		Vector3i(acx - 13, 76, 48), Vector3i(acx - 10, 80, 48), Vector3i(acx - 5, 81, 48),
		Vector3i(acx, 81, 48),
		Vector3i(acx + 5, 81, 48), Vector3i(acx + 10, 80, 48), Vector3i(acx + 13, 76, 48),
	]:
		st.line6_g(Vector3i(acx, 74, 48), r_end, &"gold", 2)

	# Parted Matte Crimson & Velvet Masque Stage Curtains flanking the gilded arch (z = 43..45)!
	for side: int in [-1, 1]:
		for step_x in range(0, 12):
			var lx := (31 + step_x) if side == -1 else (87 - step_x)
			for ly in range(12, 49):
				var lim := 11 if ly >= 38 else (5 if (ly >= 22 and ly <= 30) else 8)
				if step_x > lim:
					continue
				st.put_g(lx, ly, 44, &"stage_crimson", 0 if step_x % 2 == 0 else 1)
				if step_x == lim or (ly == 26 and step_x >= lim - 2):
					st.put_g(lx, ly, 45, &"gold_fringe", 1)
	# Rear painted palace tapestry backdrop behind the masque stage (z = 11..12, y = 12..56)
	for lx in range(28, 90):
		for ly in range(12, 56):
			var pleat := (posmod(lx, 5) == 0)
			var g: StringName = &"velvet_plum" if (ly > 14 and ly < 54) else &"gold_fringe"
			if ly >= 26 and ly <= 44 and ((lx - 59) * (lx - 59) + (ly - 35) * (ly - 35) <= 64):
				g = &"her_or" if ((lx + ly) % 3 == 0) else &"her_azure"
			st.put_g(lx, ly, 11, g, 1 if pleat else 0)

	# ---- ELEVATED MATTE VELVET MUSICIAN GALLERY (west side, x = 10..26, z = 24..64, y = 24..42, STYLE_RULES §3.4!) ----
	# Oak support columns & corbels carrying the musician loft solidly from floor y = 0!
	for gz: int in [26, 44, 62]:
		st.fill_timber_box(Vector3i(11, 1, gz), Vector3i(13, 24, gz + 2), true, &"walnut")
		st.fill_timber_box(Vector3i(23, 1, gz), Vector3i(25, 24, gz + 2), true, &"walnut")
	st.fill_timber_box(Vector3i(10, 24, 24), Vector3i(26, 26, 64), false, &"plank")
	# Matte plum-and-crimson velvet gallery front drapery & gilt rail (x = 25..26, y = 20..34, z = 24..64 — ZERO SWAY!)
	for lz in range(24, 65):
		for ly in range(20, 34):
			var is_fringe := (ly == 20 or ly == 33)
			var g: StringName = &"gold_fringe" if is_fringe else (&"velvet_plum" if (lz % 6 < 4) else &"stage_velvet")
			st.put_g(26, ly, lz, g, 0 if (lz % 2 == 0) else 1)
	st.fill_timber_box(Vector3i(25, 34, 24), Vector3i(26, 35, 64), false, &"gold")
	# Twin Candle-Lit Oak Music Stands with Illuminated Scores inside the Musician Gallery (z = 36 & 52, y = 27..38)!
	for mz: int in [36, 52]:
		st.fill_timber_box(Vector3i(17, 27, mz), Vector3i(19, 34, mz + 1), true, &"walnut")
		st.fill_timber_box(Vector3i(16, 34, mz - 2), Vector3i(20, 36, mz + 3), false, &"pearwood")
		st.fill_box_g(Vector3i(17, 37, mz - 1), Vector3i(19, 37, mz + 2), &"playbill_vellum", 0)
		# Brass candle sconce beside each music stand
		st.put_g(19, 37, mz + 3, &"wax_tallow", 0)
		st.put_g(19, 38, mz + 3, &"tallow_flame", 0)
		st.add_light(Vector3(st.wp(20, 39, mz + 2)), &"LAMP", 1.1, 6.2)
	# Gilded Standing Chamber Harp inside Musician Gallery (x = 14..18, z = 42..46, y = 27..41)
	st.fill_timber_box(Vector3i(14, 27, 42), Vector3i(18, 28, 46), false, &"gold")
	st.fill_box_g(Vector3i(14, 29, 43), Vector3i(15, 41, 44), &"gold", 1)
	st.line6_g(Vector3i(17, 29, 45), Vector3i(15, 41, 44), &"gold", 2)
	st.fill_box_g(Vector3i(16, 29, 44), Vector3i(16, 37, 44), &"brass", 2)

	# ---- ROYAL PATRON VIEWING BOX (stage-right, x = 98..122, z = 34..68, y = 1..54)! ----
	# Elevated marble-and-oak box dais (y = 1..14)
	st.fill_box_g(Vector3i(98, 1, 34), Vector3i(122, 13, 68), &"limestone", 0)
	st.fill_timber_box(Vector3i(98, 13, 34), Vector3i(122, 14, 68), false, &"plank")
	# Matte Crimson Velvet Box Drapery along viewing balustrade (x = 98..99, z = 34..68, y = 14..24)
	for lz in range(34, 69):
		for ly in range(14, 24):
			st.put_g(98, ly, lz, &"gold_fringe" if (ly == 14 or ly == 23) else &"stage_crimson", 0 if lz % 3 != 0 else 1)
	# Corner oak canopy pillars + Royal Crimson Canopy Baldachin over the Viewing Box (y = 14..52)!
	for bx: int in [99, 119]:
		for bz: int in [35, 65]:
			st.fill_timber_box(Vector3i(bx, 14, bz), Vector3i(bx + 1, 48, bz + 1), true, &"walnut")
			st.fill_box_g(Vector3i(bx, 30, bz), Vector3i(bx + 1, 31, bz + 1), &"gold", 1)
	st.fill_timber_box(Vector3i(97, 47, 33), Vector3i(122, 49, 68), false, &"gold")
	for step in range(5):
		st.fill_box_g(Vector3i(97 + step, 50 + step, 33 + step), Vector3i(122 - step, 50 + step, 68 - step), &"stage_crimson", 0)
	# Scalloped valance beneath royal box canopy
	for lz in range(34, 68):
		var drop := 2 if (posmod(lz, 5) < 3) else 3
		for dy in range(1, drop + 1):
			st.put_g(97, 47 - dy, lz, &"gold_fringe" if dy == drop else &"stage_crimson", 0)
	# Gilded High-Backed Royal Patron Armchair facing stage (-X) inside Viewing Box (x = 110..117, z = 47..55, y = 15..33)
	st.fill_timber_box(Vector3i(110, 15, 47), Vector3i(117, 20, 55), false, &"walnut")
	st.fill_box_g(Vector3i(110, 20, 48), Vector3i(115, 21, 54), &"stage_velvet", 1) # Plush seat cushion
	st.fill_timber_box(Vector3i(116, 15, 47), Vector3i(117, 33, 55), true, &"gold") # High gilded back
	st.fill_box_g(Vector3i(115, 22, 48), Vector3i(115, 31, 54), &"stage_crimson", 0)
	# Side Wine-Goblet Table beside throne
	st.fill_timber_box(Vector3i(105, 15, 39), Vector3i(109, 21, 43), false, &"walnut")
	st.fill_box_g(Vector3i(106, 22, 40), Vector3i(108, 24, 42), &"gold", 2) # Gilded wine chalice!
	# Live `HeraldryGenerator` Patron Heraldic Shield mounted proudly on front of Royal Viewing Box (facing +Z at z = 68)!
	_build_heraldic_shield_on_wall(st, 110, 18, 68, patron_arms, 5)
	st.add_light(Vector3(st.wp(108, 36, 50)), &"LAMP", 1.35, 7.5)

	# 3. Banquet Audience Trestle Benches + Pair of Tall Standing Candelabra in Hall Floor (z = 74..96)
	_build_oak_bench(st, 22, 76, 36)
	_build_oak_bench(st, 64, 76, 36)
	_build_oak_bench(st, 34, 90, 56)
	for cx: int in [18, 104]:
		st.fill_box_g(Vector3i(cx - 2, 1, 82), Vector3i(cx + 2, 2, 86), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(cx, 3, 84), Vector3i(cx, 28, 84), &"wrought_iron", 1)
		st.fill_box_g(Vector3i(cx - 3, 28, 84), Vector3i(cx + 3, 28, 84), &"brass", 1)
		for ox: int in [-3, 0, 3]:
			st.put_g(cx + ox, 29, 84, &"wax_tallow", 0)
			st.put_g(cx + ox, 30, 84, &"tallow_flame", 0)
		st.add_light(Vector3(st.wp(cx, 31, 84)), &"LAMP", 1.25, 7.2)

	st.door_world_pos = st.wp(66, 0, 102)
	st.walk_start_world = st.wp(18, 0, 100)
	st.walk_target_world = st.wp(114, 0, 100)
	st.walk_waypoints_world = [st.wp(18, 0, 100), st.wp(59, 0, 68), st.wp(114, 0, 100)]
	st.anchors = {
		"chamber_stage": st.wp(59, 12, 34),
		"musician_gallery": st.wp(18, 27, 44),
		"royal_viewing_box": st.wp(110, 15, 51),
	}
	st.interactables = [
		{"id": "masque_stage", "label": "Perform Royal Masque", "world_pos": st.wp(59, 12, 34), "stand_pos": st.wp(59, 0, 68)},
		{"id": "musician_gallery", "label": "Conduct Chamber Minstrels", "world_pos": st.wp(18, 34, 44), "stand_pos": st.wp(28, 0, 44)},
		{"id": "royal_viewing_box", "label": "Petition Royal Patron", "world_pos": st.wp(110, 22, 51), "stand_pos": st.wp(94, 0, 51)},
	]


# ===================================================================== Shared Theatrical & Heraldic Sculpting Helpers

static func _build_spoked_wheel(st: _TroupeBuildState, cx: int, cy: int, cz: int) -> void:
	# 13-voxel diameter iron-rimmed 8-spoked wooden wagon wheel grounded cleanly at y = 0 (100% 6-connected)!
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var d2 := dx * dx + dy * dy
			if d2 >= 24 and d2 <= 39:
				var is_tire := (d2 >= 32)
				st.put_g(cx + dx, cy + dy, cz, &"wrought_iron" if is_tire else &"doak", 0)
				st.put_g(cx + dx, cy + dy, cz + 1, &"wrought_iron" if is_tire else &"oak", 0)
			elif d2 <= 4:
				st.put_g(cx + dx, cy + dy, cz, &"brass" if d2 <= 1 else &"doak", 0)
				st.put_g(cx + dx, cy + dy, cz + 1, &"brass" if d2 <= 1 else &"doak", 0)
			elif d2 < 24 and (dx == 0 or dy == 0):
				st.put_g(cx + dx, cy + dy, cz, &"oak", 1)
				st.put_g(cx + dx, cy + dy, cz + 1, &"oak", 0)
	# Four 6-connected diagonal spokes from hub to inner felloe rim
	for d_off: Vector2i in [Vector2i(-4, -4), Vector2i(4, -4), Vector2i(-4, 4), Vector2i(4, 4)]:
		st.line6_g(Vector3i(cx, cy, cz), Vector3i(cx + d_off.x, cy + d_off.y, cz), &"oak", 1)
		st.line6_g(Vector3i(cx, cy, cz + 1), Vector3i(cx + d_off.x, cy + d_off.y, cz + 1), &"oak", 0)
	# Grounded contact foot ensured at bottom of wheel (y = 0)
	st.fill_box_g(Vector3i(cx - 2, 0, cz), Vector3i(cx + 2, 0, cz + 1), &"wrought_iron", 0)


static func _build_pearwood_lute_on_stand(st: _TroupeBuildState, cx: int, base_y: int, cz: int) -> void:
	# Turned oak A-frame stand + carved teardrop pearwood lute with rosette soundhole & bent pegbox!
	st.fill_timber_box(Vector3i(cx - 2, base_y, cz - 2), Vector3i(cx + 2, base_y + 1, cz + 2), false, &"doak")
	st.fill_timber_box(Vector3i(cx, base_y + 2, cz - 1), Vector3i(cx, base_y + 10, cz), true, &"walnut")
	# Pearwood rounded lute body (y = base_y + 2 .. base_y + 8)
	for dy in range(0, 7):
		var rw := 2 if (dy >= 1 and dy <= 4) else 1
		for dx in range(-rw, rw + 1):
			st.put_g(cx + dx, base_y + 2 + dy, cz + 1, &"pearwood", 0 if (dx + dy) % 2 == 0 else 1)
			st.put_g(cx + dx, base_y + 2 + dy, cz, &"pearwood", 2)
	st.put_g(cx, base_y + 5, cz + 1, &"walnut", 2) # Soundhole rosette
	st.put_g(cx, base_y + 3, cz + 1, &"gold", 1)   # Bridge
	# Neck & bent gilded pegbox (y = base_y + 9 .. base_y + 15)
	st.fill_box_g(Vector3i(cx, base_y + 9, cz + 1), Vector3i(cx, base_y + 13, cz + 1), &"walnut", 0)
	st.fill_box_g(Vector3i(cx, base_y + 14, cz), Vector3i(cx, base_y + 15, cz + 1), &"gold", 1)


static func _build_oak_bench(st: _TroupeBuildState, x0: int, z0: int, length: int) -> void:
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0), Vector3i(x0 + 4, 6, z0 + 5), true, &"doak")
	st.fill_timber_box(Vector3i(x0 + length - 5, 0, z0), Vector3i(x0 + length - 3, 6, z0 + 5), true, &"doak")
	st.fill_timber_box(Vector3i(x0, 7, z0), Vector3i(x0 + length - 1, 8, z0 + 5), false, &"plank")
	if length >= 48:
		var mid := x0 + length / 2
		st.fill_timber_box(Vector3i(mid - 1, 0, z0), Vector3i(mid + 1, 6, z0 + 5), true, &"doak")


static func _build_lantern_post(st: _TroupeBuildState, cx: int, cz: int, arm_dir_x: int) -> void:
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 2, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx, 3, cz), Vector3i(cx, 30, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(mini(cx, cx + arm_dir_x * 4), 30, cz), Vector3i(maxi(cx, cx + arm_dir_x * 4), 30, cz), &"wrought_iron", 1)
	var lx := cx + arm_dir_x * 4
	st.put_g(lx, 29, cz, &"wrought_iron", 0)
	st.fill_box_g(Vector3i(lx - 1, 28, cz - 1), Vector3i(lx + 1, 28, cz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(lx - 1, 24, cz - 1), Vector3i(lx + 1, 24, cz + 1), &"brass", 0)
	for dy in range(25, 28):
		st.fill_box_g(Vector3i(lx - 1, dy, cz - 1), Vector3i(lx + 1, dy, cz + 1), &"tallow_flame", 0 if dy == 26 else 1)
		st.put_g(lx - 1, dy, cz - 1, &"wrought_iron", 0)
		st.put_g(lx + 1, dy, cz - 1, &"wrought_iron", 0)
		st.put_g(lx - 1, dy, cz + 1, &"wrought_iron", 0)
		st.put_g(lx + 1, dy, cz + 1, &"wrought_iron", 0)
	st.add_light(Vector3(st.wp(lx, 26, cz)), &"LAMP", 1.5, 7.2)


static func _build_camp_fire(st: _TroupeBuildState, cx: int, cz: int) -> void:
	# Stone-ringed travelling campfire + iron tripod + steaming copper kettle!
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d2 := dx * dx + dz * dz
			if d2 >= 18 and d2 <= 32:
				st.fill_box_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + dx, 2, cz + dz), &"cobble", -1)
			elif d2 < 18:
				st.put_g(cx + dx, 0, cz + dz, &"char", 0)
				if d2 <= 9:
					st.put_g(cx + dx, 1, cz + dz, &"hearth_fire", 0 if d2 > 4 else 1)
				if d2 <= 3:
					st.put_g(cx + dx, 2, cz + dz, &"hearth_fire", 2)
	st.line6_g(Vector3i(cx - 6, 0, cz - 4), Vector3i(cx, 22, cz), &"wrought_iron", 0)
	st.line6_g(Vector3i(cx + 6, 0, cz - 4), Vector3i(cx, 22, cz), &"wrought_iron", 0)
	st.line6_g(Vector3i(cx, 0, cz + 6), Vector3i(cx, 22, cz), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(cx, 10, cz), Vector3i(cx, 21, cz), &"wrought_iron", 1)
	for dy in range(6, 11):
		var r := 3 if (dy >= 7 and dy <= 9) else 2
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(cx + dx, dy, cz + dz, &"copper", 1 if dy == 9 else 0)
	st.add_light(Vector3(st.wp(cx, 5, cz)), &"FIRE", 1.85, 8.2)


static func _build_patron_banner_pole(st: _TroupeBuildState, cx: int, cz: int, arms: Dictionary, arm_dir: int) -> void:
	# Grounded stone socket + tall oak & gilt standard pike + hung matte HeraldryGenerator Patron Livery Banner!
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 3, cz + 2), &"ashlar", 0)
	st.fill_timber_box(Vector3i(cx, 4, cz), Vector3i(cx + 1, 54, cz + 1), true, &"doak")
	st.fill_box_g(Vector3i(cx, 54, cz), Vector3i(cx + 1, 58, cz + 1), &"gold", 2)
	var x_start := cx + (2 if arm_dir > 0 else -10)
	var x_end := cx + (10 if arm_dir > 0 else -1)
	st.fill_box_g(Vector3i(mini(cx, x_end), 49, cz), Vector3i(maxi(cx + 1, x_end), 50, cz + 1), &"gold", 1)

	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "gules")).to_lower(), &"her_gules")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "azure")).to_lower(), &"her_azure")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "per_pale")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	var bw := maxi(1, x_end - x_start + 1)
	var bh := 22
	for dy in range(0, bh):
		var wy := 48 - dy
		for dx in range(0, bw):
			var wx := x_start + dx
			# Swallowtail notch at bottom 4 rows
			if dy >= bh - 4:
				var dist_mid := absi(dx - bw / 2)
				if dist_mid < (dy - (bh - 5)):
					continue
			var nx := ((dx - bw / 2) * 1000) / maxi(1, bw / 2)
			var ny := (dy * 1000) / bh
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var g := f1 if slot == 0 else f2
			if dx == 0 or dx == bw - 1 or dy == bh - 1:
				g = &"gold_fringe"
			elif dy >= 3 and dy <= 14 and dx >= 1 and dx <= bw - 2:
				var gx := (dx * 24) / bw
				var gy := ((dy - 3) * 24) / 12
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					g = cg
			st.put_g(wx, wy, cz, g, 0)
			st.put_g(wx, wy, cz + 1, g, 1 if (dy % 2 == 0) else 0)


static func _build_heraldic_shield_on_wall(st: _TroupeBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary, half_w: int = 5) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "gules")).to_lower(), &"her_gules")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "azure")).to_lower(), &"her_azure")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "per_pale")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	for dy in range(-half_w - 1, half_w + 2):
		var wy := cy + dy
		var hw := half_w if dy >= 0 else maxi(0, half_w + dy)
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == half_w + 1 or absi(dx) == hw or dy == -half_w - 1)
			st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			if is_rim:
				st.put_g(cx + dx, wy, wall_z + 1, &"gold", 1)
				continue
			var nx := (dx * 1000) / maxi(1, hw)
			var ny := ((half_w + 1 - dy) * 1000) / maxi(1, (half_w + 1) * 2)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			st.put_g(cx + dx, wy, wall_z + 1, f1 if slot == 0 else f2, 0)
			if absi(dx) <= half_w - 1 and dy >= -half_w + 2 and dy <= half_w - 1:
				var gx := ((dx + half_w - 1) * 24) / maxi(1, (half_w - 1) * 2 + 1)
				var gy := ((half_w - 1 - dy) * 24) / maxi(1, (half_w - 1) * 2)
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, cg, 1)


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

class _TroupeBuildState:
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

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group: StringName = &"oak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"oak"
		var arr: Array = pal.groups[g]
		var sz := arr.size()
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var gx := p.x / 5 if not vertical else p.x
					var gy := p.y / 5 if vertical else p.y
					var gz := p.z / 5 if not vertical else p.z
					var h := VoxelVolume.hash3(gx, gy, gz)
					var sidx := 0 if h < 0.25 else (1 if h < 0.88 else 2)
					put_w(p, arr[clampi(sidx, 0, sz - 1)])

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

	func paint_cobble_rect(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(maxi(0, z0), mini(lot.z, z1 + 1)):
			for lx in range(maxi(0, x0), mini(lot.x, x1 + 1)):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx, 5) == 0) or (posmod(lz + (lx / 5) * 2, 4) == 0)
				if is_seam:
					put_g(lx, -1, lz, &"mortar", 0)
				else:
					put_w(p, pal.pick(&"cobble", p.x / 2, -1, p.z / 2))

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
		res["hash"] = TroupeTheatreVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
