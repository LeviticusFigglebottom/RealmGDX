extends SceneTree
## Cloud WE, for worldgen (the lead, 25 December): on every kilometre of the country's roads stands a roof. Ten countries laid by the game's own
## planner (no world), each place's body grown as the stand grows it, and its dry spots asked for (WeShelter.cover): no list of kinds.
## A point of a road has a roof when it lies in a town or when a place with a dry spot, one that asks him in, stands within `seen_m` of it (so
## far off he is told of it). Wherever he is on a road, along the road to such a point it is 500 m at the most: then no kilometre is without.
##   RK1  so it is in every country: asked of number 3 and later. Kept journeys do not move, so of an earlier one it is only measured
##   RK2  what is counted: places and roofs are found in every country, and a town is always one
##   RK3  planted: with every roof but the towns' taken away the bare stretches are seen; with one set on each of them none is left
## godot --headless --path game --script res://tests/we/test_we_roof_every_km.gd [-- seeds=1,5 rev=3]

const SEEDS := [1, 2, 3, 5, 7, 11, 15, 23, 31, 42]
const ASKED_FROM := 3                # RegionSwitch's number of the first country that must have it
const HALF_KM := 500.0

var checks := 0
var fails := 0
var _wp: WildPlaces = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _run() -> void:
	PoiBody.warm()
	ScenicStand.Forms.warm()
	_wp = WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var seeds: Array = SEEDS
	var rev := RegionSwitch.NEW_JOURNEYS
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seeds="):
			seeds = Array(s.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x))
		elif s.begins_with("rev="):
			rev = int(s.get_slice("=", 1))
	for sd: int in seeds:
		_country(sd, rev)
	print("RESULT test_we_roof_every_km: %d of %d passed (country number %d%s)" % [checks - fails, checks, rev, "" if rev >= ASKED_FROM else ", of which RK1 is not asked"])
	quit(0 if fails == 0 else 1)


func _country(sd: int, rev: int) -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}, "?", rev), true)
	var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
	var places: Array = ValleyPlaces._country_places(_wp, t, sd, []).filter(func(r: Dictionary) -> bool: return PoiBody.stands(r) and String(r["poi"]) not in (WeShelter.rules().get("not_asked_in", []) as Array))
	var dry: Array = []
	dry.resize(places.size())
	var grow := WorkerThreadPool.add_group_task(func(i: int) -> void: dry[i] = _roofed(places[i], sd, d), places.size(), 3)
	WorkerThreadPool.wait_for_group_task_completion(grow)
	var roofs := PackedVector2Array()
	var kinds := {}
	for i in places.size():
		if bool(dry[i]):
			var at: Vector3 = places[i]["pos"]
			roofs.append(Vector2(at.x, at.z))
			kinds[String(places[i]["poi"])] = int(kinds.get(String(places[i]["poi"]), 0)) + 1
	var n := WeRoadAhead.net_of(d, String(d.home_land) if d.home_land != "" else "temperate_meadow")      # land: ok, the net only names it
	var has := bare(n, roofs)
	print("  seed %d: %d places with a body, %d with a roof %s; %.1f km of road, %.1f km farther than half a kilometre from any roof, the worst %.0f m from one at %s" % [
		sd, places.size(), roofs.size(), kinds, float(has["all_m"]) / 1000.0, float(has["bare_m"]) / 1000.0, float(has["worst_m"]), (has["worst_at"] as Vector2).round()])
	if rev >= ASKED_FROM:
		_ok("RK1", (has["points"] as PackedInt32Array).is_empty(), "seed %d: no kilometre of road without a roof" % sd, "%d m bare" % int(has["bare_m"]))
	_ok("RK2", places.size() > 5 and not roofs.is_empty() and float(has["all_m"]) > 1000.0 and int(has["town_points"]) > 0, "seed %d: places, roofs, roads and towns were found" % sd, [places.size(), roofs.size(), int(has["town_points"])])
	var none := bare(n, PackedVector2Array())
	_ok("RK3", float(none["bare_m"]) > 0.0 and float(none["bare_m"]) >= float(has["bare_m"]), "(planted) seed %d: without the places' roofs bare road is seen" % sd, "%d m, %d with them" % [int(none["bare_m"]), int(has["bare_m"])])
	var more := roofs.duplicate()
	for _i in 200:
		var left := bare(n, more)
		if (left["points"] as PackedInt32Array).is_empty():
			break
		more.append(left["worst_at"])
	_ok("RK3", (bare(n, more)["points"] as PackedInt32Array).is_empty(), "(planted) seed %d: with a lean-to on the barest spots none is left" % sd, "%d more roofs" % (more.size() - roofs.size()))


## Can one walk into it and stand dry? As PoiBodyStand grows it, on level ground.
static func _roofed(r: Dictionary, sd: int, d: RegionDesign) -> bool:
	var more := {"cover": true}
	more.merge(PoiBody.told(PoiBody.planned(r)), true)
	var at: Vector3 = r["pos"]
	var spec := PoiBody.spec_of(String(r["poi"]), PoiBodyStand.seed_of(sd, String(r["id"])), d.biome_at(at.x, at.z), "hearthfolk", more)
	return not (PoiBody.make(spec, false)["cover"] as Array).is_empty()


## The road farther than HALF_KM, along the road, from any point with a roof: {points, bare_m, all_m, worst_m, worst_at, town_points}.
static func bare(n: WeRoadAhead.Net, roofs: PackedVector2Array) -> Dictionary:
	var seen_m := WeShelter.num("seen_m", 160.0)
	var far := PackedFloat32Array()
	far.resize(n.land.size())
	far.fill(INF)
	var line: Array[int] = []
	var town_points := 0
	for p in n.land.size():
		var at := n.star.get_point_position(p)
		var ok := n.town[p] >= 0
		town_points += 1 if ok else 0
		for q in roofs:
			ok = ok or at.distance_to(q) <= seen_m
		if ok:
			far[p] = 0.0
			line.append(p)
	var i := 0
	while i < line.size():                                 # the points lie a like way apart: few are looked at twice
		var p := line[i]
		i += 1
		for q: int in n.star.get_point_connections(p):
			var m := far[p] + n.star.get_point_position(p).distance_to(n.star.get_point_position(q))
			if m < far[q] - 0.01:
				far[q] = m
				line.append(q)
	var points := PackedInt32Array()
	var out := {"bare_m": 0.0, "all_m": 0.0, "worst_m": 0.0, "worst_at": Vector2.ZERO, "town_points": town_points}
	for p in n.land.size():
		var share := 0.0                                      # half of each way that meets in it
		for q: int in n.star.get_point_connections(p):
			share += n.star.get_point_position(p).distance_to(n.star.get_point_position(q)) * 0.5
		out["all_m"] += share
		if far[p] > HALF_KM:
			points.append(p)
			out["bare_m"] += share
		if far[p] > float(out["worst_m"]):
			out["worst_m"] = far[p]
			out["worst_at"] = n.star.get_point_position(p)
	out["points"] = points
	return out
