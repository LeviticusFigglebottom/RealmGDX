extends SceneTree
## Cloud U (lead, 24 Dec, WC4 and WC0): what is laid by a road keeps clear of every wild place's own ground, and the country's
## roads have places along them. On the real designs of many seeds (RegionDesign, no world), headless.
##   RC1  every kind of place there is (wild_places.json `places`), set by a road where a scene would stand: no scene is offered
##        within its reach (planted fault: the sites asked without the grounds stand on it)
##   RC2  the countries of U_ROAD_SEEDS (default 5,12,40; "1-40" for all forty): no scene's reach meets a place's
##        (planted fault: the same without the grounds: some do)
##   RC3  the same countries: at least 3 places along the roads of each, and no stretch longer than ROAD_EMPTY_M without one of any sort
##        near the road (planted fault: roads that end before their first gap, not gone along once more)
##   RC4  a scene that gives way takes nothing from the others: all sites clear of the grounds are the same with them and without
##
## Run: U_ROAD_SEEDS=1-40 godot --headless --path game --script res://tests/wayside/test_roadside_clear.gd

const M := preload("res://world/wayside/wayside_model.gd")
const MIN_ROAD_PLACES := 3
const ROAD_EMPTY_M := 1900.0
const NEAR_ROAD_M := 90.0

var checks := 0
var fails := 0


func _init() -> void:
	var pl := ValleyPlaces.new()
	_kinds(pl)
	_countries(pl)
	print("roadside_clear: %d/%d checks pass" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(tag: String, good: bool, what: String, detail := "") -> void:
	checks += 1
	if not good:
		fails += 1
	print("%s [%s] %s  (%s)" % ["PASS" if good else "FAIL", tag, what, detail])


static func _road(pts: PackedVector2Array) -> Dictionary:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	return {"pts": pts, "cum": cum, "s0": 0.0, "s1": cum[cum.size() - 1], "biome": "temperate_meadow"}


static func _sites(roads: Dictionary, towns: Array, grounds: Array) -> Array:
	return M.sites_for(M.doc(), roads.duplicate(true), [], Callable(), [], Vector2.ZERO, towns, grounds)


## The sites whose scene would be offered where a place is.
static func _on(sites: Array, grounds: Array) -> Array:
	return sites.filter(func(st: Dictionary) -> bool: return M.in_other_town(st["pos"], grounds))


func _kinds(pl: ValleyPlaces) -> void:
	var road := {"r": _road(PackedVector2Array([Vector2(300, 0), Vector2(900, 0)]))}
	var free := _sites(road, [], [])
	var spot: Vector2 = free[free.size() / 2]["pos"]
	var bad: Array = []
	var unseen: Array = []
	var ids: Array = pl.wp.places.keys()
	for poi: String in ids:
		var p := {"id": "t:" + poi, "poi": poi, "pos": Vector3(spot.x, 0, spot.y), "source": WildCountry.SOURCE}
		if PoiBody.has_body(poi):
			var hv := PoiBody.half_of(poi)
			p["radius"] = maxf(hv.x, hv.y)
		pl.plan_list = [p]
		var g := WaysideLife.grounds_of(pl)
		if not _on(_sites(road, [], g), g).is_empty() or (g[0] as Vector3).z <= WaysideLife.scene_reach_m() + 1.0:
			bad.append(poi)
		if _on(free, g).is_empty():
			unseen.append(poi)
	pl.plan_list = []
	_gate("RC1", ids.size() >= 88 and bad.is_empty() and unseen.is_empty(), "no scene of the road stands on the ground of any kind of place (planted fault: without the rule one does, for each kind)",
		"%d kinds, on it %s, fault not seen %s" % [ids.size(), str(bad), str(unseen)])


static func _seeds() -> Array:
	var s := OS.get_environment("U_ROAD_SEEDS")
	if s.contains("-"):
		return range(int(s.get_slice("-", 0)), int(s.get_slice("-", 1)) + 1)
	return Array((s if s != "" else "5,12,40").split(",")).map(func(x: String) -> int: return int(x))


## The longest way along any one road with no place near it, and which road.
static func _emptiest(roads: Dictionary, rows: Array, skip: Array) -> Array:
	var worst := [0.0, ""]
	for id: String in roads:
		var r: Dictionary = roads[id]
		var last := 0.0
		var s := 0.0
		while s <= float(r["s1"]):
			var p := M.road_xz(r, s)
			if M.in_other_town(p, skip) or rows.any(func(o: Dictionary) -> bool: return Vector2((o["pos"] as Vector3).x, (o["pos"] as Vector3).z).distance_to(p) < NEAR_ROAD_M):
				last = s
			if s - last > float(worst[0]):
				worst = [s - last, id]
			s += 20.0
	return worst


func _countries(pl: ValleyPlaces) -> void:
	var bad: Array = []
	var few: Array = []
	var changed: Array = []
	var fault_on := 0
	var fault_few := false
	var seeds := _seeds()
	for sd: int in seeds:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var d := RegionDesign.new()
		d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var rows := pl.wc.plan(sd, t)
		for p: Dictionary in rows:
			if PoiBody.has_body(String(p["poi"])):
				var hv := PoiBody.half_of(String(p["poi"]))
				p["radius"] = maxf(hv.x, hv.y)
		var roads := {}
		for rd: Dictionary in t.roads():
			roads[String(rd["id"])] = _road(rd["points"])
		var towns: Array = t.towns().map(func(tw: Dictionary) -> Vector3: return Vector3((tw["pos"] as Vector2).x, (tw["pos"] as Vector2).y, float(tw["radius"])))
		pl.plan_list = rows
		var g := WaysideLife.grounds_of(pl)
		var with := _sites(roads, towns, g)
		var without := _sites(roads, towns, [])
		for st: Dictionary in _on(with, g):
			bad.append("seed %d %s" % [sd, st["id"]])
		fault_on += _on(without, g).size()
		var at := {}
		for st: Dictionary in with:
			at[String(st["id"])] = st["pos"]
		for st: Dictionary in without:
			if not M.in_other_town(st["pos"], g) and at.get(String(st["id"]), Vector2.INF) != st["pos"]:
				changed.append("seed %d %s" % [sd, st["id"]])
		var by_road := rows.filter(func(r: Dictionary) -> bool: return String(r["how"]) == "road")
		var empty := _emptiest(roads, rows, towns)
		var thin := by_road.size() < MIN_ROAD_PLACES or float(empty[0]) > ROAD_EMPTY_M
		print("  seed %d: %.0f m of road, %d places by it of %d, longest stretch without one %.0f m (%s); %d sites, %d had to give way" % [sd,
			float(pl.wc.stats["roads_m"]), by_road.size(), rows.size(), float(empty[0]), str(empty[1]), with.size(), _on(without, g).size()])
		if thin:
			few.append("seed %d: %d, %.0f m" % [sd, by_road.size(), float(empty[0])])
		if sd == int(seeds[0]):                      # each road ends before its first gap does: only the second going along helps
			var by_road_now := func() -> int: return pl.wc.plan(sd, t).filter(func(r: Dictionary) -> bool: return String(r["how"]) == "road").size()
			var rules: Dictionary = pl.wc.rules
			pl.wc.rules = rules.duplicate()
			pl.wc.rules["road_first_m"] = 99999.0
			var helped: int = by_road_now.call()
			pl.wc.rules["road_least"] = 0
			fault_few = helped >= MIN_ROAD_PLACES and int(by_road_now.call()) == 0
			pl.wc.rules = rules
	_gate("RC2", bad.is_empty() and fault_on > 0, "in %d countries no scene by the road takes a place's key (planted fault: without the grounds some do)" % seeds.size(),
		"%s; without: %d" % [str(bad.slice(0, 6)), fault_on])
	_gate("RC3", few.is_empty() and fault_few, "every country has places along its roads (planted fault: roads that end before their first gap have none, unless they are gone along once more)", str(few))
	_gate("RC4", changed.is_empty(), "a scene that gives way changes no other", str(changed.slice(0, 6)))
