extends SceneTree
## Each land its own weather and its own ground (docs/cloud/we/country.md; WeatherClimateSim, WeatherActs): pure rules.
##   L1  a land's own weather is a function of seed, land and calendar: the same whoever asks, whenever, from wherever
##   L2  the lands differ as their data says: snow in the mountains, fog on moor and fen, heat in the dunes, no snow there
##   L3  the ground stays in its land: from winter peaks into the dunes the snow is not under him, and back again it is
##   L4  over a border the front holds, then the land's own weather is there, and the signs (peek_turns) said so before
##   L5  the same after a save in the middle of that, for ten days on (fault: the save without the land's fields)
##   L6  rain and thaw raise the rivers, dry days let them fall; a border moves the level by nothing
##   L7  never two hard conditions on the player at once, over every land, season, hour and state (fault: the bare loads)
##   L8  crossing a border costs no hitch
##   L9  a delve and back changes neither land nor ground
##   L10 the fields drink what fell on them, day by day, and starve in a drought (fault: the bare word that it rains)
## godot --headless --path game --script res://world/weather/tests/test_weather_lands.gd

const SEED := 11
const DAY := 1440

var checks := 0
var fails := 0


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _sim(biome: String, day_i: int, hour := 12) -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(SEED, biome, day_i * DAY + hour * 60, true)
	ws._season_offset = 0                      # day 0 is the first of spring in every sim here
	ws._sync_calendar_from_tick()
	ws.prime_ground()
	return ws


func _initialize() -> void:
	_own_weather()
	_ground()
	_turn()
	_rivers()
	_one_hard()
	_cost()
	_delve()
	_fields()
	print("WEATHER LANDS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _share(ws: WeatherClimateSim, land: String, season: int, states: Array) -> float:
	var n := 0
	var hit := 0
	for year in 6:
		for st: String in ws.land_states(land, (year * 360 + season * 90) * 4, (year * 360 + season * 90 + 89) * 4):
			n += 1
			hit += 1 if st in states else 0
	return float(hit) / float(n)


func _own_weather() -> void:
	var a := _sim("temperate_meadow", 100)
	var b := _sim("alpine", 3)
	b.step_day(40)
	b.set_biome("fen", false)
	var one := a.land_states("highland_moor", 800, 900)
	var other := b.land_states("highland_moor", 800, 900)
	var part := b.land_states("highland_moor", 871, 880)
	_gate("L1", one == other and one.slice(71, 81) == part and one.size() == 101, "a land's own weather is the same whoever asks")
	_gate("L1b", a.biome_id == "temperate_meadow" and b.biome_id == "fen", "asking moves nothing")
	var snow := ["snow", "blizzard"]
	var peak := _share(a, "alpine", 3, snow)
	var home := _share(a, "temperate_meadow", 3, snow)
	var dune := _share(a, "desert_dunes", 3, snow)
	_gate("L2", peak > 0.3 and peak > home * 1.3 and dune == 0.0, "winter snow: peaks most, dunes never", "%.2f %.2f %.2f" % [peak, home, dune])
	var moor := _share(a, "highland_moor", 2, ["fog"])
	var fen := _share(a, "fen", 2, ["fog"])
	var steppe := _share(a, "steppe", 2, ["fog"])
	_gate("L2b", moor > steppe * 2.0 and fen > steppe * 2.0 and moor > 0.1, "autumn fog: moor and fen, hardly the steppe", "%.2f %.2f %.2f" % [moor, fen, steppe])
	var hot := 0
	var cool := 0
	for d in 30:
		var noon := (100 + d) * DAY + 15 * 60
		for land: String in ["desert_dunes", "alpine"]:
			var there := WeatherClimateSim.new(SEED + d, land, noon, true)
			there._season_offset = 0
			there._sync_calendar_from_tick()
			there.advance_ticks(1)
			var hard := float(WeatherActs.loads(there)[&"heat"]) >= 0.5
			hot += 1 if hard and land == "desert_dunes" else 0
			cool += 1 if hard and land == "alpine" else 0
	_gate("L2c", hot >= 20 and cool == 0, "summer afternoons are hard in the dunes, never on the peaks", "%d and %d of 30" % [hot, cool])


func _ground() -> void:
	var ws := _sim("alpine", 330)
	ws.step_day(4)
	var snow := ws.ground_snow_bps
	ws.set_biome("desert_dunes", false)
	var there := ws.ground_snow_bps
	_gate("L3", snow > 2000 and there == 0, "winter peaks into the dunes: no snow comes along", "%d %d" % [snow, there])
	ws.advance_ticks(120)
	ws.set_biome("alpine", false)
	_gate("L3b", absi(ws.ground_snow_bps - snow) < 1500 and ws.land_grounds.has("desert_dunes") and not ws.land_grounds.has("alpine"),
		"two hours later the peaks lie as he left them", "%d %d" % [snow, ws.ground_snow_bps])


## A sim whose land-to-come has another weather of its own than the front he brings, and could have that front too.
func _border() -> WeatherClimateSim:
	for d in range(95, 200):
		for h: int in [7, 13]:
			var ws := _sim("temperate_meadow", d, h)
			ws.step_hours(24)
			var own := ws.land_states("highland_moor", ws.current_tick / 360, ws.current_tick / 360)[0]
			if own != ws.weather_state:
				return ws
	return null


@warning_ignore("integer_division")
func _turn() -> void:
	var ws := _border()
	if ws == null:
		_gate("L4", false, "found a border to cross")
		return
	var front := ws.weather_state
	var set_down := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	set_down.import_state_dict(ws.export_state_dict(true), true)
	var moors := set_down.land_states("highland_moor", set_down.current_tick / 360, set_down.current_tick / 360)[0]
	set_down.set_biome("highland_moor", true)
	_gate("L4c", moors != front and set_down.weather_state == moors and set_down.land_turn_tick == 0, "set down in another land, that land's own weather is there at once", "%s, not %s" % [set_down.weather_state, front])
	ws.set_biome("highland_moor", false)
	var own := ws.land_state_now("highland_moor")
	var says := ws.peek_turns(1)[0]
	_gate("L4", own != front and ws.weather_state == front and String(says["state"]) == own and int(says["in_ticks"]) == 40,
		"the front holds over the border and the signs tell of the moor's own", "%s then %s" % [front, own])
	ws.advance_ticks(20)
	var held := ws.weather_state == front
	var snap := ws.export_state_dict(true)
	var twin := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var ok := bool(twin.import_state_dict(snap, true).get("ok", false)) and twin.state_hash() == ws.state_hash()
	var bare := snap.duplicate(true)
	for k: String in ["land_turn_tick", "land_grounds", "land_id"]:
		bare.erase(k)
	var poor := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	poor.import_state_dict(bare, false)
	ws.advance_ticks(25)
	twin.advance_ticks(25)
	poor.advance_ticks(25)
	_gate("L4b", held and ws.weather_state == own, "forty minutes on the moor has its own weather", ws.weather_state)
	_gate("L5(fault)", poor.weather_state != ws.weather_state, "a save without the land's fields is caught")
	var same := ok and twin.weather_state == ws.weather_state
	for i in 40:
		ws.advance_ticks(360)
		twin.advance_ticks(180)
		twin.advance_ticks(180)
		same = same and ws.weather_state == twin.weather_state and ws.ground_soak_bps == twin.ground_soak_bps and ws.ground_river_bps == twin.ground_river_bps
	ws.set_biome("temperate_meadow", false)
	twin.set_biome("temperate_meadow", false)
	_gate("L5", same and ws.state_hash() == twin.state_hash(), "saved in the middle of it, ten days on it is the same, and home again too")


func _rivers() -> void:
	var ws := _sim("temperate_meadow", 100)
	var low := WeatherActs.river01(ws)
	ws.set_weather_override("rain")
	ws.hold_to_tick(ws.current_tick + DAY)
	var one := WeatherActs.river01(ws)
	ws.hold_to_tick(ws.current_tick + DAY)
	var two := WeatherActs.river01(ws)
	ws.set_biome("fen", false)
	var over := WeatherActs.river01(ws)
	ws.set_weather_override("clear")
	ws.hold_to_tick(ws.current_tick + 3 * DAY)
	var after := WeatherActs.river01(ws)
	_gate("L6", low < 0.1 and one > 0.25 and one < 0.75 and two > 0.5 and after < 0.15, "two days of rain and the river is up, three dry days and it is down",
		"%.2f %.2f %.2f %.2f" % [low, one, two, after])
	_gate("L6b", is_equal_approx(two, over), "a border does not move the water")
	var th := _sim("taiga", 355)
	th.set_weather_override("snow")
	th.hold_to_tick(th.current_tick + 6 * DAY)
	var cold := WeatherActs.river01(th)
	var top := cold
	th.set_weather_override("clear")
	for i in 20:
		th.hold_to_tick(th.current_tick + DAY)
		top = maxf(top, WeatherActs.river01(th))
	_gate("L6c", cold < 0.05 and top > 0.12, "snow keeps the river low, its melting raises it", "%.2f %.2f" % [cold, top])


func _one_hard() -> void:
	var ws := _sim("temperate_meadow", 0)
	var from := float((WeatherActs.rules()["hard"] as Dictionary)["from"])
	var worst := 0
	var bare := 0
	var why := ""
	var n := 0
	for bid: String in ws.biome_ids():
		if bool(ws.get_biome_meta(bid)["surface_precipitation_blocked"]):
			continue
		for season in 4:
			for h: int in [3, 15]:
				ws.set_biome(bid, true)
				for st: String in ws.get_biome_seasonal_profile(bid, season)["allowed_states"]:
					ws.set_weather_override(st, season, h)
					for ground: Array in [[0, 0], [10000, 0], [0, 10000]]:
						ws.ground_soak_bps = ground[0]
						ws.ground_snow_bps = ground[1]
						ws.ground_ice_bps = 0
						n += 1
						var l := WeatherActs.loads(ws)
						var hard := 0
						var raw := 0
						for k: StringName in l:
							raw += 1 if float(l[k]) >= from else 0
							hard += 1 if float(l[k]) * WeatherActs.bears(ws, k) >= from else 0
						bare = maxi(bare, raw)
						if hard > worst:
							worst = hard
							why = "%s %s %s" % [bid, st, l]
	_gate("L7", worst == 1, "at most one hard condition on him, in %d skies" % n, "" if worst <= 1 else why)
	_gate("L7(fault)", bare > 1, "the bare loads would have piled %d on him" % bare)
	ws.apply_knobs({"weather.consequences": 0.0})
	var none := WeatherActs.lead(ws) == &"" and WeatherActs.river01(ws) == 0.0 and WeatherActs.pace_him(ws) == 1.0
	_gate("L7b", none, "with the knob at 0 nothing bears on him")


func _cost() -> void:
	var ws := _sim("temperate_meadow", 200)
	var worst := 0.0
	for bid: String in ["alpine", "fen", "steppe", "desert_dunes", "jungle", "highland_moor"]:
		var t := Time.get_ticks_usec()
		ws.set_biome(bid, false)
		worst = maxf(worst, float(Time.get_ticks_usec() - t) / 1000.0)
		ws.advance_ticks(300)
	_gate("L8", worst < 12.0, "a border crossed for the first time costs less than 12 ms on this box", "%.1f ms" % worst)


func _delve() -> void:
	var ws := _sim("highland_moor", 100)
	ws.step_day(2)
	var g := [ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_pass_bps]
	ws.set_biome("underdeep", true)
	ws.advance_ticks(30)
	var under := ws.surface_land()
	ws.set_biome("highland_moor", true)
	_gate("L9", under == "highland_moor" and g == [ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_pass_bps] and ws.land_turn_tick == 0,
		"a delve leaves the land above as it was")


## A strip of barley under `skies`, oldest first: how far the grain has come and how wet the earth is.
func _strip(skies: Array) -> Array:
	var farm := FarmingFishingSim.new()
	farm.create_plot(0, "strip")
	farm.till_plot(0, "strip", 10)
	farm.plant_crop(0, "strip", "barley", 10, "spring")
	for i in skies.size():
		farm.tick_farm_day(0, 10 + i, "spring", skies[i])
	var plot: Dictionary = (farm.ensure_slot(0)["plots"] as Dictionary)["strip"]
	return [float(plot["growth_progress"]), float(plot["soil_moisture"])]


func _fields() -> void:
	var ws := _sim("temperate_meadow", 10, 0)
	var wet_days := 0
	for i in 20:
		var fell := false
		for h in 24:
			ws.advance_ticks(60)
			fell = fell or ws.weather_state in ["rain", "storm"]
		wet_days += 1 if fell else 0
	var told := ws.field_days("temperate_meadow", 20)
	var said := 0
	for t: Dictionary in told:
		said += 1 if float(t["rain"]) > 0.0 else 0
	_gate("L10", told.size() == 20 and wet_days >= 4 and absi(said - wet_days) <= 1, "the fields are told of the days it rained", "%d of 20, told %d" % [wet_days, said])
	var twin := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	twin.import_state_dict(ws.export_state_dict(true), true)
	_gate("L10", twin.field_days("temperate_meadow", 20) == told, "and a save keeps it")
	var dry := _sim("temperate_meadow", 10, 0)
	dry.set_dry_spell(true)
	dry.step_day(20)
	var good := _strip(told.slice(0, 6))
	var poor := _strip(dry.field_days("temperate_meadow", 20).slice(0, 6))
	_gate("L10", good[0] > poor[0] * 1.25, "a strip nobody waters grows with the rain and starves in a drought", "%s, %s" % [good, poor])
	var bare: Array = []
	for t: Dictionary in told:
		bare.append({"rain": float(t["rain"]) > 0.0})
	_gate("L10(fault)", not (float(_strip(bare.slice(0, 6))[0]) > float(poor[0]) * 1.25), "the bare word that it rains waters nothing")
