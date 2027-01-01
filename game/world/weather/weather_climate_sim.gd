class_name WeatherClimateSim
extends RefCounted
## Deterministic fixed-point integer Weather, Wind & 4-Season Climate Engine for REALM: Living World.
##
## Features:
##   - Covers ALL 37 canonical biomes from `data/biomes/_index.json` + `data/biomes/*.json` via `DataRoot`
##     across all 4 seasons (`Spring`, `Summer`, `Autumn`, `Winter`, 90 days/season, 360 days/year).
##   - 9 canonical weather states:
##       `clear`, `overcast`, `fog`, `rain`, `storm`, `snow`, `blizzard`, `sandstorm`, `heatwave`
##     driven by biome climate bands (`temperate`, `boreal_alpine`, `arid_desert`, `wetland_coastal`,
##     `subterranean`) and pure fixed-point integer Markov transition matrices seeded via `RealmRng`.
##   - Strict physical/biome invariants:
##       * Subterranean (`underdeep` / `layer == "underground"`) strictly blocks surface precipitation!
##       * Desert biomes (`desert_dunes`, `oasis`, `redrock_canyon`, `badlands`) emit `sandstorm`/`heatwave`
##         and NEVER `snow`/`blizzard`.
##       * Alpine/cold biomes (`alpine`, `glacier`, `tundra`, `taiga`) emit `snow`/`blizzard` in winter
##         and NEVER `sandstorm`/`heatwave`.
##   - Fixed-point integer 3D wind & microclimate telemetry:
##       `wind_speed_dkts`, `wind_azimuth_deg`, `wind_vec_x_milli`, `wind_vec_y_milli`, `wind_vec_z_milli`,
##       `ambient_temp_dc`, `precipitation_bps`, `visibility_m`, `sheltered_roof_factor`.
##   - Live Cross-Subsystem Bridges:
##       * `apply_to_matter_sim` — live C++ `MatterSim` rain quenching (open-sky vs sheltered roofed fire!)
##         + freezing water + high-wind downwind heat/ember advection.
##       * `apply_to_needs_sim` — per-slot `NeedsSim` (`wet_cold`) exposure with shelter/hearth isolation.
##       * `to_sailing_wind` / `apply_to_sailing_sim` — live `SailingNavalSim` wind heading & knots coupling.
##       * `apply_to_crops_and_dunes` — live `FarmingFishingSim` soil hydration/drying + `PoiRegistry`
##         `migrating_dunes` sandstorm bury progression.
##       * `emit_severe_weather_notices` — per-slot `NoticeFeed` alerts for severe weather.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` and `SaveGame`
##     Format-3 `.rlmsav` envelopes (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-weather-climate/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const MAX_SLOT := 254

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

const WEATHER_STATES: Array[String] = [
	"clear",
	"overcast",
	"fog",
	"rain",
	"storm",
	"snow",
	"blizzard",
	"sandstorm",
	"heatwave",
]

const SEVERE_STATES: Array[String] = [
	"blizzard",
	"storm",
	"sandstorm",
	"heatwave",
]

const BIOME_SPECIAL_STATES: Array[String] = [
	"sandstorm",
	"heatwave",
	"blizzard",
]

const CLIMATE_BANDS: Array[String] = [
	"temperate",
	"boreal_alpine",
	"arid_desert",
	"wetland_coastal",
	"subterranean",
]

const WEATHER_COMMANDS := [
	[&"weather_advance_time", CommandOps.Route.SIM, ["ticks"]],
	[&"weather_set_biome", CommandOps.Route.SIM, ["biome_id"]],
	[&"weather_set_shelter", CommandOps.Route.BUBBLE, ["roof_factor_bps"]],
]

## Pure integer quarter-wave sine table: sin(deg) * 1000 for deg in 0..90 (100% deterministic across CPUs).
const _SIN_MILLI_Q1: Array[int] = [
	0, 17, 35, 52, 70, 87, 105, 122, 139, 156,
	174, 191, 208, 225, 242, 259, 276, 292, 309, 326,
	342, 358, 375, 391, 407, 423, 438, 454, 469, 485,
	500, 515, 530, 545, 559, 574, 588, 602, 616, 629,
	643, 656, 669, 682, 695, 707, 719, 731, 743, 755,
	766, 777, 788, 799, 809, 819, 829, 839, 848, 857,
	866, 875, 883, 891, 899, 906, 914, 921, 927, 934,
	940, 946, 951, 956, 961, 966, 970, 974, 978, 982,
	985, 988, 990, 993, 995, 996, 998, 999, 999, 1000,
	1000,
]

## Markov transition affinity matrix (row = from_state, col = to_state, integer multiplier out of 100).
## Multiplied elementwise with the biome's seasonal target weights (so disallowed states stay strictly 0!).
const _MARKOV_AFFINITY := {
	"clear":     {"clear": 165, "overcast": 110, "fog": 85,  "rain": 55,  "storm": 30,  "snow": 55,  "blizzard": 25,  "sandstorm": 45,  "heatwave": 135},
	"overcast":  {"clear": 95,  "overcast": 150, "fog": 115, "rain": 135, "storm": 95,  "snow": 135, "blizzard": 85,  "sandstorm": 90,  "heatwave": 60},
	"fog":       {"clear": 95,  "overcast": 130, "fog": 165, "rain": 105, "storm": 50,  "snow": 95,  "blizzard": 45,  "sandstorm": 35,  "heatwave": 45},
	"rain":      {"clear": 55,  "overcast": 130, "fog": 105, "rain": 165, "storm": 145, "snow": 90,  "blizzard": 55,  "sandstorm": 20,  "heatwave": 15},
	"storm":     {"clear": 40,  "overcast": 125, "fog": 85,  "rain": 165, "storm": 135, "snow": 80,  "blizzard": 120, "sandstorm": 90,  "heatwave": 20},
	"snow":      {"clear": 60,  "overcast": 125, "fog": 95,  "rain": 45,  "storm": 40,  "snow": 170, "blizzard": 150, "sandstorm": 10,  "heatwave": 5},
	"blizzard":  {"clear": 35,  "overcast": 115, "fog": 90,  "rain": 20,  "storm": 55,  "snow": 175, "blizzard": 140, "sandstorm": 10,  "heatwave": 5},
	"sandstorm": {"clear": 80,  "overcast": 105, "fog": 45,  "rain": 25,  "storm": 80,  "snow": 10,  "blizzard": 10,  "sandstorm": 160, "heatwave": 140},
	"heatwave":  {"clear": 130, "overcast": 70,  "fog": 30,  "rain": 35,  "storm": 95,  "snow": 5,   "blizzard": 5,   "sandstorm": 145, "heatwave": 175},
}

## Base telemetry modifiers per weather state (all fixed-point integers).
const _STATE_TELEMETRY := {
	"clear":     {"temp_dc": 15,  "precip_bps": 0,     "wind_mult_pct": 85,  "vis_m": 800, "cloud_bps": 1800, "hum_delta_bps": -800, "lightning_bps": 0,    "dune_bps": 120,  "vert_milli": 0},
	"overcast":  {"temp_dc": -15, "precip_bps": 0,     "wind_mult_pct": 105, "vis_m": 520, "cloud_bps": 8200, "hum_delta_bps": 600,  "lightning_bps": 400,  "dune_bps": 180,  "vert_milli": 0},
	"fog":       {"temp_dc": -25, "precip_bps": 350,   "wind_mult_pct": 45,  "vis_m": 72,  "cloud_bps": 7600, "hum_delta_bps": 2200, "lightning_bps": 0,    "dune_bps": 60,   "vert_milli": -40},
	"rain":      {"temp_dc": -35, "precip_bps": 6200,  "wind_mult_pct": 130, "vis_m": 220, "cloud_bps": 9200, "hum_delta_bps": 2800, "lightning_bps": 1400, "dune_bps": 0,    "vert_milli": -180},
	"storm":     {"temp_dc": -50, "precip_bps": 9400,  "wind_mult_pct": 225, "vis_m": 105, "cloud_bps": 10000,"hum_delta_bps": 3400, "lightning_bps": 8200, "dune_bps": 0,    "vert_milli": -420},
	"snow":      {"temp_dc": -65, "precip_bps": 5400,  "wind_mult_pct": 115, "vis_m": 160, "cloud_bps": 8800, "hum_delta_bps": 1200, "lightning_bps": 100,  "dune_bps": 0,    "vert_milli": -140},
	"blizzard":  {"temp_dc": -125,"precip_bps": 9600,  "wind_mult_pct": 265, "vis_m": 24,  "cloud_bps": 10000,"hum_delta_bps": 1500, "lightning_bps": 600,  "dune_bps": 0,    "vert_milli": -380},
	"sandstorm": {"temp_dc": 45,  "precip_bps": 0,     "wind_mult_pct": 255, "vis_m": 16,  "cloud_bps": 6800, "hum_delta_bps": -1800,"lightning_bps": 1600, "dune_bps": 2200, "vert_milli": 220},
	"heatwave":  {"temp_dc": 105, "precip_bps": 0,     "wind_mult_pct": 75,  "vis_m": 580, "cloud_bps": 800,  "hum_delta_bps": -2600,"lightning_bps": 400,  "dune_bps": 320,  "vert_milli": 260},
}

const SLEET_LABEL := "Sleet"
const _STATE_DISPLAY_LABELS := {
	"clear": "Clear",
	"overcast": "Overcast",
	"fog": "Fog",
	"rain": "Rain",
	"storm": "Storm",
	"snow": "Snow",
	"blizzard": "Blizzard",
	"sandstorm": "Sandstorm",
	"heatwave": "Heatwave",
}

const _DESERT_BIOMES: Array[String] = ["desert_dunes", "oasis", "redrock_canyon", "badlands"]
const _COLD_BIOMES: Array[String] = ["alpine", "glacier", "tundra", "taiga"]
const _TROPICAL_BIOMES: Array[String] = ["mangrove", "jungle"]
const _VOLCANIC_BIOMES: Array[String] = ["ashlands", "obsidian_fields"]

# ---- Authoritative fixed-point simulation state (losslessly serialized via export_state_dict!) ----
var world_seed: int = 1
var climate_epoch_id: int = 0
var current_tick: int = 0
var day: int = 0
var hour: int = 12
var minute: int = 0
var season_index: int = 0
var season: String = "Spring"
var biome_id: String = "temperate_meadow"
var climate_band: String = "temperate"
var surface_precipitation_blocked: bool = false

var weather_state: String = "clear"
var prev_weather_state: String = "clear"
var weather_duration_ticks: int = 0
var transition_count: int = 0

var wind_speed_dkts: int = 80         # deci-knots (80 = 8.0 knots)
var wind_azimuth_deg: int = 240       # 0..359 meteorological "wind FROM" azimuth (0=N, 90=E, 180=S, 270=W)
var wind_vec_x_milli: int = 0         # 3D downwind vector X in milli-m/s
var wind_vec_y_milli: int = 0         # 3D vertical draft Y in milli-m/s
var wind_vec_z_milli: int = 0         # 3D downwind vector Z in milli-m/s
var ambient_temp_dc: int = 160        # deci-°C (160 = 16.0°C)
var precipitation_bps: int = 0        # 0..10000 basis points
var visibility_m: int = 800           # 12..800 meters
var sheltered_roof_factor: int = 0    # 0..10000 basis points (0=open sky, 10000=full roof/underground)
var cloud_coverage_bps: int = 2000    # 0..10000 basis points
var humidity_bps: int = 5500          # 0..10000 basis points
var lightning_risk_bps: int = 0       # 0..10000 basis points
var dune_drift_rate_bps: int = 0      # 0..10000 basis points

var last_event_id: int = 0
var slot_shelter_bps: Dictionary = {}   # str(slot) -> int roof_factor_bps (multiplayer slot-scoped!)
var dune_bury_bps: Dictionary = {}      # str(poi_instance_id) -> int (0..10000)
var weather_history: Array[Dictionary] = []

# What the weather has left on the ground (cloud WE; read through WeatherActs). Integer, stepped at every full hour of
# the sim's own ticks, so a night slept away leaves the same mud as one watched. Saved only when not 0.
var ground_soak_bps: int = 0            # 0..10000 standing wet: mud on an unpaved way
var ground_snow_bps: int = 0            # 0..10000 lying snow
var ground_ice_bps: int = 0             # 0..10000 ice on still water
var ground_pass_bps: int = 0            # 0..10000 snow up on the passes: this same front, taken colder by the height
var ground_river_bps: int = 0           # 0..10000 how high the rivers run (one level for the whole country: they pass through its lands)
# Each land keeps its own ground (weather in the open country, docs/cloud/we/country.md):
var land_id: String = ""                # the surface biome the ground above belongs to ("" = the biome of the sim)
var land_grounds: Dictionary = {}       # land -> [soak, snow, ice, pass, tick] as he left it
var land_turn_tick: int = 0             # when the land he came into brings its own weather (0: it is here)
var dry_spell: bool = false              # the history has a drought on this country (Chronicle): hardly a shower till it ends
var dry_since: int = 0                  # the tick it was first felt here
var sky_days: Dictionary = {}            # day -> [land, hours of rain, hours of snow]: what fell where he was, the last weeks (the fields)
var knob_consequences: float = 1.0      # weather.consequences: how hard the weather acts (0 = it is only seen)

var _biome_catalog: Dictionary = {}     # biome_id -> parsed immutable profile Dictionary
var _biome_order: Array[String] = []
var _manual_override_active: bool = false

# Live runtime config knobs (100% backward compatible at defaults!)
var season_days: int = DAYS_PER_SEASON   # time.days_per_season (cloud PR): the year's 360 days turn through the four seasons
var knob_variability: float = 1.0
var knob_severity: float = 1.0
var knob_biome_specials: bool = true
var knob_seasons: bool = true
var knob_start_season: String = "random"
var knob_quirk_intensity: float = 1.0
var knob_dynamic_overlays: bool = false
var systems_weather_enabled: bool = true
var _locked_season_index: int = 0
var _season_offset: int = 0
var dynamic_overlays: Dictionary = {}   # overlay_id -> {id, kind, biome_id, mode, radius_m, severity_bps, age_days, healed, spread_events, heal_events}


func _init(p_world_seed: int = 1, p_biome_id: String = "temperate_meadow", p_tick: int = 720, auto_load: bool = true) -> void:
	world_seed = p_world_seed
	climate_epoch_id = _derive_epoch_id(p_world_seed)
	last_event_id = (1 << 57) | (RealmRng.draw_u64(p_world_seed, 1, RealmRng.STREAM_TRV_WEATHER, 0, 0) & 0x01FFFFFFFFFFFFFF)
	ensure_commands_registered()
	if auto_load:
		load_all_biomes()
	current_tick = maxi(0, p_tick)
	_sync_calendar_from_tick()
	set_biome(p_biome_id, true)


static func ensure_commands_registered() -> void:
	for row: Array in WEATHER_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_WG_CLIMATE, 1, 0)
	# Positive 64-bit integer with bit 58 set (> 2^53) so every save round-trip genuinely exercises $i64!
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


static func is_valid_slot(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func sin_milli(deg: int) -> int:
	var a := posmod(deg, 360)
	if a <= 90:
		return _SIN_MILLI_Q1[a]
	if a <= 180:
		return _SIN_MILLI_Q1[180 - a]
	if a <= 270:
		return -_SIN_MILLI_Q1[a - 180]
	return -_SIN_MILLI_Q1[360 - a]


static func cos_milli(deg: int) -> int:
	return sin_milli(deg + 90)


static func normalize_season_index(s: Variant) -> int:
	if (s is int) and not (s is bool):
		return posmod(int(s), 4)
	var low := String(s).strip_edges().to_lower()
	match low:
		"spring": return 0
		"summer": return 1
		"autumn", "fall": return 2
		"winter": return 3
		_: return 0


static func season_name_for_day(day_idx: int, days_per: int = DAYS_PER_SEASON) -> String:
	var d_year := posmod(day_idx, DAYS_PER_YEAR)
	var s_idx := (d_year / maxi(1, days_per)) % 4
	return SEASONS[s_idx]


@warning_ignore("integer_division")
func _sync_calendar_from_tick() -> void:
	day = current_tick / TICKS_PER_DAY
	var mod_day := posmod(current_tick, TICKS_PER_DAY)
	hour = mod_day / TICKS_PER_HOUR
	minute = posmod(mod_day, TICKS_PER_HOUR)
	if knob_seasons:
		var day_of_year := posmod(day, DAYS_PER_YEAR)
		var base_season := (day_of_year / season_days) % 4
		season_index = posmod(base_season + _season_offset, 4)
		season = SEASONS[season_index]
	else:
		season_index = clampi(_locked_season_index, 0, 3)
		season = SEASONS[season_index]


## Lane N: the journey begins on day `p_tick`: the season he chose is the season of that day. The knob alone is counted from
## the day the sim was made on (day 0), so a journey begun in the realm's year five stood two seasons off his choice.
func begin_at(p_tick: int) -> void:
	if knob_start_season == "random":
		return
	@warning_ignore("integer_division")
	var base_s := clampi(posmod(maxi(0, p_tick) / TICKS_PER_DAY, DAYS_PER_YEAR) / DAYS_PER_SEASON, 0, 3)
	_season_offset = posmod(normalize_season_index(knob_start_season) - base_s, 4)
	_sync_calendar_from_tick()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	var season_changed := false
	var quirk_changed := false
	if overrides.has("weather.variability"):
		var raw_v: Variant = overrides["weather.variability"]
		if (raw_v is float or raw_v is int) and not (raw_v is bool) and is_finite(float(raw_v)):
			knob_variability = clampf(float(raw_v), 0.0, 2.0)
	if overrides.has("time.days_per_season"):
		var raw_ds: Variant = overrides["time.days_per_season"]
		if (raw_ds is float or raw_ds is int) and is_finite(float(raw_ds)) and int(raw_ds) >= 30 and DAYS_PER_YEAR % int(raw_ds) == 0 and int(raw_ds) != season_days:
			season_days = int(raw_ds)
			season_changed = true
	if overrides.has("weather.severity"):
		var raw_s: Variant = overrides["weather.severity"]
		if (raw_s is float or raw_s is int) and not (raw_s is bool) and is_finite(float(raw_s)):
			knob_severity = clampf(float(raw_s), 0.0, 2.0)
	if overrides.has("weather.consequences"):
		var raw_c: Variant = overrides["weather.consequences"]
		if (raw_c is float or raw_c is int) and not (raw_c is bool) and is_finite(float(raw_c)):
			knob_consequences = clampf(float(raw_c), 0.0, 2.0)
	if overrides.has("weather.biome_specials"):
		knob_biome_specials = bool(overrides["weather.biome_specials"])
	if overrides.has("biomes.quirk_intensity"):
		var raw_qi: Variant = overrides["biomes.quirk_intensity"]
		if (raw_qi is float or raw_qi is int) and not (raw_qi is bool) and is_finite(float(raw_qi)):
			var next_qi := clampf(float(raw_qi), 0.0, 2.0)
			if not is_equal_approx(next_qi, knob_quirk_intensity):
				knob_quirk_intensity = next_qi
				quirk_changed = true
	if overrides.has("biomes.dynamic_overlays"):
		knob_dynamic_overlays = bool(overrides["biomes.dynamic_overlays"])
	if overrides.has("time.start_season"):
		var raw_ss := String(overrides["time.start_season"]).strip_edges().to_lower()
		if raw_ss == "random":
			knob_start_season = "random"
			if _season_offset != 0:
				_season_offset = 0
				season_changed = true
		elif raw_ss in ["spring", "summer", "autumn", "winter"]:
			knob_start_season = raw_ss
			var target_idx := normalize_season_index(raw_ss)
			@warning_ignore("integer_division")
			var base_s := (posmod(day, DAYS_PER_YEAR) / season_days) % 4
			var next_offset := posmod(target_idx - base_s, 4)
			if next_offset != _season_offset or season_index != target_idx:
				_season_offset = next_offset
				_locked_season_index = target_idx
				season_changed = true
			_sync_calendar_from_tick()
	if overrides.has("weather.seasons"):
		var next_seasons := bool(overrides["weather.seasons"])
		if knob_seasons and not next_seasons:
			_locked_season_index = season_index
		knob_seasons = next_seasons
		_sync_calendar_from_tick()
	if overrides.has("systems.weather"):
		systems_weather_enabled = bool(overrides["systems.weather"])
		if not systems_weather_enabled:
			weather_state = "clear"
			prev_weather_state = "clear"
			weather_duration_ticks = 0
			_recompute_microclimate(transition_count)
	if season_changed:
		_sync_calendar_from_tick()
		if systems_weather_enabled:
			var prof := get_biome_seasonal_profile(biome_id, season_index)
			var weights: Dictionary = prof["state_weights_bps"]
			if int(weights.get(weather_state, 0)) <= 0:
				weather_state = _pick_state_from_weights(weights, day, hour, transition_count)
				prev_weather_state = weather_state
				weather_duration_ticks = 0
		_recompute_microclimate(transition_count)
	elif quirk_changed:
		_recompute_microclimate(transition_count)


## Scales a numeric biome quirk parameter toward `neutral_value` under `biomes.quirk_intensity`
## (`0.0` = neutral / quirks off, `1.0` = canonical default, `2.0` = doubled anomaly).
func scale_biome_quirk_param(base_value: float, neutral_value: float = 1.0) -> float:
	if is_equal_approx(knob_quirk_intensity, 1.0):
		return base_value
	return neutral_value + (base_value - neutral_value) * knob_quirk_intensity


@warning_ignore("integer_division")
func _canonical_biome_quirk_delta(bid: String, s_idx: int) -> Dictionary:
	var meta := get_biome_meta(bid)
	var band := String(meta["climate_band"])
	var is_sub := bool(meta["surface_precipitation_blocked"])
	var is_desert := bool(meta["is_desert"])
	var is_cold := bool(meta["is_cold_biome"])
	var is_tropical := bool(meta["is_tropical"])
	var is_volcanic := bool(meta["is_volcanic"])
	var bid_s := String(meta["id"])

	var temp_dc := 10
	var precip_bps := 250
	var wind_dkts := 10
	var hazard_bps := 500
	var dune_bps := 0

	if is_sub:
		temp_dc = -10
		precip_bps = 0
		wind_dkts = 0
		hazard_bps = 800
	elif is_desert:
		temp_dc = 45 if s_idx == 1 else (30 if s_idx != 3 else 15)
		precip_bps = 0
		wind_dkts = 28
		hazard_bps = 1800
		dune_bps = 650
	elif is_volcanic:
		temp_dc = 38
		precip_bps = 0
		wind_dkts = 22
		hazard_bps = 2100
		dune_bps = 240
	elif is_cold or band == "boreal_alpine":
		temp_dc = -45 if s_idx == 3 else -30
		precip_bps = 650
		wind_dkts = 32
		hazard_bps = 2000
	elif is_tropical:
		temp_dc = 24
		precip_bps = 950
		wind_dkts = 18
		hazard_bps = 1350
	elif band == "wetland_coastal":
		temp_dc = -12
		precip_bps = 750
		wind_dkts = 20
		hazard_bps = 1200
	elif bid_s in ["blighted_land", "warscar", "witchwood", "necropolis_plain"]:
		temp_dc = -18
		precip_bps = 350
		wind_dkts = 16
		hazard_bps = 1700

	return {
		"biome_id": bid_s,
		"climate_band": band,
		"season_index": s_idx,
		"temp_dc": temp_dc,
		"precip_bps": precip_bps,
		"wind_dkts": wind_dkts,
		"hazard_bps": hazard_bps,
		"dune_bps": dune_bps,
	}


## Computes effective biome quirk anomaly deltas scaled by `biomes.quirk_intensity` (`[0.0, 2.0]`).
## At `0.0`: all anomaly deltas become `0`; at `1.0`: canonical default; at `2.0`: doubled severity.
@warning_ignore("integer_division")
func effective_biome_quirk_delta(bid: String = "", season_v: Variant = null) -> Dictionary:
	var target_bid := bid if bid != "" else biome_id
	var s_idx := season_index if season_v == null else normalize_season_index(season_v)
	var base := _canonical_biome_quirk_delta(target_bid, s_idx)
	var scale_pct := clampi(int(round(knob_quirk_intensity * 100.0)), 0, 200)
	var t_dc := 0 if scale_pct == 0 else (int(base["temp_dc"]) * scale_pct) / 100
	var p_bps := 0 if scale_pct == 0 else (int(base["precip_bps"]) * scale_pct) / 100
	var w_dkts := 0 if scale_pct == 0 else (int(base["wind_dkts"]) * scale_pct) / 100
	var h_bps := 0 if scale_pct == 0 else (int(base["hazard_bps"]) * scale_pct) / 100
	var d_bps := 0 if scale_pct == 0 else (int(base["dune_bps"]) * scale_pct) / 100
	return {
		"biome_id": String(base["biome_id"]),
		"climate_band": String(base["climate_band"]),
		"season_index": s_idx,
		"quirk_intensity": knob_quirk_intensity,
		"temp_dc": t_dc,
		"precip_bps": p_bps,
		"wind_dkts": w_dkts,
		"hazard_bps": h_bps,
		"dune_bps": d_bps,
		"shift_temp_dc": t_dc - int(base["temp_dc"]),
		"shift_precip_bps": p_bps - int(base["precip_bps"]),
		"shift_wind_dkts": w_dkts - int(base["wind_dkts"]),
		"shift_hazard_bps": h_bps - int(base["hazard_bps"]),
		"shift_dune_bps": d_bps - int(base["dune_bps"]),
	}


## Registers a biome overlay (`blight`, `warscar`, `frost_creep`, etc.) tracked across climate days.
## Overlays remain strictly static unless `biomes.dynamic_overlays` is enabled (`true`).
func register_biome_overlay(
	overlay_id: String,
	kind: String,
	host_biome_id: String = "",
	radius_m: int = 300,
	severity_bps: int = 4000
) -> Dictionary:
	var oid := overlay_id.strip_edges()
	if oid == "":
		return {"ok": false, "error": "empty_overlay_id"}
	var k := kind.strip_edges().to_lower()
	if k == "":
		k = "blight"
	var mode := "spread"
	if k == "warscar":
		mode = "heal"
	elif k == "frost_creep":
		mode = "seasonal"
	var rec := {
		"id": oid,
		"kind": k,
		"biome_id": host_biome_id.strip_edges().to_lower() if host_biome_id.strip_edges() != "" else biome_id,
		"mode": mode,
		"radius_m": clampi(radius_m, 0, 3000),
		"severity_bps": clampi(severity_bps, 0, BPS_SCALE),
		"age_days": 0,
		"healed": radius_m <= 0 and severity_bps <= 0,
		"spread_events": 0,
		"heal_events": 0,
	}
	dynamic_overlays[oid] = rec
	return {"ok": true, "overlay": rec.duplicate(true)}


func get_biome_overlays() -> Dictionary:
	return dynamic_overlays.duplicate(true)


## Advances active biome overlays deterministically by `days_elapsed` days when `biomes.dynamic_overlays`
## is `true`. At default `false`, overlays remain 100% static (zero spread/heal drift, zero RNG draws).
@warning_ignore("integer_division")
func step_dynamic_overlays(days_elapsed: int = 1) -> Dictionary:
	var n_days := maxi(0, days_elapsed)
	if (not knob_dynamic_overlays) or n_days <= 0 or dynamic_overlays.is_empty():
		return {
			"ok": true,
			"dynamic_enabled": knob_dynamic_overlays,
			"changed": false,
			"overlays_updated": 0,
			"spread_m": 0,
			"healed_m": 0,
			"active_count": dynamic_overlays.size(),
		}
	var keys: Array[String] = []
	for k in dynamic_overlays.keys():
		keys.append(String(k))
	keys.sort()
	var updated := 0
	var total_spread_m := 0
	var total_healed_m := 0
	var intensity_pct := clampi(int(round(maxf(0.25, knob_quirk_intensity) * 100.0)), 25, 200)
	for oid: String in keys:
		var ov: Dictionary = dynamic_overlays[oid]
		if bool(ov.get("healed", false)):
			continue
		var mode := String(ov.get("mode", "spread"))
		var cur_r := int(ov.get("radius_m", 300))
		var cur_sev := int(ov.get("severity_bps", 4000))
		var h_id := RealmRng.hash_string("overlay:" + oid)
		var roll_m := RealmRng.draw_int_range(world_seed, h_id, RealmRng.STREAM_WG_CLIMATE, day, int(ov.get("age_days", 0)) + 1, 2, 6)
		var step_m := maxi(1, (roll_m * n_days * intensity_pct) / 100)
		var step_sev := maxi(10, (35 * n_days * intensity_pct) / 100)
		var do_spread := (mode == "spread")
		if mode == "seasonal":
			do_spread = (season_index == 3 or ambient_temp_dc <= 0)
		if do_spread:
			var next_r := clampi(cur_r + step_m, 0, 3000)
			var next_sev := clampi(cur_sev + step_sev, 0, BPS_SCALE)
			ov["radius_m"] = next_r
			ov["severity_bps"] = next_sev
			ov["spread_events"] = int(ov.get("spread_events", 0)) + 1
			total_spread_m += next_r - cur_r
		else:
			var next_r := clampi(cur_r - step_m, 0, 3000)
			var next_sev := clampi(cur_sev - step_sev, 0, BPS_SCALE)
			ov["radius_m"] = next_r
			ov["severity_bps"] = next_sev
			ov["heal_events"] = int(ov.get("heal_events", 0)) + 1
			total_healed_m += cur_r - next_r
			if next_r == 0 and next_sev == 0:
				ov["healed"] = true
		ov["age_days"] = int(ov.get("age_days", 0)) + n_days
		updated += 1
	return {
		"ok": true,
		"dynamic_enabled": true,
		"changed": updated > 0,
		"overlays_updated": updated,
		"spread_m": total_spread_m,
		"healed_m": total_healed_m,
		"active_count": dynamic_overlays.size(),
	}


# ==============================================================================
# CANONICAL 37-BIOME CLIMATE CATALOG LOADER (DataRoot + data/biomes/*.json)
# ==============================================================================

func load_all_biomes() -> Dictionary:
	_biome_catalog.clear()
	_biome_order.clear()
	var idx_raw: Variant = DataRoot.load_json("biomes/_index.json")
	if not (idx_raw is Dictionary):
		return {"ok": false, "error": "missing_biome_index", "count": 0}
	var entries: Variant = (idx_raw as Dictionary).get("biomes", [])
	if not (entries is Array):
		return {"ok": false, "error": "invalid_biome_index", "count": 0}

	for item_v: Variant in (entries as Array):
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v
		var bid := String(entry.get("id", "")).strip_edges().to_lower()
		if bid == "":
			continue
		var raw_b: Variant = DataRoot.load_json("biomes/%s.json" % bid)
		var bdict: Dictionary = raw_b if (raw_b is Dictionary) else {}
		var prof := _parse_biome_climate(bid, entry, bdict)
		_biome_catalog[bid] = prof
		_biome_order.append(bid)

	return {"ok": true, "count": _biome_order.size(), "biomes": _biome_order.duplicate()}


func biome_ids() -> Array[String]:
	return _biome_order.duplicate()


func has_biome(bid: String) -> bool:
	return _biome_catalog.has(bid.strip_edges().to_lower())


func get_biome_meta(bid: String) -> Dictionary:
	var key := bid.strip_edges().to_lower()
	if _biome_catalog.has(key):
		return (_biome_catalog[key] as Dictionary).duplicate(true)
	if key != "":                          # a land the Chronicle's registry does not list (DataRoot._with_country): Belorgard may wear one
		for e: Variant in DataRoot.country_registry().get("add", []):
			if e is Dictionary and String((e as Dictionary).get("id", "")) == key:
				var own: Variant = DataRoot.load_json("biomes/%s.json" % key)
				if own is Dictionary:
					_biome_catalog[key] = _parse_biome_climate(key, e, own)
					return (_biome_catalog[key] as Dictionary).duplicate(true)
	if _biome_catalog.has("temperate_meadow"):
		return (_biome_catalog["temperate_meadow"] as Dictionary).duplicate(true)
	return _parse_biome_climate(key if key != "" else "temperate_meadow", {}, {})


static func _safe_num_dc(v: Variant, fallback_dc: int) -> int:
	if (v is bool) or not (v is int or v is float):
		return fallback_dc
	var fv := float(v)
	return int(round(fv * 10.0)) if is_finite(fv) else fallback_dc


static func _safe_num_bps(v: Variant, fallback_bps: int, lo: int = 0, hi: int = 10000) -> int:
	if (v is bool) or not (v is int or v is float):
		return fallback_bps
	var fv := float(v)
	if not is_finite(fv):
		return fallback_bps
	return clampi(int(round(fv * 10000.0)), lo, hi)


static func _safe_num_pct(v: Variant, fallback_pct: int, lo: int = 0, hi: int = 400) -> int:
	if (v is bool) or not (v is int or v is float):
		return fallback_pct
	var fv := float(v)
	if not is_finite(fv):
		return fallback_pct
	return clampi(int(round(fv * 100.0)), lo, hi)


static func _parse_biome_climate(bid: String, idx_entry: Dictionary, raw: Dictionary) -> Dictionary:
	var family := String(raw.get("family", idx_entry.get("family", "temperate"))).strip_edges().to_lower()
	var layer := String(idx_entry.get("layer", "underground" if family == "subterranean" else "surface")).strip_edges().to_lower()
	var display_name := String(raw.get("name", idx_entry.get("name", bid.capitalize())))

	var placement: Dictionary = raw.get("placement", {}) if raw.get("placement") is Dictionary else {}
	var temp_range: Array = placement.get("temperature_c", [5, 18]) if placement.get("temperature_c") is Array else [5, 18]
	var rain_range: Array = placement.get("rainfall", [0.3, 0.7]) if placement.get("rainfall") is Array else [0.3, 0.7]
	var elev_range: Array = placement.get("elevation_m", [0, 300]) if placement.get("elevation_m") is Array else [0, 300]

	var t_lo_dc := _safe_num_dc(temp_range[0] if temp_range.size() >= 1 else 5, 50)
	var t_hi_dc := _safe_num_dc(temp_range[1] if temp_range.size() >= 2 else 18, 180)
	var t_mid_dc := (t_lo_dc + t_hi_dc) / 2
	var r_lo_bps := _safe_num_bps(rain_range[0] if rain_range.size() >= 1 else 0.3, 3000)
	var r_hi_bps := _safe_num_bps(rain_range[1] if rain_range.size() >= 2 else 0.7, 7000)
	var elev_mid_m := (int(elev_range[0]) + int(elev_range[1])) / 2 if elev_range.size() >= 2 else 100

	var matter: Dictionary = raw.get("matter", {}) if raw.get("matter") is Dictionary else {}
	var amb_raw: Variant = matter.get("ambient_c", {})
	var day_dc := t_mid_dc + 40
	var night_dc := t_mid_dc - 40
	var swing_dc := 90
	if amb_raw is Dictionary:
		var amb: Dictionary = amb_raw
		day_dc = _safe_num_dc(amb.get("day", float(day_dc) / 10.0), day_dc)
		night_dc = _safe_num_dc(amb.get("night", float(night_dc) / 10.0), night_dc)
		swing_dc = _safe_num_dc(amb.get("season_swing", 9.0), 90)
	var humidity_bps_base := _safe_num_bps(matter.get("humidity", 0.55), 5500, 500, 10000)

	var water: Dictionary = raw.get("water", {}) if raw.get("water") is Dictionary else {}
	var freezes_in_winter := bool(water.get("freezes_in_winter", false))

	var wth: Dictionary = raw.get("weather", {}) if raw.get("weather") is Dictionary else {}
	var fronts_raw: Dictionary = wth.get("fronts", {}) if wth.get("fronts") is Dictionary else {}
	var fog_bps := _safe_num_bps(wth.get("fog", 0.2), 2000, 0, 10000)
	var wind_mult_pct := _safe_num_pct(wth.get("wind_mult", 1.0), 100, 0, 300)
	var season_amp_pct := _safe_num_pct(wth.get("season_amplitude", 1.0), 100, 20, 250)
	var light_tint := String(wth.get("light_tint", "#fff2d8"))
	var sky_tint := String(wth.get("sky_tint", "#9cc8ee"))
	if not Color.html_is_valid(light_tint):
		light_tint = "#fff2d8"
	if not Color.html_is_valid(sky_tint):
		sky_tint = "#9cc8ee"

	var specials_ids: Array[String] = []
	var specials_raw: Variant = wth.get("specials", [])
	if specials_raw is Array:
		for sp_v: Variant in (specials_raw as Array):
			if sp_v is Dictionary and (sp_v as Dictionary).has("id"):
				specials_ids.append(String((sp_v as Dictionary)["id"]).strip_edges().to_lower())

	var is_sub := (layer == "underground" or family == "subterranean")
	var band := "temperate"
	if is_sub:
		band = "subterranean"
	elif family == "cold" or bid in _COLD_BIOMES or (family == "highland" and bid in ["pine_upland", "highland_moor"]):
		band = "boreal_alpine"
	elif family in ["arid", "hot", "volcanic"]:
		band = "arid_desert"
	elif family in ["wetland", "coastal", "tropical"]:
		band = "wetland_coastal"
	else:
		band = "temperate"

	var f_clear := _safe_num_pct(fronts_raw.get("clear", 3.0), 300, 0, 1500)
	var f_cloudy := _safe_num_pct(fronts_raw.get("cloudy", 3.0), 300, 0, 1500)
	var f_drizzle := _safe_num_pct(fronts_raw.get("drizzle", 1.5), 150, 0, 1500)
	var f_rain := _safe_num_pct(fronts_raw.get("rain", 1.5), 150, 0, 1500)
	var f_downpour := _safe_num_pct(fronts_raw.get("downpour", 0.5), 50, 0, 1500)
	var f_storm := _safe_num_pct(fronts_raw.get("storm", 0.5), 50, 0, 1500)

	return {
		"id": bid,
		"name": display_name,
		"family": family,
		"layer": layer,
		"climate_band": band,
		"surface_precipitation_blocked": is_sub,
		"is_desert": bid in _DESERT_BIOMES,
		"is_cold_biome": (family == "cold" or bid in _COLD_BIOMES),
		"is_tropical": (family == "tropical" or bid in _TROPICAL_BIOMES),
		"is_volcanic": (family == "volcanic" or bid in _VOLCANIC_BIOMES),
		"day_temp_dc": day_dc,
		"night_temp_dc": night_dc,
		"season_swing_dc": swing_dc,
		"season_amp_pct": season_amp_pct,
		"humidity_bps": humidity_bps_base,
		"rain_lo_bps": r_lo_bps,
		"rain_hi_bps": r_hi_bps,
		"elev_mid_m": elev_mid_m,
		"freezes_in_winter": freezes_in_winter,
		"fog_bps": fog_bps,
		"wind_mult_pct": wind_mult_pct,
		"light_tint": light_tint,
		"sky_tint": sky_tint,
		"specials": specials_ids,
		"fronts": {
			"clear": f_clear,
			"cloudy": f_cloudy,
			"drizzle": f_drizzle,
			"rain": f_rain,
			"downpour": f_downpour,
			"storm": f_storm,
		},
	}


# ==============================================================================
# SEASONAL PROFILES & FIXED-POINT MARKOV TRANSITION MATRICES
# ==============================================================================

## Computes the deterministic fixed-point seasonal climate profile for `(bid, season_v)`.
## All state weights are non-negative integers summing to exactly `10000` (`BPS_SCALE`).
@warning_ignore("integer_division")
func get_biome_seasonal_profile(bid: String, season_v: Variant) -> Dictionary:
	var meta := get_biome_meta(bid)
	var s_idx := normalize_season_index(season_v)
	var s_name := SEASONS[s_idx]
	var band := String(meta["climate_band"])
	var is_sub := bool(meta["surface_precipitation_blocked"])

	# Seasonal temperature swing in deci-°C: Spring=0, Summer=+swing, Autumn=-swing/4, Winter=-swing*5/4
	var swing_eff := (int(meta["season_swing_dc"]) * int(meta["season_amp_pct"])) / 100
	if is_sub:
		swing_eff = mini(swing_eff, 10)
	var s_temp_offset_dc := 0
	match s_idx:
		0: s_temp_offset_dc = 0
		1: s_temp_offset_dc = swing_eff
		2: s_temp_offset_dc = -(swing_eff / 4)
		3: s_temp_offset_dc = -((swing_eff * 5) / 4)

	var mean_day_dc := int(meta["day_temp_dc"]) + s_temp_offset_dc
	var mean_night_dc := int(meta["night_temp_dc"]) + s_temp_offset_dc
	var mean_temp_dc := (mean_day_dc + mean_night_dc) / 2

	var raw_w := {}
	for st: String in WEATHER_STATES:
		raw_w[st] = 0

	if is_sub:
		# Subterranean / Underdeep strictly blocks ALL surface precipitation and solar extremes!
		var fog_w := clampi(1200 + int(meta["fog_bps"]) / 2, 1200, 3500)
		raw_w["clear"] = BPS_SCALE - fog_w
		raw_w["fog"] = fog_w
	else:
		var fr: Dictionary = meta["fronts"]
		var w_clear := maxi(40, int(fr["clear"]) * 3)
		var w_overcast := maxi(40, int(fr["cloudy"]) * 3)
		var w_fog := maxi(0, (int(meta["fog_bps"]) * 18) / 100)
		var w_wet := int(fr["drizzle"]) * 2 + int(fr["rain"]) * 3 + int(fr["downpour"]) * 3
		var w_storm := maxi(20, int(fr["storm"]) * 3 + int(fr["downpour"]))
		var w_snow := 0
		var w_blizzard := 0
		var w_sandstorm := 0
		var w_heatwave := 0

		var is_desert := bool(meta["is_desert"])
		var is_cold := bool(meta["is_cold_biome"])
		var is_tropical := bool(meta["is_tropical"])
		var is_volcanic := bool(meta["is_volcanic"])
		var freezes := bool(meta["freezes_in_winter"])
		var specials: Array = meta["specials"]
		var bid_s := String(meta["id"])

		# Seasonal shaping
		match s_idx:
			0: # Spring: showers, mild fog, thaw
				w_wet = (w_wet * 125) / 100
				w_fog = (w_fog * 115) / 100
			1: # Summer: clear skies, heatwaves in hot/arid/temperate, convective storms
				w_clear = (w_clear * 130) / 100
				w_storm = (w_storm * 125) / 100
				w_fog = (w_fog * 70) / 100
			2: # Autumn: golden fog, overcast, steady rains
				w_fog = (w_fog * 165) / 100
				w_overcast = (w_overcast * 120) / 100
				w_wet = (w_wet * 110) / 100
			3: # Winter: snow/blizzard in freezing & boreal/alpine biomes; damp gales in mild coastal
				w_clear = (w_clear * 80) / 100
				w_overcast = (w_overcast * 115) / 100

		# Biome climate band rules
		if is_desert or bid_s == "savanna" or bid_s == "steppe" or is_volcanic:
			# Arid / Desert / Hot / Volcanic band
			if is_desert:
				w_sandstorm = 220 if s_idx == 1 else (180 if s_idx == 0 or s_idx == 2 else 110)
				if knob_biome_specials and ("sandstorm" in specials or "dust_devil" in specials):
					w_sandstorm = (w_sandstorm * 145) / 100
				w_heatwave = 320 if s_idx == 1 else (160 if s_idx == 0 or s_idx == 2 else 60)
				if knob_biome_specials and ("heat_shimmer" in specials):
					w_heatwave = (w_heatwave * 135) / 100
				w_fog = 0
				w_wet = mini(w_wet, 45)
				w_storm = mini(w_storm, 85)
				w_snow = 0
				w_blizzard = 0
			elif bid_s == "savanna":
				w_heatwave = 260 if s_idx == 1 else (130 if s_idx == 0 else 70)
				w_sandstorm = 75 if s_idx == 1 or s_idx == 2 else 30
				w_snow = 0
				w_blizzard = 0
			elif bid_s == "steppe":
				w_sandstorm = 135 if s_idx != 3 else 45
				w_heatwave = 160 if s_idx == 1 else 25
				if s_idx == 3:
					w_snow = 160
					w_wet = 25
			else:
				# Volcanic (ashlands, obsidian_fields): hot ash-winds / heatwave / steam storms, never blizzard
				w_heatwave = 200 if s_idx == 1 else 100
				w_sandstorm = 140 if bid_s == "ashlands" else 40
				w_snow = 0
				w_blizzard = 0
		elif is_cold or band == "boreal_alpine":
			# Alpine / Cold / Boreal: NEVER sandstorm or heatwave!
			w_sandstorm = 0
			w_heatwave = 0
			if bid_s == "glacier":
				# Perpetual icefield: snow & blizzard year-round, zero liquid rain!
				w_snow = 360 if s_idx != 3 else 420
				w_blizzard = 260 if s_idx != 3 else 400
				w_wet = 0
				w_storm = 0
			elif s_idx == 3:
				# Winter: strong snow & blizzard, zero liquid rain/storm!
				w_snow = maxi(320, w_wet + 180)
				w_blizzard = maxi(240, w_storm + 150)
				if knob_biome_specials and ("whiteout" in specials or "ground_blizzard" in specials):
					w_blizzard = (w_blizzard * 135) / 100
				w_wet = 0
				w_storm = 0
			elif is_cold and (s_idx == 0 or s_idx == 2):
				# Spring/Autumn in tundra/taiga/alpine: snow flurries & occasional blizzard
				w_snow = maxi(140, (w_wet * 65) / 100)
				w_blizzard = 85 if (bid_s in ["tundra", "alpine"]) else 45
				w_wet = (w_wet * 40) / 100
			elif mean_temp_dc <= 30:
				w_snow = maxi(80, w_wet / 2)
		elif is_tropical:
			# Tropical (mangrove, jungle): lush rains, storms, steam fog, warm heatwave; NEVER snow/blizzard/sandstorm!
			w_sandstorm = 0
			w_snow = 0
			w_blizzard = 0
			w_wet = (w_wet * 145) / 100
			w_storm = (w_storm * 135) / 100
			w_heatwave = 110 if s_idx == 1 else 45
		elif band == "wetland_coastal":
			# Wetlands & Coasts: fog, rains, coastal storms, winter snow if freezes_in_winter; NEVER sandstorm!
			w_sandstorm = 0
			w_heatwave = 40 if (s_idx == 1 and mean_day_dc >= 240) else 0
			w_fog = maxi(w_fog, 140)
			if s_idx == 3 and freezes:
				w_snow = maxi(200, (w_wet * 75) / 100)
				w_blizzard = 80
				w_wet = (w_wet * 25) / 100
				w_storm = (w_storm * 45) / 100
		else:
			# Temperate / Dark / Arcane surface biomes: full 4-season cycle, NEVER sandstorm!
			w_sandstorm = 0
			if s_idx == 1 and mean_day_dc >= 220 and not (bid_s in ["witchwood", "necropolis_plain", "blighted_land", "deepwood"]):
				w_heatwave = 85
			if s_idx == 3:
				if freezes or mean_temp_dc <= 30:
					w_snow = maxi(220, (w_wet * 75) / 100)
					w_blizzard = maxi(75, w_storm / 2)
					w_wet = (w_wet * 25) / 100
					w_storm = (w_storm * 45) / 100
				else:
					w_fog = (w_fog * 125) / 100

		raw_w["clear"] = maxi(0, w_clear)
		raw_w["overcast"] = maxi(0, w_overcast)
		raw_w["fog"] = maxi(0, w_fog)
		raw_w["rain"] = maxi(0, w_wet)
		raw_w["storm"] = maxi(0, w_storm)
		raw_w["snow"] = maxi(0, w_snow)
		raw_w["blizzard"] = maxi(0, w_blizzard)
		raw_w["sandstorm"] = maxi(0, w_sandstorm)
		raw_w["heatwave"] = maxi(0, w_heatwave)

		if not knob_biome_specials:
			for sp_st: String in BIOME_SPECIAL_STATES:
				raw_w[sp_st] = 0

		if not is_equal_approx(knob_severity, 1.0):
			var sev_pct := clampi(int(round(knob_severity * 100.0)), 0, 200)
			for sev_st: String in SEVERE_STATES:
				var cur_w := int(raw_w[sev_st])
				if cur_w > 0:
					raw_w[sev_st] = 0 if sev_pct == 0 else maxi(1, (cur_w * sev_pct) / 100)

	var norm_w := _normalize_weights_bps(raw_w)
	var allowed: Array[String] = []
	for st: String in WEATHER_STATES:
		if int(norm_w[st]) > 0:
			allowed.append(st)

	var base_wind_dkts := 0 if is_sub else clampi((95 * int(meta["wind_mult_pct"])) / 100, 25, 280)
	if is_sub:
		base_wind_dkts = 10 # gentle 1.0 kt cave draught

	return {
		"biome_id": String(meta["id"]),
		"biome_name": String(meta["name"]),
		"family": String(meta["family"]),
		"layer": String(meta["layer"]),
		"climate_band": band,
		"season_index": s_idx,
		"season": s_name,
		"surface_precipitation_blocked": is_sub,
		"mean_day_temp_dc": mean_day_dc,
		"mean_night_temp_dc": mean_night_dc,
		"mean_temp_dc": mean_temp_dc,
		"base_wind_dkts": base_wind_dkts,
		"base_humidity_bps": int(meta["humidity_bps"]),
		"light_tint": String(meta["light_tint"]),
		"sky_tint": String(meta["sky_tint"]),
		"allowed_states": allowed,
		"state_weights_bps": norm_w,
	}


## Returns the exact fixed-point integer Markov transition row from `from_state` for `(bid, season_v)`.
## Strictly preserves zero weight on disallowed states and sums to exactly `10000` (`BPS_SCALE`).
@warning_ignore("integer_division")
func get_markov_row(bid: String, season_v: Variant, from_state: String) -> Dictionary:
	if not systems_weather_enabled:
		var calm := {}
		for st: String in WEATHER_STATES:
			calm[st] = BPS_SCALE if st == "clear" else 0
		return calm
	var prof := get_biome_seasonal_profile(bid, season_v)
	var base_w: Dictionary = prof["state_weights_bps"]
	var clean_from := from_state if _MARKOV_AFFINITY.has(from_state) else "clear"
	var aff: Dictionary = _MARKOV_AFFINITY[clean_from]
	var combined := {}
	var var_pct := clampi(int(round(knob_variability * 100.0)), 0, 200)
	for st: String in WEATHER_STATES:
		var bw := int(base_w.get(st, 0))
		if bw <= 0:
			combined[st] = 0
		else:
			var w := maxi(1, (bw * int(aff.get(st, 100))) / 100)
			if var_pct != 100:
				if st != clean_from:
					w = (w * var_pct) / 100
				else:
					var stay_pct := clampi(200 - var_pct, 25, 200)
					w = maxi(1, (w * stay_pct) / 100)
			combined[st] = w
	return _normalize_weights_bps(combined)


@warning_ignore("integer_division")
static func _normalize_weights_bps(raw: Dictionary) -> Dictionary:
	var total := 0
	for st: String in WEATHER_STATES:
		total += maxi(0, int(raw.get(st, 0)))
	var out := {}
	if total <= 0:
		for st: String in WEATHER_STATES:
			out[st] = BPS_SCALE if st == "clear" else 0
		return out

	var sum_norm := 0
	var max_st := "clear"
	var max_v := -1
	for st: String in WEATHER_STATES:
		var rv := maxi(0, int(raw.get(st, 0)))
		var nv := 0
		if rv > 0:
			nv = maxi(1, (rv * BPS_SCALE) / total)
		out[st] = nv
		sum_norm += nv
		if nv > max_v:
			max_v = nv
			max_st = st

	var diff := BPS_SCALE - sum_norm
	out[max_st] = maxi(1, int(out[max_st]) + diff)
	return out


# ==============================================================================
# SIMULATION STEPPING & MICROCLIMATE TELEMETRY
# ==============================================================================

func set_biome(new_biome_id: String, resync_weather: bool = true) -> Dictionary:
	var meta := get_biome_meta(new_biome_id)
	var other_land := not bool(meta["surface_precipitation_blocked"]) and land_id != "" and land_id != String(meta["id"])
	if not bool(meta["surface_precipitation_blocked"]):
		_enter_land(String(meta["id"]), not resync_weather)
	biome_id = String(meta["id"])
	climate_band = String(meta["climate_band"])
	surface_precipitation_blocked = bool(meta["surface_precipitation_blocked"])
	_manual_override_active = false
	if surface_precipitation_blocked:
		sheltered_roof_factor = BPS_SCALE
	elif sheltered_roof_factor == BPS_SCALE:
		sheltered_roof_factor = 0

	if resync_weather:
		if not systems_weather_enabled:
			weather_state = "clear"
			prev_weather_state = "clear"
			weather_duration_ticks = 0
		elif other_land:                       # set down in another land: its own weather is there, as it was seen from afar
			@warning_ignore("integer_division")
			var b := current_tick / 360
			var own := _dried(land_states(biome_id, b, b)[0])
			if own != weather_state:
				prev_weather_state = weather_state
				weather_state = own
				weather_duration_ticks = 0
		else:
			var prof := get_biome_seasonal_profile(biome_id, season_index)
			var weights: Dictionary = prof["state_weights_bps"]
			if int(weights.get(weather_state, 0)) <= 0:
				weather_state = _pick_state_from_weights(weights, day, hour, 0)
				prev_weather_state = weather_state
				weather_duration_ticks = 0
		_recompute_microclimate(0)
	return get_snapshot()


func set_slot_shelter(player_slot: int, roof_factor_bps: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var clamped := BPS_SCALE if surface_precipitation_blocked else clampi(roof_factor_bps, 0, BPS_SCALE)
	slot_shelter_bps[str(player_slot)] = clamped
	return {"ok": true, "player_slot": player_slot, "roof_factor_bps": clamped}


func get_slot_shelter(player_slot: int) -> int:
	if surface_precipitation_blocked:
		return BPS_SCALE
	if not is_valid_slot(player_slot):
		return sheltered_roof_factor
	return int(slot_shelter_bps.get(str(player_slot), sheltered_roof_factor))


## While advance_ticks turns (`_turning`): the odds by season and state, and the hours of a season's day. Land, rules and drought stand
## still in it, so each is reckoned once and not for every one of the turns.
var _turn_rows := {}
var _turn_hours := {}
var _turning := false
## Planted faults: each turn reckoned anew, as it was; and one season's odds kept for all.
static var planted_anew := false
static var planted_one_season := false


## Advances simulation by `ticks` game minutes (1 tick = 1 minute, 1440 ticks = 1 day).
## Transitions weather deterministically every 6 game-hours (360 ticks) via the fixed-point Markov chain.
@warning_ignore("integer_division")
func advance_ticks(ticks: int) -> Dictionary:
	if ticks <= 0:
		_recompute_microclimate(0)
		return get_snapshot()
	_manual_override_active = false
	var prev_day := day
	var start_block := current_tick / 360
	var ground_from := current_tick
	current_tick += ticks
	weather_duration_ticks += ticks
	var end_block := current_tick / 360
	_sync_calendar_from_tick()
	if knob_dynamic_overlays and day > prev_day and not dynamic_overlays.is_empty():
		step_dynamic_overlays(day - prev_day)

	if not systems_weather_enabled:
		weather_state = "clear"
		prev_weather_state = "clear"
		_step_ground(ground_from, current_tick)
		_recompute_microclimate(transition_count)
		return get_snapshot()

	_turn_rows.clear()
	_turn_hours.clear()
	_turning = not planted_anew
	for b in range(start_block + 1, end_block + 1):
		if b % 256 == 0:
			LoadTrace.tick()                  # a journey that begins in the year 115 has 165000 turns behind it: the card moves meanwhile
		if land_turn_tick > 0 and land_turn_tick < b * 360:
			ground_from = _land_turn(ground_from)
		_step_ground(ground_from, b * 360)
		ground_from = b * 360
		if land_turn_tick == b * 360:
			_land_turn(ground_from)
			continue
		var b_day := (b * 360) / TICKS_PER_DAY
		var b_slot := posmod(b, 4)
		var b_base_season := (posmod(b_day, DAYS_PER_YEAR) / season_days) % 4
		var b_season := posmod(b_base_season + _season_offset, 4) if knob_seasons else clampi(_locked_season_index, 0, 3)
		var row: Dictionary
		if _turning:
			var from: Dictionary = _turn_rows.get_or_add(0 if planted_one_season else b_season, {})
			if not from.has(weather_state):
				from[weather_state] = _live_row(b_season, weather_state)
			row = from[weather_state]
		else:
			row = _live_row(b_season, weather_state)
		var next_st := _pick_state_from_weights(row, b_day, b_slot, transition_count + 1)
		if next_st != weather_state:
			prev_weather_state = weather_state
			weather_state = next_st
			weather_duration_ticks = 0
			transition_count += 1
			_record_history(b_day, b_season, weather_state)
		else:
			transition_count += 1

	_turning = false
	if land_turn_tick > 0 and land_turn_tick <= current_tick:
		ground_from = _land_turn(ground_from)
	_step_ground(ground_from, current_tick)
	_recompute_microclimate(transition_count)
	return get_snapshot()


# ------------------------------------------------------------------ each land its own weather and ground

const LAND_TURN_TICKS := 40              # so long the front he brought with him holds in a land before the land's own is there
const LAND_BACK_TICKS := 1440 * 12       # so far back an unseen land's weather is run to know its ground
const LAND_FORGET_TICKS := 1440 * 20     # a ground left longer ago is reckoned anew
const LAND_CHAIN_BLOCKS := 48            # the unseen weather of a land runs in stretches of this many turns (12 days)

var _rows: Dictionary = {}               # "land season state" -> Markov row, while an unseen chain is run


## A drought of the history comes over the country or ends (ValleyWeRoads asks the Chronicle): the sky the player sees
## is the one his fields and prices suffer. It ends in the next rain the season has.
func set_dry_spell(on: bool) -> void:
	if on == dry_spell:
		return
	dry_spell = on
	dry_since = current_tick if on else 0


const DRY_PCT := {"rain": 8, "storm": 12, "fog": 30, "snow": 35, "blizzard": 35, "overcast": 60, "clear": 150, "heatwave": 220}


## The odds of the live sky's next turn: the land's Markov row, in a drought with hardly any rain in it.
func _live_row(season_i: int, from_state: String) -> Dictionary:
	var row := get_markov_row(biome_id, season_i, from_state)
	if not dry_spell:
		return row
	@warning_ignore("integer_division")
	for st: String in WEATHER_STATES:
		row[st] = int(row[st]) * int(DRY_PCT.get(st, 100)) / 100
	return _normalize_weights_bps(row)


## A land's own weather as a drought leaves it: the rain passes over.
func _dried(st: String) -> String:
	return "overcast" if dry_spell and st in ["rain", "storm"] else st


## The season on day `d` of this journey's calendar (it may have begun in any season, or keep one for good): lower case.
## Whoever wants a season asks here, or adds season_shift_days() to the day it reckons with.
func season_on_day(d: int) -> String:
	@warning_ignore("integer_division")
	return SEASONS[_season_at_block(d * 4)].to_lower()


## The days a reckoning from the first of spring on day 0 is behind this calendar.
func season_shift_days() -> int:
	return posmod(_season_offset, 4) * season_days if knob_seasons else 0


## The one season a journey without seasons stays in ("": they turn). Asked beside season_shift_days().
func season_fixed() -> String:
	return "" if knob_seasons else SEASONS[clampi(_locked_season_index, 0, 3)].to_lower()


## The land under the open sky whose weather and ground this is (below ground: the one above).
func surface_land() -> String:
	return land_id if land_id != "" else biome_id


func _season_at_block(b: int) -> int:
	@warning_ignore("integer_division")
	var b_day := (b * 360) / TICKS_PER_DAY
	@warning_ignore("integer_division")
	var base := (posmod(b_day, DAYS_PER_YEAR) / season_days) % 4
	return posmod(base + _season_offset, 4) if knob_seasons else clampi(_locked_season_index, 0, 3)


## The weather a land has of its own, whether anybody is there or not, at each turn (six hours) from block `b0` to `b1`:
## a function of the world's seed, the land and the calendar alone, so whoever asks at any time gets the same answer. It
## is what he meets there, what is seen from afar and what people say of it.
func land_states(bid: String, b0: int, b1: int) -> PackedStringArray:
	var out := PackedStringArray()
	if b1 < b0:
		return out
	if not systems_weather_enabled:
		out.resize(b1 - b0 + 1)
		out.fill("clear")
		return out
	var home := biome_id
	biome_id = bid                          # _pick_state_from_weights draws by the land's own name
	var st := ""
	_rows.clear()
	@warning_ignore("integer_division")
	for b in range((maxi(0, b0) / LAND_CHAIN_BLOCKS) * LAND_CHAIN_BLOCKS, b1 + 1):
		var se := _season_at_block(b)
		var w: Dictionary
		if b % LAND_CHAIN_BLOCKS == 0:      # a stretch begins with the season's own odds
			w = get_biome_seasonal_profile(bid, se)["state_weights_bps"]
		else:
			var key := "%d %s" % [se, st]
			if not _rows.has(key):
				_rows[key] = get_markov_row(bid, se, st)
			w = _rows[key]
		@warning_ignore("integer_division")
		var b_day := (b * 360) / TICKS_PER_DAY
		st = _pick_state_from_weights(w, b_day, posmod(b, 4), 700001)
		if b >= b0:
			out.append(st)
	_rows.clear()
	biome_id = home
	return out


## The weather of land `bid` now: the live one where he is and it has settled, else the land's own.
@warning_ignore("integer_division")
func land_state_now(bid: String) -> String:
	if bid == land_id and land_turn_tick == 0 or bid == "":
		return weather_state
	var b := current_tick / 360
	return _dried(land_states(bid, b, b)[0])


## Comes into land `to`: the ground he leaves is remembered, the ground there is its own: as he left it, with the days
## between lived through, or (never seen, or too long ago) what its own weather of the last days made of it. `by_foot`:
## he crossed a border, and the front above him holds a while before the land's own weather is there.
@warning_ignore("integer_division")
func _enter_land(to: String, by_foot: bool) -> void:
	if land_id == "":
		land_id = biome_id if not surface_precipitation_blocked else to
	if to == land_id:
		return
	land_grounds[land_id] = [ground_soak_bps, ground_snow_bps, ground_ice_bps, ground_pass_bps, current_tick]
	land_id = to
	_ground_of(to)
	land_grounds.erase(to)
	land_turn_tick = current_tick + LAND_TURN_TICKS if by_foot and not _manual_override_active else 0


@warning_ignore("integer_division")
func _ground_of(bid: String) -> void:
	var rec: Array = land_grounds.get(bid, []) as Array
	var from := maxi(0, current_tick - LAND_BACK_TICKS)
	var river := ground_river_bps
	var keep := [biome_id, weather_state, surface_precipitation_blocked]
	biome_id = bid
	surface_precipitation_blocked = false
	if rec.size() == 5 and current_tick - int(rec[4]) <= LAND_FORGET_TICKS and int(rec[4]) <= current_tick:
		from = int(rec[4])
		ground_soak_bps = int(rec[0])
		ground_snow_bps = int(rec[1])
		ground_ice_bps = int(rec[2])
		ground_pass_bps = int(rec[3])
	else:
		_prime_ground_for(bid, _season_at_block(from / 360))
	var b0 := from / 360
	var states := land_states(bid, b0, current_tick / 360)
	_unseen = true
	for i in states.size():
		weather_state = _dried(states[i])
		_step_ground(maxi(from, (b0 + i) * 360), mini(current_tick, (b0 + i + 1) * 360))
	_unseen = false
	biome_id = keep[0]
	weather_state = keep[1]
	surface_precipitation_blocked = keep[2]
	ground_river_bps = river


## The ground of land `bid` as it lies now, wherever he is: [soak, snow, ice, pass] (0..10000). Nothing is changed by looking.
func ground_seen(bid: String) -> PackedInt32Array:
	var now := PackedInt32Array([ground_soak_bps, ground_snow_bps, ground_ice_bps, ground_pass_bps])
	if bid == surface_land() or not systems_weather_enabled:
		return now
	_ground_of(bid)
	var out := PackedInt32Array([ground_soak_bps, ground_snow_bps, ground_ice_bps, ground_pass_bps])
	ground_soak_bps = now[0]
	ground_snow_bps = now[1]
	ground_ice_bps = now[2]
	ground_pass_bps = now[3]
	return out


## The middle of the day in land `bid` this season under `state` (deci-degrees), no roll in it.
func day_warmth_dc(bid: String, state: String) -> int:
	return int(get_biome_seasonal_profile(bid, season_index)["mean_day_temp_dc"]) + int((_STATE_TELEMETRY.get(state, _STATE_TELEMETRY["clear"]) as Dictionary)["temp_dc"])


const SKY_DAYS_KEPT := 40
var _unseen := false                     # the ground of a land nobody is in is being reckoned


func _note_fall(d: int, frozen: bool) -> void:
	var row: Array = sky_days.get(d, [surface_land(), 0, 0]) as Array
	if String(row[0]) != surface_land():        # he was in two lands that day: it is told of the one he is in now
		row = [surface_land(), 0, 0]
	row[2 if frozen else 1] = int(row[2 if frozen else 1]) + 1
	sky_days[d] = row
	if sky_days.size() > SKY_DAYS_KEPT:
		sky_days.erase(sky_days.keys().min())


## What the sky did to the fields of land `bid` in each of the `n` days before today, oldest first: {rain 0..1 (half a day
## of it is a full watering), frost}. Where he was, what truly fell; elsewhere, the land's own weather.
@warning_ignore("integer_division")
func field_days(bid: String, n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in range(maxi(0, day - n), day):
		var wet := 0
		var white := 0
		var row: Array = sky_days.get(d, []) as Array
		if row.is_empty() and bid == surface_land():
			pass                                 # he was here and nothing fell
		elif not row.is_empty() and String(row[0]) == bid:
			wet = int(row[1])
			white = int(row[2])
		else:
			for st: String in land_states(bid, d * 4, d * 4 + 3):
				var s1 := _dried(st)
				wet += 6 if s1 in ["rain", "storm"] else 0
				white += 6 if s1 in ["snow", "blizzard"] else 0
		out.append({"rain": clampf(float(wet) / 12.0, 0.0, 1.0), "frost": white > 0})
	return out


## The front he brought gives way to the land's own weather, at land_turn_tick. Returns that tick (the ground is stepped to it).
@warning_ignore("integer_division")
func _land_turn(ground_from: int) -> int:
	var at := land_turn_tick
	land_turn_tick = 0
	_step_ground(ground_from, at)
	var st := _dried(land_states(biome_id, at / 360, at / 360)[0])
	transition_count += 1
	if st != weather_state:
		prev_weather_state = weather_state
		weather_state = st
		weather_duration_ticks = 0
		_record_history(at / TICKS_PER_DAY, _season_at_block(at / 360), weather_state)
	return maxi(at, ground_from)


## The temperature of each of a day's 24 hours before the weather's own, from a season's mean day and night.
@warning_ignore("integer_division")
static func _hours_of(prof: Dictionary) -> PackedInt32Array:
	var day_dc := int(prof["mean_day_temp_dc"])
	var night_dc := int(prof["mean_night_temp_dc"])
	var out := PackedInt32Array()
	for h in 24:
		out.append((day_dc + night_dc) / 2 + ((day_dc - night_dc) / 2 * cos_milli(posmod((h - 15) * 15, 360))) / 1000)
	return out


## The ground under this weather for the full hours in (from_tick, to_tick]: rain soaks it, sun, heat and wind dry it,
## snow lies while it freezes and melts into the soak, still water freezes and thaws. The hour's warmth is the season's
## own curve with the state's shift (no roll), so the ground never depends on when it is asked for.
const PASS_COLDER_DC := 95              # a pass lies some 1500 m over the valley
const RAIN_NO_COLDER_DC := 8               # rain and storm fall no colder than this (deci-degrees)
const _GROUND_DRY_BPS := {"clear": 330, "overcast": 190, "fog": 80, "rain": 0, "storm": 0, "snow": 20, "blizzard": 20,
	"sandstorm": 380, "heatwave": 420}
@warning_ignore("integer_division")
func _step_ground(from_tick: int, to_tick: int) -> void:
	var h0 := from_tick / TICKS_PER_HOUR
	var h1 := to_tick / TICKS_PER_HOUR
	if h1 <= h0:
		return
	if surface_precipitation_blocked:       # below ground (a delve): the country's own ground is left as it was
		return
	if h1 - h0 > 24 * 40:                   # years at a stride: no ground remembers more than its last weeks
		h0 = h1 - 24 * 40
	var day_i := (h1 * TICKS_PER_HOUR) / TICKS_PER_DAY
	var base_season := (posmod(day_i, DAYS_PER_YEAR) / season_days) % 4
	var s_i := posmod(base_season + _season_offset, 4) if knob_seasons else clampi(_locked_season_index, 0, 3)
	var hours: PackedInt32Array
	if _turning and _turn_hours.has(s_i):
		hours = _turn_hours[s_i]
	else:
		hours = _hours_of(get_biome_seasonal_profile(biome_id, s_i))
		if _turning:
			_turn_hours[s_i] = hours
	var tel: Dictionary = _STATE_TELEMETRY.get(weather_state, _STATE_TELEMETRY["clear"])
	var falls := int(tel["precip_bps"])
	var warmer := int(tel["temp_dc"])
	var frozen_fall := weather_state == "snow" or weather_state == "blizzard"
	for h in range(h0 + 1, h1 + 1):
		var t_dc := hours[h % 24] + warmer
		if falls > 1000 and not _unseen:
			_note_fall((h * TICKS_PER_HOUR - 1) / TICKS_PER_DAY, frozen_fall)
		var melted := 0
		if frozen_fall:
			t_dc = mini(t_dc, -15)
			ground_snow_bps += falls / 9        # a snowy half day lies deep
		else:
			if weather_state == "rain" or weather_state == "storm":
				t_dc = maxi(t_dc, RAIN_NO_COLDER_DC)     # as the air has it
			ground_soak_bps += falls / 13       # half a day's rain is a road under water
		if t_dc > 0:
			var melt := mini(ground_snow_bps, t_dc * 6)
			melted = melt
			ground_snow_bps -= melt
			ground_soak_bps += melt / 2
			ground_ice_bps -= 40 + t_dc * 7
		else:
			ground_ice_bps += 20 + (-t_dc) * 3
		var pass_dc := t_dc - PASS_COLDER_DC
		if pass_dc <= 0:
			ground_pass_bps += falls / 45       # rain below is snow above
		else:
			ground_pass_bps -= pass_dc * 3
		ground_pass_bps -= ground_pass_bps / 400   # it settles, and the road wardens dig
		ground_pass_bps = clampi(ground_pass_bps, 0, BPS_SCALE)
		# The rivers: rain runs into them at once, more off soaked ground, and melting snow with it; two days let them fall.
		ground_river_bps += falls * (20 + ground_soak_bps / 250) / 1000 if not frozen_fall else 0
		ground_river_bps += mini(400, melted * 2)
		ground_river_bps = clampi(ground_river_bps - 25 - ground_river_bps / 28, 0, BPS_SCALE)
		var dry := int(_GROUND_DRY_BPS.get(weather_state, 100))
		ground_soak_bps -= ground_soak_bps / 80     # what runs off by itself
		ground_soak_bps -= dry * clampi(60 + t_dc / 2, 20, 260) / 100
		ground_soak_bps = clampi(ground_soak_bps, 0, BPS_SCALE)
		ground_snow_bps = clampi(ground_snow_bps, 0, BPS_SCALE)
		ground_ice_bps = clampi(ground_ice_bps, 0, BPS_SCALE)


## The ground a new journey opens on: what the season has already left there (a winter start has its snow and ice).
@warning_ignore("integer_division")
func prime_ground() -> void:
	ground_river_bps = 0
	land_grounds.clear()
	land_turn_tick = 0
	_prime_ground_for(biome_id, season_index)


@warning_ignore("integer_division")
func _prime_ground_for(bid: String, s_idx: int) -> void:
	ground_soak_bps = 0
	ground_snow_bps = 0
	ground_ice_bps = 0
	ground_pass_bps = 0
	if surface_precipitation_blocked or not systems_weather_enabled:
		return
	var prof := get_biome_seasonal_profile(bid, s_idx)
	var mean := (int(prof["mean_day_temp_dc"]) + int(prof["mean_night_temp_dc"])) / 2
	var weights: Dictionary = prof["state_weights_bps"]
	var wet := int(weights.get("rain", 0)) + int(weights.get("storm", 0))
	var white := int(weights.get("snow", 0)) + int(weights.get("blizzard", 0))
	ground_soak_bps = clampi(wet * 6 / 10, 0, 3000)
	if mean < PASS_COLDER_DC:
		ground_pass_bps = clampi((PASS_COLDER_DC - mean) * 35, 0, 7000)
	if mean < 0:
		ground_snow_bps = clampi(white + (-mean) * 10, 0, 7000)
		ground_ice_bps = clampi(1500 + (-mean) * 60, 0, BPS_SCALE)


## The clock moves to `target_tick` under a weather held by hand (a scripted front): no turn of the front, the ground
## still takes what falls.
func hold_to_tick(target_tick: int) -> void:
	var t := maxi(0, target_tick)
	if t > current_tick:
		_step_ground(current_tick, t)
		weather_duration_ticks += t - current_tick
	current_tick = t
	_sync_calendar_from_tick()


func step_hours(hours: int = 1) -> Dictionary:
	return advance_ticks(maxi(0, hours) * TICKS_PER_HOUR)


func step_day(days: int = 1) -> Dictionary:
	return advance_ticks(maxi(0, days) * TICKS_PER_DAY)


func advance_to_tick(target_tick: int) -> Dictionary:
	var t := maxi(0, target_tick)
	if t > current_tick:
		return advance_ticks(t - current_tick)
	current_tick = t
	_sync_calendar_from_tick()
	_recompute_microclimate(transition_count)
	return get_snapshot()


## What the next `turns` turns of the weather (every six hours) will bring here if nobody meddles: [{in_ticks, state, seq}],
## read ahead on the sim's own seeded chain, nothing moved. This is what the signs (birds, sky, an old knee) tell of.
@warning_ignore("integer_division")
func peek_turns(turns: int = 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not systems_weather_enabled or surface_precipitation_blocked:
		return out
	var st := weather_state
	var seq := transition_count
	var start_block := current_tick / 360
	for b in range(start_block + 1, start_block + 1 + clampi(turns, 0, 12)):
		if land_turn_tick > current_tick and land_turn_tick <= b * 360 and land_turn_tick > (b - 1) * 360 and not _manual_override_active:
			st = _dried(land_states(biome_id, land_turn_tick / 360, land_turn_tick / 360)[0])
			seq += 1
			out.append({"in_ticks": land_turn_tick - current_tick, "state": st, "seq": seq})
			if land_turn_tick == b * 360:
				continue
		if not _manual_override_active:
			var b_day := (b * 360) / TICKS_PER_DAY
			var base_s := (posmod(b_day, DAYS_PER_YEAR) / season_days) % 4
			var b_season := posmod(base_s + _season_offset, 4) if knob_seasons else clampi(_locked_season_index, 0, 3)
			st = _pick_state_from_weights(_live_row(b_season, st), b_day, posmod(b, 4), seq + 1)
			seq += 1
		out.append({"in_ticks": b * 360 - current_tick, "state": st, "seq": seq})
	return out


## The air's warmth (deci-degrees) in `in_ticks` under state `st` where he is now, by the season and the hour: what an hour's own chance adds (a
## degree or so) nobody can foretell. Nothing is moved.
@warning_ignore("integer_division")
func warmth_ahead_dc(in_ticks: int, st: String) -> int:
	var at := current_tick + in_ticks
	var base_s := (posmod(at / TICKS_PER_DAY, DAYS_PER_YEAR) / season_days) % 4
	var s_i := posmod(base_s + _season_offset, 4) if knob_seasons else clampi(_locked_season_index, 0, 3)
	var prof := get_biome_seasonal_profile(biome_id, s_i)
	var day_dc := int(prof["mean_day_temp_dc"])
	var night_dc := int(prof["mean_night_temp_dc"])
	var dc := (day_dc + night_dc) / 2 + ((day_dc - night_dc) / 2 * cos_milli(posmod((posmod(at / TICKS_PER_HOUR, 24) - 15) * 15, 360))) / 1000 \
		+ int((_STATE_TELEMETRY.get(st, _STATE_TELEMETRY["clear"]) as Dictionary)["temp_dc"])
	return maxi(dc, RAIN_NO_COLDER_DC) if st in ["rain", "storm"] else dc


## Deterministic state override for controlled testing, seasonal showcase captures, and scripted weather events.
## Note: Subterranean biomes STILL strictly forbid open-sky precipitation states unless `bypass_subterranean=true`.
func set_weather_override(
	state: String,
	p_season: Variant = null,
	p_hour: int = -1,
	p_wind_dkts: int = -1,
	p_wind_az_deg: int = -1,
	p_temp_dc: int = -99999,
	p_precip_bps: int = -1,
	p_visibility_m: int = -1,
	p_shelter_bps: int = -1
) -> Dictionary:
	var clean_st := state.strip_edges().to_lower()
	if not (clean_st in WEATHER_STATES):
		return {"ok": false, "error": "unknown_weather_state:%s" % state}
	if surface_precipitation_blocked and not (clean_st in ["clear", "fog"]):
		return {"ok": false, "error": "subterranean_blocks_surface_weather:%s" % clean_st}

	if p_season != null:
		var s_idx := normalize_season_index(p_season)
		var target_day := posmod(s_idx - _season_offset, 4) * season_days + season_days / 2
		var target_hour := p_hour if (p_hour >= 0 and p_hour <= 23) else hour
		current_tick = target_day * TICKS_PER_DAY + target_hour * TICKS_PER_HOUR
		if not knob_seasons:
			_locked_season_index = s_idx
		_sync_calendar_from_tick()
	elif p_hour >= 0 and p_hour <= 23:
		current_tick = day * TICKS_PER_DAY + p_hour * TICKS_PER_HOUR
		_sync_calendar_from_tick()

	prev_weather_state = weather_state
	weather_state = clean_st
	weather_duration_ticks = 0
	_manual_override_active = true
	if p_shelter_bps >= 0:
		sheltered_roof_factor = BPS_SCALE if surface_precipitation_blocked else clampi(p_shelter_bps, 0, BPS_SCALE)

	_recompute_microclimate(transition_count)

	if p_wind_dkts >= 0:
		wind_speed_dkts = clampi(p_wind_dkts, 0, 550)
	if p_wind_az_deg >= 0:
		wind_azimuth_deg = posmod(p_wind_az_deg, 360)
	if p_temp_dc > -90000:
		ambient_temp_dc = clampi(p_temp_dc, -450, 580)
	if p_precip_bps >= 0:
		precipitation_bps = 0 if surface_precipitation_blocked else clampi(p_precip_bps, 0, BPS_SCALE)
	if p_visibility_m > 0:
		visibility_m = clampi(p_visibility_m, 12, 800)

	_recompute_wind_vector()
	var snap := get_snapshot()
	snap["ok"] = true
	return snap


func _pick_state_from_weights(weights: Dictionary, key_day: int, key_sub: int, seq: int) -> String:
	var total := 0
	for st: String in WEATHER_STATES:
		total += maxi(0, int(weights.get(st, 0)))
	if total <= 0:
		return "clear"
	var eid := RealmRng.hash_string(biome_id)
	var roll := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key_day * 64 + key_sub, seq, 0, total - 1)
	var acc := 0
	for st: String in WEATHER_STATES:
		var w := maxi(0, int(weights.get(st, 0)))
		if w <= 0:
			continue
		acc += w
		if roll < acc:
			return st
	return "clear"


@warning_ignore("integer_division")
func _recompute_microclimate(seq: int) -> void:
	var prof := get_biome_seasonal_profile(biome_id, season_index)
	var st_tel: Dictionary = _STATE_TELEMETRY.get(weather_state, _STATE_TELEMETRY["clear"])
	var eid := RealmRng.hash_string(biome_id)
	var key := day * 24 + hour

	# 1. Diurnal temperature curve (integer cosine: warmest at 15:00, coldest at 03:00)
	var day_dc := int(prof["mean_day_temp_dc"])
	var night_dc := int(prof["mean_night_temp_dc"])
	var mid_dc := (day_dc + night_dc) / 2
	var half_span_dc := (day_dc - night_dc) / 2
	var phase_deg := posmod((hour - 15) * 15, 360)
	var diurnal_dc := (half_span_dc * cos_milli(phase_deg)) / 1000
	var noise_dc := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key, seq + 11, -12, 12)
	if surface_precipitation_blocked:
		diurnal_dc = 0
		noise_dc = RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key, seq + 11, -3, 3)

	var quirk_shift_temp := 0
	var quirk_shift_precip := 0
	var quirk_shift_dune := 0
	if not is_equal_approx(knob_quirk_intensity, 1.0):
		var qd := effective_biome_quirk_delta(biome_id, season_index)
		quirk_shift_temp = int(qd["shift_temp_dc"])
		quirk_shift_precip = int(qd["shift_precip_bps"])
		quirk_shift_dune = int(qd["shift_dune_bps"])

	ambient_temp_dc = clampi(mid_dc + diurnal_dc + int(st_tel["temp_dc"]) + noise_dc + quirk_shift_temp, -420, 560)
	# Ensure snow/blizzard stay cold and heatwave stays hot
	if weather_state == "snow" and ambient_temp_dc > 5:
		ambient_temp_dc = -15
	elif weather_state == "blizzard" and ambient_temp_dc > -30:
		ambient_temp_dc = -85
	elif weather_state == "heatwave" and ambient_temp_dc < 330:
		ambient_temp_dc = 365
	elif (weather_state == "rain" or weather_state == "storm") and ambient_temp_dc < RAIN_NO_COLDER_DC:
		ambient_temp_dc = RAIN_NO_COLDER_DC      # below it it would be snow

	# 2. Fixed-point Wind Speed (deci-knots) & Azimuth (0..359)
	if surface_precipitation_blocked:
		wind_speed_dkts = RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key, seq + 21, 5, 20)
		wind_azimuth_deg = posmod(RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, day, seq + 22, 0, 359), 360)
	else:
		var w := _wind_of(weather_state, season_index, day, hour, seq)
		wind_speed_dkts = w[0]
		wind_azimuth_deg = w[1]

	# 3. Precipitation, Visibility, Cloud Coverage, Humidity, Lightning, Dune Drift
	if surface_precipitation_blocked:
		precipitation_bps = 0
		sheltered_roof_factor = BPS_SCALE
		cloud_coverage_bps = 0
		lightning_risk_bps = 0
		dune_drift_rate_bps = 0
		visibility_m = 48 if weather_state == "fog" else 140
		humidity_bps = clampi(int(prof["base_humidity_bps"]), 6000, 9800)
	else:
		var p_base := int(st_tel["precip_bps"])
		if p_base > 0:
			var p_var := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key, seq + 31, -450, 450)
			precipitation_bps = clampi(p_base + p_var + quirk_shift_precip, 200, BPS_SCALE)
		else:
			precipitation_bps = 0
		var v_var := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, key, seq + 32, -8, 8)
		visibility_m = clampi(int(st_tel["vis_m"]) + v_var, 12, 800)
		cloud_coverage_bps = clampi(int(st_tel["cloud_bps"]), 0, BPS_SCALE)
		humidity_bps = clampi(int(prof["base_humidity_bps"]) + int(st_tel["hum_delta_bps"]), 500, BPS_SCALE)
		lightning_risk_bps = clampi(int(st_tel["lightning_bps"]), 0, BPS_SCALE)
		var base_dune := int(st_tel["dune_bps"])
		dune_drift_rate_bps = clampi(((base_dune * maxi(50, wind_speed_dkts)) / 180) + quirk_shift_dune, 0, BPS_SCALE) if (climate_band == "arid_desert") else 0

	_recompute_wind_vector()


## The wind this land has at that day and hour under weather `st`, after `seq` turns: [deci-knots, the azimuth it blows from].
@warning_ignore("integer_division")
func _wind_of(st: String, s_idx: int, d: int, h: int, seq: int) -> PackedInt32Array:
	var tel: Dictionary = _STATE_TELEMETRY.get(st, _STATE_TELEMETRY["clear"])
	var eid := RealmRng.hash_string(biome_id)
	var shift := 0
	if not is_equal_approx(knob_quirk_intensity, 1.0):
		shift = int(effective_biome_quirk_delta(biome_id, s_idx)["shift_wind_dkts"])
	var gust_pct := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, d * 24 + h, seq + 23, 82, 122)
	var dkts := clampi(((int(get_biome_seasonal_profile(biome_id, s_idx)["base_wind_dkts"]) * int(tel["wind_mult_pct"]) * gust_pct) / 10000) + shift, 10, 520)
	# Prevailing seasonal wind corridor + smooth daily drift
	var az_drift := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, d * 4 + (h / 6), seq + 24, -65, 65)
	return PackedInt32Array([dkts, posmod((235 + s_idx * 45) % 360 + az_drift, 360)])


## The wind a turn of `peek_turns` comes with, as it will blow in the hour `at_tick` lies in: [deci-knots, azimuth it blows from].
@warning_ignore("integer_division")
func wind_of_turn(turn: Dictionary, at_tick: int) -> PackedInt32Array:
	return _wind_of(String(turn["state"]), _season_at_block(at_tick / 360), at_tick / TICKS_PER_DAY, posmod(at_tick, TICKS_PER_DAY) / 60, int(turn["seq"]))


## Computes fixed-point 3D downwind velocity vector in milli-m/s (1 knot = 514 milli-m/s).
## Convention matches `SailingNavalSim`: heading 0 = North (-Z), 90 = East (+X).
## Wind blowing FROM `wind_azimuth_deg` pushes air TOWARD `(wind_azimuth_deg + 180) % 360`:
##   downwind X = -sin(azimuth), downwind Z = +cos(azimuth).
@warning_ignore("integer_division")
func _recompute_wind_vector() -> void:
	# speed in milli-m/s: wind_speed_dkts * 514 / 10
	var speed_mmps := (wind_speed_dkts * 514) / 10
	var dx_m := -sin_milli(wind_azimuth_deg)
	var dz_m := cos_milli(wind_azimuth_deg)
	wind_vec_x_milli = (speed_mmps * dx_m) / 1000
	wind_vec_z_milli = (speed_mmps * dz_m) / 1000
	var st_tel: Dictionary = _STATE_TELEMETRY.get(weather_state, _STATE_TELEMETRY["clear"])
	wind_vec_y_milli = (int(st_tel["vert_milli"]) * maxi(40, wind_speed_dkts)) / 100


func _record_history(h_day: int, h_season_idx: int, h_state: String) -> void:
	weather_history.append({
		"day": h_day,
		"season": SEASONS[clampi(h_season_idx, 0, 3)],
		"state": h_state,
		"transition": transition_count,
	})
	if weather_history.size() > 64:
		weather_history.pop_front()


func is_severe_weather(st: String = "") -> bool:
	var target := st if st != "" else weather_state
	return target in SEVERE_STATES


func get_snapshot() -> Dictionary:
	var meta := get_biome_meta(biome_id)
	return WeOpenSky.with_mist(self, {
		"world_seed": world_seed,
		"climate_epoch_id": climate_epoch_id,
		"tick": current_tick,
		"day": day,
		"hour": hour,
		"minute": minute,
		"season_index": season_index,
		"season": season,
		"biome_id": biome_id,
		"biome_name": String(meta["name"]),
		"climate_band": climate_band,
		"surface_precipitation_blocked": surface_precipitation_blocked,
		"weather_state": weather_state,
		"weather_label": label_of(weather_state),
		"year01": DayLight.year_of(self),
		"prev_weather_state": prev_weather_state,
		"is_severe": is_severe_weather(weather_state),
		"weather_duration_ticks": weather_duration_ticks,
		"wind_speed_dkts": wind_speed_dkts,
		"wind_azimuth_deg": wind_azimuth_deg,
		"wind_vec_x_milli": wind_vec_x_milli,
		"wind_vec_y_milli": wind_vec_y_milli,
		"wind_vec_z_milli": wind_vec_z_milli,
		"ambient_temp_dc": ambient_temp_dc,
		"precipitation_bps": precipitation_bps,
		"visibility_m": visibility_m,
		"sheltered_roof_factor": sheltered_roof_factor,
		"cloud_coverage_bps": cloud_coverage_bps,
		"humidity_bps": humidity_bps,
		"lightning_risk_bps": lightning_risk_bps,
		"dune_drift_rate_bps": dune_drift_rate_bps,
		"light_tint": String(meta["light_tint"]),
		"sky_tint": String(meta["sky_tint"]),
	})


## What `st`, the weather now, is called on the screen: rain in air hardly over freezing is sleet.
func label_of(st: String) -> String:
	return SLEET_LABEL if st == "rain" and WeatherActs.sleet(self) else String(_STATE_DISPLAY_LABELS.get(st, st.capitalize()))


## Formats a telemetry dictionary ready for `CalendarHud.update_from_tick(tick, place_name, extra)`.
func to_calendar_extra() -> Dictionary:
	var temp_whole := ambient_temp_dc / 10
	var temp_frac := absi(ambient_temp_dc % 10)
	var sign_s := "-" if (ambient_temp_dc < 0 and temp_whole == 0) else ""
	var shown := WeOpenSky.shown_state(self)
	var label := "%s · %s%d.%d°C" % [label_of(shown), sign_s, temp_whole, temp_frac]
	return {
		"weather": label,
		"weather_state": shown,
		"season": season,
	}


# ==============================================================================
# SYSTEMIC BRIDGE 1: LIVE C++ MatterSim WEATHER COUPLING
# ==============================================================================

## Couples current weather directly into a live C++ `MatterSim` grid!
##   - Performs genuine column-by-column sky-occlusion detection so solid overhead roofs shelter
##     interior hearths & fires while open-sky surfaces take full rain, snow chill & wind!
##   - Heavy `rain` / `storm` drops `water` cells onto open-sky columns & cools/quenches open-sky fires
##     until extinguished (`fire -> 0`, `T` drops), while sheltered roofed fires stay dry & burning!
##   - Freezing `snow` / `blizzard` cools open-sky surfaces and freezes open-sky `water` into `ice`.
##   - High wind (`wind_speed_dkts >= 150`) advects open-sky fire heat & ember bias downwind!
func apply_to_matter_sim(
	sim: Object,
	mat_ids: Dictionary,
	bounds_min: Vector3i,
	bounds_max: Vector3i,
	steps: int = 12,
	step_dt: float = 0.05,
	weather_override: Dictionary = {}
) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "null_matter_sim"}
	var w_state := String(weather_override.get("weather_state", weather_state))
	var precip := int(weather_override.get("precipitation_bps", precipitation_bps))
	var w_dkts := int(weather_override.get("wind_speed_dkts", wind_speed_dkts))
	var w_az := int(weather_override.get("wind_azimuth_deg", wind_azimuth_deg))
	var temp_dc := int(weather_override.get("ambient_temp_dc", ambient_temp_dc))
	var sub_blocked := bool(weather_override.get("surface_precipitation_blocked", surface_precipitation_blocked))
	if sub_blocked:
		precip = 0

	var ambient_c := float(temp_dc) / 10.0
	if sim.has_method(&"set_ambient"):
		sim.call(&"set_ambient", ambient_c)

	var id_water := int(mat_ids.get("water", 9))
	var id_ice := int(mat_ids.get("ice", 10))
	var id_fire := int(mat_ids.get("fire", 15))
	var id_smoke := int(mat_ids.get("smoke", 16))
	var id_steam := int(mat_ids.get("steam", 11))
	var id_wood := int(mat_ids.get("wood", 4))
	var id_thatch := int(mat_ids.get("thatch", 5))
	var id_foliage := int(mat_ids.get("foliage", 6))
	var id_char := int(mat_ids.get("char", 17))
	var id_stone := int(mat_ids.get("stone", 1))
	var id_dirt := int(mat_ids.get("dirt", 2))
	var id_plaster := int(mat_ids.get("plaster", 3))
	var id_iron := int(mat_ids.get("iron", 7))
	var id_glass := int(mat_ids.get("glass", 8))

	var non_solid_ids := {0: true, id_fire: true, id_smoke: true, id_steam: true, id_water: true}
	var roof_inert_ids := {id_stone: true, id_dirt: true, id_plaster: true, id_iron: true, id_glass: true}
	var fuel_ids := {id_wood: true, id_thatch: true, id_foliage: true, id_char: true}

	# Downwind integer step (wind FROM w_az -> blows TOWARD (-sin(w_az), +cos(w_az)))
	var dw_xm := -sin_milli(w_az)
	var dw_zm := cos_milli(w_az)
	var dw_x := 1 if dw_xm >= 380 else (-1 if dw_xm <= -380 else 0)
	var dw_z := 1 if dw_zm >= 380 else (-1 if dw_zm <= -380 else 0)
	if dw_x == 0 and dw_z == 0:
		dw_z = 1

	var is_liquid_precip := (w_state == "rain" or w_state == "storm") and precip > 0
	var is_frozen_precip := (w_state == "snow" or w_state == "blizzard") and precip > 0

	var water_dropped := 0
	var ice_frozen := 0
	var downwind_transfers := 0
	var open_cols := 0
	var sheltered_cols := 0

	# Precompute per-column overhead roof height `roof_map[key] = roof_y` (-1 means open sky!)
	var roof_map: Dictionary = {}
	for z in range(bounds_min.z, bounds_max.z + 1):
		for x in range(bounds_min.x, bounds_max.x + 1):
			var roof_y := -1
			for y in range(bounds_max.y, bounds_min.y + 1, -1):
				var m := int(sim.call(&"get_cell", Vector3i(x, y, z)))
				if non_solid_ids.has(m):
					continue
				# A solid voxel is a sheltering roof if there is an interior cavity (air/fire/smoke) beneath it!
				var below1 := int(sim.call(&"get_cell", Vector3i(x, y - 1, z)))
				var below2 := int(sim.call(&"get_cell", Vector3i(x, y - 2, z))) if (y - 2 >= bounds_min.y) else below1
				if (roof_inert_ids.has(m) or fuel_ids.has(m)) and (non_solid_ids.has(below1) or non_solid_ids.has(below2)):
					roof_y = y
				break
			roof_map[Vector2i(x, z)] = roof_y
			if roof_y >= 0:
				sheltered_cols += 1
			else:
				open_cols += 1

	var n_steps := maxi(1, steps)
	var eid := RealmRng.hash_string("%s:matter" % biome_id)
	for step_i in n_steps:
		# A) Open-sky rain / storm quenching & water deposition (strictly blocked under roof_y!)
		if is_liquid_precip:
			var cool_ratio := clampf(0.28 + (float(precip) / 10000.0) * 0.42, 0.25, 0.72)
			for z in range(bounds_min.z, bounds_max.z + 1):
				for x in range(bounds_min.x, bounds_max.x + 1):
					var roof_y := int(roof_map[Vector2i(x, z)])
					var min_exposed_y := (roof_y + 1) if roof_y >= 0 else bounds_min.y
					var top_solid_y := bounds_min.y
					for y in range(bounds_max.y, min_exposed_y - 1, -1):
						var pos := Vector3i(x, y, z)
						var m := int(sim.call(&"get_cell", pos))
						var t_c := float(sim.call(&"get_temperature", pos))
						if m == id_fire:
							# Rain extinguishes open-sky flames and converts to cooling water/steam!
							var douse_mat := id_water if (step_i < n_steps - 2 and y <= bounds_max.y - 2) else 0
							sim.call(&"set_cell", pos, douse_mat, false)
							sim.call(&"set_temperature", pos, maxf(ambient_c, lerpf(t_c, ambient_c, cool_ratio)))
							if douse_mat == id_water:
								water_dropped += 1
						elif fuel_ids.has(m):
							top_solid_y = maxi(top_solid_y, y)
							if t_c > ambient_c + 15.0:
								var cooled := lerpf(t_c, ambient_c, cool_ratio)
								if precip >= 4500 and (step_i >= 2 or cooled < 220.0):
									# Rain-soaked open-sky fuel arrests C++ combustion flag cleanly into damp char/wood!
									sim.call(&"set_cell", pos, id_char if t_c >= 240.0 else m, true)
									cooled = minf(cooled, maxf(ambient_c + 20.0, t_c * 0.42))
								sim.call(&"set_temperature", pos, cooled)
						elif non_solid_ids.has(m):
							# Rain curtain cools hot open-sky air/smoke/steam above quenched flames!
							if t_c > ambient_c + 20.0:
								sim.call(&"set_temperature", pos, lerpf(t_c, ambient_c, cool_ratio))
						else:
							top_solid_y = maxi(top_solid_y, y)
							if t_c > ambient_c + 25.0:
								sim.call(&"set_temperature", pos, lerpf(t_c, ambient_c, cool_ratio * 0.65))

					# Deterministic open-sky raindrop spawning onto exposed surface (or roof exterior)
					var drop_y := mini(bounds_max.y - 1, top_solid_y + 1)
					if roof_y >= 0:
						drop_y = mini(bounds_max.y - 1, roof_y + 1)
					var col_key := (x * 73 + z * 199 + step_i * 31)
					var roll := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_TRV_WEATHER, col_key, step_i, 0, BPS_SCALE - 1)
					if roll < (precip / 4) and drop_y >= min_exposed_y and int(sim.call(&"get_cell", Vector3i(x, drop_y, z))) == 0:
						sim.call(&"set_cell", Vector3i(x, drop_y, z), id_water, false)
						sim.call(&"set_temperature", Vector3i(x, drop_y, z), maxf(2.0, ambient_c))
						water_dropped += 1

		# B) Open-sky snow / blizzard cooling & water -> ice freezing
		elif is_frozen_precip and temp_dc <= 0:
			for z in range(bounds_min.z, bounds_max.z + 1):
				for x in range(bounds_min.x, bounds_max.x + 1):
					var roof_y := int(roof_map[Vector2i(x, z)])
					var min_exposed_y := (roof_y + 1) if roof_y >= 0 else bounds_min.y
					for y in range(min_exposed_y, bounds_max.y + 1):
						var pos := Vector3i(x, y, z)
						var m := int(sim.call(&"get_cell", pos))
						if m == id_water:
							sim.call(&"set_cell", pos, id_ice, true)
							sim.call(&"set_temperature", pos, ambient_c)
							ice_frozen += 1
						elif m != 0:
							var t_c := float(sim.call(&"get_temperature", pos))
							if t_c > ambient_c:
								sim.call(&"set_temperature", pos, lerpf(t_c, ambient_c, 0.22))

		# C) High Wind downwind convective heat & ember bias (open-sky cells when not torrential rain!)
		if w_dkts >= 150 and not sub_blocked and (not is_liquid_precip or precip < 5000):
			var wind_boost := clampf(float(w_dkts - 120) / 180.0, 0.15, 1.45)
			var heat_injects: Array[Dictionary] = []
			for z in range(bounds_min.z, bounds_max.z + 1):
				for x in range(bounds_min.x, bounds_max.x + 1):
					var roof_y := int(roof_map[Vector2i(x, z)])
					var min_exposed_y := (roof_y + 1) if roof_y >= 0 else bounds_min.y
					for y in range(min_exposed_y, bounds_max.y):
						var pos := Vector3i(x, y, z)
						var m := int(sim.call(&"get_cell", pos))
						var t_c := float(sim.call(&"get_temperature", pos))
						if m == id_fire or t_c >= 280.0:
							var tx := x + dw_x
							var tz := z + dw_z
							if tx >= bounds_min.x and tx <= bounds_max.x and tz >= bounds_min.z and tz <= bounds_max.z:
								var dst_roof := int(roof_map[Vector2i(tx, tz)])
								if dst_roof < 0 or y >= dst_roof:
									heat_injects.append({
										"pos": Vector3i(tx, y, tz),
										"up": Vector3i(tx, mini(bounds_max.y, y + 1), tz),
										"temp": minf(860.0, maxf(t_c * 0.72, 220.0 + 180.0 * wind_boost)),
										"ember": (precip < 1500 and m == id_fire),
									})
			for hi: Dictionary in heat_injects:
				var dp: Vector3i = hi["pos"]
				var cur_t := float(sim.call(&"get_temperature", dp))
				var nt := maxf(cur_t, float(hi["temp"]))
				sim.call(&"set_temperature", dp, nt)
				var up: Vector3i = hi["up"]
				sim.call(&"set_temperature", up, maxf(float(sim.call(&"get_temperature", up)), nt * 0.85))
				if bool(hi["ember"]) and int(sim.call(&"get_cell", dp)) == 0:
					sim.call(&"set_cell", dp, id_fire, false)
				downwind_transfers += 1

		sim.call(&"step", step_dt)

	# Probe final open-sky vs sheltered fire & peak temperatures
	var open_fire := 0
	var sheltered_fire := 0
	var open_max_t := -999.0
	var sheltered_max_t := -999.0
	for z in range(bounds_min.z, bounds_max.z + 1):
		for x in range(bounds_min.x, bounds_max.x + 1):
			var roof_y := int(roof_map[Vector2i(x, z)])
			for y in range(bounds_min.y, bounds_max.y + 1):
				var pos := Vector3i(x, y, z)
				var m := int(sim.call(&"get_cell", pos))
				var t_c := float(sim.call(&"get_temperature", pos))
				var is_sheltered := (roof_y >= 0 and y < roof_y)
				if is_sheltered:
					if m == id_fire:
						sheltered_fire += 1
					if is_finite(t_c) and t_c > sheltered_max_t:
						sheltered_max_t = t_c
				else:
					if m == id_fire:
						open_fire += 1
					if is_finite(t_c) and t_c > open_max_t:
						open_max_t = t_c

	return {
		"ok": true,
		"steps": n_steps,
		"weather_state": w_state,
		"ambient_c": snappedf(ambient_c, 0.1),
		"wind_downwind_dir": Vector2i(dw_x, dw_z),
		"open_sky_columns": open_cols,
		"sheltered_columns": sheltered_cols,
		"water_cells_dropped": water_dropped,
		"ice_cells_frozen": ice_frozen,
		"downwind_heat_transfers": downwind_transfers,
		"open_fire_cells": open_fire,
		"sheltered_fire_cells": sheltered_fire,
		"open_max_temp_c": snappedf(open_max_t, 0.1),
		"sheltered_max_temp_c": snappedf(sheltered_max_t, 0.1),
	}


# ==============================================================================
# SYSTEMIC BRIDGE 2: PLAYER NeedsSim (`wet_cold`) EXPOSURE
# ==============================================================================

## Applies current weather exposure to `needs` for a specific `player_slot` (multiplayer-safe, 0 singletons!).
## `exposure`: {sheltered: bool, roof_factor_bps: int, near_hearth: bool, hearth_strength: float,
##              in_water: bool, submersion: float, insulation: float}
func apply_to_needs_sim(
	needs: NeedsSim,
	player_slot: int,
	dt: float,
	exposure: Dictionary = {}
) -> Dictionary:
	if needs == null or not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_needs_or_slot"}

	var slot_roof := get_slot_shelter(player_slot)
	if exposure.has("roof_factor_bps"):
		slot_roof = BPS_SCALE if surface_precipitation_blocked else clampi(int(exposure["roof_factor_bps"]), 0, BPS_SCALE)
	elif exposure.has("sheltered"):
		slot_roof = BPS_SCALE if (bool(exposure["sheltered"]) or surface_precipitation_blocked) else 0
	slot_shelter_bps[str(player_slot)] = slot_roof

	var is_sheltered := surface_precipitation_blocked or slot_roof >= 8000
	var open_frac := 0.0 if is_sheltered else clampf(float(BPS_SCALE - slot_roof) / float(BPS_SCALE), 0.0, 1.0)
	var base_temp_c := float(ambient_temp_dc) / 10.0

	var rain_amt := 0.0
	if not is_sheltered:
		if weather_state == "rain" or weather_state == "storm":
			rain_amt = clampf((float(precipitation_bps) / float(BPS_SCALE)) * open_frac, 0.0, 1.0)
		elif weather_state == "snow" or weather_state == "blizzard":
			# Driving snow wets cloaks & chills strongly when exposed
			rain_amt = clampf((float(precipitation_bps) / float(BPS_SCALE)) * 0.45 * open_frac, 0.0, 1.0)

	var wind_chill := 0.0
	if not is_sheltered:
		var wind_kts := float(wind_speed_dkts) / 10.0
		var chill_mult := 1.45 if (weather_state == "blizzard") else (1.15 if weather_state == "storm" else 0.75)
		wind_chill = clampf((wind_kts / 12.0) * chill_mult * open_frac, 0.0, 6.0)

	var near_hearth := bool(exposure.get("near_hearth", false))
	var hearth_strength := float(exposure.get("hearth_strength", 1.2 if near_hearth else 0.0))
	var eff_temp_c := (maxf(base_temp_c + 7.5, 18.0) if near_hearth else (base_temp_c + 5.0)) if is_sheltered else base_temp_c

	var env := {
		"in_water": bool(exposure.get("in_water", false)),
		"submersion": float(exposure.get("submersion", 0.0)),
		"rain": rain_amt,
		"ambient_temp_c": eff_temp_c,
		"near_hearth": near_hearth,
		"hearth_strength": hearth_strength,
		"wind_chill": wind_chill,
		"insulation": float(exposure.get("insulation", 0.15)),
	}
	var st := needs.tick_slot(player_slot, dt, env)
	return {
		"ok": true,
		"player_slot": player_slot,
		"sheltered": is_sheltered,
		"roof_factor_bps": slot_roof,
		"applied_env": env,
		"needs_state": st.duplicate(true),
	}


# ==============================================================================
# SYSTEMIC BRIDGE 3: SAILING WIND ADAPTER (SailingNavalSim)
# ==============================================================================

## Maps exact deterministic wind azimuth & speed into `SailingNavalSim` wind heading & knots.
func to_sailing_wind(weather_override: Dictionary = {}) -> Dictionary:
	var az := posmod(int(weather_override.get("wind_azimuth_deg", wind_azimuth_deg)), 360)
	var dkts := clampi(int(weather_override.get("wind_speed_dkts", wind_speed_dkts)), 0, 600)
	var vis := clampi(int(weather_override.get("visibility_m", visibility_m)), 12, 800)
	var w_st := String(weather_override.get("weather_state", weather_state))
	var speed_kts := snappedf(clampf(float(dkts) / 10.0, 0.0, 60.0), 0.1)
	var gust_kts := snappedf(clampf(speed_kts * (1.35 if w_st in ["storm", "blizzard", "sandstorm"] else 1.12), 0.0, 60.0), 0.1)
	var sea_state := "calm"
	if dkts >= 260:
		sea_state = "gale"
	elif dkts >= 165:
		sea_state = "rough"
	elif dkts >= 85:
		sea_state = "chop"
	return {
		"wind_from_deg": float(az),
		"wind_speed_kts": speed_kts,
		"gust_kts": gust_kts,
		"wind_speed_dkts": dkts,
		"wind_azimuth_deg": az,
		"visibility_m": vis,
		"sea_state": sea_state,
		"weather_state": w_st,
	}


func apply_to_sailing_sim(sailing: SailingNavalSim, weather_override: Dictionary = {}) -> Dictionary:
	if sailing == null:
		return {"ok": false, "error": "null_sailing_sim"}
	var w := to_sailing_wind(weather_override)
	var res := sailing.set_wind(float(w["wind_from_deg"]), float(w["wind_speed_kts"]))
	w["ok"] = bool(res.get("ok", false))
	return w


# ==============================================================================
# SYSTEMIC BRIDGE 4: FARMING SOIL MOISTURE & SANDSTORM DUNE DRIFT
# ==============================================================================

## Couples active weather to `FarmingFishingSim` crop soil moisture & `PoiRegistry` `migrating_dunes`!
##   - Rain hydrates crop plots; `heatwave` accelerates evaporation & dries soil.
##   - `sandstorm` sharply accelerates `migrating_dunes` bury progression on desert caravan POIs,
##     whereas `clear` desert calm advances only minimal wind creep.
@warning_ignore("integer_division")
func apply_to_crops_and_dunes(
	farming: FarmingFishingSim = null,
	player_slots: Array = [],
	poi_registry: PoiRegistry = null,
	dune_poi_instance_id: int = 0,
	days: int = 1,
	weather_override: Dictionary = {}
) -> Dictionary:
	var n_days := maxi(1, days)
	var w_st := String(weather_override.get("weather_state", weather_state))
	var precip := int(weather_override.get("precipitation_bps", precipitation_bps))
	var temp_dc := int(weather_override.get("ambient_temp_dc", ambient_temp_dc))
	var w_dkts := int(weather_override.get("wind_speed_dkts", wind_speed_dkts))
	var s_name := String(weather_override.get("season", season)).to_lower()
	var sub_blocked := bool(weather_override.get("surface_precipitation_blocked", surface_precipitation_blocked))
	if sub_blocked:
		precip = 0

	var farm_results: Dictionary = {}
	if farming != null:
		var rain_f := clampf(float(precip) / float(BPS_SCALE), 0.0, 1.0) if (w_st == "rain" or w_st == "storm") else 0.0
		var temp_c := float(temp_dc) / 10.0
		if w_st == "heatwave":
			temp_c = maxf(temp_c, 38.0)
			rain_f = 0.0
		var frost_flag := (w_st == "snow" or w_st == "blizzard" or temp_dc <= 0)
		var blight_p := 0.25 if (w_st == "fog" and climate_band == "wetland_coastal") else 0.0
		var farm_weather := {
			"rain": rain_f,
			"temp_c": temp_c,
			"frost": frost_flag,
			"blight_pressure": blight_p,
		}
		var sorted_slots: Array[int] = []
		for sv: Variant in player_slots:
			if is_valid_slot(sv):
				var si := int(sv)
				if not (si in sorted_slots):
					sorted_slots.append(si)
		sorted_slots.sort()
		for slot: int in sorted_slots:
			var slot_events: Array = []
			for d_i in n_days:
				var tick_res := farming.tick_farm_day(slot, day + d_i, s_name, farm_weather)
				if tick_res.get("events") is Array:
					slot_events.append_array(tick_res["events"] as Array)
			var st := farming.state_of(slot)
			var moistures := {}
			var plots: Dictionary = st.get("plots", {})
			for pk: Variant in plots.keys():
				var p: Dictionary = plots[pk]
				moistures[String(pk)] = snappedf(float(p.get("soil_moisture", 0.0)), 0.001)
			farm_results[str(slot)] = {
				"plot_moistures": moistures,
				"events_count": slot_events.size(),
			}

	var dune_result := {}
	if dune_poi_instance_id != 0:
		var pk := str(dune_poi_instance_id)
		var start_bps := int(dune_bury_bps.get(pk, -1))
		if start_bps < 0:
			if poi_registry != null and poi_registry.instances.has(pk):
				var inst: Dictionary = poi_registry.instances[pk]
				start_bps = clampi(int(round(float(inst.get("dune_bury_depth", 0.25)) * float(BPS_SCALE))), 0, BPS_SCALE)
			else:
				start_bps = 2500

		# Daily fixed-point dune drift increment (basis points)
		var daily_drift_bps := 0
		if not sub_blocked:
			if w_st == "sandstorm":
				daily_drift_bps = clampi(1200 + (w_dkts * 4), 1400, 2600)
			elif w_st == "storm":
				daily_drift_bps = clampi(500 + (w_dkts * 2), 500, 1100)
			elif w_st == "heatwave":
				daily_drift_bps = clampi(120 + (w_dkts / 3), 120, 260)
			else:
				daily_drift_bps = clampi(40 + (w_dkts / 5), 40, 140)

		var end_bps := clampi(start_bps + daily_drift_bps * n_days, 0, BPS_SCALE)
		dune_bury_bps[pk] = end_bps
		var end_depth := snappedf(float(end_bps) / float(BPS_SCALE), 0.0001)
		var reachable: Array[String] = BacklogPoisBuilder.reachable_caravan_chests(end_depth)

		if poi_registry != null and poi_registry.instances.has(pk):
			(poi_registry.instances[pk] as Dictionary)["dune_bury_depth"] = end_depth

		dune_result = {
			"poi_instance_id": dune_poi_instance_id,
			"start_bury_bps": start_bps,
			"end_bury_bps": end_bps,
			"delta_bury_bps": end_bps - start_bps,
			"dune_bury_depth": end_depth,
			"reachable_chests": reachable,
		}

	return {
		"ok": true,
		"days": n_days,
		"weather_state": w_st,
		"farming": farm_results,
		"dunes": dune_result,
	}


# ==============================================================================
# SYSTEMIC BRIDGE 5: SEVERE WEATHER SURFACING (NoticeFeed)
# ==============================================================================

## Emits per-slot severe weather alerts (`blizzard`, `storm`, `sandstorm`, `heatwave`) through `NoticeFeed`.
## Uses canonical `data/surfacing/channels.json` event keys (`event.Flood` for storm, `event.ThreatEscalated`
## for immediate severe weather hazards, and optional `event.Drought` arrival digest for heatwaves).
@warning_ignore("integer_division")
func emit_severe_weather_notices(
	feed: NoticeFeed,
	player_slots: Array,
	ctx: Dictionary = {}
) -> Dictionary:
	if feed == null:
		return {"ok": false, "error": "null_notice_feed", "emitted": false, "dispatched": {}}
	var w_st := String(ctx.get("weather_state", weather_state))
	if not is_severe_weather(w_st):
		return {"ok": true, "emitted": false, "reason": "not_severe", "weather_state": w_st, "dispatched": {}}

	var meta := get_biome_meta(biome_id)
	var bname := String(meta["name"])
	var t_whole := ambient_temp_dc / 10
	var t_frac := absi(ambient_temp_dc % 10)
	var t_sign := "-" if (ambient_temp_dc < 0 and t_whole == 0) else ""
	var kts_whole := wind_speed_dkts / 10
	var kts_frac := wind_speed_dkts % 10

	var event_kind := "event.ThreatEscalated"
	var alert_text := ""
	match w_st:
		"storm":
			event_kind = "event.Flood"
			alert_text = "Severe Storm in %s: torrential rain (%d%%), winds %d.%d kt, visibility %d m — open flames quenching." % [
				bname, precipitation_bps / 100, kts_whole, kts_frac, visibility_m]
		"blizzard":
			event_kind = "event.ThreatEscalated"
			alert_text = "Blizzard Warning in %s: %s%d.%d°C whiteout, gales %d.%d kt, visibility %d m — seek roofed hearth." % [
				bname, t_sign, t_whole, t_frac, kts_whole, kts_frac, visibility_m]
		"sandstorm":
			event_kind = "event.ThreatEscalated"
			alert_text = "Sandstorm Surge in %s: blinding grit (visibility %d m), winds %d.%d kt — desert dunes shifting." % [
				bname, visibility_m, kts_whole, kts_frac]
		"heatwave":
			event_kind = "event.ThreatEscalated"
			alert_text = "Scorching Heatwave in %s: %s%d.%d°C dry air — crop soil parching rapidly." % [
				bname, t_sign, t_whole, t_frac]

	var sorted_slots: Array[int] = []
	for sv: Variant in player_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in sorted_slots):
				sorted_slots.append(si)
	sorted_slots.sort()

	last_event_id += 1
	var ev_id := last_event_id
	var setl_id := int(ctx.get("settlement_id", 1))
	var now_ms := int(ctx.get("now_ms", current_tick * 1000 + transition_count * 5000))
	var dispatched := {}

	for slot: int in sorted_slots:
		if not feed.has_slot(slot):
			feed.register_slot(slot)
		var push_ctx := {
			"event_id": ev_id,
			"settlement_id": setl_id,
			"player_settlement_id": setl_id,
			"in_settlement": true,
			"toast_when_override": true,
			"tick": current_tick,
			"now_ms": now_ms,
			"importance": 0.92,
			"player_caused": false,
			"text": alert_text,
		}
		var res := feed.push_event(slot, event_kind, push_ctx)
		if w_st == "heatwave" and bool(ctx.get("emit_drought_digest", false)):
			feed.push_event(slot, "event.Drought", push_ctx)
		dispatched[str(slot)] = {
			"ok": bool(res.get("ok", false)),
			"routed": String(res.get("routed", "")),
			"event_kind": event_kind,
			"event_id": ev_id,
			"text": alert_text,
		}

	return {
		"ok": true,
		"emitted": not sorted_slots.is_empty(),
		"weather_state": w_st,
		"event_kind": event_kind,
		"event_id": ev_id,
		"dispatched": dispatched,
	}


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 FORMAT-3 .RLMSAV PERSISTENCE
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless $i64-safe state export (ZERO `var_to_bytes`; uses `export_state_dict` / `import_state_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"climate_epoch_id": climate_epoch_id,
		"current_tick": current_tick,
		"day": day,
		"hour": hour,
		"minute": minute,
		"season_index": season_index,
		"season": season,
		"biome_id": biome_id,
		"climate_band": climate_band,
		"surface_precipitation_blocked": surface_precipitation_blocked,
		"weather_state": weather_state,
		"prev_weather_state": prev_weather_state,
		"weather_duration_ticks": weather_duration_ticks,
		"transition_count": transition_count,
		"wind_speed_dkts": wind_speed_dkts,
		"wind_azimuth_deg": wind_azimuth_deg,
		"wind_vec_x_milli": wind_vec_x_milli,
		"wind_vec_y_milli": wind_vec_y_milli,
		"wind_vec_z_milli": wind_vec_z_milli,
		"ambient_temp_dc": ambient_temp_dc,
		"precipitation_bps": precipitation_bps,
		"visibility_m": visibility_m,
		"sheltered_roof_factor": sheltered_roof_factor,
		"cloud_coverage_bps": cloud_coverage_bps,
		"humidity_bps": humidity_bps,
		"lightning_risk_bps": lightning_risk_bps,
		"dune_drift_rate_bps": dune_drift_rate_bps,
		"last_event_id": last_event_id,
		"manual_override_active": _manual_override_active,
		"knob_variability_bps": clampi(int(round(knob_variability * float(BPS_SCALE))), 0, 20000),
		"knob_severity_bps": clampi(int(round(knob_severity * float(BPS_SCALE))), 0, 20000),
		"knob_biome_specials": knob_biome_specials,
		"knob_seasons": knob_seasons,
		"knob_start_season": knob_start_season,
		"systems_weather_enabled": systems_weather_enabled,
		"locked_season_index": _locked_season_index,
		"season_offset": _season_offset,
		"slot_shelter_bps": slot_shelter_bps.duplicate(true),
		"dune_bury_bps": dune_bury_bps.duplicate(true),
		"weather_history": weather_history.duplicate(true),
	}
	if ground_soak_bps != 0:
		body["ground_soak_bps"] = ground_soak_bps
	if ground_snow_bps != 0:
		body["ground_snow_bps"] = ground_snow_bps
	if ground_ice_bps != 0:
		body["ground_ice_bps"] = ground_ice_bps
	if ground_pass_bps != 0:
		body["ground_pass_bps"] = ground_pass_bps
	if ground_river_bps != 0:
		body["ground_river_bps"] = ground_river_bps
	if land_id != "" and land_id != biome_id:
		body["land_id"] = land_id
	if not land_grounds.is_empty():
		body["land_grounds"] = land_grounds.duplicate(true)
	if not sky_days.is_empty():
		var rows := {}
		for sd: int in sky_days:
			rows[str(sd)] = (sky_days[sd] as Array).duplicate()
		body["sky_days"] = rows
	if dry_spell:
		body["dry_spell"] = true
		body["dry_since"] = dry_since
	if land_turn_tick != 0:
		body["land_turn_tick"] = land_turn_tick
	if not is_equal_approx(knob_consequences, 1.0):
		body["knob_consequences_bps"] = clampi(int(round(knob_consequences * float(BPS_SCALE))), 0, 20000)
	if not is_equal_approx(knob_quirk_intensity, 1.0):
		body["knob_quirk_intensity_bps"] = clampi(int(round(knob_quirk_intensity * float(BPS_SCALE))), 0, 20000)
	if knob_dynamic_overlays:
		body["knob_dynamic_overlays"] = true
	if not dynamic_overlays.is_empty():
		body["dynamic_overlays"] = dynamic_overlays.duplicate(true)
	return RealmRng.sealed(body, "checksum_sha256") if include_checksum else body


## Transactional state restore: validates format, schema version, checksum, and field types before mutating!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "weather_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_weather_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_weather_schema_version"}
	var ws_in := String(d.get("weather_state", ""))
	if not (ws_in in WEATHER_STATES):
		return {"ok": false, "error": "invalid_weather_state:%s" % ws_in}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	# Validate all required integer fields before mutating live state
	for ik: String in [
		"world_seed", "climate_epoch_id", "current_tick", "day", "hour", "minute",
		"season_index", "weather_duration_ticks", "transition_count",
		"wind_speed_dkts", "wind_azimuth_deg", "wind_vec_x_milli", "wind_vec_y_milli", "wind_vec_z_milli",
		"ambient_temp_dc", "precipitation_bps", "visibility_m", "sheltered_roof_factor",
		"cloud_coverage_bps", "humidity_bps", "lightning_risk_bps", "dune_drift_rate_bps", "last_event_id",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	# Commit transactionally
	world_seed = int(d["world_seed"])
	climate_epoch_id = int(d["climate_epoch_id"])
	current_tick = int(d["current_tick"])
	day = int(d["day"])
	hour = int(d["hour"])
	minute = int(d["minute"])
	season_index = clampi(int(d["season_index"]), 0, 3)
	season = SEASONS[season_index]
	biome_id = String(d.get("biome_id", "temperate_meadow"))
	climate_band = String(d.get("climate_band", "temperate"))
	surface_precipitation_blocked = bool(d.get("surface_precipitation_blocked", false))
	weather_state = ws_in
	prev_weather_state = String(d.get("prev_weather_state", ws_in))
	weather_duration_ticks = int(d["weather_duration_ticks"])
	transition_count = int(d["transition_count"])
	wind_speed_dkts = int(d["wind_speed_dkts"])
	wind_azimuth_deg = posmod(int(d["wind_azimuth_deg"]), 360)
	wind_vec_x_milli = int(d["wind_vec_x_milli"])
	wind_vec_y_milli = int(d["wind_vec_y_milli"])
	wind_vec_z_milli = int(d["wind_vec_z_milli"])
	ambient_temp_dc = int(d["ambient_temp_dc"])
	precipitation_bps = int(d["precipitation_bps"])
	visibility_m = int(d["visibility_m"])
	sheltered_roof_factor = int(d["sheltered_roof_factor"])
	cloud_coverage_bps = int(d["cloud_coverage_bps"])
	humidity_bps = int(d["humidity_bps"])
	lightning_risk_bps = int(d["lightning_risk_bps"])
	dune_drift_rate_bps = int(d["dune_drift_rate_bps"])
	last_event_id = int(d["last_event_id"])
	ground_soak_bps = clampi(int(d.get("ground_soak_bps", 0)), 0, BPS_SCALE)      # older saves: a dry road
	ground_snow_bps = clampi(int(d.get("ground_snow_bps", 0)), 0, BPS_SCALE)
	ground_ice_bps = clampi(int(d.get("ground_ice_bps", 0)), 0, BPS_SCALE)
	ground_pass_bps = clampi(int(d.get("ground_pass_bps", 0)), 0, BPS_SCALE)
	ground_river_bps = clampi(int(d.get("ground_river_bps", 0)), 0, BPS_SCALE)
	dry_spell = bool(d.get("dry_spell", false))
	sky_days.clear()
	if d.get("sky_days") is Dictionary:
		for sk: Variant in (d["sky_days"] as Dictionary):
			var sr: Variant = (d["sky_days"] as Dictionary)[sk]
			if String(sk).is_valid_int() and sr is Array and (sr as Array).size() == 3 and (sr as Array)[0] is String and (sr as Array)[1] is int \
					and (sr as Array)[2] is int and sky_days.size() < SKY_DAYS_KEPT:
				sky_days[int(String(sk))] = [String((sr as Array)[0]), clampi(int((sr as Array)[1]), 0, 24), clampi(int((sr as Array)[2]), 0, 24)]
	dry_since = clampi(int(d.get("dry_since", 0)), 0, current_tick) if dry_spell else 0
	land_id = String(d.get("land_id", "" if surface_precipitation_blocked else biome_id))
	if land_id != "" and not has_biome(land_id):
		land_id = ""
	land_turn_tick = clampi(int(d.get("land_turn_tick", 0)), 0, current_tick + LAND_TURN_TICKS)
	land_grounds.clear()
	if d.get("land_grounds") is Dictionary:
		for lk: Variant in (d["land_grounds"] as Dictionary):
			var lr: Variant = (d["land_grounds"] as Dictionary)[lk]
			if has_biome(String(lk)) and lr is Array and (lr as Array).size() == 5 and (lr as Array).all(func(x: Variant) -> bool: return x is int):
				var g := lr as Array
				land_grounds[String(lk)] = [clampi(int(g[0]), 0, BPS_SCALE), clampi(int(g[1]), 0, BPS_SCALE), clampi(int(g[2]), 0, BPS_SCALE),
					clampi(int(g[3]), 0, BPS_SCALE), clampi(int(g[4]), 0, current_tick)]
	knob_consequences = clampf(float(int(d.get("knob_consequences_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 2.0)
	_manual_override_active = bool(d.get("manual_override_active", false))
	knob_variability = clampf(float(int(d.get("knob_variability_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 2.0)
	knob_severity = clampf(float(int(d.get("knob_severity_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 2.0)
	knob_biome_specials = bool(d.get("knob_biome_specials", true))
	knob_seasons = bool(d.get("knob_seasons", true))
	knob_quirk_intensity = clampf(float(int(d.get("knob_quirk_intensity_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 2.0)
	knob_dynamic_overlays = bool(d.get("knob_dynamic_overlays", false))
	var imp_ss := String(d.get("knob_start_season", "random")).strip_edges().to_lower()
	knob_start_season = imp_ss if (imp_ss in ["spring", "summer", "autumn", "winter", "random"]) else "random"
	systems_weather_enabled = bool(d.get("systems_weather_enabled", true))
	_locked_season_index = clampi(int(d.get("locked_season_index", 0)), 0, 3)
	_season_offset = posmod(int(d.get("season_offset", 0)), 4)

	dynamic_overlays.clear()
	if d.get("dynamic_overlays") is Dictionary:
		for ok_v: Variant in (d["dynamic_overlays"] as Dictionary).keys():
			var ov_v: Variant = (d["dynamic_overlays"] as Dictionary)[ok_v]
			if ov_v is Dictionary:
				dynamic_overlays[String(ok_v)] = (ov_v as Dictionary).duplicate(true)

	slot_shelter_bps.clear()
	if d.get("slot_shelter_bps") is Dictionary:
		for k: Variant in (d["slot_shelter_bps"] as Dictionary).keys():
			slot_shelter_bps[String(k)] = int((d["slot_shelter_bps"] as Dictionary)[k])

	dune_bury_bps.clear()
	if d.get("dune_bury_bps") is Dictionary:
		for k: Variant in (d["dune_bury_bps"] as Dictionary).keys():
			dune_bury_bps[String(k)] = int((d["dune_bury_bps"] as Dictionary)[k])

	weather_history.clear()
	if d.get("weather_history") is Array:
		for row_v: Variant in (d["weather_history"] as Array):
			if row_v is Dictionary:
				weather_history.append((row_v as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `WeatherClimateSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `TRVL` mixed chunk with shared section 255 + per-slot shelter sections, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
				slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": ThemeData.active_id(),
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-weather",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": transition_count,
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "weather_climate_state",
	}

	var trvl_sections: Array = []
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		trvl_sections.append(SaveGame.slot_section(s, {
			"player_slot": s,
			"roof_factor_bps": get_slot_shelter(s),
		}, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `WeatherClimateSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
## Rejects corrupt CRC, truncated envelopes, or invalid checksums without mutating `target_sim`.
static func unpack_format3_envelope(bytes: PackedByteArray, target_sim: WeatherClimateSim = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_TRVL_shared_section_255"}

	var staged := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var imp := staged.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	if target_sim != null:
		var apply_res := target_sim.import_state_dict(decoded[shared_key], true)
		if not bool(apply_res.get("ok", false)):
			return {"ok": false, "code": "apply_failed", "error": String(apply_res.get("error", "apply_failed"))}
		return {
			"ok": true,
			"sim": target_sim,
			"state_hash": target_sim.state_hash(),
			"header": env.get("header", {}),
		}

	return {
		"ok": true,
		"sim": staged,
		"state_hash": staged.state_hash(),
		"header": env.get("header", {}),
	}
