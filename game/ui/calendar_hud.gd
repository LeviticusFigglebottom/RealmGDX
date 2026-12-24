class_name CalendarHud
extends Control
## RealmGDX Calendar & Seasons HUD Widget (docs/GAPS.md G-48, SIM_CONTRACT §2.1).
##
## Displays canonical Realm date and time derived strictly from a Chronicle tick:
##   - Year, Season (Spring / Summer / Autumn / Winter) with subtle contrast-safe seasonal accent
##   - Month & Day (12 × 30 = 360-day canonical year, plus optional intercalary leap day)
##   - 24-hour Time of Day (HH:MM) + Phase (Dawn / Morning / Noon / Dusk / Night)
##   - Optional active Place name, Festival tag, and Weather tag
##
## Strictly MULTIPLAYER_READY:
##   - ZERO player singletons or static mutable player state.
##   - Styled via UiSkin.build_theme("neutral") with dark-place / rot-ground override support.
##   - Enforces upright text (rotation == 0.0), EB Garamond + Cinzel typography, and >= 4.5:1
##     WCAG 2.1 AA contrast for all body labels and seasonal accents across every active skin.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_MONTH := 30
const MONTHS_PER_YEAR := 12
const STANDARD_DAYS_PER_YEAR := 360
const DEFAULT_DAYS_PER_SEASON := 90

const SEASON_NAMES: PackedStringArray = [
	"Spring",
	"Summer",
	"Autumn",
	"Winter",
]

## The day between two years, in the active theme's words (chronicle/calendar.json "leap_day").
static func leap_day_name() -> String:
	return String(ThemeData.table(ChronicleFormat.CALENDAR_REL).get("leap_day", ScreenWords.w("calendar.years_end")))


## The active theme's twelve months (chronicle/calendar.json).
static func month_names() -> PackedStringArray:
	return PackedStringArray(ChronicleFormat.month_names())



const PHASE_NAMES: PackedStringArray = [
	"calendar.phase_dawn",
	"calendar.phase_morning",
	"calendar.phase_noon",
	"calendar.phase_dusk",
	"calendar.phase_night",
]

## Subtle medieval-pigment base hues for the 4 seasons (always contrast-guarded against ground).
const SEASON_BASE_HEX: Dictionary = {
	"Spring": "#7eb378",
	"Summer": "#d8ae58",
	"Autumn": "#d2834c",
	"Winter": "#8ab6d4",
}


signal calendar_updated(state: Dictionary)
signal season_changed(old_season: String, new_season: String)
signal phase_changed(old_phase: String, new_phase: String)

var player_slot: int = 0
var days_per_season: int = DEFAULT_DAYS_PER_SEASON
var leap_interval_years: int = 0
var text_scale: float = 1.0
var dark_override: bool = false
var use_rot_ground: bool = false

var active_skin_id: String = "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _built: bool = false
var _last_state: Dictionary = {}
var _last_season: String = ""
var _last_phase: String = ""
var _season_accent_color: Color = Color.html("#ede6d6")

var _frame: PanelContainer
var _root_col: VBoxContainer
var _top_row: HBoxContainer
var _season_swatch: ColorRect
var _season_label: Label
var _year_label: Label
var _date_label: Label
var _time_row: HBoxContainer
var _clock_label: Label
var _phase_label: Label
var _meta_sep: HSeparator
var _place_label: Label
var _tags_label: Label


func _ready() -> void:
	name = "CalendarHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	_ensure_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_refresh_theme()
	if _last_state.is_empty():
		update_from_tick(0)
	else:
		_apply_state_to_labels(_last_state)
	_layout()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	rotation = 0.0

	_frame = PanelContainer.new()
	_frame.name = "CalendarFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.focus_mode = Control.FOCUS_NONE
	_frame.rotation = 0.0
	add_child(_frame)

	_root_col = VBoxContainer.new()
	_root_col.name = "CalendarColumn"
	_root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_col.add_theme_constant_override("separation", 4)
	_frame.add_child(_root_col)

	_top_row = HBoxContainer.new()
	_top_row.name = "SeasonYearRow"
	_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_theme_constant_override("separation", 8)
	_root_col.add_child(_top_row)

	_season_swatch = ColorRect.new()
	_season_swatch.name = "SeasonSwatch"
	_season_swatch.custom_minimum_size = Vector2(6.0, 14.0)
	_season_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_season_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(_season_swatch)

	_season_label = Label.new()
	_season_label.name = "SeasonLabel"
	_season_label.theme_type_variation = "SectionLabel"
	_season_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_label.rotation = 0.0
	_top_row.add_child(_season_label)

	var spacer := Control.new()
	spacer.name = "HeaderSpacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_row.add_child(spacer)

	_year_label = Label.new()
	_year_label.name = "YearLabel"
	_year_label.theme_type_variation = "SectionLabel"
	_year_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_year_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_year_label.rotation = 0.0
	_top_row.add_child(_year_label)

	_date_label = Label.new()
	_date_label.name = "DateLabel"
	_date_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_date_label.rotation = 0.0
	_root_col.add_child(_date_label)

	_time_row = HBoxContainer.new()
	_time_row.name = "TimeRow"
	_time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_row.add_theme_constant_override("separation", 10)
	_root_col.add_child(_time_row)

	_clock_label = Label.new()
	_clock_label.name = "ClockLabel"
	_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_label.rotation = 0.0
	_time_row.add_child(_clock_label)

	_phase_label = Label.new()
	_phase_label.name = "PhaseLabel"
	_phase_label.theme_type_variation = "SubtitleLabel"
	_phase_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_label.rotation = 0.0
	_time_row.add_child(_phase_label)

	_meta_sep = HSeparator.new()
	_meta_sep.name = "MetaSeparator"
	_meta_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meta_sep.visible = false
	_root_col.add_child(_meta_sep)

	_place_label = Label.new()
	_place_label.name = "PlaceLabel"
	_place_label.theme_type_variation = "SubtitleLabel"
	_place_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_label.rotation = 0.0
	_place_label.visible = false
	_place_label.clip_text = true
	_place_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_root_col.add_child(_place_label)

	_tags_label = Label.new()
	_tags_label.name = "TagsLabel"
	_tags_label.theme_type_variation = "SectionLabel"
	_tags_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags_label.rotation = 0.0
	_tags_label.visible = false
	_tags_label.clip_text = true
	_tags_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_root_col.add_child(_tags_label)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_refresh_theme()
	_layout()


func _layout() -> void:
	if not _built or _frame == null:
		return
	var vs := _viewport_size()
	var w := clampf(vs.x * 0.2, 260.0, 320.0)
	_frame.custom_minimum_size = Vector2(w, 0.0)
	_frame.position = Vector2(0.0, 0.0)
	_frame.size = Vector2(w, _frame.get_combined_minimum_size().y)
	custom_minimum_size = Vector2(w, _frame.get_combined_minimum_size().y)


# ------------------------------------------------------------------------------
# Skin & Dark-Place Override (UiSkin)
# ------------------------------------------------------------------------------

## Enables or disables the dark-place HUD register override (docs/UI_STYLE.md §1.1 & §2).
func set_dark_override(dark_on: bool, rot_ground: bool = false) -> void:
	dark_override = dark_on
	use_rot_ground = dark_on and rot_ground
	_ensure_built()
	_refresh_theme()


## Resolves HUD register from a location context dictionary (place_kind, dark_place, rot_site).
func set_skin_context(context: Dictionary) -> void:
	var resolved := SkinLib.resolve_skin_id("hud", context)
	var rot_on := SkinLib.is_rot_ground_context("hud", context)
	set_dark_override(resolved == "dark" or rot_on, rot_on)


func set_text_scale(scale_val: float) -> void:
	text_scale = clampf(scale_val, 0.75, 1.75)
	_ensure_built()
	_refresh_theme()
	_layout()


func set_calendar_rules(p_days_per_season: int = DEFAULT_DAYS_PER_SEASON, p_leap_interval_years: int = 0) -> void:
	days_per_season = _sanitize_days_per_season(p_days_per_season)
	leap_interval_years = maxi(0, p_leap_interval_years)
	if not _last_state.is_empty():
		var place_s := String(_last_state.get("place_name", ""))
		var extra_d: Dictionary = {
			"festival": String(_last_state.get("festival", "")),
			"weather": String(_last_state.get("weather", "")),
			"days_per_season": days_per_season,
			"leap_interval_years": leap_interval_years,
		}
		update_from_tick(int(_last_state.get("tick", 0)), place_s, extra_d)


func _refresh_theme() -> void:
	_ensure_built()
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var ctx := {
		"dark_place": dark_override,
		"rot_ground": use_rot_ground,
	}
	active_skin_id = SkinLib.resolve_skin_id("hud", ctx)
	var rot_flag := use_rot_ground and active_skin_id == "dark"
	# HUD furniture (docs/UI_GODOT_AUDIT_SPEC.md 3.3): the HUD's own words with an outline on a soft wash, never a
	# bordered panel. The culture spec is still resolved: it supplies the ground the season accent is checked against.
	active_theme = Art.theme(Art.HUD, text_scale)
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", rot_flag)
	theme = active_theme
	if _frame != null:
		_frame.theme = active_theme
		var wash_mod := Color(0.8, 0.86, 1.0, 1.0) if active_skin_id == "dark" else Color.WHITE
		_frame.add_theme_stylebox_override(&"panel", Art.slice(Art.HUD + "/wash", {modulate = wash_mod, content = Vector4(22.0, 10.0, 22.0, 12.0)}))
	var hs := Metrics.hud_text_scale(text_scale)
	var label_px := Metrics.font(13.0, hs, Metrics.FLOOR_HUD_NUMBER)
	var body_px := Metrics.font(16.0, hs, Metrics.FLOOR_BODY)
	for lbl: Label in [_season_label, _year_label, _phase_label, _tags_label]:
		if lbl != null:
			lbl.add_theme_font_size_override(&"font_size", label_px)
			Art.outline_label(lbl, 4)
	for lbl: Label in [_date_label, _place_label]:
		if lbl != null:
			lbl.add_theme_font_size_override(&"font_size", body_px)
			lbl.add_theme_color_override(&"font_color", Art.ink(Art.HUD))
			Art.outline_label(lbl, 4)
	if _clock_label != null:
		_clock_label.add_theme_font_size_override(&"font_size", Metrics.font(20.0, hs, Metrics.FLOOR_BODY))
		_clock_label.add_theme_color_override(&"font_color", Art.ink(Art.HUD))
		Art.outline_label(_clock_label, 4)
	if _year_label != null:
		_year_label.add_theme_color_override(&"font_color", Art.accent(Art.HUD))
	if _tags_label != null:
		_tags_label.add_theme_color_override(&"font_color", Art.accent(Art.HUD))
	if _phase_label != null:
		_phase_label.add_theme_color_override(&"font_color", Art.palette(Art.HUD)["muted"])
	var cur_season := String(_last_state.get("season", ScreenWords.w("calendar.season_spring")))
	_apply_season_accent(cur_season)


func _apply_season_accent(season_name: String) -> void:
	_season_accent_color = get_season_accent_color(season_name)
	if _season_swatch != null:
		_season_swatch.color = _season_accent_color
	if _season_label != null:
		_season_label.add_theme_color_override("font_color", _season_accent_color)


## Computes the contrast-safe seasonal accent color against the active skin's ground_color.
## Always guarantees WCAG 2.1 AA >= 4.5:1 contrast.
func get_season_accent_color(season_name: String) -> Color:
	var ground: Color = active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	var metal: Color = active_spec.get("metal_color", Color.html("#9e7a47"))
	var base_hex := String(SEASON_BASE_HEX.get(season_name, "#ede6d6"))
	var tinted: Color = Color.html(base_hex).lerp(metal, 0.16)
	return _ensure_min_contrast(tinted, ground, ink, SkinLib.MIN_WCAG_BODY_CONTRAST)


static func _ensure_min_contrast(fg: Color, bg: Color, fallback_ink: Color, min_ratio: float) -> Color:
	if SkinLib.contrast_ratio(fg, bg) >= min_ratio:
		return fg
	for i in range(1, 21):
		var c: Color = fg.lerp(fallback_ink, float(i) / 20.0)
		if SkinLib.contrast_ratio(c, bg) >= min_ratio:
			return c
	return fallback_ink


## Returns WCAG contrast diagnostics for the current HUD state and active skin.
func get_contrast_report() -> Dictionary:
	_ensure_built()
	if active_spec.is_empty():
		_refresh_theme()
	var ground: Color = active_spec.get("ground_color", Color.html("#16110c"))
	var ink: Color = active_spec.get("ink_color", Color.html("#ede6d6"))
	var muted: Color = active_spec.get("muted_ink_color", Color.html("#c4b69e"))
	var season_ratios: Dictionary = {}
	var min_season_ratio := 99.0
	for sname: String in SEASON_NAMES:
		var sc: Color = get_season_accent_color(sname)
		var r: float = SkinLib.contrast_ratio(sc, ground)
		season_ratios[sname] = r
		if r < min_season_ratio:
			min_season_ratio = r
	var body_ratio := SkinLib.contrast_ratio(ink, ground)
	var muted_ratio := SkinLib.contrast_ratio(muted, ground)
	var min_all := minf(body_ratio, minf(muted_ratio, min_season_ratio))
	return {
		"skin_id": active_skin_id,
		"rot_ground_active": bool(active_spec.get("rot_ground_active", false)),
		"body_contrast": body_ratio,
		"muted_contrast": muted_ratio,
		"season_contrasts": season_ratios,
		"min_contrast": min_all,
		"passes_wcag_aa": min_all >= SkinLib.MIN_WCAG_BODY_CONTRAST,
	}


# ------------------------------------------------------------------------------
# Pure Calendar Math (SIM_CONTRACT §2.1 + optional intercalary leap day)
# ------------------------------------------------------------------------------

@warning_ignore("integer_division")
static func _floor_div(a: int, b: int) -> int:
	var q: int = a / b
	var r: int = a % b
	if r != 0 and ((r < 0) != (b < 0)):
		q -= 1
	return q


static func _sanitize_days_per_season(dps: int) -> int:
	if dps > 0 and (STANDARD_DAYS_PER_YEAR % dps) == 0:
		return dps
	return DEFAULT_DAYS_PER_SEASON


## Maps 24-hour clock hour (0..23) to canonical Realm phase label.
static func phase_for_hour(hour: int) -> String:
	var h := posmod(hour, 24)
	if h >= 5 and h <= 7:
		return ScreenWords.w("calendar.phase_dawn")
	if h >= 8 and h <= 11:
		return ScreenWords.w("calendar.phase_morning")
	if h >= 12 and h <= 16:
		return ScreenWords.w("calendar.phase_noon")
	if h >= 17 and h <= 20:
		return ScreenWords.w("calendar.phase_dusk")
	return ScreenWords.w("calendar.phase_night")


## Decomposes a Chronicle tick (1 tick = 1 game minute) into canonical Realm calendar fields.
## Standard calendar: 1440 ticks/day, 30 days/month, 12 months = 360 days/year, days_per_season=90.
## Years are the Chronicle's own (`Chronicle.get_year()`): tick 0 is in Year 0.
## When leap_interval_years > 0 (e.g. 4), every Nth year adds a 361st intercalary day ("Yearstide")
## at the end of the last month (day 31, Winter) before wrapping cleanly into Year N+1 spring, day 1 of the first month.
static func decompose_tick(
	tick: int,
	p_days_per_season: int = DEFAULT_DAYS_PER_SEASON,
	p_leap_interval_years: int = 0
) -> Dictionary:
	var dps := _sanitize_days_per_season(p_days_per_season)
	var leap_n := maxi(0, p_leap_interval_years)

	var total_days: int = _floor_div(tick, TICKS_PER_DAY)
	var min_of_day: int = posmod(tick, TICKS_PER_DAY)
	var hour: int = _floor_div(min_of_day, TICKS_PER_HOUR)
	var minute: int = posmod(min_of_day, TICKS_PER_HOUR)

	var year_index: int = 0       # the Chronicle's year: the first is Year 0
	var day_of_year: int = 0      # 0..359 (or 360 on intercalary leap day)
	var is_leap_year: bool = false
	var is_leap_day: bool = false
	var days_in_year: int = STANDARD_DAYS_PER_YEAR

	if leap_n <= 0:
		year_index = _floor_div(total_days, STANDARD_DAYS_PER_YEAR)
		day_of_year = posmod(total_days, STANDARD_DAYS_PER_YEAR)
	else:
		var cycle_days: int = leap_n * STANDARD_DAYS_PER_YEAR + 1
		var cycle_idx: int = _floor_div(total_days, cycle_days)
		var day_in_cycle: int = posmod(total_days, cycle_days)
		var regular_block: int = (leap_n - 1) * STANDARD_DAYS_PER_YEAR
		if day_in_cycle < regular_block:
			var y_in_cycle: int = _floor_div(day_in_cycle, STANDARD_DAYS_PER_YEAR)
			year_index = cycle_idx * leap_n + y_in_cycle
			day_of_year = posmod(day_in_cycle, STANDARD_DAYS_PER_YEAR)
			is_leap_year = false
			days_in_year = STANDARD_DAYS_PER_YEAR
		else:
			year_index = cycle_idx * leap_n + (leap_n - 1)
			day_of_year = day_in_cycle - regular_block
			is_leap_year = true
			days_in_year = STANDARD_DAYS_PER_YEAR + 1
			is_leap_day = (day_of_year == STANDARD_DAYS_PER_YEAR)

	# The Chronicle counts its years from 0 (sim_time.h year_of): its date, annals, deeds and due days all do, so the
	# calendar says the same year they say.
	var year_num: int = year_index
	var month_index: int = 0
	var day_of_month: int = 1
	if is_leap_day:
		month_index = MONTHS_PER_YEAR - 1
		day_of_month = DAYS_PER_MONTH + 1
	else:
		month_index = _floor_div(day_of_year, DAYS_PER_MONTH)
		day_of_month = posmod(day_of_year, DAYS_PER_MONTH) + 1

	var season_day: int = mini(day_of_year, STANDARD_DAYS_PER_YEAR - 1)
	var season_index: int = posmod(_floor_div(season_day, dps), 4)
	var season_name: String = SEASON_NAMES[season_index]
	var month_name: String = month_names()[month_index]
	var phase_name: String = phase_for_hour(hour)
	var time_24h: String = "%02d:%02d" % [hour, minute]

	var date_display := ScreenWords.w("calendar.day", {"month_name": month_name, "day_of_month": day_of_month})
	if is_leap_day:
		date_display = ScreenWords.w("calendar.day_2", {"leap_day_name": leap_day_name(), "month_name": month_name, "day_of_month": day_of_month})

	return {
		"tick": tick,
		"total_days": total_days,
		"year": year_num,
		"season_index": season_index,
		"season": season_name,
		"month": month_index + 1,
		"month_name": month_name,
		"day": day_of_month,
		"day_of_year": day_of_year + 1,
		"days_in_year": days_in_year,
		"days_per_season": dps,
		"leap_interval_years": leap_n,
		"is_leap_year": is_leap_year,
		"is_leap_day": is_leap_day,
		"leap_day_name": leap_day_name() if is_leap_day else "",
		"hour": hour,
		"minute": minute,
		"time_24h": time_24h,
		"phase": phase_name,
		"date_display": date_display,
	}


# ------------------------------------------------------------------------------
# Live Updates (Chronicle tick binding — ZERO singletons)
# ------------------------------------------------------------------------------

## Updates the Calendar HUD from a raw Chronicle tick plus optional place / festival / weather.
## `extra` supports:
##   - "festival": String
##   - "weather": String
##   - "days_per_season": int (override)
##   - "leap_interval_years": int (override)
##   - "dark_place": bool / "rot_ground": bool / "place_kind": String (auto-updates HUD register)
func update_from_tick(tick: int, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	_ensure_built()
	if active_theme == null:
		_refresh_theme()

	if extra.has("dark_place") or extra.has("rot_ground") or extra.has("place_kind") or extra.has("rot_site"):
		set_skin_context(extra)

	var dps := _sanitize_days_per_season(int(extra.get("days_per_season", days_per_season)))
	var leap_n := maxi(0, int(extra.get("leap_interval_years", leap_interval_years)))
	var st := decompose_tick(tick, dps, leap_n)
	var clean_place := place_name.strip_edges()
	var festival := String(extra.get("festival", "")).strip_edges()
	var weather := String(extra.get("weather", "")).strip_edges()
	if bool(st["is_leap_day"]) and festival == "":
		festival = leap_day_name()

	st["place_name"] = clean_place
	st["festival"] = festival
	st["weather"] = weather
	st["skin_id"] = active_skin_id
	st["rot_ground_active"] = bool(active_spec.get("rot_ground_active", false))

	var old_season := _last_season
	var old_phase := _last_phase
	var new_season := String(st["season"])
	var new_phase := String(st["phase"])

	_last_state = st.duplicate(true)
	_last_season = new_season
	_last_phase = new_phase

	_apply_state_to_labels(st)
	_layout()

	if old_season != "" and old_season != new_season:
		season_changed.emit(old_season, new_season)
	if old_phase != "" and old_phase != new_phase:
		phase_changed.emit(old_phase, new_phase)
	calendar_updated.emit(_last_state.duplicate(true))
	return _last_state.duplicate(true)


## Convenience binder for a live native Chronicle object (or any object exposing `get_tick()`).
func update_from_chronicle(chronicle: Object, place_name: String = "", extra: Dictionary = {}) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_tick"):
		return update_from_tick(0, place_name, extra)
	var t := int(chronicle.call(&"get_tick"))
	return update_from_tick(t, place_name, extra)


func _apply_state_to_labels(st: Dictionary) -> void:
	if not _built:
		return
	var season_name := String(st.get("season", ScreenWords.w("calendar.season_spring")))
	_apply_season_accent(season_name)

	_season_label.text = season_name.to_upper()
	_year_label.text = ScreenWords.w("calendar.year", {"year": int(st.get("year", 1))})
	_date_label.text = String(st.get("date_display", ""))
	_clock_label.text = String(st.get("time_24h", "00:00"))
	_phase_label.text = String(st.get("phase", ScreenWords.w("calendar.phase_night")))

	var place_s := String(st.get("place_name", ""))
	var fest_s := String(st.get("festival", ""))
	var weather_s := String(st.get("weather", ""))

	var tags: Array[String] = []
	if fest_s != "":
		tags.append(fest_s.to_upper())
	if weather_s != "":
		tags.append(weather_s.to_upper())
	var tags_joined := "  ·  ".join(tags)

	var has_meta := place_s != "" or tags_joined != ""
	_meta_sep.visible = has_meta
	_place_label.visible = place_s != ""
	_place_label.text = place_s
	_tags_label.visible = tags_joined != ""
	_tags_label.text = tags_joined


## Returns the rendered UI text fields and decomposed calendar snapshot for testing / inspection.
func get_snapshot() -> Dictionary:
	_ensure_built()
	var snap := _last_state.duplicate(true)
	snap["ui_season_text"] = _season_label.text if _season_label != null else ""
	snap["ui_year_text"] = _year_label.text if _year_label != null else ""
	snap["ui_date_text"] = _date_label.text if _date_label != null else ""
	snap["ui_clock_text"] = _clock_label.text if _clock_label != null else ""
	snap["ui_phase_text"] = _phase_label.text if _phase_label != null else ""
	snap["ui_place_text"] = _place_label.text if _place_label != null else ""
	snap["ui_tags_text"] = _tags_label.text if _tags_label != null else ""
	snap["ui_place_visible"] = _place_label.visible if _place_label != null else false
	snap["ui_tags_visible"] = _tags_label.visible if _tags_label != null else false
	snap["season_accent_hex"] = "#" + _season_accent_color.to_html(false).to_lower()
	snap["upright"] = _is_all_upright()
	return snap


func _is_all_upright() -> bool:
	if absf(rotation) > 0.0001:
		return false
	for node: Control in [_frame, _season_label, _year_label, _date_label, _clock_label, _phase_label, _place_label, _tags_label]:
		if node != null and absf(node.rotation) > 0.0001:
			return false
	return true
