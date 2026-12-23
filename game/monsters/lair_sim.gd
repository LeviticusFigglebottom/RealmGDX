class_name LairSim
extends RefCounted
## World-tier Monster Lair Growth & Raiding Party Simulator for M5 Bestiary v1.
## Reads canonical lairs (`data/monsters/lairs.json`), ecology dynamics (`data/monsters/ecology.json`),
## tribes (`data/monsters/tribes.json`), and sim responses (`data/monsters/sim_responses.json`) via MonsterData.
##
## Guarantees:
##   - Counter-based canonical RealmRng (STREAM_MON_LAIR_GROWTH, STREAM_MON_RAID, STREAM_MON_SPAWN,
##     STREAM_MON_HUNT, STREAM_MON_BESTIARY) — ZERO randf()/randi()/RandomNumberGenerator.
##   - Zero player singletons (`MULTIPLAYER_READY.md`): player discovery/clear records keyed by `player_slot: int`.
##   - SaveGame `LAIR` mixed-scope persistence (section 255 shared world lairs + per-slot discovery/clear sections)
##     plus lossless $i64 `to_save_dict()` / `from_save_dict(d)` and optional live Chronicle Deed emission.

const SCHEMA_VERSION := 1
const STAGE_THRESHOLDS := [0.10, 0.35, 0.70, 1.00]
const STAGE_NAMES := ["sign", "occupied", "established", "infested", "overflowing"]
const PRESSURE_ENUM_MAP := {
	"none": 0.0,
	"low": 0.5,
	"medium": 1.0,
	"high": 1.6,
	"very_high": 2.5,
}
const UNDEAD_ENUM_MAP := {
	"off": 0.0,
	"rare": 0.35,
	"normal": 1.0,
	"plentiful": 2.0,
}
const VALID_GROWTH_CADENCES := ["yearly", "monthly", "session"]
const DAYS_PER_YEAR := 360
const SPRING_DAYS := 90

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
var knob_recolonize_days: int = 1095
var knob_brood_pulse: bool = true
var systems_monsters_enabled: bool = true
var knob_species_set: Array[String] = []
var knob_undead: String = "normal"
var knob_undead_mult: float = 1.0
var knob_growth_cadence: String = "monthly"

var lairs_by_id: Dictionary = {}              # int lair_id -> Dictionary
var settlements_by_id: Dictionary = {}        # int settlement_id -> Dictionary
var parties_by_id: Dictionary = {}            # int party_id -> Dictionary
var situations: Array[Dictionary] = []

# Strictly per-player-slot ledgers (MULTIPLAYER_READY.md: zero singletons!)
var discovered_lairs_by_slot: Dictionary = {} # int slot -> Array[int]
var cleared_lairs_by_slot: Dictionary = {}    # int slot -> Array[int]

# Optional live Chronicle GDExtension deed bridge
var chronicle: Object = null
var chronicle_place_id: int = 0
var deed_seq: int = 0
var submitted_deeds: Array[Dictionary] = []


func _init(p_monster_data: MonsterData = null, p_world_seed: int = 42) -> void:
	monster_data = p_monster_data
	world_seed = p_world_seed
	register_command_ops()


static func register_command_ops() -> void:
	CommandOps.register(&"lair_discover", CommandOps.Route.SIM, ["lair_id"])
	CommandOps.register(&"lair_clear", CommandOps.Route.SIM, ["lair_id"])


func bind_chronicle(p_chronicle: Object, p_default_place_id: int = 0) -> void:
	chronicle = p_chronicle
	chronicle_place_id = p_default_place_id


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("monsters.pressure"):
		var raw_p: Variant = overrides["monsters.pressure"]
		if raw_p is String or raw_p is StringName:
			var key := String(raw_p).strip_edges().to_lower()
			if PRESSURE_ENUM_MAP.has(key):
				knob_pressure = clampf(float(PRESSURE_ENUM_MAP[key]), 0.0, 2.5)
			elif key.is_valid_float():
				knob_pressure = clampf(key.to_float(), 0.0, 2.5)
		else:
			knob_pressure = clampf(_safe_float(raw_p, knob_pressure), 0.0, 2.5)
	if overrides.has("monsters.lair_growth"):
		knob_lair_growth = clampf(_safe_float(overrides["monsters.lair_growth"], knob_lair_growth), 0.0, 3.0)
	if overrides.has("monsters.raid_rate"):
		knob_raid_rate = clampf(_safe_float(overrides["monsters.raid_rate"], knob_raid_rate), 0.0, 3.0)
		var l_ids := lairs_by_id.keys()
		l_ids.sort()
		for lid_var in l_ids:
			var lid := int(lid_var)
			var l: Dictionary = lairs_by_id[lid]
			if not bool(l.cleared):
				if knob_raid_rate <= 0.0:
					l["days_until_raid"] = -1
				else:
					l["days_until_raid"] = _draw_raid_interval(lid, float(l.raid_propensity), float(l.food_supply), 1.0, int(l.tier))
	if overrides.has("monsters.sim_coupling"):
		knob_sim_coupling = clampf(_safe_float(overrides["monsters.sim_coupling"], knob_sim_coupling), 0.0, 2.0)
	if overrides.has("monsters.recolonize_years"):
		var yrs := clampf(_safe_float(overrides["monsters.recolonize_years"], float(knob_recolonize_days) / float(DAYS_PER_YEAR)), 0.0, 20.0)
		knob_recolonize_days = int(round(yrs * float(DAYS_PER_YEAR)))
	if overrides.has("monsters.brood_pulse"):
		knob_brood_pulse = bool(overrides["monsters.brood_pulse"])
	if overrides.has("systems.monsters"):
		systems_monsters_enabled = bool(overrides["systems.monsters"])
	if overrides.has("monsters.species_set"):
		var raw_ss: Variant = overrides["monsters.species_set"]
		if raw_ss is String or raw_ss is StringName:
			if String(raw_ss).strip_edges().to_lower() == "all":
				knob_species_set.clear()
		elif raw_ss is Array:
			var clean_ss: Array[String] = []
			for item_v in (raw_ss as Array):
				var tok := String(item_v).strip_edges().to_lower()
				if not tok.is_empty() and not (tok in clean_ss):
					clean_ss.append(tok)
			clean_ss.sort()
			knob_species_set = clean_ss
	if overrides.has("monsters.undead"):
		var raw_u: Variant = overrides["monsters.undead"]
		if raw_u is String or raw_u is StringName:
			var ukey := String(raw_u).strip_edges().to_lower()
			if UNDEAD_ENUM_MAP.has(ukey):
				knob_undead = ukey
				knob_undead_mult = float(UNDEAD_ENUM_MAP[ukey])
		elif (raw_u is float or raw_u is int) and not (raw_u is bool) and is_finite(float(raw_u)):
			knob_undead_mult = clampf(float(raw_u), 0.0, 2.0)
			if knob_undead_mult <= 0.0:
				knob_undead = "off"
			elif knob_undead_mult < 0.7:
				knob_undead = "rare"
			elif knob_undead_mult > 1.5:
				knob_undead = "plentiful"
			else:
				knob_undead = "normal"
	if overrides.has("monsters.growth_cadence"):
		var raw_gc: Variant = overrides["monsters.growth_cadence"]
		if raw_gc is String or raw_gc is StringName:
			var gkey := String(raw_gc).strip_edges().to_lower()
			if gkey in VALID_GROWTH_CADENCES:
				knob_growth_cadence = gkey


func is_species_family_allowed(family: String) -> bool:
	if knob_species_set.is_empty():
		return true
	var f := family.strip_edges().to_lower()
	if f.is_empty():
		return true
	return f in knob_species_set


func growth_cadence_stride_days() -> int:
	if knob_growth_cadence == "yearly":
		return DAYS_PER_YEAR
	if knob_growth_cadence == "session":
		return 1
	return 30


func _species_family_for(species_id: String) -> String:
	if monster_data != null and monster_data.loaded and not species_id.is_empty():
		var sp := monster_data.resolve_species(species_id)
		if bool(sp.get("ok", false)):
			return String(sp.get("family", "")).strip_edges().to_lower()
	return ""


func _is_undead_lair(lair: Dictionary) -> bool:
	var sp_id := String(lair.get("species", "")).strip_edges().to_lower()
	var fam := _species_family_for(sp_id)
	return fam == "undead" or sp_id == "skeleton" or sp_id == "restless_ghost"  # theme-lint: ok (canonical MonsterData family/species tokens)


## GameSession subsystem hooks (`LAIR` mixed-scope chunk: section 255 shared + per-slot 0..N-1).
func save_chunk_tag() -> String:
	return "LAIR"


func on_join_slot(slot: int, _person_id: int, _tick: int) -> void:
	register_player_slot(slot)


## Execute a canonical GameCommand (`&"lair_discover"`, `&"lair_clear"`).
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null GameCommand"}
	var lid := int(cmd.args.get("lair_id", -1))
	match cmd.op:
		&"lair_discover":
			var ok_d := mark_lair_discovered(cmd.slot, lid)
			return {"ok": ok_d, "error": "" if ok_d else "cannot discover lair %d for slot %d" % [lid, cmd.slot]}
		&"lair_clear":
			var ok_c := clear_lair(lid, cmd.slot, cmd.actor_id)
			return {"ok": ok_c, "error": "" if ok_c else "cannot clear lair %d for slot %d" % [lid, cmd.slot]}
		_:
			return {"ok": false, "error": "unsupported lair op '%s'" % String(cmd.op)}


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
	var sp_family := String(sp.get("family", "")).strip_edges().to_lower()
	if not is_species_family_allowed(sp_family):
		return {"ok": false, "error": "species_family_excluded:" + sp_family, "species": species_id, "family": sp_family}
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
		"days_until_raid": _draw_raid_interval(lair_id, raid_prop, safe_food, 1.0, tier) if knob_raid_rate > 0.0 else -1,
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
## `file_deed` false: the caller tells the Chronicle itself what was done (the valley's den, ValleyDeeds.den_cleared); this
## one's own deed is a bandit captain's death, and by its number it would push the true one out as a repeat.
func clear_lair(lair_id: int, by_player_slot: int = 0, actor_id: int = 0, file_deed := true) -> bool:
	if not lairs_by_id.has(lair_id):
		return false
	var lair: Dictionary = lairs_by_id[lair_id]
	var prev_tier := int(lair.get("tier", 1))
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

	for pid_var in lair.spawned_raid_parties:
		var pid := int(pid_var)
		if parties_by_id.has(pid):
			var pt: Dictionary = parties_by_id[pid]
			if String(pt.status) == "marching" or String(pt.status) == "raiding":
				pt["status"] = "dispersed"
				pt["order"] = "Flee"
				pt["outcome"] = "lair_cleared"

	for sit: Dictionary in situations:
		if int(sit.lair_id) == lair_id and String(sit.status) == "active":
			sit["status"] = "resolved_cleared"

	_recompute_settlement_threats()

	if file_deed and chronicle != null and chronicle.has_method(&"submit_deed"):
		deed_seq += 1
		var slot_id := by_player_slot if (by_player_slot >= 0 and by_player_slot < SaveGame.SHARED_SECTION) else SaveGame.SHARED_SECTION
		var deed := {
			"slot": slot_id,
			"bubble_seq": deed_seq,
			"agent": actor_id,
			"place": chronicle_place_id,
			"action": "DEED_KILL_BANDIT_CAPTAIN",
			"magnitude": maxf(1.0, float(prev_tier)),
			"trace": 2,
			"attribution": 255,
		}
		var accepted := bool(chronicle.call(&"submit_deed", deed))
		submitted_deeds.append({"accepted": accepted, "lair_id": lair_id, "deed": deed})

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
	if not systems_monsters_enabled:
		var inert_pop := 0
		var inert_active := 0
		var inert_ids := lairs_by_id.keys()
		inert_ids.sort()
		for lid_var in inert_ids:
			var l: Dictionary = lairs_by_id[int(lid_var)]
			if not bool(l.cleared):
				inert_active += 1
				inert_pop += int(l.population)
		return {
			"day": day,
			"active_lairs": inert_active,
			"total_population": inert_pop,
			"total_pressure": 0.0,
			"raids_dispatched_today": 0,
			"raids_resolved_today": 0,
			"total_parties": parties_by_id.size(),
			"active_situations": _count_active_situations(),
			"monsters_disabled": true,
		}
	var day_raids_dispatched := 0
	var day_raids_resolved := 0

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
				var lid := int(pt.lair_id)
				if lairs_by_id.has(lid) and not bool((lairs_by_id[lid] as Dictionary).cleared):
					var hl: Dictionary = lairs_by_id[lid]
					hl["population"] = mini(int(hl.capacity), int(hl.population) + int(pt.count))

	var l_ids := lairs_by_id.keys()
	l_ids.sort()
	for lid_var in l_ids:
		var lid := int(lid_var)
		var lair: Dictionary = lairs_by_id[lid]
		if bool(lair.cleared):
			lair["days_since_cleared"] = int(lair.days_since_cleared) + 1
			if knob_recolonize_days >= 0 and int(lair.days_since_cleared) >= knob_recolonize_days and knob_pressure > 0.0:
				var rec_fam := _species_family_for(String(lair.species))
				var blocked_family := not is_species_family_allowed(rec_fam)
				var blocked_undead := _is_undead_lair(lair) and knob_undead_mult <= 0.0
				if not blocked_family and not blocked_undead:
					_recolonize_lair(lair)
			continue

		var pop := int(lair.population)
		var cap := int(lair.capacity)
		var r_rate := float(lair.growth_r)
		var food := float(lair.food_supply)
		var is_undead := _is_undead_lair(lair)
		var cadence_tick := true
		if knob_growth_cadence == "yearly":
			cadence_tick = (day % DAYS_PER_YEAR == 0)

		if pop > 0 and pop < cap and r_rate > 0.0 and cadence_tick:
			var undead_scale := knob_undead_mult if is_undead else 1.0
			if undead_scale > 0.0:
				if knob_growth_cadence == "monthly" and is_equal_approx(undead_scale, 1.0):
					var noise := 0.85 + RealmRng.draw_f01(world_seed, lid, RealmRng.STREAM_MON_LAIR_GROWTH, day, 0) * 0.30
					var daily_rate := (r_rate / 12.0) * 1.45
					var logistic := daily_rate * float(pop) * (1.0 - float(pop) / float(cap)) * food * knob_pressure * knob_lair_growth * noise
					var brood_pulse := 0.0
					if knob_brood_pulse and posmod(day - 1, DAYS_PER_YEAR) < SPRING_DAYS:
						brood_pulse = logistic * 0.5
					var stir := (0.04 * float(cap) / 7.0) * knob_lair_growth if (day % 7 == 0 and knob_pressure > 0.0) else 0.0
					var acc := float(lair.growth_accum) + logistic + brood_pulse + stir
					var gain := int(floor(acc))
					if gain > 0:
						pop = mini(cap, pop + gain)
						acc -= float(gain)
					lair["population"] = pop
					lair["growth_accum"] = snappedf(acc, 0.0001)
				else:
					var noise := 0.85 + RealmRng.draw_f01(world_seed, lid, RealmRng.STREAM_MON_LAIR_GROWTH, day, 0) * 0.30
					var daily_rate := (r_rate / 12.0) * 1.45
					if knob_growth_cadence == "session":
						daily_rate = (r_rate / 4.0) * 1.45
					elif knob_growth_cadence == "yearly":
						daily_rate = r_rate * 1.45
					var logistic := daily_rate * float(pop) * (1.0 - float(pop) / float(cap)) * food * knob_pressure * knob_lair_growth * undead_scale * noise
					var brood_pulse := 0.0
					if knob_brood_pulse and (knob_growth_cadence == "yearly" or posmod(day - 1, DAYS_PER_YEAR) < SPRING_DAYS):
						brood_pulse = logistic * 0.5
					var stir := 0.0
					if knob_pressure > 0.0:
						if knob_growth_cadence == "session":
							stir = (0.04 * float(cap) / 7.0) * knob_lair_growth * undead_scale
						elif knob_growth_cadence == "yearly":
							stir = (0.04 * float(cap)) * knob_lair_growth * undead_scale
						elif day % 7 == 0:
							stir = (0.04 * float(cap) / 7.0) * knob_lair_growth * undead_scale
					var acc := float(lair.growth_accum) + logistic + brood_pulse + stir
					var gain := int(floor(acc))
					if gain > 0:
						pop = mini(cap, pop + gain)
						acc -= float(gain)
					lair["population"] = pop
					lair["growth_accum"] = snappedf(acc, 0.0001)

		var rise_stride := 15
		if knob_growth_cadence == "session":
			rise_stride = 5
		elif knob_growth_cadence == "yearly":
			rise_stride = DAYS_PER_YEAR
		if r_rate <= 0.0 and pop < cap and day % rise_stride == 0 and knob_sim_coupling > 0.0:
			if is_undead and knob_undead_mult > 0.0:
				if is_equal_approx(knob_undead_mult, 1.0) and knob_growth_cadence == "monthly":
					var sim_gain := maxi(1, int(round(knob_sim_coupling)))
					pop = mini(cap, pop + sim_gain)
					lair["population"] = pop
				else:
					var cadence_u := 2.0 if knob_growth_cadence == "yearly" else 1.0
					var u_acc := float(lair.growth_accum) + knob_sim_coupling * knob_undead_mult * cadence_u
					var u_gain := int(floor(u_acc))
					if u_gain > 0:
						pop = mini(cap, pop + u_gain)
						u_acc -= float(u_gain)
					lair["population"] = pop
					lair["growth_accum"] = snappedf(u_acc, 0.0001)

		var tier := _compute_stage(pop, cap)
		lair["tier"] = tier
		lair["stage_name"] = STAGE_NAMES[tier]
		lair["territory_radius"] = snappedf(_compute_radius(float(lair.base_radius_km), tier), 0.01)
		if tier >= 3 and not bool(lair.notable_promoted):
			lair["notable_promoted"] = true
			lair["notable_name"] = _notable_name(lid, String(lair.species))

		var active_raids := _count_active_parties(lid)
		if knob_raid_rate > 0.0 and pop >= 3 and int(lair.days_until_raid) >= 0:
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


func _recolonize_lair(lair: Dictionary) -> void:
	var lid := int(lair.lair_id)
	var cap := maxi(1, int(lair.capacity))
	var new_pop := clampi(maxi(2, int(round(float(cap) * 0.25))), 1, cap)
	var tier := _compute_stage(new_pop, cap)
	lair["cleared"] = false
	lair["cleared_by_slot"] = -1
	lair["days_since_cleared"] = 0
	lair["population"] = new_pop
	lair["tier"] = tier
	lair["stage_name"] = STAGE_NAMES[tier]
	lair["territory_radius"] = snappedf(_compute_radius(float(lair.base_radius_km), tier), 0.01)
	lair["growth_accum"] = 0.0
	lair["notable_promoted"] = tier >= 3
	lair["notable_name"] = _notable_name(lid, String(lair.species)) if tier >= 3 else ""
	lair["days_until_raid"] = _draw_raid_interval(lid, float(lair.raid_propensity), float(lair.food_supply), 1.0, tier) if knob_raid_rate > 0.0 else -1
	lair["pressure"] = snappedf(_compute_pressure(new_pop, cap, tier, 0), 0.001)


func _dispatch_raid_party(lair: Dictionary, target_settlement_id: int) -> Dictionary:
	var lid := int(lair.lair_id)
	var pop := int(lair.population)
	var raid_frac := 0.35 + RealmRng.draw_f01(world_seed, lid, RealmRng.STREAM_MON_SPAWN, day, 0) * 0.20
	var raid_count := clampi(int(round(float(pop) * raid_frac)), 2, maxi(2, pop - 1))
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

	_ensure_threat_situation(lid, target_settlement_id, float(lair.pressure))
	return party


func _resolve_raid_arrival(pt: Dictionary) -> void:
	var sid := int(pt.target_settlement_id)
	if not settlements_by_id.has(sid):
		pt["status"] = "returned"
		return
	var st: Dictionary = settlements_by_id[sid]
	var eid := int(pt.party_id) * 31 + sid
	var r0 := RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_MON_HUNT, day, 0)
	var r1 := RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_MON_HUNT, day, 1)
	var raid_power := float(pt.strength) * (0.85 + r0 * 0.30)
	var def_power := (float(st.garrison) + float(st.walls) * 1.5) * (0.85 + r1 * 0.30)

	if raid_power >= def_power * 0.65:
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
		var losses := maxi(1, int(pt.count) / 2)
		pt["count"] = maxi(0, int(pt.count) - losses)
		st["raids_repelled"] = int(st.raids_repelled) + 1
		pt["outcome"] = "repelled"
		pt["status"] = "returning" if int(pt.count) > 0 else "dispersed"
		pt["order"] = "Flee"


func _pick_raid_target(lair: Dictionary) -> int:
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
	var hunger_mult := clampf(2.0 - food, 0.5, 1.75)
	var stage_mult := 1.0 + 0.45 * float(tier)
	var denom := maxf(raid_propensity * knob_raid_rate * hunger_mult * sim_mult * stage_mult, 0.14)
	var base_days := 22.0 / denom
	var jitter := 0.80 + RealmRng.draw_f01(world_seed, lair_id, RealmRng.STREAM_MON_RAID, day, 0) * 0.40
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
	var pi := RealmRng.draw_int_range(world_seed, lair_id, RealmRng.STREAM_MON_BESTIARY, day, 0, 0, PREFIXES.size() - 1)
	var ei := RealmRng.draw_int_range(world_seed, lair_id, RealmRng.STREAM_MON_BESTIARY, day, 1, 0, EPITHETS.size() - 1)
	return "%s-%s (%s)" % [PREFIXES[pi], EPITHETS[ei], species_id]


# ------------------------------------------------------------------ SaveGame (`LAIR` mixed-scope) & State Hash

## Section 255 (`SaveGame.SHARED_SECTION`): world lairs, settlements, raiding parties, situations.
func save_shared_dict() -> Dictionary:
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

	var shared := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"day": day,
		"next_party_id": next_party_id,
		"next_situation_id": next_situation_id,
		"knob_pressure": snappedf(knob_pressure, 0.001),
		"knob_lair_growth": snappedf(knob_lair_growth, 0.001),
		"knob_raid_rate": snappedf(knob_raid_rate, 0.001),
		"knob_sim_coupling": snappedf(knob_sim_coupling, 0.001),
		"knob_recolonize_days": knob_recolonize_days,
		"knob_brood_pulse": knob_brood_pulse,
		"systems_monsters_enabled": systems_monsters_enabled,
		"lairs": lairs_out,
		"settlements": settles_out,
		"parties": parties_out,
		"situations": situations.duplicate(true),
	}
	if not knob_species_set.is_empty():
		shared["knob_species_set"] = knob_species_set.duplicate()
	if knob_undead != "normal" or not is_equal_approx(knob_undead_mult, 1.0):
		shared["knob_undead"] = knob_undead
		shared["knob_undead_mult"] = snappedf(knob_undead_mult, 0.001)
	if knob_growth_cadence != "monthly":
		shared["knob_growth_cadence"] = knob_growth_cadence
	return shared


## Per-slot section `0..N-1`: discovery and clear records for one `player_slot`.
func to_slot_save_dict(slot: int) -> Dictionary:
	var disc: Array = (discovered_lairs_by_slot.get(slot, []) as Array).duplicate()
	disc.sort()
	var clr: Array = (cleared_lairs_by_slot.get(slot, []) as Array).duplicate()
	clr.sort()
	return {
		"schema_version": SCHEMA_VERSION,
		"slot": slot,
		"discovered_lairs": disc,
		"cleared_lairs": clr,
	}


func from_slot_save_dict(slot: int, d: Dictionary) -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid lair slot %d" % slot}
	var disc_out: Array = []
	var disc_v: Variant = d.get("discovered_lairs", [])
	if disc_v is Array:
		for v in (disc_v as Array):
			disc_out.append(_safe_int(v, 0))
	disc_out.sort()
	var clr_out: Array = []
	var clr_v: Variant = d.get("cleared_lairs", [])
	if clr_v is Array:
		for v in (clr_v as Array):
			clr_out.append(_safe_int(v, 0))
	clr_out.sort()
	discovered_lairs_by_slot[slot] = disc_out
	cleared_lairs_by_slot[slot] = clr_out
	return {"ok": true, "error": ""}


## Full lossless $i64-safe save dictionary (shared + all slots).
func to_save_dict() -> Dictionary:
	var out := save_shared_dict()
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
	out["discovered_lairs_by_slot"] = disc_out
	out["cleared_lairs_by_slot"] = clr_out
	return out


func to_dict(slot: int = -1) -> Dictionary:
	if slot >= 0:
		return to_slot_save_dict(slot)
	return to_save_dict()


## Build SaveGame `LAIR` mixed-scope sections (section 255 shared + per-slot sections 0..254).
func to_lair_sections() -> Array:
	var secs: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, save_shared_dict())]
	var seen_slots: Dictionary = {}
	for k in discovered_lairs_by_slot:
		seen_slots[int(k)] = true
	for k in cleared_lairs_by_slot:
		seen_slots[int(k)] = true
	var slot_list := seen_slots.keys()
	slot_list.sort()
	for s_v in slot_list:
		var sl := int(s_v)
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			secs.append(SaveGame.slot_section(sl, to_slot_save_dict(sl)))
	return secs


## Restore from a decoded SaveGame `LAIR` chunk (`chunk["decoded_sections"]`).
func load_lair_chunk(chunk: Dictionary) -> Dictionary:
	var dsecs: Variant = chunk.get("decoded_sections", {})
	if not (dsecs is Dictionary):
		return {"ok": false, "error": "LAIR chunk missing decoded_sections"}
	var dm: Dictionary = dsecs
	var shared_k := str(SaveGame.SHARED_SECTION)
	if dm.has(shared_k) and dm[shared_k] is Dictionary:
		var rsh := load_shared_dict(dm[shared_k] as Dictionary)
		if not bool(rsh["ok"]):
			return rsh
	discovered_lairs_by_slot.clear()
	cleared_lairs_by_slot.clear()
	for sk in dm.keys():
		var sks := String(sk)
		if sks == shared_k or not sks.is_valid_int():
			continue
		var sl := sks.to_int()
		if dm[sk] is Dictionary:
			var rsl := from_slot_save_dict(sl, dm[sk] as Dictionary)
			if not bool(rsl["ok"]):
				return rsl
	return {"ok": true, "error": ""}


static func _safe_float(raw_val: Variant, fallback: float) -> float:
	if (typeof(raw_val) == TYPE_INT or typeof(raw_val) == TYPE_FLOAT) and not (raw_val is bool):
		var f := float(raw_val)
		if is_finite(f):
			return f
	return fallback


static func _safe_int(raw_val: Variant, fallback: int) -> int:
	if typeof(raw_val) == TYPE_INT and not (raw_val is bool):
		return int(raw_val)
	if typeof(raw_val) == TYPE_FLOAT:
		var f := float(raw_val)
		if is_finite(f):
			return int(f)
	elif typeof(raw_val) == TYPE_STRING and (raw_val as String).is_valid_int():
		return int(raw_val)
	return fallback


func load_shared_dict(d: Dictionary) -> Dictionary:
	const VALID_PARTY_STATUS := ["marching", "raiding", "returning", "returned", "dispersed"]
	world_seed = _safe_int(d.get("world_seed", 42), 42)
	day = maxi(0, _safe_int(d.get("day", 0), 0))
	next_party_id = maxi(1, _safe_int(d.get("next_party_id", 1), 1))
	next_situation_id = maxi(1, _safe_int(d.get("next_situation_id", 1), 1))
	knob_pressure = maxf(0.0, _safe_float(d.get("knob_pressure", 1.2), 1.2))
	knob_lair_growth = maxf(0.0, _safe_float(d.get("knob_lair_growth", 1.25), 1.25))
	knob_raid_rate = maxf(0.0, _safe_float(d.get("knob_raid_rate", 1.25), 1.25))
	knob_sim_coupling = maxf(0.0, _safe_float(d.get("knob_sim_coupling", 1.0), 1.0))
	knob_recolonize_days = maxi(0, _safe_int(d.get("knob_recolonize_days", 1095), 1095))
	knob_brood_pulse = bool(d.get("knob_brood_pulse", true))
	systems_monsters_enabled = bool(d.get("systems_monsters_enabled", true))
	knob_species_set.clear()
	var ss_raw: Variant = d.get("knob_species_set", [])
	if ss_raw is Array:
		for sv in (ss_raw as Array):
			var tok := String(sv).strip_edges().to_lower()
			if not tok.is_empty() and not (tok in knob_species_set):
				knob_species_set.append(tok)
		knob_species_set.sort()
	var ku_str := String(d.get("knob_undead", "normal")).strip_edges().to_lower()
	knob_undead = ku_str if UNDEAD_ENUM_MAP.has(ku_str) else "normal"
	knob_undead_mult = clampf(_safe_float(d.get("knob_undead_mult", float(UNDEAD_ENUM_MAP[knob_undead])), float(UNDEAD_ENUM_MAP[knob_undead])), 0.0, 2.0)
	var kgc_str := String(d.get("knob_growth_cadence", "monthly")).strip_edges().to_lower()
	knob_growth_cadence = kgc_str if (kgc_str in VALID_GROWTH_CADENCES) else "monthly"

	lairs_by_id.clear()
	var lairs_raw: Variant = d.get("lairs", {})
	if typeof(lairs_raw) == TYPE_DICTIONARY:
		for k_var in (lairs_raw as Dictionary):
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
			var raw_sp_arr: Variant = raw.get("spawned_raid_parties", [])
			if typeof(raw_sp_arr) == TYPE_ARRAY:
				for pv in (raw_sp_arr as Array):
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
			lairs_by_id[lid] = raw

	settlements_by_id.clear()
	var settles_raw: Variant = d.get("settlements", {})
	if typeof(settles_raw) == TYPE_DICTIONARY:
		for k_var in (settles_raw as Dictionary):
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
			settlements_by_id[sid] = raw

	parties_by_id.clear()
	var parties_raw: Variant = d.get("parties", {})
	if typeof(parties_raw) == TYPE_DICTIONARY:
		for k_var in (parties_raw as Dictionary):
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
			parties_by_id[pid] = raw

	situations.clear()
	discovered_lairs_by_slot.clear()
	cleared_lairs_by_slot.clear()
	var sits_raw: Variant = d.get("situations", [])
	if typeof(sits_raw) == TYPE_ARRAY:
		for sit_var in (sits_raw as Array):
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
			situations.append(sit)

	return {"ok": true, "error": ""}


## In-place restore from a full `to_save_dict()` dictionary.
func from_save_dict(d: Dictionary) -> void:
	load_shared_dict(d)
	discovered_lairs_by_slot.clear()
	var disc_raw: Variant = d.get("discovered_lairs_by_slot", {})
	if typeof(disc_raw) == TYPE_DICTIONARY:
		for k_var in (disc_raw as Dictionary):
			var ks := String(k_var)
			if not ks.is_valid_int() or int(ks) < 0 or typeof((disc_raw as Dictionary)[k_var]) != TYPE_ARRAY:
				continue
			var arr: Array = []
			for v in ((disc_raw as Dictionary)[k_var] as Array):
				arr.append(_safe_int(v, 0))
			arr.sort()
			discovered_lairs_by_slot[int(ks)] = arr

	cleared_lairs_by_slot.clear()
	var clr_raw: Variant = d.get("cleared_lairs_by_slot", {})
	if typeof(clr_raw) == TYPE_DICTIONARY:
		for k_var in (clr_raw as Dictionary):
			var ks := String(k_var)
			if not ks.is_valid_int() or int(ks) < 0 or typeof((clr_raw as Dictionary)[k_var]) != TYPE_ARRAY:
				continue
			var arr: Array = []
			for v in ((clr_raw as Dictionary)[k_var] as Array):
				arr.append(_safe_int(v, 0))
			arr.sort()
			cleared_lairs_by_slot[int(ks)] = arr


## GameSession-compatible `from_dict(slot, d)` (per-slot `LAIR`) or full `from_dict(d)`.
func from_dict(slot_or_dict: Variant, maybe_dict: Variant = null) -> Dictionary:
	if slot_or_dict is int and maybe_dict is Dictionary:
		return from_slot_save_dict(int(slot_or_dict), maybe_dict as Dictionary)
	if slot_or_dict is Dictionary:
		from_save_dict(slot_or_dict as Dictionary)
		return {"ok": true, "error": ""}
	return {"ok": false, "error": "invalid arguments to LairSim.from_dict"}


static func from_save(d: Dictionary, p_monster_data: MonsterData) -> LairSim:
	var sim := LairSim.new(p_monster_data, _safe_int(d.get("world_seed", 42), 42))
	sim.from_save_dict(d)
	return sim


func state_hash() -> int:
	var sha := RealmRng.hash_variant(to_save_dict())
	if sha.length() >= 16:
		var parsed := RealmRng.from_hex64(sha.substr(0, 16), true)
		if bool(parsed["ok"]):
			return int(parsed["value"])
	return RealmRng.hash_string(JSON.stringify(to_save_dict(), "", true))
