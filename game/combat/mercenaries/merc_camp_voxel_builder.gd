class_name MercCampVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Mercenary Company Encampments,
## Banner Pavilions, Armoury Racks, Baggage Wains & Field Hospitals (`game/combat/mercenaries/`).
##
## Exact 4 authentic medieval military camp dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `free_company_command_pavilion` — Striped commander's tent with open front war-room,
##                                        war-map strategy table, wax markers, glowing iron brazier,
##                                        & live `HeraldryGenerator` Free-Company war standard.
##   2. `pike_and_pavise_armoury_rack`  — Heavy timber A-frame weapons rack lined with tall steel
##                                        pikes & pennons, crossbows, heraldic painted pavise shields
##                                        & armourer's whetstone grindwheel bench.
##   3. `supply_baggage_wain`           — Heavy canvas-covered military ration wain with spoked
##                                        iron-tyred wheels, grain barrels, arrow quivers, banded
##                                        iron pay-chest brimming with coin & spare wagon wheel.
##   4. `siege_field_hospital_tent`     — White-and-crimson surgeon's pavilion with timber field cots,
##                                        herbal bandage & draught chest, boiling water cauldron over
##                                        stone firepit & twin iron-bracketed lantern posts.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~148)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Free-Company war banners & pavises
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"free_company_command_pavilion",
	&"pike_and_pavise_armoury_rack",
	&"supply_baggage_wain",
	&"siege_field_hospital_tent",
]

const LOT_SIZES := {
	&"free_company_command_pavilion": Vector3i(124, 88, 116),
	&"pike_and_pavise_armoury_rack":  Vector3i(116, 82, 104),
	&"supply_baggage_wain":           Vector3i(120, 76, 100),
	&"siege_field_hospital_tent":     Vector3i(124, 84, 112),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.36, 0.74, 0.56)

const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"crimson_cloth",
	&"burlap",
	&"blanket",
	&"parchment",
	&"bandage",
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

## Curated military camp palette (~148 entries, strictly < 255; lit -> shadowed ordering).
const _CAMP_PALETTE_GROUPS := [
	# Camp ground, mud, stone & masonry (33)
	[&"grass",        ["#52732d", "#456325", "#5f8236", "#39521f"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",         ["#6b4e32", "#5c422a", "#785a3b", "#4c3622"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"mud",          ["#4a3b2c", "#3e3124", "#574635"],            0.0, false, VoxelPalette.Surface.MUD],
	[&"path",         ["#8b7454", "#7b6548", "#998261"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"cobble",       ["#7c766c", "#6c675e", "#5c5750", "#8c867b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"stone",        ["#868076", "#746e66", "#625d56", "#969086"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",       ["#54504a", "#44403b", "#645f58"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",       ["#a0988a", "#8e8679", "#7c7569"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",       ["#3c3833", "#2e2b27"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",        ["#2d2a27", "#23211e", "#383430"],            0.0, false, VoxelPalette.Surface.STONE],

	# Timber, ash shafts, leather & straw (19)
	[&"oak",          ["#6e4d30", "#5b3f26", "#48311d", "#7f5b3a"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",         ["#442e1d", "#352315", "#27190f"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",        ["#88623d", "#745232", "#987048"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_shaft",    ["#b69262", "#9e7c50", "#846640"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",      ["#6d4428", "#58351e", "#432716"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw",        ["#c8a856", "#b29244", "#9a7c36"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Martial metals: wrought iron, polished steel, brass, gold, copper (18)
	[&"iron",         ["#4a4e56", "#393c43", "#282b30", "#5d626c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",        ["#cdd5de", "#aeb8c4", "#8a94a2", "#e4ebf2"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",        ["#d9aa44", "#b88b2e", "#8d681e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",         ["#fae078", "#e5bc3a", "#be921e", "#8f6b12"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",       ["#bd6c40", "#9c5430", "#7a3e20"],            0.0, false, VoxelPalette.Surface.METAL],

	# Matte non-swaying military fabrics, tent canvas, bandages & ropes (STRICT STYLE_RULES §3.4) (27)
	[&"canvas",       ["#dfd3b8", "#cbbda0", "#b2a384"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen",        ["#f0eadb", "#dcd3bf", "#c2b8a2"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"crimson_cloth",["#9e2224", "#7c181a", "#b83234"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",       ["#a68b60", "#8e754e", "#76603e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"blanket",      ["#4f6652", "#3d5040", "#7b4032", "#3a4c6e"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",    ["#efe3c4", "#dacaa4", "#c0af88"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"bandage",      ["#f4f1e8", "#e2ddd0", "#cac4b4"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",         ["#a99162", "#8d774d"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",   ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Military map markers, whetstone, herbs, medical water & potions (20)
	[&"wax_red",      ["#c82626", "#961818"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_blue",     ["#2658b4", "#183c82"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"herb",         ["#3f6e2c", "#528638", "#2d521e"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"water",        ["#4c88a2", "#396d84", "#6eaac2"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"steam_foam",   ["#d8e6ea", "#b8ced6"],                       0.0, false, VoxelPalette.Surface.MATTE],
	[&"whetstone",    ["#94948c", "#7e7e77", "#686862"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"fletching",    ["#eae2d0", "#c4322a"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"potion",       ["#2e8a48", "#3064a8", "#9c2828"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Emissive cores ONLY (braziers, firepits & camp lanterns; NEVER cloth!) (10)
	[&"ember",        ["#ff8826", "#e04a14", "#b4240c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hot",          ["#fff094", "#ffba3e", "#ff6a18"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",         ["#ffe88e", "#ffbe4c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"pane",         ["#ffd982", "#ffeec2"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"pavilion", "command_pavilion", "command_tent", "banner_pavilion":
			return &"free_company_command_pavilion"
		"armoury", "armory", "pike_rack", "pavise_rack", "weapons_rack":
			return &"pike_and_pavise_armoury_rack"
		"wain", "baggage_wain", "supply_wain", "ration_wagon":
			return &"supply_baggage_wain"
		"hospital", "field_hospital", "hospital_tent", "surgeon_tent":
			return &"siege_field_hospital_tent"
	return &"free_company_command_pavilion"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~148),
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_camp_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"merc_camp"
	for row: Array in _CAMP_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	# Register all 7 canonical medieval heraldic cloth tinctures from HeraldryGenerator (STRICT STYLE_RULES §3.4)!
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
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
	}


static func _resolve_company_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("company_id", p_seed * 17 + 109), p_seed * 17 + 109)
	var cid := String(spec.get("culture_id", "imperial"))
	var opts := {
		"entity_kind": "free_company",
		"entity_name": String(spec.get("company_name", "The Iron Pike of Morunias")),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
	}
	if spec.has("division"):
		opts["division"] = String(spec["division"])
	if spec.has("charge"):
		opts["charge"] = String(spec["charge"])
	if spec.has("field_primary"):
		opts["field_primary"] = String(spec["field_primary"])
	if spec.has("field_secondary"):
		opts["field_secondary"] = String(spec["field_secondary"])
	if spec.has("charge_tincture"):
		opts["charge_tincture"] = String(spec["charge_tincture"])
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, opts)


## Pure deterministic planner for all 4 medieval military camp dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"free_company_command_pavilion")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 6101))), 6101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(120, 84, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_company_arms(spec, p_seed)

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
		"company_name": String(arms.get("entity_name", "Free Company")),
	}


## Builds the planned military camp diorama into `world` anchored at `origin` (NW corner, origin.y = ground level).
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
	var pal := make_camp_palette()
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
		var st := _MercBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MercBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _MercBuildState) -> void:
	match did:
		&"free_company_command_pavilion":
			_build_free_company_command_pavilion(st)
		&"pike_and_pavise_armoury_rack":
			_build_pike_and_pavise_armoury_rack(st)
		&"supply_baggage_wain":
			_build_supply_baggage_wain(st)
		&"siege_field_hospital_tent":
			_build_siege_field_hospital_tent(st)


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_gules"


# ===================================================================== 1. free_company_command_pavilion

static func _build_free_company_command_pavilion(st: _MercBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "gules")))
	var g_sec := _tincture_group(String(arms.get("charge_tincture", "or")))
	# Tent stripes alternate vivid primary heraldic colour with warm military canvas/linen!
	var stripe_a: StringName = g_pri
	var stripe_b: StringName = &"canvas"

	# 1. Grounded camp pad: meadow grass rim + beaten mud/earth pavilion floor + timber duckboards
	st.fill_ground_pad(&"grass", &"drock")
	var cx := 54
	var cz := 54
	for lz in range(3, st.lot.z - 3):
		for lx in range(3, st.lot.x - 3):
			var d := Vector2(float(lx - cx) * 0.85, float(lz - cz)).length()
			var on_walk := absi(lx - cx) <= 10 and lz >= cz + 14 and lz <= st.lot.z - 5
			var near_std := Vector2(float(lx - 98), float(lz - 70)).length() <= 16.0
			if d <= 44.0 or on_walk or near_std:
				var n := VoxelVolume.hash3(lx + seed_v, 7, lz)
				if on_walk and absi(lx - cx) <= 7 and posmod(lz, 4) != 0:
					st.put_g(lx, -1, lz, &"plank", posmod(lx + lz, 3))
				elif n < 0.25:
					st.put_g(lx, -1, lz, &"mud", posmod(lx + lz, 3))
				elif n < 0.55:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
				else:
					st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))

	# Stone hearth apron beneath the flanking iron brazier (left front of entrance)
	var brz_x := 22
	var brz_z := 84
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			if dx * dx + dz * dz <= 49:
				st.put_g(brz_x + dx, -1, brz_z + dz, &"cobble", posmod(dx + dz, 4))

	# 2. Raised timber floorboards inside the commander's pavilion (x = 24..84, z = 24..74, y = 0..1)
	var tx0 := 24
	var tx1 := 84
	var tz0 := 22
	var tz1 := 76
	st.fill_box_g(Vector3i(tx0 + 1, 0, tz0 + 1), Vector3i(tx1 - 1, 0, tz1 - 1), &"doak", 1)
	for lz in range(tz0 + 2, tz1 - 1):
		for lx in range(tx0 + 2, tx1 - 1):
			var is_plank_seam := posmod(lz, 5) == 0
			st.put_g(lx, 1, lz, &"doak" if is_plank_seam else &"plank", posmod(lx / 6 + lz, 3))
	# Woven crimson-and-gold commander's field rug centered under war-map table
	for lz in range(34, 65):
		for lx in range(35, 73):
			var on_edge := (lx <= 37 or lx >= 70 or lz <= 36 or lz >= 62)
			st.put_g(lx, 1, lz, &"her_fringe" if on_edge else g_pri, 0 if on_edge else 2)

	# 3. Structural oak corner & ridge posts (y = 0..38 corners, central ridge king-posts y = 0..64)
	var wall_h := 34
	for px: int in [tx0, tx0 + 15, tx0 + 30, tx0 + 45, tx1]:
		for pz: int in [tz0, tz1]:
			# Keep central front entrance wide open (skip center front post at tx0+30, tz1!)
			if pz == tz1 and (px == tx0 + 30 or px == tx0 + 15 or px == tx0 + 45):
				continue
			st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, wall_h, pz + 1), &"oak", 1)
			# Brass cap collar at eave
			st.fill_box_g(Vector3i(px - 1, wall_h - 1, pz - 1), Vector3i(px + 1, wall_h, pz + 1), &"brass", 1)
	for pz: int in [tz0 + 18, tz0 + 36]:
		for px: int in [tx0, tx1]:
			st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, wall_h, pz + 1), &"oak", 1)

	# Two tall inner ridge poles supporting the tent apex (z = tz0 + 10 and tz1 - 16, x = cx)
	var apex_y := 64
	for rpz: int in [tz0 + 12, tz0 + 28]:
		st.fill_box_g(Vector3i(cx - 1, 0, rpz - 1), Vector3i(cx + 1, apex_y + 4, rpz + 1), &"oak", 0)
		# Gilded finial spear/orb atop each tent peak pole!
		st.fill_box_g(Vector3i(cx - 1, apex_y + 5, rpz - 1), Vector3i(cx + 1, apex_y + 7, rpz + 1), &"gold", 1)
		st.fill_box_g(Vector3i(cx, apex_y + 8, rpz), Vector3i(cx, apex_y + 12, rpz), &"gold", 0)

	# 4. Striped Matte Non-Swaying Pavilion Tent Walls (Back, Left, Right + Tied-Back Front Curtains!)
	# Walls have 2-voxel thickness so they connect cleanly to posts and ground pad (0 floaters!).
	for ly in range(0, wall_h + 1):
		# Back wall (z = tz0..tz0+1)
		for lx in range(tx0, tx1 + 1):
			var band := posmod((lx - tx0) / 6, 2)
			var grp: StringName = stripe_a if band == 0 else stripe_b
			var sh := 0 if (posmod(lx, 6) >= 1 and posmod(lx, 6) <= 4) else 2
			if ly == 0 or ly == 1:
				grp = &"leather"
				sh = 1
			elif ly >= wall_h - 3:
				grp = &"her_fringe" if (ly == wall_h - 3 and posmod(lx, 3) != 0) else g_pri
				sh = 0
			st.put_g(lx, ly, tz0, grp, sh)
			st.put_g(lx, ly, tz0 + 1, grp, mini(2, sh + 1))

		# Left & Right side walls (x = tx0..tx0+1, x = tx1-1..tx1)
		for lz in range(tz0, tz1 + 1):
			var band := posmod((lz - tz0) / 6, 2)
			var grp: StringName = stripe_a if band == 0 else stripe_b
			var sh := 0 if (posmod(lz, 6) >= 1 and posmod(lz, 6) <= 4) else 2
			if ly == 0 or ly == 1:
				grp = &"leather"
				sh = 1
			elif ly >= wall_h - 3:
				grp = &"her_fringe" if (ly == wall_h - 3 and posmod(lz, 3) != 0) else g_pri
				sh = 0
			st.put_g(tx0, ly, lz, grp, sh)
			st.put_g(tx0 + 1, ly, lz, grp, mini(2, sh + 1))
			st.put_g(tx1, ly, lz, grp, sh)
			st.put_g(tx1 - 1, ly, lz, grp, mini(2, sh + 1))

		# Front tied-back entrance curtains (left wing x=tx0..tx0+14, right wing x=tx1-14..tx1, sweeping gracefully inward!)
		var sweep := 0
		if ly < 24:
			sweep = clampi((24 - ly) / 3, 0, 6)
		for side: int in [-1, 1]:
			var wing_w := 13 - sweep
			for u in range(0, wing_w):
				var lx := (tx0 + u) if side == -1 else (tx1 - u)
				var is_trim := (u == wing_w - 1) or (ly >= wall_h - 3)
				var grp: StringName = &"her_fringe" if (u == wing_w - 1 and ly > 2) else (stripe_a if posmod(u / 5, 2) == 0 else stripe_b)
				if ly <= 1:
					grp = &"leather"
				st.put_g(lx, ly, tz1, grp, 0 if is_trim else 1)
				st.put_g(lx, ly, tz1 - 1, grp, 2)
		# Overhead scalloped heraldic front valance across full entrance span (ly = wall_h-5 .. wall_h)
		if ly >= wall_h - 5:
			for lx in range(tx0, tx1 + 1):
				var tooth := posmod(lx - tx0, 6)
				var min_y := wall_h - 5 if (tooth >= 1 and tooth <= 4) else wall_h - 3
				if ly >= min_y:
					var grp: StringName = &"her_fringe" if ly == min_y else (g_pri if posmod((lx - tx0) / 6, 2) == 0 else g_sec)
					st.put_g(lx, ly, tz1, grp, 0)
					st.put_g(lx, ly, tz1 - 1, grp, 2)

	# 5. Grand Striped Hipped Pavilion Roof (y = wall_h..apex_y) — strictly 6-connected overlapping layers!
	var rx_half := float(tx1 - tx0) * 0.5 + 2.0
	var rz_half := float(tz1 - tz0) * 0.5 + 2.0
	var rcx := float(tx0 + tx1) * 0.5
	var rcz := float(tz0 + tz1) * 0.5
	var roof_h := float(apex_y - wall_h)
	for ly in range(wall_h, apex_y + 2):
		var t := clampf(float(ly - wall_h) / roof_h, 0.0, 1.0)
		# Slight medieval sag/concave sweep on pavilion tent roof
		var scale := pow(1.0 - t, 0.88)
		var hx := maxf(2.0, rx_half * scale)
		var hz := maxf(2.0, rz_half * scale)
		var x_lo := floori(rcx - hx)
		var x_hi := ceili(rcx + hx)
		var z_lo := floori(rcz - hz)
		var z_hi := ceili(rcz + hz)
		for lz in range(z_lo, z_hi + 1):
			for lx in range(x_lo, x_hi + 1):
				var dx_n := absf(float(lx) - rcx) / hx
				var dz_n := absf(float(lz) - rcz) / hz
				var m := maxf(dx_n, dz_n)
				if m <= 1.0 and (m >= 0.78 or ly >= apex_y - 2):
					# Radial striped tent panels radiating cleanly from the peak!
					var ang := atan2(float(lz) - rcz, float(lx) - rcx)
					var sector := posmod(floori((ang + PI) * 8.0 / TAU), 2)
					var grp: StringName = stripe_a if sector == 0 else stripe_b
					var sh := 0 if (ly > wall_h + 14) else 1
					if ly == wall_h or ly == wall_h + 1:
						grp = &"her_fringe" if posmod(lx + lz, 4) < 2 else g_pri
						sh = 0
					elif ly >= apex_y - 1:
						grp = &"gold"
						sh = 1
					st.put_g(lx, ly, lz, grp, sh)
					# Ensure downward 6-connectivity on every stepped slope voxel!
					if ly > wall_h:
						st.put_g(lx, ly - 1, lz, grp, mini(2, sh + 1))

	# 6. Taut Guy Ropes staked firmly to wooden camp pegs on the ground!
	var guy_anchors := [
		[Vector3i(tx0, wall_h - 1, tz0 + 2), Vector3i(tx0 - 11, 0, tz0 - 8)],
		[Vector3i(tx0, wall_h - 1, tz0 + 28), Vector3i(tx0 - 13, 0, tz0 + 28)],
		[Vector3i(tx0, wall_h - 1, tz1 - 2), Vector3i(tx0 - 11, 0, tz1 + 8)],
		[Vector3i(tx1, wall_h - 1, tz0 + 2), Vector3i(tx1 + 11, 0, tz0 - 8)],
		[Vector3i(tx1, wall_h - 1, tz0 + 28), Vector3i(tx1 + 13, 0, tz0 + 28)],
		[Vector3i(tx1, wall_h - 1, tz1 - 2), Vector3i(tx1 + 11, 0, tz1 + 8)],
	]
	for pair: Array in guy_anchors:
		var top_p: Vector3i = pair[0]
		var peg_p: Vector3i = pair[1]
		st.fill_box_g(peg_p, peg_p + Vector3i(1, 4, 1), &"doak", 0)
		st.put_g(peg_p.x, 5, peg_p.z, &"iron", 0)
		st.line6_g(peg_p + Vector3i(0, 3, 0), top_p, &"rope", 0)

	# 7. Interior War-Map Strategy Table with Parchment Campaign Map, Wax Army Markers & Stools!
	var mt_x0 := 39
	var mt_x1 := 69
	var mt_z0 := 42
	var mt_z1 := 60
	var mt_y := 12
	# Heavy trestle legs + lower stretcher beam
	for lx: int in [mt_x0 + 3, mt_x1 - 3]:
		st.fill_box_g(Vector3i(lx - 1, 1, mt_z0 + 2), Vector3i(lx + 1, mt_y - 1, mt_z0 + 4), &"doak", 0)
		st.fill_box_g(Vector3i(lx - 1, 1, mt_z1 - 4), Vector3i(lx + 1, mt_y - 1, mt_z1 - 2), &"doak", 0)
		st.fill_box_g(Vector3i(lx - 1, 4, mt_z0 + 3), Vector3i(lx + 1, 5, mt_z1 - 3), &"doak", 1)
	st.fill_box_g(Vector3i(mt_x0 + 3, 4, (mt_z0 + mt_z1) / 2 - 1), Vector3i(mt_x1 - 3, 5, (mt_z0 + mt_z1) / 2 + 1), &"oak", 1)
	# Oak table top (y = 12..13)
	st.fill_box_g(Vector3i(mt_x0, mt_y, mt_z0), Vector3i(mt_x1, mt_y + 1, mt_z1), &"oak", 0)
	# Unrolled parchment strategy map (y = 14) with river, terrain ink, wax battalion markers & brass weights!
	for lz in range(mt_z0 + 2, mt_z1 - 1):
		for lx in range(mt_x0 + 3, mt_x1 - 2):
			var on_river := absi((lx - 53) - (lz - 51) / 2) <= 1
			var on_road := absi(lz - 51) == 0 and lx >= mt_x0 + 5 and lx <= mt_x1 - 5
			if on_river:
				st.put_g(lx, mt_y + 2, lz, &"water", 0)
			elif on_road:
				st.put_g(lx, mt_y + 2, lz, &"doak", 2)
			else:
				st.put_g(lx, mt_y + 2, lz, &"parchment", posmod(lx + lz, 2))
	# Brass corner scroll weights
	for wx: int in [mt_x0 + 3, mt_x1 - 3]:
		for wz: int in [mt_z0 + 2, mt_z1 - 2]:
			st.put_g(wx, mt_y + 3, wz, &"brass", 0)
	# Red & Blue carved wax tactical battalion markers standing on the map!
	for mp: Array in [[45, 47, &"wax_red"], [48, 52, &"wax_red"], [44, 55, &"wax_red"],
					  [60, 46, &"wax_blue"], [62, 53, &"wax_blue"], [58, 56, &"wax_blue"]]:
		st.fill_box_g(Vector3i(int(mp[0]), mt_y + 3, int(mp[1])), Vector3i(int(mp[0]) + 1, mt_y + 5, int(mp[1]) + 1), mp[2] as StringName, 0)
		st.put_g(int(mp[0]), mt_y + 6, int(mp[1]), &"gold", 1)
	# Commander's brass table lantern & iron war-chest under table
	st.fill_box_g(Vector3i(mt_x1 - 5, mt_y + 2, mt_z0 + 4), Vector3i(mt_x1 - 4, mt_y + 3, mt_z0 + 5), &"brass", 1)
	st.fill_box_g(Vector3i(mt_x1 - 5, mt_y + 4, mt_z0 + 4), Vector3i(mt_x1 - 4, mt_y + 5, mt_z0 + 5), &"lamp", 0)
	st.fill_box_g(Vector3i(mt_x1 - 5, mt_y + 6, mt_z0 + 4), Vector3i(mt_x1 - 4, mt_y + 6, mt_z0 + 5), &"brass", 0)
	st.add_light(Vector3(st.wp(mt_x1 - 4, mt_y + 7, mt_z0 + 5)), &"WARM", 1.9, 10.5)
	# Folding camp stools flanking table
	for sx: int in [32, 74]:
		st.fill_box_g(Vector3i(sx, 1, 49), Vector3i(sx + 4, 6, 53), &"oak", 2)
		st.fill_box_g(Vector3i(sx + 1, 1, 50), Vector3i(sx + 3, 5, 52), &"doak", 1)
		st.fill_box_g(Vector3i(sx, 7, 49), Vector3i(sx + 4, 7, 53), &"leather", 0)

	# 8. Glowing Forged Iron Campaign Brazier (flanking front-left entrance at brz_x, brz_z)
	# Three iron legs grounded on cobbles -> iron bowl -> blazing ember & hot core!
	for leg_off: Vector3i in [Vector3i(-3, 0, -2), Vector3i(3, 0, -2), Vector3i(0, 0, 3)]:
		st.line6_g(Vector3i(brz_x, 0, brz_z) + leg_off, Vector3i(brz_x, 12, brz_z), &"iron", 1)
		st.fill_box_g(Vector3i(brz_x, 0, brz_z) + leg_off, Vector3i(brz_x, 2, brz_z) + leg_off, &"iron", 2)
	for dy in range(11, 18):
		var br := 3 if dy < 13 else (4 if dy < 16 else 5)
		for dz in range(-br, br + 1):
			for dx in range(-br, br + 1):
				var r2 := dx * dx + dz * dz
				if r2 <= br * br:
					var is_shell := dy <= 12 or r2 >= (br - 1) * (br - 1)
					if is_shell:
						var is_slat := dy >= 14 and (posmod(dx + dz, 2) == 0)
						st.put_g(brz_x + dx, dy, brz_z + dz, &"iron" if (dy <= 13 or is_slat) else &"ember", 0)
					elif dy <= 16:
						st.put_g(brz_x + dx, dy, brz_z + dz, &"ember" if dy < 15 else &"hot", posmod(dx + dz + dy, 3))
	# Rising glowing flame tips directly backed by ember bed
	st.fill_box_g(Vector3i(brz_x - 2, 17, brz_z - 2), Vector3i(brz_x + 2, 19, brz_z + 2), &"ember", 0)
	st.fill_box_g(Vector3i(brz_x - 1, 19, brz_z - 1), Vector3i(brz_x + 1, 22, brz_z + 1), &"hot", 0)
	st.put_g(brz_x, 23, brz_z, &"hot", 1)
	st.add_light(Vector3(st.wp(brz_x, 25, brz_z)), &"FIRE", 2.5, 13.0)

	# 9. Towering Live `HeraldryGenerator` Free-Company War Standard (front-right at x=98, z=72)!
	_stamp_heraldic_war_standard(st, 98, 72, arms)

	# Anchors & navigation waypoints
	st.door_world_pos = st.wp(cx, 0, tz1 + 6)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 8)
	st.walk_target_world = st.wp(cx, 0, tz1 + 10)
	st.anchors["pavilion_center"] = st.wp(cx, 1, cz)
	st.anchors["war_map_table"] = st.wp(cx, mt_y + 2, (mt_z0 + mt_z1) / 2)
	st.anchors["brazier"] = st.wp(brz_x, 18, brz_z)
	st.anchors["war_standard"] = st.wp(98, 56, 72)


## Stamps a grounded freestanding medieval Free-Company War Standard bearing the exact
## `HeraldryGenerator` coat of arms (division, tinctures, 3D appliqué charge & gold fringe)!
static func _stamp_heraldic_war_standard(st: _MercBuildState, sx: int, sz: int, arms: Dictionary) -> void:
	# Stepped stone & timber standard socket plinth (y = 0..5)
	st.fill_box_g(Vector3i(sx - 5, 0, sz - 5), Vector3i(sx + 5, 2, sz + 5), &"dstone", 0)
	st.fill_box_g(Vector3i(sx - 3, 3, sz - 3), Vector3i(sx + 3, 5, sz + 3), &"ashlar", 0)
	# Heavy vertical oak & iron-banded standard mast (y = 5..68)
	for ly in range(5, 69):
		var is_band := (ly == 12 or ly == 26 or ly == 42 or ly == 58 or ly == 59)
		var g: StringName = &"iron" if is_band else &"oak"
		st.fill_box_g(Vector3i(sx - 1, ly, sz - 1), Vector3i(sx, ly, sz), g, 0)
	# Gilded steel spearhead finial atop mast (y = 69..78)
	st.fill_box_g(Vector3i(sx - 2, 69, sz - 1), Vector3i(sx + 1, 70, sz), &"gold", 1)
	st.fill_box_g(Vector3i(sx - 1, 71, sz - 1), Vector3i(sx, 75, sz), &"gold", 0)
	st.fill_box_g(Vector3i(sx - 1, 76, sz), Vector3i(sx, 78, sz), &"steel", 3)

	# Horizontal iron & gold crossbar (y = 59..60, x = sx-13..sx+12, z = sz+1)
	var bar_y := 59
	var z_cloth := sz + 2
	# Iron arm attaching crossbar directly to front of mast (z = sz..z_cloth)
	st.fill_box_g(Vector3i(sx - 1, bar_y, sz), Vector3i(sx, bar_y + 1, z_cloth), &"iron", 0)
	for lx in range(sx - 13, sx + 13):
		st.put_g(lx, bar_y, z_cloth, &"iron", 0)
		st.put_g(lx, bar_y + 1, z_cloth, &"iron", 3)
		st.put_g(lx, bar_y, z_cloth - 1, &"iron", 2)
	for lx: int in [sx - 14, sx + 13]:
		st.fill_box_g(Vector3i(lx, bar_y - 1, z_cloth), Vector3i(lx, bar_y + 2, z_cloth), &"gold", 1)
	for lx: int in [sx - 15, sx + 14]:
		st.fill_box_g(Vector3i(lx, bar_y, z_cloth), Vector3i(lx, bar_y + 1, z_cloth), &"gold", 0)
	# Brass hanging rings attaching top hem directly to crossbar
	for off_x: int in [-10, -5, 0, 5, 10]:
		st.put_g(sx + off_x, bar_y - 1, z_cloth, &"brass", 0)
		st.put_g(sx + off_x, bar_y - 1, z_cloth - 1, &"iron", 2)

	# Banner Cloth: width = 23 voxels (u = 0..22 -> sx-11..sx+11), height = 35 voxels (ly = 23..57)
	# Uses exact `HeraldryGenerator._division_slot_at` & `sample_charge_glyph`!
	var div := String(arms.get("division", "plain")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "gules")))
	var g2 := _tincture_group(String(arms.get("field_secondary", String(arms.get("field_primary", "gules")))))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var ch := String(arms.get("charge", "lion")).to_lower()
	var b_shape := String(arms.get("banner_shape", "swallowtail")).to_lower()

	var bw := 23
	var bx0 := sx - 11
	var by_top := 57
	var by_bot := 23
	var is_ord := div in HeraldryGenerator.ORDINARY_DIVISIONS
	var ch_w := 17 if not is_ord else (10 if div == "chevron" else (15 if div == "cross" else 13))
	var ch_h := ch_w
	var ch_v0 := 5 if not is_ord else (9 if div == "chevron" else (6 if div == "cross" else 7))
	var ch_u0 := (bw - ch_w) / 2

	for ly in range(by_bot, by_top + 1):
		var v := by_top - ly
		for u in range(bw):
			var lx := bx0 + u
			var notch_dist := absi(u - 11)
			if b_shape == "swallowtail":
				var min_keep := v - 26
				if min_keep > 0 and notch_dist < min_keep:
					continue
			var pleat := 1 if (u == 4 or u == 5 or u == 17 or u == 18) else 0
			var is_bot := (ly == by_bot) or (b_shape == "swallowtail" and v >= 26 and notch_dist == v - 26)
			var is_trim := (v == 0 or u == 0 or u == bw - 1)
			var fg: StringName
			var fsh := 0
			var bsh := 2
			var proud := false

			if is_bot:
				fg = &"her_fringe"
				fsh = 1 if (u % 2 == 0) else 0
			elif is_trim:
				fg = &"her_fringe"
				fsh = 0 if (v % 2 == 0 or u == 0 or u == bw - 1) else 2
			else:
				var nx := ((u - 11) * 1000) / 10
				var ny := (v * 1000) / 27
				var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if slot == 0 else g2
				fsh = 1 if pleat == 1 else (2 if (u == 3 or u == 6 or u == 16 or u == 19 or slot == 2) else 0)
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


# ===================================================================== 2. pike_and_pavise_armoury_rack

static func _build_pike_and_pavise_armoury_rack(st: _MercBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "gules")))
	var g_sec := _tincture_group(String(arms.get("charge_tincture", "or")))

	# 1. Grounded muster-yard pad: beaten earth, timber duckboards, stone wheel-grinder pad & grass verge
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var in_yard := lx >= 10 and lx <= st.lot.x - 10 and lz >= 12 and lz <= st.lot.z - 10
			if in_yard:
				var n := VoxelVolume.hash3(lx + seed_v, 11, lz)
				if lx >= 78 and lx <= 104 and lz >= 46 and lz <= 78:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 4 + lz / 4, 4))
				elif n < 0.30:
					st.put_g(lx, -1, lz, &"mud", posmod(lx + lz, 3))
				elif n < 0.65:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
				else:
					st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))

	# 2. Heavy Timber A-Frame Armoury Rack (x = 14..74, z = 24..54, height 44)
	var rx0 := 16
	var rx1 := 72
	var rz_mid := 38
	var rack_top := 42
	# Grounded heavy oak sill beams running full length of rack
	st.fill_box_g(Vector3i(rx0 - 2, 0, rz_mid - 12), Vector3i(rx1 + 2, 2, rz_mid - 9), &"doak", 0)
	st.fill_box_g(Vector3i(rx0 - 2, 0, rz_mid + 9), Vector3i(rx1 + 2, 2, rz_mid + 12), &"doak", 0)
	# Cross-sleepers joining front & back sills
	for ax: int in [rx0, (rx0 + rx1) / 2, rx1]:
		st.fill_box_g(Vector3i(ax - 2, 0, rz_mid - 11), Vector3i(ax + 2, 2, rz_mid + 11), &"doak", 1)
		# Steep timber A-frame legs rising from sills to ridge beam (6-connected thick tubes!)
		st.tube_g(Vector3(ax, 2, rz_mid - 10), Vector3(ax, rack_top, rz_mid), 1.6, 1.4, &"oak")
		st.tube_g(Vector3(ax, 2, rz_mid + 10), Vector3(ax, rack_top, rz_mid), 1.6, 1.4, &"oak")
		# Mid-height horizontal collar tie beam
		st.fill_box_g(Vector3i(ax - 1, 20, rz_mid - 6), Vector3i(ax + 1, 22, rz_mid + 6), &"oak", 2)
		# Iron apex tie-plate
		st.fill_box_g(Vector3i(ax - 2, rack_top - 2, rz_mid - 2), Vector3i(ax + 2, rack_top + 1, rz_mid + 2), &"iron", 0)

	# Heavy longitudinal ridge beam, upper pike-rest bar & mid crossbow shelf!
	st.fill_box_g(Vector3i(rx0 - 4, rack_top - 1, rz_mid - 1), Vector3i(rx1 + 4, rack_top + 1, rz_mid + 1), &"doak", 0)
	st.fill_box_g(Vector3i(rx0 - 1, 31, rz_mid - 5), Vector3i(rx1 + 1, 33, rz_mid - 3), &"oak", 0)
	st.fill_box_g(Vector3i(rx0 - 1, 20, rz_mid + 3), Vector3i(rx1 + 1, 22, rz_mid + 8), &"plank", 0)
	st.fill_box_g(Vector3i(rx0 - 1, 13, rz_mid + 7), Vector3i(rx1 + 1, 15, rz_mid + 9), &"oak", 1)

	# Small pitched canvas rain-canopy hood over the middle crossbow shelf (matte non-swaying canvas, 6-connected to A-frame!)
	for ly in range(36, 46):
		var span := maxi(2, (46 - ly) + 1)
		for lx in range(rx0 - 3, rx1 + 4):
			var stripe := posmod((lx - rx0) / 8, 2)
			var grp: StringName = &"canvas" if stripe == 0 else g_pri
			st.put_g(lx, ly, rz_mid - span, grp, 0)
			st.put_g(lx, ly, rz_mid - span + 1, grp, 1)
			st.put_g(lx, ly, rz_mid + span, grp, 0)
			st.put_g(lx, ly, rz_mid + span - 1, grp, 1)
			if ly > 36:
				st.put_g(lx, ly - 1, rz_mid - span, grp, 2)
				st.put_g(lx, ly - 1, rz_mid + span, grp, 2)
	st.fill_box_g(Vector3i(rx0 - 3, 45, rz_mid - 2), Vector3i(rx1 + 3, 46, rz_mid + 2), &"doak", 0)

	# 3. Row of 9 Tall Steel-Tipped Medieval Pikes leaning cleanly from rear sill past upper bar (y = 2..74)!
	for pi in 9:
		var px := rx0 + 4 + pi * 6
		var bot := Vector3i(px, 1, rz_mid - 10)
		var mid := Vector3i(px, 33, rz_mid - 4)
		var top := Vector3i(px, 64 + (pi % 2) * 3, rz_mid - 1)
		st.line6_g(bot, mid, &"ash_shaft", 0)
		st.line6_g(bot + Vector3i(1, 0, 0), mid + Vector3i(1, 0, 0), &"ash_shaft", 1)
		st.line6_g(mid, top, &"ash_shaft", 0)
		st.line6_g(mid + Vector3i(1, 0, 0), top + Vector3i(1, 0, 0), &"ash_shaft", 1)
		# Steel socket & gleaming leaf-shaped pike head (y = top.y .. top.y + 10)
		st.fill_box_g(top, top + Vector3i(1, 2, 0), &"iron", 0)
		st.fill_box_g(top + Vector3i(-1, 3, 0), top + Vector3i(2, 6, 0), &"steel", 0)
		st.fill_box_g(top + Vector3i(0, 7, 0), top + Vector3i(1, 10, 0), &"steel", 3)
		# Crisp heraldic pennon streamer below every other spearhead (matte non-swaying cloth, attached directly to shaft!)
		if pi % 2 == 0:
			for dy in range(0, 5):
				var plen := 7 - dy
				for pu in range(1, plen):
					st.put_g(top.x + 1 + pu, top.y - 2 - dy, top.z, g_pri if (dy % 2 == 0) else g_sec, 0)

	# 4. Row of 4 Heavy Windlass Crossbows resting on the mid-height rack shelf (y = 23..29) + Bolt Quivers!
	for ci in 4:
		var cx := rx0 + 8 + ci * 14
		var cy := 23
		var cz := rz_mid + 6
		# Wooden tiller stock resting firmly on shelf
		st.fill_box_g(Vector3i(cx, cy, cz - 2), Vector3i(cx + 1, cy + 1, cz + 5), &"doak", 0)
		# Curved steel prod arms extending sideways
		st.line6_g(Vector3i(cx - 5, cy + 1, cz + 2), Vector3i(cx, cy + 1, cz + 4), &"steel", 1)
		st.line6_g(Vector3i(cx + 6, cy + 1, cz + 2), Vector3i(cx + 1, cy + 1, cz + 4), &"steel", 1)
		# Bowstring + iron foot stirrup at front
		st.line6_g(Vector3i(cx - 5, cy + 1, cz + 1), Vector3i(cx + 6, cy + 1, cz + 1), &"rope", 0)
		st.fill_box_g(Vector3i(cx, cy, cz + 5), Vector3i(cx + 1, cy + 2, cz + 6), &"iron", 0)
		# Brass trigger nut & loaded bolt
		st.put_g(cx, cy + 2, cz, &"brass", 0)
		st.line6_g(Vector3i(cx, cy + 2, cz), Vector3i(cx, cy + 2, cz + 5), &"ash_shaft", 0)

	# 5. Row of 4 Painted Medieval Siege Pavise Shields grounded in front of the armoury rack (z = 56..62)!
	var div := String(arms.get("division", "chevron")).to_lower()
	for si in 4:
		var px0 := rx0 + 4 + si * 14
		var pz := 56
		# Rear wooden prop leg grounding each pavise firmly to y = 0 AND to the shield back
		st.line6_g(Vector3i(px0 + 5, 0, pz - 7), Vector3i(px0 + 5, 16, pz - 1), &"oak", 1)
		st.fill_box_g(Vector3i(px0 + 4, 0, pz - 8), Vector3i(px0 + 6, 1, pz - 6), &"oak", 2)
		# Tall curved medieval pavise board (width 11, height 24, slight backward lean!)
		for py in range(0, 24):
			var z_shift := -py / 8
			for pu in range(0, 11):
				var on_rim := (pu == 0 or pu == 10 or py == 0 or py == 23)
				var is_ridge := (pu == 5)
				var grp: StringName
				var sh := 0
				if on_rim:
					grp = &"iron"
					sh = 0
				else:
					var nx := ((pu - 5) * 1000) / 4
					var ny := ((23 - py) * 1000) / 22
					var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
					grp = g_pri if slot == 0 else g_sec
					sh = 1 if is_ridge else 0
				st.put_g(px0 + pu, py, pz + z_shift, grp, sh)
				st.put_g(px0 + pu, py, pz + z_shift - 1, &"oak", 2)
				# Ensure downward 6-connectivity at lean step
				if py > 0:
					st.put_g(px0 + pu, py - 1, pz + z_shift - 1, &"oak", 2)
			# Center iron shield boss at mid-height
			if py >= 11 and py <= 13:
				st.fill_box_g(Vector3i(px0 + 4, py, pz - py / 8 + 1), Vector3i(px0 + 6, py, pz - py / 8 + 1), &"steel", 0)

	# 6. Whetstone Grindwheel Trestle, Oil Keg, Kettle-Helm Armour Stand & Lantern Post (right side, x=82..104)!
	var gx := 92
	var gz := 58
	# Timber trestle frame & wooden water trough beneath grindstone
	st.fill_box_g(Vector3i(gx - 6, 0, gz - 5), Vector3i(gx - 4, 13, gz - 3), &"oak", 1)
	st.fill_box_g(Vector3i(gx + 4, 0, gz - 5), Vector3i(gx + 6, 13, gz - 3), &"oak", 1)
	st.fill_box_g(Vector3i(gx - 6, 0, gz + 3), Vector3i(gx - 4, 13, gz + 5), &"oak", 1)
	st.fill_box_g(Vector3i(gx + 4, 0, gz + 3), Vector3i(gx + 6, 13, gz + 5), &"oak", 1)
	st.fill_box_g(Vector3i(gx - 6, 5, gz - 5), Vector3i(gx + 6, 9, gz + 5), &"doak", 0)
	st.fill_box_g(Vector3i(gx - 4, 7, gz - 3), Vector3i(gx + 4, 9, gz + 3), &"water", 0)
	# Iron axle + solid circular sandstone whetstone wheel (radius 7, centered at y=15)
	st.fill_box_g(Vector3i(gx - 8, 14, gz), Vector3i(gx + 9, 15, gz + 1), &"iron", 0)
	for dy in range(-7, 8):
		for dz in range(-7, 8):
			var r2 := dy * dy + dz * dz
			if r2 <= 49:
				for dx in range(-2, 3):
					st.put_g(gx + dx, 15 + dy, gz + dz, &"whetstone", posmod(dy + dz + dx, 3))
	# Crank handle on right end of axle
	st.fill_box_g(Vector3i(gx + 9, 15, gz), Vector3i(gx + 10, 20, gz + 1), &"iron", 1)
	st.fill_box_g(Vector3i(gx + 10, 19, gz), Vector3i(gx + 13, 20, gz + 1), &"oak", 0)

	# Armourer's stand with steel kettle-helm & breastplate (x = 92, z = 34)
	var hx := 92
	var hz := 34
	st.fill_box_g(Vector3i(hx - 3, 0, hz - 3), Vector3i(hx + 3, 1, hz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(hx - 1, 1, hz - 1), Vector3i(hx + 1, 24, hz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(hx - 6, 18, hz - 1), Vector3i(hx + 6, 19, hz + 1), &"oak", 0)
	# Steel brigandine/breastplate torso
	st.fill_box_g(Vector3i(hx - 4, 11, hz - 2), Vector3i(hx + 4, 20, hz + 2), &"steel", 1)
	st.fill_box_g(Vector3i(hx - 4, 14, hz - 2), Vector3i(hx + 4, 15, hz + 2), &"leather", 0)
	# Broad-brimmed steel kettle-helm atop post
	st.fill_box_g(Vector3i(hx - 4, 24, hz - 4), Vector3i(hx + 4, 25, hz + 4), &"steel", 0)
	st.fill_box_g(Vector3i(hx - 3, 26, hz - 3), Vector3i(hx + 3, 28, hz + 3), &"steel", 3)
	st.fill_box_g(Vector3i(hx - 2, 29, hz - 2), Vector3i(hx + 2, 29, hz + 2), &"brass", 0)

	# Camp lantern post lighting the armoury rack (x = 80, z = 76)
	_stamp_lantern_post(st, 80, 76, 32, Vector3i(-1, 0, 0))

	st.door_world_pos = st.wp(56, 0, 78)
	st.walk_start_world = st.wp(56, 0, st.lot.z - 8)
	st.walk_target_world = st.wp(56, 0, 70)
	st.anchors["armoury_rack"] = st.wp((rx0 + rx1) / 2, 22, rz_mid)
	st.anchors["grindwheel"] = st.wp(gx, 15, gz)
	st.anchors["pavise_line"] = st.wp(44, 12, 56)


# ===================================================================== 3. supply_baggage_wain

static func _build_supply_baggage_wain(st: _MercBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var g_pri := _tincture_group(String(arms.get("field_primary", "gules")))

	# 1. Grounded muddy military supply track with rutted cobble wheel paths
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(3, st.lot.z - 3):
		for lx in range(3, st.lot.x - 3):
			var on_road := lz >= 16 and lz <= 84 and lx >= 8 and lx <= st.lot.x - 8
			if on_road:
				var in_rut := absi(lz - 30) <= 3 or absi(lz - 62) <= 3
				var n := VoxelVolume.hash3(lx + seed_v, 19, lz)
				if in_rut:
					st.put_g(lx, -1, lz, &"mud", posmod(lx + lz, 3))
				elif n < 0.25:
					st.put_g(lx, -1, lz, &"cobble", posmod(lx / 3 + lz / 3, 4))
				elif n < 0.65:
					st.put_g(lx, -1, lz, &"dirt", posmod(lx + lz, 4))
				else:
					st.put_g(lx, -1, lz, &"path", posmod(lx + lz, 3))

	# 2. Heavy 4-Wheeled Military Ration Wain (oriented along X: front hitch at -X, open tailboard at +X!)
	var wx0 := 28
	var wx1 := 86
	var wz0 := 32
	var wz1 := 60
	var bed_y := 13

	# 4 large spoked iron-tyred oak wagon wheels resting firmly at y = 0!
	var wheel_r := 11
	var wheel_cy := 11
	for wx: int in [wx0 + 11, wx1 - 11]:
		_stamp_wagon_wheel_z(st, wx, wheel_cy, wz0 - 3, wheel_r)
		_stamp_wagon_wheel_z(st, wx, wheel_cy, wz1 + 3, wheel_r)
		# Heavy oak axle beam bridging left & right wheel hubs + under-bed bolsters
		st.fill_box_g(Vector3i(wx - 2, wheel_cy - 1, wz0 - 4), Vector3i(wx + 2, wheel_cy + 2, wz1 + 4), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 2, wheel_cy + 1, wz0 + 2), Vector3i(wx + 2, bed_y, wz1 - 2), &"oak", 1)

	# Hitch shafts & draft yoke extending forward (-X) resting on a timber prop leg!
	for sz: int in [wz0 + 7, wz1 - 7]:
		st.fill_box_g(Vector3i(10, bed_y - 2, sz - 1), Vector3i(wx0 + 2, bed_y, sz + 1), &"oak", 0)
	st.fill_box_g(Vector3i(13, bed_y - 2, wz0 + 4), Vector3i(16, bed_y + 1, wz1 - 4), &"doak", 0)
	# Timber drop-leg supporting front tongue solidly to y = 0!
	st.fill_box_g(Vector3i(16, 0, wz0 + 13), Vector3i(18, bed_y - 1, wz0 + 15), &"doak", 1)
	st.fill_box_g(Vector3i(15, bed_y - 2, wz0 + 6), Vector3i(19, bed_y - 1, wz1 - 6), &"oak", 1)

	# Heavy timber wagon bed, slatted side-boards & driver bench
	st.fill_box_g(Vector3i(wx0, bed_y, wz0), Vector3i(wx1, bed_y + 2, wz1), &"plank", 0)
	for lx in range(wx0, wx1 + 1):
		for ly in range(bed_y + 3, bed_y + 14):
			var is_rail := (ly == bed_y + 3 or ly == bed_y + 8 or ly == bed_y + 13)
			var is_post := posmod(lx - wx0, 10) <= 1 or lx == wx1
			var grp: StringName = &"iron" if (is_post and (ly == bed_y + 8 or ly == bed_y + 13)) else (&"doak" if is_post else &"oak")
			if is_rail or is_post or ly < bed_y + 11:
				st.put_g(lx, ly, wz0, grp, 0)
				st.put_g(lx, ly, wz0 + 1, grp, 1)
				st.put_g(lx, ly, wz1, grp, 0)
				st.put_g(lx, ly, wz1 - 1, grp, 1)
	# Front bulkhead + driver's seat
	st.fill_box_g(Vector3i(wx0, bed_y + 3, wz0), Vector3i(wx0 + 2, bed_y + 15, wz1), &"doak", 0)
	st.fill_box_g(Vector3i(wx0 - 4, bed_y + 6, wz0 + 3), Vector3i(wx0, bed_y + 8, wz1 - 3), &"plank", 1)
	# Lowered rear tailboard + heraldic livery stripe on side-board
	st.fill_box_g(Vector3i(wx1, bed_y + 2, wz0 + 1), Vector3i(wx1 + 2, bed_y + 7, wz1 - 1), &"oak", 1)
	for lx in range(wx0 + 8, wx1 - 8):
		st.put_g(lx, bed_y + 6, wz0 - 1, g_pri, 0)
		st.put_g(lx, bed_y + 6, wz1 + 1, g_pri, 0)

	# 3. Arched Matte Non-Swaying Canvas Wagon Tilt (open over rear 14 voxels so barrels & quivers gleam!)
	var tilt_x0 := wx0 + 1
	var tilt_x1 := wx1 - 14
	var arch_cy := float(bed_y + 13)
	var arch_cz := float(wz0 + wz1) * 0.5
	var arch_rz := float(wz1 - wz0) * 0.5 + 1.0
	var arch_ry := 19.0
	for lx in range(tilt_x0, tilt_x1 + 1):
		var is_hoop := posmod(lx - tilt_x0, 10) <= 1 or lx == tilt_x1
		for ang_i in range(0, 61):
			var ang := (float(ang_i) / 60.0) * PI
			var y_f := arch_cy + sin(ang) * arch_ry
			var z_f := arch_cz + cos(ang) * arch_rz
			var ly := roundi(y_f)
			var lz := roundi(z_f)
			var sh := 0 if (sin(ang) > 0.65) else (1 if sin(ang) > 0.25 else 2)
			var grp: StringName = &"canvas"
			if is_hoop and (ang_i == 0 or ang_i == 60):
				grp = &"oak"
			elif lx >= tilt_x0 + 14 and lx <= tilt_x0 + 26 and sin(ang) > 0.35 and sin(ang) < 0.78:
				# Painted heraldic company stripe along the tilt flank
				grp = g_pri
			# 2-voxel overlapping thickness for airtight 6-connectivity
			st.put_g(lx, ly, lz, grp, sh)
			st.put_g(lx, ly - 1, lz, &"oak" if is_hoop else &"canvas", 2)
			if lz > wz0:
				st.put_g(lx, ly, lz - 1, grp, mini(2, sh + 1))

	# 4. Stacked Iron-Hooped Grain Barrels, Burlap Ration Sacks & Arrow Quiver Crates inside & beside wain!
	# Barrels stowed in rear open bed (y = bed_y + 3 .. bed_y + 15)
	_stamp_barrel(st, wx1 - 9, bed_y + 3, wz0 + 8, 5, 12)
	_stamp_barrel(st, wx1 - 9, bed_y + 3, wz1 - 8, 5, 12)
	# Extra grounded grain barrels & ration sacks beside the rear tailboard
	_stamp_barrel(st, wx1 + 9, 0, wz0 + 7, 5, 13)
	_stamp_barrel(st, wx1 + 10, 0, wz0 + 19, 5, 13)
	# Plump burlap grain sacks piled beside the barrels
	st.ell_g(Vector3(wx1 + 9, 4, wz1 - 5), Vector3(5.5, 4.2, 4.5), &"burlap")
	st.ell_g(Vector3(wx1 + 11, 9, wz1 - 6), Vector3(4.5, 3.6, 3.8), &"burlap")
	st.fill_box_g(Vector3i(wx1 + 6, 0, wz1 - 9), Vector3i(wx1 + 13, 2, wz1 - 2), &"burlap", 2)

	# Munition crate bristling with steel-tipped arrow quivers (front-right of wagon bed & ground!)
	var qx := wx1 - 19
	var qz := wz1 + 12
	st.fill_box_g(Vector3i(qx - 6, 0, qz - 5), Vector3i(qx + 6, 8, qz + 5), &"plank", 0)
	st.fill_box_g(Vector3i(qx - 6, 0, qz - 5), Vector3i(qx + 6, 1, qz + 5), &"doak", 0)
	st.fill_box_g(Vector3i(qx - 6, 7, qz - 5), Vector3i(qx + 6, 8, qz + 5), &"doak", 0)
	# 3 leather quivers packed with fletched arrows rising out of the crate!
	for qi in 3:
		var qcx := qx - 4 + qi * 4
		st.fill_box_g(Vector3i(qcx - 1, 8, qz - 2), Vector3i(qcx + 1, 14, qz + 1), &"leather", 0)
		for ai in 3:
			var ax := qcx - 1 + ai
			st.fill_box_g(Vector3i(ax, 14, qz - 1), Vector3i(ax, 21, qz), &"ash_shaft", 0)
			st.put_g(ax, 22, qz - 1, &"fletching", ai % 2)
			st.put_g(ax, 22, qz, &"fletching", (ai + 1) % 2)
			st.put_g(ax, 23, qz, &"steel", 3)

	# 5. Banded Wrought-Iron Mercenary Pay-Chest brimming with gleaming gold coin (foreground right)!
	var pcx := 46
	var pcz := 76
	# Timber pallet base + heavy iron-bound war-chest (open lid showing gold coins!)
	st.fill_box_g(Vector3i(pcx - 9, 0, pcz - 6), Vector3i(pcx + 9, 1, pcz + 6), &"doak", 0)
	for ly in range(2, 12):
		for lz in range(pcz - 5, pcz + 6):
			for lx in range(pcx - 8, pcx + 9):
				var on_wall := (lx == pcx - 8 or lx == pcx + 8 or lz == pcz - 5 or lz == pcz + 5 or ly == 2)
				if on_wall:
					var is_band := (lx == pcx - 8 or lx == pcx + 8 or lx == pcx - 3 or lx == pcx + 3 or ly == 2 or ly == 11)
					st.put_g(lx, ly, lz, &"iron" if is_band else &"doak", 0 if is_band else 1)
				elif ly <= 10:
					st.put_g(lx, ly, lz, &"gold", posmod(lx + ly + lz, 4))
	# Heaped gleaming gold crown coins mounded inside open pay-chest!
	st.ell_g(Vector3(pcx, 11, pcz), Vector3(6.2, 2.6, 3.8), &"gold")
	# Brass lock-hasp on front face
	st.fill_box_g(Vector3i(pcx - 1, 7, pcz + 6), Vector3i(pcx + 1, 10, pcz + 6), &"brass", 0)
	# Hinged arched chest lid propped open at back (-Z)
	for dy in range(0, 8):
		for lx in range(pcx - 8, pcx + 9):
			var is_band := (lx == pcx - 8 or lx == pcx + 8 or lx == pcx - 3 or lx == pcx + 3)
			st.put_g(lx, 11 + dy, pcz - 5 - dy / 3, &"iron" if is_band else &"doak", 0)
			st.put_g(lx, 11 + dy, pcz - 6 - dy / 3, &"iron" if is_band else &"doak", 1)

	# 6. Spare Iron-Tyred Wagon Wheel lashed cleanly to the wagon side & Brass Wagon Lantern!
	_stamp_wagon_wheel_z(st, (wx0 + wx1) / 2, bed_y + 4, wz1 + 2, 9)
	# Iron lash-bracket connecting spare wheel cleanly to wagon side-board
	st.fill_box_g(Vector3i((wx0 + wx1) / 2 - 1, bed_y + 3, wz1), Vector3i((wx0 + wx1) / 2 + 1, bed_y + 5, wz1 + 3), &"iron", 0)

	# Driver's iron hook & warm glowing wagon lantern at front-right corner!
	st.fill_box_g(Vector3i(wx0 - 1, bed_y + 14, wz1 - 1), Vector3i(wx0, bed_y + 24, wz1), &"iron", 0)
	st.fill_box_g(Vector3i(wx0 - 4, bed_y + 23, wz1 - 1), Vector3i(wx0, bed_y + 24, wz1), &"iron", 1)
	st.fill_box_g(Vector3i(wx0 - 5, bed_y + 18, wz1 - 2), Vector3i(wx0 - 2, bed_y + 22, wz1 + 1), &"brass", 0)
	st.fill_box_g(Vector3i(wx0 - 4, bed_y + 19, wz1 - 1), Vector3i(wx0 - 3, bed_y + 21, wz1), &"lamp", 0)
	st.add_light(Vector3(st.wp(wx0 - 3, bed_y + 20, wz1 + 3)), &"WARM", 2.0, 12.0)

	st.door_world_pos = st.wp(pcx, 0, pcz + 14)
	st.walk_start_world = st.wp(pcx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(pcx, 0, pcz + 10)
	st.anchors["baggage_wain"] = st.wp((wx0 + wx1) / 2, bed_y + 8, (wz0 + wz1) / 2)
	st.anchors["pay_chest"] = st.wp(pcx, 11, pcz)
	st.anchors["quiver_crate"] = st.wp(qx, 14, qz)


# ===================================================================== 4. siege_field_hospital_tent

static func _build_siege_field_hospital_tent(st: _MercBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# 1. Grounded camp clearing: grass verge, packed earth clearing, clean boardwalk & stone firepit hearth
	st.fill_ground_pad(&"grass", &"drock")
	var cx := 58
	var cz := 46
	for lz in range(3, st.lot.z - 3):
		for lx in range(3, st.lot.x - 3):
			var d := Vector2(float(lx - cx) * 0.85, float(lz - cz)).length()
			var near_pit := Vector2(float(lx - 94), float(lz - 82)).length() <= 17.0
			var on_walk := absi(lx - cx) <= 8 and lz >= cz + 18 and lz <= st.lot.z - 5
			if d <= 44.0 or near_pit or on_walk:
				if on_walk and absi(lx - cx) <= 6 and posmod(lz, 4) != 0:
					st.put_g(lx, -1, lz, &"plank", posmod(lx + lz, 3))
				else:
					var n := VoxelVolume.hash3(lx + seed_v, 29, lz)
					st.put_g(lx, -1, lz, &"dirt" if n < 0.55 else &"path", posmod(lx + lz, 3))

	# 2. White-and-Crimson Surgeon's Hospital Pavilion (x = 20..92, z = 18..68, open front for visibility!)
	var tx0 := 20
	var tx1 := 92
	var tz0 := 18
	var tz1 := 68
	var wall_h := 30
	var ridge_y := 56

	# Timber floorboards inside the hospital ward (y = 0..1)
	st.fill_box_g(Vector3i(tx0 + 1, 0, tz0 + 1), Vector3i(tx1 - 1, 0, tz1 - 1), &"doak", 1)
	for lz in range(tz0 + 2, tz1 - 1):
		for lx in range(tx0 + 2, tx1 - 1):
			st.put_g(lx, 1, lz, &"plank" if posmod(lz, 5) != 0 else &"doak", posmod(lx / 5 + lz, 3))

	# Oak frame posts & ridgepoles
	for px: int in [tx0, (tx0 + tx1) / 2, tx1]:
		st.fill_box_g(Vector3i(px - 1, 0, tz0 - 1), Vector3i(px + 1, wall_h, tz0 + 1), &"oak", 0)
	for px: int in [tx0, tx1]:
		st.fill_box_g(Vector3i(px - 1, 0, tz1 - 1), Vector3i(px + 1, wall_h, tz1 + 1), &"oak", 0)
		st.fill_box_g(Vector3i(px - 1, 0, (tz0 + tz1) / 2 - 1), Vector3i(px + 1, wall_h, (tz0 + tz1) / 2 + 1), &"oak", 0)
	# Tall ridge king-posts at left & right gable ends
	var mid_z := (tz0 + tz1) / 2
	for px: int in [tx0, tx1]:
		st.fill_box_g(Vector3i(px - 1, 0, mid_z - 1), Vector3i(px + 1, ridge_y + 3, mid_z + 1), &"oak", 0)
		st.fill_box_g(Vector3i(px, ridge_y + 4, mid_z), Vector3i(px, ridge_y + 7, mid_z), &"brass", 0)
	st.fill_box_g(Vector3i(tx0 - 2, ridge_y - 1, mid_z - 1), Vector3i(tx1 + 2, ridge_y + 1, mid_z + 1), &"oak", 0)

	# Crisp White Linen Walls with Bold Crimson Trim & Apothecary Crosses (matte non-swaying cloth!)
	for ly in range(0, wall_h + 1):
		# Back wall (z = tz0..tz0+1)
		for lx in range(tx0, tx1 + 1):
			var grp: StringName = &"crimson_cloth" if (ly <= 2 or ly >= wall_h - 3) else &"linen"
			# Bold crimson surgeon cross centered on back wall interior/exterior
			var dx := absi(lx - (tx0 + tx1) / 2)
			var dy := absi(ly - 16)
			if (dx <= 2 and dy <= 7) or (dy <= 2 and dx <= 7):
				grp = &"crimson_cloth"
			st.put_g(lx, ly, tz0, grp, 0)
			st.put_g(lx, ly, tz0 + 1, grp, 1)
		# Left & Right side walls (with bold crimson crosses!)
		for lz in range(tz0, tz1 + 1):
			var grp: StringName = &"crimson_cloth" if (ly <= 2 or ly >= wall_h - 3) else &"linen"
			var dz := absi(lz - mid_z)
			var dy := absi(ly - 16)
			if (dz <= 2 and dy <= 7) or (dy <= 2 and dz <= 7):
				grp = &"crimson_cloth"
			st.put_g(tx0, ly, lz, grp, 0)
			st.put_g(tx0 + 1, ly, lz, grp, 1)
			st.put_g(tx1, ly, lz, grp, 0)
			st.put_g(tx1 - 1, ly, lz, grp, 1)
		# Front entrance tied-back crimson/white curtains + overhead valance
		if ly >= wall_h - 4:
			for lx in range(tx0, tx1 + 1):
				var grp: StringName = &"crimson_cloth" if ly <= wall_h - 2 else &"linen"
				st.put_g(lx, ly, tz1, grp, 0)
				st.put_g(lx, ly, tz1 - 1, grp, 1)
		for u in range(0, 7):
			var grp: StringName = &"crimson_cloth" if u == 6 else &"linen"
			st.put_g(tx0 + u, ly, tz1, grp, 0)
			st.put_g(tx0 + u, ly, tz1 - 1, grp, 1)
			st.put_g(tx1 - u, ly, tz1, grp, 0)
			st.put_g(tx1 - u, ly, tz1 - 1, grp, 1)

	# Pitched White-and-Crimson Hospital Roof (ridge along X, sloped along Z, strictly 6-connected!)
	var half_z := (tz1 - tz0) / 2 + 2
	for ly in range(wall_h, ridge_y + 1):
		var t := float(ly - wall_h) / float(ridge_y - wall_h)
		var cur_hz := maxi(1, roundi(float(half_z) * (1.0 - t)))
		for lx in range(tx0 - 2, tx1 + 3):
			# Crimson cross emblem emblazoned squarely on the front roof slope!
			var on_cross := (absi(lx - (tx0 + tx1) / 2) <= 3 and ly >= wall_h + 4 and ly <= ridge_y - 4) \
				or (absi(ly - (wall_h + ridge_y) / 2) <= 3 and absi(lx - (tx0 + tx1) / 2) <= 10)
			var is_stripe := posmod((lx - tx0) / 10, 2) == 0 and (lx < tx0 + 12 or lx > tx1 - 12)
			var grp_f: StringName = &"crimson_cloth" if (on_cross or is_stripe or ly == wall_h or ly >= ridge_y - 1) else &"linen"
			var grp_b: StringName = &"crimson_cloth" if (is_stripe or ly == wall_h or ly >= ridge_y - 1) else &"linen"
			var zf := mid_z + cur_hz
			var zb := mid_z - cur_hz
			st.put_g(lx, ly, zf, grp_f, 0)
			st.put_g(lx, ly, zf - 1, grp_f, 1)
			st.put_g(lx, ly, zb, grp_b, 0)
			st.put_g(lx, ly, zb + 1, grp_b, 1)
			# Overlap downward for guaranteed 6-connectivity
			if ly > wall_h:
				st.put_g(lx, ly - 1, zf, grp_f, 1)
				st.put_g(lx, ly - 1, zb, grp_b, 1)
			# Solid triangular gable infill on left & right ends
			if lx == tx0 or lx == tx0 + 1 or lx == tx1 or lx == tx1 - 1:
				for lz in range(zb + 1, zf):
					st.put_g(lx, ly, lz, &"linen", 1)

	# Staked guy lines at 4 tent corners
	for gp: Array in [
		[Vector3i(tx0, wall_h - 1, tz0 + 1), Vector3i(tx0 - 10, 0, tz0 - 7)],
		[Vector3i(tx0, wall_h - 1, tz1 - 1), Vector3i(tx0 - 10, 0, tz1 + 7)],
		[Vector3i(tx1, wall_h - 1, tz0 + 1), Vector3i(tx1 + 10, 0, tz0 - 7)],
		[Vector3i(tx1, wall_h - 1, tz1 - 1), Vector3i(tx1 + 10, 0, tz1 + 7)],
	]:
		var top_p: Vector3i = gp[0]
		var peg_p: Vector3i = gp[1]
		st.fill_box_g(peg_p, peg_p + Vector3i(1, 4, 1), &"doak", 0)
		st.line6_g(peg_p + Vector3i(0, 3, 0), top_p, &"rope", 0)

	# 3. Three Neat Timber Military Field Cots inside the Surgeon's Pavilion!
	for ci in 3:
		var cot_x := tx0 + 10 + ci * 18
		var cot_z0 := tz0 + 8
		var cot_z1 := tz0 + 30
		# Oak cot legs & rails (y = 1..6)
		for cx_l: int in [cot_x, cot_x + 10]:
			for cz_l: int in [cot_z0, cot_z1]:
				st.fill_box_g(Vector3i(cx_l, 1, cz_l), Vector3i(cx_l + 1, 7, cz_l + 1), &"oak", 1)
		st.fill_box_g(Vector3i(cot_x, 5, cot_z0), Vector3i(cot_x + 11, 6, cot_z1 + 1), &"doak", 0)
		# Stretched canvas cot mattress + white linen pillow + folded wool blanket!
		st.fill_box_g(Vector3i(cot_x + 1, 7, cot_z0 + 1), Vector3i(cot_x + 10, 8, cot_z1), &"canvas", 0)
		st.fill_box_g(Vector3i(cot_x + 2, 9, cot_z0 + 2), Vector3i(cot_x + 9, 10, cot_z0 + 7), &"linen", 0)
		st.fill_box_g(Vector3i(cot_x + 1, 9, cot_z0 + 11), Vector3i(cot_x + 10, 10, cot_z1), &"blanket", ci % 4)

	# 4. Surgeon's Herbal Bandage Chest & Apothecary Prep Table (right bay of pavilion, x=72..86, z=32..56)
	var ap_x0 := 72
	var ap_x1 := 85
	var ap_z0 := 34
	var ap_z1 := 56
	for lx: int in [ap_x0 + 1, ap_x1 - 2]:
		for lz: int in [ap_z0 + 1, ap_z1 - 2]:
			st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx + 1, 10, lz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(ap_x0, 11, ap_z0), Vector3i(ap_x1, 12, ap_z1), &"plank", 0)
	# Rolled white linen bandage stacks (neat rows!)
	for bi in 4:
		st.fill_box_g(Vector3i(ap_x0 + 2, 13, ap_z0 + 2 + bi * 3), Vector3i(ap_x0 + 7, 15, ap_z0 + 3 + bi * 3), &"bandage", 0)
	# Dried green silverleaf & yarrow herb bundles
	st.fill_box_g(Vector3i(ap_x0 + 9, 13, ap_z0 + 3), Vector3i(ap_x1 - 1, 15, ap_z0 + 11), &"herb", 0)
	st.put_g(ap_x0 + 10, 16, ap_z0 + 6, &"herb", 1)
	# Apothecary tonic & silverleaf draught vials (for camp_pox!)
	for vi in 3:
		st.fill_box_g(Vector3i(ap_x0 + 3 + vi * 3, 13, ap_z1 - 5), Vector3i(ap_x0 + 4 + vi * 3, 16, ap_z1 - 4), &"potion", vi)
		st.put_g(ap_x0 + 3 + vi * 3, 17, ap_z1 - 4, &"oak", 0)
	# Open herbal bandage supply chest grounded beside front-left entrance (x=28, z=80)
	var chx := 28
	var chz := 82
	st.fill_box_g(Vector3i(chx - 6, 0, chz - 4), Vector3i(chx + 6, 8, chz + 4), &"oak", 0)
	st.fill_box_g(Vector3i(chx - 5, 7, chz - 3), Vector3i(chx, 10, chz + 3), &"bandage", 0)
	st.fill_box_g(Vector3i(chx + 1, 7, chz - 3), Vector3i(chx + 5, 10, chz + 3), &"herb", 1)
	st.fill_box_g(Vector3i(chx - 6, 8, chz - 5), Vector3i(chx + 6, 14, chz - 4), &"doak", 0)
	st.fill_box_g(Vector3i(chx - 1, 10, chz - 3), Vector3i(chx + 1, 12, chz - 3), &"crimson_cloth", 0)

	# 5. Boiling Water Cauldron suspended over Stone Firepit (front-right at x=94, z=84)!
	var pit_x := 94
	var pit_z := 84
	# Fieldstone firepit ring + glowing coal bed (y = 0..5)
	for dz in range(-9, 10):
		for dx in range(-9, 10):
			var r2 := dx * dx + dz * dz
			if r2 <= 81 and r2 >= 42:
				var h := 4 + posmod(dx * 3 + dz * 5, 2)
				st.fill_box_g(Vector3i(pit_x + dx, 0, pit_z + dz), Vector3i(pit_x + dx, h, pit_z + dz), &"stone", posmod(dx + dz, 4))
			elif r2 < 42:
				st.put_g(pit_x + dx, 0, pit_z + dz, &"drock", 0)
				st.put_g(pit_x + dx, 1, pit_z + dz, &"ember", posmod(dx + dz, 3))
				if r2 <= 16:
					st.put_g(pit_x + dx, 2, pit_z + dz, &"hot", posmod(dx + dz, 3))
	# Cast-iron tripod legs straddling the firepit -> apex hook -> iron chain -> boiling cauldron!
	var apex := Vector3i(pit_x, 28, pit_z)
	for leg: Vector3i in [Vector3i(-10, 0, -7), Vector3i(10, 0, -7), Vector3i(0, 0, 11)]:
		st.line6_g(Vector3i(pit_x, 0, pit_z) + leg, apex, &"iron", 1)
		st.line6_g(Vector3i(pit_x, 0, pit_z) + leg + Vector3i(1, 0, 0), apex, &"iron", 2)
	st.fill_box_g(apex - Vector3i(1, 1, 1), apex + Vector3i(1, 1, 1), &"iron", 0)
	# Vertical iron suspension chain from apex down to cauldron bail
	st.line6_g(apex, Vector3i(pit_x, 18, pit_z), &"iron", 0)
	# Iron arched bail handle connecting chain to cauldron rim
	st.line6_g(Vector3i(pit_x - 6, 15, pit_z), Vector3i(pit_x, 19, pit_z), &"iron", 1)
	st.line6_g(Vector3i(pit_x + 6, 15, pit_z), Vector3i(pit_x, 19, pit_z), &"iron", 1)
	# Cast-iron cauldron pot (y = 7..15, radius 6) filled with simmering hot sanitized water & steam bubbles!
	for dy in range(7, 16):
		var cr := 4 if dy == 7 else (5 if dy == 8 else 6)
		for dz in range(-cr, cr + 1):
			for dx in range(-cr, cr + 1):
				var r2 := dx * dx + dz * dz
				if r2 <= cr * cr:
					var is_shell := (dy <= 8 or r2 >= (cr - 1) * (cr - 1))
					if is_shell:
						st.put_g(pit_x + dx, dy, pit_z + dz, &"iron", 2 if dy < 14 else 0)
					elif dy <= 14:
						var is_foam := (dy == 14 and r2 <= 9 and posmod(dx + dz, 2) == 0)
						st.put_g(pit_x + dx, dy, pit_z + dz, &"steam_foam" if is_foam else &"water", posmod(dx + dz, 2))
	# Grounded wooden ladle resting cleanly in the cauldron & firepit OmniLight
	st.line6_g(Vector3i(pit_x + 2, 13, pit_z + 1), Vector3i(pit_x + 7, 20, pit_z + 4), &"oak", 0)
	st.add_light(Vector3(st.wp(pit_x, 9, pit_z)), &"FIRE", 2.4, 13.0)

	# 6. Twin Tall Iron-Bracketed Camp Lantern Posts flanking the hospital entrance (x = 40 & x = 72, z = 78)!
	_stamp_lantern_post(st, 40, 78, 34, Vector3i(1, 0, 0))
	_stamp_lantern_post(st, 72, 78, 34, Vector3i(-1, 0, 0))

	# Clean drinking-water cask beside left entrance
	_stamp_barrel(st, 16, 0, 78, 4, 11)

	st.door_world_pos = st.wp(cx, 0, 82)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 0, 74)
	st.anchors["hospital_ward"] = st.wp(cx, 2, cz)
	st.anchors["cauldron"] = st.wp(pit_x, 14, pit_z)
	st.anchors["bandage_chest"] = st.wp(chx, 8, chz)


# ===================================================================== Composite Logistics Vignette (Panel 3)

## Builds a unified Military Camp Logistics Yard combining BOTH `supply_baggage_wain` and
## `siege_field_hospital_tent` side-by-side in one cohesive ground lot for Forward+ showcases!
static func build_logistics_yard_vignette(world: VoxelVolume, origin: Vector3i, arms: Dictionary = {}, p_seed: int = 6301) -> Dictionary:
	var pal := make_camp_palette()
	pal.apply_to(world)
	var lot := Vector3i(230, 84, 116)
	var wain_plan := plan_for({"diorama_id": &"supply_baggage_wain", "seed": p_seed, "arms": arms})
	var hosp_plan := plan_for({"diorama_id": &"siege_field_hospital_tent", "seed": p_seed + 19, "arms": arms})

	var res_w := build(wain_plan, world, origin + Vector3i(0, 0, 8))
	var res_h := build(hosp_plan, world, origin + Vector3i(106, 0, 2))
	var lights: Array = []
	lights.append_array(res_w.get("lights", []))
	lights.append_array(res_h.get("lights", []))

	return {
		"ok": true,
		"volume": world,
		"palette": pal,
		"lot_origin": origin,
		"lot_size": lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"lights": lights,
	}


# ===================================================================== Shared 6-Connected Prop Stamps

static func _stamp_wagon_wheel_z(st: _MercBuildState, cx: int, cy: int, cz: int, radius: int) -> void:
	# Hub
	st.fill_box_g(Vector3i(cx - 2, cy - 2, cz - 1), Vector3i(cx + 2, cy + 2, cz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 2), Vector3i(cx + 1, cy + 1, cz + 2), &"iron", 0)
	# 8 spokes (6-connected lines from hub to rim!)
	for si in 8:
		var ang := (float(si) / 8.0) * TAU
		var tx := cx + roundi(cos(ang) * float(radius - 1))
		var ty := cy + roundi(sin(ang) * float(radius - 1))
		st.line6_g(Vector3i(cx, cy, cz), Vector3i(tx, ty, cz), &"oak", 0)
	# Oak felloe & outer iron tyre rim (dense angular sweep + 6-connected bridging)
	var steps := 64
	var prev_p := Vector3i(cx + radius, cy, cz)
	for i in range(steps + 1):
		var ang := (float(i) / float(steps)) * TAU
		var px := cx + roundi(cos(ang) * float(radius))
		var py := cy + roundi(sin(ang) * float(radius))
		var ix := cx + roundi(cos(ang) * float(radius - 1))
		var iy := cy + roundi(sin(ang) * float(radius - 1))
		st.put_g(px, py, cz, &"iron", 0)
		st.put_g(px, py, cz - 1, &"iron", 1)
		st.put_g(px, py, cz + 1, &"iron", 1)
		st.put_g(ix, iy, cz, &"oak", 1)
		var cur_p := Vector3i(px, py, cz)
		if cur_p != prev_p:
			st.line6_g(prev_p, cur_p, &"iron", 0)
			prev_p = cur_p


static func _stamp_barrel(st: _MercBuildState, cx: int, y0: int, cz: int, rad: int, h: int) -> void:
	for dy in range(0, h):
		var belly := 1 if (dy >= 2 and dy <= h - 3) else 0
		var r := rad + belly
		var is_hoop := (dy == 2 or dy == h - 3)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var r2 := dx * dx + dz * dz
				if r2 <= r * r:
					var on_edge := r2 >= (r - 1) * (r - 1)
					var grp: StringName = &"iron" if (is_hoop and on_edge) else (&"oak" if (dy < h - 1) else &"plank")
					var sh := posmod(dx + dz, 3) if grp != &"iron" else 0
					st.put_g(cx + dx, y0 + dy, cz + dz, grp, sh)


static func _stamp_lantern_post(st: _MercBuildState, px: int, pz: int, h: int, arm_dir: Vector3i) -> void:
	# Grounded stone collar + oak post + iron bracket arm + hanging brass/glow lantern!
	st.fill_box_g(Vector3i(px - 2, 0, pz - 2), Vector3i(px + 2, 2, pz + 2), &"dstone", 0)
	st.fill_box_g(Vector3i(px - 1, 2, pz - 1), Vector3i(px, h, pz), &"doak", 0)
	# Projecting iron arm & diagonal knee brace
	for s in range(0, 7):
		st.put_g(px + arm_dir.x * s, h - 1, pz + arm_dir.z * s, &"iron", 0)
		st.put_g(px + arm_dir.x * s, h, pz + arm_dir.z * s, &"iron", 3)
	st.line6_g(Vector3i(px, h - 5, pz), Vector3i(px + arm_dir.x * 4, h - 1, pz + arm_dir.z * 4), &"iron", 1)
	# Hanging lantern housing & glowing core directly beneath arm tip
	var lx := px + arm_dir.x * 6
	var lz := pz + arm_dir.z * 6
	st.fill_box_g(Vector3i(lx, h - 3, lz), Vector3i(lx, h - 1, lz), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 2, h - 4, lz - 2), Vector3i(lx + 2, h - 3, lz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(lx - 1, h - 8, lz - 1), Vector3i(lx + 1, h - 5, lz + 1), &"lamp", 0)
	# 4 corner iron ribs framing the glass lantern
	for rx: int in [-2, 2]:
		for rz: int in [-2, 2]:
			st.fill_box_g(Vector3i(lx + rx, h - 9, lz + rz), Vector3i(lx + rx, h - 4, lz + rz), &"iron", 1)
	st.fill_box_g(Vector3i(lx - 2, h - 9, lz - 2), Vector3i(lx + 2, h - 9, lz + 2), &"brass", 0)
	st.add_light(Vector3(st.wp(lx, h - 6, lz)), &"WARM", 2.0, 12.5)


# ===================================================================== 4-Way Rotation & Deterministic Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(wp_v: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_v - s_origin
	return d_origin + _rot_local_pt(lp, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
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
		"arms_hash": String(res.get("arms_hash", "")),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _MercBuildState:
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
			"palette_audit": MercCampVoxelBuilder.audit_palette(pal),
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
		res["hash"] = MercCampVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
