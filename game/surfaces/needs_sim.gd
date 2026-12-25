class_name NeedsSim
extends RefCounted
## `wet_cold` survival needs simulation (GAME_PLAN §6 M4, GAPS G-5 -> Step 1).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!
## All state is keyed strictly by valid `player_slot: int` (0..254) and persists via SaveGame `PLYR`.
##
## Configurable toggle: `mode = &"off" | &"wet_cold"` (mirrors config knob `player.needs`).
## - Wetness rises from swimming, rain, or Tide spells; dries slowly in dry air and rapidly near a hearth/fire.
## - Cold rises from wetness + ambient/biome chill + wind; warms rapidly near a hearth/fire or inn rest.
## - Cold debuff scales stamina_regen_mult (1.0 -> 0.45) and fires deterministic shiver bark hooks.
## - Heat (cloud WE) gathers toward what the sun and his work lay on him (env heat_load, WeOpenSky.heat_load) and leaves
##   him faster than it came. It only costs him his wind (RigActor.heat_wind): it never harms.

signal bark_emitted(player_slot: int, kind: StringName, text: String)

const SCHEMA_VERSION := 1
const MODE_OFF := &"off"
const MODE_WET_COLD := &"wet_cold"

const CHILL_LEVEL := 2.0       # how cold a point of chill makes a body in the end (tick_slot, body_tau_s)

const SHIVER_BARKS: Array[String] = [
	"B-brrr... soaked to the bone.",
	"Need a hearth before my fingers stiffen.",
	"Cold water chills straight through wool.",
	"Teeth chattering—better find dry firelight.",
]

var mode: StringName = MODE_WET_COLD
var _slots: Dictionary = {}   # valid player_slot (0..254) -> Dictionary


func _init(p_mode: StringName = MODE_WET_COLD) -> void:
	set_mode(p_mode)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


# ---- GameSession / SaveGame PLYR lifecycle ----

func save_chunk_tag() -> String:
	return "PLYR"


func on_join_slot(player_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	register_slot(player_slot)


func on_leave_slot(_player_slot: int) -> void:
	pass


func register_slot(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	ensure_slot(player_slot)
	return true


func unregister_slot(player_slot: int) -> void:
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func set_mode(p_mode: StringName) -> void:
	mode = MODE_OFF if p_mode == MODE_OFF else MODE_WET_COLD
	if mode == MODE_OFF:
		for s: int in _slots.keys():
			_reset_slot(_slots[s])


static func _new_slot_state(player_slot: int) -> Dictionary:
	return {
		"player_slot": player_slot,
		"wetness": 0.0,
		"cold": 0.0,
		"heat": 0.0,
		"body_temp_c": 37.0,
		"stamina_regen_mult": 1.0,
		"shivering": false,
		"hypothermia_downed": false,
		"shiver_cooldown": 0.0,
		"shiver_count": 0,
		"last_bark": "",
	}


func ensure_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return _slots[player_slot]


func _reset_slot(st: Dictionary) -> void:
	st["wetness"] = 0.0
	st["cold"] = 0.0
	st["heat"] = 0.0
	st["body_temp_c"] = 37.0
	st["stamina_regen_mult"] = 1.0
	st["shivering"] = false
	st["hypothermia_downed"] = false
	st["shiver_cooldown"] = 0.0
	st["shiver_count"] = 0
	st["last_bark"] = ""


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _slots.has(player_slot):
		return (_slots[player_slot] as Dictionary).duplicate(true)
	return _new_slot_state(player_slot)


static func _finite_float(val: Variant, fallback: float) -> float:
	if (val is bool) or not (val is float or val is int):
		return fallback
	var fv := float(val)
	return fv if is_finite(fv) else fallback


## Deterministic fixed-step update for one valid player slot.
## `env`: {in_water, submersion, rain, tide_wet, ambient_temp_c, near_hearth, hearth_strength, wind_chill, insulation, heat_load}
## Lane N (docs/cloud/n/reach/cold.md): with `body_tau_s` > 0 the cold settles toward what the air, the wet and the wind
## make of a body (CHILL_LEVEL a point of chill), over that many seconds (a fire warms in a fifth of it), instead of
## running to the end of the scale within seconds of any cool day. Without it the old rates hold.
func tick_slot(player_slot: int, dt: float, env: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st := ensure_slot(player_slot)
	if mode == MODE_OFF:
		_reset_slot(st)
		return st

	var step_dt := dt if (is_finite(dt) and dt > 0.0) else 0.0
	var in_water := bool(env.get("in_water", false))
	var submersion := clampf(_finite_float(env.get("submersion", 1.0 if in_water else 0.0), 1.0 if in_water else 0.0), 0.0, 1.5)
	var rain := clampf(_finite_float(env.get("rain", 0.0), 0.0), 0.0, 1.0)
	var tide_wet := maxf(0.0, _finite_float(env.get("tide_wet", 0.0), 0.0))
	var ambient_temp_c := _finite_float(env.get("ambient_temp_c", 12.0), 12.0)
	var near_hearth := bool(env.get("near_hearth", false))
	var hearth_strength := clampf(_finite_float(env.get("hearth_strength", 1.0 if near_hearth else 0.0), 1.0 if near_hearth else 0.0), 0.0, 2.0)
	var wind_chill := maxf(0.0, _finite_float(env.get("wind_chill", 0.0), 0.0))
	var insulation := clampf(_finite_float(env.get("insulation", 0.15), 0.15), 0.0, 0.70)
	var body_tau := maxf(0.0, _finite_float(env.get("body_tau_s", 0.0), 0.0))

	# 1. Wetness evolution.
	var wet := float(st["wetness"])
	var hearth_active := near_hearth and hearth_strength > 0.01 and not in_water
	if tide_wet > 0.0:
		wet += tide_wet
	if in_water:
		wet += 42.0 * maxf(submersion, 0.35) * step_dt
	elif rain > 0.01 and not hearth_active:
		wet += 14.0 * rain * step_dt
	else:
		var dry_rate := (26.0 * hearth_strength) if hearth_active else 2.5
		wet -= dry_rate * step_dt
	wet = clampf(wet, 0.0, 100.0)
	st["wetness"] = wet

	# 2. Cold evolution (wetness chills proportional to ambient coolness; hearth warmth requires strength > 0).
	var cold := float(st["cold"])
	var cool_factor := clampf((22.0 - ambient_temp_c) / 14.0, 0.0, 1.5)
	var wet_chill := (wet / 100.0) * 18.0 * cool_factor
	var amb_chill := maxf(0.0, 15.0 - ambient_temp_c) * 1.15
	var total_chill := (wet_chill + amb_chill + wind_chill * 4.0 * maxf(cool_factor, 0.25)) * (1.0 - insulation)
	if body_tau > 0.0:
		var settle := 0.0 if hearth_active or ambient_temp_c >= 22.0 else clampf(total_chill * CHILL_LEVEL, 0.0, 100.0)
		cold += (settle - cold) * (1.0 - exp(-step_dt / (body_tau * (0.2 if hearth_active else 1.0))))
	elif hearth_active:
		var net_warm := 28.0 * hearth_strength - total_chill * 0.35
		cold -= net_warm * step_dt
	elif ambient_temp_c >= 22.0 and not in_water:
		# Warm air prevents hypothermia and gently warms the body even in warm summer rain.
		cold -= (4.0 + (ambient_temp_c - 22.0) * 0.4) * step_dt
	elif wet < 8.0 and ambient_temp_c >= 17.0:
		cold -= 5.0 * step_dt
	else:
		cold += total_chill * step_dt
	cold = clampf(cold, 0.0, 100.0)
	st["cold"] = cold

	# Heat goes toward its load (0 when the air is mild) and a cold body has none.
	var want_heat := clampf(_finite_float(env.get("heat_load", 0.0), 0.0), 0.0, 1.0) * 100.0
	if want_heat > 0.0 or float(st["heat"]) > 0.0:
		var hr: Dictionary = WeOpenSky.rules("heat")
		var heat := float(st["heat"])
		st["heat"] = minf(want_heat, heat + float(hr.get("rise_s", 0.8)) * step_dt) if want_heat > heat \
			else maxf(want_heat, heat - float(hr.get("fall_s", 2.5)) * step_dt * (4.0 if in_water else 1.0))

	# 3. Derived physiology, debuff, and deterministic shiver bark hook.
	st["body_temp_c"] = 37.0 - (cold / 100.0) * 5.0
	st["stamina_regen_mult"] = clampf(1.0 - (cold / 100.0) * 0.55, 0.45, 1.0)
	st["shivering"] = cold >= 35.0
	st["hypothermia_downed"] = cold >= 99.5

	var cd := maxf(0.0, float(st["shiver_cooldown"]) - step_dt)
	st["shiver_cooldown"] = cd
	if bool(st["shivering"]) and cd <= 0.0:
		var idx := int(st["shiver_count"]) % SHIVER_BARKS.size()
		var line := SHIVER_BARKS[idx]
		st["shiver_count"] = int(st["shiver_count"]) + 1
		st["shiver_cooldown"] = 4.0
		st["last_bark"] = line
		bark_emitted.emit(player_slot, &"shiver", line)
	return st


## Convenience bridge: pulls live `in_water` & `submersion` from `SwimController` for `player_slot`.
func tick_from_swim(player_slot: int, dt: float, swim: SwimController, env_extra: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var env := env_extra.duplicate(true)
	if swim != null:
		var sw := swim.state_of(player_slot)
		if not sw.is_empty():
			env["in_water"] = bool(sw["in_water"])
			env["submersion"] = float(sw["submersion"])
	return tick_slot(player_slot, dt, env)


## Instant warm & dry recovery from resting in a rented inn bed or dry hearth camp.
func warm_and_dry(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	var st := ensure_slot(player_slot)
	st["wetness"] = 0.0
	st["cold"] = 0.0
	st["heat"] = 0.0
	st["body_temp_c"] = 37.0
	st["stamina_regen_mult"] = 1.0
	st["shivering"] = false
	st["hypothermia_downed"] = false
	st["shiver_cooldown"] = 0.0
	return true


## Cloud WE: hours out in the rain, or dry under a roof, leave him so wet (0..100).
func soak(player_slot: int, wet: float) -> void:
	if is_valid_slot(player_slot):
		ensure_slot(player_slot)["wetness"] = clampf(wet, 0.0, 100.0)


## ... and in the snow or the wind: he comes in at least so cold (0..100), never down from it.
func chill(player_slot: int, cold: float) -> void:
	if is_valid_slot(player_slot):
		var st := ensure_slot(player_slot)
		st["cold"] = maxf(float(st["cold"]), clampf(cold, 0.0, 70.0))


# ---- Per-slot persistence (SaveGame PLYR chunk; strictly finite RFC-8259 JSON-safe) ----

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	return {
		"schema_version": SCHEMA_VERSION,
		"mode": String(mode),
		"wetness": float(st["wetness"]),
		"cold": float(st["cold"]),
		"heat": float(st["heat"]),
		"body_temp_c": float(st["body_temp_c"]),
		"stamina_regen_mult": float(st["stamina_regen_mult"]),
		"shivering": bool(st["shivering"]),
		"hypothermia_downed": bool(st["hypothermia_downed"]),
		"shiver_cooldown": float(st["shiver_cooldown"]),
		"shiver_count": int(st["shiver_count"]),
		"last_bark": String(st["last_bark"]),
	}


static func _read_finite_num(snap: Dictionary, key: String, lo: float, hi: float) -> Dictionary:
	if not snap.has(key):
		return {"ok": false, "value": 0.0, "error": "needs snapshot missing '%s'" % key}
	var v: Variant = snap[key]
	if (v is bool) or not (v is float or v is int):
		return {"ok": false, "value": 0.0, "error": "needs.%s must be a number" % key}
	var fv := float(v)
	if not is_finite(fv) or fv < lo or fv > hi:
		return {"ok": false, "value": 0.0, "error": "needs.%s out of range [%s, %s]: %s" % [key, str(lo), str(hi), str(v)]}
	return {"ok": true, "value": fv, "error": ""}


## Transactional per-slot restore: rejects corrupt/invalid snapshots without mutating live state.
func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "needs snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not snap.has("schema_version"):
		return {"ok": false, "error": "needs snapshot missing schema_version"}
	var ver_v: Variant = snap["schema_version"]
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported needs schema_version %s" % str(ver_v)}

	if snap.has("mode"):
		if not (snap["mode"] is String or snap["mode"] is StringName):
			return {"ok": false, "error": "needs.mode must be a String"}
		var ms := String(snap["mode"])
		if ms != String(MODE_OFF) and ms != String(MODE_WET_COLD):
			return {"ok": false, "error": "invalid needs.mode '%s'" % ms}

	var st := _new_slot_state(player_slot)
	var r_wet := _read_finite_num(snap, "wetness", 0.0, 100.0)
	if not bool(r_wet["ok"]):
		return {"ok": false, "error": String(r_wet["error"])}
	st["wetness"] = float(r_wet["value"])

	var r_cold := _read_finite_num(snap, "cold", 0.0, 100.0)
	if not bool(r_cold["ok"]):
		return {"ok": false, "error": String(r_cold["error"])}
	var cold := float(r_cold["value"])
	st["cold"] = cold

	if snap.has("heat"):                      # cloud WE; a save from before it has none
		var r_heat := _read_finite_num(snap, "heat", 0.0, 100.0)
		if not bool(r_heat["ok"]):
			return {"ok": false, "error": String(r_heat["error"])}
		st["heat"] = float(r_heat["value"])

	if snap.has("body_temp_c"):
		var r_temp := _read_finite_num(snap, "body_temp_c", 30.0, 42.0)
		if not bool(r_temp["ok"]):
			return {"ok": false, "error": String(r_temp["error"])}
		st["body_temp_c"] = float(r_temp["value"])
	else:
		st["body_temp_c"] = 37.0 - (cold / 100.0) * 5.0

	if snap.has("stamina_regen_mult"):
		var r_stam := _read_finite_num(snap, "stamina_regen_mult", 0.45, 1.0)
		if not bool(r_stam["ok"]):
			return {"ok": false, "error": String(r_stam["error"])}
		st["stamina_regen_mult"] = float(r_stam["value"])
	else:
		st["stamina_regen_mult"] = clampf(1.0 - (cold / 100.0) * 0.55, 0.45, 1.0)

	if snap.has("shivering"):
		if not (snap["shivering"] is bool):
			return {"ok": false, "error": "needs.shivering must be a bool"}
		st["shivering"] = bool(snap["shivering"])
	else:
		st["shivering"] = cold >= 35.0

	if snap.has("hypothermia_downed"):
		if not (snap["hypothermia_downed"] is bool):
			return {"ok": false, "error": "needs.hypothermia_downed must be a bool"}
		st["hypothermia_downed"] = bool(snap["hypothermia_downed"])
	else:
		st["hypothermia_downed"] = cold >= 99.5

	if snap.has("shiver_cooldown"):
		var r_cd := _read_finite_num(snap, "shiver_cooldown", 0.0, 600.0)
		if not bool(r_cd["ok"]):
			return {"ok": false, "error": String(r_cd["error"])}
		st["shiver_cooldown"] = float(r_cd["value"])

	if snap.has("shiver_count"):
		var sc_v: Variant = snap["shiver_count"]
		if (sc_v is bool) or not (sc_v is int) or int(sc_v) < 0:
			return {"ok": false, "error": "needs.shiver_count must be an int >= 0"}
		st["shiver_count"] = int(sc_v)

	if snap.has("last_bark"):
		if not (snap["last_bark"] is String):
			return {"ok": false, "error": "needs.last_bark must be a String"}
		st["last_bark"] = String(snap["last_bark"])

	_slots[player_slot] = st
	return {"ok": true, "error": ""}


# ---- Deterministic hashing via canonical RealmRng ----

func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var rec := {
		"mode": String(mode),
		"player_slot": player_slot,
		"wetness_c": int(round(float(st["wetness"]) * 100.0)),
		"cold_c": int(round(float(st["cold"]) * 100.0)),
		"stamina_regen_m": int(round(float(st["stamina_regen_mult"]) * 1000.0)),
		"shivering": bool(st["shivering"]),
		"shiver_count": int(st["shiver_count"]),
		"hypothermia_downed": bool(st["hypothermia_downed"]),
	}
	if float(st["heat"]) > 0.0:
		rec["heat_c"] = int(round(float(st["heat"]) * 100.0))
	return RealmRng.hash_variant(rec)


func slot_hash(player_slot: int) -> int:
	var dg := slot_digest(player_slot)
	return RealmRng.hash_string(dg) if dg != "" else 0


func state_digest() -> String:
	var slot_digests := {}
	for s: int in slot_ids():
		slot_digests[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"mode": String(mode), "slots": slot_digests})


func state_hash() -> int:
	return RealmRng.hash_string(state_digest())


## Cloud WE: how the wet (0..100), the air and the wind chill a body through its clothes in the end, 0..100: the same
## terms as tick_slot's own (point for point; a point of chill makes a body two points cold).
static func chill_level(wet: float, air_c: float, wind_chill: float, insulation: float) -> float:
	if air_c >= 22.0:
		return 0.0
	var cool := clampf((22.0 - air_c) / 14.0, 0.0, 1.5)
	var sum := wet / 100.0 * 18.0 * cool + maxf(0.0, 15.0 - air_c) * 1.15 + wind_chill * 4.0 * maxf(cool, 0.25)
	return clampf(2.0 * sum * (1.0 - clampf(insulation, 0.0, 0.70)), 0.0, 100.0)
