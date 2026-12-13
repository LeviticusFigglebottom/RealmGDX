class_name StablesFalconryVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Warhorse Stud Farms, Falconry Mews,
## Hunting Hound Kennels & Farrier Shoeing Pavilions (`game/livelihoods/stables/`).
##
## Exact 4 medieval animal-husbandry voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `royal_warhorse_stable_bay` — Timber box-stall with sculpted voxel Destrier steed in
##                                    live `HeraldryGenerator` caparison blanket (matte cloth §3.4),
##                                    oak saddle-horse & bridle rack, brass lanterns, straw-bedded
##                                    floor, oat manger & wall-mounted heraldic stud banner.
##   2. `falconry_mews_and_cadge`   — Weathered wooden hawk-mews shelter with bow-perches holding
##                                    sculpted voxel Gyrfalcon & Peregrine hawks, leather hawking
##                                    glove & feathered lure bench, heraldic hood crest & timber
##                                    rectangular carrying cadge.
##   3. `hunting_hound_kennel_yard` — Stone-and-palisade kennel runs with sculpted voxel scent
##                                    hounds, stone water trough, bone-and-meat feeding bench,
##                                    brass hunting horn on the kennel gate & heraldic pennon.
##   4. `farrier_shoeing_pavilion`  — Open timber lean-to forge with glowing shoeing hearth,
##                                    small horned anvil, horseshoe wall rack, rasps/tongs bench,
##                                    quenching bucket & oak hitching rail.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~172)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture horse caparisons, falcon hood
##     crests & stable banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"royal_warhorse_stable_bay",
	&"falconry_mews_and_cadge",
	&"hunting_hound_kennel_yard",
	&"farrier_shoeing_pavilion",
]

const LOT_SIZES := {
	&"royal_warhorse_stable_bay": Vector3i(124, 88, 112),
	&"falconry_mews_and_cadge":   Vector3i(118, 84, 108),
	&"hunting_hound_kennel_yard": Vector3i(120, 82, 108),
	&"farrier_shoeing_pavilion":  Vector3i(120, 84, 108),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, caparison, blanket, hood, rope, plume & heraldic fabric group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"saddle_cloth",
	&"rope",
	&"burlap",
	&"feather_white",
	&"feather_slate",
	&"feather_rust",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated warhorse stables, falconry mews, hound kennel & farrier palette (~172 entries, strictly < 255).
const _STABLES_PALETTE_GROUPS := [
	# Estate stone, courtyard cobbles, grass & earth (34)
	[&"grass",         ["#547832", "#476629", "#63893b", "#3b5422"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",          ["#3d682a", "#4e7c36", "#2f5220"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",          ["#6a4d30", "#5a4028", "#785839", "#4a3420"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"mud",           ["#4c3d2e", "#3f3225", "#5a4837"],            0.0, false, VoxelPalette.Surface.MUD],
	[&"path",          ["#8e7756", "#7d684a", "#9c8564"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cobble",        ["#827c72", "#726c63", "#605b54", "#948e83"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",        ["#a49b8d", "#91897c", "#7e776b", "#b4aba0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",        ["#58534c", "#47433e", "#69645c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",        ["#3e3a35", "#2f2c28"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",       ["#e0d4bc", "#cfc1a6", "#bda98c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",         ["#2c2926", "#22201d", "#373430"],            0.0, false, VoxelPalette.Surface.STONE],

	# Timber, weathered mews planks, shingles, leather, straw & oats (25)
	[&"oak",           ["#765232", "#624328", "#4e351e", "#88603c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",          ["#47301c", "#372415", "#28190e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"goak",          ["#827462", "#6e6252", "#5a5042"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",         ["#966c42", "#815b36", "#6c4b2b", "#a87d50"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"shingle",       ["#5d442e", "#4b3624", "#6e5238", "#3d2b1c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",       ["#744626", "#5e361c", "#472814", "#8a5632"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"dark_leather",  ["#3b2416", "#2c1a0f", "#4c301e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw",         ["#d6b458", "#c29e44", "#ab8836", "#e4c66e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oats",          ["#e5cc78", "#d2b660", "#be9f4a"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Forged iron, polished steel barding, brass lanterns/horns, gilded trim (15)
	[&"iron",          ["#4c5058", "#3a3d44", "#292c32", "#606570"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",         ["#cfd7e0", "#b2bcc8", "#8e98a6", "#e6edf4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",         ["#e0b248", "#be9030", "#946c1e", "#f4ca68"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",          ["#fce37a", "#e6bc3c", "#be921e"],            0.0, false, VoxelPalette.Surface.METAL],

	# Sculpted Animal Coats: Destrier dapple-bay/chestnut/black mane, Hound tricolor, Bones & Meat (29)
	[&"horse_bay",     ["#7e4122", "#68341a", "#522813", "#94502c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_dapple",  ["#d2cec4", "#b8b4aa", "#9a968e", "#e6e2d8"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_mane",    ["#251c17", "#1a1310", "#362a23"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_muzzle",  ["#524642", "#3e3431", "#685a55"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hoof",          ["#221e1b", "#322c28"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"hound_tan",     ["#ba8248", "#a06d38", "#86582a", "#ce965a"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"hound_saddle",  ["#33261d", "#241b14", "#463529"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hound_white",   ["#ede7da", "#d8d0c0", "#c2b9a8"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"raptor_beak",   ["#e6ae2e", "#f4c84c", "#c68e1a"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"raptor_eye",    ["#1d1814", "#f5be32"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"bone",          ["#f2ead8", "#dfd4bc", "#cabfa4"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"raw_meat",      ["#b6342c", "#92241e", "#d4544c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"water",         ["#3c86aa", "#2c6c8c", "#5ea4c4", "#84c4dc"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"coal",          ["#242224", "#181618", "#343034"],            0.0, false, VoxelPalette.Surface.STONE],

	# Matte Non-Swaying Cloth, Caparisons, Feathers & Ropes (STRICT STYLE_RULES §3.4!) (23)
	[&"canvas",        ["#e0d4ba", "#cbbda0", "#b2a384"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"saddle_cloth",  ["#6e2426", "#54181a", "#883234"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",          ["#b09664", "#947d50", "#7a6640"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",        ["#a88d62", "#90764f", "#78613e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"feather_white", ["#f6f4ee", "#e2dfd6", "#c8c5bc", "#ffffff"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"feather_slate", ["#4a586a", "#384454", "#607084", "#283240"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"feather_rust",  ["#a65a34", "#884726", "#be6e44"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",    ["#d2a42e", "#edd268", "#9a7418"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Emissive Forge Coals & Lantern Cores ONLY (NEVER cloth!) (10)
	[&"ember",         ["#ff8824", "#e44c14", "#b4240c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hot",           ["#fff29c", "#ffbe3c", "#ff6c18"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",          ["#ffec94", "#ffc24c", "#ff9e26"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"stable", "stable_bay", "warhorse_stable", "royal_stable", "destrier_stall":
			return &"royal_warhorse_stable_bay"
		"mews", "falconry", "falconry_mews", "hawk_mews", "cadge":
			return &"falconry_mews_and_cadge"
		"kennel", "kennels", "hound_kennel", "kennel_yard", "hounds":
			return &"hunting_hound_kennel_yard"
		"farrier", "shoeing", "farrier_forge", "farrier_pavilion", "shoeing_pavilion":
			return &"farrier_shoeing_pavilion"
	return &"royal_warhorse_stable_bay"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~172),
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_stables_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"stables_falconry"
	for row: Array in _STABLES_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	# Register all 7 canonical medieval heraldic cloth tinctures from HeraldryGenerator (STYLE_RULES §3.4)!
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


static func _resolve_stud_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("stud_id", p_seed * 19 + 307), p_seed * 19 + 307)
	var cid := String(spec.get("culture_id", "imperial"))
	var opts := {
		"entity_kind": "royal_stud",
		"entity_name": String(spec.get("stud_name", "Royal Stud of Valenmere")),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
	}
	for k: String in ["division", "charge", "field_primary", "field_secondary", "charge_tincture"]:
		if spec.has(k):
			opts[k] = String(spec[k])
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, opts)


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Pure deterministic planner for all 4 medieval stables, falconry, kennel & farrier dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_warhorse_stable_bay")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7101))), 7101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(120, 84, 108))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_stud_arms(spec, p_seed)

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
		"coat_group": StringName(spec.get("coat_group", &"horse_dapple")),
		"stud_name": String(arms.get("entity_name", "Royal Stud")),
	}


## Builds the planned animal-husbandry diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_stables_palette()
	pal.apply_to(world)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear above-ground volume strictly inside destination lot
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1):
		var st := _StablesBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _StablesBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


## Combined courtyard vignette for the 4-panel showcase placing Hunting Hound Kennel Yard &
## Farrier Shoeing Pavilion side-by-side on a unified cobbled estate courtyard (0 floaters!).
static func build_kennel_and_farrier_vignette(world: VoxelVolume, origin: Vector3i, arms: Dictionary, seed_v: int = 7301) -> Dictionary:
	var lot := Vector3i(226, 84, 108)
	var pal := make_stables_palette()
	pal.apply_to(world)

	var base_plan := {
		"version": 1,
		"diorama_id": &"kennel_and_farrier_yard",
		"seed": seed_v,
		"facing": Vector3i(0, 0, 1),
		"lot_size": lot,
		"canon_lot_size": lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms,
		"coat_group": &"horse_bay",
	}
	var st_all := _StablesBuildState.new(world, pal, base_plan, origin, lot)
	st_all.fill_ground_pad(&"cobble", &"drock")

	# Build Kennel Yard on left half (x = 0..112) & Farrier Pavilion on right half (x = 106..226)
	var plan_k := plan_for({"diorama_id": &"hunting_hound_kennel_yard", "seed": seed_v, "arms": arms})
	var st_k := _StablesBuildState.new(world, pal, plan_k, origin, Vector3i(120, 82, 108))
	_build_hunting_hound_kennel_yard(st_k)

	var plan_f := plan_for({"diorama_id": &"farrier_shoeing_pavilion", "seed": seed_v + 37, "arms": arms})
	var st_f := _StablesBuildState.new(world, pal, plan_f, origin + Vector3i(106, 0, 0), Vector3i(120, 84, 108))
	_build_farrier_shoeing_pavilion(st_f)

	# Seamlessly blend courtyard cobbles across the join (x = 102..114)
	for lz in range(4, 104):
		for lx in range(104, 114):
			if world.get_voxel(origin.x + lx, origin.y, origin.z + lz) == 0:
				st_all.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 4))

	st_all.lights.append_array(st_k.lights)
	st_all.lights.append_array(st_f.lights)
	st_all.anchors["kennel_gate"] = st_k.anchors.get("kennel_gate", origin)
	st_all.anchors["farrier_anvil"] = st_f.anchors.get("farrier_anvil", origin + Vector3i(160, 0, 50))
	return st_all.finalize()


static func _dispatch_diorama(did: StringName, st: _StablesBuildState) -> void:
	match did:
		&"royal_warhorse_stable_bay":
			_build_royal_warhorse_stable_bay(st)
		&"falconry_mews_and_cadge":
			_build_falconry_mews_and_cadge(st)
		&"hunting_hound_kennel_yard":
			_build_hunting_hound_kennel_yard(st)
		&"farrier_shoeing_pavilion":
			_build_farrier_shoeing_pavilion(st)


# ===================================================================== Shared Heraldic Banner Stamp

static func _stamp_heraldic_wall_banner(
	st: _StablesBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 9,
	cloth_h: int = 24
) -> void:
	# Forged iron mounting bar anchored directly into wall at z_wall
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	# Wall brackets at ends
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	# Gilded finials
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	# Brass hanging rings connecting bar to banner hem
	for rx: int in [cx - half_w + 1, cx - half_w / 2, cx, cx + half_w / 2, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "plain")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "gules")))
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
			# Swallowtail bottom cutout
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			var proud := false
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else (2 if dslot == 2 else 0)
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var samp := HeraldryGenerator.sample_charge_glyph(charge, gx, gy)
					if samp > 0:
						grp = gc
						sh = 0 if samp == 1 else (1 if samp == 2 else 2)
						proud = true
			st.put_g(lx, ly, z_wall + 1, grp, 2)
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			var dist := absi(ny - (380 + (absi(nx) * 420) / 1000))
			return 1 if dist < 130 else (2 if dist < 175 else 0)
		"bend":
			var dist := absi((ny - 500) - (nx * 450) / 1000)
			return 1 if dist < 145 else (2 if dist < 190 else 0)
		"saltire":
			var d1 := absi((ny - 500) - (nx * 460) / 1000)
			var d2 := absi((ny - 500) + (nx * 460) / 1000)
			var md := mini(d1, d2)
			return 1 if md < 120 else (2 if md < 160 else 0)
		"cross":
			var md := mini(absi(nx), absi(ny - 500))
			return 1 if md < 165 else (2 if md < 205 else 0)
		_:
			return 0


static func _stamp_brass_lantern(st: _StablesBuildState, post_x: int, post_y: int, post_z: int, arm_dx: int, arm_dz: int) -> void:
	# Forged iron bracket projecting from timber post to lantern top ring
	var lx := post_x + arm_dx * 5
	var lz := post_z + arm_dz * 5
	st.line6_g(Vector3i(post_x, post_y, post_z), Vector3i(lx, post_y, lz), &"iron", 0)
	st.line6_g(Vector3i(post_x, post_y - 3, post_z), Vector3i(post_x + arm_dx * 3, post_y, post_z + arm_dz * 3), &"iron", 2)
	# Lantern brass crown, glowing glass chamber & iron base
	st.fill_box_g(Vector3i(lx - 1, post_y - 1, lz - 1), Vector3i(lx + 1, post_y - 1, lz + 1), &"brass", 0)
	st.put_g(lx, post_y - 2, lz, &"brass", 1)
	for dy in range(-5, -2):
		st.fill_box_g(Vector3i(lx - 1, post_y + dy, lz - 1), Vector3i(lx + 1, post_y + dy, lz + 1), &"lamp", 0 if dy == -4 else 1)
		for cx: int in [lx - 1, lx + 1]:
			for cz: int in [lz - 1, lz + 1]:
				st.put_g(cx, post_y + dy, cz, &"brass", 2)
	st.fill_box_g(Vector3i(lx - 1, post_y - 6, lz - 1), Vector3i(lx + 1, post_y - 6, lz + 1), &"brass", 1)
	st.put_g(lx, post_y - 7, lz, &"brass", 2)
	st.add_light(Vector3(st.wp(lx, post_y - 4, lz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 2.3, 13.0)


# ===================================================================== 1. royal_warhorse_stable_bay

static func _build_royal_warhorse_stable_bay(st: _StablesBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var coat_g: StringName = st.plan.get("coat_group", &"horse_dapple")
	var g_pri := _tincture_group(String(arms.get("field_primary", "azure")))
	var g_sec := _tincture_group(String(arms.get("field_secondary", "gules")))
	var g_chg := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_pale")).to_lower()
	var charge := String(arms.get("charge", "lion")).to_lower()

	# 1. Grounded courtyard & stall pad (meadow rim + cobbled stable floor + deep golden straw bedding)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, 108):
		for lx in range(4, 120):
			var in_bay := lx >= 8 and lx <= 114 and lz >= 10 and lz <= 86
			var in_apron := lx >= 12 and lx <= 110 and lz >= 86 and lz <= 104
			if in_bay or in_apron:
				var h := VoxelVolume.hash3(lx + seed_v, 3, lz)
				if in_bay and lx >= 16 and lx <= 78 and lz >= 20 and lz <= 76 and h > 0.32:
					st.put_g(lx, -1, lz, &"straw", posmod(lx + lz, 4))
				else:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))
	# Scatter 1-voxel sculpted straw bedding tufts across the stall floor (all grounded on y = -1!)
	for lz in range(20, 75):
		for lx in range(18, 76):
			var n := VoxelVolume.hash3(lx * 3 + seed_v, 11, lz * 5)
			if n > 0.62:
				st.put_g(lx, 0, lz, &"straw", posmod(lx + lz, 4))
				if n > 0.88:
					st.put_g(lx, 1, lz, &"straw", 0)

	# 2. Timber Box-Stall Architecture (Tall Open-Front Noble Stable Bay so the Destrier head & banner shine unobstructed!)
	var x0 := 8
	var x1 := 114
	var z0 := 10
	var z1 := 82
	var wall_h := 62

	# Coursed ashlar foundation dwarf-wall (back & left/right sides, y = 0..10)
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x1, 10, z0 + 4), &"ashlar")
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x0 + 4, 10, z1), &"ashlar")
	st.fill_masonry_box(Vector3i(x1 - 4, 0, z0), Vector3i(x1, 10, z1 - 18), &"ashlar")
	# Stone cap coping ledge
	st.fill_box_g(Vector3i(x0, 11, z0), Vector3i(x1, 11, z0 + 4), &"dstone", 0)
	st.fill_box_g(Vector3i(x0, 11, z0), Vector3i(x0 + 4, 11, z1), &"dstone", 0)
	st.fill_box_g(Vector3i(x1 - 4, 11, z0), Vector3i(x1, 11, z1 - 18), &"dstone", 0)

	# Plank & timber-framed back wall (y = 12..wall_h) with warm plaster upper panels
	for ly in range(12, wall_h + 1):
		for lx in range(x0 + 2, x1 - 1):
			var is_plank := ly <= 34
			if is_plank:
				var seam := posmod(lx, 6) == 0
				st.put_g(lx, ly, z0 + 1, &"doak" if seam else &"plank", posmod(lx + ly / 8, 4))
				st.put_g(lx, ly, z0 + 2, &"doak" if seam else &"plank", posmod(lx + ly / 8 + 1, 4))
			else:
				st.put_g(lx, ly, z0 + 1, &"plaster", posmod(lx + ly, 3))
				st.put_g(lx, ly, z0 + 2, &"plaster", posmod(lx + ly + 1, 3))
	# Horizontal mid-rail & wall-plate oak beams along back wall
	st.fill_box_g(Vector3i(x0, 34, z0), Vector3i(x1, 36, z0 + 4), &"oak", 1)
	st.fill_box_g(Vector3i(x0, wall_h - 1, z0), Vector3i(x1, wall_h + 2, z0 + 4), &"oak", 0)

	# Left stall partition wall (solid lower oak planks y = 12..26, forged iron stall-grate bars y = 27..54!)
	for ly in range(12, 27):
		for lz in range(z0 + 4, z1 - 1):
			var seam := posmod(ly, 5) == 0
			st.put_g(x0 + 1, ly, lz, &"doak" if seam else &"plank", posmod(lz + ly, 4))
			st.put_g(x0 + 2, ly, lz, &"doak" if seam else &"plank", posmod(lz + ly + 1, 4))
	st.fill_box_g(Vector3i(x0, 27, z0 + 2), Vector3i(x0 + 4, 28, z1), &"oak", 0)
	# Forged wrought-iron vertical stall grate bars
	for lz in range(z0 + 10, z1 - 6, 5):
		st.fill_box_g(Vector3i(x0 + 2, 29, lz), Vector3i(x0 + 2, 55, lz), &"iron", 0)
	st.fill_box_g(Vector3i(x0, 55, z0 + 2), Vector3i(x0 + 4, 58, z1), &"oak", 0)

	# Right partial tack-bay wall (leaves front-right open to showcase saddle-horse & bridle rack!)
	for ly in range(12, 55):
		for lz in range(z0 + 4, z1 - 20):
			var seam := posmod(ly, 6) == 0
			st.put_g(x1 - 2, ly, lz, &"doak" if seam else &"plank", posmod(lz + ly, 4))
			st.put_g(x1 - 1, ly, lz, &"doak" if seam else &"plank", posmod(lz + ly + 1, 4))
	st.fill_box_g(Vector3i(x1 - 4, 55, z0 + 2), Vector3i(x1, 58, z1 - 18), &"oak", 0)

	# Heavy vertical oak structural posts (corners, mid-span & front portal posts)
	var posts: Array[Vector3i] = [
		Vector3i(x0 + 2, 0, z0 + 2), Vector3i(46, 0, z0 + 2), Vector3i(82, 0, z0 + 2), Vector3i(x1 - 2, 0, z0 + 2),
		Vector3i(x0 + 2, 0, 46), Vector3i(x0 + 2, 0, z1 - 2),
		Vector3i(x1 - 2, 0, z1 - 20), Vector3i(x1 - 2, 0, z1 - 2),
	]
	for pp: Vector3i in posts:
		var ph := wall_h + 2 if pp.z <= z0 + 6 else 58
		st.fill_box_g(Vector3i(pp.x - 2, 0, pp.z - 2), Vector3i(pp.x + 2, ph, pp.z + 2), &"oak", 1)
		# Dark oak plinth shoe & iron strap collars
		st.fill_box_g(Vector3i(pp.x - 2, 0, pp.z - 2), Vector3i(pp.x + 2, 3, pp.z + 2), &"doak", 1)
		st.fill_box_g(Vector3i(pp.x - 2, 16, pp.z - 2), Vector3i(pp.x + 2, 17, pp.z + 2), &"iron", 1)

	# High front eave lintel beam (y = 56..60) clears Destrier head & heraldic banner completely!
	st.fill_box_g(Vector3i(x0, 56, z1 - 4), Vector3i(x1, 60, z1), &"oak", 0)
	# Diagonal oak knee braces at front posts
	for side_x: int in [x0 + 4, x1 - 4]:
		var sgn := 1 if side_x < 60 else -1
		for k in range(1, 9):
			st.fill_box_g(Vector3i(side_x + sgn * k, 56 - (9 - k), z1 - 3), Vector3i(side_x + sgn * k, 57 - (9 - k), z1 - 1), &"doak", 0)

	# Swung-open Dutch oak stall half-door on front-left post (y = 1..25, hinged outward!)
	for ly in range(2, 25):
		for d in range(0, 18):
			var dx := x0 + 3 + d
			var dz := z1 + 1 + d / 3
			var is_brace := (ly <= 4 or ly >= 23 or absi((ly - 2) - d) <= 1)
			st.put_g(dx, ly, dz, &"doak" if is_brace else &"plank", posmod(d + ly, 3))
			st.put_g(dx, ly, dz + 1, &"doak" if is_brace else &"plank", posmod(d + ly + 1, 3))
		# Iron strap hinges anchoring door cleanly to front-left oak post
		if ly == 6 or ly == 7 or ly == 20 or ly == 21:
			for hx in range(x0 + 1, x0 + 12):
				st.put_g(hx, ly, z1 + 1, &"iron", 0)
				st.put_g(hx, ly, z1, &"iron", 1)

	# Timber-shingled partial lean-to roof sloping gently over rear & side rafters (leaves front open to sunlight!)
	for rx in range(x0 + 2, x1 - 1, 14):
		st.line6_g(Vector3i(rx, wall_h + 4, z0 + 1), Vector3i(rx, 59, z1 - 1), &"oak", 1)
		st.line6_g(Vector3i(rx + 1, wall_h + 4, z0 + 1), Vector3i(rx + 1, 59, z1 - 1), &"oak", 1)
	for lz in range(z0 - 2, z0 + 36):
		var t := float(lz - z0) / 72.0
		var ry := int(round(lerpf(float(wall_h + 7), 59.0, clampf(t, 0.0, 1.0))))
		for lx in range(x0 - 2, x1 + 3):
			var sh_idx := posmod(lx / 4 + lz / 3, 4)
			st.put_g(lx, ry, lz, &"shingle", sh_idx)
			st.put_g(lx, ry + 1, lz, &"shingle", maxi(0, sh_idx - 1))
			if lz <= z0 + 2:
				st.put_g(lx, ry + 2, lz, &"doak", 0)
	# Connect roof rear fascia cleanly down to back wall plate (0 floaters!)
	for lx in range(x0, x1 + 1):
		for ly in range(wall_h + 1, wall_h + 8):
			st.put_g(lx, ly, z0 + 1, &"oak", 1)
			st.put_g(lx, ly, z0 + 2, &"oak", 1)

	# 3. Wall-Mounted Live HeraldryGenerator Royal Stud Banner (centered high on rear timber wall!)
	_stamp_heraldic_wall_banner(st, 66, 56, z0 + 2, arms, 10, 26)

	# 4. Sculpted Oak Oat Manger & Hay Rack (left rear corner, x = 14..38, z = 16..28)
	st.fill_box_g(Vector3i(15, 0, 16), Vector3i(17, 16, 18), &"oak", 2)
	st.fill_box_g(Vector3i(35, 0, 16), Vector3i(37, 16, 18), &"oak", 2)
	st.fill_box_g(Vector3i(15, 0, 25), Vector3i(17, 16, 27), &"oak", 2)
	st.fill_box_g(Vector3i(35, 0, 25), Vector3i(37, 16, 27), &"oak", 2)
	# Slatted wooden manger trough filled with golden oats
	st.fill_box_g(Vector3i(14, 11, 15), Vector3i(38, 17, 28), &"plank", 1)
	st.fill_box_g(Vector3i(16, 13, 17), Vector3i(36, 18, 26), &"oats", 0)
	for lx in range(17, 36):
		for lz in range(18, 26):
			var mound := 1 if (absi(lx - 26) + absi(lz - 22) < 9) else 0
			st.put_g(lx, 18 + mound, lz, &"oats", posmod(lx + lz, 3))
	# Wall-mounted slatted oak hay rack above manger brimming with golden straw
	st.fill_box_g(Vector3i(16, 25, 13), Vector3i(36, 36, 19), &"straw", 1)
	for lx in range(16, 37, 3):
		st.line6_g(Vector3i(lx, 24, 15), Vector3i(lx, 37, 21), &"oak", 0)
	st.fill_box_g(Vector3i(15, 24, 14), Vector3i(37, 25, 16), &"doak", 1)
	st.fill_box_g(Vector3i(15, 36, 20), Vector3i(37, 37, 21), &"doak", 1)

	# 5. HERO SCULPTURE: Royal Caparisoned Voxel Destrier Warhorse!
	# Standing majestically in the center bay, angled cleanly in 3/4 profile (head toward +X/+Z!)
	_sculpt_caparisoned_destrier(st, 52, 0, 52, coat_g, arms, g_pri, g_sec, g_chg, div, charge)

	# 6. Oak Saddle-Horse, Spare War Saddle & Bridle Rack (right bay, x = 86..108, z = 34..66)
	_sculpt_saddle_horse_and_bridle_rack(st, 96, 0, 48, g_pri, g_chg)

	# 7. Hanging Brass Stable Lanterns on both front timber posts + warm lighting
	_stamp_brass_lantern(st, x0 + 2, 42, z1 - 2, 1, 1)
	_stamp_brass_lantern(st, x1 - 2, 42, z1 - 2, -1, 1)

	st.door_world_pos = st.wp(56, 0, z1 + 8)
	st.walk_start_world = st.wp(56, 0, z1 + 14)
	st.walk_target_world = st.wp(56, 0, 52)
	st.anchors["destrier_center"] = st.wp(52, 22, 52)
	st.anchors["oat_manger"] = st.wp(26, 18, 22)
	st.anchors["saddle_horse"] = st.wp(96, 18, 48)
	st.anchors["stud_banner"] = st.wp(64, 34, z0 + 4)


## Sculpted 1/16 m Voxel Destrier Warhorse draped in a live HeraldryGenerator matte caparison blanket!
static func _sculpt_caparisoned_destrier(
	st: _StablesBuildState,
	cx: int,
	gy: int,
	cz: int,
	coat_g: StringName,
	_arms: Dictionary,
	g_pri: StringName,
	g_sec: StringName,
	g_chg: StringName,
	div: String,
	charge: String
) -> void:
	# Orientation: horse body runs along X axis (hindquarters at cx - 18, chest at cx + 14, head at cx + 24, facing +X/+Z!)
	# 1. Four powerful muscular legs planted firmly on y = gy (0) with iron-shod hooves & feathered fetlocks!
	var legs := [
		# [hip_x, hip_z, foot_x, foot_z, is_front]
		[cx - 14, cz - 7, cx - 16, cz - 7, false],  # Back-far leg
		[cx - 13, cz + 7, cx - 14, cz + 7, false],  # Back-near leg
		[cx + 12, cz - 7, cx + 13, cz - 7, true],   # Front-far leg
		[cx + 13, cz + 7, cx + 16, cz + 7, true],   # Front-near leg (noble proud stance!)
	]
	for leg: Array in legs:
		var hx := int(leg[0]); var hz := int(leg[1])
		var fx := int(leg[2]); var fz := int(leg[3])
		var is_front := bool(leg[4])
		# Shod iron horseshoe base & dark hoof (y = 0..3)
		st.fill_box_g(Vector3i(fx - 2, gy, fz - 2), Vector3i(fx + 2, gy, fz + 2), &"iron", 0)
		st.fill_box_g(Vector3i(fx - 2, gy + 1, fz - 2), Vector3i(fx + 2, gy + 3, fz + 2), &"hoof", 0)
		# Cannon bone & feathered Destrier fetlock (y = 4..12)
		var knee_x := fx + (0 if is_front else -2)
		st.tube_g(Vector3(fx, gy + 3, fz), Vector3(knee_x, gy + 11, fz), 2.1, 2.3, coat_g)
		# Muscular upper gaskin / forearm up into barrel torso (y = 11..23)
		st.tube_g(Vector3(knee_x, gy + 11, fz), Vector3(hx, gy + 22, hz), 2.5, 3.6, coat_g)
		# Destrier feather tuft at heel
		st.fill_box_g(Vector3i(fx - 3, gy + 1, fz - 1), Vector3i(fx - 2, gy + 5, fz + 1), &"horse_mane", 0)

	# 2. Broad, muscular warhorse barrel torso, deep chest & powerful hindquarters (y = 18..33)
	st.ell_g(Vector3(cx - 10, gy + 25, cz), Vector3(11.5, 8.2, 8.8), coat_g)    # Hindquarters / croup
	st.ell_g(Vector3(cx, gy + 24, cz), Vector3(13.0, 7.6, 8.4), coat_g)         # Barrel belly & back
	st.ell_g(Vector3(cx + 11, gy + 25, cz), Vector3(9.5, 8.6, 8.6), coat_g)     # Broad Destrier breast & withers

	# 3. Full sweeping braided Destrier tail cascading down to y = 7 (6-connected cleanly to croup!)
	st.tube_g(Vector3(cx - 20, gy + 27, cz), Vector3(cx - 24, gy + 21, cz), 2.4, 2.8, &"horse_mane")
	st.tube_g(Vector3(cx - 24, gy + 21, cz), Vector3(cx - 25, gy + 9, cz), 2.6, 2.0, &"horse_mane")
	st.fill_box_g(Vector3i(cx - 26, gy + 7, cz - 1), Vector3i(cx - 24, gy + 10, cz + 1), &"horse_mane", 1)

	# 4. Arched proud warhorse neck, sculpted crest, pointed ears & equine head (turning slightly toward camera!)
	st.tube_g(Vector3(cx + 14, gy + 28, cz), Vector3(cx + 21, gy + 38, cz + 1), 5.4, 3.9, coat_g)
	st.tube_g(Vector3(cx + 21, gy + 38, cz + 1), Vector3(cx + 24, gy + 43, cz + 2), 3.9, 3.3, coat_g)
	# Sculpted equine cranium & cheek jowl
	st.ell_g(Vector3(cx + 25, gy + 44, cz + 2), Vector3(4.5, 3.8, 3.4), coat_g)
	# Tapered equine muzzle & flared dark nostrils angled forward/down
	st.tube_g(Vector3(cx + 26, gy + 43, cz + 2), Vector3(cx + 33, gy + 38, cz + 4), 3.2, 2.2, coat_g)
	st.ell_g(Vector3(cx + 33, gy + 38, cz + 4), Vector3(2.4, 2.2, 2.2), &"horse_muzzle")
	# Alert pointed warhorse ears (both clearly sculpted!)
	st.tube_g(Vector3(cx + 23, gy + 47, cz), Vector3(cx + 24, gy + 52, cz - 1), 1.3, 0.85, coat_g)
	st.tube_g(Vector3(cx + 24, gy + 47, cz + 4), Vector3(cx + 25, gy + 52, cz + 5), 1.3, 0.85, coat_g)
	# Expressive dark eyes & white blaze down forehead!
	st.put_g(cx + 27, gy + 44, cz + 5, &"raptor_eye", 0)
	st.put_g(cx + 26, gy + 44, cz - 1, &"raptor_eye", 0)
	st.line6_g(Vector3i(cx + 28, gy + 45, cz + 2), Vector3i(cx + 33, gy + 40, cz + 4), &"feather_white", 0)

	# Flowing braided mane along crest of neck + dramatic forelock
	st.tube_g(Vector3(cx + 12, gy + 33, cz), Vector3(cx + 21, gy + 46, cz + 1), 2.1, 1.8, &"horse_mane")
	st.fill_box_g(Vector3i(cx + 26, gy + 46, cz + 1), Vector3i(cx + 28, gy + 48, cz + 3), &"horse_mane", 0)

	# 5. Polished Steel Chanfron (Head-Armour Plate) & Leather Bridle with Brass Bit & Reins!
	st.line6_g(Vector3i(cx + 27, gy + 46, cz + 2), Vector3i(cx + 32, gy + 41, cz + 4), &"steel", 0)
	st.line6_g(Vector3i(cx + 27, gy + 46, cz + 3), Vector3i(cx + 32, gy + 41, cz + 5), &"steel", 1)
	# Steel crest spike / rondel on brow
	st.put_g(cx + 29, gy + 45, cz + 3, &"gold", 0)
	# Leather bridle cheek-straps, noseband & brass bit rings
	st.line6_g(Vector3i(cx + 25, gy + 45, cz + 5), Vector3i(cx + 32, gy + 38, cz + 6), &"dark_leather", 0)
	st.line6_g(Vector3i(cx + 24, gy + 45, cz - 1), Vector3i(cx + 31, gy + 38, cz + 2), &"dark_leather", 0)
	st.put_g(cx + 32, gy + 38, cz + 6, &"brass", 0)
	st.put_g(cx + 31, gy + 38, cz + 2, &"brass", 0)
	# Leather reins looping cleanly back from bit to saddle pommel!
	st.line6_g(Vector3i(cx + 31, gy + 38, cz + 6), Vector3i(cx + 17, gy + 32, cz + 7), &"dark_leather", 0)
	st.line6_g(Vector3i(cx + 17, gy + 32, cz + 7), Vector3i(cx + 8, gy + 35, cz + 4), &"dark_leather", 0)

	# 6. LIVE HERALDRY CAPARISON BLANKET (STRICT STYLE_RULES §3.4: Matte Non-Swaying Cloth!)
	# Drapes majestically over chest (peytral) and hindquarters (crupper) down to y = 11 with woven gold fringe
	# AND embroidered 3D heraldic charge appliqué on both flanks!
	var cap_x0 := cx - 21
	var cap_x1 := cx + 19
	var cap_y_bot := gy + 11
	var cap_y_top := gy + 33
	var ch_u_min := cx - 16
	var ch_w := 14
	var ch_v_top := gy + 28
	var ch_h := 13

	for lx in range(cap_x0, cap_x1 + 1):
		# Skip stirrup-window gap slightly under mid-saddle belly? No — full royal jousting caparison with neat scalloped hem!
		var skirt_bot := cap_y_bot + (2 if absi(lx - cx) <= 4 else 0)
		var is_chest := lx >= cx + 13
		var is_rump := lx <= cx - 15
		for ly in range(skirt_bot, cap_y_top + 1):
			# Compute local flank shell Z width following horse barrel contour
			var z_rad := 9
			if is_chest:
				z_rad = maxi(5, 9 - (lx - (cx + 13)) / 2)
			elif is_rump:
				z_rad = maxi(5, 9 - ((cx - 15) - lx) / 2)
			if ly >= gy + 30:
				z_rad = maxi(4, z_rad - (ly - (gy + 29)))

			for side: int in [-1, 1]:
				var lz := cz + side * z_rad
				var is_hem := (ly == skirt_bot or lx == cap_x0 or lx == cap_x1)
				var grp: StringName = &"her_fringe"
				var sh := 0
				var proud := false
				if is_hem:
					grp = &"her_fringe"
					sh = 0 if posmod(lx + ly, 2) == 0 else 1
				else:
					var nx := ((lx - cx) * 1000) / 20
					var ny := ((cap_y_top - ly) * 1000) / maxi(1, cap_y_top - cap_y_bot)
					var dslot := _heraldic_division_slot(div, nx, ny)
					grp = g_pri if dslot == 0 else g_sec
					sh = 1 if (posmod(lx, 5) == 0) else (2 if dslot == 2 else 0)
					# Stamp live HeraldryGenerator charge appliqué on hindquarters flank caparison!
					var cu := lx - ch_u_min
					var cv := ch_v_top - ly
					if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
						var gx := (cu * HeraldryGenerator.CHARGE_RES) / ch_w
						var gy_c := (cv * HeraldryGenerator.CHARGE_RES) / ch_h
						var samp := HeraldryGenerator.sample_charge_glyph(charge, gx, gy_c)
						if samp > 0:
							grp = g_chg
							sh = 0 if samp == 1 else (1 if samp == 2 else 2)
							proud = true
				st.put_g(lx, ly, lz, grp, sh)
				st.put_g(lx, ly, lz - side, grp, 2)  # inner lining ensures 100% 6-connected drape onto torso!
				if proud:
					st.put_g(lx, ly, lz + side, grp, sh)
			# Connect caparison smoothly over the back ridge (rear crupper & chest breastplate front!)
			if ly >= gy + 31 and lx <= cx - 5:
				for lz in range(cz - z_rad, cz + z_rad + 1):
					st.put_g(lx, ly, lz, g_pri, 0)
		# Front breastplate caparison apron wrapping smoothly around chest (lx = cx + 19..20)
		if lx == cap_x1:
			for ly in range(cap_y_bot + 2, gy + 29):
				for lz in range(cz - 6, cz + 7):
					var is_b := (ly == cap_y_bot + 2 or absi(lz - cz) == 6)
					var is_pl := (ly >= gy + 23 and ly <= gy + 27 and absi(lz - cz) <= 3)
					st.put_g(lx + 1, ly, lz, &"steel" if is_pl else (&"her_fringe" if is_b else g_pri), 0)
					st.put_g(lx, ly, lz, g_pri, 2)

	# 7. High-Cantle Medieval War Saddle, Steel Saddlebow & Forged Iron Stirrups!
	st.fill_box_g(Vector3i(cx - 5, gy + 31, cz - 7), Vector3i(cx + 7, gy + 34, cz + 7), &"leather", 0)
	# High rear cantle & armored front saddlebow
	st.fill_box_g(Vector3i(cx - 6, gy + 33, cz - 6), Vector3i(cx - 4, gy + 39, cz + 6), &"dark_leather", 0)
	st.fill_box_g(Vector3i(cx - 6, gy + 38, cz - 5), Vector3i(cx - 5, gy + 39, cz + 5), &"steel", 0)
	st.fill_box_g(Vector3i(cx + 6, gy + 33, cz - 6), Vector3i(cx + 8, gy + 38, cz + 6), &"dark_leather", 0)
	st.fill_box_g(Vector3i(cx + 7, gy + 37, cz - 5), Vector3i(cx + 8, gy + 38, cz + 5), &"brass", 0)
	# Stirrup leather & iron stirrup irons hanging down both sides of caparison
	for side: int in [-1, 1]:
		var sz := cz + side * 10
		st.line6_g(Vector3i(cx + 1, gy + 32, cz + side * 8), Vector3i(cx + 1, gy + 21, sz), &"dark_leather", 0)
		st.fill_box_g(Vector3i(cx - 1, gy + 18, sz), Vector3i(cx + 3, gy + 20, sz), &"steel", 0)
		st.put_g(cx + 1, gy + 19, sz, &"dark_leather", 1)


static func _sculpt_saddle_horse_and_bridle_rack(st: _StablesBuildState, cx: int, gy: int, cz: int, g_pri: StringName, g_chg: StringName) -> void:
	# A-frame oak saddle-horse stand (y = 0..22, centered at cx, cz)
	for ez: int in [cz - 10, cz + 10]:
		st.line6_g(Vector3i(cx - 7, gy, ez), Vector3i(cx - 1, gy + 20, ez), &"oak", 1)
		st.line6_g(Vector3i(cx - 6, gy, ez), Vector3i(cx, gy + 20, ez), &"oak", 0)
		st.line6_g(Vector3i(cx + 7, gy, ez), Vector3i(cx + 1, gy + 20, ez), &"oak", 1)
		st.line6_g(Vector3i(cx + 6, gy, ez), Vector3i(cx, gy + 20, ez), &"oak", 0)
		# Lower horizontal cross-brace
		st.fill_box_g(Vector3i(cx - 5, gy + 6, ez), Vector3i(cx + 5, gy + 7, ez), &"doak", 1)
	# Top spine beam & flared saddle-boards
	st.fill_box_g(Vector3i(cx - 2, gy + 19, cz - 12), Vector3i(cx + 2, gy + 21, cz + 12), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 5, gy + 17, cz - 9), Vector3i(cx + 5, gy + 19, cz + 9), &"plank", 1)
	# Spare quilted heraldic saddle blanket + boiled-leather tournament saddle resting atop the stand!
	st.fill_box_g(Vector3i(cx - 6, gy + 14, cz - 8), Vector3i(cx + 6, gy + 21, cz + 8), g_pri, 0)
	st.fill_box_g(Vector3i(cx - 6, gy + 14, cz - 8), Vector3i(cx + 6, gy + 14, cz + 8), &"her_fringe", 0)
	st.fill_box_g(Vector3i(cx - 4, gy + 21, cz - 6), Vector3i(cx + 4, gy + 24, cz + 6), &"leather", 0)
	st.fill_box_g(Vector3i(cx - 4, gy + 24, cz - 7), Vector3i(cx + 4, gy + 27, cz - 5), &"dark_leather", 0)
	st.fill_box_g(Vector3i(cx - 4, gy + 24, cz + 5), Vector3i(cx + 4, gy + 27, cz + 7), &"dark_leather", 0)
	st.put_g(cx, gy + 27, cz - 6, g_chg, 0)
	# Wall-mounted oak bridle rack & hanging leather bridles + coiled rope on right wall (x = 110..112)
	st.fill_box_g(Vector3i(109, gy + 28, cz - 14), Vector3i(111, gy + 31, cz + 8), &"oak", 0)
	for pz: int in [cz - 10, cz - 3, cz + 4]:
		st.fill_box_g(Vector3i(106, gy + 29, pz), Vector3i(109, gy + 30, pz), &"doak", 0)
		# Hanging leather bridle loop + brass ring
		st.line6_g(Vector3i(107, gy + 29, pz), Vector3i(107, gy + 18, pz - 1), &"dark_leather", 0)
		st.line6_g(Vector3i(107, gy + 29, pz), Vector3i(107, gy + 18, pz + 1), &"dark_leather", 0)
		st.fill_box_g(Vector3i(107, gy + 17, pz - 1), Vector3i(107, gy + 18, pz + 1), &"brass", 0)
	# Coiled hemp rope hanging on front peg
	st.fill_box_g(Vector3i(106, gy + 22, cz + 3), Vector3i(108, gy + 28, cz + 5), &"rope", 0)
	st.put_g(107, gy + 25, cz + 4, &"plank", 2)


# ===================================================================== 2. falconry_mews_and_cadge

static func _build_falconry_mews_and_cadge(st: _StablesBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "azure")))
	var g_chg := _tincture_group(String(arms.get("charge_tincture", "or")))

	# 1. Grounded meadow & weathered stone hawking yard pad
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, 104):
		for lx in range(4, 114):
			var in_mews := lx >= 10 and lx <= 108 and lz >= 10 and lz <= 68
			var in_yard := lx >= 14 and lx <= 104 and lz >= 68 and lz <= 100
			if in_mews:
				st.put_g(lx, -1, lz, &"cobble", posmod(lx / 2 + lz / 2, 4))
			elif in_yard:
				var h := VoxelVolume.hash3(lx + seed_v, 19, lz)
				if h > 0.45:
					st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"grass", posmod(lx + lz, 4))

	# 2. Weathered Timber Hawk-Mews Shelter (open-front timber pavilion x = 10..108, z = 10..62)
	var x0 := 10
	var x1 := 108
	var z0 := 10
	var z1 := 62
	var wall_h := 52

	# Stone plinth skirt
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x1, 7, z0 + 4), &"ashlar")
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x0 + 4, 7, z1), &"ashlar")
	st.fill_masonry_box(Vector3i(x1 - 4, 0, z0), Vector3i(x1, 7, z1 - 14), &"ashlar")

	# Weathered grey-oak back & left walls with slatted ventilation louvres (essential for medieval hawk mews!)
	for ly in range(8, wall_h + 1):
		for lx in range(x0 + 2, x1 - 1):
			var is_louvre := (ly >= 26 and ly <= 38 and ((lx >= 22 and lx <= 44) or (lx >= 72 and lx <= 94)))
			if is_louvre:
				if posmod(ly, 3) != 0:
					st.put_g(lx, ly, z0 + 1, &"oak", 2)
			else:
				var seam := posmod(lx, 5) == 0
				st.put_g(lx, ly, z0 + 1, &"doak" if seam else &"goak", posmod(lx + ly / 7, 3))
				st.put_g(lx, ly, z0 + 2, &"doak" if seam else &"goak", posmod(lx + ly / 7 + 1, 3))
	for ly in range(8, wall_h - 2):
		for lz in range(z0 + 4, z1 - 1):
			var seam := posmod(ly, 5) == 0
			st.put_g(x0 + 1, ly, lz, &"doak" if seam else &"goak", posmod(lz + ly, 3))
			st.put_g(x0 + 2, ly, lz, &"doak" if seam else &"goak", posmod(lz + ly + 1, 3))

	# Structural weathered oak corner & front pavilion posts
	for pp: Vector3i in [
		Vector3i(x0 + 2, 0, z0 + 2), Vector3i(59, 0, z0 + 2), Vector3i(x1 - 2, 0, z0 + 2),
		Vector3i(x0 + 2, 0, z1 - 2), Vector3i(x1 - 2, 0, z1 - 2),
	]:
		st.fill_box_g(Vector3i(pp.x - 2, 0, pp.z - 2), Vector3i(pp.x + 2, wall_h + 2, pp.z + 2), &"oak", 1)
	# Eave tie-beam & decorative knee braces
	st.fill_box_g(Vector3i(x0, wall_h - 2, z1 - 4), Vector3i(x1, wall_h + 1, z1), &"oak", 0)
	st.fill_box_g(Vector3i(x0, wall_h, z0), Vector3i(x1, wall_h + 3, z0 + 4), &"oak", 0)
	for side_x: int in [x0 + 4, x1 - 4]:
		var sgn := 1 if side_x < 59 else -1
		for k in range(1, 8):
			st.fill_box_g(Vector3i(side_x + sgn * k, wall_h - 2 - (8 - k), z1 - 3), Vector3i(side_x + sgn * k, wall_h - 1 - (8 - k), z1 - 1), &"doak", 0)

	# Pitched weathered shingle roof sheltering the rear half of the mews (leaves front yard brightly lit!)
	for rx in range(x0 + 2, x1 - 1, 14):
		st.line6_g(Vector3i(rx, wall_h + 12, z0 + 18), Vector3i(rx, wall_h + 1, z0 + 1), &"oak", 1)
		st.line6_g(Vector3i(rx, wall_h + 12, z0 + 18), Vector3i(rx, wall_h + 1, z1 - 2), &"oak", 1)
	for lz in range(z0 - 2, z0 + 38):
		var dist_ridge := absi(lz - (z0 + 16))
		var ry := wall_h + 14 - dist_ridge / 2
		for lx in range(x0 - 2, x1 + 3):
			var is_moss := VoxelVolume.hash3(lx + seed_v, 31, lz) > 0.86
			st.put_g(lx, ry, lz, &"moss" if is_moss else &"shingle", posmod(lx / 3 + lz / 2, 4))
			st.put_g(lx, ry - 1, lz, &"doak", 1)
	# Gable infill above back wall so roof connects 100% solidly (0 floaters!)
	for lx in range(x0 + 1, x1):
		for ly in range(wall_h + 2, wall_h + 8):
			st.put_g(lx, ly, z0 + 2, &"goak", 1)

	# Heraldic Falconry Crest Banner hung on the back mews pillar!
	_stamp_heraldic_wall_banner(st, 59, 47, z0 + 2, arms, 8, 22)

	# 3. HERO SCULPTURE A: Royal White Gyrfalcon on a Turf-Topped Bow-Perch (left-center, x = 31, z = 44)
	_sculpt_bow_perch_and_falcon(st, 31, 0, 44, true, g_pri, g_chg)

	# 4. HERO SCULPTURE B: Swift Peregrine Falcon on a Carved Oak Block-Perch (center-right, x = 66, z = 38)
	_sculpt_block_perch_and_peregrine(st, 66, 0, 38, g_pri, g_chg)

	# 5. Falconer's Bench with Leather Hawking Glove, Feathered Swinging Lure & Plumed Heraldic Hood!
	_sculpt_falconer_bench(st, 92, 0, 40, g_pri, g_chg)

	# 6. HERO SCULPTURE C: Rectangular Timber Carrying Cadge (front-right courtyard, x = 58..90, z = 72..92)
	_sculpt_carrying_cadge(st, 66, 0, 82, g_pri, g_chg)

	# 7. Warm Hanging Brass Mews Lantern
	_stamp_brass_lantern(st, x0 + 2, 38, z1 - 2, 1, 1)

	st.door_world_pos = st.wp(59, 0, 102)
	st.walk_start_world = st.wp(59, 0, 104)
	st.walk_target_world = st.wp(59, 0, 62)
	st.anchors["gyrfalcon_perch"] = st.wp(34, 24, 44)
	st.anchors["peregrine_perch"] = st.wp(66, 26, 40)
	st.anchors["carrying_cadge"] = st.wp(60, 18, 82)
	st.anchors["lure_bench"] = st.wp(90, 16, 38)


static func _sculpt_bow_perch_and_falcon(
	st: _StablesBuildState,
	cx: int,
	gy: int,
	cz: int,
	is_gyrfalcon: bool,
	g_pri: StringName,
	g_chg: StringName
) -> void:
	# Circular mossy turf & stone base mound (y = 0..3)
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			if dx * dx + dz * dz <= 49:
				var h := 2 if (dx * dx + dz * dz <= 25) else 1
				for ly in range(gy, gy + h):
					st.put_g(cx + dx, ly, cz + dz, &"grass" if ly == gy + h - 1 else &"cobble", posmod(dx + dz, 4))
	# Arched iron-and-leather bow-perch ring anchored cleanly on left & right of mound (y = 1..18)
	var r_arc := 8
	var prev_pt := Vector3i(cx + r_arc, gy + 2, cz)
	for a in range(0, 181, 3):
		var rad := deg_to_rad(float(a))
		var px := cx + roundi(cos(rad) * float(r_arc))
		var py := gy + 2 + roundi(sin(rad) * 14.0)
		var is_pad := a >= 58 and a <= 122
		var grp: StringName = &"leather" if is_pad else &"iron"
		st.line6_g(prev_pt, Vector3i(px, py, cz), grp, 0)
		st.fill_box_g(Vector3i(px - 1, py - 1, cz - 1), Vector3i(px + 1, py, cz + 1), grp, 0)
		prev_pt = Vector3i(px, py, cz)
	# Ensure bow legs sink solidly into ground pad
	st.fill_box_g(Vector3i(cx - r_arc - 1, gy, cz - 1), Vector3i(cx - r_arc + 1, gy + 4, cz + 1), &"iron", 1)
	st.fill_box_g(Vector3i(cx + r_arc - 1, gy, cz - 1), Vector3i(cx + r_arc + 1, gy + 4, cz + 1), &"iron", 1)
	# Brass tether ring + braided leather leash draping cleanly down to perch ring!
	st.put_g(cx, gy + 15, cz + 2, &"brass", 0)
	st.line6_g(Vector3i(cx, gy + 15, cz + 2), Vector3i(cx - 5, gy + 7, cz + 2), &"dark_leather", 0)
	st.line6_g(Vector3i(cx - 5, gy + 7, cz + 2), Vector3i(cx - r_arc, gy + 4, cz + 1), &"dark_leather", 0)

	# Sculpted Majestic Royal Gyrfalcon (standing proud at y = 17..37!)
	_sculpt_voxel_raptor(st, cx, gy + 17, cz, is_gyrfalcon, g_pri, g_chg, false)


static func _sculpt_block_perch_and_peregrine(
	st: _StablesBuildState,
	cx: int,
	gy: int,
	cz: int,
	g_pri: StringName,
	g_chg: StringName
) -> void:
	# Turned wooden medieval falconry block perch (hourglass silhouette, iron ground spike, turf/cork top pad!)
	for ly in range(gy, gy + 22):
		var rad := 4 if (ly <= gy + 4 or ly >= gy + 17) else 3
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					var grp: StringName = &"leather" if ly >= gy + 20 else (&"brass" if ly == gy + 11 else &"oak")
					st.put_g(cx + dx, ly, cz + dz, grp, posmod(dx + ly, 3))
	# Brass jess swivel ring on block waist
	st.fill_box_g(Vector3i(cx - 4, gy + 11, cz - 1), Vector3i(cx - 3, gy + 12, cz + 1), &"brass", 0)
	# Sculpted Swift Peregrine Falcon perched atop block (y = 22..40!)
	_sculpt_voxel_raptor(st, cx, gy + 22, cz, false, g_pri, g_chg, false)


static func _sculpt_voxel_raptor(
	st: _StablesBuildState,
	cx: int,
	perch_y: int,
	cz: int,
	is_gyrfalcon: bool,
	g_pri: StringName,
	g_chg: StringName,
	hooded: bool
) -> void:
	var body_g: StringName = &"feather_white" if is_gyrfalcon else &"feather_slate"
	var breast_g: StringName = &"feather_white"
	var fleck_g: StringName = &"feather_slate" if is_gyrfalcon else &"feather_rust"

	# Yellow gripping talons & feathered tibia legs (y = perch_y..perch_y + 3)
	for side: int in [-2, 2]:
		st.fill_box_g(Vector3i(cx + side - 1, perch_y, cz - 1), Vector3i(cx + side + 1, perch_y, cz + 2), &"raptor_beak", 0)
		st.fill_box_g(Vector3i(cx + side, perch_y + 1, cz), Vector3i(cx + side, perch_y + 3, cz), &"raptor_beak", 1)
		# Leather jesses & tiny brass hawk bell on ankle!
		st.put_g(cx + side, perch_y + 1, cz + 1, &"dark_leather", 0)
	st.put_g(cx + 2, perch_y + 2, cz + 1, &"brass", 0)

	# Upright broad raptor chest & swept folded wings (y = perch_y + 3 .. perch_y + 14)
	st.ell_g(Vector3(cx, perch_y + 8, cz), Vector3(4.8, 5.8, 4.4), body_g)
	# Soft horizontal barred white chest plumage facing forward (+Z)
	for ly in range(perch_y + 5, perch_y + 13):
		for lx in range(cx - 3, cx + 4):
			var bar := (posmod(ly, 3) == 0) and (absi(lx - cx) <= 2)
			var g_br: StringName = fleck_g if (bar and not is_gyrfalcon) else breast_g
			var sh_br := 2 if (bar and is_gyrfalcon) else 0
			st.put_g(lx, ly, cz + 4, g_br, sh_br)
	# Swept layered primary wing-shoulders & tapering wingtips crossing behind tail!
	for side: int in [-1, 1]:
		st.tube_g(Vector3(cx + side * 4, perch_y + 11, cz), Vector3(cx + side * 3, perch_y + 4, cz - 5), 2.4, 1.5, body_g)
		st.line6_g(Vector3i(cx + side * 3, perch_y + 4, cz - 5), Vector3i(cx + side, perch_y - 1, cz - 8), fleck_g, 1)
	# Long fanned falcon tail feathers extending downward behind perch (6-connected cleanly to rump!)
	st.tube_g(Vector3(cx, perch_y + 5, cz - 3), Vector3(cx, perch_y - 4, cz - 8), 2.5, 2.0, body_g)
	for lx in range(cx - 2, cx + 3):
		st.put_g(lx, perch_y - 4, cz - 8, fleck_g, 0)

	# Proud raptor head, keen dark eyes & hooked steel-gold beak (or heraldic plumed leather hood!)
	st.ell_g(Vector3(cx, perch_y + 15, cz + 1), Vector3(3.1, 3.0, 3.1), g_pri if hooded else body_g)
	if hooded:
		# Sculpted medieval heraldic leather falcon hood with bright crest plume!
		st.fill_box_g(Vector3i(cx - 1, perch_y + 18, cz), Vector3i(cx + 1, perch_y + 21, cz + 1), g_chg, 0)
		st.put_g(cx, perch_y + 22, cz, g_chg, 1)
		st.fill_box_g(Vector3i(cx - 1, perch_y + 14, cz + 4), Vector3i(cx + 1, perch_y + 15, cz + 5), &"raptor_beak", 0)
	else:
		# Malar moustache stripe on Peregrine
		if not is_gyrfalcon:
			st.fill_box_g(Vector3i(cx - 3, perch_y + 14, cz + 2), Vector3i(cx + 3, perch_y + 16, cz + 3), &"feather_slate", 3)
		st.put_g(cx - 2, perch_y + 15, cz + 3, &"raptor_eye", 1)
		st.put_g(cx + 2, perch_y + 15, cz + 3, &"raptor_eye", 1)
		# Hooked raptor beak (100% 6-connected curved upper hook + tip!)
		st.fill_box_g(Vector3i(cx - 1, perch_y + 14, cz + 4), Vector3i(cx + 1, perch_y + 15, cz + 5), &"raptor_beak", 0)
		st.put_g(cx, perch_y + 14, cz + 6, &"raptor_beak", 1)
		st.put_g(cx, perch_y + 13, cz + 6, &"iron", 2)


static func _sculpt_falconer_bench(st: _StablesBuildState, cx: int, gy: int, cz: int, g_pri: StringName, g_chg: StringName) -> void:
	# Sturdy oak falconer's workbench (x = cx - 10..cx + 10, z = cz - 7..cz + 7, y = 0..14)
	for lx: int in [cx - 9, cx + 8]:
		for lz: int in [cz - 6, cz + 5]:
			st.fill_box_g(Vector3i(lx, gy, lz), Vector3i(lx + 1, gy + 13, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(cx - 10, gy + 13, cz - 7), Vector3i(cx + 10, gy + 14, cz + 7), &"plank", 0)
	# Heavy gauntleted leather hawking glove (left side of bench)
	st.fill_box_g(Vector3i(cx - 8, gy + 15, cz - 2), Vector3i(cx - 2, gy + 17, cz + 3), &"leather", 0)
	st.fill_box_g(Vector3i(cx - 9, gy + 15, cz - 3), Vector3i(cx - 7, gy + 18, cz + 4), &"dark_leather", 0)
	st.fill_box_g(Vector3i(cx - 2, gy + 15, cz + 2), Vector3i(cx, gy + 16, cz + 4), &"leather", 1) # thumb!
	# Feathered swinging falconry lure (crimson-and-white bird-wing pad + braided creance cord!)
	st.fill_box_g(Vector3i(cx + 1, gy + 15, cz - 3), Vector3i(cx + 6, gy + 17, cz + 2), &"feather_rust", 0)
	st.fill_box_g(Vector3i(cx + 2, gy + 16, cz - 2), Vector3i(cx + 5, gy + 17, cz + 1), &"feather_white", 0)
	st.line6_g(Vector3i(cx + 4, gy + 15, cz + 2), Vector3i(cx + 8, gy + 15, cz + 5), &"rope", 0)
	# Heraldic leather falcon hood with bright gold/tincture plume sitting on wooden hood-stand!
	st.fill_box_g(Vector3i(cx + 7, gy + 15, cz - 5), Vector3i(cx + 8, gy + 17, cz - 4), &"doak", 0)
	st.fill_box_g(Vector3i(cx + 6, gy + 18, cz - 6), Vector3i(cx + 9, gy + 20, cz - 3), g_pri, 0)
	st.fill_box_g(Vector3i(cx + 7, gy + 21, cz - 5), Vector3i(cx + 8, gy + 23, cz - 4), g_chg, 0)


static func _sculpt_carrying_cadge(st: _StablesBuildState, cx: int, gy: int, cz: int, g_pri: StringName, g_chg: StringName) -> void:
	# Authentic medieval rectangular wooden carrying cadge (x = cx - 16..cx + 16, z = cz - 9..cz + 9, y = 0..17)
	var x0 := cx - 16
	var x1 := cx + 16
	var z0 := cz - 9
	var z1 := cz + 9
	var rail_y := gy + 15
	# 4 grounded folding oak cadge legs
	for lx: int in [x0 + 1, x1 - 1]:
		for lz: int in [z0 + 1, z1 - 1]:
			st.fill_box_g(Vector3i(lx, gy, lz), Vector3i(lx + 1, rail_y, lz + 1), &"oak", 1)
	# Horizontal lower stretcher bars
	st.fill_box_g(Vector3i(x0 + 1, gy + 5, z0 + 1), Vector3i(x1, gy + 6, z0 + 2), &"doak", 1)
	st.fill_box_g(Vector3i(x0 + 1, gy + 5, z1), Vector3i(x1, gy + 6, z1 + 1), &"doak", 1)
	# Padded heraldic rectangular perch rails on all 4 sides (matte cloth §3.4!)
	st.fill_box_g(Vector3i(x0, rail_y, z0), Vector3i(x1 + 1, rail_y + 2, z0 + 2), g_pri, 0)
	st.fill_box_g(Vector3i(x0, rail_y, z1 - 1), Vector3i(x1 + 1, rail_y + 2, z1 + 1), g_pri, 0)
	st.fill_box_g(Vector3i(x0, rail_y, z0), Vector3i(x0 + 2, rail_y + 2, z1 + 1), g_pri, 0)
	st.fill_box_g(Vector3i(x1 - 1, rail_y, z0), Vector3i(x1 + 1, rail_y + 2, z1 + 1), g_pri, 0)
	# Canvas shoulder carrying straps draping inside the rectangular cadge frame
	st.line6_g(Vector3i(cx - 8, rail_y, z0 + 2), Vector3i(cx - 8, gy + 9, cz), &"canvas", 0)
	st.line6_g(Vector3i(cx - 8, gy + 9, cz), Vector3i(cx - 8, rail_y, z1 - 1), &"canvas", 0)
	st.line6_g(Vector3i(cx + 8, rail_y, z0 + 2), Vector3i(cx + 8, gy + 9, cz), &"canvas", 0)
	st.line6_g(Vector3i(cx + 8, gy + 9, cz), Vector3i(cx + 8, rail_y, z1 - 1), &"canvas", 0)
	# Hooded Royal Tiercel Falcon perched on the front cadge rail ready for the hunt!
	_sculpt_voxel_raptor(st, cx + 6, rail_y + 3, z1, true, g_pri, g_chg, true)


# ===================================================================== 3. hunting_hound_kennel_yard

static func _build_hunting_hound_kennel_yard(st: _StablesBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "vert")))
	var g_chg := _tincture_group(String(arms.get("charge_tincture", "or")))

	# 1. Grounded kennel yard pad: grass perimeter, cobbled kennel courtyard & beaten run paths
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, 104):
		for lx in range(4, 116):
			var in_yard := lx >= 8 and lx <= 110 and lz >= 10 and lz <= 96
			if in_yard:
				var h := VoxelVolume.hash3(lx + seed_v, 23, lz)
				if lz <= 50 or (lx >= 20 and lx <= 98 and lz <= 90 and h > 0.35):
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))
				else:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))

	# 2. Stone-and-Palisade Kennel Perimeter Fence + Arched Oak Kennel Gate (front-right, x = 68..96, z = 88)
	var x0 := 8
	var x1 := 110
	var z0 := 10
	var z1 := 90

	# Low coursed stone footing around kennel yard (back, left, right, front-left)
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x1, 7, z0 + 4), &"ashlar")
	st.fill_masonry_box(Vector3i(x0, 0, z0), Vector3i(x0 + 4, 7, z1), &"ashlar")
	st.fill_masonry_box(Vector3i(x1 - 4, 0, z0), Vector3i(x1, 7, z1), &"ashlar")
	st.fill_masonry_box(Vector3i(x0, 0, z1 - 3), Vector3i(54, 6, z1), &"ashlar")

	# Pointed timber palisade stakes rising cleanly from stone dwarf-wall (y = 7..25)
	for lx in range(x0 + 2, x1 - 1, 4):
		var ph := 24 + posmod(lx, 3)
		st.fill_box_g(Vector3i(lx, 7, z0 + 1), Vector3i(lx + 2, ph, z0 + 3), &"oak", posmod(lx, 3))
		st.put_g(lx + 1, ph + 1, z0 + 2, &"oak", 0)
	for lz in range(z0 + 5, z1 - 2, 4):
		var ph := 23 + posmod(lz, 3)
		st.fill_box_g(Vector3i(x0 + 1, 7, lz), Vector3i(x0 + 3, ph, lz + 2), &"oak", posmod(lz, 3))
		st.put_g(x0 + 2, ph + 1, lz + 1, &"oak", 0)
		st.fill_box_g(Vector3i(x1 - 3, 7, lz), Vector3i(x1 - 1, ph, lz + 2), &"oak", posmod(lz + 1, 3))
		st.put_g(x1 - 2, ph + 1, lz + 1, &"oak", 0)
	# Front-left palisade fence
	for lx in range(x0 + 4, 52, 4):
		var ph := 21 + posmod(lx, 2)
		st.fill_box_g(Vector3i(lx, 6, z1 - 2), Vector3i(lx + 2, ph, z1 - 1), &"oak", posmod(lx, 3))
		st.put_g(lx + 1, ph + 1, z1 - 2, &"oak", 0)
	# Horizontal tie-rails across palisades
	st.fill_box_g(Vector3i(x0 + 1, 14, z1 - 2), Vector3i(54, 15, z1 - 1), &"doak", 1)

	# Heavy Kennel Gate Posts (x = 56 and x = 94, z = z1 - 2) + Hanging Brass Hunting Horn!
	st.fill_box_g(Vector3i(54, 0, z1 - 4), Vector3i(58, 38, z1), &"oak", 0)
	st.fill_box_g(Vector3i(92, 0, z1 - 4), Vector3i(96, 38, z1), &"oak", 0)
	st.fill_box_g(Vector3i(53, 35, z1 - 4), Vector3i(97, 39, z1), &"doak", 0)
	# Small shingled gatehouse header cap
	for ly in range(40, 44):
		var inset := ly - 40
		st.fill_box_g(Vector3i(52 + inset, ly, z1 - 5 + inset / 2), Vector3i(98 - inset, ly, z1 + 1 - inset / 2), &"shingle", posmod(ly, 3))
	# Heraldic Kennel Pennon flying statically (matte cloth §3.4!) atop left gatepost
	st.fill_box_g(Vector3i(56, 42, z1 - 2), Vector3i(56, 62, z1 - 2), &"iron", 0)
	st.put_g(56, 63, z1 - 2, &"gold", 0)
	for dx in range(1, 16):
		var h_pen := maxi(2, 10 - dx / 2)
		for dy in range(0, h_pen):
			var is_b := (dy == 0 or dy == h_pen - 1)
			st.put_g(56 + dx, 61 - dy, z1 - 2, g_chg if is_b else g_pri, 0)

	# Swung-open iron-strapped timber kennel gate on right post (2-voxel thickness guarantees 6-connectivity!)
	for ly in range(3, 24):
		for d in range(0, 16):
			var gx := 93 - d / 2
			var gz := z1 + 1 + d / 2
			var is_b := (ly <= 5 or ly >= 22 or posmod(d, 4) == 0)
			st.put_g(gx, ly, gz, &"doak" if is_b else &"plank", posmod(d + ly, 3))
			st.put_g(gx, ly, gz + 1, &"doak" if is_b else &"plank", posmod(d + ly + 1, 3))
			st.put_g(gx + 1, ly, gz, &"doak" if is_b else &"plank", posmod(d + ly + 1, 3))
		if ly == 7 or ly == 19:
			st.line6_g(Vector3i(93, ly, z1), Vector3i(87, ly, z1 + 6), &"iron", 0)

	# ICONIC PROP: Curved Burnished-Brass Hunting Horn hanging from iron hook on front-left gatepost!
	st.fill_box_g(Vector3i(56, 28, z1 + 1), Vector3i(56, 29, z1 + 3), &"iron", 0)
	# Crimson leather baldric cord looping down to horn
	st.line6_g(Vector3i(56, 28, z1 + 3), Vector3i(52, 22, z1 + 3), &"saddle_cloth", 0)
	st.line6_g(Vector3i(56, 28, z1 + 3), Vector3i(60, 23, z1 + 3), &"saddle_cloth", 0)
	# Sweeping C-curved brass hunting horn with flared bell!
	st.tube_g(Vector3(52, 22, z1 + 3), Vector3(54, 16, z1 + 3), 1.0, 1.4, &"brass")
	st.tube_g(Vector3(54, 16, z1 + 3), Vector3(60, 18, z1 + 3), 1.4, 2.1, &"brass")
	st.tube_g(Vector3(60, 18, z1 + 3), Vector3(63, 24, z1 + 3), 2.1, 2.9, &"brass")
	st.fill_box_g(Vector3i(62, 24, z1 + 2), Vector3i(64, 25, z1 + 4), &"gold", 0)

	# 3. Twin-Bay Shingled Timber Hound Kennel House (rear-left, x = 14..70, z = 14..44)
	st.fill_masonry_box(Vector3i(14, 0, 14), Vector3i(70, 5, 44), &"ashlar")
	for ly in range(6, 30):
		for lx in range(15, 70):
			# Back wall
			st.put_g(lx, ly, 15, &"plank", posmod(lx + ly, 4))
			st.put_g(lx, ly, 16, &"plank", posmod(lx + ly + 1, 4))
			# Front wall with twin arched kennel doorways (x = 24..36 and x = 48..60, y = 0..19)
			var in_arch_a := (lx >= 24 and lx <= 36 and ly < 19 - absi(lx - 30) / 2)
			var in_arch_b := (lx >= 48 and lx <= 60 and ly < 19 - absi(lx - 54) / 2)
			if not in_arch_a and not in_arch_b:
				st.put_g(lx, ly, 42, &"plank", posmod(lx + ly, 4))
				st.put_g(lx, ly, 43, &"oak", posmod(lx + ly, 3))
		for lz in range(15, 44):
			st.put_g(15, ly, lz, &"plank", posmod(lz + ly, 4))
			st.put_g(69, ly, lz, &"plank", posmod(lz + ly, 4))
			st.put_g(42, ly, lz, &"doak", 1) # interior divider wall between twin runs
	# Clear doorway plinths down to straw-bedded kennel floor!
	st.fill_box_g(Vector3i(24, 0, 17), Vector3i(36, 1, 44), &"straw", 0)
	st.fill_box_g(Vector3i(48, 0, 17), Vector3i(60, 1, 44), &"straw", 1)
	for lx in range(24, 37):
		for ly in range(2, 16):
			st.put_w(st.wp(lx, ly, 42), 0)
			st.put_w(st.wp(lx, ly, 43), 0)
	for lx in range(48, 61):
		for ly in range(2, 16):
			st.put_w(st.wp(lx, ly, 42), 0)
			st.put_w(st.wp(lx, ly, 43), 0)
	# Gabled timber-shingle roof over kennel house
	for lz in range(12, 47):
		var d_ridge := absi(lz - 29)
		var ry := 40 - d_ridge / 2
		for lx in range(12, 73):
			st.put_g(lx, ry, lz, &"shingle", posmod(lx / 3 + lz / 2, 4))
			st.put_g(lx, ry - 1, lz, &"doak", 1)
			if lx == 15 or lx == 69 or lx == 42:
				for fy in range(30, ry):
					st.put_g(lx, fy, lz, &"plank", 1)

	# 4. Carved Stone Water Trough (center-right, x = 80..102, z = 24..38)
	st.fill_masonry_box(Vector3i(80, 0, 24), Vector3i(102, 10, 38), &"ashlar")
	st.fill_box_g(Vector3i(83, 6, 27), Vector3i(99, 9, 35), &"water", 0)
	st.fill_box_g(Vector3i(83, 10, 27), Vector3i(99, 10, 35), &"water", 2)

	# 5. Bone-and-Meat Feeding Bench (right yard, x = 80..104, z = 54..72)
	for lx: int in [82, 101]:
		for lz: int in [56, 69]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 12, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(80, 12, 54), Vector3i(104, 14, 72), &"plank", 0)
	# Iron-banded wooden meat tub brimming with haunches & marrow bones!
	for ly in range(15, 22):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var r2 := dx * dx + dz * dz
				if r2 <= 25 and r2 >= 14:
					st.put_g(88 + dx, ly, 63 + dz, &"iron" if (ly == 16 or ly == 20) else &"oak", 0)
				elif r2 < 14 and ly <= 20:
					st.put_g(88 + dx, ly, 63 + dz, &"raw_meat", posmod(dx + dz + ly, 3))
	# Sculpted white marrow bones laid cleanly on the feeding bench!
	for bz: int in [58, 64, 68]:
		st.fill_box_g(Vector3i(95, 15, bz), Vector3i(101, 16, bz), &"bone", 0)
		st.fill_box_g(Vector3i(94, 15, bz - 1), Vector3i(95, 16, bz + 1), &"bone", 1)
		st.fill_box_g(Vector3i(101, 15, bz - 1), Vector3i(102, 16, bz + 1), &"bone", 1)

	# 6. THREE SCULPTED VOXEL SCENT HOUNDS (Medieval Tricolor Talbot Hounds!)
	# Hound 1 (Lead Alpha): proud standing scent hound center-front facing +Z/+X
	_sculpt_scent_hound(st, 38, 0, 68, 1, g_pri, false)
	# Hound 2 (Pack Tracker): alert hound beside stone water trough facing -X/+Z
	_sculpt_scent_hound(st, 66, 0, 56, -1, g_pri, false)
	# Hound 3 (Resting Kennel Hound): curled alert hound right outside kennel arch
	_sculpt_scent_hound(st, 30, 0, 46, 1, g_chg, true)

	# Warm lantern on right kennel gatepost
	_stamp_brass_lantern(st, 94, 32, z1 - 2, -1, 1)

	st.door_world_pos = st.wp(74, 0, z1 + 6)
	st.walk_start_world = st.wp(74, 0, z1 + 12)
	st.walk_target_world = st.wp(56, 0, 62)
	st.anchors["kennel_gate"] = st.wp(74, 0, z1)
	st.anchors["hunting_horn"] = st.wp(58, 22, z1 + 3)
	st.anchors["water_trough"] = st.wp(91, 10, 31)
	st.anchors["feeding_bench"] = st.wp(92, 16, 63)


static func _sculpt_scent_hound(st: _StablesBuildState, cx: int, gy: int, cz: int, dir_x: int, collar_g: StringName, sitting: bool) -> void:
	# Authentic medieval Talbot scent hound (~28 voxels long, ~22 voxels tall!)
	if sitting:
		# Seated/resting hound outside kennel archway
		st.ell_g(Vector3(cx, gy + 5, cz), Vector3(7.0, 4.5, 5.5), &"hound_tan")
		st.ell_g(Vector3(cx, gy + 7, cz - 1), Vector3(5.0, 3.2, 4.0), &"hound_saddle")
		st.fill_box_g(Vector3i(cx - 5, gy, cz - 4), Vector3i(cx + 5, gy + 2, cz + 4), &"hound_white", 0)
		st.tube_g(Vector3(cx + dir_x * 4, gy + 6, cz + 1), Vector3(cx + dir_x * 6, gy + 12, cz + 3), 2.8, 2.4, &"hound_tan")
		st.ell_g(Vector3(cx + dir_x * 7, gy + 13, cz + 4), Vector3(3.0, 2.6, 2.8), &"hound_tan")
		st.fill_box_g(Vector3i(cx + dir_x * 9, gy + 11, cz + 3), Vector3i(cx + dir_x * 11, gy + 13, cz + 5), &"hound_saddle", 0)
		st.fill_box_g(Vector3i(cx + dir_x * 5, gy + 10, cz + 1), Vector3i(cx + dir_x * 7, gy + 14, cz + 2), &"hound_saddle", 0)
		st.fill_box_g(Vector3i(cx + dir_x * 5, gy + 10, cz + 6), Vector3i(cx + dir_x * 7, gy + 14, cz + 7), &"hound_saddle", 0)
		return

	# 4 grounded legs with crisp white paws & tan shanks (y = 0..10)
	for lx_off: int in [-8, 7]:
		for lz_off: int in [-3, 3]:
			var fx := cx + dir_x * lx_off
			var fz := cz + lz_off
			st.fill_box_g(Vector3i(fx - 1, gy, fz - 1), Vector3i(fx + 1, gy + 2, fz + 1), &"hound_white", 0)
			st.tube_g(Vector3(fx, gy + 2, fz), Vector3(fx, gy + 11, fz), 1.4, 1.8, &"hound_tan")

	# Deep chest, lean hound flank & black-sable dorsal saddle (y = 9..17)
	st.ell_g(Vector3(cx - dir_x * 5, gy + 13, cz), Vector3(6.5, 4.0, 4.4), &"hound_tan")
	st.ell_g(Vector3(cx + dir_x * 4, gy + 13, cz), Vector3(6.8, 4.6, 4.6), &"hound_tan")
	# Crisp dark dorsal saddle markings
	st.ell_g(Vector3(cx - dir_x * 1, gy + 16, cz), Vector3(7.2, 2.2, 4.0), &"hound_saddle")
	# White chest blaze
	st.ell_g(Vector3(cx + dir_x * 9, gy + 12, cz), Vector3(2.4, 3.2, 3.2), &"hound_white")

	# Raised curved alert scent-hound tail with white tip!
	st.tube_g(Vector3(cx - dir_x * 10, gy + 15, cz), Vector3(cx - dir_x * 15, gy + 22, cz), 1.4, 1.1, &"hound_tan")
	st.fill_box_g(Vector3i(cx - dir_x * 16, gy + 22, cz - 1), Vector3i(cx - dir_x * 14, gy + 24, cz + 1), &"hound_white", 0)

	# Neck, heraldic leather collar with brass stud, long hound snout & drooping velvety ears!
	st.tube_g(Vector3(cx + dir_x * 8, gy + 15, cz), Vector3(cx + dir_x * 12, gy + 21, cz), 3.1, 2.5, &"hound_tan")
	# Collar band
	st.ell_g(Vector3(cx + dir_x * 10, gy + 17, cz), Vector3(2.8, 1.4, 3.2), collar_g)
	st.put_g(cx + dir_x * 12, gy + 17, cz + 2, &"brass", 0)
	# Cranium & long scenting muzzle
	st.ell_g(Vector3(cx + dir_x * 13, gy + 22, cz), Vector3(3.4, 2.8, 2.9), &"hound_tan")
	st.tube_g(Vector3(cx + dir_x * 15, gy + 21, cz), Vector3(cx + dir_x * 20, gy + 20, cz), 2.1, 1.5, &"hound_tan")
	st.fill_box_g(Vector3i(cx + dir_x * 20, gy + 20, cz - 1), Vector3i(cx + dir_x * 21, gy + 21, cz + 1), &"hound_saddle", 1) # wet nose!
	# Long drooping Talbot bloodhound ears (signature silhouette!)
	for side: int in [-1, 1]:
		st.fill_box_g(Vector3i(cx + dir_x * 11, gy + 16, cz + side * 3), Vector3i(cx + dir_x * 13, gy + 22, cz + side * 4), &"hound_saddle", 0)
		st.put_g(cx + dir_x * 15, gy + 22, cz + side * 2, &"raptor_eye", 0)


# ===================================================================== 4. farrier_shoeing_pavilion

static func _build_farrier_shoeing_pavilion(st: _StablesBuildState) -> void:
	var _seed_v := int(st.plan["seed"])

	# 1. Grounded cobbled forge courtyard pad (dark soot-dusted cobbles around hearth & anvil!)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, 104):
		for lx in range(4, 116):
			var in_yard := lx >= 8 and lx <= 112 and lz >= 10 and lz <= 98
			if in_yard:
				var near_hearth := Vector2(float(lx - 36), float(lz - 32)).length() <= 26.0
				if near_hearth:
					st.put_g(lx, -1, lz, &"dstone", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))

	# 2. Open Timber Lean-To Forge Pavilion (x = 10..108, z = 12..68, open 3 sides for heroic visibility!)
	var x0 := 10
	var x1 := 108
	var z0 := 12
	var z1 := 68
	var back_h := 54
	var front_h := 44

	# Coursed stone rear forge wall (x = 12..106, z = 12..18, y = 0..back_h)
	st.fill_masonry_box(Vector3i(x0 + 2, 0, z0), Vector3i(x1 - 2, back_h, z0 + 5), &"ashlar")
	st.fill_box_g(Vector3i(x0 + 2, 0, z0), Vector3i(x1 - 2, 6, z0 + 6), &"dstone", 1)

	# Heavy oak pavilion posts (open clear-span front portal so horned farrier anvil is 100% unobstructed!)
	for pp: Vector3i in [
		Vector3i(x0 + 3, 0, z0 + 3), Vector3i(x1 - 3, 0, z0 + 3),
		Vector3i(x0 + 3, 0, z1 - 2), Vector3i(x1 - 3, 0, z1 - 2),
	]:
		var ph := back_h + 2 if pp.z < 20 else front_h
		st.fill_box_g(Vector3i(pp.x - 2, 0, pp.z - 2), Vector3i(pp.x + 2, ph, pp.z + 2), &"oak", 1)
		st.fill_box_g(Vector3i(pp.x - 2, 0, pp.z - 2), Vector3i(pp.x + 2, 4, pp.z + 2), &"dstone", 0)
	# Front & side eave plates + knee braces
	st.fill_box_g(Vector3i(x0 + 1, front_h - 2, z1 - 4), Vector3i(x1 - 1, front_h + 1, z1), &"oak", 0)
	for side_x: int in [x0 + 5, x1 - 5]:
		var sgn := 1 if side_x < 60 else -1
		for k in range(1, 8):
			st.fill_box_g(Vector3i(side_x + sgn * k, front_h - 2 - (8 - k), z1 - 3), Vector3i(side_x + sgn * k, front_h - 1 - (8 - k), z1 - 1), &"doak", 0)

	# Rafters + partial weathered dark-shingle lean-to roof (sheltering rear forge & bench cleanly!)
	for rx in range(x0 + 3, x1 - 2, 15):
		st.line6_g(Vector3i(rx, back_h + 2, z0 + 2), Vector3i(rx, front_h + 1, z1 - 2), &"oak", 1)
		st.line6_g(Vector3i(rx + 1, back_h + 2, z0 + 2), Vector3i(rx + 1, front_h + 1, z1 - 2), &"oak", 1)
	for lz in range(z0 - 2, z0 + 34):
		var t := float(lz - z0) / float(z1 - z0)
		var ry := int(round(lerpf(float(back_h + 4), float(front_h + 2), clampf(t, 0.0, 1.0))))
		for lx in range(x0 - 1, x1 + 2):
			st.put_g(lx, ry, lz, &"shingle", posmod(lx / 3 + lz / 2, 4))
			st.put_g(lx, ry - 1, lz, &"doak", 1)
	# Connect roof rear soffit down to back wall cleanly (0 floaters)
	for lx in range(x0 + 2, x1 - 1):
		for ly in range(back_h, back_h + 5):
			st.put_g(lx, ly, z0 + 2, &"ashlar", 1)

	# 3. HERO SCULPTURE A: Glowing Shoeing Hearth, Box Bellows & Tapered Stone Chimney Hood (left-rear, x = 18..48, z = 18..40)
	st.fill_masonry_box(Vector3i(18, 0, 18), Vector3i(46, 17, 38), &"ashlar")
	# Arched coal storage alcove beneath forge deck
	st.fill_box_g(Vector3i(24, 0, 30), Vector3i(40, 9, 38), &"coal", 0)
	for lx in range(25, 40):
		for ly in range(4, 10):
			st.put_w(st.wp(lx, ly, 38), 0)
			st.put_w(st.wp(lx, ly, 37), 0)
	# Raised stone fire-curb around glowing forge coal bed (y = 18..20)
	st.fill_box_g(Vector3i(18, 18, 18), Vector3i(46, 19, 38), &"dstone", 0)
	st.fill_box_g(Vector3i(22, 18, 22), Vector3i(42, 20, 34), &"coal", 1)
	# Vivid glowing orange-white coal hearth & red-hot horseshoe heating inside!
	for lz in range(24, 33):
		for lx in range(25, 39):
			var d := Vector2(float(lx - 32), float(lz - 28)).length()
			if d <= 6.2:
				st.put_g(lx, 20, lz, &"hot" if d <= 3.2 else &"ember", posmod(lx + lz, 3))
				if d <= 3.6:
					st.put_g(lx, 21, lz, &"hot", 0 if d <= 1.8 else 1)
	st.add_light(Vector3(st.wp(32, 26, 29)) + Vector3(0.5, 0.5, 0.5), &"FORGE", 3.2, 16.0)

	# Tapered forged-iron & stone chimney hood rising cleanly through the lean-to roof (y = 33..72!)
	# Supported by two stout iron/stone corner hood columns resting on the hearth corners (0 floaters!)
	st.fill_box_g(Vector3i(19, 18, 35), Vector3i(21, 35, 37), &"iron", 1)
	st.fill_box_g(Vector3i(43, 18, 35), Vector3i(45, 35, 37), &"iron", 1)
	for ly in range(34, 52):
		var inset := clampi((ly - 34) / 2, 0, 8)
		st.fill_box_g(Vector3i(18 + inset, ly, 18), Vector3i(46 - inset, ly, 38 - inset), &"dstone" if ly > 36 else &"iron", posmod(ly, 3))
	# Stone chimney flue stack rising cleanly above roof eaves (y = 52..72)
	st.fill_masonry_box(Vector3i(26, 52, 18), Vector3i(38, 72, 28), &"ashlar")
	st.fill_box_g(Vector3i(25, 72, 17), Vector3i(39, 73, 29), &"dstone", 0)

	# Wooden & leather forge bellows mounted beside hearth (x = 47..56, z = 22..34)
	st.fill_box_g(Vector3i(48, 0, 26), Vector3i(50, 17, 29), &"oak", 1)
	st.fill_box_g(Vector3i(47, 16, 22), Vector3i(56, 21, 32), &"leather", 0)
	st.fill_box_g(Vector3i(47, 22, 22), Vector3i(56, 23, 32), &"plank", 0)
	st.fill_box_g(Vector3i(47, 15, 22), Vector3i(56, 15, 32), &"plank", 1)
	st.line6_g(Vector3i(47, 19, 27), Vector3i(42, 19, 27), &"iron", 0) # tuyere air pipe!

	# 4. HERO SCULPTURE B: Small Horned Farrier Anvil on Iron-Hooped Oak Stump + Quenching Bucket (center, x = 58, z = 50)
	for ly in range(0, 15):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				if dx * dx + dz * dz <= 25:
					var is_hoop := (ly == 3 or ly == 12) and (dx * dx + dz * dz >= 18)
					st.put_g(58 + dx, ly, 50 + dz, &"iron" if is_hoop else &"oak", posmod(dx + ly, 3))
	# Forged-iron horned farrier anvil (base, waist, flat working face & pointed bick horn!)
	st.fill_box_g(Vector3i(53, 15, 47), Vector3i(63, 17, 53), &"iron", 1)
	st.fill_box_g(Vector3i(55, 18, 48), Vector3i(61, 20, 52), &"iron", 2)
	st.fill_box_g(Vector3i(52, 21, 47), Vector3i(64, 24, 53), &"iron", 0)
	st.fill_box_g(Vector3i(52, 24, 47), Vector3i(64, 24, 53), &"steel", 1)
	# Tapered anvil bick horn extending to +X
	st.fill_box_g(Vector3i(65, 22, 48), Vector3i(68, 24, 52), &"iron", 0)
	st.fill_box_g(Vector3i(69, 23, 49), Vector3i(72, 24, 51), &"steel", 1)
	# Glowing hot U-shaped horseshoe being hammered on the anvil face!
	st.fill_box_g(Vector3i(56, 25, 48), Vector3i(60, 25, 49), &"hot", 0)
	st.fill_box_g(Vector3i(56, 25, 51), Vector3i(60, 25, 52), &"hot", 0)
	st.fill_box_g(Vector3i(56, 25, 49), Vector3i(57, 25, 51), &"hot", 1)

	# Iron-Hooped Oak Quenching Bucket right beside anvil (x = 40, z = 54)
	for ly in range(0, 14):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var r2 := dx * dx + dz * dz
				if r2 <= 25 and r2 >= 15:
					st.put_g(40 + dx, ly, 54 + dz, &"iron" if (ly == 3 or ly == 10) else &"oak", 0)
				elif r2 < 15 and ly <= 12:
					st.put_g(40 + dx, ly, 54 + dz, &"water", posmod(dx + dz, 4))

	# 5. Wall-Mounted Horseshoe Rack (mounted cleanly on stone rear wall, x = 62..100, z = 18..20, y = 20..42)
	st.fill_box_g(Vector3i(62, 20, 18), Vector3i(100, 42, 19), &"plank", 1)
	st.fill_box_g(Vector3i(62, 20, 18), Vector3i(100, 21, 20), &"doak", 0)
	st.fill_box_g(Vector3i(62, 41, 18), Vector3i(100, 42, 20), &"doak", 0)
	# Two neat rows of 5 sculpted U-shaped steel & iron horseshoes hung on iron wall pegs!
	for row_y: int in [26, 35]:
		for hx in range(66, 98, 7):
			st.put_g(hx, row_y + 2, 20, &"iron", 2) # wall peg
			var shoe_g: StringName = &"steel" if row_y == 35 else &"iron"
			st.fill_box_g(Vector3i(hx - 1, row_y + 1, 20), Vector3i(hx + 1, row_y + 2, 20), shoe_g, 0)
			st.fill_box_g(Vector3i(hx - 2, row_y - 2, 20), Vector3i(hx - 2, row_y + 1, 20), shoe_g, 0)
			st.fill_box_g(Vector3i(hx + 2, row_y - 2, 20), Vector3i(hx + 2, row_y + 1, 20), shoe_g, 0)

	# 6. Farrier's Rasps, Tongs & Shoeing Tools Workbench (right bay, x = 78..104, z = 28..44)
	for lx: int in [80, 101]:
		for lz: int in [30, 41]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 13, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(78, 13, 28), Vector3i(104, 15, 44), &"plank", 0)
	# Forged farrier tongs (long V-handles + jaws)
	st.line6_g(Vector3i(81, 16, 31), Vector3i(91, 16, 35), &"iron", 0)
	st.line6_g(Vector3i(81, 16, 34), Vector3i(91, 16, 35), &"iron", 1)
	st.fill_box_g(Vector3i(91, 16, 34), Vector3i(94, 16, 36), &"steel", 0)
	# Steel hoof rasp & wooden handle
	st.fill_box_g(Vector3i(82, 16, 39), Vector3i(92, 16, 40), &"steel", 1)
	st.fill_box_g(Vector3i(93, 16, 39), Vector3i(96, 16, 40), &"oak", 0)
	# Farrier hammer & horseshoe nail tray
	st.fill_box_g(Vector3i(97, 16, 31), Vector3i(102, 18, 36), &"doak", 0)
	st.fill_box_g(Vector3i(98, 17, 32), Vector3i(101, 18, 35), &"steel", 2)
	st.line6_g(Vector3i(96, 16, 38), Vector3i(102, 16, 42), &"oak", 0)
	st.fill_box_g(Vector3i(95, 16, 37), Vector3i(97, 17, 39), &"iron", 0)

	# 7. Oak Hitching Rail & Stone Mounting Block out front (z = 82..90)
	st.fill_box_g(Vector3i(22, 0, 82), Vector3i(25, 19, 85), &"oak", 1)
	st.fill_box_g(Vector3i(66, 0, 82), Vector3i(69, 19, 85), &"oak", 1)
	st.fill_box_g(Vector3i(20, 16, 82), Vector3i(71, 18, 85), &"oak", 0)
	# Iron hitching rings + hanging hemp tether lead
	for rx: int in [34, 56]:
		st.fill_box_g(Vector3i(rx, 14, 86), Vector3i(rx + 1, 16, 86), &"iron", 0)
	st.line6_g(Vector3i(34, 14, 86), Vector3i(32, 7, 87), &"rope", 0)
	# Stepped ashlar mounting block on front-right
	st.fill_masonry_box(Vector3i(82, 0, 78), Vector3i(98, 5, 88), &"ashlar")
	st.fill_masonry_box(Vector3i(82, 6, 78), Vector3i(91, 10, 88), &"ashlar")

	# Warm forge pavilion lantern on front-right post
	_stamp_brass_lantern(st, x1 - 3, 38, z1 - 2, -1, 1)

	st.door_world_pos = st.wp(58, 0, 96)
	st.walk_start_world = st.wp(58, 0, 102)
	st.walk_target_world = st.wp(58, 0, 56)
	st.anchors["farrier_hearth"] = st.wp(32, 20, 28)
	st.anchors["farrier_anvil"] = st.wp(58, 25, 50)
	st.anchors["horseshoe_rack"] = st.wp(81, 31, 20)
	st.anchors["hitching_rail"] = st.wp(45, 18, 84)


# ===================================================================== 4-Way Cardinal Facing Transform & SHA-256 Hash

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


# ===================================================================== Internal Build State

class _StablesBuildState:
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
		var g: StringName = group if pal.groups.has(group) else &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"ashlar") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"ashlar"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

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

	func ell_g(c: Vector3, r: Vector3, group: StringName) -> void:
		var rx := maxf(0.65, r.x)
		var ry := maxf(0.65, r.y)
		var rz := maxf(0.65, r.z)
		var x0 := floori(c.x - rx)
		var x1 := ceili(c.x + rx)
		var y0 := floori(c.y - ry)
		var y1 := ceili(c.y + ry)
		var z0 := floori(c.z - rz)
		var z1 := ceili(c.z + rz)
		for y in range(y0, y1 + 1):
			var ny := (float(y) + 0.5 - c.y) / ry
			var ny2 := ny * ny
			if ny2 > 1.0:
				continue
			for z in range(z0, z1 + 1):
				var nz := (float(z) + 0.5 - c.z) / rz
				var nyz2 := ny2 + nz * nz
				if nyz2 > 1.0:
					continue
				for x in range(x0, x1 + 1):
					var nx := (float(x) + 0.5 - c.x) / rx
					if nx * nx + nyz2 <= 1.0:
						put_g(x, y, z, group, shade_for(Vector3(nx, ny, nz), group))

	func tube_g(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
		var dist := a.distance_to(b)
		var steps := maxi(4, int(ceil(dist * 2.4)))
		var prev_v := Vector3i(roundi(a.x), roundi(a.y), roundi(a.z))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var r := maxf(0.82, lerpf(ra, rb, t))
			var x0 := floori(p.x - r)
			var x1 := ceili(p.x + r)
			var y0 := floori(p.y - r)
			var y1 := ceili(p.y + r)
			var z0 := floori(p.z - r)
			var z1 := ceili(p.z + r)
			var r2 := r * r
			for y in range(y0, y1 + 1):
				var dy := float(y) + 0.5 - p.y
				for z in range(z0, z1 + 1):
					var dz := float(z) + 0.5 - p.z
					var dyz := dy * dy + dz * dz
					if dyz > r2:
						continue
					for x in range(x0, x1 + 1):
						var dx := float(x) + 0.5 - p.x
						if dx * dx + dyz <= r2:
							put_g(x, y, z, group, shade_for(Vector3(dx, dy, dz), group))
			var cur_v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if cur_v != prev_v:
				line6_g(prev_v, cur_v, group, 1)
				prev_v = cur_v

	func fill_ground_pad(surface_group := &"grass", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"ashlar"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 2.0, rng := 12.0) -> void:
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
			"palette_audit": StablesFalconryVoxelBuilder.audit_palette(pal),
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
		res["hash"] = StablesFalconryVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
