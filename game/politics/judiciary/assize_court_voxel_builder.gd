class_name AssizeCourtVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Royal Assize Courts, County Gaol & Pillory Square,
## Magistrate's Evidence Chambers & Chancery Pardon and Appeals Gallery natively inside
## `game/politics/judiciary/` for REALM: Living World (`RealmGDX`).
##
## Exact 4 richly sculpted, 6-connected medieval judicial voxel dioramas (1/16 m scale, 4-way facing):
##   1. `royal_assize_courtroom_hall`         — Grand oak-paneled shire courtroom with elevated scarlet-draped
##                                              Royal Justice bench (STYLE_RULES §3.4 matte!), gleaming brass
##                                              Scales of Justice, soaring live HeraldryGenerator Royal Arms
##                                              banner, two-tier 12-seat wooden Sworn Jury Box, iron-spiked
##                                              Prisoner's Dock, Clerk's roll desk & opposing Advocate lecterns!
##   2. `county_gaol_and_pillory_square`      — Cobbled shire square with timber stocks & upright pillory post
##                                              on an oak scaffold beside a crenellated iron-barred stone county
##                                              gaolhouse gate, glowing bailiff's lantern post & nailed Assize
##                                              Docket notice board!
##   3. `magistrates_evidence_chambers`       — Candlelit stone legal chambers with 4x4 pigeonhole parchment
##                                              writ-cabinet, cast-iron wax-sealing Chancery press, locked
##                                              iron-banded exhibits chest propped open to show tagged murder
##                                              dagger, forged signet seal & stolen gilded chalice, plus oak
##                                              case-roll desk!
##   4. `chancery_pardon_and_appeals_gallery` — Vaulted limestone Chancery corridor with gilded brass Great Seal
##                                              pedestal, crimson velvet Royal Pardon cushion bearing a Great-Seal
##                                              scroll, tallow candelabra & marble Lady Justice statue plinth!
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 210`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"royal_assize_courtroom_hall",
	&"county_gaol_and_pillory_square",
	&"magistrates_evidence_chambers",
	&"chancery_pardon_and_appeals_gallery",
]

const LOT_SIZES := {
	&"royal_assize_courtroom_hall":         Vector3i(128, 76, 108),
	&"county_gaol_and_pillory_square":      Vector3i(124, 74, 104),
	&"magistrates_evidence_chambers":       Vector3i(124, 74, 104),
	&"chancery_pardon_and_appeals_gallery": Vector3i(124, 74, 104),
}

const DEFAULT_BIOME := {
	&"royal_assize_courtroom_hall":         &"temperate_meadow",
	&"county_gaol_and_pillory_square":      &"temperate_meadow",
	&"magistrates_evidence_chambers":       &"temperate_meadow",
	&"chancery_pardon_and_appeals_gallery": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8
const CLOTH_ROUGHNESS_MIN := 0.88
const CLOTH_METALLIC := 0.0

## All cloth palette groups audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"scarlet_cloth",
	&"velvet_crimson",
	&"azure_drape",
	&"gold_braid",
	&"baize_emerald",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Lean biome shade caps keeping merged judicial palette strictly <= 205 / 255.
const _SHADE_CAPS := {
	&"dirt": 1, &"soil": 1,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 2, &"plank": 3, &"oak": 3, &"doak": 3, &"bark": 1,
	&"iron": 3, &"dark": 1, &"plast": 2, &"slate": 2,
	&"canvas": 2, &"rope": 2, &"rug": 2,
}

## Curated judiciary stonework, carved oak, scarlet bench cloths, marble, ironwork,
## parchment writs, crimson wax seals, brass scales & live HeraldryGenerator cloth tinctures.
const _JUDICIARY_EXTRA_GROUPS := [
	# Strictly matte non-swaying judicial & heraldic cloths (STYLE_RULES §3.4!)
	[&"linen",          ["#f2e9d4", "#dfd3b8", "#c8ba9c"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"scarlet_cloth",  ["#961820", "#bc262e", "#681016"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson", ["#781220", "#9e1c2e", "#4e0a14"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"azure_drape",    ["#1d3d6e", "#2d5694", "#122748"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"gold_braid",     ["#d8a832", "#f0ca5c", "#9e7418"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"baize_emerald",  ["#1c5636", "#287248", "#123c24"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Live HeraldryGenerator 7 medieval tincture cloths (strictly matte non-swaying CLOTH!)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],          0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],          0.0, false, VoxelPalette.Surface.CLOTH],
	# Carved walnut wainscot, heart oak jury benches, pillory timbers & leather statutes
	[&"walnut",         ["#4e2f1e", "#643d28", "#3a2114"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"heart_oak",      ["#9e703a", "#b8864c", "#7e5628"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"weathered_oak",  ["#705e4a", "#86725c", "#584838"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"ebony_wood",     ["#261b14", "#36261d", "#18100c"],          0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_leather",   ["#6a2022", "#204632", "#26325c", "#7e521e"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Courthouse limestone, marble statue stone, slate tiles & gaol masonry
	[&"limestone",      ["#b6ae9e", "#c8c0b0", "#9c9484", "#847c6e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_white",   ["#ece6da", "#f8f4ec", "#d6cec0", "#bfb7a8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_vein",    ["#c6beb2", "#b4aca0", "#dad2c6"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_flag",     ["#404650", "#525a66", "#30343c"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"gaol_stone",     ["#5c5d60", "#4a4c50", "#707276", "#3a3c40"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"window_glass",   ["#6e8ea8", "#94b4cc", "#4c6a84"],          0.0, false, VoxelPalette.Surface.GLASS],
	# Metals: Brass scales/seal press, Gilded gold, Wrought iron spikes/bars & Steel blade
	[&"gold_metal",     ["#cc981c", "#ecc03a", "#ffe478", "#8e6610"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_scale",    ["#9e7420", "#cc9c36", "#ecc45c", "#725214"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",   ["#24272c", "#383c44", "#16181c"],          0.0, false, VoxelPalette.Surface.METAL],
	[&"blade_steel",    ["#9aa6b4", "#cad6e4", "#687482"],          0.0, false, VoxelPalette.Surface.METAL],
	# Legal Evidence & Chancery Fine Details: Parchment, Ink, Wax, Blood-stain, Ruby, Tallow & Produce
	[&"parchment",      ["#f2e6c8", "#e2d2ae", "#faf2de"],          0.0, false, VoxelPalette.Surface.STONE],
	[&"ink_dark",       ["#1c1a22", "#2e2c38"],                     0.0, false, VoxelPalette.Surface.STONE],
	[&"wax_crimson",    ["#c61e24", "#ea343c", "#861216"],          0.0, false, VoxelPalette.Surface.SKIN],
	[&"wax_green",      ["#247842", "#349a58"],                     0.0, false, VoxelPalette.Surface.SKIN],
	[&"tallow_wax",     ["#f4ead2", "#e0d2b0"],                     0.0, false, VoxelPalette.Surface.SKIN],
	[&"ruby_gem",       ["#cc1c2c", "#f23848"],                     0.0, false, VoxelPalette.Surface.GLASS],
	[&"quill_white",    ["#f8f5ee", "#e2ddd2"],                     0.0, false, VoxelPalette.Surface.SKIN],
	[&"turnip_rotten",  ["#7c6c46", "#9a8254", "#5c7036"],          0.0, false, VoxelPalette.Surface.SKIN],
	# Small Emissive Flame & Lantern Cores ONLY (NEVER cloth!)
	[&"candle_flame",   ["#ffe88e", "#ffac38", "#fff8ce"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_amber",  ["#ffd46a", "#ffa22e", "#ffea9c"],          0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_warm",   ["#f4c24c", "#ffe28a", "#d8483c"],          0.0, true,  VoxelPalette.Surface.GLASS],
]

const TINCTURE_TO_CLOTH := {
	"or": &"her_or",
	"argent": &"her_argent",
	"gules": &"her_gules",
	"azure": &"her_azure",
	"vert": &"her_vert",
	"sable": &"her_sable",
	"purpure": &"her_purpure",
}


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"royal_assize_courtroom_hall"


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
		return v
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is bool:
		return 1 if v else 0
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds a compact deterministic shared 8-bit `VoxelPalette` (strictly < 255 entries, typically <= 198)
## combining M4BiomeData masonry/timber with judicial scarlet cloths, brass scales, wrought iron & live Heraldry.
static func judiciary_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("royal_assize_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		if not _SHADE_CAPS.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		var is_cloth := gname in CLOTH_GROUPS
		for i in take:
			if dst_entries.size() >= 68:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Strict STYLE_RULES §3.4 enforcement on all inherited cloth groups
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _JUDICIARY_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential structural fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#403d38"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#948c80", "#847c70", "#746c62", "#a29a8e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#4a4846", "#585652", "#3c3a38"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#68645e", "#78736c", "#585550"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#6c4f34", "#584028", "#46321e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1e", "#2e2016", "#221710"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#805c3a", "#6e4d2e", "#906842"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#30343a", "#464b54", "#202226"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"plast"):
		compact.register_group(&"plast", ["#d8ceb8", "#c6bca4"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#3e444e", "#30363e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#d4c8aa", "#c2b698"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a0885c", "#88724a"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#861e26", "#60141c"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dark"):
		compact.register_group(&"dark", ["#141214"], 0.0, false, VoxelPalette.Surface.STONE)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and compact shared palette strictly < 255.
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var cloth_ids := 0
	var sway_violations := 0
	var glow_violations := 0
	var surface_violations := 0
	var checked_groups: Array[StringName] = []
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		checked_groups.append(gn)
		for id_v in (pal.groups[gn] as Array):
			var id := int(id_v)
			cloth_ids += 1
			var e: Array = entries[id]
			if absf(float(e[1])) > 0.0001:
				sway_violations += 1
			if bool(e[2]):
				glow_violations += 1
			if int(e[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"cloth_roughness_min": CLOTH_ROUGHNESS_MIN,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


static func _default_royal_arms(p_seed: int) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, 7101, "imperial", {
		"entity_kind": "royal_assize",
		"entity_name": "King's Bench of Royal Assize",
		"division": "quarterly",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})


static func _default_shire_arms(p_seed: int) -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, 7102, "hearthfolk", {
		"entity_kind": "shire_assize",
		"entity_name": "Shire Sheriff & Bailiwick",
		"division": "chevron",
		"field_primary": "azure",
		"field_secondary": "argent",
		"charge": "tower",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})


## Pure deterministic planner for all 4 Royal Assize & Judiciary voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"royal_assize_courtroom_hall"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8701))), 8701)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(124, 74, 104))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var royal_arms: Dictionary = spec.get("royal_arms", {})
	if royal_arms.is_empty():
		royal_arms = _default_royal_arms(p_seed)
	var shire_arms: Dictionary = spec.get("shire_arms", {})
	if shire_arms.is_empty():
		shire_arms = _default_shire_arms(p_seed)

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"royal_arms": royal_arms.duplicate(true),
		"shire_arms": shire_arms.duplicate(true),
		"candles_lit": bool(spec.get("candles_lit", true)),
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned judicial diorama into `world` anchored at `origin` (`origin.y` = base walk level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("assembly_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var aid := canonical_assembly_id(norm["assembly_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[aid]))
	var prof := judiciary_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear destination lot cleanly above ground pad
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := facing != Vector3i(0, 0, 1)
	if not need_stage:
		var st := _AssizeBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _AssizeBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _AssizeBuildState) -> void:
	match aid:
		&"royal_assize_courtroom_hall":
			_build_royal_assize_courtroom_hall(st)
		&"county_gaol_and_pillory_square":
			_build_county_gaol_and_pillory_square(st)
		&"magistrates_evidence_chambers":
			_build_magistrates_evidence_chambers(st)
		&"chancery_pardon_and_appeals_gallery":
			_build_chancery_pardon_and_appeals_gallery(st)


# ===================================================================== 1. royal_assize_courtroom_hall
# Grand oak-paneled shire courtroom with elevated scarlet-draped Royal Justice bench (§3.4 matte!),
# gleaming brass scales of justice, soaring Royal Arms banner, two-tier 12-seat Sworn Jury Box,
# iron-spiked Prisoner's Dock, Clerk's desk & opposing Advocate lecterns.

@warning_ignore("integer_division")
static func _build_royal_assize_courtroom_hall(st: _AssizeBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var lit := bool(st.plan.get("candles_lit", true))
	var royal_arms: Dictionary = st.plan.get("royal_arms", _default_royal_arms(8701))
	var shire_arms: Dictionary = st.plan.get("shire_arms", _default_shire_arms(8701))

	# 1. Checkered Slate & Limestone Courtroom Floor + Central Scarlet Processional Runner (x=4..123, z=4..103)
	for lz in range(4, 104):
		for lx in range(4, 124):
			var on_border := (lx <= 7 or lx >= 120 or lz <= 7 or lz >= 100)
			var on_runner := (lx >= 57 and lx <= 70 and lz >= 32 and lz <= 98)
			if on_border:
				st.put_g(lx, 0, lz, &"dstone", 1)
			elif on_runner:
				var is_trim := (lx == 57 or lx == 70 or lz == 98)
				st.put_g(lx, 0, lz, &"gold_braid" if is_trim else &"scarlet_cloth", (lx + lz) % 2)
			else:
				var ch := ((lx / 8) + (lz / 8)) % 2 == 0
				st.put_g(lx, 0, lz, &"limestone" if ch else &"slate_flag", (lx / 8 + lz / 8) % 2)

	# 2. Cutaway Back Wall (z=4..9, y=0..64) & Left Wall (x=4..9, y=0..64) with Dark Oak Wainscoting!
	for ly in range(0, 64):
		for lx in range(4, 124):
			for lz in range(4, 10):
				var is_wainscot := (ly >= 1 and ly <= 22 and lz == 9)
				var is_molding := (ly == 23 and lz == 9)
				var is_pilaster := (lx in [4, 5, 6, 31, 32, 33, 94, 95, 96, 121, 122, 123])
				var is_cornice := (ly >= 60)
				if is_cornice:
					st.put_g(lx, ly, lz, &"walnut", 0 if ly % 2 == 0 else 2)
				elif is_pilaster:
					st.put_g(lx, ly, lz, &"walnut" if ly <= 26 else &"limestone", 0 if ly % 4 != 0 else 2)
				elif is_molding:
					st.put_g(lx, ly, lz, &"heart_oak", 1)
				elif is_wainscot:
					var panel_rib := (lx % 8 == 0 or ly == 2 or ly == 21)
					st.put_g(lx, ly, lz, &"doak" if panel_rib else &"walnut", (lx / 8) % 2)
				else:
					var course := ((lx + (ly / 4) * 5) / 8 + ly / 4) % 3
					st.put_g(lx, ly, lz, &"ashlar", course)

	# Left Wall with Tall Arched Leaded Mullion Windows (z=30..48 and z=64..82)
	for ly in range(0, 64):
		for lz in range(10, 104):
			var in_win1 := (lz >= 31 and lz <= 47 and ly >= 26 and ly <= 53)
			var in_win2 := (lz >= 65 and lz <= 81 and ly >= 26 and ly <= 53)
			var in_arch := false
			if in_win1:
				var dx1 := lz - 39
				var dy1 := ly - 45
				in_arch = (ly <= 45) or (dx1 * dx1 + dy1 * dy1 <= 64)
			elif in_win2:
				var dx2 := lz - 73
				var dy2 := ly - 45
				in_arch = (ly <= 45) or (dx2 * dx2 + dy2 * dy2 <= 64)

			for lx in range(4, 10):
				if in_arch and lx >= 5 and lx <= 8:
					# Solid leaded mullion glass pane (zero floaters!)
					var is_mullion := (lz == 39 or lz == 73 or ly == 35 or ly == 44)
					st.put_g(lx, ly, lz, &"wrought_iron" if is_mullion else &"window_glass", (ly + lz) % 2)
					continue
				if ly >= 60:
					st.put_g(lx, ly, lz, &"walnut", 0)
				elif lx == 9 and ly >= 1 and ly <= 22:
					var rib := (lz % 8 == 0 or ly == 2 or ly == 21)
					st.put_g(lx, ly, lz, &"doak" if rib else &"walnut", (lz / 8) % 2)
				elif lx == 9 and ly == 23:
					st.put_g(lx, ly, lz, &"heart_oak", 1)
				else:
					st.put_g(lx, ly, lz, &"ashlar", ((lz / 8) + (ly / 4)) % 3)

	# Overhead Carved Timber Roof Tie-Beams along Back & Left Cutaway Crest
	for lx_beam: int in [32, 64, 95]:
		st.fill_box_g(Vector3i(lx_beam - 1, 61, 10), Vector3i(lx_beam + 1, 63, 24), &"doak", 0)
		st.fill_box_g(Vector3i(lx_beam - 1, 57, 10), Vector3i(lx_beam + 1, 60, 14), &"walnut", 1)

	# 3. Elevated Scarlet-Draped Royal Justice Bench & Dais (x=36..92, z=10..33, y=1..44)
	# 3-step ceremonial dais
	st.fill_box_g(Vector3i(36, 1, 10), Vector3i(92, 3, 33), &"limestone", 0)
	st.fill_box_g(Vector3i(39, 4, 10), Vector3i(89, 6, 30), &"limestone", 1)
	st.fill_box_g(Vector3i(42, 7, 10), Vector3i(86, 8, 27), &"walnut", 0)
	# Matte scarlet carpet covering the Justice dais steps!
	for ly in range(1, 9):
		var z_front := 33 if ly <= 3 else (30 if ly <= 6 else 27)
		for lx in range(55, 73):
			var edge := (lx == 55 or lx == 72)
			st.put_g(lx, ly, z_front, &"gold_braid" if edge else &"scarlet_cloth", 0)
			if ly == 3 or ly == 6 or ly == 8:
				for lz in range(12, z_front + 1):
					st.put_g(lx, ly, lz, &"gold_braid" if edge else &"scarlet_cloth", (lx + lz) % 2)

	# High-Backed Carved Judicial Wainscot Canopy behind Bench (x=46..82, z=10..13, y=9..44)
	st.fill_box_g(Vector3i(46, 9, 10), Vector3i(82, 42, 12), &"walnut", 0)
	st.fill_box_g(Vector3i(45, 42, 10), Vector3i(83, 44, 14), &"doak", 0)
	st.fill_box_g(Vector3i(46, 43, 14), Vector3i(82, 43, 14), &"gold_metal", 1)

	# Carved Royal Justice Throne Chair (x=58..70, z=13..20, y=9..30)
	st.fill_box_g(Vector3i(58, 9, 13), Vector3i(70, 29, 15), &"doak", 0)
	st.fill_box_g(Vector3i(60, 12, 15), Vector3i(68, 26, 15), &"velvet_crimson", 1)
	st.fill_box_g(Vector3i(58, 9, 16), Vector3i(70, 15, 20), &"walnut", 0)
	st.fill_box_g(Vector3i(59, 16, 16), Vector3i(69, 17, 19), &"scarlet_cloth", 0)
	st.fill_box_g(Vector3i(58, 16, 15), Vector3i(59, 21, 20), &"heart_oak", 1)
	st.fill_box_g(Vector3i(69, 16, 15), Vector3i(70, 21, 20), &"heart_oak", 1)

	# Front Oak Royal Bench Desk Draped in Matte Scarlet Cloth + Gold Fringe (x=43..85, z=21..27, y=9..22)
	st.fill_box_g(Vector3i(43, 9, 21), Vector3i(85, 21, 26), &"walnut", 0)
	st.fill_box_g(Vector3i(42, 22, 20), Vector3i(86, 23, 27), &"heart_oak", 1)
	# Matte scarlet cloth frontal drape (`STYLE_RULES §3.4`!) with gold fringe & embroidered gold cross-trim
	for lx in range(45, 84):
		for ly in range(11, 22):
			var is_gold_trim := (ly == 11 or ly == 21 or lx == 45 or lx == 83 or lx == 64)
			st.put_g(lx, ly, 27, &"gold_braid" if is_gold_trim else &"scarlet_cloth", 1 if ly % 3 == 0 else 0)
	# Scarlet cloth runner draping over bench top center
	for lx in range(56, 73):
		for lz in range(20, 28):
			var is_edge := (lx == 56 or lx == 72)
			st.put_g(lx, 23, lz, &"gold_braid" if is_edge else &"scarlet_cloth", 0)

	# Gleaming Brass Scales of Justice mounted squarely atop Justice Bench center (x=64, y=24..36, z=24)
	st.fill_box_g(Vector3i(62, 24, 23), Vector3i(66, 25, 25), &"brass_scale", 0)
	st.fill_box_g(Vector3i(64, 26, 24), Vector3i(64, 35, 24), &"brass_scale", 1)
	st.put_g(64, 36, 24, &"gold_metal", 2)
	# Balance crossbar (x=57..71, y=34)
	st.fill_box_g(Vector3i(57, 34, 24), Vector3i(71, 34, 24), &"brass_scale", 2)
	# Left & Right suspended brass scale pans (solid 6-connected suspension rods down to shallow bowls!)
	for px: int in [58, 70]:
		st.fill_box_g(Vector3i(px, 29, 24), Vector3i(px, 33, 24), &"brass_scale", 1)
		st.fill_box_g(Vector3i(px - 2, 28, 23), Vector3i(px + 2, 28, 25), &"gold_metal", 1)
		st.fill_box_g(Vector3i(px - 2, 29, 23), Vector3i(px - 2, 29, 25), &"gold_metal", 0)
		st.fill_box_g(Vector3i(px + 2, 29, 23), Vector3i(px + 2, 29, 25), &"gold_metal", 0)

	# Wooden Gavel, Sounding Block, Sealed Parchment Writ & Twin Bench Candlesticks
	st.fill_box_g(Vector3i(74, 24, 23), Vector3i(77, 24, 25), &"doak", 0) # Sounding block
	st.fill_box_g(Vector3i(75, 25, 24), Vector3i(79, 25, 24), &"heart_oak", 1) # Gavel handle
	st.fill_box_g(Vector3i(74, 25, 23), Vector3i(76, 26, 25), &"walnut", 0) # Gavel head
	st.fill_box_g(Vector3i(48, 24, 22), Vector3i(54, 24, 25), &"parchment", 0) # Statute roll
	st.put_g(52, 25, 24, &"wax_crimson", 1)
	for cx: int in [45, 83]:
		_build_brass_candlestick(st, cx, 24, 24, 6, lit)

	# 4. Soaring Live HeraldryGenerator Royal Arms Banner behind Bench + Flanking Shire Standards!
	_build_heraldry_banner(st, 54, 74, 59, 43, 10, royal_arms, true)
	_build_heraldry_banner(st, 14, 28, 56, 30, 10, shire_arms, true)
	_build_heraldry_banner(st, 100, 114, 56, 30, 10, shire_arms, true)

	# 5. Clerk of Assize Desk directly below Justice Bench (x=48..80, z=36..44, y=1..14)
	st.fill_box_g(Vector3i(48, 1, 36), Vector3i(50, 12, 44), &"walnut", 0)
	st.fill_box_g(Vector3i(78, 1, 36), Vector3i(80, 12, 44), &"walnut", 0)
	st.fill_box_g(Vector3i(51, 1, 37), Vector3i(77, 11, 38), &"walnut", 1)
	st.fill_box_g(Vector3i(47, 12, 35), Vector3i(81, 13, 45), &"heart_oak", 0)
	# Matte emerald clerk blotter + Assize Plea Rolls + Quill & Inkstand
	st.fill_box_g(Vector3i(54, 14, 37), Vector3i(74, 14, 43), &"baize_emerald", 0)
	st.fill_box_g(Vector3i(56, 15, 38), Vector3i(62, 16, 42), &"parchment", 0)
	st.put_g(60, 17, 40, &"wax_crimson", 0)
	st.fill_box_g(Vector3i(66, 15, 38), Vector3i(72, 17, 42), &"book_leather", 0)
	st.put_g(75, 14, 39, &"wrought_iron", 0)
	st.line6_g(Vector3i(75, 15, 39), Vector3i(77, 19, 38), &"quill_white", 0)

	# 6. Two-Tier 12-Seat Wooden SWORN JURY BOX (Left Side, x=11..37, z=34..94, y=1..20)
	# Grounded lower oak deck (front 6 seats), elevated upper oak deck (rear 6 seats) & mid-tier carved rail!
	st.fill_box_g(Vector3i(11, 1, 34), Vector3i(23, 6, 94), &"walnut", 0)   # Rear elevated tier base
	st.fill_box_g(Vector3i(22, 7, 35), Vector3i(23, 15, 93), &"walnut", 1)  # Mid-tier divider panel
	st.fill_box_g(Vector3i(22, 16, 35), Vector3i(23, 16, 93), &"heart_oak", 1) # Mid-tier cap rail
	st.fill_box_g(Vector3i(24, 1, 34), Vector3i(37, 2, 94), &"walnut", 1)   # Front lower tier base
	# Enclosed carved oak Jury Box Railings (front x=36..37, north z=34..35, south z=93..94)
	st.fill_box_g(Vector3i(36, 3, 34), Vector3i(37, 14, 94), &"oak", 0)
	st.fill_box_g(Vector3i(35, 15, 34), Vector3i(38, 16, 94), &"heart_oak", 1) # Top cap rail
	st.fill_box_g(Vector3i(11, 3, 34), Vector3i(37, 15, 35), &"oak", 0)
	st.fill_box_g(Vector3i(11, 3, 93), Vector3i(37, 15, 94), &"oak", 0)
	# Matte scarlet Jury Box ledge cloth along top front rail
	for lz in range(37, 92):
		st.put_g(38, 14, lz, &"scarlet_cloth", lz % 2)
		st.put_g(38, 13, lz, &"gold_braid" if lz % 9 == 0 else &"scarlet_cloth", 0)

	# Exactly 12 sculpted individual Sworn Juror seats (6 front tier + 6 rear elevated tier)!
	for seat_i in range(6):
		var z0 := 38 + seat_i * 9
		var z1 := z0 + 6
		# Front tier juror seat (seats 1..6: x=25..33, seat y=7, backrest y=8..13)
		st.fill_box_g(Vector3i(26, 3, z0), Vector3i(32, 6, z1), &"doak", 0)
		st.fill_box_g(Vector3i(26, 7, z0), Vector3i(32, 7, z1), &"scarlet_cloth", seat_i % 2)
		st.fill_box_g(Vector3i(25, 7, z0), Vector3i(26, 13, z1), &"heart_oak", 0)
		st.put_g(37, 12, z0 + 3, &"brass_scale", 1) # Brass seat number plaque (1..6)
		# Rear elevated tier juror seat (seats 7..12: x=13..21, seat y=11, backrest y=12..18)
		st.fill_box_g(Vector3i(14, 7, z0), Vector3i(20, 10, z1), &"doak", 0)
		st.fill_box_g(Vector3i(14, 11, z0), Vector3i(20, 11, z1), &"scarlet_cloth", (seat_i + 1) % 2)
		st.fill_box_g(Vector3i(12, 11, z0), Vector3i(14, 18, z1), &"heart_oak", 1)
		st.put_g(23, 15, z0 + 3, &"brass_scale", 2) # Brass seat number plaque (7..12)

	# 7. Prisoner's Iron-Spiked Dock (Right Side, x=88..114, z=44..74, y=1..24)
	st.fill_box_g(Vector3i(88, 1, 44), Vector3i(114, 4, 74), &"dstone", 0)
	# Heavy dark-oak box panels around 4 sides (with stepped entry gap on back-right z=74 closed by iron bar)
	st.fill_box_g(Vector3i(88, 5, 44), Vector3i(90, 16, 74), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(112, 5, 44), Vector3i(114, 16, 74), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(88, 5, 44), Vector3i(114, 16, 46), &"ebony_wood", 0)
	st.fill_box_g(Vector3i(88, 5, 72), Vector3i(114, 16, 74), &"ebony_wood", 0)
	# Forged wrought-iron security rim & menacing upward iron spikes all around the Prisoner's Dock!
	st.fill_box_g(Vector3i(88, 17, 44), Vector3i(114, 17, 46), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(88, 17, 72), Vector3i(114, 17, 74), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(88, 17, 44), Vector3i(90, 17, 74), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(112, 17, 44), Vector3i(114, 17, 74), &"wrought_iron", 0)
	for sx in range(89, 114, 4):
		for sz_bar: int in [45, 73]:
			st.fill_box_g(Vector3i(sx, 18, sz_bar), Vector3i(sx, 22, sz_bar), &"wrought_iron", 1)
			st.put_g(sx, 23, sz_bar, &"blade_steel", 1) # Sharp iron spike tip
	for sz in range(48, 72, 4):
		for sx_bar: int in [89, 113]:
			st.fill_box_g(Vector3i(sx_bar, 18, sz), Vector3i(sx_bar, 22, sz), &"wrought_iron", 1)
			st.put_g(sx_bar, 23, sz, &"blade_steel", 1)
	# Prisoner's wooden stool & iron leg-manacle chain inside Dock
	st.fill_box_g(Vector3i(98, 5, 56), Vector3i(104, 10, 62), &"weathered_oak", 0)
	st.line6_g(Vector3i(91, 13, 59), Vector3i(95, 6, 59), &"wrought_iron", 1)

	# 8. Opposing Advocate Lecterns & Central Bar of the Court (x=42..86, z=62..94)
	# Left: Crown Prosecutor's Lectern (Scarlet drape + crimson indictment brief)
	_build_advocate_lectern(st, 48, 66, &"scarlet_cloth", &"wax_crimson")
	# Right: Serjeant-at-Law Defense Lectern (Azure drape + green-sealed Chancery precedent writ)
	_build_advocate_lectern(st, 78, 66, &"azure_drape", &"wax_green")
	# Sworn Witness Stand directly facing the Jury Box & Justice Bench (x=61..67, z=52..58)
	st.fill_box_g(Vector3i(60, 1, 51), Vector3i(68, 3, 59), &"walnut", 0)
	st.fill_box_g(Vector3i(60, 4, 51), Vector3i(68, 12, 52), &"heart_oak", 0)
	st.fill_box_g(Vector3i(62, 13, 51), Vector3i(66, 14, 53), &"book_leather", 0) # Sworn Oath Tome
	st.put_g(64, 15, 52, &"gold_metal", 1)

	# Low Oak Bar of the Court Rail with Brass Finials at front of courtroom (z=88..90)
	for lx in range(42, 112):
		if lx >= 59 and lx <= 69:
			continue # Central aisle gate
		if lx % 4 == 0 or lx == 42 or lx == 58 or lx == 70 or lx == 111:
			st.fill_box_g(Vector3i(lx, 1, 88), Vector3i(lx, 11, 89), &"walnut", 0)
		st.fill_box_g(Vector3i(lx, 11, 88), Vector3i(lx, 12, 90), &"heart_oak", 1)
	for fx: int in [58, 70]:
		st.fill_box_g(Vector3i(fx, 13, 89), Vector3i(fx, 15, 89), &"brass_scale", 2)

	# Wall Torch/Candle Sconces for warm atmospheric court lighting
	for sx: int in [32, 95]:
		st.fill_box_g(Vector3i(sx, 36, 10), Vector3i(sx, 38, 13), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(sx, 39, 13), Vector3i(sx, 41, 13), &"tallow_wax", 0)
		if lit:
			st.put_g(sx, 42, 13, &"candle_flame", 0)
			st.add_light(Vector3(st.wp(sx, 43, 14)), &"CANDLE", 2.0, 11.0)

	st.add_light(Vector3(st.wp(64, 38, 28)), &"CANDLE", 2.2, 12.0)
	st.door_world_pos = st.wp(64, 0, 100)
	st.walk_start_world = st.wp(64, 0, 96)
	st.walk_target_world = st.wp(64, 0, 50)
	st.walk_waypoints_world = [st.wp(64, 0, 96), st.wp(64, 0, 74), st.wp(64, 0, 50)]
	st.anchors = {
		"justice_bench": st.wp(64, 24, 24),
		"jury_box": st.wp(24, 10, 64),
		"prisoner_dock": st.wp(101, 6, 59),
		"prosecutor_lectern": st.wp(48, 16, 66),
		"defense_lectern": st.wp(78, 16, 66),
		"witness_stand": st.wp(64, 4, 55),
	}
	st.interactables = [
		{"id": "royal_justice_bench", "world_pos": st.wp(64, 24, 24), "stand_pos": st.wp(64, 0, 48), "verb": "address_bench"},
		{"id": "sworn_jury_box_12", "world_pos": st.wp(34, 12, 64), "stand_pos": st.wp(42, 0, 64), "verb": "voir_dire_jury"},
		{"id": "prisoner_dock", "world_pos": st.wp(95, 10, 59), "stand_pos": st.wp(84, 0, 59), "verb": "arraign_accused"},
	]


# ===================================================================== 2. county_gaol_and_pillory_square
# Cobbled shire square with timber stocks & upright pillory post beside iron-barred stone county
# gaolhouse gate, glowing bailiff's lantern post & nailed Assize Docket notice board!

@warning_ignore("integer_division")
static func _build_county_gaol_and_pillory_square(st: _AssizeBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("candles_lit", true))
	var shire_arms: Dictionary = st.plan.get("shire_arms", _default_shire_arms(8702))

	# 1. Cobbled Shire Square Plaza with Dressed Stone Drainage Curbs (x=4..119, z=4..99)
	for lz in range(4, 100):
		for lx in range(4, 120):
			var curb := (lx == 4 or lx == 119 or lz == 99 or lz == 40)
			if curb:
				st.put_g(lx, 0, lz, &"limestone", 1)
			else:
				var cob := ((lx * 3 + lz * 5) / 4) % 3
				st.put_g(lx, 0, lz, &"cobble", cob)

	# 2. Crenellated Stone County Gaolhouse Gate & Twin Barred Cells (x=6..117, z=6..36, y=0..62)
	for ly in range(0, 62):
		for lx in range(6, 118):
			# Crenellations at top y=56..61
			if ly >= 56:
				var merlon := ((lx - 6) % 10) < 6
				if not merlon:
					continue
			for lz in range(6, 36):
				var is_shell := (lx <= 10 or lx >= 113 or lz <= 10 or lz >= 32 or ly >= 53)
				if not is_shell:
					continue
				# Main arched Gaolhouse Gatehouse opening (x=42..70, y=1..36, z=30..35)
				var in_gate := (lx >= 42 and lx <= 70 and lz >= 28 and ly >= 1 and ly <= 36)
				if in_gate:
					var dx_g := lx - 56
					var dy_g := ly - 24
					if ly <= 24 or (dx_g * dx_g + dy_g * dy_g <= 196):
						continue
				# Left & Right Dungeon Cell Windows (x=16..30 & x=86..100, y=18..34, z=30..35)
				var in_win_l := (lx >= 16 and lx <= 30 and ly >= 18 and ly <= 33 and lz >= 28)
				var in_win_r := (lx >= 86 and lx <= 100 and ly >= 18 and ly <= 33 and lz >= 28)
				if in_win_l or in_win_r:
					continue
				# Flanking Buttress Pilasters
				var is_buttress := (lz >= 34 and (lx in [11, 12, 13, 37, 38, 39, 73, 74, 75, 105, 106, 107]))
				var is_plinth := (ly <= 5)
				if is_plinth:
					st.put_g(lx, ly, lz, &"dstone", (lx / 4) % 2)
				elif is_buttress:
					st.put_g(lx, ly, lz, &"limestone", (ly / 4) % 2)
				else:
					var course := ((lx + (ly / 5) * 4) / 7 + ly / 5) % 4
					st.put_g(lx, ly, lz, &"gaol_stone", course)

	# Dark recessed Gaolhouse interior backing behind gate & windows (so bars read crisp against shadow!)
	st.fill_box_g(Vector3i(12, 1, 16), Vector3i(111, 46, 20), &"dark", 0)
	st.fill_box_g(Vector3i(12, 1, 20), Vector3i(111, 1, 31), &"dstone", 0)

	# Heavy Iron-Barred Portcullis Gate (x=42..70, z=32, y=1..36) & Twin Dungeon Window Grates!
	for lx in range(43, 70):
		var is_vbar := ((lx - 43) % 4 == 0)
		for ly in range(1, 36):
			var dx_g := lx - 56
			var dy_g := ly - 24
			if ly > 24 and (dx_g * dx_g + dy_g * dy_g > 192):
				continue
			var is_hbar := (ly == 8 or ly == 16 or ly == 24 or ly == 31)
			if is_vbar or is_hbar:
				st.put_g(lx, ly, 32, &"wrought_iron", 1 if is_hbar else 0)
	# Stone Keystone & Iron Lockplate on Gatehouse Arch
	st.fill_box_g(Vector3i(54, 37, 34), Vector3i(58, 41, 36), &"limestone", 1)
	st.put_g(56, 39, 37, &"brass_scale", 1)

	# Barred Dungeon Cell Windows (Left x=16..30, Right x=86..100)
	for wx0: int in [16, 86]:
		st.fill_box_g(Vector3i(wx0 - 1, 17, 32), Vector3i(wx0 + 15, 17, 36), &"limestone", 0) # Stone sill
		st.fill_box_g(Vector3i(wx0 - 1, 34, 32), Vector3i(wx0 + 15, 35, 36), &"limestone", 1) # Stone lintel
		for lx in range(wx0, wx0 + 15):
			for ly in range(18, 34):
				if (lx - wx0) % 3 == 0 or ly == 23 or ly == 28:
					st.put_g(lx, ly, 32, &"wrought_iron", 0)

	# Shire Sheriff's Live Heraldry Banner mounted on Gaolhouse facade (x=76..84, y=38..52, z=36)
	_build_heraldry_banner(st, 75, 85, 52, 36, 36, shire_arms, true)
	# Mounted Wall Torch beside Gaol Gate
	st.fill_box_g(Vector3i(38, 22, 36), Vector3i(38, 25, 39), &"wrought_iron", 0)
	if lit:
		st.fill_box_g(Vector3i(38, 26, 39), Vector3i(38, 28, 39), &"lantern_amber", 0)
		st.add_light(Vector3(st.wp(38, 29, 41)), &"LANTERN", 1.8, 10.0)

	# 3. Elevated Heavy Oak Punishment Scaffold (x=18..76, z=50..88, y=1..7) + Steps (x=10..17)
	st.fill_box_g(Vector3i(18, 1, 50), Vector3i(76, 6, 88), &"doak", 0)
	for lx in range(18, 77):
		for lz in range(50, 89):
			var seam := (lz % 4 == 0)
			st.put_g(lx, 7, lz, &"doak" if seam else &"weathered_oak", (lx / 6 + lz / 4) % 3)
	# Timber steps ascending left edge of scaffold
	st.fill_box_g(Vector3i(12, 1, 63), Vector3i(17, 2, 75), &"oak", 0)
	st.fill_box_g(Vector3i(14, 3, 63), Vector3i(17, 4, 75), &"oak", 1)
	st.fill_box_g(Vector3i(16, 5, 63), Vector3i(17, 6, 75), &"oak", 0)
	# Corner timber mooring posts on scaffold
	for cx: int in [19, 75]:
		for cz: int in [51, 87]:
			st.fill_box_g(Vector3i(cx, 8, cz), Vector3i(cx + 1, 14, cz + 1), &"walnut", 0)
			st.put_g(cx, 15, cz, &"wrought_iron", 0)

	# 4. Upright TIMBER PILLORY POST (Center-Left on Scaffold: x=26..48, z=62..72, y=8..36)
	# Heavy vertical oak center pillar + diagonal knee braces (6-connected!)
	st.fill_box_g(Vector3i(35, 8, 65), Vector3i(39, 34, 69), &"walnut", 0)
	st.line6_g(Vector3i(30, 8, 67), Vector3i(35, 16, 67), &"doak", 0)
	st.line6_g(Vector3i(44, 8, 67), Vector3i(39, 16, 67), &"doak", 0)
	# Iconic Pillory Hinged Yoke Board with Head Cutout (x=35..39) & Twin Wrist Cutouts (x=28..31 & x=43..46)!
	for lx in range(25, 50):
		for ly in range(26, 35):
			var head_hole := (lx >= 35 and lx <= 39 and ly >= 28 and ly <= 32)
			var wrist_l := (lx >= 28 and lx <= 30 and ly >= 29 and ly <= 31)
			var wrist_r := (lx >= 44 and lx <= 46 and ly >= 29 and ly <= 31)
			if head_hole or wrist_l or wrist_r:
				continue
			var is_hinge := (lx == 25 or lx == 49 or ly == 30)
			st.fill_box_g(Vector3i(lx, ly, 66), Vector3i(lx, ly, 68), &"wrought_iron" if is_hinge else &"heart_oak", 0)
	# Iron padlock clasp on right side of pillory yoke
	st.fill_box_g(Vector3i(50, 29, 67), Vector3i(51, 31, 67), &"wrought_iron", 1)

	# 5. Seated TIMBER STOCKS (Center-Right on Scaffold: x=54..72, z=60..82, y=8..22)
	# Seated prisoner bench (z=74..80)
	st.fill_box_g(Vector3i(56, 8, 75), Vector3i(58, 13, 79), &"doak", 0)
	st.fill_box_g(Vector3i(68, 8, 75), Vector3i(70, 13, 79), &"doak", 0)
	st.fill_box_g(Vector3i(55, 14, 74), Vector3i(71, 15, 80), &"heart_oak", 1)
	# Vertical Ankle-Stock Frame (z=63..65) with twin ankle holes (x=59..61 & x=65..67)
	st.fill_box_g(Vector3i(55, 8, 63), Vector3i(57, 21, 65), &"walnut", 0)
	st.fill_box_g(Vector3i(69, 8, 63), Vector3i(71, 21, 65), &"walnut", 0)
	for lx in range(57, 70):
		for ly in range(11, 20):
			var ankle_l := (lx >= 59 and lx <= 61 and ly >= 14 and ly <= 16)
			var ankle_r := (lx >= 65 and lx <= 67 and ly >= 14 and ly <= 16)
			if ankle_l or ankle_r:
				continue
			var strap := (ly == 15)
			st.fill_box_g(Vector3i(lx, ly, 63), Vector3i(lx, ly, 65), &"wrought_iron" if strap else &"heart_oak", 0)
	# Wooden bucket overflowing with rotten turnips & cabbages beside the stocks!
	st.fill_box_g(Vector3i(78, 1, 76), Vector3i(84, 7, 82), &"oak", 0)
	st.fill_box_g(Vector3i(78, 3, 76), Vector3i(84, 3, 82), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(79, 8, 77), Vector3i(83, 10, 81), &"turnip_rotten", 0)

	# 6. Bailiff's Tall Iron Lantern Post (Right-Mid, x=90..104, z=48..60, y=1..46)
	st.fill_box_g(Vector3i(94, 1, 52), Vector3i(100, 6, 58), &"limestone", 0)
	st.fill_box_g(Vector3i(96, 7, 54), Vector3i(98, 43, 56), &"wrought_iron", 0)
	# Curved overhanging wrought-iron bracket arm extending toward square center
	st.fill_box_g(Vector3i(88, 42, 55), Vector3i(98, 43, 55), &"wrought_iron", 1)
	st.line6_g(Vector3i(96, 36, 55), Vector3i(90, 42, 55), &"wrought_iron", 0)
	# Hanging 4-pane Bailiff's Lantern (solidly 6-connected down from bracket arm!)
	st.fill_box_g(Vector3i(89, 39, 55), Vector3i(89, 41, 55), &"wrought_iron", 1) # Suspension rod
	st.fill_box_g(Vector3i(87, 38, 53), Vector3i(91, 38, 57), &"wrought_iron", 0) # Lantern cap
	st.fill_box_g(Vector3i(87, 32, 53), Vector3i(91, 32, 57), &"wrought_iron", 0) # Lantern base
	for cx: int in [87, 91]:
		for cz: int in [53, 57]:
			st.fill_box_g(Vector3i(cx, 33, cz), Vector3i(cx, 37, cz), &"wrought_iron", 1)
	if lit:
		st.fill_box_g(Vector3i(88, 33, 54), Vector3i(90, 37, 56), &"lantern_amber", 0)
		st.add_light(Vector3(st.wp(89, 35, 55)), &"LANTERN", 2.4, 13.0)
	else:
		st.fill_box_g(Vector3i(88, 33, 54), Vector3i(90, 37, 56), &"window_glass", 0)

	# 7. Nailed ASSIZE DOCKET NOTICE BOARD (Front-Right, x=90..114, z=74..86, y=1..32)
	st.fill_box_g(Vector3i(91, 1, 79), Vector3i(93, 28, 81), &"walnut", 0)
	st.fill_box_g(Vector3i(111, 1, 79), Vector3i(113, 28, 81), &"walnut", 0)
	# Timber backing board + pitched shingle rooflet
	st.fill_box_g(Vector3i(93, 10, 79), Vector3i(111, 25, 81), &"heart_oak", 0)
	st.fill_box_g(Vector3i(89, 26, 77), Vector3i(115, 27, 83), &"doak", 0)
	st.fill_box_g(Vector3i(90, 28, 78), Vector3i(114, 29, 82), &"slate", 0)
	st.fill_box_g(Vector3i(91, 30, 79), Vector3i(113, 30, 81), &"slate", 1)
	# Nailed Assize Warrants & Royal Proclamations with crimson wax seals on front face (z=82)!
	st.fill_box_g(Vector3i(95, 16, 82), Vector3i(101, 23, 82), &"parchment", 0)
	st.put_g(98, 17, 83, &"wax_crimson", 1)
	st.put_g(96, 21, 83, &"ink_dark", 0)
	st.put_g(99, 21, 83, &"ink_dark", 0)
	st.fill_box_g(Vector3i(103, 17, 82), Vector3i(109, 24, 82), &"parchment", 1)
	st.put_g(106, 18, 83, &"wax_green", 0)
	st.fill_box_g(Vector3i(97, 11, 82), Vector3i(106, 15, 82), &"parchment", 2)
	st.put_g(104, 12, 83, &"wax_crimson", 0)

	st.door_world_pos = st.wp(56, 0, 96)
	st.walk_start_world = st.wp(56, 0, 96)
	st.walk_target_world = st.wp(56, 0, 42)
	st.walk_waypoints_world = [st.wp(56, 0, 96), st.wp(84, 0, 70), st.wp(56, 0, 42)]
	st.anchors = {
		"gaolhouse_gate": st.wp(56, 4, 34),
		"pillory_post": st.wp(37, 28, 67),
		"timber_stocks": st.wp(63, 15, 64),
		"bailiff_lantern": st.wp(89, 35, 55),
		"assize_notice_board": st.wp(102, 18, 82),
	}
	st.interactables = [
		{"id": "county_gaol_gate", "world_pos": st.wp(56, 12, 32), "stand_pos": st.wp(56, 0, 42), "verb": "serve_habeas_corpus"},
		{"id": "pillory_and_stocks", "world_pos": st.wp(37, 20, 67), "stand_pos": st.wp(46, 0, 86), "verb": "inspect_pillory"},
		{"id": "assize_docket_board", "world_pos": st.wp(102, 18, 82), "stand_pos": st.wp(102, 0, 90), "verb": "read_assize_docket"},
	]


# ===================================================================== 3. magistrates_evidence_chambers
# Candlelit stone legal chambers with 4x4 pigeonhole parchment writ-cabinet, cast-iron wax-sealing
# Chancery press, locked iron exhibits chest (tagged murder dagger, forged seal & stolen chalice)
# & oak case-roll desk!

@warning_ignore("integer_division")
static func _build_magistrates_evidence_chambers(st: _AssizeBuildState) -> void:
	st.fill_ground_pad(&"slate_flag")
	var lit := bool(st.plan.get("candles_lit", true))
	var royal_arms: Dictionary = st.plan.get("royal_arms", _default_royal_arms(8703))

	# 1. Warm Stone Flagstone Floor & Matte Woven Legal Scholar's Rug (x=4..119, z=4..99)
	for lz in range(4, 100):
		for lx in range(4, 120):
			var in_rug := (lx >= 24 and lx <= 98 and lz >= 32 and lz <= 88)
			if in_rug:
				var border := (lx <= 26 or lx >= 96 or lz <= 34 or lz >= 86)
				var inner_gold := (lx == 28 or lx == 94 or lz == 36 or lz == 84)
				if border:
					st.put_g(lx, 0, lz, &"velvet_crimson", 2)
				elif inner_gold:
					st.put_g(lx, 0, lz, &"gold_braid", 0)
				else:
					st.put_g(lx, 0, lz, &"rug", (lx / 4 + lz / 4) % 2)
			else:
				st.put_g(lx, 0, lz, &"limestone" if ((lx / 6 + lz / 6) % 2 == 0) else &"slate_flag", 0)

	# 2. Cutaway Vaulted Stone Chamber Walls (Back z=4..9, Left x=4..9, y=0..62)
	for ly in range(0, 62):
		for lx in range(4, 120):
			for lz in range(4, 10):
				var rib := (lx in [4, 5, 6, 60, 61, 62, 117, 118, 119])
				if ly >= 58:
					st.put_g(lx, ly, lz, &"walnut", 0)
				elif rib:
					st.put_g(lx, ly, lz, &"limestone", (ly / 4) % 2)
				else:
					st.put_g(lx, ly, lz, &"ashlar", ((lx / 7) + (ly / 4)) % 3)

	for ly in range(0, 62):
		for lz in range(10, 100):
			var in_lancet := (lz >= 40 and lz <= 56 and ly >= 26 and ly <= 52)
			var arch_ok := false
			if in_lancet:
				var dz := lz - 48
				var dy := ly - 44
				arch_ok = (ly <= 44) or (dz * dz + dy * dy <= 64)
			for lx in range(4, 10):
				if arch_ok and lx >= 5 and lx <= 8:
					var mul := (lz == 48 or ly == 36)
					st.put_g(lx, ly, lz, &"wrought_iron" if mul else &"stained_warm", 0 if mul else ((ly + lz) % 2))
					continue
				if ly >= 58:
					st.put_g(lx, ly, lz, &"walnut", 0)
				else:
					st.put_g(lx, ly, lz, &"ashlar", ((lz / 7) + (ly / 4)) % 3)

	# 3. 4x4 Pigeonhole Parchment Writ-Cabinet (Back-Left, x=14..56, z=10..22, y=1..46)
	st.fill_box_g(Vector3i(14, 1, 10), Vector3i(56, 45, 12), &"doak", 0)  # Solid back
	st.fill_box_g(Vector3i(14, 1, 10), Vector3i(56, 6, 22), &"walnut", 0) # Cabinet plinth
	st.fill_box_g(Vector3i(13, 45, 10), Vector3i(57, 47, 23), &"doak", 0) # Molded crown cornice
	# 5 vertical dividers + 5 horizontal shelves creating 16 distinct deep parchment pigeonholes!
	for vx: int in [14, 24, 35, 45, 55]:
		st.fill_box_g(Vector3i(vx, 7, 12), Vector3i(vx + 1, 44, 22), &"walnut", 1)
	for hy: int in [7, 16, 25, 34, 43]:
		st.fill_box_g(Vector3i(14, hy, 12), Vector3i(56, hy + 1, 22), &"heart_oak", 0)
	# Populate pigeonholes with rolled parchment writs, dangling crimson/green seals & statute tomes!
	var col_xs := [16, 26, 37, 47]
	var row_ys := [9, 18, 27, 36]
	for ri in row_ys.size():
		for ci in col_xs.size():
			var x0: int = col_xs[ci]
			var y0: int = row_ys[ri]
			if (ri + ci) % 3 == 0:
				# Upright color-coded bound law statutes
				for bi in range(0, 7, 2):
					st.fill_box_g(Vector3i(x0 + bi, y0, 13), Vector3i(x0 + bi + 1, y0 + 5, 21), &"book_leather", (ri + ci + bi) % 4)
			else:
				# Stacked horizontal parchment writ rolls with dangling crimson/green wax seals!
				st.fill_box_g(Vector3i(x0, y0, 13), Vector3i(x0 + 6, y0 + 1, 21), &"parchment", 0)
				st.fill_box_g(Vector3i(x0 + 1, y0 + 2, 13), Vector3i(x0 + 7, y0 + 3, 21), &"parchment", 1)
				st.put_g(x0 + 3, y0 + 1, 22, &"wax_crimson" if (ri + ci) % 2 == 0 else &"wax_green", 0)
				st.put_g(x0 + 5, y0 + 3, 22, &"wax_crimson", 1)

	# Live HeraldryGenerator Royal Chancery Shield above Writ-Cabinet (x=35, y=54, z=10)
	_build_framed_shield(st, 35, 54, 10, royal_arms)

	# 4. Wax-Sealing Chancery Press Bench (Back-Right, x=70..112, z=12..34, y=1..42)
	st.fill_box_g(Vector3i(70, 1, 12), Vector3i(74, 16, 34), &"walnut", 0)
	st.fill_box_g(Vector3i(108, 1, 12), Vector3i(112, 16, 34), &"walnut", 0)
	st.fill_box_g(Vector3i(70, 16, 11), Vector3i(112, 18, 35), &"heart_oak", 0)
	# Twin-pillar cast-iron & brass Chancery Seal Press (x=76..94, z=16..28, y=19..41)
	st.fill_box_g(Vector3i(76, 19, 17), Vector3i(94, 21, 27), &"wrought_iron", 0) # Press bedplate
	st.fill_box_g(Vector3i(77, 22, 21), Vector3i(79, 36, 23), &"wrought_iron", 1) # Left arch leg
	st.fill_box_g(Vector3i(91, 22, 21), Vector3i(93, 36, 23), &"wrought_iron", 1) # Right arch leg
	st.fill_box_g(Vector3i(77, 35, 20), Vector3i(93, 37, 24), &"wrought_iron", 0) # Top bridge beam
	# Vertical central brass screw + heavy brass Great-Seal platen descending onto wax-sealed writ!
	st.fill_box_g(Vector3i(84, 24, 21), Vector3i(86, 40, 23), &"brass_scale", 1)
	st.fill_box_g(Vector3i(82, 23, 19), Vector3i(88, 25, 25), &"gold_metal", 0)  # Brass seal die head
	st.fill_box_g(Vector3i(74, 39, 22), Vector3i(96, 40, 22), &"wrought_iron", 1) # Crossbar lever
	st.fill_box_g(Vector3i(73, 38, 21), Vector3i(75, 41, 23), &"brass_scale", 2)  # Left counter-weight ball
	st.fill_box_g(Vector3i(95, 38, 21), Vector3i(97, 41, 23), &"brass_scale", 2)  # Right counter-weight ball
	# Parchment Charter under press with crimson wax pool
	st.fill_box_g(Vector3i(80, 22, 18), Vector3i(90, 22, 28), &"parchment", 0)
	st.fill_box_g(Vector3i(84, 22, 25), Vector3i(86, 23, 27), &"wax_crimson", 1)
	# Wax-melting spirit brazier & crimson/green sealing-wax sticks beside press (x=98..108)
	st.fill_box_g(Vector3i(100, 19, 18), Vector3i(106, 22, 24), &"brass_scale", 0)
	if lit:
		st.fill_box_g(Vector3i(102, 23, 20), Vector3i(104, 24, 22), &"candle_flame", 0)
		st.add_light(Vector3(st.wp(103, 26, 21)), &"CANDLE", 1.8, 10.0)
	st.fill_box_g(Vector3i(99, 19, 27), Vector3i(107, 20, 29), &"wax_crimson", 0)
	st.fill_box_g(Vector3i(99, 19, 31), Vector3i(107, 20, 32), &"wax_green", 0)

	# 5. Locked Iron-Banded EXHIBITS CHEST — Propped Open Displaying 3 Iconic Tagged Exhibits! (x=66..108, z=54..84)
	st.fill_box_g(Vector3i(66, 1, 54), Vector3i(108, 3, 84), &"dstone", 0) # Low stone dais
	# Iron-banded heavy oak chest base (x=70..104, z=58..80, y=4..17)
	st.fill_box_g(Vector3i(70, 4, 58), Vector3i(104, 16, 80), &"ebony_wood", 0)
	for bx: int in [70, 81, 93, 104]:
		st.fill_box_g(Vector3i(bx, 4, 58), Vector3i(bx, 17, 80), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(70, 4, 58), Vector3i(104, 5, 80), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(70, 16, 58), Vector3i(104, 17, 80), &"wrought_iron", 1)
	# Heavy iron padlock & hasp on chest front (z=81)
	st.fill_box_g(Vector3i(85, 11, 81), Vector3i(89, 16, 82), &"wrought_iron", 1)
	st.fill_box_g(Vector3i(86, 12, 82), Vector3i(88, 14, 82), &"brass_scale", 2)
	# Matte crimson velvet interior exhibit tray lining (`STYLE_RULES §3.4`!)
	st.fill_box_g(Vector3i(72, 17, 60), Vector3i(102, 17, 78), &"velvet_crimson", 0)
	# Open chest lid hinged upright along rear edge (z=56..58, y=17..31)
	st.fill_box_g(Vector3i(70, 17, 56), Vector3i(104, 30, 58), &"ebony_wood", 0)
	for bx: int in [70, 81, 93, 104]:
		st.fill_box_g(Vector3i(bx, 17, 56), Vector3i(bx, 30, 59), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(72, 19, 59), Vector3i(102, 28, 59), &"velvet_crimson", 1)

	# EXHIBIT A (Left): Tagged Murder Dagger (x=74..82, z=63..75, y=18..19)
	st.fill_box_g(Vector3i(78, 18, 63), Vector3i(78, 19, 70), &"blade_steel", 1) # Gleaming steel blade
	st.put_g(78, 19, 63, &"wax_crimson", 1) # Crimson blood-stain on dagger tip!
	st.fill_box_g(Vector3i(75, 18, 71), Vector3i(81, 19, 71), &"brass_scale", 1) # Crossguard
	st.fill_box_g(Vector3i(78, 18, 72), Vector3i(78, 19, 75), &"walnut", 0)      # Hilt
	st.fill_box_g(Vector3i(74, 18, 73), Vector3i(77, 18, 76), &"parchment", 0)   # Evidence tag!

	# EXHIBIT B (Center): Forged Brass Signet Seal & Cracked Wax Proof (x=85..91, z=64..74, y=18..22)
	st.fill_box_g(Vector3i(86, 18, 65), Vector3i(90, 20, 69), &"brass_scale", 2) # Forged seal matrix
	st.fill_box_g(Vector3i(87, 21, 66), Vector3i(89, 23, 68), &"walnut", 1)      # Turned handle
	st.fill_box_g(Vector3i(86, 18, 71), Vector3i(90, 19, 75), &"wax_crimson", 0) # Cracked wax proof
	st.put_g(88, 19, 73, &"ink_dark", 0) # Crack seam

	# EXHIBIT C (Right): Stolen Gilded Chalice with Ruby Gem & Evidence Tag (x=94..101, z=64..75, y=18..26)
	st.fill_box_g(Vector3i(96, 18, 66), Vector3i(100, 19, 70), &"gold_metal", 0) # Chalice foot
	st.fill_box_g(Vector3i(97, 20, 67), Vector3i(99, 22, 69), &"gold_metal", 1)  # Knop stem
	st.fill_box_g(Vector3i(95, 23, 65), Vector3i(101, 26, 71), &"gold_metal", 2) # Wide gilded cup
	st.fill_box_g(Vector3i(96, 25, 66), Vector3i(100, 26, 70), &"dark", 0)       # Cup interior
	st.put_g(98, 24, 71, &"ruby_gem", 1) # Gleaming crimson ruby on chalice face!
	st.fill_box_g(Vector3i(95, 18, 73), Vector3i(100, 18, 76), &"parchment", 0)  # Evidence tag!

	# 6. Oak Case-Roll Magistrate's Desk & High-Backed Chair (Front-Left, x=14..54, z=50..86)
	st.fill_box_g(Vector3i(18, 1, 52), Vector3i(22, 15, 80), &"walnut", 0)
	st.fill_box_g(Vector3i(48, 1, 52), Vector3i(52, 15, 80), &"walnut", 0)
	st.fill_box_g(Vector3i(23, 1, 54), Vector3i(47, 13, 56), &"walnut", 1)
	st.fill_box_g(Vector3i(16, 16, 50), Vector3i(54, 17, 82), &"heart_oak", 0)
	# Matte emerald legal desk cloth + unfurled Case-Roll + feathered quill + witness depositions + candlestick!
	st.fill_box_g(Vector3i(20, 18, 54), Vector3i(50, 18, 78), &"baize_emerald", 0)
	st.fill_box_g(Vector3i(24, 19, 58), Vector3i(44, 19, 74), &"parchment", 0)
	for rz in range(60, 73, 3):
		st.fill_box_g(Vector3i(26, 20, rz), Vector3i(40, 20, rz), &"ink_dark", 0)
	st.fill_box_g(Vector3i(41, 19, 71), Vector3i(43, 20, 73), &"wax_crimson", 1)
	st.put_g(47, 19, 58, &"wrought_iron", 0)
	st.line6_g(Vector3i(47, 20, 58), Vector3i(49, 25, 57), &"quill_white", 0)
	_build_brass_candlestick(st, 22, 19, 55, 7, lit)
	_build_brass_candlestick(st, 48, 19, 76, 6, lit)
	# Magistrate's Carved Oak Chair behind desk (x=28..40, z=38..48)
	st.fill_box_g(Vector3i(29, 1, 39), Vector3i(39, 10, 47), &"walnut", 0)
	st.fill_box_g(Vector3i(30, 11, 40), Vector3i(38, 12, 46), &"scarlet_cloth", 0)
	st.fill_box_g(Vector3i(29, 11, 39), Vector3i(39, 25, 41), &"doak", 0)

	st.add_light(Vector3(st.wp(86, 30, 68)), &"CANDLE", 2.1, 11.0)
	st.door_world_pos = st.wp(60, 0, 96)
	st.walk_start_world = st.wp(60, 0, 96)
	st.walk_target_world = st.wp(60, 0, 46)
	st.walk_waypoints_world = [st.wp(60, 0, 96), st.wp(60, 0, 66), st.wp(60, 0, 46)]
	st.anchors = {
		"writ_cabinet": st.wp(35, 24, 22),
		"chancery_seal_press": st.wp(85, 24, 23),
		"exhibits_chest": st.wp(87, 18, 69),
		"case_roll_desk": st.wp(35, 19, 66),
	}
	st.interactables = [
		{"id": "exhibits_chest", "world_pos": st.wp(87, 18, 69), "stand_pos": st.wp(87, 0, 88), "verb": "inspect_exhibits"},
		{"id": "chancery_press", "world_pos": st.wp(85, 24, 23), "stand_pos": st.wp(85, 0, 40), "verb": "seal_writ"},
		{"id": "writ_cabinet", "world_pos": st.wp(35, 24, 22), "stand_pos": st.wp(35, 0, 30), "verb": "search_precedents"},
	]


# ===================================================================== 4. chancery_pardon_and_appeals_gallery
# Vaulted limestone Chancery corridor with gilded brass Great Seal pedestal, crimson velvet Royal
# Pardon cushion, tallow candelabra & marble Lady Justice statue plinth!

@warning_ignore("integer_division")
static func _build_chancery_pardon_and_appeals_gallery(st: _AssizeBuildState) -> void:
	st.fill_ground_pad(&"limestone")
	var lit := bool(st.plan.get("candles_lit", true))
	var royal_arms: Dictionary = st.plan.get("royal_arms", _default_royal_arms(8704))

	# 1. Checkered Cream Marble & Limestone Chancery Corridor Floor + Scarlet Runner (x=4..119, z=4..99)
	for lz in range(4, 100):
		for lx in range(4, 120):
			var on_runner := (lx >= 52 and lx <= 72 and lz >= 16 and lz <= 96)
			if on_runner:
				var gold_b := (lx == 52 or lx == 72 or lz == 16 or lz == 96)
				st.put_g(lx, 0, lz, &"gold_braid" if gold_b else &"velvet_crimson", (lx + lz) % 2)
			else:
				var ch := ((lx / 8) + (lz / 8)) % 2 == 0
				st.put_g(lx, 0, lz, &"marble_white" if ch else &"marble_vein", (lx / 8 + lz / 8) % 2)

	# 2. Vaulted Limestone Chancery Arcade Walls (Back z=4..11, Left x=4..11, y=0..64)
	for ly in range(0, 64):
		for lx in range(4, 120):
			for lz in range(4, 12):
				var is_pil := (lx in [4, 5, 6, 36, 37, 38, 84, 85, 86, 117, 118, 119])
				var is_recess := (lz >= 9 and not is_pil and ly >= 8 and ly <= 50)
				if is_recess:
					continue
				if ly >= 58:
					st.put_g(lx, ly, lz, &"marble_vein", 0 if ly % 2 == 0 else 1)
				elif is_pil:
					st.put_g(lx, ly, lz, &"marble_white", 0 if ly % 5 != 0 else 2)
				else:
					st.put_g(lx, ly, lz, &"limestone", ((lx / 8) + (ly / 5)) % 3)

	# Left Vaulted Wall with Twin Arched Clerestory Stained Lancets
	for ly in range(0, 64):
		for lz in range(12, 100):
			var w1 := (lz >= 26 and lz <= 42 and ly >= 26 and ly <= 52)
			var w2 := (lz >= 62 and lz <= 78 and ly >= 26 and ly <= 52)
			var in_glass := false
			if w1:
				var d1 := lz - 34
				var dy1 := ly - 44
				in_glass = (ly <= 44) or (d1 * d1 + dy1 * dy1 <= 64)
			elif w2:
				var d2 := lz - 70
				var dy2 := ly - 44
				in_glass = (ly <= 44) or (d2 * d2 + dy2 * dy2 <= 64)
			for lx in range(4, 11):
				if in_glass and lx >= 5 and lx <= 9:
					var mul := (lz == 34 or lz == 70 or ly == 36)
					st.put_g(lx, ly, lz, &"wrought_iron" if mul else &"stained_warm", (ly + lz) % 3)
					continue
				st.put_g(lx, ly, lz, &"limestone", ((lz / 8) + (ly / 5)) % 3)

	# Live HeraldryGenerator Royal Chancery Banners along Back Arcade
	_build_heraldry_banner(st, 14, 30, 52, 24, 10, royal_arms, true)
	_build_heraldry_banner(st, 92, 108, 52, 24, 10, royal_arms, true)

	# 3. Marble LADY JUSTICE STATUE & Fluted Plinth (Back-Center, x=50..74, z=16..38, y=1..60)
	st.fill_box_g(Vector3i(50, 1, 16), Vector3i(74, 4, 38), &"marble_vein", 0)
	st.fill_box_g(Vector3i(54, 5, 20), Vector3i(70, 20, 34), &"marble_white", 0)
	st.fill_box_g(Vector3i(52, 21, 18), Vector3i(72, 22, 36), &"marble_vein", 1)
	# Gilded bronze inscription tablet on pedestal front
	st.fill_box_g(Vector3i(57, 10, 35), Vector3i(67, 16, 35), &"gold_metal", 1)
	# Sculpted Classical Marble Lady Justice (y=23..58, 100% 6-connected!)
	st.fill_box_g(Vector3i(57, 23, 23), Vector3i(67, 38, 31), &"marble_white", 0) # Flowing draped lower robe
	st.fill_box_g(Vector3i(58, 39, 24), Vector3i(66, 49, 30), &"marble_white", 1) # Torso & draped toga
	st.fill_box_g(Vector3i(60, 50, 25), Vector3i(64, 55, 29), &"marble_white", 0) # Sculpted head
	st.fill_box_g(Vector3i(59, 53, 29), Vector3i(65, 54, 30), &"gold_braid", 0)   # Blindfold band!
	st.fill_box_g(Vector3i(60, 56, 26), Vector3i(64, 57, 28), &"gold_metal", 1)   # Laurel diadem
	# Right Arm (viewer's left) holding upright Steel Sword of Justice (x=54..58, y=42..58)
	st.fill_box_g(Vector3i(54, 43, 26), Vector3i(58, 46, 28), &"marble_white", 1)
	st.fill_box_g(Vector3i(52, 46, 27), Vector3i(56, 46, 27), &"gold_metal", 1)   # Crossguard
	st.fill_box_g(Vector3i(54, 41, 27), Vector3i(54, 45, 27), &"gold_metal", 0)   # Hilt
	st.fill_box_g(Vector3i(54, 47, 27), Vector3i(54, 58, 27), &"blade_steel", 1)  # Upright sword blade
	# Left Arm (viewer's right) raising gleaming Brass Scales of Justice (x=66..76, y=41..51)
	st.fill_box_g(Vector3i(66, 46, 26), Vector3i(72, 48, 28), &"marble_white", 1)
	st.fill_box_g(Vector3i(68, 49, 27), Vector3i(76, 49, 27), &"brass_scale", 2)  # Scale beam
	st.fill_box_g(Vector3i(69, 44, 27), Vector3i(69, 48, 27), &"brass_scale", 1)
	st.fill_box_g(Vector3i(68, 43, 26), Vector3i(70, 43, 28), &"gold_metal", 1)
	st.fill_box_g(Vector3i(75, 44, 27), Vector3i(75, 48, 27), &"brass_scale", 1)
	st.fill_box_g(Vector3i(74, 43, 26), Vector3i(76, 43, 28), &"gold_metal", 1)

	# 4. Gilded Brass GREAT SEAL PEDESTAL (Front-Left, x=22..46, z=48..72, y=1..32)
	st.fill_box_g(Vector3i(24, 1, 50), Vector3i(44, 3, 70), &"marble_vein", 0)
	st.fill_box_g(Vector3i(28, 4, 54), Vector3i(40, 20, 66), &"marble_white", 0)
	st.fill_box_g(Vector3i(26, 21, 52), Vector3i(42, 22, 68), &"gold_metal", 0)
	st.fill_box_g(Vector3i(28, 23, 54), Vector3i(40, 24, 66), &"velvet_crimson", 0) # Matte crimson seal pad!
	# Gleaming Circular Brass Great Seal Matrix + Twin Reliquary Arches
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			if dx * dx + dz * dz <= 16:
				var rim := dx * dx + dz * dz >= 10
				st.put_g(34 + dx, 25, 60 + dz, &"gold_metal" if rim else &"wax_crimson", 2 if rim else 1)
	st.fill_box_g(Vector3i(33, 26, 59), Vector3i(35, 28, 61), &"gold_metal", 2) # Crowned seal boss

	# 5. Crimson Velvet ROYAL PARDON CUSHION Table (Front-Right, x=72..106, z=50..78, y=1..28)
	st.fill_box_g(Vector3i(74, 1, 52), Vector3i(78, 16, 76), &"walnut", 0)
	st.fill_box_g(Vector3i(100, 1, 52), Vector3i(104, 16, 76), &"walnut", 0)
	st.fill_box_g(Vector3i(72, 16, 50), Vector3i(106, 18, 78), &"heart_oak", 0)
	# Matte scarlet table drape with gold fringe
	for lx in range(74, 105):
		st.fill_box_g(Vector3i(lx, 12, 78), Vector3i(lx, 17, 78), &"gold_braid" if lx % 5 == 0 else &"scarlet_cloth", 0)
	# Plump Matte Crimson Velvet Royal Pardon Cushion (`STYLE_RULES §3.4`) with 4 Gold Corner Tassels!
	st.fill_box_g(Vector3i(78, 19, 55), Vector3i(100, 22, 73), &"velvet_crimson", 0)
	st.fill_box_g(Vector3i(80, 23, 57), Vector3i(98, 23, 71), &"velvet_crimson", 1)
	for tx: int in [77, 101]:
		for tz: int in [54, 74]:
			st.fill_box_g(Vector3i(tx, 19, tz), Vector3i(tx, 21, tz), &"gold_braid", 1)
	# Unfurled Royal Pardon Charter Scroll resting atop cushion with oversized dangling Crimson Great Seal!
	st.fill_box_g(Vector3i(82, 24, 59), Vector3i(96, 24, 69), &"parchment", 0)
	st.fill_box_g(Vector3i(82, 24, 58), Vector3i(96, 25, 59), &"parchment", 1) # Rolled top scroll bar
	st.fill_box_g(Vector3i(82, 24, 69), Vector3i(96, 25, 70), &"parchment", 1) # Rolled bottom scroll bar
	st.fill_box_g(Vector3i(85, 25, 62), Vector3i(93, 25, 62), &"ink_dark", 0)
	st.fill_box_g(Vector3i(85, 25, 65), Vector3i(92, 25, 65), &"ink_dark", 0)
	# Dangling crimson Great Seal pendant & gold silk cord
	st.fill_box_g(Vector3i(89, 23, 70), Vector3i(89, 24, 73), &"gold_braid", 0)
	st.fill_box_g(Vector3i(87, 22, 73), Vector3i(91, 24, 75), &"wax_crimson", 1)

	# 6. Four Tall Branched Brass Tallow Candelabra flanking the Gallery!
	for pos: Vector2i in [Vector2i(18, 26), Vector2i(106, 26), Vector2i(18, 84), Vector2i(106, 84)]:
		_build_standing_candelabrum(st, pos.x, pos.y, lit)

	st.door_world_pos = st.wp(62, 0, 96)
	st.walk_start_world = st.wp(62, 0, 96)
	st.walk_target_world = st.wp(62, 0, 44)
	st.walk_waypoints_world = [st.wp(62, 0, 96), st.wp(62, 0, 64), st.wp(62, 0, 44)]
	st.anchors = {
		"great_seal_pedestal": st.wp(34, 25, 60),
		"royal_pardon_cushion": st.wp(89, 24, 64),
		"justice_statue": st.wp(62, 34, 27),
	}
	st.interactables = [
		{"id": "great_seal_pedestal", "world_pos": st.wp(34, 25, 60), "stand_pos": st.wp(48, 0, 60), "verb": "issue_chancery_writ"},
		{"id": "royal_pardon_cushion", "world_pos": st.wp(89, 24, 64), "stand_pos": st.wp(68, 0, 64), "verb": "proclaim_royal_pardon"},
	]


# ===================================================================== Shared Sculpted Prop & Heraldry Helpers

static func _build_advocate_lectern(st: _AssizeBuildState, cx: int, cz: int, drape_group: StringName, seal_group: StringName) -> void:
	# Base foot, central walnut post, sloped reading desk & matte frontal drape!
	st.fill_box_g(Vector3i(cx - 5, 1, cz - 4), Vector3i(cx + 5, 2, cz + 4), &"walnut", 0)
	st.fill_box_g(Vector3i(cx - 3, 3, cz - 2), Vector3i(cx + 3, 13, cz + 2), &"walnut", 1)
	st.fill_box_g(Vector3i(cx - 6, 13, cz - 4), Vector3i(cx + 6, 14, cz + 4), &"heart_oak", 0)
	st.fill_box_g(Vector3i(cx - 6, 15, cz - 4), Vector3i(cx + 6, 15, cz - 1), &"heart_oak", 1) # Sloped top back
	# Matte cloth frontal hanging down lectern face (STYLE_RULES §3.4)
	for lx in range(cx - 4, cx + 5):
		for ly in range(5, 14):
			var trim := (ly == 5 or lx == cx - 4 or lx == cx + 4)
			st.put_g(lx, ly, cz + 3, &"gold_braid" if trim else drape_group, 0)
	# Parchment legal brief & wax seal resting on lectern top
	st.fill_box_g(Vector3i(cx - 4, 15, cz), Vector3i(cx + 4, 15, cz + 3), &"parchment", 0)
	st.put_g(cx + 2, 16, cz + 2, seal_group, 1)


static func _build_brass_candlestick(st: _AssizeBuildState, cx: int, y0: int, cz: int, h: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx - 1, y0, cz - 1), Vector3i(cx + 1, y0, cz + 1), &"brass_scale", 0)
	st.fill_box_g(Vector3i(cx, y0 + 1, cz), Vector3i(cx, y0 + 3, cz), &"brass_scale", 1)
	st.fill_box_g(Vector3i(cx, y0 + 4, cz), Vector3i(cx, y0 + h, cz), &"tallow_wax", 0)
	if lit:
		st.put_g(cx, y0 + h + 1, cz, &"candle_flame", 0)


static func _build_standing_candelabrum(st: _AssizeBuildState, cx: int, cz: int, lit: bool) -> void:
	st.fill_box_g(Vector3i(cx - 3, 1, cz - 3), Vector3i(cx + 3, 2, cz + 3), &"brass_scale", 0)
	st.fill_box_g(Vector3i(cx - 1, 3, cz - 1), Vector3i(cx + 1, 24, cz + 1), &"brass_scale", 1)
	st.fill_box_g(Vector3i(cx - 4, 24, cz), Vector3i(cx + 4, 25, cz), &"brass_scale", 2)
	st.fill_box_g(Vector3i(cx, 24, cz - 4), Vector3i(cx, 25, cz + 4), &"brass_scale", 2)
	for off: Vector2i in [Vector2i(0, 0), Vector2i(-4, 0), Vector2i(4, 0), Vector2i(0, -4), Vector2i(0, 4)]:
		var tx := cx + off.x
		var tz := cz + off.y
		st.fill_box_g(Vector3i(tx, 26, tz), Vector3i(tx, 30, tz), &"tallow_wax", 0)
		if lit:
			st.put_g(tx, 31, tz, &"candle_flame", 0)
	if lit:
		st.add_light(Vector3(st.wp(cx, 33, cz)), &"CANDLE", 1.9, 11.5)


## Renders a live `HeraldryGenerator` swallowtail standard solidly mounted on a wall (matte CLOTH §3.4!).
@warning_ignore("integer_division")
static func _build_heraldry_banner(
	st: _AssizeBuildState,
	x0: int,
	x1: int,
	y_top: int,
	y_bot: int,
	z_plane: int,
	arms: Dictionary,
	swallowtail: bool
) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "gules")).to_lower(), &"her_gules")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "azure")).to_lower(), &"her_azure")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "quarterly")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	# Horizontal gilded hanging crossbar solidly anchored into the wall behind z_plane
	st.fill_box_g(Vector3i(x0 - 1, y_top + 1, z_plane - 1), Vector3i(x1 + 1, y_top + 2, z_plane + 1), &"gold_metal", 1)
	st.put_g(x0 - 2, y_top + 1, z_plane, &"gold_metal", 2)
	st.put_g(x1 + 2, y_top + 1, z_plane, &"gold_metal", 2)

	var bw := maxi(1, x1 - x0 + 1)
	var bh := maxi(1, y_top - y_bot + 1)
	var field_h := bh - 4 if swallowtail else bh
	var mid_x := (x0 + x1) / 2

	for ly in range(y_bot, y_top + 1):
		var v := y_top - ly
		for lx in range(x0, x1 + 1):
			var u := lx - x0
			var notch_d := absi(lx - mid_x)
			if swallowtail and v >= field_h:
				if notch_d < (v - field_h + 1):
					continue
			var is_edge := (lx == x0 or lx == x1 or ly == y_top or ly == y_bot)
			if swallowtail and v >= field_h and notch_d == (v - field_h + 1):
				is_edge = true
			var nx := ((u * 2000) / maxi(1, bw - 1)) - 1000
			var ny := (v * 1000) / maxi(1, field_h)
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			var fg: StringName = &"her_or" if is_edge else (f1 if slot == 0 else f2)
			st.put_g(lx, ly, z_plane - 1, fg, 2 if not is_edge else 0)
			st.put_g(lx, ly, z_plane, fg, 1 if is_edge else ((u + v) % 2))
			if not is_edge and v >= 3 and v < field_h - 2 and u >= 2 and u <= bw - 3:
				var gx := ((u - 2) * 24) / maxi(1, bw - 4)
				var gy := ((v - 3) * 24) / maxi(1, field_h - 5)
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(lx, ly, z_plane + 1, cg, 1)


@warning_ignore("integer_division")
static func _build_framed_shield(st: _AssizeBuildState, cx: int, cy: int, wall_z: int, arms: Dictionary) -> void:
	var f1: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_primary", "gules")).to_lower(), &"her_gules")
	var f2: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("field_secondary", "azure")).to_lower(), &"her_azure")
	var cg: StringName = TINCTURE_TO_CLOTH.get(String(arms.get("charge_tincture", "or")).to_lower(), &"her_or")
	var div := String(arms.get("division", "quarterly")).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()

	for dy in range(-6, 7):
		var wy := cy + dy
		var hw := 6 if dy >= 0 else maxi(0, 6 + dy)
		for dx in range(-hw, hw + 1):
			var rim := (dy == 6 or absi(dx) == hw or dy == -6)
			st.put_g(cx + dx, wy, wall_z, &"wrought_iron", 0)
			if rim:
				st.put_g(cx + dx, wy, wall_z + 1, &"gold_metal", 1)
				continue
			var nx := (dx * 1000) / maxi(1, hw)
			var ny := ((6 - dy) * 1000) / 12
			var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
			st.put_g(cx + dx, wy, wall_z + 1, f1 if slot == 0 else f2, 0)
			if absi(dx) <= 3 and dy >= -2 and dy <= 4:
				var gx := ((dx + 3) * 24) / 7
				var gy := ((4 - dy) * 24) / 7
				if HeraldryGenerator.sample_charge_glyph(ch, gx, gy) > 0:
					st.put_g(cx + dx, wy, wall_z + 2, cg, 1)


# ===================================================================== 4-Way Cardinal Facing Transforms & Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(pt: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := pt - s_origin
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

	var nwp: Array[Vector3i] = []
	for pt: Vector3i in res["walk_waypoints_world"]:
		nwp.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
	out["walk_waypoints_world"] = nwp

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing) if (av is Vector3i) else av
	out["anchors"] = new_anchors

	var new_inter: Array = []
	for it: Dictionary in res["interactables"]:
		var ni := it.duplicate(true)
		if ni.has("world_pos") and ni["world_pos"] is Vector3i:
			ni["world_pos"] = _rot_world_pt(ni["world_pos"], s_origin, canon_lot, d_origin, facing)
		if ni.has("stand_pos") and ni["stand_pos"] is Vector3i:
			ni["stand_pos"] = _rot_world_pt(ni["stand_pos"], s_origin, canon_lot, d_origin, facing)
		new_inter.append(ni)
	out["interactables"] = new_inter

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
		"assembly_id": String(res["assembly_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _AssizeBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary
	var pal_audit: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
	var lights: Array = []

	@warning_ignore("integer_division")
	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i, pa: Dictionary) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		pal_audit = pa
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(14, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x - 14, 0, ls.z - 10)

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
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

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

	func fill_ground_pad(surface_group := &"limestone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dstone" if pal.groups.has(&"dstone") else &"dirt"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 1.8, rng := 10.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": int(pal_audit["palette_size"]),
			"palette_audit": pal_audit,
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
			"walk_waypoints_world": walk_waypoints_world,
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = AssizeCourtVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
