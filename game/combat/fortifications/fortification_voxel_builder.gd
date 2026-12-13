class_name FortificationVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Siege-Mining Sappers, Acoustic Counter-Tunnels,
## Boiling-Oil Murder-Holes, Black-Powder Petards & Castle Fortification Engineering
## natively inside `game/combat/fortifications/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 architectural & geological cutaway medieval voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `sapper_undermine_cutaway_gallery`         — Dramatic geological cutaway showing a crenellated
##                                                   dressed-ashlar castle curtain wall & heraldic banner ABOVE,
##                                                   with a timber-shored subterranean sapper mine tunnel dug
##                                                   directly underneath packed with glowing pitch-soaked oak
##                                                   props & copper-banded black-powder petard kegs!
##   2. `gatehouse_murder_hole_and_oil_cauldron`   — Fortified stone barbican gatehouse cutaway with twin
##                                                   machicolated drum towers, raised iron portcullis, armored
##                                                   battering ram below, vaulted murder-hole gallery, blazing
##                                                   brick hearth heating a bubbling 220°C iron cauldron pouring
##                                                   molten pitch down the murder-hole, crossbow racks & banner!
##   3. `acoustic_counter_tunnel_listening_vault`  — Stone subterranean counter-mine chamber featuring a polished
##                                                   bronze Acoustic Water-Bowl with concentric ripples & taut
##                                                   parchment Pea-Drum on a limestone slab, braced counter-tunnel
##                                                   breach-door, twin leather Sulfur Smoke-Bellows with glowing
##                                                   brimstone charcoal pot & brass wire-gauze safety lantern!
##   4. `royal_saltpeter_and_petard_magazine`      — Thick-walled arched stone vaulted Ordnance Powder Magazine
##                                                   with copper-studded spark-proof oak doors, tiered racks of
##                                                   brass-hooped 75/15/10 black-powder kegs, bronze-bell petards
##                                                   on oak madrier firing boards, white nitre saltpeter troughs,
##                                                   yellow brimstone crates & Royal Ordnance Charter banner!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Royal Ordnance & Castle banners
##   - 100% deterministic (ZERO raw RNG, ZERO player singletons, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_DIORAMAS: Array[StringName] = [
	&"sapper_undermine_cutaway_gallery",
	&"gatehouse_murder_hole_and_oil_cauldron",
	&"acoustic_counter_tunnel_listening_vault",
	&"royal_saltpeter_and_petard_magazine",
]

const LOT_SIZES := {
	&"sapper_undermine_cutaway_gallery":        Vector3i(136, 94, 118),
	&"gatehouse_murder_hole_and_oil_cauldron":  Vector3i(132, 94, 118),
	&"acoustic_counter_tunnel_listening_vault": Vector3i(128, 86, 116),
	&"royal_saltpeter_and_petard_magazine":     Vector3i(132, 88, 118),
}

const GROUND_PAD_DEPTH := 10
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, banner, ribbon, parchment-drum, fuse-rope & velvet group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canopy_crimson",
	&"canopy_cream",
	&"vellum_drum",
	&"hemp_rope",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated medieval fortification, geology cutaway, ordnance metallurgy & boiling-oil palette (~176 entries < 255).
const _FORT_PALETTE_GROUPS := [
	# Surface Glacis Turf, Stratified Cutaway Earth, Clay, Bedrock, Ashlar Masonry & Firebrick (42)
	[&"meadow_grass",    ["#4b8234", "#3b6c28", "#5c9442", "#305820"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"earth_soil",      ["#68492e", "#543a24", "#7a5838", "#442e1c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"clay_ochre",      ["#96663c", "#805430", "#aa784a", "#6c4626"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"strata_shale",    ["#4c4a46", "#3e3c38", "#5c5852", "#32302d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#2b2a28", "#21201f", "#363431"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",       ["#dcd2be", "#cabfa8", "#b6aa94", "#eae0ce"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#a8a092", "#928b7e", "#7e776c", "#bcb4a6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",          ["#5e5a54", "#4c4944", "#706b64", "#3e3c38"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",          ["#78746c", "#64615a", "#8a857c", "#524f49"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8c8478", "#767064"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"firebrick",       ["#983a28", "#b24834", "#762a1c", "#5a1f16"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"roof_slate",      ["#424c58", "#343c48", "#54606e"],            0.0, false, VoxelPalette.Surface.STONE],

	# Shoring Oak, Dark Timber, Planks, Charred Wood, Leather Bellows & Powder Ingredients (38)
	[&"oak",             ["#7c5632", "#664526", "#52361d", "#90663e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#4a311c", "#382414", "#28190e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#aa7e4e", "#946c42", "#7e5a34", "#be9260"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"char_wood",       ["#221d1a", "#181412", "#302822"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_brown",   ["#703e20", "#582f16", "#864e2c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"hide_roof",       ["#544032", "#423226", "#665040"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"gunpowder",       ["#1c1d20", "#2a2c32", "#141518"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"charcoal_black",  ["#242224", "#181618", "#343034"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"saltpeter_white", ["#f4f6f8", "#dfe8ee", "#c6d6e2", "#ffffff"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"sulfur_yellow",   ["#ebd638", "#d4be22", "#faea62", "#b8a218"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pea_gold",        ["#e6c446", "#f6d864", "#c4a22c"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"pitch_tar",       ["#2a1c14", "#3c2618", "#1a120d"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Ordnance Metals: Wrought Iron, Steel, Copper Spark-Proof Studs, Brass Hoops, Polished Bronze & Gold (24)
	[&"iron",            ["#444a54", "#323740", "#242830", "#58606c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#94a0b0", "#7a8696", "#b0bccb", "#626c7a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",          ["#c86c3c", "#df824e", "#a25228", "#eb9866"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#e2b43e", "#c69628", "#9e741a", "#f4ce64"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_bright",   ["#c8984c", "#dfae62", "#9e7232", "#ecc278"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fce272", "#e6bc36", "#bc9018", "#fff2a8"], 0.0, false, VoxelPalette.Surface.METAL],

	# Acoustic Listening Water, Smoke Plumes & Glowing Fire/Boiling Oil Cores (20)
	[&"water_deep",      ["#1b5c8a", "#2672a8", "#14486e"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_ripple",    ["#d8f0fc", "#eef8ff", "#a8daf4"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"smoke_sulfur",    ["#c6c894", "#a8aa78", "#dcdeb0"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"ember_glow",      ["#ff9624", "#ff5214", "#ffbe38"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"flame_core",      ["#fff298", "#ffc43a"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"oil_hot",         ["#ff8a1e", "#e85414", "#ffba38"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_glow",    ["#ffe89a", "#f8c858"],                       0.0, true,  VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Parchment Pea-Drum Head, Fuse-Rope & Heraldry Trim (§3.4!) (14)
	[&"canopy_crimson",  ["#a42228", "#c2343a", "#7c161c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_cream",    ["#f2ead4", "#e0d4ba", "#cabca0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum_drum",     ["#f4ead0", "#e4d6b4", "#d0be98"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",       ["#b49866", "#947a4e"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d6a82e", "#efd468", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"sapper", "undermine", "sapper_gallery", "cutaway_gallery":
			return &"sapper_undermine_cutaway_gallery"
		"gatehouse", "murder_hole", "oil_cauldron", "boiling_oil":
			return &"gatehouse_murder_hole_and_oil_cauldron"
		"counter_tunnel", "listening_vault", "acoustic_vault", "pea_drum":
			return &"acoustic_counter_tunnel_listening_vault"
		"magazine", "powder_magazine", "petard_magazine", "saltpeter_magazine":
			return &"royal_saltpeter_and_petard_magazine"
	return &"sapper_undermine_cutaway_gallery"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries,
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_fortification_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"siege_fortifications"
	for row: Array in _FORT_PALETTE_GROUPS:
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


static func _resolve_ordnance_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Ironmarch Border Garrison", "culture": "imperial", "division": "quarterly", "f1": "gules", "f2": "or", "charge": "tower", "ct": "sable"},
		{"name": "Royal Master of Ordnance", "culture": "imperial", "division": "chevron", "f1": "azure", "f2": "argent", "charge": "crown", "ct": "gules"},
		{"name": "Sapper Counter-Mine Corps", "culture": "forgefolk", "division": "saltire", "f1": "sable", "f2": "or", "charge": "anvil", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("fortress_id", p_seed * 31 + 891 + fallback_idx * 47), p_seed * 31 + 891 + fallback_idx * 47)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "royal_ordnance_fortification",
		"entity_name": String(spec.get("fortress_name", df["name"])),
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


## Pure deterministic planner for all 4 medieval siege-fortification voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"sapper_undermine_cutaway_gallery")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8901))), 8901)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 94, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms_garrison := _resolve_ordnance_arms(spec, p_seed, "arms", 0)
	var arms_ordnance := _resolve_ordnance_arms(spec, p_seed + 17, "arms_ordnance", 1)
	var arms_sapper := _resolve_ordnance_arms(spec, p_seed + 37, "arms_sapper", 2)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms_garrison,
		"arms_ordnance": arms_ordnance,
		"arms_sapper": arms_sapper,
	}


## Builds the planned fortification diorama into `world` anchored at `origin` (`origin.y` = ground level).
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
	var pal := make_fortification_palette()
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
		var st := _FortBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _FortBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _FortBuildState) -> void:
	match did:
		&"sapper_undermine_cutaway_gallery":
			_build_sapper_undermine_cutaway_gallery(st)
		&"gatehouse_murder_hole_and_oil_cauldron":
			_build_gatehouse_murder_hole_and_oil_cauldron(st)
		&"acoustic_counter_tunnel_listening_vault":
			_build_acoustic_counter_tunnel_listening_vault(st)
		&"royal_saltpeter_and_petard_magazine":
			_build_royal_saltpeter_and_petard_magazine(st)


# ==============================================================================
# Shared Heraldic & Medieval Ordnance Prop Stamps (100% 6-Connected, 0 Floaters!)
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
	st: _FortBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 24
) -> void:
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y + 1, z_wall + 1), Vector3i(cx + half_w + 2, top_y + 2, z_wall + 2), &"iron", 0)
	for bx: int in [cx - half_w, cx, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y + 1, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 1)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	_fill_banner_cloth_z(st, cx, top_y, z_wall + 2, arms, half_w, cloth_h)


static func _stamp_freestanding_banner(
	st: _FortBuildState,
	cx: int,
	base_y: int,
	cz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 6,
	cloth_h: int = 22
) -> void:
	st.fill_box_g(Vector3i(cx - 2, base_y, cz - 2), Vector3i(cx + 2, base_y + 2, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx, base_y, cz), Vector3i(cx + 1, base_y + pole_h, cz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(cx, base_y + pole_h + 1, cz), Vector3i(cx + 1, base_y + pole_h + 4, cz + 1), &"gold", 0)
	var top_y := base_y + pole_h - 3
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y, cz + 1), Vector3i(cx + half_w + 2, top_y + 1, cz + 2), &"iron", 0)
	_fill_banner_cloth_z(st, cx, top_y - 1, cz + 2, arms, half_w, cloth_h)


static func _fill_banner_cloth_z(
	st: _FortBuildState,
	cx: int,
	top_cloth_y: int,
	z_cloth: int,
	arms: Dictionary,
	half_w: int,
	cloth_h: int
) -> void:
	var div := String(arms.get("division", "quarterly")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "sable")))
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


## Stamps a standing vertical copper/brass-hooped oak Black-Powder Keg (100% grounded on `base_y`).
static func _stamp_powder_keg_upright(
	st: _FortBuildState,
	cx: int,
	base_y: int,
	cz: int,
	hoop_group: StringName = &"copper",
	red_stripe: bool = true
) -> void:
	for dy in range(0, 12):
		var rad := 4 if (dy >= 2 and dy <= 9) else 3
		var is_hoop := (dy == 1 or dy == 3 or dy == 8 or dy == 10)
		var is_stripe := red_stripe and (dy == 5 or dy == 6)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rad * rad + 2:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				if dy == 11:
					if edge:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"doak", 0)
					elif d2 <= 2:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"brass", 0)
					else:
						st.put_g(cx + dx, base_y + dy, cz + dz, &"oak", 1)
				elif is_hoop and edge:
					st.put_g(cx + dx, base_y + dy, cz + dz, hoop_group, (dx + dz) & 1)
				elif is_stripe and edge:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"canopy_crimson", 0)
				else:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"oak", (dx + dy) & 3)


## Stamps a horizontal cradle-racked brass-hooped Black-Powder Keg (axis along Z, resting on cradle at `base_y`).
static func _stamp_powder_keg_horizontal_z(
	st: _FortBuildState,
	cx: int,
	base_y: int,
	z0: int,
	length_z: int = 12,
	hoop_group: StringName = &"brass"
) -> void:
	# Grounded oak cradle chocks right under barrel belly
	st.fill_box_g(Vector3i(cx - 4, base_y, z0 + 2), Vector3i(cx + 4, base_y + 1, z0 + 3), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 4, base_y, z0 + length_z - 4), Vector3i(cx + 4, base_y + 1, z0 + length_z - 3), &"doak", 0)
	var cy := base_y + 4
	for dz in range(0, length_z):
		var rad := 4 if (dz >= 2 and dz <= length_z - 3) else 3
		var is_hoop := (dz == 1 or dz == 3 or dz == length_z - 4 or dz == length_z - 2)
		var is_mid := (dz == length_z / 2 or dz == length_z / 2 - 1)
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dy * dy
				if d2 > rad * rad + 2:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				var g: StringName = &"oak"
				if dz == 0 or dz == length_z - 1:
					g = &"brass" if d2 <= 2 else &"plank"
				elif is_hoop and edge:
					g = hoop_group
				elif is_mid and edge:
					g = &"canopy_crimson"
				st.put_g(cx + dx, cy + dy, z0 + dz, g, (dx + dy + dz) & 1)


## Stamps a conical Bronze-Bell Petard mounted on a copper-strapped Oak Madrier Firing Board!
static func _stamp_bronze_petard(st: _FortBuildState, cx: int, base_y: int, cz: int) -> void:
	# Heavy Oak Madrier firing plank with copper corner straps (resting cleanly on bench/floor)
	st.fill_box_g(Vector3i(cx - 5, base_y, cz - 5), Vector3i(cx + 5, base_y + 1, cz + 5), &"oak", 0)
	for sx: int in [cx - 5, cx + 5]:
		st.fill_box_g(Vector3i(sx, base_y, cz - 5), Vector3i(sx, base_y + 1, cz + 5), &"copper", 0)
	# Conical cast Bronze-Bell Petard body (wide mouth at base, tapering upward to fuse vent & brass lifting ring)
	for dy in range(0, 10):
		var rad := 4 if dy <= 2 else (3 if dy <= 6 else 2)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					var g: StringName = &"brass" if (dy == 0 or dy == 5 or dy == 9) else &"bronze_bright"
					st.put_g(cx + dx, base_y + 2 + dy, cz + dz, g, (dx + dy) & 1)
	# Brass lifting ring + coiled fuse tail descending to the madrier board (6-connected!)
	st.fill_box_g(Vector3i(cx - 1, base_y + 12, cz), Vector3i(cx + 1, base_y + 13, cz), &"brass", 0)
	st.line6_g(Vector3i(cx + 2, base_y + 9, cz), Vector3i(cx + 4, base_y + 2, cz + 3), &"hemp_rope", 0)
	st.put_g(cx + 4, base_y + 2, cz + 4, &"ember_glow", 0)


## Stamps a grounded wall- or floor-mounted Wire-Gauze Miner's Safety Lantern (0 floaters!).
static func _stamp_safety_lantern_post(st: _FortBuildState, cx: int, base_y: int, cz: int, h: int = 16) -> void:
	st.fill_box_g(Vector3i(cx - 1, base_y, cz - 1), Vector3i(cx + 1, base_y + 1, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(cx, base_y + 2, cz), Vector3i(cx, base_y + h, cz), &"iron", 1)
	st.fill_box_g(Vector3i(cx, base_y + h, cz), Vector3i(cx + 4, base_y + h, cz), &"iron", 0)
	# Hanging brass-capped wire-gauze safety lantern attached directly underneath hook (cx+4)
	var lx := cx + 4
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 1, cz - 1), Vector3i(lx + 1, base_y + h - 1, cz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 5, cz - 1), Vector3i(lx + 1, base_y + h - 2, cz + 1), &"lantern_glow", 0)
	# Wire-gauze brass vertical ribs
	for rx: int in [lx - 1, lx + 1]:
		for rz: int in [cz - 1, cz + 1]:
			st.fill_box_g(Vector3i(rx, base_y + h - 5, rz), Vector3i(rx, base_y + h - 2, rz), &"brass", 1)
	st.fill_box_g(Vector3i(lx - 1, base_y + h - 6, cz - 1), Vector3i(lx + 1, base_y + h - 6, cz + 1), &"brass", 0)


# ==============================================================================
# DIORAMA 1: `sapper_undermine_cutaway_gallery` (136 x 94 x 118)
# Geological cutaway: Crenellated Ashlar Curtain Wall & Heraldic Banner ABOVE,
# Timber-Shored Subterranean Sapper Undermine Tunnel packed with glowing
# pitch-soaked oak props & copper-banded black-powder petard kegs BELOW!
# ==============================================================================

static func _build_sapper_undermine_cutaway_gallery(st: _FortBuildState) -> void:
	st.fill_ground_pad(&"drock", &"drock")
	var arms: Dictionary = st.plan["arms"]

	# 1. Stratified Subterranean Geological Cutaway Block (ly = 0..34, x = 4..131, z = 8..96)
	#    Layers: Deep Basalt Bedrock (0..9) -> Shale/Clay Ochre (10..21) -> Earth Loam (22..32) -> Lush Glacis Turf (33..35)
	for ly in range(0, 36):
		var grp: StringName = &"drock"
		if ly >= 33:
			grp = &"meadow_grass"
		elif ly >= 22:
			grp = &"earth_soil"
		elif ly >= 11:
			grp = &"clay_ochre" if (ly % 4 != 0) else &"strata_shale"
		for lz in range(8, 96):
			for lx in range(4, 132):
				st.put_g(lx, ly, lz, grp, (lx + ly * 3 + lz) & 3)

	# 2. Carve Dramatic Front-Open Subterranean Sapper Undermine Gallery!
	#    Entry drift on left (x=14..52, ly=4..25, z=54..96), expanding into Blast Chamber directly
	#    beneath the castle curtain foundation (x=52..106, ly=4..29, z=48..96)!
	#    Rear wall (z=8..47) and right bedrock pier (x=107..131) stay 100% solid -> supports castle wall above with 0 floaters!
	st.clear_box(Vector3i(16, 4, 54), Vector3i(52, 24, 95))
	st.clear_box(Vector3i(52, 4, 48), Vector3i(106, 28, 95))
	# Gallery floor packed wooden duckboards & stone rails (ly = 3..4)
	st.fill_box_g(Vector3i(16, 3, 52), Vector3i(106, 3, 94), &"plank")
	for rx: int in range(18, 104, 5):
		st.fill_box_g(Vector3i(rx, 4, 56), Vector3i(rx + 1, 4, 90), &"doak", 0)

	# 3. Heavy Timber-Shoring Pit-Props, Cap Lintels & Diagonal Braces lining the Sapper Tunnel!
	for px: int in [18, 32, 46, 58, 74, 90, 103]:
		var top_y := 28 if px >= 52 else 24
		var z_back := 49 if px >= 52 else 55
		var prop_g: StringName = &"char_wood" if (px >= 58 and px <= 90) else &"oak"
		# Rear & Front vertical oak pit-props
		st.fill_box_g(Vector3i(px, 4, z_back), Vector3i(px + 2, top_y, z_back + 2), prop_g, 0)
		st.fill_box_g(Vector3i(px, 4, 88), Vector3i(px + 2, top_y, 90), &"oak", 0)
		# Overhead horizontal oak cap-beam spanning back-to-front under the masonry foundation!
		st.fill_box_g(Vector3i(px, top_y - 2, z_back), Vector3i(px + 2, top_y, 90), prop_g, 1)
		# Diagonal oak knee-braces anchored from props to cap-beam
		st.line6_g(Vector3i(px + 1, top_y - 8, z_back + 2), Vector3i(px + 1, top_y - 2, z_back + 8), &"doak", 0)
		st.line6_g(Vector3i(px + 1, top_y - 8, 88), Vector3i(px + 1, top_y - 2, 82), &"doak", 0)
	# Longitudinal oak roof-cribbing poles resting on cap beams directly under castle footing!
	for rz: int in [51, 61, 71, 81, 88]:
		st.fill_box_g(Vector3i(52, 28, rz), Vector3i(105, 29, rz + 1), &"doak", 0)

	# 4. Blazing Pitch-Soaked Oak Brushwood Props & Copper-Banded 75/15/10 Petard Kegs in Blast Chamber!
	#    Packed right under the castle curtain foundation (x=60..98, z=54..82)
	for bx in range(62, 92, 6):
		st.fill_box_g(Vector3i(bx, 4, 54), Vector3i(bx + 3, 14, 62), &"char_wood", 0)
		st.fill_box_g(Vector3i(bx + 1, 5, 56), Vector3i(bx + 2, 16, 61), &"ember_glow", 0)
		st.fill_box_g(Vector3i(bx + 1, 10, 57), Vector3i(bx + 2, 20, 60), &"flame_core", 0)
	# Glowing ember heap & charred timber crisply illuminating the subterranean cutaway!
	st.fill_box_g(Vector3i(61, 4, 62), Vector3i(93, 6, 68), &"ember_glow", 0)
	st.fill_box_g(Vector3i(66, 7, 63), Vector3i(88, 9, 66), &"flame_core", 0)

	# 5 Copper-Banded Black-Powder Petard Kegs packed beside the blazing props!
	_stamp_powder_keg_upright(st, 66, 4, 76, &"copper", true)
	_stamp_powder_keg_upright(st, 77, 4, 75, &"brass", true)
	_stamp_powder_keg_upright(st, 88, 4, 76, &"copper", true)
	_stamp_powder_keg_upright(st, 97, 4, 68, &"brass", true)
	_stamp_powder_keg_upright(st, 97, 4, 56, &"copper", true)
	# Black powder train & burning slow-match fuse coiled from kegs down the sapper drift!
	st.line6_g(Vector3i(66, 4, 81), Vector3i(36, 4, 82), &"hemp_rope", 0)
	st.fill_box_g(Vector3i(34, 4, 81), Vector3i(36, 5, 83), &"ember_glow", 0)
	st.put_g(35, 6, 82, &"flame_core", 0)

	# Left Entry Drift: Wooden Sapper Wheelbarrow of excavated rubble & grounded Brass Safety Lantern!
	st.fill_box_g(Vector3i(23, 4, 72), Vector3i(33, 9, 80), &"oak", 0)
	st.fill_box_g(Vector3i(24, 9, 73), Vector3i(32, 11, 79), &"clay_ochre", 0)
	st.fill_box_g(Vector3i(21, 5, 73), Vector3i(23, 6, 74), &"doak", 0)
	st.fill_box_g(Vector3i(21, 5, 78), Vector3i(23, 6, 79), &"doak", 0)
	st.fill_box_g(Vector3i(33, 4, 75), Vector3i(36, 7, 77), &"iron", 0)
	_stamp_safety_lantern_post(st, 42, 4, 64, 15)

	# 5. TOWERING CRENELLATED ASHLAR CASTLE CURTAIN WALL & BASTION DIRECTLY ABOVE THE MINE! (ly = 34..90)
	#    Battered Stone Foundation Plinth (ly = 33..44, x = 44..128, z = 14..78)
	st.fill_masonry_box(Vector3i(44, 33, 14), Vector3i(128, 42, 76), &"dstone")
	#    Main Curtain Wall Body (x = 46..126, ly = 43..76, z = 16..56) — thick ashlar courses!
	st.fill_masonry_box(Vector3i(46, 43, 16), Vector3i(126, 76, 54), &"ashlar")
	#    Projecting Front Bastion Spur directly above the glowing blast chamber (x = 56..94, ly = 43..76, z = 54..72)
	st.fill_masonry_box(Vector3i(56, 43, 54), Vector3i(94, 76, 72), &"ashlar")
	#    Deep Arrow-Slit Embrasures cut into curtain & bastion face
	for sx: int in [64, 84, 108]:
		var sz_f := 72 if sx < 95 else 54
		st.clear_box(Vector3i(sx, 52, sz_f - 4), Vector3i(sx + 2, 66, sz_f))
		st.clear_box(Vector3i(sx - 1, 58, sz_f - 2), Vector3i(sx + 3, 60, sz_f))
	#    Crenellated Battlement Parapet & Merlons along entire curtain + bastion (ly = 77..84)
	st.fill_box_g(Vector3i(46, 77, 16), Vector3i(126, 78, 54), &"limestone")
	st.fill_box_g(Vector3i(56, 77, 54), Vector3i(94, 78, 72), &"limestone")
	for mx in range(46, 125, 10):
		var mz := 69 if (mx >= 56 and mx <= 90) else 51
		st.fill_masonry_box(Vector3i(mx, 79, mz), Vector3i(mini(mx + 5, 126), 84, mz + 3), &"ashlar")
		st.fill_box_g(Vector3i(mx, 85, mz), Vector3i(mini(mx + 5, 126), 85, mz + 3), &"limestone", 0)

	#    Right Corner Watch Turret (x = 104..128, ly = 43..90, z = 14..42) with slate cap & signal brazier!
	st.fill_masonry_box(Vector3i(104, 77, 14), Vector3i(128, 88, 42), &"ashlar")
	for tx in range(104, 127, 8):
		st.fill_box_g(Vector3i(tx, 89, 39), Vector3i(mini(tx + 4, 128), 92, 42), &"limestone", 0)
	#    Wall-Mounted 100% RoT Castle Garrison Heraldic Banner on the Bastion Face (matte cloth §3.4)!
	_stamp_wall_banner(st, 75, 73, 72, arms, 7, 23)

	#    Left Surface Glacis: Dry Ditch Timber Chevaux-de-Frise Stakes & Sapper Gabion Basket Entry Hood!
	for stx in range(10, 42, 6):
		st.line6_g(Vector3i(stx, 35, 62), Vector3i(stx - 3, 45, 70), &"oak", 0)
		st.put_g(stx - 3, 46, 70, &"steel", 0)
	st.fill_box_g(Vector3i(8, 35, 30), Vector3i(38, 43, 50), &"plank")
	st.fill_box_g(Vector3i(12, 36, 36), Vector3i(34, 41, 50), &"char_wood")
	st.fill_box_g(Vector3i(6, 44, 28), Vector3i(40, 45, 52), &"earth_soil")

	# Warm subterranean firelight inside the blast chamber + daylight above the castle battlements!
	st.add_light(Vector3(st.wp(76, 16, 70)), &"FIRE", 4.6, 26.0)
	st.add_light(Vector3(st.wp(46, 16, 68)), &"FIRE", 2.2, 16.0)
	st.add_light(Vector3(st.wp(75, 86, 80)), &"DAYLIGHT", 1.8, 28.0)

	st.anchors["blast_chamber"] = st.wp(76, 6, 68)
	st.anchors["curtain_bastion"] = st.wp(75, 78, 64)
	st.anchors["banner"] = st.wp(75, 62, 74)
	st.door_world_pos = st.wp(34, 4, 94)


# ==============================================================================
# DIORAMA 2: `gatehouse_murder_hole_and_oil_cauldron` (132 x 94 x 118)
# Fortified Stone Barbican Gatehouse with twin machicolated towers, raised iron
# portcullis, vaulted murder-hole gallery, blazing brick hearth & bubbling 220°C
# iron boiling-oil cauldron pouring molten pitch down onto an armored ram!
# ==============================================================================

static func _build_gatehouse_murder_hole_and_oil_cauldron(st: _FortBuildState) -> void:
	st.fill_ground_pad(&"cobble", &"drock")
	var arms: Dictionary = st.plan["arms"]

	# 1. Cobblestone Barbican Causeway & Flanking Stone Apron (ly = 0..2)
	st.fill_box_g(Vector3i(4, 0, 6), Vector3i(127, 2, 112), &"cobble")
	for lz in range(8, 110, 6):
		st.fill_box_g(Vector3i(42, 2, lz), Vector3i(90, 2, lz + 1), &"dstone", 0)

	# 2. Twin Massive Flanking Ashlar Barbican Drum/Square Towers (Left x=8..42, Right x=90..124, z=16..74, ly=3..86)
	st.fill_masonry_box(Vector3i(8, 3, 16), Vector3i(42, 82, 74), &"ashlar")
	st.fill_masonry_box(Vector3i(90, 3, 16), Vector3i(124, 82, 74), &"ashlar")
	# Heavy Battered Plinths at Tower Bases
	st.fill_masonry_box(Vector3i(6, 3, 14), Vector3i(44, 14, 76), &"dstone")
	st.fill_masonry_box(Vector3i(88, 3, 14), Vector3i(126, 14, 76), &"dstone")
	# Corbelled Overhanging Machicolations & Crenellated Battlements on Both Towers (ly=82..91)
	for tx0: int in [6, 88]:
		st.fill_box_g(Vector3i(tx0, 81, 14), Vector3i(tx0 + 38, 84, 76), &"limestone")
		for cx in range(tx0, tx0 + 36, 9):
			st.fill_masonry_box(Vector3i(cx, 85, 72), Vector3i(mini(cx + 5, tx0 + 38), 90, 76), &"ashlar")
			st.fill_box_g(Vector3i(cx, 91, 72), Vector3i(mini(cx + 5, tx0 + 38), 91, 76), &"limestone", 0)
			st.fill_masonry_box(Vector3i(cx, 85, 14), Vector3i(mini(cx + 5, tx0 + 38), 90, 18), &"ashlar")
	# Cruciform Arrow-Slits on Both Flanking Towers
	for ax: int in [24, 106]:
		st.clear_box(Vector3i(ax, 30, 70), Vector3i(ax + 2, 46, 75))
		st.clear_box(Vector3i(ax - 2, 37, 72), Vector3i(ax + 4, 39, 75))
		st.clear_box(Vector3i(ax, 58, 70), Vector3i(ax + 2, 72, 75))

	# 3. Central Gatehouse Archway, Back Curtain Wall & Upper Vaulted Murder-Hole Gallery!
	#    Back stone wall of murder-hole chamber (x=42..90, ly=38..84, z=16..24)
	st.fill_masonry_box(Vector3i(42, 38, 16), Vector3i(90, 82, 24), &"ashlar")
	st.fill_box_g(Vector3i(42, 82, 16), Vector3i(90, 86, 26), &"limestone")
	#    Arched Front Gateway Spandrel Frame (ly=26..39, z=66..74) with pointed medieval arch opening!
	for ly in range(26, 40):
		for lx in range(42, 91):
			var dx := absi(lx - 66)
			var arch_h := 35 - (dx * dx) / 36
			if ly >= arch_h:
				st.put_ashlar(lx, ly, 70, &"ashlar")
				st.put_ashlar(lx, ly, 71, &"ashlar")
				st.put_ashlar(lx, ly, 72, &"limestone")
				st.put_ashlar(lx, ly, 73, &"ashlar")
				st.put_ashlar(lx, ly, 74, &"ashlar")

	#    Thick Vaulted Murder-Hole Gallery Floor (x=42..90, ly=38..41, z=24..72)
	st.fill_box_g(Vector3i(42, 38, 24), Vector3i(90, 41, 72), &"dstone")
	st.fill_box_g(Vector3i(43, 41, 25), Vector3i(89, 41, 70), &"limestone")
	#    CUT TWO STONE MURDER-HOLE CHUTES straight through the gallery floor! (x=61..71, z=48..58)
	st.clear_box(Vector3i(61, 38, 48), Vector3i(71, 41, 58))
	#    Raised Stone Murder-Hole Kerb Collar framing the drop chute
	st.fill_box_g(Vector3i(59, 42, 46), Vector3i(73, 43, 47), &"ashlar", 0)
	st.fill_box_g(Vector3i(59, 42, 59), Vector3i(73, 43, 60), &"ashlar", 0)
	st.fill_box_g(Vector3i(59, 42, 46), Vector3i(60, 43, 60), &"ashlar", 0)
	st.fill_box_g(Vector3i(72, 42, 46), Vector3i(73, 43, 60), &"ashlar", 0)

	# 4. HEAVY RAISED IRON-SPIKED PORTCULLIS GRILLE recessed at z=67 (ly=16..39, 6-connected to arch & side towers!)
	for px in range(44, 89, 6):
		st.fill_box_g(Vector3i(px, 16, 67), Vector3i(px + 1, 39, 68), &"iron", 0)
		st.fill_box_g(Vector3i(px, 13, 67), Vector3i(px + 1, 15, 68), &"steel", 0)   # Sharp lower portcullis spikes!
	for py: int in [19, 25, 31, 36]:
		st.fill_box_g(Vector3i(42, py, 67), Vector3i(90, py + 1, 68), &"iron", 1)

	# 5. ARMORED SIEGE BATTERING RAM advancing directly under the murder-hole! (x=55..77, ly=3..18, z=44..104)
	#    4 Heavy iron-rimmed wheels grounded at ly=3..8
	for wx: int in [56, 76]:
		for wz: int in [58, 92]:
			st.fill_box_g(Vector3i(wx - 1, 3, wz - 3), Vector3i(wx + 1, 8, wz + 3), &"doak", 0)
			st.fill_box_g(Vector3i(wx - 1, 3, wz - 1), Vector3i(wx + 1, 3, wz + 1), &"iron", 0)
			st.fill_box_g(Vector3i(wx - 1, 5, wz), Vector3i(wx + 1, 6, wz), &"iron", 1)
	#    Massive Oak Ram Beam with Iron Ram-Head Nose (z=42..100, ly=7..11) + Iron Sling Chains & Cross-Axles!
	st.fill_box_g(Vector3i(63, 7, 46), Vector3i(69, 11, 100), &"oak", 0)
	st.fill_box_g(Vector3i(62, 6, 40), Vector3i(70, 12, 46), &"iron", 0)
	st.fill_box_g(Vector3i(64, 7, 38), Vector3i(68, 11, 39), &"steel", 0)
	#    Heavy Iron Wheel Axles & Vertical Iron Sling Chains suspending the ram beam from the penthouse ridge!
	for az: int in [58, 92]:
		st.fill_box_g(Vector3i(56, 5, az), Vector3i(76, 6, az + 1), &"iron", 0)
		st.fill_box_g(Vector3i(65, 11, az), Vector3i(67, 20, az + 1), &"iron", 1)
	#    Pitched Armored Penthouse Roof over the ram (ly=9..20, z=48..98)
	for ry in range(0, 10):
		st.fill_box_g(Vector3i(55 + ry, 10 + ry, 48), Vector3i(57 + ry, 10 + ry, 98), &"hide_roof", 0)
		st.fill_box_g(Vector3i(75 - ry, 10 + ry, 48), Vector3i(77 - ry, 10 + ry, 98), &"hide_roof", 0)
	st.fill_box_g(Vector3i(64, 20, 48), Vector3i(68, 21, 98), &"doak", 0)
	#    Vertical oak chassis posts anchoring roof cleanly to wheels
	for sx: int in [56, 76]:
		for sz: int in [56, 74, 92]:
			st.fill_box_g(Vector3i(sx, 8, sz), Vector3i(sx + 1, 13, sz + 1), &"doak", 0)

	# 6. BLAZING BRICK BRAZIER HEARTH & BUBBLING 220°C IRON BOILING-OIL CAULDRON (Upper Gallery ly=42..64!)
	#    Brick Brazier Pedestal right behind murder-hole (x=55..77, z=27..45, ly=42..50)
	st.fill_box_g(Vector3i(56, 42, 28), Vector3i(76, 49, 44), &"firebrick")
	st.clear_box(Vector3i(60, 44, 34), Vector3i(72, 48, 44))
	#    Roaring Bright Hearth Coals & Flames directly underneath the cauldron belly!
	st.fill_box_g(Vector3i(59, 44, 32), Vector3i(73, 47, 43), &"ember_glow", 0)
	st.fill_box_g(Vector3i(61, 46, 34), Vector3i(71, 49, 42), &"flame_core", 0)

	#    Massive Black-Iron Boiling-Oil Cauldron (cx=66, cz=36, ly=49..62, radius=9!)
	for dy in range(0, 13):
		var rad := 7 if dy <= 2 else (9 if dy <= 10 else 10)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rad * rad + 2:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				if dy <= 1 or edge:
					st.put_g(66 + dx, 49 + dy, 36 + dz, &"iron", (dx + dy) & 1)
				elif dy >= 10 and dy <= 11:
					# Bubbling 220°C Glowing Molten Pitch & Scalding Oil Surface!
					var hot := ((dx * dx + dz * dz) <= 32) or (((dx + dz) & 1) == 0)
					st.put_g(66 + dx, 49 + dy, 36 + dz, &"oil_hot" if hot else &"pitch_tar", (dx + dz) & 1)
				elif dy < 10:
					st.put_g(66 + dx, 49 + dy, 36 + dz, &"pitch_tar", 0)
	#    Heavy Iron Pouring Ladle-Chute tilted over the murder-hole pouring a LIVE SCALDING STREAM down onto the ram!
	st.fill_box_g(Vector3i(63, 54, 44), Vector3i(69, 57, 52), &"iron", 0)
	st.fill_box_g(Vector3i(64, 56, 42), Vector3i(68, 59, 53), &"oil_hot", 0)
	#    Continuous 6-connected Vertical Molten Pitch Cascade falling through the murder-hole straight onto the ram roof (ly=20..56)!
	st.fill_box_g(Vector3i(65, 21, 51), Vector3i(67, 56, 53), &"oil_hot", 0)
	#    Fiery Scalding Splash Pool spreading across the battering-ram roof (ly=20..22, z=49..58)!
	st.fill_box_g(Vector3i(62, 21, 49), Vector3i(70, 22, 56), &"oil_hot", 0)
	st.fill_box_g(Vector3i(64, 23, 50), Vector3i(68, 24, 54), &"flame_core", 0)

	# 7. Spare Pitch Casks & Steel-Prodded Garrison Crossbow Rack inside the Murder-Hole Gallery!
	_stamp_powder_keg_upright(st, 48, 42, 34, &"iron", false)
	_stamp_powder_keg_upright(st, 48, 42, 48, &"iron", false)
	# Crossbow & Bolt Stand on Right Side (x=78..88, z=28..46, ly=42..58)
	st.fill_box_g(Vector3i(80, 42, 28), Vector3i(87, 43, 46), &"oak", 0)
	st.fill_box_g(Vector3i(80, 44, 28), Vector3i(82, 56, 30), &"doak", 0)
	st.fill_box_g(Vector3i(80, 44, 44), Vector3i(82, 56, 46), &"doak", 0)
	st.fill_box_g(Vector3i(80, 54, 28), Vector3i(82, 56, 46), &"oak", 0)
	for cz_x: int in [33, 39]:
		st.fill_box_g(Vector3i(81, 46, cz_x), Vector3i(86, 47, cz_x + 1), &"oak", 1)     # Crossbow tiller
		st.fill_box_g(Vector3i(85, 44, cz_x - 3), Vector3i(86, 52, cz_x + 4), &"steel", 0) # Steel bow prod!

	# 8. Bold Royal Garrison Heraldic Banner mounted on Left Barbican Tower (100% RoT, matte §3.4)!
	_stamp_wall_banner(st, 25, 76, 74, arms, 7, 24)
	_stamp_wall_banner(st, 107, 76, 74, st.plan["arms_ordnance"], 7, 24)

	# Dramatic blazing cauldron hearth & boiling-oil cascade lights!
	st.add_light(Vector3(st.wp(66, 55, 48)), &"FIRE", 4.8, 26.0)
	st.add_light(Vector3(st.wp(66, 28, 56)), &"FIRE", 3.6, 22.0)
	st.add_light(Vector3(st.wp(66, 86, 86)), &"DAYLIGHT", 2.0, 30.0)

	st.anchors["oil_cauldron"] = st.wp(66, 60, 36)
	st.anchors["murder_hole"] = st.wp(66, 40, 53)
	st.anchors["battering_ram"] = st.wp(66, 12, 68)
	st.door_world_pos = st.wp(66, 3, 108)


# ==============================================================================
# DIORAMA 3: `acoustic_counter_tunnel_listening_vault` (128 x 86 x 116)
# Stone subterranean counter-mine chamber featuring a polished Bronze Acoustic
# Water-Bowl & Parchment Pea-Drum on a limestone slab, braced counter-tunnel
# breach-door, twin leather Sulfur Smoke-Bellows with glowing charcoal pot &
# brass wire-gauze Miner's Safety Lantern!
# ==============================================================================

static func _build_acoustic_counter_tunnel_listening_vault(st: _FortBuildState) -> void:
	st.fill_ground_pad(&"drock", &"drock")
	var arms: Dictionary = st.plan["arms_sapper"]

	# 1. Subterranean Dark Basalt & Dressed-Stone Vault Enclosure (Front Cutaway at z >= 86)
	#    Thick stone flagstone floor (ly = 0..3)
	st.fill_box_g(Vector3i(4, 0, 8), Vector3i(123, 3, 106), &"dstone")
	st.fill_box_g(Vector3i(12, 3, 16), Vector3i(115, 3, 98), &"cobble")

	#    Heavy Back Stone Wall (z = 10..20), Left Bedrock Wall (x = 4..14), Right Counter-Mine Earth Face (x = 112..124)
	st.fill_masonry_box(Vector3i(4, 4, 10), Vector3i(123, 72, 20), &"dstone")
	st.fill_masonry_box(Vector3i(4, 4, 20), Vector3i(14, 72, 92), &"strata_shale")
	st.fill_masonry_box(Vector3i(112, 4, 20), Vector3i(123, 72, 92), &"earth_soil")
	#    Ribbed Stone Barrel-Vault Arches curving cleanly over the back half (z = 10..52, ly = 54..80)!
	for lz in range(10, 54):
		var is_rib := (lz == 18 or lz == 34 or lz == 50)
		for lx in range(4, 124):
			var dx := absi(lx - 64)
			var arch_y := 74 - (dx * dx) / 145
			var y_top := 80 if is_rib else 78
			for ly in range(maxi(48, arch_y), y_top + 1):
				st.put_g(lx, ly, lz, &"ashlar" if is_rib else &"dstone", (lx + ly) & 3)

	# 2. CENTERPIECE: Carved Limestone Acoustic Listening Slab (x = 44..84, ly = 4..18, z = 42..72)
	st.fill_masonry_box(Vector3i(46, 4, 44), Vector3i(82, 15, 70), &"ashlar")
	st.fill_box_g(Vector3i(44, 16, 42), Vector3i(84, 18, 72), &"limestone")

	#    A. Polished BRONZE ACOUSTIC WATER-BOWL with Crisp Concentric Acoustic Ripples! (cx = 55, cz = 57, ly = 19..28)
	st.fill_box_g(Vector3i(52, 19, 54), Vector3i(58, 21, 60), &"bronze_bright", 0)  # Flanged pedestal foot
	for dy in range(0, 7):
		var rad := 5 + dy / 2
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rad * rad + 2:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				if dy <= 1 or edge:
					var g: StringName = &"brass" if dy == 6 else &"bronze_bright"
					st.put_g(55 + dx, 22 + dy, 57 + dz, g, (dx + dz) & 1)
				elif dy == 5:
					# Deep azure listening water with bright concentric acoustic vibration ripple rings!
					var ring := (d2 <= 2) or (d2 >= 14 and d2 <= 22) or (d2 >= 38 and d2 <= 48)
					st.put_g(55 + dx, 22 + dy, 57 + dz, &"water_ripple" if ring else &"water_deep", 0)
				elif dy < 5:
					st.put_g(55 + dx, 22 + dy, 57 + dz, &"water_deep", 0)

	#    B. Taut PARCHMENT PEA-DRUM with Golden Bouncing Dried Peas! (cx = 74, cz = 57, ly = 19..29)
	for dy in range(0, 9):
		var rad := 6
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d2 := dx * dx + dz * dz
				if d2 > rad * rad + 1:
					continue
				var edge := d2 >= (rad - 1) * (rad - 1)
				if dy == 8:
					# Taut pale parchment drumhead (§3.4 matte cloth!)
					st.put_g(74 + dx, 19 + dy, 57 + dz, &"brass" if edge else &"vellum_drum", 0)
				elif edge:
					var is_cord := (dy == 1 or dy == 7 or ((dx + dz) % 3 == 0))
					st.put_g(74 + dx, 19 + dy, 57 + dz, &"hemp_rope" if is_cord else &"oak", 0)
				else:
					st.put_g(74 + dx, 19 + dy, 57 + dz, &"doak", 0)
	#    Crisp Golden Dried Peas resting/vibrating right on the taut parchment drumhead (6-connected at ly=28)!
	for pp: Vector2i in [Vector2i(72, 55), Vector2i(75, 56), Vector2i(74, 59), Vector2i(77, 58), Vector2i(71, 58), Vector2i(76, 54)]:
		st.put_g(pp.x, 28, pp.y, &"pea_gold", 0)
		st.put_g(pp.x + 1, 28, pp.y, &"pea_gold", 1)

	# 3. LEFT BAY: TWIN LEATHER & OAK SULFUR SMOKE-BELLOWS + GLOWING BRIMSTONE CHARCOAL POT! (x = 16..42, z = 34..84)
	#    Sturdy Oak Bellows Pumping Stand (x = 18..36, z = 54..82, ly = 4..26)
	st.fill_box_g(Vector3i(18, 4, 56), Vector3i(21, 22, 59), &"doak", 0)
	st.fill_box_g(Vector3i(33, 4, 56), Vector3i(36, 22, 59), &"doak", 0)
	st.fill_box_g(Vector3i(18, 4, 78), Vector3i(21, 22, 81), &"doak", 0)
	st.fill_box_g(Vector3i(33, 4, 78), Vector3i(36, 22, 81), &"doak", 0)
	st.fill_box_g(Vector3i(18, 14, 56), Vector3i(36, 16, 81), &"oak", 0)
	#    Twin Pleated Leather Accordion Bellows Chambers angled toward the smoke-pot!
	for bz_off: int in [58, 70]:
		st.fill_box_g(Vector3i(20, 17, bz_off), Vector3i(34, 24, bz_off + 9), &"leather_brown")
		st.fill_box_g(Vector3i(19, 25, bz_off), Vector3i(35, 26, bz_off + 9), &"oak", 0)   # Upper hinged paddle
		st.fill_box_g(Vector3i(35, 19, bz_off + 3), Vector3i(40, 21, bz_off + 6), &"brass", 0) # Brass blast nozzle!
		# Diagonal oak pump handle rising from rear of bellows
		st.line6_g(Vector3i(21, 26, bz_off + 4), Vector3i(17, 36, bz_off + 4), &"oak", 1)
	#    Glowing Iron Sulfur-Brimstone Smoke-Pot (x = 22..38, z = 28..46, ly = 4..24) connected to bellows!
	st.fill_box_g(Vector3i(22, 4, 28), Vector3i(38, 16, 44), &"iron", 0)
	st.fill_box_g(Vector3i(24, 15, 30), Vector3i(36, 18, 42), &"ember_glow", 0)
	st.fill_box_g(Vector3i(26, 18, 32), Vector3i(34, 21, 40), &"sulfur_yellow", 0)   # Bright yellow brimstone sulfur chunks!
	st.fill_box_g(Vector3i(28, 21, 34), Vector3i(32, 23, 38), &"flame_core", 0)
	#    Iron Smoke-Capture Hood & Overhead Duct piping sulfur smoke toward the Counter-Tunnel Breach-Door!
	st.fill_box_g(Vector3i(24, 17, 28), Vector3i(26, 36, 30), &"iron", 1)
	st.fill_box_g(Vector3i(34, 17, 28), Vector3i(36, 36, 30), &"iron", 1)
	st.fill_box_g(Vector3i(23, 35, 27), Vector3i(37, 39, 43), &"iron", 0)
	st.fill_box_g(Vector3i(28, 38, 24), Vector3i(98, 42, 28), &"iron", 1)  # Horizontal iron smoke-bellows duct!
	#    Puffing sulfur-yellow smoke plume rising from the pot into the hood (6-connected!)
	st.fill_box_g(Vector3i(27, 23, 33), Vector3i(33, 35, 39), &"smoke_sulfur", 0)

	# 4. RIGHT BAY: BRACED COUNTER-TUNNEL BREACH-DOOR INTO ENEMY SAPPER SHAFT! (x = 94..112, ly = 4..48, z = 34..78)
	st.fill_box_g(Vector3i(96, 4, 34), Vector3i(112, 48, 38), &"doak", 0)
	st.fill_box_g(Vector3i(96, 4, 74), Vector3i(112, 48, 78), &"doak", 0)
	st.fill_box_g(Vector3i(96, 44, 34), Vector3i(112, 48, 78), &"doak", 0)
	#    Heavy Iron-Strapped Oak Breach Door & Cross-Braces
	st.fill_box_g(Vector3i(104, 4, 38), Vector3i(108, 44, 74), &"oak")
	for by: int in [12, 24, 36]:
		st.fill_box_g(Vector3i(102, by, 38), Vector3i(105, by + 2, 74), &"iron", 0)
	#    Heavy Diagonal Timber Buttress Struts holding the breach door against enemy breakthrough!
	st.line6_g(Vector3i(88, 4, 46), Vector3i(103, 28, 46), &"doak", 0)
	st.line6_g(Vector3i(88, 4, 66), Vector3i(103, 28, 66), &"doak", 0)
	#    Iron Smoke-Injection Nozzle Port punching through the breach-door at ly=30..34
	st.fill_box_g(Vector3i(96, 30, 52), Vector3i(109, 34, 60), &"iron", 0)
	st.fill_box_g(Vector3i(96, 34, 24), Vector3i(100, 42, 56), &"iron", 1)  # Connects smoke duct to breach nozzle!

	# 5. Grounded Brass Wire-Gauze Miner's Safety Lantern + Counter-Mine Banner on Back Vault Wall!
	_stamp_safety_lantern_post(st, 38, 4, 82, 22)
	_stamp_wall_banner(st, 64, 58, 20, arms, 7, 23)

	st.add_light(Vector3(st.wp(30, 26, 38)), &"FIRE", 3.8, 24.0)
	st.add_light(Vector3(st.wp(44, 24, 82)), &"FIRE", 2.8, 20.0)
	st.add_light(Vector3(st.wp(64, 38, 62)), &"DAYLIGHT", 2.2, 26.0)

	st.anchors["water_bowl"] = st.wp(55, 28, 57)
	st.anchors["pea_drum"] = st.wp(74, 28, 57)
	st.anchors["smoke_bellows"] = st.wp(28, 24, 66)
	st.door_world_pos = st.wp(64, 4, 104)


# ==============================================================================
# DIORAMA 4: `royal_saltpeter_and_petard_magazine` (132 x 88 x 118)
# Thick-walled arched stone vaulted Ordnance Powder Magazine with copper-studded
# spark-proof oak doors, tiered racks of brass-hooped 75/15/10 black-powder kegs,
# bronze-bell petards on oak madrier boards, nitre saltpeter troughs & Royal
# Master-of-Ordnance Charter banner!
# ==============================================================================

static func _build_royal_saltpeter_and_petard_magazine(st: _FortBuildState) -> void:
	st.fill_ground_pad(&"cobble", &"drock")
	var arms_ord: Dictionary = st.plan["arms_ordnance"]

	# 1. Thick Blast-Proof Dressed-Ashlar Stone Magazine Plinth & Flagstone Floor (ly = 0..3)
	st.fill_box_g(Vector3i(4, 0, 8), Vector3i(127, 3, 110), &"dstone")
	for lz in range(14, 102):
		for lx in range(10, 122):
			var chk := ((lx / 5 + lz / 5) % 2 == 0)
			st.put_g(lx, 3, lz, &"ashlar" if chk else &"dstone", (lx + lz) & 1)

	# 2. Massive Blast-Proof Stone Magazine Walls (10 voxels thick!) & Ribbed Stone Barrel Vault!
	#    Back Blast Wall (z=10..20), Left Blast Wall (x=6..16), Right Low Cutaway Buttress Wall (x=116..126)
	st.fill_masonry_box(Vector3i(6, 4, 10), Vector3i(125, 76, 20), &"ashlar")
	st.fill_masonry_box(Vector3i(6, 4, 20), Vector3i(16, 72, 92), &"ashlar")
	st.fill_masonry_box(Vector3i(116, 4, 20), Vector3i(125, 38, 92), &"ashlar")
	#    External Stepped Blast Buttresses along Left & Back Walls
	for bz: int in [26, 54, 82]:
		st.fill_masonry_box(Vector3i(2, 4, bz), Vector3i(6, 44, bz + 8), &"dstone")
	#    Arched Ribbed Stone Barrel-Vault Ceiling over Back Half (z=10..56, ly=56..86)
	for lz in range(10, 56):
		var is_rib := (lz == 20 or lz == 36 or lz == 52)
		for lx in range(6, 126):
			if lx > 116 and lz > 24:
				continue
			var dx := absi(lx - 64)
			var vault_y := 78 - (dx * dx) / 145
			var y_top := 85 if is_rib else 82
			for ly in range(maxi(52, vault_y), y_top + 1):
				st.put_g(lx, ly, lz, &"limestone" if is_rib else &"ashlar", (lx + ly) & 3)
	#    Slate Roof Parapet Crest
	st.fill_box_g(Vector3i(6, 83, 10), Vector3i(124, 86, 22), &"roof_slate")

	# 3. FRONT-LEFT SPARK-PROOF COPPER-STUDDED OAK MAGAZINE DOORS! (x = 14..48, ly = 4..44, z = 84..94)
	#    Thick Arched Stone Doorway Surround
	st.fill_masonry_box(Vector3i(10, 4, 82), Vector3i(52, 48, 92), &"ashlar")
	st.clear_box(Vector3i(18, 4, 82), Vector3i(44, 38, 92))
	#    Thick Double Dark-Oak Magazine Doors recessed at z=86..89 — gleaming NON-SPARKING COPPER studs & straps!
	st.fill_box_g(Vector3i(18, 4, 86), Vector3i(44, 38, 89), &"doak")
	st.fill_box_g(Vector3i(30, 4, 88), Vector3i(32, 38, 90), &"oak", 0)   # Center meeting stile
	for hy: int in [10, 21, 32]:
		st.fill_box_g(Vector3i(18, hy, 89), Vector3i(29, hy + 2, 90), &"copper", 0)
		st.fill_box_g(Vector3i(33, hy, 89), Vector3i(44, hy + 2, 90), &"copper", 0)
	#    Grid of gleaming Copper Spark-Proof Rivet Studs across both doors!
	for sx in range(20, 43, 4):
		for sy in range(7, 36, 5):
			if absi(sx - 31) > 1:
				st.put_g(sx, sy, 90, &"copper", 1)
	#    Brass Royal Padlock & Escutcheon Plate at center
	st.fill_box_g(Vector3i(29, 17, 90), Vector3i(33, 21, 91), &"brass", 0)

	# 4. LEFT INTERIOR BAY: TWO-TIER OAK CRADLE RACKS OF BRASS-HOOPED 75/15/10 BLACK-POWDER KEGS! (x=18..54, z=24..72)
	#    Heavy Grounded Oak Rack Uprights & Two Deck Shelves (ly=4..36)
	for rx: int in [19, 36, 52]:
		for rz: int in [26, 46, 66]:
			st.fill_box_g(Vector3i(rx, 4, rz), Vector3i(rx + 2, 38, rz + 2), &"doak", 0)
	st.fill_box_g(Vector3i(19, 4, 26), Vector3i(54, 6, 68), &"oak", 0)
	st.fill_box_g(Vector3i(19, 20, 26), Vector3i(54, 22, 68), &"oak", 0)
	#    8 Horizontal Brass-Hooped 75/15/10 Black-Powder Kegs across Lower & Upper Cradle Tiers!
	for kx: int in [28, 44]:
		for kz: int in [28, 50]:
			_stamp_powder_keg_horizontal_z(st, kx, 7, kz, 14, &"brass")
			_stamp_powder_keg_horizontal_z(st, kx, 23, kz, 14, &"copper")

	# 5. CENTER-RIGHT BAY: BRONZE-BELL PETARDS ON OAK MADRIER FIRING BOARDS & COPPER BALANCE SCALE! (x=58..92, z=44..94)
	#    Heavy Oak Ordnance Assembly Table (x=60..90, ly=4..16, z=46..68)
	st.fill_box_g(Vector3i(61, 4, 47), Vector3i(64, 14, 50), &"doak", 0)
	st.fill_box_g(Vector3i(86, 4, 47), Vector3i(89, 14, 50), &"doak", 0)
	st.fill_box_g(Vector3i(61, 4, 64), Vector3i(64, 14, 67), &"doak", 0)
	st.fill_box_g(Vector3i(86, 4, 64), Vector3i(89, 14, 67), &"doak", 0)
	st.fill_box_g(Vector3i(59, 15, 45), Vector3i(91, 16, 69), &"plank")
	#    Two Bronze-Bell Petards bolted onto Copper-Strapped Oak Madrier Boards on the bench + 1 large floor petard!
	_stamp_bronze_petard(st, 68, 17, 57)
	_stamp_bronze_petard(st, 83, 17, 57)
	_stamp_bronze_petard(st, 74, 4, 84)
	#    Copper Powder-Weighing Balance Scale on bench front-left (x=61..67, z=62..67)
	st.fill_box_g(Vector3i(63, 17, 65), Vector3i(64, 24, 65), &"brass", 0)
	st.fill_box_g(Vector3i(60, 24, 65), Vector3i(67, 24, 65), &"brass", 1)
	st.fill_box_g(Vector3i(60, 21, 64), Vector3i(61, 23, 66), &"copper", 0)
	st.fill_box_g(Vector3i(66, 21, 64), Vector3i(67, 23, 66), &"copper", 0)

	# 6. FAR-RIGHT BAY: STEPPED NITRE SALTPETER CRYSTALLIZING TROUGHS + YELLOW SULFUR + BLACK CHARCOAL (75/15/10!)
	#    Upper & Lower Stepped Oak Crystallizing Troughs brimming with glistening white Saltpeter crystals (x=94..114, z=24..56)
	st.fill_box_g(Vector3i(94, 4, 24), Vector3i(114, 14, 54), &"oak")
	st.fill_box_g(Vector3i(96, 12, 26), Vector3i(112, 16, 52), &"saltpeter_white")
	#    Crystalline saltpeter crystal clusters sprouting crisply along trough rim
	for sx: int in [98, 104, 110]:
		for sz: int in [30, 40, 48]:
			st.fill_box_g(Vector3i(sx, 16, sz), Vector3i(sx + 1, 19, sz + 1), &"saltpeter_white", 3)
	#    Yellow Sicilian Brimstone Sulfur Crate (10%) & Alder Charcoal Bin (15%) right beside the Nitre trough (z=60..92)!
	st.fill_box_g(Vector3i(95, 4, 60), Vector3i(113, 13, 75), &"plank")
	st.fill_box_g(Vector3i(97, 12, 62), Vector3i(111, 16, 73), &"sulfur_yellow")
	st.fill_box_g(Vector3i(95, 4, 79), Vector3i(113, 13, 94), &"doak")
	st.fill_box_g(Vector3i(97, 12, 81), Vector3i(111, 15, 92), &"charcoal_black")

	# 7. ROYAL MASTER-OF-ORDNANCE CHARTER BANNER on Back Vault Wall (100% RoT, matte cloth §3.4!) + Spark-Proof Lanterns!
	_stamp_wall_banner(st, 76, 62, 20, arms_ord, 8, 26)
	_stamp_safety_lantern_post(st, 55, 4, 76, 24)
	_stamp_safety_lantern_post(st, 88, 4, 88, 22)

	st.add_light(Vector3(st.wp(60, 26, 76)), &"FIRE", 3.4, 24.0)
	st.add_light(Vector3(st.wp(92, 26, 86)), &"FIRE", 3.2, 24.0)
	st.add_light(Vector3(st.wp(74, 52, 54)), &"DAYLIGHT", 2.4, 28.0)

	st.anchors["powder_racks"] = st.wp(36, 22, 46)
	st.anchors["petard_bench"] = st.wp(75, 22, 57)
	st.anchors["saltpeter_trough"] = st.wp(104, 18, 40)
	st.door_world_pos = st.wp(31, 4, 94)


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

class _FortBuildState:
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

	func fill_ground_pad(surface_group := &"cobble", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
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
			"palette_audit": FortificationVoxelBuilder.audit_palette(pal),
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
		res["hash"] = FortificationVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
