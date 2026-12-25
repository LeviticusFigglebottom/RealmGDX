class_name NeedsSim
extends RefCounted
## M4 `wet_cold` survival needs simulation (GAME_PLAN §6 M4, GAPS G-5).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!
## All state is keyed by `player_slot: int`.
##
## Configurable toggle: `mode = &"off" | &"wet_cold"` (mirrors config knob `player.needs`).
## - Wetness rises from swimming, rain, or Tide spells; dries slowly in dry air and rapidly near a hearth/fire.
## - Cold rises from wetness + ambient/biome chill + wind; warms rapidly near a hearth/fire or inn rest.
## - Cold debuff scales stamina_regen_mult (1.0 -> 0.45) and fires deterministic shiver bark hooks.

signal bark_emitted(player_slot: int, kind: StringName, text: String)

const MODE_OFF := &"off"
const MODE_WET_COLD := &"wet_cold"

const SHIVER_BARKS: Array[String] = [
	"B-brrr... soaked to the bone.",
	"Need a hearth before my fingers stiffen.",
	"Cold water chills straight through wool.",
	"Teeth chattering—better find dry firelight.",
]

var mode: StringName = MODE_WET_COLD
var _slots: Dictionary = {}   # player_slot -> Dictionary


func _init(p_mode: StringName = MODE_WET_COLD) -> void:
	set_mode(p_mode)


func set_mode(p_mode: StringName) -> void:
	mode = MODE_OFF if p_mode == MODE_OFF else MODE_WET_COLD
	if mode == MODE_OFF:
		for s: int in _slots:
			_reset_slot(_slots[s])


func ensure_slot(player_slot: int) -> Dictionary:
	if not _slots.has(player_slot):
		var d := {
			player_slot = player_slot,
			wetness = 0.0,
			cold = 0.0,
			body_temp_c = 37.0,
			stamina_regen_mult = 1.0,
			shivering = false,
			hypothermia_downed = false,
			shiver_cooldown = 0.0,
			shiver_count = 0,
			last_bark = "",
		}
		_slots[player_slot] = d
	return _slots[player_slot]


func _reset_slot(st: Dictionary) -> void:
	st.wetness = 0.0
	st.cold = 0.0
	st.body_temp_c = 37.0
	st.stamina_regen_mult = 1.0
	st.shivering = false
	st.hypothermia_downed = false
	st.shiver_cooldown = 0.0
	st.shiver_count = 0
	st.last_bark = ""


func state_of(player_slot: int) -> Dictionary:
	return ensure_slot(player_slot).duplicate(true)


## Deterministic fixed-step update for one player slot.
## `env`: {in_water, submersion, rain, tide_wet, ambient_temp_c, near_hearth, hearth_strength, wind_chill, insulation}
func tick_slot(player_slot: int, dt: float, env: Dictionary = {}) -> Dictionary:
	var st := ensure_slot(player_slot)
	if mode == MODE_OFF:
		_reset_slot(st)
		return st

	var in_water: bool = bool(env.get("in_water", false))
	var submersion: float = clampf(float(env.get("submersion", 1.0 if in_water else 0.0)), 0.0, 1.5)
	var rain: float = clampf(float(env.get("rain", 0.0)), 0.0, 1.0)
	var tide_wet: float = maxf(0.0, float(env.get("tide_wet", 0.0)))
	var ambient_temp_c: float = float(env.get("ambient_temp_c", 12.0))
	var near_hearth: bool = bool(env.get("near_hearth", false))
	var hearth_strength: float = clampf(float(env.get("hearth_strength", 1.0 if near_hearth else 0.0)), 0.0, 2.0)
	var wind_chill: float = maxf(0.0, float(env.get("wind_chill", 0.0)))
	var insulation: float = clampf(float(env.get("insulation", 0.15)), 0.0, 0.70)

	# 1. Wetness evolution.
	var wet: float = float(st.wetness)
	var hearth_active := near_hearth and hearth_strength > 0.01 and not in_water
	if tide_wet > 0.0:
		wet += tide_wet
	if in_water:
		wet += 42.0 * maxf(submersion, 0.35) * dt
	elif rain > 0.01 and not hearth_active:
		wet += 14.0 * rain * dt
	else:
		var dry_rate := (26.0 * hearth_strength) if hearth_active else 2.5
		wet -= dry_rate * dt
	wet = clampf(wet, 0.0, 100.0)
	st.wetness = wet

	# 2. Cold evolution (wetness chills proportional to ambient coolness; hearth warmth requires strength > 0).
	var cold: float = float(st.cold)
	var cool_factor := clampf((22.0 - ambient_temp_c) / 14.0, 0.0, 1.5)
	var wet_chill := (wet / 100.0) * 18.0 * cool_factor
	var amb_chill := maxf(0.0, 15.0 - ambient_temp_c) * 1.15
	var total_chill := (wet_chill + amb_chill + wind_chill * 4.0 * maxf(cool_factor, 0.25)) * (1.0 - insulation)
	if hearth_active:
		var net_warm := 28.0 * hearth_strength - total_chill * 0.35
		cold -= net_warm * dt
	elif ambient_temp_c >= 22.0 and not in_water:
		# Warm air prevents hypothermia and gently warms the body even in warm summer rain.
		cold -= (4.0 + (ambient_temp_c - 22.0) * 0.4) * dt
	elif wet < 8.0 and ambient_temp_c >= 17.0:
		cold -= 5.0 * dt
	else:
		cold += total_chill * dt
	cold = clampf(cold, 0.0, 100.0)
	st.cold = cold

	# 3. Derived physiology, debuff, and deterministic shiver bark hook.
	st.body_temp_c = 37.0 - (cold / 100.0) * 5.0
	st.stamina_regen_mult = clampf(1.0 - (cold / 100.0) * 0.55, 0.45, 1.0)
	st.shivering = cold >= 35.0
	st.hypothermia_downed = cold >= 99.5

	var cd: float = maxf(0.0, float(st.shiver_cooldown) - dt)
	st.shiver_cooldown = cd
	if bool(st.shivering) and cd <= 0.0:
		var idx: int = int(st.shiver_count) % SHIVER_BARKS.size()
		var line := SHIVER_BARKS[idx]
		st.shiver_count = int(st.shiver_count) + 1
		st.shiver_cooldown = 4.0
		st.last_bark = line
		bark_emitted.emit(player_slot, &"shiver", line)
	return st


## Instant warm & dry recovery from resting in a rented inn bed or dry hearth camp.
func warm_and_dry(player_slot: int) -> void:
	var st := ensure_slot(player_slot)
	st.wetness = 0.0
	st.cold = 0.0
	st.body_temp_c = 37.0
	st.stamina_regen_mult = 1.0
	st.shivering = false
	st.hypothermia_downed = false


func slot_hash(player_slot: int) -> int:
	var st := ensure_slot(player_slot)
	return hash([
		String(mode),
		player_slot,
		int(round(float(st.wetness) * 100.0)),
		int(round(float(st.cold) * 100.0)),
		int(round(float(st.stamina_regen_mult) * 1000.0)),
		st.shivering,
		st.shiver_count,
		st.hypothermia_downed,
	])


func state_hash() -> int:
	var keys := _slots.keys()
	keys.sort()
	var h := hash(String(mode))
	for s: int in keys:
		h = hash([h, slot_hash(s)])
	return h
