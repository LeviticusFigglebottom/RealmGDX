class_name BossVoxelBuilder
extends RefCounted
## Deterministic 3D dark-fantasy voxel builder for Named Chronicle Lair Bosses & Relic Sanctum
## Dioramas (`game/monsters/bosses/`).
##
## Exact 4 dark-fantasy boss & sanctum-altar dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `elder_barrow_wight`      — Crowned obsidian-and-bone wight sovereign rising before a runed
##                                  sarcophagus with glowing spectral blade & cyan cold-flame braziers.
##   2. `ironhide_troll_matriarch`— Towering mossy-backed cavern troll with colossal iron-banded
##                                  stone maul & craggy boulder-arch den.
##   3. `ashwing_wyrm_broodmother`— Coiled obsidian-and-ember drake perched atop a scorched gold
##                                  hoard dais with glowing molten coals & volcanic spires.
##   4. `gilded_relic_reliquary`  — Carved Gothic stone-and-brass boss trophy shrine displaying a
##                                  forged named relic greatsword & crown under radiant stained light.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to the grounded pad at y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 190`)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons)

const ALL_DIORAMAS: Array[StringName] = [
	&"elder_barrow_wight",
	&"ironhide_troll_matriarch",
	&"ashwing_wyrm_broodmother",
	&"gilded_relic_reliquary",
]

const LOT_SIZES := {
	&"elder_barrow_wight":       Vector3i(112, 80, 112),
	&"ironhide_troll_matriarch": Vector3i(120, 84, 112),
	&"ashwing_wyrm_broodmother": Vector3i(128, 84, 120),
	&"gilded_relic_reliquary":   Vector3i(112, 84, 112),
}

const DEFAULT_BIOME := {
	&"elder_barrow_wight":       &"underdeep",
	&"ironhide_troll_matriarch": &"deepwood",
	&"ashwing_wyrm_broodmother": &"pine_upland",
	&"gilded_relic_reliquary":   &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.35, 0.72, 0.58)

## Compact dark-fantasy boss palette groups (strictly <= 185 / 255 entries, preserving Surface + glow).
const _BOSS_PALETTE_GROUPS := [
	# Core masonry & terrain
	[&"stone",     ["#6c6860", "#5c5854", "#807870", "#4d4a46"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",    ["#4c4844", "#3d3a38", "#585450"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"obsidian",  ["#141620", "#1e2130", "#292e42", "#373e56"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"basalt",    ["#232228", "#2f2e36", "#3c3a44", "#19181d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dcobble",   ["#32343b", "#3f4149", "#4e5059", "#5e606b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dflag",     ["#383a42", "#464852", "#555762", "#2c2e35"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",     ["#262426", "#333033", "#413d41", "#4e4a4e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",    ["#8c8578", "#7c7568", "#9e978a", "#696358"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite",   ["#585c64", "#6a6e77", "#474a52", "#7c808a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",    ["#1a191e", "#242228"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"ddirt",     ["#2c241d", "#3a2f26", "#211b15"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"ash",       ["#5e5a58", "#4b4745", "#726e6b"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"char",      ["#1a1513", "#261f1b", "#100d0b"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"dwater",    ["#162a2e", "#203d42", "#2d5258"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Flora, moss & cave fungus
	[&"dmoss",     ["#224a20", "#2f602b", "#3e7836", "#183617"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",      ["#386a26", "#4a8232", "#2b541e"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"hmoss",     ["#1d401b", "#2a5626", "#142e13"],            VoxelPalette.HANG_SWAY, false, VoxelPalette.Surface.HANG],
	[&"fstem",     ["#9ab2aa", "#bed4cc"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"fungus",    ["#24c6b2", "#58eedc", "#9cfff4"],            0.0, true,  VoxelPalette.Surface.GLASS],

	# Bones, hides, scales & wings (lit -> shadowed order for form shading)
	[&"bone",      ["#e8e2cc", "#ccc3aa", "#a69c84", "#7a725f"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"horn",      ["#948268", "#76664f", "#584b39", "#3d3326"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"trollhide", ["#5d6962", "#4b5650", "#3a433e", "#29302c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"trollbelly",["#7c8074", "#666a60", "#51544c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"wyrmscale", ["#3d3440", "#2b2530", "#1e1922", "#141018"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wyvernred", ["#aa3a28", "#882a1c", "#641e14", "#44130d"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"membrane",  ["#5e2420", "#461918", "#301012", "#1f0a0c"], 0.0, false, VoxelPalette.Surface.SKIN],

	# Metals, timber & drapery
	[&"iron",      ["#60646e", "#4b4e57", "#363840", "#24262b"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"rust",      ["#723f26", "#58301d", "#3e2214"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",    ["#e4eaf4", "#c0cad8", "#94a0b0", "#6c7686"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",     ["#e2b252", "#b88a34", "#866220", "#5c4214"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",      ["#ffec8c", "#f4ca4c", "#cca028", "#967016"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wood",      ["#6c482b", "#563820", "#422a17"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",   ["#744a2c", "#5b3820", "#442816"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"black",     ["#262430", "#1b1922", "#121017"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"dcloth",    ["#3e3250", "#2d243b", "#1e1829"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rag",       ["#54525c", "#403e47", "#2e2c34"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"damask",    ["#a42834", "#821d27", "#5e131b", "#400c12"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wax",       ["#ebe0c2", "#cfc29e"],                       0.0, false, VoxelPalette.Surface.SKIN],

	# Spectral & molten emissive accents (glow = true)
	[&"ecto",      ["#90e8e0", "#68c4be", "#449896"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"coldlamp",  ["#9ef8ff", "#d4fffb", "#48d8ee"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ghostlight",["#68f6df", "#aefcf0", "#2ec2b2"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember",     ["#ffbe40", "#ff7a1e", "#d63c0e"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"hot",       ["#ffea84", "#ffa42e", "#ff5812"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",      ["#ffea96", "#ffc254"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"holy",      ["#fff8d6", "#e8dc9e", "#c8f4ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained",   ["#d2263c", "#2662d2", "#f0b82e", "#28a25e", "#8e3cd4"], 0.0, true, VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"barrow_wight", "wight", "wight_sovereign":
			return &"elder_barrow_wight"
		"troll_matriarch", "troll", "cavern_troll":
			return &"ironhide_troll_matriarch"
		"ashwing_wyrm", "wyrm", "broodmother", "drake":
			return &"ashwing_wyrm_broodmother"
		"relic_reliquary", "reliquary", "shrine", "altar":
			return &"gilded_relic_reliquary"
	return &"elder_barrow_wight"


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


## Builds a deterministic compact 8-bit `VoxelPalette` strictly < 255 entries (`~148`) tuned for
## dark-fantasy boss dioramas and optional M4 biome tint alignment.
static func boss_profile(biome_id: StringName = &"underdeep", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"underdeep"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("boss_" + String(valid_b))
	for row: Array in _BOSS_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	# Subtle biome alignment without mutating palette entry count
	if valid_b == &"deepwood":
		pal._tint_group(&"dmoss", ["#194e2c", "#24663c", "#32804c", "#123820"])
		pal._tint_group(&"dcobble", ["#2d362f", "#39443b", "#465348", "#566458"])
	elif valid_b == &"pine_upland":
		pal._tint_group(&"granite", ["#525864", "#646b78", "#414650", "#767e8c"])
	elif valid_b == &"temperate_meadow":
		pal._tint_group(&"ashlar", ["#9a9180", "#898070", "#aca392", "#756d5e"])

	return {
		"biome": valid_b,
		"culture": M4BiomeData.resolve_culture_id(culture, valid_b),
		"data_dir": data_dir,
		"palette": pal,
		"materials": {
			"ground": &"dflag",
			"sub": &"drock",
			"stone": &"dcobble",
			"timber": &"wood",
		},
	}


## Pure deterministic planner for all 4 dark-fantasy boss & reliquary dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"elder_barrow_wight")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"underdeep")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 701))), 701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var relic_tint := clampi(_safe_int(spec.get("relic_tint", ctx.get("relic_tint", 0)), 0), 0, 4)

	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(112, 80, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"relic_tint": relic_tint,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned boss diorama into `world` anchored at `origin` (lot NW corner, origin.y = ground level).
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
	var prof := boss_profile(biome, &"", str(norm.get("data_dir", "")))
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
		var st := _BossBuildState.new(world, pal, prof, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BossBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _BossBuildState) -> void:
	match did:
		&"elder_barrow_wight":
			_build_elder_barrow_wight(st)
		&"ironhide_troll_matriarch":
			_build_ironhide_troll_matriarch(st)
		&"ashwing_wyrm_broodmother":
			_build_ashwing_wyrm_broodmother(st)
		&"gilded_relic_reliquary":
			_build_gilded_relic_reliquary(st)


# ===================================================================== 1. elder_barrow_wight

static func _build_elder_barrow_wight(st: _BossBuildState) -> void:
	var cx := 56
	var cz := 56
	var seed_v := int(st.plan["seed"])

	# Grounded tomb floor pad: dark crypt flagstones + damp barrow moss edges
	st.fill_ground_pad(&"dflag", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var d_center := Vector2(float(lx - cx), float(lz - cz)).length()
			var n := VoxelVolume.hash3(lx + seed_v, 7, lz)
			if d_center > 38.0 and n < 0.34:
				st.put_g(lx, -1, lz, &"dmoss", posmod(lx + lz, 4))
			elif posmod(lx, 8) == 0 or posmod(lz, 8) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				st.put_g(lx, -1, lz, &"dflag", posmod((lx / 8) + (lz / 8), 3))

	# Ceremonial stepped obsidian ritual dais (center 56, 52; radius 26 -> 20)
	for step in 3:
		var rad := 27 - step * 3
		var y0 := step * 2
		var y1 := y0 + 1
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var dist := maxf(absf(float(dx)), absf(float(dz)))
				var oct := (absf(float(dx)) + absf(float(dz))) * 0.72
				if dist <= float(rad) and oct <= float(rad):
					var is_rim := (dist >= float(rad) - 1.2 or oct >= float(rad) - 1.2)
					for y in range(y0, y1 + 1):
						var grp := &"obsidian" if is_rim else &"dcobble"
						var idx := 2 if (is_rim and y == y1) else (1 if is_rim else posmod(dx + dz, 3))
						st.put_g(cx + dx, y, 52 + dz, grp, idx)

	# Glowing cyan spectral rune circle inlaid flush on dais top (y = 5)
	for deg in range(0, 360, 4):
		var a := deg_to_rad(float(deg))
		var rx := cx + roundi(cos(a) * 16.0)
		var rz := 52 + roundi(sin(a) * 16.0)
		st.put_g(rx, 5, rz, &"coldlamp", 0 if (deg % 16 == 0) else 2)
	for k in range(-14, 15):
		if absi(k) >= 7:
			st.put_g(cx + k, 5, 52, &"ghostlight", 0)
			st.put_g(cx, 5, 52 + k, &"ghostlight", 0)

	# Ruined Barrow Funerary Vault Archway behind sarcophagus (lz = 14..22)
	for side: int in [-1, 1]:
		var px := cx + side * 28
		st.fill_masonry_box(Vector3i(px - 5, -1, 13), Vector3i(px + 5, 54, 22), &"dcobble")
		# Obsidian vertical ribs + iron clamp bands
		st.fill_box_g(Vector3i(px - 6, 0, 15), Vector3i(px + 6, 4, 20), &"obsidian", 1)
		for by: int in [16, 32, 48]:
			st.fill_box_g(Vector3i(px - 6, by, 14), Vector3i(px + 6, by + 1, 21), &"iron", 1)
		# Carved cyan glowing glyph strips down inner pillar face
		var inner_x := px - side * 5
		for gy in range(10, 46, 4):
			st.put_g(inner_x, gy, 22, &"coldlamp", 0)
			st.put_g(inner_x, gy + 1, 22, &"coldlamp", 2)

	# Pointed Vault Arch spanning the two pillars (6-connected solid curve, y = 52..72)
	for dx in range(-28, 29):
		var t := absf(float(dx)) / 28.0
		var arch_y := 71 - int(round(pow(t, 1.55) * 20.0))
		# Slight ancient weathered notch on the left crest for dramatic ruined silhouette
		var top_pad := 5 if (dx < -4 or dx > 8) else 3
		for dy in range(0, top_pad):
			for dz in range(14, 22):
				var is_trim := (dy == 0 or dz == 21)
				st.put_g(cx + dx, arch_y + dy, dz, &"obsidian" if is_trim else &"dcobble", 2 if is_trim else posmod(dx + dy, 3))
		# Hanging barrow moss strands beneath the arch (rooted cleanly to arch_y - 1!)
		if posmod(dx + seed_v, 7) == 0 and absi(dx) > 6 and absi(dx) < 23:
			var mlen := 3 + posmod(absi(dx) * 3, 5)
			st.fill_box_g(Vector3i(cx + dx, arch_y - mlen, 18), Vector3i(cx + dx, arch_y - 1, 18), &"hmoss", 0)

	# Massive Runed Obsidian Sarcophagus right behind the rising sovereign (lx = 36..76, lz = 25..39)
	st.fill_box_g(Vector3i(35, 0, 24), Vector3i(77, 5, 40), &"obsidian", 1)
	st.fill_box_g(Vector3i(37, 6, 26), Vector3i(75, 19, 38), &"obsidian", 2)
	# Recessed glowing cyan crypt core visible inside the opened sarcophagus
	st.fill_box_g(Vector3i(41, 14, 28), Vector3i(71, 19, 36), &"coldlamp", 2)
	st.fill_box_g(Vector3i(43, 18, 30), Vector3i(69, 19, 35), &"ghostlight", 0)
	# Carved bone skull relief + glowing cyan runes along the front sarcophagus face (lz = 38)
	for rx in range(40, 73, 4):
		st.fill_box_g(Vector3i(rx, 9, 38), Vector3i(rx, 15, 38), &"coldlamp", 0 if (rx % 8 == 0) else 2)
		st.put_g(rx + 1, 12, 38, &"coldlamp", 1)
	st.fill_box_g(Vector3i(53, 10, 39), Vector3i(59, 16, 39), &"bone", 1)
	st.put_g(54, 14, 39, &"coldlamp", 0)
	st.put_g(58, 14, 39, &"coldlamp", 0)
	# Heavy cracked sarcophagus stone lid slid askew onto the rear edge (solidly seated on sarcophagus rim!)
	st.fill_box_g(Vector3i(34, 20, 22), Vector3i(76, 23, 32), &"dcobble", 1)
	st.fill_box_g(Vector3i(36, 24, 23), Vector3i(74, 25, 31), &"obsidian", 2)
	st.fill_box_g(Vector3i(42, 26, 26), Vector3i(70, 26, 28), &"iron", 1)

	# 4 Wrought-Iron Cyan Cold-Flame Braziers flanking the sanctum
	var brazier_pts: Array[Vector3i] = [
		Vector3i(24, 0, 68),
		Vector3i(88, 0, 68),
		Vector3i(22, 0, 34),
		Vector3i(90, 0, 34),
	]
	for bp: Vector3i in brazier_pts:
		_build_cold_flame_brazier(st, bp.x, bp.y, bp.z)

	# Weathered Standing Runestones at outer forecourt flanks
	for side: int in [-1, 1]:
		var rx := cx + side * 40
		var rz := 84
		st.fill_box_g(Vector3i(rx - 3, -1, rz - 2), Vector3i(rx + 3, 14, rz + 2), &"dcobble", 1)
		st.fill_box_g(Vector3i(rx - 2, 15, rz - 1), Vector3i(rx + 2, 22, rz + 1), &"obsidian", 2)
		st.fill_box_g(Vector3i(rx, 5, rz + 2), Vector3i(rx, 18, rz + 2), &"coldlamp", 2)
		st.put_g(rx - 1, 12, rz + 2, &"coldlamp", 0)
		st.put_g(rx + 1, 15, rz + 2, &"coldlamp", 0)

	# ========= HERO SCULPT: ELDER BARROW WIGHT SOVEREIGN (centered cx=56, cz=54, y=6..62) =========
	var wx := 56.0
	var wz := 55.0

	# 1. Flowing Tattered Funerary Cloak & Mantle rooted solidly onto the dais (y = 6..37)
	for y in range(6, 38):
		var t := float(y - 6) / 31.0
		var rx := lerpf(13.5, 7.6, pow(t, 0.72))
		var rz := lerpf(10.5, 5.2, pow(t, 0.72))
		var z_shift := lerpf(-2.0, 0.0, t)
		for dz in range(-12, 13):
			for dx in range(-15, 16):
				var fx := float(dx) / rx
				var fz := (float(dz) - z_shift) / rz
				var r2 := fx * fx + fz * fz
				if r2 > 1.0:
					continue
				# Open front mantle V-slit from y=6..30 to reveal armored legs & skeletal ribcage!
				if dz > 2 and absi(dx) < int(lerpf(6.0, 3.0, t)) and y < 31:
					continue
				var is_edge := r2 > 0.78
				var fold := posmod(dx + y / 4, 3)
				var grp := &"dcloth" if (fold == 0 and not is_edge) else (&"rag" if y < 11 else &"black")
				if is_edge and dz > 0 and y >= 10:
					grp = &"gold" if (posmod(y, 5) == 0) else &"iron"
				st.put_g(int(wx) + dx, y, int(wz) + dz, grp, 1 if fold == 1 else (0 if is_edge else 2))

	# 2. Armored Greaves & Skeletal Legs inside mantle slit (rooted to dais y=6..23)
	for side: int in [-1, 1]:
		var lx := wx + float(side) * 3.2
		st.tube_g(Vector3(lx, 6.0, wz + 1.5), Vector3(lx, 15.0, wz + 0.8), 2.1, 1.8, &"iron")
		st.tube_g(Vector3(lx, 15.0, wz + 0.8), Vector3(lx, 23.0, wz + 0.2), 1.9, 1.7, &"obsidian")
		st.ell_g(Vector3(lx, 7.2, wz + 3.2), Vector3(2.2, 1.4, 3.2), &"iron")
		st.put_g(int(lx), 15, int(wz) + 3, &"coldlamp", 0)  # knee rune stud

	# 3. Exposed Skeletal Pelvis, Spine, Ribcage & Glowing Cyan Soul-Core (y = 22..38)
	st.ell_g(Vector3(wx, 23.0, wz + 0.4), Vector3(5.6, 2.8, 3.6), &"obsidian")
	st.fill_box_g(Vector3i(int(wx) - 4, 22, int(wz) + 3), Vector3i(int(wx) + 4, 24, int(wz) + 4), &"gold", 2)
	st.put_g(int(wx), 23, int(wz) + 4, &"coldlamp", 0)
	# Spine & glowing soul heart core
	st.tube_g(Vector3(wx, 24.0, wz - 0.8), Vector3(wx, 40.5, wz - 0.5), 2.2, 1.8, &"bone")
	st.ell_g(Vector3(wx, 31.5, wz + 1.4), Vector3(3.0, 3.6, 2.2), &"ghostlight")
	st.ell_g(Vector3(wx, 31.5, wz + 2.2), Vector3(1.8, 2.2, 1.5), &"coldlamp")
	# Curved bone ribs wrapping around the glowing soul core
	for ry: int in [27, 30, 33, 36]:
		var rw := 5.8 if ry >= 30 else 4.8
		for side: int in [-1, 1]:
			st.tube_g(Vector3(wx + float(side) * 1.4, float(ry), wz + 3.6),
					Vector3(wx + float(side) * rw, float(ry) + 0.4, wz + 1.0), 1.0, 0.95, &"bone")
			st.tube_g(Vector3(wx + float(side) * rw, float(ry) + 0.4, wz + 1.0),
					Vector3(wx + float(side) * 1.8, float(ry), wz - 1.5), 0.95, 0.9, &"bone")

	# 4. Towering Jagged Obsidian & Iron Sovereign Pauldrons (y = 35..45)
	for side: int in [-1, 1]:
		var sx := wx + float(side) * 9.2
		st.ell_g(Vector3(sx, 38.5, wz), Vector3(5.2, 4.2, 4.8), &"obsidian")
		st.ell_g(Vector3(sx + float(side) * 1.2, 40.2, wz), Vector3(4.2, 2.8, 4.0), &"iron")
		# Tall curved shoulder spikes
		st.tube_g(Vector3(sx + float(side) * 2.5, 40.0, wz), Vector3(sx + float(side) * 6.5, 47.5, wz - 1.5), 1.6, 0.9, &"obsidian")
		st.tube_g(Vector3(sx + float(side) * 1.0, 41.5, wz - 1.0), Vector3(sx + float(side) * 3.5, 49.0, wz - 3.0), 1.3, 0.85, &"iron")
		st.put_g(int(sx + float(side) * 2.0), 39, int(wz) + 4, &"coldlamp", 0)

	# 5. Gaunt Ancient Skull & 5-Spire Obsidian-and-Gold Crown (y = 40..58)
	st.ell_g(Vector3(wx, 45.0, wz + 0.6), Vector3(4.2, 5.2, 4.6), &"bone")
	# Cheekbones & jaw
	st.ell_g(Vector3(wx, 41.5, wz + 2.4), Vector3(3.0, 2.4, 3.0), &"bone")
	# Deep dark eye sockets with blazing cyan sovereign eyes
	for side: int in [-1, 1]:
		var ex := int(wx) + side * 2
		st.fill_box_g(Vector3i(ex - 1, 44, int(wz) + 4), Vector3i(ex + 1, 46, int(wz) + 5), &"black", 2)
		st.put_g(ex, 45, int(wz) + 5, &"coldlamp", 1)
		st.put_g(ex, 45, int(wz) + 6, &"coldlamp", 0)
	# Nasal cavity & teeth grill
	st.put_g(int(wx), 43, int(wz) + 5, &"black", 2)
	for tx in range(int(wx) - 2, int(wx) + 3):
		st.put_g(tx, 40, int(wz) + 5, &"bone", 0 if tx % 2 == 0 else 2)
	# Sovereign Crown cap + circlet + 5 jagged obsidian/gold spires + blazing brow gem (solidly seated on skull!)
	st.ell_g(Vector3(wx, 48.6, wz + 0.6), Vector3(4.8, 2.2, 5.0), &"obsidian")
	for deg in range(0, 360, 10):
		var a := deg_to_rad(float(deg))
		var kx := int(wx) + roundi(cos(a) * 4.5)
		var kz := int(wz + 0.6) + roundi(sin(a) * 4.8)
		st.put_g(kx, 48, kz, &"obsidian", 1)
		st.put_g(kx, 49, kz, &"gold", 1)
		st.put_g(kx, 50, kz, &"obsidian", 1)
	var crown_spires := [
		[0.0, 4.6, 8],
		[-3.2, 3.2, 6],
		[3.2, 3.2, 6],
		[-4.2, -1.0, 5],
		[4.2, -1.0, 5],
	]
	for sp: Array in crown_spires:
		var sp_base := Vector3(wx + float(sp[0]), 49.0, wz + 0.6 + float(sp[1]))
		var sp_tip := sp_base + Vector3(float(sp[0]) * 0.22, float(sp[2]), float(sp[1]) * 0.14)
		st.tube_g(sp_base, sp_tip, 1.15, 0.75, &"obsidian")
	st.fill_box_g(Vector3i(int(wx) - 1, 49, int(wz) + 5), Vector3i(int(wx) + 1, 51, int(wz) + 6), &"coldlamp", 1)

	# 6. Left Arm & Spectral Ward-Scepter (grounded through shoulder -> elbow -> staff resting on dais!)
	st.tube_g(Vector3(wx - 9.5, 37.5, wz + 0.5), Vector3(wx - 14.0, 30.0, wz + 5.0), 2.0, 1.6, &"obsidian")
	st.tube_g(Vector3(wx - 14.0, 30.0, wz + 5.0), Vector3(wx - 15.5, 29.0, wz + 11.5), 1.6, 1.4, &"iron")
	st.ell_g(Vector3(wx - 15.5, 29.0, wz + 12.2), Vector3(1.8, 1.8, 1.8), &"bone")
	# Tall runed wight staff anchored into dais at y=6 up to glowing lantern-cage at y=46
	st.tube_g(Vector3(wx - 16.0, 6.0, wz + 12.5), Vector3(wx - 15.5, 42.0, wz + 12.5), 1.15, 1.05, &"iron")
	st.ell_g(Vector3(wx - 15.5, 45.0, wz + 12.5), Vector3(3.0, 3.8, 3.0), &"coldlamp")
	st.tube_g(Vector3(wx - 18.0, 42.0, wz + 12.5), Vector3(wx - 15.5, 49.5, wz + 12.5), 0.9, 0.85, &"obsidian")
	st.tube_g(Vector3(wx - 13.0, 42.0, wz + 12.5), Vector3(wx - 15.5, 49.5, wz + 12.5), 0.9, 0.85, &"obsidian")

	# 7. Right Arm & Sweeping Glowing Spectral Runeblade (heroic raised diagonal cleave!)
	st.tube_g(Vector3(wx + 9.5, 37.5, wz + 0.5), Vector3(wx + 14.5, 34.0, wz + 6.0), 2.1, 1.7, &"obsidian")
	st.tube_g(Vector3(wx + 14.5, 34.0, wz + 6.0), Vector3(wx + 16.5, 37.0, wz + 12.5), 1.7, 1.5, &"iron")
	st.ell_g(Vector3(wx + 16.5, 37.5, wz + 13.2), Vector3(1.9, 1.9, 1.9), &"bone")
	# Hilt, pommel & winged iron/gold crossguard
	var hilt_bot := Vector3(wx + 15.0, 32.0, wz + 10.5)
	var guard_ctr := Vector3(wx + 18.0, 40.5, wz + 15.2)
	st.tube_g(hilt_bot, guard_ctr, 1.05, 1.05, &"leather")
	st.ell_g(hilt_bot, Vector3(1.6, 1.6, 1.6), &"gold")
	st.tube_g(guard_ctr + Vector3(-5.0, 1.5, -1.0), guard_ctr + Vector3(5.0, -1.5, 1.0), 1.2, 1.0, &"gold")
	# Blazing 34-vox Spectral Greatsword Blade extending dramatically up & forward-right!
	var blade_tip := Vector3(wx + 31.0, 68.0, wz + 25.0)
	st.tube_g(guard_ctr, blade_tip, 2.2, 0.9, &"ecto")
	st.tube_g(guard_ctr + Vector3(0.4, 0.8, 0.6), blade_tip, 1.45, 0.75, &"ghostlight")
	st.line6_g(Vector3i(roundi(guard_ctr.x), roundi(guard_ctr.y), roundi(guard_ctr.z)),
			Vector3i(roundi(blade_tip.x), roundi(blade_tip.y), roundi(blade_tip.z)), &"coldlamp", 1)

	# Foreground storytelling: fallen rusted blades & bone cairn on tomb steps
	st.fill_box_g(Vector3i(34, 0, 82), Vector3i(42, 2, 86), &"bone", 2)
	st.line6_g(Vector3i(37, 0, 84), Vector3i(41, 10, 83), &"rust", 0)
	st.fill_box_g(Vector3i(39, 7, 83), Vector3i(43, 7, 83), &"iron", 1)
	st.fill_box_g(Vector3i(70, 0, 80), Vector3i(77, 2, 85), &"bone", 1)

	# Lights for moody obsidian tomb + cyan cold-flame glow
	st.add_light(Vector3(st.wp(24, 24, 68)), &"COLD", 2.2, 9.5)
	st.add_light(Vector3(st.wp(88, 24, 68)), &"COLD", 2.2, 9.5)
	st.add_light(Vector3(st.wp(56, 23, 33)), &"COLD", 2.0, 8.0)
	st.add_light(Vector3(st.wp(78, 54, 74)), &"COLD", 2.4, 9.0)
	st.add_light(Vector3(st.wp(41, 45, 68)), &"COLD", 1.6, 6.5)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
	st.walk_target_world = st.wp(cx, 6, 68)
	st.anchors = {
		"boss_center": st.wp(cx, 6, 55),
		"sarcophagus": st.wp(cx, 6, 32),
		"spectral_blade": st.wp(78, 54, 74),
		"arena_hazard_origin": st.wp(cx, 6, 64),
	}


static func _build_cold_flame_brazier(st: _BossBuildState, cx: int, fy: int, cz: int) -> void:
	# Stepped obsidian base
	st.fill_box_g(Vector3i(cx - 4, fy - 1, cz - 4), Vector3i(cx + 4, fy + 2, cz + 4), &"obsidian", 1)
	st.fill_box_g(Vector3i(cx - 3, fy + 3, cz - 3), Vector3i(cx + 3, fy + 4, cz + 3), &"dcobble", 2)
	# 4 wrought-iron legs converging into pedestal shaft + iron bowl
	for sx: int in [-2, 2]:
		for sz: int in [-2, 2]:
			st.line6_g(Vector3i(cx + sx, fy + 5, cz + sz), Vector3i(cx + sx / 2, fy + 14, cz + sz / 2), &"iron", 2)
	st.fill_box_g(Vector3i(cx - 2, fy + 12, cz - 2), Vector3i(cx + 2, fy + 15, cz + 2), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 4, fy + 16, cz - 4), Vector3i(cx + 4, fy + 19, cz + 4), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 3, fy + 18, cz - 3), Vector3i(cx + 3, fy + 20, cz + 3), &"coldlamp", 2)
	# Sculpted 6-connected cyan spectral flame spire
	st.fill_box_g(Vector3i(cx - 2, fy + 21, cz - 2), Vector3i(cx + 2, fy + 24, cz + 2), &"ghostlight", 0)
	st.fill_box_g(Vector3i(cx - 1, fy + 25, cz - 1), Vector3i(cx + 1, fy + 28, cz + 1), &"coldlamp", 1)
	st.put_g(cx, fy + 29, cz, &"coldlamp", 0)
	st.put_g(cx, fy + 30, cz, &"coldlamp", 1)


# ===================================================================== 2. ironhide_troll_matriarch

static func _build_ironhide_troll_matriarch(st: _BossBuildState) -> void:
	var cx := 60
	var cz := 58
	var seed_v := int(st.plan["seed"])

	# Subterranean damp cavern ground pad
	st.fill_ground_pad(&"drock", &"ddirt")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var n := VoxelVolume.hash3(lx + seed_v * 3, 11, lz)
			var d_c := Vector2(float(lx - cx), float(lz - cz)).length()
			if d_c > 24.0 and n < 0.28:
				st.put_g(lx, -1, lz, &"dmoss", posmod(lx + lz, 4))
			elif n < 0.45:
				st.put_g(lx, -1, lz, &"ddirt", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"drock", posmod(lx + lz, 4))

	# Shallow dark cavern seep pool on left forecourt
	for lz in range(74, 96):
		for lx in range(14, 38):
			var r := Vector2((float(lx) - 26.0) / 11.0, (float(lz) - 85.0) / 9.0).length()
			if r <= 1.0:
				st.put_g(lx, -1, lz, &"dwater", 1 if r < 0.6 else 0)

	# Massive Craggy Cavern Boulder-Arch Den framing the Matriarch (lz = 8..44)
	# Solid back cavern rock wall flanking left & right leaving a deep cavernous den arch in the middle!
	for side: int in [-1, 1]:
		var bx := cx + side * 40
		# Layered jagged rock buttresses
		st.ell_g(Vector3(float(bx), 12.0, 26.0), Vector3(16.0, 18.0, 16.0), &"drock")
		st.ell_g(Vector3(float(bx - side * 4), 30.0, 24.0), Vector3(15.0, 18.0, 14.0), &"basalt")
		st.ell_g(Vector3(float(bx - side * 10), 48.0, 24.0), Vector3(14.0, 14.0, 13.0), &"drock")
		# Forward cavern boulders framing the den wings
		st.ell_g(Vector3(float(bx + side * 4), 7.0, 44.0), Vector3(11.0, 10.0, 11.0), &"granite")
		st.ell_g(Vector3(float(bx + side * 6), 5.0, 58.0), Vector3(8.0, 7.0, 8.0), &"drock")
		# Thick boulder ground skirt so buttresses root deep into floor
		st.fill_box_g(Vector3i(bx - 13, -1, 12), Vector3i(bx + 13, 6, 38), &"drock", 1)

	# Sweeping Overhead Boulder-Arch Crown bridging East & West buttresses (ly = 56..78)
	for step in range(-36, 37, 2):
		var t := float(step) / 36.0
		var ay := 72.0 - t * t * 22.0
		var az := 24.0 + cos(t * PI * 0.5) * 4.0
		var rx := 8.5
		var ry := 7.5 + (1.0 - absf(t)) * 2.5
		st.ell_g(Vector3(float(cx + step), ay, az), Vector3(rx, ry, 10.0), &"drock" if (posmod(step, 4) == 0) else &"basalt")
		# Lush moss carpet blanketing the boulder-arch crest!
		var top_y := int(round(ay + ry))
		for dz in range(-5, 6):
			for dx in range(-2, 3):
				if st.get_local(cx + step + dx, top_y - 1, int(az) + dz) != 0:
					st.put_g(cx + step + dx, top_y, int(az) + dz, &"dmoss", posmod(step + dz, 3))
		# Stalactites & hanging cave moss vines solidly anchored beneath the boulder arch!
		if posmod(step + seed_v, 10) == 0 and absi(step) < 28:
			var sy := int(round(ay - ry))
			var slen := 5 + posmod(absi(step), 5)
			st.tube_g(Vector3(float(cx + step), float(sy + 2), az), Vector3(float(cx + step), float(sy - slen), az), 1.7, 0.8, &"granite")
		elif posmod(step + 3, 8) == 0 and absi(step) < 30:
			var hy := int(round(ay - ry))
			var hlen := 5 + posmod(absi(step) * 3, 7)
			st.fill_box_g(Vector3i(cx + step, hy - hlen, int(az) + 4), Vector3i(cx + step, hy + 1, int(az) + 4), &"hmoss", 0)

	# Glowing Cave Fungus Clusters & Warm Cavern Bone-Fire Pit for dramatic color contrast!
	var fung_pts: Array[Vector3i] = [
		Vector3i(24, 0, 64), Vector3i(32, 0, 72), Vector3i(94, 0, 68),
		Vector3i(100, 0, 56), Vector3i(36, 0, 38), Vector3i(84, 0, 40),
	]
	for fp: Vector3i in fung_pts:
		_build_cave_mushroom_cluster(st, fp.x, fp.y, fp.z)

	# Smoldering Cavern Fire Pit on left-front (24, 0, 82) with curved ribcage trophy stakes!
	_build_cavern_fire_pit(st, 26, 0, 80)
	# Giant beast skull & bone-trophy stakes flanking den mouth
	for side: int in [-1, 1]:
		var tx := cx + side * 38
		st.tube_g(Vector3(float(tx), -1.0, 70.0), Vector3(float(tx + side * 2), 20.0, 72.0), 1.4, 1.0, &"wood")
		st.ell_g(Vector3(float(tx + side * 2), 21.0, 72.5), Vector3(3.4, 3.2, 3.8), &"bone")
		st.put_g(tx + side * 2 - 1, 21, 75, &"black", 2)
		st.put_g(tx + side * 2 + 1, 21, 75, &"black", 2)
		st.tube_g(Vector3(float(tx + side * 2 - 2), 22.0, 72.0), Vector3(float(tx + side * 2 - 5), 27.0, 73.0), 1.0, 0.75, &"horn")
		st.tube_g(Vector3(float(tx + side * 2 + 2), 22.0, 72.0), Vector3(float(tx + side * 2 + 5), 27.0, 73.0), 1.0, 0.75, &"horn")

	# ========= HERO SCULPT: IRONHIDE TROLL MATRIARCH (cx=60, cz=58, towering y=0..56) =========
	var tx_c := 58.0
	var tz_c := 56.0

	# 1. Massive Pillar Legs & Clawed Feet firmly rooted on cavern floor (y = 0..20)
	for side: int in [-1, 1]:
		var lx := tx_c + float(side) * 9.5
		st.tube_g(Vector3(lx, 1.5, tz_c + 1.0), Vector3(lx + float(side) * 1.2, 11.0, tz_c + 2.2), 4.6, 4.2, &"trollhide")
		st.tube_g(Vector3(lx + float(side) * 1.2, 11.0, tz_c + 2.2), Vector3(lx - float(side) * 1.0, 22.0, tz_c - 0.5), 4.4, 5.2, &"trollhide")
		# Wide clawed troll feet anchored to y=0
		st.ell_g(Vector3(lx, 2.2, tz_c + 4.0), Vector3(5.2, 2.6, 6.2), &"trollhide")
		for cl: int in [-2, 0, 2]:
			st.tube_g(Vector3(lx + float(cl) * 1.6, 1.5, tz_c + 8.5), Vector3(lx + float(cl) * 1.8, 1.0, tz_c + 11.2), 1.0, 0.75, &"horn")
		# Iron-and-leather shin wraps
		st.ell_g(Vector3(lx + float(side) * 0.6, 8.5, tz_c + 1.8), Vector3(4.9, 3.0, 4.8), &"leather")
		st.ell_g(Vector3(lx + float(side) * 0.8, 9.0, tz_c + 2.0), Vector3(5.1, 1.2, 5.0), &"iron")

	# 2. Hulking Barrel Torso, Pelvis & Mountainous Hunched Mossy Back (y = 18..51)
	st.ell_g(Vector3(tx_c, 22.0, tz_c), Vector3(13.5, 8.0, 10.5), &"leather") # rough trophy loincloth belt
	st.ell_g(Vector3(tx_c, 29.0, tz_c + 1.0), Vector3(15.5, 11.5, 11.5), &"trollhide")
	st.ell_g(Vector3(tx_c, 28.0, tz_c + 7.5), Vector3(10.5, 8.5, 6.0), &"trollbelly") # scarred paler chest/belly
	# Massive hunched muscular upper back & shoulder hump (y = 35..52)
	st.ell_g(Vector3(tx_c, 40.5, tz_c - 2.0), Vector3(18.0, 11.5, 12.5), &"trollhide")
	# Rough mineral ironhide ridge plates + thick MOSSY-BACK shoulder blanket & spine mushrooms!
	for mx in range(-14, 15, 4):
		var mz_b := int(tz_c) - 6 + absi(mx) / 3
		var my_b := 49 - absi(mx) / 3
		st.ell_g(Vector3(tx_c + float(mx), float(my_b), float(mz_b)), Vector3(3.8, 3.2, 4.5), &"dmoss")
		if absi(mx) <= 8:
			st.ell_g(Vector3(tx_c + float(mx), float(my_b) + 2.0, float(mz_b) - 1.0), Vector3(2.2, 1.6, 2.2), &"moss")
	# Tiny glowing cavern fungi sprouting right on her mossy back!
	for fx_off: int in [-6, 0, 7]:
		st.fill_box_g(Vector3i(int(tx_c) + fx_off, 50, int(tz_c) - 5), Vector3i(int(tx_c) + fx_off, 53, int(tz_c) - 5), &"fstem", 0)
		st.fill_box_g(Vector3i(int(tx_c) + fx_off - 1, 53, int(tz_c) - 6), Vector3i(int(tx_c) + fx_off + 1, 54, int(tz_c) - 4), &"fungus", 1)
	# Diagonal iron trophy chain & riveted shield-plate across chest
	st.tube_g(Vector3(tx_c - 12.0, 44.0, tz_c + 7.0), Vector3(tx_c + 12.0, 23.0, tz_c + 9.0), 1.8, 1.8, &"iron")
	st.ell_g(Vector3(tx_c - 13.5, 42.0, tz_c + 2.0), Vector3(6.2, 5.2, 6.2), &"iron") # massive riveted iron pauldron!
	st.ell_g(Vector3(tx_c - 14.5, 44.0, tz_c + 3.0), Vector3(3.2, 2.0, 3.2), &"rust")

	# 3. Fierce Hunched Troll Head, Glowing Amber Eyes, Tusks & Stone-Horn Brow (y = 36..51, protruding forward!)
	var hx := tx_c
	var hy := 42.5
	var hz := tz_c + 11.0
	st.ell_g(Vector3(hx, hy, hz), Vector3(7.2, 6.5, 7.2), &"trollhide")
	st.ell_g(Vector3(hx, hy + 3.2, hz + 2.5), Vector3(6.8, 2.6, 4.8), &"granite") # heavy stone-plated brow ridge
	# Heavy jutting underbite jaw
	st.ell_g(Vector3(hx, hy - 3.8, hz + 3.2), Vector3(6.0, 3.2, 5.5), &"trollhide")
	# Fierce glowing amber-orange eyes under brow
	for side: int in [-1, 1]:
		var ex := int(hx) + side * 3
		st.fill_box_g(Vector3i(ex - 1, int(hy) + 1, int(hz) + 6), Vector3i(ex + 1, int(hy) + 2, int(hz) + 7), &"ember", 0)
		st.put_g(ex, int(hy) + 1, int(hz) + 7, &"hot", 0)
		# Curved ivory lower tusks curving upward past the snout!
		st.tube_g(Vector3(hx + float(side) * 3.8, hy - 4.0, hz + 6.5),
				Vector3(hx + float(side) * 5.0, hy + 0.5, hz + 9.2), 1.35, 0.75, &"bone")
		# Swept stone-bark horns crowning her skull
		st.tube_g(Vector3(hx + float(side) * 5.2, hy + 4.0, hz - 0.5),
				Vector3(hx + float(side) * 9.0, hy + 10.5, hz - 4.5), 1.9, 0.9, &"horn")

	# 4. Colossal Muscular Arms (Left braced knuckle-fist on rock, Right wielding Giant Stone Maul!)
	# Left arm reaching forward-left onto a grounding boulder
	st.tube_g(Vector3(tx_c - 15.0, 39.0, tz_c + 1.0), Vector3(tx_c - 22.0, 26.0, tz_c + 8.0), 5.0, 4.5, &"trollhide")
	st.tube_g(Vector3(tx_c - 22.0, 26.0, tz_c + 8.0), Vector3(tx_c - 20.0, 14.0, tz_c + 16.0), 4.6, 4.2, &"trollhide")
	st.ell_g(Vector3(tx_c - 20.0, 12.5, tz_c + 17.5), Vector3(5.0, 4.5, 5.0), &"trollhide") # huge clenched fist
	st.ell_g(Vector3(tx_c - 20.8, 19.5, tz_c + 13.0), Vector3(5.0, 3.0, 5.0), &"iron")     # iron bracer
	# Crushed boulder under left fist so arm has massive grounded weight
	st.ell_g(Vector3(tx_c - 20.0, 4.0, tz_c + 18.0), Vector3(7.5, 6.5, 7.5), &"granite")

	# Right arm swung outward & raised gripping the Colossal Stone Maul!
	st.tube_g(Vector3(tx_c + 15.0, 39.0, tz_c + 1.0), Vector3(tx_c + 24.0, 32.0, tz_c + 9.0), 5.2, 4.6, &"trollhide")
	st.tube_g(Vector3(tx_c + 24.0, 32.0, tz_c + 9.0), Vector3(tx_c + 25.0, 27.0, tz_c + 19.0), 4.8, 4.4, &"trollhide")
	st.ell_g(Vector3(tx_c + 25.0, 26.5, tz_c + 20.5), Vector3(5.2, 4.8, 5.2), &"trollhide") # massive maul grip fist

	# 5. Colossal Iron-Banded Stone Maul (haft anchored from fist down to floor boulder & soaring up to giant monolith head!)
	var maul_bot := Vector3(tx_c + 22.0, 2.0, tz_c + 18.0)
	var maul_hand := Vector3(tx_c + 25.0, 26.5, tz_c + 20.5)
	var maul_top := Vector3(tx_c + 30.0, 56.0, tz_c + 25.0)
	st.tube_g(maul_bot, maul_hand, 2.2, 2.2, &"wood")
	st.tube_g(maul_hand, maul_top, 2.2, 2.5, &"wood")
	st.ell_g(maul_bot, Vector3(3.2, 2.4, 3.2), &"iron") # iron butt cap grounded to cavern floor
	# Enormous sculpted granite monolith maul head (centered at maul_top, 16x13x15!)
	var mh := maul_top + Vector3(1.5, 4.0, 1.0)
	st.ell_g(mh, Vector3(9.5, 7.8, 8.5), &"granite")
	# Iron straps & jagged studs binding the stone maul head
	for s_off: float in [-3.5, 3.5]:
		st.ell_g(mh + Vector3(s_off, 0.0, 0.0), Vector3(1.4, 8.2, 8.9), &"iron")
	st.ell_g(mh, Vector3(9.9, 1.8, 8.9), &"rust")
	# Moss tuft & skull-crush iron spikes on maul striking faces
	st.tube_g(mh + Vector3(7.0, 0.0, 0.0), mh + Vector3(12.0, 0.5, 0.0), 1.8, 0.8, &"iron")
	st.tube_g(mh + Vector3(-7.0, 0.0, 0.0), mh + Vector3(-11.5, -0.5, 0.0), 1.8, 0.8, &"iron")
	st.ell_g(mh + Vector3(0.0, 7.2, -1.0), Vector3(4.5, 2.0, 4.0), &"dmoss")

	# Foreground storytelling: shattered iron shield & gnawed giant ribs
	st.fill_box_g(Vector3i(48, 0, 86), Vector3i(58, 2, 92), &"iron", 2)
	st.fill_box_g(Vector3i(50, 2, 87), Vector3i(56, 3, 91), &"wood", 1)
	for rib in 3:
		st.tube_g(Vector3(68.0 + float(rib) * 4.0, 0.0, 88.0), Vector3(72.0 + float(rib) * 4.0, 5.0, 93.0), 1.0, 0.85, &"bone")

	# Lights: cool bioluminescent cavern fungus + warm bone-fire pit rim light!
	st.add_light(Vector3(st.wp(26, 10, 80)), &"FIRE", 2.4, 10.5)
	st.add_light(Vector3(st.wp(94, 8, 68)), &"COLD", 1.8, 8.5)
	st.add_light(Vector3(st.wp(60, 56, 52)), &"COLD", 1.5, 7.5)
	st.add_light(Vector3(st.wp(60, 44, 76)), &"FIRE", 1.2, 6.5)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
	st.walk_target_world = st.wp(cx, 0, 78)
	st.anchors = {
		"boss_center": st.wp(58, 0, 56),
		"boulder_arch": st.wp(cx, 64, 24),
		"stone_maul": st.wp(89, 60, 82),
		"arena_hazard_origin": st.wp(cx, 0, 74),
	}


static func _build_cave_mushroom_cluster(st: _BossBuildState, cx: int, fy: int, cz: int) -> void:
	var caps := [[0, 0, 8, 4], [-5, 3, 5, 3], [4, 4, 6, 3]]
	for c: Array in caps:
		var mx := cx + int(c[0])
		var mz := cz + int(c[1])
		var h := int(c[2])
		var r := int(c[3])
		st.fill_box_g(Vector3i(mx, fy - 1, mz), Vector3i(mx + 1, fy + h - 1, mz + 1), &"fstem", 0)
		st.ell_g(Vector3(float(mx) + 0.5, float(fy + h), float(mz) + 0.5), Vector3(float(r), 2.2, float(r)), &"fungus")


static func _build_cavern_fire_pit(st: _BossBuildState, cx: int, fy: int, cz: int) -> void:
	# Ring of blackened cavern boulders around roaring embers
	for deg in range(0, 360, 24):
		var a := deg_to_rad(float(deg))
		var rx := cx + roundi(cos(a) * 6.5)
		var rz := cz + roundi(sin(a) * 6.5)
		st.fill_box_g(Vector3i(rx - 1, fy - 1, rz - 1), Vector3i(rx + 1, fy + 2, rz + 1), &"basalt", posmod(deg, 3))
	st.fill_box_g(Vector3i(cx - 4, fy - 1, cz - 4), Vector3i(cx + 4, fy, cz + 4), &"char", 0)
	st.fill_box_g(Vector3i(cx - 3, fy + 1, cz - 3), Vector3i(cx + 3, fy + 2, cz + 3), &"ember", 1)
	st.fill_box_g(Vector3i(cx - 2, fy + 3, cz - 2), Vector3i(cx + 2, fy + 5, cz + 2), &"hot", 1)
	st.fill_box_g(Vector3i(cx - 1, fy + 6, cz - 1), Vector3i(cx + 1, fy + 8, cz + 1), &"hot", 0)
	st.put_g(cx, fy + 9, cz, &"ember", 0)


# ===================================================================== 3. ashwing_wyrm_broodmother

static func _build_ashwing_wyrm_broodmother(st: _BossBuildState) -> void:
	var cx := 64
	var cz := 60
	var seed_v := int(st.plan["seed"])

	# Scorched obsidian volcanic caldera floor laced with glowing molten coal fissures!
	st.fill_ground_pad(&"obsidian", &"basalt")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var dx := float(lx - cx)
			var dz := float(lz - cz)
			var dist := Vector2(dx, dz).length()
			var ang := atan2(dz, dx)
			var crack := absf(sin(ang * 4.0 + dist * 0.08 + float(seed_v % 5)))
			if dist > 26.0 and dist < 54.0 and crack < 0.075:
				st.put_g(lx, -1, lz, &"hot" if crack < 0.035 else &"ember", 0)
			elif VoxelVolume.hash3(lx + seed_v, 19, lz) < 0.25:
				st.put_g(lx, -1, lz, &"ash", posmod(lx + lz, 3))
			elif VoxelVolume.hash3(lx, 23, lz + seed_v) < 0.45:
				st.put_g(lx, -1, lz, &"char", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"obsidian", posmod(lx + lz, 3))

	# Jagged Volcanic Obsidian Spires framing the rear caldera (lz = 10..34)
	var spires := [
		[Vector3(18, -1, 24), Vector3(12, 58, 18), 8.5, 2.2],
		[Vector3(34, -1, 18), Vector3(28, 46, 14), 7.0, 2.0],
		[Vector3(110, -1, 24), Vector3(116, 60, 18), 8.5, 2.2],
		[Vector3(94, -1, 18), Vector3(100, 48, 14), 7.0, 2.0],
		[Vector3(64, -1, 14), Vector3(64, 42, 12), 9.0, 3.0],
	]
	for sp: Array in spires:
		var p0: Vector3 = sp[0]
		var p1: Vector3 = sp[1]
		st.tube_g(p0, p1, float(sp[2]), float(sp[3]), &"obsidian")
		# Glowing magma root vein climbing the base of each volcanic spire
		st.line6_g(Vector3i(int(p0.x), 0, int(p0.z) + 5), Vector3i(int(lerpf(p0.x, p1.x, 0.35)), 16, int(p0.z) + 3), &"ember", 0)

	# Scorched Octagonal Hoard Dais with Glowing Molten Coal Caldera & Glittering Gold Treasure!
	for step in 3:
		var rad := 33 - step * 4
		var y0 := step * 3
		var y1 := y0 + 2
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var dist := Vector2(float(dx), float(dz)).length()
				if dist <= float(rad):
					var is_rim := dist >= float(rad) - 2.2
					for y in range(y0, y1 + 1):
						if step == 2 and dist < 17.0 and y >= y1 - 1:
							# Molten coal heart bed glowing beneath the wyrm!
							var h := VoxelVolume.hash3(cx + dx, y, cz + dz)
							st.put_g(cx + dx, y, cz + dz, &"hot" if h < 0.38 else (&"ember" if h < 0.78 else &"char"), posmod(dx + dz, 3))
						elif is_rim:
							st.put_g(cx + dx, y, cz + dz, &"obsidian", 2 if y == y1 else 1)
						else:
							st.put_g(cx + dx, y, cz + dz, &"basalt", posmod(dx + dz, 3))

	# Rich heaped gold-coin drifts, gilded shields & jeweled goblets spilling around the dais!
	var hoard_mounds := [
		[Vector3(cx - 18, 9, cz + 14), Vector3(8.5, 4.2, 7.5)],
		[Vector3(cx + 18, 9, cz + 13), Vector3(9.0, 4.5, 7.5)],
		[Vector3(cx, 9, cz + 21),      Vector3(11.0, 4.0, 6.5)],
		[Vector3(cx - 22, 6, cz + 2),  Vector3(6.5, 3.8, 7.0)],
		[Vector3(cx + 22, 6, cz + 2),  Vector3(6.5, 3.8, 7.0)],
	]
	for hm: Array in hoard_mounds:
		var hc: Vector3 = hm[0]
		var hr: Vector3 = hm[1]
		st.ell_g(hc, hr, &"gold")
		# Jewels & brass goblets seated cleanly in the gold drift
		st.put_g(int(hc.x), int(hc.y + hr.y) - 1, int(hc.z), &"stained", posmod(int(hc.x), 5))
		st.put_g(int(hc.x) + 2, int(hc.y + hr.y) - 1, int(hc.z) + 1, &"brass", 0)
		st.put_g(int(hc.x) - 2, int(hc.y + hr.y) - 1, int(hc.z) + 1, &"stained", posmod(int(hc.z), 5))

	# Two scorched molten-veined Wyrm Clutch Eggs nestled in glowing coals at right front of dais!
	for egg_off: Array in [[16, 18, 10], [22, 14, 10]]:
		var ex := cx + int(egg_off[0])
		var ez := cz + int(egg_off[1])
		var ey := int(egg_off[2])
		st.ell_g(Vector3(float(ex), float(ey) + 3.5, float(ez)), Vector3(3.2, 4.4, 3.2), &"obsidian")
		st.put_g(ex, ey + 4, ez + 3, &"ember", 0)
		st.put_g(ex + 1, ey + 5, ez + 2, &"hot", 0)
		st.put_g(ex - 1, ey + 3, ez + 3, &"ember", 1)

	# ========= HERO SCULPT: ASHWING WYRM BROODMOTHER (coiled atop hoard dais, y=9..74!) =========
	var wx := float(cx)
	var wz := float(cz)

	# 1. Coiled Serpentine Tail wrapping cleanly around the rear & left dais rim (grounded on dais y=9..17!)
	var tail_pts: Array[Vector3] = [
		Vector3(wx, 18.0, wz - 8.0),
		Vector3(wx - 12.0, 15.0, wz - 16.0),
		Vector3(wx - 22.0, 13.5, wz - 8.0),
		Vector3(wx - 24.0, 12.5, wz + 6.0),
		Vector3(wx - 20.0, 11.5, wz + 19.0),
		Vector3(wx - 32.0, 7.0, wz + 28.0),
		Vector3(wx - 40.0, 4.0, wz + 22.0),
	]
	var tail_rads := [6.2, 5.2, 4.4, 3.8, 3.1, 2.3, 1.5]
	for ti in range(tail_pts.size() - 1):
		st.tube_g(tail_pts[ti], tail_pts[ti + 1], float(tail_rads[ti]), float(tail_rads[ti + 1]), &"wyrmscale")
		# Glowing ember dorsal spine ridge along the coiled tail!
		var mid := (tail_pts[ti] + tail_pts[ti + 1]) * 0.5 + Vector3(0.0, float(tail_rads[ti]) * 0.85, 0.0)
		st.ell_g(mid, Vector3(1.4, 1.6, 1.4), &"ember")
	# Barbed obsidian tail spade anchored cleanly on caldera floor
	var t_end: Vector3 = tail_pts[-1]
	st.ell_g(t_end + Vector3(-2.5, 0.0, -1.5), Vector3(4.0, 1.6, 2.8), &"obsidian")
	st.put_g(int(t_end.x) - 3, int(t_end.y) + 1, int(t_end.z) - 1, &"hot", 0)

	# 2. Muscular Rear Haunches & Taloned Forelegs gripping the hoard dais rim!
	for side: int in [-1, 1]:
		var sx := float(side)
		# Rear haunches
		st.ell_g(Vector3(wx + sx * 10.5, 16.5, wz - 5.0), Vector3(6.2, 7.0, 7.2), &"wyrmscale")
		st.tube_g(Vector3(wx + sx * 11.5, 16.0, wz - 4.0), Vector3(wx + sx * 14.5, 10.0, wz - 1.0), 3.6, 2.8, &"obsidian")
		# Powerful forelegs stepping forward onto the gold hoard!
		st.tube_g(Vector3(wx + sx * 9.5, 25.0, wz + 4.5), Vector3(wx + sx * 13.5, 17.0, wz + 11.5), 4.0, 3.2, &"wyrmscale")
		st.tube_g(Vector3(wx + sx * 13.5, 17.0, wz + 11.5), Vector3(wx + sx * 12.0, 11.0, wz + 16.5), 3.2, 2.6, &"obsidian")
		st.ell_g(Vector3(wx + sx * 12.0, 10.5, wz + 18.0), Vector3(4.0, 2.0, 4.2), &"obsidian")
		for cl: int in [-2, 0, 2]:
			st.tube_g(Vector3(wx + sx * 12.0 + float(cl), 10.0, wz + 20.5),
					Vector3(wx + sx * 12.0 + float(cl) * 1.3, 9.0, wz + 23.5), 1.0, 0.75, &"horn")

	# 3. Towering Armored Obsidian Chest & Molten Furnace Belly (y = 14..38)
	st.ell_g(Vector3(wx, 21.0, wz - 1.0), Vector3(11.5, 9.5, 13.5), &"wyrmscale")
	st.ell_g(Vector3(wx, 29.0, wz + 4.5), Vector3(10.5, 9.5, 10.5), &"wyrmscale")
	# Armored golden-ember breastplate scales & furnace glow cracks!
	st.ell_g(Vector3(wx, 27.5, wz + 11.0), Vector3(6.8, 7.5, 4.5), &"wyvernred")
	for fy in range(22, 34, 3):
		st.fill_box_g(Vector3i(int(wx) - 3, fy, int(wz) + 14), Vector3i(int(wx) + 3, fy, int(wz) + 15), &"ember", 0)
		st.put_g(int(wx), fy, int(wz) + 15, &"hot", 0)

	# 4. Arched S-Curved Dragon Neck & Roaring Furnace Head (y = 35..64, reaching forward to cz+26!)
	st.tube_g(Vector3(wx, 34.0, wz + 6.0), Vector3(wx, 45.0, wz + 9.0), 6.2, 5.0, &"wyrmscale")
	st.tube_g(Vector3(wx, 45.0, wz + 9.0), Vector3(wx, 55.0, wz + 14.5), 5.0, 4.4, &"wyrmscale")
	# Glowing dorsal neck ember crests
	for nk in 6:
		var ny := 36.0 + float(nk) * 3.6
		var nz_s := wz + 1.0 + float(nk) * 1.4
		st.tube_g(Vector3(wx, ny, nz_s), Vector3(wx, ny + 3.0, nz_s - 3.6), 1.4, 0.8, &"ember" if nk % 2 == 0 else &"obsidian")

	# Fierce Dragon Head & Open Roaring Molten Jaws
	var head_c := Vector3(wx, 56.5, wz + 18.5)
	st.ell_g(head_c, Vector3(5.6, 5.0, 6.5), &"obsidian")
	# Upper snout curving forward
	st.tube_g(head_c + Vector3(0.0, 0.5, 4.0), head_c + Vector3(0.0, -0.5, 12.0), 4.2, 2.8, &"obsidian")
	# Lower roaring jaw angled open!
	st.tube_g(head_c + Vector3(0.0, -3.5, 2.5), head_c + Vector3(0.0, -6.2, 10.5), 3.6, 2.2, &"wyvernred")
	# Incandescent molten furnace maw + ivory fangs + glowing golden eyes!
	st.ell_g(head_c + Vector3(0.0, -2.5, 6.2), Vector3(2.8, 2.2, 3.8), &"hot")
	st.ell_g(head_c + Vector3(0.0, -2.8, 8.8), Vector3(1.8, 1.4, 2.5), &"ember")
	for side: int in [-1, 1]:
		var sx := float(side)
		# Heavy obsidian brow ridge + blazing molten-gold eyes embedded into skull!
		st.ell_g(head_c + Vector3(sx * 3.4, 2.0, 3.2), Vector3(2.0, 1.5, 2.2), &"obsidian")
		st.put_g(int(head_c.x) + side * 3, int(head_c.y) + 1, int(head_c.z) + 4, &"hot", 0)
		st.put_g(int(head_c.x) + side * 3, int(head_c.y) + 1, int(head_c.z) + 5, &"ember", 0)
		# Upper & lower curved ivory fangs
		st.put_g(int(head_c.x) + side * 2, int(head_c.y) - 2, int(head_c.z) + 10, &"bone", 0)
		st.put_g(int(head_c.x) + side * 2, int(head_c.y) - 3, int(head_c.z) + 10, &"bone", 0)
		# Sweeping jagged obsidian crown horns curving high & back!
		st.tube_g(head_c + Vector3(sx * 3.8, 3.2, -1.0), head_c + Vector3(sx * 9.5, 11.5, -10.5), 2.1, 0.9, &"horn")
		st.tube_g(head_c + Vector3(sx * 4.5, 0.5, -1.5), head_c + Vector3(sx * 8.5, 4.5, -8.5), 1.5, 0.8, &"obsidian")

	# 5. Sweeping Great Volcanic Bat-Wings (reaching +-50 vox wide, soaring to y = 76!)
	for side: int in [-1, 1]:
		var sx := float(side)
		var shld := Vector3(wx + sx * 8.5, 34.0, wz + 2.0)
		var elbow := Vector3(wx + sx * 22.0, 52.0, wz - 3.0)
		var wrist := Vector3(wx + sx * 36.0, 66.0, wz - 2.0)
		var tip1 := Vector3(wx + sx * 52.0, 74.0, wz + 4.0)
		var tip2 := Vector3(wx + sx * 50.0, 54.0, wz + 2.0)
		var tip3 := Vector3(wx + sx * 40.0, 38.0, wz - 1.0)
		var tip4 := Vector3(wx + sx * 25.0, 28.0, wz - 4.0)
		var body_anchor := Vector3(wx + sx * 9.5, 22.0, wz - 5.0)

		# Heavy armored wing leading-edge bones
		st.tube_g(shld, elbow, 3.0, 2.4, &"obsidian")
		st.tube_g(elbow, wrist, 2.4, 2.1, &"obsidian")
		st.tube_g(wrist, tip1, 1.9, 1.0, &"horn")
		# Wing finger ribs
		for finger_tip: Vector3 in [tip2, tip3, tip4]:
			st.tube_g(wrist, finger_tip, 1.5, 0.9, &"obsidian")

		# Stretched dark volcanic crimson-charcoal wing membranes with glowing ember veins!
		_fill_wing_triangle(st, shld, elbow, body_anchor, &"membrane", &"ember")
		_fill_wing_triangle(st, elbow, wrist, body_anchor, &"membrane", &"wyvernred")
		_fill_wing_triangle(st, wrist, tip1, tip2, &"membrane", &"ember")
		_fill_wing_triangle(st, wrist, tip2, tip3, &"membrane", &"wyvernred")
		_fill_wing_triangle(st, wrist, tip3, tip4, &"membrane", &"ember")
		_fill_wing_triangle(st, wrist, tip4, body_anchor, &"membrane", &"wyvernred")
		# Clawed thumb spur at wing wrist
		st.tube_g(wrist, wrist + Vector3(sx * 2.0, 5.0, 3.0), 1.3, 0.75, &"horn")

	# Dramatic fiery volcanic OmniLights (molten caldera, wyrm furnace maw, hoard shimmer)
	st.add_light(Vector3(st.wp(cx, 15, cz + 6)), &"FIRE", 2.8, 12.0)
	st.add_light(Vector3(st.wp(cx, 54, cz + 28)), &"FIRE", 2.4, 9.5)
	st.add_light(Vector3(st.wp(cx - 22, 14, cz + 16)), &"FIRE", 1.8, 8.5)
	st.add_light(Vector3(st.wp(cx + 22, 14, cz + 16)), &"FIRE", 1.8, 8.5)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
	st.walk_target_world = st.wp(cx, 0, cz + 36)
	st.anchors = {
		"boss_center": st.wp(cx, 10, cz),
		"hoard_dais": st.wp(cx, 9, cz + 18),
		"wyrm_head": st.wp(cx, 56, cz + 24),
		"arena_hazard_origin": st.wp(cx, 10, cz + 20),
	}


static func _fill_wing_triangle(st: _BossBuildState, a: Vector3, b: Vector3, c: Vector3,
		mem_g: StringName, vein_g: StringName) -> void:
	var steps_u := maxi(10, int(ceil(a.distance_to(b) * 1.6)))
	var steps_v := maxi(10, int(ceil(a.distance_to(c) * 1.6)))
	for iu in range(steps_u + 1):
		var u := float(iu) / float(steps_u)
		var has_prev := false
		var prev_v := Vector3i.ZERO
		for iv in range(steps_v + 1):
			var v := float(iv) / float(steps_v)
			if u + v > 1.0:
				break
			var w := maxf(0.0, 1.0 - u - v)
			var p := a * w + b * u + c * v
			var is_vein := (absf(u - 0.35) < 0.04 or absf(v - 0.35) < 0.04) and (u + v < 0.85)
			var g := vein_g if is_vein else mem_g
			var shade := 0 if is_vein else (1 if u + v < 0.6 else 2)
			var cur_v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			# 6-connected scanline back to bone edge a->b + 2-voxel thick membrane guarantees 0 floaters!
			if has_prev and cur_v != prev_v:
				st.line6_g(prev_v, cur_v, g, shade)
				st.line6_g(prev_v + Vector3i(0, 0, -1), cur_v + Vector3i(0, 0, -1), mem_g, 2)
			else:
				st.put_g(cur_v.x, cur_v.y, cur_v.z, g, shade)
				st.put_g(cur_v.x, cur_v.y, cur_v.z - 1, mem_g, 2)
			prev_v = cur_v
			has_prev = true


# ===================================================================== 4. gilded_relic_reliquary

static func _build_gilded_relic_reliquary(st: _BossBuildState) -> void:
	var cx := 56
	var cz := 54
	var tint_idx := int(st.plan.get("relic_tint", 0))

	# Cathedral sanctum floor: dressed ashlar flagstones + dark slate border + crimson damask runner
	st.fill_ground_pad(&"ashlar", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var on_runner := absi(lx - cx) <= 8 and lz >= 58 and lz <= st.lot.z - 6
			var on_runner_trim := absi(lx - cx) == 9 and lz >= 58 and lz <= st.lot.z - 6
			if on_runner:
				st.put_g(lx, -1, lz, &"damask", 1 if posmod(lx + lz, 4) != 0 else 0)
			elif on_runner_trim:
				st.put_g(lx, -1, lz, &"gold", 2)
			elif posmod(lx, 8) == 0 or posmod(lz, 8) == 0:
				st.put_g(lx, -1, lz, &"dflag", 0)
			else:
				st.put_g(lx, -1, lz, &"ashlar", posmod((lx / 8) + (lz / 8), 3))

	# Stepped Sanctuary Platform (lx = 22..90, lz = 18..68, rising y = 0..8)
	st.fill_masonry_box(Vector3i(22, -1, 18), Vector3i(90, 2, 68), &"ashlar")
	st.fill_masonry_box(Vector3i(26, 3, 20), Vector3i(86, 5, 64), &"ashlar")
	st.fill_masonry_box(Vector3i(30, 6, 22), Vector3i(82, 8, 60), &"dflag")
	# Crimson altar carpet ascending the front steps!
	for step in 3:
		var sy := step * 3
		var sz0 := 68 - step * 4
		st.fill_box_g(Vector3i(cx - 8, sy + 2, sz0 - 4), Vector3i(cx + 8, sy + 2, sz0), &"damask", 0)
		st.fill_box_g(Vector3i(cx - 9, sy + 2, sz0 - 4), Vector3i(cx - 9, sy + 2, sz0), &"gold", 1)
		st.fill_box_g(Vector3i(cx + 9, sy + 2, sz0 - 4), Vector3i(cx + 9, sy + 2, sz0), &"gold", 1)
	# Gilded brass trim edging around top sanctum deck
	st.fill_box_g(Vector3i(30, 8, 60), Vector3i(82, 8, 60), &"brass", 1)
	st.fill_box_g(Vector3i(30, 8, 22), Vector3i(30, 8, 60), &"brass", 1)
	st.fill_box_g(Vector3i(82, 8, 22), Vector3i(82, 8, 60), &"brass", 1)

	# 4 Fluted Gothic Stone-and-Brass Columns supporting a Pointed Vault Canopy!
	var cols: Array[Vector2i] = [
		Vector2i(33, 26), Vector2i(79, 26),
		Vector2i(33, 56), Vector2i(79, 56),
	]
	for cp: Vector2i in cols:
		# Column plinth
		st.fill_box_g(Vector3i(cp.x - 3, 9, cp.y - 3), Vector3i(cp.x + 3, 13, cp.y + 3), &"obsidian", 2)
		st.fill_box_g(Vector3i(cp.x - 3, 13, cp.y - 3), Vector3i(cp.x + 3, 14, cp.y + 3), &"brass", 1)
		# Fluted ashlar shaft (y = 15..53)
		for y in range(15, 54):
			st.fill_box_g(Vector3i(cp.x - 2, y, cp.y - 2), Vector3i(cp.x + 2, y, cp.y + 2), &"ashlar", posmod(y / 4, 3))
			# Brass vertical inlays
			st.put_g(cp.x, y, cp.y + 2, &"brass", 0)
			st.put_g(cp.x, y, cp.y - 2, &"brass", 0)
		# Brass & Gold Corinthian Capital
		st.fill_box_g(Vector3i(cp.x - 3, 54, cp.y - 3), Vector3i(cp.x + 3, 56, cp.y + 3), &"brass", 0)
		st.fill_box_g(Vector3i(cp.x - 4, 57, cp.y - 4), Vector3i(cp.x + 4, 58, cp.y + 4), &"gold", 1)
		# Corner Gothic pinnacles rising cleanly above columns
		st.fill_box_g(Vector3i(cp.x - 2, 59, cp.y - 2), Vector3i(cp.x + 2, 66, cp.y + 2), &"ashlar", 0)
		st.fill_box_g(Vector3i(cp.x - 1, 67, cp.y - 1), Vector3i(cp.x + 1, 71, cp.y + 1), &"brass", 0)
		st.put_g(cp.x, 72, cp.y, &"gold", 0)
		st.put_g(cp.x, 73, cp.y, &"gold", 0)

	# Front & Rear Pointed Gothic Arches + Side Ribbed Arches + Crowned Brass Spire!
	for az: int in [26, 56]:
		for dx in range(-23, 24):
			var t := absf(float(dx)) / 23.0
			var ay := 72 - int(round(pow(t, 1.35) * 16.0))
			st.fill_box_g(Vector3i(cx + dx, ay, az - 2), Vector3i(cx + dx, ay + 3, az + 2), &"ashlar", posmod(dx, 3))
			st.put_g(cx + dx, ay, az + 2, &"gold", 1)
			st.put_g(cx + dx, ay + 4, az, &"brass", 0)
	for ax: int in [33, 79]:
		for dz in range(-15, 16):
			var t := absf(float(dz)) / 15.0
			var ay := 67 - int(round(pow(t, 1.35) * 11.0))
			st.fill_box_g(Vector3i(ax - 2, ay, 41 + dz), Vector3i(ax + 2, ay + 3, 41 + dz), &"ashlar", posmod(dz, 3))
			st.put_g(ax, ay + 4, 41 + dz, &"brass", 0)
	# Ridge beam connecting front & rear arch apices + soaring gilded brass sanctuary finial!
	st.fill_box_g(Vector3i(cx - 2, 72, 26), Vector3i(cx + 2, 75, 56), &"brass", 1)
	st.fill_box_g(Vector3i(cx - 1, 76, 40), Vector3i(cx + 1, 80, 42), &"gold", 0)
	st.fill_box_g(Vector3i(cx - 3, 78, 41), Vector3i(cx + 3, 78, 41), &"gold", 0)
	st.put_g(cx, 81, 41, &"gold", 0)
	st.put_g(cx, 82, 41, &"gold", 0)

	# Radiant Stained-Glass Cathedral Lancet Backdrop (lx = 36..76, lz = 25..27, y = 9..71!)
	st.fill_masonry_box(Vector3i(36, 9, 25), Vector3i(76, 17, 27), &"ashlar")
	st.fill_box_g(Vector3i(36, 17, 25), Vector3i(76, 18, 27), &"brass", 1)
	for lx in range(37, 76):
		var t := absf(float(lx - cx)) / 20.0
		var max_y := 69 - int(round(pow(t, 1.45) * 14.0))
		for ly in range(19, max_y):
			var is_mullion := (lx == 45 or lx == 56 or lx == 67 or ly == 34 or ly == 49)
			var d_rose := Vector2(float(lx - cx), float(ly - 56)).length()
			if absf(d_rose - 8.0) < 1.0 or is_mullion:
				st.put_g(lx, ly, 26, &"iron", 2)
			elif d_rose < 8.0:
				# Rose window jewel mosaic (glowing stained glass!)
				var sec := posmod(int(atan2(float(ly - 56), float(lx - cx)) * 4.0) + tint_idx, 5)
				st.put_g(lx, ly, 26, &"stained", sec)
			else:
				# Vertical lancet stained-glass pattern (ruby, sapphire, gold, emerald, violet)
				var pane_col := posmod(((lx - 37) / 9) + ((ly - 19) / 8) + tint_idx, 5)
				st.put_g(lx, ly, 26, &"stained", pane_col)

	# ========= CENTERPIECE TROPHY ALTAR + FORGED NAMED RELIC SWORD & SOVEREIGN CROWN =========
	# Carved obsidian-and-ashlar reliquary pedestal (lx = 44..68, lz = 36..52, y = 9..24)
	st.fill_box_g(Vector3i(43, 9, 35), Vector3i(69, 12, 53), &"obsidian", 1)
	st.fill_masonry_box(Vector3i(45, 13, 37), Vector3i(67, 22, 51), &"ashlar")
	st.fill_box_g(Vector3i(43, 23, 35), Vector3i(69, 25, 53), &"obsidian", 2)
	# Embossed brass corner pilasters & front heraldic plaque
	for sx: int in [45, 67]:
		for sz: int in [37, 51]:
			st.fill_box_g(Vector3i(sx, 12, sz), Vector3i(sx, 23, sz), &"brass", 0)
	st.fill_box_g(Vector3i(50, 14, 52), Vector3i(62, 21, 52), &"damask", 0)
	st.fill_box_g(Vector3i(51, 15, 52), Vector3i(61, 20, 52), &"gold", 1)
	st.fill_box_g(Vector3i(53, 16, 52), Vector3i(59, 19, 52), &"obsidian", 1)
	st.put_g(56, 18, 52, &"holy", 0)
	# Velvet crimson damask runner draped atop pedestal
	st.fill_box_g(Vector3i(47, 26, 38), Vector3i(65, 26, 51), &"damask", 0)
	st.fill_box_g(Vector3i(47, 26, 51), Vector3i(65, 26, 51), &"gold", 0)

	# 1. FORGED NAMED RELIC GREATSWORD displayed upright in gilded brass cradle (cx=56, cz=42, y=26..60!)
	st.fill_box_g(Vector3i(51, 26, 40), Vector3i(61, 28, 44), &"brass", 0)
	st.fill_box_g(Vector3i(53, 29, 41), Vector3i(59, 30, 43), &"gold", 1)
	# Broad gleaming silver blade with consecrated glowing rune fuller!
	for by in range(30, 58):
		var half_w := 2 if by < 50 else (1 if by < 56 else 0)
		for dx in range(-half_w, half_w + 1):
			var grp := &"holy" if (dx == 0 and by >= 32 and by <= 52) else &"silver"
			st.put_g(cx + dx, by, 42, grp, 0 if (dx == 0) else 1)
	# Winged Gilded Crossguard, Leather-Wrapped Grip & Ruby Pommel (6-connected upturned quillons!)
	st.fill_box_g(Vector3i(48, 33, 41), Vector3i(64, 35, 43), &"gold", 0)
	st.fill_box_g(Vector3i(47, 34, 42), Vector3i(47, 36, 42), &"gold", 0)
	st.fill_box_g(Vector3i(65, 34, 42), Vector3i(65, 36, 42), &"gold", 0)
	st.put_g(cx, 34, 43, &"stained", 0) # ruby center jewel on crossguard!
	st.fill_box_g(Vector3i(55, 27, 42), Vector3i(57, 32, 42), &"damask", 1)

	# 2. SOVEREIGN NAMED RELIC CROWN resting on raised damask cushion in front of sword (cx=56, cz=49, y=27..35!)
	st.fill_box_g(Vector3i(51, 27, 46), Vector3i(61, 29, 52), &"damask", 0)
	st.fill_box_g(Vector3i(52, 29, 47), Vector3i(60, 29, 51), &"gold", 2)
	for deg in range(0, 360, 12):
		var a := deg_to_rad(float(deg))
		var rx := cx + roundi(cos(a) * 3.8)
		var rz := 49 + roundi(sin(a) * 2.8)
		st.put_g(rx, 30, rz, &"gold", 0)
		st.put_g(rx, 31, rz, &"gold", 1)
		if deg % 60 == 0:
			st.put_g(rx, 32, rz, &"gold", 0)
			st.put_g(rx, 33, rz, &"gold", 0)
			st.put_g(rx, 34, rz, &"stained", posmod(deg / 60, 5))
	st.put_g(cx, 31, 52, &"coldlamp", 0)

	# Flanking Brass Sanctuary Candelabras / Braziers & Trophy Shields on front columns!
	for side: int in [-1, 1]:
		var bx := cx + side * 23
		var bz := 62
		st.fill_box_g(Vector3i(bx - 3, 6, bz - 3), Vector3i(bx + 3, 9, bz + 3), &"obsidian", 1)
		st.fill_box_g(Vector3i(bx - 1, 10, bz - 1), Vector3i(bx + 1, 24, bz + 1), &"brass", 1)
		st.fill_box_g(Vector3i(bx - 4, 24, bz - 1), Vector3i(bx + 4, 25, bz + 1), &"brass", 0)
		for cx_c: int in [bx - 3, bx, bx + 3]:
			st.fill_box_g(Vector3i(cx_c, 26, bz), Vector3i(cx_c, 30, bz), &"wax", 0)
			st.put_g(cx_c, 31, bz, &"lamp", 0)
			st.put_g(cx_c, 32, bz, &"ember", 0)
		# Mounted Boss-Slayer Trophy Shields on front columns
		var col_x := 33 if side < 0 else 79
		st.fill_box_g(Vector3i(col_x - 3, 24, 59), Vector3i(col_x + 3, 33, 59), &"iron", 1)
		st.fill_box_g(Vector3i(col_x - 2, 25, 60), Vector3i(col_x + 2, 32, 60), &"damask", 0)
		st.fill_box_g(Vector3i(col_x, 26, 60), Vector3i(col_x, 31, 60), &"gold", 0)
		st.fill_box_g(Vector3i(col_x - 1, 29, 60), Vector3i(col_x + 1, 29, 60), &"gold", 0)

	# Warm sacred candlelight + radiant stained-glass backlight!
	st.add_light(Vector3(st.wp(cx, 44, 34)), &"HOLY", 2.4, 10.5)
	st.add_light(Vector3(st.wp(cx, 38, 48)), &"LAMP", 2.0, 8.5)
	st.add_light(Vector3(st.wp(cx - 23, 33, 62)), &"LAMP", 1.8, 7.5)
	st.add_light(Vector3(st.wp(cx + 23, 33, 62)), &"LAMP", 1.8, 7.5)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
	st.walk_target_world = st.wp(cx, 9, 58)
	st.anchors = {
		"reliquary_altar": st.wp(cx, 26, 46),
		"relic_sword": st.wp(cx, 44, 42),
		"relic_crown": st.wp(cx, 31, 49),
		"stained_window": st.wp(cx, 44, 26),
	}


# ===================================================================== 4-Way Rotation & Deterministic Hash

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)
	return lp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _blit_and_transform(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	var y_end := mini(canon_lot.y, dest_lot.y)
	for ly in range(-GROUND_PAD_DEPTH, y_end):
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

class _BossBuildState:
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
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 12)
		walk_target_world = o + Vector3i(ls.x / 2, 0, ls.z / 2)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func get_local(lx: int, ly: int, lz: int) -> int:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return 0
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return 0
		return vol.get_voxel(p.x, p.y, p.z)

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

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"ashlar") -> void:
		var use_ashlar := (group == &"ashlar") and pal.groups.has(&"ashlar") and pal.groups.has(&"mortar")
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var id := Masonry.ashlar(pal, p.x, p.y, p.z, group) if use_ashlar else Masonry.rubble(pal, p.x, p.y, p.z, group)
					put_w(p, id)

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

	## Sculptural Barony-shaded 6-connected ellipsoid op.
	func ell_g(c: Vector3, r: Vector3, group: StringName) -> void:
		var rx := maxf(0.6, r.x)
		var ry := maxf(0.6, r.y)
		var rz := maxf(0.6, r.z)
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

	## Sculptural tapered 6-connected capsule/tube op (guarantees zero gaps via dense step + min radius >= 0.75).
	func tube_g(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
		var dist := a.distance_to(b)
		var steps := maxi(4, int(ceil(dist * 2.2)))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var r := maxf(0.75, lerpf(ra, rb, t))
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
		# Also reinforce spine with 6-connected voxel line so narrow tips never separate!
		line6_g(Vector3i(roundi(a.x), roundi(a.y), roundi(a.z)),
				Vector3i(roundi(b.x), roundi(b.y), roundi(b.z)), group, 1)

	func fill_ground_pad(surface_group := &"dflag", sub_group := &"drock") -> void:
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

	func add_light(world_pos: Vector3, kind := &"COLD", energy := 1.8, rng := 8.0) -> void:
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
			"palette_size": (pal.get("_entries") as Array).size(),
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
		res["hash"] = BossVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
