extends SceneTree
## Cloud WE: weather one can read from afar, the rules (WeFront, the sim's wind of a turn, the sky's light going over; docs/cloud/we/afar.md).
##   F1  what comes, when and from where is what the sim then brings: over many turns of many worlds the state, the hour and the wind are the same
##   F2  its way: it is here in its hour whether he stands, runs at it or from it, and it never leaps
##   F3  a load finds it in the same place
##   F4  whoever has a roof is asked in before it is here, not long before, and beasts sooner than people; nobody by fairer weather
##   F5  the lands about: a land that lies wide shows it wide, on its own side, one bank for one land even over the seam of the ring
##   F6  no front when it gets fairer, with the weather off, or with a weather set by hand
##   F7  the light goes over by degrees and ends where it would have been at once
##   F8  people who are in before it is here know how long
## Each asked of a broken world too. godot --headless --path game --script res://tests/we/test_we_front.gd

const LANDS: Array[String] = ["temperate_meadow", "highland_moor", "taiga", "desert_dunes"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(500)])


## Runs world `sd` of `land` for `days` days by the hour: every front that was told, held against what came.
func _held(sd: int, land: String, days: int, planted: String) -> Dictionary:
	var ws := WeatherClimateSim.new(sd, land, 1440 * 30 * (sd % 12) + 900, true)
	var out := {"fronts": 0, "state": 0, "hour": 0, "side": 0, "pace": 0, "unsaid": 0, "again": 0}
	var c := {}
	for _h in days * 24:
		var was := WeFront.rank(ws.weather_state)
		var had := c
		c = WeFront.coming(ws)
		if not c.is_empty() and planted == "side":
			c["from"] = -(c["from"] as Vector3)
		if not had.is_empty() and not c.is_empty() and int(had["at"]) == int(c["at"]) and (had["from"] as Vector3).distance_to(c["from"]) > 0.001:
			out["again"] += 1                             # it changed its mind on the way
		ws.advance_ticks(60)
		if WeFront.rank(ws.weather_state) > was:
			if c.is_empty():
				out["unsaid"] += 1
				continue
			out["fronts"] += 1
			var wind := WeatherActs.wind_ms(ws)
			out["state"] += 1 if ws.weather_state == String(c["state"]) else 0
			out["hour"] += 1 if ws.current_tick == int(c["at"]) else 0
			out["side"] += 1 if (-(c["from"] as Vector3)).distance_to(wind.normalized()) < 0.02 else 0
			out["pace"] += 1 if absf(WeFront.pace(wind.length()) - float(c["pace"])) < 0.05 else 0
	return out


func _sum(planted: String) -> Dictionary:
	var all := {}
	for sd in 6:
		for land in LANDS:
			var r := _held(sd + 1, land, 12, planted)
			for k: String in r:
				all[k] = int(all.get(k, 0)) + int(r[k])
	return all


## A sim some minutes before harder weather of `kind` ("wet", "hard"), or null.
func _before(kind: String, sd := 1) -> WeatherClimateSim:
	for s in range(sd, sd + 30):
		var ws := WeatherClimateSim.new(s, "temperate_meadow", 900, true)
		for _h in 24 * 20:
			var c := WeFront.coming(ws, 2)
			if not c.is_empty() and int(c["at"]) - ws.current_tick == 60 and WeatherActs.shelter(ws) == &"" and String((WeatherActs.rules()["shelter"] as Dictionary).get(String(c["state"]), "")) == kind:
				return ws
			ws.advance_ticks(60)
	return null


## [m at the hour, the longest step of a frame in m a second] of a front 200 s off that he goes toward with `v` m a second.
func _way(v: float, planted: bool) -> Array:
	var f := {"pace": 12.0}
	var m := WeFront.far_m(f, 200.0)
	var left := 200.0
	var most := 0.0
	while left > 0.0:
		left -= 0.05
		var was := m
		m = WeFront.step(m, left, v, 0.05) if not planted else maxf(0.0, m - (12.0 + v) * 0.05)
		most = maxf(most, (was - m) / 0.05)
	return [snappedf(m, 0.1), snappedf(most, 0.1)]


func _run() -> void:
	var ok := _sum("")
	var n := int(ok["fronts"])
	_gate("F1a", n >= 40 and ok["state"] == n and ok["hour"] == n and ok["side"] == n and ok["pace"] == n and ok["unsaid"] == 0 and ok["again"] == 0, "what stands on the horizon is what comes, in its hour, with its wind", ok)
	var bad := _sum("side")
	_gate("F1b", int(bad["side"]) == 0, "planted: from the wrong side is caught", bad)

	var stands := _way(0.0, false)
	var runs := _way(6.0, false)
	var rides := _way(16.0, false)
	var flees := _way(-14.0, false)
	_gate("F2a", stands[0] < 1.0 and runs[0] < 1.0 and rides[0] < 1.0 and flees[0] < 1.0, "it is here in its hour, however he goes", [stands, runs, rides, flees])
	_gate("F2b", [stands, runs, rides, flees].all(func(r: Array) -> bool: return float(r[1]) <= 41.0), "and never leaps", [stands[1], runs[1], rides[1], flees[1]])
	_gate("F2c", _way(-14.0, true)[0] > 100.0, "planted: one that keeps its pace is not here when he rides from it", _way(-14.0, true))
	var ahead := WeFront.step(300.0, 60.0, 30.0, 1.0)
	_gate("F2d", ahead <= 270.1 and WeFront.step(20.0, 0.0, 0.0, 1.0) == 0.0, "he can ride into it, and what is late catches up", ahead)

	var ws := _before("hard")
	var twin := WeatherClimateSim.new(ws.world_seed, "temperate_meadow", 0, true)
	twin.import_state_dict(ws.export_state_dict())
	var a := WeFront.coming(ws)
	_gate("F3", str(a) == str(WeFront.coming(twin)) and not a.is_empty(), "a load finds the same front", a)

	var at := int(a["at"])
	var hard := [WeFront.asks(ws, at - 60), WeFront.asks(ws, at - 60, true), WeFront.asks(ws, at - 44), WeFront.asks(ws, at)]
	_gate("F4a", hard == [&"", &"hard", &"hard", &"hard"], "hard weather sends people in 45 minutes before, beasts an hour", hard)
	var wet := _before("wet")
	var wat := int(WeFront.coming(wet)["at"])
	var soft := [WeFront.asks(wet, wat - 40), WeFront.asks(wet, wat - 29)]
	_gate("F4b", soft == [&"", &"wet"], "rain half an hour before", soft)
	_gate("F4c", WeatherActs.shelter(ws) == &"", "planted: who asks the sky alone hears nothing yet", WeatherActs.shelter(ws))
	ws.knob_consequences = 0.0
	_gate("F6a", WeFront.coming(ws).is_empty() and WeFront.asks(ws, at) == &"", "with the weather's effects off nobody goes in", WeFront.coming(ws))
	ws.knob_consequences = 1.0
	_gate("F8", WeFront.fair_in_h(ws) != 0.0 and WeatherActs.fair_in_h(ws) == 0.0, "who is in before it is here is not told it is fair already", [WeFront.fair_in_h(ws), WeatherActs.fair_in_h(ws)])
	ws.set_weather_override("storm")
	_gate("F6b", WeFront.coming(ws).is_empty() and WeFront.leaving(ws).is_empty(), "a weather set by hand has no front")
	var fairer := 0
	var gone := 0
	for sd in 8:
		var w := WeatherClimateSim.new(sd + 1, "highland_moor", 900, true)
		for _h in 24 * 10:
			var c := WeFront.coming(w)
			fairer += 1 if not c.is_empty() and WeFront.rank(String(c["state"])) <= WeFront.rank(w.weather_state) else 0
			var was := WeFront.rank(w.weather_state)
			w.advance_ticks(60)
			if was >= 2 and WeFront.rank(w.weather_state) == 0:
				var l := WeFront.leaving(w)
				gone += 1 if not l.is_empty() and WeatherActs.wind_ms(w).normalized().distance_to(l["from"]) < 0.02 else -1000
	_gate("F6c", fairer == 0 and gone > 3, "no front brings fairer weather; what is over goes off down the wind", [fairer, gone])

	_lands()
	await _light()
	print("RESULT test_we_front: %d of %d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _lands() -> void:
	# meadow about him; a moor north of z = -600 all along; a small fen in the east; a taiga far in the south, beyond sight
	var map := func(x: float, z: float) -> String:
		if z < -600.0:
			return "moor"
		if Vector2(x - 900.0, z).length() < 200.0:
			return "fen"
		return "taiga" if z > 3000.0 else "meadow"
	var over := func(land: String) -> String: return {"moor": "storm", "fen": "fog", "taiga": "snow"}.get(land, "")
	var rows := WeFront.lands_about(map, over, Vector3.ZERO, "meadow")
	var moor: Dictionary = rows[0] if not rows.is_empty() else {}
	var fen: Dictionary = rows[1] if rows.size() > 1 else {}
	_gate("F5a", rows.size() == 2 and moor["land"] == "moor" and fen["land"] == "fen", "two lands have weather of their own, the hardest first", rows)
	if rows.size() < 2:
		return
	_gate("F5b", absf((moor["at"] as Vector3).x) < 30.0 and (moor["at"] as Vector3).z < -700.0 and (fen["at"] as Vector3).x > 700.0 and absf((fen["at"] as Vector3).z) < 60.0,
		"each stands over its own land", [moor["at"], fen["at"]])
	_gate("F5c", float(moor["wide"]) > 1.8 * float(fen["wide"]), "the wide land shows it wide", [moor["wide"], fen["wide"]])
	var south := func(x: float, z: float) -> String: return map.call(x, -z)            # the same over the seam of the ring (0 = +z)
	var seam := WeFront.lands_about(south, over, Vector3.ZERO, "meadow")
	_gate("F5d", seam.size() == 2 and (seam[0]["at"] as Vector3).distance_to((moor["at"] as Vector3) * Vector3(1, 1, -1)) < 60.0, "one land over the seam of the ring is one bank", seam)


## [the longest step of the sun's light from one reading to the next, the light at the end], a clear noon that turns to storm.
func _turn(fade_s: float) -> Array:
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	var ws := WeatherClimateSim.new(3, "temperate_meadow", 720, true)
	ws.set_weather_override("clear", null, 12)
	rig.apply_snapshot(ws.get_snapshot(), {"apply_shader_globals": false})
	rig.clock_paused = true
	ws.set_weather_override("storm", null, 12)
	var snap := ws.get_snapshot()
	snap["turn_fade_s"] = fade_s
	var was := rig._sun_energy_now
	var fog := rig._fog_dens_now
	var most := 0.0
	var most_fog := 0.0
	rig.apply_snapshot(snap, {"apply_shader_globals": false})
	var drops := rig._rain_mmi.multimesh.visible_instance_count
	for _i in 60:
		most = maxf(most, absf(rig._sun_energy_now - was))
		most_fog = maxf(most_fog, absf(rig._fog_dens_now - fog))
		was = rig._sun_energy_now
		fog = rig._fog_dens_now
		rig._step_turn_fade(0.25) if rig._turn_s > 0.0 else null
	var out := [snappedf(most, 0.001), snappedf(was, 0.0001), snappedf(most_fog, 0.0001), snappedf(fog, 0.00001), drops, rig._rain_mmi.multimesh.visible_instance_count]
	rig.queue_free()
	return out


func _light() -> void:
	var by := _turn(12.0)
	var at_once := _turn(0.0)
	_gate("F7a", float(by[0]) < 0.06 and float(by[2]) < 0.001 and int(by[4]) == 0, "the light and the haze go over by degrees, the first drops are few", by)
	_gate("F7b", absf(float(by[1]) - float(at_once[1])) < 0.001 and absf(float(by[3]) - float(at_once[3])) < 0.00002 and int(by[5]) == -1, "and end where they would have been", [by, at_once])
	_gate("F7c", float(at_once[0]) > 0.5, "planted: a switch is a jump of the light", at_once)
	await process_frame
