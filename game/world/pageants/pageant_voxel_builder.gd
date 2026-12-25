class_name PageantVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Royal Midsummer Pageants, Clockwork Automata
## Floats, Black-Powder Fireworks & City Guild Carnivals natively inside `game/world/pageants/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 joyful, atmospheric medieval festival voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `gilded_clockwork_dragon_pageant_float`  — Ornate wheeled oak ceremonial pageant wagon draped
##                                                 with matte crimson-and-gold heraldic valances (§3.4),
##                                                 crowned with an articulated Crimson-and-Gold Clockwork
##                                                 Mechanical Dragon with exposed gleaming brass escapement
##                                                 gears, glowing amber ember-breath, painted azure
##                                                 cloud-flanks, musicians' steps & RoT guild banners!
##   2. `royal_fireworks_rocket_pavilion`        — Floating oak river barge supporting a miniature
##                                                 timber-and-canvas castle pyrotechnic stage over dark
##                                                 evening river water, framed with spinning golden
##                                                 Catherine Wheels, angled rocket launch racks, overhead
##                                                 6-connected emerald, gold & crimson aerial firework
##                                                 star-blooms & wet fire-watch water barrels!
##   3. `guild_mask_makers_and_automata_loft`    — Warm candle-lit theatrical guild workshop displaying
##                                                 5 painted wooden carnival masks on the wall, an exposed
##                                                 geared wooden Clockwork Automaton Knight on the central
##                                                 workbench beside brass gears & calipers, painted castle
##                                                 scenery flats & folded matte pageant banners (§3.4)!
##   4. `midsummer_bonfire_square_and_maypole`   — Cobbled twilight town plaza centered on a crackling
##                                                 Midsummer St. John's Eve Bonfire & tall spiral-painted
##                                                 Ribbon Maypole (§3.4 matte non-swaying ribbons!), spiced
##                                                 hippocras wine kiosk, glowing festival paper lanterns &
##                                                 sculpted stone town fountain!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture guild & royal pageant banners
##   - 100% deterministic (ZERO raw RNG, ZERO player singletons, ZERO var_to_bytes, ZERO to_dict/from_dict).

const ALL_DIORAMAS: Array[StringName] = [
	&"gilded_clockwork_dragon_pageant_float",
	&"royal_fireworks_rocket_pavilion",
	&"guild_mask_makers_and_automata_loft",
	&"midsummer_bonfire_square_and_maypole",
]

const LOT_SIZES := {
	&"gilded_clockwork_dragon_pageant_float": Vector3i(136, 94, 118),
	&"royal_fireworks_rocket_pavilion":       Vector3i(136, 98, 118),
	&"guild_mask_makers_and_automata_loft":   Vector3i(128, 86, 116),
	&"midsummer_bonfire_square_and_maypole":  Vector3i(136, 94, 118),
}

const GROUND_PAD_DEPTH := 10
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, valance, ribbon, awning, rope & heraldry group strictly audited against STYLE_RULES §3.4.
const CLOTH_GROUPS: Array[StringName] = [
	&"canopy_crimson",
	&"canopy_cream",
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

## Curated medieval pageant, clockwork brass, fireworks star-blooms & midsummer festival palette (~164 < 255).
const _PAGEANT_PALETTE_GROUPS := [
	# Masonry, Cobbles, Twilight River & Plaster Walls (34)
	[&"cobble",          ["#6e6a64", "#5c5954", "#807b74", "#4d4a46"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#a8a092", "#928b7e", "#7e776c", "#bcb4a6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",       ["#ded4c0", "#cabfa8", "#b6aa94", "#ece3d0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",          ["#54524e", "#43413e", "#66635e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8c8478", "#767064"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#272628", "#1d1c1e", "#323134"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"whitewash",       ["#ece4d2", "#dfd4be", "#d0c4ac"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"river_bed",       ["#16202e", "#101824", "#1d293a"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"river_night",     ["#102744", "#17365a", "#0c1d34", "#1f446e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_deep",      ["#1d6496", "#2a7ab2", "#154e78"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_glint",     ["#8ed0f2", "#bce6fc", "#5ca8d4"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Warm Workshop Oak, Dark Barge Timber, Planks, Painted Pageant Panels & Masks (42)
	[&"oak",             ["#7e5632", "#684626", "#54371d", "#94683e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#48301b", "#362212", "#26180c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#ae8250", "#986e42", "#825c34", "#c29662"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"char_wood",       ["#221c18", "#161210", "#322822"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_crimson",   ["#b62426", "#d83634", "#861618", "#e84c42"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_azure",     ["#22589c", "#3474be", "#163d70", "#4e92dc"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_sky",       ["#6aa8e2", "#8bc0ee", "#4d8ac8"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"cloud_white",     ["#f4efe4", "#e4dccb", "#ffffff"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_emerald",   ["#247444", "#36945a", "#16522e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"paint_ochre",     ["#d69c2e", "#ecb846", "#a4741a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"mask_ivory",      ["#f2ead4", "#dfd4b8", "#c8ba9a"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"terracotta",      ["#b65a34", "#cf6e44", "#8e4224"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"meadow_leaf",     ["#347832", "#469440", "#245824", "#5aac4e"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"flower_gold",     ["#f4cc38", "#ffe268", "#d4a61e"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"flower_crimson",  ["#e0343a", "#f45258", "#ad1e24"],            0.0, false, VoxelPalette.Surface.LEAF],

	# Clockwork Metals: Gleaming Brass Gears, Burnished Gold, Wrought Iron, Steel Calipers & Copper (20)
	[&"brass",           ["#e6b83e", "#ca9a26", "#a47816", "#f8d468"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fce476", "#eab832", "#c08e16", "#fff4b0"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",          ["#ca6e3c", "#e28450", "#9e5028"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",            ["#3c424c", "#2a2e36", "#505864"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#9aa6b6", "#bcc8d6", "#74808e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wine_ruby",       ["#7c1628", "#a22238", "#540c18"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Pyrotechnic Trails, Glow Cores, Aerial Emerald/Gold/Crimson Firework Blooms & Lanterns (24)
	[&"smoke_trail",     ["#8690a4", "#667084", "#a8b2c4"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"ember_glow",      ["#ff9222", "#ff4e14", "#ffbe38"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"flame_core",      ["#fff6a6", "#ffd24a", "#ffffff"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"firework_gold",   ["#ffe468", "#ffba2e", "#fff4a8"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"firework_emerald",["#36f48c", "#18c866", "#98ffd0"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"firework_crimson",["#ff3c4c", "#e61c2e", "#ff8e96"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_amber",   ["#ffe288", "#ffb644"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_ruby",    ["#ff6658", "#ff9a76"],                       0.0, true,  VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth: Valances, Maypole Ribbons, Kiosk Awning, Rope & Gold Fringe (§3.4!) (11)
	[&"canopy_crimson",  ["#a62228", "#c6343a", "#7a141a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canopy_cream",    ["#f2ead4", "#e0d4ba", "#cabca0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"hemp_rope",       ["#b49866", "#947a4e"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d8aa2e", "#f0d466", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"dragon", "dragon_float", "pageant_float", "clockwork_dragon":
			return &"gilded_clockwork_dragon_pageant_float"
		"fireworks", "rocket_pavilion", "barge", "firework_barge":
			return &"royal_fireworks_rocket_pavilion"
		"masks", "automata_loft", "guild_loft", "workshop":
			return &"guild_mask_makers_and_automata_loft"
		"bonfire", "maypole", "midsummer_square", "bonfire_square":
			return &"midsummer_bonfire_square_and_maypole"
	return &"gilded_clockwork_dragon_pageant_float"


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
static func make_pageant_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"midsummer_pageants"
	for row: Array in _PAGEANT_PALETTE_GROUPS:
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


static func _resolve_pageant_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Worshipful Guild of Goldsmiths", "culture": "imperial",   "division": "quarterly", "f1": "gules",   "f2": "or",     "charge": "crown",    "ct": "sable"},
		{"name": "Royal Master of Fireworks",      "culture": "imperial",   "division": "chevron",   "f1": "azure",   "f2": "or",     "charge": "star",     "ct": "gules"},
		{"name": "Midsummer Guild of Revels",      "culture": "hearthfolk", "division": "saltire",   "f1": "vert",    "f2": "argent", "charge": "lion",     "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("city_id", p_seed * 37 + 911 + fallback_idx * 53), p_seed * 37 + 911 + fallback_idx * 53)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "midsummer_pageant_guild",
		"entity_name": String(spec.get("city_name", df["name"])),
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


## Pure deterministic planner for all 4 medieval festival & fireworks voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"gilded_clockwork_dragon_pageant_float")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 94, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms_guild := _resolve_pageant_arms(spec, p_seed, "arms", 0)
	var arms_royal := _resolve_pageant_arms(spec, p_seed + 19, "arms_royal", 1)
	var arms_city := _resolve_pageant_arms(spec, p_seed + 41, "arms_city", 2)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms_guild,
		"arms_royal": arms_royal,
		"arms_city": arms_city,
	}


## Builds the planned festival diorama into `world` anchored at `origin` (`origin.y` = ground level).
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
	var pal := make_pageant_palette()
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
		var st := _PageantBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _PageantBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _PageantBuildState) -> void:
	match did:
		&"gilded_clockwork_dragon_pageant_float":
			_build_gilded_clockwork_dragon_pageant_float(st)
		&"royal_fireworks_rocket_pavilion":
			_build_royal_fireworks_rocket_pavilion(st)
		&"guild_mask_makers_and_automata_loft":
			_build_guild_mask_makers_and_automata_loft(st)
		&"midsummer_bonfire_square_and_maypole":
			_build_midsummer_bonfire_square_and_maypole(st)


# ==============================================================================
# Shared Heraldic, Gear, Lantern, Barrel & Star-Bloom Stamps (100% 6-Connected!)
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
			@warning_ignore("integer_division")
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 145 else 0
		"bend":
			@warning_ignore("integer_division")
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			@warning_ignore("integer_division")
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			@warning_ignore("integer_division")
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 215 or absi(ny - 470) <= 135) else 0
	return 0


static func _stamp_wall_banner(
	st: _PageantBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 22
) -> void:
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y + 1, z_wall + 1), Vector3i(cx + half_w + 2, top_y + 2, z_wall + 2), &"iron", 0)
	for bx: int in [cx - half_w, cx, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y + 1, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 1)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	_fill_banner_cloth_z(st, cx, top_y, z_wall + 2, arms, half_w, cloth_h)


static func _stamp_standard_banner(
	st: _PageantBuildState,
	cx: int,
	base_y: int,
	cz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 6,
	cloth_h: int = 20
) -> void:
	st.fill_box_g(Vector3i(cx - 1, base_y, cz - 1), Vector3i(cx + 2, base_y + 2, cz + 2), &"brass", 0)
	st.fill_box_g(Vector3i(cx, base_y, cz), Vector3i(cx + 1, base_y + pole_h, cz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(cx, base_y + pole_h + 1, cz), Vector3i(cx + 1, base_y + pole_h + 4, cz + 1), &"gold", 0)
	var top_y := base_y + pole_h - 3
	st.fill_box_g(Vector3i(cx - half_w - 2, top_y, cz + 1), Vector3i(cx + half_w + 2, top_y + 1, cz + 2), &"brass", 0)
	_fill_banner_cloth_z(st, cx, top_y - 1, cz + 2, arms, half_w, cloth_h)


static func _fill_banner_cloth_z(
	st: _PageantBuildState,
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
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 5
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	@warning_ignore("integer_division")
	var ch_u0 := (bw - ch_w) / 2
	@warning_ignore("integer_division")
	var ch_v0 := (field_h - ch_h) / 2
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, HeraldryGenerator.CHARGE_BITMAPS["crown"])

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
				var ny := (v * 1000) / maxi(1, field_h)
				var slot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if slot == 0 else g2
				sh = 1 if ((u + v) % 4 == 0) else 0
				if u >= ch_u0 and u < ch_u0 + ch_w and v >= ch_v0 and v < ch_v0 + ch_h:
					@warning_ignore("integer_division")
					var bx := ((u - ch_u0) * 24) / maxi(1, ch_w)
					@warning_ignore("integer_division")
					var by := ((v - ch_v0) * 24) / maxi(1, ch_h)
					if by >= 0 and by < bmp.size():
						var row_s := String(bmp[by])
						if bx >= 0 and bx < row_s.length() and row_s[bx] != ".":
							grp = gc
							sh = 1 if row_s[bx] == "+" else (2 if row_s[bx] == "-" else 0)
							proud = true
			st.put_g(lx, ly, z_cloth, grp, sh)
			if proud:
				st.put_g(lx, ly, z_cloth + 1, grp, sh)


## Stamps a 6-connected spoked clockwork brass cogwheel in the XY plane (thickness along Z).
static func _stamp_brass_gear_xy(
	st: _PageantBuildState,
	cx: int,
	cy: int,
	z0: int,
	z1: int,
	radius: int,
	teeth: int = 8,
	metal_grp: StringName = &"brass"
) -> void:
	var r2_out := radius * radius
	var r2_in := maxi(1, (radius - 2) * (radius - 2))
	for dz in range(z0, z1 + 1):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var d2 := dx * dx + dy * dy
				if d2 <= 4:
					st.put_g(cx + dx, cy + dy, dz, &"iron", 0)
				elif d2 >= r2_in and d2 <= r2_out:
					st.put_g(cx + dx, cy + dy, dz, metal_grp, 0 if ((dx + dy) % 2 == 0) else 3)
		# 4 cardinal + 4 diagonal 6-connected spokes from hub to rim!
		for si in range(8):
			var sang := (TAU * float(si)) / 8.0
			var sx := cx + roundi(cos(sang) * float(radius - 1))
			var sy := cy + roundi(sin(sang) * float(radius - 1))
			st.line6_g(Vector3i(cx, cy, dz), Vector3i(sx, sy, dz), metal_grp, 1)
		# Protruding square gear teeth around circumference (guaranteed 6-connected to rim!)
		for ti in range(teeth):
			var ang := (TAU * float(ti)) / float(teeth)
			var tx_in := cx + roundi(cos(ang) * float(maxi(1, radius - 1)))
			var ty_in := cy + roundi(sin(ang) * float(maxi(1, radius - 1)))
			var tx2 := cx + roundi(cos(ang) * float(radius + 1))
			var ty2 := cy + roundi(sin(ang) * float(radius + 1))
			st.line6_g(Vector3i(tx_in, ty_in, dz), Vector3i(tx2, ty2, dz), &"gold", 0)


## Stamps a grounded iron-hooped water barrel (with reflective water inside for Fire-Watch!).
static func _stamp_water_barrel(st: _PageantBuildState, cx: int, base_y: int, cz: int, h: int = 12, r: int = 5) -> void:
	for dy in range(h):
		var cr := r if (dy >= 2 and dy <= h - 3) else maxi(2, r - 1)
		var is_hoop := (dy == 2 or dy == h - 3)
		for dz in range(-cr, cr + 1):
			for dx in range(-cr, cr + 1):
				var d2 := dx * dx + dz * dz
				if d2 > cr * cr:
					continue
				if dy == 0 or d2 >= (cr - 1) * (cr - 1):
					st.put_g(cx + dx, base_y + dy, cz + dz, &"iron" if is_hoop else &"oak", 0 if is_hoop else -1)
				elif dy <= h - 2:
					st.put_g(cx + dx, base_y + dy, cz + dz, &"water_glint" if dy == h - 2 else &"water_deep", 0 if ((dx + dz) % 2 == 0) else 1)


## Stamps a 6-connected wrought-iron medieval street / plaza lantern post.
static func _stamp_lantern_post(st: _PageantBuildState, cx: int, base_y: int, cz: int, h: int = 34, arm_dx: int = 5, glow_grp: StringName = &"lantern_amber") -> void:
	st.fill_box_g(Vector3i(cx - 2, base_y, cz - 2), Vector3i(cx + 2, base_y + 3, cz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(cx - 1, base_y + 3, cz - 1), Vector3i(cx + 1, base_y + 5, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(cx, base_y + 4, cz), Vector3i(cx, base_y + h, cz), &"iron", 1)
	var sx := signi(arm_dx) if arm_dx != 0 else 1
	var ex := cx + arm_dx
	st.line6_g(Vector3i(cx, base_y + h, cz), Vector3i(ex, base_y + h, cz), &"iron", 0)
	st.line6_g(Vector3i(cx, base_y + h - 4, cz), Vector3i(cx + sx * 3, base_y + h, cz), &"iron", 1)
	# Lantern cage hanging down from arm tip
	st.fill_box_g(Vector3i(ex - 1, base_y + h - 1, cz - 1), Vector3i(ex + 1, base_y + h, cz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(ex - 1, base_y + h - 5, cz - 1), Vector3i(ex + 1, base_y + h - 2, cz + 1), glow_grp, 0)
	st.fill_box_g(Vector3i(ex - 1, base_y + h - 6, cz - 1), Vector3i(ex + 1, base_y + h - 6, cz + 1), &"iron", 0)
	st.add_light(Vector3(st.wp(ex, base_y + h - 4, cz)), &"LANTERN", 2.2, 22.0)


# ==============================================================================
# Diorama 1: Gilded Clockwork Dragon Pageant Float (`gilded_clockwork_dragon_pageant_float`)
# ==============================================================================

static func _build_gilded_clockwork_dragon_pageant_float(st: _PageantBuildState) -> void:
	var arms_g: Dictionary = st.plan["arms"]
	var arms_r: Dictionary = st.plan["arms_royal"]

	# 1. Festive Cobbled Parade Avenue + Rear Stone Curb & Festival Lanterns
	st.fill_ground_pad(&"cobble", &"drock")
	st.fill_masonry_box(Vector3i(0, 0, 0), Vector3i(135, 5, 10), &"ashlar")
	st.fill_box_g(Vector3i(0, 6, 0), Vector3i(135, 7, 11), &"limestone", 0)
	# Scattered crimson & golden festival flower petals along cobbles (grounded at y=0)
	for pi in range(28):
		var px := 8 + ((pi * 43 + 17) % 120)
		var pz := 92 + ((pi * 19 + 5) % 22)
		st.put_g(px, 0, pz, &"flower_gold" if (pi % 2 == 0) else &"flower_crimson", 0)
	_stamp_lantern_post(st, 12, 7, 6, 38, 6, &"lantern_amber")
	_stamp_lantern_post(st, 124, 7, 6, 38, -6, &"lantern_amber")

	# 2. Four Heavy Iron-Rimmed Oak Spoked Pageant Wagon Wheels (Grounded cleanly at y=0!)
	var wheel_xs := [38, 96]
	var wheel_zs := [38, 80]
	var wr := 10
	for wx: int in wheel_xs:
		# Transverse heavy oak axle beam connecting front/back wheel pairs
		st.fill_box_g(Vector3i(wx - 2, wr - 1, 36), Vector3i(wx + 2, wr + 2, 82), &"doak", 0)
		st.fill_box_g(Vector3i(wx - 1, wr + 2, 42), Vector3i(wx + 1, 17, 76), &"oak", 0)
		for wz: int in wheel_zs:
			for dy in range(-wr, wr + 1):
				for dx in range(-wr, wr + 1):
					var d2 := dx * dx + dy * dy
					if d2 <= wr * wr and d2 >= (wr - 2) * (wr - 2):
						var grp := &"iron" if d2 >= (wr - 1) * (wr - 1) else &"oak"
						st.put_g(wx + dx, wr + dy, wz, grp, 0)
						st.put_g(wx + dx, wr + dy, wz + (1 if wz > 60 else -1), grp, 1)
			# Hub & 8 radial oak spokes
			st.fill_box_g(Vector3i(wx - 2, wr - 2, wz - 1), Vector3i(wx + 2, wr + 2, wz + 2), &"brass", 0)
			for sp_dir: Vector3i in [
				Vector3i(wr - 1, 0, 0), Vector3i(-(wr - 1), 0, 0),
				Vector3i(0, wr - 1, 0), Vector3i(0, -(wr - 1), 0),
				Vector3i(6, 6, 0), Vector3i(-6, 6, 0), Vector3i(6, -6, 0), Vector3i(-6, -6, 0),
			]:
				st.line6_g(Vector3i(wx, wr, wz), Vector3i(wx + sp_dir.x, wr + sp_dir.y, wz), &"oak", 1)

	# 3. Ornate Ceremonial Oak Wagon Chassis & Gilt Deck (`x=24..110, z=40..78, y=15..24`)
	st.fill_box_g(Vector3i(24, 15, 40), Vector3i(110, 21, 78), &"oak", -1)
	st.fill_box_g(Vector3i(22, 21, 38), Vector3i(112, 23, 80), &"plank", -1)
	# Gilt carved cornice trim & corner lion-head bosses
	st.fill_box_g(Vector3i(21, 22, 37), Vector3i(113, 23, 38), &"gold", 0)
	st.fill_box_g(Vector3i(21, 22, 80), Vector3i(113, 23, 81), &"gold", 0)
	st.fill_box_g(Vector3i(21, 22, 37), Vector3i(22, 23, 81), &"gold", 0)
	st.fill_box_g(Vector3i(112, 22, 37), Vector3i(113, 23, 81), &"gold", 0)

	# 4. Matte Crimson-and-Gold Heraldic Valances Draped Around Lower Frame (STRICT §3.4 CLOTH!)
	for vx in range(24, 111):
		var pleat := 0 if (vx % 3 != 0) else 1
		var scallop_y := 8 + (1 if ((vx / 4) % 2 == 0) else 0)
		for vz: int in [38, 39, 79, 80]:
			# Keep clearance right over wheels while draping cleanly between & beside them
			if (absi(vx - 38) <= 11 or absi(vx - 96) <= 11) and vz in [38, 80]:
				continue
			for vy in range(scallop_y, 21):
				var grp: StringName = &"her_fringe" if (vy <= scallop_y + 1 or vy == 20) else (&"canopy_crimson" if pleat == 0 else &"her_gules")
				st.put_g(vx, vy, vz, grp, pleat)
	# Gold heraldic diamond medallions on the front valance center (`x=52..82, z=81`)
	for mx: int in [56, 68, 80]:
		for dy in range(-3, 4):
			var span := 3 - absi(dy)
			for dx in range(-span, span + 1):
				st.put_g(mx + dx, 15 + dy, 80, &"her_or", 0)

	# 5. Painted Azure & White Baroque Cloud-Flanks Framing the Upper Deck (`y=23..32`)
	for side_z: int in [38, 79]:
		for cx in range(36, 102):
			var h_wave := 5 + roundi(sin(float(cx - 36) * 0.28) * 2.5 + cos(float(cx - 36) * 0.55) * 1.4)
			for cy in range(23, 23 + h_wave):
				var cgrp: StringName = &"cloud_white" if (cy >= 23 + h_wave - 2) else (&"paint_sky" if cy >= 23 + h_wave - 4 else &"paint_azure")
				st.put_g(cx, cy, side_z, cgrp, 0)
				st.put_g(cx, cy, side_z + (1 if side_z == 79 else -1), cgrp, 1)

	# 6. Rear Musicians' Timber Steps, Kettle-Drum & Brass Fanfare Trumpets (`x=10..34, z=48..70`)
	for step_i in range(5):
		var sx0 := 10 + step_i * 3
		var sy_top := 3 + step_i * 4
		st.fill_box_g(Vector3i(sx0, 0, 52), Vector3i(sx0 + 3, sy_top, 66), &"oak", -1)
		st.fill_box_g(Vector3i(sx0, sy_top, 52), Vector3i(sx0 + 3, sy_top, 66), &"canopy_crimson", 0)
	# Rear balustrade & kettle-drum + brass trumpets on musicians' deck (`x=25..36, y=24..34`)
	st.fill_box_g(Vector3i(25, 24, 44), Vector3i(27, 34, 46), &"doak", 0)
	st.fill_box_g(Vector3i(25, 24, 72), Vector3i(27, 34, 74), &"doak", 0)
	# Copper kettle-drum
	st.fill_box_g(Vector3i(28, 24, 56), Vector3i(33, 29, 61), &"copper", 0)
	st.fill_box_g(Vector3i(28, 30, 56), Vector3i(33, 30, 61), &"canopy_cream", 0)
	# Long brass herald trumpets resting upright in rack
	st.line6_g(Vector3i(31, 24, 48), Vector3i(29, 36, 48), &"gold", 0)
	st.fill_box_g(Vector3i(28, 36, 47), Vector3i(30, 38, 49), &"gold", 1)
	st.line6_g(Vector3i(31, 24, 70), Vector3i(29, 36, 70), &"gold", 0)
	st.fill_box_g(Vector3i(28, 36, 69), Vector3i(30, 38, 71), &"gold", 1)

	# 7. Twin Live 100% RoT HeraldryGenerator Guild Pageant Banners at Wagon Corners!
	_stamp_standard_banner(st, 26, 24, 41, 44, arms_g, 6, 20)
	_stamp_standard_banner(st, 26, 24, 77, 44, arms_r, 6, 20)
	# Forward carved oak pulling yoke & harness shafts (grounded by rest-prop at x=126)
	st.fill_box_g(Vector3i(111, 14, 52), Vector3i(126, 16, 54), &"doak", 0)
	st.fill_box_g(Vector3i(111, 14, 64), Vector3i(126, 16, 66), &"doak", 0)
	st.fill_box_g(Vector3i(124, 0, 52), Vector3i(126, 16, 66), &"oak", 0)

	# 8. Articulated Crimson-and-Gold Clockwork Mechanical Dragon (`x=36..114, y=24..84, z=44..74`)
	# Tiered gilded oak automaton pedestal housing the crank-drive base
	st.fill_box_g(Vector3i(46, 24, 48), Vector3i(92, 29, 70), &"doak", 0)
	st.fill_box_g(Vector3i(48, 29, 50), Vector3i(90, 31, 68), &"gold", 0)

	# Heavy brass support stanchions & ribbed dragon legs gripping the gilded plinth
	for lx: int in [52, 82]:
		for lz: int in [51, 65]:
			st.fill_box_g(Vector3i(lx, 30, lz), Vector3i(lx + 5, 42, lz + 4), &"paint_crimson", 0)
			st.fill_box_g(Vector3i(lx - 1, 30, lz - 1), Vector3i(lx + 6, 33, lz + 5), &"gold", 0)
			st.fill_box_g(Vector3i(lx + 1, 36, lz + 1), Vector3i(lx + 3, 39, lz + 3), &"brass", 0)

	# Sculpted Crimson Dragon Torso with OPEN FRONT CUTAWAY exposing gleaming Brass Escapement Gears!
	# Deep dark iron interior recess (z=50..56) so gleaming brass/gold/copper gears pop with crisp contrast!
	st.fill_box_g(Vector3i(50, 37, 50), Vector3i(86, 54, 53), &"paint_crimson", 0)
	st.fill_box_g(Vector3i(52, 39, 54), Vector3i(84, 53, 56), &"drock", 0)
	st.fill_box_g(Vector3i(50, 36, 51), Vector3i(86, 40, 67), &"gold", 1)
	st.fill_box_g(Vector3i(48, 52, 51), Vector3i(88, 57, 67), &"paint_crimson", 0)
	# Front mechanical brass rib-frame surrounding the exposed gear-train window (`z=66..68`)
	st.fill_box_g(Vector3i(50, 40, 66), Vector3i(53, 53, 68), &"brass", 0)
	st.fill_box_g(Vector3i(83, 40, 66), Vector3i(86, 53, 68), &"brass", 0)
	# Dorsal golden crest spikes along spine
	for sx in range(52, 86, 5):
		st.fill_box_g(Vector3i(sx, 57, 57), Vector3i(sx + 2, 62, 61), &"gold", 0)
		st.fill_box_g(Vector3i(sx + 1, 62, 58), Vector3i(sx + 1, 64, 60), &"gold", 3)

	# EXPOSED GLEAMING BRASS ESCAPEMENT GEARS inside the dragon's open clockwork ribcage!
	_stamp_brass_gear_xy(st, 61, 46, 57, 65, 7, 10, &"brass")
	_stamp_brass_gear_xy(st, 74, 46, 58, 66, 6, 8, &"gold")
	_stamp_brass_gear_xy(st, 68, 50, 62, 67, 4, 6, &"copper")
	# Vertical iron drive shaft linking lower windlass plinth directly to main gear axle
	st.fill_box_g(Vector3i(60, 30, 58), Vector3i(62, 47, 60), &"iron", 0)
	st.fill_box_g(Vector3i(73, 30, 59), Vector3i(75, 47, 61), &"iron", 0)
	st.add_light(Vector3(st.wp(68, 46, 75)), &"DAYLIGHT", 0.55, 16.0)

	# Sinuous Sweeping Mechanical Tail (`x=32..50`) with gold joint rings & arrow tip
	var tail_pts := [
		Vector3i(50, 46, 59), Vector3i(44, 44, 59), Vector3i(38, 48, 59),
		Vector3i(34, 55, 59), Vector3i(39, 61, 59),
	]
	for ti in range(tail_pts.size() - 1):
		for oz in range(-2, 3):
			for oy in range(-2, 3):
				if oz * oz + oy * oy <= 5:
					st.line6_g(tail_pts[ti] + Vector3i(0, oy, oz), tail_pts[ti + 1] + Vector3i(0, oy, oz), &"paint_crimson", 0)
		st.fill_box_g(tail_pts[ti] - Vector3i(1, 3, 3), tail_pts[ti] + Vector3i(1, 3, 3), &"gold", 0)
	# Gilded diamond tail barb
	st.fill_box_g(Vector3i(38, 60, 56), Vector3i(43, 65, 62), &"gold", 0)

	# Sweeping Articulated Mechanical Crimson-and-Gold Bat-Wings (`y=54..86`)
	for side_dir: int in [-1, 1]:
		var z_base := 59 + side_dir * 7
		var z_mid := 59 + side_dir * 16
		var z_tip := 59 + side_dir * 24
		# Primary gilded brass wing spars
		st.line6_g(Vector3i(68, 55, z_base), Vector3i(62, 74, z_mid), &"brass", 0)
		st.line6_g(Vector3i(69, 55, z_base), Vector3i(63, 74, z_mid), &"gold", 0)
		st.line6_g(Vector3i(62, 74, z_mid), Vector3i(46, 84, z_tip), &"gold", 0)
		st.line6_g(Vector3i(62, 74, z_mid), Vector3i(54, 72, z_tip), &"brass", 0)
		st.line6_g(Vector3i(62, 74, z_mid), Vector3i(64, 65, z_tip), &"brass", 0)
		# Filled scalloped crimson wing membrane panels strictly 6-connected to the spars & adjacent slices!
		var prev_wz := z_base
		for wi in range(18):
			var t := float(wi) / 17.0
			var wx := roundi(lerpf(68.0, 48.0, t))
			var wy_top := roundi(lerpf(56.0, 83.0, t))
			var wy_bot := roundi(lerpf(53.0, 64.0, t))
			var wz := roundi(lerpf(float(z_base), float(z_tip), t))
			for wy in range(wy_bot, wy_top + 1):
				var wgrp: StringName = &"gold" if (wy == wy_top or wy == wy_bot or wi % 5 == 0) else &"paint_crimson"
				st.put_g(wx, wy, wz, wgrp, 0)
				st.put_g(wx + 1, wy, wz, wgrp, 1)
				st.put_g(wx + 2, wy, wz, wgrp, 0)
				if prev_wz != wz:
					st.put_g(wx + 1, wy, prev_wz, wgrp, 1)
			prev_wz = wz

	# Towering Arched Dragon Neck & Horned Fierce Gilded Head (`x=84..110, y=50..78`)
	var neck_pts := [
		Vector3i(84, 49, 59), Vector3i(91, 56, 59), Vector3i(95, 65, 59), Vector3i(98, 71, 59),
	]
	for ni in range(neck_pts.size() - 1):
		for oz in range(-4, 5):
			for oy in range(-3, 4):
				if oz * oz + oy * oy <= 17:
					var grp := &"gold" if oy <= -2 else &"paint_crimson"
					st.line6_g(neck_pts[ni] + Vector3i(0, oy, oz), neck_pts[ni + 1] + Vector3i(0, oy, oz), grp, 0)
		# Articulated brass collar rings
		st.fill_box_g(neck_pts[ni] - Vector3i(1, 4, 5), neck_pts[ni] + Vector3i(1, 4, 5), &"brass", 0)

	# Sculpted Dragon Head, Golden Horns, Glowing Amber Eyes & Open Articulated Jaw (`x=95..112, y=64..78`)
	st.fill_box_g(Vector3i(95, 68, 53), Vector3i(109, 76, 65), &"paint_crimson", 0)
	st.fill_box_g(Vector3i(104, 70, 55), Vector3i(113, 74, 63), &"paint_crimson", 1)
	# Gilded nostrils & fierce brow ridge
	st.fill_box_g(Vector3i(96, 75, 53), Vector3i(106, 77, 65), &"gold", 0)
	# Swept golden crown horns
	st.line6_g(Vector3i(97, 76, 54), Vector3i(88, 84, 50), &"gold", 0)
	st.line6_g(Vector3i(97, 76, 64), Vector3i(88, 84, 68), &"gold", 0)
	st.line6_g(Vector3i(98, 76, 54), Vector3i(89, 83, 50), &"brass", 0)
	st.line6_g(Vector3i(98, 76, 64), Vector3i(89, 83, 68), &"brass", 0)
	# Glowing amber eyes
	st.fill_box_g(Vector3i(103, 72, 52), Vector3i(105, 74, 53), &"flame_core", 0)
	st.fill_box_g(Vector3i(103, 72, 65), Vector3i(105, 74, 66), &"flame_core", 0)
	# Lower articulated jaw angled open (`y=62..66`) + brass jaw hinge
	st.fill_box_g(Vector3i(96, 65, 54), Vector3i(99, 69, 64), &"brass", 0)
	st.fill_box_g(Vector3i(99, 63, 55), Vector3i(111, 66, 63), &"paint_crimson", 0)
	# Ivory-gold fangs
	for fz: int in [56, 62]:
		st.fill_box_g(Vector3i(109, 68, fz), Vector3i(110, 70, fz), &"gold", 3)
		st.fill_box_g(Vector3i(108, 66, fz), Vector3i(109, 67, fz), &"gold", 3)

	# Glowing Amber Ember-Breath Plume (100% 6-connected out of dragon's mouth!)
	st.fill_box_g(Vector3i(106, 66, 57), Vector3i(116, 70, 61), &"flame_core", 0)
	for bi in range(14):
		var bx := 112 + bi
		var rad := 2 + (bi / 4)
		var by_c := 68 - (bi / 5)
		for dy in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				var d2 := dy * dy + dz * dz
				if d2 <= rad * rad:
					var bgrp: StringName = &"flame_core" if d2 <= 2 else (&"firework_gold" if (bi + dy + dz) % 3 == 0 else &"ember_glow")
					st.put_g(bx, by_c + dy, 59 + dz, bgrp, 0)
	st.add_light(Vector3(st.wp(116, 68, 59)), &"FIRE", 3.6, 26.0)

	st.door_world_pos = st.wp(68, 0, 108)
	st.walk_start_world = st.wp(68, 0, 112)
	st.walk_target_world = st.wp(68, 24, 59)
	st.anchors["dragon_gears"] = st.wp(68, 46, 62)
	st.anchors["dragon_head"] = st.wp(105, 72, 59)


# ==============================================================================
# Diorama 2: Royal Fireworks Rocket Pavilion (`royal_fireworks_rocket_pavilion`)
# ==============================================================================

static func _stamp_aerial_star_bloom(
	st: _PageantBuildState,
	launch_base: Vector3i,
	burst_ctr: Vector3i,
	bloom_grp: StringName,
	radius: int,
	spokes: Array
) -> void:
	# 1. Slender rising smoke-and-ember rocket plume connecting launch rack cleanly to burst center (0 floaters!)
	var mid := Vector3i((launch_base.x + burst_ctr.x) / 2, (launch_base.y + burst_ctr.y) / 2, (launch_base.z + burst_ctr.z) / 2)
	st.line6_g(launch_base, mid, &"smoke_trail", 0)
	st.line6_g(mid, burst_ctr, &"firework_gold", 1)
	# 2. Brilliant white-gold burst heart
	st.fill_box_g(burst_ctr - Vector3i(2, 2, 2), burst_ctr + Vector3i(2, 2, 2), &"flame_core", 0)
	# 3. Radial 6-connected star-bloom rays with shimmering glowing tips!
	for dir_v in spokes:
		var dv: Vector3 = (dir_v as Vector3).normalized()
		var tip := burst_ctr + Vector3i(roundi(dv.x * float(radius)), roundi(dv.y * float(radius)), roundi(dv.z * float(radius)))
		st.line6_g(burst_ctr, tip, bloom_grp, 0)
		# Drooping cascade tail of 2-3 voxels on outer star tips
		st.line6_g(tip, tip + Vector3i(signi(tip.x - burst_ctr.x), -2, signi(tip.z - burst_ctr.z)), bloom_grp, 2)
		st.put_g(tip.x, tip.y, tip.z, &"flame_core", 0)
	st.add_light(Vector3(st.wp(burst_ctr.x, burst_ctr.y, burst_ctr.z)), &"FIRE", 3.4, 34.0)


static func _stamp_catherine_wheel(st: _PageantBuildState, cx: int, cy: int, cz: int, r: int = 8) -> void:
	# Grounded oak mounting post from barge deck (y=12) up to wheel hub
	st.fill_box_g(Vector3i(cx - 1, 12, cz - 2), Vector3i(cx + 1, cy + 1, cz), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 1, cy - 1, cz - 1), Vector3i(cx + 1, cy + 1, cz + 2), &"brass", 0)
	# Wheel ring & golden spinning sparkler jets (100% 6-connected via line6_g!)
	var prev_pt := Vector3i(cx + r, cy, cz + 1)
	for a_i in range(1, 25):
		var ang := (TAU * float(a_i)) / 24.0
		var rx := cx + roundi(cos(ang) * float(r))
		var ry := cy + roundi(sin(ang) * float(r))
		var cur_pt := Vector3i(rx, ry, cz + 1)
		st.line6_g(prev_pt, cur_pt, &"oak" if (a_i % 3 != 0) else &"firework_gold", 0)
		prev_pt = cur_pt
		if a_i % 3 == 0:
			# Radial spoke + tangential blazing sparkler jet (6-connected!)
			st.line6_g(Vector3i(cx, cy, cz + 1), cur_pt, &"brass", 0)
			var tang_x := rx + roundi(-sin(ang) * 4.0)
			var tang_y := ry + roundi(cos(ang) * 4.0)
			st.line6_g(cur_pt, Vector3i(tang_x, tang_y, cz + 1), &"firework_gold", 0)
			st.put_g(tang_x, tang_y, cz + 1, &"flame_core", 0)
	st.add_light(Vector3(st.wp(cx, cy, cz + 4)), &"FIRE", 2.5, 22.0)


static func _build_royal_fireworks_rocket_pavilion(st: _PageantBuildState) -> void:
	var arms_r: Dictionary = st.plan["arms_royal"]
	var arms_c: Dictionary = st.plan["arms_city"]

	# 1. Dark Evening River Water Surface + Stone Embankment Quay at Rear (`z=0..14`)
	st.fill_ground_pad(&"river_night", &"river_bed")
	# Gentle glowing twilight star/firework reflections on the dark evening river water (`y=0`)
	for rz in range(18, 116):
		for rx in range(2, 134):
			var h := (rx * 31 + rz * 17) % 47
			if h == 0:
				st.put_g(rx, 0, rz, &"water_glint", 0)
			else:
				st.put_g(rx, 0, rz, &"river_night", (rx + rz) % 4)
	# Stone quay embankment along z=0..14
	st.fill_masonry_box(Vector3i(0, 0, 0), Vector3i(135, 11, 13), &"ashlar")
	st.fill_box_g(Vector3i(0, 12, 0), Vector3i(135, 13, 14), &"limestone", 0)
	_stamp_lantern_post(st, 16, 13, 8, 30, 5, &"lantern_amber")
	_stamp_lantern_post(st, 120, 13, 8, 30, -5, &"lantern_amber")

	# 2. Floating Oak River Barge Hull & Plank Deck (`x=18..118, z=28..94, y=0..13`)
	for ly in range(0, 13):
		var inset := maxi(0, (8 - ly) / 2)
		st.fill_box_g(Vector3i(18 + inset, ly, 28 + inset), Vector3i(118 - inset, ly, 94 - inset), &"doak" if ly < 9 else &"oak", -1)
	# Barge plank deck & iron gunwale rub-rail
	st.fill_box_g(Vector3i(18, 13, 28), Vector3i(118, 13, 94), &"plank", -1)
	st.fill_box_g(Vector3i(17, 13, 27), Vector3i(119, 15, 29), &"doak", 0)
	st.fill_box_g(Vector3i(17, 13, 93), Vector3i(119, 15, 95), &"doak", 0)
	st.fill_box_g(Vector3i(17, 13, 27), Vector3i(19, 15, 95), &"doak", 0)
	st.fill_box_g(Vector3i(117, 13, 27), Vector3i(119, 15, 95), &"doak", 0)
	# Corner oak river mooring piles + taut matte hemp mooring ropes (§3.4)
	for px: int in [12, 124]:
		st.fill_box_g(Vector3i(px - 2, 0, 32), Vector3i(px + 2, 22, 36), &"doak", 0)
		st.line6_g(Vector3i(px, 18, 34), Vector3i(20 if px < 68 else 116, 15, 34), &"hemp_rope", 0)
		st.fill_box_g(Vector3i(px - 2, 0, 86), Vector3i(px + 2, 22, 90), &"doak", 0)
		st.line6_g(Vector3i(px, 18, 88), Vector3i(20 if px < 68 else 116, 15, 88), &"hemp_rope", 0)

	# 3. Four Wet Fire-Watch Water Barrels & Soaked Canvas Swabs (Fire Safety Readiness!)
	_stamp_water_barrel(st, 25, 14, 36, 11, 4)
	_stamp_water_barrel(st, 111, 14, 36, 11, 4)
	_stamp_water_barrel(st, 25, 14, 86, 11, 4)
	_stamp_water_barrel(st, 111, 14, 86, 11, 4)
	# Wet canvas fire-swab poles leaning into front water barrels
	st.line6_g(Vector3i(25, 23, 86), Vector3i(31, 31, 86), &"oak", 0)
	st.fill_box_g(Vector3i(24, 22, 85), Vector3i(26, 25, 87), &"canopy_cream", 0)
	st.line6_g(Vector3i(111, 23, 86), Vector3i(105, 31, 86), &"oak", 0)
	st.fill_box_g(Vector3i(110, 22, 85), Vector3i(112, 25, 87), &"canopy_cream", 0)

	# 4. Miniature Timber-and-Canvas Pyrotechnic Castle Stage (`x=38..98, z=36..76, y=14..54`)
	# Central curtain facade & arched gateway
	st.fill_box_g(Vector3i(46, 14, 38), Vector3i(90, 38, 72), &"whitewash", -1)
	# Hollow archway opening on front face (`z=66..73`) with glowing warm hearth interior
	st.clear_box(Vector3i(61, 15, 65), Vector3i(75, 28, 73))
	st.fill_box_g(Vector3i(60, 14, 65), Vector3i(76, 14, 72), &"ashlar", 0)
	st.fill_box_g(Vector3i(65, 15, 66), Vector3i(71, 20, 68), &"lantern_amber", 0)
	# Painted azure-and-gold arch trim & battlements along wallwalk (`y=38..42`)
	st.fill_box_g(Vector3i(59, 15, 72), Vector3i(60, 29, 73), &"paint_azure", 0)
	st.fill_box_g(Vector3i(76, 15, 72), Vector3i(77, 29, 73), &"paint_azure", 0)
	st.fill_box_g(Vector3i(59, 29, 72), Vector3i(77, 30, 73), &"gold", 0)
	for cx in range(46, 91, 4):
		st.fill_box_g(Vector3i(cx, 39, 70), Vector3i(cx + 2, 42, 72), &"limestone", 0)
		st.fill_box_g(Vector3i(cx, 39, 38), Vector3i(cx + 2, 42, 40), &"limestone", 0)
	# Central Crown Mortar Pedestal rising atop castle keep (`x=63..73, y=38..46`)
	st.fill_box_g(Vector3i(63, 38, 51), Vector3i(73, 44, 61), &"paint_crimson", 0)
	st.fill_box_g(Vector3i(66, 44, 54), Vector3i(70, 48, 58), &"brass", 0)

	# Twin Tall Corner Pyrotechnic Turrets (`x=36..50` & `x=86..100`, `y=14..58`)
	for tx0: int in [36, 86]:
		var tcx := tx0 + 7
		st.fill_box_g(Vector3i(tx0, 14, 42), Vector3i(tx0 + 14, 46, 70), &"limestone", -1)
		st.fill_box_g(Vector3i(tx0 - 1, 45, 41), Vector3i(tx0 + 15, 47, 71), &"paint_crimson", 0)
		# Glowing castle embrasures
		st.fill_box_g(Vector3i(tcx - 1, 28, 70), Vector3i(tcx + 1, 34, 71), &"lantern_amber", 0)
		# Pointed painted-azure conical roof
		for ry in range(12):
			var span := maxi(0, 7 - (ry * 7) / 11)
			st.fill_box_g(Vector3i(tcx - span, 48 + ry, 56 - span), Vector3i(tcx + span, 48 + ry, 56 + span), &"paint_azure" if (ry % 2 == 0) else &"paint_sky", 0)
		st.fill_box_g(Vector3i(tcx, 60, 56), Vector3i(tcx, 63, 56), &"gold", 0)

	# Royal Fireworks Heraldry Banners (100% RoT matte cloth §3.4!)
	_stamp_wall_banner(st, 68, 37, 72, arms_r, 6, 17)
	_stamp_wall_banner(st, 43, 42, 70, arms_c, 4, 15)
	_stamp_wall_banner(st, 93, 42, 70, arms_c, 4, 15)

	# 5. Spinning Golden Catherine Wheels flanking the Castle Turrets!
	_stamp_catherine_wheel(st, 28, 34, 62, 8)
	_stamp_catherine_wheel(st, 108, 34, 62, 8)

	# 6. Angled Wooden Rocket Launch Racks loaded with Paper Rockets (`x=36..54` & `x=82..100`, `z=78..88`)
	for rx_base: int in [40, 88]:
		st.fill_box_g(Vector3i(rx_base, 14, 79), Vector3i(rx_base + 12, 16, 87), &"oak", 0)
		st.line6_g(Vector3i(rx_base + 2, 16, 83), Vector3i(rx_base + 6, 26, 83), &"doak", 0)
		st.line6_g(Vector3i(rx_base + 10, 16, 83), Vector3i(rx_base + 6, 26, 83), &"doak", 0)
		st.fill_box_g(Vector3i(rx_base + 1, 21, 82), Vector3i(rx_base + 11, 22, 84), &"iron", 0)
		for ri in range(3):
			var r_x := rx_base + 3 + ri * 3
			st.line6_g(Vector3i(r_x, 16, 83), Vector3i(r_x + (1 if rx_base > 68 else -1), 29, 82), &"oak", 0)
			st.fill_box_g(Vector3i(r_x - 1, 24, 82), Vector3i(r_x + 1, 28, 84), &"paint_crimson" if (ri % 2 == 0) else &"paint_emerald", 0)
			st.put_g(r_x, 29, 83, &"gold", 0)

	# 7. Three Dazzling Overhead Aerial Firework Star-Blooms (Emerald, Gold, Crimson — 100% 6-connected!)
	var spokes_12 := [
		Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0),
		Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0.7, 0.7, 0.2), Vector3(-0.7, 0.7, 0.2),
		Vector3(0.7, -0.5, 0.4), Vector3(-0.7, -0.5, 0.4), Vector3(0.3, 0.7, -0.6), Vector3(-0.3, 0.7, -0.6),
	]
	var spokes_16 := spokes_12 + [
		Vector3(0.8, 0.4, -0.5), Vector3(-0.8, 0.4, -0.5), Vector3(0.4, 0.8, 0.5), Vector3(-0.4, 0.8, 0.5),
	]
	# Left: Verdigris Copper-Emerald Star-Bloom
	_stamp_aerial_star_bloom(st, Vector3i(43, 62, 56), Vector3i(32, 77, 56), &"firework_emerald", 13, spokes_12)
	# Center: Grand Royal Iron-Gold Chrysanthemum Shower
	_stamp_aerial_star_bloom(st, Vector3i(68, 48, 56), Vector3i(68, 82, 56), &"firework_gold", 15, spokes_16)
	# Right: Mineral Crimson Dragon-Lance Star-Bloom
	_stamp_aerial_star_bloom(st, Vector3i(93, 62, 56), Vector3i(104, 76, 56), &"firework_crimson", 13, spokes_12)

	st.door_world_pos = st.wp(68, 14, 94)
	st.walk_start_world = st.wp(68, 14, 108)
	st.walk_target_world = st.wp(68, 14, 68)
	st.anchors["emerald_bloom"] = st.wp(32, 77, 56)
	st.anchors["gold_bloom"] = st.wp(68, 82, 56)
	st.anchors["crimson_bloom"] = st.wp(104, 76, 56)


# ==============================================================================
# Diorama 3: Guild Mask-Makers & Automata Loft (`guild_mask_makers_and_automata_loft`)
# ==============================================================================

static func _stamp_carnival_mask(st: _PageantBuildState, cx: int, cy: int, cz: int, base_grp: StringName, trim_grp: StringName, style: int) -> void:
	# Grounded peg into back wall (z=12..cz)
	st.fill_box_g(Vector3i(cx, cy, 12), Vector3i(cx, cy, cz), &"doak", 0)
	for dy in range(-5, 6):
		for dx in range(-4, 5):
			if dx * dx * 2 + dy * dy <= 34:
				st.put_g(cx + dx, cy + dy, cz, base_grp, 0 if ((dx + dy) % 3 != 0) else 1)
				if absi(dx) <= 3 and absi(dy) <= 4:
					st.put_g(cx + dx, cy + dy, cz + 1, base_grp, 0)
	# Expressive dark eye cutouts & painted brows/mouth
	st.put_g(cx - 2, cy + 1, cz + 1, &"drock", 0)
	st.put_g(cx + 2, cy + 1, cz + 1, &"drock", 0)
	st.fill_box_g(Vector3i(cx - 1, cy - 2, cz + 1), Vector3i(cx + 1, cy - 2, cz + 1), trim_grp, 0)
	if style == 0:
		# Sun-King golden rays
		for rx: int in [-5, -3, 0, 3, 5]:
			st.line6_g(Vector3i(cx + clampi(rx, -3, 3), cy + 4, cz), Vector3i(cx + rx, cy + 8, cz), &"gold", 0)
	elif style == 1:
		# Crimson Dragon-Devil horns
		st.line6_g(Vector3i(cx - 3, cy + 4, cz), Vector3i(cx - 5, cy + 9, cz + 1), &"gold", 0)
		st.line6_g(Vector3i(cx + 3, cy + 4, cz), Vector3i(cx + 5, cy + 9, cz + 1), &"gold", 0)
	elif style == 3:
		# Moon-Jester curved cap
		st.line6_g(Vector3i(cx - 3, cy + 5, cz), Vector3i(cx - 6, cy + 8, cz), trim_grp, 0)
		st.line6_g(Vector3i(cx + 3, cy + 5, cz), Vector3i(cx + 6, cy + 8, cz), trim_grp, 0)
		st.put_g(cx - 6, cy + 7, cz, &"gold", 0)
		st.put_g(cx + 6, cy + 7, cz, &"gold", 0)
	elif style == 4:
		# Green-Man leafy crown
		st.fill_box_g(Vector3i(cx - 4, cy + 4, cz), Vector3i(cx + 4, cy + 6, cz + 1), &"meadow_leaf", 0)
		st.put_g(cx, cy + 7, cz + 1, &"flower_gold", 0)


static func _build_guild_mask_makers_and_automata_loft(st: _PageantBuildState) -> void:
	var arms_g: Dictionary = st.plan["arms"]

	# 1. Warm Guildhall Timber Floor + Cutaway Half-Timbered Workshop Walls (`z=6..12`, `x=110..118`)
	st.fill_ground_pad(&"plank", &"doak")
	# Stone wainscot & whitewashed half-timbered back wall (`x=6..118, z=6..12, y=0..68`)
	st.fill_masonry_box(Vector3i(6, 0, 6), Vector3i(118, 12, 12), &"ashlar")
	st.fill_box_g(Vector3i(6, 13, 6), Vector3i(118, 66, 11), &"whitewash", -1)
	# Heavy dark oak framing posts, horizontal beam & diagonal knee-braces
	for px: int in [6, 34, 62, 90, 116]:
		st.fill_box_g(Vector3i(px, 0, 6), Vector3i(px + 3, 68, 13), &"doak", 0)
	st.fill_box_g(Vector3i(6, 32, 6), Vector3i(118, 35, 13), &"doak", 0)
	st.fill_box_g(Vector3i(6, 64, 6), Vector3i(118, 68, 14), &"doak", 0)
	# Right timber-framed workshop wall (`x=112..118, z=12..106, y=0..68`)
	st.fill_masonry_box(Vector3i(112, 0, 12), Vector3i(118, 12, 106), &"ashlar")
	st.fill_box_g(Vector3i(113, 13, 12), Vector3i(118, 66, 106), &"whitewash", -1)
	for pz: int in [38, 68, 102]:
		st.fill_box_g(Vector3i(111, 0, pz), Vector3i(118, 68, pz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(110, 64, 12), Vector3i(118, 68, 106), &"doak", 0)
	# Exposed overhead oak rafters (open front for crisp camera view!)
	for rx: int in [20, 48, 76, 104]:
		st.fill_box_g(Vector3i(rx, 66, 12), Vector3i(rx + 2, 70, 56), &"oak", 0)

	# 2. Five Painted Wooden Carnival Masks Displayed Across the Back Wall (`y=46, z=14`)!
	st.fill_box_g(Vector3i(28, 38, 12), Vector3i(104, 40, 15), &"oak", 0)
	_stamp_carnival_mask(st, 36, 48, 14, &"gold",          &"paint_crimson", 0)
	_stamp_carnival_mask(st, 51, 48, 14, &"paint_crimson", &"gold",          1)
	_stamp_carnival_mask(st, 66, 48, 14, &"mask_ivory",    &"paint_crimson", 2)
	_stamp_carnival_mask(st, 81, 48, 14, &"paint_azure",   &"gold",          3)
	_stamp_carnival_mask(st, 96, 48, 14, &"paint_emerald", &"flower_gold",   4)

	# Warm glowing wall candle-sconces flanking the mask gallery!
	for sx: int in [24, 107]:
		st.fill_box_g(Vector3i(sx - 1, 42, 12), Vector3i(sx + 1, 45, 16), &"brass", 0)
		st.fill_box_g(Vector3i(sx, 46, 14), Vector3i(sx, 50, 15), &"mask_ivory", 0)
		st.fill_box_g(Vector3i(sx, 51, 14), Vector3i(sx, 53, 15), &"flame_core", 0)
		st.add_light(Vector3(st.wp(sx, 52, 22)), &"CANDLE", 1.05, 18.0)

	# 3. Left Banner Trestle Rack with Folded Matte Pageant Banners (§3.4!) & Live Guild Banner!
	_stamp_wall_banner(st, 18, 60, 13, arms_g, 6, 22)
	st.fill_box_g(Vector3i(10, 0, 34), Vector3i(26, 24, 78), &"oak", 0)
	st.clear_box(Vector3i(13, 3, 37), Vector3i(26, 21, 75))
	st.fill_box_g(Vector3i(11, 12, 35), Vector3i(25, 13, 77), &"plank", 0)
	# Folded matte cloth pageant banner bolts stacked neatly on upper & lower shelves (§3.4 CLOTH!)
	st.fill_box_g(Vector3i(12, 14, 38), Vector3i(24, 18, 52), &"canopy_crimson", 0)
	st.fill_box_g(Vector3i(12, 18, 39), Vector3i(24, 20, 51), &"her_fringe", 0)
	st.fill_box_g(Vector3i(12, 14, 56), Vector3i(24, 18, 72), &"her_azure", 0)
	st.fill_box_g(Vector3i(12, 25, 40), Vector3i(24, 29, 56), &"her_vert", 0)
	st.fill_box_g(Vector3i(12, 25, 58), Vector3i(24, 29, 74), &"her_or", 0)
	st.fill_box_g(Vector3i(12, 30, 42), Vector3i(23, 32, 54), &"canopy_cream", 0)

	# 4. Central Master's Oak Workbench (`x=34..84, z=44..78, y=0..20`) with Clockwork Automaton Knight!
	for lx: int in [36, 80]:
		for lz: int in [46, 74]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 3, 18, lz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(36, 5, 48), Vector3i(82, 7, 75), &"oak", 0)
	st.fill_box_g(Vector3i(34, 18, 44), Vector3i(84, 21, 78), &"plank", -1)

	# Exposed Geared Wooden Clockwork Automaton Knight standing on an oak jig (`cx=58, cz=58, y=22..60`)!
	st.fill_box_g(Vector3i(49, 22, 52), Vector3i(67, 24, 65), &"doak", 0)
	# Articulated wooden & steel greaves/legs
	st.fill_box_g(Vector3i(52, 25, 56), Vector3i(56, 37, 61), &"oak", 0)
	st.fill_box_g(Vector3i(60, 25, 56), Vector3i(64, 37, 61), &"oak", 0)
	st.fill_box_g(Vector3i(52, 30, 55), Vector3i(56, 32, 62), &"brass", 0)
	st.fill_box_g(Vector3i(60, 30, 55), Vector3i(64, 32, 62), &"brass", 0)
	# Open Cutaway Torso Frame exposing gleaming Brass Clockwork Gears!
	st.fill_box_g(Vector3i(50, 37, 54), Vector3i(66, 50, 57), &"oak", 0)
	st.fill_box_g(Vector3i(50, 37, 57), Vector3i(52, 50, 63), &"steel", 0)
	st.fill_box_g(Vector3i(64, 37, 57), Vector3i(66, 50, 63), &"steel", 0)
	st.fill_box_g(Vector3i(50, 48, 55), Vector3i(66, 51, 63), &"steel", 0)
	st.fill_box_g(Vector3i(50, 37, 55), Vector3i(66, 39, 63), &"brass", 0)
	_stamp_brass_gear_xy(st, 56, 44, 58, 63, 4, 6, &"brass")
	_stamp_brass_gear_xy(st, 61, 42, 59, 64, 3, 6, &"gold")
	# Jointed knight arms + miniature gilt pageant halberd!
	st.fill_box_g(Vector3i(45, 42, 56), Vector3i(49, 49, 61), &"steel", 0)
	st.fill_box_g(Vector3i(44, 35, 57), Vector3i(48, 42, 62), &"oak", 0)
	st.fill_box_g(Vector3i(67, 42, 56), Vector3i(71, 49, 61), &"steel", 0)
	st.fill_box_g(Vector3i(68, 37, 58), Vector3i(73, 43, 63), &"oak", 0)
	# Miniature halberd held upright in right gauntlet (grounded on workbench at y=22!)
	st.fill_box_g(Vector3i(71, 22, 60), Vector3i(72, 61, 61), &"doak", 0)
	st.fill_box_g(Vector3i(72, 52, 60), Vector3i(77, 58, 61), &"gold", 0)
	st.fill_box_g(Vector3i(71, 61, 60), Vector3i(72, 65, 61), &"steel", 0)
	# Visored Knight Helm & Crimson-Gold Crest Plume
	st.fill_box_g(Vector3i(54, 51, 55), Vector3i(62, 59, 63), &"steel", 0)
	st.fill_box_g(Vector3i(55, 54, 63), Vector3i(61, 56, 64), &"brass", 0)
	st.fill_box_g(Vector3i(57, 60, 54), Vector3i(59, 64, 62), &"canopy_crimson", 0)

	# Spare Brass Gears, Steel Calipers, Paint Pots & Glowing Candlestick on Workbench!
	_stamp_brass_gear_xy(st, 40, 26, 67, 69, 4, 6, &"brass")
	st.fill_box_g(Vector3i(37, 22, 66), Vector3i(43, 22, 70), &"brass", 0)
	# Steel divider calipers lying flat on benchtop (`x=74..82, z=68..75`)
	st.line6_g(Vector3i(76, 22, 70), Vector3i(82, 22, 67), &"steel", 0)
	st.line6_g(Vector3i(76, 22, 70), Vector3i(82, 22, 74), &"steel", 0)
	st.put_g(76, 22, 70, &"brass", 0)
	# Paint pots (crimson, azure, gold) + candlestick
	for pi in range(3):
		var pgrp: StringName = [&"paint_crimson", &"paint_azure", &"gold"][pi]
		var px := 37 + pi * 5
		st.fill_box_g(Vector3i(px, 22, 47), Vector3i(px + 2, 25, 49), &"terracotta", 0)
		st.fill_box_g(Vector3i(px, 26, 47), Vector3i(px + 2, 26, 49), pgrp, 0)
	st.fill_box_g(Vector3i(78, 22, 47), Vector3i(81, 24, 50), &"brass", 0)
	st.fill_box_g(Vector3i(79, 25, 48), Vector3i(80, 30, 49), &"mask_ivory", 0)
	st.fill_box_g(Vector3i(79, 31, 48), Vector3i(80, 33, 49), &"flame_core", 0)
	st.add_light(Vector3(st.wp(79, 33, 54)), &"CANDLE", 1.25, 18.0)

	# 5. Painted Castle Scenery Flats leaning along the Right Wall (`x=96..110, z=24..96, y=0..56`)!
	st.fill_box_g(Vector3i(102, 0, 24), Vector3i(106, 56, 92), &"oak", 0)
	for sz in range(26, 90):
		for sy in range(4, 54):
			var grp: StringName = &"paint_azure"
			if sy < 16:
				grp = &"meadow_leaf"
			elif sz >= 38 and sz <= 76 and sy < 38:
				grp = &"limestone"
				if sy >= 35 and (sz % 6 < 3):
					grp = &"paint_azure"
				elif sy >= 20 and sy <= 27 and (sz == 48 or sz == 64):
					grp = &"gold"
			elif sy >= 42 and absi(sz - 34) <= 4 and absi(sy - 46) <= 4:
				grp = &"gold"
			st.put_g(101, sy, sz, grp, 0)
	# Timber triangular rear brace connecting flat cleanly to floor
	st.line6_g(Vector3i(106, 36, 40), Vector3i(111, 0, 40), &"doak", 0)
	st.line6_g(Vector3i(106, 36, 78), Vector3i(111, 0, 78), &"doak", 0)

	st.door_world_pos = st.wp(58, 0, 108)
	st.walk_start_world = st.wp(58, 0, 112)
	st.walk_target_world = st.wp(58, 0, 82)
	st.anchors["automaton_knight"] = st.wp(58, 44, 60)
	st.anchors["mask_wall"] = st.wp(66, 48, 14)


# ==============================================================================
# Diorama 4: Midsummer Bonfire Square & Maypole (`midsummer_bonfire_square_and_maypole`)
# ==============================================================================

static func _build_midsummer_bonfire_square_and_maypole(st: _PageantBuildState) -> void:
	var arms_c: Dictionary = st.plan["arms_city"]

	# 1. Cobbled Twilight Town Plaza with Inlaid Limestone Compass Medallion
	st.fill_ground_pad(&"cobble", &"drock")
	for dz in range(-28, 29):
		for dx in range(-28, 29):
			var d2 := dx * dx + dz * dz
			if d2 >= 625 and d2 <= 784:
				st.put_g(68 + dx, -1, 58 + dz, &"limestone", 0)
	# Rear low stone parapet wall (`z=2..8`)
	st.fill_masonry_box(Vector3i(2, 0, 2), Vector3i(133, 8, 8), &"ashlar")
	st.fill_box_g(Vector3i(2, 9, 1), Vector3i(133, 10, 9), &"limestone", 0)

	# 2. Glowing Festival Paper Lantern Garlands strung between 4 Plaza Posts (100% 6-connected!)
	var post_pts := [
		Vector3i(10, 44, 14),
		Vector3i(66, 44, 10),
		Vector3i(124, 44, 14),
		Vector3i(124, 44, 104),
	]
	for pp: Vector3i in post_pts:
		st.fill_box_g(Vector3i(pp.x - 1, 0, pp.z - 1), Vector3i(pp.x + 1, pp.y + 2, pp.z + 1), &"doak", 0)
		st.fill_box_g(Vector3i(pp.x - 1, pp.y + 3, pp.z - 1), Vector3i(pp.x + 1, pp.y + 5, pp.z + 1), &"brass", 0)
	var festoon_pairs := [[0, 1], [1, 2], [2, 3]]
	for fp: Array in festoon_pairs:
		var a: Vector3i = post_pts[int(fp[0])]
		var b: Vector3i = post_pts[int(fp[1])]
		var prev := a
		for si in range(1, 9):
			var t := float(si) / 8.0
			var sag := roundi(sin(PI * t) * 7.0)
			var cur := Vector3i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)) - sag, roundi(lerpf(a.z, b.z, t)))
			st.line6_g(prev, cur, &"iron", 0)
			if si >= 2 and si <= 6 and si % 2 == 0:
				var lgrp: StringName = &"lantern_amber" if ((si + int(fp[0])) % 2 == 0) else &"lantern_ruby"
				st.fill_box_g(cur + Vector3i(-1, -4, -1), cur + Vector3i(1, -1, 1), lgrp, 0)
				st.put_g(cur.x, cur.y - 5, cur.z, &"gold", 0)
				st.add_light(Vector3(st.wp(cur.x, cur.y - 3, cur.z)), &"LANTERN", 1.7, 20.0)
			prev = cur

	# 3. Crackling Midsummer St. John's Eve Bonfire (`cx=38, cz=74, y=0..46`)!
	var bfx := 38
	var bfz := 74
	# Circular dressed stone fire-ring (`r=14..17`)
	for dz in range(-17, 18):
		for dx in range(-17, 18):
			var d2 := dx * dx + dz * dz
			if d2 >= 182 and d2 <= 289:
				st.put_ashlar(bfx + dx, 0, bfz + dz, &"ashlar")
				st.put_ashlar(bfx + dx, 1, bfz + dz, &"ashlar")
				st.put_ashlar(bfx + dx, 2, bfz + dz, &"limestone")
			elif d2 < 182:
				st.put_g(bfx + dx, 0, bfz + dz, &"char_wood", 0)
				if d2 < 110 and ((dx + dz) % 2 == 0):
					st.put_g(bfx + dx, 1, bfz + dz, &"ember_glow", 0)
	# Criss-crossed timber bonfire pyre logs stacked in a conical teepee (`y=1..20`)
	for li in range(10):
		var ang := (TAU * float(li)) / 10.0
		var lx0 := bfx + roundi(cos(ang) * 11.0)
		var lz0 := bfz + roundi(sin(ang) * 11.0)
		var lx1 := bfx + roundi(cos(ang + 1.2) * 3.0)
		var lz1 := bfz + roundi(sin(ang + 1.2) * 3.0)
		st.line6_g(Vector3i(lx0, 1, lz0), Vector3i(lx1, 18, lz1), &"doak" if (li % 2 == 0) else &"oak", 0)
		st.line6_g(Vector3i(lx0, 2, lz0), Vector3i(lx1, 19, lz1), &"char_wood", 0)
	# Roaring Layered Midsummer Bonfire Flame Spire (100% 6-connected!)
	for fy in range(2, 42):
		var max_r := maxi(1, roundi((1.0 - float(fy - 2) / 42.0) * 9.0))
		var sway_x := roundi(sin(float(fy) * 0.25) * 1.6)
		var sway_z := roundi(cos(float(fy) * 0.22) * 1.4)
		for dz in range(-max_r, max_r + 1):
			for dx in range(-max_r, max_r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= max_r * max_r:
					var fgrp: StringName = &"flame_core" if (d2 <= maxf(1.0, float(max_r * max_r) * 0.34)) else &"ember_glow"
					st.put_g(bfx + sway_x + dx, fy, bfz + sway_z + dz, fgrp, 0 if ((dx + fy) % 2 == 0) else 1)
	st.add_light(Vector3(st.wp(bfx, 22, bfz)), &"FIRE", 2.35, 28.0)

	# 4. Tall Spiral-Painted Ribbon Maypole (`cx=92, cz=64, y=0..86`, STRICT §3.4 MATTE RIBBONS!)
	var mpx := 92
	var mpz := 64
	# Stepped circular limestone plinth (`r=8, y=0..5`)
	for py in range(0, 6):
		var pr := 8 - (py / 2)
		for dz in range(-pr, pr + 1):
			for dx in range(-pr, pr + 1):
				if dx * dx + dz * dz <= pr * pr:
					st.put_g(mpx + dx, py, mpz + dz, &"limestone" if py == 5 else &"ashlar", 0)
	# Spiral crimson-and-cream painted tall timber maypole (`y=6..80`)
	for py in range(6, 80):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx * dx + dz * dz <= 5:
					var ang_idx := roundi(atan2(float(dz), float(dx)) * 3.0) + (py / 3)
					var pgrp: StringName = &"paint_crimson" if (posmod(ang_idx, 2) == 0) else &"cloud_white"
					st.put_g(mpx + dx, py, mpz + dz, pgrp, 0)
	# Lush Floral Midsummer Wreath Hoop (`y=71..76`, `r=10`) + Gilt Sunburst Finial (`y=80..87`)
	for a_i in range(32):
		var ang := (TAU * float(a_i)) / 32.0
		var wx := mpx + roundi(cos(ang) * 10.0)
		var wz := mpz + roundi(sin(ang) * 10.0)
		st.fill_box_g(Vector3i(wx - 1, 72, wz - 1), Vector3i(wx + 1, 74, wz + 1), &"meadow_leaf", -1)
		if a_i % 4 == 0:
			st.put_g(wx, 75, wz, &"flower_gold" if (a_i % 8 == 0) else &"flower_crimson", 0)
			st.line6_g(Vector3i(mpx, 73, mpz), Vector3i(wx, 73, wz), &"oak", 0)
	st.fill_box_g(Vector3i(mpx - 1, 80, mpz - 1), Vector3i(mpx + 1, 86, mpz + 1), &"gold", 0)
	st.fill_box_g(Vector3i(mpx - 3, 83, mpz), Vector3i(mpx + 3, 83, mpz), &"gold", 3)
	st.fill_box_g(Vector3i(mpx, 83, mpz - 3), Vector3i(mpx, 83, mpz + 3), &"gold", 3)

	# Six Taut Matte Non-Swaying Cloth Ribbons radiating down to carved oak bollards (§3.4!)
	var rib_groups: Array[StringName] = [&"her_gules", &"her_or", &"her_azure", &"her_vert", &"canopy_cream", &"her_purpure"]
	for ri in range(6):
		var ang := (TAU * float(ri)) / 6.0 + 0.35
		var top_pt := Vector3i(mpx + roundi(cos(ang) * 10.0), 72, mpz + roundi(sin(ang) * 10.0))
		var bot_x := mpx + roundi(cos(ang) * 23.0)
		var bot_z := mpz + roundi(sin(ang) * 23.0)
		# Grounded carved oak dance-ring bollard
		st.fill_box_g(Vector3i(bot_x - 1, 0, bot_z - 1), Vector3i(bot_x + 1, 14, bot_z + 1), &"doak", 0)
		st.put_g(bot_x, 15, bot_z, &"brass", 0)
		# Double-width 6-connected matte cloth ribbon!
		st.line6_g(top_pt, Vector3i(bot_x, 13, bot_z), rib_groups[ri], 0)
		st.line6_g(top_pt + Vector3i(0, -1, 0), Vector3i(bot_x, 12, bot_z), rib_groups[ri], 1)

	# 5. Spiced Hippocras Wine Kiosk (`x=14..48, z=14..40, y=0..40`) with Striped Matte Awning (§3.4!)
	for kx: int in [15, 45]:
		st.fill_box_g(Vector3i(kx, 0, 15), Vector3i(kx + 2, 36, 17), &"oak", 0)
		st.fill_box_g(Vector3i(kx, 0, 37), Vector3i(kx + 2, 30, 39), &"oak", 0)
	# Solid timber kiosk back wainscot wall supporting the heraldic festival banner cleanly!
	st.fill_box_g(Vector3i(15, 0, 15), Vector3i(47, 30, 16), &"oak", -1)
	# Counter & grounded oak wine-barrique cradle (`z=22..30, y=0..15`)
	st.fill_box_g(Vector3i(16, 0, 32), Vector3i(46, 13, 39), &"oak", -1)
	st.fill_box_g(Vector3i(15, 14, 31), Vector3i(47, 15, 40), &"plank", 0)
	st.fill_box_g(Vector3i(20, 0, 22), Vector3i(32, 15, 30), &"doak", 0)
	# Sloped striped crimson-and-cream matte canvas kiosk roof (§3.4 CLOTH!)
	for kz in range(13, 42):
		var ky := 37 - ((kz - 13) * 8) / 28
		for kx in range(13, 49):
			var stripe: StringName = &"canopy_crimson" if (((kx - 13) / 4) % 2 == 0) else &"canopy_cream"
			st.put_g(kx, ky, kz, stripe, 0)
			st.put_g(kx, ky - 1, kz, stripe, 1)
	# Scalloped gold fringe front awning valence
	for kx in range(13, 49):
		st.put_g(kx, 27, 41, &"her_fringe", 0)
		if kx % 3 != 0:
			st.put_g(kx, 26, 41, &"her_fringe", 1)
	# Grand Cru Oak Wine Barrique on Cradle + Steaming Copper Mulled-Hippocras Cauldron & Amphorae!
	st.fill_box_g(Vector3i(20, 16, 22), Vector3i(32, 24, 30), &"oak", -1)
	st.fill_box_g(Vector3i(22, 16, 22), Vector3i(23, 24, 30), &"iron", 0)
	st.fill_box_g(Vector3i(29, 16, 22), Vector3i(30, 24, 30), &"iron", 0)
	st.fill_box_g(Vector3i(25, 19, 31), Vector3i(27, 20, 32), &"brass", 0)
	# Copper mulled-wine cauldron over small ember brazier
	st.fill_box_g(Vector3i(36, 16, 33), Vector3i(42, 17, 38), &"ember_glow", 0)
	st.fill_box_g(Vector3i(36, 18, 33), Vector3i(42, 23, 38), &"copper", 0)
	st.fill_box_g(Vector3i(37, 23, 34), Vector3i(41, 23, 37), &"wine_ruby", 0)
	# Terracotta Spiced Hippocras Amphorae on counter
	for ax: int in [19, 23, 27]:
		st.fill_box_g(Vector3i(ax, 16, 34), Vector3i(ax + 2, 21, 36), &"terracotta", 0)
		st.put_g(ax + 1, 22, 35, &"gold", 0)
	_stamp_wall_banner(st, 31, 28, 15, arms_c, 5, 16)

	# 6. Sculpted Stone Town Fountain (`cx=72, cz=26, y=0..28`)
	var fx := 72
	var fz := 26
	for dz in range(-11, 12):
		for dx in range(-11, 12):
			var d2 := dx * dx + dz * dz
			if d2 <= 121 and d2 >= 72:
				st.fill_box_g(Vector3i(fx + dx, 0, fz + dz), Vector3i(fx + dx, 7, fz + dz), &"limestone", 0)
			elif d2 < 72:
				st.fill_box_g(Vector3i(fx + dx, 0, fz + dz), Vector3i(fx + dx, 4, fz + dz), &"water_deep", 0)
				st.put_g(fx + dx, 5, fz + dz, &"water_glint" if ((dx + dz) % 3 == 0) else &"water_deep", 0)
	# Central carved stone pedestal, upper bowl & 4 cascading 6-connected water jets!
	st.fill_box_g(Vector3i(fx - 2, 0, fz - 2), Vector3i(fx + 2, 22, fz + 2), &"ashlar", 0)
	st.fill_box_g(Vector3i(fx - 5, 16, fz - 5), Vector3i(fx + 5, 18, fz + 5), &"limestone", 0)
	st.fill_box_g(Vector3i(fx - 4, 18, fz - 4), Vector3i(fx + 4, 18, fz + 4), &"water_glint", 0)
	st.fill_box_g(Vector3i(fx - 1, 22, fz - 1), Vector3i(fx + 1, 26, fz + 1), &"brass", 0)
	for jdir: Vector3i in [Vector3i(5, 0, 0), Vector3i(-5, 0, 0), Vector3i(0, 0, 5), Vector3i(0, 0, -5)]:
		st.line6_g(Vector3i(fx + jdir.x, 18, fz + jdir.z), Vector3i(fx + jdir.x + signi(jdir.x) * 2, 5, fz + jdir.z + signi(jdir.z) * 2), &"water_glint", 0)

	st.door_world_pos = st.wp(68, 0, 110)
	st.walk_start_world = st.wp(68, 0, 114)
	st.walk_target_world = st.wp(68, 0, 62)
	st.anchors["bonfire"] = st.wp(bfx, 12, bfz)
	st.anchors["maypole"] = st.wp(mpx, 44, mpz)
	st.anchors["hippocras_kiosk"] = st.wp(31, 16, 36)
	st.anchors["fountain"] = st.wp(fx, 18, fz)


# ==============================================================================
# 4-Way Cardinal Rotation & Blit Engine (Identical Counts & 4/4 Unique Hashes!)
# ==============================================================================

static func _rot_local_pt(p: Vector3i, lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(lot.x - 1 - p.x, p.y, lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(p: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(p - s_origin, canon_lot, facing)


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
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ==============================================================================
# Internal Build State Helper
# ==============================================================================

class _PageantBuildState:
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
		@warning_ignore("integer_division")
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		@warning_ignore("integer_division")
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		@warning_ignore("integer_division")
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
			"palette_audit": PageantVoxelBuilder.audit_palette(pal),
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
		res["hash"] = PageantVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
