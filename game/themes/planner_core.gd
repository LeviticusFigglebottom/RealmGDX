class_name ThemePlannerCore
extends RefCounted
## Theme-Agnostic Settlement, Building, Economy, Rule/Surface, Polity/Migration, Ritual,
## Dialogue, Quest, and Multiplayer-Ready Session Engine.
## Consumes ONLY role tokens, active ThemePack data, ThemeOpRegistry plugins, canonical
## RealmRng, CommandBus/CommandOps/PlayerSlots, and SaveGame Format-3 envelopes.

const CORE_RULE_MECHANICS := {
	"rule_hearth_sanctity": {
		"id": "rule_hearth_sanctity",
		"price_mult_by_role": {"fuel": 1.15, "food": 0.95},
		"unrest_delta": -0.06,
		"migration_delta": -0.05,
		"sanction_severity": 2,
		"violation_deed": "deed.Desecrate",
	},
	"rule_seasonal_harvest": {
		"id": "rule_seasonal_harvest",
		"price_mult_by_role": {"food": 1.12, "textile": 1.08},
		"unrest_delta": 0.04,
		"migration_delta": 0.08,
		"sanction_severity": 1,
		"violation_deed": "deed.Poach",
	},
	"rule_kin_oath": {
		"id": "rule_kin_oath",
		"price_mult_by_role": {"tools": 1.10, "prestige": 1.20},
		"unrest_delta": -0.09,
		"migration_delta": -0.02,
		"sanction_severity": 3,
		"violation_deed": "deed.Betray",
	},
}

const SESSION_COMMANDS := [
	[&"theme_trade", ["offer_index", "offer_qty", "request_index"]],
	[&"theme_switch", ["theme_id"]],
	[&"theme_observe_rule", ["rule_id"]],
	[&"theme_break_rule", ["rule_id"]],
	[&"theme_accept_quest", ["quest_id"]],
	[&"theme_resolve_quest", ["quest_id"]],
]


# ===================================================================== 1. Voxel Building & Settlement Planner

static func plan_building(
	pack: Dictionary,
	structure_role_or_id: String,
	plan_seed: int,
	facing: Vector3i = Vector3i(0, 0, 1),
	site_label: String = ""
) -> Dictionary:
	var bp := ThemeRegistry.resolve_structure_for_role(pack, structure_role_or_id)
	if bp.is_empty():
		return {"ok": false, "error": "unknown_structure:%s" % structure_role_or_id}
	var lot_arr: Array = bp.get("lot_size", [96, 72, 96])
	var lot := Vector3i(int(lot_arr[0]), int(lot_arr[1]), int(lot_arr[2]))
	var q_facing := ThemeOpRegistry.quantize_facing(facing)
	var rot_steps := ThemeOpRegistry.facing_to_rot_steps(q_facing)
	var rot_lot := Vector3i(lot.z, lot.y, lot.x) if (rot_steps & 1) == 1 else lot
	var ops_out: Array[Dictionary] = []
	for op_v: Variant in (bp.get("ops", []) as Array):
		ops_out.append((op_v as Dictionary).duplicate(true))

	return {
		"ok": true,
		"theme_id": String(pack.get("id", "")),
		"type_id": String(bp.get("id", structure_role_or_id)),
		"role": String(bp.get("role", structure_role_or_id)),
		"display_name": String(bp.get("name", structure_role_or_id)),
		"blurb": String(bp.get("blurb", "")),
		"seed": plan_seed,
		"facing": q_facing,
		"rot_steps": rot_steps,
		"site_label": site_label,
		"lot_size": lot,
		"rotated_lot_size": rot_lot,
		"ground_y": int(bp.get("ground_y", ThemeOpRegistry.GROUND_PAD_DEPTH)),
		"ops": ops_out,
	}


static func plan_settlement(pack: Dictionary, world_seed: int, origin: Vector3i = Vector3i.ZERO) -> Dictionary:
	var roles := ThemeRegistry.REQUIRED_STRUCTURE_ROLES
	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
	]
	var offsets: Array[Vector3i] = [
		Vector3i(0, 0, 0),
		Vector3i(120, 0, 0),
		Vector3i(240, 0, 0),
	]
	var lots: Array[Dictionary] = []
	for i in roles.size():
		var b_seed := RealmRng.draw_int_range(world_seed, 200 + i, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, i, 0, 1000, 999999)
		var plan := plan_building(pack, roles[i], b_seed, facings[i % facings.size()], "lot_%d" % i)
		if not bool(plan.get("ok", false)):
			return {"ok": false, "error": String(plan.get("error", "settlement_plan_failed"))}
		lots.append({
			"role": roles[i],
			"origin": origin + offsets[i % offsets.size()],
			"plan": plan,
		})
	return {
		"ok": true,
		"theme_id": String(pack.get("id", "")),
		"world_seed": world_seed,
		"lots": lots,
	}


## Build a planned structure directly into a canonical `VoxelVolume` (allocates one if null).
static func build_structure_in_volume(
	vol: VoxelVolume,
	plan: Dictionary,
	pack: Dictionary,
	op_registry: ThemeOpRegistry,
	origin: Vector3i = Vector3i.ZERO
) -> Dictionary:
	if not bool(plan.get("ok", false)):
		return {"ok": false, "error": "invalid_plan"}
	var lot: Vector3i = plan.get("lot_size", Vector3i(96, 72, 96))
	var facing: Vector3i = plan.get("facing", Vector3i(0, 0, 1))
	var rot_lot: Vector3i = plan.get("rotated_lot_size", lot)
	var gy := int(plan.get("ground_y", ThemeOpRegistry.GROUND_PAD_DEPTH))

	var target_vol := vol
	if not is_instance_valid(target_vol):
		target_vol = VoxelVolume.new()
		target_vol.create(origin + rot_lot)

	var canvas := ThemeOpRegistry.VoxelCanvas.new(target_vol, lot, origin, facing, int(plan["seed"]), gy)
	canvas.load_theme_palette(pack.get("palettes", {}))

	var op_reports: Array[Dictionary] = []
	var ops: Array = plan.get("ops", [])
	for idx in ops.size():
		var step: Dictionary = ops[idx]
		var op_id := StringName(String(step.get("op", "")))
		var step_params: Dictionary = (step.get("params", {}) as Dictionary).duplicate(true)
		var ctx := {
			"canvas": canvas,
			"origin": origin,
			"params": step_params,
			"seed": int(plan["seed"]) ^ (idx * 2654435761),
			"pack": pack,
			"plan": plan,
			"registry": op_registry,
		}
		var rep := op_registry.execute_op(op_id, ctx)
		op_reports.append(rep)
		if not bool(rep.get("ok", false)):
			return {
				"ok": false,
				"error": String(rep.get("error", "op_failed")),
				"failed_op": String(op_id),
				"op_reports": op_reports,
			}

	var door_pos: Vector3i = canvas.anchors.get("door", canvas.local_to_world(lot.x / 2, gy + 1, lot.z - 1))
	var interior_pos: Vector3i = canvas.anchors.get("interior", canvas.local_to_world(lot.x / 2, gy + 1, lot.z / 2))
	var walk_start: Vector3i = canvas.anchors.get("walk_start", canvas.local_to_world(lot.x / 2, gy + 1, lot.z - 5))
	var walk_target: Vector3i = canvas.anchors.get("walk_target", interior_pos)

	return {
		"ok": true,
		"type_id": String(plan["type_id"]),
		"role": String(plan.get("role", "")),
		"theme_id": String(pack.get("id", "")),
		"facing": canvas.facing,
		"rot_steps": canvas.rot_steps,
		"origin": origin,
		"lot_size": lot,
		"rotated_lot_size": canvas.rotated_lot_size,
		"ground_y": origin.y + gy,
		"volume": target_vol,
		"palette": canvas.palette,
		"canvas": canvas,
		"voxels_written": canvas.voxels_written,
		"live_voxels": canvas.live_voxel_count(),
		"out_of_bounds_attempts": canvas.out_of_bounds_attempts,
		"voxel_hash": canvas.compute_voxel_hash(),
		"role_counts": canvas.role_counts.duplicate(true),
		"lights": canvas.lights.duplicate(true),
		"anchors": canvas.anchors.duplicate(true),
		"door_world_pos": door_pos,
		"door_facing": canvas.facing,
		"interior_world_pos": interior_pos,
		"walk_start_world": walk_start,
		"walk_target_world": walk_target,
		"op_reports": op_reports,
	}


## Build into a `VoxelVolume` and import cleanly into a live `VoxelWorld` GDExtension instance.
static func build_structure_in_world(
	vw: Object,
	plan: Dictionary,
	pack: Dictionary,
	op_registry: ThemeOpRegistry,
	origin: Vector3i = Vector3i(0, 0, 0)
) -> Dictionary:
	if vw == null:
		return {"ok": false, "error": "null_voxel_world"}
	var res := build_structure_in_volume(null, plan, pack, op_registry, Vector3i.ZERO)
	if not bool(res.get("ok", false)):
		return res
	var vol: VoxelVolume = res["volume"]
	var pal: VoxelPalette = res["palette"]
	var entries: Array = pal.get("_entries")
	for mid in range(1, entries.size()):
		var e: Array = entries[mid]
		vw.call("set_material", mid, e[0], float(e[1]), bool(e[2]), float(e[3]))
	vw.call("import_volume", vol, origin)
	res["world"] = vw
	res["world_origin"] = origin
	return res


# ===================================================================== 2. Rule Surface Engine

static func evaluate_rule_surfaces(active_rule_ids: Array, pack: Dictionary) -> Dictionary:
	var pol_dom: Dictionary = pack.get("policies", {})
	var by_core: Dictionary = pol_dom.get("by_core_rule", {})
	var rule_term := String(pol_dom.get("rule_term", "rule"))
	var rule_plural := String(pol_dom.get("rule_plural", "rules"))

	var price_mults: Dictionary = {}
	var unrest_delta := 0.0
	var migration_delta := 0.0
	var total_severity := 0
	var surfaced: Array[Dictionary] = []

	for rid_v: Variant in active_rule_ids:
		var rid := String(rid_v)
		if not CORE_RULE_MECHANICS.has(rid):
			continue
		var mech: Dictionary = CORE_RULE_MECHANICS[rid]
		var themed: Dictionary = by_core.get(rid, {})
		var p_by_role: Dictionary = mech["price_mult_by_role"]
		for role_k: Variant in p_by_role.keys():
			var rk := String(role_k)
			price_mults[rk] = float(price_mults.get(rk, 1.0)) * float(p_by_role[rk])
		unrest_delta += float(mech["unrest_delta"])
		migration_delta += float(mech["migration_delta"])
		total_severity += int(mech["sanction_severity"])

		surfaced.append({
			"core_rule_id": rid,
			"themed_id": String(themed.get("id", rid)),
			"title": String(themed.get("title", rid)),
			"category": rule_term,
			"world_surface": String(themed.get("world_surface", "")),
			"enforcer_role": String(themed.get("enforcer_role", "")),
			"proclamation": String(themed.get("proclamation", "")),
			"violation_deed": String(mech["violation_deed"]),
			"sanction_severity": int(mech["sanction_severity"]),
		})

	return {
		"ok": true,
		"theme_id": String(pack.get("id", "")),
		"rule_term": rule_term,
		"rule_plural": rule_plural,
		"mechanics": {
			"price_mult_by_role": price_mults,
			"unrest_delta": unrest_delta,
			"migration_delta": migration_delta,
			"total_severity": total_severity,
		},
		"surfaced_rules": surfaced,
	}


# ===================================================================== 3. Polity & Migration Engine

static func create_polities(pack: Dictionary, world_seed: int, count: int = 4) -> Array[Dictionary]:
	var pdom: Dictionary = pack.get("polities", {})
	var cfg: Dictionary = pdom.get("config", {})
	var names: Array = pdom.get("polity_names", ["Polity A", "Polity B", "Polity C", "Polity D"])
	var leaders: Array = pdom.get("leader_names", ["Leader 1", "Leader 2", "Leader 3", "Leader 4"])
	var place_pool: Array = pdom.get("place_names", ["Site Alpha", "Site Beta", "Site Gamma", "Site Delta"])
	var polity_term := String(cfg.get("polity_term", "polity"))
	var leader_term := String(cfg.get("leader_term", "leader"))
	var gov_kind := String(cfg.get("government_kind", "council"))

	var out: Array[Dictionary] = []
	for i in count:
		var sx := RealmRng.draw_int_range(world_seed, 100 + i, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 0, 0, -40, 40)
		var sz := RealmRng.draw_int_range(world_seed, 100 + i, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 0, 1, -40, 40)
		var pop := RealmRng.draw_int_range(world_seed, 100 + i, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 0, 2, 45, 160)
		out.append({
			"id": 500 + i,
			"name": String(names[i % names.size()]),
			"polity_term": polity_term,
			"government_kind": gov_kind,
			"leader_title": leader_term,
			"leader_name": String(leaders[i % leaders.size()]),
			"home_place": String(place_pool[i % place_pool.size()]),
			"x": sx,
			"z": sz,
			"population": pop,
			"relocations": 0,
			"fission_events": 0,
		})
	return out


static func step_polity_migration(
	polities: Array[Dictionary],
	pack: Dictionary,
	world_seed: int,
	seasons: int = 12
) -> Dictionary:
	var pdom: Dictionary = pack.get("polities", {})
	var cfg: Dictionary = pdom.get("config", {})
	var migration_bias := clampf(float(cfg.get("migration_bias", 0.2)), 0.0, 1.0)
	var fission_thr := clampf(float(cfg.get("fission_threshold", 0.9)), 0.1, 1.0)
	var places: Array = pdom.get("place_names", ["Site A", "Site B", "Site C", "Site D"])

	var state: Array[Dictionary] = []
	for p: Dictionary in polities:
		state.append(p.duplicate(true))

	var total_moves := 0
	var total_fissions := 0
	var log_entries: Array[Dictionary] = []

	for season in range(seasons):
		for idx in state.size():
			var pol: Dictionary = state[idx]
			var pid := int(pol["id"])
			var move_p := 0.05 + migration_bias * 0.70
			if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_DEM_MIGRATION, season, 0, move_p):
				var dx := RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_DEM_MIGRATION, season, 1, -12, 12)
				var dz := RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_DEM_MIGRATION, season, 2, -12, 12)
				if dx == 0 and dz == 0:
					dx = 4
				pol["x"] = int(pol["x"]) + dx
				pol["z"] = int(pol["z"]) + dz
				pol["relocations"] = int(pol["relocations"]) + 1
				var next_place := String(places[(idx + int(pol["relocations"])) % places.size()])
				pol["home_place"] = next_place
				total_moves += 1
				log_entries.append({
					"season": season,
					"polity_id": pid,
					"polity_name": String(pol["name"]),
					"event": "relocated",
					"place": next_place,
				})
				var fission_roll := RealmRng.draw_f01(world_seed, pid, RealmRng.STREAM_DEM_MIGRATION, season, 3)
				if int(pol["population"]) >= 95 and fission_roll > fission_thr:
					pol["fission_events"] = int(pol["fission_events"]) + 1
					pol["population"] = int(pol["population"]) - 20
					total_fissions += 1

	return {
		"ok": true,
		"theme_id": String(pack.get("id", "")),
		"migration_bias": migration_bias,
		"seasons": seasons,
		"total_relocations": total_moves,
		"total_fissions": total_fissions,
		"polities": state,
		"log": log_entries,
	}


# ===================================================================== 4. Substance / Ritual School Gate

static func evaluate_ritual_cast(
	substance_token: String,
	form_token: String,
	pack: Dictionary,
	caster_skill: int = 25
) -> Dictionary:
	var sub := ThemeRegistry.normalize_substance_token(substance_token)
	var mdom: Dictionary = pack.get("magic", {})
	var allowed_raw: Array = mdom.get("allowed_substances", [])
	var allowed: Array[String] = []
	for a: Variant in allowed_raw:
		allowed.append(ThemeRegistry.normalize_substance_token(String(a)))

	if not allowed.has(sub):
		return {
			"ok": false,
			"allowed": false,
			"error": "substance_unavailable_in_theme:%s" % sub,
			"substance": sub,
			"theme_id": String(pack.get("id", "")),
			"allowed_substances": allowed,
		}

	var schools: Dictionary = mdom.get("schools", {})
	var school_info: Dictionary = schools.get(sub, {})
	var forms: Dictionary = mdom.get("forms", {})
	var form_info: Dictionary = forms.get(form_token, {"name": form_token, "verb": "channel"})
	var resource_name := String(mdom.get("resource_name", "will"))
	var base_cost := int(school_info.get("base_cost", 12))
	var eff_cost := maxi(3, base_cost - caster_skill / 12)

	return {
		"ok": true,
		"allowed": true,
		"theme_id": String(pack.get("id", "")),
		"substance": sub,
		"school_name": String(school_info.get("school", sub)),
		"practitioner": String(school_info.get("practitioner", "adept")),
		"form_name": String(form_info.get("name", form_token)),
		"ritual_title": "%s %s" % [String(school_info.get("school", sub)), String(form_info.get("name", form_token))],
		"instrument": String(school_info.get("instrument", "focus")),
		"resource_name": resource_name,
		"cost": eff_cost,
	}


# ===================================================================== 5. Dialogue & Quest Presenters

static func generate_dialogue_line(
	pack: Dictionary,
	topic: String,
	context: Dictionary,
	world_seed: int,
	line_index: int
) -> String:
	var ddom: Dictionary = pack.get("dialogue", {})
	var templates_by_topic: Dictionary = ddom.get("templates", {})
	var pool: Array = templates_by_topic.get(topic, templates_by_topic.get("greeting", ["..."]))
	var tpl := String(RealmRng.pick_from(pool, world_seed, 700 + line_index, RealmRng.STREAM_CNT_TEXT, line_index, 0))
	return _fill_tokens(tpl, pack, context, world_seed, line_index)


static func generate_quest_brief(
	pack: Dictionary,
	situation_kind: String,
	good_role: String,
	context: Dictionary,
	world_seed: int,
	quest_index: int
) -> Dictionary:
	var qdom: Dictionary = pack.get("quests", {})
	var kinds: Dictionary = qdom.get("kinds", {})
	var kspec: Dictionary = kinds.get(situation_kind, kinds.get("shortage", {}))
	var titles: Array = kspec.get("titles", ["Urgent Matter"])
	var briefs: Array = kspec.get("briefs", ["Aid needed at {place}."])
	var resolutions: Array = kspec.get("approaches", ["resolve directly", "negotiate"])

	var good_row := ThemeRegistry.resolve_good_by_role(pack, good_role)
	var ctx_merged := context.duplicate(true)
	ctx_merged["good"] = String(good_row.get("name", good_role))
	ctx_merged["good_id"] = String(good_row.get("id", good_role))
	ctx_merged["good_unit"] = String(good_row.get("unit", "unit"))

	var title_tpl := String(RealmRng.pick_from(titles, world_seed, 900 + quest_index, RealmRng.STREAM_QST_BEAT, quest_index, 0))
	var brief_tpl := String(RealmRng.pick_from(briefs, world_seed, 900 + quest_index, RealmRng.STREAM_QST_BEAT, quest_index, 1))
	var title := _fill_tokens(title_tpl, pack, ctx_merged, world_seed, quest_index)
	var brief := _fill_tokens(brief_tpl, pack, ctx_merged, world_seed, quest_index + 31)

	return {
		"quest_id": "q_%s_%d" % [situation_kind, quest_index],
		"theme_id": String(pack.get("id", "")),
		"situation_kind": situation_kind,
		"good_role": good_role,
		"good_id": String(ctx_merged["good_id"]),
		"good_name": String(ctx_merged["good"]),
		"title": title,
		"brief": brief,
		"approaches": resolutions.duplicate(),
	}


static func _fill_tokens(tpl: String, pack: Dictionary, ctx: Dictionary, world_seed: int, salt: int) -> String:
	var wt: Dictionary = pack.get("world_terms", {})
	var pdom: Dictionary = pack.get("polities", {})
	var cur: Dictionary = pack.get("currency", {})
	var pol_dom: Dictionary = pack.get("policies", {})
	var mdom: Dictionary = pack.get("magic", {})

	var goods_list: Array = (pack.get("goods", {}) as Dictionary).get("items", [])
	var good_name := String(ctx.get("good", ""))
	if good_name.is_empty() and not goods_list.is_empty():
		var g_pick: Dictionary = RealmRng.pick_from(goods_list, world_seed, 811, RealmRng.STREAM_CNT_TEXT, salt, 2)
		good_name = String(g_pick.get("name", "supply"))

	var speaker_pool: Array = pdom.get("leader_names", ["Speaker"])
	var speaker := String(ctx.get("speaker", RealmRng.pick_from(speaker_pool, world_seed, 812, RealmRng.STREAM_CNT_TEXT, salt, 3)))
	var place_pool: Array = pdom.get("place_names", ["Settlement"])
	var place := String(ctx.get("place", RealmRng.pick_from(place_pool, world_seed, 813, RealmRng.STREAM_CNT_TEXT, salt, 4)))
	var polity_pool: Array = pdom.get("polity_names", ["Polity"])
	var polity := String(ctx.get("polity", RealmRng.pick_from(polity_pool, world_seed, 814, RealmRng.STREAM_CNT_TEXT, salt, 5)))
	var rule_title := String(ctx.get("rule_title", ""))
	if rule_title.is_empty():
		var rmap: Dictionary = pol_dom.get("by_core_rule", {})
		var rkeys: Array = rmap.keys()
		rkeys.sort()
		if not rkeys.is_empty():
			var rk := String(RealmRng.pick_from(rkeys, world_seed, 815, RealmRng.STREAM_CNT_TEXT, salt, 6))
			rule_title = String((rmap[rk] as Dictionary).get("title", rk))

	var numeraire_name := String(cur.get("unit_plural", "measures"))
	if String(cur.get("mode", "")) == "barter" or String(cur.get("numeraire_kind", "")) == "good_role":
		var ng := ThemeRegistry.resolve_good_by_role(pack, String(cur.get("numeraire_role", "food")))
		numeraire_name = String(ng.get("measure_plural", ng.get("name", "measures")))

	var role_map: Dictionary = (pack.get("dialogue", {}) as Dictionary).get("roles", {})
	var role_key := String(ctx.get("speaker_role", "ruler"))
	var role_label := String(role_map.get(role_key, wt.get("leader", "leader")))

	var ritual_label := String(mdom.get("practice_name", "practice"))
	var practitioner := String(mdom.get("practitioner_title", "practitioner"))

	var out := tpl
	var replacements := {
		"{speaker}": speaker,
		"{place}": place,
		"{polity}": polity,
		"{good}": good_name,
		"{numeraire}": numeraire_name,
		"{rule}": rule_title,
		"{rule_term}": String(pol_dom.get("rule_term", "rule")),
		"{role}": role_label,
		"{polity_term}": String(wt.get("polity", "polity")),
		"{leader_term}": String(wt.get("leader", "leader")),
		"{shelter_term}": String(wt.get("shelter", "shelter")),
		"{dwelling_term}": String(wt.get("dwelling", "dwelling")),
		"{shrine_term}": String(wt.get("shrine", "shrine")),
		"{ritual}": ritual_label,
		"{practitioner}": practitioner,
		"{ratio}": String(ctx.get("ratio", "2.00")),
	}
	for k: Variant in replacements.keys():
		out = out.replace(String(k), String(replacements[k]))
	return out


# ===================================================================== 6. CommandBus + SaveGame Format-3 Session

static func ensure_session_ops_registered() -> void:
	for row: Array in SESSION_COMMANDS:
		CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array)


class ThemeSession extends RefCounted:
	## Multiplayer-ready per-slot session built directly on canonical `PlayerSlots`, `CommandBus`,
	## `GameCommand`, and `SaveGame` Format-3 envelopes (ZERO singletons, ZERO var_to_bytes).
	var world_seed: int = 1
	var tick: int = 0
	var active_theme_id: String = ""
	var slots: PlayerSlots = null
	var bus: CommandBus = null
	var _slot_states: Dictionary = {}   # int slot -> Dictionary
	var _active_market: Dictionary = {}
	var last_results: Array[Dictionary] = []

	func _init(p_seed: int = 1, p_theme_id: String = "") -> void:
		ThemePlannerCore.ensure_session_ops_registered()
		world_seed = p_seed
		active_theme_id = p_theme_id
		slots = PlayerSlots.new()
		bus = CommandBus.new(slots)
		bus.sim_sink = Callable(self, "_on_sim_command")

	func join_player(actor_id: int, default_theme_id: String = "", initial_stock: Dictionary = {}, want_slot: int = -1) -> Dictionary:
		var slot := slots.join(actor_id, tick, want_slot)
		var inv: Dictionary = {}
		for i in 8:
			inv[str(i)] = float(initial_stock.get(i, initial_stock.get(str(i), 10.0)))
		var view_theme := default_theme_id if not default_theme_id.is_empty() else active_theme_id
		_slot_states[slot] = {
			"slot": slot,
			"actor_id": actor_id,
			"theme_view": view_theme,
			"currency_balance": 0.0,
			"inventory": inv,
			"polity_standing": {"500": 0, "501": 0},
			"rule_standing": {
				"rule_hearth_sanctity": 0,
				"rule_seasonal_harvest": 0,
				"rule_kin_oath": 0,
			},
			"active_quests": [],
			"completed_quests": [],
			"trade_history": [],
		}
		return {"ok": true, "slot": slot, "actor_id": actor_id}

	func get_player_state(slot: int) -> Dictionary:
		if not _slot_states.has(slot):
			return {}
		return (_slot_states[slot] as Dictionary).duplicate(true)

	func list_slots() -> Array[int]:
		var out: Array[int] = []
		for k: Variant in _slot_states.keys():
			out.append(int(k))
		out.sort()
		return out

	func submit_command(slot: int, actor_id: int, client_seq: int, op: StringName, args: Dictionary = {}) -> String:
		var cmd := GameCommand.make(actor_id, op, args.duplicate(true), slot, client_seq)
		return bus.submit(cmd)

	func flush_tick(market_view: Dictionary) -> Array[Dictionary]:
		_active_market = market_view
		last_results.clear()
		bus.flush()
		tick += 1
		bus.arrival = tick
		return last_results.duplicate(true)

	func _on_sim_command(cmd: GameCommand) -> void:
		var slot := cmd.slot
		if not _slot_states.has(slot):
			last_results.append({"ok": false, "slot": slot, "op": String(cmd.op), "error": "unknown_slot"})
			return
		var st: Dictionary = _slot_states[slot]
		var args: Dictionary = cmd.args
		match cmd.op:
			&"theme_switch":
				st["theme_view"] = String(args.get("theme_id", st["theme_view"]))
				last_results.append({"ok": true, "slot": slot, "op": String(cmd.op), "theme_view": st["theme_view"]})
			&"theme_trade":
				var offer_idx := int(args.get("offer_index", 0))
				var req_idx := int(args.get("request_index", 5))
				var offer_qty := float(args.get("offer_qty", 1.0))
				var tres := BarterPriceEngine.execute_slot_trade(st, _active_market, offer_idx, offer_qty, req_idx, tick)
				tres["slot"] = slot
				tres["op"] = String(cmd.op)
				last_results.append(tres)
			&"theme_accept_quest":
				var qid := String(args.get("quest_id", ""))
				if qid.is_empty():
					last_results.append({"ok": false, "slot": slot, "op": String(cmd.op), "error": "empty_quest_id"})
					return
				var aq: Array = st["active_quests"]
				if not aq.has(qid):
					aq.append(qid)
				last_results.append({"ok": true, "slot": slot, "op": String(cmd.op), "quest_id": qid})
			&"theme_resolve_quest":
				var qid := String(args.get("quest_id", ""))
				var aq: Array = st["active_quests"]
				if not aq.has(qid):
					last_results.append({"ok": false, "slot": slot, "op": String(cmd.op), "error": "quest_not_active"})
					return
				aq.erase(qid)
				(st["completed_quests"] as Array).append(qid)
				var polity_key := String(args.get("polity_id", "500"))
				var pstand: Dictionary = st["polity_standing"]
				pstand[polity_key] = int(pstand.get(polity_key, 0)) + int(args.get("standing_gain", 15))
				last_results.append({"ok": true, "slot": slot, "op": String(cmd.op), "quest_id": qid})
			&"theme_observe_rule":
				var rid := String(args.get("rule_id", "rule_hearth_sanctity"))
				var rstand: Dictionary = st["rule_standing"]
				rstand[rid] = int(rstand.get(rid, 0)) + 10
				last_results.append({"ok": true, "slot": slot, "op": String(cmd.op), "rule_id": rid, "standing": rstand[rid]})
			&"theme_break_rule":
				var rid := String(args.get("rule_id", "rule_hearth_sanctity"))
				var rstand: Dictionary = st["rule_standing"]
				rstand[rid] = int(rstand.get(rid, 0)) - 25
				var pstand: Dictionary = st["polity_standing"]
				pstand["500"] = int(pstand.get("500", 0)) - 15
				last_results.append({"ok": true, "slot": slot, "op": String(cmd.op), "rule_id": rid, "standing": rstand[rid]})
			_:
				last_results.append({"ok": false, "slot": slot, "op": String(cmd.op), "error": "unhandled_op"})

	func export_snapshot() -> Dictionary:
		var slot_map: Dictionary = {}
		for s: int in list_slots():
			slot_map[str(s)] = (_slot_states[s] as Dictionary).duplicate(true)
		return {
			"world_seed": world_seed,
			"tick": tick,
			"active_theme_id": active_theme_id,
			"slots": slot_map,
		}

	func state_hash() -> String:
		return RealmRng.hash_variant(export_snapshot())

	## Serialize full session into a canonical `SaveGame` Format-3 RLMSAVE envelope (ZERO var_to_bytes).
	func save_to_envelope(registry: ThemeRegistry, market_view: Dictionary) -> Dictionary:
		var slot_ids := list_slots()
		var pack := registry.get_pack(active_theme_id) if not active_theme_id.is_empty() else registry.get_active_pack()
		var theme_id := String(pack.get("id", active_theme_id))
		var reg_u64 := int(pack.get("registry_hash_u64", RealmRng.hash_string(theme_id)))
		var sh_u64 := RealmRng.hash_string(state_hash())

		var header := {
			"world_seed": world_seed,
			"tick": tick,
			"theme_id": theme_id,
			"registry_hash": reg_u64,
			"game_build": "realm-theme-session/1",
			"schema_version": 1,
			"knob_table": "default",
			"journal_cursor": bus.journal.size(),
			"player_slot_count": maxi(1, slot_ids.size()),
			"state_hash": sh_u64,
			"save_kind": SaveGame.SAVE_KIND_MANUAL,
			"label": "theme_%s" % theme_id,
		}

		var plyr_sections: Array = []
		var econ_sections: Array = []
		for s: int in slot_ids:
			var st: Dictionary = (_slot_states[s] as Dictionary).duplicate(true)
			plyr_sections.append(SaveGame.slot_section(s, st, 1))
			econ_sections.append(SaveGame.slot_section(s, {
				"currency_balance": float(st.get("currency_balance", 0.0)),
				"trade_count": (st.get("trade_history", []) as Array).size(),
			}, 1))
		econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, {
			"theme_id": theme_id,
			"exchange_mode": String(market_view.get("exchange_mode", "unit")),
			"is_barter": bool(market_view.get("is_barter", false)),
			"settlement": int(market_view.get("settlement", 0)),
			"market_tick": int(market_view.get("tick", 0)),
		}, 1))

		var chunks := [
			SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0]), 2, SaveGame.F_CONTRACT),
			SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_ids), 1, SaveGame.F_CONTRACT),
			SaveGame.make_sectioned_chunk("PLYR", plyr_sections),
			SaveGame.make_sectioned_chunk("ECON", econ_sections),
		]
		return SaveGame.build_envelope(header, chunks)

	## Restore a `ThemeSession` from a canonical `SaveGame` Format-3 RLMSAVE envelope.
	static func restore_from_envelope(data: PackedByteArray) -> Dictionary:
		var env_res := SaveGame.read_envelope(data)
		if not bool(env_res.get("ok", false)):
			return env_res
		var env: Dictionary = env_res["envelope"]
		var hdr: Dictionary = env["header"]
		var by_tag: Dictionary = env["chunks_by_tag"]
		if not by_tag.has("PLYR"):
			return {"ok": false, "error": "missing_PLYR_chunk"}
		var plyr_chunk: Dictionary = by_tag["PLYR"]
		var decoded_slots: Dictionary = plyr_chunk.get("decoded_sections", {})

		var restored := ThemeSession.new(int(hdr["world_seed"]), String(hdr["theme_id"]))
		restored.tick = int(hdr["tick"])
		restored.bus.arrival = restored.tick

		var skeys: Array = decoded_slots.keys()
		skeys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(String(a)) < int(String(b)))
		for sk_v: Variant in skeys:
			var s_idx := int(String(sk_v))
			var row: Dictionary = (decoded_slots[sk_v] as Dictionary).duplicate(true)
			restored.slots.join(int(row.get("actor_id", 1000 + s_idx)), 0, s_idx)
			restored._slot_states[s_idx] = row

		var econ_shared: Dictionary = {}
		if by_tag.has("ECON"):
			var econ_decoded: Dictionary = (by_tag["ECON"] as Dictionary).get("decoded_sections", {})
			econ_shared = econ_decoded.get(str(SaveGame.SHARED_SECTION), {})

		return {
			"ok": true,
			"session": restored,
			"header": hdr,
			"econ_shared": econ_shared,
			"state_hash": restored.state_hash(),
		}
