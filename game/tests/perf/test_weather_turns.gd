extends SceneTree
## A journey that begins in the year 115 has 165000 turns of weather behind it, run through in one call behind the loading card.
##   WT1  the odds and temperatures kept for the length of the call give the very same weather, ground and history as reckoned anew for
##        each turn: four seeds, four lands, a drought, another season's start, fixed seasons, a short calendar, a late year, a way from land to land, small steps too
##   WT2  the call gives the card its turn to draw, again and again, and draws nothing from it
##   WT4  the same dice on every machine: all of the above, by one number known beforehand
##   WT3  (told only) what both ways cost
## Planted: plant=one_season (the first season's odds for all: WT1 red), plant=still (no turn for the card: WT2 red)
##   godot --headless --path game --script res://tests/perf/test_weather_turns.gd

const YEAR := 360 * 1440
const SEEDS := [1, 7, 4242]
const LANDS := ["temperate_meadow", "taiga", "savanna", "mixed_forest"]
const KNOWN := "b7114de8a01ac6488b2f52e27e7ebeaea5dbb620a02db370eb4f8b5e28dea6a7"                                       # WT4: made on Windows from the script before, asked of every machine
const OLD := "res://tests/perf/tmp_old_weather.gd"      # a copy of the script before, if somebody lays one there: asked in place of `planted_anew`
var _bad := 0
var _pumped := 0
var _all := ""
var _ms := [0.0, 0.0]


func _initialize() -> void:
	_run.call_deferred()


func _say(id: String, ok: bool, what: String) -> void:
	print("%s %s: %s" % ["ok  " if ok else "FAIL", id, what])
	_bad += 0 if ok else 1


## The same life of one weather: years at a stride, then as play asks for it.
func _life(anew: bool, seed_v: int, land: String, kind: String, years := 20) -> String:
	WeatherClimateSim.planted_anew = anew and not ResourceLoader.exists(OLD)
	var w: Object = (load(OLD) as GDScript).new(seed_v, land, 720, true) if anew and ResourceLoader.exists(OLD) else WeatherClimateSim.new(seed_v, land, 720, true)
	match kind:
		"autumn":
			w.call(&"apply_knobs", {"time.start_season": "autumn", "weather.variability": 1.4})
		"fixed":
			w.call(&"apply_knobs", {"weather.seasons": false})
		"short":
			w.call(&"apply_knobs", {"time.days_per_season": 30})
		"drought":
			w.call(&"set_dry_spell", true)
	var out := ""
	var t := Time.get_ticks_usec()
	w.call(&"advance_to_tick", years * YEAR + 777)
	_ms[0 if anew else 1] += (Time.get_ticks_usec() - t) / 1000.0
	out += JSON.stringify(w.call(&"export_state_dict"))
	w.call(&"set_biome", "taiga" if land != "taiga" else "savanna", false)      # on foot into another land: its weather comes in 40 minutes, inside a call
	w.call(&"advance_ticks", 3 * 1440 + 5)
	out += JSON.stringify(w.call(&"export_state_dict"))
	for i in 40:
		w.call(&"advance_ticks", 97 + i * 31)
	w.call(&"set_dry_spell", kind != "drought")
	w.call(&"advance_ticks", 90 * 1440)
	out += JSON.stringify(w.call(&"export_state_dict")) + JSON.stringify(w.get(&"weather_history"))
	WeatherClimateSim.planted_anew = false
	return out


func _both(seed_v: int, land: String, kind: String, years: int) -> void:
	var a := _life(true, seed_v, land, kind, years)
	var b := _life(false, seed_v, land, kind, years)
	_all += b
	_say("WT1", a == b and a.length() > 2000, "seed %d, %s, %s, %d years: %d signs of weather, ground and history, %s" % [seed_v, land, kind, years, a.length(), "the same" if a == b else "APART"])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	WeatherClimateSim.planted_one_season = "plant=one_season" in args
	print("against ", "the script before" if ResourceLoader.exists(OLD) else "each turn reckoned anew")
	for seed_v: int in SEEDS:
		for i in LANDS.size():
			var kind: String = ["plain", "autumn", "fixed", "drought"][(i + seed_v) % 4]
			_both(seed_v, LANDS[i], kind, 20)
	_both(99, "temperate_meadow", "plain", 240)
	_both(99, "mixed_forest", "short", 40)
	_say("WT4", _all.sha256_text() == KNOWN, "known beforehand %s, here %s" % [KNOWN, _all.sha256_text()])
	LoadTrace.pump = func() -> void: _pumped += 1
	if "plant=still" in args:
		LoadTrace.pump = Callable()
	var w := WeatherClimateSim.new(1, "temperate_meadow", 720, true)
	var t := Time.get_ticks_usec()
	w.advance_to_tick(115 * YEAR)
	LoadTrace.pump = Callable()
	_say("WT2", _pumped > 400, "115 years in %.0f ms; the card was given its turn %d times" % [(Time.get_ticks_usec() - t) / 1000.0, _pumped])
	print("     WT3 all those years: %.0f ms as it was, %.0f ms now" % _ms)
	print("WEATHER TURNS ", "PASS" if _bad == 0 else "FAIL")
	quit(_bad)
