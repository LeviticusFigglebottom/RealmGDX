class_name StagedConstruction
extends RefCounted
## M12 Staged Construction & 3-Storey Interior Support (`docs/GAPS.md` G-63 & G-78).
## Builds and tracks multi-stage voxel building progression driven by Chronicle ticks and
## delivered timber/stone/iron materials:
##   0: STAGE_SITE_CLEARED          — leveled earth pad, survey stakes, rope lines, excavated trench, material piles
##   1: STAGE_FOUNDATION            — coursed Masonry ashlar plinth, entry steps, floor sleeper joists, mortar pit
##   2: STAGE_TIMBER_FRAME_SCAFFOLD — full timber post-and-beam frame, external scaffolding, plank catwalks, ladders, crane hoist
##   3: STAGE_WALLS_ROOFING         — partial masonry/plaster infill, exposed unfinished roof rafters/trusses & half-laid roof
##   4: STAGE_COMPLETE              — finished 1..3 storey building with full interior floors, twin switchback staircases (3-storey)
##
## Guarantees:
##   - 0 floating voxels across ALL 5 stages & 1..3 storeys
##   - 0 lot overflow, 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`)
##   - 3-storey interior capsule walkability (Storey 1 y=6 -> Storey 2 y=46 -> Storey 3 y=86; riser=4, going=5, width=16)
##   - 100% deterministic via `RealmRng` & `DataRoot`, multiplayer-ready (per-slot material deliveries, zero singletons)

const STAGE_SITE_CLEARED := 0
const STAGE_FOUNDATION := 1
const STAGE_TIMBER_FRAME_SCAFFOLD := 2
const STAGE_WALLS_ROOFING := 3
const STAGE_COMPLETE := 4

const STAGE_NAMES: Array[StringName] = [
	&"site_cleared",
	&"foundation",
	&"timber_frame_scaffold",
	&"walls_roofing",
	&"complete",
]

## Cumulative Chronicle work ticks & delivered materials required to unlock each stage.
const STAGE_REQUIREMENTS := {
	STAGE_SITE_CLEARED:          {"ticks": 0,   "timber": 0,   "stone": 0,  "iron": 0},
	STAGE_FOUNDATION:            {"ticks": 24,  "timber": 6,   "stone": 30, "iron": 0},
	STAGE_TIMBER_FRAME_SCAFFOLD: {"ticks": 72,  "timber": 40,  "stone": 35, "iron": 6},
	STAGE_WALLS_ROOFING:         {"ticks": 144, "timber": 75,  "stone": 60, "iron": 16},
	STAGE_COMPLETE:              {"ticks": 216, "timber": 100, "stone": 80, "iron": 28},
}

const GROUND_PAD_DEPTH := 12
const FLOOR_STEP_H := 40       # 40 vox floor-to-floor rise (10 risers x 4 vox!)
const GROUND_FLOOR_Y := 6      # standing y on storey 1 (solid slab at y=5)
const STAIR_WIDTH := 16
const STAIR_RISER := 4
const STAIR_GOING := 5

const CANON_LOT_X := 124
const CANON_LOT_Z := 116

const _EXTRA_BUILD_GROUPS := [
	[&"freshoak", ["#a88254", "#946f44", "#ba9464"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"daub",     ["#a08a66", "#8e7a58", "#b09a74"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk",    ["#e8e4d8"],                       0.0, false, VoxelPalette.Surface.STONE],
]

const _SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 1, &"brick": 3, &"reedthatch": 3,
	&"sridge": 1, &"tile": 2, &"pot": 1, &"paint": 1, &"quilt": 2,
	&"ash": 1, &"sand": 1, &"mud": 1, &"pebble": 1, &"soil": 1,
	&"moss": 2, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 3, &"turf": 3,
}


static func stage_name(stage: int) -> StringName:
	return STAGE_NAMES[clampi(stage, STAGE_SITE_CLEARED, STAGE_COMPLETE)]


static func lot_size_for_storeys(storeys: int) -> Vector3i:
	var st_c := clampi(storeys, 1, 3)
	var h := 100 if st_c == 1 else (140 if st_c == 2 else 176)
	return Vector3i(CANON_LOT_X, h, CANON_LOT_Z)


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


static func construction_profile(biome: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var bid := biome if biome in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(bid, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("m12_build_" + String(prof.biome))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, ids.size()))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids
	for item: Array in _EXTRA_BUILD_GROUPS:
		if not compact.groups.has(item[0]):
			compact.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))
	prof.palette = compact
	var mats: Dictionary = prof.materials
	mats[&"scaffold"] = &"freshoak"
	mats[&"daub"] = &"daub"
	mats[&"chalk"] = &"chalk"
	return prof


# ===================================================================== Progression Tracker (Chronicle + Materials)

class ProjectTracker extends RefCounted:
	## Deterministic, multiplayer-safe construction progression tracker driven by Chronicle ticks
	## and delivered timber/stone/iron materials. Supports lossless Format-3 `$i64` JSON state export.
	var project_id: int = 1
	var world_seed: int = 1
	var building_type: StringName = &"townhouse"
	var biome: StringName = &"temperate_meadow"
	var culture: StringName = &"hearthfolk"
	var storeys: int = 3
	var stage: int = StagedConstruction.STAGE_SITE_CLEARED
	var work_ticks: int = 0
	var last_chronicle_tick: int = 0
	var delivered: Dictionary = {"timber": 0, "stone": 0, "iron": 0}
	var contributors: Dictionary = {}   # String(slot) -> {actor_id, timber, stone, iron}
	var stage_history: Array[Dictionary] = []

	func _init(
		p_project_id: int = 1,
		p_seed: int = 1,
		p_type: StringName = &"townhouse",
		p_storeys: int = 3,
		p_biome: StringName = &"temperate_meadow",
		p_culture: StringName = &"hearthfolk",
		start_tick: int = 0
	) -> void:
		project_id = p_project_id
		world_seed = p_seed
		building_type = p_type
		storeys = clampi(p_storeys, 1, 3)
		biome = p_biome
		culture = p_culture
		last_chronicle_tick = start_tick
		stage = StagedConstruction.STAGE_SITE_CLEARED
		stage_history = [{"stage": stage, "name": String(StagedConstruction.stage_name(stage)), "tick": start_tick}]

	## Scales material and tick requirements cleanly by storey count (3-storey needs more material than 1-storey).
	func requirement_for(target_stage: int) -> Dictionary:
		var base: Dictionary = StagedConstruction.STAGE_REQUIREMENTS.get(
			clampi(target_stage, StagedConstruction.STAGE_SITE_CLEARED, StagedConstruction.STAGE_COMPLETE),
			{"ticks": 0, "timber": 0, "stone": 0, "iron": 0}
		)
		var mult := 1.0 if storeys == 2 else (0.75 if storeys == 1 else 1.25)
		return {
			"ticks": int(round(float(base["ticks"]) * mult)),
			"timber": int(round(float(base["timber"]) * mult)),
			"stone": int(round(float(base["stone"]) * mult)),
			"iron": int(round(float(base["iron"]) * mult)),
		}

	func can_advance_to(next_stage: int) -> Dictionary:
		if next_stage <= stage or next_stage > StagedConstruction.STAGE_COMPLETE:
			return {"ok": false, "reason": "invalid_stage"}
		var req := requirement_for(next_stage)
		var missing := {}
		if work_ticks < int(req["ticks"]):
			missing["ticks"] = int(req["ticks"]) - work_ticks
		for k: String in ["timber", "stone", "iron"]:
			var have := int(delivered.get(k, 0))
			var need := int(req[k])
			if have < need:
				missing[k] = need - have
		return {"ok": missing.is_empty(), "missing": missing, "requirement": req}

	## Records material delivery attributed cleanly to a player slot & actor_id (zero singletons!).
	func deliver_materials(materials: Dictionary, player_slot: int = 0, actor_id: int = 0) -> Dictionary:
		var accepted := {"timber": 0, "stone": 0, "iron": 0}
		var rejected: Array[String] = []
		for k_v: Variant in materials.keys():
			var k := String(k_v).strip_edges().to_lower()
			var qty := int(materials[k_v])
			if not (k in ["timber", "stone", "iron"]):
				rejected.append("unknown_material:%s" % k)
				continue
			if qty <= 0:
				rejected.append("non_positive_qty:%s" % k)
				continue
			delivered[k] = int(delivered.get(k, 0)) + qty
			accepted[k] = qty

		var skey := str(player_slot)
		if not contributors.has(skey):
			contributors[skey] = {"slot": player_slot, "actor_id": actor_id, "timber": 0, "stone": 0, "iron": 0}
		var row: Dictionary = contributors[skey]
		row["actor_id"] = actor_id
		for k: String in ["timber", "stone", "iron"]:
			row[k] = int(row[k]) + int(accepted[k])

		var prev_stage := stage
		_evaluate_progression(last_chronicle_tick)
		return {
			"ok": rejected.is_empty(),
			"accepted": accepted,
			"rejected": rejected,
			"stage": stage,
			"stage_name": StagedConstruction.stage_name(stage),
			"advanced": stage > prev_stage,
		}

	## Advances construction work ticks directly from a live C++ Chronicle instance (monotonically).
	func sync_with_chronicle(chronicle: Object) -> Dictionary:
		if chronicle == null or not chronicle.has_method(&"get_tick"):
			return {"ok": false, "error": "invalid_chronicle"}
		var now_tick := int(chronicle.call(&"get_tick"))
		var dt := maxi(0, now_tick - last_chronicle_tick)
		last_chronicle_tick = maxi(last_chronicle_tick, now_tick)
		return advance_ticks(dt, last_chronicle_tick)

	func advance_ticks(delta_ticks: int, current_tick: int = -1) -> Dictionary:
		if delta_ticks < 0:
			return {"ok": false, "error": "negative_ticks", "stage": stage}
		work_ticks += delta_ticks
		if current_tick >= 0:
			last_chronicle_tick = maxi(last_chronicle_tick, current_tick)
		else:
			last_chronicle_tick += delta_ticks
		var prev_stage := stage
		_evaluate_progression(last_chronicle_tick)
		return {
			"ok": true,
			"work_ticks": work_ticks,
			"stage": stage,
			"stage_name": StagedConstruction.stage_name(stage),
			"advanced": stage > prev_stage,
			"completion_ratio": completion_ratio(),
		}

	func _evaluate_progression(at_tick: int) -> void:
		while stage < StagedConstruction.STAGE_COMPLETE:
			var chk := can_advance_to(stage + 1)
			if not bool(chk["ok"]):
				break
			stage += 1
			stage_history.append({
				"stage": stage,
				"name": String(StagedConstruction.stage_name(stage)),
				"tick": at_tick,
			})

	func completion_ratio() -> float:
		if stage >= StagedConstruction.STAGE_COMPLETE:
			return 1.0
		var req := requirement_for(StagedConstruction.STAGE_COMPLETE)
		var t_r := minf(1.0, float(work_ticks) / maxf(1.0, float(req["ticks"])))
		var m_need := float(int(req["timber"]) + int(req["stone"]) + int(req["iron"]))
		var m_have := float(
			mini(int(delivered["timber"]), int(req["timber"]))
			+ mini(int(delivered["stone"]), int(req["stone"]))
			+ mini(int(delivered["iron"]), int(req["iron"]))
		)
		var m_r := minf(1.0, m_have / maxf(1.0, m_need))
		return clampf(minf(t_r, m_r), 0.0, 0.99)

	func to_plan(facing: Vector3i = Vector3i(0, 0, 1)) -> Dictionary:
		return StagedConstruction.plan_for({
			"id": project_id,
			"seed": world_seed,
			"type": building_type,
			"storeys": storeys,
			"stage": stage,
			"biome": biome,
			"culture": culture,
			"facing": facing,
			"work_ticks": work_ticks,
			"delivered": delivered.duplicate(true),
		})

	func state_hash() -> String:
		return RealmRng.hash_variant(export_state_dict())

	static func _unbox_i64(v: Variant, fallback: int = 0) -> int:
		if v is int:
			return int(v)
		if v is Dictionary and (v as Dictionary).has(RealmRng.I64_TAG):
			var parsed := RealmRng.from_hex64(String((v as Dictionary)[RealmRng.I64_TAG]), true)
			if bool(parsed.get("ok", false)):
				return int(parsed["value"])
		return fallback

	## Lossless Format-3 `$i64` JSON state dict (ZERO var_to_bytes).
	func export_state_dict() -> Dictionary:
		var sorted_c := {}
		var ckeys := contributors.keys()
		ckeys.sort()
		for ck: Variant in ckeys:
			var r: Dictionary = contributors[ck]
			sorted_c[String(ck)] = {
				"slot": int(r["slot"]),
				"actor_id": int(r["actor_id"]),
				"timber": int(r["timber"]),
				"stone": int(r["stone"]),
				"iron": int(r["iron"]),
			}
		var hist_out: Array = []
		for h: Dictionary in stage_history:
			hist_out.append({
				"stage": int(h["stage"]),
				"name": String(h["name"]),
				"tick": int(h["tick"]),
			})
		var raw := {
			"schema": "m12_staged_construction/1",
			"project_id": project_id,
			"world_seed": world_seed,
			"building_type": String(building_type),
			"biome": String(biome),
			"culture": String(culture),
			"storeys": storeys,
			"stage": stage,
			"work_ticks": work_ticks,
			"last_chronicle_tick": last_chronicle_tick,
			"delivered": {
				"timber": int(delivered.get("timber", 0)),
				"stone": int(delivered.get("stone", 0)),
				"iron": int(delivered.get("iron", 0)),
			},
			"contributors": sorted_c,
			"stage_history": hist_out,
		}
		return RealmRng.encode_json_safe(raw) as Dictionary

	static func import_state_dict(d: Dictionary) -> ProjectTracker:
		var t := ProjectTracker.new(
			_unbox_i64(d.get("project_id", 1), 1),
			_unbox_i64(d.get("world_seed", 1), 1),
			StringName(String(d.get("building_type", "townhouse"))),
			int(d.get("storeys", 3)),
			StringName(String(d.get("biome", "temperate_meadow"))),
			StringName(String(d.get("culture", "hearthfolk"))),
			_unbox_i64(d.get("last_chronicle_tick", 0), 0)
		)
		t.stage = clampi(int(d.get("stage", 0)), StagedConstruction.STAGE_SITE_CLEARED, StagedConstruction.STAGE_COMPLETE)
		t.work_ticks = _unbox_i64(d.get("work_ticks", 0), 0)
		var del: Dictionary = d.get("delivered", {})
		t.delivered = {
			"timber": int(del.get("timber", 0)),
			"stone": int(del.get("stone", 0)),
			"iron": int(del.get("iron", 0)),
		}
		t.contributors.clear()
		var cmap: Dictionary = d.get("contributors", {})
		for ck: Variant in cmap.keys():
			var r: Dictionary = cmap[ck]
			t.contributors[String(ck)] = {
				"slot": int(r.get("slot", 0)),
				"actor_id": _unbox_i64(r.get("actor_id", 0), 0),
				"timber": int(r.get("timber", 0)),
				"stone": int(r.get("stone", 0)),
				"iron": int(r.get("iron", 0)),
			}
		t.stage_history.clear()
		for h_v: Variant in d.get("stage_history", []):
			if h_v is Dictionary:
				var h: Dictionary = h_v
				t.stage_history.append({
					"stage": int(h.get("stage", 0)),
					"name": String(h.get("name", "")),
					"tick": _unbox_i64(h.get("tick", 0), 0),
				})
		return t


# ===================================================================== Planner & Voxel Builder

static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_biome: Variant = ctx.get("biome", spec.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", spec.get("culture", null))
	var cmap: Dictionary = ctx.get("culture_map", {})
	var culture_ovr := M4BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", ""))
	var prof := construction_profile(biome, culture_ovr, data_dir)

	var p_seed := int(spec.get("seed", ctx.get("seed", 1202)))
	var storeys := clampi(int(spec.get("storeys", ctx.get("storeys", 3))), 1, 3)
	var stage := clampi(int(spec.get("stage", ctx.get("stage", STAGE_COMPLETE))), STAGE_SITE_CLEARED, STAGE_COMPLETE)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot := lot_size_for_storeys(storeys)
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rotated_default
	var custom_lot: Variant = spec.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	return {
		"version": 1,
		"id": int(spec.get("id", 1)),
		"type": StringName(String(spec.get("type", "townhouse"))),
		"biome": biome,
		"culture": prof.culture,
		"seed": p_seed,
		"storeys": storeys,
		"stage": stage,
		"stage_name": stage_name(stage),
		"facing": facing,
		"lot_size": lot_sz,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": data_dir,
	}


static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_volume"}
	var norm_plan := plan
	if not plan.has("version") or not plan.has("canon_lot_size"):
		norm_plan = plan_for(plan, {})

	var biome: StringName = norm_plan["biome"]
	var culture: Variant = norm_plan["culture"]
	var data_dir := str(norm_plan.get("data_dir", ""))
	var prof := construction_profile(biome, culture, data_dir)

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
		var st := _BuildCtx.new(world, pal, prof, norm_plan, origin, canon_lot)
		_build_canonical(st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _BuildCtx.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_build_canonical(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


# ===================================================================== Canonical (+Z) Stage Geometry

static func _build_canonical(st: _BuildCtx) -> void:
	var stage: int = int(st.plan["stage"])
	var storeys: int = int(st.plan["storeys"])

	var ground_g := st.grp(&"ground", [&"grass", &"dirt"])
	var sub_g := st.grp(&"sub", [&"dirt", &"soil"])
	var path_g := st.grp(&"path", [&"path", &"dirt"])
	var timber_g := st.grp(&"timber", [&"oak", &"wood"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var scaff_g := st.grp(&"scaffold", [&"freshoak", &"plank"])
	var plinth_g := st.grp(&"plinth", [&"ashlar", &"stone"])
	var plaster_g := st.grp(&"plaster", [&"plast", &"whitewash"])
	var roof_g := st.grp(&"roof", [&"shingle", &"tile", &"slate", &"straw"])
	var ridge_g := st.grp(&"ridge", [&"sridge", &"ridge", &"dstone"])
	var rope_g := st.grp(&"rope", [&"rope", &"straw"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var pane_g := st.grp(&"pane", [&"pane", &"glass", &"lamp"])
	var lamp_g := st.grp(&"lamp", [&"lamp", &"ember"])

	# House footprint: x: 24..100 (w=77), z: 22..90 (d=69)
	const X0 := 24
	const X1 := 100
	const Z0 := 22
	const Z1 := 90
	const DOOR_X0 := 52
	const DOOR_X1 := 72
	var wall_top := GROUND_FLOOR_Y + storeys * FLOOR_STEP_H - 4  # 1->42, 2->82, 3->122

	# 1. Grounded Foundation Pad & Cleared Yard
	st.build_foundation_pad(ground_g, sub_g)
	st.paint_surface(10, 10, 114, 110, path_g if stage < STAGE_COMPLETE else ground_g)
	st.paint_surface(46, 86, 78, 114, path_g)

	# --------------------------------------------------------- STAGE 0: SITE CLEARED
	if stage == STAGE_SITE_CLEARED:
		# Excavated perimeter foundation trench outline (y = -2..-1)
		for lx in range(X0, X1 + 1):
			for dz in range(0, 4):
				st.put(lx, -1, Z0 + dz, 0)
				st.put(lx, -1, Z1 - dz, 0)
				st.put_g(lx, -2, Z0 + dz, &"soil")
				st.put_g(lx, -2, Z1 - dz, &"soil")
		for lz in range(Z0, Z1 + 1):
			for dx in range(0, 4):
				st.put(X0 + dx, -1, lz, 0)
				st.put(X1 - dx, -1, lz, 0)
				st.put_g(X0 + dx, -2, lz, &"soil")
				st.put_g(X1 - dx, -2, lz, &"soil")
		# Survey corner stakes + taut rope guide rails (supported by intermediate stakes every 12 vox so 0 floaters!)
		for sx: int in [X0 - 4, X1 + 4]:
			for sz: int in [Z0 - 4, Z1 + 4]:
				st.fill_box_g(sx, 0, sz, sx + 1, 14, sz + 1, scaff_g)
		for lx in range(X0 - 4, X1 + 5):
			if (lx - X0) % 12 == 0:
				st.fill_box_g(lx, 0, Z0 - 4, lx, 10, Z0 - 4, scaff_g)
				st.fill_box_g(lx, 0, Z1 + 4, lx, 10, Z1 + 4, scaff_g)
			st.put_g(lx, 10, Z0 - 4, rope_g)
			st.put_g(lx, 10, Z1 + 4, rope_g)
		for lz in range(Z0 - 4, Z1 + 5):
			if (lz - Z0) % 12 == 0:
				st.fill_box_g(X0 - 4, 0, lz, X0 - 4, 10, lz, scaff_g)
				st.fill_box_g(X1 + 4, 0, lz, X1 + 4, 10, lz, scaff_g)
			st.put_g(X0 - 4, 10, lz, rope_g)
			st.put_g(X1 + 4, 10, lz, rope_g)
		_build_material_stacks(st, scaff_g, plinth_g, iron_g, true)
		st.ops_placed.append_array([&"survey_stakes", &"foundation_trench", &"material_stacks"])
		st.door_world_pos = st.wp(62, 0, 106)
		st.walk_start_world = st.wp(62, 0, 108)
		st.walk_target_world = st.wp(62, 0, 100)
		st.floors.append({
			"id": &"ground",
			"name": "Cleared Building Site",
			"y": st.origin.y,
			"rect": Rect2i(st.origin.x + 16, st.origin.z + 96, 92, 16),
			"rooms": [&"site_yard"],
		})
		return

	# --------------------------------------------------------- STAGE 1+: STONE FOUNDATION PLINTH & STEPS
	# Solid Masonry.ashlar stone foundation pad (y = 0..4) + timber ground-floor deck (y = 5)
	st.fill_box_ashlar(X0, 0, Z0, X1, 4, Z1, plinth_g)
	# Perimeter stone foundation curb rising 1 vox higher under walls (except doorway!)
	for lx in range(X0, X1 + 1):
		for dz in range(0, 3):
			st.put_ashlar(lx, 5, Z0 + dz, plinth_g)
			if lx < DOOR_X0 or lx > DOOR_X1:
				st.put_ashlar(lx, 5, Z1 - dz, plinth_g)
	for lz in range(Z0, Z1 + 1):
		for dx in range(0, 3):
			st.put_ashlar(X0 + dx, 5, lz, plinth_g)
			st.put_ashlar(X1 - dx, 5, lz, plinth_g)

	# Walkable South Stone Entry Steps descending from y = 6 (slab y=5) -> y = 3 -> y = 0 (riser 3, going 5!)
	st.fill_box_ashlar(DOOR_X0 - 2, 0, Z1 + 1, DOOR_X1 + 2, 2, Z1 + 10, plinth_g)
	st.fill_box_ashlar(DOOR_X0 - 2, 3, Z1 + 1, DOOR_X1 + 2, 5, Z1 + 5, plinth_g)
	st.fill_box_g(DOOR_X0, 5, Z1 - 2, DOOR_X1, 5, Z1 + 1, plank_g)

	if stage == STAGE_FOUNDATION:
		# Exposed ground-floor timber sleeper joists across plinth (y = 5)
		for lx in range(X0 + 4, X1 - 3, 6):
			st.fill_box_g(lx, 5, Z0 + 3, lx + 1, 5, Z1 - 3, scaff_g)
		# Stacked masonry blocks & timber beams + lime mortar trough on yard
		_build_material_stacks(st, scaff_g, plinth_g, iron_g, true)
		st.fill_box_g(12, 0, 86, 21, 4, 94, plank_g)
		st.fill_box_g(13, 3, 87, 20, 4, 93, &"chalk")
		st.ops_placed.append_array([&"ashlar_foundation", &"entry_steps", &"sleeper_joists", &"material_stacks"])
		st.door_world_pos = st.wp(62, GROUND_FLOOR_Y, Z1 + 1)
		st.walk_start_world = st.wp(62, 0, 108)
		st.walk_target_world = st.wp(62, GROUND_FLOOR_Y, 64)
		st.floors.append({
			"id": &"ground",
			"name": "Foundation Plinth",
			"y": st.origin.y + GROUND_FLOOR_Y,
			"rect": Rect2i(st.origin.x + X0 + 4, st.origin.z + Z0 + 4, (X1 - X0) - 8, (Z1 - Z0) - 8),
			"rooms": [&"foundation"],
		})
		return

	# --------------------------------------------------------- STAGE 2+: SOLID GROUND FLOOR + TIMBER FRAME
	# Lay ground-floor timber plank deck (y = 5) inside walls
	st.fill_box_g(X0 + 3, 5, Z0 + 3, X1 - 3, 5, Z1 - 3, plank_g)

	# Full Multi-Storey Timber Post-and-Beam Skeleton (for all requested storeys 1..3!)
	var bay_xs: Array[int] = [X0, X0 + 19, X0 + 38, X0 + 57, X1 - 2]
	var bay_zs: Array[int] = [Z0, Z0 + 22, Z0 + 44, Z1 - 2]

	# Vertical heavy timber posts (3x3) along perimeter running from plinth y=5 to wall_top
	for bx: int in bay_xs:
		st.fill_box_g(bx, 5, Z0, bx + 2, wall_top, Z0 + 2, timber_g)
		# Keep South Ground-Floor doorway (DOOR_X0..DOOR_X1, y < 41) 100% unobstructed!
		var south_y0 := 41 if (bx >= DOOR_X0 - 2 and bx <= DOOR_X1 + 2) else 5
		if south_y0 <= wall_top:
			st.fill_box_g(bx, south_y0, Z1 - 2, bx + 2, wall_top, Z1, timber_g)
	for bz: int in bay_zs:
		st.fill_box_g(X0, 5, bz, X0 + 2, wall_top, bz + 2, timber_g)
		st.fill_box_g(X1 - 2, 5, bz, X1, wall_top, bz + 2, timber_g)
	# Doorway jamb posts (x: DOOR_X0 - 2..DOOR_X0 - 1 and DOOR_X1 + 1..DOOR_X1 + 2) + heavy door lintel (y: 41..43)
	st.fill_box_g(DOOR_X0 - 2, 5, Z1 - 2, DOOR_X0 - 1, 43, Z1, timber_g)
	st.fill_box_g(DOOR_X1 + 1, 5, Z1 - 2, DOOR_X1 + 2, 43, Z1, timber_g)
	st.fill_box_g(DOOR_X0 - 2, 41, Z1 - 2, DOOR_X1 + 2, 43, Z1, timber_g)

	# Horizontal wall plates & sill beams at every storey level + diagonal corner braces!
	for s_idx in range(0, storeys):
		var plate_y := GROUND_FLOOR_Y + (s_idx + 1) * FLOOR_STEP_H - 4  # 42, 82, 122
		var sill_y := GROUND_FLOOR_Y + s_idx * FLOOR_STEP_H           # 6, 46, 86
		# Perimeter horizontal wall plate beams (3 vox thick)
		st.fill_box_g(X0, plate_y - 2, Z0, X1, plate_y, Z0 + 2, timber_g)
		st.fill_box_g(X0, plate_y - 2, Z1 - 2, X1, plate_y, Z1, timber_g)
		st.fill_box_g(X0, plate_y - 2, Z0, X0 + 2, plate_y, Z1, timber_g)
		st.fill_box_g(X1 - 2, plate_y - 2, Z0, X1, plate_y, Z1, timber_g)
		# Corner diagonal timber braces (6-connected stepped pairs)
		for k in range(0, 12):
			st.fill_box_g(X0 + 2 + k, plate_y - 13 + k, Z1 - 2, X0 + 3 + k, plate_y - 12 + k, Z1, timber_g)
			st.fill_box_g(X1 - 3 - k, plate_y - 13 + k, Z1 - 2, X1 - 2 - k, plate_y - 12 + k, Z1, timber_g)
			st.fill_box_g(X0 + 2 + k, plate_y - 13 + k, Z0, X0 + 3 + k, plate_y - 12 + k, Z0 + 2, timber_g)
			st.fill_box_g(X1 - 3 - k, plate_y - 13 + k, Z0, X1 - 2 - k, plate_y - 12 + k, Z0 + 2, timber_g)
		# Floor joists for upper storeys (stage 2: open joists; stage 3-4: solid plank floor slabs with stairwell cutouts!)
		if s_idx > 0:
			var slab_y := sill_y - 2  # y=44..45 (storey 2) or y=84..85 (storey 3)
			if stage == STAGE_TIMBER_FRAME_SCAFFOLD:
				for lx in range(X0 + 3, X1 - 2, 8):
					st.fill_box_g(lx, slab_y, Z0 + 3, lx + 1, slab_y + 1, Z1 - 3, timber_g)
				for lz in range(Z0 + 8, Z1 - 6, 12):
					st.fill_box_g(X0 + 3, slab_y, lz, X1 - 3, slab_y, lz + 1, scaff_g)
			else:
				st.fill_box_g(X0 + 3, slab_y, Z0 + 3, X1 - 3, slab_y + 1, Z1 - 3, plank_g)

	# --------------------------------------------------------- STAGE 2 ONLY: EXTERNAL SCAFFOLDING, LADDERS & CRANE
	if stage == STAGE_TIMBER_FRAME_SCAFFOLD:
		# Authentic external timber scaffolding around South, West & East facades (100% 6-connected!)
		_build_external_scaffolding(st, X0, X1, Z0, Z1, wall_top, scaff_g, plank_g, rope_g, true)
		# Top timber construction jib crane anchored on NE corner post (strictly 6-connected!)
		_build_timber_crane(st, X1 - 2, wall_top, Z0 + 2, timber_g, scaff_g, rope_g, iron_g)
		_build_material_stacks(st, scaff_g, plinth_g, iron_g, true)
		st.ops_placed.append_array([&"timber_frame", &"external_scaffold", &"scaffold_ladders", &"timber_crane", &"material_stacks"])
		st.door_world_pos = st.wp(62, GROUND_FLOOR_Y, Z1 + 1)
		st.walk_start_world = st.wp(62, 0, 108)
		st.walk_target_world = st.wp(62, GROUND_FLOOR_Y, 56)
		st.floors.append({
			"id": &"ground",
			"name": "Framed Timber Ground Floor",
			"y": st.origin.y + GROUND_FLOOR_Y,
			"rect": Rect2i(st.origin.x + X0 + 4, st.origin.z + Z0 + 4, (X1 - X0) - 8, (Z1 - Z0) - 8),
			"rooms": [&"framed_hall"],
		})
		return

	# --------------------------------------------------------- STAGE 3 & 4: WALL INFILL, WINDOWS, ROOFING & 3-STOREY STAIRS
	var is_complete := stage == STAGE_COMPLETE

	# Exterior wall infill between timber bays (Stage 3 leaves top east upper bays partly open/ragged!)
	for s_idx in range(0, storeys):
		var y_bot := GROUND_FLOOR_Y + s_idx * FLOOR_STEP_H
		var y_top := y_bot + FLOOR_STEP_H - 7  # just beneath wall plate
		for lx in range(X0 + 3, X1 - 2):
			# Skip interior bay post columns
			var on_post := (lx >= X0 + 19 and lx <= X0 + 21) or (lx >= X0 + 38 and lx <= X0 + 40) or (lx >= X0 + 57 and lx <= X0 + 59)
			if on_post:
				continue
			# South facade (skip ground doorway; cut windows in bays!)
			var in_door := s_idx == 0 and lx >= DOOR_X0 - 2 and lx <= DOOR_X1 + 2
			var in_win_s := (lx >= X0 + 6 and lx <= X0 + 15) or (lx >= X0 + 63 and lx <= X0 + 72) or (s_idx > 0 and lx >= X0 + 43 and lx <= X0 + 52)
			var wall_h_s := y_top
			if not is_complete and s_idx == storeys - 1 and lx > X0 + 44:
				wall_h_s = y_bot + 12 + ((lx * 3) % 9)  # ragged unfinished upper masonry courses!
			if not in_door:
				for ly in range(y_bot, wall_h_s + 1):
					if in_win_s and ly >= y_bot + 12 and ly <= y_bot + 24:
						if is_complete:
							var is_sill_or_mull := ly == y_bot + 12 or ly == y_bot + 24 or ly == y_bot + 18 \
								or lx == X0 + 6 or lx == X0 + 15 or lx == X0 + 10 \
								or lx == X0 + 63 or lx == X0 + 72 or lx == X0 + 67 \
								or lx == X0 + 43 or lx == X0 + 52 or lx == X0 + 47
							st.put_g(lx, ly, Z1 - 1, timber_g if is_sill_or_mull else pane_g)
						continue
					st.put_g(lx, ly, Z1 - 1, plaster_g)
			# North facade
			var in_win_n := (lx >= X0 + 25 and lx <= X0 + 34) or (lx >= X0 + 63 and lx <= X0 + 72)
			var wall_h_n := y_top if (is_complete or s_idx < storeys - 1 or lx < X0 + 52) else y_bot + 14 + ((lx * 5) % 8)
			for ly in range(y_bot, wall_h_n + 1):
				if in_win_n and ly >= y_bot + 12 and ly <= y_bot + 24:
					if is_complete:
						st.put_g(lx, ly, Z0 + 1, pane_g)
					continue
				st.put_g(lx, ly, Z0 + 1, plaster_g)

		# West & East facades
		for lz in range(Z0 + 3, Z1 - 2):
			var on_post_z := (lz >= Z0 + 22 and lz <= Z0 + 24) or (lz >= Z0 + 44 and lz <= Z0 + 46)
			if on_post_z:
				continue
			var in_win_side := (lz >= Z0 + 29 and lz <= Z0 + 38)
			var wall_h_e := y_top if (is_complete or s_idx < storeys - 1) else y_bot + 10 + ((lz * 3) % 10)
			for ly in range(y_bot, y_top + 1):
				if in_win_side and ly >= y_bot + 12 and ly <= y_bot + 24:
					if is_complete:
						st.put_g(X0 + 1, ly, lz, pane_g)
					continue
				st.put_g(X0 + 1, ly, lz, plaster_g)
			for ly in range(y_bot, wall_h_e + 1):
				if in_win_side and ly >= y_bot + 12 and ly <= y_bot + 24:
					if is_complete:
						st.put_g(X1 - 1, ly, lz, pane_g)
					continue
				st.put_g(X1 - 1, ly, lz, plaster_g)

	# Pitched Gable Roof + Exposed Unfinished Rafters (Stage 3) vs Complete Shingle/Tile Roof & Chimney (Stage 4)!
	var roof_base := wall_top + 1
	var half_span := (Z1 - Z0) / 2  # 34
	var roof_h := 34
	# Always build full pitched timber rafters & ridge purlin (visible in Stage 3!)
	for rx in range(X0 - 2, X1 + 3, 8):
		var is_gable := rx <= X0 + 1 or rx >= X1 - 2
		# Grounded horizontal eave seat tying rafter foot solidly onto North & South wall plates!
		st.fill_box_g(rx, wall_top, Z0 - 2, rx + 1, roof_base, Z0 + 2, timber_g)
		st.fill_box_g(rx, wall_top, Z1 - 2, rx + 1, roof_base, Z1 + 2, timber_g)
		for dy in range(0, roof_h + 1):
			var inset := mini(half_span, dy)
			var rz_n := Z0 - 2 + inset
			var rz_s := Z1 + 2 - inset
			if rz_n > rz_s:
				break
			st.fill_box_g(rx, roof_base + dy, rz_n, rx + 1, roof_base + dy + 1, rz_n + 1, timber_g)
			st.fill_box_g(rx, roof_base + dy, rz_s - 1, rx + 1, roof_base + dy + 1, rz_s, timber_g)
			if is_gable and dy < roof_h - 1 and is_complete:
				# Solid gable triangle infill on West & East ends
				for lz in range(rz_n + 2, rz_s - 1):
					var gx := X0 + 1 if rx <= X0 + 1 else X1 - 1
					# Small attic gable window on 3rd floor
					var is_gw := dy >= 8 and dy <= 18 and absi(lz - (Z0 + half_span)) <= 4
					st.put_g(gx, roof_base + dy, lz, pane_g if is_gw else plaster_g)
	# Ridge beam & mid purlins tying all rafters cleanly together
	var z_mid := (Z0 + Z1) / 2
	st.fill_box_g(X0 - 2, roof_base + roof_h - 1, z_mid - 1, X1 + 2, roof_base + roof_h + 1, z_mid + 1, timber_g)
	st.fill_box_g(X0 - 2, roof_base + 16, Z0 + 15, X1 + 2, roof_base + 17, Z0 + 16, scaff_g)
	st.fill_box_g(X0 - 2, roof_base + 16, Z1 - 16, X1 + 2, roof_base + 17, Z1 - 15, scaff_g)

	# Roof covering (Stage 3 covers west half X0-2 .. X0+42 leaving east rafters exposed!; Stage 4 covers 100%!)
	var cover_x_end := X1 + 2 if is_complete else X0 + 40
	for dy in range(0, roof_h + 1):
		var inset := mini(half_span, dy)
		var rz_n := Z0 - 3 + inset
		var rz_s := Z1 + 3 - inset
		if rz_n > rz_s:
			break
		for lx in range(X0 - 2, cover_x_end + 1):
			# 2-vox thick overlapping roof slope (100% 6-connected diagonally & orthogonally!)
			st.fill_box_g(lx, roof_base + dy, rz_n, lx, roof_base + dy + 1, rz_n + 1, roof_g)
			st.fill_box_g(lx, roof_base + dy, rz_s - 1, lx, roof_base + dy + 1, rz_s, roof_g)
	# Ridge cap roll over covered span
	st.fill_box_g(X0 - 2, roof_base + roof_h + 1, z_mid - 1, cover_x_end, roof_base + roof_h + 2, z_mid + 1, ridge_g)

	# West Stone Chimney Stack grounded from y=0 straight up above the roof!
	var chim_top := roof_base + roof_h + 10 if is_complete else wall_top + 14
	st.fill_box_ashlar(X0 - 5, 0, z_mid - 5, X0, chim_top, z_mid + 5, plinth_g)
	st.clear_box(X0 - 3, chim_top - 2, z_mid - 3, X0 - 2, chim_top, z_mid + 3)

	if not is_complete:
		# Remaining east-side construction scaffold + ladder + yard stone stack for Stage 3!
		_build_external_scaffolding(st, X0, X1, Z0, Z1, wall_top, scaff_g, plank_g, rope_g, false)
		_build_material_stacks(st, scaff_g, plinth_g, iron_g, false)
		st.ops_placed.append_array([&"partial_walls", &"unfinished_rafters", &"half_roof", &"east_scaffold"])
	else:
		# Finished Entrance Porch Lantern anchored straight into South wall (z=Z1-1..Z1+4) + Warm Lighting!
		st.fill_box_g(DOOR_X1 + 3, 36, Z1 - 1, DOOR_X1 + 5, 37, Z1 + 4, iron_g)
		st.fill_box_g(DOOR_X1 + 4, 33, Z1 + 3, DOOR_X1 + 4, 36, Z1 + 4, iron_g)
		st.put_g(DOOR_X1 + 4, 34, Z1 + 4, lamp_g)
		st.add_light(DOOR_X1 + 4, 34, Z1 + 6, Color("#ffda88"), 1.5, 5.5)
		st.ops_placed.append_array([&"complete_shell", &"pitched_roof", &"stone_chimney", &"entrance_lantern"])

	# --------------------------------------------------------- MULTI-STOREY INTERIOR FLOORS & WALKABLE STAIRCASES (1..3 STOREYS!)
	# Ground floor furnishings kept strictly clear of south doorway & west stair approach!
	# West fireplace hearth tucked into SW corner (x: 27..31, z: 72..84)
	st.fill_box_ashlar(X0 + 3, GROUND_FLOOR_Y, 72, X0 + 7, GROUND_FLOOR_Y + 14, 84, plinth_g)
	st.clear_box(X0 + 5, GROUND_FLOOR_Y + 1, 75, X0 + 7, GROUND_FLOOR_Y + 9, 81)
	if is_complete:
		st.fill_box_g(X0 + 5, GROUND_FLOOR_Y, 76, X0 + 6, GROUND_FLOOR_Y + 1, 80, &"ember")
		st.add_light(X0 + 9, GROUND_FLOOR_Y + 8, 78, Color("#ff9844"), 1.5, 6.0)
	# South-east ground floor shop counter/bench (x: 78..95, z: 72..80)
	st.fill_box_g(78, GROUND_FLOOR_Y, 72, 95, GROUND_FLOOR_Y + 9, 78, timber_g)

	st.floors.append({
		"id": &"ground",
		"storey": 1,
		"name": "Ground Hall",
		"y": st.origin.y + GROUND_FLOOR_Y,
		"rect": Rect2i(st.origin.x + X0 + 4, st.origin.z + Z0 + 4, (X1 - X0) - 8, (Z1 - Z0) - 8),
		"rooms": [&"hall", &"hearth_room"],
	})
	st.add_slot(&"entry", &"ground_foyer", 62, GROUND_FLOOR_Y, 76, Vector3i(0, 0, -1), &"ground", &"hall")
	st.add_slot(&"work", &"ground_counter", 86, GROUND_FLOOR_Y, 66, Vector3i(0, 0, 1), &"ground", &"hall")

	if storeys >= 2:
		var f2_y := GROUND_FLOOR_Y + FLOOR_STEP_H  # 46 (slab at y=44..45)
		# Stair Flight 1: Ground (y=6) -> Second (y=46), rising West->East (x: 39..83, z: 28..43, width=16)
		var stair1 := _build_stair_flight(st, 39, 28, GROUND_FLOOR_Y, f2_y, 1, plank_g, timber_g, &"ground", &"second")
		st.stair_links.append(stair1)
		st.anchors[&"stair_1_to_2"] = stair1
		# Safety handrail grounded on solid Floor 2 slab at z=45 (outside cleared stairwell z=27..44!)
		st.fill_box_g(36, f2_y, 45, 83, f2_y + 1, 45, timber_g)
		for rx in range(36, 84, 8):
			st.fill_box_g(rx, f2_y, 45, rx, f2_y + 9, 45, timber_g)
		st.fill_box_g(36, f2_y + 9, 45, 83, f2_y + 10, 45, plank_g)
		# Floor 2 solar table along south-west window (x: 30..44, z: 74..82)
		st.fill_box_g(30, f2_y, 75, 44, f2_y + 9, 82, timber_g)
		if is_complete:
			st.put_g(37, f2_y + 10, 78, lamp_g)
			st.add_light(37, f2_y + 14, 78, Color("#ffe090"), 1.3, 5.5)
		st.floors.append({
			"id": &"second",
			"storey": 2,
			"name": "Second-Storey Solar",
			"y": st.origin.y + f2_y,
			"rect": Rect2i(st.origin.x + X0 + 4, st.origin.z + Z0 + 4, (X1 - X0) - 8, (Z1 - Z0) - 8),
			"rooms": [&"solar", &"landing"],
		})
		st.add_slot(&"study", &"second_solar_table", 37, f2_y, 70, Vector3i(0, 0, 1), &"second", &"solar")
		st.ops_placed.append(&"stair_ground_to_second")

	if storeys >= 3:
		var f2_y := GROUND_FLOOR_Y + FLOOR_STEP_H       # 46
		var f3_y := GROUND_FLOOR_Y + FLOOR_STEP_H * 2   # 86 (slab at y=84..85)
		# Stair Flight 2 (Switchback!): Second (y=46) -> Third (y=86), rising East->West (x: 83..39, z: 52..67, width=16)
		var stair2 := _build_stair_flight(st, 83, 52, f2_y, f3_y, -1, plank_g, timber_g, &"second", &"third")
		st.stair_links.append(stair2)
		st.anchors[&"stair_2_to_3"] = stair2
		# Safety handrail on north side of Floor 3 stairwell (leaving west top landing x=27..38 wide open!)
		st.fill_box_g(39, f3_y, 50, 86, f3_y + 1, 50, timber_g)
		for rx in range(39, 87, 8):
			st.fill_box_g(rx, f3_y, 50, rx, f3_y + 9, 50, timber_g)
		st.fill_box_g(39, f3_y + 9, 50, 86, f3_y + 10, 50, plank_g)
		# Third-storey vaulted attic study desk & bed along north wall (x: 42..58, z: 26..34) & east wall (x: 82..94, z: 28..42)
		st.fill_box_g(42, f3_y, 26, 58, f3_y + 9, 34, timber_g)
		st.fill_box_g(82, f3_y, 28, 94, f3_y + 5, 42, timber_g)
		st.fill_box_g(83, f3_y + 6, 29, 93, f3_y + 7, 41, &"quilt")
		if is_complete:
			st.put_g(50, f3_y + 10, 30, lamp_g)
			st.add_light(50, f3_y + 14, 30, Color("#ffe090"), 1.4, 5.5)
		st.floors.append({
			"id": &"third",
			"storey": 3,
			"name": "Third-Storey Attic Loft",
			"y": st.origin.y + f3_y,
			"rect": Rect2i(st.origin.x + X0 + 4, st.origin.z + Z0 + 4, (X1 - X0) - 8, (Z1 - Z0) - 8),
			"rooms": [&"attic_loft", &"bedchamber"],
		})
		st.add_slot(&"sleep", &"third_attic_bed", 76, f3_y, 35, Vector3i(1, 0, 0), &"third", &"bedchamber")
		st.add_slot(&"research", &"third_attic_desk", 50, f3_y, 39, Vector3i(0, 0, -1), &"third", &"attic_loft")
		st.ops_placed.append(&"stair_second_to_third_3storey")

	st.door_world_pos = st.wp(62, GROUND_FLOOR_Y, Z1 + 1)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(62, 0, 108)
	st.walk_target_world = st.wp(62, GROUND_FLOOR_Y, 64)


## Builds a capsule-walkable interior staircase rising 40 vox in 9 intermediate steps (riser=4, going=5, width=16)
## and carves a generous open stairwell in the upper floor slab directly overhead.
static func _build_stair_flight(
	st: _BuildCtx, start_x: int, z0: int, y_from: int, y_to: int, dir_x: int,
	plank_g: StringName, timber_g: StringName, from_floor: StringName, to_floor: StringName
) -> Dictionary:
	var z1 := z0 + STAIR_WIDTH - 1
	var steps := 9  # 9 treads + final step onto y_to slab = 10 risers x 4 = 40 vox!
	var well_x0 := start_x - 3 if dir_x > 0 else start_x - steps * STAIR_GOING + 1
	var well_x1 := start_x + steps * STAIR_GOING - 1 if dir_x > 0 else start_x + 3

	# Carve stairwell opening cleanly through destination slab (y_to - 2 .. y_to - 1) and clear headroom!
	st.clear_box(well_x0, y_to - 2, z0 - 1, well_x1, y_to + 32, z1 + 1)

	var path: Array[Vector3i] = []
	var foot_x := start_x - 4 * dir_x
	path.append(st.wp(foot_x, y_from, z0 + STAIR_WIDTH / 2))

	for i in steps:
		var sx0 := start_x + i * STAIR_GOING if dir_x > 0 else start_x - (i + 1) * STAIR_GOING + 1
		var sx1 := sx0 + STAIR_GOING - 1
		var step_top := y_from + (i + 1) * STAIR_RISER - 1
		# Solid timber carriage grounded all the way down to y_from (0 floaters & crisp shadow!)
		st.fill_box_g(sx0, y_from, z0, sx1, step_top - 1, z1, timber_g)
		st.fill_box_g(sx0, step_top, z0, sx1, step_top, z1, plank_g)
		# Clear walk headroom directly above this tread
		st.clear_box(sx0, step_top + 1, z0, sx1, step_top + 30, z1)
		path.append(st.wp((sx0 + sx1) / 2, step_top + 1, z0 + STAIR_WIDTH / 2))

	var top_x := start_x + steps * STAIR_GOING + 4 if dir_x > 0 else start_x - steps * STAIR_GOING - 4
	path.append(st.wp(top_x, y_to, z0 + STAIR_WIDTH / 2))

	return {
		"from_floor": from_floor,
		"to_floor": to_floor,
		"foot": st.wp(foot_x, y_from, z0 + STAIR_WIDTH / 2),
		"top": st.wp(top_x, y_to, z0 + STAIR_WIDTH / 2),
		"dir": Vector3i(dir_x, 0, 0),
		"well": Rect2i(st.origin.x + well_x0, st.origin.z + z0 - 1, well_x1 - well_x0 + 1, STAIR_WIDTH + 2),
		"width": STAIR_WIDTH,
		"riser": STAIR_RISER,
		"going": STAIR_GOING,
		"path": path,
	}


## Authentic external timber scaffolding: grounded vertical standards, horizontal ledgers, putlogs tying into
## building posts, plank catwalks, diagonal braces, and grounded wooden ladders (0 floaters!).
static func _build_external_scaffolding(
	st: _BuildCtx, x0: int, x1: int, z0: int, z1: int, wall_top: int,
	scaff_g: StringName, plank_g: StringName, rope_g: StringName, full_wrap: bool
) -> void:
	var levels: Array[int] = []
	var ly := 22
	while ly <= wall_top + 6:
		levels.append(ly)
		ly += 24
	if levels.is_empty():
		levels.append(22)
	var sc_top := levels[levels.size() - 1] + 10

	# East scaffold run (present in Stage 2 AND Stage 3!)
	var ex_in := x1 + 1
	var ex_out := x1 + 9
	var ez_posts: Array[int] = [z0, z0 + 22, z0 + 44, z1 - 2]
	for pz: int in ez_posts:
		# Outer grounded vertical standard pole (2x2 from y=0..sc_top)
		st.fill_box_g(ex_out, 0, pz, ex_out + 1, sc_top, pz + 1, scaff_g)
		# Putlog tie-beams tying standard into building wall posts at every catwalk level!
		for lvl: int in levels:
			st.fill_box_g(x1 - 1, lvl, pz, ex_out + 1, lvl + 1, pz + 1, scaff_g)
			st.put_g(ex_out, lvl + 1, pz, rope_g)
	for lvl: int in levels:
		# Horizontal ledger + plank catwalk deck + safety guardrail
		st.fill_box_g(ex_out, lvl, z0, ex_out + 1, lvl + 1, z1, scaff_g)
		st.fill_box_g(ex_in, lvl + 1, z0, ex_out, lvl + 1, z1, plank_g)
		st.fill_box_g(ex_out + 1, lvl + 10, z0, ex_out + 1, lvl + 11, z1, scaff_g)
	# Grounded wooden ladder leaning against East scaffold (z = z0 + 10..z0 + 16)
	_build_wooden_ladder(st, ex_out + 2, z0 + 10, levels[levels.size() - 1] + 4, true, scaff_g, plank_g)

	if not full_wrap:
		return

	# South scaffold run (split neatly around front doorway steps x: 46..78 so entry stays clear!)
	var sz_in := z1 + 1
	var sz_out := z1 + 9
	for side_xs: Array in [[x0, x0 + 19, x0 + 24], [x1 - 24, x1 - 19, x1 - 2]]:
		var xa: int = int(side_xs[0])
		var xb: int = int(side_xs[side_xs.size() - 1])
		for px: int in side_xs:
			st.fill_box_g(px, 0, sz_out, px + 1, sc_top, sz_out + 1, scaff_g)
			for lvl: int in levels:
				st.fill_box_g(px, lvl, z1 - 1, px + 1, lvl + 1, sz_out + 1, scaff_g)
				st.put_g(px, lvl + 1, sz_out, rope_g)
		for lvl: int in levels:
			st.fill_box_g(xa, lvl, sz_out, xb + 1, lvl + 1, sz_out + 1, scaff_g)
			st.fill_box_g(xa, lvl + 1, sz_in, xb + 1, lvl + 1, sz_out, plank_g)
			st.fill_box_g(xa, lvl + 10, sz_out + 1, xb + 1, lvl + 11, sz_out + 1, scaff_g)
	# Front South-West grounded ladder climbing the south scaffold!
	_build_wooden_ladder(st, x0 + 8, sz_out + 2, levels[levels.size() - 1] + 4, false, scaff_g, plank_g)

	# West scaffold run
	var wx_out := x0 - 10
	var wx_in := x0 - 1
	for pz: int in ez_posts:
		st.fill_box_g(wx_out, 0, pz, wx_out + 1, sc_top, pz + 1, scaff_g)
		for lvl: int in levels:
			st.fill_box_g(wx_out, lvl, pz, x0 + 1, lvl + 1, pz + 1, scaff_g)
	for lvl: int in levels:
		st.fill_box_g(wx_out, lvl, z0, wx_out + 1, lvl + 1, z1, scaff_g)
		st.fill_box_g(wx_out + 1, lvl + 1, z0, wx_in, lvl + 1, z1, plank_g)
		st.fill_box_g(wx_out, lvl + 10, z0, wx_out, lvl + 11, z1, scaff_g)


## Builds a 100% 6-connected vertical wooden builder's ladder anchored into the ground & tied to scaffold.
static func _build_wooden_ladder(
	st: _BuildCtx, bx: int, bz: int, top_y: int, along_z: bool,
	rail_g: StringName, rung_g: StringName
) -> void:
	if along_z:
		# Twin stiles at bz and bz + 6, tied back into bx - 1 every 12 vox
		st.fill_box_g(bx, 0, bz, bx, top_y, bz, rail_g)
		st.fill_box_g(bx, 0, bz + 6, bx, top_y, bz + 6, rail_g)
		for ry in range(3, top_y, 5):
			st.fill_box_g(bx, ry, bz + 1, bx, ry, bz + 5, rung_g)
		for ty in range(12, top_y, 24):
			st.put_g(bx - 1, ty, bz, rail_g)
			st.put_g(bx - 1, ty, bz + 6, rail_g)
	else:
		st.fill_box_g(bx, 0, bz, bx, top_y, bz, rail_g)
		st.fill_box_g(bx + 6, 0, bz, bx + 6, top_y, bz, rail_g)
		for ry in range(3, top_y, 5):
			st.fill_box_g(bx + 1, ry, bz, bx + 5, ry, bz, rung_g)
		for ty in range(12, top_y, 24):
			st.put_g(bx, ty, bz - 1, rail_g)
			st.put_g(bx + 6, ty, bz - 1, rail_g)


## Builds a grounded rooftop timber hoist/crane arm with counter-brace & hanging rope + iron hook (0 floaters!).
static func _build_timber_crane(
	st: _BuildCtx, px: int, base_y: int, pz: int,
	timber_g: StringName, scaff_g: StringName, rope_g: StringName, iron_g: StringName
) -> void:
	var mast_top := base_y + 22
	# Heavy mast post sitting directly on corner timber post
	st.fill_box_g(px, base_y, pz, px + 2, mast_top, pz + 2, timber_g)
	# Cantilever jib boom extending south-east by 14 vox (2x2 beam + diagonal knee brace!)
	st.fill_box_g(px, mast_top - 2, pz, px + 14, mast_top - 1, pz + 1, scaff_g)
	for k in range(0, 10):
		st.fill_box_g(px + 2 + k, mast_top - 11 + k, pz, px + 3 + k, mast_top - 10 + k, pz + 1, timber_g)
	# Hanging hoist rope & iron pulley hook + suspended timber beam (continuously 6-connected down from boom!)
	var hx := px + 13
	st.fill_box_g(hx, mast_top - 18, pz, hx, mast_top - 2, pz, rope_g)
	st.fill_box_g(hx - 1, mast_top - 20, pz, hx + 1, mast_top - 18, pz + 1, iron_g)


## Stacks of delivered fresh-oak logs, dressed stone blocks & iron fittings on the construction yard.
static func _build_material_stacks(
	st: _BuildCtx, scaff_g: StringName, stone_g: StringName, iron_g: StringName, include_west: bool
) -> void:
	# South-East stone block stack (x: 88..106, z: 102..112)
	st.fill_box_ashlar(88, 0, 102, 106, 5, 110, stone_g)
	st.fill_box_ashlar(91, 6, 103, 103, 9, 109, stone_g)
	# Iron supply crate beside stone stack
	st.fill_box_g(108, 0, 104, 113, 5, 109, iron_g)
	if include_west:
		# South-West stacked timber beams (x: 10..28, z: 104..112) clear of south ladder
		for row in range(0, 3):
			for col in range(0, 4 - row):
				var bz := 104 + row + col * 2
				st.fill_box_g(10, row * 2, bz, 28, row * 2 + 1, bz + 1, scaff_g)


# ===================================================================== Internal Context & 4-Way Transform

class _BuildCtx extends RefCounted:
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
	var walk_start_world: Vector3i = Vector3i.ZERO
	var walk_target_world: Vector3i = Vector3i.ZERO
	var floors: Array[Dictionary] = []
	var stair_links: Array[Dictionary] = []
	var room_slots: Dictionary = {}
	var anchors: Dictionary = {}
	var lights: Array[Dictionary] = []
	var ops_placed: Array[StringName] = []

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

	func put(lx: int, ly: int, lz: int, id: int) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, id)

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

	func clear_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put(x, y, z, 0)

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

	func add_slot(kind: StringName, id: StringName, lx: int, ly: int, lz: int, facing_dir: Vector3i, floor_id: StringName, room_id: StringName) -> void:
		if not room_slots.has(kind):
			room_slots[kind] = []
		(room_slots[kind] as Array).append({
			"id": id,
			"kind": kind,
			"pos": wp(lx, ly, lz),
			"facing": facing_dir,
			"floor": floor_id,
			"room": room_id,
		})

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
			"stage": int(plan["stage"]),
			"stage_name": plan["stage_name"],
			"storeys": int(plan["storeys"]),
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
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"floors": floors,
			"stair_links": stair_links,
			"room_slots": room_slots,
			"anchors": anchors,
			"lights": lights,
			"ops_placed": ops_placed,
		}
		res["hash"] = StagedConstruction._compute_world_hash(vol, origin, lot, res)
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


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Rect2i:
	var p0 := _rot_world_pt(Vector3i(r.position.x, s_origin.y, r.position.y), s_origin, canon_lot, d_origin, facing)
	var p1 := _rot_world_pt(Vector3i(r.position.x + r.size.x - 1, s_origin.y, r.position.y + r.size.y - 1), s_origin, canon_lot, d_origin, facing)
	var x0 := mini(p0.x, p1.x)
	var z0 := mini(p0.z, p1.z)
	return Rect2i(x0, z0, maxi(p0.x, p1.x) - x0 + 1, maxi(p0.z, p1.z) - z0 + 1)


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
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var new_floors: Array[Dictionary] = []
	for fl: Dictionary in res["floors"]:
		var nf := fl.duplicate(true)
		nf["y"] = d_origin.y + (int(fl["y"]) - s_origin.y)
		nf["rect"] = _rot_rect(fl["rect"], s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out["floors"] = new_floors

	var new_stairs: Array[Dictionary] = []
	for sl: Dictionary in res["stair_links"]:
		var ns := sl.duplicate(true)
		ns["foot"] = _rot_world_pt(sl["foot"], s_origin, canon_lot, d_origin, facing)
		ns["top"] = _rot_world_pt(sl["top"], s_origin, canon_lot, d_origin, facing)
		ns["dir"] = _rot_dir(sl["dir"], facing)
		ns["well"] = _rot_rect(sl["well"], s_origin, canon_lot, d_origin, facing)
		var npath: Array[Vector3i] = []
		for pt: Vector3i in sl["path"]:
			npath.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
		ns["path"] = npath
		new_stairs.append(ns)
	out["stair_links"] = new_stairs

	var new_slots := {}
	for sk in res["room_slots"]:
		var arr: Array = []
		for s: Dictionary in res["room_slots"][sk]:
			var ns := s.duplicate(true)
			ns["pos"] = _rot_world_pt(s["pos"], s_origin, canon_lot, d_origin, facing)
			ns["facing"] = _rot_dir(s["facing"], facing)
			arr.append(ns)
		new_slots[sk] = arr
	out["room_slots"] = new_slots

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		elif ak == &"stair_1_to_2" and new_stairs.size() >= 1:
			new_anchors[ak] = new_stairs[0]
		elif ak == &"stair_2_to_3" and new_stairs.size() >= 2:
			new_anchors[ak] = new_stairs[1]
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
		"stage": int(res["stage"]),
		"storeys": int(res["storeys"]),
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"floor_count": (res["floors"] as Array).size(),
		"stair_count": (res["stair_links"] as Array).size(),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
