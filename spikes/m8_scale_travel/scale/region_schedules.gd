class_name RegionSchedules
extends RefCounted
## M8 Track 1 — Region-Tier Schedules at Scale (>= 1,200 Regional Actors Across 40 Settlements).
##
## Evaluates resident, guard, trader, ferryman, banker, mason, farmer, and priest daily schedules
## in closed form using packed struct-of-arrays storage (`PackedInt32Array` / `PackedByteArray`)
## so a full sweep of 1,280+ actors runs within a strict `< 2.0 ms` per-tick budget!
##
## Aligns with SIM_CONTRACT.md v0.4 §1.1 & §11.4 (Region tier schedules every 10 game-min;
## 8 canonical phases + siege / market-day / storm / wall-repair overrides).

const _Rng = preload("res://core/m8_rng.gd")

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

# Dynamic world overrides (0..5)
const OVR_NONE := 0
const OVR_SIEGE_WALLS := 1
const OVR_MARKET_DAY := 2
const OVR_STORM_SHELTER := 3
const OVR_FERRY_DUTY := 4
const OVR_WALL_REPAIR := 5

const OVERRIDE_NAMES := [
	"none",
	"siege_walls",
	"market_day",
	"storm_shelter",
	"ferry_duty",
	"wall_repair",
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

# Flat Struct-of-Arrays for zero-allocation hot loop (< 2.0 ms for 1,280+ actors!)
var actor_ids: PackedInt64Array = PackedInt64Array()
var actor_settlement_idx: PackedInt32Array = PackedInt32Array()
var actor_role: PackedByteArray = PackedByteArray()
var actor_shift_min: PackedInt32Array = PackedInt32Array()
var actor_phase: PackedByteArray = PackedByteArray()
var actor_override: PackedByteArray = PackedByteArray()
var actor_slot: PackedByteArray = PackedByteArray()

# Preallocated tallies reused across steps (zero heap churn)
var _phase_counts: PackedInt32Array = PackedInt32Array()
var _override_counts: PackedInt32Array = PackedInt32Array()


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_phase_counts.resize(8)
	_override_counts.resize(6)


## Populate >= 1,200 regional schedules across all 40 settlements deterministically.
## Default: 32 actors/settlement x 40 settlements = 1,280 regional actors!
func seed_for_world(world: WorldSilhouettes, per_settlement: int = 32) -> Dictionary:
	if world == null or world.settlements.is_empty():
		return {"ok": false, "error": "cannot seed schedules for empty world"}
	if per_settlement < 8 or per_settlement > 128:
		return {"ok": false, "error": "per_settlement must be in [8, 128]"}

	world_seed = world.world_seed
	actors_per_settlement = per_settlement
	var sorted_sids := _Rng.sorted_int_keys(world.settlements)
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

	# Role distribution per settlement (ensures residents, guards, traders, ferrymen, bankers, masons, farmers, priests)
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
			var jitter := _Rng.draw_int_range(world_seed, aid, _Rng.STREAM_PPL_SCHEDULE, 1, 0, -20, 20)
			actor_ids[idx] = aid
			actor_settlement_idx[idx] = si
			actor_role[idx] = r
			actor_shift_min[idx] = jitter
			actor_phase[idx] = PHASE_SLEEP
			actor_override[idx] = OVR_NONE
			actor_slot[idx] = (k % 8)
			idx += 1

	last_tick = 0
	return {
		"ok": true,
		"settlement_count": n_sett,
		"actor_count": total,
		"per_settlement": per_settlement,
	}


func actor_count() -> int:
	return actor_ids.size()


## Build per-settlement status bitmask PackedByteArray aligned with `settlement_ids`.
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


## Evaluate ALL regional schedules in closed form for `sim_tick` (1 tick = 1 game minute).
## Returns live microsecond timing AND deterministic phase/override tallies.
func step_tick(sim_tick: int, settlement_flags: PackedByteArray = PackedByteArray()) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := actor_ids.size()
	var n_flags := settlement_flags.size()
	var mod_day := sim_tick % 1440
	if mod_day < 0:
		mod_day += 1440

	for p in 8:
		_phase_counts[p] = 0
	for o in 6:
		_override_counts[o] = 0

	# Tight integer-only hot loop (no Dictionary or String allocation per actor)
	for i in n:
		var si := actor_settlement_idx[i]
		var role := actor_role[i]
		var sf := settlement_flags[si] if si < n_flags else 0
		var local_min := mod_day + actor_shift_min[i]
		if local_min < 0:
			local_min += 1440
		elif local_min >= 1440:
			local_min -= 1440

		var phase := PHASE_SLEEP
		var ovr := OVR_NONE

		# Base closed-form daily cycle by role
		if role == ROLE_GUARD:
			# Split shift guards: even slots take night watch, odd slots take day patrol
			if (actor_slot[i] & 1) == 0:
				if local_min >= 1200 or local_min < 360:
					phase = PHASE_NIGHT_WATCH
				elif local_min < 720:
					phase = PHASE_SLEEP
				elif local_min < 900:
					phase = PHASE_MIDDAY_MEAL
				else:
					phase = PHASE_WORK_AFTERNOON
			else:
				if local_min < 360 or local_min >= 1320:
					phase = PHASE_SLEEP
				elif local_min < 450:
					phase = PHASE_DAWN_CHORES
				elif local_min < 720:
					phase = PHASE_WORK_MORNING
				elif local_min < 810:
					phase = PHASE_MIDDAY_MEAL
				elif local_min < 1140:
					phase = PHASE_WORK_AFTERNOON
				else:
					phase = PHASE_TAVERN_EVENING
		elif role == ROLE_FERRYMAN:
			# Ferrymen operate 06:00..20:00 (360..1200)
			if local_min >= 360 and local_min < 1200:
				phase = PHASE_WORK_MORNING if local_min < 780 else PHASE_WORK_AFTERNOON
				ovr = OVR_FERRY_DUTY
			elif local_min >= 1200 and local_min < 1350:
				phase = PHASE_TAVERN_EVENING
			else:
				phase = PHASE_SLEEP
		else:
			if local_min < 330 or local_min >= 1350:
				phase = PHASE_SLEEP
			elif local_min < 450:
				phase = PHASE_DAWN_CHORES
			elif local_min < 720:
				phase = PHASE_WORK_MORNING
			elif local_min < 810:
				phase = PHASE_MIDDAY_MEAL
			elif local_min < 1050:
				phase = PHASE_WORK_AFTERNOON
			elif local_min < 1200:
				phase = PHASE_MARKET_SOCIAL
			else:
				phase = PHASE_TAVERN_EVENING

		# Priority overrides: Siege > Storm > Wall Repair > Market Day
		if (sf & SFLAG_BESIEGED) != 0:
			if role == ROLE_GUARD or role == ROLE_MASON:
				phase = PHASE_NIGHT_WATCH
				ovr = OVR_SIEGE_WALLS
			else:
				phase = PHASE_SLEEP
				ovr = OVR_STORM_SHELTER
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
	var elapsed_usec := Time.get_ticks_usec() - t0

	var p_dict: Dictionary = {}
	for p in 8:
		p_dict[PHASE_NAMES[p]] = _phase_counts[p]
	var o_dict: Dictionary = {}
	for o in 6:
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
	return _Rng.to_hex64(_Rng.hash_variant({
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
	}))


func to_dict() -> Dictionary:
	# Compact deterministic snapshot: store seed, tick, settlement_ids, per_settlement, and final phases/overrides
	return {
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"last_tick": _Rng.encode_json_lossless(last_tick),
		"actors_per_settlement": _Rng.encode_json_lossless(actors_per_settlement),
		"settlement_ids": _Rng.encode_json_lossless(settlement_ids),
		"actor_count": _Rng.encode_json_lossless(actor_ids.size()),
		"actor_role_b64": Marshalls.raw_to_base64(actor_role),
		"actor_phase_b64": Marshalls.raw_to_base64(actor_phase),
		"actor_override_b64": Marshalls.raw_to_base64(actor_override),
		"actor_slot_b64": Marshalls.raw_to_base64(actor_slot),
		"actor_shift_min": _Rng.encode_json_lossless(actor_shift_min),
	}


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "schedules snapshot must be Dictionary"}
	var d: Dictionary = raw
	for req: String in ["world_seed", "last_tick", "actors_per_settlement", "settlement_ids", "actor_count", "actor_role_b64", "actor_phase_b64", "actor_override_b64", "actor_slot_b64", "actor_shift_min"]:
		if not d.has(req):
			return {"ok": false, "error": "schedules snapshot missing key: %s" % req}

	var dec_seed := _Rng.decode_json_lossless(d["world_seed"])
	var dec_tick := _Rng.decode_json_lossless(d["last_tick"])
	var dec_per := _Rng.decode_json_lossless(d["actors_per_settlement"])
	var dec_sids := _Rng.decode_json_lossless(d["settlement_ids"])
	var dec_cnt := _Rng.decode_json_lossless(d["actor_count"])
	var dec_shift := _Rng.decode_json_lossless(d["actor_shift_min"])
	if not bool(dec_seed["ok"]) or not bool(dec_tick["ok"]) or not bool(dec_per["ok"]) \
		or not bool(dec_sids["ok"]) or not bool(dec_cnt["ok"]) or not bool(dec_shift["ok"]):
		return {"ok": false, "error": "corrupt integer fields in schedules snapshot"}
	if not (dec_sids["value"] is Array) or not (dec_shift["value"] is Array):
		return {"ok": false, "error": "corrupt array fields in schedules snapshot"}

	var total := int(dec_cnt["value"])
	var per := int(dec_per["value"])
	var sids_arr: Array = dec_sids["value"]
	if total < 0 or per < 1 or total != sids_arr.size() * per:
		return {"ok": false, "error": "inconsistent actor_count vs settlement_ids * per_settlement"}

	var roles_raw := Marshalls.base64_to_raw(String(d["actor_role_b64"]))
	var phases_raw := Marshalls.base64_to_raw(String(d["actor_phase_b64"]))
	var ovr_raw := Marshalls.base64_to_raw(String(d["actor_override_b64"]))
	var slot_raw := Marshalls.base64_to_raw(String(d["actor_slot_b64"]))
	var shift_arr: Array = dec_shift["value"]
	if roles_raw.size() != total or phases_raw.size() != total or ovr_raw.size() != total or slot_raw.size() != total or shift_arr.size() != total:
		return {"ok": false, "error": "schedule buffer length mismatch"}

	var new_sids := PackedInt64Array()
	new_sids.resize(sids_arr.size())
	for i in sids_arr.size():
		new_sids[i] = int(sids_arr[i])

	var new_aids := PackedInt64Array()
	var new_sidx := PackedInt32Array()
	var new_shift := PackedInt32Array()
	new_aids.resize(total)
	new_sidx.resize(total)
	new_shift.resize(total)
	var idx := 0
	for si in sids_arr.size():
		for k in per:
			new_aids[idx] = (1 << 56) | ((si + 1) << 20) | (k + 1)
			new_sidx[idx] = si
			new_shift[idx] = int(shift_arr[idx])
			idx += 1

	# Atomic commit
	world_seed = int(dec_seed["value"])
	last_tick = int(dec_tick["value"])
	actors_per_settlement = per
	settlement_ids = new_sids
	actor_ids = new_aids
	actor_settlement_idx = new_sidx
	actor_role = roles_raw
	actor_shift_min = new_shift
	actor_phase = phases_raw
	actor_override = ovr_raw
	actor_slot = slot_raw
	return {"ok": true}
