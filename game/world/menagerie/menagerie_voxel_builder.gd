class_name MenagerieVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Menageries, Exotic Beast Parks, Diplomatic Beast
## Wagons & Veterinary Keeper Lodges (`game/world/menagerie/`).
##
## Exact 4 richly sculpted medieval royal menagerie voxel dioramas
## (1/16 m Barony voxel scale, 4-way cardinal facing):
##   1. `royal_stone_lion_pavilion`        — Vaulted limestone castle beast-court with riveted iron
##                                           viewing bars framing a sculpted golden-maned voxel
##                                           Barbary Lion lounging on sun-warmed stone ledges beside
##                                           a heated stone floor brazier & Royal Lion standard.
##   2. `domed_peacock_and_songbird_aviary`— Ornate octagonal brass-and-stone gilded lattice aviary
##                                           dome enclosing sculpted iridescent emerald-and-cobalt
##                                           Royal Peacocks with fanned tail-plumes perched among
##                                           flowering courtyard shrubs & stone birdbath fountain.
##   3. `travelling_diplomatic_beast_wagon`— Ornate scarlet-and-gilt barred royal transport caravan
##                                           (STYLE_RULES §3.4 matte canopy) carrying a sculpted
##                                           Spotted Hunting Pard, oak water-cask, iron lock-chain
##                                           & foreign envoy banner.
##   4. `keepers_veterinary_and_meat_lodge`— Stone keeper's lodge with hanging butcher's meat-hooks,
##                                           herbal sedative-dart & poultice bench, forged iron
##                                           lock-keys rack & cold spring-water pool for a sculpted
##                                           Arctic White Bear.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Royal Menagerie & Envoy banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"royal_stone_lion_pavilion",
	&"domed_peacock_and_songbird_aviary",
	&"travelling_diplomatic_beast_wagon",
	&"keepers_veterinary_and_meat_lodge",
]

const LOT_SIZES := {
	&"royal_stone_lion_pavilion":         Vector3i(124, 84, 114),
	&"domed_peacock_and_songbird_aviary": Vector3i(120, 92, 114),
	&"travelling_diplomatic_beast_wagon": Vector3i(126, 78, 108),
	&"keepers_veterinary_and_meat_lodge": Vector3i(128, 86, 114),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, canopy, bedding, rope, fur, plumage & heraldic banner group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"velvet_crimson",
	&"velvet_royal",
	&"linen_cloth",
	&"straw_bed",
	&"rope",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"lion_coat",
	&"lion_mane",
	&"lion_belly",
	&"peacock_cobalt",
	&"peacock_emerald",
	&"peacock_teal",
	&"pard_coat",
	&"pard_spot",
	&"pard_belly",
	&"bear_white",
	&"bear_shadow",
]

## Curated Royal Menagerie & Exotic Beast Park palette (~195 entries incl. 7 HeraldryGenerator tinctures, < 255).
const _MENAGERIE_PALETTE_GROUPS := [
	# Royal Park Stone, Courtyard Flagstones, Clipped Hedges, Marble & Alpine Granite (45)
	[&"grass",           ["#4c7b34", "#3f6a29", "#5c8e3f", "#335721"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",            ["#385e26", "#487230", "#2c4c1e"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"hedge_box",       ["#2a5824", "#386e2e", "#1e441a"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"packed_earth",    ["#7a6248", "#68523b", "#8a7256"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cream_ashlar",    ["#efe6d2", "#e2d7be", "#d0c3a6", "#f8f2e4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",       ["#dad0ba", "#cabfa6", "#b8ab90", "#e6decb"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#c4baa4", "#b2a790", "#9e937d", "#d4cab4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_dark",  ["#968c7a", "#827866", "#6e6555"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8e8576", "#7a7264"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_white",    ["#f4f2ec", "#e4e1d8", "#d2cfc4"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",          ["#78746c", "#66625a", "#89847b", "#56524b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",           ["#424d58", "#343e48", "#54606d", "#29313a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#2f2c28", "#24221f", "#3a3732"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"granite_wet",     ["#646c74", "#525a62", "#78828a"],            0.0, false, VoxelPalette.Surface.STONE],

	# Medieval Pavilion Oak, Royal Scarlet Carriage Lacquer & Terracotta Planters (17)
	[&"oak",             ["#765232", "#624327", "#4e341d", "#8b633f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#462f1c", "#362314", "#28190d"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#a27748", "#8d653c", "#785430", "#b68a58"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"scarlet_wood",    ["#8f1c22", "#aa282e", "#6a1216"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"terracotta",      ["#b65c3a", "#9c4a2c", "#cc704c"],            0.0, false, VoxelPalette.Surface.STONE],

	# Riveted Iron Cage Bars, Forged Lock-Chains, Gilded Brass Aviary Lattice & Gold Finials (18)
	[&"iron",            ["#3e424a", "#2e3238", "#202328", "#545a64"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#b8c4d2", "#94a2b4", "#d8e4f0"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#dfb03c", "#c09026", "#966e18", "#f2cb64"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fce272", "#e6bb36", "#bc8e18", "#fff0a6"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_dark",     ["#6e542a", "#56401e", "#846636"],            0.0, false, VoxelPalette.Surface.METAL],

	# Spring Water, Courtyard Blossoms, Medicinal Herbs & Glass Veterinary Vials (22)
	[&"spring_water",    ["#2a8ab8", "#3ca2d0", "#1e6e96", "#5ec0e8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",      ["#e6f6fc", "#c8eaf6", "#ffffff"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"rose_bloom",      ["#d43252", "#ee5474", "#a8203c"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"lavender_bloom",  ["#8c5cc8", "#a87ce0", "#6c42a4"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"marigold_bloom",  ["#f0a822", "#ffd052"],                       0.0, false, VoxelPalette.Surface.LEAF],
	[&"herb_leaf",       ["#3a8446", "#4ea05a", "#2a6834"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"vial_emerald",    ["#24b468", "#52dc92"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"vial_violet",     ["#8a44cc", "#b674f2"],                       0.0, false, VoxelPalette.Surface.GLASS],

	# Sculpted Exotic Beast Coats, Manes, Iridescent Plumes & Butcher Meat (46)
	[&"lion_coat",       ["#d49a42", "#e2ad54", "#bc8230", "#c89038"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"lion_mane",       ["#6a3316", "#88461e", "#4d220e", "#a85d26"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"lion_belly",      ["#edd8a8", "#dcc08c"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"beast_nose",      ["#241c18", "#362b26"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"ivory_claw",      ["#f2ead6", "#dcd0b4"],                       0.0, false, VoxelPalette.Surface.STONE],

	[&"peacock_cobalt",  ["#1646a8", "#2664d2", "#0e2e74"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"peacock_emerald", ["#148454", "#22a86c", "#0d5c3a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"peacock_teal",    ["#1898a8", "#32bcd0", "#106e7a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"peacock_eye_gold",["#e8b824", "#f8d854", "#b48214"],            0.0, false, VoxelPalette.Surface.METAL],

	[&"pard_coat",       ["#dba244", "#ebba5c", "#bf8830"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"pard_spot",       ["#221a14", "#382c22"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"pard_belly",      ["#f2e4c4", "#dfd0aa"],                       0.0, false, VoxelPalette.Surface.CLOTH],

	[&"bear_white",      ["#f6f7f8", "#e6eaee", "#d2dae2", "#ffffff"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"bear_shadow",     ["#b6c4d4", "#9aacbe"],                       0.0, false, VoxelPalette.Surface.CLOTH],

	[&"meat_red",        ["#9e2426", "#ba3438", "#78181a"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"meat_fat",        ["#f2e2ce", "#dfd0bc"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"trout_silver",    ["#b8cad6", "#dce8f0"],                       0.0, false, VoxelPalette.Surface.METAL],

	# Matte Non-Swaying Cloth Canopy, Velvet, Linen, Straw Bedding, Rope & Trim (§3.4!) (18)
	[&"velvet_crimson",  ["#9c1e24", "#ba2d34", "#701218"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1e3e7a", "#2e5498", "#122854"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_cloth",     ["#f4efe2", "#e2dac6", "#cbc2ae"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"straw_bed",       ["#e0c260", "#caa946", "#b29032"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",            ["#bfa472", "#a28858", "#887046"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d4a62e", "#eed468", "#9c7618"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Heated Winter Brazier, Lanterns & Feline Amber Eyes (8)
	[&"ember",           ["#ff7418", "#d4360e"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_flame",    ["#ffec8e", "#ff9e24"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",            ["#ffe47c", "#ffb63a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"beast_eye",       ["#ffba28", "#ffd860"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"lion", "lion_pavilion", "barbary_lion", "stone_lion_pavilion":
			return &"royal_stone_lion_pavilion"
		"aviary", "peacock", "peacock_aviary", "songbird_aviary":
			return &"domed_peacock_and_songbird_aviary"
		"wagon", "beast_wagon", "diplomatic_wagon", "pard_wagon":
			return &"travelling_diplomatic_beast_wagon"
		"lodge", "keepers_lodge", "veterinary_lodge", "bear_pool", "meat_lodge":
			return &"keepers_veterinary_and_meat_lodge"
	return &"royal_stone_lion_pavilion"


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
		return int(v)
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries,
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_menagerie_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"royal_menagerie"
	for row: Array in _MENAGERIE_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	for t: String in HeraldryGenerator.ALL_TINCTURES:
		var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC[t]
		var gname: StringName = spec["palette_group"]
		pal.register_group(
			gname,
			[String(spec["hex"]), String(spec["light"]), String(spec["dark"])],
			0.0,
			false,
			VoxelPalette.Surface.CLOTH
		)
	return pal


## Audits palette count < 255 and STYLE_RULES §3.4 matte non-swaying cloth compliance.
static func audit_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var sway_bad := 0
	var glow_bad := 0
	var surf_bad := 0
	var cloth_ids := 0
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		for id_v in (pal.groups[gn] as Array):
			var eid := int(id_v)
			if eid <= 0 or eid >= entries.size():
				continue
			cloth_ids += 1
			var row: Array = entries[eid]
			if absf(float(row[1])) > 1e-6:
				sway_bad += 1
			if bool(row[2]):
				glow_bad += 1
			if int(row[3]) != VoxelPalette.Surface.CLOTH:
				surf_bad += 1
	return {
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0 \
			and CLOTH_SHADER_ROUGHNESS >= 0.85 and CLOTH_SHADER_METALLIC == 0.0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
		"cloth_roughness": CLOTH_SHADER_ROUGHNESS,
		"cloth_metallic": CLOTH_SHADER_METALLIC,
	}


static func _resolve_menagerie_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Royal Menagerie of the Crown", "culture": "imperial", "division": "chevron", "f1": "gules", "f2": "or", "charge": "lion", "ct": "or"},
		{"name": "Imperial Aviary of Aurelia",   "culture": "imperial", "division": "per_pale", "f1": "azure", "f2": "argent", "charge": "eagle", "ct": "or"},
		{"name": "Foreign Envoy of Solaria",     "culture": "imperial", "division": "quarterly", "f1": "purpure", "f2": "or", "charge": "crown", "ct": "argent"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("park_id", p_seed * 31 + 811 + fallback_idx * 47), p_seed * 31 + 811 + fallback_idx * 47)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "royal_menagerie",
		"entity_name": String(spec.get("park_name", df["name"])),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
		"division": String(spec.get("division", df["division"])),
		"field_primary": String(spec.get("field_primary", df["f1"])),
		"field_secondary": String(spec.get("field_secondary", df["f2"])),
		"charge": String(spec.get("charge", df["charge"])),
		"charge_tincture": String(spec.get("charge_tincture", df["ct"])),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_gules"


## Pure deterministic planner for all 4 royal menagerie voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_stone_lion_pavilion")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(124, 84, 114))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_menagerie_arms(spec, p_seed, "arms", 0)
	var arms_aviary := _resolve_menagerie_arms(spec, p_seed + 17, "arms_aviary", 1)
	var arms_envoy := _resolve_menagerie_arms(spec, p_seed + 31, "arms_envoy", 2)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms,
		"arms_aviary": arms_aviary,
		"arms_envoy": arms_envoy,
		"brazier_lit": bool(spec.get("brazier_lit", true)),
	}


## Builds the planned royal menagerie diorama into `world` anchored at `origin` (origin.y = ground level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("diorama_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var did := canonical_diorama_id(norm["diorama_id"])
	var pal := make_menagerie_palette()
	pal.apply_to(world)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1):
		var st := _MenagerieBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MenagerieBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _MenagerieBuildState) -> void:
	match did:
		&"royal_stone_lion_pavilion":
			_build_royal_stone_lion_pavilion(st)
		&"domed_peacock_and_songbird_aviary":
			_build_domed_peacock_and_songbird_aviary(st)
		&"travelling_diplomatic_beast_wagon":
			_build_travelling_diplomatic_beast_wagon(st)
		&"keepers_veterinary_and_meat_lodge":
			_build_keepers_veterinary_and_meat_lodge(st)


# ===================================================================== Shared Heraldic, Floral & Architectural Stamps

static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			var left := nx < 0
			var top := ny < 500
			return 0 if (left == top) else 1
		"chevron":
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 145 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 215 or absi(ny - 470) <= 135) else 0
	return 0


static func _stamp_heraldic_wall_banner(
	st: _MenagerieBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 24
) -> void:
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	for rx: int in [cx - half_w + 1, cx - half_w / 2, cx, cx + half_w / 2, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 6
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := top_y - 1 - v
		for u in range(bw):
			var lx := cx - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			var proud := false
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (clampi(v, 0, maxi(1, field_h)) * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length():
							var ch_c := row_s.substr(gx, 1)
							if ch_c != ".":
								grp = gc
								sh = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
								proud = true
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


static func _stamp_freestanding_standard(
	st: _MenagerieBuildState,
	px: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 5,
	cloth_h: int = 18
) -> void:
	st.fill_box_g(Vector3i(px - 3, 0, pz - 3), Vector3i(px + 3, 2, pz + 3), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(px - 2, 3, pz - 2), Vector3i(px + 2, 4, pz + 2), &"limestone_dark", 0)
	for ly in range(5, pole_h + 1):
		var is_band := (ly == 12 or ly == 24 or ly == pole_h - 4)
		st.fill_box_g(Vector3i(px, ly, pz), Vector3i(px + 1, ly, pz + 1), &"iron" if is_band else &"oak", 0)
	st.fill_box_g(Vector3i(px, pole_h + 1, pz), Vector3i(px + 1, pole_h + 3, pz + 1), &"gold", 0)
	st.put_g(px, pole_h + 4, pz, &"gold", 3)
	var bar_y := pole_h - 3
	st.fill_box_g(Vector3i(px, bar_y, pz + 1), Vector3i(px + 1, bar_y + 1, pz + 2), &"iron", 1)
	for lx in range(px - half_w - 1, px + half_w + 3):
		st.put_g(lx, bar_y, pz + 2, &"iron", 0)
		st.put_g(lx, bar_y + 1, pz + 2, &"iron", 1)
	st.put_g(px - half_w - 2, bar_y, pz + 2, &"gold", 0)
	st.put_g(px + half_w + 3, bar_y, pz + 2, &"gold", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 4
	var ch_w := mini(bw - 2, 9)
	var ch_h := mini(field_h - 2, 9)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := bar_y - 1 - v
		for u in range(bw):
			var lx := px - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length() and row_s.substr(gx, 1) != ".":
							grp = gc
							sh = 0
			st.put_g(lx, ly, pz + 2, grp, sh)


static func _stamp_flowering_shrub(st: _MenagerieBuildState, cx: int, y0: int, cz: int, rad: int, bloom_g: StringName, seed_v: int) -> void:
	for ly in range(y0, y0 + rad * 2 + 1):
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var ny := float(ly - (y0 + rad)) / maxf(1.0, float(rad))
				var nx := float(dx) / maxf(1.0, float(rad))
				var nz := float(dz) / maxf(1.0, float(rad))
				var d := nx * nx + ny * ny + nz * nz
				if d > 1.02:
					continue
				if ly == y0 or d <= 0.96:
					var h := VoxelVolume.hash3(cx + dx + seed_v, ly * 3, cz + dz)
					var g := bloom_g if (d > 0.52 and ly >= y0 + 1 and h > 0.72) else &"hedge_box"
					st.put_g(cx + dx, ly, cz + dz, g, -1)


static func _stamp_terracotta_planter(st: _MenagerieBuildState, cx: int, y0: int, cz: int, bloom_g: StringName, seed_v: int) -> void:
	st.fill_box_g(Vector3i(cx - 3, y0, cz - 3), Vector3i(cx + 3, y0 + 1, cz + 3), &"terracotta", 1)
	st.fill_box_g(Vector3i(cx - 4, y0 + 2, cz - 4), Vector3i(cx + 4, y0 + 5, cz + 4), &"terracotta", 0)
	st.fill_box_g(Vector3i(cx - 5, y0 + 6, cz - 5), Vector3i(cx + 5, y0 + 6, cz + 5), &"terracotta", 2)
	st.fill_box_g(Vector3i(cx - 3, y0 + 6, cz - 3), Vector3i(cx + 3, y0 + 6, cz + 3), &"packed_earth", 1)
	_stamp_flowering_shrub(st, cx, y0 + 7, cz, 4, bloom_g, seed_v)


static func _stamp_iron_padlock(st: _MenagerieBuildState, cx: int, cy: int, cz: int) -> void:
	# Forged iron shackle loop + brass lock body (6-connected!)
	st.fill_box_g(Vector3i(cx - 1, cy + 3, cz), Vector3i(cx + 1, cy + 5, cz), &"iron", 0)
	st.put_g(cx, cy + 4, cz, &"iron", 2)
	st.fill_box_g(Vector3i(cx - 2, cy, cz - 1), Vector3i(cx + 2, cy + 3, cz + 1), &"brass", 0)
	st.put_g(cx, cy + 1, cz + 1, &"iron", 2)
	st.put_g(cx, cy + 2, cz + 1, &"iron", 2)


# ===================================================================== 1. Royal Stone Lion Pavilion

static func _build_royal_stone_lion_pavilion(st: _MenagerieBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var brazier_lit := bool(st.plan.get("brazier_lit", true))

	# Ground pad: royal cobblestone court with emerald manicured park borders
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx < 9 or lx >= st.lot.x - 9 or lz < 8 or lz >= st.lot.z - 8:
				st.put_g(lx, -1, lz, &"grass", -1)
			elif lz >= 94 and lx >= 44 and lx <= 80:
				st.put_g(lx, -1, lz, &"cream_ashlar", posmod(lx + lz, 3))

	# Raised Cream-Limestone Castle Pavilion Plinth (x=12..112, z=12..92, y=0..4) + Grand Front Steps
	st.fill_masonry_box(Vector3i(12, 0, 12), Vector3i(112, 3, 92), &"limestone")
	st.fill_box_g(Vector3i(12, 4, 12), Vector3i(112, 4, 92), &"cream_ashlar", 0)
	# Checkerboard royal stone flagstone courtyard floor inside the lion pavilion
	for lz in range(18, 86):
		for lx in range(18, 106):
			var chk := posmod((lx / 6) + (lz / 6), 2)
			st.put_g(lx, 4, lz, &"cream_ashlar" if chk == 0 else &"limestone", 0 if chk == 0 else 1)
	# Front carved steps descending z=93..98
	st.fill_box_g(Vector3i(42, 0, 93), Vector3i(82, 3, 95), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(44, 0, 96), Vector3i(80, 1, 98), &"cream_ashlar", 0)

	# 1. Vaulted Limestone Castle Beast-Court Rear & Side Arcade Walls (Cutaway Front for Unobstructed Hero View!)
	# Rear fortified limestone wall (z=13..19, y=5..58) with 3 recessed Romanesque blind arches
	st.fill_masonry_box(Vector3i(14, 5, 13), Vector3i(110, 56, 17), &"limestone")
	st.fill_masonry_box(Vector3i(14, 5, 18), Vector3i(110, 56, 19), &"cream_ashlar")
	for ax0: int in [22, 50, 78]:
		var ax1 := ax0 + 22
		var mid := float(ax0 + ax1) * 0.5
		for lx in range(ax0, ax1 + 1):
			var u := absf(float(lx) - mid) / 11.0
			var arch_y := 36 + int(round(sqrt(maxf(0.0, 1.0 - u * u)) * 12.0))
			for ly in range(12, arch_y):
				st.put_w(st.wp(lx, ly, 19), 0)
				st.put_w(st.wp(lx, ly, 18), 0)
			st.put_g(lx, arch_y, 19, &"cream_ashlar", 3)
			st.put_g(lx, arch_y + 1, 19, &"cream_ashlar", 0)

	# Left & Right Vaulted Side Walls (x=14..19 and x=105..110, z=17..84, y=5..52) with Iron-Barred Side Arches!
	for side_x: int in [14, 105]:
		st.fill_masonry_box(Vector3i(side_x, 5, 17), Vector3i(side_x + 5, 52, 84), &"limestone")
		for az0: int in [28, 54]:
			var az1 := az0 + 18
			var midz := float(az0 + az1) * 0.5
			for lz in range(az0, az1 + 1):
				var u := absf(float(lz) - midz) / 9.0
				var arch_y := 32 + int(round(sqrt(maxf(0.0, 1.0 - u * u)) * 10.0))
				for ly in range(14, arch_y):
					for lx in range(side_x, side_x + 6):
						st.put_w(st.wp(lx, ly, lz), 0)
				# Vertical forged-iron viewing bars inside side arcade arches
				if posmod(lz - az0, 4) == 2:
					for ly in range(14, arch_y):
						st.put_g(side_x + 2, ly, lz, &"iron", 0)
						st.put_g(side_x + 3, ly, lz, &"iron", 1)
				# Horizontal riveted iron crossbar
				st.fill_box_g(Vector3i(side_x + 2, 24, lz), Vector3i(side_x + 3, 25, lz), &"iron", 0)

	# Crown Crenellated Royal Battlement Parapet around Rear & Side Walls + Gilded Lion Finials
	st.fill_box_g(Vector3i(13, 56, 12), Vector3i(111, 58, 20), &"cream_ashlar", 3)
	for lx in range(14, 111, 8):
		st.fill_box_g(Vector3i(lx, 59, 13), Vector3i(mini(lx + 4, 110), 63, 19), &"cream_ashlar", 0)
	for side_x: int in [13, 104]:
		st.fill_box_g(Vector3i(side_x, 52, 18), Vector3i(side_x + 6, 54, 85), &"cream_ashlar", 3)
		for lz in range(22, 82, 8):
			st.fill_box_g(Vector3i(side_x + 1, 55, lz), Vector3i(side_x + 5, 58, mini(lz + 4, 83)), &"cream_ashlar", 0)

	# Soaring Vaulted Limestone Transverse Arch Ribs overhead (at z=22..26 and z=46..50, leaving front bright & open!)
	for rz: int in [22, 46]:
		for lx in range(19, 106):
			var u := absf(float(lx) - 62.0) / 43.0
			var rib_y := 48 + int(round(sqrt(maxf(0.0, 1.0 - u * u)) * 22.0))
			for ly in range(rib_y, rib_y + 5):
				for dz in range(0, 4):
					st.put_g(lx, ly, rz + dz, &"cream_ashlar" if (ly == rib_y or dz == 0) else &"limestone", 0)
	# Connecting longitudinal stone vault spine from rear wall z=17 to front transverse arch z=49 at apex
	st.fill_box_g(Vector3i(59, 68, 17), Vector3i(65, 74, 49), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(61, 75, 46), Vector3i(63, 79, 48), &"gold", 0)

	# 2. Front Riveted Wrought-Iron Viewing Gallery & Keeper's Padlocked Gate (z=82..84)
	# Heavy limestone portal piers framing the front beast-court
	st.fill_masonry_box(Vector3i(14, 5, 80), Vector3i(23, 52, 86), &"cream_ashlar")
	st.fill_masonry_box(Vector3i(101, 5, 80), Vector3i(110, 52, 86), &"cream_ashlar")
	st.fill_box_g(Vector3i(15, 53, 81), Vector3i(22, 57, 85), &"gold", 0)
	st.fill_box_g(Vector3i(102, 53, 81), Vector3i(109, 57, 85), &"gold", 0)
	# Low carved stone viewer's parapet wall along the entire front (y=5..10)
	st.fill_masonry_box(Vector3i(24, 5, 82), Vector3i(100, 9, 85), &"limestone")
	st.fill_box_g(Vector3i(24, 10, 81), Vector3i(100, 10, 86), &"cream_ashlar", 3)
	# Riveted iron viewing bars on Left Wing (x=24..40) and Right Keeper's Gate Wing (x=88..100),
	# leaving wide central viewing bay (x=42..86) so BOTH Barbary Lion & Heated Winter Brazier shine unobstructed!
	st.fill_box_g(Vector3i(24, 42, 83), Vector3i(100, 44, 84), &"iron", 0)
	for lx in range(26, 100, 5):
		if lx <= 40 or lx >= 88:
			for ly in range(11, 44):
				st.put_g(lx, ly, 83, &"iron", 0)
				st.put_g(lx + 1, ly, 83, &"iron", 1)
				st.put_g(lx, ly, 84, &"iron", 2)
			# Decorative spear-tip finial above iron transom
			st.fill_box_g(Vector3i(lx, 45, 83), Vector3i(lx + 1, 48, 84), &"gold", 0)
		else:
			# Waist-high viewing spindles on central viewing bay (y=11..14) + crown ironwork (y=45..48)
			for ly in range(11, 15):
				st.put_g(lx, ly, 83, &"iron", 0)
			st.fill_box_g(Vector3i(lx, 45, 83), Vector3i(lx, 47, 84), &"brass", 0)
	# Horizontal riveted iron rails across the barred wings
	st.fill_box_g(Vector3i(24, 22, 83), Vector3i(42, 23, 84), &"iron", 0)
	st.fill_box_g(Vector3i(24, 34, 83), Vector3i(42, 35, 84), &"iron", 0)
	st.fill_box_g(Vector3i(88, 22, 83), Vector3i(100, 23, 84), &"iron", 0)
	st.fill_box_g(Vector3i(88, 34, 83), Vector3i(100, 35, 84), &"iron", 0)
	for riv_x: int in [26, 30, 34, 38, 90, 94, 98]:
		st.put_g(riv_x, 22, 85, &"steel", 0)
		st.put_g(riv_x, 34, 85, &"steel", 0)
	# Heavy Forged Brass Padlock on Keeper's Iron Gate (x=92, y=20, z=85)!
	_stamp_iron_padlock(st, 92, 20, 85)

	# 3. Sun-Warmed Stepped Cream-Limestone Basking Ledge (x=28..78, z=26..66, y=5..15)
	st.fill_masonry_box(Vector3i(28, 5, 26), Vector3i(78, 10, 66), &"limestone")
	st.fill_box_g(Vector3i(32, 11, 28), Vector3i(75, 14, 62), &"cream_ashlar", 0)
	st.fill_box_g(Vector3i(33, 15, 29), Vector3i(74, 15, 61), &"cream_ashlar", 3)
	# Natural carved basking rock boulder backrest behind the lion (x=32..52, z=28..40, y=16..24)
	for ly in range(16, 25):
		for lz in range(28, 42):
			for lx in range(32, 54):
				var nx := (float(lx) - 42.0) / 11.0
				var ny := (float(ly) - 15.0) / 10.0
				var nz := (float(lz) - 34.0) / 7.0
				if nx * nx + ny * ny + nz * nz <= 1.0:
					st.put_g(lx, ly, lz, &"limestone" if ly < 21 else &"cream_ashlar", -1)

	# 4. HERO SCULPTED GOLDEN-MANED BARBARY LION lounging regally on the sun-warmed stone ledge (y=16)!
	_stamp_barbary_lion(st, 56, 16, 48)

	# 5. HEATED STONE FLOOR BRAZIER & FLUE-GRATE prominently visible inside the central viewing bay (x=72..88, z=54..72)!
	# Carved octagonal ashlar hearth ring (y=5..13) with forged iron safety cage bars!
	for ly in range(5, 14):
		for dz in range(-8, 9):
			for dx in range(-8, 9):
				var ad := absi(dx) + absi(dz)
				if ad <= 11 and maxi(absi(dx), absi(dz)) <= 8:
					if ly <= 10 or ad >= 8 or maxi(absi(dx), absi(dz)) >= 6:
						st.put_g(80 + dx, ly, 63 + dz, &"cream_ashlar" if ly == 13 else &"limestone_dark", 0)
	# Riveted iron brazier basket & protective iron spark-hoops anchored solidly into octagonal hearth (ad = 10 <= 11!)
	st.fill_box_g(Vector3i(75, 11, 58), Vector3i(85, 14, 68), &"iron", 1)
	for bx: int in [75, 85]:
		for bz: int in [58, 68]:
			st.fill_box_g(Vector3i(bx, 14, bz), Vector3i(bx, 22, bz), &"iron", 0)
	for lx in range(75, 86):
		st.put_g(lx, 21, 58, &"iron", 0)
		st.put_g(lx, 21, 68, &"iron", 0)
	for lz in range(58, 69):
		st.put_g(75, 21, lz, &"iron", 0)
		st.put_g(85, 21, lz, &"iron", 0)
	if brazier_lit:
		# Glowing coal bed & lively golden-orange flames warming the winter lion terrace!
		st.fill_box_g(Vector3i(76, 14, 59), Vector3i(84, 16, 67), &"ember", 0)
		st.fill_box_g(Vector3i(77, 17, 60), Vector3i(83, 19, 66), &"ember", 1)
		st.fill_box_g(Vector3i(78, 18, 61), Vector3i(82, 22, 65), &"candle_flame", 0)
		st.fill_box_g(Vector3i(79, 23, 62), Vector3i(81, 26, 64), &"candle_flame", 1)
		st.put_g(80, 27, 63, &"candle_flame", 0)
		st.add_light(Vector3(st.wp(80, 30, 63)), &"BRAZIER", 2.8, 19.0)
	else:
		st.fill_box_g(Vector3i(76, 14, 59), Vector3i(84, 15, 67), &"drock", 0)

	# Drinking limestone water-trough & fresh raw meat shank for the Barbary Lion (x=30..44, z=68..76)
	st.fill_box_g(Vector3i(28, 5, 69), Vector3i(42, 10, 77), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(30, 8, 71), Vector3i(40, 10, 75), &"spring_water", 0)
	st.fill_box_g(Vector3i(46, 5, 70), Vector3i(54, 7, 75), &"plank", 0)
	st.fill_box_g(Vector3i(47, 8, 71), Vector3i(52, 10, 74), &"meat_red", 0)
	st.put_g(53, 9, 72, &"ivory_claw", 0)

	# Stacked oak winter firewood cradle outside keeper's bay (x=88..98, z=28..38)
	for wy in range(5, 11):
		st.fill_box_g(Vector3i(88, wy, 29), Vector3i(98, wy, 36), &"oak" if posmod(wy, 2) == 0 else &"doak", 0)

	# 6. Live HeraldryGenerator Royal Lion Wall Banner + Freestanding Royal Menagerie Standard!
	_stamp_heraldic_wall_banner(st, 62, 54, 18, st.plan["arms"], 8, 24)
	_stamp_freestanding_standard(st, 18, 98, 44, st.plan["arms"], 6, 20)
	# Ornamental flowering rose planters flanking the royal steps
	_stamp_terracotta_planter(st, 35, 0, 96, &"rose_bloom", seed_v + 3)
	_stamp_terracotta_planter(st, 89, 0, 96, &"marigold_bloom", seed_v + 9)

	st.door_world_pos = st.wp(62, 0, 98)
	st.walk_start_world = st.wp(62, 0, 108)
	st.walk_target_world = st.wp(62, 5, 76)
	st.anchors["lion_ledge"] = st.wp(56, 16, 48)
	st.anchors["winter_brazier"] = st.wp(88, 16, 57)
	st.anchors["royal_standard"] = st.wp(18, 30, 98)


static func _stamp_barbary_lion(st: _MenagerieBuildState, cx: int, fy: int, cz: int) -> void:
	# Regally lounging Golden-Maned Barbary Lion facing front-right (+X, +Z) so viewer sees full muscular
	# profile, outstretched front paws, voluminous chestnut-and-gold shaggy mane & fierce royal head!

	# 1) Sprawling Muscular Hindquarters & Back (x = cx-18..cx+6, y = fy..fy+13, z = cz-6..cz+7)
	for ly in range(fy, fy + 14):
		for lz in range(cz - 7, cz + 8):
			for lx in range(cx - 19, cx + 8):
				var nx := (float(lx - (cx - 6))) / 13.5
				var ny := (float(ly - (fy + 6))) / 6.8
				var nz := (float(lz - cz)) / 6.5
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var g: StringName = &"lion_coat"
				var sh := 0
				if ly <= fy + 2 and absf(nz) < 0.7:
					g = &"lion_belly"
					sh = 0
				elif ly >= fy + 10:
					sh = 1
				elif lx >= cx + 1:
					g = &"lion_mane"
					sh = 3
				else:
					sh = 0 if VoxelVolume.value_noise(float(lx) * 0.25, float(ly) * 0.25, 7) > 0.45 else 2
				st.put_g(lx, ly, lz, g, sh)

	# Tucked muscular rear haunch & resting back paw (z = cz+5..cz+9)
	st.fill_box_g(Vector3i(cx - 17, fy, cz + 4), Vector3i(cx - 8, fy + 7, cz + 8), &"lion_coat", 0)
	st.fill_box_g(Vector3i(cx - 11, fy, cz + 7), Vector3i(cx - 5, fy + 2, cz + 10), &"lion_coat", 1)
	st.put_g(cx - 5, fy, cz + 8, &"ivory_claw", 0)
	st.put_g(cx - 5, fy, cz + 10, &"ivory_claw", 0)

	# Sweeping Curved Lion Tail arching gracefully behind the haunches with dark chestnut tuft!
	st.line6_g(Vector3i(cx - 18, fy + 5, cz - 1), Vector3i(cx - 24, fy + 3, cz - 4), &"lion_coat", 2)
	st.line6_g(Vector3i(cx - 24, fy + 3, cz - 4), Vector3i(cx - 25, fy + 2, cz + 3), &"lion_coat", 0)
	st.line6_g(Vector3i(cx - 25, fy + 2, cz + 3), Vector3i(cx - 21, fy + 2, cz + 8), &"lion_coat", 1)
	st.fill_box_g(Vector3i(cx - 22, fy + 1, cz + 8), Vector3i(cx - 19, fy + 4, cz + 11), &"lion_mane", 2)

	# 2) Two Powerful Outstretched Forelegs & Broad Clawed Paws projecting proudly toward the front edge!
	for paw_side: Array in [[cx + 4, cz + 4, cx + 12, cz + 12], [cx + 9, cz - 2, cx + 17, cz + 6]]:
		var x0: int = int(paw_side[0])
		var z0: int = int(paw_side[1])
		var x1: int = int(paw_side[2])
		var z1: int = int(paw_side[3])
		for dx in range(-1, 2):
			for dy in range(0, 3):
				st.line6_g(Vector3i(x0 + dx, fy + dy, z0), Vector3i(x1 + dx, fy + dy, z1), &"lion_coat", 1 if dy == 2 else 0)
		# Broad sculpted paw pads + 3 crisp ivory claws
		st.fill_box_g(Vector3i(x1 - 2, fy, z1 - 1), Vector3i(x1 + 2, fy + 2, z1 + 3), &"lion_coat", 1)
		for cl_x in range(x1 - 1, x1 + 2):
			st.put_g(cl_x, fy, z1 + 3, &"ivory_claw", 0)

	# 3) VOLUMINOUS LAYERED SHAGGY BARBARY LION MANE (chestnut, amber-gold & dark russet ruff!)
	var mc := Vector3i(cx + 7, fy + 13, cz + 2)
	for ly in range(fy + 3, fy + 25):
		for lz in range(cz - 9, cz + 13):
			for lx in range(cx - 3, cx + 17):
				var nx := float(lx - mc.x) / 9.5
				var ny := float(ly - mc.y) / 10.5
				var nz := float(lz - mc.z) / 9.8
				var d := nx * nx + ny * ny + nz * nz
				var ruff := sin(float(lx) * 0.75) * 0.08 + cos(float(ly) * 0.85) * 0.08
				if d > 1.0 + ruff:
					continue
				var sh := 2
				if ly >= mc.y + 4:
					sh = 3
				elif d > 0.72:
					sh = 1 if posmod(lx + ly + lz, 3) != 0 else 3
				else:
					sh = 0 if posmod(lx + ly, 2) == 0 else 2
				st.put_g(lx, ly, lz, &"lion_mane", sh)
	# Heavy shaggy Barbary chest-ruff flowing down between the outstretched forelegs!
	st.fill_box_g(Vector3i(cx + 4, fy + 2, cz - 2), Vector3i(cx + 12, fy + 8, cz + 6), &"lion_mane", 0)
	st.fill_box_g(Vector3i(cx + 5, fy + 1, cz - 1), Vector3i(cx + 11, fy + 5, cz + 5), &"lion_mane", 2)

	# 4) NOBLE SCULPTED LION HEAD (turned heroically 3/4 toward front viewer!)
	var hx := cx + 11
	var hy := fy + 13
	var hz := cz + 6
	# Broad royal skull & cheek ruffs
	st.fill_box_g(Vector3i(hx - 4, hy, hz - 3), Vector3i(hx + 4, hy + 8, hz + 4), &"lion_coat", 1)
	st.fill_box_g(Vector3i(hx - 3, hy + 8, hz - 2), Vector3i(hx + 3, hy + 9, hz + 3), &"lion_coat", 0)
	# Prominent regal muzzle & chin protruding cleanly forward (+Z & +X)
	st.fill_box_g(Vector3i(hx - 2, hy, hz + 3), Vector3i(hx + 4, hy + 5, hz + 8), &"lion_coat", 1)
	st.fill_box_g(Vector3i(hx - 1, hy - 1, hz + 4), Vector3i(hx + 3, hy + 1, hz + 7), &"lion_belly", 0)
	# Glossy dark broad nose & fierce mouth crease
	st.fill_box_g(Vector3i(hx, hy + 3, hz + 8), Vector3i(hx + 2, hy + 4, hz + 9), &"beast_nose", 0)
	st.fill_box_g(Vector3i(hx - 1, hy + 1, hz + 8), Vector3i(hx + 3, hy + 1, hz + 8), &"beast_nose", 1)
	# Expressive glowing amber eyes under strong furrowed lion brow!
	st.fill_box_g(Vector3i(hx - 3, hy + 6, hz + 4), Vector3i(hx + 4, hy + 7, hz + 5), &"lion_coat", 2)
	st.put_g(hx - 2, hy + 5, hz + 5, &"beast_eye", 0)
	st.put_g(hx + 3, hy + 5, hz + 5, &"beast_eye", 0)
	st.put_g(hx - 3, hy + 5, hz + 4, &"beast_nose", 0)
	st.put_g(hx + 4, hy + 5, hz + 4, &"beast_nose", 0)
	# Rounded tawny ears peeking proudly through the crown of the chestnut mane!
	for ear_x: int in [hx - 5, hx + 4]:
		st.fill_box_g(Vector3i(ear_x, hy + 8, hz - 1), Vector3i(ear_x + 1, hy + 10, hz + 1), &"lion_coat", 0)
		st.put_g(ear_x, hy + 10, hz, &"lion_mane", 2)


# ===================================================================== 2. Domed Peacock & Songbird Aviary

static func _build_domed_peacock_and_songbird_aviary(st: _MenagerieBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var cx := 60
	var cz := 56

	# Lush emerald palace garden pad with geometric cream-ashlar flagstone walkways!
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var dx := absi(lx - cx)
			var dz := absi(lz - cz)
			var oct_d := maxi(maxi(dx, dz), (dx + dz) * 707 / 1000)
			if oct_d <= 44:
				var is_ring := oct_d >= 38 or (dx <= 6 or dz <= 6)
				if is_ring:
					st.put_g(lx, -1, lz, &"cream_ashlar" if posmod((lx / 4) + (lz / 4), 2) == 0 else &"marble_white", 0)
				else:
					st.put_g(lx, -1, lz, &"grass", -1)
			elif dx <= 7 and lz > cz + 38:
				st.put_g(lx, -1, lz, &"cream_ashlar", posmod(lx + lz, 3))

	# Outer Clipped Royal Garden Boxwood Hedge Border with Roses & Lavender
	for lx in range(6, st.lot.x - 6):
		if absi(lx - cx) > 12:
			st.fill_box_g(Vector3i(lx, 0, 6), Vector3i(lx, 6, 10), &"hedge_box", -1)
			st.fill_box_g(Vector3i(lx, 0, st.lot.z - 10), Vector3i(lx, 5, st.lot.z - 6), &"hedge_box", -1)
			if posmod(lx, 7) == 0:
				st.put_g(lx, 7, 8, &"rose_bloom", 0)
				st.put_g(lx, 6, st.lot.z - 8, &"lavender_bloom", 0)

	# 1. ORNATE OCTAGONAL BRASS-AND-STONE GILDED LATTICE AVIARY DOME!
	# 8 Octagon Vertex Positions around (cx=60, cz=56) at radius R=40
	var verts: Array[Vector2i] = []
	for k in range(8):
		var ang := float(k) * (TAU / 8.0) + (TAU / 16.0)
		verts.append(Vector2i(cx + int(round(cos(ang) * 40.0)), cz + int(round(sin(ang) * 40.0))))

	# Low carved cream-limestone octagonal parapet wall between vertices (leaving front south face open portal!)
	for k in range(8):
		var a: Vector2i = verts[k]
		var b: Vector2i = verts[(k + 1) % 8]
		var is_front_portal := (a.y > cz + 28 and b.y > cz + 28)
		if is_front_portal:
			# Low ornamental marble threshold step only on front portal so viewer sees cleanly inside!
			for t_i in range(0, 41):
				var t := float(t_i) / 40.0
				var px := int(round(lerpf(float(a.x), float(b.x), t)))
				var pz := int(round(lerpf(float(a.y), float(b.y), t)))
				st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, 1, pz + 1), &"marble_white", 0)
			continue
		for t_i in range(0, 45):
			var t := float(t_i) / 44.0
			var px := int(round(lerpf(float(a.x), float(b.x), t)))
			var pz := int(round(lerpf(float(a.y), float(b.y), t)))
			st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, 8, pz + 1), &"limestone", 0)
			st.fill_box_g(Vector3i(px - 2, 9, pz - 2), Vector3i(px + 2, 10, pz + 2), &"marble_white", 0)
			# Delicate vertical gilded brass lattice bars rising from parapet to dome eave ring (y=11..38)
			if posmod(t_i, 7) == 0 and t_i > 3 and t_i < 41:
				for ly in range(11, 39):
					st.put_g(px, ly, pz, &"brass", 0)
			# Horizontal brass eave cornice ring at y=38..39 (3x3 footprint guarantees 6-connectivity!)
			st.fill_box_g(Vector3i(px - 1, 38, pz - 1), Vector3i(px + 1, 39, pz + 1), &"brass", 0)
		# Continuous 6-connected horizontal gilded brass mid-rail between the two corner columns
		st.line6_g(Vector3i(a.x, 24, a.y), Vector3i(b.x, 24, b.y), &"brass", 1)

	# High Arched Gilded Entrance Transom soaring well above the hero fanned Royal Peacock!
	var fa: Vector2i = verts[1]
	var fb: Vector2i = verts[2]
	var prev_a := Vector3i(fa.x, 39, fa.y)
	for t_i in range(1, 41):
		var t := float(t_i) / 40.0
		var px := int(round(lerpf(float(fa.x), float(fb.x), t)))
		var pz := int(round(lerpf(float(fa.y), float(fb.y), t)))
		var arch_lift := int(round(sin(t * PI) * 14.0))
		var cur_a := Vector3i(px, 39 + arch_lift, pz)
		st.line6_g(prev_a, cur_a, &"gold", 0)
		st.line6_g(prev_a + Vector3i(0, 1, 0), cur_a + Vector3i(0, 1, 0), &"brass", 0)
		prev_a = cur_a

	# 8 Fluted Cream-Limestone Corner Columns with Carved Plinths & Gilded Capitals (y=0..40)
	for v: Vector2i in verts:
		st.fill_box_g(Vector3i(v.x - 3, 0, v.y - 3), Vector3i(v.x + 3, 10, v.y + 3), &"cream_ashlar", 1)
		st.fill_box_g(Vector3i(v.x - 2, 11, v.y - 2), Vector3i(v.x + 2, 36, v.y + 2), &"cream_ashlar", 0)
		st.fill_box_g(Vector3i(v.x - 3, 37, v.y - 3), Vector3i(v.x + 3, 39, v.y + 3), &"gold", 0)
		st.fill_box_g(Vector3i(v.x - 2, 40, v.y - 2), Vector3i(v.x + 2, 41, v.y + 2), &"brass", 1)

	# Soaring Curved Octagonal Ribbed Brass-and-Gilt Lattice Dome (y=40..76) converging to Golden Cupola Finial!
	var dome_base_y := 40
	var dome_h := 34
	var ring_r := 7.0
	for k in range(8):
		var v: Vector2i = verts[k]
		var prev := Vector3i(v.x, dome_base_y, v.y)
		for step in range(1, 25):
			var t := float(step) / 24.0
			var theta := t * (PI * 0.5)
			var rad_scale := cos(theta)
			var rx := float(cx) + (float(v.x - cx)) * (rad_scale * 0.82 + 0.18 * (ring_r / 40.0))
			var rz := float(cz) + (float(v.y - cz)) * (rad_scale * 0.82 + 0.18 * (ring_r / 40.0))
			var ry := float(dome_base_y) + sin(theta) * float(dome_h)
			var cur := Vector3i(int(round(rx)), int(round(ry)), int(round(rz)))
			st.line6_g(prev, cur, &"brass", 0)
			st.line6_g(prev + Vector3i(0, 1, 0), cur + Vector3i(0, 1, 0), &"gold", 0)
			prev = cur

	# 3 Concentric Octagonal Gilded Dome Hoops (y=51, 61, 69) + Upper Lantern Ring (y=74)
	for hoop_t: float in [0.32, 0.62, 0.86, 1.0]:
		var theta := hoop_t * (PI * 0.5)
		var r_s := cos(theta) * 0.82 + 0.18 * (ring_r / 40.0)
		var hy := dome_base_y + int(round(sin(theta) * float(dome_h)))
		for k in range(8):
			var va: Vector2i = verts[k]
			var vb: Vector2i = verts[(k + 1) % 8]
			var pa := Vector3i(cx + int(round(float(va.x - cx) * r_s)), hy, cz + int(round(float(va.y - cz) * r_s)))
			var pb := Vector3i(cx + int(round(float(vb.x - cx) * r_s)), hy, cz + int(round(float(vb.y - cz) * r_s)))
			st.line6_g(pa, pb, &"brass" if hoop_t < 0.95 else &"gold", 0)

	# Gilded Imperial Cupola Crown & Spire Finial atop the Aviary Dome (y=74..89)
	var cup_y := dome_base_y + dome_h
	for ly in range(cup_y, cup_y + 8):
		var r := maxi(1, 7 - (ly - cup_y))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					st.put_g(cx + dx, ly, cz + dz, &"gold" if posmod(ly, 2) == 0 else &"brass", 0)
	st.fill_box_g(Vector3i(cx, cup_y + 8, cz), Vector3i(cx, cup_y + 14, cz), &"gold", 3)
	st.fill_box_g(Vector3i(cx - 1, cup_y + 10, cz - 1), Vector3i(cx + 1, cup_y + 11, cz + 1), &"gold", 0)

	# 2. TIERED CARVED MARBLE COURTYARD BIRDBATH FOUNTAIN (center cx=60, cz=52, y=0..22)
	for ly in range(0, 7):
		for dz in range(-11, 12):
			for dx in range(-11, 12):
				var d := Vector2(float(dx), float(dz)).length()
				if d <= 11.2:
					if ly <= 2 or d >= 9.0:
						st.put_g(cx + dx, ly, cz - 4 + dz, &"marble_white" if ly == 6 else &"cream_ashlar", 0)
					elif ly <= 5:
						st.put_g(cx + dx, ly, cz - 4 + dz, &"spring_water", 0 if d < 7.0 else 3)
	# Central fluted marble fountain pedestal & upper scalloped birdbath basin
	st.fill_box_g(Vector3i(cx - 3, 3, cz - 7), Vector3i(cx + 3, 14, cz - 1), &"marble_white", 1)
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			var d := Vector2(float(dx), float(dz)).length()
			if d <= 7.2:
				st.put_g(cx + dx, 15, cz - 4 + dz, &"marble_white", 0)
				if d >= 5.2:
					st.put_g(cx + dx, 16, cz - 4 + dz, &"marble_white", 0)
				else:
					st.put_g(cx + dx, 16, cz - 4 + dz, &"spring_water", 1)
	# Gentle foaming jet spire rising in the center of the birdbath
	st.fill_box_g(Vector3i(cx - 1, 16, cz - 5), Vector3i(cx + 1, 20, cz - 3), &"water_foam", 0)
	st.put_g(cx, 21, cz - 4, &"water_foam", 2)

	# 3. HERO SCULPTED IRIDESCENT ROYAL PEACOCK #1 (Full Fanned Jewel Tail-Plume Display atop Front-Left Plinth!)
	# Carved cream-ashlar display plinth positioned cleanly inside open entrance sightline (x=37..51, z=48..62, y=0..6)
	st.fill_box_g(Vector3i(38, 0, 49), Vector3i(50, 5, 61), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(37, 6, 48), Vector3i(51, 6, 62), &"marble_white", 0)
	_stamp_fanned_royal_peacock(st, 44, 7, 55)

	# 4. HERO SCULPTED ROYAL PEACOCK #2 (Strutting in Right Courtyard Garden with Sweeping Emerald Train!)
	_stamp_strutting_royal_peacock(st, 78, 0, 64)

	# 5. Perched Jewel Songbirds on Birdbath Rim & Gilded Brass Perch Arch!
	# Brass interior perch branch spanning from left column to right-rear shrub area
	st.line6_g(Vector3i(cx - 10, 0, cz - 24), Vector3i(cx - 10, 24, cz - 24), &"oak", 0)
	st.line6_g(Vector3i(cx - 10, 22, cz - 24), Vector3i(cx + 8, 22, cz - 24), &"brass", 0)
	st.line6_g(Vector3i(cx + 8, 24, cz - 24), Vector3i(cx + 8, 0, cz - 24), &"oak", 0)
	# Two bright songbirds perched on the brass cross-bar
	for sbx: int in [cx - 5, cx + 3]:
		st.fill_box_g(Vector3i(sbx - 1, 23, cz - 25), Vector3i(sbx + 1, 25, cz - 23), &"peacock_teal" if sbx < cx else &"marigold_bloom", 0)
		st.put_g(sbx, 26, cz - 23, &"peacock_cobalt" if sbx < cx else &"rose_bloom", 0)
		st.put_g(sbx, 26, cz - 22, &"peacock_eye_gold", 0)
		st.line6_g(Vector3i(sbx, 23, cz - 25), Vector3i(sbx, 22, cz - 28), &"peacock_cobalt", 0)

	# 6. Lush Flowering Courtyard Shrubs & Terracotta Planters inside & outside the Aviary!
	_stamp_flowering_shrub(st, 34, 0, 32, 6, &"rose_bloom", seed_v + 5)
	_stamp_flowering_shrub(st, 86, 0, 34, 6, &"lavender_bloom", seed_v + 11)
	_stamp_flowering_shrub(st, 88, 0, 74, 5, &"marigold_bloom", seed_v + 17)
	_stamp_flowering_shrub(st, 32, 0, 76, 5, &"rose_bloom", seed_v + 23)
	_stamp_terracotta_planter(st, 42, 0, 96, &"rose_bloom", seed_v + 29)
	_stamp_terracotta_planter(st, 78, 0, 96, &"lavender_bloom", seed_v + 31)

	# 7. Live HeraldryGenerator Imperial Aviary Standard & Brass Garden Lanterns!
	_stamp_freestanding_standard(st, 16, 94, 42, st.plan["arms_aviary"], 5, 18)
	for lx_p: int in [46, 74]:
		st.fill_box_g(Vector3i(lx_p, 0, 92), Vector3i(lx_p + 1, 14, 93), &"brass", 1)
		st.fill_box_g(Vector3i(lx_p - 1, 15, 91), Vector3i(lx_p + 2, 18, 94), &"brass", 0)
		st.fill_box_g(Vector3i(lx_p, 16, 92), Vector3i(lx_p + 1, 17, 93), &"lamp", 0)
		st.add_light(Vector3(st.wp(lx_p, 19, 92)), &"LAMP", 1.7, 14.0)

	st.door_world_pos = st.wp(cx, 0, 96)
	st.walk_start_world = st.wp(cx, 0, 108)
	st.walk_target_world = st.wp(cx, 1, 74)
	st.anchors["fanned_peacock"] = st.wp(41, 14, 51)
	st.anchors["birdbath_fountain"] = st.wp(cx, 16, cz - 4)
	st.anchors["aviary_dome_apex"] = st.wp(cx, cup_y + 10, cz)


static func _stamp_fanned_royal_peacock(st: _MenagerieBuildState, cx: int, fy: int, cz: int) -> void:
	# Dramatic Hero Royal Peacock displaying a MASSIVE iridescent fanned tail-plume train behind its cobalt body!
	# Legs firmly grounded on the pedestal (y = fy..fy+5)
	st.fill_box_g(Vector3i(cx - 2, fy, cz + 1), Vector3i(cx - 1, fy + 5, cz + 2), &"bronze_dark", 0)
	st.fill_box_g(Vector3i(cx + 1, fy, cz + 1), Vector3i(cx + 2, fy + 5, cz + 2), &"bronze_dark", 0)
	st.fill_box_g(Vector3i(cx - 3, fy, cz + 2), Vector3i(cx - 1, fy, cz + 4), &"bronze_dark", 1)
	st.fill_box_g(Vector3i(cx + 1, fy, cz + 2), Vector3i(cx + 3, fy, cz + 4), &"bronze_dark", 1)

	# Iridescent Royal Cobalt-and-Teal Plump Avian Torso & Folded Wings (y = fy+5..fy+13, z = cz-3..cz+5)
	for ly in range(fy + 5, fy + 14):
		for lz in range(cz - 3, cz + 6):
			for lx in range(cx - 5, cx + 6):
				var nx := float(lx - cx) / 5.0
				var ny := float(ly - (fy + 9)) / 4.2
				var nz := float(lz - (cz + 1)) / 4.5
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var g: StringName = &"peacock_cobalt"
				if absi(lx - cx) >= 3 and ly >= fy + 7:
					g = &"peacock_teal" if posmod(lx + ly, 2) == 0 else &"peacock_emerald"
				st.put_g(lx, ly, lz, g, 1 if lz >= cz + 3 else 0)

	# Graceful S-Curved Cobalt Neck & Crowned Head facing proudly forward (+Z)!
	st.line6_g(Vector3i(cx, fy + 12, cz + 3), Vector3i(cx, fy + 18, cz + 5), &"peacock_cobalt", 1)
	st.line6_g(Vector3i(cx - 1, fy + 12, cz + 3), Vector3i(cx - 1, fy + 17, cz + 5), &"peacock_cobalt", 0)
	st.line6_g(Vector3i(cx + 1, fy + 12, cz + 3), Vector3i(cx + 1, fy + 17, cz + 5), &"peacock_cobalt", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 18, cz + 4), Vector3i(cx + 1, fy + 21, cz + 7), &"peacock_cobalt", 1)
	# Golden beak & bright dark eyes + triple-plume imperial golden crown crest!
	st.fill_box_g(Vector3i(cx, fy + 19, cz + 8), Vector3i(cx, fy + 19, cz + 9), &"peacock_eye_gold", 1)
	st.put_g(cx - 1, fy + 20, cz + 6, &"ivory_claw", 0)
	st.put_g(cx + 1, fy + 20, cz + 6, &"ivory_claw", 0)
	st.line6_g(Vector3i(cx, fy + 21, cz + 5), Vector3i(cx - 2, fy + 25, cz + 4), &"peacock_eye_gold", 0)
	st.line6_g(Vector3i(cx, fy + 21, cz + 5), Vector3i(cx, fy + 26, cz + 4), &"peacock_eye_gold", 1)
	st.line6_g(Vector3i(cx, fy + 21, cz + 5), Vector3i(cx + 2, fy + 25, cz + 4), &"peacock_eye_gold", 0)

	# MASSIVE SEMICIRCULAR IRIDESCENT FANNED TAIL-PLUME TRAIN (z = cz-4..cz-2, radius ~ 19 voxels!)
	# Connected solidly to torso rear (cz-3) so 0 floaters!
	var fan_cy := fy + 9
	var fan_r := 19.0
	for ly in range(fy + 4, fy + 31):
		for lx in range(cx - 19, cx + 20):
			var dx := float(lx - cx)
			var dy := float(ly - fan_cy)
			if dy < -4.5:
				continue
			var dist := sqrt(dx * dx + dy * dy)
			if dist > fan_r:
				continue
			# Slight graceful forward cup at edges of the plume screen
			var fz := cz - 4 + (1 if dist > 13.0 else 0)
			# Concentric jewel plumage bands + golden iridescent eye-spots (ocelli)!
			var ang := atan2(dy, dx)
			var ray_idx := int(round((ang + PI) * 5.2))
			var is_eye := false
			for er: float in [11.5, 16.2]:
				if absf(dist - er) <= 1.35:
					var spoke_phase := absf(fmod(ang * 5.2 + 20.0, 1.0) - 0.5)
					if spoke_phase <= 0.22:
						is_eye = true
			var grp: StringName = &"peacock_emerald"
			var sh := 0
			if is_eye:
				var is_core := absf(dist - 11.5) <= 0.65 or absf(dist - 16.2) <= 0.65
				grp = &"peacock_cobalt" if is_core else &"peacock_eye_gold"
				sh = 1
			elif dist > 16.8:
				grp = &"peacock_cobalt"
				sh = 1 if posmod(ray_idx, 2) == 0 else 0
			elif dist > 12.2:
				grp = &"peacock_teal" if posmod(ray_idx, 2) == 0 else &"peacock_emerald"
				sh = 1
			else:
				grp = &"peacock_emerald" if posmod(lx + ly, 3) != 0 else &"peacock_teal"
				sh = 0
			st.put_g(lx, ly, fz, grp, sh)
			if dist <= 13.5:
				st.put_g(lx, ly, cz - 3, grp, 2)


static func _stamp_strutting_royal_peacock(st: _MenagerieBuildState, cx: int, fy: int, cz: int) -> void:
	# Second Royal Peacock strutting gracefully in profile (facing left-forward -X) with long sweeping emerald-gold train!
	st.fill_box_g(Vector3i(cx - 1, fy, cz - 1), Vector3i(cx, fy + 6, cz), &"bronze_dark", 0)
	st.fill_box_g(Vector3i(cx + 2, fy, cz + 1), Vector3i(cx + 3, fy + 6, cz + 2), &"bronze_dark", 0)
	# Sleek oval cobalt-teal body
	for ly in range(fy + 6, fy + 13):
		for lz in range(cz - 3, cz + 4):
			for lx in range(cx - 5, cx + 6):
				var d := pow(float(lx - cx) / 5.5, 2.0) + pow(float(ly - (fy + 9)) / 3.4, 2.0) + pow(float(lz - cz) / 3.2, 2.0)
				if d <= 1.0:
					st.put_g(lx, ly, lz, &"peacock_cobalt" if lx <= cx else &"peacock_teal", 1 if ly > fy + 9 else 0)
	# Sweeping trailing emerald & gold plume train flowing gracefully down to the courtyard floor (+X)
	for step in range(0, 17):
		var tx := cx + 4 + step
		var ty := maxi(fy, fy + 9 - (step * 9) / 16)
		var hw := 2 + (step / 6)
		for dz in range(-hw, hw + 1):
			var is_eye := (step == 7 or step == 13) and absi(dz) <= 1
			var g: StringName = &"peacock_eye_gold" if is_eye else (&"peacock_emerald" if posmod(step + dz, 2) == 0 else &"peacock_teal")
			st.put_g(tx, ty, cz + dz, g, 1 if is_eye else 0)
			if ty > fy:
				st.put_g(tx, ty - 1, cz + dz, &"peacock_emerald", 2)
	# S-curved neck, head & crown crest facing -X
	st.line6_g(Vector3i(cx - 4, fy + 10, cz), Vector3i(cx - 7, fy + 18, cz), &"peacock_cobalt", 1)
	st.line6_g(Vector3i(cx - 4, fy + 11, cz + 1), Vector3i(cx - 7, fy + 18, cz + 1), &"peacock_cobalt", 0)
	st.fill_box_g(Vector3i(cx - 9, fy + 17, cz - 1), Vector3i(cx - 6, fy + 20, cz + 1), &"peacock_cobalt", 1)
	st.fill_box_g(Vector3i(cx - 11, fy + 18, cz), Vector3i(cx - 10, fy + 18, cz), &"peacock_eye_gold", 1)
	st.line6_g(Vector3i(cx - 7, fy + 20, cz), Vector3i(cx - 6, fy + 24, cz), &"peacock_eye_gold", 0)
	st.put_g(cx - 7, fy + 24, cz, &"peacock_eye_gold", 1)


# ===================================================================== 3. Travelling Diplomatic Beast Wagon

static func _build_travelling_diplomatic_beast_wagon(st: _MenagerieBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# Royal diplomatic cobblestone highway with grassy roadside verge & stone curbs!
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz < 20 or lz >= st.lot.z - 20:
				st.put_g(lx, -1, lz, &"grass", -1)
			elif lz == 20 or lz == st.lot.z - 21:
				st.put_g(lx, -1, lz, &"cream_ashlar", 1)

	# Carved Royal League Milestone & Roadside Flowering Grass Verge (rear-left)
	st.fill_box_g(Vector3i(11, 0, 12), Vector3i(17, 13, 18), &"limestone", 0)
	st.fill_box_g(Vector3i(12, 14, 13), Vector3i(16, 17, 17), &"cream_ashlar", 3)
	_stamp_flowering_shrub(st, 24, 0, 12, 4, &"marigold_bloom", seed_v + 4)
	_stamp_flowering_shrub(st, 102, 0, 13, 5, &"rose_bloom", seed_v + 8)

	# 1. FOUR LARGE SPOKED OAK-AND-IRON CARRIAGE WHEELS (grounded solidly at y=0!)
	var wheel_y := 11
	var wheel_r := 11.0
	for wx: int in [36, 86]:
		for wz: int in [33, 73]:
			_stamp_spoked_carriage_wheel(st, wx, wheel_y, wz, wheel_r)
		# Heavy oak undercarriage axle beam connecting front & rear wheels
		st.fill_box_g(Vector3i(wx - 2, wheel_y - 1, 35), Vector3i(wx + 2, wheel_y + 1, 71), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 1, wheel_y + 2, 37), Vector3i(wx + 1, wheel_y + 3, 69), &"iron", 0)

	# 2. ORNATE SCARLET-AND-GILT WAGON DECK & ROYAL CHASSIS (x=24..98, y=14..18, z=36..70)
	st.fill_box_g(Vector3i(24, 14, 36), Vector3i(98, 17, 70), &"scarlet_wood", 0)
	# Gilded gold side mouldings & brass scroll corner brackets!
	for lx in range(24, 99):
		st.put_g(lx, 14, 36, &"gold", 0)
		st.put_g(lx, 17, 36, &"gold", 1)
		st.put_g(lx, 14, 70, &"gold", 0)
		st.put_g(lx, 17, 70, &"gold", 1)
	for lz in range(36, 71):
		st.put_g(24, 14, lz, &"gold", 0)
		st.put_g(24, 17, lz, &"gold", 1)
		st.put_g(98, 14, lz, &"gold", 0)
		st.put_g(98, 17, lz, &"gold", 1)
	# Interior plank deck & thick golden straw bedding (y=18, strictly matte CLOTH §3.4!)
	st.fill_box_g(Vector3i(26, 17, 38), Vector3i(94, 17, 68), &"plank", 0)
	for lz in range(39, 68):
		for lx in range(28, 92):
			var sh := posmod(lx * 3 + lz * 5, 3)
			st.put_g(lx, 18, lz, &"straw_bed", sh)
			if posmod(lx * 7 + lz * 11, 13) == 0:
				st.put_g(lx, 19, lz, &"straw_bed", 0)

	# Front Harness Draft Shafts & Grounded Oak Prop-Rest (x=99..118)
	for sz: int in [44, 62]:
		st.line6_g(Vector3i(98, 15, sz), Vector3i(118, 13, sz), &"oak", 0)
		st.line6_g(Vector3i(98, 16, sz), Vector3i(118, 14, sz), &"oak", 1)
	st.fill_box_g(Vector3i(112, 13, 44), Vector3i(114, 14, 62), &"doak", 0)
	st.fill_box_g(Vector3i(112, 0, 52), Vector3i(114, 13, 54), &"doak", 1) # Grounded rest prop (0 floaters!)

	# 3. RIVETED IRON BEAST-CAGE BARS & GILDED CORNER PILLARS (y=18..46)
	# 4 Carved Scarlet-and-Gold Corner Posts
	for px: int in [25, 91]:
		for pz: int in [37, 68]:
			st.fill_box_g(Vector3i(px, 18, pz), Vector3i(px + 2, 46, pz + 2), &"scarlet_wood", 0)
			st.fill_box_g(Vector3i(px, 18, pz), Vector3i(px + 2, 20, pz + 2), &"gold", 0)
			st.fill_box_g(Vector3i(px, 44, pz), Vector3i(px + 2, 46, pz + 2), &"gold", 0)
	# Upper scarlet-and-gold architrave frame around cage top (y=44..47)
	st.fill_box_g(Vector3i(25, 44, 37), Vector3i(93, 47, 39), &"scarlet_wood", 0)
	st.fill_box_g(Vector3i(25, 44, 68), Vector3i(93, 47, 70), &"scarlet_wood", 0)
	st.fill_box_g(Vector3i(25, 44, 37), Vector3i(27, 47, 70), &"scarlet_wood", 0)
	st.fill_box_g(Vector3i(91, 44, 37), Vector3i(93, 47, 70), &"scarlet_wood", 0)
	for lx in range(25, 94):
		st.put_g(lx, 44, 70, &"gold", 0)
		st.put_g(lx, 47, 70, &"gold", 1)
		st.put_g(lx, 44, 37, &"gold", 0)
		st.put_g(lx, 47, 37, &"gold", 1)

	# Forged-Iron Viewing Bars along front & rear faces (framed cleanly on left & right of Spotted Pard's head!)
	for lx: int in [32, 39, 46, 53, 60, 67, 83, 88]:
		for ly in range(18, 44):
			st.put_g(lx, ly, 69, &"iron", 0)
	for lx in range(32, 89, 7):
		for ly in range(18, 44):
			st.put_g(lx, ly, 38, &"iron", 1)
	# Horizontal riveted iron mid-bars on back wall & end walls (keeping front center wide open for clear beast silhouette!)
	st.fill_box_g(Vector3i(27, 30, 38), Vector3i(91, 31, 38), &"iron", 0)
	for lz in range(42, 66, 5):
		for ly in range(18, 44):
			st.put_g(26, ly, lz, &"iron", 0)
			st.put_g(92, ly, lz, &"iron", 1)
	# Heavy Riveted Rear Iron Gate-Chain & Forged Brass Padlock on left door (x=24..26, z=44..64)!
	st.fill_box_g(Vector3i(25, 29, 41), Vector3i(26, 31, 66), &"iron", 0)
	st.line6_g(Vector3i(24, 31, 46), Vector3i(24, 24, 52), &"iron", 1)
	st.line6_g(Vector3i(24, 24, 52), Vector3i(24, 31, 58), &"iron", 1)
	_stamp_iron_padlock(st, 23, 27, 53)

	# 4. MATTE SCARLET-AND-GILT VELVET ROYAL CANOPY ROOF (STYLE_RULES §3.4 — sway == 0.0, Surface.CLOTH!)
	# Curved arched barrel-vault canopy spanning x=23..95, z=35..72, grounded solidly on y=47 architrave!
	for px_b: int in [26, 48, 70, 92]:
		st.fill_box_g(Vector3i(px_b, 46, 37), Vector3i(px_b, 53, 39), &"brass", 0)
		st.fill_box_g(Vector3i(px_b, 46, 68), Vector3i(px_b, 53, 70), &"brass", 0)
	for lx in range(23, 96):
		var is_rib := posmod(lx - 25, 14) == 0
		var prev_ry := 47
		for lz in range(35, 73):
			var u := absf(float(lz) - 53.5) / 19.0
			var roof_y := 46 + int(round(sqrt(maxf(0.0, 1.0 - u * u)) * 13.0))
			var is_edge := (lx <= 24 or lx >= 94 or lz <= 36 or lz >= 71)
			var g: StringName = &"her_fringe" if is_edge else (&"brass" if is_rib and roof_y > 51 else &"velvet_crimson")
			var sh := 0 if not is_edge else 1
			if g == &"velvet_crimson":
				sh = 1 if (u < 0.35) else (0 if u < 0.72 else 2)
			var lo_y := mini(roof_y - 1, prev_ry)
			var hi_y := maxi(roof_y, prev_ry - 1)
			if lz == 35 or lz == 72:
				lo_y = 47
			for ly in range(lo_y, hi_y + 1):
				st.put_g(lx, ly, lz, g if ly == hi_y else &"velvet_crimson", sh if ly == hi_y else 2)
			prev_ry = roof_y
		# Decorative scalloped matte gold fringe hanging cleanly from eaves (y=46..47, 6-connected to y=47!)
		var drop := 2 if posmod(lx, 4) < 2 else 1
		for dy in range(0, drop):
			st.put_g(lx, 47 - dy, 35, &"her_fringe", 0)
			st.put_g(lx, 47 - dy, 72, &"her_fringe", 0)
	# Gilded Imperial Crest Finials along the canopy roof ridge!
	for rx: int in [30, 59, 88]:
		st.fill_box_g(Vector3i(rx - 1, 59, 52), Vector3i(rx + 1, 62, 55), &"gold", 0)
		st.put_g(rx, 63, 53, &"gold", 3)

	# 5. HERO SCULPTED SPOTTED HUNTING PARD crouching alertly inside the royal caravan!
	_stamp_spotted_hunting_pard(st, 58, 19, 54)

	# 6. HOOPED OAK WATER-CASK, COACHMAN'S BENCH & BRASS CARRIAGE LANTERNS (front rack x=93..103)!
	st.fill_box_g(Vector3i(93, 18, 40), Vector3i(102, 23, 66), &"plank", 0)
	# Hooped Oak Water-Cask strapped onto the front carriage deck (x=94..102, y=24..34, z=43..55)
	for ly in range(24, 35):
		for lz in range(43, 56):
			for lx in range(94, 102):
				var ny := (float(ly) - 29.0) / 5.2
				var nz := (float(lz) - 49.0) / 6.0
				if ny * ny + nz * nz <= 1.0:
					var is_hoop := (lx == 95 or lx == 100)
					st.put_g(lx, ly, lz, &"iron" if is_hoop else &"oak", 0 if is_hoop else posmod(ly + lz, 3))
	# Brass water-spigot & leather strap
	st.fill_box_g(Vector3i(102, 27, 49), Vector3i(103, 28, 49), &"brass", 0)
	# Feed & Grooming Chest beside cask (z=57..66)
	st.fill_box_g(Vector3i(94, 24, 57), Vector3i(101, 30, 65), &"doak", 0)
	st.fill_box_g(Vector3i(94, 27, 57), Vector3i(101, 27, 65), &"brass", 0)
	# Glowing Brass Carriage Lanterns bolted solidly onto front corner posts (x=92..98)
	for lz_l: int in [37, 69]:
		st.fill_box_g(Vector3i(92, 38, lz_l), Vector3i(98, 40, lz_l), &"iron", 0)
		st.fill_box_g(Vector3i(97, 36, lz_l - 1), Vector3i(100, 41, lz_l + 1), &"brass", 0)
		st.fill_box_g(Vector3i(98, 37, lz_l), Vector3i(99, 40, lz_l), &"lamp", 0)
		st.add_light(Vector3(st.wp(99, 39, lz_l)), &"LAMP", 1.8, 15.0)

	# 7. LIVE HERALDRYGENERATOR FOREIGN ENVOY DIPLOMATIC BANNER flying proudly behind the caravan!
	_stamp_freestanding_standard(st, 14, 62, 54, st.plan["arms_envoy"], 6, 20)

	st.door_world_pos = st.wp(59, 0, 74)
	st.walk_start_world = st.wp(59, 0, 96)
	st.walk_target_world = st.wp(59, 1, 76)
	st.anchors["spotted_pard"] = st.wp(58, 24, 54)
	st.anchors["iron_lock_chain"] = st.wp(24, 28, 53)
	st.anchors["envoy_banner"] = st.wp(14, 42, 62)


static func _stamp_spoked_carriage_wheel(st: _MenagerieBuildState, cx: int, cy: int, cz: int, rad: float) -> void:
	# Circular iron-shod oak spoked wheel in XY plane at Z = cz..cz+2 (grounded cleanly at y=0!)
	for dy in range(-12, 13):
		for dx in range(-12, 13):
			var d := sqrt(float(dx * dx + dy * dy))
			if d >= rad - 2.0 and d <= rad + 0.45:
				var g: StringName = &"iron" if d >= rad - 0.8 else &"oak"
				st.put_g(cx + dx, cy + dy, cz, g, 0)
				st.put_g(cx + dx, cy + dy, cz + 1, g, 1)
	# 8 Radial Oak Spokes (6-connected via line6_g!)
	for k in range(8):
		var a := float(k) * (TAU / 8.0)
		var ex := cx + int(round(cos(a) * (rad - 1.5)))
		var ey := cy + int(round(sin(a) * (rad - 1.5)))
		st.line6_g(Vector3i(cx, cy, cz), Vector3i(ex, ey, cz), &"plank", 0)
		st.line6_g(Vector3i(cx, cy, cz + 1), Vector3i(ex, ey, cz + 1), &"oak", 0)
	# Carved Gilded Brass Hubcap
	st.fill_box_g(Vector3i(cx - 2, cy - 2, cz - 1), Vector3i(cx + 2, cy + 2, cz + 2), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 1), Vector3i(cx + 1, cy + 1, cz + 2), &"gold", 0)


static func _stamp_spotted_hunting_pard(st: _MenagerieBuildState, cx: int, fy: int, cz: int) -> void:
	# Sleek lithe golden-ochre Spotted Hunting Pard (Cheetah / Leopard) with crisp charcoal rosettes,
	# royal crimson diplomatic collar, alert feline head & curling spotted tail!
	# 1) Grounded athletic forelegs & muscular crouched hind legs (y = fy..fy+9)
	st.fill_box_g(Vector3i(cx - 14, fy, cz - 4), Vector3i(cx - 9, fy + 8, cz - 1), &"pard_coat", 0)
	st.fill_box_g(Vector3i(cx - 12, fy, cz + 2), Vector3i(cx - 7, fy + 8, cz + 5), &"pard_coat", 1)
	st.fill_box_g(Vector3i(cx + 6, fy, cz - 4), Vector3i(cx + 10, fy + 10, cz - 1), &"pard_coat", 0)
	st.fill_box_g(Vector3i(cx + 9, fy, cz + 2), Vector3i(cx + 13, fy + 10, cz + 5), &"pard_coat", 1)
	# Ivory paw toes
	for px: int in [cx + 10, cx + 13]:
		st.put_g(px + 1, fy, cz + 3, &"ivory_claw", 0)
		st.put_g(px + 1, fy, cz - 2, &"ivory_claw", 0)

	# 2) Sleek Arched Feline Torso (x = cx-15..cx+13, y = fy+6..fy+15, z = cz-5..cz+5) with crisp rosettes!
	for ly in range(fy + 6, fy + 16):
		for lz in range(cz - 5, cz + 6):
			for lx in range(cx - 15, cx + 14):
				var nx := float(lx - (cx - 1)) / 14.5
				var ny := float(ly - (fy + 10.5)) / 4.8
				var nz := float(lz - cz) / 4.8
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var g: StringName = &"pard_coat"
				var sh := 0
				if ly <= fy + 7 and absf(nz) < 0.72:
					g = &"pard_belly"
				elif ly >= fy + 9 and posmod(lx * 5 + ly * 7 + lz * 3, 9) <= 1:
					g = &"pard_spot"
				else:
					sh = 1 if ly >= fy + 13 else 0
				st.put_g(lx, ly, lz, g, sh)

	# 3) Royal Scarlet-and-Gold Diplomatic Leather Collar around muscular neck!
	for step in range(0, 6):
		var nx_c := cx + 11 + step
		var ny_c := fy + 12 + step
		for dz in range(-3, 4):
			for dx in range(-2, 3):
				if absi(dx) + absi(dz) <= 4:
					var is_collar := (step == 1 or step == 2)
					var g: StringName = &"velvet_crimson" if is_collar else &"pard_coat"
					if is_collar and step == 2 and dz == 3:
						g = &"gold"
					st.put_g(nx_c + dx, ny_c, cz + dz, g, 0)

	# 4) Sculpted Alert Feline Head with Tear-Streaks, Keen Amber Eyes & Rounded Ears!
	var hx := cx + 17
	var hy := fy + 16
	st.fill_box_g(Vector3i(hx - 3, hy, cz - 3), Vector3i(hx + 3, hy + 5, cz + 3), &"pard_coat", 1)
	st.fill_box_g(Vector3i(hx + 3, hy, cz - 2), Vector3i(hx + 6, hy + 3, cz + 2), &"pard_coat", 0)
	st.fill_box_g(Vector3i(hx + 3, hy, cz - 1), Vector3i(hx + 6, hy, cz + 1), &"pard_belly", 0)
	st.fill_box_g(Vector3i(hx + 6, hy + 1, cz - 1), Vector3i(hx + 6, hy + 2, cz + 1), &"beast_nose", 0)
	# Amber predator eyes & dark cheetah tear-stripes
	st.put_g(hx + 2, hy + 3, cz + 3, &"beast_eye", 0)
	st.put_g(hx + 2, hy + 3, cz - 3, &"beast_eye", 0)
	st.put_g(hx + 3, hy + 2, cz + 3, &"pard_spot", 0)
	st.put_g(hx + 3, hy + 2, cz - 3, &"pard_spot", 0)
	# Rounded spotted ears
	for ez: int in [cz - 3, cz + 2]:
		st.fill_box_g(Vector3i(hx - 2, hy + 5, ez), Vector3i(hx, hy + 7, ez + 1), &"pard_coat", 0)
		st.put_g(hx - 2, hy + 7, ez, &"pard_spot", 0)

	# 5) Long Curling Spotted Hunting-Pard Tail sweeping along rear of carriage!
	st.line6_g(Vector3i(cx - 15, fy + 10, cz), Vector3i(cx - 22, fy + 6, cz - 4), &"pard_coat", 0)
	st.line6_g(Vector3i(cx - 22, fy + 6, cz - 4), Vector3i(cx - 24, fy + 2, cz + 2), &"pard_spot", 0)
	st.line6_g(Vector3i(cx - 24, fy + 2, cz + 2), Vector3i(cx - 19, fy + 1, cz + 6), &"pard_coat", 1)
	st.fill_box_g(Vector3i(cx - 19, fy + 1, cz + 6), Vector3i(cx - 17, fy + 2, cz + 7), &"pard_spot", 0)


# ===================================================================== 4. Keeper's Veterinary & Meat Lodge + Arctic Bear Pool

static func _build_keepers_veterinary_and_meat_lodge(st: _MenagerieBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# Ground pad: cobbled royal courtyard on left (x<66), alpine mossy stone park on right (x>=66)
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx >= 66:
				st.put_g(lx, -1, lz, &"granite_wet" if (lx >= 72 and lz >= 26 and lz <= 90) else &"grass", -1)
			elif lx < 7 or lz < 8 or lz >= st.lot.z - 8:
				st.put_g(lx, -1, lz, &"grass", -1)

	# ==================== LEFT HALF: STONE ROYAL KEEPER'S VETERINARY & BUTCHER LODGE (x=10..64, z=14..84)
	# Raised stone floor foundation
	st.fill_masonry_box(Vector3i(10, 0, 14), Vector3i(64, 2, 84), &"limestone")
	st.fill_box_g(Vector3i(11, 2, 15), Vector3i(63, 2, 83), &"cream_ashlar", 1)
	# Rear stone wall (z=14..18) & Left stone wall (x=10..14) & Right partition wall with viewing arch (x=60..64)
	st.fill_masonry_box(Vector3i(10, 3, 14), Vector3i(64, 42, 18), &"limestone")
	st.fill_masonry_box(Vector3i(10, 3, 18), Vector3i(14, 42, 82), &"limestone")
	st.fill_masonry_box(Vector3i(60, 3, 18), Vector3i(64, 42, 82), &"limestone")
	# Cut open viewing window through right wall overlooking the Arctic White Bear's pool!
	for lz in range(44, 68):
		for ly in range(16, 32):
			for lx in range(60, 65):
				st.put_w(st.wp(lx, ly, lz), 0)
		if posmod(lz, 5) == 0:
			for ly in range(16, 32):
				st.put_g(62, ly, lz, &"iron", 0)
	# Front stone corner piers & timber gable lintel (leaving wide cutaway front z=82 open for full visibility!)
	st.fill_masonry_box(Vector3i(10, 3, 78), Vector3i(16, 42, 84), &"cream_ashlar")
	st.fill_masonry_box(Vector3i(58, 3, 78), Vector3i(64, 42, 84), &"cream_ashlar")
	st.fill_box_g(Vector3i(10, 39, 79), Vector3i(64, 42, 83), &"doak", 0)

	# Steep Pitched Slate-Shingle Medieval Gable Roof (y=42..68) + Stone Chimney!
	# Heavy timber wall-plate eave beams linking outer roof eaves solidly to walls (x=8..14 and x=60..66)
	st.fill_box_g(Vector3i(8, 41, 12), Vector3i(14, 42, 85), &"doak", 0)
	st.fill_box_g(Vector3i(60, 41, 12), Vector3i(66, 42, 85), &"doak", 0)
	for step in range(0, 26):
		var ry := 42 + step
		var x0 := 8 + step
		var x1 := 66 - step
		if x0 > x1:
			break
		for lz in range(12, 86):
			st.put_g(x0, ry, lz, &"slate", posmod(lz + step, 3))
			st.put_g(x0 + 1, ry, lz, &"slate", 1)
			st.put_g(x1, ry, lz, &"slate", posmod(lz + step, 3))
			st.put_g(x1 - 1, ry, lz, &"slate", 2)
		# Rear stone gable infill (z=14..17)
		if x0 + 2 <= x1 - 2:
			st.fill_box_g(Vector3i(x0 + 2, ry, 14), Vector3i(x1 - 2, ry, 17), &"limestone", 0)
	# Ridge beam & stone chimney stack
	st.fill_box_g(Vector3i(36, 67, 12), Vector3i(38, 69, 86), &"doak", 0)
	st.fill_masonry_box(Vector3i(12, 42, 24), Vector3i(21, 76, 33), &"limestone_dark")
	st.fill_box_g(Vector3i(11, 76, 23), Vector3i(22, 78, 34), &"cream_ashlar", 0)

	# 1) HANGING BUTCHER'S MEAT-HOOKS & CHOPPING BLOCK (left bay x=18..34, z=24..50)!
	# Heavy iron overhead meat-rail bolted into left & rear walls at y=34
	st.fill_box_g(Vector3i(14, 34, 28), Vector3i(36, 35, 30), &"iron", 0)
	st.fill_box_g(Vector3i(35, 34, 18), Vector3i(36, 35, 30), &"iron", 0)
	# 3 Hanging Marbled Venison/Beef Haunches suspended on forged iron S-hooks (strictly 6-connected!)
	for hx: int in [20, 26, 32]:
		st.fill_box_g(Vector3i(hx, 30, 29), Vector3i(hx, 33, 29), &"steel", 0)
		st.fill_box_g(Vector3i(hx - 1, 21, 28), Vector3i(hx + 1, 29, 30), &"meat_red", 0)
		st.put_g(hx, 25, 30, &"meat_fat", 0)
		st.put_g(hx + 1, 27, 29, &"meat_fat", 1)
		st.fill_box_g(Vector3i(hx, 19, 29), Vector3i(hx, 20, 29), &"ivory_claw", 0)
	# Heavy Oak Butcher's Chopping Block & Gleaming Steel Cleaver (x=20..32, z=40..50)
	st.fill_box_g(Vector3i(21, 3, 41), Vector3i(31, 12, 49), &"oak", 1)
	st.fill_box_g(Vector3i(21, 13, 41), Vector3i(31, 13, 49), &"plank", 3)
	st.fill_box_g(Vector3i(23, 14, 43), Vector3i(27, 15, 46), &"meat_red", 1)
	st.fill_box_g(Vector3i(28, 14, 44), Vector3i(30, 17, 45), &"steel", 0)
	st.fill_box_g(Vector3i(29, 17, 45), Vector3i(29, 19, 47), &"doak", 0)

	# 2) HERBAL VETERINARY & SEDATIVE-DART POULTICE BENCH (right bay x=38..58, z=22..44)!
	for bx: int in [39, 56]:
		st.fill_box_g(Vector3i(bx, 3, 23), Vector3i(bx + 1, 11, 35), &"doak", 0)
	st.fill_box_g(Vector3i(38, 12, 22), Vector3i(58, 13, 36), &"plank", 0)
	# Emerald & Violet Glass Herbal Sedative Vials (for live beast recapture!)
	st.fill_box_g(Vector3i(40, 14, 24), Vector3i(42, 18, 26), &"vial_emerald", 0)
	st.put_g(41, 19, 25, &"oak", 0)
	st.fill_box_g(Vector3i(44, 14, 24), Vector3i(46, 19, 26), &"vial_violet", 0)
	st.put_g(45, 20, 25, &"oak", 0)
	# Stone Veterinary Mortar & Pestle with Crushed Poultice Herbs
	st.fill_box_g(Vector3i(49, 14, 25), Vector3i(53, 16, 29), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(50, 16, 26), Vector3i(52, 17, 28), &"herb_leaf", 0)
	st.line6_g(Vector3i(51, 17, 27), Vector3i(53, 20, 28), &"cream_ashlar", 0)
	# Wooden Sedative Blowpipe & 3 Feathered Tranquilizer Darts laid cleanly on front of bench!
	st.fill_box_g(Vector3i(40, 14, 32), Vector3i(54, 14, 32), &"doak", 0)
	for dx_d: int in [42, 46, 50]:
		st.fill_box_g(Vector3i(dx_d, 14, 34), Vector3i(dx_d + 2, 14, 34), &"steel", 0)
		st.put_g(dx_d - 1, 14, 34, &"rose_bloom", 0)
	# Glowing Brass Veterinary Desk Lamp
	st.fill_box_g(Vector3i(55, 14, 24), Vector3i(57, 15, 26), &"brass", 0)
	st.put_g(56, 16, 25, &"lamp", 0)
	st.fill_box_g(Vector3i(55, 17, 24), Vector3i(57, 18, 26), &"brass", 1)
	st.add_light(Vector3(st.wp(56, 20, 25)), &"LAMP", 2.0, 16.0)

	# 3) FORGED IRON LOCK-KEYS RACK & CAPTURE-NET ROPE CRATE (left interior wall x=15..16, z=54..74)!
	st.fill_box_g(Vector3i(15, 24, 54), Vector3i(15, 28, 74), &"oak", 0)
	st.fill_box_g(Vector3i(16, 26, 55), Vector3i(16, 26, 73), &"iron", 0)
	for kz: int in [57, 62, 67, 72]:
		# Oversized hanging forged iron royal cage key!
		st.fill_box_g(Vector3i(16, 24, kz - 1), Vector3i(16, 25, kz + 1), &"brass", 0)
		st.fill_box_g(Vector3i(16, 19, kz), Vector3i(16, 23, kz), &"iron", 0)
		st.put_g(16, 20, kz + 1, &"iron", 1)
	# Oak supply crate with coiled hemp capture-net rope beneath rack
	st.fill_box_g(Vector3i(16, 3, 56), Vector3i(25, 11, 68), &"plank", 1)
	st.fill_box_g(Vector3i(17, 12, 58), Vector3i(24, 15, 66), &"rope", 0)

	# Live HeraldryGenerator Royal Menagerie Banner hung on rear wall above bench!
	_stamp_heraldic_wall_banner(st, 42, 37, 17, st.plan["arms"], 6, 18)

	# ==================== RIGHT HALF: COLD SPRING-WATER BATHING POOL & ARCTIC WHITE BEAR (x=68..122, z=18..96)
	# Natural Carved Alpine Granite Grotto Backdrop with Foaming Cold Spring-Water Cascade (z=18..34)
	for ly in range(0, 38):
		for lz in range(18, 34):
			for lx in range(74, 120):
				var nx := (float(lx) - 97.0) / 23.0
				var ny := float(ly) / 36.0
				var nz := (float(lz) - 22.0) / 12.0
				if nx * nx + ny * ny * 0.9 + nz * nz <= 1.05:
					var g: StringName = &"granite_wet" if ly < 24 else &"marble_white"
					st.put_g(lx, ly, lz, g, -1)
	# Carved Stone Spring-Spout & Foaming Icy Waterfall pouring cleanly into the bathing pool!
	st.fill_box_g(Vector3i(94, 20, 30), Vector3i(100, 24, 36), &"cream_ashlar", 0)
	for ly in range(4, 22):
		st.fill_box_g(Vector3i(95, ly, 35), Vector3i(99, ly, 37), &"spring_water" if posmod(ly, 3) != 0 else &"water_foam", 0)
	st.fill_box_g(Vector3i(93, 4, 34), Vector3i(101, 6, 40), &"water_foam", 0)

	# Sunken Carved Granite & Limestone Cold Spring-Water Bathing Pool (x=70..122, z=34..92, y=0..6)
	for lz in range(34, 93):
		for lx in range(70, 123):
			var nx := (float(lx) - 96.0) / 26.0
			var nz := (float(lz) - 63.0) / 29.0
			var d := nx * nx + nz * nz
			if d <= 1.0:
				if d >= 0.78:
					# Raised wet granite rock-pool coping rim
					var rh := 5 + (1 if posmod(lx * 3 + lz * 5, 5) == 0 else 0)
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, rh, lz), &"granite_wet", -1)
				else:
					# Deep shimmering icy-blue spring water!
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 3, lz), &"spring_water", 2)
					var surf_g: StringName = &"water_foam" if (d > 0.68 and posmod(lx + lz, 4) == 0) else &"spring_water"
					st.put_g(lx, 4, lz, surf_g, 0 if surf_g == &"water_foam" else 1)

	# Flat Wet Granite Basking Shelf Island inside the pool for the Arctic White Bear (x=78..108, z=48..76, y=0..7)!
	for lz in range(48, 76):
		for lx in range(78, 108):
			var nx := (float(lx) - 93.0) / 14.5
			var nz := (float(lz) - 62.0) / 13.0
			if nx * nx + nz * nz <= 1.0:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 7, lz), &"granite_wet" if nx * nx + nz * nz > 0.65 else &"marble_white", 1)

	# 4) HERO SCULPTED ARCTIC WHITE BEAR standing/lounging on the wet granite ledge beside its cold spring pool!
	_stamp_arctic_white_bear(st, 93, 8, 62)

	# Freshly caught silver trout resting on the wet granite ledge right beside the bear's paw!
	st.fill_box_g(Vector3i(82, 8, 67), Vector3i(87, 9, 69), &"trout_silver", 0)
	st.put_g(81, 9, 68, &"trout_silver", 1)

	# Hardy flowering shrubs flanking the entrance
	_stamp_flowering_shrub(st, 16, 0, 96, 4, &"herb_leaf", seed_v + 13)
	_stamp_flowering_shrub(st, 56, 0, 96, 4, &"lavender_bloom", seed_v + 19)

	st.door_world_pos = st.wp(37, 0, 86)
	st.walk_start_world = st.wp(37, 0, 104)
	st.walk_target_world = st.wp(37, 3, 62)
	st.anchors["meat_hooks"] = st.wp(26, 25, 29)
	st.anchors["veterinary_bench"] = st.wp(48, 14, 28)
	st.anchors["arctic_white_bear"] = st.wp(93, 18, 62)


static func _stamp_arctic_white_bear(st: _MenagerieBuildState, cx: int, fy: int, cz: int) -> void:
	# Massive snow-white Arctic White Bear (Polar Bear) standing regally on wet granite pool rock facing front-left!
	# 1) Four thick sturdy snow-furred ursine legs & broad padded paws (y = fy..fy+11)
	for leg: Array in [
		[cx - 10, cz + 3], [cx - 8, cz - 5],
		[cx + 6, cz + 3],  [cx + 8, cz - 5],
	]:
		var lx0: int = int(leg[0])
		var lz0: int = int(leg[1])
		st.fill_box_g(Vector3i(lx0 - 2, fy, lz0 - 2), Vector3i(lx0 + 2, fy + 10, lz0 + 2), &"bear_white", 0)
		st.fill_box_g(Vector3i(lx0 - 3, fy, lz0 - 2), Vector3i(lx0 + 2, fy + 2, lz0 + 3), &"bear_white", 1)
		st.put_g(lx0 - 3, fy, lz0, &"beast_nose", 0)
		st.put_g(lx0 - 3, fy, lz0 + 2, &"beast_nose", 0)

	# 2) Massive Rounded Polar-Bear Torso & High Shoulders (x = cx-12..cx+13, y = fy+8..fy+23, z = cz-7..cz+7)
	for ly in range(fy + 8, fy + 24):
		for lz in range(cz - 7, cz + 8):
			for lx in range(cx - 12, cx + 14):
				var nx := float(lx - (cx + 1)) / 13.0
				var ny := float(ly - (fy + 15.5)) / 7.8
				var nz := float(lz - cz) / 7.2
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var g: StringName = &"bear_white"
				var sh := 3 if ly >= fy + 20 else (0 if ly >= fy + 13 else 2)
				if ly <= fy + 10 and absf(nz) < 0.7:
					g = &"bear_shadow"
					sh = 0
				st.put_g(lx, ly, lz, g, sh)
	# Short snow-white bobtail at rear (+X)
	st.fill_box_g(Vector3i(cx + 13, fy + 14, cz - 1), Vector3i(cx + 15, fy + 16, cz + 1), &"bear_white", 1)

	# 3) Characteristic Long Tapered Polar-Bear Neck & Elongated Snout projecting forward-left (-X, +Z)!
	for step in range(0, 8):
		var nx_c := cx - 10 - step
		var ny_c := fy + 15 + (step / 3)
		var nz_c := cz + (step / 3)
		var r := 4 if step < 4 else 3
		for dz in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if dy * dy + dz * dz <= r * r + 1:
					st.put_g(nx_c, ny_c + dy, nz_c + dz, &"bear_white", 3 if dy > 1 else 0)
	# Elongated polar-bear skull, dark obsidian nose & small rounded ears!
	var hx := cx - 18
	var hy := fy + 15
	var hz := cz + 3
	st.fill_box_g(Vector3i(hx - 4, hy, hz - 2), Vector3i(hx + 2, hy + 4, hz + 2), &"bear_white", 0)
	st.fill_box_g(Vector3i(hx - 5, hy + 1, hz - 1), Vector3i(hx - 5, hy + 2, hz + 1), &"beast_nose", 0)
	# Keen dark eyes & small rounded ears
	st.put_g(hx - 1, hy + 3, hz + 2, &"beast_nose", 0)
	st.put_g(hx - 1, hy + 3, hz - 2, &"beast_nose", 0)
	for ez: int in [hz - 3, hz + 2]:
		st.fill_box_g(Vector3i(hx + 1, hy + 5, ez), Vector3i(hx + 2, hy + 7, ez + 1), &"bear_white", 1)


# ===================================================================== 4-Way Cardinal Rotation & Deterministic Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_src - s_origin, canon_lot, facing)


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
	var dsz := dst.get_size()
	var sdata := src.get_data()
	var ssx := ssz.x
	var sszz := ssz.z

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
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
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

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
		"diorama_id": String(res["diorama_id"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _MenagerieBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		plan = pl
		origin = o
		lot = ls
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x / 2, 0, ls.z / 2)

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
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"limestone") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"limestone") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_ashlar(x, y, z, group)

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

	func fill_ground_pad(surface_group := &"cobble", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"limestone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 2.0, rng := 14.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": MenagerieVoxelBuilder.audit_palette(pal),
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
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
			"lights": lights,
		}
		res["hash"] = MenagerieVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
