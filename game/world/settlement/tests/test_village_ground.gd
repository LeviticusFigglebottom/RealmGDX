extends SceneTree
## The ground of a village of quarters (Quarter.lanes, on_green; RegionPageField._trodden; RegionBiomeLook.tilled), on a journey's own country:
## its lanes are lanes and not highways, on the ground as laid; its green has things on it and none stands in a way; its fields are its own
## land's. Each row is shown a planted fault and has to see it.
##   godot --headless --path game --script res://world/settlement/tests/test_village_ground.gd [-- seed=6]

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	var sd := 6
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.trim_prefix("seed="))
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = [0, 0, 1]
	OS.set_environment("REALM_REGION", "1")
	var d: RegionDesign = JourneyCountry.lay(sd, "old_empire")
	var rec := {}
	for r: Dictionary in d.settlement_recs:
		if rec.is_empty() and (r["quarters"] as Array).any(func(q: Dictionary) -> bool: return bool(q.get("core", false))):
			rec = r
	_ok(not rec.is_empty(), "seed %d has a village" % sd)
	if not rec.is_empty():
		_lanes(rec, d, sd)
		_green(rec)
		_land(rec, d)
		_ways_out(d, sd)
		_trees(rec, d)
	print("VILLAGE_GROUND: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


## How much of what lies just outside the lanes' edges is trodden earth: [0..1, points looked at]. Where another lane has its say it is not looked at.
func _too_broad(lanes: Array, d: RegionDesign, sd: int, laid: bool) -> Array:
	var pages := {}
	var bare := 0
	var n := 0
	for ln: Dictionary in lanes:
		var pts: PackedVector2Array = ln["points"]
		for i in range(1, pts.size() - 1):
			if not bool(ln["ruts"]) or float(ln["warm"][i]) < 1.0:
				continue
			var t := (pts[i + 1] - pts[i - 1]).normalized()
			for sg: float in [1.0, -1.0]:
				var p := pts[i] + Vector2(-t.y, t.x) * sg * (float(ln["half"][i]) + 0.75)
				if lanes.any(func(o: Dictionary) -> bool: return o != ln and SettlementPlanner.poly_dist(p, o["points"]) < float(o["reach"]) + 0.3):
					continue
				var pg := RegionGrid.page_at(p.x, p.y)
				if not pages.has(pg):
					var f := RegionPageField.new()
					f.setup_page(d, pg, sd)
					if not laid:
						f.lanes = []
					f.build_page()
					pages[pg] = f
				var fl: RegionPageField = pages[pg]
				n += 1
				if RegionPageField.EARTHEN.has(fl.cell_m(int(floor((p.x - fl.x0) * RegionPageField.INV_CELL)), int(floor((p.y - fl.z0) * RegionPageField.INV_CELL))) >> 2):
					bare += 1
	return [float(bare) / maxf(n, 1.0), n]


func _lanes(rec: Dictionary, d: RegionDesign, sd: int) -> void:
	var lanes: Array = rec["quarters"][0]["lanes"]
	var most := 0.0
	for ln: Dictionary in lanes:
		for i in (ln["half"] as PackedFloat32Array).size():
			if float(ln["warm"][i]) >= 1.0:
				most = maxf(most, float(ln["half"][i]) * 2.0)
	_ok(most > 0.0 and most <= 5.0, "no lane in the village is broader than 5 m: %.1f m" % most)
	var now := _too_broad(lanes, d, sd, true)
	var before := _too_broad(lanes, d, sd, false)
	_ok(now[1] >= 20 and now[0] < 0.1, "outside its lanes' edges the ground is turf: %.0f %% earth at %d points" % [now[0] * 100.0, now[1]])
	_ok(before[0] >= 0.1, "planted: roads left as broad as the country's are seen: %.0f %% earth" % (before[0] * 100.0))


## Things of the green that stand on a trodden line or a street.
func _in_the_way(rec: Dictionary) -> Array:
	var out: Array = []
	for pc: Dictionary in rec["centre_pieces"]:
		if String(pc["by"]) != "worn":
			continue
		var h := SettlementCity._square_half(String(pc["type"]), 0)
		var dir: Vector2 = pc["dir"]
		var x := Vector2(dir.y, -dir.x)
		for ln: Dictionary in rec["quarters"][0]["lanes"]:
			var pts: PackedVector2Array = ln["points"]
			for i in range(1, pts.size()):
				var a := pts[i - 1] - (pc["pos"] as Vector2)
				var b := pts[i] - (pc["pos"] as Vector2)
				if SettlementCity.rect_seg_dist(Rect2(-h, h * 2.0), Vector2(a.dot(x), a.dot(dir)), Vector2(b.dot(x), b.dot(dir))) < float(ln["half"][i]):
					out.append(String(pc["type"]))
					break
	return out


func _green(rec: Dictionary) -> void:
	var on := (rec["centre_pieces"] as Array).filter(func(p: Dictionary) -> bool: return String(p["by"]) == "worn")
	_ok(on.size() >= 2, "its green has %d things by its trodden lines: %s" % [on.size(), on.map(func(p: Dictionary) -> String: return p["type"])])
	_ok(_in_the_way(rec).is_empty(), "none of them stands in a way %s" % [_in_the_way(rec)])
	if on.is_empty():
		return
	var r: Dictionary = rec.duplicate(true)
	for ln: Dictionary in r["quarters"][0]["lanes"]:
		if not bool(ln["ruts"]) and (ln["points"] as PackedVector2Array).size() > 8:
			for pc: Dictionary in r["centre_pieces"]:
				if String(pc["by"]) == "worn":
					pc["pos"] = ln["points"][4]
			break
	_ok(not _in_the_way(r).is_empty(), "planted: a thing put on a trodden line is seen")


## The trees of its dressing that stand on a lane.
func _on_lanes(rec: Dictionary, sites: Array) -> Array:
	var out: Array = []
	for st: Dictionary in sites:
		for t: Array in st["dress"]["trees"]:
			if SettlementDress.on_lane(rec, Vector2(t[0], t[1]), 0.5):
				out.append(t)
	return out


func _trees(rec: Dictionary, d: RegionDesign) -> void:
	var sites := d.sites.filter(func(s: Dictionary) -> bool: return String(s.get("settlement", "")) == String(rec["id"]) and s.has("dress"))
	var n: int = sites.reduce(func(a: int, s: Dictionary) -> int: return a + (s["dress"]["trees"] as Array).size(), 0)
	_ok(n > 0 and _on_lanes(rec, sites).is_empty(), "none of its %d trees stands on a lane %s" % [n, _on_lanes(rec, sites)])
	var bare: Dictionary = (sites[0] as Dictionary).duplicate(true)
	var on: Vector2 = rec["quarters"][0]["lanes"][0]["points"][3]
	(bare["dress"]["trees"] as Array).append([on.x, on.y, "pine_a", 0])
	_ok(not _on_lanes(rec, [bare]).is_empty(), "planted: a tree on a lane is seen")


## A country that does not know what is tilled.
class Blind extends WildCountry.RegionTerrain:
	func tilled() -> Array:
		return []


## The trodden ways to the places of the wild (PlaceSigns) that run through a village, a hamlet or its fields.
func _through(t: WildCountry.CountryTerrain, list: Array, grounds: Array) -> Array:
	var out: Array = []
	for r: Dictionary in list:
		if PlaceSigns._has_way(r):
			for p in PlaceSigns.way_of(t, t.roads(), r["pos"], PlaceSigns.salt_of(String(r["id"]))):
				if grounds.any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, g)):
					out.append(String(r["id"]))
					break
	return out


func _ways_out(d: RegionDesign, sd: int) -> void:
	PoiBody.warm()
	ScenicStand.Forms.warm()
	var places := RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, [])
	var t := WildCountry.RegionTerrain.new(d, places)
	var list := ValleyPlaces._country_places(WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL))), t, sd, [])
	var crossed := _through(t, list, t.tilled())
	_ok(not t.tilled().is_empty() and crossed.is_empty(), "no way to a place of the wild runs through the %d grounds of its people %s" % [t.tilled().size(), crossed])
	# The fault, planted: places set all round the grounds, so that one lies behind them from its road, whatever the country's own list has there.
	var round: Array = []
	for r: Dictionary in list:
		if PlaceSigns._has_way(r):
			for g: PackedVector2Array in t.tilled():
				var mid := SettlementCity.poly_mid(g)
				for k in 12:
					var q := mid + Vector2.from_angle(TAU * float(k) / 12.0) * 70.0
					if not t.tilled().any(func(g2: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(q, g2)):
						var r2 := r.duplicate()
						r2["pos"] = Vector3(q.x, (r["pos"] as Vector3).y, q.y)
						round.append(r2)
			break
	var blind := _through(Blind.new(d, places), round, t.tilled())
	_ok(not blind.is_empty(), "planted: a way laid as if nothing were tilled is seen: %s" % [blind])


## The share of the village's fields and green that is not its own land's (by the ground map's texel).
func _strange(rec: Dictionary, look: RegionBiomeLook) -> float:
	var own := look.slot_ids.find(String(rec["biome"]))
	var at: Array[Vector2] = []
	for ac: Dictionary in rec["space"]["acres"]:
		at.append(ac["pos"])
	for p: Vector2 in rec["space"]["poly"]:
		at.append(p)
	var other := 0.0
	for p2 in at:
		var tx := look.texel_at(p2.x, p2.y)
		other += (0.0 if int(tx[0]) == own else 1.0 - float(tx[2])) + (0.0 if int(tx[1]) == own else float(tx[2]))
	return other / at.size()


func _land(rec: Dictionary, d: RegionDesign) -> void:
	var look := RegionBiomeLook.new()
	look.start(d, true)
	var got := _strange(rec, look)
	_ok(got < 0.01, "its green and its fields lie in its own land: %.0f %% strange" % (got * 100.0))
	look.tilled = []
	var bare := _strange(rec, look)
	if bare < 0.01:
		print("no other land comes near this village: the planted fault has nothing to show here")
	else:
		_ok(bare > 0.05, "planted: the land beside it running through its fields is seen: %.0f %% strange" % (bare * 100.0))
