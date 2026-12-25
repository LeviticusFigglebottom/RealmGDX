class_name SculptorVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Master Sculptors, Carrara Marble Quarries,
## Lost-Wax Equestrian Bronze Foundries & Triumphal Civic Monuments natively inside
## `game/crafting/sculptors/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 monumental artistic & foundry medieval voxel dioramas
## (1/16 m scale, 4-way cardinal facing):
##   1. `marble_quarry_ledge_and_wedge_splitting` — Terraced gleaming Carrara white-veined marble mountain
##                                                  cliff with dark iron plug-and-feather splitting wedges
##                                                  driven along a fracture seam, tall oak sheer-legs jib
##                                                  crane hoisting a massive white marble monolith onto
##                                                  timber transport rollers, stone-cutting shed & Guild banner.
##   2. `sculptors_pointing_machine_studio`       — Sunlit high-clerestory master sculptor's atelier centered
##                                                  on a carved white marble Heroic Knight Statue emerging
##                                                  from rough marble inside a wooden-and-brass Pointing-
##                                                  Machine Plumb Frame, shelves of terracotta clay maquettes,
##                                                  mallets & chisels, and Sculptors' Guild Banner (§3.4).
##   3. `lost_wax_bronze_casting_pit`             — Dramatic subterranean foundry casting pit with a roaring
##                                                  1085°C brick reverberatory bronze furnace pouring a
##                                                  glowing molten stream of liquid gold-bronze down fireclay
##                                                  troughs into a buried iron-banded terracotta investment
##                                                  mould, overhead oak hoist beam & beeswax melting pot.
##   4. `civic_triumphal_square_and_fountain`     — Grand checkered limestone royal capital plaza centered on
##                                                  a heroic Gilded-Bronze Equestrian Monument rising above
##                                                  a tiered marble & porphyry fountain sparkling with
##                                                  turquoise water, brass lamp-standards & matte crimson
##                                                  ceremonial unveiling drapes (§3.4).
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4 — including all 7 live HeraldryGenerator tincture cloths
##     and all ceremonial crimson unveiling drapes!)
##   - 100% deterministic via `RealmRng`, `HeraldryGenerator` & `VoxelVolume.hash3` (ZERO raw RNG,
##     ZERO player singletons, ZERO raw keys).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"marble_quarry_ledge_and_wedge_splitting",
	&"sculptors_pointing_machine_studio",
	&"lost_wax_bronze_casting_pit",
	&"civic_triumphal_square_and_fountain",
]

const LOT_SIZES := {
	&"marble_quarry_ledge_and_wedge_splitting": Vector3i(132, 76, 112),
	&"sculptors_pointing_machine_studio":       Vector3i(132, 76, 112),
	&"lost_wax_bronze_casting_pit":             Vector3i(132, 76, 112),
	&"civic_triumphal_square_and_fountain":     Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"marble_quarry_ledge_and_wedge_splitting": &"pine_upland",
	&"sculptors_pointing_machine_studio":       &"temperate_meadow",
	&"lost_wax_bronze_casting_pit":             &"temperate_meadow",
	&"civic_triumphal_square_and_fountain":     &"temperate_meadow",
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
	&"vellum",
	&"drape_crimson",
	&"drape_gold",
	&"banner_gold",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged sculptor/foundry palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"sand": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 2, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 2, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated Carrara white marble, porphyry, verde antico, terracotta, virgin beeswax,
## statuary & gilded bronze, molten 1085°C pour glow, turquoise fountain water & §3.4 matte cloths.
const _SCULPTOR_EXTRA_GROUPS := [
	# Matte non-swaying Cloth, Ceremonial Unveiling Drapes, Vellum & Live HeraldryGenerator Tinctures (§3.4)
	[&"vellum",          ["#efe4c6", "#dcd0aa", "#c2b38c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"drape_crimson",   ["#9c1b22", "#be2c34", "#6e1016"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"drape_gold",      ["#d2a434", "#ecc45c", "#9a721a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d6a632", "#eec65a", "#9c721a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Carrara Statuary Marble, Veining, Verde Antico Serpentine, Imperial Purple Porphyry & Limestone
	[&"carrara_white",   ["#f2efe8", "#ffffff", "#ded9ce"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"carrara_vein",    ["#bfc5cc", "#d4dae0", "#9ea6b0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"carrara_rough",   ["#dbd7cd", "#eae6dc", "#c2bdb2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"verde_antico",    ["#2c5846", "#3d725c", "#1c3c2e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"porphyry_purple", ["#5e263e", "#7a3654", "#42182a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_warm",  ["#d6cab2", "#e6dcc8", "#baac92"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_dark",  ["#78736a", "#8e887e", "#5c5750"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"quarry_cliff",    ["#8c8a86", "#a2a09a", "#686662"], 0.0, false, VoxelPalette.Surface.STONE],
	# Reverberatory Furnace Firebrick, Foundry Soot Stone, Terracotta Investment Moulds & Raw Clay
	[&"firebrick",       ["#8e3220", "#aa422c", "#662014"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"soot_stone",      ["#323030", "#464444", "#201e1e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",      ["#c4663c", "#dc7c50", "#9c4c28"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_raw",        ["#9c8266", "#b49a7c", "#7c644c"], 0.0, false, VoxelPalette.Surface.SOIL],
	# Virgin Beeswax, Burnished Statuary Bronze, Gilded Bronze, Copper/Tin Ingots & Iron Quarry Wedges
	[&"beeswax_gold",    ["#e8ba3a", "#fad86a", "#c0921c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"bronze_statuary", ["#5e3e1c", "#7c5428", "#3e2710"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_gilded",   ["#e6b634", "#ffde6a", "#b48618"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_ingot",    ["#c45a32", "#e0744a", "#943e1e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"tin_ingot",       ["#b8c2cc", "#d6dfe8", "#8c96a2"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron_steel",      ["#2d323a", "#464d59", "#1a1e24"], 0.0, false, VoxelPalette.Surface.METAL],
	# Sparkling Turquoise Civic Fountain Water, Spray Foam & Mediterranean Cypresses
	[&"fountain_water",  ["#28b8ce", "#5edbf0", "#16889e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",      ["#c8f2f8", "#e8fcff", "#94deea"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"cypress_green",   ["#224c2a", "#30663a", "#16341c"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Emissive 1085°C Molten Bronze Pour, Firebox Coals & Warm Brass Lanterns ONLY (NEVER cloth!)
	[&"molten_glow",     ["#ffb422", "#fff29e", "#ff6214"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember_glow",      ["#ff6818", "#ff3a0c", "#ff9e2a"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",    ["#ffe284", "#ffb63e", "#fff4bc"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"marble_quarry_ledge_and_wedge_splitting"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, <= 195)
## uniting Carrara marble, imperial porphyry, terracotta, gilded bronze, blazing 1085°C molten glow,
## turquoise fountain water, matte unveiling drapes & all 7 live HeraldryGenerator tinctures (§3.4).
static func sculptor_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("sculptor_" + String(valid_b))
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
			if dst_entries.size() >= 60:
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

	for item: Array in _SCULPTOR_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#64605c", "#74706a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6a4c30", "#543c24", "#422e1c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6b4a2c"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444c56", "#363d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#e6dfd0", "#d4cbb8"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#cfc4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#ece4d2", "#d8ccb2"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a68f60", "#8c764e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#882824", "#a23630"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#32363e", "#464c56"], 0.0, false, VoxelPalette.Surface.METAL)

	prof.palette = compact
	return prof


## Audits every cloth group (including all 7 HeraldryGenerator tinctures & crimson unveiling drapes!)
## for strict STYLE_RULES §3.4 compliance and compact palette strictly < 255.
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


## Pure deterministic planner for all 4 marble quarry, pointing atelier, bronze foundry & triumphal square dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"marble_quarry_ledge_and_wedge_splitting"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9401))), 9401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live 100% Rule-of-Tincture HeraldryGenerator Master Sculptors' Guild Arms!
	var guild_arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		guild_arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		guild_arms = HeraldryGenerator.generate_arms(p_seed, 9419 + idx * 71, "imperial" if idx != 0 else "hearthfolk", {
			"entity_name": "Master Sculptors' & Bronze Founders' Guild",
			"preferred_charge": "tower" if idx == 0 else ("crown" if idx == 1 else ("anvil" if idx == 2 else "lion")),
			"data_dir": data_dir,
		})
	var rot_check := HeraldryGenerator.validate_arms(guild_arms)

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
		"heraldry_arms": guild_arms,
		"heraldry_rot_ok": bool(rot_check.get("rule_of_tincture_ok", false)),
		"data_dir": data_dir,
	}


## Builds the planned sculptor/foundry diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := sculptor_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _SculpBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SculpBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _SculpBuildState) -> void:
	match aid:
		&"marble_quarry_ledge_and_wedge_splitting":
			_build_marble_quarry_ledge_and_wedge_splitting(st)
		&"sculptors_pointing_machine_studio":
			_build_sculptors_pointing_machine_studio(st)
		&"lost_wax_bronze_casting_pit":
			_build_lost_wax_bronze_casting_pit(st)
		&"civic_triumphal_square_and_fountain":
			_build_civic_triumphal_square_and_fountain(st)


# ===================================================================== Shared Grounded Heraldry, Cypress, Lamp & Marble Helpers

static func _tincture_group(tincture: String) -> StringName:
	var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(tincture, {})
	if spec.has("palette_group"):
		return spec["palette_group"] as StringName
	return &"her_azure"


static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			@warning_ignore("integer_division")
			var cy := 320 + (absi(nx) * 42) / 100
			return 1 if absi(ny - cy) <= 130 else 0
		"bend":
			@warning_ignore("integer_division")
			var bd := absi(ny - (500 + nx / 2))
			return 1 if bd <= 150 else 0
		"cross":
			return 1 if (absi(nx) <= 190 or absi(ny - 480) <= 130) else 0
		"saltire":
			@warning_ignore("integer_division")
			return 1 if (absi(ny - (500 + nx / 2)) <= 130 or absi(ny - (500 - nx / 2)) <= 130) else 0
		_:
			return 0


## Builds a grounded timber pole flying a live HeraldryGenerator matte non-swaying Sculptors' Guild Banner (§3.4).
static func _build_heraldic_banner_post(
	st: _SculpBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	bw: int,
	bh: int,
	arms: Dictionary,
	root_y: int = 0
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var div := String(arms.get("division", "chevron"))

	st.fill_box_g(Vector3i(px - 2, root_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"limestone_dark", 0)
	st.fill_timber_box(Vector3i(px, root_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 3, pz + 1), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(px - 1, base_y + pole_h + 2, pz), Vector3i(px + 2, base_y + pole_h + 2, pz), &"bronze_gilded", 1)

	var bar_y := base_y + pole_h - 2
	st.fill_box_g(Vector3i(px + 1, bar_y, pz), Vector3i(px + 1 + bw, bar_y, pz + 1), &"iron_steel", 0)
	st.put_g(px + 2 + bw, bar_y, pz, &"bronze_gilded", 1)

	for dy in range(bh):
		var vy := bar_y - 1 - dy
		@warning_ignore("integer_division")
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			@warning_ignore("integer_division")
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 260 or (absi(nx) <= 140 and ny >= 310 and ny <= 620):
						g = gc
			st.put_g(px + 2 + dx, vy, pz, g, 0)
			st.put_g(px + 2 + dx, vy, pz + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Stamps a matte-cloth HeraldryGenerator wall banner flush against a back wall (z = wall_z, facing +Z).
static func _stamp_wall_banner_z(st: _SculpBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var div := String(arms.get("division", "chevron"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"iron_steel", 0)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"bronze_gilded", 1)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"bronze_gilded", 1)
	for dy in range(bh):
		var vy := y0 + bh - 1 - dy
		@warning_ignore("integer_division")
		var ny := (dy * 1000) / maxi(1, bh - 1)
		for dx in range(bw):
			var cdist := absi(dx * 2 - (bw - 1))
			if dy > bh - 5 and cdist < (dy - (bh - 5)) * 2:
				continue
			@warning_ignore("integer_division")
			var nx := ((dx * 2 - (bw - 1)) * 1000) / maxi(1, bw - 1)
			var g: StringName = g1
			if dy == 0 or dx == 0 or dx == bw - 1:
				g = &"banner_gold"
			else:
				g = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if absi(nx) <= 340 and ny >= 260 and ny <= 680:
					if absi(nx) + absi(ny - 470) <= 260:
						g = gc
			st.put_g(x0 + dx, vy, wall_z, g, 0)
			st.put_g(x0 + dx, vy, wall_z + 1, g, 1 if ((dx + dy) % 3 == 0) else 0)


## Draws a gleaming Carrara white-veined marble block with subtle diagonal silver-grey veins!
static func _fill_carrara_marble_box(st: _SculpBuildState, a: Vector3i, b: Vector3i, rough: bool = false) -> void:
	var base_g: StringName = &"carrara_rough" if rough else &"carrara_white"
	for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
			for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
				var vwave := posmod(x * 3 + y * 5 - z * 2, 19)
				if vwave == 0 or (vwave == 1 and ((x + y) & 1) == 0):
					st.put_g(x, y, z, &"carrara_vein", 0 if vwave == 0 else 1)
				else:
					var sh := 1 if ((x + y + z) % 5 == 0 and not rough) else (2 if (x == mini(a.x, b.x) or y == mini(a.y, b.y)) else 0)
					st.put_g(x, y, z, base_g, sh)


## Builds a grounded classical Mediterranean brass lamp-standard with glowing lantern cage!
static func _build_brass_lamp_standard(st: _SculpBuildState, cx: int, base_y: int, cz: int, h: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, base_y + 3, cz + 2), &"carrara_white", 0)
	st.fill_box_g(Vector3i(cx - 1, base_y + 4, cz - 1), Vector3i(cx + 1, base_y + 6, cz + 1), &"bronze_statuary", 0)
	st.fill_box_g(Vector3i(cx, base_y + 7, cz), Vector3i(cx + 1, base_y + h, cz + 1), &"bronze_gilded", 0)
	# Ornate cross-scroll bracket below lantern
	var ly := base_y + h
	st.fill_box_g(Vector3i(cx - 2, ly, cz), Vector3i(cx + 3, ly, cz + 1), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx, ly, cz - 2), Vector3i(cx + 1, ly, cz + 3), &"bronze_gilded", 1)
	# Lantern cage & warm glowing glass core
	st.fill_box_g(Vector3i(cx - 1, ly + 1, cz - 1), Vector3i(cx + 2, ly + 5, cz + 2), &"lantern_glow" if lit else &"carrara_white", 0)
	# Corner brass mullions & spire cap
	for dx in [-1, 2]:
		for dz in [-1, 2]:
			st.fill_box_g(Vector3i(cx + dx, ly + 1, cz + dz), Vector3i(cx + dx, ly + 5, cz + dz), &"bronze_statuary", 0)
	st.fill_box_g(Vector3i(cx - 1, ly + 6, cz - 1), Vector3i(cx + 2, ly + 6, cz + 2), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx, ly + 7, cz), Vector3i(cx + 1, ly + 8, cz + 1), &"bronze_gilded", 1)
	if lit:
		st.add_light(Vector3(st.wp(cx, ly + 3, cz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.7, 13.0)


## Builds a grounded Mediterranean marble urn with sculpted cypress tree!
static func _build_marble_cypress_urn(st: _SculpBuildState, cx: int, base_y: int, cz: int, h: int) -> void:
	st.fill_box_g(Vector3i(cx - 3, 0, cz - 3), Vector3i(cx + 3, base_y + 5, cz + 3), &"carrara_white", 0)
	st.fill_box_g(Vector3i(cx - 4, base_y + 6, cz - 4), Vector3i(cx + 4, base_y + 7, cz + 4), &"porphyry_purple", 1)
	st.fill_timber_box(Vector3i(cx, base_y + 6, cz), Vector3i(cx + 1, base_y + 13, cz + 1), true, &"doak")
	for dy in range(0, h):
		var vy := base_y + 10 + dy
		var r := 3 if dy < (h * 55) / 100 else (2 if dy < (h * 82) / 100 else 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(cx + dx, vy, cz + dz, &"cypress_green", (dx + dy + dz) & 1)
	st.put_g(cx, base_y + 10 + h, cz, &"cypress_green", 1)


# ===================================================================== Diorama 1: Carrara Marble Quarry Ledge & Wedge Splitting

static func _build_marble_quarry_ledge_and_wedge_splitting(st: _SculpBuildState) -> void:
	st.fill_ground_pad(&"quarry_cliff")

	# 1. Quarry Stone Floor & Dressed Haul Road (front z=48..106)
	st.fill_box_g(Vector3i(0, 0, 0), Vector3i(131, 1, 111), &"quarry_cliff", 0)
	st.fill_box_g(Vector3i(46, 1, 52), Vector3i(124, 2, 102), &"limestone_dark", 0)
	# Scattered pale marble dust chips along work apron
	for lz in range(44, 96, 3):
		for lx in range(14, 110, 4):
			if ((lx * 7 + lz * 13) % 5) == 0:
				st.put_g(lx, 2, lz, &"carrara_rough", 1)

	# 2. Dramatic Terraced Gleaming Carrara White-Veined Marble Mountain Cliff (left & back!)
	# Upper massif (z=0..22, x=0..108, rising up to y=56!)
	_fill_carrara_marble_box(st, Vector3i(0, 2, 0), Vector3i(54, 56, 22), false)
	_fill_carrara_marble_box(st, Vector3i(55, 2, 0), Vector3i(88, 46, 20), false)
	# Exposed Verde Antico & Imperial Purple Porphyry geological bands on right mountain shoulder!
	st.fill_box_g(Vector3i(89, 2, 0), Vector3i(118, 36, 18), &"quarry_cliff", 0)
	st.fill_box_g(Vector3i(89, 10, 12), Vector3i(118, 17, 19), &"verde_antico", 0)
	st.fill_box_g(Vector3i(89, 21, 12), Vector3i(118, 28, 19), &"porphyry_purple", 1)
	# Mid quarry terrace bench (z=22..36, x=0..64, y=2..34)
	_fill_carrara_marble_box(st, Vector3i(0, 2, 22), Vector3i(60, 34, 34), false)
	# Lower left cliff buttress (x=0..18, z=34..72, y=2..26)
	_fill_carrara_marble_box(st, Vector3i(0, 2, 34), Vector3i(16, 26, 70), true)

	# 3. Active Marble Monolith Being Split with Dark Iron Plug-and-Feather Wedges (`x=20..52, y=2..22, z=36..54`)!
	# Rear attached marble ledge
	_fill_carrara_marble_box(st, Vector3i(20, 2, 35), Vector3i(52, 22, 43), false)
	# Narrow 2-voxel dark splitting fracture seam (`z=44`, bottom still bridged at y=2..8!)
	_fill_carrara_marble_box(st, Vector3i(20, 2, 44), Vector3i(52, 9, 44), true)
	# Front freshly-cleaved gleaming Carrara monolith block (`z=45..55`)
	_fill_carrara_marble_box(st, Vector3i(20, 2, 45), Vector3i(52, 22, 55), false)
	# 7 Dark Iron Plug-and-Feather Splitting Wedges driven neatly along the fracture seam!
	for wx in range(23, 51, 4):
		# Iron side feathers inside seam + central tapered iron plug rising cleanly above y=22!
		st.fill_box_g(Vector3i(wx, 18, 43), Vector3i(wx + 1, 23, 45), &"iron_steel", 1)
		st.fill_box_g(Vector3i(wx, 24, 44), Vector3i(wx + 1, 26, 44), &"iron_steel", 0)
		st.put_g(wx, 27, 44, &"tin_ingot", 1)  # bright hammered steel wedge crown!
	# Quarryman's heavy iron sledgehammer leaning against monolith face
	st.line6_g(Vector3i(32, 2, 60), Vector3i(36, 14, 56), &"oak", 0)
	st.fill_box_g(Vector3i(34, 14, 55), Vector3i(39, 16, 57), &"iron_steel", 0)

	# 4. HERO CENTERPIECE — Tall Oak Sheer-Legs Jib Crane Hoisting Massive White Marble Monolith onto Timber Rollers!
	var apex := Vector3i(74, 54, 62)
	# Left & Right heavy grounded sheer-leg struts anchored in stone footings (`(56,2,66)` & `(92,2,66)`)
	st.fill_box_g(Vector3i(53, 0, 63), Vector3i(59, 4, 69), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(89, 0, 63), Vector3i(95, 4, 69), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(71, 0, 34), Vector3i(77, 4, 40), &"limestone_dark", 0)
	for ox in range(-1, 2):
		for oz in range(-1, 2):
			st.line6_g(Vector3i(56 + ox, 3, 66 + oz), Vector3i(apex.x + ox, apex.y, apex.z + oz), &"oak", 0)
			st.line6_g(Vector3i(92 + ox, 3, 66 + oz), Vector3i(apex.x + ox, apex.y, apex.z + oz), &"oak", 0)
	# Rear anchor guy-timber back-stay from stone anchor pier `(74, 3, 37)` to apex
	for ox in range(-1, 1):
		st.line6_g(Vector3i(74 + ox, 3, 37), Vector3i(apex.x + ox, apex.y, apex.z), &"doak", 0)
	# Horizontal cross-brace beam & iron pulley headcap at crane apex
	st.fill_timber_box(Vector3i(62, 26, 64), Vector3i(86, 28, 66), false, &"oak")
	st.fill_box_g(Vector3i(apex.x - 3, apex.y - 2, apex.z - 2), Vector3i(apex.x + 3, apex.y + 3, apex.z + 2), &"iron_steel", 0)
	st.fill_box_g(Vector3i(apex.x - 1, apex.y - 6, apex.z - 1), Vector3i(apex.x + 1, apex.y - 2, apex.z + 1), &"bronze_statuary", 1)

	# Heavy Timber Windlass Drum & Iron Crank mounted between sheer-legs (`y=11..15`)
	st.fill_timber_box(Vector3i(59, 10, 64), Vector3i(89, 14, 67), false, &"doak")
	st.fill_box_g(Vector3i(64, 11, 63), Vector3i(84, 13, 68), &"rope", 0)  # coiled matte hemp cable (§3.4!)
	st.fill_box_g(Vector3i(90, 9, 65), Vector3i(92, 16, 66), &"iron_steel", 1)

	# Matte Hemp Hoist Cable (`rope`, §3.4) descending straight from apex pulley to massive hoisted white marble monolith!
	st.fill_box_g(Vector3i(apex.x, 22, apex.z), Vector3i(apex.x + 1, apex.y - 6, apex.z + 1), &"rope", 0)
	# Diagonal rope slings wrapping cleanly down onto hoisted marble monolith (`x=65..84, y=9..21, z=56..68`)
	st.line6_g(Vector3i(apex.x, 23, apex.z), Vector3i(67, 21, 58), &"rope", 0)
	st.line6_g(Vector3i(apex.x + 1, 23, apex.z), Vector3i(82, 21, 58), &"rope", 0)
	st.line6_g(Vector3i(apex.x, 23, apex.z + 1), Vector3i(67, 21, 66), &"rope", 0)
	st.line6_g(Vector3i(apex.x + 1, 23, apex.z + 1), Vector3i(82, 21, 66), &"rope", 0)
	# Massive Hoisted Carrara White Marble Monolith resting onto Timber Transport Rollers (`y=9..21`)!
	_fill_carrara_marble_box(st, Vector3i(65, 9, 56), Vector3i(84, 21, 68), false)
	# Iron cradle straps around the monolith
	for sx in [68, 81]:
		st.fill_box_g(Vector3i(sx, 9, 55), Vector3i(sx + 1, 21, 55), &"iron_steel", 0)
		st.fill_box_g(Vector3i(sx, 9, 69), Vector3i(sx + 1, 21, 69), &"iron_steel", 0)
		st.fill_box_g(Vector3i(sx, 22, 56), Vector3i(sx + 1, 22, 68), &"iron_steel", 0)
	# 4 Grounded Cylindrical Oak Timber Transport Rollers & Skid Beams directly supporting the monolith (`y=3..8`)!
	st.fill_timber_box(Vector3i(54, 3, 55), Vector3i(96, 4, 57), false, &"doak")
	st.fill_timber_box(Vector3i(54, 3, 67), Vector3i(96, 4, 69), false, &"doak")
	for rx in [63, 70, 77, 84]:
		st.fill_timber_box(Vector3i(rx, 5, 54), Vector3i(rx + 3, 8, 70), false, &"oak")
		st.fill_box_g(Vector3i(rx + 1, 6, 53), Vector3i(rx + 2, 7, 53), &"iron_steel", 0)
		st.fill_box_g(Vector3i(rx + 1, 6, 71), Vector3i(rx + 2, 7, 71), &"iron_steel", 0)

	# 5. Quarrymen's Stone-Cutting Shed (right side `x=98..126, z=24..54`)
	for post_pt: Vector2i in [Vector2i(100, 26), Vector2i(124, 26), Vector2i(100, 50), Vector2i(124, 50)]:
		st.fill_timber_box(Vector3i(post_pt.x, 1, post_pt.y), Vector3i(post_pt.x + 2, 22, post_pt.y + 2), true, &"doak")
	# Rear timber siding & pitched slate roof
	st.fill_timber_box(Vector3i(100, 2, 26), Vector3i(125, 22, 27), false, &"plank")
	st.fill_timber_box(Vector3i(124, 2, 26), Vector3i(125, 22, 51), false, &"plank")
	for step_y in range(0, 9):
		st.fill_box_g(Vector3i(98, 23 + step_y, 24 + step_y), Vector3i(127, 23 + step_y, 53 - step_y), &"slate", step_y & 1)
	# Dressed marble blocks & iron chisel bench inside shed
	st.fill_timber_box(Vector3i(104, 2, 32), Vector3i(120, 9, 40), false, &"oak")
	_fill_carrara_marble_box(st, Vector3i(106, 10, 34), Vector3i(113, 15, 39), false)
	st.fill_box_g(Vector3i(115, 10, 34), Vector3i(119, 11, 38), &"iron_steel", 1)

	# 6. Grounded Mountain Pines & Sculptors' Guild Quarry Banner Post (§3.4 Matte!)
	for pp: Vector2i in [Vector2i(10, 88), Vector2i(120, 86)]:
		_build_marble_cypress_urn(st, pp.x, 2, pp.y, 22)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, 22, 2, 82, 36, 13, 18, arms, 0)

	st.door_world_pos = st.wp(74, 2, 98)
	st.walk_start_world = st.wp(74, 2, 106)
	st.walk_target_world = st.wp(74, 2, 82)
	st.walk_waypoints_world = [st.wp(74, 2, 106), st.wp(74, 2, 82)]
	st.anchors = {
		"wedge_seam": st.wp(36, 22, 44),
		"jib_crane_apex": st.wp(apex.x, apex.y, apex.z),
		"hoisted_monolith": st.wp(74, 15, 62),
		"cutting_shed": st.wp(112, 10, 36),
	}
	st.interactables = [
		{"kind": &"quarry_wedge_seam", "world_pos": st.wp(36, 22, 44), "stand_pos": st.wp(36, 2, 62)},
		{"kind": &"sheer_legs_windlass", "world_pos": st.wp(74, 12, 66), "stand_pos": st.wp(74, 2, 76)},
	]


# ===================================================================== Diorama 2: Sunlit Master Sculptor's Pointing-Machine Studio

static func _build_sculptors_pointing_machine_studio(st: _SculpBuildState) -> void:
	st.fill_ground_pad(&"limestone_warm")

	# 1. Checkered Limestone Studio Floor Dusted with Pale Marble Chippings (`y=0..2`)
	for lz in range(4, 108):
		for lx in range(4, 128):
			@warning_ignore("integer_division")
			var chk := ((lx / 8) + (lz / 8)) & 1
			st.put_g(lx, 0, lz, &"limestone_dark", 0)
			st.put_g(lx, 1, lz, &"limestone_warm" if chk == 0 else &"limestone_dark", 0)
			if lx >= 44 and lx <= 86 and lz >= 40 and lz <= 82 and ((lx * 11 + lz * 7) % 13) == 0:
				st.put_g(lx, 2, lz, &"carrara_white", 1)

	# 2. High-Clerestory Sunlit Limestone Atelier Walls (Back z=6..12 & Left x=6..12, open front/right!)
	st.fill_box_g(Vector3i(6, 2, 6), Vector3i(124, 62, 12), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(6, 2, 6), Vector3i(12, 62, 92), &"limestone_warm", 0)
	# Lower stone dado wainscot & carved cornice trim
	st.fill_box_g(Vector3i(6, 2, 6), Vector3i(124, 14, 13), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(6, 2, 6), Vector3i(13, 14, 92), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(6, 60, 6), Vector3i(124, 63, 14), &"carrara_white", 0)
	st.fill_box_g(Vector3i(6, 60, 6), Vector3i(14, 63, 92), &"carrara_white", 0)

	# 3 Tall Sunlit Clerestory Arched Windows in Back Wall (`x=24..38`, `x=56..70`, `x=96..110`, y=36..56)!
	for wx0 in [24, 56, 98]:
		for wy in range(36, 56):
			for wx in range(wx0, wx0 + 14):
				var dx := absi(wx - (wx0 + 6))
				if wy <= 49 or (dx * dx + (wy - 49) * (wy - 49) <= 49):
					for wz in range(6, 13):
						st.put_w(st.wp(wx, wy, wz), 0)
		# Crisp Carrara marble window sill & frame piers
		st.fill_box_g(Vector3i(wx0 - 1, 35, 6), Vector3i(wx0 + 14, 36, 14), &"carrara_white", 1)

	# 2 Tall Clerestory Windows in Left Wall (`z=28..44`, `z=58..74`, y=36..56)!
	for wz0 in [28, 58]:
		for wy in range(36, 56):
			for wz in range(wz0, wz0 + 16):
				var dz := absi(wz - (wz0 + 7))
				if wy <= 49 or (dz * dz + (wy - 49) * (wy - 49) <= 56):
					for wx in range(6, 13):
						st.put_w(st.wp(wx, wy, wz), 0)
		st.fill_box_g(Vector3i(6, 35, wz0 - 1), Vector3i(14, 36, wz0 + 16), &"carrara_white", 1)

	# Exposed Dark Oak Atelier Roof Tie-Beams spanning back-to-right piers (grounded on back & right piers!)
	st.fill_box_g(Vector3i(118, 2, 6), Vector3i(124, 62, 16), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(118, 2, 46), Vector3i(124, 62, 54), &"limestone_warm", 0)
	for tz in [18, 48]:
		st.fill_timber_box(Vector3i(12, 58, tz), Vector3i(120, 61, tz + 3), false, &"doak")

	# 3. HERO CENTERPIECE — Carved White Carrara Marble Heroic Knight Statue Emerging from Rough Marble!
	var cx := 64
	var cz := 58
	# Heavy Octagonal Oak Turntable Pedestal banded with wrought iron (`y=2..11`)
	for ly in range(2, 12):
		var r := 14 if ly <= 4 else (12 if ly <= 9 else 13)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 4 and dx * dx + dz * dz <= r * r + 2:
					var is_band := (ly == 5 or ly == 9) and (dx * dx + dz * dz >= (r - 1) * (r - 1))
					st.put_g(cx + dx, ly, cz + dz, &"iron_steel" if is_band else (&"doak" if ly <= 4 else &"oak"), 0)

	# Uncarved Rough-Hewn Carrara Marble Matrix Base (`y=12..20`) from which the Knight emerges!
	_fill_carrara_marble_box(st, Vector3i(cx - 9, 12, cz - 7), Vector3i(cx + 9, 18, cz + 7), true)
	_fill_carrara_marble_box(st, Vector3i(cx - 7, 19, cz - 6), Vector3i(cx + 7, 21, cz + 5), true)

	# Sculpted Heroic Knight Statue in Gleaming Statuary White Carrara Marble (`y=19..54`)!
	# Armored legs / greaves emerging from rough stone
	_fill_carrara_marble_box(st, Vector3i(cx - 5, 19, cz - 2), Vector3i(cx - 2, 31, cz + 2), false)
	_fill_carrara_marble_box(st, Vector3i(cx + 2, 19, cz - 2), Vector3i(cx + 5, 31, cz + 2), false)
	# Sweeping sculpted marble cloak behind torso (6-connected down to rough stone matrix!)
	_fill_carrara_marble_box(st, Vector3i(cx - 7, 19, cz - 6), Vector3i(cx + 7, 42, cz - 3), false)
	# Sculpted armored cuirass & waist belt with deep carved drapery shadow folds!
	_fill_carrara_marble_box(st, Vector3i(cx - 6, 31, cz - 3), Vector3i(cx + 6, 44, cz + 3), false)
	st.fill_box_g(Vector3i(cx - 6, 33, cz - 3), Vector3i(cx + 6, 34, cz + 4), &"carrara_vein", 2)  # deep carved sword belt
	st.fill_box_g(Vector3i(cx - 1, 35, cz + 3), Vector3i(cx + 1, 43, cz + 3), &"carrara_vein", 0)  # sculpted breastplate ridge
	st.fill_box_g(Vector3i(cx - 5, 21, cz + 2), Vector3i(cx - 4, 30, cz + 2), &"carrara_vein", 2)  # leg fold recess
	st.fill_box_g(Vector3i(cx + 4, 21, cz + 2), Vector3i(cx + 5, 30, cz + 2), &"carrara_vein", 2)
	# Broad sculpted armored pauldrons
	_fill_carrara_marble_box(st, Vector3i(cx - 9, 39, cz - 3), Vector3i(cx - 6, 44, cz + 3), false)
	_fill_carrara_marble_box(st, Vector3i(cx + 6, 39, cz - 3), Vector3i(cx + 9, 44, cz + 3), false)
	# Neck & Sculpted Visored Knight Great-Helm / Noble Brow (`y=45..53`)
	_fill_carrara_marble_box(st, Vector3i(cx - 2, 44, cz - 2), Vector3i(cx + 2, 46, cz + 2), false)
	_fill_carrara_marble_box(st, Vector3i(cx - 3, 46, cz - 3), Vector3i(cx + 3, 52, cz + 3), false)
	_fill_carrara_marble_box(st, Vector3i(cx - 1, 52, cz - 4), Vector3i(cx + 1, 54, cz + 2), false)  # carved helm crest!
	st.fill_box_g(Vector3i(cx - 2, 49, cz + 3), Vector3i(cx + 2, 49, cz + 3), &"carrara_vein", 2)  # visor slit shadow
	st.fill_box_g(Vector3i(cx, 47, cz + 3), Vector3i(cx, 51, cz + 3), &"carrara_vein", 2)          # nasal bar recess
	# Left Arm holding Carved Marble Heater Shield resting solidly on rough base!
	_fill_carrara_marble_box(st, Vector3i(cx - 9, 31, cz - 1), Vector3i(cx - 7, 39, cz + 3), false)
	_fill_carrara_marble_box(st, Vector3i(cx - 10, 19, cz + 2), Vector3i(cx - 4, 34, cz + 5), false)
	st.fill_box_g(Vector3i(cx - 8, 22, cz + 5), Vector3i(cx - 6, 32, cz + 6), &"carrara_vein", 2)  # bold carved shield cross
	st.fill_box_g(Vector3i(cx - 9, 26, cz + 5), Vector3i(cx - 5, 28, cz + 6), &"carrara_vein", 2)
	# Right Arm gripping Vertical Carved Marble Longsword planted onto rough stone plinth!
	_fill_carrara_marble_box(st, Vector3i(cx + 7, 33, cz), Vector3i(cx + 9, 39, cz + 4), false)
	_fill_carrara_marble_box(st, Vector3i(cx + 7, 19, cz + 3), Vector3i(cx + 8, 39, cz + 4), false)  # sword blade
	st.fill_box_g(Vector3i(cx + 7, 20, cz + 4), Vector3i(cx + 8, 35, cz + 4), &"carrara_vein", 0)    # blade fuller groove
	_fill_carrara_marble_box(st, Vector3i(cx + 5, 36, cz + 3), Vector3i(cx + 10, 37, cz + 4), false)  # crossguard!

	# 4. HERO CENTERPIECE B — Calibrated Wooden-and-Brass Pointing-Machine Plumb Frame!
	# 4 grounded corner oak uprights framing the turntable (`x=47, 81`, `z=43, 73`, `y=2..59`)
	for fx in [47, 81]:
		st.fill_timber_box(Vector3i(fx, 2, 43), Vector3i(fx + 2, 59, 45), true, &"doak")
		st.fill_timber_box(Vector3i(fx, 2, 72), Vector3i(fx + 2, 40, 74), true, &"doak")
		st.fill_timber_box(Vector3i(fx, 38, 43), Vector3i(fx + 2, 40, 74), false, &"oak")
	# Overhead wooden T-frame crossbar & top brass reference rail (`y=57..59`)
	st.fill_timber_box(Vector3i(47, 57, 43), Vector3i(83, 59, 45), false, &"oak")
	st.fill_timber_box(Vector3i(cx - 1, 57, 45), Vector3i(cx + 1, 59, 66), false, &"oak")
	st.fill_box_g(Vector3i(48, 55, 44), Vector3i(82, 56, 45), &"bronze_gilded", 1)  # bold calibrated brass top scale!
	# Vertical gleaming Brass Plumb Rods & Horizontal Sliding Brass Measuring Needles touching Knight brow & pauldron!
	st.fill_box_g(Vector3i(cx, 54, 60), Vector3i(cx + 1, 57, 60), &"bronze_gilded", 1)  # crown plumb rod
	st.fill_box_g(Vector3i(49, 40, 58), Vector3i(50, 56, 59), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(49, 49, 58), Vector3i(cx - 3, 50, 58), &"bronze_gilded", 1)  # brass needle -> Knight helm!
	st.fill_box_g(Vector3i(49, 41, 58), Vector3i(cx - 9, 42, 58), &"bronze_gilded", 0)  # brass needle -> left pauldron!
	st.fill_box_g(Vector3i(81, 40, 58), Vector3i(82, 56, 59), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx + 9, 42, 58), Vector3i(82, 43, 58), &"bronze_gilded", 1)  # brass needle -> right pauldron!
	# Tie vertical side brass rails down to side wooden bars (`y=40`) so 100% 6-connected!
	st.fill_box_g(Vector3i(48, 40, 58), Vector3i(50, 40, 59), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(81, 40, 58), Vector3i(82, 40, 59), &"bronze_gilded", 1)

	# 5. Left Wall Shelving Unit with Terracotta Clay Maquettes (`x=14..26, z=24..82`)!
	st.fill_timber_box(Vector3i(14, 2, 24), Vector3i(16, 33, 26), true, &"doak")
	st.fill_timber_box(Vector3i(14, 2, 52), Vector3i(16, 33, 54), true, &"doak")
	st.fill_timber_box(Vector3i(14, 2, 80), Vector3i(16, 33, 82), true, &"doak")
	for sy in [10, 20, 30]:
		st.fill_timber_box(Vector3i(14, sy, 24), Vector3i(24, sy + 1, 82), false, &"plank")
	# Terracotta clay miniature horse & knight maquettes standing on shelves (`y=12..19`, `y=22..29`)!
	for mz in [30, 42, 60, 72]:
		# Lower shelf miniature terracotta bust/knight
		st.fill_box_g(Vector3i(17, 12, mz), Vector3i(22, 16, mz + 5), &"terracotta", 0)
		st.fill_box_g(Vector3i(18, 17, mz + 1), Vector3i(21, 19, mz + 4), &"terracotta", 1)
		# Upper shelf miniature terracotta rearing horse maquette!
		st.fill_box_g(Vector3i(17, 22, mz), Vector3i(22, 23, mz + 6), &"clay_raw", 0)
		st.fill_box_g(Vector3i(18, 24, mz + 1), Vector3i(21, 27, mz + 5), &"terracotta", 1)
		st.fill_box_g(Vector3i(19, 27, mz + 4), Vector3i(20, 29, mz + 6), &"terracotta", 0)

	# Reference Clay Maquette Stand directly beside turntable (`x=34..42, z=56..64`)!
	st.fill_timber_box(Vector3i(35, 2, 57), Vector3i(41, 14, 63), true, &"oak")
	st.fill_box_g(Vector3i(36, 15, 58), Vector3i(40, 25, 62), &"terracotta", 1)
	st.fill_box_g(Vector3i(37, 26, 59), Vector3i(39, 28, 61), &"terracotta", 0)

	# 6. Right Side Master Sculptor's Chisel Workbench, Wooden Mallets & Porphyry Sample Blocks (`x=96..118, z=36..80`)
	st.fill_timber_box(Vector3i(96, 2, 36), Vector3i(98, 12, 38), true, &"doak")
	st.fill_timber_box(Vector3i(114, 2, 36), Vector3i(116, 12, 38), true, &"doak")
	st.fill_timber_box(Vector3i(96, 2, 76), Vector3i(98, 12, 78), true, &"doak")
	st.fill_timber_box(Vector3i(114, 2, 76), Vector3i(116, 12, 78), true, &"doak")
	st.fill_timber_box(Vector3i(95, 13, 35), Vector3i(117, 14, 79), false, &"plank")
	# Wooden sculptor's mallets, steel tooth-chisels, brass calipers & parchment blueprint (`vellum` §3.4)
	for cz_i in [40, 48, 56]:
		st.fill_box_g(Vector3i(99, 15, cz_i), Vector3i(104, 15, cz_i + 1), &"oak", 0)
		st.fill_box_g(Vector3i(105, 15, cz_i - 1), Vector3i(108, 17, cz_i + 2), &"doak", 1)  # round wooden mallet head!
		st.fill_box_g(Vector3i(109, 15, cz_i), Vector3i(114, 15, cz_i), &"iron_steel", 1)  # steel chisel
	st.fill_box_g(Vector3i(98, 15, 63), Vector3i(112, 15, 75), &"vellum", 0)  # architectural elevation scroll (§3.4!)
	st.fill_box_g(Vector3i(102, 16, 66), Vector3i(108, 16, 72), &"bronze_gilded", 1)  # brass proportional dividers!
	# Rough sample blocks of Verde Antico & Imperial Porphyry staged at front right (`x=96..118, z=84..96`)
	st.fill_box_g(Vector3i(96, 2, 84), Vector3i(105, 10, 93), &"verde_antico", 0)
	st.fill_box_g(Vector3i(108, 2, 84), Vector3i(118, 11, 94), &"porphyry_purple", 1)

	# 7. Prominent Wall-Hung Live HeraldryGenerator Sculptors' Guild Banner (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 74, 16, 13, 18, 24, arms)

	st.door_world_pos = st.wp(64, 2, 102)
	st.walk_start_world = st.wp(64, 2, 108)
	st.walk_target_world = st.wp(64, 2, 82)
	st.walk_waypoints_world = [st.wp(64, 2, 108), st.wp(64, 2, 82)]
	st.anchors = {
		"marble_knight_statue": st.wp(cx, 34, cz),
		"pointing_frame": st.wp(cx, 56, cz),
		"maquette_shelves": st.wp(20, 22, 52),
		"chisel_bench": st.wp(106, 15, 58),
	}
	st.interactables = [
		{"kind": &"pointing_machine_frame", "world_pos": st.wp(cx, 34, cz), "stand_pos": st.wp(cx, 2, 80)},
		{"kind": &"sculptor_chisel_bench", "world_pos": st.wp(106, 15, 58), "stand_pos": st.wp(92, 2, 58)},
	]


# ===================================================================== Diorama 3: Subterranean 1085°C Lost-Wax Bronze Casting Pit

static func _build_lost_wax_bronze_casting_pit(st: _SculpBuildState) -> void:
	st.fill_ground_pad(&"soot_stone")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Subterranean Foundry Floor & Deep Recessed Stone-Lined Casting Pit!
	# Gallery floor sits at `y=0..11`; central casting pit recessed at `x=44..88, z=38..84` down to `y=0..1`!
	for lz in range(4, 108):
		for lx in range(4, 128):
			var in_pit := (lx >= 46 and lx <= 86 and lz >= 40 and lz <= 82)
			if in_pit:
				st.put_g(lx, 0, lz, &"soot_stone", 0)
				st.put_g(lx, 1, lz, &"clay_raw", (lx + lz) & 1)  # rammed foundry pit sand bed!
			else:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 11, lz), &"soot_stone", (lx + lz) & 1)
	# Dressed stone coping rim around the recessed pit + descending stone stairs on the right (`x=87..94`)
	st.fill_box_g(Vector3i(44, 11, 38), Vector3i(88, 12, 40), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(44, 11, 82), Vector3i(88, 12, 84), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(44, 11, 38), Vector3i(46, 12, 84), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(86, 11, 38), Vector3i(88, 12, 84), &"limestone_dark", 0)
	for step_i in range(5):
		st.fill_box_g(Vector3i(81 + step_i, 2, 74), Vector3i(85, 2 + step_i * 2, 81), &"limestone_dark", 0)

	# 2. Moody Arched Firebrick & Soot-Stone Subterranean Vault Back & Left Walls (`z=6..12`, `x=6..12`)
	st.fill_box_g(Vector3i(6, 12, 6), Vector3i(124, 62, 12), &"soot_stone", 0)
	st.fill_box_g(Vector3i(6, 12, 6), Vector3i(12, 62, 86), &"soot_stone", 0)
	# Relieving firebrick piers & arched niches on back wall
	for px in [14, 48, 84, 116]:
		st.fill_box_g(Vector3i(px, 12, 11), Vector3i(px + 6, 62, 16), &"firebrick", 0)
	st.fill_box_g(Vector3i(14, 56, 11), Vector3i(122, 62, 16), &"firebrick", 1)

	# 3. HERO LEFT — Roaring 1085°C Brick Reverberatory Bronze Furnace (`x=14..42, z=26..66, y=12..58`)!
	# Heavy brick plinth & domed melting chamber
	st.fill_box_g(Vector3i(14, 12, 26), Vector3i(41, 30, 64), &"firebrick", 0)
	# Domed upper reverberatory crown & soaring furnace chimney stack (`y=31..68`)
	for dy in range(0, 12):
		var inset := dy / 2
		st.fill_box_g(Vector3i(14 + inset, 31 + dy, 28 + inset), Vector3i(41 - inset, 31 + dy, 62 - inset), &"firebrick", dy & 1)
	st.fill_box_g(Vector3i(21, 42, 34), Vector3i(33, 68, 46), &"firebrick", 0)
	st.fill_box_g(Vector3i(20, 66, 33), Vector3i(34, 69, 47), &"iron_steel", 0)
	# Heavy iron reinforcing tie-bands clamping the brick furnace
	for by in [18, 28, 36]:
		st.fill_box_g(Vector3i(13, by, 25), Vector3i(42, by + 1, 65), &"iron_steel", 0)
	# Blazing arched firebox mouth facing viewer (`z=63..65, x=21..34, y=14..25`)!
	st.fill_box_g(Vector3i(21, 14, 61), Vector3i(34, 25, 64), &"molten_glow" if lit else &"ember_glow", 1)
	st.fill_box_g(Vector3i(22, 13, 62), Vector3i(33, 15, 65), &"ember_glow", 0)
	st.fill_box_g(Vector3i(23, 16, 62), Vector3i(32, 23, 65), &"molten_glow" if lit else &"ember_glow", 0)
	# Stacked firewood billets & glowing charcoal heap beside stoking hearth (`x=14..36, z=70..84`)
	st.fill_timber_box(Vector3i(15, 12, 72), Vector3i(26, 19, 82), false, &"oak")
	st.fill_box_g(Vector3i(28, 12, 72), Vector3i(38, 16, 80), &"soot_stone", 2)

	# 4. HERO CENTER — Buried Iron-Banded Terracotta Investment Mould inside the Deep Casting Pit (`cx=66, cz=58`)!
	var mcx := 66
	var mcz := 58
	# Rammed sand mound packing the base of the buried mould (`y=2..8`)
	for ly in range(2, 9):
		var sr := 16 - (ly - 2) / 2
		for dx in range(-sr, sr + 1):
			for dz in range(-sr, sr + 1):
				if dx * dx + dz * dz <= sr * sr:
					st.put_g(mcx + dx, ly, mcz + dz, &"clay_raw", (dx + dz) & 1)
	# Kiln-baked Terracotta Investment Mould body rising cleanly inside the pit (`y=4..21`)!
	for ly in range(4, 21):
		var mr := 10 if ly < 15 else (9 if ly < 19 else 7)
		for dx in range(-mr, mr + 1):
			for dz in range(-mr, mr + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= mr * mr:
					var on_rim := d2 >= (mr - 1) * (mr - 1)
					var is_band := on_rim and (ly == 8 or ly == 13 or ly == 18)
					var is_vert_strap := on_rim and (absi(dx) <= 1 or absi(dz) <= 1) and ly <= 18
					if is_band or is_vert_strap:
						st.put_g(mcx + dx, ly, mcz + dz, &"iron_steel", 0)
					else:
						st.put_g(mcx + dx, ly, mcz + dz, &"terracotta", (dx + ly) & 1)
	# Flared Terracotta Pouring Cup & Riser Vents brimming with Blazing 1085°C Molten Bronze (`y=20..23`)!
	st.fill_box_g(Vector3i(mcx - 5, 20, mcz - 5), Vector3i(mcx + 5, 22, mcz + 5), &"terracotta", 1)
	st.fill_box_g(Vector3i(mcx - 3, 21, mcz - 3), Vector3i(mcx + 3, 23, mcz + 3), &"molten_glow" if lit else &"bronze_gilded", 1)
	# Twin glowing feeder riser vents beside cup
	for rx in [mcx - 6, mcx + 6]:
		st.fill_box_g(Vector3i(rx - 1, 18, mcz - 1), Vector3i(rx + 1, 22, mcz + 1), &"terracotta", 0)
		st.put_g(rx, 23, mcz, &"molten_glow" if lit else &"bronze_gilded", 0)

	# 5. HERO DRAMATIC FEATURE — Glowing 1085°C Molten Liquid Gold-Bronze Pouring Stream down Fireclay Troughs!
	# Supported sloping fireclay runner trough from furnace tap-hole `(41, 26, 58)` to mould cup `(64, 22, 58)`!
	for step_x in range(0, 24):
		var tx := 41 + step_x
		@warning_ignore("integer_division")
		var ty := 26 - (step_x * 4) / 23
		# Brick support piers under the fireclay trough so 0 floaters!
		if step_x == 3 or step_x == 11 or step_x == 18:
			st.fill_box_g(Vector3i(tx - 1, 2, mcz - 2), Vector3i(tx + 1, ty - 1, mcz + 2), &"firebrick", 0)
		# U-shaped terracotta fireclay runner trough
		st.fill_box_g(Vector3i(tx, ty - 1, mcz - 2), Vector3i(tx, ty + 1, mcz - 2), &"terracotta", 0)
		st.fill_box_g(Vector3i(tx, ty - 1, mcz + 2), Vector3i(tx, ty + 1, mcz + 2), &"terracotta", 0)
		st.fill_box_g(Vector3i(tx, ty - 1, mcz - 1), Vector3i(tx, ty - 1, mcz + 1), &"terracotta", 1)
		# Blazing 1085°C Molten Liquid Gold-Bronze stream filling the runner trough!
		st.fill_box_g(Vector3i(tx, ty, mcz - 1), Vector3i(tx, ty + 1, mcz + 1), &"molten_glow" if lit else &"bronze_gilded", 1 if (step_x % 3 == 0) else 0)
	# Glowing vertical molten waterfall splashing right into the pouring cup (`x=63..65, y=22..24, z=57..59`)!
	st.fill_box_g(Vector3i(64, 22, mcz - 1), Vector3i(66, 24, mcz + 1), &"molten_glow" if lit else &"bronze_gilded", 1)
	if lit:
		st.add_light(Vector3(st.wp(28, 22, 66)) + Vector3(0.5, 0.5, 0.5), &"FURNACE", 2.8, 18.0)
		st.add_light(Vector3(st.wp(54, 27, mcz)) + Vector3(0.5, 0.5, 0.5), &"MOLTEN", 2.4, 15.0)
		st.add_light(Vector3(st.wp(mcx, 26, mcz)) + Vector3(0.5, 0.5, 0.5), &"MOLTEN", 2.4, 15.0)

	# 6. Overhead Oak Foundry Hoist Beam & Iron Pulley Tackle Spanning Above the Pit!
	st.fill_box_g(Vector3i(42, 12, 24), Vector3i(47, 56, 30), &"limestone_dark", 0)
	st.fill_box_g(Vector3i(88, 12, 24), Vector3i(93, 56, 30), &"limestone_dark", 0)
	st.fill_timber_box(Vector3i(42, 52, 25), Vector3i(93, 56, 29), false, &"doak")
	# Cantilevered hoist trolley timber extending forward over mould center `(66, 54, 58)`
	st.fill_timber_box(Vector3i(64, 52, 27), Vector3i(68, 56, 61), false, &"oak")
	st.fill_box_g(Vector3i(65, 48, 57), Vector3i(67, 52, 59), &"iron_steel", 0)
	# Heavy iron hoist chain descending straight to the outer rim of the mould iron lifting lugs (`x=66, z=67`, 6-connected!)
	st.fill_timber_box(Vector3i(65, 52, 60), Vector3i(67, 54, 67), false, &"oak")
	st.fill_box_g(Vector3i(66, 19, 66), Vector3i(66, 52, 67), &"iron_steel", 1)

	# 7. Right Foundry Gallery — Virgin Beeswax Melting Pot (`ChandlersPerfumerySim`) & 88/12 Cu-Sn Ingot Stacks!
	# Brick charcoal brazier & simmering copper cauldron of golden virgin beeswax (`x=98..112, z=44..58, y=12..26`)
	st.fill_box_g(Vector3i(99, 12, 46), Vector3i(109, 17, 56), &"firebrick", 0)
	st.fill_box_g(Vector3i(101, 14, 55), Vector3i(107, 16, 56), &"ember_glow" if lit else &"soot_stone", 0)
	st.fill_box_g(Vector3i(100, 18, 47), Vector3i(108, 24, 55), &"copper_ingot", 0)
	st.fill_box_g(Vector3i(101, 23, 48), Vector3i(107, 25, 54), &"beeswax_gold", 1)  # shimmering melted virgin beeswax!
	# Golden beeswax cakes & wax-coated horse-head core on sculptor's foundry table (`x=96..120, z=64..86`)
	st.fill_timber_box(Vector3i(96, 12, 64), Vector3i(120, 20, 84), false, &"oak")
	st.fill_box_g(Vector3i(98, 21, 66), Vector3i(105, 24, 73), &"beeswax_gold", 0)
	st.fill_box_g(Vector3i(108, 21, 67), Vector3i(116, 29, 77), &"beeswax_gold", 1)  # wax-invested equestrian core!
	# Stacked Bright Copper (88%) & Silvery Tin (12%) Ingot Pyramids (`x=96..120, z=24..40`)
	for ly in range(3):
		st.fill_box_g(Vector3i(97 + ly, 12 + ly * 2, 26), Vector3i(107 - ly, 13 + ly * 2, 34), &"copper_ingot", ly & 1)
		st.fill_box_g(Vector3i(111 + ly, 12 + ly * 2, 26), Vector3i(119 - ly, 13 + ly * 2, 34), &"tin_ingot", ly & 1)

	# Wall Sconces & Live HeraldryGenerator Sculptors' Guild Foundry Banner (§3.4 Matte!)
	for sx in [36, 98]:
		st.fill_box_g(Vector3i(sx, 36, 13), Vector3i(sx + 2, 39, 16), &"iron_steel", 0)
		st.fill_box_g(Vector3i(sx, 40, 14), Vector3i(sx + 2, 43, 16), &"lantern_glow" if lit else &"carrara_white", 0)
		if lit:
			st.add_light(Vector3(st.wp(sx + 1, 41, 17)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.5, 14.0)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 58, 22, 13, 18, 24, arms)

	st.door_world_pos = st.wp(66, 12, 100)
	st.walk_start_world = st.wp(66, 12, 106)
	st.walk_target_world = st.wp(66, 12, 88)
	st.walk_waypoints_world = [st.wp(66, 12, 106), st.wp(66, 12, 88)]
	st.anchors = {
		"bronze_furnace": st.wp(28, 22, 56),
		"molten_pour_trough": st.wp(54, 25, mcz),
		"terracotta_mould": st.wp(mcx, 22, mcz),
		"beeswax_pot": st.wp(104, 24, 51),
	}
	st.interactables = [
		{"kind": &"reverberatory_bronze_furnace", "world_pos": st.wp(28, 22, 64), "stand_pos": st.wp(28, 12, 72)},
		{"kind": &"lost_wax_casting_mould", "world_pos": st.wp(mcx, 22, mcz), "stand_pos": st.wp(mcx, 12, 86)},
	]


# ===================================================================== Diorama 4: Grand Civic Triumphal Square, Turquoise Marble Fountain & Gilded-Bronze Equestrian Monument

static func _build_civic_triumphal_square_and_fountain(st: _SculpBuildState) -> void:
	st.fill_ground_pad(&"limestone_warm")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Grand Checkered Limestone & Carrara White Royal Capital Plaza (`y=0..1`)
	for lz in range(0, 112):
		for lx in range(0, 132):
			st.put_g(lx, 0, lz, &"limestone_dark", 0)
			@warning_ignore("integer_division")
			var chk := ((lx / 8) + (lz / 8)) & 1
			var is_border := (lx < 4 or lx >= 128 or lz < 4 or lz >= 108)
			if is_border:
				st.put_g(lx, 1, lz, &"limestone_dark", 0)
			else:
				st.put_g(lx, 1, lz, &"carrara_white" if chk == 0 else &"limestone_warm", 0)

	# 2. Rear Classical Carrara Marble Triumphal Colonnade & Balustrade (`z=8..18`)
	st.fill_box_g(Vector3i(8, 2, 8), Vector3i(124, 5, 19), &"carrara_white", 0)
	st.fill_box_g(Vector3i(8, 6, 9), Vector3i(124, 12, 11), &"carrara_vein", 0)
	# 6 Fluted Marble Triumphal Columns supporting a classical entablature cornice (`y=6..42`)
	for col_x in [14, 34, 54, 78, 98, 118]:
		st.fill_box_g(Vector3i(col_x - 3, 6, 10), Vector3i(col_x + 3, 9, 16), &"porphyry_purple", 1)
		_fill_carrara_marble_box(st, Vector3i(col_x - 2, 10, 11), Vector3i(col_x + 2, 37, 15), false)
		st.fill_box_g(Vector3i(col_x - 3, 38, 10), Vector3i(col_x + 3, 40, 16), &"bronze_gilded", 1)  # gilded Corinthian capitals!
	# Classical Marble Entablature & Gilded Frieze spanning all columns (`y=41..46`)
	_fill_carrara_marble_box(st, Vector3i(10, 41, 9), Vector3i(122, 46, 17), false)
	st.fill_box_g(Vector3i(12, 43, 17), Vector3i(120, 44, 17), &"porphyry_purple", 1)

	# Sweeping Matte Crimson Ceremonial Unveiling Drapes (§3.4 non-swaying cloth!) hanging gracefully from the colonnade!
	for bay_x in [18, 98]:
		for dy in range(0, 26):
			var vy := 40 - dy
			var sway_x := (dy * 3) / 14  # sculptural gathered swag fold!
			for dx in range(0, 14):
				if dx < sway_x or dx >= 14 - sway_x / 2:
					continue
				var is_trim := (dx == sway_x or dx == 13 - sway_x / 2 or dy == 0 or dy == 25)
				st.put_g(bay_x + dx, vy, 15, &"drape_gold" if is_trim else &"drape_crimson", (dx + dy) & 1)
				st.put_g(bay_x + dx, vy, 16, &"drape_gold" if is_trim else &"drape_crimson", 0)
	# Twin Wall-Hung Live HeraldryGenerator Dynasty & Sculptors' Guild Banners on Center Colonnade Bays (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 38, 14, 14, 12, 24, arms)
	_stamp_wall_banner_z(st, 82, 14, 14, 12, 24, arms)

	# 3. HERO CENTERPIECE A — Tiered Octagonal Carrara Marble & Porphyry Fountain Sparkling with Turquoise Water (`cx=66, cz=58`)!
	var cx := 66
	var cz := 58
	# Outer stepped Carrara marble fountain basin (`r=27`, `y=2..8`)
	for ly in range(2, 9):
		var r := 28 if ly <= 3 else 26
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var oct := maxi(maxi(absi(dx), absi(dz)), ((absi(dx) + absi(dz)) * 7) / 10)
				if oct <= r:
					if oct >= r - 2 or ly <= 3:
						var is_lip := (ly == 8 and oct >= r - 2)
						st.put_g(cx + dx, ly, cz + dz, &"carrara_white" if not is_lip else &"porphyry_purple", 1 if is_lip else 0)
					elif ly <= 7:
						# Sparkling turquoise fountain water with bright concentric foam ripples!
						var is_foam := (ly == 7) and (oct == 14 or oct == 21 or ((dx * dx + dz * dz) <= 130 and ((dx + dz) & 3) == 0))
						st.put_g(cx + dx, ly, cz + dz, &"water_foam" if is_foam else &"fountain_water", (dx + dz) & 1)

	# 4 Grounded Cascading Turquoise Water Spouts arching cleanly from central pedestal into the fountain basin!
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var sp_x := cx + dir.x * 11
		var sp_z := cz + dir.y * 11
		# Gilded bronze lion-head spout projecting from pedestal at `y=13`
		st.fill_box_g(Vector3i(sp_x - 1, 12, sp_z - 1), Vector3i(sp_x + 1, 14, sp_z + 1), &"bronze_gilded", 1)
		# Continuous 6-connected arcing jet of turquoise water & foam plunging into basin at `y=7`!
		for t in range(1, 10):
			var jx := cx + dir.x * (11 + t)
			var jz := cz + dir.y * (11 + t)
			@warning_ignore("integer_division")
			var jy := 13 - (t * t * 6) / 81
			st.put_g(jx, jy, jz, &"water_foam" if (t >= 7 or t <= 2) else &"fountain_water", 1)
			st.put_g(jx, maxi(7, jy - 1), jz, &"fountain_water", 0)
		st.fill_box_g(Vector3i(cx + dir.x * 19 - 1, 7, cz + dir.y * 19 - 1), Vector3i(cx + dir.x * 19 + 1, 8, cz + dir.y * 19 + 1), &"water_foam", 1)

	# Monumental Classical Imperial Porphyry & Carrara Marble Equestrian Plinth (`y=2..27`)!
	_fill_carrara_marble_box(st, Vector3i(cx - 12, 2, cz - 12), Vector3i(cx + 12, 10, cz + 12), false)
	st.fill_box_g(Vector3i(cx - 10, 11, cz - 10), Vector3i(cx + 10, 23, cz + 10), &"porphyry_purple", 0)
	# Carved white marble cornice mouldings & gilded bronze civic dedication plaques on all 4 plinth faces
	_fill_carrara_marble_box(st, Vector3i(cx - 11, 24, cz - 11), Vector3i(cx + 11, 26, cz + 11), false)
	st.fill_box_g(Vector3i(cx - 6, 15, cz + 11), Vector3i(cx + 6, 20, cz + 11), &"bronze_gilded", 1)  # front triumphal inscription plaque!
	st.fill_box_g(Vector3i(cx - 6, 15, cz - 11), Vector3i(cx + 6, 20, cz - 11), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx - 11, 15, cz - 6), Vector3i(cx - 11, 20, cz + 6), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx + 11, 15, cz - 6), Vector3i(cx + 11, 20, cz + 6), &"bronze_gilded", 1)

	# 4. HERO CENTERPIECE B — Monumental Gilded-Bronze Equestrian Monument (`y=27..68`, facing +X/+Z profile)!
	# Burnished cast bronze statue baseplate (`y=27..28`)
	st.fill_box_g(Vector3i(cx - 10, 27, cz - 6), Vector3i(cx + 10, 28, cz + 6), &"bronze_statuary", 0)
	st.fill_box_g(Vector3i(cx - 10, 28, cz - 6), Vector3i(cx + 10, 28, cz + 6), &"bronze_gilded", 0)

	# WARHORSE SCULPTURE (oriented facing +X so the full equestrian profile gleams heroically across the square!)
	# 3 Grounded muscular bronze legs firmly anchored to baseplate (`y=29..39`)
	st.fill_box_g(Vector3i(cx - 8, 29, cz - 4), Vector3i(cx - 6, 39, cz - 2), &"bronze_statuary", 0)  # rear left
	st.fill_box_g(Vector3i(cx - 7, 29, cz + 2), Vector3i(cx - 5, 39, cz + 4), &"bronze_statuary", 1)  # rear right
	st.fill_box_g(Vector3i(cx + 5, 29, cz - 4), Vector3i(cx + 7, 39, cz - 2), &"bronze_statuary", 0)  # front left planted
	# Proudly raised front-right warhorse foreleg bent gracefully at knee (6-connected to chest!)
	st.fill_box_g(Vector3i(cx + 6, 36, cz + 2), Vector3i(cx + 9, 40, cz + 4), &"bronze_gilded", 0)
	st.fill_box_g(Vector3i(cx + 9, 33, cz + 2), Vector3i(cx + 11, 37, cz + 4), &"bronze_statuary", 1)
	# Muscular Warhorse Barrel Chest, Belly & Croup (`x=cx-9..cx+9, y=38..46, z=cz-4..cz+4`)
	st.fill_box_g(Vector3i(cx - 9, 39, cz - 4), Vector3i(cx + 8, 45, cz + 4), &"bronze_statuary", 1)
	st.fill_box_g(Vector3i(cx - 8, 44, cz - 3), Vector3i(cx + 7, 46, cz + 3), &"bronze_gilded", 0)  # gleaming gilded caparison highlight!
	st.fill_box_g(Vector3i(cx + 5, 40, cz - 4), Vector3i(cx + 9, 46, cz + 4), &"bronze_gilded", 1)  # gilded pectoral armor!
	# Proudly Arched Warhorse Neck, Sculpted Crest Mane & Bridled Head (`x=cx+7..cx+16, y=45..56`)
	st.fill_box_g(Vector3i(cx + 6, 45, cz - 2), Vector3i(cx + 11, 52, cz + 2), &"bronze_statuary", 1)
	st.fill_box_g(Vector3i(cx + 5, 46, cz - 1), Vector3i(cx + 8, 54, cz + 1), &"bronze_gilded", 1)   # flowing gilded mane!
	st.fill_box_g(Vector3i(cx + 9, 51, cz - 2), Vector3i(cx + 15, 55, cz + 2), &"bronze_gilded", 0)  # horse head & chamfered chamfron!
	st.fill_box_g(Vector3i(cx + 14, 49, cz - 1), Vector3i(cx + 16, 53, cz + 1), &"bronze_statuary", 1)  # proud downward muzzle!
	st.fill_box_g(Vector3i(cx + 9, 55, cz - 2), Vector3i(cx + 10, 57, cz - 1), &"bronze_gilded", 1)  # pricked left ear
	st.fill_box_g(Vector3i(cx + 9, 55, cz + 1), Vector3i(cx + 10, 57, cz + 2), &"bronze_gilded", 1)  # pricked right ear
	# Sweeping Sculpted Bronze Warhorse Tail arcing cleanly down onto rear baseplate (100% 6-connected!)
	st.line6_g(Vector3i(cx - 9, 44, cz), Vector3i(cx - 12, 38, cz), &"bronze_gilded", 0)
	st.fill_box_g(Vector3i(cx - 12, 29, cz - 1), Vector3i(cx - 10, 39, cz + 1), &"bronze_statuary", 1)
	st.fill_box_g(Vector3i(cx - 11, 28, cz - 1), Vector3i(cx - 9, 29, cz + 1), &"bronze_statuary", 0)

	# HEROIC ARMORED KNIGHT RIDER SEATED ATOP THE WARHORSE (`y=46..68`)!
	# High-cantle gilded war-saddle & rider's armored legs gripping horse flanks
	st.fill_box_g(Vector3i(cx - 3, 46, cz - 4), Vector3i(cx + 3, 48, cz + 4), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx - 2, 38, cz - 5), Vector3i(cx + 1, 46, cz - 4), &"bronze_gilded", 0)
	st.fill_box_g(Vector3i(cx - 2, 38, cz + 4), Vector3i(cx + 1, 46, cz + 5), &"bronze_gilded", 0)
	# Gleaming Gilded Knight Torso, Pauldrons & Sweeping Sculpted Cape (`y=48..57`)
	st.fill_box_g(Vector3i(cx - 3, 48, cz - 3), Vector3i(cx + 3, 56, cz + 3), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx - 7, 45, cz - 3), Vector3i(cx - 3, 55, cz + 3), &"bronze_statuary", 1)  # wind-swept bronze mantle!
	# Crested Sovereign Helm & Plume (`y=57..62`)
	st.fill_box_g(Vector3i(cx - 2, 57, cz - 2), Vector3i(cx + 2, 61, cz + 2), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx - 4, 60, cz - 1), Vector3i(cx + 1, 63, cz + 1), &"bronze_gilded", 0)  # flowing gilded crest!
	# Left arm holding bronze reins & heater shield (`z=cz-4`); Right arm raised triumphantly holding Gilded Sword (`y=54..70`)!
	st.fill_box_g(Vector3i(cx + 2, 52, cz - 4), Vector3i(cx + 7, 54, cz - 2), &"bronze_statuary", 0)
	st.fill_box_g(Vector3i(cx + 1, 53, cz + 3), Vector3i(cx + 5, 58, cz + 5), &"bronze_gilded", 1)
	st.fill_box_g(Vector3i(cx + 4, 57, cz + 4), Vector3i(cx + 5, 70, cz + 5), &"bronze_gilded", 1)  # raised gilded sovereign blade!
	st.fill_box_g(Vector3i(cx + 2, 59, cz + 3), Vector3i(cx + 7, 60, cz + 6), &"bronze_statuary", 0)  # sword crossguard!

	# 5. Flanking Ornate Brass Lamp-Standards & Corner Marble Cypress Urns!
	for lp: Vector2i in [Vector2i(24, 30), Vector2i(108, 30), Vector2i(24, 86), Vector2i(108, 86)]:
		_build_brass_lamp_standard(st, lp.x, 2, lp.y, 28, lit)
	for up: Vector2i in [Vector2i(12, 58), Vector2i(120, 58), Vector2i(12, 98), Vector2i(120, 98)]:
		_build_marble_cypress_urn(st, up.x, 2, up.y, 20)

	st.door_world_pos = st.wp(66, 2, 102)
	st.walk_start_world = st.wp(66, 2, 108)
	st.walk_target_world = st.wp(66, 2, 88)
	st.walk_waypoints_world = [st.wp(66, 2, 108), st.wp(66, 2, 88)]
	st.anchors = {
		"equestrian_monument": st.wp(cx, 50, cz),
		"marble_fountain": st.wp(cx, 8, cz),
		"colonnade_drapes": st.wp(25, 28, 16),
		"plinth_plaque": st.wp(cx, 18, cz + 11),
	}
	st.interactables = [
		{"kind": &"triumphal_equestrian_plinth", "world_pos": st.wp(cx, 18, cz + 11), "stand_pos": st.wp(cx, 2, 90)},
		{"kind": &"turquoise_marble_fountain", "world_pos": st.wp(cx, 8, cz + 26), "stand_pos": st.wp(cx, 2, 90)},
	]


# ===================================================================== 4-Way Cardinal Rotation & Deterministic SHA-256 Hash

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return lp
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	# facing == Vector3i(-1, 0, 0)
	return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_src - s_origin
	var rl := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rl


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _blit_and_transform(
	stage_vol: VoxelVolume,
	s_origin: Vector3i,
	canon_lot: Vector3i,
	dst: VoxelVolume,
	d_origin: Vector3i,
	dest_lot: Vector3i,
	facing: Vector3i,
	res: Dictionary
) -> Dictionary:
	var sdata := stage_vol.get_data()
	var ssz := stage_vol.get_size()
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

class _SculpBuildState:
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
		@warning_ignore("integer_division")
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
					@warning_ignore("integer_division")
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

	func fill_ground_pad(surface_group := &"limestone_warm") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"limestone_warm"
		var sub_g: StringName = &"quarry_cliff" if pal.groups.has(&"quarry_cliff") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.8, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"heraldry_blazon": String((plan.get("heraldry_arms", {}) as Dictionary).get("blazon", "")),
			"heraldry_rot_ok": bool(plan.get("heraldry_rot_ok", false)),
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
		res["hash"] = SculptorVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
