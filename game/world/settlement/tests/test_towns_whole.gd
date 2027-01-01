extends SceneTree
## Every town and city of country number 5 is whole (TownQuarters, SettlementCity): four to a preset, over twenty journeys as the menu begins them.
##   TW1  nothing that SettlementAudit names: gates on their roads and their floors, the wall without gaps, everything on its ground
##   TW2  no two gates so near each other that one road would have done
##   TW3  where the wall comes to the water it ends in a tower
##   TW4  no quarter of fewer than six houses, but one that stands for its one great thing
##   TW5  from the market nobody looks straight down a great way and out of the gate; a mill town's and a pass's may
##   TW6  a suburb is no row: its houses differ in how far back they stand and in the gaps between them
##   TW7  inside the wall a town of the clans is of two and three floors, at its edge it is low
##   TW8  no wall and no edge of a town runs through a quarter's yard; a quay has its jetty and its crane
##   TW9  whatever stands there is made by somebody: no camp fire in the place of a crane or of net poles (VoxelCraft.build_prop)
##   TW10 no hole is dug in a quarter's yard: nowhere is it lower than all the ground three metres round it
##   TW11 no scraps of the old wall: every piece of it is part of a stretch or a gate, no tower stands alone
##   TW12 nobody's house or yard stands in a pool, and a quay is paved to its bank
##   TW15 the gardens are dug: beds in rows by a path, each within its garden
##   TW17 a castle with a wall stands on a mound, as high as its town's rank allows, and the way to each gate can be ridden
##   TW21 no place of the country bears the name of a hand-written one (data/names/canon.json places)
##   TW20 wherever a watch has its house there is a yard to drill on, told in the record with the room about it
##   TW19 a great town's old wall is open only where a street goes through it
##   TW18 along every road that leads to a town the grass is kept down where the town comes in sight
##   TW16 a quay's paving slopes to the bank without a stair
##   TW14 the ground within the wall is told to the ground's shader as drained: no painted pool stands there
##   TW13 no two gates side by side for two roads that part just inside them
##   Planted, each named: a wall over the market, a second gate, a tower gone, a gate turned, a straight way, a crane asked for as a prop.
##   godot --headless --path game --script res://world/settlement/tests/test_towns_whole.gd [-- only=old_empire:1,dark_age:3]

const ValleyNames := preload("res://people/valley_names.gd")
const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const DressProps := preload("res://world/settlement/dress/dress_props.gd")
const PRESETS: Array[String] = ["old_empire", "free_cities", "frontier_colonies", "dark_age", "shattered_provinces"]
const TWIN_M := 12.0
const TOWER_M := 6.0
const BEND_M := 5.0                    # so far aside of the straight line to the gate a great way goes at least
const TALL: Array[String] = ["land_house", "wynd_house", "broch"]

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func _gates(rec: Dictionary) -> Array:
	return (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w["gate"]) and String(w["side"]) == "gate")


static func twins(rec: Dictionary) -> Array:
	var out: Array = []
	var gates := _gates(rec)
	for i in gates.size():
		for j in range(i + 1, gates.size()):
			var d := (gates[i]["pos"] as Vector2).distance_to(gates[j]["pos"])
			if d < TWIN_M:
				out.append("%s: two gates %.1f m from each other at %s" % [rec["name"], d, gates[i]["pos"]])
	return out


static func bare_ends(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var ring: Array = (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return ["run", "gate"].has(String(w["side"])))
	var towers: Array = (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return String(w["side"]) == "corner")
	for i in ring.size():
		for e: Vector2 in SettlementAudit.ends(ring[i]):
			var met := false
			for j in ring.size():
				for e2: Vector2 in (SettlementAudit.ends(ring[j]) if j != i else []):
					met = met or e.distance_to(e2) < 0.6
			if not met and SettlementAudit._by_water(design, e) and not towers.any(func(t: Dictionary) -> bool: return (t["pos"] as Vector2).distance_to(e) < TOWER_M):
				out.append("%s: the wall ends at the water without a tower at %s" % [rec["name"], e.snappedf(0.1)])
	return out


static func _towerless(rec: Dictionary) -> Dictionary:
	var out := rec.duplicate()
	out["walls"] = (rec["walls"] as Array).filter(func(w: Dictionary) -> bool: return String(w["side"]) != "corner")
	return out


## How far the way from the market to each gate leaves the straight line between them.
static func straight(rec: Dictionary) -> Array:
	var out: Array = []
	if ["mill", "pass", "crossroads"].has(String(rec.get("founded_on", ""))):
		return out
	var sq: Rect2 = rec["square"]
	for g: Dictionary in _gates(rec):
		for st: Dictionary in rec["streets"]:
			if not bool(st.get("real", false)) or SettlementPlanner.poly_dist(g["pos"], st["points"]) > 2.0 or SettlementPlanner.poly_dist(rec["pos"], st["points"]) > 25.0:
				continue
			var pts: PackedVector2Array = st["points"]
			var to := SettlementCity.Build._along(pts, g["pos"])
			var from := SettlementCity.Build._along(pts, rec["pos"])
			var most := 0.0
			var k := minf(from, to)
			while k <= maxf(from, to):
				var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
				k += 2.0
				if not sq.has_point(p):
					most = maxf(most, Geometry2D.get_closest_point_to_segment(p, rec["pos"], g["pos"]).distance_to(p))
			if absf(to - from) > 60.0 and most < BEND_M:
				out.append("%s: the way to the gate at %s is straight (%.1f m aside at most, %.0f m long)" % [rec["name"], (g["pos"] as Vector2).snappedf(0.1), most, absf(to - from)])
			break
	return out


static func small_quarters(rec: Dictionary, r: Dictionary) -> Array:
	var out: Array = []
	for q: Dictionary in rec.get(TownQuarters.KEY, []):
		if (q["houses"] as Array).size() < TownQuarters.FEW and String(q["by"]) == "" and not bool(TownQuarters.ground_of(r, q["kind"]).get("alone", false)):
			out.append("%s: %s has %d houses" % [rec["name"], q["kind"], (q["houses"] as Array).size()])
	return out


static func cut_yards(rec: Dictionary, r: Dictionary) -> Array:
	var out: Array = []
	var lines: Array = []
	for w: Dictionary in rec.get("walls", []):
		if ["run", "gate"].has(String(w["side"])):
			lines.append(SettlementAudit.ends(w))
	var ed: PackedVector2Array = (rec.get("town_edge", {}) as Dictionary).get("poly", PackedVector2Array())
	for i in ed.size():
		lines.append([ed[i], ed[(i + 1) % ed.size()]])
	for q: Dictionary in rec.get(TownQuarters.KEY, []):
		var poly: PackedVector2Array = q["poly"] if String(q["by"]) != "square" else (rec["space"] as Dictionary).get("poly", PackedVector2Array())
		if poly.size() > 2 and lines.any(func(l: Array) -> bool:
			for k in 9:
				if Geometry2D.is_point_in_polygon((l[0] as Vector2).lerp(l[1], float(k) / 8.0), poly):
					return true
			return false):
			out.append("%s: its wall runs through %s" % [rec["name"], q["kind"]])
		if String(TownQuarters.ground_of(r, q["kind"]).get("form", "")) == "quay":
			if not q.has("jetty"):
				out.append("%s: the %s has no jetty" % [rec["name"], q["kind"]])
			if String((q["common"] as Dictionary).get("type", "")) != "harbour_crane":
				out.append("%s: a %s stands on the %s, no crane" % [rec["name"], (q["common"] as Dictionary).get("type", "nothing"), q["kind"]])
	return out


static var _made := {}                    # kind of prop -> whether anybody makes it


## What stands in the place and is made by nobody (as VoxelCraftJob grows it).
static func unmade(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p: Dictionary in (st["parts"] as Array) + ((st["dress"]["props"] as Array).map(func(x: Dictionary) -> Dictionary: return x.merged({"kind": "prop"})) if st.has("dress") else []):
			var type := String(p["type"])
			if String(p.get("kind", "")) != "prop" or DressProps.has(type):
				continue
			if not _made.has(type):
				_made[type] = not Craft.new().build_prop(type, 1).has("unknown")
			if not bool(_made[type]):
				out.append("%s: nobody makes the %s at %s" % [rec["name"], type, (p["pos"] as Vector2).snappedf(0.1)])
	return out


static func pools(d: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in rec["buildings"]:
		var h := SettlementPlanner.own_half(b)
		for v: Vector2 in [Vector2.ZERO, Vector2(0, h.y + 3.0), Vector2(0, -h.y - 3.0), Vector2(h.x + 3.0, 0), Vector2(-h.x - 3.0, 0)]:
			var p := (b["pos"] as Vector2) + SettlementPlanner.in_world(b, v)
			if d.water_at(p.x, p.y) > d.sample_height(p.x, p.y) and not SettlementCity._open_water(d, p, 2.5):
				out.append("%s: %s stands by a pool in the town at %s" % [rec["name"], b["id"], p.snappedf(0.1)])
				break
	var ground: PackedVector2Array = rec.get("own_ground", PackedVector2Array())      # nor stands one in a garden or by a street
	if ground.size() > 2:
		var box := Rect2(ground[0], Vector2.ZERO)
		for v2 in ground:
			box = box.expand(v2)
		var wet := 0
		var at := Vector2.ZERO
		for i in int(box.size.x / 3.0) + 1:
			for j in int(box.size.y / 3.0) + 1:
				var p2 := box.position + Vector2(i, j) * 3.0
				if Geometry2D.is_point_in_polygon(p2, ground) and d.water_at(p2.x, p2.y) > d.sample_height(p2.x, p2.y) and not SettlementCity._open_water(d, p2, 10.0):      # (the river laps at its own shore)
					wet += 1
					at = p2
		if wet > 0:
			out.append("%s: a pool within the wall, %d m2 of it, at %s" % [rec["name"], wet * 9, at.snappedf(0.1)])
	for q: Dictionary in rec.get(TownQuarters.KEY, []):
		if q.has("jetty") and (q.get("bank", PackedVector2Array()) as PackedVector2Array).size() < 6:
			out.append("%s: %d m of the %s are paved to the water" % [rec["name"], (q.get("bank", PackedVector2Array()) as PackedVector2Array).size(), q["kind"]])
	return out


## Two gates a stone's throw apart on two roads that part just inside them: the wall between is a loose horseshoe.
static func forks(d: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var gates := _gates(rec)
	for i in gates.size():
		for j in range(i + 1, gates.size()):
			var a: Vector2 = gates[i]["pos"]
			var b: Vector2 = gates[j]["pos"]
			if a.distance_to(b) > 36.0:
				continue
			for ra: Dictionary in d.plan["roads"]:
				var wa: PackedVector2Array = ra["points"]
				if SettlementPlanner.poly_dist(a, wa) > 2.0:
					continue
				for rb: Dictionary in d.plan["roads"]:
					var wb: PackedVector2Array = rb["points"]
					if rb["id"] == ra["id"] or SettlementPlanner.poly_dist(b, wb) > 2.0:
						continue
					for e: Vector2 in [wa[0], wa[wa.size() - 1]]:
						if SettlementPlanner.poly_dist(e, wb) < 1.0 and e.distance_to(a) < 34.0 and e.distance_to(b) < 34.0 and e.distance_to(rec["pos"]) < minf(a.distance_to(rec["pos"]), b.distance_to(rec["pos"])):
							out.append("%s: two gates %.0f m apart at %s for two roads that part inside" % [rec["name"], a.distance_to(b), a.snappedf(0.1)])
	return out


static func undrained(d: RegionDesign, rec: Dictionary) -> Array:
	var all := d.settlement_recs.filter(func(r: Dictionary) -> bool: return r.has("founded_on") or (r.get("own_ground", PackedVector2Array()) as PackedVector2Array).size() >= 3).size()
	if all > RegionDesign.DRAINED_N:
		return ["%d places are drained, the ground's shader has room for %d" % [all, RegionDesign.DRAINED_N]]
	for p: Vector2 in rec.get("own_ground", PackedVector2Array()):
		if not Array(d.drained()).any(func(v: Vector4) -> bool: return Vector2(v.x, v.y).distance_to(p) < v.z - 16.0):
			return ["%s: a pool of the wet land may be painted at %s" % [rec["name"], p.snappedf(0.1)]]
	return []


## Every garden deep enough is dug: beds within it, in rows; most of them have room for some.
static func undug(rec: Dictionary) -> Array:
	var out: Array = []
	var n := 0
	var dug := 0
	for g: Dictionary in rec.get("town_gardens", []):
		var poly: PackedVector2Array = g["poly"]
		if poly[1].distance_to(poly[2]) < 6.0:
			continue
		n += 1
		dug += int(not (g.get("beds", []) as Array).is_empty())
		for bed: Array in g.get("beds", []):
			for e: float in [-1.0, 1.0]:
				if not Geometry2D.is_point_in_polygon((bed[0] as Vector2) + (bed[1] as Vector2) * float(bed[2]) * e, poly):
					out.append("%s: a bed lies out of %s's garden" % [rec["name"], g["of"]])
	if dug * 4 < n * 3:
		out.append("%s: %d of %d gardens are dug" % [rec["name"], dug, n])
	return out


## Whether the ground at `p` is laid as a way: then its quarter metres are drawn as one slope (VoxelTerrainMesher._road_grade).
static func sloped(d: RegionDesign, p: Vector2) -> bool:
	var way := false
	var at := RegionPageField.pads_in(d.site_pads, p.x - 0.1, p.y - 0.1, p.x + 0.1, p.y + 0.1, d.pad_cells)
	for o in range(0, at.size(), 8):
		var off := p - Vector2(at[o], at[o + 1])
		if (absf(off.x) <= at[o + 5] and absf(off.y) <= at[o + 6]) if at[o + 5] > 0.0 else off.length() <= at[o + 2]:
			way = RegionPageField.is_way(at, o) and (at[o + 5] > 0.0 or off.length() < RegionPageField.smooth_r(at, o)) or way and RegionPageField.is_way(at, o)
	return way


## From a quay's yard down to its bank lies one slope, as `height` and `way` tell it: no stair of a quarter metre, no slab over its neighbour.
static func stairs(rec: Dictionary, height: Callable, way: Callable) -> Array:
	for q: Dictionary in rec.get(TownQuarters.KEY, []):
		if not q.has("jetty"):
			continue
		var mid := SettlementCity.poly_mid(q["poly"])
		var n := 0
		var at := Vector2.ZERO
		for p: Vector2 in q.get("bank", PackedVector2Array()):
			var back := (mid - p).normalized()
			for k in 40:
				var a := p + back * float(k) * 0.25
				if Geometry2D.is_point_in_polygon(a, q["poly"]):
					break
				var dy := absf(float(height.call(a + back * 0.25)) - float(height.call(a)))
				if dy > 0.3 or dy > 0.19 and not (bool(way.call(a)) and bool(way.call(a + back * 0.25))):
					n += 1
					at = a
		if n > 3:
			return ["%s: %d steps in the paving of the %s, one at %s" % [rec["name"], n, q["kind"], at.snappedf(0.1)]]
	return []


## A walled castle stands on its mound: all its yard at one height, as much over the foot before its gates as its town's rank allows,
## and no step on the way up that a horse balks at.
static func sunk(d: RegionDesign, rec: Dictionary, height: Callable) -> Array:
	var out: Array = []
	var r := SettlementPlanner.rules_of(d)
	if SeatPlan.GREAT.has(String(rec["tier"])) and not (rec.get("compounds", []) as Array).any(func(c: Dictionary) -> bool: return [SeatPlan.ID, SeatPlan.WARD].has(String(c["id"]))):
		out.append("%s: a city without its castle" % rec["name"])
	for cp: Dictionary in rec.get("compounds", []):
		if not [SeatPlan.ID, SeatPlan.WARD].has(String(cp["id"])):
			continue
		var rank := String(cp.get("rank", rec["tier"]))
		if (rec["buildings"] as Array).size() > TownQuarters.GREAT_N * 5 / 4 and rank != "capital":
			out.append("%s: a town of %d houses, and its castle has the rank of a %s" % [rec["name"], (rec["buildings"] as Array).size(), rank])
		var m := float(SeatPlan.MOUND[rank]) if String(cp["id"]) == SeatPlan.WARD else SeatPlan.mound_m(SeatPlan.of(r, String(rec["culture"]), not SeatPlan.GREAT.has(String(rec["tier"]))), rank)
		if m <= 0.0:
			continue
		if not cp.has("mound"):
			out.append("%s: no room for the castle's mound" % rec["name"])
			continue
		var mo: Dictionary = cp["mound"]
		for w: Array in mo["ways"]:
			var last := float(height.call(w[0]))
			if absf(last - float(mo["y"])) > 0.3:
				out.append("%s: the castle's gate at %s lies %.2f m off its yard" % [rec["name"], (w[0] as Vector2).snappedf(0.1), last - float(mo["y"])])
			for k in range(1, int((SeatPlan.WAY_FLAT + SeatPlan.way_m(mo, w)) * 2.0) + 1):
				var y := float(height.call((w[0] as Vector2) + (w[1] as Vector2) * float(k) * 0.5))
				if absf(y - last) > 0.45:
					out.append("%s: a step of %.2f m on the way up to the castle" % [rec["name"], y - last])
				last = y
		var ring := SettlementCity.poly_mid(mo["ring"])
		var low := 0.0
		for q: Vector2 in SeatPlan.foot_of(mo):
			low += float(height.call(q)) / float(SeatPlan.foot_of(mo).size())
		var tower := SeatPlan.tower_of(String(rec["culture"]), rank)
		if tower != "" and not d.sites.any(func(st: Dictionary) -> bool: return String(st.get("settlement", "")) == String(rec["id"]) and (st["parts"] as Array).any(func(p: Dictionary) -> bool: return String(p.get("type", "")) == tower)):
			out.append("%s: its castle has no %s" % [rec["name"], tower])
		if float(mo["y"]) - low < m * 0.5 or absf(float(height.call(ring)) - float(mo["y"])) > 0.3:
			out.append("%s: the castle stands %.1f m over its foot, its yard at %.1f" % [rec["name"], float(mo["y"]) - low, float(height.call(ring))])
	return out


## Along each road that comes to a gate, as far out as the town is well seen from, the grass is kept down; in the open country beyond it is not.
static func hidden(d: RegionDesign, rec: Dictionary, low: Callable) -> Array:
	var c: Vector2 = rec["pos"]
	var far := 0.0
	for p: Vector2 in rec.get("own_ground", PackedVector2Array()):
		far = maxf(far, p.distance_to(c))
	var high := 0
	var n := 0
	for rd: Dictionary in d.plan["roads"]:
		for p2: Vector2 in rd["points"]:
			var off := p2.distance_to(c) - far
			if off > 0.0 and off < 200.0:
				n += 1
				high += int(not bool(low.call(d, p2)))
	var wild := 0
	for k in 48:
		var q := c + Vector2.from_angle(TAU * float(k) / 48.0) * (far + GroundCarpet.SHEEP_M + 120.0)
		wild += int(bool(low.call(d, q)))
	if high > 0:
		return ["%s: high grass at %d of %d places on the roads to it" % [rec["name"], high, n]]
	return ["%s: no grass grows high round it" % rec["name"]] if wild > 24 else []


## Every end of a run of the old wall meets the next one, a tower or a gate, or a street goes by it.
static func torn(rec: Dictionary) -> Array:
	var old: Array = (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return int(w.get("ring", 1)) == 2)
	var ends := func(w: Dictionary) -> PackedVector2Array:
		var t := (w["dir"] as Vector2).orthogonal()
		var l := 3.7 if bool(w["gate"]) else 0.0 if String(w["type"]).contains("tower") else 2.0 * float(w["sx"])
		return PackedVector2Array([(w["pos"] as Vector2) - t * l, w["pos"], (w["pos"] as Vector2) + t * l])
	var out: Array = []
	for w: Dictionary in old:
		if bool(w["gate"]) or String(w["type"]).contains("tower"):
			continue
		var mine: PackedVector2Array = ends.call(w)
		for e: Vector2 in [mine[0], mine[2]]:
			var met := old.any(func(o: Dictionary) -> bool: return not is_same(o, w) and Array(ends.call(o)).any(func(q: Vector2) -> bool: return q.distance_to(e) < (4.6 if String(o["type"]).contains("tower") else 2.0)))      # a tower is 2.6 m to its side: a wicket of two metres by it is no hole
			if not met and not (rec["streets"] as Array).any(func(st: Dictionary) -> bool: return SettlementPlanner.poly_dist(e, st["points"]) < float(st["half_width"]) + 5.0):
				out.append("%s: the old wall ends in a hole at %s" % [rec["name"], e.snappedf(0.1)])
	return out


static func scraps(rec: Dictionary) -> Array:
	var old: Array = (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return int(w.get("ring", 1)) == 2)
	var plain: Array = old.filter(func(w: Dictionary) -> bool: return not String(w["type"]).contains("tower") and not String(w["type"]).ends_with("post"))
	var kept := {}
	for w: Dictionary in SettlementCity.no_scraps(plain):
		kept[w["pos"]] = true
	var out: Array = []
	for w: Dictionary in old:
		if plain.has(w) and not kept.has(w["pos"]):
			out.append("%s: a scrap of the old wall at %s" % [rec["name"], w["pos"]])
		elif not plain.has(w) and not plain.any(func(q: Dictionary) -> bool: return (q["pos"] as Vector2).distance_to(w["pos"]) < SettlementCity.SCRAP_BY_M + 2.0):
			out.append("%s: a tower of the old wall alone at %s" % [rec["name"], w["pos"]])
	return out


static func holes(d: RegionDesign, rec: Dictionary) -> Array:
	return TownQuarters.holes(d, rec).map(func(h: Array) -> String:
		var p: Vector2 = h[0]
		return "%s: a hole %.2f m deep in %s at %s" % [rec["name"], float(h[1]) - d.sample_height(p.x, p.y), h[2]["kind"], p.snappedf(0.1)])


static func ruled(rec: Dictionary) -> Array:
	var backs := {}
	var n := 0
	for b: Dictionary in rec["buildings"]:
		if String(b.get("district", "")) == "outside":
			n += 1
			var st: Dictionary = rec["streets"][int(b["street"])]
			backs[snappedf(SettlementPlanner.poly_dist(b["pos"], st["points"]) - SettlementPlanner.own_half(b).y, 0.5)] = true
	return ["%s: %d houses outside stand in a row, %d depths" % [rec["name"], n, backs.size()]] if n >= 5 and backs.size() < 3 else []


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var list: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			list = Array(a.get_slice("=", 1).split(","))
	if list.is_empty():
		for sd in range(1, 5):
			for p: String in PRESETS:
				list.append("%s:%d" % [p, sd])
	var bad := {"TW1": [], "TW2": [], "TW3": [], "TW4": [], "TW5": [], "TW6": [], "TW8": [], "TW9": [], "TW10": [], "TW11": [], "TW12": [], "TW13": [], "TW14": [], "TW15": [], "TW16": [], "TW17": [], "TW18": [], "TW19": [], "TW20": [], "TW21": []}
	var seen := 0
	var high := [0, 0]
	var low := [0, 0]
	var sample: Array = []
	for j: String in list:
		var d: RegionDesign = JourneyCountry.lay(int(j.get_slice(":", 1)), j.get_slice(":", 0), RegionSwitch.TOWNED)
		var r := SettlementPlanner.rules_of(d)
		for rec: Dictionary in d.settlement_recs:
			if ValleyNames.place_apart(String(rec["name"])) != String(rec["name"]):
				(bad["TW21"] as Array).append("%s %s is called %s" % [j, rec["id"], rec["name"]])
			if not ["town", "city", "metropolis", "capital"].has(String(rec["tier"])):
				continue
			seen += 1
			var rows := {"TW1": SettlementAudit.faults(d, rec), "TW2": twins(rec), "TW3": bare_ends(d, rec), "TW4": small_quarters(rec, r), "TW5": straight(rec), "TW6": ruled(rec), "TW8": cut_yards(rec, r), "TW9": unmade(d, rec), "TW10": holes(d, rec), "TW11": scraps(rec), "TW12": pools(d, rec), "TW13": forks(d, rec), "TW14": undrained(d, rec), "TW15": undug(rec), "TW16": stairs(rec, func(p: Vector2) -> float: return d.sample_height(p.x, p.y), func(p: Vector2) -> bool: return sloped(d, p)), "TW19": torn(rec), "TW20": idle(rec), "TW18": hidden(d, rec, GroundCarpet.kept_short), "TW17": sunk(d, rec, func(p: Vector2) -> float: return d.sample_height(p.x, p.y))}
			var n := 0
			for k: String in rows:
				for line: Variant in rows[k]:
					n += 1
					(bad[k] as Array).append("%s %s" % [j, line])
			print("     %s %s %s: %s, %d houses, %d quarters, %d gates, %d faults" % [j, rec["tier"], rec["name"], rec.get("founded_on", "-"), (rec["buildings"] as Array).size(), (rec.get(TownQuarters.KEY, []) as Array).size(), _gates(rec).size(), n])
			var refused := {}                          # what the wall met on its way (Build.wall_part, Build.stops_wall)
			for why: String in rec["misses"]:
				if why.begins_with("wall_") or why.begins_with("cut_") or why == "open_road" or why == "drill_yard":
					refused[why] = rec["misses"][why]
			if not refused.is_empty():
				print("       its wall met %s" % [refused])
			if String(rec.get("culture", "")) == "clanfolk":
				for b: Dictionary in rec["buildings"]:
					if String(b["role"]) != "home":
						continue
					var by: Array = low if String(b.get("district", "")) == "outside" else high
					by[0] += 1
					by[1] += int(TALL.has(String(b.get("model", b["type"]))))
			if sample.is_empty() and _gates(rec).size() > 0 and bare_ends(d, rec).is_empty() and not bare_ends(d, _towerless(rec)).is_empty():
				sample = [d, rec]
	_ok("TW0", seen >= list.size() * 3 / 2, "%d towns and cities in %d journeys" % [seen, list.size()])
	var what := {"TW1": "nothing askew, open or loose", "TW2": "no twin gates", "TW3": "the wall ends at the water in a tower", "TW4": "no quarter of a handful", "TW5": "nobody looks out of the town from the market", "TW6": "no suburb in a row", "TW8": "yards whole, quays with crane and jetty", "TW9": "somebody makes whatever stands there", "TW10": "no hole in a yard", "TW11": "no scraps of the old wall", "TW12": "no pool by a house, quays paved to the bank", "TW13": "one gate before a fork", "TW14": "a town's ground is told as drained", "TW15": "the gardens are dug in beds", "TW16": "a quay slopes to its bank without a stair", "TW19": "the old wall has no hole but where a street goes through", "TW21": "no two places of one name with the hand-written ones", "TW20": "the watch has its yard", "TW18": "who comes by the road sees the town over the grass", "TW17": "a castle stands over its town, and a horse walks up to it"}
	for k2: String in bad:
		_ok(k2, (bad[k2] as Array).is_empty(), "%s: %d faults" % [what[k2], (bad[k2] as Array).size()], "; ".join(PackedStringArray(bad[k2])))
	_ok("P23", ValleyNames.place_apart("Draidor") == "Far Draidor" and ValleyNames.place_apart("Far Draidor") == "Far Draidor" and ValleyNames.place_apart("Zanodor") == "Zanodor", "a generated Draidor is the far one, every other name stays")
	if high[0] > 0:
		_ok("TW7", high[1] * 2 >= high[0] and low[1] * 4 <= low[0], "of the clans' homes %d of %d inside are tall, %d of %d outside" % [high[1], high[0], low[1], low[0]])
	if sample.is_empty():
		print("     NOT SEEN: no town whose wall ends at the water in a tower, nothing planted")
	else:
		_planted(sample[0], sample[1])
	print("test_towns_whole: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))


## The widest way from a piece of a row of wall to the next.
static func _opening(ring: Array) -> float:
	var out := 0.0
	for i in ring.size() - 1:
		var near := INF
		for e1: Vector2 in SettlementAudit.ends(ring[i]):
			for e2: Vector2 in SettlementAudit.ends(ring[i + 1]):
				near = minf(near, e1.distance_to(e2))
		out = maxf(out, near if near < 40.0 else 0.0)
	return out


## A watch with nowhere to drill (the lead, 1 January).
static func idle(rec: Dictionary) -> Array:
	var yard: Dictionary = rec.get("yard", {})
	if not yard.is_empty():
		return [] if float(yard["free_m"]) >= 2.0 else ["%s: its drill yard has %.1f m about it" % [rec["name"], yard["free_m"]]]
	var watch := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return ["barracks", "watch_house", "watchtower"].has(String(b["type"])))
	return ["%s: a %s and no yard (%s)" % [rec["name"], watch[0]["type"], rec["misses"]]] if not watch.is_empty() else []


func _planted(d: RegionDesign, rec: Dictionary) -> void:
	var g: Dictionary = _gates(rec)[0]
	var r2 := rec.duplicate(true)
	var twin := g.duplicate()
	twin["pos"] = (g["pos"] as Vector2) + Vector2(4, 4)
	(r2["walls"] as Array).append(twin)
	_ok("P1", twins(r2).size() > twins(rec).size(), "planted: a second gate beside the first is named")
	var r3 := rec.duplicate(true)
	for w: Dictionary in r3["walls"]:
		if String(w["side"]) == "gate" and w["pos"] == g["pos"]:
			w["dir"] = (w["dir"] as Vector2).rotated(0.7)
	_ok("P2", SettlementAudit.wall_faults(d, r3).size() > SettlementAudit.wall_faults(d, rec).size(), "planted: a gate turned off its road is named")
	var road := func(m: float) -> bool: return m > 6.0 and m < 9.5
	var left := SettlementCity.clear_parts(15.5, road)
	_ok("P20", left.size() == 2 and left[1].x - left[0].y < 4.3 and left[0].x == 0.0 and left[1].y == 15.5, "a road through a piece of the wall takes its own width of it, not the piece", str(left))
	var r20 := rec.duplicate(true)
	r20.erase("yard")
	_ok("P22", idle(r20).size() == 1, "planted: a town whose watch has no yard is named", str(idle(r20)))
	# a road 4 m wide that goes through a straight wall at thirty degrees, no gate there
	var way := Vector2(cos(PI / 6.0), sin(PI / 6.0))
	var slant := func(p: Vector2) -> String: return "road" if absf(p.cross(way)) < 3.0 else ""
	var ring: Array = [{"gate": false, "pos": Vector2(-10.0, 0), "dir": Vector2(0, 1), "sx": 1.0}, {"gate": false, "pos": Vector2(10.0, 0), "dir": Vector2(0, 1), "sx": 1.0}, {"gate": false, "pos": Vector2(0, 80.0), "dir": Vector2(0, -1), "sx": 1.0}]
	var told: Array = []
	var wide := _opening(ring)
	var squared := SettlementCity.square_on(ring, 8.0, slant, func(w: String) -> void: told.append(w))
	_ok("P24", wide > 9.0 and _opening(squared) <= SettlementCity.WAY_MOST_M and told.is_empty() and squared.all(func(w: Dictionary) -> bool: return slant.call(w["pos"]) == ""),
		"a road through the wall at a slant: the wall goes on beside it until it stands square across (%.1f m, then %.1f)" % [wide, _opening(squared)], str(squared))
	SettlementCity.square_on(ring, 8.0, func(p: Vector2) -> String: return "road" if absf(p.x) < 5.9 else "", func(w: String) -> void: told.append(w))
	_ok("P25", told == ["open_road"], "planted: an opening nothing can narrow is counted", str(told))
	_ok("P21", SettlementCity.clear_parts(15.5, func(_m: float) -> bool: return true).is_empty(), "planted: a piece with something on all of it is not built")
	_ok("P3", bare_ends(d, _towerless(rec)).size() > 0, "planted: a wall's end without its tower is named")
	var lost: Array = []
	for st6: Dictionary in d.sites:
		if String(st6.get("settlement", "")) == String(rec["id"]):
			for q6: Dictionary in (st6["parts"] as Array) + (st6["dress"]["props"] if st6.has("dress") else []):
				if lost.is_empty() and String(q6["type"]) == "garden" and (rec["buildings"] as Array).any(func(b6: Dictionary) -> bool: return b6["id"] == q6.get("of", "")):
					lost = [q6, q6["pos"]]
	if not lost.is_empty():
		var before := SettlementAudit.faults(d, rec)
		lost[0]["pos"] = (lost[1] as Vector2) + ((lost[1] as Vector2) - (rec["pos"] as Vector2)).normalized() * 40.0
		_ok("P5", SettlementAudit.faults(d, rec).any(func(x: String) -> bool: return not before.has(x) and x.contains("garden")), "planted: a bed forty metres from its house is named")
		lost[0]["pos"] = lost[1]
	else:
		print("     NOT SEEN: this town has no bed, none is planted")
	var r8 := rec.duplicate(true)
	var run: Dictionary = (r8["walls"] as Array).filter(func(w: Dictionary) -> bool: return String(w["side"]) == "run")[0]
	run["pos"] = SettlementCity.poly_mid(rec["space"]["poly"])
	var r := SettlementPlanner.rules_of(d)
	_ok("P6", cut_yards(r8, r).size() > cut_yards(rec, r).size(), "planted: a wall over the market is named")
	var r5 := rec.duplicate(true)
	r5["founded_on"] = "market"
	for w5: Dictionary in _gates(r5):
		if (w5["pos"] as Vector2).distance_to(rec["pos"]) > 60.0:
			(r5["streets"] as Array).push_front({"real": true, "half_width": 2.0, "points": PackedVector2Array([rec["pos"], w5["pos"]])})
			break
	var own := (d.sites as Array).filter(func(x: Dictionary) -> bool: return String(x.get("settlement", "")) == String(rec["id"]) and not (x["parts"] as Array).is_empty())
	var parts: Array = own[0]["parts"]
	parts.append({"id": "planted", "kind": "prop", "type": "harbour_crane", "pos": rec["pos"], "rot": 0, "seed": 1})
	_ok("P7", unmade(d, rec).size() == 1, "planted: a crane asked for as a prop is named")
	parts.pop_back()
	var r9 := rec.duplicate()
	r9["walls"] = (rec["walls"] as Array) + [{"type": "wall_ashlar", "pos": rec["pos"], "dir": Vector2(0, 1), "gate": false, "side": "ward", "ring": 2}]
	_ok("P9", scraps(r9).size() == scraps(rec).size() + 1, "planted: a scrap of an old wall is named")
	var pool := Vector2.INF
	for k7 in 6000:                                  # any pool of the open country
		var at7 := (rec["pos"] as Vector2) + Vector2(170.0 + float(k7) * 0.1, 0.0).rotated(float(k7) * 0.61)
		if d.water_at(at7.x, at7.y) > d.sample_height(at7.x, at7.y) and not SettlementCity._open_water(d, at7, 2.5):
			pool = at7
			break
	if pool.is_finite():
		var r10 := rec.duplicate()
		var b10: Dictionary = (rec["buildings"][0] as Dictionary).duplicate()
		b10["pos"] = pool
		r10["buildings"] = [b10]
		_ok("P10", pools(d, r10).size() >= 1, "planted: a house in a pool is named")
	else:
		print("     no pool within 770 m to plant a house in")
	var r12 := rec.duplicate()
	r12["own_ground"] = PackedVector2Array([(rec["pos"] as Vector2) + Vector2(5000, 0)])
	_ok("P12", undrained(d, r12).size() == 1, "planted: ground of a town beyond what is drained is named")
	var r13 := rec.duplicate()
	r13["town_gardens"] = (rec.get("town_gardens", []) as Array).map(func(g: Dictionary) -> Dictionary: return {"of": g["of"], "poly": g["poly"], "beds": []})
	_ok("P13", undug(r13).size() > 0, "planted: gardens of nothing but grass are named")
	var o14: Vector2 = rec["pos"]
	var r14 := {"name": "planted", TownQuarters.KEY: [{"kind": "landing", "jetty": {}, "poly": PackedVector2Array([o14, o14 + Vector2(20, 0), o14 + Vector2(20, 10), o14 + Vector2(0, 10)]), "bank": PackedVector2Array([o14 + Vector2(5, 18), o14 + Vector2(10, 18), o14 + Vector2(15, 18)])}]}
	_ok("P14", stairs(r14, func(p: Vector2) -> float: return snappedf((p.y - o14.y) * 0.12, 0.25), func(_p: Vector2) -> bool: return false).size() == 1 and stairs(r14, func(p: Vector2) -> float: return snappedf((p.y - o14.y) * 0.12, 0.25), func(_p: Vector2) -> bool: return true).is_empty(), "planted: a stair of quarter metres before a quay is named, a slope is not")
	if (rec.get("compounds", []) as Array).any(func(c: Dictionary) -> bool: return c.has("mound")):
		_ok("P15", sunk(d, rec, func(_p: Vector2) -> float: return float(rec["ground_y"])).size() > 0, "planted: a castle on the town's own level is named")
	_ok("P16", hidden(d, rec, func(_d: RegionDesign, p: Vector2) -> bool: return p.distance_to(rec["pos"]) < 90.0).size() == 1 and hidden(d, rec, func(_d: RegionDesign, _p: Vector2) -> bool: return true).size() == 1, "planted: high grass before a town is named, and a country shorn bare")
	var r19 := rec.duplicate()
	r19["compounds"] = []
	r19["tier"] = "city"
	_ok("P18", sunk(d, r19, func(p: Vector2) -> float: return d.sample_height(p.x, p.y)).size() == 1, "planted: a city without its castle is named")
	var old_run: Array = range(20).map(func(k9: int) -> Dictionary: return {"ring": 2, "type": "wall_ashlar", "gate": false, "pos": (rec["pos"] as Vector2) + Vector2(3000.0 + float(k9) * 4.0, 0.0), "dir": Vector2(0, 1), "sx": 1.0})
	var r17 := {"name": "planted", "walls": old_run, "streets": rec["streets"]}
	var r18 := {"name": "planted", "walls": old_run.slice(0, 8) + old_run.slice(12), "streets": rec["streets"]}
	_ok("P17", torn(r17).size() == 2 and torn(r18).size() == 4, "planted: a hole in an old wall is named")
	var forked := false
	for ra: Dictionary in d.plan["roads"]:           # any fork of three long roads, a gate on two of them
		var j0: Vector2 = (ra["points"] as PackedVector2Array)[0]
		var arms: Array = []
		for rb: Dictionary in d.plan["roads"]:
			var wb: PackedVector2Array = (rb["points"] as PackedVector2Array).duplicate()
			if wb[wb.size() - 1].distance_to(j0) < 0.5:
				wb.reverse()
			if wb[0].distance_to(j0) < 0.5 and SettlementPlanner.poly_len(wb) > 60.0:
				arms.append(wb)
		if arms.size() < 3:
			continue
		var r11 := {"name": "planted", "pos": SettlementPlanner.poly_at(arms[2], 50.0)[0], "walls": [0, 1].map(func(k8: int) -> Dictionary: return {"gate": true, "side": "gate", "pos": SettlementPlanner.poly_at(arms[k8], 14.0)[0]})}
		if (r11["walls"] as Array).any(func(w8: Dictionary) -> bool: return (w8["pos"] as Vector2).distance_to(r11["pos"]) <= j0.distance_to(r11["pos"])):
			continue
		forked = true
		_ok("P11", forks(d, r11).size() > 0, "planted: two gates before a fork are named")
		break
	if not forked:
		print("     no fork in this country to plant two gates at")
	var yards := (rec[TownQuarters.KEY] as Array).filter(func(q: Dictionary) -> bool: return (q["poly"] as PackedVector2Array).size() > 2 and String(q["by"]) == "")
	var mid := SettlementCity.poly_mid(yards[0]["poly"])
	var was := d.site_pads.duplicate()
	var holes_were := holes(d, rec).size()
	d.site_pads.append_array([mid.x, mid.y, 0.8, snappedf(d.sample_height(mid.x, mid.y), 0.25) - 0.5, -1.0, 0.0, 0.0, 0.5])      # laid last, as whatever digs one is
	d.index_site_pads()
	_ok("P8", holes(d, rec).size() > holes_were, "planted: a hole in a yard is named")
	d.site_pads = was
	d.index_site_pads()
	_ok("P4", straight(r5).size() > 0, "planted: a way like a ruler is named")
