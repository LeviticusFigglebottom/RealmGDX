extends SceneTree
## Cloud WE: the season chosen in New Journey ("Season you begin in") is the season the journey opens in, on the opening
## day the Chronicle's own calendar gives, and it comes back from the save.
##   ST1  each of the four seasons, chosen, is met; winter is colder than summer
##   ST2  saved and restored, it is the same season
##   ST3  "random" leaves the calendar's own
##   ST4  the beasts' year and the people's talk go by the same season (PLANTED: a year of their own misses it)
##   PLANTED  the season reckoned on the calendar's first day, as it was, misses at least one of the four
## Run: godot --headless --path game --script res://tests/we/test_we_start_season.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if c else 1
	print("%s %s %s  [%s]" % ["PASS" if c else "FAIL", id, what, str(detail)])


func _boot(season: String) -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": 11, "jump_in_year": 2, "opening_start": true, "config_overrides": {"time.start_season": season}})
	if not bool(r.get("ok", false)):
		_ok("ST0", false, "the journey boots", r.get("error", ""))
	return s


func _run() -> void:
	var temp := {}
	var missed := 0
	var strays := 0
	for se: String in ["spring", "summer", "autumn", "winter"]:
		var s := _boot(se)
		var ws := s.weather_sim
		temp[se] = ws.ambient_temp_dc / 10.0
		_ok("ST1", ws.season.to_lower() == se, "%s chosen, %s met" % [se, ws.season.to_lower()], "day %d of the year, %.1f C" % [posmod(ws.day, WeatherClimateSim.DAYS_PER_YEAR), ws.ambient_temp_dc / 10.0])
		var nests := WildNests.new()
		strays += int(nests.season_at(ws.day) != se)
		nests.season_shift = ws.season_shift_days()
		var talk := preload("res://dialogue/dialogue_context.gd").season_word(ws.day + ws.season_shift_days())
		_ok("ST4", nests.season_at(ws.day) == se and talk == se and ws.season_on_day(ws.day) == se, "%s for the beasts and in talk" % se, [nests.season_at(ws.day), talk])
		var again := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
		again.import_state_dict(ws.export_state_dict())
		_ok("ST2", again.season == ws.season and again.day == ws.day, "%s comes back from the save" % se, again.season)
		var old := WeatherClimateSim.new(11, ws.biome_id, 720, true)
		old.apply_knobs({"time.start_season": se})
		old.current_tick = ws.current_tick
		old._sync_calendar_from_tick()
		missed += int(old.season.to_lower() != se)
	_ok("ST1", float(temp["winter"]) < float(temp["summer"]) - 5.0, "winter is colder than summer", temp)
	var any := _boot("random").weather_sim
	_ok("ST3", any.season == WeatherClimateSim.season_name_for_day(any.day), "left to chance it is the calendar's own", any.season)
	_ok("PLANTED", strays > 0, "a year of the beasts' own would miss it", "%d of 4" % strays)
	_ok("PLANTED", missed > 0, "reckoned on the first day of the calendar it would be missed", "%d of 4" % missed)
	_fields_of_a_trip()
	_one_season()
	print("test_we_start_season: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## ST5  the Chronicle moves five days, then the day's work runs (the clock's order: its weather job comes later): the strip
## at home gets those five days, and home's own, though he is in another hamlet when midnight comes
func _fields_of_a_trip() -> void:
	var s := _boot("spring")
	var ws := s.weather_sim
	var was := ws.day
	var stale := ws.field_days(s.home_biome(), 5)
	var home := s.home_biome()
	var away := ""
	for h: Dictionary in s.valley_map.hamlets:
		if String(h.get("biome", "")) != home:
			s.active_settlement_id = int(h["settlement_id"])
			away = String(h["biome"])
			break
	s.chronicle.call(&"advance_days", 5)
	var got: Array = s.advance_world_days(5).get("field_sky", [])
	ws = s.weather_sim
	_ok("ST5", ws.day == was + 5 and got.size() == 5 and got == ws.field_days(home, 5), "the strip gets the five days of the trip, home's own", [was, ws.day, got])
	_ok("ST5", away != "" and s.active_hamlet_biome() == away, "and he was in another land at midnight", away)
	_ok("PLANTED", got != stale and got != ws.field_days(away, 5), "the days before the trip, or the other land's, would be others", [stale, ws.field_days(away, 5)])


## ST6  a journey without seasons: beasts and talk keep to the one it has
func _one_season() -> void:
	var ws := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	ws.apply_knobs({"weather.seasons": false})
	var ctx := preload("res://dialogue/dialogue_context.gd")
	var store := PersonStore.new()
	store.season_shift = ws.season_shift_days()
	store.season_fixed = ws.season_fixed()
	var nests := WildNests.new()
	nests.season_shift = ws.season_shift_days()
	nests.season_fixed = ws.season_fixed()
	var held := true
	var strays := 0
	for d: int in [5, 100, 200, 300]:
		var se := ws.season_on_day(d)
		held = held and nests.season_at(d) == se and ctx.season_at(store, d * 1440) == se
		strays += int(ctx.season_word(d) != se)
	_ok("ST6", not ws.knob_seasons and held, "with the seasons off, talk and beasts keep the one season", ws.season_fixed())
	_ok("PLANTED", strays > 0, "a year reckoned from the day would turn", "%d of 4" % strays)
