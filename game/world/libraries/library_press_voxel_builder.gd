class_name LibraryPressVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for the Great Library, Chronicle Printing Press,
## Illuminated Scriptorium & Broadside Pamphlet Kiosk (`game/world/libraries/`).
##
## Exact 4 scholarly & literary voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `gutenberg_wooden_press`       — Heavy oak screw printing press with inked movable-type
##                                       forme, angled tympan frame, hanging drying broadsheets,
##                                       leather ink-balls on slate slab & partitioned type cases.
##   2. `illuminated_scriptorium_desk` — Slanted walnut monastic writing desk with giant open
##                                       gold-leaf illuminated codex, vermilion & ultramarine
##                                       pigment jars, sweeping goose quills & warm candlestand.
##   3. `chained_great_library_alcove` — Towering oak cathedral bookcases packed with leather
##                                       tomes, draped iron library chains, rolling wooden ladder
##                                       & carved scholar's reading lectern beneath stained glass.
##   4. `pamphlet_broadside_kiosk`     — Timber street-corner notice kiosk plastered with freshly
##                                       printed wax-sealed broadsheets, bundled pamphlet stacks,
##                                       street lamp & suspended brass town crier's bell.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~150)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"gutenberg_wooden_press",
	&"illuminated_scriptorium_desk",
	&"chained_great_library_alcove",
	&"pamphlet_broadside_kiosk",
]

const LOT_SIZES := {
	&"gutenberg_wooden_press":       Vector3i(120, 86, 116),
	&"illuminated_scriptorium_desk": Vector3i(112, 84, 112),
	&"chained_great_library_alcove": Vector3i(124, 90, 120),
	&"pamphlet_broadside_kiosk":     Vector3i(112, 84, 112),
}

const DEFAULT_BIOME := {
	&"gutenberg_wooden_press":       &"temperate_meadow",
	&"illuminated_scriptorium_desk": &"temperate_meadow",
	&"chained_great_library_alcove": &"karst",
	&"pamphlet_broadside_kiosk":     &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)

## Every cloth, parchment, broadsheet, rope & leather-cloth binding group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"parchment",
	&"broadsheet",
	&"book_crimson",
	&"book_indigo",
	&"book_emerald",
	&"book_ochre",
	&"book_plum",
	&"crimson_cloth",
	&"royal_rug",
	&"rope",
]

## Curated scholarly & literary palette (~150 entries, strictly < 255; lit -> shadowed ordering).
const _LIB_PALETTE_GROUPS := [
	# Architectural masonry, scriptorium flagstones, plaster & cobbles
	[&"ashlar",        ["#aba08f", "#968b7a", "#807667", "#bbb0a0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",        ["#6d665c", "#5b554d", "#49443e", "#80786d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"flagstone",     ["#b8ae9c", "#a39988", "#8d8475", "#766f62"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",        ["#7f796f", "#6e6860", "#5d5852", "#908a7f"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",        ["#3e3933", "#2e2a26"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",         ["#464d58", "#383e48", "#2b3038", "#565e6b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",       ["#dfd3ba", "#cec0a4", "#bba98c", "#ebe1cc"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"brick",         ["#9c5036", "#84412b", "#6e3422", "#b05e42"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",         ["#282624", "#1f1d1b", "#33302d"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"grass",         ["#547632", "#476529", "#63873b", "#3a5422"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",          ["#3f6e2d", "#4f8339", "#305622"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",          ["#5d442d", "#4d3824", "#6c5035"],            0.0, false, VoxelPalette.Surface.SOIL],

	# Rich library oak, walnut, honey plank, cedar type cases & leather
	[&"oak",           ["#7d5634", "#684629", "#53371f", "#90653e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",          ["#4a311d", "#392515", "#291a0e", "#5b3d25"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",         ["#9b7044", "#855e37", "#6f4d2c", "#ae8253"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",        ["#623924", "#4f2c1b", "#3c2013", "#76462e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"cedar",         ["#924c2a", "#7a3d20", "#622f17", "#a85c36"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",       ["#7c4a28", "#643a1e", "#4b2a14", "#925a34"], 0.0, false, VoxelPalette.Surface.WOOD],

	# Press iron, movable lead type, burnished brass, 24k gold leaf & copper
	[&"iron",          ["#585e66", "#444950", "#30343a", "#6c737c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"lead_type",     ["#8a929c", "#6c737d", "#515760"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",         ["#e2b650", "#be9234", "#936e22", "#f4cd70"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",          ["#ffec84", "#f0c642", "#c89b22", "#967012"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",        ["#c67246", "#a45932", "#804224"],            0.0, false, VoxelPalette.Surface.METAL],

	# Scriptorium inks, jewel pigments, wax tapers, goose quills & glass jars
	[&"ink_black",     ["#1d1b20", "#131116", "#2b2830"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"vermilion",     ["#d83226", "#b22218", "#f04c3c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ultramarine",   ["#2854b8", "#1c3e8e", "#3c70dc"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"emerald_ink",   ["#289458", "#1c7242", "#3eb472"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ochre_ink",     ["#e4aa2e", "#c0881c", "#f6c64c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_cream",     ["#f6ebd0", "#e4d4af", "#cfbc92"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"quill_white",   ["#faf6ea", "#e6dfd0", "#cec6b4"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"glass_jar",     ["#cde6ee", "#9ec2cf"],                       0.0, false, VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Illuminated Parchment, Broadsheets & Bound Tomes (STYLE_RULES §3.4)
	[&"parchment",     ["#f5ecd6", "#e7d9b8", "#d4c29a", "#faf3e2"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"broadsheet",    ["#ece2c8", "#d2c4a4", "#b8a98a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_crimson",  ["#8e2226", "#6e181c", "#a83034"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_indigo",   ["#243c72", "#1a2c56", "#325092"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_emerald",  ["#245c3c", "#1a442c", "#327650"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_ochre",    ["#9e6c24", "#7c5218", "#ba8432"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_plum",     ["#5e244c", "#461838", "#783462"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"crimson_cloth", ["#8c1e26", "#6b141c", "#a82c34"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"royal_rug",     ["#283862", "#8a2824", "#c69438", "#1d2a4c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",          ["#b69c68", "#988052", "#7d6840"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous Light Cores ONLY (candle flames, lamps, stained glass windows, subtle gold glint)
	[&"candle_flame",  ["#fff6b4", "#ffc848", "#ff841a"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",          ["#ffec9e", "#ffc858", "#ffad32"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_amber", ["#ffdc88", "#f0b64a", "#fff0c4"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_blue",  ["#6eaef4", "#4484d6", "#9ad0ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"gold_shimmer",  ["#fff4a6", "#ffd64a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"press", "printing_press", "gutenberg", "gutenberg_press", "wooden_press":
			return &"gutenberg_wooden_press"
		"scriptorium", "scriptorium_desk", "illuminated_desk", "monastic_desk":
			return &"illuminated_scriptorium_desk"
		"library", "library_alcove", "chained_library", "great_library":
			return &"chained_great_library_alcove"
		"kiosk", "broadside_kiosk", "pamphlet_kiosk", "notice_kiosk":
			return &"pamphlet_broadside_kiosk"
	return &"gutenberg_wooden_press"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~150).
static func library_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("libraries_" + String(valid_b))
	for row: Array in _LIB_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	if valid_b == &"karst":
		pal._tint_group(&"ashlar", ["#b6aca0", "#a2988b", "#8d8478", "#c8bfb2"])
	elif valid_b == &"highland_moor":
		pal._tint_group(&"cobble", ["#6d6f74", "#5c5e64", "#4d4f55", "#7d8086"])

	return {
		"biome": valid_b,
		"culture": M4BiomeData.resolve_culture_id(culture, valid_b),
		"data_dir": data_dir,
		"palette": pal,
	}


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


## Pure deterministic planner for all 4 Great Library & Printing Press voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"gutenberg_wooden_press")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 5101))), 5101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(116, 86, 116))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned scholarly diorama into `world` anchored at `origin` (NW corner, origin.y = ground level).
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
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[did]))
	var prof := library_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof["palette"]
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
		var st := _LibBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _LibBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _LibBuildState) -> void:
	match did:
		&"gutenberg_wooden_press":
			_build_gutenberg_wooden_press(st)
		&"illuminated_scriptorium_desk":
			_build_illuminated_scriptorium_desk(st)
		&"chained_great_library_alcove":
			_build_chained_great_library_alcove(st)
		&"pamphlet_broadside_kiosk":
			_build_pamphlet_broadside_kiosk(st)


# ===================================================================== 1. gutenberg_wooden_press

static func _build_gutenberg_wooden_press(st: _LibBuildState) -> void:
	var seed_v := int(st.plan["seed"])

	# Grounded printing house workshop floor: stone flagstone perimeter + warm plank workshop floor
	st.fill_ground_pad(&"flagstone", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			if lx >= 10 and lx <= st.lot.x - 10 and lz >= 10 and lz <= st.lot.z - 10:
				var board := posmod(lz / 5, 4)
				var seam := (posmod(lz, 5) == 0) or (posmod(lx + (lz / 5) * 9, 22) == 0)
				if seam:
					st.put_g(lx, -1, lz, &"doak", 1)
				else:
					st.put_g(lx, -1, lz, &"plank", posmod(board + (seed_v & 3), 4))
			else:
				if posmod(lx, 6) == 0 or posmod(lz, 6) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"flagstone", posmod((lx / 6) + (lz / 6), 4))

	# Subtle printer's ink droplets around press base
	for ink_p: Vector2i in [Vector2i(44, 66), Vector2i(45, 66), Vector2i(36, 72), Vector2i(62, 74)]:
		st.put_g(ink_p.x, -1, ink_p.y, &"ink_black", 0)

	# L-shaped Back & Left Half-Timbered Printing House Backdrop Wall (open +Z/+X for heroic 3/4 view!)
	# Stone plinth (y=0..8) + warm lime plaster (y=9..64) + heavy dark oak timber frame + rafters
	for ly in range(0, 66):
		for lx in range(8, 112):
			for lz in range(8, 13):
				if ly <= 8:
					st.put_ashlar(lx, ly, lz, &"ashlar")
				else:
					var is_post := (lx <= 13 or lx >= 107 or absi(lx - 42) <= 2 or absi(lx - 76) <= 2)
					var is_beam := (ly >= 9 and ly <= 11) or (ly >= 36 and ly <= 38) or (ly >= 62)
					if is_post or is_beam:
						st.put_g(lx, ly, lz, &"doak", posmod(ly + lx, 3))
					else:
						st.put_g(lx, ly, lz, &"plaster", posmod((lx / 4) + (ly / 4), 4))
		# Left workshop wall (lx=8..13, lz=13..96)
		for lz in range(13, 98):
			for lx in range(8, 13):
				if ly <= 8:
					st.put_ashlar(lx, ly, lz, &"ashlar")
				else:
					var is_post := (lz >= 93 or absi(lz - 40) <= 2 or absi(lz - 68) <= 2)
					var is_beam := (ly >= 9 and ly <= 11) or (ly >= 36 and ly <= 38) or (ly >= 62)
					if is_post or is_beam:
						st.put_g(lx, ly, lz, &"doak", posmod(ly + lz, 3))
					else:
						st.put_g(lx, ly, lz, &"plaster", posmod((lz / 4) + (ly / 4), 4))

	# Arched Glowing Leaded Mullion Workshop Window on Back Wall (lx=18..36, y=20..52)
	for ly in range(20, 53):
		var hw := 8 if ly < 44 else maxi(2, int(sqrt(maxf(0.0, 64.0 - float((ly - 44) * (ly - 44))))))
		for dx in range(-hw - 2, hw + 3):
			var wx := 27 + dx
			if absi(dx) <= hw:
				var is_lead := (dx == 0 or absi(dx) == 4 or ly == 28 or ly == 36 or ly == 44)
				for lz in range(9, 13):
					if lz <= 10:
						st.put_g(wx, ly, lz, &"iron" if is_lead else &"stained_amber", 0 if (ly % 2 == 0) else 2)
					else:
						st.put_w(st.wp(wx, ly, lz), 0)
			else:
				st.fill_box_g(Vector3i(wx, ly, 8), Vector3i(wx, ly, 13), &"doak", 1)
	st.fill_box_g(Vector3i(17, 18, 12), Vector3i(37, 19, 15), &"dstone", 0)

	# Upper Guild Signboard on Left Wall ("PRINTER'S MARK" carved gilded press medallion)
	st.fill_box_g(Vector3i(13, 42, 46), Vector3i(14, 56, 62), &"walnut", 0)
	st.fill_box_g(Vector3i(14, 44, 48), Vector3i(15, 54, 60), &"parchment", 0)
	st.fill_box_g(Vector3i(15, 46, 52), Vector3i(15, 52, 56), &"vermilion", 0)
	st.put_g(15, 49, 54, &"gold", 0)

	# =====================================================================
	# CENTERPIECE: Monumental Gutenberg Wooden Screw Printing Press (cx=54, cz=52)
	# =====================================================================
	var px := 54
	var pz := 50

	# Massive Floor Sills / Feet running front-to-back under twin oak cheek uprights
	for side_x: int in [px - 15, px + 11]:
		st.fill_box_g(Vector3i(side_x - 1, 0, pz - 15), Vector3i(side_x + 5, 4, pz + 17), &"doak", 0)
		# Heavy oak Cheek Uprights (y=4..64)
		st.fill_box_g(Vector3i(side_x, 4, pz - 4), Vector3i(side_x + 4, 64, pz + 4), &"oak", 0)
		# Dark oak bevelled vertical cheek flutes + wrought-iron reinforcement bands
		for strap_y: int in [8, 22, 48, 59]:
			st.fill_box_g(Vector3i(side_x - 1, strap_y, pz - 5), Vector3i(side_x + 5, strap_y + 1, pz + 5), &"iron", 1)
		# Heavy diagonal knee braces anchoring cheeks to floor sills (6-connected!)
		st.tube_g(Vector3(side_x + 2, 4, pz - 13), Vector3(side_x + 2, 18, pz - 4), 1.8, 1.8, &"doak")
		st.tube_g(Vector3(side_x + 2, 4, pz + 15), Vector3(side_x + 2, 18, pz + 4), 1.8, 1.8, &"doak")
		# Carved brass crown finial atop each cheek upright
		st.fill_box_g(Vector3i(side_x, 65, pz - 3), Vector3i(side_x + 4, 66, pz + 3), &"doak", 1)
		st.fill_box_g(Vector3i(side_x + 1, 67, pz - 1), Vector3i(side_x + 3, 69, pz + 1), &"brass", 0)

	# Upper Cap Beam (y=60..64), Heavy Head Beam (y=50..56), and Lower Winter Beam (y=16..20)
	st.fill_box_g(Vector3i(px - 18, 60, pz - 4), Vector3i(px + 18, 64, pz + 4), &"doak", 0)
	st.fill_box_g(Vector3i(px - 17, 50, pz - 5), Vector3i(px + 17, 56, pz + 5), &"oak", 1)
	# Twin oak wedges locking head beam to cap beam + overhead stay beam connecting back to wall
	st.fill_box_g(Vector3i(px - 8, 56, pz - 3), Vector3i(px - 5, 60, pz + 3), &"plank", 0)
	st.fill_box_g(Vector3i(px + 5, 56, pz - 3), Vector3i(px + 8, 60, pz + 3), &"plank", 0)
	st.fill_box_g(Vector3i(px - 15, 61, 13), Vector3i(px - 11, 64, pz - 4), &"doak", 1)
	st.fill_box_g(Vector3i(px + 11, 61, 13), Vector3i(px + 15, 64, pz - 4), &"doak", 1)

	# Heavy Winter Beam & Till Cross-Shelf guiding the spindle (y=16..20 and y=39..42)
	st.fill_box_g(Vector3i(px - 15, 16, pz - 5), Vector3i(px + 15, 20, pz + 5), &"doak", 1)
	st.fill_box_g(Vector3i(px - 12, 39, pz - 3), Vector3i(px + 12, 42, pz + 3), &"oak", 0)

	# Carved Helical Wooden & Brass Press Screw Spindle (y=32..60) + Hose + Heavy Oak Platen!
	for sy in range(33, 60):
		var sr := 3.6 if (sy >= 43 and sy <= 51 and (sy % 2 == 0)) else (2.7 if sy >= 43 else 2.4)
		var g_s := &"brass" if (sy >= 48 and sy <= 51) else (&"cedar" if sy >= 43 else &"iron")
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if float(dx * dx + dz * dz) <= sr * sr:
					# Helical screw thread ridges
					var ang := atan2(float(dz), float(dx))
					var thread := sy >= 43 and sy <= 50 and absf(fmod(float(sy) * 0.55 + ang / PI, 1.0)) < 0.35
					st.put_g(px + dx, sy, pz + dz, &"gold" if thread else g_s, 0 if (dx < 0) else 1)

	# Heavy Oak & Iron-Faced Platen Plate suspended directly below spindle (y=29..33)
	st.fill_box_g(Vector3i(px - 9, 30, pz - 7), Vector3i(px + 9, 33, pz + 7), &"oak", 0)
	st.fill_box_g(Vector3i(px - 9, 29, pz - 7), Vector3i(px + 9, 29, pz + 7), &"iron", 0)
	# Four corner iron stay-bolts linking platen cleanly up to the till box
	for bx_off: int in [-6, 6]:
		for bz_off: int in [-4, 4]:
			st.fill_box_g(Vector3i(px + bx_off, 33, pz + bz_off), Vector3i(px + bx_off, 39, pz + bz_off), &"iron", 1)

	# Iconic Sweeping Wrought-Iron & Turned-Oak Pulling Bar (Devil's Tail Lever!) projecting boldly toward +X/+Z
	var bar_root := Vector3(px, 36.5, pz)
	var bar_elbow := Vector3(px + 19.0, 35.0, pz + 12.0)
	var bar_grip := Vector3(px + 24.0, 32.5, pz + 22.0)
	st.tube_g(bar_root, bar_elbow, 1.4, 1.2, &"iron")
	st.tube_g(bar_elbow, bar_grip, 1.3, 1.6, &"walnut")
	st.ell_g(bar_grip, Vector3(2.2, 2.2, 2.2), &"brass")

	# Sliding Press Carriage Bed & Iron-Shod Rails extending proudly out the front (+Z, lz=42..80)!
	# Front trestle support leg grounded at lz=77
	st.fill_box_g(Vector3i(px - 10, 0, pz + 25), Vector3i(px - 7, 21, pz + 29), &"doak", 0)
	st.fill_box_g(Vector3i(px + 7, 0, pz + 25), Vector3i(px + 10, 21, pz + 29), &"doak", 0)
	st.fill_box_g(Vector3i(px - 10, 6, pz + 26), Vector3i(px + 10, 8, pz + 28), &"doak", 1)
	# Twin long carriage slide rails (lz = pz-10 .. pz+29)
	st.fill_box_g(Vector3i(px - 10, 20, pz - 10), Vector3i(px - 7, 22, pz + 29), &"oak", 0)
	st.fill_box_g(Vector3i(px + 7, 20, pz - 10), Vector3i(px + 10, 22, pz + 29), &"oak", 0)
	st.fill_box_g(Vector3i(px - 9, 23, pz - 10), Vector3i(px - 8, 23, pz + 29), &"iron", 0)
	st.fill_box_g(Vector3i(px + 8, 23, pz - 10), Vector3i(px + 9, 23, pz + 29), &"iron", 0)
	# Rounce Hand-Crank Drum & Crank Handle on right rail
	st.tube_g(Vector3(px + 10, 21, pz + 16), Vector3(px + 16, 21, pz + 16), 1.1, 1.1, &"iron")
	st.tube_g(Vector3(px + 16, 21, pz + 16), Vector3(px + 16, 28, pz + 16), 1.0, 1.0, &"iron")
	st.tube_g(Vector3(px + 16, 28, pz + 16), Vector3(px + 20, 28, pz + 16), 1.1, 1.1, &"cedar")

	# Heavy Oak Press Coffin & Inked Movable-Type Forme seated boldly on the forward carriage (lz=56..74)!
	st.fill_box_g(Vector3i(px - 10, 23, pz + 6), Vector3i(px + 10, 25, pz + 25), &"walnut", 0)
	# Iron Chase Frame around the Type Forme
	st.fill_box_g(Vector3i(px - 9, 26, pz + 7), Vector3i(px + 9, 27, pz + 24), &"iron", 1)
	# Glistening Inked Movable-Type Columns (4 columns of tiny raised lead-type & wet ink_black lines!)
	for lz in range(pz + 9, pz + 23):
		for lx in range(px - 7, px + 8):
			if lx == px:
				st.put_g(lx, 26, lz, &"cedar", 0)  # wooden furniture gutter between folio pages
			else:
				var is_line := (lz % 2 == 0)
				st.put_g(lx, 26, lz, &"ink_black" if is_line else &"lead_type", posmod(lx + lz, 3))
				if is_line and posmod(lx + lz, 3) != 0:
					st.put_g(lx, 27, lz, &"ink_black", 0)

	# Angled Hinged Tympan Frame rising from front lip of coffin (lz=75..88, y=26..44) holding crisp parchment!
	for step in range(0, 17):
		var ty := 26 + step
		var tz := pz + 25 + int(step * 0.72)
		# Wooden tympan frame side rails & crossbars
		st.fill_box_g(Vector3i(px - 9, ty, tz), Vector3i(px - 8, ty + 1, tz + 1), &"oak", 0)
		st.fill_box_g(Vector3i(px + 8, ty, tz), Vector3i(px + 9, ty + 1, tz + 1), &"oak", 0)
		if step == 0 or step == 16:
			st.fill_box_g(Vector3i(px - 9, ty, tz), Vector3i(px + 9, ty + 1, tz + 1), &"oak", 0)
		else:
			# Stretched cream parchment broadsheet inside the tympan with printed ink columns & crimson header!
			for lx in range(px - 7, px + 8):
				var col_g := &"parchment"
				var shade := 0
				if step == 13 and absi(lx - px) <= 5:
					col_g = &"vermilion"
				elif step >= 3 and step <= 11 and (step % 2 == 0) and lx != px and absi(lx - px) <= 6:
					col_g = &"ink_black"
				st.put_g(lx, ty, tz, col_g, shade)
				st.put_g(lx, ty + 1, tz, &"parchment", 1)

	# =====================================================================
	# HANGING DRYING BROADSHEETS RACK (Right-Rear, lx=74..108, lz=18..36, y=0..62)
	# =====================================================================
	# Two stout grounded oak drying-rack posts connected cleanly from floor y=0 to overhead beams!
	for rx: int in [76, 106]:
		st.fill_box_g(Vector3i(rx - 1, 0, 22), Vector3i(rx + 1, 60, 24), &"doak", 0)
		st.fill_box_g(Vector3i(rx - 1, 0, 34), Vector3i(rx + 1, 60, 36), &"doak", 0)
		st.fill_box_g(Vector3i(rx - 1, 57, 13), Vector3i(rx + 1, 59, 37), &"oak", 0)
	# Two tiers of horizontal hemp rope / dowel drying rails (y=54 and y=38)
	for rail_y: int in [54, 38]:
		for rail_z: int in [23, 35]:
			st.fill_box_g(Vector3i(76, rail_y, rail_z), Vector3i(106, rail_y, rail_z), &"rope", 0)
			# Hang 3 freshly printed broadsheets directly draped OVER the rail (100% 6-connected!)
			for sh_i in 3:
				var sx0 := 79 + sh_i * 9
				var sh_h := 11 if rail_y == 54 else 10
				# Folded sheet draping down both sides of rail_z
				st.fill_box_g(Vector3i(sx0, rail_y + 1, rail_z), Vector3i(sx0 + 6, rail_y + 1, rail_z), &"parchment", 0)
				for dy in range(0, sh_h):
					for dx in range(0, 7):
						var is_hdr := (dy == 2 and dx >= 1 and dx <= 5)
						var is_txt := (dy >= 4 and dy <= sh_h - 2 and (dy % 2 == 0) and dx >= 1 and dx <= 5 and dx != 3)
						var g_p := &"vermilion" if is_hdr else (&"ink_black" if is_txt else &"broadsheet")
						st.put_g(sx0 + dx, rail_y - dy, rail_z + 1, g_p, 0)
						st.put_g(sx0 + dx, rail_y - dy, rail_z - 1, &"parchment", 1)

	# =====================================================================
	# INK-SLAB WORKTABLE, LEATHER INK-BALLS & WARM BRASS LAMP (Front-Left, lx=18..36, lz=64..86)
	# =====================================================================
	var ix0 := 18
	var iz0 := 66
	for leg_x: int in [ix0, ix0 + 14]:
		for leg_z: int in [iz0, iz0 + 14]:
			st.fill_box_g(Vector3i(leg_x, 0, leg_z), Vector3i(leg_x + 2, 17, leg_z + 2), &"doak", 0)
	st.fill_box_g(Vector3i(ix0, 5, iz0 + 1), Vector3i(ix0 + 16, 6, iz0 + 15), &"plank", 1)
	st.fill_box_g(Vector3i(ix0 - 1, 17, iz0 - 1), Vector3i(ix0 + 17, 19, iz0 + 17), &"oak", 0)
	# Dark Slate Ink-Grinding Slab + glossy black ink puddle
	st.fill_box_g(Vector3i(ix0 + 2, 20, iz0 + 3), Vector3i(ix0 + 13, 21, iz0 + 13), &"slate", 0)
	st.fill_box_g(Vector3i(ix0 + 4, 21, iz0 + 5), Vector3i(ix0 + 11, 21, iz0 + 11), &"ink_black", 0)
	# Twin Stuffed Leather Printer's Ink-Balls (Tampons) with turned wooden handles!
	for ib_off: Vector2i in [Vector2i(5, 6), Vector2i(10, 10)]:
		var bx := ix0 + ib_off.x
		var bz := iz0 + ib_off.y
		st.ell_g(Vector3(bx, 23.0, bz), Vector3(2.4, 1.8, 2.4), &"leather")
		st.fill_box_g(Vector3i(bx - 1, 21, bz - 1), Vector3i(bx + 1, 22, bz + 1), &"ink_black", 0)
		st.tube_g(Vector3(bx, 24.5, bz), Vector3(bx, 29.0, bz), 0.9, 1.1, &"cedar")
	# Warm Glowing Brass Printer's Workshop Lantern perched on back corner of ink-table
	var lpx := ix0 + 14
	var lpz := iz0 + 2
	st.fill_box_g(Vector3i(lpx - 2, 20, lpz - 2), Vector3i(lpx + 2, 21, lpz + 2), &"brass", 1)
	st.fill_box_g(Vector3i(lpx - 1, 22, lpz - 1), Vector3i(lpx + 1, 27, lpz + 1), &"lamp", 0)
	st.fill_box_g(Vector3i(lpx - 2, 28, lpz - 2), Vector3i(lpx + 2, 29, lpz + 2), &"copper", 0)
	st.put_g(lpx, 30, lpz, &"brass", 0)

	# =====================================================================
	# SLANTED MOVABLE-TYPE COMPOSING TRAYS & PRINTED FOLIO STACKS (Front-Right, lx=84..108, lz=54..84)
	# =====================================================================
	var tx0 := 84
	var tz0 := 54
	for leg_x: int in [tx0, tx0 + 20]:
		for leg_z: int in [tz0, tz0 + 16]:
			st.fill_box_g(Vector3i(leg_x, 0, leg_z), Vector3i(leg_x + 2, 18, leg_z + 2), &"doak", 0)
	# Lower shelf stacked with crisp freshly printed broadsheet bundles tied with twine
	st.fill_box_g(Vector3i(tx0 + 1, 6, tz0 + 1), Vector3i(tx0 + 21, 7, tz0 + 17), &"plank", 1)
	for b_off: int in [3, 12]:
		st.fill_box_g(Vector3i(tx0 + b_off, 8, tz0 + 3), Vector3i(tx0 + b_off + 6, 13, tz0 + 12), &"parchment", 0)
		st.fill_box_g(Vector3i(tx0 + b_off, 10, tz0 + 3), Vector3i(tx0 + b_off + 6, 10, tz0 + 12), &"rope", 0)
		st.fill_box_g(Vector3i(tx0 + b_off + 3, 8, tz0 + 3), Vector3i(tx0 + b_off + 3, 13, tz0 + 12), &"rope", 1)
	# Angled Upper & Lower Cedar Movable-Type Trays filled with sorted metallic lead type!
	for dz in range(0, 18):
		var ty := 18 + (17 - dz) / 3
		st.fill_box_g(Vector3i(tx0 - 1, 18, tz0 + dz), Vector3i(tx0 + 23, ty, tz0 + dz), &"oak", 0)
		for dx in range(1, 22):
			var is_grid := (dx % 4 == 0) or (dz % 4 == 0) or dx == 1 or dx == 21 or dz == 0 or dz == 17
			if is_grid:
				st.put_g(tx0 + dx, ty + 1, tz0 + dz, &"cedar", 0)
			else:
				st.put_g(tx0 + dx, ty + 1, tz0 + dz, &"lead_type", posmod(dx + dz, 3))
	# Fresh finished broadsheet stack + vermilion seal stamp on corner stool (lx=92..106, lz=78..92)
	st.fill_box_g(Vector3i(92, 0, 78), Vector3i(105, 11, 90), &"oak", 1)
	st.fill_box_g(Vector3i(94, 12, 80), Vector3i(103, 17, 88), &"parchment", 0)
	st.fill_box_g(Vector3i(96, 18, 82), Vector3i(101, 18, 86), &"broadsheet", 0)
	st.put_g(99, 18, 84, &"vermilion", 0)

	st.door_world_pos = st.wp(px, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(px, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(px, 0, pz + 32)
	st.anchors["press_screw"] = st.wp(px, 48, pz)
	st.anchors["type_forme"] = st.wp(px, 27, pz + 16)
	st.anchors["type_case"] = st.wp(tx0 + 11, 22, tz0 + 9)
	st.anchors["drying_rack"] = st.wp(91, 50, 35)
	st.add_light(Vector3(st.wp(lpx, 26, lpz)) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.6, 14.0)
	st.add_light(Vector3(st.wp(27, 36, 18)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 2.1, 16.0)
	st.add_light(Vector3(st.wp(px + 8, 40, pz + 16)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.7, 13.0)


# ===================================================================== 2. illuminated_scriptorium_desk

static func _build_illuminated_scriptorium_desk(st: _LibBuildState) -> void:
	var cx := 56
	var cz := 56
	var seed_v := int(st.plan["seed"])

	# Grounded Monastic Cloister Flagstone Floor + Woven Crimson Scriptorium Carpet
	st.fill_ground_pad(&"flagstone", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var on_rug := lx >= 24 and lx <= 90 and lz >= 30 and lz <= 94
			if on_rug:
				var border := lx <= 27 or lx >= 87 or lz <= 33 or lz >= 91
				var gold_trim := (lx == 28 or lx == 86 or lz == 34 or lz == 90) and lx >= 28 and lx <= 86 and lz >= 34 and lz <= 90
				if border:
					st.put_g(lx, -1, lz, &"royal_rug", 0)
				elif gold_trim:
					st.put_g(lx, -1, lz, &"royal_rug", 2)
				else:
					var motif := (posmod(lx + lz, 8) == 0) or (posmod(lx - lz, 8) == 0)
					st.put_g(lx, -1, lz, &"royal_rug", 2 if motif else 1)
			else:
				if posmod(lx, 7) == 0 or posmod(lz, 7) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"flagstone", posmod((lx / 7) + (lz / 7) + (seed_v & 3), 4))

	# Monastic Ashlar Cloister L-Wall Backdrop (back lz=8..14, left lx=8..14, y=0..66)
	for ly in range(0, 66):
		for lx in range(8, 104):
			for lz in range(8, 14):
				if ly == 64 or ly == 65 or ly == 10:
					st.put_g(lx, ly, lz, &"dstone", 0)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")
		for lz in range(14, 96):
			for lx in range(8, 14):
				if ly == 64 or ly == 65 or ly == 10:
					st.put_g(lx, ly, lz, &"dstone", 0)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")

	# Gothic Pointed-Arch Stained-Glass Cloister Window on Back Wall (lx=44..72, y=18..58)
	for ly in range(18, 59):
		var hw := 12 if ly < 46 else maxi(1, int(12.0 * (1.0 - float(ly - 46) / 13.0)))
		for dx in range(-hw - 2, hw + 3):
			var wx := 58 + dx
			if absi(dx) <= hw:
				var is_mullion := (dx == 0 or absi(dx) == 6 or ly == 28 or ly == 38 or ly == 46)
				for lz in range(9, 14):
					if lz <= 11:
						if is_mullion:
							st.put_g(wx, ly, lz, &"dstone", 1)
						else:
							var is_blue := ((dx + ly) / 5) % 2 == 0 and ly > 36
							st.put_g(wx, ly, lz, &"stained_blue" if is_blue else &"stained_amber", posmod(ly, 3))
					else:
						st.put_w(st.wp(wx, ly, lz), 0)
			else:
				st.fill_box_g(Vector3i(wx, ly, 8), Vector3i(wx, ly, 14), &"dstone", 0)
	st.fill_box_g(Vector3i(43, 16, 13), Vector3i(73, 17, 16), &"dstone", 1)

	# Recessed Parchment & Codex Wall Niche on Left Cloister Wall (lz=36..64, y=22..48)
	for ly in range(22, 48):
		for lz in range(38, 62):
			st.put_w(st.wp(13, ly, lz), 0)
			st.put_w(st.wp(12, ly, lz), 0)
	st.fill_box_g(Vector3i(11, 21, 37), Vector3i(15, 22, 63), &"walnut", 0)
	st.fill_box_g(Vector3i(11, 34, 37), Vector3i(15, 35, 63), &"walnut", 0)
	st.fill_box_g(Vector3i(11, 48, 37), Vector3i(15, 49, 63), &"dstone", 0)
	# Reference tomes & rolled parchment scrolls inside wall niche
	var niche_cols: Array[StringName] = [&"book_crimson", &"book_indigo", &"book_emerald", &"book_ochre", &"book_plum"]
	for bi in 7:
		var bz := 39 + bi * 3
		st.fill_box_g(Vector3i(12, 23, bz), Vector3i(14, 31 + (bi % 3), bz + 1), niche_cols[bi % niche_cols.size()], 0)
		st.put_g(14, 27, bz, &"gold", 0)
	for si in 5:
		var sz := 40 + si * 4
		st.fill_box_g(Vector3i(12, 36, sz), Vector3i(14, 39, sz + 2), &"parchment", 0)
		st.put_g(14, 37, sz + 1, &"vermilion", 0)

	# =====================================================================
	# CENTERPIECE: Slanted Monastic Walnut Scriptorium Writing Desk (lx=32..80, lz=38..72)
	# =====================================================================
	var dx0 := 34
	var dx1 := 78
	var dz0 := 38
	var dz1 := 68

	# Sculpted Gothic Trestle Side Panels (left dx0..dx0+3, right dx1-3..dx1) grounded cleanly at y=0
	for sx: int in [dx0, dx1 - 3]:
		st.fill_box_g(Vector3i(sx - 1, 0, dz0 - 2), Vector3i(sx + 4, 3, dz1 + 3), &"doak", 0)
		st.fill_box_g(Vector3i(sx, 3, dz0), Vector3i(sx + 3, 28, dz1), &"walnut", 0)
		# Carved recessed arched side paneling
		st.fill_box_g(Vector3i(sx + 1, 8, dz0 + 5), Vector3i(sx + 2, 22, dz1 - 5), &"oak", 1)
		# Side parchment drawer knobs in brass
		st.put_g(sx + (4 if sx == dx1 - 3 else -1), 16, (dz0 + dz1) / 2, &"brass", 0)
	# Back modesty panel, angled scribe footrest crossbar & under-desk folio shelf
	st.fill_box_g(Vector3i(dx0 + 3, 3, dz0), Vector3i(dx1 - 3, 28, dz0 + 2), &"walnut", 1)
	st.fill_box_g(Vector3i(dx0 + 3, 5, dz1 - 6), Vector3i(dx1 - 3, 7, dz1 - 3), &"doak", 0)
	st.fill_box_g(Vector3i(dx0 + 3, 14, dz0 + 2), Vector3i(dx1 - 3, 15, dz0 + 16), &"plank", 0)
	# Folio stack resting on lower under-desk shelf
	st.fill_box_g(Vector3i(dx0 + 8, 16, dz0 + 5), Vector3i(dx0 + 20, 19, dz0 + 14), &"book_indigo", 0)
	st.fill_box_g(Vector3i(dx0 + 24, 16, dz0 + 5), Vector3i(dx0 + 36, 18, dz0 + 14), &"parchment", 0)

	# Upper Scriptorium Canopy Shelf & Reference Lectern Hutch along back edge of desk (lz=38..46, y=28..48)
	st.fill_box_g(Vector3i(dx0, 28, dz0), Vector3i(dx0 + 3, 46, dz0 + 8), &"walnut", 0)
	st.fill_box_g(Vector3i(dx1 - 3, 28, dz0), Vector3i(dx1, 46, dz0 + 8), &"walnut", 0)
	st.fill_box_g(Vector3i(dx0, 28, dz0), Vector3i(dx1, 44, dz0 + 2), &"walnut", 1)
	st.fill_box_g(Vector3i(dx0 - 1, 44, dz0 - 1), Vector3i(dx1 + 1, 46, dz0 + 10), &"doak", 0)
	# Gilded cornice molding + reference books lined across top hutch
	st.fill_box_g(Vector3i(dx0, 45, dz0 + 10), Vector3i(dx1, 45, dz0 + 10), &"brass", 0)
	for bi in 9:
		var bx := dx0 + 5 + bi * 4
		st.fill_box_g(Vector3i(bx, 35, dz0 + 3), Vector3i(bx + 2, 43 - (bi % 2), dz0 + 7), niche_cols[bi % niche_cols.size()], 0)
		st.put_g(bx + 1, 39, dz0 + 7, &"gold", 0)
	st.fill_box_g(Vector3i(dx0 + 3, 34, dz0 + 2), Vector3i(dx1 - 3, 34, dz0 + 8), &"oak", 0)

	# Broad Slanted Monastic Writing Slope rising smoothly from front (lz=68, y=22) to back (lz=46, y=31)!
	for lz in range(dz0 + 8, dz1 + 2):
		var frac := float(dz1 + 1 - lz) / float(dz1 + 1 - (dz0 + 8))
		var slope_y := 22 + roundi(frac * 9.0)
		st.fill_box_g(Vector3i(dx0 - 1, 20, lz), Vector3i(dx1 + 1, slope_y, lz), &"walnut", 0)
		# Matte crimson velvet scribe's blotter pad across center of slope (STYLE_RULES §3.4!)
		if lz >= dz0 + 9 and lz <= dz1 - 1:
			st.fill_box_g(Vector3i(dx0 + 4, slope_y + 1, lz), Vector3i(dx1 - 4, slope_y + 1, lz), &"crimson_cloth", 0)
	# Raised brass book-rest lip along bottom edge of slope
	st.fill_box_g(Vector3i(dx0 + 3, 23, dz1 + 1), Vector3i(dx1 - 3, 24, dz1 + 1), &"brass", 0)

	# =====================================================================
	# GIANT OPEN GOLD-LEAF ILLUMINATED CODEX resting squarely on the slanted desk!
	# =====================================================================
	var bx0 := 42
	var bx1 := 70
	var bz0 := 48
	var bz1 := 66
	var bmid := (bx0 + bx1) / 2
	for lz in range(bz0, bz1 + 1):
		var frac := float(dz1 + 1 - lz) / float(dz1 + 1 - (dz0 + 8))
		var base_y := 24 + roundi(frac * 9.0)
		# Thick crimson-leather & gilded brass cover boards
		st.fill_box_g(Vector3i(bx0 - 1, base_y, lz), Vector3i(bx1 + 1, base_y, lz), &"book_crimson", 0)
		# Brass corner bosses & spine clasp
		if lz == bz0 or lz == bz1:
			st.put_g(bx0 - 1, base_y + 1, lz, &"gold", 0)
			st.put_g(bx1 + 1, base_y + 1, lz, &"gold", 0)
		# Curved open cream vellum pages (slightly raised arches on left & right of gutter!)
		for lx in range(bx0, bx1 + 1):
			var arch := 0 if absi(lx - bmid) <= 1 else (2 if absi(lx - bmid) <= 8 else 1)
			for dy in range(1, arch + 1):
				st.put_g(lx, base_y + dy, lz, &"parchment", 1)
			var top_y := base_y + arch + 1
			if lx == bmid:
				st.put_g(lx, top_y - 1, lz, &"leather", 1)
			elif lx < bmid:
				# LEFT PAGE: Luminous Gold-Leaf Illuminated Drop-Cap Initial + Lapis Border + Emerald Vines!
				var in_cap := lx >= bx0 + 2 and lx <= bx0 + 8 and lz >= bz0 + 2 and lz <= bz0 + 9
				var on_frame := (lx == bx0 + 1 or lx == bmid - 2 or lz == bz0 + 1 or lz == bz1 - 1)
				if in_cap:
					var cap_border := (lx == bx0 + 2 or lx == bx0 + 8 or lz == bz0 + 2 or lz == bz0 + 9)
					var cap_letter := (lx == bx0 + 4 or lx == bx0 + 5 or lz == bz0 + 5 or lz == bz0 + 6)
					if cap_border:
						st.put_g(lx, top_y, lz, &"gold_shimmer" if ((lx + lz) % 3 == 0) else &"gold", 0)
					elif cap_letter:
						st.put_g(lx, top_y, lz, &"vermilion", 0)
					else:
						st.put_g(lx, top_y, lz, &"ultramarine", 0)
				elif on_frame:
					st.put_g(lx, top_y, lz, &"gold" if ((lx + lz) % 2 == 0) else &"emerald_ink", 0)
				elif lz >= bz0 + 11 and lz <= bz1 - 2 and (lz % 2 == 0) and lx >= bx0 + 3 and lx <= bmid - 3:
					st.put_g(lx, top_y, lz, &"ink_black", 0)
				else:
					st.put_g(lx, top_y, lz, &"parchment", 0)
			else:
				# RIGHT PAGE: Rubricated Vermilion Chapter Title + Neat Calligraphic Script + Gold Star Marginalia!
				var is_rubric := (lz == bz0 + 3 or lz == bz0 + 4) and lx >= bmid + 3 and lx <= bx1 - 3
				var is_script := (lz >= bz0 + 6 and lz <= bz1 - 2 and (lz % 2 == 0) and lx >= bmid + 2 and lx <= bx1 - 2)
				var is_gold_star := (lz == bz0 + 9 and lx == bx1 - 1) or (lz == bz0 + 14 and lx == bx1 - 1)
				if is_rubric:
					st.put_g(lx, top_y, lz, &"vermilion", 0)
				elif is_gold_star:
					st.put_g(lx, top_y, lz, &"gold_shimmer", 0)
				elif is_script:
					st.put_g(lx, top_y, lz, &"ink_black", 0)
				else:
					st.put_g(lx, top_y, lz, &"parchment", 0)

	# =====================================================================
	# PIGMENT JARS SIDE TABLE, JEWEL INKS & SWEEPING GOOSE QUILLS (Right of Desk, lx=80..98, lz=42..68)
	# =====================================================================
	var px0 := 81
	var pz0 := 44
	for leg_x: int in [px0, px0 + 14]:
		for leg_z: int in [pz0, pz0 + 18]:
			st.fill_box_g(Vector3i(leg_x, 0, leg_z), Vector3i(leg_x + 2, 19, leg_z + 2), &"doak", 0)
	st.fill_box_g(Vector3i(px0 - 1, 19, pz0 - 1), Vector3i(px0 + 17, 21, pz0 + 21), &"oak", 0)
	# 4 Vivid Scriptorium Pigment Jars (Vermilion, Ultramarine, Emerald Malachite, Saffron Ochre)!
	var jar_specs := [
		[px0 + 4,  pz0 + 4,  &"vermilion"],
		[px0 + 12, pz0 + 4,  &"ultramarine"],
		[px0 + 4,  pz0 + 12, &"emerald_ink"],
		[px0 + 12, pz0 + 12, &"ochre_ink"],
	]
	for js: Array in jar_specs:
		var jx := int(js[0])
		var jz := int(js[1])
		var jg: StringName = js[2]
		st.fill_box_g(Vector3i(jx - 2, 22, jz - 2), Vector3i(jx + 2, 27, jz + 2), jg, 0)
		st.fill_box_g(Vector3i(jx - 1, 28, jz - 1), Vector3i(jx + 1, 29, jz + 1), &"glass_jar", 0)
		st.put_g(jx, 30, jz, &"cedar", 0)  # cork stopper

	# Horn Inkwell + Two Sweeping White Goose-Feather Quills anchored solidly into inkwell (6-connected!)
	var iwx := px0 + 6
	var iwz := pz0 + 18
	st.fill_box_g(Vector3i(iwx - 2, 22, iwz - 2), Vector3i(iwx + 2, 25, iwz + 2), &"iron", 0)
	st.fill_box_g(Vector3i(iwx - 1, 25, iwz - 1), Vector3i(iwx + 1, 26, iwz + 1), &"ink_black", 0)
	st.tube_g(Vector3(iwx, 25.5, iwz), Vector3(iwx + 5.0, 38.0, iwz - 2.0), 0.85, 1.35, &"quill_white")
	st.tube_g(Vector3(iwx - 1.0, 25.5, iwz), Vector3(iwx - 4.0, 36.0, iwz + 3.0), 0.85, 1.25, &"quill_white")
	# Gold-leaf foil sheet tray beside inkwell
	st.fill_box_g(Vector3i(px0 + 11, 22, pz0 + 17), Vector3i(px0 + 15, 23, pz0 + 20), &"gold", 0)

	# =====================================================================
	# TALL WARM MONASTIC BRASS & IRON CANDLESTAND (Left of Desk, lx=22, lz=54, y=0..56)
	# =====================================================================
	var csx := 22
	var csz := 54
	# Splayed iron tripod base grounded at y=0
	st.fill_box_g(Vector3i(csx - 4, 0, csz - 4), Vector3i(csx + 4, 1, csz + 4), &"iron", 1)
	st.tube_g(Vector3(csx - 5, 0.5, csz + 4), Vector3(csx, 9, csz), 1.2, 1.0, &"iron")
	st.tube_g(Vector3(csx + 5, 0.5, csz + 4), Vector3(csx, 9, csz), 1.2, 1.0, &"iron")
	st.tube_g(Vector3(csx, 0.5, csz - 5), Vector3(csx, 9, csz), 1.2, 1.0, &"iron")
	# Turned brass shaft with decorative knops
	st.fill_box_g(Vector3i(csx - 1, 8, csz - 1), Vector3i(csx + 1, 41, csz + 1), &"brass", 1)
	st.ell_g(Vector3(csx, 22, csz), Vector3(2.4, 1.6, 2.4), &"gold")
	st.ell_g(Vector3(csx, 34, csz), Vector3(2.2, 1.4, 2.2), &"gold")
	# Wide hammered brass drip saucer (y=41..43) + cluster of 3 tall beeswax taper candles!
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 25:
				st.put_g(csx + dx, 41, csz + dz, &"brass", 0)
				if dx * dx + dz * dz >= 16:
					st.put_g(csx + dx, 42, csz + dz, &"gold", 0)
	var tapers := [
		[csx,     csz,     12],
		[csx - 3, csz + 2, 9],
		[csx + 3, csz - 2, 10],
	]
	for tp: Array in tapers:
		var tx := int(tp[0])
		var tz := int(tp[1])
		var th := int(tp[2])
		st.fill_box_g(Vector3i(tx - 1, 42, tz - 1), Vector3i(tx + 1, 42 + th, tz + 1), &"wax_cream", 0)
		st.put_g(tx, 43 + th, tz, &"candle_flame", 1)
		st.put_g(tx, 44 + th, tz, &"candle_flame", 0)
		st.put_g(tx, 45 + th, tz, &"candle_flame", 0)

	# Carved Oak Scribe's Bench & Rolled Vellum Scroll Basket in foreground
	st.fill_box_g(Vector3i(46, 0, 76), Vector3i(48, 12, 86), &"doak", 0)
	st.fill_box_g(Vector3i(64, 0, 76), Vector3i(66, 12, 86), &"doak", 0)
	st.fill_box_g(Vector3i(45, 12, 75), Vector3i(67, 14, 87), &"oak", 0)
	st.fill_box_g(Vector3i(48, 15, 77), Vector3i(64, 16, 85), &"crimson_cloth", 0)
	# Cedar scroll basket on floor right of bench
	st.fill_box_g(Vector3i(75, 0, 75), Vector3i(87, 11, 87), &"cedar", 1)
	st.fill_box_g(Vector3i(77, 2, 77), Vector3i(85, 11, 85), &"doak", 2)
	for scr: Vector2i in [Vector2i(79, 79), Vector2i(83, 79), Vector2i(81, 83), Vector2i(78, 84)]:
		st.fill_box_g(Vector3i(scr.x, 2, scr.y), Vector3i(scr.x + 1, 16, scr.y + 1), &"parchment", 0)
		st.put_g(scr.x, 16, scr.y, &"vermilion", 0)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 0, 88)
	st.anchors["illuminated_codex"] = st.wp(bmid, 32, (bz0 + bz1) / 2)
	st.anchors["pigment_jars"] = st.wp(px0 + 8, 28, pz0 + 8)
	st.anchors["candlestand"] = st.wp(csx, 54, csz)
	st.add_light(Vector3(st.wp(csx, 54, csz)) + Vector3(0.5, 0.5, 0.5), &"CANDLE", 3.0, 15.0)
	st.add_light(Vector3(st.wp(58, 40, 22)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 2.0, 16.0)
	st.add_light(Vector3(st.wp(bmid, 35, (bz0 + bz1) / 2 + 4)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.5, 10.0)


# ===================================================================== 3. chained_great_library_alcove

static func _build_chained_great_library_alcove(st: _LibBuildState) -> void:
	var cx := 62
	var cz := 60
	var seed_v := int(st.plan["seed"])

	# Grounded Cathedral Library Checkered Stone Floor + Royal Indigo & Crimson Woven Runner
	st.fill_ground_pad(&"flagstone", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var on_runner := lx >= 44 and lx <= 80 and lz >= 32 and lz <= st.lot.z - 8
			if on_runner:
				var is_edge := lx <= 47 or lx >= 77 or lz <= 35 or lz >= st.lot.z - 11
				var is_gold := (lx == 48 or lx == 76 or lz == 36 or lz == st.lot.z - 12) and lx >= 48 and lx <= 76 and lz >= 36 and lz <= st.lot.z - 12
				if is_edge:
					st.put_g(lx, -1, lz, &"royal_rug", 0)
				elif is_gold:
					st.put_g(lx, -1, lz, &"royal_rug", 2)
				else:
					var diamond := posmod(lx + lz, 10) == 0 or posmod(lx - lz, 10) == 0
					st.put_g(lx, -1, lz, &"royal_rug", 2 if diamond else 1)
			else:
				var chk := posmod((lx / 8) + (lz / 8), 2)
				var is_joint := posmod(lx, 8) == 0 or posmod(lz, 8) == 0
				if is_joint:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"flagstone" if chk == 0 else &"dstone", posmod(lx + lz + (seed_v & 3), 4))

	# Cathedral Ashlar Alcove Shell (back wall lz=8..14, left wall lx=8..14, rising to y=82!)
	for ly in range(0, 82):
		for lx in range(8, 114):
			for lz in range(8, 14):
				st.put_ashlar(lx, ly, lz, &"ashlar")
		for lz in range(14, 108):
			for lx in range(8, 14):
				st.put_ashlar(lx, ly, lz, &"ashlar")

	# Gothic Clerestory Rose & Lancet Stained-Glass Window high above Back Bookcase (y=68..80)
	for win_cx: int in [38, 66, 94]:
		for ly in range(69, 80):
			var hw := 7 if ly < 76 else maxi(2, 7 - (ly - 75) * 2)
			for dx in range(-hw - 1, hw + 2):
				var wx := win_cx + dx
				if absi(dx) <= hw:
					var mul := (dx == 0 or ly == 74)
					for lz in range(9, 14):
						if lz <= 11:
							st.put_g(wx, ly, lz, &"dstone" if mul else (&"stained_amber" if (dx % 2 == 0) else &"stained_blue"), 0)
						else:
							st.put_w(st.wp(wx, ly, lz), 0)
				else:
					st.fill_box_g(Vector3i(wx, ly, 8), Vector3i(wx, ly, 14), &"dstone", 0)

	# =====================================================================
	# TOWERING OAK GREAT LIBRARY BOOKCASES (Back 3-Bay + Left 2-Bay, y=0..66)
	# =====================================================================
	var book_palette: Array[StringName] = [&"book_crimson", &"book_indigo", &"book_emerald", &"book_ochre", &"book_plum"]
	var shelf_ys: Array[int] = [6, 17, 28, 39, 50]

	# --- A. Grand 3-Bay Back Bookcase (lx=18..108, lz=14..26, y=0..66) ---
	st.fill_box_g(Vector3i(18, 0, 14), Vector3i(108, 66, 16), &"doak", 1)  # solid bookcase back panel
	st.fill_box_g(Vector3i(18, 0, 16), Vector3i(108, 6, 26), &"doak", 0)   # heavy molded plinth base
	st.fill_box_g(Vector3i(17, 62, 14), Vector3i(109, 66, 28), &"doak", 0) # grand carved cornice crown
	st.fill_box_g(Vector3i(18, 63, 28), Vector3i(108, 64, 28), &"brass", 0) # gilded cornice trim
	# Vertical oak pilasters dividing 3 soaring bays
	for pil_x: int in [18, 47, 77, 105]:
		st.fill_box_g(Vector3i(pil_x, 0, 16), Vector3i(pil_x + 3, 64, 27), &"walnut", 0)
		st.fill_box_g(Vector3i(pil_x + 1, 57, 27), Vector3i(pil_x + 2, 60, 28), &"gold", 0)  # bay escutcheon plaque

	# 5 Dense Tiers of Multi-Colored Leather-Bound Tomes across all 3 back bays!
	for sy: int in shelf_ys:
		st.fill_box_g(Vector3i(18, sy, 16), Vector3i(108, sy + 1, 26), &"oak", 0)
		for bay: Array in [[22, 46], [51, 76], [81, 104]]:
			var bx := int(bay[0])
			var bx_end := int(bay[1])
			while bx <= bx_end - 2:
				var h_rnd := int(VoxelVolume.hash3(bx, sy, seed_v) * 100.0)
				var bw := 2 if (h_rnd % 3 != 0) else 3
				if bx + bw > bx_end:
					bw = bx_end - bx + 1
				var bh := 7 + (h_rnd % 3)  # 7..9 vox tall folios
				var bg: StringName = book_palette[(h_rnd / 7) % book_palette.size()]
				st.fill_box_g(Vector3i(bx, sy + 2, 17), Vector3i(bx + bw - 1, sy + 1 + bh, 24), bg, 0)
				# Cream parchment page block top + gleaming gold spine bands facing +Z!
				st.fill_box_g(Vector3i(bx, sy + 1 + bh, 18), Vector3i(bx + bw - 1, sy + 1 + bh, 23), &"parchment", 1)
				st.fill_box_g(Vector3i(bx, sy + 4, 25), Vector3i(bx + bw - 1, sy + 4, 25), &"gold", 0)
				st.fill_box_g(Vector3i(bx, sy + bh, 25), Vector3i(bx + bw - 1, sy + bh, 25), &"gold", 0)
				st.fill_box_g(Vector3i(bx, sy + 2, 25), Vector3i(bx + bw - 1, sy + 1 + bh, 25), bg, 1)
				# Re-stamp bright gold spine bands on front face z=25
				st.put_g(bx, sy + 4, 25, &"gold", 0)
				st.put_g(bx, sy + bh - 1, 25, &"gold", 0)
				bx += bw

	# --- B. Towering Left Wing Bookcase (lx=14..26, lz=30..98, y=0..66) ---
	st.fill_box_g(Vector3i(14, 0, 30), Vector3i(16, 66, 98), &"doak", 1)
	st.fill_box_g(Vector3i(16, 0, 30), Vector3i(26, 6, 98), &"doak", 0)
	st.fill_box_g(Vector3i(14, 62, 29), Vector3i(28, 66, 99), &"doak", 0)
	st.fill_box_g(Vector3i(28, 63, 30), Vector3i(28, 64, 98), &"brass", 0)
	for pil_z: int in [30, 62, 95]:
		st.fill_box_g(Vector3i(16, 0, pil_z), Vector3i(27, 64, pil_z + 3), &"walnut", 0)
		st.fill_box_g(Vector3i(27, 57, pil_z + 1), Vector3i(28, 60, pil_z + 2), &"gold", 0)
	for sy: int in shelf_ys:
		st.fill_box_g(Vector3i(16, sy, 30), Vector3i(26, sy + 1, 98), &"oak", 0)
		for bay: Array in [[34, 61], [66, 94]]:
			var bz := int(bay[0])
			var bz_end := int(bay[1])
			while bz <= bz_end - 2:
				var h_rnd := int(VoxelVolume.hash3(sy, bz, seed_v + 19) * 100.0)
				var bw := 2 if (h_rnd % 3 != 0) else 3
				if bz + bw > bz_end:
					bw = bz_end - bz + 1
				var bh := 7 + (h_rnd % 3)
				var bg: StringName = book_palette[(h_rnd / 5) % book_palette.size()]
				st.fill_box_g(Vector3i(17, sy + 2, bz), Vector3i(25, sy + 1 + bh, bz + bw - 1), bg, 0)
				st.put_g(25, sy + 4, bz, &"gold", 0)
				st.put_g(25, sy + bh - 1, bz, &"gold", 0)
				bz += bw

	# =====================================================================
	# SIGNATURE IRON LIBRARY CHAINS & INTEGRATED CHAINED READING LEDGE!
	# =====================================================================
	# Attached Slanted Chained-Book Desk Shelf protruding from Back Bookcase (lx=21..76, lz=27..35, y=19..22)
	st.fill_box_g(Vector3i(21, 19, 26), Vector3i(76, 21, 35), &"oak", 0)
	for br_x: int in [22, 48, 74]:
		st.tube_g(Vector3(br_x, 12, 26), Vector3(br_x, 19, 34), 1.3, 1.3, &"doak")
	# Continuous Wrought-Iron Chaining Lock-Rod running across shelf level y=27 & y=38!
	st.fill_box_g(Vector3i(19, 27, 27), Vector3i(106, 27, 27), &"iron", 0)
	st.fill_box_g(Vector3i(19, 38, 27), Vector3i(78, 38, 27), &"iron", 0)
	# Also iron chaining rod along Left Wing Bookcase (x=27)
	st.fill_box_g(Vector3i(27, 27, 31), Vector3i(27, 27, 96), &"iron", 0)

	# 4 Chained Open Folios resting on the reading shelf + Draped 6-Connected Iron Library Chains!
	for cf_x: int in [28, 40, 56, 68]:
		# Open leather-bound chained tome on shelf
		st.fill_box_g(Vector3i(cf_x - 3, 22, 29), Vector3i(cf_x + 3, 22, 34), &"book_crimson" if (cf_x % 8 == 4) else &"book_indigo", 0)
		st.fill_box_g(Vector3i(cf_x - 2, 23, 30), Vector3i(cf_x + 2, 23, 33), &"parchment", 0)
		st.put_g(cf_x, 23, 31, &"ink_black", 0)
		# Draped wrought-iron chain connecting iron lock-rod (y=27, z=27) down cleanly to brass book clasp!
		st.tube_g(Vector3(cf_x - 2, 27.0, 27.0), Vector3(cf_x - 2, 23.0, 28.5), 0.72, 0.72, &"iron")
		st.tube_g(Vector3(cf_x - 2, 23.0, 28.5), Vector3(cf_x - 2, 22.5, 30.0), 0.72, 0.72, &"iron")
		# Secondary draped swags hanging from upper iron rod y=38 down to lower rod y=27
		st.tube_g(Vector3(cf_x + 2, 38.0, 27.0), Vector3(cf_x + 2, 32.0, 28.2), 0.70, 0.70, &"iron")
		st.tube_g(Vector3(cf_x + 2, 32.0, 28.2), Vector3(cf_x + 2, 27.0, 27.0), 0.70, 0.70, &"iron")

	# =====================================================================
	# ROLLING WOODEN LIBRARY LADDER hooked onto Upper Iron Track Rail (lx=84..96, y=0..61)
	# =====================================================================
	# Continuous horizontal wrought-iron ladder track mounted below cornice (y=58, z=28)
	st.fill_box_g(Vector3i(19, 58, 28), Vector3i(107, 59, 28), &"iron", 0)
	for brk_x: int in [22, 48, 77, 105]:
		st.fill_box_g(Vector3i(brk_x, 58, 26), Vector3i(brk_x + 1, 59, 28), &"iron", 1)
	# Twin angled wooden ladder stiles grounded on brass floor casters at (y=0, z=43) -> hooking rail at (y=59, z=28)!
	var lad_l0 := Vector3(84.0, 1.0, 43.0)
	var lad_l1 := Vector3(84.0, 59.0, 28.5)
	var lad_r0 := Vector3(96.0, 1.0, 43.0)
	var lad_r1 := Vector3(96.0, 59.0, 28.5)
	# Brass rolling floor casters grounded at y=0
	st.fill_box_g(Vector3i(83, 0, 42), Vector3i(85, 2, 44), &"brass", 0)
	st.fill_box_g(Vector3i(95, 0, 42), Vector3i(97, 2, 44), &"brass", 0)
	st.tube_g(lad_l0, lad_l1, 1.25, 1.15, &"plank")
	st.tube_g(lad_r0, lad_r1, 1.25, 1.15, &"plank")
	# Curved iron ladder hooks gripping top rail
	st.fill_box_g(Vector3i(83, 58, 27), Vector3i(85, 61, 29), &"iron", 0)
	st.fill_box_g(Vector3i(95, 58, 27), Vector3i(97, 61, 29), &"iron", 0)
	# 9 crisp horizontal wooden rungs bridging left & right stiles
	for ri in range(1, 10):
		var t := float(ri) / 10.0
		var p_l := lad_l0.lerp(lad_l1, t)
		var p_r := lad_r0.lerp(lad_r1, t)
		st.tube_g(p_l, p_r, 0.90, 0.90, &"oak")

	# =====================================================================
	# SCHOLAR'S CARVED READING LECTERN, CANDELABRUM & FOLIO BENCH (Foreground Center)
	# =====================================================================
	var lx_c := 62
	var lz_c := 68
	# Stepped octagonal walnut pedestal base grounded cleanly at y=0
	st.fill_box_g(Vector3i(lx_c - 7, 0, lz_c - 7), Vector3i(lx_c + 7, 2, lz_c + 7), &"doak", 0)
	st.fill_box_g(Vector3i(lx_c - 5, 3, lz_c - 5), Vector3i(lx_c + 5, 5, lz_c + 5), &"walnut", 0)
	st.fill_box_g(Vector3i(lx_c - 3, 6, lz_c - 3), Vector3i(lx_c + 3, 27, lz_c + 3), &"walnut", 1)
	# Four carved scroll buttresses gripping the lectern column
	for sd: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		st.tube_g(Vector3(lx_c + sd.x * 6, 4, lz_c + sd.y * 6), Vector3(lx_c + sd.x * 3, 18, lz_c + sd.y * 3), 1.3, 1.1, &"oak")
	# Brass reading collar + slanted walnut reading desk top with matte crimson velvet runner!
	st.fill_box_g(Vector3i(lx_c - 4, 27, lz_c - 4), Vector3i(lx_c + 4, 28, lz_c + 4), &"brass", 0)
	for dz in range(-8, 9):
		var ty := 29 + (8 - dz) / 2
		st.fill_box_g(Vector3i(lx_c - 12, 28, lz_c + dz), Vector3i(lx_c + 12, ty, lz_c + dz), &"walnut", 0)
		if dz >= -6 and dz <= 6:
			st.fill_box_g(Vector3i(lx_c - 9, ty + 1, lz_c + dz), Vector3i(lx_c + 9, ty + 1, lz_c + dz), &"crimson_cloth", 0)
	# Hanging velvet lectern banner down front face (dz=+8, matte non-swaying cloth!)
	st.fill_box_g(Vector3i(lx_c - 6, 17, lz_c + 8), Vector3i(lx_c + 6, 28, lz_c + 8), &"crimson_cloth", 0)
	st.fill_box_g(Vector3i(lx_c - 6, 17, lz_c + 8), Vector3i(lx_c + 6, 17, lz_c + 8), &"gold", 0)
	# Giant Open Royal Chronicle Folio perched atop lectern with gold leaf & brass clasps!
	for dz in range(-5, 6):
		var fy := 31 + (8 - dz) / 2
		st.fill_box_g(Vector3i(lx_c - 8, fy, lz_c + dz), Vector3i(lx_c + 8, fy, lz_c + dz), &"book_indigo", 0)
		for dx in range(-7, 8):
			if dx == 0:
				st.put_g(lx_c, fy + 1, lz_c + dz, &"leather", 1)
			else:
				var is_gold_c := (dx <= -4 and dz <= -2 and dz >= -4)
				var is_ink := (dz % 2 == 0) and absi(dx) >= 2 and absi(dx) <= 6
				st.put_g(lx_c + dx, fy + 1, lz_c + dz, &"gold_shimmer" if is_gold_c else (&"ink_black" if is_ink else &"parchment"), 0)

	# Tall 3-Branch Brass Library Candelabrum Lamp flanking left of lectern (lx=38, lz=66, y=0..48)
	var clx := 38
	var clz := 66
	st.fill_box_g(Vector3i(clx - 4, 0, clz - 4), Vector3i(clx + 4, 2, clz + 4), &"brass", 1)
	st.fill_box_g(Vector3i(clx - 1, 3, clz - 1), Vector3i(clx + 1, 40, clz + 1), &"brass", 0)
	st.tube_g(Vector3(clx, 36, clz), Vector3(clx - 6, 41, clz), 0.9, 0.85, &"brass")
	st.tube_g(Vector3(clx, 36, clz), Vector3(clx + 6, 41, clz), 0.9, 0.85, &"brass")
	for br_x: int in [clx - 6, clx, clx + 6]:
		var by := 42 if br_x != clx else 41
		st.fill_box_g(Vector3i(br_x - 1, by, clz - 1), Vector3i(br_x + 1, by + 4, clz + 1), &"wax_cream", 0)
		st.put_g(br_x, by + 5, clz, &"candle_flame", 0)
		st.put_g(br_x, by + 6, clz, &"candle_flame", 0)

	# Scholar's Folio Reading Table & Stacked Volumes on right foreground (lx=86..106, lz=68..88)
	st.fill_box_g(Vector3i(88, 0, 70), Vector3i(90, 15, 72), &"doak", 0)
	st.fill_box_g(Vector3i(102, 0, 70), Vector3i(104, 15, 72), &"doak", 0)
	st.fill_box_g(Vector3i(88, 0, 84), Vector3i(90, 15, 86), &"doak", 0)
	st.fill_box_g(Vector3i(102, 0, 84), Vector3i(104, 15, 86), &"doak", 0)
	st.fill_box_g(Vector3i(87, 15, 69), Vector3i(105, 17, 87), &"oak", 0)
	# Tower of stacked bound chronicles + brass reading lamp
	st.fill_box_g(Vector3i(89, 18, 72), Vector3i(96, 20, 79), &"book_crimson", 0)
	st.fill_box_g(Vector3i(90, 21, 73), Vector3i(96, 23, 79), &"book_emerald", 0)
	st.fill_box_g(Vector3i(90, 24, 74), Vector3i(95, 25, 78), &"book_ochre", 0)
	st.fill_box_g(Vector3i(99, 18, 72), Vector3i(103, 19, 76), &"brass", 1)
	st.fill_box_g(Vector3i(100, 20, 73), Vector3i(102, 23, 75), &"lamp", 0)
	st.fill_box_g(Vector3i(99, 24, 72), Vector3i(103, 25, 76), &"brass", 0)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 0, lz_c + 14)
	st.anchors["reading_lectern"] = st.wp(lx_c, 36, lz_c)
	st.anchors["rolling_ladder"] = st.wp(90, 32, 36)
	st.anchors["chained_shelf"] = st.wp(56, 24, 31)
	st.add_light(Vector3(st.wp(clx, 47, clz)) + Vector3(0.5, 0.5, 0.5), &"CANDLE", 2.8, 16.0)
	st.add_light(Vector3(st.wp(101, 23, 74)) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.2, 13.0)
	st.add_light(Vector3(st.wp(66, 73, 22)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 2.0, 18.0)


# ===================================================================== 4. pamphlet_broadside_kiosk

static func _build_pamphlet_broadside_kiosk(st: _LibBuildState) -> void:
	var cx := 56
	var cz := 54
	var seed_v := int(st.plan["seed"])

	# Grounded Cobblestone Town Square Street Corner with Ashlar Curb Island
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			if d <= 42.0:
				var ring_joint := absf(fmod(d, 6.0)) < 0.8
				var ang := atan2(float(lz - cz), float(lx - cx))
				var rad_joint := absf(fmod(ang + PI, PI / 10.0)) < 0.04
				if ring_joint or rad_joint:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"cobble", posmod(roundi(d) + (seed_v & 3), 4))
			else:
				var n := VoxelVolume.hash3(lx + seed_v, 5, lz)
				if n < 0.14:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))
				elif posmod(lx, 5) == 0 or posmod(lz, 5) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"flagstone", posmod(lx + lz, 4))

	# Raised Octagonal Dressed Stone Street-Corner Plinth Island (y=0..3)
	for ly in range(0, 4):
		var rad := 30 - ly
		for lz in range(cz - rad, cz + rad + 1):
			for lx in range(cx - rad, cx + rad + 1):
				if _in_octagon(lx - cx, lz - cz, rad):
					if ly == 3 and not _in_octagon(lx - cx, lz - cz, rad - 2):
						st.put_g(lx, ly, lz, &"dstone", 0)
					else:
						st.put_ashlar(lx, ly, lz, &"ashlar")

	# Timber-Framed Street-Corner Broadside Notice Kiosk Core (lx=cx-16..cx+16, lz=cz-16..cz+16, y=4..48)
	var k0 := cx - 16
	var k1 := cx + 16
	var kz0 := cz - 16
	var kz1 := cz + 16
	# Dressed stone kiosk base waist (y=4..11)
	st.fill_masonry_box(Vector3i(k0, 4, kz0), Vector3i(k1, 11, kz1), &"ashlar")
	st.fill_box_g(Vector3i(k0 - 1, 11, kz0 - 1), Vector3i(k1 + 1, 12, kz1 + 1), &"dstone", 0)
	# Timber-paneled core kiosk body (y=12..46) flush to k0..k1, kz0..kz1 so every poster sits 6-connected!
	st.fill_box_g(Vector3i(k0, 12, kz0), Vector3i(k1, 46, kz1), &"plank", 1)
	# Four massive proud dark-oak corner timber posts + overhanging header beams
	for px: int in [k0 - 1, k1 - 2]:
		for pz: int in [kz0 - 1, kz1 - 2]:
			st.fill_box_g(Vector3i(px, 4, pz), Vector3i(px + 3, 48, pz + 3), &"doak", 0)
	st.fill_box_g(Vector3i(k0 - 1, 44, kz0 - 1), Vector3i(k1 + 1, 47, kz1 + 1), &"doak", 1)

	# =====================================================================
	# PLASTERED FRESHLY PRINTED BROADSHEETS ON ALL 4 TIMBER NOTICE FACES!
	# =====================================================================
	# Front (+Z) & Back (-Z) Notice Boards: 5 distinct pinned broadsheets per face (Royal Edict, Satire, Guild Notice!)
	var posters_z := [
		[-12, 30, 8, 11, &"vermilion",   true],   # Top-left Royal Edict with crimson wax seal
		[-2,  29, 9, 12, &"ink_black",   false],  # Center-top Satirical Broadsheet
		[8,   31, 6, 9,  &"ultramarine", false],  # Top-right Guild Broadside
		[-11, 15, 9, 11, &"ink_black",   true],   # Bottom-left Censored/Banned Pamphlet with red X slash!
		[1,   16, 11, 10, &"vermilion",  false],  # Bottom-right Chronicle News Sheet
	]
	for face_z: int in [kz1, kz0]:
		var out_z := face_z + (1 if face_z == kz1 else -1)
		for ps: Array in posters_z:
			var px0 := cx + int(ps[0])
			var py0 := int(ps[1])
			var pw := int(ps[2])
			var ph := int(ps[3])
			var accent: StringName = ps[4]
			var has_seal := bool(ps[5])
			for dy in range(0, ph):
				for dx in range(0, pw):
					var is_hdr := (dy == ph - 2 and dx >= 1 and dx <= pw - 2)
					var is_txt := (dy >= 2 and dy <= ph - 4 and (dy % 2 == 0) and dx >= 1 and dx <= pw - 2)
					var g_use := &"parchment"
					if is_hdr:
						g_use = accent
					elif is_txt:
						g_use = &"ink_black"
					elif has_seal and dy == 1 and dx == pw / 2:
						g_use = &"vermilion"
					elif has_seal and accent == &"ink_black" and (dx == dy or dx == pw - 1 - dy):
						g_use = &"vermilion"  # Censor's crimson cross-out slash!
					st.put_g(px0 + dx, py0 + dy, out_z, g_use, 0)
			# Iron mounting tacks at top corners
			st.put_g(px0, py0 + ph - 1, out_z, &"iron", 0)
			st.put_g(px0 + pw - 1, py0 + ph - 1, out_z, &"iron", 0)

	# Left (-X) & Right (+X) Notice Boards also plastered with pinned broadsheets!
	for face_x: int in [k1, k0]:
		var out_x := face_x + (1 if face_x == k1 else -1)
		for ps: Array in posters_z:
			var pz0 := cz + int(ps[0])
			var py0 := int(ps[1])
			var pw := int(ps[2])
			var ph := int(ps[3])
			var accent: StringName = ps[4]
			for dy in range(0, ph):
				for dz in range(0, pw):
					var is_hdr := (dy == ph - 2 and dz >= 1 and dz <= pw - 2)
					var is_txt := (dy >= 2 and dy <= ph - 4 and (dy % 2 == 0) and dz >= 1 and dz <= pw - 2)
					st.put_g(out_x, py0 + dy, pz0 + dz, accent if is_hdr else (&"ink_black" if is_txt else &"broadsheet"), 0)

	# Steep Overhanging Shingled Pagoda Kiosk Roof (y=47..69) sheltering broadsheets from rain!
	for step in range(0, 21):
		var ly := 47 + step
		var half := maxi(2, 23 - step)
		for lz in range(cz - half, cz + half + 1):
			for lx in range(cx - half, cx + half + 1):
				var on_edge := absi(lx - cx) >= half - 1 or absi(lz - cz) >= half - 1
				var on_hip := absi(absi(lx - cx) - absi(lz - cz)) <= 1
				if ly == 47 or on_edge:
					if on_hip:
						st.put_g(lx, ly, lz, &"doak", 0)
					elif step % 3 == 0:
						st.put_g(lx, ly, lz, &"slate", posmod(lx + lz, 3))
					else:
						st.put_g(lx, ly, lz, &"cedar", posmod((lx / 2) + step, 4))
	# Ornate Brass & Iron Roof Finial Spire
	st.fill_box_g(Vector3i(cx - 2, 68, cz - 2), Vector3i(cx + 2, 70, cz + 2), &"brass", 0)
	st.fill_box_g(Vector3i(cx, 71, cz), Vector3i(cx, 76, cz), &"gold", 0)

	# =====================================================================
	# SUSPENDED BRASS TOWN CRIER'S BELL & PULL-ROPE (Front Gable Bracket, +Z)
	# =====================================================================
	# Projecting wrought-iron bell-arm out from front timber frieze at y=46, z=kz1+1..kz1+9
	st.fill_box_g(Vector3i(cx - 1, 45, kz1), Vector3i(cx + 1, 47, kz1 + 9), &"iron", 0)
	st.tube_g(Vector3(cx, 38, kz1 + 1), Vector3(cx, 46, kz1 + 8), 1.0, 1.0, &"iron")
	# Flared Sculpted Brass Town Crier's Bell hanging directly beneath arm (y=36..45, z=kz1+7)
	var bell_z := kz1 + 7
	st.fill_box_g(Vector3i(cx - 1, 44, bell_z - 1), Vector3i(cx + 1, 45, bell_z + 1), &"brass", 1)
	for by_off in range(0, 7):
		var by := 43 - by_off
		var br := 1.6 + float(by_off) * 0.42
		var ibr := ceili(br)
		for dz in range(-ibr, ibr + 1):
			for dx in range(-ibr, ibr + 1):
				var dd := sqrt(float(dx * dx + dz * dz))
				if dd <= br and (by_off == 0 or dd >= br - 1.3):
					st.put_g(cx + dx, by, bell_z + dz, &"gold" if by_off == 6 else &"brass", 0 if dx < 0 else 1)
	# Iron bell clapper & hemp pull-rope descending straight down and tying into front counter cleat!
	st.fill_box_g(Vector3i(cx, 35, bell_z), Vector3i(cx, 44, bell_z), &"iron", 0)
	st.line6_g(Vector3i(cx, 35, bell_z), Vector3i(cx + 7, 22, kz1 + 5), &"rope", 0)
	st.fill_box_g(Vector3i(cx + 7, 17, kz1 + 5), Vector3i(cx + 7, 22, kz1 + 5), &"rope", 1)

	# =====================================================================
	# FRONT HAWKER COUNTER, BUNDLED PAMPHLET STACKS & STREET CORNER LANTERN
	# =====================================================================
	# Attached oak distribution shelf across front (+Z, lz=kz1+1..kz1+9, y=14..16)
	st.fill_box_g(Vector3i(k0 + 2, 15, kz1 + 1), Vector3i(k1 - 2, 16, kz1 + 9), &"oak", 0)
	for leg_x: int in [k0 + 3, k1 - 4]:
		st.fill_box_g(Vector3i(leg_x, 4, kz1 + 7), Vector3i(leg_x + 1, 15, kz1 + 8), &"doak", 0)
	# Three crisp Bundled Pamphlet Stacks tied with hemp twine sitting on counter + Brass Hand-Bell!
	for stk: Array in [[cx - 11, 5], [cx - 3, 7], [cx + 5, 4]]:
		var sx := int(stk[0])
		var sh := int(stk[1])
		st.fill_box_g(Vector3i(sx, 17, kz1 + 2), Vector3i(sx + 5, 16 + sh, kz1 + 7), &"parchment", 0)
		st.fill_box_g(Vector3i(sx, 17 + sh / 2, kz1 + 2), Vector3i(sx + 5, 17 + sh / 2, kz1 + 7), &"rope", 0)
		st.put_g(sx + 2, 16 + sh, kz1 + 4, &"vermilion", 0)
	# Wooden Hawker's Pamphlet Delivery Crate grounded on curbstone left-front
	var crx := cx - 22
	var crz := cz + 20
	st.fill_box_g(Vector3i(crx - 5, 4, crz - 4), Vector3i(crx + 5, 12, crz + 4), &"cedar", 1)
	st.fill_box_g(Vector3i(crx - 3, 12, crz - 2), Vector3i(crx + 3, 16, crz + 2), &"broadsheet", 0)
	st.fill_box_g(Vector3i(crx - 3, 14, crz - 2), Vector3i(crx + 3, 14, crz + 2), &"rope", 0)

	# Tall Wrought-Iron Street-Corner Lantern Post right-front (lx=cx+24, lz=cz+22, y=0..48)
	var slx := cx + 24
	var slz := cz + 22
	st.fill_box_g(Vector3i(slx - 2, 0, slz - 2), Vector3i(slx + 2, 6, slz + 2), &"dstone", 0)
	st.fill_box_g(Vector3i(slx - 1, 6, slz - 1), Vector3i(slx + 1, 41, slz + 1), &"iron", 1)
	st.fill_box_g(Vector3i(slx - 6, 39, slz - 1), Vector3i(slx + 1, 40, slz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(slx - 6, 34, slz - 1), Vector3i(slx - 4, 38, slz + 1), &"lamp", 0)
	st.fill_box_g(Vector3i(slx - 7, 39, slz - 2), Vector3i(slx - 3, 41, slz + 2), &"copper", 0)
	st.put_g(slx - 5, 42, slz, &"brass", 0)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 4, kz1 + 12)
	st.anchors["criers_bell"] = st.wp(cx, 40, bell_z)
	st.anchors["notice_board"] = st.wp(cx, 28, kz1 + 1)
	st.anchors["pamphlet_counter"] = st.wp(cx, 18, kz1 + 5)
	st.add_light(Vector3(st.wp(slx - 5, 36, slz)) + Vector3(0.5, 0.5, 0.5), &"WARM", 2.8, 16.0)
	st.add_light(Vector3(st.wp(cx, 40, bell_z + 4)) + Vector3(0.5, 0.5, 0.5), &"WARM", 1.4, 10.0)


# ===================================================================== Geometry & 4-Way Rotation Helpers

static func _in_octagon(dx: int, dz: int, r: int) -> bool:
	var ax := absi(dx)
	var az := absi(dz)
	if ax > r or az > r:
		return false
	return (ax + az) <= roundi(float(r) * 1.42)


static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	# facing == (-1, 0, 0)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_src - s_origin
	var rp := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rp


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
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _LibBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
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

	func fill_ground_pad(surface_group := &"flagstone", sub_group := &"drock") -> void:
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

	func add_light(world_pos: Vector3, kind := &"WARM", energy := 1.8, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": LibraryPressVoxelBuilder.audit_palette(pal),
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
		res["hash"] = LibraryPressVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
