extends SceneTree
## Cloud U parts 2 and 3 (WM / WA): the wayside model and the animals' model, headless and pure. Life beside the road
## keeps its named mean (a scene every 60-120 m of road outside the town by day, no gap over max_gap_m), the hour and
## the season change who is there (fields worked by day in season, washing in the morning, camps lit at night), war
## empties the road (the people go; burned camps and abandoned fields stay), a fair fills it, the Chronicle names who
## is buried and who is hanged, and the same seed gives the same road. Animals: species by biome, hour and season, a
## sighting about every 200-400 m at knob 1, never under the floor, none at knob 0. Every check re-runs against a
## planted fault (a broken doc or broken facts) and must catch it. Plus the per-slot save round trip.
##
## Run: godot --headless --path game --script res://tests/wayside/test_wayside_model.gd

const M := preload("res://world/wayside/wayside_model.gd")
const A := preload("res://world/wayside/wayside_animals.gd")
const L := preload("res://world/wayside/wayside_log.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("WAYSIDE MODEL: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _fault(id: String, caught: bool, what: String, detail := "") -> void:
	_gate(id + "f", caught, "planted fault caught: " + what, detail)


# ------------------------------------------------------------------ a test valley: four roads out of a town

static func _line(a: Vector2, b: Vector2, n: int) -> Dictionary:
	var pts := PackedVector2Array()
	var cum := PackedFloat32Array()
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / float(n)))
	cum.resize(pts.size())
	for i in range(1, pts.size()):
		cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
	return {"pts": pts, "cum": cum, "s0": 10.0, "s1": cum[cum.size() - 1] - 4.0}


static func _roads() -> Dictionary:
	var r := {}
	r["east"] = _line(Vector2.ZERO, Vector2(600, 0), 30)
	r["east"]["biome"] = "temperate_meadow"
	r["north"] = _line(Vector2.ZERO, Vector2(0, -500), 25)
	r["north"]["biome"] = "birch_hills"
	r["west"] = _line(Vector2.ZERO, Vector2(-450, 40), 25)
	r["west"]["biome"] = "mixed_forest"
	r["south"] = _line(Vector2.ZERO, Vector2(30, 420), 20)
	r["south"]["biome"] = "deepwood"
	return r


static func _anchors() -> Array:
	return [
		{"id": "camp1", "catalogue_type": "roadside_campfire", "pos": Vector3(160, 0, 6)},
		{"id": "mile1", "catalogue_type": "milestone", "pos": Vector3(300, 0, -3)},
		{"id": "shrine", "catalogue_type": "wayside_shrine", "pos": Vector3(120, 0, -6)},
		{"id": "wood1", "catalogue_type": "woodcutters_camp", "pos": Vector3(-200, 0, 26)},
		{"id": "char1", "catalogue_type": "charcoal_clearing", "pos": Vector3(15, 0, 250)},
		{"id": "fold", "catalogue_type": "shepherd_fold", "pos": Vector3(8, 0, -260)},
		{"id": "field", "catalogue_type": "field_corner_scarecrow", "pos": Vector3(420, 0, 8)},
		{"id": "sign", "catalogue_type": "junction_signpost", "pos": Vector3(210, 0, 4)},
		{"id": "well", "catalogue_type": "roadside_well", "pos": Vector3(-120, 0, 14)},
		{"id": "gal", "catalogue_type": "gallows_crossroads", "pos": Vector3(520, 0, -8)},
	]


## A river crossing the east road at x = 250.
static func _water(x: float, _z: float) -> float:
	return absf(x - 250.0)


func _world(over := {}) -> Dictionary:
	var w := {"seed": 11, "day": 4, "hour": 11.0, "season": "summer", "war": 0.0, "fair": false, "knob": 1.0, "deaths": [], "condemned": [], "traces": []}
	w.merge(over, true)
	return w


func _valley(d: Dictionary) -> Dictionary:
	var roads := _roads()
	var sites := M.sites_for(d, roads, _anchors(), _water, [Vector2(210, 0)], Vector2.ZERO)
	return {"roads": roads, "sites": sites}


## A town of the country the road runs through: none of its square is a road scene's; without its place the same check fails.
func _other_town_ok(d: Dictionary) -> Array:
	var rid: String = _roads().keys()[0]
	var r: Dictionary = _roads()[rid]
	var mid := M.road_xz(r, (float(r.get("s0", 0.0)) + float(r["s1"])) * 0.5)
	var other := Vector3(mid.x, mid.y, 60.0)
	var inside := func(sites: Array) -> int: return sites.filter(func(st: Dictionary) -> bool: return (st["pos"] as Vector2).distance_to(mid) < 52.0).size()
	return [inside.call(M.sites_for(d, _roads(), _anchors(), _water, [], Vector2.ZERO, [other])), inside.call(M.sites_for(d, _roads(), _anchors(), _water, [], Vector2.ZERO))]


func _people_of(res: Dictionary, kind := "") -> int:
	var n := 0
	for sc: Dictionary in res["scenes"]:
		if kind == "" or String(sc["kind"]) == kind:
			n += int(sc["people"])
	return n


func _count(res: Dictionary, kind: String, tk := "") -> int:
	var n := 0
	for sc: Dictionary in res["scenes"]:
		if String(sc["kind"]) == kind and (tk == "" or String(sc["trace_kind"]) == tk):
			n += 1
	return n


## The named mean and the bounds (the check the planted faults must fail).
static func _mean_ok(d: Dictionary, dens: Dictionary) -> bool:
	var dd := M.dens(d)
	return float(dens["mean_gap_m"]) >= 60.0 and float(dens["mean_gap_m"]) <= 120.0 and float(dens["max_gap_m"]) <= float(dd.get("max_gap_m", 160.0))


static func _bounds_ok(d: Dictionary, res: Dictionary) -> bool:
	var dd := M.dens(d)
	var sc: Array = res["scenes"]
	for a: Dictionary in sc:
		var n := 0
		for b: Dictionary in sc:
			if a != b and (a["pos"] as Vector2).distance_to(b["pos"]) < float(dd["min_gap_m"]) - 0.01:
				return false
			if String(a["road"]) == String(b["road"]) and absf(float(a["s"]) - float(b["s"])) < 50.0:
				n += 1
		if n > int(dd["cap_per_100m"]):
			return false
	for a: Dictionary in sc:                                      # as many as are drawn at once, round whichever scene he stands at
		var people := 0
		for b: Dictionary in sc:
			if (a["pos"] as Vector2).distance_to(b["pos"]) < float(dd["people_within_m"]) * 0.5:
				people += int(b["people"])
		if people > int(dd["people_cap"]):
			return false
	return true


## A whole country's roads: how many scenes that people belong to have nobody at them.
func _empty_in_country(d: Dictionary) -> Vector2i:
	var roads := {}
	for q in 24:
		roads["far%d" % q] = _line(Vector2(400.0, 300.0 * float(q) - 3600.0), Vector2(1300.0, 300.0 * float(q) - 3600.0), 40)
		roads["far%d" % q]["biome"] = "temperate_meadow"
	var res := M.scenes(d, M.sites_for(d, roads, [], _water, [], Vector2.ZERO), roads, _world())
	var of := 0
	var none := 0
	for sc: Dictionary in res["scenes"]:
		if String(sc["kind"]) != "trace":
			of += 1
			none += 1 if int(sc["people"]) == 0 else 0
	return Vector2i(none, of)


func _run() -> void:
	var d := M.doc()
	_gate("WM0", not d.is_empty() and (d.get("kinds", {}) as Dictionary).size() >= 14, "the wayside table loads with at least fourteen kinds",
		str((d.get("kinds", {}) as Dictionary).size()))
	var v := _valley(d)
	_sites(d, v)
	var ot := _other_town_ok(d)
	_gate("WM1b", int(ot[0]) == 0, "no scene stands in another town the road runs through", "%d inside its 60 m" % int(ot[0]))
	_fault("WM1b", int(ot[1]) > 0, "the town not told of: %d stand in its square" % int(ot[1]))
	_mean(d, v)
	_hours(d, v)
	_seasons(d, v)
	_war(d, v)
	_fair(d, v)
	_chronicle(d, v)
	_determinism(d, v)
	_bounds(d, v)
	_traces(d)
	_fit(d)
	_animals(d)
	_save()


func _sites(d: Dictionary, v: Dictionary) -> void:
	var sites: Array = v["sites"]
	var in_town := 0
	var vig := 0
	var water := 0
	for st: Dictionary in sites:
		if (st["pos"] as Vector2).length() < float(M.dens(d)["town_clear_m"]):
			in_town += 1
		if String(st["vtype"]) != "":
			vig += 1
		if bool(st["near_water"]):
			water += 1
	_gate("WM1", sites.size() >= 30 and vig == _anchors().size() and in_town == 0 and water >= 1,
		"sites: every vignette plus open sites along the roads, none in town, a ford found", "%d sites, %d vignettes, %d by water" % [sites.size(), vig, water])


func _mean(d: Dictionary, v: Dictionary) -> void:
	var res := M.scenes(d, v["sites"], v["roads"], _world())
	var dens := M.density(res, v["roads"])
	_gate("WM2", _mean_ok(d, dens), "by day in peace a scene every 60-120 m of road, no gap over max_gap_m",
		"mean %.0f m, max gap %.0f m, %d scenes, %d people over %.0f m" % [dens["mean_gap_m"], dens["max_gap_m"], dens["scenes"], dens["people"], dens["open_len"]])
	# Planted fault: the regulator's target off and its gap fill off (a mean of 10 km).
	var bad := d.duplicate(true)
	bad["density"]["mean_gap_m"] = 10000.0
	bad["density"]["max_gap_m"] = 100000.0
	var dens_bad := M.density(M.scenes(bad, v["sites"], v["roads"], _world()), v["roads"])
	_fault("WM2", not _mean_ok(d, dens_bad), "no regulator: the road goes empty", "mean %.0f m" % dens_bad["mean_gap_m"])


func _hours(d: Dictionary, v: Dictionary) -> void:
	var day := M.scenes(d, v["sites"], v["roads"], _world({"hour": 11.0}))
	var night := M.scenes(d, v["sites"], v["roads"], _world({"hour": 23.0}))
	var morning := M.scenes(d, v["sites"], v["roads"], _world({"hour": 7.0}))
	var fires := 0
	for sc: Dictionary in night["scenes"]:
		if bool(sc["fire"]):
			fires += 1
	_gate("WM3", _count(day, "field_work") >= 1 and _count(night, "field_work") == 0 and _people_of(night) < _people_of(day) and fires >= 1,
		"fields worked by day and not at night; fewer people at night; camps lit at night",
		"fields %d/%d, people %d/%d, fires %d" % [_count(day, "field_work"), _count(night, "field_work"), _people_of(day), _people_of(night), fires])
	_gate("WM4", _count(morning, "washing") + _count(morning, "well_draw") >= 1 and _count(night, "washing") == 0,
		"washing and drawing water in the morning, not at night", "morning %d, night %d" % [_count(morning, "washing") + _count(morning, "well_draw"), _count(night, "washing")])
	var bad := d.duplicate(true)
	bad["kinds"]["field_work"]["hours"] = "all"
	var night_bad := M.scenes(bad, v["sites"], v["roads"], _world({"hour": 23.0}))
	_fault("WM3", _count(night_bad, "field_work") > 0, "fields worked all night when the hours are lost", str(_count(night_bad, "field_work")))


func _seasons(d: Dictionary, v: Dictionary) -> void:
	var wi := M.scenes(d, v["sites"], v["roads"], _world({"season": "winter"}))
	var sp := M.scenes(d, v["sites"], v["roads"], _world({"season": "spring"}))
	var su := M.scenes(d, v["sites"], v["roads"], _world({"season": "summer"}))
	var poses := {}
	for sc: Dictionary in sp["scenes"] + su["scenes"]:
		if String(sc["kind"]) == "field_work":
			for c: Dictionary in sc["cast"]:
				poses[String(c["pose"])] = true
	_gate("WM5", _count(wi, "field_work") == 0 and _count(wi, "children") == 0 and _count(su, "field_work") >= 1 and poses.has("hoe") and poses.has("mow"),
		"no field work or children in winter; spring hoeing, summer mowing", str(poses.keys()))
	var wd := M.density(wi, v["roads"])
	_gate("WM6", float(wd["max_gap_m"]) <= float(M.dens(d)["max_gap_m"]), "a winter road is quiet but never empty (gap filled)", "max gap %.0f" % wd["max_gap_m"])


func _war(d: Dictionary, v: Dictionary) -> void:
	var peace := M.scenes(d, v["sites"], v["roads"], _world())
	var war := M.scenes(d, v["sites"], v["roads"], _world({"war": 1.0}))
	var marks := _count(war, "trace", "burned_camp") + _count(war, "trace", "abandoned_field")
	var ok := _people_of(war) < int(0.6 * _people_of(peace)) and marks >= 1
	_gate("WM7", ok, "war empties the road: fewer than 60% of the people, burned camps and abandoned fields",
		"people %d -> %d, war marks %d" % [_people_of(peace), _people_of(war), marks])
	var bad := d.duplicate(true)
	bad["density"]["war_people_mult"] = 1.0
	var war_bad := M.scenes(bad, v["sites"], v["roads"], _world({"war": 1.0}))
	_fault("WM7", not (_people_of(war_bad) < int(0.6 * _people_of(peace))), "war that keeps everyone on the road", str(_people_of(war_bad)))


func _fair(d: Dictionary, v: Dictionary) -> void:
	var plain := M.scenes(d, v["sites"], v["roads"], _world())
	var fair := M.scenes(d, v["sites"], v["roads"], _world({"fair": true}))
	var fs: Dictionary = {}
	for sc: Dictionary in fair["scenes"]:
		if String(sc["kind"]) == "fair":
			fs = sc
	_gate("WM8", not fs.is_empty() and int(fs["people"]) >= 7 and (fair["scenes"] as Array).size() > (plain["scenes"] as Array).size() and _people_of(fair) > _people_of(plain),
		"a fair fills the road: a fair at the crossroads, more scenes and more people", "scenes %d -> %d, people %d -> %d, fair site %s" % [
			(plain["scenes"] as Array).size(), (fair["scenes"] as Array).size(), _people_of(plain), _people_of(fair), String(fs.get("site", ""))])
	var war_fair := M.scenes(d, v["sites"], v["roads"], _world({"fair": true, "war": 1.0}))
	_gate("WM9", _count(war_fair, "fair") == 0, "no fair while the realm is at war")


func _chronicle(d: Dictionary, v: Dictionary) -> void:
	var w := _world({"deaths": [{"name": "Aldo Venn", "how": "who died this week"}], "condemned": [{"name": "Wat Longknife", "crime": "taken on the roads"}]})
	var res := M.scenes(d, v["sites"], v["roads"], w)
	var fun: Dictionary = {}
	var hang: Dictionary = {}
	for sc: Dictionary in res["scenes"]:
		if String(sc["kind"]) == "funeral":
			fun = sc
		if String(sc["kind"]) == "hanging":
			hang = sc
	var body := M.fill(d, String(d["kinds"]["funeral"]["body_day"]), fun.get("vars", {}))
	_gate("WM10", not fun.is_empty() and body.contains("Aldo Venn") and not hang.is_empty() and String(hang["vtype"]) == "gallows_crossroads",
		"a funeral tells whose (the Chronicle's dead); a hanging at the gallows names the condemned", body)
	var none := M.scenes(d, v["sites"], v["roads"], _world())
	_fault("WM10", _count(none, "funeral") == 0 and _count(none, "hanging") == 0, "no funeral and no hanging without a death or a condemned")


func _determinism(d: Dictionary, v: Dictionary) -> void:
	var a := M.scenes(d, v["sites"], v["roads"], _world())
	var b := M.scenes(d, v["sites"], v["roads"], _world())
	var c := M.scenes(d, v["sites"], v["roads"], _world({"day": 5}))
	var ka := _key(a)
	_gate("WM11", ka == _key(b) and ka != _key(c), "the same seed and hour give the same road; another day another", ka.md5_text().substr(0, 8))


static func _key(res: Dictionary) -> String:
	var parts: PackedStringArray = []
	for sc: Dictionary in res["scenes"]:
		parts.append("%s/%d" % [String(sc["id"]), int(sc["people"])])
	return ",".join(parts)


func _bounds(d: Dictionary, v: Dictionary) -> void:
	var hi := M.scenes(d, v["sites"], v["roads"], _world({"knob": 3.0, "fair": true}))
	var zero := M.scenes(d, v["sites"], v["roads"], _world({"knob": 0.0}))
	var mid := M.scenes(d, v["sites"], v["roads"], _world({"knob": 3.0}))
	_gate("WM12", _bounds_ok(d, hi) and (zero["scenes"] as Array).is_empty() and (mid["scenes"] as Array).size() > (M.scenes(d, v["sites"], v["roads"], _world())["scenes"] as Array).size(),
		"knob 3 denser but spaced, capped per 100 m and in people; knob 0 none", "%d scenes at 3" % (mid["scenes"] as Array).size())
	var bad := d.duplicate(true)
	bad["density"]["min_gap_m"] = 0.0
	bad["density"]["cap_per_100m"] = 99
	bad["density"]["people_cap"] = 999
	var hi_bad := M.scenes(bad, v["sites"], v["roads"], _world({"knob": 3.0, "fair": true}))
	_fault("WM12", not _bounds_ok(d, hi_bad), "no spacing, no cap: a crowd every few metres")
	_gate("WM13", M.clamp_knob(d, 9.0) == 3.0 and M.clamp_knob(d, -2.0) == 0.0 and M.clamp_knob(d, NAN) == 1.0, "the knob is clamped 0..3 (NaN = 1)")


	var far := _empty_in_country(d)
	_gate("WM16", far.y > 60 and far.x == 0, "in a whole country nobody's camp stands empty", "%d of %d" % [far.x, far.y])
	var all_in_one := d.duplicate(true)
	all_in_one["density"]["people_within_m"] = 1.0e9
	_fault("WM16", _empty_in_country(all_in_one).x > 30, "one number of people for all the country's roads", str(_empty_in_country(all_in_one)))


## Work stands where its work is: hands in the field and not in a meadow, a fold on open land.
func _fit(d: Dictionary) -> void:
	var field := {"pos": Vector2(250, 30), "dir": Vector2(1, 0), "half": Vector2(20, 60)}      # beside the east road
	var all := M.sites_for(d, _roads(), _anchors(), _water, [], Vector2.ZERO)
	var sites := all.duplicate(true)
	M.fit_to_land(sites, [field], func(_x: float, z: float) -> bool: return z < -200.0)
	var out_of_field: Array = []
	var held := 0
	var fold := 0
	for i in sites.size():
		var st: Dictionary = sites[i]
		var p: Vector2 = st["pos"]
		if p != all[i]["pos"] or st["id"] != all[i]["id"]:
			out_of_field.append(["moved", st["id"]])
		if (st["kinds"] as Array).has("field_work"):
			held += 1
			var at: Vector2 = M._scene(d, st, "field_work", 11, 0, "summer", false, 0.0, {})["pos"]
			if absf(at.x - 250.0) > 57.01 or absf(at.y - 30.0) > 17.01 or at.distance_to(p) > M.FIELD_M:
				out_of_field.append(st["id"])
		if (st["kinds"] as Array).has("shepherd") and String(st["vtype"]) == "" and p.y < -200.0:
			fold += 1
	var before := all.filter(func(st: Dictionary) -> bool: return (st["kinds"] as Array).has("field_work")).size()
	_gate("WM17", out_of_field.is_empty() and held >= 1 and held < before and fold == 0, "field work only in a field, no fold in a wood, no site moved", "%d of %d sites keep it %s" % [held, before, out_of_field])
	_fault("WM17", not M.field_spot(Vector2(-200, 20), [field]).is_finite(), "a meadow far from any field")


func _traces(d: Dictionary) -> void:
	var home := {"id": 7, "x": 1000, "z": 1000}
	var events := [
		{"event_id": 1, "year": 30, "kind_token": "Battle", "x": 1200, "z": 900, "place": 3, "text": "The Red Banner broke the levy. Many died."},
		{"event_id": 2, "year": 31, "kind_token": "Sacked", "x": 9000000, "z": 9000000, "place": 99},
		{"event_id": 3, "year": 32, "kind_token": "Married", "x": 1000, "z": 1000, "place": 7},
		{"event_id": 4, "year": 33, "kind_token": "Famine", "x": 1000, "z": 1000, "place": 7},
		{"event_id": 5, "year": 1, "kind_token": "Plague", "x": 1000, "z": 1000, "place": 7},
	]
	var sites := [{"id": 40, "kind": "battlefield", "x": 1100, "z": 1100, "year": 25, "near": 7, "story": "the battle of the ford"}]
	var t := M.traces_from(d, events, sites, home, 50)
	var kinds := []
	for x: Dictionary in t:
		kinds.append(String(x["kind"]))
	_gate("WM14", kinds == ["famine", "battle", "battle"] and String(t[1]["what"]) == "The Red Banner broke the levy",
		"traces from history near the town: newest first, only kinds with words, far and old ones left out", str(kinds))


# ------------------------------------------------------------------ animals

func _animals(d: Dictionary) -> void:
	var w_noon := A.weights(d, "temperate_meadow", 12.0, "summer")
	var w_night := A.weights(d, "temperate_meadow", 23.0, "summer")
	var w_dawn := A.weights(d, "temperate_meadow", 6.0, "summer")
	_gate("WA1", float(w_night.get("fox", 0)) > float(w_noon.get("fox", 0)) and float(w_dawn.get("deer", 0)) > 2.0 * float(w_noon.get("deer", 0)) and not w_night.has("songbird"),
		"by hour: foxes by night, deer at dawn, no songbirds in the dark", "fox %.2f/%.2f deer %.2f/%.2f" % [w_night.get("fox", 0), w_noon.get("fox", 0), w_dawn.get("deer", 0), w_noon.get("deer", 0)])
	var sp := A.weights(d, "temperate_meadow", 12.0, "spring")
	var su := A.weights(d, "temperate_meadow", 12.0, "summer")
	var winter_deer := A.draw({"animals": {"species": {"deer": d["animals"]["species"]["deer"]}}}, "mixed_forest", 6.0, "winter", 11, 0, 1)
	var summer_deer := A.draw({"animals": {"species": {"deer": d["animals"]["species"]["deer"]}}}, "mixed_forest", 6.0, "summer", 11, 0, 1)
	_gate("WA2", float(sp["songbird"]) > 2.0 * float(su["songbird"]) and int(winter_deer["count"]) == int(summer_deer["count"]) + 2 and String(winter_deer["line"]).contains("winter"),
		"by season: migrating birds in spring, winter herds larger and nearer the road", "birds %.2f/%.2f, deer %d/%d" % [sp["songbird"], su["songbird"], winter_deer["count"], summer_deer["count"]])
	var meadow := A.weights(d, "temperate_meadow", 18.0, "autumn")
	var deep := A.weights(d, "deepwood", 18.0, "autumn")
	_gate("WA3", float(meadow["rabbit"]) > float(deep["rabbit"]) and float(deep["boar"]) > float(meadow["boar"]), "by biome: rabbits on the meadow, boar in the deepwood")
	var m1 := _walk(d, 1.0, 20000.0)
	var m3 := _walk(d, 3.0, 20000.0)
	var m0 := _walk(d, 0.0, 5000.0)
	var floor_m := float(d["animals"]["floor_m"])
	_gate("WA4", float(m1["mean"]) >= 200.0 and float(m1["mean"]) <= 400.0 and float(m1["min_gap"]) >= floor_m,
		"a sighting every 200-400 m at knob 1, never under the floor", "mean %.0f m, min gap %.0f m, %d sightings over 20 km" % [m1["mean"], m1["min_gap"], m1["n"]])
	_gate("WA5", int(m0["n"]) == 0 and float(m3["mean"]) < float(m1["mean"]) and float(m3["min_gap"]) >= floor_m, "knob 0 none; knob 3 denser, still over the floor",
		"knob 3 mean %.0f m" % m3["mean"])
	var bad := d.duplicate(true)
	bad["animals"]["floor_m"] = 0.0
	bad["animals"]["quiet_m"] = 0.0
	var mb := _walk(bad, 3.0, 20000.0)
	_fault("WA5", float(mb["min_gap"]) < floor_m, "no floor: animals on every check", "min gap %.0f m" % mb["min_gap"])
	var again := _walk(d, 1.0, 20000.0)
	_gate("WA6", String(again["key"]) == String(m1["key"]), "the same seed walks past the same animals")
	var act_w := A.activity(d, "mixed_forest", 12.0, "winter")
	var act_s := A.activity(d, "mixed_forest", 12.0, "summer")
	_gate("WA7", act_w > act_s and A.activity(d, "temperate_meadow", 3.0, "winter") >= 0.4, "winter herds come nearer the roads (more sightings); activity within its band",
		"%.2f / %.2f" % [act_w, act_s])


## Walks `metres` at a dawn-to-dusk mix of hours with one check every check_m; returns {mean, min_gap, n, key}.
func _walk(d: Dictionary, knob: float, metres: float) -> Dictionary:
	var a: Dictionary = d["animals"]
	var cm := float(a["check_m"])
	var view := {"walked_m": 0.0, "last_m": -1.0e9, "checks": 0}
	var last := -1.0
	var gaps: Array = []
	var keys: PackedStringArray = []
	var seq := 1
	var walked := 0.0
	while walked < metres:
		walked += cm
		view["walked_m"] = walked
		var hour := fmod(6.0 + walked / 1000.0, 24.0)
		var act := A.activity(d, "temperate_meadow", hour, "summer")
		var du := A.due(d, view, knob, act, 11, 0)
		view["checks"] = int(view["checks"]) + 1
		if bool(du["due"]):
			var dr := A.draw(d, "temperate_meadow", hour, "summer", 11, 0, seq)
			seq += 1
			view["last_m"] = walked
			if last >= 0.0:
				gaps.append(walked - last)
			last = walked
			keys.append(String(dr.get("species", "")))
	var mean := INF
	var mn := INF
	if not gaps.is_empty():
		var t := 0.0
		for g: Variant in gaps:
			t += float(g)
			mn = minf(mn, float(g))
		mean = t / float(gaps.size())
	return {"mean": mean, "min_gap": mn, "n": keys.size(), "key": ",".join(keys)}


# ------------------------------------------------------------------ saves

func _save() -> void:
	var lg := L.new()
	var st := lg.slot(1)
	lg.mark_used(1, "rest|v:camp1", 4)
	lg.add(1, "sightings", {"species": "deer", "count": 3, "day": 4, "hour": 6.5, "road": "east"})
	st["walked_m"] = 1234.5
	st["checks"] = 61
	var dd := JSON.parse_string(JSON.stringify(lg.to_dict(1))) as Dictionary
	var lg2 := L.new()
	var r := lg2.from_dict(1, dd)
	_gate("WM15", bool(r["ok"]) and lg2.used_today(1, "rest|v:camp1", 4) and not lg2.used_today(1, "rest|v:camp1", 5) and int(lg2.slot(1)["checks"]) == 61
		and absf(float(lg2.slot(1)["walked_m"]) - 1234.5) < 0.01 and int((lg2.slot(1)["sightings"] as Array)[0]["count"]) == 3 and lg2.to_dict(0).is_empty(),
		"the per-slot wayside log saves and loads (and slot 0 stays empty)")
	var bad := dd.duplicate(true)
	bad["schema_version"] = 99
	_fault("WM15", not bool(lg2.from_dict(1, bad)["ok"]) and not bool(lg2.from_dict(1, {"schema_version": 1, "used": [], "log": [], "sightings": []})["ok"]),
		"a corrupt saved section is refused")
