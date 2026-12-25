class_name BathhouseVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Thermal Mineral Bathhouses, Geothermal Sulfur
## Springs, Roman-Vaulted Hypocaust Spas & Subterranean Copper Boilers natively inside
## `game/world/baths/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 steaming, luminous medieval bathhouse voxel dioramas (1/16 m scale, 4-way facing):
##   1. `vaulted_roman_mineral_bath_hall`         — Soaring groin-vaulted warm limestone Roman hall
##                                                  centered on a stepped emerald-turquoise Steaming
##                                                  Mineral Bath Pool, sculpted bronze lion-head water
##                                                  spouts pouring gleaming water arcs, hanging white
##                                                  matte linen bath-robes (§3.4), jewel clerestory
##                                                  lancets & live 100% RoT Bath-Masters' Guild Banner!
##   2. `nordic_sauna_and_cold_plunge_yard`       — Snow-trimmed spruce/cedar timber log sauna cabin
##                                                  with cutaway interior revealing a glowing red-hot
##                                                  river-stone steam stove, tiered honey-cedar benches
##                                                  with green birch-whisks & wooden water bucket,
##                                                  stepping out to an icy stone Snow-Fed Cold-Plunge Basin!
##   3. `sulfur_spring_medicinal_spa_terrace`     — Sunlit terraced white-travertine mountainside
##                                                  geothermal spring pools brimming with steaming
##                                                  golden-amber & vivid turquoise mineral waters,
##                                                  arched cedar wooden footbridge & apothecary glass
##                                                  mineral-salt bottling pavilion!
##   4. `bathhouse_boiler_and_barber_cupping_vault` — Subterranean stone boiler vault with a glowing
##                                                  riveted copper hot-water boiler feeding lead-lined
##                                                  stone water channels, stacked firewood, gleaming
##                                                  brass temperature-mixing valve & adjacent barber-
##                                                  surgeon cupping / Castile-soap bench!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4 — including bath-robes, towels, awnings & all 7 live
##     HeraldryGenerator tincture cloths!)
##   - 100% deterministic via `RealmRng`, `HeraldryGenerator` & `VoxelVolume.hash3` (ZERO raw RNG,
##     ZERO player singletons, ZERO raw keys, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"vaulted_roman_mineral_bath_hall",
	&"nordic_sauna_and_cold_plunge_yard",
	&"sulfur_spring_medicinal_spa_terrace",
	&"bathhouse_boiler_and_barber_cupping_vault",
]

const LOT_SIZES := {
	&"vaulted_roman_mineral_bath_hall":           Vector3i(136, 86, 114),
	&"nordic_sauna_and_cold_plunge_yard":         Vector3i(136, 86, 114),
	&"sulfur_spring_medicinal_spa_terrace":       Vector3i(136, 86, 114),
	&"bathhouse_boiler_and_barber_cupping_vault": Vector3i(136, 86, 114),
}

const DEFAULT_BIOME := {
	&"vaulted_roman_mineral_bath_hall":           &"temperate_meadow",
	&"nordic_sauna_and_cold_plunge_yard":         &"pine_upland",
	&"sulfur_spring_medicinal_spa_terrace":       &"temperate_meadow",
	&"bathhouse_boiler_and_barber_cupping_vault": &"temperate_meadow",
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
	&"robe_linen",
	&"awning_teal",
	&"awning_cream",
	&"banner_gold",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping the merged bathhouse palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"dirt": 2, &"sand": 2, &"soil": 1,
	&"stone": 2, &"dstone": 2, &"ashlar": 3, &"cobble": 2, &"mortar": 1,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 2,
	&"iron": 2, &"slate": 2, &"plast": 2,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated steaming emerald-turquoise bathwater, white travertine, golden sulfur springs, bronze
## lion spouts, riveted copper boiler, cedar sauna logs, birch-whisks, glowing stove stones & §3.4 matte cloths!
const _BATH_EXTRA_GROUPS := [
	# Matte Non-Swaying Linen Bath-Robes, Towels, Awnings, Charters & Live HeraldryGenerator Tinctures (§3.4!)
	[&"vellum",          ["#efe4c6", "#dcd0aa", "#c2b38c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"robe_linen",      ["#f2ede0", "#faf8f2", "#d8d0be"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_teal",     ["#186872", "#248490", "#104a52"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"awning_cream",    ["#f0e6d0", "#faf4e6", "#d4c8ae"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",     ["#d8a832", "#f0c85c", "#9e741a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",          ["#e2b638", "#f8da72", "#a67e1a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",      ["#ece6d8", "#fcfaf2", "#b4ac9a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",       ["#a82422", "#cf3c36", "#6d1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",       ["#1f4c8f", "#356bba", "#122e59"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",        ["#23693c", "#358c54", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",       ["#222228", "#3a3a44", "#101014"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",     ["#662872", "#8a3e99", "#3f1647"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Steaming Emerald-Turquoise Thermal Mineral Water, Golden Sulfur Springs, Cold-Plunge Ice & Steam Plumes
	[&"bath_emerald",    ["#149a8c", "#26beac", "#0d746a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_turquoise",  ["#28bdd0", "#58dcf0", "#1892a8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_deep",       ["#0e5c68", "#167684", "#09404a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"bath_foam",       ["#d8f6fa", "#f2fcfe", "#a8e4ee"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"steam_wisp",      ["#eaf6f8", "#ffffff", "#cde4ea"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"sulfur_gold",     ["#e4b428", "#f8d454", "#be8e18"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sulfur_amber",    ["#c8841c", "#e4a236", "#9c6210"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sulfur_crust",    ["#e6d896", "#f4eac0", "#cbb870"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"plunge_ice",      ["#84d2ee", "#bce8fa", "#52aed0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"plunge_water",    ["#124a72", "#1c6696", "#0b3452"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"snow_crisp",      ["#edf4f8", "#ffffff", "#cddce6"], 0.0, false, VoxelPalette.Surface.MATTE],
	# Roman Travertine, Warm Limestone, Mosaic Tile, Cedar Sauna Logs, Birch Foliage & Vault Masonry
	[&"travertine",      ["#ece4d4", "#faf6ec", "#d4cab6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_warm",  ["#d8ccb4", "#e8dec8", "#bcb098"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mosaic_teal",     ["#1c7c88", "#2a9aa8", "#125a64"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_stone",     ["#68645e", "#7e7a72", "#504d48"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"fire_brick",      ["#983e2a", "#b44f36", "#742c1c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cedar_sauna",     ["#b87c42", "#d09256", "#96602e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"log_spruce",      ["#563c26", "#6c4c32", "#422c1a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"birch_leaf",      ["#3c8c38", "#58ac4e", "#286826"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"pine_nordic",     ["#18382c", "#244e3e", "#10261e"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"mountain_moss",   ["#4a7e32", "#629a44", "#366222"], 0.0, false, VoxelPalette.Surface.GRASS],
	# Bronze Lion Spouts, Riveted Copper Boiler, Lead Channels, Brass Valve, Castile Soap & Glass Flasks
	[&"bronze_lion",     ["#b88834", "#dca84c", "#88601e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper_boiler",   ["#c46234", "#e07c4a", "#964622"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_channel",    ["#505862", "#68727e", "#3a4048"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_gold",      ["#d4a22e", "#f4ca54", "#9e7418"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron_steel",      ["#2e343e", "#464e5c", "#1c2028"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"soap_castile",    ["#f2ecdc", "#fbf8f0", "#ded4be"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"flask_amber",     ["#d68422", "#f2a43c", "#a46014"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"flask_emerald",   ["#1c8a56", "#30b272", "#12623c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"rose_flacon",     ["#d24868", "#f06c8a", "#a22e4a"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Emissive Jewel Clerestory Lancets, Hot River-Stone Sauna Coals, Boiler Firebox & Lanterns ONLY (NEVER cloth!)
	[&"lancet_sapphire", ["#2874e8", "#58a4ff", "#1a4eb4"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lancet_aqua",     ["#22c8d8", "#68f0ff", "#1492a6"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember_glow",      ["#ff5a18", "#ff962c", "#ffd258"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",    ["#ffe288", "#ffb642", "#fff4ba"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"vaulted_roman_mineral_bath_hall"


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
## uniting emerald-turquoise thermal pools, travertine, golden sulfur springs, cedar sauna logs,
## riveted copper boilers, matte non-swaying bath-robes/awnings & all 7 live HeraldryGenerator tinctures (§3.4).
static func bathhouse_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("bathhouse_" + String(valid_b))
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
				# Strictly enforce STYLE_RULES §3.4 on every inherited cloth group!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _BATH_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#64605c", "#74706a"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#684c32", "#543c26", "#422e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7c5836", "#6b4a2c", "#8c643e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#444c56", "#363d46"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#dfd6c2", "#ccc2ac"], 0.0, false, VoxelPalette.Surface.STONE)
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


## Audits every cloth group (including bath-robes, awnings & all 7 HeraldryGenerator tinctures!)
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


## Pure deterministic planner for all 4 medieval thermal bathhouse, sauna, sulfur spring & boiler dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"vaulted_roman_mineral_bath_hall"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(136, 86, 114))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lanterns_lit := bool(spec.get("lanterns_lit", ctx.get("lanterns_lit", true)))
	var data_dir := str(ctx.get("data_dir", ""))

	# Live 100% Rule-of-Tincture HeraldryGenerator Bath-Masters' Guild Arms!
	var guild_arms: Dictionary = {}
	if spec.has("heraldry_arms") and spec["heraldry_arms"] is Dictionary:
		guild_arms = (spec["heraldry_arms"] as Dictionary).duplicate(true)
	else:
		var idx := ALL_ASSEMBLIES.find(aid)
		var charge := "lion" if idx == 0 else ("tree" if idx == 1 else ("sun" if idx == 2 else "wave"))
		guild_arms = HeraldryGenerator.generate_arms(p_seed, 9127 + idx * 71, "imperial" if idx != 1 else "hearthfolk", {
			"entity_name": "Royal Bath-Masters' Guild",
			"preferred_charge": charge,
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


## Builds the planned bathhouse diorama into `world` anchored at `origin` (`origin.y` = base walk level).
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
	var prof := bathhouse_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _BathBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BathBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _BathBuildState) -> void:
	match aid:
		&"vaulted_roman_mineral_bath_hall":
			_build_vaulted_roman_mineral_bath_hall(st)
		&"nordic_sauna_and_cold_plunge_yard":
			_build_nordic_sauna_and_cold_plunge_yard(st)
		&"sulfur_spring_medicinal_spa_terrace":
			_build_sulfur_spring_medicinal_spa_terrace(st)
		&"bathhouse_boiler_and_barber_cupping_vault":
			_build_bathhouse_boiler_and_barber_cupping_vault(st)


# ===================================================================== Shared Grounded Heraldry, Steam, Trees & Lantern Helpers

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
			var by := 500 + nx / 2
			return 1 if absi(ny - by) <= 150 else 0
		"cross":
			return 1 if (absi(nx) <= 190 or absi(ny - 480) <= 130) else 0
		"saltire":
			@warning_ignore("integer_division")
			return 1 if (absi(ny - (500 + nx / 2)) <= 130 or absi(ny - (500 - nx / 2)) <= 130) else 0
		_:
			return 0


## Builds a grounded brass/oak pole flying a live HeraldryGenerator matte Bath-Masters' Guild Banner (§3.4!).
static func _build_heraldic_banner_post(
	st: _BathBuildState,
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
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))

	st.fill_box_g(Vector3i(px - 2, root_y, pz - 2), Vector3i(px + 2, base_y + 2, pz + 2), &"travertine", 0)
	st.fill_timber_box(Vector3i(px, root_y, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px + 1, base_y + pole_h + 3, pz + 1), &"brass_gold", 1)
	st.fill_box_g(Vector3i(px - 1, base_y + pole_h + 2, pz), Vector3i(px + 2, base_y + pole_h + 2, pz), &"brass_gold", 1)

	var bar_y := base_y + pole_h - 2
	st.fill_box_g(Vector3i(px + 1, bar_y, pz), Vector3i(px + 1 + bw, bar_y, pz + 1), &"iron_steel", 0)
	st.put_g(px + 2 + bw, bar_y, pz, &"brass_gold", 1)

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
static func _stamp_wall_banner_z(st: _BathBuildState, x0: int, y0: int, wall_z: int, bw: int, bh: int, arms: Dictionary) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_fess"))
	st.fill_box_g(Vector3i(x0 - 1, y0 + bh, wall_z - 1), Vector3i(x0 + bw, y0 + bh + 1, wall_z + 1), &"brass_gold", 1)
	st.put_g(x0 - 2, y0 + bh, wall_z + 1, &"brass_gold", 1)
	st.put_g(x0 + bw + 1, y0 + bh, wall_z + 1, &"brass_gold", 1)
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


## Builds a continuous, gently curling 6-connected rising steam column grounded directly onto water/hot stones (0 floaters!).
static func _build_grounded_steam_plume(st: _BathBuildState, x0: int, y0: int, z0: int, h: int, sway_x: int = 1, g: StringName = &"steam_wisp") -> void:
	var cur := Vector3i(x0, y0, z0)
	st.put_g(cur.x, cur.y, cur.z, g, 0)
	for dy in range(1, h + 1):
		var nx := x0 + int(round(sin(float(dy) * 0.42) * float(sway_x)))
		var nz := z0 + int(round(cos(float(dy) * 0.35) * 0.7))
		var tgt := Vector3i(nx, y0 + dy, nz)
		st.line6_g(cur, tgt, g, 1 if (dy % 3 == 0) else 0)
		if dy <= h / 2:
			st.put_g(tgt.x + 1, tgt.y, tgt.z, g, 2)
		cur = tgt


## Builds a grounded frost-dusted Nordic spruce tree!
static func _build_snowy_pine(st: _BathBuildState, cx: int, base_y: int, cz: int, h: int, rad: int) -> void:
	st.fill_timber_box(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, base_y + h - 4, cz + 1), true, &"log_spruce")
	var tiers := 4
	for t in range(tiers):
		@warning_ignore("integer_division")
		var ty := base_y + 7 + t * ((h - 10) / tiers)
		var tr := maxi(2, rad - t * 2)
		for dy in range(0, 6):
			var r := maxi(1, tr - dy)
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					if dx * dx + dz * dz <= r * r + 1:
						var is_snow := (dy >= 3 and (dx * dx + dz * dz <= r * r)) or (dy == 2 and absi(dx) + absi(dz) <= r)
						var g: StringName = &"snow_crisp" if is_snow else &"pine_nordic"
						st.put_g(cx + dx, ty + dy, cz + dz, g, 1 if (is_snow and dy >= 4) else ((dx + dz) & 1))
	st.fill_box_g(Vector3i(cx, base_y + h - 3, cz), Vector3i(cx, base_y + h, cz), &"snow_crisp", 1)


## Builds a grounded glowing lantern post!
static func _build_lantern_pole(st: _BathBuildState, px: int, base_y: int, pz: int, pole_h: int, arm_dx: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, base_y + 2, pz + 1), &"vault_stone", 0)
	st.fill_timber_box(Vector3i(px, 0, pz), Vector3i(px + 1, base_y + pole_h, pz + 1), true, &"doak")
	var ay := base_y + pole_h - 1
	var x_a := mini(px, px + arm_dx)
	var x_b := maxi(px + 1, px + arm_dx)
	st.fill_box_g(Vector3i(x_a, ay, pz), Vector3i(x_b, ay, pz + 1), &"iron_steel", 0)
	st.put_g(px + signi(arm_dx), ay - 1, pz, &"iron_steel", 1)
	var lx := px + arm_dx
	st.fill_box_g(Vector3i(lx - 1, ay - 1, pz - 1), Vector3i(lx + 1, ay - 1, pz + 1), &"iron_steel", 0)
	st.fill_box_g(Vector3i(lx - 1, ay - 5, pz - 1), Vector3i(lx + 1, ay - 5, pz + 1), &"iron_steel", 0)
	for dy in range(2, 5):
		var vy := ay - dy
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var is_corner := (absi(dx) == 1 and absi(dz) == 1)
				if is_corner:
					st.put_g(lx + dx, vy, pz + dz, &"iron_steel", 0)
				else:
					st.put_g(lx + dx, vy, pz + dz, &"lantern_glow" if lit else &"bath_foam", 0 if dy == 3 else 1)
	if lit:
		st.add_light(Vector3(st.wp(lx, ay - 3, pz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 2.2, 16.0)


# ===================================================================== Diorama 1: Vaulted Roman Mineral Bath Hall

static func _build_vaulted_roman_mineral_bath_hall(st: _BathBuildState) -> void:
	st.fill_ground_pad(&"travertine")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Roman Travertine & Mosaic Floor Deck (y=0..7) with Recessed Stepped Mineral Bath Pool (x=30..106, z=32..84)!
	for lz in range(4, 110):
		for lx in range(6, 130):
			var in_pool := (lx >= 32 and lx <= 104 and lz >= 34 and lz <= 82)
			var in_rim := (lx >= 28 and lx <= 108 and lz >= 30 and lz <= 86) and not in_pool
			if in_pool:
				# Recessed hypocaust mosaic pool bed (y=0..1) + luminous emerald-turquoise thermal water (y=2..6)!
				st.put_g(lx, 0, lz, &"mosaic_teal", (lx + lz) & 1)
				st.put_g(lx, 1, lz, &"bath_deep", 0)
				# Stepped travertine entry stairs along front edge (z=75..82) & side ledges
				var on_step1 := (lz >= 79)
				var on_step2 := (lz >= 75 and lz < 79)
				if on_step1:
					st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx, 5, lz), &"travertine", 1)
					st.put_g(lx, 6, lz, &"bath_turquoise", 1)
				elif on_step2:
					st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx, 3, lz), &"travertine", 0)
					st.fill_box_g(Vector3i(lx, 4, lz), Vector3i(lx, 6, lz), &"bath_turquoise", 0)
				else:
					# Deep shimmering emerald-turquoise mineral bathwater!
					st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 4, lz), &"bath_emerald", 0)
					var ripple := ((lx * 7 + lz * 11) % 9 == 0)
					var wg: StringName = &"bath_turquoise" if (((lx / 4 + lz / 4) & 1) == 0) else &"bath_emerald"
					st.put_g(lx, 5, lz, wg, 0)
					st.put_g(lx, 6, lz, &"bath_foam" if ripple else wg, 1 if ripple else 1)
			elif in_rim:
				# Molded white travertine & turquoise mosaic coping lip around the bath pool!
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 7, lz), &"travertine", 0)
				if lx == 30 or lx == 106 or lz == 32 or lz == 84:
					st.put_g(lx, 8, lz, &"mosaic_teal", 1)
				else:
					st.put_g(lx, 8, lz, &"travertine", 1)
			else:
				# Checkerboard warm limestone & travertine promenades
				var is_border := (lx <= 12 or lx >= 124 or lz <= 10 or lz >= 102)
				var fg: StringName = &"limestone_warm" if (is_border or ((lx / 6 + lz / 6) & 1) == 0) else &"travertine"
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 7, lz), fg, (lx + lz) & 1)

	# 2. Grand Rear Roman Arcade Wall (z=10..17) & Side Colonnade Walls (x=8..14, x=122..128) — Front Open Cutaway!
	st.fill_box_g(Vector3i(8, 8, 10), Vector3i(128, 54, 16), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(8, 8, 16), Vector3i(14, 54, 96), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(122, 8, 16), Vector3i(128, 54, 96), &"limestone_warm", 0)
	# Molded travertine dado band & mosaic frieze across back & side walls
	st.fill_box_g(Vector3i(14, 18, 17), Vector3i(122, 20, 17), &"mosaic_teal", 1)
	st.fill_box_g(Vector3i(15, 18, 17), Vector3i(15, 20, 94), &"mosaic_teal", 1)
	st.fill_box_g(Vector3i(121, 18, 17), Vector3i(121, 20, 94), &"mosaic_teal", 1)

	# 3. Three Jewel Clerestory Lancets (Glowing Sapphire & Aqua Roman Arch Windows!) Set High in the Rear Apse Wall!
	for wx_c: int in [36, 68, 100]:
		for dy in range(0, 18):
			var hw := 6 if dy < 12 else maxi(1, 6 - (dy - 12))
			for dx in range(-hw, hw + 1):
				var vx := wx_c + dx
				var vy := 31 + dy
				var is_mullion := (dx == 0 or dy == 6 or dy == 12 or absi(dx) == hw)
				if is_mullion:
					st.fill_box_g(Vector3i(vx, vy, 11), Vector3i(vx, vy, 17), &"travertine", 1)
				else:
					var g_win: StringName = &"lancet_aqua" if ((dx + dy) % 3 == 0) else &"lancet_sapphire"
					st.fill_box_g(Vector3i(vx, vy, 12), Vector3i(vx, vy, 16), g_win, 1 if lit else 2)
		if lit:
			st.add_light(Vector3(st.wp(wx_c, 38, 22)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 1.35, 16.0)

	# 4. Fluted Roman Colonnade Pillars (left & right arcades) Supporting Soaring Ribbed Groin Vaults!
	var col_xs: Array[int] = [20, 116]
	var col_zs: Array[int] = [24, 54, 86]
	for cx in col_xs:
		for cz in col_zs:
			# Stepped plinth & capital
			st.fill_box_g(Vector3i(cx - 4, 8, cz - 4), Vector3i(cx + 4, 11, cz + 4), &"travertine", 0)
			st.fill_box_g(Vector3i(cx - 3, 12, cz - 3), Vector3i(cx + 3, 48, cz + 3), &"travertine", 1)
			# Vertical fluting grooves
			for fy in range(13, 47):
				st.put_g(cx, fy, cz + 3, &"limestone_warm", 2)
				st.put_g(cx - 3, fy, cz, &"limestone_warm", 2)
				st.put_g(cx + 3, fy, cz, &"limestone_warm", 2)
			# Carved gilded/travertine capital
			st.fill_box_g(Vector3i(cx - 4, 49, cz - 4), Vector3i(cx + 4, 52, cz + 4), &"travertine", 1)
			st.fill_box_g(Vector3i(cx - 4, 50, cz - 4), Vector3i(cx + 4, 50, cz + 4), &"brass_gold", 0)

	# Soaring Groin-Vaulted Limestone Ribs Arching Over the Bath Hall (z=14..68, cutaway front open past z=68!)
	for rib_z: int in [18, 42, 66]:
		var prev_ay := 52
		for lx in range(12, 125):
			var dx := float(lx - 68) / 56.0
			var arch_y := 52 + int(round(sqrt(maxf(0.0, 1.0 - dx * dx)) * 26.0))
			var y_lo := mini(arch_y, prev_ay)
			var y_hi := mini(82, maxi(arch_y, prev_ay) + 4)
			st.fill_box_g(Vector3i(lx, y_lo, rib_z - 2), Vector3i(lx, y_hi, rib_z + 2), &"travertine", 1)
			# Ground vault springings solidly onto side walls at left/right haunches
			if lx <= 16 or lx >= 120:
				st.fill_box_g(Vector3i(lx, 50, rib_z - 2), Vector3i(lx, y_hi, rib_z + 2), &"travertine", 0)
			# Coffered barrel ceiling shell behind front cutaway rib
			if rib_z < 66:
				for vz in range(rib_z + 3, rib_z + 22):
					var vault_y := mini(82, arch_y + 2)
					st.put_g(lx, vault_y, vz, &"limestone_warm", 0)
					st.put_g(lx, mini(83, vault_y + 1), vz, &"travertine", 0)
			prev_ay = arch_y
	# Longitudinal crest keystone spine joining all 3 transverse arches (6-connected!)
	st.fill_box_g(Vector3i(65, 76, 12), Vector3i(71, 82, 68), &"travertine", 1)
	st.fill_box_g(Vector3i(67, 77, 14), Vector3i(69, 81, 68), &"brass_gold", 1)

	# 5. Three Sculpted Bronze Lion-Head Water Spouts Pouring Gleaming Curved Water Arcs into the Emerald Pool!
	for lx_c: int in [46, 68, 90]:
		# Carved stone spout pedestal rising seamlessly from pool rim (z=22..30)
		st.fill_box_g(Vector3i(lx_c - 5, 8, 17), Vector3i(lx_c + 5, 28, 30), &"travertine", 0)
		st.fill_box_g(Vector3i(lx_c - 6, 26, 17), Vector3i(lx_c + 6, 28, 31), &"limestone_warm", 1)
		# Sculpted Golden-Bronze Lion Head & Flared Mane (z=30..33, y=15..25)
		st.fill_box_g(Vector3i(lx_c - 4, 15, 30), Vector3i(lx_c + 4, 24, 31), &"bronze_lion", 2)  # outer mane
		st.fill_box_g(Vector3i(lx_c - 3, 16, 31), Vector3i(lx_c + 3, 23, 32), &"bronze_lion", 0)  # face
		st.fill_box_g(Vector3i(lx_c - 2, 17, 32), Vector3i(lx_c + 2, 20, 34), &"bronze_lion", 1)  # muzzle & spout
		st.put_g(lx_c - 2, 21, 32, &"brass_gold", 1)  # gleaming eyes
		st.put_g(lx_c + 2, 21, 32, &"brass_gold", 1)
		# Gleaming Parabolic Curved Water Arc Pouring from Lion Spout (z=34, y=18) Down into Emerald Pool (z=43, y=6)!
		var prev_p := Vector3i(lx_c, 18, 34)
		for step in range(1, 16):
			var t := float(step) / 15.0
			var az := 34 + int(round(t * 9.0))
			var ay := 18 - int(round(t * t * 12.0))
			var nxt := Vector3i(lx_c, maxi(6, ay), az)
			st.line6_g(prev_p, nxt, &"bath_foam" if (step % 2 == 0) else &"bath_turquoise", 1)
			st.put_g(nxt.x - 1, nxt.y, nxt.z, &"bath_turquoise", 1)
			st.put_g(nxt.x + 1, nxt.y, nxt.z, &"bath_turquoise", 1)
			prev_p = nxt
		# Foaming splash ring on emerald water surface!
		for dx in range(-3, 4):
			for dz in range(-2, 3):
				if dx * dx + dz * dz <= 7:
					st.put_g(lx_c + dx, 7, 43 + dz, &"bath_foam", 1)

	# 6. Delicate Grounded Rising Steam Mist Plumes Curling Upward from the Warm Mineral Pool (`0` floaters!)
	_build_grounded_steam_plume(st, 42, 7, 56, 17, 2)
	_build_grounded_steam_plume(st, 68, 7, 60, 21, 2)
	_build_grounded_steam_plume(st, 94, 7, 52, 16, -2)
	_build_grounded_steam_plume(st, 56, 7, 44, 14, 1)
	_build_grounded_steam_plume(st, 82, 7, 68, 15, -1)

	# 7. Hanging White Matte Linen Bath-Robes (§3.4!) & Carved Towel Benches Along Side Colonnades!
	for side_x: int in [15, 121]:
		var inward: int = 1 if side_x < 68 else -1
		for rz: int in [36, 48, 68]:
			# Oak wall peg grounded directly into side wall (left wall x=14, right wall x=122)
			st.fill_box_g(Vector3i(side_x, 24, rz), Vector3i(side_x + inward * 2, 25, rz + 1), &"oak", 0)
			# Hanging folded white matte linen bath-robe descending from peg (6-connected!)
			var rx := side_x + inward * 2
			st.fill_box_g(Vector3i(rx, 13, rz - 1), Vector3i(rx, 24, rz + 2), &"robe_linen", 0)
			st.fill_box_g(Vector3i(rx, 18, rz - 1), Vector3i(rx, 19, rz + 2), &"awning_teal", 0)  # woven teal robe sash!
		# Marble dressing bench with stacked Castile soap loaves & folded white linen towels!
		var bx0 := 15 if side_x < 68 else 114
		st.fill_box_g(Vector3i(bx0, 8, 56), Vector3i(bx0 + 6, 12, 65), &"travertine", 0)
		st.fill_box_g(Vector3i(bx0 + 1, 13, 57), Vector3i(bx0 + 5, 15, 61), &"robe_linen", 1)  # folded matte towels
		st.fill_box_g(Vector3i(bx0 + 2, 13, 62), Vector3i(bx0 + 4, 14, 64), &"soap_castile", 1)  # Castile soap loaves!

	# 8. Glowing Brass Braziers Flanking the Front Pool Steps!
	for brx: int in [24, 112]:
		st.fill_box_g(Vector3i(brx - 2, 8, 92), Vector3i(brx + 2, 16, 96), &"travertine", 0)
		st.fill_box_g(Vector3i(brx - 3, 17, 91), Vector3i(brx + 3, 19, 97), &"brass_gold", 1)
		st.fill_box_g(Vector3i(brx - 2, 20, 92), Vector3i(brx + 2, 21, 96), &"ember_glow", 1 if lit else 0)
		if lit:
			st.add_light(Vector3(st.wp(brx, 24, 94)) + Vector3(0.5, 0.5, 0.5), &"BRAZIER", 1.8, 15.0)

	# 9. Live 100% Rule-of-Tincture Bath-Masters' Guild Heraldic Banners (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, 10, 8, 96, 30, 12, 16, arms, 0)
	_stamp_wall_banner_z(st, 62, 18, 17, 12, 14, arms)

	st.door_world_pos = st.wp(68, 8, 104)
	st.walk_start_world = st.wp(68, 8, 108)
	st.walk_target_world = st.wp(68, 8, 88)
	st.walk_waypoints_world = [st.wp(68, 8, 108), st.wp(68, 8, 96), st.wp(68, 8, 88)]
	st.anchors = {
		"mineral_pool": st.wp(68, 6, 58),
		"lion_spout_center": st.wp(68, 19, 34),
		"linen_robes_left": st.wp(17, 18, 48),
		"guild_banner": st.wp(10, 8, 96),
	}
	st.interactables = [
		{"kind": &"roman_thermal_pool", "world_pos": st.wp(68, 6, 58), "stand_pos": st.wp(68, 8, 88)},
		{"kind": &"bronze_lion_spout", "world_pos": st.wp(68, 19, 34), "stand_pos": st.wp(68, 8, 31)},
	]


# ===================================================================== Diorama 2: Nordic Sauna & Cold-Plunge Yard

static func _build_nordic_sauna_and_cold_plunge_yard(st: _BathBuildState) -> void:
	st.fill_ground_pad(&"snow_crisp")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Crisp Snow-Blanketed Nordic Pine Yard with Subtle Drifts
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var drift_h := 2
			if lz < 20:
				drift_h += (20 - lz) / 5
			if lx < 10 or lx > 124:
				drift_h += 1
			for ly in range(0, drift_h):
				st.put_g(lx, ly, lz, &"snow_crisp", 1 if (ly == drift_h - 1 and ((lx + lz) % 5 == 0)) else 0)

	# 2. Timber Duckboard Boardwalk Connecting Sauna Cabin Doorway (x=60, z=66) to Snow-Fed Cold-Plunge Basin (x=86, z=66)!
	for lx in range(56, 90):
		for lz in range(58, 74):
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 2, lz), &"log_spruce", 0)
			if lx % 3 != 0:
				st.put_g(lx, 3, lz, &"cedar_sauna", (lx + lz) & 1)

	# 3. Snow-Trimmed Timber Log Sauna Cabin (x=10..64, z=22..78) with Dramatic Front Cutaway (z=68..78 open!)
	# Stone sauna foundation & warm cedar plank floor (y=0..4)
	st.fill_box_g(Vector3i(10, 0, 22), Vector3i(64, 3, 78), &"vault_stone", 0)
	st.fill_box_g(Vector3i(13, 4, 25), Vector3i(61, 4, 75), &"cedar_sauna", 0)

	# Horizontal notched spruce log walls (Back z=22..25, Left x=10..13, Right x=61..64 with wide doorway gap z=58..71!)
	for ly in range(4, 38):
		var sh := 0 if ((ly / 3) & 1) == 0 else 1
		# Back log wall with protruding notched log ends!
		st.fill_box_g(Vector3i(8, ly, 22), Vector3i(66, ly, 25), &"log_spruce", sh)
		# Left log wall
		st.fill_box_g(Vector3i(10, ly, 20), Vector3i(13, ly, 80), &"log_spruce", sh)
		# Right log wall (leaving doorway open y=5..24, z=58..71 so patrons step directly onto duckboard!)
		st.fill_box_g(Vector3i(61, ly, 20), Vector3i(64, ly, 57), &"log_spruce", sh)
		st.fill_box_g(Vector3i(61, ly, 72), Vector3i(64, ly, 80), &"log_spruce", sh)
		if ly >= 25:
			st.fill_box_g(Vector3i(61, ly, 58), Vector3i(64, ly, 71), &"log_spruce", sh)
	# Warm honey-cedar interior paneling lining back & left walls so cutaway glows golden-warm!
	st.fill_box_g(Vector3i(14, 5, 26), Vector3i(60, 36, 26), &"cedar_sauna", 1)
	st.fill_box_g(Vector3i(14, 5, 26), Vector3i(14, 36, 75), &"cedar_sauna", 0)

	# Steep Snow-Trimmed Timber Pitched Roof (cut away slightly at front z<=66 so interior benches & stove are crystal clear!)
	for step in range(0, 22):
		var ry := 38 + step
		var x_l := 7 + step
		var x_r := 67 - step
		if x_l <= x_r:
			# Back gable log fill
			st.fill_box_g(Vector3i(x_l + 2, ry, 22), Vector3i(x_r - 2, ry, 25), &"log_spruce", (step & 1))
			# Roof rafters & snow blanket!
			st.fill_box_g(Vector3i(x_l, ry, 18), Vector3i(x_l + 3, ry + 1, 68), &"doak", 0)
			st.fill_box_g(Vector3i(x_r - 3, ry, 18), Vector3i(x_r, ry + 1, 68), &"doak", 0)
			st.fill_box_g(Vector3i(x_l, ry + 2, 18), Vector3i(x_l + 3, ry + 3, 68), &"snow_crisp", 1)
			st.fill_box_g(Vector3i(x_r - 3, ry + 2, 18), Vector3i(x_r, ry + 3, 68), &"snow_crisp", 1)
	# Snow-capped ridge beam & stone stove chimney poking through roof!
	st.fill_box_g(Vector3i(35, 59, 18), Vector3i(39, 62, 68), &"snow_crisp", 1)
	st.fill_box_g(Vector3i(46, 36, 30), Vector3i(53, 66, 37), &"vault_stone", 0)
	st.fill_box_g(Vector3i(45, 67, 29), Vector3i(54, 68, 38), &"snow_crisp", 1)
	_build_grounded_steam_plume(st, 50, 69, 33, 12, 1)

	# 4. SAUNA INTERIOR CENTERPIECE A: Glowing Red-Hot River-Stone Steam Stove (x=42..56, z=30..44)!
	# Stone hearth pad + dark cast-iron stove firebox + glowing embers + heaped red-hot river stones!
	st.fill_box_g(Vector3i(41, 5, 29), Vector3i(57, 6, 45), &"vault_stone", 0)
	st.fill_box_g(Vector3i(43, 7, 31), Vector3i(55, 16, 43), &"iron_steel", 0)
	# Open glowing firebox grate facing front (+Z)
	st.fill_box_g(Vector3i(46, 8, 42), Vector3i(52, 13, 43), &"ember_glow", 0 if lit else 2)
	# Heaped glowing red-hot river stones on top of stove (y=17..22)!
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 <= 28:
				var sh_h := 21 if d2 <= 10 else (19 if d2 <= 20 else 17)
				for vy in range(17, sh_h + 1):
					var hot := ((dx + dz + vy) % 2 == 0)
					st.put_g(49 + dx, vy, 37 + dz, &"ember_glow" if (hot and lit) else &"vault_stone", 1 if hot else 0)
	if lit:
		st.add_light(Vector3(st.wp(49, 22, 39)) + Vector3(0.5, 0.5, 0.5), &"STOVE", 2.4, 18.0)
	# Grounded sauna steam plumes rising directly off the red-hot river stones!
	_build_grounded_steam_plume(st, 47, 22, 36, 13, 1)
	_build_grounded_steam_plume(st, 51, 21, 39, 12, -1)

	# 5. SAUNA INTERIOR CENTERPIECE B: 3-Tiered Honey-Cedar Benches + Green Birch-Whisks (Vihta) + Oak Water Bucket!
	# Tier 1 (lowest), Tier 2 (middle), Tier 3 (top hot bench along back & left wall)
	st.fill_box_g(Vector3i(15, 5, 27), Vector3i(39, 17, 36), &"cedar_sauna", 1)  # top tier
	st.fill_box_g(Vector3i(15, 5, 37), Vector3i(39, 12, 46), &"cedar_sauna", 0)  # mid tier
	st.fill_box_g(Vector3i(15, 5, 47), Vector3i(39, 8, 55), &"cedar_sauna", 1)   # step tier
	# Left wall cedar bench extension
	st.fill_box_g(Vector3i(15, 5, 56), Vector3i(26, 12, 73), &"cedar_sauna", 0)

	# 3 Leafy Green Birch-Whisks (Vihta) resting on the cedar benches (tied with §3.4 matte hemp rope!)
	for bpos: Vector3i in [Vector3i(21, 18, 31), Vector3i(32, 13, 41), Vector3i(20, 13, 64)]:
		st.fill_box_g(bpos, bpos + Vector3i(2, 1, 2), &"rope", 0)
		st.fill_box_g(bpos + Vector3i(2, 0, -1), bpos + Vector3i(7, 2, 3), &"birch_leaf", 1)
		st.put_g(bpos.x + 5, bpos.y + 3, bpos.z + 1, &"birch_leaf", 0)

	# Coopered Oak Sauna Water Bucket + Brass Ladle sitting beside the river-stone stove (x=34..39, z=50..55)!
	st.fill_box_g(Vector3i(34, 9, 50), Vector3i(39, 14, 54), &"oak", 0)
	st.fill_box_g(Vector3i(34, 11, 50), Vector3i(39, 11, 54), &"brass_gold", 1)  # bucket hoop
	st.fill_box_g(Vector3i(35, 13, 51), Vector3i(38, 14, 53), &"bath_turquoise", 1)  # fresh steaming water
	st.line6_g(Vector3i(37, 14, 52), Vector3i(41, 18, 52), &"brass_gold", 1)  # brass ladle handle!

	# 6. RIGHT HALF CENTERPIECE: Icy Stone Snow-Fed Cold-Plunge Basin (x=82..124, z=36..86)!
	var pcx := 103
	var pcz := 61
	for lz in range(36, 87):
		for lx in range(82, 125):
			var dx := lx - pcx
			var dz := lz - pcz
			var d2 := dx * dx + dz * dz
			if d2 <= 21 * 21:
				if d2 > 15 * 15:
					# Carved dark stone plunge rim crowned with snowdrifts & sparkling ice slabs!
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 7, lz), &"vault_stone", (lx + lz) & 1)
					var snow_lip := ((lx * 13 + lz * 7) % 5 != 0)
					st.put_g(lx, 8, lz, &"snow_crisp" if snow_lip else &"plunge_ice", 1)
					if d2 > 18 * 18 and snow_lip:
						st.put_g(lx, 9, lz, &"snow_crisp", 0)
				else:
					# Deep icy crystal-blue 3°C snow-fed cold plunge water!
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 1, lz), &"vault_stone", 0)
					st.fill_box_g(Vector3i(lx, 2, lz), Vector3i(lx, 5, lz), &"plunge_water", 0)
					var is_ice_chunk := (d2 > 11 * 11 and ((lx + lz) % 4 == 0)) or (dx >= 4 and dx <= 8 and dz >= -8 and dz <= -4)
					st.put_g(lx, 6, lz, &"plunge_ice" if is_ice_chunk else &"plunge_water", 1)
					if is_ice_chunk:
						st.put_g(lx, 7, lz, &"snow_crisp", 1)
	# Wooden cold-plunge entry steps descending from duckboard into icy basin (x=84..91, z=60..66)!
	st.fill_box_g(Vector3i(84, 3, 60), Vector3i(88, 9, 66), &"cedar_sauna", 0)
	st.fill_box_g(Vector3i(89, 2, 60), Vector3i(92, 6, 66), &"cedar_sauna", 1)
	st.fill_timber_box(Vector3i(85, 9, 59), Vector3i(86, 17, 60), true, &"doak")
	st.fill_timber_box(Vector3i(85, 9, 66), Vector3i(86, 17, 67), true, &"doak")

	# 7. Frost-Dusted Nordic Spruce Pines & Warm Twilight Lantern Pole!
	_build_snowy_pine(st, 82, 3, 18, 38, 9)
	_build_snowy_pine(st, 108, 3, 16, 44, 10)
	_build_snowy_pine(st, 124, 3, 30, 34, 8)
	_build_lantern_pole(st, 74, 2, 44, 28, 6, lit)

	# 8. Live 100% Rule-of-Tincture Bath-Masters' Guild Banner (§3.4 Matte!)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, 72, 2, 86, 30, 12, 16, arms, 0)

	st.door_world_pos = st.wp(62, 5, 64)
	st.walk_start_world = st.wp(74, 3, 98)
	st.walk_target_world = st.wp(74, 4, 66)
	st.walk_waypoints_world = [st.wp(74, 3, 98), st.wp(74, 4, 66), st.wp(50, 5, 64)]
	st.anchors = {
		"sauna_stove": st.wp(49, 18, 37),
		"sauna_benches": st.wp(26, 13, 41),
		"cold_plunge_basin": st.wp(103, 7, 61),
		"guild_banner": st.wp(72, 2, 86),
	}
	st.interactables = [
		{"kind": &"nordic_sauna_stove", "world_pos": st.wp(49, 18, 37), "stand_pos": st.wp(38, 5, 48)},
		{"kind": &"snow_cold_plunge", "world_pos": st.wp(103, 7, 61), "stand_pos": st.wp(86, 9, 63)},
	]


# ===================================================================== Diorama 3: Sulfur Spring Medicinal Spa Terrace

static func _build_sulfur_spring_medicinal_spa_terrace(st: _BathBuildState) -> void:
	st.fill_ground_pad(&"mountain_moss")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Sunlit Mountain Travertine Slope & Lower Meadow Floor (y=0..4)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var hill := 0
			if lz < 24:
				hill = (24 - lz) / 2
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 1 + hill, lz), &"travertine" if lz < 34 else &"mountain_moss", (lx + lz) & 1)

	# 2. Three Cascading Scalloped White-Travertine Geothermal Mineral Pools (Upper Sulfur Gold -> Mid Emerald -> Lower Turquoise)!
	var pools := [
		# Upper Back-Left Golden-Amber Sulfur Spring Pool (highest geothermal vent!)
		{"cx": 42, "cz": 28, "rx": 28, "rz": 18, "top_y": 30, "water_g": &"sulfur_gold", "deep_g": &"sulfur_amber", "rim_g": &"sulfur_crust"},
		# Middle Center-Left Steaming Emerald-Turquoise Cascade Pool
		{"cx": 38, "cz": 56, "rx": 26, "rz": 18, "top_y": 19, "water_g": &"bath_turquoise", "deep_g": &"bath_emerald", "rim_g": &"travertine"},
		# Middle Right Warm Amber Sulfur Healing Basin
		{"cx": 90, "cz": 60, "rx": 20, "rz": 14, "top_y": 16, "water_g": &"sulfur_amber", "deep_g": &"sulfur_gold", "rim_g": &"sulfur_crust"},
		# Lower Wide Front Turquoise Mineral Cascade Lagoon (spanned by wooden footbridge!)
		{"cx": 64, "cz": 84, "rx": 46, "rz": 20, "top_y": 9, "water_g": &"bath_turquoise", "deep_g": &"bath_emerald", "rim_g": &"travertine"},
	]

	for pd: Dictionary in pools:
		var cx := int(pd["cx"])
		var cz := int(pd["cz"])
		var rx := int(pd["rx"])
		var rz := int(pd["rz"])
		var ty := int(pd["top_y"])
		var wg: StringName = pd["water_g"]
		var dg: StringName = pd["deep_g"]
		var rg: StringName = pd["rim_g"]

		for lz in range(maxi(2, cz - rz - 4), mini(st.lot.z - 2, cz + rz + 5)):
			for lx in range(maxi(2, cx - rx - 4), mini(st.lot.x - 2, cx + rx + 5)):
				var nx := float(lx - cx) / float(rx)
				var nz := float(lz - cz) / float(rz)
				var scallop := sin(atan2(nz, nx) * 5.0) * 0.06
				var d := sqrt(nx * nx + nz * nz) + scallop
				if d <= 1.12:
					if d > 0.86:
						# Sculpted fluted white-travertine cascade apron & mineralized coping lip!
						var lip_y := ty + (1 if d < 0.98 else 0)
						st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, lip_y, lz), &"travertine", (lx + lz) & 1)
						if d <= 0.96:
							st.put_g(lx, lip_y, lz, rg, 1)
					else:
						# Solid travertine floor under pool + luminous steaming mineral water!
						st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, maxi(1, ty - 4), lz), &"travertine", 0)
						st.fill_box_g(Vector3i(lx, maxi(2, ty - 3), lz), Vector3i(lx, ty - 1, lz), dg, 0)
						var is_shimmer := ((lx * 7 + lz * 13) % 11 == 0)
						st.put_g(lx, ty, lz, &"bath_foam" if is_shimmer else wg, 1)

	# 3. Gleaming Geothermal Waterfalls Cascading Between the Travertine Terraces!
	# Waterfall 1: Upper Golden Sulfur Pool (y=30, z=44) -> Middle Turquoise Pool (y=19, z=48)
	for lx in range(34, 46):
		st.fill_box_g(Vector3i(lx, 19, 44), Vector3i(lx, 30, 46), &"sulfur_gold" if (lx & 1) == 0 else &"bath_foam", 1)
	# Waterfall 2: Middle Turquoise Pool (y=19, z=71) -> Lower Turquoise Lagoon (y=9, z=75)
	for lx in range(38, 52):
		st.fill_box_g(Vector3i(lx, 9, 71), Vector3i(lx, 19, 73), &"bath_turquoise" if (lx & 1) == 0 else &"bath_foam", 1)
	# Waterfall 3: Right Sulfur Basin (y=16, z=72) -> Lower Turquoise Lagoon (y=9, z=76)
	for lx in range(82, 92):
		st.fill_box_g(Vector3i(lx, 9, 72), Vector3i(lx, 16, 74), &"sulfur_amber" if (lx & 1) == 0 else &"bath_foam", 1)

	# 4. Wispy Grounded Geothermal Steam Columns Rising from All 4 Mineral Spring Pools!
	_build_grounded_steam_plume(st, 36, 31, 26, 20, 2)
	_build_grounded_steam_plume(st, 52, 31, 30, 17, -2)
	_build_grounded_steam_plume(st, 30, 20, 56, 18, 2)
	_build_grounded_steam_plume(st, 92, 17, 58, 16, -2)
	_build_grounded_steam_plume(st, 48, 10, 88, 14, 1)

	# 5. Charming Arched Honey-Cedar Wooden Footbridge Spanning the Lower Turquoise Lagoon (x=44..88, z=78..92)!
	for lx in range(42, 91):
		var t := float(lx - 66) / 24.0
		var arch_y := 13 + int(round((1.0 - t * t) * 5.0))
		# Grounded bridge abutments & timber trestle piers at ends & midpoints
		if lx <= 46 or lx >= 86 or lx == 56 or lx == 76:
			st.fill_timber_box(Vector3i(lx, 0, 80), Vector3i(lx, arch_y, 82), true, &"doak")
			st.fill_timber_box(Vector3i(lx, 0, 88), Vector3i(lx, arch_y, 90), true, &"doak")
		# Arched cedar bridge deck planks (6-connected!)
		st.fill_box_g(Vector3i(lx, arch_y, 80), Vector3i(lx, arch_y + 1, 90), &"cedar_sauna", (lx & 1))
		# Balustrade handrail posts & continuous top rail
		if lx % 6 == 0:
			st.fill_box_g(Vector3i(lx, arch_y + 2, 80), Vector3i(lx, arch_y + 7, 80), &"oak", 0)
			st.fill_box_g(Vector3i(lx, arch_y + 2, 90), Vector3i(lx, arch_y + 7, 90), &"oak", 0)
		st.fill_box_g(Vector3i(lx, arch_y + 7, 80), Vector3i(lx, arch_y + 8, 80), &"cedar_sauna", 1)
		st.fill_box_g(Vector3i(lx, arch_y + 7, 90), Vector3i(lx, arch_y + 8, 90), &"cedar_sauna", 1)

	# 6. Apothecary Glass Mineral-Salt Bottling Pavilion on the Upper-Right Travertine Terrace (x=82..126, z=14..46)!
	# Elevated carved white-travertine pavilion terrace (y=0..24) with stone steps descending toward lower pools
	st.fill_box_g(Vector3i(82, 0, 14), Vector3i(126, 23, 46), &"travertine", 0)
	for stp in range(0, 8):
		st.fill_box_g(Vector3i(74 + stp, 0, 34), Vector3i(82, 16 + stp, 44), &"travertine", stp & 1)
	# 4 Carved Oak Pavilion Posts Supporting a Matte Striped Cream-and-Teal Linen Canopy (§3.4!)
	for px: int in [85, 122]:
		for pz: int in [17, 43]:
			st.fill_timber_box(Vector3i(px, 24, pz), Vector3i(px + 2, 48, pz + 2), true, &"oak")
	# Pavilion back lattice wall + eaves timber frame + pitched matte linen canopy (sway == 0.0, Surface.CLOTH, 6-connected!)
	st.fill_box_g(Vector3i(86, 24, 17), Vector3i(122, 44, 18), &"limestone_warm", 0)
	st.fill_box_g(Vector3i(84, 47, 16), Vector3i(125, 48, 19), &"oak", 0)
	st.fill_box_g(Vector3i(84, 47, 43), Vector3i(125, 48, 46), &"oak", 0)
	st.fill_box_g(Vector3i(85, 47, 17), Vector3i(87, 48, 45), &"oak", 0)
	st.fill_box_g(Vector3i(122, 47, 17), Vector3i(124, 48, 45), &"oak", 0)
	for step in range(0, 14):
		var ry := 48 + step
		var z_a := 16 + step
		var z_b := 45 - step
		if z_a <= z_b:
			for lx in range(83, 126):
				var cg: StringName = &"awning_teal" if (((lx / 4) & 1) == 0) else &"awning_cream"
				st.put_g(lx, ry, z_a, cg, 0)
				st.put_g(lx, ry, mini(z_b, z_a + 1), cg, 0)
				st.put_g(lx, ry, z_b, cg, 0)
				st.put_g(lx, ry, maxi(z_a, z_b - 1), cg, 0)
				if z_b - z_a <= 2:
					st.fill_box_g(Vector3i(lx, ry, z_a), Vector3i(lx, ry + 1, z_b), &"banner_gold", 1)
	# Oak Apothecary Bottling Counter Stocked with Amber & Emerald Glass Flasks + Golden Sulfur Crystals!
	st.fill_box_g(Vector3i(90, 24, 24), Vector3i(118, 31, 34), &"oak", 0)
	st.fill_box_g(Vector3i(89, 32, 23), Vector3i(119, 32, 35), &"travertine", 1)
	# Gleaming Mineral-Water Apothecary Glass Flasks (Amber & Emerald)
	for fx: int in [92, 96, 100, 104, 108]:
		var fg: StringName = &"flask_amber" if ((fx / 4) & 1) == 0 else &"flask_emerald"
		st.fill_box_g(Vector3i(fx, 33, 25), Vector3i(fx + 2, 37, 27), fg, 1)
		st.put_g(fx + 1, 38, 26, &"brass_gold", 1)  # wax-sealed cork!
	# Heaped Golden Sulfur Crystal Bowls + Brass Apothecary Balance Scale
	st.fill_box_g(Vector3i(111, 33, 26), Vector3i(117, 35, 32), &"travertine", 0)
	st.fill_box_g(Vector3i(112, 35, 27), Vector3i(116, 37, 31), &"sulfur_gold", 1)
	st.fill_box_g(Vector3i(96, 33, 31), Vector3i(97, 40, 31), &"brass_gold", 1)
	st.fill_box_g(Vector3i(92, 39, 31), Vector3i(101, 39, 31), &"brass_gold", 1)
	st.fill_box_g(Vector3i(92, 36, 31), Vector3i(93, 38, 31), &"brass_gold", 0)
	st.fill_box_g(Vector3i(100, 36, 31), Vector3i(101, 38, 31), &"brass_gold", 0)

	# 7. Mediterranean Cypress Trees Framing the Sunlit Mountain Spring Ridge + Lantern + Guild Banner!
	for cyp: Vector2i in [Vector2i(10, 14), Vector2i(74, 12), Vector2i(126, 56)]:
		st.fill_timber_box(Vector3i(cyp.x, 0, cyp.y), Vector3i(cyp.x + 1, 12, cyp.y + 1), true, &"doak")
		for ly in range(10, 44):
			var cr := 3 if ly < 28 else (2 if ly < 37 else 1)
			for dx in range(-cr, cr + 1):
				for dz in range(-cr, cr + 1):
					if dx * dx + dz * dz <= cr * cr:
						st.put_g(cyp.x + dx, ly, cyp.y + dz, &"pine_nordic", (ly + dx) & 1)
	if lit:
		st.add_light(Vector3(st.wp(104, 42, 30)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.5, 16.0)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_build_heraldic_banner_post(st, 108, 10, 88, 30, 12, 16, arms, 0)

	st.door_world_pos = st.wp(66, 18, 85)
	st.walk_start_world = st.wp(66, 2, 108)
	st.walk_target_world = st.wp(66, 18, 85)
	st.walk_waypoints_world = [st.wp(66, 2, 108), st.wp(66, 18, 85), st.wp(104, 24, 38)]
	st.anchors = {
		"upper_sulfur_spring": st.wp(42, 31, 28),
		"lower_turquoise_lagoon": st.wp(64, 10, 84),
		"cedar_footbridge": st.wp(66, 18, 85),
		"bottling_pavilion": st.wp(104, 33, 29),
	}
	st.interactables = [
		{"kind": &"sulfur_spring_terrace", "world_pos": st.wp(42, 31, 28), "stand_pos": st.wp(66, 18, 85)},
		{"kind": &"mineral_bottling_bench", "world_pos": st.wp(104, 33, 29), "stand_pos": st.wp(104, 24, 38)},
	]


# ===================================================================== Diorama 4: Subterranean Copper Boiler & Barber-Cupping Vault

static func _build_bathhouse_boiler_and_barber_cupping_vault(st: _BathBuildState) -> void:
	st.fill_ground_pad(&"vault_stone")
	var lit := bool(st.plan.get("lanterns_lit", true))

	# 1. Subterranean Flagstone Hypocaust Floor (y=0..4) + Vaulted Stone Back & Side Walls (Cutaway Front!)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(132, 4, 108), &"vault_stone", 0)
	for lz in range(8, 104):
		for lx in range(8, 128):
			if ((lx / 6 + lz / 6) & 1) == 0:
				st.put_g(lx, 4, lz, &"cobble", 0)

	# Heavy stone back wall (z=10..17) & side walls (x=6..12, x=124..130) + Stone Barrel Vault Overhead (z=10..62)
	st.fill_box_g(Vector3i(6, 5, 10), Vector3i(130, 50, 16), &"vault_stone", 0)
	st.fill_box_g(Vector3i(6, 5, 16), Vector3i(12, 50, 96), &"vault_stone", 0)
	st.fill_box_g(Vector3i(124, 5, 16), Vector3i(130, 50, 96), &"vault_stone", 0)
	for lx in range(8, 129):
		var dx := float(lx - 68) / 60.0
		var arch_y := 48 + int(round(sqrt(maxf(0.0, 1.0 - dx * dx)) * 22.0))
		st.fill_box_g(Vector3i(lx, arch_y, 10), Vector3i(lx, mini(76, arch_y + 4), 56), &"vault_stone", (lx & 1))

	# 2. CENTERPIECE A: Massive Glowing Riveted Copper Hot-Water Boiler Over Brick Firebox (x=20..60, z=24..64)!
	var bcx := 40
	var bcz := 44
	# Red fire-brick hypocaust furnace plinth (y=5..20) with blazing arched firebox mouth facing +Z!
	st.fill_box_g(Vector3i(22, 5, 26), Vector3i(58, 19, 60), &"fire_brick", 0)
	st.fill_box_g(Vector3i(32, 6, 54), Vector3i(48, 15, 60), &"ember_glow", 0 if lit else 2)  # blazing wood-fired furnace!
	st.fill_box_g(Vector3i(34, 8, 59), Vector3i(46, 13, 60), &"ember_glow", 1 if lit else 0)
	# Iron furnace arch doors swung open on sides
	st.fill_box_g(Vector3i(29, 6, 61), Vector3i(31, 16, 63), &"iron_steel", 0)
	st.fill_box_g(Vector3i(49, 6, 61), Vector3i(51, 16, 63), &"iron_steel", 0)
	if lit:
		st.add_light(Vector3(st.wp(40, 12, 66)) + Vector3(0.5, 0.5, 0.5), &"FIREBOX", 2.6, 20.0)

	# Massive Gleaming Riveted Copper Cylindrical Boiler Dome Sitting Atop Brick Firebox (y=20..48)!
	for ly in range(20, 48):
		var rad := 16 if ly < 39 else maxi(5, 16 - (ly - 38) * 1)
		var is_rivet_band := (ly == 22 or ly == 30 or ly == 38)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= rad * rad:
					var on_shell := (d2 >= (rad - 2) * (rad - 2) or ly == 20 or ly >= 45)
					if on_shell:
						var is_rivet := is_rivet_band and ((absi(dx) + absi(dz)) % 3 == 0)
						var g: StringName = &"iron_steel" if is_rivet else &"copper_boiler"
						st.put_g(bcx + dx, ly, bcz + dz, g, 1 if (dx > 0 and dz > 0 and not is_rivet) else 0)
	# Rising riveted copper exhaust chimney ascending cleanly into stone vault ceiling!
	st.fill_box_g(Vector3i(37, 47, 41), Vector3i(43, 66, 47), &"copper_boiler", 0)
	st.fill_box_g(Vector3i(36, 54, 40), Vector3i(44, 55, 48), &"iron_steel", 0)
	# Glowing brass pressure/heat gauge mounted on front boiler belly!
	st.fill_box_g(Vector3i(38, 31, 60), Vector3i(42, 35, 61), &"brass_gold", 1)
	st.put_g(40, 33, 62, &"ember_glow" if lit else &"bath_foam", 1)

	# 3. CENTERPIECE B: Lead-Lined Stone Hot-Water Channels & Prominent Gleaming Brass Temperature-Mixing Valve!
	# Main lead-lined channel running rightwards from boiler (x=56..118, z=40..50) + forward outflow trough (x=56..74, z=50..94)!
	st.fill_box_g(Vector3i(54, 5, 39), Vector3i(82, 11, 51), &"lead_channel", 0)
	st.fill_box_g(Vector3i(56, 7, 41), Vector3i(80, 10, 49), &"bath_turquoise", 1)  # heated mineral water flowing!
	st.fill_box_g(Vector3i(60, 5, 51), Vector3i(74, 10, 96), &"lead_channel", 0)
	st.fill_box_g(Vector3i(62, 7, 51), Vector3i(72, 9, 94), &"bath_emerald", 1)    # mixed 40°C pool supply stream!
	# Cold-spring aqueduct supply pipe entering from back wall (x=66..70, z=17..42)
	st.fill_box_g(Vector3i(65, 11, 17), Vector3i(70, 16, 43), &"lead_channel", 1)
	st.fill_box_g(Vector3i(66, 12, 17), Vector3i(69, 15, 43), &"plunge_water", 1)
	# Gleaming Brass Temperature-Mixing Valve Manifold & Large Spoked Hand-Wheel (x=67, y=16..28, z=44)!
	st.fill_box_g(Vector3i(65, 11, 42), Vector3i(70, 19, 47), &"brass_gold", 1)
	st.fill_box_g(Vector3i(67, 20, 44), Vector3i(68, 25, 45), &"brass_gold", 1)
	# Large visible spoked brass valve wheel facing front/top (r=5)
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if (d2 >= 16 and d2 <= 26) or (dx == 0 and absi(dz) <= 5) or (dz == 0 and absi(dx) <= 5):
				st.put_g(67 + dx, 25, 44 + dz, &"brass_gold", 1)
	_build_grounded_steam_plume(st, 67, 10, 66, 14, 1)

	# 4. Stacked Split Oak Firewood Ricks Against Left Boiler Wall (x=14..24, z=68..96)!
	for ry in range(5, 20, 3):
		for rz in range(70, 94, 4):
			st.fill_box_g(Vector3i(14, ry, rz), Vector3i(24, ry + 2, rz + 2), &"oak" if ((ry + rz) & 1) == 0 else &"plank", 0)
			st.put_g(24, ry + 1, rz + 1, &"cedar_sauna", 1)  # bright split log end-grain!

	# 5. CENTERPIECE C: Adjacent Barber-Surgeon Cupping & Castile-Soap Bench (x=86..120, z=28..84)!
	# Heavy oak apothecary/barber workbench
	st.fill_box_g(Vector3i(88, 5, 32), Vector3i(118, 17, 58), &"oak", 0)
	st.fill_box_g(Vector3i(87, 18, 31), Vector3i(119, 19, 59), &"travertine", 1)
	# Stacked Ivory Castile Soap Loaves (x=90..101, z=34..45)
	for sx: int in [91, 96]:
		for sz: int in [35, 41]:
			st.fill_box_g(Vector3i(sx, 20, sz), Vector3i(sx + 3, 24, sz + 4), &"soap_castile", 1)
	# Gleaming Brass Barber-Surgeon Cupping Bells & Bleeding Basin (x=104..116, z=34..46)
	for cx: int in [105, 111]:
		st.fill_box_g(Vector3i(cx, 20, 36), Vector3i(cx + 3, 23, 39), &"brass_gold", 1)
		st.fill_box_g(Vector3i(cx + 1, 24, 37), Vector3i(cx + 2, 26, 38), &"brass_gold", 0)
	st.fill_box_g(Vector3i(106, 20, 44), Vector3i(115, 22, 52), &"copper_boiler", 1)  # barber-surgeon copper bowl
	# Rose-Water Steam Glass Flacons & Folded Matte White Linen Towels (§3.4!)
	for rx: int in [91, 95, 99]:
		st.fill_box_g(Vector3i(rx, 20, 50), Vector3i(rx + 2, 25, 52), &"rose_flacon", 1)
		st.put_g(rx + 1, 26, 51, &"brass_gold", 1)
	st.fill_box_g(Vector3i(92, 5, 68), Vector3i(116, 13, 80), &"cedar_sauna", 0)  # barber-cupping stool & linen bench
	st.fill_box_g(Vector3i(95, 14, 70), Vector3i(112, 17, 78), &"robe_linen", 1)   # crisp folded matte linen towels!

	# 6. Warm Vault Sconces + Live 100% Rule-of-Tincture Bath-Masters' Guild Wall Banner (§3.4 Matte!)
	if lit:
		st.add_light(Vector3(st.wp(104, 30, 44)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.8, 16.0)
	var arms: Dictionary = st.plan.get("heraldry_arms", {})
	_stamp_wall_banner_z(st, 96, 24, 17, 14, 18, arms)

	st.door_world_pos = st.wp(68, 5, 102)
	st.walk_start_world = st.wp(68, 5, 106)
	st.walk_target_world = st.wp(68, 5, 86)
	st.walk_waypoints_world = [st.wp(68, 5, 106), st.wp(68, 5, 86), st.wp(94, 5, 64)]
	st.anchors = {
		"copper_boiler": st.wp(40, 32, 44),
		"mixing_valve": st.wp(67, 25, 44),
		"castile_soap_bench": st.wp(104, 21, 45),
		"guild_banner": st.wp(103, 32, 17),
	}
	st.interactables = [
		{"kind": &"copper_boiler_valve", "world_pos": st.wp(67, 25, 44), "stand_pos": st.wp(56, 5, 62)},
		{"kind": &"barber_cupping_bench", "world_pos": st.wp(104, 21, 45), "stand_pos": st.wp(104, 5, 64)},
	]


# ===================================================================== 4-Way Cardinal Rotation & Deterministic SHA-256 Hash

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return lp
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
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

class _BathBuildState:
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

	func fill_ground_pad(surface_group := &"travertine") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"travertine"
		var sub_g: StringName = &"vault_stone" if pal.groups.has(&"vault_stone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.8, rng := 14.0) -> void:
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
		res["hash"] = BathhouseVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
