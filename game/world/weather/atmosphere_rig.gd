class_name AtmosphereRig
extends Node3D
## Reusable Forward+ 3D Visual Atmosphere, Sky, Fog, Lighting & Precipitation Rig for REALM: Living World.
##
## Applies any `WeatherClimateSim` snapshot directly to:
##   - `WorldEnvironment` (ProceduralSkyMaterial colors, exponential + volumetric fog, SSAO, Filmic
##     tonemap, weather-calibrated glow/bloom)
##   - Primary `DirectionalLight3D` sun/moon (elevation & azimuth by hour-of-day + season + weather)
##     and counter-fill hemisphere bounce `DirectionalLight3D`
##   - Canonical `RenderingServer` global shader parameters (`wind`, `wind_scroll`, `cloud_coverage`,
##     `cloud_offset`, `sun_dir`, `sky_zenith`, `sky_horizon`, `sky_sun`, `sky_night`)
##   - Deterministic lightweight 3D precipitation & mist visual cues (`MultiMeshInstance3D` rain streaks,
##     wind-swept snow flakes, sandstorm grit, and ground mist ribbons) seeded purely via `RealmRng`
##     and respecting an optional `shelter_aabb` so precipitation stays strictly outside roofed interiors.
##   - Clean zero-leak `teardown()` freeing every owned node & resource.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.
##
## DAY CLOCK. The rig owns the time of day that lights the world: `hour_of_day`, a float in 0..24. It is state of
## this rig (one per world scene), not of a player, and it only ever moves by the `delta` handed to `_process` /
## `advance_clock` (no wall-clock reads), so headless runs are repeatable.
##   - A snapshot whose tick sits exactly on midnight (the Chronicle tick of a journey only moves in whole days) or
##     that carries no time at all starts the clock at `start_hour` (08:30) and the rig runs it from there.
##   - A snapshot whose tick has a real time of day starts the clock at that time; later tick jumps that are not whole
##     days (a dev-console time skip) move the clock by the same amount.
##   - A snapshot with an authored hour (its "hour"/"minute" disagree with its own "tick", or it has an "hour" and no
##     "tick"), or a call to `set_hour(h, true)`, sets exactly that hour and HOLDS it until `resume_clock()`.
##   - While the clock runs, sun, sky and fog are re-applied at most every `RELIGHT_INTERVAL_S`; precipitation meshes
##     and wind/cloud globals are only rebuilt by `apply_snapshot`.
##   - LIVING CLOCK (WS4). `get_run_minutes()` is the total of game minutes this clock has RUN (advance_clock only:
##     never a snapshot jump or an authored hour). `LivingClock` (world/clock/living_clock.gd) reads it to move the
##     Chronicle with the sky, then calls `acknowledge_tick(tick)` so the next snapshot does not move the clock a
##     second time for minutes the clock itself already ran.

## Morning start of a new journey (08:30).
const DEFAULT_START_HOUR := 8.5
## Real minutes per game day: `time.day_length_min`, default 30 (GAME_PLAN 4, SIM_CONTRACT 1).
const DEFAULT_DAY_LENGTH_MIN := 30.0
const RELIGHT_INTERVAL_S := 1.0     # P1 perf (round six): was 0.25. The sun moves 0.2 deg a second at the default day;
                                     # each relight resets the sky's radiance, so four a second cost frames for nothing
## Smallest clock movement (game hours) worth a relight: 0.002 h = 7 game seconds.
const RELIGHT_HOUR_EPSILON := 0.002
const MINUTES_PER_DAY := 1440
const SUN_YAW_DAWN_DEG := 104.0
const SUN_YAW_DUSK_DEG := -104.0

## Current time of day, 0..24. Read it with `get_hour()`; write it with `set_hour()`.
var hour_of_day: float = DEFAULT_START_HOUR
var start_hour: float = DEFAULT_START_HOUR
var day_index: int = 0
var day_length_min: float = DEFAULT_DAY_LENGTH_MIN
## False stops the rig advancing the clock on its own (for an owner that drives `set_hour(h, false)` itself).
var clock_running: bool = true
## True while an authored hour is held (capture tools, `set_hour(h, true)`).
var clock_paused: bool = false

var _clock_started: bool = false
var _last_snap_tick: int = -1
## Game minutes the running clock has advanced (advance_clock only). Read by `LivingClock`.
var _run_minutes: float = 0.0
var _relight_accum: float = 0.0
var _lit_hour: float = -1.0

# Weather inputs of the last `apply_snapshot`, kept so the clock can relight without a new snapshot.
var _has_weather: bool = false
var _w_state: String = "clear"
var _season: String = "Spring"
var _set_day := false                    # this rig told DayLight the day of the year
var _vis_m: int = 800
var _is_sub: bool = false
var _sky_tint: Color = Color("#9cc8ee")
var _light_tint: Color = Color("#fff2d8")
var _biome_fog_dens: float = 0.0     # region biome looks (RegionBiomeLook.tint_snapshot): 0 = none, the rig as before
var _biome_fog_col: Color = Color("#c8d8e4")
## Cloud L fauna/weather: a snapshot with `tint_fade_s` > 0 (region on only) crossfades the four biome air values above
## over that many seconds instead of snapping; relit every TINT_STEP_S meanwhile. Absent = as before.
const TINT_STEP_S := 0.25
var _tint_from: Array = []
var _tint_to: Array = []
var _tint_t := 0.0
var _tint_s := 0.0
var _tint_acc := 0.0
## A turn of the weather he lives through (`turn_fade_s` on the snapshot; ValleyFront): the light, the sky and the fog go over from what
## showed to the new weather's, and what falls comes thicker by degrees. 0: at once, as before.
var _turn_from: Array = []
var _turn_t := 0.0
var _turn_s := 0.0
var _turn_acc := 0.0
var _turn_cov := Vector2.ZERO          # the cloud cover's shadow on the land, from and to
var _air_shown: Array = []             # what the last light was made of, in the order of _apply_lighting's blend
var _yaw_override_deg: float = NAN
var _apply_globals: bool = true

# Results of the last `_apply_lighting`, read by the telemetry.
var _key_elev_deg: float = 0.0
var _sun_alt_deg: float = 0.0
var _night_t: float = 0.0
var _sun_energy_now: float = 0.0
var _amb_energy_now: float = 0.0
## The light and air of the place under ground a player is in (a site dungeon kind's mood, data themes/.../moods.json:
## ambient, fog, vfog); {} keeps the common underground look. Read when the biome is an underground one.
var interior_mood: Dictionary = {}
var _fog_on_now: bool = false
var _fog_dens_now: float = 0.0
var _vfog_on_now: bool = false
var _vfog_dens_now: float = 0.0
var _shut_dim := 0.0                    # and how much less of the open sky falls on people in there
var _shut_in := 0.0                     # how far the weather's haze is kept out of what is seen (shut_in)
var _sky_top_now: Color = Color.BLACK
var _sky_hor_now: Color = Color.BLACK
var _sun_col_now: Color = Color.WHITE

var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var fill_light: DirectionalLight3D = null
var precip_root: Node3D = null

var _rain_mmi: MultiMeshInstance3D = null
var _snow_mmi: MultiMeshInstance3D = null
var _sand_mmi: MultiMeshInstance3D = null
var _mist_mmi: MultiMeshInstance3D = null

var _last_telemetry: Dictionary = {}
var _built: bool = false


func _ready() -> void:
	name = "AtmosphereRig"
	ensure_built()


func _exit_tree() -> void:
	if _set_day:
		DayLight.today = NAN                          # the world whose day it was is gone


func _process(delta: float) -> void:
	advance_clock(delta)
	if _tint_s > 0.0:
		_step_tint_fade(delta)
	if _turn_s > 0.0:
		_step_turn_fade(delta)


## One step of a turn of the weather, as often as the tints' own.
func _step_turn_fade(delta: float) -> void:
	_turn_t += delta
	_turn_acc += delta
	var k := turn_share()
	if _turn_acc < TINT_STEP_S and k < 1.0:
		return
	_turn_acc = 0.0
	_relight()
	_thicken(k)
	if _apply_globals:
		RenderingServer.global_shader_parameter_set(&"cloud_coverage", lerpf(_turn_cov.x, _turn_cov.y, k))
	if k >= 1.0:
		_turn_s = 0.0


## How far a turn of the weather has gone over, 0..1 (1: it is over).
func turn_share() -> float:
	return smoothstep(0.0, 1.0, clampf(_turn_t / _turn_s, 0.0, 1.0)) if _turn_s > 0.0 else 1.0


func _thicken(k: float) -> void:
	for mmi: MultiMeshInstance3D in [_rain_mmi, _snow_mmi, _sand_mmi, _mist_mmi]:
		if mmi != null and is_instance_valid(mmi) and mmi.multimesh != null:
			mmi.multimesh.visible_instance_count = -1 if k >= 1.0 else ceili(float(mmi.multimesh.instance_count) * k)


## One step of a biome air crossfade (see `tint_fade_s`): the tints and fog move along a smoothstep.
func _step_tint_fade(delta: float) -> void:
	_tint_t += delta
	var k := smoothstep(0.0, 1.0, clampf(_tint_t / maxf(_tint_s, 0.001), 0.0, 1.0))
	_sky_tint = (_tint_from[0] as Color).lerp(_tint_to[0] as Color, k)
	_light_tint = (_tint_from[1] as Color).lerp(_tint_to[1] as Color, k)
	_biome_fog_dens = lerpf(float(_tint_from[2]), float(_tint_to[2]), k)
	_biome_fog_col = (_tint_from[3] as Color).lerp(_tint_to[3] as Color, k)
	_tint_acc += delta
	if _tint_acc >= TINT_STEP_S or k >= 1.0:
		_tint_acc = 0.0
		_relight()
	if k >= 1.0:
		_tint_s = 0.0


## The biome air values shown now: [sky tint, light tint, fog density, fog colour] (tests).
func biome_air_now() -> Array:
	return [_sky_tint, _light_tint, _biome_fog_dens, _biome_fog_col]


# ------------------------------------------------------------------------------
# Day clock
# ------------------------------------------------------------------------------

## How far into night the light now is: 0 by day, 1 in full night (night_factor_for_hour at the last relight).
func get_night_factor() -> float:
	return _night_t


func get_hour() -> float:
	return hour_of_day


## Days gone by since this rig's clock started: 0 on the first day, +1 each time the hour passes midnight while the
## clock runs (advance_clock, or a snapshot tick that carries it over). An authored hour (`set_hour`, a snapshot
## with its own hour) never changes the day. `set_day()` restores it from a save.
func get_day() -> int:
	return day_index


func set_day(day: int) -> void:
	day_index = maxi(day, 0)


## The banner's words for the hour, by the light the sky has then (ValleyHud shows the same).
func get_time_of_day_label() -> String:
	return time_of_day_label_for_hour(hour_of_day)


static func time_of_day_label_for_hour(hour_f: float) -> String:
	var h := fposmod(DayLight.sun_hour(hour_f) + 0.0001, 24.0)      # the words are the light's
	if h >= 5.0 and h < 8.0:
		return "Early Dawn"
	if h >= 8.0 and h < 12.0:
		return "Crisp Morning"
	if h >= 12.0 and h < 15.0:
		return "High Sun"
	if h >= 15.0 and h < 17.5:
		return "Golden Afternoon"
	if h >= 17.5 and h < 19.25:
		return "Amber Dusk"                     # the golden light: golden_factor_for_hour has half gone by 19:15
	if h >= 19.25 and h < 20.9:
		return "Blue Dusk"                      # the half light, with the first stars: blue_factor_for_hour is out by 20:54
	return "Starlit Night"


## Sets the time of day and relights at once. `hold = true` (the default) freezes the clock there until
## `resume_clock()`: what a capture tool wants. `hold = false` lets it run on from `hour`.
## The mist and the rain's haze stay outside: 0 in the open, near 1 while every local eye is in a room that has its own daylight (RoomDaylight).
## `dim`: people have no baked shade as the walls have; under a roof by day they would stand in the light of the open street.
## What the weather is told to be does not change, only what is drawn.
func shut_in(k: float, dim := 0.0) -> void:
	k = clampf(k, 0.0, 1.0)
	if (is_equal_approx(k, _shut_in) and is_equal_approx(dim, _shut_dim)) or world_env == null or world_env.environment == null:
		return
	_shut_in = k
	_shut_dim = clampf(dim, 0.0, 1.0)
	world_env.environment.ambient_light_energy = _amb_energy_now * (1.0 - _shut_dim)
	world_env.environment.fog_density = _fog_dens_now * (1.0 - k)
	world_env.environment.volumetric_fog_density = _vfog_dens_now * (1.0 - k)


func set_hour(hour: float, hold: bool = true) -> void:
	hour_of_day = fposmod(hour, 24.0)
	clock_paused = hold
	_clock_started = true
	_relight()


## Total game minutes this clock has run (only `advance_clock` adds to it). Monotonic; never reset by snapshots.
func get_run_minutes() -> float:
	return _run_minutes


## Tells the clock that the world tick `tick` is already accounted for by the time it has run (the Chronicle was
## moved to follow it), so the next `apply_snapshot` carrying that tick does not move the hour again.
func acknowledge_tick(tick: int) -> void:
	_last_snap_tick = tick


func resume_clock() -> void:
	clock_paused = false


func is_clock_held() -> bool:
	return clock_paused


## Real minutes per game day (`time.day_length_min`; the schema range is 10..120).
func set_day_length_min(minutes: float) -> void:
	day_length_min = clampf(minutes, 1.0, 1440.0)


## True altitude of the sun in degrees: positive by day, negative at night. This is not the key light's elevation,
## which stays above the horizon at night because the same light then plays the moon.
func get_sun_altitude_deg() -> float:
	return sun_altitude_deg_for(hour_of_day, _season)


static func sun_altitude_deg_for(hour_f: float, season: String = "Spring") -> float:
	var bias := _season_elev_bias(season)
	var h := DayLight.sun_hour(hour_f)
	if h >= 5.5 and h <= 19.0:
		return sin((h - 5.5) / 13.5 * PI) * (56.0 + bias)
	return -sin(fposmod(h - 19.0, 24.0) / 10.5 * PI) * (34.0 - bias)


## Advances the clock by `delta_s` real seconds and relights if it is due. Returns true when it relit.
func advance_clock(delta_s: float) -> bool:
	if not clock_running or clock_paused or not _clock_started or delta_s <= 0.0:
		return false
	var step_h := delta_s * 24.0 / (maxf(day_length_min, 0.01) * 60.0)
	_run_minutes += step_h * 60.0
	var next_hour := hour_of_day + step_h
	day_index += int(floor(next_hour / 24.0))
	hour_of_day = fposmod(next_hour, 24.0)
	_relight_accum += delta_s
	if _relight_accum < RELIGHT_INTERVAL_S:
		return false
	if absf(hour_of_day - _lit_hour) < RELIGHT_HOUR_EPSILON:
		return false
	return _relight()


## Re-applies sun, sky and fog for the current hour from the last snapshot's weather. No nodes or meshes are made.
func _relight() -> bool:
	_relight_accum = 0.0
	if not _has_weather or not _built or world_env == null or sun_light == null:
		return false
	_apply_lighting(hour_of_day)
	_write_clock_telemetry()
	return true


func _write_clock_telemetry() -> void:
	if _last_telemetry.is_empty():
		return
	_last_telemetry["hour"] = int(floor(hour_of_day + 0.0001)) % 24
	_last_telemetry["hour_f"] = snappedf(hour_of_day, 0.001)
	_last_telemetry["clock_held"] = clock_paused
	_last_telemetry["time_of_day"] = get_time_of_day_label()
	_last_telemetry["sun_elevation_deg"] = snappedf(_key_elev_deg, 0.1)
	_last_telemetry["sun_altitude_deg"] = snappedf(_sun_alt_deg, 0.1)
	_last_telemetry["night_factor"] = snappedf(_night_t, 0.01)
	_last_telemetry["sun_energy"] = snappedf(_sun_energy_now, 0.01)
	_last_telemetry["ambient_energy"] = snappedf(_amb_energy_now, 0.01)
	_last_telemetry["fog_enabled"] = _fog_on_now
	_last_telemetry["fog_density"] = snappedf(_fog_dens_now, 0.00005)
	_last_telemetry["volumetric_fog_enabled"] = _vfog_on_now
	_last_telemetry["volumetric_fog_density"] = snappedf(_vfog_dens_now, 0.00005)
	_last_telemetry["sky_top_hex"] = "#" + _sky_top_now.to_html(false)
	_last_telemetry["sky_horizon_hex"] = "#" + _sky_hor_now.to_html(false)


## Decides what the snapshot means for the clock (see the class notes).
func _resolve_clock(snapshot: Dictionary) -> void:
	var has_hour := snapshot.has("hour")
	var has_tick := snapshot.has("tick")
	var tick := int(snapshot.get("tick", 0))
	var tick_min := posmod(tick, MINUTES_PER_DAY)
	var snap_min := clampi(int(snapshot.get("hour", 0)), 0, 23) * 60 + clampi(int(snapshot.get("minute", 0)), 0, 59)
	if has_hour and (not has_tick or snap_min != tick_min):
		# An authored hour: exactly this, and it holds.
		hour_of_day = float(snap_min) / 60.0
		clock_paused = true
		_clock_started = true
	elif not _clock_started:
		hour_of_day = (float(tick_min) / 60.0) if (has_tick and tick_min != 0) else fposmod(start_hour, 24.0)
		_clock_started = true
	elif has_tick and _last_snap_tick >= 0 and not clock_paused:
		var moved := posmod(tick - _last_snap_tick, MINUTES_PER_DAY)
		if moved != 0:
			var moved_to := hour_of_day + float(moved) / 60.0
			day_index += int(floor(moved_to / 24.0))
			hour_of_day = fposmod(moved_to, 24.0)
	if has_tick:
		_last_snap_tick = tick


static func _season_elev_bias(season: String) -> float:
	return 8.0 if season == "Summer" else (-10.0 if season == "Winter" else (-3.0 if season == "Autumn" else 2.0))


## 1 in full night, 0 by day, smooth through dawn (04:42-05:54) and dusk (18:54-20:06).
## Round nine (first look): the night's floor, so a road reads at 10 m by moonlight: the moon's height, its light, the
## sky's bounce and a little more exposure. Nights stay dark and blue; the lit windows still carry the eye. Static vars,
## not consts, only so first_look's `nightab` can set round eight's night beside this one (12, 0.32, 0.34, 0, 0).
static var NIGHT_MOON_ELEV_DEG := 30.0
static var NIGHT_MOON_ENERGY := 0.5
static var NIGHT_AMBIENT := 0.44
static var NIGHT_EXPOSURE_LIFT := 0.12
static var NIGHT_FILL := 0.16
## Round ten: the environment's glow strength at full night, so lit windows halo and read from across the valley.
static var NIGHT_WINDOW_GLOW := 0.9

const HAZE_UNDER_SKY := 0.9            # the lightest a land's haze gets by fair day, as a share of the sky over its mountains

static func _luma(c: Color) -> float:
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722


static func night_factor_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	if hour_f < 12.0:
		return 1.0 - smoothstep(4.3, 5.9, hour_f)
	return smoothstep(18.9, 20.6, hour_f)      # about a hundred minutes from the last gold to full night, and back at dawn


## Golden-hour weight: full 06:12-06:42 and 17:30-18:30, gone by 19:42, zero at its feet so nothing pops as the clock passes.
static func golden_factor_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	if hour_f < 12.0:
		return smoothstep(4.9, 6.2, hour_f) * (1.0 - smoothstep(6.7, 8.8, hour_f))
	return smoothstep(15.3, 17.5, hour_f) * (1.0 - smoothstep(18.4, 19.9, hour_f))


## How far the low sun colours thick fog: within an hour or so of sunrise and sunset. At any other hour fog is grey-white.
static func fog_gold_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	return smoothstep(5.0, 6.0, hour_f) * (1.0 - smoothstep(6.8, 7.9, hour_f)) + smoothstep(17.2, 18.2, hour_f) * (1.0 - smoothstep(18.8, 19.6, hour_f))


## Blue-hour weight: the half light after sunset (18:42-21:12, full 19:30-20:00) and before dawn, when the lit windows carry the village.
static func blue_factor_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	if hour_f < 12.0:
		return smoothstep(3.7, 4.7, hour_f) * (1.0 - smoothstep(5.1, 6.1, hour_f))
	return smoothstep(18.6, 19.7, hour_f) * (1.0 - smoothstep(20.0, 21.2, hour_f))


## Rose-hour weight: the afterglow between the gold and the blue (round six): the sun just under the hills, the haze
## and the far snow pink. Evening full 19:12-19:30, gone by 20:06; at dawn full 05:12-05:24.
static func rose_factor_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	if hour_f < 12.0:
		return smoothstep(4.6, 5.2, hour_f) * (1.0 - smoothstep(5.4, 6.1, hour_f))
	return smoothstep(18.6, 19.2, hour_f) * (1.0 - smoothstep(19.5, 20.1, hour_f))


## How far the sun's own light has sunk (0 by day, 1 once it is under the hills): the key light fades through the
## gold, 18:12-19:24 in the evening and 05:12-06:36 at dawn, so 19:00 is no longer full day (round six).
static func sun_sink_for_hour(at_hour: float) -> float:
	var hour_f := DayLight.sun_hour(at_hour)
	if hour_f < 12.0:
		return 1.0 - smoothstep(5.2, 6.6, hour_f)
	return smoothstep(18.2, 19.4, hour_f)


## Stars for the sky's cover layer: small square lights, the same sky on every machine (a fixed hash, no RNG).
static func _star_cover() -> ImageTexture:
	var w := 2048
	var h := 1024
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for i in 900:
		var a := hash(i * 7919 + 17)
		var b := hash(i * 104729 + 71)
		var up := float(b % 10000) / 10000.0              # sin of the altitude: even over the dome
		var y := int((0.5 - asin(up) / PI) * h)
		var x := a % w
		var mag := float((b / 10000) % 1000) / 1000.0
		var lum := 0.18 + 0.82 * mag * mag * mag
		var tint := Color(1.0, 0.93, 0.82) if (a / w) % 5 == 0 else Color(0.84, 0.91, 1.0)
		var wide := maxi(1, int(round((2.0 if mag > 0.93 else 1.0) / maxf(0.25, sqrt(1.0 - up * up)))))
		img.fill_rect(Rect2i(x, y, mini(wide, w - x), 2 if mag > 0.93 else 1), Color(tint.r, tint.g, tint.b, lum))
	return ImageTexture.create_from_image(img)


func ensure_built() -> void:
	if _built:
		return
	_built = true

	world_env = WorldEnvironment.new()
	world_env.name = "AtmosphereWorldEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_cover = _star_cover()
	sky_mat.sky_cover_modulate = Color(1.0, 1.0, 1.0, 0.0)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "AtmosphereSunLight"
	sun_light.shadow_enabled = true
	sun_light.add_to_group(FigureModel.SUNS)
	# (0.04 / 1.2 drew fine slanting lines on every flat stone the low sun strikes: the ground's own shadow.)
	sun_light.shadow_bias = 0.06
	sun_light.shadow_normal_bias = 2.0
	sun_light.directional_shadow_max_distance = 120.0
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "AtmosphereFillLight"
	fill_light.shadow_enabled = false
	fill_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY   # it drew a dark blot in the sky across from the sun
	add_child(fill_light)

	precip_root = Node3D.new()
	precip_root.name = "AtmospherePrecipRoot"
	add_child(precip_root)


## Applies a `WeatherClimateSim` snapshot to sky, fog, sun/fill lighting, global shaders, and
## deterministic 3D precipitation/mist cues.
## `opts`: {
##   "target_center": Vector3,
##   "volume_radius": float,
##   "volume_height": float,
##   "shelter_aabb": AABB,
##   "apply_shader_globals": bool,
##   "sun_yaw_override_deg": float,
##   "phase_seed": int,
##   "precip_density_scale": float,
## }
func apply_snapshot(snapshot: Dictionary, opts: Dictionary = {}) -> Dictionary:
	ensure_built()
	_resolve_clock(snapshot)

	var w_state := String(snapshot.get("weather_state", "clear")).to_lower()
	var season := String(snapshot.get("season", "Spring"))
	# The snapshot's own hour still seeds the wind phase and the precipitation layout, so those stay a pure
	# function of the snapshot. Light comes from the rig's clock.
	var hour := clampi(int(snapshot.get("hour", 12)), 0, 23)
	var precip_bps := clampi(int(snapshot.get("precipitation_bps", 0)), 0, 10000)
	var wind_dkts := clampi(int(snapshot.get("wind_speed_dkts", 80)), 0, 550)
	var wind_az := posmod(int(snapshot.get("wind_azimuth_deg", 240)), 360)
	var cloud_bps := clampi(int(snapshot.get("cloud_coverage_bps", 2500)), 0, 10000)
	var is_sub := bool(snapshot.get("surface_precipitation_blocked", false))
	var w_seed := int(snapshot.get("world_seed", 1))
	var day_i := int(snapshot.get("day", 0))
	var sky_tint_hex := String(snapshot.get("sky_tint", "#9cc8ee"))
	var light_tint_hex := String(snapshot.get("light_tint", "#fff2d8"))

	var cov_to := clampf(float(cloud_bps) / 10000.0, 0.0, 1.0)
	var turn_s := float(snapshot.get("turn_fade_s", 0.0))
	if turn_s > 0.0 and _has_weather and w_state != _w_state and not is_sub and not _is_sub and not _air_shown.is_empty():
		_turn_cov = Vector2(lerpf(_turn_cov.x, _turn_cov.y, turn_share()), cov_to)
		_turn_from = _air_shown.duplicate()       # from what shows now (mid-turn included)
		_turn_t = 0.0
		_turn_s = turn_s
		_turn_acc = 0.0
	elif turn_s <= 0.0 or is_sub:
		_turn_s = 0.0
	if _turn_s <= 0.0:
		_turn_cov = Vector2(cov_to, cov_to)
	_w_state = w_state
	_season = season
	if snapshot.has("year01"):                        # (a snapshot made by hand names a season and no day: the sun as it was tuned)
		DayLight.today = float(snapshot["year01"])
		_set_day = true
	_vis_m = clampi(int(snapshot.get("visibility_m", 800)), 12, 800)
	_is_sub = is_sub
	var bfc := String(snapshot.get("biome_fog_color", ""))
	var air_to: Array = [Color.html(sky_tint_hex) if Color.html_is_valid(sky_tint_hex) else Color("#9cc8ee"),
		Color.html(light_tint_hex) if Color.html_is_valid(light_tint_hex) else Color("#fff2d8"),
		clampf(float(snapshot.get("biome_fog_density", 0.0)), 0.0, 0.02),
		Color.html(bfc) if Color.html_is_valid(bfc) else Color("#c8d8e4")]
	var fade_s := float(snapshot.get("tint_fade_s", 0.0))
	if fade_s > 0.0 and _has_weather and str(air_to) != str(_tint_to if _tint_s > 0.0 else biome_air_now()):
		_tint_from = biome_air_now()       # from what shows now (mid-fade included) to the new air
		_tint_to = air_to
		_tint_t = 0.0
		_tint_s = fade_s
		_tint_acc = 0.0
	elif fade_s <= 0.0 or not _has_weather:
		_tint_s = 0.0
		_sky_tint = air_to[0]
		_light_tint = air_to[1]
		_biome_fog_dens = air_to[2]
		_biome_fog_col = air_to[3]
	_yaw_override_deg = float(opts["sun_yaw_override_deg"]) if opts.has("sun_yaw_override_deg") else NAN
	_apply_globals = bool(opts.get("apply_shader_globals", true))
	_has_weather = true
	_relight_accum = 0.0

	# 1-2. Sun, sky and fog for the clock's hour (also sets the sun and sky shader globals).
	_apply_lighting(hour_of_day)

	# 3. Wind and cloud shader globals (`voxel.gdshader` + `clouds.gdshaderinc`)
	var az_rad := deg_to_rad(float(wind_az))
	var wind_dir := Vector2(-sin(az_rad), cos(az_rad)).normalized()
	var wind_str := clampf(float(wind_dkts) / 110.0, 0.12, 2.8)
	var cloud_cov := lerpf(_turn_cov.x, _turn_cov.y, turn_share())
	Engine.set_meta(&"wind_strength", wind_str)      # what turns with the wind reads it there (PoiBodyStand)
	if _apply_globals:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(wind_dir.x, wind_dir.y, wind_str, float(day_i % 64) * 1.7 + float(hour) * 0.45))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", wind_dir * wind_str * 1.4)
		RenderingServer.global_shader_parameter_set(&"cloud_coverage", cloud_cov)
		RenderingServer.global_shader_parameter_set(&"cloud_offset", wind_dir * float(day_i % 100) * 4.0)

	# 4. Deterministic lightweight 3D precipitation & mist cues (strictly RealmRng, 0 raw RNG!)
	var center: Vector3 = opts.get("target_center", Vector3.ZERO)
	var radius: float = maxf(4.0, float(opts.get("volume_radius", 13.0)))
	var height: float = maxf(4.0, float(opts.get("volume_height", 11.0)))
	var shelter_aabb: AABB = opts.get("shelter_aabb", AABB())
	var exclude_pos: Vector3 = opts.get("exclude_near_pos", Vector3(1e9, 1e9, 1e9))
	var exclude_rad: float = maxf(0.0, float(opts.get("exclude_near_radius", 0.0)))
	var phase_seed: int = int(opts.get("phase_seed", day_i * 24 + hour))
	var dens_scale: float = clampf(float(opts.get("precip_density_scale", 1.0)), 0.0, 2.5)
	var counts := _rebuild_precip_cues(w_state, season, precip_bps, wind_dir, wind_str, is_sub, center, radius, height, shelter_aabb, exclude_pos, exclude_rad, w_seed, phase_seed, dens_scale)
	if _turn_s > 0.0:
		_thicken(turn_share())

	# The first fifteen keys keep their original order; `_write_clock_telemetry` fills the lighting ones and
	# appends the clock ones.
	_last_telemetry = {
		"weather_state": w_state,
		"season": season,
		"hour": 0,
		"sun_elevation_deg": 0.0,
		"sun_energy": 0.0,
		"ambient_energy": 0.0,
		"fog_enabled": false,
		"fog_density": 0.0,
		"volumetric_fog_enabled": false,
		"volumetric_fog_density": 0.0,
		"sky_top_hex": "",
		"sky_horizon_hex": "",
		"cloud_coverage": snappedf(cov_to, 0.01),
		"precip_counts": counts,
		"subterranean": is_sub,
	}
	_write_clock_telemetry()
	return _last_telemetry.duplicate(true)


## Sun/moon light, fill light, sky, fog and the sun/sky shader globals for `hour_f` and the cached weather.
## Every term is continuous in `hour_f`, so the running clock never pops. Cheap: property sets only.
func _apply_lighting(hour_f: float) -> void:
	var w_state := _w_state
	var season := _season
	var is_sub := _is_sub
	var vis_m := _vis_m
	var sky_tint := _sky_tint
	var light_tint := _light_tint
	var env := world_env.environment
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial

	# 1. Solar elevation & time-of-day grading (sunrise and sunset by the day of the year: DayLight)
	var sun_h := DayLight.sun_hour(hour_f)
	var season_elev_bias := _season_elev_bias(season)
	var day_arc := clampf(sin(clampf((sun_h - 5.5) / 13.5, 0.0, 1.0) * PI), 0.0, 1.0)
	var night_t := night_factor_for_hour(hour_f)
	var golden_t := golden_factor_for_hour(hour_f)
	var blue_t := blue_factor_for_hour(hour_f)
	var star_t := 0.0
	# The key light is the sun by day and the moon by night. Round nine: the moon stands 30 degrees up (it was 12), so
	# its light falls on roofs and the paths between the houses instead of grazing them.
	var sun_elev_deg := lerpf(clampf(5.0 + day_arc * (51.0 + season_elev_bias), 5.0, 66.0), NIGHT_MOON_ELEV_DEG, night_t)

	# The compass: yaw 0 puts the sun in the south (+Z), 90 in the east (+X). By day it goes from the east by the south
	# to the west, so evening light comes down the west road; by night it eases back, so its yaw never jumps at midnight.
	var sun_yaw_deg := lerpf(SUN_YAW_DAWN_DEG, SUN_YAW_DUSK_DEG, clampf((sun_h - 6.0) / 13.0, 0.0, 1.0))
	if sun_h > 19.0 or sun_h < 6.0:
		var night_h := (sun_h - 19.0) if sun_h > 19.0 else (sun_h + 5.0)
		sun_yaw_deg = lerpf(SUN_YAW_DUSK_DEG, SUN_YAW_DAWN_DEG, smoothstep(0.0, 11.0, night_h))
	if not is_nan(_yaw_override_deg):
		sun_yaw_deg = _yaw_override_deg
	if w_state == "blizzard":
		sun_elev_deg = minf(sun_elev_deg, 19.0)

	# 2. Weather-specific palette & fog calibration
	var sky_top := Color("#2c68b8").lerp(sky_tint.darkened(0.28), 0.25)
	var sky_hor := Color("#c4e2f8").lerp(sky_tint, 0.35)
	var gnd_bot := Color("#354a28")
	var gnd_hor := Color("#749464")
	var sun_col := Color("#fff3da").lerp(light_tint, 0.25)
	var sun_energy := 1.65
	var fill_col := Color("#9ec4e8")
	var fill_energy := 0.26
	var amb_energy := 0.66
	var exposure := 1.02
	var glow_int := 0.42
	var glow_bloom := 0.04
	var fog_on := false
	var fog_col := Color("#b8cfe0")
	var fog_dens := 0.0025
	var fog_sky_aff := 0.25
	var thick := 0.0                       # 0..1: a fog that lets no sky through
	var fog_scatter := 0.15
	var fog_aerial := 0.38
	var vfog_on := false
	var vfog_dens := 0.0
	var vfog_albedo := Color("#c8d6e0")
	var vfog_emiss := Color("#080c12")
	var vfog_aniso := 0.35
	var sky_night_val := 0.72 * night_t

	if is_sub:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#06080e")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#243248")
		amb_energy = 0.32
		sun_energy = 0.08
		fill_energy = 0.10
		fog_on = true
		fog_col = Color("#121a24")
		fog_dens = 0.018 if w_state == "fog" else 0.008
		vfog_on = true
		vfog_dens = 0.014 if w_state == "fog" else 0.006
		vfog_albedo = Color("#263446")
		vfog_emiss = Color("#050810")
		if interior_mood.has_all(["ambient", "fog", "vfog"]):
			var im: Array = interior_mood["ambient"]
			env.ambient_light_color = Color.html(String(im[0]))
			amb_energy = float(im[1])
			im = interior_mood["fog"]
			fog_col = Color.html(String(im[0]))
			fog_dens = float(im[1])
			env.background_color = fog_col.darkened(0.5)
			im = interior_mood["vfog"]
			vfog_albedo = Color.html(String(im[0]))
			vfog_dens = float(im[1])
			vfog_emiss = vfog_albedo * 0.10
	else:
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY

		match w_state:
			"clear":
				sky_top = Color("#1f59a8").lerp(sky_tint.darkened(0.30), 0.16)
				sky_hor = Color("#d8e8f4").lerp(sky_tint, 0.22)
				gnd_bot = Color("#345026")
				gnd_hor = Color("#7ca866")
				sun_col = Color("#fff0d0")
				sun_energy = 2.05
				fill_col = Color("#8ec0ec")
				fill_energy = 0.22
				amb_energy = 0.50
				exposure = 1.06
				glow_int = 0.36
				glow_bloom = 0.03
				fog_on = true
				fog_col = Color("#cfe2f0")
				fog_dens = 0.00055
				fog_sky_aff = 0.15
				fog_scatter = 0.32
				fog_aerial = 0.45
			"overcast":
				sky_top = Color("#4d5a68")
				sky_hor = Color("#9aa6b0")
				gnd_bot = Color("#323c30")
				gnd_hor = Color("#667268")
				sun_col = Color("#e2eaf2")
				sun_energy = 1.05
				fill_col = Color("#8ea0b2")
				fill_energy = 0.30
				amb_energy = 0.52
				exposure = 1.02
				glow_int = 0.42
				glow_bloom = 0.04
				fog_on = true
				fog_col = Color("#94a4b0")
				fog_dens = 0.0013
				fog_sky_aff = 0.24
				fog_aerial = 0.40
			"fog":
				# Cool grey mist...
				sky_top = Color("#586876")
				sky_hor = Color("#bcc8ce")
				gnd_bot = Color("#34403a")
				gnd_hor = Color("#7d8e8a")
				sun_col = Color("#e8ece6")
				sun_energy = 0.96
				fill_col = Color("#9fb2be")
				fill_energy = 0.28
				amb_energy = 0.52
				exposure = 1.00
				glow_int = 0.48
				glow_bloom = 0.06
				fog_on = true
				fog_col = Color("#b4c4cc")
				fog_dens = 0.0055
				fog_sky_aff = 0.42
				fog_aerial = 0.42
				vfog_on = true
				vfog_dens = 0.0055
				vfog_albedo = Color("#c4d2d8")
				vfog_emiss = Color("#161d22")
				vfog_aniso = 0.46
				# Fog is grey-white by day in every season, with a breath of the season's own; gold only while the sun is low.
				var amber_t := fog_gold_for_hour(hour_f)
				fog_col = Color("#c6ccce").lerp(Color("#d6c8ae") if season == "Autumn" else (Color("#ccd2c6") if season == "Summer" else Color("#c4ced6")), 0.35)      # theme-lint: ok (the light of a foggy day, beside the table of lights)
				sky_hor = fog_col
				sky_top = Color("#b9c0c6")      # theme-lint: ok (the light of a foggy day, beside the table of lights)
				fog_dens = lerpf(fog_dens, 0.011, 1.0 if season == "Autumn" else amber_t)
				vfog_dens = 0.006
				fog_scatter = minf(fog_scatter, 0.24)
				if amber_t > 0.0:
					sky_top = sky_top.lerp(Color("#5d5a68"), amber_t)
					sky_hor = sky_hor.lerp(Color("#e0b384"), amber_t)
					gnd_bot = gnd_bot.lerp(Color("#4a3420"), amber_t)
					gnd_hor = gnd_hor.lerp(Color("#c88a46"), amber_t)
					sun_col = sun_col.lerp(Color("#ffc37c"), amber_t)
					sun_energy = lerpf(sun_energy, 1.45, amber_t)
					fill_col = fill_col.lerp(Color("#9aa0b4"), amber_t)
					amb_energy = lerpf(amb_energy, 0.46, amber_t)
					exposure = lerpf(exposure, 1.01, amber_t)
					glow_int = lerpf(glow_int, 0.52, amber_t)
					glow_bloom = lerpf(glow_bloom, 0.05, amber_t)
					fog_col = fog_col.lerp(Color("#cfa478").lerp(Color("#d99c5a"), 0.7 * golden_t), amber_t * 0.45)      # half of it: the gold comes from where the sun stands; theme-lint: ok (the light of a low sun, beside the table of lights that has always stood here)
					fog_dens = lerpf(fog_dens, 0.011, amber_t)
					fog_sky_aff = lerpf(fog_sky_aff, 0.48, amber_t)
					fog_scatter = lerpf(fog_scatter, 0.24, amber_t)
					vfog_dens = lerpf(vfog_dens, 0.006, amber_t)
					vfog_albedo = vfog_albedo.lerp(Color("#e2c4a0"), amber_t)
					vfog_emiss = vfog_emiss.lerp(Color("#1c140c"), amber_t)
					vfog_aniso = lerpf(vfog_aniso, 0.50, amber_t)
			"rain":
				sky_top = Color("#2e3c4c")
				sky_hor = Color("#6f8090")
				gnd_bot = Color("#202d24")
				gnd_hor = Color("#4a5a52")
				sun_col = Color("#b8cde0")
				sun_energy = 0.76
				fill_col = Color("#6884a0")
				fill_energy = 0.34
				amb_energy = 0.52
				exposure = 0.96
				glow_int = 0.66
				glow_bloom = 0.08
				fog_on = true
				fog_col = Color("#647686")
				fog_dens = 0.012
				fog_sky_aff = 0.55
				vfog_on = true
				vfog_dens = 0.011
				vfog_albedo = Color("#768a9c")
				vfog_emiss = Color("#0c121a")
			"storm":
				# Dramatic dark slate rainstorm sky contrasting warm interior hearthlight!
				sky_top = Color("#182332")
				sky_hor = Color("#46586b")
				gnd_bot = Color("#141e1a")
				gnd_hor = Color("#34444a")
				sun_col = Color("#92b0cc")
				sun_energy = 0.62
				fill_col = Color("#4e6a88")
				fill_energy = 0.36
				amb_energy = 0.44
				exposure = 0.95
				glow_int = 0.85
				glow_bloom = 0.12
				fog_on = true
				fog_col = Color("#405264")
				fog_dens = 0.017
				fog_sky_aff = 0.62
				fog_scatter = 0.18
				vfog_on = true
				vfog_dens = 0.016
				vfog_albedo = Color("#546a80")
				vfog_emiss = Color("#0a1018")
				vfog_aniso = 0.30
				sky_night_val = maxf(sky_night_val, 0.24)
			"snow":
				sky_top = Color("#5b7492")
				sky_hor = Color("#c8d8e8")
				gnd_bot = Color("#647486")
				gnd_hor = Color("#b8cadb")
				sun_col = Color("#e2eeff")
				sun_energy = 1.05
				fill_col = Color("#9cbce0")
				fill_energy = 0.36
				amb_energy = 0.66
				exposure = 0.98
				glow_int = 0.58
				glow_bloom = 0.07
				fog_on = true
				fog_col = Color("#bdd0e2")
				fog_dens = 0.014
				fog_sky_aff = 0.55
				vfog_on = true
				vfog_dens = 0.013
				vfog_albedo = Color("#d2e2f2")
				vfog_emiss = Color("#182434")
			"blizzard":
				# Icy pale twilight winter blizzard with deep cold blues & glowing warm chimney hearth!
				sky_top = Color("#2a3d5c")
				sky_hor = Color("#9bb6d2")
				gnd_bot = Color("#40546c")
				gnd_hor = Color("#8aa4be")
				sun_col = Color("#b6d4f4")
				sun_energy = 0.72
				fill_col = Color("#749bc8")
				fill_energy = 0.40
				amb_energy = 0.56
				exposure = 0.96
				glow_int = 0.72
				glow_bloom = 0.08
				fog_on = true
				fog_col = Color("#96b2ce")
				fog_dens = 0.022
				fog_sky_aff = 0.68
				fog_scatter = 0.28
				vfog_on = true
				vfog_dens = 0.022
				vfog_albedo = Color("#b4cce4")
				vfog_emiss = Color("#142236")
				vfog_aniso = 0.38
				sky_night_val = maxf(sky_night_val, 0.22)
			"sandstorm":
				sky_top = Color("#7c5832")
				sky_hor = Color("#dca664")
				gnd_bot = Color("#6e4c28")
				gnd_hor = Color("#c89250")
				sun_col = Color("#ffcf84")
				sun_energy = 0.96
				fill_col = Color("#cc9656")
				fill_energy = 0.34
				amb_energy = 0.56
				exposure = 0.95
				glow_int = 0.52
				glow_bloom = 0.06
				fog_on = true
				fog_col = Color("#cfa062")
				fog_dens = 0.028
				fog_sky_aff = 0.76
				fog_scatter = 0.52
				vfog_on = true
				vfog_dens = 0.028
				vfog_albedo = Color("#dfa968")
				vfog_emiss = Color("#34220e")
				vfog_aniso = 0.55
			"heatwave":
				sky_top = Color("#245ea8")
				sky_hor = Color("#f0cfa0")
				gnd_bot = Color("#8c6838")
				gnd_hor = Color("#d8b478")
				sun_col = Color("#ffe5a6")
				sun_energy = 1.92
				fill_col = Color("#e8c894")
				fill_energy = 0.30
				amb_energy = 0.66
				exposure = 1.00
				glow_int = 0.50
				glow_bloom = 0.06
				fog_on = true
				fog_col = Color("#ebd0a2")
				fog_dens = 0.0042
				fog_sky_aff = 0.25
				fog_scatter = 0.58

		# The sun sinks: its light fades through the gold, whatever the weather, before the night darkens the rest.
		sun_energy *= lerpf(1.0, 0.38, sun_sink_for_hour(hour_f))

		# Dawn and dusk. Gold: a low amber sun, a warm haze that keeps the far hills, violet in the shadows (never grey).
		# Then blue: the sun gone, the sky deep and clear with a rose edge. An overcast evening gets half of it.
		if w_state == "clear" or w_state == "overcast":
			var share := 1.0 if w_state == "clear" else 0.5
			var g := golden_t * share
			if g > 0.0:
				sky_top = sky_top.lerp(Color("#3d5490"), g * 0.80)
				sky_hor = sky_hor.lerp(Color("#f6a662"), g * 0.88)
				gnd_hor = gnd_hor.lerp(Color("#a8744a"), g * 0.75)
				gnd_bot = gnd_bot.lerp(Color("#4a3a34"), g * 0.60)
				sun_col = sun_col.lerp(Color("#ff9f4a"), g * 0.88)
				sun_energy *= lerpf(1.0, 1.18, g)
				fill_col = fill_col.lerp(Color("#8d86cc"), g * 0.80)
				fog_col = fog_col.lerp(Color("#eba873"), g * 0.85)
				fog_dens = lerpf(fog_dens, maxf(fog_dens, 0.0012), g)
				glow_int = lerpf(glow_int, 0.52, g)
				sky_night_val = maxf(sky_night_val, g * 0.16)
			# Rose: the afterglow, the haze and the far snow pink and the sun's last light the colour of embers.
			var r := rose_factor_for_hour(hour_f) * share
			if r > 0.0:
				sky_hor = sky_hor.lerp(Color("#e8908a"), r * 0.75)
				sky_top = sky_top.lerp(Color("#4a4c8c"), r * 0.45)
				gnd_hor = gnd_hor.lerp(Color("#9a6266"), r * 0.60)
				sun_col = sun_col.lerp(Color("#ff7f6a"), r * 0.80)
				fog_col = fog_col.lerp(Color("#d6939a"), r * 0.75)
				fill_col = fill_col.lerp(Color("#9a84c8"), r * 0.60)
			var b := blue_t * share
			if b > 0.0:
				sky_top = sky_top.lerp(Color("#1c3068"), b * 0.80)
				sky_hor = sky_hor.lerp(Color("#8a6f9c"), b * 0.70)
				fog_col = fog_col.lerp(Color("#5d6496"), b * 0.80)
				fill_col = fill_col.lerp(Color("#6f86d0"), b)

		# Night darkening, eased in through dusk and out through dawn. The haze and the ground's bounce darken with the
		# sky: left pale, they washed the whole night grey.
		if night_t > 0.0:
			var dark_t := night_t * (1.0 - 0.45 * blue_t)
			sky_top = sky_top.lerp(Color("#080d1e"), 0.82 * dark_t)
			sky_hor = sky_hor.lerp(Color("#162238"), 0.80 * dark_t)
			gnd_bot = gnd_bot.lerp(Color("#0c1218"), 0.75 * dark_t)
			gnd_hor = gnd_hor.lerp(Color("#162028"), 0.75 * dark_t)
			fog_col = fog_col.lerp(Color("#1b2740"), 0.82 * dark_t)
			sun_col = sun_col.lerp(Color("#9cb8e4"), night_t)
			sun_energy = lerpf(sun_energy, NIGHT_MOON_ENERGY, night_t)
			amb_energy = lerpf(amb_energy, NIGHT_AMBIENT, night_t)
			exposure += NIGHT_EXPOSURE_LIFT * night_t
			fill_energy = lerpf(fill_energy, maxf(fill_energy, NIGHT_FILL), night_t)
			# Round ten: what burns brighter than white at night (lit panes, lanterns: VoxelOverworld's glow) haloes.
			# Only the glow's strength: it is on all day, so no new pass; nothing under white is touched.
			glow_int = lerpf(glow_int, maxf(glow_int, NIGHT_WINDOW_GLOW), night_t)
			if w_state == "clear" or w_state == "heatwave":
				star_t = smoothstep(0.35, 1.0, night_t)

		# Region biome air (only when a snapshot carries it): a floor under the fog's density, tinted to the biome by day.
		if _biome_fog_dens > 0.0 and not is_sub:
			fog_on = true
			var day_t := 1.0 - night_t
			if w_state == "clear" or w_state == "heatwave":
				# Fair weather is the land's own: how far it lets one see and the colour its distance takes. The sky's blue mixed
				# into every haze made one cold wall of all countries.
				fog_dens = lerpf(maxf(fog_dens, _biome_fog_dens), _biome_fog_dens, day_t)
				fog_col = fog_col.lerp(_biome_fog_col, 0.8 * day_t * (1.0 - 0.65 * maxf(golden_t, rose_factor_for_hour(hour_f))))      # the evening colours every land's haze
				fog_aerial = lerpf(fog_aerial, 0.16, day_t)
				# One rule for every land (test_land_haze): a mountain stands darker than the sky over it, never a pale wall. By day
				# the haze is held under the sky's own lightness ten degrees up; at dawn and dusk it takes the colour of the sky behind
				# it, on that side, and the sun's glow is not laid over it a second time.
				var sky_up := _luma(sky_top.srgb_to_linear().lerp(sky_hor.srgb_to_linear(), 0.62))
				var fog_lin := fog_col.srgb_to_linear()
				var over := _luma(fog_lin) / maxf(sky_up * HAZE_UNDER_SKY, 0.0001)
				if over > 1.0:
					fog_col = fog_col.lerp((fog_lin / over).linear_to_srgb(), day_t)
				var low_sun := maxf(golden_t, rose_factor_for_hour(hour_f))
				fog_aerial = lerpf(fog_aerial, 0.75, low_sun * day_t)
				fog_scatter *= 1.0 - 0.9 * low_sun * day_t
			else:
				fog_dens = maxf(fog_dens, _biome_fog_dens)
				# The low sun keeps its gold in every land's fog, and a storm its dark: the land's own pale haze made both milk.
				var own := 0.2 if w_state == "storm" else 0.55 * (1.0 - 0.65 * golden_t)
				if w_state == "fog":
					own = 0.12      # a land's own haze is for fair weather: fog is the same white everywhere
				fog_col = fog_col.lerp(_biome_fog_col, own * day_t)
		# Scale fog subtly with visibility_m
		var vis_scale := clampf(160.0 / float(maxi(18, vis_m)), 0.55, 1.45)
		if fog_on and w_state != "clear":
			fog_dens = clampf(fog_dens * lerpf(0.85, 1.15, clampf((vis_scale - 0.55) / 0.9, 0.0, 1.0)), 0.001, 0.045)

		# Fog that hides a mountain hides the sky behind it as well: else the ring stands as a flat cut-out, paler than the sky over it.
		if fog_on:
			# (The sky's own light in the fog, `fog_aerial`, reaches the mountains and never the sky: it goes with the same weight.)
			var hides := smoothstep(0.85, 0.99, 1.0 - exp(-fog_dens * 600.0))
			fog_sky_aff = maxf(fog_sky_aff, 0.985 * hides)
			fog_aerial *= 1.0 - hides
			# The engine lays the glow of every lamp of the sky in the fog before the land, and only the sun's before the sky: the pale blue
			# fill made a pale mountain of a hidden one. In thick fog the light comes from everywhere and there is no fill. While the sun is
			# low its glow lies in the fog before the mountains and before the sky alike.
			var low := fog_gold_for_hour(hour_f) if w_state == "fog" else 0.0
			fog_scatter *= 1.0 - hides * (1.0 - low)
			amb_energy += fill_energy * 0.35 * hides
			fill_energy *= 1.0 - 0.9 * hides
			if w_state == "fog":
				# Denser at the ground, lighter overhead: the sky has the fog's own colour where the mountains stand and opens slowly above them.
				fog_sky_aff = lerpf(fog_sky_aff, lerpf(0.35, 0.985, low), hides)
				sky_hor = sky_hor.lerp(fog_col, hides)
				var up := fog_col.srgb_to_linear() * 1.30
				sky_top = sky_top.lerp(Color(minf(up.r, 1.0), minf(up.g, 1.0), minf(up.b, 1.0)).linear_to_srgb(), hides)
				thick = hides

		var sky_curve := 0.24 if (w_state == "clear" or w_state == "heatwave") else lerpf(0.32, 0.9, thick)
		var sun_angle_max := 16.0 if w_state == "fog" else lerpf(8.0, 50.0, smoothstep(0.0, 1.0, golden_t))
		# A turn of the weather he lives through goes over by degrees.
		if not fog_on:
			fog_dens = 0.0
		if not vfog_on:
			vfog_dens = 0.0
		var air: Array = [sky_top, sky_hor, gnd_bot, sun_col, sun_energy, fill_col, fill_energy, amb_energy, exposure, glow_int, glow_bloom, fog_col, fog_dens, fog_sky_aff,
			fog_scatter, fog_aerial, vfog_dens, vfog_albedo, vfog_emiss, vfog_aniso, sky_night_val, star_t, sky_curve, sun_angle_max, sun_elev_deg]
		if _turn_s > 0.0 and _turn_from.size() == air.size():
			var k := turn_share()
			for i in air.size():
				air[i] = (_turn_from[i] as Color).lerp(air[i] as Color, k) if air[i] is Color else lerpf(float(_turn_from[i]), float(air[i]), k)
			sky_top = air[0]
			sky_hor = air[1]
			gnd_bot = air[2]
			sun_col = air[3]
			sun_energy = air[4]
			fill_col = air[5]
			fill_energy = air[6]
			amb_energy = air[7]
			exposure = air[8]
			glow_int = air[9]
			glow_bloom = air[10]
			fog_col = air[11]
			fog_dens = air[12]
			fog_sky_aff = air[13]
			fog_scatter = air[14]
			fog_aerial = air[15]
			vfog_dens = air[16]
			vfog_albedo = air[17]
			vfog_emiss = air[18]
			vfog_aniso = air[19]
			sky_night_val = air[20]
			star_t = air[21]
			sky_curve = air[22]
			sun_angle_max = air[23]
			sun_elev_deg = air[24]
			fog_on = fog_on or fog_dens > 0.0
			vfog_on = vfog_on or vfog_dens > 0.0001
		_air_shown = air
		# Only touch the sky material when a value moved: every change re-renders the sky's radiance.
		var cover := Color(1.0, 1.0, 1.0, snappedf(star_t, 0.02))
		if sky_mat.sky_cover_modulate != cover:
			sky_mat.sky_cover_modulate = cover
		if sky_mat.sky_top_color != sky_top:
			sky_mat.sky_top_color = sky_top
		if sky_mat.sky_horizon_color != sky_hor:
			sky_mat.sky_horizon_color = sky_hor
		if sky_mat.sky_curve != sky_curve:
			sky_mat.sky_curve = sky_curve
		# Just under the horizon the sky is still haze: whoever stands high sees it past the last ground, and a green edge
		# stood there like a painted board. Deeper down the ground's own colour stays: it lights what faces downward.
		gnd_hor = sky_hor.lerp(fog_col, 0.5) if fog_on else sky_hor
		if sky_mat.ground_curve != 0.06:
			sky_mat.ground_curve = 0.06
		if sky_mat.ground_bottom_color != gnd_bot:
			sky_mat.ground_bottom_color = gnd_bot
		if sky_mat.ground_horizon_color != gnd_hor:
			sky_mat.ground_horizon_color = gnd_hor
		if sky_mat.sun_angle_max != sun_angle_max:
			sky_mat.sun_angle_max = sun_angle_max
		if sky_mat.sun_curve != 0.12:
			sky_mat.sun_curve = 0.12

	env.ambient_light_energy = amb_energy * (1.0 - (0.0 if is_sub else _shut_dim))
	env.tonemap_exposure = exposure
	env.glow_intensity = glow_int
	env.glow_bloom = glow_bloom
	env.fog_enabled = fog_on
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = fog_col
	env.fog_light_energy = 1.0
	env.fog_density = fog_dens * (1.0 - (0.0 if is_sub else _shut_in))
	env.fog_sky_affect = fog_sky_aff
	env.fog_sun_scatter = fog_scatter
	env.fog_aerial_perspective = fog_aerial if fog_on else 0.0
	env.volumetric_fog_enabled = vfog_on
	env.volumetric_fog_density = vfog_dens * (1.0 - (0.0 if is_sub else _shut_in))
	env.volumetric_fog_albedo = vfog_albedo
	env.volumetric_fog_emission = vfog_emiss
	env.volumetric_fog_anisotropy = vfog_aniso
	env.volumetric_fog_length = 48.0

	sun_light.light_color = sun_col
	sun_light.light_energy = sun_energy
	sun_light.rotation_degrees = Vector3(-sun_elev_deg, sun_yaw_deg, 0.0)

	fill_light.light_color = fill_col
	fill_light.light_energy = fill_energy
	fill_light.rotation_degrees = Vector3(-28.0, sun_yaw_deg + 165.0, 0.0)

	# Sun and sky shader globals (`voxel.gdshader` + `clouds.gdshaderinc`)
	if _apply_globals:
		var sun_fwd := -sun_light.global_transform.basis.z if sun_light.is_inside_tree() else (Basis.from_euler(Vector3(deg_to_rad(-sun_elev_deg), deg_to_rad(sun_yaw_deg), 0.0)) * Vector3(0.0, 0.0, -1.0))
		var to_sun := (-sun_fwd).normalized()
		RenderingServer.global_shader_parameter_set(&"sun_dir", to_sun)
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(sky_top.r, sky_top.g, sky_top.b))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(sky_hor.r, sky_hor.g, sky_hor.b))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(sun_col.r, sun_col.g, sun_col.b, sun_energy))
		RenderingServer.global_shader_parameter_set(&"sky_night", sky_night_val)

	_lit_hour = hour_f
	_key_elev_deg = sun_elev_deg
	_sun_alt_deg = sun_altitude_deg_for(hour_f, season)
	_night_t = night_t
	_sun_energy_now = sun_energy
	_amb_energy_now = amb_energy
	_fog_on_now = fog_on
	_fog_dens_now = fog_dens
	_vfog_on_now = vfog_on
	_vfog_dens_now = vfog_dens
	_sky_top_now = sky_top
	_sky_hor_now = sky_hor
	_sun_col_now = sun_col


func get_rig_telemetry() -> Dictionary:
	return _last_telemetry.duplicate(true)


func _clear_precip_nodes() -> void:
	for node: MultiMeshInstance3D in [_rain_mmi, _snow_mmi, _sand_mmi, _mist_mmi]:
		if is_instance_valid(node):
			node.multimesh = null
			node.material_override = null
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_rain_mmi = null
	_snow_mmi = null
	_sand_mmi = null
	_mist_mmi = null


func _rebuild_precip_cues(
	w_state: String,
	season: String,
	precip_bps: int,
	wind_dir: Vector2,
	wind_str: float,
	is_sub: bool,
	center: Vector3,
	radius: float,
	height: float,
	shelter_aabb: AABB,
	exclude_pos: Vector3,
	exclude_rad: float,
	w_seed: int,
	phase_seed: int,
	dens_scale: float
) -> Dictionary:
	_clear_precip_nodes()
	var counts := {"rain": 0, "snow": 0, "sand": 0, "mist": 0}
	if is_sub or precip_root == null:
		return counts

	var has_shelter := shelter_aabb.size.length_squared() > 0.001
	var p_frac := clampf(float(precip_bps) / 10000.0, 0.2, 1.0)

	# 1. Delicate glistening rain needles (`rain`, `storm`)
	if w_state == "rain" or w_state == "storm":
		var n_rain := clampi(int(round((640.0 if w_state == "storm" else 340.0) * p_frac * dens_scale)), 0, 1400)
		if n_rain > 0:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.0085, 0.46 if w_state == "storm" else 0.34, 0.0085)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.80, 0.90, 0.99, 0.48 if w_state == "storm" else 0.36)
			_clear_of_lens(mat)
			mat.no_depth_test = false
			var fall_dir := Vector3(wind_dir.x * wind_str * 0.32, -1.0, wind_dir.y * wind_str * 0.32).normalized()
			var slant_basis := _align_y_basis(-fall_dir)
			_rain_mmi = _spawn_multimesh("RainStreaks", mesh, mat, n_rain, center, radius, height, shelter_aabb, has_shelter, exclude_pos, exclude_rad, w_seed, phase_seed, 101, slant_basis, 0.72, 1.35)
			counts["rain"] = _rain_mmi.multimesh.instance_count

	# 2. Delicate wind-swept snow crystals (`snow`, `blizzard`)
	if w_state == "snow" or w_state == "blizzard":
		var n_snow := clampi(int(round((840.0 if w_state == "blizzard" else 400.0) * p_frac * dens_scale)), 0, 1600)
		if n_snow > 0:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.026, 0.026, 0.052 if w_state == "blizzard" else 0.028)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.94, 0.97, 1.0, 0.76 if w_state == "blizzard" else 0.68)
			_clear_of_lens(mat)
			var drift_dir := Vector3(wind_dir.x * wind_str * 0.65, -0.52, wind_dir.y * wind_str * 0.65).normalized()
			var b := _align_y_basis(-drift_dir)
			_snow_mmi = _spawn_multimesh("SnowFlakes", mesh, mat, n_snow, center, radius, height, shelter_aabb, has_shelter, exclude_pos, exclude_rad, w_seed, phase_seed, 202, b, 0.60, 1.45)
			counts["snow"] = _snow_mmi.multimesh.instance_count

	# 3. Sandstorm grit streaks (`sandstorm`)
	if w_state == "sandstorm":
		var n_sand := clampi(int(round(480.0 * dens_scale)), 0, 1000)
		if n_sand > 0:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.018, 0.018, 0.48)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.88, 0.70, 0.44, 0.44)
			_clear_of_lens(mat)
			var blow_dir := Vector3(wind_dir.x, -0.08, wind_dir.y).normalized()
			var b := _align_y_basis(blow_dir)
			_sand_mmi = _spawn_multimesh("SandstormGrit", mesh, mat, n_sand, center, radius, height * 0.7, shelter_aabb, has_shelter, exclude_pos, exclude_rad, w_seed, phase_seed, 303, b, 0.7, 1.5)
			counts["sand"] = _sand_mmi.multimesh.instance_count

	# 4. Seamless soft radial-falloff mist wisps (`fog`, `storm`, `blizzard`) — ZERO hard box edges!
	if w_state == "fog" or w_state == "storm" or w_state == "blizzard":
		var n_mist := clampi(int(round((34.0 if w_state == "fog" else 18.0) * dens_scale)), 0, 72)
		if n_mist > 0:
			var mesh := QuadMesh.new()
			mesh.size = Vector2(3.6, 1.65)
			var mat := ShaderMaterial.new()
			mat.shader = load("res://world/weather/mist_wisps.gdshader")
			if w_state == "fog" and season == "Autumn":
				mat.set_shader_parameter(&"tint", Color(0.88, 0.86, 0.80, 0.15))      # (the light tints it: a yellow card in a low sun was a pool of orange)
			elif w_state == "blizzard":
				mat.set_shader_parameter(&"tint", Color(0.84, 0.91, 0.99, 0.12))
			elif w_state == "storm":
				mat.set_shader_parameter(&"tint", Color(0.74, 0.80, 0.86, 0.09))
			else:
				mat.set_shader_parameter(&"tint", Color(0.84, 0.90, 0.92, 0.13))
			# (Laid from just over the ground: from two metres and more under it most of them were never seen.)
			_mist_mmi = _spawn_multimesh("MistWisps", mesh, mat, n_mist, center + Vector3(0.0, 0.2, 0.0), radius * 0.95, height * 0.16,
					shelter_aabb, has_shelter, exclude_pos, maxf(exclude_rad, 3.2), w_seed, phase_seed, 404, Basis.IDENTITY, 0.85, 1.45)
			counts["mist"] = _mist_mmi.multimesh.instance_count

	return counts


## A drop or a flake a hand before the lens was a white beam across the whole picture: near it they fade out.
static func _clear_of_lens(mat: StandardMaterial3D) -> void:
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.6
	mat.distance_fade_max_distance = 2.2


func _spawn_multimesh(
	node_name: String,
	mesh: Mesh,
	mat: Material,
	count: int,
	center: Vector3,
	radius: float,
	height: float,
	shelter_aabb: AABB,
	has_shelter: bool,
	exclude_pos: Vector3,
	exclude_rad: float,
	w_seed: int,
	phase_seed: int,
	salt: int,
	base_basis: Basis,
	s_lo: float,
	s_hi: float
) -> MultiMeshInstance3D:
	var transforms: Array[Transform3D] = []
	var eid := RealmRng.hash_string(node_name)
	var ex_r2 := exclude_rad * exclude_rad
	for i in count:
		var rx := (RealmRng.draw_f01(w_seed, eid, RealmRng.STREAM_TRV_WEATHER, phase_seed + salt, i * 4 + 0) * 2.0 - 1.0) * radius
		var ry := RealmRng.draw_f01(w_seed, eid, RealmRng.STREAM_TRV_WEATHER, phase_seed + salt, i * 4 + 1) * height
		var rz := (RealmRng.draw_f01(w_seed, eid, RealmRng.STREAM_TRV_WEATHER, phase_seed + salt, i * 4 + 2) * 2.0 - 1.0) * radius
		var pos := center + Vector3(rx, ry, rz)
		if has_shelter and shelter_aabb.has_point(pos):
			continue
		if exclude_rad > 0.0 and pos.distance_squared_to(exclude_pos) < ex_r2:
			continue
		var sc := lerpf(s_lo, s_hi, RealmRng.draw_f01(w_seed, eid, RealmRng.STREAM_TRV_WEATHER, phase_seed + salt, i * 4 + 3))
		var b := base_basis.scaled(Vector3(sc, sc, sc))
		transforms.append(Transform3D(b, pos))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for idx in transforms.size():
		mm.set_instance_transform(idx, transforms[idx])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	precip_root.add_child(mmi)
	return mmi


static func _align_y_basis(up_vec: Vector3) -> Basis:
	var u := up_vec.normalized()
	if u.length_squared() < 0.001:
		return Basis.IDENTITY
	var ref := Vector3.RIGHT if absf(u.dot(Vector3.FORWARD)) > 0.92 else Vector3.FORWARD
	var x := u.cross(ref).normalized()
	var z := x.cross(u).normalized()
	return Basis(x, u, z)


## Zero-leak teardown: frees all owned nodes, meshes, materials, and WorldEnvironment resources cleanly.
func teardown() -> void:
	_clear_precip_nodes()
	if is_instance_valid(precip_root):
		if precip_root.get_parent() != null:
			precip_root.get_parent().remove_child(precip_root)
		precip_root.free()
	precip_root = null
	if is_instance_valid(fill_light):
		if fill_light.get_parent() != null:
			fill_light.get_parent().remove_child(fill_light)
		fill_light.free()
	fill_light = null
	if is_instance_valid(sun_light):
		if sun_light.get_parent() != null:
			sun_light.get_parent().remove_child(sun_light)
		sun_light.free()
	sun_light = null
	if is_instance_valid(world_env):
		world_env.environment = null
		if world_env.get_parent() != null:
			world_env.get_parent().remove_child(world_env)
		world_env.free()
	world_env = null
	_last_telemetry.clear()
	_has_weather = false
	_built = false
