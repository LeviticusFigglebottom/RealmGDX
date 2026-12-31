class_name CalendarSeasonHud
extends Control
## Culture-Skinned Seasonal Calendar, Lunar Phase & Holiday Observances HUD Ribbon + Expandable
## 4-Season Festival Almanac Drawer (Gap #11 / G-48) for REALM: Living World.
##
## Ready to snap cleanly into any playable scene (`LivingValley`, `Hamlet`, `Inn`) or HUD layer:
##   - Canonical Realm Year, Season (`Spring`/`Summer`/`Autumn`/`Winter`), Month & Day,
##     24h Clock & Day-Phase (`Dawn`/`Morning`/`Noon`/`Dusk`/`Night`/`Midnight`) aligned with
##     `CalendarHud.decompose_tick()` (1440 ticks/day, 12 x 30 = 360 days/year).
##   - Live `WeatherClimateSim` telemetry: temperature (`°C`), wind & sky condition, and seasonal
##     crop/travel impact badge.
##   - Live `AstronomyOmensSim` telemetry: procedurally painted 28-day lunar phase disc, illumination %,
##     tidal regime, zenith constellations, and active celestial omen tag (Blood Moon, Solar Eclipse,
##     Comet Watch, or Clear Heavens).
##   - Live cultural holiday & settlement observance tracker grounded in `data/cultures/_observances.json`,
##     `data/themes/fantasy/cultures/_observances.json`, `data/cultures/<culture>.json`, and
##     `data/themes/fantasy/cultures/<culture>.json` via `DataRoot`: shows active TODAY holiday banner
##     or exact upcoming countdown (`In 2 days: Harvest Home`) plus minor observance cadence.
##   - Full `UiSkin` culture switching (`neutral`, `dark`, `dark_rot`, and all 11 cultures in
##     `data/cultures/`), WCAG 2.1 AA >= 4.5:1 contrast guard, `PhotoMode` & Pause visibility
##     suppression, and `ClientPrefs` (`display.ui_scale`, `accessibility.text_size`,
##     `accessibility.colour_blind_cues`) scaling.
##
## Strictly MULTIPLAYER_READY:
##   - Explicit `player_slot: int` (ZERO player singletons, ZERO static mutable player state).
##   - ZERO raw `KEY_*`/`MOUSE_BUTTON_*`, ZERO raw RNG (uses `RealmRng` only), ZERO `var_to_bytes`,
##     ZERO `save_audit`-flagged persistence names, ZERO leaked orphan nodes.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const STATE_FORMAT := "realm-calendar-season-hud/1"
const STATE_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_MONTH := 30
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const MOON_DISC_PX := 44

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]
const SEASON_ACCENT_HEX := {
	"Spring": "#6fa868",
	"Summer": "#d8a848",
	"Autumn": "#d27a42",
	"Winter": "#7eb0d6",
}
const COMPASS_POINTS: Array[String] = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]

## The three months of a season, in the active theme's words.
static func season_months(season: String) -> Array[String]:
	var at := SEASONS.find(season)
	return ChronicleFormat.month_names().slice(at * 3, at * 3 + 3) if at >= 0 else ([] as Array[String])


signal almanac_toggled(is_expanded: bool)
signal hud_refreshed(state: Dictionary)
signal visibility_suppression_changed(is_visible: bool, reasons: Dictionary)

# Explicit per-slot identity & bindings (NO singletons)
var player_slot: int = 0
var world_seed: int = 4242
var settlement_id: int = 1
var settlement_name: String = "Alderbrook"
var culture_id: String = "hearthfolk"
var active_skin_id: String = "hearthfolk"
var use_rot_ground: bool = false
var ui_scale: float = 1.0
var text_scale: float = 1.0
var colour_blind_cues: String = "off"
var viewport_h_override: int = 0
var almanac_expanded: bool = false

var weather_sim: WeatherClimateSim = null
var astronomy_sim: AstronomyOmensSim = null
var current_tick: int = 720

# Visibility suppression state
var _photo_mode_hidden: bool = false
var _paused_hidden: bool = false
var _modal_hidden: bool = false

# Loaded DataRoot culture/observance tables (instance-scoped, zero static mutable state)
var _observances_data: Dictionary = {}
var _observances_theme: Dictionary = {}
var _culture_holidays_cache: Dictionary = {}      # culture_id -> Array[Dictionary]
var _culture_display_cache: Dictionary = {}       # culture_id -> String display name
var _data_loaded: bool = false

# Active UiSkin theme & spec
var _active_theme: Theme = null
var _active_spec: Dictionary = {}
var _last_state: Dictionary = {}

# UI hierarchy (strictly parented under `self`)
var _ui_built: bool = false
var _root_vbox: VBoxContainer = null
var _ribbon_panel: PanelContainer = null
var _ribbon_vbox: VBoxContainer = null
var _season_swatch: ColorRect = null
var _season_badge_lbl: Label = null
var _date_lbl: Label = null
var _year_lbl: Label = null
var _clock_phase_lbl: Label = null
var _place_culture_lbl: Label = null
var _expand_btn: Button = null

var _mid_row: HBoxContainer = null
var _weather_panel: PanelContainer = null
var _weather_main_lbl: Label = null
var _weather_impact_lbl: Label = null

var _lunar_panel: PanelContainer = null
var _moon_tex_rect: TextureRect = null
var _moon_texture: ImageTexture = null
var _lunar_phase_lbl: Label = null
var _omen_pill: PanelContainer = null
var _omen_lbl: Label = null

var _holiday_panel: PanelContainer = null
var _holiday_primary_lbl: Label = null
var _holiday_minor_lbl: Label = null

var _drawer_panel: PanelContainer = null
var _drawer_vbox: VBoxContainer = null
var _drawer_title_lbl: Label = null
var _drawer_sub_lbl: Label = null
var _seasons_grid: GridContainer = null
var _season_cards: Dictionary = {}                # season_name -> {panel, hdr, months, climate, holidays}
var _observances_box: PanelContainer = null
var _observances_hdr_lbl: Label = null
var _observances_body_lbl: Label = null
var _ephemeris_box: PanelContainer = null
var _ephemeris_hdr_lbl: Label = null
var _ephemeris_body_lbl: Label = null


func _init(
	p_slot: int = 0,
	p_skin_id: String = "hearthfolk",
	p_culture_id: String = "hearthfolk",
	p_world_seed: int = 4242,
	p_settlement_id: int = 1
) -> void:
	player_slot = clampi(p_slot, 0, 254)
	world_seed = p_world_seed
	settlement_id = maxi(1, p_settlement_id)
	culture_id = _norm_id(p_culture_id)
	if culture_id == "":
		culture_id = "hearthfolk"
	active_skin_id = _norm_id(p_skin_id)
	if active_skin_id == "":
		active_skin_id = culture_id
	rotation = 0.0
	clip_contents = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	name = "CalendarSeasonHud"
	rotation = 0.0
	_ensure_data_loaded()
	_ensure_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	apply_skin(active_skin_id, text_scale, ui_scale, _effective_viewport_h(), use_rot_ground)
	refresh()


func _get_minimum_size() -> Vector2:
	if _root_vbox != null and is_instance_valid(_root_vbox):
		return _root_vbox.get_combined_minimum_size()
	return Vector2(420.0, 120.0)


func _sync_minimum_size() -> void:
	if _root_vbox != null and is_instance_valid(_root_vbox):
		var ms := _root_vbox.get_combined_minimum_size()
		custom_minimum_size = Vector2(0.0, ms.y)
		update_minimum_size()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)
	_moon_texture = null


## Explicit zero-orphan cleanup for scene switches & headless gate suites.
func teardown() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)
	_moon_texture = null
	_season_cards.clear()
	weather_sim = null
	astronomy_sim = null
	_clear_children_immediate(self)
	_root_vbox = null
	_ribbon_panel = null
	_drawer_panel = null
	_ui_built = false


# ==============================================================================
# Public Binding, Skinning, Suppression & ClientPrefs API
# ==============================================================================

## Binds live `WeatherClimateSim`, `AstronomyOmensSim`, settlement culture, and player slot.
func bind_systems(
	p_weather: WeatherClimateSim = null,
	p_astronomy: AstronomyOmensSim = null,
	p_culture_id: String = "",
	p_settlement_name: String = "",
	p_settlement_id: int = -1,
	p_world_seed: int = -1,
	p_slot: int = -1
) -> Dictionary:
	_put_on()
	if p_weather != null:
		weather_sim = p_weather
		current_tick = p_weather.current_tick
	if p_astronomy != null:
		astronomy_sim = p_astronomy
		if p_weather == null:
			current_tick = p_astronomy.current_tick
	if p_culture_id.strip_edges() != "":
		culture_id = _norm_id(p_culture_id)
	if p_settlement_name.strip_edges() != "":
		settlement_name = p_settlement_name.strip_edges()
	if p_settlement_id >= 0:
		settlement_id = maxi(1, p_settlement_id)
	if p_world_seed >= 0:
		world_seed = p_world_seed
	if p_slot >= 0 and p_slot <= 254:
		player_slot = p_slot
	_ensure_data_loaded()
	_ensure_ui()
	return refresh()


## Sets tick directly (syncing bound sims if `sync_sims` is true) and refreshes the ribbon + drawer.
func set_tick(tick: int, sync_sims: bool = false) -> Dictionary:
	current_tick = maxi(0, tick)
	if sync_sims:
		if weather_sim != null:
			weather_sim.advance_to_tick(current_tick)
		if astronomy_sim != null:
			var w_st := weather_sim.weather_state if weather_sim != null else ""
			astronomy_sim.set_time(current_tick, w_st)
	return refresh()


var _owed_dress := []                 # culture, skin, text scale, viewport height, rot ground: what `dress` left for later
## Tests only: hidden, it is dressed on the spot, as before.
static var planted_dress_at_once := false


## The place's culture and skin. Hidden, as it is all through ordinary play, it puts them on when it is next shown or asked
## for anything (some 35 ms, at every door and every wake).
func dress(p_culture_id: String, p_skin_id: String, p_text_scale: float, p_viewport_h: int, p_rot: bool) -> void:
	_owed_dress = [p_culture_id, p_skin_id, p_text_scale, p_viewport_h, p_rot]
	if visible or planted_dress_at_once:
		_put_on()


func _put_on() -> void:
	if _owed_dress.is_empty():
		return
	var d := _owed_dress
	_owed_dress = []
	set_culture(d[0], false)
	apply_skin(d[1], d[2], clampf(ui_scale, 0.75, 1.5), d[3], d[4])


## Switches the active `UiSkin` (`neutral`, `dark`, `dark_rot`, or any culture in `data/cultures/`).
func apply_skin(
	p_skin_id: String,
	p_text_scale: float = -1.0,
	p_ui_scale: float = -1.0,
	p_viewport_h: int = 0,
	p_use_rot_ground: bool = false
) -> Dictionary:
	_put_on()
	var sid := _norm_id(p_skin_id)
	if sid == "":
		sid = "neutral"
	var rot := p_use_rot_ground
	if sid == "dark_rot":
		sid = "dark"
		rot = true
	active_skin_id = sid
	use_rot_ground = rot and (active_skin_id == "dark")
	if p_text_scale > 0.0:
		text_scale = clampf(p_text_scale, 0.85, 1.75)
	if p_ui_scale > 0.0:
		ui_scale = clampf(p_ui_scale, 0.75, 2.0)
	if p_viewport_h > 0:
		viewport_h_override = clampi(p_viewport_h, 720, 2160)

	_ensure_ui()
	var eff_vh := _effective_viewport_h()
	var eff_text_scale := clampf(text_scale * lerpf(1.0, ui_scale, 0.45), 0.75, 1.75)
	_active_spec = UiSkin.get_skin_spec(active_skin_id, "", use_rot_ground)
	_active_theme = UiSkin.build_theme(active_skin_id, eff_text_scale, eff_vh, "", use_rot_ground)
	theme = _active_theme
	_apply_styled_chrome()
	if not _last_state.is_empty():
		_apply_state_to_ui(_last_state)
	return {
		"skin_id": active_skin_id,
		"rot_ground_active": bool(_active_spec.get("rot_ground_active", false)),
		"source": String(_active_spec.get("source", "builtin")),
		"ui_scale": ui_scale,
		"text_scale": text_scale,
	}


## Switches settlement culture (optionally syncing skin to match the culture unless `keep_skin` is true).
func set_culture(p_culture_id: String, sync_skin: bool = true) -> Dictionary:
	_put_on()
	var cid := _norm_id(p_culture_id)
	if cid == "":
		cid = "hearthfolk"
	culture_id = cid
	_ensure_data_loaded()
	if sync_skin:
		apply_skin(culture_id)
	return refresh()


## Applies `ClientPrefs` (`display.ui_scale`, `accessibility.text_size`, `accessibility.colour_blind_cues`)
## from a `ConfigOverrideValidator`, `ClientPrefsStore`, or plain Dictionary.
func apply_client_prefs(prefs_source: Variant, p_slot: int = -1) -> Dictionary:
	_put_on()
	var use_slot := p_slot if (p_slot >= 0 and p_slot <= 254) else player_slot
	var prefs: Dictionary = {}
	if prefs_source is Dictionary:
		prefs = prefs_source as Dictionary
	elif prefs_source is ConfigOverrideValidator:
		prefs = (prefs_source as ConfigOverrideValidator).get_slot_prefs(use_slot)
	elif prefs_source is ClientPrefsStore:
		prefs = (prefs_source as ClientPrefsStore).get_slot_prefs(use_slot)

	if prefs.has("display.ui_scale"):
		ui_scale = clampf(float(prefs["display.ui_scale"]), 0.75, 2.0)
	elif prefs.has("ui_scale"):
		ui_scale = clampf(float(prefs["ui_scale"]), 0.75, 2.0)

	if prefs.has("accessibility.text_size"):
		text_scale = clampf(float(prefs["accessibility.text_size"]), 0.85, 1.75)
	elif prefs.has("text_size"):
		text_scale = clampf(float(prefs["text_size"]), 0.85, 1.75)

	if prefs.has("accessibility.colour_blind_cues"):
		colour_blind_cues = String(prefs["accessibility.colour_blind_cues"]).strip_edges().to_lower()

	apply_skin(active_skin_id, text_scale, ui_scale, _effective_viewport_h(), use_rot_ground)
	if not _last_state.is_empty():
		_apply_state_to_ui(_last_state)
	return {
		"slot": use_slot,
		"ui_scale": ui_scale,
		"text_scale": text_scale,
		"colour_blind_cues": colour_blind_cues,
	}


## PhotoMode visibility suppression hook (matches WorldHudOrchestrator convention).
func set_photo_mode_hidden(hidden: bool) -> void:
	_photo_mode_hidden = hidden
	_sync_visibility()


## PauseMenu visibility suppression hook.
func set_paused_hidden(hidden: bool) -> void:
	_paused_hidden = hidden
	_sync_visibility()


## Optional modal visibility suppression hook.
func set_modal_hidden(hidden: bool) -> void:
	_modal_hidden = hidden
	_sync_visibility()


func is_suppressed() -> bool:
	return _photo_mode_hidden or _paused_hidden or _modal_hidden


func _sync_visibility() -> void:
	var should_show := not is_suppressed()
	if should_show:
		_put_on()
	visible = should_show
	visibility_suppression_changed.emit(should_show, {
		"photo_mode": _photo_mode_hidden,
		"paused": _paused_hidden,
		"modal": _modal_hidden,
	})


## Expands or collapses the 4-Season Festival Almanac & Lunar Calendar Drawer.
func set_almanac_expanded(expanded: bool) -> void:
	_put_on()
	almanac_expanded = expanded
	_ensure_ui()
	if _drawer_panel != null:
		_drawer_panel.visible = almanac_expanded
	if _expand_btn != null:
		_expand_btn.text = ScreenWords.w("calendar.hide_almanac") if almanac_expanded else ScreenWords.w("calendar.n_4_season_almanac")
	_sync_minimum_size()
	almanac_toggled.emit(almanac_expanded)


func toggle_almanac() -> void:
	set_almanac_expanded(not almanac_expanded)


# ==============================================================================
# Pure Calendar, Day-Phase, Weather Impact & Cultural Holiday Math
# ==============================================================================

## Maps 24-hour clock hour (0..23) to evocative Realm day-phase label (`Dawn`/`Morning`/`Noon`/`Dusk`/`Night`/`Midnight`).
static func day_phase_for_hour(hour: int) -> String:
	var h := posmod(hour, 24)
	if h >= 5 and h <= 7:
		return ScreenWords.w("calendar.phase_dawn")
	if h >= 8 and h <= 10:
		return ScreenWords.w("calendar.phase_morning")
	if h >= 11 and h <= 16:
		return ScreenWords.w("calendar.phase_noon")
	if h >= 17 and h <= 20:
		return ScreenWords.w("calendar.phase_dusk")
	if h >= 21 and h <= 22:
		return ScreenWords.w("calendar.phase_night")
	return ScreenWords.w("calendar.midnight")


static func compass_for_azimuth(deg: int) -> String:
	var idx := posmod(int(round(float(posmod(deg, 360)) / 22.5)), 16)
	return COMPASS_POINTS[idx]


static func format_temp_c(temp_dc: int) -> String:
	var whole := temp_dc / 10
	var frac := absi(temp_dc % 10)
	var sign_s := "-" if (temp_dc < 0 and whole == 0) else ""
	return "%s%d.%d°C" % [sign_s, whole, frac]


## Computes deterministic seasonal crop & travel impact telemetry from live `WeatherClimateSim` data.
static func compute_seasonal_impacts(
	season_name: String,
	weather_state: String,
	temp_dc: int,
	wind_dkts: int,
	precip_bps: int,
	visibility_m: int
) -> Dictionary:
	var w := weather_state.strip_edges().to_lower()
	var crop_status := ScreenWords.w("calendar.steady_growth")
	var travel_status := ScreenWords.w("calendar.fair_roads")
	var severity := "calm"

	match w:
		"blizzard":
			crop_status = ScreenWords.w("calendar.deep_freeze")
			travel_status = ScreenWords.w("calendar.whiteout_60")
			severity = "severe"
		"snow":
			crop_status = ScreenWords.w("calendar.frost_cover") if season_name == "Winter" else ScreenWords.w("calendar.late_frost_risk")
			travel_status = ScreenWords.w("calendar.snowbound_35")
			severity = "caution"
		"storm":
			crop_status = ScreenWords.w("calendar.lodged_stalks")
			travel_status = ScreenWords.w("calendar.gale_mud_40")
			severity = "severe"
		"rain":
			crop_status = ScreenWords.w("calendar.hydrated_soil") if season_name in ["Spring", "Summer"] else ScreenWords.w("calendar.soggy_fields")
			travel_status = ScreenWords.w("calendar.muddy_roads_20")
			severity = "caution"
		"fog":
			crop_status = ScreenWords.w("calendar.dew_damp")
			travel_status = ScreenWords.w("calendar.low_sight_m", {"visibility_m": visibility_m})
			severity = "caution"
		"sandstorm":
			crop_status = ScreenWords.w("calendar.silt_scoured")
			travel_status = ScreenWords.w("calendar.dune_drift_50")
			severity = "severe"
		"heatwave":
			crop_status = ScreenWords.w("calendar.parched_crops")
			travel_status = ScreenWords.w("calendar.heat_fatigue_25")
			severity = "severe"
		"overcast":
			crop_status = ScreenWords.w("calendar.cool_canopy") if season_name == "Summer" else (ScreenWords.w("calendar.thaw_cloud") if season_name == "Spring" else (ScreenWords.w("calendar.autumn_mist") if season_name == "Autumn" else ScreenWords.w("calendar.dormant_soil")))
			travel_status = ScreenWords.w("calendar.brisk_winds") if wind_dkts >= 160 else ScreenWords.w("calendar.clear_roads")
			severity = "calm"
		_:
			match season_name:
				"Spring":
					crop_status = ScreenWords.w("calendar.lush_sprouting") if temp_dc >= 80 else ScreenWords.w("calendar.cool_thaw")
				"Summer":
					crop_status = ScreenWords.w("calendar.prime_ripening") if temp_dc <= 280 else ScreenWords.w("calendar.dry_sun")
				"Autumn":
					crop_status = ScreenWords.w("calendar.harvest_prime")
				"Winter":
					crop_status = ScreenWords.w("calendar.frost_dormant") if temp_dc <= 20 else ScreenWords.w("calendar.mild_winter")
			travel_status = ScreenWords.w("calendar.high_winds_15") if wind_dkts >= 180 else ScreenWords.w("calendar.fair_roads")
			severity = "calm"

	if temp_dc <= -50 and severity == "calm":
		severity = "caution"
		crop_status = ScreenWords.w("calendar.hard_frost")
	elif precip_bps >= 7000 and severity == "calm":
		severity = "caution"

	return {
		"crop_impact": crop_status,
		"travel_impact": travel_status,
		"severity": severity,
		"badge_text": ScreenWords.w("calendar.crops_travel", {"crop_status": crop_status, "travel_status": travel_status}),
	}


## How the ways truly are (cloud WE: WeatherActs, what he walks and rides in), "" where the sky's own word above says enough. The page told of mud
## whenever it rained and of fair roads the day after.
static func ground_words(ws: WeatherClimateSim) -> String:
	var lost := roundi((1.0 - WeatherActs.pace(ws, WeatherActs.FOOT)) * 100.0)
	var lies := WeatherActs.lies(ws)
	if WeatherActs.sleet(ws):
		return ScreenWords.w("calendar.sleet_find_roof")
	if lies == WeatherActs.LIES_SLUSH:
		return ScreenWords.w("calendar.snow_thaws", {"lost": lost})
	if lies == WeatherActs.LIES_SNOW:
		return ScreenWords.w("calendar.snow_lies", {"lost": lost})
	if lies == WeatherActs.LIES_MUD:
		return ScreenWords.w("calendar.mud_lies", {"lost": lost})
	if lies == WeatherActs.LIES_DAMP or ws.weather_state == "rain":
		return ScreenWords.w("calendar.damp_earth")
	return ""


# ==============================================================================
# DataRoot Cultural Holidays & `_observances.json` Schedule Loader
# ==============================================================================

func _ensure_data_loaded() -> void:
	if _data_loaded:
		return
	_data_loaded = true
	var obs_raw: Variant = DataRoot.load_json("cultures/_observances.json")
	if obs_raw is Dictionary:
		_observances_data = (obs_raw as Dictionary).duplicate(true)
	var obs_th: Variant = ThemeData.load_json("cultures/_observances.json")
	if obs_th is Dictionary:
		_observances_theme = (obs_th as Dictionary).duplicate(true)


func get_observances_catalog() -> Dictionary:
	_ensure_data_loaded()
	return _observances_data.duplicate(true)


func _load_culture_holidays(cid: String) -> Array[Dictionary]:
	_ensure_data_loaded()
	var clean_id := _norm_id(cid)
	if clean_id == "":
		clean_id = "hearthfolk"
	if _culture_holidays_cache.has(clean_id):
		return (_culture_holidays_cache[clean_id] as Array[Dictionary]).duplicate(true)

	var c_raw: Variant = DataRoot.load_json("cultures/%s.json" % clean_id)
	var t_raw: Variant = ThemeData.load_json("cultures/%s.json" % clean_id)
	var t_dict: Dictionary = t_raw as Dictionary if (t_raw is Dictionary) else {}
	var t_holidays: Dictionary = t_dict.get("holidays", {}) if t_dict.get("holidays") is Dictionary else {}
	var disp_d: Dictionary = t_dict.get("display", {}) if t_dict.get("display") is Dictionary else {}
	_culture_display_cache[clean_id] = String(disp_d.get("name", _humanize(clean_id)))

	var out: Array[Dictionary] = []
	if c_raw is Dictionary and (c_raw as Dictionary).get("holidays") is Array:
		for hv: Variant in ((c_raw as Dictionary)["holidays"] as Array):
			if not (hv is Dictionary):
				continue
			var hd: Dictionary = hv as Dictionary
			var hid := String(hd.get("id", "")).strip_edges()
			if hid == "":
				continue
			var anchor: Dictionary = hd.get("anchor", {}) if hd.get("anchor") is Dictionary else {}
			var atype := String(anchor.get("type", ""))
			var t_entry: Dictionary = t_holidays.get(hid, {}) if t_holidays.get(hid) is Dictionary else {}
			var h_name := String(t_entry.get("name", _humanize(hid)))
			var barks: Array = t_entry.get("bark", []) if t_entry.get("bark") is Array else []
			var acts: Array[String] = []
			if hd.get("activities") is Array:
				for av: Variant in (hd["activities"] as Array):
					acts.append(String(av))

			var rec := {
				"id": hid,
				"name": h_name,
				"culture_id": clean_id,
				"anchor_type": atype,
				"core": bool(hd.get("core", false)),
				"duration_days": maxi(1, int(hd.get("duration_days", 1))),
				"activities": acts,
				"dark": bool(hd.get("dark", false)),
				"dev_note": String(hd.get("dev_note", "")),
				"bark": String(barks[0]) if not barks.is_empty() else "",
				"day_of_year": -1,
				"season": "",
				"month_name": "",
				"day_of_month": 0,
			}

			if atype == "season":
				var doy := _anchor_to_day_of_year(anchor)
				var cal_d := CalendarHud.decompose_tick((doy - 1) * TICKS_PER_DAY)
				rec["day_of_year"] = doy
				rec["season"] = String(cal_d["season"])
				rec["month_name"] = String(cal_d["month_name"])
				rec["day_of_month"] = int(cal_d["day"])
			elif atype == "event":
				rec["season"] = ScreenWords.w("calendar.event")
				rec["event_trigger"] = String(anchor.get("event", ScreenWords.w("calendar.special")))
			elif atype == "chosen":
				rec["season"] = ScreenWords.w("calendar.declared")

			out.append(rec)

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := int(a["day_of_year"])
		var db := int(b["day_of_year"])
		if da < 0 and db < 0:
			return String(a["id"]) < String(b["id"])
		if da < 0:
			return false
		if db < 0:
			return true
		if da != db:
			return da < db
		return String(a["id"]) < String(b["id"])
	)
	_culture_holidays_cache[clean_id] = out
	return out.duplicate(true)


static func _anchor_to_day_of_year(anchor: Dictionary) -> int:
	if anchor.has("year_frac"):
		var yf := clampf(float(anchor["year_frac"]), 0.0, 0.9999)
		return clampi(int(round(yf * float(DAYS_PER_YEAR))) + 1, 1, DAYS_PER_YEAR)
	var sname := String(anchor.get("season", "spring")).strip_edges().to_lower()
	var sidx := 0
	match sname:
		"spring": sidx = 0
		"summer": sidx = 1
		"autumn", "fall": sidx = 2
		"winter": sidx = 3
	var at_f := clampf(float(anchor.get("at", 0.5)), 0.0, 0.9999)
	return clampi(sidx * DAYS_PER_SEASON + int(round(at_f * float(DAYS_PER_SEASON))) + 1, 1, DAYS_PER_YEAR)


## Deterministically derives the active settlement's 3 minor observances from `data/cultures/_observances.json`
## using `culture_weights[culture_id]` and `RealmRng.STREAM_WG_CALENDAR`.
func get_settlement_observances(p_culture_id: String = "", p_settlement_id: int = -1) -> Array[Dictionary]:
	_ensure_data_loaded()
	var cid := _norm_id(p_culture_id) if p_culture_id != "" else culture_id
	var sid := p_settlement_id if p_settlement_id >= 0 else settlement_id
	var cycle_days_map: Dictionary = _observances_data.get("cycle_days", {}) if _observances_data.get("cycle_days") is Dictionary else {}
	var kinds_map: Dictionary = _observances_data.get("kinds", {}) if _observances_data.get("kinds") is Dictionary else {}
	var cw_all: Dictionary = _observances_data.get("culture_weights", {}) if _observances_data.get("culture_weights") is Dictionary else {}
	var cw: Dictionary = cw_all.get(cid, cw_all.get("hearthfolk", {})) as Dictionary
	var theme_names: Dictionary = _observances_theme.get("names", {}) if _observances_theme.get("names") is Dictionary else {}
	var saints_pool: Array = _observances_theme.get("saints_pool", [ScreenWords.w("calendar.saint_wendreda_of_the_bees")]) if _observances_theme.get("saints_pool") is Array else [ScreenWords.w("calendar.saint_wendreda_of_the_bees")]

	var avail_kinds: Array[String] = []
	for k: Variant in cw.keys():
		var ks := String(k)
		if int(cw[k]) > 0 and kinds_map.has(ks):
			avail_kinds.append(ks)
	avail_kinds.sort()

	# Pick up to 3 distinct minor observances deterministically weighted by culture_weights
	var chosen: Array[String] = []
	var pool := avail_kinds.duplicate()
	var target_count := mini(3, pool.size())
	for draw_i in target_count:
		var weights: Array = []
		for pk: String in pool:
			weights.append(float(cw[pk]))
		var picked_idx := RealmRng.pick_weighted(weights, world_seed, sid, RealmRng.STREAM_WG_CALENDAR, 17, draw_i)
		if picked_idx < 0 or picked_idx >= pool.size():
			picked_idx = 0
		chosen.append(pool[picked_idx])
		pool.remove_at(picked_idx)

	var out: Array[Dictionary] = []
	for idx in chosen.size():
		var okind := chosen[idx]
		var kspec: Dictionary = kinds_map.get(okind, {}) as Dictionary
		var cyc := maxi(1, int(cycle_days_map.get(okind, 7)))
		var phase_offset := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_CALENDAR, 31 + idx, 0, 0, cyc - 1)
		var name_tbl: Dictionary = theme_names.get(okind, {}) if theme_names.get(okind) is Dictionary else {}
		var disp := String(name_tbl.get(cid, name_tbl.get("default", _humanize(okind))))
		if disp.contains("{saint}"):
			var s_idx := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_CALENDAR, 47, idx, 0, maxi(0, saints_pool.size() - 1))
			disp = disp.replace("{saint}", String(saints_pool[s_idx]))
		out.append({
			"kind": okind,
			"name": disp,
			"cycle_days": cyc,
			"phase_offset": phase_offset,
			"duration_h": int(kspec.get("duration_h", 6)),
			"visible": String(kspec.get("visible", "")),
			"activities": (kspec.get("activities", []) as Array).duplicate(),
		})
	return out


## Computes exact active holidays & upcoming countdowns for `(total_days, day_of_year)` in `p_culture_id`.
func evaluate_holiday_tracker(total_days: int, day_of_year: int, p_culture_id: String = "") -> Dictionary:
	var cid := _norm_id(p_culture_id) if p_culture_id != "" else culture_id
	var seasonal_holidays := _load_culture_holidays(cid)
	var observances := get_settlement_observances(cid, settlement_id)

	var active_major: Dictionary = {}
	var next_major: Dictionary = {}
	var best_major_days := 999999

	for h: Dictionary in seasonal_holidays:
		var start_doy := int(h.get("day_of_year", -1))
		if start_doy < 1:
			continue
		var dur := maxi(1, int(h.get("duration_days", 1)))
		# Distance from start_doy to current day_of_year (0..359)
		var elapsed := posmod(day_of_year - start_doy, DAYS_PER_YEAR)
		if elapsed < dur:
			if active_major.is_empty() or (bool(h["core"]) and not bool(active_major.get("core", false))):
				active_major = h.duplicate(true)
				active_major["days_until"] = 0
				active_major["active_day_num"] = elapsed + 1
		var until := posmod(start_doy - day_of_year, DAYS_PER_YEAR)
		if until == 0:
			until = DAYS_PER_YEAR
		if until < best_major_days:
			best_major_days = until
			next_major = h.duplicate(true)
			next_major["days_until"] = until

	var active_obs: Dictionary = {}
	var next_obs: Dictionary = {}
	var best_obs_days := 999999
	var obs_with_countdown: Array[Dictionary] = []

	for ob: Dictionary in observances:
		var cyc := maxi(1, int(ob["cycle_days"]))
		var off := int(ob["phase_offset"])
		var rem := posmod(off - total_days, cyc)
		var ob_rec := ob.duplicate(true)
		ob_rec["days_until"] = rem
		obs_with_countdown.append(ob_rec)
		if rem == 0:
			if active_obs.is_empty():
				active_obs = ob_rec
		else:
			if rem < best_obs_days:
				best_obs_days = rem
				next_obs = ob_rec

	if next_obs.is_empty() and not obs_with_countdown.is_empty():
		var first_ob := obs_with_countdown[0].duplicate(true)
		first_ob["days_until"] = int(first_ob["cycle_days"])
		next_obs = first_ob

	var primary_banner := ""
	var minor_banner := ""
	if not active_major.is_empty():
		var dur_m := int(active_major["duration_days"])
		var kind_tag := ScreenWords.w("calendar.core_festival") if bool(active_major["core"]) else ScreenWords.w("calendar.seasonal_holiday")
		var day_str := ScreenWords.w("calendar.day_3", {"active_day_num": int(active_major["active_day_num"]), "dur_m": dur_m}) if dur_m > 1 else ""
		primary_banner = ScreenWords.w("calendar.today", {"name": String(active_major["name"]), "kind_tag": kind_tag, "day_str": day_str})
	elif not next_major.is_empty():
		var du := int(next_major["days_until"])
		var day_word := "day" if du == 1 else "days"
		primary_banner = ScreenWords.w("calendar.in_day", {"du": du, "day_word": day_word, "name": String(next_major["name"]), "month_name": String(next_major["month_name"]), "day_of_month": int(next_major["day_of_month"])})
	else:
		primary_banner = ScreenWords.w("calendar.no_seasonal_holiday_scheduled")

	if not active_obs.is_empty():
		minor_banner = ScreenWords.w("calendar.observance_today_h", {"name": String(active_obs["name"]), "duration_h": int(active_obs["duration_h"])})
	elif not next_obs.is_empty():
		var od := int(next_obs["days_until"])
		var ow := "day" if od == 1 else "days"
		minor_banner = ScreenWords.w("calendar.next_observance_in", {"name": String(next_obs["name"]), "od": od, "ow": ow})

	return {
		"culture_id": cid,
		"culture_display_name": String(_culture_display_cache.get(cid, _humanize(cid))),
		"active_major": active_major,
		"next_major": next_major,
		"active_observance": active_obs,
		"next_observance": next_obs,
		"is_holiday_today": not active_major.is_empty(),
		"is_observance_today": not active_obs.is_empty(),
		"days_until_next_major": 0 if not active_major.is_empty() else int(next_major.get("days_until", -1)),
		"primary_banner": primary_banner,
		"minor_banner": minor_banner,
		"all_holidays": seasonal_holidays,
		"settlement_observances": obs_with_countdown,
	}


# ==============================================================================
# Live Refresh & State Snapshot
# ==============================================================================

## Recomputes all calendar, weather, astronomy & cultural holiday fields and updates all UI controls.
func refresh() -> Dictionary:
	_put_on()
	_ensure_data_loaded()
	_ensure_ui()
	if _active_theme == null:
		apply_skin(active_skin_id, text_scale, ui_scale, _effective_viewport_h(), use_rot_ground)

	var tick := current_tick
	if weather_sim != null:
		tick = weather_sim.current_tick
	elif astronomy_sim != null:
		tick = astronomy_sim.current_tick
	current_tick = tick

	var cal := CalendarHud.decompose_tick(tick)
	var total_days := int(cal["total_days"])
	var year_num := int(cal["year"])
	var season_name := String(cal["season"])
	var month_name := String(cal["month_name"])
	var day_of_month := int(cal["day"])
	var day_of_year := int(cal["day_of_year"])
	var hour := int(cal["hour"])
	var minute := int(cal["minute"])
	var time_24h := String(cal["time_24h"])
	var day_phase := day_phase_for_hour(hour)

	# 1. Live WeatherClimateSim snapshot
	var w_snap: Dictionary = {}
	var biome_id := "temperate_meadow"
	var biome_name := ScreenWords.w("calendar.temperate_meadow")
	var w_state := "clear"
	var w_label := ScreenWords.w("calendar.clear")
	var temp_dc := 160
	var wind_dkts := 80
	var wind_az := 240
	var precip_bps := 0
	var visibility_m := 800
	var is_severe := false
	if weather_sim != null:
		w_snap = weather_sim.get_snapshot()
		biome_id = String(w_snap.get("biome_id", biome_id))
		biome_name = String(w_snap.get("biome_name", biome_name))
		w_state = String(w_snap.get("weather_state", w_state))
		w_label = String(w_snap.get("weather_label", w_label))
		temp_dc = int(w_snap.get("ambient_temp_dc", temp_dc))
		wind_dkts = int(w_snap.get("wind_speed_dkts", wind_dkts))
		wind_az = int(w_snap.get("wind_azimuth_deg", wind_az))
		precip_bps = int(w_snap.get("precipitation_bps", precip_bps))
		visibility_m = int(w_snap.get("visibility_m", visibility_m))
		is_severe = bool(w_snap.get("is_severe", false))

	var impacts := compute_seasonal_impacts(season_name, w_state, temp_dc, wind_dkts, precip_bps, visibility_m)
	if weather_sim != null and WeatherActs.strength(weather_sim) > 0.0:
		var underfoot := ground_words(weather_sim)
		if underfoot != "":
			impacts["travel_impact"] = underfoot
			impacts["badge_text"] = ScreenWords.w("calendar.crops_travel", {"crop_status": impacts["crop_impact"], "travel_status": underfoot})
	var wind_dir := compass_for_azimuth(wind_az)
	var temp_str := format_temp_c(temp_dc)

	# 2. Live AstronomyOmensSim ephemeris
	var eph: Dictionary = {}
	var ev: Dictionary = {}
	var tide: Dictionary = {}
	var zenith_names: Array[String] = []
	var next_omen_forecast := ScreenWords.w("calendar.no_eclipse_within_90_days")
	if astronomy_sim != null:
		eph = astronomy_sim.get_ephemeris_at_tick(tick, w_state)
		ev = eph.get("events", {}) as Dictionary
		tide = eph.get("tide", {}) as Dictionary
		for zid_v: Variant in (eph.get("zenith_constellations", []) as Array):
			var zid := String(zid_v)
			var cname := astronomy_sim.get_constellation_cultural_name(zid, culture_id)
			zenith_names.append(cname if cname != "" else _humanize(zid))
		var scan := astronomy_sim.scan_celestial_events(total_days + 1, 90)
		var soonest_d := 9999
		var soonest_lbl := ""
		for bm: Dictionary in (scan.get("blood_moons", []) as Array):
			var dt := int(bm["total_days"]) - total_days
			if dt > 0 and dt < soonest_d:
				soonest_d = dt
				soonest_lbl = ScreenWords.w("calendar.blood_moon_in_d", {"dt": dt, "date_display": String(bm["date_display"])})
		for se: Dictionary in (scan.get("solar_eclipses", []) as Array):
			var dt := int(se["total_days"]) - total_days
			if dt > 0 and dt < soonest_d:
				soonest_d = dt
				soonest_lbl = ScreenWords.w("calendar.solar_eclipse_in_d", {"dt": dt, "date_display": String(se["date_display"])})
		for cm: Dictionary in (scan.get("comets", []) as Array):
			var dt := int(cm["total_days"]) - total_days
			if dt > 0 and dt < soonest_d:
				soonest_d = dt
				soonest_lbl = ScreenWords.w("calendar.comet_in_d", {"comet_name": String(cm["comet_name"]), "dt": dt})
		if soonest_lbl != "":
			next_omen_forecast = soonest_lbl

	var lunar_day := int(eph.get("lunar_day", posmod(total_days, AstronomyOmensSim.LUNAR_CYCLE_DAYS)))
	var lunar_phase := String(eph.get("lunar_phase", AstronomyOmensSim.phase_name_for_lunar_day(lunar_day)))
	var lunar_illum_bps := int(eph.get("lunar_illumination_bps", AstronomyOmensSim.illumination_bps_for_day(total_days)))
	var is_blood := bool(ev.get("is_blood_moon", false))
	var is_eclipse := bool(ev.get("is_solar_eclipse", false))
	var is_comet := bool(ev.get("is_comet_passage", false))
	var comet_name := String(ev.get("comet_name", ""))
	var primary_omen := String(ev.get("primary_omen", ""))
	var tide_regime := String(eph.get("tide_regime", "moderate_tide"))
	var tide_mm := int(eph.get("tide_level_mm", 1500))

	# 3. Live Cultural Holidays & `_observances.json`
	var hol := evaluate_holiday_tracker(total_days, day_of_year, culture_id)

	# 4. Biome 4-Season Almanac Profiles
	var season_climates: Dictionary = {}
	for s_idx in SEASONS.size():
		var sname := SEASONS[s_idx]
		if weather_sim != null:
			var prof := weather_sim.get_biome_seasonal_profile(biome_id, s_idx)
			season_climates[sname] = {
				"mean_temp_str": format_temp_c(int(prof["mean_temp_dc"])),
				"day_temp_str": format_temp_c(int(prof["mean_day_temp_dc"])),
				"night_temp_str": format_temp_c(int(prof["mean_night_temp_dc"])),
				"dominant_weather": _dominant_weather(prof.get("state_weights_bps", {}) as Dictionary),
			}
		else:
			season_climates[sname] = {
				"mean_temp_str": ["14.0°C", "23.0°C", "11.5°C", "-1.0°C"][s_idx],
				"day_temp_str": ["17.5°C", "27.0°C", "14.5°C", "2.0°C"][s_idx],
				"night_temp_str": ["10.5°C", "19.0°C", "8.5°C", "-4.0°C"][s_idx],
				"dominant_weather": [ScreenWords.w("calendar.rain"), ScreenWords.w("calendar.clear"), ScreenWords.w("calendar.fog"), ScreenWords.w("calendar.snow")][s_idx],
			}

	_last_state = {
		"player_slot": player_slot,
		"tick": tick,
		"total_days": total_days,
		"year": year_num,
		"season": season_name,
		"month_name": month_name,
		"day": day_of_month,
		"day_of_year": day_of_year,
		"hour": hour,
		"minute": minute,
		"time_24h": time_24h,
		"day_phase": day_phase,
		"settlement_name": settlement_name,
		"settlement_id": settlement_id,
		"culture_id": culture_id,
		"culture_display_name": String(hol["culture_display_name"]),
		"skin_id": active_skin_id,
		"rot_ground_active": bool(_active_spec.get("rot_ground_active", false)),
		"biome_id": biome_id,
		"biome_name": biome_name,
		"weather_state": w_state,
		"weather_label": w_label,
		"ambient_temp_dc": temp_dc,
		"temp_str": temp_str,
		"wind_speed_dkts": wind_dkts,
		"wind_dir": wind_dir,
		"visibility_m": visibility_m,
		"is_severe_weather": is_severe,
		"crop_impact": String(impacts["crop_impact"]),
		"travel_impact": String(impacts["travel_impact"]),
		"impact_severity": String(impacts["severity"]),
		"impact_badge_text": String(impacts["badge_text"]),
		"lunar_day": lunar_day,
		"lunar_phase": lunar_phase,
		"lunar_illumination_pct": lunar_illum_bps / 100,
		"is_blood_moon": is_blood,
		"is_solar_eclipse": is_eclipse,
		"is_comet_passage": is_comet,
		"comet_name": comet_name,
		"primary_omen": primary_omen,
		"tide_regime": tide_regime,
		"tide_level_mm": tide_mm,
		"zenith_constellations": zenith_names,
		"next_omen_forecast": next_omen_forecast,
		"holiday_tracker": hol,
		"season_climates": season_climates,
		"almanac_expanded": almanac_expanded,
		"ui_scale": ui_scale,
		"text_scale": text_scale,
		"colour_blind_cues": colour_blind_cues,
		"suppressed": is_suppressed(),
	}

	_apply_state_to_ui(_last_state)
	hud_refreshed.emit(get_almanac_state())
	return get_almanac_state()


## Returns full structured HUD & almanac telemetry + live UI texts for inspection/testing.
func get_almanac_state() -> Dictionary:
	var out := _last_state.duplicate(true)
	out["ui_season_text"] = _season_badge_lbl.text if _season_badge_lbl != null else ""
	out["ui_date_text"] = _date_lbl.text if _date_lbl != null else ""
	out["ui_year_text"] = _year_lbl.text if _year_lbl != null else ""
	out["ui_clock_phase_text"] = _clock_phase_lbl.text if _clock_phase_lbl != null else ""
	out["ui_weather_text"] = _weather_main_lbl.text if _weather_main_lbl != null else ""
	out["ui_impact_text"] = _weather_impact_lbl.text if _weather_impact_lbl != null else ""
	out["ui_lunar_text"] = _lunar_phase_lbl.text if _lunar_phase_lbl != null else ""
	out["ui_omen_text"] = _omen_lbl.text if _omen_lbl != null else ""
	out["ui_holiday_text"] = _holiday_primary_lbl.text if _holiday_primary_lbl != null else ""
	out["ui_observance_text"] = _holiday_minor_lbl.text if _holiday_minor_lbl != null else ""
	out["ui_visible"] = visible
	out["upright"] = is_all_upright()
	return out


## Returns WCAG 2.1 contrast audit across body, muted, seasonal accents & pills on the active skin.
func get_contrast_report() -> Dictionary:
	_ensure_ui()
	if _active_spec.is_empty():
		apply_skin(active_skin_id)
	var ground: Color = _active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted: Color = _active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	var body_ratio := UiSkin.contrast_ratio(ink, ground)
	var muted_ratio := UiSkin.contrast_ratio(muted, ground)
	var min_season := 99.0
	var s_ratios: Dictionary = {}
	for sname: String in SEASONS:
		var col := _season_accent_color(sname)
		var r := UiSkin.contrast_ratio(col, ground)
		s_ratios[sname] = r
		min_season = minf(min_season, r)
	var min_all := minf(body_ratio, minf(muted_ratio, min_season))
	return {
		"skin_id": active_skin_id,
		"body_contrast": body_ratio,
		"muted_contrast": muted_ratio,
		"season_contrasts": s_ratios,
		"min_contrast": min_all,
		"passes_wcag_aa": min_all >= UiSkin.MIN_WCAG_BODY_CONTRAST,
	}


func is_all_upright() -> bool:
	if absf(rotation) > 0.0001:
		return false
	return _check_tree_upright(self)


static func _check_tree_upright(node: Node) -> bool:
	if node is Control and absf((node as Control).rotation) > 0.0001:
		return false
	for ch: Node in node.get_children():
		if not _check_tree_upright(ch):
			return false
	return true


## Lossless JSON-safe state export (NO `save`/`load`/`to_dict`/`from_dict`, NO `var_to_bytes`).
func export_state_dict() -> Dictionary:
	var raw := {
		"format": STATE_FORMAT,
		"version": STATE_VERSION,
		"player_slot": player_slot,
		"world_seed": world_seed,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"culture_id": culture_id,
		"active_skin_id": active_skin_id,
		"use_rot_ground": use_rot_ground,
		"current_tick": current_tick,
		"ui_scale": snappedf(ui_scale, 0.0001),
		"text_scale": snappedf(text_scale, 0.0001),
		"colour_blind_cues": colour_blind_cues,
		"almanac_expanded": almanac_expanded,
		"photo_mode_hidden": _photo_mode_hidden,
		"paused_hidden": _paused_hidden,
		"modal_hidden": _modal_hidden,
	}
	var enc := RealmRng.encode_json_safe_checked(raw)
	if not bool(enc["ok"]):
		return raw
	return enc["value"] as Dictionary


## Lossless state import restoring HUD configuration, tick, skin, prefs & visibility flags.
func import_state_dict(raw_state: Variant) -> Dictionary:
	if not (raw_state is Dictionary):
		return {"ok": false, "error": "calendar HUD state must be a Dictionary"}
	var dec := RealmRng.decode_json_safe_checked(raw_state)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": String(dec.get("error", ScreenWords.w("calendar.invalid_calendar_hud_state")))}
	var d: Dictionary = dec["value"] as Dictionary
	if String(d.get("format", "")) != STATE_FORMAT:
		return {"ok": false, "error": "unexpected format '%s'" % String(d.get("format", ""))}

	player_slot = clampi(int(d.get("player_slot", 0)), 0, 254)
	world_seed = int(d.get("world_seed", 4242))
	settlement_id = maxi(1, int(d.get("settlement_id", 1)))
	settlement_name = String(d.get("settlement_name", ScreenWords.w("calendar.alderbrook")))
	culture_id = _norm_id(String(d.get("culture_id", "hearthfolk")))
	active_skin_id = _norm_id(String(d.get("active_skin_id", culture_id)))
	use_rot_ground = bool(d.get("use_rot_ground", false))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	ui_scale = clampf(float(d.get("ui_scale", 1.0)), 0.75, 2.0)
	text_scale = clampf(float(d.get("text_scale", 1.0)), 0.85, 1.75)
	colour_blind_cues = String(d.get("colour_blind_cues", "off"))
	almanac_expanded = bool(d.get("almanac_expanded", false))
	_photo_mode_hidden = bool(d.get("photo_mode_hidden", false))
	_paused_hidden = bool(d.get("paused_hidden", false))
	_modal_hidden = bool(d.get("modal_hidden", false))

	apply_skin(active_skin_id, text_scale, ui_scale, _effective_viewport_h(), use_rot_ground)
	set_almanac_expanded(almanac_expanded)
	_sync_visibility()
	refresh()
	return {"ok": true, "error": ""}


# ==============================================================================
# Internal UI Construction & Styling (UiSkin Grounded, Zero Raw Keys)
# ==============================================================================

func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "CalendarAlmanacRoot"
	_root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override(&"separation", 8)
	_root_vbox.rotation = 0.0
	_root_vbox.minimum_size_changed.connect(_sync_minimum_size)
	add_child(_root_vbox)

	# --- Compact Almanac HUD Ribbon ---
	_ribbon_panel = PanelContainer.new()
	_ribbon_panel.name = "AlmanacRibbonPanel"
	_ribbon_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ribbon_panel.rotation = 0.0
	_root_vbox.add_child(_ribbon_panel)

	_ribbon_vbox = VBoxContainer.new()
	_ribbon_vbox.name = "AlmanacRibbonVBox"
	_ribbon_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ribbon_vbox.add_theme_constant_override(&"separation", 6)
	_ribbon_vbox.rotation = 0.0
	_ribbon_panel.add_child(_ribbon_vbox)

	# Row 1: Season Crest + Date + Year + Clock/Day-Phase + Expand Button
	var top_row := HBoxContainer.new()
	top_row.name = "CalendarHeaderRow"
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override(&"separation", 10)
	top_row.rotation = 0.0
	_ribbon_vbox.add_child(top_row)

	_season_swatch = ColorRect.new()
	_season_swatch.name = "SeasonEmblemSwatch"
	_season_swatch.custom_minimum_size = Vector2(7.0, 22.0)
	_season_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_season_swatch.rotation = 0.0
	top_row.add_child(_season_swatch)

	_season_badge_lbl = Label.new()
	_season_badge_lbl.name = "SeasonLabel"
	_season_badge_lbl.theme_type_variation = &"SectionLabel"
	_season_badge_lbl.text = ScreenWords.w("calendar.spring")
	_season_badge_lbl.rotation = 0.0
	top_row.add_child(_season_badge_lbl)

	_date_lbl = Label.new()
	_date_lbl.name = "DateLabel"
	_date_lbl.text = ScreenWords.w("calendar.day_1", {"chronicleformat": ChronicleFormat.month_names()[0]})
	_date_lbl.rotation = 0.0
	top_row.add_child(_date_lbl)

	_year_lbl = Label.new()
	_year_lbl.name = "YearLabel"
	_year_lbl.theme_type_variation = &"SectionLabel"
	_year_lbl.text = ScreenWords.w("calendar.year_1")
	_year_lbl.rotation = 0.0
	top_row.add_child(_year_lbl)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)

	_clock_phase_lbl = Label.new()
	_clock_phase_lbl.name = "ClockPhaseLabel"
	_clock_phase_lbl.text = ScreenWords.w("calendar.n_12_00_noon")
	_clock_phase_lbl.rotation = 0.0
	top_row.add_child(_clock_phase_lbl)

	_place_culture_lbl = Label.new()
	_place_culture_lbl.name = "PlaceCultureLabel"
	_place_culture_lbl.theme_type_variation = &"SubtitleLabel"
	_place_culture_lbl.text = ScreenWords.w("calendar.alderbrook_hearthfolk")
	_place_culture_lbl.rotation = 0.0
	top_row.add_child(_place_culture_lbl)

	_expand_btn = Button.new()
	_expand_btn.name = "AlmanacToggleButton"
	_expand_btn.text = ScreenWords.w("calendar.n_4_season_almanac")
	_expand_btn.focus_mode = Control.FOCUS_NONE
	_expand_btn.rotation = 0.0
	_expand_btn.pressed.connect(toggle_almanac)
	top_row.add_child(_expand_btn)

	# Row 2: WeatherClimateSim (Left) + AstronomyOmensSim Lunar & Omen (Right)
	_mid_row = HBoxContainer.new()
	_mid_row.name = "WeatherAstronomyRow"
	_mid_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mid_row.add_theme_constant_override(&"separation", 8)
	_mid_row.rotation = 0.0
	_ribbon_vbox.add_child(_mid_row)

	_weather_panel = PanelContainer.new()
	_weather_panel.name = "WeatherForecastPanel"
	_weather_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weather_panel.rotation = 0.0
	_mid_row.add_child(_weather_panel)

	var w_vb := VBoxContainer.new()
	w_vb.add_theme_constant_override(&"separation", 2)
	w_vb.rotation = 0.0
	_weather_panel.add_child(w_vb)

	_weather_main_lbl = Label.new()
	_weather_main_lbl.name = "WeatherMainLabel"
	_weather_main_lbl.text = ScreenWords.w("calendar.clear_16_0_c_wind_wsw_8_0_kt")
	_weather_main_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weather_main_lbl.rotation = 0.0
	w_vb.add_child(_weather_main_lbl)

	_weather_impact_lbl = Label.new()
	_weather_impact_lbl.name = "WeatherImpactLabel"
	_weather_impact_lbl.theme_type_variation = &"SubtitleLabel"
	_weather_impact_lbl.text = ScreenWords.w("calendar.crops_lush_sprouting_travel")
	_weather_impact_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weather_impact_lbl.rotation = 0.0
	w_vb.add_child(_weather_impact_lbl)

	_lunar_panel = PanelContainer.new()
	_lunar_panel.name = "LunarOmenPanel"
	_lunar_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lunar_panel.rotation = 0.0
	_mid_row.add_child(_lunar_panel)

	var l_hb := HBoxContainer.new()
	l_hb.add_theme_constant_override(&"separation", 10)
	l_hb.rotation = 0.0
	_lunar_panel.add_child(l_hb)

	_moon_tex_rect = TextureRect.new()
	_moon_tex_rect.name = "LunarPhaseDisc"
	_moon_tex_rect.custom_minimum_size = Vector2(36.0, 36.0)
	_moon_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moon_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moon_tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_moon_tex_rect.rotation = 0.0
	l_hb.add_child(_moon_tex_rect)

	var l_vb := VBoxContainer.new()
	l_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_vb.add_theme_constant_override(&"separation", 3)
	l_vb.rotation = 0.0
	l_hb.add_child(l_vb)

	_lunar_phase_lbl = Label.new()
	_lunar_phase_lbl.name = "LunarPhaseLabel"
	_lunar_phase_lbl.text = ScreenWords.w("calendar.waxing_gibbous_81_day_11_28")
	_lunar_phase_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lunar_phase_lbl.rotation = 0.0
	l_vb.add_child(_lunar_phase_lbl)

	_omen_pill = PanelContainer.new()
	_omen_pill.name = "CelestialOmenPill"
	_omen_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_omen_pill.rotation = 0.0
	l_vb.add_child(_omen_pill)

	_omen_lbl = Label.new()
	_omen_lbl.name = "CelestialOmenLabel"
	_omen_lbl.theme_type_variation = &"SectionLabel"
	_omen_lbl.text = ScreenWords.w("calendar.omen_clear_heavens")
	_omen_lbl.rotation = 0.0
	_omen_pill.add_child(_omen_lbl)

	# Row 3: Cultural Holiday & Observances Countdown Strip
	_holiday_panel = PanelContainer.new()
	_holiday_panel.name = "HolidayCountdownPanel"
	_holiday_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holiday_panel.rotation = 0.0
	_ribbon_vbox.add_child(_holiday_panel)

	var h_hb := HBoxContainer.new()
	h_hb.add_theme_constant_override(&"separation", 12)
	h_hb.rotation = 0.0
	_holiday_panel.add_child(h_hb)

	_holiday_primary_lbl = Label.new()
	_holiday_primary_lbl.name = "HolidayPrimaryLabel"
	_holiday_primary_lbl.text = ScreenWords.w("calendar.in_2_days_harvest_home")
	_holiday_primary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holiday_primary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_holiday_primary_lbl.rotation = 0.0
	h_hb.add_child(_holiday_primary_lbl)

	_holiday_minor_lbl = Label.new()
	_holiday_minor_lbl.name = "ObservanceMinorLabel"
	_holiday_minor_lbl.theme_type_variation = &"SubtitleLabel"
	_holiday_minor_lbl.text = ScreenWords.w("calendar.next_observance_market_day_in_3")
	_holiday_minor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_holiday_minor_lbl.rotation = 0.0
	h_hb.add_child(_holiday_minor_lbl)

	# --- Expandable 4-Season Festival Almanac & Lunar Calendar Drawer ---
	_drawer_panel = PanelContainer.new()
	_drawer_panel.name = "FourSeasonAlmanacDrawer"
	_drawer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_panel.visible = almanac_expanded
	_drawer_panel.rotation = 0.0
	_root_vbox.add_child(_drawer_panel)

	_drawer_vbox = VBoxContainer.new()
	_drawer_vbox.name = "AlmanacDrawerVBox"
	_drawer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_vbox.add_theme_constant_override(&"separation", 8)
	_drawer_vbox.rotation = 0.0
	_drawer_panel.add_child(_drawer_vbox)

	var d_hdr_row := HBoxContainer.new()
	d_hdr_row.add_theme_constant_override(&"separation", 12)
	d_hdr_row.rotation = 0.0
	_drawer_vbox.add_child(d_hdr_row)

	_drawer_title_lbl = Label.new()
	_drawer_title_lbl.name = "AlmanacDrawerTitle"
	_drawer_title_lbl.theme_type_variation = &"TitleLabel"
	_drawer_title_lbl.text = ScreenWords.w("calendar.four_season_festival_almanac")
	_drawer_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_title_lbl.rotation = 0.0
	d_hdr_row.add_child(_drawer_title_lbl)

	_drawer_sub_lbl = Label.new()
	_drawer_sub_lbl.name = "AlmanacDrawerSubtitle"
	_drawer_sub_lbl.theme_type_variation = &"SubtitleLabel"
	_drawer_sub_lbl.text = ScreenWords.w("calendar.hearthfolk_calendar_360_days_28")
	_drawer_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_drawer_sub_lbl.rotation = 0.0
	d_hdr_row.add_child(_drawer_sub_lbl)

	var d_sep := HSeparator.new()
	d_sep.rotation = 0.0
	_drawer_vbox.add_child(d_sep)

	_seasons_grid = GridContainer.new()
	_seasons_grid.name = "FourSeasonsGrid"
	_seasons_grid.columns = 4
	_seasons_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seasons_grid.add_theme_constant_override(&"h_separation", 8)
	_seasons_grid.add_theme_constant_override(&"v_separation", 8)
	_seasons_grid.rotation = 0.0
	_drawer_vbox.add_child(_seasons_grid)

	for sname: String in SEASONS:
		var sc := PanelContainer.new()
		sc.name = "SeasonCard_%s" % sname
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.rotation = 0.0
		_seasons_grid.add_child(sc)

		var svb := VBoxContainer.new()
		svb.add_theme_constant_override(&"separation", 3)
		svb.rotation = 0.0
		sc.add_child(svb)

		var shdr := Label.new()
		shdr.name = "SeasonCardHdr_%s" % sname
		shdr.theme_type_variation = &"SectionLabel"
		shdr.text = sname.to_upper()
		shdr.rotation = 0.0
		svb.add_child(shdr)

		var smonths := Label.new()
		smonths.name = "SeasonCardMonths_%s" % sname
		smonths.theme_type_variation = &"SubtitleLabel"
		smonths.text = " · ".join(season_months(sname))
		smonths.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		smonths.rotation = 0.0
		svb.add_child(smonths)

		var sclima := Label.new()
		sclima.name = "SeasonCardClimate_%s" % sname
		sclima.text = ScreenWords.w("calendar.mean_14_0_c_rain")
		sclima.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sclima.rotation = 0.0
		svb.add_child(sclima)

		var shols := Label.new()
		shols.name = "SeasonCardHolidays_%s" % sname
		shols.text = ScreenWords.w("calendar.none")
		shols.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		shols.rotation = 0.0
		svb.add_child(shols)

		_season_cards[sname] = {
			"panel": sc,
			"hdr": shdr,
			"months": smonths,
			"climate": sclima,
			"holidays": shols,
		}

	var bottom_drawer_row := HBoxContainer.new()
	bottom_drawer_row.name = "AlmanacLowerRow"
	bottom_drawer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_drawer_row.add_theme_constant_override(&"separation", 8)
	bottom_drawer_row.rotation = 0.0
	_drawer_vbox.add_child(bottom_drawer_row)

	_observances_box = PanelContainer.new()
	_observances_box.name = "SettlementObservancesBox"
	_observances_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_observances_box.rotation = 0.0
	bottom_drawer_row.add_child(_observances_box)

	var ob_vb := VBoxContainer.new()
	ob_vb.add_theme_constant_override(&"separation", 3)
	ob_vb.rotation = 0.0
	_observances_box.add_child(ob_vb)

	_observances_hdr_lbl = Label.new()
	_observances_hdr_lbl.theme_type_variation = &"SectionLabel"
	_observances_hdr_lbl.text = ScreenWords.w("calendar.local_settlement_observances")
	_observances_hdr_lbl.rotation = 0.0
	ob_vb.add_child(_observances_hdr_lbl)

	_observances_body_lbl = Label.new()
	_observances_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_observances_body_lbl.rotation = 0.0
	ob_vb.add_child(_observances_body_lbl)

	_ephemeris_box = PanelContainer.new()
	_ephemeris_box.name = "LunarEphemerisBox"
	_ephemeris_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ephemeris_box.rotation = 0.0
	bottom_drawer_row.add_child(_ephemeris_box)

	var ep_vb := VBoxContainer.new()
	ep_vb.add_theme_constant_override(&"separation", 3)
	ep_vb.rotation = 0.0
	_ephemeris_box.add_child(ep_vb)

	_ephemeris_hdr_lbl = Label.new()
	_ephemeris_hdr_lbl.theme_type_variation = &"SectionLabel"
	_ephemeris_hdr_lbl.text = ScreenWords.w("calendar.lunar_ephemeris_tides")
	_ephemeris_hdr_lbl.rotation = 0.0
	ep_vb.add_child(_ephemeris_hdr_lbl)

	_ephemeris_body_lbl = Label.new()
	_ephemeris_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ephemeris_body_lbl.rotation = 0.0
	ep_vb.add_child(_ephemeris_body_lbl)


func _apply_styled_chrome() -> void:
	if not _ui_built or _active_spec.is_empty():
		return
	var ground: Color = _active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted: Color = _active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	var label_ink: Color = _active_spec.get("label_ink_color", Color.html("#d4b06a"))
	var accent: Color = _active_spec.get("accent_color", Color.html("#7a2a22"))
	var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
	var radius := clampi(int(_active_spec.get("radius", 2)), 0, 4)
	var is_dark := UiSkin.relative_luminance(ground) < 0.25

	var pad_h := int(round(14.0 * clampf(ui_scale, 0.85, 1.35)))
	var pad_v := int(round(10.0 * clampf(ui_scale, 0.85, 1.35)))

	# Ribbon outer frame (compact, crisp medieval ledger bar matching UiSkin ground/metal)
	var rib_sb := StyleBoxFlat.new()
	rib_sb.bg_color = Color(ground.r, ground.g, ground.b, 0.96)
	rib_sb.border_color = metal
	rib_sb.set_border_width_all(2)
	rib_sb.set_corner_radius_all(radius)
	rib_sb.content_margin_left = pad_h
	rib_sb.content_margin_right = pad_h
	rib_sb.content_margin_top = pad_v
	rib_sb.content_margin_bottom = pad_v
	rib_sb.shadow_color = Color(0.03, 0.02, 0.01, 0.45)
	rib_sb.shadow_size = 10
	if _ribbon_panel != null:
		_ribbon_panel.theme = _active_theme
		_ribbon_panel.add_theme_stylebox_override(&"panel", rib_sb)

	# Drawer panel (generous margins matching UiSkin rules)
	var drw_sb := StyleBoxFlat.new()
	drw_sb.bg_color = Color(ground.r, ground.g, ground.b, 0.98)
	drw_sb.border_color = metal
	drw_sb.set_border_width_all(2)
	drw_sb.set_corner_radius_all(radius)
	drw_sb.content_margin_left = maxi(16, pad_h + 4)
	drw_sb.content_margin_right = maxi(16, pad_h + 4)
	drw_sb.content_margin_top = maxi(12, pad_v + 2)
	drw_sb.content_margin_bottom = maxi(12, pad_v + 2)
	if _drawer_panel != null:
		_drawer_panel.theme = _active_theme
		_drawer_panel.add_theme_stylebox_override(&"panel", drw_sb)

	# Recessed interior sub-boxes
	var recess_bg := ground.lightened(0.08) if is_dark else ground.darkened(0.06)
	var recess_sb := StyleBoxFlat.new()
	recess_sb.bg_color = Color(recess_bg.r, recess_bg.g, recess_bg.b, 0.94)
	recess_sb.border_color = Color(metal.r, metal.g, metal.b, 0.72)
	recess_sb.set_border_width_all(1)
	recess_sb.set_corner_radius_all(maxi(1, radius))
	recess_sb.content_margin_left = 10
	recess_sb.content_margin_right = 10
	recess_sb.content_margin_top = 6
	recess_sb.content_margin_bottom = 6

	for box: PanelContainer in [_weather_panel, _lunar_panel, _holiday_panel, _observances_box, _ephemeris_box]:
		if box != null:
			box.add_theme_stylebox_override(&"panel", recess_sb.duplicate())

	# Scaled readable font sizes (EB Garamond body + Cinzel section labels)
	var s_mult := clampf(text_scale * lerpf(1.0, ui_scale, 0.35), 0.85, 1.65)
	var body_px := clampi(int(round(14.0 * s_mult)), 12, 24)
	var sub_px := clampi(int(round(12.0 * s_mult)), 11, 20)
	var sec_px := clampi(int(round(11.0 * s_mult)), 10, 18)
	var title_px := clampi(int(round(20.0 * s_mult)), 16, 32)

	for lbl: Label in [_date_lbl, _clock_phase_lbl, _weather_main_lbl, _lunar_phase_lbl, _holiday_primary_lbl]:
		if lbl != null:
			lbl.add_theme_color_override(&"font_color", ink)
			lbl.add_theme_font_size_override(&"font_size", body_px)
	for lbl: Label in [_place_culture_lbl, _weather_impact_lbl, _holiday_minor_lbl, _drawer_sub_lbl, _observances_body_lbl, _ephemeris_body_lbl]:
		if lbl != null:
			lbl.add_theme_color_override(&"font_color", muted)
			lbl.add_theme_font_size_override(&"font_size", sub_px)
	for lbl: Label in [_year_lbl, _observances_hdr_lbl, _ephemeris_hdr_lbl]:
		if lbl != null:
			lbl.add_theme_color_override(&"font_color", label_ink)
			lbl.add_theme_font_size_override(&"font_size", sec_px)
	if _season_badge_lbl != null:
		_season_badge_lbl.add_theme_font_size_override(&"font_size", sec_px + 1)
	if _drawer_title_lbl != null:
		_drawer_title_lbl.add_theme_color_override(&"font_color", ink)
		_drawer_title_lbl.add_theme_font_size_override(&"font_size", title_px)
	if _expand_btn != null:
		_expand_btn.add_theme_font_size_override(&"font_size", sec_px)

	# Keep high-contrast holiday accent on dark/light skins
	var _unused_accent := accent


func _apply_state_to_ui(st: Dictionary) -> void:
	if not _ui_built:
		return
	var season_name := String(st.get("season", "Spring"))
	var ground: Color = _active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted: Color = _active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
	var is_dark := UiSkin.relative_luminance(ground) < 0.25
	var cb_on := colour_blind_cues != "" and colour_blind_cues != "off"

	var s_col := _season_accent_color(season_name)
	if _season_swatch != null:
		_season_swatch.color = s_col
	if _season_badge_lbl != null:
		var s_prefix := ""
		if cb_on:
			match season_name:
				"Spring": s_prefix = "[*] "
				"Summer": s_prefix = "[+] "
				"Autumn": s_prefix = "[~] "
				"Winter": s_prefix = "[#] "
		_season_badge_lbl.text = "%s%s" % [s_prefix, season_name.to_upper()]
		_season_badge_lbl.add_theme_color_override(&"font_color", s_col)

	if _date_lbl != null:
		_date_lbl.text = ScreenWords.w("calendar.day_4", {"month_name": String(st.get("month_name", "")), "day": int(st.get("day", 1))})
	if _year_lbl != null:
		_year_lbl.text = ScreenWords.w("calendar.year", {"year": int(st.get("year", 1))})
	if _clock_phase_lbl != null:
		_clock_phase_lbl.text = "%s · %s" % [String(st.get("time_24h", "12:00")), String(st.get("day_phase", ScreenWords.w("calendar.phase_noon")))]
	if _place_culture_lbl != null:
		_place_culture_lbl.text = "%s · %s" % [String(st.get("settlement_name", ScreenWords.w("calendar.alderbrook"))), String(st.get("culture_display_name", ScreenWords.w("calendar.hearthfolk")))]

	# Weather strip
	var w_prefix := ""
	if cb_on:
		w_prefix = "[!] " if bool(st.get("is_severe_weather", false)) else "[o] "
	if _weather_main_lbl != null:
		var wind_kt := float(int(st.get("wind_speed_dkts", 80))) / 10.0
		_weather_main_lbl.text = ScreenWords.w("calendar.wind_kt", {"w_prefix": w_prefix, "weather_label": String(st.get("weather_label", ScreenWords.w("calendar.clear"))), "temp_str": String(st.get("temp_str", "16.0°C")), "wind_dir": String(st.get("wind_dir", "WSW")), "wind_kt": "%.1f" % [wind_kt], "biome_name": String(st.get("biome_name", ScreenWords.w("calendar.temperate_meadow")))})
	if _weather_impact_lbl != null:
		_weather_impact_lbl.text = String(st.get("impact_badge_text", ""))
		var imp_sev := String(st.get("impact_severity", "calm"))
		if imp_sev == "severe":
			var warn_col := _ensure_contrast(Color.html("#ff8a72") if is_dark else Color.html("#8c2318"), ground, ink)
			_weather_impact_lbl.add_theme_color_override(&"font_color", warn_col)
		else:
			_weather_impact_lbl.add_theme_color_override(&"font_color", muted)

	# Lunar disc + phase + celestial omen pill
	var lunar_day := int(st.get("lunar_day", 0))
	var is_blood := bool(st.get("is_blood_moon", false))
	var is_eclipse := bool(st.get("is_solar_eclipse", false))
	var is_comet := bool(st.get("is_comet_passage", false))
	var moon_img := render_lunar_disc_image(lunar_day, is_blood, is_eclipse, is_comet)
	_moon_texture = ImageTexture.create_from_image(moon_img)
	if _moon_tex_rect != null:
		_moon_tex_rect.texture = _moon_texture

	if _lunar_phase_lbl != null:
		_lunar_phase_lbl.text = ScreenWords.w("calendar.lunar_day", {"lunar_phase": _humanize(String(st.get("lunar_phase", "full_moon"))), "lunar_illumination_p": int(st.get("lunar_illumination_pct", 100)), "lunar_day": lunar_day + 1, "lunar_cycle_days": int(AstronomyOmensSim.LUNAR_CYCLE_DAYS)})

	var omen_txt := ScreenWords.w("calendar.omen_clear_heavens")
	var omen_bg := Color.html("#1f3a2e")
	var omen_border := Color.html("#68a882")
	if is_blood:
		omen_txt = ScreenWords.w("calendar.omen_blood_moon_65_undead")
		omen_bg = Color.html("#6a1618")
		omen_border = Color.html("#e8685a")
	elif is_eclipse:
		omen_txt = ScreenWords.w("calendar.omen_solar_eclipse_totality")
		omen_bg = Color.html("#3e1e56")
		omen_border = Color.html("#dca846")
	elif is_comet:
		var cname := String(st.get("comet_name", ScreenWords.w("calendar.herald_comet")))
		omen_txt = ScreenWords.w("calendar.comet_watch", {"cname": cname.to_upper()})
		omen_bg = Color.html("#1a3458")
		omen_border = Color.html("#76b8ec")
	if cb_on and (is_blood or is_eclipse or is_comet):
		omen_txt = "[!] " + omen_txt

	if _omen_pill != null:
		var osb := StyleBoxFlat.new()
		osb.bg_color = omen_bg
		osb.border_color = omen_border
		osb.set_border_width_all(1)
		osb.set_corner_radius_all(3)
		osb.content_margin_left = 8
		osb.content_margin_right = 8
		osb.content_margin_top = 2
		osb.content_margin_bottom = 2
		_omen_pill.add_theme_stylebox_override(&"panel", osb)
	if _omen_lbl != null:
		_omen_lbl.text = omen_txt
		_omen_lbl.add_theme_color_override(&"font_color", Color.html("#f8f3e6"))
		_omen_lbl.add_theme_font_size_override(&"font_size", clampi(int(round(12.0 * text_scale)), 12, 16))

	# Cultural holiday & observances bar
	var hol: Dictionary = st.get("holiday_tracker", {}) as Dictionary
	if _holiday_primary_lbl != null:
		var hol_prefix := "[*] " if (cb_on and bool(hol.get("is_holiday_today", false))) else ""
		_holiday_primary_lbl.text = "%s%s" % [hol_prefix, String(hol.get("primary_banner", ""))]
		if bool(hol.get("is_holiday_today", false)):
			var fest_col := _ensure_contrast(Color.html("#f0c254") if is_dark else Color.html("#7c2418"), ground, ink)
			_holiday_primary_lbl.add_theme_color_override(&"font_color", fest_col)
		else:
			_holiday_primary_lbl.add_theme_color_override(&"font_color", ink)
	if _holiday_minor_lbl != null:
		_holiday_minor_lbl.text = String(hol.get("minor_banner", ""))

	# Expandable 4-Season Almanac Drawer
	_refresh_almanac_drawer(st, hol, ground, ink, muted, metal, is_dark)
	_sync_minimum_size()


func _refresh_almanac_drawer(
	st: Dictionary,
	hol: Dictionary,
	ground: Color,
	ink: Color,
	muted: Color,
	metal: Color,
	is_dark: bool
) -> void:
	var cur_season := String(st.get("season", "Spring"))
	var c_disp := String(st.get("culture_display_name", ScreenWords.w("calendar.hearthfolk")))
	if _drawer_title_lbl != null:
		_drawer_title_lbl.text = ScreenWords.w("calendar.four_season_almanac", {"c_disp": c_disp})
	if _drawer_sub_lbl != null:
		_drawer_sub_lbl.text = ScreenWords.w("calendar.year_360_day_cycle", {"settlement_name": String(st.get("settlement_name", ScreenWords.w("calendar.alderbrook"))), "year": int(st.get("year", 1)), "biome_name": String(st.get("biome_name", ScreenWords.w("calendar.temperate_meadow")))})

	var all_hols: Array = hol.get("all_holidays", []) as Array
	var season_climates: Dictionary = st.get("season_climates", {}) as Dictionary
	var sub_px := clampi(int(round(11.5 * clampf(text_scale, 0.85, 1.5))), 10, 18)

	for sname: String in SEASONS:
		if not _season_cards.has(sname):
			continue
		var card: Dictionary = _season_cards[sname] as Dictionary
		var panel: PanelContainer = card["panel"] as PanelContainer
		var hdr: Label = card["hdr"] as Label
		var months_l: Label = card["months"] as Label
		var clima_l: Label = card["climate"] as Label
		var hols_l: Label = card["holidays"] as Label

		var is_cur := (sname == cur_season)
		var saccent := _season_accent_color(sname)
		var card_bg := ground.lightened(0.11 if is_cur else 0.06) if is_dark else ground.darkened(0.08 if is_cur else 0.04)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(card_bg.r, card_bg.g, card_bg.b, 0.96)
		sb.border_color = saccent if is_cur else Color(metal.r, metal.g, metal.b, 0.60)
		sb.set_border_width_all(2 if is_cur else 1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		panel.add_theme_stylebox_override(&"panel", sb)

		hdr.text = (ScreenWords.w("calendar.now", {"sname": sname.to_upper()})) if is_cur else sname.to_upper()
		hdr.add_theme_color_override(&"font_color", saccent)
		hdr.add_theme_font_size_override(&"font_size", sub_px)

		months_l.add_theme_color_override(&"font_color", muted)
		months_l.add_theme_font_size_override(&"font_size", maxi(12, sub_px - 1))

		var sc_info: Dictionary = season_climates.get(sname, {}) as Dictionary
		clima_l.text = ScreenWords.w("calendar.mean", {"mean_temp_str": String(sc_info.get("mean_temp_str", "12.0°C")), "dominant_weather": String(sc_info.get("dominant_weather", ScreenWords.w("calendar.clear")))})
		clima_l.add_theme_color_override(&"font_color", ink)
		clima_l.add_theme_font_size_override(&"font_size", sub_px)

		var lines: Array[String] = []
		for h_v: Variant in all_hols:
			if not (h_v is Dictionary):
				continue
			var hd: Dictionary = h_v as Dictionary
			if String(hd.get("season", "")) != sname:
				continue
			var core_s := ScreenWords.w("calendar.core") if bool(hd.get("core", false)) else ""
			var dur_i := int(hd.get("duration_days", 1))
			var dur_s := " (%dd)" % dur_i if dur_i > 1 else ""
			lines.append("• %s — %s %d%s%s" % [
				String(hd["name"]), String(hd["month_name"]), int(hd["day_of_month"]), dur_s, core_s,
			])
		if lines.is_empty():
			lines.append(ScreenWords.w("calendar.quiet_season_minor_observances"))
		hols_l.text = "\n".join(lines)
		hols_l.add_theme_color_override(&"font_color", ink)
		hols_l.add_theme_font_size_override(&"font_size", sub_px)

	# Local Settlement Observances summary
	var obs_list: Array = hol.get("settlement_observances", []) as Array
	var obs_lines: Array[String] = []
	for ob_v: Variant in obs_list:
		if not (ob_v is Dictionary):
			continue
		var ob: Dictionary = ob_v as Dictionary
		var du := int(ob.get("days_until", 0))
		var due_s := ScreenWords.w("calendar.today_2") if du == 0 else ("in %dd" % du)
		obs_lines.append(ScreenWords.w("calendar.every_d_h", {"name": String(ob["name"]), "cycle_days": int(ob["cycle_days"]), "duration_h": int(ob["duration_h"]), "due_s": due_s}))
	if _observances_body_lbl != null:
		_observances_body_lbl.text = "\n".join(obs_lines) if not obs_lines.is_empty() else ScreenWords.w("calendar.no_local_observances_active")

	# Lunar Ephemeris, Tides & Zenith Constellations summary
	var zenith_arr: Array = st.get("zenith_constellations", []) as Array
	var z_str := ", ".join(zenith_arr) if not zenith_arr.is_empty() else ScreenWords.w("calendar.the_hearth")
	var tide_m := float(int(st.get("tide_level_mm", 1500))) / 1000.0
	if _ephemeris_body_lbl != null:
		_ephemeris_body_lbl.text = ScreenWords.w("calendar.tide_m_zenith_forecast", {"tide_regime": _humanize(String(st.get("tide_regime", "moderate_tide"))), "tide_m": "%.2f" % [tide_m], "z_str": z_str, "next_omen_forecast": String(st.get("next_omen_forecast", ScreenWords.w("calendar.clear_skies_ahead")))})


# ==============================================================================
# Deterministic Procedural Lunar Phase Disc Renderer (Zero Raw RNG)
# ==============================================================================

## Renders a crisp RGBA8 lunar disc image matching the 28-day lunar cycle + Blood Moon / Eclipse / Comet accents.
static func render_lunar_disc_image(
	lunar_day: int,
	is_blood_moon: bool = false,
	is_solar_eclipse: bool = false,
	is_comet: bool = false
) -> Image:
	var sz := MOON_DISC_PX
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var cx := float(sz) * 0.5
	var cy := float(sz) * 0.5
	var rad := float(sz) * 0.40
	var d := posmod(lunar_day, AstronomyOmensSim.LUNAR_CYCLE_DAYS)
	var phase_angle := (float(d) / float(AstronomyOmensSim.LUNAR_CYCLE_DAYS)) * TAU
	var cos_p := cos(phase_angle)
	var waxing := d < 14

	var lit_col := Color.html("#f5e8c4")
	var dark_col := Color.html("#212738")
	var rim_col := Color.html("#b89c5a")
	if is_blood_moon:
		lit_col = Color.html("#c8342a")
		dark_col = Color.html("#3c0e10")
		rim_col = Color.html("#f07862")
	elif is_solar_eclipse:
		lit_col = Color.html("#110e18")
		dark_col = Color.html("#0d0a14")
		rim_col = Color.html("#f4c254")

	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5) - cx
			var dy := (float(y) + 0.5) - cy
			var dist := sqrt(dx * dx + dy * dy)
			if dist > rad + 3.2:
				continue
			if dist > rad:
				if is_solar_eclipse:
					var glow := clampf(1.0 - (dist - rad) / 3.2, 0.0, 1.0)
					img.set_pixel(x, y, Color(rim_col.r, rim_col.g, rim_col.b, glow * 0.95))
				elif dist <= rad + 1.4:
					img.set_pixel(x, y, Color(rim_col.r, rim_col.g, rim_col.b, 0.85))
				continue

			var nx := dx / rad
			var ny := dy / rad
			var nz := sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
			var limb := 0.72 + 0.28 * nz

			var is_lit := false
			if is_solar_eclipse:
				is_lit = false
			elif d == 14:
				is_lit = true
			elif d == 0:
				is_lit = false
			else:
				var term_x := sqrt(maxf(0.0, 1.0 - ny * ny)) * cos_p
				is_lit = (nx >= term_x) if waxing else (nx <= -term_x)

			var base := lit_col if is_lit else dark_col
			var col := Color(base.r * limb, base.g * limb, base.b * limb, 1.0)
			if is_comet and dist > rad * 0.75 and dx > 0.0 and dy < 0.0:
				col = col.lerp(Color.html("#8cd2ff"), 0.45)
			img.set_pixel(x, y, col)

	return img


# ==============================================================================
# Internal Helpers
# ==============================================================================

func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return clampi(int(round(sz.y)), 720, 2160)
	return 900


func _on_viewport_resized() -> void:
	_put_on()
	apply_skin(active_skin_id, text_scale, ui_scale, _effective_viewport_h(), use_rot_ground)


func _season_accent_color(season_name: String) -> Color:
	var ground: Color = _active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#ede6d6"))
	var base := Color.html(String(SEASON_ACCENT_HEX.get(season_name, "#d4b06a")))
	return _ensure_contrast(base, ground, ink)


static func _ensure_contrast(fg: Color, bg: Color, fallback_ink: Color) -> Color:
	if UiSkin.contrast_ratio(fg, bg) >= UiSkin.MIN_WCAG_BODY_CONTRAST:
		return fg
	for i in range(1, 21):
		var c := fg.lerp(fallback_ink, float(i) / 20.0)
		if UiSkin.contrast_ratio(c, bg) >= UiSkin.MIN_WCAG_BODY_CONTRAST:
			return c
	return fallback_ink


static func _dominant_weather(weights: Dictionary) -> String:
	var best_k := "clear"
	var best_v := -1
	for k: Variant in weights.keys():
		var v := int(weights[k])
		if v > best_v:
			best_v = v
			best_k = String(k)
	return _humanize(best_k)


static func _norm_id(s: String) -> String:
	return s.strip_edges().to_lower().replace(" ", "_").replace("-", "_")


static func _humanize(s: String) -> String:
	var parts := s.replace("_", " ").strip_edges().split(" ", false)
	var out: PackedStringArray = PackedStringArray()
	for p: String in parts:
		if p.length() > 0:
			out.append(p.substr(0, 1).to_upper() + p.substr(1))
	return " ".join(out)


static func _clear_children_immediate(node: Node) -> void:
	for ch: Node in node.get_children():
		node.remove_child(ch)
		ch.free()
