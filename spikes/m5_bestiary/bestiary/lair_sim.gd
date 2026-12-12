class_name LairSim
extends RefCounted
## World-tier Monster Lair Growth & Raiding Party Simulator for M5 Bestiary v1.
## Reads canonical lairs (`data/monsters/lairs.json`), ecology dynamics (`data/monsters/ecology.json`),
## tribes (`data/monsters/tribes.json`), and sim responses (`data/monsters/sim_responses.json`) via MonsterData.
##
## Guarantees:
##   - Counter-seeded per-lair RNG from `(world_seed, lair_id, day, stream_id)` -> ZERO global RNG calls
##     and 100% bit-identical Save/Load continuation across JSON serialization.
##   - Zero player singletons (`MULTIPLAYER_READY.md`): player discovery/clear records keyed by `player_slot: int`.
##   - Unchecked lairs grow in population/tier/pressure/territory and dispatch MonsterPack raiding Parties
##     targeting valley settlements; clearing a lair halts raids and shrinks threat pressure.

const STAGE_THRESHOLDS := [0.10, 0.35, 0.70, 1.00]
const STAGE_NAMES := ["sign", "occupied", "established", "infested", "overflowing"]

const STREAM_GROWTH := 101
const STREAM_RAID := 202
const STREAM_PARTY := 303
const STREAM_BATTLE := 404

var monster_data: MonsterData
var world_seed: int = 1
var day: int = 0
var next_party_id: int = 1
var next_situation_id: int = 1

# Configurable knobs (defaults mirror data/monsters/ecology.json + docs/MONSTERS.md §9)
var knob_pressure: float = 1.2
var knob_lair_growth: float = 1.25
var knob_raid_rate: float = 1.25
var knob_sim_coupling: float = 1.0
var knob_recolonize_days: int = 1095 # 3 game years (monsters.recolonize_years = 3)

var lairs_by_id: Dictionary = {}              # int lair_id -> Dictionary
var settlements_by_id: Dictionary = {}        # int settlement_id -> Dictionary
var parties_by_id: Dictionary = {}            # int party_id -> Dictionary
var situations: Array[Dictionary] = []

# Strictly per-player-slot ledgers (MULTIPLAYER_READY.md: zero singletons!)
var discovered_lairs_by_slot: Dictionary = {} # int slot -> Array[int]
var cleared_lairs_by_slot: Dictionary = {}    # int slot -> Array[int]


func _init(p_monster_data: MonsterData, p_world_seed: int = 42) -> void:
	monster_data = p_monster_data
	world_seed = p_world_seed


# ------------------------------------------------------------------ Setup Helpers

func register_player_slot(player_slot: int) -> bool:
	if player_slot < 0:
		return false
	if not discovered_lairs_by_slot.has(player_slot):
		discovered_lairs_by_slot[player_slot] = []
	if not cleared_lairs_by_slot.has(player_slot):
		cleared_lairs_by_slot[player_slot] = []
	return true


func mark_lair_discovered(player_slot: int, lair_id: int) -> bool:
	if player_slot < 0 or not lairs_by_id.has(lair_id):
		return false
	register_player_slot(player_slot)
	var arr: Array = discovered_lairs_by_slot[player_slot]
	if lair_id not in arr:
		arr.append(lair_id)
		arr.sort()
	return true


func add_settlement(settlement_id: int, sname: String, pos_km: Vector2, garrison: float = 4.0, walls: float = 1.0, livestock: int = 40, food_stock: int = 120, food_security: float = 0.85) -> Dictionary:
	if not pos_km.is_finite():
		return {"ok": false, "error": "invalid_position"}
	var safe_garrison := maxf(0.0, garrison) if is_finite(garrison) else 0.0
	var safe_walls := maxf(0.0, walls) if is_finite(walls) else 0.0
	var safe_fsec := clampf(food_security, 0.0, 1.0) if is_finite(food_security) else 0.5
	var s := {
		"settlement_id": settlement_id,
		"name": sname,
		"pos_x": snappedf(pos_km.x, 0.001),
		"pos_y": snappedf(pos_km.y, 0.001),
		"garrison": snappedf(safe_garrison, 0.01),
		"walls": snappedf(safe_walls, 0.01),
		"livestock": maxi(0, livestock),
		"food_stock": maxi(0, food_stock),
		"food_security": snappedf(safe_fsec, 0.001),
		"threat_pressure": 0.0,
		"raids_suffered": 0,
		"raids_repelled": 0,
		"palisade_requested": false,
	}
	settlements_by_id[settlement_id] = s
	return s


func add_lair(lair_id: int, species_id: String, lair_kind: String, pos_km: Vector2, initial_pop: int = -1, food_supply: float = 1.15) -> Dictionary:
	if monster_data == null or not monster_data.loaded:
		return {"ok": false, "error": "monster_data_not_loaded"}
	if not pos_km.is_finite():
		return {"ok": false, "error": "invalid_position"}
	var sp := monster_data.resolve_species(species_id)
	if not bool(sp.get("ok", false)):
		return {"ok": false, "error": "invalid_species:" + species_id}
	if not monster_data.lairs.has(lair_kind):
		return {"ok": false, "error": "invalid_lair_kind:" + lair_kind}

	var ldef: Dictionary = monster_data.lairs[lair_kind]
	var world_p: Dictionary = sp.get("world", {})
	var base_cap := int(ldef.get("capacity", 10))
	var cap_mult := float(world_p.get("capacity_mult", 1.0))
	var cap := maxi(2, int(round(float(base_cap) * cap_mult)))
	var pop := clampi(initial_pop, 0, cap) if initial_pop >= 0 else maxi(2, int(round(float(cap) * 0.25)))
	var safe_food := maxf(0.0, food_supply) if is_finite(food_supply) else 1.0
	var base_radius := float(ldef.get("raid_radius_km", float(world_p.get("territory_km", 8.0))))
	var tier := _compute_stage(pop, cap)
	var raid_prop := maxf(float(world_p.get("raid_propensity", 0.35)), 0.05)

	var lair := {
		"lair_id": lair_id,
		"kind": lair_kind,
		"lair_class": String(ldef.get("class", "den")),
		"species": species_id,
		"tribe_id": String(sp.get("tribe_id", "")),
		"pos_x": snappedf(pos_km.x, 0.001),
		"pos_y": snappedf(pos_km.y, 0.001),
		"population": pop,
		"capacity": cap,
		"tier": tier,
		"stage_name": STAGE_NAMES[tier],
		"pressure": snappedf(_compute_pressure(pop, cap, tier, 0), 0.001),
		"base_radius_km": snappedf(base_radius, 0.01),
		"territory_radius": snappedf(_compute_radius(base_radius, tier), 0.01),
		"food_supply": snappedf(safe_food, 0.001),
		"growth_r": snappedf(float(world_p.get("growth_r", 0.35)), 0.001),
		"raid_propensity": snappedf(raid_prop, 0.001),
		"party_strength_per_head": snappedf(float(world_p.get("party_strength_per_head", 0.6)), 0.001),
		"species_tier": int(sp.get("tier", 1)),
		"growth_accum": 0.0,
		"days_until_raid": _draw_raid_interval(lair_id, raid_prop, safe_food, 1.0, tier),
		"notable_promoted": tier >= 3,
		"notable_name": _notable_name(lair_id, species_id) if tier >= 3 else "",
		"cleared": false,
		"cleared_by_slot": -1,
		"days_since_cleared": 0,
		"spawned_raid_parties": [],
		"total_raids_dispatched": 0,
	}
	lairs_by_id[lair_id] = lair
	return lair


## Clears / disrupts a lair (by a specific player_slot or NPC hero). Halts raids and shrinks valley threat.
func clear_lair(lair_id: int, by_player_slot: int = 0) -> bool:
	if not lairs_by_id.has(lair_id):
		return false
	var lair: Dictionary = lairs_by_id[lair_id]
	lair["cleared"] = true
	lair["cleared_by_slot"] = by_player_slot
	lair["days_since_cleared"] = 0
	lair["population"] = 0
	lair["tier"] = 0
	lair["stage_name"] = STAGE_NAMES[0]
	lair["pressure"] = 0.0
	lair["territory_radius"] = 0.0
	lair["growth_accum"] = 0.0
	lair["days_until_raid"] = -1
	lair["notable_promoted"] = false

	if by_player_slot >= 0:
		register_player_slot(by_player_slot)
		var arr: Array = cleared_lairs_by_slot[by_player_slot]
		if lair_id not in arr:
			arr.append(lair_id)
			arr.sort()

	# Disperse any active raid parties originating from this lair.
	for pid_var in lair.spawned_raid_parties:
		var pid := int(pid_var)
		if parties_by_id.has(pid):
			var pt: Dictionary = parties_by_id[pid]
			if String(pt.status) == "marching" or String(pt.status) == "raiding":
				pt["status"] = "dispersed"
				pt["order"] = "Flee"
				pt["outcome"] = "lair_cleared"

	# Resolve open threat Situations tied to this lair and shrink nearby settlement threat pressure.
	for sit: Dictionary in situations:
		if int(sit.lair_id) == lair_id and String(sit.status) == "active":
			sit["status"] = "resolved_cleared"

	_recompute_settlement_threats()
	return true


# ------------------------------------------------------------------ Deterministic Day Simulation

func step_days(num_days: int) -> Array[Dictionary]:
	var trace: Array[Dictionary] = []
	if num_days <= 0:
		return trace
	for _i in num_days:
		trace.append(step_day())
	return trace


func step_day() -> Dictionary:
	day += 1
	var day_raids_dispatched := 0
	var day_raids_resolved := 0

	# 1. Advance active raiding Parties in canonical ascending party_id order.
	var p_ids := parties_by_id.keys()
	p_ids.sort()
	for pid_var in p_ids:
		var pid := int(pid_var)
		var pt: Dictionary = parties_by_id[pid]
		var st := String(pt.status)
		if st == "marching":
			pt["elapsed_days"] = int(pt.elapsed_days) + 1
			pt["hunger"] = snappedf(maxf(0.1, float(pt.hunger) - 0.04), 0.001)
			var frac := clampf(float(pt.elapsed_days) / maxf(float(pt.travel_days), 1.0), 0.0, 1.0)
			pt["pos_x"] = snappedf(lerpf(float(pt.origin_x), float(pt.target_x), frac), 0.001)
			pt["pos_y"] = snappedf(lerpf(float(pt.origin_y), float(pt.target_y), frac), 0.001)
			if int(pt.elapsed_days) >= int(pt.travel_days):
				_resolve_raid_arrival(pt)
				day_raids_resolved += 1
		elif st == "returning":
			pt["elapsed_days"] = int(pt.elapsed_days) + 1
			if int(pt.elapsed_days) >= int(pt.travel_days) * 2:
				pt["status"] = "returned"
				# Surviving raiders fold back into home lair if still active.
				var lid := int(pt.lair_id)
				if lairs_by_id.has(lid) and not bool((lairs_by_id[lid] as Dictionary).cleared):
					var hl: Dictionary = lairs_by_id[lid]
					hl["population"] = mini(int(hl.capacity), int(hl.population) + int(pt.count))

	# 2. Grow unchecked lairs & dispatch due raiding Parties in canonical ascending lair_id order.
	var l_ids := lairs_by_id.keys()
	l_ids.sort()
	for lid_var in l_ids:
		var lid := int(lid_var)
		var lair: Dictionary = lairs_by_id[lid]
		if bool(lair.cleared):
			lair["days_since_cleared"] = int(lair.days_since_cleared) + 1
			continue

		var pop := int(lair.population)
		var cap := int(lair.capacity)
		var r_rate := float(lair.growth_r)
		var food := float(lair.food_supply)

		# Logistic growth (MONSTERS.md §9 monthly/session cadence + weekly stir)
		if pop > 0 and pop < cap and r_rate > 0.0:
			var rng_g := _stream_rng(lid, STREAM_GROWTH)
			var noise := 0.85 + rng_g.randf() * 0.30 # ±15% bell-like jitter
			# Daily logistic increment calibrated for visible 30-60 day session growth (MONSTERS.md §9)
			var daily_rate := (r_rate / 12.0) * 1.45
			var logistic := daily_rate * float(pop) * (1.0 - float(pop) / float(cap)) * food * knob_pressure * knob_lair_growth * noise
			# Weekly active-lair stir term (+0.05 * K / 7) per MONSTERS.md §9
			var stir := (0.04 * float(cap) / 7.0) * knob_lair_growth if (day % 7 == 0) else 0.0
			var acc := float(lair.growth_accum) + logistic + stir
			var gain := int(floor(acc))
			if gain > 0:
				pop = mini(cap, pop + gain)
				acc -= float(gain)
			lair["population"] = pop
			lair["growth_accum"] = snappedf(acc, 0.0001)

		# Undead / spirit sim-response growth when settlement food_security or sanctity drops (cursed_ground).
		if r_rate <= 0.0 and pop < cap and day % 15 == 0 and knob_sim_coupling > 0.0:
			var sp_id := String(lair.species)
			if sp_id == "skeleton" or sp_id == "restless_ghost":
				pop = mini(cap, pop + 1)
				lair["population"] = pop

		# Update stage/tier, territory_radius, notable promotion, and pressure.
		var tier := _compute_stage(pop, cap)
		lair["tier"] = tier
		lair["stage_name"] = STAGE_NAMES[tier]
		lair["territory_radius"] = snappedf(_compute_radius(float(lair.base_radius_km), tier), 0.01)
		if tier >= 3 and not bool(lair.notable_promoted):
			lair["notable_promoted"] = true
			lair["notable_name"] = _notable_name(lid, String(lair.species))

		# Check raid due countdown (only when lair has enough population to field a pack: pop >= 3).
		var active_raids := _count_active_parties(lid)
		if pop >= 3 and int(lair.days_until_raid) >= 0:
			lair["days_until_raid"] = int(lair.days_until_raid) - 1
			if int(lair.days_until_raid) <= 0:
				var target_id := _pick_raid_target(lair)
				if target_id >= 0:
					_dispatch_raid_party(lair, target_id)
					day_raids_dispatched += 1
					active_raids += 1
				var famine_mult := _famine_raid_mult(target_id, String(lair.species))
				lair["days_until_raid"] = _draw_raid_interval(lid, float(lair.raid_propensity), food, famine_mult, tier)

		lair["pressure"] = snappedf(_compute_pressure(pop, cap, tier, active_raids), 0.001)

	_recompute_settlement_threats()

	# Return concise telemetry snapshot for this day.
	var total_pop := 0
	var total_pressure := 0.0
	var active_lairs := 0
	for lid_var in l_ids:
		var l: Dictionary = lairs_by_id[int(lid_var)]
		if not bool(l.cleared):
			active_lairs += 1
			total_pop += int(l.population)
			total_pressure += float(l.pressure)
	return {
		"day": day,
		"active_lairs": active_lairs,
		"total_population": total_pop,
		"total_pressure": snappedf(total_pressure, 0.001),
		"raids_dispatched_today": day_raids_dispatched,
		"raids_resolved_today": day_raids_resolved,
		"total_parties": parties_by_id.size(),
		"active_situations": _count_active_situations(),
	}


func _dispatch_raid_party(lair: Dictionary, target_settlement_id: int) -> Dictionary:
	var lid := int(lair.lair_id)
	var rng_p := _stream_rng(lid, STREAM_PARTY)
	var pop := int(lair.population)
	var raid_count := clampi(int(round(float(pop) * (0.35 + rng_p.randf() * 0.20))), 2, maxi(2, pop - 1))
	lair["population"] = maxi(1, pop - raid_count)

	var target: Dictionary = settlements_by_id[target_settlement_id]
	var lpos := Vector2(float(lair.pos_x), float(lair.pos_y))
	var tpos := Vector2(float(target.pos_x), float(target.pos_y))
	var dist_km := maxf(0.5, lpos.distance_to(tpos))
	var travel_days := clampi(int(ceil(dist_km / 3.0)), 1, 6)

	var strength := float(raid_count) * float(lair.party_strength_per_head) * (1.0 + 0.1 * float(lair.species_tier))
	var leader_bonus := 10.0 if bool(lair.notable_promoted) else 0.0
	var pid := next_party_id
	next_party_id += 1

	var party := {
		"party_id": pid,
		"lair_id": lid,
		"species": String(lair.species),
		"tribe_id": String(lair.tribe_id),
		"order": "Raid",
		"count": raid_count,
		"strength": snappedf(strength, 0.01),
		"morale": snappedf(55.0 + leader_bonus, 0.1),
		"hunger": 1.0,
		"target_settlement_id": target_settlement_id,
		"origin_x": float(lair.pos_x),
		"origin_y": float(lair.pos_y),
		"pos_x": float(lair.pos_x),
		"pos_y": float(lair.pos_y),
		"target_x": float(target.pos_x),
		"target_y": float(target.pos_y),
		"travel_days": travel_days,
		"elapsed_days": 0,
		"spawn_day": day,
		"status": "marching",
		"outcome": "",
		"loot_taken": 0,
	}
	parties_by_id[pid] = party
	(lair.spawned_raid_parties as Array).append(pid)
	lair["total_raids_dispatched"] = int(lair.total_raids_dispatched) + 1

	# Emit a 'threat' Situation (GAME_PLAN §4.8 + MONSTERS.md P2) if none active for (lair, settlement).
	_ensure_threat_situation(lid, target_settlement_id, float(lair.pressure))
	return party


func _resolve_raid_arrival(pt: Dictionary) -> void:
	var sid := int(pt.target_settlement_id)
	if not settlements_by_id.has(sid):
		pt["status"] = "returned"
		return
	var st: Dictionary = settlements_by_id[sid]
	var rng_b := _stream_rng(int(pt.party_id) * 31 + sid, STREAM_BATTLE)
	var raid_power := float(pt.strength) * (0.85 + rng_b.randf() * 0.30)
	var def_power := (float(st.garrison) + float(st.walls) * 1.5) * (0.85 + rng_b.randf() * 0.30)

	if raid_power >= def_power * 0.65:
		# Raid succeeds: steals livestock/food, increases settlement threat, may trigger palisade request!
		var stolen_livestock := mini(int(st.livestock), maxi(1, int(pt.count) / 2))
		var stolen_food := mini(int(st.food_stock), maxi(3, int(pt.count) * 2))
		st["livestock"] = maxi(0, int(st.livestock) - stolen_livestock)
		st["food_stock"] = maxi(0, int(st.food_stock) - stolen_food)
		st["raids_suffered"] = int(st.raids_suffered) + 1
		if int(st.raids_suffered) >= 2:
			st["palisade_requested"] = true
		pt["loot_taken"] = stolen_livestock + stolen_food
		pt["hunger"] = 1.0
		pt["outcome"] = "raid_success"
		pt["status"] = "returning"
		pt["order"] = "Hunt"
	else:
		# Garrison repels raid: pack suffers casualties and flees.
		var losses := maxi(1, int(pt.count) / 2)
		pt["count"] = maxi(0, int(pt.count) - losses)
		st["raids_repelled"] = int(st.raids_repelled) + 1
		pt["outcome"] = "repelled"
		pt["status"] = "returning" if int(pt.count) > 0 else "dispersed"
		pt["order"] = "Flee"


func _pick_raid_target(lair: Dictionary) -> int:
	# ecology.json target_choice: weight = softness(1/(garrison+walls+1)) * lure * 1/distance^2, ties by ID.
	var lpos := Vector2(float(lair.pos_x), float(lair.pos_y))
	var radius := maxf(float(lair.territory_radius), 1.0)
	var s_ids := settlements_by_id.keys()
	s_ids.sort()
	var best_id := -1
	var best_w := -1.0
	for sid_var in s_ids:
		var sid := int(sid_var)
		var st: Dictionary = settlements_by_id[sid]
		var dist := lpos.distance_to(Vector2(float(st.pos_x), float(st.pos_y)))
		if dist > radius:
			continue
		var softness := 1.0 / (float(st.garrison) + float(st.walls) + 1.0)
		var lure := 1.0 + float(st.livestock) * 0.05 + float(st.food_stock) * 0.02
		var w := softness * lure / maxf(dist * dist, 0.25)
		if w > best_w:
			best_w = w
			best_id = sid
	return best_id


func _famine_raid_mult(settlement_id: int, species_id: String) -> float:
	if monster_data == null or not monster_data.loaded:
		return 1.0
	if settlement_id < 0 or not settlements_by_id.has(settlement_id):
		return 1.0
	var st: Dictionary = settlements_by_id[settlement_id]
	if float(st.food_security) < 0.40 and monster_data.sim_responses.has("famine_bold"):
		var sp := monster_data.resolve_species(species_id)
		if bool(sp.get("ok", false)) and "famine_bold" in (sp.get("sim_response_ids", []) as Array):
			var eff: Dictionary = (monster_data.sim_responses["famine_bold"] as Dictionary).get("effect", {})
			return 1.0 + (float(eff.get("raid_mult", 1.8)) - 1.0) * knob_sim_coupling
	return 1.0


func _recompute_settlement_threats() -> void:
	var s_ids := settlements_by_id.keys()
	s_ids.sort()
	var l_ids := lairs_by_id.keys()
	l_ids.sort()
	for sid_var in s_ids:
		var sid := int(sid_var)
		var st: Dictionary = settlements_by_id[sid]
		var spos := Vector2(float(st.pos_x), float(st.pos_y))
		var threat := 0.0
		for lid_var in l_ids:
			var l: Dictionary = lairs_by_id[int(lid_var)]
			if bool(l.cleared):
				continue
			var lpos := Vector2(float(l.pos_x), float(l.pos_y))
			var dist := spos.distance_to(lpos)
			if dist <= float(l.territory_radius):
				var prox := 1.0 - (dist / maxf(float(l.territory_radius), 1.0)) * 0.5
				threat += float(l.pressure) * prox
		# Active marching/raiding parties targeting this settlement amplify immediate threat.
		for pid_var in parties_by_id:
			var pt: Dictionary = parties_by_id[int(pid_var)]
			if int(pt.target_settlement_id) == sid and (String(pt.status) == "marching" or String(pt.status) == "raiding"):
				threat += 0.35
		threat += float(st.raids_suffered) * 0.15
		st["threat_pressure"] = snappedf(threat, 0.001)


func _ensure_threat_situation(lair_id: int, settlement_id: int, urgency: float) -> void:
	for sit: Dictionary in situations:
		if int(sit.lair_id) == lair_id and int(sit.settlement_id) == settlement_id and String(sit.status) == "active":
			sit["urgency"] = snappedf(maxf(float(sit.urgency), urgency), 0.001)
			return
	var sid := next_situation_id
	next_situation_id += 1
	situations.append({
		"situation_id": sid,
		"kind": "threat",
		"lair_id": lair_id,
		"settlement_id": settlement_id,
		"created_day": day,
		"urgency": snappedf(urgency, 0.001),
		"status": "active",
	})


func _draw_raid_interval(lair_id: int, raid_propensity: float, food: float, sim_mult: float, tier: int = 1) -> int:
	# ecology.json: base 30 / (raid_propensity * raid_rate * hunger_mult), escalated by lair stage pressure.
	var hunger_mult := clampf(2.0 - food, 0.5, 1.75)
	var stage_mult := 1.0 + 0.45 * float(tier)
	var denom := maxf(raid_propensity * knob_raid_rate * hunger_mult * sim_mult * stage_mult, 0.14)
	var base_days := 22.0 / denom
	var rng := _stream_rng(lair_id, STREAM_RAID)
	var jitter := 0.80 + rng.randf() * 0.40
	return clampi(int(round(base_days * jitter)), 5, 32)


func _count_active_parties(lair_id: int) -> int:
	var n := 0
	for pid_var in parties_by_id:
		var pt: Dictionary = parties_by_id[int(pid_var)]
		if int(pt.lair_id) == lair_id and (String(pt.status) == "marching" or String(pt.status) == "raiding"):
			n += 1
	return n


func _count_active_situations() -> int:
	var n := 0
	for sit: Dictionary in situations:
		if String(sit.status) == "active":
			n += 1
	return n


static func _compute_stage(pop: int, cap: int) -> int:
	if pop <= 0 or cap <= 0:
		return 0
	var ratio := float(pop) / float(cap)
	var stage := 0
	for i in STAGE_THRESHOLDS.size():
		if ratio >= float(STAGE_THRESHOLDS[i]):
			stage = i + 1
	return mini(stage, 4)


static func _compute_radius(base_radius: float, tier: int) -> float:
	return base_radius * (0.70 + 0.15 * float(tier))


static func _compute_pressure(pop: int, cap: int, tier: int, active_raids: int) -> float:
	if pop <= 0 or cap <= 0:
		return 0.0
	var fill := clampf(float(pop) / float(cap), 0.0, 1.5)
	return fill * 0.85 + float(tier) * 0.25 + float(active_raids) * 0.20


func _notable_name(lair_id: int, species_id: String) -> String:
	const PREFIXES := ["Ash", "Grim", "Red", "Iron", "Black", "Dusk", "Thorn", "Bone"]
	const EPITHETS := ["Fangs", "Bane", "Claw", "Eye", "Snarl", "Biter", "Hide", "Prowl"]
	var rng := _stream_rng(lair_id, 777)
	var p: String = PREFIXES[rng.randi() % PREFIXES.size()]
	var e: String = EPITHETS[rng.randi() % EPITHETS.size()]
	return "%s-%s (%s)" % [p, e, species_id]


func _stream_rng(entity_id: int, stream_id: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	var s: int = (
		world_seed * 6364136223846793005
		+ entity_id * 1442695040888963407
		+ day * 2654435761
		+ stream_id * 2246822519
	) & 0x7fffffffffffffff
	r.seed = s
	return r


# ------------------------------------------------------------------ JSON Save/Load & Deterministic State Hash

func to_dict() -> Dictionary:
	var lairs_out := {}
	var l_ids := lairs_by_id.keys()
	l_ids.sort()
	for k in l_ids:
		lairs_out[str(int(k))] = (lairs_by_id[int(k)] as Dictionary).duplicate(true)

	var settles_out := {}
	var s_ids := settlements_by_id.keys()
	s_ids.sort()
	for k in s_ids:
		settles_out[str(int(k))] = (settlements_by_id[int(k)] as Dictionary).duplicate(true)

	var parties_out := {}
	var p_ids := parties_by_id.keys()
	p_ids.sort()
	for k in p_ids:
		parties_out[str(int(k))] = (parties_by_id[int(k)] as Dictionary).duplicate(true)

	var disc_out := {}
	var d_slots := discovered_lairs_by_slot.keys()
	d_slots.sort()
	for k in d_slots:
		disc_out[str(int(k))] = (discovered_lairs_by_slot[int(k)] as Array).duplicate()

	var clr_out := {}
	var c_slots := cleared_lairs_by_slot.keys()
	c_slots.sort()
	for k in c_slots:
		clr_out[str(int(k))] = (cleared_lairs_by_slot[int(k)] as Array).duplicate()

	return {
		"schema_version": 1,
		"world_seed": world_seed,
		"day": day,
		"next_party_id": next_party_id,
		"next_situation_id": next_situation_id,
		"knob_pressure": snappedf(knob_pressure, 0.001),
		"knob_lair_growth": snappedf(knob_lair_growth, 0.001),
		"knob_raid_rate": snappedf(knob_raid_rate, 0.001),
		"knob_sim_coupling": snappedf(knob_sim_coupling, 0.001),
		"knob_recolonize_days": knob_recolonize_days,
		"lairs": lairs_out,
		"settlements": settles_out,
		"parties": parties_out,
		"situations": situations.duplicate(true),
		"discovered_lairs_by_slot": disc_out,
		"cleared_lairs_by_slot": clr_out,
	}


static func _safe_float(raw_val, fallback: float) -> float:
	if typeof(raw_val) == TYPE_INT or typeof(raw_val) == TYPE_FLOAT:
		var f := float(raw_val)
		if is_finite(f):
			return f
	return fallback


static func _safe_int(raw_val, fallback: int) -> int:
	if typeof(raw_val) == TYPE_INT:
		return int(raw_val)
	if typeof(raw_val) == TYPE_FLOAT:
		var f := float(raw_val)
		if is_finite(f):
			return int(f)
	elif typeof(raw_val) == TYPE_STRING and (raw_val as String).is_valid_int():
		return int(raw_val)
	return fallback


static func from_dict(d: Dictionary, p_monster_data: MonsterData) -> LairSim:
	const VALID_PARTY_STATUS := ["marching", "raiding", "returning", "returned", "dispersed"]
	var sim := LairSim.new(p_monster_data, _safe_int(d.get("world_seed", 42), 42))
	sim.day = maxi(0, _safe_int(d.get("day", 0), 0))
	sim.next_party_id = maxi(1, _safe_int(d.get("next_party_id", 1), 1))
	sim.next_situation_id = maxi(1, _safe_int(d.get("next_situation_id", 1), 1))
	sim.knob_pressure = maxf(0.0, _safe_float(d.get("knob_pressure", 1.2), 1.2))
	sim.knob_lair_growth = maxf(0.0, _safe_float(d.get("knob_lair_growth", 1.25), 1.25))
	sim.knob_raid_rate = maxf(0.0, _safe_float(d.get("knob_raid_rate", 1.25), 1.25))
	sim.knob_sim_coupling = maxf(0.0, _safe_float(d.get("knob_sim_coupling", 1.0), 1.0))
	sim.knob_recolonize_days = maxi(1, _safe_int(d.get("knob_recolonize_days", 1095), 1095))

	var lairs_raw = d.get("lairs", {})
	if typeof(lairs_raw) == TYPE_DICTIONARY:
		for k_var in lairs_raw:
			var ks := String(k_var)
			if not ks.is_valid_int() or typeof((lairs_raw as Dictionary)[k_var]) != TYPE_DICTIONARY:
				continue
			var lid := int(ks)
			var raw: Dictionary = ((lairs_raw as Dictionary)[k_var] as Dictionary).duplicate(true)
			var cap := maxi(1, _safe_int(raw.get("capacity", 10), 10))
			var pop := clampi(_safe_int(raw.get("population", 0), 0), 0, cap)
			var tier := clampi(_safe_int(raw.get("tier", _compute_stage(pop, cap)), _compute_stage(pop, cap)), 0, STAGE_NAMES.size() - 1)
			var cleared := bool(raw.get("cleared", false))
			var base_rad := maxf(0.5, _safe_float(raw.get("base_radius_km", 8.0), 8.0))
			var sp_arr: Array = []
			var raw_sp_arr = raw.get("spawned_raid_parties", [])
			if typeof(raw_sp_arr) == TYPE_ARRAY:
				for pv in raw_sp_arr:
					sp_arr.append(_safe_int(pv, 0))
			raw["lair_id"] = _safe_int(raw.get("lair_id", lid), lid)
			raw["kind"] = String(raw.get("kind", "wolf_den"))
			raw["lair_class"] = String(raw.get("lair_class", "den"))
			raw["species"] = String(raw.get("species", ""))
			raw["tribe_id"] = String(raw.get("tribe_id", ""))
			raw["pos_x"] = _safe_float(raw.get("pos_x", 0.0), 0.0)
			raw["pos_y"] = _safe_float(raw.get("pos_y", 0.0), 0.0)
			raw["population"] = 0 if cleared else pop
			raw["capacity"] = cap
			raw["tier"] = 0 if cleared else tier
			raw["stage_name"] = STAGE_NAMES[int(raw["tier"])]
			raw["pressure"] = maxf(0.0, _safe_float(raw.get("pressure", 0.0), 0.0))
			raw["base_radius_km"] = base_rad
			raw["territory_radius"] = maxf(0.0, _safe_float(raw.get("territory_radius", _compute_radius(base_rad, int(raw["tier"]))), _compute_radius(base_rad, int(raw["tier"]))))
			raw["food_supply"] = maxf(0.0, _safe_float(raw.get("food_supply", 1.0), 1.0))
			raw["growth_r"] = maxf(0.0, _safe_float(raw.get("growth_r", 0.35), 0.35))
			raw["raid_propensity"] = maxf(0.0, _safe_float(raw.get("raid_propensity", 0.35), 0.35))
			raw["party_strength_per_head"] = maxf(0.0, _safe_float(raw.get("party_strength_per_head", 0.6), 0.6))
			raw["species_tier"] = maxi(1, _safe_int(raw.get("species_tier", 1), 1))
			raw["growth_accum"] = maxf(0.0, _safe_float(raw.get("growth_accum", 0.0), 0.0))
			raw["days_until_raid"] = maxi(-1, _safe_int(raw.get("days_until_raid", -1), -1))
			raw["notable_promoted"] = bool(raw.get("notable_promoted", false))
			raw["notable_name"] = String(raw.get("notable_name", ""))
			raw["cleared"] = cleared
			raw["cleared_by_slot"] = maxi(-1, _safe_int(raw.get("cleared_by_slot", -1), -1))
			raw["days_since_cleared"] = maxi(0, _safe_int(raw.get("days_since_cleared", 0), 0))
			raw["spawned_raid_parties"] = sp_arr
			raw["total_raids_dispatched"] = maxi(0, _safe_int(raw.get("total_raids_dispatched", 0), 0))
			sim.lairs_by_id[lid] = raw

	var settles_raw = d.get("settlements", {})
	if typeof(settles_raw) == TYPE_DICTIONARY:
		for k_var in settles_raw:
			var ks := String(k_var)
			if not ks.is_valid_int() or typeof((settles_raw as Dictionary)[k_var]) != TYPE_DICTIONARY:
				continue
			var sid := int(ks)
			var raw: Dictionary = ((settles_raw as Dictionary)[k_var] as Dictionary).duplicate(true)
			raw["settlement_id"] = _safe_int(raw.get("settlement_id", sid), sid)
			raw["name"] = String(raw.get("name", "Settlement_%d" % sid))
			raw["pos_x"] = _safe_float(raw.get("pos_x", 0.0), 0.0)
			raw["pos_y"] = _safe_float(raw.get("pos_y", 0.0), 0.0)
			raw["garrison"] = maxf(0.0, _safe_float(raw.get("garrison", 1.0), 1.0))
			raw["walls"] = maxf(0.0, _safe_float(raw.get("walls", 0.0), 0.0))
			raw["livestock"] = maxi(0, _safe_int(raw.get("livestock", 0), 0))
			raw["food_stock"] = maxi(0, _safe_int(raw.get("food_stock", 0), 0))
			raw["food_security"] = clampf(_safe_float(raw.get("food_security", 0.8), 0.8), 0.0, 1.0)
			raw["threat_pressure"] = maxf(0.0, _safe_float(raw.get("threat_pressure", 0.0), 0.0))
			raw["raids_suffered"] = maxi(0, _safe_int(raw.get("raids_suffered", 0), 0))
			raw["raids_repelled"] = maxi(0, _safe_int(raw.get("raids_repelled", 0), 0))
			raw["palisade_requested"] = bool(raw.get("palisade_requested", false))
			sim.settlements_by_id[sid] = raw

	var parties_raw = d.get("parties", {})
	if typeof(parties_raw) == TYPE_DICTIONARY:
		for k_var in parties_raw:
			var ks := String(k_var)
			if not ks.is_valid_int() or typeof((parties_raw as Dictionary)[k_var]) != TYPE_DICTIONARY:
				continue
			var pid := int(ks)
			var raw: Dictionary = ((parties_raw as Dictionary)[k_var] as Dictionary).duplicate(true)
			var st_str := String(raw.get("status", "dispersed"))
			if st_str not in VALID_PARTY_STATUS:
				st_str = "dispersed"
			raw["party_id"] = _safe_int(raw.get("party_id", pid), pid)
			raw["lair_id"] = _safe_int(raw.get("lair_id", 0), 0)
			raw["species"] = String(raw.get("species", ""))
			raw["tribe_id"] = String(raw.get("tribe_id", ""))
			raw["order"] = String(raw.get("order", "Raid"))
			raw["count"] = maxi(0, _safe_int(raw.get("count", 0), 0))
			raw["strength"] = maxf(0.0, _safe_float(raw.get("strength", 0.0), 0.0))
			raw["morale"] = clampf(_safe_float(raw.get("morale", 50.0), 50.0), 0.0, 100.0)
			raw["hunger"] = clampf(_safe_float(raw.get("hunger", 1.0), 1.0), 0.0, 1.0)
			raw["target_settlement_id"] = _safe_int(raw.get("target_settlement_id", -1), -1)
			raw["origin_x"] = _safe_float(raw.get("origin_x", 0.0), 0.0)
			raw["origin_y"] = _safe_float(raw.get("origin_y", 0.0), 0.0)
			raw["pos_x"] = _safe_float(raw.get("pos_x", float(raw["origin_x"])), float(raw["origin_x"]))
			raw["pos_y"] = _safe_float(raw.get("pos_y", float(raw["origin_y"])), float(raw["origin_y"]))
			raw["target_x"] = _safe_float(raw.get("target_x", 0.0), 0.0)
			raw["target_y"] = _safe_float(raw.get("target_y", 0.0), 0.0)
			raw["travel_days"] = maxi(1, _safe_int(raw.get("travel_days", 1), 1))
			raw["elapsed_days"] = maxi(0, _safe_int(raw.get("elapsed_days", 0), 0))
			raw["spawn_day"] = maxi(0, _safe_int(raw.get("spawn_day", 0), 0))
			raw["status"] = st_str
			raw["outcome"] = String(raw.get("outcome", ""))
			raw["loot_taken"] = maxi(0, _safe_int(raw.get("loot_taken", 0), 0))
			sim.parties_by_id[pid] = raw

	sim.situations.clear()
	var sits_raw = d.get("situations", [])
	if typeof(sits_raw) == TYPE_ARRAY:
		for sit_var in sits_raw:
			if typeof(sit_var) != TYPE_DICTIONARY:
				continue
			var sit: Dictionary = (sit_var as Dictionary).duplicate(true)
			sit["situation_id"] = maxi(0, _safe_int(sit.get("situation_id", 0), 0))
			sit["kind"] = String(sit.get("kind", "threat"))
			sit["lair_id"] = _safe_int(sit.get("lair_id", 0), 0)
			sit["settlement_id"] = _safe_int(sit.get("settlement_id", 0), 0)
			sit["created_day"] = maxi(0, _safe_int(sit.get("created_day", 0), 0))
			sit["urgency"] = maxf(0.0, _safe_float(sit.get("urgency", 0.0), 0.0))
			sit["status"] = String(sit.get("status", "active"))
			sim.situations.append(sit)

	var disc_raw = d.get("discovered_lairs_by_slot", {})
	if typeof(disc_raw) == TYPE_DICTIONARY:
		for k_var in disc_raw:
			var ks := String(k_var)
			if not ks.is_valid_int() or int(ks) < 0 or typeof((disc_raw as Dictionary)[k_var]) != TYPE_ARRAY:
				continue
			var arr: Array = []
			for v in (disc_raw as Dictionary)[k_var]:
				arr.append(_safe_int(v, 0))
			sim.discovered_lairs_by_slot[int(ks)] = arr

	var clr_raw = d.get("cleared_lairs_by_slot", {})
	if typeof(clr_raw) == TYPE_DICTIONARY:
		for k_var in clr_raw:
			var ks := String(k_var)
			if not ks.is_valid_int() or int(ks) < 0 or typeof((clr_raw as Dictionary)[k_var]) != TYPE_ARRAY:
				continue
			var arr: Array = []
			for v in (clr_raw as Dictionary)[k_var]:
				arr.append(_safe_int(v, 0))
			sim.cleared_lairs_by_slot[int(ks)] = arr

	return sim


func state_hash() -> int:
	var canonical := JSON.stringify(to_dict(), "", true)
	var h: int = -3750763034362895579
	for b: int in canonical.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	return h
