class_name TournamentVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for the Royal Heraldic Grand Tournament Circuit,
## Pas d'Armes Bridge Challenges, Grand Mounted Melee Bohurt & Herald's Roll-of-Arms Tent
## (`game/combat/tournaments/`).
##
## Exact 4 dramatic medieval voxel dioramas (1/16 m Barony voxel scale, 4-way cardinal facing):
##   1. `royal_tiltyard_joust_lists`           — Carved oak central tilt-barrier draped with matte
##                                               royal cloth, two caparisoned charging destriers &
##                                               full-plate lanced knights in mid-tilt with splintered
##                                               coronel lances, tiered timber Royal Viewing Box with
##                                               scarlet canopy (§3.4 matte) & golden throne, and
##                                               fluttering heraldic pennons.
##   2. `pas_darmes_fortified_bridge_pavilion` — Arched stone river bridge spanned by a crimson-and-cream
##                                               striped timber challenge pavilion, oak "Tree of Shields"
##                                               displaying twin peace/war shields (`HeraldryGenerator`),
##                                               waiting armored tenant champion on horseback, weapon-rack
##                                               of blunted lances & rebated swords, and stone parapets.
##   3. `grand_melee_bohurt_arena_enclosure`   — Palisaded octagonal tourney field with Marshal's
##                                               elevated wooden judge tower, raised surrender-rope
##                                               barrier, opposing blue-and-gold vs crimson-and-white
##                                               heraldic war-banners, dented tourney helms & mace rack,
##                                               and trumpeter stand.
##   4. `heralds_roll_of_arms_and_ransom_tent` — Crimson-and-cream striped royal pavilion (§3.4 matte)
##                                               with King-of-Arms inspection lectern bearing open
##                                               illuminated Roll-of-Arms, rows of mounted painted
##                                               heraldic shields & crested great-helms, iron ransom-chest
##                                               brimming with silver coin, and brass weapon-bluntness gauge.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture shields, caparisons & banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"royal_tiltyard_joust_lists",
	&"pas_darmes_fortified_bridge_pavilion",
	&"grand_melee_bohurt_arena_enclosure",
	&"heralds_roll_of_arms_and_ransom_tent",
]

const LOT_SIZES := {
	&"royal_tiltyard_joust_lists":           Vector3i(136, 86, 118),
	&"pas_darmes_fortified_bridge_pavilion": Vector3i(136, 94, 118),
	&"grand_melee_bohurt_arena_enclosure":   Vector3i(132, 86, 118),
	&"heralds_roll_of_arms_and_ransom_tent": Vector3i(132, 88, 116),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.76, 0.56)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, canopy, tent canvas, caparison, plume, rope & heraldic tincture group audited vs STYLE_RULES §3.4!
const CLOTH_GROUPS: Array[StringName] = [
	&"velvet_crimson",
	&"velvet_royal",
	&"canvas_pavilion",
	&"gold_brocade",
	&"linen_cream",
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

## Curated royal tournament medieval palette (~148 entries including 7 HeraldryGenerator tinctures, < 255).
const _TOURNAMENT_PALETTE_GROUPS := [
	# Turf, sand, soil, stone bridge masonry, slate & riverbeds
	[&"grass",           ["#4c7e30", "#3e6a26", "#5c903c", "#32561e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"arena_sand",      ["#dcc088", "#cca96f", "#e8d09c", "#b8965c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"packed_earth",    ["#7b6246", "#685138", "#8d7254", "#55422c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"limestone",       ["#d4cab4", "#c2b69e", "#afa38b", "#e3dac6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#a8a092", "#958d7f", "#80796c", "#bab2a3"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",          ["#8c867c", "#787268", "#9f998e", "#635e56"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",          ["#5c5750", "#4a4640", "#6e6860"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8e8679", "#7b7367"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",           ["#434e5a", "#353f49", "#54606e", "#29323b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#2c2926", "#22201d", "#36332f"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"oak_leaf",        ["#3a6c2a", "#2c5620", "#4d8238", "#224418"], 0.0, false, VoxelPalette.Surface.GRASS],

	# Carved oak joinery, tilt barriers, lance shafts, horse coats, parchment & leather
	[&"oak",             ["#765232", "#614227", "#4d331d", "#8a623e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#442d1a", "#332011", "#25160a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#9c7146", "#875f39", "#724e2d", "#b08456"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_shaft",       ["#cbb07c", "#b59866", "#9c8052"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",         ["#6a3e22", "#522f18", "#3e2210"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"parchment",       ["#f6edd4", "#e0d2b2", "#c8b794"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"horse_dapple",    ["#d8d8dc", "#bcbcc4", "#9898a2", "#ececf0"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_bay",       ["#7c3e20", "#622e16", "#4a2210", "#964f2c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_ebony",     ["#2d2c32", "#1e1d22", "#3f3e46", "#141418"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"horse_mane",      ["#241d18", "#181310", "#382f28"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hoof",            ["#302a26", "#201c18"],                       0.0, false, VoxelPalette.Surface.MATTE],

	# Knightly metals, silver coin, gold throne/coronet, brass gauge & sparkling river water
	[&"steel",           ["#bccad8", "#96a7bc", "#708096", "#e0eaf6"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_dark",      ["#505b69", "#3b4450", "#29313b"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",            ["#494e56", "#373b43", "#262a31", "#5f6570"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_coin",     ["#e4eaf2", "#c4ceda", "#9aa6b4", "#f8fbff"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#e4b646", "#c6962e", "#9d741c", "#f6ce68"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fee678", "#e8be38", "#be901a", "#fff3aa"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"water",           ["#2c7ca8", "#20648c", "#4aa0c8", "#7ec4e0"], 0.0, false, VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Royal Canopy, Striped Pavilion Canvas, Caparisons & Rope (STRICT STYLE_RULES §3.4!)
	[&"velvet_crimson",  ["#a41e24", "#c22e34", "#761216"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1c407e", "#2d569e", "#122a56"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canvas_pavilion", ["#f0e6d0", "#dcd0b6", "#c4b79b"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_brocade",    ["#dab038", "#eec95c", "#a8801c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_cream",     ["#f8f2e4", "#e4dac6", "#cec4ae"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",            ["#b29768", "#92794f"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d8aa30", "#f0d46a", "#a07818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Lantern Glass & Wax Torch Flame
	[&"lamp",            ["#ffe47c", "#ffb83c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_flame",    ["#ffee92", "#ffa026"],                       0.0, true,  VoxelPalette.Surface.MATTE],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"tiltyard", "joust", "joust_lists", "royal_lists":
			return &"royal_tiltyard_joust_lists"
		"pas_darmes", "bridge", "bridge_pavilion", "tree_of_shields":
			return &"pas_darmes_fortified_bridge_pavilion"
		"melee", "bohurt", "arena", "bohurt_arena":
			return &"grand_melee_bohurt_arena_enclosure"
		"herald", "roll_of_arms", "ransom_tent", "pavilion":
			return &"heralds_roll_of_arms_and_ransom_tent"
	return &"royal_tiltyard_joust_lists"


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
static func make_tournament_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"grand_tournaments"
	for row: Array in _TOURNAMENT_PALETTE_GROUPS:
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


static func _resolve_arms(spec: Dictionary, p_seed: int, key_name: String, fallback_idx: int) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Crown Lists of Valenmere", "culture": "imperial",   "division": "quarterly", "f1": "azure", "f2": "or",     "charge": "crown", "ct": "gules"},
		{"name": "Azure & Gold Host",        "culture": "imperial",   "division": "chevron",   "f1": "azure", "f2": "or",     "charge": "lion",  "ct": "gules"},
		{"name": "Crimson & Argent Host",    "culture": "hearthfolk", "division": "cross",     "f1": "gules", "f2": "argent", "charge": "eagle", "ct": "sable"},
		{"name": "War-Sharp Challenge Arms", "culture": "imperial",   "division": "saltire",   "f1": "sable", "f2": "argent", "charge": "tower", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("venue_id", p_seed * 31 + 701 + fallback_idx * 47), p_seed * 31 + 701 + fallback_idx * 47)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(df["culture"]), {
		"entity_kind": "grand_tournament",
		"entity_name": String(df["name"]),
		"banner_shape": "swallowtail",
		"division": String(df["division"]),
		"field_primary": String(df["f1"]),
		"field_secondary": String(df["f2"]),
		"charge": String(df["charge"]),
		"charge_tincture": String(df["ct"]),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Pure deterministic planner for all 4 medieval grand tournament voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_tiltyard_joust_lists")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9401))), 9401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(136, 86, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var arms := _resolve_arms(spec, p_seed, "arms", 0)
	var arms_left := _resolve_arms(spec, p_seed + 19, "arms_left", 1)
	var arms_right := _resolve_arms(spec, p_seed + 37, "arms_right", 2)
	var arms_war := _resolve_arms(spec, p_seed + 53, "arms_war", 3)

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
		"arms_left": arms_left,
		"arms_right": arms_right,
		"arms_war": arms_war,
	}


## Builds the planned tournament diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_tournament_palette()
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
		var st := _TourneyBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _TourneyBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _TourneyBuildState) -> void:
	match did:
		&"royal_tiltyard_joust_lists":
			_build_royal_tiltyard_joust_lists(st)
		&"pas_darmes_fortified_bridge_pavilion":
			_build_pas_darmes_fortified_bridge_pavilion(st)
		&"grand_melee_bohurt_arena_enclosure":
			_build_grand_melee_bohurt_arena_enclosure(st)
		&"heralds_roll_of_arms_and_ransom_tent":
			_build_heralds_roll_of_arms_and_ransom_tent(st)


# ===================================================================== Shared Heraldic & Sculptural Stamps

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


static func _stamp_painted_shield_z(
	st: _TourneyBuildState,
	cx: int,
	cy: int,
	z_face: int,
	arms: Dictionary,
	half_w: int = 5,
	half_h: int = 6,
	thick_dir: int = 1
) -> void:
	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var rim_g: StringName = &"gold" if String(arms.get("rim_metal", "or")) == "or" else &"silver_coin"

	for dy in range(-half_h, half_h + 1):
		var hw := half_w if dy >= 0 else maxi(0, (half_w * (half_h + dy + 1)) / maxi(1, half_h + 1))
		for dx in range(-hw, hw + 1):
			var is_rim := (dy == half_h or absi(dx) == hw or dy == -half_h)
			var grp: StringName = rim_g if is_rim else g1
			var sh := 0
			if not is_rim:
				var nx := (dx * 1000) / maxi(1, half_w)
				var ny := ((half_h - dy) * 1000) / maxi(1, half_h * 2)
				if _heraldic_division_slot(div, nx, ny) == 1:
					grp = g2
				var gx := ((dx + half_w - 1) * HeraldryGenerator.CHARGE_RES) / maxi(1, half_w * 2 - 2)
				var gy := ((half_h - 1 - dy) * HeraldryGenerator.CHARGE_RES) / maxi(1, half_h * 2 - 2)
				if gx >= 0 and gx < HeraldryGenerator.CHARGE_RES and gy >= 0 and gy < HeraldryGenerator.CHARGE_RES:
					if HeraldryGenerator.sample_charge_glyph(charge, gx, gy) > 0:
						grp = gc
			st.put_g(cx + dx, cy + dy, z_face, grp, sh)
			st.put_g(cx + dx, cy + dy, z_face - thick_dir, &"oak", 1)


static func _stamp_heraldic_banner_z(
	st: _TourneyBuildState,
	cx: int,
	top_y: int,
	z_mount: int,
	arms: Dictionary,
	half_w: int = 6,
	cloth_h: int = 20
) -> void:
	# Forged iron crossbar anchored at z_mount, cloth hanging cleanly at z_mount + 1..2
	for lx in range(cx - half_w - 1, cx + half_w + 2):
		st.put_g(lx, top_y, z_mount, &"iron", 0)
		st.put_g(lx, top_y, z_mount + 1, &"iron", 1)
	st.put_g(cx - half_w - 2, top_y, z_mount + 1, &"gold", 0)
	st.put_g(cx + half_w + 2, top_y, z_mount + 1, &"gold", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 4
	var ch_w := mini(bw - 2, 11)
	var ch_h := mini(field_h - 2, 11)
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
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				grp = g1 if _heraldic_division_slot(div, nx, ny) == 0 else g2
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					if HeraldryGenerator.sample_charge_glyph(charge, gx, gy) > 0:
						grp = gc
			st.put_g(lx, ly, z_mount + 1, grp, sh)


static func _stamp_pennon_pole(
	st: _TourneyBuildState,
	px: int,
	gy: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	stream_dx: int = 1
) -> void:
	# Grounded timber plinth + painted pole + gilded spear-finial + fluttering swallowtail pennon!
	st.fill_box_g(Vector3i(px - 2, gy, pz - 2), Vector3i(px + 2, gy + 2, pz + 2), &"dstone", 0)
	st.fill_box_g(Vector3i(px, gy + 3, pz), Vector3i(px + 1, gy + pole_h, pz + 1), &"oak", 0)
	st.fill_box_g(Vector3i(px, gy + pole_h + 1, pz), Vector3i(px + 1, gy + pole_h + 4, pz + 1), &"gold", 0)
	st.put_g(px, gy + pole_h + 5, pz, &"gold", 3)

	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var top_y := gy + pole_h - 1
	for dist in range(1, 15):
		var lx := px + (1 if stream_dx > 0 else 0) + stream_dx * dist
		var half_h := maxi(1, 5 - dist / 4)
		var wave_z := pz + (1 if ((dist / 4) % 2 == 1) else 0)
		for dy in range(-half_h, half_h + 1):
			if dist >= 11 and absi(dy) == 0:
				continue
			var grp := g1 if (dy >= 0) else g2
			if dist <= 5 and absi(dy) <= 1:
				grp = gc
			elif absi(dy) == half_h:
				grp = &"her_fringe"
			st.put_g(lx, top_y - 4 + dy, wave_z, grp, 0)
			if dist > 1:
				# Keep wave transitions strictly 6-connected!
				st.put_g(lx - stream_dx, top_y - 4 + dy, wave_z, grp, 1)


static func _stamp_crested_great_helm(
	st: _TourneyBuildState,
	cx: int,
	base_y: int,
	cz: int,
	plume_g: StringName,
	crown_trim: bool = true
) -> void:
	# Polished cylindrical medieval Great-Helm with ocular slit, brass cross-trim & tall matte feather crest!
	st.fill_box_g(Vector3i(cx - 2, base_y, cz - 2), Vector3i(cx + 2, base_y + 6, cz + 2), &"steel", 0)
	st.fill_box_g(Vector3i(cx - 2, base_y + 7, cz - 2), Vector3i(cx + 2, base_y + 7, cz + 2), &"steel", 3)
	st.fill_box_g(Vector3i(cx - 1, base_y + 8, cz - 1), Vector3i(cx + 1, base_y + 8, cz + 1), &"steel", 3)
	# Dark visor ocular slit & vertical brass reinforcing cross on front (+Z)
	st.fill_box_g(Vector3i(cx - 2, base_y + 4, cz + 2), Vector3i(cx + 2, base_y + 4, cz + 2), &"steel_dark", 2)
	st.fill_box_g(Vector3i(cx, base_y + 1, cz + 2), Vector3i(cx, base_y + 6, cz + 2), &"brass", 0)
	if crown_trim:
		st.fill_box_g(Vector3i(cx - 2, base_y + 6, cz - 2), Vector3i(cx + 2, base_y + 6, cz + 2), &"gold", 0)
	# Sweeping matte heraldic feather plume arching up & back (strictly 6-connected!)
	st.fill_box_g(Vector3i(cx, base_y + 9, cz - 1), Vector3i(cx, base_y + 12, cz + 1), plume_g, 0)
	st.fill_box_g(Vector3i(cx, base_y + 11, cz - 3), Vector3i(cx, base_y + 13, cz - 1), plume_g, 1)
	st.fill_box_g(Vector3i(cx, base_y + 9, cz - 4), Vector3i(cx, base_y + 11, cz - 3), plume_g, 2)


## Sculpted 1/16 m Caparisoned Destrier + Full-Plate Knight in Couched Jousting Posture (facing dir_x = +1 or -1).
## 100% 6-connected to y = gy (ZERO floating voxels!).
static func _sculpt_jousting_knight_and_charger(
	st: _TourneyBuildState,
	cx: int,
	gy: int,
	cz: int,
	dir_x: int,
	coat_g: StringName,
	arms: Dictionary,
	has_couched_lance: bool = true,
	splinter_tip: bool = false,
	upright_lance: bool = false
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var div := String(arms.get("division", "chevron")).to_lower()

	# 1. Four muscular warhorse legs planted solidly on gy (front near-leg dynamically striding while still connected!)
	var legs := [
		[cx - dir_x * 11, cz - 4, cx - dir_x * 13, cz - 4, 0],   # Hind-far rooted
		[cx - dir_x * 10, cz + 4, cx - dir_x * 11, cz + 4, 0],   # Hind-near rooted
		[cx + dir_x * 10, cz - 4, cx + dir_x * 12, cz - 4, 0],   # Fore-far rooted
		[cx + dir_x * 11, cz + 4, cx + dir_x * 14, cz + 4, 2 if has_couched_lance else 0],  # Fore-near raised gallop!
	]
	for leg: Array in legs:
		var hx := int(leg[0]); var hz := int(leg[1])
		var fx := int(leg[2]); var fz := int(leg[3]); var lift := int(leg[4])
		st.fill_box_g(Vector3i(fx - 1, gy + lift, fz - 1), Vector3i(fx + 1, gy + lift + 2, fz + 1), &"hoof", 0)
		if lift == 0:
			st.fill_box_g(Vector3i(fx - 1, gy, fz - 1), Vector3i(fx + 1, gy, fz + 1), &"iron", 0)
		var knee_x := (hx + fx) / 2
		st.tube_g(Vector3(fx, gy + lift + 2, fz), Vector3(knee_x, gy + 9, fz), 1.5, 1.8, coat_g)
		st.tube_g(Vector3(knee_x, gy + 9, fz), Vector3(hx, gy + 17, hz), 1.9, 2.7, coat_g)

	# 2. Broad Destrier barrel torso, chest & croup (y = 14..25)
	st.ell_g(Vector3(cx - dir_x * 8, gy + 19, cz), Vector3(8.5, 5.8, 6.2), coat_g)
	st.ell_g(Vector3(cx, gy + 19, cz), Vector3(10.0, 5.6, 6.0), coat_g)
	st.ell_g(Vector3(cx + dir_x * 9, gy + 20, cz), Vector3(7.2, 6.2, 6.2), coat_g)

	# 3. Flowing Matte Heraldic Caparison Blanket draped over barrel & chest (STYLE_RULES §3.4!)
	for lx in range(cx - 15, cx + 16):
		for ly in range(gy + 10, gy + 25):
			for side_z: int in [-6, 6]:
				var lz := cz + side_z
				if ly > gy + 22 and absi(lx - cx) < 6:
					continue
				if absi(lx - cx) > 14 and ly < gy + 14:
					continue
				var is_trim := (ly == gy + 10 or absi(lx - cx) == 15)
				var grp: StringName = &"her_fringe" if is_trim else g1
				if not is_trim:
					var nx := ((lx - cx) * dir_x * 1000) / 15
					var ny := ((gy + 24 - ly) * 1000) / 14
					if _heraldic_division_slot(div, nx, ny) == 1:
						grp = g2
					if absi(lx - cx) <= 2 and absi(ly - (gy + 16)) <= 2:
						grp = gc
				st.put_g(lx, ly, lz, grp, 0)
				# Ensure 6-connected attachment inward into the horse's barrel/legs
				st.put_g(lx, ly, cz + signi(side_z) * 5, grp, 1)
	# Front chest & rear croup caparison skirts (strictly 6-connected!)
	for dz in range(-5, 6):
		for ly in range(gy + 11, gy + 22):
			var grp_f := &"her_fringe" if ly == gy + 11 else (g1 if dz < 0 else g2)
			st.put_g(cx + dir_x * 15, ly, cz + dz, grp_f, 0)
			st.put_g(cx + dir_x * 14, ly, cz + dz, grp_f, 1)
			st.put_g(cx - dir_x * 15, ly, cz + dz, grp_f, 0)
			st.put_g(cx - dir_x * 14, ly, cz + dz, grp_f, 1)

	# 4. Sweeping Horse Tail, Arched Neck, Equine Head, Ears & Polished Steel Chanfron!
	st.tube_g(Vector3(cx - dir_x * 15, gy + 21, cz), Vector3(cx - dir_x * 19, gy + 11, cz), 1.9, 1.4, &"horse_mane")
	st.tube_g(Vector3(cx + dir_x * 11, gy + 22, cz), Vector3(cx + dir_x * 17, gy + 31, cz), 4.0, 2.8, coat_g)
	st.ell_g(Vector3(cx + dir_x * 19, gy + 33, cz), Vector3(3.6, 3.0, 2.6), coat_g)
	st.tube_g(Vector3(cx + dir_x * 20, gy + 32, cz), Vector3(cx + dir_x * 25, gy + 28, cz), 2.4, 1.6, coat_g)
	# Pointed ears & flowing mane
	st.fill_box_g(Vector3i(cx + dir_x * 17, gy + 35, cz - 2), Vector3i(cx + dir_x * 18, gy + 38, cz - 1), coat_g, 0)
	st.fill_box_g(Vector3i(cx + dir_x * 17, gy + 35, cz + 1), Vector3i(cx + dir_x * 18, gy + 38, cz + 2), coat_g, 0)
	st.tube_g(Vector3(cx + dir_x * 9, gy + 26, cz), Vector3(cx + dir_x * 16, gy + 35, cz), 1.5, 1.3, &"horse_mane")
	# Steel Chanfron face-armour + golden crest rondel
	st.line6_g(Vector3i(cx + dir_x * 20, gy + 35, cz), Vector3i(cx + dir_x * 25, gy + 30, cz), &"steel", 3)
	st.put_g(cx + dir_x * 22, gy + 34, cz, &"gold", 0)

	# 5. High-Cantled War Saddle & Full-Plate Knight Seated Proudly! (y = 24..50)
	st.fill_box_g(Vector3i(cx - 4, gy + 24, cz - 5), Vector3i(cx + 4, gy + 26, cz + 5), &"leather", 0)
	st.fill_box_g(Vector3i(cx - dir_x * 5, gy + 25, cz - 4), Vector3i(cx - dir_x * 3, gy + 30, cz + 4), &"gold", 1)
	# Armored greaves & stirrups hanging along saddle flanks
	st.fill_box_g(Vector3i(cx - 1, gy + 16, cz - 6), Vector3i(cx + 2, gy + 26, cz - 5), &"steel", 1)
	st.fill_box_g(Vector3i(cx - 1, gy + 16, cz + 5), Vector3i(cx + 2, gy + 26, cz + 6), &"steel", 0)
	# Polished fluted steel cuirass, brass belt & broad steel pauldrons (y = 27..38)
	st.fill_box_g(Vector3i(cx - 3, gy + 27, cz - 4), Vector3i(cx + 3, gy + 37, cz + 4), &"steel", 0)
	st.fill_box_g(Vector3i(cx - 3, gy + 28, cz - 4), Vector3i(cx + 3, gy + 29, cz + 4), &"gold", 0)
	# Surcoat tabard trim over cuirass
	st.fill_box_g(Vector3i(cx - 2, gy + 27, cz - 5), Vector3i(cx + 2, gy + 34, cz - 5), g1, 0)
	st.fill_box_g(Vector3i(cx - 2, gy + 27, cz + 5), Vector3i(cx + 2, gy + 34, cz + 5), g1, 0)
	# Steel shoulders/pauldrons
	st.ell_g(Vector3(cx, gy + 36, cz - 5), Vector3(3.0, 2.5, 2.2), &"steel")
	st.ell_g(Vector3(cx, gy + 36, cz + 5), Vector3(3.0, 2.5, 2.2), &"steel")

	# Knight's Great-Helm with brass cross & dramatic flowing heraldic feather plume! (y = 38..52)
	st.fill_box_g(Vector3i(cx - 2, gy + 38, cz - 2), Vector3i(cx + 2, gy + 45, cz + 2), &"steel", 3)
	st.fill_box_g(Vector3i(cx + dir_x * 2, gy + 41, cz - 2), Vector3i(cx + dir_x * 2, gy + 42, cz + 2), &"steel_dark", 2)
	st.fill_box_g(Vector3i(cx + dir_x * 2, gy + 39, cz), Vector3i(cx + dir_x * 2, gy + 44, cz), &"gold", 0)
	# Flowing matte plume streaming backward behind the charging knight!
	st.fill_box_g(Vector3i(cx - dir_x * 1, gy + 46, cz - 1), Vector3i(cx + dir_x * 1, gy + 49, cz + 1), gc, 0)
	st.fill_box_g(Vector3i(cx - dir_x * 5, gy + 47, cz - 1), Vector3i(cx - dir_x * 1, gy + 50, cz + 1), gc, 1)
	st.fill_box_g(Vector3i(cx - dir_x * 8, gy + 45, cz - 1), Vector3i(cx - dir_x * 5, gy + 48, cz + 1), g2, 0)

	# 6. Painted Rule-of-Tincture Heater Shield on Knight's Left Flank (facing camera or center tilt!)
	var shield_z := cz + (6 if dir_x > 0 else -6)
	_stamp_painted_shield_z(st, cx + dir_x * 3, gy + 33, shield_z, arms, 4, 5, 1 if dir_x > 0 else -1)
	# Bridge shield cleanly to knight's shoulder/arm (0 floaters!)
	st.fill_box_g(Vector3i(cx + dir_x * 2, gy + 32, mini(cz, shield_z)), Vector3i(cx + dir_x * 3, gy + 35, maxi(cz, shield_z)), &"steel", 1)

	# 7. Couched Ash Jousting Lance with Steel Vamplate, Coronet Tip & Splinter Burst (or Upright Challenge Lance!)
	if upright_lance:
		var lx := cx + dir_x * 4
		var lz := cz - 6
		st.fill_box_g(Vector3i(cx, gy + 31, lz), Vector3i(lx, gy + 34, cz - 4), &"steel", 0)
		st.fill_box_g(Vector3i(lx, gy + 26, lz), Vector3i(lx + 1, gy + 60, lz + 1), &"ash_shaft", 0)
		# Conical steel vamplate handguard
		st.fill_box_g(Vector3i(lx - 1, gy + 33, lz - 1), Vector3i(lx + 2, gy + 36, lz + 2), &"steel", 3)
		# Three-pronged blunted coronel tip + fluttering lance pennon!
		st.fill_box_g(Vector3i(lx - 1, gy + 61, lz - 1), Vector3i(lx + 2, gy + 63, lz + 2), &"steel", 3)
		var pen_start := (lx + 2) if dir_x > 0 else (lx - 1)
		st.fill_box_g(Vector3i(pen_start, gy + 54, lz), Vector3i(pen_start + dir_x * 6, gy + 59, lz), g1, 0)
		st.fill_box_g(Vector3i(pen_start + dir_x * 2, gy + 55, lz), Vector3i(pen_start + dir_x * 5, gy + 57, lz), g2, 0)
	elif has_couched_lance:
		var lance_z := cz + (5 if dir_x < 0 else -5)
		var butt_x := cx - dir_x * 8
		var tip_x := cx + dir_x * 31
		var lance_y := gy + 33
		# Armored right arm couching the lance + conical vamplate guard
		st.fill_box_g(Vector3i(cx - 1, lance_y - 1, mini(cz, lance_z)), Vector3i(cx + dir_x * 4, lance_y + 2, maxi(cz, lance_z)), &"steel", 0)
		st.line6_g(Vector3i(butt_x, lance_y - 1, lance_z), Vector3i(tip_x, lance_y + 2, lance_z + (dir_x * 3)), &"ash_shaft", 0)
		st.line6_g(Vector3i(butt_x, lance_y, lance_z), Vector3i(tip_x, lance_y + 3, lance_z + (dir_x * 3)), &"ash_shaft", 1)
		# Steel vamplate cone ahead of hand
		var vx := cx + dir_x * 7
		st.fill_box_g(Vector3i(vx, lance_y - 2, lance_z - 2), Vector3i(vx + dir_x * 2, lance_y + 3, lance_z + 2), &"steel", 3)
		# Three-pronged blunted steel coronel head at tip
		var tz := lance_z + (dir_x * 3)
		st.fill_box_g(Vector3i(tip_x - 1, lance_y + 1, tz - 1), Vector3i(tip_x + 1, lance_y + 4, tz + 1), &"steel", 3)
		if splinter_tip:
			# Dramatic splintered lance shards radiating outward — every shard 6-connected to tip_x!
			st.line6_g(Vector3i(tip_x, lance_y + 3, tz), Vector3i(tip_x - dir_x * 4, lance_y + 9, tz + 3), &"ash_shaft", 0)
			st.line6_g(Vector3i(tip_x, lance_y + 2, tz), Vector3i(tip_x - dir_x * 5, lance_y + 7, tz - 3), &"ash_shaft", 1)
			st.line6_g(Vector3i(tip_x, lance_y + 2, tz), Vector3i(tip_x + dir_x * 3, lance_y + 8, tz + 2), &"ash_shaft", 2)


# ===================================================================== 1. Royal Tiltyard Joust Lists

static func _build_royal_tiltyard_joust_lists(st: _TourneyBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2  # 68

	# 1. Lush emerald tournament meadow + golden-sand dual jousting lanes
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(38, 108):
		for lx in range(10, lot.x - 10):
			var h := VoxelVolume.hash3(lx * 3 + int(st.plan["seed"]), 5, lz * 5)
			st.put_g(lx, -1, lz, &"arena_sand", posmod(lx / 2 + lz / 2, 4) if h > 0.25 else 2)
	# Gravel walkway apron under Royal Viewing Box
	for lz in range(8, 38):
		for lx in range(20, lot.x - 20):
			st.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 4))

	# 2. Tiered Timber Royal Viewing Box with Scarlet Canopy (§3.4 Matte) & Golden Sovereign's Throne! (z = 10..34)
	var bx0 := 22
	var bx1 := 114
	var bz0 := 10
	var bz1 := 34
	# Heavy timber floor stage & stepped royal bleachers (y = 0..14)
	st.fill_box_g(Vector3i(bx0, 0, bz0), Vector3i(bx1, 10, bz1), &"doak", 0)
	st.fill_box_g(Vector3i(bx0 + 2, 11, bz0 + 2), Vector3i(bx1 - 2, 11, bz1 - 1), &"plank", 0)
	# Tiered upper dais step for King & Queen-of-Love-and-Beauty
	st.fill_box_g(Vector3i(bx0 + 6, 12, bz0 + 3), Vector3i(bx1 - 6, 15, bz0 + 16), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 18, 16, bz0 + 4), Vector3i(cx + 18, 16, bz0 + 16), &"velvet_crimson", 0)
	# Front timber balustrade draped in matte royal scarlet & gold brocade cloth (§3.4!)
	for lx in range(bx0, bx1 + 1):
		st.fill_box_g(Vector3i(lx, 12, bz1), Vector3i(lx, 21, bz1), &"oak", 1)
		st.fill_box_g(Vector3i(lx, 12, bz1 + 1), Vector3i(lx, 20, bz1 + 1), &"velvet_crimson", 0 if (lx / 4) % 2 == 0 else 1)
		st.put_g(lx, 12, bz1 + 1, &"gold_brocade", 0)
		st.put_g(lx, 20, bz1 + 1, &"gold_brocade", 0)
	st.fill_box_g(Vector3i(bx0 - 1, 21, bz1 - 1), Vector3i(bx1 + 1, 22, bz1 + 2), &"doak", 0)

	# 6 Tall Carved Oak Pavilion Posts Supporting the Scarlet Royal Canopy Roof (y = 0..56)
	var post_xs := [bx0 + 1, bx0 + 31, bx1 - 31, bx1 - 1]
	for px: int in post_xs:
		st.fill_box_g(Vector3i(px - 1, 0, bz0), Vector3i(px + 1, 56, bz0 + 2), &"oak", 0)
		st.fill_box_g(Vector3i(px - 1, 0, bz1 - 2), Vector3i(px + 1, 50, bz1), &"oak", 0)
		st.fill_box_g(Vector3i(px - 1, 51, bz1 - 2), Vector3i(px + 1, 53, bz1), &"gold", 0)
	# Back wooden tapestry wall & 3 crisp 100% RoT HeraldryGenerator hanging royal banners!
	st.fill_box_g(Vector3i(bx0, 12, bz0), Vector3i(bx1, 54, bz0 + 1), &"plank", 2)
	_stamp_heraldic_banner_z(st, bx0 + 18, 48, bz0 + 1, arms_l, 6, 22)
	_stamp_heraldic_banner_z(st, cx, 50, bz0 + 1, arms, 8, 24)
	_stamp_heraldic_banner_z(st, bx1 - 18, 48, bz0 + 1, arms_r, 6, 22)

	# Carved Golden Sovereign's Throne & Queen-of-Love-and-Beauty Seat on Center Dais!
	for tx: int in [cx - 8, cx + 8]:
		var is_king := (tx < cx)
		var th := 36 if is_king else 33
		st.fill_box_g(Vector3i(tx - 4, 16, bz0 + 6), Vector3i(tx + 4, 22, bz0 + 13), &"gold", 1)
		st.fill_box_g(Vector3i(tx - 3, 23, bz0 + 7), Vector3i(tx + 3, 23, bz0 + 12), &"velvet_royal" if is_king else &"velvet_crimson", 0)
		st.fill_box_g(Vector3i(tx - 4, 22, bz0 + 6), Vector3i(tx + 4, th, bz0 + 7), &"gold", 0)
		st.fill_box_g(Vector3i(tx - 2, th + 1, bz0 + 6), Vector3i(tx + 2, th + 3, bz0 + 7), &"gold", 3)
		st.fill_box_g(Vector3i(tx - 4, 22, bz0 + 7), Vector3i(tx - 4, 26, bz0 + 13), &"gold", 1)
		st.fill_box_g(Vector3i(tx + 4, 22, bz0 + 7), Vector3i(tx + 4, 26, bz0 + 13), &"gold", 1)

	# Scarlet-and-Gold Matte Striped Royal Canopy Roof sloping forward (y = 50..64, §3.4 matte!)
	for lz in range(bz0 - 2, bz1 + 4):
		var t := clampf(float(lz - bz0) / float(bz1 - bz0), 0.0, 1.0)
		var ry := int(round(lerpf(62.0, 50.0, t)))
		for lx in range(bx0 - 2, bx1 + 3):
			var stripe := ((lx / 6) % 2 == 0)
			var grp: StringName = &"velvet_crimson" if stripe else &"gold_brocade"
			st.put_g(lx, ry, lz, grp, 0)
			st.put_g(lx, ry + 1, lz, grp, 1)
			# Scalloped front valance curtain hanging down along front eave
			if lz == bz1 + 3:
				var drop := 4 if ((lx / 4) % 2 == 0) else 2
				for dv in range(1, drop + 1):
					st.put_g(lx, ry - dv, lz, &"gold_brocade" if dv == drop else &"velvet_crimson", 0)
	# Tie roof sides solidly to top posts (0 floaters!)
	for px: int in post_xs:
		st.fill_box_g(Vector3i(px - 1, 50, bz0), Vector3i(px + 1, 62, bz0 + 2), &"oak", 0)
		st.fill_box_g(Vector3i(px - 1, 49, bz1 - 2), Vector3i(px + 1, 52, bz1 + 3), &"oak", 0)

	# 3. Carved Oak Central Tilt-Barrier Draped with Matte Royal Cloth (`x = 20..116, z = 69..72, y = 0..16`)
	for lx in range(20, 117):
		var is_post := (posmod(lx - 20, 16) == 0)
		var bh := 17 if is_post else 14
		st.fill_box_g(Vector3i(lx, 0, 70), Vector3i(lx, bh, 71), &"oak" if is_post else &"plank", 0 if is_post else 1)
		if is_post:
			st.fill_box_g(Vector3i(lx - 1, 18, 69), Vector3i(lx + 1, 19, 72), &"gold", 0)
		else:
			# Matte royal crimson & gold-brocade cloth draped down both sides of the tilt barrier!
			var cg: StringName = &"velvet_crimson" if ((lx / 8) % 2 == 0) else &"velvet_royal"
			st.fill_box_g(Vector3i(lx, 4, 69), Vector3i(lx, 13, 69), cg, 0)
			st.fill_box_g(Vector3i(lx, 4, 72), Vector3i(lx, 13, 72), cg, 0)
			st.put_g(lx, 4, 69, &"gold_brocade", 0)
			st.put_g(lx, 4, 72, &"gold_brocade", 0)
			st.put_g(lx, 14, 69, &"doak", 0)
			st.put_g(lx, 14, 72, &"doak", 0)

	# Outer low whitewashed timber lists boundary rail along South edge (z = 108)
	for lx in range(14, 123):
		if lx >= 56 and lx <= 80:
			continue
		if posmod(lx, 12) == 0:
			st.fill_box_g(Vector3i(lx, 0, 107), Vector3i(lx + 1, 10, 108), &"oak", 0)
			st.put_g(lx, 11, 107, &"brass", 0)
		st.fill_box_g(Vector3i(lx, 8, 107), Vector3i(lx, 9, 108), &"plank", 0)
		st.fill_box_g(Vector3i(lx, 4, 107), Vector3i(lx, 5, 108), &"plank", 1)

	# 4. HERO ACTION: Two Caparisoned Charging Destriers & Lanced Knights in Mid-Tilt with Splintered Coronel Lances!
	# Far-lane Champion Knight (Azure & Gold, Dappled Grey Destrier, charging +X at z = 54)
	_sculpt_jousting_knight_and_charger(st, 42, 0, 54, 1, &"horse_dapple", arms_l, true, true, false)
	# Near-lane Challenger Knight (Crimson & Silver, Blood Bay Destrier, charging -X at z = 88)
	_sculpt_jousting_knight_and_charger(st, 94, 0, 88, -1, &"horse_bay", arms_r, true, true, false)

	# 5. Four Tall Fluttering Heraldic Pennons Flanking the Lists!
	_stamp_pennon_pole(st, 12, 0, 42, 48, arms_l, 1)
	_stamp_pennon_pole(st, 123, 0, 42, 48, arms_r, -1)
	_stamp_pennon_pole(st, 12, 0, 102, 44, arms, 1)
	_stamp_pennon_pole(st, 123, 0, 102, 44, arms, -1)

	st.add_light(Vector3(st.wp(cx, 44, 24)), &"LANTERN", 2.0, 18.0)
	st.door_world_pos = st.wp(cx, 0, 108)
	st.walk_start_world = st.wp(cx, 0, 112)
	st.walk_target_world = st.wp(cx, 0, 70)
	st.anchors["royal_throne"] = st.wp(cx, 24, 18)
	st.anchors["tilt_barrier"] = st.wp(cx, 16, 70)
	st.anchors["knight_left"] = st.wp(42, 34, 54)
	st.anchors["knight_right"] = st.wp(94, 34, 88)


# ===================================================================== 2. Pas d'Armes Fortified Bridge Pavilion

static func _build_pas_darmes_fortified_bridge_pavilion(st: _TourneyBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_peace: Dictionary = st.plan["arms_left"]
	var arms_war: Dictionary = st.plan["arms_war"]
	var lot := st.lot
	var cx := lot.x / 2   # 68

	# 1. Verdant riverbanks divided by a sparkling blue-teal medieval river channel (x = 40..96)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(0, lot.z):
		for lx in range(36, 100):
			var bank_w := int(round(sin(float(lz) * 0.06) * 3.0))
			if lx >= 40 + bank_w and lx <= 95 + bank_w:
				# Deep carved river channel filled with sparkling blue-teal water voxels at y = -1..-4
				for ly in range(-4, 0):
					st.put_g(lx, ly, lz, &"water", posmod(lx / 4 + lz / 5, 3) if ly == -1 else 1)
			elif lx >= 37 + bank_w and lx <= 98 + bank_w:
				st.put_g(lx, -1, lz, &"cobble", posmod(lx + lz, 4))

	# 2. Grand Arched Ashlar Stone River Bridge (`x = 18..118, z = 44..78`, deck at `y = 20`)
	var deck_y := 20
	var bz0 := 44
	var bz1 := 78
	for lx in range(18, 119):
		var dist_c := absf(float(lx - cx))
		# Semicircular masonry bridge arch spanning x = 44..92 over the river!
		var arch_clear_y := 0
		if dist_c < 23.0:
			arch_clear_y = int(round(sqrt(maxf(0.0, 23.0 * 23.0 - dist_c * dist_c)) * 0.72))
		for lz in range(bz0, bz1 + 1):
			# River piers & abutments grounded down to y = 0 (connecting cleanly to ground pad y = -1!)
			var start_y := arch_clear_y if (dist_c < 23.0) else 0
			for ly in range(start_y, deck_y + 1):
				var is_rim := (lz == bz0 or lz == bz1)
				var is_voussoir := (dist_c < 24.5 and ly <= arch_clear_y + 2)
				if ly == deck_y and not is_rim:
					st.put_g(lx, ly, lz, &"cobble", posmod(lx / 2 + lz / 2, 4))
				elif is_voussoir:
					st.put_g(lx, ly, lz, &"limestone", 3 if is_rim else 0)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar" if not is_rim else &"limestone")
	# Cutwater triangular stone piers at x = 40..46 and x = 90..96 projecting upstream/downstream!
	for pier_x: int in [43, 93]:
		for dz in range(1, 7):
			var hw := maxi(1, 4 - dz / 2)
			st.fill_masonry_box(Vector3i(pier_x - hw, 0, bz0 - dz), Vector3i(pier_x + hw, deck_y - 2, bz0 - dz), &"ashlar")
			st.fill_masonry_box(Vector3i(pier_x - hw, 0, bz1 + dz), Vector3i(pier_x + hw, deck_y - 2, bz1 + dz), &"ashlar")
			st.fill_box_g(Vector3i(pier_x - hw, deck_y - 1, bz0 - dz), Vector3i(pier_x + hw, deck_y, bz0 - dz), &"limestone", 3)
			st.fill_box_g(Vector3i(pier_x - hw, deck_y - 1, bz1 + dz), Vector3i(pier_x + hw, deck_y, bz1 + dz), &"limestone", 3)
	# Cobble approach ramps connecting West & East meadow banks smoothly up onto the stone bridge deck!
	for step in range(1, 16):
		var ry := maxi(0, deck_y - step * 20 / 15)
		st.fill_box_g(Vector3i(18 - step, 0, bz0 + 2), Vector3i(18 - step, ry, bz1 - 2), &"cobble", posmod(step, 4))
		st.fill_box_g(Vector3i(118 + step, 0, bz0 + 2), Vector3i(118 + step, ry, bz1 - 2), &"cobble", posmod(step, 4))
	# Stone Bridge Parapets & Crenellated Merlons along both sides (`y = deck_y+1 .. deck_y+9`)
	for lx in range(18, 119):
		var merlon := 2 if ((lx / 6) % 2 == 0) else 0
		st.fill_masonry_box(Vector3i(lx, deck_y + 1, bz0), Vector3i(lx, deck_y + 7 + merlon, bz0 + 2), &"limestone")
		st.fill_masonry_box(Vector3i(lx, deck_y + 1, bz1 - 2), Vector3i(lx, deck_y + 7 + merlon, bz1), &"limestone")
		st.put_g(lx, deck_y + 8 + merlon, bz0 + 1, &"dstone", 0)
		st.put_g(lx, deck_y + 8 + merlon, bz1 - 1, &"dstone", 0)

	# 3. Crimson-and-Cream Striped Timber Challenge Pavilion Spanning the Bridge Center (`x = 46..90, z = 44..78`)!
	var px0 := 46
	var px1 := 90
	for pvx: int in [px0, px1]:
		for pvz: int in [bz0 + 1, bz1 - 1]:
			st.fill_box_g(Vector3i(pvx - 1, deck_y + 1, pvz - 1), Vector3i(pvx + 1, deck_y + 42, pvz + 1), &"oak", 0)
			st.fill_box_g(Vector3i(pvx - 2, deck_y + 40, pvz - 2), Vector3i(pvx + 2, deck_y + 42, pvz + 2), &"gold", 1)
	# Timber eaves lintel frame tying all 4 posts cleanly together (tall clearance so Tenant Champion shines!)
	st.fill_box_g(Vector3i(px0, deck_y + 41, bz0 + 1), Vector3i(px1, deck_y + 43, bz0 + 2), &"doak", 0)
	st.fill_box_g(Vector3i(px0, deck_y + 41, bz1 - 2), Vector3i(px1, deck_y + 43, bz1 - 1), &"doak", 0)
	st.fill_box_g(Vector3i(px0, deck_y + 41, bz0 + 1), Vector3i(px0 + 1, deck_y + 43, bz1 - 1), &"doak", 0)
	st.fill_box_g(Vector3i(px1 - 1, deck_y + 41, bz0 + 1), Vector3i(px1, deck_y + 43, bz1 - 1), &"doak", 0)
	# Pitched Striped Crimson-and-Cream Matte Challenge Pavilion Roof (§3.4 matte!)
	var pav_mid_z := (bz0 + bz1) / 2  # 61
	for lz in range(bz0 - 1, bz1 + 2):
		var dz_m := absi(lz - pav_mid_z)
		var ry := deck_y + 56 - (dz_m * 14) / 18
		for lx in range(px0 - 2, px1 + 3):
			var stripe := ((lx / 5) % 2 == 0)
			var grp: StringName = &"velvet_crimson" if stripe else &"canvas_pavilion"
			st.put_g(lx, ry, lz, grp, 0)
			st.put_g(lx, ry + 1, lz, grp, 1)
			if lz == bz0 - 1 or lz == bz1 + 1:
				var drop := 3 if ((lx / 4) % 2 == 0) else 1
				for dv in range(1, drop + 1):
					st.put_g(lx, ry - dv, lz, &"gold_brocade" if dv == drop else grp, 0)
	# Gilded ridge pole & fluttering tournament pennon crowning the bridge pavilion!
	st.fill_box_g(Vector3i(px0 - 1, deck_y + 57, pav_mid_z), Vector3i(px1 + 1, deck_y + 58, pav_mid_z), &"gold", 0)
	st.fill_box_g(Vector3i(cx, deck_y + 59, pav_mid_z), Vector3i(cx + 1, deck_y + 70, pav_mid_z + 1), &"gold", 0)
	for dist in range(1, 13):
		var hh := maxi(1, 4 - dist / 4)
		for dy in range(-hh, hh + 1):
			st.put_g(cx + 1 + dist, deck_y + 66 + dy, pav_mid_z, &"her_azure" if dy >= 0 else &"her_or", 0)

	# 4. Waiting Armored Tenant Champion Mounted on Ebony Destrier in Full View on the Bridge Deck!
	_sculpt_jousting_knight_and_charger(st, cx, deck_y + 1, pav_mid_z + 2, -1, &"horse_ebony", arms, false, false, true)

	# 5. Oak "Tree of Shields" Displaying Twin Peace (`peace_blunted`) & War (`war_sharp`) Shields! (`x = 22, z = 94`)
	var tx := 22
	var tz := 94
	# Sturdy gnarled oak trunk & buttress roots grounded cleanly on riverbank (y = 0..46)
	for dy in range(0, 44):
		var r := 4 if dy < 8 else (3 if dy < 24 else 2)
		st.fill_box_g(Vector3i(tx - r, dy, tz - r), Vector3i(tx + r, dy, tz + r), &"doak" if dy < 12 else &"oak", posmod(dy, 3))
	# Spreading horizontal oak display boughs holding the twin challenge shields (y = 32..36)
	st.line6_g(Vector3i(tx, 30, tz), Vector3i(tx - 11, 35, tz + 2), &"oak", 0)
	st.line6_g(Vector3i(tx, 31, tz), Vector3i(tx - 11, 36, tz + 2), &"oak", 1)
	st.line6_g(Vector3i(tx, 30, tz), Vector3i(tx + 12, 35, tz + 2), &"oak", 0)
	st.line6_g(Vector3i(tx, 31, tz), Vector3i(tx + 12, 36, tz + 2), &"oak", 1)
	# Lush oak foliage canopy crowned solidly on top of trunk & boughs (0 floaters!)
	st.ell_g(Vector3(tx, 48, tz), Vector3(15.0, 10.0, 12.0), &"oak_leaf")
	st.ell_g(Vector3(tx - 10, 44, tz + 1), Vector3(9.5, 7.5, 8.5), &"oak_leaf")
	st.ell_g(Vector3(tx + 10, 44, tz + 1), Vector3(9.5, 7.5, 8.5), &"oak_leaf")
	# Iron suspension chains connecting oak boughs directly into the twin Peace & War shields!
	st.fill_box_g(Vector3i(tx - 8, 27, tz + 1), Vector3i(tx - 8, 37, tz + 2), &"iron", 0)
	st.fill_box_g(Vector3i(tx + 9, 27, tz + 1), Vector3i(tx + 9, 37, tz + 2), &"iron", 0)
	# Left Shield: Peace / Blunted Coronel Shield (Azure & Gold, 100% RoT!)
	_stamp_painted_shield_z(st, tx - 8, 22, tz + 3, arms_peace, 5, 6, 1)
	# Right Shield: War / Sharp Steel Challenge Shield (Sable, Argent & Gules, 100% RoT!)
	_stamp_painted_shield_z(st, tx + 9, 22, tz + 3, arms_war, 5, 6, 1)

	# 6. East Bridgehead Oak Weapon-Rack of Blunted Coronel Lances & Rebated Tourney Swords! (`x = 110, z = 94`)
	var rx := 110
	var rz := 94
	st.fill_box_g(Vector3i(rx - 10, 0, rz - 4), Vector3i(rx + 10, 2, rz + 4), &"doak", 0)
	st.fill_box_g(Vector3i(rx - 9, 2, rz - 2), Vector3i(rx - 8, 24, rz), &"oak", 0)
	st.fill_box_g(Vector3i(rx + 8, 2, rz - 2), Vector3i(rx + 9, 24, rz), &"oak", 0)
	st.fill_box_g(Vector3i(rx - 9, 10, rz - 2), Vector3i(rx + 9, 12, rz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(rx - 9, 22, rz - 2), Vector3i(rx + 9, 24, rz + 1), &"oak", 0)
	# 4 Blunted Coronel Lances leaning solidly in rack
	for li in 4:
		var lx := rx - 7 + li * 4
		st.fill_box_g(Vector3i(lx, 2, rz), Vector3i(lx + 1, 38, rz), &"ash_shaft", posmod(li, 3))
		st.fill_box_g(Vector3i(lx - 1, 39, rz - 1), Vector3i(lx + 2, 41, rz + 1), &"steel", 3)  # Blunt 3-prong coronel!
		st.fill_box_g(Vector3i(lx - 1, 14, rz - 1), Vector3i(lx + 2, 16, rz + 1), &"steel", 0)  # Vamplate
	# 3 Rebated Steel Tourney Swords mounted solidly on front rack rail (6-connected at z = rz+1..rz+2!)
	for si in 3:
		var sx := rx - 5 + si * 5
		st.fill_box_g(Vector3i(sx, 2, rz + 2), Vector3i(sx, 18, rz + 2), &"steel", 0)
		st.fill_box_g(Vector3i(sx, 10, rz + 1), Vector3i(sx, 12, rz + 2), &"steel", 1)
		st.fill_box_g(Vector3i(sx - 2, 18, rz + 1), Vector3i(sx + 2, 19, rz + 2), &"brass", 0)
		st.fill_box_g(Vector3i(sx, 19, rz + 1), Vector3i(sx, 22, rz + 2), &"leather", 0)
		st.put_g(sx, 23, rz + 2, &"gold", 0)

	# 7. Heraldic Bridgehead Standards on both North banks
	_stamp_pennon_pole(st, 18, 0, 22, 46, arms_peace, 1)
	_stamp_pennon_pole(st, 118, 0, 22, 46, arms_war, -1)

	st.add_light(Vector3(st.wp(cx, deck_y + 24, pav_mid_z)), &"LANTERN", 2.1, 18.0)
	st.door_world_pos = st.wp(cx, 0, 108)
	st.walk_start_world = st.wp(cx, 0, 112)
	st.walk_target_world = st.wp(cx, deck_y + 1, pav_mid_z)
	st.anchors["tree_of_shields"] = st.wp(tx, 22, tz + 3)
	st.anchors["tenant_champion"] = st.wp(cx, deck_y + 30, pav_mid_z)
	st.anchors["weapon_rack"] = st.wp(rx, 16, rz)


# ===================================================================== 3. Grand Melee Bohurt Arena Enclosure

static func _build_grand_melee_bohurt_arena_enclosure(st: _TourneyBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_blue: Dictionary = st.plan["arms_left"]
	var arms_red: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2  # 66
	var cz := 64

	# 1. Emerald turf rim + Octagonal sandy melee arena floor
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(12, lot.z - 8):
		for lx in range(10, lot.x - 10):
			var adx := absi(lx - cx)
			var adz := absi(lz - cz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct <= 52:
				st.put_g(lx, -1, lz, &"arena_sand", posmod(lx / 2 + lz / 2, 4))

	# 2. Palisaded Octagonal Tourney Field Fence (`oct = 50..53`, open South entry gate for camera sightline!)
	for lz in range(12, lot.z - 6):
		for lx in range(8, lot.x - 8):
			var adx := absi(lx - cx)
			var adz := absi(lz - cz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct >= 50 and oct <= 53:
				if lz > cz + 30 and absi(lx - cx) <= 18:
					continue  # Open South ceremonial entry gate!
				var is_stake := ((lx + lz) % 3 == 0)
				var fh := 17 if is_stake else 14
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, fh, lz), &"oak" if is_stake else &"plank", posmod(lx + lz, 3))
				if is_stake:
					st.put_g(lx, fh + 1, lz, &"doak", 0)
				st.put_g(lx, 12, lz, &"doak", 0)
	# Twin carved gateposts at South entrance
	for gx: int in [cx - 19, cx + 19]:
		st.fill_box_g(Vector3i(gx - 2, 0, cz + 38), Vector3i(gx + 2, 22, cz + 42), &"oak", 0)
		st.fill_box_g(Vector3i(gx - 2, 23, cz + 38), Vector3i(gx + 2, 25, cz + 42), &"gold", 0)

	# 3. Marshal's Elevated Wooden Judge Tower (`x = 50..82, z = 10..32, y = 0..64`)!
	var tx0 := 50
	var tx1 := 82
	var tz0 := 10
	var tz1 := 32
	for px: int in [tx0 + 1, tx1 - 1]:
		for pz: int in [tz0 + 1, tz1 - 1]:
			st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, 56, pz + 1), &"oak", 0)
	# Cross-braced lower tower frame & stepped timber stair
	st.line6_g(Vector3i(tx0 + 1, 2, tz1 - 1), Vector3i(tx1 - 1, 28, tz1 - 1), &"doak", 0)
	st.line6_g(Vector3i(tx1 - 1, 2, tz1 - 1), Vector3i(tx0 + 1, 28, tz1 - 1), &"doak", 0)
	st.fill_box_g(Vector3i(tx0, 28, tz0), Vector3i(tx1, 30, tz1), &"plank", 0)
	# Draped Judge's Gallery Rail + Marshal's Banner!
	st.fill_box_g(Vector3i(tx0, 31, tz1 - 1), Vector3i(tx1, 39, tz1), &"oak", 1)
	st.fill_box_g(Vector3i(tx0 + 1, 31, tz1 + 1), Vector3i(tx1 - 1, 38, tz1 + 1), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(tx0 + 1, 31, tz1 + 1), Vector3i(tx1 - 1, 31, tz1 + 1), &"gold_brocade", 0)
	st.fill_box_g(Vector3i(tx0 + 1, 38, tz1 + 1), Vector3i(tx1 - 1, 38, tz1 + 1), &"gold_brocade", 0)
	_stamp_heraldic_banner_z(st, cx, 36, tz1, arms, 6, 18)
	# Marshal's Carved Podium & Brass Baton inside elevated judge gallery
	st.fill_box_g(Vector3i(cx - 4, 31, tz1 - 6), Vector3i(cx + 4, 41, tz1 - 2), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 3, 42, tz1 - 5), Vector3i(cx + 3, 42, tz1 - 3), &"parchment", 0)
	st.fill_box_g(Vector3i(cx + 2, 43, tz1 - 4), Vector3i(cx + 5, 43, tz1 - 4), &"gold", 0)
	# Pitched Slate Watch Roof atop Judge Tower (`y = 52..66`)
	for lz in range(tz0 - 2, tz1 + 3):
		var dz_m := absi(lz - (tz0 + tz1) / 2)
		var ry := 64 - (dz_m * 12) / 13
		for lx in range(tx0 - 2, tx1 + 3):
			st.put_g(lx, ry, lz, &"slate", posmod(lx / 3 + lz / 2, 4))
			st.put_g(lx, ry + 1, lz, &"slate", 0)
	st.fill_box_g(Vector3i(tx0 - 2, 65, (tz0 + tz1) / 2), Vector3i(tx1 + 2, 66, (tz0 + tz1) / 2), &"gold", 0)

	# 4. Raised Surrender-Rope Barrier Across Center Arena (`x = 34..98, z = 62`)!
	for bx: int in [34, 66, 98]:
		st.fill_box_g(Vector3i(bx - 1, 0, 61), Vector3i(bx + 1, 16, 63), &"oak", 0)
		st.fill_box_g(Vector3i(bx - 1, 17, 61), Vector3i(bx + 1, 18, 63), &"brass", 0)
	# Taut matte hemp surrender rope + white truce-cloth hung over center bollard (§3.4!)
	st.line6_g(Vector3i(34, 14, 62), Vector3i(66, 12, 62), &"rope", 0)
	st.line6_g(Vector3i(34, 15, 62), Vector3i(66, 13, 62), &"rope", 1)
	st.line6_g(Vector3i(66, 12, 62), Vector3i(98, 14, 62), &"rope", 0)
	st.line6_g(Vector3i(66, 13, 62), Vector3i(98, 15, 62), &"rope", 1)
	st.fill_box_g(Vector3i(64, 9, 63), Vector3i(68, 15, 63), &"linen_cream", 0)

	# 5. Opposing Heraldic War-Banners: Blue-and-Gold (West) vs Crimson-and-White (East) Teams!
	_stamp_pennon_pole(st, 22, 0, 44, 52, arms_blue, 1)
	_stamp_pennon_pole(st, 20, 0, 68, 48, arms_blue, 1)
	_stamp_pennon_pole(st, 110, 0, 44, 52, arms_red, -1)
	_stamp_pennon_pole(st, 112, 0, 68, 48, arms_red, -1)
	# Team Painted Shields mounted on arena corner timber stands
	st.fill_box_g(Vector3i(35, 0, 44), Vector3i(37, 16, 46), &"oak", 0)
	_stamp_painted_shield_z(st, 36, 14, 47, arms_blue, 5, 6, 1)
	st.fill_box_g(Vector3i(95, 0, 44), Vector3i(97, 16, 46), &"oak", 0)
	_stamp_painted_shield_z(st, 96, 14, 47, arms_red, 5, 6, 1)

	# 6. Dented Tourney Helms & Flanged Mace Rack (West Foreground `x = 30..44, z = 82..92`)!
	st.fill_box_g(Vector3i(28, 0, 82), Vector3i(46, 10, 90), &"doak", 0)
	st.fill_box_g(Vector3i(29, 11, 83), Vector3i(45, 11, 89), &"plank", 0)
	_stamp_crested_great_helm(st, 33, 12, 86, &"her_azure", true)
	_stamp_crested_great_helm(st, 41, 12, 86, &"her_gules", false)
	# Visible battle dent scar on second helm + flanged tourney maces resting beside helms!
	st.put_g(42, 16, 88, &"steel_dark", 2)
	for mi in 3:
		var mx := 31 + mi * 6
		st.fill_box_g(Vector3i(mx, 12, 83), Vector3i(mx, 20, 83), &"oak", 0)
		st.fill_box_g(Vector3i(mx - 1, 20, 82), Vector3i(mx + 1, 23, 84), &"steel", 1)

	# 7. Heraldic Trumpeter Stand with Brass Fanfare Horns (East Foreground `x = 88..104, z = 80..94`)!
	st.fill_box_g(Vector3i(88, 0, 80), Vector3i(104, 14, 94), &"oak", 0)
	st.fill_box_g(Vector3i(89, 15, 81), Vector3i(103, 15, 93), &"plank", 0)
	st.fill_box_g(Vector3i(88, 16, 93), Vector3i(104, 24, 94), &"velvet_royal", 0)
	st.fill_box_g(Vector3i(88, 24, 93), Vector3i(104, 24, 94), &"gold_brocade", 0)
	# 3 Brass Fanfare Trumpets mounted on horn-rack with hanging heraldic tabards!
	for ti in 3:
		var tx := 91 + ti * 5
		st.fill_box_g(Vector3i(tx, 16, 86), Vector3i(tx, 30, 86), &"oak", 1)
		st.line6_g(Vector3i(tx, 29, 86), Vector3i(tx, 32, 95), &"brass", 0)
		st.fill_box_g(Vector3i(tx - 1, 31, 95), Vector3i(tx + 1, 33, 96), &"gold", 0)
		st.fill_box_g(Vector3i(tx - 1, 24, 90), Vector3i(tx + 1, 29, 91), &"her_or" if ti % 2 == 0 else &"her_gules", 0)

	st.add_light(Vector3(st.wp(cx, 44, 28)), &"LANTERN", 2.0, 18.0)
	st.door_world_pos = st.wp(cx, 0, cz + 40)
	st.walk_start_world = st.wp(cx, 0, cz + 46)
	st.walk_target_world = st.wp(cx, 0, cz)
	st.anchors["judge_tower"] = st.wp(cx, 42, 26)
	st.anchors["surrender_rope"] = st.wp(cx, 14, 62)
	st.anchors["helm_mace_rack"] = st.wp(37, 16, 86)
	st.anchors["trumpeter_stand"] = st.wp(96, 26, 88)


# ===================================================================== 4. Herald's Roll-of-Arms & Ransom Tent

static func _build_heralds_roll_of_arms_and_ransom_tent(st: _TourneyBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var arms_w: Dictionary = st.plan["arms_war"]
	var lot := st.lot
	var cx := lot.x / 2  # 66

	# 1. Lush tournament lawn + Raised oak plank pavilion floor (`x = 16..116, z = 14..94`)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(14, 96):
		for lx in range(16, 117):
			var is_carpet := (lx >= cx - 16 and lx <= cx + 16 and lz >= 20 and lz <= 92)
			if is_carpet:
				st.put_g(lx, -1, lz, &"velvet_crimson" if absi(lx - cx) < 14 else &"gold_brocade", 0)
			else:
				st.put_g(lx, -1, lz, &"plank", posmod(lx / 4 + lz / 2, 4))

	# 2. Cutaway Crimson-and-Cream Striped Royal Pavilion (§3.4 Matte!)
	var tx0 := 16
	var tx1 := 116
	var tz0 := 14
	var tz1 := 92
	var eave_y := 48
	# Timber corner & ridge posts grounded firmly on y = 0
	for px: int in [tx0, cx, tx1]:
		st.fill_box_g(Vector3i(px - 1, 0, tz0), Vector3i(px + 1, eave_y + 18, tz0 + 2), &"oak", 0)
	for px: int in [tx0, tx1]:
		st.fill_box_g(Vector3i(px - 1, 0, tz1 - 2), Vector3i(px + 1, eave_y, tz1), &"oak", 0)
		# Taut matte hemp guy-ropes anchored cleanly to outer oak ground pegs (0 floaters!)
		var peg_x := tx0 - 10 if px == tx0 else tx1 + 10
		st.fill_box_g(Vector3i(peg_x, 0, tz1 - 2), Vector3i(peg_x, 4, tz1 - 1), &"doak", 0)
		st.line6_g(Vector3i(px, eave_y - 2, tz1 - 1), Vector3i(peg_x, 3, tz1 - 1), &"rope", 0)
		st.fill_box_g(Vector3i(peg_x, 0, tz0 + 18), Vector3i(peg_x, 4, tz0 + 19), &"doak", 0)
		st.line6_g(Vector3i(px, eave_y - 2, tz0 + 18), Vector3i(peg_x, 3, tz0 + 18), &"rope", 0)

	# Striped Crimson-and-Cream Matte Back & Partial Side Tent Walls (South fully open for cutaway inspection!)
	for ly in range(0, eave_y + 1):
		for lx in range(tx0, tx1 + 1):
			var stripe := ((lx / 6) % 2 == 0)
			var grp: StringName = &"velvet_crimson" if stripe else &"canvas_pavilion"
			if ly <= 2:
				grp = &"gold_brocade"
			st.put_g(lx, ly, tz0, grp, 0)
			st.put_g(lx, ly, tz0 + 1, grp, 1)
		for lz in range(tz0, tz0 + 48):
			var stripe_z := ((lz / 6) % 2 == 0)
			var grp_z: StringName = &"velvet_crimson" if stripe_z else &"canvas_pavilion"
			if ly <= 2:
				grp_z = &"gold_brocade"
			st.put_g(tx0, ly, lz, grp_z, 0)
			st.put_g(tx0 + 1, ly, lz, grp_z, 1)
			st.put_g(tx1, ly, lz, grp_z, 0)
			st.put_g(tx1 - 1, ly, lz, grp_z, 1)

	# High Pitched Striped Royal Pavilion Roof Over Back Half (`z = 12..62`, leaving front glowing sunlit & open!)
	for lz in range(tz0 - 2, tz0 + 48):
		for lx in range(tx0 - 2, tx1 + 3):
			var dx_m := absi(lx - cx)
			var ry := eave_y + 22 - (dx_m * 22) / 52
			var stripe := ((lx / 6) % 2 == 0)
			var grp: StringName = &"velvet_crimson" if stripe else &"canvas_pavilion"
			st.put_g(lx, ry, lz, grp, 0)
			st.put_g(lx, ry + 1, lz, grp, 1)
			if lz == tz0 + 47:
				# Scalloped golden fringe border along cutaway roof arch!
				var drop := 3 if ((lx / 4) % 2 == 0) else 1
				for dv in range(1, drop + 1):
					st.put_g(lx, ry - dv, lz, &"gold_brocade" if dv == drop else grp, 0)
	# Central ridge pole + gilded finial orb & fluttering royal pennon at roof crest!
	st.fill_box_g(Vector3i(cx - 1, eave_y + 18, tz0), Vector3i(cx + 1, eave_y + 24, tz0 + 46), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 2, eave_y + 24, tz0 + 20), Vector3i(cx + 2, eave_y + 29, tz0 + 24), &"gold", 0)
	st.fill_box_g(Vector3i(cx, eave_y + 30, tz0 + 22), Vector3i(cx, eave_y + 36, tz0 + 22), &"gold", 3)

	# Hanging Royal King-of-Arms Wall Banner Centered Inside Tent Back Wall!
	_stamp_heraldic_banner_z(st, cx, 46, tz0 + 1, arms, 9, 26)

	# 3. King-of-Arms Inspection Lectern Bearing Open Illuminated Roll-of-Arms (`x = 66, z = 48`)!
	var lx_c := cx
	var lz_c := 48
	st.fill_box_g(Vector3i(lx_c - 7, 0, lz_c - 4), Vector3i(lx_c + 7, 3, lz_c + 4), &"doak", 0)
	st.fill_box_g(Vector3i(lx_c - 4, 3, lz_c - 3), Vector3i(lx_c + 4, 21, lz_c + 3), &"oak", 0)
	# Sloped lectern desk draped in royal blue velvet + wide open illuminated parchment Roll-of-Arms!
	st.fill_box_g(Vector3i(lx_c - 10, 20, lz_c - 5), Vector3i(lx_c + 10, 23, lz_c + 5), &"doak", 0)
	st.fill_box_g(Vector3i(lx_c - 10, 14, lz_c + 5), Vector3i(lx_c + 10, 22, lz_c + 6), &"velvet_royal", 0)
	st.fill_box_g(Vector3i(lx_c - 10, 14, lz_c + 6), Vector3i(lx_c + 10, 14, lz_c + 6), &"gold_brocade", 0)
	# Open vellum folio with miniature illuminated heraldic emblems & scarlet wax seal!
	st.fill_box_g(Vector3i(lx_c - 8, 24, lz_c - 4), Vector3i(lx_c + 8, 24, lz_c + 4), &"parchment", 0)
	st.fill_box_g(Vector3i(lx_c - 6, 25, lz_c - 2), Vector3i(lx_c - 3, 25, lz_c + 1), &"her_azure", 0)
	st.fill_box_g(Vector3i(lx_c - 5, 25, lz_c - 1), Vector3i(lx_c - 4, 25, lz_c), &"her_or", 0)
	st.fill_box_g(Vector3i(lx_c + 2, 25, lz_c - 2), Vector3i(lx_c + 5, 25, lz_c + 1), &"her_gules", 0)
	st.fill_box_g(Vector3i(lx_c + 3, 25, lz_c - 1), Vector3i(lx_c + 4, 25, lz_c), &"her_argent", 0)
	st.put_g(lx_c + 6, 25, lz_c + 3, &"velvet_crimson", 0)  # Scarlet King-of-Arms wax seal!

	# 4. Rows of Mounted Painted Heraldic Shields & Crested Great-Helms (West & East Display Racks)!
	var rack_specs := [
		{"x": 30, "z": 36, "arms_a": arms_l, "arms_b": arms,   "plume_a": &"her_azure", "plume_b": &"her_or"},
		{"x": 102,"z": 36, "arms_a": arms_r, "arms_b": arms_w, "plume_a": &"her_gules", "plume_b": &"her_argent"},
	]
	for rs: Dictionary in rack_specs:
		var rx := int(rs["x"])
		var rz := int(rs["z"])
		# Stepped oak trophy stand
		st.fill_box_g(Vector3i(rx - 10, 0, rz - 4), Vector3i(rx + 10, 14, rz + 4), &"doak", 0)
		st.fill_box_g(Vector3i(rx - 9, 15, rz - 3), Vector3i(rx + 9, 15, rz + 3), &"oak", 1)
		st.fill_box_g(Vector3i(rx - 10, 15, rz - 4), Vector3i(rx + 10, 32, rz - 2), &"oak", 0)
		# Twin Painted 100% RoT Heater Shields mounted proudly across stand front
		_stamp_painted_shield_z(st, rx - 5, 11, rz + 5, rs["arms_a"] as Dictionary, 4, 5, 1)
		_stamp_painted_shield_z(st, rx + 5, 11, rz + 5, rs["arms_b"] as Dictionary, 4, 5, 1)
		# Twin Polished Steel Crested Great-Helms resting atop the rack shelf!
		_stamp_crested_great_helm(st, rx - 5, 16, rz, rs["plume_a"] as StringName, true)
		_stamp_crested_great_helm(st, rx + 5, 16, rz, rs["plume_b"] as StringName, true)

	# 5. Iron Ransom-Chest Brimming with Gleaming Silver & Gold Coin! (West Foreground `x = 34, z = 68`)
	var rcx := 34
	var rcz := 68
	# Heavy banded oak-and-iron strongbox base (y = 0..10 so overflowing coin mound shines prominently!)
	st.fill_box_g(Vector3i(rcx - 10, 0, rcz - 6), Vector3i(rcx + 10, 10, rcz + 6), &"doak", 0)
	for strap_x: int in [rcx - 9, rcx - 3, rcx + 3, rcx + 9]:
		st.fill_box_g(Vector3i(strap_x, 0, rcz - 6), Vector3i(strap_x, 10, rcz + 6), &"iron", 0)
	st.fill_box_g(Vector3i(rcx - 2, 5, rcz + 6), Vector3i(rcx + 2, 9, rcz + 7), &"gold", 0)  # Brass lock hasp!
	# Hinged domed lid propped open at back (`z = rcz - 7..-5, y = 11..22`)
	st.fill_box_g(Vector3i(rcx - 10, 10, rcz - 7), Vector3i(rcx + 10, 21, rcz - 5), &"doak", 1)
	for strap_x: int in [rcx - 9, rcx, rcx + 9]:
		st.fill_box_g(Vector3i(strap_x, 10, rcz - 7), Vector3i(strap_x, 21, rcz - 5), &"iron", 0)
	# Overflowing gleaming mound of silver & gold ransom coins heaped high above chest rim!
	for lx in range(rcx - 9, rcx + 10):
		for lz in range(rcz - 4, rcz + 5):
			var mound := maxi(1, 7 - (absi(lx - rcx) / 2 + absi(lz - rcz) / 2))
			for dy in range(0, mound + 1):
				var is_gold := ((lx * 3 + lz * 5 + dy) % 3 == 0)
				st.put_g(lx, 10 + dy, lz, &"gold" if is_gold else &"silver_coin", posmod(lx + lz, 4))

	# 6. Weapon-Inspection Table with Brass Weapon-Bluntness Gauge! (East Foreground `x = 96, z = 68`)
	var wx := 96
	var wz := 68
	# Oak table legs & plank top (y = 0..14)
	for lx_o: int in [-10, 10]:
		for lz_o: int in [-6, 6]:
			st.fill_box_g(Vector3i(wx + lx_o - 1, 0, wz + lz_o - 1), Vector3i(wx + lx_o + 1, 13, wz + lz_o + 1), &"doak", 0)
	st.fill_box_g(Vector3i(wx - 12, 13, wz - 8), Vector3i(wx + 12, 14, wz + 8), &"plank", 0)
	# Standing Brass Weapon-Bluntness Ring Gauge mounted solidly on table!
	st.fill_box_g(Vector3i(wx - 8, 15, wz - 2), Vector3i(wx - 2, 16, wz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(wx - 7, 17, wz), Vector3i(wx - 6, 25, wz), &"brass", 0)
	st.fill_box_g(Vector3i(wx - 3, 17, wz), Vector3i(wx - 2, 25, wz), &"brass", 0)
	st.fill_box_g(Vector3i(wx - 7, 25, wz), Vector3i(wx - 2, 26, wz), &"gold", 0)  # Top gauge notch arch!
	# Legal 3-pronged Blunted Coronel Tip beside Confiscated Illegal Sharp War-Point (red seal)!
	st.fill_box_g(Vector3i(wx + 1, 15, wz - 3), Vector3i(wx + 8, 15, wz - 3), &"ash_shaft", 0)
	st.fill_box_g(Vector3i(wx + 8, 15, wz - 4), Vector3i(wx + 10, 16, wz - 2), &"steel", 3)  # Legal blunt coronel
	st.fill_box_g(Vector3i(wx + 1, 15, wz + 3), Vector3i(wx + 9, 15, wz + 3), &"steel_dark", 0)
	st.fill_box_g(Vector3i(wx + 9, 15, wz + 3), Vector3i(wx + 11, 15, wz + 3), &"steel", 3)  # Confiscated sharp point!
	st.fill_box_g(Vector3i(wx + 4, 16, wz + 2), Vector3i(wx + 6, 16, wz + 4), &"velvet_crimson", 0)  # Marshal felony tag!

	# 7. Warm Tabletop Brass Pavilion Lanterns (grounded cleanly on lectern flanks & tables!)
	for lpos: Vector3i in [Vector3i(lx_c - 10, 24, lz_c - 3), Vector3i(lx_c + 10, 24, lz_c - 3), Vector3i(wx - 10, 15, wz - 6)]:
		st.fill_box_g(lpos, lpos + Vector3i(1, 0, 1), &"brass", 0)
		st.fill_box_g(lpos + Vector3i(0, 1, 0), lpos + Vector3i(1, 3, 1), &"lamp", 0)
		st.fill_box_g(lpos + Vector3i(0, 4, 0), lpos + Vector3i(1, 4, 1), &"brass", 1)
		st.add_light(Vector3(st.wp(lpos.x, lpos.y + 3, lpos.z)), &"LANTERN", 2.0, 16.0)

	st.door_world_pos = st.wp(cx, 0, 96)
	st.walk_start_world = st.wp(cx, 0, 106)
	st.walk_target_world = st.wp(cx, 0, 56)
	st.anchors["roll_lectern"] = st.wp(lx_c, 25, lz_c)
	st.anchors["ransom_chest"] = st.wp(rcx, 16, rcz)
	st.anchors["bluntness_gauge"] = st.wp(wx - 5, 22, wz)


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

class _TourneyBuildState:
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

	func tube_g(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
		var seg_len := a.distance_to(b)
		var steps := maxi(2, int(ceil(seg_len * 2.5)))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var c := a.lerp(b, t)
			var r := lerpf(ra, rb, t)
			ell_g(c, Vector3(r, r, r), group)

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

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 2.0, rng := 14.0) -> void:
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
			"palette_audit": TournamentVoxelBuilder.audit_palette(pal),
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
		res["hash"] = TournamentVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
