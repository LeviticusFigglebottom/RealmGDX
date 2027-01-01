extends SceneTree
## Cloud U part 1 (RL): the pure road-life model, no scene. RoadLifeMix (who sets out, how many, from the world's
## state) and RoadParties (where each party is, from the valley time, the world and the saved deltas), and
## RoadLifeView's pure rules (in sight, caps). Every check runs once on the real data and once with a planted fault
## (a broken doc or input) that it must catch.
##
## Run: godot --headless --path game --script res://tests/roadlife/test_road_life_model.gd

const DAYS := 30
const LONG_M := 3000.0

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("RESULT road_life_model %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A check and its planted fault: `ok` on the real data must hold, `fault_ok` (the same check on the broken input)
## must not.
func _pair(id: String, what: String, ok: bool, fault_ok: bool, detail := "") -> void:
	_gate(id, ok, what, detail)
	_gate(id + "p", not fault_ok, "planted fault caught: " + what)


func _road(klass: String, id := "test_road", len_m := LONG_M) -> Dictionary:
	return {"id": id, "key": RoadParties.road_key(id), "klass": klass, "len": len_m, "s0": 0.0, "s1": len_m, "tags": ["*"],
		"inner_words": "Belorgard", "outer": [{"tag": "*", "words": "Wilimere", "dist_m": len_m}]}


func _peace() -> Dictionary:
	return {"war": 0.0, "armies_near": 0.0, "storm": 0.0, "season_summer": 1.0}


func _ctx(T: float, facts: Dictionary, extra := {}) -> Dictionary:
	var c := {"seed": 11, "T": T, "knob": 1.0, "facts": facts, "market_every": 7, "market_offset": 6, "danger": [], "pauses": [],
		"rain_now": false, "halts": {}, "fled": {}, "chronicle": []}
	c.merge(extra, true)
	return c


## Parties per km (both directions) measured at hour `h` on `days` ordinary days (no fair, no market day).
func _measure(d: Dictionary, road: Dictionary, h: float, facts: Dictionary, extra := {}, days := DAYS, day_filter := Callable()) -> float:
	var n := 0
	var k := 0
	var day := 0
	while k < days and day < days * 40:
		day += 1
		if day_filter.is_valid():
			if not bool(day_filter.call(d, day)):
				continue
		elif RoadLifeMix.is_fair(d, day) or posmod(day, 7) == 6:
			continue
		k += 1
		n += RoadParties.parties_on(d, road, _ctx(float(day) * 1440.0 + h * 60.0, facts, extra)).size()
	return float(n) / float(maxi(k, 1)) / (float(road["len"]) / 1000.0)


func _states(d: Dictionary, road: Dictionary, T: float, facts: Dictionary, extra := {}) -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in RoadParties.parties_on(d, road, _ctx(T, facts, extra)):
		out[String(p["state"])] = int(out.get(String(p["state"]), 0)) + 1
	return out


func _broken(path: Array, value: Variant) -> Dictionary:
	var d: Dictionary = RoadLifeMix.doc().duplicate(true)
	var cur: Dictionary = d
	for i in path.size() - 1:
		cur = cur[path[i]]
	cur[path[-1]] = value
	return d


## [looks that differ, looks, parties]. `plant`: one who set out is lost from what is remembered.
func _walk(d: Dictionary, plant: bool) -> Array:
	var two := [_road("arterial", "walk_a", 900.0), _road("lane", "walk_b", 500.0)]
	var out := [0, 0, 0]
	var T := 5.0 * 1440.0 + 300.0
	for i in 260:
		T += 0.5 if i % 40 < 30 else 97.0
		if i == 200:
			T -= 700.0
		var facts := _peace()
		var extra := {"rain_now": i % 50 > 40, "pauses": [[T - 90.0, T - 30.0]] if i % 50 > 40 else []}
		if i > 60 and i < 120:
			facts["war"] = 1.0
		if i > 90 and i < 150:
			extra["danger"] = [[T - 200.0 - float(i % 7), 0.7]]
		if i > 170:
			extra["market_offset"] = 3
		for r: Dictionary in two:
			r["tags"] = ["mill"] if i > 130 and i < 160 else ["*"]          # its other places are shut
			var kept := RoadParties.parties_on(d, r, _ctx(T, facts, extra))
			var was := [RoadParties._mix_cache, RoadParties._set_out]
			RoadParties._mix_cache = {}
			RoadParties._set_out = {}
			var anew := RoadParties.parties_on(d, r, _ctx(T, facts, extra))
			RoadParties._mix_cache = was[0]
			RoadParties._set_out = was[1]
			out[0] += int(RealmRng.canonical_json(kept) != RealmRng.canonical_json(anew))
			out[1] += 1
			out[2] += anew.size()
		if plant and i == 20:
			for k: String in RoadParties._set_out:
				(RoadParties._set_out[k]["out"] as Array).clear()
	RoadParties.forget()
	return out


func _run() -> void:
	var d := RoadLifeMix.doc()
	_gate("RL0", not d.is_empty() and not RoadLifeMix.kinds(d).is_empty(), "data/surfacing/road_life.json loads with its kinds", str(RoadLifeMix.kinds(d).size()))
	# ---- RL1 the named mean: midday bands per road class
	var bands: Dictionary = (d["density"] as Dictionary)["bands_check"]
	for klass: String in ["arterial", "lane", "trail"]:
		var b: Array = bands[klass]
		var m := _measure(d, _road(klass), 12.0, _peace())
		var in_band := func(x: float) -> bool: return x >= float(b[0]) and x <= float(b[1])
		var bad := _broken(["density", "classes", klass], [{"from": 0, "per_km": float(b[1]) * 2.5}])
		var mb := _measure(bad, _road(klass), 12.0, _peace())
		_pair("RL1" + klass.substr(0, 1), "%s road at midday: %.1f parties per km, band %s" % [klass, m, str(b)], in_band.call(m), in_band.call(mb),
			"fault (base x2.5) measures %.1f" % mb)
	# ---- RL2 determinism
	var road := _road("arterial")
	var a := RoadParties.parties_on(d, road, _ctx(3.0 * 1440.0 + 700.0, _peace()))
	var b2 := RoadParties.parties_on(d, road, _ctx(3.0 * 1440.0 + 700.0, _peace()))
	var c2 := RoadParties.parties_on(d, road, _ctx(3.0 * 1440.0 + 700.0, _peace(), {"seed": 12}))
	_pair("RL2", "same seed, time and world: the same parties, in the same places (%d)" % a.size(),
		RealmRng.canonical_json(a) == RealmRng.canonical_json(b2) and not a.is_empty(), RealmRng.canonical_json(a) == RealmRng.canonical_json(c2) and not a.is_empty())
	# ---- RL3 a party walks on: same id a little later, further along, by its speed
	var moved_ok := false
	var later := RoadParties.parties_on(d, road, _ctx(3.0 * 1440.0 + 710.0, _peace()))
	var detail := ""
	for p: Dictionary in a:
		for q: Dictionary in later:
			if int(q["id"]) == int(p["id"]) and String(p["state"]) == "moving" and String(q["state"]) == "moving":
				var want := RoadLifeMix.m_per_game_min(float(p["speed_mps"])) * 10.0
				var got := (float(q["s"]) - float(p["s"])) * float(p["heading"])
				moved_ok = absf(got - want) < 0.01
				detail = "%s %.2f m in 10 valley min (want %.2f)" % [String(p["kind"]), got, want]
				break
		if detail != "":
			break
	_gate("RL3", moved_ok, "a party walks on at its kind's speed", detail)
	# ---- RL4 war empties the everyday roads, brings the watch and the levy
	var war := _peace()
	war["war"] = 1.0
	war["armies_near"] = 1.0
	var m_peace := _measure(d, road, 12.0, _peace())
	var m_war := _measure(d, road, 12.0, war)
	var m_war_bad := _measure(_broken(["density", "multipliers", "war"], 1.0), road, 12.0, war)
	var w_war := RoadLifeMix.weights(d, "arterial", 12.0, war, ["*"], 0)
	var w_peace := RoadLifeMix.weights(d, "arterial", 12.0, _peace(), ["*"], 0)
	_pair("RL4", "war empties the road: %.1f -> %.1f per km" % [m_peace, m_war], m_war < m_peace * 0.5, m_war_bad < m_peace * 0.5,
		"fault (war x1) %.1f" % m_war_bad)
	_gate("RL4b", float(w_war.get("levy", 0.0)) > 0.0 and float(w_peace.get("levy", 0.0)) == 0.0 and float(w_war["patrol"]) > float(w_peace["patrol"]),
		"war brings the levy and more of the watch", "levy %.2f, watch %.2f -> %.2f" % [float(w_war.get("levy", 0.0)), float(w_peace["patrol"]), float(w_war["patrol"])])
	# ---- RL5 a fair fills it
	var fair_day := func(dd: Dictionary, day: int) -> bool: return RoadLifeMix.is_fair(dd, day)
	var short := _road("arterial", "test_short", 600.0)
	var m_morning := _measure(d, short, 12.0, _peace(), {}, 60)
	var m_fair := _measure(d, short, 12.0, _peace(), {}, 10, fair_day)
	var m_fair_bad := _measure(_broken(["density", "multipliers", "fair"], 1.0), short, 12.0, _peace(), {}, 10, fair_day)
	_pair("RL5", "a fair fills a 600 m road at midday: %.1f -> %.1f per km" % [m_morning, m_fair], m_fair > m_morning * 1.35, m_fair_bad > m_morning * 1.35,
		"fault (fair x1) %.1f" % m_fair_bad)
	# ---- RL6 night: almost nobody on the move, the rest camp by the road
	var night_moving := 0.0
	var camped := 0
	for day in range(1, 11):
		var st := _states(d, road, float(day) * 1440.0 + 60.0, _peace())
		night_moving += float(st.get("moving", 0))
		camped += int(st.get("camp", 0))
	night_moving /= 10.0 * LONG_M / 1000.0
	var bad_night := _broken(["time", "camp_from_h"], 2.0)
	for k: String in (bad_night["kinds"] as Dictionary):
		((bad_night["kinds"] as Dictionary)[k] as Dictionary).erase("camp_h")
	var bad_camped := 0
	for day in range(1, 11):
		bad_camped += int(_states(bad_night, road, float(day) * 1440.0 + 60.0, _peace()).get("camp", 0))
	_pair("RL6", "night: %.2f per km on the move, %d parties camped by the road (10 nights)" % [night_moving, camped], night_moving < 0.8 and camped > 0,
		bad_camped > 0, "fault (camps from 02:00) camped %d" % bad_camped)
	# ---- RL6b families are off the road by dusk (AUDIT_8: three of them walked between nine and eleven at night)
	var late := {"walk": 0, "stand": 0, "others": 0, "bad": 0}
	var no_dusk := _broken(["kinds", "family", "camp_h"], [21.0, 5.0])
	for day in range(1, 41):
		for h: float in [19.5, 20.5, 23.0, 3.0]:
			var T := float(day) * 1440.0 + h * 60.0
			for q: Dictionary in RoadParties.parties_on(d, road, _ctx(T, {"war": 1.0}, {})):
				if String(q["kind"]) == "family":
					late["walk" if String(q["state"]) == "moving" else "stand"] += 1
				elif String(q["state"]) == "moving" and h < 21.0:
					late["others"] += 1
			for q: Dictionary in RoadParties.parties_on(no_dusk, road, _ctx(T, {"war": 1.0}, {})):
				late["bad"] += 1 if String(q["kind"]) == "family" and String(q["state"]) == "moving" else 0
	_pair("RL6b", "after dusk no family walks, though others still do", int(late.walk) == 0 and int(late.stand) > 0 and int(late.others) > 0, int(late.bad) == 0,
		"%s" % str(late))
	# ---- RL6c farmers are behind a door by dark, and whoever may walk or camp at night has a light (WE's request)
	var outside := 0
	var outside_bad := 0
	var no_door := _broken(["kinds", "farmer", "indoors"], false)
	for day in range(1, 41):
		for h: float in [19.5, 22.0, 3.0]:
			var T := float(day) * 1440.0 + h * 60.0
			outside += RoadParties.parties_on(d, road, _ctx(T, _peace(), {})).filter(func(q: Dictionary) -> bool: return String(q["kind"]) == "farmer").size()
			outside_bad += RoadParties.parties_on(no_door, road, _ctx(T, _peace(), {})).filter(func(q: Dictionary) -> bool: return String(q["kind"]) == "farmer").size()
	_pair("RL6c", "no farmer is on the road after dark", outside == 0, outside_bad == 0, "without a door %d" % outside_bad)
	var unlit: Array = (RoadLifeMix.kinds(d) as Dictionary).keys().filter(func(k: String) -> bool:
		var sp: Dictionary = RoadLifeMix.kinds(d)[k]
		return not bool(sp.get("lantern", false)) and (sp.get("camp_h", []) as Array).is_empty())
	_gate("RL6d", unlit.is_empty(), "each kind has a light, or is off the road by dusk", str(unlit))
	# ---- RL6e who gives way: the one it would walk into stops it, the one who passes beside it does not
	var walker := {"yaw": 0.0}
	var way := func(x: float, z: float) -> Vector2: return RoadLife._in_its_way(walker, Vector3.ZERO, Vector3(x, 0.0, z))
	_gate("RL6e", (way.call(0.0, 2.0) as Vector2).is_equal_approx(Vector2(2.0, 0.0)) and absf((way.call(2.0, 1.0) as Vector2).y) > 1.2 and (way.call(0.0, -1.0) as Vector2).x < 0.0,
		"before it, beside it and behind it are told apart", "%s %s %s" % [way.call(0.0, 2.0), way.call(2.0, 1.0), way.call(0.0, -1.0)])
	# ---- RL20 (cloud WE) every multiplier's name is a fact that exists (a "winter" that nobody told kept farmers and shepherds on the roads all year),
	# here and in the encounters' file; and what winter's roads then are, on three seeds: fewer, and never empty
	var told := (WildWorldRead.read(null, 0, {"on_road": true, "klass": "arterial"}, {"hour": 12.0}, {}, WildEncounterDirector.doc())["facts"] as Dictionary).keys()
	told.append_array(["fair", "market_day", "danger"])                   # the day's own (RoadParties)
	var unheard := func(doc: Dictionary) -> Array:
		var out: Array = []
		for k: String in (doc.get("kinds", {}) as Dictionary):
			var kd: Dictionary = doc["kinds"][k]
			var mu: Dictionary = kd.get("mult", (kd.get("weight", {}) as Dictionary).get("mult", {}) if kd.get("weight") is Dictionary else {})
			for f: String in mu:
				if f not in told:
					out.append(k + ": " + f)
		return out
	_pair("RL20", "every multiplier asks a fact somebody tells", (unheard.call(d) as Array).is_empty() and (unheard.call(WildEncounterDirector.doc()) as Array).is_empty(),
		(unheard.call(_broken(["kinds", "farmer", "mult"], {"winter": 0.5})) as Array).is_empty(), "%s %s; %d facts" % [unheard.call(d), unheard.call(WildEncounterDirector.doc()), told.size()])
	var by_lane := _road("lane", "winter_lane")
	var counted := func(doc: Dictionary, season: String) -> Dictionary:
		var by := {"all": 0}
		for sd: int in [1, 5, 15]:                               # (at eleven only: a shepherd is out all day and would be counted again and again)
			for day in range(1, 101):
				for h: int in [11]:
					RoadParties.forget()
					for p: Dictionary in RoadParties.parties_on(doc, by_lane, _ctx(float(day) * 1440.0 + float(h) * 60.0, {"war": 0.0, "armies_near": 0.0, "storm": 0.0, "season_" + season: 1.0}, {"seed": sd})):
						by["all"] += 1
						by[String(p["kind"])] = int(by.get(String(p["kind"]), 0)) + 1
		RoadParties.forget()
		return by
	var su: Dictionary = counted.call(d, "summer")
	var wi: Dictionary = counted.call(d, "winter")
	var old := _broken(["kinds", "farmer", "mult"], {"market_day": 2.5, "fair": 2.0, "winter": 0.5})
	old["kinds"]["shepherd"]["mult"] = {"winter": 0.2, "war": 0.8}
	var wo: Dictionary = counted.call(old, "winter")
	# (Heads, winter against summer. With the names wrong 0.79 of the shepherds and 0.80 of the farmers were still about, the roads' own winter; right, some
	# 0.35 and 0.53: the bars stand halfway.)
	var thins := func(w: Dictionary) -> bool: return float(w.get("shepherd", 0)) < 0.57 * float(su["shepherd"]) and float(w.get("farmer", 0)) < 0.67 * float(su["farmer"])
	_pair("RL20b", "in winter shepherds and farmers stay at home more than others do", bool(thins.call(wi)), bool(thins.call(wo)), "summer %s, winter %s, as it was %s" % [su, wi, wo])
	_gate("RL20c", float(wi["all"]) > 0.4 * float(su["all"]) and float(wi["all"]) < 0.95 * float(su["all"]), "winter's roads: fewer, not empty", "%d of %d" % [wi["all"], su["all"]])
	# ---- RL7 rain: who shelters stands still, who does not goes on
	var T0 := 5.0 * 1440.0 + 600.0
	var rain := {"rain_now": true, "pauses": [[T0, INF]]}
	var r0 := RoadParties.parties_on(d, road, _ctx(T0 + 1.0, _peace(), rain))
	var r1 := RoadParties.parties_on(d, road, _ctx(T0 + 30.0, _peace(), rain))
	var still := 0
	var went := 0
	var sheltering := 0
	for p: Dictionary in r0:
		var spec: Dictionary = RoadLifeMix.kinds(d)[String(p["kind"])]
		for q: Dictionary in r1:
			if int(q["id"]) != int(p["id"]):
				continue
			if bool(spec.get("shelters", false)):
				sheltering += 1 if String(q["state"]) == "shelter" else 0
				still += 1 if absf(float(q["s"]) - float(p["s"])) < 0.001 else 0
			else:
				went += 1 if absf(float(q["s"]) - float(p["s"])) > 1.0 else 0
	var r1b := RoadParties.parties_on(d, road, _ctx(T0 + 30.0, _peace(), {"rain_now": true, "pauses": []}))
	var still_bad := 0
	for p: Dictionary in r0:
		for q: Dictionary in r1b:
			if int(q["id"]) == int(p["id"]) and bool((RoadLifeMix.kinds(d)[String(p["kind"])] as Dictionary).get("shelters", false)) and absf(float(q["s"]) - float(p["s"])) < 0.001:
				still_bad += 1
	_pair("RL7", "rain: %d sheltering stand still (%d say so), %d others go on" % [still, sheltering, went], still > 0 and sheltering == still and went > 0,
		still_bad > 0, "fault (no rain spell given) still %d" % still_bad)
	# ---- RL8 flee: a fled party runs back the way it came and leaves the road
	var mid: Dictionary = {}
	for p: Dictionary in a:
		if String(p["state"]) == "moving":
			mid = p
			break
	var Tf := 3.0 * 1440.0 + 700.0
	var fled := {mid["sid"]: {"road": "test_road", "t": Tf, "s": float(mid["s"]), "heading": -float(mid["heading"])}}
	var f1 := RoadParties.parties_on(d, road, _ctx(Tf + 5.0, _peace(), {"fled": fled}))
	var f_found: Dictionary = {}
	for q: Dictionary in f1:
		if String(q["sid"]) == String(mid["sid"]):
			f_found = q
	var fv := RoadLifeMix.m_per_game_min(float((d["talk"] as Dictionary)["flee_speed_mps"]))
	var flee_ok := String(f_found.get("state", "")) == "flee" and absf((float(f_found.get("s", 0.0)) - float(mid["s"])) * -float(mid["heading"]) - fv * 5.0) < 0.01
	var gone := true
	for q: Dictionary in RoadParties.parties_on(d, road, _ctx(Tf + 2.0 * LONG_M / fv, _peace(), {"fled": fled})):
		gone = gone and String(q["sid"]) != String(mid["sid"])
	var f_bad := RoadParties.parties_on(d, road, _ctx(Tf + 5.0, _peace(), {"fled": {}}))
	var bad_flee := false
	for q: Dictionary in f_bad:
		bad_flee = bad_flee or (String(q["sid"]) == String(mid["sid"]) and String(q["state"]) == "flee")
	_pair("RL8", "a fled %s runs back the way it came and leaves the road" % String(mid.get("kind", "")), flee_ok and gone, bad_flee,
		"s %.1f -> %.1f" % [float(mid.get("s", 0.0)), float(f_found.get("s", -1.0))])
	# ---- RL9 danger reported on a road thins it (the loop back), and fades
	var Td := 8.0 * 1440.0 + 720.0
	var dr := {"danger": [[Td - 30.0, 1.0]]}
	var mix_d := RoadLifeMix.per_km(d, "arterial", 12.0, RoadParties.facts_at(d, _peace(), _ctx(Td, _peace(), dr), Td), 1.0)
	var mix_0 := RoadLifeMix.per_km(d, "arterial", 12.0, RoadParties.facts_at(d, _peace(), _ctx(Td, _peace()), Td), 1.0)
	var later_d := RoadParties.danger_at(d, dr["danger"], Td + 13.0 * 60.0)
	var bad_d := RoadLifeMix.per_km(_broken(["density", "multipliers", "danger_full"], 1.0), "arterial", 12.0,
		RoadParties.facts_at(d, _peace(), _ctx(Td, _peace(), dr), Td), 1.0)
	_pair("RL9", "danger reported here thins the road (%.1f -> %.1f per km) and fades (%.2f after 13 h)" % [mix_0, mix_d, later_d],
		mix_d < mix_0 * 0.5 and later_d == 0.0, bad_d < mix_0 * 0.5)
	# ---- RL10 hard bounds: the knob 0..3, the cap per km
	var crowd := _peace()
	crowd["fair"] = 1.0
	var per3 := RoadLifeMix.per_km(d, "arterial", 12.0, crowd, 3.0)
	var per9 := RoadLifeMix.per_km(d, "arterial", 12.0, crowd, 9.0)
	var cap := RoadLifeMix.cap_per_km(d, "arterial")
	var worst := 0
	for day in range(1, 8):
		var ps := RoadParties.parties_on(d, road, _ctx(float(day) * 1440.0 + 720.0, crowd, {"knob": 3.0}))
		for km in int(LONG_M / 1000.0):
			var n := 0
			for p: Dictionary in ps:
				if float(p["s"]) >= float(km) * 1000.0 and float(p["s"]) < float(km + 1) * 1000.0:
					n += 1
			worst = maxi(worst, n)
	var zero := RoadParties.parties_on(d, road, _ctx(720.0 + 1440.0, _peace(), {"knob": 0.0})).size()
	var per_bad := RoadLifeMix.per_km(_broken(["density", "cap_per_km", "arterial"], 999.0), "arterial", 12.0, crowd, 3.0)
	_pair("RL10", "bounds: knob 3 + a fair stays under the cap (%.1f / %.0f per km; knob 9 = knob 3; busiest km %d), knob 0 = nobody (%d)" % [per3, cap, worst, zero],
		per3 <= cap and per9 == per3 and worst <= int(cap) + 1 and zero == 0, per_bad <= cap)
	# ---- RL11 a farmer to market and home again: the same party both ways
	var lane := _road("lane", "test_lane", 600.0)
	var seen_in: Dictionary = {}
	var both := ""
	for day in range(1, 20):
		for h in range(5, 21):
			for p: Dictionary in RoadParties.parties_on(d, lane, _ctx(float(day) * 1440.0 + float(h) * 60.0, _peace())):
				if not bool(p["round_trip"]):
					continue
				if float(p["heading"]) < 0.0:
					seen_in[String(p["sid"])] = String(p["kind"])
				elif seen_in.has(String(p["sid"])) and both == "":
					both = "%s %s" % [String(p["kind"]), String(p["sid"])]
		if both != "":
			break
	_gate("RL11", both != "", "a round trip (to market and home again) is the same party both ways", both)
	# ---- RL12 real places: the party is bound from a real place to a real place
	var named := true
	for p: Dictionary in a:
		named = named and String(p["from"]) != "" and String(p["to"]) != "" and String(p["from"]) != String(p["to"]) and not (p["names"] as Array).is_empty()
	_gate("RL12", named and not a.is_empty(), "every party comes from a named place, is bound for another, and has names")
	# ---- RL13 the Chronicle's own: a caravan at its true distance on the road that bears its way
	var vroad := _road("arterial", "east_caravan_highroad", 250.0)
	vroad["bearing"] = Vector2(1, 0)
	var home := Vector2(1000, 1000)
	var cv := {"id": 77, "kind": "caravan", "x": 1000 + 120 * 16, "z": 1000, "origin": 5, "destination": 9, "troops": 3}
	var near := RoadParties.chronicle_on_road(d, vroad, cv, home, 5, 100.0, {5: "Belorgard", 9: "Wilimere"})
	var far := RoadParties.chronicle_on_road(d, vroad, {"id": 78, "kind": "caravan", "x": 1000 + 4000 * 16, "z": 1000}, home, 5, 100.0, {})
	var wrong := RoadParties.chronicle_on_road(d, vroad, {"id": 79, "kind": "caravan", "x": 1000 - 120 * 16, "z": 1000}, home, 5, 100.0, {})
	var on := RoadParties.parties_on(d, vroad, _ctx(110.0, _peace(), {"chronicle": [near], "knob": 0.0}))
	_gate("RL13", not near.is_empty() and absf(float(near["s_at"]) - 120.0) < 0.01 and String(near["to"]) == "Wilimere" and far.is_empty() and wrong.is_empty()
		and on.size() == 1 and float(on[0]["s"]) > 120.0, "a Chronicle caravan 120 m out on the highroad's bearing is on the road, outbound to its goal; 4 km off or behind, it is not",
		str(on))
	var army := RoadParties.chronicle_on_road(d, vroad, {"id": 80, "kind": "army", "x": 1000 + 60 * 16, "z": 1000 + 5 * 16, "goal": 5}, home, 5, 100.0, {})
	_gate("RL13b", not army.is_empty() and float(army["heading"]) < 0.0 and int(army["people"]) >= 8, "a Chronicle army marching on the home settlement comes down the road toward it")
	# ---- RL14 the view's rules: nothing appears in plain sight; caps on bodies
	var v: Dictionary = d["view"]
	var eye := Vector3.ZERO
	var fwd := Vector3(0, 0, 1)
	var sight_ok := RoadLifeView.in_sight(v, eye, fwd, Vector3(0, 0, 40)) and not RoadLifeView.in_sight(v, eye, fwd, Vector3(0, 0, -40)) \
		and not RoadLifeView.in_sight(v, eye, fwd, Vector3(0, 0, 140))
	var bad_v := v.duplicate()
	bad_v["view_cone_deg"] = 0.0
	_pair("RL14", "in sight: ahead within hide_m; not behind, not far", sight_ok, RoadLifeView.in_sight(bad_v, eye, fwd, Vector3(10, 0, 40)))
	# A party comes into being forty metres before him: it has no body in that frame nor in any later one until he looks away, and has it then.
	# Planted: a party that was there when he came is seen at once.
	var watched := RoadLifeView.new()
	watched._v = v
	var newcomer := {"sid": "new", "pos": Vector3(0, 0, 40), "people": 0}
	var there := {"sid": "old", "pos": Vector3(5, 0, 40), "people": 0}
	watched.update(0.1, [there], eye, fwd)
	var stood := watched._bodies.has("old")
	var seen := 0
	for _i in 10:
		watched.update(0.1, [there, newcomer], eye, fwd)
		seen += 1 if watched._bodies.has("new") else 0
	var waited := watched.waits("new")
	watched.update(0.1, [there, newcomer], eye, -fwd)
	_gate("RL14b", seen == 0 and waited and stood and watched._bodies.has("new") and not watched.waits("new"),
		"who comes into being in plain sight waits for as long as he looks there", "seen in %d frames of 10, there when he came: %s, once he looked away: %s" % [seen, stood, watched._bodies.has("new")])
	watched.free()
	# Six stand there already, the cap. A seventh comes into being before him, then one of the six is gone: the seventh does not
	# take the empty place under his eyes. (Until 31 December it did: left out by the cap it counted as known.)
	var crowded := RoadLifeView.new()
	crowded._v = v
	var six: Array = []
	for i in int(v["max_parties_drawn"]):
		six.append({"sid": "s%d" % i, "pos": Vector3(float(i) * 3.0, 0, 40), "people": 0})
	crowded.update(0.1, six, eye, fwd)
	var seventh := {"sid": "seventh", "pos": Vector3(-6, 0, 50), "people": 0}
	crowded.update(0.1, six + [seventh], eye, fwd)
	var left := six.slice(1)
	crowded.update(0.1, left + [seventh], eye, fwd)
	(crowded._bodies as Dictionary).erase("s0")          # its ghost has walked off
	var up := 0
	for _i in 6:
		crowded.update(0.1, left + [seventh], eye, fwd)
		up += 1 if crowded._bodies.has("seventh") else 0
	var held := crowded.waits("seventh")
	crowded.update(0.1, left + [seventh], eye, -fwd)
	_gate("RL14c", up == 0 and held and crowded._bodies.has("seventh"), "nor does one the caps had left out come up when a place is free",
		"seen in %d frames of 6; once he looked away: %s" % [up, crowded._bodies.has("seventh")])
	# He is carried to another place where six others are: they stand there at once, though the caps were full of the first six.
	var there2: Array = []
	for i in int(v["max_parties_drawn"]):
		there2.append({"sid": "t%d" % i, "pos": Vector3(1000.0 + float(i) * 3.0, 0, 40), "people": 0})
	crowded.arrive()
	crowded.update(0.1, there2, Vector3(1000, 0, 0), fwd)
	_gate("RL14d", there2.all(func(q: Dictionary) -> bool: return crowded._bodies.has(q["sid"]) and not crowded.waits(q["sid"])),
		"who is there where he comes to is seen at once", str(crowded._bodies.keys()))
	var untold := RoadLifeView.new()
	untold._v = v
	untold.update(0.1, six, eye, fwd)
	untold.update(0.1, there2, Vector3(1000, 0, 0), fwd)
	_gate("RL14dp", there2.any(func(q: Dictionary) -> bool: return untold.waits(q["sid"])), "planted fault caught: an arrival nobody tells the view of leaves them unseen")
	untold.free()
	crowded.free()
	var many: Array = []
	for i in 30:
		many.append({"sid": "p%d" % i, "pos": Vector3(float(i), 0, 10), "people": 3, "animals": 4, "rides": i % 5 == 0})
	var chosen := RoadLifeView.choose(v, many, eye)
	var ppl := 0
	var anim := 0
	var riders := 0
	for sid: String in chosen:
		var i := int(sid.substr(1))
		ppl += 3
		anim += 4
		riders += 3 if i % 5 == 0 else 0
	var bad_caps := v.duplicate()
	bad_caps["max_people"] = 999
	bad_caps["max_parties_drawn"] = 999
	bad_caps["max_animals"] = 999
	var chosen_bad := RoadLifeView.choose(bad_caps, many, eye)
	var under := func(n: int, pp: int, an: int) -> bool: return n <= int(v["max_parties_drawn"]) and pp <= int(v["max_people"]) and an <= int(v["max_animals"])
	_pair("RL15", "body caps hold: %d parties, %d people, %d animals, %d riders" % [chosen.size(), ppl, anim, riders],
		under.call(chosen.size(), ppl, anim) and riders <= int(v["max_riders"]) and chosen.size() > 0, under.call(chosen_bad.size(), chosen_bad.size() * 3, chosen_bad.size() * 4))
	# ---- RL16 the pedlar's pack: bounded, and what was bought is gone
	var pack := RoadParties.pack_of(d, 11, 12345, {})
	var bought: Dictionary = {}
	if not pack.is_empty():
		bought[String(pack[0]["id"])] = int(pack[0]["stock"])
	var pack2 := RoadParties.pack_of(d, 11, 12345, bought)
	var gone_ok := true
	for it: Dictionary in pack2:
		gone_ok = gone_ok and (pack.is_empty() or String(it["id"]) != String(pack[0]["id"]))
	_gate("RL16", not pack.is_empty() and pack.size() <= int((d["goods"] as Dictionary)["per_pack"]) and gone_ok, "a pedlar's pack is bounded and what was bought out is gone",
		str(pack))
	# ---- RL17 cost: one road's parties worked out in well under a millisecond-scale budget
	var t0 := Time.get_ticks_usec()
	for i in 20:
		RoadParties.parties_on(d, _road("arterial", "valley_like", 250.0), _ctx(3.0 * 1440.0 + 700.0 + float(i), _peace()))
	var per := float(Time.get_ticks_usec() - t0) / 20.0
	_gate("RL17", per < 4000.0, "a 250 m road's parties cost %.0f us to work out (headless)" % per)
	# ---- RL19 what is remembered between two looks is what would be drawn anew: four days on two roads, minute by minute here and hours
	# apart there, with a war, a fled danger, another market day, a place shut and opened, and once an earlier hour again
	var apart := _walk(d, false)
	_pair("RL19", "remembered or drawn anew, the same parties, one by one (%d looks, %d parties)" % [apart[1], apart[2]],
		int(apart[0]) == 0 and int(apart[2]) > 500, int(_walk(d, true)[0]) == 0)
	# ---- RL20 his purse and his name are among the world's facts, and nobody on the road goes by them: another coin draws nobody anew
	var town := _road("arterial", "purse", 900.0)
	var at := _ctx(6.0 * 1440.0 + 600.0, _peace().merged({"money_cp": 120.0, "fame_raw": 3.0, "skill": 0.4}))
	var before := RoadParties.parties_on(d, town, at)
	var n_was := RoadParties.drawn_n
	at["facts"] = _peace().merged({"money_cp": 87.0, "fame_raw": 4.0, "skill": 0.5})
	var spent := RoadParties.parties_on(d, town, at)
	var n_spent := RoadParties.drawn_n - n_was
	at["facts"] = _peace().merged({"money_cp": 87.0, "war": 1.0}, true)
	RoadParties.parties_on(d, town, at)
	var n_war := RoadParties.drawn_n - n_was - n_spent
	_pair("RL20", "he pays for a loaf: the same %d parties, %d numbers drawn anew; when a war begins, %d" % [before.size(), n_spent, n_war],
		n_spent == 0 and before.size() > 0 and RealmRng.canonical_json(before) == RealmRng.canonical_json(spent), n_war == 0)
	# ---- RL18 every kind reads differently: each has its own pace, size, load or carriage, and every pose is known
	var sigs: Dictionary = {}
	var poses_ok := true
	var ks := RoadLifeMix.kinds(d)
	for id: String in ks.keys():
		var k: Dictionary = ks[id]
		for f: String in ["walk_pose", "night_pose"]:
			poses_ok = poses_ok and ResidentPoses.is_known(StringName(String(k.get(f, ""))))
		sigs["%s|%s|%s|%s|%s|%s" % [str(k.get("speed_mps")), str(k.get("people")), str(k.get("animals", {}).get("species", "")), str(k.get("prop", "")),
			str(k.get("walk_pose", "")), str(k.get("rides", false))]] = id
	var bad_k: Dictionary = ks.duplicate(true)
	(bad_k["pedlar"] as Dictionary)["walk_pose"] = "moonwalk"
	var bad_ok := true
	for id: String in bad_k.keys():
		bad_ok = bad_ok and ResidentPoses.is_known(StringName(String((bad_k[id] as Dictionary).get("walk_pose", ""))))
	_pair("RL18", "%d kinds, %d distinct looks (pace, size, animals, prop, carriage, mount); every pose known" % [ks.size(), sigs.size()],
		poses_ok and sigs.size() == ks.size(), bad_ok)
