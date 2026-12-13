class_name ChivalryOrderVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Knightly Chivalric Orders, Squirehood Training Yards,
## Candlelit Vigil Chapels of Arms & Judicial Trial-by-Combat Lists (`game/combat/chivalry/`).
##
## Exact 4 noble-chivalric medieval voxel dioramas (1/16 m Barony voxel scale, 4-way cardinal facing):
##   1. `commandery_chapter_hall`       — Vaulted stone knightly chapter house with a massive
##                                        octagonal oak Round Table surrounded by 8 carved high chairs,
##                                        hanging 100% RoT Order banners (STYLE_RULES §3.4 matte!),
##                                        sword-and-shield trophy racks & wrought-iron wheel chandelier.
##   2. `vigil_chapel_of_arms`          — Hushed Gothic stone knight's vigil chapel lit by tall beeswax
##                                        altar tapers, polished full-plate harness & broadsword laid
##                                        across a carved alabaster vigil altar before stained-glass
##                                        lancet windows & kneeling oak prie-dieu.
##   3. `lists_of_judicial_combat`      — Sand-strewn timber-fenced judicial dueling arena flanked by
##                                        the Marshal's heraldic podium, opposing weapon-rack pavilions
##                                        (poleaxe, longsword, kite shield), royal spectators' box &
##                                        live freestanding heraldic standards.
##   4. `squire_quintain_training_yard` — Packed-earth castle bailey yard featuring a pivoted oak
##                                        jousting quintain post with painted target shield & burlap
##                                        counterweight sandbag, straw pell sword-post, lance rack &
##                                        armourer's maintenance bench with stone grindwheel.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Order banners & escutcheons
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"commandery_chapter_hall",
	&"vigil_chapel_of_arms",
	&"lists_of_judicial_combat",
	&"squire_quintain_training_yard",
]

const LOT_SIZES := {
	&"commandery_chapter_hall":       Vector3i(128, 92, 118),
	&"vigil_chapel_of_arms":          Vector3i(124, 96, 114),
	&"lists_of_judicial_combat":      Vector3i(132, 86, 118),
	&"squire_quintain_training_yard": Vector3i(124, 82, 112),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, velvet, altar frontal, pavilion canvas, burlap sandbag, rope & heraldic fabric group
## strictly audited against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"velvet_crimson",
	&"velvet_royal",
	&"linen_altar",
	&"gold_brocade",
	&"canvas_pavilion",
	&"burlap_sandbag",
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

## Curated noble-chivalric medieval palette (~164 entries including 7 HeraldryGenerator tinctures, < 255).
const _CHIVALRY_PALETTE_GROUPS := [
	# Castle masonry, alabaster, arena sand, bailey earth & flagstones (40)
	[&"grass",           ["#527834", "#44662a", "#60893e", "#385622"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"packed_earth",    ["#7b6246", "#6a533a", "#8c7254", "#584430"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"arena_sand",      ["#d9bc86", "#c9aa72", "#e5cb98", "#b69760"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"limestone",       ["#d6ccb8", "#c5baa4", "#b2a58e", "#e4dcc9"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#a8a092", "#968e80", "#827b6e", "#bab2a4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"alabaster",       ["#f4efe4", "#e6dfd0", "#d4cbb8", "#fbf8f0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",          ["#5d5852", "#4c4842", "#6f6962"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",           ["#46505a", "#38414a", "#57626e", "#2c343c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8e8578", "#7b7366"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"whetstone",       ["#98968e", "#828078", "#6c6a64"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#2c2926", "#22201d", "#36332f"],            0.0, false, VoxelPalette.Surface.STONE],

	# Carved oak joinery, Round Table planks, ash lances, straw pell & leather (24)
	[&"oak",             ["#745030", "#604126", "#4c331c", "#88603c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#442d1a", "#342112", "#26170c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#9a6f44", "#855e38", "#704d2c", "#ad8154"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"ash_shaft",       ["#c4a06c", "#ad8b5a", "#947448"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",         ["#6a4024", "#54311a", "#3f2412"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw",           ["#dfc05e", "#caa846", "#b29034", "#edd278"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wax",             ["#f6eed8", "#e2d6b8"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"parchment",       ["#f5ecd2", "#dccfb0", "#c4b492"],            0.0, false, VoxelPalette.Surface.MATTE],

	# Knightly metals: mirror-polished cool knightly steel, dark articulated joints, wrought iron, brass, gold, quench water (22)
	[&"steel",           ["#b6c4d4", "#92a3b8", "#6d7d92", "#dce6f2"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_dark",      ["#4f5a68", "#3a434f", "#28303a"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",            ["#484c54", "#373a42", "#262930", "#5d626c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#e2b444", "#c4942d", "#9b721c", "#f4cc66"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fde476", "#e8bd38", "#be901a", "#fff2a8"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"water",           ["#3a88b2", "#286e96", "#60acd0"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Velvet, Altar Linen, Pavilion Canvas & Burlap (STRICT STYLE_RULES §3.4!) (23)
	[&"velvet_crimson",  ["#9e1f24", "#bc2e32", "#721216"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1d3e7a", "#2e5498", "#122954"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_altar",     ["#f6f1e4", "#e5decb", "#cec6b2"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_brocade",    ["#d8ae38", "#ecc85a", "#a67e1c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canvas_pavilion", ["#ece2cc", "#d8ccb2", "#c0b498"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap_sandbag",  ["#a68b5e", "#8d734a", "#745d3a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",            ["#b09666", "#90784e"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d4a62e", "#eed468", "#9c7618"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Stained-Glass Lancets, Altar & Chandelier Flames, Hearth Embers (14)
	[&"stained_ruby",    ["#c61c2a", "#e83844"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_cobalt",  ["#1c4ecc", "#4078ee"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_gold",    ["#e6aa1e", "#f8d04e"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_emerald", ["#189c46", "#3cc66a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_flame",    ["#ffec8e", "#ff9e24"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember",           ["#ff7c1c", "#d63c10"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",            ["#ffe47c", "#ffb63a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"chapter_hall", "round_table", "commandery", "chapter_house":
			return &"commandery_chapter_hall"
		"vigil_chapel", "chapel", "vigil", "vigil_of_arms":
			return &"vigil_chapel_of_arms"
		"lists", "judicial_lists", "trial_by_combat", "dueling_arena":
			return &"lists_of_judicial_combat"
		"quintain", "training_yard", "squire_yard", "pell":
			return &"squire_quintain_training_yard"
	return &"commandery_chapter_hall"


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
static func make_chivalry_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"chivalric_orders"
	for row: Array in _CHIVALRY_PALETTE_GROUPS:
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


static func _resolve_order_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Order of the Gilded Spur", "culture": "imperial", "division": "chevron", "f1": "azure", "f2": "or", "charge": "lion", "ct": "gules"},
		{"name": "Knights of the Ashen Vigil", "culture": "imperial", "division": "cross", "f1": "sable", "f2": "argent", "charge": "crown", "ct": "gules"},
		{"name": "Company of the Silver Gauntlet", "culture": "hearthfolk", "division": "per_pale", "f1": "gules", "f2": "vert", "charge": "tower", "ct": "argent"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("commandery_id", p_seed * 29 + 503 + fallback_idx * 41), p_seed * 29 + 503 + fallback_idx * 41)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "chivalric_order",
		"entity_name": String(spec.get("order_name", df["name"])),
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


## Pure deterministic planner for all 4 noble-chivalric medieval voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"commandery_chapter_hall")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 9101))), 9101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(128, 92, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_order_arms(spec, p_seed, "arms", 0)
	var arms_left := _resolve_order_arms(spec, p_seed + 17, "arms_left", 1)
	var arms_right := _resolve_order_arms(spec, p_seed + 31, "arms_right", 2)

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
		"order_name": String(arms.get("entity_name", "Order of the Gilded Spur")),
	}


## Builds the planned chivalric diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_chivalry_palette()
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
		var st := _ChivalryBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ChivalryBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _ChivalryBuildState) -> void:
	match did:
		&"commandery_chapter_hall":
			_build_commandery_chapter_hall(st)
		&"vigil_chapel_of_arms":
			_build_vigil_chapel_of_arms(st)
		&"lists_of_judicial_combat":
			_build_lists_of_judicial_combat(st)
		&"squire_quintain_training_yard":
			_build_squire_quintain_training_yard(st)


# ===================================================================== Shared Architectural & Heraldic Stamps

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


static func _stamp_heraldic_wall_banner(
	st: _ChivalryBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 24,
	inverted: bool = false
) -> void:
	# Wrought-iron crossbar & projecting wall brackets anchored solidly into z_wall
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	for rx: int in [cx - half_w + 1, cx - half_w / 2, cx, cx + half_w / 2, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 6
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := top_y - 1 - v
		var sv := (field_h - 1 - v) if (inverted and v < field_h) else v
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
				var ny := (clampi(sv, 0, maxi(1, field_h)) * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := (bw - 1 - u - ch_u0) if inverted else (u - ch_u0)
				var cv := sv - ch_v0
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
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


static func _stamp_freestanding_standard(
	st: _ChivalryBuildState,
	px: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 5,
	cloth_h: int = 18
) -> void:
	# Stepped limestone plinth + iron-banded oak mast + golden spearhead finial + hanging banner!
	st.fill_box_g(Vector3i(px - 3, 0, pz - 3), Vector3i(px + 3, 2, pz + 3), &"limestone", 1)
	st.fill_box_g(Vector3i(px - 2, 3, pz - 2), Vector3i(px + 2, 4, pz + 2), &"dstone", 0)
	for ly in range(5, pole_h + 1):
		var is_band := (ly == 12 or ly == 24 or ly == pole_h - 4)
		st.fill_box_g(Vector3i(px, ly, pz), Vector3i(px + 1, ly, pz + 1), &"iron" if is_band else &"oak", 0)
	# Golden finial spearhead atop pole
	st.fill_box_g(Vector3i(px, pole_h + 1, pz), Vector3i(px + 1, pole_h + 3, pz + 1), &"gold", 0)
	st.put_g(px, pole_h + 4, pz, &"gold", 3)
	# Crossbar at y = pole_h - 3 extending along X, cloth hanging at pz + 2
	var bar_y := pole_h - 3
	st.fill_box_g(Vector3i(px, bar_y, pz + 1), Vector3i(px + 1, bar_y + 1, pz + 2), &"iron", 1)
	for lx in range(px - half_w - 1, px + half_w + 3):
		st.put_g(lx, bar_y, pz + 2, &"iron", 0)
		st.put_g(lx, bar_y + 1, pz + 2, &"iron", 1)
	st.put_g(px - half_w - 2, bar_y, pz + 2, &"gold", 0)
	st.put_g(px + half_w + 3, bar_y, pz + 2, &"gold", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var charge := String(arms.get("charge", "lion")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 4
	var ch_w := mini(bw - 2, 9)
	var ch_h := mini(field_h - 2, 9)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := bar_y - 1 - v
		for u in range(bw):
			var lx := px - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length() and row_s.substr(gx, 1) != ".":
							grp = gc
							sh = 0
			st.put_g(lx, ly, pz + 2, grp, sh)


static func _stamp_gothic_pointed_arch_z(
	st: _ChivalryBuildState,
	x0: int,
	x1: int,
	y_spring: int,
	arch_rise: int,
	z_front: int,
	z_back: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	var mid := float(x0 + x1) * 0.5
	var half_span := maxf(1.0, float(x1 - x0) * 0.5)
	for lx in range(x0, x1 + 1):
		var u := absf(float(lx) - mid) / half_span
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lz in range(mini(z_front, z_back), maxi(z_front, z_back) + 1):
				if is_voussoir:
					st.put_g(lx, ly, lz, stone_g, posmod(lx + ly, 3))
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


static func _stamp_wall_trophy_rack(
	st: _ChivalryBuildState,
	x_wall: int,
	dir_in: int,
	cz: int,
	cy: int,
	arms: Dictionary
) -> void:
	# Oak wall plaque anchored directly on x_wall, mounting crossed steel broadswords + painted heater shield!
	var xp := x_wall + dir_in
	var xs := x_wall + dir_in * 2
	var xf := x_wall + dir_in * 3
	# Carved dark-oak trophy backboard (z = cz-6..cz+6, y = cy-7..cy+7)
	st.fill_box_g(Vector3i(xp, cy - 7, cz - 6), Vector3i(xp, cy + 7, cz + 6), &"doak", 0)
	st.fill_box_g(Vector3i(xp, cy - 6, cz - 5), Vector3i(xp, cy + 6, cz + 5), &"oak", 1)
	# Crossed steel broadswords with brass crossguards protruding behind shield (at xs)
	st.line6_g(Vector3i(xs, cy - 8, cz - 8), Vector3i(xs, cy + 9, cz + 9), &"steel", 0)
	st.line6_g(Vector3i(xs, cy - 8, cz + 8), Vector3i(xs, cy + 9, cz - 9), &"steel", 1)
	# Brass hilts & crossguards at bottom corners (6-connected to plaque!)
	st.fill_box_g(Vector3i(xp, cy - 7, cz - 7), Vector3i(xs, cy - 6, cz - 6), &"gold", 0)
	st.fill_box_g(Vector3i(xp, cy - 7, cz + 6), Vector3i(xs, cy - 6, cz + 7), &"gold", 0)
	# Painted Rule-of-Tincture medieval heater shield mounted at center (at xs..xf)
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "gules")))
	var div := String(arms.get("division", "chevron")).to_lower()
	for dy in range(-5, 6):
		var hw := 4 if dy >= 0 else maxi(0, 4 + dy)
		for dz in range(-hw, hw + 1):
			var is_rim := (dy == 5 or absi(dz) == hw or dy == -4)
			var grp: StringName = &"gold" if is_rim else g1
			if not is_rim:
				var nx := (dz * 1000) / maxi(1, hw)
				var ny := ((5 - dy) * 1000) / 10
				if _heraldic_division_slot(div, nx, ny) == 1:
					grp = g2
				if absi(dz) <= 1 and absi(dy - 1) <= 1:
					grp = gc
			st.put_g(xs, cy + dy, cz + dz, grp, 0)
			if absi(dz) <= maxi(0, hw - 1) and dy >= -3 and dy <= 4:
				st.put_g(xf, cy + dy, cz + dz, grp, 0)


static func _stamp_floor_brazier(st: _ChivalryBuildState, cx: int, cz: int) -> void:
	# Tripod wrought-iron fire brazier grounded cleanly at y = 0..16
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.line6_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + signi(dx), 11, cz + signi(dz)), &"iron", 2)
	st.fill_box_g(Vector3i(cx - 3, 11, cz - 3), Vector3i(cx + 3, 14, cz + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, 14, cz - 2), Vector3i(cx + 2, 15, cz + 2), &"ember", 0)
	st.fill_box_g(Vector3i(cx - 1, 16, cz - 1), Vector3i(cx + 1, 17, cz + 1), &"candle_flame", 0)
	st.add_light(Vector3(st.wp(cx, 19, cz)), &"BRAZIER", 2.1, 15.0)


static func _stamp_tall_candelabra(st: _ChivalryBuildState, cx: int, y_base: int, cz: int, taper_h: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, y_base, cz - 1), Vector3i(cx + 1, y_base + 1, cz + 1), &"brass", 1)
	st.fill_box_g(Vector3i(cx, y_base + 2, cz), Vector3i(cx, y_base + 7, cz), &"brass", 0)
	st.fill_box_g(Vector3i(cx - 1, y_base + 7, cz - 1), Vector3i(cx + 1, y_base + 7, cz + 1), &"brass", 3)
	st.fill_box_g(Vector3i(cx, y_base + 8, cz), Vector3i(cx, y_base + 8 + taper_h, cz), &"wax", 0)
	st.put_g(cx, y_base + 9 + taper_h, cz, &"candle_flame", 0)
	st.put_g(cx, y_base + 10 + taper_h, cz, &"candle_flame", 1)


# ===================================================================== 1. Commandery Chapter Hall

static func _build_commandery_chapter_hall(st: _ChivalryBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2       # 64
	var cz := 62              # Round Table center

	# Ground pad: grand checkered cream limestone & dark abbey slate floor with octagonal gold medallion!
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var adx := absi(lx - cx)
			var adz := absi(lz - cz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct >= 25 and oct <= 27:
				st.put_g(lx, -1, lz, &"gold_brocade", 0)
			elif oct < 25:
				var chk := posmod((lx / 6) + (lz / 6), 2)
				st.put_g(lx, -1, lz, &"limestone" if chk == 0 else &"dstone", posmod(lx + lz, 3))
			else:
				if posmod(lx, 8) == 0 or posmod(lz, 8) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					var chk2 := posmod((lx / 8) + (lz / 8), 2)
					st.put_g(lx, -1, lz, &"limestone" if chk2 == 0 else &"slate", posmod(lx + lz, 3))

	# 1. Vaulted Stone Chapter House Walls (Back North z=8..14, West x=8..14, East x=113..119, Open South Cutaway!)
	var wall_top := 78
	st.fill_masonry_box(Vector3i(8, 0, 8), Vector3i(119, wall_top, 14), &"limestone")
	st.fill_masonry_box(Vector3i(8, 0, 14), Vector3i(14, wall_top - 4, 100), &"limestone")
	st.fill_masonry_box(Vector3i(113, 0, 14), Vector3i(119, wall_top - 4, 100), &"limestone")
	# Dark stone dado wainscot plinth & moulded wall stringcourse
	st.fill_box_g(Vector3i(14, 0, 15), Vector3i(113, 6, 15), &"dstone", 0)
	st.fill_box_g(Vector3i(15, 0, 15), Vector3i(15, 6, 98), &"dstone", 0)
	st.fill_box_g(Vector3i(112, 0, 15), Vector3i(112, 6, 98), &"dstone", 0)
	st.fill_box_g(Vector3i(14, 6, 15), Vector3i(113, 7, 16), &"limestone", 3)

	# Engaged Gothic stone vaulting piers & carved capitals along back & side walls
	for px: int in [16, 44, 84, 112]:
		st.fill_box_g(Vector3i(px - 2, 0, 14), Vector3i(px + 2, wall_top - 6, 18), &"limestone", 3)
		st.fill_box_g(Vector3i(px - 3, 0, 14), Vector3i(px + 3, 5, 19), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 3, 50, 14), Vector3i(px + 3, 52, 19), &"limestone", 3)
	for pz: int in [34, 62, 90]:
		st.fill_box_g(Vector3i(14, 0, pz - 2), Vector3i(18, wall_top - 6, pz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(109, 0, pz - 2), Vector3i(113, wall_top - 6, pz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(14, 50, pz - 3), Vector3i(19, 52, pz + 3), &"limestone", 3)
		st.fill_box_g(Vector3i(108, 50, pz - 3), Vector3i(113, 52, pz + 3), &"limestone", 3)

	# Overhead Vaulted Stone Transverse Rib Arch at z = 60..64 spanning from West pier (x=14) to East pier (x=113)!
	# Anchors the central wrought-iron wheel chandelier solidly with ZERO floaters!
	_stamp_gothic_pointed_arch_z(st, 14, 113, 54, 24, 60, 64, 82, &"limestone")
	# Rear transverse vault canopy arch at z = 14..22
	_stamp_gothic_pointed_arch_z(st, 14, 113, 54, 22, 15, 20, 82, &"limestone")
	# Longitudinal stone vault rib connecting rear canopy (z=14) through central arch keystone (z=62) at y=79..83
	st.fill_masonry_box(Vector3i(cx - 2, 78, 14), Vector3i(cx + 2, 83, 64), &"limestone")
	st.fill_box_g(Vector3i(cx - 3, 77, cz - 3), Vector3i(cx + 3, 82, cz + 3), &"gold", 1)  # Gilded ceiling boss keystone!
	# Steep rear slate gable roof parapet (z=8..22)
	st.fill_box_g(Vector3i(8, wall_top, 8), Vector3i(119, wall_top + 4, 15), &"slate", 0)

	# 2. Three Grand 100% Rule-of-Tincture Hanging Order Banners (STYLE_RULES §3.4 Matte!)
	_stamp_heraldic_wall_banner(st, 30, 56, 14, arms_l, 7, 28)
	_stamp_heraldic_wall_banner(st, cx, 57, 14, arms, 9, 32)
	_stamp_heraldic_wall_banner(st, 98, 56, 14, arms_r, 7, 28)

	# 3. Wall-Mounted Sword-and-Shield Trophy Racks on West & East Stone Walls!
	_stamp_wall_trophy_rack(st, 14, 1, 48, 32, arms)
	_stamp_wall_trophy_rack(st, 14, 1, 76, 32, arms_l)
	_stamp_wall_trophy_rack(st, 113, -1, 48, 32, arms)
	_stamp_wall_trophy_rack(st, 113, -1, 76, 32, arms_r)

	# 4. Massive Octagonal Oak Round Table Centered at (cx, cz) = (64, 62)!
	# Grounded heavy carved central pedestal + 8 radiating trestle legs (y = 0..12)
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			if absi(dx) + absi(dz) <= 10:
				st.fill_box_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + dx, 12, cz + dz), &"doak", 0)
	for leg_dir: Vector2i in [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1),
	]:
		var scale_l := 16 if (leg_dir.x == 0 or leg_dir.y == 0) else 12
		var lx_end := cx + leg_dir.x * scale_l
		var lz_end := cz + leg_dir.y * scale_l
		st.fill_box_g(Vector3i(lx_end - 1, 0, lz_end - 1), Vector3i(lx_end + 1, 12, lz_end + 1), &"oak", 1)
		st.line6_g(Vector3i(cx, 8, cz), Vector3i(lx_end, 11, lz_end), &"doak", 0)
		st.line6_g(Vector3i(cx, 3, cz), Vector3i(lx_end, 3, lz_end), &"doak", 1)

	# Massive Octagonal Polished Oak Tabletop (radius 21 voxels, y = 13..15)
	var tbl_r := 21
	for dz in range(-tbl_r, tbl_r + 1):
		for dx in range(-tbl_r, tbl_r + 1):
			var adx := absi(dx)
			var adz := absi(dz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct <= tbl_r:
				# Thick moulded dark-oak rim + warm oak tabletop planks + crimson/gold compass inlay
				var is_rim := (oct >= tbl_r - 1)
				var is_inlay := (oct == tbl_r - 4 or oct == 8)
				var is_center := (oct <= 7)
				st.put_g(cx + dx, 13, cz + dz, &"doak", 0)
				st.put_g(cx + dx, 14, cz + dz, &"doak" if is_rim else &"oak", 1 if is_rim else posmod(dx / 3, 4))
				if is_rim:
					st.put_g(cx + dx, 15, cz + dz, &"doak", 0)
				elif is_inlay:
					st.put_g(cx + dx, 15, cz + dz, &"brass", 0)
				elif is_center:
					st.put_g(cx + dx, 15, cz + dz, &"velvet_crimson" if (oct > 2) else &"gold_brocade", 0)
				else:
					st.put_g(cx + dx, 15, cz + dz, &"plank", posmod((dx + dz) / 4, 4))

	# Centerpiece atop the Round Table: Illuminated Roll of Chivalry, Gilded Chalice & Ceremonial Oath-Blade!
	# Unrolled parchment oath scroll
	st.fill_box_g(Vector3i(cx - 5, 16, cz + 2), Vector3i(cx + 5, 16, cz + 8), &"parchment", 0)
	st.fill_box_g(Vector3i(cx - 6, 16, cz + 2), Vector3i(cx - 6, 17, cz + 8), &"oak", 0)
	st.fill_box_g(Vector3i(cx + 6, 16, cz + 2), Vector3i(cx + 6, 17, cz + 8), &"oak", 0)
	st.put_g(cx + 3, 17, cz + 6, &"velvet_crimson", 0)  # Wax seal
	# Ceremonial broadsword resting horizontally across table center
	st.fill_box_g(Vector3i(cx - 10, 16, cz - 3), Vector3i(cx + 6, 16, cz - 3), &"steel", 0)
	st.fill_box_g(Vector3i(cx + 5, 16, cz - 6), Vector3i(cx + 5, 16, cz), &"gold", 0)
	st.fill_box_g(Vector3i(cx + 6, 16, cz - 3), Vector3i(cx + 9, 16, cz - 3), &"leather", 0)
	st.put_g(cx + 10, 16, cz - 3, &"gold", 0)
	# Golden chapter goblet & table candelabra
	st.fill_box_g(Vector3i(cx - 2, 16, cz - 8), Vector3i(cx, 19, cz - 6), &"gold", 1)
	st.put_g(cx - 1, 20, cz - 7, &"gold", 3)

	# 5. Eight Carved High-Backed Knight's Chairs Surrounding the Octagonal Round Table!
	var chair_ring := [
		{"x": cx,      "z": cz - 28, "dx": 0,  "dz": 1},
		{"x": cx + 20, "z": cz - 20, "dx": -1, "dz": 1},
		{"x": cx + 28, "z": cz,      "dx": -1, "dz": 0},
		{"x": cx + 20, "z": cz + 20, "dx": -1, "dz": -1},
		{"x": cx,      "z": cz + 28, "dx": 0,  "dz": -1},
		{"x": cx - 20, "z": cz + 20, "dx": 1,  "dz": -1},
		{"x": cx - 28, "z": cz,      "dx": 1,  "dz": 0},
		{"x": cx - 20, "z": cz - 20, "dx": 1,  "dz": 1},
	]
	for ci in chair_ring.size():
		var ch: Dictionary = chair_ring[ci]
		var chx := int(ch["x"])
		var chz := int(ch["z"])
		var fdx := int(ch["dx"])
		var fdz := int(ch["dz"])
		var is_grand := (ci == 0)  # North Head Chair for the Grand Commander!
		var back_h := 24 if is_grand else 20
		# Four oak chair legs grounded cleanly from y = 0..8
		for lx_o: int in [-3, 3]:
			for lz_o: int in [-3, 3]:
				st.fill_box_g(Vector3i(chx + lx_o, 0, chz + lz_o), Vector3i(chx + lx_o, 8, chz + lz_o), &"doak", 0)
		# Carved seat frame + matte crimson/royal velvet cushion (STYLE_RULES §3.4!)
		st.fill_box_g(Vector3i(chx - 3, 8, chz - 3), Vector3i(chx + 3, 9, chz + 3), &"oak", 0)
		st.fill_box_g(Vector3i(chx - 2, 10, chz - 2), Vector3i(chx + 2, 10, chz + 2), &"velvet_royal" if is_grand else &"velvet_crimson", 0)
		# High carved backrest placed on the outer side opposite the table (facing inward!)
		var bx := chx - fdx * 3
		var bz := chz - fdz * 3
		if fdx == 0:
			st.fill_box_g(Vector3i(chx - 3, 10, bz), Vector3i(chx + 3, back_h, bz), &"doak", 0)
			st.fill_box_g(Vector3i(chx - 2, 12, bz), Vector3i(chx + 2, back_h - 2, bz), &"oak", 1)
			st.put_g(chx - 3, back_h + 1, bz, &"gold" if is_grand else &"brass", 0)
			st.put_g(chx + 3, back_h + 1, bz, &"gold" if is_grand else &"brass", 0)
			if is_grand:
				st.fill_box_g(Vector3i(chx - 1, back_h + 1, bz), Vector3i(chx + 1, back_h + 3, bz), &"gold", 0)
		elif fdz == 0:
			st.fill_box_g(Vector3i(bx, 10, chz - 3), Vector3i(bx, back_h, chz + 3), &"doak", 0)
			st.fill_box_g(Vector3i(bx, 12, chz - 2), Vector3i(bx, back_h - 2, chz + 2), &"oak", 1)
			st.put_g(bx, back_h + 1, chz - 3, &"brass", 0)
			st.put_g(bx, back_h + 1, chz + 3, &"brass", 0)
		else:
			# Diagonal chair backrest cleanly 6-connected along L-corner including corner post (bx, bz)
			st.fill_box_g(Vector3i(bx, 10, chz - 3), Vector3i(bx, back_h, chz + 3), &"doak", 0)
			st.fill_box_g(Vector3i(chx - 3, 10, bz), Vector3i(chx + 3, back_h, bz), &"doak", 0)
			st.put_g(bx, back_h + 1, bz, &"brass", 0)

	# 6. Wrought-Iron Wheel Chandelier Suspended from Central Arch Keystone (100% 6-connected!)
	var chan_y := 52
	# Heavy vertical forged iron drop chain from keystone (y=77) straight down to central hub (y=52)!
	st.fill_box_g(Vector3i(cx, chan_y, cz), Vector3i(cx + 1, 78, cz + 1), &"iron", 2)
	st.fill_box_g(Vector3i(cx - 2, chan_y, cz - 2), Vector3i(cx + 2, chan_y + 2, cz + 2), &"iron", 0)
	# 4 diagonal iron spoke chains & horizontal wheel spokes linking hub to octagonal wrought-iron wheel (r=12)!
	var cr := 12
	for dz in range(-cr, cr + 1):
		for dx in range(-cr, cr + 1):
			var d2 := dx * dx + dz * dz
			if d2 >= (cr - 2) * (cr - 2) and d2 <= cr * cr:
				st.put_g(cx + dx, chan_y, cz + dz, &"iron", 0)
				st.put_g(cx + dx, chan_y + 1, cz + dz, &"iron", 1)
	# Horizontal cross spokes & diagonal suspension rods (100% 6-connected via line6_g!)
	for sp_v: Vector2i in [
		Vector2i(cr - 1, 0), Vector2i(-(cr - 1), 0), Vector2i(0, cr - 1), Vector2i(0, -(cr - 1)),
		Vector2i(8, 8), Vector2i(-8, 8), Vector2i(8, -8), Vector2i(-8, -8),
	]:
		st.line6_g(Vector3i(cx, chan_y, cz), Vector3i(cx + sp_v.x, chan_y, cz + sp_v.y), &"iron", 1)
		st.line6_g(Vector3i(cx, chan_y + 12, cz), Vector3i(cx + sp_v.x, chan_y + 1, cz + sp_v.y), &"iron", 2)
		# Brass drip pan + ivory beeswax taper + warm glowing flame atop the iron rim!
		var tx := cx + sp_v.x
		var tz := cz + sp_v.y
		st.fill_box_g(Vector3i(tx - 1, chan_y + 2, tz - 1), Vector3i(tx + 1, chan_y + 2, tz + 1), &"brass", 0)
		st.fill_box_g(Vector3i(tx, chan_y + 3, tz), Vector3i(tx, chan_y + 7, tz), &"wax", 0)
		st.put_g(tx, chan_y + 8, tz, &"candle_flame", 0)
		st.put_g(tx, chan_y + 9, tz, &"candle_flame", 1)
	st.add_light(Vector3(st.wp(cx, chan_y - 4, cz)), &"CANDLE", 2.3, 20.0)

	# Twin Floor Iron Braziers framing the Chapter Hall
	_stamp_floor_brazier(st, 24, 24)
	_stamp_floor_brazier(st, 104, 24)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, cz + 32)
	st.anchors["round_table"] = st.wp(cx, 16, cz)
	st.anchors["grand_chair"] = st.wp(cx, 12, cz - 28)
	st.anchors["chandelier"] = st.wp(cx, chan_y, cz)


# ===================================================================== 2. Vigil Chapel of Arms

static func _build_vigil_chapel_of_arms(st: _ChivalryBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var lot := st.lot
	var cx := lot.x / 2  # 62

	# Ground pad: hushed dark abbey slate & cream limestone checkered sanctuary floor
	st.fill_ground_pad(&"slate", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			if posmod(lx, 7) == 0 or posmod(lz, 7) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				var chk := posmod((lx / 7) + (lz / 7), 2)
				st.put_g(lx, -1, lz, &"limestone" if chk == 0 else &"slate", posmod(lx + lz, 3))

	# 1. Soaring Gothic Stone Apse & Engaged Vault Colonnettes (y = 0..84)
	var apse_top := 84
	st.fill_masonry_box(Vector3i(18, 0, 8), Vector3i(106, apse_top, 14), &"ashlar")
	st.fill_masonry_box(Vector3i(8, 0, 14), Vector3i(14, apse_top - 6, 86), &"ashlar")
	st.fill_masonry_box(Vector3i(110, 0, 14), Vector3i(116, apse_top - 6, 86), &"ashlar")
	# Chamfered apse piers
	st.fill_masonry_box(Vector3i(14, 0, 10), Vector3i(22, apse_top - 2, 22), &"limestone")
	st.fill_masonry_box(Vector3i(102, 0, 10), Vector3i(110, apse_top - 2, 22), &"limestone")
	for rx: int in [22, 46, 78, 102]:
		st.fill_box_g(Vector3i(rx - 2, 0, 14), Vector3i(rx + 2, 6, 18), &"dstone", 0)
		st.fill_box_g(Vector3i(rx - 1, 6, 14), Vector3i(rx + 1, apse_top - 8, 17), &"limestone", 3)
		st.fill_box_g(Vector3i(rx - 2, 34, 14), Vector3i(rx + 2, 36, 18), &"limestone", 3)
	for rz: int in [38, 66]:
		st.fill_box_g(Vector3i(14, 0, rz - 2), Vector3i(18, apse_top - 10, rz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(106, 0, rz - 2), Vector3i(110, apse_top - 10, rz + 2), &"limestone", 3)
	# Ribbed stone apse vault canopy + overhead transverse Gothic arch
	for ly in range(apse_top - 10, apse_top + 1):
		var inset := (ly - (apse_top - 10)) * 2
		var z_reach := clampi(42 - inset, 14, 42)
		st.fill_masonry_box(Vector3i(12, ly, 8), Vector3i(112, ly, 15), &"limestone")
		st.fill_box_g(Vector3i(14, ly, 14), Vector3i(14 + inset + 6, ly, z_reach), &"ashlar", 0)
		st.fill_box_g(Vector3i(110 - inset - 6, ly, 14), Vector3i(110, ly, z_reach), &"ashlar", 0)
	_stamp_gothic_pointed_arch_z(st, 16, 108, 62, 18, 15, 19, apse_top + 2, &"limestone")

	# 2. Three Tall Luminous Stained-Glass Lancet Windows (Elevated ABOVE the dark reredos so the steel armour pops!)
	var lancets := [
		{"cx": 33, "hw": 6, "y0": 32, "y1": 68, "primary": &"stained_cobalt",  "accent": &"stained_gold"},
		{"cx": cx, "hw": 8, "y0": 42, "y1": 76, "primary": &"stained_ruby",    "accent": &"stained_gold"},
		{"cx": 91, "hw": 6, "y0": 32, "y1": 68, "primary": &"stained_emerald", "accent": &"stained_gold"},
	]
	# Deep carved dark-oak & royal-velvet Gothic Reredos Panel behind the Vigil Altar (y = 9..41, z = 14..16)
	# Gives dramatic museum-grade silhouette contrast behind the gleaming full-plate steel harness!
	st.fill_box_g(Vector3i(48, 9, 14), Vector3i(76, 40, 16), &"doak", 0)
	st.fill_box_g(Vector3i(50, 11, 16), Vector3i(74, 38, 16), &"velvet_royal", 2)
	st.fill_box_g(Vector3i(48, 39, 14), Vector3i(76, 40, 17), &"gold", 1)  # gilded reredos cornice
	for lw: Dictionary in lancets:
		var wcx := int(lw["cx"])
		var hw := int(lw["hw"])
		var wy0 := int(lw["y0"])
		var wy1 := int(lw["y1"])
		var prim_g: StringName = lw["primary"]
		var acc_g: StringName = lw["accent"]
		st.fill_box_g(Vector3i(wcx - hw - 2, wy0 - 2, 13), Vector3i(wcx + hw + 2, wy0 - 1, 15), &"limestone", 3)
		for ly in range(wy0, wy1 + 1):
			var frac := float(ly - wy0) / maxf(1.0, float(wy1 - wy0))
			var cur_hw := hw
			if frac > 0.72:
				var tf := (frac - 0.72) / 0.28
				cur_hw = maxi(0, int(round(float(hw) * (1.0 - tf * tf))))
			for lx in range(wcx - cur_hw, wcx + cur_hw + 1):
				var is_mullion := (lx == wcx - cur_hw or lx == wcx + cur_hw or posmod(ly - wy0, 9) == 0)
				st.put_w(st.wp(lx, ly, 14), 0)
				if is_mullion:
					st.put_g(lx, ly, 13, &"iron", 2)
					st.put_g(lx, ly, 12, &"iron", 2)
				else:
					# Central lancet features a luminous golden broadsword/cross silhouette in ruby glass!
					var is_sword := (wcx == cx) and ((absi(lx - wcx) <= 1 and ly >= wy0 + 6 and ly <= wy1 - 8) or (ly >= wy0 + 26 and ly <= wy0 + 28 and absi(lx - wcx) <= 5))
					var pat := posmod(absi(lx - wcx) + (ly - wy0) / 2, 5)
					var g_use: StringName = acc_g if (is_sword or pat == 0) else prim_g
					st.put_g(lx, ly, 12, g_use, 0 if pat < 3 else 1)
					st.put_g(lx, ly, 13, g_use, 1 if pat < 3 else 0)
		st.add_light(Vector3(st.wp(wcx, (wy0 + wy1) / 2, 20)), &"STAINED", 1.55 if wcx == cx else 1.10, 15.0)

	# 3. Three Broad Alabaster & Limestone Chancel Steps + Royal-Blue & Gold Matte Vigil Runner (STYLE_RULES §3.4!)
	st.fill_masonry_box(Vector3i(24, 0, 15), Vector3i(100, 2, 62), &"limestone")
	st.fill_masonry_box(Vector3i(28, 3, 15), Vector3i(96, 5, 54), &"alabaster")
	st.fill_masonry_box(Vector3i(32, 6, 15), Vector3i(92, 8, 46), &"alabaster")
	for lz in range(42, 102):
		var cy_step := 9 if lz <= 46 else (6 if lz <= 54 else (3 if lz <= 62 else 0))
		for lx in range(cx - 8, cx + 9):
			var is_gold := (absi(lx - cx) == 7 or absi(lx - cx) == 8)
			st.put_g(lx, cy_step, lz, &"gold_brocade" if is_gold else &"velvet_royal", 0)

	# 4. Sculpted Ivory-Alabaster Vigil Altar (x = 40..84, y = 9..24, z = 24..38)
	var ay := 9
	st.fill_box_g(Vector3i(42, ay, 24), Vector3i(82, ay + 13, 37), &"alabaster", 1)
	# Carved Gothic blind-tracery arches across alabaster altar front
	for ax: int in [46, 54, 62, 70, 78]:
		st.fill_box_g(Vector3i(ax - 1, ay + 1, 38), Vector3i(ax + 1, ay + 12, 38), &"alabaster", 0)
	st.fill_box_g(Vector3i(40, ay + 13, 23), Vector3i(84, ay + 14, 39), &"alabaster", 3)
	# Crisp white fair-linen vigil cloth draping top + matte royal-blue & gold antependium scarf (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(40, ay + 15, 23), Vector3i(84, ay + 15, 39), &"linen_altar", 0)
	for ly in range(ay + 2, ay + 15):
		for lx in range(52, 73):
			var is_edge := (lx == 52 or lx == 53 or lx == 71 or lx == 72 or ly <= ay + 3)
			var is_cross := (absi(lx - cx) <= 1 and ly >= ay + 5 and ly <= ay + 12) or (ly == ay + 9 and absi(lx - cx) <= 4)
			st.put_g(lx, ly, 39, &"gold_brocade" if (is_edge or is_cross) else &"velvet_royal", 0)

	# 5. Polished Full-Plate Knight's Harness, Ceremonial Broadsword & Gilded Spurs Laid Across the Vigil Altar!
	var ty := ay + 16  # y = 25 (altar top surface)
	# Crimson velvet ceremonial cushion runner beneath the arms (matte Surface.CLOTH!)
	st.fill_box_g(Vector3i(46, ty, 27), Vector3i(78, ty, 37), &"velvet_crimson", 0)

	# (a) Polished Full-Plate Harness Mounted on Oak Vigil Stand at Center-Back of Altar (x = 50..74, y = 26..50, z = 26..34)
	# Oak armour-stand base & vertical post grounded on altar
	st.fill_box_g(Vector3i(cx - 5, ty + 1, 27), Vector3i(cx + 5, ty + 2, 32), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 1, ty + 2, 28), Vector3i(cx + 1, ty + 18, 30), &"oak", 1)
	# Articulated Steel Tassets / Fauld Skirt with crisp dark lames (y = 28..31)
	st.fill_box_g(Vector3i(cx - 5, ty + 3, 27), Vector3i(cx + 5, ty + 6, 32), &"steel", 1)
	st.fill_box_g(Vector3i(cx - 5, ty + 4, 32), Vector3i(cx + 5, ty + 4, 32), &"steel_dark", 1)
	st.fill_box_g(Vector3i(cx - 5, ty + 6, 32), Vector3i(cx + 5, ty + 6, 32), &"gold", 0)  # knightly waist belt!
	# Sculpted Cool-Steel Fluted Cuirass / Breastplate (y = 32..40) with bold dark steel contour & gilded cross!
	st.fill_box_g(Vector3i(cx - 6, ty + 7, 27), Vector3i(cx + 6, ty + 14, 32), &"steel", 1)
	st.fill_box_g(Vector3i(cx - 5, ty + 8, 33), Vector3i(cx + 5, ty + 13, 33), &"steel", 0)  # bright chest plate
	st.fill_box_g(Vector3i(cx - 6, ty + 7, 32), Vector3i(cx - 6, ty + 14, 32), &"steel_dark", 1)  # crisp left edge contour
	st.fill_box_g(Vector3i(cx + 6, ty + 7, 32), Vector3i(cx + 6, ty + 14, 32), &"steel_dark", 1)  # crisp right edge contour
	st.fill_box_g(Vector3i(cx, ty + 8, 34), Vector3i(cx, ty + 13, 34), &"steel", 3)          # gleaming center keel crest
	# Gilded chivalric order cross inlaid on chest plate!
	st.fill_box_g(Vector3i(cx - 1, ty + 10, 33), Vector3i(cx + 1, ty + 12, 33), &"gold", 0)
	st.fill_box_g(Vector3i(cx - 3, ty + 11, 33), Vector3i(cx + 3, ty + 11, 33), &"gold", 0)
	# Articulated Steel Shoulder Pauldrons, Couters & Gauntlets flanking the cuirass!
	for sx: int in [-1, 1]:
		var px := cx + sx * 8
		st.fill_box_g(Vector3i(px - 2, ty + 10, 27), Vector3i(px + 2, ty + 15, 32), &"steel", 0)
		st.fill_box_g(Vector3i(px - 2, ty + 11, 32), Vector3i(px + 2, ty + 11, 32), &"steel_dark", 1)  # pauldron lame groove
		st.fill_box_g(Vector3i(px - 1, ty + 14, 28), Vector3i(px + 1, ty + 16, 32), &"steel", 3)
		st.fill_box_g(Vector3i(px - 1, ty + 5, 28), Vector3i(px + 1, ty + 10, 31), &"steel", 2)  # arm harnesses
		st.fill_box_g(Vector3i(px - 1, ty + 2, 28), Vector3i(px + 1, ty + 5, 32), &"steel_dark", 0)   # gauntlets resting on altar!
		st.put_g(px, ty + 13, 33, &"gold", 0)  # gilded pauldron rivet
	# Gorget & Visored Steel Great-Helm / Armet crowned with golden fillet & dark T-visor (y = 41..49)!
	st.fill_box_g(Vector3i(cx - 3, ty + 15, 27), Vector3i(cx + 3, ty + 16, 32), &"steel_dark", 1)
	st.fill_box_g(Vector3i(cx - 3, ty + 17, 27), Vector3i(cx + 3, ty + 22, 33), &"steel", 0)
	st.fill_box_g(Vector3i(cx - 2, ty + 23, 28), Vector3i(cx + 2, ty + 24, 32), &"steel", 3)  # helm dome
	st.fill_box_g(Vector3i(cx - 3, ty + 19, 33), Vector3i(cx + 3, ty + 19, 33), &"iron", 2)   # crisp dark visor eye-slit!
	st.fill_box_g(Vector3i(cx, ty + 17, 33), Vector3i(cx, ty + 19, 33), &"iron", 2)           # vertical nasal breath-slit!
	st.fill_box_g(Vector3i(cx - 3, ty + 21, 33), Vector3i(cx + 3, ty + 21, 33), &"gold", 0)   # golden knightly crown fillet!
	st.fill_box_g(Vector3i(cx, ty + 22, 27), Vector3i(cx, ty + 25, 31), &"gold", 0)           # gilded crest comb

	# (b) Ceremonial Two-Handed Broadsword Laid Horizontally Across Front of Alabaster Altar (z = 35..38)!
	st.fill_box_g(Vector3i(48, ty + 1, 35), Vector3i(50, ty + 2, 37), &"gold", 1)  # left sword rest
	st.fill_box_g(Vector3i(72, ty + 1, 35), Vector3i(74, ty + 2, 37), &"gold", 1)  # right sword rest
	# Gleaming steel blade with dark central fuller groove (x = 45..68, y = ty+2..ty+3, z = 36)
	st.fill_box_g(Vector3i(45, ty + 2, 36), Vector3i(68, ty + 2, 36), &"steel", 3)
	st.fill_box_g(Vector3i(46, ty + 3, 36), Vector3i(68, ty + 3, 36), &"steel_dark", 0)
	# Gilded cruciform crossguard, crimson-leather grip & faceted gold wheel pommel (x = 69..78)
	st.fill_box_g(Vector3i(69, ty + 2, 33), Vector3i(70, ty + 3, 38), &"gold", 0)
	st.fill_box_g(Vector3i(71, ty + 2, 36), Vector3i(75, ty + 3, 36), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(76, ty + 2, 35), Vector3i(78, ty + 3, 37), &"gold", 3)

	# (c) Pair of Gilded Knightly Spurs Gleaming on Velvet Cushion Left of Blade (x = 43..48, z = 30..34)
	st.fill_box_g(Vector3i(43, ty + 1, 31), Vector3i(47, ty + 2, 33), &"gold", 0)
	st.put_g(45, ty + 3, 32, &"gold", 3)  # rowel star

	# 6. Tall Beeswax Altar Tapers in Fluted Brass Candlesticks (4 on Altar + 4 Tall Floor Prickets!)
	for c_spec: Array in [[42, 10], [46, 13], [78, 13], [82, 10]]:
		_stamp_tall_candelabra(st, int(c_spec[0]), ty, 30, int(c_spec[1]))
	for fc: Array in [[33, 6, 40, 14], [91, 6, 40, 14], [30, 3, 52, 12], [94, 3, 52, 12]]:
		_stamp_tall_candelabra(st, int(fc[0]), int(fc[1]), int(fc[2]), int(fc[3]))
	st.add_light(Vector3(st.wp(46, ty + 18, 35)), &"CANDLE", 1.35, 13.0)
	st.add_light(Vector3(st.wp(78, ty + 18, 35)), &"CANDLE", 1.35, 13.0)
	st.add_light(Vector3(st.wp(cx, ty + 12, 46)), &"CANDLE", 1.15, 12.0)

	# 7. Carved Oak Kneeling Prie-Dieu Centered Before the Chancel Steps (x = 52..72, z = 68..80)
	# Kneeler base platform & royal-blue velvet kneeling cushion (STYLE_RULES §3.4!)
	st.fill_box_g(Vector3i(53, 0, 74), Vector3i(71, 2, 80), &"doak", 0)
	st.fill_box_g(Vector3i(54, 3, 75), Vector3i(70, 4, 79), &"velvet_royal", 0)
	# Upright carved oak prayer desk & side Gothic panels (z = 68..74, y = 0..16)
	st.fill_box_g(Vector3i(53, 0, 68), Vector3i(55, 16, 74), &"oak", 1)
	st.fill_box_g(Vector3i(69, 0, 68), Vector3i(71, 16, 74), &"oak", 1)
	st.fill_box_g(Vector3i(55, 0, 68), Vector3i(69, 15, 70), &"doak", 0)
	# Inclined desk top with gold trim & open illuminated Book of Chivalric Vows!
	st.fill_box_g(Vector3i(52, 16, 68), Vector3i(72, 17, 74), &"plank", 0)
	st.fill_box_g(Vector3i(57, 18, 69), Vector3i(67, 18, 73), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(58, 19, 70), Vector3i(66, 19, 72), &"parchment", 0)
	st.put_g(62, 19, 71, &"gold", 0)

	# 8. Flanking Live HeraldryGenerator Vigil Order Banners on Solid Apse Corner Piers (z = 22)
	_stamp_heraldic_wall_banner(st, 20, 56, 22, arms, 4, 22)
	_stamp_heraldic_wall_banner(st, 104, 56, 22, arms_l, 4, 22)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, 82)
	st.anchors["vigil_altar"] = st.wp(cx, ty + 10, 32)
	st.anchors["plate_harness"] = st.wp(cx, ty + 14, 31)
	st.anchors["prie_dieu"] = st.wp(cx, 10, 74)


# ===================================================================== 3. Lists of Judicial Combat

static func _build_lists_of_judicial_combat(st: _ChivalryBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var arms_l: Dictionary = st.plan["arms_left"]
	var arms_r: Dictionary = st.plan["arms_right"]
	var lot := st.lot
	var cx := lot.x / 2  # 66
	var cz := 68         # Arena sand center

	# Ground pad: sunlit packed-earth tournament bailey with golden raked sand inside the Lists!
	st.fill_ground_pad(&"packed_earth", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var in_arena := (lx >= 34 and lx <= 98 and lz >= 34 and lz <= 102)
			if in_arena:
				var rake := posmod((lx + lz) / 4, 4)
				st.put_g(lx, -1, lz, &"arena_sand", rake)
			elif lz <= 30 and lx >= 36 and lx <= 96:
				# Stone flags under Marshal's Podium & Royal Box
				st.put_g(lx, -1, lz, &"limestone", posmod((lx / 6) + (lz / 6), 3))
			elif lx <= 8 or lx >= lot.x - 9 or lz >= lot.z - 8:
				st.put_g(lx, -1, lz, &"grass", posmod(lx * 3 + lz, 4))

	# Subtle crossed heraldic combatant lines & duelists' gauntlets cast in center sand!
	for d in range(-12, 13):
		st.put_g(cx + d, -1, cz, &"arena_sand", 3)
		st.put_g(cx, -1, cz + d, &"arena_sand", 3)
	# Two cast iron-and-steel challenger gauntlets resting on the center sand
	st.fill_box_g(Vector3i(cx - 5, 0, cz - 1), Vector3i(cx - 3, 1, cz + 1), &"steel", 0)
	st.fill_box_g(Vector3i(cx + 3, 0, cz - 1), Vector3i(cx + 5, 1, cz + 1), &"steel", 1)

	# 1. Heavy Timber-Fenced Judicial Lists Barrier (x = 34..98, z = 34..102) with West & East Entry Gates!
	var fx0 := 34
	var fx1 := 98
	var fz0 := 34
	var fz1 := 102
	# Corner & intermediate stout oak posts (y = 0..15) with gilded/iron caps
	for px in range(fx0, fx1 + 1, 16):
		st.fill_box_g(Vector3i(px - 1, 0, fz0 - 1), Vector3i(px + 1, 14, fz0 + 1), &"oak", 1)
		st.put_g(px, 15, fz0, &"gold", 0)
		st.fill_box_g(Vector3i(px - 1, 0, fz1 - 1), Vector3i(px + 1, 14, fz1 + 1), &"oak", 1)
		st.put_g(px, 15, fz1, &"gold", 0)
	for pz in [fz0, 50, 56, 80, 86, fz1]:
		st.fill_box_g(Vector3i(fx0 - 1, 0, pz - 1), Vector3i(fx0 + 1, 14, pz + 1), &"oak", 1)
		st.put_g(fx0, 15, pz, &"brass", 0)
		st.fill_box_g(Vector3i(fx1 - 1, 0, pz - 1), Vector3i(fx1 + 1, 14, pz + 1), &"oak", 1)
		st.put_g(fx1, 15, pz, &"brass", 0)
	# Double horizontal split-oak barrier rails + painted crimson/white tilt-yard chevrons along North & South!
	for rail_y: int in [5, 11]:
		st.fill_box_g(Vector3i(fx0, rail_y, fz0), Vector3i(fx1, rail_y + 1, fz0), &"plank", 0)
		st.fill_box_g(Vector3i(fx0, rail_y, fz1), Vector3i(fx1, rail_y + 1, fz1), &"plank", 0)
		# West & East fence rails leaving central combatant entry gates open at z = 57..79!
		st.fill_box_g(Vector3i(fx0, rail_y, fz0), Vector3i(fx0, rail_y + 1, 56), &"plank", 0)
		st.fill_box_g(Vector3i(fx0, rail_y, 80), Vector3i(fx0, rail_y + 1, fz1), &"plank", 0)
		st.fill_box_g(Vector3i(fx1, rail_y, fz0), Vector3i(fx1, rail_y + 1, 56), &"plank", 0)
		st.fill_box_g(Vector3i(fx1, rail_y, 80), Vector3i(fx1, rail_y + 1, fz1), &"plank", 0)
	# Lower solid timber tilt-boards along North/South fence with alternating heraldic stripes!
	for lx in range(fx0 + 2, fx1 - 1):
		var stripe_g: StringName = &"velvet_crimson" if (posmod(lx / 6, 2) == 0) else &"linen_altar"
		st.fill_box_g(Vector3i(lx, 1, fz0), Vector3i(lx, 4, fz0), stripe_g, 0)
		st.fill_box_g(Vector3i(lx, 1, fz1), Vector3i(lx, 4, fz1), stripe_g, 0)

	# 2. Marshal's Heraldic Podium & Raised Royal Spectators' Box Along the North Side (x = 38..94, z = 6..30)!
	# Grounded stone-and-timber substructure supporting Royal Spectators' Box (y = 0..14)
	st.fill_masonry_box(Vector3i(38, 0, 6), Vector3i(94, 13, 24), &"limestone")
	st.fill_box_g(Vector3i(37, 14, 6), Vector3i(95, 15, 25), &"plank", 0)
	# Carved balustrade & royal crimson-gold draped front hanging down z = 25 (STYLE_RULES §3.4 Matte!)
	for ly in range(7, 23):
		for lx in range(38, 95):
			var is_gold := (ly == 7 or ly == 8 or ly == 22 or posmod(lx, 12) <= 1)
			st.put_g(lx, ly, 25, &"gold_brocade" if is_gold else &"velvet_royal", 0)
	# Royal Spectators' Box timber corner columns rising from y=16..42 supporting pitched crimson-and-gold canopy!
	for col_x: int in [39, 56, 76, 93]:
		st.fill_box_g(Vector3i(col_x, 16, 7), Vector3i(col_x + 1, 42, 8), &"doak", 0)
		st.fill_box_g(Vector3i(col_x, 16, 23), Vector3i(col_x + 1, 40, 24), &"doak", 0)
	# Royal Spectators' carved oak benches inside the elevated box
	st.fill_box_g(Vector3i(42, 16, 11), Vector3i(90, 20, 14), &"oak", 1)
	st.fill_box_g(Vector3i(43, 21, 11), Vector3i(89, 21, 13), &"velvet_crimson", 0)
	# Scalloped Royal Canopy Roof (matte crimson & gold cloth §3.4!) sloping from z=6 (y=46) down to z=26 (y=40)
	for step in range(21):
		var lz := 6 + step
		var ry := 47 - (step * 7) / 20
		st.fill_box_g(Vector3i(37, ry - 1, lz), Vector3i(95, ry - 1, lz), &"oak", 2)
		for lx in range(37, 96):
			var g_can: StringName = &"velvet_crimson" if (posmod(lx / 5, 2) == 0) else &"gold_brocade"
			st.put_g(lx, ry, lz, g_can, 0)
	# Scalloped royal valance fringe along front eave (z = 26, y = 37..39)
	for lx in range(37, 96):
		var drop := 3 if (posmod(lx, 4) <= 1) else 2
		st.fill_box_g(Vector3i(lx, 40 - drop, 26), Vector3i(lx, 39, 26), &"gold_brocade" if (drop == 3) else &"velvet_crimson", 0)
	# Central gilded crown crest atop Royal Box peak!
	st.fill_box_g(Vector3i(cx - 4, 47, 8), Vector3i(cx + 4, 51, 10), &"gold", 0)
	st.put_g(cx - 4, 52, 9, &"gold", 3)
	st.fill_box_g(Vector3i(cx, 52, 9), Vector3i(cx, 53, 9), &"gold", 3)
	st.put_g(cx + 4, 52, 9, &"gold", 3)
	# Live HeraldryGenerator Order Banner hanging proudly at back wall of Royal Box!
	st.fill_masonry_box(Vector3i(40, 16, 6), Vector3i(92, 41, 7), &"limestone")
	_stamp_heraldic_wall_banner(st, cx, 39, 7, arms, 6, 20)

	# Forward-Projecting Marshal's Heraldic Podium (x = 54..78, z = 25..33, y = 0..11)
	st.fill_box_g(Vector3i(54, 0, 25), Vector3i(78, 8, 32), &"oak", 1)
	st.fill_box_g(Vector3i(53, 9, 25), Vector3i(79, 10, 33), &"plank", 0)
	# Heraldic podium drape + Marshal's Judicial Lists Ledger lectern & brass horn!
	for lx in range(55, 78):
		for ly in range(2, 9):
			st.put_g(lx, ly, 33, &"gold_brocade" if (ly == 2 or lx == 55 or lx == 77) else &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(cx - 3, 11, 28), Vector3i(cx + 3, 18, 31), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 4, 19, 27), Vector3i(cx + 4, 20, 32), &"oak", 0)
	st.fill_box_g(Vector3i(cx - 3, 21, 28), Vector3i(cx + 3, 21, 31), &"parchment", 0)  # Judicial Lists Ledger!
	st.fill_box_g(Vector3i(cx + 7, 11, 29), Vector3i(cx + 9, 16, 30), &"brass", 0)      # Herald's brass trumpet

	# 3. Opposing Knightly Weapon-Rack Pavilions on West (x=6..28) & East (x=104..126) Flanks!
	_stamp_lists_pavilion_and_rack(st, 16, 66, 1, arms_l)
	_stamp_lists_pavilion_and_rack(st, 116, 66, -1, arms_r)

	# 4. Four Tall Freestanding Live HeraldryGenerator Standards at the Arena Corners!
	_stamp_freestanding_standard(st, 28, 28, 52, arms_l, 5, 18)
	_stamp_freestanding_standard(st, 104, 28, 52, arms_r, 5, 18)
	_stamp_freestanding_standard(st, 28, 104, 46, arms, 4, 16)
	_stamp_freestanding_standard(st, 104, 104, 46, arms, 4, 16)

	st.door_world_pos = st.wp(cx, 0, lot.z - 6)
	st.walk_start_world = st.wp(cx, 0, lot.z - 3)
	st.walk_target_world = st.wp(cx, 0, cz)
	st.anchors["marshal_podium"] = st.wp(cx, 20, 29)
	st.anchors["lists_center"] = st.wp(cx, 2, cz)
	st.anchors["west_pavilion"] = st.wp(16, 14, 66)
	st.anchors["east_pavilion"] = st.wp(116, 14, 66)


static func _stamp_lists_pavilion_and_rack(
	st: _ChivalryBuildState,
	pcx: int,
	pcz: int,
	face_x: int,
	arms: Dictionary
) -> void:
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	# Striped conical-hipped matte canvas knightly pavilion (STYLE_RULES §3.4!)
	var hw := 10
	var hd := 15
	# Grounded oak corner & center tent poles
	for dx: int in [-hw, hw]:
		for dz: int in [-hd, hd]:
			st.fill_box_g(Vector3i(pcx + dx, 0, pcz + dz), Vector3i(pcx + dx, 24, pcz + dz), &"oak", 1)
	st.fill_box_g(Vector3i(pcx, 0, pcz), Vector3i(pcx, 38, pcz), &"oak", 0)
	st.fill_box_g(Vector3i(pcx, 39, pcz), Vector3i(pcx, 42, pcz), &"gold", 0)  # golden tent finial!
	# Back & side canvas walls (leaving arena-facing side OPEN so armour/weapon racks are visible!)
	var back_x := pcx - face_x * hw
	for ly in range(0, 25):
		for dz in range(-hd, hd + 1):
			var g_wall: StringName = g1 if (posmod(dz / 4, 2) == 0) else &"canvas_pavilion"
			st.put_g(back_x, ly, pcz + dz, g_wall, 0)
		for dx in range(-hw, hw + 1):
			var g_side: StringName = g1 if (posmod(dx / 4, 2) == 0) else &"canvas_pavilion"
			st.put_g(pcx + dx, ly, pcz - hd, g_side, 0)
			st.put_g(pcx + dx, ly, pcz + hd, g_side, 0)
	# Striped pyramidal matte-cloth pavilion roof (y = 24..38, 2-voxel wall thickness for strict 6-connectivity!)
	for step in range(15):
		var rx := maxi(1, hw - (step * hw) / 14)
		var rz := maxi(1, hd - (step * hd) / 14)
		var ry := 24 + step
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				if absi(dx) >= rx - 1 or absi(dz) >= rz - 1 or step == 14:
					var stripe: StringName = g1 if (posmod((dx + dz) / 3, 2) == 0) else &"canvas_pavilion"
					st.put_g(pcx + dx, ry, pcz + dz, stripe, 0)

	# Weapon-Rack Frame Directly in Front of Pavilion (poleaxe, longsword, kite shield clearly sculpted!)
	var rx_pos := pcx + face_x * (hw + 4)
	# Heavy oak A-frame rack grounded at y = 0..17
	st.fill_box_g(Vector3i(rx_pos, 0, pcz - 11), Vector3i(rx_pos + 1, 17, pcz - 10), &"doak", 0)
	st.fill_box_g(Vector3i(rx_pos, 0, pcz + 10), Vector3i(rx_pos + 1, 17, pcz + 11), &"doak", 0)
	st.fill_box_g(Vector3i(rx_pos, 4, pcz - 11), Vector3i(rx_pos + 1, 5, pcz + 11), &"oak", 0)
	st.fill_box_g(Vector3i(rx_pos, 15, pcz - 11), Vector3i(rx_pos + 1, 16, pcz + 11), &"oak", 0)

	# (1) Steel Poleaxe upright at pcz - 6 (ash shaft + flanged axe blade + beak + top spike!)
	var pz_ax := pcz - 6
	st.fill_box_g(Vector3i(rx_pos + face_x, 0, pz_ax), Vector3i(rx_pos + face_x, 22, pz_ax), &"ash_shaft", 0)
	st.fill_box_g(Vector3i(rx_pos + face_x, 19, pz_ax - 2), Vector3i(rx_pos + face_x, 22, pz_ax + 2), &"steel", 0)
	st.fill_box_g(Vector3i(rx_pos + face_x, 23, pz_ax), Vector3i(rx_pos + face_x, 25, pz_ax), &"steel", 3)

	# (2) Cruciform Knightly Longsword upright at pcz (gleaming steel blade + golden crossguard & pommel!)
	var pz_sw := pcz
	st.fill_box_g(Vector3i(rx_pos + face_x, 4, pz_sw), Vector3i(rx_pos + face_x, 18, pz_sw), &"steel", 3)
	st.fill_box_g(Vector3i(rx_pos + face_x, 18, pz_sw - 2), Vector3i(rx_pos + face_x, 18, pz_sw + 2), &"gold", 0)
	st.fill_box_g(Vector3i(rx_pos + face_x, 19, pz_sw), Vector3i(rx_pos + face_x, 21, pz_sw), &"leather", 0)
	st.put_g(rx_pos + face_x, 22, pz_sw, &"gold", 3)

	# (3) Painted Heraldic Kite Shield leaning solidly against the rack at pcz + 6!
	var pz_sh := pcz + 6
	for dy in range(0, 13):
		var sh_hw := 3 if dy >= 6 else maxi(1, (dy + 1) / 2)
		for dz in range(-sh_hw, sh_hw + 1):
			var is_rim := (dy == 12 or absi(dz) == sh_hw or dy == 0)
			var g_sh: StringName = &"gold" if is_rim else (g1 if (dz < 0) else g2)
			st.put_g(rx_pos + face_x, 2 + dy, pz_sh + dz, g_sh, 0)
	# Ground brace under kite shield tip
	st.fill_box_g(Vector3i(rx_pos, 0, pz_sh - 1), Vector3i(rx_pos + face_x, 2, pz_sh + 1), &"oak", 1)


# ===================================================================== 4. Squire Quintain Training Yard

static func _build_squire_quintain_training_yard(st: _ChivalryBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2  # 62

	# Ground pad: packed-earth castle bailey yard framed with cobblestone edges & bailey grass
	st.fill_ground_pad(&"packed_earth", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			if lx <= 16 or lz <= 16:
				st.put_g(lx, -1, lz, &"ashlar", posmod(lx / 4 + lz / 4, 4))
			elif lx >= lot.x - 10 or lz >= lot.z - 10:
				st.put_g(lx, -1, lz, &"grass", posmod(lx * 3 + lz, 4))
			else:
				# Packed earth with worn circular riding track around quintain!
				var qd2 := (lx - 46) * (lx - 46) + (lz - 60) * (lz - 60)
				if qd2 >= 260 and qd2 <= 520:
					st.put_g(lx, -1, lz, &"arena_sand", posmod(lx + lz, 3))

	# 1. Crenellated Limestone Castle Bailey Curtain Wall (North z=6..14, West x=6..14)
	var wall_h := 46
	st.fill_masonry_box(Vector3i(6, 0, 6), Vector3i(116, wall_h, 14), &"limestone")
	st.fill_masonry_box(Vector3i(6, 0, 14), Vector3i(14, wall_h, 96), &"limestone")
	# Stone battlements (merlons & embrasures!) along top of curtain wall (y = 47..54)
	for mx in range(6, 114, 12):
		st.fill_masonry_box(Vector3i(mx, wall_h + 1, 6), Vector3i(mx + 6, wall_h + 8, 14), &"limestone")
	for mz in range(18, 92, 12):
		st.fill_masonry_box(Vector3i(6, wall_h + 1, mz), Vector3i(14, wall_h + 8, mz + 6), &"limestone")
	# Live HeraldryGenerator Order Banner hanging from the North Bailey Curtain Wall!
	_stamp_heraldic_wall_banner(st, 62, 42, 14, arms, 6, 22)

	# 2. Pivoted Oak Jousting Quintain Post with Painted Target Shield & Counterweight Sandbag (at 46, 60)!
	var qx := 46
	var qz := 60
	# Chamfered stone base collar grounded cleanly at y = 0..5
	st.fill_box_g(Vector3i(qx - 4, 0, qz - 4), Vector3i(qx + 4, 3, qz + 4), &"limestone", 1)
	st.fill_box_g(Vector3i(qx - 3, 4, qz - 3), Vector3i(qx + 3, 5, qz + 3), &"dstone", 0)
	# Stout iron-banded oak upright spindle post (y = 6..32)
	for ly in range(6, 33):
		var is_iron := (ly == 12 or ly == 22 or ly == 26 or ly == 30)
		st.fill_box_g(Vector3i(qx - 1, ly, qz - 1), Vector3i(qx + 1, ly, qz + 1), &"iron" if is_iron else &"oak", 0)
	# Iron pivot cap & horizontal swinging oak crossbar arm extending West (shield) and East (sandbag) at y = 26..28!
	st.fill_box_g(Vector3i(qx - 14, 26, qz - 1), Vector3i(qx + 14, 28, qz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(qx - 2, 25, qz - 2), Vector3i(qx + 2, 29, qz + 2), &"iron", 0)
	# Diagonal timber knee braces under crossbar
	st.line6_g(Vector3i(qx - 2, 22, qz), Vector3i(qx - 6, 26, qz), &"doak", 0)
	st.line6_g(Vector3i(qx + 2, 22, qz), Vector3i(qx + 6, 26, qz), &"doak", 0)

	# (a) Vivid Painted Heraldic Target Shield bolted onto the Left Quintain Arm (x = qx - 16..qx - 13, y = 20..33)!
	var sh_x := qx - 14
	for dy in range(-6, 7):
		var hw := 5 if dy >= 0 else maxi(1, 5 + dy)
		for dz in range(-hw, hw + 1):
			var is_rim := (dy == 6 or absi(dz) == hw or dy == -5)
			var is_bull := (absi(dz) <= 1 and absi(dy - 1) <= 1)
			var is_ring := (absi(dz) <= 3 and absi(dy - 1) <= 3)
			var g_t: StringName = &"gold" if is_rim else (&"velvet_crimson" if is_bull else (&"linen_altar" if is_ring else &"velvet_royal"))
			st.put_g(sh_x, 26 + dy, qz + dz, &"oak", 1)
			st.put_g(sh_x - 1, 26 + dy, qz + dz, g_t, 0)
			st.put_g(sh_x + 1, 26 + dy, qz + dz, g_t, 0)

	# (b) Heavy Burlap Counterweight Sandbag Hung by Stout Hemp Rope from Right Quintain Arm (100% 6-connected!)
	var sb_x := qx + 13
	st.fill_box_g(Vector3i(sb_x, 19, qz), Vector3i(sb_x, 26, qz), &"rope", 0)  # vertical hemp cord!
	st.ell_g(Vector3(sb_x, 15.5, qz), Vector3(3.2, 4.2, 3.2), &"burlap_sandbag")
	st.fill_box_g(Vector3i(sb_x - 1, 19, qz - 1), Vector3i(sb_x + 1, 19, qz + 1), &"rope", 1)

	# 3. Straw Pell Sword-Training Post (at 86, 62) with Grounded Timber Cross-Foot & Practice Notches!
	var plx := 86
	var plz := 62
	st.fill_box_g(Vector3i(plx - 7, 0, plz - 1), Vector3i(plx + 7, 2, plz + 1), &"doak", 0)
	st.fill_box_g(Vector3i(plx - 1, 0, plz - 7), Vector3i(plx + 1, 2, plz + 7), &"doak", 0)
	# Diagonal stabilizer struts
	for d_s: Vector2i in [Vector2i(-5, 0), Vector2i(5, 0), Vector2i(0, -5), Vector2i(0, 5)]:
		st.line6_g(Vector3i(plx + d_s.x, 2, plz + d_s.y), Vector3i(plx + signi(d_s.x) * 2, 9, plz + signi(d_s.y) * 2), &"oak", 1)
	# Central oak core + thick wrapped golden straw target matting & rope bindings (y = 3..28)!
	st.fill_box_g(Vector3i(plx - 1, 2, plz - 1), Vector3i(plx + 1, 29, plz + 1), &"oak", 0)
	for ly in range(7, 26):
		var is_rope := (ly == 8 or ly == 16 or ly == 24)
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dz * dz <= 10:
					st.put_g(plx + dx, ly, plz + dz, &"rope" if is_rope else &"straw", posmod(dx + ly + dz, 3))
	# Red target cross painted on front of straw pell!
	st.fill_box_g(Vector3i(plx - 1, 14, plz + 3), Vector3i(plx + 1, 19, plz + 3), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(plx - 2, 16, plz + 3), Vector3i(plx + 2, 17, plz + 3), &"velvet_crimson", 0)

	# 4. Timber Lance Rack Along the North Bailey Wall (x = 22..54, z = 18..28) with 6 Striped Jousting Lances!
	st.fill_box_g(Vector3i(22, 0, 20), Vector3i(24, 24, 22), &"doak", 0)
	st.fill_box_g(Vector3i(52, 0, 20), Vector3i(54, 24, 22), &"doak", 0)
	st.fill_box_g(Vector3i(22, 5, 20), Vector3i(54, 7, 22), &"oak", 0)
	st.fill_box_g(Vector3i(22, 18, 20), Vector3i(54, 20, 22), &"oak", 0)
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	for li in range(6):
		var lx := 26 + li * 5
		# Grounded tall striped ashwood lance shaft (y = 0..38) + steel vamplate & coronel tip!
		for ly in range(0, 39):
			var grp_l: StringName = &"steel" if (ly >= 36 or (ly >= 10 and ly <= 12)) else (g1 if (posmod(ly / 4, 2) == 0) else &"ash_shaft")
			st.put_g(lx, ly, 23, grp_l, 0)
		# Small triangular matte heraldic lance pennon near tip (y = 31..35)
		st.fill_box_g(Vector3i(lx + 1, 32, 23), Vector3i(lx + 3, 34, 23), g2 if (li % 2 == 0) else g1, 0)
		st.put_g(lx + 4, 33, 23, &"her_fringe", 0)

	# 5. Armourer's Maintenance Bench, Polishing Helm & Stone Grindwheel (x = 76..110, z = 20..36)!
	for lx: int in [78, 100]:
		for lz: int in [22, 31]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 11, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(76, 11, 21), Vector3i(102, 13, 33), &"plank", 0)
	# Polishing steel knight's helm & hammer resting on armourer's bench
	st.fill_box_g(Vector3i(81, 14, 25), Vector3i(86, 19, 30), &"steel", 0)
	st.fill_box_g(Vector3i(82, 20, 26), Vector3i(85, 21, 29), &"steel", 3)
	st.fill_box_g(Vector3i(81, 16, 30), Vector3i(86, 16, 30), &"iron", 2)  # visor slit
	# Hammer & folded mail hauberk
	st.fill_box_g(Vector3i(91, 14, 25), Vector3i(98, 15, 30), &"steel_dark", 0)
	st.fill_box_g(Vector3i(89, 14, 28), Vector3i(93, 14, 28), &"oak", 0)
	st.fill_box_g(Vector3i(93, 14, 27), Vector3i(94, 15, 29), &"iron", 0)
	# Circular Stone Whetstone Grindwheel in Oak Trough at (108, 28)
	st.fill_box_g(Vector3i(105, 0, 24), Vector3i(111, 10, 32), &"oak", 1)
	st.fill_box_g(Vector3i(106, 8, 25), Vector3i(110, 9, 31), &"water", 0)
	for dy in range(-5, 6):
		for dz in range(-5, 6):
			if dy * dy + dz * dz <= 25:
				st.fill_box_g(Vector3i(107, 13 + dy, 28 + dz), Vector3i(109, 13 + dy, 28 + dz), &"whetstone", posmod(dy + dz, 3))
	st.fill_box_g(Vector3i(104, 13, 28), Vector3i(112, 13, 28), &"iron", 0)  # iron crank axle

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(qx, 0, qz + 18)
	st.anchors["quintain_post"] = st.wp(qx, 26, qz)
	st.anchors["straw_pell"] = st.wp(plx, 16, plz)
	st.anchors["lance_rack"] = st.wp(38, 18, 22)
	st.anchors["armourer_bench"] = st.wp(88, 14, 27)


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

class _ChivalryBuildState:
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

	func fill_ground_pad(surface_group := &"packed_earth", sub_group := &"drock") -> void:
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

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 2.0, rng := 12.0) -> void:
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
			"palette_audit": ChivalryOrderVoxelBuilder.audit_palette(pal),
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
		res["hash"] = ChivalryOrderVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
