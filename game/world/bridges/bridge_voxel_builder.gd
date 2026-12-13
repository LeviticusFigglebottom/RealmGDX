class_name BridgeVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Master Bridge-Builders, Timber Cofferdams,
## Stone-Arch Centering, Iron-Shod Ice-Starling Cutwaters & Gothic Bridge-Chapel Tolls
## natively inside `game/world/bridges/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 monumental medieval civil-engineering voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `riverbed_cofferdam_and_pile_driver`     — Rushing blue river parted around a hexagonal double-wall
##                                                 Timber Cofferdam packed with ochre puddle-clay, tall oak
##                                                 drop-hammer Pile-Driver Rig with hanging iron ram, bucket
##                                                 dewatering wheel & fresh ashlar pier footings rising dry!
##   2. `timber_arch_centering_and_voussoirs`    — Grand cutaway of a half-completed limestone river arch
##                                                 resting on a fan-braced Timber Arch Centering Scaffold,
##                                                 dressed wedge-shaped limestone voussoirs climbing both
##                                                 haunches toward a hoisted Gilded Keystone on a derrick!
##   3. `fortified_stone_bridge_and_chapel`      — Completed multi-arch medieval stone bridge with sharp
##                                                 triangular Iron-Shod Starling Cutwaters splitting rapids,
##                                                 crowned at center-span by a stained-glass Gothic Bridge-
##                                                 Chapel, half-timbered merchant stalls & gate-tower!
##   4. `pontage_toll_gate_and_ice_breakwater`   — Snowy thaw-river approach with spiked timber Ice-Breaker
##                                                 Dolphins deflecting jagged blue-white ice floes upstream
##                                                 of masonry piers, arched stone Pontage Toll-House with
##                                                 barrier pole, coin-tally desk & glowing warden lantern!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Bridge-Warden banners
##   - 100% deterministic (ZERO raw RNG, ZERO player singletons, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_DIORAMAS: Array[StringName] = [
	&"riverbed_cofferdam_and_pile_driver",
	&"timber_arch_centering_and_voussoirs",
	&"fortified_stone_bridge_and_chapel",
	&"pontage_toll_gate_and_ice_breakwater",
]

const LOT_SIZES := {
	&"riverbed_cofferdam_and_pile_driver":   Vector3i(136, 96, 118),
	&"timber_arch_centering_and_voussoirs":  Vector3i(136, 96, 118),
	&"fortified_stone_bridge_and_chapel":    Vector3i(140, 102, 118),
	&"pontage_toll_gate_and_ice_breakwater": Vector3i(132, 92, 118),
}

const GROUND_PAD_DEPTH := 10
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, banner, awning, rope & parchment group strictly audited against STYLE_RULES §3.4!
const CLOTH_GROUPS: Array[StringName] = [
	&"canopy_crimson",
	&"canopy_cream",
	&"canopy_azure",
	&"hemp_rope",
	&"parchment_scroll",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated medieval civil-engineering, river hydrology, winter ice, Gothic stained-glass & masonry palette (< 255 entries).
const _BRIDGE_PALETTE_GROUPS := [
	# Riverbed, Turf, Puddle Clay, Snow, Dressed Limestone, Ashlar, Mortar, Slate & Terracotta Roofs (46)
	[&"drock",            ["#2b2d30", "#222428", "#36383c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"river_gravel",     ["#645e54", "#544f46", "#746d62", "#46423b"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"clay_puddle",      ["#8f5c30", "#7a4c24", "#a46d3e", "#683e1c"], 0.0, false, VoxelPalette.Surface.MUD],
	[&"meadow_grass",     ["#4a8034", "#3c6c28", "#5a9240"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"snow_white",       ["#eef4fa", "#dce8f4", "#f8fbff", "#c8d8e8"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"limestone",        ["#e4dac6", "#d2c7b0", "#bfb39b", "#f0e7d6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",           ["#b6aea0", "#a0988a", "#8a8376", "#c6beb0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",           ["#66625c", "#54504b", "#78736c", "#45423e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",           ["#827d74", "#6e6a62", "#948e84", "#5c5852"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",           ["#6a655e", "#58544e"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"hydraulic_lime",   ["#aeb8b2", "#9ba6a0", "#bec8c2"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster_cream",    ["#efe5cf", "#e0d4ba", "#f6efe0"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"roof_slate",       ["#3c4858", "#2f3946", "#4d5c70", "#252e38"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"roof_tile",        ["#b65436", "#9c442a", "#c86646", "#823620"], 0.0, false, VoxelPalette.Surface.STONE],

	# Bridge Timber: Wet Driven Oak Piles, Seasoned Centering Oak, Pine Planks & Barrier Paint (18)
	[&"wet_oak",          ["#4a321e", "#3a2616", "#5c3f26"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak",              ["#8a6036", "#744f2c", "#5e3e22", "#9e7042"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",             ["#48301c", "#362314", "#28190e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",            ["#ba8c56", "#a47846", "#8e6638", "#cca068"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"barrier_red",      ["#b62a24", "#98201c", "#cf3a32"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"barrier_cream",    ["#f2e8d4", "#dfd3bc"],                       0.0, false, VoxelPalette.Surface.WOOD],

	# River Hydrology, Whitewater Rapids & Winter Ice Floes (18)
	[&"water_deep",       ["#165686", "#1e689c", "#11456c", "#2678b2"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_mid",        ["#2882b8", "#3694cc", "#1f70a4", "#46a6dc"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_cold",       ["#1c4462", "#265476", "#15364e"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",       ["#e4f4fc", "#f6fbff", "#c4e4f6"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"ice_floe",         ["#b8e4f6", "#d8f2fc", "#92cde6", "#eef9ff"], 0.0, false, VoxelPalette.Surface.GLASS],

	# Forged Starling Iron, Steel Ice-Blades, Brass Winch Sheaves, Bronze Bells & Gilded Keystone (18)
	[&"iron",             ["#3c434e", "#2d333c", "#4e5664", "#22262e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",            ["#9eacb8", "#8492a0", "#bac6d2", "#6e7a86"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",            ["#e0b23e", "#c49428", "#9e741c", "#f4ca62"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",           ["#c66e3c", "#dc8450", "#a25428"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",             ["#ffe068", "#e8ba32", "#c09016", "#fff2a4"], 0.0, false, VoxelPalette.Surface.METAL],

	# Gothic Bridge-Chapel Glowing Stained-Glass Lancets & Warm Lanterns (12)
	[&"stained_ruby",     ["#c8182e", "#e42840"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_sapphire", ["#184ec8", "#2c6ef0"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_gold",     ["#e4a820", "#ffcc42"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_emerald",  ["#16924c", "#28b868"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",     ["#ffe284", "#f8c04a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"warm_window",      ["#f8c664", "#ea9e36"],                       0.0, true,  VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Shop Awnings, Hoist Rope, Pontage Parchment & Heraldry Trim (§3.4!) (15)
	[&"canopy_crimson",   ["#a82428", "#c2363c", "#82181c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_cream",     ["#f2ead4", "#e0d4ba", "#cbbda0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_azure",     ["#24508c", "#3466aa", "#183a68"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",        ["#be9f6c", "#9e8254"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment_scroll", ["#f4ebd4", "#e2d4b4"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",       ["#d8aa30", "#f0d46a", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"cofferdam", "pile_driver", "riverbed_cofferdam":
			return &"riverbed_cofferdam_and_pile_driver"
		"centering", "arch_centering", "voussoirs", "keystone":
			return &"timber_arch_centering_and_voussoirs"
		"stone_bridge", "bridge_chapel", "starling_bridge", "fortified_bridge":
			return &"fortified_stone_bridge_and_chapel"
		"toll_gate", "pontage_toll", "ice_breakwater", "dolphins":
			return &"pontage_toll_gate_and_ice_breakwater"
	return &"riverbed_cofferdam_and_pile_driver"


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
		return int(v)
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds compact deterministic 8-bit `VoxelPalette` strictly < 255 entries,
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_bridge_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"stone_bridges"
	for row: Array in _BRIDGE_PALETTE_GROUPS:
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


static func _resolve_bridge_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Bridge-Warden of Valenford", "culture": "imperial",   "division": "chevron",  "f1": "azure", "f2": "argent", "charge": "tower", "ct": "gules"},
		{"name": "Pontiff Brethren Guild",     "culture": "hearthfolk", "division": "per_fess", "f1": "gules", "f2": "or",     "charge": "wave",  "ct": "azure"},
		{"name": "Royal Pontage Crown Trust",  "culture": "imperial",   "division": "cross",    "f1": "azure", "f2": "or",     "charge": "crown", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("bridge_id", p_seed * 37 + 941 + fallback_idx * 53), p_seed * 37 + 941 + fallback_idx * 53)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "royal_bridge_warden",
		"entity_name": String(spec.get("bridge_name", df["name"])),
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
	return &"her_azure"


## Pure deterministic planner for all 4 medieval stone-bridge engineering dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"riverbed_cofferdam_and_pile_driver")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9401))), 9401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 96, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms_warden := _resolve_bridge_arms(spec, p_seed, "arms", 0)
	var arms_guild := _resolve_bridge_arms(spec, p_seed + 19, "arms_guild", 1)
	var arms_crown := _resolve_bridge_arms(spec, p_seed + 41, "arms_crown", 2)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms_warden,
		"arms_guild": arms_guild,
		"arms_crown": arms_crown,
	}


## Builds the planned bridge engineering diorama into `world` anchored at `origin` (`origin.y` = riverbed level).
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
	var pal := make_bridge_palette()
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
		var st := _BridgeBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BridgeBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _BridgeBuildState) -> void:
	match did:
		&"riverbed_cofferdam_and_pile_driver":
			_build_riverbed_cofferdam_and_pile_driver(st)
		&"timber_arch_centering_and_voussoirs":
			_build_timber_arch_centering_and_voussoirs(st)
		&"fortified_stone_bridge_and_chapel":
			_build_fortified_stone_bridge_and_chapel(st)
		&"pontage_toll_gate_and_ice_breakwater":
			_build_pontage_toll_gate_and_ice_breakwater(st)


# ==============================================================================
# Shared Heraldic & Medieval Bridge-Engineering Stamps (100% 6-Connected, 0 Floaters!)
# ==============================================================================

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


static func _stamp_wall_banner(
	st: _BridgeBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 6,
	cloth_h: int = 22
) -> void:
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y + 1, z_wall + 1), Vector3i(cx + half_w + 2, top_y + 2, z_wall + 2), &"iron", 0)
	for bx: int in [cx - half_w, cx, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y + 1, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 1)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	_fill_banner_cloth_z(st, cx, top_y, z_wall + 2, arms, half_w, cloth_h)


static func _stamp_freestanding_banner(
	st: _BridgeBuildState,
	cx: int,
	base_y: int,
	cz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 5,
	cloth_h: int = 20
) -> void:
	st.fill_box_g(Vector3i(cx - 2, base_y, cz - 2), Vector3i(cx + 2, base_y + 2, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx, base_y, cz), Vector3i(cx + 1, base_y + pole_h, cz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(cx, base_y + pole_h + 1, cz), Vector3i(cx + 1, base_y + pole_h + 3, cz + 1), &"gold", 0)
	var top_y := base_y + pole_h - 3
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y, cz + 1), Vector3i(cx + half_w + 2, top_y + 1, cz + 2), &"iron", 0)
	_fill_banner_cloth_z(st, cx, top_y - 1, cz + 2, arms, half_w, cloth_h)


static func _fill_banner_cloth_z(
	st: _BridgeBuildState,
	cx: int,
	top_cloth_y: int,
	z_cloth: int,
	arms: Dictionary,
	half_w: int,
	cloth_h: int
) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "tower")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 5
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := top_cloth_y - v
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
				@warning_ignore("integer_division")
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				@warning_ignore("integer_division")
				var ny := (clampi(v, 0, maxi(1, field_h)) * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					@warning_ignore("integer_division")
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					@warning_ignore("integer_division")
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
			st.put_g(lx, ly, z_cloth, grp, sh)
			if proud:
				st.put_g(lx, ly, z_cloth + 1, grp, sh)


static func _stamp_warden_lantern_post(st: _BridgeBuildState, cx: int, base_y: int, cz: int, h: int = 20, arm_dx: int = 5) -> void:
	st.fill_box_g(Vector3i(cx - 1, base_y, cz - 1), Vector3i(cx + 1, base_y + 2, cz + 1), &"dstone", 0)
	st.fill_box_g(Vector3i(cx, base_y + 2, cz), Vector3i(cx, base_y + h, cz), &"iron", 0)
	var x0 := mini(cx, cx + arm_dx)
	var x1 := maxi(cx, cx + arm_dx)
	st.fill_box_g(Vector3i(x0, base_y + h, cz), Vector3i(x1, base_y + h, cz), &"iron", 1)
	var lx := cx + arm_dx
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 1, cz - 1), Vector3i(lx + 1, base_y + h - 1, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 5, cz - 1), Vector3i(lx + 1, base_y + h - 2, cz + 1), &"lantern_glow", 0)
	for rx: int in [lx - 1, lx + 1]:
		for rz: int in [cz - 1, cz + 1]:
			st.fill_box_g(Vector3i(rx, base_y + h - 5, rz), Vector3i(rx, base_y + h - 2, rz), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 6, cz - 1), Vector3i(lx + 1, base_y + h - 6, cz + 1), &"iron", 0)


## Stamps a 2-voxel-thick 6-connected timber beam from `a` to `b` (never floating!).
static func _thick_beam(st: _BridgeBuildState, a: Vector3i, b: Vector3i, group: StringName, thick_z: int = 1, idx := -1) -> void:
	for dz in range(0, maxi(1, thick_z)):
		st.line6_g(a + Vector3i(0, 0, dz), b + Vector3i(0, 0, dz), group, idx)
		st.line6_g(a + Vector3i(1, 0, dz), b + Vector3i(1, 0, dz), group, idx)


## Stamps a grounded oak mortar barrel brimming with pale Hydraulic Pozzolana Lime Mortar!
static func _stamp_mortar_barrel(st: _BridgeBuildState, cx: int, base_y: int, cz: int) -> void:
	for dy in range(0, 10):
		var rad := 3 if (dy >= 2 and dy <= 7) else 2
		var is_hoop := (dy == 2 or dy == 7)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rad * rad + 1:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				if dy >= 8 and not edge:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"hydraulic_lime", (dx + dz) & 1)
				elif is_hoop and edge:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"iron", 0)
				else:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"oak", (dx + dy) & 3)


## Helper to paint textured flowing river water (`ly = 0..water_y`) with whitewater foam streaks!
static func _fill_river_bed_and_water(st: _BridgeBuildState, water_y: int, cold_winter: bool = false) -> void:
	var deep_g: StringName = &"water_cold" if cold_winter else &"water_deep"
	var mid_g: StringName = &"water_deep" if cold_winter else &"water_mid"
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			# Riverbed gravel (ly=0..2)
			for ly in range(0, 3):
				st.put_g(lx, ly, lz, &"river_gravel", (lx + ly + lz) & 3)
			# Flowing water column (ly=3..water_y)
			for ly in range(3, water_y + 1):
				var is_top := (ly == water_y)
				if is_top:
					var streak := ((lx * 3 + lz * 7 + (lx / 5) * 11) % 23)
					if not cold_winter and streak == 0:
						st.put_g(lx, ly, lz, &"water_foam", (lx + lz) & 1)
					elif (lx + lz * 2) % 5 < 2:
						st.put_g(lx, ly, lz, mid_g, (lx + lz) & 3)
					else:
						st.put_g(lx, ly, lz, deep_g, (lx + lz) & 3)
				else:
					st.put_g(lx, ly, lz, deep_g, (lx + ly + lz) & 3)


## Helper for hexagonal metric distance used by the hexagonal double-wall cofferdam!
static func _hex_dist(dx: int, dz: int) -> int:
	var ax := absi(dx)
	var az := absi(dz)
	@warning_ignore("integer_division")
	return maxi(ax, (ax + az * 2) / 2)


# ==============================================================================
# DIORAMA 1: `riverbed_cofferdam_and_pile_driver` (136 x 96 x 118)
# Rushing blue river parted around a hexagonal double-wall Timber Cofferdam packed
# with ochre puddle-clay, tall oak drop-hammer Pile-Driver Rig with hanging iron ram,
# bucket dewatering wheel & fresh ashlar pier footings rising dry inside the pit!
# ==============================================================================

static func _build_riverbed_cofferdam_and_pile_driver(st: _BridgeBuildState) -> void:
	st.fill_ground_pad(&"river_gravel", &"drock")
	var arms: Dictionary = st.plan["arms"]
	var water_y := 16

	# 1. Full Rushing River Basin with Dynamic Upstream/Downstream Rapids
	_fill_river_bed_and_water(st, water_y, false)

	# 2. Left Stone Riverbank Abutment & Timber Staging Quay (x = 0..26, z = 6..112)
	for lz in range(4, 114):
		var bank_x := 22 + int(sin(float(lz) * 0.08) * 3.0)
		for lx in range(0, bank_x + 1):
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 20, lz), &"dstone" if lx >= bank_x - 3 else &"river_gravel")
			if lx < bank_x - 3:
				st.put_g(lx, 21, lz, &"meadow_grass", (lx + lz) & 2)
			else:
				st.put_ashlar(lx, 21, lz, &"ashlar")
	# Timber Staging Wharf projecting toward the cofferdam (x = 18..38, ly = 21..22, z = 44..74)
	for px: int in [22, 30, 37]:
		for pz: int in [46, 59, 72]:
			st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 2, 21, pz + 2), &"wet_oak", 0)
	st.fill_box_g(Vector3i(18, 21, 44), Vector3i(39, 22, 74), &"plank")
	# Stacked dressed limestone ashlar blocks & Hydraulic Pozzolana Lime barrels on staging quay!
	st.fill_masonry_box(Vector3i(6, 22, 20), Vector3i(16, 30, 36), &"limestone")
	_stamp_mortar_barrel(st, 24, 23, 50)
	_stamp_mortar_barrel(st, 24, 23, 62)
	_stamp_mortar_barrel(st, 32, 23, 68)
	_stamp_freestanding_banner(st, 11, 22, 86, 30, arms, 5, 19)

	# 3. HEXAGONAL DOUBLE-WALL CLAY-PUDDLED OAK COFFERDAM (centered cx = 80, cz = 60)!
	#    Outer oak sheet-piles (r = 32..35), brown puddle-clay waterproof fill (r = 25..31),
	#    inner oak sheet-piles (r = 22..24), and DRY DEWATERED INTERIOR PIT (r <= 21)!
	var ccx := 80
	var ccz := 60
	for lz in range(ccz - 40, ccz + 41):
		for lx in range(ccx - 40, ccx + 41):
			var hd := _hex_dist(lx - ccx, lz - ccz)
			if hd <= 21:
				# Dewatered dry interior pit! Clear river water down to riverbed gravel (ly = 3..25)
				st.clear_box(Vector3i(lx, 3, lz), Vector3i(lx, 26, lz))
				st.put_g(lx, 2, lz, &"river_gravel", (lx + lz) & 3)
			elif hd <= 24:
				# Inner oak sheet-piling wall (stepped slightly lower on front face for clear interior sightline!)
				var wall_top := 21 if (lz > ccz + 18) else 25
				for ly in range(0, wall_top + 1):
					var g: StringName = &"wet_oak" if ly <= water_y else &"oak"
					st.put_g(lx, ly, lz, g, (lx + ly) & 2)
			elif hd <= 31:
				# Thick packed brown Puddle-Clay waterproof barrier between the double timber walls!
				var clay_top := 20 if (lz > ccz + 18) else 24
				for ly in range(0, clay_top + 1):
					st.put_g(lx, ly, lz, &"clay_puddle", (lx + ly + lz) & 3)
			elif hd <= 35:
				# Outer driven oak sheet-piling wall with wrought-iron waling straps at ly = 18 & 23!
				var wall_top := 21 if (lz > ccz + 18) else 26
				for ly in range(0, wall_top + 1):
					var is_band := (ly == 18 or ly == 22) and hd == 35
					var g: StringName = &"iron" if is_band else (&"wet_oak" if ly <= water_y else &"oak")
					st.put_g(lx, ly, lz, g, (lx + ly) & 2)
			elif hd <= 39:
				# Whitewater foam rapids breaking against the hexagonal cofferdam nose & flanks!
				if ((lx * 5 + lz * 3) % 3) != 0:
					st.put_g(lx, water_y, lz, &"water_foam", (lx + lz) & 2)
					if hd <= 37 and (lx + lz) % 2 == 0:
						st.put_g(lx, water_y + 1, lz, &"water_foam", 1)

	# Heavy horizontal oak waling beams & corner timber strut braces framing the dry interior pit
	st.fill_box_g(Vector3i(ccx - 21, 18, ccz - 18), Vector3i(ccx + 21, 19, ccz - 16), &"doak", 0)
	st.fill_box_g(Vector3i(ccx - 21, 18, ccz + 16), Vector3i(ccx + 21, 19, ccz + 18), &"doak", 0)

	# Timber Walkway Plank Gangway linking Left Staging Wharf (x=37) across river onto Cofferdam Wall (x=47)!
	st.fill_box_g(Vector3i(36, 22, 54), Vector3i(50, 23, 66), &"plank")
	for rx in range(37, 50, 4):
		st.fill_box_g(Vector3i(rx, 24, 54), Vector3i(rx, 28, 54), &"oak", 0)
		st.fill_box_g(Vector3i(rx, 24, 66), Vector3i(rx, 28, 66), &"oak", 0)
	st.fill_box_g(Vector3i(37, 28, 54), Vector3i(49, 28, 54), &"doak", 0)
	st.fill_box_g(Vector3i(37, 28, 66), Vector3i(49, 28, 66), &"doak", 0)

	# 4. DRY INTERIOR PIT: DRIVEN OAK FOUNDATION PILES, GRILLAGE & RISING ASHLAR PIER FOOTINGS!
	#    Grid of driven oak pile heads across dry pit floor (ly = 2..5)
	for px in range(ccx - 14, ccx + 15, 5):
		for pz in range(ccz - 12, ccz + 13, 5):
			st.fill_box_g(Vector3i(px, 2, pz), Vector3i(px + 2, 5, pz + 2), &"wet_oak", 0)
	#    Timber Grillage Sleepers resting on pile heads (ly = 5..6)
	for pz in range(ccz - 12, ccz + 13, 5):
		st.fill_box_g(Vector3i(ccx - 14, 5, pz), Vector3i(ccx + 15, 6, pz + 1), &"oak", 0)
	#    Fresh Dressed Limestone Ashlar Pier Footings with crisp pale Hydraulic Pozzolana Mortar cap!
	st.fill_masonry_box(Vector3i(ccx - 12, 7, ccz - 10), Vector3i(ccx + 12, 13, ccz + 10), &"limestone")
	st.fill_masonry_box(Vector3i(ccx - 9, 14, ccz - 7), Vector3i(ccx + 9, 17, ccz + 7), &"limestone")
	#    Fresh wet-troweled Hydraulic Pozzolana Lime Mortar bed with dressed limestone quoins across top course (ly = 18)
	st.fill_box_g(Vector3i(ccx - 8, 18, ccz - 6), Vector3i(ccx + 8, 18, ccz + 6), &"hydraulic_lime")
	st.fill_masonry_box(Vector3i(ccx - 6, 18, ccz - 4), Vector3i(ccx + 6, 20, ccz + 4), &"ashlar")
	st.fill_box_g(Vector3i(ccx - 4, 21, ccz - 2), Vector3i(ccx + 4, 21, ccz + 2), &"hydraulic_lime")
	#    Wooden Mason's Ladder descending from cofferdam rim down into the dry pit (x = ccx-18, z = ccz+6..16)
	st.line6_g(Vector3i(ccx - 18, 3, ccz + 8), Vector3i(ccx - 21, 22, ccz + 16), &"oak", 0)
	st.line6_g(Vector3i(ccx - 14, 3, ccz + 8), Vector3i(ccx - 17, 22, ccz + 16), &"oak", 0)
	for r_i in range(1, 7):
		var ry := 3 + r_i * 3
		var rz := ccz + 8 + (r_i * 8) / 7
		var rx := ccx - 18 - (r_i * 3) / 7
		st.fill_box_g(Vector3i(rx, ry, rz), Vector3i(rx + 4, ry, rz), &"plank", 0)

	# 5. TALL TIMBER DROP-HAMMER PILE-DRIVER RIG STRADDLING THE COFFERDAM! (cx = 72, cz = 36, height -> ly = 89!)
	var pd_x := 72
	var pd_z := 36
	#    Heavy timber platform spanning the back cofferdam wall (ly = 24..26)
	st.fill_box_g(Vector3i(pd_x - 14, 24, pd_z - 10), Vector3i(pd_x + 14, 26, pd_z + 10), &"doak")
	#    Two tall vertical oak guide-rails rising from platform (ly=26) to crown head-block (ly=85) + lower leader legs down into pit!
	st.fill_box_g(Vector3i(pd_x - 4, 3, pd_z + 5), Vector3i(pd_x - 3, 85, pd_z + 6), &"oak", 0)
	st.fill_box_g(Vector3i(pd_x + 3, 3, pd_z + 5), Vector3i(pd_x + 4, 85, pd_z + 6), &"oak", 0)
	#    Battered rear A-frame sheer-legs & diagonal side braces anchoring the towering rig solidly to the deck!
	_thick_beam(st, Vector3i(pd_x - 12, 26, pd_z - 8), Vector3i(pd_x - 3, 84, pd_z + 5), &"doak", 2)
	_thick_beam(st, Vector3i(pd_x + 12, 26, pd_z - 8), Vector3i(pd_x + 3, 84, pd_z + 5), &"doak", 2)
	_thick_beam(st, Vector3i(pd_x - 13, 26, pd_z + 6), Vector3i(pd_x - 3, 62, pd_z + 5), &"oak", 2)
	_thick_beam(st, Vector3i(pd_x + 13, 26, pd_z + 6), Vector3i(pd_x + 3, 62, pd_z + 5), &"oak", 2)
	#    Horizontal cross-girts tying the tower frame at ly = 44, 62, 78
	for gy: int in [44, 62, 78]:
		st.fill_box_g(Vector3i(pd_x - 8, gy, pd_z + 4), Vector3i(pd_x + 8, gy + 1, pd_z + 6), &"doak", 0)
	#    Top Head-Block & Brass Pulley Sheave Wheel (ly = 84..91)!
	st.fill_box_g(Vector3i(pd_x - 6, 84, pd_z + 3), Vector3i(pd_x + 6, 87, pd_z + 8), &"doak", 0)
	st.fill_box_g(Vector3i(pd_x - 2, 87, pd_z + 4), Vector3i(pd_x + 2, 91, pd_z + 7), &"brass", 0)
	#    Heavy Wrought-Iron Drop-Hammer Ram (ly = 56..68) gliding between the two oak guide rails (6-connected!)
	st.fill_box_g(Vector3i(pd_x - 3, 56, pd_z + 3), Vector3i(pd_x + 3, 68, pd_z + 8), &"iron")
	st.fill_box_g(Vector3i(pd_x - 2, 55, pd_z + 4), Vector3i(pd_x + 2, 55, pd_z + 7), &"steel", 0)  # Forged striking face
	st.fill_box_g(Vector3i(pd_x - 1, 69, pd_z + 5), Vector3i(pd_x + 1, 71, pd_z + 6), &"brass", 0)  # Lifting eye
	#    Taut Hemp Haul Rope running from ram eye up over brass sheave & down to oak crank windlass!
	st.fill_box_g(Vector3i(pd_x, 71, pd_z + 5), Vector3i(pd_x, 88, pd_z + 5), &"hemp_rope", 0)
	st.line6_g(Vector3i(pd_x, 88, pd_z + 4), Vector3i(pd_x, 31, pd_z - 6), &"hemp_rope", 0)
	#    Oak Windlass Drum & Iron Hand-Crank at base of rig (pd_z - 6)
	st.fill_box_g(Vector3i(pd_x - 6, 27, pd_z - 7), Vector3i(pd_x - 5, 33, pd_z - 5), &"doak", 0)
	st.fill_box_g(Vector3i(pd_x + 5, 27, pd_z - 7), Vector3i(pd_x + 6, 33, pd_z - 5), &"doak", 0)
	st.fill_box_g(Vector3i(pd_x - 5, 29, pd_z - 7), Vector3i(pd_x + 5, 32, pd_z - 5), &"plank", 0)
	#    New pointed oak pile standing directly underneath the raised drop-hammer!
	st.fill_box_g(Vector3i(pd_x - 1, 3, pd_z + 4), Vector3i(pd_x + 1, 30, pd_z + 7), &"oak", 0)
	st.fill_box_g(Vector3i(pd_x - 1, 29, pd_z + 4), Vector3i(pd_x + 1, 30, pd_z + 7), &"iron", 0)   # Iron hoop cap

	# 6. BUCKET DEWATERING WHEEL & STREAMING DISCHARGE SLUICE ON RIGHT WALL! (x = 98..126, z = 54..70)
	var wx := 105
	var wy := 24
	var wz := 62
	#    Trestle uprights grounded on cofferdam & riverbed
	st.fill_box_g(Vector3i(wx - 2, 0, wz - 6), Vector3i(wx + 1, wy + 4, wz - 4), &"doak", 0)
	st.fill_box_g(Vector3i(wx - 2, 0, wz + 4), Vector3i(wx + 1, wy + 4, wz + 6), &"doak", 0)
	st.fill_box_g(Vector3i(wx - 1, wy - 1, wz - 6), Vector3i(wx + 1, wy + 1, wz + 6), &"iron", 0)   # Axle
	#    Spoked Wooden Dewatering Wheel (radius 12) + Rim Buckets!
	for deg_i in range(0, 360, 6):
		var rad := deg_to_rad(float(deg_i))
		var rx := wx + int(round(cos(rad) * 12.0))
		var ry := wy + int(round(sin(rad) * 12.0))
		st.fill_box_g(Vector3i(rx, ry, wz - 3), Vector3i(rx + 1, ry + 1, wz + 3), &"oak", 0)
		if deg_i % 45 == 0:
			st.line6_g(Vector3i(wx, wy, wz), Vector3i(rx, ry, wz), &"doak", 0)
			st.fill_box_g(Vector3i(rx - 1, ry - 1, wz - 2), Vector3i(rx + 1, ry + 1, wz + 2), &"plank", 0)
	#    Timber Discharge Sluice Chute pouring bright whitewater out of the pit into the downstream river!
	st.fill_box_g(Vector3i(wx + 2, wy + 10, wz - 3), Vector3i(wx + 18, wy + 12, wz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(wx + 3, wy + 11, wz - 2), Vector3i(wx + 18, wy + 12, wz + 2), &"water_mid", 0)
	#    Water cascade column falling solidly into downstream river (6-connected from chute lip down to river!)
	st.fill_box_g(Vector3i(wx + 17, water_y, wz - 2), Vector3i(wx + 19, wy + 11, wz + 2), &"water_foam", 0)
	st.fill_box_g(Vector3i(wx + 15, water_y, wz - 4), Vector3i(wx + 21, water_y + 1, wz + 4), &"water_foam", 1)

	# Warm site lantern on staging quay + gentle sunlit river reflection light
	_stamp_warden_lantern_post(st, 34, 23, 46, 18, 4)
	st.add_light(Vector3(st.wp(80, 34, 68)), &"DAYLIGHT", 0.75, 22.0)
	st.add_light(Vector3(st.wp(38, 36, 46)), &"FIRE", 2.2, 16.0)

	st.anchors["cofferdam_pit"] = st.wp(ccx, 18, ccz)
	st.anchors["pile_driver"] = st.wp(pd_x, 56, pd_z + 5)
	st.anchors["dewatering_wheel"] = st.wp(wx, wy, wz)
	st.door_world_pos = st.wp(20, 22, 59)


# ==============================================================================
# DIORAMA 2: `timber_arch_centering_and_voussoirs` (136 x 96 x 118)
# Grand cutaway of a half-completed limestone river arch resting on a fan-braced
# Timber Arch Centering Scaffold, wedge-shaped dressed limestone voussoirs climbing
# both haunches toward a suspended Gilded Keystone hoisted by a timber derrick!
# ==============================================================================

static func _build_timber_arch_centering_and_voussoirs(st: _BridgeBuildState) -> void:
	st.fill_ground_pad(&"river_gravel", &"drock")
	var arms: Dictionary = st.plan["arms_guild"]
	var water_y := 13

	# 1. Rushing Turquoise River Rapids Below the Arch Span
	_fill_river_bed_and_water(st, water_y, false)

	# 2. Two Monumental Dressed-Ashlar River Bridge Piers (Left x=10..38, Right x=98..126, z=26..86)
	for pier_x0: int in [10, 98]:
		var pier_x1 := pier_x0 + 28
		# Broad riverbed foundation plinth (ly=0..16)
		st.fill_masonry_box(Vector3i(pier_x0 - 2, 0, 24), Vector3i(pier_x1 + 2, 16, 88), &"dstone")
		# Dressed ashlar pier shaft (ly=17..31)
		st.fill_masonry_box(Vector3i(pier_x0, 17, 26), Vector3i(pier_x1, 31, 86), &"ashlar")
		# Chamfered triangular upstream cutwater nose projecting toward +Z (z=87..96)
		for dz in range(1, 11):
			var half_w := maxi(2, 13 - dz)
			var mid_x := (pier_x0 + pier_x1) / 2
			st.fill_masonry_box(Vector3i(mid_x - half_w, 0, 86 + dz), Vector3i(mid_x + half_w, 28, 86 + dz), &"dstone")
			# Iron prow trim + whitewater bow-wave foam at waterline!
			st.fill_box_g(Vector3i(mid_x - 1, 2, 86 + dz), Vector3i(mid_x + 1, 24, 86 + dz), &"iron", 0)
			if dz >= 7:
				st.fill_box_g(Vector3i(mid_x - half_w - 2, water_y, 86 + dz), Vector3i(mid_x + half_w + 2, water_y + 1, 86 + dz), &"water_foam", 0)
		# Molded pale limestone springer impost cornice at ly=31..33
		st.fill_box_g(Vector3i(pier_x0 - 1, 31, 25), Vector3i(pier_x1 + 1, 33, 87), &"limestone")
		# Partial spandrel backing masonry behind the arch haunches (outer ends of piers, ly=34..54)
		if pier_x0 < 50:
			st.fill_masonry_box(Vector3i(pier_x0, 34, 34), Vector3i(pier_x0 + 22, 52, 78), &"ashlar")
		else:
			st.fill_masonry_box(Vector3i(pier_x0 + 6, 34, 34), Vector3i(pier_x1, 52, 78), &"ashlar")

	# 3. INTRICATE FAN-BRACED TIMBER ARCH CENTERING SCAFFOLD (spanning x=38..98, z=36..76)!
	var acx := 68
	var acy := 32
	var r_inner := 24
	var r_outer := 28
	var z_ribs: Array[int] = [38, 48, 58, 68, 75]

	# Stepped Oak Timber Corbels & Paired Folding Fox-Wedges anchored on pier imposts (ly = 24..33)
	st.fill_box_g(Vector3i(37, 25, 36), Vector3i(42, 32, 76), &"doak", 0)
	st.fill_box_g(Vector3i(94, 25, 36), Vector3i(99, 32, 76), &"doak", 0)
	# Paired Oak Decentering Fox-Wedges (bright plank contrast right under tie-beam ends!)
	st.fill_box_g(Vector3i(38, 32, 37), Vector3i(43, 33, 75), &"plank", 0)
	st.fill_box_g(Vector3i(93, 32, 37), Vector3i(98, 33, 75), &"plank", 0)

	for rz: int in z_ribs:
		# Main Horizontal Oak Tie-Beam spanning full river gap (x=38..98, ly=33..35)
		st.fill_box_g(Vector3i(38, 33, rz), Vector3i(98, 35, rz + 1), &"oak", 0)
		# Central Vertical Oak King-Post with iron stirrup collar (x=67..69, ly=35..59)
		st.fill_box_g(Vector3i(acx - 1, 35, rz), Vector3i(acx + 1, acy + r_outer - 1, rz + 1), &"doak", 0)
		st.fill_box_g(Vector3i(acx - 1, 35, rz), Vector3i(acx + 1, 37, rz + 1), &"iron", 0)
		# Semicircular Curved Laminated Oak Arch-Rib (r = 24..28, angle 0..180 deg)
		for deg_i in range(0, 181, 2):
			var rad := deg_to_rad(float(deg_i))
			for rr in range(r_inner, r_outer + 1):
				var lx := acx + int(round(cos(rad) * float(rr)))
				var ly := acy + int(round(sin(rad) * float(rr)))
				if ly >= 33:
					st.put_g(lx, ly, rz, &"oak" if rr < r_outer else &"doak", (lx + ly) & 2)
					st.put_g(lx, ly, rz + 1, &"oak" if rr < r_outer else &"doak", (lx + ly) & 2)
		# Radiating Fan-Braced Oak Struts fanning out from King-Post base & Pier Springers to the Curved Rib!
		for fan_deg: int in [30, 52, 72, 108, 128, 150]:
			var frad := deg_to_rad(float(fan_deg))
			var tx := acx + int(round(cos(frad) * float(r_inner + 1)))
			var ty := acy + int(round(sin(frad) * float(r_inner + 1)))
			var base_x := acx if (fan_deg >= 50 and fan_deg <= 130) else (44 if fan_deg > 130 else 92)
			_thick_beam(st, Vector3i(base_x, 35, rz), Vector3i(tx, ty, rz), &"oak", 2, 1)
		# Secondary Mid-Chord Collar Beam tying left & right fan struts at ly=46
		st.fill_box_g(Vector3i(acx - 18, 46, rz), Vector3i(acx + 18, 47, rz + 1), &"doak", 0)

	# Transverse Oak Lagging Battens spanning z = 37..76 atop the curved arch ribs!
	for deg_i in range(6, 175, 8):
		var rad := deg_to_rad(float(deg_i))
		var lx := acx + int(round(cos(rad) * float(r_outer)))
		var ly := acy + int(round(sin(rad) * float(r_outer)))
		st.fill_box_g(Vector3i(lx - 1, ly, 37), Vector3i(lx + 1, ly + 1, 76), &"plank", 0)

	# 4. WEDGE-SHAPED DRESSED LIMESTONE VOUSSOIRS CLIMBING BOTH HAUNCHES (Dramatic Crown Gap at 76°..104°!)
	var v_r0 := 29
	var v_r1 := 37
	for lx in range(acx - v_r1 - 1, acx + v_r1 + 2):
		for ly in range(acy + 1, acy + v_r1 + 2):
			var dx := float(lx - acx)
			var dy := float(ly - acy)
			var dist := sqrt(dx * dx + dy * dy)
			if dist < float(v_r0) or dist > float(v_r1):
				continue
			var ang_deg := rad_to_deg(atan2(dy, dx))
			# Leave clean dramatic V-shaped keystone gap right at the arch crown (76°..104°)!
			if ang_deg > 76.0 and ang_deg < 104.0:
				continue
			var ang_rad := atan2(dy, dx)
			var wedge_idx := int(floor(ang_deg / 11.0))
			var is_joint := fmod(ang_deg, 11.0) < 1.15
			for lz in range(39, 75):
				if is_joint:
					st.put_g(lx, ly, lz, &"mortar", 0)
				else:
					# Alternate dressed limestone & ashlar tones cleanly along radial voussoir joints!
					var vg: StringName = &"limestone" if (wedge_idx % 2 == 0) else &"ashlar"
					st.put_g(lx, ly, lz, vg, (wedge_idx + (lz / 6)) & 3)
					if lz == 39 or lz == 74:
						var vid := Masonry.voussoir(st.pal, ang_rad, dist - float(v_r0))
						st.put_w(st.wp(lx, ly, lz), vid)

	# 5. TIMBER DERRICK WINCH CRANE ON LEFT PIER HOISTING THE GILDED KEYSTONE OVER THE CROWN GAP!
	var cr_x := 26
	var cr_z := 56
	#    Grounded vertical crane mast rising solidly from Left Pier spandrel (ly = 50..88)
	st.fill_box_g(Vector3i(cr_x - 3, 50, cr_z - 3), Vector3i(cr_x + 3, 55, cr_z + 3), &"doak", 0)
	st.fill_box_g(Vector3i(cr_x - 1, 50, cr_z - 1), Vector3i(cr_x + 1, 86, cr_z + 1), &"doak", 0)
	#    Raked back-stay timber strut anchored down to pier rear & side stays
	_thick_beam(st, Vector3i(13, 52, cr_z), Vector3i(cr_x, 82, cr_z), &"oak", 2)
	_thick_beam(st, Vector3i(cr_x, 52, 38), Vector3i(cr_x, 76, cr_z), &"oak", 2)
	_thick_beam(st, Vector3i(cr_x, 52, 74), Vector3i(cr_x, 76, cr_z), &"oak", 2)
	#    Projecting Diagonal Oak Jib Boom + Top Tie-Beam reaching directly over Arch Crown (x=68, ly=89, z=56)!
	_thick_beam(st, Vector3i(cr_x + 1, 60, cr_z - 1), Vector3i(acx + 2, 89, cr_z - 1), &"oak", 3)
	_thick_beam(st, Vector3i(cr_x, 84, cr_z - 1), Vector3i(acx + 1, 89, cr_z - 1), &"doak", 3)
	#    Brass Boom-Tip Pulley Sheave + Taut Vertical Hemp Hoist Cable descending into Iron Lewis Tongs!
	st.fill_box_g(Vector3i(acx - 1, 87, cr_z - 1), Vector3i(acx + 1, 91, cr_z + 1), &"brass", 0)
	st.fill_box_g(Vector3i(acx, 75, cr_z), Vector3i(acx, 88, cr_z), &"hemp_rope", 0)
	#    Taut Hoist Rope back along jib boom to windlass drum on crane mast
	st.line6_g(Vector3i(acx, 88, cr_z), Vector3i(cr_x + 2, 62, cr_z), &"hemp_rope", 0)
	st.fill_box_g(Vector3i(cr_x + 2, 56, cr_z - 4), Vector3i(cr_x + 5, 62, cr_z + 4), &"plank", 0)
	st.fill_box_g(Vector3i(cr_x + 3, 58, cr_z - 5), Vector3i(cr_x + 4, 60, cr_z + 5), &"iron", 0)
	#    Forged Iron Lewis Lifting Tongs & Suspension Collar clasping the Hoisted Gilded Keystone! (100% 6-connected!)
	st.fill_box_g(Vector3i(acx - 2, 74, cr_z - 1), Vector3i(acx + 2, 76, cr_z + 1), &"iron", 0)
	#    Gleaming Wedge-Shaped GILDED LIMESTONE KEYSTONE hovering 6 voxels right above the crown V-gap! (ly = 65..74)
	for dy in range(0, 10):
		@warning_ignore("integer_division")
		var hw := 3 + (dy * 3) / 9   # Wider at top, tapering down into wedge keystone profile!
		var is_gold_band := (dy == 0 or dy == 9 or dy == 5)
		for dx in range(-hw, hw + 1):
			for dz in range(-6, 7):
				var is_face := (absi(dz) == 6 or absi(dx) == hw)
				var g: StringName = &"gold" if (is_gold_band and is_face) else (&"limestone" if not (absi(dx) <= 1 and dy >= 3 and dy <= 7 and absi(dz) == 6) else &"gold")
				st.put_g(acx + dx, 65 + dy, cr_z + dz, g, (dx + dy) & 1)

	# 6. RIGHT PIER MASON'S PLATFORM: MORTAR BARREL, VOUSSOIR BLOCKS, LANTERN & HERALDIC BANNER!
	st.fill_masonry_box(Vector3i(108, 53, 40), Vector3i(120, 61, 52), &"limestone")
	_stamp_mortar_barrel(st, 114, 53, 66)
	_stamp_warden_lantern_post(st, 106, 53, 72, 18, -4)
	_stamp_wall_banner(st, 112, 49, 78, arms, 6, 18)

	st.add_light(Vector3(st.wp(acx, 60, 96)), &"DAYLIGHT", 0.65, 26.0)
	st.add_light(Vector3(st.wp(102, 68, 72)), &"FIRE", 2.2, 16.0)

	st.anchors["arch_crown"] = st.wp(acx, 68, cr_z)
	st.anchors["centering_kingpost"] = st.wp(acx, 44, cr_z)
	st.anchors["derrick_winch"] = st.wp(cr_x, 58, cr_z)
	st.door_world_pos = st.wp(114, 53, 78)


# ==============================================================================
# DIORAMA 3: `fortified_stone_bridge_and_chapel` (140 x 102 x 118)
# Completed multi-arch medieval stone bridge with sharp triangular Iron-Shod
# Starling Cutwaters splitting whitewater rapids below, crowned at center-span
# by a stained-glass Gothic Bridge-Chapel, timber-framed bridge merchant stalls
# & crenellated defensive gate-tower flying 100% RoT Bridge-Warden heraldry!
# ==============================================================================

static func _build_fortified_stone_bridge_and_chapel(st: _BridgeBuildState) -> void:
	st.fill_ground_pad(&"river_gravel", &"drock")
	var arms_warden: Dictionary = st.plan["arms"]
	var arms_crown: Dictionary = st.plan["arms_crown"]
	var water_y := 13

	# 1. Rushing Blue River & Whitewater Rapids Below the Three-Arch Bridge
	_fill_river_bed_and_water(st, water_y, false)

	# 2. THREE-ARCH DRESSED-ASHLAR MEDIEVAL STONE BRIDGE (x = 2..137, z = 36..82, deck at ly = 35)!
	var arch_centers: Array[int] = [26, 70, 114]
	var arch_r := 15
	var spring_y := 17
	var deck_y := 35

	for lx in range(2, 138):
		for ly in range(0, deck_y + 1):
			# Carve the 3 graceful semicircular river arches cleanly!
			var in_arch_void := false
			var on_voussoir_ring := false
			var is_keystone := false
			for acx: int in arch_centers:
				var dx := lx - acx
				var dy := ly - spring_y
				if dy >= 0:
					var d2 := dx * dx + dy * dy
					if d2 < arch_r * arch_r:
						in_arch_void = true
						break
					elif d2 <= (arch_r + 3) * (arch_r + 3):
						on_voussoir_ring = true
						if absi(dx) <= 2 and dy >= arch_r - 1:
							is_keystone = true
				elif absi(dx) < arch_r and ly > water_y:
					in_arch_void = true
					break
				elif absi(dx) < arch_r and ly >= 3 and ly <= water_y:
					in_arch_void = true
					break
			if in_arch_void:
				continue
			for lz in range(36, 83):
				if ly == deck_y:
					st.put_g(lx, ly, lz, &"cobble", (lx + lz) & 3)
				elif is_keystone and (lz == 36 or lz == 82):
					st.put_g(lx, ly, lz, &"gold", (lx + ly) & 1)
				elif on_voussoir_ring and (lz <= 37 or lz >= 81):
					st.put_g(lx, ly, lz, &"limestone", (lx + ly) & 3)
				elif ly <= water_y + 2:
					st.put_ashlar(lx, ly, lz, &"dstone")
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")

	# Molded Stringcourse Cornice & Low Stone Bridge Parapets (ly = 36..41 along z=36..38 & z=80..82)
	st.fill_box_g(Vector3i(2, 35, 35), Vector3i(137, 36, 36), &"limestone")
	st.fill_box_g(Vector3i(2, 35, 82), Vector3i(137, 36, 83), &"limestone")
	st.fill_masonry_box(Vector3i(2, 36, 36), Vector3i(137, 41, 38), &"ashlar")
	st.fill_masonry_box(Vector3i(2, 36, 80), Vector3i(137, 41, 82), &"ashlar")
	st.fill_box_g(Vector3i(2, 42, 36), Vector3i(137, 42, 38), &"limestone")
	st.fill_box_g(Vector3i(2, 42, 80), Vector3i(137, 42, 82), &"limestone")

	# 3. RAZOR-SHARP IRON-SHOD TRIANGULAR STARLING CUTWATER PIERS SPLITTING WHITEWATER RAPIDS!
	#    Centered on the two main river piers at x = 48 and x = 92, projecting upstream (+Z -> z = 83..105)!
	for scx: int in [48, 92]:
		# Wide timber-and-stone protective Starling Apron Collar around pier waterline (ly = 0..15)
		for dz in range(0, 23):
			@warning_ignore("integer_division")
			var aw := maxi(1, 10 - (dz * 9) / 22)
			for dx in range(-aw, aw + 1):
				var edge := (absi(dx) >= aw - 1 or dz >= 20)
				for ly in range(0, 16):
					st.put_g(scx + dx, ly, 83 + dz, &"wet_oak" if (edge and ly >= 11) else &"dstone", (dx + ly) & 2)
				# Whitewater V-wake foam splitting violently off both iron-clad starling flanks!
				if edge:
					st.put_g(scx + dx + signi(dx if dx != 0 else 1), water_y, 83 + dz, &"water_foam", (dx + dz) & 1)
					st.put_g(scx + dx + signi(dx if dx != 0 else 1) * 2, water_y, 83 + dz, &"water_foam", 0)
					if dz >= 14:
						st.put_g(scx + dx, water_y + 1, 83 + dz, &"water_foam", 1)
		# Steep Pyramidal Ashlar Cutwater Pier crowned with Riveted Wrought-Iron Ice-Splitting Prow Plates!
		for dz in range(0, 19):
			@warning_ignore("integer_division")
			var cw := maxi(0, 7 - (dz * 7) / 18)
			var cap_h := 35 - (dz / 3)
			for ly in range(15, cap_h + 1):
				for dx in range(-cw, cw + 1):
					var is_prow := (absi(dx) == cw and dz >= 4) or (dz >= 16)
					if is_prow and ly <= 29:
						st.put_g(scx + dx, ly, 83 + dz, &"steel" if (ly % 5 == 0) else &"iron", (dx + ly) & 1)
					elif ly == cap_h:
						st.put_g(scx + dx, ly, 83 + dz, &"limestone", 0)
					else:
						st.put_ashlar(scx + dx, ly, 83 + dz, &"ashlar")
		# Matching downstream buttress tail (-Z -> z = 28..35)
		for dz in range(1, 8):
			var bw := maxi(1, 7 - dz)
			st.fill_masonry_box(Vector3i(scx - bw, 0, 36 - dz), Vector3i(scx + bw, 34 - dz / 2, 36 - dz), &"dstone")

	# 4. CROWNED STAINED-GLASS GOTHIC BRIDGE-CHAPEL AT CENTER-SPAN! (x = 53..87, ly = 36..99, z = 40..84)
	var ch_x0 := 54
	var ch_x1 := 86
	var ch_z0 := 40
	var ch_z1 := 78
	#    Chapel Ashlar Walls & Projecting Gothic Buttresses (ly = 36..64)
	st.fill_masonry_box(Vector3i(ch_x0, 36, ch_z0), Vector3i(ch_x1, 64, ch_z1), &"limestone")
	st.clear_box(Vector3i(ch_x0 + 3, 37, ch_z0 + 3), Vector3i(ch_x1 - 3, 62, ch_z1 - 3))
	#    Roadway arch-undercroft passageway cleanly piercing chapel side? No: chapel sits astride central pier + apse!
	#    Corner Gothic Buttresses & Carved Pinnacles
	for bx: int in [ch_x0 - 1, ch_x0 + 10, ch_x1 - 10, ch_x1 + 1]:
		for bz: int in [ch_z0 - 1, ch_z1 + 1]:
			st.fill_box_g(Vector3i(bx - 1, 36, bz - 1), Vector3i(bx + 1, 68, bz + 1), &"limestone")
			st.fill_box_g(Vector3i(bx, 69, bz), Vector3i(bx, 73, bz), &"gold", 0)
	#    Three Tall Pointed GOTHIC STAINED-GLASS LANCET WINDOWS glowing brilliantly on front facade (z = ch_z1)!
	var lancet_specs := [
		[60, &"stained_sapphire", &"stained_gold"],
		[70, &"stained_ruby",     &"stained_gold"],
		[80, &"stained_emerald",  &"stained_sapphire"],
	]
	for lspec: Array in lancet_specs:
		var lx_c := int(lspec[0])
		var g_main: StringName = lspec[1]
		var g_acc: StringName = lspec[2]
		var lh := 20 if lx_c == 70 else 16
		# Dark stone lancet tracery frame outlining each jewel-toned stained-glass window!
		st.fill_box_g(Vector3i(lx_c - 4, 42, ch_z1), Vector3i(lx_c + 4, 43 + lh, ch_z1), &"dstone", 0)
		for dy in range(0, lh):
			var hw := 3 if dy < lh - 4 else maxi(0, (lh - 1 - dy))
			for dx in range(-hw, hw + 1):
				var is_mullion := (dx == 0 and dy % 5 == 0)
				var pane_g: StringName = &"dstone" if is_mullion else (g_acc if ((dx == 0 and dy % 4 == 1) or dy >= lh - 3) else g_main)
				st.put_g(lx_c + dx, 43 + dy, ch_z1, pane_g, (dx + dy) & 1)
				st.put_g(lx_c + dx, 43 + dy, ch_z1 - 1, pane_g, 0)
	#    Twin Rose/Lancet Stained-Glass Windows on the East & West gables (x = ch_x0 & ch_x1)
	for gz_c: int in [52, 66]:
		st.fill_box_g(Vector3i(ch_x0, 46, gz_c - 2), Vector3i(ch_x0 + 1, 58, gz_c + 2), &"stained_sapphire", 0)
		st.fill_box_g(Vector3i(ch_x0, 51, gz_c - 1), Vector3i(ch_x0 + 1, 54, gz_c + 1), &"stained_gold", 0)
		st.fill_box_g(Vector3i(ch_x1 - 1, 46, gz_c - 2), Vector3i(ch_x1, 58, gz_c + 2), &"stained_ruby", 0)
		st.fill_box_g(Vector3i(ch_x1 - 1, 51, gz_c - 1), Vector3i(ch_x1, 54, gz_c + 1), &"stained_gold", 0)
	#    Steep Pitched Dark Blue-Slate Chapel Roof (ly = 65..80) with Gilded Ridge Cresting!
	for step_r in range(0, 17):
		var z_a := ch_z0 - 1 + step_r
		var z_b := ch_z1 + 1 - step_r
		if z_a > z_b:
			break
		st.fill_box_g(Vector3i(ch_x0 - 1, 65 + step_r, z_a), Vector3i(ch_x1 + 1, 65 + step_r, z_b), &"roof_slate")
		if step_r == 16 or z_b - z_a <= 2:
			st.fill_box_g(Vector3i(ch_x0 - 1, 66 + step_r, (z_a + z_b) / 2), Vector3i(ch_x1 + 1, 67 + step_r, (z_a + z_b) / 2), &"gold", 0)
	#    Slender Gothic Bell-Flèche Spirelet rising to ly = 99 with Bronze Bell & Golden Cross!
	var sp_x := 70
	var sp_z := 59
	st.fill_box_g(Vector3i(sp_x - 3, 76, sp_z - 3), Vector3i(sp_x + 3, 83, sp_z + 3), &"roof_slate", 0)
	st.clear_box(Vector3i(sp_x - 2, 79, sp_z - 2), Vector3i(sp_x + 2, 82, sp_z + 2))
	for cx_p: int in [sp_x - 3, sp_x + 3]:
		for cz_p: int in [sp_z - 3, sp_z + 3]:
			st.fill_box_g(Vector3i(cx_p, 78, cz_p), Vector3i(cx_p, 84, cz_p), &"limestone", 0)
	st.fill_box_g(Vector3i(sp_x - 1, 80, sp_z - 1), Vector3i(sp_x + 1, 83, sp_z + 1), &"brass", 0)  # Hanging Sanctuary Bell
	for sy in range(0, 11):
		var sr := maxi(0, 3 - (sy / 3))
		st.fill_box_g(Vector3i(sp_x - sr, 84 + sy, sp_z - sr), Vector3i(sp_x + sr, 84 + sy, sp_z + sr), &"roof_slate", 0)
	st.fill_box_g(Vector3i(sp_x, 95, sp_z), Vector3i(sp_x, 99, sp_z), &"gold", 0)
	st.fill_box_g(Vector3i(sp_x - 2, 97, sp_z), Vector3i(sp_x + 2, 97, sp_z), &"gold", 0)

	# 5. INHABITED TIMBER-FRAMED BRIDGE MERCHANT STALLS ON LEFT SPAN! (x = 8..46, ly = 36..68, z = 40..78)
	#    Two contiguous jettied medieval merchant shops overhanging the bridge deck!
	for sh_i in range(2):
		var sx0 := 10 + sh_i * 18
		var sx1 := sx0 + 16
		var sz0 := 40
		var sz1 := 76
		# Ground story open shopfront & timber posts (ly = 36..49)
		st.fill_box_g(Vector3i(sx0, 36, sz0), Vector3i(sx1, 49, sz0 + 12), &"plaster_cream")
		# Front merchant counter stalls & glowing interior shop window facing +Z!
		st.fill_box_g(Vector3i(sx0 + 1, 36, sz1 - 8), Vector3i(sx1 - 1, 42, sz1 - 2), &"oak")
		st.fill_box_g(Vector3i(sx0 + 3, 43, sz1 - 6), Vector3i(sx1 - 3, 47, sz1 - 5), &"warm_window", 0)
		# Heavy oak corner posts supporting jettied upper floor
		for px: int in [sx0, sx1]:
			for pz: int in [sz0, sz1 - 2]:
				st.fill_box_g(Vector3i(px, 36, pz), Vector3i(px + 1, 50, pz + 1), &"doak", 0)
		# Overhanging Jettied Upper Half-Timbered Story (ly = 50..60) with dark-oak beams & cream plaster!
		st.fill_box_g(Vector3i(sx0 - 1, 50, sz0 - 1), Vector3i(sx1 + 1, 60, sz1 + 1), &"plaster_cream")
		# Dark-oak framing studs & diagonal X-braces on front facade (z = sz1 + 1)
		st.fill_box_g(Vector3i(sx0 - 1, 50, sz1 + 1), Vector3i(sx1 + 1, 51, sz1 + 1), &"doak", 0)
		st.fill_box_g(Vector3i(sx0 - 1, 59, sz1 + 1), Vector3i(sx1 + 1, 60, sz1 + 1), &"doak", 0)
		for fx: int in [sx0 - 1, sx0 + 5, sx0 + 11, sx1 + 1]:
			st.fill_box_g(Vector3i(fx, 50, sz1 + 1), Vector3i(fx, 60, sz1 + 1), &"doak", 0)
		# Glowing upper lattice merchant windows
		st.fill_box_g(Vector3i(sx0 + 6, 53, sz1 + 1), Vector3i(sx0 + 10, 57, sz1 + 1), &"warm_window", 0)
		# Striped Matte Cloth Merchant Stall Awning (§3.4 non-swaying!) anchored solidly to jettied fascia (100% 6-connected!)
		for aw_z in range(0, 5):
			var aw_y := 50 - (aw_z / 2)
			var next_y := 50 - ((aw_z + 1) / 2)
			for ax in range(sx0, sx1 + 1):
				var stripe_g: StringName = (&"canopy_crimson" if sh_i == 0 else &"canopy_azure") if ((ax / 2) % 2 == 0) else &"canopy_cream"
				st.put_g(ax, aw_y, sz1 + 1 + aw_z, stripe_g, 0)
				if next_y < aw_y:
					st.put_g(ax, next_y, sz1 + 1 + aw_z, stripe_g, 1)
		# Oak diagonal awning brackets linking front shop posts solidly into the awning underside
		st.line6_g(Vector3i(sx0, 46, sz1 - 1), Vector3i(sx0, 48, sz1 + 4), &"doak", 0)
		st.line6_g(Vector3i(sx1, 46, sz1 - 1), Vector3i(sx1, 48, sz1 + 4), &"doak", 0)
		# Terracotta Pitched Gable Roof (ly = 61..70)
		for ry in range(0, 9):
			var rx_a := sx0 - 1 + ry
			var rx_b := sx1 + 1 - ry
			if rx_a > rx_b:
				break
			st.fill_box_g(Vector3i(rx_a, 61 + ry, sz0 - 2), Vector3i(rx_b, 61 + ry, sz1 + 2), &"roof_tile")

	# 6. CRENELLATED DEFENSIVE GATE-TOWER ON RIGHT BRIDGEHEAD! (x = 96..134, ly = 36..88, z = 36..82)
	st.fill_masonry_box(Vector3i(98, 36, 36), Vector3i(132, 78, 82), &"ashlar")
	#    Pointed Roadway Gateway Arch cut cleanly along X (x=98..132, ly=36..54, z=48..70)
	for gz in range(48, 71):
		var gdz := absi(gz - 59)
		var arch_h := 54 - (gdz * gdz) / 14
		st.clear_box(Vector3i(98, 36, gz), Vector3i(132, maxi(36, arch_h), gz))
	#    Raised Wrought-Iron Portcullis Grille & Spiked Teeth inside Gateway Arch!
	for gz in range(50, 69, 3):
		st.fill_box_g(Vector3i(100, 47, gz), Vector3i(101, 54, gz), &"iron", 0)
		st.fill_box_g(Vector3i(130, 47, gz), Vector3i(131, 54, gz), &"iron", 0)
	st.fill_box_g(Vector3i(100, 49, 49), Vector3i(101, 50, 69), &"iron", 1)
	st.fill_box_g(Vector3i(130, 49, 49), Vector3i(131, 50, 69), &"iron", 1)
	#    Arrow-Slit Embrasures on front tower face (z = 82)
	for ax: int in [105, 115, 125]:
		st.clear_box(Vector3i(ax, 58, 79), Vector3i(ax + 1, 68, 82))
	#    Stone Machicolation Corbels & Crenellated Battlement Parapet Merlons (ly = 78..86)
	st.fill_box_g(Vector3i(96, 77, 34), Vector3i(134, 79, 84), &"limestone")
	for mx in range(96, 133, 8):
		st.fill_masonry_box(Vector3i(mx, 80, 81), Vector3i(mini(mx + 4, 134), 85, 84), &"ashlar")
		st.fill_box_g(Vector3i(mx, 86, 81), Vector3i(mini(mx + 4, 134), 86, 84), &"limestone", 0)
		st.fill_masonry_box(Vector3i(mx, 80, 34), Vector3i(mini(mx + 4, 134), 85, 37), &"ashlar")
	#    Twin 100% RoT Bridge-Warden Heraldic Banners flanking the Gate-Tower front face (§3.4 matte cloth)!
	_stamp_wall_banner(st, 106, 75, 82, arms_warden, 5, 20)
	_stamp_wall_banner(st, 124, 75, 82, arms_crown, 5, 20)

	# Subtle chapel interior glow + Gatehouse Lantern
	_stamp_warden_lantern_post(st, 95, 36, 78, 17, -4)
	st.add_light(Vector3(st.wp(70, 52, 60)), &"FIRE", 1.8, 18.0)
	st.add_light(Vector3(st.wp(91, 50, 78)), &"FIRE", 2.2, 16.0)
	st.add_light(Vector3(st.wp(70, 88, 98)), &"DAYLIGHT", 0.70, 28.0)

	st.anchors["bridge_chapel"] = st.wp(70, 56, 59)
	st.anchors["starling_left"] = st.wp(48, 22, 95)
	st.anchors["starling_right"] = st.wp(92, 22, 95)
	st.anchors["gate_tower"] = st.wp(115, 58, 59)
	st.door_world_pos = st.wp(132, 36, 59)


# ==============================================================================
# DIORAMA 4: `pontage_toll_gate_and_ice_breakwater` (132 x 92 x 118)
# Snowy thaw-river approach featuring spiked timber Ice-Breaker Dolphins deflecting
# jagged blue-white ice floes upstream of the masonry piers, arched stone Pontage
# Toll-House with iron barrier pole, coin-tally desk & glowing bridge-warden lantern!
# ==============================================================================

static func _build_pontage_toll_gate_and_ice_breakwater(st: _BridgeBuildState) -> void:
	st.fill_ground_pad(&"river_gravel", &"drock")
	var arms: Dictionary = st.plan["arms"]
	var water_y := 13

	# 1. Frigid Winter/Spring-Thaw Slate-Blue River Basin
	_fill_river_bed_and_water(st, water_y, true)

	# 2. Snowy Left Riverbank & Cobbled Pontage Bridge Approach Road (x = 0..64, z = 6..112)
	for lz in range(4, 114):
		var edge_x := 58 + int(sin(float(lz) * 0.07) * 4.0)
		for lx in range(0, edge_x + 1):
			var on_road := (lz >= 36 and lz <= 66)
			for ly in range(0, 19):
				st.put_g(lx, ly, lz, &"dstone" if lx >= edge_x - 3 else &"river_gravel", (lx + ly) & 3)
			if on_road:
				st.put_g(lx, 19, lz, &"cobble", (lx + lz) & 3)
				if (lx + lz * 3) % 11 == 0:
					st.put_g(lx, 20, lz, &"snow_white", 0)
			else:
				st.put_g(lx, 19, lz, &"snow_white", (lx + lz) & 3)
				if lx < edge_x - 4 and ((lx * 3 + lz) % 5 != 0):
					st.put_g(lx, 20, lz, &"snow_white", (lx + lz) & 2)

	# 3. STONE BRIDGE APPROACH ARCH & IRON-SHOD STARLING CUTWATER PIER (x = 60..130, z = 24..64)!
	var arch_cx := 86
	var arch_r := 14
	for lx in range(58, 130):
		for ly in range(0, 27):
			var dx := lx - arch_cx
			var dy := ly - 10
			var in_void := (dy >= 0 and dx * dx + dy * dy < arch_r * arch_r) or (dy < 0 and absi(dx) < arch_r and ly >= 3)
			if in_void:
				continue
			for lz in range(30, 68):
				if ly == 26:
					st.put_g(lx, ly, lz, &"cobble" if (lz >= 35 and lz <= 63) else &"limestone", (lx + lz) & 3)
				elif ly <= water_y + 2:
					st.put_ashlar(lx, ly, lz, &"dstone")
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")
	# Sloped Cobbled Ramp connecting Riverbank (ly=19, x=48..58) smoothly up to Bridge Deck (ly=26)!
	for rx in range(48, 60):
		@warning_ignore("integer_division")
		var ry := 19 + ((rx - 48) * 7) / 11
		st.fill_box_g(Vector3i(rx, 19, 36), Vector3i(rx, ry, 62), &"cobble")
	# Bridge Parapets dusted with snow caps
	st.fill_masonry_box(Vector3i(58, 27, 30), Vector3i(129, 32, 33), &"ashlar")
	st.fill_masonry_box(Vector3i(58, 27, 65), Vector3i(129, 32, 68), &"ashlar")
	st.fill_box_g(Vector3i(58, 33, 30), Vector3i(129, 33, 33), &"snow_white")
	st.fill_box_g(Vector3i(58, 33, 65), Vector3i(129, 33, 68), &"snow_white")

	# Sharp Iron-Shod Triangular Starling Cutwater Pier protecting the Bridge Pier (cx = 112, z = 68..84)!
	var scx := 112
	for dz in range(0, 17):
		@warning_ignore("integer_division")
		var cw := maxi(0, 8 - (dz * 8) / 16)
		var ch := 28 - (dz / 3)
		for ly in range(0, ch + 1):
			for dx in range(-cw, cw + 1):
				var is_prow := (absi(dx) == cw and dz >= 3) or dz >= 14
				if is_prow and ly >= 2 and ly <= 24:
					st.put_g(scx + dx, ly, 68 + dz, &"steel" if (ly % 4 == 0) else &"iron", (dx + ly) & 1)
				elif ly == ch:
					st.put_g(scx + dx, ly, 68 + dz, &"snow_white", 0)
				else:
					st.put_ashlar(scx + dx, ly, 68 + dz, &"dstone")

	# 4. SPIKED TIMBER ICE-BREAKER DOLPHINS DEFLECTING JAGGED BLUE-WHITE ICE FLOES UPSTREAM!
	#    Two massive triangular angled pile-cluster dolphins grounded in riverbed at (82, 96) and (112, 98)!
	for d_pos: Vector2i in [Vector2i(82, 94), Vector2i(112, 96)]:
		var dcx := d_pos.x
		var dcz := d_pos.y
		# Central heavy vertical oak king-pile + 4 raked batter piles leaning forward into the ice current!
		st.fill_box_g(Vector3i(dcx - 2, 0, dcz - 2), Vector3i(dcx + 2, 26, dcz + 2), &"wet_oak", 0)
		_thick_beam(st, Vector3i(dcx - 7, 0, dcz - 6), Vector3i(dcx - 1, 25, dcz + 1), &"doak", 2)
		_thick_beam(st, Vector3i(dcx + 7, 0, dcz - 6), Vector3i(dcx + 1, 25, dcz + 1), &"doak", 2)
		_thick_beam(st, Vector3i(dcx, 0, dcz + 9), Vector3i(dcx, 24, dcz + 1), &"oak", 2)
		# Heavy Wrought-Iron Binding Collar Bands + Sloped Forged Steel Ice-Splitting Blade Spine!
		st.fill_box_g(Vector3i(dcx - 4, 15, dcz - 3), Vector3i(dcx + 4, 17, dcz + 4), &"iron", 0)
		st.fill_box_g(Vector3i(dcx - 3, 22, dcz - 2), Vector3i(dcx + 3, 24, dcz + 3), &"iron", 0)
		# Razor-sharp inclined forged steel ice-splitting fin on upstream (+Z) face!
		st.line6_g(Vector3i(dcx, 10, dcz + 10), Vector3i(dcx, 28, dcz + 1), &"steel", 0)
		st.line6_g(Vector3i(dcx, 11, dcz + 10), Vector3i(dcx, 29, dcz + 1), &"steel", 2)
		st.fill_box_g(Vector3i(dcx - 1, 27, dcz - 1), Vector3i(dcx + 1, 29, dcz + 1), &"iron", 0)

	# 5. JAGGED BLUE-WHITE FLOATING RIVER ICE FLOES SPLITTING AROUND THE DOLPHINS! (Grounded on river water!)
	var floes := [
		[72, 108, 12, 8],
		[96, 104, 14, 9],
		[120, 108, 10, 7],
		[66, 82, 9, 7],
		[96, 78, 11, 8],
		[122, 78, 9, 6],
	]
	for fl: Array in floes:
		var fx := int(fl[0])
		var fz := int(fl[1])
		var rx := int(fl[2]) / 2
		var rz := int(fl[3]) / 2
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				if dx * dx * 10 + dz * dz * 14 <= rx * rx * 10 + (dx * 3) % 7:
					var h_ice := 2 if (absi(dx) <= rx / 2 and absi(dz) <= rz / 2) else 1
					for dy in range(0, h_ice + 1):
						var ig: StringName = &"snow_white" if (dy == h_ice and (dx + dz) % 2 == 0) else &"ice_floe"
						st.put_g(fx + dx, water_y + dy, fz + dz, ig, (dx + dz) & 3)
		# Crushed foam slush right around the floe edges
		st.put_g(fx, water_y, fz - rz - 1, &"water_foam", 0)

	# 6. ARCHED STONE PONTAGE TOLL-HOUSE, COUNTERWEIGHTED BARRIER POLE, COIN-TALLY DESK & GLOWING LANTERN!
	#    Sturdy Ashlar Toll-House straddling the left riverbank approach (x = 12..46, ly = 19..66, z = 20..76)
	st.fill_masonry_box(Vector3i(12, 19, 20), Vector3i(46, 52, 76), &"ashlar")
	#    Pointed Stone Roadway Archway piercing the Toll-House cleanly along X (z = 38..62, ly = 20..42)
	for gz in range(38, 63):
		var gdz := absi(gz - 50)
		var ah := 42 - (gdz * gdz) / 14
		st.clear_box(Vector3i(12, 20, gz), Vector3i(46, maxi(20, ah), gz))
	#    Recessed Clerk's Coin-Tally Window & Timber Tally-Desk on the front side of the Toll-House (x = 18..40, z = 63..76)!
	st.clear_box(Vector3i(18, 26, 65), Vector3i(40, 40, 76))
	st.fill_box_g(Vector3i(18, 25, 65), Vector3i(40, 27, 74), &"oak")           # Oak Coin-Tally Counter Desk
	#    Stacked Copper & Gold Pontage Coins + Red Wax-Sealed Parchment Toll-Scroll on Desk!
	st.fill_box_g(Vector3i(21, 28, 69), Vector3i(24, 30, 72), &"gold", 0)
	st.fill_box_g(Vector3i(26, 28, 70), Vector3i(29, 29, 72), &"copper", 0)
	st.fill_box_g(Vector3i(31, 28, 68), Vector3i(37, 29, 73), &"parchment_scroll", 0)
	st.put_g(35, 30, 71, &"barrier_red", 0)                                     # Wax seal stamp
	#    Warm Glowing Clerk's Interior Window Light behind the Tally Desk
	st.fill_box_g(Vector3i(24, 32, 65), Vector3i(34, 37, 66), &"warm_window", 0)
	#    Steep Snow-Dusted Slate Gable Roof atop Toll-House (ly = 53..68) + Stone Chimney!
	for ry in range(0, 15):
		var xa := 10 + ry
		var xb := 48 - ry
		if xa > xb:
			break
		st.fill_box_g(Vector3i(xa, 53 + ry, 18), Vector3i(xb, 53 + ry, 78), &"roof_slate")
		if ry % 2 == 0 or ry >= 11:
			st.fill_box_g(Vector3i(xa, 54 + ry, 18), Vector3i(xa + 1, 54 + ry, 78), &"snow_white", 0)
			st.fill_box_g(Vector3i(xb - 1, 54 + ry, 18), Vector3i(xb, 54 + ry, 78), &"snow_white", 0)
	st.fill_masonry_box(Vector3i(20, 56, 22), Vector3i(26, 72, 28), &"dstone")

	#    Counterweighted Red-and-Cream Iron-Tipped PONTAGE BARRIER POLE across the Bridge Approach (x = 50, z = 34..66)!
	st.fill_box_g(Vector3i(48, 19, 64), Vector3i(52, 32, 68), &"doak", 0)       # Pivot Yoke Post
	st.fill_box_g(Vector3i(49, 27, 68), Vector3i(51, 31, 74), &"iron", 0)       # Heavy Iron Counterweight Box
	for bz in range(36, 67):
		var bg: StringName = &"barrier_red" if ((bz / 3) % 2 == 0) else &"barrier_cream"
		st.fill_box_g(Vector3i(49, 28, bz), Vector3i(50, 29, bz), bg, 0)
	st.fill_box_g(Vector3i(49, 28, 34), Vector3i(50, 29, 36), &"steel", 0)      # Forged Iron Barrier Tip
	st.fill_box_g(Vector3i(48, 19, 33), Vector3i(51, 30, 35), &"doak", 0)       # Rest Catch Post

	#    100% RoT Bridge-Warden Heraldic Banner mounted on Toll-House Front Stone Wall + Glowing Warden Lantern!
	_stamp_wall_banner(st, 29, 51, 76, arms, 5, 16)
	_stamp_warden_lantern_post(st, 46, 20, 74, 22, 5)

	st.add_light(Vector3(st.wp(51, 38, 74)), &"FIRE", 2.6, 20.0)
	st.add_light(Vector3(st.wp(29, 34, 72)), &"FIRE", 2.0, 16.0)
	st.add_light(Vector3(st.wp(94, 46, 96)), &"DAYLIGHT", 0.70, 26.0)

	st.anchors["toll_house"] = st.wp(29, 30, 68)
	st.anchors["barrier_pole"] = st.wp(50, 29, 50)
	st.anchors["ice_dolphin_left"] = st.wp(82, 22, 94)
	st.anchors["ice_dolphin_right"] = st.wp(112, 22, 96)
	st.door_world_pos = st.wp(12, 20, 50)


# ==============================================================================
# 4-Way Cardinal Facing Transform & Deterministic SHA-256 World Hash
# ==============================================================================

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_v: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_v - s_origin, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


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


# ==============================================================================
# Internal Build State Helper
# ==============================================================================

class _BridgeBuildState:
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
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 8)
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

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"ashlar") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"ashlar") -> void:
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

	func fill_ground_pad(surface_group := &"river_gravel", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"river_gravel"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"DAYLIGHT", energy := 2.0, rng := 16.0) -> void:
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
			"palette_audit": BridgeVoxelBuilder.audit_palette(pal),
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
		res["hash"] = BridgeVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
