extends SceneTree
## Wild is right, dead is not (the lead, 24 December 2026): in the wide country nobody stands farther than EMPTY_M from something to
## find: a town, a dungeon's mouth, a set piece, a wild place of WildCountry's, a den. Asked of the country as a journey lays it, over
## seeds and worlds. Kinds that repeat stand far apart. Planted: the same country with the near country's count of places.
##   godot --headless --path game --script res://world/region/tests/test_wide_places.gd -- seeds=1-2 presets=old_empire

const Cost := preload("res://world/region/tools/wide_cost.gd")
const EMPTY_M := 700.0
const LATTICE_M := 50.0

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


class Near extends WildCountry.RegionTerrain:
	func wide() -> Dictionary:
		return {}


## All there is to find, as [position, how far its own ground reaches, what].
static func things(d: RegionDesign, wild: Array, dens: Array) -> Array:
	var out: Array = [[Vector2.ZERO, 256.0, "home"]]
	for h: Dictionary in d.hamlets:
		out.append([h["pos"], float(h["radius_m"]), "town"])
	for s: Dictionary in d.plan["sites"]:
		out.append([s["pos"], 0.0, "dungeon"])
	for st: Dictionary in d.sites:
		if String(st["kind"]).begins_with("poi_"):
			out.append([st["pos"], 0.0, String(st["kind"])])
	for r: Dictionary in wild + dens:
		out.append([Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), 0.0, String(r.get("poi", "den"))])
	return out


## The middle of the widest circle with nothing in it that a player can stand in, and its radius.
static func emptiest(d: RegionDesign, all: Array) -> Array:
	var h := d.half - 20.0
	var n := int(h * 2.0 / LATTICE_M)
	var best := 0.0
	var at := Vector2.ZERO
	for j in n + 1:
		for i in n + 1:
			var p := Vector2(-h + float(i) * LATTICE_M, -h + float(j) * LATTICE_M)
			var near := INF
			for t: Array in all:
				near = minf(near, p.distance_to(t[0]) - float(t[1]))
				if near <= best:
					break
			if near > best and d.water_at(p.x, p.y) <= RegionDesign.NO_WATER + 1.0:
				best = near
				at = p
	return [at, best]


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var span := String(args.get("seeds", "1-1")).split("-")
	for pn in String(args.get("presets", "old_empire")).split(","):
		for s in range(span[0].to_int(), span[span.size() - 1].to_int() + 1):
			_one(pn, s)
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _one(pn: String, s: int) -> void:
	var got: Dictionary = Cost.lay(pn, s, 1)
	var d: RegionDesign = got["design"]
	var where := "%s seed %d (%.1f km)" % [pn, s, d.half / 500.0]
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var res: Array = []
	for t: WildCountry.RegionTerrain in [WildCountry.RegionTerrain.new(d, d.hamlets), Near.new(d, d.hamlets)]:
		var wc := WildCountry.new(wp)
		var t0 := Time.get_ticks_msec()
		var wild := wc.plan(s, t)
		var t1 := Time.get_ticks_msec()
		var dens := WildCountryNests.new(wc).plan(s, t, wild)
		var t2 := Time.get_ticks_msec()
		wc.add_scenic(s, t, wild, dens)
		print("    places %d ms, dens %d ms, scenic %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
		res.append([wild, dens, Time.get_ticks_msec() - t0, wc.stats])
	var wild1: Array = res[0][0]
	var all := things(d, wild1, res[0][1])
	var gap := emptiest(d, all)
	_ok(float(gap[1]) <= EMPTY_M, "%s: nowhere farther than %.0f m from something to find" % [where, EMPTY_M], "the emptiest spot is %.0f m from anything, at %s" % [gap[1], str(gap[0])])
	_first_sight(d, wild1, where)
	var close := ""
	for i in wild1.size():
		for j in i:
			if String(wild1[i]["poi"]) == String(wild1[j]["poi"]) and close == "":
				var m := (wild1[i]["pos"] as Vector3).distance_to(wild1[j]["pos"])
				if m < 1000.0:
					close = "%s twice, %.0f m apart" % [wild1[i]["poi"], m]
	_ok(close == "", "%s: like places stand far apart" % where, close)
	var roads: Array = WildCountry.RegionTerrain.new(d, d.hamlets).roads()
	var quick := WildCountryNests.Roads.new(roads)
	var off := 0
	for i in 200:
		var p := Vector2(RealmRng.draw_f01(s, 1, 0, 1, i), RealmRng.draw_f01(s, 1, 0, 2, i)) * d.half * 2.2 - Vector2.ONE * d.half * 1.1
		off += 0 if quick.dist(p) == WildCountryNests.road_dist(roads, p) else 1
	_ok(off == 0, "%s: the roads' index gives the same distance, to the bit" % where, "%d of 200 differ" % off)
	var bare := emptiest(d, things(d, res[1][0], res[1][1]))
	_ok(float(bare[1]) > EMPTY_M, "%s: planted, the near country's count leaves a hole that is caught" % where, "%.0f m" % bare[1])
	var kinds := {}
	for w: Dictionary in wild1:
		kinds[String(w["poi"])] = true
	print("    %d wild places of %d kinds %s in %d ms, %d dens, %d dungeons, %d set pieces; no ground for %d, no kind for %d; plan %d ms, design %d ms" % [wild1.size(), kinds.size(), str(res[0][3]["by_source"]), res[0][2], (res[0][1] as Array).size(),
		(d.plan["sites"] as Array).size(), d.sites.filter(func(st: Dictionary) -> bool: return String(st["kind"]).begins_with("poi_")).size(), int(res[0][3].get("empty_no_ground", 0)), int(res[0][3].get("empty_no_kind", 0)), got["plan_ms"], d.setup_ms])


## The first sight of the city: no wood within a bowshot of its ground, nor beside the last stretch of its highroad, and something that
## tells of a town on the way in. Planted: the same country with no clearing.
func _first_sight(d: RegionDesign, wild: Array, where: String) -> void:
	var c := Vector2.ZERO
	var rec := {}
	for h: Dictionary in d.plan["hamlets"]:
		if String(h.get("part", "")) == "city":
			for r: Dictionary in d.settlement_recs:
				if String(r["hamlet_id"]) == String(h["id"]):
					rec = r
					c = r["pos"]
	var ground: PackedVector2Array = rec["own_ground"]
	var reach := 0.0
	for g in ground:
		reach = maxf(reach, g.distance_to(c))
	var woods := func() -> Array:
		var ring := 0.0
		var lane := 0.0
		for i in 72:
			var dir := Vector2.from_angle(TAU * i / 72.0)
			for out_m: float in [10.0, 40.0, 70.0]:
				var g2 := ground[0]
				for g in ground:
					if (g - c).normalized().dot(dir) > (g2 - c).normalized().dot(dir):
						g2 = g
				var p := c + dir * (g2.distance_to(c) + out_m)
				var w := float(d.sample_biome(p.x, p.y)["forest_weight"]) * float(d.sample_biome(p.x, p.y)["copse"])
				var off := INF                  # (where the outline is narrow the spot lies farther from it than out_m)
				for gi in ground.size():
					off = minf(off, Geometry2D.get_closest_point_to_segment(p, ground[gi], ground[(gi + 1) % ground.size()]).distance_to(p))
				if off > 71.0:
					continue
				ring = maxf(ring, w)
		for rd: Dictionary in d.plan["roads"]:
			if String(rd["kind"]) != "highroad" or bool(rd["basin"]):
				continue
			for p2: Vector2 in rd["points"]:
				if p2.distance_to(c) > reach and p2.distance_to(c) < reach + 480.0:
					for side: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
						if d._query_river_info(p2.x + side.x, p2.y + side.y).x < 24.0:
							continue                 # willows by a bridge
						lane = maxf(lane, float(d.sample_biome(p2.x + side.x, p2.y + side.y)["forest_weight"]) * float(d.sample_biome(p2.x + side.x, p2.y + side.y)["copse"]))
		return [ring, lane]
	var now: Array = woods.call()
	_ok(float(now[0]) < 0.1 and float(now[1]) < 0.1, "%s: the woods stand back from the city and from its road" % where, "at most %.2f round it, %.2f beside the road" % now)
	var told := wild.filter(func(r: Dictionary) -> bool: return String(r["how"]) == "approach")
	_ok(told.size() >= 2, "%s: a rider passes something that tells of a town" % where, str(told.map(func(r: Dictionary) -> String: return String(r["poi"]))))
	var was := d._clearings
	var box := d._clear_box
	d._clearings = []
	var bare: Array = woods.call()
	d._clearings = was
	d._clear_box = box
	print("    without the clearing: %.2f round it, %.2f beside the road" % bare)
