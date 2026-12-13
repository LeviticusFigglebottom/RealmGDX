class_name SettlementSignage
extends RefCounted
## M12 Biome- & Culture-Styled Settlement Signage (`docs/GAPS.md` G-64, `docs/STRUCTURES.md` §14).
## Builds deterministic, zero-floater voxel signage & readable metadata bound cleanly to live
## C++ `Chronicle` settlement & shop names and `DataRoot` heraldry/culture tables:
##   - `shopfront_hanging_sign`   — timber pier, wrought-iron scroll bracket, chains & trade-emblem board
##   - `crossroads_fingerpost`    — stone cairn, tall chamfered post & 4 pointed directional arrow blades
##   - `milestone_obelisk`        — stepped plinth, biome masonry tapered obelisk & chiseled distance band
##   - `tavern_heraldic_signboard`— hooded timber gantry, lantern & voxel heraldic shield from heraldry.json
##
## Guarantees:
##   - 0 floating voxels (every chain link, signboard, blade & emblem 6-connected to grounded base)
##   - 0 lot overflow, 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`)
##   - 100% deterministic via `RealmRng` & `DataRoot`, ZERO player singletons

const ALL_TYPES: Array[StringName] = [
	&"shopfront_hanging_sign",
	&"crossroads_fingerpost",
	&"milestone_obelisk",
	&"tavern_heraldic_signboard",
]

const LOT_SIZES := {
	&"shopfront_hanging_sign":    Vector3i(48, 60, 40),
	&"crossroads_fingerpost":     Vector3i(52, 68, 52),
	&"milestone_obelisk":         Vector3i(40, 56, 40),
	&"tavern_heraldic_signboard": Vector3i(56, 68, 44),
}

const SHOP_KINDS: Array[StringName] = [&"smithy", &"bakery", &"alchemist", &"granary", &"trader"]

const TAVERN_ADJECTIVES: Array[String] = [
	"Golden", "Red", "Silver", "Crooked", "Weary", "Merry", "Iron", "Green", "Old", "Amber",
]

const GROUND_PAD_DEPTH := 8

## Compact 5x5 voxel pixel-art icons for shop & heraldic emblems (1 = foreground emblem, 0 = board field).
const GLYPH_5X5 := {
	&"smithy": [
		"11111",
		"01110",
		"00100",
		"01110",
		"11111",
	],
	&"bakery": [
		"01110",
		"11011",
		"11111",
		"11111",
		"01110",
	],
	&"alchemist": [
		"00100",
		"00100",
		"01110",
		"11011",
		"11111",
	],
	&"granary": [
		"00100",
		"01110",
		"10101",
		"01110",
		"00100",
	],
	&"trader": [
		"11111",
		"00100",
		"10101",
		"11111",
		"00100",
	],
	&"sun": [
		"10101",
		"01110",
		"11111",
		"01110",
		"10101",
	],
	&"stag": [
		"10001",
		"11011",
		"01110",
		"00100",
		"01010",
	],
	&"lion": [
		"11111",
		"10101",
		"11111",
		"01110",
		"10101",
	],
	&"hammer": [
		"11111",
		"11111",
		"00100",
		"00100",
		"00100",
	],
	&"sword": [
		"00100",
		"00100",
		"00100",
		"11111",
		"00100",
	],
	&"oak": [
		"01110",
		"11111",
		"11111",
		"00100",
		"01110",
	],
	&"ship": [
		"00100",
		"01110",
		"00100",
		"11111",
		"01110",
	],
}

## Roman numeral 5x5 stamps for milestone distances (1..10 miles).
const ROMAN_5X5 := {
	1: ["01110", "00100", "00100", "00100", "01110"],
	2: ["11011", "01010", "01010", "01010", "11011"],
	3: ["10101", "10101", "10101", "10101", "10101"],
	4: ["10101", "10101", "10101", "10010", "10010"],
	5: ["10001", "10001", "01010", "01010", "00100"],
}


static func canonical_type(raw_type: Variant) -> StringName:
	var s := str(raw_type).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_TYPES:
		return sn
	if s.contains("finger") or s.contains("cross"):
		return &"crossroads_fingerpost"
	if s.contains("mile") or s.contains("obelisk"):
		return &"milestone_obelisk"
	if s.contains("tavern") or s.contains("herald"):
		return &"tavern_heraldic_signboard"
	return &"shopfront_hanging_sign"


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


static func _load_heraldry_charges() -> Array[String]:
	var out: Array[String] = []
	var j: Variant = DataRoot.load_json("themes/fantasy/structures/heraldry.json")
	if j is Dictionary and (j as Dictionary).has("charges"):
		var ch: Dictionary = (j as Dictionary)["charges"]
		var ckeys := ch.keys()
		ckeys.sort()
		for ck: Variant in ckeys:
			var arr: Variant = ch[ck]
			if arr is Array:
				for item: Variant in (arr as Array):
					out.append(String(item))
	if out.is_empty():
		out = ["stag", "lion", "sun", "oak", "hammer", "sword", "ship"]
	return out


## Binds signage directly to live C++ Chronicle settlement names & neighbor distances!
static func bind_from_chronicle(
	chronicle: Object,
	settlement_id: int,
	sign_type: StringName,
	ctx: Dictionary = {}
) -> Dictionary:
	var home_name := "Ashby"
	var neighbors: Array[Dictionary] = []
	var home_pos := Vector2.ZERO
	var found_home := false
	var all_setts: Array = []
	if chronicle != null and chronicle.has_method(&"get_settlements"):
		all_setts = chronicle.call(&"get_settlements")
		for s_v: Variant in all_setts:
			if s_v is Dictionary and int((s_v as Dictionary).get("id", -1)) == settlement_id:
				var sd: Dictionary = s_v
				home_name = String(sd.get("name", home_name))
				home_pos = Vector2(float(sd.get("x", 0)), float(sd.get("y", sd.get("z", 0))))
				found_home = true
				break
		if not found_home and not all_setts.is_empty() and all_setts[0] is Dictionary:
			var s0: Dictionary = all_setts[0]
			settlement_id = int(s0.get("id", settlement_id))
			home_name = String(s0.get("name", home_name))
			home_pos = Vector2(float(s0.get("x", 0)), float(s0.get("y", s0.get("z", 0))))

		var cands: Array[Dictionary] = []
		for s_v: Variant in all_setts:
			if not (s_v is Dictionary):
				continue
			var sd: Dictionary = s_v
			var sid := int(sd.get("id", -1))
			if sid == settlement_id:
				continue
			var sp := Vector2(float(sd.get("x", 0)), float(sd.get("y", sd.get("z", 0))))
			var dist_cells := home_pos.distance_to(sp)
			var miles := clampi(int(round(maxf(1.0, dist_cells * 0.25))), 1, 24)
			cands.append({
				"id": sid,
				"name": String(sd.get("name", "Waystone")),
				"dx": sp.x - home_pos.x,
				"dz": sp.y - home_pos.y,
				"distance_mi": miles,
			})
		cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["distance_mi"]) != int(b["distance_mi"]):
				return int(a["distance_mi"]) < int(b["distance_mi"])
			return int(a["id"]) < int(b["id"])
		)
		var card_dirs: Array[String] = ["N", "E", "S", "W"]
		for i in mini(4, cands.size()):
			var c: Dictionary = cands[i]
			var d_lbl := card_dirs[i]
			if absf(float(c["dx"])) >= absf(float(c["dz"])) and absf(float(c["dx"])) > 0.01:
				d_lbl = "E" if float(c["dx"]) > 0.0 else "W"
			elif absf(float(c["dz"])) > 0.01:
				d_lbl = "S" if float(c["dz"]) > 0.0 else "N"
			neighbors.append({
				"dir": d_lbl,
				"target_settlement": String(c["name"]),
				"distance_mi": int(c["distance_mi"]),
				"label": "%s — %d mi (%s)" % [String(c["name"]), int(c["distance_mi"]), d_lbl],
			})

	var spec := {
		"id": settlement_id,
		"type": sign_type,
		"settlement_name": home_name,
		"neighbors": neighbors,
	}
	for k: Variant in ctx.keys():
		if not spec.has(k):
			spec[k] = ctx[k]
	return plan_for(spec, ctx)


## Deterministic planner generating readable sign text, heraldic charge & biome/culture styling.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var stype := canonical_type(spec.get("type", ctx.get("type", &"shopfront_hanging_sign")))
	var raw_biome: Variant = ctx.get("biome", spec.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", spec.get("culture", null))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture_ovr, data_dir)

	var p_seed := int(spec.get("seed", ctx.get("seed", 1203)))
	var ent_id := int(spec.get("id", 1))
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var settlement_name := String(spec.get("settlement_name", "Ashby")).strip_edges()
	if settlement_name.is_empty():
		settlement_name = "Ashby"

	var charges := _load_heraldry_charges()
	var charge_idx := RealmRng.draw_int_range(p_seed, ent_id, RealmRng.STREAM_CNT_SETTLEMENT_IDENTITY, 31, 0, 0, charges.size() - 1)
	var charge := String(spec.get("charge", charges[charge_idx]))
	var adj_idx := RealmRng.draw_int_range(p_seed, ent_id, RealmRng.STREAM_CNT_TEXT, 32, 0, 0, TAVERN_ADJECTIVES.size() - 1)
	var adj: String = TAVERN_ADJECTIVES[adj_idx]

	var shop_kind_raw := StringName(String(spec.get("shop_kind", "")).strip_edges().to_lower())
	var shop_kind: StringName = shop_kind_raw
	if not (shop_kind in SHOP_KINDS):
		var sk_idx := RealmRng.draw_int_range(p_seed, ent_id, RealmRng.STREAM_CNT_BUILDING_PLAN, 33, 0, 0, SHOP_KINDS.size() - 1)
		shop_kind = SHOP_KINDS[sk_idx]

	var distance_mi := clampi(int(spec.get("distance_mi", RealmRng.draw_int_range(p_seed, ent_id, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 34, 0, 1, 5))), 1, 24)

	var raw_neighbors: Variant = spec.get("neighbors", [])
	var directions: Array[Dictionary] = []
	if raw_neighbors is Array and not (raw_neighbors as Array).is_empty():
		for n_v: Variant in (raw_neighbors as Array):
			if n_v is Dictionary:
				directions.append((n_v as Dictionary).duplicate(true))
	if directions.is_empty():
		var fallback_names := ["Brookend", "Harrowmere", "Oakhaven", "Redford"]
		var fallback_dirs := ["N", "E", "S", "W"]
		for i in 4:
			var dmi := clampi(1 + ((ent_id + i * 2) % 5), 1, 5)
			directions.append({
				"dir": fallback_dirs[i],
				"target_settlement": fallback_names[i],
				"distance_mi": dmi,
				"label": "%s — %d mi (%s)" % [fallback_names[i], dmi, fallback_dirs[i]],
			})

	var display_title := ""
	var sign_lines: Array[String] = []
	var emblem_key := &"smithy"
	match stype:
		&"shopfront_hanging_sign":
			var shop_nouns := {
				&"smithy": "Forge & Anvil",
				&"bakery": "Hearth & Loaf",
				&"alchemist": "Alembic & Vial",
				&"granary": "Sheaf & Measure",
				&"trader": "Scales & Sundries",
			}
			display_title = String(spec.get("shop_name", "%s %s" % [settlement_name, String(shop_nouns.get(shop_kind, "Goods"))]))
			sign_lines = [display_title, String(shop_kind).capitalize()]
			emblem_key = shop_kind
		&"crossroads_fingerpost":
			display_title = "%s Crossroads" % settlement_name
			for d: Dictionary in directions:
				sign_lines.append(String(d.get("label", "")))
			emblem_key = &"trader"
		&"milestone_obelisk":
			display_title = "%s — %d mi" % [settlement_name, distance_mi]
			sign_lines = [settlement_name, "%d MILES" % distance_mi]
			emblem_key = &"oak"
		&"tavern_heraldic_signboard":
			var cap_charge := charge.capitalize()
			display_title = String(spec.get("tavern_name", "The %s %s" % [adj, cap_charge]))
			sign_lines = [display_title, "%s Inn & Alehouse" % settlement_name]
			emblem_key = _charge_to_glyph(charge)

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(48, 60, 40))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rotated_default
	var custom_lot: Variant = spec.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	return {
		"version": 1,
		"id": ent_id,
		"type": stype,
		"biome": biome,
		"culture": prof.culture,
		"seed": p_seed,
		"facing": facing,
		"settlement_name": settlement_name,
		"display_title": display_title,
		"sign_text_lines": sign_lines,
		"shop_kind": shop_kind,
		"charge": charge,
		"emblem_key": emblem_key,
		"distance_mi": distance_mi,
		"directions": directions,
		"lot_size": lot_sz,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": data_dir,
	}


static func _charge_to_glyph(charge: String) -> StringName:
	var c := charge.to_lower()
	if c.contains("stag") or c.contains("ram") or c.contains("boar") or c.contains("wolf"):
		return &"stag"
	if c.contains("lion") or c.contains("bear") or c.contains("raven") or c.contains("owl"):
		return &"lion"
	if c.contains("sun") or c.contains("star") or c.contains("comet") or c.contains("flame") or c.contains("lantern"):
		return &"sun"
	if c.contains("hammer") or c.contains("anvil") or c.contains("key"):
		return &"hammer"
	if c.contains("sword") or c.contains("axe") or c.contains("spear"):
		return &"sword"
	if c.contains("ship") or c.contains("anchor") or c.contains("fish") or c.contains("wave"):
		return &"ship"
	if c.contains("wheat") or c.contains("plough"):
		return &"granary"
	return &"oak"


static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_volume"}
	var norm_plan := plan
	if not plan.has("version") or not plan.has("display_title"):
		norm_plan = plan_for(plan, {})

	var stype := canonical_type(norm_plan["type"])
	var biome: StringName = norm_plan["biome"]
	var culture: Variant = norm_plan["culture"]
	var data_dir := str(norm_plan.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, culture, data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm_plan["canon_lot_size"]
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = norm_plan.get("lot_size", default_rot_lot)

	var vsz := world.get_size()
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := (facing != Vector3i(0, 0, 1)) \
		or dest_lot.x < canon_lot.x or dest_lot.y < canon_lot.y or dest_lot.z < canon_lot.z

	if not need_stage:
		var st := _SignCtx.new(world, pal, prof, norm_plan, origin, canon_lot)
		_dispatch(stype, st)
		return st.finalize()

	var pad := 6
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _SignCtx.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_dispatch(stype, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch(stype: StringName, st: _SignCtx) -> void:
	match stype:
		&"shopfront_hanging_sign":
			_build_shopfront_hanging_sign(st)
		&"crossroads_fingerpost":
			_build_crossroads_fingerpost(st)
		&"milestone_obelisk":
			_build_milestone_obelisk(st)
		&"tavern_heraldic_signboard":
			_build_tavern_heraldic_signboard(st)


# ===================================================================== 1. Shopfront Hanging Sign

static func _build_shopfront_hanging_sign(st: _SignCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var path_g := st.grp(&"path", [&"cobble", &"path"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var plinth_g := st.grp(&"plinth", [&"ashlar", &"stone"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var field_g := st.grp(&"door", [&"rpaint", &"dpaint", &"paint"])
	var gold_g := st.grp(&"gold", [&"gold", &"brass", &"straw"])

	st.build_foundation_pad(ground_g, sub_g)
	st.paint_surface(4, 4, st.lot.x - 5, st.lot.z - 5, path_g)

	# Grounded stone & heavy timber corner pier (x: 10..15, z: 16..21, y: 0..48)
	st.fill_box_ashlar(9, 0, 15, 16, 10, 22, plinth_g)
	st.fill_box_g(10, 11, 16, 15, 48, 21, timber_g)
	st.fill_box_g(9, 49, 15, 16, 51, 22, plinth_g)  # finial cap

	# Wrought-iron horizontal projecting bracket arm (x: 16..37, y: 42..43, z: 18..19) + scroll knee brace!
	st.fill_box_g(16, 42, 18, 37, 43, 19, iron_g)
	for k in range(0, 9):
		st.fill_box_g(16 + k, 33 + k, 18, 17 + k, 34 + k, 19, iron_g)
	st.put_g(38, 43, 18, iron_g)
	st.put_g(38, 44, 18, iron_g)  # curled tip

	# Twin vertical wrought-iron hanger chains connecting bracket (y=42) to signboard top (y=36) — 100% 6-connected!
	st.fill_box_g(21, 36, 18, 22, 42, 19, iron_g)
	st.fill_box_g(32, 36, 18, 33, 42, 19, iron_g)

	# Double-sided carved painted signboard (x: 19..35, y: 20..36, z: 17..20)
	st.fill_box_g(19, 20, 17, 35, 36, 20, timber_g)  # frame border
	st.fill_box_g(20, 21, 17, 34, 35, 20, field_g)   # painted sign field
	st.fill_box_g(20, 21, 18, 34, 35, 19, plank_g)   # inner wood core

	# Crisp 5x5 voxel trade emblem stamped onto both front (z=20) & back (z=17) faces (scaled 2x2 = 10x10 vox!)
	var gkey: StringName = st.plan["emblem_key"]
	var rows: Array = GLYPH_5X5.get(gkey, GLYPH_5X5[&"smithy"])
	for gy in range(0, 5):
		var row_str: String = rows[4 - gy]
		for gx in range(0, 5):
			if row_str[gx] == "1":
				var px := 22 + gx * 2
				var py := 23 + gy * 2
				st.fill_box_g(px, py, 20, px + 1, py + 1, 20, gold_g)
				st.fill_box_g(px, py, 17, px + 1, py + 1, 17, gold_g)

	st.anchors[&"sign_face"] = st.wp(27, 28, 21)
	st.door_world_pos = st.wp(27, 0, 28)
	st.door_facing = Vector3i(0, 0, 1)


# ===================================================================== 2. Crossroads Fingerpost

static func _build_crossroads_fingerpost(st: _SignCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var path_g := st.grp(&"path", [&"path", &"dirt"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var plinth_g := st.grp(&"plinth", [&"ashlar", &"cobble", &"stone"])
	var paint_g := st.grp(&"door", [&"whitewash", &"plast", &"linen"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])

	st.build_foundation_pad(ground_g, sub_g)
	# Crossroads intersecting paths
	st.paint_surface(18, 2, 34, 49, path_g)
	st.paint_surface(2, 18, 49, 34, path_g)

	var cx := 25
	var cz := 25
	# Grounded stone cairn plinth (y = 0..8)
	st.fill_box_ashlar(cx - 5, 0, cz - 5, cx + 6, 4, cz + 6, plinth_g)
	st.fill_box_ashlar(cx - 3, 5, cz - 3, cx + 4, 8, cz + 4, plinth_g)

	# Tall chamfered timber fingerpost mast (y = 8..58) + iron finial cap
	st.fill_box_g(cx - 1, 8, cz - 1, cx + 2, 56, cz + 2, timber_g)
	st.fill_box_g(cx - 2, 56, cz - 2, cx + 3, 58, cz + 3, iron_g)
	st.fill_box_g(cx, 59, cz, cx + 1, 61, cz + 1, iron_g)

	# 4 Staggered Pointed Directional Wooden Arrow Blades (N, E, S, W) cleanly attached to mast!
	var blade_specs := [
		{"dir": Vector3i(1, 0, 0),  "y": 46},  # East
		{"dir": Vector3i(-1, 0, 0), "y": 39},  # West
		{"dir": Vector3i(0, 0, 1),  "y": 32},  # South
		{"dir": Vector3i(0, 0, -1), "y": 46},  # North (same high tier perpendicular)
	]
	var dirs: Array = st.plan["directions"]
	var count := mini(4, maxi(2, dirs.size()))
	for bi in count:
		var bs: Dictionary = blade_specs[bi]
		var d: Vector3i = bs["dir"]
		var by: int = int(bs["y"])
		for step in range(2, 19):
			var half_h := 3 if step <= 13 else maxi(0, 18 - step)
			var px := cx + (1 if d.x > 0 else 0) + d.x * step
			var pz := cz + (1 if d.z > 0 else 0) + d.z * step
			if d.x != 0:
				st.fill_box_g(px, by - half_h, cz, px, by + half_h, cz + 1, plank_g)
				# Pale carved letter-band stripe along blade center
				if step >= 4 and step <= 12 and step % 2 == 0:
					st.put_g(px, by, cz + 1, paint_g)
					st.put_g(px, by, cz, paint_g)
			else:
				st.fill_box_g(cx, by - half_h, pz, cx + 1, by + half_h, pz, plank_g)
				if step >= 4 and step <= 12 and step % 2 == 0:
					st.put_g(cx + 1, by, pz, paint_g)
					st.put_g(cx, by, pz, paint_g)
		st.anchors[StringName("blade_%d" % bi)] = st.wp(cx + d.x * 12, by, cz + d.z * 12)

	st.anchors[&"sign_face"] = st.wp(cx, 40, cz + 4)
	st.door_world_pos = st.wp(cx, 0, 44)
	st.door_facing = Vector3i(0, 0, 1)


# ===================================================================== 3. Milestone Obelisk

static func _build_milestone_obelisk(st: _SignCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var path_g := st.grp(&"path", [&"path", &"dirt"])
	var plinth_g := st.grp(&"plinth", [&"ashlar", &"granite", &"stone"])
	var moss_g := st.grp(&"moss", [&"moss", &"dmoss"])
	var chalk_g := st.grp(&"whitewash", [&"whitewash", &"plast", &"linen"])

	st.build_foundation_pad(ground_g, sub_g)
	st.paint_surface(8, 22, 32, 38, path_g)

	var cx := 19
	var cz := 19
	# Stepped 2-tier stone pedestal
	st.fill_box_ashlar(cx - 7, 0, cz - 7, cx + 7, 4, cz + 7, plinth_g)
	st.fill_box_ashlar(cx - 5, 5, cz - 5, cx + 5, 9, cz + 5, plinth_g)

	# Tapered carved stone obelisk shaft (y = 10..41) + pyramidal apex (y = 42..47)
	st.fill_box_ashlar(cx - 4, 10, cz - 4, cx + 4, 29, cz + 4, plinth_g)
	st.fill_box_ashlar(cx - 3, 30, cz - 3, cx + 3, 41, cz + 3, plinth_g)
	st.fill_box_ashlar(cx - 2, 42, cz - 2, cx + 2, 44, cz + 2, plinth_g)
	st.fill_box_ashlar(cx - 1, 45, cz - 1, cx + 1, 46, cz + 1, plinth_g)
	st.put_ashlar(cx, 47, cz, plinth_g)

	# Chiseled white/pale recessed inscription tablet on South (+Z) face with Roman numeral mileage!
	st.fill_box_g(cx - 3, 16, cz + 4, cx + 3, 24, cz + 4, &"dstone")
	var dist_clamp := clampi(int(st.plan["distance_mi"]), 1, 5)
	var rrows: Array = ROMAN_5X5.get(dist_clamp, ROMAN_5X5[1])
	for gy in range(0, 5):
		var rstr: String = rrows[4 - gy]
		for gx in range(0, 5):
			if rstr[gx] == "1":
				st.put_g(cx - 2 + gx, 18 + gy, cz + 4, chalk_g)

	# Weathering moss tufts on pedestal corners
	st.put_g(cx - 6, 5, cz - 6, moss_g)
	st.put_g(cx + 6, 5, cz + 5, moss_g)
	st.put_g(cx - 4, 10, cz - 5, moss_g)

	st.anchors[&"sign_face"] = st.wp(cx, 20, cz + 5)
	st.door_world_pos = st.wp(cx, 0, 32)
	st.door_facing = Vector3i(0, 0, 1)


# ===================================================================== 4. Tavern Heraldic Signboard

static func _build_tavern_heraldic_signboard(st: _SignCtx) -> void:
	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"stone"])
	var path_g := st.grp(&"path", [&"cobble", &"path"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var plinth_g := st.grp(&"plinth", [&"ashlar", &"stone"])
	var roof_g := st.grp(&"roof", [&"shingle", &"tile", &"slate", &"straw"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var field_g := st.grp(&"door", [&"rpaint", &"rug", &"paint"])
	var gold_g := st.grp(&"gold", [&"gold", &"brass", &"straw"])
	var lamp_g := st.grp(&"lamp", [&"lamp", &"ember"])

	st.build_foundation_pad(ground_g, sub_g)
	st.paint_surface(4, 4, st.lot.x - 5, st.lot.z - 5, path_g)

	# Twin heavy gantry posts grounded on stone plinths (x: 11..14 and x: 41..44, z: 19..22, y: 0..50)
	for px: int in [11, 41]:
		st.fill_box_ashlar(px - 1, 0, 18, px + 4, 8, 23, plinth_g)
		st.fill_box_g(px, 9, 19, px + 3, 50, 22, timber_g)
	# Overhead crossbeam & diagonal braces
	st.fill_box_g(10, 46, 19, 45, 49, 22, timber_g)
	for k in range(0, 7):
		st.fill_box_g(14 + k, 39 + k, 20, 15 + k, 40 + k, 21, timber_g)
		st.fill_box_g(40 - k, 39 + k, 20, 41 - k, 40 + k, 21, timber_g)

	# Pitched mini shingle/slate hood roof sheltering the tavern signboard (y = 50..59)
	for dy in range(0, 9):
		var z_off := 9 - dy
		st.fill_box_g(8, 50 + dy, 20 - z_off, 47, 51 + dy, 21 + z_off, roof_g)

	# Wrought-iron hanger chains from crossbeam (y=46) down to heraldic shield board (y=39)
	st.fill_box_g(20, 39, 20, 21, 46, 21, iron_g)
	st.fill_box_g(34, 39, 20, 35, 46, 21, iron_g)

	# Ornate Heraldic Tavern Signboard (x: 17..38, y: 20..39, z: 19..22) with tapered shield bottom!
	st.fill_box_g(17, 24, 19, 38, 39, 22, timber_g)
	st.fill_box_g(18, 25, 19, 37, 38, 22, field_g)
	st.fill_box_g(19, 22, 19, 36, 24, 22, field_g)
	st.fill_box_g(22, 20, 19, 33, 21, 22, field_g)
	# Gold border studs
	for bx in range(18, 38, 3):
		st.put_g(bx, 38, 22, gold_g)
		st.put_g(bx, 38, 19, gold_g)

	# Voxel heraldic charge emblem centered on both sides of the shield (2x2 scaled 5x5 -> 10x10!)
	var gkey: StringName = st.plan["emblem_key"]
	var rows: Array = GLYPH_5X5.get(gkey, GLYPH_5X5[&"stag"])
	for gy in range(0, 5):
		var rstr: String = rows[4 - gy]
		for gx in range(0, 5):
			if rstr[gx] == "1":
				var px := 23 + gx * 2
				var py := 26 + gy * 2
				st.fill_box_g(px, py, 22, px + 1, py + 1, 22, gold_g)
				st.fill_box_g(px, py, 19, px + 1, py + 1, 19, gold_g)

	# Warm tavern lantern hung on a grounded iron bracket off the East post!
	st.fill_box_g(44, 41, 20, 49, 42, 21, iron_g)
	st.fill_box_g(48, 36, 20, 49, 41, 21, iron_g)
	st.fill_box_g(47, 37, 19, 50, 39, 22, iron_g)
	st.fill_box_g(48, 37, 20, 49, 39, 21, lamp_g)
	st.add_light(48, 38, 23, Color("#ffd882"), 1.6, 5.5)

	st.anchors[&"sign_face"] = st.wp(28, 31, 23)
	st.anchors[&"lantern"] = st.wp(48, 38, 20)
	st.door_world_pos = st.wp(28, 0, 34)
	st.door_facing = Vector3i(0, 0, 1)


# ===================================================================== Internal Context & 4-Way Transform

class _SignCtx extends RefCounted:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var mats: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var vsz: Vector3i

	var door_world_pos: Vector3i = Vector3i.ZERO
	var door_facing: Vector3i = Vector3i(0, 0, 1)
	var anchors: Dictionary = {}
	var lights: Array[Dictionary] = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, lsz: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		mats = pr.materials
		plan = pl
		origin = o
		lot = lsz
		vsz = v.get_size()

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return (
			p.x >= origin.x and p.x < origin.x + lot.x
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y
			and p.z >= origin.z and p.z < origin.z + lot.z
			and p.x >= 0 and p.y >= 0 and p.z >= 0
			and p.x < vsz.x and p.y < vsz.y and p.z < vsz.z
		)

	func grp(role: StringName, fallbacks: Array) -> StringName:
		if mats.has(role):
			var g: StringName = mats[role]
			if pal.groups.has(g):
				return g
		if pal.groups.has(role):
			return role
		for fb: StringName in fallbacks:
			if pal.groups.has(fb):
				return fb
		return &"stone"

	func pick_g(group: StringName, p: Vector3i) -> int:
		var gn := group if pal.groups.has(group) else &"stone"
		return pal.pick(gn, p.x, p.y, p.z)

	func put_g(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, pick_g(group, p))

	func put_ashlar(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			var gn := group if pal.groups.has(group) else &"ashlar"
			var id := Masonry.ashlar(pal, p.x, p.y, p.z, gn) if pal.groups.has(&"mortar") else pick_g(gn, p)
			vol.set_voxel(p.x, p.y, p.z, id)

	func fill_box_g(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_g(x, y, z, group)

	func fill_box_ashlar(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_ashlar(x, y, z, group)

	func build_foundation_pad(surface_g: StringName, sub_g: StringName) -> void:
		for y in range(-GROUND_PAD_DEPTH, 0):
			var g := surface_g if y == -1 else sub_g
			for z in range(0, lot.z):
				for x in range(0, lot.x):
					put_g(x, y, z, g)

	func paint_surface(x0: int, z0: int, x1: int, z1: int, group: StringName) -> void:
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), maxi(x0, x1) + 1):
				put_g(x, -1, z, group)

	func add_light(lx: int, ly: int, lz: int, color: Color, energy: float, rng_m: float) -> void:
		lights.append({
			"pos": Vector3(wp(lx, ly, lz)) + Vector3(0.5, 0.5, 0.5),
			"color": color,
			"energy": energy,
			"range": rng_m,
		})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"type": plan["type"],
			"biome": plan["biome"],
			"culture": plan["culture"],
			"settlement_name": plan["settlement_name"],
			"display_title": plan["display_title"],
			"sign_text_lines": plan["sign_text_lines"],
			"charge": plan["charge"],
			"emblem_key": plan["emblem_key"],
			"directions": plan["directions"],
			"volume": vol,
			"palette": pal,
			"lot_origin": origin,
			"lot_size": lot,
			"ground_y": origin.y - 1,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"anchors": anchors,
			"lights": lights,
		}
		res["hash"] = SettlementSignage._compute_world_hash(vol, origin, lot, res)
		return res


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


static func _blit_and_transform(
	src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
	dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary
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
	out["ground_y"] = d_origin.y - 1
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

	var new_lights: Array[Dictionary] = []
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
		"type": String(res["type"]),
		"biome": String(res["biome"]),
		"culture": String(res["culture"]),
		"display_title": String(res["display_title"]),
		"charge": String(res["charge"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
