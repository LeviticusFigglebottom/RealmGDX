extends SceneTree
## The ground under the 88 kinds of place (PlaceGround, data/world/place_ground.json; docs/slice/region/PLACES_GROUND.md):
##   every kind of the registry has its row, and a word the finder knows;
##   what the country lays (RegionDesign.places) stands on the ground its word promises, level where it is said to be level,
##   dry, off the roads, clear of towns, bridges, mouths, set pieces and of each other; the same for the same seed;
##   a kind whose ground is not there is not placed; and each check catches a planted fault.
## SEEDS=1,2,3 asks other countries.
##
## Run: godot --headless --path game --script res://world/region/tests/test_place_ground.gd

const D := preload("res://world/region/region_design.gd")
const Poi := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
const WORDS := ["level", "rise", "headland", "shore", "shallow", "bridge", "bank", "cliff", "roadside", "crossroads", "wood", "mire", "channel", "open"]

var _ok := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	_ok += 1 if good else 0
	_bad += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _design(sv: int, over := {}) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sv)
	var d := D.new()
	d.setup(bel, sv, D.make_plan(sv, [], 0, over), true)
	return d


func _run() -> void:
	_rows()
	var seeds: Array = Array(OS.get_environment("SEEDS").split(",", false)).map(func(x: String) -> int: return int(x)) if OS.get_environment("SEEDS") != "" else [1, 2, 3, 4]
	var kinds := {}
	var words := {}
	var faults: Array[String] = []
	var n := 0
	var first: RegionDesign = null
	var camps: Array = []
	for sv: int in seeds:
		for cl: String in ["", "frozen", "hot"]:
			var d := _design(sv, {} if cl == "" else {"world.climate": cl})
			if first == null:
				first = d
			var here := {}
			for row: Dictionary in d.places:
				var g: Dictionary = row.get("ground", {})
				if g.is_empty():
					continue
				n += 1
				here[String(row["poi"])] = true
				kinds[String(row["poi"])] = int(kinds.get(String(row["poi"]), 0)) + 1
				words[String(g["ground"])] = int(words.get(String(g["ground"]), 0)) + 1
				for f: String in faults_of(d, g):
					faults.append("seed %d %s: %s" % [sv, cl, f])
				if String(row["poi"]) == "nomad_camp":
					camps.append(row["grounds"])
					for f3: String in camp_faults(d, row["grounds"]):
						faults.append("seed %d %s: %s" % [sv, cl, f3])
			print("       seed %d %s: %d places of %d kinds in %.0f ms (planner tried %d); refused %s" % [sv, cl, d.places.size(), here.size(), float(d.place_why.get("ms", 0.0)), int(d.place_why.get("tried", 0)), d.place_why.get("why", {})])
	for f2: String in faults.slice(0, 30):
		print("         ", f2)
	_check(n > seeds.size() * 3 * 6 and faults.is_empty(), "%d places in %d countries stand on the ground their kind asks for: %d faults" % [n, seeds.size() * 3, faults.size()])
	var moving := camps.filter(func(c: Array) -> bool: return c.size() > 1)
	for c: Array in camps:
		print("       camp: ", c.map(func(g: Dictionary) -> String: return "%s %s, open %.1f m, water %.0f m" % [g.get("season", "alone"), g["pos"], g["open_m"], g["water_m"]]))
	_check(camps.is_empty() or moving.size() * 3 >= camps.size() * 2, "%d of %d nomad camps have a ground for summer and one for winter" % [moving.size(), camps.size()])
	if not moving.is_empty():
		var bad: Array = (moving[0] as Array).duplicate(true)
		bad[1]["pos"] = (bad[0]["pos"] as Vector2) + Vector2(80, 0)
		_check(camp_faults(first, bad).any(func(x: String) -> bool: return x.contains("too near")), "two seasons' grounds beside each other are caught")
	print("       words ", words)
	print("       kinds ", kinds.size(), " ", kinds)
	var never: Array = (PlaceGround.data()["kinds"] as Dictionary).keys().filter(func(k: String) -> bool: return not kinds.has(k))
	print("       not met in these countries: ", never)
	var again := _design(seeds[0])
	_check(var_to_bytes(again.places) == var_to_bytes(first.places) and RegionSites.digest(again) == RegionSites.digest(first), "the same seed lays the same places")
	_planted(first)
	print("SUMMARY %s" % ("%d/%d" % [_ok, _ok] if _bad == 0 else "%d FAILED" % _bad))
	quit(0 if _bad == 0 else 1)


func _rows() -> void:
	var data := PlaceGround.data()
	var odd: Array[String] = []
	for id: String in WildPlaces.registry_ids():
		var r := PlaceGround.row_of(id)
		if r.is_empty():
			odd.append(id + ": no row")
		elif not WORDS.has(String(r["ground"])):
			odd.append(id + ": unknown ground " + String(r["ground"]))
		elif maxf(float(r["half"][0]), float(r["half"][1])) > 24.0:
			odd.append(id + ": wider than a place may be")
	for k: String in data["kinds"]:
		if not k in WildPlaces.registry_ids():
			odd.append(k + ": not a kind of the registry")
	_check(odd.is_empty(), "all %d kinds of the registry have their ground named %s" % [WildPlaces.registry_ids().size(), odd])


## What is wrong with the grounds a camp moves between.
static func camp_faults(d: RegionDesign, gs: Array) -> Array[String]:
	var out: Array[String] = []
	var row := PlaceGround.row_of("nomad_camp")
	for i in gs.size():
		out.append_array(faults_of(d, gs[i]))
		if i > 0 and not (row["lands"] as Array).has(String(gs[i]["biome"])):
			out.append("%s lies in %s" % [gs[i]["id"], gs[i]["biome"]])
		for j in i:
			if (gs[i]["pos"] as Vector2).distance_to(gs[j]["pos"]) < float(row["apart_m"]):
				out.append("%s lies too near %s" % [gs[i]["id"], gs[j]["id"]])
	if gs.size() > 1 and (String(gs[0]["season"]) != "summer" or String(gs[-1]["season"]) != "winter" or float(gs[0]["open_m"]) < float(gs[-1]["open_m"])):
		out.append("the seasons of %s are not in their order" % gs[0]["id"])
	return out


## What is wrong with the ground of a laid place, in words.
static func faults_of(d: RegionDesign, g: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var id := String(g["id"])
	var word := String(g["ground"])
	var row := PlaceGround.row_of(String(g["kind"]))
	var c: Vector2 = g["pos"]
	var lh: Vector2 = g["half"]
	var yaw := float(g["yaw"])
	if word == "bridge":
		if d.deck_y_at(c.x, c.y) != float(g["y"]):
			out.append(id + " is on no bridge")
		return out
	if word == "channel":
		if not Poi.wet(d, c.x, c.y):
			out.append(id + " lies over no water")
		for sd: float in [-1.0, 1.0]:
			var bk := c + Poi.turn_yaw(yaw, Vector2(sd * (float(g["span_half"]) + 4.0), 0.0))
			if Poi.wet(d, bk.x, bk.y) or absf(d.sample_height(bk.x, bk.y) - float(g["y"])) > 0.3:
				out.append(id + " has no level bank")
		return out
	var lo := INF
	var hi := -INF
	var wet := 0
	var of := 0
	for i in 7:
		for j in 7:
			var p := c + Poi.turn_yaw(yaw, Vector2(lerpf(-lh.x, lh.x, i / 6.0), lerpf(-lh.y, lh.y, j / 6.0)))
			if word in ["bank", "cliff"] and lerpf(-1.0, 1.0, j / 6.0) < PlaceGround.PORCH_FROM:
				continue
			var h := d.sample_height(p.x, p.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			of += 1
			wet += 1 if Poi.wet(d, p.x, p.y) else 0
			if RegionSites._road_at(d, p.x, p.y).x < 0.0:
				out.append(id + " stands in a road")
				return out
	if word == "shallow":
		if wet == 0 or wet == of:
			out.append("%s: %d of %d under water" % [id, wet, of])
	elif wet > 0:
		out.append("%s is wet" % id)
	if bool(g["level"]) and (absf(lo - float(g["y"])) > 0.3 or absf(hi - float(g["y"])) > 0.3):
		out.append("%s is not level: %.2f to %.2f about %.2f" % [id, lo, hi, g["y"]])
	var f := Poi.turn_yaw(yaw, Vector2(0.0, 1.0))
	match word:
		"rise":
			var sum := 0.0
			for a in 16:
				var q := c + Vector2.from_angle(TAU * a / 16.0) * 48.0
				sum += d.design_height(q.x, q.y) / 16.0
			if float(g["y"]) - sum < float(row["over"]) - 2.0:
				out.append("%s stands only %.1f m over its land" % [id, float(g["y"]) - sum])
		"bank":
			var b := c - f * (lh.y + 6.0)
			if d.design_height(b.x, b.y) - float(g["y"]) < float(row["back"]) - 0.5:
				out.append("%s has no hill behind it" % id)
		"shore":
			var t := c + f * (lh.y + 6.0) * (-1.0 if String(row.get("faces", "")) == "land" else 1.0)
			if not Poi.wet(d, t.x, t.y):
				out.append("%s does not reach the water" % id)
		"headland":
			if (g["water_at"] as Vector2).distance_to(c) > 40.0 or float(g["y"]) - float(g["water_y"]) < 1.5:
				out.append("%s does not stand over the water" % id)
		"wood":
			if d.woods(c.x, c.y) < 0.2:
				out.append("%s stands in no wood" % id)
	for hm: Dictionary in d.hamlets:
		if (hm["pos"] as Vector2).distance_to(c) < float(hm["radius_m"]) + 40.0:
			out.append("%s stands in %s" % [id, hm["id"]])
	var mine: Rect2 = (g["keep_rects"] as Array)[0]
	for st: Dictionary in d.sites:
		for kr: Rect2 in st["keep_rects"]:
			if String(st["id"]) != id and kr.intersects(mine):
				out.append("%s stands on %s" % [id, st["id"]])
				break
	for row2: Dictionary in d.places:
		var o: Dictionary = row2.get("ground", {})
		if not o.is_empty() and String(o["id"]) != id and ((o["keep_rects"] as Array)[0] as Rect2).intersects(mine):
			out.append("%s stands on %s" % [id, o["id"]])
	return out


func _planted(d: RegionDesign) -> void:
	var lev: Dictionary = {}
	var any: Dictionary = {}
	for row: Dictionary in d.places:
		var g: Dictionary = row.get("ground", {})
		if not g.is_empty() and String(g["ground"]) != "bridge":
			any = g
			if bool(g["level"]):
				lev = g
	var f1 := lev.duplicate()
	f1["y"] = float(f1["y"]) + 1.0
	_check(faults_of(d, f1).any(func(x: String) -> bool: return x.contains("not level")), "a place a metre over its plot is caught")
	var f2 := any.duplicate()
	var poly: PackedVector2Array = d.road_splines[d.road_ids[0]]
	f2["pos"] = poly[poly.size() / 2]
	_check(not faults_of(d, f2).is_empty(), "a place in the road is caught")
	var pg := PlaceGround.new(d)
	var lakes := d.lakes
	d.lakes = []
	pg._shores = {"river": [], "lake": []}
	_check(pg.fit("lighthouse", Vector2(600, 600), 4000.0).is_empty(), "a lighthouse where there is no water is not placed")
	d.lakes = lakes
