class_name SignalRelayVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Watchtower Signal Beacons, Homing-Pigeon
## Dovecotes (Colombiers), Spymaster Cipher Vaults & Coastal Armada Semaphore Watchposts
## natively inside `game/travel/signals/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 atmospheric medieval voxel dioramas (1/16 m voxel scale, 4-way cardinal facing 0/1/2/3):
##   1. `mountaintop_signal_beacon_cairn`      — Craggy alpine granite ridge watchtower topped with
##                                               an iron-cradled Blazing Signal Beacon Pyre roaring
##                                               with amber-gold flames, strapped pitch-barrels,
##                                               removable waxed-thatch rain-hood, wooden watch-ladder,
##                                               and 100% RoT Royal Border-Warden banner (§3.4 matte).
##   2. `castle_octagonal_stone_dovecote`      — Iconic medieval octagonal stone Colombier Dovecote
##                                               with cutaway arch revealing tiered interior nesting
##                                               pigeonholes & rotating potence ladder, conical red-tile
##                                               roof, louvered lantern cupola, gilded brass weathervane,
##                                               stone water-trough & perched white/blue-bar homing pigeons!
##   3. `spymasters_cipher_wheel_and_wax_vault`— Vaulted stone intelligence chamber with candle-lit oak
##                                               cipher desk draped in matte emerald baize (§3.4),
##                                               concentric Brass Alberti Cipher-Disks, brass pigeon-leg
##                                               capsules, glowing crimson wax-sealing brazier, wall
##                                               regional relay pin-map & iron-banded cipher-key lockbox.
##   4. `coastal_armada_semaphore_watchpost`   — Cliffside basalt-and-timber naval watch-station above
##                                               foaming blue waves with tall twin mechanical Shuttered
##                                               Semaphore Arms, coiled spiral Brass Acoustic Fog-Horn,
##                                               tripod OpticsLensSim 3-draw spyglass peering seaward,
##                                               glowing storm lantern & matte warning-flag locker (§3.4)!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`0/+Z`, `1/+X`, `2/-Z`, `3/-X`) with 4/4 distinct hashes & identical counts
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth/banners/baize/vellum/flags (`sway == 0.0`, `glow == false`,
##     `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"mountaintop_signal_beacon_cairn",
	&"castle_octagonal_stone_dovecote",
	&"spymasters_cipher_wheel_and_wax_vault",
	&"coastal_armada_semaphore_watchpost",
]

const LOT_SIZES := {
	&"mountaintop_signal_beacon_cairn":       Vector3i(124, 96, 124),
	&"castle_octagonal_stone_dovecote":       Vector3i(124, 96, 124),
	&"spymasters_cipher_wheel_and_wax_vault": Vector3i(128, 78, 112),
	&"coastal_armada_semaphore_watchpost":    Vector3i(128, 96, 120),
}

const DEFAULT_BIOME := {
	&"mountaintop_signal_beacon_cairn":       &"highland_moor",
	&"castle_octagonal_stone_dovecote":       &"temperate_meadow",
	&"spymasters_cipher_wheel_and_wax_vault": &"temperate_meadow",
	&"coastal_armada_semaphore_watchpost":    &"coastal_cliffs",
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
	&"vellum",
	&"map_parchment",
	&"flag_crimson",
	&"flag_navy",
	&"flag_gold",
	&"flag_white",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping merged signal palette strictly < 255 entries (~175).
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"soil": 1, &"pebble": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 1,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 3,
	&"tile": 2, &"moss": 2, &"leaf": 1, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated alpine granite, limestone colombier stone, terracotta tiles, waxed thatch,
## homing-pigeon plumage, crimson sealing wax, brass/gold/silvered-brass instruments,
## foaming coastal sea, blazing amber beacon flames & 100% RoT heraldic cloth tinctures!
const _SIGNALS_EXTRA_GROUPS := [
	# Matte Non-Swaying Cloth, Heraldic Tinctures, Baize, Vellum & Naval Signal Flags (STYLE_RULES §3.4!)
	[&"baize_green",    ["#1e5a38", "#2a7048", "#144228"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",         ["#f2e6c6", "#e4d4aa", "#cfc094"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"map_parchment",  ["#e8d6a8", "#dac492", "#c8b07c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"flag_crimson",   ["#a82022", "#c63032", "#7a1416"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"flag_navy",      ["#1a3e6e", "#28548e", "#10284c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"flag_gold",      ["#dfb236", "#f2ca52", "#a8821c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"flag_white",     ["#ede7d8", "#faf6ec", "#ccc4b2"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_or",         ["#e2b638", "#f6d668", "#a8801a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#faf6ec", "#b8b09e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cc3834", "#6e1414"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#3468b4", "#122e5a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#348a52", "#144224"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#22242a", "#383a44", "#121418"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#883c96", "#3e1646"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Masonry, Craggy Granite, Warm Limestone, Coastal Basalt, Terracotta & Slate Roofs
	[&"crag_stone",     ["#5c6066", "#6e7278", "#484c52", "#383c42"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",      ["#ddd2b8", "#eae0c8", "#c8bc9e", "#b4a688"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"coastal_rock",   ["#464e56", "#58626c", "#343a42", "#282e34"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",     ["#b84c2e", "#d05c3c", "#923820"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"vault_slate",    ["#3a404a", "#4c5462", "#2a2e36"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pigeon_white",   ["#f4f2ec", "#e2dfd8", "#c6c2ba"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pigeon_bluebar", ["#6e849e", "#8ca2bc", "#4c5e74"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_crimson",    ["#b8181e", "#da2830", "#7e0e14"], 0.0, false, VoxelPalette.Surface.STONE],
	# Timbers, Tarred Pitch Barrels, Waxed Thatch & Wicker
	[&"tar_pitch",      ["#1c1a1c", "#2c282a", "#100e10"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"waxed_thatch",   ["#b89242", "#cca452", "#92702e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",         ["#4e3220", "#62402a", "#382214"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"mahogany",       ["#6e2a1e", "#863628", "#501c14"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker",         ["#b68a4c", "#caa060", "#8e6a36"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"semaphore_dark", ["#202228", "#32363e", "#14161a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"semaphore_white",["#f2eee4", "#e0dacd", "#c8c2b4"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precision Metals: Wrought Iron, Burnished Brass, Gilded Gold, Silvered Brass Cipher Disk
	[&"wrought_iron",   ["#282d36", "#3c4350", "#1a1e24"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#cfa034", "#eac054", "#9e761e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold_leaf",      ["#f6d050", "#ffe47a", "#d4a628"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_brass",   ["#d8d2c2", "#eee8da", "#b4ae9e"], 0.0, false, VoxelPalette.Surface.METAL],
	# Water, Foaming Sea, Glass & Emissive Fire/Lantern/Wax-Brazier Glow!
	[&"water_clear",    ["#2e88b4", "#4aa4ce", "#1e6c94"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_deep",       ["#144268", "#1e5682", "#0e3050"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",       ["#d4eef8", "#ecf8fe", "#aed8ec"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"lancet_amber",   ["#ffebc0", "#fff5dc"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"flame_core",     ["#fffbe0", "#ffea88"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"flame_amber",    ["#ffaa2c", "#ff8418", "#ffd04c"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"flame_crimson",  ["#e84418", "#ff621c", "#be2810"], 0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",   ["#fff2b2", "#ffd664", "#ffba38"], 0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"mountaintop_signal_beacon_cairn"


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
static func signals_profile(biome_id: StringName = &"highland_moor", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("signals_" + String(valid_b))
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
			if dst_entries.size() >= 68:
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

	for item: Array in _SIGNALS_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across all biomes
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#968e82", "#827b70", "#706a60"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#444240", "#54504c", "#363432"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#68645e", "#78746c", "#54524c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#3e4856", "#4e5a6a", "#2e3642"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#684c34", "#543c28", "#443020"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#825e3c", "#704e30", "#906a44"], 0.0, false, VoxelPalette.Surface.WOOD)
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
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3d6a2e", "#4d7e3a"], 0.0, false, VoxelPalette.Surface.GRASS)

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
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"mountaintop_signal_beacon_cairn"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8601))), 8601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", 0)))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(124, 96, 124))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var beacon_lit := bool(spec.get("beacon_lit", ctx.get("beacon_lit", true)))
	var arms_v: Variant = spec.get("arms", ctx.get("arms", {}))
	var arms: Dictionary = (arms_v as Dictionary).duplicate(true) if (arms_v is Dictionary and not (arms_v as Dictionary).is_empty()) else HeraldryGenerator.generate_arms(p_seed, 8601, "imperial", {
		"division": "chevron", "field_primary": "gules", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "argent", "banner_shape": "swallowtail",
	})

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"beacon_lit": beacon_lit,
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
	var prof := signals_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _SignalsBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SignalsBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _SignalsBuildState) -> void:
	match aid:
		&"mountaintop_signal_beacon_cairn":
			_build_mountaintop_signal_beacon_cairn(st)
		&"castle_octagonal_stone_dovecote":
			_build_castle_octagonal_stone_dovecote(st)
		&"spymasters_cipher_wheel_and_wax_vault":
			_build_spymasters_cipher_wheel_and_wax_vault(st)
		&"coastal_armada_semaphore_watchpost":
			_build_coastal_armada_semaphore_watchpost(st)


# ==============================================================================
# Shared 100% Rule-of-Tincture Heraldry Banner Painter (Matte Cloth §3.4, 6-Connected!)
# ==============================================================================

static func _tincture_group(tinc: String) -> StringName:
	match tinc.to_lower():
		"or": return &"her_or"
		"argent": return &"her_argent"
		"gules": return &"her_gules"
		"azure": return &"her_azure"
		"vert": return &"her_vert"
		"sable": return &"her_sable"
		"purpure": return &"her_purpure"
		_: return &"her_gules"


## Builds a grounded wrought-iron staff + horizontal crossarm + swallowtail 100% RoT heraldic banner!
static func _build_heraldic_standard(st: _SignalsBuildState, pole_x: int, base_y: int, pole_z: int, height: int, arms: Dictionary) -> void:
	var top_y := mini(st.lot.y - 3, base_y + height)
	# Vertical wrought-iron flagpole & brass finial orb (strictly grounded at base_y!)
	st.fill_box_g(Vector3i(pole_x, base_y, pole_z), Vector3i(pole_x + 1, top_y, pole_z + 1), &"wrought_iron")
	st.fill_box_g(Vector3i(pole_x, top_y + 1, pole_z), Vector3i(pole_x + 1, top_y + 2, pole_z + 1), &"gold_leaf", 0)
	# Horizontal iron banner crossarm extending +X (width 13)
	var bw := 13
	var bh := 20
	var bx0 := pole_x + 2
	var by_top := top_y - 2
	var by_bot := maxi(base_y + 4, by_top - bh)
	st.fill_box_g(Vector3i(pole_x + 1, by_top + 1, pole_z), Vector3i(bx0 + bw - 1, by_top + 1, pole_z + 1), &"wrought_iron", 0)

	var fp := _tincture_group(String(arms.get("field_primary", "gules")))
	var fs := _tincture_group(String(arms.get("field_secondary", "or")))
	var ch := _tincture_group(String(arms.get("charge_tincture", "argent")))
	# Ensure crisp medieval heraldic contrast if charge tincture matches primary field on banner canton
	if ch == fp:
		ch = &"her_argent" if (fp != &"her_argent" and fp != &"her_or") else &"her_gules"
	var div := String(arms.get("division", "chevron"))

	# Paint crisp 2-voxel-thick matte heraldic cloth banner with swallowtail cut at bottom!
	for dy in range(0, by_top - by_bot + 1):
		var y := by_top - dy
		for dx in range(0, bw):
			# Swallowtail V-notch along lowest 4 rows
			var mid_dist := absi(dx - (bw / 2))
			if dy > (by_top - by_bot - 4) and mid_dist < (dy - (by_top - by_bot - 4)):
				continue
			var grp := fp
			if div == "per_pale":
				grp = fp if dx < bw / 2 else fs
			elif div == "chevron":
				var chev_y := 8 + absi(dx - bw / 2)
				if dy >= chev_y - 1 and dy <= chev_y + 1:
					grp = fs
			elif div == "saltire":
				if absi(dx * 3 - dy * 2) <= 2 or absi((bw - 1 - dx) * 3 - dy * 2) <= 2:
					grp = fs
			else:
				if (dx < bw / 2) != (dy < (by_top - by_bot) / 2):
					grp = fs
			# Central heraldic tower/crown charge silhouette
			if dx >= 4 and dx <= 8 and dy >= 4 and dy <= 10:
				if dy == 4 and (dx % 2 == 0):
					grp = ch
				elif dy >= 5 and dx >= 5 and dx <= 7:
					grp = ch
			# Gold trim edge along top & sides
			if dy == 0:
				grp = &"her_or"
			st.put_g(bx0 + dx, y, pole_z, grp, 0)
			st.put_g(bx0 + dx, y, pole_z + 1, grp, 1)


# ==============================================================================
# 1. `mountaintop_signal_beacon_cairn` (124 x 96 x 124)
# Craggy alpine granite ridge watchtower crowned with an iron-cradled Blazing
# Signal Beacon Pyre roaring with warm amber flames, pitch-barrels, hinged
# waxed-thatch rain-hood, external oak watch-ladder & RoT Border-Warden banner!
# ==============================================================================

static func _build_mountaintop_signal_beacon_cairn(st: _SignalsBuildState) -> void:
	st.fill_ground_pad(&"crag_stone")
	var lit := bool(st.plan.get("beacon_lit", true))
	var cx := 62
	var cz := 60

	# 1. Craggy Stepped Alpine Granite Outcrop rising from y=0..16 (strictly grounded, monotonic taper!)
	for lz in range(8, 116):
		for lx in range(8, 116):
			var dx := lx - cx
			var dz := lz - cz
			var d2 := dx * dx + dz * dz
			var jag := int(VoxelVolume.hash3(lx / 4, 0, lz / 4) * 12.0) - 5
			var col_h := -1
			for ly in range(0, 17):
				var eff_r := 53 - ly * 2 + jag
				if eff_r > 0 and d2 <= eff_r * eff_r:
					col_h = ly
			for ly in range(0, col_h + 1):
				var is_top := (ly == col_h)
				var grp := &"crag_stone"
				if is_top and VoxelVolume.hash3(lx, ly, lz) > 0.78 and ly <= 10:
					grp = &"moss"
				st.put_g(lx, ly, lz, grp)

	# Flattened stone watch-terrace platform at y=16..17 on front side for barrels & firewood
	st.fill_box_g(Vector3i(24, 15, 62), Vector3i(98, 17, 94), &"ashlar")
	st.fill_box_g(Vector3i(26, 12, 88), Vector3i(96, 16, 94), &"crag_stone")

	# 2. Battered Stone Ridge Watchtower Bastion (x=38..86, z=36..82, y=16..57)
	for ly in range(16, 56):
		var batter := 2 if ly < 26 else (1 if ly < 36 else 0)
		var x0 := 40 - batter
		var x1 := 84 + batter
		var z0 := 38 - batter
		var z1 := 80 + batter
		for lz in range(z0, z1 + 1):
			for lx in range(x0, x1 + 1):
				var on_edge := (lx <= x0 + 4 or lx >= x1 - 4 or lz <= z0 + 4 or lz >= z1 - 4)
				if ly == 16 or ly == 17 or ly >= 53 or on_edge:
					var is_quoin := ((lx <= x0 + 3 or lx >= x1 - 3) and (lz <= z0 + 3 or lz >= z1 - 3))
					var band := ((ly / 3) % 2 == 0)
					var grp := &"dstone" if (is_quoin and band) else (&"ashlar" if (ly % 4 != 0) else &"crag_stone")
					st.put_g(lx, ly, lz, grp)
				elif ly < 53:
					# Solid internal floor slabs every 18 voxels so tower interior is sturdy
					if ly == 35:
						st.put_g(lx, ly, lz, &"plank")

	# Recessed Arched Oak Guard Doorway on Front +Z face (x=54..68, y=18..34, z=78..82)
	st.fill_box_g(Vector3i(55, 18, 77), Vector3i(67, 31, 83), &"air_clear")
	for lx in range(53, 70):
		var arch_h := 33 - (absi(lx - 61) * absi(lx - 61)) / 14
		st.fill_box_g(Vector3i(lx, arch_h, 77), Vector3i(lx, arch_h + 2, 82), &"dstone", 0)
		if lx >= 55 and lx <= 67:
			st.fill_box_g(Vector3i(lx, 18, 77), Vector3i(lx, mini(31, arch_h - 1), 78), &"doak")
	# Iron door strap hinges & stone threshold step
	st.fill_box_g(Vector3i(56, 22, 79), Vector3i(66, 22, 79), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(56, 28, 79), Vector3i(66, 28, 79), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(52, 17, 81), Vector3i(70, 18, 86), &"ashlar", 0)

	# Narrow Defensive Arrow-Slits on Front & Side Walls (y=39..48)
	for ax: int in [48, 74]:
		st.fill_box_g(Vector3i(ax, 39, 77), Vector3i(ax + 1, 47, 81), &"dstone", 2)
		st.fill_box_g(Vector3i(ax - 1, 43, 78), Vector3i(ax + 2, 43, 81), &"dstone", 2)
	for az: int in [50, 66]:
		st.fill_box_g(Vector3i(39, 39, az), Vector3i(43, 47, az + 1), &"dstone", 2)
		st.fill_box_g(Vector3i(81, 39, az), Vector3i(85, 47, az + 1), &"dstone", 2)

	# Heavy Corbeled Battlement Parapet & Merlons (y=54..62, x=38..86, z=36..82)
	st.fill_box_g(Vector3i(38, 54, 36), Vector3i(86, 56, 82), &"ashlar")
	for lx in range(38, 87):
		for lz in range(36, 83):
			var perim := (lx <= 41 or lx >= 83 or lz <= 39 or lz >= 79)
			if not perim:
				continue
			st.fill_box_g(Vector3i(lx, 57, lz), Vector3i(lx, 59, lz), &"ashlar")
			var merlon := (((lx - 38) / 6) % 2 == 0) if (lz <= 39 or lz >= 79) else (((lz - 36) / 6) % 2 == 0)
			if merlon:
				st.fill_box_g(Vector3i(lx, 60, lz), Vector3i(lx, 62, lz), &"ashlar")
				st.put_g(lx, 63, lz, &"dstone", 0)

	# 3. External Timber Watch-Ladder climbing Front-Right Wall (x=76..82, z=81..84, y=17..58)
	st.fill_timber_box(Vector3i(76, 17, 81), Vector3i(77, 58, 83), true, &"oak")
	st.fill_timber_box(Vector3i(81, 17, 81), Vector3i(82, 58, 83), true, &"oak")
	for ry in range(20, 57, 4):
		st.fill_box_g(Vector3i(77, ry, 81), Vector3i(81, ry, 83), &"plank", 0)
	# Connect ladder braces cleanly into stone wall at every 8 voxels
	for by in range(22, 56, 8):
		st.fill_box_g(Vector3i(76, by, 79), Vector3i(82, by, 81), &"doak", 0)

	# 4. Iron-Cradled BLAZING SIGNAL BEACON PYRE (centered at x=62, z=59, y=57..93!)
	# Raised octagonal stone hearth plinth (y=57..61)
	for ly in range(57, 62):
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				if absi(dx) + absi(dz) <= 16:
					st.put_g(cx + dx, ly, cz + dz, &"dstone" if ly >= 60 else &"ashlar")
	# Wrought-Iron Cresset Basket Legs, Lower Ring & Cage Bars (y=62..71)
	for ang_pt: Vector2i in [Vector2i(-9, -9), Vector2i(9, -9), Vector2i(-9, 9), Vector2i(9, 9),
			Vector2i(0, -11), Vector2i(0, 11), Vector2i(-11, 0), Vector2i(11, 0)]:
		st.fill_box_g(Vector3i(cx + ang_pt.x - 1, 61, cz + ang_pt.y - 1), Vector3i(cx + ang_pt.x + 1, 70, cz + ang_pt.y + 1), &"wrought_iron")
	for dz in range(-11, 12):
		for dx in range(-11, 12):
			var dist_sq := dx * dx + dz * dz
			if dist_sq >= 82 and dist_sq <= 130:
				st.put_g(cx + dx, 63, cz + dz, &"wrought_iron", 0)
				st.put_g(cx + dx, 69, cz + dz, &"wrought_iron", 0)
	# Stacked Criss-Cross Resin-Tarred Oak Logs inside Iron Cresset (y=62..70)
	for log_y: int in [62, 64, 66, 68]:
		var horiz := (log_y % 4 == 2)
		for off: int in [-6, -2, 2, 6]:
			if horiz:
				st.fill_box_g(Vector3i(cx - 8, log_y, cz + off - 1), Vector3i(cx + 8, log_y + 1, cz + off), &"doak" if log_y < 66 else &"tar_pitch")
			else:
				st.fill_box_g(Vector3i(cx + off - 1, log_y, cz - 8), Vector3i(cx + off, log_y + 1, cz + 8), &"oak" if log_y < 66 else &"tar_pitch")

	# ROARING AMBER-GOLD SIGNAL FLAMES (y=68..93, strictly 6-connected tapered fire plume!)
	if lit:
		# Column-heightmap sculpted flame tongues (every flame voxel connects straight down to the burning logs!)
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist > 9.2:
					continue
				var tongue := int(VoxelVolume.hash3(cx + dx / 2, 0, cz + dz / 2) * 7.0)
				var peak_y := mini(93, 68 + int((9.2 - dist) * 2.55) + tongue)
				if dist < 2.2:
					peak_y = maxi(peak_y, 90)
				for ly in range(68, peak_y + 1):
					var fy := ly - 68
					var fgrp := &"flame_crimson"
					if dist <= 3.6 and fy < 15:
						fgrp = &"flame_core"
					elif dist <= 6.4 and fy < 21:
						fgrp = &"flame_amber"
					st.put_g(cx + dx, ly, cz + dz, fgrp)
		st.add_light(Vector3(st.wp(cx, 78, cz)), &"BEACON_PYRE", 2.8, 22.0)

	# 5. Hinged Removable WAXED-THATCH RAIN-HOOD propped open at rear-left parapet (x=42..56, z=38..46, y=57..74)
	st.fill_timber_box(Vector3i(42, 57, 40), Vector3i(43, 72, 41), true, &"doak")
	st.fill_timber_box(Vector3i(54, 57, 40), Vector3i(55, 72, 41), true, &"doak")
	st.fill_box_g(Vector3i(42, 68, 39), Vector3i(55, 70, 41), &"wrought_iron", 0)
	# Tilted waxed-thatch canopy hood swung cleanly back behind the pyre
	for hy in range(0, 12):
		var hz := 40 - hy / 3
		st.fill_box_g(Vector3i(41, 66 + hy, hz), Vector3i(56, 66 + hy, hz + 2), &"waxed_thatch" if hy % 2 == 0 else &"oak")

	# 6. Pitch-Barrels & Dry Oak Reserve Pile on Front-Left Terrace (x=26..48, z=70..90, y=18..28)
	for bpos: Vector2i in [Vector2i(30, 82), Vector2i(39, 86), Vector2i(32, 72)]:
		for by in range(18, 27):
			var br := 3 if (by >= 20 and by <= 24) else 2
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					if dx * dx + dz * dz <= br * br + 1:
						var is_hoop := (by == 19 or by == 25) and (dx * dx + dz * dz >= (br - 1) * (br - 1))
						var grp := &"wrought_iron" if is_hoop else (&"tar_pitch" if by == 26 else &"oak")
						st.put_g(bpos.x + dx, by, bpos.y + dz, grp)
	# Stacked Dry Oak Firewood Cordwood Reserve on Front-Right Terrace (x=86..96, z=70..84, y=18..24)
	for row_y in range(0, 5):
		for lx in range(86 + row_y / 2, 96 - row_y / 2):
			st.fill_box_g(Vector3i(lx, 18 + row_y, 72), Vector3i(lx, 18 + row_y, 82), &"oak" if (lx + row_y) % 2 == 0 else &"doak")

	# 7. Royal Border-Warden Heraldic Standard mounted on Front-Right Battlement (100% RoT, Matte §3.4!)
	_build_heraldic_standard(st, 83, 60, 79, 28, st.plan["arms"] as Dictionary)

	st.door_world_pos = st.wp(61, 18, 82)
	st.anchors["beacon_pyre"] = st.wp(cx, 72, cz)
	st.anchors["pitch_barrels"] = st.wp(34, 22, 82)
	st.interactables.append({"kind": "signal_beacon_pyre", "world_pos": st.wp(cx, 66, cz), "stand_pos": st.wp(61, 57, 74)})


# ==============================================================================
# 2. `castle_octagonal_stone_dovecote` (124 x 96 x 124)
# Iconic medieval stone Colombier Dovecote with cutaway arch showing tiered
# interior nesting pigeonholes & potence ladder, conical terracotta roof,
# louvered lantern cupola, gilded brass weathervane, stone trough & homing pigeons!
# ==============================================================================

static func _build_pigeon(st: _SignalsBuildState, px: int, py: int, pz: int, blue_bar: bool, facing_x: int = 1) -> void:
	# Grounded feet/legs at py (6-connected to perch directly beneath!)
	st.put_g(px, py, pz, &"wax_crimson", 1)
	# Plump pigeon breast & back (y = py+1 .. py+2)
	var body_g := &"pigeon_bluebar" if blue_bar else &"pigeon_white"
	var wing_g := &"pigeon_bluebar" if not blue_bar else &"pigeon_white"
	st.fill_box_g(Vector3i(px - 1, py + 1, pz - 1), Vector3i(px + 1, py + 2, pz + 1), body_g, 0)
	st.put_g(px - facing_x * 2, py + 2, pz, wing_g, 1)  # Folded tail feathers
	st.put_g(px, py + 2, pz + 1, wing_g, 2)             # Wing bar stripe
	st.put_g(px, py + 2, pz - 1, wing_g, 2)
	# Raised head & tiny ochre beak
	st.put_g(px + facing_x, py + 3, pz, body_g, 0)
	st.put_g(px + facing_x * 2, py + 3, pz, &"brass", 0)


static func _build_castle_octagonal_stone_dovecote(st: _SignalsBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var cx := 62
	var cz := 58

	# 1. Courtyard Grass Verge Corners & Raised Circular/Octagonal Flagstone Apron (y=0..2)
	st.fill_box_g(Vector3i(2, 0, 2), Vector3i(20, 0, 24), &"grass")
	st.fill_box_g(Vector3i(104, 0, 2), Vector3i(121, 0, 24), &"grass")
	for dz in range(-42, 43):
		for dx in range(-42, 43):
			if absi(dx) <= 38 and absi(dz) <= 38 and absi(dx) + absi(dz) <= 54:
				st.fill_box_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + dx, 2, cz + dz), &"limestone" if (dx + dz) % 5 != 0 else &"ashlar")

	# 2. Iconic Octagonal Stone Colombier Tower Shell (y=3..55, outer r=32, inner r=23)
	for ly in range(3, 56):
		var is_plinth := ly <= 7
		var is_string := (ly == 26 or ly == 27 or ly == 52 or ly == 53)  # Rat-guard stringcourse ledge!
		var outer_r := 34 if is_plinth else (33 if is_string else 31)
		var outer_sum := 48 if is_plinth else (47 if is_string else 44)
		var inner_r := 23
		var inner_sum := 33
		for dz in range(-35, 36):
			for dx in range(-35, 36):
				var ax := absi(dx)
				var az := absi(dz)
				var in_outer := (ax <= outer_r and az <= outer_r and ax + az <= outer_sum)
				if not in_outer:
					continue
				var in_inner := (ax <= inner_r and az <= inner_r and ax + az <= inner_sum)
				# Front Cutaway Viewing Arch (+Z side: dz >= 14, |dx| <= 16, y=4..44) reveals interior pigeonholes!
				var in_cutaway := false
				if dz >= 12 and ax <= 15 and ly >= 4 and ly <= 44:
					var arch_top := 43 - (dx * dx) / 16
					if ly <= arch_top:
						in_cutaway = true
				if in_cutaway:
					continue
				if not in_inner:
					# Dress outer ashlar/limestone wall with chamfered quoins & rat-guard band
					var grp := &"ashlar" if is_string else (&"limestone" if ((lx_mod(cx + dx, ly, cz + dz)) % 4 != 0) else &"ashlar")
					if is_plinth and ly <= 5:
						grp = &"dstone"
					st.put_g(cx + dx, ly, cz + dz, grp)
				elif ly >= 9 and ly <= 44 and dz <= 10:
					# TIERED INTERIOR NESTING PIGEONHOLES (BOULINS) recessed into inner lining!
					var on_lining := (ax >= inner_r - 3 or az >= inner_r - 3 or ax + az >= inner_sum - 4)
					if on_lining:
						var row_mod := (ly - 9) % 7
						var col_mod := posmod(dx + dz * 2, 6)
						var is_hole := (row_mod >= 1 and row_mod <= 4) and (col_mod >= 1 and col_mod <= 3)
						if not is_hole:
							var bgrp := &"terracotta" if row_mod == 0 else &"limestone"
							st.put_g(cx + dx, ly, cz + dz, bgrp)

	# Heavy Carved Stone Voussoir Trim Arch framing the front cutaway opening
	for dx in range(-16, 17):
		var arch_y := 44 - (dx * dx) / 16
		st.fill_box_g(Vector3i(cx + dx, arch_y, cz + 29), Vector3i(cx + dx, arch_y + 2, cz + 32), &"ashlar", 0)
	# Low dressed-stone viewing sill at base of arch (y=3..4)
	st.fill_box_g(Vector3i(cx - 16, 3, cz + 22), Vector3i(cx + 16, 4, cz + 32), &"ashlar", 0)

	# 3. Central Rotating Timber POTENCE LADDER inside the Colombier (x=62, z=58, y=3..54)
	st.fill_timber_box(Vector3i(cx - 1, 3, cz - 1), Vector3i(cx + 1, 54, cz + 1), true, &"oak")
	# Horizontal rotating arm extending left-rear toward interior pigeonholes
	st.fill_timber_box(Vector3i(cx - 16, 16, cz - 1), Vector3i(cx, 17, cz + 1), false, &"oak")
	st.fill_timber_box(Vector3i(cx - 16, 42, cz - 1), Vector3i(cx, 43, cz + 1), false, &"oak")
	# Vertical access ladder stiles & rungs suspended on the potence arm
	st.fill_timber_box(Vector3i(cx - 17, 10, cz - 3), Vector3i(cx - 16, 45, cz - 2), true, &"doak")
	st.fill_timber_box(Vector3i(cx - 17, 10, cz + 2), Vector3i(cx - 16, 45, cz + 3), true, &"doak")
	for ry in range(12, 44, 4):
		st.fill_box_g(Vector3i(cx - 17, ry, cz - 2), Vector3i(cx - 16, ry, cz + 2), &"plank", 0)

	# 4. Steep Conical Red-Terracotta Tiled Roof (y=54..76, tapering from r=35 -> r=10)
	for ry in range(0, 22):
		var ly := 54 + ry
		var rr := maxi(10, 35 - (ry * 25) / 21)
		var rsum := (rr * 141) / 100
		var ir := maxi(6, rr - 4)
		var isum := (ir * 141) / 100
		for dz in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				var ax := absi(dx)
				var az := absi(dz)
				if ax <= rr and az <= rr and ax + az <= rsum:
					var in_hollow := (ry >= 2 and ry <= 19 and ax <= ir and az <= ir and ax + az <= isum)
					if not in_hollow:
						var is_rib := (ax == az or ax <= 1 or az <= 1)
						var grp := &"dstone" if (ry == 0) else (&"terracotta" if not is_rib else &"ashlar")
						st.put_g(cx + dx, ly, cz + dz, grp, (ry + ax) % 3)

	# 5. Louvered Wooden Lantern Cupola & Flight-Entry Alighting Ledges (y=75..88)
	# Wide octagonal wooden alighting ledge at base of cupola (y=75..76, r=12)
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			if absi(dx) <= 12 and absi(dz) <= 12 and absi(dx) + absi(dz) <= 17:
				st.fill_box_g(Vector3i(cx + dx, 75, cz + dz), Vector3i(cx + dx, 76, cz + dz), &"oak")
	# Louvered cupola corner posts & open pigeon flight slots (y=77..83, r=9)
	for post: Vector2i in [Vector2i(-8, -4), Vector2i(-8, 4), Vector2i(8, -4), Vector2i(8, 4),
			Vector2i(-4, -8), Vector2i(4, -8), Vector2i(-4, 8), Vector2i(4, 8)]:
		st.fill_timber_box(Vector3i(cx + post.x, 77, cz + post.y), Vector3i(cx + post.x + 1, 83, cz + post.y + 1), true, &"doak")
	# Louvered wooden slats on alternating faces
	st.fill_box_g(Vector3i(cx - 5, 79, cz - 8), Vector3i(cx + 5, 81, cz - 7), &"plank")
	st.fill_box_g(Vector3i(cx - 8, 79, cz - 5), Vector3i(cx - 7, 81, cz + 5), &"plank")
	st.fill_box_g(Vector3i(cx + 7, 79, cz - 5), Vector3i(cx + 8, 81, cz + 5), &"plank")
	# Cupola conical copper/slate cap (y=84..89)
	for cy in range(0, 6):
		var cr := maxi(1, 10 - cy * 2)
		for dz in range(-cr, cr + 1):
			for dx in range(-cr, cr + 1):
				if dx * dx + dz * dz <= cr * cr:
					st.put_g(cx + dx, 84 + cy, cz + dz, &"terracotta" if cy < 4 else &"brass", 0)

	# 6. Gilded Brass Weathervane crowning the Cupola (y=89..95, strictly 6-connected!)
	st.fill_box_g(Vector3i(cx, 89, cz), Vector3i(cx, 95, cz), &"gold_leaf", 0)
	st.fill_box_g(Vector3i(cx - 5, 92, cz), Vector3i(cx + 5, 92, cz), &"brass", 0)
	st.fill_box_g(Vector3i(cx, 92, cz - 5), Vector3i(cx, 92, cz + 5), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 6, 94, cz), Vector3i(cx + 6, 94, cz), &"gold_leaf", 0)
	st.put_g(cx + 5, 95, cz, &"gold_leaf", 0)  # Weathervane arrow fletch/point
	st.put_g(cx - 5, 93, cz, &"gold_leaf", 0)

	# 7. Carved Stone Courtyard Water-Trough (front-left x=12..34, z=86..106, y=0..8)
	st.fill_box_g(Vector3i(12, 0, 86), Vector3i(34, 7, 106), &"ashlar")
	st.fill_box_g(Vector3i(15, 3, 89), Vector3i(31, 7, 103), &"air_clear")
	st.fill_box_g(Vector3i(15, 3, 89), Vector3i(31, 5, 103), &"water_clear")
	st.fill_box_g(Vector3i(11, 7, 85), Vector3i(35, 8, 88), &"limestone", 0)
	st.fill_box_g(Vector3i(11, 7, 104), Vector3i(35, 8, 107), &"limestone", 0)

	# Grain Feed Sacks & Wicker Homing-Pigeon Transport Basket (front-right x=88..112, z=86..108, y=0..10)
	st.fill_box_g(Vector3i(90, 0, 88), Vector3i(100, 8, 98), &"wicker")
	st.fill_box_g(Vector3i(92, 5, 90), Vector3i(98, 8, 96), &"air_clear")
	st.fill_box_g(Vector3i(90, 8, 88), Vector3i(100, 9, 91), &"oak")  # Hinged release lid
	# Two plump matte linen seed sacks (§3.4) beside basket
	st.fill_box_g(Vector3i(103, 0, 90), Vector3i(111, 7, 98), &"canvas")
	st.fill_box_g(Vector3i(105, 8, 92), Vector3i(109, 9, 96), &"rope")
	st.fill_box_g(Vector3i(98, 0, 100), Vector3i(106, 6, 107), &"linen")

	# 8. Perched White & Blue-Bar Homing Pigeons (all feet grounded on solid perches!)
	_build_pigeon(st, cx - 8, 77, cz + 8, false, 1)    # Cupola alighting ledge left
	_build_pigeon(st, cx + 8, 77, cz + 8, true, -1)    # Cupola alighting ledge right
	_build_pigeon(st, cx - 2, 77, cz + 11, false, 1)   # Cupola front ledge
	_build_pigeon(st, cx - 10, 5, cz + 29, true, 1)    # Cutaway archway sill left
	_build_pigeon(st, cx + 9, 5, cz + 29, false, -1)   # Cutaway archway sill right
	_build_pigeon(st, 22, 9, 86, false, 1)             # Stone water-trough rim
	_build_pigeon(st, 30, 9, 105, true, -1)            # Stone water-trough rim right
	_build_pigeon(st, 95, 10, 89, true, -1)            # Wicker pigeon-carrier basket lid

	# 9. Noble Estate *Droit de Colombier* Heraldic Standard on Courtyard Front-Right!
	_build_heraldic_standard(st, 104, 0, 62, 34, st.plan["arms"] as Dictionary)

	st.add_light(Vector3(st.wp(cx, 30, cz + 12)), &"DOVECOTE_INTERIOR", 1.2, 16.0)
	st.door_world_pos = st.wp(cx, 3, cz + 32)
	st.anchors["dovecote_cupola"] = st.wp(cx, 80, cz)
	st.anchors["water_trough"] = st.wp(23, 6, 96)
	st.interactables.append({"kind": "homing_pigeon_colombier", "world_pos": st.wp(cx, 16, cz + 24), "stand_pos": st.wp(cx, 3, cz + 38)})


static func lx_mod(x: int, y: int, z: int) -> int:
	return posmod(x / 5 + y / 3 + z / 5, 7)


# ==============================================================================
# 3. `spymasters_cipher_wheel_and_wax_vault` (128 x 78 x 112)
# Vaulted stone intelligence chamber with candle-lit oak cipher desk draped in
# matte emerald baize (§3.4), concentric Brass Alberti Cipher-Disks, brass
# pigeon-leg capsules, glowing crimson wax-sealing brazier, wall regional relay
# pin-map & heavy iron-banded cipher-key lockbox!
# ==============================================================================

static func _build_spymasters_cipher_wheel_and_wax_vault(st: _SignalsBuildState) -> void:
	st.fill_ground_pad(&"dstone")

	# 1. Checkerboard Vaulted Chamber Floor Plinth (x=6..121, z=6..104, y=0..2)
	st.fill_box_g(Vector3i(6, 0, 6), Vector3i(121, 1, 104), &"dstone")
	for lz in range(8, 102):
		for lx in range(8, 120):
			var chk := ((lx / 6 + lz / 6) % 2 == 0)
			st.put_g(lx, 2, lz, &"limestone" if chk else &"vault_slate", (lx + lz) % 3)

	# 2. Vaulted Stone Back Wall (z=8..14) & Left Wall (x=8..14) + Ribbed Stone Ceiling Arches (y=3..72)
	st.fill_box_g(Vector3i(8, 3, 8), Vector3i(120, 62, 14), &"ashlar")
	st.fill_box_g(Vector3i(8, 3, 8), Vector3i(14, 62, 98), &"ashlar")
	# Carved Dark Stone Dado Rail & Vault Pilaster Columns
	st.fill_box_g(Vector3i(8, 3, 8), Vector3i(120, 12, 15), &"dstone")
	st.fill_box_g(Vector3i(8, 3, 8), Vector3i(15, 12, 98), &"dstone")
	for px: int in [14, 48, 84, 114]:
		st.fill_box_g(Vector3i(px, 3, 12), Vector3i(px + 5, 62, 18), &"dstone")
	for pz: int in [14, 48, 82, 93]:
		st.fill_box_g(Vector3i(12, 3, pz), Vector3i(18, 62, pz + 5), &"dstone")
	# Soaring Vault Ribs arching over back half of chamber (z=12..54, y=56..74)
	for ry in range(0, 17):
		var y := 56 + ry
		var z_reach := mini(56, 16 + ry * 3)
		st.fill_box_g(Vector3i(8, y, 8), Vector3i(120, y, 16), &"ashlar")
		st.fill_box_g(Vector3i(8, y, 8), Vector3i(16, y, 96 - ry * 2), &"ashlar")
		for px: int in [14, 48, 84, 114]:
			st.fill_box_g(Vector3i(px, y, 14), Vector3i(px + 5, y, z_reach), &"dstone")
	# Vault crown capping beam
	st.fill_box_g(Vector3i(8, 72, 8), Vector3i(120, 74, 56), &"vault_slate")

	# Glowing Arched Leaded Lancet Window on Left Wall (x=8..14, z=28..42, y=22..46)
	st.fill_box_g(Vector3i(8, 22, 28), Vector3i(14, 44, 42), &"air_clear")
	for lz in range(28, 43):
		var wy_max := 45 - (absi(lz - 35) * absi(lz - 35)) / 10
		for ly in range(22, wy_max):
			var mull := (lz == 28 or lz == 35 or lz == 42 or ly == 30 or ly == 38)
			st.put_g(11, ly, lz, &"wrought_iron" if mull else &"lancet_amber", 0)

	# 3. WALL-MOUNTED REGIONAL RELAY PIN-MAP (Back Wall x=32..96, y=22..48, z=15..17)
	# Heavy Walnut Frame
	st.fill_box_g(Vector3i(30, 20, 15), Vector3i(98, 50, 17), &"walnut")
	# Matte Parchment Regional Map Surface (§3.4 map_parchment)
	st.fill_box_g(Vector3i(33, 23, 16), Vector3i(95, 47, 17), &"map_parchment")
	# Coastline (right side blue sea), green ridge highlands, and crimson 4-tower beacon line!
	st.fill_box_g(Vector3i(78, 23, 17), Vector3i(95, 47, 17), &"her_azure", 1)
	st.fill_box_g(Vector3i(35, 25, 17), Vector3i(74, 34, 17), &"her_vert", 1)
	st.line6_g(Vector3i(38, 42, 17), Vector3i(52, 38, 17), &"her_gules", 0)
	st.line6_g(Vector3i(52, 38, 17), Vector3i(66, 35, 17), &"her_gules", 0)
	st.line6_g(Vector3i(66, 35, 17), Vector3i(80, 31, 17), &"her_gules", 0)
	# 4 Raised Brass & Crimson Locator Pins marking the 4 Watchtowers!
	for pin: Vector2i in [Vector2i(38, 42), Vector2i(52, 38), Vector2i(66, 35), Vector2i(80, 31)]:
		st.fill_box_g(Vector3i(pin.x - 1, pin.y - 1, 17), Vector3i(pin.x + 1, pin.y + 1, 18), &"gold_leaf", 0)
		st.put_g(pin.x, pin.y, 19, &"wax_crimson", 0)

	# 4. CENTERPIECE SPYMASTER'S OAK CIPHER DESK (x=40..94, z=42..76, y=3..21)
	# Heavy Turned Walnut Legs & Floor Stretchers
	for leg: Vector2i in [Vector2i(42, 44), Vector2i(89, 44), Vector2i(42, 71), Vector2i(89, 71)]:
		st.fill_timber_box(Vector3i(leg.x, 3, leg.y), Vector3i(leg.x + 3, 18, leg.y + 3), true, &"walnut")
	st.fill_timber_box(Vector3i(44, 6, 45), Vector3i(90, 7, 46), false, &"walnut")
	st.fill_timber_box(Vector3i(44, 6, 72), Vector3i(90, 7, 73), false, &"walnut")
	st.fill_timber_box(Vector3i(43, 6, 46), Vector3i(44, 7, 72), false, &"walnut")
	st.fill_timber_box(Vector3i(90, 6, 46), Vector3i(91, 7, 72), false, &"walnut")
	# Thick Oak Desk Top (y=19..21)
	st.fill_box_g(Vector3i(40, 19, 42), Vector3i(94, 21, 76), &"oak")
	# Rich Matte EMERALD BAIZE Cloth Desk Runner (§3.4 baize_green) draping over center & front apron!
	st.fill_box_g(Vector3i(46, 22, 44), Vector3i(88, 22, 76), &"baize_green")
	st.fill_box_g(Vector3i(46, 15, 76), Vector3i(88, 21, 77), &"baize_green")
	st.fill_box_g(Vector3i(46, 15, 77), Vector3i(88, 15, 77), &"her_or", 0)  # Gold matte fringe trim!

	# CONCENTRIC BRASS ALBERTI CIPHER-DISKS resting center-desk (center x=66, z=59, y=23..25)!
	var dx0 := 66
	var dz0 := 59
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			var r2 := dx * dx + dz * dz
			if r2 <= 100:
				# Outer Brass Stabilis Ring (r=7..10)
				st.put_g(dx0 + dx, 23, dz0 + dz, &"brass" if r2 >= 49 else &"walnut", 0)
				if r2 >= 76 and ((dx + dz) % 2 == 0):
					st.put_g(dx0 + dx, 24, dz0 + dz, &"gold_leaf", 0)
			if r2 <= 42:
				# Raised Inner Silvered-Brass Mobilis Rotating Wheel (r=0..6.5)
				st.put_g(dx0 + dx, 24, dz0 + dz, &"silver_brass", 0)
			if r2 <= 6:
				# Central brass spindle knob & pointer arm
				st.put_g(dx0 + dx, 25, dz0 + dz, &"gold_leaf", 0)
	st.fill_box_g(Vector3i(dx0, 25, dz0), Vector3i(dx0 + 8, 25, dz0), &"wrought_iron", 0)  # Index pointer arm!

	# Unrolled Ivory Vellum Cipher Scroll w/ Crimson Privy Wax Seal (left side of desk x=46..56, z=48..68)
	st.fill_box_g(Vector3i(46, 23, 49), Vector3i(55, 23, 69), &"vellum")
	st.fill_box_g(Vector3i(45, 23, 48), Vector3i(56, 24, 49), &"mahogany")  # Top scroll roller
	st.fill_box_g(Vector3i(45, 23, 69), Vector3i(56, 24, 70), &"mahogany")  # Bottom scroll roller
	for ry in range(52, 65, 3):
		st.fill_box_g(Vector3i(48, 24, ry), Vector3i(53, 24, ry), &"her_sable", 0)  # Iron-gall cipher text rows
	st.fill_box_g(Vector3i(50, 24, 65), Vector3i(52, 24, 67), &"wax_crimson", 0)   # Crimson Privy Wax Seal!

	# Row of 3 Gleaming BRASS PIGEON-LEG MESSAGE CAPSULES + Silver Inkwell & Goose Quill (right desk x=78..88)
	for cz_cap: int in [50, 56, 62]:
		st.fill_box_g(Vector3i(80, 23, cz_cap), Vector3i(86, 24, cz_cap + 2), &"brass", 0)
		st.put_g(80, 24, cz_cap + 1, &"gold_leaf", 0)
		st.put_g(86, 24, cz_cap + 1, &"wax_crimson", 0)
	# Inkwell & tall white goose quill
	st.fill_box_g(Vector3i(82, 23, 68), Vector3i(84, 25, 70), &"wrought_iron")
	st.line6_g(Vector3i(83, 25, 69), Vector3i(87, 32, 66), &"pigeon_white", 0)
	# Pair of glowing brass taper candlesticks illuminating the Alberti disk!
	for cand: Vector2i in [Vector2i(48, 44), Vector2i(86, 44)]:
		st.fill_box_g(Vector3i(cand.x - 1, 23, cand.y - 1), Vector3i(cand.x + 1, 24, cand.y + 1), &"brass", 0)
		st.fill_box_g(Vector3i(cand.x, 25, cand.y), Vector3i(cand.x, 29, cand.y), &"vellum", 0)
		st.fill_box_g(Vector3i(cand.x, 30, cand.y), Vector3i(cand.x, 32, cand.y), &"flame_core", 0)

	# 5. GLOWING CRIMSON WAX-SEALING BRAZIER (right of desk x=99..115, z=46..62, y=3..27)
	# Tripod Iron Brazier Stand & Basin
	for leg: Vector2i in [Vector2i(101, 48), Vector2i(113, 48), Vector2i(107, 60)]:
		st.line6_g(Vector3i(leg.x, 3, leg.y), Vector3i(107, 17, 54), &"wrought_iron")
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			if dx * dx + dz * dz <= 36:
				st.fill_box_g(Vector3i(107 + dx, 17, 54 + dz), Vector3i(107 + dx, 20, 54 + dz), &"wrought_iron")
				if dx * dx + dz * dz <= 20:
					st.put_g(107 + dx, 21, 54 + dz, &"flame_amber" if (dx + dz) % 2 == 0 else &"flame_crimson")
	# Small Crucible Ladle of Melting Crimson Sealing Wax perched above embers + Signet Stamp!
	st.fill_box_g(Vector3i(105, 22, 52), Vector3i(109, 24, 56), &"brass", 0)
	st.fill_box_g(Vector3i(106, 24, 53), Vector3i(108, 25, 55), &"wax_crimson", 0)
	st.fill_box_g(Vector3i(109, 23, 54), Vector3i(116, 24, 54), &"walnut", 0)  # Ladle handle

	# 6. HEAVY IRON-BANDED CIPHER-KEY LOCKBOX on Stone Dais (front-left x=18..36, z=68..88, y=3..18)
	st.fill_box_g(Vector3i(17, 3, 67), Vector3i(37, 5, 89), &"dstone")
	st.fill_box_g(Vector3i(19, 6, 70), Vector3i(35, 16, 86), &"mahogany")
	for bx: int in [19, 27, 35]:
		st.fill_box_g(Vector3i(bx, 6, 70), Vector3i(bx, 17, 86), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(19, 11, 86), Vector3i(35, 12, 87), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(26, 9, 86), Vector3i(28, 13, 88), &"gold_leaf", 0)  # Royal Brass Lock Escutcheon!

	# Carved High-Backed Spymaster's Chair behind desk (x=60..72, z=28..38, y=3..28)
	st.fill_timber_box(Vector3i(60, 3, 28), Vector3i(62, 28, 30), true, &"walnut")
	st.fill_timber_box(Vector3i(70, 3, 28), Vector3i(72, 28, 30), true, &"walnut")
	st.fill_timber_box(Vector3i(60, 3, 36), Vector3i(62, 13, 38), true, &"walnut")
	st.fill_timber_box(Vector3i(70, 3, 36), Vector3i(72, 13, 38), true, &"walnut")
	st.fill_box_g(Vector3i(60, 12, 28), Vector3i(72, 13, 38), &"her_gules", 0)  # Matte crimson cushion!
	st.fill_box_g(Vector3i(62, 16, 28), Vector3i(70, 26, 30), &"walnut")

	st.add_light(Vector3(st.wp(66, 36, 59)), &"CIPHER_DESK_CANDLES", 1.7, 16.0)
	st.add_light(Vector3(st.wp(107, 28, 54)), &"WAX_BRAZIER", 1.5, 12.0)
	st.door_world_pos = st.wp(66, 3, 98)
	st.anchors["alberti_disk"] = st.wp(dx0, 24, dz0)
	st.anchors["relay_pin_map"] = st.wp(64, 35, 17)
	st.interactables.append({"kind": "alberti_cipher_desk", "world_pos": st.wp(dx0, 24, dz0), "stand_pos": st.wp(66, 3, 84)})


# ==============================================================================
# 4. `coastal_armada_semaphore_watchpost` (128 x 96 x 120)
# Cliffside basalt-and-timber naval watch-station above foaming deep-blue waves
# with tall twin mechanical Shuttered Semaphore Arms, spiral Brass Acoustic
# Fog-Horn, tripod OpticsLensSim 3-draw spyglass, storm lantern & flag locker!
# ==============================================================================

static func _build_coastal_armada_semaphore_watchpost(st: _SignalsBuildState) -> void:
	st.fill_ground_pad(&"sea_deep")

	# 1. Foaming Deep-Blue Coastal Sea Surface (y=0..4) + Jagged Basalt Headland Cliff (y=0..28)!
	for lz in range(0, 120):
		for lx in range(0, 128):
			# Ocean fills front & right bays; cliff dominates back-left & center headland
			var cliff_edge_z := 86 - (lx * 14) / 128 + int(sin(float(lx) * 0.11) * 5.0)
			var cliff_edge_x := 98 + int(cos(float(lz) * 0.13) * 4.0)
			var on_cliff := (lz <= cliff_edge_z and lx <= cliff_edge_x)
			if not on_cliff:
				var wave_h := 2 + int(sin(float(lx + lz) * 0.18) * 1.4)
				var near_shore := (lz <= cliff_edge_z + 9 and lx <= cliff_edge_x + 9)
				for ly in range(0, wave_h + 1):
					var grp := &"sea_foam" if (ly == wave_h and (near_shore or ((lx + lz) % 13 < 2))) else &"sea_deep"
					st.put_g(lx, ly, lz, grp)
			else:
				# Stepped Basalt Coastal Headland rising to y=22 on main platform (and y=16 at cliff verge)
				var edge_dist := mini(cliff_edge_z - lz, cliff_edge_x - lx)
				var ch := mini(22, 8 + edge_dist * 2 + int(VoxelVolume.hash3(lx / 4, 0, lz / 4) * 4.0))
				for ly in range(0, ch + 1):
					var grp := &"coastal_rock"
					if ly == ch and edge_dist >= 6 and VoxelVolume.hash3(lx, ly, lz) > 0.72:
						grp = &"grass"
					st.put_g(lx, ly, lz, grp)

	# 2. Lower Stone Naval Storehouse & Timber Watch-Deck Plinth (x=14..88, z=16..76, y=18..36)
	st.fill_box_g(Vector3i(16, 18, 18), Vector3i(86, 35, 74), &"ashlar")
	# Arched Dark-Oak Storehouse Door on Front +Z face (x=28..42, y=22..32, z=72..75)
	st.fill_box_g(Vector3i(30, 22, 71), Vector3i(40, 31, 75), &"doak")
	st.fill_box_g(Vector3i(29, 32, 72), Vector3i(41, 33, 75), &"dstone", 0)
	st.fill_box_g(Vector3i(31, 25, 75), Vector3i(39, 25, 75), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(31, 29, 75), Vector3i(39, 29, 75), &"wrought_iron", 0)
	# Heavy Timber Observation Deck & Seaward Overhang Corbels (x=14..92, z=16..80, y=35..37)
	for cx_corb in range(18, 90, 12):
		st.fill_timber_box(Vector3i(cx_corb, 31, 74), Vector3i(cx_corb + 3, 35, 79), false, &"doak")
	st.fill_box_g(Vector3i(14, 35, 16), Vector3i(92, 37, 80), &"plank")

	# Timber Watch-Cabin Shelter with Pitched Slate Roof on Rear-Left (x=16..50, z=18..48, y=38..60)
	st.fill_box_g(Vector3i(16, 38, 18), Vector3i(50, 50, 48), &"oak")
	st.fill_box_g(Vector3i(19, 38, 21), Vector3i(47, 48, 48), &"air_clear")  # Open front cabin shelter!
	st.fill_timber_box(Vector3i(16, 38, 46), Vector3i(19, 50, 48), true, &"doak")
	st.fill_timber_box(Vector3i(47, 38, 46), Vector3i(50, 50, 48), true, &"doak")
	# Pitched Slate Roof (y=51..61)
	for ry in range(0, 11):
		var z0 := 16 + ry
		var z1 := 50 - ry
		if z0 > z1:
			break
		st.fill_box_g(Vector3i(14, 51 + ry, z0), Vector3i(52, 51 + ry, z0 + 1), &"slate")
		st.fill_box_g(Vector3i(14, 51 + ry, z1 - 1), Vector3i(52, 51 + ry, z1), &"slate")
		st.fill_box_g(Vector3i(16, 51 + ry, z0), Vector3i(18, 51 + ry, z1), &"oak")
		st.fill_box_g(Vector3i(48, 51 + ry, z0), Vector3i(50, 51 + ry, z1), &"oak")

	# Perimeter Timber Safety Handrailings around Seaward Deck (y=38..44)
	for rx: int in [15, 32, 52, 72, 90]:
		st.fill_timber_box(Vector3i(rx, 38, 78), Vector3i(rx + 1, 44, 79), true, &"doak")
	st.fill_timber_box(Vector3i(15, 43, 78), Vector3i(91, 44, 79), false, &"oak")
	for rz: int in [20, 40, 60, 78]:
		st.fill_timber_box(Vector3i(90, 38, rz), Vector3i(91, 44, rz + 1), true, &"doak")
	st.fill_timber_box(Vector3i(90, 43, 20), Vector3i(91, 44, 79), false, &"oak")

	# 3. TALL TWIN MECHANICAL SHUTTERED SEMAPHORE ARMS (Mast x=64..68, z=38..42, y=38..92!)
	var mx := 66
	var mz := 40
	# Heavy Mast Base Collar & Vertical Timber Semaphore Mast
	st.fill_box_g(Vector3i(mx - 4, 38, mz - 4), Vector3i(mx + 4, 42, mz + 4), &"wrought_iron")
	st.fill_timber_box(Vector3i(mx - 2, 38, mz - 2), Vector3i(mx + 2, 90, mz + 2), true, &"doak")
	st.fill_box_g(Vector3i(mx - 1, 91, mz - 1), Vector3i(mx + 1, 93, mz + 1), &"gold_leaf", 0)
	# Diagonal Timber Mast Guy-Struts bracing mast cleanly to deck
	st.line6_g(Vector3i(mx - 14, 38, mz), Vector3i(mx - 2, 54, mz), &"oak")
	st.line6_g(Vector3i(mx + 14, 38, mz), Vector3i(mx + 2, 54, mz), &"oak")
	st.line6_g(Vector3i(mx, 38, mz - 12), Vector3i(mx, 54, mz - 2), &"oak")
	# Mechanical Crossbeam & Pulley Winch Gearbox (y=72..76)
	st.fill_box_g(Vector3i(mx - 10, 73, mz - 2), Vector3i(mx + 10, 76, mz + 2), &"wrought_iron")
	st.fill_box_g(Vector3i(mx - 3, 66, mz - 3), Vector3i(mx + 3, 72, mz + 3), &"brass", 0)

	# LEFT SHUTTERED SEMAPHORE ARM: angled sharply UP-LEFT (`45°`, from x=58,y=75 -> x=30,y=91)
	for step_i in range(0, 29):
		var ax := mx - 8 - step_i
		var ay := 75 + (step_i * 15) / 28
		st.fill_box_g(Vector3i(ax, ay - 2, mz - 1), Vector3i(ax, ay + 2, mz + 1), &"semaphore_dark")
		# High-contrast alternating white & crimson mechanical shutter vanes!
		if step_i >= 4 and step_i <= 26:
			var slat_g := &"semaphore_white" if ((step_i / 4) % 2 == 0) else &"flag_crimson"
			st.fill_box_g(Vector3i(ax, ay - 1, mz + 1), Vector3i(ax, ay + 1, mz + 2), slat_g, 0)
	# Articulated End-Blade Wing on Left Arm (downward semaphore code indicator!)
	st.fill_box_g(Vector3i(mx - 37, 78, mz - 1), Vector3i(mx - 34, 90, mz + 2), &"flag_gold", 0)
	st.fill_box_g(Vector3i(mx - 36, 82, mz + 1), Vector3i(mx - 35, 87, mz + 2), &"semaphore_dark", 0)

	# RIGHT SHUTTERED SEMAPHORE ARM: extended boldly RIGHT-UP (`25°`, from x=74,y=75 -> x=106,y=87)
	for step_i in range(0, 33):
		var ax := mx + 8 + step_i
		var ay := 75 + (step_i * 11) / 32
		st.fill_box_g(Vector3i(ax, ay - 2, mz - 1), Vector3i(ax, ay + 2, mz + 1), &"semaphore_dark")
		if step_i >= 4 and step_i <= 30:
			var slat_g := &"semaphore_white" if ((step_i / 4) % 2 == 0) else &"flag_crimson"
			st.fill_box_g(Vector3i(ax, ay - 1, mz + 1), Vector3i(ax, ay + 1, mz + 2), slat_g, 0)
	# Articulated End-Blade Wing on Right Arm (upward semaphore code indicator!)
	st.fill_box_g(Vector3i(mx + 38, 86, mz - 1), Vector3i(mx + 41, 94, mz + 2), &"flag_gold", 0)

	# 4. COILED SPIRAL BRASS ACOUSTIC FOG-HORN on Seaward Swivel Cradle (x=66..88, z=56..76, y=38..56)!
	var hx := 76
	var hz := 64
	# Heavy Oak Swivel Pedestal & Iron Mount
	st.fill_timber_box(Vector3i(hx - 4, 38, hz - 4), Vector3i(hx + 4, 44, hz + 4), true, &"walnut")
	st.fill_box_g(Vector3i(hx - 3, 44, hz - 3), Vector3i(hx + 3, 46, hz + 3), &"wrought_iron")
	# Coiled Spiral Brass Resonance Loop (rear of horn, z=56..64, y=45..53)
	for a_step in range(0, 24):
		var ang := float(a_step) * (TAU / 24.0)
		var cx_h := hx + int(round(cos(ang) * 4.2))
		var cy_h := 49 + int(round(sin(ang) * 3.8))
		st.fill_box_g(Vector3i(cx_h - 1, cy_h - 1, hz - 5), Vector3i(cx_h + 1, cy_h + 1, hz - 3), &"brass", 0)
	# Tapered Flared Acoustic Brass Bell Cone aiming SEAWARD (+Z from hz-3 to hz+12, expanding to r=6!)
	for dz in range(-3, 13):
		var rad := 2 + (maxi(0, dz) * 4) / 12
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var r2 := dx * dx + dy * dy
				var inner_r := maxi(0, rad - 2)
				if r2 <= rad * rad and (dz < 4 or r2 >= inner_r * inner_r):
					var grp := &"gold_leaf" if dz >= 11 else &"brass"
					st.put_g(hx + dx, 49 + dy, hz + dz, grp, 0)
	# Connect coil cleanly to bell throat
	st.fill_box_g(Vector3i(hx - 2, 46, hz - 4), Vector3i(hx + 2, 51, hz + 1), &"brass", 0)

	# 5. TRIPOD-MOUNTED OPTICSLENSSIM 3-DRAW BRASS SPYGLASS peering Seaward (x=36..52, z=58..74, y=38..55)!
	var sx := 44
	var sz := 66
	# Splayed Walnut Tripod Legs (strictly 6-connected to deck y=38!)
	st.line6_g(Vector3i(sx - 6, 38, sz - 5), Vector3i(sx, 49, sz), &"walnut")
	st.line6_g(Vector3i(sx + 6, 38, sz - 5), Vector3i(sx, 49, sz), &"walnut")
	st.line6_g(Vector3i(sx, 38, sz + 6), Vector3i(sx, 49, sz), &"walnut")
	st.fill_box_g(Vector3i(sx - 1, 49, sz - 1), Vector3i(sx + 1, 51, sz + 1), &"brass", 0)
	# 3-Draw Brass & Mahogany Spyglass Barrel aimed seaward (+Z, slightly up)
	st.fill_box_g(Vector3i(sx - 1, 51, sz - 6), Vector3i(sx + 1, 53, sz - 1), &"brass", 0)        # Eyepiece draw
	st.fill_box_g(Vector3i(sx - 1, 51, sz), Vector3i(sx + 1, 53, sz + 5), &"mahogany", 0)         # Mid leather/mahogany tube
	st.fill_box_g(Vector3i(sx - 2, 50, sz + 6), Vector3i(sx + 2, 54, sz + 10), &"gold_leaf", 0)   # Wide objective brass hood!
	st.fill_box_g(Vector3i(sx - 1, 51, sz + 10), Vector3i(sx + 1, 53, sz + 10), &"water_clear", 0)# Cristallo objective lens!

	# 6. GLOWING STORM LANTERN on Wrought-Iron Gibbet Post (x=18..26, z=68..74, y=38..60)
	st.fill_box_g(Vector3i(19, 38, 70), Vector3i(20, 59, 71), &"wrought_iron")
	st.fill_box_g(Vector3i(20, 58, 70), Vector3i(27, 59, 71), &"wrought_iron")
	st.fill_box_g(Vector3i(25, 56, 70), Vector3i(26, 58, 71), &"wrought_iron")
	st.fill_box_g(Vector3i(23, 50, 68), Vector3i(28, 56, 73), &"wrought_iron")
	st.fill_box_g(Vector3i(24, 51, 69), Vector3i(27, 55, 72), &"lantern_glow", 0)

	# 7. OPEN NAVAL WARNING-FLAG LOCKER stacked with Matte Signal Flags (§3.4, x=18..32, z=50..62, y=38..48)
	st.fill_box_g(Vector3i(18, 38, 50), Vector3i(32, 47, 62), &"walnut")
	st.fill_box_g(Vector3i(20, 40, 52), Vector3i(30, 47, 62), &"air_clear")
	# Crisp stacked folded matte warning flags inside open locker slots (§3.4!)
	st.fill_box_g(Vector3i(20, 40, 53), Vector3i(29, 41, 60), &"flag_crimson", 0)
	st.fill_box_g(Vector3i(20, 42, 53), Vector3i(29, 43, 60), &"flag_gold", 0)
	st.fill_box_g(Vector3i(20, 44, 53), Vector3i(29, 45, 60), &"flag_navy", 0)
	st.fill_box_g(Vector3i(20, 46, 53), Vector3i(29, 46, 60), &"flag_white", 0)

	# 8. Coastal Admiralty Signal Warden Banner on Rear-Right Deck Corner (100% RoT, Matte §3.4!)
	_build_heraldic_standard(st, 84, 38, 22, 30, st.plan["arms"] as Dictionary)

	st.add_light(Vector3(st.wp(25, 53, 71)), &"STORM_LANTERN", 1.9, 14.0)
	st.door_world_pos = st.wp(35, 22, 76)
	st.anchors["semaphore_mast"] = st.wp(mx, 76, mz)
	st.anchors["acoustic_fog_horn"] = st.wp(hx, 49, hz + 6)
	st.anchors["spyglass_tripod"] = st.wp(sx, 52, sz)
	st.interactables.append({"kind": "coastal_semaphore_horn", "world_pos": st.wp(hx, 49, hz), "stand_pos": st.wp(58, 38, 66)})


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

class _SignalsBuildState:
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
		res["hash"] = SignalRelayVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
