class_name RoadEncounterVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Dynamic Overworld Road Encounters, Road Ambushes,
## Wandering Pedlars, Pilgrim Wayshrines & Overturned Royal Tax Wagons (`game/travel/encounters/`).
##
## Exact 4 authentic medieval roadside encounter dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `roadside_ambush_barricade` — Felled mossy oak trunk across a rutted cobblestone highway,
##                                    sharpened wooden cheval-de-frise stakes, stacked looted crates,
##                                    smoldering lookout campfire & ragged crimson outlaw pennant.
##   2. `wandering_pedlar_cart`     — Colorful patchwork-canopy two-wheeled tinker's handcart
##                                    (STYLE_RULES §3.4 matte cloth!), hanging copper kettles &
##                                    brass lanterns, rolled cloth bolts, locked brass curio box,
##                                    carved roadside milestone & directional signpost.
##   3. `pilgrim_wayshrine_camp`    — Weathered carved-stone wayside cross & reliquary niche with
##                                    flickering votive beeswax candles, mossy rest bench, pilgrim
##                                    staves & knapsacks, and warm ring-of-stones cooking fire.
##   4. `overturned_tax_wagon`      — Tilted royal treasury cart with snapped spoked wheel, spilled
##                                    iron-bound coin chests & parchment tax writs, splintered yoke,
##                                    and live `HeraldryGenerator` royal crown banner in the verge.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Shared compact 8-bit `VoxelPalette` strictly < 255 entries (~166)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic = 0.0, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture royal & brigand pennants
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"roadside_ambush_barricade",
	&"wandering_pedlar_cart",
	&"pilgrim_wayshrine_camp",
	&"overturned_tax_wagon",
]

const LOT_SIZES := {
	&"roadside_ambush_barricade": Vector3i(124, 80, 108),
	&"wandering_pedlar_cart":     Vector3i(120, 82, 104),
	&"pilgrim_wayshrine_camp":    Vector3i(120, 86, 108),
	&"overturned_tax_wagon":      Vector3i(124, 84, 108),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.36, 0.74, 0.56)
const CLOTH_ROUGHNESS_MIN := 0.90
const CLOTH_METALLIC := 0.0

const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"crimson_cloth",
	&"patch_ochre",
	&"patch_teal",
	&"patch_plum",
	&"burlap",
	&"blanket",
	&"parchment",
	&"rope",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated roadside encounter palette (~166 entries including 7 HeraldryGenerator cloth tinctures, strictly < 255).
const _ENCOUNTER_PALETTE_GROUPS := [
	# Highway cobbles, ruts, earth, verge grass, moss & masonry (38)
	[&"grass",         ["#547832", "#476828", "#638a3b", "#3c5821"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",          ["#46742a", "#588b34", "#365c1f"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"wildflower",    ["#e6c84a", "#d87654", "#ede8d8"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"dirt",          ["#6e5034", "#5e432b", "#7c5c3d", "#4f3823"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"mud",           ["#4c3c2c", "#3f3124", "#594836"],            0.0, false, VoxelPalette.Surface.MUD],
	[&"path",          ["#927b5b", "#826b4e", "#a28a68"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cobble",        ["#807a70", "#706b62", "#5f5a53", "#928c82"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"stone",         ["#8b857b", "#79736b", "#66615a", "#9c968c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",        ["#57534d", "#47433e", "#67625b"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",        ["#a8a092", "#968e80", "#827b6f"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",        ["#3d3934", "#2f2c28"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",         ["#2e2b28", "#24221f", "#393531"],            0.0, false, VoxelPalette.Surface.STONE],

	# Timber, rough oak bark, heartwood, ash stakes, leather & dried herbs (25)
	[&"oak",           ["#704f32", "#5d4128", "#4a331f", "#825e3d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",          ["#452f1e", "#362416", "#281a10"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"bark",          ["#4a3726", "#3b2b1d", "#58432f", "#2d2116"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"heartwood",     ["#caa674", "#b49060", "#9c7a4c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",         ["#8c6640", "#785535", "#9d754c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_shaft",     ["#bc9868", "#a48254", "#8a6b44"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",       ["#6e4529", "#59361f", "#442817"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"herb",          ["#447430", "#588c3c", "#315622"],            0.0, false, VoxelPalette.Surface.LEAF],

	# Metals: wrought iron, steel, hammered copper, brass, royal gold (18)
	[&"iron",          ["#4d5159", "#3c3f46", "#2b2e34", "#626771"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",         ["#d0d8e1", "#b0bac6", "#8c96a4", "#e6edf4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",        ["#ca7244", "#a85a32", "#844322"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",         ["#deb048", "#be9130", "#926c20"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",          ["#fce27c", "#e8bf3e", "#c29620", "#926e14"], 0.0, false, VoxelPalette.Surface.METAL],

	# Matte non-swaying fabrics, patchwork canopy, parchment & ropes (STRICT STYLE_RULES §3.4) (34)
	[&"canvas",        ["#e2d6bc", "#cec0a2", "#b5a687"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen",         ["#f2ecde", "#ded5c1", "#c4baa4"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"crimson_cloth", ["#a62628", "#821a1c", "#be3638"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"patch_ochre",   ["#ce9232", "#b07824", "#e0a846"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"patch_teal",    ["#2f7876", "#225c5a", "#40908e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"patch_plum",    ["#743c64", "#5a2c4c", "#8c4e7a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",        ["#aa8e62", "#927850", "#7a6340"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"blanket",       ["#516a54", "#3f5342", "#7d4334", "#3b4f72"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",     ["#f2e6c8", "#ddcda7", "#c4b28b"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",          ["#ad9464", "#917a4f"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",    ["#d2a52e", "#eed368", "#9b7518"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Beeswax votive candles, wax seals, curio phials & campfire ash (13)
	[&"beeswax",       ["#f4e5b2", "#decb90", "#c2ae72"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_red",       ["#cc2828", "#981a1a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"curio_glass",   ["#3898b8", "#348c50", "#b84478"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"ash",           ["#6a6764", "#524f4c", "#3a3836"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"gourd",         ["#c6964c", "#a47836"],                       0.0, false, VoxelPalette.Surface.WOOD],

	# Emissive cores ONLY (campfires, votive candle flames & hanging brass lanterns; NEVER cloth!) (10)
	[&"ember",         ["#ff8826", "#e04a14", "#b4240c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hot",           ["#fff298", "#ffbc40", "#ff6c1a"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",          ["#ffe990", "#ffc04e"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"pane",          ["#ffdb86", "#fff0c6"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"ambush", "barricade", "brigand_toll_barricade", "ambush_barricade", "toll_barricade":
			return &"roadside_ambush_barricade"
		"pedlar", "wandering_pedlar", "pedlar_cart", "tinker_cart":
			return &"wandering_pedlar_cart"
		"shrine", "wayshrine", "pilgrim_wayshrine", "wayshrine_camp":
			return &"pilgrim_wayshrine_camp"
		"wagon", "tax_wagon", "overturned_wagon", "treasury_wagon":
			return &"overturned_tax_wagon"
	return &"roadside_ambush_barricade"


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


## Builds a compact shared 8-bit `VoxelPalette` strictly < 255 entries (~166),
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_encounter_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"road_encounters"
	for row: Array in _ENCOUNTER_PALETTE_GROUPS:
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
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"cloth_roughness_min": CLOTH_ROUGHNESS_MIN,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
	}


static func _resolve_arms(spec: Dictionary, did: StringName, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("entity_id", p_seed * 23 + 311), p_seed * 23 + 311)
	var cid := String(spec.get("culture_id", "imperial"))
	var opts := {}
	if did == &"roadside_ambush_barricade":
		opts = {
			"entity_kind": "brigand_band",
			"entity_name": String(spec.get("banner_name", "The Red-Thorn Tollmen")),
			"division": String(spec.get("division", "per_bend")),
			"field_primary": String(spec.get("field_primary", "gules")),
			"field_secondary": String(spec.get("field_secondary", "sable")),
			"charge": String(spec.get("charge", "sword")),
			"charge_tincture": String(spec.get("charge_tincture", "or")),
			"banner_shape": "swallowtail",
		}
	else:
		opts = {
			"entity_kind": "royal_treasury",
			"entity_name": String(spec.get("banner_name", "Crown Exchequer Escort")),
			"division": String(spec.get("division", "per_pale")),
			"field_primary": String(spec.get("field_primary", "azure")),
			"field_secondary": String(spec.get("field_secondary", "gules")),
			"charge": String(spec.get("charge", "crown")),
			"charge_tincture": String(spec.get("charge_tincture", "or")),
			"banner_shape": "swallowtail",
		}
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, opts)


## Pure deterministic planner for all 4 roadside encounter dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"roadside_ambush_barricade")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7201))), 7201)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(124, 82, 108))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_arms(spec, did, p_seed)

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
		"banner_name": String(arms.get("entity_name", "Road Encounter")),
	}


## Builds the planned roadside diorama into `world` anchored at `origin` (NW corner, origin.y = ground level).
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
	var pal := make_encounter_palette()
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
		var st := _EncounterBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _EncounterBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


## Composite Panel 3 vignette: Pilgrim Wayshrine Camp & Overturned Royal Tax Wagon connected by a
## continuous rutted King's Highway (`234 x 86 x 110`). Strictly 0 floaters & 0 lot overflow!
static func build_wayshrine_and_wagon_vignette(
	world: VoxelVolume,
	origin: Vector3i,
	royal_arms: Dictionary,
	seed_v: int = 7311
) -> Dictionary:
	var pal := make_encounter_palette()
	pal.apply_to(world)
	var total_lot := Vector3i(234, 86, 110)

	# Continuous grounded grass & highway substrate across full paired vignette
	var base_plan := {
		"version": 1,
		"diorama_id": &"wayshrine_and_wagon_vignette",
		"seed": seed_v,
		"facing": Vector3i(0, 0, 1),
		"lot_size": total_lot,
		"canon_lot_size": total_lot,
		"arms": royal_arms,
	}
	var st_bg := _EncounterBuildState.new(world, pal, base_plan, origin, total_lot)
	st_bg.fill_ground_pad(&"grass", &"drock")
	_stamp_cobble_highway(st_bg, 38, 74, seed_v, true)

	var p_shrine := plan_for({
		"diorama_id": &"pilgrim_wayshrine_camp",
		"seed": seed_v + 11,
		"facing": Vector3i(0, 0, 1),
		"arms": royal_arms,
	})
	var r_shrine := build(p_shrine, world, origin + Vector3i(0, 0, 1))

	var p_wagon := plan_for({
		"diorama_id": &"overturned_tax_wagon",
		"seed": seed_v + 29,
		"facing": Vector3i(0, 0, 1),
		"arms": royal_arms,
	})
	var r_wagon := build(p_wagon, world, origin + Vector3i(110, 0, 1))

	# Stitch the road seam smoothly between x=106..126 so both halves read as one continuous highway
	for lz in range(40, 74):
		for lx in range(106, 126):
			var in_rut := absi(lz - 49) <= 2 or absi(lz - 65) <= 2
			var n := VoxelVolume.hash3(lx + seed_v, 11, lz)
			if in_rut:
				st_bg.put_g(lx, -1, lz, &"mud" if n < 0.5 else &"dirt", posmod(lx + lz, 3))
			elif n < 0.72:
				st_bg.put_g(lx, -1, lz, &"cobble", posmod(lx / 2 + lz / 2, 4))
			else:
				st_bg.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))

	var all_lights: Array = []
	for ld: Dictionary in (r_shrine["lights"] as Array):
		all_lights.append(ld)
	for ld: Dictionary in (r_wagon["lights"] as Array):
		all_lights.append(ld)

	return {
		"ok": true,
		"diorama_id": &"wayshrine_and_wagon_vignette",
		"volume": world,
		"palette": pal,
		"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
		"palette_audit": audit_palette(pal),
		"lot_origin": origin,
		"lot_size": total_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"ground_y": origin.y - 1,
		"lights": all_lights,
	}


static func _dispatch_diorama(did: StringName, st: _EncounterBuildState) -> void:
	match did:
		&"roadside_ambush_barricade":
			_build_roadside_ambush_barricade(st)
		&"wandering_pedlar_cart":
			_build_wandering_pedlar_cart(st)
		&"pilgrim_wayshrine_camp":
			_build_pilgrim_wayshrine_camp(st)
		&"overturned_tax_wagon":
			_build_overturned_tax_wagon(st)


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_gules"


# ===================================================================== Shared Roadside Terrain & Props

static func _stamp_cobble_highway(st: _EncounterBuildState, z0: int, z1: int, seed_v: int, rutted: bool) -> void:
	var zmid := (z0 + z1) / 2
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var wav := int(round(sin(float(lx) * 0.065) * 2.4))
			var rz0 := z0 + wav
			var rz1 := z1 + wav
			var n := VoxelVolume.hash3(lx + seed_v * 3, 5, lz)
			if lz >= rz0 and lz <= rz1:
				var near_edge := (lz <= rz0 + 3 or lz >= rz1 - 3)
				var in_rut := rutted and (absi(lz - (zmid - 8 + wav)) <= 2 or absi(lz - (zmid + 8 + wav)) <= 2)
				if in_rut:
					st.put_g(lx, -1, lz, &"mud" if n < 0.58 else &"dirt", posmod(lx + lz, 3))
				elif near_edge:
					if n < 0.35:
						st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
					elif n < 0.65:
						st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))
					elif n < 0.84:
						st.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 4))
					else:
						st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))
				else:
					var stone_cell := posmod((lx / 3) * 7 + (lz / 3) * 13, 4)
					var is_joint := (posmod(lx, 3) == 0 and posmod(lz + (lx / 3), 3) == 0)
					if is_joint and n < 0.42:
						st.put_g(lx, -1, lz, &"dirt", 1)
					elif n < 0.14:
						st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))
					else:
						st.put_g(lx, -1, lz, &"cobble", stone_cell)
			elif lz >= rz0 - 6 and lz <= rz1 + 6:
				# Soft grassy-mud verge transition
				if n < 0.28:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
				elif n < 0.52:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"grass", posmod(lx + lz, 4))


static func _stamp_wayside_boulder(st: _EncounterBuildState, cx: int, cz: int, rx: float, ry: float, rz: float, mossy: bool = true) -> void:
	st.ell_g(Vector3(cx, ry * 0.45, cz), Vector3(rx, ry, rz), &"stone")
	if mossy:
		for dz in range(-int(ceil(rz)), int(ceil(rz)) + 1):
			for dx in range(-int(ceil(rx)), int(ceil(rx)) + 1):
				var lx := cx + dx
				var lz := cz + dz
				# Place moss strictly on existing top boulder face
				for ly in range(int(ceil(ry * 1.5)), 0, -1):
					if st.has_solid(lx, ly, lz):
						if ly >= int(ry * 0.65) and VoxelVolume.hash3(lx, ly, lz) < 0.48:
							st.put_g(lx, ly, lz, &"moss", posmod(lx + lz, 3))
						break


static func _stamp_scrub_bush(st: _EncounterBuildState, cx: int, cz: int, r: int, with_flowers: bool = false) -> void:
	# Grounded woody stem + dense foliage cap
	st.fill_box_g(Vector3i(cx - 1, 0, cz - 1), Vector3i(cx + 1, maxi(2, r - 1), cz + 1), &"doak", 1)
	st.ell_g(Vector3(cx, float(r) * 0.85, cz), Vector3(float(r), float(r) * 0.78, float(r)), &"herb")
	if with_flowers:
		for off: Vector3i in [Vector3i(-1, r, 0), Vector3i(1, r - 1, 1), Vector3i(0, r, -1)]:
			var fx := cx + off.x
			var fy := off.y
			var fz := cz + off.z
			if st.has_solid(fx, fy - 1, fz):
				st.put_g(fx, fy, fz, &"wildflower", posmod(fx + fz, 3))


## Draws a grounded medieval iron-bound wooden spoked wheel standing upright in the XY plane
## (axle along Z, centered at (cx, cy, cz), outer radius `rad`, thickness 2..3 voxels in Z).
static func _stamp_standing_spoked_wheel(
	st: _EncounterBuildState,
	cx: int,
	cy: int,
	cz: int,
	rad: int,
	num_spokes: int = 8
) -> void:
	# Grounded contact foot under lowest rim point
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 1), Vector3i(cx + 2, maxi(0, cy - rad + 1), cz + 1), &"iron", 2)
	# Heavy iron-banded wooden nave/hub
	st.fill_box_g(Vector3i(cx - 2, cy - 2, cz - 2), Vector3i(cx + 2, cy + 2, cz + 2), &"oak", 1)
	st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 3), Vector3i(cx + 1, cy + 1, cz + 3), &"iron", 0)
	# Continuous 6-connected wooden felloe & outer iron tyre ring
	var prev_in := Vector3i(cx + rad - 1, cy, cz)
	var prev_out := Vector3i(cx + rad, cy, cz)
	var segs := 64
	for i in range(1, segs + 1):
		var ang := (float(i) / float(segs)) * TAU
		var ca := cos(ang)
		var sa := sin(ang)
		var p_in := Vector3i(cx + roundi(ca * float(rad - 2)), maxi(1, cy + roundi(sa * float(rad - 2))), cz)
		var p_mid := Vector3i(cx + roundi(ca * float(rad - 1)), maxi(1, cy + roundi(sa * float(rad - 1))), cz)
		var p_out := Vector3i(cx + roundi(ca * float(rad)), maxi(0, cy + roundi(sa * float(rad))), cz)
		st.line6_g(prev_in, p_in, &"oak", 0)
		st.line6_g(Vector3i(prev_in.x, prev_in.y, cz - 1), Vector3i(p_in.x, p_in.y, cz - 1), &"oak", 2)
		st.line6_g(Vector3i(prev_in.x, prev_in.y, cz + 1), Vector3i(p_in.x, p_in.y, cz + 1), &"oak", 1)
		st.line6_g(p_in, p_mid, &"oak", 0)
		st.line6_g(prev_out, p_out, &"iron", 0)
		st.line6_g(Vector3i(prev_out.x, prev_out.y, cz - 1), Vector3i(p_out.x, p_out.y, cz - 1), &"iron", 1)
		st.line6_g(Vector3i(prev_out.x, prev_out.y, cz + 1), Vector3i(p_out.x, p_out.y, cz + 1), &"iron", 1)
		st.line6_g(p_mid, p_out, &"iron", 2)
		prev_in = p_in
		prev_out = p_out
	# Radial turned ash spokes connecting hub directly to wooden felloe (100% 6-connected!)
	for si in num_spokes:
		var ang := (float(si) / float(num_spokes)) * TAU
		var tx := cx + roundi(cos(ang) * float(rad - 2))
		var ty := maxi(1, cy + roundi(sin(ang) * float(rad - 2)))
		st.line6_g(Vector3i(cx, cy, cz), Vector3i(tx, ty, cz), &"ash_shaft", 0)
		st.line6_g(Vector3i(cx, cy, cz + 1), Vector3i(tx, ty, cz + 1), &"ash_shaft", 2)


## Stamps a grounded freestanding medieval banner bearing the exact live `HeraldryGenerator`
## coat of arms (division, tinctures, 3D appliqué charge & fringe; 100% matte non-swaying cloth §3.4!).
static func _stamp_heraldic_road_banner(
	st: _EncounterBuildState,
	sx: int,
	sz: int,
	arms: Dictionary,
	pole_h: int,
	ragged_outlaw: bool
) -> void:
	# Grounded cairn/plinth anchoring pole firmly to the verge (y = 0..5)
	st.fill_box_g(Vector3i(sx - 4, 0, sz - 4), Vector3i(sx + 4, 2, sz + 4), &"dstone", 0)
	st.fill_box_g(Vector3i(sx - 3, 3, sz - 3), Vector3i(sx + 3, 4, sz + 3), &"stone", 1)
	if not ragged_outlaw:
		st.fill_box_g(Vector3i(sx - 2, 4, sz - 2), Vector3i(sx + 2, 5, sz + 2), &"ashlar", 0)

	# Oak / ash standard mast with iron bands (y = 4..pole_h)
	for ly in range(4, pole_h + 1):
		var is_band := (posmod(ly, 14) == 0 or ly == pole_h - 6 or ly == pole_h - 5)
		var g: StringName = &"iron" if is_band else (&"doak" if ragged_outlaw else &"oak")
		st.fill_box_g(Vector3i(sx - 1, ly, sz - 1), Vector3i(sx, ly, sz), g, 0)

	# Finial atop mast (iron spear spike for outlaw vs gilded crown-spear for royal treasury!)
	if ragged_outlaw:
		st.fill_box_g(Vector3i(sx - 2, pole_h + 1, sz - 1), Vector3i(sx + 1, pole_h + 2, sz), &"iron", 0)
		st.fill_box_g(Vector3i(sx - 1, pole_h + 3, sz), Vector3i(sx, pole_h + 8, sz), &"steel", 1)
	else:
		st.fill_box_g(Vector3i(sx - 2, pole_h + 1, sz - 1), Vector3i(sx + 1, pole_h + 2, sz), &"gold", 0)
		st.fill_box_g(Vector3i(sx - 1, pole_h + 3, sz - 1), Vector3i(sx, pole_h + 6, sz), &"gold", 1)
		st.fill_box_g(Vector3i(sx - 1, pole_h + 7, sz), Vector3i(sx, pole_h + 10, sz), &"steel", 3)

	# Horizontal crossbar & hanging rings attaching cloth 100% 6-connected to mast
	var bar_y := pole_h - 6
	var z_cloth := sz + 2
	st.fill_box_g(Vector3i(sx - 1, bar_y, sz), Vector3i(sx, bar_y + 1, z_cloth), &"iron", 0)
	var half_bar := 11
	for lx in range(sx - half_bar, sx + half_bar + 1):
		st.put_g(lx, bar_y, z_cloth, &"iron" if not ragged_outlaw else &"doak", 0)
		st.put_g(lx, bar_y + 1, z_cloth, &"iron" if not ragged_outlaw else &"oak", 1)
		st.put_g(lx, bar_y, z_cloth - 1, &"iron", 2)
	for lx: int in [sx - half_bar - 1, sx + half_bar + 1]:
		st.fill_box_g(Vector3i(lx, bar_y - 1, z_cloth), Vector3i(lx, bar_y + 2, z_cloth), &"iron" if ragged_outlaw else &"gold", 0)
	for off_x: int in [-9, -4, 0, 4, 9]:
		st.put_g(sx + off_x, bar_y - 1, z_cloth, &"iron" if ragged_outlaw else &"brass", 0)
		st.put_g(sx + off_x, bar_y - 1, z_cloth - 1, &"iron", 2)

	# Heraldic matte cloth body (`HeraldryGenerator._division_slot_at` + `sample_charge_glyph`)
	var div := String(arms.get("division", "plain")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", String(arms.get("field_primary", "gules")))))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var ch := String(arms.get("charge", "crown")).to_lower()

	var bw := 21
	var bx0 := sx - 10
	var by_top := bar_y - 2
	var cloth_h := 32
	var by_bot := by_top - cloth_h + 1
	var is_ord := div in HeraldryGenerator.ORDINARY_DIVISIONS
	var ch_w := 15 if not is_ord else (10 if div == "chevron" else 13)
	var ch_h := ch_w
	var ch_v0 := 5 if not is_ord else 7
	var ch_u0 := (bw - ch_w) / 2

	# Precompute bottom row height per column u so ragged/swallowtail hem is ALWAYS contiguous top-to-bottom!
	for u in range(bw):
		var lx := bx0 + u
		var col_bot_y := by_bot
		if ragged_outlaw:
			# Authentic ragged outlaw swallowtail & torn battle-notches cut strictly upward from bottom
			var center_notch := maxi(0, 7 - absi(u - 10))
			var jag := posmod(u * 5 + 3, 4)
			col_bot_y = by_bot + center_notch + jag
		else:
			var notch := maxi(0, 6 - absi(u - 10))
			col_bot_y = by_bot + notch

		# Guarantee top row connects to crossbar rings (top bar is solid across entire width u=0..bw-1)
		st.put_g(lx, by_top + 1, z_cloth, &"crimson_cloth" if ragged_outlaw else &"her_fringe", 0)
		for ly in range(col_bot_y, by_top + 1):
			var v := by_top - ly
			var pleat := 1 if (u == 4 or u == 5 or u == 15 or u == 16) else 0
			var is_bot := (ly == col_bot_y)
			var is_trim := (v == 0 or u == 0 or u == bw - 1)
			var fg: StringName
			var fsh := 0
			var bsh := 2
			var proud := false

			if is_bot:
				fg = &"crimson_cloth" if ragged_outlaw else &"her_fringe"
				fsh = 1 if (u % 2 == 0) else 0
			elif is_trim:
				fg = &"her_sable" if ragged_outlaw else &"her_fringe"
				fsh = 0 if (v % 2 == 0 or u == 0 or u == bw - 1) else 2
			else:
				var nx := ((u - 10) * 1000) / 10
				var ny := (v * 1000) / 24
				var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if slot == 0 else g2
				fsh = 1 if pleat == 1 else (2 if (u == 3 or u == 6 or u == 14 or u == 17 or slot == 2) else 0)
				var cu := u - ch_u0
				var cv_i := v - ch_v0
				if cu >= 0 and cu < ch_w and cv_i >= 0 and cv_i < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / ch_w
					var gy := (cv_i * HeraldryGenerator.CHARGE_RES) / ch_h
					var sample := HeraldryGenerator.sample_charge_glyph(ch, gx, gy)
					if sample > 0:
						fg = gc
						fsh = 0 if sample == 1 else (1 if sample == 2 else 2)
						proud = true

			st.put_g(lx, ly, z_cloth - 1, fg, bsh)
			st.put_g(lx, ly, z_cloth, fg, fsh if pleat == 0 else bsh)
			if pleat == 1:
				st.put_g(lx, ly, z_cloth + 1, fg, fsh)
			if proud:
				st.put_g(lx, ly, z_cloth + pleat + 1, fg, fsh)


# ===================================================================== 1. roadside_ambush_barricade

static func _build_roadside_ambush_barricade(st: _EncounterBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]

	# 1. Ground pad & deeply rutted mossy cobblestone road (z = 38..74)
	st.fill_ground_pad(&"grass", &"drock")
	_stamp_cobble_highway(st, 38, 74, seed_v, true)

	# Muddy ambush lookout clearing behind north verge (x = 14..94, z = 14..38)
	for lz in range(14, 39):
		for lx in range(14, 98):
			var d := Vector2(float(lx - 54) * 0.72, float(lz - 26)).length()
			if d <= 34.0:
				var n := VoxelVolume.hash3(lx + seed_v, 13, lz)
				if n < 0.45:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
				elif n < 0.72:
					st.put_g(lx, -1, lz, &"mud", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))

	# 2. Splintered Oak Stump on south-west verge (x = 18, z = 72) with mossy buttress roots
	st.tube_g(Vector3(18, 0, 72), Vector3(19, 13, 71), 7.4, 5.8, &"bark")
	# Exposed pale splintered heartwood top face & jagged axe-cut notch
	st.ell_g(Vector3(19, 13, 71), Vector3(5.2, 1.4, 5.2), &"heartwood")
	st.fill_box_g(Vector3i(17, 14, 68), Vector3i(21, 16, 70), &"heartwood", 0)
	for rdir: Vector3 in [Vector3(-8, 0, -5), Vector3(8, 0, 5), Vector3(-5, 0, 8), Vector3(7, 0, -6)]:
		st.tube_g(Vector3(18, 4, 72), Vector3(18, 0, 72) + rdir, 2.4, 1.3, &"bark")

	# 3. Massive Felled Mossy Oak Trunk blocking the cobblestone highway diagonally (x=24..96, z=66..44)
	var log_a := Vector3(25.0, 5.6, 65.0)
	var log_b := Vector3(95.0, 5.0, 44.0)
	st.tube_g(log_a, log_b, 6.2, 4.6, &"bark")
	# Ensure continuous underside ground-bedding along the full trunk so zero overhang gap occurs
	for i in range(0, 36):
		var t := float(i) / 35.0
		var p := log_a.lerp(log_b, t)
		st.fill_box_g(Vector3i(roundi(p.x) - 2, 0, roundi(p.z) - 2), Vector3i(roundi(p.x) + 2, 3, roundi(p.z) + 2), &"bark", 2)
	# Splintered pale heartwood butt-end facing the stump
	st.ell_g(log_a + Vector3(-1.2, 0.2, 0.4), Vector3(1.8, 4.6, 4.6), &"heartwood")
	# Broken stubby oak limbs jutting dramatically off the felled trunk
	st.tube_g(Vector3(44, 8, 59), Vector3(40, 18, 51), 2.5, 1.3, &"bark")
	st.tube_g(Vector3(64, 7, 53), Vector3(68, 17, 62), 2.3, 1.1, &"bark")
	st.tube_g(Vector3(82, 6, 48), Vector3(92, 14, 54), 2.1, 1.0, &"bark")
	st.tube_g(Vector3(88, 5, 46), Vector3(100, 9, 39), 2.2, 1.1, &"bark")
	# Lush hanging moss carpets across the upper ridge of the felled trunk
	for i in range(2, 34):
		var t := float(i) / 35.0
		var p := log_a.lerp(log_b, t)
		var mx := roundi(p.x)
		var mz := roundi(p.z)
		for dz in range(-3, 4):
			for dx in range(-2, 3):
				if VoxelVolume.hash3(mx + dx, 19, mz + dz) < 0.42:
					for ly in range(14, 4, -1):
						if st.has_solid(mx + dx, ly, mz + dz):
							st.put_g(mx + dx, ly, mz + dz, &"moss", posmod(mx + mz + dx, 3))
							break

	# 4. Sharpened Wooden Cheval-de-Frise Barricade Stakes (flanking front approach along the road!)
	_stamp_cheval_de_frise(st, 36, 80, 58, 74)
	_stamp_cheval_de_frise(st, 72, 69, 98, 61)

	# 5. Stacked Looted Trade Crates, Pilfered Wine Cask & Burlap Sacks (x=54..84, z=20..36)
	# Large iron-banded oak crate 1
	_stamp_trade_crate(st, 56, 0, 22, 13, 12, 12)
	# Crate 2 stacked askew atop crate 1 & crate 3 beside it
	_stamp_trade_crate(st, 70, 0, 20, 14, 13, 12)
	_stamp_trade_crate(st, 61, 12, 22, 11, 10, 10)
	# Pilfered iron-hooped wine barrel standing beside crates
	st.tube_g(Vector3(86, 0, 26), Vector3(86, 13, 26), 4.6, 4.6, &"oak")
	for hy: int in [2, 11]:
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var fx := float(dx) + 0.5
				var fz := float(dz) + 0.5
				var r2f := fx * fx + fz * fz
				if r2f >= 13.0 and r2f <= 22.0 and st.has_solid(86 + dx, hy, 26 + dz):
					st.put_g(86 + dx, hy, 26 + dz, &"iron", 1)
	# Slumped burlap grain sacks resting solidly beside crates
	st.ell_g(Vector3(51, 4.0, 32), Vector3(5.2, 4.5, 4.2), &"burlap")
	st.ell_g(Vector3(56, 3.5, 36), Vector3(4.4, 3.8, 3.8), &"burlap")
	st.fill_box_g(Vector3i(48, 0, 30), Vector3i(58, 2, 38), &"burlap", 2)
	# Captured merchant wooden buckler leaning against the crate
	for dy in range(0, 10):
		for dx in range(-4, 5):
			if dx * dx + (dy - 5) * (dy - 5) <= 20:
				st.put_g(76 + dx, dy, 33, &"her_azure" if dx < 0 else &"her_or", 1)
				st.put_g(76 + dx, dy, 32, &"oak", 2)
	st.fill_box_g(Vector3i(75, 4, 34), Vector3i(77, 6, 34), &"iron", 0)

	# 6. Smoldering Lookout Campfire & Iron Billy-Pot Tripod (x=28, z=26)
	var fx := 28
	var fz := 26
	# Stone firepit ring
	for a_i in 24:
		var ang := (float(a_i) / 24.0) * TAU
		var sx := fx + roundi(cos(ang) * 7.2)
		var sz := fz + roundi(sin(ang) * 7.2)
		st.fill_box_g(Vector3i(sx - 1, 0, sz - 1), Vector3i(sx + 1, 3, sz + 1), &"dstone", posmod(a_i, 3))
	# Ash bed & crossed charred logs + glowing ember & hot core!
	st.ell_g(Vector3(fx, 1.0, fz), Vector3(6.0, 1.8, 6.0), &"ash")
	st.line6_g(Vector3i(fx - 5, 2, fz - 3), Vector3i(fx + 5, 3, fz + 3), &"doak", 2)
	st.line6_g(Vector3i(fx - 4, 2, fz + 4), Vector3i(fx + 4, 3, fz - 4), &"doak", 2)
	st.ell_g(Vector3(fx, 3.2, fz), Vector3(4.2, 2.4, 4.2), &"ember")
	st.ell_g(Vector3(fx, 5.2, fz), Vector3(2.4, 2.6, 2.4), &"hot")
	st.put_g(fx, 8, fz, &"hot", 0)
	st.add_light(Vector3(st.wp(fx, 12, fz)), &"FIRE", 2.7, 14.0)
	# Forked ash tripod & hanging iron camp-kettle (100% 6-connected to apex!)
	var apex := Vector3i(fx, 20, fz)
	for leg: Vector3i in [Vector3i(fx - 9, 0, fz - 6), Vector3i(fx + 9, 0, fz - 6), Vector3i(fx, 0, fz + 10)]:
		st.line6_g(leg, apex, &"ash_shaft", 1)
		st.line6_g(leg + Vector3i(1, 0, 0), apex, &"doak", 0)
	st.fill_box_g(Vector3i(fx - 1, 19, fz - 1), Vector3i(fx + 1, 21, fz + 1), &"rope", 0)
	# Iron chain straight down from apex to kettle
	st.line6_g(apex, Vector3i(fx, 13, fz), &"iron", 1)
	st.ell_g(Vector3(fx, 11.2, fz), Vector3(3.4, 2.8, 3.4), &"iron")
	# Lookout log seat beside firepit
	st.tube_g(Vector3(14, 3.0, 18), Vector3(20, 3.0, 35), 2.8, 2.6, &"bark")
	st.fill_box_g(Vector3i(13, 0, 18), Vector3i(20, 2, 35), &"bark", 2)

	# 7. Tall Crimson Ragged Outlaw Pennant (`HeraldryGenerator`) on north-east knoll (x=100, z=28)
	_stamp_heraldic_road_banner(st, 100, 28, arms, 66, true)

	# Wayside boulders & scrub brush framing the ambush
	_stamp_wayside_boulder(st, 110, 84, 7.0, 5.2, 6.2, true)
	_stamp_wayside_boulder(st, 10, 86, 6.0, 4.4, 5.4, true)
	_stamp_scrub_bush(st, 14, 42, 5, false)
	_stamp_scrub_bush(st, 110, 20, 6, false)

	st.door_world_pos = st.wp(62, 0, 88)
	st.walk_start_world = st.wp(62, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(62, 0, 72)
	st.anchors["barricade_center"] = st.wp(60, 8, 54)
	st.anchors["campfire"] = st.wp(fx, 6, fz)
	st.anchors["loot_crates"] = st.wp(68, 12, 26)
	st.anchors["outlaw_banner"] = st.wp(100, 50, 28)


static func _stamp_cheval_de_frise(st: _EncounterBuildState, x0: int, z0: int, x1: int, z1: int) -> void:
	# Grounded heavy A-frame end supports + thick horizontal spine timber at y = 7..9
	st.fill_box_g(Vector3i(x0 - 2, 0, z0 - 2), Vector3i(x0 + 2, 9, z0 + 2), &"doak", 1)
	st.fill_box_g(Vector3i(x1 - 2, 0, z1 - 2), Vector3i(x1 + 2, 9, z1 + 2), &"doak", 1)
	st.tube_g(Vector3(x0, 7.5, z0), Vector3(x1, 7.5, z1), 2.1, 2.1, &"oak")
	# 5 crossed sharpened ash stakes lashed through the spine beam!
	var perp := Vector2(float(z1 - z0), -float(x1 - x0)).normalized()
	for i in range(5):
		var t := 0.12 + 0.76 * (float(i) / 4.0)
		var mx := lerpf(float(x0), float(x1), t)
		var mz := lerpf(float(z0), float(z1), t)
		# Forward-pointing sharpened pike stake (grounded behind -> stabbing forward & upward!)
		var bot_a := Vector3i(roundi(mx - perp.x * 6.0), 0, roundi(mz - perp.y * 6.0))
		var top_a := Vector3i(roundi(mx + perp.x * 8.0), 18, roundi(mz + perp.y * 8.0))
		st.line6_g(bot_a, Vector3i(roundi(mx), 8, roundi(mz)), &"ash_shaft", 1)
		st.line6_g(Vector3i(roundi(mx), 8, roundi(mz)), top_a, &"ash_shaft", 0)
		# Seared iron-hardened spear tip
		st.put_g(top_a.x, top_a.y, top_a.z, &"doak", 2)
		# Opposing brace stake forming crisp X silhouette
		var bot_b := Vector3i(roundi(mx + perp.x * 5.0), 0, roundi(mz + perp.y * 5.0))
		var top_b := Vector3i(roundi(mx - perp.x * 6.0), 15, roundi(mz - perp.y * 6.0))
		st.line6_g(bot_b, Vector3i(roundi(mx), 8, roundi(mz)), &"oak", 1)
		st.line6_g(Vector3i(roundi(mx), 8, roundi(mz)), top_b, &"ash_shaft", 1)
		# Hemp rope lashing collar where X meets spine
		st.fill_box_g(Vector3i(roundi(mx) - 1, 6, roundi(mz) - 1), Vector3i(roundi(mx) + 1, 9, roundi(mz) + 1), &"rope", 0)


static func _stamp_trade_crate(st: _EncounterBuildState, x0: int, y0: int, z0: int, w: int, h: int, d: int) -> void:
	st.fill_box_g(Vector3i(x0, y0, z0), Vector3i(x0 + w - 1, y0 + h - 1, z0 + d - 1), &"plank", 1)
	# Frame rails + diagonal slat + iron corner brackets
	for ly in [y0, y0 + h - 1]:
		st.fill_box_g(Vector3i(x0, ly, z0), Vector3i(x0 + w - 1, ly, z0 + d - 1), &"oak", 1)
	for cx: int in [x0, x0 + w - 1]:
		for cz: int in [z0, z0 + d - 1]:
			st.fill_box_g(Vector3i(cx, y0, cz), Vector3i(cx, y0 + h - 1, cz), &"oak", 2)
			st.put_g(cx, y0, cz, &"iron", 0)
			st.put_g(cx, y0 + h - 1, cz, &"iron", 0)


# ===================================================================== 2. wandering_pedlar_cart

static func _build_wandering_pedlar_cart(st: _EncounterBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# 1. Sunlit country cobblestone road (z = 36..72) with flowered grassy verges
	st.fill_ground_pad(&"grass", &"drock")
	_stamp_cobble_highway(st, 36, 72, seed_v, false)

	# Gravel trading pull-off apron in front of the cart (x = 24..88, z = 68..86)
	for lz in range(66, 88):
		for lx in range(24, 90):
			var d := Vector2(float(lx - 56) * 0.65, float(lz - 74)).length()
			if d <= 22.0:
				var n := VoxelVolume.hash3(lx + seed_v, 29, lz)
				st.put_g(lx, -1, lz, &"path" if n < 0.62 else &"cobble", posmod(lx + lz, 3))

	# 2. Two-Wheeled Tinker's Handcart (cart body x = 34..80, z = 40..64, floor at y = 13..15)
	var wx_hub := 58
	var wy_hub := 13
	# Twin tall spoked iron-rimmed wheels on z = 38 and z = 66 (radius 13 -> grounded solidly at y = 0!)
	_stamp_standing_spoked_wheel(st, wx_hub, wy_hub, 38, 13, 8)
	_stamp_standing_spoked_wheel(st, wx_hub, wy_hub, 66, 13, 8)
	# Heavy oak axle beam spanning wheels + undercarriage chassis rails
	st.fill_box_g(Vector3i(wx_hub - 2, wy_hub - 1, 38), Vector3i(wx_hub + 2, wy_hub + 1, 66), &"doak", 0)
	st.fill_box_g(Vector3i(34, 14, 41), Vector3i(80, 15, 63), &"doak", 1)
	# Wooden cart deck floor (y = 16)
	st.fill_box_g(Vector3i(34, 16, 40), Vector3i(80, 16, 64), &"plank", 0)

	# Forward pulling shafts (x = 12..35) resting firmly on a grounded timber prop-leg at x = 22!
	for sz: int in [44, 60]:
		st.line6_g(Vector3i(35, 14, sz), Vector3i(12, 11, sz), &"oak", 0)
		st.line6_g(Vector3i(35, 15, sz), Vector3i(12, 12, sz), &"oak", 1)
		st.fill_box_g(Vector3i(12, 11, sz - 1), Vector3i(14, 12, sz + 1), &"leather", 0)
		# Grounded front resting prop legs under shafts (y = 0..13 -> 0 floaters!)
		st.fill_box_g(Vector3i(23, 0, sz - 1), Vector3i(25, 13, sz + 1), &"doak", 1)
	# Cross-bar joining pulling shafts
	st.fill_box_g(Vector3i(22, 12, 44), Vector3i(24, 13, 60), &"oak", 1)

	# Panelled Oak Cart Sideboards (y = 17..29), open display side on front (+Z, z=63..64 lower sill)
	# Back wall (z = 40..41), Left wall (x = 34..35), Right wall (x = 79..80)
	for ly in range(17, 30):
		for lx in range(34, 81):
			var is_rail := (ly == 17 or ly == 23 or ly == 29 or posmod(lx - 34, 9) == 0)
			st.put_g(lx, ly, 40, &"oak" if is_rail else &"plank", 1 if is_rail else 0)
			st.put_g(lx, ly, 41, &"oak" if is_rail else &"plank", 2)
		for lz in range(40, 65):
			var is_rail := (ly == 17 or ly == 23 or ly == 29 or posmod(lz - 40, 8) == 0)
			st.put_g(34, ly, lz, &"oak" if is_rail else &"plank", 1 if is_rail else 0)
			st.put_g(35, ly, lz, &"oak", 2)
			if ly <= 25 or lz <= 46 or lz >= 58:
				st.put_g(80, ly, lz, &"oak" if is_rail else &"plank", 1 if is_rail else 0)
				st.put_g(79, ly, lz, &"oak", 2)
	# Front counter rail (z = 63..64, lower y = 17..23 so wares & curios inside are vividly visible!)
	for ly in range(17, 24):
		for lx in range(34, 81):
			var is_trim := (ly == 23 or lx == 34 or lx == 80)
			st.put_g(lx, ly, 63, &"oak" if is_trim else &"plank", 0)
			st.put_g(lx, ly, 64, &"brass" if (ly == 23 and posmod(lx, 6) == 0) else &"oak", 1)

	# 4 Sturdy Corner & Mid Canopy Support Stanchions (y = 16..38) + Overhead Ridge Pole
	for px: int in [35, 57, 79]:
		for pz: int in [41, 63]:
			st.fill_box_g(Vector3i(px - 1, 16, pz - 1), Vector3i(px + 1, 38, pz + 1), &"oak", 1)
	# Projecting front & rear kettle/lantern rack beams (z = 64..69 at y = 37..38)
	st.fill_box_g(Vector3i(33, 37, 63), Vector3i(82, 38, 67), &"oak", 0)
	st.fill_box_g(Vector3i(79, 37, 41), Vector3i(87, 38, 63), &"oak", 0)

	# 3. Colorful Patchwork Canopy (Arched Hooped Roof y = 37..55, STRICT STYLE_RULES §3.4 Matte Cloth!)
	var patch_groups: Array[StringName] = [
		&"patch_ochre", &"crimson_cloth", &"patch_teal", &"canvas", &"patch_plum", &"her_azure"
	]
	var z_mid := 52.0
	var half_z := 14.5
	var arch_h := 17.5
	for lx in range(32, 84):
		var patch_col := (lx - 32) / 7
		for ang_i in range(0, 61):
			var theta := (float(ang_i) / 60.0) * PI
			var lz := roundi(z_mid - cos(theta) * half_z)
			var ly := 38 + roundi(sin(theta) * arch_h)
			var patch_row := int(ang_i / 14)
			var p_idx := posmod(patch_col * 3 + patch_row * 5, patch_groups.size())
			var grp: StringName = patch_groups[p_idx]
			var is_seam := (posmod(lx - 32, 7) == 0 or posmod(ang_i, 14) == 0)
			if is_seam:
				grp = &"rope"
			# 2-voxel thick curved shell guarantees 100% 6-connectivity across every arch step!
			st.put_g(lx, ly, lz, grp, 0 if sin(theta) > 0.55 else 1)
			st.put_g(lx, ly - 1, lz, grp, 2)
			if lz > 40:
				st.put_g(lx, ly, lz - 1, grp, 1)
			if lz < 64:
				st.put_g(lx, ly, lz + 1, grp, 1)
	# Scalloped patchwork hanging valance along front eave (z = 66..67, y = 34..38)
	for lx in range(32, 84):
		var tooth := posmod(lx - 32, 6)
		var y_lo := 34 if (tooth >= 1 and tooth <= 4) else 36
		var grp: StringName = patch_groups[posmod((lx - 32) / 6, patch_groups.size())]
		for ly in range(y_lo, 39):
			st.put_g(lx, ly, 66, &"her_fringe" if ly == y_lo else grp, 0)
			st.put_g(lx, ly, 65, grp, 2)
	# Back patchwork backdrop curtain closing the rear hoop (z = 40..41, y = 29..54)
	for lz in [40, 41]:
		for lx in range(35, 80):
			for ly in range(29, 39):
				var grp: StringName = patch_groups[posmod((lx / 8) + (ly / 5), patch_groups.size())]
				st.put_g(lx, ly, lz, grp, 1 if lz == 40 else 2)

	# 4. Hanging Gleaming Copper Kettles, Skillets & Brass Lanterns (6-connected via iron hooks!)
	for kx: int in [39, 49, 69]:
		st.line6_g(Vector3i(kx, 37, 67), Vector3i(kx, 31, 67), &"iron", 0)
		st.ell_g(Vector3(kx, 29.0, 67.0), Vector3(3.0, 2.5, 2.6), &"copper")
		# Copper spout & handle
		st.line6_g(Vector3i(kx + 2, 29, 67), Vector3i(kx + 4, 31, 67), &"copper", 0)
		st.put_g(kx, 32, 67, &"brass", 0)
	# Twin glowing hanging brass lanterns (front-left & rear-right rack)
	for lpos: Vector3i in [Vector3i(33, 37, 67), Vector3i(84, 37, 58)]:
		st.line6_g(lpos, lpos + Vector3i(0, -4, 0), &"iron", 0)
		st.fill_box_g(lpos + Vector3i(-1, -5, -1), lpos + Vector3i(1, -5, 1), &"brass", 0)
		st.fill_box_g(lpos + Vector3i(-1, -8, -1), lpos + Vector3i(1, -6, 1), &"lamp", 0)
		st.fill_box_g(lpos + Vector3i(-1, -9, -1), lpos + Vector3i(1, -9, 1), &"brass", 1)
		st.add_light(Vector3(st.wp(lpos.x, lpos.y - 7, lpos.z)), &"WARM", 2.0, 11.5)

	# 5. Rolled Bolts of Dyed Cloth & Locked Brass Curio Strongbox (inside cart & on roadside display bench!)
	# Stacked cylindrical cloth bolts inside the open cart bed (y = 17..26, z = 44..56)
	var bolt_specs := [
		[40, 19, 47, &"crimson_cloth"],
		[40, 19, 53, &"her_azure"],
		[40, 23, 50, &"patch_ochre"],
		[52, 19, 46, &"linen"],
		[52, 19, 52, &"patch_teal"],
	]
	for bs: Array in bolt_specs:
		var bx := int(bs[0])
		var by := int(bs[1])
		var bz := int(bs[2])
		var bg: StringName = bs[3]
		st.tube_g(Vector3(bx, by, bz), Vector3(bx + 10, by, bz), 2.3, 2.3, bg)
		st.fill_box_g(Vector3i(bx + 1, by - 2, bz - 1), Vector3i(bx + 9, by, bz + 1), bg, 2)
		# Decorative ribbon tie around middle of bolt
		st.fill_box_g(Vector3i(bx + 5, by - 2, bz - 2), Vector3i(bx + 5, by + 2, bz + 2), &"her_fringe", 0)

	# Prominent Locked Brass Curio Box on Pedlar's Folding Display Table (front-right x=66..84, z=70..80)
	for tx: int in [68, 82]:
		st.fill_box_g(Vector3i(tx, 0, 71), Vector3i(tx + 1, 10, 72), &"oak", 1)
		st.fill_box_g(Vector3i(tx, 0, 78), Vector3i(tx + 1, 10, 79), &"oak", 1)
	st.fill_box_g(Vector3i(66, 11, 70), Vector3i(84, 12, 80), &"plank", 0)
	# Draped matte crimson merchant table-runner
	st.fill_box_g(Vector3i(68, 12, 70), Vector3i(82, 13, 80), &"crimson_cloth", 0)
	# Locked Brass-Bound Curio Box (x = 70..80, y = 13..20, z = 72..78)
	st.fill_box_g(Vector3i(70, 13, 72), Vector3i(80, 19, 78), &"doak", 0)
	for lx: int in [70, 75, 80]:
		st.fill_box_g(Vector3i(lx, 13, 72), Vector3i(lx, 20, 78), &"brass", 0)
	st.fill_box_g(Vector3i(70, 19, 72), Vector3i(80, 20, 78), &"brass", 1)
	# Heavy iron padlock & golden hasp on front face of curio box
	st.fill_box_g(Vector3i(74, 15, 79), Vector3i(76, 18, 79), &"gold", 0)
	st.fill_box_g(Vector3i(75, 14, 79), Vector3i(75, 16, 79), &"iron", 0)
	# Curio glass phials & rolled parchment trinket beside the box
	st.fill_box_g(Vector3i(67, 13, 75), Vector3i(68, 16, 76), &"curio_glass", 0)
	st.fill_box_g(Vector3i(82, 13, 74), Vector3i(83, 17, 75), &"curio_glass", 2)
	st.put_g(82, 18, 74, &"gold", 0)

	# 6. Carved Stone Roadside Milestone (x=20, z=78, y=0..20)
	st.fill_box_g(Vector3i(15, 0, 74), Vector3i(25, 3, 82), &"dstone", 0)
	st.fill_box_g(Vector3i(17, 4, 76), Vector3i(23, 18, 80), &"ashlar", 0)
	st.ell_g(Vector3(20, 18.0, 78), Vector3(3.4, 3.0, 2.4), &"ashlar")
	# Recessed dark Roman-numeral chiselled inscription on front face (z = 80)
	st.fill_box_g(Vector3i(18, 12, 80), Vector3i(18, 16, 80), &"mortar", 0)
	st.fill_box_g(Vector3i(20, 12, 80), Vector3i(20, 16, 80), &"mortar", 0)
	st.fill_box_g(Vector3i(22, 12, 80), Vector3i(22, 16, 80), &"mortar", 0)
	st.fill_box_g(Vector3i(17, 4, 76), Vector3i(19, 6, 80), &"moss", 1)

	# 7. Tall Carved Oak Directional Signpost with Twin Arrow-Boards & Trail Lantern (x=98, z=28)
	st.fill_box_g(Vector3i(94, 0, 24), Vector3i(102, 3, 32), &"cobble", 1)
	st.fill_box_g(Vector3i(97, 3, 27), Vector3i(99, 54, 29), &"oak", 1)
	# Twin staggered directional arrow planks pointing West & East!
	st.fill_box_g(Vector3i(82, 42, 27), Vector3i(99, 47, 29), &"plank", 0)
	st.fill_box_g(Vector3i(79, 43, 28), Vector3i(81, 46, 28), &"plank", 0)
	st.put_g(78, 44, 28, &"oak", 0)
	st.put_g(78, 45, 28, &"oak", 0)
	st.fill_box_g(Vector3i(97, 34, 27), Vector3i(113, 39, 29), &"plank", 0)
	st.fill_box_g(Vector3i(114, 35, 28), Vector3i(116, 38, 28), &"plank", 0)
	st.put_g(117, 36, 28, &"oak", 0)
	st.put_g(117, 37, 28, &"oak", 0)
	# Painted letter dashes on sign boards
	for lx: int in [85, 88, 91, 94]:
		st.put_g(lx, 44, 29, &"doak", 2)
		st.put_g(lx, 45, 29, &"doak", 2)
	for lx: int in [101, 104, 107, 110]:
		st.put_g(lx, 36, 29, &"doak", 2)
		st.put_g(lx, 37, 29, &"doak", 2)
	# Small gabled timber cap & hanging signpost trail-lantern
	st.fill_box_g(Vector3i(95, 55, 25), Vector3i(101, 56, 31), &"doak", 0)
	st.fill_box_g(Vector3i(96, 57, 26), Vector3i(100, 58, 30), &"doak", 1)
	st.fill_box_g(Vector3i(97, 50, 30), Vector3i(99, 51, 35), &"iron", 0)
	st.line6_g(Vector3i(98, 50, 35), Vector3i(98, 46, 35), &"iron", 0)
	st.fill_box_g(Vector3i(97, 45, 34), Vector3i(99, 45, 36), &"brass", 0)
	st.fill_box_g(Vector3i(97, 42, 34), Vector3i(99, 44, 36), &"lamp", 0)
	st.fill_box_g(Vector3i(97, 41, 34), Vector3i(99, 41, 36), &"brass", 1)
	st.add_light(Vector3(st.wp(98, 43, 35)), &"WARM", 1.8, 11.0)

	# Flowered verge bushes
	_stamp_scrub_bush(st, 14, 24, 5, true)
	_stamp_scrub_bush(st, 108, 78, 5, true)

	st.door_world_pos = st.wp(62, 0, 84)
	st.walk_start_world = st.wp(62, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(74, 0, 76)
	st.anchors["pedlar_cart"] = st.wp(58, 22, 52)
	st.anchors["curio_box"] = st.wp(75, 16, 75)
	st.anchors["milestone"] = st.wp(20, 12, 78)
	st.anchors["signpost"] = st.wp(98, 44, 28)


# ===================================================================== 3. pilgrim_wayshrine_camp

static func _build_pilgrim_wayshrine_camp(st: _EncounterBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# 1. Cobblestone road foreground (z = 68..96) & semi-circular flagged stone sanctuary terrace (z = 16..70)
	st.fill_ground_pad(&"grass", &"drock")
	_stamp_cobble_highway(st, 70, 96, seed_v, false)

	var sx := 56
	var sz := 34
	for lz in range(14, 74):
		for lx in range(16, 104):
			var d := Vector2(float(lx - 58) * 0.80, float(lz - 46)).length()
			if d <= 34.0:
				var n := VoxelVolume.hash3(lx + seed_v, 37, lz)
				if d >= 31.0:
					st.put_g(lx, -1, lz, &"dstone", posmod(lx + lz, 3))
				elif n < 0.22:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))
				elif n < 0.62:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 2 + lz / 2, 4))
				else:
					st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))

	# Low mossy dry-stone sanctuary curbing arcs behind the shrine
	for a_i in range(0, 36):
		var ang := PI + (float(a_i) / 35.0) * PI
		var wx := 58 + roundi(cos(ang) * 41.0)
		var wz := 44 + roundi(sin(ang) * 28.0)
		if wz <= 44:
			st.fill_box_g(Vector3i(wx - 2, 0, wz - 2), Vector3i(wx + 2, 5, wz + 2), &"stone", posmod(a_i, 4))
			if posmod(a_i, 3) == 0:
				st.fill_box_g(Vector3i(wx - 1, 5, wz - 1), Vector3i(wx + 1, 6, wz + 1), &"moss", 1)

	# 2. Weathered Carved-Stone Wayside Cross & Reliquary Niche (x = 46..66, z = 24..44)
	# Three-tier stepped ashlar sanctuary plinth (y = 0..10)
	st.fill_box_g(Vector3i(sx - 12, 0, sz - 10), Vector3i(sx + 12, 3, sz + 12), &"dstone", 0)
	st.fill_box_g(Vector3i(sx - 9, 4, sz - 8), Vector3i(sx + 9, 7, sz + 9), &"stone", 1)
	st.fill_box_g(Vector3i(sx - 7, 8, sz - 6), Vector3i(sx + 7, 10, sz + 7), &"ashlar", 0)
	# Moss tufts tucked into the stone step corners
	for mp: Vector3i in [Vector3i(sx - 11, 4, sz + 10), Vector3i(sx + 10, 4, sz + 10), Vector3i(sx - 8, 8, sz + 7)]:
		st.fill_box_g(mp, mp + Vector3i(2, 0, 1), &"moss", 0)

	# Sculpted Gothic Reliquary Shrine Pillar (y = 11..42, carved arched niche opening toward +Z!)
	st.fill_box_g(Vector3i(sx - 6, 11, sz - 5), Vector3i(sx + 6, 40, sz + 4), &"ashlar", 1)
	# Side moulded pilasters / buttresses
	for side: int in [-1, 1]:
		st.fill_box_g(Vector3i(sx + side * 6 - 1, 11, sz - 4), Vector3i(sx + side * 6 + 1, 38, sz + 5), &"stone", 0)
		st.fill_box_g(Vector3i(sx + side * 6 - 1, 39, sz - 3), Vector3i(sx + side * 6 + 1, 41, sz + 4), &"ashlar", 0)
	# Carve pointed-arch reliquary niche recess (x = sx-3..sx+3, y = 19..34, z = sz+1..sz+4)
	for ly in range(19, 35):
		var half_w := 3 if ly < 29 else (2 if ly < 32 else (1 if ly < 34 else 0))
		for lx in range(sx - half_w, sx + half_w + 1):
			for lz in range(sz + 1, sz + 5):
				st.put_w(st.wp(lx, ly, lz), 0)
	# Carved stone reliquary sill shelf & gilded reliquary chalice/casket inside niche!
	st.fill_box_g(Vector3i(sx - 4, 17, sz + 1), Vector3i(sx + 4, 18, sz + 6), &"ashlar", 0)
	st.fill_box_g(Vector3i(sx - 1, 19, sz + 2), Vector3i(sx + 1, 20, sz + 3), &"brass", 0)
	st.fill_box_g(Vector3i(sx, 21, sz + 2), Vector3i(sx, 23, sz + 3), &"gold", 0)
	st.fill_box_g(Vector3i(sx - 2, 24, sz + 1), Vector3i(sx + 2, 26, sz + 3), &"gold", 1)
	st.put_g(sx, 27, sz + 2, &"curio_glass", 0)

	# Gabled Carved-Stone Canopy Rooflet (y = 40..51, stepped 6-connected layers!)
	for step in range(0, 11):
		var ly := 40 + step
		var hw := maxi(2, 8 - step / 2)
		var hd := maxi(2, 7 - step / 2)
		st.fill_box_g(Vector3i(sx - hw, ly, sz - hd), Vector3i(sx + hw, ly, sz + hd), &"stone" if step % 2 == 0 else &"ashlar", 0)
		if step >= 2 and step <= 7:
			st.put_g(sx - hw, ly, sz + hd, &"moss", 1)

	# Tall Weathered Medieval Ringed Wayside Cross atop the shrine (y = 51..78)
	st.fill_box_g(Vector3i(sx - 2, 51, sz - 2), Vector3i(sx + 2, 53, sz + 2), &"ashlar", 0)
	# Vertical cross shaft (y = 53..78)
	st.fill_box_g(Vector3i(sx - 1, 53, sz - 1), Vector3i(sx + 1, 78, sz + 1), &"ashlar", 0)
	# Horizontal cross arms (x = sx-9..sx+9, y = 66..69)
	st.fill_box_g(Vector3i(sx - 9, 66, sz - 1), Vector3i(sx + 9, 69, sz + 1), &"ashlar", 0)
	st.fill_box_g(Vector3i(sx - 10, 67, sz - 1), Vector3i(sx + 10, 68, sz + 1), &"stone", 0)
	# Carved Celtic stone nimbus ring joining shaft & arms (strictly 6-connected!)
	var prev_r := Vector3i(sx + 5, 67, sz)
	for ai in range(1, 37):
		var ang := (float(ai) / 36.0) * TAU
		var pt := Vector3i(sx + roundi(cos(ang) * 5.2), 67 + roundi(sin(ang) * 5.2), sz)
		st.line6_g(prev_r, pt, &"stone", 1)
		prev_r = pt
	# Moss accents on the cross shoulders
	st.fill_box_g(Vector3i(sx - 8, 70, sz), Vector3i(sx - 5, 70, sz), &"moss", 0)
	st.fill_box_g(Vector3i(sx + 5, 70, sz), Vector3i(sx + 7, 70, sz), &"moss", 1)

	# 3. Flickering Votive Beeswax Candles (clustered on niche sill & stepped stone plinth!)
	var candle_spots := [
		[sx - 3, 19, sz + 5, 3],
		[sx + 3, 19, sz + 5, 4],
		[sx - 5, 11, sz + 6, 4],
		[sx - 3, 11, sz + 6, 3],
		[sx + 4, 11, sz + 6, 5],
		[sx + 6, 11, sz + 5, 3],
		[sx - 7, 8, sz + 8, 3],
		[sx + 7, 8, sz + 8, 4],
	]
	for cs: Array in candle_spots:
		var cx := int(cs[0])
		var cy := int(cs[1])
		var cz := int(cs[2])
		var ch := int(cs[3])
		st.fill_box_g(Vector3i(cx, cy, cz), Vector3i(cx, cy + ch - 1, cz), &"beeswax", posmod(cx + cz, 3))
		st.put_g(cx, cy + ch, cz, &"hot", 0)
	st.add_light(Vector3(st.wp(sx, 24, sz + 7)), &"WARM", 1.75, 11.5)

	# Small wooden pilgrim offering-alms box beside shrine step (x = 40..45, z = 44..48)
	st.fill_box_g(Vector3i(41, 0, 44), Vector3i(43, 8, 46), &"oak", 1)
	st.fill_box_g(Vector3i(39, 9, 43), Vector3i(45, 14, 48), &"doak", 0)
	st.fill_box_g(Vector3i(41, 14, 45), Vector3i(43, 14, 46), &"brass", 0)

	# 4. Mossy Pilgrim Rest Bench, Leaning Walking Staves & Travel Knapsacks (x = 76..102, z = 34..54)
	# Heavy carved stone pedestals + thick weathered oak bench plank
	st.fill_box_g(Vector3i(78, 0, 38), Vector3i(82, 7, 46), &"stone", 1)
	st.fill_box_g(Vector3i(94, 0, 38), Vector3i(98, 7, 46), &"stone", 1)
	st.fill_box_g(Vector3i(76, 8, 37), Vector3i(100, 10, 47), &"oak", 0)
	st.fill_box_g(Vector3i(78, 0, 45), Vector3i(81, 3, 46), &"moss", 0)
	# Two tall pilgrim ash walking staves with iron ferrules & tied travel gourds leaning solidly on the bench!
	st.line6_g(Vector3i(75, 0, 48), Vector3i(79, 32, 42), &"ash_shaft", 0)
	st.put_g(75, 0, 48, &"iron", 0)
	st.fill_box_g(Vector3i(78, 25, 44), Vector3i(80, 28, 46), &"gourd", 0)
	st.line6_g(Vector3i(79, 27, 43), Vector3i(79, 27, 44), &"rope", 0)
	st.line6_g(Vector3i(81, 0, 49), Vector3i(84, 29, 43), &"ash_shaft", 1)
	st.put_g(81, 0, 49, &"iron", 0)
	# Bulging leather pilgrim knapsack & rolled woollen blanket bedroll resting on & beside the bench
	st.fill_box_g(Vector3i(87, 11, 39), Vector3i(94, 17, 45), &"leather", 0)
	st.fill_box_g(Vector3i(88, 17, 40), Vector3i(93, 18, 44), &"leather", 2)
	st.fill_box_g(Vector3i(90, 14, 45), Vector3i(91, 15, 45), &"brass", 0)
	# Rolled teal/moss wool bedroll strapped atop knapsack
	st.tube_g(Vector3(87, 19.5, 41), Vector3(94, 19.5, 41), 1.9, 1.9, &"blanket")
	st.fill_box_g(Vector3i(89, 18, 39), Vector3i(89, 21, 43), &"rope", 0)
	st.fill_box_g(Vector3i(92, 18, 39), Vector3i(92, 21, 43), &"rope", 0)
	# Second burlap pilgrim pack grounded beside the bench
	st.ell_g(Vector3(96, 4.0, 52), Vector3(4.5, 4.2, 3.8), &"burlap")
	st.fill_box_g(Vector3i(93, 0, 50), Vector3i(99, 2, 54), &"burlap", 2)

	# 5. Warm Ring-of-Stones Pilgrim Cooking Fire (x = 30, z = 58)
	var cfx := 30
	var cfz := 58
	for a_i in 22:
		var ang := (float(a_i) / 22.0) * TAU
		var rx := cfx + roundi(cos(ang) * 6.8)
		var rz := cfz + roundi(sin(ang) * 6.8)
		st.fill_box_g(Vector3i(rx - 1, 0, rz - 1), Vector3i(rx + 1, 3, rz + 1), &"cobble", posmod(a_i, 4))
	st.ell_g(Vector3(cfx, 1.0, cfz), Vector3(5.4, 1.6, 5.4), &"ash")
	st.line6_g(Vector3i(cfx - 4, 2, cfz - 3), Vector3i(cfx + 4, 3, cfz + 3), &"oak", 2)
	st.line6_g(Vector3i(cfx - 4, 2, cfz + 3), Vector3i(cfx + 4, 3, cfz - 3), &"oak", 2)
	st.ell_g(Vector3(cfx, 3.2, cfz), Vector3(3.8, 2.3, 3.8), &"ember")
	st.ell_g(Vector3(cfx, 5.2, cfz), Vector3(2.2, 2.6, 2.2), &"hot")
	st.put_g(cfx, 8, cfz, &"hot", 0)
	# Iron cooking tripod & copper pilgrim soup pot
	var capex := Vector3i(cfx, 19, cfz)
	for leg: Vector3i in [Vector3i(cfx - 8, 0, cfz - 5), Vector3i(cfx + 8, 0, cfz - 5), Vector3i(cfx, 0, cfz + 9)]:
		st.line6_g(leg, capex, &"iron", 1)
	st.line6_g(capex, Vector3i(cfx, 12, cfz), &"iron", 0)
	st.ell_g(Vector3(cfx, 10.6, cfz), Vector3(3.2, 2.5, 3.2), &"copper")
	st.add_light(Vector3(st.wp(cfx, 11, cfz)), &"FIRE", 2.5, 13.5)

	# Split-log pilgrim seat & flowered sanctuary shrubs
	st.tube_g(Vector3(16, 2.8, 52), Vector3(20, 2.8, 66), 2.5, 2.5, &"oak")
	st.fill_box_g(Vector3i(15, 0, 52), Vector3i(20, 2, 66), &"bark", 1)
	_stamp_scrub_bush(st, 16, 24, 5, true)
	_stamp_scrub_bush(st, 104, 24, 5, true)
	_stamp_wayside_boulder(st, 106, 62, 5.5, 4.0, 5.0, true)

	st.door_world_pos = st.wp(sx, 0, 82)
	st.walk_start_world = st.wp(sx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(sx, 0, 52)
	st.anchors["wayshrine_cross"] = st.wp(sx, 66, sz)
	st.anchors["reliquary_niche"] = st.wp(sx, 22, sz + 3)
	st.anchors["pilgrim_bench"] = st.wp(88, 12, 42)
	st.anchors["cooking_fire"] = st.wp(cfx, 6, cfz)


# ===================================================================== 4. overturned_tax_wagon

static func _build_overturned_tax_wagon(st: _EncounterBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "azure")))

	# 1. Grounded highway pad + dramatic diagonal crash skid-ruts into the north verge!
	st.fill_ground_pad(&"grass", &"drock")
	_stamp_cobble_highway(st, 34, 76, seed_v, true)
	for i in range(0, 44):
		var sx := 22 + i
		var sz := 64 - (i / 2)
		st.fill_box_g(Vector3i(sx - 2, -1, sz - 2), Vector3i(sx + 2, -1, sz + 2), &"mud", posmod(i, 3))
		st.fill_box_g(Vector3i(sx - 2, -1, sz + 8), Vector3i(sx + 2, -1, sz + 11), &"dirt", posmod(i, 4))

	# 2. Tilted Royal Treasury Cart (x = 34..82, z = 34..62, canted ~24 deg onto its rear/left side!)
	# Built as a continuous 6-connected tilted reinforced hull grounded along z = 34..42 so ZERO floaters!
	for lx in range(36, 80):
		var is_iron_rib := (lx == 36 or lx == 46 or lx == 58 or lx == 70 or lx == 79)
		for u_z in range(0, 26):
			var lz := 34 + u_z
			# Tilt elevation rises linearly across Z from y = 0 (crashed edge) to y = 11 (raised edge)!
			var base_y := (u_z * 11) / 25
			# Ground mud/timber wedge under the lowest third so hull rests firmly on ground
			if u_z <= 8:
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, base_y, lz), &"mud" if u_z <= 3 else &"doak", 1)
			# Thick oak & iron-strapped wagon floor slab (thickness 3 voxels)
			st.fill_box_g(Vector3i(lx, base_y, lz), Vector3i(lx, base_y + 2, lz), &"iron" if is_iron_rib else &"doak", 0)
			# Tilted armoured treasury wagon walls along left/right/rear ends + front open burst tailgate
			var on_side := (u_z <= 2 or u_z >= 23 or lx <= 38 or lx >= 77)
			if on_side:
				var wall_top := base_y + 16
				if u_z >= 23 and lx >= 50 and lx <= 68:
					# Burst-open treasury side panel where coin chests tumbled out!
					wall_top = base_y + 7
				for ly in range(base_y + 3, wall_top + 1):
					var is_band := is_iron_rib or (ly == base_y + 9 or ly == wall_top)
					var g: StringName = &"iron" if is_band else (&"oak" if (lx % 4 != 0) else &"doak")
					st.put_g(lx, ly, lz, g, 0 if is_band else 1)
					# Connect adjacent step vertically for guaranteed 6-connectivity
					if ly > base_y + 3:
						st.put_g(lx, ly - 1, lz, g, 1)

	# Half-torn Royal Canvas Hooped Wagon Tilt Cover draped over the canted hull (MATTE §3.4 CLOTH!)
	for lx in range(38, 76):
		var torn_gap := (lx >= 58 and lx <= 66)
		for ang_i in range(0, 48):
			if torn_gap and ang_i > 22:
				continue
			var theta := (float(ang_i) / 47.0) * PI
			var u_z := 12.5 - cos(theta) * 12.2
			var h_off := sin(theta) * 14.0
			var lz := clampi(34 + roundi(u_z), 34, 60)
			var base_y := (int(clampf(u_z, 0.0, 25.0)) * 11) / 25
			var ly := base_y + 15 + roundi(h_off)
			var is_royal_stripe := (posmod(lx - 38, 9) <= 2)
			var grp: StringName = g_pri if is_royal_stripe else &"canvas"
			if ang_i <= 3 or ang_i >= 44:
				grp = &"her_fringe"
			st.put_g(lx, ly, lz, grp, 0 if h_off > 7.0 else 1)
			st.put_g(lx, ly - 1, lz, grp, 2)
			st.put_g(lx, ly - 2, lz, grp, 2)

	# Upper Intact Spoked Wheel canted high on the raised right axle (x = 58, y = 21, z = 62)
	# Heavy tilted axle strut runs continuously from wagon floor directly to wheel hub!
	st.line6_g(Vector3i(58, 10, 56), Vector3i(58, 20, 62), &"doak", 0)
	st.line6_g(Vector3i(57, 10, 56), Vector3i(57, 20, 62), &"iron", 0)
	st.line6_g(Vector3i(59, 10, 56), Vector3i(59, 20, 62), &"doak", 1)
	# Wheel ring & spokes centered at (58, 21, 62) radius 10
	var wx_hi := 58
	var wy_hi := 21
	var wz_hi := 62
	st.fill_box_g(Vector3i(wx_hi - 2, wy_hi - 2, wz_hi - 1), Vector3i(wx_hi + 2, wy_hi + 2, wz_hi + 2), &"iron", 0)
	var prev_hi := Vector3i(wx_hi + 10, wy_hi, wz_hi)
	for ai in range(1, 49):
		var ang := (float(ai) / 48.0) * TAU
		var pt := Vector3i(wx_hi + roundi(cos(ang) * 10.0), wy_hi + roundi(sin(ang) * 10.0), wz_hi)
		var pt_in := Vector3i(wx_hi + roundi(cos(ang) * 9.0), wy_hi + roundi(sin(ang) * 9.0), wz_hi)
		st.line6_g(prev_hi, pt, &"iron", 0)
		st.line6_g(pt, pt_in, &"oak", 1)
		prev_hi = pt
	for si in 8:
		var ang := (float(si) / 8.0) * TAU
		st.line6_g(Vector3i(wx_hi, wy_hi, wz_hi), Vector3i(wx_hi + roundi(cos(ang) * 9.0), wy_hi + roundi(sin(ang) * 9.0), wz_hi), &"ash_shaft", 0)

	# 3. Snapped Spoked Wheel lying flat & broken on the cobblestones (x = 24, z = 74, y = 0..3)
	var swx := 26
	var swz := 74
	st.fill_box_g(Vector3i(swx - 2, 0, swz - 2), Vector3i(swx + 2, 3, swz + 2), &"iron", 1)
	# Broken 3/4 rim arc lying flat on the ground + splintered spokes
	var prev_sw := Vector3i(swx + 10, 1, swz)
	for ai in range(1, 38):
		var ang := (float(ai) / 48.0) * TAU
		var px := swx + roundi(cos(ang) * 10.0)
		var pz := swz + roundi(sin(ang) * 10.0)
		st.line6_g(prev_sw, Vector3i(px, 1, pz), &"iron", 0)
		st.line6_g(Vector3i(prev_sw.x, 0, prev_sw.z), Vector3i(px, 0, pz), &"oak", 1)
		st.put_g(px, 2, pz, &"oak", 0)
		prev_sw = Vector3i(px, 1, pz)
	for si in [0, 1, 2, 3, 4, 5]:
		var ang := (float(si) / 8.0) * TAU
		var srad := 9.0 if si != 4 else 5.5
		st.line6_g(Vector3i(swx, 1, swz), Vector3i(swx + roundi(cos(ang) * srad), 1, swz + roundi(sin(ang) * srad)), &"ash_shaft", 0)
		st.line6_g(Vector3i(swx, 0, swz), Vector3i(swx + roundi(cos(ang) * srad), 0, swz + roundi(sin(ang) * srad)), &"heartwood", 1)

	# 4. Splintered Yoke & Broken Draw-Poles jutting forward into the mud (x = 10..37, z = 44..56)
	st.line6_g(Vector3i(37, 5, 44), Vector3i(16, 1, 47), &"oak", 1)
	st.line6_g(Vector3i(37, 4, 44), Vector3i(16, 0, 47), &"doak", 1)
	st.line6_g(Vector3i(37, 8, 56), Vector3i(14, 1, 59), &"oak", 0)
	st.line6_g(Vector3i(37, 7, 56), Vector3i(14, 0, 59), &"doak", 1)
	# Snapped splintered heartwood tips
	st.fill_box_g(Vector3i(13, 0, 46), Vector3i(16, 2, 48), &"heartwood", 0)
	st.fill_box_g(Vector3i(11, 0, 58), Vector3i(14, 2, 60), &"heartwood", 0)
	# Curved ox-yoke crossbeam resting in the mud across the broken shafts
	st.fill_box_g(Vector3i(16, 0, 42), Vector3i(19, 3, 62), &"oak", 1)
	st.fill_box_g(Vector3i(17, 3, 46), Vector3i(18, 4, 50), &"iron", 0)
	st.fill_box_g(Vector3i(17, 3, 55), Vector3i(18, 4, 59), &"iron", 0)

	# 5. Spilled Iron-Bound Royal Tax Coin Chests & Scattered Parchment Tax Writs (x = 48..88, z = 64..86)
	# Chest 1: Burst-open Royal Treasury Coffer brimming & overflowing with gleaming gold coin!
	var c1x := 56
	var c1z := 72
	st.fill_box_g(Vector3i(c1x, 0, c1z), Vector3i(c1x + 12, 6, c1z + 8), &"doak", 0)
	for bx: int in [c1x, c1x + 6, c1x + 12]:
		st.fill_box_g(Vector3i(bx, 0, c1z), Vector3i(bx, 6, c1z + 8), &"iron", 0)
	# Open tilted lid propped against the rear edge of the chest
	st.fill_box_g(Vector3i(c1x, 6, c1z), Vector3i(c1x + 12, 11, c1z + 1), &"doak", 1)
	for bx: int in [c1x, c1x + 6, c1x + 12]:
		st.fill_box_g(Vector3i(bx, 6, c1z), Vector3i(bx, 11, c1z + 1), &"iron", 0)
	# Heaped gleaming gold crown coins inside chest & spilled cascading across the cobblestones!
	st.fill_box_g(Vector3i(c1x + 1, 5, c1z + 2), Vector3i(c1x + 11, 7, c1z + 7), &"gold", 0)
	st.ell_g(Vector3(c1x + 6, 1.5, c1z + 10.5), Vector3(6.5, 2.2, 4.2), &"gold")
	for sc: Vector2i in [Vector2i(53, 81), Vector2i(66, 83), Vector2i(71, 79), Vector2i(60, 86), Vector2i(49, 77)]:
		st.fill_box_g(Vector3i(sc.x, 0, sc.y), Vector3i(sc.x + 1, 0, sc.y + 1), &"gold", posmod(sc.x + sc.y, 2))

	# Chest 2: Sealed iron-bound tax strongbox tumbled to the east (x = 76..86, z = 68..75)
	st.fill_box_g(Vector3i(76, 0, 68), Vector3i(86, 7, 75), &"doak", 1)
	for bx: int in [76, 81, 86]:
		st.fill_box_g(Vector3i(bx, 0, 68), Vector3i(bx, 8, 75), &"iron", 0)
	st.fill_box_g(Vector3i(76, 7, 69), Vector3i(86, 8, 74), &"oak", 0)
	st.fill_box_g(Vector3i(80, 3, 75), Vector3i(82, 5, 76), &"brass", 0)
	st.put_g(81, 4, 76, &"wax_red", 0)

	# Rolled Parchment Royal Tax Writs with Crimson Wax Seals scattered on the cobbles!
	for wr: Array in [[44, 78, 7, 2], [72, 82, 6, 2], [84, 79, 7, 2], [50, 68, 6, 2]]:
		var wx := int(wr[0])
		var wz := int(wr[1])
		var wl := int(wr[2])
		st.fill_box_g(Vector3i(wx, 0, wz), Vector3i(wx + wl, 1, wz + 2), &"parchment", 0)
		st.put_g(wx + wl / 2, 1, wz + 1, &"wax_red", 0)

	# Dropped Glowing Brass Coach Lantern lying upright on the cobblestones beside the coin spill!
	st.fill_box_g(Vector3i(46, 0, 72), Vector3i(49, 1, 75), &"brass", 1)
	st.fill_box_g(Vector3i(46, 2, 72), Vector3i(49, 5, 75), &"lamp", 0)
	st.fill_box_g(Vector3i(46, 6, 72), Vector3i(49, 7, 75), &"brass", 0)
	st.add_light(Vector3(st.wp(47, 7, 73)), &"WARM", 2.2, 12.5)

	# 6. Towering Live `HeraldryGenerator` Royal Crown Banner planted boldly in the north-east verge (x=100, z=28)!
	_stamp_heraldic_road_banner(st, 100, 28, arms, 70, false)

	# Roadside boulders & verge brush
	_stamp_wayside_boulder(st, 108, 82, 6.2, 4.6, 5.5, true)
	_stamp_scrub_bush(st, 16, 22, 5, true)
	_stamp_scrub_bush(st, 110, 18, 5, false)

	st.door_world_pos = st.wp(62, 0, 92)
	st.walk_start_world = st.wp(62, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(62, 0, 78)
	st.anchors["wagon_hull"] = st.wp(58, 16, 48)
	st.anchors["snapped_wheel"] = st.wp(swx, 2, swz)
	st.anchors["coin_chest"] = st.wp(c1x + 6, 6, c1z + 4)
	st.anchors["royal_banner"] = st.wp(100, 52, 28)


# ===================================================================== 4-Way Cardinal Blit & Transform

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


static func _rot_world_pt(p: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var local := p - s_origin
	var rl := _rot_local_pt(local, canon_lot, facing)
	return d_origin + rl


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
		"arms_hash": String(res.get("arms_hash", "")),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _EncounterBuildState:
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

	func has_solid(lx: int, ly: int, lz: int) -> bool:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return false
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return false
		return vol.get_voxel(p.x, p.y, p.z) != 0

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"stone"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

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
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"stone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"WARM", energy := 1.8, rng := 10.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var arms: Dictionary = plan.get("arms", {})
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": RoadEncounterVoxelBuilder.audit_palette(pal),
			"arms_hash": String(arms.get("arms_hash", "")),
			"blazon": String(arms.get("blazon", "")),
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
		res["hash"] = RoadEncounterVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
