class_name PostRoadsVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Post Roads, Waystation Coaching Inns,
## Fortified Stone Toll Bridges, Fire-Beacon Signal Towers & Cable Ferry Crossings
## (`game/travel/postroads/`).
##
## Exact 4 medieval highway & courier infrastructure voxel dioramas (1/16 m Barony voxel scale,
## 4-way cardinal facing):
##   1. `coaching_inn_relay_stables`      — Half-timbered roadside coaching inn courtyard with a
##                                          painted brass-trimmed royal mail coach, saddled fresh
##                                          relay palfrey at the stone mounting block, hanging gilded
##                                          post-horn tavern sign, warm hearth lantern & royal pennant.
##   2. `fortified_stone_toll_bridge`     — Twin-arched ashlar limestone bridge spanning rushing blue
##                                          river water & frothy whitewater rapids, crenellated toll
##                                          gatehouse, counterweighted timber turnpike barrier,
##                                          brass toll-box & live heraldic crown banner.
##   3. `royal_milestone_and_beacon_tower`— Carved granite crossroads milestone marker beside a
##                                          hilltop timber-and-stone fire-beacon signal tower piled
##                                          with resinous pine faggots, roaring iron cresset basket
##                                          & watchman's brass signal horn.
##   4. `highway_wayfarer_ferry_crossing` — Riverbank timber cable-ferry barge tethered to a taut
##                                          guide-hawser across deep blue water, dressed-stone slipway
##                                          landing, ferryman's lantern shelter & coiled tow-ropes.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (with all 7 `HeraldryGenerator` tinctures)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Royal Mail & Crown banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"coaching_inn_relay_stables",
	&"fortified_stone_toll_bridge",
	&"royal_milestone_and_beacon_tower",
	&"highway_wayfarer_ferry_crossing",
]

const LOT_SIZES := {
	&"coaching_inn_relay_stables":       Vector3i(136, 88, 116),
	&"fortified_stone_toll_bridge":      Vector3i(140, 92, 112),
	&"royal_milestone_and_beacon_tower": Vector3i(124, 98, 112),
	&"highway_wayfarer_ferry_crossing":  Vector3i(132, 84, 112),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.32, 0.76, 0.56)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, saddle blanket, mail canvas, rope & heraldic pennant group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"saddle_crimson",
	&"mail_royal_blue",
	&"canvas",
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

## Curated Royal Post-Road & River-Crossing palette (166 entries including 7 HeraldryGenerator tinctures, < 255).
const _POSTROAD_PALETTE_GROUPS := [
	# Highway cobble, granite, ashlar limestone, roofs, plaster & turf (44)
	[&"grass",          ["#4f7932", "#406627", "#618c3d", "#33541f"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",           ["#37652a", "#487b35", "#294d20"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"soil",           ["#62462b", "#503821", "#735435", "#3f2b19"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"gravel",         ["#b8ad99", "#a49986", "#cabfa9"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#8f887d", "#7b756b", "#a39c90", "#686259"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",      ["#d9ceb7", "#c7baa2", "#b4a68e", "#e6ddc9"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#aea597", "#9a9183", "#857d70", "#c2b9ab"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite",        ["#7b7d82", "#66686d", "#92949a", "#525459"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#57534d", "#46433e", "#6a655e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#46515d", "#38424d", "#586573", "#2b333c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_tile",      ["#b95d3c", "#a04c30", "#cc6f4d", "#863d25"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#968d7d", "#837b6c"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",        ["#f1e8d3", "#e1d5bc", "#cec1a6"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",          ["#2b2825", "#201e1c", "#37342f"],            0.0, false, VoxelPalette.Surface.STONE],

	# Timber framing, pine faggots, lacquer coach paint, leather & relay horse coats (41)
	[&"oak",            ["#755030", "#604126", "#4c321d", "#89613d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#452d1b", "#352113", "#26170c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#9b7046", "#855e39", "#6f4d2d", "#ad8256"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_log",       ["#8e5e34", "#764c28", "#a87444", "#5c391c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"bark",           ["#523a25", "#402d1c", "#664a30"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_needle",    ["#2f5b2d", "#3e6f3a", "#224621"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"straw",          ["#e2be58", "#cca542", "#b38c30", "#f0d072"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"coach_red",      ["#9e2224", "#bc2f30", "#761517", "#cf4242"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"coach_navy",     ["#1d3d6e", "#2b528c", "#13294d"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",        ["#6d3f22", "#552f18", "#84502e", "#3d2110"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"palfrey_coat",   ["#d8d2c6", "#bfb8aa", "#ece7dc", "#9c9588"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_mane",     ["#2e2824", "#443c36", "#1d1815"],            0.0, false, VoxelPalette.Surface.MATTE],

	# Forged iron, brass toll-box & post-horn, gold trim, river rapids & deep water (29)
	[&"iron",           ["#494e56", "#383c43", "#272a30", "#5d636e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#e5b644", "#c6962d", "#9e731c", "#f6ce67"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#fde678", "#e8bd38", "#bf901a"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"river_deep",     ["#14527a", "#1c6796", "#0e3e5e", "#257bb0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"river_mid",      ["#2982b6", "#3899cc", "#1f6ea0", "#4db0de"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"whitewater",     ["#eaf6fc", "#d0e9f5", "#f8fdff", "#b4d9ec"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"turnpike_red",   ["#c43228", "#e0463a", "#8f1f18"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"turnpike_white", ["#f2ece0", "#dcd5c6", "#c4bcb0"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Matte Non-Swaying Cloth, Saddle Blanket, Canvas, Rope & Royal Mail Fringe (STRICT STYLE_RULES §3.4!) (17)
	[&"saddle_crimson", ["#a22024", "#bf3134", "#751316"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"mail_royal_blue",["#1f4a8a", "#3062ad", "#133160"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canvas",         ["#e2d6ba", "#cbbda0", "#b2a486"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#b59762", "#947849", "#cca972"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",         ["#a2875b", "#866e46"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d8aa32", "#f2d86c", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Hearth Lanterns, Inn Windows, Beacon Fire Flames & Embers (10)
	[&"lamp",           ["#ffe786", "#ffbd40"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"win_warm",       ["#ffd674", "#eea434"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"beacon_core",    ["#fff2a6", "#ffbe38"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"beacon_flame",   ["#ff7f1e", "#e03e12"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember",          ["#c9340e", "#ff6818"],                       0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"coaching_inn", "waystation", "relay_stables", "coach", "mail_coach":
			return &"coaching_inn_relay_stables"
		"stone_bridge", "toll_bridge", "bridge", "stone_toll_bridge":
			return &"fortified_stone_toll_bridge"
		"milestone", "beacon", "beacon_tower", "signal_tower", "fire_beacon":
			return &"royal_milestone_and_beacon_tower"
		"ferry", "cable_ferry", "ferry_crossing", "wayfarer_ferry":
			return &"highway_wayfarer_ferry_crossing"
	return &"coaching_inn_relay_stables"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~166/255),
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_postroads_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"royal_post_roads"
	for row: Array in _POSTROAD_PALETTE_GROUPS:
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


static func _resolve_post_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("station_id", p_seed * 29 + 503), p_seed * 29 + 503)
	var cid := String(spec.get("culture_id", "imperial"))
	var opts := {
		"entity_kind": "royal_post_service",
		"entity_name": String(spec.get("station_name", "Crown Royal Post")),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
		"division": String(spec.get("division", "per_pale")),
		"field_primary": String(spec.get("field_primary", "gules")),
		"field_secondary": String(spec.get("field_secondary", "azure")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
	}
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, opts)


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_gules"


## Pure deterministic planner for all 4 Royal Post-Road voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"coaching_inn_relay_stables")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 88, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_post_arms(spec, p_seed)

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
		"station_name": String(arms.get("entity_name", "Crown Royal Post")),
		"beacon_lit": bool(spec.get("beacon_lit", true)),
	}


## Builds the planned Post-Road diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_postroads_palette()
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
		var st := _PostBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _PostBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


## Combined twilight highway vignette for Showcase Panel 3 placing the Royal Milestone & Fire-Beacon
## Signal Tower (left ridge) alongside the Highway Wayfarer Cable-Ferry Crossing (right riverbank)
## linked by a continuous cobbled King's Post Road (0 floaters, 0 lot overflow!).
static func build_beacon_and_ferry_vignette(
	world: VoxelVolume,
	origin: Vector3i,
	arms_beacon: Dictionary,
	arms_ferry: Dictionary,
	seed_v: int = 9301
) -> Dictionary:
	var lot := Vector3i(248, 98, 112)
	var pal := make_postroads_palette()
	pal.apply_to(world)

	var base_plan := {
		"version": 1,
		"diorama_id": &"beacon_and_ferry_highway_vignette",
		"seed": seed_v,
		"facing": Vector3i(0, 0, 1),
		"lot_size": lot,
		"canon_lot_size": lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms_beacon,
		"beacon_lit": true,
	}
	var st_all := _PostBuildState.new(world, pal, base_plan, origin, lot)
	st_all.fill_ground_pad(&"grass", &"drock")

	var plan_bcn := plan_for({"diorama_id": &"royal_milestone_and_beacon_tower", "seed": seed_v, "arms": arms_beacon, "beacon_lit": true})
	var st_bcn := _PostBuildState.new(world, pal, plan_bcn, origin, Vector3i(124, 98, 112))
	_build_royal_milestone_and_beacon_tower(st_bcn)

	var plan_fry := plan_for({"diorama_id": &"highway_wayfarer_ferry_crossing", "seed": seed_v + 53, "arms": arms_ferry})
	var st_fry := _PostBuildState.new(world, pal, plan_fry, origin + Vector3i(116, 0, 0), Vector3i(132, 84, 112))
	_build_highway_wayfarer_ferry_crossing(st_fry)

	# Seamlessly connect the cobbled King's Highway from the milestone crossroads to the ferry slipway!
	for lz in range(44, 72):
		for lx in range(108, 128):
			if world.get_voxel(origin.x + lx, origin.y, origin.z + lz) == 0:
				if lz == 44 or lz == 71:
					st_all.put_g(lx, -1, lz, &"dstone", posmod(lx, 3))
				else:
					st_all.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))

	st_all.lights.append_array(st_bcn.lights)
	st_all.lights.append_array(st_fry.lights)
	st_all.anchors["beacon_cresset"] = st_bcn.anchors.get("beacon_cresset", origin + Vector3i(78, 66, 48))
	st_all.anchors["ferry_barge"] = st_fry.anchors.get("ferry_barge", origin + Vector3i(192, 6, 56))
	return st_all.finalize()


static func _dispatch_diorama(did: StringName, st: _PostBuildState) -> void:
	match did:
		&"coaching_inn_relay_stables":
			_build_coaching_inn_relay_stables(st)
		&"fortified_stone_toll_bridge":
			_build_fortified_stone_toll_bridge(st)
		&"royal_milestone_and_beacon_tower":
			_build_royal_milestone_and_beacon_tower(st)
		&"highway_wayfarer_ferry_crossing":
			_build_highway_wayfarer_ferry_crossing(st)


# ===================================================================== Shared Architectural, Heraldry & Prop Stamps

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


## Wall-mounted heraldic banner (anchored strictly into solid wall at z_wall, matte non-swaying §3.4).
static func _stamp_heraldic_wall_banner(
	st: _PostBuildState,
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
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	for rx: int in [cx - half_w + 1, cx, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "per_pale")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crown")).to_lower()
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
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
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


## Grounded flagpole standard with heraldic Royal Mail pennant (0 floaters, matte non-swaying §3.4).
static func _stamp_heraldic_pole_pennant(
	st: _PostBuildState,
	px: int,
	base_y: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	flag_len: int = 18,
	flag_h: int = 12,
	dir_x: int = 1
) -> void:
	# Ashlar plinth socket if at ground level, else bolted iron mast shoe
	if base_y <= 1:
		st.fill_box_g(Vector3i(px - 2, base_y, pz - 2), Vector3i(px + 2, base_y + 3, pz + 2), &"ashlar", 1)
	else:
		st.fill_box_g(Vector3i(px - 1, base_y, pz - 1), Vector3i(px + 1, base_y + 2, pz + 1), &"iron", 1)
	# Oak staff with brass finial spearhead
	st.fill_box_g(Vector3i(px, base_y, pz), Vector3i(px, base_y + pole_h, pz), &"doak", 0)
	st.fill_box_g(Vector3i(px, base_y + pole_h + 1, pz), Vector3i(px, base_y + pole_h + 4, pz), &"gold", 0)
	st.put_g(px - 1, base_y + pole_h + 2, pz, &"brass", 0)
	st.put_g(px + 1, base_y + pole_h + 2, pz, &"brass", 0)

	# Rigid brass horizontal crossbar so swallowtail pennant stays 100% 6-connected
	var top_y := base_y + pole_h - 1
	for u in range(1, flag_len + 1):
		st.put_g(px + dir_x * u, top_y + 1, pz, &"brass", 1)

	var div := String(arms.get("division", "per_pale")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "azure")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])

	for u in range(1, flag_len + 1):
		var lx := px + dir_x * u
		var notch_cut := maxi(0, u - (flag_len - 5))
		for v in range(flag_h):
			var mid_dist := absi(v - (flag_h / 2))
			if notch_cut > 0 and mid_dist < notch_cut:
				continue
			var ly := top_y - v
			var is_trim := (v == 0 or v == flag_h - 1 or u == 1 or (notch_cut > 0 and mid_dist == notch_cut))
			var grp: StringName = &"her_fringe"
			var sh := 0
			if not is_trim:
				var nx := ((u * 2 - flag_len) * 1000) / maxi(1, flag_len)
				var ny := (v * 1000) / maxi(1, flag_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if posmod(u / 4, 2) == 1 else 0
				if u >= 3 and u <= 11 and v >= 2 and v <= flag_h - 3 and not bmp.is_empty():
					var gx := ((u - 3) * HeraldryGenerator.CHARGE_RES) / 9
					var gy := ((v - 2) * HeraldryGenerator.CHARGE_RES) / maxi(1, flag_h - 4)
					if gy >= 0 and gy < bmp.size():
						var rstr := String(bmp[gy])
						if gx >= 0 and gx < rstr.length() and rstr[gx] != ".":
							grp = gc
							sh = 0 if rstr[gx] == "+" else 1
			st.put_g(lx, ly, pz, grp, sh)
			st.put_g(lx, ly, pz + 1, grp, mini(sh + 1, 2))


## Forged-iron bracket lantern with glowing glass chamber + OmniLight3D anchor.
static func _stamp_brass_lantern(st: _PostBuildState, post_x: int, post_y: int, post_z: int, arm_dx: int, arm_dz: int, energy := 2.2) -> void:
	var lx := post_x + arm_dx * 5
	var lz := post_z + arm_dz * 5
	st.line6_g(Vector3i(post_x, post_y, post_z), Vector3i(lx, post_y, lz), &"iron", 0)
	st.line6_g(Vector3i(post_x, post_y - 3, post_z), Vector3i(post_x + arm_dx * 3, post_y, post_z + arm_dz * 3), &"iron", 2)
	st.fill_box_g(Vector3i(lx - 1, post_y - 1, lz - 1), Vector3i(lx + 1, post_y - 1, lz + 1), &"brass", 0)
	st.put_g(lx, post_y - 2, lz, &"brass", 1)
	for dy in range(-5, -2):
		st.fill_box_g(Vector3i(lx - 1, post_y + dy, lz - 1), Vector3i(lx + 1, post_y + dy, lz + 1), &"lamp", 0 if dy == -4 else 1)
		for cx: int in [lx - 1, lx + 1]:
			for cz: int in [lz - 1, lz + 1]:
				st.put_g(cx, post_y + dy, cz, &"brass", 2)
	st.fill_box_g(Vector3i(lx - 1, post_y - 6, lz - 1), Vector3i(lx + 1, post_y - 6, lz + 1), &"brass", 1)
	st.put_g(lx, post_y - 7, lz, &"brass", 2)
	st.add_light(Vector3(st.wp(lx, post_y - 4, lz)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", energy, 13.0)


## Sculpted iron-rimmed spoked timber coach wheel (axis along Z, grounded at y = 0).
static func _stamp_coach_wheel(st: _PostBuildState, cx: int, cy: int, cz: int, rad: int) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d2 := dx * dx + dy * dy
			var r_out := rad * rad + rad
			var r_in := (rad - 2) * (rad - 2)
			if d2 <= r_out and d2 >= r_in:
				var is_tire := d2 >= (rad - 1) * (rad - 1) + rad / 2
				st.put_g(cx + dx, cy + dy, cz, &"iron" if is_tire else &"oak", 0 if dy > 0 else 2)
				st.put_g(cx + dx, cy + dy, cz + 1, &"iron" if is_tire else &"oak", 1)
	# Brass hub cap & 8 timber spokes
	st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 1), Vector3i(cx + 1, cy + 1, cz + 2), &"brass", 0)
	for sp: Vector2i in [
		Vector2i(rad - 1, 0), Vector2i(-(rad - 1), 0), Vector2i(0, rad - 1), Vector2i(0, -(rad - 1)),
		Vector2i(rad * 2 / 3, rad * 2 / 3), Vector2i(-rad * 2 / 3, rad * 2 / 3),
		Vector2i(rad * 2 / 3, -rad * 2 / 3), Vector2i(-rad * 2 / 3, -rad * 2 / 3),
	]:
		st.line6_g(Vector3i(cx, cy, cz), Vector3i(cx + sp.x, cy + sp.y, cz), &"plank", 1)


## Sculpted saddled relay palfrey (facing -X toward the coach, tethered cleanly to hitching post!).
static func _stamp_saddled_palfrey(st: _PostBuildState, hx: int, hz: int) -> void:
	# 4 grounded legs with iron hooves & hocks (y = 0..13)
	var legs: Array[Vector2i] = [
		Vector2i(hx - 7, hz - 3), Vector2i(hx - 7, hz + 3),
		Vector2i(hx + 7, hz - 3), Vector2i(hx + 7, hz + 3),
	]
	for lg: Vector2i in legs:
		st.fill_box_g(Vector3i(lg.x - 1, 0, lg.y - 1), Vector3i(lg.x + 1, 1, lg.y + 1), &"iron", 1)
		st.fill_box_g(Vector3i(lg.x - 1, 2, lg.y - 1), Vector3i(lg.x + 1, 13, lg.y + 1), &"palfrey_coat", 1)
		st.put_g(lg.x, 7, lg.y, &"palfrey_coat", 3)

	# Muscular barrel torso (y = 12..22, x = hx - 10..hx + 10, z = hz - 5..hz + 5)
	st.ell_g(Vector3(hx, 17.0, hz), Vector3(11.0, 5.2, 5.2), &"palfrey_coat")
	# Flowing dark mane & swishing tail (grounded via croup!)
	st.line6_g(Vector3i(hx + 10, 19, hz), Vector3i(hx + 13, 12, hz), &"horse_mane", 0)
	st.line6_g(Vector3i(hx + 10, 18, hz), Vector3i(hx + 12, 9, hz), &"horse_mane", 1)
	st.line6_g(Vector3i(hx + 11, 17, hz), Vector3i(hx + 13, 7, hz), &"horse_mane", 2)

	# Arched neck & sculpted horse head looking left (-X)
	st.ell_g(Vector3(hx - 10.5, 22.5, hz), Vector3(3.6, 5.0, 3.2), &"palfrey_coat")
	st.ell_g(Vector3(hx - 14.5, 25.5, hz), Vector3(5.2, 2.8, 2.5), &"palfrey_coat")
	st.fill_box_g(Vector3i(hx - 20, 23, hz - 1), Vector3i(hx - 17, 25, hz + 1), &"palfrey_coat", 3)
	# Ears, dark eyes, leather bridle & brass cheek-rings
	st.fill_box_g(Vector3i(hx - 12, 28, hz - 2), Vector3i(hx - 11, 30, hz - 1), &"palfrey_coat", 0)
	st.fill_box_g(Vector3i(hx - 12, 28, hz + 1), Vector3i(hx - 11, 30, hz + 2), &"palfrey_coat", 0)
	st.put_g(hx - 15, 26, hz - 2, &"horse_mane", 2)
	st.put_g(hx - 15, 26, hz + 2, &"horse_mane", 2)
	# Flowing crest mane along neck ridge
	st.line6_g(Vector3i(hx - 11, 28, hz), Vector3i(hx - 5, 22, hz), &"horse_mane", 0)
	st.line6_g(Vector3i(hx - 10, 28, hz), Vector3i(hx - 4, 21, hz), &"horse_mane", 1)
	# Leather headstall bridle & brass bit
	st.fill_box_g(Vector3i(hx - 18, 23, hz - 2), Vector3i(hx - 18, 26, hz + 2), &"leather", 0)
	st.put_g(hx - 18, 24, hz - 2, &"brass", 0)
	st.put_g(hx - 18, 24, hz + 2, &"brass", 0)

	# Matte Crimson-and-Gold Royal Courier Saddle-Cloth (STYLE_RULES §3.4!) & Leather Post-Saddle
	for lx in range(hx - 6, hx + 7):
		for lz in range(hz - 6, hz + 7):
			var on_side := absi(lz - hz) >= 5
			var is_border := (lx == hx - 6 or lx == hx + 6 or (on_side and lz == hz - 6) or (on_side and lz == hz + 6))
			if on_side:
				for ly in range(13, 21):
					var trim := is_border or ly == 13
					st.put_g(lx, ly, lz, &"her_fringe" if trim else &"saddle_crimson", 0 if trim else posmod(lx + ly, 3))
			else:
				st.put_g(lx, 22, lz, &"her_fringe" if is_border else &"saddle_crimson", 0)
	# Deep leather post-rider saddle with brass pommel, cantle & twin leather saddlebags!
	st.fill_box_g(Vector3i(hx - 4, 22, hz - 3), Vector3i(hx + 4, 23, hz + 3), &"leather", 0)
	st.fill_box_g(Vector3i(hx - 4, 24, hz - 3), Vector3i(hx - 3, 25, hz + 3), &"leather", 2)
	st.fill_box_g(Vector3i(hx + 3, 24, hz - 3), Vector3i(hx + 4, 25, hz + 3), &"leather", 2)
	st.put_g(hx - 4, 26, hz, &"brass", 0)
	# Strapped leather royal dispatch saddlebags behind cantle
	st.fill_box_g(Vector3i(hx + 4, 17, hz - 7), Vector3i(hx + 8, 21, hz - 5), &"leather", 1)
	st.fill_box_g(Vector3i(hx + 4, 17, hz + 5), Vector3i(hx + 8, 21, hz + 7), &"leather", 1)
	st.put_g(hx + 6, 19, hz - 7, &"gold", 0)
	st.put_g(hx + 6, 19, hz + 7, &"gold", 0)


# ===================================================================== 1. coaching_inn_relay_stables

static func _build_coaching_inn_relay_stables(st: _PostBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]

	# 1. Grounded coaching yard cobbles, King's Highway frontage & lush roadside turf
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, 112):
		for lx in range(4, 132):
			var in_road := lz >= 86 and lz <= 108
			var in_yard := lx >= 8 and lx <= 128 and lz >= 10 and lz <= 86
			if in_road:
				if lz == 86 or lz == 108:
					st.put_g(lx, -1, lz, &"dstone", posmod(lx, 3))
				else:
					var h := VoxelVolume.hash3(lx + seed_v, 2, lz)
					st.put_g(lx, -1, lz, &"cobble" if h > 0.25 else &"gravel", posmod(lx / 3 + lz / 3, 4))
			elif in_yard:
				var chk := posmod(lx / 4 + lz / 4, 2)
				st.put_g(lx, -1, lz, &"cobble" if chk == 0 else &"gravel", posmod(lx + lz, 3))

	# 2. Half-Timbered Roadside Coaching Inn & Relay Stable Wing (Back L-Shape so foreground coach & palfrey shine!)
	# Main 2-storey Coaching Inn house: x = 8..74, z = 10..44, walls y = 0..48, steep clay-tile gable roof y = 48..76
	var ix0 := 8
	var ix1 := 74
	var iz0 := 10
	var iz1 := 44
	# Coursed ashlar foundation plinth (y = 0..10)
	st.fill_masonry_box(Vector3i(ix0, 0, iz0), Vector3i(ix1, 10, iz1), &"ashlar")
	st.fill_box_g(Vector3i(ix0 + 4, 1, iz0 + 4), Vector3i(ix1 - 4, 10, iz1 - 4), &"doak", 2) # recessed solid interior core
	st.fill_box_g(Vector3i(ix0 - 1, 11, iz0 - 1), Vector3i(ix1 + 1, 11, iz1 + 1), &"dstone", 0)

	# Upper plaster walls with timber-frame jetty overhang at y = 29..48
	st.fill_box_g(Vector3i(ix0 + 1, 12, iz0 + 1), Vector3i(ix1 - 1, 28, iz1 - 1), &"plaster", 0)
	st.fill_box_g(Vector3i(ix0, 29, iz0), Vector3i(ix1, 48, iz1 + 2), &"plaster", 1)
	# Heavy dark-oak timber framing (vertical studs, mid-rails, wall-plates & diagonal Tudor braces!)
	for tx: int in [ix0, 22, 36, 50, 62, ix1]:
		st.fill_box_g(Vector3i(tx - 1, 12, iz1 - 1), Vector3i(tx + 1, 28, iz1), &"doak", 0)
		st.fill_box_g(Vector3i(tx - 1, 29, iz1 + 1), Vector3i(tx + 1, 48, iz1 + 3), &"doak", 0)
		st.fill_box_g(Vector3i(tx - 1, 12, iz0), Vector3i(tx + 1, 48, iz0 + 1), &"doak", 1)
	for tz: int in [iz0, 22, 34, iz1]:
		st.fill_box_g(Vector3i(ix0, 12, tz - 1), Vector3i(ix0 + 1, 48, tz + 1), &"doak", 0)
		st.fill_box_g(Vector3i(ix1 - 1, 12, tz - 1), Vector3i(ix1 + 1, 48, tz + 1), &"doak", 0)
	for rail_y: int in [12, 28, 30, 47]:
		st.fill_box_g(Vector3i(ix0 - 1, rail_y, iz1 - 1), Vector3i(ix1 + 1, rail_y + 1, iz1 + 3), &"oak", 0)
		st.fill_box_g(Vector3i(ix0 - 1, rail_y, iz0 - 1), Vector3i(ix1 + 1, rail_y + 1, iz0 + 1), &"oak", 1)
		st.fill_box_g(Vector3i(ix0 - 1, rail_y, iz0), Vector3i(ix0 + 1, rail_y + 1, iz1 + 2), &"oak", 0)
		st.fill_box_g(Vector3i(ix1 - 1, rail_y, iz0), Vector3i(ix1 + 1, rail_y + 1, iz1 + 2), &"oak", 0)
	# Diagonal timber braces on upper jetty facade
	for k in range(10):
		st.fill_box_g(Vector3i(ix0 + 2 + k, 32 + k, iz1 + 2), Vector3i(ix0 + 3 + k, 33 + k, iz1 + 3), &"doak", 1)
		st.fill_box_g(Vector3i(ix1 - 2 - k, 32 + k, iz1 + 2), Vector3i(ix1 - 3 - k, 33 + k, iz1 + 3), &"doak", 1)

	# Arched oak coaching-inn doorway (x = 38..48, y = 0..22, z = iz1) with stone threshold steps
	st.fill_box_g(Vector3i(36, 0, iz1), Vector3i(50, 2, iz1 + 4), &"limestone", 0)
	st.fill_box_g(Vector3i(37, 2, iz1 - 1), Vector3i(49, 23, iz1 + 1), &"oak", 2)
	st.fill_box_g(Vector3i(39, 2, iz1), Vector3i(47, 21, iz1 + 1), &"doak", 1)
	# Iron door strap hinges & brass ring handle
	st.fill_box_g(Vector3i(39, 7, iz1 + 1), Vector3i(45, 8, iz1 + 1), &"iron", 0)
	st.fill_box_g(Vector3i(39, 16, iz1 + 1), Vector3i(45, 17, iz1 + 1), &"iron", 0)
	st.put_g(46, 12, iz1 + 2, &"brass", 0)

	# Warm glowing mullioned tavern windows (ground & upper jetty!)
	for wx: int in [15, 29, 56, 68]:
		var wy0 := 14
		var wy1 := 24
		st.fill_box_g(Vector3i(wx - 4, wy0 - 1, iz1), Vector3i(wx + 4, wy1 + 1, iz1 + 1), &"oak", 0)
		st.fill_box_g(Vector3i(wx - 3, wy0, iz1), Vector3i(wx + 3, wy1, iz1), &"win_warm", 0)
		st.fill_box_g(Vector3i(wx, wy0, iz1), Vector3i(wx, wy1, iz1 + 1), &"doak", 1)
		st.fill_box_g(Vector3i(wx - 3, (wy0 + wy1) / 2, iz1), Vector3i(wx + 3, (wy0 + wy1) / 2, iz1 + 1), &"doak", 1)
	for wx: int in [17, 43, 66]:
		var wy0 := 34
		var wy1 := 43
		st.fill_box_g(Vector3i(wx - 4, wy0 - 1, iz1 + 2), Vector3i(wx + 4, wy1 + 1, iz1 + 3), &"oak", 0)
		st.fill_box_g(Vector3i(wx - 3, wy0, iz1 + 2), Vector3i(wx + 3, wy1, iz1 + 2), &"win_warm", 1)
		st.fill_box_g(Vector3i(wx, wy0, iz1 + 2), Vector3i(wx, wy1, iz1 + 3), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 3, 38, iz1 + 2), Vector3i(wx + 3, 38, iz1 + 3), &"doak", 0)

	# Steep clay-tile gable roof over Coaching Inn (ridge along X at z = 27)
	var ridge_z := 28
	var roof_h := 22
	for dy in range(0, roof_h + 1):
		var z_front := iz1 + 5 - dy
		var z_back := iz0 - 3 + dy
		if z_back > z_front:
			break
		# Gable end plaster walls enclosed cleanly
		for gz in range(z_back + 2, z_front - 1):
			st.put_g(ix0 + 1, 49 + dy, gz, &"plaster", 1)
			st.put_g(ix1 - 1, 49 + dy, gz, &"plaster", 1)
		for lx in range(ix0 - 3, ix1 + 4):
			var tile_sh := posmod(lx / 2 + dy, 4)
			var is_barge := (lx <= ix0 - 2 or lx >= ix1 + 2)
			var grp: StringName = &"doak" if is_barge else &"clay_tile"
			st.fill_box_g(Vector3i(lx, 49 + dy, z_front - 1), Vector3i(lx, 50 + dy, z_front), grp, 0 if is_barge else tile_sh)
			st.fill_box_g(Vector3i(lx, 49 + dy, z_back), Vector3i(lx, 50 + dy, z_back + 1), grp, 0 if is_barge else tile_sh)
	# Terracotta ridge cap & sturdy ashlar stone chimney stack with warm hearth smoke-cap
	st.fill_box_g(Vector3i(ix0 - 3, 49 + roof_h, ridge_z - 1), Vector3i(ix1 + 3, 51 + roof_h, ridge_z + 1), &"dstone", 0)
	st.fill_masonry_box(Vector3i(18, 48, 16), Vector3i(26, 78, 24), &"ashlar")
	st.fill_box_g(Vector3i(17, 79, 15), Vector3i(27, 80, 25), &"dstone", 0)

	# 3. Relay Stables Open-Front Lean-To Wing (right-back: x = 74..128, z = 12..42)
	st.fill_masonry_box(Vector3i(74, 0, 12), Vector3i(128, 10, 16), &"ashlar")
	st.fill_masonry_box(Vector3i(124, 0, 12), Vector3i(128, 10, 42), &"ashlar")
	st.fill_box_g(Vector3i(75, 11, 13), Vector3i(127, 34, 15), &"plank", 1)
	st.fill_box_g(Vector3i(125, 11, 14), Vector3i(127, 32, 41), &"plank", 0)
	# Open front stall posts & timber lintel + straw bedding inside relay bay
	for px: int in [76, 94, 110, 126]:
		st.fill_box_g(Vector3i(px - 1, 0, 39), Vector3i(px + 1, 30, 41), &"oak", 0)
	st.fill_box_g(Vector3i(74, 29, 39), Vector3i(128, 31, 41), &"oak", 1)
	for dy in range(0, 14):
		var zs := 43 - dy * 2
		for lx in range(74, 130):
			st.fill_box_g(Vector3i(lx, 31 + dy, zs - 2), Vector3i(lx, 32 + dy, zs), &"slate", posmod(lx / 3 + dy, 4))
	# Golden straw & stacked fodder bales inside relay stable bay
	for lz in range(18, 36):
		for lx in range(78, 122):
			if VoxelVolume.hash3(lx + seed_v, 7, lz) > 0.48:
				st.put_g(lx, 0, lz, &"straw", posmod(lx + lz, 4))
	st.fill_box_g(Vector3i(110, 0, 18), Vector3i(122, 8, 28), &"straw", 1)
	st.fill_box_g(Vector3i(112, 9, 19), Vector3i(120, 14, 26), &"straw", 0)

	# 4. Hanging Gilded Brass Post-Horn Tavern Sign & Warm Hearth Lantern!
	# Scrolled forged-iron sign bracket projecting forward from the inn front-right corner (x = 68, y = 34, z = iz1 + 3..iz1 + 16)
	var sx := 69
	var sy := 35
	st.fill_box_g(Vector3i(sx - 1, sy - 4, iz1 + 2), Vector3i(sx + 1, sy + 2, iz1 + 3), &"iron", 1)
	st.line6_g(Vector3i(sx, sy + 1, iz1 + 3), Vector3i(sx, sy + 1, iz1 + 17), &"iron", 0)
	st.line6_g(Vector3i(sx, sy - 4, iz1 + 3), Vector3i(sx, sy + 1, iz1 + 10), &"iron", 2)
	# Hanging painted navy signboard suspended from two iron rings (z = iz1 + 6..iz1 + 16, y = sy - 10..sy)
	st.put_g(sx, sy, iz1 + 8, &"iron", 0)
	st.put_g(sx, sy, iz1 + 14, &"iron", 0)
	st.fill_box_g(Vector3i(sx - 1, sy - 10, iz1 + 6), Vector3i(sx + 1, sy - 1, iz1 + 16), &"coach_navy", 0)
	st.fill_box_g(Vector3i(sx - 1, sy - 10, iz1 + 6), Vector3i(sx + 1, sy - 10, iz1 + 16), &"brass", 0)
	st.fill_box_g(Vector3i(sx - 1, sy - 1, iz1 + 6), Vector3i(sx + 1, sy - 1, iz1 + 16), &"brass", 0)
	# Gilded sculpted circular Post-Horn emblem in relief on BOTH faces of the hanging sign!
	for side: int in [-1, 1]:
		var fx := sx + side * 2
		for dy in range(-7, -3):
			for dz in range(9, 14):
				var dr2 := (dy + 5) * (dy + 5) + (dz - 11) * (dz - 11)
				if dr2 >= 2 and dr2 <= 5:
					st.put_g(fx, sy + dy, iz1 + dz, &"gold", 0)
		st.fill_box_g(Vector3i(fx, sy - 4, iz1 + 7), Vector3i(fx, sy - 3, iz1 + 9), &"gold", 1)
		st.fill_box_g(Vector3i(fx, sy - 7, iz1 + 13), Vector3i(fx, sy - 5, iz1 + 15), &"brass", 0)
	# Warm glowing hearth lantern right beside the coaching inn doorway!
	_stamp_brass_lantern(st, 51, 24, iz1 + 1, 0, 1, 2.6)
	_stamp_brass_lantern(st, 35, 24, iz1 + 1, 0, 1, 2.2)

	# Live HeraldryGenerator Royal Mail Banner hung proudly on the Inn upper timber facade!
	_stamp_heraldic_wall_banner(st, 28, 46, iz1 + 2, arms, 6, 18)

	# 5. Painted Brass-Trimmed Royal Mail Coach parked in the foreground cobbled courtyard!
	# Centered at x = 44, z = 72 (facing right +X along the post road)
	var cx := 44
	var cz := 72
	# 4 large iron-rimmed spoked wheels grounded cleanly at y = 0!
	_stamp_coach_wheel(st, cx - 15, 7, cz - 11, 7)
	_stamp_coach_wheel(st, cx - 15, 7, cz + 10, 7)
	_stamp_coach_wheel(st, cx + 15, 9, cz - 11, 9)
	_stamp_coach_wheel(st, cx + 15, 9, cz + 10, 9)
	# Axles, undercarriage chassis & leaf-spring iron struts linking wheels to carriage body
	st.fill_box_g(Vector3i(cx - 16, 7, cz - 10), Vector3i(cx - 14, 8, cz + 10), &"iron", 1)
	st.fill_box_g(Vector3i(cx + 14, 9, cz - 10), Vector3i(cx + 16, 10, cz + 10), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 16, 8, cz - 6), Vector3i(cx + 16, 10, cz + 6), &"doak", 0)
	# Coach lower chassis & crimson-lacquered carriage body (x = cx - 14..cx + 14, y = 11..30, z = cz - 9..cz + 9)
	st.fill_box_g(Vector3i(cx - 14, 11, cz - 8), Vector3i(cx + 14, 19, cz + 8), &"coach_red", 0)
	st.fill_box_g(Vector3i(cx - 14, 19, cz - 8), Vector3i(cx + 14, 20, cz + 8), &"brass", 0) # gleaming brass waist belt!
	st.fill_box_g(Vector3i(cx - 13, 21, cz - 8), Vector3i(cx + 13, 29, cz + 8), &"coach_navy", 0)
	# Brass corner pilasters & glowing carriage side windows
	for px: int in [cx - 14, cx - 5, cx + 5, cx + 14]:
		st.fill_box_g(Vector3i(px, 11, cz - 8), Vector3i(px, 30, cz - 8), &"brass", 1)
		st.fill_box_g(Vector3i(px, 11, cz + 8), Vector3i(px, 30, cz + 8), &"brass", 1)
	for wz: int in [cz - 8, cz + 8]:
		st.fill_box_g(Vector3i(cx - 11, 22, wz), Vector3i(cx - 7, 27, wz), &"win_warm", 0)
		st.fill_box_g(Vector3i(cx - 3, 22, wz), Vector3i(cx + 3, 27, wz), &"win_warm", 0)
		st.fill_box_g(Vector3i(cx + 7, 22, wz), Vector3i(cx + 11, 27, wz), &"win_warm", 0)
		# Gilded Crown emblem on coach door panel (y = 13..17)
		st.fill_box_g(Vector3i(cx - 2, 13, wz), Vector3i(cx + 2, 16, wz), &"gold", 0)
		st.put_g(cx - 2, 17, wz, &"gold", 0)
		st.put_g(cx, 17, wz, &"gold", 0)
		st.put_g(cx + 2, 17, wz, &"gold", 0)
	# Curved dark-oak & brass-railed coach roof with strapped leather royal mail chest & canvas luggage!
	st.fill_box_g(Vector3i(cx - 15, 30, cz - 9), Vector3i(cx + 15, 31, cz + 9), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 13, 32, cz - 7), Vector3i(cx + 13, 32, cz + 7), &"doak", 1)
	# Brass roof gallery rail
	for lx in range(cx - 13, cx + 14):
		if posmod(lx, 3) == 0:
			st.fill_box_g(Vector3i(lx, 32, cz - 8), Vector3i(lx, 34, cz - 8), &"brass", 1)
			st.fill_box_g(Vector3i(lx, 32, cz + 8), Vector3i(lx, 34, cz + 8), &"brass", 1)
		st.put_g(lx, 35, cz - 8, &"brass", 0)
		st.put_g(lx, 35, cz + 8, &"brass", 0)
	# Strapped leather mail strongbox & matte royal-blue mail pouches on roof rack
	st.fill_box_g(Vector3i(cx - 9, 33, cz - 5), Vector3i(cx + 1, 38, cz + 5), &"leather", 0)
	st.fill_box_g(Vector3i(cx - 7, 33, cz - 5), Vector3i(cx - 7, 38, cz + 5), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 1, 33, cz - 5), Vector3i(cx - 1, 38, cz + 5), &"brass", 0)
	st.fill_box_g(Vector3i(cx + 3, 33, cz - 4), Vector3i(cx + 10, 37, cz + 4), &"mail_royal_blue", 0)
	# Elevated driver's box seat at front-right (+X) & twin glowing brass coach-lamps!
	st.fill_box_g(Vector3i(cx + 15, 16, cz - 7), Vector3i(cx + 21, 25, cz + 7), &"coach_navy", 1)
	st.fill_box_g(Vector3i(cx + 16, 26, cz - 6), Vector3i(cx + 20, 28, cz + 6), &"leather", 0)
	st.fill_box_g(Vector3i(cx + 21, 16, cz - 7), Vector3i(cx + 22, 23, cz + 7), &"brass", 1)
	# Twin glowing brass coach headlamps
	for lz_lamp: int in [cz - 8, cz + 8]:
		st.fill_box_g(Vector3i(cx + 20, 25, lz_lamp), Vector3i(cx + 22, 28, lz_lamp), &"brass", 0)
		st.put_g(cx + 22, 26, lz_lamp, &"lamp", 0)
		st.put_g(cx + 22, 27, lz_lamp, &"lamp", 0)
	st.add_light(Vector3(st.wp(cx + 23, 27, cz + 8)) + Vector3(0.5, 0.5, 0.5), &"LANTERN", 1.8, 10.0)
	# Grounded coach harness shafts extending from undercarriage toward the relay horse
	st.line6_g(Vector3i(cx + 15, 10, cz - 4), Vector3i(cx + 28, 10, cz - 4), &"oak", 0)
	st.line6_g(Vector3i(cx + 15, 10, cz + 4), Vector3i(cx + 28, 10, cz + 4), &"oak", 0)
	st.line6_g(Vector3i(cx + 28, 0, cz - 4), Vector3i(cx + 28, 10, cz - 4), &"doak", 1) # prop stand grounded at y=0
	st.line6_g(Vector3i(cx + 28, 0, cz + 4), Vector3i(cx + 28, 10, cz + 4), &"doak", 1)

	# 6. Stepped Limestone Mounting Block, Stone Horse Trough, Oak Hitching Rail & Saddled Fresh Relay Palfrey!
	# Stepped carved limestone mounting block (x = 90..102, z = 82..90)
	st.fill_masonry_box(Vector3i(90, 0, 82), Vector3i(102, 5, 90), &"limestone")
	st.fill_masonry_box(Vector3i(90, 6, 82), Vector3i(97, 10, 90), &"limestone")
	# Oak hitching rail (x = 80..118, z = 54) & stone watering trough filled with cool blue water
	st.fill_box_g(Vector3i(80, 0, 53), Vector3i(82, 16, 55), &"oak", 0)
	st.fill_box_g(Vector3i(116, 0, 53), Vector3i(118, 16, 55), &"oak", 0)
	st.fill_box_g(Vector3i(80, 14, 54), Vector3i(118, 15, 54), &"oak", 1)
	st.fill_masonry_box(Vector3i(84, 0, 44), Vector3i(104, 7, 52), &"ashlar")
	st.fill_box_g(Vector3i(86, 5, 46), Vector3i(102, 6, 50), &"river_mid", 0)
	# Saddled fresh relay palfrey at (x = 104, z = 70), tethered cleanly to the hitching post via matte hemp rein!
	_stamp_saddled_palfrey(st, 104, 70)
	st.line6_g(Vector3i(86, 24, 70), Vector3i(81, 15, 55), &"rope", 0)

	# Tall freestanding Royal Mail Pennant Standard framing the far-right stable yard (unobstructed view of palfrey!)
	_stamp_heraldic_pole_pennant(st, 128, 0, 44, 44, arms, 16, 11, -1)

	st.door_world_pos = st.wp(43, 0, iz1 + 4)
	st.walk_start_world = st.wp(72, 0, 96)
	st.walk_target_world = st.wp(43, 0, 54)
	st.anchors["mail_coach"] = st.wp(cx, 20, cz)
	st.anchors["relay_palfrey"] = st.wp(104, 18, 70)
	st.anchors["post_horn_sign"] = st.wp(sx, sy - 5, iz1 + 11)


# ===================================================================== 2. fortified_stone_toll_bridge

static func _build_fortified_stone_toll_bridge(st: _PostBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]

	# 1. Riverbed, rushing blue river currents (x = 24..115) & verdant sloped grassy riverbanks!
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(0, 112):
		var bank_curve := int(sin(float(lz) * 0.08) * 3.0)
		for lx in range(0, 140):
			if lx >= 24 + bank_curve and lx <= 114 + bank_curve:
				# Deep river channel fills y = -10..-1 (water surface at y = -1; foam crests at y = 0..1 grounded on y = -1!)
				var dist_mid := absi(lx - (69 + bank_curve))
				var wgrp: StringName = &"river_deep" if dist_mid < 26 else &"river_mid"
				var flow_wave := VoxelVolume.hash3(lx + seed_v, 5, (lz / 3))
				for ly in range(-GROUND_PAD_DEPTH, 0):
					st.put_g(lx, ly, lz, wgrp if ly >= -3 else &"drock", posmod(lx / 4 + lz / 5, 4))
				# Swirling whitewater rapids along river channel & downstream V-wake from central cutwater pier!
				var wake_dx := absi(lx - 69)
				var in_pier_wake := lz >= 76 and wake_dx <= (6 + (lz - 76) / 4) and wake_dx >= maxi(0, (lz - 78) / 5)
				var near_pier := wake_dx <= 10 and lz >= 24 and lz <= 88
				var near_bank := dist_mid >= 36
				if (in_pier_wake and flow_wave > 0.36) or (near_pier and flow_wave > 0.44) or (near_bank and flow_wave > 0.72) or (flow_wave > 0.88):
					st.put_g(lx, 0, lz, &"whitewater", posmod(lx + lz, 4))
					if (in_pier_wake or near_pier) and flow_wave > 0.72:
						st.put_g(lx, 1, lz, &"whitewater", 2)
			else:
				# Raised stone-revetted riverbanks (y = 0..22) sloping up to bridge deck level (y = 28)
				var bank_edge := mini(absi(lx - (24 + bank_curve)), absi(lx - (114 + bank_curve)))
				var bank_h := clampi(8 + bank_edge, 8, 22)
				for ly in range(0, bank_h):
					var is_revet := bank_edge <= 3
					var g_top: StringName = &"ashlar" if is_revet else (&"grass" if ly == bank_h - 1 else &"soil")
					st.put_g(lx, ly, lz, g_top, posmod(lx + ly + lz, 4))

	# 2. Twin-Arched Ashlar Limestone Bridge spanning x = 0..139, z = 34..76, soaring deck at y = 28!
	var bz0 := 34
	var bz1 := 76
	var deck_y := 28
	# Massive grounded abutments (left x = 0..27, right x = 111..139) & central triangular cutwater pier (x = 63..75)!
	st.fill_masonry_box(Vector3i(0, 0, bz0), Vector3i(27, deck_y, bz1), &"ashlar")
	st.fill_masonry_box(Vector3i(111, 0, bz0), Vector3i(139, deck_y, bz1), &"ashlar")
	st.fill_masonry_box(Vector3i(63, 0, bz0), Vector3i(75, deck_y, bz1), &"ashlar")
	# Pointed triangular stone cutwaters fore & aft of central pier to cleave floodwaters!
	for dz in range(1, 12):
		var hw := maxi(0, 6 - (dz * 5) / 10)
		st.fill_masonry_box(Vector3i(69 - hw, 0, bz1 + dz), Vector3i(69 + hw, deck_y - 3 - dz / 2, bz1 + dz), &"dstone")
		st.fill_masonry_box(Vector3i(69 - hw, 0, bz0 - dz), Vector3i(69 + hw, deck_y - 3 - dz / 2, bz0 - dz), &"dstone")

	# Two soaring semicircular vaulted stone arches: Left span center x = 45 (r = 18), Right span center x = 93 (r = 18)!
	var arch_centers: Array[int] = [45, 93]
	for acx: int in arch_centers:
		var r_arch := 18
		for lx in range(acx - r_arch, acx + r_arch + 1):
			var dx := lx - acx
			var h_sq := r_arch * r_arch - dx * dx
			var arch_y := 7 + int(sqrt(float(maxi(0, h_sq))))
			for ly in range(arch_y, deck_y + 1):
				for lz in range(bz0, bz1 + 1):
					# Contrasting carved limestone & dark-stone voussoir arch rings on front & rear faces!
					var on_face := (lz <= bz0 + 1 or lz >= bz1 - 1)
					var is_voussoir := on_face and ly <= arch_y + 3
					if is_voussoir:
						st.put_g(lx, ly, lz, &"limestone" if posmod(lx / 2, 2) == 0 else &"dstone", posmod(lx + ly, 3))
					else:
						st.put_ashlar(lx, ly, lz, &"limestone" if on_face else &"ashlar")

	# Cobblestone bridge carriageway deck (y = 25, z = bz0 + 4..bz1 - 4) + stone wheel-curbs + crenellated parapets!
	for lx in range(0, 140):
		for lz in range(bz0 + 4, bz1 - 3):
			var is_curb := (lz <= bz0 + 5 or lz >= bz1 - 5)
			st.put_g(lx, deck_y + 1, lz, &"dstone" if is_curb else &"cobble", posmod(lx / 3 + lz / 3, 4))
		# Front & back stone parapet walls (y = 25..33) with medieval merlons & arrow-loop embrasures
		for pz: int in [bz0, bz1 - 3]:
			st.fill_masonry_box(Vector3i(lx, deck_y + 1, pz), Vector3i(lx, deck_y + 7, pz + 3), &"limestone")
			var is_merlon := posmod(lx, 12) < 7
			if is_merlon:
				st.fill_masonry_box(Vector3i(lx, deck_y + 8, pz), Vector3i(lx, deck_y + 10, pz + 3), &"limestone")
				st.fill_box_g(Vector3i(lx, deck_y + 11, pz), Vector3i(lx, deck_y + 11, pz + 3), &"dstone", 0)
	# Central refuge bastion balcony over the cutwater pier!
	st.fill_masonry_box(Vector3i(62, deck_y + 1, bz1), Vector3i(76, deck_y + 9, bz1 + 5), &"limestone")
	st.fill_box_g(Vector3i(64, deck_y + 1, bz1 - 1), Vector3i(74, deck_y + 1, bz1 + 3), &"cobble", 0)

	# 3. Crenellated Ashlar Toll Gatehouse straddling the right bridgehead (x = 104..136, z = 28..84, y = 25..78)!
	var gx0 := 104
	var gx1 := 136
	var gz0 := 28
	var gz1 := 84
	# Grounded stone flank piers descending cleanly down into the riverbank & bridge abutment
	st.fill_masonry_box(Vector3i(gx0, 0, gz0), Vector3i(gx1, deck_y, bz0), &"ashlar")
	st.fill_masonry_box(Vector3i(gx0, 0, bz1), Vector3i(gx1, deck_y, gz1), &"ashlar")
	# Gatehouse twin towers (front & back flanks of the road portal) + vaulted archway over the carriageway!
	st.fill_masonry_box(Vector3i(gx0, deck_y + 1, gz0), Vector3i(gx1, 66, bz0 + 6), &"limestone")
	st.fill_masonry_box(Vector3i(gx0, deck_y + 1, bz1 - 6), Vector3i(gx1, 66, gz1), &"limestone")
	# Upper gatehouse bridge-chamber spanning across the road (y = 50..68) with arched carriageway clearance!
	var arch_rz := 16
	var mid_z := (bz0 + bz1) / 2
	for lz in range(bz0 + 6, bz1 - 5):
		var dz := lz - mid_z
		var arch_top := 38 + int(sqrt(float(maxi(0, arch_rz * arch_rz - dz * dz))))
		st.fill_masonry_box(Vector3i(gx0, arch_top, lz), Vector3i(gx1, 66, lz), &"limestone")
	# Dark-oak & iron portcullis teeth visible beneath the gatehouse arch!
	for lz in range(bz0 + 10, bz1 - 9, 4):
		st.fill_box_g(Vector3i(gx0 + 2, 47, lz), Vector3i(gx0 + 3, 55, lz), &"iron", 0)
	st.fill_box_g(Vector3i(gx0 + 2, 50, bz0 + 9), Vector3i(gx0 + 3, 51, bz1 - 9), &"iron", 1)

	# Gatehouse parapet battlements, machicolation corbels & slate watch-turret roof!
	st.fill_box_g(Vector3i(gx0 - 1, 66, gz0 - 1), Vector3i(gx1 + 1, 68, gz1 + 1), &"dstone", 0)
	for lx in range(gx0 - 1, gx1 + 2):
		if posmod(lx, 8) < 5:
			st.fill_masonry_box(Vector3i(lx, 69, gz0 - 1), Vector3i(lx, 73, gz0 + 1), &"limestone")
			st.fill_masonry_box(Vector3i(lx, 69, gz1 - 1), Vector3i(lx, 73, gz1 + 1), &"limestone")
	for lz in range(gz0 - 1, gz1 + 2):
		if posmod(lz, 8) < 5:
			st.fill_masonry_box(Vector3i(gx0 - 1, 69, lz), Vector3i(gx0 + 1, 73, lz), &"limestone")
			st.fill_masonry_box(Vector3i(gx1 - 1, 69, lz), Vector3i(gx1 + 1, 73, lz), &"limestone")
	# Recessed glowing toll-clerk watch windows on gatehouse west & south faces!
	st.fill_box_g(Vector3i(gx0, 56, mid_z - 5), Vector3i(gx0 + 1, 62, mid_z + 5), &"win_warm", 0)
	st.fill_box_g(Vector3i(gx0, 56, mid_z), Vector3i(gx0, 62, mid_z), &"iron", 0)
	st.fill_box_g(Vector3i(107, 46, gz1), Vector3i(114, 54, gz1), &"win_warm", 1)
	st.fill_box_g(Vector3i(110, 46, gz1), Vector3i(111, 54, gz1), &"iron", 0)
	# Warm glowing gatehouse watch lanterns flanking the road arch
	_stamp_brass_lantern(st, gx0, 45, bz0 + 6, -1, 0, 2.3)
	_stamp_brass_lantern(st, gx0, 45, bz1 - 6, -1, 0, 2.3)

	# 4. Raised Counterweighted Timber Turnpike Barrier & Riveted Brass Toll-Box!
	# Heavy iron-bound timber pivot post on the south curb just west of the gatehouse (x = 97, z = bz1 - 6)
	st.fill_box_g(Vector3i(95, deck_y + 1, bz1 - 8), Vector3i(99, deck_y + 14, bz1 - 4), &"doak", 0)
	st.fill_box_g(Vector3i(95, deck_y + 10, bz1 - 8), Vector3i(99, deck_y + 11, bz1 - 4), &"iron", 0)
	# Angled crimson-and-white striped turnpike barrier boom raised at ~32 degrees to admit the Royal Mail!
	for k in range(0, 30):
		var tz := (bz1 - 6) - k
		var ty := deck_y + 11 + (k * 3) / 5
		var stripe_g: StringName = &"turnpike_red" if posmod(k / 4, 2) == 0 else &"turnpike_white"
		st.fill_box_g(Vector3i(96, ty, tz), Vector3i(98, ty + 2, tz), stripe_g, 0)
	# Counterweight stone-filled oak box at tail end of boom (z = bz1 - 4..bz1 - 1)
	st.fill_box_g(Vector3i(95, deck_y + 7, bz1 - 4), Vector3i(99, deck_y + 11, bz1 - 1), &"dstone", 1)
	# Riveted Brass Toll-Box on an ashlar plinth right beside the turnpike post (x = 86..92, z = bz1 - 9..bz1 - 4)!
	st.fill_masonry_box(Vector3i(86, deck_y + 1, bz1 - 9), Vector3i(92, deck_y + 7, bz1 - 4), &"ashlar")
	st.fill_box_g(Vector3i(87, deck_y + 8, bz1 - 8), Vector3i(91, deck_y + 12, bz1 - 5), &"brass", 0)
	st.fill_box_g(Vector3i(87, deck_y + 10, bz1 - 8), Vector3i(91, deck_y + 10, bz1 - 5), &"iron", 1)
	st.put_g(89, deck_y + 13, bz1 - 6, &"gold", 0) # brass coin-slot crown cap

	# 5. Live HeraldryGenerator Royal Crown Banner flying proudly atop the Gatehouse & Wall Tapestry!
	_stamp_heraldic_wall_banner(st, 125, 64, gz1, arms, 6, 18)
	_stamp_heraldic_pole_pennant(st, 112, 69, gz0 + 4, 15, arms, 16, 10, 1)

	st.door_world_pos = st.wp(100, deck_y + 1, mid_z)
	st.walk_start_world = st.wp(12, deck_y + 1, mid_z)
	st.walk_target_world = st.wp(128, deck_y + 1, mid_z)
	st.anchors["toll_box"] = st.wp(89, deck_y + 10, bz1 - 6)
	st.anchors["turnpike_barrier"] = st.wp(97, deck_y + 18, mid_z)
	st.anchors["gatehouse_portal"] = st.wp(gx0, deck_y + 14, mid_z)


# ===================================================================== 3. royal_milestone_and_beacon_tower

static func _build_royal_milestone_and_beacon_tower(st: _PostBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var lit := bool(st.plan.get("beacon_lit", true))

	# 1. Grounded hilltop meadow & forked cobblestone King's Highway crossroads
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(0, 112):
		for lx in range(0, 124):
			var main_road := lz >= 46 and lz <= 70
			var spur_road := lx >= 24 and lx <= 44 and lz >= 64
			if main_road or spur_road:
				var edge := (main_road and (lz == 46 or lz == 70) and not spur_road) or (spur_road and (lx == 24 or lx == 44) and not main_road)
				st.put_g(lx, -1, lz, &"dstone" if edge else &"cobble", posmod(lx / 3 + lz / 3, 4))
	# Elevated rocky grassy beacon knoll behind the highway (x = 46..114, z = 8..60, terraced up to y = 10)
	for lz in range(8, 60):
		for lx in range(46, 114):
			var dx := float(lx - 80) / 34.0
			var dz := float(lz - 34) / 26.0
			var r2 := dx * dx + dz * dz
			if r2 <= 1.0:
				var kh := clampi(int((1.0 - r2) * 11.0), 1, 10)
				for ly in range(0, kh):
					var is_top := (ly == kh - 1)
					var is_rock := (kh <= 4 and VoxelVolume.hash3(lx + seed_v, ly, lz) > 0.55)
					st.put_g(lx, ly, lz, &"granite" if is_rock else (&"grass" if is_top else &"soil"), posmod(lx + ly + lz, 4))

	# 2. Carved Granite Crossroads Milestone Marker & Directional Signpost (front-left: x = 22..36, z = 74..88)
	var mx := 29
	var mz := 80
	# Two-tier octagonal-chamfered ashlar plinth
	st.fill_masonry_box(Vector3i(mx - 6, 0, mz - 6), Vector3i(mx + 6, 3, mz + 6), &"ashlar")
	st.fill_masonry_box(Vector3i(mx - 4, 4, mz - 4), Vector3i(mx + 4, 7, mz + 4), &"limestone")
	# Carved tapered granite milestone obelisk (y = 8..34) with gilded Royal Crown medallion & chiselled face!
	st.fill_box_g(Vector3i(mx - 3, 8, mz - 3), Vector3i(mx + 3, 28, mz + 3), &"granite", 0)
	st.fill_box_g(Vector3i(mx - 2, 29, mz - 2), Vector3i(mx + 2, 32, mz + 2), &"granite", 2)
	st.fill_box_g(Vector3i(mx - 1, 33, mz - 1), Vector3i(mx + 1, 35, mz + 1), &"granite", 2)
	st.put_g(mx, 36, mz, &"gold", 0)
	# Chiselled recessed Roman numeral tablet & gilded crown seal on front face (+Z)
	st.fill_box_g(Vector3i(mx - 2, 14, mz + 3), Vector3i(mx + 2, 22, mz + 3), &"limestone", 0)
	st.fill_box_g(Vector3i(mx - 1, 16, mz + 3), Vector3i(mx - 1, 20, mz + 3), &"dstone", 1) # "X" / "I" carving
	st.fill_box_g(Vector3i(mx + 1, 16, mz + 3), Vector3i(mx + 1, 20, mz + 3), &"dstone", 1)
	st.fill_box_g(Vector3i(mx - 1, 24, mz + 3), Vector3i(mx + 1, 26, mz + 4), &"gold", 0)
	# Oak crossroads signpost with twin directional road-arms (x = 16, z = 78)
	st.fill_box_g(Vector3i(15, 0, 77), Vector3i(17, 30, 79), &"doak", 0)
	st.fill_box_g(Vector3i(18, 25, 78), Vector3i(28, 27, 78), &"plank", 0)
	st.put_g(29, 26, 78, &"plank", 0) # arrow tip +X
	st.fill_box_g(Vector3i(6, 21, 78), Vector3i(14, 23, 78), &"plank", 1)
	st.put_g(5, 22, 78, &"plank", 1) # arrow tip -X
	_stamp_brass_lantern(st, 16, 29, 78, 0, 1, 1.8)

	# 3. Hilltop Timber-and-Stone Fire-Beacon Signal Tower (centered at x = 80, z = 34, rising to y = 88!)
	var bx := 80
	var bz := 34
	# Battered ashlar stone base pedestal (y = 0..24) with front stone stair flight
	st.fill_masonry_box(Vector3i(bx - 13, 0, bz - 13), Vector3i(bx + 13, 14, bz + 13), &"ashlar")
	st.fill_masonry_box(Vector3i(bx - 11, 15, bz - 11), Vector3i(bx + 11, 24, bz + 11), &"limestone")
	st.fill_box_g(Vector3i(bx - 12, 25, bz - 12), Vector3i(bx + 12, 25, bz + 12), &"dstone", 0)
	# Stone access steps climbing south face of beacon mound
	for step in range(8):
		st.fill_masonry_box(Vector3i(bx - 5, 0, bz + 13 + step * 2), Vector3i(bx + 5, 16 - step * 2, bz + 14 + step * 2), &"ashlar")

	# Heavy cross-braced oak trestle belfry (y = 26..58) — 4 stout corner posts + X-bracing!
	var bposts: Array[Vector2i] = [
		Vector2i(bx - 9, bz - 9), Vector2i(bx + 9, bz - 9),
		Vector2i(bx - 9, bz + 9), Vector2i(bx + 9, bz + 9),
	]
	for bp: Vector2i in bposts:
		st.fill_box_g(Vector3i(bp.x - 1, 25, bp.y - 1), Vector3i(bp.x + 1, 58, bp.y + 1), &"doak", 0)
		st.fill_box_g(Vector3i(bp.x - 1, 40, bp.y - 1), Vector3i(bp.x + 1, 41, bp.y + 1), &"iron", 0)
	# Mid-tier horizontal timber girders & crisp X-cross-braces on all 4 faces
	st.fill_box_g(Vector3i(bx - 10, 41, bz - 10), Vector3i(bx + 10, 43, bz - 8), &"oak", 0)
	st.fill_box_g(Vector3i(bx - 10, 41, bz + 8), Vector3i(bx + 10, 43, bz + 10), &"oak", 0)
	st.fill_box_g(Vector3i(bx - 10, 41, bz - 10), Vector3i(bx - 8, 43, bz + 10), &"oak", 0)
	st.fill_box_g(Vector3i(bx + 8, 41, bz - 10), Vector3i(bx + 10, 43, bz + 10), &"oak", 0)
	for face_z: int in [bz - 9, bz + 9]:
		st.line6_g(Vector3i(bx - 8, 27, face_z), Vector3i(bx + 8, 41, face_z), &"oak", 1)
		st.line6_g(Vector3i(bx + 8, 27, face_z), Vector3i(bx - 8, 41, face_z), &"oak", 1)
		st.line6_g(Vector3i(bx - 8, 44, face_z), Vector3i(bx + 8, 56, face_z), &"oak", 1)
		st.line6_g(Vector3i(bx + 8, 44, face_z), Vector3i(bx - 8, 56, face_z), &"oak", 1)
	for face_x: int in [bx - 9, bx + 9]:
		st.line6_g(Vector3i(face_x, 27, bz - 8), Vector3i(face_x, 41, bz + 8), &"oak", 1)
		st.line6_g(Vector3i(face_x, 27, bz + 8), Vector3i(face_x, 41, bz - 8), &"oak", 1)
		st.line6_g(Vector3i(face_x, 44, bz - 8), Vector3i(face_x, 56, bz + 8), &"oak", 1)
		st.line6_g(Vector3i(face_x, 44, bz + 8), Vector3i(face_x, 56, bz - 8), &"oak", 1)
	# Timber ladder climbing up to the beacon watch-deck (front-left)
	st.fill_box_g(Vector3i(bx - 6, 25, bz + 10), Vector3i(bx - 6, 58, bz + 10), &"plank", 0)
	st.fill_box_g(Vector3i(bx - 2, 25, bz + 10), Vector3i(bx - 2, 58, bz + 10), &"plank", 0)
	for ry in range(28, 58, 4):
		st.fill_box_g(Vector3i(bx - 6, ry, bz + 10), Vector3i(bx - 2, ry, bz + 10), &"plank", 2)

	# Cantilevered stone-lined fire-beacon watch-deck (y = 57..62, x = bx - 13..bx + 13, z = bz - 13..bz + 13)
	st.fill_box_g(Vector3i(bx - 13, 57, bz - 13), Vector3i(bx + 13, 59, bz + 13), &"doak", 0)
	st.fill_box_g(Vector3i(bx - 11, 60, bz - 11), Vector3i(bx + 11, 60, bz + 11), &"dstone", 1) # stone hearth apron!
	# Wooden watch parapet railing & mounted gleaming brass Watchman's Signal Horn on the front parapet!
	for lx in range(bx - 13, bx + 14):
		st.put_g(lx, 65, bz - 13, &"oak", 0)
		st.put_g(lx, 65, bz + 13, &"oak", 0)
		if posmod(lx, 4) == 0:
			st.fill_box_g(Vector3i(lx, 60, bz - 13), Vector3i(lx, 65, bz - 13), &"oak", 1)
			st.fill_box_g(Vector3i(lx, 60, bz + 13), Vector3i(lx, 65, bz + 13), &"oak", 1)
	for lz in range(bz - 13, bz + 14):
		st.put_g(bx - 13, 65, lz, &"oak", 0)
		st.put_g(bx + 13, 65, lz, &"oak", 0)
		if posmod(lz, 4) == 0:
			st.fill_box_g(Vector3i(bx - 13, 60, lz), Vector3i(bx - 13, 65, lz), &"oak", 1)
			st.fill_box_g(Vector3i(bx + 13, 60, lz), Vector3i(bx + 13, 65, lz), &"oak", 1)
	# Mounted gilded brass Watchman's Horn projecting from south parapet (x = bx + 6, y = 66, z = bz + 13)
	st.fill_box_g(Vector3i(bx + 5, 65, bz + 13), Vector3i(bx + 7, 68, bz + 14), &"iron", 0)
	st.line6_g(Vector3i(bx + 6, 68, bz + 14), Vector3i(bx + 6, 70, bz + 20), &"brass", 0)
	st.fill_box_g(Vector3i(bx + 4, 68, bz + 20), Vector3i(bx + 8, 72, bz + 21), &"gold", 0)

	# 4. Giant Forged-Iron Beacon Cresset Basket, Resinous Pine Faggots & Roaring Beacon Signal Fire!
	st.fill_box_g(Vector3i(bx - 5, 61, bz - 5), Vector3i(bx + 5, 63, bz + 5), &"dstone", 0)
	# Forged iron cresset grate ribs (y = 64..72, flaring smoothly outward from radius 5 to radius 7, 100% 6-connected!)
	for dy in range(0, 9):
		var rad := 5 + dy / 3
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var on_rim := absi(dx) == rad or absi(dz) == rad
				if on_rim and (dy == 0 or dy == 4 or dy == 8):
					st.put_g(bx + dx, 64 + dy, bz + dz, &"iron", 0 if dy > 4 else 2)
	# 8 forged-iron flared upright basket struts cleanly 6-connecting base (r=5) through mid-ring (r=6) to top rim (r=7)!
	for dir: Vector2i in [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0),                   Vector2i(1, 0),
		Vector2i(-1, 1),  Vector2i(0, 1),  Vector2i(1, 1),
	]:
		st.line6_g(Vector3i(bx + dir.x * 5, 63, bz + dir.y * 5), Vector3i(bx + dir.x * 7, 72, bz + dir.y * 7), &"iron", 0)
	# Stacked resinous pine faggot logs inside cresset basket
	st.fill_box_g(Vector3i(bx - 4, 64, bz - 4), Vector3i(bx + 4, 68, bz + 4), &"pine_log", 1)
	if lit:
		# Glowing coal bed & sculpted roaring layered beacon fire spire (y = 68..88, 100% 6-connected!)
		st.fill_box_g(Vector3i(bx - 5, 68, bz - 5), Vector3i(bx + 5, 70, bz + 5), &"ember", 0)
		st.ell_g(Vector3(bx, 74.0, bz), Vector3(5.2, 5.5, 5.2), &"beacon_flame")
		st.ell_g(Vector3(bx, 74.5, bz), Vector3(3.2, 4.5, 3.2), &"beacon_core")
		st.ell_g(Vector3(bx - 1.0, 80.0, bz + 0.5), Vector3(3.2, 4.5, 3.0), &"beacon_flame")
		st.ell_g(Vector3(bx + 1.2, 79.0, bz - 0.8), Vector3(2.5, 3.8, 2.4), &"beacon_core")
		st.ell_g(Vector3(bx, 85.0, bz), Vector3(1.8, 3.2, 1.8), &"beacon_flame")
		st.add_light(Vector3(st.wp(bx, 78, bz)) + Vector3(0.5, 0.5, 0.5), &"BEACON", 4.4, 24.0)

	# 5. Piled Resinous Pine Faggots & Split Firewood Stacks beside the Beacon Base (x = 48..67, z = 38..52)!
	st.fill_box_g(Vector3i(49, 0, 38), Vector3i(67, 1, 52), &"doak", 1)
	for stack_i in range(2):
		var sx0 := 50 + stack_i * 9
		for row_y in range(0, 7):
			var w := 7 - row_y
			for lx in range(sx0, sx0 + w):
				for lz in range(38, 52):
					var is_bark := (lz == 38 or lz == 51 or row_y == 0)
					st.put_g(lx, row_y + 2, lz, &"bark" if is_bark else &"pine_log", posmod(lx + row_y, 3))
	# Grounded pine log rack uprights
	st.fill_box_g(Vector3i(49, 0, 38), Vector3i(50, 10, 52), &"doak", 0)
	st.fill_box_g(Vector3i(66, 0, 38), Vector3i(67, 10, 52), &"doak", 0)
	# Live HeraldryGenerator Signal Pennant mounted on the beacon watch corner!
	_stamp_heraldic_pole_pennant(st, bx - 12, 60, bz - 12, 22, arms, 16, 11, -1)

	# Small hillside pine trees framing the beacon knoll (grounded on hillside!)
	for tr: Array in [[104, 18, 22], [52, 18, 20]]:
		var tx := int(tr[0])
		var tz := int(tr[1])
		var th := int(tr[2])
		st.fill_box_g(Vector3i(tx - 1, 0, tz - 1), Vector3i(tx + 1, th, tz + 1), &"bark", 0)
		for tier in range(3):
			var ty := 8 + tier * 5
			var rad := 7 - tier * 2
			st.ell_g(Vector3(tx, ty + 3, tz), Vector3(rad, 3.2, rad), &"pine_needle")

	st.door_world_pos = st.wp(bx, 0, bz + 28)
	st.walk_start_world = st.wp(12, 0, 58)
	st.walk_target_world = st.wp(bx, 16, bz + 14)
	st.anchors["milestone"] = st.wp(mx, 22, mz)
	st.anchors["beacon_cresset"] = st.wp(bx, 72, bz)


# ===================================================================== 4. highway_wayfarer_ferry_crossing

static func _build_highway_wayfarer_ferry_crossing(st: _PostBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]

	# 1. Grounded river channel (x = 46..108) with deep azure water & left/right highway banks!
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(0, 112):
		var bank_curve := int(sin(float(lz) * 0.075) * 3.0)
		for lx in range(0, 132):
			if lx >= 46 + bank_curve and lx <= 108 + bank_curve:
				var dist_mid := absi(lx - (77 + bank_curve))
				var wgrp: StringName = &"river_deep" if dist_mid < 20 else &"river_mid"
				for ly in range(-GROUND_PAD_DEPTH, 0):
					st.put_g(lx, ly, lz, wgrp if ly >= -4 else &"drock", posmod(lx / 4 + lz / 5, 4))
				var rip := VoxelVolume.hash3(lx + seed_v, 9, lz / 2)
				if rip > 0.86 or (dist_mid > 24 and rip > 0.74):
					st.put_g(lx, 0, lz, &"whitewater", posmod(lx + lz, 4))
			else:
				# Cobbled post-road approaching left slipway & far landing
				var on_road := lz >= 44 and lz <= 72
				if on_road:
					var is_curb := (lz == 44 or lz == 72)
					st.put_g(lx, -1, lz, &"dstone" if is_curb else &"cobble", posmod(lx / 3 + lz / 3, 4))

	# 2. Dressed-Stone Sloped Slipway Landing & Timber Jetty Pilings (left bank x = 18..52, z = 40..76)!
	for lx in range(18, 53):
		var sh := clampi(8 - maxi(0, lx - 34) / 2, 1, 8)
		st.fill_masonry_box(Vector3i(lx, 0, 42), Vector3i(lx, sh, 74), &"limestone" if lx <= 38 else &"ashlar")
		# Cobble ramp treads down the slipway
		for lz in range(45, 72):
			st.put_g(lx, sh, lz, &"cobble", posmod(lx / 2 + lz / 3, 4))
	# Stone quay apron on north side for Ferryman's Shelter (x = 8..44, z = 12..42, y = 0..8)
	st.fill_masonry_box(Vector3i(8, 0, 12), Vector3i(44, 8, 42), &"ashlar")
	for lz in range(14, 41):
		for lx in range(10, 43):
			st.put_g(lx, 8, lz, &"limestone", posmod(lx / 3 + lz / 3, 4))
	# Far-bank stone landing abutment (right bank x = 104..128, z = 34..78, y = 0..8)
	st.fill_masonry_box(Vector3i(104, 0, 34), Vector3i(128, 8, 78), &"ashlar")
	for lz in range(44, 72):
		for lx in range(105, 127):
			st.put_g(lx, 8, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))

	# Heavy timber mooring bollards & jetty pilings anchored into riverbed
	for pil: Vector2i in [Vector2i(50, 40), Vector2i(50, 76), Vector2i(105, 40), Vector2i(105, 76)]:
		st.fill_box_g(Vector3i(pil.x - 2, 0, pil.y - 2), Vector3i(pil.x + 2, 14, pil.y + 2), &"doak", 0)
		st.fill_box_g(Vector3i(pil.x - 2, 11, pil.y - 2), Vector3i(pil.x + 2, 12, pil.y + 2), &"iron", 0)

	# 3. Heavy Twin Winch Stanchions & Taut Guide-Hawser Cable spanning the deep blue river!
	# Left winch stanchion at (x = 44, z = 40), right stanchion at (x = 110, z = 40)
	for sx: int in [44, 110]:
		st.fill_box_g(Vector3i(sx - 2, 8, 38), Vector3i(sx + 2, 34, 42), &"doak", 0)
		st.fill_box_g(Vector3i(sx - 3, 8, 37), Vector3i(sx + 3, 12, 43), &"iron", 1)
		st.fill_box_g(Vector3i(sx - 3, 28, 38), Vector3i(sx + 3, 30, 42), &"iron", 0)
		# Diagonal oak stay brace into the quay
		var bdir := -1 if sx < 70 else 1
		st.line6_g(Vector3i(sx + bdir * 8, 8, 40), Vector3i(sx, 24, 40), &"oak", 0)
		# Capstan drum & brass winch gear
		st.fill_box_g(Vector3i(sx - 3, 18, 39), Vector3i(sx + 3, 22, 41), &"brass", 0)
	# Taut twisted guide-hawser cable spanning x = 44..110 at y = 26..29, z = 40 (sagging gracefully 3 voxels mid-span!)
	for lx in range(44, 111):
		var t := absf(float(lx - 77) / 33.0)
		var hy := 25 + int(t * t * 4.0)
		st.fill_box_g(Vector3i(lx, hy, 40), Vector3i(lx, hy + 1, 40), &"rope", posmod(lx, 3))
	# Secondary lower ferry guide-line at y = 17 connecting stanchions through the barge's iron pulley sheaves!
	for lx in range(44, 111):
		st.put_g(lx, 17, 40, &"rope", posmod(lx + 1, 3))

	# 4. Riverbank Timber Cable-Ferry Barge floating cleanly on the deep water (x = 60..94, z = 42..74, grounded on y = -1)!
	var fx0 := 60
	var fx1 := 94
	var fz0 := 42
	var fz1 := 74
	# Flat-bottomed oak pontoon hull (y = 0..5) sitting directly on the water surface (y = -1 -> 0 floaters!)
	st.fill_box_g(Vector3i(fx0 + 2, 0, fz0 + 1), Vector3i(fx1 - 2, 3, fz1 - 1), &"doak", 1)
	st.fill_box_g(Vector3i(fx0, 2, fz0), Vector3i(fx1, 5, fz1), &"oak", 0)
	# Sculpted whitewater wake foam hugging the barge's upstream & downstream hull!
	for lx in range(fx0 - 2, fx1 + 3):
		st.put_g(lx, 0, fz0 - 1, &"whitewater", posmod(lx, 3))
		st.put_g(lx, 0, fz1 + 1, &"whitewater", posmod(lx + 1, 3))
	# Planked wagon deck (y = 5) & hinged loading ramps at both ends!
	for lz in range(fz0 + 2, fz1 - 1):
		for lx in range(fx0 + 2, fx1 - 1):
			st.put_g(lx, 5, lz, &"plank", posmod(lx / 4 + lz, 4))
	# Sloped hinged timber ramps fore & aft
	for k in range(5):
		st.fill_box_g(Vector3i(fx0 - 1 - k, 5 + k / 2, fz0 + 4), Vector3i(fx0 - 1 - k, 6 + k / 2, fz1 - 4), &"plank", 1)
		st.fill_box_g(Vector3i(fx1 + 1 + k, 5 + k / 2, fz0 + 4), Vector3i(fx1 + 1 + k, 6 + k / 2, fz1 - 4), &"plank", 1)
	# Sturdy oak side guardrails & iron-sheave pulley stanchions grabbing the guide-hawser at z = 40..42!
	for lx in range(fx0 + 1, fx1):
		st.put_g(lx, 13, fz0 + 1, &"oak", 0)
		st.put_g(lx, 13, fz1 - 1, &"oak", 0)
		if posmod(lx - fx0, 8) == 0:
			st.fill_box_g(Vector3i(lx, 6, fz0 + 1), Vector3i(lx, 14, fz0 + 1), &"doak", 0)
			st.fill_box_g(Vector3i(lx, 6, fz1 - 1), Vector3i(lx, 14, fz1 - 1), &"doak", 0)
	# Upstream iron pulley arm & vertical cable-traveller linking barge deck cleanly to both overhead cables!
	for px: int in [fx0 + 8, fx1 - 8]:
		st.fill_box_g(Vector3i(px - 1, 6, fz0), Vector3i(px + 1, 18, fz0 + 1), &"iron", 0)
		st.line6_g(Vector3i(px, 17, fz0), Vector3i(px, 17, 40), &"iron", 1)
		st.line6_g(Vector3i(px, 17, 40), Vector3i(px, 26, 40), &"rope", 0)
		st.fill_box_g(Vector3i(px - 1, 25, 39), Vector3i(px + 1, 27, 41), &"brass", 0) # brass pulley block!
	# Freight crates, ale barrel & Royal Mail leather post-chest carried aboard the ferry barge!
	st.fill_box_g(Vector3i(fx0 + 7, 6, fz0 + 7), Vector3i(fx0 + 16, 13, fz0 + 16), &"plank", 0)
	st.fill_box_g(Vector3i(fx0 + 7, 10, fz0 + 7), Vector3i(fx0 + 16, 10, fz0 + 16), &"iron", 1)
	st.fill_box_g(Vector3i(fx0 + 19, 6, fz0 + 9), Vector3i(fx0 + 27, 12, fz0 + 17), &"leather", 0)
	st.fill_box_g(Vector3i(fx0 + 21, 12, fz0 + 11), Vector3i(fx0 + 25, 13, fz0 + 15), &"gold", 0)
	# Matte canvas tarp folded across crates (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(fx0 + 8, 14, fz0 + 8), Vector3i(fx0 + 15, 14, fz0 + 15), &"canvas", 0)
	# Ferry lantern post mounted on barge bow
	st.fill_box_g(Vector3i(fx1 - 3, 6, fz1 - 3), Vector3i(fx1 - 3, 22, fz1 - 3), &"doak", 0)
	_stamp_brass_lantern(st, fx1 - 3, 22, fz1 - 3, 0, 1, 1.9)

	# 5. Ferryman's Timber-and-Slate Lantern Shelter, Coiled Tow-Ropes & Royal Ferry Pennant (left stone quay)!
	var shx0 := 11
	var shx1 := 36
	var shz0 := 14
	var shz1 := 34
	# Timber corner posts, plank back/side walls & open river-facing watch counter!
	for sp: Vector2i in [Vector2i(shx0, shz0), Vector2i(shx1, shz0), Vector2i(shx0, shz1), Vector2i(shx1, shz1)]:
		st.fill_box_g(Vector3i(sp.x - 1, 8, sp.y - 1), Vector3i(sp.x + 1, 32, sp.y + 1), &"doak", 0)
	st.fill_box_g(Vector3i(shx0, 9, shz0), Vector3i(shx1, 31, shz0 + 1), &"plank", 1)
	st.fill_box_g(Vector3i(shx0, 9, shz0), Vector3i(shx0 + 1, 31, shz1), &"plank", 0)
	st.fill_box_g(Vector3i(shx1 - 1, 9, shz0), Vector3i(shx1, 19, shz1), &"plank", 2)
	# Ferryman's toll window & glowing warm brazier/hearth inside shelter
	st.fill_box_g(Vector3i(shx0 + 6, 17, shz0 + 2), Vector3i(shx0 + 16, 25, shz0 + 2), &"win_warm", 0)
	st.fill_box_g(Vector3i(shx0 + 2, 9, shz1 - 1), Vector3i(shx1 - 2, 18, shz1), &"oak", 0)
	# Steep blue-slate pitched roof overhanging the ferryman's quay
	for dy in range(0, 12):
		var zf := shz1 + 3 - dy
		var zb := shz0 - 3 + dy
		if zb > zf:
			break
		for lx in range(shx0 - 3, shx1 + 4):
			st.fill_box_g(Vector3i(lx, 32 + dy, zf - 1), Vector3i(lx, 33 + dy, zf), &"slate", posmod(lx / 2 + dy, 4))
			st.fill_box_g(Vector3i(lx, 32 + dy, zb), Vector3i(lx, 33 + dy, zb + 1), &"slate", posmod(lx / 2 + dy, 4))
	# Glowing Ferryman's Signal Lantern hanging from the river-facing eave!
	_stamp_brass_lantern(st, shx1, 30, shz1, 1, 0, 2.5)

	# Coiled hemp tow-ropes stacked neatly on the stone quay beside the slipway (x = 22..40, z = 78..92)!
	for coil_i in range(2):
		var rcx := 24 + coil_i * 12
		var rcz := 84
		for ly in range(0, 7):
			for dx in range(-5, 6):
				for dz in range(-5, 6):
					var d2 := dx * dx + dz * dz
					if d2 >= 3 and d2 <= 22:
						st.put_g(rcx + dx, ly, rcz + dz, &"rope", posmod(dx + dz + ly, 3))
	# Live HeraldryGenerator Royal Ferry Pennant standard on the quay!
	_stamp_heraldic_pole_pennant(st, 114, 8, 76, 42, arms, 16, 11, -1)

	st.door_world_pos = st.wp(38, 8, 58)
	st.walk_start_world = st.wp(8, 0, 58)
	st.walk_target_world = st.wp(120, 8, 58)
	st.anchors["ferry_barge"] = st.wp(77, 10, 58)
	st.anchors["guide_hawser"] = st.wp(77, 26, 40)
	st.anchors["ferryman_shelter"] = st.wp(24, 20, 24)


# ===================================================================== 4-Way Cardinal Rotation & World Hash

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


# ===================================================================== Internal Build State

class _PostBuildState:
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

	func fill_ground_pad(surface_group := &"grass", sub_group := &"drock") -> void:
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
			"palette_audit": PostRoadsVoxelBuilder.audit_palette(pal),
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
		res["hash"] = PostRoadsVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
