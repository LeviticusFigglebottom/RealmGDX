class_name TownQuarters
extends RefCounted

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")

## A town, a city or a realm's seat of quarters (docs/cloud/TOWNS_PLAN.md; RegionSwitch.TOWNED): nine to sixteen houses to each, some round
## its one common thing, the rest wall to wall along the ways to the next. WHICH quarters a place of its size, purse and trade has and what each is made of stands in
## lands/quarters.json (`sizes`, `quarters`, `peoples`); where a quarter looks for its ground and how large that is in
## lands/quarter_ground.json (`town_grounds`). The square is the market's ground, a close or a castle that of its own quarter; every other
## gets a yard of the form its use gives it, its houses the yard's own walls. A back lane goes round from quarter to quarter, and each has
## its way to the nearest great street (`net`). Round it all goes the town's edge (`edge`): its wall, or the line of an old one, with a gate
## where a great way crosses it.
## A quarter in the record (rec["town_quarters"]): {id, kind, label, people, common: {type, pos, dir, first}, poly, rect, houses: [building ids],
## works: [types]}; a building says `in_quarter` and `quarter_kind`.

const KEY := "town_quarters"
const PER := 13.0                      # the buildings of a quarter
const LANE := 1.5
const BACK := 1.7                      # half the back lane: two who meet with a load
const WIND := Vector2(0.866, -0.5)      # where the usual wind blows to (WeatherClimateSim: from 240 degrees)
const APART := 22.0                    # two yards' rims: a row of houses to each, and their gardens between
const MOST := 16
const GREAT_N := 200                   # the houses of a great realm's capital: it has outgrown a wall, and keeps it (old_line)
const OLD_SHARE := 0.5                 # what lies so near the middle lies within that wall,
const OLD_ROW_M := 14.0                # ... with a row of houses and their yards to it,
const OLD_HALF_M := 2.6                # ... and nobody builds against it
const FEW := 6                         # fewer houses than that round a yard are no quarter
const BRIDGE_M := 175.0                 # a bridge so near the middle is the town's own,
const OVER_M := 34.0                    # ... and so far beyond it lies the yard of the quarter there,
const WALL_BY_M := 13.0                # between any other yard and the water, where the wall goes, with a gate in it
const QUAY_M := 3.0                    # between a landing's ground and the water
const BANK_M := 135.0                   # a town so near the river reaches down to it
const GARDEN_M := 13.0
const ROUND := 9                       # and of them round the yard itself
const OUTSIDE := ["industry", "poor"]    # what stinks and who has nothing: before the gate
const K_PICK := 7301
const K_SIDE := 7302

## Planted for the tests: the town as it was, one square and loose lanes.
static var tool_off := false


static func on(design: RegionDesign, r: Dictionary, tier: String) -> bool:
	return not tool_off and design.country_rev >= RegionSwitch.TOWNED and r.has("town_grounds") and r.has("quarters") and not tier in ["farmstead", "hamlet", "village"]


static func ground_of(r: Dictionary, kind: String) -> Dictionary:
	var all: Dictionary = r["town_grounds"]
	return all.get(kind, all["default"])


## The quarters of a place for `total` buildings: what no such place is without, its niche, then what its purse asks for.
static func pick(r: Dictionary, pf: Dictionary, tier: String, seat: String, culture: String, lie: Dictionary, reason: String, total: int, s: int, ent: int) -> Array:
	var size := "town" if tier == "town" else ("seat" if seat == "great" else "city")
	var t := Quarter.table()
	var row: Dictionary = t["sizes"][size]
	var n := clampi(int(roundf(float(total) / PER)), 4, 14 if total < GREAT_N else 18)      # by its houses, not by a number of quarters (the lead, 30 December)
	var kinds: Array = []
	var add := func(k: Variant) -> void:
		if kinds.size() < n and not kinds.has(k) and k != "homes" and k != "":      # who only lives there belongs to a quarter with a name
			kinds.append(k)
	var words := Quarter.plan_words()
	add.call("market")
	if seat != "":
		add.call(words["seat"])
	for k1: Variant in (r["town_whys"].get(reason, {}) as Dictionary).get("quarters", []):      # why it is there is what one sees of it first
		add.call(k1)
	var niche := String(Quarter.hamlet_kind(r, pf, culture, lie, s, ent).get("kind", ""))
	if ((t["quarters"].get(niche, {}) as Dictionary).get("sizes", []) as Array).has("town"):
		add.call(niche)
	add.call(words["road"])
	add.call("old_core")
	var purse: Array = (t["by_wealth"] as Dictionary).get(str(clampi(int(pf["wealth"]), 0, 3)), [])
	var rest: Array = []
	for k0: Variant in (row["always"] as Array) + (row["some"] as Array):
		if not rest.has(k0) and k0 != words["seat"]:
			rest.append(k0)
	var lots := {}
	for i in rest.size():                   # what no city is without, then what its purse asks for, the rest by the lot
		lots[rest[i]] = RealmRng.draw_f01(s, ent, K_PICK, i) + (0.0 if (row["always"] as Array).has(rest[i]) else 0.6) - (0.35 if purse.has(rest[i]) else 0.0)
	rest.sort_custom(func(a: Variant, b: Variant) -> bool: return lots[a] < lots[b])
	for k: Variant in rest:
		add.call(k)
	var out: Array = []
	for i2 in kinds.size():
		var q := Quarter.kind_of(r, String(kinds[i2]), culture)
		q["kind"] = String(kinds[i2])
		q["id"] = "t%d" % i2
		q["works"] = []
		out.append(q)
	return out


## What a quarter is not without and the place's own list lacks, as works; each building of the list answers for one quarter.
static func lacking(r: Dictionary, qs: Array, work: Array) -> Array:
	var fps: Dictionary = r["footprints"]
	var used := {}
	var out: Array = []
	for q: Dictionary in qs:
		for row: Array in q.get("must", []):
			var got := -1
			for i in work.size():
				if got < 0 and not used.has(i) and row.has(String(work[i]["type"])):
					got = i
			if got >= 0:
				used[got] = true
				continue
			for t: Variant in row:
				if fps.has(String(t)):
					out.append({"type": String(t), "role": "work", "own": true})
					break
	return out


## Whose each work is: first what a quarter must have, then what it may, the one with the fewest first; `w["q"]` names it.
static func assign(qs: Array, work: Array) -> void:
	for step in 2:
		for q: Dictionary in qs:
			for row: Array in (q.get("must", []) if step == 0 else []):
				for w: Dictionary in work:
					if not w.has("q") and row.has(String(w["type"])):
						_give(q, w)
						break
		if step == 0:
			continue
		for w2: Dictionary in work:
			if w2.has("q"):
				continue
			var best := {}
			for q2: Dictionary in qs:
				var may: Array = (q2.get("may", []) as Array) + (q2.get("may+", []) as Array)
				var must := (q2.get("must", []) as Array).any(func(row2: Array) -> bool: return row2.has(String(w2["type"])))
				if (must or may.has(String(w2["type"]))) and (q2["works"] as Array).size() < 6 and (best.is_empty() or (q2["works"] as Array).size() < (best["works"] as Array).size()):
					best = q2
			if not best.is_empty():
				_give(best, w2)


static func _give(q: Dictionary, w: Dictionary) -> void:
	w["q"] = q["id"]
	(q["works"] as Array).append(String(w["type"]))


## How much ground the yards ask for beside the houses' own, in square metres.
static func area(r: Dictionary, qs: Array) -> float:
	var out := 0.0
	for q: Dictionary in qs:
		if not ground_of(r, q["kind"]).has("half"):
			continue
		var h := half(r, q)
		out += (h.x + 3.0) * (h.y + 3.0) * 4.0
	return out


## The first wall of a great capital, round what lies about its middle; every yard is wholly within it or without. Its line is nobody's ground
## from now on (SettlementCity._ring_of raises it when the houses stand). Empty where it would hold nearly all of the town.
static func old_line(b: SettlementCity.Build, qs: Array, closes: Array, middle: Rect2, reach: float) -> PackedVector2Array:
	var g := b.g
	var yards: Array[PackedVector2Array] = []
	for q: Dictionary in qs:
		if q.has("rect") and not q.has("by"):
			yards.append(q["poly"])
	for cp: Dictionary in closes:
		yards.append(cp["rim"] if cp.has("rim") else _corners(cp["rect"]))
	var pts := _corners(middle)
	var within := {}
	for i in yards.size():
		if SettlementCity.poly_mid(yards[i]).distance_to(g.c) < reach * OLD_SHARE:
			within[i] = true
			pts.append_array(yards[i])
	var line := PackedVector2Array()
	for _more in yards.size() + 1:
		line = SettlementCity.hull(g, pts, OLD_ROW_M)
		var cut := -1
		for i2 in yards.size():
			if cut < 0 and not within.has(i2) and not Geometry2D.intersect_polygons(line, grown(yards[i2], OLD_HALF_M + 2.0)).is_empty():
				cut = i2
		if cut < 0:
			break
		within[cut] = true
		pts.append_array(yards[cut])
	if within.size() * 4 > yards.size() * 3:
		return PackedVector2Array()
	keep_line(g, line)
	return line


## Nobody builds on the line of a wall that stands, or stood, here.
static func keep_line(g: SettlementCity.Ground, line: PackedVector2Array) -> void:
	for k in line.size():
		var a := line[k]
		var c := line[(k + 1) % line.size()]
		var n := maxi(1, int(ceilf(a.distance_to(c) / OLD_HALF_M)))
		for s in n:
			var p := a.lerp(c, float(s) / float(n))
			g.take(Rect2(p - Vector2(OLD_HALF_M, OLD_HALF_M), Vector2(OLD_HALF_M, OLD_HALF_M) * 2.0))


static func _corners(rc: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)])


## The first of its common things that is no work of the shore; what it is laid out for.
static func thing(q: Dictionary) -> String:
	for t: Variant in q.get("common", []):
		if String(t) != "jetty":
			return String(t)
	return "village_well"


const QUAY_WATER_M := 50.0             # a landing's middle lies no farther than this from its water
const INLAND: Array[String] = ["stores", "craft", "posting_yard", "farmyard"]      # what a town has in a landing's stead

static func half(r: Dictionary, q: Dictionary) -> Vector2:
	var ru := ground_of(r, q["kind"])
	var a: Array = ru.get("half", ground_of(r, "")["half"])
	var h := SettlementCity._square_half(thing(q), 0)
	return Vector2(clampf(h.x + 3.0, float(a[0]), 16.0), clampf(h.y + 3.0, float(a[1]), 14.0))


## The grounds, one after another; `laid` are the town's own yards (its square, its closes) which some quarters have as theirs.
## Each says why it lies where it lies (`why`).
static func lay(b: SettlementCity.Build, qs: Array, laid: Dictionary, districts: Array, reach: float, arms: Array, first: Vector2, wealth: int, culture: String, tier: String, s: int, ent: int) -> void:
	var g := b.g
	var cx := g.cx
	var taken: Array = []                  # [middle, how far it reaches]
	for id: String in laid:
		taken.append([(laid[id] as Rect2).get_center(), ((laid[id] as Rect2).size.x + (laid[id] as Rect2).size.y) * 0.25])
	var given := {}
	for q: Dictionary in qs:
		for id2: Variant in ground_of(b.r, q["kind"]).get("by", []):
			if not q.has("rect") and laid.has(id2) and not given.has(id2):
				given[id2] = true
				q["rect"] = laid[id2]
				q["by"] = id2
				q["why"] = "centre" if String(id2) == "square" else "height"
	for more: Array in Quarter.plan_words()["compounds"]:      # a yard the plan lays anyway is a quarter, asked for or not
		if laid.has(more[0]) and not given.has(more[0]):
			var q3 := Quarter.kind_of(b.r, String(more[1]), culture)
			q3.merge({"kind": more[1], "id": "t%d" % qs.size(), "works": [], "rect": laid[more[0]], "by": more[0], "why": "height"}, true)
			var spare := qs.filter(func(o: Dictionary) -> bool: return String(o["kind"]) == String(more[1]) and not o.has("rect"))
			if spare.is_empty():
				qs.append(q3)
	var over := {}
	for k: String in (Quarter.plan_words()["over_river"] if g.lie.has("over_at") else []):
		for q4: Dictionary in qs:
			if over.is_empty() and not q4.has("rect") and String(q4["kind"]) == k:
				over = q4
	for n in qs.size():
		var q2: Dictionary = qs[n]
		if q2.has("rect"):
			continue
		var ru := ground_of(b.r, q2["kind"])
		if ru.has("common"):               # what a town's ground of this kind stands for, where a village has less
			q2["common"] = ru["common"]
		if not ru.has("half"):
			cx.miss("quarter_" + String(q2["kind"]))
			continue
		var at := {}
		var aim := _aim(g, ru["aim"], taken, reach, arms, first)
		if is_same(q2, over):
			aim = [g.lie["over_at"], "bridge"]
			q2["over"] = true
		for relief: float in [2.5, 4.0]:
			if at.is_empty():
				at = _site(g, half(b.r, q2), String(ru.get("form", "court")), aim[0], taken, relief, s, ent * 64 + n)
		if String(ru.get("form", "")) == "quay" and not at.is_empty() and VillageShape.water_m(cx.design, at["pos"]) > QUAY_WATER_M:
			# The river lies out of a jetty's reach of the town: its boats land elsewhere, and what they bring is kept here.
			for k5: String in INLAND:
				if qs.any(func(o5: Dictionary) -> bool: return String(o5["kind"]) == k5) or not ground_of(b.r, k5).has("half"):
					continue
				var kept := {"id": q2["id"], "works": q2["works"]}
				q2.clear()
				q2.merge(Quarter.kind_of(b.r, k5, culture))
				q2.merge(kept, true)
				ru = ground_of(b.r, k5)
				if ru.has("common"):
					q2["common"] = ru["common"]
				aim = _aim(g, ru["aim"], taken, reach, arms, first)
				at = {}
				for relief2: float in [2.5, 4.0]:
					if at.is_empty():
						at = _site(g, half(b.r, q2), String(ru.get("form", "court")), aim[0], taken, relief2, s, ent * 64 + n)
				break
		if at.is_empty():
			cx.miss("quarter_" + String(q2["kind"]))
			continue
		q2.merge(at)
		q2["why"] = aim[1]
		var h: Vector2 = at["half"]
		taken.append([at["pos"], (h.x + h.y) * 0.5])
		for d: Dictionary in districts:
			if String(d["id"]) == String(ru.get("district", "")):
				d["anchor"] = SettlementPlanner._snap(at["pos"])
		q2["green"] = false
		if String(q2.get("ground", "")) == "":
			q2["ground"] = "DIRT" if wealth < 2 else "GRAVEL"
		MarketPlace.ground(b, q2, tier, wealth, "", float(cx.hm["ground_y"]))
		MarketPlace.take(g, {"poly": grown(q2["poly"], -1.0)})


## Why the town lies where it does, in RegionPlanner._whys' words.
static func why(pf: Dictionary) -> String:
	return String((pf["hamlet"] as Dictionary).get("founded_on", "market"))


## A town on the river goes down to its bank: its ground reaches as far as the water in every direction that meets it.
static func to_water(g: SettlementCity.Ground) -> void:
	for i in g.dirs.size():
		var k := float(g.out_r[i])
		while k < BANK_M:
			var m := VillageShape.water_m(g.cx.design, g.c + g.dirs[i] * k)
			if m < 2.5:
				g.out_r[i] = maxf(g.out_r[i], k)
				break
			k += maxf(m * 0.5, 1.0)


## A city at a ford has grown over its bridge: its ground takes in the far bank where the road comes off it (g.lie `over_at`), if a bridge is near and
## the land there lies as the city does. The river then runs through it.
static func over_bridge(g: SettlementCity.Ground, arms: Array) -> void:
	var gy := float(g.cx.hm["ground_y"])
	for a: Dictionary in arms:
		for br: Dictionary in g.cx.design.plan["bridges"]:
			var at: Vector2 = br["pos"]
			if at.distance_to(g.c) > BRIDGE_M or SettlementPlanner.poly_dist(at, a["points"]) > 3.0:
				continue
			var k := SettlementCity.Build._along(a["points"], at) + float(br["length_m"]) * 0.5 + OVER_M
			if k > SettlementPlanner.poly_len(a["points"]):
				continue
			var over: Vector2 = SettlementPlanner.poly_at(a["points"], k)[0]
			if absf(g.cx.design.sample_height(over.x, over.y) - gy) > 9.0:
				continue
			g.lie["over_at"] = over
			var v := over - g.c
			for i in g.dirs.size():
				var side := absf(g.dirs[i].angle_to(v)) * v.length()      # as far to either hand of the road as a quarter is wide
				if side < 62.0:
					g.out_r[i] = maxf(g.out_r[i], v.length() + 46.0 - side * 0.3)
			return


## Where the river that passes goes, zero where none is near.
static func downstream(design: RegionDesign, c: Vector2) -> Vector2:
	var at := RegionPlan.river_at(design.plan, c.x, c.y)
	if float(at["edge_m"]) > 160.0:
		return Vector2.ZERO
	var pts: PackedVector2Array = design.plan["river"]["points"]
	var sy: PackedFloat32Array = design.plan["river"]["surface_y"]
	var i := clampi(int(at["index"]), 1, pts.size() - 2)
	var d := (pts[i + 1] - pts[i - 1]).normalized()
	return d if sy[i + 1] <= sy[i - 1] else -d


## The point a quarter would have, by the road, the water, the wind and the lie of the land; and which of them it was: [point, why].
static func _aim(g: SettlementCity.Ground, row: Array, taken: Array, reach: float, arms: Array, first: Vector2) -> Array:
	var design := g.cx.design
	var out := reach * float(row[1])
	var how := String(row[0])
	match how:
		"centre":
			return [g.c, how]
		"gate":
			return [g.c + first * out, how]
		"behind":
			return [g.c - first * out, how]
		"trade_gate":
			if arms.size() > 1:
				return [g.c + ((SettlementPlanner.poly_at(arms[1]["points"], 12.0)[0] as Vector2) - g.c).normalized() * out, how]
			return [g.c - first * out, how]
	var flow := downstream(design, g.c)
	var why := how
	if how == "foul":                        # what stinks and burns: below the town's water, else where the wind carries it off
		why = "downstream" if flow != Vector2.ZERO else "downwind"
	var best := -INF
	var at := g.c - first * out
	for d: Vector2 in SettlementPlanner.dodecagon():
		var p := g.c + d * (out if out > 0.0 else reach * 0.75)
		if design.water_at(p.x, p.y) > RegionDesign.NO_WATER:
			continue
		var free := 60.0                   # how far from whoever has his ground already
		for t: Array in taken:
			free = minf(free, p.distance_to(t[0]) - float(t[1]))
		var v := free
		match why:
			"high":                         # the rich and the gods: up the hill and up the wind
				v = design.sample_height(p.x, p.y) * 5.0 + free * 0.5 - d.dot(WIND) * 12.0
			"low":
				v = -design.sample_height(p.x, p.y) * 5.0 + free * 0.5 + d.dot(WIND) * 6.0
			"downwind":
				v = d.dot(WIND) * 45.0 - design.sample_height(p.x, p.y) * 2.0 + free * 0.5
			"downstream":
				v = d.dot(flow) * 45.0 - minf(VillageShape.water_m(design, p), 80.0) * 0.5 + free * 0.4
			"water":
				v = -VillageShape.water_m(design, p) + free * 0.2
		if v > best:
			best = v
			at = p
	return [at, why]


## A yard's outline in its own metres, long side along x, its front to +y: what its use makes of it.
static func outline(form: String, h: Vector2, s: int, key: int) -> PackedVector2Array:
	var j := func(n: int, m: float) -> float: return 1.0 - m * RealmRng.draw_f01(s, key, K_SIDE, n)
	var rows: Array = []
	match form:
		"long":                             # a street that widens: a horse market, a row of workshops, a store street
			rows = [[-1.12, -0.35], [-0.9, -j.call(0, 0.25)], [0.8, -j.call(1, 0.25)], [1.12, -0.2], [1.12, 0.45], [0.85, j.call(2, 0.25)], [-0.95, j.call(3, 0.25)], [-1.12, 0.3]]
		"triangle":                         # where three ways meet
			rows = [[-1.0, 1.0], [-1.05, 0.75], [-0.18, -1.05], [0.2, -1.05], [1.05, 0.7 * j.call(0, 0.4)], [1.0, 1.0]]
		"court":                            # behind an arch: deep and square
			rows = [[-1.0, -1.0], [j.call(0, 0.12), -1.0], [1.0, 1.0], [-j.call(1, 0.12), 1.0]]
		"quay":                             # a strip on the bank
			rows = [[-1.1, -1.0], [1.1, -j.call(0, 0.1)], [1.1, 1.0], [-1.1, j.call(1, 0.1)]]
		"green":                            # grass with the ways round it
			rows = [[-0.75, -1.0], [0.4, -1.1], [1.0, -0.45], [1.05, 0.5], [0.3, 1.0], [-0.8, 0.95], [-1.1, 0.0]]
		"steps":                            # up a slope, narrower at the top
			rows = [[-1.0, 1.0], [-0.62 * j.call(0, 0.2), -1.0], [0.55, -1.0], [1.0, 1.0]]
		_:                                  # crooked: whatever the old houses left
			rows = [[-1.0, -0.7], [0.3, -1.0], [1.0, -0.6 * j.call(0, 0.4)], [0.8, 1.0], [-0.7 * j.call(1, 0.2), 0.9]]
	var out := PackedVector2Array()
	for v: Array in rows:
		out.append(Vector2(float(v[0]) * h.x, float(v[1]) * h.y))
	return out


## The clear, level place nearest `aim` for a yard with a lane round it and houses round that, its long side along the nearest main way.
static func _site(g: SettlementCity.Ground, h: Vector2, form: String, aim: Vector2, taken: Array, relief: float, s: int, key: int) -> Dictionary:
	var best := INF
	var out := {}
	var own := outline(form, h, s, key)
	var r := (h.x + h.y) * 0.5
	var wide := 0.4
	for dx in range(-24, 25):
		for dz in range(-24, 25):
			var p := aim + Vector2(float(dx), float(dz)) * 4.0
			var cost := p.distance_to(aim)
			if form == "quay":                # on the bank itself, wherever along it
				cost = cost * 0.25 + absf(VillageShape.water_m(g.cx.design, p) - h.y - QUAY_M) * 2.0
			if cost >= best or not g.inside(p, minf(h.x, h.y) + 4.0):
				continue
			for t: Array in taken:           # nobody's yard backs on another's without a row of houses to each
				var gap := p.distance_to(t[0]) - r - float(t[1])
				if gap < APART:
					cost += (APART - gap) * 5.0
			if cost >= best:
				continue
			var x := Vector2(1, 0)
			var near := Vector2(0, 1)
			var bd := INF
			for sg: Array in g.segs:
				if int(sg[3]) == -2 and (sg[0] as Vector2).distance_to(sg[1]) > 0.1:
					var q := SettlementCity._near_pt(p, sg[0], sg[1])
					if q.distance_to(p) < bd:
						bd = q.distance_to(p)
						x = ((sg[1] as Vector2) - (sg[0] as Vector2)).normalized()
						near = q - p
			if form == "quay":                # along the water, its back to it
				near = _off_water(g.cx.design, p)
				x = Vector2(near.y, -near.x)
			var y := Vector2(-x.y, x.x)
			if y.dot(near) < 0.0:                # its front to the great way
				y = -y
			var poly := PackedVector2Array()
			for v: Vector2 in own:
				poly.append((p + x * v.x + y * v.y).snapped(Vector2(0.125, 0.125)))
			var rim := grown(poly, wide)
			var bad := false
			for v2: Vector2 in rim:
				bad = bad or not g.inside(v2, 1.0) or form != "quay" and VillageShape.water_m(g.cx.design, v2) < WALL_BY_M
			if bad:
				continue
			for rc: Rect2 in MarketPlace.strips(rim, 3.0, 400.0):
				bad = bad or not g.is_free(rc) or g.street_hit(rc, 0.2)
				if bad:
					break
			if bad:
				continue
			var shut := 0                       # sides no house can stand on
			for k in rim.size():
				var a := rim[k]
				var c := rim[(k + 1) % rim.size()]
				if a.distance_to(c) < 5.0:
					continue
				var mid := (a + c) * 0.5
				var front := mid + (mid - p).normalized() * SettlementCity.ROW_M
				if not g.inside(front, 2.0) or not g.is_free(Rect2(front - Vector2(2, 2), Vector2(4, 4))) or g.street_hit(Rect2(front - Vector2(2, 2), Vector2(4, 4)), 0.5) or not g.cx.dry(Rect2(front - Vector2(4, 4), Vector2(8, 8))):
					shut += 1
			cost += 14.0 * maxf(float(shut) - 0.5, 0.0)
			if cost >= best:
				continue
			var box := box_of(rim)
			if g.cx.level(box, relief) == null:
				continue
			best = cost
			out = {"rect": box_of(poly), "poly": poly, "half": h, "pos": p, "front": y}
	return out


## The way that leads off from the river at `p`.
static func _off_water(design: RegionDesign, p: Vector2) -> Vector2:
	var v := Vector2(VillageShape.water_m(design, p + Vector2(4, 0)) - VillageShape.water_m(design, p - Vector2(4, 0)),
		VillageShape.water_m(design, p + Vector2(0, 4)) - VillageShape.water_m(design, p - Vector2(0, 4)))
	return v.normalized() if v.length() > 0.01 else Vector2(0, 1)


static func grown(poly: PackedVector2Array, m: float) -> PackedVector2Array:
	var all := Geometry2D.offset_polygon(poly, m, Geometry2D.JOIN_MITER)
	return all[0] if not all.is_empty() else poly


## The line outside a seat's own wall, two metres from it; where its people build none (a khan's tents), the line round its ground.
static func rim_of(cp: Dictionary) -> PackedVector2Array:
	if cp.has("mound"):                       # round its mound's foot
		return SeatPlan.foot_of(cp["mound"])
	var out := PackedVector2Array()
	for q: Array in (cp["rule"] as Dictionary)["ring"]:
		out.append((cp["pos"] as Vector2) + SitePlan.turn(int(cp["rot"]), Vector2(float(q[0]), float(q[1]))))
	return grown(out if not out.is_empty() else _corners(cp["rect"]), 2.5)


const UP_MOST_M := 48.0

## A castle on its mound has its own way from the great street to the foot of the ramp before its gate, and nobody builds across it;
## {} where the street passes there, or too far off or behind it.
static func way_up(g: SettlementCity.Ground, cp: Dictionary) -> Dictionary:
	var up: Array = cp["mound"]["ways"][0]
	var foot := (up[0] as Vector2) + (up[1] as Vector2) * (SeatPlan.WAY_FLAT + SeatPlan.way_m(cp["mound"], up) + LANE)
	var to := Vector2.INF
	for sg: Array in g.segs:
		if int(sg[3]) != -2:
			continue
		var n := maxi(int((sg[0] as Vector2).distance_to(sg[1])), 1)
		for k in n + 1:                            # metre by metre: the nearest point of it may lie behind the corner of the mound
			var q := (sg[0] as Vector2).lerp(sg[1], float(k) / float(n))
			if (q - foot).normalized().dot(up[1]) > 0.55 and (not to.is_finite() or q.distance_to(foot) < to.distance_to(foot)):
				to = q
	if not to.is_finite() or to.distance_to(foot) > UP_MOST_M or to.distance_to(foot) < 5.0:
		return {}
	return SettlementCity._lane(PackedVector2Array([to, foot]), 2.0, 1).merged({"whole": true, "way_up": true}, true)


static func lane_round(rim: PackedVector2Array, what: String) -> Dictionary:
	var line := grown(rim, LANE)
	line.append(line[0])
	var st := SettlementCity._lane(line, LANE, 1)
	st["ring_arc"] = true
	st["round"] = what
	st["yard"] = true
	return st


static func box_of(poly: PackedVector2Array) -> Rect2:
	var rc := Rect2(poly[0], Vector2.ZERO)
	for p: Vector2 in poly:
		rc = rc.expand(p)
	return rc


## The way along each yard's houses, within the yard and of its ground; and the lanes between the quarters: [yards' ways, lanes].
static func ways(b: SettlementCity.Build, qs: Array, sq_rect: Rect2) -> Array:
	var g := b.g
	var rings: Array = []
	var links: Array = []
	for q: Dictionary in qs:
		if not q.has("rect") or q.has("by"):
			continue
		var poly: PackedVector2Array = q["poly"]
		var round := grown(poly, -LANE)
		if String(ground_of(b.r, q["kind"]).get("form", "")) == "quay":      # no lane between a quay and its water: there the crane stands
			var off := _off_water(g.cx.design, SettlementCity.poly_mid(poly))
			var wet := 0
			for k0 in round.size():
				if (round[k0] + round[(k0 + 1) % round.size()]).dot(off) < (round[wet] + round[(wet + 1) % round.size()]).dot(off):
					wet = k0
			var land := PackedVector2Array()
			for k1 in round.size():
				land.append(round[(wet + 1 + k1) % round.size()])
			round = land
		else:
			round.append(round[0])
		var st := SettlementCity._lane(round, LANE, 1)
		st["ring_arc"] = true
		st["round"] = String(q["id"])
		st["yard"] = true
		if String(q.get("mat", "")) != "":
			st["pave"] = String(q["mat"])
		rings.append(st)
		var from := Vector2.INF
		var to := Vector2.INF
		for sg: Array in g.segs:
			if int(sg[3]) != -2:
				continue
			for k in poly.size():
				for f: float in [0.0, 0.5]:      # out of a corner or the middle of a side
					var p := poly[k].lerp(poly[(k + 1) % poly.size()], f)
					var at := SettlementCity._near_pt(p, sg[0], sg[1])
					if not to.is_finite() or at.distance_to(p) < to.distance_to(from) - 0.5:
						to = at
						from = p
		if not to.is_finite() or to.distance_to(from) > 60.0 or to.distance_to(from) < 2.0:
			continue
		var d := (to - from).normalized()
		var lane := SettlementCity._lane(PackedVector2Array([from - d * 1.5, from.lerp(to, 0.5), to]), LANE, 1)
		lane["leads"] = String(q["id"])
		links.append(lane)
		q["gate_at"] = [from + d * minf(2.5, from.distance_to(to) * 0.5), d]
	links.append_array(net(g, qs, sq_rect))
	return [rings, links]


## The back lane: round the town from quarter to quarter, and on round where no quarter lies, so that no lane runs out into the grass.
static func net(g: SettlementCity.Ground, qs: Array, sq_rect: Rect2) -> Array:
	var knots: Array = []                  # [angle, how far out]
	var core := sq_rect.size.length() * 0.5 + 9.0
	var sum := 0.0
	for q: Dictionary in qs:
		if not q.has("rect") or q.has("over"):      # (over the river there is only the bridge)
			continue
		var v: Vector2 = (q["rect"] as Rect2).get_center() - g.c
		if v.length() > core:
			knots.append([v.angle(), v.length()])
			sum += v.length()
	if knots.size() < 2:
		return []
	knots.sort()
	var mean := sum / float(knots.size())
	var out: Array = []
	for i in knots.size():
		var a: Array = knots[i]
		var z: Array = knots[(i + 1) % knots.size()]
		var turn := fposmod(float(z[0]) - float(a[0]), TAU)
		if turn < 0.12:
			continue
		var n := maxi(3, int(ceilf(turn * mean / 7.0)))
		var line := PackedVector2Array()
		for k in n + 1:
			var f := float(k) / float(n)
			var r := lerpf(float(a[1]), float(z[1]), smoothstep(0.0, 1.0, f))
			if turn > 1.3:                   # a wide gap: it goes the way the ring goes
				r = lerpf(r, mean, sin(f * PI))
			var ang := float(a[0]) + turn * f
			r = maxf(minf(r, g.radius_at(g.c + Vector2.from_angle(ang)) - 11.0), core)
			line.append((g.c + Vector2.from_angle(ang) * r).snapped(Vector2(0.125, 0.125)))
		for q2: Dictionary in qs:              # round a close, not through it
			if not q2.has("by") or String(q2["by"]) == "square":
				continue
			var rc := (q2["rect"] as Rect2).grow(LANE)
			for k2 in line.size():
				if rc.has_point(line[k2]):
					line[k2] = _out_of(rc, line[k2], g.c)
		var lane := SettlementCity._lane(line, BACK, 1)
		lane["back"] = true
		out.append(lane)
	return out


## The nearest place on the rim of `rc`, rather not on the side that looks to `c`.
static func _out_of(rc: Rect2, p: Vector2, c: Vector2) -> Vector2:
	var best := INF
	var at := p
	for q: Vector2 in [Vector2(rc.position.x, p.y), Vector2(rc.end.x, p.y), Vector2(p.x, rc.position.y), Vector2(p.x, rc.end.y)]:
		var cost := q.distance_to(p) - q.distance_to(c) * 0.2
		if cost < best:
			best = cost
			at = q
	return at


## What a lane ends at: each yard.
static func rims(qs: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for q: Dictionary in qs:
		if q.has("poly") and not q.has("by"):
			out.append(grown(q["poly"], -1.0))
	return out


## What a town has round it: its wall, the line of an old one, a ditch or no more than its gardens.
static func edge_kind(tier: String, seat: String, wealth: int, s: int, ent: int) -> String:
	if tier != "town" or seat != "":
		return "wall"                          # a city, and whoever has a lord, keeps its wall up
	var lot := RealmRng.draw_f01(s, ent, K_PICK, 90) + 0.25 * float(wealth - 2)
	return "wall" if lot > 0.8 else ("old_wall" if lot > 0.4 else ("ditch" if lot > 0.1 else "gardens"))


## The town's edge where it has no wall: the line an old one had, a ditch or its gardens, round all that belongs inside, with its gates.
static func edge(b: SettlementCity.Build, ms: Array, kind: String, qs: Array) -> Dictionary:
	var pts := within(b, qs.filter(func(q: Dictionary) -> bool: return not OUTSIDE.has(String(q["kind"]))))
	for h: Dictionary in b.buildings:
		if String(h.get("quarter_kind", "")) in OUTSIDE or String(h.get("district", "")) == "outside":
			continue
		for rc: Rect2 in SettlementCity.foot_of(h, 0.0):
			for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y)]:
				pts.append(p)
	if pts.size() < 3:
		return {}
	var line := SettlementCity.hull(b.g, pts, 7.0)
	var gates: Array = []
	for m: Dictionary in ms:
		for x: Array in SettlementCity.crossings(line, m["points"]):
			if gates.all(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(x[0]) > 9.0):
				gates.append([x[0], x[2]])
	return {"kind": kind, "poly": line, "gates": gates}


## The garden behind each house, as deep as the ground behind it is nobody's: [{of (house id), poly}]. `line`: what they stay within.
static func gardens(b: SettlementCity.Build, qs: Array, line: PackedVector2Array) -> Array:
	var held := {}
	var hold := func(p: Vector2) -> void: held[Vector2i(p.floor())] = true
	for st: Dictionary in b.streets:
		var pts: PackedVector2Array = st["points"]
		var hw := float(st["half_width"]) + 0.6
		for i in range(1, pts.size()):
			var n := maxi(1, int(ceilf(pts[i - 1].distance_to(pts[i]))))
			var side := (pts[i] - pts[i - 1]).normalized().orthogonal()
			for k in n + 1:
				var o := -hw
				while o <= hw:
					hold.call(pts[i - 1].lerp(pts[i], float(k) / float(n)) + side * o)
					o += 0.8
	for h: Dictionary in b.buildings:
		var hf := SettlementPlanner.own_half(h)
		var x := -hf.x
		while x <= hf.x:
			var z := -hf.y
			while z <= hf.y:
				hold.call((h["pos"] as Vector2) + SettlementPlanner.in_world(h, Vector2(x, z)))
				z += 0.8
			x += 0.8
	for q: Dictionary in qs:
		if q.has("rect"):
			var rc := (q["rect"] as Rect2).grow(1.0)
			var poly: PackedVector2Array = q["poly"] if q.has("poly") and not q.has("by") else PackedVector2Array()
			for x2 in int(rc.size.x) + 1:
				for z2 in int(rc.size.y) + 1:
					var p := rc.position + Vector2(x2, z2)
					if poly.is_empty() or Geometry2D.is_point_in_polygon(p, poly):
						hold.call(p)
	var out: Array = []
	for h2: Dictionary in b.buildings:
		if String(h2.get("compound", "")) != "" or String(h2.get("role", "")) == "landmark":
			continue
		var hf2 := SettlementPlanner.own_half(h2)
		var deep := 0.0
		while deep < GARDEN_M:
			var free := true
			var x3 := -hf2.x + 0.3
			while x3 <= hf2.x - 0.3 and free:
				var at := (h2["pos"] as Vector2) + SettlementPlanner.in_world(h2, Vector2(x3, -hf2.y - 1.6 - deep))
				free = not held.has(Vector2i(at.floor())) and (line.is_empty() or String(h2.get("district", "")) == "outside" or Geometry2D.is_point_in_polygon(at, line)) and b.g.cx.design.water_at(at.x, at.y) <= b.g.cx.design.sample_height(at.x, at.y)
				x3 += 0.7
			if not free:
				break
			deep += 1.0
		if deep < 3.0:
			continue
		var poly2 := PackedVector2Array()
		for c: Vector2 in [Vector2(-hf2.x, -hf2.y), Vector2(hf2.x, -hf2.y), Vector2(hf2.x, -hf2.y - deep), Vector2(-hf2.x, -hf2.y - deep)]:
			poly2.append((h2["pos"] as Vector2) + SettlementPlanner.in_world(h2, c))
		out.append({"of": String(h2["id"]), "poly": poly2})
		var x4 := -hf2.x
		while x4 <= hf2.x:
			for k4 in int(deep) + 1:
				hold.call((h2["pos"] as Vector2) + SettlementPlanner.in_world(h2, Vector2(x4, -hf2.y - 0.5 - float(k4))))
			x4 += 0.7
	return out


const BED_HALF := 0.85                  # a garden's bed: so wide to either side of its middle,
const BED_LONG := 2.5                   # so long, then a step's room to the next
const BED_FROM := 2.6                   # the first so far behind the house: there its things lean against the wall
const TREE_ROOM := 3.4                  # at a deep garden's end its tree, with a seat round it

## What grows in the gardens: dug beds in rows to either side of a trodden path that runs from the house to the end, where a tree
## stands in a deep one. Each garden learns its `beds` ([middle, along, half length]) and, with a tree, `tree` (how far behind the house).
static func beds(b: SettlementCity.Build, grounds: Array) -> Array:
	var cx := b.g.cx
	var of := {}
	for h: Dictionary in b.buildings:
		of[String(h["id"])] = h
	for g: Dictionary in grounds:
		var poly: PackedVector2Array = g["poly"]
		var deep := poly[1].distance_to(poly[2])
		var wide := poly[0].distance_to(poly[1]) * 0.5 - 0.9          # inside its fence
		var end := deep - 0.9
		if deep > BED_FROM + BED_LONG + TREE_ROOM + 0.9:
			g["tree"] = deep - TREE_ROOM
			end = deep - TREE_ROOM - 0.4
		g["beds"] = []
		if end - BED_FROM < 1.6 or wide < 0.65 + BED_HALF:
			continue
		var back := (poly[2] - poly[1]).normalized()
		var side := (poly[1] - poly[0]).normalized()
		var wall := (poly[0] + poly[1]) * 0.5
		var lay := func(p: Vector2, r: float, mat: int) -> void:
			SettlementPlanner._pad(cx, String((of[String(g["of"])] as Dictionary)["group"]), PackedFloat64Array([p.x, p.y, r, cx.lay_y(p), float(mat) + RegionPageField.LAND, 0.0, 0.0, 0.5]))
		var k := 1.4
		var narrow := wide < 0.6 + BED_HALF * 2.0           # room for one row: the path runs along the fence
		if narrow:
			wall -= side * (wide - 0.5)
		while k <= end:                                     # the path
			lay.call(wall + back * k, 0.5, F.Mat.DIRT)
			k += 0.7
		var rows := 1 if narrow else mini(int((wide - 0.6 + 0.5) / (BED_HALF * 2.0 + 0.5)), 2)
		for s: float in ([1.0] if narrow else [-1.0, 1.0]):
			for i in rows:
				var v := BED_FROM
				while v + 1.6 <= end:
					var half := minf(BED_LONG, end - v) * 0.5
					var mid := wall + side * s * (0.6 + BED_HALF + float(i) * (BED_HALF * 2.0 + 0.5)) + back * (v + half)
					var u := -half + BED_HALF
					while u <= half - BED_HALF + 0.01:
						lay.call(mid + back * u, BED_HALF, F.Mat.SOIL)
						u += 0.5
					(g["beds"] as Array).append([mid, back, half])
					v += BED_LONG + 0.6
	return grounds


## From every quay a jetty out to where a boat floats, and its way down to it, before anybody builds across it.
static func jetties(b: SettlementCity.Build, qs: Array, gy: float) -> void:
	for q: Dictionary in qs:
		if q.has("rect") and not q.has("by") and String(ground_of(b.r, q["kind"]).get("form", "")) == "quay":
			var mid := SettlementCity.poly_mid(q["poly"])
			q["jetty"] = Quarter.jetty(b, {"poly": q["poly"], "open": -_off_water(b.g.cx.design, mid)}, gy)
			if not (q["jetty"] as Dictionary).is_empty():
				q["jetty"]["id"] = "%s_%s_jetty" % [b.sid, q["id"]]
			_to_the_bank(b, q, -_off_water(b.g.cx.design, mid), gy)


const HOLE_STEP := 0.75
const HOLE_M := 0.2

## The pits in the yards of a town: places lower than all the ground three metres round them, where a lane's laying and a yard's lapped over
## each other. [the place, how high the lowest of its rim is, the yard]
static func holes(d: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	for q: Dictionary in rec.get(KEY, []):
		var poly: PackedVector2Array = q["poly"]
		if poly.size() < 3:
			continue
		var rc := Rect2(poly[0], Vector2.ZERO)
		for p0 in poly:
			rc = rc.expand(p0)
		var h := {}                                       # the ground on a grid, each place read once
		var at := func(c: Vector2i) -> float:
			if not h.has(c):
				h[c] = d.sample_height(rc.position.x + float(c.x) * HOLE_STEP, rc.position.y + float(c.y) * HOLE_STEP)
			return h[c]
		for j in range(1, int(rc.size.y / HOLE_STEP)):
			for i in range(1, int(rc.size.x / HOLE_STEP)):
				var p := rc.position + Vector2(i, j) * HOLE_STEP
				if not Geometry2D.is_point_in_polygon(p, poly):
					continue
				var own: float = at.call(Vector2i(i, j))
				var rim := INF
				for o: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]:
					rim = minf(rim, at.call(Vector2i(i, j) + o))
					if rim - own < HOLE_M:
						break
				if rim - own >= HOLE_M:
					out.append([p, rim, q])
	return out


## The pads that fill them, with the yard's own ground.
static func fill(d: RegionDesign, rec: Dictionary) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for h: Array in holes(d, rec):
		var name := String((h[2] as Dictionary).get("ground", ""))
		out.append_array([(h[0] as Vector2).x, (h[0] as Vector2).y, 0.8, snappedf(float(h[1]), 0.25), float(F.Mat.get(name, F.Mat.DIRT)), 0.0, 0.0, 0.5])
	return out


const QUAY_FULL_M := 15.0                # so far off its water a quay is paved down to it in its whole width;
const BANK_MOST_M := 40.0              # farther off a cart's way of BANK_WAY_M to either side of the middle goes down
const BANK_WAY_M := 5.0

## A quay is paved down to the water: the strip of meadow and reeds between its yard and the bank is laid with the yard's own stones.
static func _to_the_bank(b: SettlementCity.Build, q: Dictionary, out: Vector2, gy: float) -> void:
	var cx := b.g.cx
	var d := cx.design
	var poly: PackedVector2Array = q["poly"]
	var mid := SettlementCity.poly_mid(poly)
	var x := Vector2(-out.y, out.x)
	var wide := 0.0
	for p in poly:
		wide = maxf(wide, absf((p - mid).dot(x)))
	var bank := PackedVector2Array()
	var jt: Dictionary = q.get("jetty", {})
	var has_deck := not jt.is_empty()
	var foot: Vector2 = (jt["pos"] as Vector2) - (jt["dir"] as Vector2) * float(jt["half_len"]) if has_deck else Vector2.ZERO
	var deck := float(jt["deck_y"]) if has_deck else 0.0
	var u := -wide + 1.0
	while u <= wide - 1.0:
		var at := mid + x * u
		u += 1.0
		if not Geometry2D.is_point_in_polygon(at, poly):
			continue
		var k := 0.0
		while Geometry2D.is_point_in_polygon(at + out * k, poly):
			k += 0.5
		var strip := PackedVector2Array()
		while strip.size() <= int(BANK_MOST_M) and VillageShape.water_m(d, at + out * k) > 1.2:
			strip.append((at + out * k).snapped(Vector2(0.25, 0.25)))
			k += 1.0
		if strip.size() > int(BANK_MOST_M if absf((at - mid).dot(x)) <= BANK_WAY_M else QUAY_FULL_M):
			continue                                   # the water lies too far off here
		if strip.is_empty():                           # the yard itself comes to the water
			bank.append(at + out * k)
		var rim := MarketPlace._y(cx, at, gy)          # one slope from the yard to the bank, graded as the streets are: as discs at heights
		for i in strip.size():                         # of their own it lay in steps of a quarter metre with weeds on every riser
			var p2 := strip[i]
			var y := lerpf(rim, cx.lay_y(p2), minf(float(i + 1) / 6.0, 1.0))
			if has_deck:                               # ... and it meets the jetty's boards at their own height
				var fall := Quarter.WAY_FALL * maxf(p2.distance_to(foot) - 2.0, 0.0)
				y = clampf(y, deck - fall, deck + fall)
			SettlementPlanner._pad(cx, SettlementPlanner._group(cx, p2, 0, 0.0), PackedFloat64Array([p2.x, p2.y, 1.75, y, float(F.Mat.get(String(q["ground"]), F.Mat.FLAG)) + RegionPageField.LAND, 0.0, 0.0, 1.5]))
		if not strip.is_empty():
			b.g.take(Rect2(strip[0], Vector2.ZERO).expand(strip[-1]).grow(0.5))
			bank.append(strip[-1])
	q["bank"] = bank


## The homes round each yard, up to nine houses with its works; how many were raised.
static func homes(b: SettlementCity.Build, qs: Array, most: int, trade: Dictionary, spread: float) -> int:
	var made := 0
	for q: Dictionary in qs:
		if not q.has("rect") or q.has("by"):
			continue
		var have := b.buildings.filter(func(h: Dictionary) -> bool: return String(b.streets[int(h["street"])].get("round", "")) == String(q["id"])).size()
		made += b.fill_homes(clampi(ROUND - have, 0, most - made), trade, spread, String(q["id"]))
	return made


## Its common thing in the middle, what else stands there beside it; the pieces, numbered on from `pieces`.
static func furnish(b: SettlementCity.Build, qs: Array, pieces: Array, gy: float) -> void:
	for q: Dictionary in qs:
		if not q.has("rect") or q.has("by"):
			continue
		var st := MarketPlace.Stand.new()
		st.b = b
		st.gy = gy
		st.from = pieces.size()
		st.sp = q
		for s0: Dictionary in b.streets:
			if not s0.has("court"):
				st.lanes.append([s0["points"], float(s0["half_width"])])
		st.look_near()
		var dir: Vector2 = q["front"]
		if String(ground_of(b.r, q["kind"]).get("form", "")) == "quay":      # what works at the water looks out over it
			dir = -dir
		var stood := ""
		for t: Variant in q["common"]:
			if String(t) == "jetty":
				continue
			if stood == "":
				var mid: Vector2 = SettlementCity.poly_mid(q["poly"])
				if String(ground_of(b.r, q["kind"]).get("form", "")) == "quay":      # its jib over the bank
					mid = _at_the_edge(st, String(t), mid, dir)
				if not mid.is_finite() or not st.can(String(t), mid, dir, 0.3, 0.5):
					mid = MarketPlace._open_middle(st, String(t), dir)
				if mid.is_finite():
					st.put(String(t), mid, dir, "quarter")
					stood = String(t)
					q["common_at"] = {"type": stood, "pos": st.pieces[0]["pos"], "rot": st.pieces[0]["rot"], "dir": dir, "first": stood == thing(q)}
			else:
				MarketPlace._by_piece(st, String(t), st.pieces.map(func(o: Dictionary) -> String: return String(o["type"])))
		pieces.append_array(st.pieces)


## On a quay, near its middle, as far to the water as a thing of this kind can stand.
static func _at_the_edge(st: MarketPlace.Stand, type: String, mid: Vector2, dir: Vector2) -> Vector2:
	var x := Vector2(dir.y, -dir.x)
	for step in 40:
		var out := mid + x * (float(step + 1 >> 1) * 0.5 * (1.0 if step % 2 == 0 else -1.0))
		var y := 8.0
		while y > -3.0:
			if st.can(type, out + dir * y, dir, 0.3, 0.3):
				return out + dir * y
			y -= 0.25
	return Vector2.INF


## What a town's wall goes round besides its houses: every quarter's yard, and at a quay the water itself, so that the wall ends at the bank to
## either side of the landing and never stands between it and the boats.
static func within(b: SettlementCity.Build, qs: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Dictionary in qs:
		if not q.has("poly") or q.has("by"):
			continue
		var poly: PackedVector2Array = q["poly"]
		out.append_array(poly)
		if String(ground_of(b.r, q["kind"]).get("form", "")) != "quay":
			continue
		var mid := SettlementCity.poly_mid(poly)
		var to := -_off_water(b.g.cx.design, mid)
		var x := Vector2(to.y, -to.x)
		for p: Vector2 in poly:
			if (p - mid).dot(to) <= 0.0:
				continue
			for aside: float in [0.0, 5.0]:
				var a := p + x * signf((p - mid).dot(x)) * aside
				for k in 40:
					if VillageShape.water_m(b.g.cx.design, a + to * float(k)) < -1.5:
						out.append(a + to * float(k))
						break
	return out


## Who belongs to which, and the quarters as the record has them.
static func record(b: SettlementCity.Build, qs: Array, pf: Dictionary) -> Array:
	var out: Array = []
	for q: Dictionary in qs:
		if q.has("rect"):
			out.append({"id": q["id"], "kind": q["kind"], "label": q.get("label", ""), "people": String(pf["culture"]), "common": q.get("common_at", {}), "rect": q["rect"], "why": q.get("why", ""), "gate_at": q.get("gate_at", []), "gate": q.get("gate", false), "ground": q.get("mat", ""),
				"poly": q.get("poly", PackedVector2Array()), "by": String(q.get("by", "")), "works": q["works"], "houses": []})
			if not (q.get("jetty", {}) as Dictionary).is_empty():
				out[-1]["jetty"] = q["jetty"]
				out[-1]["bank"] = q.get("bank", PackedVector2Array())
	var near: Array = []                   # who stands in the quarter or on its lane first, then the nearest houses, up to its nine
	for h: Dictionary in b.buildings:
		var d0 := INF
		for o0: Dictionary in out:
			d0 = minf(d0, SettlementCity.rect_pt_dist(o0["rect"], h["pos"]))
		near.append([d0, String(h["id"]), h])
	near.sort()
	var left: Array = []                   # whom no quarter near them has room for: they go to the nearest, however many it has
	for row: Array in near:
		var h: Dictionary = row[2]
		var on_street := String(b.streets[int(h["street"])].get("round", "")) if int(h.get("street", -1)) >= 0 and int(h["street"]) < b.streets.size() else ""
		if not _join(out, h, MOST, 60.0, on_street):
			left.append(h)
	for h1: Dictionary in left:
		_join(out, h1, 1000, 160.0, "")
	return _whole(b, out)


## A yard with too few houses to be a quarter is a yard of its neighbour's; one that is there for what stands in it (a crane, a castle) stays one.
static func _whole(b: SettlementCity.Build, out: Array) -> Array:
	var few := out.filter(func(o: Dictionary) -> bool: return (o["houses"] as Array).size() < FEW and String(o["by"]) == "" and not bool(ground_of(b.r, o["kind"]).get("alone", false)))
	few.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["houses"] as Array).size() < (q["houses"] as Array).size() if (p["houses"] as Array).size() != (q["houses"] as Array).size() else String(p["id"]) < String(q["id"]))
	for o2: Dictionary in few:
		if (o2["houses"] as Array).size() >= FEW:      # (another came to it)
			continue
		var best := {}
		var bd := INF
		for t: Dictionary in out:
			if is_same(t, o2) or String(t["kind"]) == String(Quarter.plan_words()["seat"]):
				continue
			var d := (t["rect"] as Rect2).get_center().distance_to((o2["rect"] as Rect2).get_center()) + float((t["houses"] as Array).size()) * 2.0
			if d < bd:
				bd = d
				best = t
		if best.is_empty():
			continue
		for h: Dictionary in b.buildings:
			if String(h.get("in_quarter", "")) == String(o2["id"]):
				h["in_quarter"] = best["id"]
				h["quarter_kind"] = best["kind"]
				(best["houses"] as Array).append(h["id"])
		best["works"] = (best["works"] as Array) + (o2["works"] as Array)
		best["yards"] = (best.get("yards", []) as Array) + [{"kind": o2["kind"], "label": o2["label"], "rect": o2["rect"], "poly": o2["poly"], "common": o2["common"], "gate_at": o2["gate_at"], "gate": o2["gate"]}] + (o2.get("yards", []) as Array)
		out.erase(o2)
	return out


## The house belongs to the nearest quarter within `reach` that has fewer than `most`, or to the one whose lane it stands on.
static func _join(out: Array, h: Dictionary, most: int, reach: float, on_street: String) -> bool:
	var best := {}
	var bd := reach
	for o: Dictionary in out:
		var d := SettlementCity.rect_pt_dist(o["rect"], h["pos"])
		if on_street != "" and (on_street == String(o["id"]) or on_street == String(o["by"])):
			d = -1.0
		elif (o["houses"] as Array).size() >= most and d > 0.0:
			continue
		if d < bd:
			bd = d
			best = o
	if best.is_empty():
		return false
	h["in_quarter"] = best["id"]
	h["quarter_kind"] = best["kind"]
	(best["houses"] as Array).append(h["id"])
	return true
