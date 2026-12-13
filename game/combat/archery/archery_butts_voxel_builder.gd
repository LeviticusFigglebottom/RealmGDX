class_name ArcheryButtsVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Shire Archery Butts, Seasoned Yew Bowyers,
## Goose-Feather Fletchers, Popinjay Crossbow Guilds & Border Barbican Arrow-Loops
## (`game/combat/archery/`).
##
## Exact 4 richly sculpted medieval archery & fletching voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `shire_sunday_archery_butts`       — Sunlit emerald Shire village green lined with twin earthen
##                                           turf-mound butts topped with concentric straw-and-painted
##                                           target bosses bristling with feathered arrows, wooden
##                                           shooting-line stakes, sheaf-arrow rack, timber bow-stand
##                                           & live 100% RoT `HeraldryGenerator` Shire banner!
##   2. `yew_bowyer_and_fletcher_loft`     — Cutaway half-timbered artisan workshop with a notched oak
##                                           tillering tree flexing a curved 120-lb heartwood/sapwood
##                                           Alpine yew longbow stave, horn-nock shaping shave-horse,
##                                           bundles of white goose-wing fletching feathers, 2-year
##                                           seasoned yew stave racks & glowing boiling hide-glue pot!
##   3. `popinjay_crossbow_festival_mast`  — Towering spiral-painted timber guild mast crowned by a
##                                           brightly painted carved wooden Popinjay Bird target ringed
##                                           with matte guild ribbons (§3.4), wooden crossbow shooting
##                                           pavilion with steel windlass arbalests & gilded Silver
##                                           Popinjay trophy plinth!
##   4. `border_arrow_loop_barbican_post`  — Crenellated ashlar border tower battlement with deeply
##                                           splayed cruciform arrow-slit embrasures, stacked oak
##                                           barrels of steel bodkin war-arrows, open spare beeswaxed
##                                           silk bowstring chest & glowing lookout signal brazier!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture shire & guild banners
##   - 100% deterministic (ZERO raw RNG, ZERO player singletons, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_DIORAMAS: Array[StringName] = [
	&"shire_sunday_archery_butts",
	&"yew_bowyer_and_fletcher_loft",
	&"popinjay_crossbow_festival_mast",
	&"border_arrow_loop_barbican_post",
]

const LOT_SIZES := {
	&"shire_sunday_archery_butts":      Vector3i(132, 76, 118),
	&"yew_bowyer_and_fletcher_loft":    Vector3i(128, 86, 118),
	&"popinjay_crossbow_festival_mast": Vector3i(126, 98, 120),
	&"border_arrow_loop_barbican_post": Vector3i(126, 92, 118),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.76, 0.55)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, banner, ribbon, canopy, quiver-cloth, bowstring & velvet group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canopy_crimson",
	&"canopy_cream",
	&"ribbon_crimson",
	&"ribbon_gold",
	&"ribbon_azure",
	&"velvet_emerald",
	&"silk_string",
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

## Curated medieval archery, bowyery, fletching & Schützenfest palette (~178 entries including 7 Heraldry tinctures, < 255).
const _ARCHERY_PALETTE_GROUPS := [
	# Village green turf, earthen butts, clover/meadow flowers, gravel path & border masonry (38)
	[&"meadow_grass",   ["#4b8832", "#3b7226", "#5c9c3f", "#305e1e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"turf_mound",     ["#43782c", "#356422", "#528a36", "#644b32"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"earth_soil",     ["#6e4f34", "#5a3f28", "#805e40", "#4a3320"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wildflower",     ["#f4e86a", "#f4f0e4", "#d64844", "#5c86dc"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"hedge_leaf",     ["#2c5a20", "#204617", "#386e2a"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"limestone",      ["#dcd1bc", "#cabfa8", "#b6aa92", "#eae0cd"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#a49c8e", "#8f887b", "#7a7468", "#b8b0a2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#5d5952", "#4b4842", "#6e6960"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#77736a", "#656159", "#89847a", "#53504a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#8c8476", "#787064"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",        ["#d6be94", "#c4ac82", "#e2cca4"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"roof_tile",      ["#a44c34", "#8a3e28", "#b85c42", "#743220"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",          ["#2b2926", "#211f1d", "#35332f"],            0.0, false, VoxelPalette.Surface.STONE],

	# Seasoned Alpine Yew (heartwood + sapwood), Oak, Plank, Straw Target Boss, Goose Feathers & Beeswax (42)
	[&"oak",            ["#7a5430", "#644324", "#4f341b", "#8f653d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#48301b", "#362212", "#26180c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#a87c4c", "#926a40", "#7c5833", "#bc8f5c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"yew_heartwood",  ["#b45224", "#984018", "#ca6432", "#7c3212"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"yew_sapwood",    ["#ebd5a2", "#d8be86", "#f5e4bc"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"arrow_ash",      ["#d8be8e", "#c2a674", "#e8d2a6"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"horn_dark",      ["#2a2422", "#3e3632", "#1a1615"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw_gold",     ["#d8b458", "#c29c42", "#e8c870", "#a88430"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"goose_feather",  ["#faf8f2", "#e8e4da", "#d4cfc2"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"beeswax_gold",   ["#eab83c", "#d29e26", "#f8cc5c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hide_glue",      ["#c47822", "#9e5c16", "#de9034"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather_brown",  ["#6e3e20", "#562f16", "#844d2a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"parchment",      ["#f5ecd2", "#e2d4b0", "#ccb990"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"ink_sepia",      ["#2e221a", "#4a382c"],                       0.0, false, VoxelPalette.Surface.MATTE],

	# Crisp Concentric Target Rings & Painted Popinjay Bird Carving (22)
	[&"target_white",   ["#f6f2e8", "#e2dcd0"],                       0.0, false, VoxelPalette.Surface.MATTE],
	[&"target_black",   ["#24242a", "#363640"],                       0.0, false, VoxelPalette.Surface.MATTE],
	[&"target_azure",   ["#245ca8", "#3472c2", "#184480"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"target_crimson", ["#bc2428", "#d6383c", "#92181c"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"target_gold",    ["#f2c42c", "#ffd852", "#c89c18"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"popinjay_green", ["#1e8e46", "#2eb05c", "#146a32", "#46ca72"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"popinjay_red",   ["#cc282c", "#e43e42", "#9e1c20"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"mast_cream",     ["#f2ead6", "#dfd4bc", "#cbc0a6"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Forged Steel Bodkins, Windlass Arbalest Prods, Silver Popinjay Medallion & Brass (20)
	[&"steel",          ["#8e98a6", "#747e8c", "#adb6c4", "#5c6470"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",           ["#464b54", "#353942", "#262930", "#5a606c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",         ["#e0e8f4", "#c0cedd", "#9aa9bc", "#f4f8fe"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#e4b644", "#c6962a", "#9c721a", "#f4ce66"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#fce274", "#e6bc36", "#bc9018", "#fff2a8"], 0.0, false, VoxelPalette.Surface.METAL],

	# Matte Non-Swaying Festival Cloth, Pavilion Canopies, Guild Ribbons & Beeswaxed Silk Bowstring (§3.4!) (25)
	[&"canopy_crimson", ["#a42228", "#c2343a", "#7c161c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_cream",   ["#f4ecd8", "#e2d8c0", "#ccc0a6"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ribbon_crimson", ["#b8242a", "#d4383e", "#8c181e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ribbon_gold",    ["#deb234", "#f0ca54", "#b28a1e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ribbon_azure",   ["#204e90", "#3266b0", "#16386c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_emerald", ["#1d6238", "#2a7c4a", "#134626"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_string",    ["#f2e2b2", "#dec88e"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",      ["#b29664", "#92784c"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d6a82e", "#efd468", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Hide-Glue Hearth Coals, Barbican Lookout Brazier & Loft Window (6)
	[&"ember_glow",     ["#ffae2c", "#ff5e18"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"flame_core",     ["#fff092", "#ffbe38"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"window_warm",    ["#ffe296", "#f0be60"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"archery_butts", "butts", "sunday_butts", "shire_butts":
			return &"shire_sunday_archery_butts"
		"bowyer", "fletcher", "bowyer_loft", "fletcher_loft", "tillering_loft":
			return &"yew_bowyer_and_fletcher_loft"
		"popinjay", "popinjay_mast", "crossbow_mast", "schutzenfest":
			return &"popinjay_crossbow_festival_mast"
		"barbican", "arrow_loop", "border_barbican", "border_post":
			return &"border_arrow_loop_barbican_post"
	return &"shire_sunday_archery_butts"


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
static func make_archery_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"shire_archery_militia"
	for row: Array in _ARCHERY_PALETTE_GROUPS:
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


static func _resolve_shire_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Shire Yeomen of Oakhaven", "culture": "hearthfolk", "division": "chevron", "f1": "vert", "f2": "or", "charge": "stag", "ct": "argent"},
		{"name": "Free-City Crossbow Brotherhood", "culture": "imperial", "division": "cross", "f1": "gules", "f2": "argent", "charge": "crown", "ct": "azure"},
		{"name": "Marcher Border Wardens", "culture": "hearthfolk", "division": "quarterly", "f1": "azure", "f2": "or", "charge": "tower", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("shire_id", p_seed * 29 + 811 + fallback_idx * 53), p_seed * 29 + 811 + fallback_idx * 53)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "archery_guild",
		"entity_name": String(spec.get("shire_name", df["name"])),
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
	return &"her_vert"


## Pure deterministic planner for all 4 medieval archery & fletching voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"shire_sunday_archery_butts")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8401))), 8401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(132, 76, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_shire_arms(spec, p_seed, "arms", 0)
	var arms_guild := _resolve_shire_arms(spec, p_seed + 19, "arms_guild", 1)
	var arms_border := _resolve_shire_arms(spec, p_seed + 37, "arms_border", 2)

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
		"arms_guild": arms_guild,
		"arms_border": arms_border,
		"shire_name": String(arms.get("entity_name", "Shire Yeomen of Oakhaven")),
	}


## Builds the planned archery diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_archery_palette()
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
		var st := _ArcheryBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ArcheryBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _ArcheryBuildState) -> void:
	match did:
		&"shire_sunday_archery_butts":
			_build_shire_sunday_archery_butts(st)
		&"yew_bowyer_and_fletcher_loft":
			_build_yew_bowyer_and_fletcher_loft(st)
		&"popinjay_crossbow_festival_mast":
			_build_popinjay_crossbow_festival_mast(st)
		&"border_arrow_loop_barbican_post":
			_build_border_arrow_loop_barbican_post(st)


# ===================================================================== Shared Heraldic & Archery Prop Stamps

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


## Freestanding grounded timber-and-iron Heraldic Guild Standard (0 floaters, matte non-swaying cloth §3.4).
static func _stamp_freestanding_banner(
	st: _ArcheryBuildState,
	cx: int,
	cz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 24
) -> void:
	# Grounded stone socket base
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, 2, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx - 1, 3, cz - 1), Vector3i(cx + 1, 4, cz + 1), &"iron", 0)
	# Vertical oak banner pole
	st.fill_box_g(Vector3i(cx, 0, cz), Vector3i(cx + 1, pole_h, cz + 1), &"doak", 0)
	# Gilded spear-tip finial
	st.fill_box_g(Vector3i(cx, pole_h + 1, cz), Vector3i(cx + 1, pole_h + 4, cz + 1), &"gold", 0)
	st.put_g(cx, pole_h + 5, cz, &"gold", 1)

	var top_y := pole_h - 3
	# Iron crossbar directly attached to the pole
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y, cz + 1), Vector3i(cx + half_w + 2, top_y + 1, cz + 2), &"iron", 0)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y, cz + 1), Vector3i(fx, top_y + 1, cz + 2), &"gold", 0)

	_fill_banner_cloth_z(st, cx, top_y - 1, cz + 2, arms, half_w, cloth_h)


## Wall-mounted Heraldic Banner anchored solidly into `z_wall` (0 floaters!).
static func _stamp_wall_banner(
	st: _ArcheryBuildState,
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


static func _fill_banner_cloth_z(
	st: _ArcheryBuildState,
	cx: int,
	top_cloth_y: int,
	z_cloth: int,
	arms: Dictionary,
	half_w: int,
	cloth_h: int
) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "vert")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var charge := String(arms.get("charge", "stag")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 6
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
			st.put_g(lx, ly, z_cloth, grp, sh)
			if proud:
				st.put_g(lx, ly, z_cloth + 1, grp, sh)


## Stamps a 6-connected feathered medieval arrow sticking out of a target or rack (ZERO floaters!).
static func _stamp_embedded_arrow(
	st: _ArcheryBuildState,
	tip_pos: Vector3i,
	shaft_len: int,
	dz_dir: int = 1,
	dy_rise: int = 1,
	fletch_g: StringName = &"goose_feather",
	whip_g: StringName = &"target_crimson"
) -> void:
	var tail_start := Vector3i(tip_pos.x, tip_pos.y + dy_rise, tip_pos.z + dz_dir * maxi(2, shaft_len - 4))
	var nock_pos := Vector3i(tip_pos.x, tip_pos.y + dy_rise, tip_pos.z + dz_dir * shaft_len)
	# Steel head collar anchored inside/against target surface, 6-connected shaft + level fletching tail (0 floaters!)
	st.put_g(tip_pos.x, tip_pos.y, tip_pos.z, &"steel", 0)
	st.line6_g(tip_pos, tail_start, &"arrow_ash", 0)
	st.line6_g(tail_start, nock_pos, &"arrow_ash", 0)
	# Crisp 3-vane white goose-feather fletchings & scarlet silk whipping right before the nock
	for step_back: int in [1, 2, 3]:
		var fz := nock_pos.z - dz_dir * step_back
		st.put_g(nock_pos.x, nock_pos.y + 1, fz, fletch_g, 0)
		st.put_g(nock_pos.x - 1, nock_pos.y, fz, fletch_g, 1)
		st.put_g(nock_pos.x + 1, nock_pos.y, fz, fletch_g, 1)
	st.put_g(nock_pos.x, nock_pos.y, nock_pos.z - dz_dir * 4, whip_g, 0)
	st.put_g(nock_pos.x, nock_pos.y, nock_pos.z, &"horn_dark", 0)


## Stamps an oak barrel packed with vertical steel-bodkin war-arrows (100% grounded).
static func _stamp_bodkin_arrow_barrel(st: _ArcheryBuildState, cx: int, cz: int, base_y: int = 0) -> void:
	for ly in range(base_y, base_y + 16):
		var r_sq := 30 if (ly >= base_y + 4 and ly <= base_y + 11) else 25
		var is_hoop := (ly == base_y + 2 or ly == base_y + 6 or ly == base_y + 11 or ly == base_y + 14)
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				var d2 := dx * dx + dz * dz
				if d2 <= r_sq:
					if ly == base_y or d2 >= r_sq - 10:
						var grp: StringName = &"iron" if (is_hoop and d2 >= r_sq - 6) else &"oak"
						st.put_g(cx + dx, ly, cz + dz, grp, posmod(dx + dz, 3))
					elif ly < base_y + 13:
						st.put_g(cx + dx, ly, cz + dz, &"doak", 1)
	# Bristling sheaf of 24+ vertical bodkin war-arrows rising out of the barrel
	var offsets := [
		[-3, -2], [-1, -3], [1, -3], [3, -2],
		[-3, 0], [-1, -1], [0, 0], [2, -1], [3, 1],
		[-2, 2], [0, 2], [2, 2], [-1, 3], [1, 3],
	]
	for idx in offsets.size():
		var ox: int = offsets[idx][0]
		var oz: int = offsets[idx][1]
		var h_extra := posmod(idx * 3, 4)
		var top_y := base_y + 22 + h_extra
		st.fill_box_g(Vector3i(cx + ox, base_y + 10, cz + oz), Vector3i(cx + ox, top_y - 3, cz + oz), &"arrow_ash", 0)
		# Crisp goose-feather vanes + bodkin steel point alternating for visual texture
		if posmod(idx, 3) == 0:
			st.fill_box_g(Vector3i(cx + ox, top_y - 2, cz + oz), Vector3i(cx + ox, top_y, cz + oz), &"steel", 2)
		else:
			st.put_g(cx + ox, top_y - 3, cz + oz, &"target_crimson", 0)
			st.fill_box_g(Vector3i(cx + ox, top_y - 2, cz + oz), Vector3i(cx + ox, top_y, cz + oz), &"goose_feather", 0)
			st.put_g(cx + ox + (1 if ox >= 0 else -1), top_y - 1, cz + oz, &"goose_feather", 1)


# ===================================================================== 1. Shire Sunday Archery Butts

static func _build_shire_sunday_archery_butts(st: _ArcheryBuildState) -> void:
	var lot := st.lot
	var cx := lot.x / 2  # 66
	st.fill_ground_pad(&"meadow_grass", &"earth_soil")

	# Sunlit emerald village green with wildflowers, clover patches & beaten dirt shooting lane
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var h := posmod(lx * 37 + lz * 73, 100)
			if lx >= cx - 10 and lx <= cx + 10 and lz >= 38 and lz <= lot.z - 10:
				# Central stone-and-earth yeoman approach walk
				st.put_g(lx, -1, lz, &"earth_soil" if h < 72 else &"cobble", posmod(lx + lz, 3))
			elif h == 7 or h == 41:
				st.put_g(lx, 0, lz, &"wildflower", posmod(lx * 3 + lz, 4))

	# Trim rustic timber paddock railing fencing the back & flanks of the archery butts green
	for lx in range(8, lot.x - 8):
		if posmod(lx - 8, 12) == 0 or lx == lot.x - 9:
			st.fill_box_g(Vector3i(lx, 0, 8), Vector3i(lx + 1, 13, 9), &"oak", 1)
		st.put_g(lx, 5, 8, &"plank", 0)
		st.put_g(lx, 10, 8, &"plank", 1)
	for side_x: int in [8, lot.x - 10]:
		for lz in range(8, lot.z - 12):
			if posmod(lz - 8, 14) == 0 or lz == lot.z - 13:
				st.fill_box_g(Vector3i(side_x, 0, lz), Vector3i(side_x + 1, 12, lz + 1), &"oak", 1)
			st.put_g(side_x, 5, lz, &"plank", 0)
			st.put_g(side_x, 10, lz, &"plank", 1)

	# Lush hedge border behind the twin earthen butts for vivid emerald silhouette contrast (100% grounded!)
	for lx in range(12, lot.x - 12):
		for lz in range(10, 15):
			var hh := 10 + posmod(lx * 13 + lz * 7, 5)
			for ly in range(0, hh):
				st.put_g(lx, ly, lz, &"hedge_leaf", posmod(lx + ly + lz, 3))

	# TWIN EARTHEN TURF-MOUND BUTTS topped with large Concentric Straw-and-Painted Target Bosses!
	var butt_centers := [cx - 26, cx + 26]  # x = 40 and x = 92
	for bi in butt_centers.size():
		var bx: int = butt_centers[bi]
		var bz := 27
		# Timber cribbing back-stop framing the rear of the earthen turf mound
		st.fill_box_g(Vector3i(bx - 18, 0, bz - 11), Vector3i(bx + 18, 28, bz - 9), &"doak", 0)
		for px in range(bx - 16, bx + 17, 8):
			st.fill_box_g(Vector3i(px, 0, bz - 12), Vector3i(px + 1, 31, bz - 8), &"oak", 0)

		# Sculpted trapezoidal earthen turf-mound butt rising from ground (y=0..30)
		for ly in range(0, 31):
			var hw := 18 - (ly * 5) / 30
			var z_front := bz + 10 - (ly * 6) / 30
			var z_back := bz - 8
			for lz in range(z_back, z_front + 1):
				for lx in range(bx - hw, bx + hw + 1):
					var is_outer := (ly >= 28 or lz == z_front or lx == bx - hw or lx == bx + hw)
					var grp: StringName = &"turf_mound" if is_outer else &"earth_soil"
					if ly >= 28:
						grp = &"meadow_grass"
					st.put_g(lx, ly, lz, grp, posmod(lx + ly + lz, 4))

		# Timber A-frame roofed rain-hood over the top of each turf butt (posts grounded deep into mound!)
		st.fill_box_g(Vector3i(bx - 13, 20, bz - 8), Vector3i(bx - 12, 38, bz - 7), &"oak", 0)
		st.fill_box_g(Vector3i(bx + 12, 20, bz - 8), Vector3i(bx + 13, 38, bz - 7), &"oak", 0)
		st.fill_box_g(Vector3i(bx - 13, 20, bz + 2), Vector3i(bx - 12, 37, bz + 3), &"oak", 0)
		st.fill_box_g(Vector3i(bx + 12, 20, bz + 2), Vector3i(bx + 13, 37, bz + 3), &"oak", 0)
		for ry in range(0, 6):
			var rz0 := bz - 9 + ry
			var rz1 := bz + 7 - ry
			st.fill_box_g(Vector3i(bx - 17, 36 + ry, rz0), Vector3i(bx + 17, 36 + ry, rz1), &"roof_tile", posmod(ry, 3))

		# CONCENTRIC STRAW-AND-PAINTED TARGET BOSS mounted proudly on front of the earthen butt!
		var tcy := 15
		var tcz := bz + 8
		var r_outer := 12
		for dy in range(-r_outer, r_outer + 1):
			for dx in range(-r_outer, r_outer + 1):
				var d2 := dx * dx + dy * dy
				if d2 > r_outer * r_outer + 3:
					continue
				# Thick coiled straw boss backing seated firmly into the turf mound (0 floaters!)
				st.fill_box_g(Vector3i(bx + dx, tcy + dy, tcz - 3), Vector3i(bx + dx, tcy + dy, tcz + 1), &"straw_gold", posmod(dx + dy, 3))
				# Crisp high-contrast concentric target rings on front face (z = tcz + 2)
				var r_dist := sqrt(float(d2))
				var ring_g: StringName = &"straw_gold"
				if r_dist <= 2.2:
					ring_g = &"target_gold"
				elif r_dist <= 4.3:
					ring_g = &"target_crimson"
				elif r_dist <= 6.5:
					ring_g = &"target_azure"
				elif r_dist <= 8.6:
					ring_g = &"target_black"
				elif r_dist <= 10.6:
					ring_g = &"target_white"
				else:
					ring_g = &"straw_gold"
				st.put_g(bx + dx, tcy + dy, tcz + 2, ring_g, 0)
		# Central clout brass pin
		st.put_g(bx, tcy, tcz + 3, &"brass", 0)

		# Bristling Feathered Arrows cleanly framing the golden bullseye & concentric rings!
		var hits := [
			[1, 1, 13, 2], [-3, 2, 12, 1], [4, -2, 13, 2],
			[-5, -3, 12, 1], [3, 5, 11, 2],
		] if bi == 0 else [
			[-1, 1, 13, 2], [3, 2, 12, 2], [-4, -2, 13, 1],
			[5, -3, 12, 1], [-2, 6, 11, 2],
		]
		for hv: Array in hits:
			var ax := bx + int(hv[0])
			var ay := tcy + int(hv[1])
			_stamp_embedded_arrow(st, Vector3i(ax, ay, tcz + 2), int(hv[2]), 1, int(hv[3]), &"goose_feather", &"target_crimson")

	# Central Shire Heraldic Banner Standard standing proudly between the twin butts!
	_stamp_freestanding_banner(st, cx, 26, 56, st.plan["arms"] as Dictionary, 8, 26)

	# Mid-range Clout Distance Marker Stakes (60 yd / 100 yd / 200m Clout markers)
	for mz: int in [54, 72]:
		for mx: int in [22, lot.x - 24]:
			st.fill_box_g(Vector3i(mx, 0, mz), Vector3i(mx + 1, 11, mz + 1), &"oak", 0)
			st.fill_box_g(Vector3i(mx - 1, 9, mz), Vector3i(mx + 2, 12, mz + 1), &"target_white", 0)
			st.put_g(mx, 10, mz + 1, &"target_crimson", 0)

	# WOODEN SHOOTING-LINE STAKES & CHALKED MARKER BEAM (z = 84..94)
	var shoot_z := 86
	st.fill_box_g(Vector3i(18, 0, shoot_z), Vector3i(lot.x - 19, 1, shoot_z + 1), &"target_white", 0)
	for sx in range(20, lot.x - 18, 16):
		st.fill_box_g(Vector3i(sx, 0, shoot_z - 1), Vector3i(sx + 1, 14, shoot_z + 1), &"oak", 0)
		st.fill_box_g(Vector3i(sx, 14, shoot_z - 1), Vector3i(sx + 1, 16, shoot_z + 1), &"target_crimson", 0)
		# Cordoned hemp rope linking shooting-line stakes (6-connected!)
		if sx + 16 <= lot.x - 18:
			st.line6_g(Vector3i(sx + 1, 11, shoot_z), Vector3i(sx + 16, 11, shoot_z), &"hemp_rope", 0)

	# SHEAF-ARROW RACK & UPRIGHT YEW LONGBOW STAND (foreground left, x = 22..44, z = 92..106)
	var rx := 24
	var rz := 95
	st.fill_box_g(Vector3i(rx, 0, rz), Vector3i(rx + 18, 2, rz + 7), &"oak", 0)
	st.fill_box_g(Vector3i(rx + 1, 2, rz + 2), Vector3i(rx + 2, 18, rz + 4), &"doak", 0)
	st.fill_box_g(Vector3i(rx + 16, 2, rz + 2), Vector3i(rx + 17, 18, rz + 4), &"doak", 0)
	st.fill_box_g(Vector3i(rx + 1, 9, rz + 2), Vector3i(rx + 17, 10, rz + 4), &"plank", 0)
	st.fill_box_g(Vector3i(rx + 1, 16, rz + 2), Vector3i(rx + 17, 17, rz + 4), &"plank", 0)
	# Stocked 24-arrow sheaves standing upright in the rack (goose-feather fletchings gleaming in sun!)
	for ax in range(rx + 4, rx + 15, 2):
		st.fill_box_g(Vector3i(ax, 2, rz + 3), Vector3i(ax, 21, rz + 3), &"arrow_ash", 0)
		st.fill_box_g(Vector3i(ax, 22, rz + 3), Vector3i(ax, 25, rz + 3), &"goose_feather", 0)
		st.put_g(ax, 21, rz + 3, &"target_crimson" if posmod(ax, 4) == 0 else &"target_azure", 0)
		st.put_g(ax, 23, rz + 4, &"goose_feather", 1)

	# Two Braced 120-lb Yew Warbows resting on a notched timber bow-rack (foreground right, x = 88..108, z = 94..106)
	var bx_r := 92
	var bz_r := 98
	st.fill_box_g(Vector3i(bx_r - 2, 0, bz_r - 3), Vector3i(bx_r + 16, 2, bz_r + 4), &"oak", 0)
	st.fill_box_g(Vector3i(bx_r, 2, bz_r), Vector3i(bx_r + 1, 28, bz_r + 1), &"doak", 0)
	st.fill_box_g(Vector3i(bx_r + 13, 2, bz_r), Vector3i(bx_r + 14, 28, bz_r + 1), &"doak", 0)
	st.fill_box_g(Vector3i(bx_r, 14, bz_r), Vector3i(bx_r + 14, 15, bz_r + 1), &"plank", 0)
	st.fill_box_g(Vector3i(bx_r, 26, bz_r), Vector3i(bx_r + 14, 27, bz_r + 1), &"plank", 0)
	# Standing braced yew longbow curved smoothly on the rack
	for b_off: int in [4, 10]:
		var bow_x := bx_r + b_off
		var prev_p := Vector3i(bow_x, 3, bz_r + 2)
		for step in range(1, 29):
			var t := float(step) / 28.0
			var curve_z := int(round(sin(t * PI) * 4.0))
			var cur_p := Vector3i(bow_x, 3 + step, bz_r + 2 + curve_z)
			st.line6_g(prev_p, cur_p, &"yew_heartwood" if step % 2 == 0 else &"yew_sapwood", 0)
			prev_p = cur_p
		st.line6_g(Vector3i(bow_x, 3, bz_r + 2), Vector3i(bow_x, 31, bz_r + 2), &"silk_string", 0)

	# Crown Sunday Archery Law Proclamation Post (left flank, x = 14, z = 72)
	st.fill_box_g(Vector3i(14, 0, 70), Vector3i(15, 22, 71), &"doak", 0)
	st.fill_box_g(Vector3i(11, 13, 71), Vector3i(18, 21, 72), &"plank", 0)
	st.fill_box_g(Vector3i(12, 14, 73), Vector3i(17, 20, 73), &"parchment", 0)
	st.put_g(15, 15, 73, &"target_crimson", 0)  # Royal wax seal!
	st.fill_box_g(Vector3i(13, 18, 73), Vector3i(16, 18, 73), &"ink_sepia", 0)
	st.fill_box_g(Vector3i(13, 16, 73), Vector3i(16, 16, 73), &"ink_sepia", 0)

	st.add_light(Vector3(st.wp(cx, 54, 62)), &"DAYLIGHT", 2.2, 24.0)
	st.door_world_pos = st.wp(cx, 0, lot.z - 6)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, shoot_z)
	st.anchors["left_target_butt"] = st.wp(cx - 26, 15, 37)
	st.anchors["right_target_butt"] = st.wp(cx + 26, 15, 37)
	st.anchors["shire_banner"] = st.wp(cx, 44, 28)
	st.anchors["shooting_line"] = st.wp(cx, 1, shoot_z)
	st.anchors["sheaf_arrow_rack"] = st.wp(rx + 9, 14, rz + 3)


# ===================================================================== 2. Yew Bowyer & Fletcher Loft

static func _build_yew_bowyer_and_fletcher_loft(st: _ArcheryBuildState) -> void:
	var lot := st.lot
	var cx := lot.x / 2  # 64
	st.fill_ground_pad(&"plank", &"drock")

	# Warm timber plank workshop floor & stone perimeter sill
	st.fill_box_g(Vector3i(4, -1, 4), Vector3i(lot.x - 5, -1, lot.z - 5), &"plank", -1)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(lot.x - 5, 3, 11), &"ashlar", -1)
	st.fill_box_g(Vector3i(lot.x - 12, 0, 4), Vector3i(lot.x - 5, 3, lot.z - 12), &"ashlar", -1)
	st.fill_box_g(Vector3i(4, 0, 4), Vector3i(11, 3, lot.z - 12), &"ashlar", -1)

	# Half-timbered cutaway back wall (z = 6..10) & side walls (open front + cutaway upper left for crisp camera view!)
	var wall_h := 62
	st.fill_box_g(Vector3i(6, 4, 6), Vector3i(lot.x - 7, wall_h, 9), &"plaster", -1)
	st.fill_box_g(Vector3i(lot.x - 10, 4, 6), Vector3i(lot.x - 7, wall_h, lot.z - 16), &"plaster", -1)
	# Lower left half-wall for clear unobstructed view of the shave-horse & stave stacks
	st.fill_box_g(Vector3i(6, 4, 6), Vector3i(9, 28, lot.z - 18), &"plaster", -1)

	# Heavy dark-oak half-timbering posts, crossbeams & diagonal braces
	for px in range(6, lot.x - 5, 18):
		st.fill_box_g(Vector3i(px, 0, 5), Vector3i(px + 2, wall_h + 2, 10), &"doak", 0)
	for py: int in [4, 24, 44, wall_h]:
		st.fill_box_g(Vector3i(6, py, 5), Vector3i(lot.x - 6, py + 2, 10), &"doak", 0)
	for pz in range(6, lot.z - 14, 18):
		st.fill_box_g(Vector3i(lot.x - 11, 0, pz), Vector3i(lot.x - 6, wall_h + 2, pz + 2), &"doak", 0)
	for py: int in [4, 24, 44, wall_h]:
		st.fill_box_g(Vector3i(lot.x - 11, py, 6), Vector3i(lot.x - 6, py + 2, lot.z - 16), &"doak", 0)
	# Cutaway pitched clay-tile roof eaves along back & right gable (keeps interior brightly lit!)
	for step in range(0, 18):
		var ry := wall_h + 1 + step
		var rz := 5 + step
		st.fill_box_g(Vector3i(5, ry, rz), Vector3i(lot.x - 5, ry + 1, rz + 3), &"roof_tile", posmod(step, 3))
	# Warm glowing leaded mullioned workshop window in right wall
	st.fill_box_g(Vector3i(lot.x - 11, 28, 36), Vector3i(lot.x - 6, 42, 58), &"doak", 0)
	st.fill_box_g(Vector3i(lot.x - 10, 30, 38), Vector3i(lot.x - 7, 40, 56), &"window_warm", 0)
	st.fill_box_g(Vector3i(lot.x - 10, 35, 38), Vector3i(lot.x - 7, 35, 56), &"iron", 0)
	st.fill_box_g(Vector3i(lot.x - 10, 30, 47), Vector3i(lot.x - 7, 40, 47), &"iron", 0)

	# 2-YEAR SEASONED ALPINE YEW STAVE RACKS along the back-left wall (x = 14..44, z = 11..20)
	st.fill_box_g(Vector3i(14, 0, 11), Vector3i(44, 4, 20), &"oak", 0)
	for rx: int in [15, 29, 43]:
		st.fill_box_g(Vector3i(rx, 4, 11), Vector3i(rx + 1, 46, 13), &"doak", 0)
	for ry: int in [16, 30, 42]:
		st.fill_box_g(Vector3i(14, ry, 11), Vector3i(44, ry + 1, 18), &"oak", 1)
	# Upright & racked seasoned Alpine Yew staves showing iconic golden sapwood & warm reddish heartwood!
	for sx in range(17, 42, 3):
		st.fill_box_g(Vector3i(sx, 4, 14), Vector3i(sx, 48, 15), &"yew_heartwood", posmod(sx, 3))
		st.fill_box_g(Vector3i(sx, 4, 16), Vector3i(sx, 48, 16), &"yew_sapwood", posmod(sx, 2))
	# Horizontal seasoning billets on lower rack + parchment seasoning year-tag
	for ly: int in [18, 32]:
		for lz in range(13, 18, 2):
			st.fill_box_g(Vector3i(16, ly, lz), Vector3i(42, ly + 1, lz), &"yew_heartwood", 0)
			st.fill_box_g(Vector3i(16, ly + 1, lz), Vector3i(42, ly + 1, lz), &"yew_sapwood", 0)

	# Live HeraldryGenerator Bowyers & Fletchers Guild Banner on back-right wall!
	_stamp_wall_banner(st, 92, 54, 10, st.plan["arms"] as Dictionary, 8, 24)

	# =========================================================================
	# CENTERPIECE: NOTCHED WOODEN TILLERING TREE FLEXING A CURVED 120-LB YEW WARBOW!
	# =========================================================================
	var tx := cx - 4  # 60
	var tz := 46
	# Heavy mortised oak floor trestle base
	st.fill_box_g(Vector3i(tx - 16, 0, tz - 6), Vector3i(tx + 16, 3, tz + 6), &"doak", 0)
	st.fill_box_g(Vector3i(tx - 8, 3, tz - 4), Vector3i(tx + 8, 6, tz + 4), &"oak", 0)
	# Tall vertical notched oak tillering post (y = 0..48) with carved draw-weight notches!
	st.fill_box_g(Vector3i(tx - 2, 0, tz - 2), Vector3i(tx + 2, 48, tz + 1), &"oak", 0)
	# Diagonal side strut braces anchoring post cleanly to trestle
	st.line6_g(Vector3i(tx - 14, 3, tz), Vector3i(tx - 2, 22, tz), &"doak", 0)
	st.line6_g(Vector3i(tx + 14, 3, tz), Vector3i(tx + 2, 22, tz), &"doak", 0)
	# Carved draw-weight scale notches down the front face (`20"`, `24"`, `28"`, `32"` full 120-lb draw!)
	for ny in range(12, 42, 4):
		st.fill_box_g(Vector3i(tx - 1, ny, tz + 2), Vector3i(tx + 1, ny, tz + 2), &"brass", 0)
	# Top oak bow-cradle saddle holding the grip of the 120-lb yew warbow
	st.fill_box_g(Vector3i(tx - 4, 46, tz - 2), Vector3i(tx + 4, 49, tz + 4), &"doak", 1)

	# CURVED 120-LB ALPINE YEW LONGBOW STAVE flexed gracefully under full tillering tension!
	# Spans 50 voxels wide (x = tx - 25 .. tx + 25), arched down from grip (y = 49) to horn nocks (y = 33)!
	var bow_z := tz + 3
	var left_tip := Vector3i(tx - 25, 33, bow_z)
	var right_tip := Vector3i(tx + 25, 33, bow_z)
	var prev_bp := left_tip
	for dx in range(-25, 26):
		var u := float(dx) / 25.0
		var arch_y := 49 - int(round(u * u * 16.0))
		var cur_bp := Vector3i(tx + dx, arch_y, bow_z)
		# Upper sapwood back (pale cream) + lower heartwood belly (rich reddish-amber yew!)
		st.line6_g(prev_bp, cur_bp, &"yew_heartwood", 0)
		st.put_g(cur_bp.x, cur_bp.y + 1, cur_bp.z, &"yew_sapwood", 0)
		st.put_g(cur_bp.x, cur_bp.y + 1, cur_bp.z - 1, &"yew_sapwood", 1)
		st.put_g(cur_bp.x, cur_bp.y, cur_bp.z - 1, &"yew_heartwood", 1)
		if absi(dx) <= 4:
			# Leather-bound warbow grip seated in the tillering cradle
			st.put_g(cur_bp.x, cur_bp.y, cur_bp.z + 1, &"leather_brown", 0)
			st.put_g(cur_bp.x, cur_bp.y + 1, cur_bp.z + 1, &"leather_brown", 1)
		prev_bp = cur_bp
	# Shaped dark cow-horn nock tips at both ends of the flexed yew stave
	st.fill_box_g(Vector3i(left_tip.x - 2, left_tip.y - 1, bow_z - 1), Vector3i(left_tip.x, left_tip.y + 1, bow_z), &"horn_dark", 0)
	st.fill_box_g(Vector3i(right_tip.x, right_tip.y - 1, bow_z - 1), Vector3i(right_tip.x + 2, right_tip.y + 1, bow_z), &"horn_dark", 0)

	# Taut Beeswaxed Silk Bowstring pulled down in a dramatic V to the 120-lb notch hook!
	var nock_hook := Vector3i(tx, 16, bow_z)
	st.line6_g(left_tip, nock_hook, &"silk_string", 0)
	st.line6_g(right_tip, nock_hook, &"silk_string", 0)
	# Iron pulley hook & cast-iron 120-lb proof-weight hanging down to the trestle
	st.fill_box_g(Vector3i(tx - 1, 14, tz + 1), Vector3i(tx + 1, 17, bow_z + 1), &"iron", 0)
	st.line6_g(Vector3i(tx, 14, bow_z), Vector3i(tx, 8, bow_z), &"hemp_rope", 0)
	st.fill_box_g(Vector3i(tx - 3, 3, bow_z - 2), Vector3i(tx + 3, 9, bow_z + 2), &"iron", 1)
	st.put_g(tx, 7, bow_z + 2, &"gold", 0)

	# =========================================================================
	# HORN-NOCK SHAPING SHAVE-HORSE (foreground-left, x = 14..38, z = 64..98)
	# =========================================================================
	var sx := 24
	var sz := 82
	# Straddle bench & splayed oak legs
	st.fill_box_g(Vector3i(sx - 5, 10, sz - 14), Vector3i(sx + 5, 12, sz + 14), &"plank", 0)
	for lx_off: int in [-4, 3]:
		for lz_off: int in [-12, 10]:
			st.fill_box_g(Vector3i(sx + lx_off, 0, sz + lz_off), Vector3i(sx + lx_off + 1, 10, sz + lz_off + 1), &"oak", 0)
	# Sloped clamping ramp & swinging clamp jaw gripping a yew billet stave
	for r_i in range(0, 12):
		st.fill_box_g(Vector3i(sx - 3, 12 + r_i / 2, sz - 10 + r_i), Vector3i(sx + 3, 13 + r_i / 2, sz - 10 + r_i), &"oak", 1)
	st.fill_box_g(Vector3i(sx - 4, 6, sz - 4), Vector3i(sx + 4, 24, sz - 2), &"doak", 0)
	# Clamped yew stave protruding forward for drawknife shaping + steel drawknife!
	st.line6_g(Vector3i(sx, 14, sz - 12), Vector3i(sx, 20, sz + 12), &"yew_heartwood", 0)
	st.line6_g(Vector3i(sx, 15, sz - 12), Vector3i(sx, 21, sz + 12), &"yew_sapwood", 0)
	st.put_g(sx, 21, sz + 12, &"horn_dark", 0)
	st.fill_box_g(Vector3i(sx - 5, 19, sz + 1), Vector3i(sx + 5, 20, sz + 2), &"steel", 2)
	st.fill_box_g(Vector3i(sx - 6, 17, sz + 1), Vector3i(sx - 5, 20, sz + 2), &"oak", 0)
	st.fill_box_g(Vector3i(sx + 5, 17, sz + 1), Vector3i(sx + 6, 20, sz + 2), &"oak", 0)
	# Pale yew wood shavings scattered around the shave-horse feet
	for sh_p: Array in [[-7, 4], [-5, 9], [6, 5], [8, -2], [-6, -7], [5, 11]]:
		st.fill_box_g(Vector3i(sx + int(sh_p[0]), 0, sz + int(sh_p[1])), Vector3i(sx + int(sh_p[0]) + 1, 0, sz + int(sh_p[1]) + 1), &"yew_sapwood", 1)

	# =========================================================================
	# GOOSE-FEATHER FLETCHER'S BENCH & BOILING HIDE-GLUE POT (right, x = 78..112, z = 54..102)
	# =========================================================================
	var fx := 94
	var fz := 78
	# Heavy oak fletcher's workbench
	st.fill_box_g(Vector3i(fx - 13, 14, fz - 16), Vector3i(fx + 13, 16, fz + 16), &"plank", 0)
	for lx_off: int in [-12, 10]:
		for lz_off: int in [-15, 13]:
			st.fill_box_g(Vector3i(fx + lx_off, 0, fz + lz_off), Vector3i(fx + lx_off + 2, 14, fz + lz_off + 2), &"doak", 0)
	st.fill_box_g(Vector3i(fx - 10, 4, fz - 13), Vector3i(fx + 10, 5, fz + 13), &"oak", 1)

	# Bright bundles of WHITE GOOSE-WING FLETCHING FEATHERS stacked prominently on the bench!
	for b_idx in range(3):
		var by_z := fz - 11 + b_idx * 9
		st.fill_box_g(Vector3i(fx - 10, 17, by_z), Vector3i(fx - 1, 21, by_z + 5), &"goose_feather", 0)
		st.fill_box_g(Vector3i(fx - 9, 22, by_z + 1), Vector3i(fx - 2, 23, by_z + 4), &"goose_feather", 1)
		# Crimson silk tie-band around each goose-feather bundle
		st.fill_box_g(Vector3i(fx - 6, 17, by_z), Vector3i(fx - 5, 23, by_z + 5), &"target_crimson", 0)
	# Golden beeswax cakes & silk bowstring coils on front of bench
	st.fill_box_g(Vector3i(fx + 2, 17, fz + 4), Vector3i(fx + 9, 20, fz + 11), &"beeswax_gold", 0)
	st.fill_box_g(Vector3i(fx + 3, 21, fz + 5), Vector3i(fx + 8, 22, fz + 10), &"beeswax_gold", 2)
	st.fill_box_g(Vector3i(fx + 2, 17, fz - 12), Vector3i(fx + 10, 19, fz - 4), &"silk_string", 0)
	# Arrow-fletching clamp jig with finished steel bodkin arrow lying across the bench
	st.fill_box_g(Vector3i(fx + 2, 17, fz - 1), Vector3i(fx + 11, 18, fz + 1), &"arrow_ash", 0)
	st.put_g(fx + 11, 18, fz, &"steel", 2)
	st.fill_box_g(Vector3i(fx + 2, 19, fz - 1), Vector3i(fx + 4, 20, fz + 1), &"goose_feather", 0)

	# BOILING HIDE-GLUE POT over Glowing Stone Hearth Brazier (x = 96, z = 34)
	var hx := 96
	var hz := 34
	st.fill_box_g(Vector3i(hx - 6, 0, hz - 6), Vector3i(hx + 6, 11, hz + 6), &"ashlar", -1)
	st.fill_box_g(Vector3i(hx - 4, 10, hz - 4), Vector3i(hx + 4, 12, hz + 4), &"ember_glow", 0)
	st.fill_box_g(Vector3i(hx - 2, 12, hz - 2), Vector3i(hx + 2, 13, hz + 2), &"flame_core", 0)
	# Iron tripod legs & cauldron of bubbling amber hide-glue!
	for t_off: Array in [[-5, -5], [5, -5], [0, 5]]:
		st.line6_g(Vector3i(hx + int(t_off[0]), 11, hz + int(t_off[1])), Vector3i(hx + int(t_off[0]) / 2, 22, hz + int(t_off[1]) / 2), &"iron", 0)
	st.fill_box_g(Vector3i(hx - 4, 15, hz - 4), Vector3i(hx + 4, 22, hz + 4), &"iron", 1)
	st.fill_box_g(Vector3i(hx - 3, 22, hz - 3), Vector3i(hx + 3, 23, hz + 3), &"hide_glue", 0)
	st.line6_g(Vector3i(hx + 1, 22, hz), Vector3i(hx + 5, 28, hz + 2), &"oak", 0)  # Stirring paddle!

	# One barrel of newly fletched arrows beside the fletcher's bench
	_stamp_bodkin_arrow_barrel(st, 66, 94, 0)

	st.add_light(Vector3(st.wp(hx, 26, hz)), &"LANTERN", 2.4, 16.0)
	st.add_light(Vector3(st.wp(tx, 52, tz + 14)), &"DAYLIGHT", 1.9, 20.0)
	st.door_world_pos = st.wp(cx, 0, lot.z - 6)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(tx, 0, tz + 14)
	st.anchors["tillering_tree"] = st.wp(tx, 34, tz + 3)
	st.anchors["shave_horse"] = st.wp(sx, 18, sz)
	st.anchors["fletcher_bench"] = st.wp(fx, 20, fz)
	st.anchors["hide_glue_pot"] = st.wp(hx, 22, hz)
	st.anchors["yew_stave_rack"] = st.wp(28, 26, 15)


# ===================================================================== 3. Popinjay Crossbow Festival Mast

static func _build_popinjay_crossbow_festival_mast(st: _ArcheryBuildState) -> void:
	var lot := st.lot
	var cx := lot.x / 2  # 63
	st.fill_ground_pad(&"cobble", &"drock")

	# Festive Schützenfest Guild Square: warm limestone cobbles with inlaid concentric plaza ring & emerald turf border
	for lz in range(0, lot.z):
		for lx in range(0, lot.x):
			var is_border := (lx < 10 or lx >= lot.x - 10 or lz < 10 or lz >= lot.z - 10)
			if is_border:
				st.put_g(lx, -1, lz, &"meadow_grass", posmod(lx + lz, 4))
			else:
				var dx := lx - cx
				var dz := lz - 40
				var d2 := dx * dx + dz * dz
				if d2 >= 360 and d2 <= 440:
					st.put_g(lx, -1, lz, &"limestone", 0)
				else:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx * 7 + lz * 11, 4))

	# Decorative fairground perimeter posts with matte crimson/gold festival trim
	for lx in range(12, lot.x - 12, 16):
		st.fill_box_g(Vector3i(lx, 0, 12), Vector3i(lx + 1, 14, 13), &"oak", 0)
		st.fill_box_g(Vector3i(lx, 14, 12), Vector3i(lx + 1, 16, 13), &"gold", 0)

	# =========================================================================
	# CENTERPIECE: TOWERING PAINTED TIMBER POPINJAY GUILD MAST + CARVED BIRD TARGET!
	# =========================================================================
	var mx := cx  # 63
	var mz := 38
	# Stepped octagonal ashlar stone plinth with iron bands & heraldic guild shields (y = 0..12)
	for ly in range(0, 13):
		var rad := 13 if ly < 4 else (10 if ly < 9 else 7)
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if absi(dx) + absi(dz) <= (rad * 3) / 2:
					var grp: StringName = &"limestone" if (ly == 3 or ly == 8 or ly == 12) else &"ashlar"
					st.put_g(mx + dx, ly, mz + dz, grp, posmod(dx + ly + dz, 4))
	# Wrought-iron collar & guild shield medallions around plinth base
	st.fill_box_g(Vector3i(mx - 4, 11, mz - 4), Vector3i(mx + 4, 15, mz + 4), &"iron", 0)
	st.fill_box_g(Vector3i(mx - 3, 4, mz + 10), Vector3i(mx + 3, 9, mz + 11), &"gold", 0)
	st.fill_box_g(Vector3i(mx - 2, 5, mz + 11), Vector3i(mx + 2, 8, mz + 11), &"popinjay_red", 0)

	# Soaring Spiral-Painted Timber Popinjay Mast (y = 13..74!)
	for ly in range(13, 75):
		var r_mast := 3 if ly < 36 else 2
		for dz in range(-r_mast, r_mast + 1):
			for dx in range(-r_mast, r_mast + 1):
				if dx * dx + dz * dz <= r_mast * r_mast + 1:
					var spiral := posmod(ly / 3 + (dx + dz + 6) / 2, 3)
					var grp: StringName = &"popinjay_red" if spiral == 0 else (&"mast_cream" if spiral == 1 else &"gold")
					st.put_g(mx + dx, ly, mz + dz, grp, 0)
		# Iron mounting rings every 16 voxels
		if ly == 26 or ly == 42 or ly == 58:
			for dz in range(-r_mast - 1, r_mast + 2):
				for dx in range(-r_mast - 1, r_mast + 2):
					if absi(dx) == r_mast + 1 or absi(dz) == r_mast + 1:
						if absi(dx) + absi(dz) <= (r_mast + 1) * 2 - 1:
							st.put_g(mx + dx, ly, mz + dz, &"iron", 0)

	# Projecting Wooden Festival Crown-Ring (y = 65..68) + 8 Matte Non-Swaying Guild Ribbons (§3.4!)
	var ring_y := 66
	var ring_r := 13
	# 4 heavy oak cross-arms connecting the mast to the circular festival ring (0 floaters!)
	st.fill_box_g(Vector3i(mx - ring_r, ring_y, mz - 1), Vector3i(mx + ring_r, ring_y + 1, mz + 1), &"oak", 0)
	st.fill_box_g(Vector3i(mx - 1, ring_y, mz - ring_r), Vector3i(mx + 1, ring_y + 1, mz + ring_r), &"oak", 0)
	# Diagonal timber braces from mast up to crown ring
	for arm: Array in [[-10, 0], [10, 0], [0, -10], [0, 10]]:
		st.line6_g(Vector3i(mx + int(arm[0]) / 5, ring_y - 10, mz + int(arm[1]) / 5), Vector3i(mx + int(arm[0]), ring_y, mz + int(arm[1])), &"doak", 0)
	# Circular gilded wooden crown hoop
	for dz in range(-ring_r, ring_r + 1):
		for dx in range(-ring_r, ring_r + 1):
			var d2 := dx * dx + dz * dz
			if d2 >= (ring_r - 2) * (ring_r - 2) and d2 <= ring_r * ring_r + 4:
				st.fill_box_g(Vector3i(mx + dx, ring_y, mz + dz), Vector3i(mx + dx, ring_y + 2, mz + dz), &"gold" if posmod(dx + dz, 4) == 0 else &"oak", 0)
	# 8 Matte Guild Ribbons hanging cleanly down from the crown hoop (every voxel 6-connected!)
	var rib_pts := [
		[-12, 0, &"ribbon_crimson", 18], [12, 0, &"ribbon_gold", 18],
		[0, 12, &"ribbon_azure", 17], [0, -12, &"ribbon_crimson", 17],
		[-9, 9, &"ribbon_gold", 15], [9, 9, &"ribbon_crimson", 15],
		[-9, -9, &"ribbon_azure", 15], [9, -9, &"ribbon_gold", 15],
	]
	for rp: Array in rib_pts:
		var rx := mx + int(rp[0])
		var rz := mz + int(rp[1])
		var rg: StringName = rp[2]
		var rh := int(rp[3])
		for v in range(0, rh):
			var w := 1 if v < rh - 5 else 0
			st.fill_box_g(Vector3i(rx - w, ring_y - 1 - v, rz), Vector3i(rx + w, ring_y - 1 - v, rz + (1 if v < rh - 8 else 0)), rg, posmod(v / 3, 2))

	# CARVED PAINTED WOODEN POPINJAY BIRD TARGET crowning the mast (y = 75..93)!
	var by := 75
	# Iron perch spindle & gilded perch crossbar
	st.fill_box_g(Vector3i(mx - 1, 74, mz - 1), Vector3i(mx + 1, by + 3, mz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(mx - 6, by + 2, mz), Vector3i(mx + 6, by + 3, mz), &"gold", 0)
	# Sculpted Emerald-Green Popinjay Body & Tail Plumes
	st.fill_box_g(Vector3i(mx - 3, by + 3, mz - 3), Vector3i(mx + 3, by + 11, mz + 3), &"popinjay_green", 0)
	st.fill_box_g(Vector3i(mx - 2, by + 5, mz + 3), Vector3i(mx + 2, by + 9, mz + 4), &"gold", 0)  # Golden breast target bullseye!
	# Outstretched Crimson & Gold Painted Wooden Wings (dramatic iconic heraldic silhouette!)
	for wx in range(4, 15):
		var wy_lo := by + 6 + (wx - 4) / 3
		var wy_hi := by + 12 + (wx - 4) / 2
		var wg: StringName = &"popinjay_red" if wx < 10 else &"gold"
		st.fill_box_g(Vector3i(mx - wx, wy_lo, mz - 1), Vector3i(mx - wx, wy_hi, mz + 1), wg, posmod(wx, 2))
		st.fill_box_g(Vector3i(mx + wx, wy_lo, mz - 1), Vector3i(mx + wx, wy_hi, mz + 1), wg, posmod(wx, 2))
	# Carved Head, Curved Golden Beak & Miniature Popinjay King Crown!
	st.fill_box_g(Vector3i(mx - 2, by + 11, mz - 2), Vector3i(mx + 2, by + 15, mz + 2), &"popinjay_green", 1)
	st.fill_box_g(Vector3i(mx - 1, by + 12, mz + 3), Vector3i(mx + 1, by + 13, mz + 5), &"target_gold", 0)
	st.put_g(mx, by + 11, mz + 5, &"target_gold", 1)  # Curved parrot beak tip!
	st.fill_box_g(Vector3i(mx - 2, by + 16, mz - 1), Vector3i(mx + 2, by + 17, mz + 1), &"gold", 0)
	st.put_g(mx - 2, by + 18, mz, &"gold", 1)
	st.put_g(mx, by + 18, mz, &"gold", 1)
	st.put_g(mx + 2, by + 18, mz, &"gold", 1)

	# =========================================================================
	# WOODEN CROSSBOW SHOOTING PAVILION (foreground-left, x = 12..54, z = 68..108)
	# =========================================================================
	var px0 := 14
	var px1 := 52
	var pz0 := 72
	var pz1 := 106
	# Raised timber pavilion deck
	st.fill_box_g(Vector3i(px0, 0, pz0), Vector3i(px1, 3, pz1), &"plank", -1)
	# 4 Carved oak pavilion corner posts (tall airy canopy opening so steel windlass arbalests shine clearly!)
	for cx_p: int in [px0 + 1, px1 - 2]:
		for cz_p: int in [pz0 + 1, pz1 - 2]:
			st.fill_box_g(Vector3i(cx_p, 3, cz_p), Vector3i(cx_p + 1, 34, cz_p + 1), &"doak", 0)
	# Timber eaves beams tying all 4 posts cleanly before the striped matte canopy rises (0 floaters!)
	st.fill_box_g(Vector3i(px0, 33, pz0), Vector3i(px1, 34, pz0 + 2), &"doak", 0)
	st.fill_box_g(Vector3i(px0, 33, pz1 - 2), Vector3i(px1, 34, pz1), &"doak", 0)
	st.fill_box_g(Vector3i(px0, 33, pz0), Vector3i(px0 + 2, 34, pz1), &"doak", 0)
	st.fill_box_g(Vector3i(px1 - 2, 33, pz0), Vector3i(px1, 34, pz1), &"doak", 0)
	# Striped Matte Crimson & Cream Festival Canopy Roof (STYLE_RULES §3.4 — zero sway, 6-connected overlap!)
	for step in range(0, 10):
		var cy_r := 34 + step
		var x_a := px0 + step
		var x_b := px1 - step
		var z_a := pz0 + step
		var z_b := pz1 - step
		if x_a <= x_b and z_a <= z_b:
			for lx in range(x_a, x_b + 1):
				var stripe_g: StringName = &"canopy_crimson" if posmod((lx - px0) / 4, 2) == 0 else &"canopy_cream"
				st.fill_box_g(Vector3i(lx, cy_r, z_a), Vector3i(lx, cy_r, mini(z_a + 1, z_b)), stripe_g, 0)
				st.fill_box_g(Vector3i(lx, cy_r, maxi(z_b - 1, z_a)), Vector3i(lx, cy_r, z_b), stripe_g, 0)
			for lz in range(z_a, z_b + 1):
				var stripe_g: StringName = &"canopy_crimson" if posmod((lz - pz0) / 4, 2) == 0 else &"canopy_cream"
				st.fill_box_g(Vector3i(x_a, cy_r, lz), Vector3i(mini(x_a + 1, x_b), cy_r, lz), stripe_g, 0)
				st.fill_box_g(Vector3i(maxi(x_b - 1, x_a), cy_r, lz), Vector3i(x_b, cy_r, lz), stripe_g, 0)
			if step == 9:
				st.fill_box_g(Vector3i(x_a, cy_r, z_a), Vector3i(x_b, cy_r, z_b), &"gold", 0)
	# Waist-high oak crossbow shooting bench facing the Popinjay mast!
	st.fill_box_g(Vector3i(px0 + 3, 3, pz0 + 2), Vector3i(px1 - 3, 14, pz0 + 10), &"oak", 0)
	st.fill_box_g(Vector3i(px0 + 2, 14, pz0 + 1), Vector3i(px1 - 2, 15, pz0 + 11), &"plank", 1)
	# TWO SCULPTED STEEL WINDLASS ARBALEST CROSSBOWS resting on the shooting counter!
	for cb_x: int in [px0 + 12, px0 + 28]:
		var cb_z := pz0 + 6
		# Oak tiller stock aimed toward the Popinjay mast (-Z)
		st.fill_box_g(Vector3i(cb_x - 1, 16, cb_z - 5), Vector3i(cb_x + 1, 17, cb_z + 6), &"doak", 0)
		# Heavy recurved steel prod bow arms spanning wide left & right!
		st.line6_g(Vector3i(cb_x - 7, 17, cb_z - 2), Vector3i(cb_x, 17, cb_z - 5), &"steel", 2)
		st.line6_g(Vector3i(cb_x + 7, 17, cb_z - 2), Vector3i(cb_x, 17, cb_z - 5), &"steel", 2)
		# Taut bowstring & brass windlass crank + foot stirrup
		st.line6_g(Vector3i(cb_x - 7, 17, cb_z - 2), Vector3i(cb_x, 17, cb_z + 1), &"silk_string", 0)
		st.line6_g(Vector3i(cb_x + 7, 17, cb_z - 2), Vector3i(cb_x, 17, cb_z + 1), &"silk_string", 0)
		st.fill_box_g(Vector3i(cb_x - 2, 16, cb_z + 5), Vector3i(cb_x + 2, 19, cb_z + 6), &"brass", 0)
		st.put_g(cb_x, 16, cb_z - 6, &"brass", 1)  # Foot stirrup!
		# Loaded quarrel bolt resting in the groove
		st.fill_box_g(Vector3i(cb_x, 18, cb_z - 5), Vector3i(cb_x, 18, cb_z + 1), &"arrow_ash", 0)
		st.put_g(cb_x, 18, cb_z - 6, &"steel", 2)

	# =========================================================================
	# GILDED SILVER POPINJAY TROPHY PLINTH & GUILD BANNERS (foreground-right, x = 76..112, z = 68..104)
	# =========================================================================
	var tx_p := 92
	var tz_p := 84
	# Stepped limestone trophy dais draped with matte emerald velvet cloth (§3.4!)
	st.fill_box_g(Vector3i(tx_p - 10, 0, tz_p - 10), Vector3i(tx_p + 10, 3, tz_p + 10), &"limestone", 0)
	st.fill_box_g(Vector3i(tx_p - 6, 4, tz_p - 6), Vector3i(tx_p + 6, 15, tz_p + 6), &"ashlar", 0)
	st.fill_box_g(Vector3i(tx_p - 7, 12, tz_p - 7), Vector3i(tx_p + 7, 16, tz_p + 7), &"velvet_emerald", 0)
	st.fill_box_g(Vector3i(tx_p - 7, 11, tz_p - 7), Vector3i(tx_p + 7, 11, tz_p + 7), &"her_fringe", 0)
	# Gleaming SILVER POPINJAY MEDALLION & CHAIN OF OFFICE mounted on a gilded display cradle!
	st.fill_box_g(Vector3i(tx_p - 4, 17, tz_p - 2), Vector3i(tx_p + 4, 19, tz_p + 2), &"gold", 0)
	st.fill_box_g(Vector3i(tx_p - 3, 20, tz_p - 1), Vector3i(tx_p + 3, 27, tz_p + 1), &"silver", 0)
	st.fill_box_g(Vector3i(tx_p - 5, 22, tz_p), Vector3i(tx_p + 5, 25, tz_p), &"silver", 3)  # Silver bird wings!
	st.fill_box_g(Vector3i(tx_p - 1, 23, tz_p + 1), Vector3i(tx_p + 1, 25, tz_p + 2), &"gold", 0)  # Gilded boss!
	st.put_g(tx_p, 28, tz_p, &"gold", 1)

	# Flanking live HeraldryGenerator Schützenfest Crossbow Brotherhood Banners!
	_stamp_freestanding_banner(st, 24, 34, 48, st.plan["arms_guild"] as Dictionary, 7, 22)
	_stamp_freestanding_banner(st, 102, 34, 48, st.plan["arms"] as Dictionary, 7, 22)

	st.add_light(Vector3(st.wp(mx, 86, mz + 16)), &"DAYLIGHT", 2.1, 26.0)
	st.add_light(Vector3(st.wp(tx_p, 32, tz_p + 8)), &"LANTERN", 1.8, 16.0)
	st.door_world_pos = st.wp(cx, 0, lot.z - 6)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(mx, 0, mz + 14)
	st.anchors["popinjay_bird_target"] = st.wp(mx, by + 10, mz)
	st.anchors["popinjay_mast_base"] = st.wp(mx, 12, mz)
	st.anchors["crossbow_pavilion"] = st.wp((px0 + px1) / 2, 16, pz0 + 6)
	st.anchors["silver_popinjay_plinth"] = st.wp(tx_p, 24, tz_p)


# ===================================================================== 4. Border Arrow-Loop Barbican Post

static func _build_border_arrow_loop_barbican_post(st: _ArcheryBuildState) -> void:
	var lot := st.lot
	var cx := lot.x / 2  # 63
	st.fill_ground_pad(&"cobble", &"drock")

	# Rugged border fortress courtyard & raised ashlar barbican masonry deck (y = 0..22)
	st.fill_box_g(Vector3i(8, 0, 12), Vector3i(lot.x - 9, 20, lot.z - 12), &"ashlar", -1)
	st.fill_box_g(Vector3i(10, 21, 14), Vector3i(lot.x - 11, 22, lot.z - 14), &"limestone", -1)
	# Heavy stone steps ascending from rear courtyard to the archer's munitions deck
	for step in range(0, 11):
		var sy := step * 2
		var sz := lot.z - 12 + (10 - step)
		st.fill_box_g(Vector3i(cx - 12, 0, sz - 1), Vector3i(cx + 12, sy + 1, sz), &"limestone", -1)

	# Massive Crenellated Ashlar Barbican Curtain Wall along front (z = 14..28) & side turret wings (y = 22..72)
	var wall_top := 68
	st.fill_masonry_box(Vector3i(8, 21, 14), Vector3i(lot.x - 9, wall_top, 26), &"ashlar")
	st.fill_masonry_box(Vector3i(8, 21, 14), Vector3i(22, wall_top, 64), &"ashlar")
	st.fill_masonry_box(Vector3i(lot.x - 23, 21, 14), Vector3i(lot.x - 9, wall_top + 10, 56), &"ashlar")  # Corner watch turret!

	# THREE ICONIC SPLAYED CRUCIFORM ARROW-SLIT EMBRASURES (crosslet arrow-loops carved cleanly through the curtain wall!)
	for loop_x: int in [34, cx, lot.x - 35]:
		# Wide angled interior archer's embrasure bay (z = 21..26) so yeomen can step right up to the slit!
		for ly in range(25, 56):
			for lz in range(20, 27):
				var half_splay := 2 + ((lz - 20) * 5) / 6
				for lx in range(loop_x - half_splay, loop_x + half_splay + 1):
					st.put_w(st.wp(lx, ly, lz), 0)
		# Crisp exterior Cruciform Crosslet Arrow-Slit (vertical slit + horizontal crossbar + circular oillets!)
		for ly in range(29, 53):
			for lz in range(14, 21):
				st.put_w(st.wp(loop_x, ly, lz), 0)
				st.put_w(st.wp(loop_x + 1, ly, lz), 0)
		# Horizontal sighting crossbar slot
		for lx in range(loop_x - 4, loop_x + 6):
			for lz in range(14, 21):
				st.put_w(st.wp(lx, 41, lz), 0)
				st.put_w(st.wp(lx, 42, lz), 0)
		# Carved limestone oillet framing around the crosslet terminals
		for ox: int in [loop_x - 5, loop_x + 6]:
			st.fill_box_g(Vector3i(ox, 40, 14), Vector3i(ox, 43, 15), &"limestone", 0)
		st.fill_box_g(Vector3i(loop_x - 1, 27, 14), Vector3i(loop_x + 2, 28, 15), &"limestone", 0)
		st.fill_box_g(Vector3i(loop_x - 1, 53, 14), Vector3i(loop_x + 2, 54, 15), &"limestone", 0)

	# CRENELLATED BATTLEMENT PARAPET & MERLONS along top of barbican (y = 69..80)
	for lx in range(8, lot.x - 8, 14):
		var m_x1 := mini(lx + 8, lot.x - 9)
		st.fill_masonry_box(Vector3i(lx, wall_top + 1, 14), Vector3i(m_x1, wall_top + 10, 21), &"ashlar")
		st.fill_box_g(Vector3i(lx - 1, wall_top + 11, 13), Vector3i(m_x1 + 1, wall_top + 12, 22), &"limestone", 0)
	# Turret corner perimeter crenellations (outer east & north rims only, keeping turret deck open for lookout brazier!)
	for tz_m in range(14, 54, 14):
		var tz_hi := mini(tz_m + 8, 56)
		st.fill_masonry_box(Vector3i(lot.x - 12, wall_top + 11, tz_m), Vector3i(lot.x - 9, wall_top + 17, tz_hi), &"ashlar")
		st.fill_box_g(Vector3i(lot.x - 13, wall_top + 18, tz_m), Vector3i(lot.x - 8, wall_top + 19, tz_hi), &"limestone", 0)
	st.fill_masonry_box(Vector3i(lot.x - 23, wall_top + 11, 14), Vector3i(lot.x - 15, wall_top + 17, 18), &"ashlar")
	st.fill_box_g(Vector3i(lot.x - 24, wall_top + 18, 13), Vector3i(lot.x - 14, wall_top + 19, 19), &"limestone", 0)

	# Timber archer firing gallery walkway behind upper embrasures (y = 48..50) + wooden access ladder!
	st.fill_box_g(Vector3i(23, 48, 27), Vector3i(lot.x - 24, 50, 42), &"plank", 0)
	for px in range(26, lot.x - 24, 18):
		st.fill_box_g(Vector3i(px, 22, 39), Vector3i(px + 2, 48, 41), &"doak", 0)
	# Grounded oak ladder up to the firing gallery
	st.fill_box_g(Vector3i(28, 22, 43), Vector3i(29, 52, 44), &"oak", 0)
	st.fill_box_g(Vector3i(35, 22, 43), Vector3i(36, 52, 44), &"oak", 0)
	for ry in range(25, 51, 4):
		st.fill_box_g(Vector3i(29, ry, 43), Vector3i(35, ry, 44), &"plank", 0)

	# STACKED OAK BARRELS OF STEEL BODKIN WAR-ARROWS on the archer's deck (y = 23)!
	_stamp_bodkin_arrow_barrel(st, 34, 62, 23)
	_stamp_bodkin_arrow_barrel(st, 50, 62, 23)
	_stamp_bodkin_arrow_barrel(st, 42, 76, 23)

	# OPEN SPARE BEESWAXED SILK BOWSTRING CHEST (center-right deck, x = 72..92, z = 62..78, y = 23)
	var chx := 82
	var chz := 70
	st.fill_box_g(Vector3i(chx - 10, 23, chz - 7), Vector3i(chx + 10, 32, chz + 7), &"doak", 0)
	st.fill_box_g(Vector3i(chx - 10, 23, chz - 7), Vector3i(chx + 10, 24, chz + 7), &"iron", 0)
	st.fill_box_g(Vector3i(chx - 10, 31, chz - 7), Vector3i(chx + 10, 32, chz + 7), &"iron", 0)
	# Propped open iron-bound chest lid
	st.fill_box_g(Vector3i(chx - 10, 32, chz - 8), Vector3i(chx + 10, 42, chz - 6), &"oak", 1)
	st.fill_box_g(Vector3i(chx - 5, 32, chz - 8), Vector3i(chx - 4, 42, chz - 6), &"iron", 0)
	st.fill_box_g(Vector3i(chx + 4, 32, chz - 8), Vector3i(chx + 5, 42, chz - 6), &"iron", 0)
	# Inside the chest: gleaming coils of waterproof BEESWAXED SILK BOWSTRINGS + beeswax blocks!
	st.fill_box_g(Vector3i(chx - 8, 31, chz - 5), Vector3i(chx - 1, 35, chz + 5), &"silk_string", 0)
	st.fill_box_g(Vector3i(chx + 1, 31, chz - 4), Vector3i(chx + 8, 35, chz + 4), &"beeswax_gold", 0)
	st.put_g(chx, 28, chz + 7, &"brass", 0)  # Chest lock hasp!

	# ROARING LOOKOUT SIGNAL BRAZIER atop the corner barbican watch turret (x = lot.x - 16, z = 34, y = 78)!
	var brx := lot.x - 16
	var brz := 34
	var bry := wall_top + 11
	st.fill_box_g(Vector3i(brx - 4, bry, brz - 4), Vector3i(brx + 4, bry + 3, brz + 4), &"limestone", 0)
	st.fill_box_g(Vector3i(brx - 5, bry + 4, brz - 5), Vector3i(brx + 5, bry + 8, brz + 5), &"iron", 0)
	st.fill_box_g(Vector3i(brx - 4, bry + 7, brz - 4), Vector3i(brx + 4, bry + 10, brz + 4), &"ember_glow", 0)
	st.fill_box_g(Vector3i(brx - 2, bry + 10, brz - 2), Vector3i(brx + 2, bry + 12, brz + 2), &"flame_core", 0)

	# Live HeraldryGenerator Border Garrison Banner flying above the barbican wall!
	_stamp_wall_banner(st, cx, 64, 26, st.plan["arms_border"] as Dictionary, 7, 22)

	st.add_light(Vector3(st.wp(brx, bry + 14, brz)), &"LANTERN", 2.8, 22.0)
	st.add_light(Vector3(st.wp(cx, 54, 68)), &"DAYLIGHT", 1.8, 22.0)
	st.door_world_pos = st.wp(cx, 0, lot.z - 4)
	st.walk_start_world = st.wp(cx, 0, lot.z - 2)
	st.walk_target_world = st.wp(cx, 23, 56)
	st.anchors["center_arrow_loop"] = st.wp(cx, 41, 18)
	st.anchors["bodkin_barrels"] = st.wp(42, 36, 66)
	st.anchors["silk_bowstring_chest"] = st.wp(chx, 33, chz)
	st.anchors["lookout_brazier"] = st.wp(brx, bry + 10, brz)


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

class _ArcheryBuildState:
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

	func fill_ground_pad(surface_group := &"meadow_grass", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"meadow_grass"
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
			"palette_audit": ArcheryButtsVoxelBuilder.audit_palette(pal),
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
		res["hash"] = ArcheryButtsVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
