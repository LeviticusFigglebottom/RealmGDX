extends SceneTree
## Gates for weather continuity across the region's biome borders (docs/cloud/l/FAUNA.md section 6):
##   1 on the seam (the new biome under switch_weight) the weather biome never flips, however long;
##   2 across the border a front the new biome has odds for carries on unchanged (no re-roll) after settle_s;
##   3 a front the new biome has no odds for holds hold_s, then the new biome's own roll replaces it;
##   4 stepping back before settle_s changes nothing;
##   5 with a real WeatherClimateSim: the carried front survives the biome change and the next turns draw from the
##     new biome's odds;
##   6 AtmosphereRig: a snapshot with tint_fade_s crosses the sky, light and fog over that time (midway between, the
##     end exact); without it (region off) the air snaps as before.
## godot --headless --path game --script res://world/region/tests/test_weather_carry.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rules := {"switch_weight": 0.6, "settle_s": 4.0, "hold_s": 90.0, "fade_s": 6.0}
	var data := RegionWeatherCarry.new()
	_ok(not data.rules.is_empty() and data.fade_s() > 0.0, "the carry rules load from data (fade %.1f s)" % data.fade_s())
	var yes := func(_b: String, _s: String) -> bool: return true
	var no := func(_b: String, _s: String) -> bool: return false
	# ---- 1 the seam
	var w := RegionWeatherCarry.new(rules)
	w.decide("temperate_meadow", 1.0, "rain", yes, 0.0)
	var flipped := false
	for i in 200:
		var dec := w.decide("fen", 0.55, "rain", yes, 2.0)
		flipped = flipped or String(dec["biome"]) != "temperate_meadow"
	_ok(not flipped, "400 s on the seam (fen at 0.55): the weather stays with the meadow")
	# ---- 2 carried over
	var dec2 := {}
	var t := 0.0
	while t < 10.0:
		dec2 = w.decide("fen", 0.8, "rain", yes, 2.0)
		t += 2.0
		if String(dec2["biome"]) == "fen":
			break
	_ok(String(dec2["biome"]) == "fen" and not bool(dec2["resync"]) and t >= 4.0 and t <= 8.0,
		"into the fen the rain carries on, no re-roll, after %.0f s" % t)
	# ---- 3 a front the new biome has no odds for
	var w3 := RegionWeatherCarry.new(rules)
	w3.decide("alpine", 1.0, "snow", yes, 0.0)
	var held := 0.0
	var dec3 := {}
	for i in 100:
		dec3 = w3.decide("desert_dunes", 0.95, "snow", no, 2.0)
		if String(dec3["biome"]) == "desert_dunes":
			break
		held += 2.0
	_ok(String(dec3["biome"]) == "desert_dunes" and bool(dec3["resync"]) and held >= 90.0 and held <= 96.0,
		"snow into the dunes holds %.0f s, then the dunes roll their own weather" % held)
	var w3b := RegionWeatherCarry.new(rules)
	w3b.decide("alpine", 1.0, "snow", yes, 0.0)
	for i in 5:
		w3b.decide("desert_dunes", 0.95, "snow", no, 2.0)
	var dec3b := w3b.decide("desert_dunes", 0.95, "clear", yes, 2.0)
	_ok(String(dec3b["biome"]) == "desert_dunes" and not bool(dec3b["resync"]), "... or sooner, as soon as the sim's own turn brings a state the dunes have")
	# ---- 4 back before settle
	var w4 := RegionWeatherCarry.new(rules)
	w4.decide("taiga", 1.0, "overcast", yes, 0.0)
	w4.decide("steppe", 0.9, "overcast", yes, 2.0)
	var back := w4.decide("taiga", 0.9, "overcast", yes, 2.0)
	var again := w4.decide("steppe", 0.9, "overcast", yes, 2.0)
	_ok(String(back["biome"]) == "taiga" and String(again["biome"]) == "taiga" and w4.switches == 0, "a step over and back within settle_s changes nothing")
	# ---- 5 a real sim
	var sim := WeatherClimateSim.new(7, "temperate_meadow", 1000, true)
	var pair := _pair(sim)
	if pair.is_empty():
		_ok(false, "found a state two biomes share")
	else:
		var st := String(pair[2])
		sim.set_weather_override(st)
		sim._manual_override_active = false
		var before_state := sim.weather_state
		var w5 := RegionWeatherCarry.new(rules)
		w5.decide(String(pair[0]), 1.0, sim.weather_state, Callable(), 0.0)
		var allowed := func(b: String, s: String) -> bool:
			return int((sim.get_biome_seasonal_profile(b, sim.season_index)["state_weights_bps"] as Dictionary).get(s, 0)) > 0
		var d5 := {}
		for i in 4:
			d5 = w5.decide(String(pair[1]), 0.9, sim.weather_state, allowed, 2.0)
		if not bool(d5["resync"]):
			sim.set_biome(String(d5["biome"]), false)
		_ok(sim.biome_id == String(pair[1]) and sim.weather_state == before_state,
			"a real sim: %s carried from %s into %s unchanged" % [before_state, pair[0], pair[1]])
		var turns := {}
		for i in 12:
			sim.advance_ticks(360)
			turns[sim.weather_state] = true
		var foreign := false
		for s2: String in turns:
			foreign = foreign or not bool(allowed.call(String(pair[1]), s2))
		_ok(not foreign, "its next 12 turns draw only states the new biome has (%s)" % ", ".join(turns.keys()))
	# ---- 6 the rig's crossfade
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	await process_frame
	var base := WeatherClimateSim.new(3, "temperate_meadow", 600, true).get_snapshot()
	var a := base.duplicate()
	a["sky_tint"] = "#9cc8ee"
	a["light_tint"] = "#fff2d8"
	a["biome_fog_color"] = "#c8d8e4"
	a["biome_fog_density"] = 0.0006
	a["tint_fade_s"] = 6.0
	var b := a.duplicate()
	b["sky_tint"] = "#c87a40"
	b["light_tint"] = "#ffd0a0"
	b["biome_fog_color"] = "#a08060"
	b["biome_fog_density"] = 0.004
	var opts := {"apply_shader_globals": false}
	rig.apply_snapshot(a, opts)
	var at_a := rig.biome_air_now()
	rig.apply_snapshot(b, opts)
	var still := rig.biome_air_now()
	rig._process(3.0)
	var mid := rig.biome_air_now()
	rig._process(3.5)
	var end := rig.biome_air_now()
	_ok(str(still) == str(at_a), "the new biome's air does not snap in")
	var mid_ok := float(mid[2]) > 0.0006 + 0.0005 and float(mid[2]) < 0.004 - 0.0005 and (mid[0] as Color) != (at_a[0] as Color)
	_ok(mid_ok, "half way (3 s of 6) the fog density is between (%.4f)" % float(mid[2]))
	_ok(is_equal_approx(float(end[2]), 0.004) and (end[0] as Color).is_equal_approx(Color("#c87a40")), "after 6 s the air is the new biome's")
	var c := b.duplicate()
	c.erase("tint_fade_s")
	c["biome_fog_density"] = 0.001
	rig.apply_snapshot(c, opts)
	_ok(is_equal_approx(float(rig.biome_air_now()[2]), 0.001), "without tint_fade_s (region off) the air is set at once, as before")
	rig.queue_free()
	# Set down far off (a waystone) he meets that land's own weather; walked, ridden, on a seam or just loaded, the front holds.
	var far := RegionWeatherCarry.new()
	far.adopt("fen")
	_ok(not far.set_down("fen", 1.0, Vector3.ZERO, Vector3(500, 0, 0), 2.0) and not far.set_down("taiga", 0.4, Vector3.ZERO, Vector3(500, 0, 0), 2.0)
		and not far.set_down("taiga", 1.0, Vector3.ZERO, Vector3(90, 0, 0), 2.0) and not far.set_down("taiga", 1.0, Vector3.ZERO, Vector3(500, 0, 0), 60.0)
		and not far.set_down("taiga", 1.0, Vector3.INF, Vector3(500, 0, 0), 2.0) and far.weather_biome == "fen", "at a gallop, on a seam, within one land or after a load nobody was set down")
	_ok(far.set_down("taiga", 1.0, Vector3.ZERO, Vector3(500, 0, 0), 2.0) and far.weather_biome == "taiga", "set down half a kilometre off in another land: its own weather, at once")
	print("WEATHER CARRY: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## Two region biomes and a weather state both have odds for: [from, to, state].
static func _pair(sim: WeatherClimateSim) -> Array:
	var ids := ["temperate_meadow", "fen", "mixed_forest", "highland_moor", "coastal_cliffs", "taiga"]
	for i in ids.size():
		for j in ids.size():
			if i == j:
				continue
			var wa: Dictionary = sim.get_biome_seasonal_profile(ids[i], sim.season_index)["state_weights_bps"]
			var wb: Dictionary = sim.get_biome_seasonal_profile(ids[j], sim.season_index)["state_weights_bps"]
			for st: String in ["rain", "fog", "overcast"]:
				if int(wa.get(st, 0)) > 0 and int(wb.get(st, 0)) > 0:
					return [ids[i], ids[j], st]
	return []
