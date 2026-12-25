class_name RegionSchedules
extends RefCounted
## M8 Scale & Travel — Region-Tier Schedules at Scale (>= 1,200 Regional Actors Across 40 Settlements).
##
## Evaluates resident, guard, trader, ferryman, banker, mason, farmer, and priest daily schedules
## in closed form using packed Struct-of-Arrays storage (`PackedInt32Array` / `PackedByteArray`)
## within a strict < 2.0 ms per-tick budget.
##
## SaveGame `RSCH` world-chunk contract (`docs/SAVES.md`):
##   Stores ONLY `last_tick` and `actor_override` (plus `schema_version`). Roles, shifts, slots,
##   and phases are closed-form derived from WorldSilhouettes + world_seed + (last_tick, actor_override).

const SCHEMA_VERSION := 1

# Canonical SIM_CONTRACT §11.4 schedule phases (0..7)
const PHASE_SLEEP := 0
const PHASE_DAWN_CHORES := 1
const PHASE_WORK_MORNING := 2
const PHASE_MIDDAY_MEAL := 3
const PHASE_WORK_AFTERNOON := 4
const PHASE_MARKET_SOCIAL := 5
const PHASE_TAVERN_EVENING := 6
const PHASE_NIGHT_WATCH := 7

const PHASE_NAMES := [
	"sleep",
	"dawn_chores",
	"work_morning",
	"midday_meal",
	"work_afternoon",
	"market_social",
	"tavern_evening",
	"night_watch",
]

# Regional actor roles (0..7)
const ROLE_RESIDENT := 0
const ROLE_GUARD := 1
const ROLE_TRADER := 2
const ROLE_FERRYMAN := 3
const ROLE_BANKER := 4
const ROLE_MASON := 5
const ROLE_FARMER := 6
const ROLE_PRIEST := 7

const ROLE_NAMES := [
	"resident",
	"guard",
	"trader",
	"ferryman",
	"banker",
	"mason",
	"farmer",
	"priest",
]

# Dynamic world overrides (0..6) — uniquely determine overridden phase in closed form!
const OVR_NONE := 0
const OVR_SIEGE_WALLS := 1
const OVR_MARKET_DAY := 2
const OVR_STORM_SHELTER := 3
const OVR_FERRY_DUTY := 4
const OVR_WALL_REPAIR := 5
const OVR_SIEGE_SHELTER := 6

const OVERRIDE_NAMES := [
	"none",
	"siege_walls",
	"market_day",
	"storm_shelter",
	"ferry_duty",
	"wall_repair",
	"siege_shelter",
]

# Per-settlement status bitmask passed into step_tick()
const SFLAG_BESIEGED := 1
const SFLAG_MARKET_DAY := 2
const SFLAG_STORM := 4
const SFLAG_WALL_BREACHED := 8

var world_seed: int = 1
var last_tick: int = 0
var actors_per_settlement: int = 32
var settlement_ids: PackedInt64Array = PackedInt64Array()

# Flat Struct-of-Arrays for zero-allocation hot loop
var actor_ids: PackedInt64Array = PackedInt64Array()
var actor_settlement_idx: PackedInt32Array = PackedInt32Array()
var actor_role: PackedByteArray = PackedByteArray()
var actor_shift_min: PackedInt32Array = PackedInt32Array()
var actor_phase: PackedByteArray = PackedByteArray()
var actor_override: PackedByteArray = PackedByteArray()
var actor_slot: PackedByteArray = PackedByteArray()

var _phase_counts: PackedInt32Array = PackedInt32Array()
var _override_counts: PackedInt32Array = PackedInt32Array()

# Deferred RSCH payload staged when from_save_dict() runs before WorldSilhouettes is regenerated.
var _pending_rsch: Dictionary = {}


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_phase_counts.resize(PHASE_NAMES.size())
	_override_counts.resize(OVERRIDE_NAMES.size())


func save_chunk_tag() -> String:
	return "RSCH"


func seed_for_world(world: WorldSilhouettes, per_settlement: int = 32) -> Dictionary:
	if world == null or world.settlements.is_empty():
		return {"ok": false, "error": "cannot seed schedules for empty world"}
	if per_settlement < 8 or per_settlement > 128:
		return {"ok": false, "error": "per_settlement must be in [8, 128]"}

	world_seed = world.world_seed
	actors_per_settlement = per_settlement
	var sorted_sids := WorldSilhouettes.sorted_int_keys(world.settlements)
	var n_sett := sorted_sids.size()
	var total := n_sett * per_settlement

	settlement_ids.resize(n_sett)
	for si in n_sett:
		settlement_ids[si] = sorted_sids[si]

	actor_ids.resize(total)
	actor_settlement_idx.resize(total)
	actor_role.resize(total)
	actor_shift_min.resize(total)
	actor_phase.resize(total)
	actor_override.resize(total)
	actor_slot.resize(total)

	var role_pattern := [
		ROLE_RESIDENT, ROLE_RESIDENT, ROLE_RESIDENT, ROLE_RESIDENT,
		ROLE_FARMER, ROLE_FARMER, ROLE_FARMER, ROLE_FARMER,
		ROLE_GUARD, ROLE_GUARD, ROLE_GUARD, ROLE_GUARD, ROLE_GUARD,
		ROLE_TRADER, ROLE_TRADER, ROLE_TRADER, ROLE_TRADER,
		ROLE_FERRYMAN, ROLE_FERRYMAN,
		ROLE_BANKER, ROLE_BANKER,
		ROLE_MASON, ROLE_MASON, ROLE_MASON,
		ROLE_PRIEST, ROLE_PRIEST,
		ROLE_RESIDENT, ROLE_GUARD, ROLE_TRADER, ROLE_FARMER, ROLE_RESIDENT, ROLE_MASON,
	]

	var idx := 0
	for si in n_sett:
		var sid := sorted_sids[si]
		var s: Dictionary = world.settlements[sid]
		var has_bank := bool(s.get("has_counting_house", false))
		var has_walls := bool(s.get("has_walls", false))
		for k in per_settlement:
			var aid := (1 << 56) | ((si + 1) << 20) | (k + 1)
			var r: int = role_pattern[k % role_pattern.size()]
			if r == ROLE_BANKER and not has_bank:
				r = ROLE_TRADER
			elif r == ROLE_MASON and not has_walls:
				r = ROLE_FARMER
			var jitter := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_PPL_SCHEDULE, 1, 0, -20, 20)
			actor_ids[idx] = aid
			actor_settlement_idx[idx] = si
			actor_role[idx] = r
			actor_shift_min[idx] = jitter
			actor_phase[idx] = PHASE_SLEEP
			actor_override[idx] = OVR_NONE
			actor_slot[idx] = (k % 8)
			idx += 1

	last_tick = 0
	if not _pending_rsch.is_empty():
		var staged := _pending_rsch.duplicate(true)
		_pending_rsch.clear()
		var apply_res := _apply_validated_rsch(int(staged["last_tick"]), staged["overrides"] as Dictionary)
		if not bool(apply_res["ok"]):
			return apply_res

	return {
		"ok": true,
		"settlement_count": n_sett,
		"actor_count": total,
		"per_settlement": per_settlement,
	}


func actor_count() -> int:
	return actor_ids.size()


func build_settlement_flags(besieged_map: Dictionary, market_day_map: Dictionary, storm_map: Dictionary, breached_map: Dictionary) -> PackedByteArray:
	var n := settlement_ids.size()
	var flags := PackedByteArray()
	flags.resize(n)
	for i in n:
		var sid := settlement_ids[i]
		var f := 0
		if besieged_map.has(sid):
			f |= SFLAG_BESIEGED
		if market_day_map.has(sid):
			f |= SFLAG_MARKET_DAY
		if storm_map.has(sid):
			f |= SFLAG_STORM
		if breached_map.has(sid):
			f |= SFLAG_WALL_BREACHED
		flags[i] = f
	return flags


static func _base_phase_for(role: int, slot_id: int, local_min: int) -> int:
	if role == ROLE_GUARD:
		if (slot_id & 1) == 0:
			if local_min >= 1200 or local_min < 360:
				return PHASE_NIGHT_WATCH
			elif local_min < 720:
				return PHASE_SLEEP
			elif local_min < 900:
				return PHASE_MIDDAY_MEAL
			else:
				return PHASE_WORK_AFTERNOON
		else:
			if local_min < 360 or local_min >= 1320:
				return PHASE_SLEEP
			elif local_min < 450:
				return PHASE_DAWN_CHORES
			elif local_min < 720:
				return PHASE_WORK_MORNING
			elif local_min < 810:
				return PHASE_MIDDAY_MEAL
			elif local_min < 1140:
				return PHASE_WORK_AFTERNOON
			else:
				return PHASE_TAVERN_EVENING
	elif role == ROLE_FERRYMAN:
		if local_min >= 360 and local_min < 1200:
			return PHASE_WORK_MORNING if local_min < 780 else PHASE_WORK_AFTERNOON
		elif local_min >= 1200 and local_min < 1350:
			return PHASE_TAVERN_EVENING
		else:
			return PHASE_SLEEP
	else:
		if local_min < 330 or local_min >= 1350:
			return PHASE_SLEEP
		elif local_min < 450:
			return PHASE_DAWN_CHORES
		elif local_min < 720:
			return PHASE_WORK_MORNING
		elif local_min < 810:
			return PHASE_MIDDAY_MEAL
		elif local_min < 1050:
			return PHASE_WORK_AFTERNOON
		elif local_min < 1200:
			return PHASE_MARKET_SOCIAL
		else:
			return PHASE_TAVERN_EVENING


static func _phase_from_override(role: int, slot_id: int, local_min: int, ovr: int) -> int:
	match ovr:
		OVR_SIEGE_WALLS:
			return PHASE_NIGHT_WATCH
		OVR_SIEGE_SHELTER:
			return PHASE_SLEEP
		OVR_STORM_SHELTER:
			return PHASE_TAVERN_EVENING if local_min >= 420 else PHASE_SLEEP
		OVR_WALL_REPAIR:
			return PHASE_WORK_AFTERNOON
		OVR_MARKET_DAY:
			return PHASE_MARKET_SOCIAL
		OVR_FERRY_DUTY:
			return PHASE_WORK_MORNING if local_min < 780 else PHASE_WORK_AFTERNOON
		_:
			return _base_phase_for(role, slot_id, local_min)


## Evaluate ALL regional schedules in closed form for `sim_tick` (1 tick = 1 game minute).
func step_tick(sim_tick: int, settlement_flags: PackedByteArray = PackedByteArray()) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := actor_ids.size()
	var n_flags := settlement_flags.size()
	var mod_day := posmod(sim_tick, 1440)

	for p in PHASE_NAMES.size():
		_phase_counts[p] = 0
	for o in OVERRIDE_NAMES.size():
		_override_counts[o] = 0

	for i in n:
		var si := actor_settlement_idx[i]
		var role := actor_role[i]
		var sf := settlement_flags[si] if si < n_flags else 0
		var local_min := mod_day + actor_shift_min[i]
		if local_min < 0:
			local_min += 1440
		elif local_min >= 1440:
			local_min -= 1440

		var phase := _base_phase_for(role, actor_slot[i], local_min)
		var ovr := OVR_NONE
		if role == ROLE_FERRYMAN and local_min >= 360 and local_min < 1200:
			ovr = OVR_FERRY_DUTY

		# Priority overrides: Siege > Storm > Wall Repair > Market Day
		if (sf & SFLAG_BESIEGED) != 0:
			if role == ROLE_GUARD or role == ROLE_MASON:
				phase = PHASE_NIGHT_WATCH
				ovr = OVR_SIEGE_WALLS
			else:
				phase = PHASE_SLEEP
				ovr = OVR_SIEGE_SHELTER
		elif (sf & SFLAG_STORM) != 0:
			if role == ROLE_FERRYMAN or role == ROLE_FARMER or role == ROLE_TRADER:
				phase = PHASE_TAVERN_EVENING if local_min >= 420 else PHASE_SLEEP
				ovr = OVR_STORM_SHELTER
		elif (sf & SFLAG_WALL_BREACHED) != 0 and role == ROLE_MASON and local_min >= 360 and local_min < 1200:
			phase = PHASE_WORK_AFTERNOON
			ovr = OVR_WALL_REPAIR
		elif (sf & SFLAG_MARKET_DAY) != 0 and local_min >= 480 and local_min < 1140:
			if role == ROLE_TRADER or role == ROLE_BANKER or role == ROLE_RESIDENT or role == ROLE_FARMER:
				phase = PHASE_MARKET_SOCIAL
				ovr = OVR_MARKET_DAY

		actor_phase[i] = phase
		actor_override[i] = ovr
		_phase_counts[phase] += 1
		_override_counts[ovr] += 1

	last_tick = sim_tick
	_pending_rsch.clear()
	var elapsed_usec := Time.get_ticks_usec() - t0

	var p_dict: Dictionary = {}
	for p in PHASE_NAMES.size():
		p_dict[PHASE_NAMES[p]] = _phase_counts[p]
	var o_dict: Dictionary = {}
	for o in OVERRIDE_NAMES.size():
		o_dict[OVERRIDE_NAMES[o]] = _override_counts[o]

	return {
		"ok": true,
		"tick": sim_tick,
		"actor_count": n,
		"evaluated_count": n,
		"elapsed_usec": elapsed_usec,
		"elapsed_ms": float(elapsed_usec) / 1000.0,
		"phase_counts": p_dict,
		"override_counts": o_dict,
		"schedule_hash": state_hash(),
	}


func _recompute_phases_from_overrides() -> void:
	var n := actor_ids.size()
	var mod_day := posmod(last_tick, 1440)
	for p in PHASE_NAMES.size():
		_phase_counts[p] = 0
	for o in OVERRIDE_NAMES.size():
		_override_counts[o] = 0
	for i in n:
		var local_min := mod_day + actor_shift_min[i]
		if local_min < 0:
			local_min += 1440
		elif local_min >= 1440:
			local_min -= 1440
		var ovr := actor_override[i]
		var ph := _phase_from_override(actor_role[i], actor_slot[i], local_min, ovr)
		actor_phase[i] = ph
		_phase_counts[ph] += 1
		if ovr < _override_counts.size():
			_override_counts[ovr] += 1


func get_role_counts() -> Dictionary:
	var counts: Dictionary = {}
	for rn: String in ROLE_NAMES:
		counts[rn] = 0
	for i in actor_role.size():
		var r := actor_role[i]
		if r < ROLE_NAMES.size():
			counts[ROLE_NAMES[r]] = int(counts[ROLE_NAMES[r]]) + 1
	return counts


func state_hash() -> String:
	return RealmRng.hash_variant({
		"world_seed": world_seed,
		"last_tick": last_tick,
		"actors_per_settlement": actors_per_settlement,
		"settlement_ids": settlement_ids,
		"actor_ids": actor_ids,
		"actor_settlement_idx": actor_settlement_idx,
		"actor_role": actor_role,
		"actor_shift_min": actor_shift_min,
		"actor_phase": actor_phase,
		"actor_override": actor_override,
		"actor_slot": actor_slot,
	})


# ==============================================================================
# SAVEGAME `RSCH` WORLD CHUNK (docs/SAVES.md: ONLY actor_override & last_tick!)
# ==============================================================================

func to_save_dict() -> Dictionary:
	var ovr_sparse: Dictionary = {}
	for i in actor_override.size():
		var code := int(actor_override[i])
		if code != OVR_NONE:
			ovr_sparse[str(i)] = code
	return {
		"schema_version": SCHEMA_VERSION,
		"last_tick": last_tick,
		"actor_override": ovr_sparse,
	}


func to_dict() -> Dictionary:
	return to_save_dict()


static func _as_int(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).has(RealmRng.I64_TAG):
		return RealmRng.from_hex64((v as Dictionary)[RealmRng.I64_TAG], false)
	return {"ok": false, "value": 0}


func _apply_validated_rsch(new_tick: int, clean_overrides: Dictionary) -> Dictionary:
	var n := actor_ids.size()
	for idx_k in clean_overrides.keys():
		var idx := int(idx_k)
		if idx < 0 or idx >= n:
			return {"ok": false, "error": "RSCH actor_override index %d out of bounds (actor_count=%d)" % [idx, n]}
	for i in n:
		actor_override[i] = OVR_NONE
	for idx_k in clean_overrides.keys():
		actor_override[int(idx_k)] = int(clean_overrides[idx_k])
	last_tick = new_tick
	_recompute_phases_from_overrides()
	return {"ok": true, "error": ""}


func from_save_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "RSCH snapshot must be Dictionary"}
	var d: Dictionary = raw
	if d.has("schema_version"):
		var sv := _as_int(d["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported RSCH schema_version"}
	if not d.has("last_tick") or not d.has("actor_override"):
		return {"ok": false, "error": "RSCH snapshot missing last_tick or actor_override"}

	var tk := _as_int(d["last_tick"])
	if not bool(tk["ok"]) or int(tk["value"]) < 0:
		return {"ok": false, "error": "invalid RSCH last_tick"}
	var new_tick := int(tk["value"])

	var ovr_in: Variant = d["actor_override"]
	var clean_ovr: Dictionary = {}
	if ovr_in is Dictionary:
		for k_v in (ovr_in as Dictionary).keys():
			var ks := String(k_v)
			if not ks.is_valid_int():
				return {"ok": false, "error": "RSCH actor_override key '%s' is not an integer index" % ks}
			var idx := ks.to_int()
			if idx < 0:
				return {"ok": false, "error": "RSCH negative actor_override index %d" % idx}
			var cv := _as_int((ovr_in as Dictionary)[k_v])
			if not bool(cv["ok"]):
				return {"ok": false, "error": "RSCH non-integer override value at %d" % idx}
			var code := int(cv["value"])
			if code < 0 or code >= OVERRIDE_NAMES.size():
				return {"ok": false, "error": "RSCH override code %d out of range" % code}
			if code != OVR_NONE:
				clean_ovr[idx] = code
	else:
		return {"ok": false, "error": "RSCH actor_override must be Dictionary"}

	if actor_ids.is_empty():
		# Stage until seed_for_world() regenerates the actor table from Chronicle + seed.
		last_tick = new_tick
		_pending_rsch = {"last_tick": new_tick, "overrides": clean_ovr}
		return {"ok": true, "error": ""}

	var res := _apply_validated_rsch(new_tick, clean_ovr)
	if bool(res["ok"]):
		_pending_rsch.clear()
	return res


func from_dict(raw: Variant) -> Dictionary:
	return from_save_dict(raw)


func has_pending_rsch() -> bool:
	return not _pending_rsch.is_empty()
