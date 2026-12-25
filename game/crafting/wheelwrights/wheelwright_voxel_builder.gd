class_name WheelwrightVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Wheelwrights, Heated Iron-Tire Shrink-Fitting,
## Sprung Royal Coaches, Heavy Caravan Wains & Siege Gun-Carriages (`game/crafting/wheelwrights/`).
##
## Exact 4 sculpted medieval wheelwright & carriage dioramas (1/16 m Barony voxel scale,
## 4-way cardinal facing):
##   1. `wheelwright_tyring_platform_and_pit`  — Outdoor cobbled smithy-yard with circular sunken
##                                               stone tyring plate, glowing cherry-red heated iron
##                                               tire ring lifted with iron tire-dogs onto a spoked
##                                               oak wheel, flanking wooden water-quench buckets &
##                                               stone trough, ash-spoke shaving horse & stacked elm hubs.
##   2. `coachbuilders_sprung_state_coach_barn`— Timber-framed royal coachhouse housing a crimson-and-
##                                               gold lacquered Sprung State Coach suspended on thick
##                                               leather thoroughbraces between swan-neck oak perches,
##                                               gilded finials, glazed coach windows, heraldic door
##                                               escutcheon (`HeraldryGenerator`) & coachman's box seat.
##   3. `heavy_caravan_wain_and_spoke_yard`    — Broad-wheeled merchant Heavy Freight Wain with arched
##                                               matte linen canvas hoop-tilt (§3.4), massive 6-inch
##                                               iron-shod dished wheels, iron-bound axle-box, stacked
##                                               oak felloes, banded trade casks & wooden loading gantry.
##   4. `siege_artillery_limber_park`          — Fortified ordnance yard featuring a bronze Siege Bombard
##                                               cradled on massive iron-strapped oak carriage cheeks
##                                               with wide-spoked artillery wheels, detachable front
##                                               limber, iron lifting-gin tripod, stacked stone shot
##                                               pyramid & matte royal ordnance banner (`HeraldryGenerator`).
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (including all 7 `HeraldryGenerator` tinctures)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"wheelwright_tyring_platform_and_pit",
	&"coachbuilders_sprung_state_coach_barn",
	&"heavy_caravan_wain_and_spoke_yard",
	&"siege_artillery_limber_park",
]

const LOT_SIZES := {
	&"wheelwright_tyring_platform_and_pit":   Vector3i(136, 84, 116),
	&"coachbuilders_sprung_state_coach_barn": Vector3i(140, 94, 116),
	&"heavy_caravan_wain_and_spoke_yard":     Vector3i(138, 90, 116),
	&"siege_artillery_limber_park":           Vector3i(140, 94, 116),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.78, 0.54)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, canvas hoop-tilt, hammercloth, rope, burlap & heraldic tincture group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"hammercloth",
	&"rope",
	&"burlap",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated Wheelwright, Royal Coachworks & Siege Ordnance palette (< 255 entries including 7 Heraldry tinctures).
const _WHEELWRIGHT_PALETTE_GROUPS := [
	# Cobbles, stone tyring plate, limestone ashlar, granite, roofs, plaster & turf
	[&"grass",        ["#4c7430", "#3d6124", "#5d883a", "#304f1c"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"soil",         ["#62472d", "#4f3822", "#755739", "#3d2a18"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"gravel",       ["#b5aa96", "#a19683", "#c8bda7"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",       ["#8a8378", "#767066", "#9f988c", "#635d54"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"tyre_stone",   ["#67635e", "#54504c", "#7a7570", "#43403d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",    ["#d8cdb6", "#c6b9a1", "#b3a58d", "#e5dcc8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",       ["#aca395", "#988f81", "#847c6f", "#c0b7a9"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"shot_stone",   ["#94908a", "#7c7872", "#aba7a0", "#64615c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",       ["#534f49", "#423f3a", "#66615a"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",       ["#968d7d", "#837b6c"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",        ["#434e5a", "#353f4a", "#546170", "#29313a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_tile",    ["#b85c3b", "#9e4b2e", "#cb6e4c", "#843c24"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",      ["#efe6d1", "#dfd3ba", "#ccc0a5"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",        ["#2a2724", "#1f1d1b", "#36332e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"char_ash",     ["#272422", "#3b3633", "#191716"],            0.0, false, VoxelPalette.Surface.SOIL],

	# Specialized Wheelwright Woods (Seasoned Elm Nave, Cleft Ash Spokes, Bent Oak Felloes), Lacquer & Leather
	[&"oak",          ["#7a5432", "#644427", "#4f341d", "#8e653f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",         ["#442c1a", "#342012", "#25160b"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_wood",     ["#cca974", "#b89460", "#dec08e", "#9e7c4c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"elm_hub",      ["#8f5b33", "#774926", "#a66d40", "#5d371b"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",        ["#9d7247", "#875f39", "#714e2e", "#af8458"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cask_wood",    ["#6f4526", "#59361d", "#845532"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"coach_crimson",["#9e1c20", "#bc282c", "#741215", "#d23a3e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"coach_velvet", ["#6c161c", "#841e26", "#4f0e13"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",      ["#5e341a", "#472511", "#764526", "#33190b"], 0.0, false, VoxelPalette.Surface.WOOD],

	# Forged Iron, Cast Iron Plate, Cast Bronze Siege Bombard, Brass, Gold Leaf & Quench Water
	[&"iron",         ["#4a5058", "#383d44", "#272a30", "#606772"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"cast_iron",    ["#31343a", "#24272c", "#42464e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_gun",   ["#9d7c40", "#82642f", "#b89552", "#654c21"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",        ["#e3b542", "#c4942b", "#9c711a", "#f5cd65"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",         ["#fde676", "#e7bc36", "#be8f18"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"quench_water", ["#2479a8", "#3592c2", "#1b5e87", "#53b2dc"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"steam_puff",   ["#eef4f8", "#d7e3eb", "#f9fcfd"],            0.0, false, VoxelPalette.Surface.MATTE],

	# Matte Non-Swaying Cloth, Linen Hoop-Tilt, Coachman Hammercloth, Rope & Burlap (STRICT STYLE_RULES §3.4!)
	[&"canvas",       ["#e5d9be", "#cfc1a3", "#b7a98b"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hammercloth",  ["#9a1e24", "#b82c32", "#701318"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",         ["#b59762", "#947849", "#cca972"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",       ["#a1865a", "#856d45", "#b89b6e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",   ["#d8aa32", "#f2d86c", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: 760°C Cherry-Red Heated Iron Hoop, Hearth Embers, Lanterns & Glazed Coach Windows
	[&"cherry_iron",  ["#ff4e14", "#ff7824", "#e02c08"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember_glow",   ["#ff9628", "#e84a12"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"forge_core",   ["#fff0a0", "#ffba34"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",         ["#ffe684", "#ffbc3e"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"win_warm",     ["#ffd778", "#eda436"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"tyring_platform", "tyring_pit", "shrink_fit", "wheelwright":
			return &"wheelwright_tyring_platform_and_pit"
		"coach_barn", "state_coach", "sprung_coach", "royal_coach":
			return &"coachbuilders_sprung_state_coach_barn"
		"caravan_wain", "freight_wain", "spoke_yard", "wain":
			return &"heavy_caravan_wain_and_spoke_yard"
		"siege_park", "gun_carriage", "limber_park", "bombard":
			return &"siege_artillery_limber_park"
	return &"wheelwright_tyring_platform_and_pit"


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


## Builds compact 8-bit `VoxelPalette` strictly < 255 entries, registering all 7 `HeraldryGenerator` tinctures.
static func make_wheelwright_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"wheelwrights_coaches_siege"
	for row: Array in _WHEELWRIGHT_PALETTE_GROUPS:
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
		"cloth_roughness_min": CLOTH_SHADER_ROUGHNESS,
		"cloth_metallic": CLOTH_SHADER_METALLIC,
	}


static func _resolve_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("workshop_id", p_seed * 31 + 709), p_seed * 31 + 709)
	var cid := String(spec.get("culture_id", "imperial"))
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, {
		"entity_kind": "royal_coachworks",
		"entity_name": String(spec.get("workshop_name", "Crown Royal Coachworks")),
		"banner_shape": "swallowtail",
		"division": String(spec.get("division", "per_pale")),
		"field_primary": String(spec.get("field_primary", "gules")),
		"field_secondary": String(spec.get("field_secondary", "azure")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_gules"


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"wheelwright_tyring_platform_and_pit")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7401))), 7401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 84, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_arms(spec, p_seed)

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
		"forge_lit": bool(spec.get("forge_lit", true)),
	}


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
	var pal := make_wheelwright_palette()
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
		var st := _WheelBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _WheelBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _WheelBuildState) -> void:
	match did:
		&"wheelwright_tyring_platform_and_pit":
			_build_tyring_platform_and_pit(st)
		&"coachbuilders_sprung_state_coach_barn":
			_build_sprung_state_coach_barn(st)
		&"heavy_caravan_wain_and_spoke_yard":
			_build_heavy_caravan_wain_and_spoke_yard(st)
		&"siege_artillery_limber_park":
			_build_siege_artillery_limber_park(st)


# ==============================================================================
# Shared Sculpted Wheel, Heraldry, Lantern, Barrel & Timber Stamps
# ==============================================================================

static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 135 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 210 or absi(ny - 470) <= 130) else 0
	return 0


## Sculpted vertical dished wheel aligned along the X-Y plane (axle along Z), touching ground at `y = 0`!
## Guarantees solid 6-connectivity from ground contact through iron tire, oak felloe, 8-12 cleft ash spokes & elm nave.
static func _stamp_vertical_wheel_xy(
	st: _WheelBuildState,
	cx: int,
	cz: int,
	radius: int,
	rim_thick: int,
	tire_group: StringName = &"iron",
	hub_cap_group: StringName = &"brass",
	dish_dir_z: int = 1
) -> void:
	var cy := radius
	var z0 := cz - rim_thick / 2
	var z1 := z0 + rim_thick - 1
	var r_outer2 := radius * radius
	var r_tire_in2 := (radius - 1) * (radius - 1)
	var r_felloe_in2 := maxi(4, (radius - 3) * (radius - 3))
	var r_hub := clampi(radius / 4, 2, 4)

	# Outer iron tire + inner bent oak felloe ring (guaranteed grounded at y = 0!)
	for dy in range(-radius, radius + 1):
		var wy := cy + dy
		if wy < 0:
			continue
		for dx in range(-radius, radius + 1):
			var d2 := dx * dx + dy * dy
			if d2 <= r_outer2 and d2 >= r_felloe_in2:
				var grp := tire_group if d2 >= r_tire_in2 else &"oak"
				var sh := 0 if dy > 0 else (1 if dx < 0 else 2)
				for lz in range(z0, z1 + 1):
					st.put_g(cx + dx, wy, lz, grp, sh)
	# Ensure firm 3-voxel bottom ground-contact footpad at y = 0 so wheel never relies on diagonal edge!
	for dx in range(-2, 3):
		for lz in range(z0, z1 + 1):
			st.put_g(cx + dx, 0, lz, tire_group, 2)
			st.put_g(cx + dx, 1, lz, tire_group, 1)

	# Seasoned Elm Nave (Hub) protruding slightly outward (conical dish offset!)
	var hub_z0 := z0 - 1
	var hub_z1 := z1 + 2 if dish_dir_z >= 0 else z1 + 1
	if dish_dir_z < 0:
		hub_z0 = z0 - 2
	for dy in range(-r_hub, r_hub + 1):
		for dx in range(-r_hub, r_hub + 1):
			if dx * dx + dy * dy <= r_hub * r_hub + 1:
				for lz in range(hub_z0, hub_z1 + 1):
					var is_band := (lz == hub_z0 or lz == hub_z1)
					st.put_g(cx + dx, cy + dy, lz, &"iron" if is_band else &"elm_hub", 1 if dy < 0 else 0)
	# Brass/iron hubcap boss on the outside face
	var cap_z := hub_z1 + 1 if dish_dir_z >= 0 else hub_z0 - 1
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if absi(dx) + absi(dy) <= 1:
				st.put_g(cx + dx, cy + dy, cap_z, hub_cap_group, 0)

	# 8 sturdy 6-connected cleft Ash Spokes radiating from Elm Nave to Oak Felloe with 5° dish slope!
	var spoke_dirs: Array[Vector2] = [
		Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0),
		Vector2(0.707, 0.707), Vector2(-0.707, 0.707), Vector2(0.707, -0.707), Vector2(-0.707, -0.707),
		Vector2(0.924, 0.383), Vector2(-0.924, 0.383), Vector2(0.383, 0.924), Vector2(-0.383, 0.924),
	]
	var spoke_mid_z := (z0 + z1) / 2
	var hub_mid_z := spoke_mid_z + dish_dir_z
	for sd: Vector2 in spoke_dirs:
		var sx := cx + roundi(sd.x * float(radius - 2))
		var sy := cy + roundi(sd.y * float(radius - 2))
		st.line6_g(Vector3i(cx, cy, hub_mid_z), Vector3i(sx, sy, spoke_mid_z), &"ash_wood", 0)
		# Reinforce vertical cardinal spokes slightly for rich visual silhouette
		if absf(sd.x) < 0.1 or absf(sd.y) < 0.1:
			st.line6_g(Vector3i(cx, cy, spoke_mid_z), Vector3i(sx, sy, spoke_mid_z), &"ash_wood", 1)


## Sculpted iron-hooped wooden water bucket or trade cask grounded at `base_y`.
static func _stamp_wooden_bucket(st: _WheelBuildState, cx: int, base_y: int, cz: int, filled_water: bool = true) -> void:
	for ly in range(base_y, base_y + 8):
		var r := 3 if ly < base_y + 4 else 4
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var on_edge := d2 >= (r - 1) * (r - 1)
					if ly == base_y:
						st.put_g(cx + dx, ly, cz + dz, &"oak", 2)
					elif on_edge:
						var is_hoop := (ly == base_y + 2 or ly == base_y + 6)
						st.put_g(cx + dx, ly, cz + dz, &"iron" if is_hoop else &"plank", posmod(dx + dz, 3))
					elif filled_water and ly <= base_y + 6:
						st.put_g(cx + dx, ly, cz + dz, &"quench_water", posmod(dx + dz + ly, 4))


static func _stamp_trade_cask(st: _WheelBuildState, cx: int, base_y: int, cz: int, h: int = 12, r_mid: int = 5) -> void:
	for dy in range(h):
		var r := r_mid if (dy >= 2 and dy <= h - 3) else (r_mid - 1)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var is_hoop := (dy == 2 or dy == h - 3) and d2 >= (r - 1) * (r - 1)
					st.put_g(cx + dx, base_y + dy, cz + dz, &"iron" if is_hoop else &"cask_wood", posmod(dx + dy, 3))


static func _stamp_brass_lantern(st: _WheelBuildState, x: int, y: int, z: int, out_x: int = 0, out_z: int = 1, energy := 2.0) -> void:
	st.fill_box_g(Vector3i(x, y, z), Vector3i(x + out_x * 3, y, z + out_z * 3), &"iron", 1)
	var lx := x + out_x * 3
	var lz := z + out_z * 3
	st.put_g(lx, y - 1, lz, &"brass", 0)
	st.fill_box_g(Vector3i(lx - 1, y - 2, lz - 1), Vector3i(lx + 1, y - 2, lz + 1), &"brass", 1)
	st.fill_box_g(Vector3i(lx - 1, y - 4, lz - 1), Vector3i(lx + 1, y - 3, lz + 1), &"lamp", 0)
	st.fill_box_g(Vector3i(lx - 1, y - 5, lz - 1), Vector3i(lx + 1, y - 5, lz + 1), &"brass", 2)
	st.add_light(Vector3(st.wp(lx, y - 3, lz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", energy, 13.0)


## Wall-mounted heraldic banner (anchored strictly into solid wall at `z_wall`, matte non-swaying cloth §3.4).
static func _stamp_heraldic_wall_banner(
	st: _WheelBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 22
) -> void:
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)

	var div := String(arms.get("division", "per_pale")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 5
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
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 2 or u == bw - 3) else 0
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h and not bmp.is_empty():
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					if gy >= 0 and gy < bmp.size():
						var rstr := String(bmp[gy])
						if gx >= 0 and gx < rstr.length() and rstr[gx] != ".":
							grp = gc
							sh = 0 if rstr[gx] == "+" else (2 if rstr[gx] == "-" else 1)
							proud = true
			st.put_g(lx, ly, z_wall + 1, grp, 2)
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


## Grounded flagpole standard with matte heraldic royal ordnance banner (0 floaters, matte §3.4).
static func _stamp_heraldic_pole_banner(
	st: _WheelBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	flag_len: int = 18,
	flag_h: int = 12,
	dir_x: int = 1
) -> void:
	st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 3, pz + 2), &"ashlar", 1)
	st.fill_box_g(Vector3i(px, base_y, pz), Vector3i(px, base_y + pole_h, pz), &"doak", 0)
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px, base_y + pole_h + 4, pz), &"gold", 0)
	st.put_g(px - 1, base_y + pole_h + 2, pz, &"brass", 0)
	st.put_g(px + 1, base_y + pole_h + 2, pz, &"brass", 0)

	var top_y := base_y + pole_h - 1
	for u in range(1, flag_len + 1):
		st.put_g(px + dir_x * u, top_y + 1, pz, &"brass", 1)

	var div := String(arms.get("division", "per_pale")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])

	for v in range(flag_h):
		var ly := top_y - v
		for u in range(1, flag_len + 1):
			var lx := px + dir_x * u
			# Swallowtail notch at outer tip
			var tip_d := flag_len - u
			var mid_v := absi(v - flag_h / 2)
			if tip_d < 4 and mid_v < (4 - tip_d):
				continue
			var is_trim := (v == 0 or v == flag_h - 1 or u == 1)
			var grp: StringName = &"her_fringe"
			var sh := 0
			if not is_trim:
				var nx := ((u - flag_len / 2) * 1000) / maxi(1, flag_len / 2)
				var ny := (v * 1000) / maxi(1, flag_h)
				grp = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				var cu := u - 3
				var cv := v - 1
				var cw := flag_len - 7
				var ch := flag_h - 2
				if cu >= 0 and cu < cw and cv >= 0 and cv < ch and not bmp.is_empty():
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, cw)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch)
					if gy >= 0 and gy < bmp.size():
						var rstr := String(bmp[gy])
						if gx >= 0 and gx < rstr.length() and rstr[gx] != ".":
							grp = gc
							sh = 0
			st.put_g(lx, ly, pz, grp, sh)
			st.put_g(lx, ly, pz + 1, grp, sh)


# ==============================================================================
# Diorama 1: Wheelwright Tyring Platform & Pit (760°C Cherry-Red Heated Iron Hoop!)
# ==============================================================================

static func _build_tyring_platform_and_pit(st: _WheelBuildState) -> void:
	st.fill_ground_pad(&"cobble", &"drock")
	var arms: Dictionary = st.plan["arms"]

	# 1. Cobble yard border & grass fringe at outer edges
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lx < 6 or lx >= st.lot.x - 6 or lz >= st.lot.z - 6:
				st.put_g(lx, -1, lz, &"grass", posmod(lx / 2 + lz / 2, 4))
			elif posmod(lx, 7) == 0 or posmod(lz, 7) == 0:
				st.put_g(lx, -1, lz, &"dstone", posmod(lx + lz, 3))

	# 2. Half-timbered Open-Front Wheelwright Workshop Shed along rear (x = 10..126, z = 8..34)
	var sx0 := 10
	var sx1 := 126
	var sz0 := 8
	var sz1 := 34
	# Low ashlar foundation wall & plaster rear wall
	st.fill_masonry_box(Vector3i(sx0, 0, sz0), Vector3i(sx1, 10, sz0 + 2), &"ashlar")
	st.fill_box_g(Vector3i(sx0, 11, sz0), Vector3i(sx1, 34, sz0 + 1), &"plaster", 0)
	# Timber corner & bay posts + diagonal braces
	for px: int in [sx0, 36, 68, 98, sx1 - 1]:
		st.fill_box_g(Vector3i(px - 1, 0, sz0), Vector3i(px + 1, 35, sz0 + 2), &"doak", 0)
		st.fill_box_g(Vector3i(px - 1, 0, sz1 - 1), Vector3i(px + 1, 32, sz1 + 1), &"doak", 0)
		st.line6_g(Vector3i(px, 26, sz1), Vector3i(px, 32, sz0 + 2), &"oak", 0)
	# Horizontal tie beams & fascia beam
	st.fill_box_g(Vector3i(sx0, 31, sz1 - 1), Vector3i(sx1, 33, sz1 + 1), &"doak", 0)
	st.fill_box_g(Vector3i(sx0, 18, sz0 + 1), Vector3i(sx1, 19, sz0 + 2), &"doak", 0)
	# Left stone forge hearth & chimney flue rising cleanly through clay-tile roof (x = 14..32, z = 10..27)
	st.fill_masonry_box(Vector3i(14, 0, 10), Vector3i(32, 11, 27), &"dstone")
	# Stone side cheek piers & rear chimney masonry grounding the forge hood solidly from y = 0..72!
	st.fill_masonry_box(Vector3i(14, 11, 10), Vector3i(16, 26, 22), &"dstone")
	st.fill_masonry_box(Vector3i(30, 11, 10), Vector3i(32, 26, 22), &"dstone")
	st.fill_masonry_box(Vector3i(16, 11, 10), Vector3i(30, 26, 13), &"dstone")
	st.fill_box_g(Vector3i(17, 11, 14), Vector3i(29, 13, 24), &"char_ash", 0)
	if bool(st.plan.get("forge_lit", true)):
		st.fill_box_g(Vector3i(19, 12, 16), Vector3i(27, 14, 22), &"ember_glow", 0)
		st.fill_box_g(Vector3i(21, 14, 18), Vector3i(25, 16, 20), &"forge_core", 0)
		st.add_light(Vector3(st.wp(23, 18, 21)) + Vector3(0.5, 0.5, 0.5), &"FORGE", 2.4, 16.0)
	# Hood & tapered chimney stack up to y = 72
	st.fill_masonry_box(Vector3i(15, 22, 10), Vector3i(31, 30, 22), &"dstone")
	st.fill_masonry_box(Vector3i(19, 30, 11), Vector3i(27, 70, 19), &"ashlar")
	st.fill_masonry_box(Vector3i(18, 70, 10), Vector3i(28, 72, 20), &"dstone")
	# Steep pitched clay-tile shed roof grounded directly onto front fascia (z=35, y=32..33) & rear wall (z=8, y=32..33)!
	for dy in range(0, 16):
		var zf := sz1 + 2 - dy
		var zb := sz0 - 1 + dy
		if zb > zf:
			break
		for lx in range(sx0 - 2, sx1 + 3):
			# Leave chimney clearance
			if lx >= 19 and lx <= 27 and zb <= 19 and zf >= 11:
				if dy >= 6:
					continue
			st.fill_box_g(Vector3i(lx, 32 + dy, zf - 1), Vector3i(lx, 33 + dy, zf), &"clay_tile", posmod(lx / 2 + dy, 4))
			st.fill_box_g(Vector3i(lx, 32 + dy, zb), Vector3i(lx, 33 + dy, zb + 1), &"clay_tile", posmod(lx / 2 + dy, 4))
	# Heraldic Guild Banner on rear shed wall
	_stamp_heraldic_wall_banner(st, 82, 29, sz0 + 1, arms, 6, 17)
	# Hanging forge lanterns under eave
	_stamp_brass_lantern(st, 36, 30, sz1 + 1, 0, 1, 1.9)
	_stamp_brass_lantern(st, 98, 30, sz1 + 1, 0, 1, 1.9)

	# 3. HERO CENTERPIECE: Circular Sunken Stone Tyring Plate + Spoked Oak Wheel + Glowing 760°C Cherry-Red Iron Hoop!
	var tcx := 68
	var tcz := 68
	# Circular recessed stone tyring platform (r = 24 outer stone kerb, r = 20 cast-iron bedplate!)
	for dx in range(-24, 25):
		for dz in range(-24, 25):
			var d2 := dx * dx + dz * dz
			if d2 <= 24 * 24:
				if d2 >= 20 * 20:
					st.fill_box_g(Vector3i(tcx + dx, 0, tcz + dz), Vector3i(tcx + dx, 2, tcz + dz), &"tyre_stone", posmod(dx + dz, 4))
				else:
					st.put_g(tcx + dx, 0, tcz + dz, &"cast_iron", posmod(dx + dz, 3))
					st.put_g(tcx + dx, 1, tcz + dz, &"cast_iron", 1)

	# Central vertical iron screw-spindle & hold-down cone clamping the Elm Nave onto the tyring plate!
	st.fill_box_g(Vector3i(tcx - 1, 1, tcz - 1), Vector3i(tcx + 1, 13, tcz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(tcx - 4, 11, tcz - 1), Vector3i(tcx + 4, 12, tcz + 1), &"iron", 1) # iron T-handle bar

	# Horizontal 12-Spoke Dished Oak Wheel resting on the tyring plate (`y = 2..6`, radius = 16)!
	for dx in range(-16, 17):
		for dz in range(-16, 17):
			var d2 := dx * dx + dz * dz
			if d2 <= 20:
				# Seasoned Elm Nave (Hub)
				st.fill_box_g(Vector3i(tcx + dx, 2, tcz + dz), Vector3i(tcx + dx, 8, tcz + dz), &"elm_hub", posmod(dx + dz, 3))
			elif d2 >= 13 * 13 and d2 <= 16 * 16:
				# Bent Oak Felloes (Rim segments)
				st.fill_box_g(Vector3i(tcx + dx, 2, tcz + dz), Vector3i(tcx + dx, 5, tcz + dz), &"oak", posmod(dx / 2 + dz / 2, 4))

	# 12 radial cleft Ash Spokes connecting Elm Nave to Oak Felloes!
	var spokes_2d: Array[Vector2] = [
		Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0),
		Vector2(0.866, 0.5), Vector2(-0.866, 0.5), Vector2(0.866, -0.5), Vector2(-0.866, -0.5),
		Vector2(0.5, 0.866), Vector2(-0.5, 0.866), Vector2(0.5, -0.866), Vector2(-0.5, -0.866),
	]
	for sp2: Vector2 in spokes_2d:
		var ex := tcx + roundi(sp2.x * 14.5)
		var ez := tcz + roundi(sp2.y * 14.5)
		st.line6_g(Vector3i(tcx, 5, tcz), Vector3i(ex, 4, ez), &"ash_wood", 0)
		st.line6_g(Vector3i(tcx, 4, tcz), Vector3i(ex, 3, ez), &"ash_wood", 1)

	# GLOWING CHERRY-RED HEATED IRON TIRE HOOP (760°C!) slightly canted as iron tire-dogs lever it onto the oak felloe!
	for dx in range(-18, 19):
		for dz in range(-18, 19):
			var d2 := dx * dx + dz * dz
			if d2 >= 16 * 16 and d2 <= 18 * 18:
				# Gently tilted: seated cleanly on back half (`dz < 0`, `y = 2..5`), lifted 2 voxels on front (`dz > 0`, `y = 4..7`)
				var lift := clampi((dz + 16) / 10, 0, 3)
				var y_lo := 2 + lift
				var y_hi := 5 + lift
				# Connect lifted rim directly down to oak felloe at inner boundary so 0 floaters!
				if d2 <= 17 * 17:
					st.fill_box_g(Vector3i(tcx + dx, 2, tcz + dz), Vector3i(tcx + dx, y_hi, tcz + dz), &"cherry_iron", posmod(dx + dz, 3))
				else:
					st.fill_box_g(Vector3i(tcx + dx, y_lo, tcz + dz), Vector3i(tcx + dx, y_hi, tcz + dz), &"cherry_iron", posmod(dx + dz, 3))
	st.add_light(Vector3(st.wp(tcx, 9, tcz)) + Vector3(0.5, 0.5, 0.5), &"FORGE", 2.8, 18.0)

	# Two forged Iron Tire-Dogs (long hooked tyring levers) levering the glowing cherry-red hoop down!
	st.line6_g(Vector3i(tcx - 16, 4, tcz + 8), Vector3i(tcx - 28, 16, tcz + 18), &"iron", 0)
	st.line6_g(Vector3i(tcx - 16, 3, tcz + 8), Vector3i(tcx - 16, 7, tcz + 8), &"iron", 1)
	st.line6_g(Vector3i(tcx + 16, 4, tcz + 8), Vector3i(tcx + 28, 16, tcz + 18), &"iron", 0)
	st.line6_g(Vector3i(tcx + 16, 3, tcz + 8), Vector3i(tcx + 16, 7, tcz + 8), &"iron", 1)

	# 4. Circular Brushwood Tire-Heating Fire Pit on the Left (`x = 24, z = 60`)!
	var fcx := 24
	var fcz := 56
	for dx in range(-12, 13):
		for dz in range(-12, 13):
			var d2 := dx * dx + dz * dz
			if d2 <= 12 * 12 and d2 >= 9 * 9:
				st.fill_box_g(Vector3i(fcx + dx, 0, fcz + dz), Vector3i(fcx + dx, 3, fcz + dz), &"dstone", posmod(dx + dz, 3))
			elif d2 < 9 * 9:
				st.put_g(fcx + dx, 0, fcz + dz, &"char_ash", posmod(dx + dz, 3))
				if d2 <= 49:
					st.put_g(fcx + dx, 1, fcz + dz, &"ember_glow", posmod(dx + dz, 2))
					if d2 <= 16:
						st.fill_box_g(Vector3i(fcx + dx, 2, fcz + dz), Vector3i(fcx + dx, 3, fcz + dz), &"forge_core", 0)
	# Second spare heated iron hoop glowing inside the brushwood fire ring!
	for dx in range(-8, 9):
		for dz in range(-8, 9):
			var d2 := dx * dx + dz * dz
			if d2 >= 50 and d2 <= 68:
				st.fill_box_g(Vector3i(fcx + dx, 1, fcz + dz), Vector3i(fcx + dx, 3, fcz + dz), &"cherry_iron", posmod(dx + dz, 3))
	st.add_light(Vector3(st.wp(fcx, 7, fcz)) + Vector3(0.5, 0.5, 0.5), &"FORGE", 2.2, 14.0)

	# 5. Flanking Stone Water-Quench Trough & 3 Wooden Water-Quench Buckets (`x = 98..124, z = 44..78`)!
	st.fill_masonry_box(Vector3i(102, 0, 44), Vector3i(124, 9, 64), &"limestone")
	st.fill_box_g(Vector3i(105, 3, 47), Vector3i(121, 9, 61), &"quench_water", 0)
	for lx in range(105, 122):
		for lz in range(47, 62):
			st.put_g(lx, 9, lz, &"quench_water", posmod(lx + lz, 4))
	# Three iron-hooped wooden water-quench buckets poised right beside the tyring plate!
	_stamp_wooden_bucket(st, 96, 0, 68, true)
	_stamp_wooden_bucket(st, 92, 0, 82, true)
	_stamp_wooden_bucket(st, 42, 0, 84, true)

	# 6. Radial Ash-Spoke Shaving Horse (`x = 14..42, z = 82..102`) & Stacked Seasoned Elm Hubs (`x = 98..126, z = 84..106`)!
	# Shaving horse bench (sloped oak plank, 4 splayed legs, foot-clamp lever & ash spoke billet)
	st.fill_box_g(Vector3i(16, 0, 86), Vector3i(18, 9, 88), &"oak", 0)
	st.fill_box_g(Vector3i(16, 0, 96), Vector3i(18, 9, 98), &"oak", 0)
	st.fill_box_g(Vector3i(34, 0, 86), Vector3i(36, 9, 88), &"oak", 0)
	st.fill_box_g(Vector3i(34, 0, 96), Vector3i(36, 9, 98), &"oak", 0)
	st.fill_box_g(Vector3i(14, 9, 85), Vector3i(38, 11, 99), &"plank", 0)
	st.fill_box_g(Vector3i(24, 11, 88), Vector3i(34, 14, 96), &"oak", 1) # inclined shaving ramp
	st.fill_box_g(Vector3i(27, 4, 91), Vector3i(29, 18, 93), &"doak", 0) # clamping jaw upright
	st.fill_box_g(Vector3i(20, 14, 91), Vector3i(36, 15, 93), &"ash_wood", 0) # cleft ash spoke being shaved!

	# Pyramid stack of 3-year seasoned Elm Naves (Hubs) on timber skids (`x = 100..124, z = 84..104`)
	st.fill_box_g(Vector3i(100, 0, 85), Vector3i(124, 1, 87), &"doak", 0)
	st.fill_box_g(Vector3i(100, 0, 101), Vector3i(124, 1, 103), &"doak", 0)
	for row_y in range(2):
		var count_h := 3 - row_y
		for hi in range(count_h):
			var hcx := 105 + row_y * 3 + hi * 6
			var hy := 4 + row_y * 5
			for lz in range(85, 104):
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						if dx * dx + dy * dy <= 10:
							st.put_g(hcx + dx, hy + dy, lz, &"elm_hub", posmod(dx + dy + lz / 3, 4))

	# Leaning finished spoked wheel against the right rear shed post
	_stamp_vertical_wheel_xy(st, 112, 34, 11, 3, &"iron", &"brass", 1)

	st.door_world_pos = st.wp(68, 0, 108)
	st.walk_start_world = st.wp(68, 0, 112)
	st.walk_target_world = st.wp(68, 2, 68)
	st.anchors["tyring_plate"] = st.wp(68, 4, 68)
	st.anchors["quench_trough"] = st.wp(113, 9, 54)
	st.anchors["shaving_horse"] = st.wp(26, 14, 92)


# ==============================================================================
# Diorama 2: Coachbuilder's Sprung State Coach Barn (Crimson & Gold + Thoroughbraces!)
# ==============================================================================

static func _build_sprung_state_coach_barn(st: _WheelBuildState) -> void:
	st.fill_ground_pad(&"cobble", &"drock")
	var arms: Dictionary = st.plan["arms"]

	# 1. Timber-Framed Royal Coachhouse Cutaway (Rear + Left + Right bay walls open toward +Z camera!)
	var bx0 := 8
	var bx1 := 132
	var bz0 := 8
	var bz1 := 98
	# Ashlar stone coachhouse floor curb & raised timber sill walls
	st.fill_masonry_box(Vector3i(bx0, 0, bz0), Vector3i(bx1, 12, bz0 + 3), &"limestone")
	st.fill_box_g(Vector3i(bx0, 13, bz0), Vector3i(bx1, 50, bz0 + 2), &"plaster", 0)
	# Left cutaway side wall (partial height in front so coach stays completely unobstructed!)
	st.fill_masonry_box(Vector3i(bx0, 0, bz0), Vector3i(bx0 + 3, 12, 56), &"limestone")
	st.fill_box_g(Vector3i(bx0, 13, bz0), Vector3i(bx0 + 2, 50, 56), &"plaster", 0)
	# Right cutaway rear bay
	st.fill_masonry_box(Vector3i(bx1 - 3, 0, bz0), Vector3i(bx1, 12, 56), &"limestone")
	st.fill_box_g(Vector3i(bx1 - 2, 13, bz0), Vector3i(bx1, 50, 56), &"plaster", 0)
	# Massive dark-oak timber framing posts & arched roof trusses (framing the coachhouse without blocking front view!)
	for px: int in [bx0 + 1, 40, 70, 100, bx1 - 1]:
		st.fill_box_g(Vector3i(px - 1, 0, bz0 + 1), Vector3i(px + 1, 52, bz0 + 3), &"doak", 0)
	for px_f: int in [bx0 + 1, bx1 - 1]:
		st.fill_box_g(Vector3i(px_f - 1, 0, 54), Vector3i(px_f + 1, 52, 57), &"doak", 0)
		st.fill_box_g(Vector3i(px_f - 1, 0, bz1 - 2), Vector3i(px_f + 1, 30, bz1), &"doak", 0)
	# Rear horizontal timber framing rails & diamond cross-bracing
	st.fill_box_g(Vector3i(bx0, 26, bz0 + 2), Vector3i(bx1, 28, bz0 + 3), &"doak", 0)
	st.fill_box_g(Vector3i(bx0, 50, bz0 + 1), Vector3i(bx1, 52, bz0 + 4), &"doak", 0)
	st.fill_box_g(Vector3i(bx0, 50, 54), Vector3i(bx1, 52, 57), &"doak", 0)
	# Steep blue-slate gable roof covering the rear half of the coachhouse (`z = 7..58`) grounded onto wall plates (`y=51..52`)!
	var ridge_y := 51
	for dy in range(0, 26):
		var zf := 58 - dy
		var zb := 7 + dy
		if zb > zf:
			break
		ridge_y = 52 + dy
		for lx in range(bx0 - 2, bx1 + 3):
			st.fill_box_g(Vector3i(lx, 51 + dy, zf - 1), Vector3i(lx, 52 + dy, zf), &"slate", posmod(lx / 2 + dy, 4))
			st.fill_box_g(Vector3i(lx, 51 + dy, zb), Vector3i(lx, 52 + dy, zb + 1), &"slate", posmod(lx / 2 + dy, 4))
	# Gilded ridge crest seated solidly on roof peak
	st.fill_box_g(Vector3i(bx0, ridge_y, 31), Vector3i(bx1, ridge_y + 2, 34), &"gold", 0)
	# Rear warm glazed coachhouse windows + hanging Royal Heraldic Banner
	for wx: int in [22, 108]:
		st.fill_box_g(Vector3i(wx, 29, bz0 + 2), Vector3i(wx + 12, 42, bz0 + 3), &"doak", 0)
		st.fill_box_g(Vector3i(wx + 2, 31, bz0 + 2), Vector3i(wx + 10, 40, bz0 + 3), &"win_warm", 0)
		st.fill_box_g(Vector3i(wx + 6, 31, bz0 + 3), Vector3i(wx + 6, 40, bz0 + 3), &"doak", 0)
	_stamp_heraldic_wall_banner(st, 70, 47, bz0 + 2, arms, 9, 25)
	_stamp_brass_lantern(st, bx0 + 2, 46, 56, 1, 0, 2.2)
	_stamp_brass_lantern(st, bx1 - 2, 46, 56, -1, 0, 2.2)

	# 2. HERO CENTERPIECE: Crimson-and-Gold Lacquered SPRUNG ROYAL STATE COACH (`x = 24..116, z = 44..88`)!
	var fx_ax := 38    # Front axle X (smaller steering wheels, r = 11)
	var rx_ax := 100   # Rear axle X (tall stately wheels, r = 15)
	var wz_back := 48
	var wz_front := 82
	var wz_mid := (wz_back + wz_front) / 2  # 65

	# Four tall gilded-hub dished spoked wheels grounded firmly at y = 0!
	_stamp_vertical_wheel_xy(st, fx_ax, wz_back,  11, 3, &"iron", &"gold", -1)
	_stamp_vertical_wheel_xy(st, fx_ax, wz_front, 11, 3, &"iron", &"gold",  1)
	_stamp_vertical_wheel_xy(st, rx_ax, wz_back,  15, 3, &"iron", &"gold", -1)
	_stamp_vertical_wheel_xy(st, rx_ax, wz_front, 15, 3, &"iron", &"gold",  1)

	# Heavy forged-iron & oak front/rear axles spanning between left and right wheels
	st.fill_box_g(Vector3i(fx_ax - 1, 10, wz_back), Vector3i(fx_ax + 1, 12, wz_front), &"iron", 0)
	st.fill_box_g(Vector3i(rx_ax - 1, 14, wz_back), Vector3i(rx_ax + 1, 16, wz_front), &"iron", 0)
	# Front carved oak bolster & rear bolster over axles
	st.fill_box_g(Vector3i(fx_ax - 3, 12, wz_back + 3), Vector3i(fx_ax + 3, 16, wz_front - 3), &"doak", 0)
	st.fill_box_g(Vector3i(rx_ax - 3, 16, wz_back + 3), Vector3i(rx_ax + 3, 20, wz_front - 3), &"doak", 0)

	# Sweeping Twin SWAN-NECK OAK PERCHES arcing elegantly between front and rear axles!
	for pz: int in [wz_mid - 7, wz_mid + 7]:
		for lx in range(fx_ax, rx_ax + 1):
			var t := float(lx - fx_ax) / float(rx_ax - fx_ax)
			# Sweeping swan-neck arch dipping low under the coach cabin and rising gracefully to each axle bolster
			var arch_y := 13 + roundi(sin(t * PI) * -4.0 + t * 4.0)
			if lx < fx_ax + 10:
				arch_y = 14 + (fx_ax + 10 - lx) / 3
			elif lx > rx_ax - 10:
				arch_y = 16 + (lx - (rx_ax - 10)) / 3
			st.fill_box_g(Vector3i(lx, arch_y, pz - 1), Vector3i(lx, arch_y + 2, pz + 1), &"doak", 0)
			if posmod(lx, 6) == 0:
				st.put_g(lx, arch_y + 2, pz + 1, &"gold", 0)

	# Tall Curved Iron-and-Gilt C-SPRINGS / Suspension Standards fore & aft!
	for pz: int in [wz_back + 5, wz_front - 5]:
		# Front curved C-spring jack rising from front bolster to y = 36
		st.line6_g(Vector3i(fx_ax, 16, pz), Vector3i(fx_ax - 3, 28, pz), &"iron", 0)
		st.line6_g(Vector3i(fx_ax - 3, 28, pz), Vector3i(fx_ax + 3, 36, pz), &"iron", 0)
		st.fill_box_g(Vector3i(fx_ax + 2, 35, pz - 1), Vector3i(fx_ax + 4, 37, pz + 1), &"gold", 0)
		# Rear curved C-spring jack rising from rear bolster to y = 38
		st.line6_g(Vector3i(rx_ax, 20, pz), Vector3i(rx_ax + 4, 30, pz), &"iron", 0)
		st.line6_g(Vector3i(rx_ax + 4, 30, pz), Vector3i(rx_ax - 2, 38, pz), &"iron", 0)
		st.fill_box_g(Vector3i(rx_ax - 3, 37, pz - 1), Vector3i(rx_ax - 1, 39, pz + 1), &"gold", 0)

		# THICK LEATHER THOROUGHBRASE SUSPENSION STRAPS cradling the suspended royal cabin!
		st.line6_g(Vector3i(fx_ax + 3, 35, pz), Vector3i(50, 21, pz), &"leather", 0)
		st.line6_g(Vector3i(fx_ax + 3, 34, pz), Vector3i(50, 20, pz), &"leather", 1)
		st.line6_g(Vector3i(rx_ax - 2, 37, pz), Vector3i(88, 21, pz), &"leather", 0)
		st.line6_g(Vector3i(rx_ax - 2, 36, pz), Vector3i(88, 20, pz), &"leather", 1)
		st.fill_box_g(Vector3i(50, 19, pz - 1), Vector3i(88, 21, pz + 1), &"leather", 0)

	# SUSPENDED CRIMSON-AND-GOLD LACQUERED ROYAL STATE COACH BODY (`x = 48..90, y = 21..54, z = 51..79`)!
	var cx0 := 48
	var cx1 := 90
	var cy0 := 21
	var cy1 := 52
	var cz0 := wz_back + 3
	var cz1 := wz_front - 3
	# Tapered boat-hull lower body (narrower at bottom sill, flaring gracefully to waist rail at y = 34)
	for ly in range(cy0, cy1 + 1):
		var inset_x := maxi(0, (32 - ly) / 3) if ly < 32 else 0
		var x_a := cx0 + inset_x
		var x_b := cx1 - inset_x
		for lz in range(cz0, cz1 + 1):
			for lx in range(x_a, x_b + 1):
				var on_shell := (lx <= x_a + 1 or lx >= x_b - 1 or lz <= cz0 + 1 or lz >= cz1 - 1 or ly <= cy0 + 1 or ly >= cy1 - 1)
				if not on_shell:
					continue
				# Gold leaf trim bands along sill, waist-belt, corner pillars & roof cornice!
				var is_gold := (ly == cy0 + 1 or ly == 35 or ly == cy1 or lx == x_a or lx == x_b)
				st.put_g(lx, ly, lz, &"gold" if is_gold else &"coach_crimson", posmod(lx / 4 + ly / 4, 3))

	# Glazed Coach Windows (front & back sides, golden interior candlelight glow!)
	for wx_a: int in [53, 64, 77]:
		var wx_b := wx_a + (10 if wx_a == 64 else 8)
		st.fill_box_g(Vector3i(wx_a, 37, cz1 - 1), Vector3i(wx_b, 48, cz1), &"win_warm", 0)
		st.fill_box_g(Vector3i(wx_a, 37, cz0), Vector3i(wx_b, 48, cz0 + 1), &"win_warm", 0)
		# Delicate gilded window frames
		st.fill_box_g(Vector3i(wx_a - 1, 36, cz1), Vector3i(wx_b + 1, 36, cz1 + 1), &"gold", 0)
		st.fill_box_g(Vector3i(wx_a - 1, 49, cz1), Vector3i(wx_b + 1, 49, cz1 + 1), &"gold", 0)
	st.add_light(Vector3(st.wp(69, 43, cz1 + 4)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.8, 12.0)

	# LIVE HERALDRYGENERATOR DOOR ESCUTCHEON on the front-facing Crimson Coach Door (`x = 63..75, y = 23..34, z = cz1`)!
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var div := String(arms.get("division", "per_pale")).to_lower()
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
	for dy in range(11):
		var ly := 34 - dy
		var half_sw := 6 if dy < 7 else maxi(1, 6 - (dy - 6))
		for dx in range(-half_sw, half_sw + 1):
			var lx := 69 + dx
			var is_rim := (dy == 0 or absi(dx) == half_sw or dy == 10)
			var grp: StringName = &"gold"
			if not is_rim:
				var nx := (dx * 1000) / maxi(1, half_sw)
				var ny := (dy * 1000) / 11
				grp = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				if not bmp.is_empty():
					var gx := ((dx + 5) * HeraldryGenerator.CHARGE_RES) / 11
					var gy := (dy * HeraldryGenerator.CHARGE_RES) / 11
					if gy >= 0 and gy < bmp.size():
						var rstr := String(bmp[gy])
						if gx >= 0 and gx < rstr.length() and rstr[gx] != ".":
							grp = gc
			st.put_g(lx, ly, cz1 + 1, grp, 0)

	# Domed Royal Coach Roof + 4 Gilded Corner Urn Finials + Central Crown Finial!
	for dy in range(1, 5):
		st.fill_box_g(Vector3i(cx0 + dy * 2, cy1 + dy, cz0 + dy * 2), Vector3i(cx1 - dy * 2, cy1 + dy, cz1 - dy * 2), &"coach_velvet" if dy < 4 else &"gold", 0)
	for fp: Vector2i in [Vector2i(cx0 + 2, cz0 + 2), Vector2i(cx1 - 2, cz0 + 2), Vector2i(cx0 + 2, cz1 - 2), Vector2i(cx1 - 2, cz1 - 2)]:
		st.fill_box_g(Vector3i(fp.x - 1, cy1 + 1, fp.y - 1), Vector3i(fp.x + 1, cy1 + 6, fp.y + 1), &"gold", 0)
		st.put_g(fp.x, cy1 + 7, fp.y, &"gold", 0)
	# Central gilded crown crest atop coach roof
	st.fill_box_g(Vector3i(66, cy1 + 5, wz_mid - 3), Vector3i(72, cy1 + 9, wz_mid + 3), &"gold", 0)
	st.put_g(69, cy1 + 10, wz_mid, &"gold", 0)

	# Brass Coach Lamps flanking the front & rear pillars
	_stamp_brass_lantern(st, cx0, 46, cz1 + 1, -1, 0, 1.5)
	_stamp_brass_lantern(st, cx1, 46, cz1 + 1, 1, 0, 1.5)

	# COACHMAN'S ELEVATED BOX SEAT draped in Matte Crimson Hammercloth (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(fx_ax - 6, 16, wz_mid - 10), Vector3i(fx_ax + 6, 28, wz_mid + 10), &"oak", 0)
	# Matte hammercloth drapery skirt + gold fringe (`Surface.CLOTH`, `sway == 0.0`)
	for lz in range(wz_mid - 11, wz_mid + 12):
		for lx in range(fx_ax - 7, fx_ax + 8):
			var on_skirt := (lx == fx_ax - 7 or lx == fx_ax + 7 or lz == wz_mid - 11 or lz == wz_mid + 11)
			if on_skirt:
				st.fill_box_g(Vector3i(lx, 21, lz), Vector3i(lx, 29, lz), &"hammercloth", posmod(lx + lz, 3))
				st.put_g(lx, 20, lz, &"her_fringe", 0)
	st.fill_box_g(Vector3i(fx_ax - 5, 29, wz_mid - 9), Vector3i(fx_ax + 5, 31, wz_mid + 9), &"leather", 0)
	# Twin coach draught pole extending toward left apron
	st.fill_box_g(Vector3i(12, 11, wz_mid - 1), Vector3i(fx_ax - 3, 13, wz_mid + 1), &"doak", 0)
	st.fill_box_g(Vector3i(12, 0, wz_mid - 1), Vector3i(14, 11, wz_mid + 1), &"oak", 1) # timber prop jack grounding pole!

	# Rear Footman's Standing Platform & Lacquer Gilding Workbench
	st.fill_box_g(Vector3i(rx_ax + 2, 18, wz_mid - 9), Vector3i(rx_ax + 12, 20, wz_mid + 9), &"doak", 0)
	st.fill_box_g(Vector3i(rx_ax + 10, 20, wz_mid - 9), Vector3i(rx_ax + 11, 30, wz_mid - 8), &"iron", 0)
	st.fill_box_g(Vector3i(rx_ax + 10, 20, wz_mid + 8), Vector3i(rx_ax + 11, 30, wz_mid + 9), &"iron", 0)

	# Spare gilded coach wheel resting against right stone pier & lacquer bench in rear corner
	_stamp_vertical_wheel_xy(st, 120, 42, 10, 3, &"iron", &"gold", 1)
	st.fill_box_g(Vector3i(18, 0, 18), Vector3i(46, 11, 28), &"plank", 0)
	st.fill_box_g(Vector3i(22, 12, 20), Vector3i(26, 16, 24), &"coach_crimson", 0) # crimson lacquer pot
	st.fill_box_g(Vector3i(32, 12, 20), Vector3i(36, 16, 24), &"gold", 0)          # gold-leaf gilding box

	st.door_world_pos = st.wp(70, 0, 108)
	st.walk_start_world = st.wp(70, 0, 112)
	st.walk_target_world = st.wp(69, 2, 72)
	st.anchors["royal_coach"] = st.wp(69, 36, wz_mid)
	st.anchors["coach_door_heraldry"] = st.wp(69, 29, cz1 + 1)
	st.anchors["coachman_box"] = st.wp(fx_ax, 30, wz_mid)


# ==============================================================================
# Diorama 3: Heavy Caravan Wain & Spoke Yard (6-Inch Broad Rims & Matte Canvas Tilt!)
# ==============================================================================

static func _build_heavy_caravan_wain_and_spoke_yard(st: _WheelBuildState) -> void:
	st.fill_ground_pad(&"gravel", &"drock")

	# 1. Metalled King's Road & timber yard perimeter fence along rear (`z = 8..10`)
	for lz in range(44, 96):
		for lx in range(0, st.lot.x):
			st.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))
	for lx in range(8, 130):
		if posmod(lx, 12) == 8:
			st.fill_box_g(Vector3i(lx, 0, 8), Vector3i(lx + 1, 14, 9), &"doak", 0)
		st.put_g(lx, 5, 8, &"oak", 0)
		st.put_g(lx, 11, 8, &"oak", 0)

	# 2. HERO CENTERPIECE: BROAD-WHEELED IRON-SHOD HEAVY FREIGHT WAIN (6-Inch Broad Rims!) (`x = 20..88, z = 44..86`)
	var fx := 34
	var rx := 74
	var wz_b := 48
	var wz_f := 82
	var wz_m := (wz_b + wz_f) / 2  # 65

	# Four MASSIVE 6-INCH BROAD-RIMMED IRON-SHOD DISHED WHEELS (`rim_thick = 5` voxels wide!)
	_stamp_vertical_wheel_xy(st, fx, wz_b, 12, 5, &"iron", &"iron", -1)
	_stamp_vertical_wheel_xy(st, fx, wz_f, 12, 5, &"iron", &"iron",  1)
	_stamp_vertical_wheel_xy(st, rx, wz_b, 15, 5, &"iron", &"iron", -1)
	_stamp_vertical_wheel_xy(st, rx, wz_f, 15, 5, &"iron", &"iron",  1)

	# Forged Iron-Bound Axle-Boxes & heavy oak bolsters
	st.fill_box_g(Vector3i(fx - 2, 10, wz_b), Vector3i(fx + 2, 14, wz_f), &"iron", 0)
	st.fill_box_g(Vector3i(rx - 2, 13, wz_b), Vector3i(rx + 2, 17, wz_f), &"iron", 0)
	st.fill_box_g(Vector3i(fx - 4, 14, wz_b + 3), Vector3i(fx + 4, 18, wz_f - 3), &"doak", 0)
	st.fill_box_g(Vector3i(rx - 4, 17, wz_b + 3), Vector3i(rx + 4, 21, wz_f - 3), &"doak", 0)

	# Heavy longitudinal oak reach beams + flared planked Freight Wain Bed (`x = 22..88, y = 18..34, z = 51..79`)
	st.fill_box_g(Vector3i(24, 17, wz_b + 4), Vector3i(86, 20, wz_f - 4), &"oak", 0)
	for ly in range(21, 35):
		var flare := (ly - 21) / 5
		var z_a := (wz_b + 4) - flare
		var z_b := (wz_f - 4) + flare
		var x_a := 24 - flare
		var x_b := 86 + flare
		for lz in range(z_a, z_b + 1):
			st.put_g(x_a, ly, lz, &"plank", posmod(ly + lz / 3, 4))
			st.put_g(x_b, ly, lz, &"plank", posmod(ly + lz / 3, 4))
		for lx in range(x_a, x_b + 1):
			var is_strap := (posmod(lx - x_a, 14) == 0 or ly == 34)
			st.put_g(lx, ly, z_a, &"iron" if is_strap else &"plank", posmod(lx / 4 + ly, 3))
			st.put_g(lx, ly, z_b, &"iron" if is_strap else &"plank", posmod(lx / 4 + ly, 3))

	# Banded Oak Trade Casks & Burlap Sacks packed tightly inside the Freight Wain bed!
	_stamp_trade_cask(st, 36, 21, wz_m - 6, 12, 5)
	_stamp_trade_cask(st, 52, 21, wz_m - 5, 12, 5)
	_stamp_trade_cask(st, 70, 21, wz_m,     12, 5)
	st.fill_box_g(Vector3i(32, 21, wz_m + 3), Vector3i(46, 29, wz_m + 11), &"burlap", 0)
	st.fill_box_g(Vector3i(50, 21, wz_m + 3), Vector3i(62, 28, wz_m + 11), &"burlap", 1)

	# ARCHED MATTE LINEN CANVAS HOOP-TILT (STRICT STYLE_RULES §3.4: `Surface.CLOTH`, `sway == 0.0`, `glow == false`!)
	# Seated directly on the flared oak wain side rails (`z = 50` & `z = 80`, `arch_r = 15`) -> 0 floaters!
	var arch_r := 15
	for lx in range(23, 88):
		var is_rib := (posmod(lx - 23, 12) == 0)
		var is_end := (lx == 23 or lx == 87)
		for dz in range(-arch_r, arch_r + 1):
			var lz := wz_m + dz
			var h_sq := arch_r * arch_r - dz * dz
			if h_sq < 0:
				continue
			var arch_y := 34 + roundi(sqrt(float(h_sq)) * 1.25)
			var next_dz := dz + (1 if dz < 0 else -1)
			var next_h := arch_r * arch_r - next_dz * next_dz
			var next_y := 34 + roundi(sqrt(float(maxi(0, next_h))) * 1.25)
			var y_lo := mini(arch_y, next_y)
			var y_hi := maxi(arch_y, next_y)
			for ly in range(y_lo, y_hi + 1):
				var grp: StringName = &"oak" if (is_rib and ly == y_lo) else &"canvas"
				var sh := 0 if ly > 48 else (1 if dz < 0 else 2)
				st.put_g(lx, ly, lz, grp, sh)
			if is_end and absi(dz) == arch_r:
				st.fill_box_g(Vector3i(lx, 34, lz), Vector3i(lx, y_hi, lz), &"oak", 0)
	# Connect canvas arch cleanly down to wain rail along both sides (`z = 50..51` & `z = 79..80`)
	for lx in range(23, 88):
		st.fill_box_g(Vector3i(lx, 33, wz_m - arch_r), Vector3i(lx, 38, wz_m - arch_r + 1), &"canvas", 1)
		st.fill_box_g(Vector3i(lx, 33, wz_m + arch_r - 1), Vector3i(lx, 38, wz_m + arch_r), &"canvas", 2)

	# Heavy twin draught tongue grounded at front left by folding timber rest
	st.fill_box_g(Vector3i(8, 13, wz_m - 2), Vector3i(24, 15, wz_m + 2), &"doak", 0)
	st.fill_box_g(Vector3i(10, 0, wz_m - 1), Vector3i(12, 13, wz_m + 1), &"oak", 1)

	# 3. WOODEN LOADING GANTRY & HOISTED TRADE CASK (`x = 98..128, z = 40..78`)!
	# Twin A-frame oak gantry towers with overhead ridge beam, iron pulley & rope sling!
	for gz: int in [44, 76]:
		st.fill_box_g(Vector3i(102, 0, gz - 1), Vector3i(105, 58, gz + 1), &"doak", 0)
		st.fill_box_g(Vector3i(122, 0, gz - 1), Vector3i(125, 58, gz + 1), &"doak", 0)
		st.line6_g(Vector3i(104, 44, gz), Vector3i(113, 56, gz), &"oak", 0)
		st.line6_g(Vector3i(123, 44, gz), Vector3i(114, 56, gz), &"oak", 0)
		st.fill_box_g(Vector3i(100, 56, gz - 1), Vector3i(127, 59, gz + 1), &"doak", 0)
	# Overhead longitudinal gantry hoist beam spanning z = 44..76
	st.fill_box_g(Vector3i(111, 58, 42), Vector3i(115, 62, 78), &"doak", 0)
	# Iron pulley block + taut matte hemp hoist rope descending cleanly to a banded trade cask (`y = 22..34`)!
	st.fill_box_g(Vector3i(111, 53, 58), Vector3i(115, 58, 62), &"iron", 0)
	st.fill_box_g(Vector3i(113, 34, 60), Vector3i(113, 53, 60), &"rope", 0)
	# Rope sling cradling the hoisted trade cask (100% 6-connected up through gantry beam to ground!)
	_stamp_trade_cask(st, 113, 22, 60, 12, 5)
	st.line6_g(Vector3i(113, 34, 60), Vector3i(108, 30, 60), &"rope", 0)
	st.line6_g(Vector3i(113, 34, 60), Vector3i(118, 30, 60), &"rope", 0)
	# Stacked trade casks waiting on timber loading pallet underneath
	st.fill_box_g(Vector3i(102, 0, 82), Vector3i(126, 2, 102), &"plank", 0)
	_stamp_trade_cask(st, 108, 3, 92, 12, 5)
	_stamp_trade_cask(st, 120, 3, 92, 12, 5)
	_stamp_brass_lantern(st, 104, 50, 77, 0, 1, 2.2)

	# 4. Stacked Curved Bent Oak Felloes & Spoke Rack in Rear Spoke Yard (`x = 16..88, z = 14..34`)!
	st.fill_box_g(Vector3i(18, 0, 18), Vector3i(48, 2, 32), &"doak", 0)
	for stack_i in range(4):
		var sy := 3 + stack_i * 3
		for dx in range(-12, 13):
			var dz := roundi(sqrt(maxf(0.0, 144.0 - float(dx * dx))) * 0.45)
			st.fill_box_g(Vector3i(33 + dx, sy, 20 + dz), Vector3i(33 + dx, sy + 2, 23 + dz), &"oak", posmod(stack_i + dx / 3, 4))
	# Vertical Timber Spoke-Drying Rack holding rows of cleft Ash Spokes
	st.fill_box_g(Vector3i(58, 0, 16), Vector3i(60, 22, 18), &"doak", 0)
	st.fill_box_g(Vector3i(82, 0, 16), Vector3i(84, 22, 18), &"doak", 0)
	st.fill_box_g(Vector3i(58, 8, 16), Vector3i(84, 10, 18), &"oak", 0)
	st.fill_box_g(Vector3i(58, 18, 16), Vector3i(84, 20, 18), &"oak", 0)
	for spx in range(62, 81, 3):
		st.fill_box_g(Vector3i(spx, 0, 17), Vector3i(spx + 1, 21, 17), &"ash_wood", posmod(spx, 3))
	# Spare 6-inch Broad-Rimmed Wheel leaning against the spoke rack
	_stamp_vertical_wheel_xy(st, 92, 22, 12, 5, &"iron", &"iron", 1)

	st.door_world_pos = st.wp(68, 0, 108)
	st.walk_start_world = st.wp(68, 0, 112)
	st.walk_target_world = st.wp(56, 2, 72)
	st.anchors["freight_wain"] = st.wp(55, 36, wz_m)
	st.anchors["loading_gantry"] = st.wp(113, 30, 60)
	st.anchors["felloe_stack"] = st.wp(33, 10, 24)


# ==============================================================================
# Diorama 4: Siege Artillery & Limber Park (Bronze Bombard + Oak Cheek-Trunnions + Gin Tripod!)
# ==============================================================================

static func _build_siege_artillery_limber_park(st: _WheelBuildState) -> void:
	st.fill_ground_pad(&"cobble", &"drock")
	var arms: Dictionary = st.plan["arms"]

	# 1. Fortified Ashlar Ordnance Curtain Wall & Crenellations along rear (`z = 6..18`)
	st.fill_masonry_box(Vector3i(6, 0, 6), Vector3i(134, 34, 15), &"ashlar")
	# Crenellated merlons along parapet top (`y = 35..43`)
	for mx in range(8, 130, 14):
		st.fill_masonry_box(Vector3i(mx, 35, 6), Vector3i(mx + 8, 43, 14), &"limestone")
	# Warm glowing iron brazier cressets mounted on stone plinths flanking the ordnance yard
	for bx: int in [18, 122]:
		st.fill_masonry_box(Vector3i(bx - 3, 0, 20), Vector3i(bx + 3, 11, 26), &"dstone")
		st.fill_box_g(Vector3i(bx - 2, 12, 21), Vector3i(bx + 2, 14, 25), &"iron", 0)
		st.fill_box_g(Vector3i(bx - 1, 14, 22), Vector3i(bx + 1, 17, 24), &"ember_glow", 0)
		st.put_g(bx, 18, 23, &"forge_core", 0)
		st.add_light(Vector3(st.wp(bx, 20, 23)) + Vector3(0.5, 0.5, 0.5), &"BRAZIER", 2.2, 16.0)

	# 2. HERO CENTERPIECE: BRONZE SIEGE BOMBARD ON REINFORCED OAK GUN-CARRIAGE (`x = 48..112, z = 48..84`)!
	var gcx := 68      # Main heavy artillery axle X
	var gz_b := 50
	var gz_f := 82
	var gz_m := (gz_b + gz_f) / 2  # 66

	# Massive Wide-Spoked Iron-Shod Siege Artillery Wheels (`r = 16`, 5-voxel broad treads!)
	_stamp_vertical_wheel_xy(st, gcx, gz_b, 16, 5, &"iron", &"brass", -1)
	_stamp_vertical_wheel_xy(st, gcx, gz_f, 16, 5, &"iron", &"brass",  1)
	# Heavy forged-iron axle-tree + oak bolster block
	st.fill_box_g(Vector3i(gcx - 3, 14, gz_b), Vector3i(gcx + 3, 18, gz_f), &"iron", 0)
	st.fill_box_g(Vector3i(gcx - 5, 18, gz_b + 4), Vector3i(gcx + 5, 22, gz_f - 4), &"doak", 0)

	# MASSIVE IRON-STRAPPED OAK CARRIAGE CHEEKS sloping cleanly down to grounded trail-spades (`x = 58..110`)!
	for cheek_z: int in [gz_m - 7, gz_m + 7]:
		for lx in range(58, 111):
			var t := float(lx - 58) / 52.0
			var y_top := clampi(roundi(lerpf(30.0, 7.0, t)), 7, 30)
			var y_bot := clampi(roundi(lerpf(18.0, 0.0, t)), 0, 18)
			if lx >= 98:
				y_bot = 0  # Trail spades planted solidly on cobbled hardstanding!
			for ly in range(y_bot, y_top + 1):
				var is_strap := (posmod(lx, 10) == 0 or ly == y_top or lx == 58 or lx == 110)
				st.fill_box_g(Vector3i(lx, ly, cheek_z - 1), Vector3i(lx, ly, cheek_z + 1), &"iron" if is_strap else &"oak", posmod(lx / 4 + ly / 3, 3))
	# Heavy cross-transoms & elevating wooden quoin wedge between the two oak cheeks
	st.fill_box_g(Vector3i(62, 18, gz_m - 6), Vector3i(72, 24, gz_m + 6), &"doak", 0)
	st.fill_box_g(Vector3i(78, 12, gz_m - 6), Vector3i(88, 20, gz_m + 6), &"oak", 1)
	st.fill_box_g(Vector3i(98, 2, gz_m - 6), Vector3i(108, 8, gz_m + 6), &"doak", 0)
	st.fill_box_g(Vector3i(108, 2, gz_m - 2), Vector3i(112, 6, gz_m + 2), &"iron", 0) # rear trail lunette ring!

	# CAST-BRONZE SIEGE BOMBARD BARREL (`x = 46..92`, slightly elevated muzzle pointing left-forward!)
	for lx in range(46, 93):
		var t := float(lx - 46) / 46.0
		var bcy := 31 - roundi(t * 7.0)  # Gentle siege elevation slope (muzzle high at x=46, breech seated at x=92)
		var br := 6 if lx >= 64 else 5
		# Cast bronze reinforcing rings & flared muzzle swell
		if lx in [47, 48, 56, 66, 78, 88]:
			br += 1
		for dy in range(-br, br + 1):
			for dz in range(-br, br + 1):
				var d2 := dy * dy + dz * dz
				if d2 <= br * br:
					# Hollow dark cannon bore at the muzzle (`lx <= 50`)
					if lx <= 50 and d2 <= 9:
						if lx == 50:
							st.put_g(lx, bcy + dy, gz_m + dz, &"cast_iron", 1)
						continue
					var sh := 0 if dy > 2 else (1 if dz > 0 else 2)
					st.put_g(lx, bcy + dy, gz_m + dz, &"bronze_gun", sh)
	# Heavy bronze trunnions locked into iron cap-squares on the oak carriage cheeks (`x = 68`)!
	st.fill_box_g(Vector3i(66, 26, gz_m - 9), Vector3i(70, 30, gz_m + 9), &"bronze_gun", 1)
	st.fill_box_g(Vector3i(65, 29, gz_m - 9), Vector3i(71, 31, gz_m - 6), &"iron", 0)
	st.fill_box_g(Vector3i(65, 29, gz_m + 6), Vector3i(71, 31, gz_m + 9), &"iron", 0)
	# Breech cascabel knob & gilded royal touch-hole badge
	st.ell_g(Vector3(94.0, 24.0, float(gz_m)), Vector3(2.8, 2.8, 2.8), &"bronze_gun")
	st.fill_box_g(Vector3i(82, 31, gz_m - 1), Vector3i(86, 32, gz_m + 1), &"gold", 0)

	# 3. DETACHABLE FRONT ARTILLERY LIMBER (`x = 14..40, z = 54..80`)!
	var lmx := 28
	_stamp_vertical_wheel_xy(st, lmx, 56, 10, 4, &"iron", &"iron", -1)
	_stamp_vertical_wheel_xy(st, lmx, 76, 10, 4, &"iron", &"iron",  1)
	st.fill_box_g(Vector3i(lmx - 2, 9, 56), Vector3i(lmx + 2, 12, 76), &"iron", 0)
	# Iron-bound timber ammunition limber chest + pintle hook + ox-yoke draught pole!
	st.fill_box_g(Vector3i(lmx - 6, 12, 59), Vector3i(lmx + 6, 22, 73), &"doak", 0)
	st.fill_box_g(Vector3i(lmx - 6, 12, 59), Vector3i(lmx + 6, 13, 73), &"iron", 1)
	st.fill_box_g(Vector3i(lmx - 6, 21, 59), Vector3i(lmx + 6, 22, 73), &"iron", 0)
	st.fill_box_g(Vector3i(lmx + 6, 13, 65), Vector3i(lmx + 11, 16, 67), &"iron", 0) # pintle hook
	st.fill_box_g(Vector3i(10, 10, 65), Vector3i(lmx - 6, 12, 67), &"oak", 0)       # draught pole
	st.fill_box_g(Vector3i(10, 0, 65), Vector3i(12, 10, 67), &"oak", 1)             # grounded draught rest
	st.fill_box_g(Vector3i(12, 10, 56), Vector3i(14, 12, 76), &"ash_wood", 0)       # double ox-yoke crossbar!

	# 4. IRON LIFTING-GIN TRIPOD (`x = 80..112, z = 22..44`)!
	var apex := Vector3i(96, 56, 33)
	st.line6_g(Vector3i(82, 0, 24), apex, &"doak", 0)
	st.line6_g(Vector3i(83, 0, 24), apex, &"doak", 1)
	st.line6_g(Vector3i(110, 0, 24), apex, &"doak", 0)
	st.line6_g(Vector3i(109, 0, 24), apex, &"doak", 1)
	st.line6_g(Vector3i(96, 0, 44), apex, &"doak", 0)
	st.line6_g(Vector3i(96, 0, 43), apex, &"doak", 1)
	# Iron apex shackle, pulley block & windlass crossbar seated directly across sloped legs (`z = 27`) with matte hemp rope suspending stone shot!
	st.fill_box_g(apex - Vector3i(2, 2, 2), apex + Vector3i(2, 3, 2), &"iron", 0)
	st.line6_g(Vector3i(86, 18, 27), Vector3i(106, 18, 27), &"iron", 1) # windlass drum axle anchored into both legs!
	st.fill_box_g(Vector3i(91, 16, 25), Vector3i(101, 20, 29), &"oak", 0)
	st.fill_box_g(Vector3i(96, 22, 33), Vector3i(96, 54, 33), &"rope", 0)
	st.ell_g(Vector3(96.0, 20.0, 33.0), Vector3(4.0, 4.0, 4.0), &"shot_stone") # slung bombard stone ball!

	# 5. STACKED STONE SHOT PYRAMID (`x = 104..126, z = 78..100`) & Royal Ordnance Banner (Matte §3.4)!
	st.fill_box_g(Vector3i(104, 0, 78), Vector3i(126, 1, 100), &"doak", 0) # timber shot crib frame
	# 3x3 bottom layer of carved stone bombard shot (tightly nested so 2x2 & apex touch solidly!)
	for bx_i in range(3):
		for bz_i in range(3):
			st.ell_g(Vector3(109.0 + bx_i * 6.0, 4.0, 83.0 + bz_i * 6.0), Vector3(3.2, 3.2, 3.2), &"shot_stone")
	# 2x2 middle layer
	for bx_i in range(2):
		for bz_i in range(2):
			st.ell_g(Vector3(112.0 + bx_i * 6.0, 8.2, 86.0 + bz_i * 6.0), Vector3(3.2, 3.2, 3.2), &"shot_stone")
	# Top apex stone shot
	st.ell_g(Vector3(115.0, 12.4, 89.0), Vector3(3.2, 3.2, 3.2), &"shot_stone")

	# Matte Royal Ordnance Banner Standard (`HeraldryGenerator`, STYLE_RULES §3.4!)
	_stamp_heraldic_pole_banner(st, 30, 0, 26, 54, arms, 20, 14, 1)
	# Powder barrels stacked beside left wall
	_stamp_trade_cask(st, 52, 0, 26, 10, 4)
	_stamp_trade_cask(st, 62, 0, 26, 10, 4)

	st.door_world_pos = st.wp(70, 0, 108)
	st.walk_start_world = st.wp(70, 0, 112)
	st.walk_target_world = st.wp(68, 2, 66)
	st.anchors["siege_bombard"] = st.wp(68, 28, gz_m)
	st.anchors["artillery_limber"] = st.wp(lmx, 18, 66)
	st.anchors["lifting_gin"] = st.wp(96, 36, 33)
	st.anchors["shot_pyramid"] = st.wp(116, 10, 90)


# ==============================================================================
# 4-Way Cardinal Rotation & World Hash (Bit-Identical Determinism)
# ==============================================================================

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp - s_origin, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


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

class _WheelBuildState:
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

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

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
			"palette_audit": WheelwrightVoxelBuilder.audit_palette(pal),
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
		res["hash"] = WheelwrightVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
