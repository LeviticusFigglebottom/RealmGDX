class_name MarketPlace
extends RefCounted
## The square of a place in a country with grounded places (VillageShape.on): the space its houses leave between them, laid by the
## ways that meet there, paved where feet and carts go, and each thing on it by what it is for. (An older country keeps the
## square SettlementCity._square laid.) Rules: village_shapes.json, settlement.squares.
##
##   space()     its form, before the streets: a widening beside the road, a wedge where two ways part, a court before the hall
##   ground()    its earth, grass or paving, in one piece
##   furnish()   its things, after the houses stand: the heart, the well, a row of stalls, seats against walls, the board by a door
##   faults()    what a check can measure (SettlementAudit)

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
enum { K_FORM = 91, K_STALLS = 92, K_SIDE = 93 }
const LANE_HALF := 1.75                 # the lane before its fronts
const GREEN_M2 := 600.0                 # a village's square smaller than this is trodden, not grass
const SNAP_M := 0.13                    # two things put on their eighths of a metre come so much nearer
const CART_M := 3.0                     # what a cart needs between two things
const WELLS := ["village_well", "roadside_well", "market_fountain"]
const HALLS := ["market_hall", "moot_hall", "council_hall", "guildhall", "granary", "warehouse", "trading_post"]  # theme-lint: ok (building type ids)
const NEAR_WALL := 1.6                  # how far a thing may stand from the wall, the way or the thing it belongs to
const NEAR_WAY := 3.0
const SCRAP_M2 := 6.0
const HOLE_S := 0.75
static var tool_off := false            # square_plans: the same places with an older country's squares


const ROW_BACK_M := 7.2               # from a market's far side to the front of its stalls' carts
const WEDGE_M2 := 440.0                # so much ground a town's market in a fork of two ways has at least


static func rule(r: Dictionary, tier: String) -> Dictionary:
	return ((r.get("squares", {}) as Dictionary).get("tiers", {}) as Dictionary).get(tier, {})


# ------------------------------------------------------------------ its form

## {form, poly (the space, to the middle of its lanes), edge (its lane's line, open where a road is its side), closed, rect, along, out}
static func space(g: SettlementCity.Ground, tier: String, sh: Dictionary, r: Dictionary, ms: Array, first: Vector2, s: int, ent: int) -> Dictionary:
	var ru := rule(r, tier)
	var wide := float(ru.get("wide", 16.0))
	var long := float(ru.get("long", 22.0))
	if sh.has("square") and not sh.has("keep"):                       # a village's own green
		wide = minf(float(sh["square"][0]) * 2.0, float(ru.get("wide_most", 22.0)))
		long = minf(float(sh["square"][1]) * 2.0, wide * 2.0)
	wide = maxf(wide, float(ru.get("wide_least", 0.0)))
	long = maxf(long, wide * 1.2)
	var arms: Array = ms.map(func(m: Dictionary) -> Array: return [_way_out(m["points"], g.c), float(m["half_width"]), m["points"]])
	# the way through: the road, and what goes on nearest to straight ahead
	var a0: Array = [first, 2.0, PackedVector2Array([g.c, g.c + first * 60.0])] if arms.is_empty() else arms[0]
	var on: Array = []
	for a: Array in arms:
		if a != a0 and (a[0] as Vector2).dot(a0[0]) < -0.5 and (on.is_empty() or (a[0] as Vector2).dot(a0[0]) < (on[0] as Vector2).dot(a0[0])):
			on = a
	# two ways that part at a sharp angle hold a wedge between them
	var wedge: Array = []
	var sharp := 0.62
	for i in arms.size():
		for j in range(i + 1, arms.size()):
			var d := (arms[i][0] as Vector2).dot(arms[j][0])
			if d > sharp - 0.75 and d < 0.93 and (wedge.is_empty() or absf(d - 0.5) < absf(float(wedge[2]) - 0.5)):
				var mid := ((arms[i][0] as Vector2) + (arms[j][0] as Vector2)).normalized()
				if arms.all(func(o: Array) -> bool: return o == arms[i] or o == arms[j] or (o[0] as Vector2).dot(mid) < d):
					wedge = [arms[i], arms[j], d]
	var form := "widening"
	if String(sh.get("faces", "")) == "water" or style_round(sh):
		form = "court"
	elif not wedge.is_empty() and not sh.has("square"):
		form = "wedge"
	elif on.is_empty():
		form = "court"
	# two ways that cross hold a corner between them
	var corner: Array = []
	for i3 in arms.size():
		for j3 in range(i3 + 1, arms.size()):
			var d3 := absf((arms[i3][0] as Vector2).dot(arms[j3][0]))
			if d3 < 0.45 and (corner.is_empty() or d3 < float(corner[2])):
				corner = [arms[i3], arms[j3], d3]
	if ru.has("forms") and String(sh.get("faces", "")) != "water" and not style_round(sh):      # a town has its choice of what its ways allow
		var may: Array = []
		for fm: String in ru["forms"]:
			if fm == "wedge" and not wedge.is_empty() or fm == "corner" and not corner.is_empty() or ["widening", "long"].has(fm) and not on.is_empty() or fm == "court" and on.is_empty():
				may.append(fm)
		if may.is_empty():
			may.append("court")
		form = String(may[mini(int(RealmRng.draw_f01(s, ent, K_FORM, 0) * may.size()), may.size() - 1)])
	var out := {"form": form, "wide": wide, "long": long, "green": sh.has("square") and not sh.has("keep") and wide * long >= GREEN_M2}
	match form:
		"wedge":
			var half_a := acos(clampf(float(wedge[2]), -1.0, 1.0)) * 0.5
			var deep := clampf((wide + 4.0) / (2.0 * tan(half_a)), wide * 0.7, long * 1.15)
			if ru.has("stalls_least") and g.cx.design.country_rev >= RegionSwitch.QUARTERED:      # room for its row of stalls, however sharp or blunt the corner
				deep = minf(maxf(deep, sqrt(WEDGE_M2 / tan(half_a))), wide * 2.0)
				if g.cx.design.country_rev >= RegionSwitch.TOWNED and tan(half_a) > 1.0:      # a blunt one is wide at its far side only: as deep as leaves the row its length between the two ways, before its carts
					deep = maxf(deep, minf(ROW_BACK_M + (float(ru["stalls_least"]) * 4.4 + 7.0 / cos(half_a)) / (2.0 * tan(half_a)), wide))
				elif g.cx.design.country_rev >= RegionSwitch.TOWNED:      # else its two rows, one before the other, have room for that many between them
					var in_row := func(from_far: float) -> int: return maxi(int(floorf((2.0 * tan(half_a) * (deep - from_far) - 7.0 / cos(half_a)) / 4.4 - 0.5)), 0)
					while int(in_row.call(5.2)) + int(in_row.call(14.6)) < int(ru["stalls_least"]) and deep < wide * 1.3:
						deep += 1.0
			var pa := _cut_at(wedge[0][2], g.c, deep / cos(half_a))
			var pb := _cut_at(wedge[1][2], g.c, deep / cos(half_a))
			var poly := pa.duplicate()
			var back := pb.duplicate()
			back.reverse()
			poly.append_array(back)
			out["poly"] = _tidy(poly)
			var ea := pa[pa.size() - 1]
			var eb := pb[pb.size() - 1]
			var bow := ((ea + eb) * 0.5 - g.c).normalized() * (ea.distance_to(eb) * 0.16 if ["farmstead", "hamlet", "village"].has(tier) else 0.0)
			var rim := PackedVector2Array()                # no ruler drew the far side of a green
			for q5 in 7:
				var u5 := float(q5) / 6.0
				rim.append(ea.lerp(eb, u5) + bow * (1.0 - (2.0 * u5 - 1.0) * (2.0 * u5 - 1.0)))
			out["edge"] = rim
			var bent := pa.duplicate()
			bent.append_array(rim.slice(1, 6))
			bent.append_array(back)
			out["poly"] = _tidy(bent)
			out["closed"] = false
			out["along"] = (pb[pb.size() - 1] - pa[pa.size() - 1]).normalized()
			out["out"] = ((pa[pa.size() - 1] + pb[pb.size() - 1]) * 0.5 - g.c).normalized()
		"corner":
			var ca := _cut_at(corner[0][2], g.c, wide)
			var cb := _cut_at(corner[1][2], g.c, long * 0.85)
			var far := ca[ca.size() - 1] + cb[cb.size() - 1] - g.c
			var pc4 := ca.duplicate()
			pc4.append(far)
			var bc := cb.duplicate()
			bc.reverse()
			pc4.append_array(bc)
			out["poly"] = _tidy(pc4)
			out["edge"] = PackedVector2Array([ca[ca.size() - 1], far, cb[cb.size() - 1]])
			out["closed"] = false
			out["along"] = (cb[cb.size() - 1] - g.c).normalized()
			var n4 := Vector2(-(out["along"] as Vector2).y, (out["along"] as Vector2).x)
			out["out"] = n4 if n4.dot(ca[ca.size() - 1] - g.c) > 0.0 else -n4
		"widening":
			var side_a := _cut_at(a0[2], g.c, long * 0.5)
			var side_b := _cut_at(on[2], g.c, long * 0.5)
			side_a.reverse()
			var road := side_a.duplicate()
			road.append_array(side_b.slice(1))
			var t := (road[road.size() - 1] - road[0]).normalized()
			var n := Vector2(-t.y, t.x)
			# to the side where fewer ways come in; a tie by the draw
			var load := 0.0
			for a2: Array in arms:
				if a2 != a0 and a2 != on:
					load += signf((a2[0] as Vector2).dot(n))
			if load > 0.0 or load == 0.0 and RealmRng.draw_f01(s, ent, K_SIDE, 0) < 0.5:
				n = -n
			var hw := maxf(float(a0[1]), float(on[1]))
			var deep2 := wide - hw - LANE_HALF
			var taper := minf(long * 0.16, 5.0)
			var pb1 := road[road.size() - 1] + n * deep2 - t * taper
			var pa1 := road[0] + n * deep2 + t * taper
			var poly2 := road.duplicate()
			poly2.append(pb1)
			poly2.append(pa1)
			out["poly"] = _tidy(poly2)
			out["edge"] = PackedVector2Array([road[road.size() - 1], pb1, pa1, road[0]])
			out["closed"] = false
			out["along"] = t
			out["out"] = n
		_:
			var t3 := first
			if String(sh.get("faces", "")) == "water":
				t3 = ((g.lie["water_at"] as Vector2) - g.c).normalized()
			var n3 := Vector2(-t3.y, t3.x)
			var hl := long * 0.5
			var hw3 := wide * 0.5
			if form == "long":                         # a market street: the road itself, wide enough for a row of stalls and two carts
				hw3 = maxf(wide * 0.36, 9.0)
				hl = long * 0.62
			var c3 := g.c - t3 * (hl - wide * 0.35) if on.is_empty() and not sh.has("square") else g.c       # it opens where the road comes in, the hall at its head
			var cut := minf(hw3 * 0.35, 3.0) if not style_round(sh) else hw3 * 0.59
			var q := PackedVector2Array()
			for k: Array in [[hl, hw3 - cut], [hl - cut, hw3], [-hl + cut, hw3], [-hl, hw3 - cut], [-hl, -hw3 + cut], [-hl + cut, -hw3], [hl - cut, -hw3], [hl, -hw3 + cut]]:
				q.append(c3 + t3 * float(k[0]) + n3 * float(k[1]))
			out["poly"] = q
			var e := q.duplicate()
			e.append(q[0])
			out["edge"] = e
			out["closed"] = true
			var inward := form == "court"
			out["along"] = n3 if inward else t3
			out["out"] = -t3 if inward else n3
			if inward:
				out["head"] = c3 - t3 * hl
	var rc := Rect2((out["poly"] as PackedVector2Array)[0], Vector2.ZERO)
	for p: Vector2 in out["poly"]:
		rc = rc.expand(p)
	out["rect"] = rc
	if not out.has("head"):                        # where its hall stands: the middle of the side no road runs along
		out["head"] = SettlementPlanner.poly_at(out["edge"], SettlementPlanner.poly_len(out["edge"]) * 0.5)[0]
	return out


## A hall, an inn or a store this near the square shows it its face.
static func turns_away(pos: Vector2, dir: Vector2, half: Vector2, poly: PackedVector2Array) -> bool:
	var ring := poly.duplicate()
	ring.append(poly[0])
	if SettlementPlanner.poly_dist(pos, ring) - half.y > 6.0:
		return false
	var near := INF
	var at := poly[0]
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(pos, ring[i], ring[i + 1])
		if q.distance_to(pos) < near:
			near = q.distance_to(pos)
			at = q
	return dir.dot((at - pos).normalized()) < 0.55


static func style_round(sh: Dictionary) -> bool:
	return ((sh.get("style", {}) as Dictionary).get("streets", []) as Array).has("round")


## Which way a street leaves the middle, over its first stretch.
static func _way_out(pts: PackedVector2Array, c: Vector2) -> Vector2:
	var p: Vector2 = SettlementPlanner.poly_at(pts, 14.0)[0]
	return (p - c).normalized() if p.distance_to(c) > 1.0 else Vector2(1, 0)


## The first `m` metres of a street from the middle, a point every four metres.
static func _cut_at(pts: PackedVector2Array, c: Vector2, m: float) -> PackedVector2Array:
	var out := PackedVector2Array([c])
	var L := minf(SettlementPlanner.poly_len(pts), m)
	var k := 4.0
	while k < L - 1.5:
		out.append(SettlementPlanner.poly_at(pts, k)[0])
		k += 4.0
	out.append(SettlementPlanner.poly_at(pts, L)[0])
	return out


static func _tidy(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		if out.is_empty() or out[out.size() - 1].distance_to(q) > 0.4:
			out.append(q)
	if out.size() > 3 and out[0].distance_to(out[out.size() - 1]) < 0.4:
		out.remove_at(out.size() - 1)
	return out


## The lane before its fronts, as a street ("square"). Where a road is its side the road is the street there.
static func lane(sp: Dictionary) -> Dictionary:
	var st := SettlementCity._lane(sp["edge"], LANE_HALF, 1)
	st["whole"] = true
	st["round"] = "square"
	if String(sp.get("mat", "")) != "":              # the square and the lane round it are one ground
		st["pave"] = String(sp["mat"])
	if bool(sp["closed"]):
		st["ring_arc"] = true
	return st


## Upright strips that cover a polygon: `step` deep, none longer than `most`.
static func strips(poly: PackedVector2Array, step: float, most: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var rc := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		rc = rc.expand(p)
	var z := floorf(rc.position.y / step) * step
	while z < rc.end.y:
		var xs: Array[float] = []
		var zm := z + step * 0.5
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			if (a.y <= zm) != (b.y <= zm):
				xs.append(a.x + (b.x - a.x) * (zm - a.y) / (b.y - a.y))
		xs.sort()
		for i2 in range(0, xs.size() - 1, 2):
			var x0 := snappedf(xs[i2], 0.25)
			var x1 := snappedf(xs[i2 + 1], 0.25)
			var n := maxi(1, int(ceilf((x1 - x0) / most)))
			for q in n:
				if x1 - x0 > 0.2:
					out.append(Rect2(Vector2(lerpf(x0, x1, float(q) / float(n)), z), Vector2((x1 - x0) / float(n), step)))
		z += step
	return out


## Nobody builds on it.
static func take(g: SettlementCity.Ground, sp: Dictionary) -> void:
	for rc in strips(sp["poly"], 2.0, 400.0):
		g.take(rc)


# ------------------------------------------------------------------ its ground

## Laid before the streets, which lie over its edges: one piece of earth, grass or paving. `kind` by wealth (rules squares.ground).
static func ground(b: SettlementCity.Build, sp: Dictionary, tier: String, wealth: int, own: String, gy: float, paving: Array = []) -> void:
	var cx := b.g.cx
	var by: Dictionary = (b.r["squares"] as Dictionary)["ground"]
	var row: Array = by["hamlet"] if bool(sp["green"]) else by.get(tier, by["village"])
	var mat := String(row[clampi(wealth, 0, row.size() - 1)])
	if own != "" and mat != "" and mat != "DIRT":
		mat = own
	if (rule(b.r, tier) as Dictionary).has("forms") and not paving.is_empty():      # the ways through it are of the same stone
		mat = String(paving[clampi(wealth + 1, 0, paving.size() - 1)])
	if sp.has("ground") and (wealth < 3 or tier == "hamlet" or cx.land_m > 0.0):      # a quarter's own (lands/quarters.json); nobody paves a log yard, however rich
		mat = String(sp["ground"]) if sp["ground"] == "" or F.Mat.has(String(sp["ground"])) else "DIRT"
	sp["mat"] = mat
	var m := float(int(F.Mat.get(mat, -1))) if mat != "" else -1.0
	if cx.land_m > 0.0:
		Quarter.common(cx, sp, int(m))
		return
	var big := (sp["rect"] as Rect2).size.length() > 45.0
	for rc in strips(sp["poly"], 2.0 if big else 1.0, 8.0 if big else 5.0):
		var p := rc.get_center()
		SettlementPlanner._pad(cx, "c", PackedFloat64Array([p.x, p.y, 0.0, _y(cx, p, gy), m, rc.size.x * 0.5, rc.size.y * 0.5, 2.5]))


static func _y(cx: SettlementPlanner._Ctx, p: Vector2, gy: float) -> float:
	return snappedf(cx.lay_y(p), 0.25) if cx.smooth else gy


# ------------------------------------------------------------------ its things

class Stand:
	extends RefCounted
	var b: SettlementCity.Build
	var sp: Dictionary
	var gy := 0.0
	var ways: Array = []                 # [points, half width]
	var stood: Array = []                # [pos, facing, half sizes]
	var carts: Array = []                # the same, before each counter: ground nothing else may take
	var lanes: Array = []                # [points, half width] of every way, great and small
	var pieces: Array = []
	var from := 0                        # how many the place has already (a town's other quarters)
	var near_ways: Array = []            # `ways` and `lanes` as far as they can matter here: a road of the region has hundreds of pieces
	var near_lanes: Array = []

	func look_near() -> void:
		var rc: Rect2 = sp["rect"]
		rc = rc.grow(rc.size.length() + 20.0)      # farther off than its own lane is from any spot on it
		near_ways = _near(ways, rc)
		near_lanes = _near(lanes, rc)

	static func _near(all: Array, rc: Rect2) -> Array:
		var out: Array = []
		for w: Array in all:
			var pts: PackedVector2Array = w[0]
			var run := PackedVector2Array()
			for k in range(1, pts.size()):
				if Rect2(pts[k - 1], Vector2.ZERO).expand(pts[k]).grow(0.01).intersects(rc):
					if run.is_empty():
						run.append(pts[k - 1])
					run.append(pts[k])
				elif not run.is_empty():
					out.append([run, w[1]])
					run = PackedVector2Array()
			if not run.is_empty():
				out.append([run, w[1]])
		return out

	func half(type: String) -> Vector2:
		return SettlementCity._square_half(type, 0)

	func on_way(p: Vector2, dir: Vector2, h: Vector2, m: float) -> bool:
		var x := Vector2(dir.y, -dir.x)
		for w: Array in near_lanes:
			var pts: PackedVector2Array = w[0]
			var far := h.length() + float(w[1]) + m + 0.1
			for k in range(1, pts.size()):
				if minf(pts[k - 1].x, pts[k].x) > p.x + far or maxf(pts[k - 1].x, pts[k].x) < p.x - far \
						or minf(pts[k - 1].y, pts[k].y) > p.y + far or maxf(pts[k - 1].y, pts[k].y) < p.y - far:
					continue
				var a := pts[k - 1] - p
				var c := pts[k] - p
				if SettlementCity.rect_seg_dist(Rect2(-h, h * 2.0), Vector2(a.dot(x), a.dot(dir)), Vector2(c.dot(x), c.dot(dir))) < float(w[1]) + m:
					return true
		return false

	## May a thing stand here? On the space, off every way, clear of houses and what stands already, no door shut.
	func can(type: String, p: Vector2, dir: Vector2, apart := 0.4, way_m := 0.3, off_space := false) -> bool:
		var h := half(type)
		var x := Vector2(dir.y, -dir.x)
		if not off_space:
			if not (sp["rect"] as Rect2).grow(0.5).has_point(p):
				return false
			for c: Vector2 in [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(h.x, -h.y), Vector2(-h.x, -h.y)]:
				if not Geometry2D.is_point_in_polygon(p + x * c.x + dir * c.y, sp["poly"]):
					return false
		if on_way(p, dir, h, way_m):
			return false
		if type != "market_stall" and carts.any(func(q: Array) -> bool: return SettlementCity.crosses(p, dir, h, q[0], q[1], q[2], SNAP_M)):
			return false
		for s: Array in stood:
			if (s[0] as Vector2).distance_to(p) < h.length() + (s[2] as Vector2).length() + apart and SettlementCity.crosses(p, dir, h, s[0], s[1], s[2], apart):
				return false
		for bd: Dictionary in b.buildings:
			if (bd["pos"] as Vector2).distance_to(p) > 24.0:
				continue
			if SettlementCity.crosses(p, dir, h, bd["pos"], SettlementPlanner.in_world(bd, Vector2(0, 1)), SettlementPlanner.own_half(bd), 0.05):
				return false
			var dr: Vector2 = bd["door"]
			var f := SettlementPlanner.in_world(bd, Vector2(0, 1))
			var a := dr - p
			var c2 := a + f * 2.2
			var rb := Vector2(absf(x.x) * h.x + absf(dir.x) * h.y, absf(x.y) * h.x + absf(dir.y) * h.y)      # as the audit measures it: upright round a turned thing
			if SettlementCity.rect_seg_dist(Rect2(p - rb, rb * 2.0), dr, dr + f * 1.2) < 0.5:      # (`put` moves it by up to a sixteenth of a metre)
				return false
			if SettlementCity.rect_seg_dist(Rect2(-h, h * 2.0), Vector2(a.dot(x), a.dot(dir)), Vector2(c2.dot(x), c2.dot(dir))) < 0.9:
				return false
		return b.g.cx.dry(Rect2(p - Vector2(h.x, h.x), Vector2(h.x, h.x) * 2.0))

	func put(type: String, p: Vector2, dir: Vector2, by: String) -> void:
		var cx := b.g.cx
		p = p.snapped(Vector2(0.125, 0.125))
		var i := from + pieces.size()
		var kind := "structure" if (b.r["footprints"] as Dictionary).has(type) else "prop"
		var y := MarketPlace._y(cx, p, gy)
		var h := half(type)
		SettlementPlanner._pad(cx, "c", PackedFloat64Array([p.x, p.y, maxf(h.x, h.y) + 0.2, y, -1.0, 0.0, 0.0, 1.0]))
		var rot := SitePlan.quarter(dir)
		var part := SettlementPlanner._part(cx, "c", "%s_c%d" % [b.sid, i], kind, type, p, rot, 31 + i * 7 + cx.s % 97, y, b.style)
		part["of"] = "square"
		part["dir"] = dir
		stood.append([p, dir, h])
		pieces.append({"type": type, "pos": p, "rot": rot, "dir": dir, "by": by})

	## A strip of paving underfoot.
	func path(a: Vector2, c: Vector2, r: float, mat: int) -> void:
		var cx := b.g.cx
		if cx.land_m > 0.0 and bool(sp.get("core", false)):
			return                                      # (Quarter.worn treads a village's own)
		var n := maxi(1, int(ceilf(a.distance_to(c) / maxf(r, 0.75))))
		for i in n + 1:
			var p := a.lerp(c, float(i) / float(n)).snapped(Vector2(0.25, 0.25))
			SettlementPlanner._pad(cx, "c", PackedFloat64Array([p.x, p.y, r, MarketPlace._y(cx, p, gy), float(mat), 0.0, 0.0, 0.5]))


static func furnish(b: SettlementCity.Build, sp: Dictionary, tier: String, pf: Dictionary, cr: Dictionary, sh: Dictionary, wealth: int, gy: float) -> Array:
	var cx := b.g.cx
	var st := Stand.new()
	st.b = b
	st.sp = sp
	st.gy = gy
	for s0: Dictionary in b.streets:
		if bool(s0.get("main", false)) or String(s0.get("round", "")) == "square":
			st.ways.append([s0["points"], float(s0["half_width"])])
	for rd: Dictionary in cx.design.plan.get("roads", []):
		if SettlementPlanner.poly_dist(b.g.c, rd["points"]) < 40.0:
			st.ways.append([rd["points"], float(rd["half_width"])])
	st.lanes = st.ways.duplicate()
	for s1: Dictionary in b.streets:
		if not s1.has("court") and not (bool(s1.get("main", false)) or String(s1.get("round", "")) == "square") and SettlementPlanner.poly_dist(b.g.c, s1["points"]) < 60.0:
			st.lanes.append([s1["points"], float(s1["half_width"])])
	st.look_near()
	var ru := rule(b.r, tier)
	var poly: PackedVector2Array = sp["poly"]
	var n: Vector2 = sp["out"]
	var t: Vector2 = sp["along"]
	if cx.design.country_rev >= RegionSwitch.QUARTERED and absf(n.dot(t)) < 0.9:      # in a fork the way and the open side are not square to each other: a row that faced the one and ran along the other stood in teeth
		n = (n - t * n.dot(t)).normalized()
	var trade := String(pf["trade"])
	var folk: Dictionary = ((b.r["squares"] as Dictionary)["trades"] as Dictionary).get(trade, {})
	var pave := F.Mat.FLAG if wealth >= 1 else F.Mat.GRAVEL
	cx.lap("square: ground, ways")
	# ---- the stalls: one row along the far side, their backs to the lane, their counters to the road
	var stalls := int(ru.get("stalls", 0))
	stalls = clampi(int(roundf(float(stalls) * (0.55 + 0.7 * float(cr.get("stalls", 0.6))))), int(ru.get("stalls_least", 1)), 12) if stalls > 0 else 0
	var small := ["farmstead", "hamlet"].has(tier)
	var own: Array = sp.get("common", [])          # a quarter's own common thing (Quarter): it takes the middle before all else
	var mid := Vector2.INF
	if not own.is_empty():
		stalls = own.count("market_stall")
		if not WELLS.has(String(own[0])):
			var rim: Array = sp.get("edge_at", [])
			if not rim.is_empty():                # too large for the middle: the ground stays walkable
				mid = rim[0]
				st.put(String(own[0]), mid, rim[1], "heart")
			else:
				var face := -n
				mid = _open_middle(st, String(own[0]), face)
				for other: Vector2 in [t, -t, n]:     # a long thing lies along the ground it has
					if not mid.is_finite():
						mid = _open_middle(st, String(own[0]), other, true)
						face = other
				if not mid.is_finite() and b.g.cx.design.country_rev >= RegionSwitch.QUARTERED:      # the ways leave it no middle: then beside the one that passes
					var side := _by_way(st, String(own[0]), (sp["rect"] as Rect2).get_center())
					if not side.is_empty():
						mid = side[0]
						face = side[1]
				if mid.is_finite():
					st.put(String(own[0]), mid, face, "heart")
	if small and not bool(sp.get("by_water", false)):                                    # a hamlet has its well before anything else
		_well(st, cr, pave, b.g.c)
	var row_at := _row(st, stalls, n, t)
	for turned: Array in [[t, n], [-t, n], [-n, t]]:      # too few that way round: the row stands across, or on the other side
		if row_at.size() >= mini(stalls, int(ru.get("stalls_least", 0))):
			break
		var other := _row(st, stalls, turned[0], turned[1])
		if other.size() > row_at.size():
			row_at = other
	for q: Array in row_at:
		st.put("market_stall", q[0], q[1], "row")
		st.carts.append([(q[0] as Vector2) + (q[1] as Vector2) * (st.half("market_stall").y + CART_M * 0.5), q[1], Vector2(st.half("market_stall").x, CART_M * 0.5)])
	if st.b.g.cx.design.country_rev >= RegionSwitch.QUARTERED and not row_at.is_empty() and row_at.size() < mini(stalls, int(ru.get("stalls_least", 0))):      # one row is too short here: another faces it over the buyers' way
		var face: Vector2 = row_at[0][1]
		var least := int(ru["stalls_least"])
		for q2: Array in _row(st, least - row_at.size(), face, Vector2(-face.y, face.x), true):
			if row_at.size() < least and (q2[1] as Vector2).dot(face) < -0.99:
				st.put("market_stall", q2[0], q2[1], "row")
				st.carts.append([(q2[0] as Vector2) + (q2[1] as Vector2) * (st.half("market_stall").y + CART_M * 0.5), q2[1], Vector2(st.half("market_stall").x, CART_M * 0.5)])
				row_at.append(q2)
		_odd_stalls(st, row_at, least)
	if not row_at.is_empty():
		var qa: Array = row_at[0]
		var qb: Array = row_at.filter(func(o: Array) -> bool: return (o[1] as Vector2).dot(qa[1]) > 0.0)[-1]
		var fr: Vector2 = (qa[1] as Vector2) * 2.6
		if String(sp["mat"]) == "":            # on a green the buyers' feet need a dry strip; trodden or paved ground needs none
			st.path((qa[0] as Vector2) + fr, (qb[0] as Vector2) + fr, 1.25, F.Mat.GRAVEL if wealth < 2 else pave)
	cx.lap("square: stalls")
	# ---- the heart: one thing, in the middle of what is open; a hamlet has only its well, by the road
	var heart := String(cr.get("square_centre", "village_well"))
	if String(pf["centre"]) == "market" and WELLS.has(heart):
		heart = "market_cross"
	if folk.has("heart") and not WELLS.has(String(folk["heart"])) and tier != "town":
		heart = String(folk["heart"])
	if small and heart != "roadside_campfire" or WELLS.has(heart) and heart != "market_fountain":
		heart = "tree_ring" if bool(ru.get("tree", false)) else ""
	if not own.is_empty():
		heart = "" if WELLS.has(String(own[0])) else String(own[0])
	if heart != "" and not mid.is_finite():
		mid = _open_middle(st, heart, -n)
		if not mid.is_finite() and heart == "market_fountain":      # no room for the fountain: its well by the way, before a tree takes the room
			if not _well(st, cr, pave, b.g.c):
				heart = "roadside_well"
				mid = _open_middle(st, heart, -n)
		if not mid.is_finite() and heart != "tree_ring":      # no room for the great thing: a tree then
			heart = "tree_ring"
			mid = _open_middle(st, heart, -n)
		if mid.is_finite():
			st.put(heart, mid, -n, "heart")
	cx.lap("square: heart")
	# ---- the well where the ways meet, its trough beside it, both on wet stones with a path to the road
	if not small and not st.pieces.any(func(o4: Dictionary) -> bool: return WELLS.has(String(o4["type"]))):
		_well(st, cr, pave, b.g.c)
	cx.lap("square: well")
	# ---- seats: against a wall that looks on the square, else round the heart
	var seats := int(ru.get("seats", 1))
	var fronts := _fronts(b, poly)
	if heart == "tree_ring" and mid.is_finite():      # the first seat is under the tree
		for v0: Vector2 in [-n, t, -t, n]:
			var bp0 := mid + v0 * (st.half(heart).y + st.half("bench").y + 0.25)
			if seats > 0 and st.can("bench", bp0, v0, 0.1):
				st.put("bench", bp0, v0, "partner")
				seats -= 1
				break
	for bd: Dictionary in fronts:
		if seats <= 0 or ["work", "landmark"].has(String(bd["role"])):
			continue
		if _by_door(st, bd, "bench"):
			seats -= 1
	if seats > 0 and mid.is_finite():
		for v: Vector2 in [t, -t, -n]:
			var bp := mid + v * (maxf(st.half(heart).x, st.half(heart).y) + 0.75)
			if seats > 0 and st.can("bench", bp, v, 0.1):
				st.put("bench", bp, v, "partner")
				seats -= 1
	cx.lap("square: seats")
	# ---- the board at the hall's door, the inn's, the chapel's; else by the well
	var told := false
	for bd2: Dictionary in _by_name(fronts, (b.r["squares"] as Dictionary)["board_at"]):
		if _by_door(st, bd2, "notice_board"):
			told = true
			break
	if not told:
		_by_piece(st, "notice_board", ["village_well", "roadside_well", "market_cross", "tree_ring"])
	cx.lap("square: board")
	# ---- the path worn from the nearest doors to the well
	for pw: Dictionary in st.pieces:
		if WELLS.has(String(pw["type"])) and String(sp["mat"]) != "COBBLE" and String(sp["mat"]) != "FLAG":
			var to: Vector2 = (pw["pos"] as Vector2) + (pw["dir"] as Vector2) * (st.half(String(pw["type"])).y + 0.8)
			var doors := fronts.duplicate()
			doors.sort_custom(func(o: Dictionary, q: Dictionary) -> bool: return (o["door"] as Vector2).distance_squared_to(to) < (q["door"] as Vector2).distance_squared_to(to))
			for dq: Dictionary in doors.slice(0, 3):
				st.path((dq["door"] as Vector2) + SettlementPlanner.in_world(dq, Vector2(0, 1)) * 0.75, to, 0.6, F.Mat.DIRT)
	# ---- a line of washing on a hamlet's green
	if small and own.is_empty():
		_by_piece(st, "washing", ["tree_ring"])
	var stock: Array = sp.get("beside", [])
	for more2: String in stock:                   # what lies about at such work: in a row by the thing itself, a pile by the last pile
		_by_piece(st, more2, stock + [heart, "water_trough", "village_well", "roadside_well"])
	for more: String in own.slice(1):              # what else stands round it: by the thing itself, else by the well; a boat and nets by the jetty
		if (b.r["quarters"]["by_shore"] as Array).has(more) and _by_shore(st, more):
			continue
		if not st.pieces.any(func(o3: Dictionary) -> bool: return o3["type"] == more):
			_by_piece(st, more, [heart, "village_well", "roadside_well"])
	cx.lap("square: paths, beside")
	# ---- what its trade leaves there: by its own workplace, or at the end of the row, never in the open
	for want: String in folk.get("things", []):
		var stands := _by_shore(st, want)
		if stands:
			continue
		for bd3: Dictionary in _by_name(fronts, folk.get("at", [])):
			stands = _by_door(st, bd3, want)
			if stands:
				break
		if not stands:
			for bd4: Dictionary in fronts:
				if String(bd4["role"]) != "home" and _by_door(st, bd4, want):
					stands = true
					break
		if not stands:
			_by_piece(st, want, ["market_stall"])
	cx.lap("square: trade")
	# ---- a light where each way comes in, on the lane's inner edge
	var lamp := String(cr.get("lamp", "lamp_post"))
	if wealth >= int((b.r["plots"] as Dictionary)["lamp_from"]) or tier != "hamlet" and tier != "farmstead":
		for w: Array in st.ways:
			var wp3: PackedVector2Array = w[0]
			for k in range(1, wp3.size()):
				for k2 in poly.size():
					var hit: Variant = Geometry2D.segment_intersects_segment(wp3[k - 1], wp3[k], poly[k2], poly[(k2 + 1) % poly.size()])
					if hit == null or st.pieces.filter(func(o: Dictionary) -> bool: return o["type"] == lamp).size() >= int(ru.get("lamps", 2)):
						continue
					var wt := (wp3[k] - wp3[k - 1]).normalized()
					for sg2: float in [1.0, -1.0]:
						var out := Vector2(-wt.y, wt.x) * sg2
						var lp := (hit as Vector2) + out * (float(w[1]) + 0.8)
						if st.pieces.all(func(o2: Dictionary) -> bool: return o2["type"] != lamp or (o2["pos"] as Vector2).distance_to(lp) > 9.0) and st.can(lamp, lp, -out, 0.3, 0.2, true):
							st.put(lamp, lp, -out, "way")
							break
	if cx.land_m > 0.0 and bool(sp.get("core", false)):
		sp["people"] = String(pf["culture"])
		Quarter.on_green(st)
	return st.pieces


## At a landing: beside the way to the jetty, where its boards begin.
static func _by_shore(st: Stand, type: String) -> bool:
	if not st.sp.has("shore"):
		return false
	var at: Vector2 = st.sp["shore"][0]
	var d: Vector2 = st.sp["shore"][1]
	var x := Vector2(-d.y, d.x)
	var h := st.half(type)
	for back in 10:
		for side: float in [1.0, -1.0]:
			var p := at + x * side * (1.7 + h.x) - d * (h.y + 0.4 + float(back) * 0.75)
			if st.can(type, p, d, 0.5, 0.3, true):
				st.put(type, p, d, "shore")
				return true
	return false


## The well where the ways meet, its trough beside it, both on wet stones with a path to the road.
static func _well(st: Stand, cr: Dictionary, pave: int, at: Vector2) -> bool:
	var first := "village_well" if String(cr.get("square_centre", "")) == "village_well" else "roadside_well"
	var reach := [0.0, 16.0]                         # on the square, or else just across the way from it
	if st.b.g.cx.design.country_rev >= RegionSwitch.GROUNDED:
		reach.append(40.0)                           # or farther along: a town with a full square had none at all
	for far: float in reach:
		var off := far > 0.0
		for well: String in [first, "roadside_well"]:
			var wp := _by_way(st, well, at, off, far)
			if wp.is_empty():
				continue
			var p: Vector2 = wp[0]
			var d: Vector2 = wp[1]
			st.path(p, p + d * 2.4, 1.5, pave)
			st.path(p, p, 2.75, pave)
			st.put(well, p, d, "way")
			var x := Vector2(d.y, -d.x)
			for sg: float in [1.0, -1.0]:
				var tp := p + x * sg * (st.half(well).x + st.half("water_trough").x + 0.35)
				if st.can("water_trough", tp, d, 0.2, 0.2, off):
					st.put("water_trough", tp, d, "partner")
					break
			return true
	st.b.g.cx.miss("square_well")
	return false


## The stalls: [pos, facing] each, side by side. One row with its backs to the far lane where that feeds the place, else two rows
## back to back; before every counter a cart's way (CART_M).
static func _row(st: Stand, want: int, n: Vector2, t: Vector2, off_carts := false) -> Array:
	if want <= 0:
		return []
	var h := st.half("market_stall")
	var far := 0.0
	var by := -INF
	for p: Vector2 in st.sp["poly"]:
		far = maxf(far, (p - st.b.g.c).dot(n))
		by = maxf(by, -(p - st.b.g.c).dot(n))
	var step := h.x * 2.0 + 0.35
	var best: Array = []
	for rows: int in [1, 2]:
		var v := far - LANE_HALF - 0.35 - h.y
		while v > -by + h.y:
			var run: Array = []
			var u := -45.0
			while u < 45.0:
				var at: Array = [[st.b.g.c + n * v + t * u, -n]]
				if rows == 2:
					at.append([st.b.g.c + n * (v + h.y * 2.0 + 0.1) + t * u, n])
				if at.all(func(q: Array) -> bool: return st.can("market_stall", q[0], q[1], 0.1, 0.25) and _cart_before(st, q[0], q[1], h) and not (off_carts and _on_carts(st, q[0], q[1], h))):
					run.append(at)
					u += step
				else:
					best = _longer(best, run, want, rows)
					run = []
					u += 0.5
			best = _longer(best, run, want, rows)
			if best.size() >= want or rows == 1 and v < far - LANE_HALF - 2.6 - h.y:
				break
			v -= 0.5
		if best.size() >= want:
			break
	return best


## Where no run of the ground is long enough for all, the rest of them stand by ones and twos on the first row's line, else facing it.
static func _odd_stalls(st: Stand, row: Array, least: int) -> void:
	var h := st.half("market_stall")
	var from: Vector2 = row[0][0]
	var face: Vector2 = row[0][1]
	var t := Vector2(-face.y, face.x)
	for k in 61:
		if row.size() >= least:
			return
		var v := 0.0 if k == 0 else float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
		var d := face if k == 0 else -face
		var u := -30.0
		while u <= 30.0 and row.size() < least:
			var p := from + face * v + t * u
			if st.can("market_stall", p, d, 0.1, 0.25) and _cart_before(st, p, d, h) and not _on_carts(st, p, d, h):
				st.put("market_stall", p, d, "row")
				st.carts.append([p + d * (h.y + CART_M * 0.5), d, Vector2(h.x, CART_M * 0.5)])
				row.append([p, d])
				u += h.x * 2.0
			u += 0.5


## The better of what was found and the middle of a run, so that both its ends are open to walk round; the front row first.
static func _longer(best: Array, run: Array, want: int, rows: int) -> Array:
	var cols := mini(run.size(), int(ceilf(float(want) / float(rows))))
	if cols * rows <= best.size():
		return best
	var part := run.slice((run.size() - cols) / 2, (run.size() - cols) / 2 + cols)
	var out: Array = []
	for r in rows:
		for c: Array in part:
			out.append(c[r])
	return out


## Whether a stall here would stand where the buyers and carts of a row already set up go by.
static func _on_carts(st: Stand, p: Vector2, d: Vector2, h: Vector2) -> bool:
	return st.carts.any(func(q: Array) -> bool: return SettlementCity.crosses(p, d, h, q[0], q[1], q[2], SNAP_M))


static func _cart_before(st: Stand, p: Vector2, d: Vector2, h: Vector2) -> bool:
	var at := p + d * (h.y + CART_M * 0.5)
	var box := Vector2(h.x, CART_M * 0.5)
	for s: Array in st.stood:
		if SettlementCity.crosses(at, d, box, s[0], s[1], s[2], SNAP_M):
			return false
	for bd: Dictionary in st.b.buildings:
		if (bd["pos"] as Vector2).distance_to(at) < 20.0 and SettlementCity.crosses(at, d, box, bd["pos"], SettlementPlanner.in_world(bd, Vector2(0, 1)), SettlementPlanner.own_half(bd), 0.0):
			return false
	return true


## The point of the space farthest from ways, houses and what stands: where one thing may stand alone, a cart's way all round it.
static func _open_middle(st: Stand, type: String, dir: Vector2, tight := false) -> Vector2:
	var rc: Rect2 = st.sp["rect"]
	var h := st.half(type)
	var all: Array = []
	var x := rc.position.x
	while x <= rc.end.x:
		var z := rc.position.y
		while z <= rc.end.y:
			var p := Vector2(x, z)
			z += 1.0
			if not Geometry2D.is_point_in_polygon(p, st.sp["poly"]):
				continue
			var d := INF
			for w: Array in st.near_ways:
				d = minf(d, SettlementPlanner.poly_dist(p, w[0]) - float(w[1]))
			for s: Array in st.stood:
				d = minf(d, (s[0] as Vector2).distance_to(p) - (s[2] as Vector2).y - 1.0)
			d -= p.distance_to(rc.get_center()) * 0.04
			if d > (minf(h.x, h.y) if tight else maxf(h.x, h.y)) + (0.2 if st.sp.has("common") else 0.6):
				all.append([d, p])
		x += 1.0
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else (a[1] as Vector2) < (b[1] as Vector2))
	for roomy: Vector2 in ([Vector2(0.6, 0.5), Vector2(0.3, 0.3)] if st.sp.has("common") else [Vector2(0.6, 0.5)]):      # (a quarter's own thing stands, if a little closer)
		for q: Array in all:
			if st.can(type, q[1], dir, roomy.x, roomy.y):
				return q[1]
	return Vector2.INF


## Beside a way, near `at`: [pos, facing the way].
static func _by_way(st: Stand, type: String, at: Vector2, off := false, far := 16.0) -> Array:
	var h := st.half(type)
	var best: Array = []
	var least := INF
	for w: Array in st.ways:
		var pts: PackedVector2Array = w[0]
		var L := SettlementPlanner.poly_len(pts)
		var k := 0.0
		while k <= L:
			var pa: Array = SettlementPlanner.poly_at(pts, k)
			k += 0.75
			var q: Vector2 = pa[0]
			var cost := q.distance_to(at)
			if cost >= least or cost > 40.0:
				k += 0.75 * maxf(floorf((cost - minf(least, 40.0)) / 0.75) - 1.0, 0.0)      # no nearer than so much further along it
				continue
			for sg: float in [1.0, -1.0]:
				var o := Vector2(-(pa[1] as Vector2).y, (pa[1] as Vector2).x) * sg
				var p := q + o * (float(w[1]) + h.y + 0.9)
				if cost < least and (not off or cost < far) and st.can(type, p, -o, 0.8, 0.6, off):
					least = cost
					best = [p, -o]
	return best


## The houses that look on the space, the nearest its middle first.
static func _fronts(b: SettlementCity.Build, poly: PackedVector2Array) -> Array:
	var out: Array = []
	var mid := SettlementCity.poly_mid(poly)
	for bd: Dictionary in b.buildings:
		if looks_on(bd, poly):
			out.append(bd)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["door"] as Vector2).distance_to(mid) < (q["door"] as Vector2).distance_to(mid))
	return out


static func looks_on(bd: Dictionary, poly: PackedVector2Array) -> bool:
	var f := SettlementPlanner.in_world(bd, Vector2(0, 1))
	for m: float in [1.0, 3.0, 5.0, 7.0]:
		if Geometry2D.is_point_in_polygon((bd["door"] as Vector2) + f * m, poly):
			return true
	return false


static func _by_name(fronts: Array, kinds: Array) -> Array:
	var out: Array = []
	for k: Variant in kinds:
		out.append_array(fronts.filter(func(b: Dictionary) -> bool: return String(b["type"]) == String(k) or String(b["role"]) == String(k)))
	return out


## Against a house's front wall, beside its door, looking out.
static func _by_door(st: Stand, bd: Dictionary, type: String) -> bool:
	var h := st.half(type)
	var own := SettlementPlanner.own_half(bd)
	var f := SettlementPlanner.in_world(bd, Vector2(0, 1))
	var x := SettlementPlanner.in_world(bd, Vector2(1, 0))
	for sg: float in [1.0, -1.0]:
		for along: float in [own.x - h.x - 0.15, 1.3 + h.x, own.x - h.x + 0.5]:
			if along < 1.25 + h.x:                   # nobody climbs over it to the door
				continue
			for off: float in [0.3, 0.6]:
				var p := (bd["pos"] as Vector2) + x * sg * along + f * (own.y + h.y + off)
				if st.b.g.cx.design.country_rev >= RegionSwitch.GROUNDED:
					p = p.snapped(Vector2(0.125, 0.125))        # asked where `put` sets it: moved after, net poles stood farther in the lane than allowed
				if st.can(type, p, f, 0.2, -0.75, true):       # on its own step, a hand's breadth of the lane at most
					st.put(type, p, f, "wall:" + String(bd["id"]))
					return true
	return false


static func _by_piece(st: Stand, type: String, kinds: Array) -> bool:
	var h := st.half(type)
	for k: String in kinds:
		for o: Dictionary in st.pieces.duplicate():
			if String(o["type"]) != k:
				continue
			var d: Vector2 = o["dir"]
			var x := Vector2(d.y, -d.x)
			var oh := st.half(k)
			for v: Array in [[x, oh.x + h.x], [-x, oh.x + h.x]]:
				var p := (o["pos"] as Vector2) + (v[0] as Vector2) * (float(v[1]) + 0.45)
				if st.can(type, p, d, 0.15):
					st.put(type, p, d, "partner")
					return true
	return false


# ------------------------------------------------------------------ what a check can measure

## The share of the space's rim that a house looks on or a way comes in at, 0..1.
static func fronted(rec: Dictionary) -> float:
	var poly: PackedVector2Array = rec["space"]["poly"]
	var n := 0
	var got := 0
	for i in poly.size():
		var a := poly[i]
		var c := poly[(i + 1) % poly.size()]
		var out := Vector2((c - a).y, -(c - a).x).normalized()
		if Geometry2D.is_point_in_polygon((a + c) * 0.5 + out * 0.5, poly):
			out = -out
		var L := a.distance_to(c)
		var k := 1.0
		while k < L:
			var p := a.lerp(c, k / L)
			k += 2.0
			n += 1
			var q := p + out * 9.0
			var ok := false
			for b: Dictionary in rec["buildings"]:
				if (b["pos"] as Vector2).distance_to(p) > 24.0:
					continue
				var d := SettlementPlanner.in_world(b, Vector2(0, 1))
				var x := Vector2(d.y, -d.x)
				var h := SettlementPlanner.own_half(b) + Vector2(1.0, 0.0)
				var pa := p - (b["pos"] as Vector2)
				var pc := q - (b["pos"] as Vector2)
				ok = ok or SettlementCity.rect_seg_dist(Rect2(-h, h * 2.0), Vector2(pa.dot(x), pa.dot(d)), Vector2(pc.dot(x), pc.dot(d))) <= 0.0
			for st: Dictionary in rec["streets"]:
				if not ok and SettlementPlanner.poly_dist(q, st["points"]) < float(st["half_width"]) + 1.0:
					ok = true
			got += 1 if ok else 0
	return float(got) / float(maxi(n, 1))


static func faults(rec: Dictionary, design: RegionDesign = null) -> Array:
	var out: Array = []
	var pcs: Array = rec["centre_pieces"]
	var hearts := 0
	var size := func(p: Dictionary) -> Vector2: return SettlementCity._square_half(String(p["type"]), 0)
	for i in pcs.size():
		var p: Dictionary = pcs[i]
		var at: Vector2 = p["pos"]
		var d: Vector2 = p["dir"]
		var x := Vector2(d.y, -d.x)
		var h: Vector2 = size.call(p)
		if String(p["by"]) == "heart":
			hearts += 1
			continue
		var near := INF
		var own := Rect2(-h, h * 2.0)
		for b: Dictionary in rec["buildings"]:
			if (b["pos"] as Vector2).distance_to(at) < 22.0 and SettlementCity.crosses(at, d, h, b["pos"], SettlementPlanner.in_world(b, Vector2(0, 1)), SettlementPlanner.own_half(b), NEAR_WALL):
				near = 0.0
		for j in pcs.size():
			if j != i and SettlementCity.crosses(at, d, h, pcs[j]["pos"], pcs[j]["dir"], size.call(pcs[j]), NEAR_WALL):
				near = 0.0
		var on_way := INF
		for st: Dictionary in rec["streets"]:
			var pts: PackedVector2Array = st["points"]
			for k in range(1, pts.size()):
				var a := pts[k - 1] - at
				var c := pts[k] - at
				on_way = minf(on_way, SettlementCity.rect_seg_dist(own, Vector2(a.dot(x), a.dot(d)), Vector2(c.dot(x), c.dot(d))) - float(st["half_width"]))
		if near > 0.0 and on_way > NEAR_WAY and not ["worn", "quarter"].has(String(p["by"])):      # (that one stands by a line trodden to it: Quarter.on_green; or in the middle of its quarter's yard)
			out.append("square: %s at %s stands alone, %.1f m from any way" % [p["type"], at, on_way])
		if on_way < -0.8:
			out.append("square: %s at %s stands in a way" % [p["type"], at])
	if hearts > 1:
		out.append("square: %d things want to be its middle" % hearts)
	var row: Array = pcs.filter(func(q: Dictionary) -> bool: return String(q["by"]) == "row")
	for k3 in range(1, row.size()):
		if (row[k3]["dir"] as Vector2).dot(row[0]["dir"]) < 0.99 or absf(((row[k3]["pos"] as Vector2) - (row[0]["pos"] as Vector2)).dot(row[0]["dir"])) > 0.3:
			if (row[k3]["dir"] as Vector2).dot(row[0]["dir"]) > -0.99:       # (a second row stands back to back with the first)
				out.append("square: the stalls stand in no row")
	if not bool((rec["space"] as Dictionary).get("by_water", false)) and (not pcs.any(func(w: Dictionary) -> bool: return WELLS.has(String(w["type"])))):
		out.append("square: no well")
	var ru := rule(SettlementPlanner.shaped_rules(), String(rec["tier"]))
	if row.size() < int(ru.get("stalls_least", 0)):
		out.append("square: %d stalls, %d are the least for a %s" % [row.size(), int(ru["stalls_least"]), rec["tier"]])
	for r0: Dictionary in row:                       # a cart's way before every counter
		var hs: Vector2 = size.call(r0)
		var at0: Vector2 = (r0["pos"] as Vector2) + (r0["dir"] as Vector2) * (hs.y + CART_M * 0.5)
		for o0: Dictionary in pcs:
			if o0 != r0 and SettlementCity.crosses(at0, r0["dir"], Vector2(hs.x, CART_M * 0.5 - 0.1), o0["pos"], o0["dir"], size.call(o0), 0.0):
				out.append("square: %s stands in the way to a stall at %s" % [o0["type"], r0["pos"]])
	for b1: Dictionary in rec["buildings"]:
		if faces_it(b1) and turns_away(b1["pos"], SettlementPlanner.in_world(b1, Vector2(0, 1)), SettlementPlanner.own_half(b1), rec["space"]["poly"]):
			out.append("square: %s at %s does not show it its face" % [b1["type"], b1["pos"]])
	if design != null:
		out.append_array(_holes(rec, design))
	return out


static func faces_it(b: Dictionary) -> bool:
	return not b.has("compound") and (["landmark", "inn"].has(String(b["role"])) or HALLS.has(String(b["type"])))  # theme-lint: ok (a role id of the record)


## Grass where the square is trodden or paved is a hole. A green is parted by the paths worn from the doors to its well, but no part
## of it is a scrap (SCRAP_M2). Every 0.75 m, by the pads as the ground is laid.
static func _holes(rec: Dictionary, design: RegionDesign) -> Array:
	var pieces := _patches(rec, design).map(func(one: Array) -> float: return one.size() * HOLE_S * HOLE_S)
	pieces.sort()
	if String(rec["space"].get("mat", "")) == "":
		var scraps := pieces.filter(func(m2: float) -> bool: return m2 < SCRAP_M2)
		if not scraps.is_empty():
			return ["square: %d scraps of grass on its green, the greatest %.0f m2" % [scraps.size(), scraps[-1]]]
	elif not pieces.is_empty():
		return ["square: %d holes of grass in its ground, the greatest %.0f m2" % [pieces.size(), pieces[-1]]]
	return []


## Pads for what is left of grass where none should be (_holes), when all the ground of the place is laid: it is trodden like the
## ground beside it.
const MEND_M := 40.0

static func mend(rec: Dictionary, design: RegionDesign) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if not (rec.get("space", {}) as Dictionary).has("rect"):
		return out
	var name := String(rec["space"].get("mat", ""))
	var pads: PackedFloat64Array = design.site_pads
	var by := (rec["space"]["rect"] as Rect2).grow(MEND_M)
	var near := PackedInt32Array()                 # the pads about the square, in their order: not the whole country's for every hole
	for q0 in range(0, pads.size(), 8):
		if pads[q0 + 4] >= 0.0 and by.has_point(Vector2(pads[q0], pads[q0 + 1])):
			near.append(q0)
	for one: Array in _patches(rec, design):
		if name == "" and one.size() * HOLE_S * HOLE_S >= SCRAP_M2:
			continue
		for p: Vector2 in one:
			var y := 0.0
			var least := INF
			for q in near:
				var far := p.distance_squared_to(Vector2(pads[q], pads[q + 1]))
				if far < least:
					least = far
					y = pads[q + 3]
			if least > MEND_M * MEND_M * 0.9:         # none so near: one outside may be nearer
				for q in range(0, pads.size(), 8):
					var far := p.distance_squared_to(Vector2(pads[q], pads[q + 1]))
					if pads[q + 4] >= 0.0 and far < least:
						least = far
						y = pads[q + 3]
			out.append_array([p.x, p.y, HOLE_S * 0.75, y, float(F.Mat.get(name, F.Mat.DIRT)), 0.0, 0.0, 0.5])
	return out


## The patches of grass in the ground of a square, each as its places HOLE_S apart.
static func _patches(rec: Dictionary, design: RegionDesign) -> Array:
	const S := HOLE_S
	var rc: Rect2 = rec["space"]["rect"]
	var poly: PackedVector2Array = rec["space"]["poly"]
	var pads: PackedFloat64Array = design.site_pads
	var near: Array = []
	for q in range(0, pads.size(), 8):
		var hx := pads[q + 5] if pads[q + 5] > 0.0 else pads[q + 2]
		var hz := pads[q + 6] if pads[q + 5] > 0.0 else pads[q + 2]
		if pads[q + 4] >= 0.0 and rc.grow(1.0).intersects(Rect2(pads[q] - hx, pads[q + 1] - hz, hx * 2.0, hz * 2.0)):
			near.append(q)
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var grass := {}
	for j in int(rc.size.y / S) + 1:
		for i in int(rc.size.x / S) + 1:
			var p := rc.position + Vector2(i, j) * S
			if not Geometry2D.is_point_in_polygon(p, poly):
				continue
			var bare := false
			for q2: int in near:
				if pads[q2 + 5] > 0.0 and absf(p.x - pads[q2]) <= pads[q2 + 5] and absf(p.y - pads[q2 + 1]) <= pads[q2 + 6] \
						or pads[q2 + 5] <= 0.0 and p.distance_squared_to(Vector2(pads[q2], pads[q2 + 1])) <= pads[q2 + 2] * pads[q2 + 2]:
					bare = true
					break
			if not bare:
				design._road(p.x, p.y, o)
				if o[RegionDesign.O_ROAD] >= 0.0:
					grass[Vector2i(i, j)] = true
	var pieces: Array = []
	while not grass.is_empty():
		var todo: Array = [grass.keys()[0]]
		grass.erase(todo[0])
		var one: Array = []
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			one.append(rc.position + Vector2(c) * S)
			for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if grass.erase(c + v):
					todo.append(c + v)
		if one.size() * S * S > 1.5:
			pieces.append(one)
	return pieces
