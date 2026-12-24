extends SceneTree
## Cloud WE, part SIGHT (docs/cloud/we/sight.md), the rules without the valley's bodies. Each part carries a planted
## fault its check must catch.
##   A  witnesses: fog and dark shorten how far they see, never how they hear; who missed it for the weather is known;
##      a row without `sight` sees as before
##   B  one already after him does not lose him near by, however thick the air; far off he does
##   C  the town: in a storm the market is thin but somebody still trades, the children go in, the watch keeps its
##      posts, people go one after another, and a clear sky puts everybody back exactly
##   D  signs and answers: words for every weather, short enough for a caption, and what is told is what then comes
##   E  a lair's beast sees its quarry less far in fog
##   F  the watchman after a wanted player loses him 80 m off in fog, not on a clear day, and never at 20 m
##   godot --headless --path game --script res://scenes/valley/tests/test_we_sight.gd

const NEAR := Vector3(0, 1.6, 0)

var _n := 0
var _bad := 0


func _initialize() -> void:
	_a_witnesses()
	_b_loses()
	_c_town()
	_d_words()
	_e_lair()
	_f_watch()
	print("test_we_sight: %d/%d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_n += 1
	if not cond:
		_bad += 1
	print(("  ok   " if cond else "  FAIL ") + what)


func _sim(state: String) -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	ws.set_weather_override(state)
	return ws


class Store extends RefCounted:
	var events := {}                 # X's notice die counts the deeds of the tick
	var seed := 5
	var tick := 1000
	var events := {}                    # what the witnesses' rule counts this hour's deeds in (CrimeWitness.deeds_this_tick)
	func knob(_k: String, d: Variant) -> Variant:
		return d


## Observers at 3, 8, 12 and 16 m all round the act, looking at it. The far one only sees it on a clear day.
func _rows(sight: float) -> Array:
	var out: Array = []
	for i in 40:
		var a := TAU * float(i) / 40.0
		var d: float = [3.0, 8.0, 12.0, 16.0][i % 4]
		var p := Vector3(cos(a), 0.0, sin(a)) * d + NEAR
		var r := {"id": i + 10, "pos": p, "facing": (NEAR - p).normalized(), "awake": true, "d": d}
		if sight < 1.0:
			r["sight"] = sight
		out.append(r)
	return out


func _seen_from(sight: float, d: float) -> int:
	var st := Store.new()
	var n := 0
	for r: Dictionary in _rows(sight):
		if float(r["d"]) == d and not CrimeWitness.witnesses(st, 1, 0, NEAR, [r]).is_empty():
			n += 1
	return n


func _a_witnesses() -> void:
	var fog := WeatherActs.sight(_sim("fog"))
	var night := WeatherActs.sight(_sim("clear"), 0.0)
	_ok(_seen_from(1.0, 16.0) > 0 and _seen_from(1.0, 12.0) > 0, "A1 on a clear day some see it from 12 and 16 m")
	_ok(_seen_from(fog, 12.0) == 0 and _seen_from(fog, 8.0) == 0 and _seen_from(night, 16.0) == 0, "A2 nobody sees it from 8 m in fog, nor from 16 m in the dark")
	_ok(_seen_from(0.1, 3.0) == _seen_from(1.0, 3.0) and _seen_from(1.0, 3.0) > 0, "A3 whoever is near enough to hear it is not fooled by any weather")
	var st := Store.new()
	var far := _rows(fog).filter(func(r: Dictionary) -> bool: return float(r["d"]) == 12.0)
	var hid := CrimeWitness.hidden_from(st, 1, 0, NEAR, far)
	_ok(not hid.is_empty() and hid.size() == _seen_from(1.0, 12.0) and CrimeWitness.hidden_from(st, 1, 0, NEAR, _rows(1.0)).is_empty(), "A4 those the fog hid it from are known, and nobody on a clear day (%d)" % hid.size())
	var planted := far.map(func(r: Dictionary) -> Dictionary: return r.merged({"sight": 1.0}, true))      # PLANTED: the rows forget the weather
	_ok(not CrimeWitness.witnesses(st, 1, 0, NEAR, planted).is_empty(), "A5 planted: rows that forget the weather are witnessed again")


func _b_loses() -> void:
	var worst := WeatherActs.sight(_sim("blizzard"), 0.0)
	var near := 1.0e9
	for k: Array in [[30.0, "foe_loses"], [30.0, "beast_loses"], [ValleyWatchPursuit.LEASH_M, "watch_loses"]]:
		near = minf(near, WeatherActs.loses_at(float(k[0]), worst, String(k[1])))
	_ok(near >= 10.0, "B1 in a blizzard by night nobody after him loses him within %.0f m" % near)
	_ok(WeatherActs.loses_at(ValleyWatchPursuit.LEASH_M, WeatherActs.sight(_sim("fog")), "watch_loses") < 0.5 * ValleyWatchPursuit.LEASH_M
		and WeatherActs.loses_at(30.0, 1.0, "foe_loses") == 30.0, "B2 the watch loses him sooner in fog; a clear day is as before")
	_ok(30.0 * worst < 10.0, "B3 planted: without the least distance a foe would forget him at %.0f m" % (30.0 * worst))
	_ok(WeatherActs.beast_finds(_sim("fog"), 0.0) == 1.0 and WeatherActs.beast_finds(_sim("storm"), 0.0) < 0.75, "B4 fog does not fool a nose; a storm does")


## {activity: people} at `m`, and who keeps a stall.
func _town(t: ResidentScheduleTable, m: int) -> Dictionary:
	var c := {}
	for p: Dictionary in t.people:
		var a := String(t.at_person(p, m, true)["activity"])
		c[a] = int(c.get(a, 0)) + 1
	return c


func _guards(t: ResidentScheduleTable, m: int) -> Array:
	return t.people.filter(func(p: Dictionary) -> bool: return String(p["role"]) == "guard").map(func(p: Dictionary) -> String:
		var a := String(t.at(String(p["row_key"]), m, true, int(p["shift_min"]))["activity"])
		return String(t.at_person(p, m, true)["activity"]) if a != "browsing" else "off his watch")


func _c_town() -> void:
	var t := ResidentScheduleTable.new(1, true)
	var hours := [480, 600, 660, 720, 840, 900, 960]
	var base := hours.map(func(m: int) -> Dictionary: return _town(t, m))
	var watch := hours.map(func(m: int) -> Array: return _guards(t, m))
	t.sky_turned(["weather_hard"], 0, true)
	var hard := hours.map(func(m: int) -> Dictionary: return _town(t, m))
	var least := 99
	var fewer := true
	var out := 0
	for i in hours.size():
		var b := int((base[i] as Dictionary).get("stall_front", 0))
		var h := int((hard[i] as Dictionary).get("stall_front", 0))
		least = mini(least, h)
		fewer = fewer and h < b
		for a: String in ["children_playing", "browsing", "bench_sitting", "farmer_rows", "fishing"]:
			out += int((hard[i] as Dictionary).get(a, 0))
	_ok(least >= 1 and fewer, "C1 in a storm stalls close at every hour of the market, and one at least still trades (%d)" % least)
	_ok(out == 0, "C2 nobody idles, plays, fishes or hoes in it")
	_ok(hours.map(func(m: int) -> Array: return _guards(t, m)) == watch, "C3 the watch keeps its posts")
	t.town_reasons = ["plenty"]
	_ok(int(_town(t, 930).get("browsing", 0)) == 0, "C8 nor does a time of plenty fill the square in a storm")
	t.town_reasons = []
	t.sky_turned(["weather_wet"], 0, true)
	var wet := _town(t, 840)
	_ok(int(wet.get("children_playing", 0)) == 0 and int(wet.get("stall_front", 0)) == int((base[4] as Dictionary).get("stall_front", 0)), "C4 in plain rain the children go in and every stall trades on")
	t.sky_turned([], 0, true)
	_ok(hours.map(func(m: int) -> Dictionary: return _town(t, m)) == base, "C5 a clear sky puts everybody back exactly")
	t.sky_turned(["weather_hard"], 600)
	var moved: Array = range(600, 608).map(func(m: int) -> int: return _changed(t, m))
	_ok(moved[0] < moved[7] and moved[2] < moved[7] and moved[7] > 4, "C6 they go one after another within a few minutes %s" % str(moved))
	t.sky_turned(["weather_hard"], 600, true)                      # PLANTED: all at once
	_ok(_changed(t, 600) == _changed(t, 607), "C7 planted: a town that answers all at once is seen to")


func _changed(t: ResidentScheduleTable, m: int) -> int:
	return t.people.filter(func(p: Dictionary) -> bool: return String(t.at_person(p, m, true).get("source", "")).begins_with("town:weather")).size()


func _d_words() -> void:
	var d := WeWeatherLife.doc()
	var miss: Array = []
	var long: Array = []
	for st: String in WeatherClimateSim.WEATHER_STATES:
		for k: String in ["answers", "holds"]:
			if ((d.get(k, {}) as Dictionary).get(st, []) as Array).is_empty():
				miss.append(k + ":" + st)
		var rows: Dictionary = (d.get("signs", {}) as Dictionary).get(st, {})
		for l: Variant in (rows.get("any", []) as Array) + (rows.get("old", []) as Array):
			if String(l).replace("{when}", "by afternoon").length() > 30:
				long.append(l)
	_ok(miss.is_empty() and long.is_empty(), "D1 every weather has its answer and no remark is too long for a caption %s %s" % [str(miss), str(long)])
	# What is told comes: a hundred changes on five seeds.
	var told := 0
	var wrong := 0
	var planted := 0
	for s in 5:
		var ws := WeatherClimateSim.new(100 + s, "temperate_meadow", 720, true)
		for _i in 20:
			ws.advance_ticks(300)
			var c := WeatherActs.coming(ws, 12)
			if c.is_empty():
				continue
			told += 1
			var was := ws.weather_state
			ws.advance_ticks(int(float(c["in_hours"]) * 60.0))
			wrong += 0 if ws.weather_state == String(c["state"]) else 1
			planted += 0 if ws.weather_state == was else 1            # PLANTED: "it holds" said instead
	_ok(told > 20 and wrong == 0, "D2 what is told is what comes (%d changes told, %d wrong)" % [told, wrong])
	_ok(planted > 0, "D3 planted: one who always says it holds is found wrong %d times" % planted)
	_ok(WeWeatherLife.when_word(14 * 60, 5.0) == "by evening" and WeWeatherLife.when_word(14 * 60, 1.0) == "soon" and WeWeatherLife.when_word(22 * 60, 4.0) == "tonight"
		and WeWeatherLife.hours_word(5.2) == "in five hours or so", "D4 the rough hour is said as people say it")


func _e_lair() -> void:
	var ai := MonsterAI.new()
	ai.species_data = {"stats": {"sight_m": 30.0}}
	ai.cell_pos = Vector3.ZERO
	var finds := func(m: float, k: float) -> bool:
		ai.sight_k = k
		ai.actors_by_slot = {0: {"pos": Vector3(m * 16.0, 0, 0), "active": true, "alive": true}}
		return int(ai._pick_target_slot()) == 0
	_ok(finds.call(25.0, 1.0) and not finds.call(25.0, 0.4) and finds.call(3.0, 0.25) and finds.call(11.0, 0.25), "E1 a lair's beast has him at 25 m on a clear day, not in fog; at 3 and 11 m always")


class Watchman extends RefCounted:
	var eid := 7
	var pos := Vector3.ZERO
	var yaw := 0.0
	var speed_now := 0.0
	var phase: StringName = &"at"
	var seated := false
	var pose_kind: StringName = &""
	var zone := "patrol"
	var target := Vector2.ZERO


class Town extends Node:
	var external_hold := {}
	var man := Watchman.new()
	func agent(_k: String) -> Object:
		return man
	func _route(_a: Object, _t: Vector2) -> void:
		pass


class Warrant extends RefCounted:
	func arrest_goal(_s: int) -> Dictionary:
		return {"guard_key": "g", "cause": 1}


func _pursued(at_m: float, sight: float) -> Dictionary:
	var town := Town.new()
	var p := ValleyWatchPursuit.new()
	p.tick(0.1, Warrant.new(), town, Vector3(10, 0, 0), sight)
	var r := p.tick(0.1, Warrant.new(), town, Vector3(at_m, 0, 0), sight)
	town.free()
	return r


func _f_watch() -> void:
	var fog := WeatherActs.sight(_sim("fog"))
	var lost := _pursued(80.0, fog)
	_ok(not bool(lost["pursuing"]) and bool(lost.get("lost", false)), "F1 he loses him 80 m off in fog, and it is known why")
	_ok(bool(_pursued(80.0, 1.0)["pursuing"]) and bool(_pursued(20.0, 0.25)["pursuing"]), "F2 not on a clear day, and never at 20 m")
	_ok(not bool(_pursued(130.0, 1.0).get("lost", false)), "F3 planted: one who simply walked off his beat is not told the weather hid him")
